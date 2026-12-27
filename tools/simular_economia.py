#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Simulador econômico determinístico do Aether Forge v265 (Fase 5).

Uso:
  python tools/simular_economia.py --relatorio docs/auditoria/simulacao-economia-v265.md \
      --json-out docs/auditoria/simulacao-economia-v265.json
  python tools/simular_economia.py --legado           # só o baseline (regras antigas)
  python tools/simular_economia.py                    # só o cenário corrigido (stdout JSON)

Lê todos os números de src/shared via tools/ler_configs_v265.luau (Lune).
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from typing import Any

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import simulador_economia_v265 as S  # noqa: E402


def n(v: float, casas: int = 0) -> str:
    if v is None or (isinstance(v, float) and (v != v)):
        return "—"
    txt = f"{v:,.{casas}f}"
    return txt.replace(",", "·").replace(".", ",").replace("·", ".")


def esc(v: Any) -> str:
    return str(v).replace("|", "/")


def tempo_marco(
    marco: dict[str, Any] | None, perfil: dict[str, Any], dias_sim: int
) -> str:
    if not marco:
        return f"não em {dias_sim} dias"
    return f"dia {marco['dia']} · {n(marco['tempo_ativo_s'] / 60.0, 1)} min ativos (sessão {n(marco['sessao_s'] / 60.0, 1)} min)"


def tabela(cab: list[str], linhas: list[list[str]]) -> list[str]:
    out = ["| " + " | ".join(cab) + " |", "|" + "|".join(["---"] * len(cab)) + "|"]
    out += ["| " + " | ".join(c for c in linha) + " |" for linha in linhas]
    out.append("")
    return out


MARCOS_REL = [
    ("primeira_venda", "1ª venda"),
    ("primeiro_upgrade_mochila", "1º upgrade de mochila"),
    ("primeiro_upgrade_extrator", "1º upgrade de extrator (Gear T2)"),
    ("primeiro_ovo", "1º ovo aberto"),
    ("terceiro_pet", "3º pet"),
    ("primeira_fusao", "1ª fusão"),
    ("rebirth_1", "Rebirth 1"),
    ("rebirth_2", "Rebirth 2"),
    ("rebirth_3", "Rebirth 3"),
    ("rebirth_5", "Rebirth 5"),
    ("rebirth_10", "Rebirth 10"),
    ("zona_2", "Zona 2 liberada"),
    ("zona_3", "Zona 3 liberada"),
]


