"""Remove o fundo neutro das referencias 3D, preservando cinzas internos.

Os renders tem duas camadas de fundo: uma moldura chapada (#C8C8C8) e uma
placa de estudio mais clara por tras do objeto. As duas sao neutras e claras,
entao o criterio de "fundo" e: pixel dessaturado E pelo menos tao claro quanto
a moldura. O preenchimento parte somente das bordas da imagem, logo cinzas de
pedra/metal no meio do asset (mais escuros) nunca sao alcancados.

Uso:
    python tools/limpar_refs_2d.py                    # todas as refs
    python tools/limpar_refs_2d.py --tol 20           # moldura mais tolerante
    python tools/limpar_refs_2d.py 3d_04_OvoPedra     # apenas uma
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
ORIGEM = RAIZ / "assets" / "refs-3d"
DESTINO = RAIZ / "assets" / "refs-3d-nobg"
# Distancia maxima (por canal) ate a cor da moldura para aceitar como fundo.
TOL_PADRAO = 14
# Saturação maxima: acima disso o pixel tem cor de asset, nao de fundo.
SAT_MAX = 10
# Quanto mais escuro que a moldura um pixel ainda conta como fundo.
FOLGA_BRILHO = 12
# Largura da faixa de anti-aliasing aplicada na borda do recorte.
FAIXA_BORDA = 2
# Janela (raio) do borrao que estima a cor local do fundo na borda.
RAIO_FUNDO_LOCAL = 6


def cor_de_fundo(rgb: np.ndarray) -> np.ndarray:
    """Mediana da moldura externa: o fundo pode variar de tom entre renders."""
    borda = np.concatenate(
        [rgb[0, :, :], rgb[-1, :, :], rgb[:, 0, :], rgb[:, -1, :]], axis=0
    )
    return np.median(borda, axis=0)


def limites_do_run(linha: np.ndarray, x: int) -> tuple[int, int] | None:
    """Inicio e fim do trecho continuo True que contem `x`."""
    if not linha[x]:
        return None
    buracos = np.flatnonzero(~linha)
    antes = buracos[buracos < x]
    depois = buracos[buracos > x]
    inicio = 0 if antes.size == 0 else int(antes[-1]) + 1
    fim = linha.size - 1 if depois.size == 0 else int(depois[0]) - 1
    return inicio, fim


def flood_das_bordas(candidato: np.ndarray) -> np.ndarray:
    """Scanline flood fill: so o fundo ligado a moldura da imagem e marcado."""
    altura, largura = candidato.shape
    visitado = np.zeros_like(candidato)
    pilha: list[tuple[int, int]] = []

    for x in range(largura):
        if candidato[0, x]:
            pilha.append((0, x))
        if candidato[altura - 1, x]:
            pilha.append((altura - 1, x))
    for y in range(altura):
        if candidato[y, 0]:
            pilha.append((y, 0))
        if candidato[y, largura - 1]:
            pilha.append((y, largura - 1))

    while pilha:
        y, x = pilha.pop()
        if visitado[y, x] or not candidato[y, x]:
            continue
        run = limites_do_run(candidato[y], x)
        if run is None:
            continue
        inicio, fim = run
        visitado[y, inicio : fim + 1] = True
        for vizinho in (y - 1, y + 1):
            if vizinho < 0 or vizinho >= altura:
                continue
            novos = (
                candidato[vizinho, inicio : fim + 1]
                & ~visitado[vizinho, inicio : fim + 1]
            )
            if not novos.any():
                continue
            # Empilha so o primeiro pixel de cada trecho novo, nao o trecho todo.
            indices = np.flatnonzero(novos)
            anterior = -2
            for indice in indices:
                if indice != anterior + 1:
                    pilha.append((int(vizinho), inicio + int(indice)))
                anterior = indice
    return visitado


def dilatar(mascara: np.ndarray, passos: int) -> np.ndarray:
    """Dilatacao 4-vizinhos por deslocamento de matriz."""
    atual = mascara.copy()
    for _ in range(passos):
        crescido = atual.copy()
        crescido[1:, :] |= atual[:-1, :]
        crescido[:-1, :] |= atual[1:, :]
        crescido[:, 1:] |= atual[:, :-1]
        crescido[:, :-1] |= atual[:, 1:]
        atual = crescido
    return atual


def _soma_caixa_2d(arr: np.ndarray, raio: int) -> np.ndarray:
    """Soma de janela quadrada em 2D por tabela integral (uma passada)."""
    integral = np.pad(
        np.cumsum(np.cumsum(arr, axis=0), axis=1),
        ((1, 0), (1, 0)),
        mode="constant",
    )
    altura, largura = arr.shape
    y0 = np.clip(np.arange(altura) - raio, 0, altura)
    y1 = np.clip(np.arange(altura) + raio + 1, 0, altura)
    x0 = np.clip(np.arange(largura) - raio, 0, largura)
    x1 = np.clip(np.arange(largura) + raio + 1, 0, largura)
    return (
        integral[np.ix_(y1, x1)]
        - integral[np.ix_(y0, x1)]
        - integral[np.ix_(y1, x0)]
        + integral[np.ix_(y0, x0)]
    )


def fundo_local(rgb: np.ndarray, fundo: np.ndarray, raio: int) -> np.ndarray:
    """Cor media do fundo em volta de cada pixel (para borda e decontaminacao)."""
    pesos = fundo.astype(np.float64)
    contagem = _soma_caixa_2d(pesos, raio)
    seguro = np.maximum(contagem, 1.0)[..., None]
    somatorio = np.dstack(
        [_soma_caixa_2d(rgb[:, :, c] * pesos, raio) for c in range(3)]
    )
    return somatorio / seguro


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
    rgb: np.ndarray, alpha: np.ndarray, iteracoes: int = 64
) -> np.ndarray:
    """Espalha a cor dos pixels opacos para dentro da area transparente.

    Cada passo copia a media dos vizinhos ja conhecidos, entao a area vazia
    herda a cor da borda do objeto em vez de manter o cinza do estudio.
    """
    conhecido = alpha > 8
    if conhecido.all():
        return rgb
    cor = rgb.astype(np.float32)
    for _ in range(iteracoes):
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
    return np.clip(cor, 0, 255).astype(np.uint8)


def limpar(caminho: Path, tol: int) -> tuple[Path, float]:
    """Recorta o fundo de uma imagem e devolve o destino e a area removida."""
    imagem = Image.open(caminho).convert("RGB")
    rgb = np.asarray(imagem).astype(np.int16)
    moldura = cor_de_fundo(rgb)

    # Dois criterios de fundo: neutro e claro (pega as duas camadas do estudio)
    # ou muito proximo da cor da moldura (pega variacoes chapadas).
    media = rgb.mean(axis=2)
    saturacao = rgb.max(axis=2) - rgb.min(axis=2)
    distancia_moldura = np.max(np.abs(rgb - moldura), axis=2)
    limiar_brilho = float(moldura.mean()) - FOLGA_BRILHO
    candidato = ((saturacao <= SAT_MAX) & (media >= limiar_brilho)) | (
        distancia_moldura <= tol
    )
    fundo = flood_das_bordas(candidato)

    alpha = np.where(fundo, 0.0, 255.0)
    # Faixa de borda: alpha proporcional ao quanto o pixel se afasta do fundo
    # local, o que remove o serrilhado sem comer o contorno do objeto.
    borda = dilatar(fundo, FAIXA_BORDA) & ~fundo
    cor_local = fundo_local(rgb, fundo, RAIO_FUNDO_LOCAL)
    if borda.any():
        distancia_local = np.max(np.abs(rgb - cor_local), axis=2).astype(np.float64)
        aproximacao = np.clip((distancia_local - 4.0) / 22.0, 0.0, 1.0)
        alpha[borda] = (aproximacao[borda] * 255).round()

    # Decontaminacao: tira o fundo embutido nos pixels semi-transparentes, senao
    # a borda fica com halo cinza quando composta sobre fundo escuro.
    # Cuidado: a formula divide por alfa, entao so vale onde alfa > 0. Em
    # alfa = 0 ela explodia em ruido colorido (visivel ao amostrar o RGB).
    fracao = alpha / 255.0
    seguro = np.clip(fracao, 0.02, 1.0)[..., None]
    sem_halo = (rgb.astype(np.float64) - (1.0 - seguro) * cor_local) / seguro
    parcial = ((fracao > 0.0) & (fracao < 1.0))[..., None]
    rgb_final = np.where(parcial, sem_halo, rgb.astype(np.float64))
    rgb_final = np.clip(rgb_final, 0, 255).astype(np.uint8)

    # Alarga a cor do objeto para dentro da area transparente. Sem isso, quem
    # amostra o RGB (projecao em modelo 3D, mipmap, redimensionamento) pega o
    # cinza do estudio e cria uma orla clara no recorte.
    rgb_final = preencher_transparente(rgb_final, alpha)

    saida = np.dstack([rgb_final, alpha.astype(np.uint8)])
    DESTINO.mkdir(parents=True, exist_ok=True)
    destino = DESTINO / caminho.name
    Image.fromarray(saida, mode="RGBA").save(destino, optimize=True)

    return destino, 100.0 * float(fundo.mean())


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("nomes", nargs="*", help="nomes sem .png (padrao: todas)")
    parser.add_argument(
        "--tol", type=int, default=TOL_PADRAO, help="tolerancia da moldura"
    )
    args = parser.parse_args()

    if args.nomes:
        alvos = [ORIGEM / f"{nome}.png" for nome in args.nomes]
    else:
        alvos = sorted(ORIGEM.glob("*.png"))
    if not alvos:
        print(f"[refs] nenhuma imagem em {ORIGEM}")
        return 1

    print(f"[refs] {len(alvos)} imagem(ns) | tolerancia={args.tol}")
    for caminho in alvos:
        if not caminho.exists():
            print(f"[refs] ausente: {caminho.name}")
            continue
        destino, removido = limpar(caminho, args.tol)
        print(
            f"[refs] {caminho.name:36} fundo removido={removido:5.1f}% -> {destino.name}"
        )
    print(f"[refs] pronto: {DESTINO.relative_to(RAIZ)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
