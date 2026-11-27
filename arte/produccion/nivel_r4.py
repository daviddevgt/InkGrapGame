"""r4-01 · El bosque de bambú: matas desiguales, luz entre cañas y claros para leer."""
import numpy as np

import comun as C
import laminas as L
from taller import spline

PAL = dict(OCHRE=(138, 134, 88), SIENNA=(112, 106, 72), STONE=(104, 122, 98), PINE=(50, 90, 54))
OLD = (74, 104, 62)
YOUNG = (122, 148, 84)
DARK = (38, 66, 46)
ROCK = [(108, 124, 100), (140, 128, 92)]


def leaves(pl, r, name, at, size, color, opacity, hang=1.0):
    """Racimo de hojas en pinceladas lanceoladas que caen, como en la pintura de bambú."""
    n = int(r.integers(3, 7))
    base = r.uniform(0.15, 0.9) * np.pi * 0.5
    side = 1.0 if r.random() < 0.5 else -1.0
    for k in range(n):
        a = np.pi / 2 - side * (base + (k - n / 2) * r.uniform(0.28, 0.55)) * hang
        ln = size * r.uniform(0.65, 1.15)
        d = np.array([np.cos(a), np.sin(a)])
        nrm = np.array([-d[1], d[0]]) * r.uniform(-0.12, 0.12) * ln
        root = at + r.normal(0, size * 0.08, 2)
        pl.brush([root, root + d * ln * 0.38 + nrm, root + d * ln], [1.2, ln * r.uniform(0.14, 0.21), 0.3],
                 L.mix(color, L.ROCK_INK, r.uniform(0.0, 0.35)), opacity * r.uniform(0.7, 1.0), 0.05, 0.3,
                 seed=f"{name}{k}", ragged=0.9)


def culm(sc, pl, name, foot, height, lean, bend, width, color, opacity, mature=True, crown=True, avoid=True):
    """Caña por entrenudos. Se detiene antes de invadir un claro jugable."""
    r = sc.r(name)
    foot = np.asarray(foot, float)
    steps = 26
    t = np.linspace(0, 1, steps)
    path = foot + np.stack([lean * height * t + bend * height * t ** 2.2, -height * t], 1)
    if avoid:
        stop = next((i for i in range(2, steps) if not sc.free(path[i], width + 12, 30)), steps)
        if stop < 6:
            return
        path = path[:stop]
    length = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    at, k = 0.0, 0
    nodes = []
    while at < length[-1] - 30:
        seg = (r.uniform(120, 230) if mature else r.uniform(80, 130)) * (0.6 + 0.8 * min(at / height + 0.15, 0.6))
        end = min(at + seg, length[-1])
        pick = np.linspace(at + 4, end - 4, 4)
        part = np.stack([np.interp(pick, length, path[:, 0]), np.interp(pick, length, path[:, 1])], 1)
        w = width * (1 - 0.5 * at / height)
        pl.brush(part, [w * 1.08, w * 0.9, w * 0.9, w * 1.06], color, opacity, 0.12 if mature else 0.0, 0.3,
                 seed=f"{name}{k}", ragged=0.9)
        if mature:   # filo en sombra
            pl.brush(part + [w * 0.3, 0], [w * 0.22] * 4, L.mix(color, L.ROCK_INK, 0.45), opacity * 0.7, 0.35, 0.7,
                     seed=f"{name}s{k}")
        p = part[-1] + [0, -2]
        pl.brush([p + [-w * 0.85, -2], p + [0, 3], p + [w * 0.85, -3]], [1.0, w * 0.32 + 1.5, 1.0],
                 L.mix(color, L.ROCK_INK, 0.55), min(opacity + 0.12, 0.9), seed=f"{name}n{k}")
        nodes.append((p, at / max(length[-1], 1)))
        at, k = end + 3, k + 1
    for j, (p, f) in enumerate(nodes):
        if f < (0.35 if mature else 0.2) or r.random() > (0.6 if mature else 0.4):
            continue
        side = 1.0 if r.random() < 0.5 else -1.0
        tip = p + [side * r.uniform(50, 150), -r.uniform(10, 90)]
        if avoid and not sc.free(tip, 45, 40):
            continue
        pl.brush([p, p + (tip - p) * 0.5 + [0, -r.uniform(6, 24)], tip], [width * 0.18, width * 0.12, 0.8],
                 color, opacity, seed=f"{name}b{j}")
        leaves(pl, r, f"{name}h{j}", tip, r.uniform(56, 105) if mature else r.uniform(40, 68), color, opacity + 0.1)
        if r.random() < 0.5:
            leaves(pl, r, f"{name}i{j}", p + (tip - p) * 0.55, r.uniform(40, 70), color, opacity)
    if crown and len(path) == steps:
        tip = path[-1]
        for j in range(int(r.integers(3, 6))):
            leaves(pl, r, f"{name}c{j}", tip + r.normal(0, [60, 45]), r.uniform(60, 100), color, opacity + 0.08)


