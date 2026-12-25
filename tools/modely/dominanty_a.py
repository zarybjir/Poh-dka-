"""Dominanty lesa a mlýna: jeden nezapomenutelný obraz na úroveň. Měřítko 1:1 v metrech, čelo do -Y."""
from prostredi_stavby import *
from prostredi_lib import kniha
def smes(barvy, t):
    """Přechod více barvami, t 0..1."""
    t = min(max(t, 0), .9999)*(len(barvy)-1); i = int(t); return mix(lin(barvy[i]), lin(barvy[i+1]), t-i)[:3]
def vlnky(bm, amp, n, f=0): return fn(bm, lambda c: Vector((c.x, c.y, c.z+amp*math.sin(math.atan2(c.y, c.x)*n+f)*c.xy.length)))
# ---------- 1-2: OBŘÍ MUCHOMŮRKY ----------
def lupeny(m, r0, r1, z0, z1, n=64, hl=.30, u="lupeny"):
    """Svítící lupeny: vějíř od třeně k okraji, dna záhybů žhnou."""
    bm = bmesh.new(); K = 7; V = []; q = rnd(3)
    for i in range(n*2):
        a = pi*i/n; r = []; kr = 1 if i % 4 else .82
        for k in range(K): t = k/(K-1); rr = lerp(r0, r1, t); h = hl*math.sin(pi*min(1, t*.86+.10))*(1 if i % 2 else 0); v = bm.verts.new(P(rr, a, lerp(z0, z1, t**1.25)+.10-h)); r.append(v)
        V.append(r)
    for i in range(n*2):
        for k in range(K-1): j = (i+1) % (n*2); bm.faces.new([V[i][k], V[i][k+1], V[j][k+1], V[j][k]][::-1])
    def bar(c, no):
        t = (c.xy.length-r0)/(r1-r0); zz = lerp(z0, z1, max(0, t)**1.25)+.10; d = min(1, (zz-c.z)/hl*1.2)
        return mix(smes(("#fff2b8", "#ffc648", "#ff8f2a", "#d8481e"), t*.92), smes(("#fffbe6", "#ffeeb0", "#ffd890", "#ffb070"), t), d)
    m.p(bm, "hladka.svit", shade=bar, u=u, sh=0, ao=0, ang=20, cn=0)
def klobouk(m, R, z, v, seed=0, c=("#8e0f2c", "#e0283a", "#ff6a4a"), n=52):
    """Klobouk s bílými bradavkami a roztřepeným závojem na okraji."""
    pr_ = [(R*.985, z-.16), (R*1.02, z-.02), (R*1.02, z+.18), (R*.975, z+.16*v+.2), (R*.88, z+.42*v), (R*.72, z+.68*v), (R*.52, z+.86*v), (R*.28, z+.97*v), (0, z+v)]
    f = lambda c: Vector((c.x, c.y, c.z+.045*math.sin(math.atan2(c.y, c.x)*5+seed)*c.xy.length*.35))
    c_ = c; m.p(fn(lathe(pr_, n, cap=False), f), "hladka", shade=lambda k, no: smes(c_, .05+(k.z-z+.1)/v), sh=0, ao=.4)
    q = rnd(seed+1); xs = [p[0] for p in pr_][::-1]; zs = [p[1] for p in pr_][::-1]
    for i in range(30):
        r = R*math.sqrt((i+.35)/30)*.99; a = i*2.39996+seed+q.uniform(-.12, .12); w = R*q.uniform(.055, .115)*(1.15-.45*r/R); zz = float(np.interp(r, xs, zs)); e = .02*R; no = Vector((-(float(np.interp(r+e, xs, zs))-float(np.interp(r-e, xs, zs)))/(2*e), 0, 1)) if r < R*.96 else Vector((1, 0, .25)); no = Matrix.Rotation(a, 3, "Z") @ no
        b = kamen((w, w*q.uniform(.75, 1.05), w*.42), (0, 0, 0), i+seed*7, 2, 7); m.p(fn(smer(b, no, P(r, a, zz)), f), "hladka", "#e6cdb8", "#fffaf0", sh=.12, ao=.6)
    for i in range(n): # závoj visící z okraje
        a = TAU*i/n; L = q.uniform(.06, .24)*(.4+.6*abs(math.sin(i*1.7))); w = TAU*R/n*.98; b = bmesh.new(); A = [P(R*1.0, a-w/R/2, z-.02), P(R*1.0, a+w/R/2, z-.02), P(R*.98, a+w/R*.44, z-.12-L*.8), P(R*.98, a, z-.12-L), P(R*.98, a-w/R*.44, z-.12-L*.8)]; vs = [b.verts.new(p) for p in A]; vz = [b.verts.new(p-P(.05, a)) for p in A]; b.faces.new(vs); b.faces.new(vz[::-1]); [b.faces.new([vs[j], vz[j], vz[(j+1) % 5], vs[(j+1) % 5]]) for j in range(5)]; bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); m.p(fn(b, f), "hladka", "#ffd8a0", "#fff6e4", sh=0, ao=.3)
def tren(m, H, r, seed=0, prsten=True):
    q = rnd(seed); pr_ = [(r*1.75, -3.2), (r*1.75, -.3), (r*1.62, .35), (r*1.22, 1.15), (r*1.0, 2.2), (r*.90, H*.55), (r*.90, H*.75), (r*1.05, H*.92), (r*1.35, H+.05)]
    m.p(wobble(lathe(pr_[:-1], 30, cap=False), .07, .8, seed), "hladka", shade=lambda c, n: smes(("#9a7f8c", "#d8c0b0", "#f6e8d4", "#fff4dc", "#ffefc8"), .12+c.z/H*.88), sh=0, ao=.6)
    m.p(wobble(lathe([(q_[0]*1.01, q_[1]) for q_ in [(r*.90, H*.72)]+pr_[-2:]], 30, cap=False), .07, .8, seed), "hladka.svit", shade=lambda c, n: smes(("#7a5a4c", "#c88a4a", "#ffd078", "#fff0b8"), (c.z/H-.74)/.26), sh=0, ao=0)
    for k in range(3): # pochva: věnce bradavek u země
        z = .28+k*.42; R = float(np.interp(z, [p[1] for p in pr_], [p[0] for p in pr_])); N = 13-k*2
        for i in range(N): a = TAU*(i+k*.5)/N; w = r*q.uniform(.16, .24); m.p(smer(kamen((w, w*.8, w*.6), (0, 0, 0), i+k*9, 2, 6), P(1, a, .35), P(R*.98, a, z)), "hladka", "#d8bfae", "#fffaf0", sh=.15)
    if prsten: # sukénka
        z = H*.80; b = bmesh.new(); N = 48; L = [(r*.95, .30), (r*1.35, .16), (r*1.85, -.30), (r*2.05, -.85), (r*2.02, -.95), (r*1.75, -.35), (r*1.2, .02)]; V = [[b.verts.new(P(R*(1+.10*math.sin(TAU*i/N*7+seed)*(R/r-1)), TAU*i/N, z+zz+.16*math.sin(TAU*i/N*9)*(R/r-1))) for i in range(N)] for R, zz in L]
        for A, B in zip(V, V[1:]):
            for i in range(N): b.faces.new([A[i], B[i], B[(i+1) % N], A[(i+1) % N]])
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); m.p(b, "hladka", shade=lambda c, n: smes(("#ffcf8a", "#fff0cc", "#fffaf0"), (c.z-z+1)/1.3), sh=0, ao=.5)
def schodky(m, H, r, a0, ot, n, z0=.5, z1=None, luc=4):
    """Dřevnaté choroše jako schody kolem třeně, některé s lucernou."""
    z1 = z1 or H*.62
    for i in range(n):
        t = i/(n-1); a = a0+ot*t; z = lerp(z0, z1, t); R = r*(1.05 if z > 2 else 1.5-.22*z)
        b = lathe([(0, -.30), (.30, -.24), (.62, -.05), (.66, .02), (.60, .07), (0, .09)], 14); m.p(move(fn(b, lambda c: Vector((c.x*1.05, c.y*1.15, c.z))), P(R+.18, a, z), (0, 0, a)), "hladka", shade=lambda c, no, z=z: smes(("#7a3a20", "#c8723a", "#ffd894", "#c86a34"), (c.z-z+.3)/.42), sh=0, ao=.5)
        if i % luc == luc//2: e = P(R+.70, a, z+.05); m.p(tube(curve([e, e+Vector((0, 0, .55)), e+P(.16, a, .72)], 3), .028, 5), "hladka", DR1, DR2); lucerna_tvar(m, e+P(.18, a, .50), .75)
