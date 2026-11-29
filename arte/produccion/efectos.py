#!/usr/bin/env python3
"""Pinta los efectos de tinta y las piezas que dan vida al escenario.

    ./arte/produccion/efectos.py

tinta.png es un atlas de 4 x 4 casillas de 128 px, en blanco para teñirlo en el juego
(el orden lo usan view/ink_fx.gd y view/ambient.gd). Aparte: niebla, grulla y brillo. Unos segundos.
"""
import pathlib

import numpy as np

from taller import SS, Sheet, fbm, rng, smooth

OUT = pathlib.Path(__file__).resolve().parents[2] / "game/arte/efectos"
CELL = 128
WHITE = (255, 255, 255)


def grid(w, h):
    gy, gx = (np.mgrid[0:h * SS, 0:w * SS] + 0.5) / SS
    return gx, gy


def solid(s, alpha, color=WHITE):
    s._over(0, 0, color, np.clip(alpha, 0, 1))


def blob(w, h, cx, cy, rx, ry, wobble, seed, soft=1.2):
    """Mancha de contorno irregular."""
    gx, gy = grid(w, h)
    x, y = (gx - cx) / rx, (gy - cy) / ry
    d = np.hypot(x, y)
    a = np.arctan2(y, x)
    k = seed * 2.3
    rough = fbm(np.cos(a) * 2.0 + k, np.sin(a) * 2.0 + 3, 3) - 0.5
    fine = fbm(np.cos(a) * 9.0 + k, np.sin(a) * 9.0 + 5, 3) - 0.5
    edge = 1 + wobble * rough + wobble * 0.5 * fine
    px = soft / min(rx, ry)
    return smooth(edge + px, edge - px, d)


def drop(variant):
    """Gota que viaja hacia la derecha: cabeza redonda y cola que se afina."""
    s = Sheet(CELL, CELL)
    r = rng(f"gota{variant}")
    mid = CELL / 2
    head = (80 + r.uniform(-4, 4), mid + r.uniform(-3, 3))
    solid(s, blob(CELL, CELL, head[0], head[1], 30 - variant * 3, 25 - variant, 0.34, variant + 1) * 0.95)
    s.brush([(8 + variant * 9, mid + r.uniform(-14, 14)), (44, mid + r.uniform(-7, 7)), (head[0] - 4, head[1])],
            [1.0, 14 - variant * 2, 38 - variant * 4], WHITE, 0.9, 0.35, 0.0, seed=f"cola{variant}", ragged=1.5)
    for n in range(2 + variant):
        p = r.uniform([14, 28], [66, 100])
        solid(s, blob(CELL, CELL, p[0], p[1], r.uniform(2, 6), r.uniform(2, 5), 0.5, n + 9) * 0.7)
    return s


def splat(variant):
    """Salpicadura: centro cargado, lenguas desiguales y gotas sueltas."""
    s = Sheet(CELL, CELL)
    r = rng(f"salpica{variant}")
    c = np.array([CELL / 2, CELL / 2])
    squash = 0.62 if variant == 0 else 0.9
    solid(s, blob(CELL, CELL, c[0], c[1], 25, 25 * squash, 0.7, variant + 3) * 0.9)
    for n in range(9 + variant * 4):
        a = r.uniform(0, 6.283)
        d = np.array([np.cos(a), np.sin(a) * squash])
        reach = r.uniform(30, 56)
        s.brush([c + d * 14, c + d * reach * 0.72, c + d * reach], [r.uniform(6, 13), r.uniform(2, 5), 0.6],
                WHITE, r.uniform(0.55, 0.9), 0.05, 0.4, seed=f"s{variant}-{n}", ragged=1.6)
    for n in range(18):
        a = r.uniform(0, 6.283)
        reach = r.uniform(30, 60)
        p = c + np.array([np.cos(a), np.sin(a) * squash]) * reach
        rad = r.uniform(1.2, 4.6)
        solid(s, blob(CELL, CELL, p[0], p[1], rad, rad * r.uniform(0.7, 1.2), 0.4, n + 20) * r.uniform(0.5, 0.95))
    return s


def streak():
    """Trazo de pincel seco que se deshace hacia la izquierda."""
    s = Sheet(CELL, CELL)
    r = rng("trazo")
    # Tres hilos afilados por los dos extremos: ninguno toca el borde de la casilla.
    for n, (y, w, x0, x1) in enumerate([(64, 30, 8, 114), (42, 11, 30, 96), (89, 14, 20, 104), (29, 5, 56, 88)]):
        s.brush([(x1, y + r.uniform(-3, 3)), (x1 - 14, y + r.uniform(-4, 4)), ((x0 + x1) / 2, y + r.uniform(-6, 6)),
                 (x0, y + r.uniform(-5, 5))], [1.0, w, w * 0.65, 0.6], WHITE, 0.95 - n * 0.1, 0.2, 0.9,
                seed=f"v{n}", ragged=1.6)
    return s


def ring():
    """Círculo de un solo trazo, abierto y desigual."""
    s = Sheet(CELL, CELL)
    a = np.linspace(0.35, 6.15, 40)
    rad = 50 + np.sin(a * 2.3) * 2.2
    pts = np.stack([64 + np.cos(a) * rad, 64 + np.sin(a) * rad], 1)
    s.brush(pts, [4.0, 12.0, 9.0, 6.0, 1.0], WHITE, 0.95, 0.05, 0.75, seed="aro", ragged=1.6)
    return s


def petal():
    s = Sheet(CELL, CELL)
    s.brush([(22, 74), (58, 58), (92, 60), (108, 66)], [4.0, 52.0, 40.0, 3.0], WHITE, 0.95, seed="petalo",
            ragged=1.3, pool=0.5)
    s.brush([(30, 73), (66, 66), (96, 66)], [1.0, 4.0, 1.0], (205, 205, 205), 0.6, seed="nervio")
    return s


