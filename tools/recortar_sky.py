"""Recorta o viewport do Studio e entrega as capturas em 1920x1080.

Uso:
    python tools/recortar_sky.py                      # todas as capturas de sky_background
    python tools/recortar_sky.py 01_panoramica_geral  # apenas uma
    python tools/recortar_sky.py --pasta sky_background_v2 01_panoramica_geral

O script detecta as bordas do viewport pela cor do ceu (azul) e corta a maior
area 16:9 possivel dentro dele. Depois amplia para 1920x1080 com LANCZOS.
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
PASTA = "sky_background"
ORIGEM = RAIZ / ".opencode" / "screenshots" / PASTA
DESTINO = RAIZ / "debug_screenshots" / PASTA
LARGURA_FINAL, ALTURA_FINAL = 1920, 1080
# Janela 1687x949 do Studio: viewport fixo entre a barra de dispositivo do
# Play (y=204) e a barra de status (y=871), com a dock Explorer a partir de
# x=1364. Detectado uma vez e conferido nas capturas; se a janela mudar de
# tamanho, cai na deteccao.
VIEWPORT_FIXO = (9, 204, 1364, 871)


def eh_ceu(px: tuple[int, int, int]) -> bool:
    """O ceu e azul: canal B bem acima do R. UI do Studio e cinza escuro."""
    r, g, b = px[:3]
    return b > 90 and b - r > 25 and g > 80


def detectar_viewport(im: Image.Image) -> tuple[int, int, int, int]:
    largura, altura = im.size
    px = im.load()

    coluna = largura // 2
    topo = 0
    while topo < altura and not eh_ceu(px[coluna, topo]):
        topo += 1

    base = altura - 1
    while base > topo and not eh_ceu(px[coluna, base]):
        base -= 1

    linha = (topo + base) // 2
    esquerda = 0
    while esquerda < largura and not eh_ceu(px[esquerda, linha]):
        esquerda += 1

    direita = largura - 1
    while direita > esquerda and not eh_ceu(px[direita, linha]):
        direita -= 1

    if topo >= base or esquerda >= direita:
        return (0, 0, largura, altura)
    return (esquerda, topo, direita + 1, base + 1)


def recortar_16x9(retangulo: tuple[int, int, int, int]) -> tuple[int, int, int, int]:
    esquerda, topo, direita, base = retangulo
    largura = direita - esquerda
    altura = base - topo
    if largura / altura > 16 / 9:
        nova_largura = round(altura * 16 / 9)
        sobra = (largura - nova_largura) // 2
        return (esquerda + sobra, topo, esquerda + sobra + nova_largura, base)
    nova_altura = round(largura * 9 / 16)
    sobra = (altura - nova_altura) // 2
    return (esquerda, topo + sobra, direita, topo + sobra + nova_altura)


def processar(nome: str) -> Path | None:
    origem = ORIGEM / f"{nome}.png"
    if not origem.exists():
        print(f"[sky] ausente: {origem}")
        return None
    im = Image.open(origem).convert("RGB")
    if im.size == (1687, 949):
        viewport = VIEWPORT_FIXO
    else:
        viewport = detectar_viewport(im)
    caixa = recortar_16x9(viewport)
    final = im.crop(caixa).resize((LARGURA_FINAL, ALTURA_FINAL), Image.LANCZOS)
    DESTINO.mkdir(parents=True, exist_ok=True)
    destino = DESTINO / f"{nome}.png"
    final.save(destino)
    print(
        f"[sky] {nome}: viewport={viewport} corte={caixa} -> {destino.relative_to(RAIZ)}"
    )
    return destino


def main(argumentos: list[str]) -> int:
    global PASTA, ORIGEM, DESTINO
    # `--pasta <nome>` permite rodar a rodada v2 sem misturar com a v1.
    if len(argumentos) >= 2 and argumentos[0] == "--pasta":
        PASTA = argumentos[1]
        ORIGEM = RAIZ / ".opencode" / "screenshots" / PASTA
        DESTINO = RAIZ / "debug_screenshots" / PASTA
        argumentos = argumentos[2:]
    if argumentos:
        alvos = argumentos
    else:
        alvos = sorted(p.stem for p in ORIGEM.glob("*.png") if p.stem != "latest")
    feitos = sum(1 for nome in alvos if processar(nome))
    print(
        f"[sky] {feitos}/{len(alvos)} captura(s) pronta(s) em {DESTINO.relative_to(RAIZ)}"
    )
    return 0 if feitos else 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
