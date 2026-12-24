#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Limpeza e normalizacao headless de malhas Meshy/GLB/FBX para o Roblox.

Fluxo: referencia -> Meshy -> limpar_meshy.py -> Gate 2 visual -> Studio.
Uso:
    blender.exe --background --factory-startup --python tools/blender_pipeline/limpar_meshy.py -- \
        --input entrada.glb --output saida.glb --preset pet --target-height 6 \
        --render-dir debug_screenshots/teste_meshy/pet --qa-json debug_screenshots/teste_meshy/pet/qa.json

Convencoes:
    - 1 unidade Blender = 1 stud Roblox (target-height em studs/metros 1:1).
    - Base minima em Z=0, centro XY em (0,0), frente -Y, escala/rotacao aplicadas.
    - Teto rígido Roblox: 20.000 triangulos por objeto MESH (LIMITE_ROBLOX).
    - Presets: prop=1500, estacao=5000, pet=2000, criatura=8000, boss=14000, custom=5000.
    - --max-tris sobrescreve o preset (nunca acima de 20.000).
    - Decimate COLLAPSE e aplicado iterativamente ate o total caber no orcamento.
    - UVs, materiais, vertex groups e armaduras sao preservados; --preserve-rig valida ossos/pesos.
    - Renders 1280x720 (frontal, traseiro, lateral, superior e comparativo com cubo de 5 studs).
