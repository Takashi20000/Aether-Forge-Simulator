# Simulação Econômica v265 — Antes × Depois

> Fase 5 da maratona `feat/mega-refino-v265` · 24/12/2026 · branch base `d9b8f8d`.
> **Números 100% lidos de `src/shared/`** via `tools/ler_configs_v265.luau` (Lune) — nada digitado à mão.
> Simulador: `tools/simular_economia.py` + núcleo `tools/simulador_economia_v265.py` (determinístico, semente 265).

## 1. Metodologia e premissas

- **Mineração analítica por valor esperado**: para cada zona e tier de Gear, calcula HP médio, golpes por cristal, cooldown com combo sustentado (10) + descontos (Extrator −15%, Runa Velocidade −25%, piso 0,55 s), crítico esperado (20% ×3; +15% na Zona 2 com Extrator; +15% Poder Titânico), bônus de fragmentos da Z2 (+50%), Ímã Etéreo (+10%) e viagem de 30 studs por cristal na velocidade real (`PlayerStats`).
- **Ciclo de jogo**: mineração contínua em ticks de 1 s; eventos globais (Meteoro a cada 180 s; Éter a partir de 45 s e depois a cada 150 s); Presentes por tempo de sessão; 1 giro grátis da Roleta por dia; pausas reais (8 s por venda na forja, 12 s por Meteoro, 10 s por Éter).
- **Sorteios discretos** (ovos, Roleta, pet do Meteoro a 15%) usam `random.Random(265)` — mesmo resultado em toda execução.
- **Compra de ovos**: 1 por vez com o preço da config (o passe TriploOvoAuto só agrupa 3 sem desconto; efeito econômico nulo).
- **Políticas de decisão**: venda Casual só com a mochila cheia; Engajado/Power vendem quando o valor cobre o próximo custo relevante ou a mochila passa de 85%. Prioridades: portal pendente (Engajado/Power) → Rebirth disponível → runas → próximo Gear → preencher slots de pet → fusão imediata (3 iguais) → upgrades de mochila/slots → ovos extras com reserva para o próximo Gear → velocidade/inventário. Casual não usa códigos, poções, fusão nem loja de gemas e coleta Meteoro apenas quando sorteado na zona atual. Engajado usa códigos uma vez, poções de Ouro/Dano, 1 giro pago/dia (25 gemas) com ≥100 gemas; Power usa todos os 11 passes, poções de XP e 10 giros (220 gemas) com ≥500 gemas.
- **Limitações**: não modela latência/click manual, morte, colisão, fila de servidor, DataStore real nem negociação; o objetivo é comparar fórmulas e expor muros, não prever retenção real.

### Perfis

| Perfil | Comportamento modelado |
|---|---|
| Casual | 12 min/dia; gratuito; presentes passivos; sem eventos; sem poções; sem fusão; só giro grátis; horizonte 365 dias |
| Engajado | 37 min/dia; gratuito; códigos/presentes; eventos (Meteoro+Éter); poções de Ouro/Dano/XP; fusão; roleta paga; horizonte 240 dias |
| Power | 90 min/dia; todos os 11 passes; códigos/presentes; eventos (Meteoro+Éter); poções de Ouro/Dano/XP; fusão; roleta paga; horizonte 180 dias |

## 2. Bugs de fórmula encontrados e corrigidos nesta fase

