"""Dominanty světa 5 a bonusů: knižní věže, létající kniha, ciferník místo měsíce, soukolí, stolní lampa, pero, tužka, les z interpunkce.
Spuštění: /opt/bl/bin/python dominanty_c.py [název...]. Klíčová barva desek (růžová #ff00ff) se ve hře obarví podle kusu."""
import sys
from prostredi_lib import *
from prostredi_stavby import okno, dvere, stekance, ZL, ZL2, DR1, DR2, IN1, IN2
DESKY = [("#7a1f3c", "#d8486a"), ("#1f4a78", "#4f9ad8"), ("#1f6a5c", "#4fc0a0"), ("#5a3a94", "#a07ae0"), ("#a0601c", "#f0b04a"), ("#2a2f6a", "#6a78d0"), ("#8a3a20", "#e8804a")]
LIST_ = ("#d8bf8c", "#fff4d4")

# ---------- 5-1 ----------
def kniha(m, s, loc, rot=(0, 0, 0), c=None, hrbet=-1, zl=True, seed=0, u=""):
    """Ležící kniha: desky, hřbet, blok listů. s = šířka, hloubka, výška; hrbet = strana hřbetu (-1 vpředu)."""
    W, D, H = s; t = min(.09, H*.18); A = lambda b: move(b, loc, rot); c = c or DESKY[seed % len(DESKY)]
    m.p(A(box((W*.95, D*.90, H-t), (0, -.02*D*hrbet, H/2), 0)), "papir", *LIST_, sh=.25, u=u)
    for z in (t/2, H-t/2): m.p(A(polstar((W, D, t), (0, 0, z), .035, 3, (0, 0, .01))), "hladka", *c, sh=.12, var=.05, u=u)
    m.p(A(polstar((W, t*1.5, H), (0, hrbet*D*.5, H/2), .05, 3, (0, .05, 0))), "hladka", *c, sh=.18, u=u)
    if zl:
        for x in (-W*.36, W*.36): m.p(A(box((W*.05, t*1.2, H*1.01), (x, hrbet*(D*.5+.05), H/2), 0)), "lesk.kov", ZL, ZL2, sh=0, u=u)
