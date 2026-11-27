"""r5-01 · El puente de las nueve vueltas: puentes de artesano entre peñas, al atardecer."""
import numpy as np

import arquitectura as A
import comun as C
import laminas as L

PAL = dict(OCHRE=(170, 116, 68), SIENNA=(150, 76, 52), STONE=(90, 94, 124), PINE=(52, 76, 70))
DUSK = [(86, 92, 134), (170, 116, 92)]
ROSE = [(150, 100, 116), (110, 106, 140)]
WARM = [(168, 110, 68), (108, 92, 112)]
WOOD = (130, 76, 48)
# Tipo de cada puente según su trazo.
KIND = {0: "arco", 1: "pilotes", 3: "voladizo", 4: "colgante", 5: "voladizo", 6: "pilotes", 7: "arco",
        8: "voladizo", 9: "colgante", 10: "voladizo", 11: "pilotes", 12: "arco", 13: "arco"}


def crag(sc, name, x, top, width, colors=WARM, tone=0.46, base=None, lean=0.0):
    base = min(base or top + 700, sc.h + 60)
    poly = C.peak(sc.r(name), x, top, base, width, lean, 4, 0.42)
    out = C.mountain(sc, name, poly, colors, tone, "axe", melt=(top + (base - top) * 0.55, base), jag=13,
                     moss=L.mix(L.PINE, L.ROCK_INK, 0.2), detail=1.2)
    C.tufts(sc, sc.near, name + "h", C.on_ridge(sc, out, 3, name, (0, 0.3)), L.mix(L.SAGE, L.ROCK_INK, 0.4))
    return out


def bridge(sc, i):
    pl = sc.near
    d = sc.strokes[i]
    kind = KIND[i]
    top = sc.under(i)
    left, right = top[0], top[-1]
    base = top[:, 1].max()
    r = sc.r(f"puente{i}")
    ink = L.mix(WOOD, L.ROCK_INK, 0.5)
    name = f"{sc.id}-p{i}"
    if kind == "arco":
        # Dos estribos de piedra y un arco de dovelas bajo el tablero.
        for k, (end, side) in enumerate(((left, -1), (right, 1))):
            crag(sc, f"estribo{i}-{k}", end[0] + side * 30, end[1] + 40, 400 + 40 * k, DUSK, base=base + 800)
        deck_top, low = A.deck(sc, pl, f"p{i}", d, WOOD, 40)
        foot = base + 250
        for lift, w, op in ((0, 24.0, 0.7), (34, 9.0, 0.5)):
            arch = [[left[0] - 20, foot + lift], [left[0] + (right[0] - left[0]) * 0.18, base + 118 + lift],
                    [(left[0] + right[0]) / 2, base + 74 + lift],
                    [right[0] - (right[0] - left[0]) * 0.18, base + 118 + lift], [right[0] + 20, foot + lift]]
            pl.brush(arch, [w * 0.6, w, w * 0.85, w, w * 0.6], ink, op, 0.08, 0.3, seed=f"{name}arco{lift}",
                     ragged=1.2)
        line = np.array([[left[0] - 20, foot], [left[0] + (right[0] - left[0]) * 0.18, base + 118],
                         [(left[0] + right[0]) / 2, base + 74], [right[0] - (right[0] - left[0]) * 0.18, base + 118],
                         [right[0] + 20, foot]])
        for k in range(2, len(low) - 2, 3):
            y = np.interp(low[k, 0], line[:, 0], line[:, 1])
            A.line(pl, low[k] + [0, 4], [low[k, 0], y], 7.0, ink, 0.55, f"{name}mont{k}")
    elif kind == "pilotes":
        deck_top, low = A.deck(sc, pl, f"p{i}", d, (118, 84, 62), 46)
        ground = base + 430
        for k, u in enumerate((3, 9, 16, 22)):
            x = low[u, 0]
            lean = (k - 1.5) * 22
            for off, w in ((-12, 12.0), (14, 8.0)):
                pl.brush([[x + off, low[u, 1] + 6], [x + off + lean * 0.5, (low[u, 1] + ground) / 2],
                          [x + off + lean, ground + r.uniform(-30, 40)]], [w, w * 0.85, 1.5], ink, 0.66, 0.1, 0.65,
                         seed=f"{name}pie{k}{off}", ragged=1.5)
        for f in (0.3, 0.62):
            y = base + 46 + (ground - base) * f
            A.line(pl, [left[0] + 10, y + r.uniform(-14, 14)], [right[0] - 10, y + r.uniform(-14, 14)], 8.0, ink, 0.5,
                   f"{name}travesano{f}")
        A.line(pl, [left[0] + 30, base + 80], [right[0] - 40, base + 300], 5.0, ink, 0.4, f"{name}diag")
        crag(sc, f"zocalo{i}", (left[0] + right[0]) / 2 + r.uniform(-60, 60), ground - 70, right[0] - left[0] + 170,
             ROSE, 0.40, ground + 380)
    elif kind == "voladizo":
        # Vigas escalonadas que salen de una peña a un lado.
        side = -1.0 if (i in (3, 8, 10)) else 1.0
        near_end, far_end = (left, right) if side < 0 else (right, left)
        crag(sc, f"muro{i}", near_end[0] + side * 150, near_end[1] - 70, 360, WARM if i % 2 else DUSK, 0.48,
             near_end[1] + 820, -side * 0.1)
        deck_top, low = A.deck(sc, pl, f"p{i}", d, (150, 88, 50), 42)
        root = np.array([near_end[0] + side * 60, base + 60])
        for k, reach in enumerate((0.78, 0.52, 0.28)):
            tip = np.array([near_end[0] + (far_end[0] - near_end[0]) * reach, base + 52 + k * 30])
            A.line(pl, root + [0, k * 42], tip, 20.0 - k * 3, ink, 0.7, f"{name}viga{k}")
            pl.dab(tip, 18.0, L.ROCK_INK, 0.6, 0.0, seed=f"{name}testa{k}", stretch=1.1)
        A.line(pl, [near_end[0] + side * 30, base + 330], [near_end[0] + (far_end[0] - near_end[0]) * 0.5, base + 86],
               17.0, ink, 0.66, f"{name}tornapunta")
    else:
        # Pasarela colgante: postes de piedra, dos maromas y péndolas.
        for k, (end, side) in enumerate(((left, -1), (right, 1))):
            crag(sc, f"hito{i}-{k}", end[0] + side * 100, end[1] + 30, 250, ROSE, 0.42, end[1] + 640)
            post = [end[0] + side * 34, end[1] - 6]
            A.line(pl, [post[0], post[1] + 10], [post[0] + side * 12, post[1] + 150], 22.0, ink, 0.72,
                   f"{name}poste{k}")
        deck_top, low = A.deck(sc, pl, f"p{i}", d, (110, 76, 54), 30)
        for sag, w in ((120, 7.0), (190, 5.0)):
            rope = [[left[0] - 40, left[1] + 40], [left[0] + (right[0] - left[0]) * 0.3, base + sag],
                    [right[0] - (right[0] - left[0]) * 0.3, base + sag], [right[0] + 40, right[1] + 40]]
            pl.brush(rope, [w, w * 0.8, w * 0.8, w], L.ROCK_INK, 0.55, 0.15, 0.4, seed=f"{name}maroma{sag}",
                     ragged=1.6)
        for k in range(2, len(low) - 2, 2):
            pl.brush([low[k] + [0, 6], [low[k, 0] + r.uniform(-8, 8), base + r.uniform(150, 195)]], [3.0, 2.0],
                     L.ROCK_INK, 0.42, seed=f"{name}pendola{k}")


