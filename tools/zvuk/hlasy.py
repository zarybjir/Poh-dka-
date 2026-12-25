#!/usr/bin/env python3
"""České hlasy bez internetu a zdarma: game/audio/hlasy.json -> game/audio/hlasy/<id>.ogg
Použití:  python3 tools/zvuk/hlasy.py            vytvoří chybějící a změněné věty (lze kdykoli přerušit a pustit znovu)
          python3 tools/zvuk/hlasy.py ID...      zkusí uvedené věty namluvit lépe (jiný náhodný základ; horší pokus nic nepřepíše)
          --co         jen vypíše, co chybí       --kdo sova   jen věty dané postavy
          --slabe 60   znovu namluví 60 nejslabších vět a vymění jen ty, které vyjdou lépe
          --smaz       odstraní zvuky vět, které už v hlasy.json nejsou
Mluví model Supertonic 3 (mluvci.py), každá postava je směs jeho přednastavených hlasů, takže nepatří žádnému skutečnému člověku.
Text se dělí na věty a každá se namluví víckrát. Vyhraje pokus s dlouhými samohláskami, celými konci slov, rovným tempem a správnou melodií konce (vyslovnost.py, prednes.py).
Prostředí připraví tools/zvuk/priprava.sh. ZVUK_VLAKNA = počet vláken procesoru (2)."""
import json, os, sys
TMP = os.environ.setdefault("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); PY = f"{TMP}/hlasy/bin/python"
if os.path.exists(PY) and os.path.realpath(sys.prefix) != os.path.realpath(f"{TMP}/hlasy"): os.execv(PY, [PY, os.path.abspath(__file__)] + sys.argv[1:])
os.environ.setdefault("OMP_WAIT_POLICY", "PASSIVE"); os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")   # na vytíženém stroji nečekat naprázdno
import re, subprocess, time, warnings
warnings.filterwarnings("ignore"); os.environ.setdefault("HF_HUB_OFFLINE", "1"); os.environ.setdefault("TQDM_DISABLE", "1")
if not os.path.exists(PY): sys.exit("Nejdřív spusťte: bash tools/zvuk/priprava.sh")
from dsp import *
from postavy import CASTI, otisk, postava, vyslov
import mluvci, prednes
from starec import zestarni
from vyslovnost import rozbor, skore, znamka
import librosa
VL = int(os.environ.get("ZVUK_VLAKNA", "2")); ZDE = os.path.dirname(os.path.abspath(__file__)); POKUSU = int(os.environ.get("ZVUK_POKUSU", "6")); VEN = f"{AUDIO}/hlasy"; T = f"{TMP}/tts"

# --- kontrola rozpoznáním řeči ---
_w = None
def zjednodus(s):
    s = re.sub(r"[^\w]", "", s.lower())
    for a, b in (("y", "i"), ("ý", "í"), ("ů", "ú"), ("mně", "mě"), ("dě", "ďe"), ("tě", "ťe"), ("ně", "ňe"), ("di", "ďi"), ("ti", "ťi"), ("ni", "ňi"), ("dí", "ďí"), ("tí", "ťí"), ("ní", "ňí")): s = s.replace(a, b)
    return s
def chybovost(a, b):
    a, b = zjednodus(a), zjednodus(b); p = list(range(len(b)+1))
    for i, x in enumerate(a, 1):
        q = [i]
        for j, y in enumerate(b, 1): q.append(min(p[j]+1, q[-1]+1, p[j-1]+(x != y)))
        p = q
    return p[-1]/max(1, len(a))
def slyset(x):
    global _w
    if _w is None: from faster_whisper import WhisperModel; _w = WhisperModel(f"{T}/whisper", device="cpu", compute_type="int8", cpu_threads=VL)
    y = librosa.resample(np.pad(x, (2000, 8000)).astype(np.float32), orig_sr=SR, target_sr=16000); s = list(_w.transcribe(y, language="cs", beam_size=4, temperature=0, condition_on_previous_text=False, max_new_tokens=100)[0])
    return " ".join(q.text.strip() for q in s), float(np.mean([q.avg_logprob for q in s])) if s else -9.

# --- úpravy zvuku ---
def uprav(x, P):
    x = bp(orez(x, -42, .02), 75 if P["pasek"] < 1 else 100, None)
    r = np.sqrt(np.convolve(x*x, np.ones(882)/882, "same")); tich = r < r.max()*db(-38)   # pauzy uvnitř věty nejvýš 0,8 s
    i = 0; useky = []; k = 0
    while i < len(x):
        j = i
        while j < len(x) and tich[j] == tich[i]: j += 1
        if tich[i] and j-i > .8*SR: useky += [x[i:i+int(.4*SR)], x[j-int(.4*SR):j]]
        else: useky.append(x[i:j])
        i = j
    x = np.concatenate(useky)
    if P["pasek"] != 1: x = vyska(x, P["pasek"])
    x = eq(x, (60, -3), (130, 0), (300, -.5), (1000, 0), (3000, 1.5), (6000, 1), (9000, -1), (16000, -4))
    s = np.abs(S.sosfilt(S.butter(1, 12/(SR/2), output="sos"), np.abs(x))) + 1e-5; s0 = np.percentile(s, 85); x = x*np.minimum(1, (s0/s)**.35)   # lehké srovnání hlasitosti slov
    return okraje(np.pad(x, (int(.015*SR), int(.06*SR))), .008, .05)
def nabeh(x):
    """Zkrátí tichý nádech před první slabikou na 60 ms."""
    r = np.sqrt(np.convolve(x*x, np.ones(882)/882, "same")); i = np.flatnonzero(r > r.max()*db(-35)); return okraje(x[max(0, i[0]-int(.06*SR)):], .015, .0) if len(i) else x
def bubliny(x, seed):
    r = np.random.default_rng(seed); y = np.pad(x, (0, int(.25*SR))); a = np.abs(x).max()
    for i in range(3): n = int(.07*SR); t = np.linspace(0, 1, n); f = r.uniform(260, 520)*(1+.9*t); b = np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-5*t)*np.minimum(1, t*30); j = min(len(y)-n, len(x)-int(.05*SR)+int(i*.085*SR)); y[j:j+n] += b*a*.16
    return y

