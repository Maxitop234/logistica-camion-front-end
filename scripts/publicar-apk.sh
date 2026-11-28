#!/usr/bin/env bash
# Publica el APK ya compilado como release en el repositorio público de versiones.
#
#   scripts/publicar-apk.sh
#
# Antes: scripts/compilar-apk.sh y escribir las notas en scripts/notas-version.md.
# Requiere la CLI gh con sesión (gh auth login) y permiso de escritura en el repo.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
# Debe coincidir con el repositorio que consulta la app (repositorio_versiones.dart).
repo=nelsonpt-sys/ecoruta-releases
notas=scripts/notas-version.md

fallar() {
    echo "Error: $*" >&2
    exit 1
}

command -v gh >/dev/null || fallar "falta la CLI gh (https://cli.github.com)."
gh auth status >/dev/null 2>&1 || fallar "sin sesión en gh: ejecuta 'gh auth login -h github.com -p https -w'."

linea=$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml | tr -d '\r')
[[ $linea =~ ^([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)$ ]] ||
    fallar "version en pubspec.yaml debe tener la forma X.Y.Z+N."
version=${BASH_REMATCH[1]}
numero=${BASH_REMATCH[2]}
apk="build/apk/ecoruta-chofer-$version.apk"

[[ -f $apk ]] || fallar "no existe $apk: ejecuta scripts/compilar-apk.sh."
[[ -s $notas ]] || fallar "escribe las notas de la versión en $notas."

sdk=${ANDROID_HOME:-$(sed -n 's/^sdk\.dir=//p' android/local.properties)}
apksigner=$(find "$sdk/build-tools" -name apksigner | sort -V | tail -n 1)
aapt=$(find "$sdk/build-tools" -name aapt2 | sort -V | tail -n 1)
[[ -n $apksigner && -n $aapt ]] || fallar "no se encontraron las build-tools de Android en $sdk."
certificado=$("$apksigner" verify --print-certs "$apk") || fallar "el APK no está bien firmado."
[[ $certificado != *"CN=Android Debug"* ]] || fallar "el APK está firmado con la clave debug."
insignia=$("$aapt" dump badging "$apk")
[[ $insignia == *"versionCode='$numero' versionName='$version'"* ]] ||
    fallar "el APK no corresponde a $version+$numero: vuelve a compilar."

datos=$(gh api "repos/$repo" --jq '"\(.private) \(.permissions.push) \(.size)"') ||
    fallar "no se puede leer $repo: créalo (público) o revisa la cuenta activa con 'gh auth status'."
read -r privado escritura _ <<<"$datos"
[[ $privado == false ]] || fallar "$repo debe ser público para que la app pueda consultarlo."
[[ $escritura == true ]] || fallar "la cuenta activa no puede escribir en $repo: 'gh auth switch -u nelsonpt-sys'."

# El título guarda el número de compilación: no puede repetirse ni retroceder.
titulos=$(gh release list --repo "$repo" --limit 100 --json name --jq '.[].name')
anterior=$(sed -n 's/.*(compilación \([0-9]*\))$/\1/p' <<<"$titulos" | sort -n | tail -n 1)
[[ -z $anterior || $numero -gt $anterior ]] ||
    fallar "el número tras '+' ($numero) debe ser mayor que $anterior."
if gh release view "v$version" --repo "$repo" >/dev/null 2>&1; then
    fallar "v$version ya está publicada: sube la versión en pubspec.yaml."
fi

# GitHub no admite releases en un repositorio sin ningún commit.
if ! gh api "repos/$repo/commits?per_page=1" >/dev/null 2>&1; then
    contenido=$(printf '# EcoRuta Temuco\n\nInstaladores de la app del chofer. Ver «Releases».\n' | base64 -w 0)
    gh api --method PUT "repos/$repo/contents/README.md" \
        -f message="docs: descripción del repositorio" -f content="$contenido" >/dev/null
fi

gh release create "v$version" "$apk" --repo "$repo" --latest \
    --title "EcoRuta Chofer $version (compilación $numero)" --notes-file "$notas"