def willow(sc, name, x, y, h, side):
    pl = sc.near
    r = sc.r(name)
    wood = L.mix(L.UMBER, L.ROCK_INK, 0.55)
    trunk = [[x, y + 30], [x + side * h * 0.08, y - h * 0.3], [x - side * h * 0.02, y - h * 0.55],
             [x + side * h * 0.2, y - h * 0.78]]
    C.bark(sc, pl, name + "t", trunk, [h * 0.09, h * 0.06, h * 0.04, h * 0.015], wood, 0.7)
    for k in range(46):
        root = np.array(trunk[2 + (k % 2)]) + r.normal(0, [h * 0.17, h * 0.07])
        drop = r.uniform(0.25, 0.62) * h
        sway = side * r.uniform(0.03, 0.2) * h
        mid = root + [sway * 0.8, -h * 0.07]
        pl.brush([root, mid, mid + [sway * 0.5, drop * 0.45], mid + [sway * 0.3, drop]], [2.2, 1.8, 1.2, 0.4],
                 L.mix((118, 132, 74), L.ROCK_INK, r.uniform(0, 0.4)), r.uniform(0.35, 0.62), seed=f"{name}{k}")


def far(sc):
    r = sc.r("lejos")
    sky = [(0.12, (900, 120, 1500, 900)), (0.2, (3500, 60, 1700, 760)), (0.09, (2100, 330, 1900, 1100)),
           (0.24, (-50, 400, 2100, 800)), (0.22, (4150, 620, 2400, 900)), (0.14, (1500, 880, 2300, 760)),
           (0.12, (2900, 1100, 2500, 900))]
    for k, (tone, (x, top, base, width)) in enumerate(sky):
        poly = C.peak(r, x, top, base, width, r.uniform(-0.1, 0.1), 4, 0.3)
        C.mountain(sc, f"monte{k}", poly, DUSK if k % 2 else ROSE, tone, "hemp", far=True,
                   melt=(top + (base - top) * 0.45, base), detail=0.7)
    C.mist_band(sc, 1750, 0.65, True, 170, 1)
    C.mist_band(sc, 2350, 0.55, True, 140, 2)
    # Un arco remoto, diminuto: la escala del recorrido.
    pl = sc.far
    ink = L.mix(WOOD, L.ROCK_INK, 0.3)
    for k, (x, y, w) in enumerate([(3800, 1800, 330), (380, 1330, 250)]):
        pl.brush([[x - w, y + 90], [x - w * 0.5, y + 18], [x, y - 8], [x + w * 0.5, y + 18], [x + w, y + 90]],
                 [6.0, 14.0, 12.0, 14.0, 6.0], ink, 0.35, seed=f"{sc.id}-remoto{k}")
        for u in np.linspace(-0.8, 0.8, 9):
            A.line(pl, [x + u * w, y - 8 + u * u * 80 - 26], [x + u * w, y - 8 + u * u * 90], 4.0, ink, 0.3,
                   f"{sc.id}-remoto{k}{u:.2f}")


