"""Renderiza key art (1920x1080) e icone (512x512) do Cristal de Eter.

Uso: blender --background --python tools/blender/render_marketing.py
Reaproveita o modelo de gerar_cristal_eter.py para manter o asset unico.
"""

import importlib.util
import os
import sys

import bpy
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
SAIDA = os.path.join(RAIZ, "assets", "marketing")


def carregar_gerador():
    caminho = os.path.join(AQUI, "gerar_cristal_eter.py")
    spec = importlib.util.spec_from_file_location("gerador_cristal", caminho)
    modulo = importlib.util.module_from_spec(spec)
    sys.modules["gerador_cristal"] = modulo
    spec.loader.exec_module(modulo)
    return modulo


def material(nome, cor, rugosidade=0.7, emissao=None, forca=0.0):
    mat = bpy.data.materials.get(nome)
    if mat:
        return mat
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*cor, 1.0)
    bsdf.inputs["Roughness"].default_value = rugosidade
    if emissao is not None:
        bsdf.inputs["Emission Color"].default_value = (*emissao, 1.0)
        bsdf.inputs["Emission Strength"].default_value = forca
    return mat


def limpar_auxiliares():
    """Remove piso, camera e luzes para o proximo render comecar limpo."""
    for obj in list(bpy.data.objects):
        if obj.type in {"CAMERA", "LIGHT"} or obj.name.startswith("PisoMarketing"):
            bpy.data.objects.remove(obj, do_unlink=True)


def cena(largura, altura, caminho, camera_pos, alvo, lens):
    cena_atual = bpy.context.scene
    cena_atual.render.resolution_x = largura
    cena_atual.render.resolution_y = altura
    cena_atual.render.resolution_percentage = 100
    cena_atual.render.film_transparent = False
    cena_atual.view_settings.exposure = -0.35
    cena_atual.render.image_settings.file_format = "PNG"
    cena_atual.render.filepath = caminho

    mundo = cena_atual.world or bpy.data.worlds.new("Mundo")
    cena_atual.world = mundo
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes.get("Background")
    fundo.inputs["Color"].default_value = (0.016, 0.022, 0.040, 1.0)
    fundo.inputs["Strength"].default_value = 0.9

    bpy.ops.mesh.primitive_plane_add(size=220, location=(0, 0, 0))
    piso = bpy.context.object
    piso.name = "PisoMarketing"
    piso.data.materials.append(
        material("PisoMarketingMat", (0.022, 0.028, 0.045), 0.92)
    )

    bpy.ops.object.camera_add(location=camera_pos)
    cam = bpy.context.object
    cam.rotation_euler = (
        (Vector(alvo) - cam.location).to_track_quat("-Z", "Y").to_euler()
    )
    cam.data.lens = lens
    cena_atual.camera = cam

    # Key teal, fill violeta e rim quente: leitura de jogo mobile.
    for pos, energia, tamanho, cor in (
        ((3.0, -4.0, 4.8), 260, 3.4, (0.70, 0.95, 1.0)),
        ((-3.6, -1.4, 2.4), 95, 4.2, (0.58, 0.44, 1.0)),
        ((-1.0, 4.2, 3.8), 210, 2.6, (0.42, 1.0, 0.88)),
    ):
        bpy.ops.object.light_add(type="AREA", location=pos)
        luz = bpy.context.object
        luz.data.energy = energia
        luz.data.size = tamanho
        luz.data.color = cor
        luz.rotation_euler = (
            (Vector((0, 0, 1.3)) - luz.location).to_track_quat("-Z", "Y").to_euler()
        )

    motores = [
        e.identifier
        for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items
    ]
    if "BLENDER_EEVEE_NEXT" in motores:
        cena_atual.render.engine = "BLENDER_EEVEE_NEXT"
    elif "BLENDER_EEVEE" in motores:
        cena_atual.render.engine = "BLENDER_EEVEE"
    else:
        cena_atual.render.engine = "CYCLES"
        cena_atual.cycles.samples = 96
    if hasattr(cena_atual, "eevee"):
        try:
            cena_atual.eevee.taa_render_samples = 96
        except Exception:
            pass

    bpy.ops.render.render(write_still=True)
    limpar_auxiliares()


def main():
    os.makedirs(SAIDA, exist_ok=True)
    gerador = carregar_gerador()
    gerador.montar()
    bpy.context.view_layer.update()

    # Reforca a emissao so no render de marketing (o FBX mantem os valores base).
    for nome, forca in (
        ("Cristal_Eter", 1.5),
        ("Runa_Eter", 2.6),
        ("Nucleo_Eter", 5.0),
    ):
        mat = bpy.data.materials.get(nome)
        if mat and mat.use_nodes:
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            if bsdf:
                bsdf.inputs["Emission Strength"].default_value = forca

    # Thumbnail 16:9: sobra espaco a esquerda para o texto da loja.
    cena(
        1920,
        1080,
        os.path.join(SAIDA, "eter_thumbnail_1920x1080.png"),
        (4.8, -7.0, 2.7),
        (0.5, 0.0, 1.10),
        58,
    )
    # Icone quadrado: enquadramento fechado no cristal.
    cena(
        512,
        512,
        os.path.join(SAIDA, "eter_icon_512.png"),
        (2.75, -4.05, 2.35),
        (0, 0, 1.05),
        62,
    )
    print("[MARKETING OK] renders em", SAIDA)


main()
