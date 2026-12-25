"""Dominanty 3-1 až 4-3: drak hora, křišťálový strom, žebra a poklad z knoflíků, medvěd kopec, velrybí ocas, ledové varhany a drobnosti kolem.
Uzly, které hra rozhýbá (viz game/scripts/dominanty/), mají počátek v kloubu."""
from postavy_lib import *
import lib
M = "hladka.ciste"; PI = math.pi; PA = "papir"
def smes(a, b, t): t = np.reshape(t, (-1, 1)); return L3(a)*(1-t)+L3(b)*t
def body(S, C):
    """Síť s předem danou barvou vrcholů."""
    return S, (lambda P, N: np.clip(C, 0, 1))
def supiny(f, P, T, w, l, barva, zved=.16, okraj="#ffe9c8", sila=.75):
    """Papírové šupiny na povrchu f: body P, směr špiček T, šířka w, délka l (čísla nebo pole), barva(P) -> barvy. Světlý natržený okraj jako vrstvy krajiny."""
    O = A([(-.5, 0), (-.52, .45), (-.36, .82), (0, 1.04), (.36, .82), (.52, .45), (.5, 0)]); I = O*[.84, .88]+[0, .02]; Q = np.vstack([O, I, [[0, .45]]]); m = len(Q); n = len(P)
    N = gradient(f, P); T = norm(T-N*(T*N).sum(1)[:, None]); S_ = np.cross(T, N); w = np.broadcast_to(w, n)[:, None]; l = np.broadcast_to(l, n)[:, None]; V = []; C = []; b = barva(P); o = L3(okraj)
    for i, (x, y) in enumerate(Q): V.append(P+S_*x*w+T*y*l+N*(l*zved*y-.02*l-(x*x)*w*.30)); C.append(b*(1-sila)+o*sila if i < 7 else b*(.74 if y < .3 else 1.0))
    V = np.stack(V, 1).reshape(-1, 3); C = np.stack(C, 1).reshape(-1, 3); F = []
    for i in range(n):
        k = i*m
        for a in range(6): F += [(k+a+1, k+a, k+7+a, k+8+a), (k+8+a, k+7+a, k+14)]
    S = Sit(V, F); g = S.normaly()
    if (g*np.repeat(N, m, 0)).sum() < 0: S = S.otoc()
    return body(S, C)
def rady(f, osa, y0, y1, kr, sir, uhel=150, R=9., zc=None):
    """Body pro šupiny v řadách kolem osy (bod podle t), liché řady posunuté."""
    P = []; T = []; j = 0; t = y0
    while t < y1:
        c = osa(t); d = norm(osa(t+.01)-c); h = norm(np.cross(d, [0, 0, 1])); u = np.cross(h, d); r = paprsek(f, A([c+u*R]), A([-u]), 2*R)[0]; r = max(.6, np.linalg.norm(r-c)); da = math.degrees(sir/r); k = int(uhel/da)
        a = np.radians((np.arange(-k, k+1)+(.5 if j % 2 else 0))*da); D = np.sin(a)[:, None]*h+np.cos(a)[:, None]*u; P.append(paprsek(f, c+D*R, -D, R)); T.append(np.tile(d, (len(a), 1))); t += kr; j += 1
    return np.vstack(P), np.vstack(T)
