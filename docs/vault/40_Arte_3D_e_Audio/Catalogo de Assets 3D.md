---
id: catalogo-assets-3d
tipo: catalogo
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [tools/blender_pipeline/gerar_artefatos.py, tools/blender_pipeline/gerar_cristal_eter_instavel.py, assets/blender_src/README.md, debug_screenshots/tooling/blender_resumo.json, debug_screenshots/tooling/blender_cristal_instavel_resumo.json, assets/Assets3D.rbxm, assets/MapaFixo.rbxm]
tags: [arte3d, referencia]
aliases: ["Catálogo de Assets 3D"]
---

# Catálogo de Assets 3D

Inventário real dos modelos gerados/em uso. Binários em `assets/blender_src/` e `debug_screenshots/` são **ignorados pelo Git**; o que está versionado são os geradores (`tools/blender_pipeline/`) e a documentação.

## Bloco automático

%% AUTO:START %%
**Resumo do pipeline Blender** (fonte: `debug_screenshots/tooling/blender_resumo.json`, `blender_cristal_instavel_resumo.json` e `assets/blender_src/`):
- **MinicristalEter**: 744 triângulos, 2.53 × 2.53 × 2.54 m (~9.05 × 9.05 × 9.07 studs), materiais `Aether_PedraEscura, Aether_PedraClara, Aether_Ouro, Aether_CristalEterEscuro, Aether_CristalEter, Aether_CristalRoxo, Aether_CristalNucleo`, base em Z=0.0.
- **MineradorRig** / `MineradorCorpo`: 836 triângulos, 9 ossos (Root, Torso, Head, Arm_L, Hand_L, Arm_R, Hand_R, Leg_L, Leg_R), 1.28 × 1.10 × 1.70 m (~4.59 × 3.93 × 6.08 studs), ações `idle` 1–30, `minerar` 1–30 @ 30 fps.
- **Ferramenta do minerador:** presa ao osso `Hand_R` (cabo a frente do bracelete dourado (LuvaDir), sem atravessar o punho).
- **CristalEterInstavel** (candidato sandbox): 1520 triângulos, 11.00 × 11.00 × 7.95 studs, materiais `Aether_PedraEscura, Aether_PedraClara, Aether_RunaVioleta, Aether_CristalEterInstavel, Aether_CristalEterInstavelEscuro, Aether_CristalNucleo`, base em Z=0.0, UV `UVMap`, status `candidato_pronto_para_sandbox`.

| Artefato local (ignorado no Git) | Bytes |
|---|---:|
| `assets/blender_src/aether_forge_blender_teste.blend` | 138399 |
| `assets/blender_src/cristal_eter_instavel.blend` | 130156 |
| `assets/blender_src/cristal_eter_instavel.fbx` | 56812 |
| `assets/blender_src/cristal_eter_instavel.glb` | 119744 |
| `assets/blender_src/minerador_teste.fbx` | 206796 |
| `assets/blender_src/minicristal_eter.fbx` | 37228 |
| `assets/blender_src/minicristal_eter.glb` | 57188 |
%% AUTO:END %%

## O que existe hoje (v2 — 22/12/2026)

- **`MinicristalEter`** (`minicristal_eter.glb` + `.fbx`): asset low-poly de referência do pipeline, **744 triângulos**, **7 materiais** (`Aether_PedraEscura`, `Aether_PedraClara`, `Aether_Ouro`, `Aether_CristalEterEscuro`, `Aether_CristalEter`, `Aether_CristalRoxo`, `Aether_CristalNucleo`), base em Z=0. Dimensões ~2,53 × 2,53 × 2,54 m (~9,05 × 9,05 × 9,07 studs). v2: facetas ciano/roxo mais profundas, núcleo com `Emission` controlada, aro dourado metálico duplo, base com chanfros leves e rim lights ciano/roxo.
- **`MineradorRig` + `MineradorCorpo`** (`minerador_teste.fbx`): malha de **836 triângulos**, **9 ossos** (`Root`, `Torso`, `Head`, `Arm_L`, `Hand_L`, `Arm_R`, `Hand_R`, `Leg_L`, `Leg_R`), takes `idle` e `minerar` (frames 1–30 @ 30 fps). ~1,28 × 1,10 × 1,70 m (~4,59 × 3,93 × 6,08 studs). v2: picareta presa ao osso `Hand_R` à frente do bracelete dourado (`LuvaDir`), chanfros leves e poses revisadas.
- **Cena de teste v2:** `aether_forge_blender_teste.blend`, render `debug_screenshots/tooling/blender_test_render_v2.png` (1280×720, Cycles 48 samples) e close-up da mão/ferramenta `debug_screenshots/tooling/blender_closeup_mao_v2.png`.
- **`CristalEterInstavel`** (candidato para o evento `Cristal de Éter Instável` do `Santuário de Éter`, `GameConfig.Eter`): gerado por `tools/blender_pipeline/gerar_cristal_eter_instavel.py`; **1.520 triângulos**, 828 vértices, **6 materiais** (`Aether_PedraEscura`, `Aether_PedraClara`, `Aether_RunaVioleta`, `Aether_CristalEterInstavel`, `Aether_CristalEterInstavelEscuro`, `Aether_CristalNucleo`), ~3,08 × 3,08 × 2,23 m (**11,0 × 11,0 × 7,95 studs**), base em Z=0, pivô central (0,0), UV `UVMap` (3.252 loops), sem texturas externas. Arquivos: `cristal_eter_instavel.glb` (119.744 B), `.fbx` (56.812 B), `.blend` (130.156 B); render `debug_screenshots/tooling/blender_cristal_instavel_v1.png`.
- **Checklist QA (`qa-review`) do `CristalEterInstavel`:** base Z=0 sim; pivô central sim; low-poly (1.520 tris) sim; materiais `Aether_*` sim; UV limpa sim; escala Roblox 11 × 11 × 7,95 studs sim; sem texturas externas sim — status `candidato_pronto_para_sandbox` (ainda **não importado** no Studio).
- **Assets do jogo (versionados via Rojo):** `assets/Assets3D.rbxm` e `assets/MapaFixo.rbxm`; `ModelFactory.luau` continua como gerador procedural/fallback.

## Pendências de importação (não feitas)

1. Importar os FBX/GLB em **place sandbox** (nunca salvar sobre `build.rbxlx`).
2. Medir `GetBoundingBox()` e conferir escala (~9,05 studs no cristal; ~4,59 × 3,93 × 6,08 studs no mineiro; 11 × 11 × 7,95 studs no `CristalEterInstavel`), base no chão, frente e materiais.
3. Decidir R6/R15 real, revisar nomes de ossos e takes; conferir o encaixe da picareta em `Hand_R` nas poses `idle`/`minerar`.
4. Para animações no jogo: exportar/subir como assets reais, obter IDs reais e só então planejar integração com feature flag ([[Animacoes e Trava ClientAnimationController]]).
5. Plugar o `CristalEterInstavel` no evento do Santuário somente depois do teste em sandbox e de um publish controlado.

## Ligações

- [[MOC - Arte 3D e Audio]] · [[Pipeline Blender e Skills]] · [[docs/tooling/pipeline-blender|Pipeline Blender (guia)]]
