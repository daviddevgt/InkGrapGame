"""Base compartida de las láminas: técnica común, composición propia de cada nivel.

Cada nivel_rN.py define PAL, far(esc) y near(esc). Aquí están las piezas de oficio
que estudian la construcción de r2-01: masas que se tapan sin transparentarse, apoyos
que nacen de la montaña, texturas de pincel y claros alrededor de lo jugable.
No cambia nada de laminas.py que use r2-01.
"""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import laminas as L
from taller import SS, fbm, noise, rng, smooth, spline

TILE = 4096          # lado máximo de un mosaico
FAR_SCALE = 0.42
NEAR_SCALE = 0.75


def mix(a, b, t):
    return L.mix(a, b, t)


class Scene:
    """Dos láminas sobre la misma geometría y las zonas que el arte debe respetar."""

    def __init__(self, page_id, page):
        self.id = page_id
        self.page = page
        self.w, self.h = page["size"]
        self.far = L.Plate((self.w, self.h), FAR_SCALE)
        self.near = L.Plate((self.w, self.h), NEAR_SCALE)
        self.strokes = page["strokes"]
        self.hazards = [(np.array(h["pos"], float), float(h["radius"])) for h in page["hazards"]]
        goals = [r["pos"] for r in page["rests"]]
        target = page["target"]
        goals.append(target["pos"] if isinstance(target, dict) else target)
        self.goals = [np.array(g, float) for g in goals]
        self.spawn = np.array(page["spawn"], float)
        self.points = [L.stroke_points(d, 40) for d in self.strokes]
        # Cobertura de las masas cercanas: borra lo lejano que quede detrás.
        self.cover = Image.new("F", (self.far.s.w, self.far.s.h), 0.0)

    def r(self, name):
        return rng(f"{self.id}-{name}")

    def free(self, point, radius, hazard=150.0):
        """¿Cabe un adorno ahí sin estorbar trazos, manchas, sellos ni salida?"""
        p = np.asarray(point, float)
        if not (radius * 0.5 < p[0] < self.w - radius * 0.5 and radius * 0.5 < p[1] < self.h - radius * 0.5):
            return False
        if any(np.linalg.norm(p - c) < r + radius + hazard for c, r in self.hazards):
            return False
        if any(np.linalg.norm(p - g) < radius + 95 for g in self.goals + [self.spawn]):
            return False
        return all(np.min(np.linalg.norm(q - p, axis=1)) > radius + 45 for q in self.points)

    def of(self, *motifs):
        """(índice, trazo, puntos) de los trazos con esos motivos, de arriba abajo."""
        out = [(i, d, self.points[i]) for i, d in enumerate(self.strokes) if d.get("motif", "") in motifs]
        return sorted(out, key=lambda t: t[2][:, 1].mean())

    def under(self, i, lift=3.0):
        """Cara inferior de un trazo, donde empieza su apoyo."""
        d = self.strokes[i]
        pts = L.stroke_points(d)
        out = pts + np.stack([np.zeros(len(pts)), L.half_widths(d) - lift], 1)
        return out if out[0, 0] <= out[-1, 0] else out[::-1]

    def occlude(self, outline, melt=None):
        pts = self.far.p(outline)
        layer = Image.new("F", self.cover.size, 0.0)
        ImageDraw.Draw(layer).polygon([tuple(q) for q in pts], fill=1.0)
        m = np.asarray(layer, np.float32)
        if melt:
            gy = (np.arange(m.shape[0], dtype=np.float32) / self.far.k)[:, None]
            m = m * (1 - smooth(melt[0], melt[1], gy))
        self.cover = Image.fromarray(np.maximum(np.asarray(self.cover), m).astype(np.float32), mode="F")


# ---------------------------------------------------------------- siluetas

