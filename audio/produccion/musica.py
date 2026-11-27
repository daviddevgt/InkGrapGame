"""Composiciones originales de Ink Grap.

Modo: pentatónica de re (re, mi, sol, la, do; modo shang).
Motivo «El trazo»: re – la grave – re agudo – mi – do – la.
Es el gesto del juego: se tira hacia abajo, se suelta hacia arriba y se deja caer.
"""
import numpy as np

import instrumentos as ins
from estudio import Canvas, SR, reverb, rng, room

# (pulso, duración en pulsos, nota)
MOTIF = [(0, 1.5, "D4"), (1.5, 0.5, "A3"), (2, 2.0, "D5"), (4, 1.0, "E5"), (5, 1.0, "C5"), (6, 2.0, "A4")]
# Respuesta: vuelve a casa por grados.
ANSWER = [(0, 1.5, "G4"), (1.5, 0.5, "A4"), (2, 2.0, "C5"), (4, 1.0, "A4"), (5, 1.0, "G4"), (6, 2.0, "D4")]
# Segunda idea, más alta: abre el paisaje.
BRIDGE = [(0, 3.0, "E5"), (3, 1.0, "G5"), (4, 2.0, "E5"), (6, 2.0, "D5"),
          (8, 3.0, "C5"), (11, 1.0, "D5"), (12, 4.0, "A4")]

MENU_BPM, MENU_BARS = 72, 24
JOURNEY_BPM, JOURNEY_BARS = 84, 32
STEMS = ["base", "corriente", "pulso", "arco", "canto"]
# Raíz de cada frase de cuatro compases.
ROOTS = ["D", "D", "C", "G", "D", "A", "G", "D"]
# Notas disponibles sobre cada raíz, de grave a agudo.
CHORDS = {"D": ["D3", "A3", "D4", "E4", "A4", "D5"], "C": ["C3", "G3", "C4", "D4", "G4", "C5"],
          "G": ["G2", "D3", "G3", "A3", "D4", "G4"], "A": ["A2", "E3", "A3", "C4", "E4", "A4"]}


def _flute(canvas, notes, start_beat, beat, level, p=0.1, octave=0):
    phrase = [(b * beat, d * beat * 0.97, n[:-1] + str(int(n[-1]) + octave), 1.0) for b, d, n in notes]
    canvas.add(ins.xiao(phrase), start_beat * beat, level, p)


def menu():
    beat = 60.0 / MENU_BPM
    c = Canvas(MENU_BARS * 4 * beat)
    r = rng("menu")

    def at(bar, b=0.0):
        return (bar * 4 + b) * beat

    # Compases 1-4: el guqin solo presenta el motivo desde la primera nota.
    for start in (0, 2):
        notes = MOTIF if start == 0 else ANSWER
        for b, d, n in notes:
            bend = [(0, -2), (0.28, 0)] if b == 2 else None
            c.add(ins.qin(n, 5.0, bend=bend, vibrato=(5.2, 0.16, 0.5) if d >= 2 else None), at(start, b), 0.62, -0.15)
    for bar, note in [(0, "D2"), (2, "G2")]:
        c.add(ins.qin(note, 7.0, bright=0.8), at(bar), 0.5, -0.05)
    # 5-8: entra el xiao con el motivo; el guqin acompaña con armónicos.
    _flute(c, MOTIF, 16, beat, 0.34)
    _flute(c, ANSWER, 24, beat, 0.34)
    for bar, root in zip(range(4, 8), ["D", "D", "G", "D"]):
        c.add(ins.qin(CHORDS[root][0], 4.5), at(bar), 0.45, -0.2)
        for b, note in [(1.5, CHORDS[root][4]), (3.0, CHORDS[root][5])]:
            c.add(ins.harmonic(note), at(bar, b), 0.13, 0.35)
    # 9-16: puente; el guzheng abre un arpegio tranquilo.
    _flute(c, BRIDGE, 32, beat, 0.33)
    _flute(c, BRIDGE[:4], 48, beat, 0.30)
    _flute(c, ANSWER, 56, beat, 0.32)
    for bar, root in zip(range(8, 16), ["C", "C", "G", "A", "C", "C", "G", "D"]):
        chord = CHORDS[root]
        c.add(ins.qin(chord[0], 4.0), at(bar), 0.42, -0.2)
        for i, k in enumerate([1, 2, 3, 4, 3, 2]):
            c.add(ins.zheng(chord[k], 2.4, bright=0.75), at(bar, 0.5 + i * 0.5) + r.uniform(-.006, .006),
                  0.15 * r.uniform(0.8, 1.0), 0.45 - i * 0.12)
        if bar % 4 == 0:
            c.add(ins.drum(70, 1.4, 0.35), at(bar), 0.28, 0.0)
    # 17-20: motivo completo, los tres juntos.
    _flute(c, MOTIF, 64, beat, 0.36)
    _flute(c, ANSWER, 72, beat, 0.34)
    for bar, root in zip(range(16, 20), ["D", "D", "G", "D"]):
        chord = CHORDS[root]
        c.add(ins.qin(chord[0], 4.5), at(bar), 0.5, -0.2)
        c.add(ins.qin(chord[1], 3.5), at(bar, 2), 0.3, -0.25)
        for i, k in enumerate([2, 4, 5]):
            c.add(ins.zheng(chord[k], 3.0, bright=0.8), at(bar, 1 + i * 0.12), 0.16, 0.35)
        c.add(ins.drum(70, 1.4, 0.35), at(bar), 0.25, 0.0)
    # 21-24: respiro con el motivo en armónicos, que enlaza con el principio.
    for b, d, n in MOTIF:
        c.add(ins.harmonic(n), at(20, b * 1.5), 0.2, 0.2)
    c.add(ins.qin("D2", 8.0, bright=0.8), at(20), 0.45, -0.1)
    c.add(ins.qin("A2", 6.0, bend=[(0, 0), (1.6, 0), (2.4, -2)]), at(22), 0.4, -0.15)
    pad = ins.drone(len(c.data), [("D3", 1.0), ("A3", 0.5)], 6, "menu-fondo")
    c.data += pad * 0.045
    return reverb(c.data, room("menu", 2.8, 4200), 0.20)


