---
id: catalogo-assets-3d
tipo: catalogo
dominio: arte3d
status: ativo
versao_ref: v263
atualizado_em: 2026-12-23
arquivos_fonte: [tools/blender_pipeline/gerar_artefatos.py, tools/blender_pipeline/gerar_cristal_eter_instavel.py, tools/blender_pipeline/limpar_meshy.py, docs/tooling/pipeline-hibrido-meshy.md, assets/blender_src/README.md, debug_screenshots/tooling/blender_resumo.json, debug_screenshots/tooling/blender_cristal_instavel_resumo.json, assets/Assets3D.rbxm, assets/MapaFixo.rbxm]
tags: [arte3d, referencia]
aliases: ["Catálogo de Assets 3D"]
---

# Catálogo de Assets 3D

Inventário real dos modelos gerados/em uso. Binários em `assets/blender_src/` e `debug_screenshots/` são **ignorados pelo Git**; o que está versionado são os geradores (`tools/blender_pipeline/`) e a documentação.

## Bloco automático

%% AUTO:START %%
**Resumo do pipeline Blender** (fonte: `debug_screenshots/tooling/blender_resumo.json`, `blender_cristal_instavel_resumo.json` e `assets/blender_src/`):
- **MinicristalEter**: 744 triângulos, 2.53 × 2.53 × 2.54 m (~9.05 × 9.05 × 9.07 studs), materiais `Aether_PedraEscura, Aether_PedraClara, Aether_Ouro, Aether_CristalEterEscuro, Aether_CristalEter, Aether_CristalRoxo, Aether_CristalNucleo`, base em Z=0.0.
- **MineradorRig** / `MineradorCorpo`: 1500 triângulos, 9 ossos (Root, Torso, Head, Arm_L, Hand_L, Arm_R, Hand_R, Leg_L, Leg_R), 1.27 × 0.92 × 1.70 m (~4.54 × 3.29 × 6.08 studs), ações `idle` 1–30, `minerar` 1–30 @ 30 fps.
- **Ferramenta do minerador:** presa ao osso `Hand_R` (v4: cabo curto com folga de 2 mm da palma (sem atravessar a mao), luva em C com 4 dedos arredondados (bevel 10 mm, 2 segmentos), cabeca arqueada com ponta de aco e ponta de cristal de Eter).
- **CristalEterInstavel** (candidato sandbox): 1170 triângulos, 14.64 × 14.32 × 11.53 studs, materiais `Aether_PedraEscura, Aether_Ouro, Aether_RunaVioleta, Aether_CristalNucleo, Aether_CristalEterInstavel, Aether_CristalEterInstavelEscuro`, base em Z=0.0, UV `UVMap`, status `candidato_pronto_para_sandbox`.

| Artefato local (ignorado no Git) | Bytes |
|---|---:|
| `assets/blender_src/aether_forge_blender_teste.blend` | 147673 |
| `assets/blender_src/aether_forge_blender_teste_v5.blend` | 149688 |
| `assets/blender_src/cristal_eter_instavel.blend` | 127909 |
| `assets/blender_src/cristal_eter_instavel.fbx` | 59100 |
| `assets/blender_src/cristal_eter_instavel.glb` | 95440 |
| `assets/blender_src/minerador_teste.fbx` | 218364 |
| `assets/blender_src/minerador_teste_v5.fbx` | 220460 |
| `assets/blender_src/minicristal_eter.fbx` | 37228 |
| `assets/blender_src/minicristal_eter.glb` | 57188 |
| `assets/blender_src/minicristal_eter_v5.fbx` | 37228 |
| `assets/blender_src/minicristal_eter_v5.glb` | 57188 |
%% AUTO:END %%

## O que existe hoje (v4 do pipeline + CristalEterInstavel v3.1 — 23/12/2026)