| # | Severidade | Local | Bug antes | Correção aplicada | Efeito esperado |
|---|---|---|---|---|---|
| 1 | **ALTO (economia)** | `src/server/GameServer.luau:1524-1531` (`vender`) | O ouro da venda usava só `Economy.Multiplicadores` — os passes **Dobro Ouro (×2), Mestre da Forja (+15%) e Imperador VIP (+50%)** não entravam no valor pago, embora aparecessem no `Estado` do HUD. | Novo helper puro `Economy.OuroVenda` que aplica `multPasse` e sanitiza; `vender` passa `Monetization.multOuro(jogador)`. Teste Lune cobre o multiplicador e bordas. | Pacotes de Ouro passam a pagar de fato o prometido; Power User sobe de renda. |
| 2 | **ALTO (economia)** | `src/server/GameServer.luau:1953-1975` (`danificarMeteoro`) | Dano usava `clamp(poder,1,3)`, mas **a recompensa usava `Gear.Poder` cru** (8/18/42/100/240): Meteoro dava 4.000 Ouro no T1 e até **240.000 Ouro** no T5 por zona 3, a cada 180 s. | Novo `Economy.PoderMeteoro(tier)` (1..3) e `Economy.RecompensaMeteoro(tier, multZona)` usados em dano, fragmentos, ouro, gemas e XP. Testes Lune cobrem tiers 1–5 e monotonia. | Fim da inflação de Ouro por evento; Meteoro vira bônus proporcional ao tier (1×–3×). |
| 3 | **MÉDIO (economia)** | `src/server/GameServer.luau:1359-1367` (`extrair` combo) | `MARCOS_COMBO[10]` disparava **em todo golpe** com combo no máximo (10), pois `atual[1]` ficava 10 e o marco era lido a cada golpe; 25/50 eram inalcançáveis com `Combo.Maximo = 10`. Bônus de +3×zona por golpe inflava fragmentos (Z3: +9/golpe). | Novos helpers `Economy.AvancarCombo`/`Economy.BonusMarcoCombo`: marco só dispara quando o combo **avança** para um valor da tabela (uma vez por sequência). Teste Lune cobre 9→10, 10→10 (não repete) e reset. | Fragmentos/min caem para o valor de projeto; combo vira bônus pontual. |
| 4 | **MÉDIO (consistência)** | `src/server/GameServer.luau:1340-1352` (`extrair` gate do Éter) | O Cristal de Éter declara `RequiredTier = 3` (rótulo "Tier 3+" e config), mas por ser `Lendario` na Zona 2 o gate real `PodeQuebrar` exigia **Tier 4**. | Novo `Economy.PodeQuebrarAlvo(tier, zona, raridade, ehEter, requiredTier)` usado em `extrair`: Éter respeita `Config.Eter.RequiredTier` (3); cristais normais seguem a tabela por raridade. Teste Lune. | Tier 3 passa a quebrar o Éter, como o jogador vê no rótulo; Tier 2 continua bloqueado. |
| 5 | **BAIXO (dados)** | `src/shared/GameConfig.luau` (`Ovos[*].Pets`, `PetExclusivo`) e `GameServer.luau` ordenação `Melhores` | Pets de ovos superiores tinham `Ouro` cru acima do teto da raridade (ex.: Orbe Astral 6.0, Entidade Celestial 25.0) e eram silenciosamente limitados por `MultiplicadorPet`; a ordenação `Melhores` usava o valor cru. | Config alinhada ao valor efetivamente aplicado (1.35/2.4/3.5/5.2 etc. — **multiplicadores aplicados idênticos aos de antes**); ordenação passa a usar `Economy.MultiplicadorPet`; teste Lune garante que todo pet fica dentro da faixa. | Fonte única: config, HUD, ranking e servidor mostram o mesmo número. |

## 3. Comparativo Antes (legado) × Depois (corrigido) por perfil

### Casual

| Marco | Antes (legado) | Depois (corrigido) |
|---|---|---|
| 1ª venda | dia 1 · 0,4 min ativos (sessão 0,4 min) | dia 1 · 2,1 min ativos (sessão 2,1 min) |
| 1º upgrade de mochila | dia 1 · 3,0 min ativos (sessão 3,0 min) | dia 1 · 7,7 min ativos (sessão 7,7 min) |
| 1º upgrade de extrator (Gear T2) | dia 1 · 3,0 min ativos (sessão 3,0 min) | dia 1 · 6,6 min ativos (sessão 6,6 min) |
| 1º ovo aberto | dia 1 · 0,4 min ativos (sessão 0,4 min) | dia 1 · 2,1 min ativos (sessão 2,1 min) |
| 3º pet | dia 1 · 1,4 min ativos (sessão 1,4 min) | dia 1 · 4,3 min ativos (sessão 4,3 min) |
| 1ª fusão | não em 365 dias | não em 365 dias |
| Rebirth 1 | dia 1 · 7,9 min ativos (sessão 7,9 min) | dia 2 · 18,9 min ativos (sessão 6,9 min) |
| Rebirth 2 | dia 2 · 15,2 min ativos (sessão 3,2 min) | dia 4 · 37,4 min ativos (sessão 1,4 min) |
| Rebirth 3 | dia 3 · 24,8 min ativos (sessão 0,8 min) | dia 5 · 54,2 min ativos (sessão 6,2 min) |
| Rebirth 5 | dia 4 · 46,8 min ativos (sessão 10,8 min) | dia 8 · 93,3 min ativos (sessão 9,3 min) |
| Rebirth 10 | dia 14 · 163,8 min ativos (sessão 7,8 min) | dia 22 · 260,9 min ativos (sessão 8,9 min) |
| Zona 2 liberada | dia 1 · 5,5 min ativos (sessão 5,5 min) | dia 2 · 16,7 min ativos (sessão 4,7 min) |
| Zona 3 liberada | dia 2 · 15,2 min ativos (sessão 3,2 min) | dia 5 · 52,6 min ativos (sessão 4,5 min) |

