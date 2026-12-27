#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Estudo de pacing de Rebirth (v265) — somente leitura em src/.

Compara cenarios de curva de custo e bonus de Rebirth com os 3 perfis do
simulador (Casual, Engajado, Power). Le os numeros reais de src/shared via
tools/ler_configs_v265.luau (Lune). Os cenarios sobrescrevem parametros de
formula apenas em memoria: nada e gravado em src/.

Uso:
  python tools/simular_pacing_rebirth.py
  python tools/simular_pacing_rebirth.py --cenarios baseline eq32 sus20_b65 h30_18_m10
  python tools/simular_pacing_rebirth.py --json-out "$env:TEMP\\pacing_v265.json"
  python tools/simular_pacing_rebirth.py --listar
"""

from __future__ import annotations

import argparse
import copy
import json
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor, as_completed
from typing import Any

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import simulador_economia_v265 as S  # noqa: E402

PERFIS = ("Casual", "Engajado", "Power")
MARCOS_REL = (1, 3, 5, 10, 15, 20, 25, 30)

# Cada cenario so altera formulas em memoria. C = crescimento ate o marco;
# C_final = crescimento depois do marco (n > marco); b = BonusPorRebirth;
# milestone = (a cada N rebirths, fator multiplicativo no bonus linear).
CENARIOS: dict[str, dict[str, Any]] = {
    "baseline": {
        "C": 2.6,
        "b": 0.50,
        "descricao": "Controle: curva antiga (C=2,6; b=0,50)",
    },
    "eq32": {
        "C": 3.2,
        "b": 0.50,
        "descricao": "Equilibrado: curva unica mais dura (C=3,2; b=0,50)",
    },
    "eq34": {
        "C": 3.4,
        "b": 0.50,
        "descricao": "Sensibilidade: C=3,4; b=0,50",
    },
    "sus20_b65": {
        "C": 2.0,
        "b": 0.65,
        "descricao": "Sustentado: C=2,0 + bonus maior (b=0,65)",
    },
    "sus20b60": {
        "C": 2.0,
        "b": 0.60,
        "descricao": "Sensibilidade: C=2,0; b=0,60",
    },
    "sus22b65": {
        "C": 2.2,
        "b": 0.65,
        "descricao": "Sensibilidade: C=2,2; b=0,65",
    },
    "h30_18_m10": {
        "C": 3.0,
        "C_final": 1.8,
        "marco": 10,
        "b": 0.50,
        "descricao": "Hibrido recomendado (config atual): C=3,0 ate n=10; C_final=1,8 depois; b=0,50",
    },
    "h30_18_m9": {
        "C": 3.0,
        "C_final": 1.8,
        "marco": 9,
        "b": 0.50,
        "descricao": "Hibrido alternativo: C=3,0 ate n=9; C_final=1,8 depois",
    },
    "h32_18_m9": {
        "C": 3.2,
        "C_final": 1.8,
        "marco": 9,
        "b": 0.50,
        "descricao": "Hibrido alternativo: C=3,2 ate n=9; C_final=1,8 depois",
    },
    "h34_18_m9": {
        "C": 3.4,
        "C_final": 1.8,
        "marco": 9,
        "b": 0.50,
        "descricao": "Hibrido alternativo: C=3,4 ate n=9; C_final=1,8 depois",
    },
    "m30_ms15e5": {
        "C": 3.0,
        "b": 0.50,
        "milestone": (5, 1.5),
        "descricao": "Sustentado por marco: C=3,0 + x1,5 a cada 5 rebirths",
    },
    "m28_ms15e5": {
        "C": 2.8,
        "b": 0.50,
        "milestone": (5, 1.5),
        "descricao": "Sensibilidade: C=2,8 + x1,5 a cada 5 rebirths",
    },
    "h32_18_m10": {
        "C": 3.2,
        "C_final": 1.8,
        "marco": 10,
        "b": 0.50,
        "descricao": "Sensibilidade: C=3,2 ate n=10; C_final=1,8 depois",
    },
    "h30_17_m10": {
        "C": 3.0,
        "C_final": 1.7,
        "marco": 10,
        "b": 0.50,
        "descricao": "Sensibilidade: C=3,0 ate n=10; C_final=1,7 depois",
    },
    "h31_19_m10_ms": {
        "C": 2.9,
        "C_final": 1.9,
        "marco": 8,
        "b": 0.50,
        "milestone": (5, 1.25),
        "descricao": "Sensibilidade: C=2,9 ate n=8; C_final=1,9; ms(5) x1,25",
    },
    "h30_18_m14": {
        "C": 3.0,
        "C_final": 1.8,
        "marco": 14,
        "b": 0.50,
        "descricao": "Sensibilidade: C=3,0 ate n=14; C_final=1,8 depois",
    },
}

CENARIOS_PADRAO = ["baseline", "eq32", "sus20_b65", "h30_18_m10"]


def _equipar_deterministico(c: S.Ctx, st: S.Estado) -> None:
    """Desempata pets por (multiplicador, nome) para nao depender de hash()."""

    def forca(pet: dict[str, str]) -> tuple[float, str]:
        return (
            c.mult_pet(pet["nome"]) * c.estagio_mult(pet["estagio"]),
            pet["nome"],
        )

    ordenados = sorted(st.pets, key=forca, reverse=True)
    st.equipados = ordenados[: S.slots_disponiveis(c, st)]
    st.taxa_suja = True


def _worker(
    tarefa: tuple[str, dict[str, Any], str, dict[str, Any]],
) -> tuple[str, str, dict[str, Any]]:
    nome, params, perfil, cfg = tarefa
    cfg = copy.deepcopy(cfg)
    g = cfg["GameConfig"]
    g["Rebirth"]["CrescimentoCusto"] = float(
        params.get("C", g["Rebirth"]["CrescimentoCusto"])
    )
    g["Rebirth"]["BonusPorRebirth"] = float(
        params.get("b", g["Rebirth"]["BonusPorRebirth"])
    )

    class CtxPacing(S.Ctx):
        def __init__(
            self, cfg_base: dict[str, Any], params_base: dict[str, Any]
        ) -> None:
            super().__init__(cfg_base)
            self.params = params_base

        def req_rebirth(self, rb: int) -> dict[str, float]:
            p = params
            rb = max(0, min(int(rb), self.g["Rebirth"]["MaxRebirths"]))
            base = float(p.get("base", self.g["Rebirth"]["OuroBase"]))
            c1 = float(p.get("C", self.g["Rebirth"]["CrescimentoCusto"]))
            c2 = p.get("C_final")
            marco = int(p.get("marco", self.g["Rebirth"]["MaxRebirths"]))
            if c2 is None or rb <= marco:
                custo = base * (c1**rb)
            else:
                custo = base * (c1**marco) * (float(c2) ** (rb - marco))
            nivel_base = int(p.get("nivel_base", self.g["Rebirth"]["Nivel"]))
            nivel_slope = int(p.get("nivel_slope", 5))
            return {
                "Nivel": nivel_base + nivel_slope * rb,
                "Ouro": min(S.LIMITE_OURO, math.floor(custo)),
            }

    def multiplicadores_exp(c: S.Ctx, st: S.Estado) -> tuple[float, float]:
        nv = max(1, min(1000, int(st.nivel)))
        rb = max(0, min(int(st.rebirths), c.g["Rebirth"]["MaxRebirths"]))
        base_ouro = 1.0 + (nv - 1) * c.g["BonusOuroPorNivel"]
        b = float(params.get("b", c.g["Rebirth"]["BonusPorRebirth"]))
        reb = 1.0 + rb * b
        ms = params.get("milestone")
        if ms:
            every, factor = ms
            reb *= float(factor) ** (rb // int(every))
        soma_ouro, soma_xp = 0.0, 0.0
        for pet in getattr(st, "equipados", []):
            nome_pet, estagio = pet["nome"], pet["estagio"]
            em = c.estagio_mult(estagio)
            soma_ouro += c.mult_pet(nome_pet) * em - 1.0
            if nome_pet in c.pets:
                soma_xp += c.pets[nome_pet]["XP"] * em - 1.0
        return base_ouro * reb * (1.0 + soma_ouro), 1.0 * reb * (1.0 + soma_xp)

    S.equipar = _equipar_deterministico
    S.multiplicadores = multiplicadores_exp
    c = CtxPacing(cfg, params)
    res = S.simular_perfil(c, perfil, legado=False)
    return nome, perfil, res


def _n(v: float, casas: int = 1) -> str:
    txt = f"{v:,.{casas}f}"
    return txt.replace(",", "·").replace(".", ",").replace("·", ".")


def _celula_marco(perfil: dict[str, Any], r: int) -> str:
    m = perfil.get("marcos", {}).get(f"rebirth_{r}")
    if not m:
        return "—"
    minutos = float(m["tempo_ativo_s"]) / 60.0
    return f"d{int(m['dia'])} · {_n(minutos, 1)} min"


def _tabela_cenario(nome: str, dados: dict[str, Any]) -> list[str]:
    params = CENARIOS[nome]
    linhas = [
        f"### {nome} — {params.get('descricao', '')}",
        "",
        "| Perfil | "
        + " | ".join(f"R{r}" for r in MARCOS_REL)
        + " | Final | Horas ativas |",
        "|---|" + "---|" * (len(MARCOS_REL) + 2),
    ]
    for perfil in PERFIS:
        pr = dados[perfil]
        fin = pr["final"]
        celulas = [_celula_marco(pr, r) for r in MARCOS_REL]
        linhas.append(
            "| "
            + perfil
            + " | "
            + " | ".join(celulas)
            + f" | R{int(fin['rebirths'])} | {_n(float(fin['total_horas_ativas']), 1)} h |"
        )
    linhas.append("")
    return linhas


def gerar_markdown(resultados: dict[str, dict[str, Any]]) -> str:
    linhas = [
        "# Pacing de Rebirth — saida do simulador",
        "",
        "Celulas: dia em que o Rebirth R foi alcancado · minutos ativos acumulados.",
        "— = nao alcancado dentro do horizonte do perfil.",
        "",
    ]
    for nome in resultados:
        linhas.extend(_tabela_cenario(nome, resultados[nome]))
    return "\n".join(linhas)


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Simulador de cenarios de pacing de Rebirth (v265)."
    )
    ap.add_argument(
        "--cenarios", nargs="+", default=CENARIOS_PADRAO, help="Cenarios a rodar."
    )
    ap.add_argument(
        "--listar", action="store_true", help="Lista os cenarios disponiveis."
    )
    ap.add_argument(
        "--configs-json", default=None, help="JSON das configs (pula o Lune)."
    )
    ap.add_argument(
        "--json-out", default=None, help="Grava resultados completos em JSON."
    )
    ap.add_argument("--workers", type=int, default=min(8, os.cpu_count() or 1))
    args = ap.parse_args()

    if args.listar:
        for nome, p in CENARIOS.items():
            print(f"{nome}: {p.get('descricao', '')} {p}")
        return 0
    for nome in args.cenarios:
        if nome not in CENARIOS:
            print(f"Cenario desconhecido: {nome}. Use --listar.", file=sys.stderr)
            return 2

    cfg = S.carregar_configs(args.configs_json)
    tarefas = [
        (nome, CENARIOS[nome], perfil, cfg)
        for nome in args.cenarios
        for perfil in PERFIS
    ]
    resultados: dict[str, dict[str, Any]] = {}
    with ProcessPoolExecutor(max_workers=max(1, min(args.workers, len(tarefas)))) as ex:
        futuros = [ex.submit(_worker, t) for t in tarefas]
        for fut in as_completed(futuros):
            nome, perfil, res = fut.result()
            resultados.setdefault(nome, {})[perfil] = res

    ordenado = {nome: resultados[nome] for nome in args.cenarios}
    print(gerar_markdown(ordenado))

    if args.json_out:
        saida = {
            "cenarios": {n: CENARIOS[n] for n in args.cenarios},
            "resultados": ordenado,
        }
        pasta = os.path.dirname(os.path.abspath(args.json_out))
        os.makedirs(pasta, exist_ok=True)
        with open(args.json_out, "w", encoding="utf-8") as fh:
            json.dump(saida, fh, ensure_ascii=False)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
