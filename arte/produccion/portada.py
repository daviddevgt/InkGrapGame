"""La portada: paisaje de montañas y agua (山水) compuesto en tres planos.

Las montañas, el pino y los peñascos de aquí son solo de la portada. El pabellón,
la barca, el agua, las aves y el bambú son las mismas ilustraciones de las páginas.

Cada forma se pinta entera y es opaca para lo que tiene detrás: primero recorta lo
anterior con su silueta y después deja su pigmento, que puede aclararse hasta el
papel sin que asomen las crestas de atrás.
"""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.interpolate import PchipInterpolator

import paisaje
from taller import MALAQUITA, SS, TINTA, Sheet, fbm, noise, rng, smooth, spline

SCREEN = (1280, 800)
# La portada se pinta con dos alas para llenar pantallas alargadas (hasta 2,4 : 1).
# La composición original ocupa de x=0 a x=1280; las alas quedan fuera.
WING = 320
W, H = SCREEN[0] + WING * 2, SCREEN[1]
GX = (np.arange(W * SS) + 0.5) / SS - WING
GY = (np.arange(H * SS) + 0.5)[:, None] / SS
XX = np.broadcast_to(GX, (H * SS, W * SS))
YY = np.broadcast_to(GY, (H * SS, W * SS))


class Plane(Sheet):
    """Hoja del ancho de la portada, dibujada en las coordenadas de la composición."""

    def __init__(self):
        super().__init__(W, H)

    def brush(self, points, *args, **kwargs):
        super().brush(np.asarray(points, float) + [WING, 0], *args, **kwargs)

    def wash(self, polygon, *args, **kwargs):
        super().wash(np.asarray(polygon, float) + [WING, 0], *args, **kwargs)

    def put(self, other, x, y, opacity=1.0):
        # Entre hojas del mismo ancho las coordenadas ya coinciden.
        super().put(other, x if isinstance(other, Plane) else x + WING, y, opacity)


def mix(a, b, t):
    return paisaje.mix(a, b, t)


def _seed(name):
    return float(rng(name).uniform(0, 400))


def ridge_line(name, points, rough):
    """Altura de la cresta en cada columna: curvas suaves entre los puntos dados, con
    quiebros de roca de varios tamaños. Fuera del primer y último punto no hay monte."""
    p = np.asarray(points, float)
    y = PchipInterpolator(p[:, 0], p[:, 1], extrapolate=False)(GX)
    k = _seed(name)
    # El perfil se deforma en horizontal para que ninguna ladera sea una recta.
    big = (fbm(GX / 47.0 + k, GX * 0 + k, 3) - 0.5) * 2.0
    mid = (fbm(GX / 15.0, GX * 0 + k + 9.0, 3) - 0.5) * 2.0
    ledge = np.abs(fbm(GX / 29.0 + k * 2, GX * 0 + 4.0, 2) - 0.5)
    y = y + rough * (big * 1.0 + mid * 0.42 - ledge * 1.1)
    return y, (p[0, 0], p[-1, 0])


