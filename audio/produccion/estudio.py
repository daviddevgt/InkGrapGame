"""Herramientas comunes: señales, filtros, espacio, medida y escritura.

Todo se genera desde cero con NumPy y SciPy. No se usa ninguna grabación,
sample, SoundFont ni modelo generativo de audio.
"""
import pathlib
import re
import subprocess
import wave
import zlib

import numpy as np
from scipy import signal

SR = 44100


def rng(name):
    """Generador estable por nombre: el mismo recurso sale siempre igual."""
    return np.random.default_rng(zlib.crc32(name.encode()))


def secs(n):
    return np.arange(int(n * SR)) / SR


def db(x):
    return 10.0 ** (x / 20.0)


def lowpass(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "low", fs=SR, output="sos"), x, axis=0)


def highpass(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "high", fs=SR, output="sos"), x, axis=0)


def bandpass(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], "band", fs=SR, output="sos"), x, axis=0)


def resonator(x, f, q):
    b, a = signal.iirpeak(f, q, fs=SR)
    return signal.lfilter(b, a, x, axis=0)


def fade(x, attack=0.002, release=0.01):
    x = x.copy()
    a, r = max(int(attack * SR), 1), max(int(release * SR), 1)
    shape = (-1,) + (1,) * (x.ndim - 1)
    x[:a] *= np.linspace(0, 1, a).reshape(shape)
    x[-r:] *= np.linspace(1, 0, r).reshape(shape)
    return x


def peak(x, level):
    """Ajusta el pico a `level` dBFS."""
    return x * db(level) / max(np.max(np.abs(x)), 1e-9)


def smooth_noise(n, rate, r):
    """Modulación aleatoria suave entre 0 y 1, con `rate` cambios por segundo."""
    points = max(int(n / SR * rate) + 2, 3)
    return np.interp(np.linspace(0, points - 1, n), np.arange(points), r.random(points))


def periodic_noise(n, lo, hi, r, tilt=0.0):
    """Ruido de banda que se repite sin costura cada n muestras."""
    f = np.fft.rfftfreq(n, 1 / SR)
    gain = 1.0 / (1.0 + (lo / np.maximum(f, 1.0)) ** 4) / (1.0 + (f / hi) ** 4)
    gain *= (np.maximum(f, 20.0) / 1000.0) ** tilt
    spectrum = gain * np.exp(2j * np.pi * r.random(len(f)))
    spectrum[0] = 0
    out = np.fft.irfft(spectrum, n)
    return out / (np.std(out) + 1e-12)


def periodic_lfo(n, cycles, r):
    """Oscilación lenta entre 0 y 1 que cierra el bucle. cycles: lista de enteros."""
    t = np.arange(n) / n
    out = sum(np.sin(2 * np.pi * (c * t + r.random())) / (i + 1) for i, c in enumerate(cycles))
    return (out - out.min()) / (np.ptp(out) + 1e-12)


def pan(mono, p):
    """p de -1 (izquierda) a 1 (derecha), potencia constante."""
    a = (p + 1) * np.pi / 4
    return np.stack([mono * np.cos(a), mono * np.sin(a)], axis=1)


class Canvas:
    """Pista estéreo. En bucle, lo que sobrepasa el final reaparece al principio."""

    def __init__(self, seconds, loop=True):
        self.data = np.zeros((int(round(seconds * SR)), 2))
        self.loop = loop

    def add(self, sound, at, gain=1.0, p=0.0):
        x = pan(sound, p) if sound.ndim == 1 else sound
        start = int(round(at * SR))
        n = len(self.data)
        if self.loop:
            index = (start + np.arange(len(x))) % n
            np.add.at(self.data, index, x * gain)
        elif start < n:
            end = min(start + len(x), n)
            self.data[start:end] += x[: end - start] * gain


def room(name, seconds, bright=5000.0, early=6):
    """Respuesta de sala sintética estéreo: reflexiones y cola de ruido filtrado."""
    r = rng("sala-" + name)
    t = secs(seconds)
    ir = np.stack([r.standard_normal(len(t)) for _ in range(2)], axis=1)
    ir *= np.exp(-6.9 * t / seconds)[:, None]
    ir = lowpass(highpass(ir, 180), bright)
    ir[: int(0.012 * SR)] = 0
    for _ in range(early):
        at = int(r.uniform(0.008, 0.07) * SR)
        ir[at, r.integers(0, 2)] += r.uniform(2.0, 5.0) * r.choice([-1, 1])
    return ir / np.sqrt(np.sum(ir ** 2, axis=0, keepdims=True))


def reverb(x, ir, wet, loop=True):
    n = len(x)
    if loop:
        # Convolución circular: la cola del final suena al principio.
        folded = np.zeros((n, 2))
        np.add.at(folded, np.arange(len(ir)) % n, ir)
        tail = np.fft.irfft(np.fft.rfft(x, n, axis=0) * np.fft.rfft(folded, n, axis=0), n, axis=0)
    else:
        tail = signal.fftconvolve(x, ir, axes=0)[:n]
    return x + wet * tail


def write_wav(path, x):
    path = pathlib.Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    channels = 1 if x.ndim == 1 else x.shape[1]
    data = (np.clip(x, -0.999, 0.999) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as out:
        out.setnchannels(channels)
        out.setsampwidth(2)
        out.setframerate(SR)
        out.writeframes(data.tobytes())


def write_ogg(path, x, quality=5):
    path = pathlib.Path(path)
    temp = path.with_suffix(".tmp.wav")
    write_wav(temp, x)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(temp), "-c:a", "libvorbis",
                    "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", str(path)], check=True)
    temp.unlink()


def decode(path):
    """Lee cualquier audio como estéreo de 44,1 kHz."""
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "f32le",
                          "-ac", "2", "-ar", str(SR), "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, 2).astype(float)


def loudness(x):
    """Sonoridad integrada (LUFS) y pico real (dBTP) según ffmpeg ebur128."""
    stereo = x if x.ndim == 2 else np.stack([x, x], axis=1)
    run = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", str(SR), "-ac", "2",
                          "-i", "-", "-af", "ebur128=peak=true", "-f", "null", "-"],
                         input=stereo.astype("<f4").tobytes(), capture_output=True, check=True)
    text = run.stderr.decode()
    summary = text[text.rindex("Summary:"):]
    integrated = float(re.search(r"I:\s+(-?[\d.]+) LUFS", summary).group(1))
    true_peak = float(re.search(r"Peak:\s+(-?[\d.]+|-inf) dBFS", summary).group(1))
    return integrated, true_peak