| Indicador final | Antes | Depois |
|---|---|---|
| Ouro em caixa | 12.042.387.939 | 31.107.727.281 |
| Gemas em caixa | 3.486 | 3.410 |
| Nível / Rebirths | 255 / 17 | 363 / 16 |
| Gear / Zona atual | T5 / Z3 | T5 / Z3 |
| Pets (equipados) | 100 (Tita Ancestral Normal, Tita Ancestral Normal, Tita Ancestral Normal, Tita Ancestral Normal) | 100 (Tita Ancestral Normal, Tita Ancestral Normal, Guardião de Magma Normal, Guardião de Magma Normal) |
| Multiplicador Ouro (economia × passe = venda) | x2160.49 × x1 (passe ignorado) = x2160.49 | x2234.7 × x1.00 = x2234.7 |
| Ouro total ganho na vida | 83.037.772.231 | 58.490.698.878 |
| Fragmentos minerados | 41.287.390 | 38.325.284 |
| Vendas / ovos abertos / fusões | 19.509 / 100 / 0 | 17.875 / 100 / 0 |
| Meteoros / Éteres quebrados | 370 / 0 | 367 / 0 |
| Giros da roleta (gemas gastas) | 365 (0) | 365 (0) |
| Poções usadas (gemas gastas) | 0 (0) | 0 (0) |
| Gemas: quests / roleta / eventos / presentes / códigos / VIP | 0 / 1.170 / 1.460 / 0 / 0 / 0 | 0 / 1.215 / 1.429 / 0 / 0 / 0 |
| Horas ativas simuladas | 73,0 | 73,0 |

> **Muro pós-10:** Casual termina em Rebirth 16 de 30 após 73,0 h ativas (58.490.698.878 de Ouro ganho na vida; antes: Rebirth 17). Cada passo acima de 10 custa dezenas a centenas de milhões de Ouro.

### Engajado

| Marco | Antes (legado) | Depois (corrigido) |
|---|---|---|
| 1ª venda | dia 1 · 0,1 min ativos (sessão 0,1 min) | dia 1 · 0,6 min ativos (sessão 0,6 min) |
| 1º upgrade de mochila | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| 1º upgrade de extrator (Gear T2) | dia 1 · 2,8 min ativos (sessão 2,8 min) | dia 1 · 3,7 min ativos (sessão 3,7 min) |
| 1º ovo aberto | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| 3º pet | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| 1ª fusão | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| Rebirth 1 | dia 1 · 11,3 min ativos (sessão 11,3 min) | dia 1 · 10,9 min ativos (sessão 10,9 min) |
| Rebirth 2 | dia 1 · 13,7 min ativos (sessão 13,7 min) | dia 1 · 15,9 min ativos (sessão 15,9 min) |
| Rebirth 3 | dia 1 · 16,0 min ativos (sessão 15,9 min) | dia 1 · 21,0 min ativos (sessão 21,0 min) |
| Rebirth 5 | dia 1 · 21,2 min ativos (sessão 21,2 min) | dia 1 · 27,9 min ativos (sessão 27,9 min) |
| Rebirth 10 | dia 2 · 40,8 min ativos (sessão 3,8 min) | dia 2 · 52,0 min ativos (sessão 14,9 min) |
| Zona 2 liberada | dia 1 · 7,9 min ativos (sessão 7,9 min) | dia 1 · 9,0 min ativos (sessão 9,0 min) |
| Zona 3 liberada | dia 1 · 13,7 min ativos (sessão 13,7 min) | dia 1 · 15,9 min ativos (sessão 15,9 min) |

| Indicador final | Antes | Depois |
|---|---|---|
| Ouro em caixa | 2.302.209.141.993 | 1.474.568.100.490 |
| Gemas em caixa | 90 | 90 |
| Nível / Rebirths | 1000 / 21 | 1000 / 21 |
| Gear / Zona atual | T5 / Z3 | T5 / Z3 |
| Pets (equipados) | 100 (Entidade Celestial Etereo, Entidade Celestial Etereo, Entidade Celestial Etereo, Fenix de Quartzo Etereo) | 100 (Entidade Celestial Etereo, Entidade Celestial Etereo, Fenix de Quartzo Etereo, Fenix de Quartzo Etereo) |
| Multiplicador Ouro (economia × passe = venda) | x35301.981 × x1 (passe ignorado) = x35301.981 | x32811.8 × x1.00 = x32811.8 |
| Ouro total ganho na vida | 5.541.051.982.661 | 4.713.373.887.270 |
| Fragmentos minerados | 90.758.194 | 88.693.739 |
| Vendas / ovos abertos / fusões | 49.475 / 722 / 313 | 47.054 / 708 / 305 |
| Meteoros / Éteres quebrados | 2.877 / 3.581 | 2.879 / 3.578 |
| Giros da roleta (gemas gastas) | 507 (6.675) | 523 (7.075) |
| Poções usadas (gemas gastas) | 1.333 (8.009) | 1.333 (8.013) |
| Gemas: quests / roleta / eventos / presentes / códigos / VIP | 3.721 / 1.230 / 8.554 / 19 / 8 / 0 | 3.721 / 1.575 / 8.613 / 19 / 8 / 0 |
| Horas ativas simuladas | 148,0 | 148,0 |

