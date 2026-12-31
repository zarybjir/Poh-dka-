#!/usr/bin/env bash
# Export hry pro Windows do dist/ztracene-barvy-windows.zip. Vyžaduje Godot 4.7.1 se šablonou windows_release_x86_64.exe a hotový import. Sestavuje se i na Linuxu.
# Data jsou uvnitř .exe, hra se tak spustí i přímo z otevřeného ZIPu.
set -euo pipefail
K="$(cd "$(dirname "$0")/.." && pwd)"; D="$K/dist/windows/ztracene-barvy"; Z="$K/dist/ztracene-barvy-windows.zip"; V="${VERZE:-$(date -u +%Y%m%d%H%M)}"
rm -rf "$K/dist/windows" "$Z"; mkdir -p "$D"
# Shadery se předem přeloží (shader baker), na to je potřeba Vulkan, i softwarový. Bez něj export projde, jen se překládají až u hráče.
G=(godot --headless); if command -v xvfb-run >/dev/null; then G=(xvfb-run -a -s "-screen 0 400x300x24" godot); fi
"${G[@]}" --path "$K/game" --export-release Windows "$D/ztracene-barvy.exe" 2>&1 | grep -v -E '^$|savepack' | tail -20
[ "$(stat -c %s "$D/ztracene-barvy.exe" 2>/dev/null || echo 0)" -gt 150000000 ] || { echo "Export pro Windows selhal" >&2; exit 1; }      # samotný engine bez dat je menší
echo "$V" > "$D/verze.txt"; cp "$K/CREDITS.md" "$D/"; cp -r "$K/balicek/steam" "$D/steam"
python3 - "$K/dist/windows" "$Z" <<'P'
import sys, zipfile, pathlib
k = pathlib.Path(sys.argv[1])
with zipfile.ZipFile(sys.argv[2], "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for f in sorted(k.rglob("*")):
        if f.is_file(): z.write(f, f.relative_to(k))
P
ls -la "$D" "$Z"