def peak(r, x, top, base, width, lean=0.0, shoulders=3, crown=0.18):
    """Montaña de silueta propia: hombros desiguales, cumbre ladeada."""
    half = width / 2.0
    height = base - top

    def flank(side):
        hs = np.sort(r.uniform(0.08, 0.86, shoulders))
        pts = []
        reach = half * crown * r.uniform(0.6, 1.5)
        for f in hs:
            grow = half * (crown + (1 - crown) * f ** r.uniform(0.55, 1.0))
            reach = max(reach, grow * r.uniform(0.82, 1.12))
            cx = x + lean * width * (1 - f) + side * reach
            cy = top + height * f
            pts.append([cx, cy])
            if r.random() < 0.45:   # repisa o entrante
                pts.append([cx - side * reach * r.uniform(0.04, 0.2), cy + height * r.uniform(0.02, 0.07)])
        pts.append([x + side * half * r.uniform(0.95, 1.2), base])
        return pts

    tip = x + lean * width
    side = 1.0 if r.random() < 0.5 else -1.0
    # Cumbre partida: una punta, un collado y una segunda punta más baja.
    cap = [[tip - half * crown * r.uniform(0.7, 1.2), top + height * r.uniform(0.02, 0.1)],
           [tip - side * half * crown * 0.45, top + height * r.uniform(0.0, 0.03)],
           [tip + r.uniform(-0.08, 0.08) * half, top + height * r.uniform(0.04, 0.11)],
           [tip + side * half * crown * 0.5, top + height * r.uniform(0.03, 0.13)],
           [tip + half * crown * r.uniform(0.8, 1.3), top + height * r.uniform(0.06, 0.15)]]
    return np.array(flank(-1.0)[::-1] + cap + flank(1.0))


def spur(r, top, depth, spread, lean=0.0, steps=4):
    """Contrafuerte que nace bajo un trazo y baja ensanchándose."""
    left, right = top[0], top[-1]

    def flank(start, side):
        pts = []
        for k in range(1, steps + 1):
            f = k / steps
            x = start[0] + side * spread * f ** 0.8 * r.uniform(0.35, 1.15) + lean * f
            y = start[1] + depth * f * r.uniform(0.9, 1.05)
            pts.append([x, y])
            if k < steps and r.random() < 0.55:
                pts.append([x - side * spread * r.uniform(0.05, 0.22), y + depth * r.uniform(0.02, 0.08)])
        return pts

    return np.array(list(top) + [right + [18, 20]] + flank(right, 1.0) + flank(left, -1.0)[::-1] + [left + [-16, 18]])


def boulder(r, c, rx, ry, flat=0.55):
    """Peñasco achaparrado, apoyado por abajo."""
    a = np.linspace(np.pi, 2 * np.pi, 9)
    top = [[c[0] + np.cos(t) * rx * r.uniform(0.75, 1.1), c[1] + np.sin(t) * ry * r.uniform(0.7, 1.15)] for t in a]
    low = [[c[0] + rx * r.uniform(0.9, 1.15), c[1] + ry * flat], [c[0], c[1] + ry * flat * 1.2],
           [c[0] - rx * r.uniform(0.9, 1.15), c[1] + ry * flat]]
    return np.array(top + low)


def inside(poly, p):
    x, y = p
    a, b = poly, np.roll(poly, -1, axis=0)
    cross = (a[:, 1] > y) != (b[:, 1] > y)
    with np.errstate(divide="ignore", invalid="ignore"):
        at = a[:, 0] + (y - a[:, 1]) * (b[:, 0] - a[:, 0]) / (b[:, 1] - a[:, 1])
    return bool(np.count_nonzero(cross & (x < at)) % 2)


# ---------------------------------------------------------------- roca

