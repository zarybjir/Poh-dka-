"""Věci pro kouzlo „změníš písmeno, změníš věc“: kost_velka, vlak, oci_konec, brk_kankal, had_velky, hrad, med_hrnec, kosa, rosa, dlazdice_hvezda, kniha_brana.
Styl: málo dílů, oblé měkké tvary, jasná silueta, čisté barvy s jemným přechodem, jednoduché oválné oči."""
from prostredi_lib import *
import postavy_lib as L
from postavy_lib import Sit, mal, ploch, v3
from prostredi_stavby import pokryj, okno, mix_hex
from prostredi import trava
ZL, ZL2 = "#e0a024", "#ffd95e"; DR1, DR2 = "#8a5230", "#d29a58"; IN1, IN2 = "#241a44", "#473a86"
def dej(m, S, c, mt="hladka", u="", ang=180, ao=1.):
    """Vloží síť z postavy_lib do modelu. c = barva nebo mal(...)."""
    ang = 180 if ang < 30 else ang
    C = (c if callable(c) else mal(c, sum_=0))(S.V, S.normaly()); m.parts.append(dict(V=S.V.copy(), F=[list(f) for f in S.F], C=np.clip(C, 0, 1.2), m=mt, u=u, nrm=None, ang=ang, ao=ao, NO=None))
def tvar(m, f, lo, hi, c, u="", res=.05, pomer=.5): dej(m, L.sit(f, lo, hi, res, pomer), c, "hladka", u)
def natoc_uzly(m, uzly, stred, rz, meritko=1.):
    """Díly uzlů modelované čelem k -Y kolem počátku otočí o rz a posadí do bodu stred (i s klouby)."""
    M = Matrix.Translation(stred) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(meritko, 4); m.deform(lambda v: M @ v, uzly)
    for k in uzly: l, p, r = m.nodes[k]; m.nodes[k] = (M @ l, p, r)
def mal_oko(m, f, x, z, r, u, smer_=(.25, -1, .1), vicko=.15, kuze="#55647f", pohled=(0, 0), rx=.86, off=.006):
    """Jednoduché oválné oko na tělese f: bílý ovál, tmavá zornice s odleskem, víčko v barvě kůže (vicko = kolik oka zakryje, 0 až 1)."""
    s = 1 if x > 0 else -1; k = dict(smer=(s*smer_[0], smer_[1], smer_[2]), stred=(0, 0, 0)); R = 3.; d = L.norm(v3(k["smer"])); h = L.norm(np.cross([0, 0, 1], d)); h = h if h[0] > 0 else -h; w = np.cross(d, h); w = w if w[2] > 0 else -w
    c = L.paprsek(f, v3([[x, -R, z]]), v3([[0, 1., 0]]), 2*R)[0]; X, Z = c @ h, c @ w; a, b = pohled[0]*r, pohled[1]*r
    N = lambda o, i, c, kr=3: dej(m, L.nalep(f, o, off*i, kr, R=1.5, **k), ploch(c), "hladka", u, ao=0)
    N(L.kruh(X, Z, r*rx, r, 24), 1, "#fffaf0"); N(L.kruh(X+a, Z+b, r*.42, r*.52, 18), 2.5, "#2a2030", 2); N(L.kruh(X+a-r*.15, Z+b+r*.20, r*.13, r*.15, 10), 4, "#fffaf0", 1)
    if vicko: aa = np.linspace(math.asin(1-2*vicko), pi-math.asin(1-2*vicko), 16); N([(X+r*rx*1.06*math.cos(q), Z+r*1.06*math.sin(q)) for q in aa], 6, kuze)
# ---------- kost, brk, oči ----------
def kost_velka():
    m = Model(); hl = [L.ell((s*(2.30 if y < 0 else 2.24), y*.36, .43+(.05 if s*y > 0 else 0)), (.45, .40, .42)) for s in (-1, 1) for y in (-1, 1)]
    f = L.un(.16, L.cara([(-2.1, 0, .43), (-1.0, .03, .42), (0, 0, .40), (1.0, -.03, .42), (2.1, 0, .43)], [.37, .335, .325, .335, .37], .1), *hl); KU = []; f0 = f
    for x, y, z, r in ((.56, -.26, .66, .19), (.90, -.28, .68, .23), (1.25, -.26, .66, .19), (-.95, .20, .68, .16), (-1.22, .22, .70, .18), (2.60, -.42, .86, .17), (2.36, -.56, .86, .18), (2.64, -.68, .72, .16), (-2.62, .40, .86, .17), (-2.42, .60, .84, .17)): KU.append((x, y, z, r)); f = L.roz(.03, f, L.ell((x, y, z), r))
    f = L.pru(.03, f, L.rov((0, 0, .005), (0, 0, -1)))
    def barva(P, N, C):
        h = -f0(P); k = L.hlad(.012, .03, h)[:, None]; C = C*(1-k)+L.L3("#e0955f")*k; k = L.hlad(.05, .15, h)[:, None]*.85; C = C*(1-k)+L.L3("#8a4030")*k
        return C
    dej(m, L.sit(f, (-2.9, -.95, -.05), (2.9, .95, 1.0), .065, .5), mal("#f3e3bf", "#b98f6c", "#fff7e0", sum_=.07, fr=3, fn=barva), "hladka")
    for P_ in ([(-1.55, .36), (-1.35, .30), (-1.22, .40), (-1.05, .33)], [(.05, .48), (.20, .40), (.32, .47)]): dej(m, L.obly_pas(f, P_, [.004, .020, .018, .003], .002, stred=(0, 0, 0)), ploch("#a77a5c"), ao=0)
    for a in (38, -38): # náplast do kříže na dříku
        o = L.kruh(0, 0, .30, .085, 28, a, 5); s = (0, -.62, .78); dej(m, L.nalep(f, o, .022 if a > 0 else .034, 5, s, (-.42, -.18, .60), 1.2, .05), mal("#e88a7a", "#c86a62", "#f4a890"), "latka")
    dej(m, L.nalep(f, L.kruh(0, 0, .085, .085, 16, 0, 5), .048, 2, (0, -.62, .78), (-.42, -.18, .60), 1.2), mal("#fff0d8"), "latka", ao=0); m.hotovo(ao=.55, dosah=.5)
def pero(m, osa, W, u="", c=("#4a3a86", "#b8a4f0"), c2=None, od=5, w=.05, th=.012, q=None, L0=.55, sirsi=1.):
    """Řezané pero: osa (body), prapor z tlustých klínků, W = šířka praporu."""
    n = len(osa); q = q or rnd(3); m.p(tube(osa, [w*(1-.8*t)+.004 for t in np.linspace(0, 1, n)], 7), "hladka", "#d8b074", "#fff0cc", sh=0, u=u)
    for s in (-1, 1):
        i = od
        while i < n-1:
            t = (i-od)/(n-1-od); d = (osa[i+1]-osa[i-1]).normalized(); nn = Vector((-d.z, 0, d.x))*s; K = (osa[i+1]-osa[i-1]).length*.5; l = W*math.sin(pi*min(1, t*.78+.16))**.8*(.78 if s > 0 else 1.)*q.uniform(.93, 1.05); p0 = osa[i]; b = [p0-d*K*.55, p0+d*K*.62, p0+d*(K*.7+l*L0)+nn*l*.97, p0+d*(l*L0*.80-K*.25)+nn*l*1.02, p0+d*(-K*.45+l*.14)+nn*l*.5]
            bm = bmesh.new(); y = Vector((0, 1, 0)); T = [th*1.5, th*1.5, th*.45, th*.45, th*1.2]; A = [bm.verts.new(v-y*e) for v, e in zip(b, T)]; B = [bm.verts.new(v+y*e) for v, e in zip(b, T)]; bm.faces.new(A); bm.faces.new(B[::-1]); [bm.faces.new([A[j], B[j], B[(j+1) % 5], A[(j+1) % 5]]) for j in range(5)]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            a = mix_hex(c[0], c[1], t); m.p(bm, "hladka", a, mix_hex(a, (c2 or c)[1], .35), var=.10, sh=0, u=u); i += 1
