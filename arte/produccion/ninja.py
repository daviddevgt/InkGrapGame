#!/usr/bin/env python3
"""Pinta al protagonista, el ninja de tinta, por piezas.

    ./arte/produccion/ninja.py

Todas las piezas del cuerpo comparten lienzo y centro: el centro del lienzo es el centro
físico de la gota y `R` píxeles equivalen a `Sim.RADIUS`. El personaje mira a la derecha;
el juego lo refleja. Ver docs/design/protagonista.md.
"""
import numpy as np
from PIL import Image
from scipy import ndimage

import pathlib

from taller import SS, Sheet, fbm, smooth

R = 100               # radio de colisión en píxeles de la textura
SIDE = 320            # lienzo cuadrado: ±1,6 radios
C = SIDE / 2
OUT = pathlib.Path(__file__).resolve().parents[2] / "game/arte/ninja"
ICONS = OUT.parent / "icono"

CARBON = (27, 28, 35)
TINTA_GRIS = (62, 63, 70)
PIZARRA = (48, 64, 90)
PIZARRA_CLARA = (104, 124, 150)
BERMELLON = (184, 64, 47)
BERMELLON_HONDO = (122, 36, 30)
BERMELLON_LUZ = (216, 104, 74)
BEIGE = (237, 214, 175)
BEIGE_SOMBRA = (200, 163, 125)
ORO = (160, 135, 70)
OLIVA = (105, 103, 60)
PAPEL = (241, 229, 197)


def at(x, y):
    """Coordenadas en radios, desde el centro."""
    return [C + x * R, C + y * R]


def line(sheet, points, widths, color, opacity=1.0, dry=0.0, dry_end=None, seed=0, ragged=1.0, pool=0.25):
    sheet.brush([at(*p) for p in points], [w * R for w in widths], color, opacity, dry, dry_end,
                seed=seed, ragged=ragged, pool=pool)


def grid():
    gy, gx = (np.mgrid[0:SIDE * SS, 0:SIDE * SS] + 0.5) / SS
    return gx, gy, (gx - C) / R, (gy - C) / R


def blob(radius, wobble, seed, feather=0.0):
    """Cobertura de una mancha redonda e irregular, y su distancia normalizada al borde."""
    gx, gy, x, y = grid()
    d = np.hypot(x, y)
    a = np.arctan2(y, x)
    k = seed * 3.17
    rough = fbm(np.cos(a) * 2.2 + k, np.sin(a) * 2.2 + 5, 3) - 0.5
    fine = fbm(np.cos(a) * 11 + k, np.sin(a) * 11 + 2, 3) - 0.5
    edge = radius * (1 + wobble * rough + wobble * 0.45 * fine)
    edge = edge + (fbm(gx / 4.0 + k, gy / 4.0, 3) - 0.5) * feather
    px = 1.2 / R
    return smooth(edge + px, edge - px, d), edge - d


def paint_over(sheet, color, alpha):
    sheet._over(0, 0, color, np.clip(alpha, 0, 1))


def clipped(sheet, mask, layer, opacity=1.0):
    """Pega `layer` solo donde `mask` cubre."""
    layer.a *= mask
    sheet.put(layer, 0, 0, opacity)


def polygon(points):
    """Cobertura de un polígono suave de borde irregular (coordenadas en radios)."""
    s = Sheet(SIDE, SIDE)
    s.wash([at(*p) for p in points], (0, 0, 0), 1.0, 1.0, edge=0.0, grain=0.0, soft=0.35, seed=len(points))
    return np.clip(s.a * 1.15, 0, 1)


def halo():
    """Reserva de papel alrededor del cuerpo: separa al personaje de la tinta oscura."""
    s = Sheet(SIDE, SIDE)
    soft, _ = blob(1.27, 0.09, 4, 0.12)
    core, _ = blob(1.17, 0.07, 4, 0.05)
    paint_over(s, PAPEL, np.maximum(ndimage.gaussian_filter(soft, 4 * SS) * 0.6, core * 0.94))
    return s


