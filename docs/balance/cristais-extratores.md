# Cristais com HP & Extratores — Números Fechados (Fase 2)

> Design, não código. Migração sobre `GameConfig.luau`, `Economy.luau` e `extrair()` de `GameServer.luau`.
> Hoje: 1 de `Vida` por golpe e fragmentos **por golpe**. Novo: **HP real + recompensa única na quebra**.
> `Venda na Forja` continua 1 fragmento = 1 ouro (premissa usada nos cálculos do item 4).

## Regras fixas (não alteráveis)
- Nada por golpe; recompensa só em `HP <= 0`.
- `MaxHP = math.floor(BaseHP_Zona * RaridadeMult * ScaleFactor)`
- `ShardReward = math.floor(BaseShards_Zona * RaridadeMult * ScaleFactor^1.25)`
- `ScaleFactor` em `0,75..1,45`, mais valores altos em raridade alta.
- Cooldown autoritativo `0,90 s` (T1) → `0,55 s` (T5).
- `RequiredExtractorTier`: extrator menor **não causa dano** (popup).
- Ilhas e extratores exigem Nível (+Ouro no upgrade).

`^1.25` faz o cristal grande valer um pouco mais por HP que o pequeno — paga o risco de mais golpes sem estourar a economia.

---

## 1. Cristais por zona

`RaridadeMult`: **Comum 1,0 · Raro 1,8 · Épico 3,0 · Lendário 4,5**. O Lendário tem 4,5x o HP mas paga 4,5x mais, mantendo o fragmento/segundo competitivo quando se tem o tier certo.

| Zona | Nível | `BaseHP` | `BaseShards` |
|---|---|---|---|
| Z1 Clareira | 1 | 90 | 5 |
| Z2 Vale | 5 | 300 | 45 |
| Z3 Núcleo | 15 | 1400 | 380 |

HP cresce 3,3x e 4,7x; fragmentos 9x e 8,4x — a recompensa cresce mais que o HP para compensar o custo dos upgrades.

### Distribuição de `ScaleFactor` (cada linha soma 100%)

| Raridade | 0,75 | 0,95 | 1,15 | 1,35 | 1,45 |
|---|---|---|---|---|---|
| Comum | 40% | 35% | 20% | 5% | 0% |
| Raro | 30% | 35% | 25% | 8% | 2% |
| Épico | 20% | 30% | 30% | 15% | 5% |
| Lendário | 10% | 25% | 35% | 20% | 10% |

Raridade alta concentra massa em SF grande: o Lendário tem 30% de chance de SF ≥ 1,35 contra 5% do Comum.

---

## 2. HP e tempo para quebrar (extrator do tier exigido)

`Tempo = math.ceil(HP / Damage) * Cooldown`. Coluna "médio" usa o SF esperado; "faixa" usa HP mín–máx.

| Zona | Rar | Mult | HP mín–máx | Tier (Dmg@CD) | Golpes | Tempo méd | Faixa |
|---|---|---|---|---|---|---|---|
| Z1 | Comum | 1,0 | 67–130 | T1 (8@0,90) | 11 | 9,9 s | 8,1–15,3 |
| Z1 | Raro | 1,8 | 121–234 | T2 (18@0,80) | 9 | 7,2 s | 5,6–10,4 |
| Z1 | Épico | 3,0 | 202–391 | T2 (18@0,80) | 16 | 12,8 s | 9,6–17,6 |
| Z1 | Lendário | 4,5 | 303–587 | T3 (42@0,70) | 11 | 7,7 s | 5,6–9,8 |
| Z2 | Comum | 1,0 | 225–435 | T2 (18@0,80) | 16 | 12,8 s | 10,4–20,0 |
| Z2 | Raro | 1,8 | 405–783 | T3 (42@0,70) | 13 | 9,1 s | 7,0–13,3 |
| Z2 | Épico | 3,0 | 675–1305 | T3 (42@0,70) | 23 | 16,1 s | 11,9–22,4 |
| Z2 | Lendário | 4,5 | 1012–1957 | T4 (100@0,62) | 16 | 9,9 s | 6,8–12,4 |
| Z3 | Comum | 1,0 | 1050–2030 | T4 (100@0,62) | 14 | 8,7 s | 6,8–13,0 |
| Z3 | Raro | 1,8 | 1890–3654 | T4 (100@0,62) | 25 | 15,5 s | 11,8–22,9 |
| Z3 | Épico | 3,0 | 3150–6090 | T5 (240@0,55) | 19 | 10,5 s | 7,7–14,3 |
| Z3 | Lendário | 4,5 | 4725–9135 | T5 (240@0,55) | 30 | 16,5 s | 11,0–21,5 |

**Conta-chave (início × fim de zona, Cristal Comum):**
- Z1 T1: `ceil(83/8)=11 ×0,90 = 9,9 s` → ao comprar T2: `ceil(83/18)=5 ×0,80 = 4,0 s` ✔ 8–20 → 4–8.
- Z2 T2: `ceil(279/18)=16 ×0,80 = 12,8 s` → com T3: `ceil(279/42)=7 ×0,70 = 4,9 s` ✔.
- Z3 T4: `ceil(1302/100)=14 ×0,62 = 8,7 s` → com T5: `ceil(1302/240)=6 ×0,55 = 3,3 s` (fim, aceitável).

