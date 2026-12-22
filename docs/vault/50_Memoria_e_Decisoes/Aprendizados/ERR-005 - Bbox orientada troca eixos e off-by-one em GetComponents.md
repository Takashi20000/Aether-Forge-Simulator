---
id: ERR-005
tipo: erro
dominio: arquitetura
gravidade: alta
data: 2026-12-15
commit: 645f818
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/server/WorldBuilder.luau, DEVLOG.md, PROJECT_STATE.md, docs/qa/2026-12-15-etapa-a.md]
tags: [bug, decisao]
---

# ERR-005 - Bbox orientada troca eixos e off-by-one em GetComponents

- **Domínio:** arquitetura · **Gravidade:** alta · **Status:** resolvido
- **Data:** 2026-12-15 (Etapa A) · **Commit de referência:** `645f818` (+ fechamento do Altar em `2d56a1b`, 19/12)
- **Versão de referência:** v263

## Sintoma

- `Model:GetBoundingBox()` do Altar devolvia Y/Z trocados (24,79 / 34,13) e `apoiarTemplo` deixava ~10 studs de vão (`DEVLOG.md:115`, `PROJECT_STATE.md:176`).
- Off-by-one em `CFrame:GetComponents()` nos helpers `minYDe`/`minYDaPeca`/`maxYDaPeca` (liam R11/R12/R20 em vez de R10/R11/R12) causou **dois falsos negativos** em QA (`DEVLOG.md:194-197`, `PROJECT_STATE.md:257`).

## Causa raiz

Assumir que `GetBoundingBox()` do Model está alinhada ao mundo (ela é orientada pelo pivô e troca eixos) e que a matriz de `CFrame:GetComponents()` começa no índice errado; além disso, `Size.Y` local não é altura mundial quando a peça está rotacionada.

## Correção aplicada

- `minYDe` passou a **projetar a linha Y da matriz** no eixo do mundo; para peça só rotacionada em Y vale `Part.Position.Y - Size.Y/2`; índices corrigidos para R10/R11/R12.
- Altar 3D: `apoiarTemplo` usando `MeshPart.Size.Y = 34,125` + `AltarNormV = 5` (commit `2d56a1b`) assentou a base no piso (medição: bottom -6,898, piso 3,34; `PROJECT_STATE.md:176`).
- QA: dois falsos negativos eliminados; `docs/qa/2026-12-15-etapa-a.md` aprovado.

## Regra preventiva

Na próxima vez, em peça rotacionada, calcule minY/maxY projetando a bbox no eixo Y do mundo (não lendo `Size.Y` local nem índice incerto de `GetComponents()`) e cubra com teste nos dois sentidos.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[ERR-004 - Ancoragem fixarBaseCristal pelo centro real da bbox]] · [[Catalogo de Assets 3D]] · [[Checklist Pre-Publish e Smoke Test]]
