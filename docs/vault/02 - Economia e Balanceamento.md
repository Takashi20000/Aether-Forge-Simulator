---
id: economia-e-balanceamento
tipo: referencia
dominio: economia
status: historico
versao_ref: v263
atualizado_em: 2026-12-26
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/shared/MonetizationConfig.luau]
tags: [aether-forge, economia, balanceamento, sistema, historico]
---

# 02 - Economia e Balanceamento

> [!aether-rule] Nota legada preservada (status: histórico)
> Este arquivo foi substituído pela [[000 - Home Aether Forge|Home Aether Forge v2.1]] e pelos MOCs. Mantido como histórico; não é rota principal.

Todos os números abaixo vem de `src/shared/GameConfig.luau`, `src/shared/Economy.luau`, `src/shared/MonetizationConfig.luau` e `src/shared/config/{RoletaConfig,BoostConfig,DiarioConfig,QuestConfig}.luau` (v263). Nada aqui é inventado; se o código mudar, atualize esta nota.

## 1. Fórmulas e tetos

- Teto global anti-inf/NaN: `LimiteGlobal = 1.000.000` (`Economy.SanitizeNumber`).
- XP para subir de nível: `floor(100 * nivel^1.5)`.
- Ouro base por nível: `1 + (nivel - 1) * 0.05` (+5%/nível).
- Velocidade: `clamp((16 + nivelVelocidade * 2) * (1 + bonus), 0, 44)`.
- Custo de upgrade: `floor(Preco * Crescimento^nivelAtual)` (`math.huge` no teto).
- Rebirth (Híbrido v265): requisitos `Nivel = 10 + n*5`, `Ouro = floor(10000 * 3,0^n)` até `n=10` e `floor(10000 * 3,0^10 * 1,8^(n-10))` depois (teto `9e15`); recompensa do próximo `Mult = 1 + (n+1)*0.50`, `Gemas = 10 + n*5`; máximo 30 rebirths.
- Multiplicadores finais: `ouro = baseNivel * (1 + rb*0.50) * (1 + Σ(MultPet*MultEstagio - 1))`; `xp = 1 * (1 + rb*0.50) * (1 + Σ(XPpet*MultEstagio - 1))`.
- Patentes: nível 1 Aprendiz, 3 Minerador, 6 Forjador, 10 Mestre Etéreo.
- Slots de pet: base 3; teto normal 6; com passe até 8. Inventário: base 25 (+5/upgrade), teto 100 (200 com passe).

## 2. Zonas e cristais

| Zona | Nome | Desbloqueio | Centro | Mult. ouro | Cristais | Base HP / Fragmentos |
|---:|---|---|---|---:|---:|---|
| 1 | Clareira Inicial | nível 1, 0 ouro, 0 rebirth | (0, 0, 0) | 1× | 18 | 90 / 5 |
| 2 | Vale Esmeralda | nível 5, 2.500 ouro | (0, 0, 300) | 4× | 16 | 300 / 45 |
| 3 | Núcleo Abissal | nível 15, 50.000 ouro, 1 rebirth | (0, 0, 600) | 15× | 18 | 1.400 / 380 |

- Raio das ilhas: 190 studs. Portais: `Portal do Vale` em (0,7,150) e `Portal Abissal` em (0,7,450).
- Raridade dos cristais: multiplicador Comum 1,0 / Raro 1,8 / Épico 3,0 / Lendário 4,5; escala sorteada 0,75–1,45 (mínimo 0,25).
- `HP = floor(BaseHP_zona * MultRaridade * escala)`; `Fragmentos = floor(BaseShards_zona * MultRaridade * escala^1.25)`.
- Tier mínimo do extrator: Z1 1/2/2/3; Z2 2/3/3/4; Z3 4/4/5/5 (Comum/Raro/Epico/Lendario).
- Respawn de cristal: 12 s. Crítico: 20% de chance, x3 de dano, ponto fraco pulsa a cada 1,2 s (tolerância 0,22 s). Combo: max 10, janela 3 s, -5% de cooldown por combo até -15%.
- Extrator Etéreo: raio 15, cooldown 0,50 s, +0,5 fragmentos, +15% crítico, bônus por tier +15%; bônus de zona só na Zona 2.