class Form:
    """Una masa de montaña o de roca."""

    def __init__(self, name, points, rough=7.0):
        self.name = name
        self.r = rng(name)
        self.k = _seed(name)
        self.y, self.span = ridge_line(name, points, rough)
        inside = np.isfinite(self.y)
        self.top = np.where(inside, np.nan_to_num(self.y, nan=H * 2.0), H * 2.0)
        self.depth = YY - self.top[None, :]
        self.mask = smooth(-0.8, 0.8, self.depth)
        self.layer = Plane()

    def at(self, x):
        i = int(np.clip((x + WING) * SS, 0, W * SS - 1))
        return float(self.top[i])

    def body(self, colors, crest, floor, reach, foot, grain=0.5, light=0.0):
        """Aguada de todo el cuerpo: densa junto a la cresta, más clara hacia abajo y
        disuelta al llegar a `foot`. colors: dos pigmentos que se mezclan en manchas."""
        k = self.k
        x, y, d = XX, YY, self.depth
        # Coordenadas deformadas: las manchas no se repiten ni forman bandas.
        wx = x + (fbm(x / 80 + k, y / 80, 3) - 0.5) * 90
        wy = y + (fbm(x / 80, y / 80 + k, 3) - 0.5) * 70
        blend = smooth(0.34, 0.68, fbm(wx / 120 + k * 3, wy / 90, 3))
        color = (np.asarray(colors[0], float)[None, None, :] * (1 - blend)[..., None]
                 + np.asarray(colors[1], float)[None, None, :] * blend[..., None])
        alpha = floor + (crest - floor) * np.exp(-np.clip(d, 0, None) / reach)
        pool = fbm(wx / 46 + k, wy / 62 + k, 4)
        alpha = alpha * (1 + grain * (pool - 0.5) * 2.0)
        # Bordes de agua: donde el pigmento se secó queda una orla más oscura.
        tide = np.exp(-((fbm(wx / 66, wy / 40 + k * 5, 3) - 0.55) / 0.018) ** 2)
        alpha = alpha * (1 + tide * 0.22 * grain)
        if light:
            alpha = alpha * (1 - light * smooth(0.45, 0.78, fbm(wx / 70 + 31, wy / 120 + k, 3)))
        # Grano del pigmento asentado en el papel.
        alpha = alpha * (0.9 + 0.2 * noise(x / 1.5, y / 1.5)) * (0.94 + 0.12 * noise(x / 4.5 + k, y / 4.5))
        rim = np.exp(-np.clip(d - 1.0, 0, None) / 3.5) * 0.12 * crest
        melt = 1 - smooth(foot[0], foot[1], y + (fbm(x / 110 + k, y / 60, 3) - 0.5) * 46)
        alpha = np.clip((alpha + rim) * self.mask * melt, 0, 1)
        self.layer._over(0, 0, color, alpha)

    def shade(self, spine, width, color, opacity, side=1.0):
        """Sombra de un pliegue: nítida en la arista y diluida hacia un lado."""
        path, _ = spline(spine, 4.0)
        path = path[np.argsort(path[:, 1])]
        yy = GY[:, 0]
        along = (yy - path[0, 1]) / max(path[-1, 1] - path[0, 1], 1)
        edge = np.interp(yy, path[:, 1], path[:, 0])
        k = self.k + spine[0][0]
        wobble = (fbm(yy / 17.0 + k, yy * 0 + 2.0, 3) - 0.5) * 16
        u = side * (XX - (edge + wobble)[:, None])
        reach = (width * (0.25 + 0.9 * np.clip(along, 0, 1)))[:, None]
        band = smooth(-2.5, 2.5, u) * np.clip(1 - u / reach, 0, 1) ** 1.5
        band = band * (smooth(0.0, 0.16, along) * (1 - smooth(0.55, 1.0, along)))[:, None]
        streak = fbm((XX + (YY - path[0, 1]) * -0.28 * side) / 6.0 + k, YY / 52.0, 3)
        alpha = np.clip(opacity * band * (0.45 + 1.15 * streak) * self.mask, 0, 1)
        self.layer._over(0, 0, color, alpha)

    def crest(self, color, widths, opacity, pieces, dry=(0.1, 0.55), sink=1.2):
        """Contorno en pinceladas sueltas. pieces: tramos (x inicial, x final)."""
        for n, (a, b) in enumerate(pieces):
            xs = np.linspace(a, b, max(int(abs(b - a) / 9), 4))
            pts = np.stack([xs, [self.at(x) + sink for x in xs]], 1)
            pts = pts[pts[:, 1] < H]
            if len(pts) < 3:
                continue
            w = widths * self.r.uniform(0.25, 1.15, 6)
            w[0] *= 0.35
            w[-1] *= 0.2
            self.layer.brush(pts, w, color, opacity * self.r.uniform(0.82, 1.0), dry[0], dry[1],
                             seed=f"{self.name}c{n}", ragged=1.5)

    def ridge_fold(self, spine, color, width, opacity, dry=0.45):
        """Arista interior: una pincelada que baja y se pierde."""
        r = self.r
        path, _ = spline(spine, 3.0)
        n = len(path)
        seed = f"{self.name}p{int(spine[0][0])}{int(spine[0][1])}"
        for j, (a, b, k) in enumerate([(0.0, 0.46, 1.0), (0.56, 0.9, 0.7)]):
            part = path[int(a * n): int(b * n): 4] + r.uniform(-2.0, 2.0, 2)
            if len(part) < 3:
                continue
            w = [width * 0.3 * k, width * 1.25 * k, width * 0.7 * k, 0.4]
            self.layer.brush(part, w, color, opacity * k * 0.9, dry * 0.7, min(dry + 0.4, 0.88),
                             seed=f"{seed}{j}", ragged=2.0)
        # Ramales: la roca se parte hacia los lados.
        for j in range(5):
            i = int(r.uniform(0.08, 0.8) * (n - 1))
            side = r.choice([-1.0, 1.0])
            ln = r.uniform(9, 24)
            q = path[i]
            self.layer.brush([q, q + [side * ln * 0.45, ln * 0.35], q + [side * ln * 0.7, ln * 0.95]],
                             [width * 0.65, width * 0.4, 0.3], color, opacity * r.uniform(0.45, 0.75), 0.2, 0.75,
                             seed=f"{seed}r{j}", ragged=1.8)

    def hemp(self, spine, color, count, spread, length, opacity, width=2.0, side=1.0):
        """Textura «de fibra de cáñamo»: trazos finos y curvos que siguen la ladera."""
        path, _ = spline(spine, 3.0)
        r = self.r
        for n in range(count):
            i = int(r.uniform(0.04, 0.9) * (len(path) - 2))
            p = path[i]
            t = path[min(i + 12, len(path) - 1)] - p
            t = t / max(np.linalg.norm(t), 1e-6)
            across = np.array([-t[1], t[0]])
            if across[0] * side < 0:
                across = -across
            q = p + across * abs(r.normal(0, spread)) + t * r.uniform(-8, 14)
            if q[1] < self.at(q[0]) + 4:
                continue
            ln = r.uniform(*length)
            bow = across * r.uniform(-0.16, 0.2) * ln
            self.layer.brush([q, q + t * ln * 0.5 + bow, q + t * ln], [0.4, r.uniform(0.6, 1.0) * width, 0.3],
                             color, opacity * r.uniform(0.55, 1.0) * (1 - 0.4 * i / len(path)), 0.2, 0.72,
                             seed=f"{self.name}h{int(p[0])}{n}")

    def scumble(self, spine, color, count, spread, length, width, opacity, slant=0.5, side=1.0):
        """Pincel seco de costado: manchas anchas y rotas que dan cuerpo a la roca."""
        path, _ = spline(spine, 3.0)
        r = self.r
        for n in range(count):
            i = int(r.uniform(0.0, 0.92) * (len(path) - 1))
            q = path[i] + [side * abs(r.normal(0, spread)), r.uniform(-6, 12)]
            q[1] = max(q[1], self.at(q[0]) + 5)
            ln = r.uniform(*length) * r.uniform(0.8, 2.0)
            lean = side * slant * r.uniform(0.2, 1.7)
            d = np.array([lean, 1.0]) / np.hypot(lean, 1.0)
            self.layer.brush([q, q + d * ln * 0.5 + [r.uniform(-4, 4), 0], q + d * ln],
                             [width * r.uniform(0.2, 0.6), width * r.uniform(0.35, 1.15), 0.6], color,
                             opacity * r.uniform(0.35, 0.9), r.uniform(0.62, 0.76), 0.9,
                             seed=f"{self.name}s{int(spine[0][0])}{n}", ragged=2.6)

    def dots(self, centres, color, count, size, opacity, spread=(15, 8)):
        """Puntos de musgo en racimos, donde la roca retiene vegetación."""
        r = self.r
        for c, (x, y) in enumerate(centres):
            y = self.at(x) + y
            for n in range(count):
                q = [x + r.normal(0, spread[0]), y + r.normal(0, spread[1])]
                q[1] = max(q[1], self.at(q[0]) - 1)
                self.layer.dab(q[0], q[1], r.uniform(*size), color, opacity * r.uniform(0.55, 1.0),
                               r.uniform(-0.35, 0.35), seed=f"{self.name}d{c}{n}", stretch=r.uniform(1.2, 2.1))

    def trees(self, spots, color, height, opacity):
        """Arbolillos lejanos: un trazo de tronco y toques horizontales."""
        r = self.r
        for n, (x, dy) in enumerate(spots):
            y = self.at(x) + dy
            h = r.uniform(*height)
            lean = r.uniform(-0.12, 0.12) * h
            self.layer.brush([[x, y + 3], [x + lean * 0.4, y - h * 0.5], [x + lean, y - h]], [h * 0.11, h * 0.08, 0.5],
                             color, opacity * 0.9, seed=f"{self.name}a{n}")
            for m in range(7):
                t = m / 7
                half = h * (0.34 - 0.24 * t) * r.uniform(0.7, 1.2)
                cx = x + lean * (0.25 + 0.75 * t) + r.uniform(-1.5, 1.5)
                cy = y - h * (0.28 + 0.72 * t)
                self.layer.brush([[cx - half, cy + 2], [cx, cy - 0.5], [cx + half, cy + 1.5]],
                                 [0.6, h * 0.15, 0.5], color, opacity * r.uniform(0.6, 0.95), 0.05, 0.35,
                                 seed=f"{self.name}a{n}{m}", ragged=1.8)

    def lay(self, page, foot, opacity=1.0):
        """Recorta lo de detrás con la silueta y pega el pigmento."""
        k = self.k
        melt = 1 - smooth(foot[0], foot[1], YY + (fbm(XX / 130 + k, YY / 70, 3) - 0.5) * 50)
        page.a *= 1 - self.mask * melt
        # Los trazos pueden asomar un par de píxeles por encima de la cresta, no más.
        self.layer.a *= smooth(-6.0, -1.5, self.depth) * (1 - smooth(foot[0], foot[1] + 14, YY))
        page.put(self.layer, 0, 0, opacity)


