#!/usr/bin/env bash
# Redraws the widget picker images from the real renderer.
#   tool/export_previews.sh device-serial [out-dir] [extra broadcast args...]
# Needs a debug build installed. With no out-dir it updates the app's resources.
set -euo pipefail
cd "$(dirname "$0")/.."
export MSYS_NO_PATHCONV=1
ADB="${ADB:-$(command -v adb || echo "$LOCALAPPDATA/Android/Sdk/platform-tools/adb")}"
S="${1:?give the serial of the device to draw on}"; OUT="${2:-}"; shift $(( $# > 2 ? 2 : $# ))
APP=$(sed -n 's/.*applicationId = "\(.*\)".*/\1/p' android/app/build.gradle.kts)
NS=$(sed -n 's/.*namespace = "\(.*\)".*/\1/p' android/app/build.gradle.kts)
"$ADB" -s "$S" shell am broadcast -n "$APP/$NS.PreviewExporter" "$@" >/dev/null
for _ in $(seq 80); do "$ADB" -s "$S" shell run-as "$APP" ls files/previews/done >/dev/null 2>&1 && break; sleep 0.5; done
TMP=$(mktemp -d); "$ADB" -s "$S" exec-out run-as "$APP" tar -cf - -C files previews > "$TMP/p.tar"
tar -xf "$TMP/p.tar" -C "$TMP"
if [ -n "$OUT" ]; then mkdir -p "$OUT"; cp "$TMP"/previews/*.png "$OUT"; else
  sed -n 's/^ *"\(.*\)": "\(.*\)",\{0,1\}$/\1 \2/p' tool/widget_keys.json | while read -r cls key; do
    cp "$TMP/previews/$cls.png" "android/app/src/main/res/drawable-nodpi/preview_$key.png"; done
fi
rm -rf "$TMP"