# ---------- 3-1 drak hora ----------
OKO = v3((2.42, -1.30, 3.50)); OSM = norm(v3((.86, -.50, .16)))
DR = lambda P: smes("#7a1a4e", "#e2463c", hlad(.4, 6.2, P[:, 2]+.25*np.sin(P[:, 1]*3.1)))*(1+.16*np.sin(P[:, 0]*7+P[:, 1]*5))[:, None]
def drak_hlava():
    """Hlava spícího draka, tlama k -Y, brada na zemi. Uzly: oko_l/p (střed bulvy, poloměr 1.5), vicko_l/p, ucho_l/p, nozdra_l/p."""
    p = Postava(); p.uzel("hlava", (0, 3, 1.5)); z = [1, 1, 1]; zr = [-1, 1, 1]
    obou = lambda g: [g(v3(z)), g(v3(zr))]
    F = [ell((0, 1.0, 2.9), (3.0, 3.3, 2.7)), ell((0, -3.2, 1.75), (2.15, 3.2, 1.55)), ell((0, -5.7, 2.15), (1.85, 1.25, 1.35))] + obou(lambda s: ell(v3((2.25, -.2, 1.5))*s, (1.25, 1.9, 1.35))) + obou(lambda s: kap(v3((.95, -2.7, 4.35))*s, v3((3.0, .3, 5.15))*s, .52, .62)) + obou(lambda s: ell(v3((1.05, -6.1, 3.05))*s, (.72, .80, .58)))
    kr = cara([(0, 2.6, 2.4), (.2, 6.5, 1.6), (1.6, 10.5, .2), (4.4, 13.8, -1.6)], [2.65, 2.45, 2.2, 1.9], .5)
    f = un(.55, *F); f = roz(.30, f, un(0, *obou(lambda s: ell(v3(OKO)*s, 1.52)))); f = roz(.22, f, un(0, *obou(lambda s: ell(v3((1.12, -6.75, 3.15))*s, (.34, .55, .27))))); f = pru(.12, un(.7, f, kr), lambda P: -P[:, 2]-1.4)
    KU = mal("#a02a4e", "#5a1444", "#c84048", z=(-.5, 5.6), sum_=0, skvrny=[((0, -6.4, 1.2), (2.4, 2.2, 1.0), "#e8785a", .55)]); p.dej("hlava", sit(f, (-4.2, -7.6, -1.6), (7, 16.4, 6.6), .20, .30), KU, PA, .5)
    # šupiny: čelo, krk, tváře
    ax = lambda t: v3((0, t, 2.2)) if t < 3 else v3((.2*min(1, (t-3)/3.5)+max(0, t-6.5)*.36, t, 2.2-.16*(t-3)-.05*max(0, t-7)**1.6)); P, T = rady(f, ax, -1.6, 14.6, .80, 1.02, 118); q = np.min([np.linalg.norm(P-OKO*s, axis=1) for s in (z, zr)], 0); ok = (q > 2.05) & (P[:, 2] > -.7) & (np.abs(f(P)) < .05); P, T = P[ok], T[ok]
    S, c = supiny(f, P, T, 1.10, 1.30, DR); p.dej("hlava", S, c, PA, .35)
    P, T = rady(f, lambda t: v3((0, t, 1.8)), -5.0, -1.7, .62, .74, 62); q = np.min([np.linalg.norm(P-OKO*s, axis=1) for s in (z, zr)], 0); ok = q > 1.95; S, c = supiny(f, P[ok], T[ok], .80, .92, DR, .12); p.dej("hlava", S, c, PA, .3)
    # hřbetní trny z přeloženého papíru
    for i, t in enumerate(np.linspace(1.6, 14.0, 9)):
        b = paprsek(f, A([ax(t)+[0, 0, 9]]), A([[0, 0, -1.]]), 14)[0]; h = 1.9-.10*i; d = norm(ax(t+.1)-ax(t)); V = [b-d*.75-[0, 0, .3], b+d*.85-[0, 0, .3], b+d*(1.0)+[0, 0, h]]; s = v3(np.cross(d, [0, 0, 1]))*.16
        S = Sit([V[0], V[1], V[2], (V[0]+V[1])/2+s*2, (V[0]+V[1])/2-s*2], [(3, 1, 2), (0, 3, 2), (1, 4, 2), (4, 0, 2)]); S = Sit(np.vstack([S.V[list(q)] for q in S.F]), [(3*i, 3*i+1, 3*i+2) for i in range(4)]).ven(); p.dej("hlava", S, lambda P, N, b=b, h=h: smes("#f07a2c", "#ffe08a", hlad(.2, h, P[:, 2]-b[2])), PA, .2)
    for s, n in ((1, "l"), (-1, "p")):
        m = [s, 1, 1]
        p.dej("hlava", hadice([v3((1.55, .9, 5.0))*m, v3((2.2, 2.2, 6.3))*m, v3((3.0, 4.3, 7.0))*m, v3((3.3, 6.6, 6.6))*m, v3((2.9, 8.2, 7.2))*m], [.72, .62, .48, .30, .06], 12, 6), lambda P, N: smes("#c98a5a", "#fff0cc", hlad(-.2, .6, np.sin(P[:, 1]*5.2))*.5+hlad(1, 8, P[:, 1])*.5), M, .3)
        p.dej("hlava", obly_pas(f, [(-s*y if False else y, z_) for y, z_ in ((-6.5, 1.15), (-5.2, 1.0), (-3.6, 1.15), (-2.0, .85), (-.8, 1.25), (.1, 2.0))], [.05, .10, .10, .10, .10, .03], .0, (s, 0, 0), 6, 9., .7, 5), ploch("#3c0c34"), M, 0)
        for y, z_, r in ((-5.6, .98, .20), (-3.0, 1.0, .26)): b = paprsek(f, A([[s*9, y, z_]]), A([[-s*1., 0, 0]]), 9)[0]; p.dej("hlava", rot_t(hl_prof([(r, 0), (r*.9, .3), (r*.45, .62), (0, .78)]), 10, b-[s*.10, 0, .1], (0, s*8, 0)), mal("#fff2d2", "#e8c89a", sum_=0), M, 0)
        # oko, víčka, ucho
        o = OKO*m; k = OSM*m; p.uzel("oko_"+n, o, "hlava"); p.uzel("nozdra_"+n, v3((1.12, -7.0, 3.35))*m, "hlava"); ho = norm(np.cross([0, 0, 1], k)); up = np.cross(k, ho)
        def vi(e0, e1, r, k=k, o=o, ho=ho, up=up): return plocha(lambda u, v: o+r*(np.cos(np.radians(e0+(e1-e0)*v))[:, None]*(np.cos(np.radians(-92+184*u))[:, None]*k+np.sin(np.radians(-92+184*u))[:, None]*ho)+np.sin(np.radians(e0+(e1-e0)*v))[:, None]*up), 25, 9, tl=.10, dno=True)
        p.uzel("vicko_"+n, o, "hlava"); L = vi(-34, 88, 1.62); L = L if ((L.normaly()[:225]*(L.V[:225]-o)).sum() > 0) else L.otoc(); p.dej("vicko_"+n, L, lambda P, N, o=o: smes("#ffb070", "#c23a4a", hlad(-1.05, -.55, P[:, 2]-o[2])), PA, 0)
        D = vi(-88, -33, 1.58); D = D if ((D.normaly()[:225]*(D.V[:225]-o)).sum() > 0) else D.otoc(); p.dej("hlava", D, mal("#c84450", "#7a1c48", "#ff9a6a", sum_=0), PA, 0)
        u = v3((3.0, 1.9, 3.9))*m; p.uzel("ucho_"+n, u, "hlava")
        for i, (a, l) in enumerate(((62, 3.4), (36, 4.0), (10, 3.6), (-16, 2.7))):
            a = math.radians(a); d = norm(v3((s*.80*math.cos(a), .62*math.cos(a), math.sin(a)))); b = math.radians([62, 36, 10, -16, -40][i+1]); d2 = norm(v3((s*.80*math.cos(b), .62*math.cos(b), math.sin(b)))); l2 = [3.4, 4.0, 3.6, 2.7, 1.9][i+1]
            p.dej("ucho_"+n, hadice([u, u+d*l*.5+[0, 0, .06], u+d*l], [.20, .14, .04], 7, 4), mal("#ffcf7a", "#f08a3c", sum_=0), M, 0)
            W = Sit([u, u+d*l*.94, u+(d*l+d2*l2)*.40, u+d2*l2*.94], [(0, 1, 2), (0, 2, 3)]); W = W+W.otoc(); p.dej("ucho_"+n, W, lambda P, N, u=u: smes("#8a1f5a", "#ff8a4a", np.clip(np.linalg.norm(P-u, axis=1)/3.6, 0, 1)), PA, 0)
    p.hotovo(ao=.55, dosah=1.3, skryte=False, strop=26000)
def trn(p, uz, b, d, h, w=.85, c=("#f07a2c", "#ffe08a")):
    """Hřbetní trn z přeloženého papíru: pata b, směr hřbetu d, výška h."""
    d = norm(v3(d)); V = [b-d*w*.9-[0, 0, .3], b+d*w-[0, 0, .3], b+d*w*1.15+[0, 0, h]]; q = v3(np.cross(d, [0, 0, 1]))*w*.19; S = Sit([V[0], V[1], V[2], (V[0]+V[1])/2+q*2, (V[0]+V[1])/2-q*2], [(3, 1, 2), (0, 3, 2), (1, 4, 2), (4, 0, 2)])
    S = Sit(np.vstack([S.V[list(q)] for q in S.F]), [(3*i, 3*i+1, 3*i+2) for i in range(4)]).ven(); p.dej(uz, S, lambda P, N: smes(c[0], c[1], hlad(.2, h, P[:, 2]-b[2])), PA, .2)
def drak_zavit():
    """Hřbet dračího těla, které se noří z propasti a zase do ní mizí (podél X)."""
    p = Postava(); C = lambda t: v3((t, .5*math.sin(t*.35), 1.6*math.cos(t*.27)-1.6)); pts = [C(t) for t in np.linspace(-8, 8, 9)]; f = cara(pts, [1.3, 1.5, 1.62, 1.7, 1.7, 1.7, 1.62, 1.5, 1.3], .3)
    p.dej("koren", sit(f, (-9.6, -2.6, -4.8), (9.6, 2.6, 2.2), .22, .4), mal("#6a1648", "#3c0e3c", "#a02c4c", sum_=0), PA, .4)
    P = []; T = []; j = 0
    for t in np.arange(-7.6, 7.6, .62):
        c = C(t); d = norm(C(t+.01)-c); h = norm(np.cross(d, [0, 0, 1])); u = np.cross(h, d); a = np.radians((np.arange(-4, 5)+(.5 if j % 2 else 0))*25); D = np.sin(a)[:, None]*h+np.cos(a)[:, None]*u; P.append(paprsek(f, c+D*5, -D, 5)); T.append(np.tile(d, (9, 1))); j += 1
    S, c = supiny(f, np.vstack(P), np.vstack(T), .82, .95, lambda P: smes("#6a1a50", "#d8443c", hlad(-2.4, 1.4, P[:, 2]))); p.dej("koren", S, c, PA, .2)
    for t in np.arange(-6.6, 7, 1.9): b = C(t)+[0, 0, 1.62]; trn(p, "koren", b, C(t+.1)-C(t), 1.15, .62)
    p.hotovo(ao=.4, dosah=.8, skryte=False, strop=12000)