Comum segue a meta 8–20 s (início) e 4–8 s (fim). Raro/Épico/Lendário ficam 1,3–2x mais longos **de propósito**, pois pagam 1,8–4,5x mais.

---

## 3. Os 5 Extratores

| Tier | Nome | Damage | Cooldown | Nível | Ouro | Quebra até |
|---|---|---|---|---|---|---|
| 1 | Extrator Enferrujado | 8 | 0,90 s | 1 | 0 | Z1 Comum |
| 2 | Broca de Quartzo | 18 | 0,80 s | 3 | 400 | Z1 Raro/Épico, Z2 Comum |
| 3 | Lança de Plasma | 42 | 0,70 s | 5 | 3.000 | Z1 Lendário, Z2 Raro/Épico |
| 4 | Manopla Estelar | 100 | 0,62 s | 10 | 12.000 | Z2 Lendário, Z3 Comum/Raro |
| 5 | Núcleo Singularidade | 240 | 0,55 s | 15 | 50.000 | Z3 Épico/Lendário |

`RequiredExtractorTier` por zona/raridade:

| Zona | Comum | Raro | Épico | Lendário |
|---|---|---|---|---|
| Z1 | 1 | 2 | 2 | 3 |
| Z2 | 2 | 3 | 3 | 4 |
| Z3 | 4 | 4 | 5 | 5 |

**Coerência:** o extrator "da Z2" é o T3 (Nv.5). O Lendário da Z3 exige T5 → o T3 **não causa dano** (popup). Na verdade T3 não abre *nada* da Z3 (o Comum já pede T4). Damage e custos substituem `Gear.Poder` (1/3/8/20/55) e `Gear.Custo` (0/150/800/3500/15000) na migração.

---

## 4. Economia de fragmentos (pagar o próximo extrator)

`Cristais = ceil(Custo / ShardReward_médio)`; tempo = cristais × tempo médio da tabela do item 2.

| Zona | Upgrade | Custo | Cristais | Tempo |
|---|---|---|---|---|
| Z1 | T1→T2 | 400 | 102 (só Comum) | 16,7 min |
| Z2 | T2→T3 | 3.000 | 74 (só Comum) | 15,7 min |
| Z3 | T4→T5 | 50.000 | 105 (60% Comum / 40% Raro) | 19,7 min |
| Ponte | T3→T4 | 12.000 | 156 (40/40/20) | 23,2 min |

**Conta Z1:** `400 / 3,95 = 101,3 → 102` comuns × 9,8 s = 1.000 s = **16,7 min** ✔ (10–20). **Z2:** `3000 / 40,95 = 73,3 → 74` × 12,76 s = 944 s = **15,7 min** ✔. **Z3:** recompensa média 478,1 → `50000 / 478,1 = 104,6 → 105` × 11,25 s = 1.181 s = **19,7 min** ✔. O T4 (ponte) fica em 23 min por não ser "início de zona" — aceitável. Viagem entre cristais adiciona ~15–25%, mantendo Z1/Z2 dentro da meta.

---

## 5. XP por cristal e alcançabilidade de nível

`XP = math.floor(ShardReward * 2)` — reusa `XpPorFragmento = 2` já existente, agora creditado só na quebra. Cumulativo de `Economy.XpNecessario(n)=floor(100*n^1.5)`:

| Marco | XP acumulado |
|---|---|
| Nível 5 (entra Z2) | 1.701 |
| Nível 10 (Manopla T4) | 14.264 |
| Nível 15 (entra Z3) | 31.993 |

**Z1 → Nv.5:** Comum ~8 XP a cada 9,8 s ≈ 0,8 XP/s; `1701 / 0,8 ≈ 2.110 s = 35 min` ✔ (30–45). **Z2 → Nv.15:** faltam 30.292 XP; média ~11,6 XP/s (mix Comum/Raro/Épico) → `30.292 / 11,6 ≈ 2.610 s = 43 min` ✔. O Nv.5 também casa com T3 (Nv.5); o Nv.15 casa com T5 (Nv.15͏), então ao chegar na Z3 o jogador já pode comprar o extrator de Z3.

---

## Como testar (QA)

1. **HP:** spawnar 1 cristal de cada raridade/zona e conferir que `HP` cai no intervalo da tabela do item 2 (ex.: Z1 Comum entre 67 e 130; Z3 Lendário entre 4725 e 9135).
2. **Recompensa:** registrar o `ScaleFactor` do cristal e checar `ShardReward = floor(BaseShards*Mult*SF^1.25)`; confirmar que **nenhum** fragmento entra antes de `HP <= 0`.
3. **Gate:** com T3 tentar o Lendário da Z3 (deve mostrar popup e não tirar HP); com T5 deve quebrar. Confirmar também T1 não fere Raro da Z1.

## Pendências de código (para o scripter)
- Trocar `Vida-1` por `HP -= Damage` e mover a recompensa para o bloco de quebra.
- Adicionar `RequiredExtractorTier`/`Damage`/`Cooldown`/`Nivel`/`Custo` aos 5 extratores no `GameConfig`.
- Sortear `ScaleFactor` por raridade, gravar `MaxHP`/`SF` como atributos e calcular `ShardReward` no servidor.