> **Muro pós-10:** Engajado termina em Rebirth 21 de 30 após 148,0 h ativas (4.713.373.887.270 de Ouro ganho na vida; antes: Rebirth 21). Cada passo acima de 10 custa dezenas a centenas de milhões de Ouro.

### Power

| Marco | Antes (legado) | Depois (corrigido) |
|---|---|---|
| 1ª venda | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| 1º upgrade de mochila | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| 1º upgrade de extrator (Gear T2) | dia 1 · 0,9 min ativos (sessão 0,9 min) | dia 1 · 0,8 min ativos (sessão 0,8 min) |
| 1º ovo aberto | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| 3º pet | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| 1ª fusão | dia 1 · 0,0 min ativos (sessão 0,0 min) | dia 1 · 0,0 min ativos (sessão 0,0 min) |
| Rebirth 1 | dia 1 · 3,9 min ativos (sessão 3,9 min) | dia 1 · 2,9 min ativos (sessão 2,9 min) |
| Rebirth 2 | dia 1 · 5,3 min ativos (sessão 5,3 min) | dia 1 · 4,0 min ativos (sessão 4,0 min) |
| Rebirth 3 | dia 1 · 6,0 min ativos (sessão 6,0 min) | dia 1 · 4,6 min ativos (sessão 4,5 min) |
| Rebirth 5 | dia 1 · 7,4 min ativos (sessão 7,4 min) | dia 1 · 5,6 min ativos (sessão 5,6 min) |
| Rebirth 10 | dia 1 · 12,3 min ativos (sessão 12,3 min) | dia 1 · 8,4 min ativos (sessão 8,4 min) |
| Zona 2 liberada | dia 1 · 2,5 min ativos (sessão 2,5 min) | dia 1 · 2,3 min ativos (sessão 2,3 min) |
| Zona 3 liberada | dia 1 · 5,3 min ativos (sessão 5,3 min) | dia 1 · 4,0 min ativos (sessão 4,0 min) |

| Indicador final | Antes | Depois |
|---|---|---|
| Ouro em caixa | 26.138.790.820.057 | 21.820.020.620.775 |
| Gemas em caixa | 481 | 306 |
| Nível / Rebirths | 1000 / 23 | 1000 / 25 |
| Gear / Zona atual | T5 / Z3 | T5 / Z3 |
| Pets (equipados) | 200 (Entidade Celestial Etereo, Entidade Celestial Etereo, Entidade Celestial Etereo, Entidade Celestial Etereo) | 200 (Entidade Celestial Etereo, Entidade Celestial Etereo, Entidade Celestial Etereo, Entidade Celestial Etereo) |
| Multiplicador Ouro (economia × passe = venda) | x61776.875 × x1 (passe ignorado) = x61776.875 | x66719.025 × x3.45 = x230180.636 |
| Ouro total ganho na vida | 48.031.555.548.934 | 169.811.161.245.111 |
| Fragmentos minerados | 411.775.766 | 411.718.194 |
| Vendas / ovos abertos / fusões | 111.379 / 1.620 / 710 | 109.810 / 1.604 / 702 |
| Meteoros / Éteres quebrados | 5.219 / 6.475 | 5.219 / 6.476 |
| Giros da roleta (gemas gastas) | 390 (4.620) | 420 (5.280) |
| Poções usadas (gemas gastas) | 3.099 (18.595) | 3.094 (18.578) |
| Gemas: quests / roleta / eventos / presentes / códigos / VIP | 2.817 / 1.080 / 15.595 / 19 / 8 / 2.700 | 2.817 / 1.260 / 15.628 / 19 / 8 / 2.700 |
| Horas ativas simuladas | 270,0 | 270,0 |

> **Muro pós-10:** Power termina em Rebirth 25 de 30 após 270,0 h ativas (169.811.161.245.111 de Ouro ganho na vida; antes: Rebirth 23). Cada passo acima de 10 custa dezenas a centenas de milhões de Ouro.

## 4. Tabelas de referência (números lidos das configs)

### 4.1 Fragmentos/min e Ouro/min base por Tier de Gear × Zona (nível 1, sem pets/passes/rebirth)

Ouro/min usa `multOuro = 1` e o multiplicador de venda da forja da zona (1,0 / 1,1 / 1,25). Células onde o tier não quebra nenhuma raridade ficam zeradas.

