# assets/blender_src — saidas do pipeline Blender

Os binarios gerados aqui (`.fbx`, `.glb`, `.blend`, `.blend1`) sao **locais e ignorados pelo Git** (ver `.gitignore`). Este README fica versionado.

## Regenerar

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_artefatos.py
```

## Arquivos gerados

| Arquivo | Conteudo | Uso |
|---|---|---|
| `minicristal_eter.glb` | Minicristal de Eter low-poly (336 triangulos, base em Z=0) | Import rapido / preview |
| `minicristal_eter.fbx` | Mesmo asset em FBX 7400 (-Z Forward, Y Up) | Import no Roblox Studio |
| `minerador_teste.fbx` | Rig blocky + malha `MineradorCorpo` com takes `idle` e `minerar` (30 frames, 30 fps) | Estudo de animacao R6-like |
| `aether_forge_blender_teste.blend` | Cena completa com os dois modelos e a luz do preview | Reabrir no Blender GUI |

O preview renderizado fica fora do repositorio em `debug_screenshots/tooling/blender_test_render.png` e o resumo tecnico em `debug_screenshots/tooling/blender_resumo.json`.

Guia completo: `docs/tooling/pipeline-blender.md`.