def cedule_zzz():
    """Cedule od permoníků: pozor, někdo tu spí."""
    p = Postava(); DR = mal("#b87c48", "#7c4a30", "#d8a068", sum_=0); p.dej("koren", hadice([(0, .04, -.1), (.02, .03, .6), (-.01, .02, 1.25)], [.075, .065, .055], 8, 4), DR, "drevo", .3)
    p.dej("koren", kvader((0, -.05, 1.12), (1.25, .10, .78), .05, 3, (0, 4, 0)), DR, "drevo", .3)
    for i, (x, z, k) in enumerate(((-.36, .98, .17), (-.03, 1.12, .23), (.36, 1.28, .30))): p.dej("koren", hadice([(x-k*.5, -.115, z+k*.5), (x+k*.5, -.115, z+k*.5), (x-k*.5, -.115, z-k*.5), (x+k*.5, -.115, z-k*.5)], .034, 6, 1, False), ploch("#5b2a86"), M, 0)
    p.dej("koren", elip((-.62, -.02, 1.52), (.10, .10, .055)), ploch("#ffb84a"), "hladka.svit", 0); p.hotovo(ao=.4, dosah=.2)
def lestena_supina():
    """Odložená dračí šupina, kterou permoníci leští: půl je matná, půl zrcadlí. Žebřík, kbelík, koště."""
    p = Postava(); R = (-14, 0, 0); f = lambda u, v: np.stack([1.25*np.sin((u-.5)*PI)*np.sqrt(np.clip(1-(v*.98)**2.6, 0, 1))*(1-.12*v)*1.0, -.55*np.cos((u-.5)*PI)*np.sqrt(np.clip(1-(v*.98)**2.6, 0, 1)), 2.9*v], 1)
    S = plocha(f, 25, 16, tl=.12).pos((0, .45, 0), R); G = [q for q in S.F if S.V[list(q)][:, 0].mean() < .12+.15*math.sin(S.V[list(q)][:, 2].mean()*3)]; H = [q for q in S.F if q not in set(G)]
    p.dej("koren", Sit(S.V, G), mal("#ff6a4a", "#b02a52", "#ffb070", sum_=0), "lesk.kov", .2); p.dej("koren", Sit(S.V, H), mal("#7a2a54", "#4c1a48", "#9a4260", sum_=.1), PA, .3)
    DR = mal("#c08a54", "#8a5a38", "#e0b078", sum_=0)
    for x in (.45, 1.05): p.dej("koren", hadice([(x, -.95, 0), (x+.02, -.45, 1.3), (x, .0, 2.55)], .05, 7, 3), DR, "drevo", .2)
    for z in np.arange(.3, 2.4, .36): y = -.95+.95*z/2.55; p.dej("koren", hadice([(.42, y, z), (.75, y-.02, z-.01), (1.08, y, z)], .035, 6, 2), DR, "drevo", .1)
    p.dej("koren", rot_t([(.15, 0), (.17, .02), (.23, .34), (.25, .36), (.22, .35), (.21, .28), (0, .28)], 18, (-.75, -.75, 0)), mal("#7a8ac0", "#4a5490", "#b8c6ee", sum_=0), "lesk.kov", .2); p.dej("koren", elip((-.75, -.75, .29), (.19, .19, .07)), ploch("#eafaff"), M, 0); [p.dej("koren", elip((-.75+x, -.75+y, .34+z), r, sub=2), ploch("#ffffff"), M, 0) for x, y, z, r in ((-.08, .04, .02, .07), (.07, -.03, .03, .06), (.02, .09, .05, .05))]
    p.dej("koren", hadice([(-1.35, -.4, .5), (-1.15, .1, 1.4), (-1.0, .35, 2.1)], .035, 6, 2), DR, "drevo", 0); p.dej("koren", hadice([(-1.33, -.38, .55), (-1.40, -.5, .25), (-1.44, -.58, .02)], [.05, .13, .20], 10, 3, True, .5), mal("#f0c860", "#c89038", sum_=.2), "srst", .2); p.hotovo(ao=.4, dosah=.4, skryte=False)
# ---------- 3-2 křišťálový strom ----------
def strep(a, d, l, r, seg=6, spic=.30):
    """Krystal: šestiboký hranol se špičkou, z bodu a směrem d."""
    d = norm(v3(d)); h = norm(np.cross(d, [0, .3, 1])); u = np.cross(h, d); V = [v3(a)]
    for z, k in ((.10, .55), (.42, 1.), (1-spic, .86)): V += [v3(a)+d*l*z+(h*math.cos(q)+u*math.sin(q))*r*k for q in np.linspace(0, 2*PI, seg, False)+.4]
    V.append(v3(a)+d*l); m = seg; F = [(0, 1+(i+1) % m, 1+i) for i in range(m)]+[(1+j*m+i, 1+j*m+(i+1) % m, 1+(j+1)*m+(i+1) % m, 1+(j+1)*m+i) for j in range(2) for i in range(m)]+[(1+2*m+i, 1+2*m+(i+1) % m, 1+3*m) for i in range(m)]
    S = Sit(V, F).ven(); W = np.vstack([S.V[list(f)] for f in S.F]); k = 0; G = []
    for f in S.F: G.append(tuple(range(k, k+len(f)))); k += len(f)
    return Sit(W, G)
def spektrum(t):
    """Duha od tyrkysové přes modrou a fialovou k růžové a zlaté."""
    K_ = np.stack([L3(c) for c in ("#22f0c8", "#2fb4ff", "#5a62ff", "#b04cff", "#ff4cb8", "#ff7a5a", "#ffd04a")]); x = t*(len(K_)-1); i = np.minimum(x.astype(int), len(K_)-2); return K_[i]*(1-(x-i))[:, None]+K_[i+1]*(x-i)[:, None]
