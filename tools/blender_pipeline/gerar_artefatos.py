#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera artefatos de teste do pipeline Blender -> Roblox para o Aether Forge.

Uso (headless, variante v5 e o padrao atual):
    blender.exe --background --python tools/blender_pipeline/gerar_artefatos.py -- --variante v5
    blender.exe --background --python tools/blender_pipeline/gerar_artefatos.py -- --variante v4

Saidas v5 (nao versionadas, ver .gitignore):
    assets/blender_src/minicristal_eter_v5.glb
    assets/blender_src/minicristal_eter_v5.fbx
    assets/blender_src/minerador_teste_v5.fbx
    assets/blender_src/aether_forge_blender_teste_v5.blend
    debug_screenshots/tooling/blender_test_render_v5.png
    debug_screenshots/tooling/blender_closeup_mao_v5_frente.png
    debug_screenshots/tooling/blender_closeup_mao_v5_lado.png
    debug_screenshots/tooling/blender_closeup_mao_v5_traseiro.png
    debug_screenshots/tooling/blender_anim_minerar_v5_contato.png
    debug_screenshots/tooling/blender_resumo_v5.json

Saidas v4 (preservadas com os nomes antigos quando geradas com --variante v4):
    assets/blender_src/minicristal_eter.glb / .fbx, minerador_teste.fbx,
    aether_forge_blender_teste.blend, renders v3/v4 e blender_resumo.json.

v5 (24/12/2026, Fase 9): luva com polegar opositor (folga <= 2 mm do cabo),
animacao minerar sem afundar a bota no chao (validacao por depsgraph) e
correcao de deprecation `use_nodes` no Blender 5.3.

v2 (22/12/2026): aplica as 15 skills core Blender (MIT) com foco em encaixe da
ferramenta no osso Hand_R, chanfros leves, cristal com nucleo emissivo e
contraste metalico no aro dourado. Ver docs/tooling/blender-skills-core.md.

v3 (22/12/2026): corrige o cabo que atravessava a mao solida e a cabeca em T:
picareta com cabeca arqueada facetada (loft dourado), ponta de aco afiada e
ponta de cristal de Eter ciano emissiva, luva em C com 4 dedos abracando o cabo
sem interpenetrar e render/close-up em dois angulos.

Convencoes:
    - 1 unidade Blender = 1 metro real; o Roblox Studio costuma converter
      GLB em 1 m = 1 stud (3,57x menor) e FBX em 1 cm = 1 stud (28x maior).
    - Eixos no Blender: Z para cima, frente do personagem em -Y.
      Exportamos FBX com -Z Forward / Y Up; GLB com +Y Up (padrao glTF).
    - Origem do asset no centro da base (Z = 0).
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

RAIZ = Path(__file__).resolve().parents[2]
PASTA_ASSETS = RAIZ / "assets" / "blender_src"
PASTA_RENDER = RAIZ / "debug_screenshots" / "tooling"


def ler_argumentos() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Artefatos Blender Aether Forge")
    parser.add_argument(
        "--variante",
        choices=("v4", "v5"),
        default="v5",
        help="v5 gera arquivos sufixados sem sobrescrever os v4; v4 usa os nomes antigos.",
    )
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    return parser.parse_args(argv)


def caminhos_variante(variante: str) -> dict[str, Path | None]:
    """Concentra os nomes de saida para a variante v5 nunca tocar nos arquivos v4."""
    if variante == "v4":
        return {
            "glb": PASTA_ASSETS / "minicristal_eter.glb",
            "fbx_asset": PASTA_ASSETS / "minicristal_eter.fbx",
            "fbx_rig": PASTA_ASSETS / "minerador_teste.fbx",
            "blend": PASTA_ASSETS / "aether_forge_blender_teste.blend",
            "render": PASTA_RENDER / "blender_test_render_v3.png",
            "closeup_frente": PASTA_RENDER / "blender_closeup_mao_v4_frente.png",
            "closeup_lado": PASTA_RENDER / "blender_closeup_mao_v4_lado.png",
            "closeup_traseiro": PASTA_RENDER / "blender_closeup_mao_v4_traseiro.png",
            "contato": None,
            "resumo": PASTA_RENDER / "blender_resumo.json",
        }
    return {
        "glb": PASTA_ASSETS / "minicristal_eter_v5.glb",
        "fbx_asset": PASTA_ASSETS / "minicristal_eter_v5.fbx",
        "fbx_rig": PASTA_ASSETS / "minerador_teste_v5.fbx",
        "blend": PASTA_ASSETS / "aether_forge_blender_teste_v5.blend",
        "render": PASTA_RENDER / "blender_test_render_v5.png",
        "closeup_frente": PASTA_RENDER / "blender_closeup_mao_v5_frente.png",
        "closeup_lado": PASTA_RENDER / "blender_closeup_mao_v5_lado.png",
        "closeup_traseiro": PASTA_RENDER / "blender_closeup_mao_v5_traseiro.png",
        "contato": PASTA_RENDER / "blender_anim_minerar_v5_contato.png",
        "resumo": PASTA_RENDER / "blender_resumo_v5.json",
    }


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
    # Blender 5.x: use_nodes e legado/deprecado; so atribui se a arvore ainda nao existir.
    if mat.node_tree is None:
        mat.use_nodes = True
    arvore = mat.node_tree
    if arvore is None:
        raise RuntimeError(f"Material {nome} sem node_tree apos inicializar nos")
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


