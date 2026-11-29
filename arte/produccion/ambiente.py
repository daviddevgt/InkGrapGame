#!/usr/bin/env python3
"""Qué se mueve en cada recorrido: escribe game/content/ambiente.json y las máscaras de
viento de game/arte/viento/.

    ./arte/produccion/ambiente.py

Las cascadas, faroles, ramas y aves están pintados dentro de las láminas. Para que el
movimiento caiga justo encima, se vuelve a ejecutar la composición de cada nivel a un
tamaño diminuto y se anota dónde pinta cada cosa. No se escribe ninguna lámina ni se
tocan las páginas. Cerca de un minuto.
"""
import importlib
import json
import pathlib

import numpy as np

import arquitectura as A
import comun as C
import laminas as L
import viento as V

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/content/ambiente.json"
MASKS = ROOT / "game/arte/viento"
SMALL = 0.04    # basta para recorrer la composición; no se guarda nada pintado
PAGES = ["r1-01", "r2-01", "r3-01", "r4-01", "r5-01", "r6-01", "r7-01", "r8-01"]


def point(p):
    return [int(round(float(p[0]))), int(round(float(p[1])))]


def up(base, height, power=1.4, top=1.0):
    """Peso que crece con la altura sobre el pie."""
    return lambda q, u: top * np.clip((base[1] - q[1]) / max(height, 1.0), 0.0, 1.0) ** power


def hooks(rec, module, seen):
    """Qué función pinta cada clase de cosa y cuánto se mueve cada punto de ella."""
    rec.watch_plates()
    # Vegetación compartida.
    rec.around(L, "pine", lambda pl, name, at, h, side: (V.TREE, up(at, h), V.phase_of(name)))
    rec.around(L, "tuft", lambda pl, name, at, size: (V.GRASS, up([at[0], at[1] + 6], 40 * size, 1.0),
                                                      V.phase_of(name)))

    def tufts(sc, pl, name, spots, color, size=1.0):
        spots = [np.asarray(s, float) for s in spots] or [np.zeros(2)]

        def weight(q, u):
            near = min(spots, key=lambda s: np.linalg.norm(q - s))
            return np.clip((near[1] + 6 - q[1]) / (42 * size), 0, 1)
        return V.GRASS, weight, V.phase_of(name)
    rec.around(C, "tufts", tufts)
    rec.around(C, "shrub", lambda sc, pl, name, at, size, *a, **k: (V.TREE, up(at, size, 1.0), V.phase_of(name)))
    # El tronco y la roca no se mueven; las ramas finas que cuelgan de ellos, sí.
    rec.around(C, "branch", lambda sc, pl, name, a, b, *x, **k: (
        V.TREE, lambda q, u, a=np.asarray(a, float), n=np.linalg.norm(np.subtract(b, a)):
        0.55 * np.clip(np.linalg.norm(q - a) / max(n, 1.0) - 0.25, 0, 1), V.phase_of(name)))
    rec.around(C, "pool", lambda sc, name, *a, **k: (V.WATER, lambda q, u: 1.0, V.phase_of(name)))
    rec.around(L, "river", lambda pl, name, *a: (V.WATER, lambda q, u: 1.0, V.phase_of(name)))
    # Aves pintadas.
    rec.around(L, "crane", lambda pl, name, x, y, s, *a, **k: (V.BIRD, lambda q, u: 1.0, V.phase_of(name)))

    # Cascada de la referencia.
    def r2_fall(pl, name, x, top, bottom, width):
        seen["cascadas"].append({"far": False, "path": [[round(x), round(top + 60), round(width * 0.55)],
                                                        [round(x + 10), round((top + bottom) / 2), round(width * 0.8)],
                                                        [round(x), round(bottom - 380), round(width)]]})
        return V.FALL, lambda q, u: 0.9, V.phase_of(name)
    rec.around(L, "waterfall", r2_fall)

    def lantern(sc, pl, name, c, size, post=0.0, cord=0.0):
        hook = c[1] - (size * 1.9 if post > 0 else size * 1.25 + cord)
        foot = c[1] + size * 2.0
        phase = V.phase_of(name)
        if pl is sc.near:
            seen["faroles"].append({"pos": point(c), "size": round(float(size)), "phase": round(phase, 4),
                                    "weight": round(float((c[1] - hook) / (foot - hook)), 3)})
        return V.SWING, lambda q, u: (q[1] - hook) / (foot - hook), phase
    rec.around(A, "lantern", lantern)
    if module is None:
        return
    name = module.__name__
    if name == "nivel_r1":
        rec.around(module, "plum", lambda sc, pl, n, base, h, *a, **k: (V.TREE, up(base, h * 0.9, 1.3), V.phase_of(n)))

        def limb(sc, pl, r, n, start, angle, length, *a, **k):
            if rec.stack and rec.stack[-1][0] == V.TREE:
                return rec.stack[-1]      # una rama de árbol se mueve con su árbol
            s = np.asarray(start, float)
            return V.TREE, lambda q, u: 0.8 * np.clip(np.linalg.norm(q - s) / max(length, 1.0), 0, 1), V.phase_of(n)
        rec.around(module, "limb", limb)
    if name == "nivel_r3":
        def fall(sc, n, path, far=False):
            seen["cascadas"].append({"far": bool(far), "path": [[round(float(v)) for v in p] for p in path]})
            return V.FALL, lambda q, u: 1.0, V.phase_of(n)
        rec.around(module, "waterfall", fall)
        rec.around(module, "foam", lambda sc, pl, n, *a: (V.FALL, lambda q, u: 1.0, V.phase_of(n)))
        rec.around(module, "needles", lambda sc, pl, n, c: (V.TREE, lambda q, u: 0.6, V.phase_of(n)))
    if name == "nivel_r4":
        rec.around(module, "culm", lambda sc, pl, n, foot, height, *a, **k: (V.CANE, up(foot, height, 1.5),
                                                                             V.phase_of(n)))

        def leaves(pl, r, n, at, size, *a, **k):
            if rec.stack and rec.stack[-1][0] == V.CANE:
                return rec.stack[-1]      # las hojas siguen a su caña
            s = np.asarray(at, float)
            return V.TREE, lambda q, u: np.clip(np.linalg.norm(q - s) / max(size, 1.0), 0, 1), V.phase_of(n)
        rec.around(module, "leaves", leaves)
    if name == "nivel_r5":
        rec.around(C, "bark", lambda sc, pl, n, *a, **k: (V.STATIC, None, 0.0))
        rec.around(module, "willow", lambda sc, n, *a: (V.HANG, lambda q, u: 1.0, V.phase_of(n)))
    if name == "nivel_r7":
        rec.around(module, "clouds", lambda sc, pl, n, *a: (V.CLOUD, lambda q, u: 1.0, V.phase_of(n)))


