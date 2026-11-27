"""Instrumentos sintetizados. Son modelos inspirados en el guqin, el guzheng, el xiao
y la percusión de madera y piel; no pretenden pasar por intérpretes reales."""
import functools

import numpy as np

from estudio import SR, bandpass, fade, highpass, lowpass, resonator, rng, secs

NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    """'D4' -> frecuencia (La4 = 440 Hz)."""
    midi = NOTES[name[0]] + 12 * (int(name[-1]) + 1) + (1 if "#" in name else 0)
    return 440.0 * 2 ** ((midi - 69) / 12)


def _curve(t, points, default=0.0):
    if not points:
        return np.full(len(t), default)
    xs, ys = zip(*points)
    return np.interp(t, xs, ys)


@functools.lru_cache(maxsize=None)
def _body(kind):
    """Resonancia de la caja: unos pocos modos amortiguados."""
    modes = {"qin": [(98, .09, 1.0), (205, .06, .7), (390, .035, .5), (760, .018, .3)],
             "zheng": [(180, .05, .8), (410, .035, .7), (930, .02, .5), (2100, .008, .35)]}[kind]
    t = secs(0.25)
    ir = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d, a in modes)
    return ir / np.sqrt(np.sum(ir ** 2))


def _string(freq, dur, kind, bend, vibrato, bright, seed):
    r = rng(seed)
    t = secs(dur)
    semi = _curve(t, bend)
    if vibrato:
        rate, depth, start = vibrato
        semi = semi + depth * np.clip((t - start) / 0.35, 0, 1) * np.sin(2 * np.pi * rate * t)
    phase = 2 * np.pi * np.cumsum(freq * 2 ** (semi / 12)) / SR
    p = {"qin": dict(b=0.00003, pos=0.13, roll=1.25, d0=0.75, d1=0.55, top=5200),
         "zheng": dict(b=0.00012, pos=0.085, roll=0.9, d0=1.15, d1=0.32, top=9000)}[kind]
    out = np.zeros(len(t))
    highest = freq * 2 ** (max(semi.max(), 0) / 12)
    for n in range(1, 40):
        factor = n * np.sqrt(1 + p["b"] * n * n)
        if highest * factor > p["top"] * bright:
            break
        amp = abs(np.sin(np.pi * n * p["pos"])) / n ** (p["roll"] / bright)
        decay = (p["d0"] + p["d1"] * (n - 1) ** 1.25) * (freq / 220.0) ** 0.35
        out += amp * np.sin(phase * factor + r.random() * 0.4) * np.exp(-decay * t)
    out *= np.minimum(t / (0.006 if kind == "qin" else 0.0025), 1.0)
    # Ataque: el dedo o la uña sobre la cuerda.
    click = bandpass(r.standard_normal(len(t)), 700 if kind == "qin" else 1800,
                     3200 if kind == "qin" else 7500)
    out += click * np.exp(-t / 0.006) * (0.10 if kind == "qin" else 0.16) * bright
    # Roce del dedo mientras se desliza por la cuerda.
    motion = np.abs(np.gradient(semi)) * SR
    motion = lowpass(np.minimum(motion / 14.0, 1.0), 20)
    if kind == "qin" and motion.max() > 0.02:
        out += bandpass(r.standard_normal(len(t)), 900, 3800) * motion * 0.07 * np.exp(-0.5 * t)
    out = 0.75 * out + 0.25 * np.convolve(out, _body(kind))[: len(out)]
    return fade(out / (np.max(np.abs(out)) + 1e-9), 0.001, min(0.4, dur * 0.3))


def qin(note, dur=4.0, bend=None, vibrato=None, bright=1.0):
    """Guqin: sonido grave y suave; `bend` desliza (lista de (segundo, semitonos))."""
    return _string(hz(note), dur, "qin", bend, vibrato, bright, f"qin{note}{dur}{bend}")


def zheng(note, dur=2.0, bend=None, vibrato=None, bright=1.0):
    """Guzheng: cuerda de acero, brillante."""
    return _string(hz(note), dur, "zheng", bend, vibrato, bright, f"zheng{note}{dur}{bend}")


def harmonic(note, dur=3.5):
    """Armónico (fan yin): casi puro y de caída larga."""
    t = secs(dur)
    f = hz(note)
    out = (np.sin(2 * np.pi * f * t) * np.exp(-1.1 * t)
           + 0.18 * np.sin(2 * np.pi * 2.001 * f * t) * np.exp(-2.4 * t)
           + 0.05 * np.sin(2 * np.pi * 3.004 * f * t) * np.exp(-4.0 * t))
    out += bandpass(rng("fan" + note).standard_normal(len(t)), 1500, 5000) * np.exp(-t / 0.004) * 0.08
    out *= np.minimum(t / 0.004, 1.0)
    return fade(out / np.max(np.abs(out)), 0.001, 0.4)


def tremolo(note, dur, rate=13.0, swell=True):
    """Trémolo de guzheng: la misma cuerda repetida muy deprisa."""
    r = rng(f"trem{note}{dur}")
    out = np.zeros(int((dur + 1.0) * SR))
    stroke = zheng(note, 0.7, bright=0.85)
    at = 0.0
    while at < dur:
        level = np.sin(np.pi * min(max(at / dur, 0.02), 0.98)) ** 0.7 if swell else 1.0
        i = int(at * SR)
        out[i: i + len(stroke)] += stroke[: len(out) - i] * level * r.uniform(0.7, 1.0)
        at += r.uniform(0.85, 1.15) / rate
    return fade(out / np.max(np.abs(out)), 0.01, 0.5)


