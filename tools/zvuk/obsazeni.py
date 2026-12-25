#!/usr/bin/env python3
"""Obsazení hlasů. Model si vymyslí hlasy jen podle popisu (věk, výška), nikoho skutečného nenapodobuje.
Použití: python3 tools/zvuk/obsazeni.py zkousky OD DO      namluví zkoušky do $ZVUK_TMP/obsazeni a změří je (lze přerušit)
         python3 tools/zvuk/obsazeni.py tabulka            srovná hotové zkoušky
         python3 tools/zvuk/obsazeni.py vyber postava=zkouska ...   uloží vybrané jako vzory do hlasy/"""
import json, os, sys, glob
TMP = os.environ.setdefault("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); PY = f"{TMP}/omni/bin/python"
if os.path.exists(PY) and os.path.realpath(sys.prefix) != os.path.realpath(f"{TMP}/omni"): os.execv(PY, [PY, os.path.abspath(__file__)] + sys.argv[1:])
import hlasy as H
from hlasy import np, sf, librosa, ZDE, SR
from melodie import mereni
D = f"{TMP}/obsazeni"; os.makedirs(D, exist_ok=True)
V = "Byly jednou tři děti. Žily v knize a visely na nitkách. A víte, co se stalo potom? Nitky se přetrhly!"
K = "Jé, podívej! Támhle něco svítí! Půjdeme tam spolu? Já se vůbec nebojím."
B = "No ne, kdopak to ke mně přišel? Pojď blíž, děvenko, něco ti povím."
ROLE = [("vyp", "male, middle-aged, low pitch", V), ("vyps", "male, elderly, moderate pitch", V), ("vypa", None, V), ("zena", "female, young adult, high pitch", K), ("divka", "female, child", K), ("kluk", "male, child", K),
        ("teen", "female, teenager, moderate pitch", K), ("autok", None, K), ("baba", "female, elderly, low pitch", B), ("deda", "male, elderly, very low pitch", B), ("skret", "male, teenager, high pitch", K), ("hlub", "male, middle-aged, very low pitch", B)]
def zmer(f):
    T = json.load(open(f[:-3] + "json"))["text"]; x, sr = sf.read(f); m = mereni(x, sr, T); y = librosa.resample(x, orig_sr=sr, target_sr=SR); t, lp = H.slyset(y)
    return dict(vyska=round(m["vyska"]), melodie=round(m["rozsah"], 1), tempo=round(float(m["celkem"]), 1), chyb=round(H.chybovost(T, t), 2), jistota=round(lp, 2), mos=round(H.prirozenost(y), 2), slyset=t)
if __name__ == "__main__":
    a = sys.argv[1:] or ["tabulka"]
    if a[0] == "zkousky":
        import torch
        for s in range(int(a[1]), int(a[2]) + 1):
            for n, popis, T in ROLE:
                f = f"{D}/{n}_{s}.wav"
                if os.path.exists(f): continue
                torch.manual_seed(s*7+3); np.random.seed(s); x = H.model().generate(text=T, language="cs", speed=.8, instruct=popis, num_step=24)[0]; json.dump(dict(text=T, popis=popis), open(f[:-3] + "json", "w"), ensure_ascii=False); sf.write(f, x, 24000); print(n, s, flush=True)
    elif a[0] == "vyber":
        C = f"{ZDE}/hlasy/vzory.json"; O = json.load(open(C)) if os.path.exists(C) else {}
        for q in a[1:]:
            k, z = q.split("="); x, sr = sf.read(f"{D}/{z}.wav"); x = H.orez(x) if hasattr(H, "orez") else x; sf.write(f"{ZDE}/hlasy/{k}.ogg", x/np.abs(x).max()*.8, sr); O[k] = dict(zkouska=z, **json.load(open(f"{D}/{z}.json")))
        json.dump(O, open(C, "w"), ensure_ascii=False, indent=1); print("vzory:", *O)
    if a[0] != "vyber":
        C = f"{D}/mereni.json"; O = json.load(open(C)) if os.path.exists(C) else {}
        for f in sorted(glob.glob(f"{D}/*.wav")):
            n = os.path.basename(f)[:-4]
            if n not in O: O[n] = zmer(f); json.dump(O, open(C, "w"), ensure_ascii=False)
        for n, m in sorted(O.items()): print(f"{n:9} výška {m['vyska']:4} Hz  melodie {m['melodie']:4}  tempo {m['tempo']:3}  chyb {m['chyb']:.2f}  jistota {m['jistota']:5.2f}  přirozenost {m['mos']:.2f}  {m['slyset'][:70] if m['chyb'] > .05 else ''}")
