"""r1-01 · La ladera del alba: bajar una montaña al empezar la primavera, entre ciruelos."""
import numpy as np

import comun as C
import laminas as L

PAL = dict(OCHRE=(150, 134, 94), SIENNA=(170, 110, 100), STONE=(106, 126, 108), PINE=(58, 98, 74))
WOOD = (82, 60, 48)
PINK, PALE, DEEP = (198, 92, 112), (224, 150, 156), (160, 54, 76)


def flower(sc, pl, r, p, s, seed):
    """Flor de ciruelo: cinco toques alrededor de un centro, o un capullo."""
    if r.random() < 0.28:
        pl.dab(p, s * 0.85, DEEP, r.uniform(0.6, 0.85), r.uniform(-1, 1), seed=seed + "c", stretch=1.25)
        return
    turn = r.uniform(0, 6.3)
    color = PINK if r.random() < 0.6 else PALE
    for k in range(5):
        a = turn + k * 1.2566
        pl.dab(p + np.array([np.cos(a), np.sin(a) * 0.9]) * s * 0.72, s * r.uniform(0.7, 0.95), color,
               r.uniform(0.55, 0.85), a, seed=f"{seed}p{k}", stretch=1.15)
    pl.dab(p, s * 0.34, L.mix(DEEP, L.ROCK_INK, 0.5), 0.8, seed=seed + "o", stretch=1.0)


def limb(sc, pl, r, name, start, angle, length, width, depth, flowers):
    """Rama quebrada, como la pinta el ciruelo: tramos en ángulo y brotes."""
    p = np.asarray(start, float)
    pts = [p]
    a = angle
    for k in range(3):
        a += r.uniform(0.25, 0.75) * (1 if (k + depth) % 2 else -1)
        a = a * 0.8 + angle * 0.2
        pts.append(pts[-1] + np.array([np.cos(a), np.sin(a)]) * length / 3 * r.uniform(0.75, 1.2))
    if width > 9:
        C.bark(sc, pl, name, pts, [width, width * 0.7, width * 0.48, max(width * 0.18, 1.2)], WOOD, 0.76)
    else:
        pl.brush(pts, [width, width * 0.7, width * 0.48, 1.2], L.mix(WOOD, L.ROCK_INK, 0.4), 0.7, 0.05, 0.42,
                 seed=name, ragged=1.9)
    if depth > 0:
        for k in (1, 2):
            if r.random() < 0.85:
                turn = r.uniform(0.6, 1.2) * (1 if r.random() < 0.5 else -1)
                child = angle + turn
                if np.sin(child) > 0.35:
                    child = angle - turn
                limb(sc, pl, r, f"{name}.{k}", pts[k], child, length * r.uniform(0.45, 0.68), width * 0.45,
                     depth - 1, flowers)
    for k in range(int(r.integers(2, 4))):
        i = int(r.integers(1, 4))
        spot = pts[i] + r.normal(0, length * 0.06, 2)
        if flowers > 0:
            for n in range(int(r.integers(2, 2 + flowers))):
                flower(sc, pl, r, spot + r.normal(0, 17, 2), r.uniform(7.5, 11.5), f"{name}f{k}-{n}")


def plum(sc, pl, name, base, h, kind, side=1.0):
    """old: tronco viejo inclinado y retorcido; young: esbelto; clump: varias varas."""
    r = sc.r(name)
    x, y = base

    def at(u, v):
        return np.array([x + side * u * h, y - v * h])

    up = -np.pi / 2
    if kind == "old":
        trunk = [at(-0.02, -0.06), at(0.14, 0.12), at(0.06, 0.28), at(0.30, 0.40), at(0.52, 0.43)]
        C.bark(sc, pl, name + "t", trunk, [h * 0.15, h * 0.10, h * 0.085, h * 0.058, h * 0.035], WOOD, 0.8)
        limbs = [(trunk[2], up - side * 0.55, 0.62, 0.060), (trunk[3], up + side * 0.15, 0.56, 0.052),
                 (trunk[4], up + side * 1.15, 0.44, 0.036)]
        for k, (p, a, ln, wd) in enumerate(limbs):
            limb(sc, pl, r, f"{name}l{k}", p, a, h * ln, h * wd, 2, 3)
    elif kind == "young":
        trunk = [at(0.0, -0.04), at(0.05, 0.24), at(-0.01, 0.46), at(0.08, 0.66)]
        pl.brush(trunk, [h * 0.065, h * 0.046, h * 0.032, h * 0.016], WOOD, 0.72, 0.05, 0.35, seed=name + "t",
                 ragged=1.4)
        for k, (i, a, ln) in enumerate([(1, up - side * 0.75, 0.34), (2, up + side * 0.7, 0.38),
                                        (3, up - side * 0.18, 0.36)]):
            limb(sc, pl, r, f"{name}l{k}", trunk[i], a, h * ln, h * 0.028, 1, 2)
    else:
        for k, (u, lean, ln) in enumerate([(-0.10, -0.62, 0.62), (0.02, 0.05, 0.86), (0.13, 0.7, 0.55)]):
            foot = at(u, -0.03)
            knee = foot + np.array([np.sin(lean * side) * h * 0.2, -h * 0.28])
            pl.brush([foot, (foot + knee) / 2 + [r.uniform(-14, 14), 0], knee], [h * 0.055, h * 0.042, h * 0.034],
                     WOOD, 0.7, 0.05, 0.35, seed=f"{name}v{k}", ragged=1.6)
            limb(sc, pl, r, f"{name}l{k}", knee, up + lean * side * 0.8, h * ln * 0.75, h * 0.032, 1, 2)
    C.tufts(sc, pl, name + "pie", [at(-0.12, -0.01), at(0.14, -0.02)], L.mix(L.PINE, L.ROCK_INK, 0.25), 1.1)


