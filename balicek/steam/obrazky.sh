#!/usr/bin/env bash
# Obrázky a ikona hry Nad hřebeny v knihovně Steamu.
#   curl -fsSL https://raw.githubusercontent.com/zarybjir/Poh-dka-/claude/stoic-pasteur-45gakj/balicek/steam/obrazky.sh | bash
# Hra už musí být v knihovně (přidá ji instalace.sh). Nepotřebuje práva správce. Opakované spuštění obrázky jen obnoví.
set -euo pipefail
steam_py() { cat <<'PY'
"""Uloží obrázky k zástupci hry v knihovně Steamu a nastaví mu ikonu.
Argumenty: SLOZKA_S_OBRAZKY SLOZKA_HRY   – výstupní kód 0 = hotovo, 1 = hra v knihovně není, 2 = Steam tu není, 3 = chybí jen ikona"""
import json, os, shutil, struct, subprocess, sys, time, zlib

obr, hra = (os.path.abspath(p) for p in sys.argv[1:3])
dom = os.path.expanduser("~")
CEKANI = float(os.environ.get("CEKANI", "15"))


def ucty():
    """Nastavení všech účtů; přes odkazy vede k téže složce víc cest."""
    o = {}
    for k in (".steam/steam", ".local/share/Steam", ".steam/root"):
        u = os.path.join(dom, k, "userdata")
        if os.path.isdir(u):
            for n in os.listdir(u):
                c = os.path.join(u, n, "config")
                if n.isdigit() and n != "0" and os.path.isdir(c):
                    o[os.path.realpath(c)] = 1
    return list(o)


def zaznamy(b):
    """Binární VDF: seznam her mimo Steam, u každé hodnoty i místo v souboru {klíč: (typ, hodnota, od, do)}"""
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
            od = i
            if t == 0:
                v, i = mapa(i)
            elif t == 1:
                v, i = text(i)
            elif t == 2:
                v, i = struct.unpack_from("<I", b, i)[0], i + 4
            elif t == 7:
                v, i = struct.unpack_from("<Q", b, i)[0], i + 8
            else:
                raise ValueError("neznámý typ %d" % t)
            m[k.lower()] = (t, v, od, i)
    try:
        m, i = mapa(0)
    except (IndexError, struct.error) as e:
        raise ValueError("neúplný soubor") from e
    if i != len(b) or list(m) != ["shortcuts"] or m["shortcuts"][0] != 0:
        raise ValueError("neznámá stavba")
    return [z[1] for z in m["shortcuts"][1].values() if z[0] == 0]


def nase(z):
    h = lambda k: z[k][1] if k in z and z[k][0] == 1 else ""
    return hra + os.sep in h("exe") + " " + h("launchoptions") or h("appname") == "Nad hřebeny"


def cislo(z):
    if "appid" in z and z["appid"][1]:
        return z["appid"][1]
    return zlib.crc32((z["exe"][1] + z["appname"][1]).encode()) | 0x80000000


def bezi():
    return subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "steam"], stdout=subprocess.DEVNULL).returncode == 0


def pockej(podminka, sekund):
    konec = time.time() + sekund
    while time.time() < konec and not podminka():
        time.sleep(0.5)
    return podminka()


def nastav_ikonu(cesta, ikona):
    b = open(cesta, "rb").read()
    zmeny = [z["icon"][2:4] for z in zaznamy(b) if nase(z) and "icon" in z and z["icon"][1] != ikona]
    for od, do in sorted(zmeny, reverse=True):
        b = b[:od] + ikona.encode() + b"\0" + b[do:]
    zaznamy(b)
    if zmeny:
        shutil.copy2(cesta, cesta + ".zaloha-nad-hrebeny")
        with open(cesta + ".tmp", "wb") as f:
            f.write(b)
            f.flush()
            os.fsync(f.fileno())
        os.replace(cesta + ".tmp", cesta)


