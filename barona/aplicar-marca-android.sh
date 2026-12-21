#!/usr/bin/env bash
# Barona Remoto (Android): nombre, identidad de la app e iconos. Ejecutar despues de barona/aplicar-marca.sh.
set -euo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
A=flutter/android/app

cambiar() { # archivo, patron sed; falla si el archivo no cambio
  local f="$1"; shift
  local antes; antes=$(sha1sum "$f")
  sed -i "$@" "$f"
  [ "$antes" != "$(sha1sum "$f")" ] || { echo "ERROR: no se aplico el cambio en $f"; exit 1; }
}

# Identidad propia: no choca con la app original si ambas estan instaladas
cambiar "$A/build.gradle" -e 's|applicationId "com.carriez.flutter_hbb"|applicationId "com.baronaenterprise.remoto"|'
cambiar "$A/src/main/AndroidManifest.xml" -e 's|android:label="RustDesk"|android:label="Barona Remoto"|' \
  -e 's|android:label="RustDesk Input"|android:label="Barona Remoto - control"|'
cambiar "$A/src/main/res/values/strings.xml" -e 's|RustDesk|Barona Remoto|g'
cambiar "$A/src/main/res/values/ic_launcher_background.xml" -e 's|#ffffff|#1A5FE0|'

for d in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  cp "$B/android-res/mipmap-$d/"*.png "$A/src/main/res/mipmap-$d/"
done
grep -n "applicationId" "$A/build.gradle"
echo "Marca Barona Remoto aplicada en Android."
