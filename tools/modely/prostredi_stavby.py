"""Velké kulisy a stavby. Čelo míří do -Y (v Godotu +Z), točivé části se točí kolem osy Y (v Godotu Z)."""
from prostredi_lib import *
import prostredi as pr
from prostredi import koruna, kmen, vetev, trava, mech, muchomurka, snehove, hroty, balvan, KN, IN1, IN2, SN1, SN2
DR1, DR2 = "#8a5230", "#cc8a4c"; KM1, KM2 = "#8f89a4", "#cfc8d5"; ZL, ZL2 = "#e0a024", "#ffd95e"
OK1, OK2 = "#f09a30", "#ffdc78"      # svit oken
# ---------- stavebnice domů ----------
def taska(bm, p, du, dv, n, w, l, th, kul=.28):
    """Jedna taška: p střed spodní hrany, du šířka, dv nahoru po spádu, n ven."""
    Q = [(-.5, 1, .15), (-.5, kul, .85), (-.26, 0, 1), (.26, 0, 1), (.5, kul, .85), (.5, 1, .15)]; T = [bm.verts.new(p+du*x*w+dv*y*l+n*th*z) for x, y, z in Q]; B = [bm.verts.new(p+du*x*w+dv*y*l-n*th*.5) for x, y, z in Q[:]]
    bm.faces.new(T); [bm.faces.new([T[i], B[i], B[i+1], T[i+1]]) for i in range(5)]
def pokryj(m, S, nu, nv, c, mat="hladka", th=.05, kryt=1.45, seed=0, var=.10, u="", kul=.28, uzav=False, sirka=None):
    """Položí řady tašek na plochu S(u, v) -> bod; v 0 okap, 1 hřeben. nu může být funkce řady."""
    q = rnd(seed); e = 1e-3; c = c if isinstance(c, list) else [c]
    for j in range(nv):
        n_ = nu(j) if callable(nu) else nu; v = j/nv; by = {}
        for i in range(n_+(0 if uzav else (j % 2))):
            uu = (i+(.5 if (j % 2 == 0) else (0 if not uzav else 0)))/n_
            if not uzav: uu = min(1-.18/n_, max(.18/n_, uu))
            p = Vector(S(uu, v)); a = Vector(S(uu+e, v))-Vector(S(uu-e, v)); b = Vector(S(uu, min(1, v+.5/nv)))-p; w = a.length/(2*e)/n_*.97; l = b.length*2*kryt; du = a.normalized(); dv = (b.normalized()+du*q.uniform(-.05, .05)).normalized(); n = du.cross(dv).normalized(); k = q.randrange(len(c)); bm = by.setdefault((k, q.randrange(3)), bmesh.new()); taska(bm, p+dv*q.uniform(-.02, .02)*l, du, dv, n, w*q.uniform(.94, 1.03), l, th*q.uniform(.8, 1.3), kul)
        for (k, z), bm in by.items(): m.p(bm, mat, *c[k], var=var, sh=.12, u=u, ang=30)
def sedlo(X, Y, z0, z1, kon=1.22, prohn=.18, sw=False, cx=0, cy=0):
    """Plochy sedlové střechy s hřebenem podél Y (sw: podél X). Vrací S(strana) -> funkce(u, v)."""
    def mk(s):
        def S(u, v): y = (u*2-1)*Y*s; x = s*X*(1-v); z = z0+(z1-z0)*v**kon+prohn*((y/Y)**2-.6)*(.35+.65*v); return Vector((cx+x, cy+y, z)) if not sw else Vector((cx-y, cy+x, z))
        return S
    return mk
def strecha(m, SF, nu, nv, c, spod=("#7a4a34", "#a86a44"), tl=.12, mat="hladka", okraj=("#8a5230", "#cc8a4c"), th=.05, seed=0, hreben=None, kul=.28, r_okraj=.07):
    """Sedlová střecha: podklad, tašky, štítová prkna, hřebenáče."""
    for s in (-1, 1):
        S = SF(s); nx, ny = 8, 6; bm = bmesh.new(); T = [[bm.verts.new(S(i/nx, j/ny)) for j in range(ny+1)] for i in range(nx+1)]; B = [[bm.verts.new(S(i/nx, j/ny)-Vector((0, 0, tl*1.4))) for j in range(ny+1)] for i in range(nx+1)]
        for i in range(nx):
            for j in range(ny): bm.faces.new([T[i][j], T[i+1][j], T[i+1][j+1], T[i][j+1]]); bm.faces.new([B[i][j], B[i][j+1], B[i+1][j+1], B[i+1][j]])
            bm.faces.new([T[i][0], B[i][0], B[i+1][0], T[i+1][0]])
        for i in (0, nx):
            for j in range(ny): f = [T[i][j], T[i][j+1], B[i][j+1], B[i][j]]; bm.faces.new(f if i == 0 else f[::-1])
        m.p(bm, "hladka", *spod, sh=.1, ang=30); pokryj(m, S, nu, nv, c, mat, th, seed=seed+s, kul=kul)
        if okraj:
            for u in (0, 1): m.p(tube([S(u, v)-Vector((0, 0, .06)) for v in np.linspace(-.0, 1, 7)], [r_okraj]*7, 6), "hladka", *okraj, sh=.15)
    if hreben:
        S = SF(1); n = hreben[0]
        for i in range(n): a, b = S(i/n, 1), S((i+1)/n, 1); d = (b-a); m.p(tube([a-d*.06, a+d*.5, b+d*.06], [hreben[1]*1.12, hreben[1], hreben[1]*.92], 8), "hladka", *hreben[2], var=.08, sh=.15)
def na_zed(b, loc, rz): return move(b, loc, (0, 0, rz))
def okno(m, loc, w=.6, h=.7, rz=0, ram=(DR1, DR2), sklo=(OK1, OK2), okenice=None, oblouk=True, truhlik=None, seed=0, srdicko=None):
    """Okno na stěně otočené o rz (0 = čelo do -Y), loc = střed. Svítící tabulky, rám, okenice, truhlík s květinami."""
    pts = [(-w/2, -h/2), (w/2, -h/2), (w/2, h/2)]+([(w/2*math.cos(a), h/2+w*.32*math.sin(a)) for a in np.linspace(0, pi, 7)[1:-1]] if oblouk else [])+[(-w/2, h/2)]
    A = lambda b: na_zed(b, loc, rz); m.p(A(flat_shape(pts, .06, 0)), "hladka.svit", *sklo, sh=0, ao=.3)
    P_ = [(x, -.05, z) for x, z in pts]; m.p(A(tube([*P_, P_[0], P_[1]], .055, 5, False)), "hladka", *ram, sh=.1); zt = h/2+(w*.32 if oblouk else 0)
    m.p(A(lat((.045, .06, h+(w*.32 if oblouk else 0)), (0, -.05, (zt-h/2)/2), .012)), "hladka", *ram, sh=0); m.p(A(lat((w, .06, .045), (0, -.05, h*.12), .012)), "hladka", *ram, sh=0); m.p(A(lat((w+.24, .16, .08), (0, -.08, -h/2-.04), .02)), "hladka", *ram, sh=.1)
    if okenice:
        for s in (-1, 1):
            m.p(A(move(lat((w*.52, .05, h*1.06), (s*w*.29, -.02, 0), .02), (s*(w/2+.05), -.06, 0), (0, 0, s*.28))), "hladka", *okenice, sh=.12)
            m.p(A(move(flat_shape(srdce(.10, 6), .03, 0), (s*(w*.79+.05), -.10-.0, .02), (0, 0, s*.28)) if 1 else None), "hladka", srdicko or "#fff0dc", sh=0)
    if truhlik:
        m.p(A(polstar((w+.30, .22, .17), (0, -.18, -h/2-.14), .04, 3)), "hladka", *truhlik, sh=.1); q = rnd(seed)
        m.p(A(merge(*[ball((.10, .09, .08), (-w/2-.05+i*(w+.1)/4, -.18, -h/2-.03), 1) for i in range(5)])), "listi", "#3f8a34", "#8fce50", sh=.1)
        for i in range(6): c = ("#ff5a6a", "#ffd23c", "#fff4f0", "#ff8ac0")[i % 4]; m.p(A(ball((.055, .055, .05), (-w/2-.08+i*(w+.16)/5, -.24+q.uniform(-.03, .05), -h/2+.04+q.uniform(-.03, .05)), 1)), "hladka", c, sh=0)
def dvere(m, loc, w=.85, h=1.35, rz=0, c=(DR1, DR2), ram=(KM1, KM2), kamen_=True, klika=1, n=5):
    A = lambda b: na_zed(b, loc, rz); f = lambda x: h-w*.42+math.sqrt(max(0, 1-(2*x/w)**2))*w*.42
    for i in range(n): x = -w/2+w*(i+.5)/n; m.p(A(lat((w/n*.95, .10, f(x*.9)), (x, -.02, f(x*.9)/2), .018)), "hladka", *c, var=.09, sh=.2)
    for z in (h*.25, h*.68): m.p(A(lat((w*.80, .04, .08), (-.04, -.085, z), .012)), "kov", "#4d4a78", "#8c8cc4", sh=0)
    m.p(A(ball(.05, (klika*w*.32, -.12, h*.47), 1)), "kov", ZL, ZL2, sh=0); m.p(A(lat((w+.5, .42, .12), (0, -.18, .04), .03)), "hladka", *ram)
    if kamen_:
        k = 4; r = rnd(int(h*10)); zz = h-w*.42
        for s in (-1, 1):
            for i in range(k): m.p(A(polstar((.20*r.uniform(.9, 1.15), .2, zz/k*.97), (s*(w/2+.09), -.05, zz*(i+.5)/k), .04, 3)), "hladka", *ram, var=.08, sh=.1)
        for i in range(7):
            a0 = pi*(i+.5)/7; m.p(A(move(polstar((.22, .22, .235*w/.85*1.0), (0, 0, 0), .04, 3), ((w/2+.09)*math.cos(a0), -.05, zz+(w*.42+.10)*math.sin(a0)), (0, -a0, 0))), "hladka", *ram, var=.08, sh=.1)
def komin(m, x, y, z0, z1, r=.24, c=(KM1, KM2), naklon=.12, seed=0, cap=True):
    """Křivý kamenný komín z točených vrstev."""
    q = rnd(seed); n = max(3, round((z1-z0)/.26)); 
    for i in range(n):
        t = i/(n-1); z = lerp(z0, z1, (i+.5)/n); xx = x+naklon*math.sin(t*3.2+seed)*1.0; k = 1-.12*t
        for j in range(4): a = j*pi/2+i*.7+pi/4; m.p(move(polstar((r*1.05*k, r*1.05*k, (z1-z0)/n*1.02), (0, 0, 0), .05, 3), (xx+math.cos(a)*r*.62*k, y+math.sin(a)*r*.62*k, z), (0, 0, i*.7+q.uniform(-.1, .1))), "hladka", *c, var=.10, sh=.05)
    xx = x+naklon*math.sin(3.2+seed)
    if cap: m.p(lathe([(r*.7, z1-.02), (r*1.45, z1+.02), (r*1.5, z1+.12), (r*1.1, z1+.16), (r*.75, z1+.12), (0, z1+.05)], 12, (xx, y, 0)), "hladka", *c)
    return Vector((xx, y, z1))
def zed(m, s, loc, mat, c, r=.12, puff=.04, n=(4, 4, 4)): m.p(polstar(s, loc, r, n, (puff, puff, 0)), mat, *c, sh=.3)
def stit(m, X, Y, z0, z1, mat, c, kon=1.22, d=0, sw=False):
    """Štítová stěna pod sedlem (obě strany)."""
    pts = [(-X*(1-v), z0+(z1-z0)*v**kon) for v in np.linspace(0, 1, 6)]+[(X*(1-v), z0+(z1-z0)*v**kon) for v in np.linspace(1, 0, 6)[1:]]
    b = flat_shape(pts, 2*Y, 0); m.p(b if not sw else move(b, rot=(0, 0, pi/2)), mat, *c, sh=.15)
def lizatko(m, p, h, R, c1, c2, naklon=0, seed=0):
    x, y = p; t = Vector((x+naklon*h, y, h)); m.p(tube([(x, y, 0), t], .035, 6), "hladka", "#fff0e0", "#ffffff"); m.p(move(lathe([(0, -.06), (R*.9, -.06), (R, 0), (R*.9, .06), (0, .06)], 18), t+Vector((0, 0, R*.8)), (pi/2, 0, 0)), "hladka", c1, sh=.1); m.p(move(spirala(R*.92, .045, 2.3, 34, 4), t+Vector((0, -.06, R*.8))), "hladka", c2, sh=0)
