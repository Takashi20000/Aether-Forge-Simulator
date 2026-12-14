"""Higieniza, otimiza e exporta .glb texturizados (Hunyuan3D-2 / Meshy / TripoSR).

Uso (dentro do Blender):
    blender --background --python tools/processar_glb.py -- <pasta_bruta> <pasta_pronta> [opcoes]

Opcoes:
    --preview          render 512x512 de conferencia por arquivo
    --grid             mosaico 6x6 _GRID_36_MODELOS.png com os nomes
    --listar-ilhas     imprime indice, tris, dimensoes, centro e cor das maiores ilhas
    --tirar-ilhas 3,9  remove as ilhas pelos indices do --listar-ilhas
    --forcar           reprocessa mesmo com erro de leitura (nao usado no lote)

Pipeline por arquivo:
 1. Importa, descarta cameras/luzes/empties e une as malhas.
 2. Limpeza em ilhas: micro-ruido solto no ar e chapas claras de fundo 2D.
 3. Saneamento: solda 1e-4, vertices soltos, faces degeneradas, normais para fora.
 4. Decimate COLLAPSE com delimit UV/SEAM (nao rasga costura) ate o alvo da categoria.
 5. Normaliza: maior dimensao 2,0, X/Y em 0, base exatamente em Z = 0.
 6. Shade Smooth + Sharp acima do angulo da categoria + Weighted Normal.
 7. Textura base em 1024 (moeda 512) com LANCZOS e polimento PIL; PBR do Roblox.
 8. Exporta GLB com PNG embutido sem perda e escreve relatorio_glb.csv.
"""

from __future__ import annotations

import csv
import math
import sys
import tempfile
import time
from io import BytesIO
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, kdtree

# Pillow fica em tools/_vendor para nao instalar nada no Blender do usuario.
_VENDOR = Path(__file__).resolve().parent / "_vendor"
if _VENDOR.exists():
    sys.path.insert(0, str(_VENDOR))

from PIL import Image, ImageDraw, ImageEnhance, ImageFont  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
PREVIEW = RAIZ / "debug_screenshots" / "glb_preview"

# Ordem fixa das colunas do relatorio: os scripts cirurgicos reusam esta lista
# para gravar linhas compativeis e mesclar no CSV oficial.
COLUNAS = [
    "arquivo",
    "categoria",
    "alvo_tris",
    "teto_tris",
    "malhas_importadas",
    "vertices_antes",
    "vertices_depois",
    "ilhas_removidas",
    "faces_removidas",
    "ilhas_claras",
    "tem_textura",
    "uv",
    "textura_origem",
    "textura_px",
    "escala",
    "dimensoes_m",
    "min_z",
    "tris_antes",
    "tris_depois",
    "decimado",
    "preview",
    "segundos",
    "status",
]

# Alvo = para onde decimar quando passa do teto; teto = limite duro do Roblox.
CATEGORIAS: dict[str, dict[str, object]] = {
    "moeda": {
        "alvo": 350,
        "teto": 500,
        "angulo": 32.0,
        "textura": 512,
        "pistas": ("moeda", "coin", "ticket", "token"),
    },
    "ferramenta": {
        "alvo": 1200,
        "teto": 1800,
        "angulo": 32.0,
        "textura": 1024,
        "pistas": (
            "extrator",
            "broca",
            "lanca",
            "manopla",
            "nucleo",
            "pick",
            "picareta",
            "drill",
            "tool",
            "arma",
            "weapon",
        ),
    },
    "ovo": {
        "alvo": 1600,
        "teto": 2200,
        "angulo": 38.0,
        "textura": 1024,
        "pistas": ("ovo", "egg"),
    },
    # Cenario vem antes de cristal: 3d_28_ArvoreCristal e cenario, nao cristal.
    "cenario": {
        "alvo": 3200,
        "teto": 4800,
        "angulo": 38.0,
        "textura": 1024,
        "pistas": ("arvore", "tree", "portal", "placa", "sign", "meteor", "meteoro"),
    },
    # Pet vem antes de cristal: metade dos pets tem "cristal" no nome
    # (PetCristalito, PetRaposaCristalina) e decimaria como cristal.
    "pet": {
        "alvo": 2600,
        "teto": 3800,
        "angulo": 38.0,
        "textura": 1024,
        "pistas": (
            "pet",
            "golem",
            "dragao",
            "dragon",
            "phoenix",
            "fenix",
            "coruja",
            "owl",
            "raposa",
            "guardiao",
            "dourado",
            "etereo",
            "cristalito",
            "creature",
        ),
    },
    "cristal": {
        "alvo": 1500,
        "teto": 2200,
        "angulo": 32.0,
        "textura": 1024,
        "pistas": ("cristal", "crystal", "gem", "gema", "shard"),
    },
    "estacao": {
        "alvo": 2600,
        "teto": 3800,
        "angulo": 38.0,
        "textura": 1024,
        "pistas": (
            "mesa",
            "forja",
            "altar",
            "maquina",
            "fusao",
            "santuario",
            "bau",
            "forge",
            "bench",
            "bancada",
            "shrine",
            "machine",
            "chest",
        ),
    },
}
CATEGORIA_PADRAO = "cenario"

