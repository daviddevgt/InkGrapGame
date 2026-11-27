"""r3-01 · La garganta de seda: dos paredes que se cierran, agua que cae y roca húmeda."""
import numpy as np
from scipy import ndimage

import comun as C
import laminas as L
from taller import SS, fbm, smooth

PAL = dict(OCHRE=(84, 118, 138), SIENNA=(60, 94, 126), STONE=(80, 106, 118), PINE=(40, 80, 72))
DEEP = [(54, 88, 122), (72, 112, 106)]
BLUE = [(68, 112, 148), (92, 128, 120)]
PALE = [(104, 136, 162), (132, 150, 146)]
INK = (30, 46, 60)
FOAM = (244, 238, 218)


def waterfall(sc, name, path, far=False):
    """Cascada quebrada en saltos. path: [(x, y, medio ancho)]. El agua es papel en reserva
    entre dos filos de roca mojada; en cada salto rompe en espuma y abajo forma poza."""
    pl = sc.far if far else sc.near
    r = sc.r(name)
    path = np.asarray(path, float)
    pts, wid = [], []
    for a, b in zip(path[:-1], path[1:]):
        for t in np.linspace(0, 1, 9)[:-1]:
            p = a + (b - a) * t
            pts.append(p[:2] + [r.uniform(-9, 9), 0])
            wid.append(p[2] * r.uniform(0.8, 1.2))
    pts.append(path[-1, :2])
    wid.append(path[-1, 2])
    pts, wid = np.array(pts), np.array(wid)
    left = pts - np.stack([wid, wid * 0], 1)
    right = pts + np.stack([wid, wid * 0], 1)
    # Roca mojada a los lados: toques sueltos y desiguales, nunca una orla continua.
    for side, edge in ((-1.0, left), (1.0, right)):
        i = 0
        while i < len(edge) - 3:
            span = int(r.integers(3, 8))
            part = edge[i: i + span] + [side * r.uniform(2, 20), 0]
            i += span - 1
            if len(part) < 3:
                continue
            w = r.uniform(8, 38) * (0.5 if far else 1.0)
            pl.brush(part, [w * 0.2, w, w * r.uniform(0.4, 0.9), 1.0], L.mix(DEEP[0], L.ROCK_INK, r.uniform(0, 0.5)),
                     r.uniform(0.2, 0.55) * (0.55 if far else 1.0), 0.25, 0.8, seed=f"{name}{side}{i}", ragged=3.0)
            for k in range(int(r.integers(1, 4))):
                p = part[int(r.integers(0, len(part)))]
                pl.brush([p, p + [side * r.uniform(14, 40), r.uniform(10, 34)], p + [side * r.uniform(18, 50), r.uniform(46, 100)]],
                         [r.uniform(8, 18), 7.0, 0.8], DEEP[0], r.uniform(0.2, 0.45), 0.35, 0.9,
                         seed=f"{name}h{side}{i}{k}", ragged=2.4)
    poly = np.vstack([left, right[::-1]])
    erase(pl, poly, 0.95)
    for n in range(int(len(pts) * 2.6)):
        i = int(r.integers(0, len(pts) - 4))
        j = min(i + int(r.integers(4, 9)), len(pts))
        u = r.uniform(-0.8, 0.8)
        seg = pts[i:j] + np.stack([u * wid[i:j], np.zeros(j - i)], 1)
        pl.brush(seg, [0.5, r.uniform(1.4, 4.2), 0.4], L.mix(DEEP[0], FOAM, r.uniform(0.05, 0.4)),
                 r.uniform(0.28, 0.62), 0.25, 0.75, seed=f"{name}h{n}")
    # Saltos: rocas que parten el agua y espuma.
    for j, p in enumerate(path[1:-1]):
        for k in range(3):
            x = p[0] + r.uniform(-1.0, 1.0) * p[2]
            rock = C.boulder(sc.r(f"{name}roca{j}{k}"), (x, p[1] + r.uniform(0, 36)), p[2] * r.uniform(0.2, 0.42),
                             p[2] * r.uniform(0.16, 0.3))
            pl.mass(f"{name}r{j}{k}", rock, DEEP, edge=0.75, core=0.4, reach=24, jag=5, cut=0.95)
        foam(sc, pl, f"{name}e{j}", (p[0], p[1] + 55), p[2] * 1.5)
    end = path[-1]
    C.pool(sc, name + "poza", end[0] - end[2] * 4.5, end[0] + end[2] * 4.5, end[1] - 30, 230, L.AZURE, far)
    foam(sc, pl, name + "pie", (end[0], end[1]), end[2] * 2.2)
    pl.mist(end[0], end[1] + 20, end[2] * 3.4, 110, 0.7, 5)


