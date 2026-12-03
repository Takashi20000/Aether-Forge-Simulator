---
name: Blender Low-Poly PBR
description: Pipeline métrico de modelagem low-poly, materiais Principled BSDF, export FBX e budgets para Roblox
---

# Blender low-poly para Roblox

Use este skill antes de modelar, exportar ou revisar qualquer asset 3D.

## Escala

- Cena em metros: **1 unidade = 1 m**.
- **1 stud ≈ 0.28 m**. Um personagem R15 tem ~1,75 m (~6,25 studs).
- Uma porta de 7 studs ≈ 1,96 m.
- Sempre aplique escala/rotação (`Ctrl+A`) antes de exportar.

## Modelagem

1. Limpe a cena (Cube, Camera, Light) e comece do zero.
2. Low-poly com flat shading e sharp edges; sem subdivision surface no export.
3. `bmesh.ops.remove_doubles` (merge por distância) e `recalc_face_normals`.
4. Pivô na base (`Z = 0`) para props; no grip para ferramentas.
5. Frente do asset em **-Y**.

## Materiais

- Use **Principled BSDF** e ajuste os inputs do nó (nunca `material.diffuse_color` para o asset final).
- Roughness 0,6–0,85 para pedra/madeira; Metallic 0,8–1,0 só em metal real.
- Uma cor sólida por material; sem texturas para pets e moedas.
- PBR real no Roblox vem por `SurfaceAppearance` (Color/Normal/Roughness/Metalness), não pelo FBX.

## Budgets

| Asset | Triângulos |
|---|---:|
| Moeda/Gema | 100–400 |
| Ovo | 200–800 |
| Pet | 300–1.200 |
| Máquina/Coletor | 800–3.000 |
| Portal | 1.500–4.000 |
| Estrutura/Ilha | ≤ 8.000 |
| Limite duro por MeshPart | 10.000 |

## Export FBX

```python
bpy.ops.export_scene.fbx(
    filepath=filepath,
    use_selection=True,
    global_scale=0.01,
    apply_unit_scale=True,
    apply_scale_options='FBX_SCALE_ALL',
    bake_space_transform=True,
    object_types={'MESH'},
    mesh_smooth_type='FACE',
    add_leaf_bones=False,
)
```

`global_scale=0.01` converte centímetros do FBX para metros do Roblox.

## Validação antes de entregar

1. `look` / screenshot do asset isolado e em escala ao lado de uma referência.
2. Contagem de triângulos dentro do budget.
3. Pivô e frente conferidos.
4. FBX + preview PNG em `assets/models/`.
5. Registrar no handoff: nome, triângulos, dimensões em metros, pivô, materiais.

## No Roblox

- `MeshPart.CollisionFidelity = Box` para props; `CanQuery=false`/`CanTouch=false` em decoração.
- `Anchored = true`, `RenderFidelity = Automatic`.
- Materiais compartilhados entre pets; limite de pets visíveis; `StreamingEnabled`.
- FBX não carrega PBR: use `SurfaceAppearance` só em assets hero (512/1024).
