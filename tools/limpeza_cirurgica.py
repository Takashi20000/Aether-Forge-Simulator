"""Correcoes cirurgicas em um .glb cujo defeito nao sai por indice de ilha.

Dois casos que o filtro automatico do `processar_glb.py` nao resolve:

  * disco/chao fundido aos pes (uma unica ilha) -> corte plano na base;
  * chapa branca presa dentro do corpo -> remocao dos grupos de faces claras.

O resto do pipeline (limpeza automatica, saneamento, decimacao, normalizacao,
acabamento, material e export) e o mesmo do `processar_glb.py`, importado aqui
para nao duplicar regra.

Uso (dentro do Blender):
    blender --background --python tools/limpeza_cirurgica.py -- <arquivo.glb> <pasta_saida> --tipo corte --z -0.915 [--preview]
    blender --background --python tools/limpeza_cirurgica.py -- <arquivo.glb> <pasta_saida> --tipo brancas --listar
    blender --background --python tools/limpeza_cirurgica.py -- <arquivo.glb> <pasta_saida> --tipo brancas --grupos 1,2 [--preview]
"""

from __future__ import annotations

import csv
import math
import sys
import tempfile
import time
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import processar_glb as pg  # noqa: E402

# Branco/cinza-claro: mesma assinatura do filtro de chapa clara, por face.
LUMINANCIA_BRANCA = 0.72
SATURACAO_BRANCA = 0.07


def argumentos() -> list[str]:
    """Argumentos depois do `--`, que e onde o Blender entrega os nossos."""
    return sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []


def valor(nome: str, padrao: str | None = None) -> str | None:
    """Le o valor de uma flag simples (`--z -0.9`)."""
    lista = argumentos()
    if nome in lista:
        posicao = lista.index(nome)
        if posicao + 1 < len(lista):
            return lista[posicao + 1]
    return padrao


def grupos_por_face(
    faces: list[bmesh.types.BMFace],
) -> list[list[bmesh.types.BMFace]]:
    """Agrupa faces por conectividade de aresta."""
    conjunto = set(faces)
    vistos: set[int] = set()
    grupos: list[list[bmesh.types.BMFace]] = []
    for inicial in faces:
        if inicial.index in vistos:
            continue
        pilha = [inicial]
        grupo: list[bmesh.types.BMFace] = []
        vistos.add(inicial.index)
        while pilha:
            face = pilha.pop()
            grupo.append(face)
            for aresta in face.edges:
                for vizinha in aresta.link_faces:
                    if vizinha in conjunto and vizinha.index not in vistos:
                        vistos.add(vizinha.index)
                        pilha.append(vizinha)
        grupos.append(grupo)
    return grupos


def faces_brancas(
    bm: bmesh.types.BMesh,
    uv_layer: bmesh.types.BMLayerCollection | None,
    cores: list,
) -> list[list[bmesh.types.BMFace]]:
    """Lista (agrupado) as faces cuja textura e branca/cinza-clara."""
    bm.faces.ensure_lookup_table()
    bm.faces.index_update()
    candidatas: list[bmesh.types.BMFace] = []
    for face in bm.faces:
        indice = face.material_index
        pixels, fator = (
            cores[indice] if indice < len(cores) else (None, (1.0, 1.0, 1.0))
        )
        if pixels is None or uv_layer is None:
            cor = np.array(fator, dtype=np.float64)
        else:
            altura, largura = pixels.shape[0], pixels.shape[1]
            soma = np.zeros(3, dtype=np.float64)
            for loop in face.loops:
                uv = loop[uv_layer].uv
                x = min(largura - 1, max(0, int((uv.x % 1.0) * largura)))
                y = min(altura - 1, max(0, int((uv.y % 1.0) * altura)))
                soma += pixels[y, x, :3]
            cor = soma / max(len(face.loops), 1)
        maior = float(max(cor))
        if maior <= 1e-6:
            continue
        saturacao = (maior - float(min(cor))) / maior
        luminancia = 0.2126 * cor[0] + 0.7152 * cor[1] + 0.0722 * cor[2]
        if saturacao <= SATURACAO_BRANCA and luminancia >= LUMINANCIA_BRANCA:
            candidatas.append(face)
    return grupos_por_face(candidatas)


