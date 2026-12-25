#!/usr/bin/env python3
"""Obsazení hlasů. Model si hlasy vymyslí sám, bez předlohy skutečného člověka. Věk a pohlaví navodí jen to, co postava říká.
Použití: python3 tools/zvuk/obsazeni.py zkousky OD DO                namluví zkoušky do $ZVUK_TMP/obsazeni a změří je
         python3 tools/zvuk/obsazeni.py tabulka                      srovná hotové zkoušky
         python3 tools/zvuk/obsazeni.py vyber jmeno=zkouska[*1.2]... uloží vybrané jako vzory do hlasy/ (*1.2 = zmenší postavu: vyšší a menší hlas)"""
import json, os, subprocess, sys, glob
TMP = os.environ.setdefault("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); PY = f"{TMP}/moss/bin/python"
if os.path.exists(PY) and os.path.realpath(sys.prefix) != os.path.realpath(f"{TMP}/moss"): os.execv(PY, [PY, os.path.abspath(__file__)] + sys.argv[1:])
import hlasy as H
from hlasy import np, sf, librosa, ZDE, SR
from melodie import mereni, slabik
D = f"{TMP}/obsazeni"; os.makedirs(D, exist_ok=True)
ROLE = dict(vyp="Byly jednou tři děti. Žily v knize a visely na nitkách. A víte, co se stalo potom? Nitky se přetrhly!",
 deda="No ne, kdopak to ke mně přišel? Pojď blíž, chlapče. Jsem starý děd a pamatuju ještě vašeho pradědečka.",
 baba="No ne, kdopak to ke mně přišel? Pojď blíž, děvenko. Jsem stará babička a napekla jsem ti perníčky.",
 zena="Jé, podívej! Já jsem Jiskra. Celou noc jsem tu svítila sama. Tak ráda jsem, že jsi přišel!",
 princ="Ach, konečně někdo přišel! Byla jsem tu tak sama. Já jsem princezna a ztratila jsem svou korunku.",
 divka="Mami, mami, podívej! Našla jsem kouzelný štětec! Já bych chtěla nakreslit koníka. Můžu, mami?",
 kluk="Tati, tati, pojď se podívat! Já jsem tam viděl draka! A vůbec jsem se nebál. Opravdu, tati!")
def zmer(f):
    T = json.load(open(f[:-3] + "json"))["text"]; x, sr = sf.read(f); m = mereni(x, sr, T); y = librosa.resample(x, orig_sr=sr, target_sr=SR); t, lp = H.slyset(y)
    return dict(vyska=round(m["vyska"]), melodie=round(m["rozsah"], 1), pohyb=round(m["pohyb"]), tempo=round(float(m["celkem"]), 1), chyb=round(H.chybovost(T, t), 2), jistota=round(lp, 2), mos=round(H.prirozenost(y), 2), slyset=t)
if __name__ == "__main__":
    a = sys.argv[1:] or ["tabulka"]
    if a[0] == "zkousky":
        Z = [dict(soubor=f"{D}/{n}_{s}.npy", text=T, delka=round(H.delka(T, 4.3), 1), seed=s*31) for s in range(int(a[1]), int(a[2]) + 1) for n, T in ROLE.items() if not os.path.exists(f"{D}/{n}_{s}.npy")]
        for z in Z: json.dump(dict(text=z["text"]), open(z["soubor"][:-3] + "json", "w"), ensure_ascii=False)
        json.dump(Z, open(f"{D}/_zadani.json", "w")); H.moss("generuj", f"{D}/_zadani.json"); H.moss("rozbal", *[f for f in glob.glob(f"{D}/*.npy") if not os.path.exists(f[:-3] + "wav")])
    elif a[0] == "vyber":
        C = f"{ZDE}/hlasy/vzory.json"; os.makedirs(f"{ZDE}/hlasy", exist_ok=True); O = json.load(open(C)) if os.path.exists(C) else {}; W = []
        for q in a[1:]:
            k, z = q.split("="); z, _, r = z.partition("*"); x, sr = sf.read(f"{D}/{z}.wav"); x = librosa.effects.trim(x, top_db=40)[0]
            f = f"{D}/_vzor_{k}.wav"; r = float(r or 1); sf.write(f + ".tmp.wav", x/np.abs(x).max()*.8, sr); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f + ".tmp.wav", "-af", f"asetrate={sr*r:.0f},aresample={sr},atempo={1/r:.4f}", f], check=True); os.remove(f + ".tmp.wav"); W.append(f); O[k] = dict(zkouska=z, zmenseni=r, **json.load(open(f"{D}/{z}.json")))
        H.moss("zakoduj", *W); [os.replace(f[:-3] + "npy", f"{ZDE}/hlasy/{os.path.basename(f)[6:-4]}.npy") for f in W]; json.dump(O, open(C, "w"), ensure_ascii=False, indent=1); print("vzory:", *O)
    if a[0] != "vyber":
        C = f"{D}/mereni.json"; O = json.load(open(C)) if os.path.exists(C) else {}
        for f in sorted(glob.glob(f"{D}/[a-z]*.wav")):
            n = os.path.basename(f)[:-4]
            if n not in O: O[n] = zmer(f); json.dump(O, open(C, "w"), ensure_ascii=False)
        for n, m in sorted(O.items()): print(f"{n:9} výška {m['vyska']:4} Hz  melodie {m['melodie']:4} pohyb {m['pohyb']:3}  tempo {m['tempo']:3}  chyb {m['chyb']:.2f}  jistota {m['jistota']:5.2f}  přirozenost {m['mos']:.2f}  {m['slyset'][:70] if m['chyb'] > .05 else ''}")
