#!/usr/bin/env bash
# Export hry do dist/nad-hrebeny-linux.tar.gz. Vyžaduje Godot 4.7.1 s exportními šablonami a hotový import.
set -euo pipefail
K="$(cd "$(dirname "$0")/.." && pwd)"
D="$K/dist/nad-hrebeny"
rm -rf "$D"; mkdir -p "$D"
godot --headless --path "$K/game" --export-release Linux "$D/nad-hrebeny.x86_64" 2>&1 | grep -v -E '^$|savepack' | tail -20
[ -s "$D/nad-hrebeny.x86_64" ] && [ -s "$D/nad-hrebeny.pck" ] || { echo "Export selhal" >&2; exit 1; }
cp "$K/CREDITS.md" "$K/balicek/instalace.sh" "$D/"
cp "$K/game/ui/ikona.png" "$D/ikona.png"
chmod +x "$D/nad-hrebeny.x86_64"
tar -czf "$K/dist/nad-hrebeny-linux.tar.gz" -C "$K/dist" nad-hrebeny
ls -la "$K/dist"