def medir(
    grupo: list[bmesh.types.BMFace],
) -> tuple[int, tuple[float, ...], tuple[float, ...]]:
    """Triangulos, dimensoes e centro de um grupo de faces."""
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
    tris = sum(max(len(f.verts) - 2, 0) for f in grupo)
    dimensoes = tuple(maximo[i] - minimo[i] for i in range(3))
    centro = tuple((minimo[i] + maximo[i]) * 0.5 for i in range(3))
    return tris, dimensoes, centro


def corte_plano(obj: bpy.types.Object, z: float) -> int:
    """Corta tudo abaixo de `z` e fecha a face inferior; devolve trocados."""
    malha = obj.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    antes = len(bm.faces)
    geometria = list(bm.verts) + list(bm.edges) + list(bm.faces)
    resultado = bmesh.ops.bisect_plane(
        bm,
        geom=geometria,
        dist=1e-6,
        plane_co=(0.0, 0.0, z),
        plane_no=(0.0, 0.0, 1.0),
        clear_inner=True,
        clear_outer=False,
    )
    arestas_corte = [
        e for e in resultado["geom_cut"] if isinstance(e, bmesh.types.BMEdge)
    ]
    if arestas_corte:
        # O contorno do corte vira uma tampa: base fechada, sem buraco.
        bmesh.ops.edgenet_fill(bm, edges=arestas_corte)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    print(f"[cirurgia] corte em z={z:.3f}: faces {antes} -> {len(malha.polygons)}")
    return antes - len(malha.polygons)


def remover_grupos(obj: bpy.types.Object, indices: tuple[int, ...]) -> int:
    """Apaga os grupos de faces brancas pedidos e fecha os buracos."""
    malha = obj.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    uv_layer = bm.loops.layers.uv.active
    cores = [pg._cor_do_material(slot.material) for slot in obj.material_slots]
    grupos = faces_brancas(bm, uv_layer, cores)
    print(f"[cirurgia] grupos brancos: {len(grupos)}")
    descartar: list[bmesh.types.BMFace] = []
    for posicao, grupo in enumerate(grupos):
        tris, dimensoes, centro = medir(grupo)
        pedido = posicao in indices
        marca = " <== retirar" if pedido else ""
        print(
            f"[branca] {posicao:2d} tris={tris:5d} "
            f"dims={dimensoes[0]:.2f}x{dimensoes[1]:.2f}x{dimensoes[2]:.2f} "
            f"centro=({centro[0]:.2f},{centro[1]:.2f},{centro[2]:.2f}){marca}"
        )
        if pedido:
            descartar.extend(grupo)
    if not descartar:
        bm.free()
        return 0
    total = len(bm.faces)
    if len(descartar) >= total:
        bm.free()
        return 0
    bmesh.ops.delete(bm, geom=descartar, context="FACES")
    soltos = [v for v in bm.verts if not v.link_faces]
    if soltos:
        bmesh.ops.delete(bm, geom=soltos, context="VERTS")
    # Fecha apenas buracos pequenos: obras grandes virariam uma laje estranha.
    buracos = [b for b in _bordas_abertas(bm) if len(b.verts) <= 24]
    if buracos:
        faces_novas = bmesh.ops.holes_fill(
            bm, edges=[e for b in buracos for e in b.verts]
        )
        print(
            f"[cirurgia] buracos fechados: {len(buracos)} ({len(faces_novas['faces'])} faces)"
        )
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    print(f"[cirurgia] faces removidas: {len(descartar)} de {total}")
    return len(descartar)


def grupos_manifold(bm: bmesh.types.BMesh) -> list[list[bmesh.types.BMFace]]:
    """Agrupa faces atravessando so arestas com exatamente 2 faces.

    Uma tira fina grudada no corpo por um unico vertice (ou por uma aresta
    nao-manifold) cai num grupo proprio aqui, mas passa batido na ilha normal.
    """
    bm.faces.ensure_lookup_table()
    bm.faces.index_update()
    vistos: set[int] = set()
    grupos: list[list[bmesh.types.BMFace]] = []
    for inicial in bm.faces:
        if inicial.index in vistos:
            continue
        pilha = [inicial]
        vistos.add(inicial.index)
        grupo: list[bmesh.types.BMFace] = []
        while pilha:
            face = pilha.pop()
            grupo.append(face)
            for aresta in face.edges:
                if len(aresta.link_faces) != 2:
                    continue
                for vizinha in aresta.link_faces:
                    if vizinha.index not in vistos:
                        vistos.add(vizinha.index)
                        pilha.append(vizinha)
        grupos.append(grupo)
    return grupos


