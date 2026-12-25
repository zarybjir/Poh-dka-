#!/usr/bin/env python3
"""České hlasy bez internetu a zdarma: game/audio/hlasy.json -> game/audio/hlasy/<id>.ogg
Použití:  python3 tools/zvuk/hlasy.py            vytvoří chybějící a změněné věty (lze kdykoli přerušit a pustit znovu)
          python3 tools/zvuk/hlasy.py ID...      zkusí uvedené věty namluvit lépe (jiný náhodný základ; horší pokus nic nepřepíše)
          --co         jen vypíše, co chybí       --kdo sova   jen věty dané postavy
          --smaz       odstraní zvuky vět, které už v hlasy.json nejsou
Mluví model MOSS-TTS (moss.py) podle vzoru každé postavy (hlasy/<vzor>.npy, vznikly v obsazeni.py a nepatří žádnému skutečnému člověku).
Délku věty určuje počet slabik, takže tempo zůstává klidné. Z více pokusů vyhraje ten srozumitelný a s nejživější melodií.
Prostředí připraví tools/zvuk/priprava.sh. ZVUK_VLAKNA = počet vláken procesoru (2)."""
import json, os, sys
TMP = os.environ.setdefault("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); PY = f"{TMP}/moss/bin/python"
if os.path.exists(PY) and os.path.realpath(sys.prefix) != os.path.realpath(f"{TMP}/moss"): os.execv(PY, [PY, os.path.abspath(__file__)] + sys.argv[1:])
os.environ.setdefault("OMP_WAIT_POLICY", "PASSIVE"); os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")   # na vytíženém stroji nečekat naprázdno
import re, subprocess, time, warnings
warnings.filterwarnings("ignore"); os.environ.setdefault("HF_HUB_OFFLINE", "1"); os.environ.setdefault("TQDM_DISABLE", "1")
if not os.path.exists(PY): sys.exit("Nejdřív spusťte: bash tools/zvuk/priprava.sh")
from dsp import *
from postavy import CASTI, otisk, postava, vyslov
from melodie import mereni, slabik
import librosa
VL = int(os.environ.get("ZVUK_VLAKNA", "2")); ZDE = os.path.dirname(os.path.abspath(__file__)); VEN = f"{AUDIO}/hlasy"; T = f"{TMP}/tts"

# --- model řeči ---
def moss(*a):
    """Pustí model v samostatném procesu (moss.py), aby se po práci uvolnila paměť."""
    r = subprocess.run([PY, f"{ZDE}/moss.py", *a], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, stdin=subprocess.DEVNULL)
    if r.returncode: sys.exit("moss.py: " + r.stdout[-1500:])
def delka(text, tempo):
    """Kolik sekund má věta trvat: slabiky podle tempa, nádech za větou a krátká zastávka za čárkou."""
    s = slabik(text); u = len(re.findall(r"[.!?…]+ ", text)); c = len(re.findall(r"[,:;–-] ", text)); return max(.55, s/tempo*(1 + .9/max(s, 3)) + .34*u + .13*c)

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
def posud(i, h, f):
    """Upraví a oboduje jeden pokus. Nižší body = lepší."""
    P = postava(h["kdo"], i); text = re.sub(r"\s+", " ", h["text"]).strip(); mluv = rec_text(i, h); dlouha = slabik(mluv) > 12; x, sr = sf.read(f)
    if len(x) < .3*sr or np.abs(x).max() < .01: return None
    x = uprav(librosa.resample(x, orig_sr=sr, target_sr=SR), P); t, lp = slyset(x); c = min(chybovost(mluv, t), chybovost(text, t)); m = prirozenost(x); r = mereni(x, SR, mluv); tempo = float(r["celkem"])
    body = 3*c - .15*m - .035*min(r["rozsah"], 16) - .01*min(r["pohyb"], 30) - .8*max(lp, -1) + .2*max(0, tempo-4.9) + .25*max(0, 2.6-tempo)
    dobre = c <= (.05 if dlouha else .12) and r["rozsah"] > (7 if dlouha else 4.5) and 2.4 < tempo < 5.2   # srozumitelné, živé a klidné
    return dict(body=round(body, 3), cer=round(c, 3), mos=round(m, 2), tempo=round(tempo, 1), rozsah=round(r["rozsah"], 1), **({"slyset": t} if c > .05 else {})), dobre, x
def rec_text(i, h): return vyslov(CASTI.get(i, re.sub(r"\s+", " ", h["text"]).strip()))
def zadani(i, h, seed):
    P = postava(h["kdo"], i); t = rec_text(i, h); return dict(soubor=f"{TMP}/vety/{i}__{seed}.npy", text=t, vzor=f"{ZDE}/hlasy/{P['vzor']}.npy", delka=round(delka(t, P["tempo"])*P["pasek"] + .3, 2), seed=seed)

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
    t0 = time.time(); os.makedirs(f"{TMP}/vety", exist_ok=True); PO = 42; hotovo = 0
    for z in range(0, len(prace), PO):                       # po částech, aby šlo práci kdykoli přerušit
        cast = prace[z:z+PO]; zbyva = {i: postava(H[i]["kdo"], i).get("pokusy", 1) + (i in ids) for i in cast}; nej = {i: O[i] for i in cast if i in ids and ma(i) and "body" in O.get(i, {})}; pocet = dict.fromkeys(cast, 0)
        for kolo in range(4):
            Z = [zadani(i, H[i], 1 + kolo + 10*O.get(i, {}).get("posun", 0) + sum(map(ord, i))) for i in cast if zbyva[i] > 0]
            if not Z: break
            json.dump(Z, open(f"{TMP}/vety/_zadani.json", "w")); moss("generuj", f"{TMP}/vety/_zadani.json"); moss("rozbal", *[q["soubor"] for q in Z])
            for q in Z:
                i = os.path.basename(q["soubor"]).split("__")[0]; v = posud(i, H[i], q["soubor"][:-3] + "wav"); [os.remove(q["soubor"][:-3] + p) for p in ("npy", "wav")]; pocet[i] += 1
                if v is None: continue
                r, dobre, x = v; zbyva[i] -= dobre
                if i in nej and nej[i]["body"] <= r["body"]: continue
                x = bubliny(x, len(H[i]["text"])) if postava(H[i]["kdo"], i).get("bubliny") else x; x = nabeh(x); x = hlasitost(x - x.mean(), -18, -1.5); uloz(x, f"hlasy/{i}.ogg", 3); nej[i] = dict(hash=otisk_vety(i, H[i]), delka=round(len(x)/SR, 2), **r)
        for i in cast:
            if i not in nej: print("NEPOVEDLO SE:", i); continue
            nej[i]["pokusu"] = pocet[i]; nej[i].update({"posun": O.get(i, {}).get("posun", 0) + 1} if i in ids else {}); r = nej[i]; hotovo += 1
            print(f"{hotovo}/{len(prace)} {i:22} {H[i]['kdo']:9} {r['delka']:5.1f} s  tempo {r['tempo']}  melodie {r['rozsah']:4}  chybovost {r['cer']:.2f}  přirozenost {r['mos']:.1f}  pokusů {r['pokusu']}  {('slyšet: ' + r['slyset']) if 'slyset' in r else ''}", flush=True)
        O = {**(json.load(open(C)) if os.path.exists(C) else {}), **nej}; json.dump(O, open(C + ".part", "w"), ensure_ascii=False, indent=0, sort_keys=True); os.replace(C + ".part", C)
    if prace: print(f"hotovo za {(time.time()-t0)/60:.0f} min")