def krystal_strom():
    """Strom z křišťálu: kmen ze srostlých hranolů, koruna z paprsčitých střepů, uvnitř svítí. Uzel zar = svítící jádra."""
    p = Postava(); K = "lesk.krystal"; R = np.random.default_rng(4); p.uzel("zar", (0, 0, 9)); st = v3((0, 0, 8.6)); BK = lambda P, N: np.clip(smes("#1a4fae", "#39d6e8", hlad(0, 7.5, P[:, 2]))*(1+.10*N[:, 0:1]), 0, 1)
    for i in range(9): a = i*2.4; r = .15+.62*(i/9); b = v3((r*math.cos(a), r*math.sin(a), -.6)); p.dej("koren", strep(b, (math.cos(a)*.10*(i > 0), math.sin(a)*.10*(i > 0), 1), 8.6-.55*i-(i % 3)*.5, .62-.02*i, 6, .22), BK, K, .3)
    for i in range(11): a = i*2.4+.5; r = 1.0+.5*(i % 3); p.dej("koren", strep((r*.6*math.cos(a), r*.6*math.sin(a), -.5), (math.cos(a)*.75, math.sin(a)*.75, 1), 1.5+(i*7 % 5)*.42, .26+.03*(i % 3)), lambda P, N: smes("#ff5fc0", "#ffc4f0", hlad(0, 2.5, P[:, 2])), K, .2)
    konce = []; R2 = np.random.default_rng(9)
    def hrany(C):   # každá ploška trochu jiný jas, ať krystal jiskří
        def g(P, N): q = np.sin(N @ v3((12.9, 78.2, 37.7)))*43758.5; return np.clip(C(P)*(.72+.50*(q-np.floor(q)))[:, None], 0, 1)
        return g
    def duhova(P): return spektrum(np.clip((P[:, 0]+6.2)/12.4+.05*np.sin(P[:, 2]*1.3), 0, 1))*(.72+.28*hlad(4, 11, P[:, 2]))[:, None]
    for i in range(10):   # větve
        a = i*2*PI/10+.3*math.sin(i*5); e = .25+.75*((i*4) % 10)/10; d = v3((math.cos(a), math.sin(a), 0)); z0 = 4.2+.35*(i % 4); L = 3.5+.6*(i % 3); P0 = v3((0, 0, z0)); P1 = P0+d*L*.45+[0, 0, .9+e]; P2 = P0+d*L+[0, 0, 1.3+2.5*e]
        for q0, q1, r in ((P0, P1, .36), (P1-(P1-P0)*.12, P2, .25)): p.dej("koren", strep(q0, q1-q0, np.linalg.norm(q1-q0)*1.12, r, 6, .1), hrany(lambda P: smes("#2a6fd0", "#8ad8ff", hlad(3, 9, P[:, 2]))), K, .2)
        konce += [(P2, d), (P1+[0, 0, .5], norm(d+[0, 0, .8])), ((P1+P2)/2+[0, 0, .3], norm(d*.3+[0, 0, 1]))]
    konce += [(v3((0, 0, 8.0)), v3((0, 0, 1.))), (v3((.6, -.5, 7.4)), v3((.3, -.6, .8))), (v3((-.7, .2, 7.6)), v3((-.6, .1, .8))), (v3((.9, .4, 7.9)), v3((.7, .1, .8)))]
    for i, (c, d) in enumerate(konce):
        for j in range(9 if i % 3 != 2 else 7):
            g = norm(R.normal(size=3)*.62+d*.85+[0, 0, .30]); l = R.uniform(1.1, 3.1); p.dej("koren", strep(c, g, l, R.uniform(.13, .27), 5, .42), hrany(duhova), K, .15)
        p.dej("zar", elip(c+d*.1, .15, sub=1), ploch("#f4ffff"), "hladka.ciste.svit", 0)
        if i % 3 == 0 and i < 30:    # závěsné hranoly jako na lustru
            for j in range(3): q = c+[R.uniform(-.8, .8), R.uniform(-.8, .8), 0]; l = R.uniform(.8, 2.4); p.dej("koren", hadice([q, q-[0, 0, l]], .018, 4, 1, False), ploch("#bfe9ff"), M, 0); p.dej("koren", strep(q-[0, 0, l], (0, 0, -1), .85, .17, 6, .6), hrany(duhova), K, 0)
    p.dej("zar", hadice([(0, -.62, .4), (.12, -.72, 2.2), (-.1, -.62, 4.2), (0, -.4, 6.6)], [.10, .16, .13, .05], 7, 5), ploch("#c8ffff"), "hladka.ciste.svit", 0)
    p.hotovo(ao=.35, dosah=1.0, skryte=False, strop=26000)
def krystal_snek():
    """Šnek, který místo ulity nosí krystal."""
    p = Postava(); B = mal("#ffc89a", "#e89a78", "#ffe0bc", sum_=0); f = un(.06, cara([(0, .55, .07), (0, .1, .11), (0, -.32, .14), (0, -.46, .36)], [.05, .15, .14, .12], .05), ell((0, -.48, .44), (.15, .16, .14))); f = pru(.02, f, lambda P: -P[:, 2]+.004); p.dej("koren", sit(f, (-.3, -.8, -.03), (.3, .8, .75), .03, .5), B, M, .3)
    for s in (1, -1): p.dej("koren", hadice([(s*.06, -.50, .54), (s*.10, -.56, .72), (s*.12, -.60, .80)], [.028, .02, .022], 6, 3), B, M, 0); p.dej("koren", elip((s*.12, -.60, .82), .045, sub=2), ploch("#2a1a2c"), M, 0); p.dej("koren", elip((s*.12-.012, -.64, .84), .014, sub=1), ploch("#ffffff"), M, 0)
    p.dej("koren", obly_pas(f, [(-.05, .42), (0, .395), (.05, .42)], .009, .003, n=4), ploch("#8a3a4a"), M, 0)
    for i, (d, l, r) in enumerate((((0, .25, 1), .85, .20), ((-.6, .3, .8), .55, .13), ((.6, .35, .8), .6, .14), ((.1, 1, .7), .55, .13), ((.1, -.5, 1), .42, .10))): p.dej("koren", strep((0, .1, .16), d, l, r), lambda P, N: smes("#ff6ac8", "#6af0ff", hlad(.2, .95, P[:, 2])), "lesk.krystal", 0)
    p.hotovo(ao=.4, dosah=.2)
# ---------- 3-3 žebra a poklad ----------
KOST = lambda P, N: smes("#b0709a", "#fff2d6", hlad(.0, 5.5, P[:, 2]))*(1+.05*np.sin(P[:, 2]*5))[:, None]
def zebro_oblouk():
    """Celý pár žeber s obratlem, šířka 11, výška 9 (v rovině X-Z)."""
    p = Postava()
    for s in (1, -1): p.dej("koren", hadice([(0, 0, 8.3), (s*2.2, .1, 8.5), (s*4.4, .1, 6.7), (s*5.4, 0, 3.9), (s*4.9, -.1, 1.2), (s*3.7, -.2, -1.4)], [.50, .56, .52, .46, .40, .14], 10, 5, True, .62, (0, 1, 0)), KOST, M, .4)
    p.dej("koren", sit(un(.25, ell((0, 0, 8.4), (.95, .85, .70)), kap((0, .1, 8.7), (0, .7, 10.4), .34, .12), *[kap((s*.5, 0, 8.6), (s*1.5, .3, 9.4), .28, .12) for s in (1, -1)]), (-2, -1.2, 7), (2, 1.4, 11), .14, .45), KOST, M, .4); p.hotovo(ao=.45, dosah=.9, skryte=False)
def zebro_pul():
    """Žebro nad cestou: vyrůstá vzadu (+Y), klene se nad cestou a vpředu končí špicí, ať nic nezakrývá. Vpředu jen ulomený pahýl."""
    p = Postava(); p.dej("koren", hadice([(0, 4.4, -1.4), (0, 4.9, 1.4), (0, 4.2, 4.0), (0, 2.2, 5.8), (0, -.4, 6.2), (0, -2.4, 5.3)], [.40, .46, .44, .36, .24, .04], 10, 5, True, .66, (1, 0, 0)), lambda P, N: smes("#a8628e", "#fff2d6", hlad(-.5, 4.6, P[:, 2]))*(1+.05*np.sin(P[:, 1]*4))[:, None], M, .3)
    p.dej("koren", hadice([(0, -4.0, -1.2), (.04, -4.3, .1), (.0, -4.3, .75)], [.36, .38, .30], 9, 3, True, .7, (1, 0, 0)), mal("#e8c8b8", "#a8628e", "#fff2d6", sum_=0), M, .3); p.hotovo(ao=.4, dosah=.8, skryte=False)
def knoflik(c, r, rot, seg=16):
    """Knoflík: talířek se zvednutým okrajem a čtyřmi dírkami. Vrací (tělo, dírky)."""
    b = rot_t([(0, 0), (r*.92, 0), (r, r*.10), (r*.97, r*.24), (r*.80, r*.25), (r*.70, r*.14), (0, r*.14)], seg).pos(c, rot); o = None
    for x, y in ((1, 1), (1, -1), (-1, 1), (-1, -1)): q = Sit([(x*r*.22+r*.10*math.cos(a), y*r*.22+r*.10*math.sin(a), r*.16) for a in np.linspace(0, 2*PI, 7)[:-1]], [(0, 1, 2, 3, 4, 5)]).pos(c, rot); o = q if o is None else o+q
    return b, o
