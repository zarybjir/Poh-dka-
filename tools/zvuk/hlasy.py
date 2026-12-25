#!/usr/bin/env python3
"""České hlasy bez internetu a zdarma: game/audio/hlasy.json -> game/audio/hlasy/<id>.ogg
Použití:  python3 tools/zvuk/hlasy.py            vytvoří chybějící a změněné věty (lze kdykoli přerušit a pustit znovu)
          python3 tools/zvuk/hlasy.py ID...      zkusí uvedené věty namluvit lépe (jiný náhodný základ; horší pokus nic nepřepíše)
          --co         jen vypíše, co chybí       --bez-kontroly   vynechá ověření rozpoznáním řeči (rychlejší)
          --kdo sova   jen věty dané postavy      --smaz           odstraní zvuky vět, které už v hlasy.json nejsou
Prostředí připraví tools/zvuk/priprava.sh (model ZONOS3-Mini, Whisper). ZVUK_VLAKNA = počet vláken procesoru (2)."""
import json, os, sys
TMP = os.environ.setdefault("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); PY = f"{TMP}/env/bin/python"
if os.path.exists(PY) and os.path.realpath(sys.prefix) != os.path.realpath(f"{TMP}/env"): os.execv(PY, [PY, os.path.abspath(__file__)] + sys.argv[1:])
os.environ.setdefault("OMP_WAIT_POLICY", "PASSIVE"); os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")   # na vytíženém stroji nečekat naprázdno
import atexit, base64, io, re, signal, socket, subprocess, time, urllib.error, urllib.request
if not os.path.exists(PY): sys.exit("Nejdřív spusťte: bash tools/zvuk/priprava.sh")
from dsp import *
from postavy import CASTI, otisk, postava, uprav_hlas, vyslov
import librosa
VL = int(os.environ.get("ZVUK_VLAKNA", "2")); ZDE = os.path.dirname(os.path.abspath(__file__)); VEN = f"{AUDIO}/hlasy"; T = f"{TMP}/tts"

# --- model řeči ---
_url = None
def server():
    global _url
    if _url: return _url
    with socket.socket() as s: s.bind(("127.0.0.1", 0)); port = s.getsockname()[1]
    m = f"{T}/m"; z = f"{T}/z3"; jadra = sorted(os.sched_getaffinity(0))[-VL:]; log = open(f"{T}/server.log", "w")
    p = subprocess.Popen(["nice", "-n", "5", "taskset", "-c", ",".join(map(str, jadra)), f"{z}/servers/ggml/build/zonos3-server", f"{m}/backbone-ptq.gguf", "--zac", f"{m}/zac-keep2.gguf", "--spk-encoder", f"{m}/spk-encoder.gguf", "--steer", f"{m}/steer.gguf",
        "--laci-heads", f"cs={z}/assets/laci_heads/zonos3_mini_heads_cs.json", "--batch", "2", "--zac-threads", "1", "--host", "127.0.0.1", "--port", str(port), "--studio-dir", f"{z}/studio/dist"], stdout=log, stderr=log)
    atexit.register(p.terminate); signal.signal(signal.SIGTERM, lambda *_: sys.exit(1)); u = f"http://127.0.0.1:{port}"
    for _ in range(240):
        if p.poll() is not None: sys.exit(f"Server řeči skončil, viz {T}/server.log")
        try: urllib.request.urlopen(u + "/v2/capabilities", timeout=5); _url = u; return u
        except OSError: time.sleep(1)
    sys.exit("Server řeči se nespustil")
def zaklad(j):
    """Otisk hlasu; slovník {jméno: podíl} smíchá více základů."""
    v = {j: 1.} if isinstance(j, str) else j; E = {k: np.load(f"{ZDE}/hlasy/{k}.npy") for k in v}; e = sum(p*E[k]/np.linalg.norm(E[k]) for k, p in v.items())
    e = e/np.linalg.norm(e)*np.mean([np.linalg.norm(q) for q in E.values()]); f = io.BytesIO(); np.save(f, e.astype(np.float32)); return base64.b64encode(f.getvalue()).decode()
def rec(P, text, seed):
    b = dict(text=text, language="cs", stream=False, format="wav", seed=seed, laci=True, speaker_mode="embedding", speaker_embedding_base64=zaklad(P["zaklad"]), controls=P["rizeni"])
    if P["tempo"]: b["condition_values"] = {"speaking_rate": P["tempo"]}
    r = urllib.request.Request(server() + "/v2/generate", json.dumps(b).encode(), {"Content-Type": "application/json"})
    try: x, sr = sf.read(io.BytesIO(urllib.request.urlopen(r, timeout=900).read()))
    except urllib.error.HTTPError as e: sys.exit(e.read().decode())
    assert sr == SR; return x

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
    r = np.sqrt(np.convolve(x*x, np.ones(882)/882, "same")); tich = r < r.max()*db(-38)   # pauzy uvnitř věty nejvýš 0,55 s
    i = 0; useky = []; k = 0
    while i < len(x):
        j = i
        while j < len(x) and tich[j] == tich[i]: j += 1
        if tich[i] and j-i > .55*SR: useky += [x[i:i+int(.275*SR)], x[j-int(.275*SR):j]]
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

def pul(t):
    """Rozdělí text na hranici vět nejblíž středu."""
    m = [q.end() for q in re.finditer(r"[.!?] ", t)]; j = min(m, key=lambda q: abs(q - len(t)/2)) if m else 0
    return [t[:j].strip(), t[j:].strip()] if j else [t]
def otisk_vety(i, h): return otisk(h["kdo"], h["text"], i)
def vytvor(i, h, posun=0, kontrola=True, stare=None):
    P = postava(h["kdo"], i); text = re.sub(r"\s+", " ", h["text"]).strip(); mluv = vyslov(text); kand = []; zn = len(re.sub(r"\W", "", mluv))
    for k in range(6 if kontrola else 1):
        casti = [] if i in CASTI else [mluv] if k < 3 and posun < 200 else pul(mluv)   # model občas spolkne konec: další pokusy mluví po částech
        x = np.concatenate([np.zeros(1)] + [uprav(rec(P, c, 1 + k + posun), P) for c in casti]); d = len(x)/SR
        if not kontrola: kand.append((0, 0, "", 0, x)); break
        if i in CASTI:
            q = [(uprav(rec(p2 := uprav_hlas(P, z), c, 1 + k + posun), p2), g, pz) for c, z, g, pz in CASTI[i]]
            q = [np.pad(orez(y, -40)*db(-20-hlas_max(y)+g), (0, int(pz*SR))) for y, g, pz in q]; x = okraje(np.concatenate(q), .004, .05); d = len(x)/SR
        t, lp = slyset(x); c = min(chybovost(mluv, t), chybovost(text, t)); c += .5*(np.abs(x).max() < .01); m = prirozenost(x); tempo = zn/max(d, .1); mimo = max(0, tempo-19)*.05 + max(0, 5.5-tempo)*.08*(zn > 8)
        kand.append((c + mimo - .06*m - .1*max(lp, -1), c, t, m, x))
        dobre = [q for q in kand if q[1] <= (.05 if zn > 25 else .12)]
        if len(dobre) >= max(P.get("pokusy", 1), 3 if posun else 1) and mimo < .1 or (k >= 3 and min(q[1] for q in kand) < .1): break
    s, c, t, m, x = min(kand, key=lambda q: q[0])
    if stare and s >= stare.get("body", stare["cer"] - .06*stare["mos"] + .02): return stare   # nové pokusy nejsou lepší, zůstává původní zvuk
    if P.get("bubliny"): x = bubliny(x, len(mluv))
    x = nabeh(x)
    x = hlasitost(x - x.mean(), -18, -1.5); uloz(x, f"hlasy/{i}.ogg", 3)
    return dict(hash=otisk_vety(i, h), body=round(s, 3), cer=round(c, 3), mos=round(m, 2), delka=round(len(x)/SR, 2), pokusu=len(kand), **({"slyset": t} if c > .05 else {}))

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
        t1 = time.time(); r = vytvor(i, H[i], 100*(1+O.get(i, {}).get("posun", 0)) if i in ids else 0, "--bez-kontroly" not in a, O.get(i) if i in ids and ma(i) else None)
        r = dict(r)
        if i in ids: r["posun"] = O.get(i, {}).get("posun", 0) + 1
        O = {**(json.load(open(C)) if os.path.exists(C) else {}), i: r}; json.dump(O, open(C + ".part", "w"), ensure_ascii=False, indent=0, sort_keys=True); os.replace(C + ".part", C); D += r["delka"]
        print(f"{n_}/{len(prace)} {i:24} {H[i]['kdo']:9} {r['delka']:5.1f} s  chybovost {r['cer']:.2f}  MOS {r['mos']:.1f}  pokusů {r['pokusu']}  {time.time()-t1:3.0f} s  {('slyšet: ' + r['slyset']) if 'slyset' in r else ''}", flush=True)
    if prace: print(f"hotovo: {D/60:.1f} min řeči za {(time.time()-t0)/60:.1f} min")
