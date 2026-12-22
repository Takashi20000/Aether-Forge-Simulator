#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Prototipo low-poly do asset real 'Cristal de Eter Instavel' (SANTUARIO Z2).

Uso (headless):
    blender.exe --background --python tools/blender_pipeline/gerar_cristal_eter_instavel.py

Saidas (nao versionadas, ver .gitignore):
    assets/blender_src/cristal_eter_instavel.glb
    assets/blender_src/cristal_eter_instavel.fbx
    assets/blender_src/cristal_eter_instavel.blend
    debug_screenshots/tooling/blender_cristal_instavel_v1.png
    debug_screenshots/tooling/blender_cristal_instavel_resumo.json

Convencoes:
    - 1 unidade Blender = 1 metro; 1 stud Roblox ~= 0,28 m (studs = metros / 0,28).
    - Base exata em Z=0, pivo centralizado em (0,0,0), frente -Y.
    - Candidato para teste em sandbox no Studio; nao substitui ModelFactory/Assets3D.
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

PASTA_SCRIPT = Path(__file__).resolve().parent
if str(PASTA_SCRIPT) not in sys.path:
    sys.path.insert(0, str(PASTA_SCRIPT))

from gerar_artefatos import (  # noqa: E402
    PASTA_ASSETS,
    PASTA_RENDER,
    adicionar_mesh,
    aplicar_transformacoes,
    contar_triangulos,
    criar_material,
    dimensoes_mundiais,
    exportar_fbx_asset,
    exportar_glb,
    juntar_objetos,
    selecionar_somente,
)

STUD = 0.28


def studs(valor: float) -> float:
    return valor * STUD


