#!/usr/bin/env python3
"""La letra del juego, pintada con el mismo pincel que el título.

    ./arte/produccion/alfabeto.py                     genera la fuente
    ./arte/produccion/alfabeto.py --muestra ARCHIVO   además, una lámina de prueba

Cada signo es un esqueleto de pinceladas sobre la caja de `letras.py`: línea base en
y=200, altura de las mayúsculas en y=0, de las minúsculas en y=82 y rasgos
descendentes hasta y=262. El grosor sale de la dirección del trazo y de la presión.
Cada pincelada se pinta con `Sheet.brush` y su contorno se convierte en una fuente
TrueType, para que el motor la escriba a cualquier tamaño.
"""
import pathlib
import sys

import contourpy
import numpy as np
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

from taller import SS, TINTA, Sheet, rng, spline

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/fuentes/InkGrapPincel.ttf"

UNIT = 3.6          # unidades de fuente por unidad del esqueleto
ASCENT, DESCENT = 940, 300
WEIGHT = 27.0       # grosor de la bajada
STRETCH = 1.10      # el signo se abre a lo ancho para que el grosor no lo ahogue
SLANT = 0.13        # la misma inclinación que el título
BEARING = 8.0       # aire a cada lado
SPACE = 62.0
OVERHANG = {"j": 34.0}   # rasgos que se meten bajo el signo anterior
SCALE = 1.6         # píxeles por unidad al pintar (el pincel trabaja a SS veces más)


def dot(x, y, size=1.0):
    return ("punto", [(x - 3 * size, y - 5 * size), (x + 2 * size, y + 5 * size)], size)


def ring(cx, cy, rx, ry, start=-100, sweep=-368):
    """Óvalo de una sola pincelada, de arriba hacia la izquierda."""
    a = np.radians(np.linspace(start, start + sweep, 11))
    return [(cx + np.cos(t) * rx, cy + np.sin(t) * ry) for t in a]


# Mayúsculas, minúsculas, cifras y signos. Una lista de trazos por signo.
G = {}

# ------------------------------------------------------------------ mayúsculas
G["A"] = [[(66, 2), (40, 90), (4, 200)], [(66, 2), (90, 100), (122, 198)], [(30, 136), (66, 130), (98, 134)]]
G["B"] = [[(20, 4), (18, 100), (14, 198)], [(10, 14), (52, 2), (84, 22), (82, 62), (52, 88), (22, 96)],
          [(22, 96), (70, 94), (98, 122), (94, 168), (62, 192), (14, 196)]]
G["C"] = [[(108, 34), (84, 6), (46, 12), (16, 52), (10, 112), (24, 170), (58, 198), (90, 190), (112, 164)]]
G["D"] = [[(20, 4), (18, 100), (14, 198)], [(10, 12), (58, 4), (100, 38), (110, 98), (94, 160), (54, 192), (12, 196)]]
G["E"] = [[(22, 6), (19, 100), (16, 196)], [(14, 12), (54, 6), (90, 6)], [(18, 98), (48, 93), (76, 94)],
          [(14, 194), (54, 194), (96, 188)]]
G["F"] = [[(22, 6), (19, 100), (14, 200)], [(14, 12), (54, 6), (92, 8)], [(18, 100), (48, 95), (76, 98)]]
G["G"] = [[(108, 34), (84, 6), (46, 12), (16, 52), (10, 112), (24, 170), (58, 198), (92, 188), (104, 164)],
          [(66, 118), (94, 112), (122, 112)], [(104, 112), (106, 156), (102, 198)]]
G["H"] = [[(20, 2), (17, 100), (13, 200)], [(100, 2), (97, 100), (95, 200)], [(18, 104), (58, 97), (96, 98)]]
G["I"] = [[(30, 6), (27, 100), (22, 196)], [(4, 12), (32, 5), (56, 8)], [(0, 194), (26, 196), (50, 188)]]
G["J"] = [[(66, 6), (66, 100), (58, 166), (36, 196), (10, 188), (4, 164)], [(36, 12), (66, 5), (94, 8)]]
G["K"] = [[(20, 2), (17, 100), (13, 200)], [(96, 8), (60, 62), (20, 112)], [(46, 90), (68, 146), (106, 196)]]
G["L"] = [[(24, 4), (20, 100), (15, 192)], [(12, 192), (50, 196), (92, 184)]]
G["M"] = [[(24, 6), (14, 100), (6, 200)], [(24, 10), (46, 66), (66, 128)], [(66, 128), (90, 66), (112, 6)],
          [(112, 10), (122, 100), (132, 198)]]
