---
id: adr-012-moeda-premium-rebirth
tipo: adr
dominio: economia
status: aceito
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/MonetizationConfig.luau, src/shared/GameConfig.luau, src/client/Hud.luau, docs/vault/20_Sistemas/Loja e Monetizacao.md, PROJECT_STATE.md, DEVLOG.md]
tags: [decisao, sistema]
aliases: ["ADR-012 - Moeda Premium Robux e Escala por Rebirth"]
---

# ADR-012 - Moeda Premium Robux e Escala por Rebirth

- **Status:** Aceito (recalibração `bd70b37`, 22/12/2026; pendente de Developer Products reais)
- **Contexto:** o Lote 2 (`d092da9`) exibiu pacotes de ouro com preços `"R$ 25 / 99 / 1.999 / 9.999 / 39.999"` e `7297ab8` introduziu `Ouro_1k..Ouro_5m` com teto `R$ 39.999`. Dois problemas: **`R$` é ambíguo** (BRL ou Robux) e o teto não escalava com Rebirth (Rebirth 2 dobra o ouro → 39.999 ficava descolado), além do risco de empilhar bônus de Game Pass/poção em compra direta. Não existem Developer Products reais cadastrados ([[ADR-002 - Placeholders EM BREVE em Moedas]]).

## Decisão

1. **Moeda e rótulo sem ambiguidade:** `robuxRef` é **preço base em Robux** (não BRL). A UI mostra `Ref. N Robux` (via `BigNum.FormatarInteiro`); nunca usar `R$` para preço de pacote de moeda.
2. **Seis pacotes em `Config.PacotesMoeda`** (`moedas_1..6`), todos `developerProductId = 0` e `ativo = false`:

| `id` | Nome | `baseOuro` | `robuxRef` (Robux) | Destaque |
|---|---|---:|---:|---|
| `moedas_1` | Punhado de Ouro | 5.000 | 29 | — |
| `moedas_2` | Bolsa de Ouro | 15.000 | 79 | — |
| `moedas_3` | Baú de Ouro | 45.000 | 199 | `POPULAR` |
| `moedas_4` | Cofre da Forja | 120.000 | 449 | — |
| `moedas_5` | Tesouro de Éter | 280.000 | 899 | — |
| `moedas_6` | Fortuna Celestial | 750.000 | 1.999 | `MELHOR VALOR` |

3. **Escala apenas por Rebirth, em helper puro:** `Config.calcularOuroPacote(pacote, rebirths)` = `math.floor(pacote.baseOuro * (1 + rebirths * GameConfig.Rebirth.BonusPorRebirth))`, com `rebirths` sanitizado (`math.max(0, math.floor(rebirths))`, guarda de NaN/inf) e `BonusPorRebirth = 0.50`. **Não** incluir Game Passes (`DobroOuro`, `MestreForja`, `ImperadorVIP`), poções ou outros boosts em compras diretas — evita empilhamento duplo. Exemplos (R0 / R2 / R5): `moedas_1` 5.000 / 10.000 / 17.500; `moedas_3` 45.000 / 90.000 / 157.500; `moedas_6` 750.000 / 1.500.000 / 2.625.000.
4. **Preço real em compras ativas:** consultar `MarketplaceService:GetProductInfoAsync`/`GetDeveloperProductsAsync` (Managed Pricing / Regional Pricing); nunca fixar `robuxRef` na UI ativa.
5. **Placeholder honesto até existir produto:** cards exibem `EM BREVE` e botão não interativo; `Hud.atualizar` recalcula o ouro exibido quando `Rebirths` muda. Criar os 6 Developer Products no Creator Hub (ícone ≤ 512×512, Managed Pricing ativo), preencher IDs reais/`ativo = true` só no publish aprovado e implementar `ProcessReceipt` idempotente concedendo `Config.calcularOuroPacote(pacote, data.Rebirths)` (mesma operação registra `PurchaseId`).

## Consequências

- Elimina ambiguidade BRL/Robux, alinha o ouro à fórmula real do Rebirth e impede stacking duplo.
- `Loja > Moedas` mantém 1 residual de auditoria (`EM BREVE`) até os Developer Products reais.
- Checklist operacional completo em [[Loja e Monetizacao]]; nenhum ID fictício é permitido.

## Fontes

- `src/shared/MonetizationConfig.luau`, `src/shared/GameConfig.luau`, `src/client/Hud.luau`, `bd70b37`, `d092da9`, `7297ab8`, [[Loja e Monetizacao]], [[ADR-002 - Placeholders EM BREVE em Moedas]], `PROJECT_STATE.md`.

## Ligações

- [[ERR-015 - R$ ambiguo e teto 39.999 descolado do Rebirth]] · [[WIN-003 - Helper puro calcularOuroPacote com escala por Rebirth]] · [[Licoes Aprendidas e Bugs Resolvidos]] · [[MOC - Memoria e ADRs]] · [[000 - Home Aether Forge]]
