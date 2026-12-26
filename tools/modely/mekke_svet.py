"""Měkké postavy světa: jiskra, sova, jezibaba, zajic, jezek, zaba, permonik, snehulak, princezna, kral, mysak, pernicek, vlk, medved, rak, motyl, kankal, kankal_barevny.
Vzor a uzly viz mekke.py, pohyb game/scripts/mekky.gd. Tělo se modeluje svisle, sklon k uzlu hlava dělá hra. Uzly dar_* jsou vidět, až postava dostane od hráče, co chtěla."""
from postavy_lib import *
import lib
M = "hladka.ciste"; SV = "hladka.ciste.svit"; TMA = "#2b2030"; STR = ((1, "l"), (-1, "p")); PI = math.pi
HM = {"kankal": "lesk.inkoust", "kankal_barevny": "lesk.inkoust", "zaba": "lesk.glazura", "rak": "lesk.glazura", "snehulak": "vlna.plst", "jiskra": M}
def hl(p, uz, f, lo, hi, c, res=.016, dec=.35, stin=.35, m=None):
    """m neuvedeno = hmota postavy: plst, inkoust nebo glazura."""
    p.dej(uz, sit(f, lo, hi, res, dec), c if callable(c) else mal(c, sum_=0), m or HM.get(lib.TED, "vlna.plst"), stin)
def kostra(pan, krk=None, vrch=None, ruka=None, noha=None, kl=True):
    """pan, krk = z nebo (x, y, z); vrch = z temene; ruka = zápěstí vlevo; noha = (x, y, z) kotníku vlevo."""
    b = lambda q: v3((0, 0, q)) if isinstance(q, (int, float)) else v3(q); p = Postava(); p.uzel("telo", b(pan))
    if krk is not None: p.uzel("hlava", b(krk))
    if kl and vrch: p.uzel("klobouk", b(vrch), "hlava" if krk is not None else "telo")
    for s, n in STR:
        if ruka: p.uzel("dlan_"+n, v3(ruka)*[s, 1, 1])
        if noha: p.uzel("bota_"+n, v3(noha)*[s, 1, 1])
    p.W = ruka; p.N = noha; return p
def palcak(p, c, r=.047, res=.013, prsty=0):
    """Oblá dlaň s palcem, míří dolů od zápěstí; prsty = počet krátkých prstů."""
    for s, n in STR:
        q = v3(p.W)*[s, 1, 1]; k = r/.047; F = [ell(q+v3((0, -.004, -.030))*k, (r*.86, r, r)), kap(q+v3((-s*.010, -.026, -.016))*k, q+v3((-s*.014, -.052, -.036))*k, .016*k, .015*k)]
        for i in range(prsty): a = (i-(prsty-1)/2)*.026*k; F.append(kap(q+v3((0, a*.8, -.040))*[1, 1, k], q+v3((0, a*1.5, -.088*k)), .017*k, .014*k))
        hl(p, "dlan_"+n, un(.016*k, *F), q-.13*k, q+.10*k, c, res*k, .45, 0)
def bota(p, c, r=(.052, .080, .044), podr=None, res=.012, spic=0):
    """Oblá bota kolem kotníku, spic = zvednutá špička."""
    for s, n in STR:
        x, y, z = v3(p.N)*[s, 1, 1]; r = v3(r); F = [ell((x, y-r[1]*.38, r[2]*.80), r), ell((x, y, z+.006), r[0]*.88)]
        if spic: F.append(cara([(x, y-r[1]*1.1, r[2]*.8), (x, y-r[1]*1.6, r[2]*1.0), (x, y-r[1]*1.75, r[2]*1.0+spic)], [r[2]*.6, r[2]*.42, r[2]*.3], .01))
        f = pru(.008, un(.03, *F), lambda P: -P[:, 2]+.001); C = c if callable(c) else mal(c, sum_=0); po = L3(podr) if podr else None; h = r[2]*.36
        hl(p, "bota_"+n, f, (x-r[0]*1.5, y-r[1]*2.4, -.01), (x+r[0]*1.5, y+r[0]*1.5, z+r[0]*1.7+spic), (lambda P, N: np.where((P[:, 2] < h)[:, None], po, C(P, N))) if podr else C, res, .5, 0)
