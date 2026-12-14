"""Aplica textura estilizada em .glb sem textura usando as refs 2D do projeto.

Uso (dentro do Blender):
    blender --background --python tools/texturizar_glb_blender.py -- [opcoes]

Opcoes:
    --pasta assets/raw_glb        onde estao os .glb (padrao)
    --refs assets/refs-3d-nobg    onde estao as imagens de referencia (padrao)
    --forcar                      texturiza mesmo quem ja tem textura
    --so 3d_02_ForjaArcana,3d_04  so esses arquivos (nome sem .glb)

O que o script faz por arquivo:
 1. Detecta se o .glb ja tem textura valida e pula (a menos que --forcar).
 2. Casa o nome do .glb com a imagem de assets/refs-3d-nobg/.
 3. Escolhe a orientacao frontal que melhor encaixa o modelo na silhueta
    da referencia (testa os eixos X/Y e os espelhamentos).
 4. Cria UV com Smart UV Project.
 5. Assa uma textura 512x512 com as cores projetadas da referencia, um leve
    gradiente vertical e Ambient Occlusion para marcar as facetas low-poly.
 6. Monta o material final, salva o .glb de volta e guarda o original em
    assets/raw_glb/_originais/.
"""

from __future__ import annotations

import csv
import math
import shutil
import sys
import time
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

RAIZ = Path(__file__).resolve().parent.parent
PASTA_PADRAO = RAIZ / "assets" / "raw_glb"
REFS_PADRAO = RAIZ / "assets" / "refs-3d-nobg"
BACKUP = "originais"

LADO_TEXTURA = 512
# Bake em resolucao maior e reduz depois: o mesh tem milhares de ilhas de UV
# e assar direto em 512 deixava cada ilha com poucos pixels e a margem vazando.
LADO_BAKE = 1024
MARGEM_BAKE = 4
# Angulo do Smart UV Project: 66 graus marca as quinas duras da peca.
ANGULO_UV = math.radians(66)
MARGEM_ILHA = 0.005
# Faixas de altura usadas para casar o perfil de largura com a referencia.
BANDAS_PERFIL = 24
# Alfa acima disto conta como "objeto" na silhueta da referencia.
ALFA_MINIMO = 0.05
# Passos de alargamento da cor do objeto sobre a area transparente da ref.
PASSOS_PREENCHIMENTO = 64
# Leve gradiente vertical: topo mais claro, base mais escura.
GANHO_TOPO = 1.10
GANHO_BASE = 0.82
# Quanto da oclusao entra na cor (0 = nenhuma, 1 = sombra total).
FORCA_AO = 0.60
AMOSTRAS_AO = 16


# ---------------------------------------------------------------- argumentos


def argumentos() -> tuple[Path, Path, bool, list[str]]:
    """Le os parametros depois do -- ; devolve pasta, refs, forcar e filtro."""
    lista = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []

    def valor(flag: str, padrao: Path) -> Path:
        if flag in lista:
            posicao = lista.index(flag)
            if posicao + 1 < len(lista):
                return Path(lista[posicao + 1]).resolve()
        return padrao

    pasta = valor("--pasta", PASTA_PADRAO)
    refs = valor("--refs", REFS_PADRAO)
    forcar = "--forcar" in lista
    so: list[str] = []
    if "--so" in lista:
        posicao = lista.index("--so")
        if posicao + 1 < len(lista):
            bruto = lista[posicao + 1].replace(" ", ",")
            so = [nome for nome in bruto.split(",") if nome]
    return pasta, refs, forcar, so


# ------------------------------------------------------------ cena e import


def limpar_cena() -> None:
    """Cada arquivo comeca numa cena vazia."""
    bpy.ops.wm.read_factory_settings(use_empty=True)


