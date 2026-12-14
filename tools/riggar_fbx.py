"""Riga e anima os 36 modelos de assets/ready_glb/ para Skinned Mesh do Roblox.

Uso (dentro do Blender):
    blender --background --python tools/riggar_fbx.py -- [--so nome1,nome2]

Para cada .glb:
 1. Importa, assa transformes e une numa malha so.
 2. Escolhe um dos 6 arquetipos de esqueleto (dicionario ARQUETIPOS).
 3. Monta a armature na base do modelo (Z = 0) e pesa a malha:
    ARMATURE_AUTO nos pets; peso rigido 1.0 por ilha/altura nas pecas duras.
 4. Preenche vertices orfaos por proximidade (Roblox colapsa vertice sem peso).
 5. Cria as Actions do arquetipo (Idle + Move/Open/Hatch/Action).
 6. Renderiza a pose de pico em debug_screenshots/rig_preview/.
 7. Exporta .fbx com textura embutida em assets/rigged_fbx/ e copia o PNG
    usado para assets/rigged_fbx/textures/.
 8. Escreve assets/rigged_fbx/relatorio_rig.csv com a auditoria dos pesos.
"""

from __future__ import annotations

import csv
import math
import sys
import time
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector, kdtree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import processar_glb as pg  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
ORIGEM = RAIZ / "assets" / "ready_glb"
DESTINO = RAIZ / "assets" / "rigged_fbx"
TEXTURAS = DESTINO / "textures"
PREVIEW = RAIZ / "debug_screenshots" / "rig_preview"

VOADOR = "PET_VOADOR"
TERRESTRE = "PET_TERRESTRE"
BAU = "BAU"
OVO = "OVO"
ESTACAO = "ESTACAO_CENARIO"
CRISTAL = "CRISTAL_FERRAMENTA"

# Arquetipo por arquivo. Os pets vem antes de cristal e o cenario antes de
# cristal, senao "PetCristalito" e "ArvoreCristal" cairiam no rig de cristal.
ARQUETIPOS: dict[str, str] = {
    "3d_01_MesaGear": ESTACAO,
    "3d_02_ForjaArcana": ESTACAO,
    "3d_03_AltarRebirth": ESTACAO,
    "3d_04_OvoPedra": OVO,
    "3d_05_OvoCristalino": OVO,
    "3d_06_OvoCosmico": OVO,
    "3d_07_CristalPedraAmbar": CRISTAL,
    "3d_07_MaquinaFusao": ESTACAO,
    "3d_08_CristalEsmeraldaTurquesa": CRISTAL,
    "3d_08_SantuarioEter": ESTACAO,
    "3d_09_BauVIP": BAU,
    "3d_09_CristalCosmicoObsidiana": CRISTAL,
    "3d_10_CristalEterInstavel": CRISTAL,
    "3d_11_ExtratorEnferrujado": CRISTAL,
    "3d_12_BrocaQuartzo": CRISTAL,
    "3d_13_LancaPlasma": CRISTAL,
    "3d_14_ManoplaEstelar": CRISTAL,
    "3d_15_NucleoSingularidade": CRISTAL,
    "3d_16_PetCristalito": TERRESTRE,
    "3d_17_PetGolem": TERRESTRE,
    "3d_17_PetRaposaCristalina": TERRESTRE,
    "3d_18_PetCorujaCosmica": VOADOR,
    "3d_18_PetCristalito": TERRESTRE,
    "3d_19_PetDragaoPrismatico": VOADOR,
    "3d_19_PetGuardiao": TERRESTRE,
    "3d_20_PetDourado": VOADOR,
    "3d_20_PetFenix": VOADOR,
    "3d_21_PetDragaoPrismatico": VOADOR,
    "3d_21_PetEtereo": VOADOR,
    "3d_22_PetCoruja": VOADOR,
    "3d_23_Portal": ESTACAO,
    "3d_24_PlacaZona": ESTACAO,
    "3d_25_MoedaGigante": ESTACAO,
    "3d_26_Meteorito": ESTACAO,
    "3d_27_BauCodigos": BAU,
    "3d_28_ArvoreCristal": ESTACAO,
}

FERRAMENTAS = {
    "3d_11_ExtratorEnferrujado",
    "3d_12_BrocaQuartzo",
    "3d_13_LancaPlasma",
    "3d_14_ManoplaEstelar",
    "3d_15_NucleoSingularidade",
}

# Orgânicas recebem Automatic Weights; as duras usam peso rígido por ilha.
ORGANICOS = {VOADOR, TERRESTRE}

LIMITE_INFLUENCIAS = 4
LIMITE_PESO = 0.01
FATOR_SUAVIZAR = 0.5
REPETICOES_SUAVIZAR = 2
# Altura (fração do modelo) onde a tampa do baú começa.
CORTE_TAMPA = 0.62
# Faixa suave em volta da linha da tampa (fração da altura do baú).
BANDA_TAMPA = 0.06
# Altura (fração) que separa Base de Head nos cristais/ferramentas.
CORTE_CABECA = 0.45
# Faixa de transicao do corte Base/Head (fracao da altura).
BANDA_CABECA = 0.05


# ---------------------------------------------------------------- utilidades


def limpar_cena() -> None:
    """Comeca cada modelo de uma cena vazia."""
    bpy.ops.wm.read_factory_settings(use_empty=True)


def caixa(obj: bpy.types.Object) -> tuple[Vector, Vector]:
    """Minimo e maximo da malha em coordenadas locais."""
    coords = [v.co for v in obj.data.vertices]
    minimo = Vector(
        (
            min(c.x for c in coords),
            min(c.y for c in coords),
            min(c.z for c in coords),
        )
    )
    maximo = Vector(
        (
            max(c.x for c in coords),
            max(c.y for c in coords),
            max(c.z for c in coords),
        )
    )
    return minimo, maximo