def far(sc):
    cool = [(104, 130, 142), (150, 150, 142)]
    rose = [(164, 128, 132), (140, 136, 136)]
    r = sc.r("lejos")
    peaks = [  # x, cima, base, ancho, tono, colores
        (1500, 560, 1650, 1000, 0.08, cool), (1900, 230, 1500, 620, 0.12, rose), (2380, 760, 1900, 520, 0.18, cool),
        (3500, 1080, 2400, 1500, 0.09, rose), (4300, 300, 2300, 700, 0.22, cool), (4780, 820, 2350, 620, 0.17, cool),
        (3900, 1420, 2600, 800, 0.24, cool), (5560, 420, 2300, 1100, 0.12, rose), (5150, 1500, 2700, 720, 0.22, rose),
        (150, 80, 900, 560, 0.10, cool)]
    for k, (x, top, base, width, tone, colors) in enumerate(peaks):
        poly = C.peak(r, x, top, base, width, r.uniform(-0.12, 0.12), 4)
        C.mountain(sc, f"lejano{k}", poly, colors, tone, "hemp", far=True, melt=(top + (base - top) * 0.5, base),
                   detail=0.8, moss=L.mix(L.PINE, L.HAZE, 0.45))
        C.mist_band(sc, base - 140, 0.7, True, 120, k, x - 700, x + 700)