def construir_cristal_instavel() -> tuple[bpy.types.Object, dict]:
    colecao = bpy.data.collections.new("Aether_CristalEterInstavel")
    bpy.context.scene.collection.children.link(colecao)

    # Cores extraidas de ModelFactory.cristalEter (contrato visual do evento Z2).
    pedra = criar_material(
        "Aether_PedraEscura", (56, 60, 82), metalico=0.12, rugosidade=0.78
    )
    pedra_clara = criar_material(
        "Aether_PedraClara", (74, 80, 108), metalico=0.18, rugosidade=0.62
    )
    runa = criar_material(
        "Aether_RunaVioleta",
        (122, 74, 224),
        rugosidade=0.25,
        emissao=(122, 74, 224),
        forca_emissao=2.2,
    )
    cristal = criar_material(
        "Aether_CristalEterInstavel",
        (52, 200, 180),
        rugosidade=0.18,
        emissao=(30, 150, 140),
        forca_emissao=0.35,
    )
    cristal_escuro = criar_material(
        "Aether_CristalEterInstavelEscuro",
        (30, 128, 124),
        rugosidade=0.22,
        emissao=(16, 100, 100),
        forca_emissao=0.2,
    )
    nucleo = criar_material(
        "Aether_CristalNucleo",
        (170, 245, 232),
        rugosidade=0.1,
        emissao=(110, 240, 230),
        forca_emissao=2.4,
    )

    partes: list[bpy.types.Object] = []

    # Base em dois degraus (diametros 11 e 9 studs), apoiada em Z=0.
    partes.append(
        adicionar_mesh(
            "BaseEter",
            "cilindro",
            pedra,
            colecao,
            localizacao=(0.0, 0.0, studs(0.35)),
            vertices=12,
            raio=studs(5.5),
            profundidade=studs(0.7),
            bevel=0.025,
        )
    )
    partes.append(
        adicionar_mesh(
            "BaseEterTopo",
            "cilindro",
            pedra_clara,
            colecao,
            localizacao=(0.0, 0.0, studs(0.95)),
            rotacao=(0.0, 0.0, math.radians(22.5)),
            vertices=8,
            raio=studs(4.5),
            profundidade=studs(0.5),
            bevel=0.02,
        )
    )

    # Oito runas violeta acesas no topo da base.
    for i in range(8):
        ang = i * math.pi / 4
        raio_runa = studs(4.35)
        pos = (math.cos(ang) * raio_runa, math.sin(ang) * raio_runa, studs(1.02))
        partes.append(
            adicionar_mesh(
                f"RunaEter{i + 1}",
                "cubo",
                runa,
                colecao,
                localizacao=pos,
                rotacao=(0.0, 0.0, ang - math.pi / 2),
                escala=(studs(0.62), studs(0.22), studs(0.26)),
                bevel=0.008,
            )
        )

    # Torre central: tres aneis hexagonais de paineis facetados afinando ate a ponta.
    aneis = [
        ("A", 2.35, 2.6, 2.45),
        ("B", 1.65, 2.2, 4.15),
        ("C", 1.05, 1.7, 5.65),
    ]
    for nome_anel, raio_studs, altura_studs, y_studs in aneis:
        apotema = studs(raio_studs) * math.cos(math.pi / 6)
        for i in range(6):
            ang = i * math.pi / 3
            pos = (math.cos(ang) * apotema, math.sin(ang) * apotema, studs(y_studs))
            mat = cristal if i % 2 == 0 else cristal_escuro
            partes.append(
                adicionar_mesh(
                    f"PainelEter{nome_anel}{i + 1}",
                    "cubo",
                    mat,
                    colecao,
                    localizacao=pos,
                    rotacao=(0.0, 0.0, ang - math.pi / 2),
                    escala=(
                        studs(raio_studs),
                        studs(0.24),
                        studs(altura_studs),
                    ),
                    bevel=0.01,
                )
            )

    # Ponta facetada no topo (cone hexagonal).
    partes.append(
        adicionar_mesh(
            "PontaEter",
            "cone",
            cristal,
            colecao,
            localizacao=(0.0, 0.0, studs(7.05)),
            vertices=6,
            raio1=studs(0.46),
            raio2=0.01,
            profundidade=studs(1.8),
        )
    )

    # Tres estilhacos inclinados em volta da torre (acima do pedestal).
    for i in range(3):
        ang = i * (math.pi * 2) / 3 + math.radians(30)
        raio_est = studs(3.35)
        pos = (math.cos(ang) * raio_est, math.sin(ang) * raio_est, studs(3.2))
        partes.append(
            adicionar_mesh(
                f"Estilhaco{i + 1}",
                "cubo",
                cristal if i != 1 else cristal_escuro,
                colecao,
                localizacao=pos,
                rotacao=(math.radians(12), 0.0, ang - math.pi / 2),
                escala=(studs(0.95), studs(0.5), studs(3.1)),
                bevel=0.012,
            )
        )

    # Nucleo octaedrico facetado (parte clicavel no jogo: CristalEterInstavel).
    z_nucleo = studs(6.55)
    r_nucleo = studs(0.52)
    for sufixo, sinal in (("Sup", 1.0), ("Inf", -1.0)):
        partes.append(
            adicionar_mesh(
                f"NucleoEter{sufixo}",
                "cone",
                nucleo,
                colecao,
                localizacao=(0.0, 0.0, z_nucleo + sinal * studs(0.28)),
                rotacao=(0.0 if sinal > 0 else math.radians(180), 0.0, 0.0),
                vertices=6,
                raio1=r_nucleo,
                raio2=0.01,
                profundidade=studs(0.56),
            )
        )

    asset = juntar_objetos(partes, "CristalEterInstavel")
    asset.location = (0.0, 0.0, 0.0)

    # Garante base exata em Z=0 (ajuste fino pelo bounding box).
    min_z = min((asset.matrix_world @ Vector(c)).z for c in asset.bound_box)
    if abs(min_z) > 1e-6:
        asset.location.z -= min_z
        aplicar_transformacoes(asset)

    # UVs limpas: projecao inteligente com margem; primitivas ja trazem UV base.
    try:
        selecionar_somente([asset])
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")
    except Exception:
        if bpy.context.object and bpy.context.object.mode != "OBJECT":
            bpy.ops.object.mode_set(mode="OBJECT")

    dims = dimensoes_mundiais(asset)
    cantos = [asset.matrix_world @ Vector(c) for c in asset.bound_box]
    centro_x = (max(c.x for c in cantos) + min(c.x for c in cantos)) / 2
    centro_y = (max(c.y for c in cantos) + min(c.y for c in cantos)) / 2
    min_z_final = min(c.z for c in cantos)
    uv_layers = [camada.name for camada in asset.data.uv_layers]
    loops_uv = len(asset.data.loops) if uv_layers else 0

    resumo = {
        "nome": asset.name,
        "origem": "SANTUARIO Z2 - evento Cristal de Eter Instavel (GameConfig.Eter)",
        "triangulos": contar_triangulos(asset),
        "vertices": len(asset.data.vertices),
        "dimensoes_m": [round(v, 3) for v in dims],
        "dimensoes_studs": [round(v / STUD, 2) for v in dims],
        "materiais": [m.name for m in asset.data.materials],
        "origem_z": round(min_z_final, 5),
        "pivo_xy": [round(centro_x, 5), round(centro_y, 5)],
        "uv_layers": uv_layers,
        "uv_loops": loops_uv,
    }
    return asset, resumo