G["N"] = [[(18, 4), (16, 100), (12, 200)], [(18, 8), (58, 98), (102, 192)], [(106, 2), (103, 100), (101, 196)]]
G["O"] = [ring(62, 100, 52, 97)]
G["P"] = [[(20, 4), (18, 100), (13, 202)], [(10, 14), (56, 2), (94, 26), (94, 76), (62, 106), (20, 110)]]
G["Q"] = [ring(62, 100, 52, 97), [(70, 146), (94, 184), (128, 214)]]
G["R"] = G["P"] + [[(44, 108), (72, 150), (106, 198)]]
G["S"] = [[(94, 30), (68, 6), (30, 14), (18, 50), (38, 82), (76, 104), (96, 142), (80, 182), (46, 198), (8, 176)]]
G["T"] = [[(4, 20), (48, 8), (112, 6)], [(62, 12), (57, 100), (50, 200)]]
G["U"] = [[(20, 4), (13, 100), (18, 164), (46, 196), (78, 184), (98, 142)], [(104, 4), (99, 100), (101, 198)]]
G["V"] = [[(8, 6), (34, 100), (58, 196)], [(114, 6), (88, 100), (58, 196)]]
G["W"] = [[(8, 6), (24, 100), (42, 196)], [(42, 196), (62, 116), (82, 50)], [(82, 50), (96, 120), (112, 196)],
          [(112, 196), (136, 100), (156, 6)]]
G["X"] = [[(12, 8), (56, 96), (104, 196)], [(106, 6), (60, 98), (6, 198)]]
G["Y"] = [[(8, 6), (32, 60), (60, 104)], [(112, 6), (86, 62), (60, 104)], [(60, 104), (56, 150), (52, 200)]]
G["Z"] = [[(12, 14), (56, 6), (104, 8)], [(104, 10), (58, 100), (12, 192)], [(10, 192), (56, 196), (108, 184)]]

# ------------------------------------------------------------------ minúsculas
G["a"] = [[(76, 100), (52, 84), (24, 98), (10, 138), (14, 178), (34, 196), (58, 184), (76, 156)],
          [(82, 84), (78, 130), (76, 180), (86, 198), (104, 182)]]
G["b"] = [[(22, 0), (18, 70), (14, 140), (14, 196)],
          [(16, 130), (38, 96), (64, 86), (84, 108), (86, 146), (68, 182), (40, 197), (14, 190)]]
G["c"] = [[(82, 104), (62, 84), (32, 92), (12, 130), (14, 174), (38, 197), (66, 190), (86, 168)]]
G["d"] = [[(78, 104), (54, 84), (26, 98), (11, 138), (14, 178), (34, 196), (58, 184), (76, 156)],
          [(90, 0), (82, 70), (76, 140), (78, 184), (88, 198), (104, 182)]]
G["e"] = [[(16, 146), (50, 138), (80, 122), (74, 92), (48, 83), (22, 100), (11, 140), (18, 178), (42, 197),
           (68, 191), (86, 170)]]
G["f"] = [[(80, 14), (58, 2), (42, 24), (36, 70), (32, 140), (24, 202)], [(8, 96), (36, 90), (68, 90)]]
G["g"] = [[(78, 102), (54, 84), (26, 98), (11, 136), (16, 174), (36, 188), (60, 176), (76, 150)],
          [(84, 84), (80, 140), (74, 206), (58, 246), (30, 260), (8, 244)]]
G["h"] = [[(22, 0), (18, 80), (12, 200)], [(16, 142), (36, 102), (62, 84), (80, 98), (79, 140), (76, 180),
          (84, 198), (98, 186)]]
G["i"] = [[(26, 88), (21, 140), (19, 180), (28, 198), (44, 184)], dot(32, 40)]
G["j"] = [[(46, 88), (42, 150), (34, 220), (16, 254), (-8, 252)], dot(52, 40)]
G["k"] = [[(22, 0), (18, 80), (12, 200)], [(78, 88), (52, 120), (18, 146)], [(36, 136), (58, 172), (86, 197)]]
G["l"] = [[(28, 0), (23, 80), (18, 164), (24, 196), (46, 186)]]
G["m"] = [[(18, 86), (16, 140), (12, 200)], [(16, 134), (32, 98), (52, 84), (66, 100), (64, 148), (60, 198)],
          [(64, 134), (80, 98), (100, 84), (116, 100), (114, 146), (112, 184), (122, 198), (136, 186)]]