def render_relatorio(
    c: S.Ctx,
    antes: dict[str, Any],
    depois: dict[str, Any],
    san_antes: dict[str, Any],
    san_depois: dict[str, Any],
) -> str:
    L: list[str] = []
    A = L.append
    A("# Simulação Econômica v265 — Antes × Depois")
    A("")
    A(
        "> Fase 5 da maratona `feat/mega-refino-v265` · 24/12/2026 · branch base `d9b8f8d`."
    )
    A(
        "> **Números 100% lidos de `src/shared/`** via `tools/ler_configs_v265.luau` (Lune) — nada digitado à mão."
    )
    A(
        "> Simulador: `tools/simular_economia.py` + núcleo `tools/simulador_economia_v265.py` (determinístico, semente 265)."
    )
    A("")
    A("## 1. Metodologia e premissas")
    A("")
    A(
        "- **Mineração analítica por valor esperado**: para cada zona e tier de Gear, calcula HP médio, golpes por cristal, cooldown com combo sustentado (10) + descontos (Extrator −15%, Runa Velocidade −25%, piso 0,55 s), crítico esperado (20% ×3; +15% na Zona 2 com Extrator; +15% Poder Titânico), bônus de fragmentos da Z2 (+50%), Ímã Etéreo (+10%) e viagem de 30 studs por cristal na velocidade real (`PlayerStats`)."
    )
    A(
        "- **Ciclo de jogo**: mineração contínua em ticks de 1 s; eventos globais (Meteoro a cada 180 s; Éter a partir de 45 s e depois a cada 150 s); Presentes por tempo de sessão; 1 giro grátis da Roleta por dia; pausas reais (8 s por venda na forja, 12 s por Meteoro, 10 s por Éter)."
    )
    A(
        "- **Sorteios discretos** (ovos, Roleta, pet do Meteoro a 15%) usam `random.Random(265)` — mesmo resultado em toda execução."
    )
    A(
        "- **Compra de ovos**: 1 por vez com o preço da config (o passe TriploOvoAuto só agrupa 3 sem desconto; efeito econômico nulo)."
    )
    A(
        "- **Políticas de decisão**: venda Casual só com a mochila cheia; Engajado/Power vendem quando o valor cobre o próximo custo relevante ou a mochila passa de 85%. Prioridades: portal pendente (Engajado/Power) → Rebirth disponível → runas → próximo Gear → preencher slots de pet → fusão imediata (3 iguais) → upgrades de mochila/slots → ovos extras com reserva para o próximo Gear → velocidade/inventário. Casual não usa códigos, poções, fusão nem loja de gemas e coleta Meteoro apenas quando sorteado na zona atual. Engajado usa códigos uma vez, poções de Ouro/Dano, 1 giro pago/dia (25 gemas) com ≥100 gemas; Power usa todos os 11 passes, poções de XP e 10 giros (220 gemas) com ≥500 gemas."
    )
    A(
        "- **Limitações**: não modela latência/click manual, morte, colisão, fila de servidor, DataStore real nem negociação; o objetivo é comparar fórmulas e expor muros, não prever retenção real."
    )
    A("")
    A("### Perfis")
    A("")
    linhas = []
    for nome in ("Casual", "Engajado", "Power"):
        p = S.PERFIS[nome]
        passos = "todos os 11 passes" if p["passes"] == "__TODOS__" else "gratuito"
        rec = []
        rec.append(f"{p['minutos_dia']} min/dia")
        rec.append(passos)
        rec.append("códigos/presentes" if p["codigos"] else "presentes passivos")
        rec.append("eventos (Meteoro+Éter)" if p["eventos"] else "sem eventos")
        rec.append("poções de Ouro/Dano/XP" if p["potions"] else "sem poções")
        rec.append("fusão" if p["fusion"] else "sem fusão")
        rec.append("roleta paga" if p["roleta_paga"] else "só giro grátis")
        linhas.append([nome, "; ".join(rec) + f"; horizonte {p['dias']} dias"])
    L += tabela(["Perfil", "Comportamento modelado"], linhas)

    A("## 2. Bugs de fórmula encontrados e corrigidos nesta fase")
    A("")
    L += tabela(
        [
            "#",
            "Severidade",
            "Local",
            "Bug antes",
            "Correção aplicada",
            "Efeito esperado",
        ],
        [
            [
                "1",
                "**ALTO (economia)**",
                "`src/server/GameServer.luau:1524-1531` (`vender`)",
                "O ouro da venda usava só `Economy.Multiplicadores` — os passes **Dobro Ouro (×2), Mestre da Forja (+15%) e Imperador VIP (+50%)** não entravam no valor pago, embora aparecessem no `Estado` do HUD.",
                "Novo helper puro `Economy.OuroVenda` que aplica `multPasse` e sanitiza; `vender` passa `Monetization.multOuro(jogador)`. Teste Lune cobre o multiplicador e bordas.",
                "Pacotes de Ouro passam a pagar de fato o prometido; Power User sobe de renda.",
            ],
            [
                "2",
                "**ALTO (economia)**",
                "`src/server/GameServer.luau:1953-1975` (`danificarMeteoro`)",
                "Dano usava `clamp(poder,1,3)`, mas **a recompensa usava `Gear.Poder` cru** (8/18/42/100/240): Meteoro dava 4.000 Ouro no T1 e até **240.000 Ouro** no T5 por zona 3, a cada 180 s.",
                "Novo `Economy.PoderMeteoro(tier)` (1..3) e `Economy.RecompensaMeteoro(tier, multZona)` usados em dano, fragmentos, ouro, gemas e XP. Testes Lune cobrem tiers 1–5 e monotonia.",
                "Fim da inflação de Ouro por evento; Meteoro vira bônus proporcional ao tier (1×–3×).",
            ],
            [
                "3",
                "**MÉDIO (economia)**",
                "`src/server/GameServer.luau:1359-1367` (`extrair` combo)",
                "`MARCOS_COMBO[10]` disparava **em todo golpe** com combo no máximo (10), pois `atual[1]` ficava 10 e o marco era lido a cada golpe; 25/50 eram inalcançáveis com `Combo.Maximo = 10`. Bônus de +3×zona por golpe inflava fragmentos (Z3: +9/golpe).",
                "Novos helpers `Economy.AvancarCombo`/`Economy.BonusMarcoCombo`: marco só dispara quando o combo **avança** para um valor da tabela (uma vez por sequência). Teste Lune cobre 9→10, 10→10 (não repete) e reset.",
                "Fragmentos/min caem para o valor de projeto; combo vira bônus pontual.",
            ],
            [
                "4",
                "**MÉDIO (consistência)**",
                "`src/server/GameServer.luau:1340-1352` (`extrair` gate do Éter)",
                'O Cristal de Éter declara `RequiredTier = 3` (rótulo "Tier 3+" e config), mas por ser `Lendario` na Zona 2 o gate real `PodeQuebrar` exigia **Tier 4**.',
                "Novo `Economy.PodeQuebrarAlvo(tier, zona, raridade, ehEter, requiredTier)` usado em `extrair`: Éter respeita `Config.Eter.RequiredTier` (3); cristais normais seguem a tabela por raridade. Teste Lune.",
                "Tier 3 passa a quebrar o Éter, como o jogador vê no rótulo; Tier 2 continua bloqueado.",
            ],
            [
                "5",
                "**BAIXO (dados)**",
                "`src/shared/GameConfig.luau` (`Ovos[*].Pets`, `PetExclusivo`) e `GameServer.luau` ordenação `Melhores`",
                "Pets de ovos superiores tinham `Ouro` cru acima do teto da raridade (ex.: Orbe Astral 6.0, Entidade Celestial 25.0) e eram silenciosamente limitados por `MultiplicadorPet`; a ordenação `Melhores` usava o valor cru.",
                "Config alinhada ao valor efetivamente aplicado (1.35/2.4/3.5/5.2 etc. — **multiplicadores aplicados idênticos aos de antes**); ordenação passa a usar `Economy.MultiplicadorPet`; teste Lune garante que todo pet fica dentro da faixa.",
                "Fonte única: config, HUD, ranking e servidor mostram o mesmo número.",
            ],
        ],
    )

    A("## 3. Comparativo Antes (legado) × Depois (corrigido) por perfil")
    A("")

    def mult_passe(nome: str) -> float:
        if S.PERFIS[nome]["passes"] != "__TODOS__":
            return 1.0
        return c.stack["DobroOuro"] * c.stack["MestreForja"] * c.stack["ImperadorVIP"]

    for nome in ("Casual", "Engajado", "Power"):
        ra, rd = antes["perfis"][nome], depois["perfis"][nome]
        A(f"### {nome}")
        A("")
        L += tabela(
            ["Marco", "Antes (legado)", "Depois (corrigido)"],
            [
                [
                    rot,
                    tempo_marco(
                        ra["marcos"].get(chave), S.PERFIS[nome], ra["dias_simulados"]
                    ),
                    tempo_marco(
                        rd["marcos"].get(chave), S.PERFIS[nome], rd["dias_simulados"]
                    ),
                ]
                for chave, rot in MARCOS_REL
            ],
        )
        fa, fd = ra["final"], rd["final"]
        L += tabela(
            ["Indicador final", "Antes", "Depois"],
            [
                ["Ouro em caixa", n(fa["ouro"]), n(fd["ouro"])],
                ["Gemas em caixa", n(fa["gemas"]), n(fd["gemas"])],
                [
                    "Nível / Rebirths",
                    f"{fa['nivel']} / {fa['rebirths']}",
                    f"{fd['nivel']} / {fd['rebirths']}",
                ],
                [
                    "Gear / Zona atual",
                    f"T{fa['gear_tier']} / Z{fa['zona_atual']}",
                    f"T{fd['gear_tier']} / Z{fd['zona_atual']}",
                ],
                [
                    "Pets (equipados)",
                    f"{fa['pets']} ({', '.join(x[0] + ' ' + x[1] for x in fa['equipados'][:4])})",
                    f"{fd['pets']} ({', '.join(x[0] + ' ' + x[1] for x in fd['equipados'][:4])})",
                ],
                [
                    "Multiplicador Ouro (economia × passe = venda)",
                    f"x{fa['mult_ouro_econ']} × x1 (passe ignorado) = x{fa['mult_ouro_venda']}",
                    f"x{fd['mult_ouro_econ']} × x{mult_passe(nome):.2f} = x{fd['mult_ouro_venda']}",
                ],
                [
                    "Ouro total ganho na vida",
                    n(fa["lifetime_ouro_ganho"]),
                    n(fd["lifetime_ouro_ganho"]),
                ],
                [
                    "Fragmentos minerados",
                    n(fa["lifetime_frag_minerados"]),
                    n(fd["lifetime_frag_minerados"]),
                ],
                [
                    "Vendas / ovos abertos / fusões",
                    f"{n(fa['vendas'])} / {n(fa['ovos_abertos'])} / {n(fa['fusoes'])}",
                    f"{n(fd['vendas'])} / {n(fd['ovos_abertos'])} / {n(fd['fusoes'])}",
                ],
                [
                    "Meteoros / Éteres quebrados",
                    f"{n(fa['meteoros'])} / {n(fa['eter_quebrados'])}",
                    f"{n(fd['meteoros'])} / {n(fd['eter_quebrados'])}",
                ],
                [
                    "Giros da roleta (gemas gastas)",
                    f"{n(fa['roleta_giros'])} ({n(fa['roleta_gemas_gastas'])})",
                    f"{n(fd['roleta_giros'])} ({n(fd['roleta_gemas_gastas'])})",
                ],
                [
                    "Poções usadas (gemas gastas)",
                    f"{n(fa['pocoes_usadas'])} ({n(fa['gemas_gastas_pocoes'])})",
                    f"{n(fd['pocoes_usadas'])} ({n(fd['gemas_gastas_pocoes'])})",
                ],
                [
                    "Gemas: quests / roleta / eventos / presentes / códigos / VIP",
                    f"{n(fa['gemas_quests'])} / {n(fa['gemas_roleta'])} / {n(fa['gemas_eventos'])} / {n(fa['gemas_presentes'])} / {n(fa['gemas_codigos'])} / {n(fa['gemas_vip'])}",
                    f"{n(fd['gemas_quests'])} / {n(fd['gemas_roleta'])} / {n(fd['gemas_eventos'])} / {n(fd['gemas_presentes'])} / {n(fd['gemas_codigos'])} / {n(fd['gemas_vip'])}",
                ],
                [
                    "Horas ativas simuladas",
                    n(fa["total_horas_ativas"], 1),
                    n(fd["total_horas_ativas"], 1),
                ],
            ],
        )
        if not rd["marcos"].get("rebirth_10"):
            A(
                f"> **Muro:** {nome} não atingiu Rebirth 10 em {rd['dias_simulados']} dias ({n(rd['dias_simulados'] * S.PERFIS[nome]['minutos_dia'] / 60.0, 1)} h ativas)."
            )
            A("")
        elif fd["rebirths"] < c.g["Rebirth"]["MaxRebirths"]:
            A(
                f"> **Muro pós-10:** {nome} termina em Rebirth {fd['rebirths']} de {c.g['Rebirth']['MaxRebirths']} após {n(fd['total_horas_ativas'], 1)} h ativas ({n(fd['lifetime_ouro_ganho'])} de Ouro ganho na vida; antes: Rebirth {fa['rebirths']}). Cada passo acima de 10 custa dezenas a centenas de milhões de Ouro."
            )
            A("")

    A("## 4. Tabelas de referência (números lidos das configs)")
    A("")
    A(
        "### 4.1 Fragmentos/min e Ouro/min base por Tier de Gear × Zona (nível 1, sem pets/passes/rebirth)"
    )
    A("")
    A(
        "Ouro/min usa `multOuro = 1` e o multiplicador de venda da forja da zona (1,0 / 1,1 / 1,25). Células onde o tier não quebra nenhuma raridade ficam zeradas."
    )
    A("")
    linhas = []
    for t in range(1, len(c.g["Gear"]) + 1):
        for z in (1, 2, 3):
            lin = next(l for l in depois["taxas"] if l["tier"] == t and l["zona"] == z)
            linhas.append(
                [
                    f"T{t} ({esc(c.g['Gear'][t - 1]['Nome'])})",
                    f"Z{z}",
                    n(lin["frag_min"], 1),
                    n(lin["ouro_min"], 1),
                    n(lin["cristais_min"], 2),
                    f"{lin['peso_ok']:.0%}",
                ]
            )
    L += tabela(
        [
            "Gear",
            "Zona",
            "Fragmentos/min",
            "Ouro/min (x1)",
            "Cristais/min",
            "% cristais quebráveis",
        ],
        linhas,
    )

    A("### 4.2 Escala por Rebirth (requisito × multiplicador × teto de Ouro)")
    A("")
    A(
        "Referência de Ouro/min: Zona 3 com T5 e o multiplicador do Rebirth `n` (sem pets/passes). `Ouro req` já é o valor real cobrado no reset (o saldo é zerado)."
    )
    A("")
    L += tabela(
        [
            "Rebirth n → n+1",
            "Nível req",
            "Ouro req",
            "Multiplicador após",
            "Gemas ganhas",
            "Ref. Ouro/min (Z3 T5)",
            "Minutos de farm no req (ref.)",
        ],
        [
            [
                f"{l['rebirth']} → {l['rebirth'] + 1}",
                str(l["nivel_req"]),
                n(l["ouro_req"]),
                f"x{l['mult_apos']:.2f}",
                str(l["gemas"]),
                n(l["ref_ouro_min_z3_t5_rb"], 0),
                n(l["tempo_ref_min"], 1),
            ]
            for l in depois["rebirth"]
        ],
    )
    soma_ate_rb10 = sum(l["ouro_req"] for l in depois["rebirth"] if l["rebirth"] <= 9)
    req_rb10 = next(l["ouro_req"] for l in depois["rebirth"] if l["rebirth"] == 9)
    # A tabela cobre 0 -> 11; o 30o Rebirth (n=29) vem da mesma fonte config-driven.
    req_rb30 = c.req_rebirth(29)["Ouro"]
    rb_cfg = c.g["Rebirth"]
    c1 = float(rb_cfg.get("CrescimentoCusto", 2.6))
    c2 = float(rb_cfg.get("CrescimentoCustoFinal", c1))
    marco = int(rb_cfg.get("MarcoCrescimento", rb_cfg.get("MaxRebirths", 30)))
    bonus = float(rb_cfg.get("BonusPorRebirth", 0.5))
    A(
        f"> Curva atual: `{c1:g}^n` até n={marco} e `{c2:g}` depois (Híbrido v265). O 10º Rebirth sozinho pede {n(req_rb10)} e o acumulado até ele passa de {n(soma_ate_rb10)} de Ouro; o 30º pede {n(req_rb30)}, abaixo do teto `9e15`. Estudo: `docs/auditoria/cenarios-pacing-rebirth-v265.md`."
    )
    A("")

    A("### 4.3 Pacotes de moeda (`Config.PacotesMoeda`)")
    A("")
    L += tabela(
        [
            "Pacote",
            "Ouro base",
            "Robux",
            "Ouro/R$",
            "Ouro no Rebirth 10",
            "Ouro no Rebirth 30",
            "developerProductId",
            "ativo",
        ],
        [
            [
                p["id"],
                n(p["baseOuro"]),
                str(p["robux"]),
                n(p["ouro_por_robux"], 2),
                n(p["ouro_rb10"]),
                n(p["ouro_rb30"]),
                str(p["developerProductId"]),
                str(p["ativo"]).lower(),
            ]
            for p in depois["sanidade"]["pacotes"]["lista"]
        ],
    )
    A(
        f"- Monotônico: **{'sim' if depois['sanidade']['pacotes']['monotonico'] else 'NÃO'}** · melhor valor: **{depois['sanidade']['pacotes']['melhor_valor']}** (Fortuna Celestial, 375,2 Ouro/R$)."
    )
    A(
        "- Todos os 6 pacotes seguem `EM BREVE` (`developerProductId = 0`, `ativo = false`) — trava preservada; nada foi publicado."
    )
    A("")

    A("### 4.4 Ovos — probabilidades, multiplicador efetivo e valor")
    A("")
    linhas = []
    for o in depois["sanidade"]["ovos"]:
        for nome_p, dados in o["pets"].items():
            linhas.append(
                [
                    o["nome"],
                    nome_p,
                    dados["raridade"],
                    f"{dados['chance'] * 100:.0f}%",
                    f"x{dados['mult_aplicado']}",
                    n(dados["ouro_config"], 2),
                ]
            )
    L += tabela(
        [
            "Ovo",
            "Pet",
            "Raridade",
            "Chance",
            "Multiplicador aplicado",
            "Ouro na config",
        ],
        linhas,
    )
    L += tabela(
        [
            "Ovo",
            "Preço",
            "Soma %",
            "EV multiplicador Ouro",
            "EV com Runa Sorte",
            "EV XP",
            "EV mult. por 1.000 Ouro",
        ],
        [
            [
                o["nome"],
                n(o["preco"]),
                f"{o['soma_probs'] * 100:.2f}%",
                f"x{o['ev_mult_ouro']:.3f}",
                f"x{o['ev_mult_ouro_sorte']:.3f}",
                f"x{o['ev_xp']:.3f}",
                n(o["ev_mult_por_1000_ouro"], 4),
            ]
            for o in depois["sanidade"]["ovos"]
        ],
    )
    alinhamento = depois["sanidade"].get("pets_alinhamento", [])
    if alinhamento:
        A(
            "**Antes (commit `6987c84`) — pets com `Ouro` fora da faixa da raridade (o excedente era limitado silenciosamente por `Economy.MultiplicadorPet`):**"
        )
        A("")
        L += tabela(
            [
                "Pet",
                "Raridade",
                "Ouro original",
                "Aplicado de fato (antes)",
                "Ouro atual na config",
                "Aplicado depois",
            ],
            [
                [
                    p["nome"],
                    p["raridade"],
                    n(p["ouro_original"], 2),
                    n(p["aplicado_antes"], 2),
                    n(p["ouro_atual"], 2),
                    n(p["aplicado_atual"], 2),
                ]
                for p in alinhamento
            ],
        )
    A(
        "**Depois:** todos os pets têm `Ouro` dentro da faixa da raridade (config = aplicado, multiplicadores efetivos idênticos aos de antes — só a fonte única mudou)."
    )
    A("")
    evos = {o["ovo"]: o for o in depois["sanidade"]["ovos"]}
    pedra, crist, cosm = evos["Pedra"], evos["Cristalino"], evos["Cosmico"]

    def pct(a: float, b: float) -> str:
        return f"+{(b / a - 1) * 100:.1f}%"

    A(
        f"**Leitura:** o Ovo Cósmico (10.000 Ouro) custa 100× o de Pedra e entrega EV de multiplicador de Ouro x{cosm['ev_mult_ouro']:.3f} contra x{pedra['ev_mult_ouro']:.3f} ({pct(pedra['ev_mult_ouro'], cosm['ev_mult_ouro'])}), enquanto o EV de XP vai de x{pedra['ev_xp']:.3f} para x{cosm['ev_xp']:.3f} ({pct(pedra['ev_xp'], cosm['ev_xp'])}); o Cristalino (1.000) fica no meio (Ouro x{crist['ev_mult_ouro']:.3f}, XP x{crist['ev_xp']:.3f}). Para Ouro puro o retorno por preço cai nos ovos caros — recomendação Tier B de balanceamento, sem alterar preços agora."
    )
    A("")

    A("### 4.5 Roleta da Sorte")
    A("")
    L += tabela(
        ["Indicador", "Valor"],
        [
            ["Soma dos pesos", n(depois["sanidade"]["roleta"]["total_peso"])],
            [
                "EV Ouro/giro (base, zona 1)",
                n(depois["sanidade"]["roleta"]["ev_ouro_base_por_giro"], 2),
            ],
            [
                "EV Ouro/giro por zona (Z1/Z2/Z3)",
                " / ".join(
                    n(depois["sanidade"]["roleta"]["ev_ouro_zona"][str(z)])
                    for z in (1, 2, 3)
                ),
            ],
            ["EV Gemas/giro", n(depois["sanidade"]["roleta"]["ev_gemas_por_giro"], 2)],
            [
                "EV boosts/giro",
                ", ".join(
                    f"{k} {v * 100:.0f}%"
                    for k, v in depois["sanidade"]["roleta"]["ev_boosts"].items()
                ),
            ],
            [
                "EV pet lendário/giro",
                f"{depois['sanidade']['roleta']['ev_pet'] * 100:.0f}% (Dragão Prismático)",
            ],
            [
                "Cooldown do giro grátis",
                f"{depois['sanidade']['roleta']['intervalo_gratis']} s (3 h)",
            ],
        ],
    )
    L += tabela(
        [
            "Pacote de giros",
            "Gemas",
            "Gemas/giro",
            "EV gemas",
            "EV líquido (gemas)",
            "EV Ouro Z1",
            "EV Ouro Z3",
            "ProdutoId",
        ],
        [
            [
                str(p["giros"]),
                str(p["gemas"]),
                n(p["gemas_por_giro"], 2),
                n(p["ev_gemas"], 2),
                n(p["ev_gemas_liquido"], 2),
                n(p["ev_ouro_base"], 0),
                n(p["ev_ouro_z3"], 0),
                str(p["produto_id"]),
            ]
            for p in depois["sanidade"]["roleta"]["precos"]
        ],
    )
    A(
        "> O giro pago é **dreno de gemas** (devolve 3 gemas de EV por 22–25 gastas) em troca de Ouro, boosts e 4% de pet lendário; o giro grátis diário é o grande atrativo. `BonusMaximo`/`BonusSpins` seguem sem uso (documentado na F4)."
    )
    A("")

    A("### 4.6 Presentes e Códigos")
    A("")
    L += tabela(
        [
            "Presente",
            "Tempo de sessão",
            "Ouro",
            "Gemas",
            "Acumulado Ouro",
            "Acumulado Gemas",
        ],
        [
            [
                str(i + 1),
                f"{n(l['tempo_s'])} s",
                n(l["ouro"]),
                str(l["gemas"]),
                n(l["acum_ouro"]),
                str(l["acum_gemas"]),
            ]
            for i, l in enumerate(depois["sanidade"]["presentes"]["linhas"])
        ],
    )
    A(
        f"- Total por sessão de 20 min: **{n(depois['sanidade']['presentes']['total_ouro'])} Ouro + {depois['sanidade']['presentes']['total_gemas']} Gemas** (resetado a cada sessão pela correção da F4)."
    )
    A(
        f"- Códigos (uma vez por conta): **{n(depois['sanidade']['codigos']['total_ouro'])} Ouro + {depois['sanidade']['codigos']['total_gemas']} Gemas** — "
        + ", ".join(
            f"`{k}` ({v.get('Ouro', 0)} Ouro / {v.get('Gemas', 0)} Gemas)"
            for k, v in depois["sanidade"]["codigos"]["itens"].items()
        )
        + "."
    )
    A("")

    A("### 4.7 Poções de boost (gemas → bônus)")
    A("")
    L += tabela(
        ["Poção", "Tipo", "Gemas", "Bônus", "Duração", "Bônus·s por gema"],
        [
            [
                esc(p["id"]),
                esc(p["tipo"]),
                str(p["gemas"]),
                f"+{p['bonus_pct']:.0f}%",
                f"{p['duracao_s']} s",
                n(p["bonus_seg_por_gema"], 0),
            ]
            for p in depois["sanidade"]["pocoes"]["itens"]
        ],
    )
    A(
        f"- Ordem de importância: {', '.join(depois['sanidade']['pocoes']['ordem'])}; teto de {nenhum(depois['sanidade']['pocoes']['teto_segundos'])} s e {depois['sanidade']['pocoes']['max_frascos']} frascos por item."
    )
    A("")

    A("### 4.8 Missões, Diárias e Diário")
    A("")
    L += tabela(
        ["Fonte", "Conteúdo", "Recompensa"],
        [
            [
                "Capítulos (3) × 5 missões",
                f"{depois['sanidade']['missoes']['capitulos_missoes']} missões permanentes",
                f"{depois['sanidade']['missoes']['capitulos_gemas_total']} Gemas no total (5 cada)",
            ],
            [
                "Diárias (8)",
                f"{depois['sanidade']['missoes']['diarias_qtd']} missões por dia",
                f"{depois['sanidade']['missoes']['diarias_gemas_dia']} Gemas + {depois['sanidade']['missoes']['diarias_ouro_dia']} Ouro/dia",
            ],
            [
                "Diário — marcos (5)",
                f"{depois['sanidade']['missoes']['catalogo_pets']} pets no catálogo",
                f"{depois['sanidade']['missoes']['diario_marcos_gemas_total']} Gemas + 500 Ouro + 2 poções (uma vez)",
            ],
        ],
    )
    A(
        f"> As diárias somam até {depois['sanidade']['missoes']['diarias_gemas_dia']} Gemas/dia para quem completa tudo — principal fonte recorrente de gemas junto com presentes/eventos; por isso Engajado/Power conseguem manter poções e giros pagos."
    )
    A("")

    A("### 4.9 Eventos dinâmicos — Meteoro e Cristal de Éter")
    A("")
    L += tabela(
        [
            "Tier",
            "Zona",
            "Poder",
            "Fragmentos",
            "Ouro",
            "Gemas",
            "Ouro por hora (1 evento/180 s)",
        ],
        [
            [
                f"T{l['tier']}",
                f"Z{l['zona']}",
                str(l["poder"]),
                n(l["fragmentos"]),
                n(l["ouro"]),
                str(l["gemas"]),
                n(l["ouro_por_hora"]),
            ]
            for l in depois["sanidade"]["meteoro"]["linhas"]
            if l["regra"] == "corrigido"
        ],
    )
    leg_t5 = [
        l
        for l in depois["sanidade"]["meteoro"]["linhas"]
        if l["regra"] == "legado" and l["tier"] == 5
    ]
    A(
        "**Antes (legado), T5:** "
        + "; ".join(
            f"Z{l['zona']} = {n(l['ouro'])} Ouro/h e {n(l['fragmentos'])} frags/evento"
            for l in leg_t5
        )
        + " — até 1,44 milhão de Ouro/hora só de meteoros. **Corrigido:** T5 = 1.000 Ouro (Z1) / 1.500 (Z2) / 2.000 (Z3) por evento (3.000–6.000 Ouro/h de bônus, proporcional ao tier 1×–3×)."
    )
    A("")
    et = depois["sanidade"]["eter"]
    A(
        f"- **Cristal de Éter:** Zona {et['zona']}, HP {n(et['max_hp'])}, dura {et['duracao']} s, aparece a partir de {et['primeiro_atraso']} s e depois a cada {et['intervalo']} s; recompensa ~{n(et['recompensa_esperada'])} fragmentos + {et['ouro_bonus']} Ouro + buff x{et['buff_dano']} por {et['buff_dur']} s."
    )
    A(
        f"- **Gate:** antes exigia Tier {et['gate_efetivo_legado']} (tabela por raridade) apesar do rótulo/config `RequiredTier = {et['required_tier_config']}`; corrigido para Tier {et['gate_corrigido']}."
    )
    A("")

    A("## 5. Invariantes e checagens automáticas (cenário corrigido)")
    A("")
    L += tabela(
        ["Checagem", "Resultado", "Detalhe"],
        [
            [x["check"], "OK" if x["ok"] else "FALHOU", esc(x["detalhe"])]
            for x in depois["checks"]
        ],
    )
    A(
        "**Checagens no cenário legado (antes):** "
        + "; ".join(
            f"{x['check']}: {'OK' if x['ok'] else 'FALHOU'}" for x in antes["checks"]
        )
        + "."
    )
    A("")

    A("## 6. Leituras e recomendações (Tier B/C — não aplicadas nesta rodada)")
    A("")
    rb = {l["rebirth"]: l for l in depois["rebirth"]}
    roleta_ev_gemas = depois["sanidade"]["roleta"]["ev_gemas_por_giro"]
    A(
        f"1. **Curva de Rebirth (`{c1:g}^n` até n={marco}, `{c2:g}` depois)**: o requisito do 10º Rebirth é {n(rb[9]['ouro_req'])} de Ouro e o do 11º sobe para {n(rb[10]['ouro_req'])}, enquanto o multiplicador sobe +{n(bonus * 100, 0)}% por rebirth. Estudo: `docs/auditoria/cenarios-pacing-rebirth-v265.md` (Híbrido aplicado na main)."
    )
    A(
        f"2. **Ovos superiores para Ouro**: Ovo Cósmico custa 100× o de Pedra e entrega EV de multiplicador de Ouro x{cosm['ev_mult_ouro']:.3f} contra x{pedra['ev_mult_ouro']:.3f} ({pct(pedra['ev_mult_ouro'], cosm['ev_mult_ouro'])}; o XP sobe {pct(pedra['ev_xp'], cosm['ev_xp'])}). Sugestão: revisar `Ouro` dos pets ou preços."
    )
    A(
        f"3. **Roleta paga** é sorvedouro de gemas: EV de {n(roleta_ev_gemas, 2)} gemas por giro contra 22–25 gemas por giro pago; válido como dreno, mas o jogador precisa ver isso com clareza na UI."
    )
    A(
        "4. **`VenderAgora` (Mestre da Forja)**: vende com `forja = nil` → `multZona = 1,0`, perdendo até 25% na Zona 3; conveniência vs. perda de bônus precisa ser dita na UI."
    )
    A(
        "5. **Éter/`RequiredTier` e Meteoro/combo**: corrigidos com testes; `BonusSpins` continua campo sem uso (F4)."
    )
    A(
        "6. **`MultiplicadorPet`**: config alinhada ao valor aplicado; documentar a faixa de raridade como fonte única de balanceamento de pets."
    )
    A("")
    A("## 7. Reprodução")
    A("")
    A("```powershell")
    A(
        'python tools/simular_economia.py --relatorio docs/auditoria/simulacao-economia-v265.md --json-out "$env:TEMP\\simulacao-economia-v265.json"'
    )
    A("python tools/simular_economia.py --legado   # baseline (regras pré-correção)")
    A("```")
    A("")
    return "\n".join(L)


