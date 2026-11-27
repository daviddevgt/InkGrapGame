#!/usr/bin/env python3
"""Comprobaciones medibles de los recursos. No juzgan si suenan bien.

    ./audio/produccion/verificar.py [--espectros CARPETA]
"""
import hashlib
import json
import pathlib
import sys

import numpy as np

import instrumentos as ins
from estudio import SR, decode, loudness

ROOT = pathlib.Path(__file__).resolve().parents[2]
GAME = ROOT / "game"
failures = 0


def check(ok, text):
    global failures
    print(("ok    " if ok else "FALLO ") + text)
    failures += not ok


def seam(x):
    """Salto en la costura comparado con los saltos habituales del propio archivo."""
    steps = np.abs(np.diff(x, axis=0))
    jump = np.max(np.abs(x[0] - x[-1]))
    return jump / max(np.quantile(steps, 0.999), 1e-6)


def pitch_error(signal, expected):
    """Desviación en cents del parcial más cercano a la nota."""
    n = 1 << 18
    spectrum = np.abs(np.fft.rfft(signal * np.hanning(len(signal)), n))
    f = np.fft.rfftfreq(n, 1 / SR)
    window = (f > expected * 0.9) & (f < expected * 1.1)
    i = np.flatnonzero(window)[np.argmax(spectrum[window])]
    a, b, c = np.log(spectrum[i - 1: i + 2] + 1e-12)
    found = (i + 0.5 * (a - c) / (a - 2 * b + c)) * SR / n
    return 1200 * np.log2(found / expected)


def main():
    manifest = json.loads((GAME / "audio/datos/manifiesto.json").read_text(encoding="utf-8"))["recursos"]
    audio = {}
    worst = []
    for a in manifest:
        path = GAME / a["archivo"].replace("res://", "")
        assert hashlib.sha256(path.read_bytes()).hexdigest() == a["sha256"], f"{path} no coincide con el registro"
        x = decode(path)
        audio[a["nombre"]] = x
        worst.append((20 * np.log10(np.max(np.abs(x)) + 1e-12), a["nombre"]))
    check(True, "%d archivos existen y coinciden con el registro" % len(manifest))
    check(max(worst)[0] < -0.5, "sin recorte: pico máximo %.1f dBFS (%s)" % max(worst))
    check(min(worst)[0] > -45, "ninguno vacío: pico mínimo %.1f dBFS (%s)" % min(worst))
    listed = {(GAME / a["archivo"].replace("res://", "")).resolve() for a in manifest}
    found = {p.resolve() for p in (GAME / "audio/recursos").rglob("*") if p.suffix in (".ogg", ".wav")}
    check(listed == found, "ningún archivo sin registrar")

    loops = [a for a in manifest if a["bucle"]]
    seams = [(seam(audio[a["nombre"]]), a["nombre"]) for a in loops]
    check(max(seams)[0] < 1.5, "%d bucles sin salto en la costura (peor %.2f veces el paso habitual, %s)"
          % (len(loops), *max(seams)))
    stems = [audio[a["nombre"]] for a in manifest if a["nombre"].startswith("travesia_")]
    check(len({len(s) for s in stems}) == 1, "las 5 capas miden lo mismo (%d muestras)" % len(stems[0]))

    print("\nSonoridad integrada (LUFS) y pico real (dBTP):")
    full = sum(stems)
    groups = [("menú", audio["menu"]), ("travesía: solo base", audio["travesia_base"]),
              ("travesía: base + corriente + pulso", sum(audio["travesia_" + n] for n in ("base", "corriente", "pulso"))),
              ("travesía: las 5 capas", full)]
    groups += [(a["nombre"], audio[a["nombre"]]) for a in manifest if a["tipo"] in ("remate musical", "ambiente")]
    measured = {}
    for name, x in groups:
        measured[name] = loudness(x)
        print("  %-38s %6.1f  %6.1f" % (name, *measured[name]))
    check(measured["travesía: las 5 capas"][1] < -1.0, "la suma de todas las capas deja margen de pico")
    check(measured["travesía: las 5 capas"][0] - measured["travesía: solo base"][0] > 2.0,
          "la intensidad completa sube más de 2 LU sobre la base")

    print("\nAfinación de los instrumentos:")
    errors = []
    for note in ["D3", "A3", "D4", "A4", "D5", "E5"]:
        for name, x in [("guqin", ins.qin(note, 2.0)), ("guzheng", ins.zheng(note, 2.0)),
                        ("armónico", ins.harmonic(note, 2.0)),
                        ("xiao", ins.xiao([(0, 1.5, note, 1.0)])[int(0.2 * SR): int(0.55 * SR)])]:
            errors.append((abs(pitch_error(x, ins.hz(note))), name, note))
    check(max(errors)[0] < 8.0, "desviación máxima %.1f cents (%s %s)" % max(errors))

    if "--espectros" in sys.argv:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        folder = pathlib.Path(sys.argv[sys.argv.index("--espectros") + 1])
        folder.mkdir(parents=True, exist_ok=True)
        sheets = {"musica": ["menu", "travesia_base", "travesia_corriente", "travesia_pulso", "travesia_canto", "final"],
                  "efectos": ["contacto_grueso_1", "contacto_fino_1", "contacto_seco_1", "roce_grueso", "roce_fino",
                              "roce_seco", "tension", "disparo_fuerte_1", "suelta_1", "extremo_1", "sello_1", "fallo_fuera_1"],
                  "ambientes": ["estudio", "cumbre", "pinos", "rio", "bambu", "pabellon"]}
        for sheet, names in sheets.items():
            cols = 3 if sheet == "efectos" else 2
            rows = -(-len(names) // cols)
            fig, axes = plt.subplots(rows, cols, figsize=(6 * cols, 2.6 * rows))
            for ax, name in zip(axes.flat, names):
                x = audio[name].mean(axis=1)
                ax.specgram(x + 1e-9, NFFT=2048 if len(x) > SR else 512, Fs=SR,
                            noverlap=1024 if len(x) > SR else 384, vmin=-130, vmax=-30, cmap="magma")
                ax.set_yscale("symlog", linthresh=200)
                ax.set_ylim(40, 16000)
                ax.set_title(name)
            fig.tight_layout()
            fig.savefig(folder / (sheet + ".png"), dpi=80)
            plt.close(fig)
    print("fallos:", failures)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