def aplicar_bevel(
    obj: bpy.types.Object,
    largura: float,
    segmentos: int = 1,
    angulo_graus: float = 30.0,
) -> None:
    """Chanfro leve para leitura de luz (low-poly, sem inflar triangulos)."""
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = largura
    mod.segments = segmentos
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(angulo_graus)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def adicionar_mesh(
    nome: str,
    primitiva: str,
    material: bpy.types.Material,
    colecao: bpy.types.Collection,
    localizacao: tuple[float, float, float] = (0.0, 0.0, 0.0),
    rotacao: tuple[float, float, float] = (0.0, 0.0, 0.0),
    escala: tuple[float, float, float] = (1.0, 1.0, 1.0),
    bevel: float = 0.0,
    bevel_segmentos: int = 1,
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
    if bevel > 0.0:
        aplicar_bevel(obj, bevel, bevel_segmentos)
    return obj


def adicionar_malha_custom(
    nome: str,
    verts: list[Vector | tuple[float, float, float]],
    faces: list[tuple[int, ...]],
    material: bpy.types.Material,
    colecao: bpy.types.Collection,
) -> bpy.types.Object:
    """Cria objeto a partir de vertices/faces, recalcula normais e usa flat shading."""
    mesh = bpy.data.meshes.new(nome)
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    mesh.validate()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(nome, mesh)
    colecao.objects.link(obj)
    obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth = False
    selecionar_somente([obj])
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj


def adicionar_loft(
    nome: str,
    material: bpy.types.Material,
    colecao: bpy.types.Collection,
    estacoes: list[tuple[float, float, float, float, float]],
    *,
    perfil: list[tuple[float, float]] | None = None,
) -> bpy.types.Object:
    """Loft ao longo de X: estacoes (x, y, zc, meia_largura_y, meia_altura_z)."""
    if perfil is None:
        perfil = [
            (0.0, 1.0),
            (-0.85, 0.35),
            (-0.9, -0.55),
            (0.0, -1.0),
            (0.9, -0.55),
            (0.85, 0.35),
        ]
    lados = len(perfil)
    verts: list[tuple[float, float, float]] = []
    for x, y, zc, hy, hz in estacoes:
        for py, pz in perfil:
            verts.append((x, y + py * hy, zc + pz * hz))
    faces: list[tuple[int, ...]] = []
    for s in range(len(estacoes) - 1):
        a = s * lados
        b = (s + 1) * lados
        for k in range(lados):
            faces.append((a + k, a + (k + 1) % lados, b + (k + 1) % lados, b + k))
    faces.append(tuple(reversed(range(lados))))
    ultimo = (len(estacoes) - 1) * lados
    faces.append(tuple(ultimo + k for k in range(lados)))
    return adicionar_malha_custom(nome, verts, faces, material, colecao)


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

    pedra = criar_material(
        "Aether_PedraEscura", (30, 38, 58), metalico=0.12, rugosidade=0.78
    )
    pedra_clara = criar_material(
        "Aether_PedraClara", (58, 74, 104), metalico=0.18, rugosidade=0.6
    )
    ouro = criar_material("Aether_Ouro", (255, 190, 56), metalico=0.95, rugosidade=0.22)
    ciano = criar_material(
        "Aether_CristalEter",
        (34, 186, 232),
        rugosidade=0.14,
        emissao=(20, 140, 210),
        forca_emissao=0.35,
    )
    ciano_escuro = criar_material(
        "Aether_CristalEterEscuro",
        (18, 104, 158),
        rugosidade=0.2,
        emissao=(10, 80, 140),
        forca_emissao=0.2,
    )
    roxo = criar_material(
        "Aether_CristalRoxo",
        (120, 74, 220),
        rugosidade=0.16,
        emissao=(110, 60, 230),
        forca_emissao=0.45,
    )
    nucleo = criar_material(
        "Aether_CristalNucleo",
        (190, 250, 255),
        rugosidade=0.1,
        emissao=(90, 235, 255),
        forca_emissao=2.0,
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
            raio=1.28,
            profundidade=0.32,
            bevel=0.035,
        )
    )
    partes.append(
        adicionar_mesh(
            "BaseSuperior",
            "cilindro",
            pedra_clara,
            colecao,
            localizacao=(0.0, 0.0, 0.43),
            rotacao=(0.0, 0.0, math.radians(22.5)),
            vertices=8,
            raio=0.94,
            profundidade=0.22,
            bevel=0.03,
        )
    )

    # Aro dourado que coroa a base + aro fino na base inferior (contraste metalico).
    partes.append(
        adicionar_mesh(
            "AroDourado",
            "torus",
            ouro,
            colecao,
            localizacao=(0.0, 0.0, 0.56),
            raio_maior=0.84,
            raio_menor=0.06,
            segmentos_maiores=16,
            segmentos_menores=6,
        )
    )
    partes.append(
        adicionar_mesh(
            "AroDouradoBase",
            "torus",
            ouro,
            colecao,
            localizacao=(0.0, 0.0, 0.30),
            raio_maior=1.22,
            raio_menor=0.035,
            segmentos_maiores=16,
            segmentos_menores=5,
        )
    )

    # Cristal central em bipiramide hexagonal + duas laterais e nucleo emissivo.
    partes.append(
        adicionar_mesh(
            "CristalCentralInferior",
            "cone",
            ciano_escuro,
            colecao,
            localizacao=(0.0, 0.0, 1.0),
            rotacao=(math.radians(180), 0.0, math.radians(15)),
            vertices=6,
            raio1=0.34,
            raio2=0.05,
            profundidade=0.56,
        )
    )
    partes.append(
        adicionar_mesh(
            "CristalCentral",
            "cone",
            ciano,
            colecao,
            localizacao=(0.0, 0.0, 1.76),
            rotacao=(math.radians(4), math.radians(-3), math.radians(15)),
            vertices=6,
            raio1=0.4,
            raio2=0.02,
            profundidade=1.56,
        )
    )
    partes.append(
        adicionar_mesh(
            "CristalLateralEsq",
            "cone",
            ciano,
            colecao,
            localizacao=(-0.34, 0.06, 1.32),
            rotacao=(0.0, math.radians(-18), 0.0),
            vertices=5,
            raio1=0.24,
            raio2=0.02,
            profundidade=1.05,
        )
    )
    partes.append(
        adicionar_mesh(
            "CristalLateralDir",
            "cone",
            roxo,
            colecao,
            localizacao=(0.32, -0.08, 1.22),
            rotacao=(math.radians(8), math.radians(20), 0.0),
            vertices=5,
            raio1=0.22,
            raio2=0.02,
            profundidade=0.95,
        )
    )
    # Nucleo a frente (lado -Y da camera): leitura clara de emissao no cristal.
    partes.append(
        adicionar_mesh(
            "NucleoEter",
            "cone",
            nucleo,
            colecao,
            localizacao=(0.0, -0.27, 1.34),
            rotacao=(math.radians(2), math.radians(-4), 0.0),
            vertices=6,
            raio1=0.14,
            raio2=0.015,
            profundidade=0.78,
        )
    )
    satelites = [
        ("CristalSat1", 0.56, 0.05, 0.92, 0.22, 0.78, 18, -28, 0, ciano),
        ("CristalSat2", -0.52, 0.10, 0.88, 0.20, 0.70, -20, 26, 0, roxo),
        ("CristalSat3", 0.08, -0.58, 0.84, 0.18, 0.64, 24, 0, 14, ciano_escuro),
        ("CristalSat4", -0.08, 0.56, 0.80, 0.17, 0.58, -26, 0, -10, roxo),
        ("CristalSat5", 0.36, 0.38, 0.76, 0.14, 0.48, -16, -18, 0, ciano),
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
        ((0.68, -0.4, 1.18), (-0.64, -0.36, 1.06), (0.0, 0.66, 1.22))
    ):
        partes.append(
            adicionar_mesh(
                f"Lasca{indice + 1}",
                "cone",
                nucleo if indice == 0 else (ouro if indice == 1 else ciano),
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


def _limites_mundo_vertices(obj: bpy.types.Object) -> tuple[Vector, Vector]:
    """Caixa alinhada aos eixos a partir dos vertices reais no mundo."""
    pontos = [obj.matrix_world @ v.co for v in obj.data.vertices]
    minimo = Vector(
        (min(p.x for p in pontos), min(p.y for p in pontos), min(p.z for p in pontos))
    )
    maximo = Vector(
        (max(p.x for p in pontos), max(p.y for p in pontos), max(p.z for p in pontos))
    )
    return minimo, maximo


def validar_folga_luva_cabo(partes: list[bpy.types.Object]) -> dict:
    """v5: 4 dedos + polegar opositor com folga segura (<= 2 mm no polegar)."""
    bpy.context.view_layer.update()
    por_nome = {obj.name: obj for obj in partes}
    cabo = por_nome.get("CaboPicareta")
    dedos = [por_nome.get(f"LuvaDedo{i}") for i in range(1, 5)]
    polegar = por_nome.get("LuvaPolegar")
    if cabo is None or any(d is None for d in dedos):
        raise RuntimeError("v5: CaboPicareta ou LuvaDedo1..4 ausente")
    if polegar is None:
        raise RuntimeError("v5: LuvaPolegar (polegar opositor) ausente")
    min_cabo, max_cabo = _limites_mundo_vertices(cabo)
    folgas: dict[str, float] = {}
    for dedo in dedos:
        assert dedo is not None
        _, max_dedo = _limites_mundo_vertices(dedo)
        # Dedos ficam em -Y (frente) e o cabo atras (+Y): folga = frente do cabo - verso do dedo.
        folga = min_cabo.y - max_dedo.y
        if folga < 0.0015:
            raise RuntimeError(
                f"v5: {dedo.name} sem folga segura do cabo (folga={folga:.4f} m)"
            )
        folgas[dedo.name] = round(folga, 6)
    min_polegar, _ = _limites_mundo_vertices(polegar)
    # Polegar fica a direita do cabo (+X): folga = face direita do cabo ate o polegar.
    folga_polegar = min_polegar.x - max_cabo.x
    if folga_polegar <= 0.0 or folga_polegar > 0.002:
        raise RuntimeError(
            "v5: LuvaPolegar fora da folga de 2 mm "
            f"(folga={folga_polegar:.6f} m; esperado 0 < folga <= 0,002)"
        )
    return {
        "folga_minima_m": round(min(folgas.values()), 6),
        "folga_por_dedo_m": folgas,
        "regra": "folga minima de 1,5 mm entre verso de cada dedo e frente do cabo",
        "folga_polegar_cabo_m": round(folga_polegar, 6),
        "regra_polegar": "folga positiva <= 2 mm entre face direita do cabo e polegar opositor",
    }


def validar_altura_minerar(
    arm_obj: bpy.types.Object, corpo: bpy.types.Object, acao: bpy.types.Action
) -> dict:
    """v5: avalia cada frame de minerar e falha se alguma bota afundar > 2 mm."""
    if acao.name != "minerar":
        raise RuntimeError(f"Esperada a acao minerar, recebida {acao.name!r}")
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    anim = arm_obj.animation_data
    assert anim is not None
    cena = bpy.context.scene
    acao_anterior = anim.action
    slot_anterior = anim.action_slot if hasattr(anim, "action_slot") else None
    trilhas_mute = [trilha.mute for trilha in anim.nla_tracks]
    for trilha in anim.nla_tracks:
        trilha.mute = True
    anim.action = acao
    if hasattr(acao, "slots") and len(acao.slots) > 0:
        anim.action_slot = acao.slots[0]

    minimo = float("inf")
    frame_critico = 1.0
    try:
        # Passos de 0,5 frame capturam dips da interpolacao entre as chaves.
        for passo in range(0, 59):
            frame = 1.0 + passo * 0.5
            cena.frame_set(int(frame), subframe=frame - int(frame))
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            corpo_eval = corpo.evaluated_get(dg)
            malha = corpo_eval.to_mesh()
            if malha is None or len(malha.vertices) == 0:
                raise RuntimeError("v5: malha avaliada vazia ao validar altura")
            z_min = min((corpo_eval.matrix_world @ v.co).z for v in malha.vertices)
            corpo_eval.to_mesh_clear()
            if z_min < minimo:
                minimo = z_min
                frame_critico = frame
    finally:
        anim.action = acao_anterior
        if slot_anterior is not None and hasattr(anim, "action_slot"):
            anim.action_slot = slot_anterior
        for trilha, mute in zip(anim.nla_tracks, trilhas_mute):
            trilha.mute = mute

    if minimo < -0.002:
        raise RuntimeError(
            f"v5: animacao minerar afunda {minimo:.4f} m abaixo do chao "
            f"(frame {frame_critico}; limite -0,002 m)"
        )
    return {
        "min_z_m": round(minimo, 6),
        "frame_critico": frame_critico,
        "regra": "menor vertice do corpo >= -0,002 m em todos os frames de minerar (passos de 0,5)",
    }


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
        "Hand_L": ((0.39, 0.0, 0.58), (0.39, 0.0, 0.46), "Arm_L"),
        "Hand_R": ((-0.39, 0.0, 0.58), (-0.39, 0.0, 0.46), "Arm_R"),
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
            (0.22, 0.26, 0.54),
            (0.39, 0.0, 0.93),
            metal,
            "Arm_L",
            (0.0, 0.0, 0.0),
        ),
        (
            "BracoDir",
            (0.22, 0.26, 0.54),
            (-0.39, 0.0, 0.93),
            metal,
            "Arm_R",
            (0.0, 0.0, 0.0),
        ),
        # Bracelete dourado no punho (osso do braco), acima da mao.
        (
            "LuvaEsq",
            (0.26, 0.26, 0.10),
            (0.39, 0.0, 0.69),
            ouro,
            "Arm_L",
            (0.0, 0.0, 0.0),
        ),
        (
            "LuvaDir",
            (0.26, 0.26, 0.10),
            (-0.39, 0.0, 0.69),
            ouro,
            "Arm_R",
            (0.0, 0.0, 0.0),
        ),
        # Maos (ossos Hand_L/Hand_R): a direita segura o cabo da picareta.
        (
            "MaoEsq",
            (0.24, 0.28, 0.16),
            (0.39, -0.04, 0.56),
            escuro,
            "Hand_L",
            (0.0, 0.0, 0.0),
        ),
        (
            "MaoDir",
            (0.24, 0.28, 0.16),
            (-0.39, -0.04, 0.56),
            escuro,
            "Hand_R",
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
        # Picareta v3 (Hand_R): cabo curto a frente da palma (folga de 2 mm, sem
        # atravessar a mao), luva em C com 4 dedos abracando o cabo, pomo e soquete.
        (
            "CaboPicareta",
            (0.048, 0.048, 0.53),
            (-0.39, -0.206, 0.605),
            madeira,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "PomoPicareta",
            (0.066, 0.066, 0.042),
            (-0.39, -0.206, 0.365),
            ouro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "SoquetePicareta",
            (0.085, 0.078, 0.075),
            (-0.39, -0.206, 0.888),
            metal,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "AroPicareta",
            (0.104, 0.096, 0.028),
            (-0.39, -0.206, 0.856),
            ouro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        # Luva em C: duas laterais tocando a palma + 4 dedos na frente do cabo.
        (
            "LuvaDedoEsq",
            (0.028, 0.058, 0.12),
            (-0.429, -0.203, 0.56),
            escuro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "LuvaDedoDir",
            (0.028, 0.058, 0.12),
            (-0.351, -0.203, 0.56),
            escuro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "LuvaDedo1",
            (0.106, 0.05, 0.024),
            (-0.39, -0.257, 0.512),
            escuro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "LuvaDedo2",
            (0.106, 0.05, 0.024),
            (-0.39, -0.257, 0.544),
            escuro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "LuvaDedo3",
            (0.106, 0.05, 0.024),
            (-0.39, -0.257, 0.576),
            escuro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        (
            "LuvaDedo4",
            (0.106, 0.05, 0.024),
            (-0.39, -0.257, 0.608),
            escuro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
        # v5: polegar opositor na face direita do cabo (folga validada <= 2 mm).
        (
            "LuvaPolegar",
            (0.036, 0.075, 0.055),
            (-0.3465, -0.2075, 0.65),
            escuro,
            "Hand_R",
            (0.0, 0.0, 0.0),
        ),
    ]

    partes: list[bpy.types.Object] = []
    for nome, dims, centro, mat, osso, rot in pecas:
        # Chanfro proporcional ao tamanho da peca (leitura de luz sem perder low-poly).
        bevel = max(0.006, min(0.018, min(dims) * 0.16))
        bevel_segmentos = 1
        # v4/v5: dedos da luva com chanfro maior em 2 segmentos (mais arredondados, mesma caixa).
        if nome in ("LuvaDedo1", "LuvaDedo2", "LuvaDedo3", "LuvaDedo4"):
            bevel = 0.010
            bevel_segmentos = 2
        # v5: polegar opositor com chanfro de 9 mm em 2 segmentos.
        elif nome == "LuvaPolegar":
            bevel = 0.009
            bevel_segmentos = 2
        obj = adicionar_mesh(
            nome,
            "cubo",
            mat,
            colecao,
            localizacao=centro,
            rotacao=rot,
            escala=dims,
            bevel=bevel,
            bevel_segmentos=bevel_segmentos,
        )
        grupo = obj.vertex_groups.new(name=osso)
        grupo.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        partes.append(obj)

    # Cabeca arqueada da picareta (loft dourado), ponta de aco e ponta de cristal.
    perfil_hex = [
        (0.0, 1.0),
        (-0.85, 0.35),
        (-0.9, -0.55),
        (0.0, -1.0),
        (0.9, -0.55),
        (0.85, 0.35),
    ]
    perfil_diamante = [(0.0, 1.0), (-1.0, 0.0), (0.0, -1.0), (1.0, 0.0)]
    y_ferramenta = -0.206
    ferramentas_custom: list[
        tuple[
            str,
            bpy.types.Material,
            list[tuple[float, float, float, float, float]],
            list[tuple[float, float]] | None,
        ]
    ] = [
        # Arco da cabeca: sobe no centro e afina para as duas extremidades.
        (
            "CabecaPicaretaArco",
            ouro,
            [
                (-0.585, y_ferramenta, 0.870, 0.030, 0.034),
                (-0.525, y_ferramenta, 0.905, 0.040, 0.050),
                (-0.390, y_ferramenta, 0.932, 0.050, 0.062),
                (-0.285, y_ferramenta, 0.905, 0.040, 0.048),
                (-0.195, y_ferramenta, 0.875, 0.030, 0.032),
            ],
            perfil_hex,
        ),
        # Ponta de aco (esquerda): ponta afiada e facetada descendo em curva.
        (
            "PontaPicaretaAco",
            metal_claro,
            [
                (-0.585, y_ferramenta, 0.870, 0.030, 0.034),
                (-0.655, y_ferramenta, 0.850, 0.022, 0.026),
                (-0.705, y_ferramenta, 0.832, 0.012, 0.014),
                (-0.750, y_ferramenta, 0.812, 0.002, 0.002),
            ],
            perfil_diamante,
        ),
        # Soquete dourado da ponta de cristal (direita).
        (
            "SoqueteCristal",
            ouro,
            [
                (-0.195, y_ferramenta, 0.875, 0.030, 0.032),
                (-0.150, y_ferramenta, 0.878, 0.034, 0.038),
                (-0.112, y_ferramenta, 0.880, 0.024, 0.028),
            ],
            perfil_hex,
        ),
        # Ponta de cristal de Eter (ciano emissivo) encaixada no soquete.
        (
            "PontaCristalEter",
            visor,
            [
                (-0.150, y_ferramenta, 0.878, 0.030, 0.034),
                (-0.100, y_ferramenta, 0.884, 0.026, 0.030),
                (-0.055, y_ferramenta, 0.892, 0.016, 0.019),
                (-0.015, y_ferramenta, 0.900, 0.002, 0.002),
            ],
            perfil_diamante,
        ),
    ]
    for nome, mat, estacoes, perfil in ferramentas_custom:
        obj = adicionar_loft(nome, mat, colecao, estacoes, perfil=perfil)
        grupo = obj.vertex_groups.new(name="Hand_R")
        grupo.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        partes.append(obj)

    folga_v4 = validar_folga_luva_cabo(partes)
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

    # idle: 30 frames em loop, respiracao suave, bracos e punho com balanco minimo.
    idle = nova_acao("idle")
    chaves_idle = [
        (
            1,
            {
                "Root": {"local": (0.0, 0.0, 0.0)},
                "Torso": {"eixo": "Z", "angulo": math.radians(0)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(4)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-4)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(0)},
                "Head": {"eixo": "Z", "angulo": math.radians(0)},
            },
        ),
        (
            15,
            {
                "Root": {"local": (0.0, 0.018, 0.0)},
                "Torso": {"eixo": "Z", "angulo": math.radians(2)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-3)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(6)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(-3)},
                "Head": {"eixo": "Z", "angulo": math.radians(-2)},
            },
        ),
        (
            30,
            {
                "Root": {"local": (0.0, 0.0, 0.0)},
                "Torso": {"eixo": "Z", "angulo": math.radians(0)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(4)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-4)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(0)},
                "Head": {"eixo": "Z", "angulo": math.radians(0)},
            },
        ),
    ]
    for frame, poses in chaves_idle:
        criar_chave_pose(arm_obj, frame, poses)

    # minerar: 30 frames em loop; prepara, ergue a picareta (f8), golpeia (f12) e recupera.
    # v5: Root.local.y compensa a flexao das pernas para a bota nao afundar (validado por depsgraph).
    minerar = nova_acao("minerar")
    chaves_minerar = [
        (
            1,
            {
                "Root": {"local": (0.0, 0.015, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(6)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-20)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-32)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(-8)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-6)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(5)},
            },
        ),
        (
            8,
            {
                "Root": {"local": (0.0, 0.0125, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(-8)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-95)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-142)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(-18)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-4)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(4)},
            },
        ),
        (
            12,
            {
                "Root": {"local": (0.0, 0.024, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(22)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-45)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-26)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(14)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-12)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(10)},
            },
        ),
        (
            18,
            {
                "Root": {"local": (0.0, 0.019, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(12)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-38)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-48)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(4)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-8)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(7)},
            },
        ),
        (
            24,
            {
                "Root": {"local": (0.0, 0.017, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(8)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-26)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-38)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(-4)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-7)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(6)},
            },
        ),
        (
            30,
            {
                "Root": {"local": (0.0, 0.015, 0.0)},
                "Torso": {"eixo": "X", "angulo": math.radians(6)},
                "Arm_L": {"eixo": "X", "angulo": math.radians(-20)},
                "Arm_R": {"eixo": "X", "angulo": math.radians(-32)},
                "Hand_R": {"eixo": "X", "angulo": math.radians(-8)},
                "Leg_L": {"eixo": "X", "angulo": math.radians(-6)},
                "Leg_R": {"eixo": "X", "angulo": math.radians(5)},
            },
        ),
    ]
    for frame, poses in chaves_minerar:
        criar_chave_pose(arm_obj, frame, poses)

    altura_minerar = validar_altura_minerar(arm_obj, corpo, minerar)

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
        "ferramenta": {
            "osso": "Hand_R",
            "observacao": "v5: cabo curto com folga de 2 mm da palma (sem atravessar a mao), luva em C com 4 dedos arredondados (bevel 10 mm, 2 segmentos) + polegar opositor (bevel 9 mm, 2 segmentos; folga <= 2 mm do cabo), cabeca arqueada com ponta de aco e ponta de cristal de Eter",
            "folga_luva_cabo_v4": folga_v4,
        },
        "folga_polegar_cabo_v5": {
            "folga_m": folga_v4["folga_polegar_cabo_m"],
            "regra": folga_v4["regra_polegar"],
        },
        "validacao_altura_minerar": altura_minerar,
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
    asset: bpy.types.Object,
    arm_obj: bpy.types.Object,
    acao_minerar: bpy.types.Action,
    caminho_render: Path,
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

    chao_mat = criar_material("Preview_Chao", (11, 16, 28), rugosidade=0.78)
    chao = adicionar_mesh(
        "Preview_Chao",
        "cubo",
        chao_mat,
        cena.collection,
        localizacao=(0.5, 0.0, -0.02),
        escala=(20.0, 14.0, 0.04),
    )
    chao.name = "Preview_Chao"

    # Mundo escuro com atmosfera azul-noite do Aether Forge.
    mundo = bpy.data.worlds.new("Preview_Mundo")
    # Blender 5.x: guarda contra deprecation quando a arvore de nos ja existe.
    if mundo.node_tree is None:
        mundo.use_nodes = True
    if mundo.node_tree is None:
        raise RuntimeError("Mundo de preview sem node_tree apos inicializar nos")
    fundo = mundo.node_tree.nodes.get("Background")
    if fundo is None:
        raise RuntimeError("Mundo de preview sem no Background")
    fundo.inputs["Color"].default_value = (0.012, 0.018, 0.045, 1.0)
    fundo.inputs["Strength"].default_value = 0.4
    cena.world = mundo

    # Camera em tres-quartos enquadrando asset + minerador.
    cam_data = bpy.data.cameras.new("Preview_Camera")
    cam_obj = bpy.data.objects.new("Preview_Camera", cam_data)
    cena.collection.objects.link(cam_obj)
    cam_obj.location = (4.6, -9.2, 4.25)
    alvo = Vector((0.45, 0.0, 1.05))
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
        950.0,
        (1.0, 0.88, 0.72),
        5.0,
    )
    criar_area(
        "Fill_Ciano",
        (-5.0, -3.0, 3.8),
        Vector((-0.8, 0.0, 0.8)),
        560.0,
        (0.42, 0.82, 1.0),
        4.5,
    )
    criar_area(
        "Rim_Roxo",
        (-2.8, 4.5, 4.2),
        Vector((-1.75, 0.0, 1.3)),
        1050.0,
        (0.62, 0.42, 1.0),
        3.2,
    )
    criar_area(
        "Rim_Ciano",
        (4.8, 4.8, 4.6),
        Vector((2.45, 0.0, 1.2)),
        1150.0,
        (0.3, 0.86, 1.0),
        3.2,
    )

    # Luz pontual no nucleo do cristal para reforcar a emissao no pedestal.
    luz_nucleo = bpy.data.lights.new("Luz_NucleoEter", type="POINT")
    luz_nucleo.energy = 70.0
    luz_nucleo.color = (0.35, 0.9, 1.0)
    luz_nucleo.shadow_soft_size = 0.25
    obj_luz = bpy.data.objects.new("Luz_NucleoEter", luz_nucleo)
    cena.collection.objects.link(obj_luz)
    obj_luz.location = (-1.75, -0.45, 1.35)

    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 48
    cena.cycles.use_denoising = True
    cena.render.resolution_x = 1280
    cena.render.resolution_y = 720
    cena.render.resolution_percentage = 100
    cena.render.image_settings.file_format = "PNG"
    cena.render.filepath = str(caminho_render)
    cena.render.film_transparent = False
    try:
        cena.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass


