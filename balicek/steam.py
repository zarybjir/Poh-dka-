"""Přidá hru do knihovny Steamu (hry mimo Steam) a ověří, že tam opravdu je.
steam.py SPOUSTEC ZASTUPCE IKONA   – výstupní kód 0 = hra je v knihovně, 1 = nepodařilo se, 2 = Steam tu není"""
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
        # Steam si seznam drží v paměti, zapsat se dá jen do vypnutého
        if os.environ.get("XDG_CURRENT_DESKTOP", "").lower() == "gamescope" or not shutil.which("steam"):
            return 1
        print("Steam se kvůli přidání hry na chvíli restartuje.", flush=True)
        spust("steam", "-shutdown")
        if not pockej(lambda: not bezi(), CEKANI * 3):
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
