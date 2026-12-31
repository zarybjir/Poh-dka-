#!/usr/bin/env bash
# Export hry do dist/ztracene-barvy-linux.tar.gz a dist/verze.txt. Vyžaduje Godot 4.7.1 s exportními šablonami a hotový import.
# Balíček: ztracene-barvy.x86_64 je spouštěč (spustit.sh), hra je ve složce hra/, tu vyměňují automatické aktualizace.
set -euo pipefail
K="$(cd "$(dirname "$0")/.." && pwd)"
D="$K/dist/ztracene-barvy"; B=ztracene-barvy.x86_64; V="${VERZE:-$(date -u +%Y%m%d%H%M)}"
rm -rf "$D"; mkdir -p "$D/hra"
# Shadery se předem přeloží (shader baker), na to je potřeba Vulkan, i softwarový. Bez něj export projde, jen se překládají až u hráče.
G=(godot --headless); if command -v xvfb-run >/dev/null; then G=(xvfb-run -a -s "-screen 0 400x300x24" godot); fi
"${G[@]}" --path "$K/game" --export-release Linux "$D/hra/$B" 2>&1 | grep -v -E '^$|savepack' | tail -20
[ -s "$D/hra/$B" ] && [ -s "$D/hra/ztracene-barvy.pck" ] || { echo "Export selhal" >&2; exit 1; }
echo "$V" > "$D/hra/verze.txt"
cp "$K/balicek/spustit.sh" "$K/balicek/aktualizace.sh" "$D/hra/"; cp "$K/balicek/spustit.sh" "$D/$B"
cp "$K/CREDITS.md" "$K/balicek/instalace.sh" "$K/game/ui/ikona.png" "$D/"
cp -r "$K/balicek/steam" "$D/hra/steam"      # obrázky do knihovny Steamu, ukládá je scripts/steam.gd
chmod +x "$D/$B" "$D/hra/$B" "$D/hra/"*.sh
T="$K/dist/ztracene-barvy-linux.tar.gz"; tar -czf "$T" -C "$K/dist" ztracene-barvy
printf '%s\n%s\n%s\n' "$V" "$(sha256sum "$T" | cut -d' ' -f1)" "$(stat -c %s "$T")" > "$K/dist/verze.txt"
cat "$K/dist/verze.txt"; ls -la "$K/dist"
