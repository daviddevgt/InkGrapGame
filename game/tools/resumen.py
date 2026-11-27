#!/usr/bin/env python3
"""Resume los registros de partidas del juego."""
import collections
import json
import pathlib
import sys

DEFAULT = pathlib.Path.home() / ".local/share/godot/app_userdata/Ink Grap/registros"
folder = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT
pages = collections.defaultdict(lambda: {"n": 0, "ok": 0, "first": [], "d": [], "sec": 0.0,
                                         "restart": 0, "device": collections.Counter()})
for path in sorted(folder.glob("*.jsonl")):
    seen, done = collections.Counter(), set()
    for line in path.read_text(encoding="utf-8").splitlines():
        try:
            a = json.loads(line)
            row = pages[a["page"]]
        except (json.JSONDecodeError, KeyError):
            print(f"Línea no válida en {path.name}, se ignora", file=sys.stderr)
            continue
        seen[a["page"]] += 1
        row["n"] += 1
        row["sec"] += a["ticks"] / 120
        row["d"].append(a["closest"])
        row["device"][a["device"]] += 1
        row["restart"] += a["result"] == "reinicio"
        if a["result"] == "meta":
            row["ok"] += 1
            if a["page"] not in done:
                done.add(a["page"])
                row["first"].append(seen[a["page"]])
if not pages:
    sys.exit(f"No hay registros en {folder}")


def median(values):
    return sorted(values)[len(values) // 2] if values else 0


print(f"{'Página':<8}{'Int.':>5}{'Ac.':>5}{'Reinic.':>8}{'1er acierto':>13}{'Dist. 1ª→2ª mitad':>20}{'Min':>6}  Dispositivo")
for page in sorted(pages):
    r = pages[page]
    half = len(r["d"]) // 2
    trend = f"{median(r['d'][:half]):.0f} → {median(r['d'][half:]):.0f}" if half >= 3 else "-"
    print(f"{page:<8}{r['n']:>5}{r['ok']:>5}{r['restart']:>8}{','.join(map(str, r['first'])) or '-':>13}"
          f"{trend:>20}{r['sec'] / 60:>6.1f}  {dict(r['device'])}")
