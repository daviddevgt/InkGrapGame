#!/usr/bin/env python3
"""Resume las sesiones de la versión 2: intentos, aciertos y acciones usadas."""
import collections
import json
import pathlib
import sys

DEFAULT = pathlib.Path.home() / ".local/share/godot/app_userdata/Ink Grap - Prototipo/sesiones_v2"
ORDER = ["Arco", "Corriente", "Combinado"]

folder = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT
rows = collections.defaultdict(lambda: {"n": 0, "ok": 0, "first": [], "best": 0, "sec": 0.0, "marks": 0,
                                        "d": [], "arc": 0, "flow": 0, "both": 0})
loose = 0  # marcas sin un intento terminado antes

for path in sorted(folder.glob("*.jsonl")):
    seen = collections.Counter()
    streak = collections.Counter()
    done = set()
    last = None
    for line in path.read_text(encoding="utf-8").splitlines():
        try:
            data = json.loads(line)
        except json.JSONDecodeError:
            print(f"Línea dañada en {path.name}, se ignora", file=sys.stderr)
            continue
        if "marca" in data:
            if last:
                rows[last]["marks"] += 1
            else:
                loose += 1
            continue
        key = (ORDER.index(data["modo"]), data["sala"], data["generico"], data["reutilizar"])
        row = rows[key]
        last = key
        seen[key] += 1
        row["n"] += 1
        row["sec"] += data["ticks"] / 120
        row["d"].append(data["distancia_min"])
        if data["resultado"] == "meta":
            row["ok"] += 1
            streak[key] += 1
            row["best"] = max(row["best"], streak[key])
            kind = "both" if data["disparos"] and data["sueltas"] else "arc" if data["disparos"] else "flow"
            row[kind] += 1
            if key not in done:
                done.add(key)
                row["first"].append(seen[key])
        else:
            streak[key] = 0

if not rows:
    sys.exit(f"No hay sesiones en {folder}")


def median(values):
    ordered = sorted(values)
    return ordered[len(ordered) // 2] if ordered else 0


print(f"{'Modo':<11}{'Sala':<5}{'Variante':<11}{'Int.':>5}{'Ac.':>5}{'Racha':>7}{'1er ac.':>9}"
      f"{'Dist. 1ª→2ª mitad':>20}{'Min':>6}{'M':>3}  Aciertos con (arco/corriente/ambas)")
for key in sorted(rows):
    mode, room, generic, reuse = key
    row = rows[key]
    variant = ("genérico" if generic else "normal") + ("+X" if reuse else "")
    first = ",".join(map(str, row["first"])) or "-"
    half = len(row["d"]) // 2
    trend = f"{median(row['d'][:half]):.0f} → {median(row['d'][half:]):.0f}" if half >= 3 else "-"
    print(f"{ORDER[mode]:<11}{room:<5}{variant:<11}{row['n']:>5}{row['ok']:>5}{row['best']:>7}{first:>9}"
          f"{trend:>20}{row['sec'] / 60:>6.1f}{row['marks']:>3}  {row['arc']}/{row['flow']}/{row['both']}")
print("\nDist.: distancia mediana al objetivo (px). M: momentos marcados.")
if loose:
    print(f"Marcas sin intento previo en su sesión: {loose}")