def ilhas_de_vertices(obj: bpy.types.Object) -> list[set[int]]:
    """Componentes conectados da malha, como conjuntos de índices de vértice."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    grupos = pg.ilhas(bm)
    resultado = [{v.index for f in grupo for v in f.verts} for grupo in grupos]
    bm.free()
    return resultado


def limpar_para_rig(obj: bpy.types.Object) -> None:
    """Junta vértices partidos pela costura de UV e tira lixo da malha.

    O glTF separa cada vértice da costura, então o modelo chega com o dobro de
    vértices e a casca "aberta" nesses pontos. É exatamente isso que faz o
    solver de calor (ARMATURE_AUTO) desistir e devolver grupos vazios.
    """
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, dist=1e-6, edges=bm.edges)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    soltos = [v for v in bm.verts if not v.link_faces]
    if soltos:
        bmesh.ops.delete(bm, geom=soltos, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()


def criar_armature(nome: str) -> bpy.types.Object:
    """Armature vazia na origem, pronta para receber os ossos."""
    dados = bpy.data.armatures.new(nome)
    arm = bpy.data.objects.new(nome, dados)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    return arm


def adicionar_osso(
    arm: bpy.types.Object,
    nome: str,
    cabeca: Vector,
    cauda: Vector,
    pai: str | None = None,
) -> None:
    """Cria um osso de deformação com pai opcional."""
    osso = arm.data.edit_bones.new(nome)
    osso.head = cabeca
    osso.tail = cauda
    osso.use_deform = True
    if pai:
        osso.parent = arm.data.edit_bones[pai]
        osso.use_connect = False


def _amostras_dos_ossos(arm: bpy.types.Object, passos: int = 10):
    """Pontos ao longo de cada osso de deformação, para a busca por proximidade."""
    pontos: list[Vector] = []
    nomes: list[str] = []
    for osso in arm.data.bones:
        if not osso.use_deform:
            continue
        inicio = osso.head_local
        fim = osso.tail_local
        for passo in range(passos + 1):
            pontos.append(inicio.lerp(fim, passo / passos))
            nomes.append(osso.name)
    return pontos, nomes


def preencher_orfaos(obj: bpy.types.Object, arm: bpy.types.Object) -> int:
    """Dá peso 1.0 ao osso mais próximo de cada vértice sem peso nenhum."""
    indices = {g.index for g in obj.vertex_groups}
    nomes_por_indice = {g.index: g.name for g in obj.vertex_groups}
    orfaos = []
    for vertice in obj.data.vertices:
        total = 0.0
        for grupo in vertice.groups:
            if grupo.group in indices:
                total += grupo.weight
        if total <= 1e-6:
            orfaos.append(vertice.index)
    if not orfaos:
        return 0

    pontos, nomes = _amostras_dos_ossos(arm)
    if not pontos:
        return 0
    arvore = kdtree.KDTree(len(pontos))
    for indice, ponto in enumerate(pontos):
        arvore.insert(ponto, indice)
    arvore.balance()

    for indice_vertice in orfaos:
        co = obj.data.vertices[indice_vertice].co
        _, posicao, _ = arvore.find(co)
        nome = nomes[posicao]
        grupo = obj.vertex_groups.get(nome) or obj.vertex_groups.new(name=nome)
        grupo.add([indice_vertice], 1.0, "REPLACE")
    return len(orfaos)


def limitar_pesos(obj: bpy.types.Object) -> None:
    """Limita a 4 influências, limpa resíduos e normaliza (regra do Roblox)."""
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    for operador, argumentos in (
        (bpy.ops.object.vertex_group_limit_total, {"limit": LIMITE_INFLUENCIAS}),
        (bpy.ops.object.vertex_group_clean, {"limit": LIMITE_PESO}),
        (bpy.ops.object.vertex_group_normalize_all, {"lock_active": False}),
    ):
        try:
            operador(group_select_mode="ALL", **argumentos)
        except Exception as erro:  # noqa: BLE001 - segue com o que deu
            print(f"[rig] aviso: {operador.__name__} falhou ({erro})")


def suavizar_pesos(obj: bpy.types.Object) -> None:
    """Suaviza as juntas organicas (sem trocar o osso dominante)."""
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    try:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
        bpy.ops.object.vertex_group_smooth(
            group_select_mode="ALL",
            factor=FATOR_SUAVIZAR,
            repeat=REPETICOES_SUAVIZAR,
        )
    except Exception as erro:  # noqa: BLE001 - sem suavizar ainda funciona
        print(f"[rig] aviso: suavizacao falhou ({erro})")
    finally:
        if obj.mode != "OBJECT":
            bpy.ops.object.mode_set(mode="OBJECT")


# ------------------------------------------------------------------ esqueletos


def ossos_voador(arm: bpy.types.Object, minimo: Vector, maximo: Vector) -> None:
    """Root, Spine, Head, Tail e as duas asas."""
    altura = maximo.z - minimo.z
    meia_x = max(abs(minimo.x), abs(maximo.x), 1e-3)
    fundo = max(abs(minimo.y), abs(maximo.y), 1e-3)
    z = lambda f: minimo.z + altura * f  # noqa: E731
    adicionar_osso(arm, "Root", Vector((0, 0, z(0))), Vector((0, 0, z(0.12))))
    adicionar_osso(
        arm, "Spine", Vector((0, 0, z(0.35))), Vector((0, 0, z(0.62))), "Root"
    )
    adicionar_osso(
        arm, "Head", Vector((0, 0, z(0.62))), Vector((0, 0, z(0.88))), "Spine"
    )
    adicionar_osso(
        arm,
        "Tail",
        Vector((0, fundo * 0.3, z(0.45))),
        Vector((0, fundo * 0.9, z(0.34))),
        "Spine",
    )
    adicionar_osso(
        arm,
        "Wing_L",
        Vector((-meia_x * 0.1, 0, z(0.58))),
        Vector((-meia_x * 0.95, 0, z(0.68))),
        "Spine",
    )
    adicionar_osso(
        arm,
        "Wing_R",
        Vector((meia_x * 0.1, 0, z(0.58))),
        Vector((meia_x * 0.95, 0, z(0.68))),
        "Spine",
    )


def ossos_terrestre(arm: bpy.types.Object, minimo: Vector, maximo: Vector) -> None:
    """Root, Pelvis, Spine, Head, bracos, cauda e pes."""
    altura = maximo.z - minimo.z
    meia_x = max(abs(minimo.x), abs(maximo.x), 1e-3)
    fundo = max(abs(minimo.y), abs(maximo.y), 1e-3)
    z = lambda f: minimo.z + altura * f  # noqa: E731
    adicionar_osso(arm, "Root", Vector((0, 0, z(0))), Vector((0, 0, z(0.12))))
    adicionar_osso(
        arm, "Pelvis", Vector((0, 0, z(0.28))), Vector((0, 0, z(0.44))), "Root"
    )
    adicionar_osso(
        arm, "Spine", Vector((0, 0, z(0.44))), Vector((0, 0, z(0.66))), "Pelvis"
    )
    adicionar_osso(
        arm, "Head", Vector((0, 0, z(0.66))), Vector((0, 0, z(0.90))), "Spine"
    )
    adicionar_osso(
        arm,
        "Tail",
        Vector((0, fundo * 0.35, z(0.42))),
        Vector((0, fundo * 0.9, z(0.30))),
        "Pelvis",
    )
    adicionar_osso(
        arm,
        "Arm_L",
        Vector((-meia_x * 0.15, 0, z(0.60))),
        Vector((-meia_x * 0.55, -fundo * 0.1, z(0.42))),
        "Spine",
    )
    adicionar_osso(
        arm,
        "Arm_R",
        Vector((meia_x * 0.15, 0, z(0.60))),
        Vector((meia_x * 0.55, -fundo * 0.1, z(0.42))),
        "Spine",
    )
    adicionar_osso(
        arm,
        "Foot_L",
        Vector((-meia_x * 0.28, 0, z(0.14))),
        Vector((-meia_x * 0.28, -fundo * 0.4, z(0.02))),
        "Root",
    )
    adicionar_osso(
        arm,
        "Foot_R",
        Vector((meia_x * 0.28, 0, z(0.14))),
        Vector((meia_x * 0.28, -fundo * 0.4, z(0.02))),
        "Root",
    )


def ossos_bau(arm: bpy.types.Object, minimo: Vector, maximo: Vector) -> None:
    """Root, Base e Lid com pivô na borda traseira da tampa."""
    altura = maximo.z - minimo.z
    fundo = max(abs(minimo.y), abs(maximo.y), 1e-3)
    z = lambda f: minimo.z + altura * f  # noqa: E731
    adicionar_osso(arm, "Root", Vector((0, 0, z(0))), Vector((0, 0, z(0.1))))
    adicionar_osso(
        arm, "Base", Vector((0, 0, z(0.1))), Vector((0, 0, z(CORTE_TAMPA))), "Root"
    )
    # A Lid nasce na aresta de trás, na altura da divisão, e aponta para frente.
    adicionar_osso(
        arm,
        "Lid",
        Vector((0, fundo, z(CORTE_TAMPA))),
        Vector((0, 0, z(CORTE_TAMPA))),
        "Base",
    )


def ossos_ovo(arm: bpy.types.Object, minimo: Vector, maximo: Vector) -> None:
    """Root, EggBody e OrbitRing."""
    altura = maximo.z - minimo.z
    meia_x = max(abs(minimo.x), abs(maximo.x), 1e-3)
    z = lambda f: minimo.z + altura * f  # noqa: E731
    adicionar_osso(arm, "Root", Vector((0, 0, z(0))), Vector((0, 0, z(0.1))))
    adicionar_osso(
        arm, "EggBody", Vector((0, 0, z(0.1))), Vector((0, 0, z(0.92))), "Root"
    )
    adicionar_osso(
        arm,
        "OrbitRing",
        Vector((0, 0, z(0.55))),
        Vector((meia_x * 0.75, 0, z(0.55))),
        "Root",
    )


def ossos_estacao(arm: bpy.types.Object, minimo: Vector, maximo: Vector) -> None:
    """Root, Base, Core flutuante e dois acentos laterais."""
    altura = maximo.z - minimo.z
    meia_x = max(abs(minimo.x), abs(maximo.x), 1e-3)
    z = lambda f: minimo.z + altura * f  # noqa: E731
    adicionar_osso(arm, "Root", Vector((0, 0, z(0))), Vector((0, 0, z(0.15))))
    adicionar_osso(arm, "Base", Vector((0, 0, z(0.15))), Vector((0, 0, z(0.5))), "Root")
    adicionar_osso(arm, "Core", Vector((0, 0, z(0.5))), Vector((0, 0, z(0.85))), "Base")
    adicionar_osso(
        arm,
        "Accent_L",
        Vector((-meia_x * 0.55, 0, z(0.55))),
        Vector((-meia_x * 0.95, 0, z(0.66))),
        "Base",
    )
    adicionar_osso(
        arm,
        "Accent_R",
        Vector((meia_x * 0.55, 0, z(0.55))),
        Vector((meia_x * 0.95, 0, z(0.66))),
        "Base",
    )


def ossos_cristal(arm: bpy.types.Object, minimo: Vector, maximo: Vector) -> None:
    """Root, Base, Head (ponta/lâmina) e um shard orbital."""
    altura = maximo.z - minimo.z
    meia_x = max(abs(minimo.x), abs(maximo.x), 1e-3)
    z = lambda f: minimo.z + altura * f  # noqa: E731
    adicionar_osso(arm, "Root", Vector((0, 0, z(0))), Vector((0, 0, z(0.12))))
    adicionar_osso(
        arm, "Base", Vector((0, 0, z(0.12))), Vector((0, 0, z(CORTE_CABECA))), "Root"
    )
    adicionar_osso(
        arm, "Head", Vector((0, 0, z(CORTE_CABECA))), Vector((0, 0, z(0.96))), "Base"
    )
    adicionar_osso(
        arm,
        "OrbitShard",
        Vector((0, 0, z(0.6))),
        Vector((meia_x * 0.6, 0, z(0.72))),
        "Root",
    )


CRIADORES = {
    VOADOR: ossos_voador,
    TERRESTRE: ossos_terrestre,
    BAU: ossos_bau,
    OVO: ossos_ovo,
    ESTACAO: ossos_estacao,
    CRISTAL: ossos_cristal,
}


# --------------------------------------------------------------------- pesos


def ilhas_por_conexao(obj: bpy.types.Object) -> list[set[int]]:
    """Ilhas por aresta (sem soldar por posição), para separar a tampa."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    pai = list(range(len(bm.verts)))

    def raiz(i: int) -> int:
        while pai[i] != i:
            pai[i] = pai[pai[i]]
            i = pai[i]
        return i

    for aresta in bm.edges:
        a, b = raiz(aresta.verts[0].index), raiz(aresta.verts[1].index)
        if a != b:
            pai[a] = b
    grupos: dict[int, set[int]] = {}
    for vertice in bm.verts:
        grupos.setdefault(raiz(vertice.index), set()).add(vertice.index)
    bm.free()
    return list(grupos.values())


