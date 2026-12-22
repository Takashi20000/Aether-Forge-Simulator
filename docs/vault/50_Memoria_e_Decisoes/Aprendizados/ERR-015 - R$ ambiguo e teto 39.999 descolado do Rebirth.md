---
id: ERR-015
tipo: erro
dominio: economia
gravidade: alta
data: 2026-12-21
commit: bd70b37
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/MonetizationConfig.luau, src/shared/GameConfig.luau, src/client/Hud.luau, docs/vault/20_Sistemas/Loja e Monetizacao.md, PROJECT_STATE.md, DEVLOG.md]
tags: [bug]
---

# ERR-015 - R$ ambíguo e teto 39.999 descolado do Rebirth

- **Domínio:** economia · **Gravidade:** alta · **Status:** resolvido (recalibração `bd70b37`; produtos reais pendentes)
- **Data:** 2026-12-21 · **Commit de referência:** `bd70b37` (correção; introdução em `d092da9` e `7297ab8`)
- **Versão de referência:** v263

## Sintoma

- No Lote 2 (`d092da9`, 21/12) o `Hud.luau` exibia os pacotes de ouro da `Loja > Moedas` com preços `"R$ 25 / 99 / 1.999 / 9.999 / 39.999"`.
- Em `7297ab8`, `Config.PacotesMoeda` trazia `Ouro_1k…Ouro_5m` com `Ouro_5m = 5M de ouro / R$ 39.999`.
- `R$` é usado no projeto para Robux inteiro, mas lido como BRL; o teto **39.999** não escalava com Rebirth (Rebirth 2 = +100% ouro, `1 + 2×0,50 = 2×`), e havia risco de empilhar bônus de Game Pass/poção em compra direta.

## Causa raiz

Preço visual fixo sem um tipo/tabela com referência em Robux; fórmula de ouro sem a escala real de Rebirth; símbolo `R$` ambíguo entre BRL e Robux.

## Correção aplicada

- `bd70b37` recalibrou `Config.PacotesMoeda`: **6 pacotes** `moedas_1..6` — Punhado de Ouro 5.000/29, Bolsa de Ouro 15.000/79, Baú de Ouro 45.000/199 (`POPULAR`), Cofre da Forja 120.000/449, Tesouro de Éter 280.000/899, Fortuna Celestial 750.000/1.999 (`MELHOR VALOR`) — `robuxRef` em **Robux** (não BRL), `developerProductId = 0`, `ativo = false`.
- Tipo `PacoteMoeda` com comentário de que `robuxRef` é preço base em Robux e que compras ativas usam `GetProductInfoAsync`/`GetDeveloperProductsAsync` (Managed/Regional Pricing).
- Helper puro `Config.calcularOuroPacote(pacote, rebirths)` = `floor(baseOuro × (1 + rebirths × 0,50))`, apenas Rebirth (sem Game Passes/poções); `Hud.luau` mostra `Ref. N Robux`, selos e `EM BREVE` ([[ADR-002 - Placeholders EM BREVE em Moedas]]); sem `ProcessReceipt` até IDs reais.
- Formalizado em [[ADR-012 - Moeda Premium Robux e Escala por Rebirth]].

## Regra preventiva

Na próxima vez, rotule Robux explicitamente (`N Robux`, nunca `R$` ambíguo), defina preço base em Robux e calcule o ouro por helper puro com escala de Rebirth — sem preço visual fixo.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[WIN-003 - Helper puro calcularOuroPacote com escala por Rebirth]] · [[ADR-012 - Moeda Premium Robux e Escala por Rebirth]] · [[Loja e Monetizacao]] · [[Rebirth]]
