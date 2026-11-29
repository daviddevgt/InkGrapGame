#!/usr/bin/env python3
"""Gráfico destacado de la tienda (1024 x 500), compuesto con la portada y el título.

    ./arte/produccion/tienda.py
"""
import pathlib

import numpy as np
from PIL import Image

from taller import fbm

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "game/arte"
OUT = ROOT / "tienda/graficos"


def feature():
    w, h = 1024, 500
    gy, gx = np.mgrid[0:h, 0:w].astype(float)
    # El mismo papel cálido del juego, con sus manchas.
    paper = np.empty((h, w, 3))
    paper[:] = (233, 217, 183)
    for color, field, amount in [((218, 193, 147), fbm(gx / 260, gy / 260, 4), 0.55),
                                 ((243, 235, 211), fbm(gx / 125 + 40, gy / 125, 4), 0.5)]:
        k = np.clip((field - 0.42) / 0.38, 0, 1)[..., None] * amount
        paper = paper * (1 - k) + np.array(color) * k
    sheet = Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8)).convert("RGBA")
    cover = Image.open(ART / "portada.png").convert("RGBA")
    crop = cover.crop((250, 0, 250 + int(800 * w / h), 800)).resize((w, h), Image.LANCZOS)
    sheet.alpha_composite(crop)
    title = Image.open(ART / "titulo.png").convert("RGBA")
    wide = 570
    title = title.resize((wide, round(title.height * wide / title.width)), Image.LANCZOS)
    sheet.alpha_composite(title, (34, 44))
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT / "grafico-destacado.png", optimize=True)


if __name__ == "__main__":
    feature()