def muchomurka_obri():
    """Dům v muchomůrce: dveře, okna v třeni, schody z chorošů, svítící lupeny."""
    m = Model(); m.uzel("lupeny", (0, 0, 7.0)); R, H = 5.2, 7.0; r = .95; tren(m, H, r, 2); lupeny(m, r*1.2, R*.985, H-.25, H+1.15); klobouk(m, R, H+1.25, 3.5, 2)
    Y = -r*1.66; m.uzel("dvere", (-.52, Y, .02)); m.p(polstar((1.10, .30, 1.66), (0, Y+.10, .82), .12, 3), "hladka", "#140c1e", "#1e1230", sh=0, ao=0); m.uzel("oci", (0, Y-.08, .95))
    for x in (-.17, .17): m.p(ball((.105, .05, .13), (x, Y-.08, .95), 2), "hladka.ciste", "#fffdf0", sh=0, u="oci", ao=0); m.p(ball((.055, .03, .075), (x, Y-.125, .95), 2), "hladka.ciste", "#2a1a2c", sh=0, u="oci", ao=0)
    for i in range(4): x = -.39+i*.26; m.p(lat((.25, .08, 1.42+.16*math.cos(x*2.6)), (x, Y-.17, .73+.08*math.cos(x*2.6)), .02), "hladka", "#3a5a9a", "#6a9ae0", var=.10, u="dvere", sh=.15)
    for z in (.35, 1.10): m.p(lat((.98, .05, .10), (0, Y-.23, z), .015), "kov", "#4d4a78", "#9a9ad0", u="dvere", sh=0)
    m.p(ball(.06, (.36, Y-.27, .75), 1), "kov", ZL, ZL2, u="dvere", sh=0); m.p(lat((1.3, .62, .08), (0, Y-.45, .04), .03), "hladka", DR1, DR2)
    for x in (.86, 1.10): m.p(merge(lathe([(.10, .02), (.115, .10), (.10, .30), (.115, .34), (.08, .33), (0, .30)], 10, (x, Y-.30, 0)), ball((.11, .19, .10), (x, Y-.42, .09), 2)), "hladka", "#c8402c", "#ff8a5a", sh=.2)   # holínky
    m.p(tube([(-.95, Y-.35, 0), (-.95, Y-.35, .85)], .045, 6), "hladka", DR1, DR2); m.p(polstar((.40, .30, .28), (-.95, Y-.37, .98), .10, 4), "hladka", "#c23030", "#f06a50", sh=.1); m.p(lat((.24, .03, .16), (-.95, Y-.55, 1.02), .01, (.2, .1, 0)), "papir", "#fff6e0", sh=0)
    if 1: K = [(x, -r*1.66-.04, z) for x, z in [(-.58, 0), (-.58, 1.25), (-.40, 1.62), (0, 1.78), (.40, 1.62), (.58, 1.25), (.58, 0)]]; m.p(tube(curve(K, 3), .10, 7), "hladka", "#c8a48c", "#fff0dc", sh=.1)
    for a, z, w in ((-pi/2+.10, 3.25, .55), (-pi/2-.75, 4.35, .42), (-pi/2+.85, 4.75, .46)): p_ = P(r*.97, a, z); okno(m, p_, w, w*1.05, a+pi/2)
    schodky(m, H, r, -pi/2+.95, TAU*.80, 13, .75, 4.3)
    m.deform(lambda c: Vector((c.x+.42*math.sin(max(0, c.z)*.36), c.y, c.z)), u=None); m.hotovo(ao=.55, dosah=1.2, zem=False)
def muchomurka_vysoka():
    """Štíhlejší sousedka s vyvráceným kloboukem, do lesa v dálce i k cestě."""
    m = Model(); m.uzel("lupeny", (0, 0, 9.0)); R, H = 3.7, 9.0; r = .62; tren(m, H, r, 5); lupeny(m, r*1.2, R*.985, H-.2, H+1.35, 52, .24); klobouk(m, R, H+1.42, 1.9, 5, ("#a02a10", "#f05a20", "#ffb040"), 44)
    m.deform(lambda c: Vector((c.x-.9*math.sin(max(0, c.z)*.24), c.y+.3*math.sin(max(0, c.z)*.3), c.z)), u=None); m.hotovo(ao=.55, dosah=1.2, zem=False)
# ---------- 2-1: HRAD, KTERÝ JE JEN VE VODĚ ----------
ZDI = ("#4a3a86", "#8a78c8", "#d8b8e0", "#ffe0d0"); STR_ = ("#0e2f58", "#1f6f94", "#5fd0d8")
def okynko(m, p_, a, w=.24, h=.42):
    """Svítící okénko s ostěním na stěně otočené o a (směr ven v rovině XY)."""
    p_ = Vector(p_); A_ = lambda b: move(b, p_, (0, 0, a+pi/2)); pts = [(-w/2, -h/2), (w/2, -h/2), (w/2, h/4), (0, h/2+w*.25), (-w/2, h/4)]
    m.p(A_(flat_shape([(x*1.5, z*1.32) for x, z in pts], .05, 0)), "hladka", "#fff0e0", sh=0, ao=0); m.p(A_(flat_shape(pts, .10, 0)), "hladka.svit", "#ff8a14", "#ffd050", u="okna", sh=0, ao=0)
def vez(m, x, y, r, z0, z1, hs, n=18, okna_=3, seed=0, prap=True, cim=True):
    """Kulatá věž s rozšířeným ochozem, cimbuřím, prohnutou střechou a řadou oken dokola."""
    q = rnd(seed); H = z1-z0; m.p(lathe([(r*1.18, z0), (r*1.08, z0+H*.08), (r*.96, z0+H*.35), (r*.92, z1-.55*r-.2), (r*1.22, z1-.12), (r*1.24, z1+.10)], n, (x, y, 0), cap=False), "hladka", shade=lambda c, k: smes(ZDI, c.z/8.5+.10), sh=0, ao=.7)
    for i in range(10 if cim else 0): a = TAU*i/10; m.p(move(lat((r*.20, r*.42, r*.34), (0, 0, 0), .02), P(r*1.16, a, z1+.22*r)+Vector((x, y, 0)), (0, 0, a)), "hladka", "#b89ad8", "#ffe8dc", sh=0)
    pr_ = [(r*1.38, z1+.02), (r*1.02, z1+hs*.20), (r*.66, z1+hs*.45), (r*.34, z1+hs*.72), (r*.10, z1+hs*.95), (0, z1+hs)]; m.p(lathe(pr_, n, (x, y, 0), cap=False), "hladka", shade=lambda c, k: smes(STR_, (c.z-z1)/hs*1.1), sh=0, ao=.5, ang=70)
    for k in (.30, .62): R = float(np.interp(z1+hs*k, [t[1] for t in pr_], [t[0] for t in pr_])); m.p(lathe([(R*1.02, z1+hs*k), (R*1.07, z1+hs*k+.05), (R*.94, z1+hs*k+.10)], n, (x, y, 0), cap=False), "kov", ZL, ZL2, sh=0)
    m.p(lathe([(.03, z1+hs-.1), (.09, z1+hs+.04), (.09, z1+hs+.14), (.02, z1+hs+.24), (0, z1+hs+.55)], 8, (x, y, 0)), "lesk.kov", ZL, ZL2, sh=0)
    if prap: b = z1+hs+.42; m.p(flat_shape([(x, b), (x+.75*(1 if x >= 0 else -1), b+.06), (x+.52*(1 if x >= 0 else -1), b+.22), (x+.75*(1 if x >= 0 else -1), b+.38), (x, b+.40)][::(-1 if x >= 0 else 1)], .03, 0), "hladka", "#d83a5a", "#ff8a8a", sh=0) if 1 else None
    for k in range(okna_):
        zz = z0+H*(.30+.52*k/max(1, okna_-1)) if okna_ > 1 else z0+H*.6
        for i in range(4): a = -pi/2+(i-1.5)*.62+(k % 2)*.31+q.uniform(-.08, .08); okynko(m, P(r*.965, a, zz)+Vector((x, y, 0)), a, r*.27, r*.48)
def zidka(m, a, b, z1, t=.5, okna_=0):
    """Hradba mezi body se stínkami."""
    a, b = Vector((*a, 0)), Vector((*b, 0)); d = b-a; L = d.length; rz = math.atan2(d.y, d.x); c = (a+b)/2; m.p(move(polstar((L, t, z1), (0, 0, z1/2), .06, 4), c, (0, 0, rz)), "hladka", shade=lambda k, n: smes(ZDI, k.z/8.5+.08), sh=0, ao=.7)
    n = max(2, int(L/.42)); [m.p(move(lat((.22, t+.10, .26), (-L/2+(i+.5)*L/n, 0, z1+.10), .025), c, (0, 0, rz)), "hladka", "#a88ad0", "#ffe0d8", sh=0) for i in range(n)]
    for i in range(okna_): p_ = a+d*((i+.5)/okna_)+Vector((0, 0, z1*.55)); nn = rz-pi/2; okynko(m, p_+P(t/2-.02, nn), nn, .22, .42)