G["n"] = [[(20, 86), (17, 140), (12, 200)], [(17, 138), (36, 100), (62, 84), (80, 98), (79, 140), (76, 180),
          (84, 198), (98, 186)]]
G["o"] = [ring(48, 141, 38, 56)]
G["p"] = [[(20, 86), (17, 150), (10, 220), (5, 264)],
          [(17, 130), (38, 96), (64, 86), (84, 108), (86, 146), (68, 182), (42, 196), (16, 188)]]
G["q"] = [[(78, 102), (54, 84), (26, 98), (11, 136), (16, 176), (36, 192), (60, 178), (76, 150)],
          [(84, 84), (79, 140), (74, 210), (76, 250), (98, 240)]]
G["r"] = [[(20, 86), (17, 140), (12, 200)], [(16, 136), (34, 100), (56, 85), (76, 92), (80, 108)]]
G["s"] = [[(70, 100), (50, 84), (24, 92), (18, 114), (34, 132), (60, 146), (72, 170), (56, 192), (32, 198), (8, 182)]]
G["t"] = [[(40, 36), (35, 100), (30, 166), (38, 196), (66, 184)], [(8, 94), (38, 88), (70, 88)]]
G["u"] = [[(20, 86), (14, 140), (17, 182), (36, 197), (58, 184), (76, 152)],
          [(82, 84), (78, 130), (76, 180), (86, 198), (102, 184)]]
G["v"] = [[(8, 90), (26, 142), (44, 196)], [(84, 86), (68, 144), (44, 196)]]
G["w"] = [[(8, 90), (18, 142), (32, 196)], [(32, 196), (46, 142), (62, 100)], [(62, 100), (70, 146), (84, 196)],
          [(84, 196), (106, 142), (120, 86)]]
G["x"] = [[(10, 90), (42, 142), (78, 196)], [(80, 88), (46, 140), (6, 198)]]
G["y"] = [[(18, 88), (14, 136), (20, 176), (40, 188), (62, 174), (78, 144)],
          [(86, 84), (80, 140), (72, 208), (54, 248), (28, 260), (8, 244)]]
G["z"] = [[(12, 94), (46, 87), (78, 89)], [(78, 90), (46, 140), (12, 192)], [(10, 192), (44, 196), (84, 186)]]

# ----------------------------------------------------------------------- cifras
G["0"] = [ring(52, 100, 42, 96)]
G["1"] = [[(18, 50), (38, 30), (58, 6)], [(58, 8), (54, 100), (49, 198)]]
G["2"] = [[(16, 48), (30, 14), (62, 4), (88, 24), (86, 62), (54, 116), (14, 190)], [(14, 192), (52, 194), (96, 186)]]
G["3"] = [[(18, 30), (48, 6), (78, 12), (88, 42), (70, 78), (38, 96)],
          [(38, 96), (74, 102), (94, 134), (86, 174), (52, 197), (12, 180)]]
G["4"] = [[(70, 6), (42, 70), (8, 138)], [(8, 138), (58, 136), (106, 130)], [(76, 56), (72, 130), (66, 200)]]
G["5"] = [[(32, 10), (24, 52), (18, 96)], [(30, 12), (62, 6), (92, 8)],
          [(18, 96), (52, 82), (82, 98), (94, 136), (80, 178), (46, 197), (12, 182)]]
G["6"] = [[(80, 10), (46, 34), (22, 80), (12, 132), (22, 178), (50, 197), (80, 182), (90, 146), (72, 112),
           (44, 108), (18, 128)]]
G["7"] = [[(12, 16), (50, 8), (96, 8)], [(96, 10), (66, 80), (36, 198)]]
G["8"] = [ring(52, 52, 33, 47), ring(50, 148, 41, 50)]
G["9"] = [[(86, 72), (62, 96), (32, 92), (14, 60), (26, 24), (54, 5), (82, 20), (90, 62), (82, 126), (58, 176),
           (24, 198)]]