def texture(sc, pl, name, outline, style, color, amount, opacity, below=None):
    """Toques de textura (cun) dentro de la masa, más densos junto al borde.
    hemp: fibras largas; axe: cortes de hacha; drip: vetas verticales; dots: puntos."""
    r = sc.r(name + style)
    area = np.ptp(outline[:, 0]) * np.ptp(outline[:, 1])
    count = int(np.clip(area / 9000.0 * amount, 8, 260))
    centre = outline.mean(0)
    done, tries = 0, 0
    while done < count and tries < count * 6:
        tries += 1
        i = int(r.integers(0, len(outline)))
        p = outline[i] + (centre - outline[i]) * r.uniform(0.02, 0.5) ** 1.4 + r.normal(0, 14, 2)
        if not inside(outline, p) or (below is not None and p[1] > below):
            continue
        t = outline[(i + 3) % len(outline)] - outline[i - 3]
        t = t / max(np.linalg.norm(t), 1e-6)
        if t[1] < 0:
            t = -t
        op = opacity * r.uniform(0.35, 1.0)
        seed = f"{name}{style}{done}"
        if style == "hemp":
            d = np.array([t[0] * 0.8, abs(t[1]) * 0.6 + 0.35])
            d /= np.linalg.norm(d)
            ln = r.uniform(70, 210)
            n = np.array([-d[1], d[0]]) * r.uniform(-0.18, 0.18) * ln
            pl.brush([p, p + d * ln * 0.5 + n, p + d * ln], [1.0, r.uniform(2.5, 6.0), 0.6], color, op, 0.2, 0.6,
                     seed=seed, ragged=1.6)
        elif style == "axe":
            side = -1.0 if p[0] < centre[0] else 1.0
            ln = r.uniform(34, 100)
            q = p + [side * ln * r.uniform(0.25, 0.6), ln]
            pl.brush([p, (p + q) / 2 + [side * 7, -5], q], [r.uniform(13, 24), r.uniform(7, 12), 0.8], color,
                     op * 0.85, 0.35, 0.9, seed=seed, ragged=2.4)
        elif style == "drip":
            ln = r.uniform(110, 360)
            pl.brush([p, p + [r.uniform(-12, 12), ln * 0.5], p + [r.uniform(-20, 20), ln]],
                     [r.uniform(5, 13), r.uniform(3, 8), 0.6], color, op * 0.8, 0.3, 0.85, seed=seed, ragged=2.0)
        else:
            for k in range(int(r.integers(3, 8))):
                pl.dab(p + [r.normal(0, 22), r.normal(0, 9)], r.uniform(5, 12), color, op, r.uniform(-0.2, 0.2),
                       seed=f"{seed}-{k}", stretch=2.1)
        done += 1


def mountain(sc, name, poly, colors, tone=0.5, style="hemp", ink=None, melt=None, far=False, jag=20.0,
             detail=1.0, moss=None, light=(-0.7, -0.7)):
    """Masa completa: tapa lo de detrás, se contornea y recibe textura y musgo.
    tone 0..1: peso del pigmento. melt: (y0, y1) en que se disuelve en bruma."""
    pl = sc.far if far else sc.near
    ink = ink or mix(colors[0], L.ROCK_INK, 0.55)
    full = f"{sc.id}-{name}"
    out = pl.mass(full, poly, colors, edge=min(0.30 + tone * 0.62, 0.92), core=0.08 + tone * 0.34,
                  reach=60 + 90 * (1 - tone), jag=jag, cut=1.0, melt=melt, light=light)
    if not far:
        sc.occlude(out, melt)
    low = None if melt is None else melt[0] + (melt[1] - melt[0]) * 0.25
    line = (7.0 if far else 9.0) + tone * 6.0
    pl.contour(full, out, ink, line, 0.20 + tone * 0.5, keep=0.55 if far else 0.82, below=low)
    if detail > 0:
        texture(sc, pl, name, out, style, ink, detail * (0.55 if far else 1.0), 0.16 + tone * 0.42, below=low)
    if moss is not None:
        pl.moss(full, out, moss, int(3 + np.ptp(out[:, 0]) / 140), 0.2 + tone * 0.45, below=low)
    return out


# ---------------------------------------------------------------- vegetación

def tufts(sc, pl, name, spots, color, size=1.0):
    r = sc.r(name)
    for j, at in enumerate(spots):
        for n in range(12):
            x = at[0] + r.uniform(-30, 30) * size
            h = r.uniform(18, 52) * size
            lean = r.uniform(-22, 22) * size
            pl.brush([[x, at[1] + r.uniform(-4, 8)], [x + lean * 0.35, at[1] - h * 0.65], [x + lean, at[1] - h]],
                     [4.2 * size, 2.6 * size, 0.4], color, r.uniform(0.35, 0.75), seed=f"{name}{j}-{n}")