def otisk_vety(i, h): return otisk(h["kdo"], h["text"], i)
PAUZA = {"?": .50, "!": .42, "…": .55, ".": .44}
def rekni_vetu(v, P, n, seed):
    """Nejlepší z n pokusů o jednu větu: rychlost se dorovná na tempo postavy, konec věty dotvaruje PSOLA."""
    cil = P["tempo"]; p = P["pasek"]; r = .85*cil/4.6; K = []
    for k in range(n + 2):
        x = mluvci.rekni(v, P["styl"], float(np.clip(r/p, .45, 1.1)), seed*100 + k); x = vyska(x, p) if p != 1 else x; y, R, ch = prednes.srovnej_pauzy(x, SR, v, rozbor(x, SR, v))
        o = prednes.rozhodni(y, SR, v, R); z = znamka(y, SR, v, R); K.append((prednes.body(o, z, ch, v, cil), k, y, R, o, z))
        if k < 2: r = float(np.clip(r*(cil/max(o["tempo"], 2.))**.9, .5, 1.1))           # první dva pokusy hledají rychlost
        if k >= 3 and min(q[0] for q in K) < -.35: break
    b, _, y, R, o, z = min(K, key=lambda q: q[0]); y = prednes.zesil_konec(y, SR, R); y, zp = prednes.dotvar(y, SR, v, R, cil); return y, {**o, **z, "tempo": o["tempo"]/zp, "body": b}
def namluv(i, h, n, seed):
    P = postava(h["kdo"], i); t = vyslov(CASTI.get(i, re.sub(r"\s+", " ", h["text"]).strip())); D = []; M = []; cekam = 0.
    for k, v in enumerate(prednes.vety(t)):
        y, m = rekni_vetu(v, P, n, seed*31 + k); M.append(m); y = okraje(orez(y, -52, .02), .006, .05); y *= db(-20 - lufs(np.pad(y, (0, max(0, int(.5*SR) - len(y)))))); a, b = prednes.kraje(y, SR)
        if D: D.append(np.zeros(int(max(.02, cekam - a)*SR)))
        D.append(y); cekam = PAUZA.get(v.strip("\"“”) ")[-1], .4)*P.get("nadech", 1.) - b
    x = np.concatenate(D); x = uprav(x, {**P, "pasek": 1.}); return x, {k: float(np.mean([m[k] for m in M])) for k in ("tempo", "nerovnost", "rozsah", "dlouhe", "konce", "body")}, t