# ----------------------------------------------------------------------- signos
G["."] = [dot(18, 186)]
G[","] = [dot(22, 182), [(25, 190), (18, 212), (6, 228)]]
G[":"] = [dot(26, 106), dot(18, 186)]
G[";"] = [dot(28, 106), dot(22, 182), [(25, 190), (18, 212), (6, 228)]]
G["·"] = [dot(20, 130)]
G["…"] = [dot(18, 186), dot(62, 186), dot(106, 186)]
G["!"] = [[(38, 4), (31, 70), (23, 140)], dot(18, 188)]
G["¡"] = [dot(38, 96), [(31, 142), (24, 204), (18, 258)]]
G["?"] = [[(14, 44), (30, 12), (60, 4), (82, 24), (80, 58), (52, 90), (40, 114), (36, 142)], dot(32, 188)]
G["¿"] = [dot(64, 96), [(60, 142), (56, 168), (30, 198), (14, 226), (22, 252), (50, 262), (78, 240)]]
G["-"] = [[(10, 134), (32, 129), (56, 128)]]
G["–"] = [[(8, 134), (44, 129), (84, 128)]]
G["—"] = [[(6, 134), (62, 128), (128, 128)]]
G["−"] = [[(10, 130), (46, 126), (86, 126)]]
G["_"] = [[(6, 218), (50, 218), (96, 214)]]
G["+"] = [[(8, 130), (48, 126), (90, 126)], [(53, 84), (49, 128), (45, 172)]]
G["="] = [[(10, 108), (48, 104), (86, 104)], [(8, 152), (46, 148), (84, 148)]]
G["/"] = [[(70, 0), (42, 104), (8, 216)]]
G["\\"] = [[(14, 0), (40, 104), (70, 216)]]
G["("] = [[(52, 0), (26, 46), (16, 106), (20, 166), (38, 214)]]
G[")"] = [[(20, 0), (40, 46), (46, 106), (32, 166), (4, 214)]]
G["["] = [[(30, 6), (24, 106), (18, 206)], [(30, 10), (48, 8)], [(18, 204), (38, 204)]]
G["]"] = [[(36, 6), (30, 106), (24, 206)], [(16, 10), (36, 8)], [(4, 204), (24, 204)]]
G["<"] = [[(76, 80), (44, 106), (10, 128)], [(10, 128), (40, 150), (70, 176)]]
G[">"] = [[(14, 80), (46, 104), (78, 128)], [(78, 128), (44, 152), (8, 176)]]
G["'"] = [[(30, 6), (25, 30), (18, 52)]]
G['"'] = [[(30, 6), (25, 30), (18, 52)], [(66, 6), (61, 30), (54, 52)]]
G["’"] = G["'"]
G["‘"] = G["'"]
G["“"] = G['"']
G["”"] = G['"']
G["«"] = [[(46, 96), (28, 118), (12, 138)], [(12, 138), (24, 158), (38, 174)],
          [(88, 96), (70, 118), (54, 138)], [(54, 138), (66, 158), (80, 174)]]
G["»"] = [[(18, 96), (34, 118), (46, 138)], [(46, 138), (28, 158), (8, 174)],
          [(60, 96), (76, 118), (88, 138)], [(88, 138), (70, 158), (50, 174)]]
G["%"] = [ring(30, 42, 22, 32), [(112, 6), (66, 100), (18, 196)], ring(96, 160, 22, 34)]
G["&"] = [[(100, 198), (60, 150), (32, 96), (30, 36), (54, 8), (76, 30), (66, 70), (30, 104), (12, 146), (26, 188),
           (58, 196), (84, 166), (96, 122)]]
G["#"] = [[(46, 30), (36, 110), (24, 190)], [(92, 30), (82, 110), (70, 190)], [(14, 78), (60, 74), (106, 72)],
          [(8, 146), (54, 142), (100, 140)]]
G["*"] = [[(48, 30), (46, 60), (44, 90)], [(20, 44), (46, 60), (72, 78)], [(74, 42), (46, 60), (18, 78)]]
G["@"] = [ring(66, 120, 26, 30), [(92, 90), (90, 140), (112, 148), (126, 110), (108, 68), (70, 54), (28, 74),
          (12, 126), (28, 176), (68, 196), (108, 186)]]
G["|"] = [[(32, 0), (26, 106), (20, 216)]]
G["×"] = [[(16, 96), (46, 128), (76, 162)], [(78, 96), (46, 130), (12, 162)]]


def acute(x, y):
    return [(x - 12, y + 24), (x, y + 11), (x + 18, y - 2)]


# Letras con marca: la letra base más su acento, centrado sobre ella.
for plain, marked, x in [("a", "á", 48), ("e", "é", 48), ("o", "ó", 52), ("u", "ú", 52)]:
    G[marked] = G[plain] + [acute(x, 30)]
