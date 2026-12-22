# assets/blender_src — saídas do pipeline Blender

Os binários gerados aqui (`.fbx`, `.glb`, `.blend`, `.blend1`) são **locais e ignorados pelo Git** (ver `.gitignore`). Este README fica versionado.

## Regenerar

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_artefatos.py
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_cristal_eter_instavel.py
```

## Arquivos gerados (v2 — 22/12/2026)

| Arquivo | Conteúdo | Uso |
|---|---|---|
| `minicristal_eter.glb` | Minicristal de Éter low-poly (744 triângulos, 7 materiais, base em Z=0, 9,05×9,05×9,07 studs) | Import rápido / preview |
| `minicristal_eter.fbx` | Mesmo asset em FBX 7400 (-Z Forward, Y Up) | Import no Roblox Studio |
| `minerador_teste.fbx` | Rig de 9 ossos (`Root, Torso, Head, Arm_L, Hand_L, Arm_R, Hand_R, Leg_L, Leg_R`) + malha `MineradorCorpo` (836 triângulos), picareta presa a `Hand_R`, takes `idle` e `minerar` (1–30, 30 fps) | Estudo de animação R6-like |
| `aether_forge_blender_teste.blend` | Cena completa com os modelos e a iluminação do preview v2 | Reabrir no Blender GUI |
| `cristal_eter_instavel.glb` | Candidato `CristalEterInstavel` (1.520 triângulos, 828 vértices, 6 materiais, 11,0×11,0×7,95 studs, base em Z=0, pivô em (0,0), UVMap) | Import em sandbox / evento Santuário de Éter |
| `cristal_eter_instavel.fbx` | Mesmo candidato em FBX 7400 (-Z Forward, Y Up) | Import no Roblox Studio |
| `cristal_eter_instavel.blend` | Cena isolada do candidato | Reabrir no Blender GUI |

Os previews renderizados ficam fora do repositório em `debug_screenshots/tooling/` (`blender_test_render_v2.png`, `blender_closeup_mao_v2.png`, `blender_cristal_instavel_v1.png`) e os resumos técnicos em `blender_resumo.json` e `blender_cristal_instavel_resumo.json`.

Nenhum modelo foi importado no Studio nesta rodada; o `CristalEterInstavel` está com status `candidato_pronto_para_sandbox`.

Guia completo: `docs/tooling/pipeline-blender.md`.
