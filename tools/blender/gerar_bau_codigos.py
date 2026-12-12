"""Gera o Bau de Codigos & Premios (low-poly) e a imagem de validacao Gate 1.

Uso:
  blender --background --python tools/blender/gerar_bau_codigos.py

Saidas:
  assets/models/v230_bau_codigos/bau_codigos.fbx
  assets/models/v230_bau_codigos/validacao_gate1.png
  assets/models/v230_bau_codigos/preview_3d.png

Convencoes do projeto: 1 unidade = 1 m, pivo na base (Z=0), frente em -Y.
"""

import json
import math
import os

import bpy
from mathutils import Vector

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SAIDA = os.path.join(RAIZ, "assets", "models", "v230_bau_codigos")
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


def material(nome, cor, rugosidade=0.65, metalico=0.0, emissao=None, forca=0.0):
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


def cubo(nome, tamanho, local, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=local)
    obj = bpy.context.active_object
    obj.name = nome
    obj.scale = (tamanho[0], tamanho[1], tamanho[2])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    aplicar(obj, mat)
    return obj


def cilindro(nome, raio, altura, local, mat, lados=12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=lados, radius=raio, depth=altura, location=local, rotation=rot
    )
    obj = bpy.context.active_object
    obj.name = nome
    aplicar(obj, mat)
    return obj


