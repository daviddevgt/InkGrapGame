#!/usr/bin/env bash
# Compila firmados, para publicar y para probar:
#   build/android/InkGrap.aab          se sube a Google Play
#   build/android/InkGrap-prueba.apk   se instala a mano en un teléfono
# La clave de firma vive fuera del repositorio (INKGRAP_FIRMA para otra ruta).
# Antes de cada subida, sube version/code en export_presets.cfg (preset "Google Play").
set -euo pipefail
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64}"
FIRMA="${INKGRAP_FIRMA:-$HOME/.config/inkgrap/firma.env}"
cd "$(dirname "$(readlink -f "$0")")"
[ -r "$FIRMA" ] || { echo "No encuentro los datos de firma en $FIRMA" >&2; exit 1; }
set -a
# shellcheck disable=SC1090
. "$FIRMA"
set +a
[ -r "$INKGRAP_KEYSTORE" ] || { echo "No encuentro la clave $INKGRAP_KEYSTORE" >&2; exit 1; }
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$INKGRAP_KEYSTORE"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$INKGRAP_ALIAS"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$INKGRAP_PASS"
mkdir -p build/android
touch build/.gdignore
"$GODOT" --headless --path . --import >/dev/null 2>&1
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
APKSIGNER="$(ls -d "$SDK"/build-tools/*/ | sort -V | tail -1)apksigner"

# compilar AJUSTE ARCHIVO
compilar() {
	local install=()
	[ -f android/build/build.gradle ] || install=(--install-android-build-template)
	rm -f -- "$2"
	"$GODOT" --headless --path . "${install[@]}" --export-release "$1" "$2"
	[ -s "$2" ] || { echo "FALLO: no se generó $2" >&2; exit 1; }
}

AAB=build/android/InkGrap.aab
APK=build/android/InkGrap-prueba.apk
compilar "Google Play" "$AAB"
jarsigner -verify "$AAB" | grep -q "jar verified" || { echo "FALLO: $AAB no está firmado" >&2; exit 1; }
# El mismo contenido y la misma clave en un APK, para instalarlo a mano en un teléfono.
compilar "Google Play APK" "$APK"
"$APKSIGNER" verify "$APK" || { echo "FALLO: $APK no está firmado" >&2; exit 1; }
for f in "$AAB" "$APK"; do
	echo "Listo y firmado: $(pwd)/$f ($(du -h "$f" | cut -f1))"
done
