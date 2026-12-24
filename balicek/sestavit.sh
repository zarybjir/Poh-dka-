#!/usr/bin/env bash
# Export hry do dist/ztracene-barvy-linux.tar.gz. Vyžaduje Godot 4.7.1 s exportními šablonami a hotový import.
set -euo pipefail
K="$(cd "$(dirname "$0")/.." && pwd)"
D="$K/dist/ztracene-barvy"
rm -rf "$D"; mkdir -p "$D"
godot --headless --path "$K/game" --export-release Linux "$D/ztracene-barvy.x86_64" 2>&1 | grep -v -E '^$|savepack' | tail -20
[ -s "$D/ztracene-barvy.x86_64" ] && [ -s "$D/ztracene-barvy.pck" ] || { echo "Export selhal" >&2; exit 1; }
cp "$K/CREDITS.md" "$K/balicek/instalace.sh" "$D/"
cp "$K/game/ui/ikona.png" "$D/ikona.png"
chmod +x "$D/ztracene-barvy.x86_64"
tar -czf "$K/dist/ztracene-barvy-linux.tar.gz" -C "$K/dist" ztracene-barvy
ls -la "$K/dist"