def poklad():
    """Dračí poklad vlněného světa: hora zlatých knoflíků, korunka, náprstek, cívka zlaté nitě a zapíchnutá jehla."""
    p = Postava(); R = np.random.default_rng(7); Z = lambda P, N: smes("#c86a12", "#ffd850", hlad(-.3, 3.0, P[:, 2])); f = un(.6, ell((0, 0, -.9), (6.2, 4.4, 2.6)), ell((.6, .8, .2), (3.0, 2.6, 2.7)), ell((-3.0, .3, -.4), (2.2, 2.0, 1.7))); g = vlna(f, .10, 3.1)
    p.dej("koren", sit(pru(.05, g, lambda P: -P[:, 2]-.05), (-7, -5.2, -.3), (7, 5.2, 3.4), .26, .4), Z, "lesk.kov", .4); n = 0; D = None; B = None
    while n < 150:
        x, y = R.uniform(-6.2, 6.2), R.uniform(-4.6, 2.6); q = paprsek(f, A([[x, y, 6]]), A([[0, 0, -1.]]), 7)[0]
        if abs(f(q[None])[0]) > .05 or q[2] < 0: continue
        N = gradient(f, q[None])[0]; r = R.uniform(.26, .52); b, o = knoflik(q+N*.02, r, (math.degrees(-math.asin(np.clip(N[1], -1, 1)))*.9+R.uniform(-22, 22)+0, math.degrees(math.asin(np.clip(N[0], -1, 1)))*.9+R.uniform(-22, 22), R.uniform(0, 90)), 12); B = b if B is None else B+b; D = o if D is None else D+o; n += 1
    p.dej("koren", B, lambda P, N: smes("#e08a1c", "#ffe27a", hlad(-.2, 3.2, P[:, 2]))*(1+.14*np.sin(P[:, 0]*9+P[:, 1]*7))[:, None], "lesk.kov", .25); p.dej("koren", D, ploch("#7a3408"), M, -1)
    q = v3((.6, -.2, 2.75)); K = rot_t([(.80, 0), (.86, .06), (.86, .42), (.80, .46), (.78, .1)], 24, q, (8, -10, 0), cap=False); p.dej("koren", K, ploch("#ffd040"), "lesk.kov", .1)     # korunka
    for i in range(8): a = i*PI/4; e = v3((.83*math.cos(a), .83*math.sin(a), .40)); e = e @ rotm((8, -10, 0)).T; p.dej("koren", hadice([q+e, q+e*[1.08, 1.08, 1]+[0, 0, .42]], [.20, .03], 6, 2), ploch("#ffd040"), "lesk.kov", 0); p.dej("koren", elip(q+e*[1.1, 1.1, 1]+[0, 0, .47], .10, sub=2), ploch(["#ff4a6a", "#4ad8ff"][i % 2]), "lesk.krystal", 0)
    c = v3((-3.1, -1.2, 1.5)); p.dej("koren", rot_t([(.62, 0), (.66, .05), (.60, .10), (.56, .9), (.48, 1.15), (.28, 1.28), (0, 1.30)], 20, c, (-20, 24, 0)), mal("#c8d4f0", "#7a86b8", "#f4f8ff", sum_=0), "lesk.kov", .2)     # náprstek
    H = []; r_ = rotm((-20, 24, 0))
    for k in range(4):
        for i in range(12): a = (i+.5*(k % 2))*PI/6; rr = .60-.03*k; H.append(elip(c+r_ @ v3((rr*math.cos(a), rr*math.sin(a), .30+.2*k)), .045, sub=1))
    p.dej("koren", spoj(*H), ploch("#5a648c"), M, -1)
    c = v3((3.3, -1.4, 1.35)); T = (62, 0, 28); p.dej("koren", rot_t([(.75, -.75), (.80, -.66), (.75, -.58), (.30, -.56), (.30, .56), (.75, .58), (.80, .66), (.75, .75)], 20, c, T), mal("#c08a54", "#8a5230", "#e8b880", sum_=0), "drevo", .2)     # cívka
    p.dej("koren", rot_t([(.4, -.56)]+[(.62+.045*(i % 2), -.52+i*.052) for i in range(21)]+[(.4, .56)], 20, c, T), mal("#ffd44a", "#e08a1c", "#fff0a0", sum_=0), "lesk.kov", .1)
    p.dej("koren", hadice([c+[.6, -.3, .2], c+[1.3, -1.0, -.5], c+[.6, -1.8, -1.0], c+[-1.0, -2.0, -1.15], c+[-1.9, -2.6, -1.3]], .045, 6, 7), ploch("#ffd44a"), "lesk.kov", 0)
    a, b = v3((-1.3, .2, 1.4)), v3((-2.2, .5, 6.0)); d = norm(b-a); p.dej("koren", hadice([a, a+d*3.6, b], [.05, .11, .10], 8, 4), mal("#dfe8ff", "#8a96c8", sum_=0), "lesk.kov", 0); p.dej("koren", hadice([b+[math.sin(t)*.13, 0, .30-math.cos(t)*.34] for t in np.linspace(0, 2*PI, 15)], .055, 6, 1, False), ploch("#dfe8ff"), "lesk.kov", 0)
    p.dej("koren", hadice([b+[0, 0, .3], b+[.5, -.3, -.5], b+[.2, -.5, -1.9], b+[1.3, -.8, -2.6], b+[2.4, -.8, -2.3]], .05, 6, 6), ploch("#ff4a6a"), M, 0); p.hotovo(ao=.4, dosah=.7, skryte=False, strop=25000)
