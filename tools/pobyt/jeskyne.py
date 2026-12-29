"""Jeskyně pro pobyt na břehu: rozvrh sálů a chodeb, prostorové pole skály, síť s normálami a zastíněním, mřížka pro chůzi a místa pro hru.
usage: python jeskyne.py <krapnik|stola|led> <číslo> <výstup.zst> [náhled.png]     (numpy, scipy, scikit-image, zstandard)
Osy: y nahoru, vchod v počátku, chodba vede k +z. Soubor: délka po rozbalení (u32), pak zstd: délka hlavičky a nula (u32), hlavička JSON, díly sítě (vrcholy, normály, zastínění, indexy)
a mřížka chůze (volno po 2 cm, podlaha v m, výška stropu po 5 cm, cesta k východu po polích)."""
import sys, json, math, numpy as np, zstandard
from scipy import ndimage as nd
from skimage.measure import marching_cubes
DR, SEM, OUT = sys.argv[1], int(sys.argv[2]), sys.argv[3]; NAHLED = sys.argv[4] if len(sys.argv) > 4 else None
R = np.random.default_rng(SEM*97+{"krapnik": 1, "stola": 2, "led": 3}[DR]); G = .21; DUL = DR == "stola"
def u(a, b): return float(R.uniform(a, b))
def ss(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def hluk(P, f, s=0):
    q = P*f+17.3*s; i = np.floor(q).astype(np.int64); r = (q-i).astype(np.float32); r = r*r*(3-2*r); o = np.zeros(P.shape[0], np.float32)
    for c in range(8):
        d = np.array([(c >> k) & 1 for k in range(3)]); j = i+d
        h = (j[:, 0]*73856093 ^ j[:, 1]*19349663 ^ j[:, 2]*83492791) & 0x7FFFFFFF; h = (h*1103515245+12345) & 0x7FFFFFFF
        o += (h/0x3FFFFFFF-1).astype(np.float32)*np.prod(np.where(d, r, 1-r), axis=1)
    return o
# ---------------------------------------------------------------- rozvrh
def rozvrh():
    """hlavní cesta sálů, odbočky a skrytá komora; vrátí None, když se díly v půdorysu křížily"""
    S = []; T = []
    def volno(a, b, r, vyj):
        for t in np.linspace(0, 1, max(3, int(np.hypot(*(b-a))/1.5))):
            q = a+(b-a)*t
            for i, s in enumerate(S):
                if i not in vyj and np.hypot(q[0]-s["x"], q[1]-s["z"]) < max(s["rx"], s["rz"])+r+2.6: return False
            for k in T:
                if k["a"] in vyj or k["b"] in vyj:
                    # u společného sálu smějí být chodby blízko sebe
                    sp = [S[i] for i in vyj if i in (k["a"], k["b"])]
                    if sp and min(np.hypot(q[0]-s["x"], q[1]-s["z"]) for s in sp) < max(max(s["rx"], s["rz"]) for s in sp)+5: continue
                for p in k["p"]:
                    if np.hypot(q[0]-p[0], q[1]-p[2]) < r+4.6: return False
        return True
    def sal(x, z, y, r, H, typ): e = u(.82, 1.2); S.append(dict(x=x, z=z, y=y, rx=r*e, rz=r/e, H=H, typ=typ)); return len(S)-1
    def chodba(a, b, r, typ="chodba"):
        A = np.array([S[a]["x"], S[a]["y"], S[a]["z"]]); B = np.array([S[b]["x"], S[b]["y"], S[b]["z"]]); d = B-A; L = np.hypot(d[0], d[2]); n = np.array([-d[2], 0, d[0]])/L; am = (0. if DUL else u(1.0, 2.4))*(1 if R.random() < .5 else -1); f = u(1, 2)
        m = max(7, int(L/1.2)); P = []
        for i in range(m+1):
            t = i/m; P.append(A+d*np.array([t, ss(.15, .85, t), t])+n*am*math.sin(math.pi*t*f)*math.sin(math.pi*t))
        T.append(dict(a=a, b=b, r=r, p=P, typ=typ)); return len(T)-1
    def vetev(z, r, H, L, typ, rc, kurz=None, typ_ch="chodba", sp=(-.24, .05)):
        for _ in range(40):
            k = kurz+u(-.75, .75) if kurz is not None else u(0, 6.283); l = u(*L)+max(S[z]["rx"], S[z]["rz"])+r; dx, dz = math.sin(k)*l, math.cos(k)*l; x, zz = S[z]["x"]+dx, S[z]["z"]+dz
            if zz < 3 or not volno(np.array([S[z]["x"], S[z]["z"]]), np.array([x, zz]), max(rc, 1.5), (z,)): continue
            if any(np.hypot(x-s["x"], zz-s["z"]) < max(s["rx"], s["rz"])+r*1.2+3 for i, s in enumerate(S)): continue
            i = sal(x, zz, S[z]["y"]+l*u(*sp), r, H, typ); return i, chodba(z, i, rc, typ_ch), k
        return None
    rc = 1.25 if DUL else 1.55; k = 0.; sal(0, 0, 0, 1.6, 2.4, "vchod"); m = [0]
    for r, H, typ, L in [(u(4, 5), u(3.2, 4.2), "predsin", (4, 7)), (u(5.5, 7), u(4.5, 6), "zila", (7, 12)), (u(5, 6.5), u(4, 5.5), "zaval", (7, 13)), (u(6.5, 8.5), u(5, 7.5), "jezero", (7, 13)), (u(5, 6), u(4, 5), "rozcesti", (6, 11)), (u(9.5, 11.5), u(6.5, 9), "doupe", (9, 14)), (u(3.4, 4.2), u(3, 3.8), "poklad", (5, 8))]:
        q = vetev(m[-1], r, H, L, typ, rc, k*.75)
        if q is None: return None
        m.append(q[0]); k = q[2]
        if typ == "doupe": mriz = q[1]
    q = vetev(5, u(4, 5), u(3.2, 4), (6, 11), "klic", rc)
    if q is None: return None
    q = vetev(2, u(4.5, 5.5), u(3.5, 4.5), (6, 11), "hnizdo", rc)
    if q is None: return None
    q = vetev(4, u(3, 3.8), u(2.8, 3.6), (4, 7), "tajna", 1.45, None, "zatka", (-.1, .1))
    if q is None: return None
    return S, T, mriz, q[1]
for _ in range(4000):
    o = rozvrh()
    if o: break
SA, CH, MRIZ, ZATKA = o
# ---------------------------------------------------------------- pole: záporné = dutina
body = np.array([p for c in CH for p in c["p"]]+[[s["x"], s["y"], s["z"]] for s in SA]); rr = max(max(s["rx"], s["rz"]) for s in SA)
lo = np.array([min(s["x"]-s["rx"] for s in SA)-3, body[:, 1].min()-3., min(-6., min(s["z"]-s["rz"] for s in SA)-3)]); hi = np.array([max(s["x"]+s["rx"] for s in SA)+3, max(s["y"]+s["H"] for s in SA)+3, max(s["z"]+s["rz"] for s in SA)+3])
lo = np.minimum(lo, body.min(0)-[4, 2.5, 5]); hi = np.maximum(hi, body.max(0)+[4, 4, 4]); N = np.ceil((hi-lo)/G).astype(int)+1; print("mřížka", N, "sálů", len(SA), flush=True)
F = np.full(tuple(N), 3., np.float32); gx, gy, gz = [lo[i]+np.arange(N[i])*G for i in range(3)]
# podlaha: výšky středových bodů vážené vzdáleností
Pb = np.array([p for c in CH for p in c["p"]]); wb = np.ones(len(Pb)); Ps = []
for s in SA:
    for a in np.linspace(0, 6.283, 9)[:-1]:
        for q in (0, .45, .8): Ps.append([s["x"]+math.cos(a)*s["rx"]*q, s["y"], s["z"]+math.sin(a)*s["rz"]*q])
X2, Z2 = np.meshgrid(gx, gz, indexing="ij"); num = np.zeros(X2.shape); den = np.zeros(X2.shape)
def uvnitr(p):
    return any(((p[0]-s["x"])/s["rx"])**2+((p[2]-s["z"])/s["rz"])**2 < .8 for s in SA)
Pb = np.array([p for p in Pb if not uvnitr(p)])
for p in list(Pb)+Ps: d = (X2-p[0])**2+(Z2-p[2])**2; w = 1/(d+.35)**2.4; num += w*p[1]; den += w
fl = num/den; q2 = np.stack([X2.ravel(), np.zeros(X2.size), Z2.ravel()], 1); am = .05 if DUL else (.07 if DR == "led" else .15)
fl += (hluk(q2, .45, 4).reshape(X2.shape)*am+hluk(q2, 1.6, 5).reshape(X2.shape)*am*.3)
jez = []
for s in SA:
    if s["typ"] != "jezero": continue
    a = u(0, 6.283); cx, cz = s["x"]+math.cos(a)*s["rx"]*.30, s["z"]+math.sin(a)*s["rz"]*.30; r = min(s["rx"], s["rz"])*.62; d = np.hypot(X2-cx, Z2-cz)+hluk(q2, .5, 9).reshape(X2.shape)*.8
    fl -= 1.05*ss(r, r*.35, d); hl = s["y"]-.22; jez.append(dict(x=cx, z=cz, r=r+1.6, y=hl))
def smin(a, b, k): h = np.clip(.5+.5*(a-b)/k, 0, 1); return a*(1-h)+b*h-k*h*(1-h)
def vyrez(a, b): i0 = np.clip(((np.asarray(a)-lo)/G).astype(int), 0, N-1); i1 = np.clip(((np.asarray(b)-lo)/G).astype(int)+2, 1, N); return tuple(slice(p, q) for p, q in zip(i0, i1))
def pridej(sl, d, k=.7): F[sl] = smin(F[sl], d.astype(np.float32), k)
for s in SA:
    m = 3.; sl = vyrez([s["x"]-s["rx"]-m, s["y"]-3, s["z"]-s["rz"]-m], [s["x"]+s["rx"]+m, s["y"]+s["H"]+m, s["z"]+s["rz"]+m]); x = gx[sl[0]][:, None, None]-s["x"]; y = gy[sl[1]][None, :, None]-s["y"]; z = gz[sl[2]][None, None, :]-s["z"]
    y = np.maximum(y-.3, 0)+np.minimum(y, 0)*.35; k0 = np.sqrt((x/s["rx"])**2+(y/s["H"])**2+(z/s["rz"])**2); k1 = np.sqrt((x/s["rx"]**2)**2+(y/s["H"]**2)**2+(z/s["rz"]**2)**2)+1e-6; pridej(sl, k0*(k0-1)/k1, .9)
for c in CH:
    r = c["r"]; P = c["p"]
    if c["a"] == 0: P = [np.array([0, 0, -4.6]), np.array([0, 0, -2.])]+P
    for a, b in zip(P, P[1:]):
        m = r+2.6; sl = vyrez(np.minimum(a, b)-[m, 2.5, m], np.maximum(a, b)+[m, m+1.5, m]); x = gx[sl[0]][:, None, None]; y = gy[sl[1]][None, :, None]; z = gz[sl[2]][None, None, :]; d = b-a
        t = np.clip(((x-a[0])*d[0]+(z-a[2])*d[2])/max(d[0]**2+d[2]**2, 1e-6), 0, 1); hx = np.sqrt((x-a[0]-t*d[0])**2+(z-a[2]-t*d[2])**2); yy = y-(a[1]+t*d[1])
        if DUL: q = np.stack(np.broadcast_arrays(hx-1.18, np.abs(yy-1.05)-1.13), 0); v = np.minimum(q.max(0), 0)+np.sqrt((np.maximum(q, 0)**2).sum(0))
        else: v = np.sqrt(hx**2+((yy-r*.72)*(.92 if c["typ"] == "chodba" else 1.))**2)-r
        pridej(sl, v, .25 if DUL else .8)
# nerovnosti: velké tvary, lavice a drobný lom; u podlahy se tlumí
I = np.argwhere(np.abs(F) < 1.9); P = lo+I*G; v = F[tuple(I.T)]; f2 = fl[I[:, 0], I[:, 2]]; vys = P[:, 1]-f2; tl = ss(-.1, 1.1, vys)*.8+.2
for a, b in ((0, len(P)//2), (len(P)//2, len(P))):
    p = P[a:b]; ls = (1., 1.6, 1.)
    if DUL: n = hluk(p, .55, 1)*.26+hluk(p, 1.5, 2)*.15+np.abs(hluk(p, 3.1, 3))*.09
    elif DR == "led": n = hluk(p*[1, .7, 1], .38, 1)*.62+(.5-np.abs(hluk(p, .9, 2)))*.30          # vymleté mísy
    else: n = hluk(p, .30, 1)*.75+hluk(p*[1, 2.1, 1], .8, 2)*.34+np.abs(hluk(p, 2.0, 3))*.17
    v[a:b] += n*tl[a:b]
F[tuple(I.T)] = v
def smax(a, b, k): return -smin(-a, -b, k)
kf = .12 if DUL else .22
for i in range(0, N[0], 64):
    F[i:i+64] = smax(F[i:i+64], (fl[i:i+64][:, None, :]-gy[None, :, None]).astype(np.float32), kf)
F[:, :, 0] = 1; F[:, :, -1] = 1; F[0] = 1; F[-1] = 1; F[:, 0] = 1; F[:, -1] = 1
# krápníky a rampouchy
def sloup(a, b, ra, rb, k):
    a, b = np.array(a, float), np.array(b, float); m = max(ra, rb)+.5; sl = vyrez(np.minimum(a, b)-m, np.maximum(a, b)+m); x = gx[sl[0]][:, None, None]; y = gy[sl[1]][None, :, None]; z = gz[sl[2]][None, None, :]; d = b-a; L = (d*d).sum()
    t = np.clip(((x-a[0])*d[0]+(y-a[1])*d[1]+(z-a[2])*d[2])/L, 0, 1); w = 1+.10*np.sin(y*9+a[0]*5)+.05*np.sin(y*23); q = np.sqrt((x-a[0]-t*d[0])**2+(y-a[1]-t*d[1])**2+(z-a[2]-t*d[2])**2)-(ra+(rb-ra)*t**.75)*w
    F[sl] = smax(F[sl], -q.astype(np.float32), k)
def svisle(x, z, y):
    """podlaha a strop nad bodem"""
    i, k = int(round((x-lo[0])/G)), int(round((z-lo[2])/G)); j = int((y+1-lo[1])/G); s = F[i, :, k]
    if not (0 < j < N[1]) or s[j] > 0: return None
    a = j
    while a > 0 and s[a] <= 0: a -= 1
    b = j
    while b < N[1]-1 and s[b] <= 0: b += 1
    return gy[a], gy[b]
if not DUL:
    for s in SA:
        if s["typ"] in ("vchod",): continue
        n = int(s["rx"]*s["rz"]*(.55 if DR == "krapnik" else .4))
        for _ in range(n):
            a = u(0, 6.283); q = math.sqrt(u(.0, 1)); x, z = s["x"]+math.cos(a)*s["rx"]*q*.93, s["z"]+math.sin(a)*s["rz"]*q*.93; w = svisle(x, z, s["y"])
            if w is None or w[1]-w[0] < 2.3: continue
            h = w[1]-w[0]; stred = q < .5; l = min(u(.12, .5)*h, h-2.15 if stred else h*.6); ra = u(.05, .15)+.055*l
            sloup((x, w[1]+.25, z), (x+u(-.06, .06), w[1]-l, z+u(-.06, .06)), ra*1.5, .025, .14)
            if DR == "krapnik" and q > .66 and R.random() < .5 and s["typ"] != "jezero":
                if R.random() < .3: sloup((x, w[0]-.3, z), (x, w[1]+.3, z), ra*2.2, ra*1.9, .30)
                else: sloup((x, w[0]-.2, z), (x, w[0]+u(.3, 1.1), z), ra*1.9, .05, .20)
        if DR == "krapnik":     # trsy tenkých brček
            for _ in range(int(s["rx"]*2)):
                a = u(0, 6.283); q = math.sqrt(u(0, 1))*.85; cx, cz = s["x"]+math.cos(a)*s["rx"]*q, s["z"]+math.sin(a)*s["rz"]*q
                for _ in range(5):
                    x, z = cx+u(-.7, .7), cz+u(-.7, .7); w = svisle(x, z, s["y"])
                    if w and w[1]-w[0] > 2.6: sloup((x, w[1]+.15, z), (x, w[1]-u(.15, .55), z), .11, .02, .10)
# jen dutina spojená se vchodem
L, n = nd.label(F < 0); i0 = tuple(((np.array([0, 1., 0])-lo)/G).astype(int)); F[(L != L[i0]) & (F < 0)] = .05; del L
# ---------------------------------------------------------------- síť
V, T3, _, _ = marching_cubes(F, 0., spacing=(G, G, G), allow_degenerate=False); V = V+lo
Q = (V-lo).T/G; Fs = nd.gaussian_filter(F, .7); Nn = np.stack([nd.map_coordinates(np.gradient(Fs, axis=i), Q, order=1, mode="nearest") for i in range(3)], 1); Nn = -Nn/np.maximum(np.linalg.norm(Nn, axis=1, keepdims=True), 1e-6)  # do dutiny
ao = np.zeros(len(V)); wt = 0
for d, w in ((.25, 1.), (.6, 1.), (1.3, .9), (2.4, .7)): x = -nd.map_coordinates(F, ((V+Nn*d-lo).T/G), order=1, mode="nearest"); ao += w*np.clip(x/d, 0, 1); wt += w
ao = np.clip(ao/wt*1.25, 0, 1)
a, b, c = V[T3[:, 0]], V[T3[:, 1]], V[T3[:, 2]]; spat = (np.cross(b-a, c-a)*(Nn[T3[:, 0]]+Nn[T3[:, 1]]+Nn[T3[:, 2]])).sum(1) > 0; T3[spat] = T3[spat][:, ::-1]   # v Godotu je líc po směru hodin
# otvor k dennímu světlu za vchodem
stred = V[T3].mean(1); T3 = T3[stred[:, 2] > -4.0]; print("vrcholů", len(V), "trojúhelníků", len(T3), flush=True)
# ---------------------------------------------------------------- chůze
K = .25; nx, nz = int((hi[0]-lo[0])/K)+1, int((hi[2]-lo[2])/K)+1; px, pz = lo[0]+np.arange(nx)*K, lo[2]+np.arange(nz)*K; Xk, Zk = np.meshgrid(px, pz, indexing="ij")
ck = [(Xk-lo[0])/G, (Zk-lo[2])/G]; f0 = nd.map_coordinates(fl, ck, order=1, mode="nearest"); pod = f0.copy(); ok = np.ones(f0.shape, bool)
def pole(y): return nd.map_coordinates(F, [ck[0], (y-lo[1])/G, ck[1]], order=1, mode="nearest")
naj = np.zeros(f0.shape, bool); pred = pole(f0-.45)
for h in np.arange(-.40, 1.0, .05):   # první přechod ze skály do dutiny zdola
    q = pole(f0+h); m = (pred > 0) & (q <= 0) & ~naj; pod[m] = (f0+h-.05*q/np.minimum(q-pred, -1e-6))[m]; naj |= m; pred = q
ok &= naj
for h in (.35, .7, 1.1, 1.5, 1.72): ok &= pole(pod+h) < 0
strop = pod+1.7
for h in np.arange(1.8, 11, .2): strop = np.where((pole(pod+h) < 0) & (strop > pod+h-.35), pod+h, strop)
pod = np.where(ok, pod, f0); pod = np.where(ok, nd.gaussian_filter(np.where(ok, pod, 0), .8)/np.maximum(nd.gaussian_filter(ok.astype(float), .8), 1e-3), pod)
g = np.hypot(*np.gradient(pod, K)); ok &= g < 1.35; ok &= Zk > -3.0
L, n = nd.label(ok); st = L[int((0-lo[0])/K), int((0-lo[2])/K)]; ok = L == st; vol = nd.distance_transform_edt(ok)*K
def ve(x, z): return int(np.clip(round((x-lo[0])/K), 0, nx-1)), int(np.clip(round((z-lo[2])/K), 0, nz-1))
def podl(x, z): return float(pod[ve(x, z)])
chybi = [s["typ"] for s in SA if vol[ve(s["x"], s["z"])] < .3 and s["typ"] != "jezero" and vol[max(0, ve(s["x"], s["z"])[0]-8):ve(s["x"], s["z"])[0]+8, max(0, ve(s["x"], s["z"])[1]-8):ve(s["x"], s["z"])[1]+8].max() < .5]
assert not chybi, "nedostupné: %s" % chybi
def misto(s, q0, q1, mez, jine=(), od=1.5):
    """volné místo v sálu mezi q0 a q1 poloměru, s odstupem mez od stěny"""
    for _ in range(600):
        a = u(0, 6.283); q = u(q0, q1); x, z = s["x"]+math.cos(a)*s["rx"]*q, s["z"]+math.sin(a)*s["rz"]*q
        if vol[ve(x, z)] > mez and all(np.hypot(x-o[0], z-o[2]) > od for o in jine) and all(np.hypot(x-j["x"], z-j["z"]) > j["r"] for j in jez): return [round(x, 2), round(podl(x, z), 2), round(z, 2)]
    return None
def stena(s, vyska, jine, od=1.3):
    for _ in range(500):
        a = u(0, 6.283); dx, dz = math.cos(a), math.sin(a); d = .5; y = s["y"]+vyska
        while d < max(s["rx"], s["rz"])+3:
            p = np.array([s["x"]+dx*d, y, s["z"]+dz*d]); q = ((p-lo)/G); f = nd.map_coordinates(F, q[:, None], order=1)[0]
            if f > 0: break
            d += .08
        else: continue
        if d < 2 or any(np.linalg.norm(p-np.array(o[:3])) < od for o in jine): continue
        i = np.clip(q.astype(int), 1, N-2); n = -np.array([F[i[0]+1, i[1], i[2]]-F[i[0]-1, i[1], i[2]], F[i[0], i[1]+1, i[2]]-F[i[0], i[1]-1, i[2]], F[i[0], i[1], i[2]+1]-F[i[0], i[1], i[2]-1]]); n /= max(np.linalg.norm(n), 1e-6)
        if abs(n[1]) > .55 or vol[max(0, ve(p[0]+n[0]*.7, p[2]+n[2]*.7)[0]-3):ve(p[0]+n[0]*.7, p[2]+n[2]*.7)[0]+4, max(0, ve(p[0]+n[0]*.7, p[2]+n[2]*.7)[1]-3):ve(p[0]+n[0]*.7, p[2]+n[2]*.7)[1]+4].max() < .3: continue
        return [round(float(v), 3) for v in (*p, *n)]
    return None
Sx = {s["typ"]: s for s in SA}; zily = []
for t, n in (("predsin", 1), ("zila", 5), ("zaval", 2), ("jezero", 2), ("rozcesti", 1), ("hnizdo", 2), ("tajna", 4), ("doupe", 4)):
    for _ in range(n):
        q = stena(Sx[t], u(.6, 1.35), zily)
        if q: zily.append(q+[t])
def na_chodbe(c, t):
    P = c["p"]; k = int(t*(len(P)-1)); a, b = P[k], P[min(k+1, len(P)-1)]; d = b-a; return [round(float(a[0]), 2), round(podl(a[0], a[2]), 2), round(float(a[2]), 2), round(math.atan2(d[0], d[2]), 3)]
def sirka(c, t0):
    """nejužší místo chodby poblíž t0"""
    P = c["p"]; best = None
    for t in np.linspace(t0-.12, t0+.12, 7):
        q = na_chodbe(c, t); n = (math.cos(q[3]), -math.sin(q[3])); s = [0, 0]
        for i, zn in enumerate((-1, 1)):
            while s[i] < 5 and nd.map_coordinates(F, (((np.array([q[0]+n[0]*zn*s[i], q[1]+1.0, q[2]+n[1]*zn*s[i]])-lo)/G))[:, None], order=1)[0] < 0: s[i] += .1
        h = svisle(q[0], q[2], q[1]); x = q+[round(-s[0], 2), round(s[1], 2), round(float(h[1]-q[1]) if h else 2.5, 2)]
        if best is None or s[0]+s[1] < best[5]-best[4]: best = x
    return best
obs = [misto(Sx["poklad"], 0, .35, 1.0)]; body_ = dict(truhla=obs[0], klic=misto(Sx["klic"], .2, .7, .8), tajna=misto(Sx["tajna"], .2, .7, .7), sef=misto(Sx["doupe"], .1, .45, 2.0), vchod=[0, round(podl(0, 0), 2), 0, 0])
nep = []
for t, n in (("hnizdo", 3), ("zila", 1), ("rozcesti", 1), ("jezero", 1)):
    for _ in range(n):
        q = misto(Sx[t], .2, .8, .7, nep, 2.)
        if q: nep.append(q)
veci = []
for t, n in (("predsin", 2), ("zila", 3), ("zaval", 3), ("jezero", 3), ("rozcesti", 3), ("klic", 3), ("hnizdo", 2), ("doupe", 5), ("poklad", 2), ("tajna", 2)):
    for _ in range(n):
        q = misto(Sx[t], .45, .92, .35, veci+[b for b in body_.values() if b], 1.3)
        if q: veci.append(q+[t])
kameny = [q for q in (misto(Sx["zaval"], .0, .7, .9, (), 1) for _ in range(5)) if q]
ramy = []
if DUL:
    for c in CH:
        n = max(2, int(len(c["p"])*1.2/2.7))
        for i in range(n): ramy.append(sirka(c, (i+.6)/(n+.2)*.76+.12)) if c["typ"] == "chodba" else None
netop = []
for t in ("zila", "jezero", "doupe"):
    s = Sx[t]; w = svisle(s["x"], s["z"], s["y"])
    if w: netop.append([round(s["x"], 2), round(float(w[1])-.4, 2), round(s["z"], 2)])
hl = dict(druh=DR, lo=[round(float(v), 4) for v in lo], hi=[round(float(v), 4) for v in hi], K=K, nx=nx, nz=nz, body=body_, nepratele=nep, veci=veci, zily=zily, kameny=kameny, ramy=ramy, netopyri=netop, jezera=[{k: round(float(v), 2) for k, v in j.items()} for j in jez],
    mriz=sirka(CH[MRIZ], .45), zatka=sirka(CH[ZATKA], .5), saly=[{k: (round(v, 2) if k != "typ" else v) for k, v in s.items()} for s in SA], dily=[])
assert all(body_.values()) and len(nep) >= 4 and len(zily) > 12, "málo míst"
# ---------------------------------------------------------------- zápis po dílech
D = 15.; bl = []; klic = (np.floor((V[T3].mean(1)[:, 0]-lo[0])/D)*1000+np.floor((V[T3].mean(1)[:, 2]-lo[2])/D)).astype(int); roz = hi-lo
for k in np.unique(klic):
    t = T3[klic == k]; w, inv = np.unique(t, return_inverse=True); assert len(w) < 65535
    # vrcholy a normály jsou zaokrouhlené desetinné hodnoty: hra je čte bez přepočtu a dobře se balí
    p = (np.round(V[w]*256)/256).astype("<f4"); n = (np.round(Nn[w]*24)/24).astype("<f4"); t2 = np.stack([np.round(ao[w]*48)/48, np.zeros(len(w))], 1).astype("<f4")
    hl["dily"].append([len(w), len(t)*3]); bl += [p.tobytes(), n.tobytes(), t2.tobytes(), inv.reshape(-1).astype("<i4").tobytes()]
# délka cesty k východu po volných polích
dl = np.full(ok.shape, 65535, np.int64); i0 = ve(0, 0); dl[i0] = 0; fr = [i0]; i = 0
while i < len(fr):
    a, b = fr[i]; i += 1
    for x, z in ((a+1, b), (a-1, b), (a, b+1), (a, b-1)):
        if 0 <= x < nx and 0 <= z < nz and ok[x, z] and dl[x, z] == 65535: dl[x, z] = dl[a, b]+1; fr.append((x, z))
bl.append(np.clip(vol*50, 0, 255).astype(np.uint8).T.tobytes()); bl.append((np.round(pod*200)/200).astype("<f4").T.tobytes()); bl.append(np.clip((strop-pod)*20, 0, 255).astype(np.uint8).T.tobytes()); bl.append(np.minimum(dl, 65535).astype("<u2").T.tobytes())
hl["koleje"] = [[[round(float(p[0]), 2), round(podl(p[0], p[2]), 2), round(float(p[2]), 2)] for p in CH[i]["p"]] for i in range(3)] if DUL else []
h = json.dumps(hl, ensure_ascii=False, separators=(",", ":")).encode(); h += b" "*(-len(h) % 4); raw = np.array([len(h), 0], "<u4").tobytes()+h+b"".join(bl)
c = zstandard.ZstdCompressor(level=19).compress(raw); open(OUT, "wb").write(np.array([len(raw)], "<u4").tobytes()+c); print("hotovo", OUT, len(raw)//1024, "->", len(c)//1024, "KB; plocha k chůzi", int(ok.sum()*K*K), "m2", flush=True)
if NAHLED:
    import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
    f, x = plt.subplots(1, 2, figsize=(15, 8)); x[0].imshow(np.where(ok, vol, np.nan).T, origin="lower", extent=[lo[0], hi[0], lo[2], hi[2]]); x[1].imshow(np.where(ok, pod, np.nan).T, origin="lower", extent=[lo[0], hi[0], lo[2], hi[2]], cmap="terrain")
    for z in zily: x[0].plot(z[0], z[2], "r.")
    for n, b in body_.items(): x[0].text(b[0], b[2], n, color="w")
    for q in nep: x[0].plot(q[0], q[2], "mx")
    for q in veci: x[0].plot(q[0], q[2], "c.", ms=3)
    for q in (hl["mriz"], hl["zatka"]): x[0].plot(q[0], q[2], "ws")
    for s in SA: x[1].text(s["x"], s["z"], s["typ"])
    plt.savefig(NAHLED, dpi=70)
