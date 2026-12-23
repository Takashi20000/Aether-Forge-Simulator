# assets/blender_src — saídas do pipeline Blender

Os binários gerados aqui (`.fbx`, `.glb`, `.blend`, `.blend1`) são **locais e ignorados pelo Git** (ver `.gitignore`). Este README fica versionado.

## Regenerar

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_artefatos.py
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python tools/blender_pipeline/gerar_cristal_eter_instavel.py
```

## Arquivos gerados (v4 + CristalEterInstavel v3.1 — 23/12/2026)

| Arquivo                            | Conteúdo                                                                                                                                                                                                                                                                                                       | Uso                                               |
| ---------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| `minicristal_eter.glb`             | Minicristal de Éter low-poly (744 triângulos, 7 materiais, base em Z=0, 2,53×2,53×2,54 m = 9,05×9,05×9,07 studs)                                                                                                                                                                                               | Referência / preview                              |
| `minicristal_eter.fbx`             | Mesmo asset em FBX 7400 (-Z Forward, Y Up)                                                                                                                                                                                                                                                                     | Import no Roblox Studio                           |
| `minerador_teste.fbx`              | Rig de 9 ossos (`Root, Torso, Head, Arm_L, Hand_L, Arm_R, Hand_R, Leg_L, Leg_R`) + malha `MineradorCorpo` **v4** (1.500 triângulos, `idle`/`minerar` 1–30 @ 30 fps), picareta presa a `Hand_R` com 2 mm de folga da palma e 4 dedos arredondados (bevel 10 mm, 2 segmentos; folga validada de 2 mm até o cabo) | Estudo de animação R6-like                        |
| `aether_forge_blender_teste.blend` | Cena completa com os modelos e a iluminação do preview v4 (147.673 B)                                                                                                                                                                                                                                          | Reabrir no Blender GUI                            |
| `cristal_eter_instavel.glb`        | `CristalEterInstavel` v3.1 (1.170 triângulos, 659 vértices, 6 materiais, 4,099×4,009×3,229 m = 14,64×14,32×11,53 studs, base Z=0, pivô (0,0), UVMap 2.658 loops, 95.440 B)                                                                                                                                     | Candidato para sandbox / evento Santuário de Éter |
| `cristal_eter_instavel.fbx`        | Mesmo candidato v3.1 em FBX 7400 (-Z Forward, Y Up), 59.100 B                                                                                                                                                                                                                                                  | Import no Roblox Studio                           |
| `cristal_eter_instavel.blend`      | Cena isolada do candidato v3.1, 127.909 B                                                                                                                                                                                                                                                                      | Reabrir no Blender GUI                            |

**Prova geométrica v3.1:** `_analisar_folga_anel` recorta os triângulos dos obstáculos na faixa inclinada do anel e exige folga positiva antes de exportar/renderizar (`RuntimeError` se ≤ 0). Medido: `raio_interno_anel=2,0128 m`, `raio_interno_runas=1,9520 m`, maior obstáculo `1,8185 m`, **folga mínima `0,1335 m`** (crítico `EspigaoEter4`), status `candidato_pronto_para_sandbox`.

**Prova geométrica v4 da luva:** `validar_folga_luva_cabo(partes)` em `gerar_artefatos.py` mede os vértices no mundo e exige folga mínima de 1,5 mm entre o verso de cada `LuvaDedo1..4` e a frente do `CaboPicareta` antes de juntar a malha; medido **0,002 m nos 4 dedos**, sem clipping. O bevel dos dedos subiu para 10 mm em 2 segmentos (+256 triângulos; total 1.500), com ganho visual conferido em 3 ângulos.

Previews renderizados (fora do Git, em `debug_screenshots/tooling/`): `blender_test_render_v3.png`, `blender_closeup_mao_v4_frente.png` / `_lado.png` / `_traseiro.png` (v4; os antigos `blender_closeup_mao_v3.png` / `_alt.png` ficam como histórico local), `blender_cristal_instavel_v3_1.png` (frente), `_alt.png` (trás), `_lado.png`, `_topo.png` e `_comparativo.png` (com `MinicristalEter` e `MineradorCorpo`); resumos técnicos em `blender_resumo.json` e `blender_cristal_instavel_resumo.json`.

Nenhum modelo foi importado no Studio nesta rodada; o `CristalEterInstavel` v3.1 está com status `candidato_pronto_para_sandbox`.

Guias completos: `docs/tooling/pipeline-blender.md` (seção 7: checklist de importação com `ScaleUnit`, `Anchored`, `CollisionFidelity`, `Neon`, `PivotOffset` e nomes) e `docs/tooling/pipeline-hibrido-meshy.md` (`limpar_meshy.py` para malhas Meshy, 1 unidade = 1 stud).
