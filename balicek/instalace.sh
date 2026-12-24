#!/usr/bin/env bash
# Instalace hry Ztracené barvy na SteamOS (Lenovo Legion Go S, Steam Deck) a jiný Linux x86_64.
#   curl -fL https://github.com/zarybjir/Poh-dka-/releases/download/ztracene-barvy/instalace.sh | bash
# Pokud leží archiv ztracene-barvy-linux.tar.gz vedle skriptu, instaluje se z něj bez stahování.
# Nepotřebuje práva správce. Opětovné spuštění hru aktualizuje, uložený postup zůstává.
set -euo pipefail
VEDLE="$(dirname "${BASH_SOURCE[0]:-.}")/ztracene-barvy-linux.tar.gz"
if [ -z "${ZDROJ:-}" ] && [ -f "$VEDLE" ]; then ZDROJ="$VEDLE"; fi
ZDROJ="${ZDROJ:-https://github.com/zarybjir/Poh-dka-/releases/download/ztracene-barvy/ztracene-barvy-linux.tar.gz}"
CIL="${CIL:-$HOME/Games/ztracene-barvy}"
ZASTUPCE="$HOME/.local/share/applications/ztracene-barvy.desktop"
TMP="$CIL.nova"

if [ "$(uname -m)" != x86_64 ]; then echo "Hra vyžaduje procesor x86_64." >&2; exit 1; fi
mkdir -p "$(dirname "$CIL")" "$(dirname "$ZASTUPCE")"
rm -rf "$TMP"; mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT

if [ -f "$ZDROJ" ]; then
	echo "Rozbalování $ZDROJ"
	tar -xzf "$ZDROJ" -C "$TMP" --strip-components=1
else
	echo "Stahování hry"
	curl -fL --retry 3 --progress-bar "$ZDROJ" | tar -xz -C "$TMP" --strip-components=1
fi
[ -x "$TMP/ztracene-barvy.x86_64" ] || { echo "Archiv není úplný, instalace byla zastavena." >&2; exit 1; }

# starší verze se vymění až po úplném stažení
if [ -d "$CIL" ]; then
	if [ ! -f "$CIL/ztracene-barvy.x86_64" ]; then echo "Složka $CIL obsahuje jiné soubory, instalace byla zastavena." >&2; exit 1; fi
	rm -rf "$CIL.stara"; mv "$CIL" "$CIL.stara"
fi
mv "$TMP" "$CIL"; rm -rf "$CIL.stara"

cat > "$ZASTUPCE" <<D
[Desktop Entry]
Type=Application
Name=Ztracené barvy
Comment=Pohádková plošinovka s hádankami
Exec="$CIL/ztracene-barvy.x86_64"
Path=$CIL
Icon=$CIL/ikona.png
Terminal=false
Categories=Game;
D
chmod +x "$ZASTUPCE"
echo "Hra je nainstalovaná ve složce $CIL."

if command -v steamos-add-to-steam >/dev/null 2>&1 && [ ! -f "$CIL.steam" ]; then
	if steamos-add-to-steam "$ZASTUPCE" >/dev/null 2>&1; then
		touch "$CIL.steam"
		echo "Hra byla přidána do knihovny Steamu (oddíl Mimo Steam). V herním režimu se spustí odtud."
	fi
else
	echo "Do herního režimu se hra přidá ve Steamu: Hry > Přidat hru mimo Steam > Ztracené barvy."
fi
