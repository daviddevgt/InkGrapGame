"""Taller de pintura: pincel de cerdas, aguadas y granulado sobre capas transparentes.

Todo se genera desde cero con NumPy, SciPy y Pillow. Se pinta al doble de tamaño
y se reduce al guardar.
"""
import pathlib
import zlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

SS = 2  # sobremuestreo

TINTA = (23, 22, 22)
BERMELLON = (176, 58, 42)
INDIGO = (47, 74, 107)
AZURITA = (58, 100, 130)
MALAQUITA = (68, 108, 86)
OCRE = (132, 96, 56)
GRIS = (76, 76, 76)
PAPEL = (240, 228, 196)
PIGMENTS = {"tinta": GRIS, "azurita": AZURITA, "malaquita": MALAQUITA, "ocre": OCRE}


def rng(name):
    return np.random.default_rng(zlib.crc32(str(name).encode()))


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


_TABLE = np.random.default_rng(7).random((512, 512))


def noise(x, y):
    """Ruido de valor continuo entre 0 y 1."""
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = _TABLE[xi % 512, yi % 512]
    b = _TABLE[(xi + 1) % 512, yi % 512]
    c = _TABLE[xi % 512, (yi + 1) % 512]
    d = _TABLE[(xi + 1) % 512, (yi + 1) % 512]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(x, y, octaves=4):
    out, gain, total = 0.0, 1.0, 0.0
    for i in range(octaves):
        out = out + noise(x * 2 ** i + i * 17.3, y * 2 ** i + i * 5.7) * gain
        total += gain
        gain *= 0.55
    return out / total


def spline(points, step):
    """Catmull-Rom por los puntos dados, muestreada cada `step` píxeles."""
    p = np.asarray(points, float)
    if len(p) == 2:
        p = np.array([p[0], (p[0] + p[1]) / 2, p[1]])
    ext = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out, knots = [], []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1: i + 3]
        n = max(int(np.linalg.norm(p2 - p1) / step * 1.5), 4)
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ** 2
                          + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
        knots.append(i - 1 + t[:, 0])
    out.append(p[-1:])
    knots.append(np.array([len(p) - 1.0]))
    return np.vstack(out), np.concatenate(knots)