def cone(nome, raio, altura, local, mat, lados=6, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(
        vertices=lados,
        radius1=raio,
        radius2=0,
        depth=altura,
        location=local,
        rotation=rot,
    )
    obj = bpy.context.active_object
    obj.name = nome
    aplicar(obj, mat)
    return obj


def texto(nome, corpo, local, mat, tamanho=0.5):
    bpy.ops.object.text_add(location=local)
    obj = bpy.context.active_object
    obj.name = nome
    obj.data.body = corpo
    obj.data.size = tamanho
    obj.data.extrude = 0.02
    obj.data.align_x = "CENTER"
    obj.rotation_euler = (math.radians(90), 0, 0)
    aplicar(obj, mat)
    return obj


def montar():
    ouro = material("OuroBau", (0.98, 0.68, 0.12), rugosidade=0.32, metalico=0.55)
    ouro_escuro = material(
        "OuroEscuro", (0.7, 0.44, 0.08), rugosidade=0.38, metalico=0.5
    )
    vermelho = material("VermelhoBau", (0.78, 0.08, 0.14), rugosidade=0.5)
    vermelho_escuro = material("VermelhoEscuro", (0.5, 0.08, 0.12), rugosidade=0.6)
    ciano = material(
        "CianoRuna",
        (0.02, 0.55, 0.75),
        rugosidade=0.3,
        emissao=(0.05, 0.8, 1.0),
        forca=0.7,
    )
    pedra = material("PedraBau", (0.22, 0.24, 0.32), rugosidade=0.9)

    partes = []
    # Base de pedra e corpo vermelho.
    partes.append(cubo("Base", (4.4, 3.2, 0.35), (0, 0, 0.175), pedra))
    partes.append(cubo("Corpo", (3.8, 2.6, 1.5), (0, 0, 1.05), vermelho))
    # Tampa arredondada: cilindro deitado no eixo X.
    partes.append(
        cilindro(
            "Tampa",
            0.72,
            3.95,
            (0, 0, 1.88),
            ouro,
            lados=14,
            rot=(0, math.radians(90), 0),
        )
    )
    # Faixas douradas verticais e travessa.
    for x in (-1.35, 1.35):
        partes.append(cubo("Faixa" + str(x), (0.34, 2.66, 1.56), (x, 0, 1.05), ouro))
    partes.append(cubo("Travessa", (3.86, 2.64, 0.26), (0, 0, 1.78), ouro_escuro))
    # Fecho ciano (frente = -Y).
    partes.append(cubo("PlacaFecho", (0.9, 0.16, 0.86), (0, -1.34, 1.28), ouro_escuro))
    partes.append(
        cilindro(
            "NucleoFecho",
            0.3,
            0.2,
            (0, -1.45, 1.28),
            ciano,
            lados=10,
            rot=(math.radians(90), 0, 0),
        )
    )
    # Pés.
    for x in (-1.6, 1.6):
        for y in (-1.05, 1.05):
            partes.append(cubo("Pe", (0.5, 0.5, 0.28), (x, y, 0.14), ouro_escuro))
    # Moedas espalhadas.
    for i in range(10):
        ang = (i / 10.0) * math.pi * 2
        raio = 2.9 + (i % 3) * 0.3
        partes.append(
            cilindro(
                "Moeda" + str(i),
                0.34,
                0.1,
                (math.cos(ang) * raio, math.sin(ang) * raio * 0.72, 0.4),
                ouro,
                lados=10,
            )
        )
    # Cristais ciano laterais.
    for lado in (-1, 1):
        partes.append(
            cone(
                "Cristal" + str(lado),
                0.32,
                1.5,
                (lado * 2.45, 0.95, 0.95),
                ciano,
                lados=5,
                rot=(0, math.radians(lado * 12), 0),
            )
        )
        partes.append(
            cone(
                "CristalPequeno" + str(lado),
                0.2,
                0.95,
                (lado * 2.05, 1.35, 0.65),
                ciano,
                lados=5,
                rot=(0, math.radians(-lado * 18), 0),
            )
        )

    # Une tudo em um único mesh com pivô na base.
    bpy.ops.object.select_all(action="DESELECT")
    for p in partes:
        p.select_set(True)
    bpy.context.view_layer.objects.active = partes[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = "BauCodigos"
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return obj


def contar_triangulos(obj):
    malha = obj.data
    malha.calc_loop_triangles()
    return len(malha.loop_triangles)


def cena_render(largura, altura, caminho, referencia=False):
    cena = bpy.context.scene
    cena.render.resolution_x = largura
    cena.render.resolution_y = altura
    cena.render.resolution_percentage = 100
    cena.render.film_transparent = False
    cena.view_settings.exposure = 0.0
    cena.view_settings.view_transform = "Standard"
    cena.view_settings.look = "None"
    cena.render.image_settings.file_format = "PNG"
    cena.render.filepath = caminho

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

    # Mundo claro de estúdio.
    mundo = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
    cena.world = mundo
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes.get("Background")
    fundo.inputs["Color"].default_value = (0.72, 0.79, 0.9, 1)
    fundo.inputs["Strength"].default_value = 1.0

    # Piso e referência humana de 1,75 m.
    piso = bpy.data.objects.get("PisoValidacao")
    if not piso:
        mat_piso = material("PisoMat", (0.82, 0.85, 0.9), rugosidade=0.9)
        piso = cubo("PisoValidacao", (14, 14, 0.1), (0, 0, -0.05), mat_piso)

    ref = bpy.data.objects.get("RefHumano")
    if referencia and not ref:
        mat_ref = material("RefMat", (0.18, 0.21, 0.28), rugosidade=0.85)
        corpo = cubo("RefHumano", (0.42, 0.24, 1.2), (-4.0, -3.4, 0.75), mat_ref)
        cabeca = cilindro("RefCabeca", 0.17, 0.3, (-4.0, -3.4, 1.53), mat_ref, lados=10)
        pernas = cubo("RefPernas", (0.36, 0.22, 0.62), (-4.0, -3.4, 0.31), mat_ref)
        bpy.ops.object.select_all(action="DESELECT")
        corpo.select_set(True)
        cabeca.select_set(True)
        pernas.select_set(True)
        bpy.context.view_layer.objects.active = corpo
        bpy.ops.object.join()
        ref = bpy.context.active_object
        ref.name = "RefHumano"
    elif ref:
        ref.hide_render = not referencia

    # Câmera.
    cam = bpy.data.objects.get("CamVal")
    if not cam:
        bpy.ops.object.camera_add(location=(8.5, -10.5, 4.6))
        cam = bpy.context.active_object
        cam.name = "CamVal"
        cena.camera = cam
    alvo = Vector((0, 0, 1.35))
    direcao = alvo - cam.location
    cam.rotation_euler = direcao.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 32

    # Luzes.
    if "SolVal" not in bpy.data.objects:
        bpy.ops.object.light_add(type="SUN", location=(5, -4, 9))
        sol = bpy.context.active_object
        sol.name = "SolVal"
        sol.data.energy = 3.4
        sol.rotation_euler = (math.radians(48), math.radians(12), math.radians(30))
    if "AreaVal" not in bpy.data.objects:
        bpy.ops.object.light_add(type="AREA", location=(-6, -6, 5))
        area = bpy.context.active_object
        area.name = "AreaVal"
        area.data.energy = 900
        area.data.size = 7
        area.rotation_euler = (math.radians(55), 0, math.radians(-40))

    bpy.ops.render.render(write_still=True)


def main():
    limpar_cena()
    obj = montar()
    bpy.context.view_layer.update()

    dims = obj.dimensions
    tris = contar_triangulos(obj)
    bbox_min = [min(v.co[i] for v in obj.data.vertices) for i in range(3)]
    bbox_max = [max(v.co[i] for v in obj.data.vertices) for i in range(3)]

    cena_render(1280, 720, os.path.join(SAIDA, "validacao_gate1.png"), referencia=True)

    for nome in ("PisoValidacao", "RefHumano", "SolVal", "AreaVal", "CamVal"):
        if nome in bpy.data.objects:
            bpy.data.objects.remove(bpy.data.objects[nome], do_unlink=True)

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj

    caminho_fbx = os.path.join(SAIDA, "bau_codigos.fbx")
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

    cena_render(1280, 720, os.path.join(SAIDA, "preview_3d.png"))

    dados = {
        "objeto": obj.name,
        "triangulos": tris,
        "vertices": len(obj.data.vertices),
        "dimensoes_m": [round(d, 3) for d in dims],
        "bbox_min": [round(v, 3) for v in bbox_min],
        "bbox_max": [round(v, 3) for v in bbox_max],
        "pivo": [round(v, 4) for v in obj.location],
        "fbx": caminho_fbx,
    }
    print("METRICAS_BAU " + json.dumps(dados))


if __name__ == "__main__":
    main()