def body(variant):
    """Cuerpo y capucha. Tres variantes casi iguales: la tinta sigue viva."""
    s = Sheet(SIDE, SIDE)
    gx, gy, x, y = grid()
    mask, depth = blob(1.0, 0.075, 1 + variant * 0.23, 0.035)
    # Punta de la capucha, hacia atrás: la silueta deja de ser un círculo.
    lift = [0.0, 0.035, -0.025][variant]
    tip = Sheet(SIDE, SIDE)
    line(tip, [(-0.40, -0.74), (-0.88, -0.90 + lift), (-1.36, -0.82 + lift * 2)], [0.62, 0.34, 0.03],
         CARBON, 1.0, 0.0, 0.35, seed=f"punta{variant}", ragged=1.3)
    s.put(tip, 0, 0)
    line(s, [(-0.55, -0.82), (-0.90, -0.92 + lift), (-1.24, -0.85 + lift * 2)], [0.01, 0.09, 0.01],
         PIZARRA_CLARA, 0.7, 0.4, 0.85, seed=f"puntaluz{variant}", ragged=1.8)
    paint_over(s, CARBON, mask)
    # Pigmento desigual: charcos pizarra arriba, negro denso abajo.
    k = variant * 0.31
    pool = fbm(gx / 38 + 3 + k, gy / 38 + k, 4)
    light = smooth(1.0, 0.1, np.hypot(x + 0.15, y + 0.62))
    paint_over(s, PIZARRA, mask * light * smooth(0.25, 0.75, pool) * 0.95)
    paint_over(s, TINTA_GRIS, mask * smooth(0.55, 0.8, fbm(gx / 17, gy / 17 + k, 3)) * 0.35)
    rim = np.exp(-np.clip(depth, 0, None) / 0.13) * mask
    paint_over(s, (11, 11, 15), rim * 0.95)
    fold = Sheet(SIDE, SIDE)
    # Pliegues de la capucha en pincel seco: dan volumen sin sombreado liso.
    line(fold, [(-0.68, -0.52), (-0.30, -0.86), (0.22, -0.90), (0.62, -0.66)], [0.02, 0.15, 0.11, 0.01],
         PIZARRA_CLARA, 0.85, 0.35, 0.8, seed=f"luz{variant}", ragged=1.6)
    line(fold, [(-0.86, -0.02), (-0.78, 0.34), (-0.55, 0.62)], [0.02, 0.09, 0.01],
         PIZARRA_CLARA, 0.6, 0.45, 0.85, seed=f"costado{variant}", ragged=1.6)
    for n, (a0, a1, d) in enumerate([(2.5, 3.7, 0.74), (0.5, 1.5, 0.84), (3.6, 4.4, 0.86)]):
        a = np.linspace(a0, a1, 6)
        line(fold, list(zip(np.cos(a) * d, np.sin(a) * d)), [0.02, 0.10, 0.09, 0.01], PIZARRA, 0.8, 0.5, 0.9,
             seed=f"giro{variant}-{n}", ragged=2.0)
    clipped(s, mask, fold)
    # Cerdas sueltas que escapan del contorno.
    for n, (a, reach) in enumerate([(2.35, 1.10), (2.75, 1.13), (1.0, 1.07), (-0.55, 1.08)]):
        a += variant * 0.05
        line(s, [(np.cos(a - 0.35) * 0.96, np.sin(a - 0.35) * 0.96), (np.cos(a) * 1.0, np.sin(a) * 1.0),
                 (np.cos(a + 0.22) * reach, np.sin(a + 0.22) * reach)], [0.02, 0.075, 0.005], CARBON, 0.9,
             0.1, 0.6, seed=f"cerda{variant}-{n}", ragged=1.6)
    return s


FACE = [(-0.50, -0.30), (-0.14, -0.42), (0.36, -0.42), (0.80, -0.30), (0.92, -0.06), (0.82, 0.22),
        (0.32, 0.34), (-0.14, 0.31), (-0.50, 0.16), (-0.60, -0.08)]


