"""El nombre del juego, trazo a trazo.

Cada letra son pinceladas en su orden de escritura, sobre una caja de 200 de altura
(línea base en y=200, altura de las minúsculas en y=82). El grosor sigue la presión:
se apoya el pincel, se carga la bajada y se afina al levantar.
"""
import numpy as np
from scipy import ndimage

from taller import BERMELLON, PAPEL, TINTA, Sheet, rng

# (puntos, grosores, sequedad inicial, sequedad final)
LETTERS = {
    "I": (92, [
        ([(8, 34), (34, 17), (68, 8), (86, 12)], [9, 25, 27, 7], 0.05, 0.45),
        ([(52, 15), (48, 66), (37, 132), (30, 180), (28, 193)], [34, 31, 29, 40, 25], 0.0, 0.22),
        ([(0, 196), (28, 201), (54, 190), (72, 175)], [20, 28, 15, 3], 0.1, 0.65),
    ]),
    "n": (118, [
        ([(10, 94), (27, 88), (25, 135), (16, 196)], [10, 37, 28, 17], 0.0, 0.35),
        ([(25, 140), (46, 101), (72, 85), (87, 99), (85, 140), (80, 180), (91, 196), (112, 177)],
         [6, 10, 23, 36, 29, 31, 28, 3], 0.05, 0.3),
    ]),
    "k": (112, [
        ([(18, 6), (38, 1), (33, 62), (23, 134), (16, 190), (14, 201)], [13, 38, 31, 27, 27, 11], 0.0, 0.3),
        ([(96, 86), (88, 100), (61, 128), (29, 149)], [8, 29, 19, 6], 0.1, 0.5),
        ([(42, 140), (60, 160), (78, 188), (94, 199), (122, 181)], [8, 20, 38, 31, 2], 0.0, 0.55),
    ]),
    "G": (150, [
        ([(129, 42), (118, 14), (83, 7), (41, 28), (14, 78), (10, 128), (24, 173), (61, 200), (101, 192),
          (123, 168)], [17, 22, 20, 28, 43, 48, 42, 31, 22, 12], 0.0, 0.3),
        ([(60, 118), (88, 112), (124, 104), (144, 107)], [8, 24, 29, 11], 0.15, 0.4),
        ([(125, 106), (128, 142), (122, 182), (112, 222), (92, 248)], [29, 33, 26, 14, 2], 0.0, 0.75),
    ]),
    "r": (92, [
        ([(8, 96), (28, 87), (25, 134), (17, 191), (16, 201)], [10, 36, 28, 25, 11], 0.0, 0.3),
        ([(25, 140), (45, 102), (69, 84), (88, 87), (94, 104)], [6, 14, 27, 33, 12], 0.05, 0.3),
    ]),
    "a": (122, [
        ([(83, 98), (59, 84), (31, 98), (13, 137), (14, 177), (33, 197), (58, 189), (82, 160)],
         [12, 20, 24, 36, 38, 28, 17, 6], 0.0, 0.2),
        ([(87, 83), (92, 100), (85, 142), (81, 181), (92, 199), (116, 183), (130, 164)],
         [14, 34, 29, 30, 30, 14, 2], 0.0, 0.5),
    ]),
    "p": (120, [
        ([(7, 95), (29, 86), (24, 140), (15, 206), (6, 262), (-3, 298)], [11, 37, 31, 25, 16, 3], 0.0, 0.72),
        ([(25, 125), (49, 94), (77, 84), (100, 104), (103, 140), (84, 178), (54, 196), (20, 187)],
         [6, 14, 24, 39, 40, 30, 21, 7], 0.05, 0.4),
    ]),
}
# El sello firma el título: junto a la última letra, apoyado en la línea base.
SEAL_AT = (786, 136)   # esquina en la hoja, antes de aplicar la escala de 0,74
SEAL_SIZE = 70
KERNING = {("I", "n"): -2, ("n", "k"): 4, ("G", "r"): -6, ("r", "a"): -8, ("a", "p"): -4}
SPACE = 62
SLANT = 0.13