def preparar_cena_render(asset: bpy.types.Object) -> None:
    cena = bpy.context.scene

    chao_mat = criar_material("Preview_Chao", (10, 15, 26), rugosidade=0.78)
    adicionar_mesh(
        "Preview_Chao",
        "cubo",
        chao_mat,
        cena.collection,
        localizacao=(0.0, 0.0, -0.02),
        escala=(18.0, 18.0, 0.04),
    )

    mundo = bpy.data.worlds.new("Preview_Mundo")
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes.get("Background")
    fundo.inputs["Color"].default_value = (0.012, 0.018, 0.045, 1.0)
    fundo.inputs["Strength"].default_value = 0.38
    cena.world = mundo

    cam_data = bpy.data.cameras.new("Preview_Camera")
    cam_obj = bpy.data.objects.new("Preview_Camera", cam_data)
    cena.collection.objects.link(cam_obj)
    cam_obj.location = (3.4, -5.6, 2.7)
    alvo = Vector((0.0, 0.0, 1.05))
    cam_obj.rotation_euler = (
        (alvo - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    )
    cam_data.lens = 52.0
    cena.camera = cam_obj

    def criar_area(
        nome: str,
        local: tuple[float, float, float],
        alvo_luz: Vector,
        energia: float,
        cor: tuple[float, float, float],
        tamanho: float,
    ) -> None:
        dados = bpy.data.lights.new(nome, type="AREA")
        dados.energy = energia
        dados.color = cor
        dados.shape = "DISK"
        dados.size = tamanho
        obj = bpy.data.objects.new(nome, dados)
        cena.collection.objects.link(obj)
        obj.location = local
        obj.rotation_euler = (
            (alvo_luz - obj.location).to_track_quat("-Z", "Y").to_euler()
        )

    criar_area(
        "Key_Quente",
        (3.0, -4.0, 5.0),
        Vector((0.0, 0.0, 1.0)),
        820.0,
        (1.0, 0.88, 0.72),
        4.5,
    )
    criar_area(
        "Fill_Ciano",
        (-4.5, -2.5, 3.2),
        Vector((0.0, 0.0, 1.0)),
        520.0,
        (0.42, 0.82, 1.0),
        4.0,
    )
    criar_area(
        "Rim_Roxo",
        (-1.5, 4.2, 3.6),
        Vector((0.0, 0.0, 1.2)),
        950.0,
        (0.62, 0.42, 1.0),
        3.0,
    )
    criar_area(
        "Rim_Ciano",
        (3.6, 3.8, 3.8),
        Vector((0.0, 0.0, 1.2)),
        900.0,
        (0.3, 0.86, 1.0),
        3.0,
    )

    luz_nucleo = bpy.data.lights.new("Luz_NucleoEter", type="POINT")
    luz_nucleo.energy = 55.0
    luz_nucleo.color = (0.4, 0.95, 0.9)
    luz_nucleo.shadow_soft_size = 0.25
    obj_luz = bpy.data.objects.new("Luz_NucleoEter", luz_nucleo)
    cena.collection.objects.link(obj_luz)
    obj_luz.location = (0.0, -0.25, studs(6.55))

    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 48
    cena.cycles.use_denoising = True
    cena.render.resolution_x = 1280
    cena.render.resolution_y = 720
    cena.render.resolution_percentage = 100
    cena.render.image_settings.file_format = "PNG"
    cena.render.filepath = str(PASTA_RENDER / "blender_cristal_instavel_v1.png")
    cena.render.film_transparent = False
    try:
        cena.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass


def main() -> None:
    PASTA_ASSETS.mkdir(parents=True, exist_ok=True)
    PASTA_RENDER.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    cena = bpy.context.scene
    cena.unit_settings.system = "METRIC"
    cena.unit_settings.scale_length = 1.0

    asset, resumo = construir_cristal_instavel()

    caminho_glb = PASTA_ASSETS / "cristal_eter_instavel.glb"
    caminho_fbx = PASTA_ASSETS / "cristal_eter_instavel.fbx"
    exportar_glb(asset, caminho_glb)
    exportar_fbx_asset(asset, caminho_fbx)

    preparar_cena_render(asset)
    caminho_blend = PASTA_ASSETS / "cristal_eter_instavel.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(caminho_blend))
    bpy.ops.render.render(write_still=True)
    caminho_render = PASTA_RENDER / "blender_cristal_instavel_v1.png"

    triangulos = resumo["triangulos"]
    qa = {
        "base_z_zero": abs(resumo["origem_z"]) <= 1e-4,
        "pivo_central": abs(resumo["pivo_xy"][0]) <= 1e-3
        and abs(resumo["pivo_xy"][1]) <= 1e-3,
        "low_poly": triangulos <= 2500,
        "materiais_aether": all(m.startswith("Aether_") for m in resumo["materiais"]),
        "uv_limpa": bool(resumo["uv_layers"]) and resumo["uv_loops"] > 0,
        "escala_roblox_studs": resumo["dimensoes_studs"],
        "sem_texturas_externas": True,
        "status": "candidato_pronto_para_sandbox",
    }
    saida = {
        "asset": resumo,
        "qa": qa,
        "arquivos": {
            "glb": {"caminho": str(caminho_glb), "bytes": caminho_glb.stat().st_size},
            "fbx": {"caminho": str(caminho_fbx), "bytes": caminho_fbx.stat().st_size},
            "blend": {
                "caminho": str(caminho_blend),
                "bytes": caminho_blend.stat().st_size,
            },
            "render": {
                "caminho": str(caminho_render),
                "bytes": caminho_render.stat().st_size,
            },
        },
        "convencao": {
            "unidade": "1 unidade Blender = 1 metro; studs = metros / 0,28",
            "eixos_fbx": "axis_forward=-Z, axis_up=Y",
            "eixos_glb": "glTF +Y Up (export_yup=True)",
            "contrato_jogo": "base Y=0, pivo central, frente -Z no Roblox; PrimaryPart clicavel CristalEterInstavel",
        },
    }
    (PASTA_RENDER / "blender_cristal_instavel_resumo.json").write_text(
        json.dumps(saida, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print("AETHER_CRISTAL_INSTAVEL_RESUMO=" + json.dumps(saida, ensure_ascii=False))


if __name__ == "__main__":
    main()