def importar(caminho: Path) -> bpy.types.Object:
    """Importa o .glb, descarta extras e devolve a malha principal."""
    bpy.ops.import_scene.gltf(filepath=str(caminho))
    for objeto in [o for o in bpy.data.objects if o.type != "MESH"]:
        bpy.data.objects.remove(objeto, do_unlink=True)
    malhas = [o for o in bpy.data.objects if o.type == "MESH"]
    if not malhas:
        raise RuntimeError("nenhuma malha no arquivo")
    if len(malhas) == 1:
        return malhas[0]
    # Junta tudo antes de texturizar: a textura e uma so para a peca inteira.
    bpy.ops.object.select_all(action="DESELECT")
    for objeto in malhas:
        objeto.select_set(True)
    bpy.context.view_layer.objects.active = malhas[0]
    bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def tem_textura(objeto: bpy.types.Object) -> bool:
    """Verdadeiro quando algum material ja usa uma imagem de textura."""
    for slot in objeto.material_slots:
        material = slot.material
        if material is None or not material.use_nodes:
            continue
        for no in material.node_tree.nodes:
            if no.type == "TEX_IMAGE" and no.image is not None:
                return True
    return False


# --------------------------------------------------------------- referencia


def achar_referencia(refs: Path, nome: str) -> Path | None:
    """Casa o nome do .glb com um PNG de referencia (exato, depois parecido)."""
    exato = refs / f"{nome}.png"
    if exato.exists():
        return exato

    # Fallback: compara sem caixa, sem acentos de nome e sem o prefixo 3d_NN_.
    def chave(texto: str) -> str:
        minusculo = texto.lower()
        partes = minusculo.split("_", 2)
        return partes[2] if len(partes) == 3 else minusculo

    alvo = chave(nome)
    for candidato in sorted(refs.glob("*.png")):
        if chave(candidato.stem) == alvo:
            return candidato
    return None


def _deslocar(arr: np.ndarray, dy: int, dx: int) -> np.ndarray:
    """Copia `arr` deslocada, preenchendo o que sai da borda com zero."""
    saida = np.zeros_like(arr)
    origem_y = slice(max(dy, 0), arr.shape[0] + min(dy, 0))
    destino_y = slice(max(-dy, 0), arr.shape[0] + min(-dy, 0))
    origem_x = slice(max(dx, 0), arr.shape[1] + min(dx, 0))
    destino_x = slice(max(-dx, 0), arr.shape[1] + min(-dx, 0))
    saida[destino_y, destino_x] = arr[origem_y, origem_x]
    return saida