DIMENSAO_ALVO = 2.0
FACES_MINIMAS = 15
# Ilha desconectada mais fina que isto e considerada placa de fundo.
ACHATAMENTO_PLACA = 0.06
# Chapa fina so cai se for grande E branca/cinza-clara (backdrop 2D).
LIMIAR_PLACA = 0.3
SATURACAO_MAX_CLARA = 0.1
LUMINANCIA_MIN_CLARA = 0.55
# Micro-ruido: poucas faces, pequeno e longe de qualquer outra peca.
LIMIAR_MICRO = 0.08
LIMIAR_FIO = 0.12
FACES_FIO = 60
# Saneamento e acabamento.
DISTANCIA_SOLDAGEM = 0.0001
AREA_DEGENERADA = 1e-9
PESO_NORMAL = 50
# Textura: teto nativo do MeshPart do Roblox Studio.
TETO_TEXTURA = 1024
NITIDEZ = 1.18
CONTRASTE = 1.06
SATURACAO = 1.08
# PBR calibrado para o Roblox (sem mapa de reflexao dedicado).
ROUGHNESS = 0.82
METALLIC = 0.0
SPECULAR_IOR = 0.15
# Lado da copia da textura usada para amostrar a cor media da ilha.
LADO_AMOSTRA = 256

# Cache das texturas de cor base ja reduzidas, por nome de imagem.
_PIXELS: dict[str, np.ndarray | None] = {}


def categoria_de(nome: str) -> str:
    """Deduz a categoria pelo nome do arquivo, com fallback seguro."""
    minusculo = nome.lower()
    for categoria, dados in CATEGORIAS.items():
        if any(pista in minusculo for pista in dados["pistas"]):  # type: ignore[union-attr]
            return categoria
    return CATEGORIA_PADRAO


