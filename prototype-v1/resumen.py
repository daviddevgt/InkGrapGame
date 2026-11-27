#!/usr/bin/env python3
"""Resume las sesiones registradas: intentos y aciertos por mecánica, sala y modo."""
import collections
import json
import pathlib
import sys

DEFAULT = pathlib.Path.home() / ".local/share/godot/app_userdata/Ink Grap - Prototipo/sesiones"
NAMES = {"A": "1 Arco", "B": "2 Corriente", "C": "3 Presión"}

folder = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT
rows = collections.defaultdict(lambda: {"n": 0, "ok": 0, "first": [], "best": 0, "sec": 0.0, "marks": 0})

loose = 0  # marcas sin un intento terminado antes
for path in sorted(folder.glob("*.jsonl")):
    seen = collections.Counter()
    streak = collections.Counter()
    done = set()
    last = None
    for line in path.read_text(encoding="utf-8").splitlines():
        data = json.loads(line)
        if "marca" in data:
            if last:
                rows[last]["marks"] += 1
            else:
                loose += 1
            continue
        key = (data["mecanica"], data["sala"], data["generico"], data["reutilizar"])
        row = rows[key]
        last = key
        seen[key] += 1
        row["n"] += 1
        row["sec"] += data["ticks"] / 120
        if data["resultado"] == "meta":
            row["ok"] += 1
            streak[key] += 1
            row["best"] = max(row["best"], streak[key])
            if key not in done:
                done.add(key)
                row["first"].append(seen[key])
        else:
            streak[key] = 0

if not rows:
    sys.exit(f"No hay sesiones en {folder}")

print(f"{'Mecánica':<13}{'Sala':<6}{'Modo':<11}{'Intentos':>9}{'Aciertos':>10}{'%':>6}"
      f"{'Mejor racha':>13}{'1er acierto':>14}{'Minutos':>9}{'Marcas':>8}")
for key in sorted(rows):
    mech, room, generic, reuse = key
    row = rows[key]
    mode = ("genérico" if generic else "normal") + ("+X" if reuse else "")
    first = ",".join(map(str, row["first"])) or "-"
    print(f"{NAMES[mech]:<13}{room:<6}{mode:<11}{row['n']:>9}{row['ok']:>10}"
          f"{100 * row['ok'] / row['n']:>6.0f}{row['best']:>13}{first:>14}"
          f"{row['sec'] / 60:>9.1f}{row['marks']:>8}")
print("\n1er acierto: intento en que se logró, por cada sesión con éxito.")
print("Marcas: se asignan al último intento terminado antes de pulsar M.")
if loose:
    print(f"Marcas sin intento previo en su sesión: {loose}")
