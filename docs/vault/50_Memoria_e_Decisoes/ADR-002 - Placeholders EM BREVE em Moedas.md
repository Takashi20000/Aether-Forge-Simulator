---
id: adr-002-placeholders-moedas
tipo: adr
dominio: monetizacao
status: aceito
versao_ref: v263
atualizado_em: 2026-12-24
arquivos_fonte: [src/client/Hud.luau, src/shared/MonetizationConfig.luau, src/server/core/ProcessReceiptService.luau, docs/qa/2026-12-21-lote-4-admin-polimento-final.md]
tags: [decisao, sistema]
---

# ADR-002 - Placeholders EM BREVE em Moedas

- **Status:** Aceito (residual assumido no Lote 4 / v263)
- **Contexto:** a aba `Loja > Moedas` não possui Developer Products reais no Creator Dashboard; inventar IDs ou simular compra com Robux quebraria a confiabilidade da loja.

## Decisão

- Manter os cards de pacotes de moedas como placeholders visuais **`EM BREVE`** (tabela recalibrada em [[Loja e Monetizacao]]: 6 pacotes com preço base em Robux e escala por Rebirth), sem botão de compra funcional e sem `ProdutoId` fictício.
- Não implementar `ProcessReceipt`/Developer Products até que os produtos existam de verdade no dashboard.
- Pelo mesmo motivo, os pacotes em Robux da Roleta permanecem com `ProdutoId = 0` e o servidor **recusa** o modo Robux ([[Roleta da Sorte]]).

## Consequências

- A auditoria HUD mantém **1 residual** (17/18 altos fechados): `Loja > Moedas` aguardando Developer Products reais ([[Status Auditoria HUD (8 Criticos e 18 Altos)]]).
- Para fechar no futuro: criar produtos no dashboard, configurar IDs reais, implementar `ProcessReceipt` idempotente, testar compras em Studio (API Services) e só publicar com aprovação.
- Nunca inventar `rbxassetid://`/IDs de produto nem preencher ícones de loja sem asset real.

## Adendo (24/12/2026)

- O callback `ProcessReceipt` idempotente foi **preparado e desativado** a pedido explícito: `src/server/core/ProcessReceiptService.luau` + `DataManager.persistirCompra` + binding `MarketplaceService.ProcessReceipt` no `GameServer`. Os 6 pacotes seguem `developerProductId = 0`/`ativo = false` (`EM BREVE`), então o callback rejeita tudo com `NotProcessedYet` sem persistir. A decisão de só ativar com IDs reais no dashboard e publish aprovado permanece.

## Fontes

- `src/client/Hud.luau`, `src/shared/MonetizationConfig.luau`, `docs/qa/2026-12-21-lote-4-admin-polimento-final.md`, [[Loja e Monetizacao]].
