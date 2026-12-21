#!/usr/bin/env bash
# Barona Remoto (macOS): nombre de la app, identidad, esquema de enlaces e icono.
# Ejecutar en el runner de macOS despues de barona/aplicar-marca.sh (usa iconutil y sed de GNU o BSD).
set -euo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
SEDI=(-i '')
sed --version >/dev/null 2>&1 && SEDI=(-i)

cambiar() { # archivo, patrones sed; falla si el archivo no cambio
  local f="$1"; shift
  local antes; antes=$(shasum "$f")
  sed "${SEDI[@]}" "$@" "$f"
  [ "$antes" != "$(shasum "$f")" ] || { echo "ERROR: no se aplico el cambio en $f"; exit 1; }
}

C=flutter/macos/Runner/Configs/AppInfo.xcconfig
cambiar "$C" -e 's|^PRODUCT_NAME = RustDesk|PRODUCT_NAME = BaronaRemoto|' \
  -e 's|^PRODUCT_BUNDLE_IDENTIFIER = .*|PRODUCT_BUNDLE_IDENTIFIER = com.baronaenterprise.remoto|' \
  -e 's|^PRODUCT_COPYRIGHT = .*|PRODUCT_COPYRIGHT = Copyright © 2026 Barona Enterprise. Basado en software de código abierto (AGPL-3.0).|'
cambiar flutter/macos/Runner/Info.plist -e 's|<string>com.carriez.rustdesk</string>|<string>com.baronaenterprise.remoto</string>|' \
  -e 's|<string>rustdesk</string>|<string>baronaremoto</string>|'
cambiar build.py -e 's|Release/RustDesk.app/Contents/MacOS/|Release/BaronaRemoto.app/Contents/MacOS/|'

# Icono de la app (.icns) a partir de los PNG de la marca
S="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$S"
for n in 16 32 128 256 512; do
  cp "$B/icon-$n.png" "$S/icon_${n}x${n}.png"
  d=$((n * 2)); cp "$B/icon-$d.png" "$S/icon_${n}x${n}@2x.png"
done
iconutil -c icns "$S" -o flutter/macos/Runner/AppIcon.icns
echo "Marca Barona Remoto aplicada en macOS."