| Gear | Zona | Fragmentos/min | Ouro/min (x1) | Cristais/min | % cristais quebráveis |
|---|---|---|---|---|---|
| T1 (Extrator Enferrujado) | Z1 | 47,5 | 47,5 | 8,48 | 60% |
| T1 (Extrator Enferrujado) | Z2 | 0,0 | 0,0 | 0,00 | 0% |
| T1 (Extrator Enferrujado) | Z3 | 0,0 | 0,0 | 0,00 | 0% |
| T2 (Broca de Quartzo) | Z1 | 105,1 | 105,1 | 11,53 | 97% |
| T2 (Broca de Quartzo) | Z2 | 390,9 | 430,0 | 6,81 | 60% |
| T2 (Broca de Quartzo) | Z3 | 0,0 | 0,0 | 0,00 | 0% |
| T3 (Lança de Plasma) | Z1 | 174,9 | 174,9 | 17,60 | 100% |
| T3 (Lança de Plasma) | Z2 | 869,5 | 956,4 | 9,76 | 97% |
| T3 (Lança de Plasma) | Z3 | 0,0 | 0,0 | 0,00 | 0% |
| T4 (Manopla Estelar) | Z1 | 217,3 | 217,3 | 21,87 | 100% |
| T4 (Manopla Estelar) | Z2 | 1.551,4 | 1.706,5 | 16,09 | 100% |
| T4 (Manopla Estelar) | Z3 | 4.295,3 | 5.369,2 | 6,92 | 85% |
| T5 (Núcleo Singularidade) | Z1 | 244,3 | 244,3 | 24,58 | 100% |
| T5 (Núcleo Singularidade) | Z2 | 2.095,4 | 2.304,9 | 21,74 | 100% |
| T5 (Núcleo Singularidade) | Z3 | 8.787,9 | 10.984,9 | 10,75 | 100% |

### 4.2 Escala por Rebirth (requisito × multiplicador × teto de Ouro)

Referência de Ouro/min: Zona 3 com T5 e o multiplicador do Rebirth `n` (sem pets/passes). `Ouro req` já é o valor real cobrado no reset (o saldo é zerado).

| Rebirth n → n+1 | Nível req | Ouro req | Multiplicador após | Gemas ganhas | Ref. Ouro/min (Z3 T5) | Minutos de farm no req (ref.) |
|---|---|---|---|---|---|---|
| 0 → 1 | 10 | 10.000 | x1.50 | 10 | 10.985 | 0,9 |
| 1 → 2 | 15 | 26.000 | x2.00 | 15 | 16.477 | 1,6 |
| 2 → 3 | 20 | 67.600 | x2.50 | 20 | 21.970 | 3,1 |
| 3 → 4 | 25 | 175.760 | x3.00 | 25 | 27.462 | 6,4 |
| 4 → 5 | 30 | 456.976 | x3.50 | 30 | 32.955 | 13,9 |
| 5 → 6 | 35 | 1.188.137 | x4.00 | 35 | 38.447 | 30,9 |
| 6 → 7 | 40 | 3.089.157 | x4.50 | 40 | 43.940 | 70,3 |
| 7 → 8 | 45 | 8.031.810 | x5.00 | 45 | 49.432 | 162,5 |
| 8 → 9 | 50 | 20.882.706 | x5.50 | 50 | 54.924 | 380,2 |
| 9 → 10 | 55 | 54.295.036 | x6.00 | 55 | 60.417 | 898,7 |
| 10 → 11 | 60 | 141.167.095 | x6.50 | 60 | 65.909 | 2.141,8 |

> A curva `2,6^n` continua agressiva (o 10º Rebirth sozinho pede 54.295.036 e o acumulado até ele passa de 88.223.182 de Ouro); o teto `9e15` corrigido na F4 só afeta o requisito do 30º. Recomendação Tier B no RFC (não alterada nesta rodada para não desbalancear saves).

### 4.3 Pacotes de moeda (`Config.PacotesMoeda`)

| Pacote | Ouro base | Robux | Ouro/R$ | Ouro no Rebirth 10 | Ouro no Rebirth 30 | developerProductId | ativo |
|---|---|---|---|---|---|---|---|
| moedas_1 | 5.000 | 29 | 172,41 | 30.000 | 80.000 | 0 | false |
| moedas_2 | 15.000 | 79 | 189,87 | 90.000 | 240.000 | 0 | false |
| moedas_3 | 45.000 | 199 | 226,13 | 270.000 | 720.000 | 0 | false |
| moedas_4 | 120.000 | 449 | 267,26 | 720.000 | 1.920.000 | 0 | false |
| moedas_5 | 280.000 | 899 | 311,46 | 1.680.000 | 4.480.000 | 0 | false |
| moedas_6 | 750.000 | 1999 | 375,19 | 4.500.000 | 12.000.000 | 0 | false |

- Monotônico: **sim** · melhor valor: **moedas_6** (Fortuna Celestial, 375,2 Ouro/R$).
- Todos os 6 pacotes seguem `EM BREVE` (`developerProductId = 0`, `ativo = false`) — trava preservada; nada foi publicado.

### 4.4 Ovos — probabilidades, multiplicador efetivo e valor

