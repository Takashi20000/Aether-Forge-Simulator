---
id: loja-monetizacao
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/MonetizationConfig.luau, src/server/MonetizationServer.luau, src/server/GameServer.luau, src/client/Hud.luau, docs/contracts/RemoteEvents.md]
tags: [sistema, gameplay]
---

# Loja e Monetizacao

Fontes: `src/shared/MonetizationConfig.luau:6-112`, `src/server/MonetizationServer.luau`, `src/client/Hud.luau`. Nao existe `ProcessReceipt`/Developer Products reais (ver [[ADR-002 - Placeholders EM BREVE em Moedas]]).

## 1. Game Passes (11 reais)

| Chave | Nome | Preco (R$) | GamePassId | Beneficio |
|---|---|---:|---:|---|
| `PassoVeloz` | Botas Aladas | 2 | 2109209383 | +30% WalkSpeed e rastro |
| `MochilaDupla` | Mochila Dupla | 5 | 2110738250 | Fragmentos x2 |
| `ImaEtereo` | Ima Etereo | 8 | 2109485284 | Atrai drops em 35 studs e +10% fragmentos |
| `MestreForja` | Mestre da Forja | 10 | 2107602336 | Vender Agora no HUD e +15% ouro |
| `DobroXP` | Dobro XP | 25 | 2107686346 | XP x2 |
| `DobroOuro` | Dobro Ouro | 45 | 2109269324 | Ouro x2 |
| `MaisSlotsPet` | Mais Slots de Pet | 65 | 2108712144 | +2 pets equipados |
| `SorteDivina` | Sorte Divina | 95 | 2109365287 | Chance de raros/lendarios x2 |
| `TriploOvoAuto` | Ovo Triplo e Auto | 180 | 2108999404 | Abrir 3x e Auto-Chocar |
| `PoderTitanico` | Poder Titanico | 300 | 2105448715 | Poder x2 e +15% critico |
| `ImperadorVIP` | Imperador VIP | 500 | 2110536284 | Tag VIP, aura, +50% Ouro/XP, +1 slot e Sala VIP |

- Empilhamento em `MonetizationConfig.Stack` (ex.: `DobroOuro=2`, `MestreForja=1.15`, `ImperadorVIP=1.5`, `PassoVeloz=1.3`, `RaioIma=35`).
- **Bau VIP:** 15 Gemas a cada 10.800 s (3 h), somente para `ImperadorVIP` (`GameConfig`/`GameServer:2652-2682`).
- `MonetizationServer` usa `UserOwnsGamePassAsync` em `pcall`; `Simular` so em Studio; `Comprar` so com `GamePassId > 0` fora de Studio. Handlers `VenderAgora`, `Abrir3x`, `BauVIP` ficam no `GameServer`.

## 2. Loja > Moedas (placeholder honesto)

- A aba exibe pacotes **EM BREVE** (referencia visual: 1k R$25, 5k R$99, 25k R$399, 150k R$1999, 1M R$9999, 5M R$39999) sem compra real.
- Nao ha IDs de Developer Product, nem `ProcessReceipt`; nada de compra simulada em producao.
- Roleta em Robux tambem tem `ProdutoId = 0` e o servidor recusa o modo ([[Roleta da Sorte]]).

## Ligacoes

- [[MOC - Sistemas de Gameplay]] · [[ADR-002 - Placeholders EM BREVE em Moedas]] · [[Painel ADM]]
- Nota legada: [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
