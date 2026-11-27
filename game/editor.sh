#!/usr/bin/env bash
# Editor de páginas:  ./editor.sh [id]
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64}"
exec "$GODOT" --path "$(dirname "$(readlink -f "$0")")" res://tools/editor.tscn -- "$@"
