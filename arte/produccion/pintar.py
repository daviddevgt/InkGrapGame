#!/usr/bin/env python3
"""Pinta el arte del juego.

    ./arte/produccion/pintar.py                    todo
    ./arte/produccion/pintar.py --muestra CARPETA  vistas previas sobre papel
"""
import json
import pathlib
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import letras
import paisaje
import portada
from taller import BERMELLON, PAPEL, Sheet

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/arte"
SCREEN = portada.SCREEN


def menu_stroke(name, w, h, color, opacity, dry_end):
    s = Sheet(w, h)
    mid = h / 2
    s.brush([[14, mid + 3], [w * 0.2, mid - 1], [w * 0.6, mid + 1], [w - 20, mid - 4]],
            [h * 0.34, h * 0.72, h * 0.56, h * 0.2], color, opacity, 0.02, dry_end, seed=name, ragged=1.3)
    return s


def paint(job):
    kind, name = job
    if kind == "titulo":
        letras.title(0.74).save(OUT / "titulo.png")
    elif kind == "portada":
        portada.cover().save(OUT / "portada.png")
    elif kind == "trazos":
        menu_stroke("trazo-foco", 340, 56, BERMELLON, 0.9, 0.78).save(OUT / "trazo_foco.png")
        menu_stroke("trazo-reposo", 340, 56, PAPEL, 0.62, 0.7).save(OUT / "trazo_reposo.png")
    return name


def scenery():
    items = paisaje.library()
    index = {}
    for name, (sheet, anchor, ref) in items.items():
        sheet.save(OUT / "escenario" / (name + ".png"))
        index[name] = {"ancla": [round(float(anchor[0]), 1), round(float(anchor[1]), 1)],
                       "referencia": [round(float(ref[0]), 1), round(float(ref[1]), 1)]}
    (OUT / "escenario.json").write_text(json.dumps(index, indent=1) + "\n", encoding="utf-8")
    return len(index)


def preview(folder):
    folder = pathlib.Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    paper = Image.new("RGBA", SCREEN, (233, 218, 182, 255))
    shot = paper.copy()
    shot.alpha_composite(Image.open(OUT / "portada.png").crop((portada.WING, 0, portada.WING + SCREEN[0], SCREEN[1])))
    title = Image.open(OUT / "titulo.png")
    shot.alpha_composite(title, (40, 36))
    shot.convert("RGB").save(folder / "portada.png")
    files = sorted((OUT / "escenario").glob("*.png"))
    sheet = Image.new("RGBA", (1600, 300 * ((len(files) + 3) // 4)), (233, 218, 182, 255))
    for i, f in enumerate(files):
        image = Image.open(f)
        image.thumbnail((400, 300))
        sheet.alpha_composite(image, ((i % 4) * 400, (i // 4) * 300))
    sheet.convert("RGB").save(folder / "escenario.png")


def main():
    if "--muestra" in sys.argv:
        preview(sys.argv[sys.argv.index("--muestra") + 1])
        return
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[sys.argv.index("--solo") + 1].split(",") if "--solo" in sys.argv else None
    jobs = [("titulo", "titulo"), ("portada", "portada"), ("trazos", "trazos")]
    with ProcessPoolExecutor() as pool:
        futures = [pool.submit(paint, j) for j in jobs if not only or j[0] in only]
        if not only or "paisaje" in only:
            futures.append(pool.submit(scenery))
        for f in futures:
            print("pintado:", f.result())
    size = sum(p.stat().st_size for p in OUT.rglob("*.png"))
    print("%.1f MB" % (size / 1e6))


if __name__ == "__main__":
    main()
