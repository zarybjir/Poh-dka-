#!/usr/bin/env python3
"""Měření řeči: tempo (slabiky za sekundu bez pauz) a melodie (rozsah a pohyb základního tónu v půltónech).
Použití: python3 tools/zvuk/melodie.py [id...]   bez argumentů souhrn po postavách ze všech vět"""
import os, sys
TMP = os.environ.setdefault("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); PY = f"{TMP}/env/bin/python"
if __name__ == "__main__" and os.path.exists(PY) and os.path.realpath(sys.prefix) != os.path.realpath(f"{TMP}/env"): os.execv(PY, [PY, os.path.abspath(__file__)] + sys.argv[1:])
import json, re
import numpy as np, librosa
def slabik(t):
    t = t.lower(); n = len(re.findall(r"[aeiouyáéíóúůýě]", t)) - len(re.findall(r"ou|au|eu", t))
    return n + len(re.findall(r"(?<=[bcčdďfghjklmnňpqrřsštťvwxzž])[rl](?=[bcčdďfghjklmnňpqrřsštťvwxzž]|\b)", t))
def mereni(x, sr, text):
    """Vrátí: slabiky/s v řeči, slabiky/s i s pauzami, střední výška Hz, rozsah melodie (5.-95. percentil, půltóny), pohyb (půltóny za s)."""
    if x.ndim > 1: x = x.mean(-1)
    y = librosa.resample(x.astype(np.float32), orig_sr=sr, target_sr=16000); r = librosa.feature.rms(y=y, frame_length=512, hop_length=160)[0]; mluvi = r > r.max()*.04
    f, v, _ = librosa.pyin(y, fmin=70, fmax=600, sr=16000, frame_length=1024, hop_length=160); f = f[v & ~np.isnan(f)]
    s = slabik(text); T = max(.1, mluvi.sum()/100); i = np.flatnonzero(mluvi); C = max(.1, (i[-1]-i[0]+1)/100) if len(i) else .1
    if len(f) < 10: return dict(tempo=s/T, celkem=s/C, vyska=0, rozsah=0, pohyb=0)
    p = 12*np.log2(f/np.median(f)); d = np.abs(np.diff(p)); d = d[d < 1.5]
    return dict(tempo=s/T, celkem=s/C, vyska=float(np.median(f)), rozsah=float(np.percentile(p, 95)-np.percentile(p, 5)), pohyb=float(d.mean()*100) if len(d) else 0)
if __name__ == "__main__":
    import soundfile as sf
    A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/audio"); H = json.load(open(f"{A}/hlasy.json")); V = {}
    ids = sys.argv[1:] or [k for i, k in enumerate(H) if i % 3 == 0]
    for i in ids:
        if os.path.exists(f"{A}/hlasy/{i}.ogg"): x, sr = sf.read(f"{A}/hlasy/{i}.ogg"); m = mereni(x, sr, H[i]["text"]); V.setdefault(H[i]["kdo"], []).append(m); len(sys.argv) > 1 and print(i, {a: round(b, 1) for a, b in m.items()})
    for k, L in sorted(V.items()): print(f"{k:12} vět {len(L):3}  " + "  ".join(f"{q} {np.mean([m[q] for m in L]):6.1f}" for q in ("tempo", "celkem", "vyska", "rozsah", "pohyb")))