def dieta(p, strop):
    """Nad stropem zjednoduší velké oblé díly (obličej, nálepky a pruhy nechá)."""
    poc = lambda S: sum(len(f)-2 for f in S.F); L = [(u, i) for u in p.d for i in range(len(p.d[u]))]; celk = sum(poc(p.d[u][i][0]) for u, i in L); L = [(u, i) for u, i in L if poc(p.d[u][i][0]) > 420]; k = sum(poc(p.d[u][i][0]) for u, i in L)
    if celk <= strop: return
    q = max(.35, 1-(celk-strop)/k); print("dieta", celk, "na %.2f" % q)
    for u, i in L:
        S, C, *z = p.d[u][i]; N = zjemni(S, None, q); W = S.V; j = np.concatenate([np.argmin(((B[:, None]-W[None])**2).sum(-1), 1) for B in np.array_split(N.V, len(N.V)//200+1)]); p.d[u][i] = (N, C[j], *z)
def hotovo(p, ao=.3, dosah=.14, strop=8800): dieta(p, strop); p.hotovo(ao=ao, dosah=dosah, strop=99999)
def pruhovana(p, uz, pts, rad, barvy, po=1, seg=16, **kw):
    """Trubice s příčnými pruhy bez mezer; po = kolik prstenců má jeden pruh."""
    S = hadice(pts, rad, seg, 1, False, **kw); m = len(pts)-1; B = [mal(c, sum_=0) for c in barvy]
    for k in range(len(barvy)):
        F = [f for i in range(m) if (i//po) % len(barvy) == k for f in S.F[i*seg:(i+1)*seg]]; uzi = sorted({j for f in F for j in f}); pre = {j: i for i, j in enumerate(uzi)}; N = Sit(S.V[uzi], [tuple(pre[j] for j in f) for f in F]); N.nor = S.normaly()[uzi]; p.dej(uz, N, B[k], M, 0)
def bod(f, x, z, y=-1.5): return paprsek(f, A([[x, y, z]]), A([[0, 1., 0]]))[0]
def tvar(p, f, x, z, rx, rz, c, off, uz="hlava", n=18, k=3, **kw): p.dej(uz, nalep(f, kruh(x, z, rx, rz, n), off, k, **kw), ploch(c), M, 0)
def pas(p, f, x0, x1, hor, dol, c, off, uz, n=18, m=4, mat=M, vys=0):
    """Plocha nalepená na f mezi křivkami hor(x) a dol(x). vys = vystoupení spodku dopředu, aby se při mačkání pusy nezabořil."""
    X = np.linspace(x0, x1, n); Q = A([[x, 0, hor(x)+(dol(x)-hor(x))*j/m] for x in X for j in range(m+1)]); P = promit(f, Q, v3((0, -1, 0)), 1.); P = P+gradient(f, P)*off
    if vys: Y = P[:, 1].reshape(n, m+1); Y = Y*(1-vys)+Y.min(1, keepdims=True)*vys; xs = X-X.mean(); P[:, 1] = np.minimum(Y, np.stack([np.interp(xs*.86, xs, Y[:, j]) for j in range(m+1)], 1)).ravel()
    S = Sit(P, [(i*(m+1)+j+1, (i+1)*(m+1)+j+1, (i+1)*(m+1)+j, i*(m+1)+j) for i in range(n-1) for j in range(m)]); p.dej(uz, S if S.normaly()[(m+1)*(n//2)+1][1] < 0 else S.otoc(), c if callable(c) else ploch(c), mat, 0)
def oci(p, f, x, z, r=.027, rz=.040, uz="hlava", belmo=None, zor=.5, kouk=(0, 0), vicko=None, radc=TMA, c=TMA, rodice=None, lesk=1., strany=STR):
    """Oči: ovál s odleskem, nebo bělmo (barva) se zornicí. vicko = (výška 0..1, sklon) seřízne vršek (záporný sklon = zlostné). rad_* = smějící se oko."""
    for s, n in strany:
        ro = rodice[n] if rodice else uz; F = f[n] if isinstance(f, dict) else f; X = s*x; q = bod(F, X, z); p.uzel("oko_"+n, q, ro); o = "oko_"+n
        def rez(O):
            if not vicko: return O
            O = A(O); m = z+rz*vicko[0]+vicko[1]*(O[:, 0]-X)*s; O[:, 1] = np.minimum(O[:, 1], m); return O
        zx, zz, zr, zrz = X, z, r, rz
        if belmo:
            p.dej(o, nalep(F, rez(kruh(X, z, r, rz, 24)), .004, 4), ploch(belmo), M, 0); zr, zrz = r*zor, rz*zor; zx, zz = X+kouk[0]*r*s, z+kouk[1]*rz
            p.dej(o, nalep(F, rez(kruh(zx, zz, zr, zrz, 18)), .008, 3), ploch(c), M, 0)
        else: p.dej(o, nalep(F, rez(kruh(X, z, r, rz, 20)), .004, 3), ploch(c), M, 0)
        if lesk:
            d = .012 if belmo else .008; p.dej(o, nalep(F, kruh(zx+zr*.30, zz+zrz*(.40 if not vicko else .12), zr*.34*lesk, zr*.36*lesk, 10), d, 1), ploch("#ffffff"), M, 0); p.dej(o, nalep(F, kruh(zx-zr*.28, zz-zrz*.42, zr*.18*lesk, zr*.18*lesk, 8), d, 1), ploch("#ffffff"), M, 0)
        rr = max(r, .75*rz) if belmo else r; p.uzel("rad_"+n, q, ro); p.dej("rad_"+n, obly_pas(F, [(X-rr*1.1, z-rr*.35), (X-rr*.6, z+rr*.50), (X, z+rr*.80), (X+rr*.6, z+rr*.50), (X+rr*1.1, z-rr*.35)], rr*.30, .003, seg=6, n=3), ploch(radc), M, 0)
def tvare(p, f, x, z, c="#ff8f80", r=(.030, .020), uz="hlava"):
    for s in (1, -1): tvar(p, f, s*x, z, r[0], r[1], c, .002, uz)
def oboci(p, f, x, z, c, L=.026, r=.0075, skl=0, uz="hlava", dz=.010):
    """skl > 0 = zamračené (vnitřní konec dolů), < 0 = ustarané."""
    for s in (1, -1): p.dej(uz, obly_pas(f, [(s*(x-L), z-skl), (s*x, z+dz), (s*(x+L), z+skl)], [r*.55, r, r*.55], r*.4, seg=6, n=3), ploch(c), M, 0)
def pusa(p, f, z, sir=.036, h=.046, uz="hlava", prohn=.10, c="#7d2436", jazyk="#ff8b8b", zuby=None, x=0, sklon=0, vys=.75):
    """Pusa, která se otevírá (hra mění výšku). prohn = zvednutí koutků, zuby = [(x od -1 do 1, šířka, délka)] shora."""
    p.uzel("usta", bod(f, x, z), uz); H = lambda X: z+prohn*sir*4*((X-x)/sir)**2+sklon*(X-x); D = lambda X: H(X)-h*max(0, 1-((X-x)/sir)**2)**.62; n = 11 if sir < .06 else 19
    pas(p, f, x-sir, x+sir, H, D, c, .004, "usta", n, 3, vys=vys)
    if jazyk: # leží těsně nad spodkem pusy
        J = lambda X: D(X)+h*.42*max(0, 1-((X-x)/(sir*.62))**2)**.5; U = p.d["usta"][-1][0].V.reshape(n, 4, 3); pas(p, f, x-sir*.60, x+sir*.60, J, lambda X: D(X)+h*.05, jazyk, .0065, "usta", 9, 2)
        T = p.d["usta"][-1][0].V; T[:, 1] = np.minimum(T[:, 1], np.interp(T[:, 0], U[:, 3, 0], U[:, 3, 1])-.003)
    for q, w, d in zuby or []: a = x+q*sir; pas(p, f, a-w, a+w, H, lambda X: H(X)-d*max(.0, 1-((X-a)/w)**4), "#fffdf0", .009, "usta", 6, 2)
def nosik(p, f, z, r, c, uz="hlava", y=-.004): p.dej(uz, elip(bod(f, 0, z)+[0, y, 0], r, sub=3 if max(r) > .03 else 2), mal(c, sum_=0), M, 0)
def listek(uz, p, O, d, w, L, c, n=v3((0, 1, 0)), tl=.008, od=.3, kde=.6, prohyb=.0, nu=10, mat=M):
    """Plochý oblý lístek (křídlo, pero) od O směrem d, w = půlšířka, n = normála."""
    O = v3(O); d = norm(v3(d)); n = norm(v3(n)); q = np.cross(n, d); fn = lambda u, v: O+d*(L*np.sin(u*PI/2))[:, None]+q*((v-.5)*2*w*okvet(np.sin(u*PI/2), od, kde))[:, None]+n*(prohyb*np.sin(PI*u))[:, None]
    S = plocha(fn, nu, 6, tl=tl); p.dej(uz, S if S.normaly()[nu*3+3] @ n > 0 else plocha(fn, nu, 6, tl=tl, ven=-1), c if callable(c) else mal(c, sum_=0), mat, 0)

# ---------- jiskra a Kaňkal ----------
def jiskra():
    p = kostra(.045, .130, .30, ruka=(.085, -.035, .100), kl=False); OH = mal("#ffb52e", "#ff7d2a", "#ffe98a", sum_=0, z=(.26, .48))
    f = un(.03, ell((0, 0, .205), (.108, .100, .096)), ell((0, -.012, .178), (.106, .095, .066))); hl(p, "hlava", f, (-.14, -.14, .08), (.14, .14, .33), mal("#fff0a6", "#ffd45c", "#fff8d0", sum_=0), .0095, .5, 0)
    oci(p, f, .044, .205, .0185, .028); tvare(p, f, .078, .176, "#ff9d62", (.019, .012)); pusa(p, f, .170, .024, .032)
    p.uzel("v_plamen", (0, .010, .255), "hlava"); p.uzel("v_spicka", (.010, .020, .355), "v_plamen")
    g = un(.022, ell((0, .012, .275), (.092, .086, .052)), cara([(0, .012, .29), (-.006, .016, .33), (.004, .020, .365)], [.070, .052, .036]), cara([(.060, .0, .270), (.090, .005, .315), (.086, .008, .350)], [.036, .024, .007]), cara([(-.062, .0, .270), (-.094, .005, .305), (-.098, .008, .335)], [.034, .021, .006])); g = pru(.012, g, lambda P: -ell((0, -.035, .195), (.104, .110, .090))(P)); hl(p, "v_plamen", g, (-.15, -.12, .20), (.15, .13, .42), OH, .0105, .5, 0, SV)
    hl(p, "v_spicka", cara([(.002, .020, .352), (.020, .022, .395), (.052, .022, .432), (.066, .020, .462)], [.038, .032, .018, .004], .015), (-.06, -.04, .29), (.11, .08, .49), OH, .0105, .5, 0, SV)
    t = un(.02, ell((0, .006, .110), (.044, .042, .040)), ell((0, .040, .062), (.056, .066, .054))); SVI = mal("#fff27a", "#ffe04a", "#ffb84a", sum_=0, z=(.0, .14)); hl(p, "telo", t, (-.08, -.06, -.01), (.08, .13, .17), SVI, .0095, .5, 0, SV)
    for z, r in ((.088, .054), (.050, .056)): pass
    palcak(p, "#ffe489", .022, .011)
    for s, n in STR:
        p.uzel("kridlo_"+n, (s*.020, .045, .125), "telo")
        for a, L, w in ((38, .245, .062), (-6, .165, .044)): d = (s*math.cos(math.radians(a)), .42, math.sin(math.radians(a))); listek("kridlo_"+n, p, (s*.018, .045, .125), d, w, L, mal("#e8fbff", "#c4ecff", "#ffffff", sum_=0), (0, -1, .35), .005, .22, .66, .010)
    hotovo(p, .2, .05)

INKO = "#1d1346"
def _kankal(bar):
    p = kostra(.50, .715, 1.33, ruka=(.285, -.02, .47), noha=(.10, 0, .05), kl=False); IN = mal(INKO, "#0d0820", "#33237a", sum_=0); C = v3((0, 0, 1.005)); R = .300; f = ell(C, R)
    kap_ = [cara([C+v3((math.sin(a)*R*.80, -math.cos(a)*R*.80, -R*.50)), C+v3((math.sin(a)*R*.86, -math.cos(a)*R*.86, -R*.50-d*.6)), C+v3((math.sin(a)*R*.80, -math.cos(a)*R*.80, -R*.50-d))], [.030, .022, .030], .02) for a, d in ((1.15, .15), (1.75, .08), (2.4, .19), (3.1, .10), (-2.5, .16), (-1.8, .07), (-1.2, .13))]
    hl(p, "hlava", un(.05, ell(C, (R, R*.98, R)), *kap_), (-.36, -.36, .55), (.36, .36, 1.36), mal(INKO, "#0d0820", "#33237a", sum_=0, z=(.70, 1.30)), .017, .5, .15)
    if bar: oci(p, f, .100, 1.060, .068, .098, belmo="#fffdf2", zor=.56, kouk=(-.12, .02), radc="#fffdf2", c="#20143c"); tvare(p, f, .215, .965, "#ff7fb0", (.036, .024))
    else: oci(p, f, .100, 1.060, .072, .100, belmo="#fffdf2", zor=.42, kouk=(-.30, -.12), vicko=(.50, .85), radc="#fffdf2", c="#20143c", lesk=1.1)
    # úsměv plný zubů, jeden koutek výš
    p.uzel("usta", bod(f, 0, .915), "hlava"); s_, h = (.175, .120) if bar else (.195, .120); kr = 0 if bar else .16; H = lambda x: .925+1.45*x*x+kr*x*(1 if x > 0 else .2); D = lambda x: H(x)-h*max(0, 1-(x/s_)**2)**.55
    pas(p, f, -s_-.012, s_+.012, lambda x: H(x)+.010, lambda x: .925+1.45*x*x+kr*x*(1 if x > 0 else .2)-.010-h*max(0, 1-(x/(s_+.012))**2)**.55, "#1d1238", .003, "usta", 25, 3, vys=.12)
    if bar: pas(p, f, -s_, s_, H, D, "#a02c4e", .006, "usta", 25, 4, vys=.12); pas(p, f, -s_*.6, s_*.6, lambda x: D(x)+h*.36*max(0, 1-(x/(s_*.6))**2)**.5, lambda x: D(x)+.003, "#ff86a0", .010, "usta", 13, 2, vys=.12); pas(p, f, -s_*.92, s_*.92, H, lambda x: H(x)-.030*max(0, 1-(x/s_)**4), "#fffdf2", .011, "usta", 17, 2, vys=.12)
    else:
        pas(p, f, -s_, s_, H, D, "#fffdf2", .006, "usta", 25, 4, vys=.12); k = 9; X = np.linspace(-s_*.93, s_*.93, k*2+1); Z = [(x, H(x)*.52+D(x)*.48+(.017 if i % 2 else -.017)*max(.25, 1-(x/s_)**2)) for i, x in enumerate(X)]; p.dej("usta", hadice([bod(nafoukni(f, .0165), x, z) for x, z in Z], .0060, 5, 1, False), ploch("#2a1a50"), M, 0)
    # klobouk z papíru: vysoký, nakřivo, pomačkaný, v duze
    DU = ["#ff5a5a", "#ff9d3c", "#ffd83c", "#5fc95a", "#3fa8f0", "#9a5fe0"]; PAP, PAP2 = "#f6e3b4", "#fff0cc"; K = v3((.085, .0, 1.265)); RT = (4, 15, 0); T = rotm(RT); p.uzel("v_klobouk", K, "hlava"); vz = lambda P: ((P-K) @ T)
    def kor(u, z, o=0): a = 2*PI*u; t = np.clip(z/.40, 0, 1); r = o+.146+.052*t**1.4-.013*np.exp(-((z-.235)/.035)**2); return K+np.stack([np.sin(a)*r-.035*np.sin(t*PI)+.02*t, -np.cos(a)*r, z+.018*np.sin(a+.6)*t], 1) @ T.T
    def pas_k(z0, z1, c, n=3, o=0): p.dej("v_klobouk", plocha(lambda u, v: kor(u, z0+(z1-z0)*v, o), 28, n, True, 0), c if callable(c) else mal(c, sum_=0), M, 0)
    pas_k(-.01, .085, "#d6283c" if not bar else "#3a2a78", 3, .008); zs = np.linspace(.080, .41, 7)
    for i in range(6): pas_k(zs[i], zs[i+1], DU[i] if bar else ploch(PAP), 3)
    p.dej("v_klobouk", hadice([kor(A([u]), A([.41]))[0] for u in np.linspace(0, 1, 25)], .012, 6, 1, False), mal(PAP2, sum_=0), M, 0); p.dej("v_klobouk", plocha(lambda u, v: kor(u, .405+0*v)*(1-v)[:, None]+(K+T @ v3((.02, 0, .395)))*v[:, None], 24, 3, True, 0), mal("#d9b878" if not bar else "#ffe9a8", sum_=0), M, 0)
    kr_ = lambda u, v: K+np.stack([np.sin(2*PI*u)*(.10+.165*v), -np.cos(2*PI*u)*(.10+.150*v), .0+.055*v*v*np.abs(np.sin(2*PI*u))**1.5-.018*v*np.abs(np.cos(2*PI*u))], 1) @ T.T; p.dej("v_klobouk", plocha(kr_, 32, 4, True, .016), mal(PAP2, sum_=0), M, 0)
    if not bar:  # řádky textu: klobouk je vytržený ze stránky
        for z, a0, a1 in ((.140, -60, 34), (.195, -50, 58), (.250, -62, 10), (.305, -48, 52), (.355, -56, 26)):
            p.dej("v_klobouk", hadice(kor(np.linspace(a0, a1, 8)/360, z+0*np.arange(8), .002), [.004, .0085, .0085, .004], 5, 1, False), ploch("#8d78a8"), M, 0)
    q = K+T @ v3((-.150, -.045, .070)); p.uzel("v_brk", q, "v_klobouk"); PE = ("#ff7fc0", "#ffd0ea", "#ffe9f6") if bar else ("#c8b2f2", "#8f74d6", "#f0e6ff"); C_ = krivka([q, q+[-.10, -.02, .15], q+[-.24, .0, .26], q+[-.40, .03, .25]], 6); m = len(C_); B_ = norm(np.gradient(C_, axis=0)); S_ = norm(np.cross(B_, [0, 1, .15]))
    def per(u, v): i = u*(m-1); j = np.clip(i.astype(int), 0, m-2); t = (i-j)[:, None]; c = C_[j]*(1-t)+C_[j+1]*t; s = S_[j]*(1-t)+S_[j+1]*t; w = .062*okvet(u, .10, .55)*(1+.10*np.sin(u*34)*(u > .2)); return c+s*((v-.42)*2*w)[:, None]
    p.dej("v_brk", plocha(per, 26, 5, tl=.010), mal(*PE, sum_=0), M, 0); p.dej("v_brk", hadice(C_[:-3], [.010, .007, .004], 6, 1, False), mal("#fff7e6", sum_=0), M, 0)
    # tělíčko, motýlek, pláštík
    t = un(.03, ell((0, 0, .555), (.082, .074, .082)), kap((0, 0, .58), (0, 0, .70), .062, .050)); hl(p, "telo", t, (-.12, -.11, .45), (.12, .11, .77), IN, .013, .6)
    p.uzel("v_motylek", (0, -.082, .690), "telo"); MO = mal("#ff3d4a", "#c81f3a", sum_=0)
    for s in (1, -1): hl(p, "v_motylek", un(.02, cara([(s*.012, -.088, .690), (s*.060, -.098, .692), (s*.090, -.096, .694)], [.016, .034, .044], .02)), (s*.07-.09, -.16, .62), (s*.07+.09, -.03, .77), MO, .012, .5, 0, "vlna.plst")
    p.dej("v_motylek", elip((0, -.100, .690), (.022, .018, .024), sub=2), mal("#ff7078", sum_=0), M, 0); p.uzel("v_plast", (0, .030, .715), "telo")
    def pl(u, v): a = np.radians(42+276*u); cik = np.abs(((u*9) % 1)-.5)*2; r = .078+.165*v**.75+.012*np.sin(a*5)*v; return np.stack([np.sin(a)*r*1.05, -np.cos(a)*r, .728-.245*v-.060*cik*np.clip((v-.8)*5, 0, 1)-.02*v*np.sin(PI*u)], 1)
    if bar:
        for i in range(6): p.dej("v_plast", plocha(lambda u, v: pl(u, (i+v)/6+(0 if i == 5 else .006)), 55, 3, tl=.012, ven=-1), mal(DU[i], sum_=0), M, .2)
    else: p.dej("v_plast", plocha(pl, 55, 9, tl=.014, ven=-1), mal(PAP, "#d9b878", PAP2, sum_=0), M, .3)
    p.dej("v_plast", hadice([(math.sin(a)*.088, -math.cos(a)*.082, .728) for a in np.radians(np.linspace(34, 326, 17))], .021, 7, 1, False), mal(PAP2, PAP, sum_=0), M, 0)
    palcak(p, IN, .050, prsty=3); bota(p, IN, (.062, .115, .050), spic=.030); hotovo(p, .3, strop=12500)
def kankal(): _kankal(False)
def kankal_barevny(): _kankal(True)

# ---------- pomůcky pro zvířátka ----------
def kruhy(p, uz, fn, hran, barvy, nu=26, n=2, tl=0):
    """Pruhy kolem dokola bez zubatých okrajů. fn(u, z) -> body."""
    for i in range(len(hran)-1): z0, z1 = hran[i], hran[i+1]; c = barvy[i % len(barvy)]; p.dej(uz, plocha(lambda u, v: fn(u, z0+(z1-z0)*v), nu, n+1, True, tl), c if callable(c) else mal(c, sum_=0), M, .3)
def okolo(f, x, z, r, n=25, off=.0): return [bod(nafoukni(f, off), x+math.sin(a)*r, z+math.cos(a)*r) for a in np.linspace(0, 2*PI, n)]
def tecka(p, uz, f, st, az, el, r, c, off=.003, rz=None): a, e = math.radians(az), math.radians(el); p.dej(uz, nalep(f, kruh(0, 0, r, rz or r, 12), off, 2, smer=(math.sin(a)*math.cos(e), -math.cos(a)*math.cos(e), math.sin(e)), stred=st), ploch(c), M, 0)
def kuzel(c, d, r, L, seg=7):
    """Měkká oblá bodlina od bodu c směrem d."""
    d = norm(v3(d)); c = v3(c); S = rot_t([(r*.9, 0), (r, L*.18), (r*.62, L*.60), (r*.26, L*.90), (0, L)], seg, cap=False); u = norm(np.cross(d, [0, 0, 1] if abs(d[2]) < .9 else [1, 0, 0])); w = np.cross(d, u); return Sit(c+S.V[:, :1]*u+S.V[:, 1:2]*w+S.V[:, 2:]*d, S.F).ven()
def zavrene(p, f, x, z, r, uz="hlava", c=TMA):
    """Blažené zavřené oči (oko_* oblouček dolů, rad_* nahoru)."""
    for s, n in STR:
        X = s*x; q = bod(f, X, z)
        for u, k in (("oko_"+n, -1), ("rad_"+n, 1)): p.uzel(u, q, uz); p.dej(u, obly_pas(f, [(X-r*1.1, z-k*r*.35), (X-r*.6, z+k*r*.30), (X, z+k*r*.52), (X+r*.6, z+k*r*.30), (X+r*1.1, z-k*r*.35)], r*.26, .003, seg=6, n=3), ploch(c), M, 0)
def pacicka(p, c, r, cp=None, prsty=3, res=.014):
    """Kulatá tlapka bez palce s náznakem prstů."""
    for s, n in STR:
        q = v3(p.W)*[s, 1, 1]; F = [ell(q+v3((0, -.1, -.6))*r, v3((1.0, 1.0, 1.05))*r)]+[ell(q+v3(((i-(prsty-1)/2)*.62, -.45, -1.25))*r, r*.46) for i in range(prsty)]; hl(p, "dlan_"+n, un(.25*r, *F), q-2.2*r, q+1.3*r, c, res, .45, 0)

# ---------- postavy ----------
def sova():
    p = kostra(.19, .46, .83, ruka=(.285, -.03, .285), noha=(.095, -.03, .035)); HN = mal("#b9713f", "#8f4f2e", "#cf8a50", sum_=0); TM = mal("#8a4c2e", "#6d3826", sum_=0)
    t = un(.05, ell((0, 0, .27), (.235, .215, .215)), ell((0, 0, .42), (.215, .200, .150))); hl(p, "telo", t, (-.27, -.25, .03), (.27, .25, .60), HN, .020, .5); p.dej("telo", nalep(t, kruh(0, .27, .160, .185, 24), .005, 5), mal("#ffe6b8", "#f3cd90", sum_=0), M, .2)
    for x, z in ((-.062, .33), (.062, .33), (0, .255), (-.075, .195), (.075, .195)): p.dej("telo", obly_pas(nafoukni(t, .004), [(x-.030, z+.012), (x, z-.014), (x+.030, z+.012)], .008, .001, n=3), ploch("#cf8a50"), M, 0)
    f = un(.045, ell((0, 0, .615), (.262, .228, .195)), *[cara([(s*.150, .0, .74), (s*.215, .0, .825), (s*.262, .005, .872)], [.075, .042, .012], .02) for s in (1, -1)]); hl(p, "hlava", f, (-.32, -.26, .40), (.32, .26, .91), HN, .020, .5)
    # obří brýle
    p.uzel("dar_bryle", (0, -.2, .62), "hlava"); BR = mal("#e8443a", "#b52f3a", "#ff7a62", sum_=0)      # brýle od Kubíka
    for s, n in STR: p.dej("hlava", nalep(f, kruh(s*.118, .620, .108, .108, 24), .005, 4), ploch("#fff6dc"), M, 0); p.dej("dar_bryle", hadice(okolo(f, s*.118, .620, .118, 25, .020), .0195, 7, 1, False, konec=False), BR, M, 0)
    p.dej("dar_bryle", hadice([bod(nafoukni(f, .022), x, .632+.012*(1-abs(x)/.02)) for x in (-.02, 0, .02)], .017, 6, 2), BR, M, 0)
    oci(p, nafoukni(f, .006), .110, .618, .046, .064, lesk=1.15); hl(p, "hlava", cara([(0, -.215, .560), (0, -.258, .545), (0, -.262, .500)], [.030, .028, .008], .01), (-.06, -.32, .47), (.06, -.17, .62), mal("#ff9430", "#ef6f28", sum_=0), .010, .6, 0); pusa(p, f, .487, .036, .036, prohn=.06)
    for s in (1, -1): hl(p, "hlava", cara([(s*.045, -.205, .762), (s*.115, -.190, .788), (s*.205, -.140, .772)], [.012, .024, .010], .02), (s*.12-.13, -.27, .68), (s*.12+.13, -.07, .85), TM, .012, .5, 0)
    K = v3((.03, .02, .800)); p.uzel("v_cepicka", K, "hlava"); CE = mal("#2f8f9d", "#23707f", "#57b9c0", sum_=0); hl(p, "v_cepicka", un(.03, pru(.012, ell((.03, .02, .805), (.105, .100, .085)), rov((0, 0, .805), (0, 0, -1))), cara([(.035, .025, .87), (.060, .030, .925), (.105, .030, .940)], [.040, .026, .014], .02)), (-.10, -.10, .78), (.15, .15, .97), CE, .012, .5, 0); p.dej("v_cepicka", elip((.120, .030, .930), .028, sub=2), mal("#ffd866", sum_=0), M, 0); p.dej("v_cepicka", hadice([(.03+math.sin(a)*.104, .02-math.cos(a)*.099, .808) for a in np.linspace(0, 2*PI, 21)], .017, 6, 1, False, konec=False), mal("#57b9c0", sum_=0), M, 0)
    for s, n in STR:
        q = v3(p.W)*[s, 1, 1]; hl(p, "dlan_"+n, un(.018, ell(q+[0, 0, -.045], (.038, .078, .085)), *[ell(q+[0, y, z], (.026, .036, .062)) for y, z in ((-.055, -.115), (0, -.140), (.055, -.115))]), q-[.07, .12, .23], q+[.07, .12, .07], TM, .013, .45, 0)
        x, y, z = v3(p.N)*[s, 1, 1]; hl(p, "bota_"+n, un(.012, ell((x, y, .038), (.030, .030, .036)), *[kap((x, y, .026), (x+a, y-.082, .020), .023, .018) for a in (-.045, 0, .045)]), (x-.09, y-.13, -.01), (x+.09, y+.05, .09), mal("#ff9430", "#ef6f28", sum_=0), .011, .5, 0)
    hotovo(p, .3)
def jezibaba():
    p = kostra(.30, (0, -.13, .73), (0, -.10, 1.10), ruka=(.30, -.16, .33), noha=(.10, -.02, .05)); SA = mal("#7d52b0", "#573682", "#9a70cc", sum_=0); KU = mal("#eccf9c", "#d9ab7c", sum_=0); g = -.18
    t = pru(.03, un(.07, ell((0, 0, .27), (.265, .245, .25)), ell((0, .02, .50), (.185, .175, .22)), ell((0, .085, .660), (.155, .150, .125))), lambda P: .135-.27*P[:, 1]-P[:, 2]); hl(p, "telo", t, (-.32, -.30, .03), (.32, .30, .84), SA, .022, .5)
    p.dej("telo", pas_s(t, -.125, .125, lambda x: .53-1.2*x*x, lambda x: .235+.10*(x/.125)**4), mal("#ffb84a", "#f0963a", sum_=0), M, .2)
    c = v3((0, -.155, .915)); f = un(.05, ell(c, (.195, .180, .165)), ell(c+[0, -.03, -.07], (.165, .150, .105))); hl(p, "hlava", f, c-.27, c+.27, KU, .019, .5, .2)
    hl(p, "hlava", cara([c+[0, -.16, .015], c+[0, -.265, .030], c+[.0, -.345, -.010], c+[0, -.365, -.075]], [.040, .058, .052, .026], .02), c+[-.09, -.46, -.13], c+[.09, -.10, .12], mal("#ff9f7c", "#ee7d62", sum_=0), .014, .5, 0); p.dej("hlava", elip(c+[.045, -.285, .055], .013, sub=2), mal("#8a5a44", sum_=0), M, 0)
    oci(p, f, .088, c[2]+.045, .030, .038, lesk=1.1); tvare(p, f, .135, c[2]-.045, "#ff8f80", (.030, .020)); oboci(p, f, .092, c[2]+.105, "#9b93a8", .036, .013, .010)
    pusa(p, f, c[2]-.098, .096, .056, prohn=.10); pas(p, f, .040, .070, lambda x: c[2]-.076, lambda x: c[2]-.128, "#fffbe6", .012, "hlava", 6, 2, vys=.8)
    sf = nafoukni(f, .026); sat_ = pru(.03, sf, lambda P: -ell(c+[0, -.20, -.015], (.170, .155, .148))(P)); CR = mal("#e8413f", "#c02c3c", "#ff6a58", sum_=0); hl(p, "hlava", sat_, c-.28, c+.28, CR, .020, .5, .2)
    for az, el in ((-28, 58), (28, 58), (0, 88), (-70, 30), (70, 30), (-115, 35), (115, 35), (180, 30), (-82, -8), (82, -8), (-140, 0), (140, 0), (-60, 68), (150, 60), (-150, 60)): tecka(p, "hlava", sf, c, az, el, .026, "#fff6e6", .003)
    k = c+v3((0, -.115, -.185)); p.uzel("v_uzel", k, "hlava"); hl(p, "v_uzel", un(.015, ell(k, .034), *[cara([k, k+[s*.055, -.02, -.030], k+[s*.075, -.025, -.085]], [.020, .034, .018], .01) for s in (1, -1)]), k-.13, k+.13, CR, .013, .5, 0)
    q = c+v3((0, .165, -.03)); p.uzel("v_cip", q, "hlava"); hl(p, "v_cip", cara([q, q+[0, .075, -.045], q+[.01, .125, -.125]], [.085, .062, .018], .03), q-.20, q+.20, CR, .017, .5, 0)
    palcak(p, KU, .060, .015, 3); bota(p, "#40304f", (.058, .100, .046), spic=.045); hotovo(p, .35)
def pas_s(f, x0, x1, hor, dol, off=.005, n=14, m=8):
    X = np.linspace(x0, x1, n); Q = A([[x, 0, hor(x)+(dol(x)-hor(x))*j/m] for x in X for j in range(m+1)]); P = promit(f, Q, v3((0, -1, 0)), 1.); P = P+gradient(f, P)*off
    S = Sit(P, [(i*(m+1)+j+1, (i+1)*(m+1)+j+1, (i+1)*(m+1)+j, i*(m+1)+j) for i in range(n-1) for j in range(m)]); return S if S.normaly()[(m+1)*(n//2)+1][1] < 0 else S.otoc()
def zajic():
    p = kostra(.17, .45, .74, ruka=(.185, -.06, .27), noha=(.085, 0, .045)); H = mal("#d2a377", "#b98258", "#e0b78c", sum_=0); SV_ = mal("#fff1d8", "#f3d9b4", sum_=0)
    t = un(.05, ell((0, 0, .225), (.190, .175, .180)), kap((0, 0, .28), (0, 0, .47), .115, .080)); hl(p, "telo", t, (-.23, -.22, .02), (.23, .22, .58), H, .018, .5); p.dej("telo", nalep(t, kruh(0, .235, .120, .145, 22), .005, 4), SV_, M, .2); p.dej("telo", elip((0, .180, .175), (.062, .058, .062), sub=3), SV_, M, 0)
    f = un(.05, ell((0, 0, .600), (.160, .152, .150)), ell((0, -.02, .555), (.168, .145, .100))); hl(p, "hlava", f, (-.21, -.21, .42), (.21, .19, .78), H, .017, .5)
    g = un(.02, *[ell((s*.036, -.148, .548), (.052, .040, .042)) for s in (1, -1)]); hl(p, "hlava", g, (-.11, -.22, .48), (.11, -.08, .61), SV_, .012, .5, 0); oci(p, f, .074, .635, .027, .042); tvare(p, f, .128, .575); p.dej("hlava", elip((0, -.186, .582), (.024, .018, .017), sub=2), mal("#ff7f8c", sum_=0), M, 0); oboci(p, f, .076, .700, "#8f5f3c", .022, .007, -.008)
    u = ell((0, -.02, .510), (.120, .150, .075)); pusa(p, un(.03, f, u), .512, .040, .050, prohn=.02)
    for s in (1, -1): p.dej("hlava", kvader((s*.0165, -.186, .502), (.030, .014, .046), .006, 2), mal("#fffdf0", "#f0e6d0", sum_=0), M, 0)
    for s, n in STR:
        a = v3((s*.062, .015, .725)); b = a+v3((s*(.030 if s > 0 else .055), .020, .195)); c = b+(v3((.020, .035, .235)) if s > 0 else v3((-.150, .010, .120))); p.uzel("v_ucho_"+n, a, "hlava"); p.uzel("v_spicka_"+n, b, "v_ucho_"+n)
        pl = lambda P0, P1, r0, r1: (lambda P: kap(P0*[1, .5, 1], P1*[1, .5, 1], r0, r1)(P*[1, 2., 1])*.6) # zploštělá kapsle
        pl2 = lambda A0, A1, r0, r1: (lambda F: (lambda P: F(P*v3((1, 1.9, 1)))*.62))(kap(A0*[1, 1.9, 1], A1*[1, 1.9, 1], r0, r1)); e1 = pl2(a, b, .042, .058); e2 = pl2(b, c, .058, .026)
        hl(p, "v_ucho_"+n, e1, np.minimum(a, b)-.09, np.maximum(a, b)+.09, H, .014, .45, 0); hl(p, "v_spicka_"+n, e2, np.minimum(b, c)-.09, np.maximum(b, c)+.09, H, .014, .45, 0)
        for uz, e, A0, A1, r0, r1 in (("v_ucho_"+n, e1, a, b, .022, .034), ("v_spicka_"+n, e2, b, c, .034, .010)): d = norm((A1-A0)*[1, 0, 1]); q = v3((d[2], 0, -d[0])); O = [A0+q*r0, A1+q*r1, A1+d*r1*.6, A1-q*r1, A0-q*r0, A0-d*r0*.4]; p.dej(uz, nalep(e, [(o[0], o[2]) for o in O], .004, 3), ploch("#ff9f9c"), M, 0)
    # kapsa od Aničky a mrkev v ní
    p.uzel("dar_kapsa", (0, -.17, .19), "telo"); KA = mal("#3f7ad6", "#2c57a6", "#6a9fee", sum_=0); p.dej("dar_kapsa", nalep(t, [(-.098, .262), (0, .256), (.098, .262), (.094, .175), (.066, .118), (0, .104), (-.066, .118), (-.094, .175)], .024, 5), KA, M, 0); p.dej("dar_kapsa", hadice([bod(nafoukni(t, .024), x, .254-.006*(1-abs(x)/.098)) for x in np.linspace(-.094, .094, 9)], .010, 6, 2), mal("#a9cbff", sum_=0), M, 0)
    p.uzel("dar_mrkev", (0, -.19, .25), "telo"); mk = bod(t, 0, .27); p.dej("dar_mrkev", elip((0, mk[1]+.012, .282), (.044, .034, .070), sub=3), mal("#ff8a2c", "#ee6a26", "#ffa850", sum_=0), M, 0)
    for x, z in ((-.034, .392), (0, .410), (.034, .392)): p.dej("dar_mrkev", hadice([(x*.2, mk[1]+.012, .340), (x*.7, mk[1]+.004, .375), (x, mk[1]-.004, z+.015)], [.013, .015, .005], 6, 3), mal("#5fae3a", sum_=0), M, 0)
    pacicka(p, H, .046); bota(p, H, (.060, .115, .048), "#fff1d8"); hotovo(p, .3)
def jezek():
    p = kostra(.13, .285, .52, ruka=(.092, -.215, .222), noha=(.070, -.03, .035)); KR = mal("#ffe2b8", "#f2c48e", sum_=0); HN = mal("#8a5a48", "#5f3c3c", "#a8735a", sum_=0)
    t = ell((0, 0, .215), (.190, .180, .180)); hl(p, "telo", t, (-.22, -.21, .02), (.22, .21, .42), KR, .018, .5)
    f = un(.05, ell((0, -.01, .350), (.190, .175, .160)), kap((0, -.12, .325), (0, -.235, .330), .070, .026)); hl(p, "hlava", f, (-.22, -.29, .17), (.22, .19, .53), KR, .017, .5); p.dej("hlava", elip((0, -.262, .338), (.028, .024, .025), sub=2), mal(TMA, sum_=0), M, 0)
    oci(p, f, .080, .375, .025, .038, lesk=1.1); tvare(p, f, .118, .312, "#ff8a7c", (.036, .024)); oboci(p, f, .082, .436, "#6d4540", .020, .007, -.010); pusa(p, f, .285, .022, .030, prohn=.06)
    p.uzel("v_bodliny", (0, .02, .32), "hlava"); C = v3((0, .035, .300)); sk = pru(.03, ell(C, (.212, .200, .215)), lambda P: -ell((0, -.20, .315), (.185, .215, .160))(P), rov((0, -.02, .16), (0, -.35, -1))); hl(p, "v_bodliny", sk, (-.25, -.22, .06), (.25, .27, .55), HN, .020, .5, 0)
    rng = np.random.default_rng(4); N = 92; L = []
    for i in range(N):
        z = 1-2*(i+.5)/N; a = i*2.39996; d = v3((math.sqrt(1-z*z)*math.cos(a), math.sqrt(1-z*z)*math.sin(a), z)); q = C+d*v3((.200, .188, .203))
        if sk(q[None])[0] > .012 or d[2] < -.62 or d[1] < -.45 and d[2] < .55: continue
        d = norm(d+v3((0, .45, .10))+rng.normal(0, .07, 3)); L.append(kuzel(q-d*.02, d, .036, .125 if i % 3 else .145))
    p.dej("v_bodliny", spoj(*L), lambda P, N: (lambda k: L3("#7a4c42")*(1-k)+L3("#ffd9a0")*k)(hlad(.235, .325, np.linalg.norm((P-C)/[.98, .95, 1], axis=1))[:, None]), M, 0)
    q = v3((.055, .06, .545)); p.uzel("v_list", q, "v_bodliny"); listek("v_list", p, q+[0, 0, -.01], (.7, -.3, .75), .045, .13, mal("#8ccf3f", "#5fae3a", sum_=0), (-.5, -.6, .6), .010, .25, .5, .015)
    pacicka(p, "#e0a070", .030, res=.010); bota(p, "#e0a878", (.042, .062, .034)); hotovo(p, .25, .08)
def zaba():
    p = kostra(.35, .485, .73, ruka=(.235, -.10, .22), noha=(.190, -.06, .028)); Z = mal("#93dc3e", "#5cb53a", "#b6ee5c", sum_=0); BR = mal("#f8f4b0", "#e6dc84", sum_=0)
    t = un(.04, ell((0, 0, .395), (.150, .130, .125)), ell((0, 0, .47), (.110, .100, .08))); hl(p, "telo", t, (-.19, -.17, .24), (.19, .17, .58), Z, .017, .5); p.dej("telo", nalep(t, kruh(0, .385, .100, .095, 20), .005, 4), BR, M, .2)
    f = un(.05, ell((0, 0, .610), (.285, .220, .125)), ell((0, -.02, .575), (.270, .205, .090))); hlv = un(.045, f, *[ell((s*.150, -.035, .720), .082) for s in (1, -1)]); hl(p, "hlava", hlv, (-.33, -.27, .44), (.33, .25, .84), Z, .019, .5)
    E_ = {n: ell((s*.150, -.055, .728), .078) for s, n in STR}
    for s, n in STR: p.uzel("v_oko_"+n, (s*.150, -.02, .70), "hlava")
    oci(p, E_, .150, .735, .054, .056, belmo="#fffdf0", zor=.62, kouk=(-.12, 0), rodice={"l": "v_oko_l", "p": "v_oko_p"}); tvare(p, f, .225, .625, "#ff9a6a", (.034, .022))
    for s in (1, -1): p.dej("hlava", elip((s*.022, -.222, .640), (.006, .005, .008), sub=1), ploch("#4f8f2c"), M, 0)
    pas(p, hlv, -.262, .262, lambda x: .592+.75*x*x, lambda x: .592+.75*x*x-.105*max(0, 1-(x/.262)**2)**.5, mal("#f6f2ae", "#e8de88", sum_=0), .003, "hlava", 25, 4); pusa(p, nafoukni(hlv, .004), .592, .230, .115, prohn=.047, c="#8f2440")
    for s, n in STR:
        q = v3(p.W)*[s, 1, 1]; hl(p, "dlan_"+n, un(.012, ell(q+[0, -.005, -.022], (.034, .036, .034)), *[cara([q+[0, y*.5, -.03], q+[0, y, -.075]], [.015, .015], .01) for y in (-.045, 0, .045)], *[ell(q+[0, y, -.085], .021) for y in (-.050, 0, .050)]), q-[.07, .10, .13], q+[.07, .10, .05], Z, .0105, .45, 0)
        x, y, z = v3(p.N)*[s, 1, 1]; hl(p, "bota_"+n, un(.02, ell((x, y, .034), (.036, .036, .034)), *[kap((x, y, .022), (x+a, y-.130+abs(a)*.4, .016), .024, .020) for a in (-.070, 0, .070)], ell((x, y-.055, .014), (.060, .070, .012))), (x-.13, y-.18, -.01), (x+.13, y+.06, .09), Z, .012, .45, 0)
    hotovo(p, .3)
def permonik():
    p = kostra(.21, .44, .86, ruka=(.250, -.05, .270), noha=(.090, 0, .045)); KU = mal("#f7c39a", "#e8a27c", sum_=0); VO = mal("#f0e2cc", "#cdb79f", "#fff4e2", sum_=0); MO = mal("#3f68b8", "#2c4c92", sum_=0)
    t = un(.04, ell((0, 0, .300), (.205, .185, .170)), kap((0, 0, .34), (0, 0, .45), .13, .09)); hl(p, "telo", t, (-.24, -.22, .10), (.24, .22, .56), MO, .018, .5)
    f = un(.04, ell((0, 0, .600), (.190, .175, .165)), ell((0, -.01, .55), (.185, .165, .11))); hl(p, "hlava", f, (-.23, -.21, .40), (.23, .20, .79), KU, .018, .5)
    for s in (1, -1): hl(p, "hlava", ell((s*.190, .01, .600), (.034, .032, .045)), (s*.19-.06, -.05, .53), (s*.19+.06, .07, .67), KU, .013, .5, 0)
    oci(p, f, .078, .632, .025, .038); tvare(p, f, .130, .585); nosik(p, f, .590, (.056, .052, .046), "#ff9470", y=-.018)
    for s in (1, -1): hl(p, "hlava", cara([(s*.030, -.180, .688), (s*.085, -.178, .708), (s*.140, -.135, .690)], [.014, .022, .012], .015), (s*.085-.09, -.24, .64), (s*.085+.09, -.08, .76), VO, .011, .5, 0)
    hl(p, "hlava", un(.012, *[cara([(s*.020, -.200, .548), (s*.090, -.200, .530), (s*.160, -.150, .548), (s*.190, -.140, .590)], [.030, .038, .024, .007], .015) for s in (1, -1)]), (-.25, -.27, .46), (.25, -.05, .64), VO, .013, .5, 0)
    # vousy až na zem
    p.uzel("v_vousy", (0, -.11, .555), "hlava"); b = un(.05, ell((0, -.115, .500), (.185, .095, .100)), ell((0, -.160, .360), (.160, .080, .170)), cara([(0, -.180, .24), (.015, -.190, .13), (.045, -.200, .055)], [.115, .075, .030], .03)); hl(p, "v_vousy", b, (-.23, -.30, -.01), (.23, .02, .62), VO, .019, .5, .25); pusa(p, b, .468, .042, .046, uz="v_vousy", prohn=.05)
    ZL = mal("#ffc42e", "#ef9726", "#ffe06a", sum_=0); hel = un(.014, pru(.012, ell((0, .01, .690), (.208, .198, .200)), rov((0, 0, .695), (0, 0, -1))), pru(.006, ell((0, -.020, .705), (.238, .245, .034)), rov((0, 0, .694), (0, 0, -1)))); hl(p, "hlava", hel, (-.27, -.29, .66), (.27, .27, .92), ZL, .017, .5, 0); p.dej("hlava", hadice([(0, .01-math.cos(a)*.200, .690+math.sin(a)*.203) for a in np.linspace(.85, 2.6, 9)], .020, 7, 1, False), ZL, M, 0)
    hl(p, "hlava", kap((0, -.170, .790), (0, -.222, .795), .050, .054), (-.08, -.30, .71), (.08, -.10, .87), mal("#8b95a8", "#656e84", sum_=0), .012, .5, 0); p.dej("hlava", elip((0, -.256, .797), (.043, .026, .043), sub=3), mal("#fff6b0", "#ffe66a", sum_=0), SV, 0)
    palcak(p, "#c9683a", .054, .014); bota(p, "#6d4230", (.066, .092, .052), "#e9c08a"); hotovo(p, .35)
def snehulak():
    p = kostra(.13, .775, 1.17, ruka=(.40, -.08, .70)); SN = mal("#eef6ff", "#bcd4f2", "#ffffff", sum_=0, z=(0, .9)); SN2 = lambda a, b: mal("#eef6ff", "#c3d9f4", "#ffffff", sum_=0, z=(a, b)); UH = mal("#3a3350", "#282238", sum_=0)
    t = pru(.03, ell((0, 0, .245), (.305, .290, .265)), lambda P: -P[:, 2]+.002); hl(p, "telo", t, (-.35, -.33, -.02), (.35, .33, .54), SN2(0, .5), .024, .5); p.uzel("v_stred", (0, 0, .33), "telo"); g = ell((0, 0, .595), (.225, .215, .200)); hl(p, "v_stred", g, (-.26, -.25, .37), (.26, .25, .82), SN2(.4, .8), .021, .5)
    for z in (.68, .59, .50): p.dej("v_stred", elip(bod(g, 0, z), (.025, .017, .025), sub=2), UH, M, 0)
    f = ell((0, 0, .945), (.192, .182, .178)); p.dej("hlava", koule(3).pos((0, 0, .945), m=(.192, .182, .178)), SN2(.75, 1.12), M, .2); oci(p, f, .072, .985, .026, .036); tvare(p, f, .125, .925, "#ff9fae", (.032, .020)); pusa(p, f, .885, .066, .058, prohn=.10); oboci(p, f, .076, 1.040, "#3a3350", .024, .008, -.006)
    tvar(p, f, 0, .943, .017, .017, "#a9c4ea", .003, n=12, k=1); p.uzel("dar_nos", (0, -.17, .943), "hlava"); MR = [(0, -.160, .943), (0, -.240, .946), (.004, -.330, .940), (.012, -.410, .925)]; p.dej("dar_nos", hadice(MR, [.044, .036, .024, .005], 10, 5), mal("#ff8a2c", "#ee6a26", "#ffa850", sum_=0), M, 0)
    for i, y in ((0, -.225), (1, -.285), (2, -.340)): p.dej("dar_nos", hadice([(math.cos(a)*(.036-.0085*i), y, .945+math.sin(a)*(.036-.0085*i)) for a in np.linspace(.3, 2.4, 6)], .0035, 4, 1, False), ploch("#d9581e"), M, 0)
    # hrnec nakřivo, šála
    K = v3((.015, .01, 1.075)); R = (4, -13, 0); T = rotm(R); p.uzel("v_hrnec", K, "hlava"); HR = mal("#e24b4b", "#b8323f", "#ff7a68", sum_=0); p.dej("v_hrnec", rot_t(hl_prof([(.165, -.02), (.190, -.018), (.196, -.002), (.176, .012), (.176, .07), (.172, .150), (.150, .175), (.06, .184), (0, .185)], 3), 26, K, R), HR, M, 0)
    for s in (1, -1): p.dej("v_hrnec", hadice([K+T @ v3(q) for q in ((s*.165, 0, .060), (s*.232, 0, .066), (s*.240, 0, .112), (s*.165, 0, .125))], .017, 7, 4), mal("#5b3a4c", sum_=0), M, 0)
    for a in (-34, 6, 44, 180, 130, -130): d = T @ v3((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)); c = K+T @ v3((0, 0, .092)); p.dej("v_hrnec", nalep(lambda P: np.linalg.norm(np.cross(P-K, T @ v3((0, 0, 1))), axis=1)-.176, kruh(0, 0, .024, .024, 12), .003, 1, smer=d, stred=c), ploch("#fff3dc"), M, 0)
    MOD = ("#ff8f2e", "#e4502e"); r_ = .158; p.uzel("dar_sala", (0, 0, .785), "hlava")      # šála od Lucinky
    for i in range(16): a0, a1 = 2*PI*i/16, 2*PI*(i+1)/16; p.dej("dar_sala", hadice([(math.sin(a)*r_, -math.cos(a)*r_*.96, .785) for a in np.linspace(a0, a1, 4)], .050, 9, 1, False, .85, nor=(0, 0, 1), konec=False), mal(MOD[i % 2], sum_=0), M, .2)
    q = v3((.095, -.165, .775)); p.uzel("v_sala", q, "dar_sala"); C = krivka([q+[-.01, .02, .01], q+[.010, -.050, -.050], q+[.030, -.075, -.150], q+[.045, -.070, -.250]], 4)
    for i in range(6): p.dej("v_sala", hadice(C[i*2:i*2+3], .046, 9, 1, False, .42, nor=(.2, 1, .2)), mal(MOD[(i+1) % 2], sum_=0), M, 0)
    VE = mal("#8a5a3c", "#6b4230", sum_=0)
    for s, n in STR: q = v3(p.W)*[s, 1, 1]; p.dej("dlan_"+n, spoj(*[hadice([q+[0, 0, .015], q+[s*.004, y*.45, -.05], q+[s*.010, y, -.05-L]], [.020, .015, .007], 7, 3) for y, L in ((-.060, .045), (.004, .085), (.060, .040))]), VE, M, 0)
    hotovo(p, .3)
def princezna():
    p = kostra(.43, .775, 1.135, ruka=(.235, -.04, .47), noha=(.080, -.01, .05)); SA = mal("#27b5a6", "#178a8c", "#48d0bc", sum_=0); KU = mal("#fcd0ae", "#efac88", sum_=0); VL = mal("#e2602e", "#b93f22", "#f58a48", sum_=0, z=(.60, 1.20)); KRE = mal("#fff0d2", "#ecd3a4", sum_=0)
    t = un(.03, ell((0, 0, .50), (.098, .088, .075)), kap((0, 0, .55), (0, 0, .70), .080, .072)); hl(p, "telo", t, (-.14, -.13, .40), (.14, .13, .80), SA, .015, .55); hl(p, "telo", kap((0, 0, .70), (0, 0, .84), .036, .038), (-.06, -.06, .64), (.06, .06, .90), KU, .013, .5, 0); p.dej("telo", hadice([(math.sin(a)*.082, -math.cos(a)*.078, .728-.020*math.cos(a)) for a in np.linspace(0, 2*PI, 21)], .022, 7, 1, False, konec=False), KRE, M, 0)
    # moc velké šaty: sukně se vleče, vpředu je podkasaná
    p.uzel("v_sukne", (0, 0, .565), "telo"); su = lambda u, v: (lambda a: (lambda r, z: np.stack([np.sin(a)*r, -np.cos(a)*r*.96, z], 1))(.086+(.225+.018*np.cos(a*6))*v**.72, .575-v*(.46-.115*np.clip(np.cos(a-.55), 0, 1)**3)))(u*2*PI); p.dej("v_sukne", plocha(lambda u, v: su(u, v*.90), 42, 7, True, .014, ven=-1), SA, M, .3); p.dej("v_sukne", hadice([su(A([u]), A([.93]))[0] for u in np.linspace(0, 1, 37)], .030, 7, 1, False, konec=False), KRE, M, 0)
    q = su(A([.55/2/PI]), A([.86]))[0]+[0, -.02, .02]; p.dej("v_sukne", elip(q, (.030, .024, .030), sub=2), mal("#ffcf3f", sum_=0), M, 0); [hl(p, "v_sukne", cara([q, q+[s*.045, -.018, .018], q+[s*.070, -.015, -.012]], [.014, .026, .016], .01), q-.11, q+.11, mal("#ffcf3f", "#eea524", sum_=0), .012, .5, 0) for s in (1, -1)]
    f = un(.05, ell((0, 0, .975), (.162, .150, .152)), ell((0, -.015, .930), (.155, .140, .105))); hl(p, "hlava", f, (-.21, -.20, .79), (.21, .18, 1.15), KU, .017, .5, .2); oci(p, f, .068, .985, .026, .041); tvare(p, f, .115, .935); nosik(p, f, .952, (.018, .017, .016), "#f59a78"); pusa(p, f, .905, .044, .046, prohn=.12, sklon=.22)
    for s in (1, -1):
        for x, z in ((.085, .948), (.106, .957), (.098, .934)): tvar(p, f, s*x, z, .0052, .0052, "#c9744c", .005, n=8, k=1)
        p.dej("hlava", obly_pas(f, [(s*.040, 1.046 if s > 0 else 1.036), (s*.066, 1.068 if s > 0 else 1.044), (s*.096, 1.060 if s > 0 else 1.032)], [.004, .0085, .004], .003, seg=6, n=3), ploch("#a8401f"), M, 0)
    cap = pru(.03, nafoukni(f, .026), lambda P: -un(.03, ell((-.03, -.19, .945), (.150, .150, .120)), ell((.05, -.19, .935), (.120, .140, .095)))(P), rov((0, 0, .89), (0, .35, -1))); hl(p, "hlava", cap, (-.22, -.21, .80), (.22, .21, 1.18), VL, .017, .5, 0)
    p.uzel("v_vlasy", (0, .06, 1.00), "hlava"); L = [ell((0, .085, .94), (.185, .115, .19)), ell((0, .100, .80), (.170, .095, .16))]
    for a, z, d, dz, r in ((78, 1.05, .10, .06, .050), (-78, 1.04, .11, .03, .050), (100, .92, .12, .00, .055), (-100, .90, .12, .03, .055), (92, .78, .12, -.05, .055), (-92, .77, .12, -.03, .055), (140, 1.08, .10, .08, .055), (-145, 1.06, .11, .06, .055), (125, .68, .09, -.10, .055), (-128, .68, .09, -.11, .055), (180, .70, .07, -.14, .065), (180, .95, .11, .02, .06)): a = math.radians(a); o = v3((math.sin(a)*.135, .055-math.cos(a)*.085, z)); d_ = v3((math.sin(a)*d, -math.cos(a)*d*.8, dz)); L.append(cara([o, o+d_*.6+[0, 0, -.012], o+d_*1.15], [r, r*.62, .008], .02))
    hl(p, "v_vlasy", un(.022, *L), (-.34, -.12, .48), (.34, .32, 1.24), VL, .024, .5, .2)
    p.uzel("v_ofina", (.02, -.06, 1.11), "hlava"); hl(p, "v_ofina", un(.02, cara([(.03, -.075, 1.115), (-.055, -.140, 1.095), (-.130, -.135, 1.045)], [.050, .044, .010], .02), cara([(.03, -.075, 1.115), (.095, -.130, 1.080), (.140, -.120, 1.020)], [.044, .034, .008], .02), cara([(.02, -.03, 1.12), (.045, -.050, 1.175), (.100, -.055, 1.205)], [.040, .026, .007], .02), cara([(-.02, -.01, 1.12), (-.055, -.010, 1.175), (-.060, -.02, 1.215)], [.038, .022, .006], .02)), (-.19, -.21, .97), (.20, .06, 1.25), VL, .015, .5, 0)
    q = v3((-.150, .03, 1.09)); listek("v_vlasy", p, q, (-.6, -.5, .55), .034, .10, mal("#8ccf3f", "#5fae3a", sum_=0), (-.3, -1, .4), .008, .25, .5, .01)
    KO = v3((.03, .0, 1.125)); T = rotm((-6, 10, 0)); p.uzel("dar_koruna", KO, "hlava"); ZL = mal("#ffcf3a", "#eea022", "#ffe88a", sum_=0); koruna(p, "dar_koruna", KO, T, .085, .040, .050, ZL, 5, "#ff5a78")
    for s, n in STR: q = v3(p.W)*[s, 1, 1]; p.dej("dlan_"+n, rot_t([(.040, .045), (.058, .01), (.078, -.035), (.082, -.045), (.070, -.043), (.045, .0)], 16, q, cap=False), SA, M, 0); p.dej("dlan_"+n, hadice([q+[math.sin(a)*.079, -math.cos(a)*.079, -.042] for a in np.linspace(0, 2*PI, 17)], .014, 6, 1, False, konec=False), KRE, M, 0)
    p.W = v3(p.W)+[0, 0, -.018]; palcak(p, KU, .044, .013); bota(p, "#7d4a30", (.062, .098, .050), "#e9c08a"); hotovo(p, .3)
def koruna(p, uz, K, T, r, h, sp, c, n=5, kam="#ff5a78", roz=1.12, tl=.012):
    """Zlatá koruna: prstenec s n oblými špičkami a kuličkami."""
    fn = lambda u, v: K+(lambda a, z: np.stack([np.sin(a)*r*(1+(roz-1)*z/(h+sp)), -np.cos(a)*r*(1+(roz-1)*z/(h+sp)), z], 1))(u*2*PI, v*(h+sp*(np.abs(np.cos(u*PI*n))**1.4))) @ T.T; p.dej(uz, plocha(fn, n*8, 5, True, tl), c, M, 0)
    for i in range(n): a = 2*PI*i/n; k = roz; p.dej(uz, elip(K+T @ v3((math.sin(a)*r*k, -math.cos(a)*r*k, h+sp+.006)), r*.135, sub=2), c, M, 0); a += PI/n; p.dej(uz, elip(K+T @ v3((math.sin(a)*r*1.05, -math.cos(a)*r*1.05, h*.52)), (r*.13, r*.13, r*.13), sub=2), mal(kam, sum_=0), M, 0)
def kral():
    p = kostra(.40, .845, 1.19, ruka=(.330, -.06, .52), noha=(.105, -.01, .05)); KU = mal("#f8c6a0", "#e9a47e", sum_=0); FI = mal("#8a4fc0", "#643394", "#a672d8", sum_=0); BI = mal("#fff4e2", "#dccbb6", sum_=0); ZL = mal("#ffcf3a", "#eea022", "#ffe88a", sum_=0)
    t = un(.07, ell((0, 0, .505), (.265, .245, .215)), kap((0, 0, .58), (0, 0, .84), .165, .105)); hl(p, "telo", t, (-.30, -.28, .26), (.30, .28, .98), FI, .022, .5); rr = lambda z, a: paprsek(t, v3((math.sin(a), -math.cos(a), 0))[None]+[0, 0, z], -v3((math.sin(a), -math.cos(a), 0))[None])[0]
    p.dej("telo", hadice([rr(.485, a) for a in np.linspace(0, 2*PI, 31)], .024, 7, 1, False, konec=False), ZL, M, 0); p.dej("telo", elip(rr(.485, 0), (.045, .022, .040), sub=2), mal("#ff6b5a", sum_=0), M, 0); [p.dej("telo", elip(rr(z, 0), (.019, .013, .019), sub=2), ZL, M, 0) for z in (.60, .69)]
    f = un(.05, ell((0, 0, 1.015), (.172, .160, .160)), ell((0, -.015, .965), (.172, .152, .105))); hl(p, "hlava", f, (-.22, -.21, .82), (.22, .19, 1.20), KU, .018, .5, .2); oci(p, f, .070, 1.022, .025, .036); tvare(p, f, .128, .975); nosik(p, f, .990, (.036, .034, .030), "#ff9276", y=-.012); pusa(p, f, .905, .042, .048, prohn=.05)
    hl(p, "hlava", un(.012, *[cara([(s*.018, -.180, .950), (s*.085, -.190, .925), (s*.160, -.160, .945), (s*.200, -.145, 1.005), (s*.165, -.150, 1.030)], [.024, .034, .024, .015, .008], .012) for s in (1, -1)]), (-.25, -.25, .87), (.25, -.08, 1.06), BI, .0125, .5, 0)
    hl(p, "hlava", un(.03, *[ell((s*.150, .035, .985), (.055, .10, .080)) for s in (1, -1)], ell((0, .125, .97), (.13, .06, .09))), (-.24, -.09, .86), (.24, .21, 1.09), BI, .017, .5, 0)
    KO = v3((-.010, -.006, 1.100)); T = rotm((5, -17, 0)); p.uzel("v_koruna", KO+[0, .1, .05], "hlava"); koruna(p, "v_koruna", KO, T, .186, .080, .085, ZL, 6, "#ff4f6a", 1.08, .016); p.dej("v_koruna", elip(KO+T @ v3((0, .01, .055)), (.165, .160, .085), sub=3), mal("#c8324e", "#9c2440", "#e85a6c", sum_=0), M, 0)
    # plášť s kožešinovým lemem
    p.uzel("v_plast", (0, .06, .845), "telo"); CV = mal("#e23b48", "#b02540", "#f3655e", sum_=0); pl = lambda u, v: (lambda a, r: np.stack([np.sin(a)*r*1.02, -np.cos(a)*r*1.0+.03*v, .850-.70*v], 1))(np.radians(78+204*u), .125+.245*v**.62+.014*np.cos(u*2*PI*5)*v); p.dej("v_plast", plocha(pl, 34, 9, tl=.018, ven=-1), CV, M, .3); O = [pl(A([0.]), A([v]))[0] for v in np.linspace(.04, 1, 7)]+[pl(A([u]), A([1.]))[0] for u in np.linspace(.04, .96, 22)]+[pl(A([1.]), A([v]))[0] for v in np.linspace(1, .04, 7)]; p.dej("v_plast", hadice(O, .032, 7, 1, False), BI, M, 0)
    p.dej("telo", hadice([(math.sin(a)*.135, -math.cos(a)*.130, .835-.012*math.cos(a)) for a in np.linspace(0, 2*PI, 23)], .046, 8, 1, False, konec=False), BI, M, .2)
    palcak(p, KU, .056, .014); bota(p, "#c8324e", (.058, .098, .046), spic=.03); hotovo(p, .3)
def mysak():
    p = kostra(.165, .325, .60, ruka=(.150, -.05, .185), noha=(.062, -.01, .038)); S_ = mal("#9fb0cf", "#7a8bb0", "#b8c7e0", sum_=0); RU = mal("#ff9fa8", "#ee7f90", sum_=0)
    def tr_(u, z, o=0): a = 2*PI*u; k = np.clip((z-.115)/.255, 0, 1); r = .130*np.sqrt(np.clip(1-((k-.30)/.98)**2, .02, 1))+o; return np.stack([np.sin(a)*r, -np.cos(a)*r*.93, z], 1)
    hl(p, "telo", un(.03, ell((0, 0, .160), (.118, .110, .085)), kap((0, 0, .2), (0, 0, .34), .10, .06)), (-.16, -.15, .05), (.16, .15, .42), S_, .016, .5); kruhy(p, "telo", tr_, np.linspace(.135, .355, 8), ["#f2454a", "#fff4e0"], 26, 2)
    f = un(.045, ell((0, 0, .455), (.145, .138, .128)), kap((0, -.10, .425), (0, -.215, .428), .062, .026)); hl(p, "hlava", f, (-.18, -.27, .30), (.18, .17, .61), S_, .016, .5); p.dej("hlava", elip((0, -.242, .438), (.030, .025, .026), sub=2), mal("#ff6f86", sum_=0), M, 0); oci(p, f, .064, .482, .023, .037, lesk=1.1); tvare(p, f, .100, .420, "#ff9fae", (.024, .017)); pusa(p, f, .385, .030, .036, prohn=.08); oboci(p, f, .066, .540, "#5f6e94", .018, .006, -.004)
    for s, n in STR:
        c = v3((s*.175, .025, .600)); p.uzel("v_ucho_"+n, (s*.095, .015, .535), "hlava"); e = ell(c, (.125, .036, .122)); hl(p, "v_ucho_"+n, un(.02, e, kap((s*.09, .015, .53), (s*.125, .025, .560), .035, .034)), c-.16, c+.16, S_, .017, .5, 0); p.dej("v_ucho_"+n, nalep(e, kruh(c[0], c[2], .090, .088, 22), .004, 4), RU, M, 0)
        for z, dz in ((.418, .012), (.404, -.020)): p.dej("hlava", hadice([(s*.050, -.165, z), (s*.105, -.185, z+dz*.6), (s*.155, -.180, z+dz*1.6)], [.0045, .004, .0025], 4, 2), ploch("#f4f6ff"), M, 0)
    q = v3((0, .095, .130)); p.uzel("v_ocas", q, "telo"); a = v3((.05, .235, .115)); p.uzel("v_ocasek", a, "v_ocas"); p.dej("v_ocas", hadice([q+[0, -.02, 0], q+[.01, .07, -.03], a], [.021, .019, .017], 8, 5), RU, M, 0); p.dej("v_ocasek", hadice([a, a+[.055, .045, .055], a+[.075, .045, .165], a+[.030, .040, .245], a+[.075, .035, .310]], [.017, .015, .013, .011, .006], 8, 5), RU, M, 0)
    palcak(p, "#c4d0e6", .034, .011); bota(p, "#ffb347", (.044, .070, .036), "#fff1d8"); hotovo(p, .3, .10)
def pernicek():
    p = kostra(.215, .400, .76, ruka=(.190, -.02, .235), noha=(.075, -.005, .045)); PE = mal("#c47a3c", "#a35a2c", "#d8924e", sum_=0); BI = ploch("#fff8ea"); 
    t = un(.04, ell((0, 0, .300), (.130, .088, .130)), kap((0, 0, .32), (0, 0, .42), .085, .070)); hl(p, "telo", t, (-.17, -.13, .14), (.17, .13, .52), PE, .015, .55)
    for z, c in ((.355, "#ff5a6a"), (.285, "#5fc4f0")): p.dej("telo", elip(bod(t, 0, z), (.021, .013, .021), sub=2), mal(c, sum_=0), M, 0)
    hla = un(.035, ell((0, 0, .565), (.185, .100, .160)), *[ell((s*.140, 0, .695), (.066, .055, .064)) for s in (1, -1)]); kou = [((-.214, -.02, .700), .026), ((-.196, -.02, .735), .029), ((-.160, -.02, .757), .029), ((-.120, -.02, .768), .025)]; f = pru(.004, hla, *[(lambda g: lambda P: -g(P))(kap(v3(c)*[1, 0, 1]+[0, -.1, 0], v3(c)*[1, 0, 1]+[0, .1, 0], r)) for c, r in kou])
    KO = lambda P, N: np.where((np.min([np.hypot(P[:, 0]-c[0], P[:, 2]-c[2])-r for c, r in kou], 0) < .004)[:, None], L3("#f2c482"), PE(P, N)); hl(p, "hlava", f, (-.25, -.14, .38), (.25, .14, .79), KO, .0115, .5)
    oci(p, hla, .070, .590, .026, .039); tvare(p, hla, .122, .530, "#ff7f8c", (.028, .019)); pusa(p, hla, .518, .044, .050, prohn=.10); oboci(p, hla, .072, .652, "#fff8ea", .020, .0075, -.002)
    Z = [(x, .682+(.016 if i % 2 else -.016)+.03*math.cos(x*14)) for i, x in enumerate(np.linspace(-.080, .080, 9))]; p.dej("hlava", obly_pas(hla, Z, .0105, .002, n=3), BI, M, 0); p.dej("telo", obly_pas(t, [(x, .215+(.012 if i % 2 else -.012)) for i, x in enumerate(np.linspace(-.080, .080, 9))], .009, .002, n=3), BI, M, 0)
    for s, n in STR:
        q = v3(p.W)*[s, 1, 1]; hl(p, "dlan_"+n, ell(q+[0, 0, -.024], (.044, .046, .050)), q-.09, q+.07, PE, .013, .5, 0); p.dej("dlan_"+n, hadice([q+[math.sin(a)*.042, -math.cos(a)*.042, .008+.008*math.sin(a*4)] for a in np.linspace(0, 2*PI, 17)], .0115, 6, 1, False, konec=False), BI, M, 0)
        x, y, z = v3(p.N)*[s, 1, 1]; hl(p, "bota_"+n, pru(.01, ell((x, y-.012, .046), (.056, .066, .050)), lambda P: -P[:, 2]+.001), (x-.08, y-.11, -.01), (x+.08, y+.08, .12), PE, .013, .5, 0); p.dej("bota_"+n, hadice([(x+math.sin(a)*.050, y-.008-math.cos(a)*.056, .070+.007*math.sin(a*4)) for a in np.linspace(0, 2*PI, 17)], .0115, 6, 1, False, konec=False), BI, M, 0)
    hotovo(p, .25, .10)
def vlk():
    p = kostra(.18, .98, 1.45, ruka=(.190, -.46, .125)); SE = mal("#8791b0", "#5f688a", "#9ea8c6", sum_=0); SVE = mal("#d3d9ea", "#a9b2cc", sum_=0)
    F = [ell((0, .05, .36), (.500, .430, .42)), ell((0, .04, .66), (.370, .330, .36)), ell((0, .0, .95), (.26, .23, .20)), ell((.33, -.30, .09), (.13, .20, .10)), ell((-.33, -.30, .09), (.13, .20, .10))]
    for a, z, r, L, k in ((95, .52, .42, .16, -.5), (-95, .50, .42, .16, -.5), (120, .30, .46, .15, -.35), (-120, .30, .46, .15, -.35), (75, .74, .33, .14, -.6), (-75, .74, .33, .14, -.6), (150, .60, .38, .15, -.4), (-150, .60, .38, .15, -.4), (180, .85, .28, .14, -.5), (100, .95, .24, .13, -.5), (-100, .95, .24, .13, -.5), (180, .35, .42, .14, -.3), (88, .24, .47, .13, -.25), (-88, .24, .47, .13, -.25)): a = math.radians(a); d = v3((math.sin(a), -math.cos(a), 0)); o = d*r*[1, .88, 1]+[0, .04, z]; F.append(kap(o, o+d*L+[0, 0, L*k], .085, .010))
    t = pru(.03, un(.045, *F), lambda P: -P[:, 2]+.002); hl(p, "telo", t, (-.68, -.55, -.03), (.68, .66, 1.18), SE, .038, .6)
    p.dej("telo", nalep(t, [(-.10, .92), (-.17, .78), (-.23, .74), (-.21, .58), (-.25, .50), (-.20, .36), (-.12, .24), (0, .20), (.12, .24), (.20, .36), (.25, .50), (.21, .58), (.23, .74), (.17, .78), (.10, .92), (0, .96)], .008, 6), SVE, M, .2)
    c = v3((0, -.06, 1.150)); F = [ell(c, (.250, .225, .205)), cara([c+[0, -.12, -.075], c+[0, -.33, -.085], c+[0, -.455, -.070]], [.125, .104, .080], .03)]+[cara([c+[s*.17, .02, .10], c+[s*.235, .02, .235]], [.085, .014], .02) for s in (1, -1)]+[kap(c+[s*.19, -.03, z], c+[s*(.34-.03*i), .0, z-.07], .070, .010) for s in (1, -1) for i, z in enumerate((-.03, -.12))]
    f = un(.035, *F); hl(p, "hlava", f, c-[.42, .62, .33], c+[.42, .28, .34], SE, .025, .5); sp = un(.02, ell(c+[0, -.30, -.135], (.105, .190, .055)), ell(c+[0, -.12, -.15], (.15, .14, .07))); hl(p, "hlava", sp, c-[.2, .55, .27], c+[.2, .1, .0], SVE, .021, .5, 0); p.dej("hlava", elip(c+[0, -.530, -.030], (.062, .048, .050), sub=3), mal(TMA, "#1c1522", "#5a4a66", sum_=0), M, 0)
    # rozmrzelé polozavřené oči a těžké obočí
    fo = ell(c, (.250, .225, .205)); oci(p, fo, .112, c[2]+.070, .064, .066, belmo="#fff3cf", zor=.50, kouk=(-.12, -.22), vicko=(.18, .10)); oboci(p, nafoukni(fo, .006), .114, c[2]+.100, "#434a68", .066, .025, .012)
    for s in (1, -1): p.dej("hlava", obly_pas(fo, [(s*.080, c[2]-.004), (s*.120, c[2]-.010), (s*.165, c[2]+.008)], .006, .002, n=3), ploch("#5f688a"), M, 0)
    q = c+v3((0, -.36, -.135)); p.uzel("usta", q, "hlava")
    for s in (1, -1): p.dej("usta", hadice([bod_s(sp, f, s, c, y, z) for y, z in ((-.47, -.112), (-.40, -.120), (-.30, -.112), (-.20, -.130))], [.004, .0085, .0085, .004], 6, 3), ploch("#3a2f4c"), M, 0)
    pas(p, un(.02, f, sp), .028, .056, lambda x: c[2]-.120, lambda x: c[2]-.165+20*(x-.042)**2, "#fffdf0", .006, "hlava", 5, 3)
    CE = ("#3f63c0", "#f7e3a8"); K = c+v3((0, .045, .160)); p.uzel("v_cepice", K, "hlava"); P_ = krivka([K+[0, 0, -.02], K+[.0, .01, .10], K+[.05, .02, .22], K+[.16, .02, .27]], 5); Q = krivka([P_[-1], K+[.29, .02, .24], K+[.385, .01, .10], K+[.400, .0, -.02]], 4); Rr = lambda L, a, b: np.linspace(a, b, L)
    r1 = np.interp(np.linspace(0, 1, len(P_)), [0, .35, 1], [.215, .175, .110]); r2 = np.linspace(.110, .045, len(Q)); p.uzel("v_konec", P_[-1], "v_cepice"); p.dej("v_konec", elip(P_[-1], .1095, sub=3), mal(CE[((len(P_)-1)//2) % 2], sum_=0), M, 0); pruhovana(p, "v_cepice", P_, r1, CE, 2, 18); pruhovana(p, "v_konec", Q, r2, CE[::-1] if (len(P_)-1)//2 % 2 else CE, 2, 14)
    p.dej("v_cepice", hadice([K+[math.sin(a)*.222, -math.cos(a)*.212, -.012] for a in np.linspace(0, 2*PI, 27)], .040, 8, 1, False, konec=False), mal("#fff4dc", "#e6d2a8", sum_=0), M, 0); p.dej("v_konec", elip(Q[-1]+[0, 0, -.045], .075, sub=3), mal("#fff4dc", "#e6d2a8", sum_=0), M, 0)
    q = v3((.30, .36, .10)); p.uzel("v_ocas", q, "telo"); hl(p, "v_ocas", cara([q, q+[.22, .05, .03], q+[.40, -.06, .13], q+[.46, -.14, .25]], [.075, .115, .115, .020], .04), q-[.15, .35, .16], q+[.65, .25, .45], SE, .026, .5, 0)
    pacicka(p, SE, .105, res=.022); hotovo(p, .3, .2)
def bod_s(sp, f, s, c, y, z):
    """Bod na boku čumáku ve výšce z (paprsek ze strany)."""
    return paprsek(nafoukni(un(.02, sp, f), .004), A([[s*1.2, c[1]+y, c[2]+z]]), A([[-s*1., 0, 0]]))[0]
def medved():
    p = kostra(.36, .955, 1.36, ruka=(.300, -.330, .580), noha=(.185, -.04, .070)); HN = mal("#b0713f", "#82482c", "#c98a54", sum_=0); KR = mal("#ffdca6", "#eebd7e", "#ffe9c4", sum_=0)
    t = un(.07, ell((0, .03, .560), (.385, .330, .390)), ell((0, .01, .86), (.265, .235, .20))); hl(p, "telo", t, (-.44, -.36, .12), (.44, .42, 1.10), HN, .030, .5); p.uzel("v_bricho", (0, .0, .84), "telo"); b = ell((0, -.120, .515), (.325, .295, .300)); hl(p, "v_bricho", b, (-.38, -.45, .18), (.38, .24, .90), KR, .027, .5, .15); p.dej("v_bricho", obly_pas(b, [(-.020, .475), (0, .462), (.020, .475)], .009, .002, n=3), ploch("#c98a54"), M, 0); p.dej("telo", elip((0, .34, .34), .085, sub=3), HN, M, 0)
    c = v3((0, -.03, 1.165)); f = un(.05, ell(c, (.245, .220, .200)), ell(c+[0, -.02, -.065], (.250, .210, .130))); hlv = un(.03, f, *[ell(c+[s*.185, .02, .165], (.085, .055, .085)) for s in (1, -1)]); hl(p, "hlava", hlv, c-.32, c+.32, HN, .024, .5)
    for s in (1, -1): p.dej("hlava", nalep(ell(c+[s*.185, .02, .165], (.085, .055, .085)), kruh(s*.185, c[2]+.168, .050, .050, 14), .006, 2), ploch("#ffc890"), M, 0)
    m = ell(c+[0, -.195, -.065], (.112, .085, .082)); hl(p, "hlava", m, c+[-.15, -.32, -.18], c+[.15, -.08, .04], KR, .017, .5, 0); p.dej("hlava", elip(c+[0, -.280, -.022], (.040, .028, .028), sub=2), mal("#5a3326", "#43241f", "#8a5a48", sum_=0), M, 0); zavrene(p, f, .118, c[2]+.040, .042); tvare(p, f, .178, c[2]-.045, "#ff9470", (.042, .028)); pusa(p, un(.02, m, f), c[2]-.095, .046, .050, prohn=.12); oboci(p, f, .118, c[2]+.115, "#7a4428", .028, .010, -.004)
    pacicka(p, HN, .080, res=.019); bota(p, HN, (.095, .125, .075), "#ffdca6", res=.018); hotovo(p, .3, .2)
def rak():
    p = kostra(.17, kl=False, ruka=(.355, -.150, .400), noha=(.110, -.03, .030)); p.uzel("klobouk", (0, 0, .46), "telo"); VI = mal("#a8324f", "#7a2140", "#c84a62", sum_=0); SVB = mal("#ffd9a6", "#f2b87c", sum_=0)
    t = un(.05, ell((0, 0, .290), (.255, .190, .170)), ell((0, .02, .36), (.200, .165, .115))); hl(p, "telo", t, (-.30, -.23, .09), (.30, .23, .52), VI, .019, .5); bf = [(-.165, .235), (-.13, .155), (0, .125), (.13, .155), (.165, .235), (.09, .262), (0, .268), (-.09, .262)]; p.dej("telo", nalep(t, bf, .005, 4), SVB, M, 0)
    pusa(p, t, .312, .062, .068, uz="telo", prohn=.10, zuby=[(-.62, .012, .024), (.62, .012, .024)]); tvare(p, t, .150, .325, "#ff7f7a", (.034, .022), "telo")
    RO = mal("#ffe2a0", "#f0b860", sum_=0); hr = [hl(p, "telo", cara([(s*.075, .035, .455), (s*.115, .050, .525), (s*.105, .045, .585)], [.036, .026, .007], .012), (s*.1-.09, -.03, .40), (s*.1+.09, .12, .62), RO, .012, .5, 0) for s in (1, -1)]; [p.dej("telo", kuzel((0, y, z), (0, d, 1), .032, .075), RO, M, 0) for y, z, d in ((.07, .455, .5), (.13, .405, 1.0), (.170, .330, 1.8))]
    E_ = {}; S_ = {}
    for s, n in STR:
        a = v3((s*.115, -.090, .420)); b = a+v3((s*.045, -.030, .165)); p.uzel("v_stopka_"+n, a, "telo"); p.dej("v_stopka_"+n, hadice([a-[0, 0, .03], a+[s*.028, -.012, .07], b], [.030, .024, .024], 8, 4), VI, M, 0); p.dej("v_stopka_"+n, elip(b, .066, sub=3), VI, M, 0); E_[n] = nafoukni(ell(b, .066), .004); S_[n] = "v_stopka_"+n
    oci(p, E_, .160, .590, .048, .054, belmo="#fffdf0", zor=.60, kouk=(-.12, -.05), rodice=S_, radc="#ffe9c4")
    for s, n in STR:
        for i, (y, d) in enumerate(((.05, 0), (.12, .06))): q = v3((s*.205, y, .235)); u = "v_noha%d_%s" % (i, n); p.uzel(u, q, "telo"); p.dej(u, hadice([q, q+[s*.095, d*.5, .035], q+[s*.150, d, -.100], q+[s*.165, d*1.2, -.215]], [.026, .023, .018, .008], 7, 4), VI, M, 0)
        q = v3(p.W)*[s, 1, 1]; k = un(.02, ell(q+[0, -.005, -.075], (.080, .060, .080)), cara([q+[s*.030, 0, -.12], q+[s*.082, 0, -.185], q+[s*.040, 0, -.275]], [.052, .044, .010], .015), cara([q+[-s*.040, 0, -.11], q+[-s*.088, 0, -.165], q+[-s*.052, 0, -.235]], [.036, .032, .008], .012)); hl(p, "dlan_"+n, k, q-[.17, .11, .32], q+[.17, .11, .05], mal("#c8415a", "#98294a", sum_=0), .017, .45, 0)
        x, y, z = v3(p.N)*[s, 1, 1]; hl(p, "bota_"+n, kap((x, y, .040), (x, y-.055, .018), .032, .016), (x-.06, y-.10, -.01), (x+.06, y+.06, .09), VI, .011, .5, 0)
    q = v3((0, .165, .230)); p.uzel("v_ocas", q, "telo"); hl(p, "v_ocas", cara([q, q+[0, .11, .01], q+[0, .19, .08]], [.085, .062, .045], .03), q-[.12, .06, .12], q+[.12, .28, .17], VI, .017, .5, 0); [p.dej("v_ocas", elip(q+[x, .215, .125], (.036, .022, .062), (-25, x*400, 0), sub=2), mal("#c8415a", sum_=0), M, 0) for x in (-.055, 0, .055)]
    hotovo(p, .3, .10)
def motyl():
    p = Postava(); p.uzel("telo", (0, 0, .10)); BI = mal("#ffffff", "#e9e4f4", sum_=0); hl(p, "telo", cara([(0, .075, .095), (0, .0, .105), (0, -.055, .118)], [.012, .021, .030], .015), (-.05, -.10, .06), (.05, .10, .16), mal("#6b5a86", "#4c3e66", sum_=0), .009, .5, 0)
    for s, n in STR:
        p.dej("telo", elip((s*.014, -.080, .126), (.009, .007, .012), sub=2), ploch("#ffffff"), M, 0); p.dej("telo", hadice([(s*.008, -.070, .140), (s*.022, -.095, .180), (s*.045, -.105, .195)], [.004, .0035, .003], 4, 3), ploch("#4c3e66"), M, 0); p.dej("telo", elip((s*.047, -.106, .197), .009, sub=1), ploch("#4c3e66"), M, 0); p.uzel("kridlo_"+n, (s*.010, -.005, .112), "telo")
        for a, L, w, y in ((26, .205, .085, -.020), (-36, .150, .066, .015)): d = v3((s*math.cos(math.radians(a)), -math.sin(math.radians(a)), .12)); o = v3((s*.010, y, .112)); listek("kridlo_"+n, p, o, d, w, L, BI, (0, 0, 1), .007, .18, .64, .012, 12); c = o+d*L*.62; [p.dej("kridlo_"+n, elip(c+[0, 0, z], (w*.38, w*.38, .003), sub=2), ploch("#cfc4e6"), M, 0) for z in (.012, -.002)]
    hotovo(p, .2, .04)
if __name__ == "__main__": bezi({f.__name__: f for f in (jiskra, kankal, kankal_barevny, sova, jezibaba, zajic, jezek, zaba, permonik, snehulak, princezna, kral, mysak, pernicek, vlk, medved, rak, motyl)})