- **`MinicristalEter`** (`minicristal_eter.glb` + `.fbx`): asset low-poly de referência do pipeline, **744 triângulos**, **7 materiais** (`Aether_PedraEscura`, `Aether_PedraClara`, `Aether_Ouro`, `Aether_CristalEterEscuro`, `Aether_CristalEter`, `Aether_CristalRoxo`, `Aether_CristalNucleo`), base em Z=0. Dimensões ~2,53 × 2,53 × 2,54 m (~9,05 × 9,05 × 9,07 studs). v2: facetas ciano/roxo mais profundas, núcleo com `Emission` controlada, aro dourado metálico duplo, base com chanfros leves e rim lights ciano/roxo.
- **`MineradorRig` + `MineradorCorpo`** (`minerador_teste.fbx`): malha de **1.500 triângulos** (v4; eram 1.244 na v3), **9 ossos** (`Root`, `Torso`, `Head`, `Arm_L`, `Hand_L`, `Arm_R`, `Hand_R`, `Leg_L`, `Leg_R`), takes `idle` e `minerar` (frames 1–30 @ 30 fps). ~1,27 × 0,922 × 1,702 m (~4,54 × 3,29 × 6,08 studs). v4: picareta de *Aether Forge* presa ao osso `Hand_R` — cabeça arqueada facetada dourada (loft hexagonal) com ponta de aço afiada e ponta de cristal de Éter ciano emissiva, soquete e aro dourado no encontro cabo-cabeça, cabo curto com **2 mm de folga** da palma (não atravessa a mão), pomo dourado e luva em C com duas laterais + **4 dedos arredondados (bevel 10 mm, 2 segmentos)**; `validar_folga_luva_cabo` mede os vértices no mundo e exige folga ≥ 1,5 mm até o `CaboPicareta` (medido: **0,002 m nos 4 dedos**), zero clipping conferido nos três ângulos.
- **Cena de teste v4:** `aether_forge_blender_teste.blend`, render `debug_screenshots/tooling/blender_test_render_v3.png` (1280×720, Cycles 48 samples) e close-ups da mão/ferramenta `debug_screenshots/tooling/blender_closeup_mao_v4_frente.png` (frente), `debug_screenshots/tooling/blender_closeup_mao_v4_lado.png` (lado) e `debug_screenshots/tooling/blender_closeup_mao_v4_traseiro.png` (trás); os arquivos `blender_closeup_mao_v3*.png` ficam como histórico local.
- **`CristalEterInstavel` v3.1** (candidato para o evento `Cristal de Éter Instável` do `Santuário de Éter`, `GameConfig.Eter`): gerado por `tools/blender_pipeline/gerar_cristal_eter_instavel.py`; **1.170 triângulos**, 659 vértices, **6 materiais** (`Aether_PedraEscura`, `Aether_Ouro`, `Aether_RunaVioleta`, `Aether_CristalNucleo`, `Aether_CristalEterInstavel`, `Aether_CristalEterInstavelEscuro`), ~4,099 × 4,009 × 3,229 m (**14,64 × 14,32 × 11,53 studs**), base em Z=0, pivô central (0,0), UV `UVMap` (2.658 loops), sem texturas externas. Visual: cluster assimétrico massivo de facetas pontiagudas (núcleo central + 7 espigões angulares), veios/fissuras emissivos ciano `#64E1FF` e violeta `#A855F7`, 5 lascas orbitais inclinadas e anel dourado metálico inclinado/fragmentado (3 arcos com runas flutuantes) sobre pedestal hexagonal escuro em degraus com aro dourado e runas violeta embutidas. **v3.1:** anel em `centro=(0,0,3,55 studs)`, rotação `(16°,-10°,0°)`, `raio_maior=6,35 studs`, seção `0,14 studs`; `_analisar_folga_anel` recorta os triângulos dos obstáculos na faixa inclinada e bloqueia export/render se folga ≤ 0; medido `raio_interno_anel=2,0128 m`, `raio_interno_runas=1,9520 m`, maior obstáculo `1,8185 m`, **folga mínima `0,1335 m`** (crítico `EspigaoEter4`, `aprovado=true`). Arquivos: `cristal_eter_instavel.glb` (95.440 B), `.fbx` (59.100 B), `.blend` (127.909 B); renders `debug_screenshots/tooling/blender_cristal_instavel_v3_1.png`, `_alt.png` (trás), `_lado.png`, `_topo.png` e `_comparativo.png` (com `MinicristalEter` e `MineradorCorpo`).
- **Checklist QA (`qa-review`) do `CristalEterInstavel` v3.1:** base Z=0 sim; pivô central (0,0) sim; low-poly (1.170 tris) sim; materiais `Aether_*` sim; UV limpa sim; escala Roblox 14,64 × 14,32 × 11,53 studs sim; sem texturas externas sim; folga geométrica positiva do anel sim (0,1335 m) — status `candidato_pronto_para_sandbox` (ainda **não importado** no Studio). Ver [[ERR-008 - CristalEterInstavel v3 com anel dourado atravessando cristais]] e [[WIN-012 - Folga geometrica verificada no anel do CristalEterInstavel]].
- **Assets do jogo (versionados via Rojo):** `assets/Assets3D.rbxm` e `assets/MapaFixo.rbxm`; `ModelFactory.luau` continua como gerador procedural/fallback.

## Checklist de importação no Studio (3 assets atuais)

