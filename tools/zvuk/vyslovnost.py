"""Kontrola české výslovnosti: jsou dlouhé samohlásky dlouhé a nejsou useknuté konce slov?
Rozpoznávač hlásek (wav2vec2-lv-60-espeak-cv-ft, Apache 2.0) se přiloží k výslovnosti podle espeak-ng (součást balíčku piper-tts)."""
import os, re, warnings
import numpy as np
warnings.filterwarnings("ignore")
C = os.environ.get("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")) + "/fonemy"; _m = None
def _nacti():
    global _m, V, E, torch
    if _m is None:
        import json, torch; from transformers import Wav2Vec2FeatureExtractor, Wav2Vec2ForCTC; from piper.phonemize_espeak import EspeakPhonemizer
        torch.set_num_threads(int(os.environ.get("ZVUK_VLAKNA", "3"))); V = json.load(open(C + "/vocab.json")); _m = Wav2Vec2FeatureExtractor.from_pretrained(C), Wav2Vec2ForCTC.from_pretrained(C).eval(); E = EspeakPhonemizer()
    return _m
def _ctc(x, sr):
    import librosa; fe, M = _nacti(); y = librosa.resample(x.astype(np.float32), orig_sr=sr, target_sr=16000)
    with torch.no_grad(): return torch.log_softmax(M(fe(y, sampling_rate=16000, return_tensors="pt").input_values).logits[0], -1).numpy(), len(y)/16000
TR={"a":["a","ɑ","ɐ","ʌ"],"e":["e","ɛ"],"i":["i","ɪ"],"o":["o","ɔ"],"u":["u","ʊ"],"aː":["aː","ɑː"],"eː":["eː","ɛː"],"iː":["iː","ɪː"],"oː":["oː","ɔː"],"uː":["uː","ʊː"],"h":["h","ɦ"],"ɡ":["ɡ","g"],"ʦ":["ts"],"ʧ":["tʃ"],"ř":["r̝","ʒ","r"],"c":["c","tʲ","t"],"ɟ":["ɟ","dʲ","d"],"ɲ":["ɲ","nʲ","n"],"x":["x","h"],"r":["r","ɾ"],"ʊ":["ʊ","u","w"],"ŋ":["ŋ","n"],"v":["v","f"],"z":["z","s"],"ʒ":["ʒ","ʃ"],"d":["d","t"],"b":["b","p"]}
def tr(p): q = [V[k] for k in TR.get(p, [p]) if k in V]; return q or [V.get(p[0], V.get("<unk>", 3))]
def _hlasky(text):
    out = []
    for veta in E.phonemize("cs", text):
        for w in "".join(veta).replace("ˈ", "").replace("ˌ", "").split():
            w = w.replace("t\u0361s", "ʦ").replace("t\u0361ʃ", "ʧ").replace("\u0361", "").replace("r̝", "ř").replace("ɹ̝", "ř").replace("ts", "ʦ").replace("tʃ", "ʧ"); q = []
            for ch in w:
                if ch == "ː" and q: q[-1] += "ː"
                elif ch.isalpha(): q.append(ch)
            if q: out.append(q)
    return out
def slova(text):
    """Hlásky po slovech textu [(pořadí slova v textu, [hlásky])]. espeak spojuje předložku s dalším slovem, proto se skupiny znovu přiřadí ke slovům."""
    _nacti(); W = [(i, w) for i, w in enumerate(re.findall(r"\S+", text)) if re.search(r"\w", w)]; G = _hlasky(text); S = [sum(map(len, _hlasky(re.sub(r"[^\w]", "", w)))) or 1 for _, w in W]
    n, m = len(G), len(W); D = np.full((n + 1, m + 1), 1e9); Z = np.zeros((n + 1, m + 1), int); D[0, 0] = 0
    for i in range(n):
        for j in range(m):
            for k in range(0, 4):
                if j + k <= m and D[i, j] < 1e9:
                    c = D[i, j] + (abs(len(G[i]) - sum(S[j:j+k])) + .1*abs(k - 1) if k else len(G[i]) + 1)
                    if c < D[i+1, j+k]: D[i+1, j+k] = c; Z[i+1, j+k] = k
    j = m if D[n, m] < 1e9 else int(np.argmin(D[n])); o = []
    for i in range(n, 0, -1):
        k = Z[i, j]; q = G[i-1]; casti = []; z = 0
        for h in range(j - k, j): e = len(q) if h == j - 1 else min(len(q), z + S[h]); casti.append((W[h][0], q[z:e])); z = e
        if not k: casti = [(W[max(0, j-1)][0], q)]
        o = [c for c in casti if c[1]] + o; j -= k
    # ʲ není samostatná hláska a druhou půlku dvojhlásky (ou, ej) rozpoznávač neslyší ani u rodilých mluvčích
    return [(w, [p for k, p in enumerate(q) if p != "ʲ" and not (p in "ʊɪ" and k and q[k-1][0] in "aeiou")]) for w, q in o]