def compose(page_id):
    """Ejecuta la composición del nivel y devuelve la escena, lo anotado y las máscaras."""
    page = json.loads((L.PAGES / f"{page_id}.json").read_text(encoding="utf-8"))
    module = None if page_id == "r2-01" else importlib.import_module("nivel_" + page_id.split("-")[0])
    seen = {"faroles": [], "luces": [], "cascadas": []}
    rec = V.Recorder()
    sc = C.Scene(page_id, page)
    inside = []     # los halos de un farol ya quedan anotados con el farol

    def halo(real):
        def call(pl, center, radius, color, strength):
            if pl is sc.near and not (rec.stack and rec.stack[-1][0] == V.SWING) and color[0] > 220 and color[2] < 130:
                seen["luces"].append({"pos": point(center), "radius": round(float(radius))})
            return real(pl, center, radius, color, strength)
        return call
    rec.patch(C, "halo", halo)
    if hasattr(A, "halo"):
        rec.patch(A, "halo", halo)
    hooks(rec, module, seen)
    names = {}
    keys = list(getattr(module, "PAL", {}))
    before = {k: getattr(L, k) for k in keys}
    try:
        for k in keys:
            setattr(L, k, module.PAL[k])
        if module is None:
            # La referencia crea sus propios lienzos: se registran al nacer, ya reducidos.
            def init(real):
                def call(plate, world, scale, margin=0.0):
                    real(plate, world, SMALL, margin)
                    name = "cerca" if "cerca" in names else "lejos"
                    names[name] = rec.layer(plate, world, margin)
                    if name == "lejos":
                        names["cerca"] = None
                return call
            rec.patch(L.Plate, "__init__", init)
            L.cliff_far(page)
            L.cliff_near(page)
        else:
            names["lejos"] = rec.layer(sc.far, (sc.w, sc.h), 0.0)
            names["cerca"] = rec.layer(sc.near, (sc.w, sc.h), 0.0)
            module.far(sc)
            module.near(sc)
    finally:
        for k, v in before.items():
            setattr(L, k, v)
        rec.restore()
    # Nada que sostenga lo jugable se mueve, ni lo que rodea sellos y manchas.
    stroke_points = np.vstack([L.stroke_points(d, 60) for d in page["strokes"]])
    marks = np.vstack(sc.goals + [sc.spawn])
    keep = [(stroke_points, 26.0, 90.0), (marks, 40.0, 90.0)]
    masks = {}
    for name, data in names.items():
        if data is None or not data["w"].any():
            continue
        MASKS.mkdir(parents=True, exist_ok=True)
        img = rec.finish(data, keep)
        img.save(MASKS / f"{page_id}-{name}.png", optimize=True)
        margin = data["margin"]
        masks[name] = {"file": f"{page_id}-{name}", "origin": [-margin, -margin],
                       "size": [round(img.width / V.SCALE, 1), round(img.height / V.SCALE, 1)]}
    return sc, module, seen, masks


