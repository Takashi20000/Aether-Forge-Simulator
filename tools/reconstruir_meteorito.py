"""Reconstroi o 3d_26_Meteorito.glb do zero: malha fechada + textura projetada.

O bruto do Hunyuan3D-2 veio com lascas soltas e furos (sem conserto possivel por
limpeza de ilhas). Este script gera um meteorito low-poly novo:

 1. Icosphere subdividida (1.280 tris) com deslocamento rochoso em placas
    (ruido fractal + celulas de Voronoi) e achatamento sutil.
 2. Sete cristas angulares (cones fechados) na face direita/traseira, seguindo
    a silhueta de chama da referencia.
 3. UV Smart Project e projecao das cores de assets/refs-3d-nobg/3d_26_Meteorito.png
    com AO suave e realce quente nas fendas, assada em 1024x1024.
 4. Exporta assets/raw_glb/3d_26_Meteorito.glb com a textura embutida (PNG).

O polimento final (Sharpness 1.18 / Contrast 1.06 / Color 1.08), o material
PBR do Roblox (Metallic 0, Roughness 0.82, Specular IOR 0.15) e a escala 2.00
com min_z = 0.000 ficam por conta do tools/processar_glb.py, que roda depois
deste script e aplica o polimento uma unica vez.

Uso:
    blender --background --python tools/reconstruir_meteorito.py
    blender --background --python tools/reconstruir_meteorito.py -- --saida caminho.glb
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
import texturizar_glb_blender as tg  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
REFERENCIA = RAIZ / "assets" / "refs-3d-nobg" / "3d_26_Meteorito.png"
SAIDA = RAIZ / "assets" / "raw_glb" / "3d_26_Meteorito.glb"

# No Blender 5.3 a icosphere sub=4 tem 642 vertices / 1.280 triangulos
# (a contagem antiga de sub=3 virou sub=4 nesta versao).
SUBDIVISOES = 4
AMPLITUDE_RUGO = 0.15  # tamanho das saliencias rochosas
AMPLITUDE_PLACA = 0.075  # degrau entre placas (celulas de Voronoi)
ESCALA_CORPO = (1.04, 0.98, 0.94)
DISTANCIA_SOLDAGEM = 0.0005

# Cristas de chama: (direcao, comprimento, raio da base). A direcao e o lado
# para onde o cone aponta a partir do corpo; a referencia tem a chama a direita
# e para cima, entao quase todas empurram +X/+Z.
CRISTAS = (
    ((0.62, 0.30, 0.55), 0.92, 0.20),
    ((0.82, -0.08, 0.34), 0.80, 0.18),
    ((0.48, 0.58, 0.46), 0.68, 0.16),
    ((0.90, 0.22, -0.04), 0.62, 0.15),
    ((0.22, 0.24, 0.90), 0.55, 0.13),
    ((0.70, 0.44, 0.02), 0.58, 0.14),
    ((0.36, 0.10, 0.72), 0.50, 0.12),
)
LADO_CRISTA = 6  # arestas da base: 6 faces laterais + 4 do leque da base

# Realce quente nas fendas: onde o AO fecha, entra um laranja de lava.
FORCA_FENDA = 0.30
COR_FENDA = (1.0, 0.36, 0.08)

# A referencia do meteorito tem o fantasma listrado do gerador (faixas claras
# e dessaturadas) sobre fundo opaco. Sem limpar, a projecao pinta placas
# brancas no modelo; esses pixels sao substituidos pela cor da rocha/chama.
# Referencia do meteorito: o asset e rocha escura ou chama quente (r >= g >= b
# com matiz forte). Todo o resto — fantasma cinza, listras rosa/verde/ciano do
# gerador — e lixo que precisa perder a cor antes da projecao.
LUMINANCIA_ESCURA = 0.50
SATURACAO_CHAMA = 0.45
PASSOS_LIMPEZA = 90
# A referencia tem um halo claro colado no recorte: o miolo da silhueta e o que
# tem cor de verdade, entao a borda tambem entra na limpeza.
RAIO_NUCLEO = 12
FATOR_PREENCHIMENTO = 8


def limpar_cena() -> None:
    """Comeca de uma cena vazia para o script ser idempotente."""
    bpy.ops.wm.read_factory_settings(use_empty=True)


def criar_corpo() -> bpy.types.Object:
    """Icosphere com deslocamento rochoso: ruido fractal + degraus de placa."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=SUBDIVISOES, radius=1.0)
    corpo = bpy.context.active_object
    corpo.name = "MeteoritoCorpo"
    malha = corpo.data

    # Primeiro mede o ruido em todos os vertices para normalizar a faixa: assim
    # a amplitude nao depende da versao do gerador de ruido do Blender.
    bruto = []
    for vertice in malha.vertices:
        ponto = vertice.co.copy()
        bruto.append(
            noise.turbulence(ponto * 1.7, 2, True) + 0.55 * noise.cell(ponto * 2.6)
        )
    menor = min(bruto)
    faixa = max(bruto) - menor or 1.0

    for vertice, valor in zip(malha.vertices, bruto):
        direcao = vertice.co.normalized()
        # Placa = celula inteira deslocada junto: as bordas viram quinas.
        placa = noise.cell(vertice.co * 3.1)
        raio = (
            1.0
            + AMPLITUDE_RUGO * (2.0 * (valor - menor) / faixa - 1.0)
            + AMPLITUDE_PLACA * (placa - 0.5)
        )
        novo = direcao * raio
        novo.x *= ESCALA_CORPO[0]
        novo.y *= ESCALA_CORPO[1]
        novo.z *= ESCALA_CORPO[2]
        vertice.co = novo

    malha.update()
    return corpo