def mist(page, cx, cy, rx, ry, amount, seed):
    """Bruma en jirones horizontales: aclara lo que ya está pintado."""
    dx = (XX - cx) / rx
    dy = (YY - cy + (fbm(XX / 150 + seed, YY / 90, 3) - 0.5) * ry * 1.3) / ry
    veil = smooth(1.0, 0.1, np.hypot(dx, dy) + (fbm(XX / 62 + seed, YY / 17, 4) - 0.5) * 0.75)
    page.a *= 1 - amount * veil


# ---------------------------------------------------------------- plano lejano

FAR_WARM = (150, 130, 108)
FAR_BLUE = (96, 119, 134)
FAR_INK = (92, 94, 98)


def far_plane(page):
    # La más remota: apenas una aguada sin contorno que cruza el horizonte.
    # Ala izquierda: la aguada remota sigue más allá del borde.
    f = Form("lejos-ala", [(-400, 505), (-318, 452), (-262, 438), (-196, 470), (-122, 424), (-70, 436), (4, 492),
                           (90, 560)], rough=5.0)
    f.body([(128, 128, 128), FAR_WARM], crest=0.34, floor=0.04, reach=54, foot=(505, 588), grain=0.42)
    f.lay(page, (530, 600))
    mist(page, -240, 546, 300, 46, 0.6, 3)
    f = Form("lejos-a", [(-170, 596), (-112, 546), (-60, 520), (40, 462), (96, 452), (150, 478), (238, 497), (318, 470), (372, 434),
                         (424, 428), (470, 452), (545, 405), (600, 372), (648, 381), (700, 424), (790, 405),
                         (880, 440), (990, 520)], rough=5.0)
    f.body([FAR_WARM, (128, 128, 128)], crest=0.30, floor=0.04, reach=52, foot=(505, 585), grain=0.42)
    f.lay(page, (530, 600))
    mist(page, 250, 540, 420, 52, 0.75, 1)
    # Cordillera gris azulada que arranca baja a la izquierda y sube hacia el macizo.
    f = Form("lejos-b", [(250, 600), (330, 546), (396, 531), (452, 490), (492, 448), (530, 435), (566, 452),
                         (606, 430), (650, 368), (690, 340), (726, 348), (756, 386), (800, 400), (850, 372),
                         (905, 392), (990, 480), (1060, 600)], rough=6.0)
    f.body([FAR_BLUE, (126, 124, 118)], crest=0.50, floor=0.07, reach=58, foot=(500, 592), grain=0.46, light=0.25)
    f.shade([(530, 438), (548, 478), (540, 520), (566, 566)], 52, FAR_BLUE, 0.26)
    f.shade([(694, 344), (718, 396), (712, 452), (742, 520)], 66, FAR_BLUE, 0.30)
    f.crest(FAR_INK, 3.2, 0.50, [(452, 540), (622, 704), (718, 760), (826, 878)], dry=(0.25, 0.7))
    f.ridge_fold([(690, 345), (672, 380), (676, 412), (655, 448)], FAR_INK, 2.4, 0.34)
    f.ridge_fold([(530, 437), (520, 462), (500, 484), (498, 508)], FAR_INK, 2.0, 0.30)
    f.hemp([(694, 356), (716, 400), (712, 452)], FAR_INK, 16, 13, (12, 28), 0.24, 1.7)
    f.dots([(522, 9), (702, 8), (742, 14)], (82, 96, 96), 6, (2.0, 3.4), 0.30, (10, 4))
    f.lay(page, (528, 600))
    # Hombro lejano que asoma por el borde derecho.
    f = Form("lejos-c", [(1075, 470), (1120, 352), (1152, 302), (1186, 292), (1214, 316), (1246, 300),
                         (1290, 332), (1348, 372), (1392, 346), (1446, 358), (1512, 430), (1580, 452),
                         (1660, 540)], rough=6.0)
    f.body([FAR_BLUE, FAR_WARM], crest=0.40, floor=0.06, reach=70, foot=(470, 590), grain=0.42)
    f.crest(FAR_INK, 2.8, 0.40, [(1130, 1200), (1236, 1290), (1368, 1440)], dry=(0.3, 0.7))
    f.lay(page, (520, 600))