def hrad_voda():
    """Pohádkový hrad na špičce skály. Vidí ho jen zrcadlo hladiny."""
    m = Model(); m.uzel("okna")
    for i, (x, y, r, h) in enumerate(((0, 0, 3.4, .7), (-1.7, -.6, 1.9, .5), (1.9, -.4, 2.0, .5), (.2, -1.3, 1.9, .4))): m.p(kamen((r, r*.72, h), (x, y, .05), i+4, 2, 8), "hladka", "#2a2460", "#6a5ab0", sh=.1)
    zidka(m, (-2.9, -.9), (-.75, -1.55), 1.65, .5, 3); zidka(m, (.75, -1.55), (2.9, -.9), 1.65, .5, 3); zidka(m, (-2.9, -.9), (-2.2, 1.0), 1.6); zidka(m, (2.9, -.9), (2.2, 1.0), 1.6)
    for s, h, z in ((-1, 1.35, 2.35), (1, 1.6, 2.7)): vez(m, s*2.95, -.9, .56, 0, z, h, 14, 2, 3+s)
    for s in (-1, 1): vez(m, s*.78, -1.62, .42, 0, 2.15, 1.05, 12, 2, 7+s, prap=False)
    # brána s padacím mostem a svitem
    m.p(polstar((1.5, .7, 2.0), (0, -1.45, 1.0), .08, 3), "hladka", shade=lambda k, n: smes(ZDI, k.z/8.5+.10), sh=0); g = [(-.36, 0), (.36, 0), (.36, .80), (.26, 1.12), (0, 1.30), (-.26, 1.12), (-.36, .80)]; m.p(move(flat_shape(g, .1, 0), (0, -1.80, .15)), "hladka.svit", "#ff7a10", "#ffc040", u="okna", sh=0, ao=0); m.p(tube(curve([(x, -1.84, z+.15) for x, z in ((-.40, 0), (-.40, .8), (-.28, 1.18), (0, 1.38), (.28, 1.18), (.40, .8), (.40, 0))], 3), .06, 6), "hladka", "#fff0e0", sh=0); m.p(natoc(lat((.8, 1.5, .08), (0, -2.5, .12), .02), (0, -1.8, .1), (.05, 0, 0)), "hladka", DR1, DR2)
    # palác s vysokou střechou a střední věže
    m.p(polstar((2.7, 1.5, 3.1), (0, .1, 1.75), .08, 4), "hladka", shade=lambda k, n: smes(ZDI, k.z/8.5+.10), sh=0, ao=.7); S = sedlo(1.55, .95, 3.2, 4.9, 1.25, .12); [strecha(m, S, 9, 5, [("#174a78", "#2f8aac"), ("#1a5a86", "#4ab0c4")], ("#1a2a5a", "#2a4a80"), .08, okraj=("#c89ad0", "#ffe4dc"), th=.05, r_okraj=.05)] if 0 else None
    for i in range(4):
        for k in range(2): okynko(m, (-.98+i*.65, -.66, 2.35+k*.62), -pi/2, .26, .44)
    vez(m, -1.35, .35, .62, 0, 4.7, 2.0, 16, 3, 11); vez(m, 1.40, .45, .56, 0, 4.0, 1.75, 16, 3, 12); vez(m, 0, .3, .92, 0, 5.9, 2.9, 20, 4, 13)
    for x, z, r, zz, h in ((.98, 4.2, .30, 5.2, 1.15), (-.80, 5.0, .26, 5.8, 1.0)): m.p(lathe([(.02, z-.55), (r*.7, z-.2), (r, z)], 12, (x, -.25, 0), cap=False), "hladka", "#8a78c8", "#d8b8e0", sh=0); vez(m, x, -.25, r, z-.05, zz, h, 12, 1, 15, cim=False, prap=False)
    m.p(tube(curve([(-1.0, .2, 3.65), (-.6, .0, 3.9), (-.2, .2, 3.65)], 4), .10, 6), "hladka", "#d8b8e0", "#ffe0d0", sh=0)
    m.hotovo(ao=.6, dosah=.9)
def cedule_dolu():
    """Rozcestník, který ukazuje dolů do vody: šipka a na ní hrádek vzhůru nohama."""
    m = Model(); m.p(tube([(0, 0, -.4), (.03, 0, .7), (0, 0, 1.75)], [.085, .075, .07], 8), "hladka", DR1, DR2); m.p(ball((.10, .10, .08), (0, 0, 1.78), 2), "hladka", DR1, DR2)
    m.p(flat_shape([(-.42, 1.62), (.42, 1.62), (.42, .92), (.66, .92), (0, .28), (-.66, .92), (-.42, .92)], .10, .025), "hladka", "#c07a3c", "#f2c078", sh=.1)
    h = [(-.26, 0), (.26, 0), (.26, .30), (.17, .30), (.17, .22), (.09, .22), (.09, .44), (0, .60), (-.09, .44), (-.09, .22), (-.17, .22), (-.17, .30), (-.26, .30)]; m.p(move(flat_shape([(x, 1.42-z) for x, z in h][::-1], .04, 0), (0, -.06, 0)), "hladka", "#3a2f7a", "#5a4ab0", sh=0); m.p(move(merge(*[lat((.06, .03, .08), (x, 0, z)) for x, z in ((-.15, 1.30), (.15, 1.30), (0, 1.12))]), (0, -.085, 0)), "hladka.svit", "#ffc040", "#ffe890", sh=0)
    m.p(merge(*[tube([(-.36+i*.24, -.065, .58+abs(i-1)*.12), (-.24+i*.24, -.065, .62+abs(i-1)*.12), (-.12+i*.24, -.065, .58+abs(i-1)*.12)], .018, 4) for i in range(3)]), "hladka", "#4a9ad0", sh=0); trava(m, 7, .16, .34, .06, 2); m.hotovo(ao=.5, dosah=.3)
def lodicka_svicka():
    """Papírová lodička se svíčkou."""
    m = Model(); m.uzel("plamen", (0, 0, .62)); L, W, H = .62, .26, .30; A = [Vector(q) for q in ((-L, 0, H*1.25), (-.12, -W, H*.8), (.12, -W, H*.8), (L, 0, H*1.25), (.12, W, H*.8), (-.12, W, H*.8))]; D = [Vector(q) for q in ((-L*.55, 0, 0), (-.10, -W*.45, 0), (.10, -W*.45, 0), (L*.55, 0, 0), (.10, W*.45, 0), (-.10, W*.45, 0))]
    b = bmesh.new(); a = [b.verts.new(v) for v in A]; d = [b.verts.new(v) for v in D]; c = [b.verts.new(v*.9+Vector((0, 0, .05))) for v in D]; [b.faces.new([d[i], d[(i+1) % 6], a[(i+1) % 6], a[i]]) for i in range(6)]; [b.faces.new([c[(i+1) % 6], c[i], a[i], a[(i+1) % 6]]) for i in range(6)]; b.faces.new(d[::-1]); b.faces.new(c); m.p(b, "papir", "#d8c8a8", "#fffaf0", ang=20, sh=.15)
    m.p(lathe([(.085, .04), (.085, .42), (.095, .47), (.06, .46), (0, .44)], 12), "hladka", "#ffb870", "#fff2d0", sh=0); m.p(tube([(0, 0, .44), (.01, 0, .53)], .010, 4), "hladka", "#2a1a2c", sh=0); m.p(lathe([(0, .50), (.055, .56), (.065, .62), (.035, .74), (0, .86)], 10), "hladka.svit", "#ffb030", "#fff6c0", u="plamen", sh=0, ao=0); m.hotovo(ao=.4, dosah=.2, zem=False)
# ---------- 1-3: CHALOUPKA Z VYSTŘIHOVACÍ KNIHY ----------
PE1, PE2, CUK = ("#a8602e", "#f0b070"), ("#8a4a30", "#c8855a"), ("#cfa8c0", "#dccbdb"); BONB = ("#ff4a6a", "#ffd23c", "#4ac86a", "#4aa8f0", "#b06af0", "#ff9a3a")
def karton(m, pts, y, u, c=PE1, mat_="pernik", th=.10, lem=.07):
    """Vystřižený díl: bílé papírové jádro s okrajem a potištěná líc. pts = obrys (x, z), y = poloha."""
    cx = sum(p[0] for p in pts)/len(pts); cz = sum(p[1] for p in pts)/len(pts); r = max(math.hypot(x-cx, z-cz) for x, z in pts); m.p(move(flat_shape(pts, th*.6, 0), (0, y, 0)), "papir", "#e8dcc4", "#fffdf6", u=u, sh=0, ao=.5); k = 1-lem/r*1.6
    m.p(move(flat_shape([(cx+(x-cx)*k, cz+(z-cz)*k) for x, z in pts], th, 0), (0, y, 0)), mat_, *c, u=u, sh=.12, ao=.6)
def glaz(m, pts, r, u, c=CUK): m.p(tube(pts, r, 8), "lesk.glazura", *c, u=u, sh=0, ao=.4)
def glaz_kapky(m, L, u, r=.075, c=CUK):
    for p_, d in L: p_ = Vector(p_); m.p(merge(tube([p_, p_-Vector((0, 0, d*.6)), p_-Vector((0, 0, d))], [r*.95, r*.8, r*.95], 7), ball((r*1.05, r*1.05, r*1.2), p_-Vector((0, 0, d)), 1)), "lesk.glazura", *c, u=u, sh=0, ao=.4)
def bonb(m, L, u, r=.085):
    for i, (p_, n) in enumerate(L): m.p(smer(ball((r, r, r*.6), sub=1), n, p_), "lesk.glazura", BONB[i % 6], u=u, sh=.05, ao=.4)
def smrcek(m, x, y, h, u, c, r=.62):
    """Kartonový smrček s polevou na patrech."""
    N = []; T = 3
    for k in range(T): z = h*(.16+.26*k); w = r*(1-.27*k); N += [(w, z), (w*.55, z+h*.24)]
    pts = [(x+a, z) for a, z in [(.10, 0), (.10, h*.16)]+N+[(0, h)]]; pts += [(2*x-a, z) for a, z in pts[-2::-1]]; karton(m, pts, y, u, c, "hladka")
    for k in range(T): z = h*(.16+.26*k); w = r*(1-.27*k); glaz(m, [(x+w*t, y-.06, z+.05+.07*abs(math.sin(t*5))) for t in np.linspace(-.93, .93, 10)], .045, u); bonb(m, [((x+w*t, y-.07, z+.17), (0, -1, .2)) for t in (-.5, 0, .5)], u, .06)