def renderizar_closeup_mao(
    arm_obj: bpy.types.Object, caminho: Path, variante: str = "frente"
) -> None:
    """Close-ups da mao direita + picareta em dois angulos para provar zero clipping."""
    cena = bpy.context.scene
    cena.frame_set(10)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    arm_eval = arm_obj.evaluated_get(dg)
    mao = arm_eval.pose.bones["Hand_R"]
    alvo = arm_eval.matrix_world @ mao.head
    ponto = alvo + Vector((-0.06, -0.2, 0.15))
    cam_obj = cena.camera
    if cam_obj is None:
        return
    if variante == "lado":
        # Angulo alternativo (outro lado do punho) para conferir a folga mao/cabo.
        cam_obj.location = ponto + Vector((1.05, -1.45, 0.55))
        cam_obj.data.lens = 56.0
    elif variante == "traseiro":
        # Por tras do punho (lado externo): confere o verso dos dedos e o cabo.
        cam_obj.location = ponto + Vector((-0.78, 1.12, 0.34))
        cam_obj.data.lens = 60.0
    else:
        cam_obj.location = ponto + Vector((-1.0, -1.55, 0.42))
        cam_obj.data.lens = 58.0
    olhar = ponto - cam_obj.location
    cam_obj.rotation_euler = olhar.to_track_quat("-Z", "Y").to_euler()
    cena.render.filepath = str(caminho)
    bpy.ops.render.render(write_still=True)