def textura_do_objeto(obj: bpy.types.Object) -> bpy.types.Image | None:
    """Primeira imagem de Base Color do material (a textura pintada)."""
    for slot in obj.material_slots:
        arvore = getattr(slot.material, "node_tree", None)
        if arvore is None:
            continue
        for no in arvore.nodes:
            if no.type == "TEX_IMAGE" and no.image is not None:
                return no.image
    return None


def uv_escura(obj: bpy.types.Object) -> tuple[float, float]:
    """UV de um ponto bem escuro da textura, para o forro do baú.

    As tampas fechadas pelo corte recebem essa cor chapada; sem isso elas
    herdam UVs embaralhadas e viram listras coloridas na pose aberta.
    """
    imagem = textura_do_objeto(obj)
    if imagem is None:
        return (0.0, 0.0)
    largura, altura = imagem.size
    if largura == 0 or altura == 0:
        return (0.0, 0.0)
    pixels = list(imagem.pixels)
    camada = obj.data.uv_layers.active
    if camada is None:
        return (0.0, 0.0)
    melhor = (1.1, 0.0, 0.0)
    dados = camada.data
    passo = max(1, len(dados) // 4000)
    for indice in range(0, len(dados), passo):
        u, v = dados[indice].uv
        x = min(largura - 1, max(0, int(u * largura)))
        y = min(altura - 1, max(0, int(v * altura)))
        base = (y * largura + x) * 4
        r, g, b, a = pixels[base : base + 4]
        if a < 0.5:
            continue
        luminancia = 0.2126 * r + 0.7152 * g + 0.0722 * b
        if luminancia < melhor[0]:
            melhor = (luminancia, u, v)
    return (melhor[1], melhor[2])


def separar_tampa(obj: bpy.types.Object, corte: float) -> None:
    """Corta a malha no plano da tampa e fecha as duas metades.

    A tampa precisa ser uma casca própria para girar sem deformar; o corte
    plano cria as bordas e o preenchimento evita o buraco por onde daria para
    ver o outro lado do baú no Roblox (material de uma face só). As tampas
    novas recebem um UV escuro fixo, que lê como forro de madeira.
    """
    escuro = uv_escura(obj)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    resultado = bmesh.ops.bisect_plane(
        bm,
        geom=list(bm.verts) + list(bm.edges) + list(bm.faces),
        dist=1e-6,
        plane_co=(0.0, 0.0, corte),
        plane_no=(0.0, 0.0, 1.0),
        clear_inner=False,
        clear_outer=False,
    )
    bordas = [e for e in resultado["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    if bordas:
        bmesh.ops.split_edges(bm, edges=bordas)
        abertas = [e for e in bm.edges if len(e.link_faces) == 1]
        if abertas:
            preenchidas = bmesh.ops.holes_fill(bm, edges=abertas, sides=0)
            camada = bm.loops.layers.uv.active
            if camada is not None:
                for face in preenchidas.get("faces", []):
                    for loop in face.loops:
                        loop[camada].uv = escuro
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()


def pesar_rigido(
    obj: bpy.types.Object, arquetipo: str, minimo: Vector, maximo: Vector
) -> None:
    """Peso 1.0 por ilha/altura: peças duras não podem deformar."""
    obj.vertex_groups.clear()
    altura = maximo.z - minimo.z
    meia_x = max(abs(minimo.x), abs(maximo.x), 1e-3)
    meia_y = max(abs(minimo.y), abs(maximo.y), 1e-3)

    if arquetipo == BAU:
        # O baú sai do GLB como uma casca única: peso por altura (mesmo com
        # faixa de transição) estica as arestas que cruzam a linha da tampa.
        # O caminho limpo é cortar a malha na junção, fechar as duas metades
        # e dar peso 1.0 por ilha — a tampa gira rígida na dobradiça.
        corte = minimo.z + altura * CORTE_TAMPA
        separar_tampa(obj, corte)
        grupos = ilhas_por_conexao(obj)
        malha = obj.data
        base = obj.vertex_groups.new(name="Base")
        tampa = obj.vertex_groups.new(name="Lid")
        for indices in grupos:
            z_medio = sum(malha.vertices[i].co.z for i in indices) / max(len(indices), 1)
            grupo = tampa if z_medio >= corte else base
            grupo.add(list(indices), 1.0, "REPLACE")
        return

    grupos = ilhas_de_vertices(obj)
    grupos.sort(key=len, reverse=True)
    malha = obj.data

    if arquetipo == CRISTAL and len(grupos) <= 1:
        # Cristal que veio como uma casca so: sem ilha separada, o osso Head
        # ficaria vazio e a Action (Hit) nao animaria nada. Divide por altura
        # com faixa curta de transicao, entao a ponta golpeia sem arrancar a
        # base (o limite de 4 influencias continua respeitado).
        corte = minimo.z + altura * CORTE_CABECA
        banda = altura * BANDA_CABECA
        base = obj.vertex_groups.new(name="Base")
        cabeca = obj.vertex_groups.new(name="Head")
        for vertice in obj.data.vertices:
            t = (vertice.co.z - (corte - banda)) / max(2.0 * banda, 1e-9)
            t = min(max(t, 0.0), 1.0)
            suave = t * t * (3.0 - 2.0 * t)
            if suave >= 0.999:
                cabeca.add([vertice.index], 1.0, "REPLACE")
            elif suave <= 0.001:
                base.add([vertice.index], 1.0, "REPLACE")
            else:
                cabeca.add([vertice.index], suave, "REPLACE")
                base.add([vertice.index], 1.0 - suave, "REPLACE")
        return

    for posicao, indices in enumerate(grupos):
        pontos = [malha.vertices[i].co for i in indices]
        centro = sum(pontos, Vector((0, 0, 0))) / max(len(pontos), 1)
        fracao_z = (centro.z - minimo.z) / altura if altura > 1e-9 else 0.0
        raio = math.hypot(centro.x / meia_x, centro.y / meia_y)

        if arquetipo == BAU:
            osso = "Lid" if fracao_z >= CORTE_TAMPA else "Base"
        elif arquetipo == OVO:
            osso = "EggBody" if posicao == 0 else "OrbitRing"
        elif arquetipo == ESTACAO:
            if "MoedaGigante" in obj.name:
                # A moeda inteira gira: tudo no Core.
                osso = "Core"
            elif posicao == 0:
                osso = "Base"
            elif fracao_z > 0.5 and raio < 0.45:
                osso = "Core"
            elif centro.x < 0:
                osso = "Accent_L"
            else:
                osso = "Accent_R"
        else:  # CRISTAL
            if posicao != 0 and raio > 0.7:
                osso = "OrbitShard"
            else:
                osso = "Head" if fracao_z >= CORTE_CABECA else "Base"

        grupo = obj.vertex_groups.get(osso) or obj.vertex_groups.new(name=osso)
        grupo.add(list(indices), 1.0, "REPLACE")


def cobertura_pesos(obj: bpy.types.Object) -> float:
    """Fração de vértices que saíram com algum peso."""
    validos = 0
    for vertice in obj.data.vertices:
        if sum(g.weight for g in vertice.groups) > 1e-6:
            validos += 1
    return validos / max(len(obj.data.vertices), 1)


def _limpar_armature(obj: bpy.types.Object) -> None:
    """Tira grupos e modificadores de uma tentativa de peso que falhou."""
    obj.vertex_groups.clear()
    for modificador in [m for m in obj.modifiers if m.type == "ARMATURE"]:
        obj.modifiers.remove(modificador)


def pesar_auto(obj: bpy.types.Object, arm: bpy.types.Object, altura: float) -> None:
    """Automatic Weights; se o solver falhar, cai no envelope dos ossos."""
    obj.vertex_groups.clear()
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    try:
        bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    except Exception as erro:  # noqa: BLE001 - geometria aberta derruba o solver
        print(f"[rig] aviso: ARMATURE_AUTO falhou ({erro})")

    cobertura = cobertura_pesos(obj)
    if cobertura >= 0.9:
        return
    # O solver de calor desiste em malha com casca dupla / faces degeneradas e
    # devolve grupos vazios. O envelope dos ossos dá um peso suave por distância.
    print(f"[rig] aviso: AUTO cobriu {cobertura * 100:.0f}%; usando envelope")
    _limpar_armature(obj)
    for osso in arm.data.bones:
        osso.head_radius = 0.10 * altura
        osso.tail_radius = 0.10 * altura
        osso.envelope_distance = 0.30 * altura
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    try:
        bpy.ops.object.parent_set(type="ARMATURE_ENVELOPE")
    except Exception as erro:  # noqa: BLE001 - pior caso, o preenchimento resolve
        print(f"[rig] aviso: ARMATURE_ENVELOPE falhou ({erro})")
        ligar_armature(obj, arm)


def ligar_armature(obj: bpy.types.Object, arm: bpy.types.Object) -> None:
    """Pai + modificador de armature quando os pesos foram atribuídos à mão."""
    obj.parent = arm
    obj.matrix_parent_inverse = arm.matrix_world.inverted()
    if not any(m.type == "ARMATURE" for m in obj.modifiers):
        mod = obj.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
        mod.use_vertex_groups = True


# ------------------------------------------------------------------ animações


def eixos_do_osso(arm: bpy.types.Object, nome: str) -> Matrix:
    """Matriz que leva um eixo do armature para o espaco local do osso."""
    return arm.data.bones[nome].matrix_local.to_3x3().inverted()


def giro_mundo(
    arm: bpy.types.Object, nome: str, x: float, y: float, z: float
) -> Quaternion:
    """Quaternion local equivalente a girar nos eixos X/Y/Z do armature.

    As animacoes pensam em eixos do mundo (Y = bater asa, Z = girar em pe);
    o osso tem eixos proprios, entao cada eixo e convertido pelo repouso.
    """
    inversa = eixos_do_osso(arm, nome)
    resultado = Quaternion()
    for eixo, angulo in (
        (Vector((1, 0, 0)), x),
        (Vector((0, 1, 0)), y),
        (Vector((0, 0, 1)), z),
    ):
        if abs(angulo) > 1e-9:
            resultado = resultado @ Quaternion((inversa @ eixo).normalized(), angulo)
    return resultado


def chave(
    arm: bpy.types.Object,
    nome: str,
    quadro: int,
    rotacao: tuple[float, float, float] | None = None,
    posicao: tuple[float, float, float] | None = None,
) -> None:
    """Insere rotacao (eixos do mundo) e deslocamento (mundo) no quadro dado."""
    osso = arm.pose.bones[nome]
    if rotacao is not None:
        osso.rotation_mode = "QUATERNION"
        osso.rotation_quaternion = giro_mundo(arm, nome, *rotacao)
        osso.keyframe_insert("rotation_quaternion", frame=quadro)
    if posicao is not None:
        osso.location = eixos_do_osso(arm, nome) @ Vector(posicao)
        osso.keyframe_insert("location", frame=quadro)


def graus(valor: float) -> float:
    """Graus para radianos, para deixar as tabelas de animacao legiveis."""
    return math.radians(valor)


def nova_acao(arm: bpy.types.Object, nome: str):
    """Cria e ativa uma Action nova na armature."""
    if arm.animation_data is None:
        arm.animation_data_create()
    acao = bpy.data.actions.new(nome)
    acao.use_fake_user = True
    arm.animation_data.action = acao
    return acao


def animar_voador(arm: bpy.types.Object, nome: str) -> list[str]:
    """Idle 40f e Move 24f com batida de asas (eixo Y do mundo)."""
    criadas = []
    acao = nova_acao(arm, f"{nome}_Idle")
    criadas.append(acao.name)
    for quadro, asa, corpo, cabeca in (
        (1, 6.0, 0.0, 0.0),
        (10, 12.0, 1.5, 2.0),
        (20, 6.0, 0.0, 0.0),
        (30, 0.0, -1.5, -2.0),
        (41, 6.0, 0.0, 0.0),
    ):
        chave(arm, "Wing_L", quadro, (0, graus(asa), 0))
        chave(arm, "Wing_R", quadro, (0, graus(-asa), 0))
        chave(arm, "Spine", quadro, (graus(corpo), 0, 0))
        chave(arm, "Head", quadro, (graus(cabeca), 0, 0))
        chave(arm, "Tail", quadro, (0, 0, graus(corpo * 2)))

    acao = nova_acao(arm, f"{nome}_Move")
    criadas.append(acao.name)
    for quadro, asa, altura in (
        (1, -22.0, 0.0),
        (7, 34.0, 0.06),
        (13, -22.0, 0.0),
        (19, 34.0, 0.06),
        (25, -22.0, 0.0),
    ):
        chave(arm, "Wing_L", quadro, (0, graus(asa), 0))
        chave(arm, "Wing_R", quadro, (0, graus(-asa), 0))
        chave(arm, "Root", quadro, (0, 0, 0), (0, 0, altura))
        chave(arm, "Head", quadro, (graus(-asa * 0.15), 0, 0))
    return criadas


def animar_terrestre(arm: bpy.types.Object, nome: str) -> list[str]:
    """Idle 48f e Move 24f com passada curta."""
    criadas = []
    acao = nova_acao(arm, f"{nome}_Idle")
    criadas.append(acao.name)
    for quadro, respira, cabeca in (
        (1, 0.0, 0.0),
        (12, 2.5, 2.0),
        (24, 0.0, 0.0),
        (36, -2.5, -2.0),
        (49, 0.0, 0.0),
    ):
        chave(arm, "Spine", quadro, (graus(respira), 0, 0))
        chave(arm, "Head", quadro, (graus(cabeca), 0, 0))
        chave(arm, "Tail", quadro, (0, 0, graus(cabeca * 2.5)))

    acao = nova_acao(arm, f"{nome}_Move")
    criadas.append(acao.name)
    for quadro, passo, altura in (
        (1, 18.0, 0.0),
        (7, 0.0, 0.05),
        (13, -18.0, 0.0),
        (19, 0.0, 0.05),
        (25, 18.0, 0.0),
    ):
        chave(arm, "Foot_L", quadro, (graus(passo), 0, 0))
        chave(arm, "Foot_R", quadro, (graus(-passo), 0, 0))
        chave(arm, "Arm_L", quadro, (graus(-passo * 0.6), 0, 0))
        chave(arm, "Arm_R", quadro, (graus(passo * 0.6), 0, 0))
        chave(arm, "Root", quadro, (0, 0, 0), (0, 0, altura))
    return criadas


def animar_bau(arm: bpy.types.Object, nome: str) -> list[str]:
    """Idle 60f e Open 30f com 65 graus de abertura no eixo X (dobradica)."""
    criadas = []
    acao = nova_acao(arm, f"{nome}_Idle")
    criadas.append(acao.name)
    for quadro, inclina in ((1, 0.0), (30, 1.2), (60, 0.0), (61, 0.0)):
        chave(arm, "Lid", quadro, (graus(-inclina), 0, 0))

    acao = nova_acao(arm, f"{nome}_Open")
    criadas.append(acao.name)
    for quadro, abertura in ((1, 0.0), (12, 8.0), (24, 62.0), (30, 65.0)):
        chave(arm, "Lid", quadro, (graus(-abertura), 0, 0))
    return criadas


def animar_ovo(arm: bpy.types.Object, nome: str) -> list[str]:
    """Idle 60f (flutua e o anel inclina) e Hatch 45f (tremor + salto)."""
    criadas = []
    acao = nova_acao(arm, f"{nome}_Idle")
    criadas.append(acao.name)
    for quadro, sobe, anel in ((1, 0.0, 10.0), (30, 0.03, -10.0), (61, 0.0, 10.0)):
        chave(arm, "EggBody", quadro, (0, 0, 0), (0, 0, sobe))
        chave(arm, "OrbitRing", quadro, (graus(anel), 0, 0))

    acao = nova_acao(arm, f"{nome}_Hatch")
    criadas.append(acao.name)
    for quadro, tremor, salto, giro in (
        (1, 0.0, 0.0, 0.0),
        (6, 3.0, 0.0, 0.0),
        (12, -4.0, 0.0, 0.0),
        (18, 5.0, 0.0, 0.0),
        (24, -6.0, 0.0, 0.0),
        (30, 0.0, 0.35, 180.0),
        (36, 0.0, 0.0, 360.0),
        (45, 0.0, 0.0, 360.0),
    ):
        chave(arm, "EggBody", quadro, (graus(tremor), 0, 0))
        chave(arm, "Root", quadro, (0, 0, graus(giro)), (0, 0, salto))
    return criadas


def curvas_da_acao(acao) -> list:
    """F-curves de uma Action, lidando com Action com slots do Blender 4.4+."""
    curvas = list(getattr(acao, "fcurves", []))
    for camada in getattr(acao, "layers", []):
        for faixa in camada.strips:
            for saco in getattr(faixa, "channelbags", []):
                curvas.extend(saco.fcurves)
    return curvas


def animar_estacao(arm: bpy.types.Object, nome: str) -> list[str]:
    """Idle 60f; na moeda o Core gira 360 graus linear no eixo Z."""
    criadas = []
    acao = nova_acao(arm, f"{nome}_Idle")
    criadas.append(acao.name)
    if "MoedaGigante" in nome:
        chave(arm, "Core", 1, (0, 0, 0))
        chave(arm, "Core", 61, (0, 0, graus(360)))
        for curva in curvas_da_acao(acao):
            for ponto in curva.keyframe_points:
                ponto.interpolation = "LINEAR"
        return criadas

    for quadro, giro, sobe in (
        (1, 0.0, 0.0),
        (20, 3.0, 0.03),
        (40, 0.0, 0.0),
        (60, -3.0, 0.02),
        (61, 0.0, 0.0),
    ):
        chave(arm, "Core", quadro, (graus(sobe * 60), 0, graus(giro)), (0, 0, sobe))
        chave(arm, "Accent_L", quadro, (0, 0, graus(giro * 0.5)))
        chave(arm, "Accent_R", quadro, (0, 0, graus(-giro * 0.5)))
    return criadas


def animar_cristal(arm: bpy.types.Object, nome: str) -> list[str]:
    """Idle 48f e Action (Hit 12f em cristal, Swing 16f em ferramenta)."""
    criadas = []
    acao = nova_acao(arm, f"{nome}_Idle")
    criadas.append(acao.name)
    for quadro, giro in ((1, 0.0), (16, 2.0), (32, -2.0), (49, 0.0)):
        chave(arm, "Head", quadro, (0, 0, graus(giro)))
        chave(arm, "OrbitShard", quadro, (0, graus(giro * 3), 0))

    acao = nova_acao(arm, f"{nome}_Action")
    criadas.append(acao.name)
    if nome in FERRAMENTAS:
        for quadro, golpe in ((1, 0.0), (5, -42.0), (10, 14.0), (16, 0.0)):
            chave(arm, "Head", quadro, (graus(golpe), 0, 0))
    else:
        for quadro, golpe in ((1, 0.0), (4, -18.0), (8, 6.0), (12, 0.0)):
            chave(arm, "Head", quadro, (graus(golpe), 0, 0))
            chave(arm, "OrbitShard", quadro, (0, graus(golpe * 2), 0))
    return criadas


ANIMADORES = {
    VOADOR: animar_voador,
    TERRESTRE: animar_terrestre,
    BAU: animar_bau,
    OVO: animar_ovo,
    ESTACAO: animar_estacao,
    CRISTAL: animar_cristal,
}

# Quadro de pico de cada arquetipo, usado no render de conferência.
QUADRO_PICO = {VOADOR: 7, TERRESTRE: 7, BAU: 30, OVO: 30, ESTACAO: 20, CRISTAL: 5}


# ---------------------------------------------------------------- auditoria


def auditar_pesos(obj: bpy.types.Object) -> tuple[float, int]:
    """Percentual de vértices com peso válido e máximo de influências."""
    validos = 0
    maximo = 0
    for vertice in obj.data.vertices:
        influencias = [g for g in vertice.groups if g.weight > LIMITE_PESO]
        total = sum(g.weight for g in influencias)
        if total > 1e-6:
            validos += 1
        maximo = max(maximo, len(influencias))
    total_vertices = max(len(obj.data.vertices), 1)
    return 100.0 * validos / total_vertices, maximo


def ossos_sem_peso(obj: bpy.types.Object, arm: bpy.types.Object) -> list[str]:
    """Ossos de deformação que não receberam nenhum vértice (não animam nada)."""
    com_peso: set[str] = set()
    for vertice in obj.data.vertices:
        for grupo in vertice.groups:
            if grupo.weight > LIMITE_PESO:
                com_peso.add(obj.vertex_groups[grupo.group].name)
    return [
        osso.name
        for osso in arm.data.bones
        if osso.use_deform and osso.name not in com_peso
    ]


def medir_estiramento(obj: bpy.types.Object) -> tuple[float, float]:
    """Maior alongamento de aresta na pose atual, contra o repouso.

    Roblox colapsa ou estica a malha onde o peso está errado, então o maior
    alongamento é a métrica objetiva de "peso ruim" antes mesmo do Studio.
    """
    base = obj.data
    avaliado = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    malha = avaliado.to_mesh()
    # Arestas-sliver (0,02% da malha) distorcem qualquer media: um triangulo
    # degenerado de 0,3 mm estica 30x sem aparecer na tela. O corte de 1% da
    # maior dimensao mede o que o jogador realmente ve.
    limite = max(max(obj.dimensions) * 0.01, 1e-4)
    razoes: list[float] = []
    for aresta in base.edges:
        a, b = aresta.vertices
        repouso = (base.vertices[a].co - base.vertices[b].co).length
        if repouso <= limite:
            continue
        atual = (malha.vertices[a].co - malha.vertices[b].co).length
        razoes.append(atual / repouso)
    avaliado.to_mesh_clear()
    if not razoes:
        return 1.0, 1.0
    razoes.sort()
    p99 = razoes[min(len(razoes) - 1, int(len(razoes) * 0.99))]
    return razoes[-1], p99


def enquadrar_camera(obj: bpy.types.Object) -> None:
    """Posiciona a câmera pela caixa deformada (tampa aberta/asa esticada)."""
    camera = bpy.data.objects.get("CameraPreview")
    if camera is None:
        return
    avaliado = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    malha = avaliado.to_mesh()
    coords = [obj.matrix_world @ v.co for v in malha.vertices]
    avaliado.to_mesh_clear()
    if not coords:
        return
    minimo = Vector(
        (min(c.x for c in coords), min(c.y for c in coords), min(c.z for c in coords))
    )
    maximo = Vector(
        (max(c.x for c in coords), max(c.y for c in coords), max(c.z for c in coords))
    )
    centro = (minimo + maximo) * 0.5
    raio = max((maximo - minimo).length * 0.5, 1e-3)
    direcao = Vector((0.72, -0.88, 0.52)).normalized()
    camera.location = centro + direcao * (raio * 3.05)
    camera.rotation_euler = (
        (centro - camera.location).to_track_quat("-Z", "Y").to_euler()
    )


def copiar_textura(obj: bpy.types.Object, destino: Path) -> str:
    """Salva o PNG da Base Color embutida em assets/rigged_fbx/textures/."""
    for slot in obj.material_slots:
        material = slot.material
        arvore = getattr(material, "node_tree", None)
        if arvore is None:
            continue
        for no in arvore.nodes:
            if no.type != "TEX_IMAGE" or no.image is None:
                continue
            imagem = no.image
            try:
                imagem.filepath_raw = str(destino)
                imagem.file_format = "PNG"
                imagem.save()
                return imagem.name
            except Exception as erro:  # noqa: BLE001 - textura ausente não para o lote
                print(f"[rig] aviso: textura {imagem.name!r} falhou ({erro})")
    return ""


def exportar_fbx(arm: bpy.types.Object, obj: bpy.types.Object, destino: Path) -> None:
    """FBX com armature, animações assadas e textura embutida."""
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = arm
    destino.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.fbx(
        filepath=str(destino),
        use_selection=True,
        object_types={"ARMATURE", "MESH"},
        use_armature_deform_only=True,
        add_leaf_bones=False,
        bake_anim=True,
        bake_anim_use_all_actions=True,
        bake_anim_simplify_factor=0.0,
        path_mode="COPY",
        embed_textures=True,
        apply_scale_options="FBX_SCALE_ALL",
    )


# ------------------------------------------------------------------- pipeline


def processar(caminho: Path) -> dict[str, object]:
    """Riga, anima, renderiza e exporta um modelo; devolve a linha do CSV."""
    inicio = time.time()
    nome = caminho.stem
    arquetipo = ARQUETIPOS.get(nome, ESTACAO)
    linha: dict[str, object] = {"arquivo": caminho.name, "arquetipo": arquetipo}

    limpar_cena()
    malhas = pg.importar(caminho)
    if not malhas:
        raise RuntimeError("nenhuma malha no arquivo")
    pg.descartar_extras()
    pg.assar_transformes(malhas)
    obj = pg.unir(malhas)
    obj.name = nome
    obj.data.name = f"{nome}_malha"
    limpar_para_rig(obj)
    obj.data.calc_loop_triangles()
    linha["tris"] = len(obj.data.loop_triangles)
    linha["vertices"] = len(obj.data.vertices)

    minimo, maximo = caixa(obj)
    arm = criar_armature(f"{nome}_rig")
    CRIADORES[arquetipo](arm, minimo, maximo)
    bpy.ops.object.mode_set(mode="OBJECT")
    linha["ossos"] = len(arm.data.bones)

    if arquetipo in ORGANICOS:
        # Orfaos antes de suavizar: o peso por proximidade precisa entrar na
        # suavizacao das juntas, senao vira um bloco rígido sem transição.
        pesar_auto(obj, arm, maximo.z - minimo.z)
        orfaos = preencher_orfaos(obj, arm)
        suavizar_pesos(obj)
    else:
        pesar_rigido(obj, arquetipo, minimo, maximo)
        ligar_armature(obj, arm)
        orfaos = preencher_orfaos(obj, arm)

    limitar_pesos(obj)
    linha["orfaos"] = orfaos
    linha["acoes"] = "|".join(ANIMADORES[arquetipo](arm, nome))

    valido, maximo_influencias = auditar_pesos(obj)
    linha["peso_valido_pct"] = f"{valido:.1f}"
    linha["max_influencias"] = maximo_influencias

    vazios = ossos_sem_peso(obj, arm)
    linha["ossos_vazios"] = ",".join(vazios) if vazios else "-"
    if vazios:
        print(f"[rig] aviso: {nome} sem peso em {', '.join(vazios)}")

    bpy.context.scene.frame_set(QUADRO_PICO[arquetipo])
    esticado, p99 = medir_estiramento(obj)
    linha["esticamento_max"] = f"{esticado:.2f}"
    linha["esticamento_p99"] = f"{p99:.2f}"
    pg.configurar_render()
    enquadrar_camera(obj)
    pg.renderizar(PREVIEW / f"{nome}.png")

    TEXTURAS.mkdir(parents=True, exist_ok=True)
    textura = copiar_textura(obj, TEXTURAS / f"{nome}.png")
    linha["textura"] = "sim" if textura else "nao"
    exportar_fbx(arm, obj, DESTINO / f"{nome}.fbx")

    linha["segundos"] = round(time.time() - inicio, 1)
    linha["status"] = "ok"
    return linha


COLUNAS = [
    "arquivo",
    "arquetipo",
    "ossos",
    "acoes",
    "vertices",
    "orfaos",
    "peso_valido_pct",
    "max_influencias",
    "textura",
    "tris",
    "ossos_vazios",
    "esticamento_max",
    "esticamento_p99",
    "segundos",
    "status",
]


def main() -> int:
    argumentos = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    filtro: set[str] = set()
    if "--so" in argumentos:
        posicao = argumentos.index("--so")
        bruto = argumentos[posicao + 1] if posicao + 1 < len(argumentos) else ""
        filtro = {p.strip() for p in bruto.split(",") if p.strip()}

    arquivos = sorted(ORIGEM.glob("*.glb"))
    if filtro:
        arquivos = [a for a in arquivos if a.stem in filtro]
    if not arquivos:
        print(f"[rig] nenhum .glb em {ORIGEM}")
        return 1

    DESTINO.mkdir(parents=True, exist_ok=True)
    PREVIEW.mkdir(parents=True, exist_ok=True)
    print(f"[rig] {len(arquivos)} arquivo(s) -> {DESTINO}")

    linhas: list[dict[str, object]] = []
    for caminho in arquivos:
        try:
            linha = processar(caminho)
        except Exception as erro:  # noqa: BLE001 - o relatório registra a falha
            linha = {"arquivo": caminho.name, "status": f"erro: {erro}"}
        linhas.append(linha)
        print(f"[rig] {linha['arquivo']:34} {linha['status']}")

    relatorio = DESTINO / "relatorio_rig.csv"
    with relatorio.open("w", newline="", encoding="utf-8") as arquivo_csv:
        escritor = csv.DictWriter(arquivo_csv, fieldnames=COLUNAS, restval="")
        escritor.writeheader()
        for linha in linhas:
            escritor.writerow(linha)
    print(f"[rig] relatorio: {relatorio}")

    if len(arquivos) >= 12:
        grade = pg.gerar_grid(PREVIEW, PREVIEW / "_GRID_36_RIGGED.png")
        if grade:
            print(f"[rig] grade: {grade}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