def chaloupka_kniha():
    """Otevřená kniha, ze které se zvedne perníková chaloupka. Uzly mají počátek v ohybu papíru."""
    m = Model(); W, D = 5.0, 3.7; Z = .16
    for n, l in (("celo", (0, -1.35, Z)), ("zada", (0, 1.35, Z)), ("bok_l", (-1.65, 0, Z)), ("bok_p", (1.65, 0, Z)), ("strecha_l", (0, 0, 4.35)), ("strecha_p", (0, 0, 4.35)), ("komin", (.95, .55, 2.3)), ("rada_1", (0, -2.75, Z)), ("rada_2", (0, 2.35, Z)), ("rada_3", (0, 3.15, Z)), ("strom_l", (-3.4, 0, Z)), ("strom_p", (3.4, 0, Z)), ("dymka", (0, -3.3, Z))): m.uzel(n, l)
    # kniha: desky, dvě vyklenuté stránky, zlacené rohy, potisk
    m.p(polstar((W*2+.9, D*2+.8, .26), (0, 0, -.13), .08, 4), "hladka", "#8e1c3a", "#d8405a", sh=.1)
    for s in (-1, 1):
        for k in range(3):
            b = bmesh.new(); n = 12; w = W-.10*k; d = D-.05*k; F = lambda t: -.02+k*.045+.13*math.sin(pi*min(1, t*1.15+.02))**.7*(1-t*.55); V = [[b.verts.new((s*(t*w), y*d, F(t))) for y in (-1, 1)]+[b.verts.new((s*(t*w), y*d, F(t)-.05)) for y in (1, -1)] for t in np.linspace(0, 1, n)]
            for A, B in zip(V, V[1:]):
                for j in range(4): b.faces.new([A[j], B[j], B[(j+1) % 4], A[(j+1) % 4]])
            b.faces.new(V[-1]); bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); m.p(b, "papir", "#e8d8b8", "#fffaf0", sh=0, ao=.5)
        for y in (-1, 1): m.p(move(flat_shape([(0, 0), (-1.0*s, 0), (0, 1.0)], .30, .02), (s*(W+.47), y*(D+.42), -.10), (-pi/2 if y < 0 else pi/2, 0, 0)), "lesk.kov", ZL, ZL2, sh=0)
        for i in range(8): y = 2.6-i*.42; x0, x1 = (3.7, 4.55); m.p(lat(((x1-x0)*(1 if i % 4 else .7), .07, .02), (s*(x0+x1)/2, y, .155), .005), "hladka", "#9a7a8a", sh=0, ao=0)
    m.p(lat((.10, D*2, .03), (0, 0, .125), .01), "hladka", "#b8a088", sh=0); m.p(move(tube(curve([(.1, 0, 0), (.2, -.8, -.05), (.0, -1.5, -.08), (.25, -2.0, -.10)], 4), .07, 4), (.2, -D-.1, .02), s=(1, 1, .4)), "latka", "#c3272f", "#ff6a55", sh=0)
    for i, (x, y) in enumerate(((0, -1.85), (.18, -2.35), (-.10, -3.15))): m.p(move(lathe([(.36, 0), (.37, .05), (.30, .09), (0, .10)], 16), (x, y, .13)), "pernik", *PE1); glaz(m, [P(.27, a, .23)+Vector((x, y, 0)) for a in np.linspace(0, TAU, 15)], .028, "")
    # stěny
    G = lambda X, z0, z1: [(-X, 0), (X, 0), (X, z0), (0, z1), (-X, z0)]; mv = lambda pts: [(x, z+Z) for x, z in pts]
    karton(m, mv(G(1.62, 2.0, 4.05)), -1.35, "celo"); karton(m, mv(G(1.62, 2.0, 4.05)), 1.35, "zada", PE2)
    for s, u in ((-1, "bok_l"), (1, "bok_p")):
        pts = [(-1.32, 0), (1.32, 0), (1.32, 2.0), (-1.32, 2.0)]; n0 = len(m.parts); karton(m, mv(pts), 0, u)
        for q in m.parts[n0:]: q["V"] = np.array([[-v[1]*1+s*1.65, v[0], v[2]] for v in q["V"]]); q["F"] = [f for f in q["F"]]
        okno(m, (s*1.71, 0, 1.25), .66, .66, s*pi/2, ram=CUK); bonb(m, [((s*1.72, y, .55), (s, 0, 0)) for y in (-1.0, -.5, .5, 1.0)], u); 
        for q in m.parts: q["u"] = u if q["u"] == "" and abs(q["V"][:, 0].mean()-s*1.72) < .12 and q["V"][:, 2].min() > .5 else q["u"]
    # čelo: dveře se srdcem, okna, poleva, bonbony
    def na(u, f): n0 = len(m.parts); f(); [q.__setitem__("u", u) for q in m.parts[n0:]]
    Y = -1.41; na("celo", lambda: dvere(m, (0, Y, Z), .92, 1.42, c=("#5a2f22", "#96543a"), ram=CUK, kamen_=False, n=4)); m.p(move(flat_shape(srdce(.17, 10), .05, .01), (0, Y-.10, 1.15)), "lesk.glazura", "#e02a4a", "#ff6a7a", u="celo", sh=0)
    for s in (-1, 1): hulka(m, [(s*.62, Y-.06, Z), (s*.62, Y-.06, 1.0), (s*.56, Y-.06, 1.42), (s*.30, Y-.06, 1.70), (0, Y-.06, 1.78)], .075, u="celo"); na("celo", lambda: okno(m, (s*1.08, Y, 1.22), .50, .56, 0, ram=CUK))
    m.p(move(flat_shape(srdce(.32, 14), .06, .0), (0, Y+.03, 2.65)), "hladka.svit", OK1, OK2, u="celo", sh=0, ao=.3); K = [(x*1.10, Y-.02, z*1.10+2.65) for x, z in srdce(.32, 12)]; glaz(m, K+[K[0]], .055, "celo")
    bonb(m, [((x, Y, z), (0, -1, 0)) for x, z in ((-1.35, .42), (-.95, .34), (.95, .34), (1.35, .42), (-.72, 2.25), (.72, 2.25), (-.42, 3.15), (.42, 3.15), (0, 3.55), (-1.2, 1.95), (1.2, 1.95))], "celo")
    glaz(m, [(-1.5+3*t, Y-.01, .30+.05*math.sin(t*25)) for t in np.linspace(0, 1, 31) if abs(-1.5+3*t) > .62][:12], .035, "celo"); glaz(m, [(-1.5+3*t, Y-.01, .30+.05*math.sin(t*25)) for t in np.linspace(0, 1, 31) if abs(-1.5+3*t) > .62][12:], .035, "celo")
    # střecha: čokoládové tašky, tlustá poleva s kapkami
    for s, u in ((-1, "strecha_l"), (1, "strecha_p")):
        S = lambda a, v, s=s: Vector((s*(2.12*(1-v)), (a*2-1)*1.85*s, 2.02+Z+(4.30-2.02)*v)); b = bmesh.new(); q4 = [S(0, 0), S(1, 0), S(1, 1), S(0, 1)]; A = [b.verts.new(p_) for p_ in q4]; B = [b.verts.new(p_-Vector((0, 0, .10))) for p_ in q4]; b.faces.new(A); b.faces.new(B[::-1]); [b.faces.new([A[i], B[i], B[(i+1) % 4], A[(i+1) % 4]]) for i in range(4)]; bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); m.p(b, "papir", "#e8dcc4", "#fffdf6", u=u, sh=0)
        pokryj(m, S, 6, 5, [("#6a3424", "#b06a44"), ("#7a3e2a", "#c07a50"), ("#5a2c20", "#9a5638")], "lesk.glazura", .07, seed=4+s, kul=.45, u=u); q = rnd(6+s); up_ = Vector((s*.05, 0, .07))
        glaz(m, [S(t, .01)+up_ for t in np.linspace(0, 1, 17)], [.13+.025*math.sin(i*2.1) for i in range(17)], u); glaz_kapky(m, [(S((i+.5)/13, 0)+up_*.6, q.uniform(.16, .46)) for i in range(13)], u)
        for a in (0, 1): e = Vector((0, (-1 if (a == 0) == (s > 0) else 1)*.05, .04)); glaz(m, [S(a, v)+e for v in np.linspace(0, .97, 10)], [.13+.02*(i % 2) for i in range(10)], u); glaz_kapky(m, [(S(a, v)+e, q.uniform(.12, .34)) for v in np.linspace(.12, .88, 7)], u, .06)
        nn = Vector((s*.73, 0, .68)); bonb(m, [(S((b_+.5+(a % 2)*.35)/4.4, .20+a*.25)+nn*.10, nn) for a in range(3) for b_ in range(4)], u, .12)
    glaz(m, [Vector((0, y, 4.42+Z*.4)) for y in np.linspace(-1.9, 1.9, 15)], [.17+.03*math.sin(i*1.9) for i in range(15)], "strecha_l")
    for i in range(6): m.p(lathe([(.13, 0), (.14, .07), (.08, .22), (0, .29)], 12, (0, -1.55+i*.62, 4.60)), "lesk.glazura", BONB[i], u="strecha_l", sh=.1)
    # komín z hůlky
    hulka(m, [(.95, .55, 2.3), (.95, .55, 3.6), (1.02, .55, 4.6), (.98, .55, 5.3)], .30, u="komin", n=20); m.p(lathe([(.30, 5.25), (.42, 5.30), (.44, 5.46), (.30, 5.52), (.18, 5.44), (0, 5.40)], 14, (.98, .55, 0)), "lesk.glazura", *CUK, u="komin", sh=0); glaz_kapky(m, [(P(.38, a, 5.34)+Vector((.98, .55, 0)), .16+.12*(i % 3)) for i, a in enumerate(np.linspace(0, TAU, 9, False))], "komin")
    # kulisy: plot s lízátky vpředu, smrčky a obláčky vzadu
    y = -2.75
    for s in (-1, 1):
        pts = [(s*(.75+3.3*t), Z) for t in (0, 1)]; pp = [(s*.75, 0), (s*4.05, 0), (s*4.05, .30)]+[(s*(4.05-.275*(i+.5)), .62 if i % 2 == 0 else .34) for i in range(12)]+[(s*.75, .34)]; karton(m, mv(pp if s > 0 else pp[::-1]), y, "rada_1", ("#d88a4a", "#ffd090"), "hladka"); bonb(m, [((s*(4.05-.55*(i+.25)), y-.06, .40+Z), (0, -1, 0)) for i in range(6)], "rada_1", .07)
    def liz(x, y, h, R, c1, c2, u): m.p(tube([(x, y, Z), (x, y, h)], .045, 7), "hladka", "#fff0e0", "#ffffff", u=u, sh=0); m.p(move(lathe([(0, -.07), (R*.9, -.07), (R, 0), (R*.9, .07), (0, .07)], 22), (x, y, h+R*.85), (pi/2, 0, 0)), "lesk.glazura", c1, u=u, sh=.05); m.p(move(spirala(R*.92, .05, 2.3, 34, 5), (x, y-.07, h+R*.85)), "lesk.glazura", c2, u=u, sh=0)
    liz(-2.6, y-.10, 1.05, .46, "#ff5a8a", "#fff0f4", "rada_1"); liz(2.75, y-.10, 1.25, .50, "#4ab8f0", "#f0fcff", "rada_1"); liz(-3.7, y-.08, .70, .32, "#ffc83a", "#fff6d8", "rada_1"); liz(3.75, y-.08, .75, .34, "#6ad07a", "#f4fff0", "rada_1")
    for x, h, c in ((-3.9, 3.2, ("#1a7a5a", "#5ad09a")), (-2.6, 2.5, ("#2a8a4a", "#8ae07a")), (2.8, 2.7, ("#1a7a5a", "#5ad09a")), (4.0, 3.4, ("#2a8a4a", "#8ae07a"))): smrcek(m, x, 2.35, h, "rada_2", c, .85)
    for x, h, c in ((-4.5, 4.4, ("#3a5aa0", "#8ab4f0")), (-3.2, 4.0, ("#5a4aa8", "#b0a0f0")), (-1.6, 4.6, ("#3a5aa0", "#8ab4f0")), (1.7, 4.4, ("#5a4aa8", "#b0a0f0")), (3.4, 4.8, ("#3a5aa0", "#8ab4f0")), (4.6, 4.1, ("#5a4aa8", "#b0a0f0"))): smrcek(m, x, 3.15, h, "rada_3", c, .95)
    for x, u in ((-3.4, "strom_l"), (3.4, "strom_p")): hulka(m, [(x, 0, Z), (x, 0, 1.3), (x+.05, 0, 1.75), (x+.40, 0, 2.0), (x+.75, 0, 1.75), (x+.78, 0, 1.45)] if x < 0 else [(x, 0, Z), (x, 0, 1.3), (x-.05, 0, 1.75), (x-.40, 0, 2.0), (x-.75, 0, 1.75), (x-.78, 0, 1.45)], .13, ("#3aa84a", "#ffffff") if x > 0 else ("#e02a3e", "#ffffff"), u=u)
    m.nodes.pop("dymka"); m.hotovo(ao=.5, dosah=.5)
