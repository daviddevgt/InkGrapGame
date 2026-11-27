"""r7-01 · La torre de la luna: galerías ancladas en un pináculo que sube hacia la luna."""
import numpy as np

import arquitectura as A
import comun as C
import laminas as L
from taller import SS, fbm, smooth

PAL = dict(OCHRE=(96, 92, 130), SIENNA=(76, 68, 110), STONE=(66, 80, 116), PINE=(36, 62, 74))
INDIGO = [(52, 66, 112), (94, 86, 130)]
DUSK = [(74, 72, 114), (116, 96, 128)]
DEEP = [(36, 46, 82), (62, 62, 100)]
INK = (26, 30, 52)
WOOD = (104, 62, 60)
MOON = (3720.0, 820.0)
MOON_R = 300.0
CLEAR = (0.25, 0.8, 1.55)     # sobre el cielo, un claro fuerte parecería un disco recortado


def night(sc):
    """Cielo en aguadas índigo, más densas arriba, con la luna reservada en papel."""
    pl = sc.far
    w, h = pl.s.w * SS, pl.s.h * SS
    unit = pl.k * SS
    for y0 in range(0, h, 512):
        y1 = min(y0 + 512, h)
        gx, gy = np.meshgrid(np.arange(w) / unit, np.arange(y0, y1) / unit)
        wave = (fbm(gx / 620 + 1.3, gy / 260, 4) - 0.5) * 900
        streak = fbm(gx / 900, gy / 75 + 9.0, 4)
        alpha = 0.60 * (1 - smooth(200, sc.h * 0.74, gy + wave)) * (0.6 + 0.8 * streak)
        d = np.hypot(gx - MOON[0], gy - MOON[1])
        alpha *= smooth(MOON_R - 5, MOON_R + 6, d)                       # disco limpio
        alpha *= 1 - 0.55 * smooth(MOON_R * 2.3, MOON_R, d)              # resplandor
        pl.s._over(0, y0, (42, 56, 104), np.clip(alpha, 0, 1))
    C.halo(pl, MOON, MOON_R * 0.99, (252, 242, 208), 0.7)
    for k, (dx, dy, rad) in enumerate([(-90, -60, 100), (70, 40, 130), (20, -130, 60)]):
        C.halo(pl, (MOON[0] + dx, MOON[1] + dy), rad, (190, 168, 130), 0.28)
    ring = [[MOON[0] + np.cos(a) * MOON_R, MOON[1] + np.sin(a) * MOON_R] for a in np.linspace(0.2, 3.9, 30)]
    pl.brush(ring, [1.0, 11.0, 1.0], (150, 120, 90), 0.5, 0.2, 0.6, seed="r7-cerco")


def clouds(sc, pl, name, c, w, color, opacity):
    """Nubes de contorno enroscado."""
    r = sc.r(name)
    for k in range(5):
        x, y = c[0] + (k - 2) * w * 0.22 + r.uniform(-30, 30), c[1] + r.uniform(-30, 30)
        rad = w * r.uniform(0.09, 0.17)
        a = np.linspace(np.pi * 0.95, np.pi * 2.25, 16)
        rr = rad * np.linspace(1.0, 0.5, 16)
        pts = np.stack([x + np.cos(a) * rr, y + np.sin(a) * rr * 0.55], 1)
        pl.mist(x, y + rad * 0.2, rad * 1.2, rad * 0.5, 0.55, k + int(c[0]) % 53)
        pl.brush(pts, [1.0, 8.0, 5.0, 1.0], color, opacity, 0.15, 0.6, seed=f"{name}{k}")
        pl.brush([[x - rad, y + 8], [x - rad * 2.4, y + 22], [x - rad * 3.6, y + 14]], [5.0, 3.0, 0.5], color,
                 opacity * 0.8, 0.2, 0.7, seed=f"{name}cola{k}")