class Sheet:
    """Hoja transparente. Las coordenadas son las del tamaño final."""

    def __init__(self, w, h):
        self.w, self.h = int(w), int(h)
        self.rgb = np.zeros((self.h * SS, self.w * SS, 3))
        self.a = np.zeros((self.h * SS, self.w * SS))

    def _over(self, x0, y0, color, alpha):
        h, w = alpha.shape
        ys, xs = slice(y0, y0 + h), slice(x0, x0 + w)
        under = self.a[ys, xs]
        out = alpha + under * (1 - alpha)
        col = np.broadcast_to(np.asarray(color, float), alpha.shape + (3,))
        mixed = col * alpha[..., None] + self.rgb[ys, xs] * (under * (1 - alpha))[..., None]
        self.rgb[ys, xs] = mixed / np.maximum(out, 1e-6)[..., None]
        self.a[ys, xs] = out

    def brush(self, points, widths, color=TINTA, opacity=1.0, dry=0.0, dry_end=None, seed=0,
              ragged=1.0, pool=0.35):
        """Pincelada. widths: grosor en cada punto. dry/dry_end: pincel seco al inicio y al final."""
        pts = np.asarray(points, float) * SS
        path, knots = spline(pts, 0.8)
        seg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
        total = max(seg[-1], 1.0)
        width = np.interp(knots, np.linspace(0, len(pts) - 1, len(widths)), np.asarray(widths, float) * SS)
        reach = width.max() / 2 + 6
        x0, y0 = np.maximum(np.floor(path.min(0) - reach).astype(int), 0)
        x1 = min(int(np.ceil(path[:, 0].max() + reach)), self.w * SS)
        y1 = min(int(np.ceil(path[:, 1].max() + reach)), self.h * SS)
        if x1 <= x0 or y1 <= y0:
            return
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        dist, near = cKDTree(path).query(np.stack([gx, gy], -1), distance_upper_bound=reach)
        inside = np.isfinite(dist)
        near = np.where(inside, near, 0)
        tangent = np.gradient(path, axis=0)
        tangent /= np.maximum(np.linalg.norm(tangent, axis=1, keepdims=True), 1e-6)
        dx, dy = gx - path[near, 0], gy - path[near, 1]
        side = tangent[near, 0] * dy - tangent[near, 1] * dx
        s = seg[near]
        half = np.maximum(width[near] / 2, 0.6)
        k = (zlib.crc32(str(seed).encode()) % 9973) * 0.37
        wobble = (fbm(s / (11.0 * SS) + k, np.sign(side) * 9.0 + k) - 0.5) * 2
        grit = (noise(s / (2.2 * SS) + k, np.sign(side) * 31.0) - 0.5) * 2
        edge = half * (1 + ragged * 0.11 * wobble) + ragged * grit * 0.42 * SS
        alpha = smooth(edge + 1.2, edge - 1.2, np.where(inside, dist, 1e9))
        u = np.clip(side / half, -1.2, 1.2)
        # Cerdas: vetas a lo largo del trazo, distintas en cada pincelada.
        fine = np.clip(half / (2.6 * SS), 3.0, 26.0)
        bristle = (0.6 * noise(u * fine * 0.55 + k, s / (90.0 * SS))
                   + 0.4 * noise(u * fine * 1.7 + k * 2, s / (26.0 * SS)))
        along = s / total
        end = dry if dry_end is None else dry_end
        dryness = dry + (end - dry) * smooth(0.35, 1.0, along)
        # El blanco volante empieza por los bordes.
        threshold = dryness * (0.78 + 0.3 * np.abs(u)) - 0.12
        broken = smooth(threshold - 0.06, threshold + 0.07, bristle)
        alpha = alpha * np.where(dryness > 0.02, broken, 1.0)
        tone = fbm(s / (60.0 * SS) + k, u * 1.6)
        density = 1.0 - pool * 0.55 * smooth(0.45, 0.85, tone) * (1 - np.abs(u) ** 3)
        density *= 0.94 + 0.06 * noise(gx / 1.7, gy / 1.7)
        shade = 1.0 - pool * 0.4 * smooth(0.55, 1.0, np.abs(u))
        col = np.asarray(color, float)[None, None, :] * shade[..., None]
        self._over(x0, y0, col, np.clip(alpha * density * opacity, 0, 1))

    def dab(self, x, y, size, color=TINTA, opacity=1.0, angle=0.0, seed=0, stretch=1.8):
        """Toque de pincel (punto de musgo, hoja, gota)."""
        d = np.array([np.cos(angle), np.sin(angle)]) * size * stretch / 2
        self.brush([np.array([x, y]) - d, [x, y], np.array([x, y]) + d], [size * 0.3, size, size * 0.2],
                   color, opacity, seed=seed, ragged=1.4)

    def wash(self, polygon, color, top, bottom=0.0, fade_from=None, fade_to=None, edge=0.35,
             grain=0.35, soft=1.5, seed=0):
        """Aguada dentro de un polígono, más densa junto al borde superior y que se
        disuelve entre fade_from y fade_to (coordenada y)."""
        pts = np.asarray(polygon, float) * SS
        x0, y0 = np.maximum(np.floor(pts.min(0) - 8).astype(int), 0)
        x1 = min(int(np.ceil(pts[:, 0].max() + 8)), self.w * SS)
        y1 = min(int(np.ceil(pts[:, 1].max() + 8)), self.h * SS)
        if x1 <= x0 or y1 <= y0:
            return
        mask = Image.new("L", (x1 - x0, y1 - y0), 0)
        ImageDraw.Draw(mask).polygon([tuple(p - (x0, y0)) for p in pts], fill=255)
        m = np.asarray(mask, float) / 255.0
        gx, gy = np.meshgrid(np.arange(x0, x1) / SS, np.arange(y0, y1) / SS)
        k = (zlib.crc32(str(seed).encode()) % 997) * 0.71
        # Borde húmedo e irregular.
        shift_x = (fbm(gx / 9 + k, gy / 9) - 0.5) * 7 * SS
        shift_y = (fbm(gx / 9, gy / 9 + k) - 0.5) * 7 * SS
        yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]
        m = ndimage.map_coordinates(m, [yy + shift_y, xx + shift_x], order=1, mode="constant")
        m = ndimage.gaussian_filter(m, soft * SS)
        top_y = pts[:, 1].min() / SS
        low = (y1 / SS) if fade_to is None else fade_to
        start = top_y if fade_from is None else fade_from
        fall = smooth(start, low, gy)
        alpha = top + (bottom - top) * fall
        if fade_to is not None:
            alpha *= 1 - smooth(start + (low - start) * 0.55, low, gy)
        inner = ndimage.gaussian_filter(m, 9 * SS)
        rim = np.clip(m - inner, 0, 1) * edge
        blot = 1 + grain * (fbm(gx / 70 + k, gy / 55) - 0.5) * 2
        speck = 1 + grain * 0.5 * (noise(gx / 1.6, gy / 1.6) - 0.5)
        self._over(x0, y0, color, np.clip(m * (alpha * blot * speck + rim * alpha * 1.6), 0, 1))

    def erase(self, cx, cy, rx, ry, amount=1.0, seed=0):
        """Bruma: borra con un óvalo difuso e irregular."""
        gx, gy = np.meshgrid(np.arange(self.w * SS) / SS, np.arange(self.h * SS) / SS)
        d = np.hypot((gx - cx) / rx, (gy - cy) / ry) + (fbm(gx / 90 + seed, gy / 40) - 0.5) * 0.7
        self.a *= 1 - amount * smooth(1.0, 0.35, d)

    def fade_bottom(self, start, end):
        gy = np.arange(self.h * SS)[:, None] / SS
        gx = np.arange(self.w * SS)[None, :] / SS
        ragged = (fbm(gx / 80, gy / 80) - 0.5) * (end - start) * 0.8
        self.a *= 1 - smooth(start, end, gy + ragged)

    def put(self, other, x, y, opacity=1.0):
        """Pega otra hoja con su esquina en (x, y)."""
        x0, y0 = int(round(x * SS)), int(round(y * SS))
        h, w = other.a.shape
        cx0, cy0 = max(x0, 0), max(y0, 0)
        cx1, cy1 = min(x0 + w, self.w * SS), min(y0 + h, self.h * SS)
        if cx1 <= cx0 or cy1 <= cy0:
            return
        ys, xs = slice(cy0 - y0, cy1 - y0), slice(cx0 - x0, cx1 - x0)
        self._over(cx0, cy0, other.rgb[ys, xs], other.a[ys, xs] * opacity)

    def image(self):
        # Reducción con alfa premultiplicado para que no aparezcan halos.
        pre = np.dstack([self.rgb * self.a[..., None], self.a * 255.0])
        small = pre.reshape(self.h, SS, self.w, SS, 4).mean((1, 3))
        alpha = small[..., 3]
        rgb = small[..., :3] / np.maximum(alpha / 255.0, 1e-4)[..., None]
        rgb = np.where(alpha[..., None] > 0.5, rgb, 0)
        return Image.fromarray(np.clip(np.dstack([rgb, alpha]), 0, 255).astype(np.uint8), "RGBA")

    def save(self, path):
        path = pathlib.Path(path)
        path.parent.mkdir(parents=True, exist_ok=True)
        self.image().save(path, optimize=True)