def testo_valek():
    """Vyválené těsto s vykrojenými panáčky, váleček a plechové vykrajovátko."""
    m = Model(); q = rnd(5); T = ("#d8a060", "#f6d49a"); b = lathe([(2.3, -.02), (2.36, .05), (2.28, .13), (0, .14)], 40); m.p(fn(b, lambda c: Vector((c.x*(1.25+.07*math.sin(math.atan2(c.y, c.x)*5)), c.y*(.9+.08*math.cos(math.atan2(c.y, c.x)*4)), c.z))), "hladka", *T, sh=.1)
    PAN = obrys([(0, .62), (.17, .52), (.14, .32), (.46, .26), (.46, .08), (.16, .06), (.30, -.42), (.10, -.46), (0, -.16), (-.10, -.46), (-.30, -.42), (-.16, .06), (-.46, .08), (-.46, .26), (-.14, .32), (-.17, .52)], 2)
    HV = [(.42*(1 if i % 2 == 0 else .5)*math.sin(pi*i/5), .42*(1 if i % 2 == 0 else .5)*math.cos(pi*i/5)) for i in range(10)]; SR = srdce(.42, 12)
    for i, (x, y, a, t) in enumerate(((-1.75, .30, .3, PAN), (-.75, -.75, -.5, SR), (-.6, .75, .1, HV), (.35, .05, -.2, PAN), (1.35, -.75, .6, HV))): m.p(move(flat_shape(t, .02, 0), (x, y, .145), (-pi/2, 0, a)), "hladka", "#7a4a34", "#8a5638", sh=0, ao=0)
    m.p(move(flat_shape(PAN, .16, .03), (2.9, -1.35, .28), (-1.15, 0, -.4)), "pernik", *PE1); m.p(merge(*[ball(.055, Vector((2.9, -1.35, .28))+Matrix.Rotation(-.4, 3, "Z") @ (Matrix.Rotation(-1.15, 3, "X") @ Vector((x, -.11, z))), 1) for x, z in ((-.07, .44), (.07, .44), (0, .16), (0, -.02))]), "lesk.glazura", *CUK, sh=0)
    c = [(x*1.15, z*1.15) for x, z in HV]; r = bmesh.new(); V = [[r.verts.new((x*k, y_, z*k)) for x, z in c] for k, y_ in ((1, -.25), (1, .25), (.93, .25), (.93, -.25))]; [r.faces.new([V[k][i], V[(k+1) % 4][i], V[(k+1) % 4][(i+1) % 10], V[k][(i+1) % 10]]) for k in range(4) for i in range(10)]; bmesh.ops.recalc_face_normals(r, faces=r.faces[:]); m.p(move(r, (1.55, .85, .60), (.15, 0, .5)), "lesk.kov", "#8a90b8", "#e8ecff", sh=0)
    R = (-1.2, 1.75, .60); A = lambda b: move(b, R, (0, pi/2, .12)); m.p(A(lathe([(.36, -1.35), (.42, -1.25), (.42, 1.25), (.36, 1.35)], 20)), "hladka", "#b8743a", "#f0b878", sh=.15); m.p(A(lathe([(0, -2.05), (.13, -2.0), (.17, -1.8), (.10, -1.42), (.10, 1.42), (.17, 1.8), (.13, 2.0), (0, 2.05)], 12)), "hladka", "#8e1c3a", "#e85a6a", sh=.1)
    m.p(merge(*[ball((q.uniform(.03, .07),)*3, (q.uniform(-2.6, 2.6), q.uniform(-1.9, 1.9), .13), 1) for i in range(16)]), "hladka", "#fff4e4", sh=0); m.hotovo(ao=.5, dosah=.4)
def dzban_polevy():
    """Převržený džbán, ze kterého přes okraj útesu teče cukrová poleva. Počátek na hraně, poleva visí do -Y dolů."""
    m = Model(); A = lambda b: move(b, (0, 1.75, .78), (1.95, 0, .15)); J = ("#3a62b0", "#9ac0f4")
    m.p(A(lathe([(0, -1.15), (.60, -1.15), (.78, -.95), (.92, -.35), (.80, .25), (.56, .62), (.66, .95), (.58, .98), (.48, .62), (.70, .2), (.8, -.35), (.6, -.95), (0, -1.0)], 26)), "lesk.glazura", *J, sh=0); m.p(A(tube(curve([(0, .60, .72), (0, 1.15, .55), (0, 1.25, 0), (0, .82, -.55)], 5), .11, 8)), "lesk.glazura", *J, sh=0)
    for z in (-.62, .05): m.p(A(lathe([(float(np.interp(z, (-.95, -.35, .25), (.80, .945, .82))), z-.06), (float(np.interp(z, (-.95, -.35, .25), (.80, .945, .82)))+.02, z), (float(np.interp(z, (-.95, -.35, .25), (.80, .945, .82))), z+.06)], 26, cap=False)), "lesk.glazura", "#fff4e8", sh=0)
    C = ("#e89ac0", "#f8cce0"); m.p(fn(ball((1.25, 1.05, .16), (0, 0, 0), 3), lambda c: Vector((c.x*(1+.12*math.sin(math.atan2(c.y, c.x)*5)), c.y*.95+.12, c.z+.06))), "lesk.glazura", *C, sh=0); q = rnd(9)
    for i in range(9): x = -1.0+i*.25; L = q.uniform(.6, 2.1)*(1.25-abs(x)*.55); r = q.uniform(.13, .20); m.p(merge(tube(curve([(x*.85, -.5, .08), (x, -.92, .03), (x*1.03, -1.04, -.3), (x*1.03, -1.06, -L)], 4), [r*1.1, r*1.1, r*1.05, r, r, r*.9, r*.85, r*.8, r*.8, r*.85, r*.95, r*1.05, r*1.1], 8), ball((r*1.15, r*1.0, r*1.3), (x*1.03, -1.06, -L), 2)), "lesk.glazura", *C, sh=0)
    bonb(m, [((x, y, .22), (0, 0, 1)) for x, y in ((-.6, .1), (.1, -.35), (.65, .2), (-.15, .45), (.45, -.45))], "", .09); m.hotovo(ao=.4, dosah=.4)
