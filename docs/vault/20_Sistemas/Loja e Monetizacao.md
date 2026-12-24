---
id: loja-monetizacao
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-24
arquivos_fonte: [src/shared/MonetizationConfig.luau, src/server/MonetizationServer.luau, src/server/GameServer.luau, src/server/DataManager.luau, src/server/core/ProcessReceiptService.luau, src/client/Hud.luau, docs/contracts/RemoteEvents.md]
tags: [sistema, gameplay]
aliases: ["Loja e Monetização"]
---

# Loja e Monetização

Fontes: `src/shared/MonetizationConfig.luau`, `src/server/MonetizationServer.luau`, `src/client/Hud.luau`, `src/shared/GameConfig.luau`, `src/shared/Economy.luau`. Não há Developer Products reais com IDs ativos (os 6 pacotes seguem **EM BREVE**), mas o callback `ProcessReceipt` idempotente já está implementado no servidor e permanece inerte enquanto `developerProductId == 0`/`ativo == false` (ver [[ADR-002 - Placeholders EM BREVE em Moedas]]).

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

- **Fórmula real de Rebirth:** `multiplicador = 1 + Rebirths × 0,50` (`GameConfig.Rebirth.BonusPorRebirth = 0.50`, mesma conta de `Economy.Multiplicadores`: `reb = 1 + rb * Config.Rebirth.BonusPorRebirth`). O helper `Config.calcularOuroPacote(pacote, rebirths)` sanitiza `rebirths` (`math.max(0, math.floor(rebirths))`), multiplica **apenas** `pacote.baseOuro` por esse fator e retorna `math.floor(...)`, sem empilhar Game Passes (`DobroOuro`/`ImperadorVIP`/`Mestre da Forja`) nem poções.
- **`robuxRef` é preço base em Robux (não BRL/reais)** para cadastro no Creator Hub. Em compras ativas, o preço exibido deve vir de `MarketplaceService:GetProductInfoAsync`/`GetDeveloperProductsAsync` (compatível com Managed Pricing / Regional Pricing), nunca fixo de `robuxRef`.
- A UI dos cards usa `Config.calcularOuroPacote(pacote, rebirthsAtuais)` (atualizado em `Hud.atualizar`), exibe nome, selo de destaque (`POPULAR`/`MELHOR VALOR`), ouro abreviado (`750K` / `1,5M`) e `EM BREVE`; `robuxRef` só aparece como referência enquanto inativo.
- **Layout dos cards (23/12/2026):** grade `CellSize (0.333,-8,0,166)`, `CellPadding` 10/8 e padding da página 6 px; card 166 px de altura com medalhão 46 px, textos em `y=8/28/57/80/110` e botão `EM BREVE` 28 px em `y=132`; os 6 cards ficam inteiros na viewport dock 1096×394 (janela 1280×720), sem cortar a 2ª linha.
- **Layout dos cards de Game Passes (24/12/2026):** grade `CellSize (0.333,-8,0,164)`, `CellPadding` 10/8, padding 6; badge 44×44/ícone 34×34, nome em `x=60,y=6`, selo `MELHOR VALOR` 124×17 em `y=25`, descrição 12 px em `x=10,y=54` (34 px de altura), status 13 px em `x=10,y=91`, botão `Comprar`/`POSSUI` 140×32 em `y=117`; os 6 passes (2 linhas) ficam inteiros acima de `Ver todos os passes` em 1280×720 (Play 800×600: cards 193,29×111,52). Com a pílula de recursos oculta por `atualizarBackpackModal()` enquanto a Loja está aberta, os prints `loja_gamepasses_pillfix.png` e `loja_moedas_pillfix.png` não têm mais a `BarraTopo` meio coberta atrás do topo do modal.

| `id` | Nome | `baseOuro` (Rebirth 0) | Ouro em Rebirth 0 / 2 / 5 | `robuxRef` (Robux) | Ouro/Robux (R0) | `destaque` | `developerProductId` | `ativo` |
|---|---|---:|---|---:|---:|---|---:|---|
| `moedas_1` | Punhado de Ouro | 5.000 | 5.000 / 10.000 / 17.500 | 29 | 172,4 | `nil` | 0 | false |
| `moedas_2` | Bolsa de Ouro | 15.000 | 15.000 / 30.000 / 52.500 | 79 | 189,9 | `nil` | 0 | false |
| `moedas_3` | Baú de Ouro | 45.000 | 45.000 / 90.000 / 157.500 | 199 | 226,1 | `POPULAR` | 0 | false |
| `moedas_4` | Cofre da Forja | 120.000 | 120.000 / 240.000 / 420.000 | 449 | 267,3 | `nil` | 0 | false |
| `moedas_5` | Tesouro de Éter | 280.000 | 280.000 / 560.000 / 980.000 | 899 | 311,5 | `nil` | 0 | false |
| `moedas_6` | Fortuna Celestial | 750.000 | 750.000 / 1.500.000 / 2.625.000 | 1.999 | 375,2 | `MELHOR VALOR` | 0 | false |

### Checklist do Creator Hub (quando aprovado)

1. Abrir `Creator Dashboard > Monetization > Developer Products` e criar os 6 Developer Products com os nomes e preços base em Robux da tabela (29, 79, 199, 449, 899 e 1.999 Robux).
2. Subir um ícone por produto com até `512×512 px`.
3. Manter o **Managed Pricing** ativo (o preço real por jogador vem do MarketplaceService; não fixar `robuxRef` em compras ativas).
4. Copiar os IDs reais para `Config.PacotesMoeda` (`developerProductId`) e manter `ativo = false` até o publish aprovado; só então marcar `ativo = true` no publish aprovado.
5. **Já preparado (24/12/2026):** `ProcessReceiptService.luau` puro valida pacote ativo (`developerProductId > 0` e `ativo == true`), deduplica `PurchaseId` em janela de 64, calcula `Config.calcularOuroPacote(pacote, Rebirths)` e só credita após `DataManager.persistirCompra` atômico via `UpdateAsync` (`"OK"`/`"DUPLICADA"`/`"FALHA"`); `GameServer` registra `MarketplaceService.ProcessReceipt` em `pcall` (único ponto de atribuição). Em `"OK"`, `DataManager.persistirCompra` sincroniza `perfil.Ouro` + `ComprasProcessadas` com o salvo (histórico montado no lock a partir da cópia atual), e `ProcessReceiptService` aplica o delta sobre o perfil atual sem duplicar crédito; `"DUPLICADA"` só registra o ID; lock ocupado devolve `"FALHA"` → `NotProcessedYet`. Com IDs 0/`ativo == false`, tudo retorna `NotProcessedYet` sem persistir; `tests/processreceipt.spec.luau` cobre 12 cenários (inclui concorrência, sincronização e contenção real de lock no harness Lune; suíte total 22/22). Falta criar os produtos, preencher IDs reais, marcar `ativo = true` no publish aprovado e validar compra real em Studio com API Services.

- **Regras:** não há IDs de Developer Product reais nem compra ativada; nada de compra simulada em produção. A ativação (`developerProductId` reais + `ativo = true`) só entra no publish aprovado, seguida de `tools/ci/verify.ps1` e validação de compra em Studio.
- Roleta em Robux também tem `ProdutoId = 0` e o servidor recusa o modo ([[Roleta da Sorte]]).

## Ligações

- [[MOC - Sistemas de Gameplay]] · [[ADR-002 - Placeholders EM BREVE em Moedas]] · [[Painel ADM]]
- Nota legada: [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]]