def preencher_transparente(
    rgb: np.ndarray, alfa: np.ndarray, passos: int = PASSOS_PREENCHIMENTO
) -> np.ndarray:
    """Alarga a cor do objeto para dentro da area transparente da referencia.

    Sem isso a projecao amostra o cinza do estudio na orla e aparecem costuras
    claras entre as ilhas do bake.
    """
    conhecido = alfa > 0.02
    if not conhecido.any() or conhecido.all():
        return rgb
    cor = rgb.copy()
    for _ in range(passos):
        faltando = ~conhecido
        if not faltando.any():
            break
        soma = np.zeros_like(cor)
        conta = np.zeros(conhecido.shape, dtype=np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            peso = _deslocar(conhecido.astype(np.float32), dy, dx)
            soma += _deslocar(cor, dy, dx) * peso[..., None]
            conta += peso
        novo = faltando & (conta > 0)
        if not novo.any():
            break
        cor[novo] = soma[novo] / conta[novo][..., None]
        conhecido |= novo
    return cor


def carregar_referencia(caminho: Path) -> tuple[np.ndarray, bpy.types.Image]:
    """Silhueta (linha 0 = base) e a imagem da ref ja com a cor vazada na orla."""
    original = bpy.data.images.load(str(caminho), check_existing=False)
    largura, altura = original.size
    bruto = np.empty(largura * altura * 4, dtype=np.float32)
    original.pixels.foreach_get(bruto)
    # Blender entrega o buffer de baixo para cima: linha 0 ja e o "v = 0".
    rgba = bruto.reshape(altura, largura, 4)
    alfa = rgba[:, :, 3].copy()
    cores = preencher_transparente(rgba[:, :, :3], alfa)

    # Imagem opaca e sem orla cinza: a projecao usa esta, nao a original.
    limpa = bpy.data.images.new(
        f"RefLimpa_{caminho.stem}", largura, altura, alpha=False
    )
    limpa.colorspace_settings.name = "sRGB"
    junto = np.dstack([cores, np.ones((altura, largura), dtype=np.float32)])
    limpa.pixels.foreach_set(np.ascontiguousarray(junto, dtype=np.float32).ravel())
    limpa.update()
    bpy.data.images.remove(original)
    return alfa, limpa


def caixa_da_silhueta(alfa: np.ndarray) -> tuple[float, float, float, float]:
    """Retangulo (x0, x1, y0, y1) normalizado da parte opaca da referencia."""
    altura, largura = alfa.shape
    opaco = alfa > ALFA_MINIMO
    linhas = np.flatnonzero(opaco.any(axis=1))
    colunas = np.flatnonzero(opaco.any(axis=0))
    if linhas.size == 0 or colunas.size == 0:
        return 0.0, 1.0, 0.0, 1.0
    return (
        colunas[0] / largura,
        (colunas[-1] + 1) / largura,
        linhas[0] / altura,
        (linhas[-1] + 1) / altura,
    )


# --------------------------------------------------------------- orientacao


def projetar(
    coords: np.ndarray, eixo: int, sinal_u: int, sinal_v: int
) -> tuple[np.ndarray, np.ndarray, float]:
    """Projeta os vertices no plano frontal e devolve u, v normalizados e o aspecto."""
    horizontal = coords[:, eixo]
    vertical = coords[:, 2]
    extensao_u = float(horizontal.max() - horizontal.min())
    extensao_v = float(vertical.max() - vertical.min())
    if extensao_u < 1e-9 or extensao_v < 1e-9:
        return np.zeros(len(coords)), np.zeros(len(coords)), 0.0
    u = (horizontal - horizontal.min()) / extensao_u
    v = (vertical - vertical.min()) / extensao_v
    if sinal_u < 0:
        u = 1.0 - u
    if sinal_v < 0:
        v = 1.0 - v
    return u, v, extensao_u / extensao_v


def faixas_de_encaixe(
    caixa: tuple[float, float, float, float],
    aspecto_modelo: float,
    pixels: tuple[int, int],
) -> tuple[float, float, float, float]:
    """Encaixa a projecao no retangulo da silhueta sem deformar o modelo."""
    x0, x1, y0, y1 = caixa
    largura_px = (x1 - x0) * pixels[0]
    altura_px = (y1 - y0) * pixels[1]
    if aspecto_modelo <= 0 or largura_px <= 0 or altura_px <= 0:
        return x0, x1, y0, y1
    # Escala unica em pixels por unidade do modelo: sobra barra, nunca estica.
    escala = min(largura_px / aspecto_modelo, altura_px)
    ocupada_u = (escala * aspecto_modelo) / pixels[0]
    ocupada_v = escala / pixels[1]
    centro_u = (x0 + x1) * 0.5
    centro_v = (y0 + y1) * 0.5
    return (
        centro_u - ocupada_u * 0.5,
        centro_u + ocupada_u * 0.5,
        centro_v - ocupada_v * 0.5,
        centro_v + ocupada_v * 0.5,
    )


def amostrar_alfa(alfa: np.ndarray, u: np.ndarray, v: np.ndarray) -> np.ndarray:
    """Alfa da referencia nas coordenadas normalizadas (v=0 na base)."""
    altura, largura = alfa.shape
    x = np.clip((u * largura).astype(np.int32), 0, largura - 1)
    y = np.clip((v * altura).astype(np.int32), 0, altura - 1)
    return alfa[y, x]


def perfil_da_referencia(
    alfa: np.ndarray, faixas: tuple[float, float, float, float]
) -> np.ndarray:
    """Largura ocupada da silhueta, faixa a faixa, de baixo para cima."""
    u0, u1, v0, v1 = faixas
    altura, largura = alfa.shape
    x0, x1 = int(u0 * largura), int(np.ceil(u1 * largura))
    y0, y1 = int(v0 * altura), int(np.ceil(v1 * altura))
    recorte = alfa[y0:y1, x0:x1] > ALFA_MINIMO
    if recorte.size == 0:
        return np.zeros(BANDAS_PERFIL)
    # Cada faixa vale a fracao de pixels opacos na largura da caixa.
    faixas_linhas = np.array_split(recorte, BANDAS_PERFIL, axis=0)
    return np.array([f.mean() if f.size else 0.0 for f in faixas_linhas])


def perfil_do_modelo(u: np.ndarray, v: np.ndarray) -> np.ndarray:
    """Largura ocupada pela projecao do modelo, faixa a faixa."""
    perfil = np.zeros(BANDAS_PERFIL)
    for indice in range(BANDAS_PERFIL):
        inicio = indice / BANDAS_PERFIL
        fim = (indice + 1) / BANDAS_PERFIL
        mascara = (v >= inicio) & (v < fim if indice < BANDAS_PERFIL - 1 else v <= fim)
        if not mascara.any():
            continue
        perfil[indice] = float(u[mascara].max() - u[mascara].min())
    return perfil


def correlacao(a: np.ndarray, b: np.ndarray) -> float:
    """Correlacao de Pearson; perfil constante dos dois lados vale 0."""
    if a.size != b.size or a.std() < 1e-9 or b.std() < 1e-9:
        return 0.0
    return float(np.corrcoef(a, b)[0, 1])


def escolher_orientacao(
    objeto: bpy.types.Object,
    alfa: np.ndarray,
    caixa: tuple[float, float, float, float],
) -> dict[str, object]:
    """Testa eixos e espelhamentos e fica com o que melhor casa a silhueta.

    A fracao de vertices sobre a parte opaca sozinha sempre favorece o lado
    estreito do modelo (cabe em qualquer silhueta larga). Por isso o voto
    principal e a correlacao do perfil de largura por faixa de altura, mais
    uma penalidade quando o aspecto da projecao destoa do da referencia.
    """
    coords = np.array([v.co[:] for v in objeto.data.vertices], dtype=np.float64)
    pixels = (alfa.shape[1], alfa.shape[0])
    x0, x1, y0, y1 = caixa
    aspecto_ref = (x1 - x0) / max(y1 - y0, 1e-6)
    melhor: dict[str, object] = {}
    melhor_nota = -9.0
    for eixo, nome in ((0, "X"), (1, "Y")):
        for sinal_u in (1, -1):
            for sinal_v in (1, -1):
                u, v, aspecto = projetar(coords, eixo, sinal_u, sinal_v)
                if aspecto <= 0:
                    continue
                faixas = faixas_de_encaixe(caixa, aspecto, pixels)
                u0, u1, v0, v1 = faixas
                dentro = amostrar_alfa(alfa, u0 + u * (u1 - u0), v0 + v * (v1 - v0))
                cobertura = float((dentro > ALFA_MINIMO).mean())
                casamento = correlacao(
                    perfil_do_modelo(u, v), perfil_da_referencia(alfa, faixas)
                )
                desvio = abs(math.log(max(aspecto, 1e-6) / max(aspecto_ref, 1e-6)))
                # Perfil manda; cobertura desempata; aspecto fora da medida pune.
                nota = 0.7 * casamento + 0.3 * cobertura - 0.5 * desvio
                if nota > melhor_nota:
                    melhor_nota = nota
                    melhor = {
                        "eixo": eixo,
                        "nome": nome,
                        "sinal_u": sinal_u,
                        "sinal_v": sinal_v,
                        "faixa_u": (u0, u1),
                        "faixa_v": (v0, v1),
                        "nota": nota,
                        "cobertura": cobertura,
                        "casamento": casamento,
                        "desvio_aspecto": desvio,
                        "aspecto": aspecto,
                    }
    if not melhor:
        raise RuntimeError("nao foi possivel projetar o modelo")
    return melhor


# ------------------------------------------------------------ UV e material


def uv_automatica(objeto: bpy.types.Object) -> None:
    """Cria a UV com Smart UV Project (ilhas sem sobreposicao para o bake)."""
    bpy.ops.object.select_all(action="DESELECT")
    objeto.select_set(True)
    bpy.context.view_layer.objects.active = objeto
    if not objeto.data.uv_layers:
        objeto.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(
        angle_limit=ANGULO_UV,
        island_margin=MARGEM_ILHA,
        correct_aspect=True,
        scale_to_bounds=False,
    )
    bpy.ops.object.mode_set(mode="OBJECT")


def montar_material_projecao(
    objeto: bpy.types.Object,
    referencia: bpy.types.Image,
    orientacao: dict[str, object],
    alvo: bpy.types.Image,
    distancia_ao: float,
) -> bpy.types.Material:
    """Material temporario que pinta a referencia projetada, gradiente e AO."""
    material = bpy.data.materials.new(f"Projecao_{objeto.name}")
    material.use_nodes = True
    arvore = material.node_tree
    arvore.nodes.clear()

    coordenadas = arvore.nodes.new("ShaderNodeTexCoord")
    separar = arvore.nodes.new("ShaderNodeSeparateXYZ")
    arvore.links.new(coordenadas.outputs["Generated"], separar.inputs["Vector"])

    # Generated vai de 0 a 1 na caixa do modelo; reposiciona no retangulo da
    # silhueta da referencia (e inverte quando o espelhamento pede).
    eixo_u = "X" if orientacao["eixo"] == 0 else "Y"
    eixo_v = "Z"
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
    arvore.links.new(separar.outputs[eixo_v], mapa_v.inputs["Value"])

    juntar = arvore.nodes.new("ShaderNodeCombineXYZ")
    arvore.links.new(mapa_u.outputs["Result"], juntar.inputs["X"])
    arvore.links.new(mapa_v.outputs["Result"], juntar.inputs["Y"])

    textura_ref = arvore.nodes.new("ShaderNodeTexImage")
    textura_ref.image = referencia
    textura_ref.extension = "EXTEND"
    arvore.links.new(juntar.outputs["Vector"], textura_ref.inputs["Vector"])

    # Gradiente vertical leve: realca o topo sem estourar a base.
    gradiente = arvore.nodes.new("ShaderNodeMapRange")
    gradiente.inputs["To Min"].default_value = GANHO_BASE
    gradiente.inputs["To Max"].default_value = GANHO_TOPO
    arvore.links.new(separar.outputs["Z"], gradiente.inputs["Value"])

    escala_gradiente = arvore.nodes.new("ShaderNodeVectorMath")
    escala_gradiente.operation = "SCALE"
    arvore.links.new(textura_ref.outputs["Color"], escala_gradiente.inputs[0])
    arvore.links.new(gradiente.outputs["Result"], escala_gradiente.inputs["Scale"])

    # AO: escurece as quinas e deixa as facetas low-poly legiveis.
    ao = arvore.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = AMOSTRAS_AO
    ao.inputs["Distance"].default_value = distancia_ao
    ao.only_local = True

    ao_forca = arvore.nodes.new("ShaderNodeVectorMath")
    ao_forca.operation = "MULTIPLY"
    arvore.links.new(ao.outputs["Color"], ao_forca.inputs[0])
    ao_forca.inputs[1].default_value = (FORCA_AO, FORCA_AO, FORCA_AO)

    ao_piso = arvore.nodes.new("ShaderNodeVectorMath")
    ao_piso.operation = "ADD"
    arvore.links.new(ao_forca.outputs[0], ao_piso.inputs[0])
    piso = 1.0 - FORCA_AO
    ao_piso.inputs[1].default_value = (piso, piso, piso)

    combinar = arvore.nodes.new("ShaderNodeVectorMath")
    combinar.operation = "MULTIPLY"
    arvore.links.new(escala_gradiente.outputs[0], combinar.inputs[0])
    arvore.links.new(ao_piso.outputs[0], combinar.inputs[1])

    emissao = arvore.nodes.new("ShaderNodeEmission")
    arvore.links.new(combinar.outputs[0], emissao.inputs["Color"])
    saida = arvore.nodes.new("ShaderNodeOutputMaterial")
    arvore.links.new(emissao.outputs["Emission"], saida.inputs["Surface"])

    # O no da imagem-alvo precisa estar ativo para o bake escrever nele.
    alvo_no = arvore.nodes.new("ShaderNodeTexImage")
    alvo_no.image = alvo
    alvo_no.select = True
    arvore.nodes.active = alvo_no

    objeto.data.materials.clear()
    objeto.data.materials.append(material)
    return material


# -------------------------------------------------------------------- bake


def assar(objeto: bpy.types.Object, alvo: bpy.types.Image) -> None:
    """Assa a cor projetada + gradiente + AO na textura alvo."""
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.samples = 1
    cena.cycles.use_denoising = False
    cena.render.bake.margin = MARGEM_BAKE
    cena.render.bake.use_clear = True
    cena.render.bake.use_selected_to_active = False

    bpy.ops.object.select_all(action="DESELECT")
    objeto.select_set(True)
    bpy.context.view_layer.objects.active = objeto
    bpy.ops.object.bake(type="EMIT")
    alvo.update()


def material_final(objeto: bpy.types.Object, textura: bpy.types.Image) -> None:
    """Troca o material de bake por um PBR simples com a textura assentada."""
    try:
        textura.pack()
    except RuntimeError:
        pass  # imagem gerada ja vive na memoria; o GLB embute do buffer

    material = bpy.data.materials.new(f"Textura_{objeto.name}")
    material.use_nodes = True
    arvore = material.node_tree
    raiz = next(n for n in arvore.nodes if n.type == "BSDF_PRINCIPLED")
    # Acabamento fosco: o bake ja traz a cor projetada e o AO; brilho alto
    # em face plana vira lasca branca no preview e esconde a textura.
    raiz.inputs["Roughness"].default_value = 0.9
    raiz.inputs["Metallic"].default_value = 0.0
    raiz.inputs["Specular IOR Level"].default_value = 0.15

    no = arvore.nodes.new("ShaderNodeTexImage")
    no.image = textura
    no.interpolation = "Linear"
    arvore.links.new(no.outputs["Color"], raiz.inputs["Base Color"])

    objeto.data.materials.clear()
    objeto.data.materials.append(material)


def exportar(objeto: bpy.types.Object, destino: Path) -> None:
    """Grava o .glb texturizado (imagem embutida)."""
    bpy.ops.object.select_all(action="DESELECT")
    objeto.select_set(True)
    bpy.context.view_layer.objects.active = objeto
    destino.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(destino),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_image_format="AUTO",
    )


