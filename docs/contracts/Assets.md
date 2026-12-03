# Contrato — Assets 3D

> Pasta: `assets/models/`. Todo asset precisa de FBX + preview PNG + ficha abaixo.

## Ficha obrigatória

| Campo | Regra |
|---|---|
| Nome | PascalCase, sem acento |
| Escala | metros (1 unidade = 1 m); 1 stud ≈ 0,28 m |
| Pivô | base (`Z = 0`) para props; grip para ferramentas |
| Frente | **-Y** |
| Materiais | Principled BSDF; cor sólida por material |
| Triângulos | dentro do budget da categoria |
| CollisionFidelity | `Box` para props |
| Export | `global_scale=0.01`, `apply_unit_scale=True`, `bake_space_transform=True` |

## Inventário atual

| Asset | Arquivo | Triângulos | Dimensões | Pivô | Status |
|---|---|---|---:|---|---|
| Forja Central | `ForjaCentral.fbx` | a medir | a medir | a medir | exportado, **não usado no jogo** |
| Picareta Etérea | `AetherPickaxe.fbx` | a medir | a medir | a medir | exportado, **não usado no jogo** |
| Bigorna Rúnica | `RunicAnvil.fbx` | a medir | a medir | a medir | exportado, **não usado no jogo** |

> O mapa atual é 100% procedural (`WorldBuilder` + `ModelFactory`). Os FBX existem, mas o Studio MCP não tem importador FBX; a integração exige upload como `MeshPart` ou Asset ID.

## Budgets

| Categoria | Triângulos |
|---|---:|
| Moeda/Gema | 100–400 |
| Ovo | 200–800 |
| Pet | 300–1.200 |
| Máquina/Coletor | 800–3.000 |
| Portal | 1.500–4.000 |
| Estrutura/Ilha | ≤ 8.000 |
| Limite duro por MeshPart | 10.000 |

## Regras no Roblox

- `Anchored = true`, `CanCollide` só onde o jogador pisa/bate.
- Decoração: `CanQuery = false`, `CanTouch = false`.
- `CollisionFidelity = Box`; `RenderFidelity = Automatic`.
- Materiais compartilhados entre pets; limite de pets visíveis; `StreamingEnabled`.
- PBR só via `SurfaceAppearance` (512/1024) em assets hero. Pets usam cor sólida.

## Checklist de aceite

1. FBX abre no Blender sem transform pendente.
2. Triângulos dentro do budget.
3. Escala confere ao lado de um R15 (1,75 m).
4. Pivô na base/grip e frente -Y.
5. Preview PNG legível em `assets/models/`.
6. Ficha preenchida neste contrato.
