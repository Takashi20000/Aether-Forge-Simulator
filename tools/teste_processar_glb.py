"""Gera um GLB sintetico para provar a limpeza do processar_glb.py.

Cena montada de proposito com tudo que o limpador deve tirar:
  * Asset: cubo subdividido (o "corpo" que precisa sobreviver).
  * Placa de fundo: chapa fina e grande com MAIS triangulos que o corpo
    (era o caso que a regra antiga deixava passar).
  * Micro-ruido: lasca de 2 triangulos solta ao lado.
  * Extras de export: camera, luz e empty (Meshy/TripoSR costumam mandar).

Uso:
    blender --background --python tools/teste_processar_glb.py -- <pasta_saida>
"""

from __future__ import annotations

import sys
from pathlib import Path

import bpy


def saida_do_argumento() -> Path:
    argumentos = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if not argumentos:
        raise SystemExit("informe a pasta de saida apos --")
    destino = Path(argumentos[0]).resolve()
    destino.mkdir(parents=True, exist_ok=True)
    return destino


def cubo(
    nome: str, local: tuple[float, float, float], tamanho: float
) -> bpy.types.Object:
    """Cubo com uma subdivisao para nao ser confundido com micro-ruido."""
    bpy.ops.mesh.primitive_cube_add(size=tamanho, location=local)
    obj = bpy.context.active_object
    obj.name = nome
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.subdivide(number_cuts=1)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def main() -> None:
    destino = saida_do_argumento()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Corpo principal: cubo 2x2x2 = 24 triangulos depois da subdivisao.
    corpo = cubo("Corpo", (0.0, 0.0, 1.0), 2.0)
    for face in corpo.data.polygons:
        face.material_index = 0

    # Placa de fundo: 20x20 e 0.02 de espessura, subdividida (mais tris que o corpo).
    bpy.ops.mesh.primitive_plane_add(size=20.0, location=(0.0, 0.0, -0.4))
    placa = bpy.context.active_object
    placa.name = "PlacaFundo"
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.subdivide(number_cuts=5)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.extrude_region_move(TRANSFORM_OT_translate={"value": (0, 0, 0.02)})
    bpy.ops.object.mode_set(mode="OBJECT")

    # Micro-ruido: uma lasca de 2 triangulos solta perto do corpo.
    bpy.ops.mesh.primitive_plane_add(size=0.05, location=(3.0, 3.0, 1.0))
    bpy.context.active_object.name = "Lasca"

    # Extras que o export costuma arrastar junto.
    bpy.ops.object.camera_add(location=(6.0, -6.0, 6.0))
    bpy.ops.object.light_add(type="SUN", location=(4.0, 4.0, 8.0))
    bpy.ops.object.empty_add(location=(0.0, 0.0, 0.0))

    arquivo = destino / "TesteSintetico.glb"
    bpy.ops.export_scene.gltf(filepath=str(arquivo), export_format="GLB")
    print(f"[teste] bruto: {arquivo}")


if __name__ == "__main__":
    main()