def title(scale=1.0, seal=True):
    r = rng("titulo")
    text = "Ink Grap"
    x, placed, previous = 0.0, [], None
    for ch in text:
        if ch == " ":
            x += SPACE
            previous = None
            continue
        x += KERNING.get((previous, ch), 0)
        # La mano no repite: cada letra se desvía un poco.
        placed.append((ch, x, r.uniform(-4, 4)))
        x += LETTERS[ch][0] + 8
        previous = ch
    pad = 46
    width, height = int((x + 120) * scale + pad * 2), int(320 * scale + pad * 2)
    sheet = Sheet(width, height)
    strokes = []
    for index, (ch, ox, oy) in enumerate(placed):
        for number, (pts, widths, dry, dry_end) in enumerate(LETTERS[ch][1]):
            moved = [(pad + (ox + px + (200 - py) * SLANT) * scale, pad + (py + oy) * scale) for px, py in pts]
            strokes.append((moved, [w * scale * 1.04 for w in widths], dry, dry_end, f"{ch}{index}{number}"))
    # Halo de papel bajo la tinta, para separarla del paisaje.
    halo = Sheet(width, height)
    for pts, widths, _, _, seed in strokes:
        halo.brush(pts, [w + 20 * scale for w in widths], PAPEL, 0.55, seed="h" + seed, ragged=2.0, pool=0.0)
    sheet.put(halo, 0, 0)
    for pts, widths, dry, dry_end, seed in strokes:
        sheet.brush(pts, widths, TINTA, 1.0, dry * 1.1, min(dry_end * 1.15 + 0.08, 0.86), seed=seed)
    # Salpicaduras del último levantamiento.
    last_x = pad + (x + 22) * scale
    for k, (dx, dy, size) in enumerate([(14, 178, 17), (38, 160, 8), (33, 192, 5), (52, 171, 3.5)]):
        sheet.dab(last_x + dx * scale, pad + dy * scale, size * scale, TINTA, 0.95,
                  r.uniform(-0.5, 0.1), seed=f"gota{k}", stretch=1.15)
    if seal:
        mark = seal_mark(int(SEAL_SIZE * scale))
        sheet.put(mark, SEAL_AT[0] * scale / 0.74, SEAL_AT[1] * scale / 0.74)
    return sheet


def seal_mark(size, glyph="墨", font="/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"):
    """Sello tallado: «tinta» en blanco sobre bermellón, impreso a mano."""
    from PIL import Image, ImageDraw, ImageFont
    from taller import SS, fbm, noise
    sheet = Sheet(size + 8, size + 8)
    # Contorno de piedra gastada: lados que no son rectos y esquinas romas.
    r = rng("sello-borde")
    lo, hi = 3.5, size + 4.5
    corners = [(lo, lo), (hi, lo), (hi, hi), (lo, hi)]
    outline = []
    for i, (a, b) in enumerate(zip(corners, corners[1:] + corners[:1])):
        a, b = np.array(a), np.array(b)
        for t in np.linspace(0.06, 0.94, 8):
            outline.append(a + (b - a) * t + r.uniform(-0.9, 0.9, 2))
    sheet.wash(outline, BERMELLON, 0.96, 0.96, edge=0.0, grain=0.14, soft=0.35, seed="sello")
    n = size * SS
    carve = Image.new("L", (n, n), 0)
    ImageDraw.Draw(carve).text((n / 2, n / 2), glyph, font=ImageFont.truetype(font, int(n * 0.8)),
                               fill=255, anchor="mm")
    # El tallado ensancha los trazos finos para que el carácter se lea en pequeño.
    m = ndimage.grey_dilation(np.asarray(carve, float) / 255.0, size=(2, 2))
    gy, gx = np.mgrid[0:n, 0:n]
    m *= np.clip((fbm(gx / 14.0, gy / 14.0) - 0.08) * 6.0, 0, 1)
    off = 4 * SS
    area = sheet.rgb[off: off + n, off: off + n]
    area[:] = area * (1 - m[..., None]) + np.array(PAPEL, float) * m[..., None]
    # La pasta no prende por igual: calvas pequeñas y zonas más cargadas.
    h, w = sheet.a.shape
    gy, gx = np.mgrid[0:h, 0:w] / SS
    sheet.a *= 1 - 0.4 * np.clip((noise(gx / 1.7 + 5.0, gy / 1.7) - 0.77) * 5, 0, 1)
    sheet.a *= 0.84 + 0.16 * np.clip((fbm(gx / 11.0 + 2.0, gy / 11.0) - 0.25) * 2.4, 0, 1)
    sheet.rgb *= (0.9 + 0.18 * fbm(gx / 17.0, gy / 17.0 + 8.0))[..., None]
    return sheet
