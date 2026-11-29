#!/usr/bin/env bash
# Compila el APK release firmado de la app del chofer.
#
#   scripts/compilar-apk.sh
#
# Requiere scripts/apk.env (copiar desde apk.env.example) y android/key.properties
# (ver android/key.properties.example). La versión sale de pubspec.yaml.
# Resultado: build/apk/ecoruta-chofer-X.Y.Z.apk
# Símbolos de depuración: ~/.ecoruta/simbolos/X.Y.Z+N/
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
config="${APK_ENV:-scripts/apk.env}"

fallar() {
    echo "Error: $*" >&2
    exit 1
}

[[ -f $config ]] || fallar "falta $config (copia scripts/apk.env.example y complétalo)."
[[ -f android/key.properties ]] || fallar "falta android/key.properties (ver android/key.properties.example)."

# Se lee línea a línea, sin ejecutar el archivo.
leer() { sed -n "s/^$1=//p" "$config" | tail -n 1 | tr -d '\r"'; }

API_BASE_URL=$(leer API_BASE_URL)
API_BASE_URL=${API_BASE_URL%/}
APP_DEMO_MODE=$(leer APP_DEMO_MODE)
APP_DEMO_MODE=${APP_DEMO_MODE:-false}
[[ $API_BASE_URL =~ ^https://[A-Za-z0-9.-]+(:[0-9]+)?$ ]] ||
    fallar "API_BASE_URL debe ser la URL https de la API, sin rutas, usuario ni parámetros."

linea=$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml | tr -d '\r')
[[ $linea =~ ^([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)$ ]] ||
    fallar "version en pubspec.yaml debe tener la forma X.Y.Z+N."
version=${BASH_REMATCH[1]}
numero=${BASH_REMATCH[2]}

simbolos="$HOME/.ecoruta/simbolos/$version+$numero"
mkdir -p "$simbolos" build/apk

# Las dos arquitecturas ARM cubren los celulares Android; se omite x86_64.
flutter build apk --release \
    --target-platform android-arm,android-arm64 \
    --obfuscate --split-debug-info="$simbolos" \
    --dart-define=API_BASE_URL="$API_BASE_URL" \
    --dart-define=APP_DEMO_MODE="$APP_DEMO_MODE" \
    --dart-define=APP_VERSION="$version" \
    --dart-define=APP_BUILD="$numero"

apk="build/apk/ecoruta-chofer-$version.apk"
cp build/app/outputs/flutter-apk/app-release.apk "$apk"
mapeo=build/app/outputs/mapping/release/mapping.txt
if [[ -f $mapeo ]]; then cp "$mapeo" "$simbolos/mapping.txt"; fi

temporal=$(mktemp)
trap 'rm -f "$temporal"' EXIT
unzip -p "$apk" lib/arm64-v8a/libapp.so >"$temporal"
grep -qaF "$API_BASE_URL" "$temporal" || fallar "el APK no contiene la URL de la API."

echo
echo "APK: $PWD/$apk ($(du -h "$apk" | cut -f1)), versión $version+$numero"
echo "Símbolos: $simbolos"