def leaf():
    s = Sheet(CELL, CELL)
    s.brush([(8, 70), (42, 58), (86, 62), (122, 78)], [2.0, 30.0, 19.0, 0.6], WHITE, 0.96, 0.0, 0.3, seed="hoja",
            ragged=1.0, pool=0.4)
    s.brush([(12, 70), (52, 63), (100, 70)], [2.0, 2.6, 0.6], (190, 190, 190), 0.55, seed="vena")
    return s


def flake():
    s = Sheet(CELL, CELL)
    solid(s, blob(CELL, CELL, 64, 64, 30, 28, 0.55, 31, 7.0) * 0.95)
    for n, (x, y, rad) in enumerate([(30, 44, 7), (98, 80, 6), (84, 30, 4)]):
        solid(s, blob(CELL, CELL, x, y, rad, rad, 0.5, 40 + n, 3.0) * 0.6)
    return s


def glow(side=CELL):
    s = Sheet(side, side)
    gx, gy = grid(side, side)
    d = np.hypot(gx - side / 2, gy - side / 2) / (side / 2)
    solid(s, smooth(1.0, 0.0, d) ** 1.8)
    return s


def smoke():
    """Jirón de vapor o de tinta diluida."""
    s = Sheet(CELL, CELL)
    gx, gy = grid(CELL, CELL)
    d = np.hypot(gx - 64, gy - 64) / 58
    n = fbm(gx / 22, gy / 22 + 9, 4)
    solid(s, smooth(1.0, 0.15, d + (n - 0.5) * 0.9) * (0.35 + 0.65 * smooth(0.3, 0.75, n)))
    return s


def mist():
    """Banda de bruma: jirones horizontales con los bordes deshechos."""
    w, h = 768, 192
    s = Sheet(w, h)
    gx, gy = grid(w, h)
    wisps = fbm(gx / 120, gy / 26 + 3, 5)
    ragged = (fbm(gx / 70 + 5, gy / 40, 4) - 0.5) * 0.7
    d = np.hypot((gx - w / 2) / (w * 0.49), (gy - h / 2) / (h * 0.47))
    solid(s, smooth(1.0, 0.2, d + ragged) * smooth(0.28, 0.72, wisps))
    return s


def crane():
    """Grulla vista de lejos a lo largo de un aleteo: una fila de 6 casillas de 192 x 128."""
    w, h = 192, 128
    poses = [(-42, -50), (-31, -37), (-17, -20), (-3, -2), (14, 20), (30, 44)]
    sheet = Sheet(w * len(poses), h)
    white, dark, red = (244, 240, 226), (46, 44, 52), (176, 58, 42)
    for frame, (lift, tip) in enumerate(poses):
        x = frame * w
        # El cuerpo no cambia de una postura a otra: solo las alas.
        body = [(x + 50, 76), (x + 84, 70), (x + 118, 66)]
        sheet.brush(body, [3.0, 22.0, 9.0], white, 0.98, seed="cuerpo")
        # Cuello largo tendido hacia delante y patas hacia atrás.
        sheet.brush([(x + 114, 66), (x + 140, 56), (x + 160, 52)], [8.0, 4.5, 4.0], white, 0.98, seed="cuello")
        sheet.brush([(x + 140, 56), (x + 158, 52)], [3.0, 3.0], dark, 0.8, seed="nuca")
        sheet.dab(x + 163, 51, 7.0, red, 0.95, 0.1, seed="corona", stretch=1.2)
        sheet.brush([(x + 166, 52), (x + 182, 55)], [3.4, 0.6], dark, 0.95, seed="pico")
        for k, dy in enumerate((0, 6)):
            sheet.brush([(x + 58, 78 + dy * 0.5), (x + 28, 84 + dy), (x + 6, 86 + dy)], [2.2, 1.8, 0.8], dark, 0.85,
                        seed=f"pata{k}")
        for side, (dx, alpha) in enumerate(((-12, 0.62), (4, 0.97))):
            root = (x + 90 + dx, 68)
            mid = (x + 72 + dx, 68 + lift * 0.72)
            end = (x + 38 + dx * 2, 68 + tip)
            sheet.brush([root, mid, end], [20.0, 17.0, 3.0], white, alpha, 0.0, 0.25, seed=f"ala{side}")
            for k in range(4):
                a = (mid[0] - k * 7, mid[1] + (tip - lift * 0.72) * k * 0.12)
                sheet.brush([a, (end[0] - 8 + k * 3, end[1] + k * 7)], [6.0, 0.6], dark, alpha, 0.05, 0.4,
                            seed=f"pluma{side}{k}")
        sheet.brush([(x + 54, 76), (x + 36, 74)], [9.0, 1.0], dark, 0.9, 0.1, 0.5, seed="cola")
    return sheet


def main():
    atlas = Sheet(CELL * 4, CELL * 4)
    cells = [drop(0), drop(1), drop(2), splat(0), splat(1), streak(), ring(), petal(), leaf(), flake(), glow(), smoke()]
    for i, cell in enumerate(cells):
        atlas.put(cell, (i % 4) * CELL, (i // 4) * CELL)
    OUT.mkdir(parents=True, exist_ok=True)
    atlas.save(OUT / "tinta.png")
    mist().save(OUT / "niebla.png")
    crane().save(OUT / "grulla.png")
    glow(256).save(OUT / "brillo.png")
    for f in sorted(OUT.glob("*.png")):
        print(f.name, f.stat().st_size)


if __name__ == "__main__":
    main()
