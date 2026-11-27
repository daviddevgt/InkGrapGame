"""r8-01 · La montaña interior: un solo macizo que el recorrido rodea, con grutas y nieve."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import arquitectura as A
import comun as C
import laminas as L
from taller import SS, fbm, smooth

PAL = dict(OCHRE=(110, 104, 102), SIENNA=(112, 86, 74), STONE=(84, 92, 108), PINE=(40, 62, 56))
SLATE = [(70, 84, 110), (110, 104, 102)]
BROWN = [(114, 90, 76), (84, 90, 108)]
DEEP = [(48, 58, 78), (88, 76, 72)]
INK = (34, 38, 48)
SNOW = (248, 243, 228)
CLEAR = (0.8, 0.9, 1.8)
# Bocas de gruta: (centro, medio ancho, alto). Lejos de las manchas, que no deben confundirse.
CAVES = [((2760, 2300), 330, 420), ((3560, 2380), 210, 260), ((820, 2300), 190, 250), ((5480, 900), 130, 185)]


def snow(sc, pl, name, outline, below, thick=34.0):
    """Nieve en reserva sobre las aristas que miran al cielo, con rocas que asoman."""
    r = sc.r(name + "nieve")
    t = np.gradient(outline, axis=0)
    up = [i for i in range(len(outline)) if outline[i, 1] < below and abs(t[i, 0]) > abs(t[i, 1]) * 0.55
          and C.inside(outline, outline[i] + [0, 26])]
    runs, cur = [], []
    for i in up:
        if cur and i - cur[-1] > 2:
            runs.append(cur)
            cur = []
        cur.append(i)
    runs.append(cur)
    for k, run in enumerate(x for x in runs if len(x) > 2):
        pts = outline[run][::2] if len(run) > 6 else outline[run]
        w = thick * r.uniform(0.6, 1.3)
        widths = [w * 0.2] + [w * r.uniform(0.7, 1.3) for _ in pts[1:-1]] + [w * 0.15]
        pl.brush(pts + [0, w * 0.42], widths, SNOW, 0.95, 0.0, 0.25, seed=f"{name}n{k}", ragged=2.6)
        for n in range(len(pts) * 2):
            p = pts[int(r.integers(0, len(pts)))] + [r.uniform(-24, 24), r.uniform(w * 0.7, w * 2.2)]
            pl.dab(p, r.uniform(4, 12), SNOW if r.random() < 0.65 else INK, r.uniform(0.4, 0.8), r.uniform(-1, 1),
                   seed=f"{name}m{k}-{n}")


def cave(sc, pl, name, c, half, height):
    """Gruta: arco de roca, sombra que se aclara hacia un fondo de luz y estalactitas."""
    r = sc.r(name)
    x, y = c
    a = np.linspace(np.pi, 2 * np.pi, 18)
    arch = np.stack([x + np.cos(a) * half * (1 + r.normal(0, 0.07, 18)),
                     y + np.sin(a) * height * 0.75 * (1 + r.normal(0, 0.09, 18))], 1)
    mouth = np.vstack([arch, [x + half * 1.05, y + height * 0.3], [x - half * 1.05, y + height * 0.3]])
    pts = pl.p(mouth) * SS
    x0, y0 = np.maximum(np.floor(pts.min(0) - 12).astype(int), 0)
    x1 = min(int(pts[:, 0].max() + 12), pl.s.w * SS)
    y1 = min(int(pts[:, 1].max() + 12), pl.s.h * SS)
    img = Image.new("L", (x1 - x0, y1 - y0), 0)
    ImageDraw.Draw(img).polygon([tuple(q - (x0, y0)) for q in pts], fill=255)
    m = ndimage.gaussian_filter(np.asarray(img, np.float32) / 255.0, 3.0)
    unit = pl.k * SS
    gx, gy = np.meshgrid(np.arange(x0, x1) / unit, np.arange(y0, y1) / unit)
    d = np.hypot((gx - x) / half, (gy - (y - height * 0.12)) / (height * 0.7))
    depth = smooth(0.15, 0.95, d + (fbm(gx / 80, gy / 60, 3) - 0.5) * 0.35)
    fall = 1 - smooth(y + height * 0.02, y + height * 0.3, gy)
    pl.s._over(x0, y0, (46, 52, 74), np.clip(m * (0.14 + 0.5 * depth) * fall, 0, 1))
    pl.brush(arch, [4.0, 26.0, 18.0, 28.0, 4.0], INK, 0.66, 0.15, 0.45, seed=name + "arco", ragged=2.8)
    pl.brush(arch * 1.0 + (arch - [x, y]) * 0.13, [2.0, 12.0, 8.0, 14.0, 2.0], INK, 0.4, 0.4, 0.7,
             seed=name + "arco2", ragged=2.6)
    for k in range(int(half / 26)):
        i = int(r.integers(3, 15))
        p = arch[i] + [r.uniform(-10, 10), 6]
        pl.brush([p, p + [r.uniform(-6, 6), r.uniform(30, 110)]], [r.uniform(8, 20), 0.6], INK,
                 r.uniform(0.45, 0.7), 0.1, 0.5, seed=f"{name}e{k}")
    C.halo(pl, (x, y - height * 0.1), half * 0.34, (232, 204, 150), 0.55)


def far(sc):
    pl = sc.far
    r = sc.r("lejos")
    for k, (x, y, rad) in enumerate([(600, -300, 1500), (2600, -420, 1800), (4800, -330, 1700)]):
        C.halo(pl, (x, y), rad, (96, 108, 140), 0.42)
    for k, (tone, (x, top, base, width)) in enumerate([
            (0.09, (350, 330, 2100, 1300)), (0.12, (1450, 250, 2000, 900)), (0.09, (4700, 230, 2100, 1200)),
            (0.16, (5500, 520, 2300, 900)), (0.2, (-100, 900, 2500, 900)), (0.22, (5250, 1150, 2600, 1100))]):
        poly = C.peak(r, x, top, base, width, r.uniform(-0.1, 0.1), 4, 0.24)
        out = C.mountain(sc, f"cima{k}", poly, SLATE, tone, "drip", INK, far=True,
                         melt=(top + (base - top) * 0.5, base), detail=0.7)
        snow(sc, pl, f"cima{k}", out, top + (base - top) * 0.28, 40.0)
    C.mist_band(sc, 1900, 0.65, True, 180, 1)
    C.mist_band(sc, 2450, 0.55, True, 140, 2)


def near(sc):
    pl = sc.near
    h = sc.h
    moss = L.mix(L.PINE, INK, 0.2)
    r = sc.r("cerca")

    def rock(name, poly, tone, colors, melt, jag=30, caps=0.0, style="axe"):
        out = C.mountain(sc, name, np.array(poly, float), colors, tone, style, INK, melt, jag=jag, moss=moss,
                         detail=1.1)
        if caps:
            snow(sc, pl, name, out, caps)
        return out

    # El gran macizo central: tres cumbres que el recorrido rodea.
    massif = [[1250, 2800], [1520, 2250], [1900, 2000], [1830, 1650], [2160, 1420], [2250, 1000], [2520, 880],
              [2640, 470], [2860, 560], [3140, 130], [3330, 300], [3460, 240], [3720, 620], [3970, 520],
              [4160, 900], [4110, 1180], [4420, 1500], [4360, 1760], [4660, 2150], [4620, 2400], [4950, 2800]]
    out = rock("macizo", massif, 0.24, SLATE, (2350, 2760), 38, 1100)
    C.texture(sc, pl, "macizo-v", out, "drip", INK, 0.8, 0.34, 2300)
    for k, (poly, caps) in enumerate([
            ([[2300, 2800], [2420, 1700], [2700, 1450], [2840, 1080], [3050, 1190], [3160, 900], [3390, 1230],
              [3330, 1600], [3640, 1850], [3560, 2200], [3900, 2800]], 1450),
            ([[3450, 2800], [3650, 2050], [3920, 1750], [4010, 1330], [4230, 1450], [4300, 1900], [4520, 2800]],
             1700)]):
        rock(f"contrafuerte{k}", poly, 0.30, BROWN if k else SLATE, (2380, 2760), 24, caps, "hemp")
    C.mist_band(sc, 2050, 0.35, False, 100, 3, 1500, 4800)
    # Hombros de la derecha y la izquierda.
    rock("hombro-der", [[5660, 2800], [5660, 300], [5420, 360], [5330, 620], [5150, 700], [5230, 1060], [5100, 1400],
                        [5240, 1800], [5120, 2250], [5200, 2800]], 0.44, BROWN, (2420, 2780), 22, 800)
    rock("hombro-izq", [[-120, 2800], [-120, 700], [150, 760], [260, 1050], [470, 1180], [390, 1500], [560, 1820],
                        [480, 2100], [760, 2800]], 0.42, SLATE, (2400, 2780), 24, 1300)
    # Paredes de la chimenea.
    for i, d, pts in sc.of("pared"):
        outward = 1.0 if pts[:, 0].mean() > 4850 else -1.0
        inner = pts + [outward * 11, 0]
        if inner[0, 1] > inner[-1, 1]:
            inner = inner[::-1]
        out = np.vstack([inner, [inner[-1] + [outward * 60, 280], inner[-1] + [outward * 200, 90],
                                 (inner[0] + inner[-1]) / 2 + [outward * 150, 0], inner[0] + [outward * 190, -10],
                                 inner[0] + [outward * 80, -130]]])
        rock(f"cara{i}", out, 0.46, BROWN, (inner[-1, 1] + 110, inner[-1, 1] + 280), 7, inner[0, 1] - 20)
    for n, (i, d, pts) in enumerate(sc.of("repisa", "rama", "alero")):
        top = sc.under(i)
        base = top[:, 1].max()
        motif = d["motif"]
        if motif == "repisa":
            depth = 480 + 130 * (n % 3)
            poly = C.spur(sc.r(f"cornisa{i}"), top, depth, 110 + 55 * (n % 3), (-1) ** n * 85, 4)
            out = rock(f"cornisa{i}", poly, 0.48, BROWN if n % 2 else DEEP, (base + depth * 0.42, base + depth), 10)
            # Nieve asentada bajo la pincelada.
            lip = top + [0, 24]
            pl.brush(lip[2:-2:3], [6.0] + [r.uniform(20, 34) for _ in lip[2:-2:3][1:-1]] + [5.0], SNOW, 0.92, 0.05,
                     0.3, seed=f"r8-cornisa{i}", ragged=2.6)
            for k in range(14):
                p = lip[int(r.integers(2, len(lip) - 2))] + [r.uniform(-16, 16), r.uniform(22, 70)]
                pl.dab(p, r.uniform(4, 10), SNOW, r.uniform(0.45, 0.85), r.uniform(-1.4, 1.4), seed=f"r8-g{i}{k}")
            if n % 3 == 0:
                L.pine(pl, f"r8-repisa{i}", top[-1] + [55, 190], 200, 1)
        elif motif == "rama":
            side = -1.0 if pts[:, 0].mean() < 2900 else 1.0
            end = top[3] if side < 0 else top[-4]
            foot = end + [side * 150, 320]
            crag = C.peak(sc.r(f"diente{i}"), foot[0] + side * 40, foot[1] - 40, foot[1] + 620, 380, side * 0.1, 3,
                          0.32)
            out = rock(f"diente{i}", crag, 0.44, DEEP, (foot[1] + 250, foot[1] + 590), 12, foot[1] + 130)
            wood = L.mix(L.UMBER, INK, 0.45)
            C.branch(sc, pl, f"pino{i}", foot + [0, 8], end, 40, wood, 0.8, 1)
            for k, tip in enumerate(C.branch(sc, pl, f"pino2{i}", sc.fork, top[len(top) // 2 - int(3 * side)],
                                             18, wood, 0.72, 3)):
                pl.dab(tip + [0, -6], 22.0, SNOW, 0.85, 0.0, seed=f"r8-copo{i}{k}", stretch=2.6)
                for j, a in enumerate(np.linspace(np.pi * 0.08, np.pi * 0.92, 11)):
                    ln = r.uniform(28, 52)
                    pl.brush([tip, tip + [np.cos(a) * ln, np.sin(a) * ln * 0.55]], [3.4, 0.3], moss, 0.7,
                             seed=f"r8-ag{i}{k}{j}")
        else:
            mid = pts[:, 0].mean()
            floor = base + 300
            crag = C.peak(sc.r("ermita"), mid, floor - 15, floor + 640, 540, 0.0, 3, 0.62)
            rock("ermita", crag, 0.52, DEEP, (floor + 260, floor + 610), 11)
            A.roof(sc, pl, "ermita", d, (74, 86, 112), 290)
            A.line(pl, [pts[0, 0] - 55, floor], [pts[-1, 0] + 55, floor + 4], 19.0, L.mix(L.UMBER, INK, 0.5), 0.8,
                   "r8-suelo")
            crown = pts[:, 1].min() - 150
            pl.brush([[mid - 100, crown - 4], [mid, crown + 8], [mid + 100, crown - 4]], [6.0, 20.0, 6.0], SNOW, 0.95,
                     seed="r8-techo")
            C.halo(pl, (mid, base + 170), 150, (236, 164, 74), 0.45)
    # Las grutas se abren delante de los apoyos.
    for k, (c, half, height) in enumerate(CAVES):
        if c[1] > 1500:
            rock(f"boca{k}", C.boulder(sc.r(f"boca{k}"), (c[0], c[1] - height * 0.25), half * 1.7, height * 1.15, 0.8),
                 0.40, DEEP if k % 2 else BROWN, (c[1] + height * 0.22, c[1] + height * 0.62), 18,
                 c[1] - height * 0.7, "hemp")
        cave(sc, pl, f"gruta{k}", c, half, height)
    # El pino viejo de la cumbre abierta, junto a la meta.
    goal = sc.goals[-1]
    for dx, dy, size in [(-560, 120, 520), (-760, -80, 330), (420, -330, 300)]:
        p = goal + [dx, dy]
        if sc.free(p + [0, -size * 0.55], size * 0.36, 40):
            C.mountain(sc, f"atalaya{int(dx)}", C.peak(sc.r(f"at{int(dx)}"), p[0], p[1] - 10, p[1] + 720, 380, 0.1, 3,
                       0.4), SLATE, 0.34, "axe", INK, (p[1] + 280, p[1] + 660), jag=12, moss=moss)
            L.pine(pl, f"r8-cumbre{int(dx)}", p + [0, 12], size, 1.0)
    for k, (x, y, s) in enumerate([(3050, 330, 300), (5420, 420, 320), (180, 780, 280), (4000, 560, 220)]):
        if sc.free((x, y - s * 0.55), s * 0.32, 60):
            L.pine(pl, f"r8-pino{k}", [x, y], s, (-1.0) ** k)
    # El torrente helado y las peñas del pie.
    C.pool(sc, "torrente", -100, sc.w + 100, h - 250, 260, (86, 112, 140))
    for k, (x, y, rx, ry) in enumerate([(250, 2620, 330, 190), (1750, 2650, 260, 130), (3250, 2690, 220, 90),
                                        (4550, 2610, 380, 210), (5450, 2680, 250, 140)]):
        rock(f"pie{k}", C.boulder(sc.r(f"pie{k}"), (x, y), rx, ry), 0.56, DEEP, (y + 20, y + 110), 15, y - ry * 0.2,
             "dots")
    for k, (x, y, rx, ry) in enumerate([(1500, 2520, 420, 100), (4300, 2500, 560, 130), (1350, 800, 460, 110),
                                        (4750, 950, 340, 100), (3200, 1950, 380, 70)]):
        C.clear(pl, (x, y), rx, ry, 0.65, 30 + k)
    for k, (x, y, s, side) in enumerate([(1180, 620, 56, 1.0), (1360, 540, 40, 1.0)]):
        L.crane(pl, f"r8-grulla{k}", x, y, s, side, 0.9)
