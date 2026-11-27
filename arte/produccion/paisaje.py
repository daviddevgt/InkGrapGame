"""Elementos del paisaje, a la manera de la pintura de montañas y agua.

Cada función devuelve (hoja, ancla, referencia): el ancla es el punto que se apoya
en el mundo y la referencia, el tamaño que corresponde a `w` y `h` en una página.
Todo lo que crece o se construye lleva su propio suelo: nada flota.
"""
import numpy as np

from taller import (AZURITA, BERMELLON, GRIS, INDIGO, MALAQUITA, OCRE, PIGMENTS, TINTA, Sheet, fbm, rng)

PAD = 60


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


def _ridge(r, x0, x1, base, height, peaks):
    """Perfil de cumbres escarpadas entre x0 y x1."""
    x = np.linspace(x0, x1, 140)
    u = (x - x0) / (x1 - x0)
    y = np.zeros_like(x)
    for i in range(peaks):
        centre = (i + 0.5 + r.uniform(-0.28, 0.28)) / peaks
        tall = r.uniform(0.55, 1.0) if i != peaks // 2 else 1.0
        wide = r.uniform(0.75, 1.5) / peaks
        shape = np.clip(1 - np.abs(u - centre) / wide, 0, 1) ** r.uniform(0.85, 1.25)
        y = np.maximum(y, shape * tall)
    envelope = np.clip(np.minimum(u, 1 - u) / 0.14, 0, 1)
    jag = (fbm(x / 34.0 + r.uniform(0, 90), x * 0 + 3.1) - 0.5) * 0.16
    y = np.clip(y + jag * (y > 0.04), 0, 1.08) * envelope
    return np.stack([x, base - y * height], 1)


def mountain(name, w, h, pigment, detail=1.0):
    r = rng(name)
    s = Sheet(w + PAD * 2, h + PAD * 2)
    color = PIGMENTS[pigment]
    base = PAD + h
    ink = mix(color, TINTA, 0.55)
    # De la cresta del fondo a las estribaciones, cada una con su aguada.
    layers = [(0.0, 1.0, 1.0, 3, 0.40), (0.02, 0.62, 0.64, 3, 0.46), (0.40, 0.98, 0.46, 2, 0.50)]
    for k, (a, b, tall, peaks, strength) in enumerate(layers):
        ridge = _ridge(r, PAD + w * a, PAD + w * b, base, h * tall, peaks)
        poly = np.vstack([ridge, [[ridge[-1, 0], base + 6], [ridge[0, 0], base + 6]]])
        top = ridge[:, 1].min()
        # Papel bajo cada plano: la ladera cercana tapa a la lejana en vez de transparentarla.
        s.wash(poly, (234, 220, 186), 0.97, 0.55, top, base - h * 0.04, edge=0.0, grain=0.06, soft=1.2, seed=f"{name}p{k}")
        s.wash(poly, color, strength, 0.02, top, base - h * 0.03, edge=0.42, grain=0.45, seed=f"{name}w{k}")
        inner = ridge[4:-4]
        for part in range(0, len(inner) - 12, 16):
            seg = inner[part: part + int(r.integers(15, 24))]
            if len(seg) < 4:
                continue
            ws = r.uniform(1.6, 6.6, 4)
            s.brush(seg[::3] + [0, 1.5], ws, ink, r.uniform(0.46, 0.76), 0.18, 0.66, seed=f"{name}c{k}{part}")
        # Pliegues que bajan desde las cumbres.
        order = np.argsort(inner[:, 1])
        used = []
        for i in order:
            p = inner[i]
            if any(abs(p[0] - q) < w * 0.13 for q in used) or p[1] > base - h * 0.3:
                continue
            used.append(p[0])
            lean = r.choice([-1, 1])
            drop = (base - p[1]) * r.uniform(0.4, 0.7)
            fold = [p + [0, 4], p + [lean * drop * 0.10, drop * 0.3], p + [lean * drop * 0.30, drop * 0.55],
                    p + [lean * drop * 0.34, drop]]
            s.brush(fold, [5.0, 4.0, 2.4, 0.6], ink, 0.55, 0.3, 0.78, seed=f"{name}f{k}{int(p[0])}")
            side = [q + [lean * 6, 2] for q in fold]
            s.wash(fold + side[::-1], color, 0.34, 0.05, p[1], p[1] + drop, edge=0.0, grain=0.4, soft=7.0, seed=f"{name}sombra{k}{int(p[0])}")
            # Textura de fibra de cáñamo a lo largo del pliegue.
            for n in range(int(30 * detail)):
                t = r.uniform(0.08, 0.85)
                q = p + [lean * drop * 0.3 * t + r.uniform(-22, 22) * (0.4 + t), drop * t]
                length = r.uniform(12, 38)
                s.brush([q, q + [lean * length * 0.24, length * 0.5], q + [lean * length * 0.36, length]],
                        [0.6, r.uniform(1.4, 3.4), 0.3], ink, 0.46 * (1 - t * 0.55), 0.25, 0.68, seed=f"{name}t{k}{int(p[0])}{n}")
        # Puntos de musgo y arbolillos sobre la cresta.
        for n in range(int(11 * detail)):
            i = int(r.integers(8, len(ridge) - 8))
            if ridge[i, 1] > base - h * 0.2:
                continue
            for m in range(int(r.integers(3, 8))):
                q = ridge[i] + [r.uniform(-20, 20), r.uniform(0, 15)]
                s.dab(q[0], q[1], r.uniform(2.2, 4.8), mix(ink, TINTA, 0.3), r.uniform(0.35, 0.62),
                      r.uniform(-0.3, 0.3), seed=f"{name}d{k}{n}{m}", stretch=1.5)
    s.fade_bottom(base - h * 0.22, base + 4)
    return s, (PAD, base), (w, h)


