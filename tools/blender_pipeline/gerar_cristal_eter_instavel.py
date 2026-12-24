#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Cristal de Eter Instavel v3.1 (low-poly facetado) para o SANTUARIO Z2.

Uso (headless):
    blender.exe --background --python tools/blender_pipeline/gerar_cristal_eter_instavel.py

Saidas (nao versionadas, ver .gitignore):
    assets/blender_src/cristal_eter_instavel.glb
    assets/blender_src/cristal_eter_instavel.fbx
    assets/blender_src/cristal_eter_instavel.blend
    debug_screenshots/tooling/blender_cristal_instavel_v3_1.png
    debug_screenshots/tooling/blender_cristal_instavel_v3_1_alt.png
    debug_screenshots/tooling/blender_cristal_instavel_v3_1_lado.png
    debug_screenshots/tooling/blender_cristal_instavel_v3_1_topo.png
    debug_screenshots/tooling/blender_cristal_instavel_v3_1_comparativo.png
    debug_screenshots/tooling/blender_cristal_instavel_resumo.json

Convencoes:
    - 1 unidade Blender = 1 metro; 1 stud Roblox ~= 0,28 m (studs = metros / 0,28).
    - Base exata em Z=0, pivo centralizado em (0,0,0), frente -Y.
    - Candidato para teste em sandbox no Studio; nao substitui ModelFactory/Assets3D.

