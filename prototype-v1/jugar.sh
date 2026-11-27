#!/usr/bin/env bash
# Abre el prototipo. Usa GODOT=/ruta/a/godot para otro ejecutable.
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64}"
exec "$GODOT" --path "$(dirname "$(readlink -f "$0")")" "$@"