def mist(sc, name, count, color, alpha, width=(700, 1300), height=(110, 220), band=(0.35, 0.95), speed=14.0):
    """Jirones de bruma repartidos por el paisaje, cada uno a su paso."""
    r = sc.r(name + "bruma")
    out = []
    for k in range(count):
        out.append({"pos": point([sc.w * (k + r.uniform(0.2, 0.8)) / count, sc.h * r.uniform(*band)]),
                    "w": round(float(r.uniform(*width))), "h": round(float(r.uniform(*height))),
                    "color": color, "alpha": round(float(alpha * r.uniform(0.7, 1.15)), 3),
                    "speed": round(float(speed * r.uniform(0.6, 1.4) * (1 if k % 3 else -1)), 1),
                    "phase": round(float(r.uniform(0, 100)), 1)})
    return out


def drift(kind, count, color, alpha, wind, size, sway, gusts=0.0):
    """Cosas que caen o flotan. count: cuántas en cada pantalla de 1280 x 800.
    gusts: 0 siempre; hacia 1, solo a ráfagas."""
    return {"kind": kind, "count": count, "color": color, "alpha": alpha, "wind": wind, "size": size, "sway": sway,
            "gusts": gusts}


def birds(sc, name, count, size, alpha, band=(0.08, 0.4)):
    r = sc.r(name + "grullas")
    return [{"y": round(float(sc.h * r.uniform(*band))), "start": round(float(r.uniform(0, sc.w))),
             "speed": round(float(r.uniform(34, 58) * (1 if k % 2 == 0 else -1))),
             "size": round(float(size * r.uniform(0.75, 1.1))), "alpha": alpha,
             "phase": round(float(r.uniform(0, 6.28)), 2)} for k in range(count)]


def glades(sc, name, count, color, alpha, radius=(260, 420), band=(0.2, 0.75)):
    """Claros de luz que respiran muy despacio."""
    r = sc.r(name + "claros")
    return [{"pos": point([sc.w * (k + r.uniform(0.2, 0.8)) / count, sc.h * r.uniform(*band)]),
             "radius": round(float(r.uniform(*radius))), "color": color, "alpha": alpha,
             "phase": round(float(r.uniform(0, 100)), 1)} for k in range(count)]


PAPER = [244, 236, 214]
COLD = [224, 232, 238]