# ------------------------------------------------------------------ arquivo


def texturizar(
    caminho: Path, destino: Path, refs: Path, forcar: bool
) -> dict[str, object]:
    """Pipeline de um arquivo; devolve a linha do relatorio."""
    inicio = time.time()
    linha: dict[str, object] = {"arquivo": caminho.name}
    limpar_cena()
    objeto = importar(caminho)
    linha["vertices"] = len(objeto.data.vertices)

    if tem_textura(objeto) and not forcar:
        linha["status"] = "pulado (ja tem textura)"
        return linha

    referencia = achar_referencia(refs, caminho.stem)
    if referencia is None:
        linha["status"] = "erro: referencia nao encontrada"
        return linha
    linha["referencia"] = referencia.name

    alfa, imagem_ref = carregar_referencia(referencia)
    caixa = caixa_da_silhueta(alfa)
    orientacao = escolher_orientacao(objeto, alfa, caixa)
    linha["projecao"] = (
        f"{orientacao['nome']}{'-' if orientacao['sinal_u'] < 0 else '+'}"
    )
    linha["encaixe"] = round(float(orientacao["cobertura"]), 3)
    linha["perfil"] = round(float(orientacao["casamento"]), 3)

    uv_automatica(objeto)

    textura = bpy.data.images.new(
        f"Tex_{caminho.stem}", LADO_BAKE, LADO_BAKE, alpha=False
    )
    textura.colorspace_settings.name = "sRGB"
    dimensao = max(float(d) for d in objeto.dimensions)
    montar_material_projecao(
        objeto, imagem_ref, orientacao, textura, max(dimensao * 0.06, 0.02)
    )
    assar(objeto, textura)
    # O asset tem milhares de ilhas minusculas: assar em 1024 e reduzir para
    # 512 deixa a amostragem 4x mais densa e suaviza a sangria da margem.
    if LADO_BAKE != LADO_TEXTURA:
        textura.scale(LADO_TEXTURA, LADO_TEXTURA)
    material_final(objeto, textura)

    # Guarda o bruto antes de sobrescrever: o usuario pode querer refazer.
    backup = destino.parent / BACKUP / destino.name
    backup.parent.mkdir(parents=True, exist_ok=True)
    if not backup.exists():
        shutil.copy2(destino, backup)

    exportar(objeto, destino)
    linha["status"] = "ok"
    linha["segundos"] = round(time.time() - inicio, 1)
    return linha