def kniha_ptak():
    """Otevřená kniha, která letí: hřbet podél Y, křídla do stran."""
    m = Model()
    def kridlo(s, w, l, z0, vyp, th, c, mat, n=5, y0=0, sh=0):
        bm = bmesh.new(); T = []; B = []
        for i in range(n+1):
            t = i/n; x = s*(.03+w*t); z = z0+vyp*math.sin(pi*min(1, t*1.05))*(1-.25*t); r = l/2*(1-.03*t*t)
            T.append([bm.verts.new((x, y0+y, z)) for y in (-r, 0, r)]); B.append([bm.verts.new((x, y0+y, z-th)) for y in (-r, 0, r)])
        for i in range(n):
            for j in range(2): bm.faces.new([T[i][j], T[i+1][j], T[i+1][j+1], T[i][j+1]]); bm.faces.new([B[i][j+1], B[i+1][j+1], B[i+1][j], B[i][j]])
            bm.faces.new([B[i][0], B[i+1][0], T[i+1][0], T[i][0]]); bm.faces.new([T[i][2], T[i+1][2], B[i+1][2], B[i][2]])
        for j in range(2): bm.faces.new([B[n][j], B[n][j+1], T[n][j+1], T[n][j]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); m.p(bm, mat, *c, sh=sh, cn=0)
    for s in (-1, 1):
        kridlo(s, .62, .92, 0, .05, .035, ("#ff00ff",), "hladka"); kridlo(s, .55, .82, .085, .10, .075, LIST_, "hladka"); kridlo(s, .50, .80, .13, .19, .014, ("#fff8e4",), "hladka"); kridlo(s, .40, .78, .15, .30, .012, ("#fffaf0",), "hladka")
    m.p(tube([(0, -.47, -.01), (0, .47, -.01)], .055, 6), "hladka", "#ff00ff", sh=0, cn=0); m.p(tube(curve([(0, -.40, .02), (.02, -.62, -.04), (-.03, -.86, .03), (.02, -1.05, -.02)], 3), .025, 4), "hladka", "#e8443a", sh=0, cn=0)
    m.hotovo(ao=.35, dosah=.3, zem=False)
def _vez(seed, n, W0, nakl, hl=True):
    """Věž z knih: každá kniha jinak pootočená, ve hřbetech svítí okna, střechou je otevřená kniha."""
    m = Model(); q = rnd(seed); z = 0; cx = cy = 0
    for i in range(n):
        t = i/n; W = W0*(1-.38*t)*q.uniform(.86, 1.12); D = W*q.uniform(.72, .82); H = q.choice((.42, .55, .72, .95))*W0/2.6; a = q.uniform(-.24, .24)+(pi if False else 0); cx = nakl*math.sin(t*3.0+seed)*W0*.35+q.uniform(-.08, .08); cy = q.uniform(-.06, .06)
        kniha(m, (W, D, H), (cx, cy, z), (0, q.uniform(-.018, .018), a), DESKY[(seed*3+i*5) % 7 if i % 3 else (seed+i) % 7], -1, i % 2 == 0, i)
        if H > .60*W0/2.6 and i > 0:
            for k in ((-.18, .16) if q.random() < .5 else (q.uniform(-.2, .2),)):
                x = k*W; p = Matrix.Rotation(a, 3, "Z") @ Vector((x, -D/2-.10, 0)); okno(m, (cx+p.x, cy+p.y, z+H*.46), W*.11, H*.42, a, ram=(ZL, ZL2))
        z += H
    if hl:
        W = W0*.74; [m.p(move(polstar((W*.78, W*1.05, .09), (s*W*.36, 0, 0), .035, 3), (cx, cy, z+W*.30), (0, s*.72, 0)), "hladka", *DESKY[seed % 7], sh=.1) for s in (-1, 1)]
        for j in range(3): [m.p(move(lat((W*.70, W*.95, .05), (s*W*.33, 0, 0), .02), (cx, cy, z+W*(.24-j*.05)), (0, s*(.74+j*.07), 0)), "papir", *LIST_, sh=.1) for s in (-1, 1)]
        m.p(tube([(cx, cy, z+W*.3), (cx, cy, z+W*.72)], .035, 5), "lesk.kov", ZL, ZL2); m.p(ball(.10, (cx, cy, z+W*.76), 2), "lesk.kov", ZL, ZL2)
    dvere(m, (0, -W0*.45, .0), W0*.24, W0*.44, c=(DR1, DR2)); 
    # žebřík opřený o věž
    for s in (-1, 1): m.p(tube([(W0*.30+s*.17, -W0*.62, 0), (W0*.24+s*.15, -W0*.40, z*.36)], .035, 5), "hladka", DR1, DR2)
    for i in range(12): t = (i+.5)/12; m.p(tube([(W0*.30-.17+(-W0*.06+.02)*t, -W0*.62+W0*.22*t, z*.36*t), (W0*.30+.17+(-W0*.06-.02)*t, -W0*.62+W0*.22*t, z*.36*t)], .025, 4), "hladka", DR1, DR2)
    print("   výška", round(z, 1)); m.hotovo(ao=.6, dosah=.6)
def knizni_vez_1(): _vez(1, 17, 2.8, .7)
def knizni_vez_2(): _vez(4, 22, 2.4, 1.0)
def knizni_vez_3(): _vez(7, 13, 3.4, .4)
def regal_velky():
    """Regál jako skalní stěna: osm polic, žebřík, lampička, římsa."""
    m = Model(); q = rnd(11); W, D, H = 5.2, 1.1, 12.0; n = 8; h = (H-1.0)/n; C = ("#5a2a2c", "#a85a3e")
    m.p(box((W, .12, H), (0, D/2-.06, H/2), 0), "hladka", "#2a1630", "#4a2848", sh=.2)
    for s in (-1, 1): m.p(polstar((.34, D+.12, H), (s*(W/2-.1), 0, H/2), .08, 3, .01), "drevo", *C, sh=.25); m.p(lathe([(.10, H), (.26, H+.12), (.30, H+.34), (.16, H+.56), (.06, H+.66), (.10, H+.74), (0, H+.90)], 10, (s*(W/2-.1), 0, 0)), "lesk.kov", ZL, ZL2)
    for i in range(n+1): m.p(polstar((W-.3, D+.05, .16), (0, 0, .5+i*h), .05, (4, 3, 3)), "drevo", *C, sh=.2)
    m.p(polstar((W+.2, D+.3, .5), (0, 0, .25), .08, 3), "drevo", *C); m.p(move(flat_shape([(-W/2-.1, 0), (W/2+.1, 0), (W/2-.2, .35), (1.0, .55), (.45, 1.05), (-.45, 1.05), (-1.0, .55), (-W/2+.2, .35)], D+.2, .06), (0, 0, H-.35)), "drevo", *C, sh=.15)
    for i in range(n):
        x = -W/2+.32; z = .58+i*h; x1 = W/2-.32
        while x < x1-.12:
            r = q.random()
            if r < .06: x += q.uniform(.2, .5); continue
            if r < .10 and x < x1-.9: [kniha(m, (.72, .8, .17), (x+.42, -.05, z+j*.17), (0, 0, q.uniform(-.1, .1)), DESKY[q.randrange(7)], -1, False) for j in range(q.randrange(2, 5))]; x += .86; continue
            w = q.uniform(.14, .32); hh = h*q.uniform(.62, .86); c = DESKY[q.randrange(7)]; b = box((w*.96, .80, hh), (0, 0, hh/2), 0); nk = -.16 if q.random() < .08 else 0; m.p(move(b, (x+w/2, -.08+q.uniform(-.05, .04), z), (0, nk, 0)), "hladka", *c, var=.08, sh=.25)
            if q.random() < .5: m.p(box((w*.98, .03, hh*.06), (x+w/2, -.50, z+hh*q.choice((.2, .75))), 0), "hladka", ZL, ZL2, sh=0, ao=0)
            x += w+.015
    for s in (-1, 1): m.p(tube([(.6+s*.30, -1.5, 0), (.6+s*.26, -.62, H*.72)], .055, 5), "drevo", DR1, DR2)
    for i in range(20): t = (i+.5)/20; m.p(tube([(.30+.04*t, -1.5+.88*t, H*.72*t), (.90-.04*t, -1.5+.88*t, H*.72*t)], .04, 4), "drevo", DR1, DR2)
    for x, i in ((-1.7, 2), (1.6, 5), (-.6, 6)): z = .5+i*h; m.p(lathe([(.0, z+.28), (.17, z+.30), (.20, z+.42), (.12, z+.62), (0, z+.64)], 8, (x, -.75, 0)), "hladka.svit", "#ff9a2c", "#ffe08a", sh=0, ao=0); m.p(tube([(x, -.5, z+.80), (x, -.75, z+.86), (x, -.75, z+.62)], .03, 5), "lesk.kov", ZL, ZL2)
    m.hotovo(ao=.6, dosah=.6)

# ---------- 5-2 ----------
def ozubi(R, zuby, ri, th, hl=.12, n=6):
    """Ozubený věnec v rovině XZ, tloušťka podél Y."""
    bm = bmesh.new(); N = zuby*n; prf = [0, .15, 1, 1, .15, 0]; V = []
    for i in range(N):
        a = TAU*i/N; ro = R*(1+hl*(prf[i % n]-.5)); V.append([bm.verts.new((r*math.sin(a), y, r*math.cos(a))) for r, y in ((ro, -th/2), (ro, th/2), (ri, th/2), (ri, -th/2))])
    for i in range(N):
        A, B = V[i], V[(i+1) % N]
        for j in range(4): bm.faces.new([A[j], A[(j+1) % 4], B[(j+1) % 4], B[j]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
def natoc_y(bm, loc=(0, 0, 0)): return move(bm, loc, (pi/2, 0, 0))
def kolo_velke():
    """Obří ozubené kolo o poloměru 1 (točí se kolem Y)."""
    m = Model(); m.p(ozubi(1.0, 22, .74, .16, .16), "lesk.kov", "#6a4438", "#c89a5c", sh=.1, ang=40); m.p(ozubi(.79, 40, .70, .24, 0, 2), "lesk.kov", "#4a2c30", "#96684a", sh=.1, ang=40)
    for i in range(6):
        a = TAU*i/6; P0 = lambda r, w: [Vector((r*math.sin(a)+s*w*math.cos(a), 0, r*math.cos(a)-s*w*math.sin(a))) for s in (-1, 1)]; A = P0(.16, .085); B = P0(.45, .045); C = P0(.76, .10); m.p(flat_shape([(v.x, v.z) for v in (A[0], B[0], C[0], C[1], B[1], A[1])], .10, .02, 1), "lesk.kov", "#6a4438", "#b88a54", sh=0)
    m.p(natoc_y(lathe([(0, -.16), (.12, -.16), (.22, -.10), (.24, .0), (.22, .10), (.12, .16), (0, .16)], 20)), "lesk.kov", "#a06a2c", "#ffd878", sh=.1); [m.p(natoc_y(lathe([(0, -.125), (.028, -.12), (.03, -.08)], 7, cap=False), (.84*math.sin(TAU*i/11), 0, .84*math.cos(TAU*i/11))), "lesk.kov", ZL, ZL2, sh=0, ao=0) for i in range(11)]
    m.hotovo(ao=.5, dosah=.25, zem=False)
RIM = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
def cislice(s, h):
    """Římská číslice z tahů pera, vystředěná v rovině XZ."""
    w = {"I": .30*h, "V": .72*h, "X": .74*h}; T = sum(w[c] for c in s); x = -T/2; o = []
    def tah(a, b, t): d = (Vector((b[0]-a[0], 0, b[1]-a[1]))).normalized(); n = Vector((-d.z, 0, d.x))*t/2; return flat_shape([(a[0]+n.x, a[1]+n.z), (b[0]+n.x*.8, b[1]+n.z*.8), (b[0]-n.x*.8, b[1]-n.z*.8), (a[0]-n.x, a[1]-n.z)], .05, 0)
    for c in s:
        k = x+w[c]/2; H = h/2; tl, tn = .17*h, .08*h
        if c == "I": o += [tah((k, H), (k, -H), tl)]
        if c == "V": o += [tah((k-.27*h, H), (k, -H), tl), tah((k+.27*h, H), (k, -H), tn)]
        if c == "X": o += [tah((k-.27*h, H), (k+.27*h, -H), tl), tah((k+.27*h, H), (k-.27*h, -H), tn)]
        x += w[c]
    for z in (h/2, -h/2): o.append(flat_shape([(-T/2, z-.03*h), (T/2, z-.03*h), (T/2, z+.03*h), (-T/2, z+.03*h)], .05, 0))
    return merge(*o)
def mesic_cifernik():
    """Měsíc o poloměru 1, který je ciferníkem. Uzly: tvar (měsíc), rucicka_h, rucicka_m."""
    m = Model(); m.uzel("tvar"); KR = [(-.42, .30, .17), (.36, .42, .11), (.50, -.18, .20), (-.20, -.46, .14), (.08, .12, .09), (-.58, -.16, .09), (.16, -.62, .08)]
    bm = bmesh.new(); N = 72; rr = [0]+list(np.linspace(.08, .97, 15))+[1.0, .99, .9]; R = []
    def vys(x, z, r):
        y = -.26*math.sqrt(max(0, 1-min(1, r)**2*.98))
        for a, b, k in KR: d = math.hypot(x-a, z-b)/k; y += (.045*math.exp(-(d*1.5)**4)-.030*math.exp(-((d-1.05)*5)**2))*min(1, k/.12)
        return y
    for j, r in enumerate(rr): R.append([bm.verts.new((0, vys(0, 0, 0), 0))] if j == 0 else [bm.verts.new((r*math.sin(a), vys(r*math.sin(a), r*math.cos(a), r) if j < 17 else .04+.05*(j-17), r*math.cos(a))) for a in np.linspace(0, TAU, N, False)])
    for A, B in zip(R, R[1:]):
        for i in range(N): j = (i+1) % N; bm.faces.new([A[0], B[i], B[j]] if len(A) == 1 else [A[i], B[i], B[j], A[j]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    def barva(c, n):
        k = 0
        for a, b, r in KR: k = max(k, 1-min(1, (math.hypot(c.x-a, c.z-b)/r)**3))
        return mix(lin("#fff3cc")[:3], lin("#d8b48a")[:3], k*.8)
    m.p(bm, "hladka", shade=barva, u="tvar", sh=0, ao=.6, cn=0)
    m.p(natoc_y(lathe([(.985, .06), (1.03, .02), (1.09, .03), (1.12, .10), (1.10, .17), (1.0, .18)], 72, cap=False)), "lesk.kov", ZL, ZL2, sh=.15); m.p(natoc_y(lathe([(.955, .02), (.975, -.02), (.995, .02)], 72, cap=False), (0, -.03, 0)), "lesk.inkoust", IN1, IN2, sh=0)
    for i in range(12):
        a = TAU*i/12; r = .77; y = -.26*math.sqrt(1-r*r*.98)-.035; m.p(move(move(cislice(RIM[i], .20 if i % 3 else .27), (0, 0, r), (0, 0, 0)), (0, y, 0), (0, a, 0)), "lesk.inkoust", "#1c1030", "#3a2466", sh=0, ao=0)
    for i in range(60):
        if i % 5: a = TAU*i/60; m.p(move(flat_shape([(-.006, .895), (.006, .895), (.006, .935), (-.006, .935)], .04, 0), (0, -.12, 0), (0, a, 0)), "lesk.inkoust", IN1, sh=0, ao=0)
    def ruc(u, L, w, y):
        """Ručička je pero s rozštípnutým hrotem."""
        m.uzel(u, (0, y, 0)); m.p(move(flat_shape([(-w*.35, -.16), (0, -.20), (w*.35, -.16), (w*.45, 0), (w*.35, L*.42), (w*1.0, L*.62), (w*.85, L*.80), (w*.12, L), (0, L*1.04), (-w*.12, L), (-w*.85, L*.80), (-w*1.0, L*.62), (-w*.35, L*.42), (-w*.45, 0)], .035, .006, 1), (0, y, 0)), "lesk.inkoust", "#160c28", "#4a2f86", u=u, sh=0, ao=0)
        m.p(natoc_y(lathe([(0, .022), (w*.24, .022), (w*.24, .03)], 10), (0, y, L*.68)), "hladka.svit", "#ffe9a8", u=u, sh=0, ao=0); m.p(move(flat_shape([(-w*.035, L*.70), (w*.035, L*.70), (w*.02, L*1.0), (-w*.02, L*1.0)], .045, 0), (0, y, 0)), "hladka.svit", "#ffe9a8", u=u, sh=0, ao=0)
    ruc("rucicka_h", .52, .13, -.34); ruc("rucicka_m", .84, .095, -.39); m.p(natoc_y(lathe([(0, .10), (.05, .09), (.08, .04), (.085, -.08)], 16), (0, -.36, 0)), "lesk.kov", ZL, ZL2, u="rucicka_m", sh=0, ao=0)
    m.hotovo(ao=.3, dosah=.2, zem=False)
def vez_stroj():
    """Hodinová věž, která se kroutí k měsíci: patra z knih a kamene, svítící okna, ve zdech soukolí."""
    m = Model(); q = rnd(6); z = 0; W = 3.0; KM = [("#4a3a78", "#8a78c4"), ("#3a2f68", "#7466b4"), ("#5a3f84", "#a088d4")]
    for i in range(9):
        H = q.uniform(1.5, 2.1); w = W*(1-.075*i); m.p(polstar((w, w*.86, H), (0, 0, z+H/2), .10, 3, .03), "cihla", *KM[i % 3], sh=.3); m.p(polstar((w+.42, w*.86+.42, .24), (0, 0, z+H), .07, 3), "hladka", "#8a7cae", "#ddd0ea", sh=.1)
        if i % 3 == 1: [m.p(ozubi(.62, 14, .40, .16, .22) if k == 0 else natoc_y(lathe([(0, -.14), (.16, -.12), (.18, .1), (0, .1)], 10)), "lesk.kov", "#8a5a2c", "#e8b45a", sh=0) if False else m.p(move(ozubi(.62, 14, .38, .18, .22) if k == 0 else box((.95, .1, .12), bev=.02, seg=1) if k == 1 else box((.12, .1, .95), bev=.02, seg=1), (w*.20, -w*.43-.08, z+H*.5)), "lesk.kov", "#8a5a2c", "#e8b45a", sh=0) for k in range(3)]; okno(m, (-w*.24, -w*.43-.02, z+H*.5), .42, .7, 0, ram=(ZL, ZL2))
        else: [okno(m, (x*w, -w*.43-.02, z+H*.5), .42, .72, 0, ram=(ZL, ZL2)) for x in ((-.22, .22) if i % 2 else (0,))]
        z += H+.1
    m.p(lathe([(1.75, z), (1.45, z+.7), (.85, z+1.8), (.40, z+3.0), (.12, z+4.4), (0, z+4.5)], 8), "hladka", "#33235a", "#6a4ab0", sh=.1, ang=30); m.p(ball(.2, (0, 0, z+4.6), 2), "lesk.kov", ZL, ZL2); m.p(tube([(0, 0, z+4.6), (0, 0, z+5.5)], .05, 5), "lesk.kov", ZL, ZL2)
    dvere(m, (0, -1.32, 0), .9, 1.5); hz = z
    m.deform(lambda c: Vector((c.x*math.cos(.05*c.z)-c.y*math.sin(.05*c.z)+.9*math.sin(c.z*.22), c.x*math.sin(.05*c.z)+c.y*math.cos(.05*c.z), c.z))); m.hotovo(ao=.6, dosah=.6)

# ---------- 5-3 ----------
def lampa_stolni():
    """Stolní lampa velká jako slunce. Počátek je v kloubu stínidla, to míří dolů a dopředu."""
    m = Model(); m.p(lathe([(.34, .62), (.52, .60), (.70, .40), (1.0, .05), (1.55, -.62), (1.80, -1.05), (1.86, -1.12), (1.80, -1.14), (1.72, -1.05), (1.48, -.66)], 40, cap=False), "lesk.glazura", "#0f3f46", "#2f9a92", sh=.1); m.p(lathe([(1.50, -.64), (.95, .0), (.64, .34), (0, .42)][::-1], 36, cap=False), "hladka.svit", "#ffd68a", "#fff2cc", sh=0, ao=0)
    m.p(lathe([(1.79, -1.06), (1.90, -1.08), (1.92, -1.15), (1.80, -1.18), (1.76, -1.12)], 40, cap=False), "lesk.kov", ZL, ZL2, sh=0); m.p(lathe([(0, .98), (.12, .96), (.22, .86), (.38, .78), (.40, .60), (.30, .56)], 24, cap=False), "lesk.kov", ZL, ZL2, sh=.1)
    m.p(ball((.50, .50, .56), (0, 0, -.42), 3), "hladka.svit", "#fff6dc", "#ffffff", sh=0, ao=0); m.p(lathe([(.24, .1), (.26, .32), (.2, .4)], 12, cap=False), "lesk.kov", ZL, ZL2, sh=0)
    ruka = curve([(0, .25, .95), (.35, .7, 1.7), (1.5, 1.0, 2.6), (3.0, 1.0, 2.9)], 6); m.p(tube(ruka, .16, 9), "lesk.kov", ZL, ZL2, sh=0); m.p(natoc_y(lathe([(0, -.34), (.30, -.30), (.36, 0), (.30, .30), (0, .34)], 18), (3.0, 1.0, 2.9)), "lesk.glazura", "#0f3f46", "#2f9a92", sh=0)
    for y in (.78, 1.22): m.p(tube([(3.0, y, 2.9), (5.2, y, -1.8), (6.6, y, -4.8)], .13, 8), "lesk.kov", ZL, ZL2, sh=0)
    m.p(merge(*[move(lathe([(.17, -.045), (.21, 0), (.17, .045)], 9, cap=False), (3.35+i*.105, 1.0, 2.15-i*.225), (0, .44, 0)) for i in range(12)]), "lesk.kov", "#7a7488", "#d8d4e4", sh=0, ao=0); m.p(tube([(0, -.1, -1.0), (.0, -.12, -2.0)], .02, 4), "lesk.kov", ZL, ZL2, ao=0); m.p(ball(.10, (0, -.12, -2.05), 1), "lesk.kov", ZL, ZL2, sh=0, ao=0); m.hotovo(ao=.35, dosah=.5, zem=False)
def pero_obri():
    """Násadka s kovovým hrotem. Hrot je v počátku, násadka míří do +Z."""
    m = Model(); bm = bmesh.new(); n = 10; k = 8; R = [[None]*(k+1) for _ in range(n+1)]
    for i in range(n+1):
        t = i/n; z = 1.75*t; w = np.interp(t, [0, .12, .45, .72, 1], [.012, .05, .26, .25, .17]); up_ = np.interp(t, [0, .45, 1], [.1, .75, 1.35])
        for j in range(k+1): a = (j/k-.5)*2*up_; R[i][j] = bm.verts.new((w*math.sin(a)/max(math.sin(min(up_, pi/2)), .3), -w*math.cos(a)*up_*.7+.06*t, z))
    for i in range(n):
        for j in range(k): bm.faces.new([R[i][j], R[i][j+1], R[i+1][j+1], R[i+1][j]])
    g = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.035); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); m.p(bm, "lesk.kov", "#c07a1c", "#ffe08a", sh=0, ang=40)
    m.p(tube([(0, -.135, .10), (0, -.235, .85)], .014, 4), "hladka", "#1a0f28", sh=0, ao=0); m.p(ball((.06, .03, .06), (0, -.245, .90), 2), "hladka", "#1a0f28", sh=0, ao=0)
    m.p(ball((.10, .09, .20), (0, -.03, .10), 2), "lesk.inkoust", "#120a24", "#2a1a54", sh=0, ao=0)
    m.p(lathe([(.15, 1.55), (.20, 1.60), (.21, 1.9), (.19, 1.95)], 18), "lesk.kov", ZL, ZL2, sh=.1); m.p(lathe([(.17, 1.93), (.22, 2.1), (.27, 2.6), (.24, 3.2), (.17, 4.6), (.11, 6.0), (.09, 6.5), (.13, 6.62), (.10, 6.78), (0, 6.82)], 18), "lesk.glazura", "#6a1430", "#e8405a", sh=0); m.p(lathe([(.268, 2.50), (.285, 2.56), (.268, 2.62)], 18, cap=False), "lesk.kov", ZL, ZL2, sh=0)
    m.hotovo(ao=.3, dosah=.3, zem=False)

# ---------- 6-1 ----------
def _znak(telo, tecka, c, z=0, u="tecka"):
    """Znaménko z lesklého inkoustu; tečka dole má vlastní uzel."""
    m = Model(); m.uzel(u, (0, 0, tecka[1])); [m.p(b, "lesk.glazura", *c, sh=.1, ao=.6) for b in telo]; m.p(ball(tecka[0], (0, 0, tecka[1]), 3), "lesk.glazura", *c, u=u, sh=.1, ao=.4); m.hotovo(ao=.4, dosah=.4)
BI = [("#1f2a7a", "#5a7af0"), ("#7a1448", "#f04a86"), ("#0f5a50", "#30c8a0"), ("#4a1f86", "#a86af0"), ("#8a3a10", "#ff9a3c")]
def telo_vykr(H, R, z0=1.15, ohyb=.0, seg=20):
    P_ = [(0, 0), (.16, .02), (.24, .12), (.34, .5), (.55, .80), (.66, .92), (.60, .985), (.36, 1.02), (0, 1.035)]; b = lathe([(r*R/.66, z0+z*H) for r, z in P_], seg); return fn(b, lambda c: Vector((c.x+ohyb*((c.z-z0)/H)**2*H, c.y, c.z)))
def vykricnik_1(): _znak([telo_vykr(3.6, .62, 1.05, .10)], (.42, .42), BI[1])
def vykricnik_2(): _znak([telo_vykr(4.8, .70, 1.15, -.08)], (.48, .48), BI[2])
def vykricnik_3(): _znak([telo_vykr(2.6, .50, .90, .14)], (.36, .36), BI[0])
def otaznik():
    p = curve([(-.72, 0, 3.35), (-.62, 0, 4.0), (.05, 0, 4.45), (.80, 0, 4.0), (.78, 0, 3.25), (.22, 0, 2.65), (.0, 0, 2.05), (.0, 0, 1.45)], 6); n = len(p); r = [np.interp(i/(n-1), [0, .12, .5, .8, 1], [.20, .27, .30, .24, .13]) for i in range(n)]
    m = Model(); m.p(tube(p, r, 14), "lesk.glazura", *BI[3], sh=.05); m.p(ball(r[0]*1.0, p[0], 2), "lesk.glazura", *BI[3], sh=0); m.p(ball(r[-1], p[-1], 2), "lesk.glazura", *BI[3], sh=0); m.uzel("tecka", (0, 0, .95)); m.p(ball(.36, (0, 0, .95), 3), "hladka.svit", "#ffb84a", "#fff0b4", u="tecka", sh=0, ao=0); m.p(lathe([(.62, 0), (.60, .10), (.30, .22), (.26, .52), (.36, .60)], 18), "lesk.glazura", *BI[3], sh=.1); m.hotovo(ao=.35, dosah=.4)
def carka():
    p = curve([(.10, 0, .62), (.30, 0, .42), (.28, 0, .10), (-.10, 0, -.10)], 5); b = [tube(p, [.40, .39, .36, .33, .30, .28, .25, .22, .20, .17, .15, .12, .10, .08, .06, .03][:len(p)], 12), ball(.44, (0, 0, .72), 3)]; m = Model(); [m.p(q, "lesk.glazura", *BI[4], sh=.05) for q in b]; m.hotovo(ao=.3, dosah=.3)

def tecka_mesic():
    """Probuzená tečka: svítící kapka se spokojeným obličejem, poloměr 1, obličej do -Y."""
    m = Model(); b = ball(1.0, (0, 0, 0), 4); m.p(b, "hladka.svit", "#ffc24a", "#fff2c0", sh=0, ao=0); na = lambda x, z: (x, -math.sqrt(max(0, 1.02-x*x-z*z)), z)
    for sx in (-1, 1): p = [na(sx*.36+.17*math.cos(a), .12+.13*math.sin(a)) for a in np.linspace(.1, math.pi-.1, 9)]; m.p(tube(p, [.02]+[.045]*7+[.02], 8), "lesk.glazura", "#2a1250", sh=0, ao=0); m.p(move(ball((.15, .05, .10), (0, 0, 0), 2), na(sx*.56, -.20)), "hladka.svit", "#ff7a6a", sh=0, ao=0)
    p = [na(.20*math.cos(a), -.16+.14*math.sin(a)) for a in np.linspace(math.pi+.1, TAU-.1, 9)]; m.p(tube(p, [.02]+[.04]*7+[.02], 8), "lesk.glazura", "#2a1250", sh=0, ao=0); m.hotovo(ao=0)

# ---------- 6-2 ----------
def tuzka_obri():
    """Tužka se špičkou v počátku, tělo míří do +Z. Délka 9, poloměr .5."""
    m = Model(); N = 6; m.p(lathe([(0, 0), (.035, .02), (.13, .42)], 12, cap=False), "lesk.kov", "#1a1626", "#4a4460", sh=0); bm = bmesh.new(); n = 48; Rk = []
    vln = lambda a: 1.55+.10*math.cos(a*6)+.04*math.sin(a*11)
    hr = lambda a: .5*math.cos(pi/6)/math.cos((a % (pi/3))-pi/6)
    A = [bm.verts.new((.13*math.cos(a), .13*math.sin(a), .42)) for a in np.linspace(0, TAU, n, False)]; B = [bm.verts.new((hr(a)*.985*math.cos(a), hr(a)*.985*math.sin(a), vln(a))) for a in np.linspace(0, TAU, n, False)]
    for i in range(n): j = (i+1) % n; bm.faces.new([A[i], A[j], B[j], B[i]])
    m.p(bm, "hladka", "#c8925a", "#ffe2b4", sh=0, ang=30)
    bm = bmesh.new(); A = [bm.verts.new((hr(a)*math.cos(a), hr(a)*math.sin(a), vln(a)-.01)) for a in np.linspace(0, TAU, n, False)]; B = [bm.verts.new((hr(a)*math.cos(a), hr(a)*math.sin(a), 7.9)) for a in np.linspace(0, TAU, n, False)]
    for i in range(n): j = (i+1) % n; bm.faces.new([A[i], A[j], B[j], B[i]])
    def pruh(c, nn): a = int(((math.atan2(nn.y, nn.x)) % TAU)/(pi/3)); return ("#f0a81c", "#ffd04a")[a % 2]
    m.p(bm, "hladka", shade=pruh, sh=0, ang=25, ao=0)
    m.p(lathe([(.50, 7.85), (.54, 7.88), (.54, 8.02), (.50, 8.05), (.50, 8.22), (.54, 8.25), (.54, 8.38), (.50, 8.42)], 24, cap=False), "lesk.kov", "#8a94a8", "#f0f4ff", sh=0); m.p(lathe([(.47, 8.38), (.49, 8.5), (.49, 8.95), (.42, 9.12), (0, 9.18)], 24), "hladka", "#e86a86", "#ffb0c0", sh=.1); m.hotovo(ao=.25, dosah=.3, zem=False)
if __name__ == "__main__": lib.main({f.__name__: f for f in (kniha_ptak, knizni_vez_1, knizni_vez_2, knizni_vez_3, regal_velky, kolo_velke, mesic_cifernik, vez_stroj, lampa_stolni, pero_obri, vykricnik_1, vykricnik_2, vykricnik_3, otaznik, carka, tecka_mesic, tuzka_obri)})
