"""Gera o Cristal de Eter Instavel (low-poly) e a imagem de validacao Gate 1.

Uso:
  blender --background --python tools/blender/gerar_cristal_eter.py

Saidas:
  assets/models/cristal_eter/cristal_eter.fbx
  assets/models/cristal_eter/validacao_gate1.png
  assets/models/cristal_eter/preview_3d.png

Convencoes do projeto: 1 unidade = 1 m, pivo na base (Z=0), frente em -Y.
"""

import json
import math
import os
import sys

import bpy
from mathutils import Vector

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SAIDA = os.path.join(RAIZ, "assets", "models", "cristal_eter")
os.makedirs(SAIDA, exist_ok=True)


def limpar_cena():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for bloco in (
        bpy.data.meshes,
        bpy.data.materials,
        bpy.data.cameras,
        bpy.data.lights,
    ):
        for item in list(bloco):
            if item.users == 0:
                bloco.remove(item)


def material(nome, cor, rugosidade=0.7, metalico=0.0, emissao=None, forca=0.0):
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*cor, 1.0)
    bsdf.inputs["Roughness"].default_value = rugosidade
    bsdf.inputs["Metallic"].default_value = metalico
    if emissao:
        bsdf.inputs["Emission Color"].default_value = (*emissao, 1.0)
        bsdf.inputs["Emission Strength"].default_value = forca
    return mat


def aplicar(obj, mat):
    obj.data.materials.append(mat)
    for face in obj.data.polygons:
        face.use_smooth = False


def prisma_hex(nome, raio, altura, z, mat, lados=6, topo=1.0):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=lados, radius=raio, depth=altura, location=(0, 0, z)
    )
    obj = bpy.context.object
    obj.name = nome
    if topo != 1.0:
        for v in obj.data.vertices:
            if v.co.z > 0:
                v.co.x *= topo
                v.co.y *= topo
    aplicar(obj, mat)
    return obj


def bipiramide(nome, raio, z_base, z_meio, z_topo, mat, lados=6, torcao=0.0):
    """Cristal hexagonal pontudo, pivo local na base."""
    verts = []
    for i in range(lados):
        ang = (i / lados) * math.tau + torcao
        verts.append((math.cos(ang) * raio, math.sin(ang) * raio, z_meio - z_base))
    verts.append((0.0, 0.0, 0.0))
    verts.append((0.0, 0.0, z_topo - z_base))

    faces = []
    for i in range(lados):
        j = (i + 1) % lados
        faces.append((i, j, lados + 1))
        faces.append((j, i, lados))

    mesh = bpy.data.meshes.new(nome)
    mesh.from_pydata(verts, [], faces)
    mesh.validate()
    obj = bpy.data.objects.new(nome, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location.z = z_base
    aplicar(obj, mat)
    return obj


def anel(nome, raio_maior, raio_menor, z, mat, inclinacao=0.0, giro=0.0, segmentos=16):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=raio_maior,
        minor_radius=raio_menor,
        major_segments=segmentos,
        minor_segments=4,
        location=(0, 0, z),
    )
    obj = bpy.context.object
    obj.name = nome
    obj.rotation_euler = (inclinacao, giro, 0.0)
    aplicar(obj, mat)
    return obj


def runa(nome, angulo, raio, z, mat):
    bpy.ops.mesh.primitive_cube_add(
        size=1, location=(math.cos(angulo) * raio, math.sin(angulo) * raio, z)
    )
    obj = bpy.context.object
    obj.name = nome
    obj.scale = (0.035, 0.13, 0.10)
    obj.rotation_euler = (0, 0, 0)
    # A face externa acompanha o angulo: eixo X local aponta para fora.
    obj.rotation_euler = (0.0, 0.0, 0.0)
    obj.rotation_euler.rotate_axis("Z", angulo)
    aplicar(obj, mat)
    return obj


