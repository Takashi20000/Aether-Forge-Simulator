---
id: loja-monetizacao
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/MonetizationConfig.luau, src/server/MonetizationServer.luau, src/server/GameServer.luau, src/client/Hud.luau, docs/contracts/RemoteEvents.md]
tags: [sistema, gameplay]
aliases: ["Loja e Monetização"]
---

# Loja e Monetização

Fontes: `src/shared/MonetizationConfig.luau:6-175`, `src/server/MonetizationServer.luau`, `src/client/Hud.luau`. Não existe `ProcessReceipt`/Developer Products reais (ver [[ADR-002 - Placeholders EM BREVE em Moedas]]).

## 1. Game Passes (11 reais)

| Chave | Nome | Preço (R$) | GamePassId | Benefício |
|---|---|---:|---:|---|
| `PassoVeloz` | Botas Aladas | 2 | 2109209383 | +30% WalkSpeed e rastro |
| `MochilaDupla` | Mochila Dupla | 5 | 2110738250 | Fragmentos x2 |
| `ImaEtereo` | Ima Etéreo | 8 | 2109485284 | Atrai drops em 35 studs e +10% fragmentos |
| `MestreForja` | Mestre da Forja | 10 | 2107602336 | Vender Agora no HUD e +15% ouro |
| `DobroXP` | Dobro XP | 25 | 2107686346 | XP x2 |
| `DobroOuro` | Dobro Ouro | 45 | 2109269324 | Ouro x2 |
| `MaisSlotsPet` | Mais Slots de Pet | 65 | 2108712144 | +2 pets equipados |
| `SorteDivina` | Sorte Divina | 95 | 2109365287 | Chance de raros/lendários x2 |
| `TriploOvoAuto` | Ovo Triplo e Auto | 180 | 2108999404 | Abrir 3x e Auto-Chocar |
| `PoderTitanico` | Poder Titânico | 300 | 2105448715 | Poder x2 e +15% crítico |
| `ImperadorVIP` | Imperador VIP | 500 | 2110536284 | Tag VIP, aura, +50% Ouro/XP, +1 slot e Sala VIP |

- Empilhamento em `MonetizationConfig.Stack` (ex.: `DobroOuro=2`, `MestreForja=1.15`, `ImperadorVIP=1.5`, `PassoVeloz=1.3`, `RaioIma=35`).
- **Baú VIP:** 15 Gemas a cada 10.800 s (3 h), somente para `ImperadorVIP` (`GameConfig`/`GameServer:2652-2682`).
- `MonetizationServer` usa `UserOwnsGamePassAsync` em `pcall`; `Simular` só em Studio; `Comprar` só com `GamePassId > 0` fora de Studio. Handlers `VenderAgora`, `Abrir3x`, `BauVIP` ficam no `GameServer`.

## 2. Loja > Moedas (tabela central + placeholder honesto)

Os 6 pacotes ficam centralizados em `src/shared/MonetizationConfig.luau` (`Config.PacotesMoeda`) e a aba `Loja > Moedas` do `src/client/Hud.luau` lê essa tabela. Enquanto `developerProductId == 0` ou `ativo == false`, o cartão mostra **EM BREVE** e o botão não dispara compra ([[ADR-002 - Placeholders EM BREVE em Moedas]]).

| Chave | Nome | Ouro | Preço referência (R$) | Produto no Creator Hub | `developerProductId` | `ativo` |
|---|---|---:|---:|---|---:|---|
| `Ouro_1k` | 1.000 Ouro | 1.000 | R$ 25 | Ouro 1K — 25 Robux | 0 | false |
| `Ouro_5k` | 5.000 Ouro | 5.000 | R$ 99 | Ouro 5K — 99 Robux | 0 | false |
| `Ouro_25k` | 25.000 Ouro | 25.000 | R$ 399 | Ouro 25K — 399 Robux | 0 | false |
| `Ouro_150k` | 150.000 Ouro | 150.000 | R$ 1.999 | Ouro 150K — 1.999 Robux | 0 | false |
| `Ouro_1m` | 1M Ouro | 1.000.000 | R$ 9.999 | Ouro 1M — 9.999 Robux | 0 | false |
| `Ouro_5m` | 5M Ouro | 5.000.000 | R$ 39.999 | Ouro 5M — 39.999 Robux | 0 | false |

### Lista exata para criar no Creator Hub (quando aprovado)

Criar em `Creator Dashboard > Monetization > Developer Products` um produto por linha (nome e preço em Robux conforme a tabela), copiar o ID real de cada um e preencher `developerProductId` + `ativo = true` em `MonetizationConfig.PacotesMoeda`:

1. `Ouro_1k` — **1.000 Ouro** — 25 Robux — `developerProductId = 0` (a preencher)
2. `Ouro_5k` — **5.000 Ouro** — 99 Robux — `developerProductId = 0` (a preencher)
3. `Ouro_25k` — **25.000 Ouro** — 399 Robux — `developerProductId = 0` (a preencher)
4. `Ouro_150k` — **150.000 Ouro** — 1.999 Robux — `developerProductId = 0` (a preencher)
5. `Ouro_1m` — **1M Ouro** — 9.999 Robux — `developerProductId = 0` (a preencher)
6. `Ouro_5m` — **5M Ouro** — 39.999 Robux — `developerProductId = 0` (a preencher)

- **Regras:** não há IDs de Developer Product reais, nem `ProcessReceipt`; nada de compra simulada em produção. A entrega idempotente só entra junto com os IDs reais e aprovação explícita, seguida de `tools/ci/verify.ps1` e publish controlado.
- Roleta em Robux também tem `ProdutoId = 0` e o servidor recusa o modo ([[Roleta da Sorte]]).

## Ligações

- [[MOC - Sistemas de Gameplay]] · [[ADR-002 - Placeholders EM BREVE em Moedas]] · [[Painel ADM]]
- Nota legada: [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