def limpar_cena() -> None:
    """Comeca cada arquivo de uma cena vazia, sem sobras do anterior."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # O cache de texturas e por nome de imagem; outro arquivo pode reusar o
    # mesmo nome com conteudo diferente, entao zera a cada modelo.
    _PIXELS.clear()


def importar(caminho: Path) -> list[bpy.types.Object]:
    """Importa o .glb e devolve apenas as malhas encontradas."""
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(caminho))
    novos = [obj for obj in bpy.data.objects if obj not in antes]
    if not novos:
        # Alguns importadores nao criam objetos em cena vazia: varre tudo.
        novos = list(bpy.data.objects)
    return [obj for obj in novos if obj.type == "MESH"]


def descartar_extras() -> None:
    """Remove cameras, luzes, empties e qualquer objeto que nao seja malha."""
    sobrando = [obj for obj in bpy.data.objects if obj.type != "MESH"]
    for obj in sobrando:
        bpy.data.objects.remove(obj, do_unlink=True)


def assar_transformes(malhas: list[bpy.types.Object]) -> None:
    """Leva a transformacao de mundo para os vertices e solta os pais."""
    for obj in malhas:
        obj.data.transform(obj.matrix_world)
        obj.matrix_world = Matrix.Identity(4)
        obj.parent = None


def unir(malhas: list[bpy.types.Object]) -> bpy.types.Object:
    """Une todas as malhas num unico objeto (mantendo materiais)."""
    if len(malhas) == 1:
        return malhas[0]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in malhas:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = malhas[0]
    bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


# --------------------------------------------------------------- textura


def _pixels_reduzidos(imagem: bpy.types.Image) -> np.ndarray | None:
    """Copia a textura em LADO_AMOSTRA x LADO_AMOSTRA e devolve HxWx4 em cache."""
    if imagem.name in _PIXELS:
        return _PIXELS[imagem.name]
    _PIXELS[imagem.name] = None
    try:
        # `.size` antes de `has_data` e proposital: em background mode a imagem
        # empacotada so carrega o buffer no primeiro acesso.
        largura, altura = imagem.size
        if largura == 0 or altura == 0 or not imagem.has_data:
            return None
        copia = imagem.copy()
        try:
            copia.scale(LADO_AMOSTRA, LADO_AMOSTRA)
            largura, altura = copia.size
            bruto = np.empty(largura * altura * 4, dtype=np.float32)
            copia.pixels.foreach_get(bruto)
            _PIXELS[imagem.name] = bruto.reshape(altura, largura, 4)
        finally:
            bpy.data.images.remove(copia)
    except Exception as erro:  # noqa: BLE001 - textura quebrada nao pode parar o lote
        print(f"[glb] aviso: textura {imagem.name!r} nao amostrada ({erro})")
        _PIXELS[imagem.name] = None
    return _PIXELS[imagem.name]


def _cor_do_material(
    material: bpy.types.Material | None,
) -> tuple[np.ndarray | None, tuple[float, float, float]]:
    """Textura de cor base (pixels reduzidos ou None) e fator de cor do material."""
    fator: tuple[float, float, float] = (1.0, 1.0, 1.0)
    if material is None:
        return None, fator
    fator = tuple(float(c) for c in material.diffuse_color)[:3]
    arvore = getattr(material, "node_tree", None)
    if arvore is None:
        return None, fator
    raiz = next((no for no in arvore.nodes if no.type == "BSDF_PRINCIPLED"), None)
    if raiz is None:
        return None, fator
    entrada = raiz.inputs.get("Base Color")
    if entrada is None:
        return None, fator
    valor = tuple(float(c) for c in entrada.default_value)[:3]
    if len(valor) == 3:
        fator = valor
    if not entrada.is_linked:
        return None, fator
    imagem = getattr(entrada.links[0].from_node, "image", None)
    if imagem is None:
        return None, fator
    return _pixels_reduzidos(imagem), fator


def _cor_media_ilha(
    grupo: list[bmesh.types.BMFace],
    uv_layer: bmesh.types.BMLayerCollection | None,
    cores: list[tuple[np.ndarray | None, tuple[float, float, float]]],
) -> tuple[float, float, float] | None:
    """Cor media da ilha: textura amostrada nas UVs ou cor do material."""
    soma = np.zeros(3, dtype=np.float64)
    amostras = 0
    passo = max(1, len(grupo) // 80)
    for posicao, face in enumerate(grupo):
        if posicao % passo:
            continue
        indice = face.material_index
        pixels, fator = (
            cores[indice] if indice < len(cores) else (None, (1.0, 1.0, 1.0))
        )
        if pixels is None or uv_layer is None:
            soma += np.array(fator, dtype=np.float64)
            amostras += 1
            continue
        altura, largura = pixels.shape[0], pixels.shape[1]
        for loop in face.loops:
            uv = loop[uv_layer].uv
            x = min(largura - 1, max(0, int((uv.x % 1.0) * largura)))
            y = min(altura - 1, max(0, int((uv.y % 1.0) * altura)))
            soma += pixels[y, x, :3]
            amostras += 1
    if amostras == 0:
        return None
    return (
        float(soma[0] / amostras),
        float(soma[1] / amostras),
        float(soma[2] / amostras),
    )


def _clara_neutra(cor: tuple[float, float, float]) -> bool:
    """Branco/cinza-claro sem matiz: a assinatura de fundo 2D reconstruido."""
    maior = max(cor)
    menor = min(cor)
    if maior <= 1e-6:
        return False
    saturacao = (maior - menor) / maior
    luminancia = 0.2126 * cor[0] + 0.7152 * cor[1] + 0.0722 * cor[2]
    return saturacao <= SATURACAO_MAX_CLARA and luminancia >= LUMINANCIA_MIN_CLARA


# ---------------------------------------------------------------- ilhas


def triangulos(bm: bmesh.types.BMesh) -> int:
    """Conta triangulos sem precisar triangulizar a malha."""
    return sum(max(len(face.verts) - 2, 0) for face in bm.faces)


def ilhas(bm: bmesh.types.BMesh) -> list[list[bmesh.types.BMFace]]:
    """Agrupa as faces por componente conectado (union-find sobre as arestas)."""
    bm.verts.ensure_lookup_table()
    bm.verts.index_update()
    pai = list(range(len(bm.verts)))

    def raiz(indice: int) -> int:
        while pai[indice] != indice:
            pai[indice] = pai[pai[indice]]
            indice = pai[indice]
        return indice

    def unir(a: int, b: int) -> None:
        ra, rb = raiz(a), raiz(b)
        if ra != rb:
            pai[ra] = rb

    # Costura de UV: o exportador glTF separa vertices que estao na mesma
    # posicao. Sem juntar por posicao, cada triangulo de uma costura vira
    # "ilha solta" e a limpeza apaga face legitima (buraco no meio do modelo).
    posicoes = kdtree.KDTree(len(bm.verts))
    for vertice in bm.verts:
        posicoes.insert(vertice.co, vertice.index)
    posicoes.balance()
    for vertice in bm.verts:
        co, vizinho, _ = posicoes.find(vertice.co)
        if vizinho > vertice.index and (co - vertice.co).length <= DISTANCIA_SOLDAGEM:
            unir(vertice.index, vizinho)

    for aresta in bm.edges:
        unir(aresta.verts[0].index, aresta.verts[1].index)

    grupos: dict[int, list[bmesh.types.BMFace]] = {}
    for face in bm.faces:
        grupos.setdefault(raiz(face.verts[0].index), []).append(face)
    return list(grupos.values())


def remover_sujeira(obj: bpy.types.Object) -> dict[str, int]:
    """Tira micro-ruido solto, placas de fundo e chapas claras de fundo 2D."""
    malha = obj.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    grupos = ilhas(bm)
    if len(grupos) <= 1:
        bm.free()
        return {"ilhas_removidas": 0, "faces_removidas": 0, "ilhas_claras": 0}

    def tris(grupo: list[bmesh.types.BMFace]) -> int:
        return sum(max(len(f.verts) - 2, 0) for f in grupo)

    # Ordem estavel (maior -> menor) por triangulos.
    ordenadas = sorted(grupos, key=tris, reverse=True)
    todos = [v.co for f in bm.faces for v in f.verts]
    extensao = max(
        max(p[0] for p in todos) - min(p[0] for p in todos),
        max(p[1] for p in todos) - min(p[1] for p in todos),
        max(p[2] for p in todos) - min(p[2] for p in todos),
    )

    # KD-tree de todos os vertices: diz se a ilha esta isolada no ar.
    bm.verts.ensure_lookup_table()
    bm.verts.index_update()
    arvore = kdtree.KDTree(len(bm.verts))
    for vertice in bm.verts:
        arvore.insert(vertice.co, vertice.index)
    arvore.balance()

    uv_layer = bm.loops.layers.uv.active
    cores = [_cor_do_material(slot.material) for slot in obj.material_slots]

    descartar: list[bmesh.types.BMFace] = []
    removidas = 0
    claras = 0
    for posicao, grupo in enumerate(ordenadas):
        faces_ilha = tris(grupo)
        pontos = [v.co for f in grupo for v in f.verts]
        minimo = Vector(
            (
                min(p.x for p in pontos),
                min(p.y for p in pontos),
                min(p.z for p in pontos),
            )
        )
        maximo = Vector(
            (
                max(p.x for p in pontos),
                max(p.y for p in pontos),
                max(p.z for p in pontos),
            )
        )
        dimensoes = maximo - minimo
        eixos = sorted(dimensoes)
        achatamento = eixos[0] / eixos[2] if eixos[2] > 0 else 1.0
        chapa = achatamento < ACHATAMENTO_PLACA
        # Amostrar cor custa caro: so nas chapas.
        cor = _cor_media_ilha(grupo, uv_layer, cores) if chapa else None

        centro = (minimo + maximo) * 0.5
        raio = max(eixos[2] * 0.75, extensao * 0.015)
        indices_ilha = {v.index for f in grupo for v in f.verts}
        solta: bool | None = None

        def esta_solta() -> bool:
            """True se nenhum vertice de fora cai dentro do raio da ilha."""
            nonlocal solta
            if solta is None:
                solta = True
                for _, indice, _ in arvore.find_range(centro, raio):
                    if indice not in indices_ilha:
                        solta = False
                        break
            return solta

        motivo = ""
        if (
            posicao != 0
            and faces_ilha < FACES_MINIMAS
            and eixos[2] < extensao * LIMIAR_MICRO
            and esta_solta()
        ):
            motivo = "micro-ruido"
        elif (
            chapa
            and faces_ilha >= FACES_MINIMAS
            and eixos[2] >= extensao * LIMIAR_PLACA
            and cor is not None
            and _clara_neutra(cor)
        ):
            motivo = "placa-clara"
        elif (
            chapa
            and faces_ilha <= FACES_FIO
            and eixos[2] >= extensao * LIMIAR_FIO
            and cor is not None
            and _clara_neutra(cor)
            and esta_solta()
        ):
            motivo = "fio-claro"

        if motivo:
            descartar.extend(grupo)
            removidas += 1
            if motivo in ("placa-clara", "fio-claro"):
                claras += 1

    if len(descartar) >= len(bm.faces):
        bm.free()
        return {"ilhas_removidas": 0, "faces_removidas": 0, "ilhas_claras": 0}

    faces_removidas = len(descartar)
    if descartar:
        bmesh.ops.delete(bm, geom=descartar, context="FACES")
        soltos = [v for v in bm.verts if not v.link_faces]
        if soltos:
            bmesh.ops.delete(bm, geom=soltos, context="VERTS")
        bm.to_mesh(malha)
    bm.free()
    malha.update()
    return {
        "ilhas_removidas": removidas,
        "faces_removidas": faces_removidas,
        "ilhas_claras": claras,
    }


# ------------------------------------------------------------ saneamento


def sanear(obj: bpy.types.Object) -> dict[str, int]:
    """Solda vertices, remove soltos/degenerados e refaz as normais para fora."""
    malha = obj.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    antes = len(bm.verts)

    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=DISTANCIA_SOLDAGEM)
    # Faces de area zero fazem o importador do Roblox rejeitar o mesh.
    bmesh.ops.dissolve_degenerate(bm, dist=DISTANCIA_SOLDAGEM, edges=bm.edges)
    soltos = [v for v in bm.verts if not v.link_faces]
    if soltos:
        bmesh.ops.delete(bm, geom=soltos, context="VERTS")
    degeneradas = [f for f in bm.faces if f.calc_area() <= AREA_DEGENERADA]
    if degeneradas:
        bmesh.ops.delete(bm, geom=degeneradas, context="FACES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    bm.to_mesh(malha)
    bm.free()
    malha.update()
    return {"vertices_antes": antes, "vertices_depois": len(malha.vertices)}


def remover_ilhas(
    obj: bpy.types.Object,
    indices: tuple[int, ...] = (),
    listar: bool = False,
) -> dict[str, int]:
    """Remove ilhas soltas por indice, DEPOIS da soldagem.

    A soldagem e o que da sentido ao indice: antes dela a superficie vem
    partida em cascas por costura de UV e cada casca parece uma peca solta.
    """
    malha = obj.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    grupos = ilhas(bm)
    if len(grupos) <= 1:
        bm.free()
        return {"ilhas_removidas": 0, "faces_removidas": 0}

    def tris(grupo: list[bmesh.types.BMFace]) -> int:
        return sum(max(len(f.verts) - 2, 0) for f in grupo)

    ordenadas = sorted(grupos, key=tris, reverse=True)
    pedidos = set(indices)
    descartar: list[bmesh.types.BMFace] = []
    removidas = 0
    for posicao, grupo in enumerate(ordenadas):
        if listar and posicao < 20:
            pontos = [v.co for f in grupo for v in f.verts]
            minimo = Vector(
                (
                    min(p.x for p in pontos),
                    min(p.y for p in pontos),
                    min(p.z for p in pontos),
                )
            )
            maximo = Vector(
                (
                    max(p.x for p in pontos),
                    max(p.y for p in pontos),
                    max(p.z for p in pontos),
                )
            )
            dimensoes = maximo - minimo
            centro = (minimo + maximo) * 0.5
            marca = " <== retirar" if posicao in pedidos else ""
            print(
                f"[ilha] {posicao:2d} tris={tris(grupo):6d} "
                f"dims={dimensoes[0]:.2f}x{dimensoes[1]:.2f}x{dimensoes[2]:.2f} "
                f"centro=({centro[0]:.2f},{centro[1]:.2f},{centro[2]:.2f})"
                f"{marca}"
            )
        if posicao in pedidos and posicao != 0:
            descartar.extend(grupo)
            removidas += 1

    if len(descartar) >= len(bm.faces):
        bm.free()
        return {"ilhas_removidas": 0, "faces_removidas": 0}

    faces_removidas = len(descartar)
    if descartar:
        bmesh.ops.delete(bm, geom=descartar, context="FACES")
        soltos = [v for v in bm.verts if not v.link_faces]
        if soltos:
            bmesh.ops.delete(bm, geom=soltos, context="VERTS")
        bm.to_mesh(malha)
    bm.free()
    malha.update()
    return {"ilhas_removidas": removidas, "faces_removidas": faces_removidas}


# --------------------------------------------------------------- decimate


def decimar(obj: bpy.types.Object, alvo: int, teto: int) -> tuple[int, int, bool]:
    """Decima ate o alvo da categoria sem rasgar as costuras de UV."""
    malha = obj.data
    malha.calc_loop_triangles()
    antes = len(malha.loop_triangles)
    if antes <= teto:
        return antes, antes, False
    modificador = obj.modifiers.new(name="Decimate", type="DECIMATE")
    modificador.decimate_type = "COLLAPSE"
    modificador.ratio = alvo / float(antes)
    # Delimitar por UV e SEAM impede que as ilhas de textura se separem.
    modificador.delimit = {"UV", "SEAM"}
    modificador.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modificador.name)
    obj.data.calc_loop_triangles()
    return antes, len(obj.data.loop_triangles), True


# ------------------------------------------------------------- acabamento


def normalizar(
    obj: bpy.types.Object,
) -> tuple[float, tuple[float, float, float], float]:
    """Maior dimensao -> 2.0, X/Y centrados em 0 e base exatamente em Z = 0."""
    malha = obj.data
    coords = [v.co for v in malha.vertices]
    if not coords:
        return 1.0, (0.0, 0.0, 0.0), 0.0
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
    tamanho = maximo - minimo
    maior = max(tamanho.x, tamanho.y, tamanho.z)
    escala = DIMENSAO_ALVO / maior if maior > 1e-9 else 1.0
    centro_x = (minimo.x + maximo.x) * 0.5
    centro_y = (minimo.y + maximo.y) * 0.5
    malha.transform(
        Matrix.Scale(escala, 4)
        @ Matrix.Translation(Vector((-centro_x, -centro_y, -minimo.z)))
    )
    malha.update()
    base = min(v.co.z for v in malha.vertices)
    if abs(base) > 0.0:
        # Fecha o residuo de ponto flutuante para a base ficar exatamente em 0.
        malha.transform(Matrix.Translation(Vector((0.0, 0.0, -base))))
        malha.update()
    return escala, (tamanho.x * escala, tamanho.y * escala, tamanho.z * escala), 0.0


def acabamento(obj: bpy.types.Object, angulo: float) -> int:
    """Shade Smooth, marca quinas acima do angulo e aplica Weighted Normal."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.shade_smooth()

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_mode(type="EDGE")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.mesh.edges_select_sharp(sharpness=math.radians(angulo))
    bpy.ops.mesh.mark_sharp(clear=False)
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")

    modificador = obj.modifiers.new(name="WeightedNormal", type="WEIGHTED_NORMAL")
    modificador.keep_sharp = True
    modificador.weight = PESO_NORMAL
    bpy.ops.object.modifier_apply(modifier=modificador.name)
    return sum(1 for aresta in obj.data.edges if aresta.use_edge_sharp)


