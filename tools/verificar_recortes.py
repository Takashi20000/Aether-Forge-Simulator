"""Confere os recortes do lote 2: alpha, fundo preso e halo real.

Uso:
    python tools/verificar_recortes.py
    python tools/verificar_recortes.py 3d_29_SalaVIP 3d_01_MesaGear_v2
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from limpar_refs_2d import componentes_grandes, cor_de_fundo  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
ORIGEM = RAIZ / "assets" / "refs-3d"
DESTINO = RAIZ / "assets" / "refs-3d-nobg"
LOTE2 = [
    "3d_01_MesaGear_v2",
    "3d_02_ForjaArcana_v2",
    "3d_03_AltarRebirth_v2",
    "3d_07_MaquinaFusao_v2",
    "3d_08_SantuarioEter_v2",
    "3d_29_SalaVIP",
    "3d_30_CasaFerreiro",
    "3d_31_Observatorio",
    "3d_32_TemploIlha",
    "3d_33_IlhaFlutuante_M1",
    "3d_34_IlhaFlutuante_M2",
    "3d_35_PedraEstilizada",
    "3d_36_ConjuntoRochas",
    "3d_37_ArbustoEstilizado",
    "3d_38_PosteArcano",
]


def contar_halo(rgb: np.ndarray, alpha: np.ndarray, moldura: np.ndarray) -> int:
    """Conta bordas com a cor do fundo encostadas em objeto de outra cor."""
    altura, largura = alpha.shape
    semi = np.argwhere((alpha > 0) & (alpha < 255))
    if len(semi) > 4000:
        semi = semi[:: len(semi) // 4000 + 1]
    halo = 0
    for y, x in semi:
        y0, y1 = max(0, y - 4), min(altura, y + 5)
        x0, x1 = max(0, x - 4), min(largura, x + 5)
        janela_rgb = rgb[y0:y1, x0:x1]
        janela_alpha = alpha[y0:y1, x0:x1]
        opacos = janela_rgb[janela_alpha > 250]
        if len(opacos) == 0:
            continue
        vizinho = np.median(opacos, axis=0)
        cor = rgb[y, x]
        if (
            np.max(np.abs(cor - moldura)) <= 12
            and np.max(np.abs(vizinho - moldura)) >= 25
        ):
            halo += 1
    return halo


def verificar(nome: str) -> list[str]:
    falhas: list[str] = []
    original = ORIGEM / f"{nome}.png"
    recorte = DESTINO / f"{nome}.png"
    if not original.exists() or not recorte.exists():
        return [f"{nome}: arquivo ausente"]
    img = Image.open(recorte)
    if img.mode != "RGBA":
        return [f"{nome}: modo {img.mode}, esperado RGBA"]
    arr = np.asarray(img).astype(np.int16)
    rgb, alpha = arr[:, :, :3], arr[:, :, 3]

    borda = np.concatenate([alpha[0, :], alpha[-1, :], alpha[:, 0], alpha[:, -1]])
    if int(borda.max()) != 0:
        falhas.append(f"{nome}: borda com alpha {int(borda.max())}")

    transparente = 100.0 * float((alpha == 0).mean())
    if transparente < 20.0:
        falhas.append(f"{nome}: apenas {transparente:.1f}% transparente")

    orig_rgb = np.asarray(Image.open(original).convert("RGB")).astype(np.int16)
    moldura = cor_de_fundo(orig_rgb)
    igual = (np.max(np.abs(orig_rgb - moldura), axis=2) <= 5) & (alpha > 250)
    preso = componentes_grandes(igual, 48)
    if preso.any():
        falhas.append(f"{nome}: {int(preso.sum())} px de fundo preso")

    halo = contar_halo(rgb, alpha, moldura)
    if halo > 0:
        falhas.append(f"{nome}: {halo} px de halo real")

    ys, xs = np.nonzero(alpha > 8)
    if ys.size:
        bbox = f"({xs.min()},{ys.min()})-({xs.max()},{ys.max()})"
    else:
        bbox = "vazio"
        falhas.append(f"{nome}: recorte vazio")

    print(
        f"{nome:30} {img.width:4}x{img.height:<4} transp={transparente:5.1f}% "
        f"borda={int(borda.max())} fundo={int(preso.sum()):4} halo={halo:3} bbox={bbox}"
    )
    return falhas


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("nomes", nargs="*", help="nomes sem .png (padrao: lote 2)")
    args = parser.parse_args()
    alvos = args.nomes or LOTE2
    falhas: list[str] = []
    for nome in alvos:
        falhas.extend(verificar(nome))
    print()
    if falhas:
        print("FALHAS:")
        for falha in falhas:
            print(" -", falha)
        return 1
    print(
        f"OK: {len(alvos)} recortes com alpha limpo, sem fundo preso e sem halo real."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
