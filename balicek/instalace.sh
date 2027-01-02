#!/usr/bin/env bash
# Instalace hry Nad hřebeny na SteamOS (Lenovo Legion Go S, Steam Deck) a jiný Linux x86_64.
#   curl -fL https://github.com/zarybjir/Nad-hrebeny/releases/download/nad-hrebeny/instalace.sh | bash
# Pokud leží archivy nad-hrebeny-linux.tar.gz a nad-hrebeny-krajiny.tar.gz vedle skriptu, instaluje se z nich bez stahování.
# Nepotřebuje práva správce. Hru přidá i do knihovny Steamu. Další verze si hra stahuje sama.
# Opětovné spuštění skriptu nainstaluje poslední verzi, uložený postup zůstává. Přerušené stahování naváže.
set -euo pipefail
steam_py() { cat <<'PY'
"""Přidá hru do knihovny Steamu (hry mimo Steam) a ověří, že tam opravdu je.
Argumenty: SPOUSTEC ZASTUPCE IKONA   – výstupní kód 0 = hra je v knihovně, 1 = nepodařilo se, 2 = Steam tu není"""
import os, shutil, struct, subprocess, sys, time, urllib.parse, zlib

NAZEV = "Nad hřebeny"
exe, zastupce, ikona = (os.path.abspath(p) for p in sys.argv[1:4])
dom = os.path.expanduser("~")
CEKANI = float(os.environ.get("CEKANI", "15"))


def ucet():
    """Složka naposledy používaného účtu."""
    for k in (".steam/steam", ".local/share/Steam", ".steam/root"):
        u = os.path.join(dom, k, "userdata")
        if not os.path.isdir(u):
            continue
        def stari(n):
            try:
                return os.path.getmtime(os.path.join(u, n, "config", "localconfig.vdf"))
            except OSError:
                return 0.0
        ids = [n for n in os.listdir(u) if n.isdigit() and n != "0" and os.path.isdir(os.path.join(u, n))]
        if ids:
            return os.path.join(u, max(ids, key=stari), "config")
    return None


def rozbor(b):
    """Binární VDF: vrátí strom, nebo vyhodí ValueError. Mapa = {klíč: (typ, hodnota)}"""
    def text(i):
        j = b.index(b"\0", i)
        return b[i:j].decode("utf-8", "replace"), j + 1
    def mapa(i):
        m = {}
        while True:
            t = b[i]
            i += 1
            if t == 8:
                return m, i
            k, i = text(i)
            if t == 0:
                v, i = mapa(i)
            elif t == 1:
                v, i = text(i)
            elif t == 2:
                v, i = struct.unpack_from("<i", b, i)[0], i + 4
            elif t == 7:
                v, i = struct.unpack_from("<Q", b, i)[0], i + 8
            else:
                raise ValueError("neznámý typ %d" % t)
            m[k] = (t, v)
    try:
        m, i = mapa(0)
    except (IndexError, struct.error) as e:
        raise ValueError("neúplný soubor") from e
    if i != len(b) or list(m) != ["shortcuts"] or m["shortcuts"][0] != 0:
        raise ValueError("neznámá stavba")
    return m["shortcuts"][1]


def nacti(cesta):
    if not os.path.exists(cesta) or os.path.getsize(cesta) == 0:
        return b"\0shortcuts\0\x08\x08", {}
    b = open(cesta, "rb").read()
    return b, rozbor(b)


def je_tam(cesta):
    try:
        zaznamy = nacti(cesta)[1]
    except (ValueError, OSError):
        return False
    for _, z in zaznamy.values():
        for k, (t, v) in z.items():
            if k.lower() in ("exe", "launchoptions") and t == 1 and (exe in v or zastupce in v):
                return True
    return False


def zapis(cesta):
    b, m = nacti(cesta)
    cislo = str(max([int(k) for k in m if k.isdigit()], default=-1) + 1)
    s = lambda k, v: b"\x01" + k.encode() + b"\0" + v.encode() + b"\0"
    n = lambda k, v: b"\x02" + k.encode() + b"\0" + struct.pack("<I", v)
    cil = '"%s"' % exe
    z = b"\0" + cislo.encode() + b"\0" + n("appid", zlib.crc32((cil + NAZEV).encode()) | 0x80000000)
    z += s("AppName", NAZEV) + s("Exe", cil) + s("StartDir", '"%s"' % os.path.dirname(exe)) + s("icon", ikona)
    z += s("ShortcutPath", "") + s("LaunchOptions", "") + n("IsHidden", 0) + n("AllowDesktopConfig", 1) + n("AllowOverlay", 1)
    z += n("OpenVR", 0) + n("Devkit", 0) + s("DevkitGameID", "") + n("DevkitOverrideAppID", 0) + n("LastPlayTime", 0)
    z += s("FlatpakAppID", "") + b"\0tags\0\x08\x08"
    novy = b[:-2] + z + b[-2:]
    if len(rozbor(novy)) != len(m) + 1:
        raise ValueError("kontrola zápisu selhala")
    if os.path.exists(cesta):
        shutil.copy2(cesta, cesta + ".zaloha-nad-hrebeny")
    os.makedirs(os.path.dirname(cesta), exist_ok=True)
    with open(cesta + ".tmp", "wb") as f:
        f.write(novy)
        f.flush()
        os.fsync(f.fileno())
    os.replace(cesta + ".tmp", cesta)


def bezi():
    return subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "steam"], stdout=subprocess.DEVNULL).returncode == 0