# --------------------------------------------------------------- textura


def _png_da_imagem(imagem: bpy.types.Image) -> bytes | None:
    """Bytes do PNG original empacotado (sem passar por conversao de cor)."""
    pacote = getattr(imagem, "packed_file", None)
    if pacote is not None and pacote.data:
        return bytes(pacote.data)
    if imagem.filepath:
        caminho = Path(bpy.path.abspath(imagem.filepath))
        if caminho.exists():
            return caminho.read_bytes()
    return None


def _polir(dados: bytes, lado: int, polir: bool) -> tuple[bytes, tuple[int, int]]:
    """Reduz para `lado` com LANCZOS e aplica o polimento de cor."""
    with Image.open(BytesIO(dados)) as bruta:
        imagem = bruta.convert("RGB")
    if max(imagem.size) > lado:
        imagem = imagem.resize((lado, lado), Image.LANCZOS)
    if polir:
        # Realca o que a IA pintou sem estourar as cores no Roblox.
        imagem = ImageEnhance.Sharpness(imagem).enhance(NITIDEZ)
        imagem = ImageEnhance.Contrast(imagem).enhance(CONTRASTE)
        imagem = ImageEnhance.Color(imagem).enhance(SATURACAO)
    saida = BytesIO()
    imagem.save(saida, format="PNG", optimize=True)
    return saida.getvalue(), imagem.size