| Ovo | Pet | Raridade | Chance | Multiplicador aplicado | Ouro na config |
|---|---|---|---|---|---|
| Ovo Cósmico | Orbe Astral | Comum | 55% | x1.35 | 1,35 |
| Ovo Cósmico | Cometa | Raro | 30% | x2.4 | 2,40 |
| Ovo Cósmico | Nebulosa | Epico | 12% | x3.5 | 3,50 |
| Ovo Cósmico | Entidade Celestial | Lendario | 3% | x5.2 | 5,20 |
| Ovo Cristalino | Sprite Azul | Comum | 60% | x1.35 | 1,35 |
| Ovo Cristalino | Prisma Vivo | Raro | 28% | x2.4 | 2,40 |
| Ovo Cristalino | Fenix de Quartzo | Epico | 10% | x3.5 | 3,50 |
| Ovo Cristalino | Dragao Prismatico | Lendario | 2% | x5.2 | 5,20 |
| Ovo de Pedra | Golem de Rocha | Comum | 65% | x1.2 | 1,20 |
| Ovo de Pedra | Cristalito | Raro | 25% | x1.9 | 1,90 |
| Ovo de Pedra | Guardião de Magma | Epico | 8% | x2.6 | 2,60 |
| Ovo de Pedra | Tita Ancestral | Lendario | 2% | x3.8 | 3,80 |

| Ovo | Preço | Soma % | EV multiplicador Ouro | EV com Runa Sorte | EV XP | EV mult. por 1.000 Ouro |
|---|---|---|---|---|---|---|
| Ovo Cósmico | 10.000 | 100.00% | x2.038 | x2.300 | x2.175 | 0,2039 |
| Ovo Cristalino | 1.000 | 100.00% | x1.936 | x2.187 | x1.326 | 1,9360 |
| Ovo de Pedra | 100 | 100.00% | x1.539 | x1.702 | x1.000 | 15,3900 |

**Antes (commit `6987c84`) — pets com `Ouro` fora da faixa da raridade (o excedente era limitado silenciosamente por `Economy.MultiplicadorPet`):**

| Pet | Raridade | Ouro original | Aplicado de fato (antes) | Ouro atual na config | Aplicado depois |
|---|---|---|---|---|---|
| Cristalito | Raro | 1,50 | 1,90 | 1,90 | 1,90 |
| Guardião de Magma | Epico | 2,00 | 2,60 | 2,60 | 2,60 |
| Tita Ancestral | Lendario | 3,00 | 3,80 | 3,80 | 3,80 |
| Sprite Azul | Comum | 2,20 | 1,35 | 1,35 | 1,35 |
| Prisma Vivo | Raro | 3,00 | 2,40 | 2,40 | 2,40 |
| Fenix de Quartzo | Epico | 4,50 | 3,50 | 3,50 | 3,50 |
| Dragao Prismatico | Lendario | 7,00 | 5,20 | 5,20 | 5,20 |
| Orbe Astral | Comum | 6,00 | 1,35 | 1,35 | 1,35 |
| Cometa | Raro | 9,00 | 2,40 | 2,40 | 2,40 |
| Nebulosa | Epico | 14,00 | 3,50 | 3,50 | 3,50 |
| Entidade Celestial | Lendario | 25,00 | 5,20 | 5,20 | 5,20 |
| Fragmento Estelar | Lendario | 30,00 | 5,20 | 5,20 | 5,20 |

**Depois:** todos os pets têm `Ouro` dentro da faixa da raridade (config = aplicado, multiplicadores efetivos idênticos aos de antes — só a fonte única mudou).

**Leitura:** o Ovo Cósmico (10.000 Ouro) custa 100× o de Pedra e entrega EV de multiplicador de Ouro x2.038 contra x1.539 (+32.5%), enquanto o EV de XP vai de x1.000 para x2.175 (+117.5%); o Cristalino (1.000) fica no meio (Ouro x1.936, XP x1.326). Para Ouro puro o retorno por preço cai nos ovos caros — recomendação Tier B de balanceamento, sem alterar preços agora.

### 4.5 Roleta da Sorte

| Indicador | Valor |
|---|---|
| Soma dos pesos | 100 |
| EV Ouro/giro (base, zona 1) | 396,00 |
| EV Ouro/giro por zona (Z1/Z2/Z3) | 396 / 792 / 1.584 |
| EV Gemas/giro | 3,00 |
| EV boosts/giro | ouro_15 12%, dano_15 10%, xp_15 10%, sorte_15 8% |
| EV pet lendário/giro | 4% (Dragão Prismático) |
| Cooldown do giro grátis | 10800 s (3 h) |

| Pacote de giros | Gemas | Gemas/giro | EV gemas | EV líquido (gemas) | EV Ouro Z1 | EV Ouro Z3 | ProdutoId |
|---|---|---|---|---|---|---|---|
| 1 | 25 | 25,00 | 3,00 | -22,00 | 396 | 1.584 | 0 |
| 3 | 70 | 23,33 | 9,00 | -61,00 | 1.188 | 4.752 | 0 |
| 10 | 220 | 22,00 | 30,00 | -190,00 | 3.960 | 15.840 | 0 |