"""

from __future__ import annotations

import argparse
import json
import math
import sys
import time
import traceback
from pathlib import Path
from typing import Any

import bmesh
import bpy
from mathutils import Matrix, Vector

PRESETS: dict[str, int] = {
    "prop": 1500,
    "estacao": 5000,
    "pet": 2000,
    "criatura": 8000,
    "boss": 14000,
    "custom": 5000,
}
LIMITE_ROBLOX = 20000
TOLERANCIA = 1e-4
RESOLUCAO = (1280, 720)


def erro(msg: str) -> None:
    print(f"ERRO: {msg}", file=sys.stderr, flush=True)


def log(msg: str) -> None:
    print(f"[limpar_meshy] {msg}", flush=True)


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    parser = argparse.ArgumentParser(
        prog="limpar_meshy.py",
        description="Limpa/normaliza GLB/FBX do Meshy para Roblox (Blender headless).",
    )
    parser.add_argument(
        "--input", required=True, help="Arquivo .glb, .gltf ou .fbx de entrada"
    )
    parser.add_argument("--output", required=True, help="Arquivo .glb ou .fbx de saida")
    parser.add_argument(
        "--preset",
        choices=sorted(PRESETS),
        default="custom",
        help="Preset de orcamento de triangulos",
    )
    parser.add_argument(
        "--max-tris",
        type=int,
        default=None,
        help="Limite total de triangulos (sobrescreve o preset; max 20000)",
    )
    parser.add_argument(
        "--target-height",
        type=float,
        default=None,
        help="Altura final em studs (escala proporcional)",
    )
    parser.add_argument(
        "--preserve-rig",
        action="store_true",
        help="Valida e preserva armadura, ossos, pesos e acoes",
    )
    parser.add_argument(
        "--separate-report",
        action="store_true",
        help="Grava tambem um relatorio QA ao lado do arquivo de saida",
    )
    parser.add_argument(
        "--render-dir",
        default=None,
        help="Pasta dos renders 1280x720 (padrao: <saida>_renders)",
    )
    parser.add_argument(
        "--qa-json", default=None, help="Caminho do JSON QA (padrao: <saida>_qa.json)"
    )
    args = parser.parse_args(argv)
    if args.max_tris is not None and (
        args.max_tris < 1 or args.max_tris > LIMITE_ROBLOX
    ):
        parser.error(f"--max-tris deve estar entre 1 e {LIMITE_ROBLOX}")
    if args.target_height is not None and (
        not math.isfinite(args.target_height) or args.target_height <= 0
    ):
        parser.error("--target-height deve ser um numero finito maior que zero")
    if not args.max_tris and args.preset == "custom":
        args.max_tris = PRESETS["custom"]
    return args


def importar(caminho: Path) -> None:
    if not caminho.is_file():
        raise RuntimeError(f"arquivo de entrada nao encontrado: {caminho}")
    sufixo = caminho.suffix.lower()
    if sufixo in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=str(caminho))
    elif sufixo == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(caminho))
    else:
        raise RuntimeError(
            f"formato de entrada nao suportado: {sufixo} (use .glb, .gltf ou .fbx)"
        )


def malhas() -> list[bpy.types.Object]:
    return sorted(
        (o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: o.name
    )


def armaduras() -> list[bpy.types.Object]:
    return sorted(
        (o for o in bpy.context.scene.objects if o.type == "ARMATURE"),
        key=lambda o: o.name,
    )


def contar_tris(obj: bpy.types.Object) -> int:
    malha = obj.data
    malha.calc_loop_triangles()
    return len(malha.loop_triangles)


def bbox_mundial(objetos: list[bpy.types.Object]) -> dict[str, Any]:
    minimo = Vector((float("inf"), float("inf"), float("inf")))
    maximo = Vector((float("-inf"), float("-inf"), float("-inf")))
    for obj in objetos:
        matriz = obj.matrix_world
        for vertice in obj.data.vertices:
            ponto = matriz @ vertice.co
            minimo.x = min(minimo.x, ponto.x)
            minimo.y = min(minimo.y, ponto.y)
            minimo.z = min(minimo.z, ponto.z)
            maximo.x = max(maximo.x, ponto.x)
            maximo.y = max(maximo.y, ponto.y)
            maximo.z = max(maximo.z, ponto.z)
    if minimo.x == float("inf"):
        return {
            "min": [0.0, 0.0, 0.0],
            "max": [0.0, 0.0, 0.0],
            "dimensoes": [0.0, 0.0, 0.0],
            "min_z": 0.0,
            "centro": [0.0, 0.0, 0.0],
        }
    return {
        "min": [round(minimo.x, 6), round(minimo.y, 6), round(minimo.z, 6)],
        "max": [round(maximo.x, 6), round(maximo.y, 6), round(maximo.z, 6)],
        "dimensoes": [
            round(maximo.x - minimo.x, 6),
            round(maximo.y - minimo.y, 6),
            round(maximo.z - minimo.z, 6),
        ],
        "min_z": round(minimo.z, 6),
        "centro": [
            round((minimo.x + maximo.x) / 2.0, 6),
            round((minimo.y + maximo.y) / 2.0, 6),
            round((minimo.z + maximo.z) / 2.0, 6),
        ],
    }


def materiais_lista(objetos: list[bpy.types.Object]) -> list[str]:
    nomes: set[str] = set()
    for obj in objetos:
        for slot in obj.material_slots:
            nomes.add(slot.material.name if slot.material else "<vazio>")
    return sorted(nomes)


def uv_info(objetos: list[bpy.types.Object]) -> dict[str, Any]:
    mapas: set[str] = set()
    loops = 0
    por_objeto: dict[str, list[str]] = {}
    for obj in objetos:
        camadas = [camada.name for camada in obj.data.uv_layers]
        por_objeto[obj.name] = camadas
        mapas.update(camadas)
        if camadas:
            loops += len(obj.data.loops)
    return {"mapas": sorted(mapas), "loops_com_uv": loops, "por_objeto": por_objeto}


def texturas_info(meshes: list[bpy.types.Object]) -> dict[str, Any]:
    imagens = []
    for img in bpy.data.images:
        if img.name in ("Render Result", "Viewer Node"):
            continue
        imagens.append(
            {
                "nome": img.name,
                "tamanho": [int(img.size[0]), int(img.size[1])],
                "origem": img.source,
            }
        )
    nodes_imagem = 0
    for mat in bpy.data.materials:
        if mat.node_tree:
            for node in mat.node_tree.nodes:
                if node.type == "TEX_IMAGE":
                    nodes_imagem += 1
    return {
        "imagens": sorted(imagens, key=lambda i: i["nome"]),
        "nodes_imagem": nodes_imagem,
    }


def rig_info(meshes: list[bpy.types.Object]) -> dict[str, Any]:
    info_armaduras: dict[str, Any] = {}
    for arm in armaduras():
        info_armaduras[arm.name] = {
            "ossos": sorted(b.name for b in arm.data.bones),
            "quantidade_ossos": len(arm.data.bones),
        }
    acoes = []
    for acao in sorted(bpy.data.actions, key=lambda a: a.name):
        faixa = acao.frame_range
        acoes.append(
            {
                "nome": acao.name,
                "frame_inicio": round(float(faixa[0]), 3),
                "frame_fim": round(float(faixa[1]), 3),
            }
        )
    grupos: dict[str, Any] = {}
    pesos: dict[str, int] = {}
    for obj in meshes:
        nomes = sorted(g.name for g in obj.vertex_groups)
        grupos[obj.name] = nomes
        com_peso = 0
        for vertice in obj.data.vertices:
            if any(g.weight > 0.0 for g in vertice.groups):
                com_peso += 1
        pesos[obj.name] = com_peso
    return {
        "armaduras": info_armaduras,
        "acoes": acoes,
        "vertex_groups": grupos,
        "vertices_com_peso": pesos,
        "tem_modificador_armadura": {
            obj.name: any(m.type == "ARMATURE" for m in obj.modifiers) for obj in meshes
        },
    }


def estatisticas(meshes: list[bpy.types.Object]) -> dict[str, Any]:
    por_malha = []
    total_tris = 0
    total_verts = 0
    for obj in meshes:
        tris = contar_tris(obj)
        verts = len(obj.data.vertices)
        total_tris += tris
        total_verts += verts
        por_malha.append(
            {
                "nome": obj.name,
                "triangulos": tris,
                "vertices": verts,
                "materiais": [
                    s.material.name if s.material else "<vazio>"
                    for s in obj.material_slots
                ],
                "uv": [c.name for c in obj.data.uv_layers],
            }
        )
    caixa = bbox_mundial(meshes)
    return {
        "total_triangulos": total_tris,
        "total_vertices": total_verts,
        "malhas": por_malha,
        "materiais": materiais_lista(meshes),
        "uv": uv_info(meshes),
        "texturas": texturas_info(meshes),
        "rig": rig_info(meshes),
        "bbox": caixa,
        "dimensoes": caixa["dimensoes"],
        "min_z": caixa["min_z"],
        "centro": caixa["centro"],
    }


def aplicar_limpeza_malha(meshes: list[bpy.types.Object]) -> dict[str, Any]:
    antes_verts = sum(len(o.data.vertices) for o in meshes)
    antes_tris = sum(contar_tris(o) for o in meshes)
    detalhes = []
    for obj in meshes:
        malha = obj.data
        verts_antes = len(malha.vertices)
        tris_antes = contar_tris(obj)
        if malha.shape_keys:
            # Malhas com shape keys: apenas recalcula normais, sem soldar vertices.
            bm = bmesh.new()
            bm.from_mesh(malha)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.normal_update()
            bm.to_mesh(malha)
            bm.free()
            malha.update()
            detalhes.append(
                {
                    "malha": obj.name,
                    "solda": "ignorada (shape keys)",
                    "vertices_antes": verts_antes,
                    "vertices_depois": len(malha.vertices),
                }
            )
            continue
        bm = bmesh.new()
        bm.from_mesh(malha)
        bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=TOLERANCIA)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.normal_update()
        bm.to_mesh(malha)
        bm.free()
        malha.update()
        detalhes.append(
            {
                "malha": obj.name,
                "solda": "remove_doubles 1e-4 + normais recalculadas",
                "vertices_antes": verts_antes,
                "vertices_depois": len(malha.vertices),
                "triangulos_antes": tris_antes,
                "triangulos_depois": contar_tris(obj),
            }
        )
    return {
        "vertices_antes": antes_verts,
        "vertices_depois": sum(len(o.data.vertices) for o in meshes),
        "triangulos_antes": antes_tris,
        "triangulos_depois": sum(contar_tris(o) for o in meshes),
        "detalhes": detalhes,
    }


def aplicar_escala_e_pivo(target_height: float | None) -> dict[str, Any]:
    meshes = malhas()
    caixa = bbox_mundial(meshes)
    dims = caixa["dimensoes"]
    fator = 1.0
    if target_height is not None:
        altura_atual = dims[2]
        if altura_atual <= 1e-9:
            raise RuntimeError(
                "malha com altura zero; impossivel escalar para --target-height"
            )
        fator = target_height / altura_atual
    raizes = [o for o in bpy.context.scene.objects if o.parent is None]
    if abs(fator - 1.0) > 1e-12:
        matriz = Matrix.Scale(fator, 4)
        for raiz in raizes:
            raiz.matrix_world = matriz @ raiz.matrix_world
        bpy.context.view_layer.update()
    # Segunda passada: centraliza XY e assenta a base em Z=0 com o bbox real.
    caixa = bbox_mundial(meshes)
    desloc = Vector((-caixa["centro"][0], -caixa["centro"][1], -caixa["min_z"]))
    if desloc.length > 1e-12:
        matriz = Matrix.Translation(desloc)
        for raiz in raizes:
            raiz.matrix_world = matriz @ raiz.matrix_world
        bpy.context.view_layer.update()

    aplicar_transforms_seguro(meshes)
    bpy.context.view_layer.update()
    caixa_final = bbox_mundial(malhas())
    return {
        "fator_escala": round(fator, 8),
        "deslocamento": [round(desloc.x, 6), round(desloc.y, 6), round(desloc.z, 6)],
        "bbox_apos_aplicar": caixa_final,
    }


def aplicar_transforms_seguro(meshes: list[bpy.types.Object]) -> None:
    """Aplica escala/rotacao/localizacao sem quebrar hierarquias de armadura."""
    bpy.ops.object.select_all(action="DESELECT")
    braços = armaduras()

    def aplicar_objetos(
        objetos: list[bpy.types.Object], ativo: bpy.types.Object
    ) -> None:
        if not objetos:
            return
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objetos:
            obj.hide_set(False)
            obj.select_set(True)
        bpy.context.view_layer.objects.active = ativo
        resultado = bpy.ops.object.transform_apply(
            location=True, rotation=True, scale=True
        )
        if "FINISHED" not in resultado:
            raise RuntimeError(f"transform_apply falhou para {ativo.name}")

    em_rig: set[bpy.types.Object] = set()
    for arm in braços:
        grupo = [arm]
        for obj in meshes:
            pai = obj.parent
            tem_mod_arm = any(
                m.type == "ARMATURE" and getattr(m, "object", None) == arm
                for m in obj.modifiers
            )
            pai_arm = pai == arm or (pai is not None and pai.parent == arm)
            if tem_mod_arm or pai_arm:
                grupo.append(obj)
                em_rig.add(obj)
        aplicar_objetos(grupo, arm)

    restantes = [obj for obj in meshes if obj not in em_rig]
    for obj in restantes:
        aplicar_objetos([obj], obj)
    # Em vazio/objetos auxiliares restantes: aplica somente se houver transform.
    bpy.ops.object.select_all(action="DESELECT")


def decimar_para_caber(
    meshes: list[bpy.types.Object], orcamento: int
) -> dict[str, Any]:
    total = sum(contar_tris(o) for o in meshes)
    if total <= orcamento:
        return {
            "aplicado": False,
            "razao": 1.0,
            "iteracoes": [],
            "total_antes": total,
            "total_depois": total,
        }
    total_inicial = total
    razao_acumulada = 1.0
    iteracoes: list[dict[str, Any]] = []
    for numero in range(1, 13):
        if total <= orcamento:
            break
        fator = min(1.0, (orcamento / max(total, 1)) * 0.97)
        if fator >= 0.999:
            fator = 0.985
        aplicados = []
        for obj in meshes:
            tris_obj = contar_tris(obj)
            if tris_obj <= 4:
                continue
            # Protege malhas minusculas de virarem 1 triangulo quando o corte e pequeno.
            razao_obj = max(0.02, fator)
            if tris_obj <= 12:
                razao_obj = max(razao_obj, 0.5)
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            modificador = obj.modifiers.new("LimparMeshy_Decimate", "DECIMATE")
            modificador.decimate_type = "COLLAPSE"
            modificador.ratio = razao_obj
            modificador.use_collapse_triangulate = True
            if hasattr(modificador, "use_symmetry"):
                modificador.use_symmetry = False
            # Decimate precisa rodar antes do modificador Armature para preservar pesos/ossos.
            try:
                indice = obj.modifiers.find(modificador.name)
                if indice > 0:
                    bpy.ops.object.modifier_move_to_index(
                        modifier=modificador.name, index=0
                    )
            except Exception:
                pass
            try:
                resultado = bpy.ops.object.modifier_apply(modifier=modificador.name)
            except Exception as exc:
                raise RuntimeError(f"Decimate falhou em {obj.name}: {exc}") from exc
            if "FINISHED" not in resultado:
                raise RuntimeError(f"Decimate nao pode ser aplicado em {obj.name}")
            aplicados.append({"malha": obj.name, "razao": round(razao_obj, 5)})
            razao_acumulada *= razao_obj
        novo_total = sum(contar_tris(o) for o in meshes)
        iteracoes.append(
            {
                "iteracao": numero,
                "total_antes": total,
                "total_depois": novo_total,
                "razao_etapa": round(fator, 5),
                "malhas_decimadas": aplicados,
            }
        )
        log(
            f"decimate iteracao {numero}: {total} -> {novo_total} tris (razao {fator:.4f})"
        )
        if not aplicados or novo_total >= total:
            total = novo_total
            break
        total = novo_total
    return {
        "aplicado": True,
        "razao": round(razao_acumulada, 6),
        "iteracoes": iteracoes,
        "total_antes": total_inicial,
        "total_depois": total,
    }


def exportar(saida: Path) -> int:
    sufixo = saida.suffix.lower()
    if sufixo not in (".glb", ".fbx"):
        raise RuntimeError(
            f"formato de saida nao suportado: {sufixo} (use .glb ou .fbx)"
        )
    saida.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    objetos = [o for o in bpy.context.scene.objects if o.type in ("MESH", "ARMATURE")]
    for obj in objetos:
        obj.select_set(True)
    ativo = next(
        (o for o in objetos if o.type == "ARMATURE"), objetos[0] if objetos else None
    )
    if ativo:
        bpy.context.view_layer.objects.active = ativo
    if sufixo == ".glb":
        bpy.ops.export_scene.gltf(
            filepath=str(saida),
            export_format="GLB",
            use_selection=True,
            export_apply=False,
            export_yup=True,
            export_animations=True,
        )
    else:
        bpy.ops.export_scene.fbx(
            filepath=str(saida),
            use_selection=True,
            object_types={"ARMATURE", "MESH"},
            apply_unit_scale=True,
            apply_scale_options="FBX_SCALE_ALL",
            axis_forward="-Z",
            axis_up="Y",
            add_leaf_bones=False,
            primary_bone_axis="Y",
            secondary_bone_axis="X",
            armature_nodetype="NULL",
            bake_anim=True,
            bake_anim_use_all_actions=False,
            bake_anim_use_nla_strips=True,
            bake_anim_simplify_factor=0.0,
            mesh_smooth_type="FACE",
            use_mesh_modifiers=True,
        )
    if not saida.is_file() or saida.stat().st_size <= 0:
        raise RuntimeError(f"exportacao nao gerou arquivo valido: {saida}")
    return saida.stat().st_size


def configurar_render_cena() -> tuple[bpy.types.Scene, bpy.types.Object]:
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 16
    try:
        cena.cycles.use_denoising = True
    except Exception:
        pass
    cena.render.resolution_x, cena.render.resolution_y = RESOLUCAO
    cena.render.resolution_percentage = 100
    cena.render.image_settings.file_format = "PNG"
    cena.render.film_transparent = False
    try:
        cena.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    mundo = bpy.data.worlds.new("LimparMeshy_Mundo")
    # Blender 5.x: use_nodes e legado/deprecado; so atribui se a arvore ainda nao existir.
    if mundo.node_tree is None:
        mundo.use_nodes = True
    fundo = mundo.node_tree.nodes.get("Background")
    if fundo:
        fundo.inputs["Color"].default_value = (0.013, 0.02, 0.048, 1.0)
        fundo.inputs["Strength"].default_value = 0.55
    cena.world = mundo
    cam_data = bpy.data.cameras.new("LimparMeshy_Camera")
    cam_data.type = "ORTHO"
    cam_obj = bpy.data.objects.new("LimparMeshy_Camera", cam_data)
    cena.collection.objects.link(cam_obj)
    cena.camera = cam_obj

    def criar_sol(
        nome: str, direcao: Vector, energia: float, cor: tuple[float, float, float]
    ) -> None:
        dados = bpy.data.lights.new(nome, type="SUN")
        dados.energy = energia
        dados.color = cor
        dados.angle = 0.35
        obj = bpy.data.objects.new(nome, dados)
        cena.collection.objects.link(obj)
        obj.rotation_euler = direcao.to_track_quat("-Z", "Y").to_euler()

    criar_sol("Luz_Chave", Vector((0.55, 0.75, -0.9)), 3.2, (1.0, 0.9, 0.78))
    criar_sol("Luz_Fill", Vector((-0.8, 0.5, -0.35)), 1.1, (0.5, 0.82, 1.0))
    criar_sol("Luz_Rim", Vector((0.2, -0.85, -0.5)), 1.8, (0.68, 0.48, 1.0))
    return cena, cam_obj


def enquadrar_ortografica(
    cam_obj: bpy.types.Object,
    alvo: Vector,
    direcao: Vector,
    largura: float,
    altura: float,
    margem: float = 1.22,
) -> None:
    largura = max(largura, 1e-4)
    altura = max(altura, 1e-4)
    escala = max(largura, altura * RESOLUCAO[0] / RESOLUCAO[1]) * margem
    cam_obj.data.ortho_scale = escala
    dist = max(largura, altura) * 4.0 + 20.0
    cam_obj.location = alvo + direcao.normalized() * dist
    cam_obj.rotation_euler = (
        (alvo - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    )
    cam_obj.data.clip_start = 0.01
    cam_obj.data.clip_end = dist * 4.0 + 1000.0


def renderizar(saida_renders: Path) -> list[dict[str, Any]]:
    saida_renders.mkdir(parents=True, exist_ok=True)
    cena, cam = configurar_render_cena()
    meshes = malhas()
    caixa = bbox_mundial(meshes)
    dims = caixa["dimensoes"]
    centro = Vector(caixa["centro"])
    sx, sy, sz = dims

    visoes = [
        ("frontal", Vector((0.0, -1.0, 0.0)), centro, sx, sz),
        ("traseiro", Vector((0.0, 1.0, 0.0)), centro, sx, sz),
        ("lateral", Vector((1.0, 0.0, 0.0)), centro, sy, sz),
        ("superior", Vector((0.0, -0.02, 1.0)), centro, sx, sy),
    ]
    resultados: list[dict[str, Any]] = []
    for nome, direcao, alvo, largura, altura in visoes:
        enquadrar_ortografica(cam, alvo, direcao, largura, altura)
        caminho = saida_renders / f"{nome}.png"
        cena.render.filepath = str(caminho)
        bpy.ops.render.render(write_still=True)
        resultados.append(
            {
                "nome": nome,
                "arquivo": str(caminho),
                "bytes": caminho.stat().st_size if caminho.is_file() else 0,
                "resolucao": list(RESOLUCAO),
            }
        )

    # Cena comparativa: cubo de referencia de 5 studs ao lado do asset limpo.
    max_x = caixa["max"][0]
    cubo_x = max_x + 1.0 + 2.5
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(cubo_x, centro.y, 2.5))
    cubo = bpy.context.active_object
    cubo.name = "Ref_Cubo5Studs"
    cubo.scale = (5.0, 5.0, 5.0)
    mat_ref = bpy.data.materials.new("Ref_Cubo5Studs_Mat")
    if mat_ref.node_tree is None:
        mat_ref.use_nodes = True
    bsdf = mat_ref.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.28, 0.42, 0.58, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.55
    cubo.data.materials.append(mat_ref)
    bpy.context.view_layer.update()
    objetos_comp = meshes + [cubo]
    caixa_comp = bbox_mundial(objetos_comp)
    dims_comp = caixa_comp["dimensoes"]
    centro_comp = Vector(caixa_comp["centro"])
    enquadrar_ortografica(
        cam,
        centro_comp,
        Vector((0.72, -1.0, 0.52)),
        dims_comp[0] * 0.95,
        dims_comp[2] * 1.05,
        margem=1.28,
    )
    caminho_comp = saida_renders / "comparativo_cubo5.png"
    cena.render.filepath = str(caminho_comp)
    bpy.ops.render.render(write_still=True)
    resultados.append(
        {
            "nome": "comparativo_cubo5",
            "arquivo": str(caminho_comp),
            "bytes": caminho_comp.stat().st_size if caminho_comp.is_file() else 0,
            "resolucao": list(RESOLUCAO),
            "referencia": "cubo 5x5x5 studs (base Z=0)",
        }
    )
    return resultados


def main() -> int:
    args = parse_args()
    inicio = time.time()
    entrada = Path(args.input).resolve()
    saida = Path(args.output).resolve()
    orcamento = min(args.max_tris or PRESETS[args.preset], LIMITE_ROBLOX)
    saida_renders = (
        Path(args.render_dir).resolve()
        if args.render_dir
        else saida.parent / f"{saida.stem}_renders"
    )
    qa_caminho = (
        Path(args.qa_json).resolve()
        if args.qa_json
        else saida.parent / f"{saida.stem}_qa.json"
    )

    log(f"preset={args.preset} orcamento={orcamento} preserve_rig={args.preserve_rig}")
    log(f"entrada={entrada}")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0
    importar(entrada)

    meshes_iniciais = malhas()
    if not meshes_iniciais:
        raise RuntimeError("nenhuma malha MESH encontrada no arquivo de entrada")
    antes = estatisticas(meshes_iniciais)
    log(
        f"importado: {antes['total_triangulos']} tris, {antes['total_vertices']} verts, "
        f"{len(meshes_iniciais)} malha(s), {len(armaduras())} armadura(s)"
    )

    limpeza = aplicar_limpeza_malha(meshes_iniciais)
    escala = aplicar_escala_e_pivo(args.target_height)
    log(
        f"limpeza/pivo: {limpeza['vertices_antes']} -> {limpeza['vertices_depois']} verts"
    )

    decimate = decimar_para_caber(malhas(), orcamento)
    # O colapso muda levemente os vertices da borda: reaplica pivo/base exatos.
    recentralizado = False
    if decimate["aplicado"]:
        aplicar_escala_e_pivo(None)
        recentralizado = True
    log(
        f"triangulos: {antes['total_triangulos']} -> "
        f"{sum(contar_tris(o) for o in malhas())} (limite {orcamento})"
    )
    bpy.context.view_layer.update()
    after_meshes = malhas()
    depois = estatisticas(after_meshes)

    erros_conformidade: list[str] = []
    for obj in after_meshes:
        tris_obj = contar_tris(obj)
        if tris_obj > LIMITE_ROBLOX:
            erros_conformidade.append(
                f"malha '{obj.name}' tem {tris_obj} triangulos, acima do teto Roblox de {LIMITE_ROBLOX}"
            )
    if depois["total_triangulos"] > orcamento:
        erros_conformidade.append(
            f"total de {depois['total_triangulos']} triangulos excede o orcamento {orcamento} do preset '{args.preset}'"
        )
    caixa_final = depois["bbox"]
    base_ok = abs(caixa_final["min_z"]) <= TOLERANCIA
    centro_ok = (
        abs(caixa_final["centro"][0]) <= TOLERANCIA
        and abs(caixa_final["centro"][1]) <= TOLERANCIA
    )
    if not base_ok:
        erros_conformidade.append(f"base fora de Z=0: min_z={caixa_final['min_z']}")
    if not centro_ok:
        erros_conformidade.append(
            f"pivo XY fora de (0,0): centro={caixa_final['centro']}"
        )

    uv_antes = antes["uv"]["mapas"]
    uv_depois = depois["uv"]["mapas"]
    uv_preservada = all(nome in uv_depois for nome in uv_antes) and (
        len(uv_antes) == 0 or depois["uv"]["loops_com_uv"] > 0
    )
    if not uv_preservada:
        erros_conformidade.append(f"UVs perdidas: antes={uv_antes} depois={uv_depois}")

    mats_antes = antes["materiais"]
    mats_depois = depois["materiais"]
    materiais_preservados = all(m in mats_depois for m in mats_antes)
    if not materiais_preservados:
        erros_conformidade.append(
            f"materiais perdidos: antes={mats_antes} depois={mats_depois}"
        )

    rig_antes = antes["rig"]
    rig_depois = depois["rig"]
    arm_antes = rig_antes["armaduras"]
    arm_depois = rig_depois["armaduras"]
    ossos_ok = set(arm_antes.keys()) == set(arm_depois.keys()) and all(
        set(arm_antes[nome]["ossos"]) == set(arm_depois.get(nome, {}).get("ossos", []))
        for nome in arm_antes
    )
    acoes_antes = [a["nome"] for a in rig_antes["acoes"]]
    acoes_depois = [a["nome"] for a in rig_depois["acoes"]]
    acoes_ok = all(nome in acoes_depois for nome in acoes_antes)
    grupos_ok = all(
        set(rig_antes["vertex_groups"][m])
        <= set(rig_depois["vertex_groups"].get(m, []))
        for m in rig_antes["vertex_groups"]
    )
    pesos_ok = all(
        (rig_depois["vertices_com_peso"].get(m, 0) > 0 if qtd > 0 else True)
        for m, qtd in rig_antes["vertices_com_peso"].items()
    )
    rig_presente_antes = bool(arm_antes)
    if rig_presente_antes:
        if not ossos_ok:
            erros_conformidade.append("ossos/armaduras nao foram preservados")
        if not grupos_ok:
            erros_conformidade.append("vertex groups perdidos")
        if not pesos_ok:
            erros_conformidade.append("pesos de armadura perdidos")
        if args.preserve_rig and not acoes_ok:
            erros_conformidade.append("acoes/animation nao foram preservadas")
    elif args.preserve_rig:
        log("aviso: --preserve-rig solicitado, mas a entrada nao tem armadura")

    if not erros_conformidade:
        # Exporta antes de adicionar camera/luzes/cubo de referencia.
        bytes_saida = exportar(saida)
        log(f"exportado {saida} ({bytes_saida} bytes)")
        renders = renderizar(saida_renders)
        log(f"{len(renders)} renders 1280x720 em {saida_renders}")
    else:
        bytes_saida = 0
        renders = []

    status = "OK" if not erros_conformidade else "REPROVADO"
    qa: dict[str, Any] = {
        "ferramenta": "tools/blender_pipeline/limpar_meshy.py",
        "versao_blender": bpy.app.version_string,
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
        "entrada": str(entrada),
        "saida": str(saida),
        "bytes_saida": bytes_saida,
        "parametros": {
            "preset": args.preset,
            "max_tris": orcamento,
            "target_height": args.target_height,
            "preserve_rig": args.preserve_rig,
            "separate_report": args.separate_report,
            "render_dir": str(saida_renders),
            "qa_json": str(qa_caminho),
        },
        "limites": {
            "preset_tris": PRESETS[args.preset],
            "max_tris_efetivo": orcamento,
            "teto_roblox_por_mesh": LIMITE_ROBLOX,
        },
        "antes": antes,
        "limpeza": limpeza,
        "escala": escala,
        "decimate": decimate,
        "recentralizado_apos_decimate": recentralizado,
        "depois": depois,
        "verificacoes": {
            "tris_no_orcamento": depois["total_triangulos"] <= orcamento,
            "teto_roblox_por_mesh": all(
                m["triangulos"] <= LIMITE_ROBLOX for m in depois["malhas"]
            ),
            "base_z_zero": base_ok,
            "pivo_xy_centralizado": centro_ok,
            "uv_preservada": uv_preservada,
            "materiais_preservados": materiais_preservados,
            "ossos_preservados": ossos_ok,
            "vertex_groups_preservados": grupos_ok,
            "pesos_preservados": pesos_ok,
            "acoes_preservadas": acoes_ok,
            "rig_presente": rig_presente_antes,
        },
        "renders": renders,
        "erros": erros_conformidade,
        "status_conformidade": status,
        "duracao_s": round(time.time() - inicio, 2),
    }
    qa_caminho.parent.mkdir(parents=True, exist_ok=True)
    qa_caminho.write_text(
        json.dumps(qa, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    if args.separate_report:
        relatorio = saida.with_name(f"{saida.stem}_relatorio_qa.json")
        if relatorio.resolve() != qa_caminho.resolve():
            relatorio.write_text(
                json.dumps(qa, ensure_ascii=False, indent=2), encoding="utf-8"
            )
            log(f"relatorio separado: {relatorio}")
    log(f"QA: {qa_caminho} status={status}")
    if erros_conformidade:
        for item in erros_conformidade:
            erro(item)
        return 1
    log(
        f"concluido: {depois['total_triangulos']} tris, dims={depois['dimensoes']} studs, "
        f"min_z={depois['min_z']}, pivo={depois['centro'][:2]}"
    )
    return 0


if __name__ == "__main__":
    try:
        codigo = main()
    except SystemExit:
        raise
    except Exception as exc:  # noqa: BLE001 - CLI headless deve mostrar erro claro
        erro(str(exc))
        traceback.print_exc()
        codigo = 1
    sys.exit(codigo)