# ------------------------------------------------------------- plano intermedio

SAGE = (108, 132, 102)
GREEN_GREY = (80, 108, 98)
STONE = (146, 122, 88)
MID_INK = (46, 58, 50)


def mid_plane(page):
    # Cumbre trasera del macizo: redonda, hombro a la derecha.
    f = Form("medio-cumbre", [(800, 560), (838, 438), (863, 366), (890, 318), (908, 258), (930, 222),
                              (958, 202), (990, 197), (1008, 211), (1022, 238), (1050, 244), (1070, 272),
                              (1086, 330), (1118, 388), (1158, 470), (1208, 580)], rough=6.5)
    f.body([GREEN_GREY, (128, 136, 118)], crest=0.62, floor=0.10, reach=92, foot=(470, 584), grain=0.44, light=0.3)
    f.shade([(988, 200), (1002, 262), (984, 318), (1010, 392), (1006, 470)], 96, GREEN_GREY, 0.46)
    f.shade([(926, 232), (908, 300), (920, 352), (886, 436)], 46, GREEN_GREY, 0.36)
    f.shade([(1052, 248), (1042, 300), (1066, 360)], 44, MID_INK, 0.22)
    f.crest(MID_INK, 5.0, 0.74, [(866, 912), (918, 956), (962, 984), (992, 1018), (1030, 1056), (1050, 1086), (1096, 1122)],
            dry=(0.2, 0.7))
    f.ridge_fold([(989, 200), (980, 238), (994, 268), (976, 312), (988, 352), (978, 392)], MID_INK, 4.2, 0.62)
    f.ridge_fold([(930, 224), (930, 262), (910, 292), (916, 330), (896, 366)], MID_INK, 3.0, 0.50)
    f.ridge_fold([(1054, 247), (1040, 278), (1048, 308), (1034, 342)], MID_INK, 2.6, 0.46)
    f.hemp([(992, 224), (996, 290), (988, 350), (1008, 420)], MID_INK, 46, 20, (12, 34), 0.42)
    f.hemp([(924, 250), (908, 310), (902, 380)], MID_INK, 24, 12, (10, 26), 0.36, 1.8)
    f.hemp([(878, 345), (858, 410), (844, 470)], MID_INK, 16, 10, (10, 24), 0.30, 1.6, -1.0)
    f.dots([(936, 7), (980, 4), (1046, 8), (894, 16)], MID_INK, 9, (2.2, 4.2), 0.52)
    f.dots([(1020, 74), (920, 104), (1080, 90)], MID_INK, 7, (2.0, 3.6), 0.40, (9, 12))
    f.scumble([(996, 232), (1000, 300), (988, 360), (1010, 440)], MID_INK, 34, 22, (18, 46), 11.0, 0.34, 0.35)
    f.scumble([(924, 270), (910, 330), (916, 390), (888, 450)], GREEN_GREY, 18, 10, (14, 34), 8.0, 0.40, 0.3)
    f.scumble([(1052, 262), (1046, 316), (1068, 380)], MID_INK, 12, 12, (14, 30), 8.0, 0.30, 0.4)
    f.lay(page, (510, 596))
    mist(page, 905, 440, 215, 40, 0.72, 5)
    # Espolón que baja desde la derecha del pabellón y lo enmarca por detrás.
    f = Form("medio-espolon", [(580, 612), (634, 548), (668, 522), (700, 482), (738, 466), (762, 478),
                               (792, 450), (822, 408), (848, 396), (872, 413), (902, 460), (944, 478),
                               (990, 440), (1022, 396), (1052, 386), (1076, 406), (1100, 442), (1126, 456), (1150, 450),
                               (1196, 428), (1238, 414), (1290, 440), (1346, 478), (1398, 452), (1452, 470), (1520, 534),
                               (1600, 600)], rough=7.0)
    f.body([SAGE, STONE], crest=0.66, floor=0.12, reach=56, foot=(500, 596), grain=0.5, light=0.22)
    f.shade([(848, 398), (866, 440), (856, 482), (884, 532), (880, 580)], 70, GREEN_GREY, 0.42)
    f.shade([(740, 468), (752, 502), (736, 540), (754, 578)], 48, GREEN_GREY, 0.34)
    f.shade([(1052, 388), (1068, 430), (1058, 470), (1090, 540)], 74, GREEN_GREY, 0.46)
    f.shade([(1238, 416), (1250, 466), (1232, 520)], 60, MID_INK, 0.24)
    f.crest(MID_INK, 5.2, 0.70, [(668, 742), (770, 852), (846, 904), (990, 1058), (1070, 1104), (1176, 1246),
                                 (1244, 1292), (1380, 1446)])
    f.ridge_fold([(848, 397), (836, 430), (848, 456), (824, 494), (828, 528)], MID_INK, 3.8, 0.56)
    f.ridge_fold([(738, 468), (724, 494), (728, 520), (704, 548)], MID_INK, 3.0, 0.48)
    f.ridge_fold([(1050, 388), (1040, 424), (1056, 450), (1036, 494), (1044, 530)], MID_INK, 4.2, 0.58)
    f.hemp([(850, 414), (866, 462), (858, 520)], MID_INK, 30, 14, (10, 28), 0.40)
    f.hemp([(742, 482), (750, 520), (742, 556)], MID_INK, 18, 12, (9, 20), 0.34, 1.7)
    f.hemp([(1056, 400), (1070, 450), (1062, 520)], MID_INK, 34, 18, (11, 30), 0.42)
    f.dots([(818, 8), (868, 12), (722, 7), (676, 9), (1022, 8), (1074, 14), (1214, 8)], MID_INK, 9,
           (2.2, 4.4), 0.55, (11, 6))
    f.trees([(690, 6), (702, 9), (712, 5), (996, 10), (1008, 6), (1196, 7), (1212, 9)], MID_INK, (13, 23), 0.62)
    f.scumble([(852, 420), (872, 462), (862, 512)], MID_INK, 18, 16, (14, 34), 9.0, 0.34, 0.4)
    f.scumble([(1056, 410), (1072, 452), (1064, 512)], MID_INK, 24, 24, (14, 36), 10.0, 0.36, 0.4)
    f.scumble([(744, 482), (752, 515), (742, 548)], GREEN_GREY, 10, 12, (10, 24), 7.0, 0.38, 0.3)
    f.lay(page, (528, 604))