def spust(*a, limit=10):
    try:
        subprocess.run(a, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=limit)
    except (OSError, subprocess.TimeoutExpired):
        pass


def pockej(podminka, sekund):
    konec = time.time() + sekund
    while time.time() < konec:
        if podminka():
            return True
        time.sleep(0.5)
    return podminka()


def main():
    slozka = ucet()
    if slozka is None:
        print("Složka s účtem Steamu nebyla nalezena.")
        return 2
    cesta = os.path.join(slozka, "shortcuts.vdf")
    if je_tam(cesta):
        return 0
    zapnout = False
    if bezi():
        # nejdřív cesta, kterou nabízí samotný Steam
        if shutil.which("steamos-add-to-steam"):
            spust("steamos-add-to-steam", zastupce)
        elif shutil.which("steam"):
            open("/tmp/addnonsteamgamefile", "a").close()
            spust("steam", "steam://addnonsteamgame/" + urllib.parse.quote(zastupce, safe=""))
        if pockej(lambda: je_tam(cesta), CEKANI):
            return 0
        print("Steam hru po výzvě nepřidal, zapíše se přímo.", flush=True)
        # Steam si seznam drží v paměti, zapsat se dá jen do vypnutého
        if os.environ.get("XDG_CURRENT_DESKTOP", "").lower() == "gamescope" or not shutil.which("steam"):
            return 1
        print("Steam se kvůli přidání hry na chvíli restartuje.", flush=True)
        spust("steam", "-shutdown")
        if not pockej(lambda: not bezi(), CEKANI * 3):
            print("Steam se nepodařilo vypnout, seznam her zůstal beze změny.")
            return 1
        time.sleep(2)
        zapnout = True
    try:
        if not je_tam(cesta):
            zapis(cesta)
        return 0 if je_tam(cesta) else 1
    except (ValueError, OSError) as e:
        print("Seznam her Steamu zůstal beze změny: %s" % e, file=sys.stderr)
        return 1
    finally:
        if zapnout:
            subprocess.Popen(["steam"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


sys.exit(main())
PY
}
# celý skript se načte předem, aby mu ho při curl | bash nic nespotřebovalo ze vstupu
main() {
PROTOKOL="$HOME/nad-hrebeny-instalace.txt"
KROK="příprava"; HOTOVO=0; TMP=""
rekni() { printf '%s\n' "$*"; printf '%s\n' "$*" >> "$PROTOKOL" 2>/dev/null || true; }
chyba() { rekni "CHYBA: $*"; exit 1; }
konec() {
	[ -z "$TMP" ] || rm -rf "$TMP"
	if [ "$HOTOVO" != 1 ]; then
		rekni ""
		rekni "INSTALACE SE NEDOKONČILA. Krok: $KROK."
		rekni "Po opětovném spuštění stejného příkazu se naváže tam, kde stahování skončilo."
		rekni "Protokol je v souboru $PROTOKOL"
	fi
}
trap konec EXIT
printf 'Instalace %s, %s, %s\n' "$(date '+%F %T')" "$(uname -mr)" "$( (. /etc/os-release && echo "$PRETTY_NAME") 2>/dev/null || true)" > "$PROTOKOL" 2>/dev/null || true

# místní archiv se použije jen při spuštění ze souboru, ne přes curl | bash
SKRIPT="${BASH_SOURCE[0]:-}"
if [ -z "${ZDROJ:-}" ] && [ -n "$SKRIPT" ] && [ -f "$SKRIPT" ]; then
	VEDLE="$(dirname "$SKRIPT")"
	if [ -f "$VEDLE/nad-hrebeny-linux.tar.gz" ] && [ -f "$VEDLE/nad-hrebeny-krajiny.tar.gz" ]; then ZDROJ="$VEDLE"; fi
fi
# složka nebo adresa, kde leží oba archivy
ZDROJ="${ZDROJ:-https://github.com/zarybjir/Nad-hrebeny/releases/download/nad-hrebeny}"
CIL="${CIL:-$HOME/Games/nad-hrebeny}"
STAZENO="$CIL.stahovani"
ZASTUPCE="$HOME/.local/share/applications/nad-hrebeny.desktop"

[ "$(uname -m)" = x86_64 ] || chyba "Hra vyžaduje procesor x86_64."
mkdir -p "$(dirname "$CIL")" "$(dirname "$ZASTUPCE")"
if [ -d "$CIL" ] && [ ! -f "$CIL/nad-hrebeny.x86_64" ]; then chyba "Složka $CIL obsahuje jiné soubory."; fi
# hra už na disku je: znovu se nestahuje, aktualizuje se sama po spuštění
N="$(cat "$CIL/data/verze" 2>/dev/null || true)"
if [ -z "${ZNOVU:-}" ] && [ -n "$N" ] && [ -x "$CIL/nad-hrebeny.x86_64" ] && [ -s "$CIL/data/$N/hra.pck" ] && [ -s "$CIL/data/$N/hra.x86_64" ]; then
	rekni "Hra už je na disku, stahování se přeskočí."
else
VOLNO="$(df -Pk "$(dirname "$CIL")" | awk 'NR==2 {print int($4/1024)}')"
rekni "Volné místo: $VOLNO MB"
[ "${VOLNO:-0}" -ge "${MISTO:-5000}" ] || chyba "Na disku je málo místa, při instalaci je potřeba 5 GB."

# stáhne $1 do složky STAZENO a cestu uloží do ARCHIV; přerušené stahování naváže
stahni() {
	local URL="$ZDROJ/$1.tar.gz" POKUS=0 CHYB=0 H DELKA ZNACKA MAM NYNI
	while :; do
		# velikost a značka souboru na serveru: rozpracované stahování jiné verze se nepoužije
		H="$(curl -fsSL -r 0-0 -D - -o /dev/null --connect-timeout 20 --max-time 60 "$URL" 2>/dev/null | tr -d '\r' || true)"
		DELKA="$(printf '%s\n' "$H" | awk 'tolower($1)=="content-range:" {sub(".*/","",$3); v=$3} END {print v+0}')"
		ZNACKA="$(printf '%s\n' "$H" | awk 'tolower($1)=="etag:" {v=$2} END {print v}' | tr -cd 'A-Za-z0-9')"
		if [ "$DELKA" -gt 0 ]; then
			ARCHIV="$STAZENO/$1-$DELKA-$ZNACKA.tar.gz"
			find "$STAZENO" -maxdepth 1 -name "$1-*.tar.gz" ! -name "$(basename "$ARCHIV")" -delete
			MAM="$(stat -c %s "$ARCHIV" 2>/dev/null || echo 0)"
			if [ "$MAM" -gt "$DELKA" ]; then rm -f "$ARCHIV"; MAM=0; fi
			if [ "$MAM" -eq "$DELKA" ]; then break; fi
			curl -fL -C - --connect-timeout 20 --speed-limit 1000 --speed-time 30 --progress-bar -o "$ARCHIV" "$URL" || true
			NYNI="$(stat -c %s "$ARCHIV" 2>/dev/null || echo 0)"
			if [ "$NYNI" -eq "$DELKA" ]; then break; fi
			if [ "$NYNI" -gt "$MAM" ]; then CHYB=0; fi
			rekni "Spojení se přerušilo, staženo $((NYNI / 1000000)) z $((DELKA / 1000000)) MB."
		else
			rekni "Server není dostupný."
		fi
		POKUS=$((POKUS + 1)); CHYB=$((CHYB + 1))
		if [ "$CHYB" -ge "${POKUSU:-10}" ]; then chyba "Hru se nepodařilo stáhnout, pravděpodobně kvůli připojení k internetu."; fi
		sleep "${PAUZA:-5}"
	done
}
KROK="stahování"
if [ -d "$ZDROJ" ]; then
	HRA="$ZDROJ/nad-hrebeny-linux.tar.gz"; KRAJINY="$ZDROJ/nad-hrebeny-krajiny.tar.gz"
	[ -f "$HRA" ] && [ -f "$KRAJINY" ] || chyba "Ve složce $ZDROJ chybí některý z archivů."
else
	mkdir -p "$STAZENO"
	# rozpracované stahování z doby, kdy byl archiv jen jeden
	find "$STAZENO" -maxdepth 1 -name '*.tar.gz' ! -name 'nad-hrebeny-*' -delete
	rekni "Krok 1 ze 4: stahování hry (1. část ze 2, 1,8 GB)"
	stahni nad-hrebeny-linux; HRA="$ARCHIV"
	rekni "Krok 1 ze 4: stahování krajin (2. část ze 2, 0,5 GB)"
	stahni nad-hrebeny-krajiny; KRAJINY="$ARCHIV"
fi

KROK="rozbalování"
rekni "Krok 2 ze 4: rozbalování"
TMP="$CIL.nova"; rm -rf "$TMP"; mkdir -p "$TMP"
for ARCHIV in "$HRA" "$KRAJINY"; do
	if ! tar -xzf "$ARCHIV" -C "$TMP" --strip-components=1; then
		if [ ! -d "$ZDROJ" ]; then rm -f "$ARCHIV"; fi
		chyba "Archiv je poškozený."
	fi
done
N="$(cat "$TMP/data/verze" 2>/dev/null || true)"
[ -x "$TMP/nad-hrebeny.x86_64" ] && [ -n "$N" ] && [ -s "$TMP/data/$N/hra.pck" ] && [ -s "$TMP/data/$N/hra.x86_64" ] || chyba "Archiv není úplný."
# oba archivy musí být ze stejné verze: všechny soubory z popisu mají správnou velikost
if command -v python3 >/dev/null 2>&1; then
	if ! python3 -I - "$TMP/data/$N" <<'PY'
import json, os, sys
d = sys.argv[1]
sys.exit(any(not os.path.isfile(p := os.path.join(d, s["jmeno"])) or os.path.getsize(p) != s["velikost"] for s in json.load(open(os.path.join(d, "verze.json")))["soubory"]))
PY
	then
		if [ ! -d "$ZDROJ" ]; then rm -f "$HRA" "$KRAJINY"; fi
		chyba "Části hry k sobě nepatří, nejspíš právě vyšla nová verze. Stačí spustit instalaci znovu."
	fi
fi

KROK="výměna souborů"
# starší verze se vymění až po úplném stažení
if [ -d "$CIL" ]; then rm -rf "$CIL.stara"; mv "$CIL" "$CIL.stara"; fi
if ! mv "$TMP" "$CIL"; then
	if [ -d "$CIL.stara" ]; then mv "$CIL.stara" "$CIL"; fi
	chyba "Soubory se nepodařilo přesunout, původní stav zůstal zachovaný."
fi
rm -rf "$CIL.stara" "$STAZENO"
fi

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
rekni "Hra verze ${N%%-*} je nainstalovaná ve složce $CIL"

KROK="kontrola spuštění"
rekni "Krok 3 ze 4: kontrola spuštění"
if V="$(timeout 30 "$CIL/nad-hrebeny.x86_64" --version </dev/null 2>&1)"; then rekni "Program se spustí v pořádku."
else rekni "POZOR: program se nespustil: $(printf '%s' "$V" | tail -n 3)"; fi

KROK="přidání do Steamu"
rekni "Krok 4 ze 4: přidání do Steamu"
# ověřené podle seznamu her, který si Steam ukládá
V=1; P=""
if command -v python3 >/dev/null 2>&1; then
	V=0; P="$(python3 -I -c "$(steam_py)" "$CIL/nad-hrebeny.x86_64" "$ZASTUPCE" "$CIL/ikona.png" </dev/null 2>&1)" || V=$?
	if [ -n "$P" ]; then rekni "$P"; fi
fi
# obrázky a ikona v knihovně; když se nepovedou, hra je nainstalovaná i bez nich
if [ "$V" = 0 ] && [ -f "$CIL/steam/obrazky.sh" ]; then rekni "$(CIL="$CIL" bash "$CIL/steam/obrazky.sh" </dev/null 2>&1 || true)"; fi
HOTOVO=1
rekni ""
case "$V" in
	0) rekni "HOTOVO. Hra Nad hřebeny je v knihovně Steamu, v oddílu Mimo Steam.";;
	2) rekni "Hra je nainstalovaná, ale Steam tu zatím nemá přihlášený účet. Po přihlášení stačí instalaci spustit znovu a hra se do něj přidá.";;
	*) rekni "Hra je nainstalovaná, ale do Steamu se ji nepodařilo přidat. Spustit ji lze z nabídky aplikací pod názvem Nad hřebeny. Podrobnosti jsou v souboru $PROTOKOL";;
esac
}
main "$@"; exit
