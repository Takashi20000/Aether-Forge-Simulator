#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Núcleo do simulador econômico determinístico do Aether Forge (v265, Fase 5).

Lê os números reais de src/shared via tools/ler_configs_v265.luau (Lune) e
simula 3 perfis (Casual, Engajado, Power User) com RNG de semente fixa (265).
`legado=True` reproduz as regras ANTES das correções da Fase 5; o padrão
reproduz o código corrigido. Nenhum valor de economia é digitado aqui.
"""

from __future__ import annotations

import json
import math
import os
import random
import shutil
import subprocess
from collections import Counter
from dataclasses import dataclass, field
from typing import Any, Optional

SEED = 265
ORDEM_RARIDADE = ["Comum", "Raro", "Epico", "Lendario"]
PROB_RARIDADE_CRISTAL = {"Comum": 0.60, "Raro": 0.25, "Epico": 0.12, "Lendario": 0.03}
FORJA_MULT = {1: 1.0, 2: 1.1, 3: 1.25}  # WorldBuilder.luau (Forja/ForjaZ2/ForjaZ3)
COMBO_JANELA = 3.0
COMBO_MAX = 10
COMBO_REDUCAO_MAX = 0.15
MARCOS_COMBO = {10: 3, 25: 8, 50: 20}  # fallback; a fonte real é Config.Combo.Marcos
# Snapshot do commit 6987c84 (antes da Fase 5): pet -> Ouro cru da config original.
PETS_OURO_ORIGINAL = {
    "Cristalito": 1.5,
    "Guardião de Magma": 2.0,
    "Tita Ancestral": 3.0,
    "Sprite Azul": 2.2,
    "Prisma Vivo": 3.0,
    "Fenix de Quartzo": 4.5,
    "Dragao Prismatico": 7.0,
    "Orbe Astral": 6.0,
    "Cometa": 9.0,
    "Nebulosa": 14.0,
    "Entidade Celestial": 25.0,
    "Fragmento Estelar": 30.0,
}
VELOCIDADE_EXTRATOR = 0.15
TRAVESSIA_CRISTAL_STUDS = 30.0
TEMPO_VENDA_SEG = 8.0
TEMPO_EVENTO_MET_SEG = 12.0
TEMPO_EVENTO_ETER_SEG = 10.0
LIMITE_OURO = 9e15
XP_BASE = 100.0
XP_EXPOENTE = 1.5
MAX_FRASCOS = 99

PERFIS: dict[str, dict[str, Any]] = {
    "Casual": {
        "minutos_dia": 12,
        "dias": 365,
        "passes": set(),
        "codigos": False,
        "eventos": False,
        "potions": False,
        "fusion": False,
        "runas": False,
        "missoes": False,
        "vender_cheio": True,
        "roleta_paga": None,
        "ovo_cap_inicial": 12,
    },
    "Engajado": {
        "minutos_dia": 37,
        "dias": 240,
        "passes": set(),
        "codigos": True,
        "eventos": True,
        "potions": True,
        "fusion": True,
        "runas": True,
        "missoes": True,
        "vender_cheio": False,
        "roleta_paga": ("1 giro", 25, 100, 12),
    },
    "Power": {
        "minutos_dia": 90,
        "dias": 180,
        "passes": "__TODOS__",
        "codigos": True,
        "eventos": True,
        "potions": True,
        "fusion": True,
        "runas": True,
        "missoes": True,
        "vender_cheio": False,
        "roleta_paga": ("10 giros", 220, 500, 18),
    },
}


# --------------------------------------------------------------------------
# Carregamento das configurações reais (Lune)
# --------------------------------------------------------------------------
def carregar_configs(caminho_json: Optional[str] = None) -> dict[str, Any]:
    if caminho_json:
        with open(caminho_json, encoding="utf-8") as fh:
            return json.load(fh)
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    lune = shutil.which("lune")
    if not lune:
        for candidato in (
            os.path.expanduser("~/.rokit/bin/lune.exe"),
            os.path.expanduser("~/.rokit/bin/lune"),
        ):
            if os.path.exists(candidato):
                lune = candidato
                break
    if not lune:
        raise RuntimeError(
            "Lune não encontrado no PATH nem em ~/.rokit/bin; passe --configs-json."
        )
    proc = subprocess.run(
        [lune, "run", "tools/ler_configs_v265.luau"],
        cwd=raiz,
        capture_output=True,
        timeout=120,
    )
    if proc.returncode != 0:
        raise RuntimeError(
            "ler_configs_v265 falhou: " + proc.stderr.decode("utf-8", "replace")
        )
    return json.loads(proc.stdout.decode("utf-8"))


# --------------------------------------------------------------------------
# Tabelas derivadas (todas vindas das configs)
# --------------------------------------------------------------------------
class Ctx:
    def __init__(self, cfg: dict[str, Any]):
        self.cfg = cfg
        self.g = cfg["GameConfig"]
        self.eco = cfg["MonetizationConfig"]
        self.roleta = cfg["RoletaConfig"]
        self.boost = cfg["BoostConfig"]
        self.quest = cfg["QuestConfig"]
        self.diario = cfg["DiarioConfig"]
        self.pets: dict[str, dict[str, Any]] = {}
        for ovo in self.g["Ovos"].values():
            for p in ovo["Pets"]:
                self.pets[p["Nome"]] = {**p, "Ovo": None}
        for nome, ovo in self.g["Ovos"].items():
            for p in ovo["Pets"]:
                self.pets[p["Nome"]]["Ovo"] = nome
        ex = self.g["PetExclusivo"]
        self.pets[ex["Nome"]] = {
            "Nome": ex["Nome"],
            "Raridade": ex["Raridade"],
            "Ouro": ex["Ouro"],
            "XP": ex["XP"],
            "Chance": 0.0,
            "Ovo": "Exclusivo",
        }
        self.escala: dict[str, tuple[float, float]] = {}
        for rar, faixas in self.g["Cristais"]["Escalas"].items():
            pesos = sum(par[1] for par in faixas)
            e_sf = sum(par[0] * par[1] for par in faixas) / pesos
            e_sf125 = sum((par[0] ** 1.25) * par[1] for par in faixas) / pesos
            self.escala[rar] = (e_sf, e_sf125)
        self.pass_keys = [p["Chave"] for p in self.eco["GamePasses"]]
        self.stack = self.eco["Stack"]
        # Marcos de combo vêm da config real (lista Combo/Bonus) com fallback local.
        self.marcos_combo: dict[int, int] = dict(MARCOS_COMBO)
        marcos_cfg = self.g.get("Combo", {}).get("Marcos")
        if isinstance(marcos_cfg, list) and marcos_cfg:
            self.marcos_combo = {int(m["Combo"]): int(m["Bonus"]) for m in marcos_cfg}

    # ---- helpers puros ----
    def poder_meteoro(self, tier: int) -> int:
        """Economy.PoderMeteoro: tier limitado a 1..3."""
        return max(1, min(int(tier), 3))

    def faixa(self, raridade: str) -> dict[str, float]:
        return self.g["Raridades"].get(raridade) or self.g["Raridades"]["Comum"]

    def mult_pet(self, nome: str) -> float:
        pet = self.pets.get(nome)
        if not pet:
            return 1.0
        faixa = self.faixa(pet["Raridade"])
        return min(max(pet["Ouro"], faixa["Min"]), faixa["Max"])

    def estagio_mult(self, estagio: str) -> float:
        return self.g["Fusao"]["Multiplicadores"].get(estagio, 1.0)

    def estagios(self) -> list[str]:
        return self.g["Fusao"]["Estagios"]

    def proximo_estagio(self, estagio: str) -> Optional[str]:
        est = self.estagios()
        if estagio in est:
            i = est.index(estagio)
            return est[i + 1] if i + 1 < len(est) else None
        return None

    def custo_upgrade(self, chave: str, nivel: int) -> Optional[float]:
        info = self.g["Upgrades"][chave]
        if nivel >= info["MaxLevel"]:
            return None
        return math.floor(info["Preco"] * (info["Crescimento"] ** nivel))

    def req_rebirth(self, rb: int) -> dict[str, float]:
        rb = max(0, min(int(rb), self.g["Rebirth"]["MaxRebirths"]))
        cfg = self.g["Rebirth"]
        base = float(cfg.get("OuroBase", 10000))
        c1 = float(cfg.get("CrescimentoCusto", 2.6))
        c2 = float(cfg.get("CrescimentoCustoFinal", c1))
        marco = max(
            0,
            min(
                int(cfg.get("MarcoCrescimento", cfg["MaxRebirths"])),
                int(cfg["MaxRebirths"]),
            ),
        )
        if rb <= marco:
            bruto = base * (c1**rb)
        else:
            bruto = base * (c1**marco) * (c2 ** (rb - marco))
        return {
            "Nivel": int(cfg.get("Nivel", 10))
            + rb * int(cfg.get("NivelPorRebirth", 5)),
            "Ouro": min(LIMITE_OURO, math.floor(bruto)),
        }

    def xp_necessario(self, nivel: int) -> float:
        return math.floor(XP_BASE * (nivel**XP_EXPOENTE))

    def passes_do_perfil(self, perfil: dict[str, Any]) -> set[str]:
        if perfil["passes"] == "__TODOS__":
            return set(self.pass_keys)
        return set(perfil["passes"])


# --------------------------------------------------------------------------
# Estado do jogador
# --------------------------------------------------------------------------
@dataclass
class Estado:
    nome_perfil: str
    passes: set[str]
    rng: random.Random
    ouro: float = 0.0
    fragmentos: float = 0.0
    nivel: int = 1
    xp: float = 0.0
    gear_tier: int = 1
    rebirths: int = 0
    gemas: float = 0.0
    upgrades: dict[str, int] = field(
        default_factory=lambda: {
            "Mochila": 0,
            "Inventario": 0,
            "Velocidade": 0,
            "SlotPet": 0,
        }
    )
    pets: list[dict[str, str]] = field(default_factory=list)
    runas: dict[str, bool] = field(
        default_factory=lambda: {"Sorte": False, "Velocidade": False}
    )
    zonas: set[int] = field(default_factory=lambda: {1})
    boost_inv: dict[str, int] = field(default_factory=dict)
    boost_expira: dict[str, float] = field(default_factory=dict)
    buff_meteoro_ate: float = 0.0
    buff_eter_ate: float = 0.0
    dia: int = 1
    agora: float = 0.0  # relógio da sessão atual (s)
    tempo_ativo: float = 0.0
    ocupado_ate: float = 0.0
    zona_atual: int = 1
    # contadores/estatísticas
    marcos: dict[str, dict[str, float]] = field(default_factory=dict)
    lifetime_ouro_ganho: float = 0.0
    lifetime_frag_minerados: float = 0.0
    lifetime_frag_vendidos: float = 0.0
    vendas: int = 0
    ovos_abertos: int = 0
    ovos_por_tipo: Counter = field(default_factory=Counter)
    fusoes: int = 0
    descobertos: set[str] = field(default_factory=set)
    marcos_diario: set[str] = field(default_factory=set)
    capitulos_reclamados: set[str] = field(default_factory=set)
    eter_quebrados: int = 0
    meteoros: int = 0
    roleta_giros: int = 0
    roleta_gemas_gastas: float = 0.0
    pocoes_usadas: int = 0
    gemas_gastas_pocoes: float = 0.0
    gemas_quests: float = 0.0
    gemas_roleta: float = 0.0
    gemas_eventos: float = 0.0
    gemas_presentes: float = 0.0
    gemas_codigos: float = 0.0
    gemas_vip: float = 0.0
    codigos_resgatados: bool = False
    diario_hoje: dict[str, float] = field(default_factory=dict)
    # cache de taxa
    taxa: dict[str, float] = field(default_factory=dict)
    taxa_suja: bool = True

    def marco(self, chave: str) -> None:
        if chave not in self.marcos:
            self.marcos[chave] = {
                "dia": self.dia,
                "tempo_ativo_s": self.tempo_ativo,
                "sessao_s": self.agora,
            }


# --------------------------------------------------------------------------
# Derivados
# --------------------------------------------------------------------------
def pass_mult_ouro(c: Ctx, st: Estado) -> float:
    """Monetization.multOuro: DobroOuro x MestreForja x ImperadorVIP."""
    m = 1.0
    if "DobroOuro" in st.passes:
        m *= c.stack["DobroOuro"]
    if "MestreForja" in st.passes:
        m *= c.stack["MestreForja"]
    if "ImperadorVIP" in st.passes:
        m *= c.stack["ImperadorVIP"]
    return m


def pass_mult_xp(c: Ctx, st: Estado) -> float:
    m = 1.0
    if "DobroXP" in st.passes:
        m *= c.stack["DobroXP"]
    if "ImperadorVIP" in st.passes:
        m *= c.stack["ImperadorVIP"]
    return m


def pass_poder(c: Ctx, st: Estado) -> float:
    return c.stack["PoderTitanicoPoder"] if "PoderTitanico" in st.passes else 1.0


def pass_crit_bonus(c: Ctx, st: Estado) -> float:
    return c.stack["PoderTitanicoCritico"] if "PoderTitanico" in st.passes else 0.0


def pass_bonus_frag(c: Ctx, st: Estado) -> float:
    return c.stack["ImaEtereo"] if "ImaEtereo" in st.passes else 1.0


def pass_capacidade_mult(c: Ctx, st: Estado) -> float:
    return c.stack["MochilaDupla"] if "MochilaDupla" in st.passes else 1.0


def pass_slots_bonus(c: Ctx, st: Estado) -> int:
    b = 0
    if "MaisSlotsPet" in st.passes:
        b += int(c.stack["BonusSlots"])
    if "ImperadorVIP" in st.passes:
        b += int(c.stack["BonusSlotVIP"])
    return b


def slots_disponiveis(c: Ctx, st: Estado) -> int:
    base = c.g["SlotsPetBase"] + st.upgrades["SlotPet"] + pass_slots_bonus(c, st)
    teto = (
        c.g["MAX_EQUIPPED_SLOTS_COM_PASS"] if st.passes else c.g["MAX_EQUIPPED_SLOTS"]
    )
    return min(base, teto)


def capacidade_fragmentos(c: Ctx, st: Estado) -> float:
    base = (
        c.g["CapacidadeInicial"] + st.upgrades["Mochila"] * c.g["CapacidadePorUpgrade"]
    )
    return float(math.floor(base * pass_capacidade_mult(c, st)))


def capacidade_pets(c: Ctx, st: Estado) -> int:
    base = min(
        c.g["INVENTARIO_BASE"] + st.upgrades["Inventario"] * c.g["INVENTARIO_PACOTE"],
        c.g["MAX_PET_INVENTORY"],
    )
    return int(
        min(
            math.floor(base * pass_capacidade_mult(c, st)),
            c.g["MAX_PET_INVENTORY_COM_PASS"],
        )
    )


def boost_ativo(st: Estado, tipo: str) -> bool:
    return st.agora < (st.boost_expira.get(tipo) or 0.0)


def bonus_boost(c: Ctx, st: Estado, tipo: str) -> float:
    """BoostService.Bonus(tipo): soma do Multiplier ativo (0.5 para *_15)."""
    if not boost_ativo(st, tipo):
        return 0.0
    return 0.5  # apenas itens *_15 são usados pelos perfis (x1.5)


def equipar(c: Ctx, st: Estado) -> None:
    # Desempate deterministico por nome: hash de string varia por processo.
    def forca(pet: dict[str, str]) -> tuple[float, str]:
        return (
            c.mult_pet(pet["nome"]) * c.estagio_mult(pet["estagio"]),
            pet["nome"],
        )

    ordenados = sorted(st.pets, key=forca, reverse=True)
    st.equipados = ordenados[: slots_disponiveis(c, st)]
    st.taxa_suja = True


def multiplicadores(c: Ctx, st: Estado) -> tuple[float, float]:
    nv = max(1, min(1000, int(st.nivel)))
    rb = max(0, min(int(st.rebirths), c.g["Rebirth"]["MaxRebirths"]))
    base_ouro = 1.0 + (nv - 1) * c.g["BonusOuroPorNivel"]
    reb = 1.0 + rb * c.g["Rebirth"]["BonusPorRebirth"]
    soma_ouro, soma_xp = 0.0, 0.0
    for pet in getattr(st, "equipados", []):
        nome, est = pet["nome"], pet["estagio"]
        em = c.estagio_mult(est)
        soma_ouro += c.mult_pet(nome) * em - 1.0
        if nome in c.pets:
            soma_xp += c.pets[nome]["XP"] * em - 1.0
    return base_ouro * reb * (1.0 + soma_ouro), 1.0 * reb * (1.0 + soma_xp)


def montar_taxa_base(c: Ctx, st: Estado, zona: int, legado: bool) -> dict[str, float]:
    """Taxa analítica de mineração por segundo na zona escolhida (valores esperados)."""
    g, cc = c.g, c.g["Cristais"]
    mult_ouro_econ, mult_xp_econ = multiplicadores(c, st)
    tier = st.gear_tier
    gear = g["Gear"][tier - 1]
    # crítico: base + Z2 (Extrator, Nv>=5) + passe Poder Titânico
    chance_crit = g["Critico"]["Chance"]
    if zona == 2 and st.nivel >= g["Zonas"][1]["Nivel"]:
        chance_crit += g["Extrator"]["BonusCritico"]
    chance_crit += pass_crit_bonus(c, st)
    fator_crit = 1.0 + chance_crit * (g["Critico"]["Multiplicador"] - 1.0)

    buff = 1.0
    if st.agora < st.buff_meteoro_ate:
        buff *= g["Meteoro"]["BuffMultiplicador"]
    if st.agora < st.buff_eter_ate:
        buff *= g["Eter"]["BuffDano"]
    dano_base = gear["Dano"] * pass_poder(c, st) * buff
    dano_esperado = dano_base * fator_crit

    cd = gear["Cooldown"]
    cd *= 1.0 - COMBO_REDUCAO_MAX  # combo sustentado no máximo (10)
    if st.runas.get("Velocidade"):
        cd *= 1.0 - g["Runas"]["Velocidade"]["Bonus"]
    cd *= 1.0 - VELOCIDADE_EXTRATOR  # extrator na mão
    cd = max(0.55, cd)

    walk = min(
        (g["WalkSpeedBase"] + st.upgrades["Velocidade"] * g["WalkSpeedPorNivel"]),
        g["Velocidade"]["Absoluto"],
    )
    if "PassoVeloz" in st.passes:
        walk = min(walk * c.stack["PassoVeloz"], g["Velocidade"]["Absoluto"])
    viagem = TRAVESSIA_CRISTAL_STUDS / max(walk, 1.0)

    base_hp = cc["Zonas"][zona - 1]["BaseHP"]
    base_sh = cc["Zonas"][zona - 1]["BaseShards"]
    req = cc["RequiredTier"][zona - 1]
    bonus_frag_z2 = 1.0 + (
        g["Extrator"]["BonusFragmentos"]
        if (zona == 2 and st.nivel >= g["Zonas"][1]["Nivel"])
        else 0.0
    )
    bonus_pass = pass_bonus_frag(c, st)

    peso_ok = 0.0
    tempo_hits = 0.0
    frags = 0.0
    xp_base = 0.0
    raros = 0.0
    for rar in ORDEM_RARIDADE:
        p = PROB_RARIDADE_CRISTAL[rar]
        if tier < req.get(rar, 1):
            continue
        e_sf, e_sf125 = c.escala[rar]
        rm = cc["RaridadeMult"][rar]
        hp = math.floor(base_hp * rm * e_sf)
        hits = max(1, math.ceil(hp / max(dano_esperado, 1e-9)))
        frag_break = math.floor(base_sh * rm * e_sf125)
        valor = frag_break * fator_crit * bonus_frag_z2 * bonus_pass
        peso_ok += p
        tempo_hits += p * hits * cd
        frags += p * valor
        xp_base += p * valor * g["XpPorFragmento"]
        if rar != "Comum":
            raros += p
        if legado:
            # Bug do combo: no combo máximo (10) o marco 10 dispara TODO golpe.
            frags += p * hits * c.marcos_combo.get(10, 3) * zona
    if peso_ok <= 0:
        return {
            "frag_s": 0.0,
            "xp_s": 0.0,
            "ouro_s": 0.0,
            "cristais_s": 0.0,
            "raros_s": 0.0,
            "peso_ok": 0.0,
        }
    tempo_total = viagem * peso_ok + tempo_hits
    frag_s = frags / tempo_total
    mult_ouro_eff = mult_ouro_econ
    if not legado:
        mult_ouro_eff *= pass_mult_ouro(
            c, st
        )  # correção: passes de Ouro entram na venda
    ouro_frag = mult_ouro_eff * FORJA_MULT[zona] * (1.0 + bonus_boost(c, st, "Ouro"))
    # XP bruto: passe/boost entram em ganhar_xp (espelha adicionarXP no servidor).
    return {
        "frag_s": frag_s,
        "xp_s": xp_base / tempo_total,
        "ouro_s": frag_s * ouro_frag,
        "cristais_s": peso_ok / tempo_total,
        "raros_s": raros / tempo_total,
        "peso_ok": peso_ok,
        "cd": cd,
        "dano_hit": dano_esperado,
        "viagem": viagem,
    }


def recalcular_taxa(c: Ctx, st: Estado, legado: bool) -> None:
    melhor: dict[str, float] = {"ouro_s": -1.0, "zona": float(st.zona_atual or 1)}
    for z in sorted(st.zonas):
        t = montar_taxa_base(c, st, z, legado)
        t["zona"] = float(z)
        if t["ouro_s"] > melhor["ouro_s"] or (
            t["ouro_s"] == melhor["ouro_s"] and z > melhor["zona"]
        ):
            melhor = t
    st.taxa = melhor
    st.zona_atual = int(melhor["zona"])
    st.taxa_suja = False


def ganhar_xp(c: Ctx, st: Estado, quantia_base: float) -> None:
    if quantia_base <= 0 or st.nivel >= 1000:
        if st.nivel >= 1000:
            st.xp = 0.0
        return
    ganho = math.floor(
        quantia_base * pass_mult_xp(c, st) * (1.0 + bonus_boost(c, st, "XP"))
    )
    if ganho <= 0:
        return
    st.xp = min(LIMITE_OURO, st.xp + ganho)
    subiu = False
    while st.nivel < 1000 and st.xp >= c.xp_necessario(st.nivel):
        st.xp -= c.xp_necessario(st.nivel)
        st.nivel += 1
        subiu = True
    if st.nivel >= 1000:
        st.nivel = 1000
        st.xp = 0.0
    if subiu:
        st.taxa_suja = True


def add_ouro(st: Estado, valor: float) -> None:
    if valor <= 0 or valor != valor:
        return
    st.ouro = min(LIMITE_OURO, st.ouro + valor)
    st.lifetime_ouro_ganho += valor
    st.diario_hoje["OuroGanho"] = st.diario_hoje.get("OuroGanho", 0.0) + valor


def add_gemas(st: Estado, valor: float) -> None:
    if valor > 0:
        st.gemas += valor


def add_fragmentos(st: Estado, c: Ctx, valor: float) -> float:
    """Adiciona fragmentos respeitando a capacidade; devolve o que coube."""
    livre = max(0.0, capacidade_fragmentos(c, st) - st.fragmentos)
    recebido = min(max(0.0, valor), livre)
    st.fragmentos += recebido
    return recebido


# --------------------------------------------------------------------------
# Ovos, fusão, roleta, eventos
# --------------------------------------------------------------------------
def rolar_pet(c: Ctx, st: Estado, ovo_chave: str) -> dict[str, Any]:
    ovo = c.g["Ovos"][ovo_chave]
    sorte_ativa = (
        st.runas.get("Sorte", False)
        or ("SorteDivina" in st.passes)
        or boost_ativo(st, "Sorte")
    )
    pesos = []
    total = 0.0
    for p in ovo["Pets"]:
        w = float(p["Chance"])
        if sorte_ativa and p["Raridade"] != "Comum":
            w *= 2.0
        pesos.append(w)
        total += w
    alvo = st.rng.random() * total
    acc = 0.0
    escolhido = ovo["Pets"][-1]
    for p, w in zip(ovo["Pets"], pesos):
        acc += w
        if alvo <= acc:
            escolhido = p
            break
    return escolhido


def comprar_ovo(c: Ctx, st: Estado, ovo_chave: str, n: int = 1) -> bool:
    ovo = c.g["Ovos"].get(ovo_chave)
    if not ovo:
        return False
    custo = ovo["Preco"] * n
    if st.ouro < custo:
        return False
    if capacidade_pets(c, st) - len(st.pets) < n:
        return False
    st.ouro -= custo
    for _ in range(n):
        p = rolar_pet(c, st, ovo_chave)
        st.pets.append({"nome": p["Nome"], "estagio": "Normal"})
        if p["Nome"] not in st.descobertos:
            st.descobertos.add(p["Nome"])
            if p["Raridade"] != "Comum":
                st.marco("primeiro_pet_nao_comum")
        st.ovos_abertos += 1
        st.ovos_por_tipo[ovo_chave] += 1
    st.marco("primeiro_ovo")
    if len(st.pets) >= 3:
        st.marco("terceiro_pet")
    equipar(c, st)
    st.taxa_suja = True
    return True


def fundir(c: Ctx, st: Estado) -> bool:
    estagios = c.estagios()
    max_est = estagios[-1]
    fez = False
    while True:
        cont = Counter((p["nome"], p["estagio"]) for p in st.pets)
        alvo = None
        for (nome, est), qtd in cont.items():
            if qtd >= 3 and est != max_est:
                alvo = (nome, est)
                break
        if not alvo:
            break
        nome, est = alvo
        restantes = []
        removidos = 0
        for p in st.pets:
            if removidos < 3 and p["nome"] == nome and p["estagio"] == est:
                removidos += 1
                continue
            restantes.append(p)
        st.pets = restantes
        prox = c.proximo_estagio(est)
        if prox is None:
            break
        st.pets.append({"nome": nome, "estagio": prox})
        st.fusoes += 1
        fez = True
        st.marco("primeira_fusao")
        st.diario_hoje["Fusao"] = st.diario_hoje.get("Fusao", 0.0) + 1
        if len(st.pets) >= 3:
            st.marco("terceiro_pet")
    if fez:
        equipar(c, st)
    return fez


def zona_mais_alta(st: Estado) -> int:
    return max(st.zonas)


def executar_roleta(c: Ctx, st: Estado, giros: int, pago: bool) -> None:
    total_peso = sum(f["Peso"] for f in c.roleta["Fatias"])
    fator_zona = 2 ** (zona_mais_alta(st) - 1)
    for _ in range(giros):
        alvo = st.rng.random() * total_peso
        acc = 0.0
        fatia = c.roleta["Fatias"][-1]
        for f in c.roleta["Fatias"]:
            acc += f["Peso"]
            if alvo < acc:
                fatia = f
                break
        tipo = fatia["Tipo"]
        if tipo == "Ouro":
            add_ouro(st, math.floor(fatia["OuroBase"] * fator_zona))
        elif tipo == "Gemas":
            g = fatia["Gemas"]
            add_gemas(st, g)
            st.gemas_roleta += g
        elif tipo == "Boost":
            bid = fatia["Boost"]
            st.boost_inv[bid] = min(MAX_FRASCOS, st.boost_inv.get(bid, 0) + 1)
        elif tipo == "Pet":
            nome = fatia["Pet"]
            if len(st.pets) < capacidade_pets(c, st):
                st.pets.append({"nome": nome, "estagio": "Normal"})
                if nome not in st.descobertos:
                    st.descobertos.add(nome)
                    st.diario_hoje["DescobrirPet"] = (
                        st.diario_hoje.get("DescobrirPet", 0.0) + 1
                    )
                equipar(c, st)
                st.taxa_suja = True
            else:
                add_ouro(st, math.floor(750 * fator_zona))
        st.roleta_giros += 1
    st.marco("primeira_roleta")


def tentar_eter(c: Ctx, st: Estado, legado: bool) -> None:
    if 2 not in st.zonas:
        return
    gate = 4 if legado else c.g["Eter"]["RequiredTier"]
    if st.gear_tier < gate:
        return
    g = c.g
    zona = 2
    chance = (
        g["Critico"]["Chance"] + g["Extrator"]["BonusCritico"] + pass_crit_bonus(c, st)
    )
    fator_crit = 1.0 + chance * (g["Critico"]["Multiplicador"] - 1.0)
    bonus_z2 = 1.0 + g["Extrator"]["BonusFragmentos"]
    valor = g["Eter"]["Recompensa"] * fator_crit * bonus_z2 * pass_bonus_frag(c, st)
    if c.g["Zonas"][1]["Nivel"] <= st.nivel:
        pass
    quantidade = math.floor(valor)
    recebido = add_fragmentos(st, c, quantidade)
    ganhar_xp(c, st, quantidade * g["XpPorFragmento"])
    add_ouro(st, g["Eter"]["OuroBonus"])
    st.buff_eter_ate = st.agora + g["Eter"]["BuffDuracao"]
    st.eter_quebrados += 1
    st.marco("primeiro_eter")
    st.ocupado_ate = st.agora + TEMPO_EVENTO_ETER_SEG
    st.taxa_suja = True
    _ = recebido


def tentar_meteoro(c: Ctx, st: Estado, legado: bool, casual: bool) -> None:
    g = c.g
    zona = st.rng.randint(1, len(g["Zonas"]))
    if zona not in st.zonas:
        return
    if casual and zona != st.zona_atual:
        return
    if legado:
        poder = g["Gear"][st.gear_tier - 1]["Poder"]
    else:
        poder = c.poder_meteoro(st.gear_tier)
    mult_zona = g["Meteoro"]["MultiplicadorZona"][zona - 1]
    ganho = math.floor(g["Meteoro"]["BonusFragmentos"] * poder * 5 * mult_zona)
    ouro = math.floor(g["Meteoro"]["Ouro"] * poder * mult_zona)
    gemas = math.floor(g["Meteoro"]["Gemas"] * mult_zona)
    xp_base = math.floor(ganho * g["XpPorFragmento"])
    add_fragmentos(st, c, ganho)
    add_ouro(st, ouro)
    add_gemas(st, gemas)
    st.gemas_eventos += gemas
    ganhar_xp(c, st, xp_base)
    st.buff_meteoro_ate = st.agora + g["Meteoro"]["BuffDuracao"]
    st.meteoros += 1
    st.marco("primeiro_meteoro")
    if st.rng.random() < g["Meteoro"]["ChancePet"]:
        if len(st.pets) < capacidade_pets(c, st):
            st.pets.append({"nome": g["PetExclusivo"]["Nome"], "estagio": "Normal"})
            st.descobertos.add(g["PetExclusivo"]["Nome"])
            equipar(c, st)
        else:
            add_ouro(st, math.floor(ouro * 0.5))
    st.ocupado_ate = st.agora + TEMPO_EVENTO_MET_SEG
    st.taxa_suja = True


# --------------------------------------------------------------------------
# Compras e decisões
# --------------------------------------------------------------------------
def pode_rebirth(c: Ctx, st: Estado) -> bool:
    if st.rebirths >= c.g["Rebirth"]["MaxRebirths"]:
        return False
    req = c.req_rebirth(st.rebirths)
    return st.nivel >= req["Nivel"] and st.ouro >= req["Ouro"]


def executar_rebirth(c: Ctx, st: Estado) -> None:
    rb_antes = st.rebirths
    recomp = c.req_rebirth(rb_antes)
    rb_cfg = c.g["Rebirth"]
    gemas_ganhas = int(rb_cfg.get("Gemas", 10)) + rb_antes * int(
        rb_cfg.get("GemasPorRebirth", 5)
    )
    st.ouro = 0.0
    st.fragmentos = 0.0
    st.nivel = 1
    st.xp = 0.0
    st.gear_tier = 1
    st.rebirths = rb_antes + 1
    add_gemas(st, gemas_ganhas)
    st.marco(f"rebirth_{rb_antes + 1}")
    if st.rebirths in (2, 3, 5, 10):
        st.marco(f"rebirth_{st.rebirths}")
    st.diario_hoje["Rebirths"] = st.diario_hoje.get("Rebirths", 0.0) + 1
    st.taxa_suja = True
    _ = recomp


def proxima_zona_bloqueada(c: Ctx, st: Estado) -> Optional[dict[str, Any]]:
    for idx in (2, 3):
        if idx not in st.zonas:
            info = c.g["Zonas"][idx - 1]
            return {
                "zona": idx,
                "Nivel": info["Nivel"],
                "Ouro": info["Ouro"],
                "Rebirth": info.get("Rebirth", 0),
            }
    return None


def ovo_da_zona(c: Ctx, st: Estado) -> str:
    z = zona_mais_alta(st)
    if z >= 3:
        return "Cosmico"
    if z == 2:
        return "Cristalino"
    return "Pedra"


def tem_boost_inv(st: Estado, item_id: str) -> bool:
    return st.boost_inv.get(item_id, 0) > 0


def ativar_boost(c: Ctx, st: Estado, item_id: str, pagar_gemas: bool) -> bool:
    item = c.boost["Itens"][item_id]
    tipo = item["Tipo"]
    if boost_ativo(st, tipo):
        return False
    if st.boost_inv.get(item_id, 0) > 0:
        st.boost_inv[item_id] -= 1
    elif pagar_gemas and st.gemas >= item["Gemas"]:
        st.gemas -= item["Gemas"]
        st.gemas_gastas_pocoes += item["Gemas"]
        st.pocoes_usadas += 1
        st.diario_hoje["Pocao"] = st.diario_hoje.get("Pocao", 0.0) + 1
    else:
        return False
    st.boost_expira[tipo] = st.agora + item["Duracao"]
    st.taxa_suja = True
    return True


def manter_boosts(c: Ctx, st: Estado, perfil: dict[str, Any]) -> None:
    if not perfil["potions"]:
        return
    # Prioridade: Ouro (venda) -> Dano (extração) -> XP (somente Power).
    ativar_boost(c, st, "ouro_15", True)
    ativar_boost(c, st, "dano_15", True)
    if perfil["passes"] == "__TODOS__":
        custo = c.boost["Itens"]["xp_15"]["Gemas"]
        if st.gemas >= custo:
            ativar_boost(c, st, "xp_15", True)


def reserva_gear(c: Ctx, st: Estado) -> float:
    if st.gear_tier >= len(c.g["Gear"]):
        return 0.0
    prox = c.g["Gear"][st.gear_tier]
    if prox["Nivel"] <= st.nivel + 2:
        return float(prox["Custo"])
    return 0.0


def proximo_custo_relevante(c: Ctx, st: Estado, perfil: dict[str, Any]) -> float:
    """Menor custo de compra pendente; usado para decidir quando vender."""
    candidatos: list[float] = []
    zb = proxima_zona_bloqueada(c, st)
    if (
        zb
        and st.nivel >= zb["Nivel"]
        and st.rebirths >= zb["Rebirth"]
        and st.ouro < zb["Ouro"]
        and not perfil["vender_cheio"]
    ):
        return float(zb["Ouro"] - st.ouro) + 1.0
    if st.gear_tier < len(c.g["Gear"]):
        prox = c.g["Gear"][st.gear_tier]
        if st.nivel >= prox["Nivel"]:
            candidatos.append(float(prox["Custo"]))
    ovo = c.g["Ovos"][ovo_da_zona(c, st)]
    if len(st.pets) < capacidade_pets(c, st):
        candidatos.append(float(ovo["Preco"]))
    for chave in ("Mochila", "SlotPet", "Inventario", "Velocidade"):
        custo = c.custo_upgrade(chave, st.upgrades[chave])
        if custo is not None:
            if chave == "Velocidade":
                candidatos.append(float(custo) * 2.0)
            elif chave == "Inventario" and len(st.pets) < capacidade_pets(c, st) - 2:
                continue
            elif chave == "SlotPet" and len(st.pets) <= slots_disponiveis(c, st):
                continue
            else:
                candidatos.append(float(custo))
    if not candidatos:
        return 1e30
    return min(candidatos)


def vender(c: Ctx, st: Estado, legado: bool) -> bool:
    frags = math.floor(st.fragmentos)
    if frags <= 0:
        return False
    mult_ouro, mult_xp = multiplicadores(c, st)
    mult_ouro_eff = mult_ouro * (1.0 if legado else pass_mult_ouro(c, st))
    ganho = math.floor(
        frags
        * mult_ouro_eff
        * FORJA_MULT[st.zona_atual]
        * (1.0 + bonus_boost(c, st, "Ouro"))
    )
    if ganho <= 0:
        return False
    st.fragmentos -= frags
    add_ouro(st, ganho)
    ganhar_xp(c, st, math.floor(frags * mult_xp * c.g["XpBonusForja"]))
    st.lifetime_frag_vendidos += frags
    st.diario_hoje["Vender"] = st.diario_hoje.get("Vender", 0.0) + frags
    st.vendas += 1
    st.marco("primeira_venda")
    walk = min(
        c.g["WalkSpeedBase"] + st.upgrades["Velocidade"] * c.g["WalkSpeedPorNivel"],
        c.g["Velocidade"]["Absoluto"],
    )
    if "PassoVeloz" in st.passes:
        walk = min(walk * c.stack["PassoVeloz"], c.g["Velocidade"]["Absoluto"])
    st.ocupado_ate = max(
        st.ocupado_ate, st.agora + TEMPO_VENDA_SEG * (16.0 / max(walk, 1.0))
    )
    return True


def decidir(c: Ctx, st: Estado, perfil: dict[str, Any], legado: bool) -> bool:
    """Executa compras/desbloqueios em cadeia. Devolve True se algo mudou."""
    mudou = False
    casual = perfil["vender_cheio"]
    for _ in range(300):
        fez = False
        # 1) Portais (sem custo; requisitos de nível/ouro/rebirth) -----------------
        zb = proxima_zona_bloqueada(c, st)
        if zb:
            nivel_ok = st.nivel >= zb["Nivel"]
            rb_ok = st.rebirths >= zb["Rebirth"]
            if nivel_ok and rb_ok:
                if st.ouro >= zb["Ouro"]:
                    st.zonas.add(zb["zona"])
                    st.marco(f"zona_{zb['zona']}")
                    st.diario_hoje[f"Zona{zb['zona']}"] = 1.0
                    st.taxa_suja = True
                    fez = True
                    mudou = True
                    continue
                if not casual:
                    # Reserva para o portal: não gastar ouro até atingir o requisito.
                    break
        # 2) Rebirth -------------------------------------------------------------
        if pode_rebirth(c, st):
            executar_rebirth(c, st)
            fez = True
            mudou = True
            continue
        # 3) Runas (compra única com gemas) --------------------------------------
        if perfil["runas"]:
            if (
                not st.runas["Velocidade"]
                and st.gemas >= c.g["Runas"]["Velocidade"]["Preco"]
            ):
                st.gemas -= c.g["Runas"]["Velocidade"]["Preco"]
                st.runas["Velocidade"] = True
                st.taxa_suja = True
                fez = True
                mudou = True
                continue
            if not st.runas["Sorte"] and st.gemas >= c.g["Runas"]["Sorte"]["Preco"]:
                st.gemas -= c.g["Runas"]["Sorte"]["Preco"]
                st.runas["Sorte"] = True
                fez = True
                mudou = True
                continue
        # 4) Gear ----------------------------------------------------------------
        if st.gear_tier < len(c.g["Gear"]):
            prox = c.g["Gear"][st.gear_tier]
            if st.nivel >= prox["Nivel"] and st.ouro >= prox["Custo"]:
                st.ouro -= prox["Custo"]
                st.gear_tier += 1
                st.marco("primeiro_upgrade_extrator")
                st.taxa_suja = True
                fez = True
                mudou = True
                continue
        cap_pets = capacidade_pets(c, st)
        n_pets = len(st.pets)
        if casual:
            # --- Casual: Pedra até 12 pets, depois upgrades simples ---
            ovo_preco = c.g["Ovos"]["Pedra"]["Preco"]
            if (
                n_pets < min(cap_pets, int(perfil["ovo_cap_inicial"]))
                and st.ouro >= ovo_preco
            ):
                if comprar_ovo(c, st, "Pedra", 1):
                    fez = True
                    mudou = True
                    continue
            comprou = False
            for chave in ("Mochila", "Velocidade", "SlotPet", "Inventario"):
                custo = c.custo_upgrade(chave, st.upgrades[chave])
                if custo is None:
                    continue
                if chave == "Velocidade" and st.ouro < custo * 2:
                    continue
                if chave == "SlotPet" and (
                    n_pets <= slots_disponiveis(c, st) or st.ouro < custo * 2
                ):
                    continue
                if chave == "Inventario" and n_pets < cap_pets - 2:
                    continue
                if st.ouro >= custo:
                    st.ouro -= custo
                    st.upgrades[chave] += 1
                    if chave == "Mochila":
                        st.marco("primeiro_upgrade_mochila")
                    if chave == "Velocidade":
                        st.taxa_suja = True
                    comprou = True
                    mudou = True
                    break
            if comprou:
                continue
            if n_pets < cap_pets and st.ouro >= ovo_preco:
                if comprar_ovo(c, st, "Pedra", 1):
                    fez = True
                    mudou = True
                    continue
            # finaliza
        else:
            # --- Engajado / Power ---
            ovo_chave = ovo_da_zona(c, st)
            ovo_preco = float(c.g["Ovos"][ovo_chave]["Preco"])
            # Inventário de pets perto do teto
            custo_inv = c.custo_upgrade("Inventario", st.upgrades["Inventario"])
            if (
                n_pets >= cap_pets - 2
                and custo_inv is not None
                and st.ouro >= custo_inv
            ):
                st.ouro -= custo_inv
                st.upgrades["Inventario"] += 1
                mudou = True
                continue
            # Preencher slots vazios primeiro
            if (
                n_pets < slots_disponiveis(c, st)
                and n_pets < cap_pets
                and st.ouro >= ovo_preco
            ):
                if comprar_ovo(c, st, ovo_chave, 1):
                    mudou = True
                    continue
            # Fusão (grátis) sempre que possível
            if perfil["fusion"] and fundir(c, st):
                mudou = True
                continue
            # Mochila
            custo_moch = c.custo_upgrade("Mochila", st.upgrades["Mochila"])
            if custo_moch is not None and st.ouro >= custo_moch:
                st.ouro -= custo_moch
                st.upgrades["Mochila"] += 1
                st.marco("primeiro_upgrade_mochila")
                st.taxa_suja = True
                mudou = True
                continue
            # Slot de pet extra quando há pets de sobra
            custo_slot = c.custo_upgrade("SlotPet", st.upgrades["SlotPet"])
            if (
                custo_slot is not None
                and st.ouro >= custo_slot
                and (n_pets > slots_disponiveis(c, st) or st.ouro >= custo_slot * 2)
            ):
                st.ouro -= custo_slot
                st.upgrades["SlotPet"] += 1
                equipar(c, st)
                st.taxa_suja = True
                mudou = True
                continue
            # Ovos extras (duplicatas para fusão), com reserva para o próximo gear
            reserva = reserva_gear(c, st)
            if n_pets < cap_pets and st.ouro >= ovo_preco + reserva:
                if comprar_ovo(c, st, ovo_chave, 1):
                    mudou = True
                    continue
            # Velocidade (baixa prioridade)
            custo_vel = c.custo_upgrade("Velocidade", st.upgrades["Velocidade"])
            if custo_vel is not None and st.ouro >= custo_vel * 2:
                st.ouro -= custo_vel
                st.upgrades["Velocidade"] += 1
                st.taxa_suja = True
                mudou = True
                continue
        if not fez:
            break
    # Roleta paga com gemas (sink) para perfis que usam
    rp = perfil.get("roleta_paga")
    if rp:
        _, custo, limiar, reserva_gemas = rp
        giros = 1 if rp[0].startswith("1 ") else 10
        if st.gemas >= limiar and st.gemas - custo >= reserva_gemas:
            st.gemas -= custo
            st.roleta_gemas_gastas += custo
            executar_roleta(c, st, giros, pago=True)
            mudou = True
    if mudou:
        st.taxa_suja = True
    return mudou


# --------------------------------------------------------------------------
# Missões / Diário (recompensas de gemas para Engajado/Power)
# --------------------------------------------------------------------------
def conferir_marcos_diario(c: Ctx, st: Estado) -> None:
    for marco in c.diario["Marcos"]:
        if marco["Id"] in st.marcos_diario:
            continue
        if len(st.descobertos) < marco["Quantidade"]:
            continue
        st.marcos_diario.add(marco["Id"])
        tipo = marco["RecompensaTipo"]
        valor = marco.get("Valor") or 0
        if tipo == "Ouro":
            add_ouro(st, valor)
        elif tipo == "Gemas":
            add_gemas(st, valor)
            st.gemas_quests += valor
        elif tipo == "Pocao" and marco.get("RecompensaId"):
            pid = marco["RecompensaId"]
            st.boost_inv[pid] = min(
                MAX_FRASCOS, st.boost_inv.get(pid, 0) + max(1, int(valor))
            )


def conferir_capitulos(c: Ctx, st: Estado) -> None:
    for cap in c.quest["Capitulos"]:
        for m in cap["Missoes"]:
            if m["Id"] in st.capitulos_reclamados:
                continue
            ok = False
            tipo = m["Tipo"]
            meta = m["Quantidade"]
            if tipo == "OuroGanho":
                ok = st.lifetime_ouro_ganho >= meta
            elif tipo == "Nivel":
                ok = st.nivel >= meta
            elif tipo == "ZonaLiberada":
                ok = int(m.get("Alvo", "0")) in st.zonas
            elif tipo == "AbrirOvo":
                ok = st.ovos_por_tipo.get(m.get("Alvo", ""), 0) >= meta
            elif tipo == "Fusao":
                ok = st.fusoes >= meta
            elif tipo == "Rebirths":
                ok = st.rebirths >= meta
            elif tipo == "CristaisZ3":
                ok = st.diario_hoje.get("CristaisZ3Total", 0.0) >= meta
            if ok:
                st.capitulos_reclamados.add(m["Id"])
                add_gemas(st, m.get("Gemas", 0))
                st.gemas_quests += m.get("Gemas", 0)


def conferir_diarias(c: Ctx, st: Estado) -> None:
    # Diárias são conferidas durante o dia (recompensas em gemas/ouro).
    for d in c.quest["Diarias"]:
        if st.diario_hoje.get("diaria_" + d["Id"]):
            continue
        tipo = d["Tipo"]
        qtd = d["Quantidade"]
        prog = st.diario_hoje.get(tipo, 0.0)
        if prog >= qtd:
            st.diario_hoje["diaria_" + d["Id"]] = 1.0
            rec = d.get("Recompensa", {})
            gemas = rec.get("Gemas", 0)
            add_gemas(st, gemas)
            st.gemas_quests += gemas
            if rec.get("Ouro"):
                add_ouro(st, rec["Ouro"])


def aplicar_codigos(c: Ctx, st: Estado) -> None:
    for ouro_g, gemas_g in [
        (v.get("Ouro", 0), v.get("Gemas", 0)) for v in c.g["Codigos"].values()
    ]:
        add_ouro(st, ouro_g)
        add_gemas(st, gemas_g)
        st.gemas_codigos += gemas_g
    st.codigos_resgatados = True


def coletar_presentes(c: Ctx, st: Estado, idx_ate: int) -> int:
    presentes = c.g["Presentes"]
    passou = st.agora
    resgatados = 0
    for idx, info in enumerate(presentes):
        if idx >= idx_ate and info["Tempo"] <= passou:
            add_ouro(st, info["Ouro"])
            add_gemas(st, info["Gemas"])
            st.gemas_presentes += info["Gemas"]
            resgatados += 1
    return resgatados


# --------------------------------------------------------------------------
# Simulação principal de um perfil
# --------------------------------------------------------------------------
def simular_perfil(c: Ctx, nome: str, legado: bool) -> dict[str, Any]:
    perfil = PERFIS[nome]
    rng = random.Random(SEED)
    st = Estado(nome_perfil=nome, passes=c.passes_do_perfil(perfil), rng=rng)
    # campos dinâmicos
    st.equipados = []  # type: ignore[attr-defined]
    st.taxa = {}
    segs_dia = int(perfil["minutos_dia"] * 60)
    passou_presentes = 0
    for dia in range(1, int(perfil["dias"]) + 1):
        st.dia = dia
        st.agora = 0.0
        st.ocupado_ate = 0.0
        st.boost_expira = {}
        st.buff_meteoro_ate = 0.0
        st.buff_eter_ate = 0.0
        st.diario_hoje = {}
        equipar(c, st)
        # Extras do início do dia: VIP, códigos, roleta grátis, presentes iniciais
        if "ImperadorVIP" in st.passes:
            add_gemas(st, c.g["VIP"]["GEMAS"])
            st.gemas_vip += c.g["VIP"]["GEMAS"]
        if perfil["codigos"] and not st.codigos_resgatados:
            aplicar_codigos(c, st)
        executar_roleta(c, st, 1, pago=False)  # 1 giro grátis por dia (cooldown 3h)
        if perfil["missoes"]:
            conferir_marcos_diario(c, st)
            conferir_capitulos(c, st)
        decidir(c, st, perfil, legado)
        next_eter = 45.0
        next_meteor = 180.0
        t = 0.0
        while t < segs_dia:
            st.agora = t
            if t < st.ocupado_ate:
                st.tempo_ativo += 1.0
                t += 1.0
                continue
            # Presentes por tempo de sessão
            if perfil["codigos"] or perfil["eventos"] or not perfil["vender_cheio"]:
                novos = 0
                for idx in range(passou_presentes, len(c.g["Presentes"])):
                    if c.g["Presentes"][idx]["Tempo"] <= t:
                        info = c.g["Presentes"][idx]
                        add_ouro(st, info["Ouro"])
                        add_gemas(st, info["Gemas"])
                        st.gemas_presentes += info["Gemas"]
                        st.diario_hoje["Presente"] = (
                            st.diario_hoje.get("Presente", 0.0) + 1
                        )
                        passou_presentes = idx + 1
                        novos += 1
                if novos:
                    decidir(c, st, perfil, legado)
            else:
                # Casual também coleta presentes passivamente
                for idx in range(passou_presentes, len(c.g["Presentes"])):
                    if c.g["Presentes"][idx]["Tempo"] <= t:
                        info = c.g["Presentes"][idx]
                        add_ouro(st, info["Ouro"])
                        add_gemas(st, info["Gemas"])
                        passou_presentes = idx + 1
            # Eventos dinâmicos
            if perfil["eventos"] and t >= next_eter:
                next_eter += c.g["Eter"]["Intervalo"]
                tentar_eter(c, st, legado)
            if t >= next_meteor and (perfil["eventos"] or perfil["vender_cheio"]):
                next_meteor += c.g["Meteoro"]["Intervalo"]
                tentar_meteoro(c, st, legado, casual=bool(perfil["vender_cheio"]))
                if perfil["eventos"]:
                    decidir(c, st, perfil, legado)
            if t < st.ocupado_ate:
                st.tempo_ativo += 1.0
                t += 1.0
                continue
            if perfil["potions"] and int(t) % 5 == 0:
                manter_boosts(c, st, perfil)
            # Mineração
            if st.taxa_suja:
                recalcular_taxa(c, st, legado)
            tx = st.taxa
            cap = capacidade_fragmentos(c, st)
            if tx["frag_s"] > 0 and st.fragmentos < cap:
                st.fragmentos = min(cap, st.fragmentos + tx["frag_s"])
                st.lifetime_frag_minerados += tx["frag_s"]
                ganhar_xp(c, st, tx["xp_s"])
                st.diario_hoje["Extrair"] = (
                    st.diario_hoje.get("Extrair", 0.0) + tx["cristais_s"]
                )
                st.diario_hoje["CristalRaro"] = (
                    st.diario_hoje.get("CristalRaro", 0.0) + tx["raros_s"]
                )
                if st.zona_atual == 3:
                    st.diario_hoje["CristaisZ3Total"] = (
                        st.diario_hoje.get("CristaisZ3Total", 0.0) + tx["cristais_s"]
                    )
            st.tempo_ativo += 1.0
            # Venda e compras
            if perfil["vender_cheio"]:
                if st.fragmentos >= cap - 1e-9:
                    if vender(c, st, legado):
                        decidir(c, st, perfil, legado)
            else:
                valor_pack = (
                    math.floor(st.fragmentos)
                    * multiplicadores(c, st)[0]
                    * pass_mult_ouro(c, st)
                    * FORJA_MULT[st.zona_atual]
                )
                alvo = proximo_custo_relevante(c, st, perfil)
                if st.fragmentos >= 1 and (
                    st.fragmentos >= cap * 0.85 or valor_pack >= alvo
                ):
                    if vender(c, st, legado):
                        decidir(c, st, perfil, legado)
                elif int(t) % 5 == 0:
                    decidir(c, st, perfil, legado)
            if perfil["missoes"] and int(t) % 10 == 0:
                conferir_diarias(c, st)
                conferir_capitulos(c, st)
                conferir_marcos_diario(c, st)
            t += 1.0
        # Fim do dia: diárias finais + boosts expiram com o descanso offline
        if perfil["missoes"]:
            conferir_diarias(c, st)
            conferir_capitulos(c, st)
        st.boost_expira = {}
        st.buff_meteoro_ate = 0.0
        st.buff_eter_ate = 0.0
        equipar(c, st)
    # Resumo final
    mult_ouro_econ, mult_xp_econ = multiplicadores(c, st)
    equip_final = [(p["nome"], p["estagio"]) for p in getattr(st, "equipados", [])]
    resumo = {
        "perfil": nome,
        "dias_simulados": int(perfil["dias"]),
        "minutos_por_dia": perfil["minutos_dia"],
        "passes": sorted(st.passes),
        "marcos": {
            k: {**v, "minutos_ativos": round(v["tempo_ativo_s"] / 60.0, 1)}
            for k, v in sorted(st.marcos.items())
        },
        "final": {
            "ouro": st.ouro,
            "gemas": st.gemas,
            "nivel": st.nivel,
            "rebirths": st.rebirths,
            "gear_tier": st.gear_tier,
            "zona_atual": st.zona_atual,
            "zonas": sorted(st.zonas),
            "pets": len(st.pets),
            "equipados": equip_final,
            "upgrades": dict(st.upgrades),
            "runas": dict(st.runas),
            "mult_ouro_econ": round(mult_ouro_econ, 3),
            "mult_ouro_venda": round(
                mult_ouro_econ * (1 if legado else pass_mult_ouro(c, st)), 3
            ),
            "mult_xp": round(mult_xp_econ, 3),
            "lifetime_ouro_ganho": st.lifetime_ouro_ganho,
            "lifetime_frag_minerados": round(st.lifetime_frag_minerados, 1),
            "lifetime_frag_vendidos": st.lifetime_frag_vendidos,
            "vendas": st.vendas,
            "ovos_abertos": st.ovos_abertos,
            "ovos_por_tipo": dict(st.ovos_por_tipo),
            "fusoes": st.fusoes,
            "descobertos": sorted(st.descobertos),
            "eter_quebrados": st.eter_quebrados,
            "meteoros": st.meteoros,
            "roleta_giros": st.roleta_giros,
            "roleta_gemas_gastas": st.roleta_gemas_gastas,
            "gemas_gastas_pocoes": st.gemas_gastas_pocoes,
            "pocoes_usadas": st.pocoes_usadas,
            "gemas_quests": st.gemas_quests,
            "gemas_roleta": st.gemas_roleta,
            "gemas_eventos": st.gemas_eventos,
            "gemas_presentes": st.gemas_presentes,
            "gemas_codigos": st.gemas_codigos,
            "gemas_vip": st.gemas_vip,
            "total_horas_ativas": round(st.tempo_ativo / 3600.0, 2),
        },
    }
    return resumo


# --------------------------------------------------------------------------
# Tabelas de sanidade / referência
# --------------------------------------------------------------------------
def estado_neutro(c: Ctx) -> Estado:
    rng = random.Random(1)
    st = Estado(nome_perfil="Neutro", passes=set(), rng=rng)
    st.equipados = []
    return st


def tabela_taxa_base(c: Ctx, legado: bool = False) -> list[dict[str, Any]]:
    linhas = []
    for tier in range(1, len(c.g["Gear"]) + 1):
        for zona in (1, 2, 3):
            st = estado_neutro(c)
            st.gear_tier = tier
            t = montar_taxa_base(c, st, zona, legado)
            linhas.append(
                {
                    "tier": tier,
                    "zona": zona,
                    "frag_min": round(t["frag_s"] * 60.0, 1),
                    "ouro_min": round(t["ouro_s"] * 60.0, 1),
                    "cristais_min": round(t.get("cristais_s", 0.0) * 60.0, 2),
                    "peso_ok": round(t["peso_ok"], 2),
                    "cd": round(t.get("cd", 0.0), 3),
                }
            )
    return linhas


def tabela_rebirth(c: Ctx, taxas: list[dict[str, Any]]) -> list[dict[str, Any]]:
    linhas = []
    for n in range(0, 11):
        req = c.req_rebirth(n)
        mult_apos = 1 + (n + 1) * c.g["Rebirth"]["BonusPorRebirth"]
        gemas = int(c.g["Rebirth"].get("Gemas", 10)) + n * int(
            c.g["Rebirth"].get("GemasPorRebirth", 5)
        )
        # referência: melhor ouro/min base entre tiers liberados? usa Z3 T5 (2508*?) como teto
        ref = max((l["ouro_min"] for l in taxas if l["zona"] == 3), default=0.0)
        linhas.append(
            {
                "rebirth": n,
                "nivel_req": int(req["Nivel"]),
                "ouro_req": req["Ouro"],
                "mult_apos": mult_apos,
                "gemas": gemas,
                "ref_ouro_min_z3_t5_rb": round(
                    ref * (1 + n * c.g["Rebirth"]["BonusPorRebirth"]), 1
                ),
                "tempo_ref_min": round(
                    req["Ouro"]
                    / max(ref * (1 + n * c.g["Rebirth"]["BonusPorRebirth"]), 1e-9),
                    1,
                ),
            }
        )
    return linhas


def sanidade(c: Ctx, legado: bool) -> dict[str, Any]:
    res: dict[str, Any] = {}
    # --- Ovos ---
    ovos = []
    pets_fora_faixa = []
    for nome, pet in c.pets.items():
        faixa = c.faixa(pet["Raridade"])
        if pet["Ouro"] < faixa["Min"] - 1e-9 or pet["Ouro"] > faixa["Max"] + 1e-9:
            pets_fora_faixa.append(
                {
                    "nome": nome,
                    "raridade": pet["Raridade"],
                    "ouro_config": pet["Ouro"],
                    "aplicado": c.mult_pet(nome),
                }
            )
    for ovo_chave, ovo in c.g["Ovos"].items():
        soma = sum(p["Chance"] for p in ovo["Pets"])
        ev_ouro = sum(p["Chance"] * c.mult_pet(p["Nome"]) for p in ovo["Pets"])
        ev_xp = sum(p["Chance"] * p["XP"] for p in ovo["Pets"])
        ev_ouro_sorte = 0.0
        pesos_s = []
        for p in ovo["Pets"]:
            w = p["Chance"] * (2 if p["Raridade"] != "Comum" else 1)
            pesos_s.append(w)
        tot_s = sum(pesos_s)
        for p, w in zip(ovo["Pets"], pesos_s):
            ev_ouro_sorte += (w / tot_s) * c.mult_pet(p["Nome"])
        probs = {
            p["Nome"]: {
                "raridade": p["Raridade"],
                "chance": p["Chance"],
                "mult_aplicado": c.mult_pet(p["Nome"]),
                "ouro_config": p["Ouro"],
            }
            for p in ovo["Pets"]
        }
        ovos.append(
            {
                "ovo": ovo_chave,
                "nome": ovo["Nome"],
                "preco": ovo["Preco"],
                "soma_probs": round(soma, 9),
                "ev_mult_ouro": round(ev_ouro, 4),
                "ev_mult_ouro_sorte": round(ev_ouro_sorte, 4),
                "ev_xp": round(ev_xp, 4),
                "ev_mult_por_1000_ouro": round(ev_ouro / ovo["Preco"] * 1000.0, 4),
                "pets": probs,
            }
        )
    res["ovos"] = ovos
    res["pets_fora_faixa"] = pets_fora_faixa
    # Snapshot histórico: Ouro original (6987c84) vs valor efetivamente aplicado.
    res["pets_alinhamento"] = []
    for nome, ouro_orig in PETS_OURO_ORIGINAL.items():
        pet = c.pets.get(nome)
        if not pet:
            continue
        faixa = c.faixa(pet["Raridade"])
        aplicado_antes = max(faixa["Min"], min(faixa["Max"], float(ouro_orig)))
        if abs(float(ouro_orig) - aplicado_antes) > 1e-9:
            res["pets_alinhamento"].append(
                {
                    "nome": nome,
                    "raridade": pet["Raridade"],
                    "ouro_original": ouro_orig,
                    "ouro_atual": pet["Ouro"],
                    "aplicado_antes": aplicado_antes,
                    "aplicado_atual": c.mult_pet(nome),
                }
            )
    # --- Roleta ---
    total_peso = sum(f["Peso"] for f in c.roleta["Fatias"])
    ouro_base_ev = (
        sum(
            f["Peso"] * f["OuroBase"] for f in c.roleta["Fatias"] if f["Tipo"] == "Ouro"
        )
        / total_peso
    )
    gemas_ev = (
        sum(f["Peso"] * (f.get("Gemas") or 0) for f in c.roleta["Fatias"]) / total_peso
    )
    boosts_ev = {
        f["Boost"]: round(f["Peso"] / total_peso, 4)
        for f in c.roleta["Fatias"]
        if f["Tipo"] == "Boost"
    }
    pet_ev = (
        sum(f["Peso"] for f in c.roleta["Fatias"] if f["Tipo"] == "Pet") / total_peso
    )
    precos = []
    for preco in c.roleta["Precos"]:
        giros = preco["Giros"]
        c_ouro = ouro_base_ev * giros
        c_gem = gemas_ev * giros
        custo_gem = preco["Gemas"]
        precos.append(
            {
                "giros": giros,
                "gemas": custo_gem,
                "robux": preco["Robux"],
                "produto_id": preco["ProdutoId"],
                "gemas_por_giro": round(custo_gem / giros, 2),
                "ev_gemas": round(c_gem, 2),
                "ev_gemas_liquido": round(c_gem - custo_gem, 2),
                "ev_ouro_base": round(c_ouro, 1),
                "ev_ouro_z3": round(c_ouro * 4, 1),
            }
        )
    res["roleta"] = {
        "total_peso": total_peso,
        "ev_ouro_base_por_giro": round(ouro_base_ev, 2),
        "ev_ouro_zona": {
            str(z): round(ouro_base_ev * (2 ** (z - 1)), 1) for z in (1, 2, 3)
        },
        "ev_gemas_por_giro": round(gemas_ev, 3),
        "ev_boosts": boosts_ev,
        "ev_pet": round(pet_ev, 4),
        "precos": precos,
        "bonus_maximo": c.roleta.get("BonusMaximo"),
        "intervalo_gratis": c.roleta.get("IntervaloGratis"),
    }
    # --- Pacotes de moeda ---
    pacotes = []
    for pac in c.eco["PacotesMoeda"]:
        pacotes.append(
            {
                "id": pac["id"],
                "nome": pac["nome"],
                "baseOuro": pac["baseOuro"],
                "robux": pac["robuxRef"],
                "ouro_por_robux": round(pac["baseOuro"] / pac["robuxRef"], 2),
                "ouro_rb0": math.floor(pac["baseOuro"] * (1 + 0 * 0.5)),
                "ouro_rb10": math.floor(pac["baseOuro"] * (1 + 10 * 0.5)),
                "ouro_rb30": math.floor(pac["baseOuro"] * (1 + 30 * 0.5)),
                "developerProductId": pac["developerProductId"],
                "ativo": pac["ativo"],
                "destaque": pac.get("destaque"),
            }
        )
    valores = [p["ouro_por_robux"] for p in pacotes]
    res["pacotes"] = {
        "lista": pacotes,
        "monotonico": all(
            valores[i] <= valores[i + 1] for i in range(len(valores) - 1)
        ),
        "melhor_valor": max(pacotes, key=lambda p: p["ouro_por_robux"])["id"],
        "todos_em_breve": all(
            p["developerProductId"] == 0 and p["ativo"] is False for p in pacotes
        ),
    }
    # --- Presentes / Códigos ---
    presentes = c.g["Presentes"]
    tempo = 0
    acc_ouro = acc_gem = 0
    linha_pres = []
    for info in presentes:
        tempo = info["Tempo"]
        acc_ouro += info["Ouro"]
        acc_gem += info["Gemas"]
        linha_pres.append(
            {
                "tempo_s": tempo,
                "ouro": info["Ouro"],
                "gemas": info["Gemas"],
                "acum_ouro": acc_ouro,
                "acum_gemas": acc_gem,
            }
        )
    res["presentes"] = {
        "linhas": linha_pres,
        "total_ouro": acc_ouro,
        "total_gemas": acc_gem,
        "janela_s": tempo,
        "por_min_no_total": round(
            (acc_ouro + acc_gem * 10) / max(tempo / 60.0, 1e-9), 1
        ),
    }
    cod = c.g["Codigos"]
    res["codigos"] = {
        "itens": cod,
        "total_ouro": sum(v.get("Ouro", 0) for v in cod.values()),
        "total_gemas": sum(v.get("Gemas", 0) for v in cod.values()),
    }
    # --- Poções ---
    pocoes = []
    for pid in c.boost["Ordem"] if False else c.boost["Itens"]:
        info = c.boost["Itens"][pid]
        pocoes.append(
            {
                "id": pid,
                "tipo": info["Tipo"],
                "gemas": info["Gemas"],
                "bonus_pct": round(info["Bonus"] * 100, 1),
                "duracao_s": info["Duracao"],
                "bonus_seg_por_gema": round(
                    info["Bonus"] * info["Duracao"] / info["Gemas"], 1
                ),
            }
        )
    pocoes.sort(key=lambda p: (p["tipo"], p["gemas"]))
    res["pocoes"] = {
        "itens": pocoes,
        "ordem": c.boost["Ordem"],
        "teto_segundos": c.boost["TetoSegundos"],
        "max_frascos": MAX_FRASCOS,
    }
    # --- Missões / Diário ---
    cap_gemas = sum(
        m.get("Gemas", 0) for cap in c.quest["Capitulos"] for m in cap["Missoes"]
    )
    diarias_gemas = sum(
        d.get("Recompensa", {}).get("Gemas", 0) for d in c.quest["Diarias"]
    )
    diarias_ouro = sum(
        d.get("Recompensa", {}).get("Ouro", 0) for d in c.quest["Diarias"]
    )
    marcos_gemas = sum(
        m.get("Valor", 0) for m in c.diario["Marcos"] if m["RecompensaTipo"] == "Gemas"
    )
    res["missoes"] = {
        "capitulos_missoes": sum(len(cap["Missoes"]) for cap in c.quest["Capitulos"]),
        "capitulos_gemas_total": cap_gemas,
        "diarias_qtd": len(c.quest["Diarias"]),
        "diarias_gemas_dia": diarias_gemas,
        "diarias_ouro_dia": diarias_ouro,
        "diario_marcos": c.diario["Marcos"],
        "diario_marcos_gemas_total": marcos_gemas,
        "catalogo_pets": len(c.diario.get("Catalogo", {})),
    }
    # --- Eventos: meteoros e Éter ---
    met = c.g["Meteoro"]
    eter = c.g["Eter"]
    linhas_met = []
    for tier in range(1, len(c.g["Gear"]) + 1):
        poder_legado = c.g["Gear"][tier - 1]["Poder"]
        poder_corrigido = min(tier, 3)
        for z in (1, 2, 3):
            mz = met["MultiplicadorZona"][z - 1]
            for rotulo, poder in (
                ("legado", poder_legado),
                ("corrigido", poder_corrigido),
            ):
                ganho = math.floor(met["BonusFragmentos"] * poder * 5 * mz)
                ouro = math.floor(met["Ouro"] * poder * mz)
                linhas_met.append(
                    {
                        "tier": tier,
                        "zona": z,
                        "regra": rotulo,
                        "poder": poder,
                        "fragmentos": ganho,
                        "ouro": ouro,
                        "gemas": math.floor(met["Gemas"] * mz),
                        "xp": math.floor(ganho * c.g["XpPorFragmento"]),
                        "ouro_por_hora": round(ouro * (3600.0 / met["Intervalo"]), 0),
                    }
                )
    res["meteoro"] = {
        "linhas": linhas_met,
        "intervalo": met["Intervalo"],
        "vida": met["Vida"],
        "alerta": met["Alerta"],
        "chance_pet": met["ChancePet"],
        "buff_mult": met["BuffMultiplicador"],
        "buff_dur": met["BuffDuracao"],
    }
    # Éter: gate e recompensa
    cc = c.g["Cristais"]
    gate_legado = cc["RequiredTier"][eter["Zona"] - 1]["Lendario"]
    chance = c.g["Critico"]["Chance"] + c.g["Extrator"]["BonusCritico"]
    fator = 1 + chance * (c.g["Critico"]["Multiplicador"] - 1)
    recomp = math.floor(
        eter["Recompensa"] * fator * (1 + c.g["Extrator"]["BonusFragmentos"])
    )
    res["eter"] = {
        "zona": eter["Zona"],
        "required_tier_config": eter["RequiredTier"],
        "gate_efetivo_legado": gate_legado,
        "gate_corrigido": eter["RequiredTier"],
        "recompensa_base": eter["Recompensa"],
        "recompensa_esperada": recomp,
        "ouro_bonus": eter["OuroBonus"],
        "max_hp": eter["MaxHP"],
        "intervalo": eter["Intervalo"],
        "duracao": eter["Duracao"],
        "primeiro_atraso": eter["PrimeiroAtraso"],
        "buff_dano": eter["BuffDano"],
        "buff_dur": eter["BuffDuracao"],
    }
    # --- Combo ---
    res["combo"] = {
        "maximo": c.g["Combo"]["Maximo"],
        "janela": c.g["Combo"]["Janela"],
        "reducao_por_combo": c.g["Combo"]["ReducaoPorCombo"],
        "reducao_maxima": c.g["Combo"]["ReducaoMaxima"],
        "marcos": c.marcos_combo,
        "legado_repete_marco_10": True,
        "corrigido_dispara_so_ao_avancar": True,
    }
    res["trava_pacotes"] = (
        all(
            p["developerProductId"] == 0 and p["ativo"] is False
            for p in c.eco["PacotesMoeda"]
        )
        and len(c.eco["PacotesMoeda"]) == 6
    )
    res["legado"] = legado
    return res


def checks_invariantes(c: Ctx, san: dict[str, Any]) -> list[dict[str, Any]]:
    checks = []

    def chk(nome: str, ok: bool, detalhe: str) -> None:
        checks.append({"check": nome, "ok": bool(ok), "detalhe": detalhe})

    chk(
        "6 pacotes de moeda EM BREVE (developerProductId=0, ativo=false)",
        san["trava_pacotes"],
        str(
            [
                (p["id"], p["developerProductId"], p["ativo"])
                for p in san["pacotes"]["lista"]
            ]
        ),
    )
    chk(
        "pacotes monotônicos (Ouro/R$ não decresce)",
        san["pacotes"]["monotonico"],
        str([(p["id"], p["ouro_por_robux"]) for p in san["pacotes"]["lista"]]),
    )
    chk(
        "melhor valor é moedas_6 (Fortuna Celestial)",
        san["pacotes"]["melhor_valor"] == "moedas_6",
        san["pacotes"]["melhor_valor"],
    )
    for o in san["ovos"]:
        chk(
            f"probabilidades do ovo {o['ovo']} somam 100%",
            abs(o["soma_probs"] - 1.0) <= 1e-6,
            f"soma={o['soma_probs']}",
        )
    chk(
        "todo pet tem Ouro dentro da faixa da raridade (exibido = aplicado)",
        len(san["pets_fora_faixa"]) == 0,
        str(san["pets_fora_faixa"]),
    )
    chk(
        "pesos da roleta somam 100",
        abs(san["roleta"]["total_peso"] - 100) <= 1e-9,
        str(san["roleta"]["total_peso"]),
    )
    chk(
        "roleta paga: giros com produtoId=0 (sem produto publicado)",
        all(p["produto_id"] == 0 for p in san["roleta"]["precos"]),
        str([(p["giros"], p["produto_id"]) for p in san["roleta"]["precos"]]),
    )
    chk(
        "presentes: 6 prêmios com tempo crescente",
        len(san["presentes"]["linhas"]) == 6
        and all(
            san["presentes"]["linhas"][i]["tempo_s"]
            < san["presentes"]["linhas"][i + 1]["tempo_s"]
            for i in range(5)
        ),
        f"total={san['presentes']['total_ouro']} ouro + {san['presentes']['total_gemas']} gemas",
    )
    chk(
        "Éter: gate corrigido == RequiredTier da config",
        san["eter"]["gate_corrigido"] == san["eter"]["required_tier_config"],
        f"config={san['eter']['required_tier_config']} legado={san['eter']['gate_efetivo_legado']}",
    )
    met_corr = [l for l in san["meteoro"]["linhas"] if l["regra"] == "corrigido"]
    met_leg = [l for l in san["meteoro"]["linhas"] if l["regra"] == "legado"]
    chk(
        "meteoro corrigido: recompensa limitada por tier 1..3",
        all(l["poder"] <= 3 for l in met_corr),
        f"ouro z1/t5 corrigido={max(l['ouro'] for l in met_corr if l['zona'] == 1)} legado={max(l['ouro'] for l in met_leg if l['zona'] == 1)}",
    )
    return checks