# --------------------------------------------------------------- plano cercano

OLIVE = (74, 72, 44)
UMBER = (100, 66, 40)
NEAR_INK = (38, 34, 28)


def near_plane(page):
    mist(page, 1040, 538, 300, 30, 0.62, 8)
    # Cantiles bajos y cálidos a la orilla, detrás del peñasco del pino.
    f = Form("cerca-cantil", [(952, 622), (972, 584), (990, 558), (1008, 540), (1030, 546), (1046, 530),
                              (1070, 527), (1082, 538), (1106, 544), (1124, 530), (1146, 500), (1170, 478),
                              (1196, 472), (1214, 488), (1228, 470), (1258, 456), (1300, 466), (1350, 500), (1384, 492),
                              (1420, 522), (1474, 514), (1530, 556), (1620, 630)],
             rough=7.5)
    f.body([OLIVE, UMBER], crest=0.88, floor=0.40, reach=54, foot=(584, 632), grain=0.5, light=0.18)
    f.shade([(1066, 530), (1078, 552), (1066, 574), (1086, 610)], 48, NEAR_INK, 0.42)
    f.shade([(1190, 474), (1208, 520), (1196, 566), (1220, 612)], 66, NEAR_INK, 0.46)
    f.shade([(1006, 540), (1014, 568), (1000, 604)], 30, NEAR_INK, 0.34)
    f.crest(NEAR_INK, 6.0, 0.74, [(976, 1012), (1022, 1052), (1064, 1084), (1122, 1150), (1160, 1198), (1226, 1290), (1310, 1352), (1396, 1450), (1486, 1528)],
            dry=(0.15, 0.62))
    f.ridge_fold([(1058, 529), (1050, 548), (1060, 564), (1042, 590)], NEAR_INK, 4.6, 0.66)
    f.ridge_fold([(1180, 476), (1168, 502), (1178, 528), (1156, 566), (1160, 592)], NEAR_INK, 5.0, 0.68)
    f.ridge_fold([(1236, 468), (1244, 498), (1232, 530)], NEAR_INK, 3.6, 0.55)
    f.hemp([(1068, 538), (1078, 562), (1070, 596)], NEAR_INK, 20, 11, (8, 20), 0.55, 2.4)
    f.hemp([(1196, 486), (1206, 530), (1198, 584)], NEAR_INK, 30, 17, (9, 24), 0.55, 2.6)
    f.dots([(1010, 6), (1076, 5), (1148, 12), (1190, 5), (1248, 7)], NEAR_INK, 10, (2.6, 5.0), 0.7, (10, 5))
    f.trees([(1018, 7), (1031, 11), (1156, 10), (1243, 8), (1258, 6)], NEAR_INK, (20, 32), 0.78)
    f.scumble([(1066, 534), (1080, 560), (1072, 596)], NEAR_INK, 20, 14, (12, 30), 10.0, 0.55, 0.4)
    f.scumble([(1188, 480), (1210, 530), (1200, 590)], NEAR_INK, 32, 24, (12, 34), 12.0, 0.55, 0.4)
    f.scumble([(992, 556), (1006, 576), (1000, 602)], NEAR_INK, 9, 8, (10, 20), 7.0, 0.45, 0.3)
    f.lay(page, (590, 634))


# ------------------------------------------------------- peñasco y pino, delante

ROCK_WARM = (150, 114, 74)
ROCK_GREY = (104, 100, 82)