def main() -> int:
    pasta, refs, forcar, so = argumentos()
    if not pasta.exists():
        print(f"[tex] pasta inexistente: {pasta}")
        return 2
    if not refs.exists():
        print(f"[tex] pasta de refs inexistente: {refs}")
        return 2

    arquivos = sorted(pasta.glob("*.glb"))
    if so:
        pedidos = {nome.lower() for nome in so}
        arquivos = [a for a in arquivos if a.stem.lower() in pedidos]
    if not arquivos:
        print(f"[tex] nenhum .glb para texturizar em {pasta}")
        return 1

    print(f"[tex] {len(arquivos)} arquivo(s) | refs em {refs.name}")
    linhas: list[dict[str, object]] = []
    for caminho in arquivos:
        try:
            linha = texturizar(caminho, caminho, refs, forcar)
        except Exception as erro:  # noqa: BLE001 - o relatorio registra a falha
            linha = {"arquivo": caminho.name, "status": f"erro: {erro}"}
        linhas.append(linha)
        extra = ""
        if "projecao" in linha:
            extra = (
                f" proj={linha['projecao']} encaixe={linha['encaixe']}"
                f" perfil={linha['perfil']}"
            )
        print(f"[tex] {linha['arquivo']:34} {linha['status']}{extra}")

    colunas = [
        "arquivo",
        "vertices",
        "referencia",
        "projecao",
        "encaixe",
        "perfil",
        "segundos",
        "status",
    ]
    relatorio = pasta / "relatorio_textura.csv"
    with relatorio.open("w", newline="", encoding="utf-8") as arquivo_csv:
        escritor = csv.DictWriter(arquivo_csv, fieldnames=colunas, restval="")
        escritor.writeheader()
        for linha in linhas:
            escritor.writerow(linha)
    print(f"[tex] relatorio: {relatorio}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