def shrub(sc, pl, name, at, size, color, opacity=0.6):
    """Mata baja: ramillas cortas y puntos de hoja."""
    r = sc.r(name)
    x, y = at
    for k in range(5):
        tip = [x + r.uniform(-1, 1) * size, y - r.uniform(0.25, 0.9) * size]
        pl.brush([[x, y], [(x + tip[0]) / 2 + r.uniform(-8, 8), (y + tip[1]) / 2], tip], [4.0, 2.5, 0.5],
                 L.ROCK_INK, opacity * 0.7, seed=f"{name}r{k}")
        for n in range(12):
            pl.dab([tip[0] + r.normal(0, size * 0.2), tip[1] + r.normal(0, size * 0.13)],
                   r.uniform(0.08, 0.17) * size, mix(color, L.ROCK_INK, r.uniform(0, 0.35)),
                   opacity * r.uniform(0.5, 1.0), r.uniform(-0.5, 0.5), seed=f"{name}d{k}-{n}", stretch=1.6)


def on_ridge(sc, outline, count, name, span=(0.0, 0.75)):
    """Puntos de la cresta donde puede apoyarse vegetación."""
    r = sc.r(name + "ridge")
    t = np.gradient(outline, axis=0)
    lo, hi = outline[:, 1].min(), outline[:, 1].max()
    flat = [i for i in range(len(outline)) if abs(t[i, 0]) > abs(t[i, 1]) * 0.8
            and lo + (hi - lo) * span[0] <= outline[i, 1] <= lo + (hi - lo) * span[1]]
    if not flat:
        return []
    return [outline[int(r.choice(flat))] for _ in range(count)]


def bark(sc, pl, name, pts, widths, wood, opacity=0.7):
    """Tronco pintado: aguada de madera, dos filos de tinta en pincel seco y nudos."""
    r = sc.r(name)
    pts = np.asarray(pts, float)
    widths = np.asarray(widths, float)
    t = np.gradient(pts, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-6)
    n = np.stack([-t[:, 1], t[:, 0]], 1)
    w = np.interp(np.arange(len(pts)), np.linspace(0, len(pts) - 1, len(widths)), widths)
    pl.brush(pts, w, wood, opacity * 0.72, 0.08, 0.35, seed=name, ragged=2.4)
    for k, (off, thick, dry) in enumerate([(0.40, 0.24, 0.35), (-0.36, 0.16, 0.55), (0.05, 0.08, 0.75)]):
        side = pts + n * (w * off)[:, None] + r.normal(0, 2.0, pts.shape)
        pl.brush(side, np.maximum(w * thick, 1.2), L.ROCK_INK, opacity * 0.85, dry, 0.85,
                 seed=f"{name}f{k}", ragged=2.6)
    for k in range(max(int(widths.max() / 7), 1)):
        i = int(r.integers(0, len(pts) - 1))
        q = pts[i] + (pts[i + 1] - pts[i]) * r.random() + n[i] * w[i] * r.uniform(-0.4, 0.4)
        pl.dab(q, w[i] * r.uniform(0.16, 0.34), L.ROCK_INK, opacity * 0.8, r.uniform(-1.5, 1.5),
               seed=f"{name}n{k}", stretch=1.4)


