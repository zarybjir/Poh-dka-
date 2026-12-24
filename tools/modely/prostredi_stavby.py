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
    bm.faces.new(T[::-1]); [bm.faces.new([T[i], T[i+1], B[i+1], B[i]]) for i in range(5)]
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
    strecha(m, SF, 7, 6, [("#5a2f22", "#8a4c34"), ("#6a3826", "#9a5a3e")], ("#4a261c", "#6a3826"), okraj=None, th=.07, kul=.45)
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
    m.deform(lambda c: Vector((c.x, c.y, c.z+.42*min(1, max(0, (c.z-1.15)/.25)))) if c.xy.length < 1.9 and not (c.z < 1.4 and c.xy.length > 1.3) and not (c.z < 1.35 and c.y < -.95) else c); m.hotovo(ao=.6, dosah=.6)
def strom_sova():
    m = Model(); kmen(m, [(0, 0, -.1), (-.08, 0, .8), (.06, 0, 1.8), (.0, 0, 2.7), (.05, 0, 3.3)], [.82, .70, .66, .58, .42], koreny=7, roz=.9, seg=20, n=5, seed=2)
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
if __name__ == "__main__":
    P0 = {"taska", "pokryj", "sedlo", "strecha", "na_zed", "okno", "dvere", "komin", "zed", "stit", "lizatko", "hulka", "bonbony"}
    main({k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and k not in P0 and not k.startswith("_")})