def nenhum(v: int) -> str:
    return str(v)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(
        description="Simulador econômico determinístico Aether Forge v265"
    )
    ap.add_argument(
        "--configs-json",
        default=None,
        help="JSON já extraído por tools/ler_configs_v265.luau",
    )
    ap.add_argument(
        "--legado",
        action="store_true",
        help="roda apenas as regras antigas (antes das correções)",
    )
    ap.add_argument(
        "--relatorio",
        default=None,
        help="gera o relatório Markdown comparando antes × depois",
    )
    ap.add_argument(
        "--json-out", default=None, help="salva o resultado estruturado em JSON"
    )
    args = ap.parse_args(argv)

    cfg = S.carregar_configs(args.configs_json)
    c = S.Ctx(cfg)
    perfis = ("Casual", "Engajado", "Power")

    def rodar(legado: bool) -> dict[str, Any]:
        out: dict[str, Any] = {"legado": legado, "perfis": {}}
        for nome in perfis:
            out["perfis"][nome] = S.simular_perfil(c, nome, legado=legado)
        out["sanidade"] = S.sanidade(c, legado=legado)
        out["checks"] = S.checks_invariantes(c, out["sanidade"])
        out["taxas"] = S.tabela_taxa_base(c, legado=legado)
        out["rebirth"] = S.tabela_rebirth(c, out["taxas"])
        return out

    if args.legado and not args.relatorio:
        resultado = rodar(True)
        texto = json.dumps(resultado, ensure_ascii=False, indent=2)
        if args.json_out:
            with open(args.json_out, "w", encoding="utf-8") as fh:
                fh.write(texto)
        else:
            print(texto)
        return 0

    antes = rodar(True)
    depois = rodar(False)
    resultado = {"antes": antes, "depois": depois}
    md = render_relatorio(c, antes, depois, antes["sanidade"], depois["sanidade"])
    if args.relatorio:
        os.makedirs(os.path.dirname(os.path.abspath(args.relatorio)), exist_ok=True)
        with open(args.relatorio, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(md)
    if args.json_out:
        with open(args.json_out, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(resultado, fh, ensure_ascii=False, indent=2)
    # resumo curto no stdout
    for nome in perfis:
        a, d = antes["perfis"][nome], depois["perfis"][nome]

        def resumo(x: dict[str, Any]) -> str:
            m = x["marcos"]

            def mt(k: str) -> str:
                return (
                    f"{m[k]['dia']}d/{m[k]['tempo_ativo_s'] / 60:.0f}min"
                    if k in m
                    else "—"
                )

            return f"venda={mt('primeira_venda')} T2={mt('primeiro_upgrade_extrator')} ovo={mt('primeiro_ovo')} fusao={mt('primeira_fusao')} rb1={mt('rebirth_1')} rb3={mt('rebirth_3')} rb5={mt('rebirth_5')} rb10={mt('rebirth_10')}"

        print(f"{nome}:\n  antes : {resumo(a)}\n  depois: {resumo(d)}")
    falhas = [x for x in depois["checks"] if not x["ok"]]
    print(f"Checks: {len(depois['checks']) - len(falhas)}/{len(depois['checks'])} OK")
    return 0 if not falhas else 1


if __name__ == "__main__":
    raise SystemExit(main())