# Equilibrio entre capas: la melodía no debe tapar y el impulso debe notarse.
LAYER_GAIN = {"base": 1.0, "corriente": 1.8, "pulso": 1.35, "arco": 1.1, "canto": 0.55}


def journey():
    """Cinco capas del mismo bucle: se suman según lo que hace la gota."""
    beat = 60.0 / JOURNEY_BPM
    length = JOURNEY_BARS * 4 * beat
    stems = {name: Canvas(length) for name in STEMS}
    r = rng("travesia")

    def at(bar, b=0.0):
        return (bar * 4 + b) * beat

    for phrase, root in enumerate(ROOTS):
        bar0 = phrase * 4
        chord = CHORDS[root]
        # BASE: guqin espaciado, armónicos y silencio.
        base = stems["base"]
        base.add(ins.qin(chord[0], 6.0, bright=0.85), at(bar0), 0.55, -0.2)
        slide = [(0, 0), (0.7, 0), (1.15, 2), (2.2, 2), (2.6, 0)] if phrase % 2 else [(0, -3), (0.45, 0)]
        base.add(ins.qin(chord[2], 5.0, bend=slide, vibrato=(5.0, 0.12, 1.4)), at(bar0 + 1, 1), 0.34, -0.1)
        base.add(ins.harmonic(chord[5]), at(bar0 + 2, 0.5), 0.13, 0.4)
        base.add(ins.harmonic(chord[4]), at(bar0 + 2, 2.0), 0.10, -0.4)
        if phrase % 2 == 0:
            base.add(ins.qin(chord[1], 4.0), at(bar0 + 3, 0), 0.34, -0.15)
            base.add(ins.qin(chord[3], 3.5, bend=[(0, 0), (0.5, 0), (0.9, -2)]), at(bar0 + 3, 2), 0.26, -0.1)
        # CORRIENTE: arpegio continuo de guzheng que fluye.
        flow = stems["corriente"]
        shapes = [[0, 2, 3, 4, 5, 4, 3, 2], [1, 2, 4, 3, 5, 4, 2, 3], [0, 3, 2, 4, 3, 5, 4, 2]]
        for bar in range(bar0, bar0 + 4):
            shape = shapes[(bar + phrase) % 3]
            for i, k in enumerate(shape):
                if bar % 4 == 3 and i >= 6:
                    continue
                accent = 1.0 if i in (0, 4) else 0.68
                bend = [(0, 0), (0.12, 0), (0.28, 2)] if (bar % 4 == 1 and i == 6) else None
                flow.add(ins.zheng(chord[k], 1.4, bend=bend, bright=0.85),
                         at(bar, i * 0.5) + r.uniform(-.007, .007), 0.2 * accent * r.uniform(.85, 1.0),
                         np.sin(i / 8 * 2 * np.pi) * 0.45)
        # PULSO: tambor, madera y escobilla; se abre en la cuarta barra.
        drums = stems["pulso"]
        for bar in range(bar0, bar0 + 4):
            drums.add(ins.drum(82, 1.0, 0.75), at(bar, 0), 0.55)
            drums.add(ins.drum(82, 0.8, 0.4), at(bar, 2.5), 0.32, -0.15)
            for b in (1.0, 3.0):
                drums.add(ins.woodblock(ins.hz("D5") if bar % 2 == 0 else ins.hz("C5")), at(bar, b), 0.2, 0.3)
            for i in range(8):
                drums.add(ins.rustle(0.07 if i % 2 else 0.11, seed=f"e{i}"), at(bar, i * 0.5),
                          (0.07 if i % 2 else 0.035) * r.uniform(.8, 1.1), -0.35)
            if bar % 4 == 3:
                for b, g in [(3.0, .3), (3.5, .4), (3.75, .45)]:
                    drums.add(ins.drum(118, 0.5, 0.65), at(bar, b), g, 0.2)
        # ARCO: trémolo en crescendo, la cuerda que se tensa.
        bow = stems["arco"]
        for half in (0, 2):
            bow.add(ins.tremolo(chord[3 if half == 0 else 4], 8 * beat * 0.96), at(bar0 + half), 0.26, 0.15)
            bow.add(ins.tremolo(chord[1], 8 * beat * 0.96, 11.0), at(bar0 + half, 0.05), 0.15, -0.3)
        bow.add(ins.drum(55, 2.0, 0.2), at(bar0), 0.35)
    # CANTO: el xiao lleva el motivo y deja huecos.
    song = stems["canto"]
    for bar, notes in [(0, MOTIF), (2, ANSWER), (8, BRIDGE), (16, MOTIF), (18, ANSWER),
                       (24, BRIDGE), (28, MOTIF), (30, ANSWER)]:
        _flute(song, notes, bar * 4, beat, 0.30)
    stems["base"].data += ins.drone(len(stems["base"].data), [("D3", 1.0), ("A3", 0.45)], 8, "travesia-fondo") * 0.04
    ir = room("travesia", 2.4, 4800)
    wet = {"base": 0.22, "corriente": 0.16, "pulso": 0.09, "arco": 0.2, "canto": 0.24}
    return {name: reverb(stems[name].data, ir, wet[name]) * LAYER_GAIN[name] for name in STEMS}


