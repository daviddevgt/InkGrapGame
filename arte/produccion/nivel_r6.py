"""r6-01 · Los faroles de la niebla: noche que empieza, tres velos y luces que guían."""
import numpy as np

import arquitectura as A
import comun as C
import laminas as L

PAL = dict(OCHRE=(128, 116, 124), SIENNA=(110, 96, 118), STONE=(94, 98, 120), PINE=(58, 78, 80))
VIOLET = [(94, 92, 124), (128, 116, 122)]
SLATE = [(78, 92, 116), (112, 112, 126)]
NIGHT = [(58, 62, 90), (92, 80, 100)]
WOOD = (86, 62, 56)


def far(sc):
    pl = sc.far
    r = sc.r("lejos")
    # Anochecer: un velo índigo arriba que se pierde en la niebla.
    for k, (x, y, rx) in enumerate([(700, -250, 1700), (2700, -350, 2100), (4700, -280, 1900), (6200, -150, 1200)]):
        C.halo(pl, (x, y), rx, (86, 92, 128), 0.5)
    planes = [
        (0.07, [(900, 380, 1900, 1000), (2900, 140, 1900, 1100), (4900, 460, 1950, 1000)]),
        (0.14, [(5900, 120, 2200, 900), (120, 330, 2100, 820), (3800, 760, 2200, 820), (1850, 700, 2150, 700)]),
        (0.23, [(2450, 1300, 2650, 1200), (4750, 1480, 2650, 900), (600, 1580, 2700, 780)])]
    for n, (tone, group) in enumerate(planes):
        for k, (x, top, base, width) in enumerate(group):
            poly = C.peak(r, x, top, base, width, r.uniform(-0.12, 0.12), 4, 0.32)
            C.mountain(sc, f"plano{n}-{k}", poly, VIOLET if (n + k) % 2 else SLATE, tone, "hemp", far=True,
                       melt=(top + (base - top) * 0.4, base - 40), detail=0.7, moss=(108, 112, 128))
        C.mist_band(sc, 1500 + n * 380, 0.82 - n * 0.1, True, 190 - n * 20, n)
    # Aldea remota en dos cumbres: pabellones diminutos con una luz.
    for k, (x, y) in enumerate([(2900, 290), (150, 470)]):
        if sc.free((x, y), 150, 260):
            A.roof(sc, pl, f"aldea{k}", {"curve": [[x - 95, y + 80], [x - 35, y + 55], [x + 35, y + 55],
                   [x + 95, y + 80]], "width": [6, 8, 6]}, (82, 84, 110), 90, 85)
            C.halo(pl, (x, y + 105), 62, (240, 170, 72), 0.8)


