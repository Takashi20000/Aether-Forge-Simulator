---
id: catalogo-assets-3d
tipo: catalogo
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/blender_pipeline/gerar_artefatos.py, assets/blender_src/README.md, debug_screenshots/tooling/blender_resumo.json, assets/Assets3D.rbxm, assets/MapaFixo.rbxm]
tags: [arte3d, referencia]
---

# Catalogo de Assets 3D

Inventario real dos modelos gerados/em uso. Binarios em `assets/blender_src/` e `debug_screenshots/` sao **ignorados pelo Git**; o que esta versionado e o gerador (`tools/blender_pipeline/gerar_artefatos.py`) e a documentacao.

## Bloco automatico

<!-- AUTO:START -->
**Resumo do pipeline Blender** (fonte: `debug_screenshots/tooling/blender_resumo.json` / `assets/blender_src/`):
- **MinicristalEter**: 336 triangulos, 2.50 × 2.50 × 2.10 m (~8.93 × 8.93 × 7.48 studs), materiais `Aether_PedraEscura, Aether_PedraClara, Aether_Ouro, Aether_CristalEter, Aether_CristalRoxo`, base em Z=0.0.
- **MineradorRig** / `MineradorCorpo`: 204 triangulos, 7 ossos (Root, Torso, Head, Arm_L, Arm_R, Leg_L, Leg_R), 1.28 × 1.08 × 1.71 m (~4.57 × 3.87 × 6.11 studs), acoes `idle` 1-30, `minerar` 1-30 @ 30 fps.

| Artefato local (ignorado no Git) | Bytes |
|---|---:|
| `assets/blender_src/aether_forge_blender_teste.blend` | 115722 |
| `assets/blender_src/minerador_teste.fbx` | 160572 |
| `assets/blender_src/minicristal_eter.fbx` | 26524 |
| `assets/blender_src/minicristal_eter.glb` | 26156 |
<!-- AUTO:END -->

## O que existe hoje

- **`MinicristalEter`** (`minicristal_eter.glb` + `.fbx`): asset low-poly de referencia do pipeline, 336 triangulos, 5 materiais (`Aether_PedraEscura`, `Aether_PedraClara`, `Aether_Ouro`, `Aether_CristalEter`, `Aether_CristalRoxo`), base em Z=0. Dimensoes ~2,50 x 2,50 x 2,095 m (~8,93 x 8,93 x 7,48 studs).
- **`MineradorRig` + `MineradorCorpo`** (`minerador_teste.fbx`): malha de 204 triangulos, 7 ossos (`Root`, `Torso`, `Head`, `Arm_L`, `Arm_R`, `Leg_L`, `Leg_R`, estrutura inspirada em R6), takes `idle` e `minerar` (frames 1–30 @ 30 fps em NLA). ~1,281 x 1,082 x 1,709 m (~4,57 x 3,87 x 6,11 studs).
- **Cena de teste:** `aether_forge_blender_teste.blend` + render `debug_screenshots/tooling/blender_test_render.png`.
- **Assets do jogo (versionados via Rojo):** `assets/Assets3D.rbxm` e `assets/MapaFixo.rbxm`; `ModelFactory.luau` continua como gerador procedural/fallback.

## Pendencias de importacao (nao feitas)

1. Importar os FBX em **place sandbox** (nunca salvar sobre `build.rbxlx`).
2. Medir `GetBoundingBox()` e conferir escala (~8,9 studs no cristal; ~4,6 x 3,9 x 6,1 studs no mineiro), base no chao, frente e materiais.
3. Decidir R6/R15 real, revisar nomes de ossos e takes; aplicar melhorias da secao 4 de [[Pipeline Blender e Skills]].
4. Para animacoes no jogo: exportar/subir como assets reais, obter IDs reais e so entao planejar integracao com feature flag ([[Animacoes e Trava ClientAnimationController]]).

## Ligacoes

- [[MOC - Arte 3D e Audio]] · [[Pipeline Blender e Skills]] · [[docs/tooling/pipeline-blender|Pipeline Blender (guia)]]