def face():
    """Abertura de la capucha: la franja de piel donde viven los ojos."""
    s = Sheet(SIDE, SIDE)
    gx, gy, x, y = grid()
    mask = polygon(FACE)
    paint_over(s, BEIGE, mask)
    shade = Sheet(SIDE, SIDE)
    # Sombra de la capucha sobre la frente.
    line(shade, [(-0.62, -0.18), (-0.20, -0.38), (0.45, -0.38), (0.92, -0.16)], [0.10, 0.20, 0.20, 0.08],
         BEIGE_SOMBRA, 0.85, seed="sombra", ragged=1.4)
    clipped(s, mask, shade)
    paint_over(s, (226, 150, 120), mask * smooth(0.26, 0.02, np.hypot(x - 0.70, (y - 0.12) * 1.4)) * 0.55)
    rim = np.clip(mask - ndimage.gaussian_filter(mask, 3.0 * SS), 0, 1)
    paint_over(s, CARBON, rim * 1.5)
    # Borde de la capucha, de un solo trazo.
    line(s, [(-0.58, 0.12), (-0.64, -0.14), (-0.38, -0.38), (0.12, -0.48), (0.62, -0.40), (0.94, -0.14)],
         [0.02, 0.10, 0.13, 0.12, 0.11, 0.02], CARBON, 1.0, seed="borde", ragged=1.2)
    return s


EYES = (-0.04, 0.50)     # centro de cada ojo
EYE_Y = -0.065


def eyes(kind):
    s = Sheet(SIDE, SIDE)
    for n, cx in enumerate(EYES):
        seed = f"ojo-{kind}-{n}"
        # El de lejos, algo menor: vista de tres cuartos.
        k = 1.0 if n == 0 else 0.92
        side = -1.0 if n == 0 else 1.0
        if kind in ("abiertos", "foco"):
            h = (0.15 if kind == "abiertos" else 0.105) * k
            y0 = EYE_Y + (0.0 if kind == "abiertos" else 0.035)
            line(s, [(cx, y0 - h), (cx, y0), (cx, y0 + h)], [0.22 * k, 0.28 * k, 0.22 * k], CARBON, 1.0,
                 seed=seed, ragged=0.45, pool=0.0)
            line(s, [(cx + 0.025, y0 - h * 0.55), (cx + 0.055, y0 - h * 0.35)], [0.075, 0.06], (252, 246, 232),
                 0.97, seed=seed + "b", ragged=0.1, pool=0.0)
            if kind == "foco":
                # Cejas hacia el centro: decisión, no enfado.
                line(s, [(cx + side * 0.21, -0.30), (cx - side * 0.15, -0.185)], [0.05, 0.12], CARBON, 1.0,
                     seed=seed + "c", ragged=0.5, pool=0.0)
        elif kind == "cerrados":
            line(s, [(cx - 0.14 * k, EYE_Y + 0.02), (cx, EYE_Y + 0.085), (cx + 0.14 * k, EYE_Y + 0.02)],
                 [0.03, 0.095, 0.03], CARBON, 1.0, seed=seed, ragged=0.4, pool=0.0)
        elif kind == "feliz":
            line(s, [(cx - 0.15 * k, EYE_Y + 0.08), (cx, EYE_Y - 0.085), (cx + 0.15 * k, EYE_Y + 0.08)],
                 [0.04, 0.12, 0.04], CARBON, 1.0, seed=seed, ragged=0.4, pool=0.0)
        elif kind == "dolor":
            line(s, [(cx + side * 0.12, EYE_Y - 0.14), (cx - side * 0.10, EYE_Y + 0.01),
                     (cx + side * 0.12, EYE_Y + 0.13)], [0.04, 0.115, 0.04], CARBON, 1.0, seed=seed,
                 ragged=0.4, pool=0.0)
    return s