def pagoda(sc, pl, name, x, base, w, tiers):
    wood = L.mix(WOOD, INK, 0.35)
    y = base
    for t in range(tiers):
        width = w * (1 - t * 0.17)
        height = w * 0.42 * (1 - t * 0.1)
        for off in (-0.36, -0.13, 0.13, 0.36):
            A.line(pl, [x + off * width, y], [x + off * width, y - height], 9.0, wood, 0.75, f"{name}c{t}{off}")
        C.halo(pl, (x, y - height * 0.45), width * 0.32, (240, 174, 80), 0.6)
        A.line(pl, [x - width * 0.46, y - height * 0.2], [x + width * 0.46, y - height * 0.2], 5.0, wood, 0.6,
               f"{name}b{t}")
        top = y - height
        A.roof(sc, pl, f"{name}t{t}", {"curve": [[x - width * 0.5, top + 20], [x - width * 0.2, top],
               [x + width * 0.2, top], [x + width * 0.5, top + 20]], "width": [6, 8, 6]}, (52, 58, 96), 0.0,
               w * 0.2)
        y = top - w * 0.17
    pl.brush([[x, y], [x, y - w * 0.4]], [11.0, 1.0], INK, 0.8, seed=name + "aguja")


def far(sc):
    night(sc)
    r = sc.r("lejos")
    for k, (tone, (x, top, base, width)) in enumerate([
            (0.14, (700, 1500, 3500, 1500)), (0.18, (4700, 1750, 3600, 1300)), (0.10, (2900, 1900, 3500, 1600)),
            (0.24, (-60, 2300, 3900, 1100)), (0.22, (5200, 2500, 4100, 1000)), (0.30, (1500, 3050, 4200, 1400)),
            (0.30, (3900, 3250, 4300, 1300))]):
        poly = C.peak(r, x, top, base, width, r.uniform(-0.1, 0.1), 4, 0.28)
        C.mountain(sc, f"sierra{k}", poly, INDIGO if k % 2 else DUSK, tone, "drip", far=True,
                   melt=(top + (base - top) * 0.45, base), detail=0.7)
    C.mist_band(sc, 3000, 0.55, True, 190, 1)
    C.mist_band(sc, 3650, 0.5, True, 150, 2)