# ---------- 2-2: MLÝN NA KNIHY ----------
KNB = [("#8e1c3a", "#e0485a"), ("#1f3f8a", "#5a8ae0"), ("#1a6a5a", "#4ac0a0"), ("#c07818", "#ffc850"), ("#5a2a8a", "#a878e0"), ("#a83c1c", "#f08048")]
def otevrena(m, W, L, uhel, A, c, u, seed=0, listy=5):
    """Otevřená kniha: hřbet podél Y v počátku, desky se rozevírají do +Z o úhel (rad) od svislice. A umístí bmesh."""
    q = rnd(seed)
    for s in (-1, 1):
        R = Matrix.Rotation(s*uhel, 4, "Y"); b = polstar((.10, L, W), (0, 0, W/2), .04, 3); b.transform(R); m.p(A(b), "hladka", *c, u=u, sh=.05, ao=.5)
        b = box((.11, .26, .26), (0, 0, 0), .02, 1); b.transform(Matrix.Translation((0, 0, 0))); 
        for y in (-1, 1): k = polstar((.14, .30, .30), (0, y*(L/2-.13), W-.13), .03, 3); k.transform(R); m.p(A(k), "lesk.kov", ZL, ZL2, u=u, sh=0, ao=0)
        for i in range(listy): # stránky vějířem, prohnuté
            a0 = uhel*(1-(i+.6)/(listy+.6)); bm = bmesh.new(); w = W*(.92-.02*i); V = []
            for k in range(6): t = k/5; a = s*(a0+.30*math.sin(pi*t)*(.3+i/listy)); V.append([bm.verts.new((math.sin(a)*w*t, y*L*.46, math.cos(a)*w*t+.04)) for y in (-1, 1)])
            G = [[bm.verts.new(v.co+Vector((-s*.035, 0, -.01))) for v in r] for r in V]
            for k in range(5): bm.faces.new([V[k][0], V[k+1][0], V[k+1][1], V[k][1]]); bm.faces.new([G[k][1], G[k+1][1], G[k+1][0], G[k][0]]); [bm.faces.new([V[k][j], G[k][j], G[k+1][j], V[k+1][j]][::(1 if j else -1)]) for j in (0, 1)]
            bm.faces.new([V[5][0], G[5][0], G[5][1], V[5][1]]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); m.p(A(bm), "papir", "#e4d2a8", "#fffaea", u=u, sh=0, ao=.6)
    b = tube([(0, -L/2, 0), (0, L/2, 0)], .15, 8); m.p(A(b), "hladka", *c, u=u, sh=0, ao=.4)
def kolo_knih():
    """Mlýnské kolo o poloměru 5 m: lopatky jsou otevřené knihy, loukotě tužky, náboj kalamář. Osa Y, počátek ve středu."""
    m = Model(); m.uzel("kolo", (0, 0, 0)); u = "kolo"; R = 4.0; N = 12; Wd = 1.9
    for s in (-1, 1):
        y = s*Wd/2
        for r, w, c in ((R, .34, ("#6a2a1c", "#c0683a")), (R*.52, .20, ("#6a2a1c", "#b05a34"))): m.p(move(lathe([(r-w, -.11), (r+w*.4, -.11), (r+w*.4, .11), (r-w, .11), (r-w, -.11)], 48, cap=False), (0, y, 0), (pi/2, 0, 0)), "hladka", *c, u=u, sh=0, ang=35)
        for r in (R-.10,): m.p(move(lathe([(r-.07, -.15), (r+.07, -.15), (r+.07, .15), (r-.07, .15), (r-.07, -.15)], 48, cap=False), (0, y, 0), (pi/2, 0, 0)), "lesk.kov", ZL, ZL2, u=u, sh=0)
        for i in range(6): # tužky
            a = i*TAU/6+(.26 if s > 0 else 0); c = KNB[i]; d = Vector((math.sin(a), 0, math.cos(a))); P0 = lambda t: d*t+Vector((0, y+s*.05, 0))
            def seg(r0, r1, w0, w1, cc, mm="hladka", n=6): m.p(smer(lathe([(w0, 0), (w1, r1-r0)], n), d, P0(r0)), mm, *cc, u=u, sh=0, ang=25)
            seg(.7, 3.25, .19, .19, c); seg(3.25, 3.75, .19, .06, ("#e0b070", "#fff0c8")); seg(3.75, 3.98, .06, .012, (c[0], c[0])); seg(.45, .72, .20, .20, (ZL, ZL2), "lesk.kov", 10)
    m.p(move(lathe([(0, -1.35), (.62, -1.3), (.70, -1.1), (.70, 1.1), (.62, 1.3), (0, 1.35)], 20), (0, 0, 0), (pi/2, 0, 0)), "lesk.kov", "#2a3a7a", "#6a90e8", u=u, sh=0); m.p(move(lathe([(0, -1.62), (.30, -1.58), (.38, -1.36), (.38, 1.36), (.30, 1.58), (0, 1.62)], 16), (0, 0, 0), (pi/2, 0, 0)), "lesk.kov", ZL, ZL2, u=u, sh=0)
    for i in range(N):
        a = TAU*i/N; M = Matrix.Rotation(a, 4, "Y") @ Matrix.Translation((0, 0, R-.35))
        def A(b, M=M): b.transform(M); return b
        otevrena(m, 1.75, Wd+.35, .62, A, KNB[i % 6], u, i, 4)
    m.hotovo(ao=.5, dosah=.8, zem=False)
def mlyn_knih():
    """Mlýnice ze stojících knih, střecha je kniha položená hřbetem nahoru; nahoře se z kalamáře valí proud."""
    m = Model(); X, Y, H = 2.6, 2.0, 5.2; q = rnd(3)
    def stojata(x, y, w, t, h, c, rz=0, svit=()):
        A = lambda b: move(b, (x, y, 0), (0, 0, rz)); m.p(A(lat((w*.94, t*.80, h*.96), (.03*w, 0, h/2), .02)), "papir", "#e0cfa8", "#fff6dc", sh=.15)
        for s in (-1, 1): m.p(A(polstar((w, .13, h), (0, s*(t/2-.05), h/2), .05, 3)), "hladka", *c, sh=.2)
        m.p(A(move(tube([(0, 0, 0), (0, 0, h/2), (0, 0, h)], t/2+.01, 12), (-w/2, 0, 0), s=(.55, 1, 1))), "hladka", *c, sh=.2)
        for z in (.12, .30, .70, .88): m.p(A(move(tube([(0, 0, z*h-.07), (0, 0, z*h+.07)], t/2+.05, 12), (-w/2, 0, 0), s=(.58, 1, 1))), "lesk.kov", ZL, ZL2, sh=0)
    stojata(-1.75, -1.2, 2.1, 1.0, H, KNB[0], pi/2*1); stojata(-.55, -1.25, 2.0, 1.1, H*.96, KNB[1], pi/2); stojata(.75, -1.2, 2.1, 1.2, H, KNB[2], pi/2); stojata(1.95, -1.15, 2.2, .95, H*.93, KNB[4], pi/2)
    for x, z, w in ((-1.75, 3.2, .42), (-.55, 2.6, .5), (.75, 3.5, .5), (1.95, 3.0, .4), (-.55, 4.0, .36), (.75, 2.0, .42)): okno(m, (x, -2.90 if x not in () else 0, z), w, w*1.3, 0, ram=(ZL, ZL2))
    dvere(m, (.75, -2.95, 0), .8, 1.35, c=("#1a4a5a", "#3a8aa0"), ram=(ZL, ZL2), kamen_=False, n=4)
    for i, (dx, rz) in enumerate(((0, .05), (.15, -.12), (-.1, .10))): kniha(m, (6.4-.5*i, 3.6, .42), (dx, -.9, -.25-.44*i), rz*.5, KNB[(i+3) % 6])
    def A(b): b.transform(Matrix.Translation((0, -.8, H+1.75)) @ Matrix.Rotation(pi, 4, "Y")); return b
    otevrena(m, 3.9, 4.6, .98, A, KNB[5], "", 2, 4); m.p(polstar((4.2, 1.6, .5), (0, -.8, H+.1), .08, 3), "papir", "#d8c49a", "#f4e6c4")
    # komín z tužky s gumou, kterým stoupá kouř písmen
    m.p(lathe([(.30, H+.6), (.30, H+2.7)], 6, (-1.5, -.2, 0)), "hladka", "#c07818", "#ffc850", ang=25); m.p(lathe([(.33, H+2.6), (.33, H+3.0)], 12, (-1.5, -.2, 0)), "lesk.kov", "#8a90b8", "#e8ecff"); m.p(lathe([(.30, H+3.0), (.31, H+3.3), (.2, H+3.42), (0, H+3.42)], 12, (-1.5, -.2, 0)), "hladka", "#e0708a", "#ffb0c0")
    m.hotovo(ao=.55, dosah=1.0, zem=False)