G["í"] = [G["i"][0], acute(34, 30)]
G["ü"] = G["u"] + [dot(36, 44, 0.8), dot(76, 44, 0.8)]


def wave(x, y, half=34):
    return [(x - half, y + 12), (x - half * 0.45, y - 3), (x + half * 0.1, y + 6), (x + half * 0.55, y + 11),
            (x + half, y - 6)]


G["ñ"] = G["n"] + [wave(54, 46)]
# En las mayúsculas la letra se encoge para dejar sitio a la marca sin subir la línea.
for plain, marked, x in [("A", "Á", 66), ("E", "É", 56), ("I", "Í", 34), ("O", "Ó", 66), ("U", "Ú", 64),
                         ("N", "Ñ", 62)]:
    low = []
    for item in G[plain]:
        points = item[1] if isinstance(item, tuple) else item
        low.append([(px, 200 - (200 - py) * 0.84) for px, py in points])
    G[marked] = low + [wave(x, -22) if marked == "Ñ" else acute(x, -28)]
G["Ü"] = [[(px, 200 - (200 - py) * 0.84) for px, py in s] for s in G["U"]] + [dot(42, -10, 0.8), dot(88, -10, 0.8)]


def strokes_of(char):
    """Trazos de un signo como (puntos, grosores, sequedad final)."""
    out = []
    for n, item in enumerate(G[char]):
        if isinstance(item, tuple):
            _, pts, size = item
            out.append((np.array(pts, float) * [STRETCH, 1.0],
                        [WEIGHT * size * 0.8, WEIGHT * size * 1.28, WEIGHT * size * 0.72], 0.0))
            continue
        path, _ = spline(np.array(item, float) * [STRETCH, 1.0], 3.0)
        length = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
        total = max(length[-1], 1.0)
        count = max(int(total / 13) + 1, 3)
        at = np.linspace(0, total, count)
        pts = np.stack([np.interp(at, length, path[:, k]) for k in (0, 1)], 1)
        tangent = np.gradient(pts, axis=0)
        tangent /= np.maximum(np.linalg.norm(tangent, axis=1, keepdims=True), 1e-6)
        # La bajada carga el pincel; los horizontales y las subidas lo aligeran.
        down = np.abs(tangent[:, 1]) * np.where(tangent[:, 1] > 0, 1.0, 0.68)
        # Se apoya, se carga y se afina al levantar.
        press = np.interp(at / total, [0.0, 0.12, 0.45, 0.76, 1.0], [0.82, 1.2, 0.92, 1.02, 0.42])
        r = rng(f"ancho{char}{n}")
        widths = WEIGHT * (0.6 + 0.64 * down) * press * r.uniform(0.93, 1.07, count)
        out.append((pts, list(widths), r.uniform(0.38, 0.62) if total > 90 else 0.2))
    return out


def simplify(points, tolerance):
    """Douglas-Peucker sin recursión."""
    keep = np.zeros(len(points), bool)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        a, b = stack.pop()
        if b - a < 2:
            continue
        base = points[b] - points[a]
        rel = points[a + 1: b] - points[a]
        norm = np.hypot(*base)
        if norm < 1e-6:
            dist = np.hypot(rel[:, 0], rel[:, 1])
        else:
            dist = np.abs(base[0] * rel[:, 1] - base[1] * rel[:, 0]) / norm
        i = int(np.argmax(dist))
        if dist[i] > tolerance:
            keep[a + 1 + i] = True
            stack += [(a, a + 1 + i), (a + 1 + i, b)]
    return points[keep]


