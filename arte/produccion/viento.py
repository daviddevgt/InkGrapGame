"""Máscaras de viento: qué parte de cada lámina puede moverse, cómo y con qué desfase.

Se vuelve a ejecutar la pintura a tamaño diminuto y se anota por dónde pasa el pincel
dentro de cada función de vegetación, agua, farol o ave. Las láminas no se tocan: el
juego desplaza sus píxeles al dibujarlas (view/shaders/wind.gdshader).

Cada máscara es RGB: R cuánto se mueve, G qué clase de movimiento (× 24), B desfase.
"""
import contextlib
import zlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

import laminas as L

SCALE = 1 / 6.0     # píxeles de máscara por píxel del mundo
# Clases: el sombreador usa los mismos números.
CANE, TREE, GRASS, HANG, SWING, BIRD, WATER, FALL, CLOUD = range(1, 10)
STATIC = 0


def phase_of(name):
    return (zlib.crc32(str(name).encode()) % 997) / 997.0


class Recorder:
    def __init__(self):
        self.stack = []      # (clase, peso(punto, fracción del trazo), desfase)
        self.layers = {}     # id(Plate) -> arrays
        self.patched = []

    def layer(self, plate, size, margin):
        w = int(np.ceil((size[0] + margin * 2) * SCALE))
        h = int(np.ceil((size[1] + margin * 2) * SCALE))
        self.layers[id(plate)] = {"w": np.zeros((h, w), np.float32), "k": np.zeros((h, w), np.uint8),
                                  "p": np.zeros((h, w), np.float32), "margin": margin, "size": size}
        return self.layers[id(plate)]

    @contextlib.contextmanager
    def inside(self, kind, weight, phase):
        self.stack.append((kind, weight, phase))
        try:
            yield
        finally:
            self.stack.pop()

    def put(self, data, mask_box, mask, kind, weight, phase):
        x0, y0 = mask_box
        h, w = mask.shape
        ys, xs = slice(y0, y0 + h), slice(x0, x0 + w)
        value = mask * weight
        better = value > data["w"][ys, xs]
        data["w"][ys, xs][better] = value[better]
        data["k"][ys, xs][better] = kind
        data["p"][ys, xs][better] = phase

    def polygon(self, data, points, kind, weight, phase, grow=0.0):
        """Rellena una forma (en el mundo) con un peso."""
        pts = (np.asarray(points, float) + data["margin"]) * SCALE
        height, width = data["w"].shape
        pad = int(grow * SCALE) + 2
        x0, y0 = np.maximum(np.floor(pts.min(0)).astype(int) - pad, 0)
        x1 = min(int(np.ceil(pts[:, 0].max())) + pad, width)
        y1 = min(int(np.ceil(pts[:, 1].max())) + pad, height)
        if x1 <= x0 or y1 <= y0:
            return
        img = Image.new("L", (x1 - x0, y1 - y0), 0)
        draw = ImageDraw.Draw(img)
        draw.polygon([tuple(q - (x0, y0)) for q in pts], fill=255)
        if grow:
            draw.line([tuple(q - (x0, y0)) for q in np.vstack([pts, pts[:1]])], fill=255,
                      width=max(int(grow * SCALE * 2), 1))
        self.put(data, (x0, y0), np.asarray(img, np.float32) / 255.0, kind, weight, phase)

    def stroke(self, data, points, widths, kind, weight, phase):
        """Marca una pincelada (en el mundo), tramo a tramo, con su peso en cada punto."""
        p = np.asarray(points, float)
        if len(p) < 2:
            return
        w = np.interp(np.linspace(0, 1, len(p)), np.linspace(0, 1, len(widths)), np.asarray(widths, float))
        dense = [p[0]]
        wide = [w[0]]
        along = [0.0]
        for i in range(len(p) - 1):
            n = max(int(np.linalg.norm(p[i + 1] - p[i]) / 24.0), 1)
            for k in range(1, n + 1):
                t = k / n
                dense.append(p[i] + (p[i + 1] - p[i]) * t)
                wide.append(w[i] + (w[i + 1] - w[i]) * t)
                along.append((i + t) / (len(p) - 1))
        for a in range(len(dense) - 1):
            q0, q1 = dense[a], dense[a + 1]
            half = max(wide[a], wide[a + 1]) / 2 + 7.0
            d = q1 - q0
            n = np.array([-d[1], d[0]]) / max(np.linalg.norm(d), 1e-6) * half
            t = d / max(np.linalg.norm(d), 1e-6) * half * 0.6
            value = float(np.clip(weight((q0 + q1) / 2, along[a]), 0.0, 1.0))
            if value > 0.01:
                self.polygon(data, [q0 - t + n, q1 + t + n, q1 + t - n, q0 - t - n], kind, value, phase)

    # ------------------------------------------------------------ enganches

    def patch(self, owner, name, replacement):
        real = getattr(owner, name)
        self.patched.append((owner, name, real))
        setattr(owner, name, replacement(real))

    def restore(self):
        for owner, name, real in reversed(self.patched):
            setattr(owner, name, real)
        self.patched = []

    def around(self, owner, name, context):
        """context(args) -> (clase, peso, desfase) mientras se ejecuta esa función."""
        if not hasattr(owner, name):
            return

        def wrap(real):
            def call(*args, **kwargs):
                with self.inside(*context(*args, **kwargs)):
                    return real(*args, **kwargs)
            return call
        self.patch(owner, name, wrap)

    def watch_plates(self):
        rec = self

        def brush(real):
            def call(plate, points, widths, color, opacity, dry=0.0, dry_end=None, seed=0, ragged=1.2):
                data = rec.layers.get(id(plate))
                if data is not None:
                    text = str(seed)
                    if "pendola" in text:
                        rec.stroke(data, points, widths, HANG, lambda q, u: np.sin(u * np.pi) * 0.7, phase_of(text))
                    elif rec.stack and not any(s in text for s in ("poste", "brazo", "anilla")):
                        kind, weight, phase = rec.stack[-1]
                        if kind == HANG:
                            root = np.asarray(points[0], float)
                            drop = max(np.asarray(points, float)[:, 1].max() - root[1], 1.0)
                            rec.stroke(data, points, widths, kind, lambda q, u: (q[1] - root[1]) / drop, phase)
                        elif kind != STATIC:
                            rec.stroke(data, points, widths, kind, weight, phase)
                return real(plate, points, widths, color, opacity, dry, dry_end, seed=seed, ragged=ragged)
            return call
        self.patch(L.Plate, "brush", brush)

        def dab(real):
            def call(plate, point, size, color, opacity, angle=0.0, seed=0, stretch=1.7):
                data = rec.layers.get(id(plate))
                if data is not None and rec.stack and rec.stack[-1][0] != STATIC:
                    kind, weight, phase = rec.stack[-1]
                    q = np.asarray(point, float)
                    rec.stroke(data, [q - [size * stretch / 2, 0], q + [size * stretch / 2, 0]], [size, size], kind,
                               weight, phase)
                return real(plate, point, size, color, opacity, angle, seed=seed, stretch=stretch)
            return call
        self.patch(L.Plate, "dab", dab)

        def mass(real):
            def call(plate, name, polygon, *args, **kwargs):
                outline = real(plate, name, polygon, *args, **kwargs)
                data = rec.layers.get(id(plate))
                # Solo las masas que son parte de un farol: la roca no se mueve.
                if data is not None and rec.stack and rec.stack[-1][0] == SWING:
                    kind, weight, phase = rec.stack[-1]
                    rec.polygon(data, outline, kind, float(np.clip(weight(outline.mean(0), 0.5), 0, 1)), phase, 8.0)
                return outline
            return call
        self.patch(L.Plate, "mass", mass)

    def finish(self, data, keep):
        """Suaviza, aparta lo que sostiene algo jugable y devuelve la imagen.
        keep: [(puntos del mundo, radio inmóvil, radio a partir del que se mueve del todo)]."""
        w = ndimage.maximum_filter(data["w"], 3)
        w = ndimage.gaussian_filter(w, 1.6)
        # Desfase y clase se extienden hacia fuera: el borde difuminado se mueve igual.
        known = data["w"] > 0.01
        if known.any():
            index = ndimage.distance_transform_edt(~known, return_distances=False, return_indices=True)
            kind = data["k"][index[0], index[1]]
            phase = data["p"][index[0], index[1]]
        else:
            kind, phase = data["k"], data["p"]
        ys, xs = np.nonzero(w > 0.004)
        if len(ys):
            world = np.stack([xs, ys], 1) / SCALE - data["margin"]
            for points, still, free in keep:
                d, _ = cKDTree(points).query(world)
                w[ys, xs] *= np.clip((d - still) / (free - still), 0.0, 1.0)
        w[w < 0.012] = 0.0
        rgb = np.dstack([w * 255.0, kind.astype(np.float32) * 24.0, phase * 255.0])
        return Image.fromarray(np.clip(rgb + 0.5, 0, 255).astype(np.uint8))