def juntar(objetos, nome):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objetos:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objetos[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = nome
    # Normais para fora: as duas familias de faces do bipiramide nascem com giros opostos.
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    # Pivo no centro da base (Z=0), sem deslocar a geometria no mundo.
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return obj


def contar_triangulos(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def montar():
    limpar_cena()

    pedra = material("Pedra_Eter", (0.085, 0.095, 0.14), rugosidade=0.85)
    cristal = material(
        "Cristal_Eter",
        (0.05, 0.35, 0.40),
        rugosidade=0.22,
        emissao=(0.06, 0.55, 0.62),
        forca=0.9,
    )
    runa_mat = material(
        "Runa_Eter",
        (0.22, 0.06, 0.32),
        rugosidade=0.35,
        emissao=(0.45, 0.12, 0.95),
        forca=1.6,
    )
    nucleo_mat = material(
        "Nucleo_Eter",
        (0.6, 0.95, 1.0),
        rugosidade=0.2,
        emissao=(0.55, 0.95, 1.0),
        forca=3.0,
    )

    pecas = []
    # Base em dois degraus + 3 runas viradas para fora.
    pecas.append(prisma_hex("BaseEter", 1.05, 0.20, 0.10, pedra, topo=1.06))
    pecas.append(prisma_hex("BaseEterTopo", 0.86, 0.12, 0.26, pedra, topo=0.96))
    # Anel runico rente ao topo do pedestal (leitura limpa em qualquer angulo).
    pecas.append(anel("AnelPedestal", 0.94, 0.022, 0.335, runa_mat, segmentos=24))

    # Cristal central: 1,95 m de altura sobre a base.
    pecas.append(
        bipiramide(
            "CristalCentral",
            0.46,
            0.32,
            1.20,
            2.05,
            cristal,
            lados=6,
            torcao=math.radians(30),
        )
    )
    # Quatro estilhacos inclinados em volta.
    for i in range(4):
        ang = (i / 4) * math.tau + math.radians(45)
        shard = bipiramide(
            "Estilhaco" + str(i + 1),
            0.16,
            0.32,
            0.62,
            1.05,
            cristal,
            lados=5,
            torcao=ang,
        )
        shard.location.x = math.cos(ang) * 0.52
        shard.location.y = math.sin(ang) * 0.52
        shard.rotation_euler = (
            math.radians(14) * math.cos(ang),
            math.radians(14) * math.sin(ang),
            ang,
        )
        pecas.append(shard)

    # Dois aneis runicos flutuantes (contraste violeta).
    pecas.append(
        anel(
            "AnelEter1",
            0.62,
            0.035,
            1.52,
            runa_mat,
            inclinacao=math.radians(8),
            giro=math.radians(12),
        )
    )
    pecas.append(
        anel(
            "AnelEter2",
            0.50,
            0.028,
            0.86,
            runa_mat,
            inclinacao=math.radians(-10),
            giro=math.radians(35),
        )
    )

    # Nucleo flutuante entre os aneis.
    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=1, radius=0.13, location=(0, 0, 1.28)
    )
    nucleo = bpy.context.object
    nucleo.name = "NucleoEter"
    aplicar(nucleo, nucleo_mat)
    pecas.append(nucleo)

    obj = juntar(pecas, "CristalEterInstavel")
    return obj


def cena_render(largura, altura, caminho, referencia=False):
    cena = bpy.context.scene
    cena.render.resolution_x = largura
    cena.render.resolution_y = altura
    cena.render.resolution_percentage = 100
    cena.render.film_transparent = False
    cena.view_settings.exposure = -0.45
    cena.render.image_settings.file_format = "PNG"
    cena.render.filepath = caminho

    # Fundo de estudio escuro com leve gradiente.
    mundo = cena.world or bpy.data.worlds.new("Mundo")
    cena.world = mundo
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes.get("Background")
    fundo.inputs["Color"].default_value = (0.012, 0.016, 0.028, 1.0)
    fundo.inputs["Strength"].default_value = 0.6

    # Piso fosco para leitura de escala e contato.
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0))
    piso = bpy.context.object
    piso.name = "PisoValidacao"
    mat_piso = material("PisoValidacao", (0.03, 0.035, 0.05), rugosidade=0.9)
    aplicar(piso, mat_piso)

    # Referencia humana de 1,75 m (so na validacao).
    if referencia:
        bpy.ops.mesh.primitive_uv_sphere_add(
            segments=12, ring_count=8, radius=0.26, location=(2.05, 0.4, 1.45)
        )
        cabeca = bpy.context.object
        aplicar(cabeca, material("RefHumano", (0.35, 0.36, 0.40), rugosidade=0.9))
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=10, radius=0.22, depth=0.95, location=(2.05, 0.4, 0.86)
        )
        corpo = bpy.context.object
        aplicar(corpo, bpy.data.materials["RefHumano"])
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=8, radius=0.09, depth=0.42, location=(2.05, 0.4, 0.21)
        )
        pernas = bpy.context.object
        aplicar(pernas, bpy.data.materials["RefHumano"])

    # Camera 3/4 frontal (frente -Y), levemente acima do centro.
    bpy.ops.object.camera_add(location=(4.3, -6.4, 2.9))
    cam = bpy.context.object
    alvo = Vector((0, 0, 1.05))
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 52
    cena.camera = cam

    # Key, fill e rim.
    bpy.ops.object.light_add(type="AREA", location=(2.6, -3.4, 4.2))
    key = bpy.context.object
    key.data.energy = 230
    key.data.size = 3.2
    key.data.color = (0.75, 0.95, 1.0)
    key.rotation_euler = (
        (Vector((0, 0, 1.2)) - key.location).to_track_quat("-Z", "Y").to_euler()
    )

    bpy.ops.object.light_add(type="AREA", location=(-3.4, -1.6, 2.2))
    fill = bpy.context.object
    fill.data.energy = 80
    fill.data.size = 4.0
    fill.data.color = (0.55, 0.45, 1.0)
    fill.rotation_euler = (
        (Vector((0, 0, 1.0)) - fill.location).to_track_quat("-Z", "Y").to_euler()
    )

    bpy.ops.object.light_add(type="AREA", location=(-0.8, 3.6, 3.4))
    rim = bpy.context.object
    rim.data.energy = 190
    rim.data.size = 2.4
    rim.data.color = (0.45, 1.0, 0.9)
    rim.rotation_euler = (
        (Vector((0, 0, 1.4)) - rim.location).to_track_quat("-Z", "Y").to_euler()
    )

    motores = [
        e.identifier
        for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items
    ]
    if "BLENDER_EEVEE_NEXT" in motores:
        cena.render.engine = "BLENDER_EEVEE_NEXT"
    elif "BLENDER_EEVEE" in motores:
        cena.render.engine = "BLENDER_EEVEE"
    else:
        cena.render.engine = "CYCLES"
        cena.cycles.samples = 64
    if hasattr(cena, "eevee"):
        try:
            cena.eevee.taa_render_samples = 64
        except Exception:
            pass

    bpy.ops.render.render(write_still=True)