def near(sc):
    pl = sc.near
    h = sc.h
    moss = L.mix(L.PINE, INK, 0.3)
    r = sc.r("cerca")

    def rock(name, poly, tone, colors, melt, jag=26):
        out = C.mountain(sc, name, np.array(poly, float), colors, tone, "axe", INK, melt, jag=jag, moss=moss,
                         detail=1.1)
        C.texture(sc, pl, name + "v", out, "drip", INK, 0.55, 0.34, melt[0])
        return out

    # La torre natural: dos cuerpos de roca separados por la grieta que se escala.
    rock("torre-fondo", [[1450, 3600], [1560, 2900], [1420, 2500], [1700, 2150], [1630, 1750], [1900, 1480],
                         [2000, 1600], [2260, 1320], [2420, 1500], [2650, 980], [2860, 900], [2950, 1250],
                         [3120, 1400], [3020, 1850], [3330, 2200], [3200, 2650], [3560, 3100], [3480, 3600]],
         0.20, DUSK, (2900, 3550))
    rock("torre-izq", [[1900, 2900], [1980, 2250], [1850, 1980], [2020, 1700], [1940, 1520], [2080, 1330],
                       [2180, 1400], [2226, 1475], [2222, 1815], [2150, 2100], [2230, 2500], [2120, 2900]],
         0.46, INDIGO, (2350, 2860), 11)
    rock("torre-der", [[2560, 1250], [2640, 1120], [2780, 1190], [2880, 1480], [2780, 1740], [2990, 2050],
                       [2880, 2380], [3050, 2750], [2680, 2900], [2520, 2400], [2556, 2060]],
         0.46, INDIGO, (2380, 2880), 11)
    L.pine(pl, "r7-torre", [2760, 1180], 300, 1.0)
    C.mist_band(sc, 2850, 0.5, False, 130, 3, 900, 4000)
    # Galerías: cada repisa es un corredor de madera encajado en su espolón.
    for n, (i, d, pts) in enumerate(sc.of("repisa")):
        top = sc.under(i)
        base = top[:, 1].max()
        left, right = top[0], top[-1]
        side = -1.0 if pts[:, 0].mean() < 2400 else 1.0
        mid = pts[:, 0].mean()
        depth = 640 + 110 * (n % 3)
        kind = ("ménsulas", "zancos", "voladizo")[n % 3]
        lateral = {"ménsulas": 70, "zancos": 0, "voladizo": 210}[kind] * side
        summit = {"ménsulas": 105, "zancos": 250, "voladizo": -40}[kind]
        spine = C.peak(sc.r(f"espolon{i}"), mid + lateral, base + summit, base + summit + depth,
                       230 + 40 * (n % 3) + (230 if kind == "zancos" else 0),
                       side * 0.12, 4, 0.82 if kind == "zancos" else 0.4)
        C.mountain(sc, f"espolon{i}", spine, INDIGO if n % 2 else DUSK, 0.58 if kind == "zancos" else 0.48, "axe", INK,
                   (base + summit + depth * 0.45, base + summit + depth), jag=10, moss=moss)
        _, low = A.deck(sc, pl, f"galeria{i}", d, [WOOD, (122, 74, 52), (88, 62, 74)][n % 3], 36)
        wood = L.mix(WOOD, INK, 0.5)
        if kind == "ménsulas":
            anchor = np.array([mid + side * 60, base + 190])
            for k, u in enumerate((2, 9, 16, 23)):
                A.line(pl, low[u] + [0, 4], anchor + [(low[u, 0] - mid) * 0.22, abs(low[u, 0] - mid) * 0.12], 11.0,
                       wood, 0.7, f"r7-puntal{i}{k}")
                for s, span in enumerate((46, 28)):
                    y = low[u, 1] + 14 + s * 17
                    A.line(pl, [low[u, 0] - span / 2, y], [low[u, 0] + span / 2, y], 9.0 - s * 2, wood, 0.75,
                           f"r7-mensula{i}{k}{s}")
        elif kind == "zancos":
            foot = base + summit + 70
            for k, u in enumerate((3, 12, 22)):
                A.line(pl, low[u] + [0, 4], [low[u, 0] + (k - 1) * 20, foot + 30], 14.0, wood, 0.72, f"r7-zanco{i}{k}")
            for k, f in enumerate((0.35, 0.72)):
                y = base + 40 + (foot - base - 40) * f
                A.line(pl, [left[0] + 20, y], [right[0] - 20, y + 8], 8.0, wood, 0.6, f"r7-riostra{i}{k}")
            A.line(pl, [left[0] + 34, base + 60], [right[0] - 40, foot - 30], 6.0, wood, 0.5, f"r7-aspa{i}")
        else:
            end = low[-2] if side > 0 else low[1]
            other = low[1] if side > 0 else low[-2]
            wall_x = end[0] + side * 150
            for k, reach in enumerate((0.9, 0.55)):
                tip = end + (other - end) * reach + [0, 20 + k * 36]
                A.line(pl, [wall_x, base + 46 + k * 66], tip, 19.0 - k * 4, wood, 0.74, f"r7-voladizo{i}{k}")
                pl.dab(tip, 17.0, INK, 0.65, 0.0, seed=f"r7-testa{i}{k}", stretch=1.1)
            A.line(pl, [wall_x - side * 40, base + 300], (end + other) / 2 + [0, 56], 15.0, wood, 0.7,
                   f"r7-torna{i}")
        if n % 4 == 1:
            x = right[0] - 20 if side > 0 else left[0] + 20
            c = np.array([x, base + 200])
            if sc.free(c, 50, 120):
                A.lantern(sc, pl, f"colgado{i}", c, 34.0, cord=c[1] - (right if side > 0 else left)[1] - 96)
    # Paredes de la chimenea: la roca por detrás de cada cara vertical.
    for i, d, pts in sc.of("pared"):
        outward = 1.0 if pts[:, 0].mean() > 2400 else -1.0
        inner = pts + [outward * 11, 0]
        if inner[0, 1] > inner[-1, 1]:
            inner = inner[::-1]
        far_side = [inner[-1] + [outward * 60, 220], inner[-1] + [outward * 190, 60],
                    (inner[0] + inner[-1]) / 2 + [outward * 160, 0], inner[0] + [outward * 200, 40],
                    inner[0] + [outward * 90, -110]]
        rock(f"cara{i}", np.vstack([inner, far_side]), 0.40, DUSK, (inner[-1, 1] + 80, inner[-1, 1] + 220), 7)
    for i, d, pts in sc.of("rama"):
        top = sc.under(i)
        end = top[3]
        foot = end + [-190, 330]
        crag = C.peak(sc.r(f"cumbre{i}"), foot[0] - 40, foot[1] - 40, foot[1] + 800, 420, -0.1, 4, 0.34)
        C.mountain(sc, f"cumbre{i}", crag, INDIGO, 0.46, "axe", INK, (foot[1] + 330, foot[1] + 760), jag=12, moss=moss)
        C.branch(sc, pl, f"pino{i}", foot + [0, 10], end, 44, L.mix(L.UMBER, INK, 0.5), 0.8, 2)
        C.branch(sc, pl, f"pino2{i}", sc.fork, top[len(top) // 2 + 3], 18, L.mix(L.UMBER, INK, 0.5), 0.72, 3)
    for i, d, pts in sc.of("alero"):
        base = sc.under(i)[:, 1].max()
        mid = pts[:, 0].mean()
        crag = C.peak(sc.r("mirador"), mid, base + 325, base + 1100, 520, 0.05, 3, 0.6)
        C.mountain(sc, "mirador", crag, INDIGO, 0.44, "axe", INK, (base + 700, base + 1060), jag=11, moss=moss)
        A.roof(sc, pl, "mirador", d, (50, 70, 112), 330)
        A.line(pl, [pts[0, 0] - 55, base + 326], [pts[-1, 0] + 55, base + 330], 19.0, L.mix(WOOD, INK, 0.4), 0.8,
               "r7-suelo")
        C.halo(pl, (mid, base + 190), 160, (236, 160, 70), 0.4)
    # La pagoda de la cumbre, sobre su propio pico, junto a la meta.
    summit = C.peak(sc.r("pico-pagoda"), 520, 820, 2500, 640, -0.05, 4, 0.36)
    C.mountain(sc, "pico-pagoda", summit, DUSK, 0.30, "drip", INK, (1700, 2420), jag=18, moss=moss)
    pagoda(sc, pl, "pagoda", 520, 870, 320.0, 4)
    for k, c in enumerate([(2000, 560), (880, 1500), (4420, 2760), (3150, 3350)]):
        if sc.free(c, 80, 200):
            A.lantern(sc, pl, f"vuelo{k}", c, 40.0, cord=170.0)
    # Al pie: peñas oscuras y mar de nubes.
    for k, (x, top_y, width) in enumerate([(240, 3150, 900), (1180, 3500, 700), (2650, 3450, 800), (4900, 3300, 900)]):
        out = C.mountain(sc, f"base{k}", C.peak(r, x, top_y, h + 500, width, 0.08 * (-1) ** k, 4, 0.34), DEEP, 0.55,
                         "axe", INK, (h - 330, h - 60), jag=20, moss=moss)
        p = C.on_ridge(sc, out, 1, f"b{k}", (0.02, 0.3))
        if p and sc.free(p[0] + [0, -140], 110, 80):
            L.pine(pl, f"r7-base{k}", p[0] + [0, 10], 300, (-1.0) ** k)
    C.mist_band(sc, h - 260, 0.75, False, 150, 5)
    for k, c in enumerate([(850, 3700), (2050, 3850), (3300, 3780), (4350, 3900), (4300, 1750), (700, 2950),
                           (3500, 1500), (1000, 330)]):
        clouds(sc, pl, f"r7-nube{k}", c, 520.0, (86, 90, 136), 0.55)
    for k, (x, y, s) in enumerate([(3480, 700, 52), (3640, 600, 40), (3820, 540, 30)]):
        L.crane(pl, f"r7-grulla{k}", x, y, s, -1.0, 0.9)