def criar_crista(
    direcao: tuple[float, float, float], comprimento: float, raio: float
) -> bpy.types.Object:
    """Cone fechado com a base dentro do corpo: quina de chama sem costura."""
    eixo = Vector(direcao).normalized()
    # A base afunda 0,35 do raio do corpo para o cone nascer por dentro dele.
    base = eixo * 0.78
    centro = base + eixo * (comprimento * 0.45)
    rotacao = eixo.to_track_quat("Z", "Y").to_euler()
    bpy.ops.mesh.primitive_cone_add(
        vertices=LADO_CRISTA,
        radius1=raio,
        radius2=0.0,
        depth=comprimento,
        end_fill_type="TRIFAN",
        location=centro,
        rotation=rotacao,
    )
    crista = bpy.context.active_object
    crista.name = "Crista"
    # Leve inclinacao para a chama nao ficar com aspecto de espinho regular.
    crista.rotation_euler.rotate_axis("X", math.radians(-8))
    return crista


def unir(objetos: list[bpy.types.Object]) -> bpy.types.Object:
    """Une corpo e cristas num objeto unico, soldando e refazendo as normais."""
    bpy.ops.object.select_all(action="DESELECT")
    for objeto in objetos:
        objeto.select_set(True)
    bpy.context.view_layer.objects.active = objetos[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(objetos) > 1:
        bpy.ops.object.join()
    unido = bpy.context.view_layer.objects.active
    unido.name = "Meteorito"

    malha = unido.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=DISTANCIA_SOLDAGEM)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Faces degeneradas do cone (base fechada) atrapalham o importador.
    bmesh.ops.dissolve_degenerate(bm, dist=1e-6, edges=bm.edges)
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    return unido