def kalamar_proud():
    """Nakloněný kalamář na stohu knih; inkoust z hrdla teče dolů. Počátek pod hrdlem u země, stoh je na +X."""
    m = Model(); H = 7.6; q = rnd(8)
    for i in range(14): z = -2.0+i*.68; kniha(m, (3.2-.03*i+q.uniform(-.25, .25), 2.5+q.uniform(-.2, .2), .64), (3.6+q.uniform(-.16, .16), 0, z+.32), q.uniform(-.16, .16)+(pi if i % 2 else 0), KNB[q.randrange(6)])
    A = lambda b: move(b, (2.7, 0, H+1.55), (0, -1.12, 0)); S = ("#1e3a8a", "#5a90f0")
    m.p(A(lathe([(0, -1.3), (1.25, -1.3), (1.42, -1.1), (1.45, -.2), (1.30, .25), (.72, .55), (.62, .72), (.62, 1.05), (.80, 1.10), (.82, 1.32), (.66, 1.36), (.52, 1.3), (.50, .7), (0, .6)], 28)), "lesk.glazura", *S, sh=0); m.p(A(lathe([(.64, .78), (.70, .86), (.64, .94)], 24, cap=False)), "lesk.kov", ZL, ZL2, sh=0)
    m.p(A(move(polstar((1.3, .06, .8), (0, -1.45, -.5), .04, 3), (0, 0, 0))), "papir", "#f0dcb0", "#fffaf0", sh=0)
    C = ("#16205e", "#3a5ad0"); X0, Z0 = 1.35, H+2.0; b = bmesh.new(); V = []
    for i in range(17): # proud
        t = i/16; x = X0-1.15*math.sqrt(t)*(1-.25*t); z = Z0-(Z0+2.4)*t**1.5; w = .52+.35*t; V.append([b.verts.new((x+math.cos(a)*(.34-.10*t), math.sin(a)*w*(1+.10*math.sin(t*9+a*3)), z+math.cos(a)*.26*(1-t))) for a in np.linspace(0, TAU, 14, False)])
    for A_, B in zip(V, V[1:]):
        for j in range(14): b.faces.new([A_[j], A_[(j+1) % 14], B[(j+1) % 14], B[j]])
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); m.p(b, "lesk.inkoust", *C, sh=0, ao=0); m.hotovo(ao=.5, dosah=.8, zem=False)
def snura_stranek():
    """Prádelní šňůra, na které schnou stránky (uzly list_0 až list_4 vlají)."""
    m = Model(); X = 2.3
    for s in (-1, 1): m.p(prkno((.13, .13, 2.5), (s*X, 0, 1.05), .03, 3+s, (0, s*-.05, 0)), "hladka", DR1, DR2, sh=.2); m.p(lat((.60, .09, .09), (s*X, 0, 2.1), .02, (0, s*.1, 0)), "hladka", DR1, DR2)
    K = retez((-X, 0, 2.18), (X, 0, 2.18), .10, 13); m.p(tube(K, .022, 5), "hladka", "#e8d8b8", "#fff6e0", sh=0)
    for i in range(5):
        x = -1.72+i*.86; z = 2.18-.10*4*(x/(2*X)+.5)*(.5-x/(2*X)); n = "list_%d" % i; m.uzel(n, (x, 0, z)); b = bmesh.new(); V = [[b.verts.new((x+xx*.33, .05*math.sin(t*3+i), z-t*.92)) for xx in (-1, 1)] for t in np.linspace(0, 1, 6)]
        G = [[b.verts.new(v.co+Vector((0, .02, 0))) for v in r] for r in V]; [b.faces.new([V[k][0], V[k+1][0], V[k+1][1], V[k][1]]) for k in range(5)]; [b.faces.new([G[k][1], G[k+1][1], G[k+1][0], G[k][0]]) for k in range(5)]; bmesh.ops.recalc_face_normals(b, faces=[]) ; m.p(b, "papir", "#e8dcc0", "#fffdf4", u=n, sh=0)
        for k in range(5): m.p(lat((.46 if k % 3 else .30, .012, .035), (x-(.0 if k % 3 else .08), -.055+.05*math.sin((.22+k*.13)*3+i), z-.22-k*.13), .004), "hladka", "#4a4a8a" if i != 2 else "#c04a5a", u=n, sh=0, ao=0)
        for s in (-1, 1): m.p(lat((.05, .07, .15), (x+s*.24, -.01, z-.01), .012), "hladka", ("#e0485a", "#ffc850", "#4ab0e0")[i % 3], u=n, sh=0)
    m.p(lathe([(.30, 0), (.38, .30), (.40, .34), (.34, .33), (0, .28)], 14, (1.1, -.55, 0)), "drevo", DR1, DR2); [m.p(move(lat((.46, .34, .02), (0, 0, 0), .005), (1.1+q_[0], -.55, .38+i*.03), (q_[1], .2, i*.7)), "papir", "#fff8e8", sh=0) for i, q_ in enumerate(((0, .1), (.05, -.2), (-.05, .15)))]
    trava(m, 7, .2, .34, .06, 3, loc=(-X, 0, 0)); trava(m, 6, .2, .30, .06, 5, loc=(X, 0, 0)); m.hotovo(ao=.5, dosah=.4)
# ---------- 2-3: VODNÍKOVY HRNEČKY ----------
KOB, KOB2, POR = "#14309a", "#4a78e0", "#ccd2e8"
def cibulak(m, S, H, per, n=3):
    """Cibulový vzor tahy štětce: kobaltové tahy položené na plochu S(s, z)."""
    def tah(L, r, c=(KOB, KOB2)): m.p(tube([S(*q) for q in L], r if isinstance(r, list) else [r]*len(L), 4), "lesk.glazura", *c, sh=0, ao=0, ang=180)
    def listek(x, z, a, l, w, c=(KOB, KOB2)): tah([(x+l*t*math.cos(a+.5*t), z+l*t*math.sin(a+.5*t)) for t in np.linspace(0, 1, 6)], [w*max(.12, math.sin(pi*(.08+.9*t))) for t in np.linspace(0, 1, 6)], c)
    SV = ("#4a78e0", "#8ab0f4"); C = per*n
    for z, r in ((H-.09, .045), (H-.44, .03), (.36, .055), (.52, .025)): tah([(C*t, z) for t in np.linspace(0, 1, 61)], r)
    tah([(C*t, H-.265+.075*math.sin(t*TAU*n*6)) for t in np.linspace(0, 1, 145)], .032, SV)
    for k in range(n):
        x0 = per*(k+.5); z0 = 1.30
        for i in range(8): listek(x0+.13*math.cos(i*TAU/8), z0+.13*math.sin(i*TAU/8), i*TAU/8-.25, .40, .125, (KOB, KOB2) if i % 2 else SV)
        m.p(ball((.15, .15, .15), S(x0, z0), 1), "lesk.glazura", KOB, KOB2, sh=0, ao=0)
        L = [(x0+per*(.18+.64*t), z0-.05+.30*math.sin(t*TAU)) for t in np.linspace(0, 1, 19)]; tah(L, .032)
        for i, (t, sg) in enumerate(((.12, 1), (.25, -1), (.42, 1), (.58, -1), (.75, 1), (.88, -1))): q = L[int(t*18)]; listek(q[0], q[1], sg*1.1-.25, .30, .095, SV if i % 2 else (KOB, KOB2))