> O giro pago é **dreno de gemas** (devolve 3 gemas de EV por 22–25 gastas) em troca de Ouro, boosts e 4% de pet lendário; o giro grátis diário é o grande atrativo. `BonusMaximo`/`BonusSpins` seguem sem uso (documentado na F4).

### 4.6 Presentes e Códigos

| Presente | Tempo de sessão | Ouro | Gemas | Acumulado Ouro | Acumulado Gemas |
|---|---|---|---|---|---|
| 1 | 60 s | 100 | 0 | 100 | 0 |
| 2 | 180 s | 250 | 1 | 350 | 1 |
| 3 | 360 s | 500 | 2 | 850 | 3 |
| 4 | 600 s | 800 | 3 | 1.650 | 6 |
| 5 | 900 s | 1.200 | 5 | 2.850 | 11 |
| 6 | 1.200 s | 2.000 | 8 | 4.850 | 19 |

- Total por sessão de 20 min: **4.850 Ouro + 19 Gemas** (resetado a cada sessão pela correção da F4).
- Códigos (uma vez por conta): **1.500 Ouro + 8 Gemas** — `FORJA2026` (500 Ouro / 0 Gemas), `GEMAS5` (0 Ouro / 5 Gemas), `LANCAMENTO` (1000 Ouro / 3 Gemas).

### 4.7 Poções de boost (gemas → bônus)

| Poção | Tipo | Gemas | Bônus | Duração | Bônus·s por gema |
|---|---|---|---|---|---|
| dano_15 | Dano | 7 | +50% | 900 s | 64 |
| dano_30 | Dano | 20 | +100% | 1800 s | 90 |
| ouro_15 | Ouro | 5 | +50% | 900 s | 90 |
| ouro_30 | Ouro | 14 | +100% | 1800 s | 129 |
| sorte_15 | Sorte | 8 | +50% | 900 s | 56 |
| sorte_30 | Sorte | 22 | +100% | 1800 s | 82 |
| vel_15 | Velocidade | 4 | +25% | 900 s | 56 |
| vel_30 | Velocidade | 10 | +50% | 1800 s | 90 |
| xp_15 | XP | 6 | +50% | 900 s | 75 |
| xp_30 | XP | 16 | +100% | 1800 s | 112 |

- Ordem de importância: Dano, Ouro, Velocidade, Sorte, XP; teto de 7200 s e 99 frascos por item.

### 4.8 Missões, Diárias e Diário

| Fonte | Conteúdo | Recompensa |
|---|---|---|
| Capítulos (3) × 5 missões | 15 missões permanentes | 75 Gemas no total (5 cada) |
| Diárias (8) | 8 missões por dia | 25 Gemas + 850 Ouro/dia |
| Diário — marcos (5) | 12 pets no catálogo | 35 Gemas + 500 Ouro + 2 poções (uma vez) |

> As diárias somam até 25 Gemas/dia para quem completa tudo — principal fonte recorrente de gemas junto com presentes/eventos; por isso Engajado/Power conseguem manter poções e giros pagos.

### 4.9 Eventos dinâmicos — Meteoro e Cristal de Éter

| Tier | Zona | Poder | Fragmentos | Ouro | Gemas | Ouro por hora (1 evento/180 s) |
|---|---|---|---|---|---|---|
| T1 | Z1 | 1 | 25 | 500 | 2 | 10.000 |
| T1 | Z2 | 1 | 37 | 750 | 3 | 15.000 |
| T1 | Z3 | 1 | 50 | 1.000 | 4 | 20.000 |
| T2 | Z1 | 2 | 50 | 1.000 | 2 | 20.000 |
| T2 | Z2 | 2 | 75 | 1.500 | 3 | 30.000 |
| T2 | Z3 | 2 | 100 | 2.000 | 4 | 40.000 |
| T3 | Z1 | 3 | 75 | 1.500 | 2 | 30.000 |
| T3 | Z2 | 3 | 112 | 2.250 | 3 | 45.000 |
| T3 | Z3 | 3 | 150 | 3.000 | 4 | 60.000 |
| T4 | Z1 | 3 | 75 | 1.500 | 2 | 30.000 |
| T4 | Z2 | 3 | 112 | 2.250 | 3 | 45.000 |
| T4 | Z3 | 3 | 150 | 3.000 | 4 | 60.000 |
| T5 | Z1 | 3 | 75 | 1.500 | 2 | 30.000 |
| T5 | Z2 | 3 | 112 | 2.250 | 3 | 45.000 |
| T5 | Z3 | 3 | 150 | 3.000 | 4 | 60.000 |

