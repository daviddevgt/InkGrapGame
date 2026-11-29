#!/usr/bin/env python3
"""Lo que anima el menú, sin repintar el título ni la portada:

    ./arte/produccion/menu.py

- titulo_orden.png: en qué momento se escribe cada punto del título (R) y dónde está el
  sello (G).
- portada_viento.png y portada_fondo.png: qué se mueve en la portada y a qué distancia.
- content/menu.json: puntos donde salpica el pincel y flota la barca.

Las posiciones de las piezas son las de portada.cover(): si cambian allí, cambiarlas aquí.
"""
import json
import pathlib

import numpy as np
from PIL import Image
from scipy import ndimage

import letras
import paisaje
import portada
import viento as V
from taller import MALAQUITA, SS, Sheet, spline

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/arte"
DATA = ROOT / "game/content/menu.json"
TITLE_SCALE = 0.74


def title():
    """Repite la escritura del título y anota el orden de sus pinceladas."""
    strokes, splashes = [], []
    real = Sheet.brush

    def spy(sheet, points, widths, *args, **kwargs):
        seed = str(kwargs.get("seed", ""))
        if not seed.startswith("h"):
            (splashes if seed.startswith("gota") else strokes).append(
                (np.asarray(points, float), np.asarray(widths, float)))
        return real(sheet, points, widths, *args, **kwargs)
    Sheet.brush = spy
    try:
        sheet = letras.title(TITLE_SCALE)
    finally:
        Sheet.brush = real
    painted = np.asarray(sheet.image(), float)
    stored = np.asarray(Image.open(OUT / "titulo.png").convert("RGBA"), float)
    if painted.shape != stored.shape or np.abs(painted - stored).mean() > 1.0:
        print("AVISO: titulo.png no coincide con letras.py; el orden puede no ajustar")
    h, w = painted.shape[:2]
    gy, gx = np.mgrid[0:h, 0:w]
    core = np.full((h, w), np.inf)
    halo = np.full((h, w), np.inf)
    paths = [spline(p, 2.0) for p, _ in strokes]
    # Los trazos largos tardan más, aunque no en proporción: el pincel acelera.
    spans = np.array([max(np.linalg.norm(np.diff(path, axis=0), axis=1).sum(), 1.0) ** 0.6 for path, _ in paths])
    starts = np.r_[0.0, np.cumsum(spans)] / spans.sum() * 0.90
    ends = []
    for i, ((path, knots), (points, widths)) in enumerate(zip(paths, strokes)):
        run = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
        run /= max(run[-1], 1.0)
        wide = np.interp(knots, np.linspace(0, len(points) - 1, len(widths)), widths)
        for (x, y), u, width in zip(path, run, wide):
            when = starts[i] + (starts[i + 1] - starts[i]) * u
            for target, radius in ((core, width / 2 + 2.5), (halo, width / 2 + 17.0)):
                r = int(radius) + 1
                x0, x1 = max(int(x) - r, 0), min(int(x) + r + 1, w)
                y0, y1 = max(int(y) - r, 0), min(int(y) + r + 1, h)
                if x1 <= x0 or y1 <= y0:
                    continue
                inside = np.hypot(gx[y0:y1, x0:x1] - x, gy[y0:y1, x0:x1] - y) <= radius
                part = target[y0:y1, x0:x1]
                part[inside] = np.minimum(part[inside], when)
        ends.append([round(float(path[-1, 0])), round(float(path[-1, 1])), round(float(starts[i + 1]), 3)])
    for points, widths in splashes:
        x, y = points.mean(0)
        inside = np.hypot(gx - x, gy - y) <= widths.max() + 8
        core[inside] = np.minimum(core[inside], 0.92)
    order = np.where(np.isfinite(core), core, halo)
    known = np.isfinite(order)
    index = ndimage.distance_transform_edt(~known, return_distances=False, return_indices=True)
    order = order[index[0], index[1]]
    # El sello: la mancha bermellón junto a la última letra.
    side = int(letras.SEAL_SIZE * TITLE_SCALE) + 8
    sx, sy = [int(v * TITLE_SCALE / 0.74) for v in letras.SEAL_AT]
    seal = np.zeros((h, w))
    pad = 8     # margen para que el sello pueda crecer al estamparse
    seal[max(sy - pad, 0): sy + side + pad, max(sx - pad, 0): sx + side + pad] = 1.0
    rgb = np.dstack([order * 255.0, seal * 255.0, np.zeros((h, w))])
    Image.fromarray(np.clip(rgb + 0.5, 0, 255).astype(np.uint8)).save(OUT / "titulo_orden.png", optimize=True)
    return {"trazos": ends, "gotas": [round(float(v)) for v in splashes[0][0].mean(0)],
            "sello": [sx + side / 2, sy + side / 2, side / 2]}