def brk_kankal():
    """Počátek v úchopu, hrot dole (-0,30), prapor nahoře (+1,0)."""
    m = Model(); m.uzel("kapka", (0, 0, -.300)); osa = curve([(0, 0, -.16), (0, 0, .10), (.015, 0, .36), (.07, 0, .62), (.19, 0, .84), (.36, 0, .98)], 6)
    pero(m, osa, .185, c=("#3b2c74", "#a78cf0"), c2=("#e05a9c", "#ff9ac8"), od=11, w=.024, th=.013)
    m.p(tube([(0, 0, .09-.012*i) for i in range(17)], [.031+.005*(i % 2) for i in range(17)], 9), "latka", "#7a2560", "#d95a8c", sh=0)
    m.p(lathe([(.030, .088), (.040, .095), (.040, .115), (.028, .122)], 10), "kov", ZL, ZL2, sh=0); m.p(lathe([(.026, -.165), (.040, -.150), (.042, -.125), (.030, -.110)], 10), "kov", ZL, ZL2, sh=0)
    m.p(fn(lathe([(.003, -.30), (.017, -.265), (.036, -.215), (.030, -.180), (.022, -.155)], 8), lambda c: Vector((c.x, c.y*.62, c.z))), "kov", "#c98a1c", "#ffe27a", sh=0); m.p(lat((.006, .046, .075), (0, 0, -.235), .001), "hladka", IN1, sh=0, ao=0); m.p(ball((.009, .026, .009), (0, 0, -.196), 1), "hladka", IN1, sh=0, ao=0)
    m.p(lathe([(0, -.385), (.022, -.378), (.032, -.350), (.024, -.318), (.008, -.288), (0, -.272)], 10), "hladka", IN1, "#6a58c8", sh=0, u="kapka"); m.p(ball((.006, .004, .010), (-.012, -.025, -.345), 1), "hladka", "#e6dcff", sh=0, ao=0, u="kapka"); m.hotovo(ao=.35, dosah=.1, zem=False)
def oci_konec():
    """Počátek uprostřed mezi očima, záda v rovině z = 0 (Godot). vicko_*: otočení kolem X o +1,2 zavře, -0,3 otevře (oči koukají šikmo nahoru ke kameře). zornice_*: otočením oko kouká."""
    m = Model(); r = .20; VI = mal("#8a72d8", "#6a54b8", "#a894ec", sum_=0)
    def skor(c, R, e0, e1): return L.plocha(lambda u, v: (lambda e, q: np.stack([R*np.sin(q), -R*np.cos(q)*np.cos(e), R*np.cos(q)*np.sin(e)], 1))(np.radians(e0+(e1-e0)*v), np.radians(-88+176*u)), 16, 8, tl=.020).pos(c)
    for s, n in ((1, "l"), (-1, "p")):
        c = v3((s*.222, 0, 0)); E = L.ell(c, r); [m.uzel(*q) for q in (("oko_"+n, c), ("zornice_"+n, c, "oko_"+n), ("vicko_"+n, c), ("oboci_"+n, c+[0, -.10, .25]))]; e = 34 if s > 0 else 26
        b = ball(r, tuple(c), 3); bmesh.ops.bisect_plane(b, geom=b.verts[:]+b.edges[:]+b.faces[:], plane_co=(0, 0, 0), plane_no=(0, 1, 0), clear_outer=True); bmesh.ops.holes_fill(b, edges=[x for x in b.edges if x.is_boundary], sides=0); m.p(b, "hladka", "#efe6dc", "#fffdf6", u="oko_"+n, sh=.05, ang=60, ao=.4)
        dej(m, L.nalep(E, L.kruh(c[0]-s*.035, .045, .070, .088, 20), .004, 3, stred=(0, 0, 0)), ploch("#2a2030"), "hladka", "zornice_"+n, ao=0); dej(m, L.nalep(E, L.kruh(c[0]-s*.035-.026, .080, .022, .026, 12), .010, 1, stred=(0, 0, 0)), ploch("#fffdf6"), "hladka", "zornice_"+n, ao=0)
        dej(m, skor(c, r+.020, e, 90), VI, "hladka", "vicko_"+n); dej(m, skor(c, r+.034, 64, 92), VI, "hladka", "oko_"+n)
        dej(m, L.hadice([(s*.09, -.12, .270+.05*(s < 0)), (s*.23, -.15, .310+.05*(s < 0)), (s*.38, -.09, .245+.03*(s < 0))], [.030, .042, .026], 9, 5), mal("#4a3a86", "#3a2c6c", "#6a58b0", sum_=0), "hladka", "oboci_"+n)
    m.hotovo(ao=.35, dosah=.12, zem=False)

# ---------- vlak ----------
VL = ("#4d5f80", "#8fa2bd")
def kolo(m, u, x, R, y, c=("#a8322c", "#e8604a"), n=6):
    m.uzel(u, (x, 0, R)); m.p(move(lathe([(.035, -y), (.035, y)], 6), (x, 0, R), (pi/2, 0, 0)), "kov", "#4d4a78", "#8c8cc4", u=u, sh=0)
    for s in (-1, 1):
        D = lambda b: move(b, (x, s*y, R), (pi/2*s, 0, 0)); m.p(D(lathe([(R*.74, -.045), (R*.97, -.045), (R, -.02), (R, .03), (R*.95, .05), (R*.76, .05), (R*.74, -.045)], 18, cap=False)), "hladka", *c, u=u, sh=.1, ang=30); m.p(D(lathe([(R*.80, .046), (R*.86, .058), (R*.92, .046)], 18, cap=False)), "hladka", ZL, ZL2, u=u, sh=0)
        m.p(D(kolem(lambda i: lat((R*.78, R*.20, .05), (R*.40, 0, .005), .012), n)), "hladka", "#d8942c", "#ffd267", u=u, sh=.05, var=.06); m.p(D(lathe([(R*.24, -.05), (R*.26, .045), (R*.18, .075), (0, .085)], 10)), "hladka", *c, u=u, sh=0, ang=30)
def vlci_hlava(m, st, rz, k):
    """Řezaná vlčí hlava čelem k -Y kolem počátku, pak posazená do bodu st. Uzly hlava, celist, usi_l, usi_p, oko_l, oko_p."""
    U = ["hlava", "celist", "usi_l", "usi_p", "oko_l", "oko_p"]; m.uzel("hlava", (0, .12, 0)); m.uzel("celist", (0, -.10, -.16), "hlava")
    f = L.un(.10, L.ell((0, 0, .06), (.47, .42, .40)), L.obe(.05, L.ell((.27, -.10, -.12), (.24, .24, .20))), L.kap((0, -.25, -.02), (0, -.70, -.07), .225, .165), L.obe(.05, L.kap((.10, -.26, .24), (.30, -.18, .28), .10, .07)))
    fk = L.pru(.02, f, L.rov((0, 0, -.13), (0, -.10, -1))); 
    def b(P, N, C): # malovaný světlý čumák a tváře s ostrou hranou
        q = (P[:, 2] < .02-.35*np.clip(-P[:, 1]-.30, -.2, 1)+.42*np.abs(P[:, 0])*(np.abs(P[:, 0]) > .12)-.05) & (P[:, 1] < .05); return np.where(q[:, None], L.L3("#e9e0cd")*(1-.12*np.clip(-N[:, 2:3], 0, 1)), C)
    tvar(m, fk, (-.62, -1.0, -.45), (.62, .55, .6), mal("#6b7d9c", "#46536f", "#93a6c2", fn=b), "hlava", .035, .45)
    j = L.pru(.02, L.un(.06, L.ell((0, -.18, -.20), (.31, .28, .15)), L.kap((0, -.22, -.17), (0, -.60, -.15), .19, .13)), L.rov((0, 0, -.150), (0, -.10, 1))); tvar(m, j, (-.4, -.85, -.45), (.4, .15, .0), mal("#e9e0cd", "#a89a92", sum_=.05, fn=lambda P, N, C: np.where((N[:, 2:3] > .8), L.L3("#a83a48"), C)), "celist", .032, .45)
    for s in (1, -1):
        for y, z, h in ((-.60, -.12, .09),): m.p(move(lathe([(.028, 0), (.024, h*.5), (.004, h)], 5), (s*.115, y, -.150)), "hladka", "#f4e6c4", "#fffaf0", u="celist", sh=0)
        for i, (a, z, l) in enumerate(((.38, .00, .20), (.36, -.20, .22))): dej(m, L.pramen([(s*a, .02, z), (s*(a+l*.6), .06, z-.05), (s*(a+l), .08, z-.13)], .15, .5, (0, .0, 0), 8, 3), mal(("#8fa2bd", "#e9e0cd", "#e9e0cd")[i], "#5a6a88" if not i else "#b8aca0"), "hladka", "hlava", 20)
        n = "l" if s > 0 else "p"; o = v3((s*.27, .05, .36)); m.uzel("usi_"+n, o, "hlava"); E = [(-.17, -.06), (-.12, .20), (.04, .50), (.15, .22), (.17, -.06)]; T = lambda S: S.pos(o, (8, s*14, -s*20)); dej(m, T(L.deska(obrys([(x*s, z) for x, z in E], 3), .13, .03)), mal(VL[0], None, "#93a6c2"), "hladka", "usi_"+n, 20); dej(m, T(L.deska(obrys([(x*s*.58, z*.62+.03) for x, z in E], 3), .03, .006, (0, -.062, 0))), mal("#d98a86", "#b06a70"), "hladka", "usi_"+n, 20)
        c = L.paprsek(f, v3([[s*.20, -3, .19]]), v3([[0, 1., 0]]), 4.)[0]; m.uzel("oko_"+n, c, "hlava"); mal_oko(m, f, s*.205, .165, .125, "oko_"+n, smer_=(.55, -1, .35), vicko=.36 if s > 0 else .28, kuze="#4d5f80", pohled=(s*.04, -.08))
        dej(m, L.obly_pas(f, [(s*.08, .335+.05*(s > 0)), (s*.22, .355+.075*(s > 0)), (s*.38, .285+.03*(s > 0))], [.028, .046, .015], .02, (s*.2, -1, .3), stred=(0, 0, 0)), mal("#36435e", sum_=0), "hladka", "hlava", 25)
    dej(m, L.elip((0, -.86, .03), (.115, .085, .085), sub=2), mal("#2a2030", "#1a1420", "#5a4a60"), "hladka", "hlava", 30); natoc_uzly(m, U, st, rz, k)
