#!/usr/bin/env python3
"""Láminas de los recorridos: cada una se pinta a partir de la geometría de su página,
para que la roca, el alero o el nido sostengan exactamente los trazos jugables.

    ./arte/produccion/laminas.py            todas menos la referencia
    ./arte/produccion/laminas.py r3-01
    ./arte/produccion/laminas.py r2-01      solo si se pide expresamente

Se escriben en game/arte/laminas/<id>/ y se anotan en `plates` de la página. La
geometría jugable no se toca. Solo lo jugable y lo mortal usan tinta negra densa:
aquí todo se pinta con pigmento, por detrás y más pálido.
"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from taller import BERMELLON, INDIGO, SS, TINTA, Sheet, fbm, noise, rng, smooth, spline

ROOT = pathlib.Path(__file__).resolve().parents[2]
PAGES = ROOT / "game/content/pages"
OUT = ROOT / "game/arte/laminas"


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


def bezier(c, t):
    c = np.asarray(c, float)
    t = np.asarray(t, float)[..., None]
    u = 1 - t
    return u ** 3 * c[0] + 3 * u * u * t * c[1] + 3 * u * t * t * c[2] + t ** 3 * c[3]


class Plate:
    """Lienzo que recibe coordenadas del mundo."""

    def __init__(self, world, scale, margin=0.0):
        self.k = scale
        self.margin = margin
        size = (np.asarray(world, float) + margin * 2) * scale
        self.s = Sheet(*np.ceil(size))

    def p(self, point):
        return (np.asarray(point, float) + self.margin) * self.k

    def brush(self, points, widths, color, opacity, dry=0.0, dry_end=None, seed=0, ragged=1.2):
        self.s.brush(self.p(points), np.asarray(widths, float) * self.k, color, opacity, dry, dry_end,
                     seed=seed, ragged=ragged)

    def dab(self, point, size, color, opacity, angle=0.0, seed=0, stretch=1.7):
        q = self.p(point)
        self.s.dab(q[0], q[1], size * self.k, color, opacity, angle, seed=seed, stretch=stretch)

    def mass(self, name, polygon, colors, edge=0.72, core=0.20, reach=90.0, jag=22.0, cut=0.9,
             melt=None, light=(-0.7, -0.7), grain=0.5):
        """Masa de roca o de monte: opaca para lo de detrás, con el pigmento acumulado en
        los bordes, más en la cara en sombra. melt: (y0, y1) en que se disuelve hacia abajo.
        Devuelve el contorno ya quebrado, en coordenadas del mundo."""
        k = (abs(hash_of(name)) % 977) * 0.53
        outline = jagged(name, polygon, jag)
        pts = self.p(outline) * SS
        pad = 12
        x0, y0 = np.maximum(np.floor(pts.min(0) - pad).astype(int), 0)
        x1 = min(int(np.ceil(pts[:, 0].max() + pad)), self.s.w * SS)
        y1 = min(int(np.ceil(pts[:, 1].max() + pad)), self.s.h * SS)
        if x1 - x0 < 4 or y1 - y0 < 4:
            return outline
        img = Image.new("L", (x1 - x0, y1 - y0), 0)
        ImageDraw.Draw(img).polygon([tuple(q - (x0, y0)) for q in pts], fill=255)
        m = np.asarray(img, np.float32) / 255.0
        unit = self.k * SS  # píxeles internos por píxel del mundo
        gx = (np.arange(x0, x1, dtype=np.float32)[None, :]) / unit
        gy = (np.arange(y0, y1, dtype=np.float32)[:, None]) / unit
        gx, gy = np.broadcast_arrays(gx, gy)
        dist = ndimage.distance_transform_edt(m > 0.5) / unit
        soft = ndimage.gaussian_filter(dist, 9 * unit)
        dy, dx = np.gradient(soft)
        norm = np.maximum(np.hypot(dx, dy), 1e-6)
        # El gradiente apunta hacia dentro: el borde en sombra mira contra la luz.
        facing = (dx * light[0] + dy * light[1]) / norm
        shade = 0.72 + 0.42 * np.clip(-facing * -1, 0, 1) - 0.22 * np.clip(-facing, 0, 1)
        wx = gx + (fbm(gx / 150 + k, gy / 150, 3) - 0.5) * 140
        wy = gy + (fbm(gx / 150, gy / 150 + k, 3) - 0.5) * 110
        blend = smooth(0.34, 0.68, fbm(wx / 210 + k, wy / 170, 3))[..., None]
        color = np.asarray(colors[0], float) * (1 - blend) + np.asarray(colors[1], float) * blend
        alpha = core + (edge - core) * np.exp(-dist / reach) * shade
        alpha = alpha * (1 + grain * (fbm(wx / 70 + k, wy / 100, 4) - 0.5) * 1.8)
        # Vetas verticales: la roca se ha formado de arriba abajo.
        streak = fbm(wx / 17 + k, wy / 190, 3)
        alpha = alpha * (1 + 0.55 * grain * (streak - 0.5) * 2)
        tide = np.exp(-((fbm(wx / 120, wy / 80 + k, 3) - 0.56) / 0.02) ** 2)
        alpha = alpha * (1 + 0.2 * tide) * (0.9 + 0.2 * noise(gx * self.k / 1.5, gy * self.k / 1.5))
        fall = 1.0
        if melt:
            fall = 1 - smooth(melt[0], melt[1], gy + (fbm(gx / 170 + k, gy / 90, 3) - 0.5) * 130)
        mask = ndimage.gaussian_filter(m, 0.8) * fall
        ys, xs = slice(y0, y1), slice(x0, x1)
        self.s.a[ys, xs] *= 1 - cut * mask
        self.s._over(x0, y0, color, np.clip(alpha * mask, 0, 1))
        return outline

    def contour(self, name, outline, color, width, opacity, keep=0.75, below=None):
        """Contorno en pinceladas sueltas; más cargado donde el borde mira arriba o a la derecha."""
        r = rng(name)
        n = len(outline)
        i = 0
        while i < n - 3:
            span = int(r.integers(5, 14))
            part = outline[i: i + span]
            i += span - 1
            if len(part) < 3 or r.random() > keep:
                continue
            if below is not None and part[:, 1].min() > below:
                continue
            w = width * r.uniform(0.35, 1.1, 5)
            w[0] *= 0.4
            w[-1] *= 0.2
            self.brush(part, w, color, opacity * r.uniform(0.65, 1.0), 0.15, r.uniform(0.45, 0.75),
                       seed=f"{name}{i}", ragged=1.8)

    def folds(self, name, outline, color, count, length, opacity, width=4.0, below=None):
        """Aristas y toques de «hacha»: bajan desde el borde hacia el interior."""
        r = rng(name + "f")
        top = outline if below is None else outline[outline[:, 1] < below]
        if len(top) < 4:
            return
        centre = outline.mean(0)
        for n in range(count):
            p = top[int(r.integers(0, len(top)))]
            p = p + (centre - p) * r.uniform(0.04, 0.3)
            ln = r.uniform(*length)
            lean = r.uniform(-0.45, 0.45)
            q = [p, p + [lean * ln * 0.3 + r.uniform(-9, 9), ln * 0.45], p + [lean * ln * 0.8, ln]]
            self.brush(q, [width * r.uniform(0.3, 0.7), width * r.uniform(0.8, 1.5), 0.6], color,
                       opacity * r.uniform(0.35, 0.9), r.uniform(0.35, 0.65), 0.85, seed=f"{name}h{n}", ragged=2.2)

    def moss(self, name, outline, color, clusters, opacity, below=None):
        r = rng(name + "m")
        top = outline if below is None else outline[outline[:, 1] < below]
        if len(top) < 4:
            return
        for c in range(clusters):
            p = top[int(r.integers(0, len(top)))]
            for n in range(int(r.integers(4, 10))):
                q = p + [r.normal(0, 17), r.normal(5, 7)]
                self.dab(q, r.uniform(4, 9), color, opacity * r.uniform(0.5, 1.0), r.uniform(-0.4, 0.4),
                         seed=f"{name}{c}-{n}")

    def mist(self, cx, cy, rx, ry, amount, seed):
        """Bruma en jirones: aclara lo ya pintado."""
        c = self.p([cx, cy]) * SS
        rx, ry = rx * self.k * SS, ry * self.k * SS
        x0, y0 = max(int(c[0] - rx * 1.5), 0), max(int(c[1] - ry * 2.0), 0)
        x1, y1 = min(int(c[0] + rx * 1.5), self.s.w * SS), min(int(c[1] + ry * 2.0), self.s.h * SS)
        if x1 <= x0 or y1 <= y0:
            return
        gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        unit = self.k * SS
        dx = (gx - c[0]) / rx
        dy = (gy - c[1] + (fbm(gx / unit / 260 + seed, gy / unit / 150, 3) - 0.5) * ry * 1.4) / ry
        veil = smooth(1.0, 0.1, np.hypot(dx, dy) + (fbm(gx / unit / 110 + seed, gy / unit / 32, 4) - 0.5) * 0.7)
        self.s.a[y0:y1, x0:x1] *= 1 - amount * veil

    def save(self, path):
        self.s.save(path)


def hash_of(name):
    import zlib
    return zlib.crc32(str(name).encode())


def jagged(name, polygon, amp, step=11.0):
    """Contorno quebrado: el polígono guía, subdividido y desplazado a varias escalas."""
    p = np.asarray(polygon, float)
    out = []
    for a, b in zip(p, np.roll(p, -1, axis=0)):
        n = max(int(np.linalg.norm(b - a) / step), 1)
        out.append(a + (b - a) * (np.arange(n) / n)[:, None])
    out = np.vstack(out)
    s = np.cumsum(np.r_[0, np.linalg.norm(np.diff(out, axis=0), axis=1)])
    k = (hash_of(name) % 911) * 0.31
    t = np.gradient(out, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-6)
    normal = np.stack([-t[:, 1], t[:, 0]], 1)
    big = (fbm(s / 90.0 + k, s * 0 + 1.0, 3) - 0.5) * 2
    mid = (fbm(s / 31.0 + k, s * 0 + 7.0, 3) - 0.5) * 2
    ledge = np.abs(fbm(s / 55.0 + k * 2, s * 0 + 3.0, 2) - 0.5) * 2
    return out + normal * (amp * (big + 0.55 * mid - 0.5 * ledge))[:, None]


# ------------------------------------------------------------ paleta del recorrido

OCHRE = (166, 118, 70)
SIENNA = (150, 84, 52)
CINNABAR = (170, 72, 48)
STONE = (130, 112, 92)
UMBER = (104, 74, 48)
ROCK_INK = (66, 48, 36)
PINE = (48, 76, 58)
SAGE = (106, 128, 100)
AZURE = (82, 112, 130)
HAZE = (142, 132, 122)
WHITE = (247, 240, 222)


# ---------------------------------------------------------------- piezas de apoyo

def stroke_points(d, n=26):
    return bezier(d["curve"], np.linspace(0, 1, n))


def half_widths(d, n=26):
    w = d["width"]
    t = np.linspace(0, 1, n)
    return ((1 - t) * ((1 - t) * w[0] + t * w[1]) + t * ((1 - t) * w[1] + t * w[2])) / 2


def shelf(pl, name, d, anchor_dir):
    """Repisa: peñasco que nace justo bajo el trazo y se hunde hacia la pared."""
    r = rng(name)
    pts = stroke_points(d)
    top = pts + np.stack([np.zeros(len(pts)), half_widths(d) - 3], 1)
    left, right = top[0], top[-1]
    span = right[0] - left[0]
    depth = r.uniform(380, 560)
    lean = anchor_dir * r.uniform(0.35, 0.8) * span
    under = [right + [26, 30], right + [lean * 0.35 + r.uniform(-10, 40), depth * 0.35],
             [right[0] - span * 0.22 + lean * 0.8, right[1] + depth * 0.72],
             [(left[0] + right[0]) / 2 + lean, left[1] + depth],
             [left[0] + span * 0.18 + lean * 0.7, left[1] + depth * 0.7],
             left + [lean * 0.28 - r.uniform(0, 30), depth * 0.34], left + [-24, 26]]
    poly = np.vstack([top, under])
    base = top[:, 1].max()
    out = pl.mass(name, poly, [OCHRE, STONE], edge=0.66, core=0.20, reach=52, jag=11,
                  melt=(base + depth * 0.35, base + depth * 0.96))
    pl.contour(name, out, ROCK_INK, 9.0, 0.55, keep=0.8, below=base + depth * 0.45)
    pl.folds(name, out, ROCK_INK, 26, (36, 120), 0.5, 7.0, below=base + depth * 0.4)
    pl.moss(name, out, mix(PINE, ROCK_INK, 0.35), 4, 0.5, below=base + 60)
    for side in (left, right):
        if r.random() < 0.75:
            tuft(pl, f"{name}t{int(side[0])}", side + [r.uniform(-22, 22), 26], 1.0)


def wall(pl, name, d, outward):
    """Paredón de la chimenea: pilar de roca por detrás del trazo vertical."""
    r = rng(name)
    pts = stroke_points(d)
    inner = pts + np.stack([outward * (half_widths(d) - 4), np.zeros(len(pts))], 1)
    if inner[0, 1] > inner[-1, 1]:
        inner = inner[::-1]
    top, low = inner[0], inner[-1]
    far = outward * r.uniform(250, 330)
    outer = [low + [outward * 40, 140], low + [far * 0.45, 420], low + [far * 1.05, 330],
             [top[0] + far * 0.9, (top[1] + low[1]) / 2 + 60], [top[0] + far * 1.0, top[1] + 150],
             [top[0] + far * 0.55, top[1] - 30], [top[0] + far * 0.42, top[1] - 150],
             [top[0] + far * 0.18, top[1] - 118], top + [outward * 14, -34]]
    poly = np.vstack([inner, outer])
    out = pl.mass(name, poly, [SIENNA, OCHRE], edge=0.70, core=0.24, reach=78, jag=17,
                  melt=(low[1] + 110, low[1] + 420), light=(-outward * 0.7, -0.7))
    pl.contour(name, out, ROCK_INK, 11.0, 0.58, keep=0.8, below=low[1] + 160)
    pl.folds(name, out, ROCK_INK, 70, (60, 230), 0.55, 9.0, below=low[1] + 100)
    pl.moss(name, out, mix(PINE, ROCK_INK, 0.35), 9, 0.55, below=low[1])
    pine(pl, name + "p", [top[0] + far * 0.34, top[1] - 120], 190, outward)


def tuft(pl, name, at, size):
    r = rng(name)
    for n in range(14):
        x = at[0] + r.uniform(-26, 26) * size
        h = r.uniform(18, 44) * size
        lean = r.uniform(-16, 16) * size
        pl.brush([[x, at[1] + r.uniform(-5, 8)], [x + lean * 0.4, at[1] - h * 0.6], [x + lean, at[1] - h]],
                 [4.0 * size, 2.8 * size, 0.5], mix(SAGE, ROCK_INK, 0.35), r.uniform(0.4, 0.75), seed=f"{name}{n}")


def pine(pl, name, at, h, side):
    """Pino colgado: tronco torcido y pisos de agujas."""
    r = rng(name)
    x, y = at
    trunk = [[x, y + 20], [x + side * h * 0.10, y - h * 0.22], [x - side * h * 0.02, y - h * 0.48],
             [x - side * h * 0.22, y - h * 0.66], [x - side * h * 0.42, y - h * 0.72]]
    pl.brush(trunk, [h * 0.075, h * 0.055, h * 0.04, h * 0.025, 1.5], mix(UMBER, ROCK_INK, 0.5), 0.72, 0.05, 0.4,
             seed=name + "t", ragged=1.8)
    pads = [(trunk[-1], 0.30), (trunk[3], 0.22), ([x + side * h * 0.16, y - h * 0.62], 0.24),
            ([x - side * h * 0.2, y - h * 0.9], 0.27)]
    pl.brush([trunk[2], [x + side * h * 0.08, y - h * 0.58], pads[2][0]], [h * 0.032, h * 0.02, 1.0], ROCK_INK, 0.65,
             seed=name + "r")
    pl.brush([trunk[3], [x - side * h * 0.17, y - h * 0.8], pads[3][0]], [h * 0.028, h * 0.018, 1.0], ROCK_INK, 0.65,
             seed=name + "r2")
    for i, (c, size) in enumerate(pads):
        rx = h * size
        blob = [[c[0] + np.cos(a) * rx * r.uniform(0.7, 1.1), c[1] + np.sin(a) * rx * 0.3 * r.uniform(0.6, 1.1)]
                for a in np.linspace(0, 2 * np.pi, 16)]
        pl.s.wash(pl.p(blob), PINE, 0.30, 0.2, edge=0.15, grain=0.7, soft=3.0 * pl.k, seed=f"{name}w{i}")
        for n in range(max(int(rx / 9), 4)):
            u = r.uniform(-0.8, 0.8)
            fx, fy = c[0] + u * rx, c[1] + r.uniform(-0.08, 0.14) * rx + 0.09 * u * u * rx
            length = rx * r.uniform(0.24, 0.36)
            for k, a in enumerate(np.linspace(np.pi * 1.02, np.pi * 1.98, 9)):
                tip = [fx + np.cos(a) * length, fy + np.sin(a) * length * 0.6]
                pl.brush([[fx, fy], [(fx + tip[0]) / 2, (fy + tip[1]) / 2 - 2], tip], [3.0, 2.0, 0.3],
                         mix(PINE, ROCK_INK, r.uniform(0.2, 0.6)), r.uniform(0.5, 0.78), seed=f"{name}{i}{n}{k}")


def eave(pl, name, d):
    """Alero de pabellón: el trazo es la viga; encima, el tejado; a un lado, un pilar."""
    pts = stroke_points(d)
    left, right = pts[0], pts[-1]
    mid = pts[len(pts) // 2]
    w = right[0] - left[0]
    crown = mid[1] - 150
    roof = np.vstack([pts[::-1] + [0, -20], [left + [-70, -44], [left[0] + w * 0.12, mid[1] - 92],
                     [mid[0] - w * 0.24, crown], [mid[0] + w * 0.24, crown], [right[0] - w * 0.12, mid[1] - 92],
                     right + [70, -44]]])
    pl.mass(name, roof, [mix(INDIGO, HAZE, 0.35), AZURE], edge=0.6, core=0.34, reach=34, jag=2.5, cut=0.92)
    for k in range(-9, 10):
        t = k / 9.5
        pl.brush([[mid[0] + t * w * 0.24, crown + 6], [mid[0] + t * w * 0.40, crown + 56],
                  [mid[0] + t * w * 0.52, mid[1] - 34 + abs(t) * 20]], [2.4, 4.0, 1.5], ROCK_INK, 0.4, 0.15, 0.5,
                 seed=f"{name}teja{k}")
    pl.brush([left + [-86, -62], left + [-20, -34], [mid[0], mid[1] - 44], right + [20, -34], right + [86, -62]],
             [2.0, 9.0, 8.0, 9.0, 2.0], ROCK_INK, 0.55, seed=name + "alero")
    pl.brush([[mid[0] - w * 0.3, crown - 8], [mid[0], crown + 8], [mid[0] + w * 0.3, crown - 8]], [5.0, 14.0, 5.0],
             ROCK_INK, 0.6, seed=name + "cumbrera")
    pl.brush([[mid[0], crown - 6], [mid[0], crown - 54]], [10.0, 2.0], ROCK_INK, 0.55, seed=name + "remate")
    # Un pilar lejano sostiene el tejado: queda fuera del vuelo y muy pálido.
    for k, x in enumerate([left[0] - 34, left[0] - 6]):
        pl.brush([[x, left[1] - 24], [x - 4, left[1] + 170], [x - 8, left[1] + 340]], [11.0, 9.0, 3.0],
                 mix(CINNABAR, ROCK_INK, 0.3), 0.42, 0.1, 0.8, seed=f"{name}pilar{k}")


def crane(pl, name, x, y, s, side=1.0, opacity=0.9):
    """Grulla en vuelo: cuerpo en reserva de blanco, primarias en tinta, corona roja."""
    def at(dx, dy):
        return [x + side * dx * s, y + dy * s]
    for k, (lift, sweep) in enumerate([(-0.72, -0.18), (0.34, -0.5)]):
        wing = [at(0.0, -0.02), at(sweep * 0.5, lift * 0.62), at(sweep * 1.55, lift)]
        pl.brush(wing, [s * 0.22, s * 0.26, s * 0.04], WHITE, opacity, 0.0, 0.1, seed=f"{name}a{k}", ragged=0.8)
        pl.brush([wing[1], at(sweep * 1.1, lift * 0.92), wing[2]], [s * 0.15, s * 0.12, 1.0], ROCK_INK,
                 opacity * 0.85, 0.1, 0.55, seed=f"{name}p{k}")
        pl.brush([wing[0], at(sweep * 0.2, lift * 0.55), wing[2]], [2.0, 2.6, 0.6], ROCK_INK, opacity * 0.6,
                 seed=f"{name}b{k}")
    pl.brush([at(-0.5, 0.05), at(-0.05, 0.02), at(0.28, -0.04)], [s * 0.05, s * 0.24, s * 0.12], WHITE, opacity,
             seed=name + "cuerpo", ragged=0.6)
    pl.brush([at(0.24, -0.03), at(0.62, -0.2), at(0.92, -0.2)], [s * 0.075, s * 0.045, s * 0.055], ROCK_INK,
             opacity * 0.85, seed=name + "cuello")
    pl.brush([at(0.92, -0.2), at(1.12, -0.17)], [s * 0.035, 0.8], ROCK_INK, opacity, seed=name + "pico")
    pl.dab(at(0.9, -0.235), s * 0.07, BERMELLON, opacity, seed=name + "corona", stretch=1.2)
    for k, dy in enumerate([0.05, 0.11]):
        pl.brush([at(-0.44, dy * 0.7), at(-0.82, dy), at(-1.12, dy * 1.5)], [3.0, 2.4, 0.8], ROCK_INK,
                 opacity * 0.8, seed=f"{name}pata{k}")


def nest(pl, name, c, radius):
    """Nido de ramas en la copa: rodea el sello final sin taparlo."""
    r = rng(name)
    for n in range(90):
        a = r.uniform(0.12, np.pi - 0.12)
        span = r.uniform(0.35, 0.8)
        d = radius * r.uniform(1.25, 1.9)
        pts = [[c[0] + np.cos(a + t * span) * d, c[1] + np.sin(a + t * span) * d * 0.72] for t in (-0.5, 0, 0.5)]
        pl.brush(pts, [1.0, r.uniform(2.5, 6.0), 0.6], mix(UMBER, ROCK_INK, r.uniform(0.1, 0.8)),
                 r.uniform(0.45, 0.8), 0.1, 0.5, seed=f"{name}{n}", ragged=1.6)


def waterfall(pl, name, x, top, bottom, width):
    """Cascada en reserva: el agua es el papel; la dibujan la roca azulada y unos hilos."""
    r = rng(name)
    poly = [[x - width, top], [x + width, top + 30], [x + width * 1.5, bottom], [x - width * 1.4, bottom + 40]]
    pl.mass(name, poly, [AZURE, mix(AZURE, SAGE, 0.5)], edge=0.34, core=0.0, reach=48, jag=14, cut=0.75,
            melt=(bottom - 330, bottom))
    for n in range(46):
        u = r.uniform(-0.75, 0.75)
        y = r.uniform(top, bottom - 220)
        ln = r.uniform(90, 380)
        xx = x + u * width
        pl.brush([[xx, y], [xx + u * 14, y + ln * 0.5], [xx + u * 30, y + ln]], [0.6, r.uniform(1.4, 3.6), 0.4],
                 mix(AZURE, ROCK_INK, 0.3), r.uniform(0.18, 0.45), 0.2, 0.75, seed=f"{name}{n}")
    pl.mist(x, bottom - 120, width * 3.2, 120, 0.8, 4)


def river(pl, name, x0, x1, y, depth):
    r = rng(name)
    pl.s.wash(pl.p([[x0, y], [x1, y + 20], [x1, y + depth], [x0, y + depth]]), AZURE, 0.24, 0.02, edge=0.1, grain=0.5,
              soft=5.0, seed=name)
    for n in range(int((x1 - x0) / 26)):
        d = r.random()
        yy = y + 14 + d * (depth - 40)
        ln = r.uniform(60, 220)
        xx = r.uniform(x0, x1 - ln)
        pl.brush([[xx, yy], [xx + ln * 0.35, yy - 7], [xx + ln * 0.7, yy + 3], [xx + ln, yy - 3]],
                 [0.5, r.uniform(2.5, 5.5), 2.5, 0.4], mix(AZURE, ROCK_INK, 0.35), r.uniform(0.2, 0.5), 0.2, 0.6,
                 seed=f"{name}{n}")


# ---------------------------------------------------------------- El acantilado

def cliff_far(page):
    """Plano lejano: pilares de montaña entre bandas de nube, de abajo arriba."""
    w, h = page["size"]
    pl = Plate((w, h), 0.34, margin=420)
    r = rng("r2-lejos")
    # (x, cima, base, ancho, pigmentos, fuerza)
    peaks = [(240, 2500, 3700, 520, (AZURE, HAZE), 0.36), (1050, 2900, 3950, 700, (HAZE, STONE), 0.30),
             (3500, 2350, 3900, 640, (AZURE, HAZE), 0.38), (-150, 1500, 2700, 560, (HAZE, AZURE), 0.30),
             (1900, 1750, 2950, 500, (AZURE, SAGE), 0.28), (4000, 1150, 2600, 620, (HAZE, STONE), 0.34),
             (500, 620, 1750, 560, (AZURE, HAZE), 0.30), (3250, 300, 1500, 520, (HAZE, AZURE), 0.28),
             (1350, 80, 900, 620, (AZURE, HAZE), 0.22), (2250, 3250, 4300, 900, (STONE, HAZE), 0.34)]
    for i, (x, top, base, width, colors, strength) in enumerate(peaks):
        half = width / 2
        poly = [[x - half, base + 200], [x - half * 0.82, base - (base - top) * 0.35],
                [x - half * 0.55, base - (base - top) * 0.55], [x - half * 0.42, top + 160], [x - half * 0.16, top + 20],
                [x + half * 0.10, top], [x + half * 0.30, top + 110], [x + half * 0.36, top + 330],
                [x + half * 0.70, base - (base - top) * 0.42], [x + half * 0.96, base + 200]]
        name = f"r2-pico{i}"
        out = pl.mass(name, poly, colors, edge=strength + 0.18, core=strength * 0.30, reach=110, jag=26, cut=0.95,
                      melt=(base - (base - top) * 0.42, base + 40))
        pl.contour(name, out, mix(colors[0], ROCK_INK, 0.45), 11.0, strength, keep=0.45, below=base - (base - top) * 0.4)
        pl.folds(name, out, mix(colors[0], ROCK_INK, 0.35), 22, (90, 300), strength * 0.7, 12.0,
                 below=base - (base - top) * 0.45)
        pl.moss(name, out, mix(PINE, HAZE, 0.4), 5, strength + 0.1, below=top + 260)
        pl.mist(x + r.uniform(-200, 200), base - 120, width * 1.1, 120, 0.85, i)
    for i, (x, y, rx) in enumerate([(900, 2250, 900), (2800, 1750, 1000), (900, 1150, 1100), (2700, 3050, 800)]):
        pl.mist(x, y, rx, 110, 0.7, 20 + i)
    return pl


def cliff_near(page):
    """Plano de juego: la roca, el alero, la cascada y el nido que sostienen los trazos."""
    w, h = page["size"]
    pl = Plate((w, h), 0.62)
    strokes = page["strokes"]
    goals = [g["pos"] for g in page["rests"]] + [page["target"]["pos"]]
    walls = [d for d in strokes if d.get("motif") == "pared"]
    xs = sorted(np.mean(stroke_points(d)[:, 0]) for d in walls)
    gap_x = (xs[0] + xs[-1]) / 2
    top = min(stroke_points(d)[:, 1].min() for d in walls)
    bottom = max(stroke_points(d)[:, 1].max() for d in walls)

    # El gran paredón de la derecha, que se sube por dentro.
    massif = [[3150, h + 100], [3060, bottom + 260], [3420, bottom - 60], [3330, 2100], [3520, 1720], [3440, 1180],
              [3640, 900], [3820, 940], [w + 120, 760], [w + 120, h + 100]]
    out = pl.mass("r2-macizo", massif, [OCHRE, CINNABAR], edge=0.55, core=0.14, reach=150, jag=34,
                  melt=(h - 620, h - 60))
    pl.contour("r2-macizo", out, ROCK_INK, 16.0, 0.42, keep=0.6, below=h - 600)
    pl.folds("r2-macizo", out, ROCK_INK, 90, (90, 340), 0.38, 13.0, below=h - 620)
    pl.moss("r2-macizo", out, mix(PINE, ROCK_INK, 0.3), 14, 0.45, below=h - 700)

    body = [("r2-monte", [[150, h + 100], [260, 2900], [620, 2780], [900, 2250], [1250, 2380], [1500, 2120],
                          [1720, 2480], [2080, 2560], [2260, 2900], [2650, 3150], [2900, h + 100]], 0.40),
            ("r2-espalda", [[560, 3300], [520, 2200], [700, 1820], [640, 1380], [900, 1250], [1080, 1520],
                            [1480, 1380], [1640, 940], [1980, 760], [2360, 1020], [2560, 780], [2820, 700],
                            [2900, 1250], [2640, 1500], [2480, 2100], [2150, 2380], [1500, 3300]], 0.30)]
    for name, polygon, strength in body:
        out = pl.mass(name, polygon, [mix(STONE, HAZE, 0.5), OCHRE], edge=strength, core=strength * 0.28, reach=130,
                      jag=30, cut=0.9, melt=(h - 700, h - 120) if name == "r2-monte" else (2350, 3200))
        low = h - 700 if name == "r2-monte" else 2400
        pl.contour(name, out, mix(STONE, ROCK_INK, 0.5), 12.0, strength * 0.9, keep=0.5, below=low)
        pl.folds(name, out, mix(STONE, ROCK_INK, 0.5), 80, (100, 330), strength * 0.75, 13.0, below=low)
        pl.moss(name, out, mix(PINE, HAZE, 0.35), 16, strength, below=low)

    waterfall(pl, "r2-cascada", gap_x, top - 330, bottom + 520, (xs[-1] - xs[0]) * 0.34)

    # Pared izquierda del valle: de donde se parte.
    left = [[-120, h + 100], [-120, 2320], [90, 2380], [170, 2640], [90, 2930], [230, 3180], [170, 3480], [330, h + 100]]
    out = pl.mass("r2-ladera", left, [STONE, OCHRE], edge=0.5, core=0.14, reach=100, jag=28, melt=(h - 480, h - 40),
                  light=(0.7, -0.7))
    pl.contour("r2-ladera", out, ROCK_INK, 13.0, 0.42, keep=0.6)
    pl.folds("r2-ladera", out, ROCK_INK, 40, (80, 260), 0.36, 11.0)

    for i, d in enumerate(strokes):
        motif = d.get("motif", "")
        name = f"r2-trazo{i}"
        if motif == "repisa":
            shelf(pl, name, d, 1.0 if np.mean(stroke_points(d)[:, 0]) > 1900 else -1.0)
        elif motif == "pared":
            wall(pl, name, d, 1.0 if np.mean(stroke_points(d)[:, 0]) > gap_x else -1.0)
    for i, d in enumerate(strokes):
        if d.get("motif") == "alero":
            eave(pl, f"r2-alero{i}", d)

    # Bruma alrededor de las manchas: lo mortal se lee contra papel claro.
    for i, h_ in enumerate(page["hazards"]):
        x, y = h_["pos"]
        pl.mist(x, y, h_["radius"] * 2.4, h_["radius"] * 2.0, 0.85, 40 + i)

    # El valle: río y niebla bajo la salida.
    river(pl, "r2-rio", 150, 2500, h - 330, 320)
    pl.mist(1100, h - 330, 1300, 120, 0.7, 51)
    pl.mist(2900, h - 560, 800, 170, 0.6, 52)

    # La cima: pino viejo y nido alrededor del sello final.
    gx, gy = goals[-1]
    pine(pl, "r2-cima", [gx + 300, gy + 430], 560, 1.0)
    pine(pl, "r2-cima2", [gx - 640, gy + 190], 250, -1.0)
    nest(pl, "r2-nido", [gx, gy + 14], 58)

    # Las grullas marcan alturas: cada una un poco más arriba, camino del nido.
    marks = [(760, 3010, 40, 1), (880, 2950, 30, 1), (gap_x - 40, bottom - 140, 44, -1),
             (gap_x + 60, (top + bottom) / 2 - 40, 52, 1), (gap_x - 30, top - 140, 60, -1),
             (1580, 1230, 46, -1), (1240, 1080, 36, -1), (gx - 330, gy - 250, 66, 1), (gx - 90, gy - 330, 42, 1),
             (gx + 300, gy - 190, 52, -1)]
    for i, (x, y, size, side) in enumerate(marks):
        crane(pl, f"r2-grulla{i}", x, y, size * 1.5, side)
    return pl


# ---------------------------------------------------------------- la mancha

def blot(size=512, body=0.7):
    """Mancha mortal. El borde del cuerpo oscila entre el 93 % y el 100 % del radio de
    colisión; solo las salpicaduras, pequeñas y claras, salen de él."""
    s = Sheet(size, size)
    r = rng("mancha")
    c = size / 2
    radius = c * body
    gy, gx = np.mgrid[0:size * SS, 0:size * SS] / SS
    dx, dy = gx - c, gy - c
    dist = np.hypot(dx, dy)
    angle = np.arctan2(dy, dx)
    ring = np.stack([np.cos(angle), np.sin(angle)])
    rough = fbm(ring[0] * 3.2 + 11, ring[1] * 3.2 + 3, 4)
    fine = fbm(ring[0] * 14.0 + 2, ring[1] * 14.0 + 7, 3)
    feather = fbm(gx / 6.0, gy / 6.0, 4)
    edge = radius * (0.94 + 0.22 * (rough - 0.5) + 0.12 * (fine - 0.5)) + (feather - 0.5) * 12
    edge = np.clip(edge, radius * 0.86, radius)
    inside = smooth(edge + 2.0, edge - 2.0, dist)
    # Aguada que sangra en el papel hasta el borde que mata.
    halo = smooth(radius * 1.02, radius * 0.93, dist + (feather - 0.5) * 22) * 0.5
    s._over(0, 0, (34, 29, 27), halo)
    wx = gx + (fbm(gx / 60, gy / 60, 3) - 0.5) * 110
    wy = gy + (fbm(gx / 60 + 9, gy / 60, 3) - 0.5) * 110
    pool = fbm(wx / 75 + 2, wy / 75, 4)
    rim = np.exp(-np.clip(edge - dist, 0, None) / 17.0)
    alpha = np.clip(0.80 + 0.2 * rim + (pool - 0.5) * 0.75, 0, 1) * inside
    tone = np.clip(pool * 1.5 - 0.35, 0, 1)[..., None]
    color = np.asarray((10, 9, 9), float) * (1 - tone) + np.asarray((52, 46, 44), float) * tone
    color = color * (1 - rim[..., None]) + np.asarray((8, 7, 7), float) * rim[..., None]
    s._over(0, 0, color, alpha)
    # Un giro de pincel dentro: la tinta aún está viva.
    for k, (a0, a1, d, w) in enumerate([(0.3, 3.4, 0.62, 34), (3.9, 5.6, 0.45, 22)]):
        a = np.linspace(a0, a1, 9)
        pts = np.stack([c + np.cos(a) * radius * d, c + np.sin(a) * radius * d], 1)
        s.brush(pts, [2.0, w, w * 0.6, 1.0], (88, 76, 70), 0.3, 0.5, 0.85, seed=f"giro{k}", ragged=2.0)
    # Lenguas de tinta que corren desde el cuerpo, dentro del radio.
    for n in range(34):
        a = r.uniform(0, 2 * np.pi)
        p0, p1 = radius * r.uniform(0.7, 0.82), radius * r.uniform(0.95, 1.0)
        s.brush([[c + np.cos(a) * p0, c + np.sin(a) * p0], [c + np.cos(a + 0.05) * p1, c + np.sin(a + 0.05) * p1]],
                [r.uniform(8, 22), 1.0], (12, 10, 10), r.uniform(0.7, 1.0), 0.1, 0.6, seed=f"lengua{n}", ragged=2.2)
    for n in range(26):
        a = r.uniform(0, 2 * np.pi)
        d = radius * r.uniform(1.07, 1.34)
        s.dab(c + np.cos(a) * d, c + np.sin(a) * d, r.uniform(3.0, 11.0), (30, 26, 25), r.uniform(0.3, 0.6),
              a, seed=f"gota{n}", stretch=r.uniform(1.0, 2.4))
    return s


def paint(page_id):
    path = PAGES / f"{page_id}.json"
    page = json.loads(path.read_text(encoding="utf-8"))
    folder = OUT / page_id
    folder.mkdir(parents=True, exist_ok=True)
    plates = []
    if page_id not in LEVELS:
        # Cada recorrido tiene su archivo: nivel_rN.py.
        import comun
        module = __import__("nivel_" + page_id.split("-")[0])
        page["plates"] = comun.render(page_id, page, module, folder)
        path.write_text(json.dumps(page, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        return
    layers = LEVELS[page_id]
    for name, build, depth in layers:
        pl = build(page)
        pl.save(folder / f"{name}.png")
        plates.append({"file": f"{page_id}/{name}", "pos": [-pl.margin, -pl.margin],
                       "scale": round(1.0 / pl.k, 6), "depth": depth})
        print("pintada:", page_id, name, pl.s.w, "x", pl.s.h)
    page["plates"] = plates
    path.write_text(json.dumps(page, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


LEVELS = {"r2-01": [("lejos", cliff_far, 0.9), ("cerca", cliff_near, 1.0)]}

if __name__ == "__main__":
    blot().save(ROOT / "game/arte/mancha.png")
    # Los módulos de cada nivel importan este por su nombre: debe ser el mismo.
    sys.modules.setdefault("laminas", sys.modules[__name__])
    order = [i for c in json.loads((PAGES.parent / "chapters.json").read_text(encoding="utf-8")) for i in c["pages"]]
    # Sin argumentos no se repinta la referencia: r2-01 solo se pinta si se pide.
    for page_id in sys.argv[1:] or [i for i in order if i not in LEVELS]:
        paint(page_id)