> Guia completo: [[docs/tooling/pipeline-blender|Pipeline Blender (seção 7)]] · pipeline híbrido Meshy: [[Pipeline Hibrido Meshy e Blender]] e [[docs/tooling/pipeline-hibrido-meshy|Pipeline Híbrido Meshy (guia)]]. Nunca salvar sobre `build.rbxlx` nem publicar a partir do sandbox.

| Asset | Malha / ossos / takes | Tamanho alvo (`GetBoundingBox`) | `ScaleUnit` (3D Importer) | `Anchored` / `CollisionFidelity` | Emissivos (`Neon`) | `PivotOffset` |
| --- | --- | --- | --- | --- | --- | --- |
| **MinicristalEter** | Malha única `MinicristalEter`, sem rig; 744 tris; 7 materiais `Aether_*` | ~9,05 × 9,05 × 9,07 studs; base Z=0 | `Meter` (`ScaleFactor=1`) | `Anchored=true`; `CollisionFidelity=Box`; prop decorativo: `CanCollide=false`, `CanQuery=false`, `CanTouch=false` (ou colisão só se for obstáculo) | `Aether_CristalEter`, `Aether_CristalRoxo`, `Aether_CristalNucleo` | `CFrame.new()` (base central) |
| **MineradorRig + MineradorCorpo** (v4) | Malha `MineradorCorpo` (1.500 tris); 9 ossos `Root, Torso, Head, Arm_L, Hand_L, Arm_R, Hand_R, Leg_L, Leg_R`; takes `idle`/`minerar` (1–30 @ 30 fps) | ~4,54 × 3,29 × 6,08 studs; base Z=0 | `Meter` | `Anchored=true` se display; `CollisionFidelity=Box`/`Hull` conforme o NPC | Nenhum obrigatório (ponta de cristal da picareta pode usar `Neon` se quiser realce) | `CFrame.new()` na base; conferir picareta em `Hand_R` em `idle`/`minerar` |
| **CristalEterInstavel** v3.1 | Malha única `CristalEterInstavel`, sem rig; 1.170 tris / 659 vértices; UV `UVMap` (2.658 loops); 6 materiais `Aether_*`; status `candidato_pronto_para_sandbox` | ~14,64 × 14,32 × 11,53 studs; base Z=0; XY (0,0) | `Meter` | `Anchored=true`; `CollisionFidelity=Box`/`Hull` se colidir; se decoração do evento, `CanCollide=false` (colisão só no pedestal/anel conforme design) | `Aether_CristalEterInstavel`, `Aether_CristalNucleo`, `Aether_RunaVioleta` | `CFrame.new()` (base central); não girar o pivô ao importar |

- Para arquivos limpos por `limpar_meshy.py` (convenção 1 unidade = 1 stud), use `ScaleUnit = Stud`; para os 3 assets acima, gerados em metros, use `Meter`. Sempre medir `GetBoundingBox()` no sandbox: o importador pode converter GLB/FBX em fatores diferentes (GLB 1 m = 1 stud; FBX 1 cm = 1 stud são relatos comuns).
- `Neon` só nos materiais emissivos; pedra/ouro/escuros ficam em material fosco/metalico comum. `PivotOffset` zerado (`CFrame.new()`); se o importador deslocar o pivô, corrigir com `Model:PivotTo`/compensação e confirmar base em `Y=0`.
- Decidir R6/R15 real e revisar os takes antes de qualquer integração com `AnimationController`; para animações no jogo, subir assets reais, obter IDs reais e só então planejar feature flag ([[Animacoes e Trava ClientAnimationController]]). Plugar o `CristalEterInstavel` no evento do Santuário somente após sandbox e publish controlado.

## Pendências de importação (não feitas)

1. Importar os FBX/GLB em **place sandbox** (nunca salvar sobre `build.rbxlx`) seguindo o checklist acima.
2. Medir `GetBoundingBox()` e conferir escala, base no chão, frente, materiais/emissivos e rig.
3. Decidir R6/R15 real, revisar nomes de ossos e takes; conferir o encaixe da picareta em `Hand_R` nas poses `idle`/`minerar`.
4. Para animações no jogo: exportar/subir como assets reais, obter IDs reais e só então planejar integração com feature flag ([[Animacoes e Trava ClientAnimationController]]).
5. Plugar o `CristalEterInstavel` no evento do Santuário somente depois do teste em sandbox e de um publish controlado.

## Ligações

- [[MOC - Arte 3D e Audio]] · [[Pipeline Blender e Skills]] · [[Pipeline Hibrido Meshy e Blender]] · [[docs/tooling/pipeline-blender|Pipeline Blender (guia)]] · [[docs/tooling/pipeline-hibrido-meshy|Pipeline Híbrido Meshy (guia)]]