def vlak():
    m = Model(); M1, M2 = "#a8322c", "#e8604a"
    # vagonek: podlaha y = 0,55, x -0,95 až 0,95, uvnitř 1,9 x 1,32
    m.p(polstar((1.86, .86, .15), (0, 0, .42), .04, 3), "hladka", *VL)
    for i in range(7): m.p(prkno((.262, 1.48, .075), (-.81+i*.27, 0, .5125), .02, i, amp=.004), "drevo", "#c98a4b", "#e8b26a", var=.12, sh=.05)
    for s in (-1, 1):
        for x in (-.88, -.30, .30, .88): m.p(move(lathe([(.045, .54), (.045, .62), (.028, .66), (.044, .76), (.028, .86), (.045, .92), (.045, .98)], 8), (x, s*.70, 0)), "hladka", ZL, ZL2, sh=.05, ang=30)
        m.p(tube([(x, s*.70, .985+.035*math.cos(x*5.4)) for x in np.linspace(-.95, .95, 13)], .046, 7), "hladka", M1, M2, sh=0, ang=35); [m.p(ball((.075, .06, .075), (x, s*.70, .985), 1), "hladka", ZL, ZL2, sh=0) for x in (-.96, .96)]
        m.p(lat((1.86, .05, .17), (0, s*.715, .60), .02), "hladka", M1, M2, sh=.1); m.p(merge(*[move(hvezda(.065, .035, 5, .02, 0), (x, s*.745, .60)) for x in (-.6, 0, .6)]), "hladka", ZL2, sh=0, ao=0)
    for i, x in enumerate((-.62, 0, .62)): kolo(m, f"kolo_{i+1}", x, .22, .55, (M1, M2), 5)
    m.p(tube([(.90, 0, .42), (1.05, 0, .38), (1.22, 0, .42)], .05, 7), "kov", "#4d4a78", "#9a9ad0"); m.p(ball((.075, .075, .075), (1.05, 0, .39), 1), "kov", ZL, ZL2)
    # ocas místo koncové lucerny
    m.uzel("ocas", (-.92, 0, .42)); TA = [(-.90, 0, .42), (-1.04, -.08, .34), (-1.13, -.24, .33), (-1.16, -.42, .44), (-1.12, -.54, .62)]; T = L.krivka(TA, 2); RR = np.interp(np.linspace(0, 1, len(T)), [0, .3, .65, .85, 1], [.06, .11, .15, .12, .02])
    for i in range(0, len(T)-1): a, b = T[i], T[i+1]; dej(m, L.hadice([a-(b-a)*.12, a+(b-a)*.6, b+(b-a)*.35], [RR[i]*.9, (RR[i]+RR[i+1])*.56, RR[i+1]*.72], 7, 1, False), mal("#e9e0cd" if i > 5 else (VL[0] if i % 2 else "#7486a6"), None), "hladka", "ocas", 25)
    # lokomotiva
    m.p(polstar((1.72, .84, .17), (2.00, 0, .49), .04, 3), "hladka", *VL); [kolo(m, f"kolo_{i+4}", x, R, .60, (M1, M2), n) for i, (x, R, n) in enumerate(((1.50, .34, 7), (2.10, .23, 5), (2.60, .23, 5)))]
    m.p(polstar((.74, 1.08, .08), (1.50, 0, .60), .03, 3), "hladka", "#c98a4b", "#e8b26a")
    for s in (-1, 1): # budka: boky s vyřezaným půlměsícem, sloupky, okno
        m.p(polstar((.68, .08, .52), (1.50, s*.50, .88), .03, 3), "hladka", M1, M2, sh=.15); [m.p(lat((.09, .09, .56), (x, s*.50, 1.38), .02), "hladka", M1, M2, sh=0) for x in (1.21, 1.79)]; m.p(lat((.72, .11, .06), (1.50, s*.505, 1.14), .02), "hladka", ZL, ZL2, sh=0)
        O = [(.17*math.cos(a), .17*math.sin(a)) for a in np.linspace(.75, TAU-.75, 14)]+[(.055+.115*math.cos(a), .125*math.sin(a)) for a in np.linspace(TAU-1.05, 1.05, 10)]; m.p(move(flat_shape(O, .03, 0), (1.47, s*.548, .90)), "hladka", ZL, ZL2, sh=0, ao=0)
    m.p(polstar((.08, 1.0, .52), (1.82, 0, .88), .03, 3), "hladka", M1, M2); st = lambda c: Vector((c.x, c.y, c.z-.34*(c.y/.68)**2+.02*math.sin(c.x*9))); [m.p(fn(polstar((.94, .20, .09), (1.50, -.55+i*.22, 1.84), .03, (3, 3, 3)), st), "hladka", "#3b4c6c", "#6f84a6", var=.12, sh=.05) for i in range(6)]
    for i in range(12): a = TAU*i/12; m.p(move(natoc(lat((.66, .235, .07), (0, 0, .40), .02), (0, 0, 0), (a, 0, 0)), (2.14, 0, 1.02)), "hladka", *VL, var=.10, sh=.05)
    m.p(move(lathe([(0, -.32), (.38, -.32), (.38, .32), (0, .32)], 14), (2.14, 0, 1.02), (0, pi/2, 0)), "hladka", *VL)
    for x in (1.90, 2.38): m.p(move(lathe([(.43, -.035), (.462, -.02), (.462, .02), (.43, .035)], 24, cap=False), (x, 0, 1.02), (0, pi/2, 0)), "kov", ZL, ZL2, sh=.05)
    for x in (2.05, 2.4): m.p(polstar((.12, .5, .2), (x, 0, .63), .03, 3), "hladka", *VL)
    # komín = noční čepička, zvonek = bambule
    N = 9; pr_ = lambda t: float(np.interp(t, [0, .12, .45, .85, 1.], [.20, .155, .175, .26, .27])); ohyb = lambda c: Vector((c.x-.22*max(0, c.z-1.42)**1.6, c.y-.10*max(0, c.z-1.42)**1.5, c.z)); PR = [("#35549a", "#5f86cc"), ("#f0e2c4", "#fff6e0")]
    for i in range(N): a, b = i/N, (i+1)/N; m.p(fn(lathe([(pr_(a)*1.0, 1.42+.78*a), ((pr_(a)+pr_(b))/2+.022, 1.42+.78*(a+b)/2), (pr_(b)*1.0, 1.42+.78*b)], 16, cap=False), ohyb), "latka", *PR[i % 2], sh=0)
    m.p(fn(lathe([(.27, 2.18), (.305, 2.20), (.31, 2.25), (.27, 2.28), (.21, 2.26), (.19, 2.12), (0, 2.08)], 16), ohyb), "latka", *PR[1], sh=0); m.p(fn(lathe([(.20, 2.245), (.18, 2.16), (0, 2.15)], 14), ohyb), "hladka", "#3a3040", sh=0)
    k = ohyb(Vector((-.0, -.29, 2.24))); m.uzel("bambule", Vector((2.16, 0, 0))+k); dej(m, L.hadice([k, k+Vector((-.03, -.10, -.03)), k+Vector((-.05, -.15, -.22))], .028, 6, 4), mal(PR[1][0]), "latka", "bambule"); m.p(wobble(ball(.105, k+Vector((-.05, -.15, -.30)), 2), .03, 9), "latka", "#c8402f", "#ff7a5a", u="bambule", sh=.05)
    for q in m.parts[-(N+4):]: q["V"] = q["V"]+np.array([2.16, 0, 0])
    m.p(lathe([(.09, 1.42), (.10, 1.47), (.06, 1.52), (.13, 1.58), (.15, 1.66), (.11, 1.76), (.03, 1.80), (.035, 1.84), (0, 1.87)], 12, (1.93-.0, 0, .0)), "kov", ZL, ZL2, sh=.05)
    for s in (-1, 1): # tlapky místo nárazníků
        tvar(m, L.un(.05, L.kap((2.70, s*.27, .46), (2.86, s*.32, .24), .13, .14), L.ell((2.92, s*.32, .16), (.20, .19, .14)), *[L.ell((3.07, s*.32+y, .13), (.085, .070, .09)) for y in (-.12, 0, .12)]), (2.4, s*.32-.35, .0), (3.4, s*.32+.35, .65), mal(VL[1], VL[0], sum_=.05, fn=lambda P, N, C: np.where((P[:, 0] > 2.84)[:, None], L.L3("#e9e0cd")*(1-.3*(P[:, 2:3] < .07)), C)), "", .036, .45)
    vlci_hlava(m, (2.52, 0, 1.14), math.radians(46), .92); m.hotovo(ao=.55, dosah=.4)

