#!/usr/bin/env bash
# Todas las comprobaciones. Termina con error si alguna falla.
set -euo pipefail
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64}"
cd "$(dirname "$(readlink -f "$0")")"
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . -s tests/test_core.gd
"$GODOT" --headless --path . -s tests/test_audio.gd
xvfb-run -a "$GODOT" --path . --rendering-driver opengl3 -s tests/test_app.gd
