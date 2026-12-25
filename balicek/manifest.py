#!/usr/bin/env python3
"""Popis verze pro aktualizace: verze.json se seznamem souborů a otisky jejich kusů.

Balíček .pck se dělí na hranicích uložených souborů, takže hra při aktualizaci stáhne jen změněné
části a zbytek vezme z nainstalované verze.  Použití: manifest.py SLOŽKA ČÍSLO OZNAČENÍ
"""
import hashlib, json, os, struct, sys

KUS = 4 << 20

def hranice(p):
    """Začátky a konce souborů uvnitř .pck; při neznámém formátu prázdné."""
    with open(p, "rb") as f:
        h = f.read(256)
        if h[:4] != b"GDPC": return []
        ver, = struct.unpack_from("<I", h, 4)
        flags, base = struct.unpack_from("<IQ", h, 20)
        if ver == 2: pos = 20 + 12 + 64
        elif ver in (3, 4): pos = struct.unpack_from("<Q", h, 32)[0]
        else: return []
        f.seek(pos)
        n, = struct.unpack("<I", f.read(4))
        out = {pos}
        for _ in range(n):
            l, = struct.unpack("<I", f.read(4)); f.read(l)
            o, s = struct.unpack("<QQ", f.read(16)); f.read(20)
            if flags & 2 or ver == 2: o += base
            out.update((o, o + s))
        return sorted(out)

def popis(d, jmeno, cislo):
    p = os.path.join(d, jmeno); size = os.path.getsize(p)
    rez = [0] + [x for x in (hranice(p) if jmeno.endswith(".pck") else []) if 0 < x < size] + [size]
    kusy = []; celek = hashlib.sha256()
    with open(p, "rb") as f:
        for a, b in zip(rez, rez[1:]):
            while a < b:
                blok = f.read(min(KUS, b - a)); a += len(blok)
                celek.update(blok); kusy.append([hashlib.md5(blok).hexdigest(), len(blok)])
    z, k = os.path.splitext(jmeno)
    return dict(jmeno=jmeno, zdroj=f"{z}-{cislo}{k}", velikost=size, sha256=celek.hexdigest(), kusy=kusy)

d, cislo, ozn = sys.argv[1], int(sys.argv[2]), sys.argv[3]
s = [popis(d, j, cislo) for j in sorted(os.listdir(d)) if j != "verze.json"]
with open(os.path.join(d, "verze.json"), "w") as f: json.dump(dict(cislo=cislo, id=ozn, soubory=s), f, separators=(",", ":"))
for x in s: print(f"{x['jmeno']}: {x['velikost']/1e6:.1f} MB, {len(x['kusy'])} kusů")