def crag(page):
    """Peñasco del pino: tres bloques encajados, de atrás adelante."""
    foot = (742, 806)
    f = Form("penasco-fondo", [(1126, 830), (1150, 760), (1166, 668), (1188, 626), (1222, 612), (1246, 574), (1264, 560),
                               (1290, 566), (1340, 600), (1388, 590), (1436, 628), (1500, 622), (1560, 672),
                               (1660, 760)], rough=6.0)
    f.body([ROCK_GREY, ROCK_WARM], crest=0.94, floor=0.62, reach=60, foot=foot, grain=0.42)
    f.shade([(1262, 562), (1272, 616), (1258, 672), (1280, 760)], 56, NEAR_INK, 0.4)
    f.crest(NEAR_INK, 7.0, 0.8, [(1168, 1224), (1230, 1292), (1306, 1372), (1396, 1452), (1480, 1548)])
    f.hemp([(1262, 580), (1268, 640), (1258, 710)], NEAR_INK, 24, 14, (10, 28), 0.5, 2.8)
    f.dots([(1262, 5), (1226, 6)], NEAR_INK, 12, (2.8, 5.4), 0.72)
    f.scumble([(1262, 574), (1270, 640), (1258, 720)], NEAR_INK, 24, 14, (16, 40), 13.0, 0.55, 0.45)
    f.lay(page, foot)

    f = Form("penasco-mayor", [(1030, 770), (1044, 712), (1056, 678), (1082, 668), (1098, 638), (1126, 622),
                               (1160, 618), (1196, 628), (1214, 652), (1244, 660), (1262, 694), (1300, 710),
                               (1348, 698), (1394, 734), (1450, 744), (1520, 800), (1580, 850)], rough=5.0)
    f.body([ROCK_WARM, (176, 146, 102)], crest=0.93, floor=0.66, reach=46, foot=foot, grain=0.46, light=0.14)
    f.shade([(1162, 620), (1148, 662), (1170, 694), (1152, 740), (1164, 790)], 74, UMBER, 0.55)
    f.shade([(1098, 642), (1108, 676), (1092, 710), (1104, 760)], 38, NEAR_INK, 0.34)
    f.shade([(1214, 654), (1226, 700), (1210, 756)], 52, NEAR_INK, 0.46)
    f.crest(NEAR_INK, 7.8, 0.80, [(1040, 1078), (1088, 1134), (1146, 1196), (1206, 1240), (1252, 1300), (1316, 1380), (1398, 1446)],
            dry=(0.08, 0.58))
    f.ridge_fold([(1160, 621), (1146, 646), (1154, 664), (1134, 690), (1142, 716), (1122, 752)], NEAR_INK, 6.0, 0.72)
    f.ridge_fold([(1098, 641), (1102, 664), (1084, 690), (1086, 722)], NEAR_INK, 4.6, 0.64)
    f.ridge_fold([(1214, 655), (1204, 684), (1218, 706), (1208, 744)], NEAR_INK, 5.0, 0.66)
    f.ridge_fold([(1056, 682), (1066, 706), (1058, 736)], NEAR_INK, 3.6, 0.55)
    # Pincel seco de costado en las caras en sombra.
    f.hemp([(1166, 640), (1172, 690), (1160, 750)], NEAR_INK, 26, 13, (8, 22), 0.46, 3.4)
    f.hemp([(1220, 668), (1228, 710), (1220, 750)], NEAR_INK, 20, 14, (8, 20), 0.46, 3.2)
    f.hemp([(1106, 660), (1110, 700), (1100, 740)], NEAR_INK, 14, 9, (7, 18), 0.38, 2.6)
    f.dots([(1050, 9), (1094, 4), (1204, 8), (1252, 6)], NEAR_INK, 11, (2.8, 5.6), 0.74, (9, 5))
    f.dots([(1146, 74), (1074, 66)], mix(MALAQUITA, NEAR_INK, 0.55), 8, (2.4, 4.4), 0.55, (8, 9))
    f.scumble([(1164, 632), (1156, 668), (1170, 700), (1156, 752)], NEAR_INK, 30, 16, (14, 36), 13.0, 0.52, 0.5)
    f.scumble([(1218, 662), (1230, 704), (1214, 752)], NEAR_INK, 22, 16, (14, 34), 12.0, 0.55, 0.45)
    f.scumble([(1100, 648), (1110, 684), (1098, 730)], UMBER, 16, 9, (12, 30), 10.0, 0.60, 0.5)
    f.scumble([(1060, 690), (1052, 714), (1046, 742)], NEAR_INK, 8, 6, (10, 22), 8.0, 0.38, -0.4)
    f.lay(page, foot)

    f = Form("penasco-pie", [(992, 790), (1008, 744), (1026, 726), (1050, 730), (1072, 712), (1094, 718),
                                (1110, 736), (1116, 756), (1134, 764), (1150, 786), (1176, 830)], rough=4.0)
    f.body([ROCK_GREY, UMBER], crest=0.92, floor=0.55, reach=32, foot=(748, 800), grain=0.42)
    f.shade([(1072, 714), (1084, 740), (1074, 780)], 30, NEAR_INK, 0.45)
    f.crest(NEAR_INK, 6.0, 0.8, [(1006, 1056), (1050, 1114)])
    f.ridge_fold([(1072, 714), (1064, 736), (1070, 752), (1056, 774)], NEAR_INK, 3.8, 0.62)
    f.dots([(1030, 5), (1090, 5)], NEAR_INK, 8, (2.4, 4.4), 0.68, (8, 4))
    f.lay(page, (748, 800))
    paisaje.grass(page, 1044, 733, 56, "portada-hierba-a", MALAQUITA, 12)
    paisaje.grass(page, 1236, 668, 60, "portada-hierba-b", MALAQUITA, 10)
    paisaje.grass(page, 1010, 770, 40, "portada-hierba-c", MALAQUITA, 8)


BARK = (128, 92, 60)
PINE_INK = (30, 29, 24)
PINE_GREEN = (50, 82, 62)