# ---------- had a hrad ----------
HZ = ("#2f7a3c", "#6cc04f"); HZ2 = ("#1f5a3a", "#3f9a4a"); HP = ("#e0a024", "#ffe07a")
def had_velky():
    """Jedna hladká zvlněná hadice (telo), hlava leží na polštáři a kouká ke kameře (-X+Z)."""
    m = Model(); osa = L.krivka([(3.30, -1.32, .62), (3.68, -.80, .62), (3.78, -.12, .60), (3.30, .52, .60), (2.45, .52, .60), (1.70, -.08, .60), (.90, -.62, .60), (.05, -.44, .60), (-.70, .26, .58), (-1.55, .55, .55), (-2.35, .12, .47), (-3.05, -.38, .36), (-3.75, -.22, .24), (-4.52, .20, .10)], 8); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(osa, axis=0), axis=1))]); D = d[-1]; m.uzel("telo", (0, 0, 0)); K = 18; g, y, bi = (L.L3(c) for c in ("#52b83e", "#ffd84a", "#fbeeb4")); g0 = L.L3("#2c8a3e")
    S = L.hadice(osa, list(np.interp(np.linspace(0, 1, 40), [0, .10, .45, .65, .85, 1], [.44, .56, .60, .54, .30, .03])), K, 1, False); tt = np.array([d[np.argmin(((osa-p)**2).sum(1))] for p in S.V]); zo = np.array([osa[np.argmin(((osa-p)**2).sum(1)), 2] for p in S.V])
    def barva(P, N): # zelená s širokými žlutými pruhy na hřbetě, světlé bříško
        t = (L.hlad(-.6, .7, N[:, 2]))[:, None]; C = g0*(1-t)+g*t; k = (L.hlad(.30, .55, np.cos(tt*TAU/1.18))*L.hlad(-.15, .15, N[:, 2])*(tt > .9))[:, None]; C = C*(1-k)+y*k; k = L.hlad(-.35, -.60, N[:, 2])[:, None]; return C*(1-k)+bi*.85*k
    dej(m, S, barva, "hladka", "telo"); PO = fn(polstar((1.75, 1.40, .40), (0, 0, .19), .18, 6, (0, 0, .06)), lambda c: Vector((c.x*(1+.10*abs(c.y/.7)**3), c.y*(1+.10*abs(c.x/.87)**3), max(0, c.z-.10*math.exp(-(c.x**2+(c.y-.1)**2)*3))))); m.uzel("polstar", (0, 0, 0)); m.p(PO, "latka", "#c8506e", "#ff9ab0", u="polstar", sh=.15, ang=180)
    U = ["hlava", "jazyk", "oko_l", "oko_p", "polstar"]; m.uzel("hlava", (0, .45, .62)); m.uzel("jazyk", (0, -.78, .52), "hlava"); f = L.un(.22, L.ell((0, .10, .72), (.66, .60, .46)), L.ell((0, -.44, .62), (.52, .48, .32)), L.obe(.10, L.ell((.30, -.06, 1.04), (.24, .24, .21))))
    tvar(m, f, (-.85, -1.1, .15), (.85, .85, 1.45), mal("#52b83e", "#2c8a3e", "#7ad452", z=(.25, 1.25), sum_=0, fn=lambda P, N, C: (lambda k: C*(1-k)+bi*k)(L.hlad(.50, .42, P[:, 2]+.10*P[:, 0]**2)[:, None])), "hlava", .055, .5)
    dej(m, L.obly_pas(f, [(-.40, .60), (-.24, .50), (0, .47), (.24, .50), (.40, .60)], [.014, .026, .028, .026, .014], .0, stred=(0, 0, 0)), ploch("#1f5a34"), "hladka", "hlava", ao=0)
    m.p(tube(curve([(.04, -.80, .50), (.05, -1.00, .47), (.07, -1.13, .33), (.08, -1.16, .18)], 4), [.075]*13, 8), "hladka", "#e84a5a", "#ff7a80", u="jazyk", sh=0); [m.p(tube([(.08, -1.155, .22), (.08+s*.08, -1.17, .10), (.08+s*.17, -1.20, .04)], [.070, .055, .022], 8), "hladka", "#e84a5a", "#ff7a80", u="jazyk", sh=0) for s in (-1, 1)]
    for s, n in ((1, "l"), (-1, "p")): c = L.paprsek(f, v3([[s*.30, -3, 1.04]]), v3([[0, 1., 0]]), 4.)[0]; m.uzel("oko_"+n, c, "hlava"); mal_oko(m, f, s*.31, 1.03, .185, "oko_"+n, (.18, -1, .55), .48 if s > 0 else .42, "#3a9a3c", (s*-.05, -.20), .92, off=.008); dej(m, L.nalep(f, L.kruh(s*.13, .72, .028, .040, 10), .006, 1, stred=(0, 0, 0)), ploch("#1f5a34"), "hladka", "hlava", ao=0); dej(m, L.nalep(f, L.kruh(s*.46, .66, .10, .07, 14), .006, 2, (s*.45, -1, .1), (0, 0, 0)), ploch("#ff9a8a"), "hladka", "hlava", ao=0)
    natoc_uzly(m, U, (3.22, -1.42, 0), math.radians(-45), .98); m.hotovo(ao=.45, dosah=.5)
