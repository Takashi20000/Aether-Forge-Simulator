---
id: WIN-014
tipo: acerto
dominio: blender
data: 2026-12-23
commit: 601692a
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/blender_pipeline/gerar_artefatos.py, debug_screenshots/tooling/blender_resumo.json, docs/tooling/pipeline-blender.md, docs/vault/40_Arte_3D_e_Audio/Catalogo de Assets 3D.md]
tags: [arte3d, decisao]
---

# WIN-014 - V4 do minerador com folga dos dedos validada antes de juntar a malha

- **Domínio:** blender · **Data:** 2026-12-23 · **Commit de referência:** `601692a` (Fase 3 Blender)
- **Versão de referência:** v263

## O que funcionou

A v4 do `MineradorCorpo` aplicou bevel de **10 mm em 2 segmentos** nos 4 dedos (`LuvaDedo1..4`) e criou `validar_folga_luva_cabo(partes)`, que mede os vértices no mundo e exige folga **≥1,5 mm** entre o verso de cada dedo e a frente do `CaboPicareta` antes de juntar a malha. Medido: **0,002 m nos 4 dedos**, zero clipping, dedos visivelmente mais arredondados nos 3 close-ups v4 (`frente`, `lado`, `traseiro`). `MineradorCorpo` foi de 1.244 → **1.500 tris** (+256, ainda low-poly), mantendo 9 ossos e takes `idle`/`minerar` (1–30 @ 30 fps).

## Por que deu certo

A folga virou critério numérico no próprio script (falha antes de exportar) em vez de inspeção no olho; a inspeção visual em três ângulos cobriu o que um único render esconderia; o ganho de arredondamento custou apenas +256 triângulos.

## Quando repetir

Ao arredondar detalhes low-poly que encostam em props (dedos/luva/cabo), valide a folga no script antes de juntar a malha e confira com close-ups frente/lado/traseiro.

## Referência

- `tools/blender_pipeline/gerar_artefatos.py`, `debug_screenshots/tooling/blender_resumo.json`, [[Catalogo de Assets 3D]], [[Pipeline Blender e Skills]], [[ERR-007 - Minerador v2 com cabo atravessando a mao no close-up]].

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[WIN-012 - Folga geometrica verificada no anel do CristalEterInstavel]] · [[Auditoria Tecnica Pos-v263]] · [[Pipeline Hibrido Meshy e Blender]]
