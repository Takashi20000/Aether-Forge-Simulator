---
id: ERR-008
tipo: erro
dominio: blender
gravidade: alta
data: 2026-12-22
commit: b3cb48a
status: resolvido
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/blender_pipeline/gerar_cristal_eter_instavel.py, debug_screenshots/tooling/blender_cristal_instavel_v2.png, debug_screenshots/tooling/blender_cristal_instavel_v2_alt.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1_alt.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1_lado.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1_topo.png, debug_screenshots/tooling/blender_cristal_instavel_v3_1_comparativo.png, debug_screenshots/tooling/blender_cristal_instavel_resumo.json, docs/tooling/pipeline-blender.md]
tags: [bug]
---

# ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais

- **Domínio:** blender · **Gravidade:** alta · **Status:** resolvido (corrigido na **v3.1**, 23/12/2026)
- **Data:** 2026-12-22 (registro; QA visual de 22/12/2026 sem transcrição no Git)
- **Commit de referência:** `b3cb48a` (script v2 do cristal)
- **Versão de referência:** v263

## Sintoma

No `CristalEterInstavel` gerado na rodada Blender v3 (script v2: 1.170 triângulos, núcleo + 7 espigões, 5 fragmentos em órbita inclinada, 8 veias emissivas, anel dourado fragmentado e inclinado com runas, pedestal hexagonal), o **anel dourado inclinado atravessa os cristais/espigões** em vez de orbitar sem interseção (fonte: observação de QA visual de 22/12/2026; renders `blender_cristal_instavel_v2.png` e `_alt.png`).

## Causa raiz

O raio/inclinação/posição do anel em órbita inclinada foi definido sem teste de interseção contra os espigões e fragmentos; o QA aprovou como `candidato_pronto_para_sandbox` sem checar clipping do anel em 2 ângulos.

## Correção aplicada

Corrigido na v3.1 (23/12/2026):

- `tools/blender_pipeline/gerar_cristal_eter_instavel.py`: anel em `centro=(0,0,3,55 studs)`, rotação `(16°,-10°,0°)`, `raio_maior=6,35 studs`, `raio_secao=0,14 studs`; runas no novo raio. `_analisar_folga_anel` recorta os triângulos dos obstáculos na faixa inclinada do anel (`_recortar_faixa_slab`) e dispara `RuntimeError` antes de juntar/exportar/renderizar se a folga for ≤ 0.
- Medição pós-escala `1,15`: `raio_interno_anel=2,0128 m`, `raio_interno_runas=1,9520 m`, `meia_faixa_verificada=0,0780 m`, maior obstáculo na faixa `1,8185 m` (`EspigaoEter4`), **folga do anel `0,1943 m`**, **folga das órbitas/runas `0,1335 m`** (`aprovado=true`). Pivô XY recentralizado em `(0,0)` e base em `Z=0`.
- Asset: 1.170 triângulos, 659 vértices, 6 materiais `Aether_*`, 4,099 × 4,009 × 3,229 m (**14,64 × 14,32 × 11,53 studs**), UV `UVMap` (2.658 loops); GLB 95.440 B, FBX 59.100 B, BLEND 127.909 B. Renders v3.1: `blender_cristal_instavel_v3_1.png`, `_alt.png` (trás), `_lado.png`, `_topo.png` e `_comparativo.png` (com `MinicristalEter` e `MineradorCorpo`), todos inspecionados sem clipping; status `candidato_pronto_para_sandbox` (ainda não importado no Studio).

## Regra preventiva

Em anel/órbita 3D, valide folga geométrica positiva recortando os triângulos dos obstáculos na faixa inclinada antes de exportar/renderizar e confira em múltiplos ângulos.

## Ligações

- [[Licoes Aprendidas e Bugs Resolvidos]] · [[WIN-012 - Folga geometrica verificada no anel do CristalEterInstavel]] · [[ERR-006 - QA visual cristal v1 com hexagonos ocos verde-menta]] · [[Catalogo de Assets 3D]] · [[Pipeline Blender e Skills]] · [[Santuario de Eter e Meteoro]]