def foam(sc, pl, name, c, spread):
    r = sc.r(name)
    pl.mist(c[0], c[1], spread * 1.2, spread * 0.5, 0.75, int(c[0]) % 97)
    for n in range(36):
        p = [c[0] + r.normal(0, spread * 0.45), c[1] + r.normal(0, spread * 0.16)]
        pl.dab(p, r.uniform(4, 13), FOAM, r.uniform(0.5, 0.9), r.uniform(-0.6, 0.6), seed=f"{name}{n}")
    for n in range(9):
        x = c[0] + r.uniform(-spread, spread)
        pl.brush([[x - 24, c[1] + 18], [x, c[1] - r.uniform(0, 16)], [x + 26, c[1] + 14]], [0.6, 3.0, 0.5],
                 L.mix(DEEP[0], FOAM, 0.2), 0.45, seed=f"{name}a{n}")


def erase(pl, poly, amount):
    from PIL import Image, ImageDraw
    pts = pl.p(poly) * SS
    x0, y0 = np.maximum(np.floor(pts.min(0) - 20).astype(int), 0)
    x1 = min(int(pts[:, 0].max() + 20), pl.s.w * SS)
    y1 = min(int(pts[:, 1].max() + 20), pl.s.h * SS)
    if x1 <= x0 or y1 <= y0:
        return
    img = Image.new("L", (x1 - x0, y1 - y0), 0)
    ImageDraw.Draw(img).polygon([tuple(q - (x0, y0)) for q in pts], fill=255)
    m = ndimage.gaussian_filter(np.asarray(img, np.float32) / 255.0, 7.0)
    gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
    unit = pl.k * SS
    fray = smooth(0.25, 0.75, m + (fbm(gx / unit / 12, gy / unit / 60, 3) - 0.5) * 0.7)
    pl.s.a[y0:y1, x0:x1] *= 1 - amount * fray


def far(sc):
    r = sc.r("lejos")
    # El fondo de la garganta: paredes que se van estrechando hacia un hueco de luz.
    layers = [
        ([(1350, 120, 2500, 760), (5050, 80, 2500, 820), (450, -60, 1500, 700), (5950, 100, 1700, 700)], 0.30),
        ([(2150, 520, 2550, 640), (4350, 430, 2550, 700), (1750, 760, 2650, 600)], 0.20),
        ([(2780, 860, 2500, 520), (3850, 760, 2500, 560)], 0.13),
        ([(3300, 1150, 2350, 700)], 0.07)]
    for n, (group, tone) in enumerate(layers[::-1]):
        for k, (x, top, base, width) in enumerate(group):
            poly = C.peak(r, x, top, base, width, (3300 - x) / 14000, 5, 0.34)
            C.mountain(sc, f"fondo{n}-{k}", poly, BLUE if (n + k) % 2 else PALE, tone, "drip", far=True,
                       melt=(top + (base - top) * 0.55, base), detail=0.9, moss=L.mix(L.PINE, L.HAZE, 0.4))
        C.mist_band(sc, 2150 - n * 130, 0.6, True, 150, n, 700, 5900)
    waterfall(sc, "lejana", [(3330, 1180, 20), (3300, 1500, 34), (3370, 1560, 38), (3340, 2020, 62)], far=True)


