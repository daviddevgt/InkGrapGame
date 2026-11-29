#!/usr/bin/env python3
"""Piezas de la interfaz pintadas a mano: botones, hojas, marcas y deslizadores.

    ./arte/produccion/interfaz.py

Las piezas anchas se estiran por el centro (nueve zonas): los márgenes que usa
`game/app/ui.gd` son los de cada una.
"""
import pathlib

import numpy as np

from taller import BERMELLON, PAPEL, TINTA, Sheet, rng

OUT = pathlib.Path(__file__).resolve().parents[2] / "game/arte/interfaz"
PAPEL_CLARO = (244, 235, 208)
PAPEL_HONDO = (222, 203, 160)
BERMELLON_HONDO = (136, 41, 30)


def _edge(r, a, b, count, wobble):
    """Puntos a lo largo de un lado, con el pulso de la mano."""
    t = np.linspace(0, 1, count)[:, None]
    line = np.asarray(a, float) + (np.asarray(b, float) - a) * t
    line[1:-1] += r.uniform(-wobble, wobble, (count - 2, 2))
    return [tuple(p) for p in line]


def _slab(r, w, h, inset, wobble=1.6):
    x0, y0, x1, y1 = inset, inset, w - inset, h - inset
    return (_edge(r, (x0 + 3, y0), (x1 - 2, y0 + 1), 9, wobble) + _edge(r, (x1, y0 + 4), (x1 - 1, y1 - 3), 5, wobble)
            + _edge(r, (x1 - 3, y1), (x0 + 2, y1 - 1), 9, wobble) + _edge(r, (x0, y1 - 4), (x0 + 1, y0 + 3), 5, wobble))


def _border(s, r, w, h, inset, color, width, opacity, name):
    """Cuatro pinceladas que se cruzan un poco en las esquinas, como un marco a mano."""
    x0, y0, x1, y1 = inset, inset, w - inset, h - inset
    sides = [((x0 - 3, y0 + 1), (x1 + 2, y0)), ((x1, y0 - 3), (x1 - 1, y1 + 3)),
             ((x1 + 3, y1), (x0 - 2, y1 - 1)), ((x0 + 1, y1 + 3), (x0, y0 - 2))]
    for n, (a, b) in enumerate(sides):
        long = np.hypot(b[0] - a[0], b[1] - a[1])
        pts = _edge(r, a, b, max(int(long / 60) + 2, 4), 1.3)
        heavy = 1.35 if n >= 1 and n <= 2 else 1.0
        s.brush(pts, [width * 0.5, width * 1.25 * heavy, width * 0.8, width * heavy, width * 0.35], color, opacity,
                0.02, 0.42, seed=f"{name}{n}", ragged=1.25)


def button(name, fill, fill_alpha, ink, ink_alpha, width, w=360, h=104):
    r = rng(name)
    s = Sheet(w, h)
    s.wash(_slab(r, w, h, 8), fill, fill_alpha, fill_alpha * 0.94, edge=0.18, grain=0.16, soft=0.8, seed=name)
    _border(s, r, w, h, 9, ink, width, ink_alpha, name)
    s.save(OUT / (name + ".png"))


def focus_frame(name="marco_foco", w=360, h=104):
    """Marco bermellón para lo que no cambia de fondo al elegirlo."""
    r = rng(name)
    s = Sheet(w, h)
    _border(s, r, w, h, 6, BERMELLON, 6.4, 1.0, name)
    s.save(OUT / (name + ".png"))


def sheet_panel(name="hoja", w=360, h=300):
    """Hoja suelta sobre la que se escriben los menús."""
    r = rng(name)
    s = Sheet(w, h)
    # Sombra bajo la hoja.
    s.wash(_slab(r, w, h, 7, 2.2), TINTA, 0.16, 0.16, edge=0.0, grain=0.1, soft=4.0, seed=name + "s")
    s.wash(_slab(r, w, h, 10, 2.4), PAPEL_CLARO, 0.95, 0.95, edge=0.1, grain=0.08, soft=0.6, seed=name)
    _border(s, r, w, h, 17, TINTA, 4.2, 0.8, name)
    s.save(OUT / (name + ".png"))


def veil(name="velo", w=320, h=64):
    """Mancha de papel claro para leer sobre el paisaje."""
    r = rng(name)
    s = Sheet(w, h)
    s.brush([(18, h / 2 + 2), (w * 0.3, h / 2 - 1), (w * 0.7, h / 2 + 1), (w - 18, h / 2 - 2)],
            [h * 0.4, h * 0.86, h * 0.8, h * 0.36], PAPEL_CLARO, 0.86, 0.0, 0.35, seed=name, ragged=1.6, pool=0.0)
    s.save(OUT / (name + ".png"))


