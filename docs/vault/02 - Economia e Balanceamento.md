---
id: economia-e-balanceamento
tipo: referencia
dominio: economia
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/shared/MonetizationConfig.luau]
tags: [aether-forge, economia, balanceamento, sistema]
---

# 02 - Economia e Balanceamento

Todos os numeros abaixo vem de `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/shared/MonetizationConfig.luau` e `src/shared/config/{RoletaConfig,BoostConfig,DiarioConfig,QuestConfig}.luau` (v263). Nada aqui e inventado; se o codigo mudar, atualize esta nota.

## 1. Formulas e tetos

- Teto global anti-inf/NaN: `LimiteGlobal = 1.000.000` (`Economy.SanitizeNumber`).
- XP para subir de nivel: `floor(100 * nivel^1.5)`.
- Ouro base por nivel: `1 + (nivel - 1) * 0.05` (+5%/nivel).
- Velocidade: `clamp((16 + nivelVelocidade * 2) * (1 + bonus), 0, 44)`.
- Custo de upgrade: `floor(Preco * Crescimento^nivelAtual)` (`math.huge` no teto).
- Rebirth: requisitos `Nivel = 10 + n*5`, `Ouro = floor(10000 * 2.6^n)`; recompensa do proximo `Mult = 1 + (n+1)*0.50`, `Gemas = 10 + n*5`; maximo 30 rebirths.
- Multiplicadores finais: `ouro = baseNivel * (1 + rb*0.50) * (1 + Σ(MultPet*MultEstagio - 1))`; `xp = 1 * (1 + rb*0.50) * (1 + Σ(XPpet*MultEstagio - 1))`.
- Patentes: nivel 1 Aprendiz, 3 Minerador, 6 Forjador, 10 Mestre Etereo.
- Slots de pet: base 3; teto normal 6; com passe ate 8. Inventario: base 25 (+5/upgrade), teto 100 (200 com passe).

## 2. Zonas e cristais

| Zona | Nome | Desbloqueio | Centro | Mult. ouro | Cristais | Base HP / Fragmentos |
|---:|---|---|---|---:|---:|---|
| 1 | Clareira Inicial | nivel 1, 0 ouro, 0 rebirth | (0, 0, 0) | 1× | 18 | 90 / 5 |
| 2 | Vale Esmeralda | nivel 5, 2.500 ouro | (0, 0, 300) | 4× | 16 | 300 / 45 |
| 3 | Nucleo Abissal | nivel 15, 50.000 ouro, 1 rebirth | (0, 0, 600) | 15× | 18 | 1.400 / 380 |

- Raio das ilhas: 190 studs. Portais: `Portal do Vale` em (0,7,150) e `Portal Abissal` em (0,7,450).
- Raridade dos cristais: multiplicador Comum 1,0 / Raro 1,8 / Epico 3,0 / Lendario 4,5; escala sorteada 0,75–1,45 (minimo 0,25).
- `HP = floor(BaseHP_zona * MultRaridade * escala)`; `Fragmentos = floor(BaseShards_zona * MultRaridade * escala^1.25)`.
- Tier minimo do extrator: Z1 1/2/2/3; Z2 2/3/3/4; Z3 4/4/5/5 (Comum/Raro/Epico/Lendario).
- Respawn de cristal: 12 s. Critico: 20% de chance, x3 de dano, ponto fraco pulsa a cada 1,2 s (tolerancia 0,22 s). Combo: max 10, janela 3 s, -5% de cooldown por combo ate -15%.
- Extrator Etéreo: raio 15, cooldown 0,50 s, +0,5 fragmentos, +15% critico, bonus por tier +15%; bonus de zona so na Zona 2.

## 3. Extratores (Gear)

| Tier | Nome | Dano | Cooldown | Desbloqueio | Custo |
|---:|---|---:|---:|---|---:|
| 1 | Extrator Enferrujado | 8 | 0,90 s | nivel 1 | 0 |
| 2 | Broca de Quartzo | 18 | 0,80 s | nivel 3 | 400 |
| 3 | Lanca de Plasma | 42 | 0,70 s | nivel 5 | 3.000 |
| 4 | Manopla Estelar | 100 | 0,62 s | nivel 10 | 12.000 |
| 5 | Nucleo Singularidade (hotbar `Nucleo Max`) | 240 | 0,55 s | nivel 15 | 50.000 |