def near(sc):
    pl = sc.near
    moss = L.mix(L.PINE, INK, 0.25)
    r = sc.r("cerca")

    def wall(name, poly, tone, colors, melt, pines=()):
        out = C.mountain(sc, name, np.array(poly, float), colors, tone, "axe", INK, melt, jag=34, detail=1.0,
                         moss=moss)
        C.texture(sc, pl, name + "v", out, "drip", INK, 0.7, 0.35, melt[0])
        for k, (x, y, h, side) in enumerate(pines):
            L.pine(pl, f"r3-{name}p{k}", [x, y], h, side)
        return out

    # Contrafuertes altos que cuelgan entre las dos paredes, tras el recorrido.
    wall("pilar1", [[1500, 180], [1720, 90], [1880, 230], [2030, 190], [2120, 520], [2020, 760], [2190, 1050],
                    [2090, 1450], [2230, 1900], [1560, 1900], [1650, 1380], [1470, 1100], [1580, 700], [1420, 430]],
         0.22, BLUE, (1200, 1850), [(1640, 190, 240, -1)])
    wall("pilar2", [[3960, 330], [4170, 190], [4330, 330], [4520, 250], [4690, 560], [4570, 880], [4780, 1250],
                    [4700, 1900], [4040, 1900], [4130, 1330], [3900, 1030], [4040, 720], [3880, 520]],
         0.22, PALE, (1150, 1850), [(4470, 300, 280, 1)])
    waterfall(sc, "grieta", [(4300, 400, 14), (4270, 760, 26), (4380, 830, 34), (4330, 1180, 44), (4420, 1500, 70)])
    # Pared izquierda, en dos planos.
    wall("izq-atras", [[-200, -100], [330, -60], [560, 170], [500, 430], [760, 700], [680, 1000], [1030, 1330],
                       [960, 1700], [1330, 2100], [1280, 3200], [-200, 3200]], 0.30, BLUE, (2500, 3100))
    wall("der-atras", [[6460, -100], [5990, -60], [5800, 260], [5960, 520], [5730, 880], [5870, 1180],
                       [5560, 1500], [5650, 1900], [5300, 2350], [5420, 3200], [6460, 3200]], 0.30, BLUE,
         (2500, 3100))
    waterfall(sc, "izquierda", [(300, 780, 20), (370, 1180, 38), (520, 1260, 52), (470, 1730, 62), (690, 1850, 74),
                                (660, 2360, 92), (800, 2680, 130)])
    waterfall(sc, "derecha", [(6070, 620, 18), (5990, 1020, 34), (6090, 1110, 46), (6040, 1560, 56),
                              (5960, 1660, 62), (6050, 2200, 88), (5930, 2700, 135)])
    wall("izq-frente", [[-200, 1350], [60, 1230], [170, 1500], [90, 1780], [270, 2050], [200, 2330], [450, 2560],
                        [420, 3200], [-200, 3200]], 0.55, DEEP, (2850, 3150), [(110, 1290, 300, 1)])
    wall("der-frente", [[6460, 1750], [6180, 1640], [6120, 1900], [6230, 2150], [5720, 2680], [5800, 3200],
                        [6460, 3200]], 0.55, DEEP, (2850, 3150), [(6170, 1700, 300, -1)])
    # Repisas y ramas: espolones cortados a hachazos que nacen del fondo de la garganta.
    for n, (i, d, pts) in enumerate(sc.of("repisa", "rama")):
        top = sc.under(i)
        base = top[:, 1].max()
        if d["motif"] == "repisa":
            depth = 560 + 120 * (n % 3)
            poly = C.spur(sc.r(f"espolon{i}"), top, depth, 150 + 50 * (n % 2), (-1) ** n * 110, 5)
            out = C.mountain(sc, f"espolon{i}", poly, DEEP if n % 2 else BLUE, 0.42, "axe", INK,
                             (base + depth * 0.45, base + depth), jag=10, moss=moss, detail=1.5)
            C.tufts(sc, pl, f"musgo{i}", [top[0] + [-4, 22], top[-1] + [6, 22]], moss)
            if n % 3 == 1:
                L.pine(pl, f"r3-colgado{i}", top[-1] + [70, 210], 210, 1)
        else:
            side = -1.0 if (top[:, 0].mean() < sc.w / 2) else 1.0
            end = top[3] if side < 0 else top[-4]
            foot = end + [side * 190, 330]
            crag = C.peak(sc.r(f"diente{i}"), foot[0] + side * 40, foot[1] - 60, foot[1] + 760, 420, side * 0.12, 4,
                          0.3)
            C.mountain(sc, f"diente{i}", crag, BLUE, 0.38, "axe", INK, (foot[1] + 330, foot[1] + 720), jag=13,
                       moss=moss, detail=1.3)
            wood = L.mix(L.UMBER, INK, 0.4)
            C.branch(sc, pl, f"pino{i}", foot + [0, 10], end, 40, wood, 0.74, 1)
            mid = top[len(top) // 2 - int(3 * side)]
            for k, tip in enumerate(C.branch(sc, pl, f"pino2{i}", sc.fork, mid + [0, 2], 18, wood, 0.66, 3)):
                needles(sc, pl, f"aguja{i}-{k}", tip + [0, 14])
            C.tufts(sc, pl, f"dienteh{i}", [foot + [0, 30]], moss, 1.1)
    # Río del fondo y rocas que asoman.
    C.pool(sc, "rio", 500, 5900, 2800, 340, L.AZURE)
    for k, (x, y, rx, ry) in enumerate([(1500, 2980, 300, 180), (1950, 3050, 180, 100), (4300, 2960, 360, 210),
                                        (4760, 3060, 200, 90), (2900, 3070, 240, 90)]):
        out = C.mountain(sc, f"escollo{k}", C.boulder(sc.r(f"esc{k}"), (x, y), rx, ry), DEEP, 0.55, "axe", INK,
                         (y + 40, y + 160), jag=14, moss=moss)
        foam(sc, pl, f"escollo{k}e", (x, y + ry * 0.45), rx * 0.8)
    for k, (x, y, rx, ry) in enumerate([(1200, 2650, 700, 150), (3300, 2780, 900, 170), (5300, 2620, 700, 150),
                                        (2500, 1000, 500, 90), (5000, 1350, 420, 80)]):
        C.clear(pl, (x, y), rx, ry, 0.7, 90 + k)
    for k, (x, y, s, side) in enumerate([(2750, 900, 54, 1.0), (2930, 820, 40, 1.0), (3560, 1030, 32, 1.0)]):
        L.crane(pl, f"r3-grulla{k}", x, y, s, side, 0.85)


def needles(sc, pl, name, c):
    """Abanicos de agujas de pino."""
    r = sc.r(name)
    for j in range(4):
        f = c + r.normal(0, [26, 12])
        for k, a in enumerate(np.linspace(np.pi * 1.05, np.pi * 1.95, 8)):
            ln = r.uniform(24, 42)
            pl.brush([f, f + [np.cos(a) * ln * 0.6, np.sin(a) * ln * 0.4], f + [np.cos(a) * ln, np.sin(a) * ln * 0.6]],
                     [3.0, 2.0, 0.3], L.mix(L.PINE, L.ROCK_INK, r.uniform(0.2, 0.55)), r.uniform(0.5, 0.8),
                     seed=f"{name}{j}-{k}")
