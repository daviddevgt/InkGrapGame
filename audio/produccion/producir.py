#!/usr/bin/env python3
"""Genera todos los recursos de audio del juego y su registro de procedencia.

    ./audio/produccion/producir.py
"""
import hashlib
import json
import pathlib
import shutil

import numpy as np

import efectos
import musica
from estudio import SR, db, loudness, write_ogg, write_wav

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "game/audio/recursos"
MANIFEST = ROOT / "game/audio/datos/manifiesto.json"
INVENTORY = ROOT / "docs/design/audio-inventario.md"

# Sonoridad objetivo (LUFS integrados) y techo de pico (dBFS).
MENU_LUFS, JOURNEY_LUFS, STINGER_LUFS, AMBIENCE_LUFS = -19.0, -18.0, -18.0, -31.0
CEILING = -2.0

LICENCE = "Obra original del proyecto, generada por código. Sin material de terceros."

USES = {
    "menu": "Menú, selección de páginas, opciones desde el título y créditos",
    "travesia_base": "Exploración: siempre suena durante una página",
    "travesia_corriente": "Capa al recorrer un trazo y con impulso",
    "travesia_pulso": "Capa de intensidad: impulso, encadenar, tramos difíciles",
    "travesia_arco": "Capa al tensar el Arco",
    "travesia_canto": "Capa de melodía: cerca de la meta, cadenas fluidas y resultado",
    "apertura": "Presentación de una página (narrativo)",
    "descubrimiento": "Llegada a un descanso: nueva parte del manuscrito",
    "final": "Página completada",
    "enlace": "Corriente seguida de un Arco que llega a un trazo o descanso",
    "estudio": "Ambiente de menús y Estudios del pincel",
    "cumbre": "Ambiente, tramo 1", "pinos": "Ambiente, tramo 2", "rio": "Ambiente, tramo 3",
    "bambu": "Ambiente, tramo 4", "pabellon": "Ambiente, tramo 5",
    "contacto": "La gota toca un trazo (según material)", "roce": "Bucle al recorrer (según material)",
    "tension": "Bucle al tensar", "tirante": "Marca de fuerza del Arco: poca, media, máxima",
    "vuelo": "Bucle en el aire", "disparo": "Salida con Arco (suave o fuerte)", "ancla": "Anclaje",
    "suelta": "Salida de Corriente decidida", "extremo": "Salida por final del trazo",
    "remate": "Nudo de tinta que detiene la gota", "cancela": "Soltar sin tensión",
    "fallo": "Caída o peligro", "sello": "Sello de página completada", "pagina": "Papel que se despliega",
    "llegada": "Campanilla de llegada; más clara cuanto más centrada", "ui": "Interfaz",
    "pajaro": "Detalle ambiental", "ave": "Detalle ambiental", "cana": "Detalle ambiental",
    "gota": "Detalle ambiental", "campana": "Detalle ambiental",
}

records = []


def use_of(name):
    return USES.get(name) or USES.get(name.split("_")[0], "")


def save(folder, name, data, kind, loop, tool, process):
    path = OUT / folder / (name + (".ogg" if loop or folder == "musica" else ".wav"))
    path.parent.mkdir(parents=True, exist_ok=True)
    (write_ogg if path.suffix == ".ogg" else write_wav)(path, data)
    assert np.max(np.abs(data)) <= 0.999, f"{name} recorta"
    records.append({
        "nombre": name, "tipo": kind, "archivo": "res://audio/recursos/%s/%s" % (folder, path.name),
        "bucle": loop, "segundos": round(len(data) / SR, 3),
        "pico_dbfs": round(float(20 * np.log10(np.max(np.abs(data)) + 1e-12)), 1),
        "procedencia": "Síntesis propia", "licencia": LICENCE,
        "herramienta": "audio/produccion/%s (Python, NumPy, SciPy, ffmpeg)" % tool,
        "modificaciones": process, "uso": use_of(name),
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
    })


def level(x, target):
    """Lleva a la sonoridad objetivo sin pasar del techo."""
    gain = db(target - loudness(x)[0])
    return min(gain, db(CEILING) / np.max(np.abs(x)))


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    print("música: menú")
    x = musica.menu()
    save("musica", "menu", x * level(x, MENU_LUFS), "música", True, "musica.py",
         "Síntesis aditiva, reverberación sintética circular, nivel a %.0f LUFS" % MENU_LUFS)
    print("música: travesía (5 capas)")
    stems = musica.journey()
    full = sum(stems.values())
    # Una sola ganancia para todas las capas: se conserva el equilibrio de la mezcla.
    gain = level(full, JOURNEY_LUFS)
    for name, x in stems.items():
        save("musica", "travesia_" + name, x * gain, "música (capa)", True, "musica.py",
             "Capa sincronizada de un mismo bucle; ganancia común de la mezcla completa")
    print("música: remates")
    for name, x in musica.stingers().items():
        save("remates", name, x * level(x, STINGER_LUFS), "remate musical", False, "musica.py",
             "Reverberación sintética, nivel a %.0f LUFS" % STINGER_LUFS)
    print("efectos")
    for name, (x, loop) in efectos.sfx().items():
        save("efectos", name, x, "efecto en bucle" if loop else "efecto", loop, "efectos.py",
             "Capas de ruido filtrado, granos, resonadores y tonos; pico ajustado")
    print("ambientes")
    for name, x in efectos.ambiences().items():
        save("ambiente", name, x * level(x, AMBIENCE_LUFS), "ambiente", True, "efectos.py",
             "Ruido periódico y eventos sintetizados; nivel a %.0f LUFS" % AMBIENCE_LUFS)
    for name, x in efectos.oneshots().items():
        save("detalles", name, x, "detalle ambiental", False, "efectos.py", "Síntesis con sala; pico ajustado")

    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text(json.dumps({"recursos": records}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    rows = ["# Inventario y procedencia del audio", "",
            "Generado por `audio/produccion/producir.py`. **No editar a mano.**", "",
            "**Procedencia (todos):** síntesis propia por código, sin grabaciones, samples, SoundFonts ni "
            "modelos generativos de audio. El código y las composiciones se escribieron con asistencia de "
            "IA (Claude); ver las notas de derechos en [audio.md](audio.md).", "",
            "**Licencia (todos):** " + LICENCE, "",
            "| Recurso | Tipo | Segundos | Pico (dBFS) | Herramienta | Modificaciones | Uso |",
            "|---|---|---|---|---|---|---|"]
    for a in records:
        rows.append("| `%s` | %s | %.2f | %.1f | `%s` | %s | %s |" % (
            a["archivo"].split("recursos/")[1], a["tipo"], a["segundos"], a["pico_dbfs"],
            a["herramienta"].split()[0].split("/")[-1], a["modificaciones"], a["uso"]))
    INVENTORY.write_text("\n".join(rows) + "\n", encoding="utf-8")
    size = sum(p.stat().st_size for p in OUT.rglob("*") if p.is_file())
    print("%d recursos, %.1f MB" % (len(records), size / 1e6))


if __name__ == "__main__":
    main()