if __name__ == "__main__":
    a = sys.argv[1:]; os.makedirs(VEN, exist_ok=True); H = json.load(open(f"{AUDIO}/hlasy.json")); C = f"{VEN}/_hash.json"; O = json.load(open(C)) if os.path.exists(C) else {}
    kdo = a[a.index("--kdo")+1] if "--kdo" in a else None; ids = [q for q in a if not q.startswith("--") and q != kdo and not q.isdigit()]; nezname = [q for q in ids if q not in H]
    if nezname: sys.exit(f"Neznámé id: {nezname}")
    if "--slabe" in a:                                     # znovu N nejslabších vět, výměna jen za lepší
        kolik = int(a[a.index("--slabe")+1]); hot = [i for i in H if O.get(i, {}).get("hash") == otisk_vety(i, H[i])]; ids = sorted(hot, key=lambda i: -O[i].get("znamka", 0))[:kolik]; ids = ids[int(os.environ.get("ZVUK_CAST", "0"))::int(os.environ.get("ZVUK_CASTI", "1"))]
    ma = lambda i: os.path.exists(f"{VEN}/{i}.ogg") and O.get(i, {}).get("hash") == otisk_vety(i, H[i])
    prace = [i for i in ids or H if (ids or not ma(i)) and (not kdo or H[i]["kdo"] == kdo)]; prace.sort(key=lambda i: 0 if i.startswith(("uvod", "zaver")) else 1 if H[i]["kdo"] == "jiskra" else 2)
    navic = [p[:-4] for p in os.listdir(VEN) if p.endswith(".ogg") and p[:-4] not in H]
    if "--smaz" in a:
        for q in navic: [os.remove(f) for f in (f"{VEN}/{q}.ogg", f"{VEN}/{q}.ogg.import") if os.path.exists(f)]
        O = {k: v for k, v in O.items() if k in H}; json.dump(O, open(C, "w"), ensure_ascii=False, indent=0, sort_keys=True); print("smazáno:", *navic)
    elif navic: print("zvuky bez textu (--smaz je odstraní):", *navic)
    print(f"{len(prace)} z {len(H)} vět k vytvoření", flush=True)
    if "--co" in a: print(*prace); sys.exit()
    t0 = time.time()
    for c, i in enumerate(prace):
        nej = None
        for kolo in range(2):                              # druhé kolo jen když rozpoznávač nerozumí
            x, m, t = namluv(i, H[i], POKUSU, 1 + kolo + 3*(O.get(i, {}).get("posun", 0) + (i in ids)) + sum(map(ord, i))); s, _ = slyset(x); cer = min(chybovost(t, s), chybovost(H[i]["text"], s))
            if nej is None or cer < nej[1]: nej = (x, cer, m, s)
            if cer <= .08: break
        x, cer, m, s = nej; stary = O.get(i, {}); posun = {"posun": stary.get("posun", 0) + 1} if i in ids else {}
        t0_ = vyslov(H[i]["text"]); x = prednes.zkrat_mezery(x, SR, t0_); x = prednes.natahni(x, SR, prednes.dlouhe_samohlasky(rozbor(x, SR, t0_), SR, len(x))); sk = skore(x, SR, vyslov(H[i]["text"]), m, cer)
        if ids and ma(i) and stary.get("znamka", 99) <= sk["znamka"]:
            O = json.load(open(C)); O[i].update(posun); json.dump(O, open(C + f".{os.getpid()}", "w"), ensure_ascii=False, indent=0, sort_keys=True); os.replace(C + f".{os.getpid()}", C); print(f"{c+1}/{len(prace)} {i:20} zůstává původní ({stary['znamka']} proti {sk['znamka']})", flush=True); continue
        if postava(H[i]["kdo"], i).get("stari"): x = zestarni(x, SR, *postava(H[i]["kdo"], i)["stari"])
        x = bubliny(x, len(H[i]["text"])) if postava(H[i]["kdo"], i).get("bubliny") else x; x = hlasitost(nabeh(x) - x.mean(), -18, -1.5); uloz(x, f"hlasy/{i}.ogg", 4)
        O = json.load(open(C)) if os.path.exists(C) else {}; O[i] = dict(hash=otisk_vety(i, H[i]), delka=round(len(x)/SR, 2), cer=round(cer, 3), **{k: round(v, 2) for k, v in m.items()}, **posun); O[i].update(sk)
        json.dump(O, open(C + f".{os.getpid()}", "w"), ensure_ascii=False, indent=0, sort_keys=True); os.replace(C + f".{os.getpid()}", C)
        print(f"{c+1}/{len(prace)} {i:20} {H[i]['kdo']:9} {len(x)/SR:5.1f} s  tempo {m['tempo']:.1f}  nerovnost {m['nerovnost']:.2f}  melodie {m['rozsah']:4.1f}  dlouhé {m['dlouhe']:.2f}  konce {sk['konce']:.2f}  známka {sk['znamka']:.2f}  chybovost {cer:.2f} {'slyšet: ' + s if cer > .08 else ''}", flush=True)
    if prace: print(f"hotovo za {(time.time()-t0)/60:.0f} min")
