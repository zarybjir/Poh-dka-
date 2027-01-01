#!/usr/bin/env bash
# Zjistí, zda je vydaná novější verze, stáhne ji a připraví do složky hra.nova. Vymění ji spouštěč: hned (hra se sama pustí znovu), nebo při příštím startu.
# RYCHLE=1 = hráč na stahování čeká při startu, jinak se stahuje s nejnižší prioritou na pozadí.
# Spouští ho hra (scripts/aktualizace.gd), pokud jsou v Nastavení zapnuté automatické aktualizace. Průběh zapisuje do stav.txt.
set -uo pipefail
URL="${AKTUALIZACE_URL:-https://github.com/zarybjir/Poh-dka-/releases/download/ztracene-barvy}"
B=ztracene-barvy.x86_64
K="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"; cd "$K" || exit 1
stav() { echo "$*" > stav.txt.cast && mv -f stav.txt.cast stav.txt; }
[ -n "${RYCHLE:-}" ] || { renice -n 19 -p $$ >/dev/null 2>&1; command -v ionice >/dev/null && ionice -c 3 -p $$ >/dev/null 2>&1; }      # hra má přednost, stahování a rozbalení ji nesmí zpomalit
exec 9>&-                                             # zámek spouštěče nedržet
exec 8>"$K/.zamek-aktualizace"; if command -v flock >/dev/null; then flock -n 8 || exit 0; fi
[ -w "$K" ] || exit 0
moje="$(head -n 1 hra/verze.txt 2>/dev/null | tr -cd 0-9)"; [ -n "$moje" ] || exit 0
stav "hledani"
info="$(curl -fsSL --connect-timeout 5 --max-time 12 "$URL/verze.txt")" || { stav "bez-spojeni"; exit 0; }
{ read -r nova; read -r soucet; read -r velikost; } <<< "$info"
case "$nova$velikost" in *[!0-9]*|"") stav "bez-spojeni"; exit 0;; esac
[ "${#soucet}" = 64 ] || { stav "bez-spojeni"; exit 0; }
if [ "$nova" -le "$moje" ]; then rm -rf hra.nova stazeno-*; stav "aktualni"; exit 0; fi
if [ -f vadna.txt ] && [ "$(cat vadna.txt)" = "$nova" ]; then stav "aktualni"; exit 0; fi
if [ -f hra.nova/HOTOVO ] && [ "$(head -n 1 hra.nova/verze.txt)" = "$nova" ]; then stav "pripravena $nova"; exit 0; fi
volno="$(df -Pk "$K" | awk 'NR==2 {print $4}')"
if [ "$((velikost * 4 / 1024))" -gt "$volno" ]; then stav "malo-mista"; exit 0; fi
S="stazeno-$nova.tar.gz"; for f in stazeno-*; do [ "$f" = "$S" ] || rm -f "$f"; done
stav "stahovani $nova $velikost"
if [ "$(stat -c %s "$S" 2>/dev/null || echo 0)" != "$velikost" ]; then
	curl -fsSL --connect-timeout 10 --retry 3 --speed-limit 1000 --speed-time 60 -C - -o "$S" "$URL/ztracene-barvy-linux.tar.gz" || { stav "bez-spojeni"; exit 0; }   # přerušené stahování příště naváže
fi
stav "rozbaleni $nova"
if ! echo "$soucet  $S" | sha256sum -c --status; then rm -f "$S"; stav "bez-spojeni"; exit 0; fi
rm -rf hra.nova hra.cast; mkdir hra.cast
if tar -xzf "$S" -C hra.cast --strip-components=2 ztracene-barvy/hra && [ -x "hra.cast/$B" ] && [ -s "hra.cast/${B%.x86_64}.pck" ] && [ "$(head -n 1 hra.cast/verze.txt)" = "$nova" ]; then
	touch hra.cast/HOTOVO; mv hra.cast hra.nova; stav "pripravena $nova"
else rm -rf hra.cast; stav "bez-spojeni"; fi
rm -f "$S"