def main():
    obj = montar()
    bpy.context.view_layer.update()

    dims = obj.dimensions
    tris = contar_triangulos(obj)
    bbox_min = [min(v.co[i] for v in obj.data.vertices) for i in range(3)]
    bbox_max = [max(v.co[i] for v in obj.data.vertices) for i in range(3)]

    cena_render(1280, 720, os.path.join(SAIDA, "validacao_gate1.png"), referencia=True)

    # Converte a referencia/piso em colecao separada antes de exportar: so o cristal vai no FBX.
    for nome in ("PisoValidacao", "RefHumano"):
        if nome in bpy.data.objects:
            bpy.data.objects.remove(bpy.data.objects[nome], do_unlink=True)
    # Remove tambem os objetos auxiliares de camera/luz do FBX.
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj

    caminho_fbx = os.path.join(SAIDA, "cristal_eter.fbx")
    bpy.ops.export_scene.fbx(
        filepath=caminho_fbx,
        use_selection=True,
        global_scale=0.01,
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_ALL",
        bake_space_transform=True,
        object_types={"MESH"},
        mesh_smooth_type="FACE",
        add_leaf_bones=False,
    )

    # Preview limpo para o handoff (sem a referencia humana).
    cena_render(1280, 720, os.path.join(SAIDA, "preview_3d.png"))

    dados = {
        "objeto": obj.name,
        "triangulos": tris,
        "vertices": len(obj.data.vertices),
        "dimensoes_m": [round(d, 4) for d in dims],
        "bbox_min": [round(v, 4) for v in bbox_min],
        "bbox_max": [round(v, 4) for v in bbox_max],
        "pivo": [round(v, 4) for v in obj.location],
        "fbx": caminho_fbx,
    }
    print("METRICAS_ETER " + json.dumps(dados))


if __name__ == "__main__":
    main()