def _cue(seconds, events, wet=0.3):
    c = Canvas(seconds, loop=False)
    for sound, at, gain, p in events:
        c.add(sound, at, gain, p)
    out = reverb(c.data, room("remate", 2.6, 4800), wet, loop=False)
    tail = int(0.7 * SR)
    out[-tail:] *= np.linspace(1, 0, tail)[:, None]
    return out


def stingers():
    beat = 60.0 / JOURNEY_BPM
    out = {}
    # Se abre el rollo: armónicos que suben y la flauta apunta el motivo.
    out["apertura"] = _cue(6.0, [(ins.harmonic("D4"), 0.1, 0.3, -0.4), (ins.harmonic("A4"), 0.5, 0.28, 0.0),
                                 (ins.harmonic("D5"), 0.9, 0.26, 0.4), (ins.qin("D2", 5.0), 0.1, 0.5, 0.0),
                                 (ins.xiao([(0, .9, "A4", .8), (.9, 2.2, "D5", 1.0)]), 1.5, 0.28, 0.1)])
    # Llegar a un descanso: se descubre otra parte del manuscrito.
    run = ["D4", "E4", "G4", "A4", "C5", "D5", "E5", "G5"]
    events = [(ins.zheng(n, 2.2, bright=0.9), 0.055 * i, 0.16 + 0.015 * i, -0.5 + i * 0.14) for i, n in enumerate(run)]
    events += [(ins.bell(ins.hz("D5"), 3.0), 0.46, 0.12, 0.2), (ins.qin("D3", 3.5), 0.46, 0.4, -0.1),
               (ins.zheng("A5", 2.5, vibrato=(5.5, .2, .3)), 0.5, 0.18, 0.3)]
    out["descubrimiento"] = _cue(4.2, events)
    # Fin del nivel: el motivo entero resuelto en la tónica.
    quick = beat * 0.62
    events = [(ins.zheng(n, 3.0, vibrato=(5.2, .15, .35) if d >= 2 else None), b * quick, 0.3, 0.15)
              for b, d, n in MOTIF]
    events += [(ins.xiao([(0, 2 * quick, "A4", .9), (2 * quick, 3.2, "D5", 1.0)]), 6 * quick, 0.3, -0.05),
               (ins.qin("D2", 5.0), 0.0, 0.5, -0.2), (ins.qin("D3", 4.0), 8 * quick, 0.45, -0.1),
               (ins.drum(70, 2.0, 0.5), 8 * quick, 0.4, 0.0), (ins.bell(ins.hz("A5"), 3.5), 8 * quick, 0.1, 0.35),
               (ins.harmonic("D5"), 8 * quick, 0.2, -0.35)]
    out["final"] = _cue(7.0, events)
    # Corriente seguida de un Arco certero: tres gotas de cuerda.
    out["enlace"] = _cue(2.2, [(ins.zheng("A4", 1.2), 0.0, 0.22, -0.2), (ins.zheng("D5", 1.2), 0.09, 0.24, 0.0),
                               (ins.harmonic("E5", 1.8), 0.2, 0.2, 0.25)], 0.35)
    return out
