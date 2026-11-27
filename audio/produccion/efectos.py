"""Efectos de material (tinta, pincel, papel, seda, madera) y ambientes.

Capas: roce de fibras (granos), humedad (burbujas), cuerpo (golpes graves) y aire.
"""
import numpy as np

import instrumentos as ins
from estudio import (SR, Canvas, bandpass, fade, highpass, lowpass, peak, periodic_lfo, periodic_noise,
                     resonator, reverb, rng, room, secs, smooth_noise)


def _env(t, attack, decay):
    return np.minimum(t / attack, 1.0) * np.exp(-t / decay)


def _noise(t, r, lo, hi):
    out = bandpass(r.standard_normal(len(t)), lo, hi)
    return out / (np.std(out) + 1e-9)


def _grains(n, r, rate, lo, hi, length=0.004, loop=False):
    """Fibras: muchos chasquidos diminutos e irregulares."""
    out = np.zeros(n)
    size = int(length * SR)
    window = np.exp(-np.arange(size) / (size / 4))
    for at in r.integers(0, n if loop else max(n - size, 1), max(int(rate * n / SR), 1)):
        index = (at + np.arange(size)) % n
        np.add.at(out, index, r.standard_normal(size) * window * r.random() ** 2)
    if loop:
        out = bandpass(np.tile(out, 3), lo, hi)[n: 2 * n]
    else:
        out = bandpass(out, lo, hi)
    return out / (np.std(out) + 1e-9)


def _bubble(f, dur=0.06, rise=0.35):
    """Gota o burbuja: un tono que sube mientras se apaga."""
    t = secs(dur)
    phase = 2 * np.pi * np.cumsum(f * (1 + rise * t / dur)) / SR
    return np.sin(phase) * _env(t, 0.002, dur / 4)


def _sprinkle(n, r, count, lo, hi, spread, start=0.0, dur=(0.02, 0.07)):
    out = np.zeros(n)
    for _ in range(count):
        b = _bubble(np.exp(r.uniform(np.log(lo), np.log(hi))), r.uniform(*dur))
        at = int((start + r.exponential(spread)) * SR)
        if at < n:
            m = min(len(b), n - at)
            out[at: at + m] += b[:m] * r.uniform(0.3, 1.0)
    return out


def contact(material, i):
    r = rng(f"contacto-{material}-{i}")
    t = secs(0.28)
    n = len(t)
    if material == "grueso":
        body = np.sin(2 * np.pi * np.cumsum(105 + 75 * np.exp(-t / 0.02)) / SR) * _env(t, .001, .05)
        out = body * 0.9 + _noise(t, r, 180, 1500) * _env(t, .001, .028) * 0.22 + _sprinkle(n, r, 9, 280, 800, .03) * 0.35
    elif material == "fino":
        body = np.sin(2 * np.pi * np.cumsum(230 + 140 * np.exp(-t / 0.012)) / SR) * _env(t, .001, .025)
        out = body * 0.55 + _noise(t, r, 900, 4200) * _env(t, .001, .016) * 0.22 + _sprinkle(n, r, 4, 900, 2200, .018) * 0.3
    else:  # seco
        out = (_grains(n, r, 1400, 1800, 9000) * _env(t, .002, .05) * 0.3
               + _noise(t, r, 2500, 7000) * _env(t, .001, .012) * 0.25
               + np.sin(2 * np.pi * 190 * t) * _env(t, .001, .018) * 0.2)
    return peak(fade(out, 0.001, 0.05), -7)


def ride(material):
    """Bucle de deslizamiento."""
    r = rng(f"roce-{material}")
    n = int(2.4 * SR)
    wob = periodic_lfo(n, [7, 13, 29], r)
    if material == "grueso":
        out = periodic_noise(n, 140, 800, r) * (0.65 + 0.35 * wob) * 0.8
        c = Canvas(2.4)
        for _ in range(75):
            c.add(_bubble(r.uniform(230, 700), r.uniform(.025, .07)), r.uniform(0, 2.4), r.uniform(.2, .9))
        out += c.data.mean(axis=1) * 0.9
    elif material == "fino":
        out = periodic_noise(n, 700, 3200, r) * (0.7 + 0.3 * wob) * 0.65 + _grains(n, r, 160, 1200, 5000, loop=True) * 0.25
    else:
        out = (_grains(n, r, 520, 2200, 9000, loop=True) * (0.45 + 0.55 * periodic_lfo(n, [31, 53], r))
               + periodic_noise(n, 3000, 8000, r) * 0.25)
    return peak(out, -9)