## 3. Extratores (Gear)

| Tier | Nome | Dano | Cooldown | Desbloqueio | Custo |
|---:|---|---:|---:|---|---:|
| 1 | Extrator Enferrujado | 8 | 0,90 s | nível 1 | 0 |
| 2 | Broca de Quartzo | 18 | 0,80 s | nível 3 | 400 |
| 3 | Lança de Plasma | 42 | 0,70 s | nível 5 | 3.000 |
| 4 | Manopla Estelar | 100 | 0,62 s | nível 10 | 12.000 |
| 5 | Núcleo Singularidade (hotbar `Nucleo Max`) | 240 | 0,55 s | nível 15 | 50.000 |

## 4. Upgrades

| Upgrade | Preço base | Crescimento | Nível max |
|---|---:|---:|---:|
| Mochila (legado de capacidade) | 200 | 1,85 | 20 |
| Espaço do Inventário (+5 pets) | 300 | 2,30 | 15 |
| Velocidade (+2 WalkSpeed) | 150 | 2,45 | 10 |
| +1 Slot de Pet | 1.500 | 10 | 3 |

## 5. Rebirth, VIP e Runas

- Rebirth: nível 10 + 10.000 ouro no primeiro; +50% de ouro/XP por rebirth; +5 gemas e +5 níveis de requisito por ciclo; max 30.
- Bau VIP: 15 gemas a cada 10.800 s (3 h).
- Runas (compra única, MaxLevel 1): Runa da Sorte 10 gemas (dobra pesos de raridades não-Comum no sorteio de pets); Runa de Velocidade 8 gemas (+25% velocidade). Runa Magnética removida.
- Boost de velocidade tem teto absoluto de 44 WalkSpeed.

## 6. Ovos e preços (detalhe de pets em [[docs/vault/05 - Pets e Mundo|05 - Pets e Mundo]])

| Ovo | Preço | Pets (Comum / Raro / Épico / Lendário) |
|---|---:|---|
| Ovo de Pedra | 100 | Golem de Rocha 65% · Cristalito 25% · Guardião de Magma 8% · Tita Ancestral 2% |
| Ovo Cristalino | 1.000 | Sprite Azul 60% · Prisma Vivo 28% · Fênix de Quartzo 10% · Dragão Prismatico 2% |
| Ovo Cósmico | 10.000 | Orbe Astral 55% · Cometa 30% · Nebulosa 12% · Entidade Celestial 3% |

- Pet exclusivo de evento/fusao: `Fragmento Estelar` (Lendário, 30 Ouro, 5 XP).
- Fusão: 3 pets iguais → próximo estágio (`Normal` → `Dourado` x1,65 → `Etereo` x2,5 do multiplicador base da raridade).

## 7. Poções de boost (`BoostConfig`)

| Item | Efeito | Duração | Gemas |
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
| +15 Gemas | 20 | crédito imediato |
| Ouro Grande (`ouro_grande`) | 12 | 1.800 de ouro base, escala com a zona |
| Poção de Ouro (`ouro_15`) | 12 | x1,5 por 15 min |
| Poção de Dano (`dano_15`) | 10 | x1,5 por 15 min |
| Poção de XP (`xp_15`) | 10 | x1,5 por 15 min |
| Poção de Sorte (`sorte_15`) | 8 | x1,5 por 15 min |
| Dragão Prismatico (`pet_lendario`) | 4 | pet Lendário exclusivo |

- Pesos somam 100. Preços: 1 giro = 25 gemas ou R$ 19; 3 giros = 70 gemas ou R$ 49; 10 giros = 220 gemas ou R$ 149. `ProdutoId = 0` (Developer Products ainda pendentes).
- Giro grátis a cada 10.800 s (3 h); bônus de giro máximo 30.

## 9. Diário, Missões e Diárias