def montar_material(
    objeto: bpy.types.Object,
    referencia: bpy.types.Image,
    orientacao: dict[str, object],
    alvo: bpy.types.Image,
    distancia_ao: float,
) -> bpy.types.Material:
    """Projecao da referencia + gradiente + AO + realce quente nas fendas.

    Mesmo material do texturizar_glb_blender.py, com um Mix a mais: onde o AO
    esta escuro (fenda entre placas) entra um laranja de lava.
    """
    material = bpy.data.materials.new(f"Projecao_{objeto.name}")
    material.use_nodes = True
    arvore = material.node_tree
    arvore.nodes.clear()

    coordenadas = arvore.nodes.new("ShaderNodeTexCoord")
    separar = arvore.nodes.new("ShaderNodeSeparateXYZ")
    arvore.links.new(coordenadas.outputs["Generated"], separar.inputs["Vector"])

    eixo_u = "X" if orientacao["eixo"] == 0 else "Y"
    u0, u1 = orientacao["faixa_u"]  # type: ignore[misc]
    v0, v1 = orientacao["faixa_v"]  # type: ignore[misc]
    if orientacao["sinal_u"] < 0:
        u0, u1 = u1, u0
    if orientacao["sinal_v"] < 0:
        v0, v1 = v1, v0

    mapa_u = arvore.nodes.new("ShaderNodeMapRange")
    mapa_u.inputs["To Min"].default_value = u0
    mapa_u.inputs["To Max"].default_value = u1
    arvore.links.new(separar.outputs[eixo_u], mapa_u.inputs["Value"])

    mapa_v = arvore.nodes.new("ShaderNodeMapRange")
    mapa_v.inputs["To Min"].default_value = v0
    mapa_v.inputs["To Max"].default_value = v1
    arvore.links.new(separar.outputs["Z"], mapa_v.inputs["Value"])

    juntar = arvore.nodes.new("ShaderNodeCombineXYZ")
    arvore.links.new(mapa_u.outputs["Result"], juntar.inputs["X"])
    arvore.links.new(mapa_v.outputs["Result"], juntar.inputs["Y"])

    textura_ref = arvore.nodes.new("ShaderNodeTexImage")
    textura_ref.image = referencia
    textura_ref.extension = "EXTEND"
    arvore.links.new(juntar.outputs["Vector"], textura_ref.inputs["Vector"])

    gradiente = arvore.nodes.new("ShaderNodeMapRange")
    gradiente.inputs["To Min"].default_value = tg.GANHO_BASE
    gradiente.inputs["To Max"].default_value = tg.GANHO_TOPO
    arvore.links.new(separar.outputs["Z"], gradiente.inputs["Value"])

    escala_gradiente = arvore.nodes.new("ShaderNodeVectorMath")
    escala_gradiente.operation = "SCALE"
    arvore.links.new(textura_ref.outputs["Color"], escala_gradiente.inputs[0])
    arvore.links.new(gradiente.outputs["Result"], escala_gradiente.inputs["Scale"])

    ao = arvore.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = tg.AMOSTRAS_AO
    ao.inputs["Distance"].default_value = distancia_ao
    ao.only_local = True

    ao_forca = arvore.nodes.new("ShaderNodeVectorMath")
    ao_forca.operation = "MULTIPLY"
    arvore.links.new(ao.outputs["Color"], ao_forca.inputs[0])
    ao_forca.inputs[1].default_value = (tg.FORCA_AO, tg.FORCA_AO, tg.FORCA_AO)

    ao_piso = arvore.nodes.new("ShaderNodeVectorMath")
    ao_piso.operation = "ADD"
    arvore.links.new(ao_forca.outputs[0], ao_piso.inputs[0])
    piso = 1.0 - tg.FORCA_AO
    ao_piso.inputs[1].default_value = (piso, piso, piso)

    combinar = arvore.nodes.new("ShaderNodeVectorMath")
    combinar.operation = "MULTIPLY"
    arvore.links.new(escala_gradiente.outputs[0], combinar.inputs[0])
    arvore.links.new(ao_piso.outputs[0], combinar.inputs[1])

    # Fenda = 1 - AO. Multiplica pela forca e usa como fator do Mix.
    um = arvore.nodes.new("ShaderNodeVectorMath")
    um.operation = "SUBTRACT"
    um.inputs[0].default_value = (1.0, 1.0, 1.0)
    arvore.links.new(ao.outputs["Color"], um.inputs[1])

    forca_fenda = arvore.nodes.new("ShaderNodeVectorMath")
    forca_fenda.operation = "SCALE"
    arvore.links.new(um.outputs[0], forca_fenda.inputs[0])
    forca_fenda.inputs["Scale"].default_value = FORCA_FENDA

    canal = arvore.nodes.new("ShaderNodeSeparateXYZ")
    arvore.links.new(forca_fenda.outputs[0], canal.inputs["Vector"])

    mistura = arvore.nodes.new("ShaderNodeMix")
    mistura.data_type = "RGBA"
    mistura.blend_type = "MIX"
    mistura.inputs["B"].default_value = (*COR_FENDA, 1.0)
    arvore.links.new(canal.outputs["X"], mistura.inputs["Factor"])
    arvore.links.new(combinar.outputs[0], mistura.inputs["A"])

    emissao = arvore.nodes.new("ShaderNodeEmission")
    arvore.links.new(mistura.outputs["Result"], emissao.inputs["Color"])
    saida = arvore.nodes.new("ShaderNodeOutputMaterial")
    arvore.links.new(emissao.outputs["Emission"], saida.inputs["Surface"])

    alvo_no = arvore.nodes.new("ShaderNodeTexImage")
    alvo_no.image = alvo
    alvo_no.select = True
    arvore.nodes.active = alvo_no

    objeto.data.materials.clear()
    objeto.data.materials.append(material)
    return material


