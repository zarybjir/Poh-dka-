"""Příroda a výplň okolí světů. Názvy odpovídají polím daleko / blizko / trava v game/scripts/styly.gd."""
from prostredi_lib import *
G1, G2, G3 = "#2f7a3c", "#62b043", "#a8dc58"     # listí: stín, střed, světlo
K1, K2 = "#7a4a34", "#c08a5c"                     # kůra
S1, S2 = "#857d9c", "#cfc6d4"                     # skála
SN1, SN2 = "#c6d8f2", "#eef4fd"                   # sníh
IN1, IN2, IN3 = "#241a44", "#473a86", "#8a78d0"   # inkoust
# ---------- stavebnice rostlin ----------
def listek(bm, p, d, n, L, W):
    """Oboustranný lístek (4 trojúhelníky): počátek p, směr d, normála n."""
    s = d.cross(n); s = s.normalized() if s.length > 1e-5 else Vector((1, 0, 0)); a = bm.verts.new(p); m = p+d*L*.45+n*L*.10; b = bm.verts.new(m+s*W/2); c = bm.verts.new(m-s*W/2); t = bm.verts.new(p+d*L-n*L*.12)
    bm.faces.new([a, c, t, b]); a2, b2, c2, t2 = [bm.verts.new(v.co) for v in (a, b, c, t)]; bm.faces.new([a2, b2, t2, c2])
def koruna(m, chuch, c=(G1, G2, G3), lst=62, L=.29, W=.20, mat="listi.vitr", seed=0, sub=3, plod=None):
    """Koruna z chuchvalců [(střed, poloměr)]. Skryté stěny se zahodí, na povrchu trčí lístky; barva podle výšky v koruně."""
    q = rnd(seed); C = [(Vector(p), (r if hasattr(r, "__len__") else (r, r, r*.86))) for p, r in chuch]; z0 = min(p.z-r[2] for p, r in C); z1 = max(p.z+r[2] for p, r in C)
    def uvnitr(v, i, k=.93): return any(j != i and sum(((v[a]-p[a])/r[a])**2 for a in range(3)) < k*k for j, (p, r) in enumerate(C))
    for i, (p, r) in enumerate(C):
        b = ball(1, sub=sub); s = Vector((i*3.1+seed, 0, 0))
        for v in b.verts: k = 1+.16*noise.noise(v.co*2.1+s)+.05*noise.noise(v.co*5+s); v.co = p+Vector([v.co[a]*r[a]*k for a in range(3)])
        bmesh.ops.delete(b, geom=[v for v in b.verts if uvnitr(v.co, i, .78 if sub > 2 else .62)], context="VERTS")
        for j in range(lst):
            zz = 1-(j+.5)/lst*1.75; a = j*2.39996+i+q.uniform(-.3, .3); rr = math.sqrt(max(0, 1-zz*zz)); n = Vector((rr*math.cos(a), rr*math.sin(a), zz)); o = p+Vector([n[k]*r[k]*.97 for k in range(3)])
            if uvnitr(o, i, .97): continue
            t = (Vector((0, 0, -1))+n*n.z); t = (t.normalized() if t.length > .05 else Vector((math.cos(a), math.sin(a), 0))).lerp(Vector((q.uniform(-1, 1), q.uniform(-1, 1), q.uniform(-1, .4))), .35); d = (t+n*q.uniform(.25, .75)).normalized(); l = L*q.uniform(.75, 1.2)*(.75+.35*r[0]); listek(b, o-d*l*.25, d, (n-d*n.dot(d)).normalized(), l, W/L*l)
        def sh(co, no, p=p, r=r):
            t = (co.z-z0)/(z1-z0)*.62+((co.z-p.z)/r[2]*.5+.5)*.38+.10*noise.noise(co*1.8+s)-.05; ex = sum(((co[a]-p[a])/r[a])**2 for a in range(3))**.5-1; t += max(-.06, min(.16, ex*.9))
            t = max(0, min(1, t)); return mix(lin(c[0]), lin(c[1]), t*2)[:3] if t < .5 else mix(lin(c[1]), lin(c[2]), t*2-1)[:3]
        m.p(b, mat, shade=sh, nrm=od(p, .85, .18), sh=0, ao=.75, cn=0)
    if plod:
        for k in range(plod[0]):
            i = q.randrange(len(C)); p, r = C[i]; a = q.uniform(0, TAU); z = q.uniform(-.45, .65); rr = math.sqrt(1-z*z); o = p+Vector((rr*math.cos(a)*r[0], rr*math.sin(a)*r[1], z*r[2]))*1.03
            if not uvnitr(o, i, 1.02): plod[1](o, q)
def kmen(m, body, r, c=(K1, K2), koreny=5, roz=1.1, seed=0, seg=10, mat="kura", n=4):
    """Křivý kmen skrz body, dole se rozbíhá do kořenů. r = poloměry v bodech."""
    P_ = curve(body, n); R_ = np.interp(np.linspace(0, 1, len(P_)), np.linspace(0, 1, len(r)), r); b = tube(P_, list(R_), seg); z0 = body[0][2]; o = Vector(body[0]); f = rnd(seed).uniform(0, 6)
    def d(co):
        k = math.exp(-max(0, co.z-z0)/(r[0]*1.1))*roz
        if k < .03: return co
        v = Vector((co.x-o.x, co.y-o.y, 0)); a = math.atan2(v.y, v.x); g = 1+k*(.35+.65*max(0, math.cos(a*koreny+f))**1.5); return Vector((o.x+v.x*g, o.y+v.y*g, co.z))
    m.p(fn(b, d), mat, *c, sh=.35)
def vetev(m, a, b, r0, r1, c=(K1, K2), ohyb=.15, seg=6, mat="kura"):
    a, b = Vector(a), Vector(b); m.p(tube(curve([a, a.lerp(b, .5)-Vector((0, 0, ohyb)), b], 3), [lerp(r0, r1, t) for t in np.linspace(0, 1, 7)], seg), mat, *c, sh=.15)
def jazyk(L, W, ohyb=.3, n=3, tl=.05, zub=0.):
    """Úsporný chundelatý jazyk větve (smrk) podél +X, tupá špička."""
    bm = bmesh.new(); T = []
    for i in range(n+1):
        t = i/n; w = W/2*(.55+.75*math.sin(pi*min(1, t*.85+.05)))*(1 if i < n else .30)*(1+(zub if i % 2 else -zub)); z = -ohyb*L*t*t; T.append([bm.verts.new((L*t, -w, z-W*.22)), bm.verts.new((L*t, 0, z+tl)), bm.verts.new((L*t, w, z-W*.22))])
    for A, C in zip(T, T[1:]):
        for j in range(2): bm.faces.new([A[j], C[j], C[j+1], A[j+1]])
        bm.faces.new([A[2], C[2], C[0], A[0]])
    bm.faces.new(T[-1]); return bm
