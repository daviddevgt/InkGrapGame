#!/usr/bin/env bash
# Exporta el juego a un proyecto Xcode y, con --build, lo compila para un dispositivo iOS.
#   IOS_TEAM_ID=XXXXXXXXXX [IOS_DEVICE_ID=<udid>] [IOS_BUNDLE_ID=...] game/publicar-ios.sh [--build]
# Resultado: build/ios/InkGrap.xcodeproj
# Sin secretos en el repositorio: el Team ID llega por entorno y solo se escribe en una copia
# temporal de export_presets.cfg, que se restaura al terminar (también si falla).
set -euo pipefail
GODOT="${GODOT:-godot}"
: "${IOS_TEAM_ID:?define IOS_TEAM_ID (Xcode > Signing & Capabilities)}"
BUNDLE_ID="${IOS_BUNDLE_ID:-com.daviddevgt.inkgrap}"
cd "$(dirname "$(readlink -f "$0")")"
OUT=../build/ios

[[ "$IOS_TEAM_ID" =~ ^[A-Z0-9]{10}$ ]] || { echo "IOS_TEAM_ID no tiene 10 caracteres alfanuméricos" >&2; exit 1; }
[[ "$BUNDLE_ID" =~ ^[A-Za-z0-9.-]+$ ]] || { echo "IOS_BUNDLE_ID no es válido" >&2; exit 1; }
grep -q '^\[preset\.4\]' export_presets.cfg && { echo "export_presets.cfg ya tiene un preset 4: ajusta el índice en export_presets.ios.cfg.tpl" >&2; exit 1; }

original="$(mktemp)"
cp export_presets.cfg "$original"
restaurar() { cp "$original" export_presets.cfg; rm -f -- "$original"; }
trap restaurar EXIT
{
	printf '\n'
	sed -e "s/__TEAM_ID__/$IOS_TEAM_ID/g" -e "s/__BUNDLE_ID__/$BUNDLE_ID/g" export_presets.ios.cfg.tpl
} >> export_presets.cfg

mkdir -p "$OUT"
touch ../build/.gdignore
"$GODOT" --headless --path . --import >/dev/null 2>&1
rm -rf -- "$OUT/InkGrap.xcodeproj"
"$GODOT" --headless --path . --export-debug "iOS" "$OUT/InkGrap.xcodeproj"
[ -d "$OUT/InkGrap.xcodeproj" ] || { echo "FALLO: no se generó $OUT/InkGrap.xcodeproj" >&2; exit 1; }
echo "Proyecto Xcode: $(cd "$OUT" && pwd)/InkGrap.xcodeproj"

if [ "${1:-}" = "--build" ]; then
	dest=generic/platform=iOS
	[ -z "${IOS_DEVICE_ID:-}" ] || dest="id=$IOS_DEVICE_ID"
	xcodebuild -project "$OUT/InkGrap.xcodeproj" -scheme InkGrap \
		-destination "$dest" -allowProvisioningUpdates \
		DEVELOPMENT_TEAM="$IOS_TEAM_ID" build
fi