# ---------------------------------------------------------------- portada

MASK = 0.25


def placed(element, x, y, scale=1.0, flip=False):
    """Cobertura de una pieza colocada como en portada.cover(), en píxeles de la imagen."""
    sheet, anchor, _ = element
    image = sheet.image()
    if flip:
        image = image.transpose(Image.FLIP_LEFT_RIGHT)
        anchor = (sheet.w - anchor[0], anchor[1])
    image = image.resize((max(int(sheet.w * scale), 1), max(int(sheet.h * scale), 1)), Image.LANCZOS)
    canvas = Image.new("L", (portada.W, portada.H), 0)
    left = int(round(x - anchor[0] * scale)) + portada.WING
    top = int(round(y - anchor[1] * scale))
    canvas.paste(image.getchannel("A"), (left, top))
    return np.asarray(canvas, np.float32) / 255.0


def plane_alpha(paint):
    page = portada.Plane()
    paint(page)
    return page.a.reshape(portada.H, SS, portada.W, SS).mean((1, 3)).astype(np.float32)


def cover():
    h, w = int(portada.H * MASK), int(portada.W * MASK)
    weight = np.zeros((h, w), np.float32)
    kind = np.zeros((h, w), np.uint8)
    phase = np.zeros((h, w), np.float32)
    depth = np.full((h, w), 0.4, np.float32)
    yy, xx = np.mgrid[0:portada.H, 0:portada.W].astype(np.float32)
    xx -= portada.WING

    def small(a):
        return np.asarray(Image.fromarray(a.astype(np.float32)).resize((w, h), Image.BILINEAR))

    def add(alpha, k, local, name, grow=9):
        m = ndimage.maximum_filter(small((alpha > 0.04).astype(np.float32)), max(int(grow * MASK), 1) * 2 + 1)
        value = m * np.clip(small(local if np.ndim(local) else np.full(alpha.shape, local, np.float32)), 0, 1)
        # Lo que se pinta después queda delante.
        better = (value >= weight) & (value > 0.01)
        weight[better] = value[better]
        kind[better] = k
        phase[better] = V.phase_of(name)

    def far(alpha, d):
        a = small(np.clip(alpha * 3.0, 0, 1))
        depth[:] = depth * (1 - a) + d * a

    far(plane_alpha(portada.far_plane), 0.12)
    far(plane_alpha(portada.mid_plane), 0.34)
    far(plane_alpha(portada.near_plane), 0.62)

    add(placed(paisaje.birds("portada-aves", 300, 100), 930, 78, 0.72), V.BIRD, 1.0, "aves", 16)
    for name, element, at in [("agua", paisaje.water("portada-agua", 1400, 220), (-60, 612)),
                              ("agua-i", paisaje.water("portada-agua-izquierda", 620, 220), (-430, 612)),
                              ("agua-d", paisaje.water("portada-agua-derecha", 520, 220), (1200, 612))]:
        alpha = placed(element, *at)
        far(alpha, 0.7)
        add(alpha, V.WATER, 1.0, name)
    # El agua solo se ve donde nada la tapa: rocas, pabellón, cañas y orillas no ondulan.
    def rocks(page):
        paisaje.rock(page, 40, 800, 250, 90, "portada-esquina", MALAQUITA)
        paisaje.rock(page, -218, 804, 300, 104, "portada-orilla", MALAQUITA)
    cover_up = [plane_alpha(portada.crag), plane_alpha(portada.pine), plane_alpha(rocks),
                placed(paisaje.pavilion("portada-pabellon"), 862, 614, 0.64),
                placed(paisaje.bamboo("portada-bambu", 330), 55, 816, 0.82),
                placed(paisaje.bamboo("portada-bambu-ala", 300), -232, 812, 0.86, True)]
    hidden = np.clip(sum(small(a) for a in cover_up) * 2.5, 0, 1)
    hidden = ndimage.maximum_filter(hidden, 3)
    weight[kind == V.WATER] *= 1.0 - hidden[kind == V.WATER]
    far(placed(paisaje.pavilion("portada-pabellon"), 862, 614, 0.64), 0.56)
    boat = placed(paisaje.boat("portada-barca"), 625, 712, 0.62)
    far(boat, 0.78)
    add(boat, V.BIRD, 1.0, "barca", 20)
    ys, xs = np.nonzero(boat > 0.2)
    hull = [int(np.median(xs)) - portada.WING, int(np.percentile(ys, 93))]
    far(plane_alpha(portada.crag), 0.92)
    pine = plane_alpha(portada.pine)
    far(pine, 1.0)
    # Del pino solo se mecen las copas; el tronco y las raíces quedan quietos.
    pads = [(996, 349, 58, 23), (1056, 336, 44, 19), (1030, 289, 52, 21), (1098, 216, 62, 27),
            (1190, 224, 52, 22), (1144, 202, 40, 18), (1054, 400, 34, 14), (1222, 366, 44, 19),
            (1254, 288, 56, 24), (1258, 416, 46, 20)]
    for n, (cx, cy, rx, ry) in enumerate(pads):
        d = np.hypot((xx - cx) / (rx * 1.5), (yy - cy) / (ry * 1.8))
        add(pine * (d < 1.0), V.TREE, np.clip(1.25 - d, 0, 1).astype(np.float32), f"copa{n}", 12)
    for name, size, x, y, s, flip in [("bambu", 330, 55, 816, 0.82, False), ("ala", 300, -232, 812, 0.86, True)]:
        element = paisaje.bamboo("portada-bambu" if name == "bambu" else "portada-bambu-ala", size)
        alpha = placed(element, x, y, s, flip)
        far(alpha, 1.0)
        rows = np.nonzero(alpha.max(1) > 0.1)[0]
        up = np.clip((y - yy) / max(y - rows.min(), 1), 0, 1) ** 1.3
        add(alpha, V.CANE, up.astype(np.float32) * 0.8, name, 12)
    for n, (x, y) in enumerate([(1044, 733), (1236, 668), (1010, 770)]):
        d = (np.abs(xx - x) < 48) & (yy < y + 6) & (yy > y - 46)
        add(d.astype(np.float32), V.GRASS, np.clip((y + 6 - yy) / 40, 0, 1).astype(np.float32), f"hierba{n}", 4)

    soft = ndimage.gaussian_filter(weight, 1.4)
    known = weight > 0.01
    index = ndimage.distance_transform_edt(~known, return_distances=False, return_indices=True)
    rgb = np.dstack([soft * 255.0, kind[index[0], index[1]].astype(np.float32) * 24.0,
                     phase[index[0], index[1]] * 255.0])
    Image.fromarray(np.clip(rgb + 0.5, 0, 255).astype(np.uint8)).save(OUT / "portada_viento.png", optimize=True)
    # Muy suavizado: la profundidad no debe cortar ninguna silueta al desplazarse.
    d = ndimage.gaussian_filter(depth, 9.0)
    Image.fromarray(np.clip(d * 255 + 0.5, 0, 255).astype(np.uint8)).convert("RGB").save(
        OUT / "portada_fondo.png", optimize=True)
    return {"barca": [hull[0] + portada.WING, hull[1]], "ala": portada.WING}


def main():
    data = {"titulo": title(), "portada": cover()}
    DATA.write_text(json.dumps(data, separators=(",", ":")) + "\n", encoding="utf-8")
    print(json.dumps(data["portada"]), len(data["titulo"]["trazos"]), "trazos")


if __name__ == "__main__":
    main()