def hulka(m, pts, r, c=("#e02a3e", "#ffffff"), n=16, u=""):
    """Pruhovaná cukrová hůlka podél křivky."""
    K = curve(pts, 6); k = len(K)
    b = tube(K, r, 8); cs = [Vector(p) for p in K]
    def sh(co, no): i = min(range(k), key=lambda j: (cs[j]-co).length); return lin(c[(i//2) % 2])[:3]
    m.p(b, "hladka", shade=sh, sh=0, u=u)
def bonbony(m, L, r=.07, c=("#ff4a5a", "#ffd23c", "#4ac86a", "#4aa8f0", "#b06af0", "#ff9a3a")):
    for i, (p, n) in enumerate(L): m.p(smer(ball((r, r, r*.55), sub=2), n, p), "hladka", c[i % len(c)], sh=.08, ao=.5)
# ---------- PERNÍKOVÝ LES ----------
def chaloupka_pernik():
    m = Model(); PE = ("#b8652c", "#e8a058"); BI = "#fff8f0"; X, Y = 1.95, 1.70; SF = sedlo(X, Y, 1.55, 3.75, 1.15, .22)
    m.p(lathe([(2.25, -.05), (2.2, .08), (1.9, .12), (0, .12)], 24), "hladka", "#e8c8a8", BI); zed(m, (2.75, 2.75, 1.9), (0, 0, .95), "pernik", ("#e0a880", "#ffffff"), .14, .05); stit(m, 1.50, 1.36, 1.55, 3.30, "pernik", ("#e8c0a0", "#ffffff"), 1.1)
    strecha(m, SF, 7, 6, [("#8a4a30", "#c07a4c"), ("#7a3e2a", "#b06c44")], ("#4a261c", "#6a3826"), okraj=None, th=.07, kul=.45)
    # poleva: okapy, štíty, hřeben
    for s in (-1, 1):
        S = SF(s); q = rnd(3+s); n = 12
        m.p(tube([S(t, .015)+Vector((0, 0, .06)) for t in np.linspace(0, 1, 15)], [.12+.02*math.sin(i*2.1) for i in range(15)], 7), "hladka", "#f0dcd0", BI, sh=.05)
        for i in range(n): p = S((i+.5)/n, 0)+Vector((s*.05, 0, .02)); L = q.uniform(.12, .34); m.p(merge(tube([p, p-Vector((0, 0, L))], [.075, .055], 6), ball((.066, .066, .075), p-Vector((0, 0, L)), 1)), "hladka", "#f0dcd0", BI, sh=.05)
        for u in (0, 1):
            E = [S(u, v)+Vector((0, (-1 if (u == 0) == (s > 0) else 1)*.05, .03)) for v in np.linspace(0, 1, 9)]; m.p(tube(E, [.13+.02*(i % 2) for i in range(9)], 7), "hladka", "#f0dcd0", BI, sh=.05)
            for i in range(1, 8): p = E[i]; L = q.uniform(.08, .26); m.p(tube([p, p-Vector((0, 0, .1+L)), p-Vector((0, 0, .14+L))], [.07, .055, .03], 6), "hladka", "#f0dcd0", BI, sh=.05)
        L = []
        for a in range(3):
            for b in range(4): p = S((b+.5+(a % 2)*.35)/4.4, .22+a*.24); n_ = Vector((s*.75, 0, .66)); L.append((p+n_*.09, n_))
        bonbony(m, L, .10)
    S = SF(1); m.p(tube([S(t, 1)+Vector((0, 0, .02)) for t in np.linspace(-.02, 1.02, 13)], [.17+.03*math.sin(i*1.9) for i in range(13)], 8), "hladka", "#f0dcd0", BI, sh=.05)
    for i in range(6): p = S((i+.5)/6, 1); m.p(lathe([(.11, .10), (.12, .16), (.07, .28), (0, .34)], 10, p), "hladka", ("#ff6a8a", "#8ae07a", "#ffc83a", "#7ac8ff", "#c88aff", "#ff8a4a")[i], sh=.2)
    # čelo
    dvere(m, (0, -1.44, .10), .90, 1.38, c=("#5a2f22", "#8a4c34"), ram=("#f0dcd0", BI), kamen_=False, n=4); m.p(move(flat_shape(srdce(.17, 10), .05, .01), (0, -1.55, 1.02)), "hladka", "#e02a4a", "#ff6a7a", sh=0)
    for s in (-1, 1): hulka(m, [(s*.60, -1.55, .05), (s*.60, -1.55, .9), (s*.56, -1.55, 1.35), (s*.30, -1.55, 1.62), (0, -1.55, 1.70)], .075)
    bonbony(m, [((s*.0+x, -1.57, z), (0, -1, 0)) for s in (1,) for x, z in ((-1.15, .30), (-.80, .22), (.80, .22), (1.15, .30))], .085)
    for s in (-1, 1): m.p(move(lathe([(.20, -.04), (.27, -.04), (.27, .06), (.20, .06), (.20, -.04)], 16, cap=False), (s*1.0, -1.42, 1.02), (pi/2, 0, 0)), "hladka", "#f0dcd0", BI, sh=0); m.p(move(lathe([(0, .02), (.22, .02)][::-1], 16), (s*1.0, -1.42, 1.02), (pi/2, 0, 0)), "hladka.svit", OK1, OK2, sh=0, ao=.3); m.p(merge(lat((.40, .05, .04), (s*1.0, -1.47, 1.02), .01), lat((.04, .05, .40), (s*1.0, -1.47, 1.02), .01)), "hladka", BI, sh=0)
    m.p(move(flat_shape(srdce(.30, 14), .06, .0), (0, -1.41, 2.32)), "hladka.svit", OK1, OK2, sh=0, ao=.3); K = [(x*1.08, -1.46, z*1.08+2.32) for x, z in srdce(.30, 12)]; m.p(tube(K+[K[0]], .06, 6, False), "hladka", "#f0dcd0", BI, sh=0); bonbony(m, [((x, -1.43, z), (0, -1, 0)) for x, z in ((-.62, 1.95), (.62, 1.95), (0, 2.90), (-.36, 2.72), (.36, 2.72))], .07)
    for s in (-1, 1):       # boční okna a zdobení
        okno(m, (s*1.43, .05, 1.05), .62, .62, s*pi/2, ram=("#f0dcd0", BI)); K = [(s*1.47, y, .32+.05*math.sin(y*9)) for y in np.linspace(-1.2, 1.2, 25)]; m.p(tube(K, .035, 5), "hladka", BI, sh=0); bonbony(m, [((s*1.46, y, .52), (s, 0, 0)) for y in (-1.05, -.55, .6, 1.05)], .08)
    # křivý komín s polevou
    a = []; 
    for i in range(5): z = 2.7+i*.33; x = 1.02+.16*math.sin(i*1.3); a.append((x, z)); m.p(move(polstar((.52, .52, .36), (0, 0, 0), .08, 3, .01), (x, .55, z), (0, .10*math.cos(i*1.3), i*.25)), "pernik", "#e0a880", "#ffffff", var=.08, sh=.1)
    x, z = a[-1]; m.p(lathe([(.30, z+.10), (.38, z+.16), (.36, z+.28), (.22, z+.30), (.16, z+.22), (0, z+.18)], 12, (x, .55, 0)), "hladka", "#f0dcd0", BI, sh=.05); m.p(move(kapky_dolu(.34, z+.18, 9, 5, (.05, .07), (.08, .30)), (x, .55, 0)), "hladka", "#f0dcd0", BI, sh=.05)
    lizatko(m, (-1.75, -1.85), .95, .36, "#ff5a8a", "#ffe8f0", -.06); lizatko(m, (-1.35, -2.10), .55, .26, "#ffc83a", "#fff6d8", .05); lizatko(m, (1.80, -1.75), 1.10, .38, "#5ac8f0", "#f0fcff", .08); hulka(m, [(1.35, -2.05, 0), (1.35, -2.05, .55), (1.40, -2.05, .78), (1.58, -2.05, .80), (1.62, -2.05, .62)], .065, ("#3aa84a", "#ffffff"))
    for x, y, r in ((0, -2.05, .30), (.12, -2.55, .26), (-.10, -3.0, .24)): m.p(lathe([(r, 0), (r*1.05, .05), (r*.9, .10), (0, .11)], 14, (x, y, 0)), "pernik", "#e8c0a0", "#ffffff"); bonbony(m, [((x+r*.5*math.cos(a), y+r*.5*math.sin(a), .11), (0, 0, 1)) for a in (0, 2.1, 4.2)], .04)
    q = rnd(4); m.p(merge(*[lathe([(.16, 0), (.17, .08), (.10, .24), (0, .30)], 9, P(2.0+q.uniform(-.1, .1), a, .05)) for a in (.4, 1.2, 2.3, 3.0)]), "hladka", "#48b85a", "#a8ec8a", sh=.1)
    m.deform(lambda c: Vector((c.x+.06*math.sin(c.z*1.3)*min(1, c.z), c.y, c.z)) if c.y > -1.7 or c.z > 1.8 else c); m.hotovo(ao=.6, dosah=.6)
def domek_houba():
    m = Model(); b = lathe([(.95, -.05), (.98, .15), (.86, .5), (.76, .95), (.74, 1.35), (.82, 1.65), (.7, 1.75)], 22); m.p(wobble(b, .05, 1.8, 3), "hladka", "#d8b48a", "#fff4dc", sh=.3)
    pro = [(.70, 1.62), (1.30, 1.50), (1.66, 1.46), (1.78, 1.55), (1.74, 1.78), (1.52, 2.15), (1.15, 2.52), (.65, 2.82), (.2, 2.96), (0, 2.98)]; kr = lambda c: Vector((c.x*(1+.03*math.sin(math.atan2(c.y, c.x)*3))+.10*max(0, c.z-1.6)**1.5, c.y*(1+.03*math.sin(math.atan2(c.y, c.x)*3)), c.z+.05*math.sin(math.atan2(c.y, c.x)*2+1)*(c.z < 2.2)))
    m.p(fn(lathe(pro, 34), kr), "hladka", shade=lambda c, n: lin("#f0d2b0")[:3] if n.z < -.4 else mix(lin("#b01c34"), lin("#ff5a48"), min(1, max(0, (c.z-1.5)/1.3)))[:3], sh=0); m.p(kolem(lambda i: tube([(.75, 0, 1.60), (1.2, 0, 1.50), (1.62, 0, 1.45)], [.03, .035, .015], 4, False), 24), "hladka", "#e2b98e")
    for r, a, w in ((.05, 0, .30), (.95, -1.9, .24), (.98, -.75, .20), (.92, .5, .24), (.95, 1.75, .22), (.92, 3.0, .23), (1.50, -1.35, .17), (1.52, -2.55, .15), (1.52, -.2, .16), (1.50, 1.1, .17), (1.5, 2.4, .16), (1.5, 3.7, .13)): z = np.interp(r, (0, .2, .65, 1.15, 1.52, 1.74), (2.98, 2.96, 2.82, 2.52, 2.15, 1.78)); n = P(1, a, 2.2*(1-r/1.9)+.25).normalized(); m.p(fn(smer(ball((w, w*.92, w*.28), sub=2), n, P(r, a, z)), kr), "hladka", "#f4dcc4", "#fffdf4", sh=.1)
    dvere(m, (0, -.90, .08), .66, 1.10, c=("#3a7a5a", "#6ab88a"), ram=(KM1, KM2), n=4); okno(m, (-.70, -.55, .95), .34, .34, -.92, ram=(DR1, DR2)); okno(m, (.72, -.52, 1.0), .34, .34, .95, ram=(DR1, DR2)); okno(m, (.14, -1.72, 1.98), .40, .32, 0, ram=(DR1, DR2)); m.p(polstar((.66, .95, .70), (.14, -1.24, 2.02), .12, 4, .02), "hladka", "#e8cba6", "#fff4dc"); m.p(move(lathe([(.47, 0), (.50, .04), (.36, .20), (.14, .30), (0, .32)], 16), (.14, -1.36, 2.34), (0, 0, 0)), "hladka", "#b01c34", "#ff5a48", sh=.1)
    k = komin(m, .80, .30, 2.35, 3.25, .16, seed=2); muchomurka(m, .62, .32, (1.25, -.75, 0), .1, a=-.5, seed=2, nt=5, seg=14); muchomurka(m, .40, .20, (1.0, -1.05, 0), .12, a=-1.5, seed=3, nt=4, seg=10)
    for x, y in ((0, -1.45), (.10, -1.85)): m.p(kamen((.26, .20, .07), (x, y, .02), int(-y*9), 2, 6), "hladka", KM1, KM2)
    for i, (x, y) in enumerate(((-1.0, -.85), (-1.15, -.45), (1.1, .4), (-.8, -1.15))): trava(m, 6, .16, .36, .065, i, loc=(x, y, 0))
    mech(m, [P(.95, a, .05) for a in (-2.2, -.9, 1.5, 3)], .2); m.p(tube(curve([(-.42, -.95, 1.35), (-.48, -1.12, 1.42), (-.50, -1.16, 1.30)], 3), .02, 4), "kov", "#8a5a20", ZL); m.p(lathe([(.03, 1.06), (.07, 1.10), (.07, 1.24), (.03, 1.29)], 7, (-.50, -1.16, 0)), "hladka.svit", OK1, OK2, sh=0)
    m.deform(lambda c: Vector((c.x, c.y, c.z+.42*min(1, max(0, (c.z-1.15)/.25)))) if c.xy.length < 2.4 and not (c.z < 1.4 and c.xy.length > 1.3) and not (c.z < 1.35 and c.y < -.95) else c); m.hotovo(ao=.6, dosah=.6)
def strom_sova():
    m = Model(); kmen(m, [(0, 0, -.1), (-.08, 0, .8), (.06, 0, 1.8), (.0, 0, 2.7), (.05, 0, 3.3)], [.82, .70, .66, .58, .42], koreny=6, roz=.62, seg=24, n=5, seed=2)
    for a, z, L in ((.2, 2.5, 1.5), (3.0, 2.45, 1.5), (4.6, 2.9, 1.0), (1.6, 2.7, 1.3)): vetev(m, P(.35, a, z), P(L, a, z+1.0), .27, .12, ohyb=.18, seg=8)
    koruna(m, [((-1.45, 0, 3.6), .92), ((1.45, .1, 3.65), .95), ((0, -.75, 3.95), .88), ((.0, 1.0, 3.8), .98), ((-.70, .1, 4.4), .92), ((.75, 0, 4.45), .90), ((0, .1, 4.95), .72)], seed=21, lst=80)
    m.p(fn(ball((.34, .16, .42), (0, -.60, 1.95), 3), lambda c: c), "hladka", "#3a2030", sh=0); K = [(.40*math.cos(a), -.67-.02*math.cos(a*2), 1.95+.49*math.sin(a)) for a in np.linspace(0, TAU, 19)]; m.p(tube(K, [.085+.015*math.sin(i*2) for i in range(19)], 7, False), "kura", "#8a5a3c", "#d8a470"); m.p(ball((.30, .05, .12), (0, -.70, 1.62), 1), "hladka", "#e0b070", "#f6d9a0", sh=0)
    m.uzel("dvirka", (-.36, -.74, 1.95)); b = flat_shape([(.33*math.cos(a), .41*math.sin(a)) for a in np.linspace(0, TAU, 16, False)], .07, .015); m.p(move(b, (-.60, -1.0, 1.95), (0, 0, -1.05)), "drevo", DR1, DR2, u="dvirka"); m.p(ball(.045, (-.76, -1.20, 1.95), 1), "kov", ZL, ZL2, u="dvirka", sh=0)
    # svítící oči v dutině
    for s in (-1, 1): m.p(ball((.085, .03, .10), (s*.12, -.735, 2.04), 2), "hladka.svit", "#f0b030", "#ffe88a", sh=0, ao=0); m.p(ball((.035, .02, .05), (s*.12, -.765, 2.04), 1), "hladka", "#2a1a30", sh=0, ao=0)
    for i in range(6): z = .30+i*.26; m.p(move(polstar((.42, .16, .07), (0, 0, 0), .025, 3), (.50+.02*math.sin(i*2), -.62+.03*i, z), (0, 0, .75)), "hladka", DR1, DR2, var=.1)
    for z, a in ((1.1, -2.3), (1.35, -2.1), (.8, -2.55)): m.p(move(fn(lathe([(.22, 0), (.24, .03), (.12, .09), (0, .10)], 12), lambda c: c), P(.70, a, z)), "hladka", "#e08a4a", "#ffcf8a", sh=.1)
    m.p(tube([(.9, -.05, 3.05), (.92, -.1, 2.5)], .015, 3), "hladka", "#8a5a20"); m.p(lathe([(.05, 2.18), (.12, 2.22), (.12, 2.42), (.05, 2.5)], 8, (.92, -.1, 0)), "hladka.svit", OK1, OK2, sh=0); m.p(lathe([(.15, 2.42), (.06, 2.54), (0, 2.56)], 8, (.92, -.1, 0)), "kov", "#8a5a20", ZL)
    for i, a in enumerate((-2.6, -1.0, .6)): trava(m, 7, .2, .42, .07, i, loc=P(1.15, a))
    mech(m, [P(.95, a, .12) for a in (-2.0, -.6, 1.2, 2.8)], .24); m.hotovo(ao=.6, dosah=.9)
def lucerna_tvar(m, p, k=1., u="", telo=("#4d4a78", "#8c8cc4")):
    p = Vector(p); L = lambda pr, n=8: lathe([(r*k, z*k) for r, z in pr], n, p); m.p(L([(.10, 0), (.15, .02), (.15, .05), (.11, .07)]), "kov", *telo, u=""); m.p(L([(.20, .36), (.21, .39), (.13, .46), (.05, .52), (.06, .55), (0, .60)]), "kov", *telo, u="")
    for i in range(4): a = i*pi/2+pi/4; m.p(tube([p+P(.12*k, a, .05*k), p+P(.165*k, a, .37*k)], .016*k, 4), "kov", *telo)
    m.p(L([(.08, .06), (.125, .16), (.135, .28), (.10, .37)], 12), "hladka.svit", "#ffa628", "#ffe58a", u=u, sh=0, ao=0)
def hrazdeni(m, body, r=.09, c=(DR1, DR2)):
    for a, b in body: a, b = Vector(a), Vector(b); d = b-a; q = smer(lat((r*2, r*2, d.length), (0, 0, d.length/2), .025), d, a); m.p(q, "hladka", *c, var=.08, sh=.1)
def kytice(m, p, n=5, R=.3, seed=0, c=("#ff6a7a", "#ffcf3a", "#fff4f0", "#a878ea")):
    q = rnd(seed); trava(m, 7, R, .34, .06, seed, loc=p)
    for i in range(n): e = P(R*math.sqrt((i+.5)/n), i*2.4+seed, q.uniform(.28, .44))+Vector(p); pr.kvitko(m, (0, 0, 0), .11, c[i % len(c)]) if 0 else m.p(merge(*[move(ball((.05, .036, .016), (.05, 0, 0), 1), e, (q.uniform(-.3, .3), -.3, j*TAU/5)) for j in range(5)]), "hladka", c[i % len(c)], sh=0); m.p(ball(.028, e+Vector((0, 0, .02)), 1), "hladka", "#ffd23c", sh=0); m.p(tube([e-Vector((0, 0, .3)), e], .012, 3, False), "hladka", "#4f9a3a", sh=0)
# ---------- ČESKÁ VESNICE A MLÝN ----------
RED = [("#a83c2c", "#e0704c"), ("#b84a30", "#ec8458"), ("#98342c", "#cc5c44")]
def chalupa():
    m = Model(); X, Y = 2.0, 2.55; W, D = 4.1, 2.9     # hřeben podél X, čelo -Y
    q = rnd(2); m.uzel("klady_x", (0, 0, 0), rot=Euler((0, pi/2, 0)))
    for i in range(20): a = TAU*i/20; w = 1/max(abs(math.cos(a))/(W/2+.08), abs(math.sin(a))/(D/2+.08)); m.p(kamen((.30, .26, .24), P(w, a, .12), i, 2, 6), "hladka", KM1, KM2, var=.1)
    m.p(box((W-.1, D-.1, 1.85), (0, 0, 1.05), 0), "hladka", "#e8d8c0", "#fff4e0", sh=.15)
    for i in range(6):       # roubení: klády a bílé spáry
        z = .42+i*.29; r = .135
        for s in (-1, 1): m.p(tube([(-W/2-.18, s*(D/2-.03), z), (0, s*(D/2), z), (W/2+.18, s*(D/2-.03), z)], r, 8), "kura", "#7a4a30", "#a8683f", u="klady_x", var=.08, sh=.1); m.p(tube([(s*(W/2-.03), -D/2-.18, z+.12), (s*W/2, 0, z+.12), (s*(W/2-.03), D/2+.18, z+.12)], r, 8), "hladka", "#7a4a30", "#a8683f", var=.08, sh=.1); [m.p(ball((.03, .11, .11), (s*(W/2+.19), t*(D/2-.03), z), 1), "hladka", "#e0b070", "#f2cc90", sh=0) for t in (-1, 1)]; [m.p(ball((.11, .03, .11), (t*(W/2-.03), s*(D/2+.19), z+.12), 1), "hladka", "#e0b070", "#f2cc90", sh=0) for t in (-1, 1)]
    SF = sedlo(X, Y, 1.95, 4.15, 1.12, .16, sw=True); stit(m, 1.62, 2.12, 2.05, 3.95, "hladka", ("#e8d8c0", "#fff6e6"), 1.05, sw=True)
    for s in (-1, 1): hrazdeni(m, [((s*2.15, -1.55, 2.12), (s*2.15, 1.55, 2.12)), ((s*2.15, 0, 2.1), (s*2.15, 0, 3.7)), ((s*2.15, -.75, 2.1), (s*2.15, -.25, 3.35)), ((s*2.15, .75, 2.1), (s*2.15, .25, 3.35))], .07); okno(m, (s*2.14, 0, 2.62), .36, .36, s*pi/2, okenice=None)
    # došková střecha: vrstvy slámy s třepením
    SL = [("#b8862e", "#f0cf6a"), ("#a87828", "#e4bd58"), ("#c4923a", "#f8dc84")]; strecha(m, SF, 13, 6, SL, ("#8a6428", "#c49a48"), .2, "kura", None, .13, kul=.16)
    for s in (-1, 1):
        for uu in (0, 1): S_ = SF(s); m.p(tube([S_(uu, v)+Vector((0, 0, -.02)) for v in np.linspace(0, 1, 8)], [.15]*8, 7), "srst", "#a87828", "#e4bd58", sh=.15)
    S_ = SF(1)
    for i in range(9): a, b = S_(i/9, 1), S_((i+1)/9, 1); m.p(tube([a+Vector((0, 0, .02)), a.lerp(b, .5)+Vector((0, 0, .05)), b+Vector((0, 0, .02))], [.20, .17, .20], 8), "srst", "#a87828", "#e8c260", var=.08, sh=.15); m.p(tube([a+Vector((.0, y, .02+math.sqrt(max(0, .045-y*y)))) for y in np.linspace(-.2, .2, 6)], .03, 4), "hladka", "#8a5a28", sh=0)
    MO = ("#2a6ab0", "#5aa8e8"); okno(m, (-1.20, -1.60, 1.18), .62, .62, 0, ("#e8dcc8", "#fffaf0"), okenice=MO, truhlik=(DR1, DR2), srdicko="#fff0dc"); okno(m, (1.38, -1.60, 1.18), .62, .62, 0, ("#e8dcc8", "#fffaf0"), okenice=MO, truhlik=(DR1, DR2), seed=2, srdicko="#fff0dc"); dvere(m, (.10, -1.60, .10), .84, 1.42, c=("#3a7a4a", "#6ab86a"), ram=("#e8dcc8", "#fffaf0"), kamen_=False)
    for t in np.linspace(0, 1, 9): a = pi*t; m.p(ball((.05, .02, .05), (.10+.56*math.cos(a), -1.66, 1.10+.50*math.sin(a)), 1), "hladka", ("#e23a4e", "#ffd23c", "#3a9ae8")[int(t*8) % 3], sh=0)
    m.p(tube([(.10+.50*math.cos(a), -1.62, (1.08+.46*math.sin(a)) if 0 < a < pi else .1) for a in [-.01, *np.linspace(0, pi, 11), pi+.01]], .07, 6), "hladka", "#e8dcc8", "#fffaf0", sh=.1)
    for s in (-1, 1): okno(m, (s*2.14, .1, 1.15), .55, .55, s*pi/2, ("#e8dcc8", "#fffaf0"), okenice=MO, srdicko="#fff0dc")
    komin(m, -1.05, .45, 3.0, 4.55, .26, ("#e0d0bc", "#fff8ea"), .08, 3)
    hrazdeni(m, [((-.3, -2.1, .48), (-1.5, -2.1, .48))], .07); m.p(lat((1.35, .36, .08), (-.98, -2.05, .46), .025), "hladka", DR1, DR2); [m.p(lat((.1, .3, .44), (x, -2.05, .22), .02), "hladka", DR1, DR2) for x in (-1.5, -.46)]
    kytice(m, (1.3, -2.0, 0), 6, .32, 1); kytice(m, (2.0, -1.85, 0), 5, .28, 2); kytice(m, (-2.0, -1.8, 0), 5, .25, 3); m.p(merge(*[kamen((.28, .22, .07), (x, y, .02), i, 2, 6) for i, (x, y) in enumerate(((.1, -2.25), (.25, -2.7)))]), "hladka", KM1, KM2)
    m.deform(lambda c: Vector((c.x+.05*math.sin(c.z*1.2)*min(1, c.z), c.y, c.z))); m.hotovo(ao=.6, dosah=.6)
def mlynske_kolo(m, u, c, R=1.6, w=.62, n=12):
    x, y, z = c
    for s in (-1, 1):
        yy = y+s*w/2; m.p(move(lathe([(R*.80, -.05), (R*.95, -.05), (R*.95, .05), (R*.80, .05), (R*.80, -.05)], 28, cap=False), (x, yy, z), (pi/2, 0, 0)), "hladka", DR1, DR2, u=u, sh=.1)
        for i in range(6): m.p(move(lat((.13, .09, R*1.7), (0, 0, 0), .025), (x, yy, z), (0, i*pi/6, 0)), "hladka", "#7a4628", "#b87440", u=u, sh=0, var=.08)
        m.p(move(lathe([(0, -.10), (.20, -.10), (.24, -.06), (.24, .06), (.20, .10), (0, .10)], 12), (x, yy, z), (pi/2, 0, 0)), "kov", "#4d4a78", "#9a9ad0", u=u, sh=0); m.p(ball((.09, .05, .09), (x, yy+s*.10, z), 1), "kov", ZL, ZL2, u=u, sh=0)
    for i in range(n): a = TAU*i/n; m.p(move(fn(lat((.09, w+.10, R*.34), (0, 0, 0), .025), lambda v: v), (x+R*.92*math.sin(a), y, z+R*.92*math.cos(a)), (0, a+.35, 0)), "hladka", "#a5632f", "#dc9850", u=u, sh=0, var=.10)
def mlyn():
    m = Model(); q = rnd(7); KC = (1.45, -2.05, 1.45); m.uzel("kolo", KC)
    # kamenné přízemí
    m.p(polstar((4.2, 3.0, 2.2), (0, 0, 1.05), .14, 4, .02), "kamen", "#b0a8c0", "#e8e2ec", sh=.3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for i in range(5): m.p(natoc(polstar((.52+.10*(i % 2), .52+.10*((i+1) % 2), .42), (sx*1.98, sy*1.38, .22+i*.43), .07, 3, .02), (sx*1.98, sy*1.38, 0), (0, 0, q.uniform(-.08, .08))), "hladka", KM1, KM2, var=.1, sh=.15)
    # hrázděné patro s přesahem
    m.p(polstar((4.6, 3.4, 1.55), (0, 0, 2.95), .10, 4, .03), "hladka", "#e8d4b4", "#fff6e0", sh=.2); X, Y = 2.30, 2.75
    for y in (-1.73, 1.73): hrazdeni(m, [((-2.35, y, 2.22), (2.35, y, 2.22)), ((-2.35, y, 3.68), (2.35, y, 3.68))]+[((x, y, 2.2), (x, y, 3.7)) for x in (-2.3, -.80, .80, 2.3)]+[((-2.2, y, 2.3), (-.9, y, 3.6)), ((2.2, y, 2.3), (.9, y, 3.6))], .085)
    for x in (-2.33, 2.33): hrazdeni(m, [((x, -1.7, 2.22), (x, 1.7, 2.22)), ((x, -1.7, 3.68), (x, 1.7, 3.68)), ((x, -.55, 2.2), (x, -.55, 3.7)), ((x, .55, 2.2), (x, .55, 3.7)), ((x, -1.6, 2.3), (x, -.6, 3.6)), ((x, 1.6, 2.3), (x, .6, 3.6))], .085)
    for x in np.linspace(-2.0, 2.0, 6): m.p(lat((.16, .42, .16), (x, -1.62, 2.10), .03), "hladka", DR1, DR2)
    SF = sedlo(X, Y, 3.45, 5.55, 1.15, .22, sw=True); strecha(m, SF, 11, 6, RED, ("#5a3028", "#8a4a38"), .14, th=.055, hreben=(9, .13, ("#8a2f28", "#c85840"))); stit(m, 1.85, 2.30, 3.6, 5.3, "hladka", ("#e8d4b4", "#fff6e0"), 1.08, sw=True)
    for s in (-1, 1): hrazdeni(m, [((s*2.33, 0, 3.7), (s*2.33, 0, 5.0)), ((s*2.33, -.9, 3.7), (s*2.33, -.15, 4.7)), ((s*2.33, .9, 3.7), (s*2.33, .15, 4.7))], .08)
    # vikýř
    m.p(polstar((.85, 1.0, .75), (-.95, -1.45, 4.25), .08, 3), "hladka", "#e8d4b4", "#fff6e0"); okno(m, (-.95, -1.97, 4.25), .42, .36, 0); VS = sedlo(.62, .70, 4.50, 5.05, 1.1, .05, cx=-.95, cy=-1.55); strecha(m, VS, 4, 3, RED, ("#5a3028", "#8a4a38"), .08, r_okraj=.05, seed=5)
    dvere(m, (-1.05, -1.56, .05), .95, 1.62, c=("#8a4a28", "#cc8444")); okno(m, (0, -1.73, 3.0), .60, .55, 0, truhlik=(DR1, DR2), seed=3); okno(m, (-1.55, -1.74, 2.98), .5, .5, 0, okenice=("#3a7a4a", "#6ab86a")); okno(m, (1.55, -1.74, 2.98), .5, .5, 0, okenice=("#3a7a4a", "#6ab86a"))
    for s in (-1, 1): okno(m, (s*2.36, 0, 2.95), .55, .5, s*pi/2); okno(m, (s*2.14, 0, 1.15), .5, .5, s*pi/2, ram=(KM1, KM2))
    komin(m, 1.25, .55, 4.4, 5.95, .27, seed=4)
    # vodní kolo, hřídel, žlab, voda
    mlynske_kolo(m, "kolo", KC); m.p(move(lathe([(.12, -.55), (.12, .75)], 10), KC, (-pi/2, 0, 0)), "hladka", DR1, DR2)
    for s in (-1, 1): m.p(polstar((.40, .30, 1.42), (KC[0]+s*0, KC[1]-.62 if s < 0 else -1.62, .70), .08, 3, .02), "hladka", KM1, KM2, sh=.2) if s > 0 else m.p(tube([(KC[0]-.45, KC[1]-.55, 0), (KC[0], KC[1]-.52, 1.40), (KC[0]+.45, KC[1]-.55, 0)], .075, 6), "hladka", DR1, DR2)
    Z = 3.02; hrazdeni(m, [((2.75, -1.62, 0), (2.75, -1.80, Z-.1)), ((2.75, -2.48, 0), (2.75, -2.30, Z-.1)), ((2.75, -1.55, Z-.55), (2.75, -2.5, Z-.55))], .07)
    m.p(lat((2.5, .62, .07), (2.35, -2.05, Z), .02), "hladka", DR1, DR2); [m.p(lat((2.5, .07, .26), (2.35, -2.05+s*.30, Z+.10), .02), "hladka", "#a5632f", "#dc9850") for s in (-1, 1)]; m.p(lat((2.4, .52, .06), (2.35, -2.05, Z+.13), .02), "hladka", "#4ab0dc", "#a8ecff", sh=0)
    m.p(fn(polstar((.12, .50, 1.4), (0, 0, 0), .05, (3, 4, 5)), lambda c: Vector((1.12-.42*(1-((c.z+.7)/1.4)**2)*0-.55*((.7-c.z)/1.4)**.6, -2.05+c.y, Z+.12-(.7-c.z)*.95))), "hladka", "#d8f6ff", "#6acaf0", sh=0)
    m.p(fn(lathe([(1.7, -.02), (1.65, .05), (0, .06)], 22), lambda c: Vector((1.75+c.x*1.0, -2.3+c.y*.62, c.z))), "hladka", "#3a9ac8", "#7ad4f0", sh=0); m.p(merge(*[ball((r, r*.8, r*.45), (x, y, .07), 1) for x, y, r in ((.35, -2.15, .22), (.55, -2.4, .17), (.40, -1.85, .15), (.75, -2.6, .13))]), "hladka", "#d8f4ff", "#ffffff", sh=0)
    for i in range(11): a = pi+pi*i/10; m.p(kamen((.24, .20, .17), (1.75+1.72*math.cos(a), -2.3+1.12*math.sin(a), .04), i+3, 2, 6), "hladka", KM1, KM2, var=.1)
    # pytle mouky
    for x, y, r in ((-2.25, -1.95, .28), (-1.85, -2.10, .24), (-2.15, -2.35, .22)): m.p(lathe([(r*.8, 0), (r*1.05, r*.35), (r, r*1.0), (r*.6, r*1.5), (r*.30, r*1.68), (r*.45, r*1.95), (0, r*1.85)], 12, (x, y, 0)), "latka", "#d8bc8c", "#fff0cc", sh=.2); m.p(lathe([(r*.36, r*1.62), (r*.40, r*1.70), (r*.34, r*1.76)], 8, (x, y, 0)), "latka", "#b0483a")
    mech(m, [(-2.3, -1.6, .05), (2.4, 1.4, .05), (-1.2, -.2, 5.35) if 0 else (-2.2, 1.6, .06), (.2, -1.6, .05)], .28); m.p(merge(*[ball((.30, .24, .13), SF(-1)(u, v)+Vector((0, -.02, .03)), 2) for u, v in ((.2, .15), (.75, .1), (.12, .5))]), "listi", "#4f9a3a", "#a4d850", sh=.1)
    m.deform(lambda c: Vector((c.x+.06*math.sin(c.z*.9)*min(1, c.z), c.y, c.z)), u=[""]); m.hotovo(ao=.6, dosah=.7)
def vetrnik():
    m = Model(); H = 4.3; m.uzel("vrtule", (0, -1.55, 4.45))
    b = lathe([(1.45, -.05), (1.42, .3), (1.25, 1.2), (1.08, 2.3), (.96, 3.4), (.92, H)], 26); m.p(b, "hladka", "#d8c4a4", "#fff8e8", sh=.3)
    for i, k in enumerate(kamenny_kruh(1.42, .42, 14, .30, 0, 3, .06)+kamenny_kruh(1.36, .38, 13, .26, .41, 4, .06, faze=.2)): m.p(k, "hladka", KM1, KM2, var=.1, sh=.15)
    for z, r in ((1.9, 1.17), (3.35, .99)): m.p(lathe([(r-.05, z-.09), (r+.05, z-.07), (r+.05, z+.07), (r-.05, z+.09)], 26, cap=False), "hladka", DR1, DR2)
    # ochoz
    m.p(kolem(lambda i: lat((.62, .44, .07), (1.42, 0, 1.92), .02), 22), "hladka", "#a5632f", "#dc9850"); m.p(kolem(lambda i: tube([(1.66, 0, 1.9), (1.68, 0, 2.38)], .035, 5), 16), "hladka", DR1, DR2); m.p(tube([P(1.68, a, 2.38+.02*math.sin(a*8)) for a in np.linspace(0, TAU, 33)], .042, 5, False), "hladka", DR1, DR2); m.p(kolem(lambda i: tube([(1.15, 0, 1.35), (1.55, 0, 1.88)], .05, 5), 8), "hladka", DR1, DR2)
    # otočná čepice: tašková kopule
    S = lambda u, v: Vector(((1.18*(1-v)**.62+.02)*math.cos(TAU*u), (1.18*(1-v)**.62+.02)*math.sin(TAU*u)*1.08, H-.05+1.45*v**.92)); m.p(lathe([(1.05, H-.12), (1.16, H-.05), (1.05, H+.35), (.80, H+.80), (.4, H+1.2), (0, H+1.36)], 22), "hladka", "#5a3028", "#8a4a38"); pokryj(m, S, lambda j: [20, 18, 15, 12, 8, 5][j], 6, RED, th=.055, uzav=True); m.p(ball(.13, (0, 0, H+1.42), 2), "kov", ZL, ZL2); m.p(polstar((.7, .8, .6), (0, -1.0, 4.45), .10, 3, .02), "hladka", DR1, DR2)
    m.p(move(lathe([(.13, 0), (.13, .75), (.16, .80), (.16, .98), (.08, 1.05), (0, 1.07)], 10), (0, -.75, 4.45), (pi/2, 0, 0)), "kov", "#4d4a78", "#9a9ad0", u="vrtule")
    for i in range(4):
        a = i*pi/2+.35; A = lambda b, a=a: move(b, (0, -1.58, 4.45), (0, a, 0)); m.p(A(lat((.11, .10, 2.6), (0, 0, 1.3), .025)), "hladka", DR1, DR2, u="vrtule", sh=0)
        for j in range(6): m.p(A(lat((.66, .05, .06), (.30, 0, .62+j*.37), .015)), "hladka", "#a5632f", "#dc9850", u="vrtule", sh=0)
        m.p(A(lat((.06, .06, 1.95), (.62, 0, 1.53), .015)), "hladka", DR1, DR2, u="vrtule", sh=0); b = flat_shape([(.04, .60), (.58, .60), (.58, 2.46), (.04, 2.46)], .03, 0); m.p(A(fn(b, lambda c: Vector((c.x, c.y+.06, c.z)))), "latka", *(("#d84a3c", "#ff8a6a") if i % 2 else ("#e8d8b8", "#fffaf0")), u="vrtule", sh=0)
    dvere(m, (0, -1.46, .05), .80, 1.35, c=("#2a6ab0", "#5aa8e8")); okno(m, (0, -1.06, 2.95), .42, .42, 0); okno(m, (1.10, -.40, 2.75), .38, .38, 1.22); okno(m, (-1.10, -.40, 2.75), .38, .38, -1.22); okno(m, (-1.28, -.42, 1.1), .38, .38, -1.25); okno(m, (1.28, -.42, 1.1), .38, .38, 1.25)
    kytice(m, (-1.2, -1.45, 0), 5, .3, 4); kytice(m, (1.25, -1.4, 0), 5, .3, 6); mech(m, [P(1.6, a, .04) for a in (-2.8, -.5, 1.0, 2.5)], .25); m.hotovo(ao=.6, dosah=.6)
def mostek_kamenny():
    m = Model(); L = 2.3; top = lambda x: .92*math.cos(x/L*pi/2*.98)**.9 if abs(x) < L else 0; W = 1.05; q = rnd(5)
    pts = [(x, top(x)) for x in np.linspace(-L, L, 17)]; arc = [(.98*math.cos(a), -.05+.66*math.sin(a)) for a in np.linspace(0, pi, 11)]; m.p(flat_shape(pts[::-1]+[(-L, -.1), (-.98, -.1)]+arc[::-1][1:-1]+[(.98, -.1), (L, -.1)], 2*W, 0), "kamen", "#a49cb6", "#d8d0de", sh=.3)
    for s in (-1, 1):
        for i in range(11): a = pi*(i+.5)/11; m.p(move(polstar((.30, .20, .25), (0, 0, 0), .05, 3, .01), (1.11*math.cos(a), s*(W+.02), -.05+.79*math.sin(a)), (0, -a, 0)), "hladka", "#a49cb6", "#e2dbe6", var=.08, sh=.1)
        for i in range(11): x = -L+.2+i*(2*L-.4)/10; m.p(move(polstar((.45, .28, .34+.04*(i % 2)), (0, 0, 0), .07, 3, .015), (x, s*(W-.02), top(x)+.14), (0, (top(x+.05)-top(x-.05))/.1*-.8, 0)), "hladka", KM1, KM2, var=.1, sh=.15)
        for x in (-L, L): m.p(polstar((.42, .42, .85), (x, s*(W-.02), .38), .08, 3, .02), "hladka", KM1, KM2, sh=.2); m.p(polstar((.52, .52, .12), (x, s*(W-.02), .84), .04, 3), "hladka", "#b9b2c4", "#ece6ec"); m.p(ball(.15, (x, s*(W-.02), 1.02), 2), "hladka", KM1, KM2)
    for i in range(13): x = -L+.15+i*(2*L-.3)/12; [m.p(move(lat((.36, .54, .10), (0, 0, 0), .035), (x, y+q.uniform(-.02, .02), top(x)+.0), (0, (top(x+.05)-top(x-.05))/.1*-.8, 0)), "hladka", "#a89a90", "#dccfc0", var=.09, sh=0) for y in (-.56, 0, .56)]
    brectan_(m, [(-1.6, -1.22, .1), (-1.45, -1.24, .4), (-1.7, -1.2, .7), (-1.3, -1.2, .95)]); brectan_(m, [(1.5, -1.22, .0), (1.7, -1.24, .35), (1.4, -1.24, .65)], 3); mech(m, [(-.5, -1.1, 1.2), (.9, 1.0, 1.0), (1.3, -1.02, .95), (-2.3, -1.3, .04), (2.35, 1.2, .04)], .2); m.hotovo(ao=.6, dosah=.5)
def brectan_(m, body, seed=0, s=.2):
    q = rnd(seed); m.p(tube(curve(body, 3), .018, 4), "hladka", "#5b7f35")
    for i, p in enumerate(curve(body, 4)): m.p(move(list_tvar(s*q.uniform(.8, 1.2), s*.9, .015, 3, ohyb=.2), p, (q.uniform(-.4, .4), q.uniform(-.2, .8), q.uniform(-2.8, -.3))), "listi", "#4f8f3a", "#9ccf52", var=.15, sh=.1)
def studna():
    m = Model(); m.uzel("vedro", (0, 0, 1.12))
    for z, n, f in ((0, 10, 0), (.26, 10, .3), (.50, 10, .1)): [m.p(k, "hladka", KM1, KM2, var=.1, sh=.15) for k in kamenny_kruh(.72, .27, n, .24, z, int(z*9), .06, faze=f)]
    [m.p(k, "hladka", "#b9b2c4", "#ece6ec", var=.05, sh=.1) for k in kamenny_kruh(.73, .11, 9, .32, .76, 4, .04)]; m.p(lathe([(.62, .55), (0, .56)], 18), "hladka", "#2a6aa0", "#4a9acc", sh=0)
    for s in (-1, 1): m.p(tube([(s*.80, 0, 0), (s*.78, 0, 1.0), (s*.74, 0, 2.05)], [.095, .08, .08], 8), "kura", "#8a5a3c", "#c48c58")
    m.p(move(lathe([(.10, -.72), (.10, .72)], 10), (0, 0, 1.62), (0, pi/2, 0)), "hladka", DR1, DR2); m.p(merge(*[move(lathe([(.12, -.03), (.135, 0), (.12, .03)], 9, cap=False), (x, 0, 1.62), (0, pi/2, 0)) for x in np.linspace(-.24, .24, 8)]), "latka", "#c79a5c", "#edcc92"); m.p(tube([(.80, 0, 1.62), (.98, 0, 1.62), (.99, 0, 1.38), (1.14, 0, 1.38)], .03, 6), "kov", "#4d4a78", "#9a9ad0")
    m.p(tube([(0, -.12, 1.62), (0, -.12, 1.42)], .022, 4), "latka", "#edcc92", u="vedro"); m.p(lathe([(.13, 1.05), (.17, 1.30), (.15, 1.30), (.12, 1.10)], 12, (0, -.12, 0)), "drevo", DR1, DR2, u="vedro"); m.p(lathe([(.16, 1.19), (.172, 1.21), (.165, 1.24)], 12, (0, -.12, 0), False), "kov", "#4d4a78", "#9a9ad0", u="vedro"); m.p(tube([(.16*math.cos(a), -.12, 1.29+.15*math.sin(a)) for a in np.linspace(0, pi, 7)], .014, 4), "kov", "#4d4a78", "#9a9ad0", u="vedro")
    strecha(m, sedlo(.88, 1.12, 1.92, 2.72, 1.12, .08, sw=True), 7, 4, RED, ("#5a3028", "#8a4a38"), .08, r_okraj=.05, hreben=(6, .08, ("#8a2f28", "#c85840"))); mech(m, [P(.86, a, .05) for a in (-2.3, -.8, 1.4, 3)], .16); kytice(m, (.95, -.55, 0), 4, .2, 3); m.hotovo(ao=.6, dosah=.5)
def studanka():
    """Studánka s vysokým kamenem vzadu. Uzel voda je hladina, ve hře se zvedá, jak děti nalévají kapky; kvitky vyrostou, až je plná."""
    m = Model(); [m.p(k, "hladka", KM1, KM2, var=.12, sh=.15) for k in kamenny_kruh(.74, .27, 11, .26, 0, 5, .06)]; [m.p(k, "hladka", "#b9b2c4", "#ece6ec", var=.06, sh=.1) for k in kamenny_kruh(.75, .13, 10, .32, .25, 7, .04, faze=.3)]
    m.p(lathe([(.64, .03), (0, .03)], 18), "hladka", "#8d8296", "#a89cae", sh=0)
    m.p(kamen((.62, .30, .92), (0, .74, .52), 11, 2, 9), "hladka", KM1, KM2, sh=.2); m.p(kamen((.34, .28, .55), (-.58, .62, .30), 4, 2, 8), "hladka", KM1, KM2, sh=.2); m.p(kamen((.30, .26, .42), (.58, .64, .24), 8, 2, 8), "hladka", KM1, KM2, sh=.2)
    m.p(move(lathe([(.075, 0), (.085, .16), (.060, .20)], 10), (0, .60, .62), (pi/2, 0, 0)), "hladka", "#b9b2c4", "#ece6ec")
    m.uzel("voda", (0, 0, .08)); m.p(lathe([(.63, .30), (.40, .325), (0, .33)], 22), "lesk", "#2f8fd0", "#7fd4f6", u="voda", sh=0, cn=0)
    mech(m, [P(.92, a, .04) for a in (-2.4, -.6, .5, 2.6)]+[(-.2, .62, .95), (.22, .66, .80)], .13); m.hotovo(ao=.6, dosah=.5)
def plot():
    m = Model(); q = rnd(3)
    for x in (-.92, .92) if 0 else (-1.0, 0): m.p(tube([(x, 0, -.05), (x+.02, 0, .5), (x, 0, .98)], [.085, .075, .08], 7), "kura", "#8a5a3c", "#c48c58"); m.p(ball((.09, .09, .05), (x, 0, .98), 1), "hladka", "#e8c48a", sh=0)
    for z in (.30, .68): m.p(prkno((2.0, .06, .11), (0, -.07, z), .025, int(z*9), amp=.012), "hladka", DR1, DR2, sh=.1)
    for i in range(7):
        x = -.86+i*.29; 
        if abs(x) < .10 or i == 3 and 0: continue
        h = .82+q.uniform(-.06, .08); m.p(natoc(flat_shape([(x-.085, .06), (x+.085, .06), (x+.09, h-.10), (x+.05, h-.02), (x, h+.03), (x-.05, h-.02), (x-.09, h-.10)], .055, .015), (x, 0, 0), (0, q.uniform(-.05, .05), 0)) if 0 else move(natoc(flat_shape([(x-.085, .06), (x+.085, .06), (x+.09, h-.10), (x+.05, h-.02), (x, h+.03), (x-.05, h-.02), (x-.09, h-.10)], .055, .015), (x, 0, 0), (0, q.uniform(-.05, .05), 0)), (0, -.125, 0)), "hladka", "#c89a68", "#f2d2a0", var=.09, sh=.2)
    m.hotovo(ao=.5, dosah=.3)
def lampa():
    m = Model(); m.uzel("svetlo", (.52, 0, 1.75)); [m.p(k, "hladka", KM1, KM2, var=.1) for k in kamenny_kruh(.17, .16, 6, .18, 0, 2, .05)]
    m.p(tube(curve([(0, 0, 0), (-.06, 0, .8), (.03, 0, 1.6), (-.02, 0, 2.2), (.20, 0, 2.55), (.45, 0, 2.52), (.52, 0, 2.38)], 4), [.085, .08]+[.065]*17+[.05]*5+[.04], 7), "kura", "#7a4a34", "#b87e50"); m.p(tube([(-.0, 0, 1.75), (.16, 0, 2.05), (.32, 0, 2.48)], .03, 5), "hladka", DR1, DR2); m.p(tube([(.52, 0, 2.40), (.52, 0, 2.18)], .018, 4), "kov", "#8a5a20", ZL)
    lucerna_tvar(m, (.52, 0, 1.58), 1.08, "svetlo", ("#a8701c", "#ffd050")); mech(m, [P(.24, a, .02) for a in (-2, .3, 2)], .12); trava(m, 5, .2, .3, .055, 2); m.hotovo(ao=.5, dosah=.4)
def lavicka():
    m = Model()
    for x in (-.62, .62): m.p(kamen((.20, .26, .24), (x, 0, .16), int(x*9)+8, 2, 8), "hladka", KM1, KM2); m.p(tube([(x*.92, .20, .3), (x*.96, .30, .9)], .05, 6), "kura", "#7a4a34", "#b87e50")
    for y in (-.17, .03, .22): m.p(prkno((1.65, .18, .08), (0, y, .43), .03, int(y*20)+7, amp=.008), "hladka", "#a5632f", "#e0a058", var=.08)
    for z in (.64, .84): m.p(prkno((1.6, .06, .16), (0, .25+.04*(z > .7), z), .025, int(z*20), amp=.010), "hladka", "#a5632f", "#e0a058", var=.08)
    m.p(move(flat_shape(srdce(.07, 8), .03, 0), (0, .20, .84)), "hladka", "#d8402c", sh=0); m.hotovo(ao=.55, dosah=.4)
def stan_trh():
    m = Model(); q = rnd(4); c = [("#c42a3c", "#ff6a5c"), ("#e8d8c0", "#fffaf0")]
    for x in (-1.2, 1.2): m.p(tube([(x, .62, 0), (x, .62, 2.25)], .06, 7), "hladka", DR1, DR2); m.p(tube([(x, -.62, 0), (x, -.66, 1.98)], .06, 7), "hladka", DR1, DR2)
    n = 9; W = 2.9
    for i in range(n):   # pruhovaná plachta s laločky
        x0 = -W/2+i*W/n; x1 = x0+W/n; bm = bmesh.new(); pr_ = [(.85, 2.12), (.60, 2.42), (.1, 2.38), (-.45, 2.16), (-.92, 1.90), (-.96, 1.72)]; T = [[bm.verts.new((x, y, z+.05*math.sin((x/W+.5)*pi)*0-.03*math.sin(math.pi*(t)))) for x, t in ((x0, 0), ((x0+x1)/2, 1), (x1, 0))] for y, z in pr_]; T.append([bm.verts.new((x0+.02, -.96, 1.66)), bm.verts.new(((x0+x1)/2, -.97, 1.54)), bm.verts.new((x1-.02, -.96, 1.66))]); B = [[bm.verts.new(v.co+Vector((0, .03, -.04))) for v in r] for r in T]
        for A, D, E, F in zip(T, T[1:], B, B[1:]):
            for j in range(2): bm.faces.new([A[j], D[j], D[j+1], A[j+1]]); bm.faces.new([E[j], E[j+1], F[j+1], F[j]])
        for j in range(2): bm.faces.new([T[-1][j], B[-1][j], B[-1][j+1], T[-1][j+1]])
        m.p(bm, "latka", *c[i % 2], sh=.08)
    for y, z in ((-.93, 1.86), (.60, 2.36)): m.p(tube([(-1.5, y, z), (1.5, y, z)], .05, 6), "hladka", DR1, DR2); [m.p(ball(.07, (s*1.5, y, z), 1), "kov", ZL, ZL2) for s in (-1, 1)]
    for i in range(7): m.p(lat((.33, .07, .78), (-1.02+i*.34, -.60, .42), .02), "hladka", "#a5632f", "#dc9850", var=.1)
    m.p(prkno((2.6, .85, .09), (0, -.42, .86), .03, 3, amp=.004), "hladka", "#b8733a", "#ecb870"); m.p(box((2.3, .06, 1.7), (0, .60, .95), .01), "hladka", "#7a4628", "#a5632f")
    def bednicka(x, cc, r, n=8):
        for s in (-1, 1): m.p(lat((.62, .04, .14), (x, -.42+s*.24, .99), .012), "hladka", DR1, DR2); m.p(lat((.04, .50, .14), (x+s*.30, -.42, .99), .012), "hladka", DR1, DR2)
        m.p(merge(*[ball(r, (x-.2+(i % 4)*.135, -.55+(i//4)*.17+q.uniform(-.02, .02), 1.03+q.uniform(0, .05)+.06*(i in (5, 6))), 1) for i in range(12)]), "hladka", *cc, sh=.1)
    bednicka(-.85, ("#c4182c", "#ff6a50"), .09); bednicka(-.12, ("#e88a14", "#ffc04a"), .09); bednicka(.6, ("#3f8a34", "#a8dc58"), .085)
    for i in range(3): m.p(ball((.16, .10, .08), (1.12, -.62+i*.19, .97+.03*(i == 1)), 1), "hladka", "#c07a30", "#f0bc70", sh=.1)
    for i, x in enumerate((-.9, -.45, 0, .45, .9)): m.p(tube([(x, -.80, 1.90), (x, -.80, 1.72)], .012, 3), "hladka", "#8a5a28"); m.p(ball((.075, .075, .11), (x, -.80, 1.63), 1), "hladka", *(("#e02a3e", "#ff7a65"), ("#f0a820", "#ffe06a"), ("#8a3ad0", "#c890ff"))[i % 3])
    m.p(lathe([(.30, 0), (.34, .18), (.35, .40), (.31, .58), (.28, .55), (0, .52)], 14, (1.65, -.55, 0)), "drevo", DR1, DR2); m.p(merge(*[ball(.10, (1.65+.15*math.cos(a), -.55+.15*math.sin(a), .58), 1) for a in (0, 1.3, 2.6, 3.9, 5.1)]), "hladka", "#e88a14", "#ffc04a"); m.hotovo(ao=.6, dosah=.5)
# ---------- DRAČÍ JESKYNĚ ----------
def draci_brana():
    m = Model(); C1, C2 = "#2f7a72", "#b4ecc0"; q = rnd(6)
    # hlava s otevřenou tlamou: průchod 2,4 m široký, 2,5 m vysoký
    b = blend([ball((1.55, 1.25, .95), (0, .35, 3.35), 3), ball((1.05, 1.15, .55), (0, -.95, 3.05), 3), ball((.55, .45, .42), (-.55, -1.75, 3.10), 2), ball((.55, .45, .42), (.55, -1.75, 3.10), 2), ball((.62, 1.0, 1.15), (-1.75, .25, 2.4), 3), ball((.62, 1.0, 1.15), (1.75, .25, 2.4), 3), ball((.75, 1.1, 1.25), (-2.05, .30, .95), 3), ball((.75, 1.1, 1.25), (2.05, .30, .95), 3), ball((.70, .55, .40), (-.80, -.35, 4.05), 2), ball((.70, .55, .40), (.80, -.35, 4.05), 2), ball((1.0, .7, .7), (0, 1.0, 3.5), 2), ball((.95, .8, .7), (-2.5, .7, .4), 2), ball((.95, .8, .7), (2.5, .7, .4), 2)], .13, 3, .55)
    m.p(wobble(b, .05, 2.2, 4), "hladka", C1, C2, sh=.25, ang=70); m.p(fn(ball((1.55, .55, 2.75), (0, .75, .0), 3), lambda c: Vector((c.x, c.y, max(c.z, 0)))), "hladka", "#1e1434", "#33235a", sh=0)
    # čelist a jazyk jako rampa
    m.p(fn(ball((1.75, 1.55, .26), (0, -.75, .0), 3), lambda c: Vector((c.x, c.y, min(c.z, .20)+.10*max(0, (c.x/1.75)**2+((c.y+.75)/1.55)**2-.62)))), "hladka", C1, C2); m.p(fn(polstar((1.25, 2.1, .16), (0, -.85, .20), .08, 5, (.0, .0, .03)), lambda c: Vector((c.x*(1-.25*max(0, -c.y-1.2)), c.y, c.z-.05*max(0, -c.y-1.2)-.03*(abs(c.x) < .1)))), "hladka", "#b8385c", "#ff8a9a", sh=.1)
    zub = lambda h, r_: fn(lathe([(r_, 0), (r_*.92, h*.35), (r_*.5, h*.75), (0, h)], 8), lambda c: Vector((c.x, c.y-.12*h*(c.z/h)**2, c.z)))
    for i, x in enumerate(np.linspace(-1.02, 1.02, 7)): h = (.62, .42, .32, .26, .32, .42, .62)[i]; y = -2.22+abs(x)*.80; m.p(move(zub(h, .15 if h > .4 else .11), (x, y+.10, 2.80+.10*abs(x)), (pi, 0, 0)), "hladka", "#f4e8cc", "#fffdf2", sh=.05)
    for i, x in enumerate((-1.12, -.80, .80, 1.12)): h = (.62, .40, .40, .62)[i]; m.p(move(zub(h, .14), (x*1.05, -1.85+.35*(i in (0, 3)), .16)), "hladka", "#f4e8cc", "#fffdf2", sh=.05)
    for s in (-1, 1):
        m.p(ball((.36, .18, .30), (s*.80, -.78, 3.88), 3), "hladka.svit", "#f0701c", "#ffd23c", sh=0, ao=.3); m.p(ball((.075, .06, .22), (s*.76, -.94, 3.88), 2), "hladka", "#2a1430", sh=0); m.p(ball((.06, .04, .07), (s*.88, -.945, 3.99), 1), "hladka.svit", "#fff6d0", sh=0, ao=0)
        m.p(tube(curve([(s*.35, -.92, 3.98), (s*.75, -1.00, 4.20), (s*1.25, -.72, 4.22)], 4), [.05, .10, .14, .16, .16, .15, .13, .10, .06], 7), "hladka", C1, "#c8f4c8", sh=.1)
        m.p(ball((.15, .08, .11), (s*.40, -2.17, 3.22), 2), "hladka", "#2a1a44", sh=0)
        K = curve([(s*.95, .45, 4.0), (s*1.45, .75, 4.55), (s*1.75, 1.0, 5.1), (s*1.62, .85, 5.65)], 4); m.p(tube(K, [.34*(1-.93*t)+.015 for t in np.linspace(0, 1, len(K))], 10), "hladka", "#d8b070", "#fff0cc", sh=.15); [m.p(tube([K[j]-(K[j+1]-K[j])*.18, K[j]+(K[j+1]-K[j])*.18], .34*(1-.93*j/(len(K)-1))+.045, 10, False), "hladka", "#a87a44", "#d8b070", sh=0) for j in (1, 3, 5, 7)]
        for z, L in ((3.0, .75), (2.35, .62), (1.7, .5)): m.p(move(fn(polstar((L, .10, .42), (L/2, 0, 0), .05, (4, 3, 3)), lambda c, L=L: Vector((c.x, c.y+.25*(c.x/L)**2, c.z*(1-.75*c.x/L)+.25*(c.x/L)**2))), (s*2.05, .45, z), (0, 0, 0), (s, 1, 1)) if s > 0 else bmesh_zrcadli(move(fn(polstar((L, .10, .42), (L/2, 0, 0), .05, (4, 3, 3)), lambda c, L=L: Vector((c.x, c.y+.25*(c.x/L)**2, c.z*(1-.75*c.x/L)+.25*(c.x/L)**2))), (2.05, .45, z))), "hladka", "#c8486a", "#ffa06a", sh=.1)
    for i in range(6): y = -1.3+i*.42; z = float(np.interp(y, (-1.6, -.9, -.3, .4, 1.2), (3.50, 3.60, 4.05, 4.32, 4.1))); h = .26+.09*i; m.p(fn(lathe([(.17, -.1), (.15, h*.4), (0, h)], 6), lambda c, y=y, z=z: Vector((c.x*.45, y+c.y*1.4+.5*max(0, c.z)**1.2, z+c.z))), "hladka", "#c8486a", "#ffb06a", sh=.1)
    # šupiny na čele a lících
    for i in range(26): a = q.uniform(-1, 1); y = q.uniform(-1.2, -.2); m.p(ball((.10, .09, .035), (a*.38, y, float(np.interp(y, (-1.5, -.9, -.3, .4), (3.50, 3.60, 4.02, 4.3)))-.10*a*a), 1), "hladka", "#4aa890", "#d8ffd0", sh=0)
    for i, (x, y, r_) in enumerate(((-2.7, -.6, .5), (2.75, -.5, .55), (-2.2, -1.25, .34), (2.25, -1.2, .30), (-3.1, .3, .45), (3.1, .4, .42))): balvan(m, (r_, r_*.85, r_*.8), (x, y, r_*.35), i+2, ("#6a5c98", "#b8a6da"))
    pr.krystaly(m, [(-2.45, -1.0, .8, .13, -.3, -.3, "m"), (-2.65, -.95, .55, .10, -.6, -.2, "r"), (2.5, -.95, .7, .12, .4, -.3, "r"), (2.3, -.9, .5, .09, -.1, -.5, "m")]); m.hotovo(ao=.6, dosah=.7)
def bmesh_zrcadli(bm):
    for v in bm.verts: v.co.x = -v.co.x
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:]); return bm
def mince(q, p, r=.10): return move(lathe([(r*.9, -.014), (r, 0), (r*.9, .014)], 9), p, (q.uniform(-.7, .7), q.uniform(-.7, .7), 0))
def draci_hnizdo():
    m = Model(); q = rnd(8)
    for i in range(34): a = i*2.4; r_ = q.uniform(1.45, 1.75); z = .12+.62*(i/34); L = q.uniform(.55, .85); c = P(r_, a, z); d = P(1, a+pi/2+q.uniform(-.35, .35), q.uniform(-.15, .25)); m.p(tube([c-d*L, c+P(.08, a, .05), c+d*L], [.05, .085, .045], 5), "kura", "#6a4438", "#b8845c", var=.15, sh=.1)
    m.p(lathe([(1.7, 0), (1.6, .35), (1.3, .5), (0, .35)], 18), "hladka", "#4a3038", "#7a5448"); h = lambda x, y: .38+.62*max(0, 1-(x*x+y*y)/1.55)**.8
    m.p(fn(ball((1.28, 1.28, .3), (0, 0, .3), 3), lambda c: Vector((c.x, c.y, h(c.x, c.y)+.05*noise.noise(c*4) if c.z > .3 else c.z))), "kov", "#c07a1c", ZL2, sh=.25)
    C = []
    for i in range(120): r_ = 1.22*math.sqrt(q.random()); a = q.uniform(0, TAU); x, y = r_*math.cos(a), r_*math.sin(a); C.append(mince(q, (x, y, h(x, y)+.045), q.uniform(.075, .11)))
    m.p(merge(*C[:60]), "kov", "#e0a024", "#ffe88a", sh=0); m.p(merge(*C[60:]), "kov", "#d08a1c", "#ffd04a", sh=0); m.p(merge(*[mince(q, P(q.uniform(1.8, 2.15), a, .03), .10) for a in (-2.2, -1.4, -.8, .5, 2.4)]), "kov", ZL, ZL2, sh=0)
    for i, (x, y, k) in enumerate(((-.5, -.55, "#e23a4e"), (.45, -.7, "#3a9ae8"), (.7, .1, "#58c85a"), (-.75, .2, "#b06af0"), (.1, -.95, "#ff9a3a"))): m.p(kamen((.13, .13, .15), (x, y, h(x, y)+.08), i, 1, 7), "hladka", k, "#ffffff" if 0 else None, sh=.15, ang=20)
    # vejce, pohár, meč
    m.p(lathe([(.0, 0), (.20, .05), (.28, .22), (.25, .42), (.14, .60), (0, .67)], 16, (-.12, .15, .88)), "hladka", "#3a9a8a", "#a8f0d0", sh=.15); m.p(merge(*[ball((.05, .05, .02) if 0 else .045, Vector((-.12, .15, 1.15))+Vector((.255*math.cos(a), .255*math.sin(a), z)), 1) for a, z in ((-2.2, .0), (-1.2, .1), (-.4, -.05), (-1.7, .2), (-2.8, .15))]), "hladka", "#e8fff0", sh=0)
    m.p(move(lathe([(.10, 0), (.12, .02), (.03, .06), (.03, .16), (.12, .22), (.15, .36), (.13, .36), (0, .24)], 12), (.55, -.25, .75), (.3, .25, 0)), "kov", ZL, ZL2); m.p(natoc(merge(lat((.07, .025, .8), (0, 0, .5), .01), lat((.30, .06, .06), (0, 0, .92), .02), lat((.05, .05, .2), (0, 0, 1.03), .015)), (0, 0, 0), (0, 0, 0)) if 0 else move(merge(lat((.08, .03, .7), (0, 0, .4), .01), lat((.32, .07, .06), (0, 0, .78), .02), lat((.05, .05, .2), (0, 0, .90), .015), ball(.05, (0, 0, 1.02), 1)), (-.75, -.15, .55), (.25, -.35, .4)), "kov", "#8a90b8", "#e8f0ff", sh=.1)
    for i in range(7): a = i*.9+.2; m.p(kamen((.28, .24, .2), P(1.95, a, .06), i, 2, 6), "hladka", "#6a5c98", "#b8a6da", var=.1)
    m.hotovo(ao=.6, dosah=.35)
def koleje():
    m = Model(); q = rnd(3)
    for i in range(4): m.p(prkno((.24, 1.35+q.uniform(-.08, .08), .09), (-.75+i*.5, q.uniform(-.03, .03), .0), .03, i, amp=.01), "drevo", "#7a4a34", "#b87e50", var=.12)
    for s in (-1, 1): m.p(lat((2.0, .09, .04), (0, s*.46, .055), .012), "kov", "#4d4a78", "#8c8cc4"); m.p(lat((2.0, .055, .05), (0, s*.46, .085), .015), "kov", "#8a88b8", "#d8d8f4", sh=0); [m.p(ball((.03, .03, .025), (-.75+i*.5, s*.46+t*.07, .055), 1), "kov", ZL, sh=0) for i in range(4) for t in (-1, 1)]
    m.p(merge(*[kamen((.09, .08, .05), (q.uniform(-.95, .95), q.uniform(-.75, .75), -.005), i, 1, 5) for i in range(14)]), "hladka", "#7868a8", "#c8b8e8", sh=.1); m.hotovo(ao=.5, dosah=.2)
# ---------- LEDOVÉ KRÁLOVSTVÍ ----------
L1, L2 = "#5fb0e4", "#effaff"; LC = [("#6ab4e8", "#c8ecff"), ("#5aa0dc", "#b0e0fc")]
def ledvez(m, x, y, R, H, HS, n=14, okna=(-pi/2,), seed=0, k=(8, 7)):
    m.p(lathe([(R*1.18, -.05), (R*1.15, .2), (R, .45), (R*.90, H*.6), (R*.95, H*.9), (R*1.22, H), (R*1.22, H+.16), (R*1.1, H+.2)], n*2, (x, y, 0)), "led", "#a8d4f0", "#ffffff", sh=.22)
    for i in range(8): a = i*TAU/8; m.p(tube([(x+R*1.02*math.cos(a), y+R*1.02*math.sin(a), .3), (x+R*.92*math.cos(a), y+R*.92*math.sin(a), H*.6), (x+R*1.2*math.cos(a), y+R*1.2*math.sin(a), H)], [.09, .06, .10], 5), "hladka", L1, L2, sh=.15)
    m.p(merge(*[move(lathe([(0, -.42-.16*(i % 3)), (.05, -.15), (.085, 0)], 5), (x+R*1.18*math.cos(a), y+R*1.18*math.sin(a), H+.02)) for i, a in enumerate(np.linspace(0, TAU, k[0]*2, False))]), "hladka", L1, L2, sh=0)
    prf = lambda v: R*1.28*(1-v)**1.18+.02; Z0 = H+.15
    m.p(lathe([(prf(v)*.97, Z0+HS*v) for v in np.linspace(0, 1, 7)], n, (x, y, 0)), "hladka", "#3a78c0", "#7ab8ec"); S_ = lambda u, v: Vector((x+prf(v)*math.cos(TAU*u), y+prf(v)*math.sin(TAU*u), Z0+HS*v)); pokryj(m, S_, lambda j: max(5, round(n*1.1*(1-j/k[1]*.80))), k[1], LC, "hladka", .06, uzav=True, seed=seed)
    K = [S_(t*1.8, t*.96)+Vector((math.cos(TAU*t*1.8), math.sin(TAU*t*1.8), .3))*.05 for t in np.linspace(0, 1, 34)]; m.p(tube(K, [.10*(1-.6*t)+.02 for t in np.linspace(0, 1, 34)], 6), "snih", SN1, SN2, sh=0)
    m.p(lathe([(0, -.05), (.10, .08), (.05, .20), (.13, .34), (0, .75)], 6, (x, y, Z0+HS-.05)), "hladka.svit", "#5fc0f0", "#e0faff", sh=0, ang=20, ao=0)
    for a in okna: okno(m, (x+R*.985*math.cos(a), y+R*.985*math.sin(a), H*.66), R*.42, R*.55, a+pi/2, ram=(L1, L2), sklo=("#f0b040", "#ffeaa0"))
def vezicka_led():
    m = Model(); ledvez(m, 0, 0, .95, 3.4, 2.1, 14, (-pi/2-.3, -.35), 2, (8, 7)); ledvez(m, .95, -.25, .42, 2.05, 1.05, 9, (-pi/2,), 3, (5, 5)); dvere(m, (-.22, -1.08, .1), .62, 1.15, -.2, c=("#3a78c0", "#7ab8ec"), ram=(L1, L2))
    snehove(m, [(P(1.15, a, 0), (.50, .42, .22)) for a in (0, .9, 2, 3, 4, 5.4)]); hroty(m, [(-1.15, -.55, .9, .15, -.3, -.1), (-1.3, -.35, .6, .12, -.5, 0), (1.45, .2, .8, .14, .4, 0)], 3); m.hotovo(ao=.55, dosah=.6)
def palac_led():
    m = Model(); ledvez(m, -3.1, .1, .88, 4.0, 2.3, 14, (-pi/2,), 2, (8, 7)); ledvez(m, 3.1, .1, .88, 4.0, 2.3, 14, (-pi/2,), 5, (8, 7)); ledvez(m, 0, .8, 1.15, 5.0, 2.7, 16, (-pi/2-.5, -pi/2+.5), 7, (9, 8))
    m.p(polstar((5.2, 1.6, 3.3), (0, .3, 1.6), .12, 5, (.0, .05, .0)), "led", "#a8d4f0", "#ffffff", sh=.25)
    for i in range(8): m.p(polstar((.42, .5, .42), (-2.15+i*.614, -.38, 3.42), .07, 3, .01), "led", "#c0e4f8", "#ffffff", sh=.1); m.p(ball((.24, .28, .10), (-2.15+i*.614, -.38, 3.64), 1), "snih", SN1, SN2, sh=.1)
    m.p(tube(curve([(-2.6, -.60, 3.2), (0, -.72, 3.15), (2.6, -.60, 3.2)], 4), .13, 7), "hladka", L1, L2); m.p(merge(*[lathe([(0, 3.10-.30-.14*(i*2 % 5)), (.05, 2.98), (.085, 3.12)], 5, (-2.4+i*.32, -.70, 0)) for i in range(16)]), "hladka", L1, L2, sh=0)
    # vstup: vrstvený oblouk
    m.p(flat_shape([(-1.0, 0), (1.0, 0), (1.0, 1.35)]+[(1.0*math.cos(a), 1.35+1.0*math.sin(a)) for a in np.linspace(0, pi, 11)[1:-1]]+[(-1.0, 1.35)], .3, 0), "hladka", "#ffffff") if 0 else m.p(move(flat_shape([(-.95, .1), (.95, .1), (.95, 1.35)]+[(.95*math.cos(a), 1.35+.95*math.sin(a)) for a in np.linspace(0, pi, 11)[1:-1]]+[(-.95, 1.35)], .2, 0), (0, -.60, 0)), "hladka", "#1c4a8a", "#3a86cc", sh=.2)
    for i in range(6): x = -.78+i*.312; h = 1.35+math.sqrt(max(0, .9**2-x*x)); m.p(lat((.28, .10, h-.1), (x, -.72, h/2+.03), .03), "hladka", "#3a78c0", "#8accf4", var=.06, sh=.2)
    for s in (-1, 1): m.p(ball((.07, .05, .07), (s*.14, -.82, 1.05), 1), "kov", ZL, ZL2); m.p(tube([(s*1.12, -.72, 0), (s*1.10, -.74, 1.3)], [.18, .14], 8), "led", "#c0e4f8", "#ffffff"); m.p(lathe([(.17, 1.3), (.24, 1.38), (.17, 1.46)], 9, (s*1.10, -.74, 0)), "hladka", L1, L2)
    for i in range(9): a = pi*(i+.5)/9; m.p(move(polstar((.34, .34, .40), (0, 0, 0), .07, 3, .01), (1.14*math.cos(a), -.72, 1.42+1.14*math.sin(a)), (0, -a, 0)), "led", "#b0dcf6", "#ffffff", sh=.05)
    for i in range(3): m.p(polstar((3.0-i*.35, .42, .14), (0, -1.75+i*.36, .05+i*.12), .05, (5, 3, 3)), "led", "#c0e4f8", "#ffffff", sh=.15)
    # velká vločka nad vchodem
    for k in range(3): m.p(move(lat((1.25, .10, .11), (0, 0, 0), .03), (0, -.80, 3.62), (0, k*pi/3+pi/6, 0)), "hladka.svit", "#6acaf4", "#c8f4ff", sh=0, ao=0)
    for k in range(6): a = k*pi/3+pi/6; [m.p(move(lat((.26, .09, .08), (0, 0, 0), .02), (.40*math.cos(a)+.09*math.cos(a+t), -.80, 3.62+.40*math.sin(a)+.09*math.sin(a+t)), (0, -(a+t), 0)), "hladka.svit", "#6acaf4", "#c8f4ff", sh=0, ao=0) for t in (.8, -.8)]
    for s in (-1, 1): okno(m, (s*1.88, -.55, 1.75), .55, .85, 0, ram=(L1, L2), sklo=("#f0b040", "#ffeaa0")); hroty(m, [(s*2.15, -1.05, 1.15, .18, s*.1, -.1), (s*1.85, -1.2, .75, .14, -s*.2, -.2), (s*2.4, -1.15, .7, .13, s*.35, -.1)], 5+s)
    snehove(m, [((x, y, 0), (.62, .45, .24)) for x, y in ((-3.6, -.9), (-2.7, -1.0), (2.7, -1.0), (3.6, -.8), (-4.1, .1), (4.1, .1))]); m.hotovo(ao=.55, dosah=.7)
def sane():
    m = Model(); R1, R2 = "#a82a3c", "#e8586a"
    for s in (-1, 1): m.p(tube(curve([(1.05, s*.36, .10), (.4, s*.36, .05), (-.55, s*.36, .05), (-.98, s*.36, .20), (-1.10, s*.36, .52), (-.92, s*.36, .68), (-.78, s*.36, .55)], 4), .05, 7), "kov", ZL, ZL2); [m.p(tube([(x, s*.36, .06), (x, s*.33, .34)], .035, 5), "kov", ZL, ZL2) for x in (-.5, .15, .75)]
    def bok(s): return move(flat_shape(obrys([(-.85, .36), (-.2, .30), (.6, .30), (1.0, .38), (1.12, .80), (1.15, 1.12), (.95, 1.18), (.62, .82), (.0, .64), (-.55, .74), (-.88, .92), (-1.02, .70)], 3), .09, .02), (0, s*.40, 0))
    for s in (-1, 1): m.p(bok(s), "hladka", R1, R2, sh=.15); m.p(tube([(x, s*.40, z) for x, z in obrys([(-.88, .94), (-.55, .76), (0, .66), (.62, .84), (.93, 1.19)], 1)], .04, 6), "kov", ZL, ZL2); m.p(move(spirala(.16, .03, 1.8, 20, 4), (-.35, s*.40-.055, .50)), "kov", ZL, ZL2) if s < 0 else None
    m.p(polstar((1.85, .78, .10), (.05, 0, .36), .04, 3), "hladka", DR1, DR2); m.p(natoc(polstar((.14, .78, .85), (.98, 0, .78), .06, 3, .02), (.98, 0, .5), (0, .18, 0)), "latka", "#3a5ab0", "#7aa0ec"); m.p(polstar((.62, .74, .26), (.62, 0, .52), .09, 4, .02), "latka", "#3a5ab0", "#7aa0ec"); m.p(natoc(polstar((.10, .78, .62), (-.85, 0, .62), .04, 3, .01), (-.85, 0, .4), (0, -.45, 0)), "hladka", R1, R2)
    m.p(ball((.24, .22, .26), (.0, .05, .66), 2), "latka", "#b08a50", "#ecd098"); m.p(polstar((.34, .34, .30), (-.42, -.02, .58), .04, 3), "hladka", "#2f8a4a", "#6ac86a"); m.p(merge(lat((.36, .07, .32), (-.42, -.02, .58), .01), lat((.07, .36, .32), (-.42, -.02, .58), .01)), "hladka", "#ffd23c", sh=0); m.p(merge(ball((.09, .05, .05), (-.49, -.02, .77), 1), ball((.09, .05, .05), (-.35, -.02, .77), 1)), "hladka", "#ffd23c", sh=0); snehove(m, [((.1, -.45, 0), (.5, .2, .07)), ((.5, .5, 0), (.45, .2, .07))]); m.hotovo(ao=.55, dosah=.35)
# ---------- INKOUSTOVÝ ZÁMEK ----------
ZK1, ZK2 = "#6f6594", "#c8badd"; FI = [("#4a3588", "#8a68cc"), ("#5a3f98", "#9c7adc")]
def vlajka(m, p, h=1.0, u="praporek", c=("#c42a4c", "#ff7a7a")):
    p = Vector(p); m.uzel(u, p); m.p(tube([p-Vector((0, 0, .1)), p+Vector((0, 0, h))], .03, 5), "kov", ZL, ZL2); m.p(ball(.06, p+Vector((0, 0, h)), 1), "kov", ZL, ZL2); bm = bmesh.new(); n = 6; T = [[bm.verts.new(p+Vector((-.03-.95*i/n, .07*math.sin(i*1.3)*(i/n), h*.92-k*.50*(1-.85*i/n)-.10*i/n))) for k in (0, 1)] for i in range(n+1)]; B = [[bm.verts.new(v.co+Vector((0, .02, 0))) for v in r_] for r_ in T]
    for A, D, E, F in zip(T, T[1:], B, B[1:]): bm.faces.new([A[0], A[1], D[1], D[0]]); bm.faces.new([E[0], F[0], F[1], E[1]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:n]); m.p(bm, "latka", *c, u=u, sh=.1)
def stekance(m, L):
    """Stékající inkoust: [(bod nahoře, délka, poloměr)]."""
    for p, l, r_ in L: p = Vector(p); m.p(merge(tube([p+Vector((0, 0, .06)), p-Vector((0, 0, l*.5)), p-Vector((0, 0, l))], [r_*.8, r_*.8, r_*.65], 6), ball((r_*1.05, r_*1.05, r_*1.3), p-Vector((0, 0, l)), 1)), "hladka", IN1, IN2, sh=0)
def zamek_vez():
    m = Model(); q = rnd(5); R = 1.25; H = 4.9
    m.p(lathe([(1.62, -.05), (1.58, .25), (1.34, .65), (1.22, 2.5), (1.20, 4.2), (1.30, H-.35), (1.60, H), (1.62, H+.42), (1.50, H+.45)], 30), "cihla", ZK1, ZK2, sh=.35)
    [m.p(k, "hladka", ZK1, ZK2, var=.1, sh=.15) for k in kamenny_kruh(1.50, .40, 15, .30, 0, 3, .07)]; m.p(kolem(lambda i: tube([(1.18, 0, H-.65), (1.42, 0, H-.35), (1.60, 0, H-.05)], [.08, .10, .12], 6), 14), "hladka", ZK1, ZK2); [m.p(k, "hladka", "#8a7cae", "#ddd0ea", var=.06, sh=.1) for k in kamenny_kruh(1.56, .34, 10, .26, H+.42, 5, .05, d=(3, 3, 3))[::1]]
    m.p(lathe([(1.22, H+.3), (1.20, H+.95), (1.28, H+1.0)], 24), "cihla", ZK1, ZK2); kr = lambda c: Vector((c.x+.05*max(0, c.z-6)**1.7, c.y, c.z)); prf = lambda v: 1.55*(1-v)**1.2+.03; Z0 = H+.95; HS = 2.5
    m.p(fn(lathe([(prf(v)*.97, Z0+HS*v) for v in np.linspace(0, 1, 8)], 20), kr), "hladka", "#33235a", "#5a3f98"); pokryj(m, lambda u, v: kr(Vector((prf(v)*math.cos(TAU*u), prf(v)*math.sin(TAU*u), Z0+HS*v))), lambda j: max(6, round(19*(1-j/8*.82))), 8, FI, "hladka", .055, uzav=True); vlajka(m, kr(Vector((0, 0, Z0+HS-.02))), .95)
    m.p(tube([kr(P(prf(0)+.02, a, Z0-.02)) for a in np.linspace(0, TAU, 31)], .06, 6, False), "kov", ZL, ZL2, sh=0)
    for a, z in ((-pi/2, 3.3), (-pi/2+1.25, 2.3), (-pi/2-1.25, 3.9), (-pi/2-1.0, 1.7), (1.4, 3.2)): r_ = float(np.interp(z, (.65, 2.5, 4.2), (1.34, 1.22, 1.20))); okno(m, (r_*1.0*math.cos(a), r_*1.0*math.sin(a), z), .42, .62, a+pi/2, ram=("#8a7cae", "#ddd0ea"))
    for i in range(5): a = -pi/2+(i-2)*.52; okno(m, P(1.22, a, H+.72), .22, .22, a+pi/2, ram=(DR1, DR2))
    dvere(m, (0, -1.40, .05), .85, 1.5, c=("#5a3f98", "#8a68cc"), ram=("#8a7cae", "#ddd0ea")); stekance(m, [(P(1.64, a, H+.10), l, r_) for a, l, r_ in ((-2.35, 1.5, .10), (-2.15, .8, .08), (-.75, 1.1, .10), (-.5, .55, .07), (.6, 1.3, .1), (2.4, .9, .09), (-1.35, .5, .08))]); trava(m, 6, .22, .4, .06, 2, loc=(-1.7, -.6, 0)); m.hotovo(ao=.6, dosah=.7)
def zamek_zed():
    m = Model(); q = rnd(4); m.p(polstar((4.0, .72, 2.7), (0, 0, 1.33), .05, 3), "cihla", ZK1, ZK2, sh=.35); m.p(lat((4.0, 1.0, .20), (0, 0, 2.72), .05), "hladka", "#8a7cae", "#ddd0ea"); m.p(lat((4.0, .95, .34), (0, 0, .15), .06), "hladka", ZK1, ZK2)
    for i in range(4): [m.p(polstar((.58, .28, .52), (-1.5+i, s*.36, 3.05), .06, 3, .015), "hladka", ZK1, ZK2, var=.08, sh=.2) for s in (-1, 1)]
    for i in range(8): m.p(lat((.18, .22, .22), (-1.75+i*.5, -.44, 2.53), .04), "hladka", ZK1, ZK2)
    m.p(move(flat_shape([(-.42, 2.40), (.42, 2.40), (.42, 1.05), (0, .72), (-.42, 1.05)], .05, 0), (0, -.41, 0)), "latka", "#7a2348", "#d84a6a", sh=.2); m.p(tube([(-.55, -.45, 2.42), (.55, -.45, 2.42)], .04, 6), "kov", ZL, ZL2); [m.p(ball(.06, (s*.55, -.45, 2.42), 1), "kov", ZL, ZL2) for s in (-1, 1)]; m.p(move(flat_shape(obrys([(0, 2.08), (.17, 1.72), (.12, 1.42), (0, 1.33), (-.12, 1.42), (-.17, 1.72)], 3), .03, 0), (0, -.45, 0)), "kov", ZL, ZL2, sh=0)
    for x in (-1.3, 1.3): m.p(tube([(x, -.38, 1.55), (x, -.62, 1.62), (x, -.62, 1.78)], .035, 5), "kov", "#4d4a78", "#9a9ad0"); m.p(lathe([(.05, 1.72), (.12, 1.80), (.12, 1.88), (.09, 1.88)], 8, (x, -.62, 0)), "kov", "#4d4a78", "#9a9ad0"); m.p(move(plamen_tvar(.42, .10, 3, 2), (x, -.62, 1.84)), "hladka.svit", shade=lambda c, n: mix(lin("#ffd84a"), lin("#e8501c"), min(1, max(0, (c.z-1.84)/.4)))[:3], sh=0, ao=0)
    stekance(m, [((-1.75, -.50, 2.78), 1.1, .09), ((-1.58, -.50, 2.78), .55, .07), ((.85, -.50, 2.78), .8, .09), ((1.72, -.50, 2.78), 1.4, .10), ((1.55, .50, 2.78), .7, .09)]); m.hotovo(ao=.6, dosah=.6)
def okno_vitraz():
    m = Model(); W = .85; Z = 1.75; q = rnd(3); ob = lambda k, n=9: [(-W*k, .45), (W*k, .45), (W*k, Z)]+[(W*k*(2*math.cos(a)-1), Z+W*k*2*math.sin(a)*.9) for a in np.linspace(0, pi/3, n)[1:]]+[(-W*k*(2*math.cos(a)-1), Z+W*k*2*math.sin(a)*.9) for a in np.linspace(pi/3, 0, n)[1:]]
    m.p(polstar((2.7, .75, .36), (0, 0, .17), .07, 3, .01), "hladka", ZK1, ZK2); O = ob(1.13); 
    for a, b in zip(O[1:], O[2:]+O[:1]): pass
    L = [(-W-.14, .3)]+[(-W-.14, z) for z in np.linspace(.75, Z, 3)]+[(-W*1.16*(2*math.cos(a)-1), Z+W*1.16*2*math.sin(a)*.9) for a in np.linspace(0, pi/3, 6)[1:]]
    for s in (-1, 1): m.p(tube([(-s*x, 0, z) for x, z in L], [.20]*len(L), 8), "hladka", ZK1, ZK2, sh=.2); [m.p(polstar((.46, .46, .13), (s*(W+.14), 0, z), .04, 3), "hladka", "#8a7cae", "#ddd0ea") for z in (.42, Z)]
    m.p(lathe([(.16, 3.22), (.20, 3.30), (.08, 3.42), (0, 3.60)], 8), "kov", ZL, ZL2)
    # skla: slunce, květ a paprsky; dělení olovem
    c0 = (0, 1.62); C = [("#e23a4e", "#ff8a8a"), ("#ff9a2c", "#ffc86a"), ("#ffd23c", "#fff09a"), ("#4ab85a", "#a0ec9a"), ("#3a8fe0", "#9ad8ff"), ("#9a5ae0", "#d8b0ff")]; F = ob(1.0, 7); N = 18; out = []
    for i in range(N):
        a = TAU*i/N; d = (math.sin(a), math.cos(a)); best = 9
        for (x0, z0), (x1, z1) in zip(F, F[1:]+F[:1]):
            ex, ez = x1-x0, z1-z0; D = d[0]*ez-d[1]*ex
            if abs(D) < 1e-9: continue
            t = ((x0-c0[0])*ez-(z0-c0[1])*ex)/D; u_ = ((x0-c0[0])*d[1]-(z0-c0[1])*d[0])/D
            if t > 0 and -.001 <= u_ <= 1.001: best = min(best, t)
        out.append((c0[0]+d[0]*best, c0[1]+d[1]*best, best))
    ring = lambda k: [(c0[0]+math.sin(TAU*i/N)*k, c0[1]+math.cos(TAU*i/N)*k) for i in range(N)]; A, B = ring(.26), ring(.58); MID = [(lerp(b[0], o[0], .55), lerp(b[1], o[1], .55)) for b, o in zip(B, out)]
    def sklo_(pts, c):
        g = (sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts)); m.p(flat_shape([(g[0]+(x-g[0])*.96, g[1]+(z-g[1])*.96) for x, z in pts], .06, 0), "hladka.svit", *c, sh=0, ao=0, var=.08)
    m.p(move(lathe([(0, -.04), (.25, -.04), (.25, .04), (0, .04)], 18), (0, 0, c0[1]), (pi/2, 0, 0)), "hladka.svit", *C[2], sh=0, ao=0)
    for i in range(0, N, 2):
        j, k = (i+1) % N, (i+2) % N; sklo_([A[i], A[j], A[k], B[k], B[j], B[i]], C[0] if i//2 % 3 == 0 else C[1] if i//2 % 3 == 1 else C[5]); 
    for i in range(N): j = (i+1) % N; sklo_([B[i], B[j], MID[j], MID[i]], C[4] if i % 2 else C[3]); sklo_([MID[i], MID[j], out[j][:2], out[i][:2]], C[(i % 3)*2 % 6])
    ol = lambda pts, r_=.022, closed=True: m.p(tube([(x, 0, z) for x, z in (pts+[pts[0]] if closed else pts)], r_*1.8, 4, False), "hladka", "#3a2f58", "#6a5a90", sh=0); ol(A); ol(B); ol(MID)
    for i in range(0, N, 2): ol([A[i], B[i]], closed=False)
    for i in range(N): ol([B[i], out[i][:2]], closed=False)
    m.hotovo(ao=.5, dosah=.4)
def trun():
    m = Model(); LA = ("#8a1f44", "#e0506e"); P1 = ("#4a3588", "#9c7adc")
    for i in range(2): m.p(polstar((2.4-i*.5, 2.0-i*.5, .20), (0, 0, .10+i*.20), .06, (5, 5, 3)), "hladka", ZK1, ZK2)
    m.p(polstar((1.15, .95, .42), (0, 0, .62), .07, 3, .01), "hladka", *P1); m.p(polstar((1.0, .86, .24), (0, -.04, .90), .10, 5, (.01, .01, .05)), "latka", *LA)
    bk = obrys([(-.62, .75), (.62, .75), (.66, 1.6), (.80, 2.2), (.55, 2.42), (.30, 2.30), (0, 2.72), (-.30, 2.30), (-.55, 2.42), (-.80, 2.2), (-.66, 1.6)], 3); m.p(move(flat_shape(bk, .22, .05), (0, .46, 0)), "hladka", *P1, sh=.2); m.p(tube([(x, .35, z) for x, z in bk]+[(bk[0][0], .35, bk[0][1])], .06, 6, False), "kov", ZL, ZL2, sh=0); m.p(move(nafouk_obrys(obrys([(-.44, 1.0), (.44, 1.0), (.48, 1.65), (.40, 2.05), (0, 2.25), (-.40, 2.05), (-.48, 1.65)], 3), .18, 3), (0, .33, 0)), "latka", *LA, sh=.1); m.p(merge(*[ball((.035, .02, .035), (x, .245, z), 1) for x, z in ((0, 1.85), (-.2, 1.6), (.2, 1.6), (0, 1.38), (-.2, 1.2), (.2, 1.2))]), "kov", ZL, ZL2, sh=0)
    for s in (-1, 1):
        m.p(tube(curve([(s*.62, .35, 1.32), (s*.66, -.1, 1.34), (s*.66, -.48, 1.28), (s*.66, -.56, 1.12), (s*.66, -.44, 1.08)], 4), .085, 8), "kov", ZL, ZL2); m.p(tube([(s*.64, -.42, .55), (s*.68, -.44, .9), (s*.66, -.40, 1.25)], [.07, .09, .06], 8), "hladka", *P1); m.p(ball(.12, (s*.80, .46, 2.30), 2), "kov", ZL, ZL2)
        m.p(tube([(s*.55, -.42, .52), (s*.62, -.52, .42)], [.10, .13], 7), "kov", ZL, ZL2)
    m.p(ball((.13, .07, .15), (0, .32, 2.50), 2), "hladka.svit", "#3a9ae8", "#b0f0ff", sh=0, ao=0); m.p(hvezda(.14, .07, 5, .07, .015, 2.86) if 0 else move(hvezda(.14, .07, 5, .07, .015, 0), (0, .46, 2.88)), "kov", ZL, ZL2); m.p(polstar((.95, 1.1, .03), (0, -.75, .42), .012, 3), "latka", *LA); stekance(m, [((.70, .36, 2.35), .7, .07), ((.58, .32, 2.42), .35, .06), ((-.5, -.44, .93), .3, .06)]); m.hotovo(ao=.6, dosah=.45)
def hodiny_velke():
    m = Model(); CZ = 2.72; m.uzel("rucicka_m", (0, -.52, CZ)); m.uzel("rucicka_v", (0, -.49, CZ)); m.uzel("kyvadlo", (0, -.30, 1.95)); D1_, D2_ = "#6a3428", "#b8704a"
    m.p(polstar((1.55, .95, .34), (0, 0, .17), .07, 3, .01), "hladka", D1_, D2_); m.p(polstar((1.30, .80, .14), (0, 0, .40), .05, 3), "kov", ZL, ZL2); 
    for s in (-1, 1): m.p(polstar((.20, .66, 1.6), (s*.48, 0, 1.22), .05, 3, .01), "hladka", D1_, D2_); m.p(tube([(s*.50, -.36, .50), (s*.50, -.38, 1.2), (s*.50, -.36, 1.95)], [.07, .05, .07], 7), "kov", ZL, ZL2)
    m.p(box((.85, .06, 1.6), (0, .28, 1.22), 0), "hladka", "#3a1f30", "#5a3040"); m.p(polstar((1.42, .80, .16), (0, 0, 2.02), .05, 3), "hladka", D1_, D2_)
    m.p(move(lathe([(0, -.34), (.88, -.34), (.92, -.28), (.92, .26), (.86, .34), (0, .34)], 30), (0, 0, CZ), (pi/2, 0, 0)), "hladka", D1_, D2_, sh=.15); m.p(move(lathe([(.72, .30), (.86, .36), (.90, .44), (.80, .50), (.72, .46)], 30, cap=False), (0, 0, CZ), (pi/2, 0, 0)), "kov", ZL, ZL2, sh=.1); m.p(move(lathe([(.76, .40), (0, .42)], 30), (0, 0, CZ), (pi/2, 0, 0)), "papir", "#f4e6c4", "#fffaf0", sh=0)
    for i in range(12): a = TAU*i/12; m.p(move(lat((.05 if i % 3 else .08, .03, .12 if i % 3 else .17), (0, 0, 0), .01), (.62*math.sin(a), -.43, CZ+.62*math.cos(a)), (0, a, 0)), "hladka", "#4a2a5a", sh=0)
    def ruc(u, L, w, y): m.p(move(flat_shape([(-w*.6, -.12), (w*.6, -.12), (w, L*.55), (w*2.0, L*.70), (0, L), (-w*2.0, L*.70), (-w, L*.55)], .03, 0), (0, y, CZ)), "hladka", "#3a1f5a", "#6a4a9a", u=u, sh=0); 
    ruc("rucicka_m", .58, .03, -.52); ruc("rucicka_v", .40, .045, -.48); m.p(ball((.07, .05, .07), (0, -.54, CZ), 1), "kov", ZL, ZL2, u="rucicka_m", sh=0)
    m.p(tube([(0, -.10, 1.95), (0, -.10, 1.0)], .025, 5), "kov", ZL, ZL2, u="kyvadlo"); m.p(move(lathe([(0, -.05), (.18, -.04), (.21, 0), (.18, .04), (0, .05)], 16), (0, -.10, .92), (pi/2, 0, 0)), "kov", ZL, ZL2, u="kyvadlo")
    for s in (-1, 1): m.p(tube(curve([(0, -.05, CZ+1.02), (s*.35, -.05, CZ+.98), (s*.75, -.05, CZ+.70), (s*.98, -.05, CZ+.72), (s*.95, -.05, CZ+.88)], 4), [.10]*12+[.09, .08, .07, .06, .05], 7), "kov", ZL, ZL2); m.p(ball((.14, .14, .12), (s*.42, 0, CZ+1.12), 2), "kov", "#c07a1c", ZL2); m.p(tube([(s*.42, 0, CZ+.90), (s*.42, 0, CZ+1.05)], .03, 5), "kov", ZL)
    m.p(lathe([(.12, CZ+.95), (.16, CZ+1.05), (.06, CZ+1.18), (.10, CZ+1.28), (0, CZ+1.50)], 10), "kov", ZL, ZL2); stekance(m, [((-.55, -.42, 2.02), .6, .07), ((.35, -.42, 2.02), .35, .06)]); m.hotovo(ao=.6, dosah=.45)
def kniha_velka():
    """Zavřená kniha postavená na výšku, čelo desek do -Y."""
    m = Model(); C = ("#3a4a9c", "#7a98ec"); W, T, H = 1.5, .52, 2.0; m.p(lat((W*.93, T*.80, H*.94), (.02, 0, H/2), .02), "papir", "#e6d2a4", "#fff6dc", sh=.15)
    for s in (-1, 1): m.p(polstar((W, .09, H), (0, s*(T/2-.03), H/2), .035, 4, (0, .015, 0)), "hladka", *C, sh=.2)
    m.p(move(tube([(0, 0, 0), (0, 0, H/2), (0, 0, H)], T/2+.01, 12), (-W/2, 0, 0), s=(.6, 1, 1)), "hladka", *C, sh=.2); [m.p(move(tube([(0, 0, z-.05), (0, 0, z+.05)], T/2+.045, 12), (-W/2, 0, 0), s=(.62, 1, 1)), "kov", ZL, ZL2, sh=0) for z in (.35, .72, 1.28, 1.65)]
    for x in (-.60, .62):
        for z in (.14, H-.14): m.p(polstar((.30, .12, .30), (x, -T/2+.02, z), .03, 3), "kov", ZL, ZL2, sh=.1)
    R_ = [(x, -T/2-.045, z) for x, z in ((-.45, .32), (.48, .32), (.48, H-.32), (-.45, H-.32), (-.45, .32), (.48, .32))]; m.p(tube(R_, .025, 4, False), "kov", ZL, ZL2, sh=0)
    m.p(fn(lathe([(0, .55), (.20, .62), (.29, .82), (.24, 1.04), (.11, 1.28), (0, 1.46)], 18), lambda c: Vector((c.x, c.y*.32-T/2-.04, c.z))), "hladka", shade=lambda c, n: mix(mix(lin("#e84a5a"), lin("#ffd23c"), min(1, max(0, (c.z-.6)*2.4))), lin("#4ab0f0"), min(1, max(0, (c.z-1.0)*2.6)))[:3], sh=0); m.p(tube([(.30*math.sin(a)*1.35, -T/2-.05, .98+.52*math.cos(a)) for a in np.linspace(0, TAU, 25)], .028, 5, False), "kov", ZL, ZL2, sh=0)
    m.p(polstar((.13, T+.10, .20), (W/2+.02, 0, H*.55), .03, 3), "kov", ZL, ZL2); m.p(tube(curve([(.25, .05, .1), (.28, -.45, .06), (.42, -.75, .02), (.36, -1.0, .02)], 4), .045, 4), "latka", "#c3272f", "#ff6a55"); m.hotovo(ao=.55, dosah=.4)
def brk_velky():
    m = Model(); m.p(lathe([(.62, 0), (.72, .06), (.78, .30), (.74, .52), (.52, .68), (.34, .74), (.32, .84), (.42, .90), (.42, 1.0), (.34, 1.02), (.30, .92), (0, .90)], 26), "hladka", "#2a3a7a", "#7aa0ec", sh=.25); m.p(lathe([(.31, .90), (.16, .95), (0, .94)], 18), "hladka", IN1, IN2, sh=0); m.p(lathe([(.35, .74), (.38, .79), (.34, .84)], 22, cap=False), "kov", ZL, ZL2); m.p(natoc(polstar((.52, .05, .36), (0, -.77, .33), .02, 3), (0, -.77, .33), (-.05, 0, 0)), "papir", "#f0dcb0", "#fffaf0", sh=0); m.p(move(hvezda(.12, .06, 5, .03, 0), (0, -.81, .33)), "hladka", "#d8402c", sh=0)
    stekance(m, [(P(.44, a, .98), l, .055) for a, l in ((-2.1, .30), (-1.0, .22), (.2, .4))])
    osa = curve([(.02, 0, .85), (.12, 0, 1.4), (.32, 0, 2.1), (.72, 0, 2.75), (1.18, 0, 3.12)], 5); n = len(osa); m.p(tube(osa, [.05*(1-.75*t)+.006 for t in np.linspace(0, 1, n)], 7), "hladka", "#e8d0a0", "#fffaf0", sh=0); q = rnd(3)
    for s in (-1, 1):    # prapory pera z jednotlivých klínků
        for i in range(5, n-1):
            t = (i-5)/(n-6); d = (osa[i+1]-osa[i-1]).normalized(); nn = Vector((-d.z, 0, d.x))*s; L = .50*math.sin(pi*min(1, t*.80+.14))*(.8 if s > 0 else 1.0); p0 = osa[i]; w = .155; b = [p0-d*w*.5, p0+d*w*.62, p0+d*(w*.62+L*.55)+nn*L*.96, p0+d*(L*.42-w*.2)+nn*L]; bm = bmesh.new(); th = Vector((0, .028, 0)); A = [bm.verts.new(v-th*(1 if j < 2 else .5)) for j, v in enumerate(b)]; B = [bm.verts.new(v+th*(1 if j < 2 else .5)) for j, v in enumerate(b)]; bm.faces.new(A); bm.faces.new(B[::-1]); [bm.faces.new([A[j], B[j], B[(j+1) % 4], A[(j+1) % 4]]) for j in range(4)]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            m.p(bm, "hladka", *(mix_hex("#d84a7a", "#ffb0c8", t), mix_hex("#ff8aa8", "#fff0f4", t)), var=.05, sh=0, ang=25)
    m.p(fn(lathe([(.95, 0), (.92, .03), (0, .045)], 24), lambda c: Vector((c.x*(1+.22*math.sin(math.atan2(c.y, c.x)*3+1)), c.y*(1+.18*math.sin(math.atan2(c.y, c.x)*4)), c.z))), "hladka", IN1, IN2, sh=0); m.hotovo(ao=.5, dosah=.4)
def mix_hex(a, b, t): return "#%02x%02x%02x" % tuple(round(int(a[i:i+2], 16)*(1-t)+int(b[i:i+2], 16)*t) for i in (1, 3, 5))
def lod_papirova():
    m = Model(); bm = bmesh.new(); V = {}; L, W, H = 1.05, .42, .62
    def v(n, x, y, z): V[n] = bm.verts.new((x, y, z))
    v("bl", -.55, 0, 0); v("br", .55, 0, 0)
    for s, k in ((-1, "a"), (1, "c")): v(k+"m", 0, s*W, .45); v(k+"d", 0, s*.16, .0); v(k+"l", -.62, s*.18, .55); v(k+"r", .62, s*.18, .55)
    v("sl", -L-.05, 0, .78); v("sr", L+.05, 0, .78)
    for k, f in (("a", 1), ("c", -1)):
        for q_ in (("bl", k+"d", k+"m", k+"l"), (k+"d", "br", k+"r", k+"m"), ("bl", k+"l", "sl"), ("br", "sr", k+"r")): bm.faces.new([V[x] for x in q_][::f])
    r_ = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.035); m.p(bm, "papir", "#d8d4e4", "#ffffff", sh=.2, ang=15)
    b = flat_shape([(-.52, .30), (.52, .30), (0, 1.32)], .14, .0); m.p(fn(b, lambda c: Vector((c.x, c.y*(1.2-.9*min(1, max(0, (c.z-.3)))), c.z))), "papir", "#e4dfec", "#ffffff", sh=.12, ang=15); m.p(tube([(0, -.10, .35), (0, -.05, 1.28)], .010, 3), "hladka", "#b0a8c4", sh=0)
    m.p(move(flat_shape(srdce(.15, 12), .02, 0), (0, -.115, .72), (.0, 0, 0)), "hladka", "#e23a4e", "#ff7a7a", sh=0); m.p(tube([(0, 0, 1.28), (0, 0, 1.62)], .014, 4), "hladka", DR1); m.p(flat_shape([(0, 1.60), (0, 1.38), (.30, 1.49)], .02, 0), "latka", "#e8501c", "#ffb040", sh=0)
    for s in (-1, 1): m.p(tube([(-.62, s*.215, .47), (0, s*.455, .38), (.62, s*.215, .47)], .016, 4), "hladka", "#3a8fe0", sh=0)
    m.hotovo(ao=.5, dosah=.4)
def hnizdo():
    m = Model(); q = rnd(5)
    for i in range(30): a = i*2.4; r_ = q.uniform(.30, .40); z = .05+.20*(i/30); L = q.uniform(.16, .26); c = P(r_, a, z); d = P(1, a+pi/2+q.uniform(-.4, .4), q.uniform(-.2, .3)); m.p(tube([c-d*L, c, c+d*L], [.018, .028, .014], 4), "kura", "#8a5a3c", "#dcae70", var=.18, sh=0)
    m.p(lathe([(.34, 0), (.38, .12), (.28, .19), (0, .10)], 14), "hladka", "#7a5236", "#b8885a"); 
    for i, (x, y, c) in enumerate(((-.10, -.06, ("#7ac8e8", "#d0f4ff")), (.11, -.04, ("#8ad0ec", "#d8f8ff")), (.0, .11, ("#74c0e4", "#ccf0ff")))): m.p(move(lathe([(0, 0), (.07, .02), (.098, .085), (.08, .16), (.04, .215), (0, .23)], 12), (x, y, .13), (q.uniform(-.3, .3), q.uniform(-.3, .3), 0)), "hladka", *c, sh=.1); m.p(merge(*[ball(.012, (x+.09*math.cos(a), y+.09*math.sin(a), .13+z), 1) for a, z in ((-2.2, .08), (-1.5, .13), (-.9, .07))]), "hladka", "#5a7a9a", sh=0)
    for a in (.4, 2.6, 4.5): m.p(move(list_tvar(.22, .11, .012, 3, ohyb=.2), P(.34, a, .20), (0, -.2, a+.5)), "listi", "#4f8f3a", "#9ccf52", sh=0)
    m.p(move(list_tvar(.24, .07, .012, 4, ohyb=.3, prohnuti=.05), (.24, -.22, .22), (0, -.9, .4)), "hladka", "#e86a4a", "#ffd0a0", sh=0); m.hotovo(ao=.6, dosah=.2)
if __name__ == "__main__":
    P0 = {"taska", "pokryj", "sedlo", "strecha", "na_zed", "okno", "dvere", "komin", "zed", "stit", "lizatko", "hulka", "bonbony", "lucerna_tvar", "hrazdeni", "kytice", "mlynske_kolo", "brectan_", "bmesh_zrcadli", "mince", "ledvez", "vlajka", "stekance", "mix_hex"}
    main({k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and k not in P0 and not k.startswith("_")})