def cor_do_grupo(
    grupo: list[bmesh.types.BMFace],
    uv_layer: bmesh.types.BMLayerCollection | None,
    cores: list,
) -> tuple[float, float, float] | None:
    """Cor media da textura nas UVs do grupo (None se nao houver UV)."""
    if uv_layer is None:
        return None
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
        if pixels is None:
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


def remover_manifold(obj: bpy.types.Object, indices: tuple[int, ...]) -> int:
    """Remove tiras finas agrupadas por conectividade manifold; fecha buracos."""
    malha = obj.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    uv_layer = bm.loops.layers.uv.active
    cores = [pg._cor_do_material(slot.material) for slot in obj.material_slots]
    grupos = sorted(grupos_manifold(bm), key=len, reverse=True)
    print(f"[cirurgia] grupos manifold: {len(grupos)}")
    descartar: list[bmesh.types.BMFace] = []
    for posicao, grupo in enumerate(grupos):
        tris, dimensoes, centro = medir(grupo)
        cor = cor_do_grupo(grupo, uv_layer, cores)
        texto = "-" if cor is None else f"({cor[0]:.2f},{cor[1]:.2f},{cor[2]:.2f})"
        pedido = posicao in indices
        marca = " <== retirar" if pedido else ""
        print(
            f"[tira] {posicao:2d} tris={tris:5d} "
            f"dims={dimensoes[0]:.2f}x{dimensoes[1]:.2f}x{dimensoes[2]:.2f} "
            f"centro=({centro[0]:.2f},{centro[1]:.2f},{centro[2]:.2f}) "
            f"cor={texto}{marca}"
        )
        if pedido:
            descartar.extend(grupo)
    if not descartar:
        bm.free()
        return 0
    total = len(bm.faces)
    if len(descartar) >= total:
        bm.free()
        return 0
    bmesh.ops.delete(bm, geom=descartar, context="FACES")
    soltos = [v for v in bm.verts if not v.link_faces]
    if soltos:
        bmesh.ops.delete(bm, geom=soltos, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    print(f"[cirurgia] faces removidas: {len(descartar)} de {total}")
    return len(descartar)


def grupos_chao(
    bm: bmesh.types.BMesh, base_z: float, tolerancia: float
) -> list[list[bmesh.types.BMFace]]:
    """Agrupa as faces deitadas no plano da base (residuo de chao do gerador)."""
    bm.faces.ensure_lookup_table()
    bm.faces.index_update()
    conjunto = {
        face
        for face in bm.faces
        if all(abs(v.co.z - base_z) <= tolerancia for v in face.verts)
    }
    vistos: set[int] = set()
    grupos: list[list[bmesh.types.BMFace]] = []
    for inicial in bm.faces:
        if inicial not in conjunto or inicial.index in vistos:
            continue
        pilha = [inicial]
        vistos.add(inicial.index)
        grupo: list[bmesh.types.BMFace] = []
        while pilha:
            face = pilha.pop()
            grupo.append(face)
            for aresta in face.edges:
                for vizinha in aresta.link_faces:
                    if vizinha in conjunto and vizinha.index not in vistos:
                        vistos.add(vizinha.index)
                        pilha.append(vizinha)
        grupos.append(grupo)
    return sorted(grupos, key=len, reverse=True)


def remover_chao(
    obj: bpy.types.Object, indices: tuple[int, ...], tolerancia: float = 0.002
) -> int:
    """Remove as chapas deitadas no plano da base (chao do gerador)."""
    malha = obj.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    base = min(v.co.z for v in bm.verts)
    grupos = grupos_chao(bm, base, tolerancia)
    print(f"[cirurgia] grupos no plano da base: {len(grupos)}")
    descartar: list[bmesh.types.BMFace] = []
    for posicao, grupo in enumerate(grupos):
        tris, dimensoes, centro = medir(grupo)
        pedido = posicao in indices
        marca = " <== retirar" if pedido else ""
        print(
            f"[chao] {posicao:2d} tris={tris:5d} "
            f"dims={dimensoes[0]:.2f}x{dimensoes[1]:.2f}x{dimensoes[2]:.2f} "
            f"centro=({centro[0]:.2f},{centro[1]:.2f},{centro[2]:.2f}){marca}"
        )
        if pedido:
            descartar.extend(grupo)
    if not descartar:
        bm.free()
        return 0
    if len(descartar) >= len(bm.faces):
        bm.free()
        return 0
    bmesh.ops.delete(bm, geom=descartar, context="FACES")
    soltos = [v for v in bm.verts if not v.link_faces]
    if soltos:
        bmesh.ops.delete(bm, geom=soltos, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    print(f"[cirurgia] faces de chao removidas: {len(descartar)}")
    return len(descartar)


def _bordas_abertas(bm: bmesh.types.BMesh) -> list[list]:
    """Loops de arestas de borda (buracos) da malha."""
    bm.edges.ensure_lookup_table()
    livres = [e for e in bm.edges if len(e.link_faces) == 1]
    usadas: set[int] = set()
    loops: list[list] = []
    for inicial in livres:
        if inicial.index in usadas:
            continue
        pilha = [inicial]
        loop = []
        usadas.add(inicial.index)
        while pilha:
            aresta = pilha.pop()
            loop.append(aresta)
            for vertice in aresta.verts:
                for vizinha in vertice.link_edges:
                    if len(vizinha.link_faces) == 1 and vizinha.index not in usadas:
                        usadas.add(vizinha.index)
                        pilha.append(vizinha)
        if loop:
            loops.append(loop)
    return loops


def main() -> int:
    inicio = time.time()
    argumentos_ = argumentos()
    posicionais = [a for a in argumentos_ if not a.startswith("--")]
    # `--z` e `--grupos` e `--tipo` consomem o proximo argumento: descarta esses valores.
    consumidos = set()
    for flag in ("--z", "--grupos", "--tipo"):
        if flag in argumentos_:
            posicao = argumentos_.index(flag)
            if posicao + 1 < len(argumentos_):
                consumidos.add(argumentos_[posicao + 1])
    posicionais = [a for a in posicionais if a not in consumidos]
    if len(posicionais) < 2:
        print(__doc__)
        return 2
    origem = Path(posicionais[0]).resolve()
    destino = Path(posicionais[1]).resolve()
    tipo = valor("--tipo", "corte")
    z = float(valor("--z", "0.0"))
    grupos = tuple(
        int(p)
        for p in (valor("--grupos", "") or "").replace(" ", ",").split(",")
        if p.isdigit()
    )
    listar = "--listar" in argumentos_
    com_preview = "--preview" in argumentos_

    pg.limpar_cena()
    categoria = pg.categoria_de(origem.stem)
    configuracao = pg.CATEGORIAS[categoria]
    linha: dict[str, object] = {
        "arquivo": origem.name,
        "categoria": categoria,
        "alvo_tris": int(configuracao["alvo"]),  # type: ignore[arg-type]
        "teto_tris": int(configuracao["teto"]),  # type: ignore[arg-type]
    }
    malhas = pg.importar(origem)
    if not malhas:
        raise RuntimeError("nenhuma malha no arquivo")
    pg.descartar_extras()
    pg.assar_transformes(malhas)
    obj = pg.unir(malhas)
    obj.name = origem.stem
    # Mesma ordem do pipeline oficial: sujeira automatica antes da soldagem.
    sujeira = pg.remover_sujeira(obj)
    linha["ilhas_removidas"] = sujeira["ilhas_removidas"]
    linha["faces_removidas"] = sujeira["faces_removidas"]
    linha["ilhas_claras"] = sujeira["ilhas_claras"]
    saneado = pg.sanear(obj)
    linha["vertices_antes"] = saneado["vertices_antes"]
    linha["vertices_depois"] = saneado["vertices_depois"]
    linha["malhas_importadas"] = len(malhas)

    if listar:
        if tipo in ("chao", "corte"):
            # A base precisa estar em Z = 0 para o plano do chao valer.
            pg.normalizar(obj)
        malha = obj.data
        bm = bmesh.new()
        bm.from_mesh(malha)
        uv_layer = bm.loops.layers.uv.active
        cores = [pg._cor_do_material(slot.material) for slot in obj.material_slots]
        if tipo == "chao":
            base = min(v.co.z for v in bm.verts)
            for posicao, grupo in enumerate(grupos_chao(bm, base, 0.002)):
                tris, dimensoes, centro = medir(grupo)
                print(
                    f"[chao] {posicao:2d} tris={tris:5d} "
                    f"dims={dimensoes[0]:.2f}x{dimensoes[1]:.2f}x{dimensoes[2]:.2f} "
                    f"centro=({centro[0]:.2f},{centro[1]:.2f},{centro[2]:.2f})"
                )
        elif tipo == "manifold":
            # Ordem decrescente: e o indice que --grupos usa na remocao.
            for posicao, grupo in enumerate(
                sorted(grupos_manifold(bm), key=len, reverse=True)
            ):
                tris, dimensoes, centro = medir(grupo)
                cor = cor_do_grupo(grupo, uv_layer, cores)
                texto = (
                    "-" if cor is None else f"({cor[0]:.2f},{cor[1]:.2f},{cor[2]:.2f})"
                )
                print(
                    f"[tira] {posicao:2d} tris={tris:5d} "
                    f"dims={dimensoes[0]:.2f}x{dimensoes[1]:.2f}x{dimensoes[2]:.2f} "
                    f"centro=({centro[0]:.2f},{centro[1]:.2f},{centro[2]:.2f}) "
                    f"cor={texto}"
                )
        else:
            for posicao, grupo in enumerate(faces_brancas(bm, uv_layer, cores)):
                tris, dimensoes, centro = medir(grupo)
                print(
                    f"[branca] {posicao:2d} tris={tris:5d} "
                    f"dims={dimensoes[0]:.2f}x{dimensoes[1]:.2f}x{dimensoes[2]:.2f} "
                    f"centro=({centro[0]:.2f},{centro[1]:.2f},{centro[2]:.2f})"
                )
        bm.free()
        return 0

    if tipo == "corte":
        corte_plano(obj, z)
    elif tipo == "manifold":
        remover_manifold(obj, grupos)
    elif tipo == "chao":
        pg.normalizar(obj)
        remover_chao(obj, grupos)
    else:
        remover_grupos(obj, grupos)

    tris_antes, tris_depois, decimado = pg.decimar(
        obj,
        int(configuracao["alvo"]),
        int(configuracao["teto"]),  # type: ignore[arg-type]
    )
    linha["tris_antes"] = tris_antes
    linha["tris_depois"] = tris_depois
    linha["decimado"] = "sim" if decimado else "nao"
    escala, dimensoes, base = pg.normalizar(obj)
    linha["escala"] = round(escala, 5)
    linha["dimensoes_m"] = "x".join(f"{d:.2f}" for d in dimensoes)
    linha["min_z"] = f"{base:.3f}"
    pg.acabamento(obj, float(configuracao["angulo"]))  # type: ignore[arg-type]
    pg.calibrar_material(obj)

    with tempfile.TemporaryDirectory() as pasta:
        linha.update(
            pg.preparar_texturas(
                obj,
                int(configuracao["textura"]),
                Path(pasta),  # type: ignore[arg-type]
            )
        )
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if com_preview:
            pg.configurar_render()
            obj.hide_render = False
            pg.renderizar(pg.PREVIEW / f"{origem.stem}.png")
            linha["preview"] = f"debug_screenshots/glb_preview/{origem.stem}.png"
        pg.exportar(obj, destino / origem.name)

    # CSV no MESMO formato e ordem do relatorio oficial, para mesclar as linhas.
    linha["segundos"] = round(time.time() - inicio, 1)
    linha["status"] = "ok"
    destino.mkdir(parents=True, exist_ok=True)
    relatorio = destino / "relatorio_glb.csv"
    with relatorio.open("w", newline="", encoding="utf-8") as arquivo_csv:
        escritor = csv.DictWriter(arquivo_csv, fieldnames=pg.COLUNAS)
        escritor.writeheader()
        escritor.writerow(linha)
    print(f"[cirurgia] {origem.name} -> {destino / origem.name}")
    print(f"[cirurgia] relatorio: {relatorio}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