def pool(sc, name, x0, x1, y, depth, color, far=False):
    """Agua: un velo que se deshace por los cuatro lados y líneas de corriente sueltas."""
    pl = sc.far if far else sc.near
    r = sc.r(name)
    a, b = pl.p([x0, y - depth * 0.35]) * SS, pl.p([x1, y + depth]) * SS
    ix0, iy0 = max(int(a[0]), 0), max(int(a[1]), 0)
    ix1, iy1 = min(int(b[0]) + 1, pl.s.w * SS), min(int(b[1]) + 1, pl.s.h * SS)
    if ix1 > ix0 and iy1 > iy0:
        unit = pl.k * SS
        gx, gy = np.meshgrid(np.arange(ix0, ix1) / unit, np.arange(iy0, iy1) / unit)
        wave = (fbm(gx / 330, gy / 90 + 3.0, 3) - 0.5) * 190
        down = smooth(y - 60, y + 90, gy + wave) * (1 - smooth(y + depth * 0.45, y + depth, gy + wave * 0.5))
        across = smooth(x0, x0 + 380, gx + wave) * (1 - smooth(x1 - 380, x1, gx + wave))
        alpha = 0.2 * down * across * (0.55 + 0.9 * fbm(gx / 140, gy / 38, 4))
        pl.s._over(ix0, iy0, color, np.clip(alpha, 0, 1))
    for k in range(int((x1 - x0) / 30)):
        d = r.random()
        ln = r.uniform(50, 240) * (0.5 + d * 0.6)
        xx = r.uniform(x0 + 90, x1 - ln - 90)
        yy = y + 18 + d * (depth - 70)
        pl.brush([[xx, yy], [xx + ln * 0.35, yy - 7], [xx + ln * 0.7, yy + 3], [xx + ln, yy - 3]],
                 [0.5, r.uniform(2.2, 5.0), 2.2, 0.4], mix(color, L.ROCK_INK, 0.35), r.uniform(0.18, 0.5), 0.2, 0.6,
                 seed=f"{name}{k}")


def branch(sc, pl, name, a, b, width, color, opacity=0.65, twigs=3):
    """Rama nudosa que sale de a (en la roca) y llega a b (bajo el trazo)."""
    r = sc.r(name)
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = b - a
    n = np.array([-d[1], d[0]]) / max(np.linalg.norm(d), 1e-6)
    bend = r.uniform(0.1, 0.22) * np.linalg.norm(d) * (1 if r.random() < 0.5 else -1)
    path = [a, a + d * 0.3 + n * bend, a + d * 0.62 + n * bend * 0.2, a + d * 0.82 - n * bend * 0.25, b]
    bark(sc, pl, name, path, [width, width * 0.72, width * 0.55, width * 0.4, width * 0.22], color, opacity)
    sc.fork = spline(np.array(path), 8.0)[0]
    sc.fork = sc.fork[int(len(sc.fork) * 0.45)]      # punto sobre la rama, para brotar de ella
    tips = []
    for k in range(twigs):
        p = np.asarray(path[1 + k % 3], float)
        tip = p + [r.uniform(-90, 90), r.uniform(-30, 110)]
        pl.brush([p, (p + tip) / 2 + r.normal(0, 14, 2), tip], [width * 0.3, width * 0.18, 0.6], color,
                 opacity * 0.85, seed=f"{name}t{k}")
        tips.append(tip)
    return tips


# ---------------------------------------------------------------- aire

def clear(pl, center, rx, ry, amount, seed):
    pl.mist(center[0], center[1], rx, ry, amount, seed)


def mist_band(sc, y, amount=0.8, far=False, ry=130.0, seed=0, x0=0.0, x1=None):
    """Banco de niebla en jirones solapados, de altura desigual."""
    r = sc.r(f"niebla{seed}")
    pl = sc.far if far else sc.near
    x1 = sc.w if x1 is None else x1
    x = x0 - 200
    k = 0
    while x < x1 + 200:
        rx = r.uniform(420, 820)
        pl.mist(x, y + r.uniform(-90, 90), rx, ry * r.uniform(0.7, 1.35), amount * r.uniform(0.8, 1.0),
                seed * 31 + k)
        x += rx * r.uniform(0.85, 1.25)
        k += 1