def _soma_caixa(mascara: np.ndarray, raio: int) -> np.ndarray:
    """Soma de janela (2r+1)^2 por tabela integral, sem laco por pixel."""
    altura, largura = mascara.shape
    integral = np.pad(
        np.cumsum(np.cumsum(mascara, axis=0), axis=1),
        ((1, 0), (1, 0)),
        mode="constant",
    )
    ys = np.arange(altura)
    xs = np.arange(largura)
    y0 = np.clip(ys - raio, 0, altura)
    y1 = np.clip(ys + raio + 1, 0, altura)
    x0 = np.clip(xs - raio, 0, largura)
    x1 = np.clip(xs + raio + 1, 0, largura)
    return (
        integral[np.ix_(y1, x1)]
        - integral[np.ix_(y0, x1)]
        - integral[np.ix_(y1, x0)]
        + integral[np.ix_(y0, x0)]
    )


def _reduzir(imagem: np.ndarray, fator: int) -> np.ndarray:
    """Media de blocos fator x fator (a imagem e quadrada e divisivel)."""
    altura, largura = imagem.shape[:2]
    reduzida = imagem.reshape(altura // fator, fator, largura // fator, fator, -1).mean(
        axis=(1, 3)
    )
    # Entrada 2D volta 2D: o eixo de canais sintetico so atrapalha na conta.
    return reduzida[..., 0] if imagem.ndim == 2 else reduzida


