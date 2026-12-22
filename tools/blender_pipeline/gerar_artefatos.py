#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera artefatos de teste do pipeline Blender -> Roblox para o Aether Forge.

Uso (headless):
    blender.exe --background --python tools/blender_pipeline/gerar_artefatos.py

Saidas (nao versionadas, ver .gitignore):
    assets/blender_src/minicristal_eter.glb
    assets/blender_src/minicristal_eter.fbx
    assets/blender_src/minerador_teste.fbx
    assets/blender_src/aether_forge_blender_teste.blend
    debug_screenshots/tooling/blender_test_render.png

Convencoes:
    - 1 unidade Blender = 1 metro real; o Roblox Studio costuma converter
      GLB em 1 m = 1 stud (3,57x menor) e FBX em 1 cm = 1 stud (28x maior).
    - Eixos no Blender: Z para cima, frente do personagem em -Y.
      Exportamos FBX com -Z Forward / Y Up; GLB com +Y Up (padrao glTF).
    - Origem do asset no centro da base (Z = 0).
"""

from __future__ import annotations

import json
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

RAIZ = Path(__file__).resolve().parents[2]
PASTA_ASSETS = RAIZ / "assets" / "blender_src"
PASTA_RENDER = RAIZ / "debug_screenshots" / "tooling"


# ---------------------------------------------------------------------------
# Utilidades gerais
# ---------------------------------------------------------------------------


def srgb_para_linear(canal: float) -> float:
    if canal <= 0.04045:
        return canal / 12.92
    return ((canal + 0.055) / 1.055) ** 2.4


def cor_linear(
    r: int, g: int, b: int, alpha: float = 1.0
) -> tuple[float, float, float, float]:
    return (
        srgb_para_linear(r / 255.0),
        srgb_para_linear(g / 255.0),
        srgb_para_linear(b / 255.0),
        alpha,
    )


def criar_material(
    nome: str,
    rgb: tuple[int, int, int],
    *,
    metalico: float = 0.0,
    rugosidade: float = 0.55,
    emissao: tuple[int, int, int] | None = None,
    forca_emissao: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    mat.use_nodes = True
    arvore = mat.node_tree
    bsdf = next(n for n in arvore.nodes if n.type == "BSDF_PRINCIPLED")
    cor = cor_linear(*rgb)
    bsdf.inputs["Base Color"].default_value = cor
    bsdf.inputs["Metallic"].default_value = metalico
    bsdf.inputs["Roughness"].default_value = rugosidade
    if emissao is not None:
        bsdf.inputs["Emission Color"].default_value = cor_linear(*emissao)
        bsdf.inputs["Emission Strength"].default_value = forca_emissao
    mat.diffuse_color = cor
    mat.metallic = metalico
    mat.roughness = rugosidade
    return mat


def aplicar_transformacoes(obj: bpy.types.Object, local: bool = True) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=local, rotation=True, scale=True)


def adicionar_mesh(
    nome: str,
    primitiva: str,
    material: bpy.types.Material,
    colecao: bpy.types.Collection,
    localizacao: tuple[float, float, float] = (0.0, 0.0, 0.0),
    rotacao: tuple[float, float, float] = (0.0, 0.0, 0.0),
    escala: tuple[float, float, float] = (1.0, 1.0, 1.0),
    **kwargs,
) -> bpy.types.Object:
    if primitiva == "cubo":
        bpy.ops.mesh.primitive_cube_add(
            size=1.0, location=localizacao, rotation=rotacao
        )
    elif primitiva == "cone":
        bpy.ops.mesh.primitive_cone_add(
            vertices=kwargs.get("vertices", 6),
            radius1=kwargs.get("raio1", 0.5),
            radius2=kwargs.get("raio2", 0.0),
            depth=kwargs.get("profundidade", 1.0),
            location=localizacao,
            rotation=rotacao,
        )
    elif primitiva == "cilindro":
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=kwargs.get("vertices", 8),
            radius=kwargs.get("raio", 0.5),
            depth=kwargs.get("profundidade", 1.0),
            location=localizacao,
            rotation=rotacao,
        )
    elif primitiva == "torus":
        bpy.ops.mesh.primitive_torus_add(
            major_radius=kwargs.get("raio_maior", 1.0),
            minor_radius=kwargs.get("raio_menor", 0.1),
            major_segments=kwargs.get("segmentos_maiores", 12),
            minor_segments=kwargs.get("segmentos_menores", 6),
            location=localizacao,
            rotation=rotacao,
        )
    else:
        raise ValueError(f"Primitiva desconhecida: {primitiva}")

    obj = bpy.context.active_object
    obj.name = nome
    obj.data.name = nome
    obj.scale = escala
    if obj.name not in colecao.objects:
        for col in list(obj.users_collection):
            col.objects.unlink(obj)
        colecao.objects.link(obj)
    obj.data.materials.clear()
    obj.data.materials.append(material)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.shade_flat()
    aplicar_transformacoes(obj)
    return obj


def juntar_objetos(objetos: list[bpy.types.Object], nome: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objetos:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objetos[0]
    bpy.ops.object.join()
    unido = bpy.context.active_object
    unido.name = nome
    unido.data.name = nome
    aplicar_transformacoes(unido)
    return unido


def contar_triangulos(obj: bpy.types.Object) -> int:
    malha = obj.data
    malha.calc_loop_triangles()
    return len(malha.loop_triangles)


def dimensoes_mundiais(obj: bpy.types.Object) -> tuple[float, float, float]:
    cantos = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    xs = [c.x for c in cantos]
    ys = [c.y for c in cantos]
    zs = [c.z for c in cantos]
    return (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))


def selecionar_somente(
    objetos: list[bpy.types.Object], ativo: bpy.types.Object | None = None
) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objetos:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = ativo or objetos[0]


# ---------------------------------------------------------------------------
# Asset low-poly: Minicristal de Eter
# ---------------------------------------------------------------------------


def construir_minicristal() -> tuple[bpy.types.Object, dict]:
    colecao = bpy.data.collections.new("Aether_MinicristalEter")
    bpy.context.scene.collection.children.link(colecao)

    pedra = criar_material("Aether_PedraEscura", (44, 52, 72), rugosidade=0.82)
    pedra_clara = criar_material("Aether_PedraClara", (74, 86, 114), rugosidade=0.7)
    ouro = criar_material("Aether_Ouro", (255, 196, 64), metalico=0.85, rugosidade=0.28)
    ciano = criar_material(
        "Aether_CristalEter",
        (70, 220, 255),
        rugosidade=0.18,
        emissao=(50, 205, 255),
        forca_emissao=0.65,
    )
    roxo = criar_material(
        "Aether_CristalRoxo",
        (168, 110, 255),
        rugosidade=0.2,
        emissao=(160, 85, 255),
        forca_emissao=0.7,
    )

    partes: list[bpy.types.Object] = []

    # Base octogonal em dois degraus, apoiada exatamente em Z = 0.
    partes.append(
        adicionar_mesh(
            "BaseInferior",
            "cilindro",
            pedra,
            colecao,
            localizacao=(0.0, 0.0, 0.16),
            vertices=8,
            raio=1.25,
            profundidade=0.32,
        )
    )
    partes.append(
        adicionar_mesh(
            "BaseSuperior",
            "cilindro",
            pedra_clara,
            colecao,
            localizacao=(0.0, 0.0, 0.42),
            rotacao=(0.0, 0.0, math.radians(22.5)),
            vertices=8,
            raio=0.92,
            profundidade=0.20,
        )
    )

    # Aro dourado que coroa a base.
    partes.append(
        adicionar_mesh(
            "AroDourado",
            "torus",
            ouro,
            colecao,
            localizacao=(0.0, 0.0, 0.54),
            raio_maior=0.82,
            raio_menor=0.055,
            segmentos_maiores=12,
            segmentos_menores=6,
        )
    )

    # Cristal central e fragmentos satelites inclinados para fora.
    partes.append(
        adicionar_mesh(
            "CristalCentral",
            "cone",
            ciano,
            colecao,
            localizacao=(0.0, 0.0, 1.32),
            rotacao=(math.radians(4), math.radians(-3), math.radians(15)),
            vertices=6,
            raio1=0.42,
            raio2=0.035,
            profundidade=1.55,
        )
    )
    satelites = [
        ("CristalSat1", 0.52, 0.05, 0.92, 0.22, 0.78, 18, -28, 0, ciano),
        ("CristalSat2", -0.48, 0.10, 0.88, 0.20, 0.70, -20, 26, 0, roxo),
        ("CristalSat3", 0.08, -0.52, 0.84, 0.18, 0.64, 24, 0, 14, ciano),
        ("CristalSat4", -0.08, 0.52, 0.80, 0.17, 0.58, -26, 0, -10, roxo),
        ("CristalSat5", 0.34, 0.36, 0.76, 0.14, 0.48, -16, -18, 0, ciano),
    ]
    for nome, x, y, z, raio, prof, rx, ry, rz, mat in satelites:
        partes.append(
            adicionar_mesh(
                nome,
                "cone",
                mat,
                colecao,
                localizacao=(x, y, z),
                rotacao=(math.radians(rx), math.radians(ry), math.radians(rz)),
                vertices=5,
                raio1=raio,
                raio2=0.02,
                profundidade=prof,
            )
        )

    # Pequenas lascas de luz ao redor do cristal.
    for indice, (x, y, z) in enumerate(
        ((0.66, -0.38, 1.18), (-0.62, -0.34, 1.06), (0.0, 0.64, 1.22))
    ):
        partes.append(
            adicionar_mesh(
                f"Lasca{indice + 1}",
                "cone",
                ouro if indice == 1 else ciano,
                colecao,
                localizacao=(x, y, z),
                rotacao=(
                    math.radians(20 * (indice - 1)),
                    math.radians(25 * indice),
                    math.radians(35),
                ),
                vertices=4,
                raio1=0.07,
                raio2=0.01,
                profundidade=0.20,
            )
        )

    asset = juntar_objetos(partes, "MinicristalEter")
    asset.location = (0.0, 0.0, 0.0)

    dims = dimensoes_mundiais(asset)
    resumo = {
        "nome": asset.name,
        "triangulos": contar_triangulos(asset),
        "dimensoes_m": [round(v, 3) for v in dims],
        "dimensoes_studs_esperadas": [round(v / 0.28, 2) for v in dims],
        "materiais": [m.name for m in asset.data.materials],
        "origem_z": round(
            min((asset.matrix_world @ Vector(c)).z for c in asset.bound_box), 4
        ),
    }
    return asset, resumo


# ---------------------------------------------------------------------------
# Rig blocky + animacoes (idle e minerar)
# ---------------------------------------------------------------------------


def rotacao_mundial_para_local(
    bone: bpy.types.Bone, eixo: str, angulo: float
) -> Matrix:
    """Converte uma rotacao no espaco do armature para o espaco local do osso.

    Facilita prever o movimento: eixo X gira bracos/pernas para frente (-Y)
    com angulo negativo e o tronco para frente (+Y no topo) com angulo positivo.
    """
    if eixo == "X":
        mundo = Matrix.Rotation(angulo, 3, "X")
    elif eixo == "Y":
        mundo = Matrix.Rotation(angulo, 3, "Y")
    else:
        mundo = Matrix.Rotation(angulo, 3, "Z")
    repouso = bone.matrix_local.to_3x3()
    return repouso.inverted() @ mundo @ repouso


def aplicar_pose(
    arm_obj: bpy.types.Object,
    osso: str,
    *,
    eixo: str | None = None,
    angulo: float = 0.0,
    local: tuple[float, float, float] | None = None,
) -> None:
    pose = arm_obj.pose.bones[osso]
    pose.rotation_mode = "QUATERNION"
    if eixo is not None:
        pose.rotation_quaternion = rotacao_mundial_para_local(
            pose.bone, eixo, angulo
        ).to_quaternion()
    if local is not None:
        pose.location = local


def criar_chave_pose(
    arm_obj: bpy.types.Object, frame: int, poses: dict[str, dict]
) -> None:
    bpy.context.scene.frame_set(frame)
    for osso, dados in poses.items():
        aplicar_pose(
            arm_obj,
            osso,
            eixo=dados.get("eixo"),
            angulo=dados.get("angulo", 0.0),
            local=dados.get("local"),
        )
        pose = arm_obj.pose.bones[osso]
        if "angulo" in dados:
            pose.keyframe_insert(data_path="rotation_quaternion", frame=frame)
        if "local" in dados:
            pose.keyframe_insert(data_path="location", frame=frame)


def construir_rig() -> tuple[bpy.types.Object, bpy.types.Object, dict]:
    colecao = bpy.data.collections.new("Aether_MineradorTeste")
    bpy.context.scene.collection.children.link(colecao)

    # --- Armadura ---
    arm_data = bpy.data.armatures.new("MineradorRig")
    arm_obj = bpy.data.objects.new("MineradorRig", arm_data)
    colecao.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    ossos = {
        "Root": ((0.0, 0.0, 0.0), (0.0, 0.0, 0.15), None),
        "Torso": ((0.0, 0.0, 0.55), (0.0, 0.0, 1.25), "Root"),
        "Head": ((0.0, 0.0, 1.25), (0.0, 0.0, 1.70), "Torso"),
        "Arm_L": ((0.39, 0.0, 1.20), (0.39, 0.0, 0.58), "Torso"),
        "Arm_R": ((-0.39, 0.0, 1.20), (-0.39, 0.0, 0.58), "Torso"),
        "Leg_L": ((0.16, 0.0, 0.55), (0.16, 0.0, 0.0), "Root"),
        "Leg_R": ((-0.16, 0.0, 0.55), (-0.16, 0.0, 0.0), "Root"),
    }
    for nome, (cabeca, cauda, pai) in ossos.items():
        bone = arm_data.edit_bones.new(nome)
        bone.head = cabeca
        bone.tail = cauda
        if pai:
            bone.parent = arm_data.edit_bones[pai]
            bone.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")

    # --- Materiais do minerador ---
    metal = criar_material(
        "Minerador_Metal", (58, 74, 104), metalico=0.45, rugosidade=0.42
    )
    metal_claro = criar_material(
        "Minerador_MetalClaro", (86, 108, 148), metalico=0.35, rugosidade=0.45
    )
    escuro = criar_material(
        "Minerador_Escuro", (26, 32, 46), metalico=0.15, rugosidade=0.65
    )
    ouro = criar_material(
        "Minerador_Ouro", (255, 196, 64), metalico=0.85, rugosidade=0.28
    )
    visor = criar_material(
        "Minerador_Visor",
        (80, 230, 255),
        rugosidade=0.15,
        emissao=(60, 220, 255),
        forca_emissao=1.1,
    )
    madeira = criar_material("Minerador_CaboPicareta", (120, 82, 52), rugosidade=0.8)

    pecas: list[
        tuple[
            str,
            tuple[float, float, float],
            tuple[float, float, float],
            bpy.types.Material,
            str,
            tuple[float, float, float],
        ]
    ] = [
        # nome, dimensoes, centro, material, osso, rotacao
        (
            "Torso",
            (0.56, 0.34, 0.70),
            (0.0, 0.0, 0.90),
            metal,
            "Torso",
            (0.0, 0.0, 0.0),
        ),
        ("Cinto", (0.62, 0.38, 0.08), (0.0, 0.0, 0.62), ouro, "Torso", (0.0, 0.0, 0.0)),
        (
            "Emblema",
            (0.14, 0.04, 0.14),
            (0.0, -0.19, 1.02),
            visor,
            "Torso",
            (0.0, 0.0, 0.0),
        ),
        (
            "Cabeca",
            (0.42, 0.42, 0.42),
            (0.0, 0.0, 1.46),
            metal_claro,
            "Head",
            (0.0, 0.0, 0.0),
        ),
        (
            "Visor",
            (0.30, 0.05, 0.11),
            (0.0, -0.225, 1.49),
            visor,
            "Head",
            (0.0, 0.0, 0.0),
        ),
        (
            "BracoEsq",
            (0.22, 0.26, 0.62),
            (0.39, 0.0, 0.89),
            metal,
            "Arm_L",
            (0.0, 0.0, 0.0),
        ),
        (
            "BracoDir",
            (0.22, 0.26, 0.62),
            (-0.39, 0.0, 0.89),
            metal,
            "Arm_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "LuvaEsq",
            (0.24, 0.28, 0.14),
            (0.39, 0.0, 0.65),
            ouro,
            "Arm_L",
            (0.0, 0.0, 0.0),
        ),
        (
            "LuvaDir",
            (0.24, 0.28, 0.14),
            (-0.39, 0.0, 0.65),
            ouro,
            "Arm_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "PernaEsq",
            (0.24, 0.28, 0.55),
            (0.16, 0.0, 0.275),
            escuro,
            "Leg_L",
            (0.0, 0.0, 0.0),
        ),
        (
            "PernaDir",
            (0.24, 0.28, 0.55),
            (-0.16, 0.0, 0.275),
            escuro,
            "Leg_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "BotaEsq",
            (0.26, 0.34, 0.12),
            (0.16, -0.03, 0.06),
            metal,
            "Leg_L",
            (0.0, 0.0, 0.0),
        ),
        (
            "BotaDir",
            (0.26, 0.34, 0.12),
            (-0.16, -0.03, 0.06),
            metal,
            "Leg_R",
            (0.0, 0.0, 0.0),
        ),
        # Picareta estilizada presa a mao direita (osso Arm_R).
        (
            "CaboPicareta",
            (0.055, 0.055, 0.95),
            (-0.39, -0.02, 0.42),
            madeira,
            "Arm_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "CabecaPicareta",
            (0.62, 0.09, 0.12),
            (-0.39, -0.02, 0.90),
            ouro,
            "Arm_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "PontaPicaretaEsq",
            (0.12, 0.085, 0.16),
            (-0.68, -0.02, 0.86),
            metal_claro,
            "Arm_R",
            (0.0, math.radians(-28), 0.0),
        ),
        (
            "PontaPicaretaDir",
            (0.12, 0.085, 0.16),
            (-0.10, -0.02, 0.86),
            metal_claro,
            "Arm_R",
            (0.0, math.radians(28), 0.0),
        ),
    ]

    partes: list[bpy.types.Object] = []
    for nome, dims, centro, mat, osso, rot in pecas:
        obj = adicionar_mesh(
            nome, "cubo", mat, colecao, localizacao=centro, rotacao=rot, escala=dims
        )
        grupo = obj.vertex_groups.new(name=osso)
        grupo.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        partes.append(obj)

    corpo = juntar_objetos(partes, "MineradorCorpo")
    corpo.parent = arm_obj
    modificador = corpo.modifiers.new(name="Armature", type="ARMATURE")
    modificador.object = arm_obj
    modificador.use_vertex_groups = True

    # --- Acoes ---
    cena = bpy.context.scene
    cena.render.fps = 30
    cena.frame_start = 1
    cena.frame_end = 30

    arm_obj.animation_data_create()

    def nova_acao(nome: str) -> bpy.types.Action:
        acao = bpy.data.actions.new(nome)
        acao.use_fake_user = True
        arm_obj.animation_data.action = acao
        # No Blender 4.4+/5.x uma acao precisa de um slot vinculado ao armature.
        if hasattr(acao, "slots") and len(acao.slots) == 0:
            slot = acao.slots.new(id_type="OBJECT", name=arm_obj.name)
            arm_obj.animation_data.action_slot = slot
        return acao

    # idle: 30 frames em loop, respiracao suave e balanco minimo dos bracos.
    idle = nova_acao("idle")
    chaves_idle = [
        (
            1,
            {
                "Root": {"local": (0.0, 0.0, 0.0)},
                "Torso": {"eixo": "Z", "angulo": math.radians(0)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(4)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-4)},
                "Head": {"eixo": "Z", "angulo": math.radians(0)},
            },
        ),
        (
            15,
            {
                "Root": {"local": (0.0, 0.022, 0.0)},
                "Torso": {"eixo": "Z", "angulo": math.radians(2)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-3)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(6)},
                "Head": {"eixo": "Z", "angulo": math.radians(-3)},
            },
        ),
        (
            30,
            {
                "Root": {"local": (0.0, 0.0, 0.0)},
                "Torso": {"eixo": "Z", "angulo": math.radians(0)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(4)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-4)},
                "Head": {"eixo": "Z", "angulo": math.radians(0)},
            },
        ),
    ]
    for frame, poses in chaves_idle:
        criar_chave_pose(arm_obj, frame, poses)

    # minerar: 30 frames em loop; levanta a picareta e golpeia para frente/baixo.
    minerar = nova_acao("minerar")
    chaves_minerar = [
        (
            1,
            {
                "Root": {"local": (0.0, -0.015, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(4)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-22)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-28)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-6)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(5)},
            },
        ),
        (
            8,
            {
                "Root": {"local": (0.0, 0.03, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(-6)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-115)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-148)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-4)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(4)},
            },
        ),
        (
            14,
            {
                "Root": {"local": (0.0, -0.035, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(20)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-58)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-24)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-12)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(10)},
            },
        ),
        (
            20,
            {
                "Root": {"local": (0.0, -0.02, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(12)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-40)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-46)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-8)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(7)},
            },
        ),
        (
            30,
            {
                "Root": {"local": (0.0, -0.015, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(4)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-22)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-28)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-6)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(5)},
            },
        ),
    ]
    for frame, poses in chaves_minerar:
        criar_chave_pose(arm_obj, frame, poses)

    # Empilha as duas acoes em trilhas NLA para o FBX exportar os dois takes.
    arm_obj.animation_data.action = None
    for acao in (idle, minerar):
        trilha = arm_obj.animation_data.nla_tracks.new()
        trilha.name = acao.name
        faixa = trilha.strips.new(acao.name, 1, acao)
        faixa.name = acao.name
        faixa.action_frame_start = 1
        faixa.action_frame_end = 30
        faixa.frame_start = 1
        faixa.frame_end = 30

    resumo = {
        "armature": arm_obj.name,
        "malha": corpo.name,
        "ossos": [b.name for b in arm_data.bones],
        "acoes": {"idle": [1, 30], "minerar": [1, 30]},
        "fps": 30,
        "triangulos_corpo": contar_triangulos(corpo),
        "dimensoes_m": [round(v, 3) for v in dimensoes_mundiais(corpo)],
        "dimensoes_studs_esperadas": [
            round(v / 0.28, 2) for v in dimensoes_mundiais(corpo)
        ],
    }
    return arm_obj, corpo, resumo


# ---------------------------------------------------------------------------
# Exportacao, cena de render e resumo
# ---------------------------------------------------------------------------


def exportar_glb(asset: bpy.types.Object, caminho: Path) -> None:
    selecionar_somente([asset])
    bpy.ops.export_scene.gltf(
        filepath=str(caminho),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
    )


def exportar_fbx_asset(asset: bpy.types.Object, caminho: Path) -> None:
    selecionar_somente([asset])
    bpy.ops.export_scene.fbx(
        filepath=str(caminho),
        use_selection=True,
        object_types={"MESH"},
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        add_leaf_bones=False,
        bake_anim=False,
        mesh_smooth_type="FACE",
        use_mesh_modifiers=True,
    )


def exportar_fbx_rig(
    arm_obj: bpy.types.Object, corpo: bpy.types.Object, caminho: Path
) -> None:
    selecionar_somente([arm_obj, corpo], ativo=arm_obj)
    bpy.ops.export_scene.fbx(
        filepath=str(caminho),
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
        use_mesh_modifiers=False,
    )


def preparar_cena_render(
    asset: bpy.types.Object, arm_obj: bpy.types.Object, acao_minerar: bpy.types.Action
) -> None:
    cena = bpy.context.scene

    # Posiciona os dois modelos lado a lado na cena de preview.
    asset.location.x = -1.75
    arm_obj.location.x = 2.45

    # Encena o golpe de picareta para o preview.
    for trilha in arm_obj.animation_data.nla_tracks:
        trilha.mute = True
    arm_obj.animation_data.action = acao_minerar
    if hasattr(acao_minerar, "slots") and len(acao_minerar.slots) > 0:
        arm_obj.animation_data.action_slot = acao_minerar.slots[0]
    cena.frame_set(10)

    chao_mat = criar_material("Preview_Chao", (16, 22, 34), rugosidade=0.82)
    chao = adicionar_mesh(
        "Preview_Chao",
        "cubo",
        chao_mat,
        cena.collection,
        localizacao=(0.5, 0.0, -0.02),
        escala=(20.0, 14.0, 0.04),
    )
    chao.name = "Preview_Chao"

    # Mundo escuro com leve tom azulado.
    mundo = bpy.data.worlds.new("Preview_Mundo")
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes.get("Background")
    fundo.inputs["Color"].default_value = (0.022, 0.032, 0.065, 1.0)
    fundo.inputs["Strength"].default_value = 0.55
    cena.world = mundo

    # Camera em tres-quartos enquadrando asset + minerador.
    cam_data = bpy.data.cameras.new("Preview_Camera")
    cam_obj = bpy.data.objects.new("Preview_Camera", cam_data)
    cena.collection.objects.link(cam_obj)
    cam_obj.location = (4.4, -8.9, 4.15)
    alvo = Vector((0.45, 0.0, 1.02))
    olhar = alvo - cam_obj.location
    cam_obj.rotation_euler = olhar.to_track_quat("-Z", "Y").to_euler()
    cam_data.lens = 48.0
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
        direcao = alvo_luz - obj.location
        obj.rotation_euler = direcao.to_track_quat("-Z", "Y").to_euler()

    criar_area(
        "Key_Quente",
        (2.5, -4.5, 6.0),
        Vector((0.4, 0.0, 1.0)),
        850.0,
        (1.0, 0.88, 0.72),
        5.0,
    )
    criar_area(
        "Fill_Ciano",
        (-5.0, -3.0, 3.8),
        Vector((-0.8, 0.0, 0.8)),
        520.0,
        (0.42, 0.82, 1.0),
        4.5,
    )
    criar_area(
        "Rim_Roxo",
        (1.0, 4.5, 4.2),
        Vector((0.7, 0.0, 1.3)),
        900.0,
        (0.62, 0.42, 1.0),
        3.5,
    )

    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 40
    cena.cycles.use_denoising = True
    cena.render.resolution_x = 1280
    cena.render.resolution_y = 720
    cena.render.resolution_percentage = 100
    cena.render.image_settings.file_format = "PNG"
    cena.render.filepath = str(PASTA_RENDER / "blender_test_render.png")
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

    asset, resumo_asset = construir_minicristal()

    caminho_glb = PASTA_ASSETS / "minicristal_eter.glb"
    caminho_fbx_asset = PASTA_ASSETS / "minicristal_eter.fbx"
    exportar_glb(asset, caminho_glb)
    exportar_fbx_asset(asset, caminho_fbx_asset)

    arm_obj, corpo, resumo_rig = construir_rig()
    caminho_fbx_rig = PASTA_ASSETS / "minerador_teste.fbx"
    exportar_fbx_rig(arm_obj, corpo, caminho_fbx_rig)

    acao_minerar = bpy.data.actions["minerar"]
    preparar_cena_render(asset, arm_obj, acao_minerar)

    caminho_blend = PASTA_ASSETS / "aether_forge_blender_teste.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(caminho_blend))
    bpy.ops.render.render(write_still=True)

    # Evidencias de conteudo dos arquivos exportados.
    import struct

    def ler_header_fbx(caminho: Path) -> dict:
        dados = caminho.read_bytes()
        assinatura = dados[:23].decode("ascii", errors="replace")
        versao = struct.unpack("<I", dados[23:27])[0]
        return {"assinatura": assinatura.strip(), "versao": versao, "bytes": len(dados)}

    texto_fbx_rig = caminho_fbx_rig.read_bytes()
    tem_idle = b"idle" in texto_fbx_rig
    tem_minerar = b"minerar" in texto_fbx_rig

    saida = {
        "asset": resumo_asset,
        "rig": resumo_rig,
        "arquivos": {
            "glb_asset": {
                "caminho": str(caminho_glb),
                "bytes": caminho_glb.stat().st_size,
            },
            "fbx_asset": {
                "caminho": str(caminho_fbx_asset),
                **ler_header_fbx(caminho_fbx_asset),
            },
            "fbx_rig": {
                "caminho": str(caminho_fbx_rig),
                **ler_header_fbx(caminho_fbx_rig),
                "contem_idle": tem_idle,
                "contem_minerar": tem_minerar,
            },
            "blend": {
                "caminho": str(caminho_blend),
                "bytes": caminho_blend.stat().st_size,
            },
            "render": {
                "caminho": str(PASTA_RENDER / "blender_test_render.png"),
                "bytes": (PASTA_RENDER / "blender_test_render.png").stat().st_size,
            },
        },
        "convencao": {
            "unidade": "1 unidade Blender = 1 metro; studs esperados = metros / 0,28",
            "eixos_fbx": "axis_forward=-Z, axis_up=Y",
            "eixos_glb": "glTF +Y Up (export_yup=True)",
            "correcao_escala_roblog": "GLB costuma chegar 1 m = 1 stud (3,57x menor); FBX costuma chegar 1 cm = 1 stud (28x maior)",
        },
    }
    (PASTA_RENDER / "blender_resumo.json").write_text(
        json.dumps(saida, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print("AETHER_BLENDER_RESUMO=" + json.dumps(saida, ensure_ascii=False))


if __name__ == "__main__":
    main()