def halo(pl, center, radius, color, strength):
    """Resplandor redondo y suave, sin bordes cortados."""
    c = pl.p(center) * SS
    rad = radius * pl.k * SS
    x0, y0 = max(int(c[0] - rad), 0), max(int(c[1] - rad), 0)
    x1, y1 = min(int(c[0] + rad) + 1, pl.s.w * SS), min(int(c[1] + rad) + 1, pl.s.h * SS)
    if x1 <= x0 or y1 <= y0:
        return
    gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
    d = np.hypot(gx - c[0], gy - c[1]) / rad
    alpha = strength * smooth(1.0, 0.0, d) ** 1.6
    alpha *= 0.92 + 0.16 * noise(gx / 3.0, gy / 3.0)
    pl.s._over(x0, y0, color, np.clip(alpha, 0, 1))


def keep_clear(sc, hazard=(0.93, 0.93, 1.9)):
    """Aire de papel en torno a lo mortal y alrededor de sellos y salida.
    hazard: cuánto se aclara lo lejano, lo cercano y el radio en veces el de la mancha."""
    for k, (c, r) in enumerate(sc.hazards):
        for pl, amount in ((sc.far, hazard[0]), (sc.near, hazard[1])):
            halo_erase(pl, c, r * hazard[2] + 40, amount, k)
    for k, g in enumerate(sc.goals + [sc.spawn]):
        halo_erase(sc.near, g, 105.0, 0.3, 60 + k)


def halo_erase(pl, center, radius, amount, seed):
    c = pl.p(center) * SS
    rad = radius * pl.k * SS
    x0, y0 = max(int(c[0] - rad * 1.4), 0), max(int(c[1] - rad * 1.4), 0)
    x1, y1 = min(int(c[0] + rad * 1.4) + 1, pl.s.w * SS), min(int(c[1] + rad * 1.4) + 1, pl.s.h * SS)
    if x1 <= x0 or y1 <= y0:
        return
    gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
    unit = pl.k * SS
    d = np.hypot(gx - c[0], gy - c[1]) / rad
    d = d + (fbm(gx / unit / 70 + seed, gy / unit / 55, 3) - 0.5) * 0.45
    pl.s.a[y0:y1, x0:x1] *= 1 - amount * smooth(1.25, 0.55, d)


# ---------------------------------------------------------------- salida

def render(page_id, page, module, folder):
    """Pinta un nivel y lo guarda en mosaicos. Devuelve las entradas `plates`."""
    keys = list(getattr(module, "PAL", {}))
    before = {k: getattr(L, k) for k in keys}
    for k in keys:
        setattr(L, k, module.PAL[k])
    try:
        sc = Scene(page_id, page)
        module.far(sc)
        module.near(sc)
        keep_clear(sc, getattr(module, "CLEAR", (0.93, 0.93, 1.9)))
    finally:
        for k, v in before.items():
            setattr(L, k, v)
    # Lo cercano tapa a lo lejano: sin masas que se transparenten entre planos.
    cover = np.asarray(sc.cover.resize((sc.far.s.w * SS, sc.far.s.h * SS), Image.BILINEAR), np.float32)
    sc.far.s.a *= 1 - 0.97 * ndimage.gaussian_filter(cover, 2.0)
    plates = []
    for name, pl in (("lejos", sc.far), ("cerca", sc.near)):
        img = pl.s.image()
        cols, rows = -(-img.width // TILE), -(-img.height // TILE)
        for row in range(rows):
            for col in range(cols):
                box = (col * img.width // cols, row * img.height // rows,
                       (col + 1) * img.width // cols, (row + 1) * img.height // rows)
                part = name if cols * rows == 1 else f"{name}-{row}{col}"
                img.crop(box).save(folder / f"{part}.png", optimize=True)
                plates.append({"file": f"{page_id}/{part}", "pos": [round(box[0] / pl.k, 3), round(box[1] / pl.k, 3)],
                               "scale": round(1.0 / pl.k, 6), "depth": 1.0})
        print("pintada:", page_id, name, img.width, "x", img.height, f"({cols * rows} mosaicos)")
    # Solo sobran los mosaicos que ya no existen; los .import de Godot se conservan.
    current = {p["file"].split("/")[1] + ".png" for p in plates}
    for old in folder.glob("*.png"):
        if old.name not in current:
            old.unlink()
            old.with_name(old.name + ".import").unlink(missing_ok=True)
    return plates
