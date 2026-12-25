#!/usr/bin/env bash
# Instalace hry Nad hřebeny na SteamOS (Lenovo Legion Go S, Steam Deck) a jiný Linux x86_64.
#   curl -fL https://github.com/zarybjir/Poh-dka-/releases/download/nad-hrebeny/instalace.sh | bash
# Pokud leží archiv nad-hrebeny-linux.tar.gz vedle skriptu, instaluje se z něj bez stahování.
# Nepotřebuje práva správce. Hru přidá i do knihovny Steamu. Další verze si hra stahuje sama. Opětovné spuštění skriptu nainstaluje
# poslední verzi, uložený postup zůstává.
set -euo pipefail
# celý skript se načte předem, aby mu ho při curl | bash nic nespotřebovalo ze vstupu
main() {
# místní archiv se použije jen při spuštění ze souboru, ne přes curl | bash
SKRIPT="${BASH_SOURCE[0]:-}"
if [ -z "${ZDROJ:-}" ] && [ -n "$SKRIPT" ] && [ -f "$SKRIPT" ]; then
	VEDLE="$(dirname "$SKRIPT")/nad-hrebeny-linux.tar.gz"
	if [ -f "$VEDLE" ]; then ZDROJ="$VEDLE"; fi
fi
ZDROJ="${ZDROJ:-https://github.com/zarybjir/Poh-dka-/releases/download/nad-hrebeny/nad-hrebeny-linux.tar.gz}"
CIL="${CIL:-$HOME/Games/nad-hrebeny}"
ZASTUPCE="$HOME/.local/share/applications/nad-hrebeny.desktop"
TMP="$CIL.nova"

if [ "$(uname -m)" != x86_64 ]; then echo "Hra vyžaduje procesor x86_64." >&2; exit 1; fi
mkdir -p "$(dirname "$CIL")" "$(dirname "$ZASTUPCE")"
rm -rf "$TMP"; mkdir -p "$TMP"
trap 'rm -rf "${TMP:-}"' EXIT

if [ -f "$ZDROJ" ]; then
	echo "Rozbalování $ZDROJ"
	tar -xzf "$ZDROJ" -C "$TMP" --strip-components=1
else
	echo "Stahování hry"
	curl -fL --retry 3 --progress-bar "$ZDROJ" | tar -xz -C "$TMP" --strip-components=1
fi
N="$(cat "$TMP/data/verze" 2>/dev/null || true)"
[ -x "$TMP/nad-hrebeny.x86_64" ] && [ -n "$N" ] && [ -s "$TMP/data/$N/hra.pck" ] && [ -s "$TMP/data/$N/hra.x86_64" ] || { echo "Archiv není úplný, instalace byla zastavena." >&2; exit 1; }

# starší verze se vymění až po úplném stažení
if [ -d "$CIL" ]; then
	if [ ! -f "$CIL/nad-hrebeny.x86_64" ]; then echo "Složka $CIL obsahuje jiné soubory, instalace byla zastavena." >&2; exit 1; fi
	rm -rf "$CIL.stara"; mv "$CIL" "$CIL.stara"
fi
if ! mv "$TMP" "$CIL"; then
	if [ -d "$CIL.stara" ]; then mv "$CIL.stara" "$CIL"; fi
	echo "Výměna verze se nezdařila, původní hra zůstala zachovaná." >&2; exit 1
fi
rm -rf "$CIL.stara"

cat > "$ZASTUPCE" <<D
[Desktop Entry]
Type=Application
Name=Nad hřebeny
Comment=Letecká hra nad skutečnými horami
Exec="$CIL/nad-hrebeny.x86_64"
Path=$CIL
Icon=$CIL/ikona.png
Terminal=false
Categories=Game;
D
chmod +x "$ZASTUPCE"
echo "Hra je nainstalovaná ve složce $CIL."

# přidání do knihovny Steamu, ověřené podle jeho seznamu her
V=1
if command -v python3 >/dev/null 2>&1; then
	V=0; python3 -I "$CIL/steam.py" "$CIL/nad-hrebeny.x86_64" "$ZASTUPCE" "$CIL/ikona.png" </dev/null || V=$?
fi
case "$V" in
	0) echo "Hra je v knihovně Steamu, v oddílu Mimo Steam. V herním režimu se spustí odtud.";;
	2) echo "Steam na tomto počítači zatím nemá přihlášený účet. Po přihlášení stačí instalaci spustit znovu, hra se do něj přidá.";;
	*) echo "Hru se nepodařilo přidat do Steamu. Přidá se ručně: Hry > Přidat hru mimo Steam > Nad hřebeny.";;
esac
}
main "$@"; exit
