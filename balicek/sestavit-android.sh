#!/usr/bin/env bash
# Export zkušební verze pro Android do dist/ztracene-barvy-android.apk. Vyžaduje Godot 4.7.1 s šablonami pro Android, Android SDK a podpisový klíč
# v proměnných GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER a _PASSWORD.
set -euo pipefail
K="$(cd "$(dirname "$0")/.." && pwd)"; A="$K/dist/ztracene-barvy-android.apk"; P="$K/game/export_presets.cfg"
mkdir -p "$K/dist"; rm -f "$A"
cp "$P" "$P.puvodni"; trap 'mv "$P.puvodni" "$P"' EXIT      # číslo verze musí s každým sestavením růst, jinak ho telefon nepřijme jako aktualizaci
sed -i "s|^version/code=.*|version/code=$(( $(date +%s) / 60 ))|; s|^version/name=.*|version/name=\"$(date -u +%Y%m%d%H%M)\"|" "$P"
godot --headless --path "$K/game" --export-release Android "$A" 2>&1 | grep -v -E '^$|savepack' | tail -40
[ -s "$A" ] || { echo "Export pro Android selhal" >&2; exit 1; }
S="$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)"
"$S/apksigner" verify --print-certs "$A"
"$S/aapt2" dump badging "$A" | grep -E "^package|sdkVersion|targetSdk|uses-permission|native-code|application-label:|launchable"
unzip -l "$A" | tail -1; ls -la "$A"