def grove(sc, pl, name, x, base, spread, count, tall, color, opacity, width, mature_share=0.55, avoid=True):
    """Mata: cañas que nacen juntas, con edades, alturas e inclinaciones distintas."""
    r = sc.r(name)
    centre = r.uniform(-0.05, 0.05)
    for k in range(count):
        offset = r.normal(0, spread * 0.45)
        mature = r.random() < mature_share
        h = tall * (r.uniform(0.7, 1.15) if mature else r.uniform(0.3, 0.7))
        culm(sc, pl, f"{name}-{k}", [x + offset, base + r.uniform(-30, 40)], h,
             centre + offset / max(spread, 1) * r.uniform(0.04, 0.16), r.normal(0, 0.07),
             width * (r.uniform(0.8, 1.35) if mature else r.uniform(0.4, 0.65)), color if mature else YOUNG,
             opacity * r.uniform(0.75, 1.1), mature, True, avoid)


def far(sc):
    r = sc.r("lejos")
    hills = [(500, 330, 1900, 1400), (1900, 620, 2000, 1100), (2750, 180, 2100, 900), (3750, 90, 1700, 800),
             (4650, 40, 1800, 1000), (5400, 420, 2100, 1100), (1150, 800, 2100, 900), (3350, 900, 2200, 1300)]
    for k, (x, top, base, width) in enumerate(hills):
        poly = C.peak(r, x, top, base, width, r.uniform(-0.1, 0.1), 4, 0.36)
        C.mountain(sc, f"loma{k}", poly, [(124, 142, 122), (156, 150, 118)], 0.09 + 0.02 * (k % 3), "hemp",
                   far=True, melt=(top + (base - top) * 0.4, base), detail=0.6, moss=(122, 144, 112))
    C.mist_band(sc, 1500, 0.65, True, 180, 1)
    # Bambusales en aguada: manchas de cañas finas, sin detalle.
    for k, (x, base, tall, n) in enumerate([(250, 2000, 1250, 16), (1500, 1850, 900, 12), (2300, 2050, 1400, 15),
                                            (3200, 1780, 850, 10), (4000, 2100, 1150, 14), (5200, 1950, 1300, 18)]):
        grove(sc, sc.far, f"velo{k}", x, base, 420, n, tall, (112, 140, 108), 0.30, 15, 0.5, False)
    C.mist_band(sc, 1780, 0.6, True, 150, 2)