def tension():
    """Seda que se estira: enganches y saltos sobre las fibras."""
    r = rng("tension")
    n = int(2.0 * SR)
    pulses = np.zeros(n)
    at = 0.0
    while at < n:
        pulses[int(at)] = r.uniform(0.4, 1.0)
        at += SR / 34.0 * r.uniform(0.7, 1.35)
    tiled = np.tile(pulses, 3)
    out = sum(resonator(tiled, f, q) * g for f, q, g in [(310, 18, 1.0), (640, 22, 0.7), (1480, 16, 0.35)])
    out = out[n: 2 * n] + periodic_noise(n, 900, 3000, r) * 0.0025
    return peak(out, -10)


def notch(i):
    """Marca de fuerza: cuerda apagada que sube de nota (poca, media, máxima)."""
    note = ["D4", "A4", "D5"][i]
    x = ins.zheng(note, 0.35, bright=0.8) * np.exp(-secs(0.35) / 0.07)
    return peak(fade(x, .001, .05), -12 + i)


def launch(kind, i):
    """Disparo: la cuerda vuelve, la tinta chasquea y silba."""
    r = rng(f"disparo-{kind}-{i}")
    t = secs(0.55)
    strong = kind == "fuerte"
    f = ins.hz("D2" if strong else "A2") * r.uniform(0.99, 1.01)
    glide = 1 + 0.5 * np.exp(-t / 0.028)
    phase = 2 * np.pi * np.cumsum(f * glide) / SR
    string = sum(np.sin(k * phase) / k ** 1.1 * np.exp(-t * (7 + 4 * k)) for k in range(1, 9))
    snap = _noise(t, r, 900, 6500) * _env(t, .001, .012)
    sweep = np.zeros(len(t))
    air = r.standard_normal(len(t))
    for lo, hi, centre in [(300, 900, .05), (700, 2000, .09), (1500, 4200, .14)]:
        sweep += bandpass(air, lo, hi) * np.exp(-((t - centre) / 0.06) ** 2)
    out = string * (1.0 if strong else 0.65) + snap * 0.18 + sweep * (0.8 if strong else 0.45)
    out += _sprinkle(len(t), r, 8 if strong else 4, 500, 1800, .04) * 0.25
    return peak(fade(out, .001, .08), -5 if strong else -9)


def release(kind, i):
    """Salida de Corriente: el pincel se levanta. 'suelta' la decides tú; 'extremo' se acaba el trazo."""
    r = rng(f"{kind}-{i}")
    t = secs(0.34)
    air = r.standard_normal(len(t))
    if kind == "suelta":
        out = sum(bandpass(air, lo, hi) * np.exp(-((t - c) / w) ** 2) for lo, hi, c, w in
                  [(600, 1700, .035, .028), (1400, 3600, .075, .035), (3000, 7500, .12, .045)])
        out += np.sin(2 * np.pi * np.cumsum(330 + 900 * t) / SR) * _env(t, .004, .05) * 0.25
        return peak(fade(out, .002, .08), -9)
    out = bandpass(air, 500, 2200) * _env(t, .02, .07) * 0.7
    out += _sprinkle(len(t), r, 3, 500, 900, .03, 0.05, (.05, .09)) * 0.55
    return peak(fade(out, .004, .08), -13)


def anchor(i):
    """El pincel se clava: madera pequeña y papel."""
    r = rng(f"ancla-{i}")
    t = secs(0.16)
    out = ins.woodblock(r.uniform(430, 470), 0.16) * 0.7 + _grains(len(t), r, 900, 1000, 5000) * _env(t, .001, .02) * 0.18
    return peak(out, -10)


def knot(i):
    r = rng(f"remate-{i}")
    t = secs(0.5)
    out = np.sin(2 * np.pi * np.cumsum(150 - 70 * np.minimum(t / 0.09, 1)) / SR) * _env(t, .002, .09)
    out += _sprinkle(len(t), r, 6, 200, 450, .02) * 0.4
    w = ins.woodblock(260, 0.5)
    return peak(fade(out + w * 0.35, .001, .1), -8)


def cancel(i):
    t = secs(0.25)
    out = np.zeros(len(t))
    b = _bubble(520 - 60 * i, 0.14, 0.9)
    out[: len(b)] = b
    return peak(out, -13)


def splash(kind, i):
    r = rng(f"fallo-{kind}-{i}")
    t = secs(0.8)
    out = _noise(t, r, 150, 2600) * _env(t, .003, .07) * 0.28 + _sprinkle(len(t), r, 26, 250, 1500, .1) * 0.4
    out += lowpass(r.standard_normal(len(t)), 600) * np.exp(-((t - 0.25) / 0.18) ** 2) * 0.35  # el papel absorbe
    if kind == "peligro":
        out += np.sin(2 * np.pi * np.cumsum(70 + 60 * np.exp(-t / .03)) / SR) * _env(t, .001, .12) * 1.1
    return peak(fade(out, .002, .15), -9)