def describe(page_id, sc, module, seen):
    if page_id == "r1-01":     # ladera del alba: pétalos a ráfagas, polen y bruma de mañana
        return {"deriva": [drift("petalo", 14, [214, 110, 130], 0.8, [34, 36], [6, 11], 26, 0.75),
                           drift("mota", 10, [255, 236, 190], 0.5, [12, -7], [2, 4], 18)],
                "bruma": mist(sc, "r1", 7, PAPER, 0.30, band=(0.45, 0.92))}
    if page_id == "r2-01":     # acantilado: grullas, cascada, rocío, plumas y bruma
        return {"cascadas": seen["cascadas"], "grullas": birds(sc, "r2", 5, 92, 0.8, (0.05, 0.55)),
                "bruma": mist(sc, "r2", 7, PAPER, 0.32),
                "deriva": [drift("pluma", 4, [250, 246, 232], 0.7, [16, 26], [6, 11], 22, 0.6),
                           drift("mota", 8, [236, 244, 244], 0.55, [10, 12], [2, 4], 14)]}
    if page_id == "r3-01":     # garganta: agua que cae y vapor
        return {"cascadas": seen["cascadas"], "bruma": mist(sc, "r3", 8, PAPER, 0.26, (500, 900), band=(0.55, 0.95)),
                "deriva": [drift("gota", 4, [226, 236, 232], 0.5, [4, 120], [3, 6], 6),
                           drift("mota", 8, [214, 232, 240], 0.5, [9, -10], [2, 4], 16)]}
    if page_id == "r4-01":     # bambú: hojas a ráfagas, motas en la luz y claros
        return {"deriva": [drift("hoja", 9, [86, 122, 66], 0.7, [46, 30], [9, 16], 34, 0.6),
                           drift("mota", 12, [244, 240, 170], 0.55, [8, -5], [2, 4], 22)],
                "claros": glades(sc, "r4", 6, [255, 244, 196], 0.20),
                "bruma": mist(sc, "r4", 5, PAPER, 0.24, band=(0.55, 0.95), speed=9.0)}
    if page_id == "r5-01":     # puentes al atardecer: hojas con viento y bandada lejana
        return {"deriva": [drift("hoja", 8, [176, 96, 52], 0.7, [-52, 26], [7, 12], 30, 0.55)],
                "claros": glades(sc, "r5", 3, [255, 196, 140], 0.14, (420, 620), (0.15, 0.45)),
                "bruma": mist(sc, "r5", 7, [240, 214, 190], 0.28, band=(0.45, 0.95), speed=22.0),
                "aves": birds(sc, "r5", 7, 15, 0.5, (0.08, 0.36))}
    if page_id == "r6-01":     # faroles: luz que late, luciérnagas y velos
        return {"faroles": seen["faroles"], "luces": seen["luces"],
                "deriva": [drift("luciernaga", 6, [255, 208, 112], 0.8, [6, -9], [3, 5], 28)],
                "bruma": mist(sc, "r6", 10, [214, 210, 214], 0.30, (800, 1500), band=(0.3, 0.97), speed=18.0)}
    if page_id == "r7-01":     # pináculo: luna, estrellas, motas y nubes
        return {"faroles": seen["faroles"], "luces": seen["luces"],
                "luna": {"pos": point(module.MOON), "radius": round(module.MOON_R)},
                "estrellas": {"count": 80, "bottom": round(sc.h * 0.5)},
                "deriva": [drift("mota", 12, [214, 222, 255], 0.6, [-9, -4], [2, 4], 20)],
                "bruma": mist(sc, "r7", 8, [190, 194, 218], 0.24, (700, 1400), band=(0.08, 0.95), speed=16.0)}
    # r8: nieve en dos distancias, vaho de las grutas y niebla fría
    return {"deriva": [drift("nieve", 20, [255, 252, 240], 0.85, [-16, 46], [3, 6.5], 18),
                       drift("nieve", 22, [226, 234, 242], 0.55, [-8, 24], [1.6, 3], 10)],
            "luces": seen["luces"] + [{"pos": point([c[0], c[1] - h * 0.1]), "radius": round(half * 0.5)}
                                      for c, half, h in module.CAVES],
            "bruma": mist(sc, "r8", 8, COLD, 0.28, band=(0.55, 0.96), speed=11.0)}


def main():
    C.FAR_SCALE = C.NEAR_SCALE = SMALL
    out = {}
    for page_id in PAGES:
        sc, module, seen, masks = compose(page_id)
        item = describe(page_id, sc, module, seen)
        item["viento"] = masks
        out[page_id] = item
        print(page_id, {k: (len(v) if isinstance(v, (list, dict)) else 1) for k, v in item.items()}, flush=True)
    OUT.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
