#!/usr/bin/env bash
# Genera capturas de la app en un emulador/dispositivo Android con datos ficticios.
# Uso: tools/screenshots/capture.sh <carpeta_salida>
# Requiere: adb, un APK debug ya instalado (com.roa.gymlog), python3.
set -euo pipefail
OUT=${1:?carpeta de salida}
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=com.roa.gymlog
mkdir -p "$OUT"
TMP=$(mktemp -d)

adb shell pm clear $PKG >/dev/null
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 8                      # primer arranque: crea la base y carga el catálogo
adb shell am force-stop $PKG
adb exec-out run-as $PKG cat app_flutter/gymlog.sqlite > "$TMP/gymlog.sqlite"
python3 -I "$HERE/seed_demo.py" "$TMP/gymlog.sqlite"
adb push "$TMP/gymlog.sqlite" /data/local/tmp/gymlog.sqlite >/dev/null
adb shell "run-as $PKG sh -c 'cp /data/local/tmp/gymlog.sqlite app_flutter/gymlog.sqlite; rm -f app_flutter/gymlog.sqlite-wal app_flutter/gymlog.sqlite-shm'"
adb shell rm /data/local/tmp/gymlog.sqlite
rm -rf "$TMP"

adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 5