def xiao(phrase, tail=0.5):
    """Flauta vertical. phrase: [(inicio, duración, nota, intensidad)], ligada."""
    r = rng("xiao" + str(phrase))
    end = max(s + d for s, d, _, _ in phrase) + tail
    t = secs(end)
    freq = np.full(len(t), hz(phrase[0][2]))
    env = np.zeros(len(t))
    vib = np.zeros(len(t))
    chiff = np.zeros(len(t))
    for start, dur, note, level in phrase:
        i, j = int(start * SR), int((start + dur) * SR)
        freq[i:] = hz(note)
        local = t[i:j] - start
        shape = np.minimum(local / 0.11, 1.0) * np.minimum((dur - local) / 0.16, 1.0).clip(0, 1)
        shape *= 0.8 + 0.2 * np.sin(np.pi * np.clip(local / dur, 0, 1))
        env[i:j] = np.maximum(env[i:j], level * shape)
        vib[i:j] = np.clip((local - 0.35) / 0.6, 0, 1)
        chiff[i:j] += level * np.exp(-local / 0.045)
        # Apoyatura: la nota entra desde un poco más abajo.
        freq[i:j] *= 2 ** (-0.35 * np.exp(-local / 0.05) / 12)
    freq = lowpass(freq - freq[0], 14, 1) + freq[0]
    wobble = 0.17 * vib * np.sin(2 * np.pi * 4.8 * t + 0.4 * np.sin(2 * np.pi * 0.7 * t))
    phase = 2 * np.pi * np.cumsum(freq * 2 ** (wobble / 12)) / SR
    tone = sum(a * np.sin(n * phase) for n, a in [(1, 1.0), (2, 0.16), (3, 0.20), (4, 0.04), (5, 0.05)])
    tone *= env * (1.0 + 0.07 * vib * np.sin(2 * np.pi * 4.8 * t + 1.2))
    noise = r.standard_normal(len(t))
    breath = bandpass(noise, 1800, 6500) * 0.035
    mean = float(np.average(freq, weights=env + 1e-6))
    breath += resonator(noise, mean, 12) * 0.35 + resonator(noise, mean * 3, 14) * 0.18
    out = tone + breath * env + highpass(noise, 2500) * chiff * 0.05
    return fade(out / (np.max(np.abs(out)) + 1e-9), 0.005, 0.05)


def drum(f0=88.0, dur=0.9, hard=0.7):
    """Tambor de piel (tanggu suave)."""
    r = rng(f"drum{f0}{hard}")
    t = secs(dur)
    drop = 1.0 + 0.35 * hard * np.exp(-t / 0.03)
    phase = 2 * np.pi * np.cumsum(f0 * drop) / SR
    out = sum(a * np.sin(m * phase) * np.exp(-t / d) for m, a, d in
              [(1, 1.0, 0.22), (1.59, 0.45, 0.12), (2.14, 0.25, 0.08), (2.65, 0.14, 0.05)])
    out += lowpass(r.standard_normal(len(t)), 900 + 2500 * hard) * np.exp(-t / 0.012) * hard
    return fade(out / np.max(np.abs(out)), 0.001, 0.1)


def woodblock(f=720.0, dur=0.25):
    """Pez de madera (muyu)."""
    t = secs(dur)
    out = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / d) for m, a, d in
              [(1, 1.0, 0.045), (2.41, 0.5, 0.022), (4.13, 0.2, 0.012)])
    out += highpass(rng(f"muyu{f}").standard_normal(len(t)), 2000) * np.exp(-t / 0.002) * 0.4
    return fade(out / np.max(np.abs(out)), 0.0005, 0.03)


def rustle(dur=0.09, lo=2600, hi=8000, seed="roce"):
    """Golpe de escobilla de bambú."""
    r = rng(seed + str(dur) + str(lo))
    t = secs(dur)
    out = bandpass(r.standard_normal(len(t)), lo, hi) * np.sin(np.pi * t / dur) ** 2 * np.exp(-2 * t / dur)
    return out / np.max(np.abs(out))


def bell(f=880.0, dur=4.0):
    """Pequeña campana o litófono (qing)."""
    t = secs(dur)
    out = sum(a * np.sin(2 * np.pi * f * m * t + m) * np.exp(-t / d) for m, a, d in
              [(1, 1.0, 1.6), (1.006, 0.5, 1.4), (2.76, 0.35, 0.6), (5.40, 0.15, 0.25), (8.93, 0.06, 0.1)])
    return fade(out / np.max(np.abs(out)), 0.001, 0.5)


def drone(n, notes, cycles, seed):
    """Fondo suave que cierra el bucle: armónicos lentos de las notas dadas."""
    r = rng(seed)
    t = np.arange(n) / SR
    length = n / SR
    out = np.zeros((n, 2))
    for note, gain in notes:
        f = round(hz(note) * length) / length  # ciclos enteros: sin costura
        for channel in range(2):
            for k, a in [(1, 1.0), (2, 0.35), (3, 0.18), (4, 0.06)]:
                detune = (channel * 2 - 1) * k / length
                swell = 0.55 + 0.45 * np.sin(2 * np.pi * (r.integers(1, cycles + 1) * t / length + r.random()))
                out[:, channel] += gain * a * swell * np.sin(2 * np.pi * (f * k + detune) * t + r.random() * 6.28)
    return out / np.max(np.abs(out))
