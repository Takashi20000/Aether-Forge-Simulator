---
id: WIN-003
tipo: acerto
dominio: economia
data: 2026-12-22
commit: bd70b37
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/MonetizationConfig.luau, src/shared/GameConfig.luau, src/client/Hud.luau, docs/vault/20_Sistemas/Loja e Monetizacao.md]
tags: [decisao]
---

# WIN-003 - Helper puro calcularOuroPacote com escala por Rebirth

- **Domínio:** economia · **Data:** 2026-12-22 · **Commit de referência:** `bd70b37`
- **Versão de referência:** v263

## O que funcionou

O helper puro e `--!strict` `Config.calcularOuroPacote(pacote, rebirths)` sanitiza `rebirths` (`math.max(0, math.floor(rebirths))` + guarda de NaN/inf) e aplica **somente** `math.floor(pacote.baseOuro * (1 + rebirths * GameConfig.Rebirth.BonusPorRebirth))`, com `BonusPorRebirth = 0,50` — a mesma fórmula de `Economy.Multiplicadores`. Os 6 pacotes `moedas_1..6` foram recalibrados com `baseOuro` 5.000 a 750.000, `robuxRef` em **Robux** (29–1.999), `developerProductId = 0` e `ativo = false`; `Hud.luau` recalcula o ouro exibido quando `Rebirths` muda e mantém `EM BREVE`.

## Por que deu certo

Uma única fórmula pura e testável alinha o ouro à progressão real de Rebirth (R0/R2/R5: 5.000/10.000/17.500 … 750.000/1.500.000/2.625.000), sem empilhar Game Passes/poções em compra direta nem preço `R$` ambíguo; o mesmo helper será reutilizado pelo futuro `ProcessReceipt` idempotente.

## Quando repetir

Repita ao modelar preço ou recompensa de produto: extraia a fórmula para um helper puro `--!strict` com sanitização, uma única fonte de verdade e rótulo explícito da moeda.

## Referência

- [[Loja e Monetizacao]], [[ADR-012 - Moeda Premium Robux e Escala por Rebirth]], [[ERR-015 - R$ ambiguo e teto 39.999 descolado do Rebirth]], `src/shared/MonetizationConfig.luau`.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[Rebirth]] · [[MOC - Sistemas de Gameplay]] · [[Registro de Diretrizes e Principios]]
