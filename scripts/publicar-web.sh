#!/usr/bin/env bash
# Compila el panel web y lo publica en un sitio de Netlify con su CLI.
#
#   scripts/publicar-web.sh              compila y publica en producción
#   scripts/publicar-web.sh --borrador   compila y sube una vista previa (no toca el sitio)
#   scripts/publicar-web.sh --solo-compilar
#
# La configuración se lee de scripts/publicar-web.env (ignorado por git; copiar
# desde publicar-web.env.example). Antes, una sola vez: netlify login
# (sin la CLI instalada: npx netlify-cli@27 login).
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
config="${PUBLICAR_WEB_ENV:-scripts/publicar-web.env}"

fallar() {
    echo "Error: $*" >&2
    exit 1
}

modo=produccion
case "${1:-}" in
    '') ;;
    --borrador) modo=borrador ;;
    --solo-compilar) modo=compilar ;;
    *) fallar "opción desconocida: $1" ;;
esac

[[ -f $config ]] || fallar "falta $config (copia scripts/publicar-web.env.example y complétalo)."

# Se lee línea a línea, sin ejecutar el archivo.
leer() { sed -n "s/^$1=//p" "$config" | tail -n 1 | tr -d '\r"'; }

API_BASE_URL=$(leer API_BASE_URL)
API_BASE_URL=${API_BASE_URL%/}
APP_DEMO_MODE=$(leer APP_DEMO_MODE)
APP_DEMO_MODE=${APP_DEMO_MODE:-false}
NETLIFY_SITE=$(leer NETLIFY_SITE)

[[ $API_BASE_URL == https://* ]] || fallar "API_BASE_URL debe ser la URL https de la API."
[[ $modo == compilar || -n $NETLIFY_SITE ]] || fallar "falta NETLIFY_SITE en $config."

if command -v netlify >/dev/null; then
    netlify=(netlify)
else
    netlify=(npx --yes netlify-cli@27)
fi

salida=build/web_publicar
flutter build web --release -o "$salida" \
    --dart-define=API_BASE_URL="$API_BASE_URL" \
    --dart-define=APP_DEMO_MODE="$APP_DEMO_MODE"
grep -qF "$API_BASE_URL" "$salida/main.dart.js" || fallar "el build no contiene la URL de la API."

[[ $modo == compilar ]] && exit 0

opciones=(deploy --no-build --dir="$salida" --site="$NETLIFY_SITE")
[[ $modo == produccion ]] && opciones+=(--prod)
"${netlify[@]}" "${opciones[@]}"