def stamp(i):
    """Sello: madera, presión y despegue."""
    r = rng(f"sello-{i}")
    t = secs(0.75)
    out = np.sin(2 * np.pi * np.cumsum(85 + 55 * np.exp(-t / .018)) / SR) * _env(t, .001, .07)
    out += ins.woodblock(190, 0.75) * 0.5 + _noise(t, r, 200, 1800) * _env(t, .001, .02) * 0.2
    peel = int(0.36 * SR)
    t2 = secs(0.2)
    out[peel: peel + len(t2)] += _grains(len(t2), r, 1500, 900, 6000) * np.sin(np.pi * t2 / 0.2) ** 2 * 0.07
    return peak(fade(out, .001, .1), -6)


def unroll(i):
    """El rollo de papel se despliega."""
    r = rng(f"pagina-{i}")
    t = secs(1.1)
    shape = np.sin(np.pi * np.clip(t / 1.1, 0, 1)) ** 1.5
    out = (_grains(len(t), r, 700, 700, 7500) * (0.3 + 0.7 * smooth_noise(len(t), 14, r))
           + _noise(t, r, 300, 1600) * 0.5) * shape
    return peak(fade(out, .01, .15), -12)


def arrival(i):
    """Meta o sello de descanso alcanzado: campanilla breve (el tono lo pone el juego)."""
    return peak(fade(ins.bell(ins.hz("D6"), 1.6), .001, .3), -14)


def ui(kind, i):
    r = rng(f"ui-{kind}-{i}")
    if kind == "foco":
        t = secs(0.07)
        return peak(fade(_noise(t, r, 1500, 5000) * np.sin(np.pi * t / 0.07) ** 2, .002, .01), -22)
    return peak(ins.woodblock(620 if kind == "aceptar" else 410, 0.18), -15 if kind == "aceptar" else -17)


def air():
    r = rng("vuelo")
    n = int(3.0 * SR)
    out = periodic_noise(n, 250, 900, r) * (0.7 + 0.3 * periodic_lfo(n, [5, 11], r))
    out += periodic_noise(n, 1200, 3500, r) * 0.18 * periodic_lfo(n, [8, 17], r)
    return peak(out, -12)


def sfx():
    """{nombre de archivo: (señal, bucle)}"""
    out = {}
    for m in ("grueso", "fino", "seco"):
        for i in range(3):
            out[f"contacto_{m}_{i + 1}"] = (contact(m, i), False)
        out[f"roce_{m}"] = (ride(m), True)
    out["tension"] = (tension(), True)
    out["vuelo"] = (air(), True)
    for i in range(3):
        out[f"tirante_{i + 1}"] = (notch(i), False)
    for kind in ("suave", "fuerte"):
        for i in range(3):
            out[f"disparo_{kind}_{i + 1}"] = (launch(kind, i), False)
    for name, maker, count in [("ancla", anchor, 3), ("remate", knot, 2), ("cancela", cancel, 2),
                               ("sello", stamp, 2), ("pagina", unroll, 2), ("llegada", arrival, 1)]:
        for i in range(count):
            out[f"{name}_{i + 1}"] = (maker(i), False)
    for kind in ("suelta", "extremo"):
        for i in range(3):
            out[f"{kind}_{i + 1}"] = (release(kind, i), False)
    for kind in ("fuera", "peligro"):
        for i in range(2):
            out[f"fallo_{kind}_{i + 1}"] = (splash(kind, i), False)
    for kind in ("foco", "aceptar", "volver"):
        out[f"ui_{kind}_1"] = (ui(kind, 0), False)
    return out


# --- Ambientes -------------------------------------------------------------

def _wind(seconds, r, lo, hi, gust):
    n = int(seconds * SR)
    out = np.zeros((n, 2))
    for ch in range(2):
        swell = periodic_lfo(n, [3, 5, 8], r)
        out[:, ch] = periodic_noise(n, lo, hi, r, -0.5) * (1 - gust + gust * swell ** 2)
        whistle = periodic_noise(n, hi * 0.9, hi * 1.1, r)
        out[:, ch] += whistle * 0.12 * periodic_lfo(n, [4, 9], r) ** 3
    return out * 0.2


def _leaves(seconds, r, lo, hi, rate, level):
    n = int(seconds * SR)
    out = np.stack([_grains(n, r, rate, lo, hi, loop=True) * periodic_lfo(n, [5, 7, 12], r) ** 2 for _ in range(2)], axis=1)
    return out * level


def _water(seconds, r, rate, level):
    n = int(seconds * SR)
    c = Canvas(seconds)
    for _ in range(int(rate * seconds)):
        c.add(_bubble(np.exp(r.uniform(np.log(350), np.log(2400))), r.uniform(.015, .06), r.uniform(.1, .7)),
              r.uniform(0, seconds), r.random() ** 3 * 0.35, r.uniform(-.9, .9))
    bed = np.stack([periodic_noise(n, 250, 1600, r, -0.3) * (0.75 + 0.25 * periodic_lfo(n, [9, 21], r)) for _ in range(2)], axis=1)
    return (c.data + bed * 0.06) * level


