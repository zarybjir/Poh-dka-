#!/usr/bin/env python3
"""České hlasy bez internetu a zdarma: game/audio/hlasy.json -> game/audio/hlasy/<id>.ogg
Použití:  python3 tools/zvuk/hlasy.py            vytvoří chybějící a změněné věty (lze kdykoli přerušit a pustit znovu)
          python3 tools/zvuk/hlasy.py ID...      zkusí uvedené věty namluvit lépe (jiný náhodný základ; horší pokus nic nepřepíše)
          --co         jen vypíše, co chybí       --kdo sova   jen věty dané postavy
          --smaz       odstraní zvuky vět, které už v hlasy.json nejsou
Mluví model OmniVoice podle vzoru každé postavy (hlasy/<vzor>.ogg, vznikly v obsazeni.py a nepatří žádnému skutečnému člověku).
Délku věty určuje počet slabik, takže tempo zůstává klidné. Z více pokusů vyhraje ten srozumitelný a s nejživější melodií.
Prostředí připraví tools/zvuk/priprava.sh. ZVUK_VLAKNA = počet vláken procesoru (2)."""
import json, os, sys
TMP = os.environ.setdefault("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); PY = f"{TMP}/omni/bin/python"
if os.path.exists(PY) and os.path.realpath(sys.prefix) != os.path.realpath(f"{TMP}/omni"): os.execv(PY, [PY, os.path.abspath(__file__)] + sys.argv[1:])
os.environ.setdefault("OMP_WAIT_POLICY", "PASSIVE"); os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")   # na vytíženém stroji nečekat naprázdno
import re, time, warnings
warnings.filterwarnings("ignore"); os.environ.setdefault("HF_HUB_OFFLINE", "1"); os.environ.setdefault("TQDM_DISABLE", "1")
if not os.path.exists(PY): sys.exit("Nejdřív spusťte: bash tools/zvuk/priprava.sh")
from dsp import *
from postavy import CASTI, otisk, postava, vyslov
from melodie import mereni, slabik
import librosa
KROKU = 20; VL = int(os.environ.get("ZVUK_VLAKNA", "2")); ZDE = os.path.dirname(os.path.abspath(__file__)); VEN = f"{AUDIO}/hlasy"; T = f"{TMP}/tts"

# --- model řeči ---
_m = None; _v = {}
def model():
    global _m
    if _m is None:
        import torch; torch.set_num_threads(VL); from omnivoice import OmniVoice
        _m = OmniVoice.from_pretrained(f"{TMP}/omni-model", device_map="cpu", dtype=torch.bfloat16)      # poloviční přesnost: procesory s AMX jsou s ní mnohem rychlejší
    return _m
def vzor(n):
    if n not in _v: import torch; x, sr = sf.read(f"{ZDE}/hlasy/{n}.ogg"); _v[n] = model().create_voice_clone_prompt(ref_audio=(torch.tensor(x, dtype=torch.float32)[None], sr), ref_text=json.load(open(f"{ZDE}/hlasy/vzory.json"))[n]["text"])
    return _v[n]
def delka(text, tempo):
    """Kolik sekund má věta trvat: slabiky podle tempa, nádech za větou a krátká zastávka za čárkou."""
    s = slabik(text); u = len(re.findall(r"[.!?…]+ ", text)); c = len(re.findall(r"[,:;–-] ", text)); return max(.55, s/tempo*(1 + .9/max(s, 3)) + .34*u + .13*c)
def rec(P, text, seed):
    import torch; torch.manual_seed(seed); np.random.seed(seed)
    x = np.asarray(model().generate(text=text, language="cs", voice_clone_prompt=vzor(P["vzor"]), duration=delka(text, P["tempo"])*P["pasek"] + .2, num_step=KROKU)[0], float)
    return librosa.resample(x, orig_sr=24000, target_sr=SR)

# --- kontrola rozpoznáním řeči ---
_w = _u = None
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
def prirozenost(x):
    """Odhad přirozenosti UTMOS (1-5), pokud je model stažený."""
    global _u
    if not os.path.exists(f"{T}/utmos.onnx"): return 0.
    if _u is None:
        import onnxruntime as ort; o = ort.SessionOptions(); o.intra_op_num_threads = VL; _u = ort.InferenceSession(f"{T}/utmos.onnx", o, providers=["CPUExecutionProvider"])
    return float(_u.run(None, {"wave": librosa.resample(x.astype(np.float32), orig_sr=SR, target_sr=16000)[None]})[0].ravel()[0])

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
def vytvor(i, h, posun=0, stare=None):
    P = postava(h["kdo"], i); text = re.sub(r"\s+", " ", h["text"]).strip(); mluv = vyslov(CASTI.get(i, text)); kand = []; dlouha = slabik(mluv) > 12
    for k in range(5):
        x = uprav(rec(P, mluv, 1 + k + posun + sum(map(ord, i))), P); t, lp = slyset(x); c = min(chybovost(mluv, t), chybovost(text, t)) + .5*(np.abs(x).max() < .01); m = prirozenost(x); r = mereni(x, SR, mluv)
        kand.append((3*c - .12*m - .035*min(r["rozsah"], 16) - .01*min(r["pohyb"], 30) - .8*max(lp, -1) + .2*max(0, r["celkem"]-4.9), c, t, m, r, x))
        povedene = [q for q in kand if q[1] <= (.05 if dlouha else .12) and q[4]["rozsah"] > (7 if dlouha else 4.5) and q[4]["celkem"] < 5]   # srozumitelné, živé a klidné
        if len(povedene) >= P.get("pokusy", 1) + (posun > 0): break
    s, c, t, m, r, x = min(kand, key=lambda q: q[0])
    if stare and s >= stare.get("body", 9): return stare   # nové pokusy nejsou lepší, zůstává původní zvuk
    if P.get("bubliny"): x = bubliny(x, len(mluv))
    x = nabeh(x); x = hlasitost(x - x.mean(), -18, -1.5); uloz(x, f"hlasy/{i}.ogg", 3)
    return dict(hash=otisk_vety(i, h), body=round(s, 3), cer=round(c, 3), mos=round(m, 2), tempo=round(float(r["celkem"]), 1), rozsah=round(r["rozsah"], 1), delka=round(len(x)/SR, 2), pokusu=len(kand), **({"slyset": t} if c > .05 else {}))

if __name__ == "__main__":
    a = sys.argv[1:]; os.makedirs(VEN, exist_ok=True); H = json.load(open(f"{AUDIO}/hlasy.json")); C = f"{VEN}/_hash.json"; O = json.load(open(C)) if os.path.exists(C) else {}
    kdo = a[a.index("--kdo")+1] if "--kdo" in a else None; ids = [q for q in a if not q.startswith("--") and q != kdo]; nezname = [q for q in ids if q not in H]
    if nezname: sys.exit(f"Neznámé id: {nezname}")
    ma = lambda i: os.path.exists(f"{VEN}/{i}.ogg") and O.get(i, {}).get("hash") == otisk_vety(i, H[i])
    prace = [i for i in ids or H if (ids or not ma(i)) and (not kdo or H[i]["kdo"] == kdo)]
    prace.sort(key=lambda i: 0 if H[i]["kdo"] == "jiskra" or i.startswith(("uvod", "zaver")) else 1)   # nápovědy a příběh první
    navic = [p[:-4] for p in os.listdir(VEN) if p.endswith(".ogg") and p[:-4] not in H]
    if "--smaz" in a:
        for q in navic: [os.remove(f) for f in (f"{VEN}/{q}.ogg", f"{VEN}/{q}.ogg.import") if os.path.exists(f)]
        O = {k: v for k, v in O.items() if k in H}; json.dump(O, open(C, "w"), ensure_ascii=False, indent=0, sort_keys=True); print("smazáno:", *navic)
    elif navic: print("zvuky bez textu (--smaz je odstraní):", *navic)
    print(f"{len(prace)} z {len(H)} vět k vytvoření")
    if "--co" in a: print(*prace); sys.exit()
    t0 = time.time(); D = 0
    for n_, i in enumerate(prace, 1):
        t1 = time.time(); r = vytvor(i, H[i], 100*(1+O.get(i, {}).get("posun", 0)) if i in ids else 0, O.get(i) if i in ids and ma(i) else None)
        r = dict(r)
        if i in ids: r["posun"] = O.get(i, {}).get("posun", 0) + 1
        O = {**(json.load(open(C)) if os.path.exists(C) else {}), i: r}; json.dump(O, open(C + ".part", "w"), ensure_ascii=False, indent=0, sort_keys=True); os.replace(C + ".part", C); D += r["delka"]
        print(f"{n_}/{len(prace)} {i:24} {H[i]['kdo']:9} {r['delka']:5.1f} s  chybovost {r['cer']:.2f}  MOS {r['mos']:.1f}  tempo {r['tempo']}  melodie {r['rozsah']}  pokusů {r['pokusu']}  {time.time()-t1:3.0f} s  {('slyšet: ' + r['slyset']) if 'slyset' in r else ''}", flush=True)
    if prace: print(f"hotovo: {D/60:.1f} min řeči za {(time.time()-t0)/60:.1f} min")
