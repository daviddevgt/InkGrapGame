#!/usr/bin/env bash
# forjar.sh ID...: construye las páginas pedidas, de una en una y sin acaparar el equipo
# (un solo Godot, dos núcleos, prioridad mínima). Salta las que ya existen.
# NUCLEOS=0-3 cambia los núcleos; los registros quedan en ~/.cache/inkgrap-forja.
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64}"
CORES="${NUCLEOS:-0,1}"
LOGS="$HOME/.cache/inkgrap-forja"
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
mkdir -p "$LOGS"
status=0
for id in "$@"; do
	if [ -s "content/pages/$id.json" ]; then
		echo "$id: ya existe"
		continue
	fi
	for seed in $(seq 11 60); do
		log="$LOGS/$id-$seed.log"
		[ -e "$log" ] && continue    # semilla ya probada
		taskset -c "$CORES" nice -n 19 stdbuf -oL timeout 1500 \
			"$GODOT" --headless --path . -s tools/forge.gd -- "$id" --seed="$seed" > "$log" 2>&1
		code=$?
		# Una semilla interrumpida a mano no cuenta como probada.
		if [ "$code" -ge 128 ]; then
			rm -f -- "$log"
			exit "$code"
		fi
		[ -s "content/pages/$id.json" ] && break
		echo "$id: semilla $seed sin resultado"
	done
	if grep -aq "recorrido completo: true" "$LOGS/$id-"*.log 2>/dev/null; then
		grep -ah "escrita" "$LOGS/$id-"*.log | tail -1
	else
		echo "$id: SIN CONSTRUIR"
		status=1
	fi
done
exit "$status"