**Antes (legado), T5:** Z1 = 120.000 Ouro/h e 6.000 frags/evento; Z2 = 180.000 Ouro/h e 9.000 frags/evento; Z3 = 240.000 Ouro/h e 12.000 frags/evento — até 1,44 milhão de Ouro/hora só de meteoros. **Corrigido:** T5 = 1.000 Ouro (Z1) / 1.500 (Z2) / 2.000 (Z3) por evento (3.000–6.000 Ouro/h de bônus, proporcional ao tier 1×–3×).

- **Cristal de Éter:** Zona 2, HP 1.800, dura 75 s, aparece a partir de 45 s e depois a cada 150 s; recompensa ~765 fragmentos + 400 Ouro + buff x1.5 por 45 s.
- **Gate:** antes exigia Tier 4 (tabela por raridade) apesar do rótulo/config `RequiredTier = 3`; corrigido para Tier 3.

## 5. Invariantes e checagens automáticas (cenário corrigido)

| Checagem | Resultado | Detalhe |
|---|---|---|
| 6 pacotes de moeda EM BREVE (developerProductId=0, ativo=false) | OK | [('moedas_1', 0, False), ('moedas_2', 0, False), ('moedas_3', 0, False), ('moedas_4', 0, False), ('moedas_5', 0, False), ('moedas_6', 0, False)] |
| pacotes monotônicos (Ouro/R$ não decresce) | OK | [('moedas_1', 172.41), ('moedas_2', 189.87), ('moedas_3', 226.13), ('moedas_4', 267.26), ('moedas_5', 311.46), ('moedas_6', 375.19)] |
| melhor valor é moedas_6 (Fortuna Celestial) | OK | moedas_6 |
| probabilidades do ovo Cosmico somam 100% | OK | soma=1.0 |
| probabilidades do ovo Cristalino somam 100% | OK | soma=1.0 |
| probabilidades do ovo Pedra somam 100% | OK | soma=1.0 |
| todo pet tem Ouro dentro da faixa da raridade (exibido = aplicado) | OK | [] |
| pesos da roleta somam 100 | OK | 100 |
| roleta paga: giros com produtoId=0 (sem produto publicado) | OK | [(1, 0), (3, 0), (10, 0)] |
| presentes: 6 prêmios com tempo crescente | OK | total=4850 ouro + 19 gemas |
| Éter: gate corrigido == RequiredTier da config | OK | config=3 legado=4 |
| meteoro corrigido: recompensa limitada por tier 1..3 | OK | ouro z1/t5 corrigido=1500 legado=120000 |

**Checagens no cenário legado (antes):** 6 pacotes de moeda EM BREVE (developerProductId=0, ativo=false): OK; pacotes monotônicos (Ouro/R$ não decresce): OK; melhor valor é moedas_6 (Fortuna Celestial): OK; probabilidades do ovo Cosmico somam 100%: OK; probabilidades do ovo Cristalino somam 100%: OK; probabilidades do ovo Pedra somam 100%: OK; todo pet tem Ouro dentro da faixa da raridade (exibido = aplicado): OK; pesos da roleta somam 100: OK; roleta paga: giros com produtoId=0 (sem produto publicado): OK; presentes: 6 prêmios com tempo crescente: OK; Éter: gate corrigido == RequiredTier da config: OK; meteoro corrigido: recompensa limitada por tier 1..3: OK.

## 6. Leituras e recomendações (Tier B/C — não aplicadas nesta rodada)

1. **Curva de Rebirth 2,6^n**: o requisito do 10º Rebirth é 54.295.036 de Ouro e o do 11º sobe para 141.167.095, enquanto o multiplicador sobe +50% por rebirth (custo ×2,6). Sugestão Tier B: reduzir o crescimento para ~2,1–2,2 ou aumentar o ganho de Ouro por rebirth.
2. **Ovos superiores para Ouro**: Ovo Cósmico custa 100× o de Pedra e entrega EV de multiplicador de Ouro x2.038 contra x1.539 (+32.5%; o XP sobe +117.5%). Sugestão: revisar `Ouro` dos pets ou preços.
3. **Roleta paga** é sorvedouro de gemas: EV de 3,00 gemas por giro contra 22–25 gemas por giro pago; válido como dreno, mas o jogador precisa ver isso com clareza na UI.
4. **`VenderAgora` (Mestre da Forja)**: vende com `forja = nil` → `multZona = 1,0`, perdendo até 25% na Zona 3; conveniência vs. perda de bônus precisa ser dita na UI.
5. **Éter/`RequiredTier` e Meteoro/combo**: corrigidos com testes; `BonusSpins` continua campo sem uso (F4).
6. **`MultiplicadorPet`**: config alinhada ao valor aplicado; documentar a faixa de raridade como fonte única de balanceamento de pets.

## 7. Reprodução

```powershell
python tools/simular_economia.py --relatorio docs/auditoria/simulacao-economia-v265.md --json-out "$env:TEMP\simulacao-economia-v265.json"
python tools/simular_economia.py --legado   # baseline (regras pré-correção)
```