def outline(char):
    """Pinta el signo y devuelve (contornos en unidades de fuente, avance)."""
    strokes = strokes_of(char)
    # La caja del signo se mide sin inclinar, para que el espaciado sea parejo.
    left = min(float((p[:, 0] - np.array(w).max() * 0.42).min()) for p, w, _ in strokes)
    right = max(float((p[:, 0] + np.array(w).max() * 0.42).max()) for p, w, _ in strokes)
    left += OVERHANG.get(char, 0.0)
    pad_x, pad_y = 60.0, 80.0
    width = int((right - left + pad_x * 2 + 60) * SCALE)
    sheet = Sheet(width, int((290 + pad_y * 2) * SCALE))
    for n, (pts, widths, dry_end) in enumerate(strokes):
        moved = np.stack([pts[:, 0] - left + pad_x + (200 - pts[:, 1]) * SLANT, pts[:, 1] + pad_y], 1) * SCALE
        sheet.brush(moved, [w * SCALE for w in widths], TINTA, 1.0, 0.0, dry_end, seed=f"letra{char}{n}",
                    ragged=1.15, pool=0.0)
    alpha = np.pad(sheet.a, 2)
    lines = contourpy.contour_generator(z=alpha).lines(0.42)
    contours = []
    for line in lines:
        x, y = line[:, 0], line[:, 1]
        area = 0.5 * np.sum(x[:-1] * y[1:] - x[1:] * y[:-1])
        # Fuera las motas: a tamaño de texto solo ensucian.
        if abs(area) < (SS * SCALE) ** 2 * 7:
            continue
        line = simplify(line[:-1], SS * SCALE * 0.35)
        if len(line) < 4:
            continue
        units = (line - 2) / (SS * SCALE)
        fx = (units[:, 0] - pad_x + BEARING) * UNIT
        fy = (200 + pad_y - units[:, 1]) * UNIT
        contours.append((abs(area), area, np.stack([fx, fy], 1)))
    # TrueType quiere los contornos exteriores en sentido horario (con la y hacia arriba).
    biggest = max(contours, key=lambda c: c[0])[2]
    x, y = biggest[:, 0], biggest[:, 1]
    flip = np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y) > 0
    shapes = [c[2][::-1] if flip else c[2] for c in contours]
    advance = (right - left + BEARING * 2) * UNIT
    return shapes, int(round(advance))


def build():
    order = [".notdef", "space"] + [f"u{ord(c):04X}" for c in G]
    glyphs, metrics = {}, {}
    empty = TTGlyphPen(None).glyph()
    glyphs[".notdef"], metrics[".notdef"] = empty, (int(SPACE * UNIT), 0)
    glyphs["space"], metrics["space"] = empty, (int(SPACE * UNIT), 0)
    cmap = {32: "space", 160: "space"}
    for char in G:
        name = f"u{ord(char):04X}"
        shapes, advance = outline(char)
        pen = TTGlyphPen(None)
        for shape in shapes:
            pts = [(int(round(x)), int(round(y))) for x, y in shape]
            pen.moveTo(pts[0])
            for p in pts[1:]:
                pen.lineTo(p)
            pen.closePath()
        glyphs[name] = pen.glyph()
        metrics[name] = (advance, int(round(min(s[:, 0].min() for s in shapes))))
        cmap[ord(char)] = name
    font = FontBuilder(1000, isTTF=True)
    font.setupGlyphOrder(order)
    font.setupCharacterMap(cmap)
    font.setupGlyf(glyphs)
    font.setupHorizontalMetrics(metrics)
    font.setupHorizontalHeader(ascent=ASCENT, descent=-DESCENT)
    font.setupNameTable({"familyName": "Ink Grap Pincel", "styleName": "Regular"})
    font.setupOS2(sTypoAscender=ASCENT, sTypoDescender=-DESCENT, sTypoLineGap=0,
                  usWinAscent=ASCENT, usWinDescent=DESCENT)
    font.setupPost()
    # Fecha fija: repetir la generación da el mismo archivo.
    font.updateHead(created=0, modified=0)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    font.font.recalcTimestamp = False
    font.save(OUT)
    print("pintada:", OUT.name, len(G), "signos,", OUT.stat().st_size // 1024, "KB")


def sample(path):
    from PIL import Image, ImageDraw, ImageFont
    lines = [("ABCDEFGHIJKLMNOPQRSTUVWXYZ", 54), ("abcdefghijklmnopqrstuvwxyz  0123456789", 54),
             ("ÁÉÍÓÚÑáéíóúüñ ¿? ¡! .,:; · - − + / () % «» \"'", 54),
             ("Continuar   Páginas   Opciones   Créditos   Salir", 46),
             ("Reintentar desde el descanso. Al seguir, el intento empieza de nuevo.", 32),
             ("Agarre: tocar para alternar (en vez de mantener) · Intentos: 128", 24),
             ("El puente de las nueve vueltas · Sensibilidad del tirón", 18)]
    image = Image.new("RGB", (1500, 600), (233, 218, 182))
    draw = ImageDraw.Draw(image)
    y = 20
    for text, size in lines:
        draw.text((24, y), text, font=ImageFont.truetype(str(OUT), size), fill=TINTA)
        y += int(size * 1.45)
    image.save(path)


if __name__ == "__main__":
    build()
    if "--muestra" in sys.argv:
        sample(sys.argv[sys.argv.index("--muestra") + 1])