v2 (22/12/2026): substitui os paineis hexagonais ocos + cone + tabuas da v1 por
um aglomerado macico assimetrico: nucleo facetado grande, 7 espigões pontudos
inclinados em angulos variados, veios/fissuras emissivos ciano (#64E1FF) e
violeta (#A855F7), 5 estilhacos bipiramidais em orbita inclinada e anel dourado
metalico inclinado/fragmentado sobre pedestal hexagonal escalonado com runas.

v3.1 (23/12/2026): anel dourado com raio maior, centro ajustado e inclinacao mais
suave; validacao geometrica obrigatoria recorta cada triangulo dos cristais,
veios, fragmentos e pedestal na faixa inclinada do anel e exige folga positiva
antes de exportar ou renderizar. Renders: frente, tras, lado, topo e comparativo.
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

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


# ---------------------------------------------------------------------------
# Malhas customizadas (cristais facetados, veios e anel fragmentado)
# ---------------------------------------------------------------------------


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


def base_ortonormal(direcao: Vector) -> tuple[Vector, Vector, Vector]:
    d = Vector(direcao).normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(d.z) < 0.92 else Vector((1.0, 0.0, 0.0))
    u = d.cross(ref).normalized()
    v = d.cross(u).normalized()
    return d, u, v


def raio_no_ponto(t: float, comprimento: float, raio: float) -> float:
    """Raio aproximado do cristal (bipiramide alongado) na altura t."""
    f = max(0.0, min(1.0, t / comprimento))
    if f <= 0.25:
        return raio * (f / 0.25)
    if f <= 0.58:
        return raio * (1.0 - 0.28 * ((f - 0.25) / 0.33))
    return raio * 0.72 * (1.0 - ((f - 0.58) / 0.42))


def criar_cristal(
    nome: str,
    material: bpy.types.Material,
    colecao: bpy.types.Collection,
    base: tuple[float, float, float],
    direcao: tuple[float, float, float],
    comprimento: float,
    raio: float,
    *,
    lados: int = 6,
    torcao: float = 0.22,
    seed: int = 0,
    ponta: float = 0.0,
) -> bpy.types.Object:
    """Cristal pontudo: ponta inferior, dois aneis facetados irregulares e ponta afiada."""
    rng = random.Random(seed)
    d = Vector(direcao).normalized()
    q = Vector((0.0, 0.0, 1.0)).rotation_difference(d)
    origem = Vector(base)

    aneis = [(comprimento * 0.25, raio, 0.0), (comprimento * 0.58, raio * 0.72, torcao)]
    verts: list[Vector] = [origem.copy()]
    for zi, ri, twist in aneis:
        for i in range(lados):
            ang = (2.0 * math.pi * i) / lados + twist
            rr = ri * (1.0 + rng.uniform(-0.16, 0.16))
            local = Vector((math.cos(ang) * rr, math.sin(ang) * rr, zi))
            verts.append(origem + q @ local)

    topo_local = Vector(
        (
            rng.uniform(-0.10, 0.10) * raio + ponta * raio * 0.25,
            rng.uniform(-0.10, 0.10) * raio,
            comprimento,
        )
    )
    verts.append(origem + q @ topo_local)

    faces: list[tuple[int, ...]] = []
    for i in range(lados):
        faces.append((0, 1 + i, 1 + (i + 1) % lados))
    off2 = 1 + lados
    for i in range(lados):
        faces.append((1 + i, 1 + (i + 1) % lados, off2 + (i + 1) % lados, off2 + i))
    topo_idx = 1 + 2 * lados
    for i in range(lados):
        faces.append((off2 + i, off2 + (i + 1) % lados, topo_idx))
    return adicionar_malha_custom(nome, verts, faces, material, colecao)


def criar_bipiramide(
    nome: str,
    material: bpy.types.Material,
    colecao: bpy.types.Collection,
    centro: tuple[float, float, float],
    direcao: tuple[float, float, float],
    comprimento: float,
    raio: float,
    *,
    lados: int = 4,
    seed: int = 0,
) -> bpy.types.Object:
    """Estilhaco angular (bipiramide) solto em orbita, sem faces fechadas ocas."""
    rng = random.Random(seed)
    d = Vector(direcao).normalized()
    q = Vector((0.0, 0.0, 1.0)).rotation_difference(d)
    origem = Vector(centro)
    metade = comprimento * 0.5
    verts: list[Vector] = [origem + q @ Vector((0.0, 0.0, -metade))]
    for i in range(lados):
        ang = (2.0 * math.pi * i) / lados
        rr = raio * (1.0 + rng.uniform(-0.18, 0.18))
        local = Vector(
            (math.cos(ang) * rr, math.sin(ang) * rr, rng.uniform(-0.08, 0.08))
        )
        verts.append(origem + q @ local)
    verts.append(
        origem
        + q
        @ Vector(
            (
                rng.uniform(-0.15, 0.15) * raio,
                rng.uniform(-0.15, 0.15) * raio,
                metade * (0.9 + rng.uniform(0.0, 0.2)),
            )
        )
    )
    faces: list[tuple[int, ...]] = []
    topo = 1 + lados
    for i in range(lados):
        faces.append((0, 1 + i, 1 + (i + 1) % lados))
        faces.append((1 + i, topo, 1 + (i + 1) % lados))
    return adicionar_malha_custom(nome, verts, faces, material, colecao)


def criar_veia(
    nome: str,
    material: bpy.types.Material,
    colecao: bpy.types.Collection,
    base_cristal: tuple[float, float, float],
    direcao: tuple[float, float, float],
    comprimento_cristal: float,
    raio_cristal: float,
    t_ini: float,
    t_fim: float,
    alvo_radial: tuple[float, float, float],
    *,
    raio_veia: float = 0.11,
    seed: int = 0,
) -> bpy.types.Object:
    """Veio/fissura emissivo encostado na face do cristal (faisca ciano ou violeta)."""
    d, u, v = base_ortonormal(Vector(direcao))
    alvo = Vector(alvo_radial).normalized()
    ang = math.atan2(alvo.dot(v), alvo.dot(u))
    radial = u * math.cos(ang) + v * math.sin(ang)
    folga = studs(0.07)
    r_ini = raio_no_ponto(t_ini, comprimento_cristal, raio_cristal) + folga
    r_fim = raio_no_ponto(t_fim, comprimento_cristal, raio_cristal) + folga
    inicio = Vector(base_cristal) + d * t_ini + radial * r_ini
    inclinacao = (r_ini - r_fim) / max(0.001, t_fim - t_ini)
    return criar_cristal(
        nome,
        material,
        colecao,
        tuple(inicio),
        tuple(d - radial * inclinacao),
        t_fim - t_ini,
        raio_veia,
        lados=4,
        torcao=0.0,
        seed=seed,
    )


def criar_arco_anel(
    nome: str,
    material: bpy.types.Material,
    colecao: bpy.types.Collection,
    raio_maior: float,
    raio_menor: float,
    ang_ini_deg: float,
    ang_fim_deg: float,
    segmentos: int,
    centro: tuple[float, float, float],
    rotacao: tuple[float, float, float],
    *,
    lados_secao: int = 4,
) -> bpy.types.Object:
    """Arco de anel (toroide de secao quadrada) para o aro dourado fragmentado."""
    matriz = Euler(rotacao, "XYZ").to_matrix().to_4x4()
    trans = Matrix.Translation(Vector(centro)) @ matriz
    aneis: list[list[Vector]] = []
    for s in range(segmentos + 1):
        a = math.radians(ang_ini_deg + (ang_fim_deg - ang_ini_deg) * (s / segmentos))
        c = Vector((math.cos(a), math.sin(a), 0.0))
        normal = c.copy()
        binorm = Vector((0.0, 0.0, 1.0))
        p = c * raio_maior
        anel: list[Vector] = []
        for k in range(lados_secao):
            phi = (2.0 * math.pi * k) / lados_secao + math.pi / 4.0
            anel.append(
                trans
                @ (
                    p
                    + normal * (raio_menor * math.cos(phi))
                    + binorm * (raio_menor * math.sin(phi))
                )
            )
        aneis.append(anel)
    verts: list[Vector] = []
    for anel in aneis:
        verts.extend(anel)
    faces: list[tuple[int, ...]] = []
    for s in range(segmentos):
        a0 = s * lados_secao
        a1 = (s + 1) * lados_secao
        for k in range(lados_secao):
            faces.append(
                (a0 + k, a0 + (k + 1) % lados_secao, a1 + (k + 1) % lados_secao, a1 + k)
            )
    faces.append(tuple(reversed(range(lados_secao))))
    ultimo = segmentos * lados_secao
    faces.append(tuple(ultimo + k for k in range(lados_secao)))
    return adicionar_malha_custom(nome, verts, faces, material, colecao)


# ---------------------------------------------------------------------------
# Construcao do asset
# ---------------------------------------------------------------------------


def _recortar_faixa_slab(pontos: list[Vector], meia: float) -> list[Vector]:
    """Recorta um poligono 3D na faixa axial local |z| <= meia do plano do anel."""

    def recortar(
        entrada: list[Vector], limite: float, manter_acima: bool
    ) -> list[Vector]:
        if not entrada:
            return []
        saida: list[Vector] = []
        anterior = entrada[-1]
        dentro_ant = anterior.z >= limite if manter_acima else anterior.z <= limite
        for atual in entrada:
            dentro_atu = atual.z >= limite if manter_acima else atual.z <= limite
            if dentro_atu != dentro_ant:
                t = (limite - anterior.z) / (atual.z - anterior.z)
                saida.append(anterior.lerp(atual, t))
            if dentro_atu:
                saida.append(atual)
            anterior = atual
            dentro_ant = dentro_atu
        return saida

    return recortar(recortar(pontos, -meia, True), meia, False)


def _analisar_folga_anel(
    objetos_anel: list[bpy.types.Object],
    objetos_runas: list[bpy.types.Object],
    objetos_obstaculo: list[bpy.types.Object],
    centro: tuple[float, float, float],
    rotacao: tuple[float, float, float],
    meia_faixa: float,
) -> dict:
    """Calcula a folga real na faixa inclinada do anel contra cristais/fragmentos/pedestal.

    Todo trecho de obstaculo dentro da faixa axial |z_local| <= meia_faixa precisa
    ficar dentro do raio interno do anel (folga positiva = anel orbita livre).
    """
    matriz_anel = (
        Matrix.Translation(Vector(centro)) @ Euler(rotacao, "XYZ").to_matrix().to_4x4()
    )
    inv_anel = matriz_anel.inverted()

    def raio_interno_objetos(objetos: list[bpy.types.Object]) -> float:
        menor = float("inf")
        for obj in objetos:
            m = inv_anel @ obj.matrix_world
            for vertice in obj.data.vertices:
                p = m @ vertice.co
                menor = min(menor, math.hypot(p.x, p.y))
        return menor

    raio_interno_anel = raio_interno_objetos(objetos_anel)
    raio_interno_runas = raio_interno_objetos(objetos_runas)

    def extremo_axial_objetos(objetos: list[bpy.types.Object]) -> float:
        maior = 0.0
        for obj in objetos:
            m = inv_anel @ obj.matrix_world
            for vertice in obj.data.vertices:
                maior = max(maior, abs((m @ vertice.co).z))
        return maior

    meia_faixa_efetiva = max(meia_faixa, extremo_axial_objetos(objetos_runas))

    depsgraph = bpy.context.evaluated_depsgraph_get()
    maior_rho = 0.0
    critico = {"objeto": "", "ponto_local": [0.0, 0.0, 0.0]}
    for obj in objetos_obstaculo:
        avaliado = obj.evaluated_get(depsgraph)
        malha = avaliado.to_mesh()
        try:
            malha.calc_loop_triangles()
            m = inv_anel @ obj.matrix_world
            for tri in malha.loop_triangles:
                pontos = [m @ malha.vertices[i].co for i in tri.vertices]
                recortado = _recortar_faixa_slab(pontos, meia_faixa_efetiva)
                for p in recortado:
                    rho = math.hypot(p.x, p.y)
                    if rho > maior_rho:
                        maior_rho = rho
                        critico = {
                            "objeto": obj.name,
                            "ponto_local": [
                                round(p.x, 4),
                                round(p.y, 4),
                                round(p.z, 4),
                            ],
                        }
        finally:
            avaliado.to_mesh_clear()

    folga_anel = raio_interno_anel - maior_rho
    folga_orbitas = raio_interno_runas - maior_rho
    folga_minima = min(folga_anel, folga_orbitas)
    return {
        "raio_interno_anel_m": round(raio_interno_anel, 4),
        "raio_interno_runas_m": round(raio_interno_runas, 4),
        "meia_faixa_verificada_m": round(meia_faixa_efetiva, 4),
        "maior_raio_obstaculo_na_faixa_m": round(maior_rho, 4),
        "folga_anel_m": round(folga_anel, 4),
        "folga_orbitas_m": round(folga_orbitas, 4),
        "folga_minima_m": round(folga_minima, 4),
        "ponto_critico": critico,
        "aprovado": folga_minima > 0.0,
    }


def construir_cristal_instavel() -> tuple[bpy.types.Object, dict]:
    colecao = bpy.data.collections.new("Aether_CristalEterInstavel")
    bpy.context.scene.collection.children.link(colecao)

    pedra = criar_material(
        "Aether_PedraEscura", (32, 36, 58), metalico=0.16, rugosidade=0.72
    )
    ouro = criar_material("Aether_Ouro", (255, 186, 48), metalico=0.95, rugosidade=0.24)
    cristal = criar_material(
        "Aether_CristalEterInstavel",
        (12, 86, 132),
        metalico=0.05,
        rugosidade=0.14,
        emissao=(30, 160, 214),
        forca_emissao=0.42,
    )
    cristal_escuro = criar_material(
        "Aether_CristalEterInstavelEscuro",
        (8, 40, 82),
        rugosidade=0.18,
        emissao=(16, 62, 138),
        forca_emissao=0.22,
    )
    nucleo = criar_material(
        "Aether_CristalNucleo",
        (100, 228, 252),
        rugosidade=0.1,
        emissao=(100, 225, 255),
        forca_emissao=2.4,
    )
    runa = criar_material(
        "Aether_RunaVioleta",
        (146, 68, 232),
        rugosidade=0.16,
        emissao=(168, 85, 247),
        forca_emissao=2.0,
    )

    partes: list[bpy.types.Object] = []

    # --- Pedestal hexagonal escalonado (base exata em Z=0) ---
    partes.append(
        adicionar_mesh(
            "BaseEterInferior",
            "cilindro",
            pedra,
            colecao,
            localizacao=(0.0, 0.0, studs(0.3)),
            vertices=6,
            raio=studs(5.6),
            profundidade=studs(0.6),
            bevel=0.03,
        )
    )
    # Aro dourado metálico entre os dois degraus.
    partes.append(
        adicionar_mesh(
            "AroBaseOuro",
            "cilindro",
            ouro,
            colecao,
            localizacao=(0.0, 0.0, studs(0.62)),
            vertices=6,
            raio=studs(5.32),
            profundidade=studs(0.14),
            bevel=0.015,
        )
    )
    partes.append(
        adicionar_mesh(
            "BaseEterSuperior",
            "cilindro",
            pedra,
            colecao,
            localizacao=(0.0, 0.0, studs(0.92)),
            rotacao=(0.0, 0.0, math.radians(30)),
            vertices=6,
            raio=studs(4.55),
            profundidade=studs(0.48),
            bevel=0.025,
        )
    )
    partes.append(
        adicionar_mesh(
            "BaseEterTopo",
            "cilindro",
            pedra,
            colecao,
            localizacao=(0.0, 0.0, studs(1.2)),
            vertices=6,
            raio=studs(3.75),
            profundidade=studs(0.14),
            bevel=0.015,
        )
    )

    # Runas violeta embutidas no topo do pedestal.
    for i in range(6):
        ang = i * math.pi / 3 + math.radians(30)
        raio_runa = studs(3.05)
        partes.append(
            adicionar_mesh(
                f"RunaEter{i + 1}",
                "cubo",
                runa,
                colecao,
                localizacao=(
                    math.cos(ang) * raio_runa,
                    math.sin(ang) * raio_runa,
                    studs(1.27),
                ),
                rotacao=(0.0, 0.0, ang),
                escala=(studs(0.34), studs(0.2), studs(0.1)),
                bevel=0.006,
            )
        )

    # --- Anel dourado inclinado e fragmentado na base do cristal ---
    # v3.1: raio ampliado + centro mais alto + inclinacao suave para orbitar livre
    # de TODOS os cristais/fragmentos/pedestal (folga verificada geometricamente).
    anel_centro = (0.0, 0.0, studs(3.55))
    anel_rot = (math.radians(16.0), math.radians(-10.0), 0.0)
    anel_raio_maior = studs(6.35)
    anel_secao_raio = studs(0.14)
    arcos = [(-15.0, 92.0, 10), (118.0, 224.0, 10), (248.0, 336.0, 8)]
    for idx, (a_ini, a_fim, segs) in enumerate(arcos):
        partes.append(
            criar_arco_anel(
                f"AroEnergiaArco{idx + 1}",
                ouro,
                colecao,
                anel_raio_maior,
                anel_secao_raio,
                a_ini,
                a_fim,
                segs,
                anel_centro,
                anel_rot,
            )
        )
    # Runas-diamante flutuando nos vaos do anel.
    for idx, ang_deg in enumerate((104.0, 236.0, 342.0)):
        a = math.radians(ang_deg)
        pos_local = Vector(
            (math.cos(a) * anel_raio_maior, math.sin(a) * anel_raio_maior, 0.0)
        )
        pos = (
            Matrix.Translation(Vector(anel_centro))
            @ Euler(anel_rot, "XYZ").to_matrix().to_4x4()
            @ pos_local
        )
        partes.append(
            criar_bipiramide(
                f"RunaAnel{idx + 1}",
                runa if idx != 1 else nucleo,
                colecao,
                tuple(pos),
                (math.cos(a), math.sin(a), 0.35),
                studs(0.58),
                studs(0.17),
                lados=4,
                seed=40 + idx,
            )
        )

    # --- Aglomerado central: nucleo macico facetado + 7 espigoes pontudos ---
    # (base, direcao, comprimento, raio, material, seed)
    nucleo_base = Vector((0.0, 0.1, 0.95))
    nucleo_dir = Vector((0.06, -0.05, 1.0)).normalized()
    nucleo_comp = 9.1
    nucleo_raio = 1.62
    partes.append(
        criar_cristal(
            "CristalNucleoCentral",
            cristal,
            colecao,
            tuple(studs(1.0) * nucleo_base),
            tuple(nucleo_dir),
            studs(nucleo_comp),
            studs(nucleo_raio),
            lados=6,
            torcao=0.26,
            seed=7,
        )
    )

    espigoes = [
        # (base studs, direcao, comprimento studs, raio studs, material, seed)
        ((-1.25, -0.95, 1.0), (-0.48, -0.28, 1.0), 5.6, 0.86, cristal_escuro, 11),
        ((1.35, -0.85, 1.0), (0.56, -0.30, 1.0), 6.5, 0.96, cristal, 12),
        ((1.75, 0.55, 0.95), (0.82, 0.26, 1.0), 4.9, 0.74, cristal_escuro, 13),
        ((0.85, 1.5, 1.0), (0.36, 0.62, 1.0), 6.9, 0.88, cristal, 14),
        ((-1.05, 1.45, 1.0), (-0.44, 0.58, 1.0), 5.4, 0.78, cristal_escuro, 15),
        ((-1.85, 0.1, 0.95), (-0.80, -0.12, 1.0), 4.5, 0.68, cristal, 16),
        ((0.15, -1.65, 0.9), (0.08, -0.70, 1.0), 3.7, 0.58, cristal_escuro, 17),
    ]
    for idx, (base_s, dir_s, comp_s, raio_s, mat, seed) in enumerate(espigoes):
        partes.append(
            criar_cristal(
                f"EspigaoEter{idx + 1}",
                mat,
                colecao,
                tuple(studs(v) for v in base_s),
                dir_s,
                studs(comp_s),
                studs(raio_s),
                lados=6,
                torcao=0.18 * (1 if idx % 2 == 0 else -1),
                seed=seed,
            )
        )

    # --- Veios/fissuras emissivos (ciano #64E1FF e violeta #A855F7) ---
    alvo_frente = (0.0, -1.0, 0.18)
    alvo_dir = (1.0, -0.15, 0.12)
    alvo_esq = (-1.0, 0.1, 0.15)
    # Nucleo central: 3 veios ciano + 2 violeta em faces diferentes.
    partes.append(
        criar_veia(
            "VeioNucleoFrente",
            nucleo,
            colecao,
            tuple(studs(1.0) * nucleo_base),
            tuple(nucleo_dir),
            studs(nucleo_comp),
            studs(nucleo_raio),
            studs(1.7),
            studs(5.6),
            alvo_frente,
            raio_veia=studs(0.17),
            seed=21,
        )
    )
    partes.append(
        criar_veia(
            "VeioNucleoDireita",
            nucleo,
            colecao,
            tuple(studs(1.0) * nucleo_base),
            tuple(nucleo_dir),
            studs(nucleo_comp),
            studs(nucleo_raio),
            studs(2.3),
            studs(5.1),
            alvo_dir,
            raio_veia=studs(0.15),
            seed=22,
        )
    )
    partes.append(
        criar_veia(
            "VeioNucleoVioleta",
            runa,
            colecao,
            tuple(studs(1.0) * nucleo_base),
            tuple(nucleo_dir),
            studs(nucleo_comp),
            studs(nucleo_raio),
            studs(1.35),
            studs(3.9),
            (-0.65, -0.75, 0.2),
            raio_veia=studs(0.16),
            seed=23,
        )
    )
    partes.append(
        criar_veia(
            "VeioNucleoVioleta2",
            runa,
            colecao,
            tuple(studs(1.0) * nucleo_base),
            tuple(nucleo_dir),
            studs(nucleo_comp),
            studs(nucleo_raio),
            studs(3.0),
            studs(5.9),
            alvo_esq,
            raio_veia=studs(0.13),
            seed=24,
        )
    )
    # Veios nos dois espigões dianteiros (mais visíveis no preview).
    for idx, (alvo, mat, t_i, t_f, raio_v) in (
        (1, (alvo_frente, nucleo, 1.4, 4.3, 0.15)),
        (3, (alvo_frente, nucleo, 1.9, 5.2, 0.16)),
        (0, ((0.0, -1.0, 0.25), runa, 1.2, 3.4, 0.13)),
        (5, ((0.0, -1.0, 0.15), runa, 1.1, 3.2, 0.13)),
    ):
        base_s, dir_s, comp_s, raio_s, _mat, _seed = espigoes[idx]
        partes.append(
            criar_veia(
                f"VeioEspigao{idx + 1}",
                mat,
                colecao,
                tuple(studs(v) for v in base_s),
                dir_s,
                studs(comp_s),
                studs(raio_s),
                studs(t_i),
                studs(t_f),
                alvo,
                raio_veia=studs(raio_v),
                seed=30 + idx,
            )
        )

    # --- Estilhacos angulares em orbita inclinada (5) ---
    orbit_ang = (22.0, 96.0, 158.0, 232.0, 304.0)
    orbit_raio = (4.15, 4.55, 4.05, 4.6, 4.0)
    orbit_mats = (cristal, runa, cristal_escuro, cristal, cristal_escuro)
    for idx, ang_deg in enumerate(orbit_ang):
        a = math.radians(ang_deg)
        raio_o = studs(orbit_raio[idx])
        centro = Vector(
            (
                math.cos(a) * raio_o,
                math.sin(a) * raio_o,
                studs(4.15 + 0.22 * orbit_raio[idx] * math.sin(a)),
            )
        )
        tang = Vector((-math.sin(a), math.cos(a), 0.0))
        radial = Vector((math.cos(a), math.sin(a), 0.0))
        dir_e = (
            tang * (0.55 if idx % 2 == 0 else -0.45)
            + Vector((0, 0, 1)) * 0.85
            + radial * 0.18
        ).normalized()
        partes.append(
            criar_bipiramide(
                f"EstilhacoOrbita{idx + 1}",
                orbit_mats[idx],
                colecao,
                tuple(centro),
                tuple(dir_e),
                studs(1.35 + 0.16 * (idx % 3)),
                studs(0.38 + 0.05 * (idx % 2)),
                lados=5 if idx % 2 == 0 else 6,
                seed=50 + idx,
            )
        )

    bpy.context.view_layer.update()
    objetos_anel = [p for p in partes if p.name.startswith("AroEnergiaArco")]
    objetos_runas = [p for p in partes if p.name.startswith("RunaAnel")]
    objetos_obstaculo = [
        p for p in partes if p not in objetos_anel and p not in objetos_runas
    ]
    folga_anel = _analisar_folga_anel(
        objetos_anel,
        objetos_runas,
        objetos_obstaculo,
        anel_centro,
        anel_rot,
        anel_secao_raio,
    )
    if not folga_anel["aprovado"]:
        raise RuntimeError(
            "Anel dourado sem folga geometrica positiva na faixa inclinada: "
            + json.dumps(folga_anel, ensure_ascii=False)
        )

    asset = juntar_objetos(partes, "CristalEterInstavel")
    asset.location = (0.0, 0.0, 0.0)
    # Escala final: pegada do pedestal em ~12,9 studs (faixa 11-13 studs).
    fator_escala = 1.15
    asset.scale = (fator_escala, fator_escala, fator_escala)
    aplicar_transformacoes(asset)
    for chave_folga in (
        "raio_interno_anel_m",
        "raio_interno_runas_m",
        "meia_faixa_verificada_m",
        "maior_raio_obstaculo_na_faixa_m",
        "folga_anel_m",
        "folga_orbitas_m",
        "folga_minima_m",
    ):
        folga_anel[chave_folga] = round(folga_anel[chave_folga] * fator_escala, 4)

    # Centraliza o pivo XY no centro do bounding box (o anel ampliado desloca o
    # centro geometrico em ~2,6 mm se nao recentralizar antes de medir o pivo).
    cantos_xy = [asset.matrix_world @ Vector(c) for c in asset.bound_box]
    centro_x = (max(c.x for c in cantos_xy) + min(c.x for c in cantos_xy)) / 2
    centro_y = (max(c.y for c in cantos_xy) + min(c.y for c in cantos_xy)) / 2
    if abs(centro_x) > 1e-7 or abs(centro_y) > 1e-7:
        asset.location.x -= centro_x
        asset.location.y -= centro_y
        aplicar_transformacoes(asset)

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
        "versao": "v3.1",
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
        "anel": {
            "centro_m": [round(v * fator_escala, 4) for v in anel_centro],
            "rotacao_deg": [16.0, -10.0, 0.0],
            "raio_maior_m": round(anel_raio_maior * fator_escala, 4),
            "raio_secao_m": round(anel_secao_raio * fator_escala, 4),
            "folga_geometrica": folga_anel,
        },
    }
    return asset, resumo


def preparar_cena_render() -> bpy.types.Object:
    cena = bpy.context.scene

    chao_mat = criar_material("Preview_Chao", (10, 15, 26), rugosidade=0.78)
    adicionar_mesh(
        "Preview_Chao",
        "cubo",
        chao_mat,
        cena.collection,
        localizacao=(0.0, 0.0, -0.02),
        escala=(20.0, 20.0, 0.04),
    )

    mundo = bpy.data.worlds.new("Preview_Mundo")
    # Blender 5.x: use_nodes e legado/deprecado; so atribui se a arvore ainda nao existir.
    if mundo.node_tree is None:
        mundo.use_nodes = True
    fundo = mundo.node_tree.nodes.get("Background")
    fundo.inputs["Color"].default_value = (0.012, 0.018, 0.045, 1.0)
    fundo.inputs["Strength"].default_value = 0.38
    cena.world = mundo

    cam_data = bpy.data.cameras.new("Preview_Camera")
    cam_obj = bpy.data.objects.new("Preview_Camera", cam_data)
    cena.collection.objects.link(cam_obj)
    cam_obj.location = (4.7, -7.9, 3.8)
    alvo = Vector((0.0, 0.0, 1.45))
    cam_obj.rotation_euler = (
        (alvo - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    )
    cam_data.lens = 45.0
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
        (3.4, -4.8, 5.8),
        Vector((0.0, 0.0, 1.3)),
        900.0,
        (1.0, 0.88, 0.72),
        4.8,
    )
    criar_area(
        "Fill_Ciano",
        (-5.0, -2.8, 3.6),
        Vector((0.0, 0.0, 1.3)),
        560.0,
        (0.42, 0.82, 1.0),
        4.2,
    )
    criar_area(
        "Rim_Roxo",
        (-1.8, 4.8, 4.2),
        Vector((0.0, 0.0, 1.6)),
        1050.0,
        (0.62, 0.42, 1.0),
        3.2,
    )
    criar_area(
        "Rim_Ciano",
        (4.2, 4.4, 4.4),
        Vector((0.0, 0.0, 1.6)),
        980.0,
        (0.3, 0.86, 1.0),
        3.2,
    )

    luz_nucleo = bpy.data.lights.new("Luz_NucleoEter", type="POINT")
    luz_nucleo.energy = 95.0
    luz_nucleo.color = (0.4, 0.92, 1.0)
    luz_nucleo.shadow_soft_size = 0.3
    obj_luz = bpy.data.objects.new("Luz_NucleoEter", luz_nucleo)
    cena.collection.objects.link(obj_luz)
    obj_luz.location = (0.0, -0.45, studs(5.2))

    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 48
    cena.cycles.use_denoising = True
    cena.render.resolution_x = 1280
    cena.render.resolution_y = 720
    cena.render.resolution_percentage = 100
    cena.render.image_settings.file_format = "PNG"
    cena.render.filepath = str(PASTA_RENDER / "blender_cristal_instavel_v3_1.png")
    cena.render.film_transparent = False
    try:
        cena.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    return cam_obj


def configurar_camera(
    cam_obj: bpy.types.Object,
    local: tuple[float, float, float],
    alvo: tuple[float, float, float],
    lens: float,
) -> None:
    """Posiciona uma camera livre apontando para o alvo informado."""
    cam_obj.location = Vector(local)
    cam_obj.data.lens = lens
    cam_obj.rotation_euler = (
        (Vector(alvo) - cam_obj.location).to_track_quat("-Z", "Y").to_euler()
    )


def renderizar_angulo(
    cam_obj: bpy.types.Object,
    caminho: Path,
    local: tuple[float, float, float],
    alvo: tuple[float, float, float],
    lens: float = 45.0,
) -> None:
    """Render Cycles de um angulo especifico do CristalEterInstavel."""
    cena = bpy.context.scene
    configurar_camera(cam_obj, local, alvo, lens)
    cena.render.filepath = str(caminho)
    bpy.ops.render.render(write_still=True)


def _bbox_mundial(objetos: list[bpy.types.Object]) -> tuple[Vector, Vector]:
    pontos = [
        obj.matrix_world @ Vector(canto)
        for obj in objetos
        if obj.type == "MESH"
        for canto in obj.bound_box
    ]
    if not pontos:
        return Vector((0.0, 0.0, 0.0)), Vector((0.0, 0.0, 0.0))
    minimo = Vector(
        (min(p.x for p in pontos), min(p.y for p in pontos), min(p.z for p in pontos))
    )
    maximo = Vector(
        (max(p.x for p in pontos), max(p.y for p in pontos), max(p.z for p in pontos))
    )
    return minimo, maximo


def _importar_para_comparativo(caminho: Path, centro_x: float, centro_y: float) -> None:
    """Importa um asset existente sem altera-lo e o apoia em Z=0 na cena atual."""
    if not caminho.exists():
        return
    existentes = set(bpy.data.objects)
    if caminho.suffix.lower() in {".glb", ".gltf"}:
        bpy.ops.import_scene.gltf(filepath=str(caminho))
    elif caminho.suffix.lower() == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(caminho))
    else:
        return
    novos = [obj for obj in bpy.data.objects if obj not in existentes]
    raizes = [obj for obj in novos if obj.parent is None]
    bpy.context.view_layer.update()
    minimo, maximo = _bbox_mundial(novos)
    deslocamento = Vector(
        (
            centro_x - (minimo.x + maximo.x) / 2.0,
            centro_y - (minimo.y + maximo.y) / 2.0,
            -minimo.z,
        )
    )
    for raiz in raizes:
        # O FBX do Minerador tem animacao no objeto raiz; delta_location mantem o
        # deslocamento da cena comparativa mesmo quando o frame e reavaliado.
        raiz.delta_location += deslocamento
    bpy.context.view_layer.update()