def renderizar_anim_minerar_contato(arm_obj: bpy.types.Object, caminho: Path) -> None:
    """v5: render 3/4 dedicado do frame 12 (contato do golpe) do minerador."""
    cena = bpy.context.scene
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    anim = arm_obj.animation_data
    assert anim is not None
    for trilha in anim.nla_tracks:
        trilha.mute = True
    acao = bpy.data.actions.get("minerar")
    if acao is None:
        raise RuntimeError("v5: acao minerar ausente para o render de contato")
    anim.action = acao
    if hasattr(acao, "slots") and len(acao.slots) > 0:
        anim.action_slot = acao.slots[0]
    cena.frame_set(12)
    cam_obj = cena.camera
    if cam_obj is None:
        raise RuntimeError("v5: camera ausente para o render de contato")
    alvo = Vector((arm_obj.location.x, -0.28, 0.98))
    cam_obj.location = alvo + Vector((-2.5, -4.3, 1.75))
    cam_obj.rotation_euler = (
        (alvo - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    )
    cam_obj.data.lens = 42.0
    cena.render.filepath = str(caminho)
    bpy.ops.render.render(write_still=True)


def main() -> None:
    args = ler_argumentos()
    variante = args.variante
    caminhos = caminhos_variante(variante)
    PASTA_ASSETS.mkdir(parents=True, exist_ok=True)
    PASTA_RENDER.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    cena = bpy.context.scene
    cena.unit_settings.system = "METRIC"
    cena.unit_settings.scale_length = 1.0

    asset, resumo_asset = construir_minicristal()

    caminho_glb = caminhos["glb"]
    caminho_fbx_asset = caminhos["fbx_asset"]
    assert caminho_glb is not None and caminho_fbx_asset is not None
    exportar_glb(asset, caminho_glb)
    exportar_fbx_asset(asset, caminho_fbx_asset)

    arm_obj, corpo, resumo_rig = construir_rig()
    caminho_fbx_rig = caminhos["fbx_rig"]
    assert caminho_fbx_rig is not None
    exportar_fbx_rig(arm_obj, corpo, caminho_fbx_rig)

    acao_minerar = bpy.data.actions["minerar"]
    caminho_render = caminhos["render"]
    assert caminho_render is not None
    preparar_cena_render(asset, arm_obj, acao_minerar, caminho_render)

    caminho_blend = caminhos["blend"]
    assert caminho_blend is not None
    bpy.ops.wm.save_as_mainfile(filepath=str(caminho_blend))
    bpy.ops.render.render(write_still=True)
    caminho_closeup = caminhos["closeup_frente"]
    caminho_closeup_alt = caminhos["closeup_lado"]
    caminho_closeup_tras = caminhos["closeup_traseiro"]
    assert (
        caminho_closeup is not None
        and caminho_closeup_alt is not None
        and caminho_closeup_tras is not None
    )
    renderizar_closeup_mao(arm_obj, caminho_closeup, "frente")
    renderizar_closeup_mao(arm_obj, caminho_closeup_alt, "lado")
    renderizar_closeup_mao(arm_obj, caminho_closeup_tras, "traseiro")
    caminho_contato = caminhos["contato"]
    if caminho_contato is not None:
        renderizar_anim_minerar_contato(arm_obj, caminho_contato)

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
        "variante": variante,
        "asset": resumo_asset,
        "rig": resumo_rig,
        "melhorias_v5": {
            "luva": "polegar opositor LuvaPolegar (bevel 9 mm, 2 segmentos) na face direita do cabo com folga <= 2 mm, somado aos 4 dedos arredondados existentes",
            "animacao": "Root.local.y positivo por chave em minerar para a bota nao afundar; validacao por depsgraph em passos de 0,5 frame aceita minimo >= -0,002 m",
            "render": "variante v5 em arquivos sufixados (assets/blend/render/closeups/contato/resumo) sem sobrescrever os artefatos v4",
            "blender_5_3": "guarda de use_nodes em Material e World (sem DeprecationWarning)",
        },
        "melhorias_v2": {
            "minerador": "ossos Hand_L/Hand_R; picareta presa ao Hand_R a frente do bracelete dourado; chanfros leves; poses idle/minerar revisadas",
            "cristal": "facetas ciano/roxo mais profundas, nucleo emissivo, aro dourado metalico duplo e rim lights ciano/roxo",
        },
        "melhorias_v3": {
            "picareta": "cabeca arqueada facetada (loft dourado) com ponta de aco afiada e ponta de cristal de Eter ciano emissiva; soquete e aro dourado no encontro cabo-cabeca",
            "encaixe_mao": "cabo curto com folga de 2 mm da palma (nao atravessa a MaoDir), luva em C com duas laterais e 4 dedos na frente do cabo, pomo dourado; zero clipping",
            "validacao": "render principal v3 + close-up v3 em dois angulos (frente e lado)",
        },
        "skills_core": [
            "blender-director",
            "lowpoly-style",
            "stylized-style",
            "prop-artist",
            "character-artist",
            "creature-artist",
            "materials",
            "uv-workflow",
            "rigging",
            "animation",
            "lighting",
            "asset-optimization",
            "qa-review",
            "export-pipeline",
            "lookdev",
        ],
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
                "caminho": str(caminho_render),
                "bytes": caminho_render.stat().st_size,
            },
            "render_closeup": {
                "caminho": str(caminho_closeup),
                "bytes": caminho_closeup.stat().st_size,
            },
            "render_closeup_alt": {
                "caminho": str(caminho_closeup_alt),
                "bytes": caminho_closeup_alt.stat().st_size,
            },
            "render_closeup_tras": {
                "caminho": str(caminho_closeup_tras),
                "bytes": caminho_closeup_tras.stat().st_size,
            },
            **(
                {
                    "render_contato": {
                        "caminho": str(caminho_contato),
                        "bytes": caminho_contato.stat().st_size,
                    }
                }
                if caminho_contato is not None
                else {}
            ),
        },
        "convencao": {
            "unidade": "1 unidade Blender = 1 metro; studs esperados = metros / 0,28",
            "eixos_fbx": "axis_forward=-Z, axis_up=Y",
            "eixos_glb": "glTF +Y Up (export_yup=True)",
            "correcao_escala_roblox": "GLB costuma chegar 1 m = 1 stud (3,57x menor); FBX costuma chegar 1 cm = 1 stud (28x maior)",
        },
    }
    caminho_resumo = caminhos["resumo"]
    assert caminho_resumo is not None
    caminho_resumo.write_text(
        json.dumps(saida, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print("AETHER_BLENDER_RESUMO=" + json.dumps(saida, ensure_ascii=False))


if __name__ == "__main__":
    main()