# ---------- 4-1 medvěd kopec ----------
def medved_kopec():
    """Spící medvěd velký jako kopec, zasněžený. Tlama k -Y a doleva. Uzly: telo (dýchá od země), hlava, ucho_l/p, nos."""
    p = Postava(); HN = lambda P, N: smes("#5e3a3c", "#b4794e", hlad(-.5, 5.0, P[:, 2]))*(1+.10*np.sin(P[:, 0]*2.3+P[:, 2]*3)*np.sin(P[:, 1]*2.1))[:, None]; SN = lambda P, N: smes("#8fb4ee", "#ffffff", hlad(-.3, .75, N[:, 2])); FU = "vlna.plst"
    p.uzel("telo", (2.0, 2.5, 0)); T = un(.9, ell((2.4, 2.6, 2.4), (6.0, 4.4, 3.9)), ell((5.2, 1.8, 1.8), (3.3, 3.4, 3.2)), ell((-1.6, 1.6, 2.0), (3.0, 3.0, 2.9)))
    T = un(.35, T, ell((6.6, -1.6, .9), (1.5, 1.7, 1.2)), ell((5.0, -1.9, .7), (1.0, 1.3, .8))); tb = pru(.1, T, lambda P: -P[:, 2]-.5); p.dej("telo", sit(tb, (-6, -4.5, -.7), (10.5, 8, 7.2), .30, .45), HN, FU, .4)
    vl = lambda P, k: .55*np.sin(P[:, 0]*1.05+k)+.38*np.sin(P[:, 0]*2.3+P[:, 1]*1.1+k*2)+.18*np.sin(P[:, 0]*5.1+k)
    s1 = pru(.10, nafoukni(T, .24), lambda P: (3.9+vl(P, .6)*.9-.10*(P[:, 0]-2)**2*.35-P[:, 2])*.72); p.dej("telo", sit(s1, (-6, -3.5, 1.4), (10.5, 8, 7.4), .28, .45), SN, "snih", .3)
    # hlava položená na tlapách
    c = v3((-3.4, -2.0, 1.95)); p.uzel("hlava", (-2.0, .4, 1.2)); H = un(.45, ell(c, (2.45, 2.2, 1.95)), ell(c+[-1.2, -.6, -.8], (1.3, 1.4, 1.05)), ell(c+[1.2, -.6, -.8], (1.3, 1.4, 1.05))); pre = c+v3((-.25, -2.1, -.62)); MZ = ell(pre, (1.28, 1.10, .92)); ho = un(.2, H, *[un(0, ell(c+[s*1.75, .35, 1.62], (.82, .55, .80))) for s in (1, -1)])
    p.dej("hlava", sit(un(.35, H, ell(c+[0, 1.8, -.3], (1.9, 1.9, 1.5))), (-7, -5.5, -.6), (.6, 2.8, 4.6), .20, .45), HN, FU, .4); p.dej("hlava", sit(MZ, pre-1.5, pre+1.5, .15, .5), mal("#ffdcae", "#d8a27c", "#fff0d2", sum_=0), FU, .2)
    for s, n in ((1, "l"), (-1, "p")):
        u = c+v3((s*1.72, .35, 1.45)); p.uzel("ucho_"+n, u, "hlava"); e = ell(u+[s*.05, 0, .35], (.84, .52, .82)); p.dej("ucho_"+n, sit(e, u-1.2, u+1.5, .13, .5), HN, FU, .2); p.dej("ucho_"+n, nalep(e, kruh(u[0]+s*.05, u[2]+.36, .50, .48, 16), .05, 3, R=4.), ploch("#f0a884"), M, 0)
        p.dej("ucho_"+n, sit(pru(.05, nafoukni(e, .12), lambda P, u=u, s=s: (u[2]+.75+.1*np.sin(P[:, 0]*6)-P[:, 2])*.8), u-1.3, u+1.6, .11, .5), SN, "snih", 0)
        p.dej("hlava", hadice([paprsek(H, A([[c[0]+s*.95+x, -9., c[2]+.20+z]]), A([[0, 1., 0]]), 9)[0]+[0, -.05, 0] for x, z in ((-.52, .10), (-.28, -.16), (0, -.26), (.28, -.16), (.52, .10))], [.05, .11, .12, .11, .05], 8, 3), ploch("#3a2230"), M, 0)     # zavřené oči
        p.dej("hlava", nalep(H, kruh(c[0]+s*1.72, c[2]-.52, .50, .34, 16), .05, 3, R=6.), ploch("#e88a78"), M, 0)
        q = v3((-3.4+s*1.75, -3.9, .45)); t = un(.12, ell(q, (1.15, 1.35, .78)), *[ell(q+[x, -1.0, -.05], (.38, .55, .48)) for x in (-.62, 0, .62)]); p.dej("telo", sit(pru(.05, t, lambda P: -P[:, 2]-.35), q-[1.6, 2.0, .9], q+[1.6, 1.6, 1.1], .15, .5), HN, FU, .4)
    p.dej("hlava", elip(pre+[0, -1.02, .38], (.52, .34, .36), sub=3), mal("#3a2230", "#1c0f1c", "#7a5264", sum_=0), "lesk.inkoust", 0); p.dej("hlava", obly_pas(MZ, [(pre[0]-.55, pre[2]-.34), (pre[0]-.24, pre[2]-.46), (pre[0], pre[2]-.30), (pre[0]+.24, pre[2]-.46), (pre[0]+.55, pre[2]-.34)], [.03, .06, .06, .06, .03], .02, R=4., n=4), ploch("#5a2f38"), M, 0); p.uzel("nos", pre+[0, -1.4, .30], "hlava")
    s2 = pru(.08, nafoukni(H, .17), lambda P: (c[2]+1.18+.26*np.sin(P[:, 0]*2.4)+.12*np.sin(P[:, 0]*5.3)-P[:, 2])*.75); p.dej("hlava", sit(s2, c-3, c+3, .18, .5), SN, "snih", .3)
    p.hotovo(ao=.45, dosah=1.2, skryte=False, strop=25000)
def stopa_medved():
    """Obří medvědí stopa vtlačená do sněhu."""
    p = Postava()
    for x, y, a, b in ((0, .12, .46, .36), (-.42, -.42, .15, .19), (-.15, -.56, .16, .20), (.15, -.56, .16, .20), (.42, -.42, .15, .19)): p.dej("koren", Sit([(x, y, .018)]+[(x+a*math.cos(t), y+b*math.sin(t), .018) for t in np.linspace(0, 2*PI, 19)[:-1]], [(0, 1+i, 1+(i+1) % 18) for i in range(18)]), lambda P, N, y=y: smes("#5f86cf", "#9cbcf0", hlad(.5, -.6, P[:, 1])), M, 0); p.dej("koren", hadice([(x+a*1.04*math.cos(t), y+b*1.04*math.sin(t), .012) for t in np.linspace(0, 2*PI, 19)], .045, 5, 1, False), ploch("#f4f9ff"), "snih", 0)
    p.hotovo(ao=0)
def snura_ponozky():
    """Šňůra s obřími pletenými ponožkami, zmrzlými na kost. Uzly v_0 až v_3 se houpou."""
    p = Postava(); DR = mal("#a8704a", "#6a4238", "#cc9866", sum_=0)
    for x in (-2.6, 2.6): p.dej("koren", hadice([(x, 0, -.4), (x*1.01, 0, 1.4), (x*1.0, 0, 2.75)], [.10, .085, .07], 8, 4), DR, "drevo", .3); p.dej("koren", elip((x, 0, 2.80), (.17, .17, .11)), ploch("#ffffff"), "snih", 0)
    zz = lambda x: 2.62-.34*(1-(x/2.6)**2); p.dej("koren", hadice([(x, 0, zz(x)) for x in np.linspace(-2.6, 2.6, 12)], .028, 5, 2), ploch("#fff2d8"), "vlna.prize", 0)
    for i, (x, c, d, k) in enumerate(((-1.75, "#e8483e", "#fff4e0", 1.0), (-.62, "#3f7fd8", "#ffd45e", .86), (.52, "#5cb85a", "#fff4e0", 1.08), (1.72, "#a45ad0", "#ffb0d8", .9))):
        z = zz(x); u = "v_%d" % i; p.uzel(u, (x, 0, z)); f = un(.10*k, kap((x, 0, z-.16), (x, 0, z-.80*k), .205*k, .195*k), cara([(x, 0, z-.80*k), (x+.10*k, 0, z-1.05*k), (x+.46*k, 0, z-1.10*k)], [.20*k, .215*k, .175*k], .05)); L1, L2 = L3(c), L3(d)
        p.dej(u, sit(lambda P, f=f: f(P*[1, 1.35, 1]), (x-.5, -.4, z-1.5), (x+.9, .4, z+.1), .045, .6), lambda P, N, z=z, k=k, x=x, L1=L1, L2=L2: np.where((((z-P[:, 2])/(.16*k)).astype(int) % 2 == 1)[:, None] | (P[:, 0] > x+.42*k)[:, None], L2, L1), "vlna.plet", .2)
        [p.dej(u, strep((x+a, 0, z-1.24*k), (0, 0, -1), l, .035, 5, .7), ploch("#cfeeff"), "lesk.krystal", 0) for a, l in ((-.02, .30), (.18, .42), (.40, .24))]; p.dej(u, kvader((x, -.03, z+.02), (.07, .16, .22), .02, 2), ploch("#e0a868"), "drevo", 0)
    p.hotovo(ao=.3, dosah=.2, skryte=False)
