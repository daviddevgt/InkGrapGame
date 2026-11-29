#!/usr/bin/env bash
# Todas las comprobaciones. Termina con error si alguna falla.
set -euo pipefail
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64}"
cd "$(dirname "$(readlink -f "$0")")"
"$GODOT" --headless --path . --import >/dev/null 2>&1
# Un error de script no siempre cuenta como fallo dentro de la prueba: aquí sí.
run() {
	local log status=0
	log="$(mktemp)"
	"$@" 2>&1 | tee "$log" || status=$?
	if grep -q "SCRIPT ERROR" "$log"; then
		echo "FALLO: hay errores de script"
		status=1
	fi
	rm -f -- "$log"
	return "$status"
}
run "$GODOT" --headless --path . -s tests/test_core.gd
run "$GODOT" --headless --path . -s tests/test_audio.gd
run "$GODOT" --headless --path . -s tests/test_anim.gd
run xvfb-run -a "$GODOT" --path . --rendering-driver opengl3 -s tests/test_app.gd