KR="aeiou"
def rozbor(x, sr, text):
    L,T=_ctc(x, sr); W=slova(text); P=[(p,i,j==len(w)-1) for i,w in W for j,p in enumerate(w)]
    # Viterbi: stavy blank/foném; délka samohlásky se do zarovnání neplete (součet krátké i dlouhé)
    lp=np.exp(L); bl=lp[:,0 if "<pad>" not in V else V["<pad>"]]; n=len(P); K=2*n+1; F=len(L); em=np.zeros((F,K)); 
    for k,(p,_,_) in enumerate(P):
        z=p[0]; ids=set(tr(p))|(set(tr(z))|set(tr(z+"ː")) if z in KR else set()); em[:,2*k+1]=lp[:,list(ids)].sum(1)
    em[:,0::2]=bl[:,None]; em=np.log(em+1e-7); D=np.full((F,K),-1e9); B=np.zeros((F,K),int); D[0,0]=em[0,0]; D[0,1]=em[0,1]
    for t in range(1,F):
        for d in (0,1,2):
            c=np.full(K,-1e9); c[d:]=D[t-1,:K-d]; 
            if d==2: c[0::2]=-1e9
            m=c>D[t]; D[t][m]=c[m]; B[t][m]=d
        D[t]+=em[t]
    k=K-1 if D[-1,K-1]>D[-1,K-2] else K-2; cesta=np.zeros(F,int)
    for t in range(F-1,-1,-1): cesta[t]=k; k-=B[t,k]
    st=[np.flatnonzero(cesta==2*k+1) for k in range(n)]; R=[]
    for k,(p,w,kon) in enumerate(P):
        i=st[k]; 
        if not len(i): R.append(None); continue
        pr=float(np.exp(em[i,2*k+1]).max()); z=p[0]; dl=None
        if z in KR: a=lp[i][:,tr(z+"ː")].sum(); b=lp[i][:,[q for q in tr(z)]].sum(); dl=float(a/(a+b+1e-9))
        nx=st[k+1][0] if k+1<n and len(st[k+1]) and P[k+1][1]==w else None; pv=st[k-1][-1] if k and len(st[k-1]) and P[k-1][1]==w else None
        R.append(dict(p=p,w=w,kon=kon,pr=pr,dl=dl,t=(i[0]+.5)*T/F,tr=(nx-pv)*T/F if nx is not None and pv is not None else None))
    return R
def znamka3(x, sr, text):
    """Průměr ze tří posunutých měření, jedno samo kolísá."""
    M = [znamka(np.pad(x, (int(a*sr), int(.12*sr))), sr, text) for a in (.05, .058, .087)]; return {k: float(np.mean([m[k] for m in M])) for k in M[0]}
def znamka(x, sr, text, R=None):
    """dlouhe / kratke = podíl správně dlouhých a krátkých samohlásek, pomer = kolikrát delší jsou dlouhé, konce = podíl slov s vysloveným koncem."""
    A = [r for r in (R or rozbor(x, sr, text)) if r]; D = [r for r in A if r["p"][0] in KR and "ː" in r["p"]]; K = [r for r in A if r["p"] in KR]; h = lambda X, k: [r[k] for r in X if r[k] is not None]
    pr = lambda q, n=1.: float(np.mean(q)) if len(q) else n
    # dlouhá samohláska platí, když ji tak slyší rozpoznávač, nebo když trvá aspoň 1,6krát déle než krátké
    delka = {id(r): n["t"] - r["t"] for r, n in zip(A, A[1:])}; kr = [delka[id(r)] for r in K if id(r) in delka and delka[id(r)] < .35]; mez = 1.6*max(.07, float(np.median(kr))) if len(kr) > 1 else .14
    a, b = h(D, "tr"), h(K, "tr"); return dict(dlouhe=pr([r["dl"] > .5 or delka.get(id(r), 1.) >= mez for r in D if r["dl"] is not None]), kratke=pr([v < .5 for v in h(K, "dl")]), pomer=float(np.median(a)/np.median(b)) if len(a) > 1 and len(b) > 1 else 1.5, konce=pr([r["pr"] > .3 for r in A if r["kon"]]), hlasky=pr([r["pr"] > .3 for r in A]))
def skore(x, sr, text, o, cer):
    """Známka hotové nahrávky (nižší = lepší), o = uložené tempo, nerovnost a rozsah."""
    import prednes; z = znamka3(x, sr, text); vz = prednes.stoupa(x, sr, text, rozbor(x, sr, text)); return dict(vzhuru=vz, dlouhe=round(z["dlouhe"], 2), konce=round(z["konce"], 2), znamka=round(2.2*(1 - z["dlouhe"]) + 1.5*(1 - z["kratke"]) + 3*(1 - z["konce"]) + 2*(1 - z["hlasky"]) + 4*cer + 1.2*vz + 1.5*max(0, o["nerovnost"] - .16) + .06*max(7 - o["rozsah"], o["rozsah"] - 13, 0), 3))