def near(sc):
    pl = sc.near
    h = sc.h
    moss = L.mix(L.PINE, L.ROCK_INK, 0.2)
    # Los acantilados que enmarcan la hoya, a ambos lados.
    walls = [
        ("izq", [[-120, 900], [150, 800], [300, 1050], [250, 1350], [470, 1560], [420, 1900], [640, 2150],
                 [560, 2420], [820, 2640], [820, h + 90], [-120, h + 90]], DUSK, 0.44),
        ("der", [[4180, 330], [3900, 420], [3760, 700], [3830, 980], [3640, 1150], [3720, 1520], [3500, 1800],
                 [3620, 2150], [3430, 2450], [3500, h + 90], [4180, h + 90]], WARM, 0.42),
        ("fondo", [[1350, 2870], [1330, 2520], [1500, 2380], [1560, 2480], [1760, 2430], [1900, 2640],
                   [2300, 2700], [2500, 2870]], ROSE, 0.3)]
    for name, poly, colors, tone in walls:
        out = C.mountain(sc, name, np.array(poly, float), colors, tone, "axe", melt=(h - 520, h - 120), jag=30,
                         moss=moss)
        C.tufts(sc, pl, name + "h", C.on_ridge(sc, out, 7, name, (0, 0.5)), moss, 1.4)
    L.pine(pl, "r5-pino-izq", [150, 830], 330, 1.0)
    L.pine(pl, "r5-pino-der", [3930, 450], 300, -1.0)
    for i, d, pts in sc.of("repisa", "rama"):
        bridge(sc, i)
    # El pabellón del mirador, sobre su peña.
    for i, d, pts in sc.of("alero"):
        base = sc.under(i)[:, 1].max()
        crag(sc, f"mirador{i}", pts[:, 0].mean(), base + 330, 520, DUSK, 0.40, base + 1050)
        A.roof(sc, pl, f"mirador{i}", d, (84, 104, 140), 350)
        floor = base + 346
        for k, (dy, w) in enumerate([(0, 20.0), (24, 11.0)]):
            A.line(pl, [pts[0, 0] - 60 + k * 14, floor + dy], [pts[-1, 0] + 60 - k * 14, floor + dy], w,
                   L.mix(WOOD, L.ROCK_INK, 0.5), 0.72, f"{sc.id}-terraza{i}{k}")
    for k, (x, y, s, side) in enumerate([(170, 2050, 460, 1), (3620, 1850, 420, -1), (1560, 2500, 300, -1),
                                         (3150, 2560, 330, -1)]):
        if sc.free((x + side * s * 0.15, y - s * 0.5), s * 0.28, 60):
            willow(sc, f"{sc.id}-sauce{k}", x, y, s, float(side))
    L.pine(pl, "r5-pino-hoya", [1950, 2650], 240, -1.0)
    C.pool(sc, "rio", 200, 3900, h - 380, 380, L.AZURE)
    for k, (x, y, rx, ry) in enumerate([(460, h - 90, 300, 150), (2750, h - 70, 240, 90), (3800, h - 130, 320, 190)]):
        C.mountain(sc, f"ribera{k}", C.boulder(sc.r(f"rib{k}"), (x, y), rx, ry), [(86, 80, 108), (140, 96, 76)], 0.56,
                   "axe", melt=(y + 30, y + 130), moss=moss)
    r = sc.r("juncos")
    for n in range(26):
        x = r.choice([760, 1180, 2120, 3250]) + r.normal(0, 130)
        C.tufts(sc, pl, f"junco{n}", [[x, h - r.uniform(40, 190)]], L.mix(L.SAGE, L.UMBER, 0.45), 1.7)
    for k, (x, y, rx, ry) in enumerate([(1100, h - 420, 700, 130), (2800, h - 360, 600, 120), (2100, 1150, 360, 80)]):
        C.clear(pl, (x, y), rx, ry, 0.65, 50 + k)
    for k, (x, y, s, side) in enumerate([(2900, 420, 52, -1.0), (3080, 350, 40, -1.0)]):
        L.crane(pl, f"r5-grulla{k}", x, y, s, side, 0.85)