def hrnicek():
    """Porcelánový hrnek s cibulákem, velký jako dům. Poklička je uzel, uvnitř žhne světlo."""
    m = Model(); H, R = 2.5, 1.85; m.uzel("poklicka", (0, 0, H)); m.uzel("svetlo", (0, 0, H-.3)); per = TAU*R*.94/3
    pr_ = [(1.05, -.6), (1.15, -.1), (1.18, .02), (1.42, .22), (1.62, .5), (1.76, .9), (1.82, 1.4), (1.80, 1.9), (1.86, 2.3), (1.95, H)]; z_ = np.linspace(-.6, H, 36); rr = np.interp(z_, [q[1] for q in pr_], [q[0] for q in pr_]); rr = np.convolve(np.r_[rr[0], rr, rr[-1]], [.25, .5, .25], "valid")
    m.p(lathe(list(zip(rr[::2], z_[::2])), 64, cap=False), "lesk.glazura", shade=lambda c, n: smes(("#7884b8", "#b4bcdc", POR, "#ffe2b0"), max(0, c.z+.3)/(H+.3)), sh=0, ao=.3)
    cibulak(m, lambda q, z: Vector((math.cos(q/(R*.94)-pi/2-pi/3), math.sin(q/(R*.94)-pi/2-pi/3), 0))*float(np.interp(z, z_, rr))+Vector((0, 0, z)), H, per)
    m.p(lathe([(1.95, H), (1.93, H+.05), (1.85, H+.03), (1.76, H-.15), (1.70, H-.5)], 48, cap=False), "lesk.glazura", "#ffe8c0", "#fffaf0", sh=0, ao=0)
    m.p(lathe([(1.74, H-.32), (.9, H-.24), (0, H-.20)], 32, cap=False), "hladka.svit", shade=lambda c, n: smes(("#fffbe8", "#ffe890", "#ffb838"), c.xy.length/1.75), u="svetlo", sh=0, ao=0)
    K = curve([(1.72, 0, 2.05), (2.35, 0, 2.20), (2.75, 0, 1.75), (2.55, 0, 1.10), (2.0, 0, .75), (1.62, 0, .72)], 6); m.p(tube(K, [.24-.05*math.sin(pi*i/(len(K)-1)) for i in range(len(K))], 12), "lesk.glazura", "#98a4d0", POR, sh=0); m.p(tube([p_+Vector((.0, 0, 0))+(p_-Vector((1.7, 0, 1.4))).normalized()*.155 for p_ in K[3:-3]], .055, 6), "lesk.glazura", KOB, KOB2, sh=0)
    # poklička
    zz = [(2.06, -.02), (2.10, .05), (2.02, .14), (1.80, .30), (1.40, .52), (.92, .68), (.45, .76), (.22, .80)]; r2 = np.linspace(2.06, .22, 18); L_ = [(2.06, -.03), (2.11, .04)]+[(float(r), float(np.interp(r, [q[0] for q in zz[::-1]], [q[1] for q in zz[::-1]]))) for r in r2[1:]]
    m.p(fn(lathe(L_, 56, cap=False), lambda c: Vector((c.x, c.y, c.z+H))), "lesk.glazura", "#b4bcdc", POR, u="poklicka", sh=0, ao=0)
    Q = lambda a, r: Vector((r*math.cos(a), r*math.sin(a), H+float(np.interp(r, [q[0] for q in zz[::-1]], [q[1] for q in zz[::-1]])))); kr = lambda r, w, d=0, f=0: m.p(tube([Q(t, r+d*math.sin(t*f)) for t in np.linspace(0, TAU, 97)], w, 4), "lesk.glazura", KOB, KOB2, u="poklicka", sh=0, ao=0, ang=180)
    kr(1.98, .045); kr(1.72, .035, .07, 16); kr(1.48, .03); kr(.36, .05)
    for i in range(9): m.p(tube([Q(TAU*i/9+.12*math.sin(t*3), .42+.92*t) for t in np.linspace(0, 1, 7)], [.13*max(.15, math.sin(pi*(.08+.9*t))) for t in np.linspace(0, 1, 7)], 4), "lesk.glazura", *((KOB, KOB2) if i % 2 else ("#4a78e0", "#8ab0f4")), u="poklicka", sh=0, ao=0, ang=180)
    m.p(lathe([(0, H+.35), (1.2, H+.25), (2.0, H-.03)], 32, cap=False), "hladka.svit", "#ffc860", "#fff0b0", u="poklicka", sh=0, ao=0)
    m.p(lathe([(.20, H+.74), (.16, H+.86), (.30, H+1.02), (.36, H+1.18), (.26, H+1.38), (.08, H+1.52), (.03, H+1.66), (0, H+1.68)], 20), "lesk.glazura", KOB, KOB2, u="poklicka", sh=0, ao=0)
    m.p(tube([(-2.35, -.85, -.6), (-1.75, -.72, 2.72)], .05, 6), "hladka", DR1, DR2); m.p(tube([(-2.15, -1.35, -.6), (-1.55, -1.18, 2.72)], .05, 6), "hladka", DR1, DR2); m.p(merge(*[tube([Vector((-2.35, -.85, -.6)).lerp(Vector((-1.75, -.72, 2.72)), t), Vector((-2.15, -1.35, -.6)).lerp(Vector((-1.55, -1.18, 2.72)), t)], .04, 5) for t in np.linspace(.22, .94, 8)]), "hladka", "#a5632f", "#dc9850"); m.hotovo(ao=.35, dosah=.6, zem=False)
def dusicka():
    """Dušička: světýlko s očima."""
    m = Model(); m.uzel("oci", (0, -.22, .30)); C = ("#7ae0ff", "#d0f8ff", "#ffffff"); b = lathe([(0, 0), (.16, .03), (.26, .14), (.29, .28), (.24, .42), (.15, .56), (.07, .72), (0, .88)], 18); m.p(fn(b, lambda c: Vector((c.x+.10*max(0, c.z-.4)**1.2*2, c.y, c.z))), "hladka.svit", shade=lambda c, n: smes(C[::-1], c.z/.9), sh=0, ao=0)
    for x in (-.10, .10): m.p(ball((.042, .03, .062), (x, -.262, .30), 2), "hladka.ciste", "#1a2a5a", u="oci", sh=0, ao=0); m.p(ball((.05, .02, .025), (x*1.75, -.225, .21), 1), "hladka.svit", "#ff9ab8", sh=0, ao=0)
    m.p(tube([(-.05, -.275, .215), (0, -.282, .195), (.05, -.275, .215)], .012, 4), "hladka.ciste", "#1a2a5a", sh=0, ao=0); m.hotovo(ao=0, zem=False)
def snura_vodnika():
    """Vodníkovo prádlo: zelený frak, ze kterého kape, červené punčochy a pentle na lákání."""
    m = Model(); X = 2.5
    for s in (-1, 1): m.p(prkno((.14, .14, 3.2), (s*X, 0, 1.0), .03, 6+s, (0, s*-.06, 0)), "hladka", DR1, DR2, sh=.2)
    K = lambda x: 2.42-.16*4*(x/(2*X)+.5)*(.5-x/(2*X)); m.p(tube([(x, 0, K(x)) for x in np.linspace(-X, X, 15)], .025, 5), "hladka", "#e8d8b8", "#fff6e0", sh=0); i = 0
    def vis(x, obrys_, c, th=.07, dr=None, lem=None):
        nonlocal i; n = "list_%d" % i; i += 1; z = K(x); m.uzel(n, (x, 0, z)); m.p(move(flat_shape(obrys_, th, .02), (x, 0, z)), "latka" if th > .05 else "hladka", *c, u=n, sh=.1); [m.p(lat((.05, .09, .15), (x+dx, -.01, z), .012), "hladka", ZL, ZL2, u=n, sh=0) for dx in (dr or (0,))]; return n, z
    F = obrys([(-.30, .0), (-.10, -.06), (.10, -.06), (.30, .0), (.46, -.10), (.74, -.62), (.60, -.72), (.40, -.42), (.36, -.80), (.42, -1.55), (.16, -1.62), (.05, -.95), (-.05, -.95), (-.16, -1.62), (-.42, -1.55), (-.36, -.80), (-.40, -.42), (-.60, -.72), (-.74, -.62), (-.46, -.10)], 2)
    n, z = vis(-1.2, F, ("#0e5a34", "#38b060"), .10, (-.26, .26)); m.p(merge(*[ball((.045, .03, .045), (-1.2+x, -.08, z+zz), 1) for x, zz in ((-.10, -.38), (.10, -.38), (-.10, -.62), (.10, -.62))]), "lesk.kov", ZL, ZL2, u=n, sh=0); m.p(move(merge(flat_shape([(-.10, -.06), (0, -.30), (-.30, -.18), (-.30, -.02)], .13, 0), flat_shape([(.10, -.06), (.30, -.02), (.30, -.18), (0, -.30)], .13, 0)), (-1.2, 0, z)), "hladka", "#1a8048", "#60d088", u=n, sh=0); m.p(merge(*[ball((.05, .05, .08), (-1.2+x, 0, z-1.66), 1) for x in (-.28, .28)]), "lesk.krystal", "#4ab8e8", "#d0f4ff", u=n, sh=0)
    P_ = obrys([(-.11, 0), (.11, 0), (.11, -.62), (.30, -.80), (.24, -.92), (-.08, -.84), (-.11, -.60)], 2)
    for x in (-.15, .22): n, z = vis(x, P_, ("#a81c34", "#f05060"), .08); [m.p(lat((.235, .095, .06), (x, 0, z-.14-k*.16), .01), "latka", "#fff0e0", u=n, sh=0) for k in range(3)]
    for k, (x, c) in enumerate(((.85, ("#d83a8a", "#ff9ac8")), (1.18, ("#d8a020", "#ffe070")), (1.50, ("#2a6ad0", "#7ac0ff")), (1.85, ("#c8402c", "#ff8a60")))): L = .95+.25*(k % 2); vis(x, [(-.08, 0), (.08, 0), (.13, -L*.35), (.04, -L*.7), (.11, -L), (0, -L+.10), (-.07, -L), (-.10, -L*.65), (-.02, -L*.35)][::-1], c, .03)
    trava(m, 7, .2, .34, .06, 3, loc=(-X, 0, 0)); m.hotovo(ao=.5, dosah=.4, zem=False)
if __name__ == "__main__":
    main({k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and not v.__code__.co_argcount})