# ---------- 4-2 velryba ----------
def ocas_velryby():
    """Velrybí ocas nad ledem. Uzly: ocas (kloub pod ledem), ploutev (kořen ploutve)."""
    p = Postava(); p.uzel("ocas", (0, 0, -2)); p.uzel("ploutev", (0, -.9, 6.2), "ocas"); TM = lambda P, N: smes("#0c1c4e", "#2f6fc0", hlad(-.6, .9, N[:, 1]*-.6+N[:, 2]*.5))
    pts = [(0, 1.6, -3.5), (0, .9, -.5), (0, .1, 2.6), (0, -.6, 5.0), (0, -.9, 6.6)]; f = cara(pts, [2.3, 1.9, 1.30, .80, .46], .5); g = lambda P: f(P*[1, 1.18, 1]-[0, 0, 0]); K = "lesk.glazura"; p.dej("ocas", sit(g, (-2.8, -2.8, -3.6), (2.8, 4.4, 7.4), .20, .4), TM, K, .2)
    def list_(s):
        def fn(u, v):   # v od kořene ke špičce, u od náběžné hrany k odtokové
            x = 5.4*v**1.05; up = 6.6+2.6*v-1.0*v**3+.0*u; sir = (1.75*(1-v)**.75+.10)*(1+.35*np.sin(v*PI)); z = up+sir*(.62-u)-.0; tl = .34*np.sqrt(np.clip(1-(2*u-1)**2, 0, 1))*(1-v*.8); return np.stack([s*x, -1.0-.9*v**2+0*u, z], 1), tl
        n, m = 13, 17; U, W = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij"); P, t = fn(U.ravel(), W.ravel()); a = P-t[:, None]*[0, 1, 0]; b = P+t[:, None]*[0, 1, 0]; F = []; q = lambda i, j, o: i*m+j+o*n*m
        for i in range(n-1):
            for j in range(m-1): F += [(q(i, j, 0), q(i+1, j, 0), q(i+1, j+1, 0), q(i, j+1, 0)), (q(i, j+1, 1), q(i+1, j+1, 1), q(i+1, j, 1), q(i, j, 1))]
        return Sit(np.vstack([a, b]), F).ven()
    for s in (1, -1): p.dej("ploutev", list_(s), TM, K, .15)
    R = np.random.default_rng(3); D = None
    for i in range(70):   # svítící skvrny
        if i < 34: s = 1 if i % 2 else -1; v = R.uniform(.05, .85); x = s*5.4*v**1.05; z = 6.6+2.6*v-1.0*v**3+R.uniform(-.4, .4)*(1-v); q = v3((x, -1.0-.9*v**2-.36*(1-v*.8)-.02, z)); uz = "ploutev"
        else: a = R.uniform(-1.2, 1.2); z = R.uniform(-1.0, 5.6); q = paprsek(g, A([[6*math.sin(a), -6*math.cos(a), z]]), A([[-math.sin(a), math.cos(a), 0]]), 9)[0]; uz = "ocas"
        r = R.uniform(.05, .115); p.dej(uz, elip(q, (r, r*.35 if uz == "ploutev" else r*.6, r), sub=2), ploch("#7af6ff"), "hladka.ciste.svit", -1)
    p.hotovo(ao=.3, dosah=.8, skryte=False, strop=16000)
def ledove_kry():
    """Kruh prolomeného ledu kolem ocasu: vztyčené kry a tříšť."""
    p = Postava(); R = np.random.default_rng(5); C = lambda P, N: smes("#3f8fe0", "#e8fbff", hlad(-.4, 2.6, P[:, 2]))*(.86+.2*np.abs(N[:, 1:2]))
    for i in range(17):
        a = i*2*PI/17+R.uniform(-.1, .1); rr = 3.4+R.uniform(-.3, .9); d = v3((math.cos(a), math.sin(a), 0)); h = R.uniform(1.4, 3.4); w = R.uniform(.8, 1.7); t = v3((-d[1], d[0], 0)); up = norm(d*R.uniform(.35, .9)+[0, 0, 1]); n = np.cross(t, up); c = d*rr-[0, 0, .6]
        O = [c-t*w, c+t*w*.9, c+t*w*.8+up*h*R.uniform(.5, .8), c+t*w*.1+up*h, c-t*w*.9+up*h*R.uniform(.4, .8)]; V = [q-n*.22 for q in O]+[q+n*.22 for q in O]; F = [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)]+[(j, j+5, (j+1) % 5+5, (j+1) % 5) for j in range(5)]; S = Sit(V, F).ven(); W = np.vstack([S.V[list(q)] for q in S.F]); G = []; k = 0
        for q in S.F: G.append(tuple(range(k, k+len(q)))); k += len(q)
        p.dej("koren", Sit(W, G), C, "lesk.krystal", .3)
    for i in range(26): a = R.uniform(0, 2*PI); r = R.uniform(4.6, 8.5); p.dej("koren", strep((r*math.cos(a), r*math.sin(a), -.15), R.normal(size=3)*[1, 1, .3]+[0, 0, .4], R.uniform(.4, 1.0), R.uniform(.2, .45), 5, .2), C, "lesk.krystal", .2)
    p.hotovo(ao=.3, dosah=.6, skryte=False)
def rybar_kout():
    """Rybářský koutek: díra v ledu, stolička, prut s bójkou, kbelík s rybou."""
    p = Postava(); DR = mal("#b87c50", "#7c4a34", "#dca870", sum_=0)
    p.dej("koren", Sit([(0, 0, .02)]+[(.52*math.cos(a), .52*math.sin(a), .02) for a in np.linspace(0, 2*PI, 25)[:-1]], [(0, 1+i, 1+(i+1) % 24) for i in range(24)]), ploch("#0a2458"), "lesk.inkoust", 0); p.dej("koren", hadice([(.56*math.cos(a), .56*math.sin(a), .03) for a in np.linspace(0, 2*PI, 25)], .10, 7, 1, False), ploch("#f4faff"), "snih", .2)
    s = v3((.0, 1.15, 0)); p.dej("koren", rot_t([(.30, .42), (.33, .46), (.31, .52), (0, .54)], 18, s), mal("#e8483e", "#a02a40", sum_=0), "vlna.plst", .2)
    for a in (.5, 2.6, 4.7): d = v3((math.cos(a), math.sin(a), 0)); p.dej("koren", hadice([s+d*.30, s+d*.16+[0, 0, .44]], [.045, .05], 7, 2), DR, "drevo", .2)
    p.dej("koren", hadice([(.42, .95, .02), (.36, .72, .50), (.20, .35, .95), (.02, .06, 1.12)], [.045, .035, .022, .012], 7, 5), DR, "drevo", 0); p.dej("koren", hadice([(.02, .06, 1.12), (.0, .0, .6), (0, 0, .1)], .010, 4, 3), ploch("#fff8e8"), M, 0); p.dej("koren", elip((0, 0, .10), (.075, .075, .09)), lambda P, N: np.where((P[:, 2] > .10)[:, None], L3("#ff4a3a"), L3("#ffffff")), M, 0)
    b = v3((-.72, .75, 0)); p.dej("koren", rot_t([(.17, 0), (.19, .02), (.25, .36), (.27, .38), (.24, .37), (.23, .30), (0, .30)], 18, b), mal("#5a78c8", "#38488a", "#a8c0f0", sum_=0), "lesk.kov", .2); t = ell(b+[0, 0, .52], (.085, .05, .24)); p.dej("koren", sit(t, b+[-.15, -.1, .25], b+[.15, .1, .8], .025, .6), mal("#ffa03c", "#e0603a", "#ffd078", sum_=0), "lesk.glazura", 0)
    p.dej("koren", spoj(Sit([b+[0, 0, .70], b+[-.17, 0, .93], b+[0, 0, .86], b+[.17, 0, .93]], [(0, 1, 2), (0, 2, 3), (2, 1, 0), (3, 2, 0)])), ploch("#ffb45a"), M, 0); p.hotovo(ao=.4, dosah=.25, skryte=False)
