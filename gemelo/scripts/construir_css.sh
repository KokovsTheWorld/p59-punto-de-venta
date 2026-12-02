#!/usr/bin/env bash
# Compila el CSS de la interfaz del gemelo (diseño de Google Stitch) con Tailwind 3.4.17.
# El resultado, web/recursos/gemelo.css, se versiona: el gemelo NO necesita este script ni
# Internet para funcionar; solo hace falta al cambiar la interfaz.
#   scripts/construir_css.sh            recompila el CSS
#   scripts/construir_css.sh --iconos   además regenera el subconjunto de iconos (Internet)
# Variable opcional: TAILWIND=/ruta/al/tailwindcss-linux-x64 para no descargarlo.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=3.4.17
HERR=_build/herramientas
TW="${TAILWIND:-$HERR/tailwindcss-$VERSION}"
if [ ! -x "$TW" ]; then
  mkdir -p "$HERR"
  echo "Descargando Tailwind CLI $VERSION..."
  curl -fsSL -o "$TW" "https://github.com/tailwindlabs/tailwindcss/releases/download/v$VERSION/tailwindcss-linux-x64"
  chmod +x "$TW"
fi

if [ "${1:-}" = "--iconos" ]; then
  ICONOS=$(grep -ohE "ico(\(|: )'[a-z_]+'|>[a-z_]+</span>" web/index.html web/recursos/*.js \
           | sed -E "s/^ico(\(|: )'//; s/'//; s/^>//; s/<\/span>//" | sort -u | paste -sd, -)
  UA='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/124.0 Safari/537.36'
  URL=$(curl -fsSL -A "$UA" "https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@24,400,0,0&icon_names=$ICONOS&display=block" \
        | grep -o 'https:[^)]*' | head -1)
  curl -fsSL -o web/fonts/material-symbols-outlined.woff2 "$URL"
  echo "Iconos: $ICONOS"
fi

"$TW" -c web-src/tailwind.config.js -i web-src/entrada.css -o web/recursos/gemelo.css --minify
ls -l web/recursos/gemelo.css