def kvitko(m, p, r, c, stred="#ffd23c", n=5, sklon=(0, 0, 0), h0=0, mat="listi.trs", sc="#3f8f34"):
    """Květ: miska z n okvětních lístků na stopce."""
    p = Vector(p); bm = bmesh.new(); k = 3*n; e = Euler(sklon).to_matrix(); q = [p+e @ P(r*(.50 if i % 3 == 0 else 1), TAU/n*(i//3+(0, .28, .72)[i % 3]), r*(.08 if i % 3 == 0 else .22)) for i in range(k)]; a = bm.verts.new(p+e @ Vector((0, 0, -.02))); b = bm.verts.new(p+e @ Vector((0, 0, -.05)))
    V = [bm.verts.new(x) for x in q]; V2 = [bm.verts.new(x) for x in q]
    for i in range(k): bm.faces.new([a, V[i], V[(i+1) % k]]); bm.faces.new([b, V2[(i+1) % k], V2[i]])
    m.p(bm, mat, sh=0, nrm=up(.85), ao=.3, shade=lambda co, no: mix(lin(c), lin("#ffffff"), .30*(1-min(1, (co-p).length/r)))[:3])
    m.p(lathe([(r*.32, -.02), (0, r*.22)], 5, p), mat, stred, sh=0, nrm=up(.7), ao=0)
    m.p(tube([(p.x*.7, p.y*.7, h0-.02), p-Vector((0, 0, .03))], [.018, .013], 3, False), mat, sc, "#7fc04a", sh=0, nrm=up(.8), ao=.3)
def trava(m, n, R, h, w=.055, seed=0, c=("#5fa43c", "#c0ee68"), mat="listi.trs", sklon=.4, seg=2, loc=(0, 0, 0)):
    m.p(move(stebla(n, R, h, w, seed, seg, sklon), loc), mat, *c, sh=0, nrm=up(.88), ao=.5, zr=(loc[2], loc[2]+h))
def mech(m, body, r=.12, c=("#4f9a3a", "#a4d850")): m.p(merge(*[ball((r, r*.85, r*.42), p, 1) for p in body]), "listi", *c, sh=.1)
# ---------- LES ----------
def strom_kulaty():
    m = Model(); kmen(m, [(0, 0, -.1), (.10, 0, .6), (-.05, .05, 1.3), (.08, 0, 2.1)], [.27, .21, .19, .15], seed=1)
    vetev(m, (0, 0, 1.2), (-.75, -.1, 2.1), .11, .06); vetev(m, (.02, 0, 1.4), (.7, .2, 2.2), .10, .05); vetev(m, (0, .05, 1.35), (.05, -.6, 2.05), .09, .05)
    koruna(m, [((-.75, 0, 2.35), .78), ((.78, .15, 2.45), .80), ((.02, -.55, 2.3), .72), ((0, .62, 2.55), .80), ((-.30, .05, 3.15), .80), ((.42, -.1, 3.25), .70), ((.02, .05, 3.75), .52)], seed=3); m.hotovo(ao=.6, dosah=.9)
def strom_kulaty_2():
    m = Model(); kmen(m, [(0, 0, -.1), (-.18, 0, .8), (.10, .02, 1.7), (.30, 0, 2.6), (.15, 0, 3.4)], [.26, .19, .17, .14, .09], koreny=4, seed=5)
    vetev(m, (.05, 0, 1.7), (-.70, -.15, 2.3), .10, .05); vetev(m, (.22, 0, 2.3), (.95, .1, 2.9), .09, .05)
    koruna(m, [((-.85, -.15, 2.55), (.62, .6, .46)), ((1.05, .1, 3.1), (.66, .62, .48)), ((.10, -.25, 3.35), (.78, .72, .55)), ((.25, .35, 3.9), (.72, .7, .55)), ((.12, 0, 4.45), (.46, .46, .42))], c=("#3d7f36", "#86bf3f", "#d4e85e"), seed=8, lst=66); m.hotovo(ao=.6, dosah=.9)
def strom_jablon():
    m = Model(); kmen(m, [(0, 0, -.1), (.12, 0, .5), (-.02, 0, 1.0), (0, 0, 1.5)], [.28, .23, .20, .15], seed=2)
    for a in (.3, 2.3, 4.4): vetev(m, (0, 0, 1.05), P(.72, a, 1.75), .12, .06)
    def jab(o, q): m.p(ball((.13, .13, .125), o, 1), "hladka.vitr", "#c4182c", "#ff6a50", sh=.1, ao=.3)
    koruna(m, [((-.72, .1, 1.95), .70), ((.74, .1, 2.0), .72), ((0, -.62, 1.95), .70), ((.0, .60, 2.2), .74), ((0, 0, 2.6), .82)], seed=5, lst=66, plod=(24, jab), c=("#2f7a3c", "#5aae46", "#9cd95c"))
    for a, r in ((-1.9, .8), (-.6, .7), (.9, .85)): m.p(ball((.12, .12, .115), P(r, a, .10), 1), "hladka", "#c4182c", "#ff6a50")
    m.hotovo(ao=.6, dosah=.9)
def smrk(m, H, R, pater, c, seed=0, snih=None, krivost=.12, n0=9):
    q = rnd(seed); osa = lambda z: Vector((krivost*math.sin(z*1.3+seed), krivost*.6*math.cos(z*1.1)-krivost*.6, z)); kmen(m, [osa(-.1), osa(H*.2), osa(H*.45)], [.24, .17, .12], koreny=5, seed=seed, n=3); SN = []
    for k in range(pater):
        t = k/(pater-1); z = lerp(.75, H*.80, t**.92); r = R*(1-.80*t**.9); n = max(5, round(n0*(1-.42*t))); h = H/pater*1.25; o = osa(z); O = Vector((o.x, o.y, 0))
        m.p(lathe([(r*.60, z-.02), (r*.52, z+h*.25), (r*.16, z+h*.95), (0, z+h*1.05)], n+3, O), "listi.vitr", c[0], c[1], sh=.1, nrm=od(o+Vector((0, 0, -.2)), .6, .3))
        for i in range(n):
            a = TAU*i/n+k*.35+q.uniform(-.12, .12); L = r*q.uniform(.88, 1.10); W = TAU*r/n*1.35; b = move(jazyk(L*.92, W, .30, 3, .05, .07), P(r*.10, a, z+h*.42)+O, (0, .60-.10*t, a))
            def sh(co, no, o=o, r=r, z=z, h=h):
                e = min(1, ((co-o).xy.length/r)); w = max(0, min(1, e*.98+(co.z-z)/h*.25-.06+.14*noise.noise(co*3))); return mix(lin(c[0]), lin(c[1]), w*1.6)[:3] if w < .62 else mix(lin(c[1]), lin(c[2]), (w-.62)/.38)[:3]
            m.p(b, "listi.vitr", shade=sh, sh=0, nrm=od(o+Vector((0, 0, -.25)), .55, .35), ao=.9, cn=.05, var=.05)
            if snih: SN.append(move(fn(ball((.42*L, W*.40, .075), (L*.52, 0, .03), 1), lambda v, L=L: Vector((v.x, v.y, v.z-.30*L*.92*(v.x/(L*.92))**2))), P(r*.10, a, z+h*.42+.035)+O, (0, .60-.10*t, a)))
    top = Vector((osa(H*.80).x, osa(H*.80).y, H*.80+H/pater*1.22))
    if snih: m.p(merge(*SN), "snih.vitr", SN1, SN2, sh=.1, nrm=up(.45), cn=0); m.p(lathe([(.18, -.30), (.13, -.05), (.05, .10), (0, .14)], 7, top), "snih.vitr", SN1, SN2, sh=0)
def strom_smrk(): m = Model(); smrk(m, 4.3, 1.42, 5, ("#1f5f4a", "#3a8f56", "#86c65a"), 1); m.hotovo(ao=.6, dosah=.7)
def strom_smrk_2(): m = Model(); smrk(m, 3.0, 1.20, 4, ("#2a6a44", "#4fa050", "#a4d65a"), 5, krivost=.2, n0=8); m.hotovo(ao=.6, dosah=.7)
def muchomurka(m, h, R, p=(0, 0, 0), naklon=.1, c=("#b81c34", "#ff5a4a"), tecky="#fff6e2", seed=0, mat="hladka", tm=None, seg=18, nt=8, noha=("#e8cba6", "#fff6e2"), a=0., ts=.12):
    p = Vector(p); d = P(naklon*h, a, 0); r = R*.30; m.p(tube([p+Vector((0, 0, -.04)), p+d*.15+Vector((0, 0, h*.3)), p+d*.55+Vector((0, 0, h*.62)), p+d+Vector((0, 0, h*.86))], [r*1.35, r*1.0, r*.82, r*.8], max(6, seg//2)), "hladka", *noha, sh=.2)
    b = move(lathe([(r*.9, h*.72), (R*.90, h*.70), (R, h*.735), (R*.97, h*.80), (R*.80, h*.90), (R*.50, h*.975), (R*.2, h), (0, h*1.005)], seg), (0, 0, -h*.8)); o = p+d+Vector((0, 0, h*.8)); q = rnd(seed); rot = (-naklon*1.6*math.sin(a), naklon*1.6*math.cos(a), 0)
    m.p(move(b, o, rot), mat, shade=lambda co, no: mix(lin(noha[0]), lin(noha[1]), .4)[:3] if no.z < -.5 else mix(lin(c[0]), lin(c[1]), min(1, max(0, (co.z-o.z+h*.1)/(h*.3))))[:3], sh=0); E_ = Euler(rot).to_matrix(); T_ = []
    if h > .3: m.p(lathe([(r*.85, h*.60), (r*1.55, h*.52), (r*1.4, h*.545), (r*.85, h*.66)], max(6, seg//2), p+d*.6), "hladka", *noha, sh=0)
    for i in range(nt):
        rr = 0 if i == 0 else (R*.50 if i <= nt*.4 else R*.80); aa = i*2.4+q.uniform(-.2, .2); z = np.interp(rr, (0, R*.2, R*.5, R*.8, R*.97), (h*.205, h*.2, h*.175, h*.10, 0)); nn = E_ @ (P(1, aa, .35+1.3*(1-rr/R)).normalized() if i else Vector((0, 0, 1))); w = R*ts*q.uniform(.75, 1.2)*(1.35 if i == 0 else 1); T_.append(smer(ball((w, w, w*.4), sub=1), nn, o+E_ @ P(rr, aa, z)))
    if T_: m.p(merge(*T_), tm or mat, tecky, sh=0)
def houba_velka():
    m = Model(); muchomurka(m, 2.2, 1.05, naklon=.10, a=-2.2, seed=1, nt=11, seg=24); muchomurka(m, 1.1, .52, (.85, -.35, 0), .14, seed=2, a=-.4, nt=7, seg=16); muchomurka(m, .62, .30, (-.72, -.45, 0), .12, seed=3, a=3.4, nt=5, seg=12)
    trava(m, 10, .6, .4, .07, 1); mech(m, [P(.45, a, 0) for a in (-2.4, -.9, .9)], .18); m.hotovo(ao=.6, dosah=.7)
def ker():
    m = Model(); koruna(m, [((-.45, 0, .42), .52), ((.45, .05, .45), .55), ((0, -.32, .38), .48), ((.02, .30, .62), .55)], seed=11, lst=56, L=.25, W=.18); m.hotovo(ao=.6, dosah=.6)
def ker_maly():
    m = Model()
    def bob(o, q): m.p(ball(.06, o, 1), "hladka.trs", "#c4182c", "#ff6a50", sh=0, ao=.2)
    koruna(m, [((-.18, 0, .20), .27), ((.20, .02, .22), .29), ((.0, -.05, .34), .25)], seed=12, lst=36, L=.17, W=.125, mat="listi.trs", sub=2, plod=(9, bob)); m.hotovo(ao=.5, dosah=.4)
def balvan(m, r, p, seed, c=(S1, S2), sub=2, mat="skala", rezu=10, hl=.84): m.p(kamen(r, p, seed, sub, rezu, hl=hl), mat, *c, sh=.3, var=.05, ang=34)
def skaly(m, c=(S1, S2), mat="skala"):
    balvan(m, (.80, .66, .85), (0, .1, .45), 3, c, 3, mat, 12); balvan(m, (.45, .42, .42), (.75, -.25, .2), 7, c, mat=mat); balvan(m, (.34, .30, .28), (-.62, -.40, .12), 9, c, mat=mat); balvan(m, (.18, .16, .14), (.18, -.72, .05), 4, c, 1, mat)
def skala_1():
    m = Model(); skaly(m); mech(m, [(-.15, .05, 1.17), (.10, .15, 1.20), (.30, -.05, 1.08), (-.40, -.15, .95), (.80, -.25, .56), (-.75, .0, .05)], .22)
    for i, p in enumerate(((.38, -.62, 0), (-.95, -.2, 0), (1.1, .1, 0))): trava(m, 5, .12, .32, seed=i, loc=p)
    m.hotovo(ao=.6, dosah=.6)
def parez():
    m = Model(); f = lambda c: Vector((c.x*(1+.06*math.sin(3*math.atan2(c.y, c.x))), c.y*(1+.06*math.sin(3*math.atan2(c.y, c.x))), c.z+(.05*math.sin(math.atan2(c.y, c.x)*2+1) if c.z > .4 else 0)))
    def koren(c): a = math.atan2(c.y, c.x); g = 1+math.exp(-max(0, c.z)/.2)*(.2+.5*max(0, math.cos(a*5))**1.5); return f(Vector((c.x*g, c.y*g, c.z)))
    m.p(fn(lathe([(.50, -.05), (.48, .12), (.44, .32), (.45, .55), (.43, .60)], 25), koren), "kura", K1, K2, sh=.35); m.p(fn(lathe([(.44, .585), (.40, .625), (.36, .60), (0, .605)], 25), f), "hladka", "#e0b070", "#f6d9a0", sh=0)
    for r in (.30, .19, .09): m.p(fn(tube([P(r, a, .605) for a in np.linspace(0, TAU, 14)], .011, 3, False), f), "hladka", "#b57a40", sh=0)
    vetev(m, (.38, .05, .35), (.72, .10, .62), .08, .05, seg=6); m.p(ball((.05, .05, .05), (.72, .10, .62), 1), "hladka", "#f6d9a0", sh=0); m.p(move(list_tvar(.24, .16, .02, 3), (.70, .1, .62), (0, -.7, .4)), "listi", G2, G3, sh=0)
    muchomurka(m, .42, .20, (-.42, -.42, 0), .15, a=-2, nt=5, seg=10, seed=1); muchomurka(m, .28, .13, (-.18, -.60, 0), .1, a=-1, nt=4, seg=8, seed=2); mech(m, [P(.42, a, .57) for a in (-.6, -.2, 2.6)]+[P(.75, 1.2, .04)], .14)
    trava(m, 8, .75, .3, .06, 3); m.hotovo(ao=.6, dosah=.5)
def trs_travy(): m = Model(); trava(m, 13, .22, .36, .07, 1, sklon=.5); m.hotovo(ao=.25, dosah=.3)
def trs_jetel():
    m = Model(); q = rnd(2)
    for i in range(6):
        p = P(.20*math.sqrt((i+.3)/6), i*2.4, q.uniform(.12, .20)); bm = bmesh.new()
        for j in range(3): listek(bm, p, P(1, j*TAU/3+i, .15).normalized(), Vector((0, 0, 1)), .13, .135)
        m.p(bm, "listi.trs", "#3f9438", "#8fd257", sh=0, nrm=up(.9), zr=(.1, .22)); m.p(tube([(p.x*.8, p.y*.8, -.02), p], .012, 3, False), "listi.trs", "#4f9a3a", sh=0, nrm=up(.8))
    for p in ((.05, -.10, .24), (-.12, .08, .22)): m.p(lathe([(.02, -.04), (.055, -.01), (.05, .03), (0, .055)], 6, p), "listi.trs", "#e078b0", "#ffd6ea", sh=0, nrm=up(.6)); m.p(tube([(p[0], p[1], -.02), p], .012, 3, False), "listi.trs", "#4f9a3a", sh=0, nrm=up(.8))
    m.hotovo(ao=.3, dosah=.25)
def kytky(barvy, seed, n=5):
    m = Model(); q = rnd(seed); trava(m, 4, .16, .24, .055, seed)
    for i in range(n): c = barvy[i % len(barvy)]; kvitko(m, P(.25*math.sqrt((i+.4)/n), i*2.4+seed, q.uniform(.24, .40)), q.uniform(.095, .125), c, "#ffd23c" if c != "#ffcf3a" else "#c9742a", 5, (.35*q.uniform(-.6, 1), .3*q.uniform(-1, 1), q.uniform(0, 3)))
    m.hotovo(ao=.3, dosah=.25)
def trs_kytky(): kytky(("#ff6a7a", "#ffcf3a", "#fff4f0", "#ff9ac0"), 1)
def trs_kytky_2(): kytky(("#5a8ff0", "#fff4f0", "#a878ea", "#7ab4ff"), 4)
def kapradi():
    m = Model(); q = rnd(3); bm = bmesh.new()
    for i in range(10):
        a = i*TAU/10+q.uniform(-.15, .15); L = q.uniform(.52, .70); n = 5; d = P(1, a); s = P(1, a+pi/2)
        for sd in (0, 1):
            rows = []
            for k in range(n+1): t = k/n; w = .085*math.sin(pi*min(1, t*.8+.18))*(1.25 if k % 2 else .55) if k < n else .012; c = d*L*(t*.95)+Vector((0, 0, .02+L*(1.45*t-1.1*t*t))); rows.append([bm.verts.new(c-s*w-Vector((0, 0, w*.35))), bm.verts.new(c), bm.verts.new(c+s*w-Vector((0, 0, w*.35)))])
            for A, B in zip(rows, rows[1:]):
                for j in range(2): f = [A[j], B[j], B[j+1], A[j+1]]; bm.faces.new(f if not sd else f[::-1])
    m.p(bm, "listi.trs", "#2f7f3c", "#8fce50", sh=0, nrm=up(.8), ao=.7); m.hotovo(ao=.5, dosah=.3)
def houby_male():
    m = Model(); muchomurka(m, .34, .17, (0, 0, 0), .1, seed=1, nt=5, seg=10, a=-2); muchomurka(m, .24, .12, (.19, -.10, 0), .15, seed=2, nt=4, seg=9, a=-.5); muchomurka(m, .17, .09, (-.15, -.14, 0), .15, seed=3, nt=3, seg=8, a=3.6); trava(m, 5, .2, .2, .05, 2); m.hotovo(ao=.5, dosah=.3)
def kaminky():
    m = Model()
    for i, (x, y, r) in enumerate(((0, 0, .13), (.17, -.08, .08), (-.14, -.10, .07), (.06, .16, .06))): m.p(kamen((r*1.15, r, r*.75), (x, y, r*.35), i+2, 2, 6), "hladka", S1, "#ddd4de", sh=.2, var=.08)
    m.hotovo(ao=.5, dosah=.2)
# ---------- MLÝN ----------
def vrby(m, H, chuch, seed, c=("#3f7f46", "#86b848", "#cfe070"), kap=11):
    q = rnd(seed); koruna(m, chuch, c, lst=26, seed=seed, L=.30, W=.13); LI = []; zmin = .55
    for i, (p, r) in enumerate(chuch):     # převislé provazce lístků
        for j in range(kap):
            a = TAU*j/kap+i*.7+q.uniform(-.15, .15); o = Vector(p)+P(r*.93, a, -r*.05); vent = o.xy.length
            if any(k != i and (o.xy-Vector(pp).xy).length < rr*.8 for k, (pp, rr) in enumerate(chuch)): continue
            z1 = max(zmin, o.z-q.uniform(.9, 1.7)); n = 4; bm = bmesh.new(); d = P(1, a); s = P(1, a+pi/2); w = q.uniform(.11, .16); rows = []
            for k in range(n+1): t = k/n; ww = w*(.7+.5*math.sin(pi*t))*(1.25 if k % 2 else .8) if k < n else .015; cc = o+d*.16*math.sin(t*1.9)+Vector((0, 0, (z1-o.z)*t)); rows.append([bm.verts.new(cc-s*ww), bm.verts.new(cc+d*.05), bm.verts.new(cc+s*ww), bm.verts.new(cc-d*.03)])
            for A, B in zip(rows, rows[1:]):
                for h in range(4): bm.faces.new([A[h], B[h], B[(h+1) % 4], A[(h+1) % 4]])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); m.p(bm, "listi.vitr", c[1], c[2] if j % 2 else c[1], sh=.22, var=.10, nrm=od((p[0]*.5, p[1]*.5, o.z-.8), .8, .35), ao=.6)
def vrba():
    m = Model(); kmen(m, [(0, 0, -.1), (-.22, 0, .6), (.02, 0, 1.25), (.10, 0, 2.0), (.0, 0, 2.6)], [.38, .29, .25, .19, .12], koreny=5, seed=4)
    m.p(ball((.10, .05, .15), (-.10, -.27, .95), 1), "hladka", "#3a2030", sh=0); vetev(m, (.05, 0, 1.5), (-.85, -.1, 2.35), .15, .06); vetev(m, (.08, 0, 1.6), (.9, .15, 2.4), .14, .06)
    vrby(m, 3.6, [((-.85, -.1, 2.55), .74), ((.90, .10, 2.6), .76), ((.05, -.45, 2.75), .72), ((.0, .55, 2.8), .74), ((.05, .05, 3.25), .72)], 6); m.hotovo(ao=.55, dosah=.8)
def vrba_2():
    m = Model(); kmen(m, [(0, 0, -.1), (.25, 0, .5), (.55, 0, 1.1), (.45, 0, 1.8), (.15, 0, 2.3)], [.33, .26, .22, .17, .10], koreny=4, seed=7); vetev(m, (.52, 0, 1.3), (1.1, .1, 1.95), .12, .05)
    vrby(m, 3.0, [((-.35, -.1, 2.25), .66), ((.35, .30, 2.55), .70), ((1.0, .0, 2.2), .62), ((.35, -.40, 2.35), .60)], 9, ("#4a8a4a", "#94bf4c", "#dbe87a"), 11); m.hotovo(ao=.55, dosah=.8)
def rakosi():
    m = Model(); q = rnd(3); m.p(stebla(9, .24, .95, .06, 4, 2, .30), "listi.trs", "#5a9c4c", "#cdea78", sh=0, nrm=up(.7), ao=.5)
    for i in range(3): a = i*2.1+.4; p = P(.12, a, 0); h = q.uniform(.85, 1.1); t = p+P(.06, a, h); m.p(tube([p, t], [.018, .012], 3, False), "listi.trs", "#7aa850", "#c8d870", sh=0, nrm=up(.6)); m.p(lathe([(.015, -.13), (.052, -.10), (.052, .08), (.012, .11), (0, .20)], 6, t-Vector((0, 0, .05))), "listi.trs", "#6a3a22", "#a8683a", sh=.1, nrm=up(.3))
    m.hotovo(ao=.4, dosah=.3)
# ---------- JESKYNĚ ----------
def krapniky(m, L, c=("#7868a8", "#ecdcff"), seed=0):
    for i, (x, y, h, r) in enumerate(L):
        n = 7; q = rnd(seed+i); pr = [(r*1.25, -.1), (r*1.15, .04*h)]
        for k in range(1, n): t = k/n; rr = r*(1-t)**.75; pr += [(rr*1.10, h*(t-.03)), (rr*.86, h*(t+.02))]
        pr.append((0, h)); s = q.uniform(0, 6); m.p(fn(lathe(pr, 10), lambda c: Vector((x+c.x*(1+.10*math.sin(3*math.atan2(c.y, c.x)+s))+.05*h*math.sin(c.z*1.6+s), y+c.y*(1+.10*math.sin(3*math.atan2(c.y, c.x)+s)), c.z))), "skala", *c, sh=.3, var=.05)
def krapnik():
    m = Model(); krapniky(m, [(0, 0, 2.6, .46), (.62, -.15, 1.5, .30), (-.52, -.22, 1.05, .27), (.15, .55, 1.8, .33), (.30, -.55, .55, .20)], seed=2); balvan(m, (.35, .3, .22), (-.85, .15, .08), 5, ("#7868a8", "#c8b8e8")); m.hotovo(ao=.6, dosah=.6)
def drahokam(m, h, r, p, d, c, seed=0, mat="hladka.svit", seg=6):
    q = rnd(seed); b = lathe([(r*.70, -.1*h), (r, h*.60), (r*.92, h*.68), (0, h)], seg); b = fn(b, lambda v: Vector((v.x+(.12*r if v.z > h*.9 else 0), v.y, v.z)))
    m.p(smer(b, d, p), mat, shade=lambda co, no: mix(mix(lin(c[0]), lin(c[1]), max(0, min(1, (co.z-p[2])/h))), lin(c[2]), max(0, no.dot(Vector((-.4, -.5, .76))))**2*.55)[:3], ang=18, sh=0, ao=.8, cn=0)
KR = {"r": ("#7a2a8c", "#d85ac8", "#ffc4f0"), "m": ("#1c4a9a", "#3aa8e0", "#c0f4ff"), "z": ("#1c6a5a", "#4ac88a", "#d0ffd8")}
def krystaly(m, L, seed=0):
    for i, (x, y, h, r, nx, ny, k) in enumerate(L): drahokam(m, h, r, (x, y, 0), (nx, ny, 1), KR[k], seed+i)
def krystal_velky():
    m = Model(); krystaly(m, [(0, 0, 2.3, .38, .06, .0, "m"), (.42, -.12, 1.5, .27, .42, -.15, "m"), (-.40, -.10, 1.6, .28, -.40, -.1, "r"), (.05, .40, 1.8, .30, .1, .35, "m"), (.12, -.42, 1.0, .20, .15, -.55, "r"), (-.62, .2, .85, .17, -.8, .2, "r"), (.72, .22, .8, .17, .8, .25, "m")])
    for i in range(6): a = i*1.05; balvan(m, (.30, .26, .20), P(.62, a, .05), i+3, ("#7868a8", "#c8b8e8"), 1)
    m.hotovo(ao=.5, dosah=.6)
def krystal_maly():
    m = Model(); krystaly(m, [(0, 0, .55, .10, .1, 0, "r"), (.11, -.04, .36, .075, .5, -.2, "m"), (-.10, -.03, .38, .075, -.45, -.2, "r"), (.02, .10, .42, .08, 0, .4, "m")]); m.p(merge(*[kamen(.09, P(.15, a, .01), i, 1, 5) for i, a in enumerate((.6, 2.6, 4.6))]), "hladka", "#7868a8", "#c8b8e8"); m.hotovo(ao=.4, dosah=.3)
SV = dict(c=("#1a7a9a", "#5ae0d8"), tecky="#e8fff0", mat="hladka.svit", noha=("#8a80b8", "#d8d0f0"))
def houba_svitici():
    m = Model(); muchomurka(m, 1.8, .82, naklon=.12, a=-2.2, seed=4, nt=11, seg=22, **SV); muchomurka(m, 1.05, .50, (.62, -.32, 0), .18, seed=5, a=-.5, nt=7, seg=16, **SV); muchomurka(m, .60, .28, (-.55, -.42, 0), .15, seed=6, a=3.5, nt=5, seg=12, **{**SV, "c": ("#8a3aa8", "#f080e0")}); mech(m, [P(.4, a, 0) for a in (-1.5, .5, 2.5)], .2, ("#3a5a7a", "#6a9ab0")); m.hotovo(ao=.5, dosah=.6)
def houby_svitici_male():
    m = Model(); muchomurka(m, .34, .15, (0, 0, 0), .1, seed=1, nt=4, seg=9, a=-2, **SV); muchomurka(m, .24, .11, (.17, -.10, 0), .15, seed=2, nt=3, seg=8, a=-.5, **SV); muchomurka(m, .18, .09, (-.14, -.12, 0), .15, seed=3, nt=3, seg=8, a=3.6, **{**SV, "c": ("#8a3aa8", "#f080e0")}); m.hotovo(ao=.4, dosah=.3)
# ---------- LED ----------
CS = ("#2f6a78", "#4f9a98", "#9accc0")
def smrk_snih(): m = Model(); smrk(m, 4.1, 1.35, 5, CS, 3, snih=1); mech(m, [P(.4, a, .02) for a in (0, 2, 4)], .34, (SN1, SN2)); m.hotovo(ao=.55, dosah=.7)
def smrk_snih_2(): m = Model(); smrk(m, 2.7, 1.12, 4, ("#3a7a80", "#62aaa4", "#b0dccc"), 6, snih=1, krivost=.18, n0=8); mech(m, [P(.35, a, .02) for a in (1, 3, 5)], .32, (SN1, SN2)); m.hotovo(ao=.55, dosah=.7)
def snehove(m, body): m.p(merge(*[ball(r, p, 2 if max(r) > .18 else 1) for p, r in body]), "snih", SN1, SN2, sh=.12)
def hroty(m, L, seed=0):
    for i, (x, y, h, r, nx, ny) in enumerate(L):
        q = rnd(seed+i); m.p(smer(fn(lathe([(r*.9, -.1*h), (r, .1*h), (r*.80, h*.35), (r*.86, h*.42), (r*.50, h*.70), (r*.54, h*.75), (0, h)], 7), lambda c: Vector((c.x+.06*h*(c.z/h)**2, c.y, c.z))), (nx, ny, 1), (x, y, 0)), "led", "#5fa8e0", "#f4fcff", ang=30, sh=.1, var=.04)
def rampouch_velky():
    m = Model(); hroty(m, [(0, 0, 2.6, .36, .05, 0), (.45, -.1, 1.7, .26, .3, -.1), (-.42, -.08, 1.45, .25, -.32, -.05), (.08, .42, 1.9, .28, 0, .22), (.12, -.42, .9, .19, .1, -.35)], 1); snehove(m, [(P(.5, a, .02), (.38, .32, .16)) for a in (.3, 1.6, 2.9, 4.1, 5.4)]); m.hotovo(ao=.45, dosah=.5)
def rampouch_maly():
    m = Model(); hroty(m, [(0, 0, .8, .12, .05, 0), (.15, -.04, .5, .09, .35, -.1), (-.14, -.03, .55, .09, -.3, -.1), (.02, .13, .6, .09, 0, .3)], 5); snehove(m, [(P(.15, a, .01), (.17, .15, .08)) for a in (.3, 2.4, 4.4)]); m.hotovo(ao=.4, dosah=.3)
def skala_snih():
    m = Model(); skaly(m, ("#6a88c4", "#bcd4fa")); snehove(m, [((0, .1, 1.18), (.55, .46, .16)), ((.30, .0, 1.05), (.34, .32, .13)), ((-.38, .1, 1.03), (.30, .32, .13)), ((.78, -.24, .56), (.33, .30, .12)), ((-.63, -.40, .36), (.24, .2, .09)), ((-.2, -.75, .0), (.4, .25, .12)), ((.9, .3, .0), (.4, .35, .14))]); m.hotovo(ao=.5, dosah=.6)
def strom_holy():
    m = Model(); c = ("#4a4260", "#8c80a4"); kmen(m, [(0, 0, -.1), (.16, 0, .8), (-.08, 0, 1.6), (.10, 0, 2.4), (.35, 0, 3.1)], [.28, .20, .16, .11, .04], c, seed=3); SN = []
    for a, z, L, up_ in ((3.3, 1.3, 1.1, .75), (.2, 1.6, 1.2, .7), (4.9, 1.9, .8, .6), (1.8, 2.1, .8, .7), (3.0, 2.4, .7, .6)):
        o = Vector((.02, 0, z)); e = o+P(L, a, L*up_); vetev(m, o, e, .10, .035, c, .12); k = o.lerp(e, .62)-Vector((0, 0, .06)); vetev(m, k, k+P(L*.45, a+.8, L*.5), .055, .02, c, .03, 5); vetev(m, o.lerp(e, .35)-Vector((0, 0, .1)), o.lerp(e, .35)+P(L*.35, a-.9, L*.45), .055, .02, c, .03, 5); SN += [(o.lerp(e, t)+Vector((0, 0, .02-.35*t*(1-t)*.4)), (.20, .17, .07)) for t in (.35, .6, .85)]
    snehove(m, SN+[(P(.35, a, .0), (.32, .28, .14)) for a in (0, 2, 4)]); m.p(ball((.10, .05, .13), (.02, -.20, 1.15), 1), "hladka", "#241a34", sh=0); m.hotovo(ao=.5, dosah=.5)
def ker_snih():
    m = Model(); koruna(m, [((-.18, 0, .20), .28), ((.20, .02, .22), .30), ((.0, -.05, .34), .25)], CS, lst=30, L=.17, W=.12, seed=3, mat="listi.trs", sub=2); snehove(m, [((-.20, 0, .40), (.20, .18, .09)), ((.21, .02, .43), (.22, .20, .10)), ((0, -.05, .56), (.18, .17, .08))]); m.p(merge(*[ball(.045, p, 1) for p in ((-.35, -.2, .25), (-.1, -.28, .33), (.15, -.29, .22), (.38, -.18, .28), (.05, -.27, .48))]), "hladka", "#c4182c", "#ff6a60", sh=0); m.hotovo(ao=.45, dosah=.35)
def zaveje():
    m = Model(); m.p(merge(ball((.46, .30, .13), (0, 0, .0), 2), ball((.28, .20, .10), (.30, .14, 0), 1), ball((.22, .17, .07), (-.32, -.12, 0), 1)), "snih", SN1, SN2, sh=.08); m.hotovo(ao=.3, dosah=.2)
# ---------- ZÁMEK ----------
Z1, Z2 = "#6f6594", "#c4b6da"
def vezicka():
    m = Model(); m.p(lathe([(.62, -.1), (.60, .10), (.50, .22), (.46, 1.9), (.50, 2.1), (.66, 2.3), (.68, 2.45), (.62, 2.5)], 14), "cihla", Z1, Z2, sh=.35)
    for i in range(7): m.p(move(polstar((.17, .22, .22), (.60, 0, 2.58), .04, 3), rot=(0, 0, TAU*i/7)), "hladka", Z1, Z2)
    m.p(fn(lathe([(.62, 2.48), (.70, 2.50), (.52, 2.85), (.32, 3.35), (.13, 3.95), (0, 4.35)], 14), lambda c: Vector((c.x+.10*max(0, c.z-2.6)**1.6*.35, c.y, c.z))), "tasky", "#3f2f7a", "#8a62c8", sh=.2); m.p(ball(.08, (.32, 0, 4.36), 1), "kov", "#e0a024", "#ffe07a")
    for a in (-pi/2, .5): m.p(move(fn(ball((.06, .16, .26), (.46, 0, 1.45), 2), lambda c: c), rot=(0, 0, a)), "hladka.svit", "#e09030", "#ffd870", sh=0); m.p(move(tube([(.49, -.17, 1.2), (.50, -.18, 1.5), (.50, 0, 1.76), (.50, .18, 1.5), (.49, .17, 1.2), (.49, -.17, 1.2)], .035, 5, False), rot=(0, 0, a)), "hladka", Z1, Z2)
    m.p(merge(*[tube(curve([P(.66, a, 2.36), P(.70, a, 2.1), P(.55, a, 1.7+.1*i)], 3), [.07, .07, .06, .05, .05, .06, .07], 6) for i, a in enumerate((-1.1, -.2, 2.2, 4.0))]), "hladka", IN1, IN2, sh=0); m.hotovo(ao=.55, dosah=.6)
def sloup():
    m = Model(); m.p(polstar((.86, .86, .22), (0, 0, .11), .06, 3, .01), "hladka", Z1, Z2); m.p(lathe([(.40, .22), (.42, .30), (.36, .36), (.31, .42)], 16), "hladka", Z1, Z2)
    b = lathe([(.30, .40), (.29, 1.2), (.275, 2.0), (.27, 2.5)], 24); m.p(fn(b, lambda c: Vector((c.x*(1+.06*math.cos(8*math.atan2(c.y, c.x))), c.y*(1+.06*math.cos(8*math.atan2(c.y, c.x))), c.z))), "hladka", "#8a7cae", "#dccfe8", sh=.3)
    m.p(lathe([(.28, 2.48), (.34, 2.54), (.30, 2.62), (.42, 2.78), (.44, 2.84)], 16), "hladka", Z1, Z2); m.p(polstar((.92, .92, .16), (0, 0, 2.92), .05, 3), "hladka", "#a496c4", "#e6dcee"); m.p(tube([(.33*math.cos(t*13), .33*math.sin(t*13), .5+t*2.0) for t in np.linspace(0, 1, 36)], .035, 4), "kov", "#c08a2c", "#ffd95e")
    m.p(merge(ball((.35, .3, .08), (.1, -.05, 3.0), 1), *[tube([P(.44, a, 3.0), P(.50, a, 2.9), P(.49, a, 2.6-.15*i)], [.06, .07, .05], 5) for i, a in enumerate((-1.8, -.9, .4))]), "hladka", IN1, IN2, sh=0); m.hotovo(ao=.55, dosah=.5)
KN = [("#a8283c", "#e0485a"), ("#2a5aa8", "#5a94e0"), ("#3a7a44", "#6ab860"), ("#b87a1c", "#f0b850"), ("#6a3a94", "#a470d0"), ("#1f7a80", "#4ab8b4")]
def regal_knih():
    m = Model(); q = rnd(5); W, D, H = 1.9, .5, 2.7; c = ("#6a3a34", "#a86a50")
    for s in (-1, 1): m.p(lat((.12, D, H), (s*W/2, 0, H/2), .03), "drevo", *c); m.p(lathe([(.09, H), (.11, H+.06), (.06, H+.14), (.09, H+.22), (0, H+.32)], 9, (s*W/2, 0, 0)), "kov", "#c08a2c", "#ffd95e")
    m.p(box((W, .06, H-.1), (0, D/2-.04, H/2), 0), "hladka", "#4a2838"); Z = [.10, .74, 1.38, 2.02, 2.66]
    for z in Z: m.p(lat((W+.05, D+.04, .10), (0, 0, z), .025), "hladka", *c)
    m.p(flat_shape([(-1.0, 2.7), (1.0, 2.7), (.85, 2.85), (.4, 2.92), (0, 3.12), (-.4, 2.92), (-.85, 2.85)], .3, .03), "hladka", *c); m.p(move(hvezda(.11, .055, 5, .05, .01), (0, -.17, 2.88)), "kov", "#c08a2c", "#ffd95e")
    for z in Z[:-1]:
        x = -W/2+.09
        while x < W/2-.2:
            w = q.uniform(.075, .15); h = q.uniform(.36, .52); k = KN[q.randrange(6)]
            if q.random() < .10: x += .12; continue
            b = lat((w*.94, .34, h), (0, 0, h/2), .02); tl = q.choice((0, 0, 0, .12)); m.p(move(b, (x+w/2+tl*h*.4, -.03, z+.05), (0, tl, 0)), "hladka", *k, var=.08); m.p(move(box((w*.98, .02, .03), (0, -.175, h*.72), 0), (x+w/2+tl*h*.4, -.03, z+.05), (0, tl, 0)), "hladka", "#ffe07a", sh=0); x += w+tl*h*.8+.004
    m.p(merge(*[tube([(x, -.28, z), (x, -.31, z-.08), (x, -.30, z-l)], [.05, .055, .045], 5) for x, z, l in ((.55, 2.06, .5), (.68, 2.06, .28), (-.6, .78, .35))]), "hladka", IN1, IN2, sh=0); m.hotovo(ao=.6, dosah=.4)
def socha():
    m = Model(); c = ("#8a80a8", "#e0d6ea"); m.p(polstar((.95, .95, .30), (0, 0, .15), .06, 3, .01), "hladka", Z1, Z2); m.p(polstar((.72, .72, .45), (0, 0, .5), .06, 3), "hladka", "#8a7cae", "#d0c4de"); m.p(polstar((.84, .84, .12), (0, 0, .76), .04, 3), "hladka", Z1, Z2)
    # kocour na knize
    kniha(m, (.62, .72, .16), (0, 0, .90), .1, c, hrbet=-1, ozd=False); b = blend([ball((.24, .22, .30), (0, .04, 1.28), 3), ball((.18, .17, .26), (0, -.04, 1.42), 3), ball((.075, .08, .22), (-.10, -.18, 1.15), 2), ball((.075, .08, .22), (.10, -.18, 1.15), 2), ball((.09, .13, .06), (-.10, -.24, 1.02), 2), ball((.09, .13, .06), (.10, -.24, 1.02), 2), ball((.23, .20, .19), (0, -.08, 1.80), 3), lathe([(.09, 0), (.05, .10), (0, .19)], 6, (-.13, -.06, 1.92)), lathe([(.09, 0), (.05, .10), (0, .19)], 6, (.13, -.06, 1.92)), tube(curve([(.12, .2, 1.05), (.34, .22, 1.05), (.42, .1, 1.25), (.34, .05, 1.42)], 4), [.06]*13, 7)], .035, 3, .4); m.p(b, "hladka", *c, sh=.2, ang=180)
    for s in (-1, 1): m.p(ball((.035, .02, .05), (s*.085, -.268, 1.83), 1), "hladka.svit", "#f0b030", "#ffe070", sh=0, ao=0)
    m.p(ball((.035, .025, .025), (0, -.285, 1.755), 1), "hladka", "#5a4a78", sh=0); m.p(merge(ball((.15, .13, .05), (0, -.07, 1.97), 1), tube([(.10, -.2, 1.96), (.15, -.26, 1.88), (.15, -.25, 1.62)], [.04, .045, .035], 5)), "hladka", IN1, IN2, sh=0); m.hotovo(ao=.55, dosah=.5)
def inkoust(m, L, seed, lst, kap, sub=2, mat="listi.vitr"):
    q = rnd(seed)
    def kapka(o, q): m.p(lathe([(0, -.13), (.05, -.10), (.055, -.05), (.02, .02), (0, .05)], 6, o), "hladka."+mat.split(".")[1], IN2, "#b0a0f0", sh=0, ao=.2)
    koruna(m, L, (IN1, IN2, IN3), lst=lst, seed=seed, sub=sub, mat=mat, L=.30, W=.17, plod=(kap, kapka))
def inkoustovy_ker():
    m = Model(); vetev(m, (0, 0, 0), (-.4, 0, .8), .14, .07, (IN1, IN2)); vetev(m, (0, 0, 0), (.45, .1, .9), .14, .07, (IN1, IN2)); inkoust(m, [((-.45, 0, 1.0), .50), ((.48, .08, 1.10), .55), ((0, -.25, .85), .42), ((.05, .15, 1.6), .50)], 4, 38, 16)
    m.p(fn(lathe([(.62, 0), (.60, .025), (0, .035)], 18), lambda c: Vector((c.x*(1+.2*math.sin(math.atan2(c.y, c.x)*4+1)), c.y*(1+.2*math.sin(math.atan2(c.y, c.x)*4+1)), c.z))), "hladka", IN1, IN2, sh=0); m.hotovo(ao=.5, dosah=.6)
def inkoustovy_ker_maly():
    m = Model(); inkoust(m, [((-.16, 0, .26), .24), ((.18, .02, .28), .26), ((.0, -.04, .44), .22)], 7, 18, 7, 1, "listi.trs"); m.p(lathe([(.32, 0), (.30, .02), (0, .025)], 10), "hladka", IN1, IN2, sh=0); m.hotovo(ao=.45, dosah=.35)
def kniha_hromada():
    m = Model(); z = 0; q = rnd(4)
    for i, (W, L, h) in enumerate(((.55, .72, .14), (.48, .62, .12), (.44, .58, .15))): m.p(move(lat((W*.92, L*.95, h*.8), (0, 0, 0), .01), (0, 0, z+h/2), (0, 0, i*.35-.3)), "papir", "#e6d2a4", "#fff6dc", sh=.1); [m.p(move(lat((W, L, .025), (0, 0, sd*(h/2-.012)), .01), (0, 0, z+h/2), (0, 0, i*.35-.3)), "hladka", *KN[(i*2+1) % 6], sh=0) for sd in (-1, 1)]; m.p(move(lat((.035, L, h), (-W/2+.01, 0, 0), .015), (0, 0, z+h/2), (0, 0, i*.35-.3)), "hladka", *KN[(i*2+1) % 6], sh=0); z += h
    b = lat((.40, .55, .11), (0, 0, 0), .02); m.p(move(b, (.40, -.18, .22), (0, .95, .2)), "hladka", *KN[0]); m.p(move(lat((.37, .52, .07), (.03, 0, 0), .01), (.40, -.18, .22), (0, .95, .2)), "papir", "#fff6dc", sh=0); m.hotovo(ao=.5, dosah=.3)
def papirky():
    m = Model(); q = rnd(2)
    for i, (x, y, a) in enumerate(((0, 0, .3), (.24, -.13, 1.4), (-.2, -.16, -.5), (.05, .24, 2.2))):
        bm = bmesh.new(); n = 4; R = [[bm.verts.new((.26*(j/n-.5), .17*s, .015+.05*math.sin(j*1.5+i)+.015*i)) for s in (-1, 1)] for j in range(n+1)]; R2 = [[bm.verts.new(v.co-Vector((0, 0, .008))) for v in r] for r in R]
        for A, B, C, D in zip(R, R[1:], R2, R2[1:]): bm.faces.new([A[0], B[0], B[1], A[1]]); bm.faces.new([C[0], C[1], D[1], D[0]])
        m.p(move(bm, (x, y, 0), (0, 0, a)), "papir.trs", "#e8d8b0", "#fffaf0", sh=0, nrm=up(.8), var=.05)
    m.p(ball((.09, .08, .012), (.05, -.05, .055), 1), "hladka", IN2, sh=0); m.hotovo(ao=.3, dosah=.2)
if __name__ == "__main__":
    P0 = {"listek", "koruna", "kmen", "vetev", "jazyk", "kvitko", "trava", "mech", "smrk", "muchomurka", "balvan", "kytky", "skaly", "vrby", "krapniky", "drahokam", "krystaly", "snehove", "hroty", "inkoust"}
    main({k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and k not in P0})