def near(sc):
    pl = sc.near
    moss = L.mix(L.PINE, L.ROCK_INK, 0.2)
    h = sc.h
    # Matas del plano medio: agrupadas, con vacíos amplios entre ellas.
    mid = [(250, 1.05, 190, 8, 1500), (640, 1.0, 90, 3, 600), (1660, 1.0, 170, 6, 1000), (2230, 1.02, 80, 3, 1800),
           (2900, 1.0, 140, 5, 1900), (3470, 1.04, 100, 4, 700), (3980, 1.0, 220, 7, 520), (4720, 1.02, 90, 3, 700),
           (5330, 1.03, 200, 9, 1750)]
    for k, (x, base, spread, n, tall) in enumerate(mid):
        grove(sc, pl, f"mata{k}", x, h * base - 60, spread, n, tall, OLD, 0.46, 24)
    C.mist_band(sc, h - 330, 0.55, False, 150, 3)
    # Peñas musgosas de las que nace cada repisa: bajan hasta la niebla del suelo.
    for n, (i, d, pts) in enumerate(sc.of("repisa")):
        top = sc.under(i)
        base = top[:, 1].max()
        depth = max(h - base + 40, 520)
        poly = C.spur(sc.r(f"pena{i}"), top, depth, 90 + 55 * (n % 3), (-1) ** n * 70, 5)
        C.mountain(sc, f"pena{i}", poly, ROCK, 0.46, "axe" if n % 3 == 0 else "hemp",
                   melt=(base + depth * 0.5, base + depth), jag=17, moss=moss, detail=1.2)
        C.tufts(sc, pl, f"penah{i}", [top[0] + [-8, 24], top[-1] + [10, 24]], moss, 1.2)
        for k, side in enumerate((-1, 1)):
            foot = (top[0] if side < 0 else top[-1]) + [side * 80, min(depth * 0.6, 420)]
            grove(sc, pl, f"brote{i}-{k}", foot[0], foot[1], 55, 3, 300, DARK, 0.5, 13, 0.2)
    # Cañas dobladas que sostienen las ramas pisables.
    for n, (i, d, pts) in enumerate(sc.of("rama")):
        under = sc.under(i, -6)
        r = sc.r(f"arco{i}")
        side = -1.0 if n % 2 == 0 else 1.0
        end, other = (under[0], under[-1]) if side < 0 else (under[-1], under[0])
        foot = np.array([end[0] + side * 200, min(end[1] + 720, h + 20)])
        path = [foot, foot + (end - foot) * 0.42 + [side * 70, 0], end + [side * 45, 120], end + [0, 4],
                under[len(under) // 2] + [0, 8], other + [0, 8]]
        # La caña, por entrenudos: sigue la curva y marca cada nudo.
        line, _ = spline(np.array(path), 6.0)
        run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
        at, k = 0.0, 0
        while at < run[-1] - 8:
            seg = min(r.uniform(95, 165) * (1 - 0.5 * at / run[-1]), run[-1] - at)
            pick = np.linspace(at + 3, at + max(seg - 3, 4), 5)
            part = np.stack([np.interp(pick, run, line[:, 0]), np.interp(pick, run, line[:, 1])], 1)
            w = 36 * (1 - 0.9 * at / run[-1]) + 2
            pl.brush(part, [w * 1.08, w * 0.9, w * 0.9, w * 0.9, w * 1.05], OLD, 0.74, 0.08, 0.3,
                     seed=f"{sc.id}-arco{i}-{k}", ragged=0.9)
            pl.brush(part + [side * w * 0.26, 2], [w * 0.2] * 5, DARK, 0.6, 0.35, 0.7, seed=f"{sc.id}-arcos{i}-{k}")
            p = part[-1]
            pl.brush([p + [-w * 0.8, 1], p + [0, 5], p + [w * 0.8, -1]], [1.0, w * 0.34 + 1.5, 1.0], DARK, 0.8,
                     seed=f"{sc.id}-an{i}-{k}")
            at, k = at + seg + 2, k + 1
        grove(sc, pl, f"cepa{i}", foot[0], foot[1] + 40, 70, 4, 420, DARK, 0.5, 15, 0.3)
        for k, u in enumerate([2, 7, 12, 17, 22]):
            p = under[u] + [0, 10]
            tip = p + [r.uniform(-30, 30), r.uniform(34, 84)]
            pl.brush([p, (p + tip) / 2 + [10, 0], tip], [4.0, 2.5, 0.6], OLD, 0.6, seed=f"{sc.id}-r{i}{k}")
            leaves(pl, r, f"{sc.id}-arcoh{i}{k}", tip, r.uniform(48, 84), OLD, 0.66, 0.8)
    # Rocas bajas del suelo con brotes.
    for k, (x, rx, ry) in enumerate([(120, 330, 230), (1250, 240, 120), (2480, 300, 150), (3300, 200, 100),
                                     (5050, 260, 140), (5540, 300, 230)]):
        y = h - 60
        out = C.mountain(sc, f"suelo{k}", C.boulder(sc.r(f"suelo{k}"), (x, y), rx, ry), [(86, 104, 84), (118, 106, 76)],
                         0.52, "dots", melt=(y + 20, y + 130), jag=14, moss=moss)
        C.tufts(sc, pl, f"sueloh{k}", C.on_ridge(sc, out, 6, f"s{k}", (0, 0.5)), moss, 1.5)
    # Primer plano: cañas gruesas y oscuras que enmarcan los extremos.
    for k, (x, lean, width) in enumerate([(70, 0.035, 54), (190, -0.02, 34), (380, 0.06, 24), (5420, -0.05, 30),
                                          (5530, 0.015, 58), (2160, -0.04, 30)]):
        culm(sc, pl, f"marco{k}", [x, h + 60], h * (1.12 if k != 5 else 0.45), lean, (-1) ** k * 0.03, width,
             DARK, 0.72, True, False)
    # Ramas que cuelgan desde fuera del manuscrito.
    r = sc.r("cielo")
    for k, (x, n) in enumerate([(520, 8), (2350, 5), (5250, 7)]):
        for j in range(n):
            tip = np.array([x + r.normal(0, 190), r.uniform(20, 430) * r.uniform(0.35, 1.0)])
            if sc.free(tip, 90, 60):
                pl.brush([[tip[0] + r.uniform(-90, 90), -20], (tip + [0, 0]) * [1, 0.5], tip], [7.0, 4.0, 1.0], DARK,
                         0.5, seed=f"{sc.id}-cielo{k}{j}")
                leaves(pl, r, f"{sc.id}-cieloh{k}{j}", tip, r.uniform(70, 120), DARK, 0.6)
    for k, (x, y, rx, ry) in enumerate([(1000, 1750, 560, 150), (2850, 1850, 700, 170), (4500, 1980, 600, 140),
                                        (2200, 600, 420, 110), (4900, 1650, 380, 100)]):
        C.clear(pl, (x, y), rx, ry, 0.6, 40 + k)