def rock(s, cx, base, w, h, name, color=OCRE, opacity=1.0):
    """Peñasco sobre la hoja `s`, apoyado en `base`."""
    r = rng(name)
    n = 13
    angle = np.linspace(np.pi, 2 * np.pi, n)
    jag = r.uniform(0.76, 1.14, n)
    top = np.stack([cx + np.cos(angle) * w / 2 * jag, base - h * 0.2 + np.sin(angle) * h * 0.8 * jag], 1)
    top[0] = [cx - w / 2, base + 4]
    top[-1] = [cx + w / 2, base + 4]
    poly = np.vstack([top, [[cx + w * 0.4, base + h * 0.22], [cx - w * 0.4, base + h * 0.22]]])
    s.wash(poly, (226, 208, 168), 0.97 * opacity, 0.0, base - h * 0.5, base + h * 0.22, edge=0, grain=0.08, soft=1.0, seed=name + "b")
    s.wash(poly, mix(color, GRIS, 0.5), 0.74 * opacity, 0.12, base - h, base + h * 0.2, edge=0.6, grain=0.55, seed=name)
    side = top[n // 2 - 1:]
    s.wash(np.vstack([side, [[cx + w * 0.34, base + 4], [cx + w * 0.05, base - h * 0.25]]]), GRIS, 0.34 * opacity,
           0.05, base - h, base + 6, edge=0.2, grain=0.4, seed=name + "s")
    for a, b in [(0, 5), (4, 9), (8, n - 1)]:
        part = top[a: b + 1]
        s.brush(part, [1.5, r.uniform(5, 9), r.uniform(3, 6), 1.0], TINTA, 0.72 * opacity, 0.05, 0.55, seed=f"{name}o{a}")
    # Textura de hachazo: toques secos y oblicuos que dan volumen.
    for k in range(int(w * h / 420)):
        t = r.random()
        p = [cx + r.uniform(-0.42, 0.46) * w * (0.55 + 0.45 * t), base - h * 0.75 * (1 - t) + r.uniform(-4, 8)]
        length = r.uniform(h * 0.05, h * 0.14) + 3
        shade = 0.22 + 0.3 * np.clip((p[0] - cx) / w + 0.4, 0, 1)
        s.brush([p, [p[0] - length * 0.25, p[1] + length * 0.5], [p[0] - length * 0.35, p[1] + length]],
                [r.uniform(2.0, 5.5), 2.0, 0.3], TINTA, shade * opacity, 0.4, 0.78, seed=f"{name}h{k}")
    for k in range(int(w / 26) + 3):
        p = top[int(r.integers(2, n - 2))] + [r.uniform(-w * 0.05, w * 0.05), r.uniform(4, h * 0.2)]
        length = r.uniform(h * 0.15, h * 0.45)
        s.brush([p, p + [r.uniform(-10, 4), length * 0.5], p + [r.uniform(-16, 2), length]],
                [r.uniform(1.6, 3.8), 2.0, 0.4], TINTA, 0.42 * opacity, 0.25, 0.75, seed=f"{name}l{k}")
    for k in range(int(w / 9)):
        p = top[int(r.integers(1, n - 1))] + [r.uniform(-12, 12), r.uniform(-3, 9)]
        s.dab(p[0], p[1], r.uniform(2.4, 5.5), TINTA, r.uniform(0.35, 0.75) * opacity, r.uniform(-0.4, 0.4), seed=f"{name}m{k}")


def grass(s, cx, base, w, name, color=MALAQUITA, count=26):
    r = rng(name)
    for k in range(count):
        x = cx + r.uniform(-w / 2, w / 2)
        tall = r.uniform(9, 26)
        lean = r.uniform(-10, 10)
        s.brush([[x, base + r.uniform(-4, 6)], [x + lean * 0.4, base - tall * 0.6], [x + lean, base - tall]],
                [2.6, 1.7, 0.3], mix(color, TINTA, 0.35), r.uniform(0.45, 0.8), seed=f"{name}g{k}")


def _needles(s, centre, rx, ry, name):
    r = rng(name)
    cx, cy = centre
    blob = [[cx + np.cos(a) * rx * r.uniform(0.8, 1.15), cy + np.sin(a) * ry * r.uniform(0.7, 1.1) - ry * 0.25]
            for a in np.linspace(0, 2 * np.pi, 18)]
    s.wash(blob, MALAQUITA, 0.30, 0.16, cy - ry, cy + ry, edge=0.1, grain=0.5, soft=4.0, seed=name)
    for c in range(int(rx / 6.5)):
        x = cx + r.uniform(-rx * 0.82, rx * 0.82)
        y = cy + r.uniform(-ry * 0.45, ry * 0.45) + abs(x - cx) / rx * ry * 0.25
        length = r.uniform(rx * 0.2, rx * 0.34)
        for k, a in enumerate(np.linspace(np.pi * 1.04, np.pi * 1.96, 11)):
            a += r.uniform(-0.08, 0.08)
            tip = [x + np.cos(a) * length, y + np.sin(a) * length * 0.66]
            s.brush([[x, y], [(x + tip[0]) / 2, (y + tip[1]) / 2 - 1.0], tip], [2.1, 1.4, 0.2],
                    mix(TINTA, MALAQUITA, r.uniform(0.15, 0.6)), r.uniform(0.6, 0.9), seed=f"{name}{c}-{k}")


def pine(name, h=420, lean=1.0):
    r = rng(name)
    w = int(h * 1.15)
    s = Sheet(w + PAD * 2, h + PAD * 2 + 60)
    base = PAD + h
    cx = PAD + w * (0.42 if lean > 0 else 0.58)

    def at(dx, dy):
        return [cx + lean * dx * h, base - dy * h]

    trunk = [at(0.0, 0.04), at(-0.05, 0.22), at(0.01, 0.42), at(0.14, 0.58), at(0.15, 0.74), at(0.24, 0.9)]
    thick = [h * 0.10, h * 0.072, h * 0.056, h * 0.042, h * 0.028, h * 0.008]
    rock(s, cx + lean * h * 0.02, base + 8, h * 0.62, h * 0.2, name + "r")
    for k, dx in enumerate([-0.14, 0.13, -0.06]):
        s.brush([at(0, 0.08), at(dx * 0.5, 0.03), at(dx, -0.02)], [h * 0.038, h * 0.018, 1.0], TINTA, 0.75, 0.1, 0.6, seed=f"{name}raiz{k}")
    s.brush(trunk, thick, mix(OCRE, TINTA, 0.1), 0.62, seed=name + "tronco", pool=0.5)
    for k, off in enumerate([-0.42, 0.42]):
        edge = [[p[0] + off * t, p[1]] for p, t in zip(trunk, thick)]
        s.brush(edge, [t * 0.13 + 0.8 for t in thick], TINTA, 0.9, 0.1, 0.45, seed=f"{name}borde{k}")
    for k in range(46):
        i = r.uniform(0, 4.4)
        a, b = int(i), i - int(i)
        p = np.array(trunk[a]) * (1 - b) + np.array(trunk[a + 1]) * b
        t = thick[a] * (1 - b) + thick[a + 1] * b
        x = p[0] + r.uniform(-0.34, 0.34) * t
        s.brush([[x - t * 0.16, p[1]], [x, p[1] - t * 0.14], [x + t * 0.16, p[1] + t * 0.03]],
                [0.7, r.uniform(1.4, 2.8), 0.5], TINTA, r.uniform(0.4, 0.75), seed=f"{name}corteza{k}")
    branches = [(2, -0.32, 0.50, 0.17), (3, 0.46, 0.64, 0.18), (4, -0.16, 0.80, 0.16), (4, 0.40, 0.86, 0.13),
                (5, 0.22, 0.98, 0.15)]
    for k, (i, dx, dy, size) in enumerate(branches):
        start = np.array(trunk[i])
        end = np.array(at(dx, dy))
        elbow = (start + end) / 2 + [r.uniform(-8, 8), -h * 0.04]
        s.brush([start, elbow, (elbow + end) / 2 + [0, h * 0.015], end],
                [thick[i] * 0.6, thick[i] * 0.34, thick[i] * 0.22, 1.2], TINTA, 0.85, 0.05, 0.4, seed=f"{name}rama{k}")
        _needles(s, end + [0, -h * 0.012], h * size, h * size * 0.38, f"{name}hojas{k}")
        if k < 3:
            _needles(s, (elbow + end) / 2 + [0, -h * 0.03], h * size * 0.6, h * size * 0.24, f"{name}hojas2{k}")
    grass(s, cx, base + 6, h * 0.55, name + "hierba")
    return s, (cx, base), (w, h)


def bamboo(name, h=520):
    r = rng(name)
    w = int(h * 0.62)
    s = Sheet(w + PAD * 2, h + PAD * 2 + 50)
    base = PAD + h
    cx = PAD + w * 0.4
    for cane in range(4):
        x = cx + (cane - 1.2) * w * 0.14 + r.uniform(-10, 10)
        tall = h * r.uniform(0.62, 0.98)
        bend = r.uniform(-0.05, 0.16) * h
        thick = r.uniform(7.0, 12.5)
        steps = 5
        tone = mix(MALAQUITA, TINTA, r.uniform(0.15, 0.5))
        for i in range(steps):
            t0, t1 = i / steps, (i + 0.93) / steps
            p0 = np.array([x + bend * t0 ** 2, base - tall * t0])
            p1 = np.array([x + bend * t1 ** 2, base - tall * t1])
            width = thick * (1 - 0.55 * t0)
            s.brush([p0, (p0 + p1) / 2, p1], [width * 1.12, width * 0.8, width], tone, 0.78, 0.05, 0.35, seed=f"{name}{cane}{i}")
            s.brush([p1 + [-width * 0.9, 1], p1 + [0, -2], p1 + [width * 0.9, 0]], [1.0, 3.0, 1.0], TINTA, 0.7, seed=f"{name}n{cane}{i}")
            if i < 2:
                continue
            for g in range(int(r.integers(1, 3))):
                side = r.choice([-1, 1])
                tip = p1 + [side * r.uniform(22, 62), r.uniform(-42, 4)]
                s.brush([p1, (p1 + tip) / 2 + [0, -8], tip], [2.2, 1.3, 0.6], TINTA, 0.7, seed=f"{name}r{cane}{i}{g}")
                for leaf in range(int(r.integers(3, 6))):
                    a = np.pi / 2 + side * r.uniform(-0.2, 1.15)
                    length = r.uniform(h * 0.07, h * 0.14)
                    q = tip + [np.cos(a) * length, np.sin(a) * length]
                    middle = (tip + q) / 2 + [side * 5, -5]
                    s.brush([tip, middle, q], [1.5, r.uniform(8, 14), 0.2], mix(MALAQUITA, TINTA, r.uniform(0.25, 0.8)),
                            r.uniform(0.6, 0.88), 0.0, 0.25, seed=f"{name}h{cane}{i}{g}{leaf}")
    rock(s, cx + w * 0.12, base + 8, w * 0.8, h * 0.11, name + "r", MALAQUITA)
    grass(s, cx, base + 8, w * 0.9, name + "g")
    return s, (cx, base), (w * 0.7, h)


def _roof(s, cx, y, half, rise, name):
    left, right = [cx - half - 22, y - 20], [cx + half + 22, y - 20]
    eave = [left, [cx - half * 0.72, y + 1], [cx, y + 6], [cx + half * 0.72, y + 1], right]
    crown = [[cx + half * 0.36, y - rise], [cx - half * 0.36, y - rise]]
    poly = [left, [cx - half * 0.66, y - 12], crown[1], crown[0], [cx + half * 0.66, y - 12], right, *eave[::-1][1:-1]]
    s.wash(poly, (232, 216, 178), 0.95, 0.9, edge=0, grain=0.1, soft=0.8, seed=name + "b")
    s.wash(poly, mix(INDIGO, TINTA, 0.45), 0.72, 0.45, y - rise, y + 6, edge=0.4, grain=0.45, soft=0.8, seed=name)
    s.brush(eave, [1.5, 7.0, 6.0, 7.0, 1.5], TINTA, 0.95, seed=name + "alero")
    s.brush([[crown[1][0] - 12, y - rise - 7], [cx, y - rise + 1], [crown[0][0] + 12, y - rise - 7]], [3.0, 9.0, 3.0], TINTA, 0.92, seed=name + "cumbrera")
    for k in range(-5, 6):
        t = k / 5.5
        s.brush([[cx + t * half * 0.34, y - rise + 4], [cx + t * half * 0.62, y - rise * 0.4], [cx + t * half * 0.95, y]],
                [1.2, 1.9, 0.8], TINTA, 0.55, 0.1, 0.4, seed=f"{name}teja{k}")


def pavilion(name="pabellon", w=320, h=330):
    s = Sheet(w + PAD * 2, h + PAD * 2 + 60)
    base = PAD + h
    cx = PAD + w / 2
    floor = base - h * 0.2
    rock(s, cx, base + 6, w * 1.04, h * 0.3, name + "r")
    s.wash([[cx - w * 0.43, floor], [cx + w * 0.43, floor], [cx + w * 0.40, floor + 24], [cx - w * 0.40, floor + 24]],
           OCRE, 0.85, 0.7, edge=0.3, grain=0.3, soft=0.8, seed=name + "plataforma")
    for level, (y0, y1, half) in enumerate([(floor, floor - h * 0.27, w * 0.34), (floor - h * 0.43, floor - h * 0.6, w * 0.23)]):
        s.wash([[cx - half, y1], [cx + half, y1], [cx + half, y0], [cx - half, y0]], (238, 224, 188), 0.9, 0.85,
               edge=0, grain=0.15, soft=0.8, seed=f"{name}pared{level}")
        for k, t in enumerate([-1, -0.38, 0.38, 1]):
            s.brush([[cx + t * half, y0 + 2], [cx + t * half, (y0 + y1) / 2], [cx + t * half, y1 - 3]], [6.0, 4.6, 5.4],
                    mix(BERMELLON, TINTA, 0.3), 0.85, 0.05, 0.25, seed=f"{name}col{level}{k}")
        rail = y0 - h * 0.075
        s.brush([[cx - half - 8, rail], [cx, rail + 1], [cx + half + 8, rail]], [2.4, 3.4, 2.4], TINTA, 0.8, seed=f"{name}bar{level}")
        for k in range(-6, 7):
            x = cx + k / 6.0 * half
            s.brush([[x, rail], [x, y0 - 1]], [1.8, 1.6], TINTA, 0.62, seed=f"{name}balaustre{level}{k}")
    _roof(s, cx, floor - h * 0.27, w * 0.42, h * 0.15, name + "t1")
    _roof(s, cx, floor - h * 0.6, w * 0.31, h * 0.17, name + "t2")
    s.brush([[cx, floor - h * 0.77], [cx, floor - h * 0.83], [cx, floor - h * 0.9]], [7.0, 3.0, 0.8], TINTA, 0.9, seed=name + "remate")
    s.dab(cx, floor - h * 0.835, 11, TINTA, 0.9, 0.0, seed=name + "bola", stretch=1.0)
    grass(s, cx - w * 0.4, base + 4, w * 0.3, name + "g1")
    grass(s, cx + w * 0.42, base + 6, w * 0.26, name + "g2")
    return s, (cx, base), (w, h)


def water(name, w=1000, h=220):
    r = rng(name)
    s = Sheet(w + PAD * 2, h + PAD * 2)
    top = PAD
    surface = [[PAD + w * i / 24, top + np.sin(i * 1.3) * 3] for i in range(25)]
    s.wash(surface + [[PAD + w, top + h], [PAD, top + h]], AZURITA, 0.24, 0.02, top, top + h, edge=0.12, grain=0.5, soft=4, seed=name)
    for k in range(int(w * h / 2300)):
        depth = r.random() ** 1.3
        y = top + 8 + depth * (h - 20)
        length = r.uniform(24, 70) + depth * 90
        x = PAD + r.uniform(0.0, 1.0) * (w - length)
        dip = r.uniform(2, 5)
        s.brush([[x, y], [x + length * 0.3, y - dip], [x + length * 0.7, y + dip * 0.3], [x + length, y - dip * 0.4]],
                [0.3, r.uniform(1.6, 3.2), 1.6, 0.2], mix(AZURITA, TINTA, 0.35), r.uniform(0.28, 0.58) * (1 - depth * 0.4),
                0.15, 0.55, seed=f"{name}{k}")
    gy = np.arange(s.a.shape[0])[:, None] / 2
    gx = np.arange(s.a.shape[1])[None, :] / 2
    s.a *= np.clip(np.minimum(gx - PAD, PAD + w - gx) / (w * 0.14), 0, 1) * np.ones_like(gy)
    s.fade_bottom(top + h * 0.65, top + h + 20)
    return s, (PAD, top), (w, h)


def figure_on(s, x, y, h, name, side=1.0):
    """Caminante con sombrero cónico y manto, de pie en (x, y)."""
    head = y - h * 0.76
    cloak = [[x - h * 0.04, head + h * 0.08], [x - h * 0.24, y - h * 0.3], [x - h * 0.2, y - h * 0.04],
             [x + h * 0.14, y - h * 0.02], [x + h * 0.12, y - h * 0.42]]
    s.wash(cloak, INDIGO, 0.8, 0.62, edge=0.5, grain=0.3, soft=0.6, seed=name)
    s.brush(cloak[:3], [h * 0.04, h * 0.06, h * 0.02], TINTA, 0.85, seed=name + "m")
    s.brush([cloak[0], cloak[4], cloak[3]], [h * 0.03, h * 0.05, h * 0.015], TINTA, 0.8, seed=name + "m2")
    s.dab(x + side * h * 0.01, head + h * 0.045, h * 0.13, (150, 112, 82), 0.95, np.pi / 2, seed=name + "cara", stretch=1.15)
    for k, dx in enumerate([-0.07, 0.06]):
        s.brush([[x + dx * h, y - h * 0.05], [x + dx * h * 1.2, y]], [h * 0.04, h * 0.02], TINTA, 0.85, seed=f"{name}pie{k}")
    s.brush([[x - h * 0.24, head + h * 0.045], [x, head - h * 0.06], [x + h * 0.24, head + h * 0.05]], [1.0, h * 0.13, 1.0], TINTA, 0.9, seed=name + "sombrero")
    s.brush([[x + side * h * 0.22, y - h * 0.56], [x + side * h * 0.3, y - h * 0.28], [x + side * h * 0.34, y]], [2.0, 2.4, 1.4], OCRE, 0.95, seed=name + "baston")


def figure(name="figura", h=140):
    s = Sheet(h * 2 + PAD, h + PAD * 2 + 30)
    base = PAD + h
    cx = h + PAD / 2
    rock(s, cx, base + 8, h * 1.3, h * 0.2, name + "r")
    figure_on(s, cx, base - h * 0.09, h * 0.92, name)
    return s, (cx, base), (h, h)


def boat(name="barca", w=340):
    h = int(w * 0.62)
    s = Sheet(w + PAD * 2, h + PAD * 2)
    cx, y = PAD + w / 2, PAD + h * 0.7
    hull = [[cx - w * 0.5, y - 20], [cx - w * 0.3, y + 6], [cx, y + 13], [cx + w * 0.3, y + 5], [cx + w * 0.5, y - 26]]
    poly = hull + [[cx + w * 0.28, y - 8], [cx - w * 0.28, y - 7]]
    s.wash(poly, mix(OCRE, TINTA, 0.3), 0.82, 0.6, edge=0.4, grain=0.3, soft=0.7, seed=name)
    s.brush(hull, [1.0, 9.0, 12.0, 8.0, 0.8], TINTA, 0.9, 0.0, 0.3, seed=name + "casco")
    s.brush(poly[:1] + [poly[-1], poly[-2]] + hull[-1:], [1.0, 3.5, 3.5, 1.0], TINTA, 0.75, seed=name + "borda")
    arch = [[cx - w * 0.2, y - 8], [cx - w * 0.16, y - w * 0.14], [cx - w * 0.02, y - w * 0.17], [cx + w * 0.1, y - w * 0.12], [cx + w * 0.13, y - 8]]
    s.wash(arch, OCRE, 0.62, 0.4, edge=0.4, grain=0.4, soft=0.8, seed=name + "toldo")
    s.brush(arch, [3.0, 6.0, 5.0, 5.0, 3.0], TINTA, 0.82, seed=name + "arco")
    for k in range(1, 5):
        x = cx - w * 0.2 + k * w * 0.065
        s.brush([[x, y - 9], [x, y - w * 0.13]], [1.4, 1.4], TINTA, 0.5, seed=f"{name}caña{k}")
    figure_on(s, cx + w * 0.29, y - 6, w * 0.27, name + "f")
    s.brush([[cx + w * 0.36, y - w * 0.18], [cx + w * 0.47, y - 8], [cx + w * 0.56, y + 40]], [1.4, 2.6, 1.0], TINTA, 0.85, seed=name + "remo")
    for k, (dx, dy, length) in enumerate([(-0.52, 18, 0.34), (-0.1, 30, 0.42), (0.28, 21, 0.3), (-0.32, 42, 0.25)]):
        x = cx + dx * w
        s.brush([[x, y + dy], [x + length * w * 0.5, y + dy - 4], [x + length * w, y + dy]], [0.4, 3.0, 0.3],
                mix(AZURITA, TINTA, 0.4), 0.55, 0.1, 0.5, seed=f"{name}onda{k}")
    return s, (cx, y), (w, h)


def bridge(name="puente", w=560, h=120):
    s = Sheet(w + PAD * 2, h * 2 + PAD * 2)
    y = PAD + h + 30

    def deck(t, dy=0.0):
        return [PAD + w * t, y - np.sin(np.pi * t) * h + dy]

    top = [deck(t) for t in np.linspace(0, 1, 9)]
    low = [deck(t, 20) for t in np.linspace(1, 0, 9)]
    s.wash(top + low, OCRE, 0.65, 0.45, edge=0.3, grain=0.3, soft=0.7, seed=name)
    s.brush(top, [3.0, 7.0, 7.0, 3.0], TINTA, 0.85, 0.05, 0.3, seed=name + "a")
    s.brush(low[::-1], [2.0, 5.0, 5.0, 2.0], TINTA, 0.7, 0.1, 0.4, seed=name + "b")
    s.brush([deck(t, -34) for t in np.linspace(0.02, 0.98, 9)], [2.0, 4.0, 4.0, 2.0], mix(BERMELLON, TINTA, 0.35), 0.8, seed=name + "baranda")
    for k, t in enumerate(np.linspace(0.04, 0.96, 12)):
        s.brush([deck(t, -36), deck(t, 2)], [2.6, 3.2], mix(BERMELLON, TINTA, 0.4), 0.72, seed=f"{name}p{k}")
    for k, t in enumerate([0.2, 0.4, 0.6, 0.8]):
        x, top_y = deck(t, 18)
        foot = y + 52
        s.brush([[x, top_y], [x - 2, (top_y + foot) / 2], [x - 3, foot]], [11.0, 8.0, 3.0], TINTA, 0.7, 0.1, 0.65, seed=f"{name}pila{k}")
        s.brush([[x - 38, foot], [x, foot - 3], [x + 40, foot]], [0.3, 2.8, 0.3], mix(AZURITA, TINTA, 0.4), 0.55, 0.1, 0.5, seed=f"{name}agua{k}")
    for k, t in enumerate([0.0, 1.0]):
        x = PAD + w * t
        rock(s, x, y + 22, 100, 46, f"{name}orilla{k}")
    return s, (PAD, y), (w, h)


def birds(name="aves", w=480, h=170):
    r = rng(name)
    s = Sheet(w + PAD * 2, h + PAD * 2)
    for i in range(7):
        x = PAD + i * w / 7 + r.uniform(-16, 20)
        y = PAD + h * (0.25 + 0.5 * abs(i - 3) / 4) + r.uniform(-24, 24)
        size = r.uniform(11, 21)
        flap = r.uniform(0.25, 0.7)
        for k, side in enumerate([-1, 1]):
            s.brush([[x, y], [x + side * size * 0.7, y - size * flap], [x + side * size * 1.6, y - size * flap * 0.25]],
                    [4.6, 2.6, 0.3], TINTA, 0.8, seed=f"{name}{i}{k}")
    return s, (PAD, PAD), (w, h)


def moon(name="luna", d=190):
    s = Sheet(d + PAD * 2, d + PAD * 2)
    c = PAD + d / 2
    ring = [[c + np.cos(a) * d / 2, c + np.sin(a) * d / 2] for a in np.linspace(-2.1, 3.7, 14)]
    s.brush(ring, [3.0, d * 0.075, d * 0.085, d * 0.06, 1.0], OCRE, 0.85, 0.05, 0.82, seed=name)
    return s, (c, c), (d, d)


def library():
    """{nombre: (hoja, ancla, referencia)} para las páginas."""
    out = {}
    for pigment in PIGMENTS:
        for i in (1, 2):
            out[f"montana_{pigment}_{i}"] = mountain(f"m{pigment}{i}", 1000, 560, pigment)
    out["pino_1"] = pine("pino-a", 420, 1.0)
    out["pino_2"] = pine("pino-b", 420, 0.8)
    out["bambu_1"] = bamboo("bambu-a")
    out["bambu_2"] = bamboo("bambu-b", 480)
    out["pabellon_1"] = pavilion()
    out["agua_1"] = water("agua-a")
    out["agua_2"] = water("agua-b")
    out["barca_1"] = boat()
    out["puente_1"] = bridge()
    out["figura_1"] = figure()
    out["aves_1"] = birds()
    out["aves_2"] = birds("aves-b")
    out["luna_1"] = moon()
    return out