def near(sc):
    pl = sc.near
    h = sc.h
    moss = L.mix(L.PINE, L.ROCK_INK, 0.25)
    r = sc.r("cerca")
    # Tres grandes macizos que ordenan la travesía, de la partida a la meta.
    big = [("alba", 5900, 420, 2900, 1150, -0.1, 0.40), ("paso", 2350, 330, 2750, 860, 0.1, 0.20),
           ("meta", 130, 620, 2900, 1180, 0.14, 0.40)]
    for name, x, top, base, width, lean, tone in big:
        out = C.mountain(sc, name, C.peak(r, x, top, base, width, lean, 5, 0.3), VIOLET if tone > 0.3 else SLATE, tone,
                         "hemp", melt=(base - 780, base - 180), jag=26, moss=moss)
        for k, p in enumerate(C.on_ridge(sc, out, 3, name, (0.05, 0.45))):
            if sc.free(p + [0, -130], 110, 80):
                L.pine(pl, f"r6-{name}{k}", p + [0, 10], 260, 1.0 if p[0] < x else -1.0)
    C.mist_band(sc, 1950, 0.6, False, 130, 3)
    for n, (i, d, pts) in enumerate(sc.of("repisa", "rama", "alero")):
        top = sc.under(i)
        base = top[:, 1].max()
        motif = d["motif"]
        if motif == "repisa":
            depth = 620 + 130 * (n % 3)
            poly = C.spur(sc.r(f"roca{i}"), top, depth, 130 + 60 * (n % 2), (-1) ** n * 90, 5)
            C.mountain(sc, f"roca{i}", poly, SLATE if n % 2 else VIOLET, 0.45, "hemp" if n % 3 else "drip",
                       melt=(base + depth * 0.38, base + depth), jag=12, moss=moss, detail=1.2)
            C.tufts(sc, pl, f"rocah{i}", [top[0] + [-6, 22], top[-1] + [8, 22]], moss)
        elif motif == "rama":
            side = -1.0 if n % 2 else 1.0
            end = top[3] if side < 0 else top[-4]
            foot = end + [side * 170, 340]
            crag = C.peak(sc.r(f"diente{i}"), foot[0] + side * 40, foot[1] - 50, foot[1] + 700, 400, side * 0.1, 3, 0.32)
            C.mountain(sc, f"diente{i}", crag, VIOLET, 0.42, "hemp", melt=(foot[1] + 280, foot[1] + 660), jag=13,
                       moss=moss)
            C.branch(sc, pl, f"pino{i}", foot + [0, 10], end, 38, WOOD, 0.76, 1)
            for k, tip in enumerate(C.branch(sc, pl, f"pino2{i}", sc.fork, top[len(top) // 2 - int(3 * side)],
                                             17, WOOD, 0.7, 3)):
                for j in range(3):
                    at = tip + r.normal(0, [30, 14])
                    for k2, a in enumerate(np.linspace(np.pi * 1.05, np.pi * 1.95, 8)):
                        ln = r.uniform(22, 40)
                        pl.brush([at, at + [np.cos(a) * ln, np.sin(a) * ln * 0.6]], [3.0, 0.3],
                                 L.mix(L.PINE, L.ROCK_INK, 0.35), 0.62, seed=f"r6-ag{i}{k}{j}{k2}")
        else:
            mid = pts[:, 0].mean()
            floor = base + 330
            crag = C.peak(sc.r(f"terraza{i}"), mid, floor - 15, floor + 620, 520, 0.0, 3, 0.62)
            C.mountain(sc, f"terraza{i}", crag, SLATE, 0.54, "hemp", melt=(floor + 220, floor + 580), jag=11, moss=moss)
            A.roof(sc, pl, f"posada{i}", d, [(70, 92, 124), (92, 74, 108), (66, 104, 112)][n % 3], 320)
            A.line(pl, [pts[0, 0] - 55, floor], [pts[-1, 0] + 55, floor + 4], 19.0, L.mix(WOOD, L.ROCK_INK, 0.4), 0.75,
                   f"r6-suelo{i}")
            C.halo(pl, (mid, floor - 130), 150, (236, 160, 70), 0.34)
    # Faroles: pocos y grandes, junto a cada descanso, donde no compiten con las manchas.
    placed = []
    offsets = [(-230, -150), (230, -150), (-300, 40), (300, 40), (-170, -280), (170, -280), (0, -330),
               (-380, -120), (380, -120), (0, 300), (-260, 260), (260, 260)]
    for k, g in enumerate(sc.goals + [sc.spawn]):
        for dx, dy in offsets[k % 3:] + offsets[:k % 3]:
            c = g + [dx, dy]
            if sc.free(c, 110, 190) and all(np.linalg.norm(c - q) > 430 for q in placed):
                big_one = k == len(sc.goals) - 1
                size = 68.0 if big_one else 50.0
                post = r.uniform(230, 330)
                foot = c + [size * 1.9 + 8, post]
                rock = C.peak(sc.r(f"peana{k}"), foot[0], foot[1] - 22, foot[1] + 520, 250, 0.05, 3, 0.45)
                C.mountain(sc, f"peana{k}", rock, SLATE, 0.46, "hemp", melt=(foot[1] + 200, foot[1] + 480), jag=9,
                           moss=moss)
                A.lantern(sc, pl, f"farol{k}", c, size, post=post)
                C.tufts(sc, pl, f"peanah{k}", [foot + [0, 6]], moss)
                placed.append(c)
                break
    # La orilla: agua quieta con reflejos cálidos bajo cada luz.
    C.pool(sc, "agua", -100, sc.w + 100, h - 330, 330, (74, 92, 124))
    for k, c in enumerate(placed):
        for j in range(7):
            y = h - 250 + j * 30 + r.uniform(-8, 8)
            w = r.uniform(24, 70) * (1 - j / 10)
            pl.brush([[c[0] - w, y], [c[0], y - 3], [c[0] + w, y + 2]], [1.0, 6.0, 1.0], (216, 136, 66),
                     0.4 * (1 - j / 9), 0.2, 0.6, seed=f"r6-reflejo{k}-{j}")
    for k, (x, y, rx, ry) in enumerate([(1500, h - 120, 380, 150), (3050, h - 80, 300, 100), (4500, h - 110, 420, 170)]):
        out = C.mountain(sc, f"islote{k}", C.boulder(sc.r(f"isl{k}"), (x, y), rx, ry), NIGHT, 0.55, "dots",
                         melt=(y + 20, y + 110), jag=14, moss=moss)
        L.pine(pl, f"r6-islote{k}", C.on_ridge(sc, out, 1, f"i{k}", (0, 0.3))[0] + [0, 12], 270, (-1.0) ** k)
    for k, (x, y, rx, ry) in enumerate([(900, 2150, 760, 140), (2600, 1750, 700, 120), (3950, 2050, 800, 150),
                                        (5300, 1800, 700, 130), (1900, 560, 520, 80), (5000, 360, 460, 70)]):
        C.clear(pl, (x, y), rx, ry, 0.72, 20 + k)