def disc(name, fill, ink, size=224):
    """Botón redondo: disco de papel y un círculo de un solo trazo."""
    r = rng(name)
    s = Sheet(size, size)
    c, rad = size / 2, size * 0.40
    around = np.linspace(0, 2 * np.pi, 28)
    s.wash([(c + np.cos(a) * rad * r.uniform(0.98, 1.02), c + np.sin(a) * rad * r.uniform(0.98, 1.02)) for a in around],
           fill, 0.86, 0.86, edge=0.2, grain=0.14, soft=0.8, seed=name)
    a = np.radians(np.linspace(112, 112 + 347, 16))
    radius = rad * (1.0 + np.linspace(-0.015, 0.035, len(a)))
    pts = np.stack([c + np.cos(a) * radius, c + np.sin(a) * radius], 1)
    w = size * 0.062
    s.brush(pts, [w * 0.55, w * 1.2, w, w * 1.1, w * 0.7, w * 0.18], ink, 0.94, 0.02, 0.66, seed=name + "a", ragged=1.2)
    s.save(OUT / (name + ".png"))


def icon(name, strokes, color, size=224):
    s = Sheet(size, size)
    for n, pts in enumerate(strokes):
        w = size * 0.085
        s.brush([(x * size, y * size) for x, y in pts], [w * 0.75, w * 1.2, w * 0.62], color, 1.0, 0.0, 0.3,
                seed=f"{name}{n}", ragged=1.1, pool=0.0)
    s.save(OUT / (name + ".png"))


def check(name, chosen, size=52):
    r = rng(name)
    s = Sheet(size, size)
    s.wash(_slab(r, size, size, 7, 1.0), BERMELLON if chosen else PAPEL_CLARO, 0.95, 0.95, edge=0.2, grain=0.2,
           soft=0.6, seed=name)
    _border(s, r, size, size, 8, TINTA, 3.6, 0.9, name)
    if chosen:
        s.brush([(13, 27), (19, 33), (23, 39)], [4, 8, 6], PAPEL, 1.0, seed=name + "a", pool=0.0)
        s.brush([(22, 39), (31, 25), (42, 12)], [7, 6, 1.5], PAPEL, 1.0, 0.0, 0.3, seed=name + "b", pool=0.0)
    s.save(OUT / (name + ".png"))


def rail(name, color, opacity, thick, w=240, h=28):
    s = Sheet(w, h)
    s.brush([(5, h / 2 + 1), (w * 0.35, h / 2 - 1), (w * 0.7, h / 2 + 0.5), (w - 5, h / 2)],
            [thick * 0.7, thick, thick * 0.92, thick * 0.6], color, opacity, 0.0, 0.3, seed=name, ragged=1.1)
    s.save(OUT / (name + ".png"))


def knob(name, color, size=52):
    r = rng(name)
    s = Sheet(size, size)
    c = size / 2
    around = np.linspace(0, 2 * np.pi, 18)
    s.wash([(c + np.cos(a) * 19 * r.uniform(0.93, 1.05), c + np.sin(a) * 19 * r.uniform(0.93, 1.05)) for a in around],
           color, 0.98, 0.98, edge=0.3, grain=0.22, soft=0.5, seed=name)
    a = np.radians(np.linspace(-60, 285, 12))
    s.brush(np.stack([c + np.cos(a) * 20, c + np.sin(a) * 20], 1), [2.5, 5.5, 3.5, 1.2], TINTA, 0.95, 0.0, 0.4,
            seed=name + "a")
    s.save(OUT / (name + ".png"))


def paint():
    button("boton", PAPEL_CLARO, 0.9, TINTA, 0.86, 4.6)
    button("boton_foco", BERMELLON, 0.96, TINTA, 0.92, 5.4)
    button("boton_pulsado", BERMELLON_HONDO, 0.98, TINTA, 1.0, 6.4)
    button("boton_cerrado", PAPEL_HONDO, 0.62, TINTA, 0.3, 3.4)
    focus_frame()
    sheet_panel()
    veil()
    disc("redondo", PAPEL_CLARO, TINTA)
    disc("redondo_pulsado", BERMELLON, TINTA)
    for suffix, color in [("", TINTA), ("_claro", PAPEL)]:
        icon("pausa" + suffix, [[(0.41, 0.33), (0.405, 0.5), (0.39, 0.67)], [(0.61, 0.33), (0.605, 0.5), (0.59, 0.67)]],
             color)
        icon("mas" + suffix, [[(0.31, 0.51), (0.5, 0.49), (0.70, 0.49)], [(0.515, 0.30), (0.50, 0.5), (0.49, 0.70)]],
             color)
        icon("menos" + suffix, [[(0.31, 0.51), (0.5, 0.49), (0.70, 0.49)]], color)
    check("marca_no", False)
    check("marca_si", True)
    rail("riel", TINTA, 0.55, 9)
    rail("riel_lleno", BERMELLON, 0.95, 13)
    knob("sello", PAPEL_CLARO)
    knob("sello_foco", BERMELLON)
    print("pintada: interfaz,", len(list(OUT.glob("*.png"))), "piezas")


if __name__ == "__main__":
    paint()