# ---------- 4-3 ledové varhany ----------
def varhany():
    """Zamrzlý vodopád ve tvaru varhan. Uzly pi_00 až pi_16 (píšťaly zleva doprava), okna píšťal v uzlech ok_XX svítí."""
    p = Postava(); K = "lesk.krystal"; n = 17; R = np.random.default_rng(6); LED = lambda z0, z1, a="#1f4fae", b="#a8e2ff": (lambda P, N: smes(a, b, hlad(z0, z1, P[:, 2]))*(.80+.25*np.abs(N[:, 1:2])))
    # zamrzlý vodopád za píšťalami: závěs s hlubokými záhyby
    p.dej("koren", plocha(lambda u, v: np.stack([(u-.5)*21*(1-.10*v), 1.6+.9*np.cos((u-.5)*PI)*-1+.42*np.sin(u*47+np.sin(v*5)*.6)*(1-.4*v)+.2*np.sin(u*101), -1+v*(8.0+6.8*np.exp(-((u-.5)*3.0)**2)+.9*np.abs(np.sin(u*24)))], 1), 90, 10, tl=0, ven=-1).ven(), LED(-1, 15, '#12296e', '#4f8fd8'), K, .3)
    for i in range(n):
        x = (i-(n-1)/2)*1.10; q = abs(i-(n-1)/2)/((n-1)/2); h = 4.2+8.0*(1-q)**1.15+(1.3 if i in (1, 15) else 0)+(.8 if i in (0, 16) else 0); r = .30+.17*(1-q)+(.10 if i in (0, 1, 15, 16) else 0); y = -.6-.8*(1-q*q); u = "pi_%02d" % i; z = 1.1+.35*math.cos(i*PI); p.uzel(u, (x, y, z))
        p.dej(u, rot_t([(.10, z), (r*.55, z+.35), (r, z+1.25), (r*1.06, z+1.32), (r, z+1.40), (r*.98, z+h-.15), (r*1.10, z+h-.08), (r*1.10, z+h), (r*.80, z+h+.02), (r*.76, z+h-.5), (0, z+h-.52)], 14, (x, y, 0)), LED(z-1, z+h), K, .25)
        p.uzel("ok_%02d" % i, (x, y, z+1.6)); o = kruh(0, 0, r*.52, .27, 12, 0, 3.); f = lambda P, x=x, y=y, r=r: np.hypot(P[:, 0]-x, P[:, 1]-y)-r; p.dej("ok_%02d" % i, nalep(f, o+[x, z+1.78], .025, 2, R=5.), ploch("#d8fbff"), "hladka.ciste.svit", 0); p.dej(u, hadice([(x-r*.62, y-r*.86, z+2.08), (x, y-r*1.12, z+2.16), (x+r*.62, y-r*.86, z+2.08)], [.03, .07, .03], 6, 3), ploch("#ffffff"), K, 0)
        p.dej(u, elip((x, y, z+h+.10), (r*1.16, r*1.16, .24), sub=2), ploch("#ffffff"), "snih", 0)
        for k in range(2): a = R.uniform(-1.2, 1.2); l = R.uniform(.5, 1.5); p.dej(u, strep((x+r*.95*math.sin(a), y-r*.95*math.cos(a), z+h-.1), (0, 0, -1), l, .07, 5, .8), ploch("#c8f0ff"), K, 0)
    # stůl varhan ze sněhu a ledu, klávesy
    p.dej("koren", sit(un(.2, kva((0, -1.0, .3), (20.0, 2.6, 1.6), .35), kva((0, -2.3, .1), (6.2, 1.9, 1.7), .3)), (-10.6, -3.6, -.8), (10.6, .6, 1.5), .26, .4), LED(-1, 1.4), "snih", .4); p.dej("koren", kvader((0, -2.9, 1.10), (4.8, 1.0, .18), .05, 2), mal("#2a4f9a", "#1c3270", sum_=0), M, .2)
    for i in range(15): p.dej("koren", kvader((-2.17+i*.31, -3.02, 1.24), (.27, .82, .12), .03, 2), ploch("#f8fdff"), M, .2); (i % 7) not in (2, 6) and p.dej("koren", kvader((-2.02+i*.31, -2.86, 1.34), (.16, .50, .12), .03, 2), ploch("#24386e"), M, .1)
    p.dej("koren", kvader((0, -2.2, 2.0), (2.4, .10, 1.2), .05, 2, (-14, 0, 0)), LED(1, 3), K, 0); p.hotovo(ao=.35, dosah=1.0, skryte=False, strop=25000)
def notovy_stojan():
    """Ledový stojan na noty, na listu rampouchové noty."""
    p = Postava(); B = lambda P, N: smes("#4a8fe0", "#e0f8ff", hlad(0, 1.4, P[:, 2])); K = "lesk.krystal"; p.dej("koren", strep((0, 0, -.05), (0, 0, 1), 1.25, .07, 6, .1), B, K, .2)
    for a in (.3, 2.4, 4.5): p.dej("koren", strep((0, 0, .30), (math.cos(a), math.sin(a), -.62), .55, .05, 5, .3), B, K, .2)
    p.dej("koren", kvader((0, -.02, 1.32), (.95, .04, .66), .02, 2, (-22, 0, 0)), mal("#fffaf0", "#e8e0f0", sum_=0), PA, .1); r = rotm((-22, 0, 0))
    for k in range(3): p.dej("koren", hadice([v3((0, -.02, 1.32))+r @ v3((x, -.035, .17-.17*k)) for x in (-.38, .38)], .008, 4, 1, False), ploch("#4a4070"), M, 0)
    for x, z in ((-.28, .10), (-.10, -.02), (.08, .12), (.27, -.10)): o = v3((0, -.02, 1.32)); p.dej("koren", elip(o+r @ v3((x, -.045, z)), (.045, .02, .035), (0, 25, 0), 2), ploch("#2a2050"), "lesk.inkoust", 0); p.dej("koren", hadice([o+r @ v3((x+.04, -.045, z)), o+r @ v3((x+.04, -.045, z+.17))], .010, 4, 1, False), ploch("#2a2050"), M, 0)
    p.hotovo(ao=.3, dosah=.2, skryte=False)
if __name__ == "__main__": bezi({f.__name__: f for f in (drak_hlava, drak_zavit, cedule_zzz, lestena_supina, krystal_strom, krystal_snek, zebro_oblouk, zebro_pul, poklad, medved_kopec, stopa_medved, snura_ponozky, ocas_velryby, ledove_kry, rybar_kout, varhany, notovy_stojan)})