def mask():
    """Tela que cubre la parte baja del rostro, con pliegues y costura."""
    s = Sheet(SIDE, SIDE)
    gx, gy, x, y = grid()
    cover = polygon([(-0.72, 0.10), (-0.30, 0.24), (0.20, 0.15), (0.44, 0.07), (0.66, 0.17), (0.99, 0.08),
                     (0.90, 0.46), (0.62, 0.75), (0.15, 0.93), (-0.36, 0.84), (-0.70, 0.52)])
    inside, _ = blob(0.875, 0.06, 1, 0.03)
    cover = cover * inside
    paint_over(s, PIZARRA, cover)
    paint_over(s, (34, 44, 62), cover * smooth(0.35, 0.95, y) * 0.9)
    paint_over(s, PIZARRA_CLARA, cover * smooth(0.52, 0.78, fbm(gx / 21, gy / 12, 3)) * 0.4)
    cloth = Sheet(SIDE, SIDE)
    line(cloth, [(-0.62, 0.19), (-0.28, 0.30), (0.22, 0.22), (0.45, 0.14), (0.68, 0.24), (0.93, 0.15)],
         [0.02, 0.085, 0.085, 0.09, 0.075, 0.02], (138, 156, 178), 0.9, 0.1, 0.45, seed="filo", ragged=1.1)
    line(cloth, [(0.44, 0.17), (0.34, 0.40), (0.08, 0.55)], [0.07, 0.05, 0.01], (22, 27, 40), 0.9,
         0.1, 0.6, seed="pliegue1", ragged=1.2)
    line(cloth, [(-0.58, 0.36), (-0.25, 0.50), (0.05, 0.50)], [0.01, 0.055, 0.01], (22, 27, 40), 0.8,
         0.2, 0.6, seed="pliegue2", ragged=1.2)
    clipped(s, cover, cloth)
    return s


def sash():
    """Fajín de oliva y oro apagado."""
    s = Sheet(SIDE, SIDE)
    cloth = Sheet(SIDE, SIDE)
    line(cloth, [(-0.90, 0.48), (-0.40, 0.68), (0.15, 0.72), (0.62, 0.62), (0.94, 0.42)],
         [0.13, 0.17, 0.17, 0.15, 0.10], OLIVA, 1.0, seed="fajin", ragged=0.9)
    line(cloth, [(-0.78, 0.50), (-0.36, 0.66), (0.14, 0.69), (0.70, 0.55)], [0.01, 0.06, 0.06, 0.01], ORO,
         0.95, 0.15, 0.5, seed="hilo", ragged=0.9)
    inside, _ = blob(0.885, 0.06, 1, 0.03)
    clipped(s, inside, cloth)
    # Nudo con dos puntas cortas.
    line(s, [(0.27, 0.70), (0.38, 0.72), (0.49, 0.69)], [0.10, 0.19, 0.10], ORO, 1.0, seed="nudo", ragged=0.9)
    line(s, [(0.37, 0.76), (0.31, 0.93), (0.22, 1.04)], [0.11, 0.08, 0.02], OLIVA, 1.0, 0.0, 0.3,
         seed="cabo1", ragged=1.0)
    line(s, [(0.43, 0.76), (0.50, 0.92), (0.52, 1.02)], [0.09, 0.06, 0.01], ORO, 1.0, 0.0, 0.3,
         seed="cabo2", ragged=1.0)
    return s


def band():
    """Bandana bermellón con su nudo atrás."""
    s = Sheet(SIDE, SIDE)
    path = [(-0.99, -0.40), (-0.55, -0.53), (0.02, -0.62), (0.55, -0.55), (0.93, -0.36)]
    line(s, path, [0.19, 0.25, 0.27, 0.24, 0.13], BERMELLON, 1.0, seed="bandana", ragged=1.25, pool=0.55)
    line(s, [(-0.92, -0.46), (-0.34, -0.62), (0.36, -0.66), (0.86, -0.46)], [0.02, 0.10, 0.09, 0.01],
         BERMELLON_HONDO, 0.75, 0.55, 0.95, seed="cerdas", ragged=1.8)
    line(s, [(-0.80, -0.38), (-0.30, -0.49), (0.28, -0.52), (0.82, -0.36)], [0.01, 0.075, 0.07, 0.01],
         BERMELLON_HONDO, 0.9, 0.1, 0.5, seed="doblez", ragged=1.0)
    line(s, [(-0.50, -0.62), (-0.02, -0.71), (0.40, -0.66)], [0.01, 0.065, 0.01], BERMELLON_LUZ, 0.9,
         0.2, 0.7, seed="brillo", ragged=1.2)
    line(s, [(-1.07, -0.48), (-0.97, -0.38), (-0.93, -0.27)], [0.14, 0.30, 0.13], BERMELLON, 1.0,
         seed="lazo", ragged=0.9)
    line(s, [(-1.03, -0.42), (-0.93, -0.36)], [0.04, 0.07], BERMELLON_HONDO, 0.9, seed="lazo2", ragged=0.8)
    return s