def _limb(s, points, widths, name, solid):
    """Rama con quiebros: aguada de corteza y dos contornos desiguales. Anota su
    silueta en `solid` para recortar lo que haya detrás."""
    r = rng(name)
    path, knots = spline(points, 3.0)
    w = np.interp(knots, np.linspace(0, len(points) - 1, len(widths)), widths)
    t = np.gradient(path, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-6)
    normal = np.stack([-t[:, 1], t[:, 0]], 1)
    # Nudos: el grosor no baja de forma regular.
    knot = 1 + (fbm(np.arange(len(path)) / 5.0 + _seed(name), np.zeros(len(path)), 3) - 0.5) * 0.6
    half = w * knot / 2
    left, right = path + normal * half[:, None], path - normal * half[:, None]
    solid.append(np.vstack([left, right[::-1]]))
    s.wash(solid[-1], BARK, 0.80, 0.74, edge=0.35, grain=0.6, soft=0.6, seed=name)
    for side, (edge, weight, tone) in enumerate([(left, 0.14, 0.88), (right, 0.09, 0.72)]):
        step = max(len(edge) // 3, 4)
        for a in range(0, len(edge) - 2, step):
            part = edge[a: a + step + 3: 3]
            if len(part) < 3:
                continue
            base = half[min(a, len(half) - 1)] * 2 * weight + 0.9
            s.brush(part, [base * r.uniform(0.35, 0.8), base * r.uniform(0.9, 1.5), base * 0.3], PINE_INK,
                    tone * r.uniform(0.75, 1.0), 0.05, 0.55, seed=f"{name}{side}{a}", ragged=1.7)
    # Sombra a pincel por el lado derecho y escamas de corteza.
    s.brush((path + normal * half[:, None] * 0.42)[::4], list(half[::max(len(half) // 4, 1)] * 0.5 + 0.5),
            PINE_INK, 0.26, 0.35, 0.75, seed=name + "sombra", ragged=2.0)
    for n in range(int(np.sum(half > 4.0) / 3.2)):
        i = int(r.integers(0, len(path)))
        if half[i] <= 4.0:
            continue
        c = path[i] + normal[i] * half[i] * r.uniform(-0.55, 0.55)
        a, n_ = t[i], normal[i]
        s_ = half[i] * r.uniform(0.22, 0.48)
        s.brush([c - n_ * s_, c + a * s_ * r.uniform(0.5, 0.9), c + n_ * s_ * r.uniform(0.6, 1.0)],
                [0.4, r.uniform(1.2, 2.8), 0.4], PINE_INK, r.uniform(0.35, 0.8), 0.1, 0.4, seed=f"{name}e{n}")


def _fan(s, x, y, radius, color, opacity, name):
    """Abanico de agujas: salen de un punto y se abren hacia arriba."""
    r = rng(name)
    tilt = r.uniform(-0.22, 0.22)
    count = int(r.integers(10, 15))
    for k, a in enumerate(np.linspace(np.pi * 0.98, np.pi * 2.02, count)):
        a += tilt + r.uniform(-0.09, 0.09)
        length = radius * r.uniform(0.7, 1.12)
        tip = np.array([x + np.cos(a) * length, y + np.sin(a) * length * 0.64])
        start = np.array([x, y]) + r.uniform(-1.2, 1.2, 2)
        s.brush([start, (start + tip) / 2 + [0, -radius * 0.07], tip], [1.9, 1.25, 0.25], color,
                opacity * r.uniform(0.75, 1.0), 0.0, 0.15, seed=f"{name}{k}", ragged=0.6)


def _pad(s, cx, cy, rx, ry, name, strength=1.0):
    """Piso de copa: aguada irregular, abanicos pálidos detrás y oscuros delante."""
    r = rng(name)
    for n in range(7):
        x = cx + r.uniform(-0.7, 0.7) * rx
        y = cy + r.uniform(-0.45, 0.25) * ry
        blob = [[x + np.cos(a) * rx * r.uniform(0.22, 0.46), y + np.sin(a) * ry * r.uniform(0.3, 0.7)]
                for a in np.linspace(0, 2 * np.pi, 11)]
        s.wash(blob, PINE_GREEN, 0.26 * strength, 0.16 * strength, edge=0.2, grain=0.7, soft=3.5, seed=f"{name}w{n}")
    n_fans = max(int(rx / 7.5), 4)
    for layer, (count, tone, alpha, lift) in enumerate([(n_fans, mix(PINE_GREEN, PINE_INK, 0.15), 0.60, -0.28),
                                                        (n_fans, mix(PINE_GREEN, PINE_INK, 0.78), 0.90, 0.08)]):
        slots = np.linspace(-0.82, 0.82, count) + r.uniform(-0.12, 0.12, count)
        for n, u in enumerate(slots):
            x = cx + u * rx
            y = cy + (lift + r.uniform(-0.22, 0.22) + 0.34 * u * u) * ry
            _fan(s, x, y, ry * r.uniform(0.62, 0.9) * (1 - 0.22 * abs(u)), tone, alpha * strength,
                 f"{name}{layer}-{n}")


def _cut(page, polygons, amount=1.0):
    """Borra lo que está detrás de la madera: la aguada no deja ver las montañas."""
    mask = Image.new("L", (W * SS, H * SS), 0)
    draw = ImageDraw.Draw(mask)
    for polygon in polygons:
        draw.polygon([tuple((p + [WING, 0]) * SS) for p in polygon], fill=255)
    page.a *= 1 - amount * ndimage.gaussian_filter(np.asarray(mask, float) / 255.0, SS)


def pine(page):
    s = Plane()
    # Ramas del fondo, más pálidas.
    back = Plane()
    far_wood, wood = [], []
    _limb(back, [(1188, 372), (1212, 340), (1206, 322), (1236, 300), (1262, 296)], [11, 8, 6, 4, 2], "pino-fondo-a", far_wood)
    _pad(back, 1254, 288, 56, 24, "pino-copa-fa", 0.85)
    _limb(back, [(1190, 470), (1226, 452), (1236, 430), (1270, 424)], [10, 7, 5, 2], "pino-fondo-b", far_wood)
    _pad(back, 1258, 416, 46, 20, "pino-copa-fb", 0.8)
    _cut(page, far_wood, 0.8)
    page.put(back, 0, 0, 0.82)
    # Raíces que se agarran a las grietas del peñasco.
    for n, (pts, w) in enumerate([
            ([(1180, 604), (1160, 622), (1132, 626), (1112, 642), (1106, 660)], [17, 12, 8, 4, 1.0]),
            ([(1196, 606), (1214, 626), (1212, 644), (1232, 664), (1234, 686)], [15, 10, 7, 3, 0.8]),
            ([(1186, 606), (1176, 628), (1182, 646), (1168, 668)], [13, 8, 4, 0.8])]):
        _limb(s, pts, w, f"pino-raiz{n}", wood)
    # El tronco sube torcido y se inclina sobre el agua.
    _limb(s, [(1188, 626), (1186, 598), (1197, 560), (1203, 522), (1193, 488), (1172, 458), (1150, 436),
              (1138, 404), (1143, 372), (1132, 340), (1110, 312), (1102, 282), (1108, 252), (1097, 230)],
          [46, 31, 27, 24, 22, 20, 18, 15, 13.5, 11, 9, 7, 5, 2.5], "pino-tronco", wood)
    # Huecos del tronco.
    for n, (x, y, size) in enumerate([(1196, 540, 8.0), (1146, 424, 6.0)]):
        ring = [[x + np.cos(a) * size * 0.55, y + np.sin(a) * size] for a in np.linspace(0.4, 5.9, 8)]
        s.brush(ring, [0.8, 3.2, 2.6, 0.6], PINE_INK, 0.85, 0.05, 0.3, seed=f"pino-hueco{n}")
    branches = [
        ("baja", [(1141, 392), (1108, 376), (1084, 384), (1052, 366), (1022, 368), (990, 356)], [12, 9, 7.5, 6, 4, 1.5]),
        ("media", [(1130, 336), (1098, 330), (1074, 308), (1046, 312), (1018, 298)], [9, 7, 5.5, 3.6, 1.4]),
        ("derecha", [(1150, 436), (1180, 408), (1188, 382), (1188, 372)], [14, 11, 10, 9]),
        ("alta", [(1106, 262), (1130, 244), (1158, 250), (1182, 232), (1204, 236)], [6.5, 5, 4, 2.6, 1]),
        ("tocon", [(1198, 548), (1218, 536), (1224, 522)], [9, 5, 1.5]),
    ]
    for name, pts, w in branches:
        _limb(s, pts, w, "pino-rama-" + name, wood)
    twigs = [[(1052, 366), (1040, 346), (1018, 340)], [(1084, 384), (1074, 404), (1050, 406)],
             [(1074, 308), (1066, 288), (1048, 282)], [(1158, 250), (1160, 228), (1146, 212)],
             [(1108, 252), (1086, 240), (1066, 244)], [(1188, 394), (1208, 388), (1222, 372)]]
    for n, pts in enumerate(twigs):
        s.brush(pts, [4.2, 2.4, 0.6], PINE_INK, 0.82, 0.05, 0.4, seed=f"pino-ramilla{n}", ragged=1.6)
    pads = [("a", 996, 349, 58, 23, 1.0), ("b", 1056, 336, 44, 19, 0.9), ("c", 1030, 289, 52, 21, 0.95),
            ("d", 1098, 216, 62, 27, 1.0), ("e", 1190, 224, 52, 22, 0.94), ("f", 1144, 202, 40, 18, 0.8),
            ("g", 1054, 400, 34, 14, 0.78), ("h", 1222, 366, 44, 19, 0.9)]
    for name, x, y, rx, ry, strength in pads:
        _pad(s, x, y, rx, ry, "pino-copa-" + name, strength)
    _cut(page, wood)
    page.put(s, 0, 0)


# --------------------------------------------------------------------- portada

def cover():
    """Título en el cielo, menú sobre la bruma y el paisaje hacia la derecha."""
    page = Plane()

    def place(element, x, y, scale=1.0, opacity=1.0, flip=False, knock=0.0):
        sheet, anchor, _ = element
        image = sheet.image()
        if flip:
            image = image.transpose(Image.FLIP_LEFT_RIGHT)
            anchor = (sheet.w - anchor[0], anchor[1])
        image = image.resize((max(int(sheet.w * scale * 2), 1), max(int(sheet.h * scale * 2), 1)), Image.LANCZOS)
        data = np.asarray(image, float)
        layer = Sheet(image.width // 2, image.height // 2)
        layer.rgb = data[: layer.h * 2, : layer.w * 2, :3]
        layer.a = data[: layer.h * 2, : layer.w * 2, 3] / 255.0
        left, top = x - anchor[0] * scale, y - anchor[1] * scale
        if knock:
            # Despeja lo que quedaría transparentándose a través de la figura.
            cut = Plane()
            cut.put(layer, left, top)
            solid = np.clip(ndimage.gaussian_filter(cut.a, 2.0 * SS) * 1.25, 0, 1)
            page.a *= 1 - knock * solid
        page.put(layer, left, top, opacity)

    far_plane(page)
    mid_plane(page)
    near_plane(page)
    # La bruma sube desde el agua: las montañas se apoyan en ella, no en una línea.
    mist(page, 320, 600, 520, 58, 0.85, 11)
    mist(page, 735, 586, 230, 34, 0.80, 13)
    # Claro alrededor del pabellón para que siga siendo el foco.
    mist(page, 862, 548, 175, 105, 0.50, 15)
    page.fade_bottom(580, 634)
    place(paisaje.birds("portada-aves", 300, 100), 930, 78, 0.72, 0.75)
    # Agua en primer término, desde la bruma.
    place(paisaje.water("portada-agua", 1400, 220), -60, 612, 1.0, 1.0)
    # El agua continúa por las alas.
    place(paisaje.water("portada-agua-izquierda", 620, 220), -430, 612)
    place(paisaje.water("portada-agua-derecha", 520, 220), 1200, 612)
    place(paisaje.pavilion("portada-pabellon"), 862, 614, 0.64, knock=0.92)
    place(paisaje.boat("portada-barca"), 625, 712, 0.62)
    # Primer plano: peñasco y pino que enmarcan.
    crag(page)
    pine(page)
    place(paisaje.bamboo("portada-bambu", 330), 55, 816, 0.82, 0.8)
    corner = Plane()
    paisaje.rock(corner, 40, 800, 250, 90, "portada-esquina", MALAQUITA)
    page.put(corner, 0, 0)
    # Ala izquierda: otra orilla con bambú, para que el borde no quede vacío.
    place(paisaje.bamboo("portada-bambu-ala", 300), -232, 812, 0.86, 0.74, flip=True)
    shore = Plane()
    paisaje.rock(shore, -218, 804, 300, 104, "portada-orilla", MALAQUITA)
    page.put(shore, 0, 0)
    return page