## 4. Upgrades

| Upgrade | Preco base | Crescimento | Nivel max |
|---|---:|---:|---:|
| Mochila (legado de capacidade) | 200 | 1,85 | 20 |
| Espaco do Inventario (+5 pets) | 300 | 2,30 | 15 |
| Velocidade (+2 WalkSpeed) | 150 | 2,45 | 10 |
| +1 Slot de Pet | 1.500 | 10 | 3 |

## 5. Rebirth, VIP e Runas

- Rebirth: nivel 10 + 10.000 ouro no primeiro; +50% de ouro/XP por rebirth; +5 gemas e +5 niveis de requisito por ciclo; max 30.
- Bau VIP: 15 gemas a cada 10.800 s (3 h).
- Runas (compra unica, MaxLevel 1): Runa da Sorte 10 gemas (dobra pesos de raridades nao-Comum no sorteio de pets); Runa de Velocidade 8 gemas (+25% velocidade). Runa Magnetica removida.
- Boost de velocidade tem teto absoluto de 44 WalkSpeed.

## 6. Ovos e precos (detalhe de pets em [[docs/vault/05 - Pets e Mundo|05 - Pets e Mundo]])

| Ovo | Preco | Pets (Comum / Raro / Epico / Lendario) |
|---|---:|---|
| Ovo de Pedra | 100 | Golem de Rocha 65% · Cristalito 25% · Guardiao de Magma 8% · Tita Ancestral 2% |
| Ovo Cristalino | 1.000 | Sprite Azul 60% · Prisma Vivo 28% · Fenix de Quartzo 10% · Dragao Prismatico 2% |
| Ovo Cosmico | 10.000 | Orbe Astral 55% · Cometa 30% · Nebulosa 12% · Entidade Celestial 3% |

- Pet exclusivo de evento/fusao: `Fragmento Estelar` (Lendario, 30 Ouro, 5 XP).
- Fusao: 3 pets iguais → proximo estagio (`Normal` → `Dourado` x1,65 → `Etereo` x2,5 do multiplicador base da raridade).

## 7. Pocoes de boost (`BoostConfig`)

| Item | Efeito | Duracao | Gemas |
|---|---|---:|---:|
| `dano_15` / `dano_30` | +50% / +100% dano | 900 s / 1.800 s | 7 / 20 |
| `ouro_15` / `ouro_30` | +50% / +100% ouro | 900 s / 1.800 s | 5 / 14 |
| `vel_15` / `vel_30` | +25% / +50% velocidade | 900 s / 1.800 s | 4 / 10 |
| `sorte_15` / `sorte_30` | +50% / +100% sorte | 900 s / 1.800 s | 8 / 22 |
| `xp_15` / `xp_30` | +50% / +100% XP | 900 s / 1.800 s | 6 / 16 |

## 8. Roleta da Sorte (`RoletaConfig`)

| Fatia | Peso | Detalhe |
|---|---:|---|
| Ouro (`ouro_medio`) | 24 | 750 de ouro base, escala com a zona |
| +15 Gemas | 20 | credito imediato |
| Ouro Grande (`ouro_grande`) | 12 | 1.800 de ouro base, escala com a zona |
| Pocao de Ouro (`ouro_15`) | 12 | x1,5 por 15 min |
| Pocao de Dano (`dano_15`) | 10 | x1,5 por 15 min |
| Pocao de XP (`xp_15`) | 10 | x1,5 por 15 min |
| Pocao de Sorte (`sorte_15`) | 8 | x1,5 por 15 min |
| Dragao Prismatico (`pet_lendario`) | 4 | pet Lendario exclusivo |

- Pesos somam 100. Precos: 1 giro = 25 gemas ou R$ 19; 3 giros = 70 gemas ou R$ 49; 10 giros = 220 gemas ou R$ 149. `ProdutoId = 0` (Developer Products ainda pendentes).
- Giro gratis a cada 10.800 s (3 h); bonus de giro maximo 30.

## 9. Diario, Missoes e Diarias