def _ampliar(imagem: np.ndarray, fator: int) -> np.ndarray:
    """Repete os pixels fator x fator e suaviza as emendas com uma media 3x3."""
    ampliada = np.repeat(np.repeat(imagem, fator, axis=0), fator, axis=1)
    for _ in range(3):
        soma = np.zeros_like(ampliada)
        conta = np.zeros(ampliada.shape[:2], dtype=np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                soma += np.roll(np.roll(ampliada, dy, axis=0), dx, axis=1)
                conta += 1.0
        ampliada = soma / conta[..., None]
    return ampliada


def referencia_limpa(imagem: bpy.types.Image) -> bpy.types.Image:
    """Troca as faixas claras/dessaturadas do gerador pela cor do objeto.

    A imagem da referencia ja vem com a orla vazada, mas as faixas do fantasma
    e o halo do recorte sao opacos. A rocha e escura e a chama e saturada, entao
    o criterio de cor separa os dois mundos sem tocar no asset. O preenchimento
    roda reduzido 8x (mais rapido para atravessar o fundo inteiro) e volta
    ampliado, com cara de cor chapada em vez de listra.
    """
    largura, altura = imagem.size
    bruto = np.empty(largura * altura * 4, dtype=np.float32)
    imagem.pixels.foreach_get(bruto)
    rgba = bruto.reshape(altura, largura, 4)
    rgb = np.ascontiguousarray(rgba[:, :, :3])

    maior = rgb.max(axis=2)
    menor = rgb.min(axis=2)
    saturacao = np.where(maior > 1e-6, (maior - menor) / np.maximum(maior, 1e-6), 0.0)
    luminancia = 0.2126 * rgb[:, :, 0] + 0.7152 * rgb[:, :, 1] + 0.0722 * rgb[:, :, 2]
    lixo = ~(
        (luminancia < LUMINANCIA_ESCURA)
        | (
            (rgb[:, :, 0] >= rgb[:, :, 1])
            & (rgb[:, :, 1] >= rgb[:, :, 2])
            & (saturacao > SATURACAO_CHAMA)
        )
    )

    opaco = (rgba[:, :, 3] > 0.05).astype(np.float32)
    janela = (2 * RAIO_NUCLEO + 1) ** 2
    nucleo = _soma_caixa(opaco, RAIO_NUCLEO) >= janela * 0.99
    halo = (opaco > 0.5) & ~nucleo
    limpar = lixo | halo
    print(
        f"[meteorito] pixels de lixo na referencia: {int(lixo.sum())} "
        f"| halo: {int(halo.sum())}"
    )

    # Media so dos pixels validos: um bloco 8x8 com 1 pixel de objeto e 63 de
    # orla invisivel (branca) nao pode virar "branco conhecido".
    peso = _reduzir((~limpar).astype(np.float32), FATOR_PREENCHIMENTO)
    cor_soma = _reduzir(
        rgb * (~limpar).astype(np.float32)[..., None], FATOR_PREENCHIMENTO
    )
    pequeno = np.where(
        peso[..., None] > 1e-6, cor_soma / np.maximum(peso, 1e-6)[..., None], 0.0
    )
    conhecido = np.where(peso > 0.999, 255.0, 0.0).astype(np.float32)
    preenchido = tg.preencher_transparente(pequeno, conhecido, passos=PASSOS_LIMPEZA)
    grande = _ampliar(preenchido, FATOR_PREENCHIMENTO)
    limpo = np.where(limpar[..., None], grande, rgb)

    nova = bpy.data.images.new(f"RefLimpa_{imagem.name}", largura, altura, alpha=False)
    nova.colorspace_settings.name = "sRGB"
    junto = np.dstack([limpo, np.ones((altura, largura), dtype=np.float32)])
    nova.pixels.foreach_set(np.ascontiguousarray(junto, dtype=np.float32).ravel())
    nova.update()
    return nova


def texturizar(objeto: bpy.types.Object, referencia: Path) -> dict[str, object]:
    """Projeta a referencia, assa em 1024x1024 e deixa o material final."""
    alfa, imagem_ref = tg.carregar_referencia(referencia)
    imagem_ref = referencia_limpa(imagem_ref)
    caixa = tg.caixa_da_silhueta(alfa)
    orientacao = tg.escolher_orientacao(objeto, alfa, caixa)
    tg.uv_automatica(objeto)

    alvo = bpy.data.images.new("BakeMeteorito", tg.LADO_BAKE, tg.LADO_BAKE, alpha=False)
    alvo.colorspace_settings.name = "sRGB"
    distancia = max(objeto.dimensions) * 0.08
    montar_material(objeto, imagem_ref, orientacao, alvo, distancia)
    tg.assar(objeto, alvo)
    tg.material_final(objeto, alvo)
    return orientacao


def argumentos() -> Path:
    """Destino do .glb (padrao: assets/raw_glb/3d_26_Meteorito.glb)."""
    partes = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if "--saida" in partes:
        return Path(partes[partes.index("--saida") + 1]).resolve()
    return SAIDA


def main() -> int:
    destino = argumentos()
    if not REFERENCIA.exists():
        print(f"[meteorito] referencia ausente: {REFERENCIA}")
        return 1

    limpar_cena()
    corpo = criar_corpo()
    cristas = [criar_crista(*dados) for dados in CRISTAS]
    objeto = unir([corpo, *cristas])

    malha = objeto.data
    malha.calc_loop_triangles()
    print(
        f"[meteorito] malha: {len(malha.vertices)} vertices, "
        f"{len(malha.loop_triangles)} triangulos, "
        f"dims={objeto.dimensions.x:.2f}x{objeto.dimensions.y:.2f}x{objeto.dimensions.z:.2f}"
    )
    buracos = sum(1 for aresta in malha.edges if aresta.is_loose)
    print(f"[meteorito] arestas soltas={buracos}")

    orientacao = texturizar(objeto, REFERENCIA)
    print(
        f"[meteorito] projecao eixo={orientacao['nome']} "
        f"sinal_u={orientacao['sinal_u']:+.0f} sinal_v={orientacao['sinal_v']:+.0f} "
        f"nota={orientacao['nota']:.3f} cobertura={orientacao['cobertura']:.3f}"
    )

    destino.parent.mkdir(parents=True, exist_ok=True)
    tg.exportar(objeto, destino)
    print(f"[meteorito] pronto: {destino}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