def main():
    u = ucty()
    if not u:
        print("Steam tu není, nebo v něm zatím není přihlášený účet.")
        return 2
    ikona = os.path.join(hra, "ikona.png")
    if os.path.isdir(hra) and os.path.realpath(os.path.join(obr, "ikona.png")) != os.path.realpath(ikona):
        shutil.copyfile(os.path.join(obr, "ikona.png"), ikona)
    nalezeno, bez_ikony = 0, []
    for c in u:
        cesta = os.path.join(c, "shortcuts.vdf")
        if not os.path.isfile(cesta):
            continue
        try:
            zz = [z for z in zaznamy(open(cesta, "rb").read()) if nase(z)]
        except ValueError as e:
            print("Seznam her %s se nepodařilo přečíst: %s" % (cesta, e))
            continue
        mrizka = os.path.join(c, "grid")
        for z in zz:
            nalezeno += 1
            os.makedirs(mrizka, exist_ok=True)
            n = str(cislo(z))
            # starší obrázky jiného typu by měly přednost
            for k in ("p", "", "_hero", "_logo", "_icon"):
                for t in (".jpg", ".jpeg", ".png", ".webp", ".ico"):
                    if os.path.exists(os.path.join(mrizka, n + k + t)):
                        os.remove(os.path.join(mrizka, n + k + t))
            for soubor, k in (("plakat.png", "p"), ("sirka.png", ""), ("pozadi.png", "_hero"), ("napis.png", "_logo"), ("ikona.png", "_icon")):
                shutil.copyfile(os.path.join(obr, soubor), os.path.join(mrizka, n + k + ".png"))
            with open(os.path.join(mrizka, n + ".json"), "w") as f:
                json.dump({"nVersion": 1, "logoPosition": {"pinnedPosition": "BottomLeft", "nWidthPct": 42, "nHeightPct": 60}}, f)
            if "icon" in z and z["icon"][1] != ikona:
                bez_ikony.append(cesta)
    if not nalezeno:
        print("Hra Nad hřebeny v knihovně Steamu není.")
        return 1
    # seznam her drží Steam v paměti, ikonu jde zapsat jen do vypnutého; restart zároveň načte nové obrázky
    herni = "gamescope" in (os.environ.get("XDG_CURRENT_DESKTOP", "") + os.environ.get("XDG_SESSION_DESKTOP", "")).lower()
    bezel = bezi()
    if bezel:
        if herni or not shutil.which("steam"):
            return 3
        print("Steam se kvůli načtení obrázků na chvíli restartuje.", flush=True)
        try:
            subprocess.run(["steam", "-shutdown"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)
        except (OSError, subprocess.TimeoutExpired):
            pass
        if not pockej(lambda: not bezi(), CEKANI * 3):
            return 3
        time.sleep(2)
    try:
        for cesta in bez_ikony:
            nastav_ikonu(cesta, ikona)
    except (ValueError, OSError) as e:
        print("Ikonu se nepodařilo zapsat: %s" % e)
        return 3
    finally:
        if bezel:
            subprocess.Popen(["steam"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    return 0


sys.exit(main())
PY
}
main() {
ZDROJ="${ZDROJ:-https://raw.githubusercontent.com/zarybjir/Poh-dka-/claude/stoic-pasteur-45gakj/balicek/steam}"
CIL="${CIL:-$HOME/Games/nad-hrebeny}"
command -v python3 >/dev/null 2>&1 || { echo "CHYBA: chybí python3."; exit 1; }
SKRIPT="${BASH_SOURCE[0]:-}"; OBR=""; TMP=""
if [ -n "$SKRIPT" ] && [ -f "$SKRIPT" ] && [ -f "$(dirname "$SKRIPT")/plakat.png" ]; then OBR="$(cd "$(dirname "$SKRIPT")" && pwd)"
else
	TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT; OBR="$TMP"
	echo "Stahují se obrázky"
	for f in plakat sirka pozadi napis ikona; do
		curl -fsSL --retry 3 -o "$TMP/$f.png" "$ZDROJ/$f.png" || { echo "CHYBA: obrázek $f.png se nepodařilo stáhnout."; exit 1; }
	done
fi
V=0; python3 -I -c "$(steam_py)" "$OBR" "$CIL" </dev/null || V=$?
case "$V" in
	0) echo "HOTOVO. Obrázky a ikona hry Nad hřebeny jsou ve Steamu.";;
	1) echo "Nejdřív je potřeba hru přidat do Steamu instalačním skriptem."; exit 1;;
	3) echo "Obrázky jsou uložené a ukážou se po restartu Steamu. Ikona se nastaví po spuštění příkazu v režimu plochy.";;
	*) echo "Obrázky se do Steamu nepodařilo přidat."; exit 1;;
esac
}
main "$@"; exit
