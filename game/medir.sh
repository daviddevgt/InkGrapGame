#!/usr/bin/env bash
# Rendimiento en la pantalla real (abre una ventana unos 30 s).
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64}"
exec "$GODOT" --path "$(dirname "$(readlink -f "$0")")" -s tools/bench.gd