def _crickets(seconds, r, level):
    c = Canvas(seconds)
    for f, p, every in [(4300, -0.6, 1.7), (4750, 0.55, 2.3), (3900, 0.15, 3.9)]:
        at = r.uniform(0, 1)
        while at < seconds - 0.4:
            t = secs(0.32)
            chirp = np.sin(2 * np.pi * f * t) * (np.sin(2 * np.pi * 31 * t) > 0.2) * np.sin(np.pi * t / 0.32)
            c.add(lowpass(chirp, 7000), at, r.uniform(0.5, 1.0), p)
            at += every * r.uniform(0.85, 1.3)
    return c.data * level


def ambiences():
    """Bucles de distinta duración para que no coincidan sus repeticiones."""
    out = {}
    r = rng("amb-estudio")
    out["estudio"] = _wind(31, r, 90, 500, 0.5) * 0.35 + _leaves(31, r, 1500, 5000, 5, 0.006)
    r = rng("amb-cumbre")
    out["cumbre"] = _wind(43, r, 120, 900, 0.85)
    r = rng("amb-pinos")
    out["pinos"] = _wind(37, r, 150, 700, 0.7) * 0.6 + _leaves(37, r, 3500, 9000, 900, 0.022)
    r = rng("amb-rio")
    out["rio"] = _water(41, r, 70, 1.0) + _wind(41, r, 120, 600, 0.5) * 0.2
    r = rng("amb-bambu")
    out["bambu"] = (_leaves(47, r, 1800, 6500, 420, 0.026) + _wind(47, r, 100, 500, 0.7) * 0.3
                    + _crickets(47, r, 0.008))
    r = rng("amb-pabellon")
    out["pabellon"] = _water(53, r, 16, 0.7) + _crickets(53, r, 0.012) + _wind(53, r, 90, 450, 0.6) * 0.18
    ir = room("campo", 1.6, 6000, 3)
    return {k: reverb(v, ir, 0.12) for k, v in out.items()}


def _bird(kind, i):
    r = rng(f"ave-{kind}-{i}")
    c = Canvas(1.6, loop=False)
    at = 0.05
    for _ in range(r.integers(2, 5) if kind == "pajaro" else 2):
        dur = r.uniform(.07, .16) if kind == "pajaro" else r.uniform(.3, .42)
        t = secs(dur)
        base = r.uniform(2600, 3800) if kind == "pajaro" else r.uniform(900, 1100)
        sweep = base * (1 + r.uniform(-.25, .35) * t / dur + .04 * np.sin(2 * np.pi * r.uniform(18, 34) * t))
        tone = np.sin(2 * np.pi * np.cumsum(sweep) / SR) * np.sin(np.pi * t / dur) ** 2
        c.add(tone, at, r.uniform(.6, 1.0), r.uniform(-.7, .7))
        at += dur + r.uniform(.03, .14)
    return reverb(c.data, room("aves", 1.4, 5000), 0.35, loop=False)


def oneshots():
    """Detalles que aparecen sueltos sobre el ambiente."""
    out = {}
    for i in range(4):
        out[f"pajaro_{i + 1}"] = peak(_bird("pajaro", i), -18)
    for i in range(2):
        out[f"ave_lejana_{i + 1}"] = peak(_bird("garza", i), -19)
    r = rng("detalles")
    for i in range(3):
        c = Canvas(1.4, loop=False)
        side = r.uniform(-.7, .7)
        for k in range(r.integers(1, 3)):
            c.add(ins.woodblock(r.uniform(260, 420), 0.3), 0.05 + k * r.uniform(.13, .25), 0.8 - 0.25 * k, side)
        out[f"cana_{i + 1}"] = peak(reverb(c.data, room("canas", 1.1, 3500), 0.3, loop=False), -17)
    for i in range(3):
        c = Canvas(1.2, loop=False)
        c.add(_bubble(r.uniform(600, 1200), 0.12, 0.8), 0.05, 1.0, r.uniform(-.6, .6))
        out[f"gota_{i + 1}"] = peak(reverb(c.data, room("gotas", 1.0, 5000), 0.4, loop=False), -18)
    for i, note in enumerate(["A5", "D6"]):
        c = Canvas(3.5, loop=False)
        c.add(ins.bell(ins.hz(note), 3.2), 0.05, 1.0, 0.4 - 0.8 * i)
        out[f"campana_{i + 1}"] = peak(reverb(c.data, room("alero", 2.0, 4000), 0.4, loop=False), -20)
    return out
