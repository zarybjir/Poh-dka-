#!/usr/bin/env bash
# Export hry do dist/nad-hrebeny-linux.tar.gz a souborů pro aktualizace do dist/aktualizace.
# Vyžaduje Godot 4.7.1 s exportními šablonami a hotový import. CISLO je pořadové číslo verze.
set -euo pipefail
K="$(cd "$(dirname "$0")/.." && pwd)"
CISLO="${CISLO:-0}"
ID="$CISLO-$(git -C "$K" rev-parse --short=7 HEAD)"
D="$K/dist/nad-hrebeny"; V="$D/data/$ID"; A="$K/dist/aktualizace"
rm -rf "$D" "$A"; mkdir -p "$V" "$A"
godot --headless --path "$K/game" --export-release Linux "$V/hra.x86_64" 2>&1 | grep -v -E '^$|savepack' | tail -20
[ -s "$V/hra.x86_64" ] && [ -s "$V/hra.pck" ] || { echo "Export selhal" >&2; exit 1; }
# krajiny mají vlastní soubory: jeden společný by přesáhl 2 GB, víc GitHub u vydání nepřijme
godot --headless --path "$K/game" --script "$K/balicek/oblasti.gd" -- "$V" 2>&1 | grep -v '^$'
for r in "$K"/game/regions/*/meta.json; do [ -s "$V/oblast_$(basename "$(dirname "$r")").pck" ] || { echo "Chybí oblast $r" >&2; exit 1; }; done
if [ -n "$(find "$V" -size +2000M)" ]; then echo "Soubor je větší než 2 GB" >&2; exit 1; fi
cp "$K/CREDITS.md" "$V/"
cp "$K/balicek/spoustec.sh" "$V/spoustec"
python3 "$K/balicek/manifest.py" "$V" "$CISLO" "$ID"
echo "$ID" > "$D/data/verze"
cp "$K/balicek/spoustec.sh" "$D/nad-hrebeny.x86_64"
cp "$K/balicek/instalace.sh" "$D/"
cp "$K/game/ui/ikona.png" "$D/ikona.png"
chmod +x "$V/hra.x86_64" "$D/nad-hrebeny.x86_64"
# stejné soubory pod názvy s číslem verze, aby starší rozpracované stahování nedostalo jiný obsah
python3 - "$V" "$A" <<'P'
import json, os, sys
v, a = sys.argv[1:]
for s in json.load(open(f"{v}/verze.json"))["soubory"]: os.link(f"{v}/{s['jmeno']}", f"{a}/{s['zdroj']}")
P
cp "$V/verze.json" "$A/verze.json"
tar -czf "$K/dist/nad-hrebeny-linux.tar.gz" -C "$K/dist" nad-hrebeny
[ "$(stat -c %s "$K/dist/nad-hrebeny-linux.tar.gz")" -lt 2147483648 ] || { echo "Archiv je větší než 2 GB" >&2; exit 1; }
ls -la "$K/dist" "$A"