def _imagem_base(obj: bpy.types.Object) -> bpy.types.Image | None:
    """Primeira imagem ligada em Base Color (a textura pintada do asset)."""
    for slot in obj.material_slots:
        material = slot.material
        arvore = getattr(material, "node_tree", None)
        if arvore is None:
            continue
        raiz = next((n for n in arvore.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if raiz is None:
            continue
        entrada = raiz.inputs.get("Base Color")
        if entrada is None or not entrada.is_linked:
            continue
        imagem = getattr(entrada.links[0].from_node, "image", None)
        if imagem is not None and imagem.size[0] > 0:
            return imagem
    return None


def _substituir_imagem(
    obj: bpy.types.Object, antiga: bpy.types.Image, nova: bpy.types.Image
) -> None:
    """Troca a textura antiga pela processada em todos os nos que a usavam."""
    for slot in obj.material_slots:
        arvore = getattr(slot.material, "node_tree", None)
        if arvore is None:
            continue
        for no in arvore.nodes:
            if getattr(no, "image", None) is antiga:
                no.image = nova


def preparar_texturas(
    obj: bpy.types.Object, lado: int, pasta_temp: Path
) -> dict[str, object]:
    """Reduz/polimento a textura base e devolve o estado para o relatorio."""
    base = _imagem_base(obj)
    tem_uv = bool(obj.data.uv_layers)
    if base is None:
        return {
            "tem_textura": "nao",
            "uv": "sim" if tem_uv else "nao",
            "textura_px": "",
        }

    dados = _png_da_imagem(base)
    largura, altura = base.size
    if dados is None:
        return {
            "tem_textura": "sim",
            "uv": "sim" if tem_uv else "nao",
            "textura_px": f"{largura}x{altura}",
        }
    processado, (nova_largura, nova_altura) = _polir(dados, lado, polir=True)
    temp = pasta_temp / f"{obj.name}_{nova_largura}.png"
    temp.write_bytes(processado)

    nova = bpy.data.images.load(str(temp), check_existing=False)
    nova.name = f"Tex_{obj.name}"
    nova.colorspace_settings.name = "sRGB"
    nova.pack()
    _substituir_imagem(obj, base, nova)
    try:
        bpy.data.images.remove(base)
    except Exception:  # noqa: BLE001 - imagem pode estar em uso
        pass
    return {
        "tem_textura": "sim",
        "uv": "sim" if tem_uv else "nao",
        "textura_px": f"{nova_largura}x{nova_altura}",
        "textura_origem": f"{largura}x{altura}",
    }


def calibrar_material(obj: bpy.types.Object) -> None:
    """PBR conservador para o Roblox: metal 0, rugoso, especular baixo."""
    for slot in obj.material_slots:
        material = slot.material
        arvore = getattr(material, "node_tree", None)
        if arvore is None:
            continue
        raiz = next((n for n in arvore.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if raiz is None:
            continue
        raiz.inputs["Roughness"].default_value = ROUGHNESS
        raiz.inputs["Metallic"].default_value = METALLIC
        if "Specular IOR Level" in raiz.inputs:
            raiz.inputs["Specular IOR Level"].default_value = SPECULAR_IOR


# ---------------------------------------------------------------- render


def configurar_render() -> None:
    """Cena neutra: fundo cinza, luz de preenchimento e sol."""
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.samples = 48
    cena.cycles.use_denoising = True
    cena.render.resolution_x = 512
    cena.render.resolution_y = 512
    cena.render.film_transparent = False
    cena.view_settings.view_transform = "Standard"

    mundo = bpy.data.worlds.get("MundoPreview") or bpy.data.worlds.new("MundoPreview")
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes["Background"]
    fundo.inputs["Color"].default_value = (0.22, 0.23, 0.25, 1.0)
    fundo.inputs["Strength"].default_value = 0.9
    cena.world = mundo

    if "Sol" not in bpy.data.objects:
        sol_dados = bpy.data.lights.new("Sol", type="SUN")
        sol_dados.energy = 3.2
        sol_dados.angle = math.radians(12)
        sol = bpy.data.objects.new("Sol", sol_dados)
        sol.rotation_euler = (math.radians(56), 0.0, math.radians(38))
        cena.collection.objects.link(sol)

    if "Preenchimento" not in bpy.data.objects:
        area_dados = bpy.data.lights.new("Preenchimento", type="AREA")
        area_dados.energy = 220
        area_dados.size = 4.0
        area = bpy.data.objects.new("Preenchimento", area_dados)
        area.location = (-2.6, 2.0, 3.0)
        area.rotation_euler = (math.radians(52), 0.0, math.radians(-140))
        cena.collection.objects.link(area)

    if "CameraPreview" not in bpy.data.objects:
        camera_dados = bpy.data.cameras.new("CameraPreview")
        camera_dados.lens = 55
        camera = bpy.data.objects.new("CameraPreview", camera_dados)
        camera.location = (2.47, -3.0, 2.31)
        alvo = Vector((0.0, 0.0, 0.95))
        camera.rotation_euler = (
            (alvo - camera.location).to_track_quat("-Z", "Y").to_euler()
        )
        cena.collection.objects.link(camera)
    cena.camera = bpy.data.objects["CameraPreview"]


def renderizar(caminho: Path) -> None:
    """Render 3/4 de 512x512 para conferencia visual."""
    caminho.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.scene.render.filepath = str(caminho)
    bpy.context.scene.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------- export


def exportar(obj: bpy.types.Object, destino: Path) -> None:
    """Exporta so o objeto tratado, em GLB, com PNG embutido sem perda."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    destino.parent.mkdir(parents=True, exist_ok=True)
    opcoes = {
        "filepath": str(destino),
        "export_format": "GLB",
        "use_selection": True,
        "export_apply": True,
    }
    # AUTO mantem PNG quando a origem e PNG (vide enum: AUTO/JPEG/WEBP/NONE).
    bpy.ops.export_scene.gltf(export_image_format="AUTO", **opcoes)


# ------------------------------------------------------------------ lote


def processar(
    caminho: Path,
    destino: Path,
    com_preview: bool,
    listar: bool = False,
    tirar: tuple[int, ...] = (),
) -> dict[str, object]:
    """Pipeline completo de um arquivo; devolve a linha do relatorio."""
    inicio = time.time()
    categoria = categoria_de(caminho.stem)
    dados = CATEGORIAS[categoria]
    alvo = int(dados["alvo"])  # type: ignore[arg-type]
    teto = int(dados["teto"])  # type: ignore[arg-type]
    angulo = float(dados["angulo"])  # type: ignore[arg-type]
    lado = int(dados["textura"])  # type: ignore[arg-type]
    linha: dict[str, object] = {
        "arquivo": caminho.name,
        "categoria": categoria,
        "alvo_tris": alvo,
        "teto_tris": teto,
    }
    limpar_cena()
    malhas = importar(caminho)
    linha["malhas_importadas"] = len(malhas)
    if not malhas:
        raise RuntimeError("nenhuma malha no arquivo")
    descartar_extras()
    assar_transformes(malhas)
    obj = unir(malhas)
    obj.name = caminho.stem
    # Limpeza automatica ANTES da soldagem: os modelos vem com a superficie
    # partida em cascas por costura de UV, e soldar antes funde chao/placa ao
    # corpo (o dragao pisa na chapa branca e ela deixa de ser ilha solta).
    sujeira = remover_sujeira(obj)
    linha["ilhas_removidas"] = sujeira["ilhas_removidas"]
    linha["faces_removidas"] = sujeira["faces_removidas"]
    linha["ilhas_claras"] = sujeira["ilhas_claras"]

    saneado = sanear(obj)
    linha["vertices_antes"] = saneado["vertices_antes"]
    linha["vertices_depois"] = saneado["vertices_depois"]

    # Depois de soldar, a ilha e peca de verdade: e aqui que o indice de
    # --listar-ilhas / --tirar-ilhas vale.
    if tirar or listar:
        manuais = remover_ilhas(obj, tuple(tirar), listar)
        linha["ilhas_removidas"] += manuais["ilhas_removidas"]  # type: ignore[operator]
        linha["faces_removidas"] += manuais["faces_removidas"]  # type: ignore[operator]

    tris_antes, tris_depois, decimado = decimar(obj, alvo, teto)
    linha["tris_antes"] = tris_antes
    linha["tris_depois"] = tris_depois
    linha["decimado"] = "sim" if decimado else "nao"

    escala, dimensoes, base = normalizar(obj)
    linha["escala"] = round(escala, 5)
    linha["dimensoes_m"] = "x".join(f"{d:.2f}" for d in dimensoes)
    linha["min_z"] = f"{base:.3f}"

    acabamento(obj, angulo)
    calibrar_material(obj)
    with tempfile.TemporaryDirectory() as temp:
        linha.update(preparar_texturas(obj, lado, Path(temp)))
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if com_preview:
            configurar_render()
            obj.hide_render = False
            renderizar(PREVIEW / f"{caminho.stem}.png")
            linha["preview"] = f"debug_screenshots/glb_preview/{caminho.stem}.png"
        exportar(obj, destino / f"{caminho.stem}.glb")
    linha["status"] = "ok"
    linha["segundos"] = round(time.time() - inicio, 1)
    return linha


def gerar_grid(pasta: Path, destino: Path, colunas: int = 6) -> Path | None:
    """Mosaico 6x6 dos previews com o nome do arquivo legendado embaixo."""
    imagens = sorted(pasta.glob("*.png"))
    imagens = [p for p in imagens if not p.name.startswith("_GRID")]
    if not imagens:
        return None
    lado = 256
    faixa = 26
    linhas = (len(imagens) + colunas - 1) // colunas
    mosaico = Image.new("RGB", (colunas * lado, linhas * (lado + faixa)), (28, 29, 33))
    from PIL import ImageDraw

    desenho = ImageDraw.Draw(mosaico)
    try:
        fonte = ImageFont.load_default(size=15)  # type: ignore[name-defined]
    except Exception:  # noqa: BLE001 - fonte padrao antiga nao aceita size
        fonte = None
    for indice, caminho in enumerate(imagens):
        with Image.open(caminho) as original:
            miniatura = original.convert("RGB").resize((lado, lado), Image.LANCZOS)
        coluna = indice % colunas
        linha = indice // colunas
        x = coluna * lado
        y = linha * (lado + faixa)
        mosaico.paste(miniatura, (x, y))
        desenho.text(
            (x + 8, y + lado + 5),
            caminho.stem,
            fill=(226, 228, 234),
            font=fonte,
        )
    destino.parent.mkdir(parents=True, exist_ok=True)
    mosaico.save(destino)
    return destino


def main() -> int:
    argumentos = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    com_preview = "--preview" in argumentos
    com_grid = "--grid" in argumentos
    listar = "--listar-ilhas" in argumentos
    tirar: list[int] = []
    if "--tirar-ilhas" in argumentos:
        posicao = argumentos.index("--tirar-ilhas")
        bruto = argumentos[posicao + 1] if posicao + 1 < len(argumentos) else ""
        tirar = [int(p) for p in bruto.replace(" ", ",").split(",") if p.isdigit()]
    # Posicionais: tudo que nao e flag nem o valor consumido por --tirar-ilhas.
    posicionais: list[str] = []
    indice = 0
    while indice < len(argumentos):
        atual = argumentos[indice]
        if atual == "--tirar-ilhas":
            indice += 2
            continue
        if not atual.startswith("--"):
            posicionais.append(atual)
        indice += 1
    if len(posicionais) < 2:
        print(__doc__)
        return 2
    origem = Path(posicionais[0]).resolve()
    destino = Path(posicionais[1]).resolve()
    arquivos = sorted(origem.glob("*.glb"))
    if not arquivos:
        print(f"[glb] nenhum .glb em {origem}")
        return 1

    print(f"[glb] {len(arquivos)} arquivo(s) | {origem} -> {destino}")
    if tirar:
        print(f"[glb] removendo ilhas manuais: {tirar}")
    linhas: list[dict[str, object]] = []
    for caminho in arquivos:
        try:
            linha = processar(caminho, destino, com_preview, listar, tuple(tirar))
        except Exception as erro:  # noqa: BLE001 - o relatorio registra a falha
            linha = {"arquivo": caminho.name, "status": f"erro: {erro}"}
        linhas.append(linha)
        print(
            f"[glb] {linha['arquivo']:38} {linha['status']}"
            f"  {linha.get('categoria', '')} tris={linha.get('tris_antes', '')}"
            f"->{linha.get('tris_depois', '')} tex={linha.get('tem_textura', '')}"
        )

    colunas = COLUNAS
    relatorio = destino / "relatorio_glb.csv"
    destino.mkdir(parents=True, exist_ok=True)
    with relatorio.open("w", newline="", encoding="utf-8") as arquivo_csv:
        escritor = csv.DictWriter(arquivo_csv, fieldnames=colunas, restval="")
        escritor.writeheader()
        for linha in linhas:
            escritor.writerow(linha)
    print(f"[glb] relatorio: {relatorio}")

    if com_grid and com_preview:
        grade = gerar_grid(PREVIEW, PREVIEW / "_GRID_36_MODELOS.png")
        if grade:
            print(f"[glb] grade: {grade}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