- **Diário (`DiarioConfig`):** 12 pets descobertos (3 ovos x 4). Marcos: 1 pet → 500 ouro; 3 → 10 gemas; 6 → poção `dano_15`; 9 → 25 gemas; 12 (todos) → poção `sorte_15`.
- **Missões lineares (`QuestConfig`, 5 gemas por missão, 3 capítulos × 5):**
  - Cap. 1 `Despertar no Nucleo Abissal` (Zona 1): 2.500 ouro, nível 5, liberar Zona 2, abrir 1 Ovo de Pedra, 1 fusão.
  - Cap. 2 `Segredos do Cristal` (Zona 2): 50.000 ouro, nível 15, liberar Zona 3, abrir 10 Ovos Cristalinos, 1 rebirth.
  - Cap. 3 `Ascensao ao Ovo Cosmico` (Zona 3): 250.000 ouro, nível 30, 50 cristais na Zona 3, abrir 100 Ovos Cósmicos, 3 rebirths.
- **Diárias (pool de 8; 4 sorteadas por dia):** extrair 25 cristais (3 gemas + 250 ouro); vender 1.000 (3 + 400 ouro); abrir 5 ovos (3 gemas); 2 fusões (4 gemas); 5.000 ouro (3 gemas); 3 cristais raros (4 gemas); usar 1 poção (2 gemas + poção `vel_15`); resgatar 1 presente (3 gemas + 200 ouro).
- **Missões legadas (`GameConfig.Missoes`):** extrair 30 (400 ouro + 1 gema); vender 1.000 (600 + 2); chocar 2 ovos (300 + 1).
- **Presentes (`GameConfig.Presentes`):** 60 s → 100 ouro; 180 s → 250 + 1 gema; 360 s → 500 + 2; 600 s → 800 + 3; 900 s → 1.200 + 5; 1.200 s → 2.000 + 8.
- **Códigos:** `FORJA2026` → 500 ouro; `GEMAS5` → 5 gemas; `LANCAMENTO` → 1.000 ouro + 3 gemas.

## 10. Game Passes (`MonetizationConfig`, 11 passes)

| Chave | Nome | Preço (R$) | GamePassId | Benefício |
|---|---|---:|---:|---|
| `PassoVeloz` | Botas Aladas | 2 | 2109209383 | +30% WalkSpeed e rastro |
| `MochilaDupla` | Mochila Dupla | 5 | 2110738250 | Fragmentos x2 |
| `ImaEtereo` | Ima Etéreo | 8 | 2109485284 | Atrai drops em 35 studs e +10% Fragmentos |
| `MestreForja` | Mestre da Forja | 10 | 2107602336 | Vender Agora no HUD e +15% Ouro |
| `DobroXP` | Dobro XP | 25 | 2107686346 | XP x2 |
| `DobroOuro` | Dobro Ouro | 45 | 2109269324 | Ouro x2 |
| `MaisSlotsPet` | Mais Slots de Pet | 65 | 2108712144 | +2 pets equipados |
| `SorteDivina` | Sorte Divina | 95 | 2109365287 | Chance de raros/lendarios x2 |
| `TriploOvoAuto` | Ovo Triplo e Auto | 180 | 2108999404 | Abrir 3x e Auto-Chocar |
| `PoderTitanico` | Poder Titânico | 300 | 2105448715 | Poder de extração x2 e +15% crítico |
| `ImperadorVIP` | Imperador VIP | 500 | 2110536284 | Tag VIP, aura, +50% Ouro/XP, +1 slot e Sala VIP |

- `MonetizationConfig.Stack` guarda os fatores oficiais (ex.: `DobroOuro=2`, `MestreForja=1.15`, `ImperadorVIP=1.5`, `PoderTitanicoPoder=2`, `PoderTitanicoCritico=0.15`, `PassoVeloz=1.3`, `RaioIma=35`, `VipBaumGemas=15`, `VipBaumCooldown=600`).
- **Pendencia:** `Loja > Moedas` ainda sem Developer Products reais (placeholders `EM BREVE` na v263).

Fontes para auditoria: [[docs/qa/2026-12-03-economia-final|Relatório de economia final]], [[docs/balance/BALANCE|BALANCE]] e [[docs/qa/2026-12-21-lote-4-admin-polimento-final|Lote 4]].
