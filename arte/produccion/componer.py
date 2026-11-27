#!/usr/bin/env python3
"""Compone el paisaje de las páginas: cada tramo tiene su línea de suelo y todo lo que
crece o se construye se apoya en ella. Solo reescribe `scenery`; la geometría jugable
no se toca.

    ./arte/produccion/componer.py
"""
import json
import pathlib
import random

ROOT = pathlib.Path(__file__).resolve().parents[2]
PAGES = ROOT / "game/content/pages"
SOUND = ROOT / "game/audio/datos/paisajes.json"


def item(kind, x, y, w, h, color="tinta", alpha=0.4, seed=1, flip=False):
    return {"type": kind, "pos": [round(x), round(y)], "w": round(w), "h": round(h), "color": color,
            "alpha": alpha, "seed": seed, "flip": flip}


def spaced(items):
    """Quita árboles, cañas y edificios que se encimarían con otro ya colocado."""
    kept, taken = [], []
    for i in items:
        if i["type"] in ("pino", "bambu", "pabellon", "figura"):
            x, y = i["pos"]
            if any(abs(x - a) < 260 and abs(y - b) < 330 for a, b in taken):
                continue
            taken.append((x, y))
        kept.append(i)
    return kept


def compose(page, data, regions):
    r = random.Random(page)
    width, height = data["size"]
    goals = data["rests"] + [data["target"]]
    far, mist, ground_line, near = [], [], [], []
    for k, goal in enumerate(goals):
        start = data["spawn"] if k == 0 else goals[k - 1]["pos"]
        x0 = min(start[0], goal["pos"][0]) - 220
        x1 = max(start[0], goal["pos"][0]) + 260
        span = x1 - x0
        ground = min(goal["floor"] - 20, height - 60)
        region = regions[k]
        # Lejos: cordillera continua. Cerca: el macizo propio de la región.
        far.append(item("montana", x0 - 200, ground - 110, span + 360, r.uniform(420, 520), "azurita", 0.095, 2 * k + 1, k % 2 == 1))
        color = {"estudio": "tinta", "cumbre": "tinta", "pinos": "malaquita", "rio": "azurita",
                 "bambu": "malaquita", "pabellon": "ocre"}[region]
        tall = 540 if region == "cumbre" else 320
        far.append(item("montana", x0 + span * 0.42, ground - 20, span * 0.66, tall, color, 0.14, 2 * k + 2, k % 2 == 0))
        mist.append(item("niebla", x0 - 300, ground - 250, span + 600, 300, "tinta", 0.6))
        top = min(start[1], goal["pos"][1])
        if region not in ("rio", "pabellon"):
            # Lomas bajas que dan suelo a árboles, cañas y caminantes.
            ground_line.append(item("montana", x0 - 140, ground + 90, span * 0.7, 170, "ocre", 0.15, 2 * k + 3, k % 2 == 0))
            ground_line.append(item("montana", x0 + span * 0.44, ground + 105, span * 0.7, 160, "malaquita", 0.13, 2 * k + 4, k % 2 == 1))
        else:
            ground_line.append(item("agua", x0 - 200, ground - 40, span + 400, 200, "azurita", 0.32, 2 * k))
        if region == "estudio":
            near += [item("pino", x0 + 130, ground, 300, 330, alpha=0.4, seed=1),
                     item("figura", x0 + span * 0.55, ground + 6, 120, 120, alpha=0.55),
                     item("aves", x0 + span * 0.45, top - 200, 380, 140, alpha=0.4, seed=1)]
        elif region == "cumbre":
            near += [item("pino", x0 + span * 0.82, ground, 300, 290, alpha=0.36, seed=2, flip=True),
                     item("aves", x0 + span * 0.25, top - 220, 480, 180, alpha=0.4, seed=2)]
        elif region == "pinos":
            near += [item("pino", x0 + 120, ground, 300, 380, alpha=0.42, seed=1),
                     item("pino", x1 - 40, ground, 300, 330, alpha=0.4, seed=1, flip=True)]
        elif region == "rio":
            near += [item("agua", x0 - 160, ground - 150, span + 320, 230, "azurita", 0.38, 1 + k % 2),
                     item("barca", x0 + span * 0.30, ground - 50, 230, 150, alpha=0.46),
                     item("puente", x0 + span * 0.60, ground - 60, 380, 110, "ocre", 0.4)]
        elif region == "bambu":
            near += [item("bambu", x0 + 80, ground, 200, 480, "malaquita", 0.38, 1),
                     item("bambu", x0 + span * 0.60, ground + 10, 200, 390, "malaquita", 0.30, 2),
                     item("bambu", x1 - 60, ground, 200, 540, "malaquita", 0.38, 1, True),
                     item("luna", x0 + span * 0.72, top - 170, 170, 150, "ocre", 0.5)]
        elif region == "pabellon":
            near += [item("agua", x0 - 120, ground - 70, span + 260, 190, "azurita", 0.34, 2),
                     item("pabellon", x0 + span * 0.72, ground, 300, 310, alpha=0.44),
                     item("figura", x0 + span * 0.40, ground, 110, 110, alpha=0.52, flip=True),
                     item("bambu", x1, ground, 160, 340, "malaquita", 0.3, 2, True)]
    last = data["target"]["pos"]
    near += [item("sello", 60, 90, 46, 150, alpha=0.7),
             item("sello", min(last[0] + 760, width - 150), last[1] - 90, 62, 150, alpha=0.7),
             item("montana", last[0] + 240, data["target"]["floor"], 900, 520, "tinta", 0.15, 5)]
    out = far + mist + ground_line + spaced(near)
    for i in out:
        i["pos"] = [max(-500, min(i["pos"][0], round(width) + 500)), max(-500, min(i["pos"][1], round(height) + 500))]
        i["w"], i["h"] = min(i["w"], 4000), min(i["h"], 3000)
    return out


def main():
    sound = json.loads(SOUND.read_text(encoding="utf-8"))["paginas"]
    for page, regions in sound.items():
        path = PAGES / (page + ".json")
        data = json.loads(path.read_text(encoding="utf-8"))
        data["scenery"] = compose(page, data, regions)
        path.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print(page, len(data["scenery"]), "elementos")


if __name__ == "__main__":
    main()