def ribbon(name, base, deep, light):
    """Tira de tela tendida de izquierda (nudo) a derecha (punta deshilachada)."""
    s = Sheet(256, 64)
    s.brush([[3, 32], [70, 30], [160, 34], [252, 32]], [40, 50, 36, 5], base, 1.0, 0.0, 0.5,
            seed=name, ragged=1.5, pool=0.3)
    s.brush([[8, 42], [90, 40], [190, 38]], [4, 12, 1], deep, 0.9, 0.1, 0.7, seed=name + "d", ragged=1.2)
    s.brush([[20, 21], [100, 22], [170, 27]], [1, 7, 1], light, 0.85, 0.2, 0.8, seed=name + "l", ragged=1.2)
    return s


def wisp():
    """Estela de tinta del disparo: ancha junto al cuerpo (derecha) y seca al final."""
    s = Sheet(256, 96)
    s.brush([[250, 48], [170, 44], [80, 52], [6, 48]], [46, 34, 18, 2], CARBON, 0.92, 0.1, 0.95,
            seed="estela", ragged=2.2)
    s.brush([[225, 22], [150, 18], [70, 24]], [12, 8, 1], CARBON, 0.7, 0.3, 0.9, seed="estela2", ragged=2.0)
    s.brush([[215, 74], [165, 80], [105, 74]], [10, 6, 1], PIZARRA, 0.75, 0.3, 0.9, seed="estela3", ragged=2.0)
    return s


def parts():
    out = {"halo": halo(), "rostro": face(), "mascara": mask(), "fajin": sash(), "bandana": band(),
           "cinta": ribbon("cinta", BERMELLON, BERMELLON_HONDO, BERMELLON_LUZ),
           "bufanda": ribbon("bufanda", (92, 112, 140), PIZARRA, (150, 164, 182)),
           "estela": wisp()}
    for i in range(3):
        out[f"cuerpo_{i}"] = body(i)
    for kind in ("abiertos", "foco", "cerrados", "feliz", "dolor"):
        out[f"ojos_{kind}"] = eyes(kind)
    return out


def icons(made):
    """Icono de la aplicación, compuesto con las mismas piezas que el personaje."""
    figure = Image.new("RGBA", (SIDE, SIDE))
    for name in ("cuerpo_0", "rostro", "ojos_foco", "mascara", "fajin", "bandana"):
        figure.alpha_composite(made[name].image())
    tail = made["cinta"].image().transpose(Image.FLIP_LEFT_RIGHT)
    # La reserva de papel va debajo de las cintas para no taparlas.
    behind = made["halo"].image()
    for size, turn, where in (((92, 28), -14, (2, 108)), ((74, 24), 22, (16, 132))):
        piece = tail.resize(size, Image.LANCZOS).rotate(turn, Image.BICUBIC, expand=True)
        behind.alpha_composite(piece, where)
    behind.alpha_composite(figure)
    # Frente adaptable: la silueta cabe en el círculo central que ningún lanzador recorta.
    front = Image.new("RGBA", (432, 432))
    front.alpha_composite(behind.resize((330, 330), Image.LANCZOS), (62, 55))
    gy, gx = np.mgrid[0:432, 0:432].astype(float)
    grain = (fbm(gx / 60, gy / 60, 4) - 0.5)[..., None] * 34
    glow = smooth(300.0, 40.0, np.hypot(gx - 216, gy - 216))[..., None] * 10
    paper = np.clip(np.array((228, 208, 164), float) + grain + glow, 0, 255).astype(np.uint8)
    back = Image.fromarray(paper).convert("RGBA")
    full = Image.alpha_composite(back, front).crop((60, 60, 372, 372))
    out = ICONS
    out.mkdir(parents=True, exist_ok=True)
    front.save(out / "icono_frente.png")
    back.save(out / "icono_fondo.png")
    full.resize((192, 192), Image.LANCZOS).save(out / "icono_192.png")
    full.resize((512, 512), Image.LANCZOS).save(out / "icono.png")


if __name__ == "__main__":
    made = parts()
    for name, sheet in made.items():
        sheet.save(OUT / (name + ".png"))
        print("pintada: ninja/" + name)
    icons(made)
    print("pintado: icono")