def near(sc):
    pl = sc.near
    green = [(112, 130, 104), (160, 132, 94)]
    warm = [(160, 132, 96), (116, 128, 112)]
    moss = L.mix(L.PINE, L.ROCK_INK, 0.2)
    r = sc.r("cerca")
    # La montaña por la que se baja: espalda alta, falda media y contrafuertes.
    back = np.array([[-200, 330], [90, 250], [260, 420], [330, 760], [640, 1120], [930, 1120], [1000, 900],
                     [1180, 840], [1300, 1180], [1560, 1520], [1900, 1700], [2150, 1560], [2420, 1960],
                     [2900, 2300], [3250, 2650], [3300, 3200], [-200, 3200]], float)
    C.mountain(sc, "espalda", back, [(128, 142, 126), (170, 140, 112)], 0.14, "hemp", melt=(2300, 3050),
               detail=0.8, moss=L.mix(moss, L.HAZE, 0.4))
    # Peñas lejanas tras las islas del valle.
    for k, (x, top, base, width) in enumerate([(4450, 1330, 2950, 820), (5850, 1180, 3000, 760)]):
        C.mountain(sc, f"pena{k}", C.peak(r, x, top, base, width, -0.08, 4), warm, 0.16, "hemp",
                   melt=(base - 800, base - 120), moss=L.mix(moss, L.HAZE, 0.4))
    C.mist_band(sc, 2150, 0.55, False, 120, 3, 2900, 6000)
    flank = np.array([[-200, 1180], [200, 1060], [470, 1330], [760, 1360], [1010, 1620], [1380, 1640],
                      [1520, 1960], [1820, 2130], [2120, 2100], [2300, 2420], [2620, 2500], [2760, 2760],
                      [3150, 2830], [3420, 3200], [-200, 3200]], float)
    ridge = C.mountain(sc, "falda", flank, green, 0.30, "hemp", melt=(2780, 3120), moss=moss, detail=1.1)
    # Contrafuertes en primer término que rompen la diagonal.
    for k, (x, top, base, width, lean) in enumerate([(330, 1850, 3300, 1050, 0.16), (1330, 2260, 3300, 900, -0.12),
                                                     (2450, 2720, 3350, 820, 0.1)]):
        out = C.mountain(sc, f"contrafuerte{k}", C.peak(r, x, top, base, width, lean, 3, 0.26),
                         [(96, 112, 90), (146, 118, 84)], 0.42, "hemp", melt=(base - 520, base - 160), moss=moss)
        C.tufts(sc, pl, f"hierba{k}", C.on_ridge(sc, out, 5, f"h{k}"), L.mix(L.SAGE, L.ROCK_INK, 0.35), 1.3)
    C.tufts(sc, pl, "hierbafalda", C.on_ridge(sc, ridge, 14, "falda"), L.mix(L.SAGE, L.ROCK_INK, 0.3), 1.2)
    # Islas de roca del valle: cada repisa corona la suya.
    for n, (i, d, pts) in enumerate(sc.of("repisa")):
        top = sc.under(i)
        depth = 560 + 80 * (n % 3)
        poly = C.spur(sc.r(f"isla{i}"), top, depth, 190 + 40 * (n % 2), (-1) ** n * 80)
        base = top[:, 1].max()
        out = C.mountain(sc, f"isla{i}", poly, warm if n % 2 else green, 0.40, "hemp",
                         melt=(base + depth * 0.42, base + depth), jag=9, moss=moss, detail=1.3)
        C.tufts(sc, pl, f"islah{i}", [top[0] + [-6, 20], top[-1] + [8, 22]], moss)
        if n in (0, 3):
            C.shrub(sc, pl, f"mata{i}", top[-1] + [60, 150], 90, moss)
    # Ramas de ciruelo que salen de un peñasco de la ladera y sostienen lo pisable.
    for n, (i, d, pts) in enumerate(sc.of("rama")):
        under = sc.under(i, -3)
        side = -1.0 if n % 2 == 0 else 1.0
        end = under[3] if side < 0 else under[-4]
        foot = end + [side * (150 + 40 * (n % 3)), 300 - 30 * (n % 2)]
        crag = C.peak(sc.r(f"cepa{i}"), foot[0] + side * 30, foot[1] - 30, foot[1] + 720, 430, side * 0.08, 3, 0.34)
        out = C.mountain(sc, f"cepa{i}", crag, green, 0.40, "hemp", melt=(foot[1] + 330, foot[1] + 690), jag=11,
                         moss=moss)
        C.branch(sc, pl, f"sosten{i}", foot + [0, 20], end, 46, WOOD, 0.76, 1)
        middle = under[len(under) // 2 - 3 * int(side)]
        tips = C.branch(sc, pl, f"sosten2{i}", sc.fork, middle + [0, 2], 20, WOOD, 0.7, 3)
        C.tufts(sc, pl, f"cepah{i}", [foot + [-30, 24], foot + [40, 30]], moss, 1.2)
        q = sc.r(f"flor{i}")
        for k, tip in enumerate(tips):
            for m in range(7):
                flower(sc, pl, q, tip + q.normal(0, 22, 2) + [0, 10], q.uniform(6.5, 10.0), f"sf{i}-{k}-{m}")
    # Bosquecillos: alturas, edades y siluetas distintas.
    trees = [  # pie, altura, tipo, lado
        ((150, 1120), 420, "old", 1.0), ((20, 1180), 250, "young", -1.0), ((620, 1900), 330, "clump", 1.0),
        ((230, 2020), 600, "old", 1.0), ((820, 2330), 360, "young", 1.0), ((1230, 2300), 330, "old", -1.0),
        ((1000, 2850), 520, "clump", -1.0), ((1750, 2760), 420, "old", 1.0), ((2080, 2640), 270, "young", -1.0),
        ((2520, 2830), 300, "clump", 1.0), ((5640, 2050), 380, "old", -1.0), ((5780, 1650), 240, "clump", 1.0),
        ((5420, 2480), 270, "young", 1.0), ((3150, 1750), 0, "young", 1.0)]
    for k, (base, h, kind, side) in enumerate(trees):
        if h and sc.free((base[0], base[1] - h * 0.55), h * 0.30, 60):
            if base[0] > 5000:
                C.mountain(sc, f"orilla{k}", C.boulder(sc.r(f"o{k}"), (base[0], base[1] + 70), 230, 130, 1.5), green,
                           0.34, "hemp", melt=(base[1] + 100, base[1] + 300), moss=moss)
            plum(sc, pl, f"ciruelo{k}", base, h, kind, side)
    C.pool(sc, "rio", 2800, sc.w + 100, 2700, 360, L.AZURE)
    for k, (x, y, rx, ry) in enumerate([(3000, 2820, 520, 190), (3850, 2880, 380, 130), (5050, 2900, 300, 110),
                                        (1900, 3050, 600, 160)]):
        C.clear(pl, (x, y), rx, ry, 0.75, 70 + k)
    # Rocas de ribera en primer término.
    for k, (x, y, rx, ry) in enumerate([(3450, 2990, 260, 130), (4550, 3030, 190, 90), (5700, 2950, 330, 190)]):
        out = C.mountain(sc, f"ribera{k}", C.boulder(sc.r(f"rib{k}"), (x, y), rx, ry), [(88, 98, 86), (128, 104, 80)],
                         0.55, "axe", melt=(y + 30, y + 130), moss=moss)
        C.tufts(sc, pl, f"riberah{k}", C.on_ridge(sc, out, 4, f"rb{k}", (0, 0.5)), moss, 1.3)
    for k, (x, y, s) in enumerate([(1900, 820, 62), (2080, 760, 44), (2290, 880, 34)]):
        L.crane(pl, f"r1-grulla{k}", x, y, s, -1.0, 0.85)
