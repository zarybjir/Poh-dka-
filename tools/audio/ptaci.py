"""Hejna ptáků: vzlet hejna, volání racků a kavek. Nahrávky z Freesoundu (fs.py d 616623 164474 166703 65290).
Spouští se po index_build.py. usage: python ptaci.py"""
import json
from dsp import *
from index_build import src
def usek(i, a, b, l, fi=.02, fo=.4): x = fs(i, True, a, b-a); return fade(loud(hp(x, 180), l), fi, fo)
def hp(x, f): X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1/SR); return np.fft.irfft(X/np.sqrt(1+(f/np.maximum(q, 1))**4), len(x))
SADA = {
 "ptaci_vzlet": ([(616623, 1.0, 5.2), (616623, 2.1, 6.2), (164474, 1.2, 3.2)], -19, 0),
 "racci": ([(166703, 0.0, 2.6), (166703, 2.6, 5.0), (166703, 5.0, 7.3)], -20, -2),
 "kavky": ([(65290, 7.2, 9.6), (65290, 9.4, 13.4), (65290, 20.0, 23.0)], -21, -2),
}
p = f"{ROOT}/index.json"; j = json.load(open(p)); I = j["sounds"] if "sounds" in j else j
for k, (us, l, db) in SADA.items():
    f, d = [], []
    for n, (i, a, b) in enumerate(us):
        x = usek(i, a, b, l); r = f"sfx/{k}_{n+1}.wav"; save(x, r); f.append(r); d.append(round(len(x)/SR, 2))
    cr = [src(i) for i in dict.fromkeys(u[0] for u in us)]
    I[k] = dict(files=f, type="sfx", loop=False, volume_db=db, durations=d, credits=cr)
    for c in cr:
        t = f'"{c["title"]}" – {c["author"]}, {c["license"]}, {c["source"]} (upraveno)'
        if t not in j["_credits"]: j["_credits"].append(t)
open(p, "w").write(json.dumps(j, ensure_ascii=False, indent=1))
print({k: I[k]["durations"] for k in SADA})