def prapor(m, u, p, h=.9, L_=.95, w=.42, s=1, c=(("#2f7a3c", "#6cc04f"), ("#f0c040", "#ffe68a")), tyc=True):
    """Vlnící se pruhovaný praporek s dvěma cípy (hadí jazyk); uzel u žerdi se může natáčet kolem svislé osy."""
    p = Vector(p); m.uzel(u, p); m.p(tube([p-Vector((0, 0, .06)), p+Vector((0, 0, h))], .032, 6), "hladka", DR1, DR2); m.p(ball(.065, p+Vector((0, 0, h+.03)), 1), "kov", ZL, ZL2); nx, ny = 10, 6; V = [[p+Vector((s*(.02+L_*i/nx*(1-.30*max(0, i-6)/4*(1-abs(k-3)/3))), .10*math.sin(i*1.05)*(i/nx)**.7, h*.97-w*k/ny*(1-.10*i/nx)-.10*(i/nx)**2)) for k in range(ny+1)] for i in range(nx+1)]
    for z in (0, 1):
        bm = bmesh.new()
        for d in (-.011, .011): X = [[bm.verts.new(v+Vector((0, d, 0))) for v in r] for r in V]; [bm.faces.new([X[i][k], X[i][k+1], X[i+1][k+1], X[i+1][k]][::1 if d*s < 0 else -1]) for i in range(nx) for k in range(ny) if (k // 2) % 2 == z]
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS"); m.p(bm, "latka", *c[z], u=u, sh=.1, ang=180, ao=.5)
def hrad():
    """Ochoz y = 2,0; x -2,1 až 2,1; chodí se v pruhu z -0,3 až +1,75 (Godot). Schody po 0,25 m."""
    m = Model(); ZD, ZD2 = "#f0bd78", "#ffe9b0"; KP, KP2 = "#a3927a", "#e8d8b4"; YS, YH = -1.95, .35; YC = (YS+YH)/2; W = YH-YS
    m.p(polstar((4.2, 3.9, 1.90), (0, .02, .95), .06, 4), "cihla", ZD, ZD2, sh=.3); m.p(polstar((4.34, 4.0, .14), (0, .02, 1.93), .04, 3), "hladka", KP, KP2, sh=.1); m.p(polstar((4.36, 4.02, .30), (0, .02, .14), .07, 3), "hladka", KP, KP2, var=.05)
    for s in (-1, 1): # schody: 7 stupňů + ochoz
        for k in range(7): z = 2-.25*(k+1); x = 2.1+.343*(k+.5); m.p(polstar((.36, W, z), (s*x, YC, z/2), .035, 3), "cihla", ZD, ZD2, sh=.25, var=.05); m.p(polstar((.385, W+.06, .07), (s*(x-.01), YC, z-.034), .025, 3), "hladka", KP, KP2, var=.06, sh=0)
        # koberec = hadí jazyk
        for k in range(8):
            z = 2-.25*k; x = 2.1+.343*(k-.5) if k else 1.95; xx = .37 if k else .36
            m.p(lat((xx, .84, .02), (s*x, YC, z+.012), .006), "latka", "#b02a3a", "#e8584a", sh=0); m.p(lat((.02, .84, .25), (s*(x+xx/2), YC, z-.125), .006), "latka", "#9a2434", "#d04a44", sh=0); [m.p(lat((xx, .05, .024), (s*x, YC+q*.36, z+.012), .006), "latka", ZL, ZL2, sh=0) for q in (-1, 1)]
        for q in (-1, 1): m.p(lat((.05, .05, .0), (0, 0, 0), .0) if 0 else move(flat_shape([(0, -.02*1), (0, .42), (.26, .50), (.45, .70), (.32, .32), (.20, .02)] if q > 0 else [(0, .02), (.20, -.02), (.32, -.32), (.45, -.70), (.26, -.50), (0, -.42)], .02, 0), (0, 0, 0), (-pi/2, 0, 0)), "latka", "#b02a3a", "#e8584a", sh=0); q_ = m.parts[-1]; q_["V"] = np.array([[s*(4.42+x), YC+y, .012+z] for x, y, z in q_["V"]]); q_["F"] = q_["F"] if s > 0 else [f[::-1] for f in q_["F"]]
        for y in (YS+.02,): # sloupky dole u schodů
            m.p(lathe([(.17, 0), (.19, .08), (.13, .14), (.12, .52), (.18, .58), (.18, .66), (.08, .70)], 10, (s*4.33, y-.10, 0)), "hladka", KP, KP2, ang=35); m.p(ball(.14, (s*4.33, y-.10, .80), 2), "hladka", *HZ)
        for k in range(1, 7): z = 2-.25*k; m.p(polstar((.13, .13, .34), (s*(2.1+.343*(k-.5)), YS-.02, z+.10), .03, 3), "hladka", KP, KP2, var=.05, sh=.1)
        m.p(tube([(s*(2.1+.343*(k-.5)), YS-.02, 2.32-.25*k) for k in (0, 1, 2, 3, 4, 5, 6, 6.6)], .065, 7), "hladka", *HZ, sh=0, ang=30)
    m.p(lat((4.0, .84, .02), (0, YC, 2.012), .006), "latka", "#b02a3a", "#e8584a", sh=0); [m.p(lat((4.0, .05, .024), (0, YC+q*.36, 2.012), .006), "latka", ZL, ZL2, sh=0) for q in (-1, 1)]
    for i in range(6): m.p(polstar((.42, .20, .30), (-1.80+i*.72, YS-.01, 2.13), .045, 3), "hladka", KP, KP2, var=.06, sh=.12)
    for i in range(9): m.p(lat((.16, .18, .16), (-1.92+i*.48, YS-.05, 1.80), .035), "hladka", KP, KP2, sh=0)
    # průčelí: brána = hadí pusa se zoubky, svítící okna
    yf = YS+.02; ob = lambda w, h, z0, n=9: [(-w, z0), (w, z0), (w, z0+h)]+[(w*math.cos(a), z0+h+w*.8*math.sin(a)) for a in np.linspace(0, pi, n)[1:-1]]+[(-w, z0+h)]; m.p(move(flat_shape(ob(.52, .62, .02), .06, 0), (0, yf-.02, 0)), "hladka", "#4a1c30", "#7a2c40", sh=0)
    for i in range(9): a = pi*i/8; m.p(natoc(polstar((.20, .20, .24), (.62*math.cos(a), yf-.06, .66+.52*math.sin(a)), .035, 3), (.62*math.cos(a), yf-.06, .66+.52*math.sin(a)), (0, -a, 0)), "hladka", *HZ, var=.12, sh=.05)
    for s in (-1, 1): [m.p(polstar((.20, .20, .27), (s*.62, yf-.06, .17+.28*i), .035, 3), "hladka", *HZ, var=.12, sh=.05) for i in range(2)]; m.p(move(lathe([(.075, 0), (.05, -.13), (.0, -.27)], 6, cap=False), (s*.26, yf-.09, 1.08)), "hladka", "#f4e6c4", "#fffaf0", sh=0)
    m.p(move(flat_shape([(-.16, .02), (.16, .02), (.13, .30), (.24, .56), (.10, .50), (0, .36), (-.10, .50), (-.24, .56), (-.13, .30)], .05, .01), (0, yf-.05, 0)), "latka", "#c8303c", "#ff7a6a", sh=0)
    for s in (-1, 1): okno(m, (s*1.36, yf-.03, 1.06), .50, .52, 0, ram=(DR1, DR2), okenice=HZ, truhlik=("#b8442e", "#ee8a5a"), seed=3+s, srdicko="#ffe07a")
    # věže s hadíma očima
    TY = 1.18; R = .74
    for s, n in ((-1, 1), (1, 2)):
        X = s*1.34; ZV = 3.55+.22*(s > 0); m.p(lathe([(R+.08, 1.98), (R+.06, 2.12), (R, 2.24), (R-.03, ZV-.35), (R+.02, ZV-.22), (R+.14, ZV-.05), (R+.16, ZV+.10), (R+.05, ZV+.12)], 22, (X, TY, 0)), "cihla", ZD, ZD2, sh=.2); m.p(move(kolem(lambda i: tube([(R-.06, 0, ZV-.42), (R+.07, 0, ZV-.24), (R+.13, 0, ZV-.06)], [.05, .06, .07], 5), 14), (X, TY, 0)), "hladka", KP, KP2, sh=0)
        HS = 1.45; prf = lambda v: (R+.26)*(1-v)**1.15+.03; kr = lambda c, X=X, s=s, ZV=ZV: Vector((X+c.x+s*.10*max(0, c.z-ZV)**1.6, TY+c.y, c.z)); Z0 = ZV+.10; m.p(fn(lathe([(prf(v)*.96, Z0+HS*v) for v in np.linspace(0, 1, 7)], 18), kr), "hladka", "#1f4a30", "#2f7a3c"); pokryj(m, lambda u, v: kr(Vector((prf(v)*math.cos(TAU*u), prf(v)*math.sin(TAU*u), Z0+HS*v))), lambda j: max(6, round(15*(1-j/6*.80))), 6, [HZ, HZ2, ("#4f9a3a", "#a4d850")], "tasky", .05, seed=n, uzav=True); m.p(tube([kr(P(prf(0)+.02, a, Z0-.02)) for a in np.linspace(0, TAU, 25)], .055, 5, False), "hladka", ZL, ZL2, sh=0)
        prapor(m, f"praporek_{n}", kr(Vector((0, 0, Z0+HS-.05))), .85, .95, .42, 1); ze = 2.92; F = L.kap((X, TY, 0), (X, TY, 9), R-.012) # oko
        for rr, i, c in ((.33, 0, "#7a4a2a"), (.27, 1, None), (.0, 2, None)):
            if i == 0: m.p(move(lathe([(.25, -.05), (.34, -.04), (.36, .04), (.27, .07)], 20, cap=False), (X, TY-R+.02, ze), (pi/2, 0, 0)), "hladka", *HZ, sh=0, ang=35)
            elif i == 1: m.p(move(lathe([(0, .03), (.28, .03)], 18, cap=False), (X, TY-R+.02, ze), (pi/2, 0, 0)), "hladka.svit", "#f09a30", "#ffdc78", sh=0, ao=0); q_ = m.parts[-1]; q_["F"] = [f if np.cross(q_["V"][f[1]]-q_["V"][f[0]], q_["V"][f[2]]-q_["V"][f[0]])[1] < 0 else f[::-1] for f in q_["F"]]
            else: m.p(ball((.055, .03, .20), (X+.02, TY-R-.02, ze-.03), 2), "hladka", "#2a2030", sh=0, ao=0)
        m.p(move(flat_shape([(.31*math.cos(a), .31*math.sin(a)) for a in np.linspace(.12+.22*(s > 0), pi-.12-.0*(s > 0), 12)], .10, .02), (X, TY-R-.02, ze)), "hladka", *HZ2, sh=0, ang=30)
    m.p(polstar((1.5, .34, 1.02), (0, 1.36, 2.45), .05, 3), "cihla", ZD, ZD2); m.p(polstar((1.5, .44, .12), (0, 1.36, 2.98), .04, 3), "hladka", KP, KP2); [m.p(polstar((.26, .40, .24), (-.44+i*.44, 1.36, 3.14), .04, 3), "hladka", KP, KP2, var=.06) for i in range(3)]
    m.p(move(flat_shape([(-.30, 2.92), (.30, 2.92), (.30, 2.28), (0, 2.08), (-.30, 2.28)], .04, 0), (0, 1.16, 0)), "latka", *HZ, sh=0); sx = [(-.0+.14*math.sin(t*5.2+.4)*(1-.25*t), 1.125, 2.32+.48*t) for t in np.linspace(0, 1, 15)]; m.p(tube(sx, [.012]+[.034]*12+[.045, .03], 6), "hladka", ZL2, sh=0, ao=0)
    trava(m, 7, .24, .36, .06, 2, loc=(-3.2, .75, 0)); trava(m, 7, .24, .34, .06, 4, loc=(3.0, .8, 0)); m.p(merge(*[ball((.42, .38, .36), (s*x, y, .28), 2) for s in (-1, 1) for x, y in ((2.55, .95), (2.95, 1.25))]), "listi", "#2f7a3c", "#8fd050", ang=180); m.hotovo(ao=.55, dosah=.6)

# ---------- drobnější proměny ----------
def med_hrnec():
    """Hrnec s okrajem v 1,35 m, med přetéká do 1,6 m, naběračka je samostatný uzel, na medu se válí přejedená včela."""
    m = Model(); H1, H2 = "#c8641e", "#f0a050"; GL = ("#7a3a5a", "#b8668a"); r = lambda z: float(np.interp(z, [0, .12, .35, .62, .90, 1.10, 1.22, 1.35], [.40, .52, .665, .715, .665, .555, .53, .585]))
    pr = curve([(r(z), 0, z) for z in (0, .12, .35, .62, .90, 1.10, 1.22)], 3); m.p(lathe([(0, 0)]+[(p.x, p.z) for p in pr]+[(.60, 1.27), (.625, 1.32), (.60, 1.37), (.52, 1.37), (.50, 1.28), (0, 1.22)], 28), "hladka", H1, H2, sh=.3)
    for z, w in ((.40, .055), (.86, .055)): m.p(lathe([(r(z-w)+.004, z-w), (r(z)+.022, z), (r(z+w)+.004, z+w)], 28, cap=False), "hladka", *GL, sh=0)
    for s in (-1, 1): m.p(tube(curve([(s*.60, 0, 1.12), (s*.86, 0, 1.14), (s*.93, 0, .92), (s*.82, 0, .74), (s*.66, 0, .72)], 4), .065, 8), "hladka", *GL, sh=.1)
    f = L.rov((0, 0, 0), (0, 0, 1)); O = srdce(.27, 16); m.p(fn(move(nafouk_obrys(O, .07, 3), (0, 0, 0)), lambda c: Vector((c.x, -(r(c.z+.635)**2-min(.4, c.x**2))**.5-.005+c.y, c.z+.635))), "hladka", "#fff0d0", "#fffaf0", sh=0, ang=180)
    m.p(fn(nafouk_obrys(obrys([(0, -.12), (.075, -.085), (.085, -.02), (.045, .06), (0, .14), (-.045, .06), (-.085, -.02), (-.075, -.085)], 3), .07, 3), lambda c: Vector((c.x*.72, -(r(c.z*.72+.625)**2-min(.4, c.x**2))**.5-.035+c.y*.6, c.z*.72+.625))), "hladka", "#d8740a", "#ffb82c", sh=0, ao=0, ang=180)
    # med: kopec, prstenec přes okraj a tlusté stékance do kaluže
    q = rnd(4); ME = [L.ell((0, 0, 1.34), (.53, .53, .24)), L.tor((0, 0, 1.36), .56, .085)]
    for a, l, w in ((-1.95, .72, .095), (-1.30, .42, .075), (-.78, 1.22, .105), (-2.55, .30, .07), (.2, .55, .09), (1.1, .8, .09), (2.2, .5, .085), (3.0, 1.0, .085)):
        zz = np.linspace(1.37, 1.37-l, 7); ME.append(L.cara([(math.cos(a)*(max(r(min(z, 1.30)), .60 if z > 1.24 else 0)+.035), math.sin(a)*(max(r(min(z, 1.30)), .60 if z > 1.24 else 0)+.035), z) for z in zz], [w*.9, w*.85, w*.75, w*.7, w*.75, w*.95, w*1.12], .03))
    ME += [L.ell((.46, -.52, .03), (.34, .26, .07)), L.ell((.68, -.46, .02), (.18, .14, .05))]; fm = L.un(.05, *ME); fm = L.pru(.02, fm, L.rov((0, 0, 0), (0, 0, -1)))
    dej(m, L.sit(fm, (-.85, -.95, -.03), (.95, .85, 1.68), .045, .42), mal("#f0960e", "#d06a06", "#ffc632", z=(0, 1.55), sum_=.05, fr=4, fn=lambda P, N, C: C+L.L3("#fff0a0")*(L.hlad(.86, .97, N @ L.norm(v3((-.45, -.5, .75))))*.55)[:, None]), "hladka")
    # naběračka
    a, b = Vector((.10, .08, 1.36)), Vector((.52, .20, 2.20)); d = (b-a).normalized(); m.uzel("nabracka", a); m.p(tube([a, a.lerp(b, .5), b], [.045, .036, .042], 8), "hladka", DR1, DR2, u="nabracka", sh=.05); m.p(ball(.072, b, 2), "hladka", "#a8322c", "#e8604a", u="nabracka", sh=0)
    for i in range(4): m.p(smer(lathe([(.05, -.03), (.125-.012*abs(i-1.5), -.012), (.125-.012*abs(i-1.5), .012), (.05, .03)], 14), d, a+d*(.20+.075*i)), "hladka", DR1, DR2, u="nabracka", sh=0)
    m.p(smer(lathe([(.10, 0), (.13, .05), (.125, .14), (.06, .19)], 12), d, a+d*.10), "hladka", "#e8860a", "#ffc632", u="nabracka", sh=0)
    # včela na zádech
    k = Vector((-.20, -.24, 1.60)); m.uzel("vcela", k); B = lambda b: natoc(move(b, k), k, (.35, 0, .5)); body = lathe([(0, -.17), (.05, -.155), (.10, -.09), (.115, 0), (.10, .08), (.05, .13), (0, .135)], 14)
    m.p(B(move(body, (0, 0, .03), (0, pi/2, 0))), "hladka", shade=lambda c, n: tuple(lin("#3a2430" if int(((c-k).dot(Vector((math.cos(.5), math.sin(.5), 0)))+.17)/.058) % 2 else "#ffc832")[:3]), u="vcela", sh=0, ang=40); m.p(B(ball((.085, .085, .085), (.18, 0, .06), 2)), "hladka", "#e8a01c", "#ffd850", u="vcela", sh=0)
    for s in (-1, 1): m.p(B(natoc(ball((.075, .13, .014), (-.02, s*.17, .0), 2), (-.02, s*.17, 0), (0, 0, s*.4))), "hladka", "#d8ecf8", "#ffffff", u="vcela", sh=0); m.p(B(tube([(.20, s*.035, .135), (.24, s*.05, .20), (.29, s*.06, .20)], .009, 4)), "hladka", "#3a2430", u="vcela", sh=0); m.p(B(tube([(.235+.0, s*.018, .112), (.25, s*.034, .104), (.246, s*.052, .096)], .008, 4)), "hladka", "#3a2430", u="vcela", sh=0, ao=0)
    for x in (-.06, .0, .06): [m.p(B(tube([(x, s*.04, .12), (x, s*.07, .19), (x+.015, s*.05, .215)], .010, 4)), "hladka", "#3a2430", u="vcela", sh=0) for s in (-1, 1)]
    m.hotovo(ao=.45, dosah=.4)
def kosa():
    m = Model(); osa = curve([(.02, 0, .03), (-.05, 0, .45), (.05, 0, .95), (.02, 0, 1.40), (.03, 0, 1.62)], 5); m.p(tube(osa, [.052]+[.040]*(len(osa)-4)+[.044, .048, .05], 8), "hladka", "#a86a34", "#e0a860", sh=.1); m.p(ball(.062, osa[-1]+Vector((0, 0, .02)), 2), "hladka", "#c23a2a", "#f0704a", sh=0); m.p(ball((.060, .060, .05), (.02, 0, .045), 2), "hladka", "#a86a34", "#c98a4b", sh=0)
    for z, s in ((.62, 1), (1.05, 1)): x = float(np.interp(z, [p.z for p in osa], [p.x for p in osa])); m.p(tube(curve([(x, 0, z), (x+.13, -.01, z+.03), (x+.17, -.01, z+.12)], 3), [.030]*6+[.038], 7), "hladka", "#c23a2a", "#f0704a", sh=0); m.p(lathe([(.044, z-.035), (.056, z-.02), (.056, z+.02), (.044, z+.035)], 10, (x, 0, 0)), "kov", ZL, ZL2, sh=0)
    # čepel: tlustý půlměsíc se spící tváří
    O = obrys([(.03, 1.60), (-.30, 1.70), (-.68, 1.60), (-.98, 1.32), (-1.08, 1.06), (-1.00, 1.02), (-.86, 1.14), (-.62, 1.30), (-.34, 1.36), (.02, 1.37)], 4); m.p(flat_shape(O[::-1], .085, .026), "hladka", "#8fa8cc", "#e8f2ff", sh=.05, ang=50)
    m.p(tube([(x, 0, z) for x, z in obrys([(-1.06, 1.06), (-.97, 1.32), (-.68, 1.585), (-.30, 1.685), (0, 1.60)], 4)[:16]], .040, 6), "kov", ZL, ZL2, sh=0); m.p(lat((.13, .13, .27), (.02, 0, 1.485), .025), "kov", ZL, ZL2, sh=0)
    for s in (-1, 1): m.p(tube([(-.40+s*.115+.052*math.cos(a), -.050, 1.520+s*.022-.038*math.sin(a)) for a in np.linspace(0, pi, 6)], .012, 5), "hladka", "#2a2a4a", sh=0, ao=0); m.p(move(lathe([(0, 0), (.036, 0), (.036, .012), (0, .012)], 10), (-.40+s*.185, -.046, 1.462+s*.03), (pi/2, 0, 0)), "hladka", "#f09aa8", sh=0, ao=0)
    m.p(tube([(-.40+.055*math.cos(a), -.050, 1.465-.035*math.sin(a)) for a in np.linspace(.2, pi-.2, 6)], .011, 5), "hladka", "#2a2a4a", sh=0, ao=0)
    # květina ovíjející násadu
    v = [Vector((float(np.interp(z, [p.z for p in osa], [p.x for p in osa]))+.055*math.cos(t), .055*math.sin(t), z)) for t, z in zip(np.linspace(-6, 5.0, 26), np.linspace(.08, .92, 26))]; m.p(tube(v, .013, 5), "hladka", "#3f8f34", "#7cc04a", sh=0)
    for i in (3, 8, 12, 17, 21): p = v[i]; a = math.atan2(p.y, p.x-osa[8].x); m.p(move(list_tvar(.17, .11, .012, 3), p, (0, -.5, a+.4)), "listi", "#4f9a3a", "#a4d850", sh=0)
    def kvet(p, r, c, sk): b = merge(*[natoc(ball((r*.30, r*.10, r*.44), (0, 0, r*.58), 1), (0, 0, 0), (.12, TAU*i/7, 0)) for i in range(7)]); m.p(move(b, p, sk), "hladka", *c, sh=0); m.p(move(ball((r*.30, r*.18, r*.30), (0, -r*.06, 0), 2), p, sk), "hladka", "#e8941c", "#ffd23c", sh=0)
    kvet((.03, -.10, .97), .155, ("#ffe4ee", "#ffffff"), (-.35, 0, .1)); kvet((-.10, -.07, .70), .095, ("#ff8ab0", "#ffc4da"), (-.3, .3, -.3)); kvet((.02, -.085, .26), .085, ("#ffd23c", "#fff09a"), (-.4, 0, .2)); m.hotovo(ao=.45, dosah=.2)
def rosa():
    """Kapka se otřese jako uzel kapka, na listu žízní beruška."""
    m = Model(); a, b = velky_list(1.30, 1.0, .05, 24, lem=.16, vlna=.03, seed=2); T = lambda q: fn(q, lambda c: Vector((c.x*1.0, c.y, max(.012, c.z+.075+.05*(c.x/.65)**2)))); m.p(T(a), "listi", "#3c8a34", "#a4dc50", sh=.1, ang=70); m.p(T(b), "hladka", "#c8ec7a", "#e4f8a0", sh=0)
    m.p(tube(curve([(-.55, 0, .10), (-.75, .02, .09), (-.90, .08, .04)], 3), [.032]*4+[.045]*3, 6), "hladka", "#5f9a3a", "#8fc850", sh=0); m.uzel("kapka", (0, 0, .09)); PR = [(0, .065), (.15, .075), (.27, .13), (.335, .25), (.325, .38), (.255, .52), (.155, .66), (.07, .79), (.022, .87), (0, .90)]; ohn = lambda c: Vector((c.x+.10*max(0, (c.z-.5)/.4)**2.2, c.y, c.z))
    C = [(p.x, p.z) for p in curve([(r_, 0, z) for r_, z in PR], 3)]; C = [(max(0, x), z) for x, z in C]; C[0] = (0, C[0][1]); C[-1] = (0, C[-1][1])
    m.p(fn(lathe([(x*.93, .08+(z-.065)*.955) for x, z in C], 24), ohn), "hladka", shade=lambda c, n: tuple(np.array(mix(lin("#2f8fe0"), lin("#b8f0ff"), min(1, max(0, .5+.75*(-n.z)*.6+.35*n.x+.15*n.y)))[:3])), u="kapka", sh=0, ao=.3, ang=180); m.p(fn(lathe(C, 24), ohn), "hladka.sklo", "#9adcff", "#e4faff", u="kapka", sh=0, ao=0, ang=180)
    D = lambda v: Vector(v).normalized(); st = Vector((0, 0, .32))
    for v, s, k in (((-.55, -.75, .55), (.085, .022, .055), .335), ((-.72, -.62, .10), (.035, .016, .028), .338)): d = D(v); m.p(smer(ball((s[0], s[2], s[1]), (0, 0, 0), 2), d, st+d*k), "hladka.svit", "#ffffff", u="kapka", sh=0, ao=0)
    m.p(tube([(.30*math.cos(t), .30*math.sin(t)*.98-.0, .20-.02*math.sin(t*2)) for t in np.linspace(-1.15, -.1, 8)], [.004, .014, .018, .02, .02, .018, .014, .004], 5), "hladka.svit", "#e4fbff", u="kapka", sh=0, ao=0)
    for v, r_ in (((-.42, -.22, .16), .045), ((.42, -.28, .17), .058), ((.50, .12, .19), .038), ((-.25, .36, .17), .05)): m.p(ball((r_, r_, r_*.8), v, 2), "hladka", "#5ab8f0", "#e0f8ff", sh=0); m.p(ball(r_*.24, Vector(v)+Vector((-r_*.5, -r_*.55, r_*.5)), 1), "hladka.svit", "#ffffff", sh=0, ao=0)
    k = Vector((-.13, -.41, .155)); m.uzel("beruska", k); Q = lambda b: move(b, k, (.0, 0, 2.6), 1.25); m.p(Q(ball((.055, .07, .05), (0, 0, .02), 2)), "hladka", "#c8202c", "#ff5a4a", u="beruska", sh=.1); m.p(Q(ball((.036, .032, .034), (0, -.070, .024), 1)), "hladka", "#2a1a2c", u="beruska", sh=0); m.p(Q(tube([(0, -.045, .062), (0, 0, .072), (0, .055, .045)], .005, 4)), "hladka", "#2a1a2c", u="beruska", sh=0)
    for s in (-1, 1): [m.p(Q(ball(.014, (s*x, y, z), 1)), "hladka", "#2a1a2c", u="beruska", sh=0) for x, y, z in ((.028, -.02, .060), (.034, .028, .054))]; m.p(Q(ball(.011, (s*.018, -.096, .036), 1)), "hladka", "#ffffff", u="beruska", sh=0, ao=0)
    m.hotovo(ao=.4, dosah=.3)
def dlazdice_hvezda():
    """Horní plocha y = 0 (tvář je jen malba), spodek -0,30. Tvář je natočená čelem k +Z."""
    m = Model(); O = obrys([((.92 if i % 2 == 0 else .70)*math.sin(pi*i/5), (.92 if i % 2 == 0 else .70)*math.cos(pi*i/5)) for i in range(10)], 5)[::-1]; n = len(O)
    def pas(L_, uz=None, dolu=False):
        bm = bmesh.new(); R_ = [[bm.verts.new((x*k, y*k, z)) for x, y in O] for k, z in L_]; [bm.faces.new([A[i], A[(i+1) % n], B[(i+1) % n], B[i]]) for A, B in zip(R_, R_[1:]) for i in range(n)]
        if uz is not None: c = bm.verts.new((0, 0, uz)); [bm.faces.new([R_[-1][i], R_[-1][(i+1) % n], c]) for i in range(n)]
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); g = max(bm.faces, key=lambda f: f.calc_center_median().length); return bm if g.normal.dot(g.calc_center_median()) > 0 else (bmesh.ops.reverse_faces(bm, faces=bm.faces[:]), bm)[1]
    m.p(pas([(.95, -.035), (.90, -.004), (.80, 0), (.5, 0)], 0), "hladka", shade=lambda c, no: tuple(mix(lin("#ffe04a"), lin("#f8ae1c"), min(1, max(0, (math.hypot(c.x, c.y)-.35)/.5)))[:3]), sh=0, ao=0, ang=180); m.p(pas([(.93, -.215), (.995, -.17), (1.0, -.10), (.955, -.033)]), "hladka.svit", "#ffb01c", "#ffe860", sh=0, ao=0, ang=180); m.p(pas([(.94, -.21), (.80, -.27), (.45, -.30)], -.30), "hladka", "#c8741c", "#f0a01c", sh=.1, ang=180)
    D = lambda pts, z, c: m.p(move(flat_shape(pts, .008, 0), (0, 0, z), (-pi/2, 0, 0)), "hladka", c, sh=0, ao=0, cn=0); H = "#5a2c18"
    for s in (-1, 1): D(L.kruh(s*.20, .10, .070, .105, 16).tolist(), .003, H); D(L.kruh(s*.20-.022, .145, .024, .032, 10).tolist(), .009, "#fffbe8"); D(L.kruh(s*.36, -.07, .080, .055, 14).tolist(), .002, "#ff8a4a"); m.p(tube([(s*(.13+.07*i), .245+.03*math.sin(i*pi/2), .004) for i in range(3)], [.010, .018, .008], 5), "hladka", H, sh=0, ao=0)
    U = [(.165*math.cos(a), -.05-.02*math.sin(a)*0-.0) for a in ()]; X = np.linspace(-1, 1, 11); D([(.15*x, -.055+.030*x*x) for x in X]+[(.15*x, -.055+.030*x*x-.125*(1-x*x)**.6) for x in X[::-1][1:-1]], .003, "#8a2c28"); D([(.080*x, -.125+.022*(1-x*x)) for x in X]+[(.075*x, -.125-.040*(1-x*x)**.6) for x in X[::-1][1:-1]], .009, "#ff8a7a"); m.hotovo(ao=.3, dosah=.2, zem=False)
def kniha_brana():
    """Obří stránka vyrůstá z knihy vzadu (-Z), klene se přes cestu a vepředu (+Z) má u kraje -X ohnutý roh. Průchod podél X, volná šířka 1,8 m."""
    m = Model(); HL = 1.30; pr_ = lambda a: (-1.0*math.copysign(abs(math.cos(a))**.42, math.cos(a)), 2.50*max(0, math.sin(a))**.62); AA = np.linspace(0, pi, 400); C = np.array([pr_(a) for a in AA]); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); LN = d[-1]
    def list_(o, delka=1., roh=0., vlnka=.012): # o = o kolik je list vně; a = délka od volného kraje
        def bod(a, x):
            a = min(LN, a); y, z = np.interp(a, d, C[:, 0]), np.interp(a, d, C[:, 1]); y2, z2 = np.interp(min(LN, a+.05), d, C[:, 0]), np.interp(min(LN, a+.05), d, C[:, 1]); y1, z1 = np.interp(max(0, a-.05), d, C[:, 0]), np.interp(max(0, a-.05), d, C[:, 1]); t = L.norm(np.array([y2-y1, z2-z1])); return np.array([x, y, z]), np.array([0, -t[1], t[0]])
        def g(u, v, h=0.):
            P_ = []
            for q, w in zip(u, v):
                a = (1-delka)*LN+w*delka*LN; x = (q-.5)*HL; gx = x+HL/2; s = roh-(a+gx)/2**.5; hh = 0
                if roh and s > 0: rr = .20; f = s/rr; k = s-rr*math.sin(min(f, 4.2)); hh = rr*(1-math.cos(min(f, 4.2))); a += k/2**.5; x += k/2**.5
                B, N = bod(a, x); P_.append(B+N*(o+hh+h+vlnka*math.sin(a*3.1+x*2))+np.array([.02*math.sin(a*2.3), 0, 0]))
            return np.array(P_)
        return g
    G = [list_(-.05, 1., 0, 0), list_(.0, .985, 0), list_(.055, 1., .92)]
    for i, g in enumerate(G): dej(m, L.plocha(lambda u, v: g(u, v), 19 if i == 2 else 7, 45 if i == 2 else 27, tl=.035, ven=1), mal(("#e8c98a", "#f0d8a0", "#fbe9c0")[i], None, None, z=(0, 2.6), sum_=.04, fr=3, fn=lambda P, N, C: C*(1-.10*(np.abs(P[:, 0:1]) > HL/2-.06))), "papir")
    g = G[2]; IN = "#5a3a5c"
    def radek(v, u0, u1, r_, c=IN, vl=.0012): n = max(4, int((u1-u0)*22)); u = np.linspace(u0, u1, n); P_ = g(u, v+vl*np.sin(u*60), .016); m.p(tube([tuple(p) for p in P_], [r_*.4]+[r_]*(n-2)+[r_*.3], 4), "hladka", c, sh=0, ao=0, cn=0)
    q = rnd(6)
    for i in range(10): # řádky písma, vynechává obrázek nahoře a iniciálu
        v = .12+.082*i; ob = .40 < v < .62; u0 = .60 if ob else (.42 if .30 < v < .385 else .10); u0 = max(u0, 1.02-v*2.2); u1 = .90-(q.uniform(.1, .4) if i % 5 == 4 else 0); u = u0 if v > .20 else max(u0, .62-v*1.6)
        while u < u1-.09: w = min(q.uniform(.18, .34), u1-u); radek(v, u, u+w-.05, .022); u += w
    def obr(pts, h, c): P_ = g(np.array([p[0] for p in pts]), np.array([p[1] for p in pts]), h); bm = bmesh.new(); ce = bm.verts.new(P_.mean(0)); V = [bm.verts.new(p) for p in P_]; [bm.faces.new([V[i], V[(i+1) % len(V)], ce]) for i in range(len(V))]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); m.p(bm if sum(f_.normal.dot(f_.calc_center_median()-Vector((0, 0, .9))) for f_ in bm.faces) > 0 else (bmesh.ops.reverse_faces(bm, faces=bm.faces[:]), bm)[1], "papir", c, sh=0, ao=0, cn=0, ang=180)
    obd = lambda a, b, c, e, n=6: [(a+(b-a)*t, c) for t in np.linspace(0, 1, n, False)]+[(b, c+(e-c)*t) for t in np.linspace(0, 1, n, False)]+[(b+(a-b)*t, e) for t in np.linspace(0, 1, n, False)]+[(a, e+(c-e)*t) for t in np.linspace(0, 1, n, False)]
    # v roste od předního kraje nahoru: obrázek (nebe, kopec, slunce, hrádek) a červená iniciála
    for k, (a, b, c, e) in enumerate(((.09, .55, .405, .455), (.09, .55, .455, .505), (.09, .55, .505, .555), (.09, .55, .555, .605))): obr(obd(a, b, c, e), .024, ("#6fb84a", "#8fd0ec", "#a8dcf0", "#c4e8f4")[k])
    P_ = [(.09, .405), (.55, .405), (.55, .605), (.09, .605), (.09, .405)]; m.p(tube([tuple(p) for a, b in zip(P_, P_[1:]) for p in g(np.linspace(a[0], b[0], 7), np.linspace(a[1], b[1], 7), .024)], .022, 5), "hladka", "#a8322c", "#e8604a", sh=0, ao=0)
    obr([(.44+.055*math.cos(t), .555+.018*math.sin(t)) for t in np.linspace(0, TAU, 12, False)], .034, "#ffc832"); [obr(obd(x-w, x+w, .445, h, 5), .034, "#e8604a") or obr([(x-w*1.5, h), (x+w*1.5, h), (x, h+.03)], .038, "#5a3a8c") for x, w, h in ((.18, .025, .50), (.25, .03, .485), (.32, .025, .51))]
    obr(obd(.12, .36, .305, .385), .022, "#c23a2a"); obr([(.24+r_*math.sin(t), .345+r_*.33*math.cos(t)) for t, r_ in [(pi*i/5, .095 if i % 2 == 0 else .045) for i in range(10)]], .032, "#ffd95e")
    # kniha vzadu, ze které stránka roste
    kniha(m, (.95, HL+.22, .34), (0, 1.52, .17), pi/2, ("#8a2438", "#d8485a"), hrbet=-1); 
    for s in (-1, 1): m.p(polstar((.24, .24, .40), (s*.62, 1.93, .175), .05, 3), "kov", ZL, ZL2, sh=0)
    m.p(tube([(-HL/2-.06, 1.03, .20), (0, 1.03, .20), (HL/2+.06, 1.03, .20)], .10, 9), "hladka", "#8a2438", "#d8485a", sh=.1); [m.p(tube([(x-.03, 1.03, .20), (x+.03, 1.03, .20)], .115, 9), "kov", ZL, ZL2, sh=0) for x in (-.45, 0, .45)]
    # záložka visí z vrcholu do průchodu
    u = m.uzel("zalozka", (-HL/2+.02, -.05, 2.52)); bm = bmesh.new(); PT = curve([(-HL/2+.30, -.05, 2.60), (-HL/2+.02, -.05, 2.60), (-HL/2-.10, -.05, 2.48), (-HL/2-.07, -.06, 2.20), (-HL/2-.11, -.05, 1.98)], 4); dej(m, L.hadice([tuple(p) for p in PT], .085, 8, 1, False, splost=.16, nor=lambda p: (1, 0, .9) if p[2] > 2.5 else (1, 0, .05)), mal("#2f6fb0", "#1f4a86", "#5a9ce0"), "latka", u, 60); m.p(merge(*[tube([(-HL/2-.11, -.05+y*.4, 1.99), (-HL/2-.11, -.05+y, 1.84)], [.016, .022], 5) for y in (-.06, -.02, .02, .06)]), "latka", ZL, ZL2, u=u, sh=0); m.hotovo(ao=.5, dosah=.5)
if __name__ == "__main__": main({f.__name__: f for f in (kost_velka, vlak, oci_konec, brk_kankal, had_velky, hrad, med_hrnec, kosa, rosa, dlazdice_hvezda, kniha_brana)})