- **Diario (`DiarioConfig`):** 12 pets descobertos (3 ovos x 4). Marcos: 1 pet → 500 ouro; 3 → 10 gemas; 6 → pocao `dano_15`; 9 → 25 gemas; 12 (todos) → pocao `sorte_15`.
- **Missoes lineares (`QuestConfig`, 5 gemas por missao, 3 capitulos × 5):**
  - Cap. 1 `Despertar no Nucleo Abissal` (Zona 1): 2.500 ouro, nivel 5, liberar Zona 2, abrir 1 Ovo de Pedra, 1 fusao.
  - Cap. 2 `Segredos do Cristal` (Zona 2): 50.000 ouro, nivel 15, liberar Zona 3, abrir 10 Ovos Cristalinos, 1 rebirth.
  - Cap. 3 `Ascensao ao Ovo Cosmico` (Zona 3): 250.000 ouro, nivel 30, 50 cristais na Zona 3, abrir 100 Ovos Cósmicos, 3 rebirths.
- **Diarias (pool de 8; 4 sorteadas por dia):** extrair 25 cristais (3 gemas + 250 ouro); vender 1.000 (3 + 400 ouro); abrir 5 ovos (3 gemas); 2 fusoes (4 gemas); 5.000 ouro (3 gemas); 3 cristais raros (4 gemas); usar 1 pocao (2 gemas + pocao `vel_15`); resgatar 1 presente (3 gemas + 200 ouro).
- **Missoes legadas (`GameConfig.Missoes`):** extrair 30 (400 ouro + 1 gema); vender 1.000 (600 + 2); chocar 2 ovos (300 + 1).
- **Presentes (`GameConfig.Presentes`):** 60 s → 100 ouro; 180 s → 250 + 1 gema; 360 s → 500 + 2; 600 s → 800 + 3; 900 s → 1.200 + 5; 1.200 s → 2.000 + 8.
- **Codigos:** `FORJA2026` → 500 ouro; `GEMAS5` → 5 gemas; `LANCAMENTO` → 1.000 ouro + 3 gemas.

## 10. Game Passes (`MonetizationConfig`, 11 passes)

| Chave | Nome | Preco (R$) | GamePassId | Beneficio |
|---|---|---:|---:|---|
| `PassoVeloz` | Botas Aladas | 2 | 2109209383 | +30% WalkSpeed e rastro |
| `MochilaDupla` | Mochila Dupla | 5 | 2110738250 | Fragmentos x2 |
| `ImaEtereo` | Ima Etereo | 8 | 2109485284 | Atrai drops em 35 studs e +10% Fragmentos |
| `MestreForja` | Mestre da Forja | 10 | 2107602336 | Vender Agora no HUD e +15% Ouro |
| `DobroXP` | Dobro XP | 25 | 2107686346 | XP x2 |
| `DobroOuro` | Dobro Ouro | 45 | 2109269324 | Ouro x2 |
| `MaisSlotsPet` | Mais Slots de Pet | 65 | 2108712144 | +2 pets equipados |
| `SorteDivina` | Sorte Divina | 95 | 2109365287 | Chance de raros/lendarios x2 |
| `TriploOvoAuto` | Ovo Triplo e Auto | 180 | 2108999404 | Abrir 3x e Auto-Chocar |
| `PoderTitanico` | Poder Titanico | 300 | 2105448715 | Poder de extracao x2 e +15% critico |
| `ImperadorVIP` | Imperador VIP | 500 | 2110536284 | Tag VIP, aura, +50% Ouro/XP, +1 slot e Sala VIP |

- `MonetizationConfig.Stack` guarda os fatores oficiais (ex.: `DobroOuro=2`, `MestreForja=1.15`, `ImperadorVIP=1.5`, `PoderTitanicoPoder=2`, `PoderTitanicoCritico=0.15`, `PassoVeloz=1.3`, `RaioIma=35`, `VipBaumGemas=15`, `VipBaumCooldown=600`).
- **Pendencia:** `Loja > Moedas` ainda sem Developer Products reais (placeholders `EM BREVE` na v263).

Fontes para auditoria: [[docs/qa/2026-12-03-economia-final|Relatorio de economia final]], [[docs/balance/BALANCE|BALANCE]] e [[docs/qa/2026-12-21-lote-4-admin-polimento-final|Lote 4]].
