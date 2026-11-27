"""Arquitectura dibujada a mano: tejados, columnas, tableros, barandillas y faroles."""
import numpy as np

import laminas as L
from comun import halo, mix
from taller import BERMELLON, SS

WOOD = (128, 82, 52)


def line(pl, a, b, w, color, opacity, seed, sag=0.0, dry=0.15):
    """Un madero: pincelada casi recta, con pulso."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    n = np.array([a[1] - b[1], b[0] - a[0]]) / max(np.linalg.norm(b - a), 1e-6)
    wob = ((hash(str(seed)) % 7) - 3) * 0.9
    pl.brush([a, a + (b - a) * 0.5 + n * wob + [0, sag], b], [w * 0.8, w, w * 0.7], color, opacity, 0.05, dry + 0.2,
             seed=seed, ragged=1.4)


def roof(sc, pl, name, d, tile, columns=360.0, ridge=150.0):
    """Tejado sobre un trazo de alero: faldón de tejas, aleros alzados, cumbrera y columnas."""
    name = f"{sc.id}-{name}"
    pts = L.stroke_points(d)
    if pts[0, 0] > pts[-1, 0]:
        pts = pts[::-1]
    left, right, mid = pts[0], pts[-1], pts[len(pts) // 2]
    w = right[0] - left[0]
    crown = mid[1] - ridge
    eaves = [left + [-78, -52], left + [-20, -30], pts[len(pts) // 4] + [0, -26], mid + [0, -30],
             pts[3 * len(pts) // 4] + [0, -26], right + [20, -30], right + [78, -52]]
    shape = np.array(eaves + [right + [-w * 0.10, -ridge * 0.62], [mid[0] + w * 0.27, crown],
                              [mid[0] - w * 0.27, crown], left + [w * 0.10, -ridge * 0.62]])
    pl.mass(name, shape, [tile, mix(tile, L.HAZE, 0.35)], edge=0.72, core=0.42, reach=40, jag=2.0, cut=1.0)
    if pl is sc.near:
        sc.occlude(shape)
    for k in range(-10, 11):
        t = k / 10.6
        a = [mid[0] + t * w * 0.27, crown + 8]
        c = [mid[0] + t * (w * 0.5 + 50), mid[1] - 44 + abs(t) ** 3 * 8]
        pl.brush([a, [(a[0] + c[0]) / 2 - t * 14, (a[1] + c[1]) / 2 + 10], c], [2.0, 4.6, 2.0], L.ROCK_INK, 0.5,
                 0.1, 0.45, seed=f"{name}teja{k}")
        pl.dab([c[0], c[1] + 4], 7.0, L.ROCK_INK, 0.55, 1.57, seed=f"{name}boca{k}", stretch=1.1)
    pl.brush(eaves, [2.0, 7.0, 10.0, 9.0, 10.0, 7.0, 2.0], L.ROCK_INK, 0.62, 0.05, 0.3, seed=name + "alero")
    for side in (-1.0, 1.0):
        end = mid[0] + side * w * 0.27
        pl.brush([[mid[0], crown + 2], [end, crown - 4], [end + side * 26, crown - 30]], [13.0, 11.0, 1.0],
                 L.ROCK_INK, 0.7, seed=f"{name}cumbre{side}")
        pl.brush([[end, crown], [mid[0] + side * w * 0.44, mid[1] - ridge * 0.5],
                  [mid[0] + side * (w * 0.5 + 74), mid[1] - 60]], [5.0, 7.0, 1.0], L.ROCK_INK, 0.6,
                 seed=f"{name}lima{side}")
    pl.brush([[mid[0], crown - 2], [mid[0], crown - 52]], [13.0, 1.0], L.ROCK_INK, 0.65, seed=name + "pomo")
    if columns > 0:
        base = max(left[1], right[1]) + columns
        for k, x in enumerate([left[0] + 18, right[0] - 18]):
            top = (left if k == 0 else right)[1] + 16
            line(pl, [x, top], [x - 3, base], 15.0, mix(L.CINNABAR, L.ROCK_INK, 0.3), 0.55, f"{name}col{k}")
            pl.brush([[x - 26, top + 14], [x, top + 40], [x + 26, top + 14]], [4.0, 7.0, 4.0], L.ROCK_INK, 0.4,
                     seed=f"{name}capitel{k}")
        for k, f in enumerate([0.55, 0.78]):
            y = left[1] + columns * f
            line(pl, [left[0] + 4, y], [right[0] - 4, y + right[1] - left[1]], 8.0,
                 mix(L.CINNABAR, L.ROCK_INK, 0.35), 0.4, f"{name}riostra{k}")


def deck(sc, pl, name, d, wood=WOOD, rail=52.0):
    """Tablero y costado de un puente o galería, todo por debajo del trazo pisable."""
    name = f"{sc.id}-{name}"
    pts = L.stroke_points(d)
    if pts[0, 0] > pts[-1, 0]:
        pts = pts[::-1]
    top = pts + np.stack([np.zeros(len(pts)), L.half_widths(d) + 6], 1)
    low = top + [0, rail]
    dark = mix(wood, L.ROCK_INK, 0.45)
    pl.brush(top[::2], [13.0] * len(top[::2]), wood, 0.8, 0.05, 0.25, seed=name + "viga", ragged=1.3)
    pl.brush(low[::2] + [0, 0], [8.0] * len(low[::2]), dark, 0.62, 0.1, 0.35, seed=name + "baranda", ragged=1.3)
    for i in range(1, len(top), 3):
        line(pl, top[i] + [0, -2], low[i] + [0, 12], 6.5, dark, 0.65, f"{name}poste{i}")
    for i in range(1, len(top) - 3, 3):
        line(pl, top[i] + [4, 10], low[i + 3] + [-4, -8], 2.6, dark, 0.4, f"{name}aspa{i}")
        line(pl, low[i] + [4, -8], top[i + 3] + [-4, 10], 2.6, dark, 0.4, f"{name}aspb{i}")
    for i in range(0, len(top), 2):
        pl.brush([top[i] + [-2, -4], top[i] + [3, 12]], [4.0, 2.0], L.ROCK_INK, 0.4, seed=f"{name}tabla{i}")
    for p in (top[0], top[-1]):
        pl.dab(p + [0, 4], 17.0, L.ROCK_INK, 0.55, 0.0, seed=f"{name}cabeza{int(p[0])}", stretch=1.2)
    return top, low


def lantern(sc, pl, name, c, size, post=0.0, cord=0.0):
    """Farol de papel: tapa vuelta, costillas, cuerpo bermellón, borla y poste o cuerda."""
    name = f"{sc.id}-{name}"
    x, y = c
    wood = mix(L.UMBER, L.ROCK_INK, 0.55)
    halo(pl, c, size * 4.6, (232, 158, 62), 0.5)
    if post > 0:
        arm = [x + size * 1.9, y - size * 2.0]
        line(pl, [arm[0], y - size * 2.2], [arm[0] + 8, y + post], size * 0.26, wood, 0.8, name + "poste")
        pl.brush([arm, [x + size * 0.7, y - size * 2.25], [x, y - size * 1.85]],
                 [size * 0.22, size * 0.16, 2.0], wood, 0.85, seed=name + "brazo")
        pl.brush([[x, y - size * 1.9], [x, y - size * 1.25]], [3.0, 3.0], wood, 0.85, seed=name + "anilla")
    else:
        pl.brush([[x - 4, y - size * 1.25 - cord], [x + 5, y - size * 1.25 - cord * 0.5], [x, y - size * 1.25]],
                 [2.4, 3.0, 3.0], wood, 0.7, seed=name + "cuerda")
    a = np.linspace(0, 2 * np.pi, 40)
    body = np.stack([x + np.cos(a) * size * 0.95, y + np.clip(np.sin(a) * size * 1.18, -size, size)], 1)
    pl.mass(name + "cuerpo", body, [(196, 62, 34), (214, 96, 38)], edge=0.97, core=0.86, reach=size * 0.5, jag=1.0,
            cut=1.0, grain=0.25)
    if pl is sc.near:
        sc.occlude(body)
    halo(pl, (x, y + size * 0.1), size * 0.75, (252, 214, 128), 0.75)
    for k in (-0.8, -0.42, 0.0, 0.42, 0.8):
        pl.brush([[x + k * size * 0.55, y - size], [x + k * size * 1.08, y], [x + k * size * 0.55, y + size]],
                 [1.5, size * 0.08, 1.5], (118, 34, 24), 0.62, seed=f"{name}costilla{k}")
    for dy, wide in ((-1.0, 0.72), (1.0, 0.62)):
        pl.brush([[x - size * wide, y + dy * size], [x, y + dy * size * 1.05], [x + size * wide, y + dy * size]],
                 [size * 0.2, size * 0.28, size * 0.2], wood, 0.95, seed=f"{name}aro{dy}")
    pl.brush([[x - size, y - size * 1.12], [x - size * 0.4, y - size * 1.28], [x, y - size * 1.36],
              [x + size * 0.4, y - size * 1.28], [x + size, y - size * 1.12]],
             [1.5, size * 0.18, size * 0.3, size * 0.18, 1.5], wood, 0.9, seed=name + "tapa")
    for k in (-0.22, 0.0, 0.22):
        pl.brush([[x + k * size * 0.3, y + size * 1.05], [x + k * size, y + size * 1.55],
                  [x + k * size * 1.5, y + size * 2.05]], [size * 0.12, size * 0.1, 0.6], (176, 52, 36), 0.85,
                 0.2, 0.7, seed=f"{name}borla{k}")
