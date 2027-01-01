#!/bin/bash
# v396: arma el APK de la versión de GODOT (la web vieja ya no se empaca). Lo usa .github/workflows/apk.yml
# Uso: bash apk/armar-godot.sh <ejecutable de godot> <carpeta del SDK de Android> <salida.apk> <número de versión>
set -euo pipefail
GODOT="$1"; SDK="$2"; SALIDA="$(realpath -m "$3")"; NUM="${4:-1}"
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"; cd "$RAIZ"
JDK="$(dirname "$(dirname "$(readlink -f "$(command -v javac || command -v java)")")")"

# Mansión y Leyendas pasan de 100 MB y GitHub no las acepta enteras: van partidas en arenas_pesadas/
if [ ! -f godot/arenas/mansion.glb ] || [ ! -f godot/arenas/leyendas.glb ]; then
  cat arenas_pesadas/parte_* > /tmp/arenas_pesadas.zip
  unzip -o -q /tmp/arenas_pesadas.zip -d .
  rm -f /tmp/arenas_pesadas.zip
fi
for a in mansion leyendas; do test -f "godot/arenas/$a.glb" || { echo "FALTA la arena $a"; exit 1; }; done

# Ajustes del editor: dónde están Java y el SDK
VER="$("$GODOT" --version | cut -d. -f1,2)"
CFG="$HOME/.config/godot"; mkdir -p "$CFG"
cat > "$CFG/editor_settings-$VER.tres" <<T
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JDK"
export/android/android_sdk_path = "$SDK"
T

# Siempre la misma firma de prueba, para que se pueda instalar encima del anterior. NO es la de Google Play
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$RAIZ/apk/golazo-debug.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="androiddebugkey"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="android"

cd godot
sed -i "s#^version/code=.*#version/code=$NUM#" export_presets.cfg
mkdir -p "$(dirname "$SALIDA")"
if [ ! -f .godot/uid_cache.bin ]; then "$GODOT" --headless --path . --import || true; fi   # la primera importación avisa de clases que todavía no conoce
"$GODOT" --headless --path . --export-release "Android" "$SALIDA"
test -s "$SALIDA" || { echo "No se armó el APK"; exit 1; }
"$(ls -d "$SDK"/build-tools/* | sort -V | tail -1)/apksigner" verify "$SALIDA"
ls -lh "$SALIDA"