def renderizar_comparativo(cam_obj: bpy.types.Object, caminho: Path) -> None:
    """Cena comparativa com MinicristalEter e MineradorCorpo (assets ja gerados)."""
    _importar_para_comparativo(PASTA_ASSETS / "minicristal_eter.glb", 3.8, 0.1)
    _importar_para_comparativo(PASTA_ASSETS / "minerador_teste.fbx", -3.7, -0.2)
    # Luz de preenchimento exclusiva da cena comparativa para o minerador escuro.
    luz = bpy.data.lights.new("Comparativo_LuzMinerador", type="AREA")
    luz.energy = 700.0
    luz.color = (1.0, 0.88, 0.72)
    luz.shape = "DISK"
    luz.size = 3.0
    obj_luz = bpy.data.objects.new("Comparativo_LuzMinerador", luz)
    bpy.context.scene.collection.objects.link(obj_luz)
    obj_luz.location = Vector((-3.8, -4.2, 3.6))
    obj_luz.rotation_euler = (
        (Vector((-3.7, -0.1, 1.2)) - obj_luz.location)
        .to_track_quat("-Z", "Y")
        .to_euler()
    )
    renderizar_angulo(
        cam_obj,
        caminho,
        (4.8, -11.5, 4.2),
        (0.4, 0.0, 1.5),
        38.0,
    )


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

    cam_obj = preparar_cena_render()
    caminho_blend = PASTA_ASSETS / "cristal_eter_instavel.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(caminho_blend))
    caminho_render = PASTA_RENDER / "blender_cristal_instavel_v3_1.png"
    caminho_alt = PASTA_RENDER / "blender_cristal_instavel_v3_1_alt.png"
    caminho_lado = PASTA_RENDER / "blender_cristal_instavel_v3_1_lado.png"
    caminho_topo = PASTA_RENDER / "blender_cristal_instavel_v3_1_topo.png"
    caminho_comparativo = PASTA_RENDER / "blender_cristal_instavel_v3_1_comparativo.png"
    renderizar_angulo(cam_obj, caminho_render, (4.7, -7.9, 3.8), (0.0, 0.0, 1.45), 45.0)
    renderizar_angulo(cam_obj, caminho_alt, (-5.4, 7.7, 3.7), (0.0, 0.0, 1.45), 46.0)
    renderizar_angulo(cam_obj, caminho_lado, (8.2, 0.6, 4.6), (0.0, 0.0, 1.45), 44.0)
    renderizar_angulo(cam_obj, caminho_topo, (0.6, -5.4, 7.8), (0.0, 0.0, 1.5), 46.0)
    renderizar_comparativo(cam_obj, caminho_comparativo)

    triangulos = resumo["triangulos"]
    folga_anel = resumo["anel"]["folga_geometrica"]
    qa = {
        "base_z_zero": abs(resumo["origem_z"]) <= 1e-4,
        "pivo_central": abs(resumo["pivo_xy"][0]) <= 1e-3
        and abs(resumo["pivo_xy"][1]) <= 1e-3,
        "low_poly": triangulos <= 2500,
        "materiais_aether": all(m.startswith("Aether_") for m in resumo["materiais"]),
        "uv_limpa": bool(resumo["uv_layers"]) and resumo["uv_loops"] > 0,
        "escala_roblox_studs": resumo["dimensoes_studs"],
        "sem_texturas_externas": True,
        "anel_folga_geometrica_positiva": folga_anel["aprovado"],
        "anel_folga_minima_m": folga_anel["folga_minima_m"],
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
            "render_alt": {
                "caminho": str(caminho_alt),
                "bytes": caminho_alt.stat().st_size,
            },
            "render_lado": {
                "caminho": str(caminho_lado),
                "bytes": caminho_lado.stat().st_size,
            },
            "render_topo": {
                "caminho": str(caminho_topo),
                "bytes": caminho_topo.stat().st_size,
            },
            "render_comparativo": {
                "caminho": str(caminho_comparativo),
                "bytes": caminho_comparativo.stat().st_size,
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
