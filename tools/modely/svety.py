"""Věci z hmoty jednotlivých světů. <věc>__<svět> nahradí ve světě obecnou věc (viz Mats.model), ostatní jsou porost.
les = sladkosti, mlyn = porcelán, jeskyne = pastelky a voskovky, led = pletení a peřiny, zamek = knihy a psací stůl."""
from prostredi_lib import *
G = "lesk.glazura"; BI = "#fffaf4"; CE, CE2 = "#d3202f", "#ff5a52"; ZL, ZL2 = "#d99a22", "#ffe07a"; MO, MO2 = "#1c3f9c", "#3f74dc"; PO, PO2 = "#cfd8ee", "#ffffff"
# Porost se opakuje stokrát, proto má řidší síť než brány a kašny.
RIDKE = [1.]
_lathe, _tube, _ball = lathe, tube, ball
def lathe(pts, seg=16, *a, **k): return _lathe(pts, max(6, round(seg*RIDKE[0])), *a, **k)
def tube(path, rad, seg=10, *a, **k):
    if RIDKE[0] < 1 and len(path) > 14: path = path[::2]+([path[-1]] if len(path) % 2 == 0 else []); rad = rad if isinstance(rad, (int, float)) else (list(rad)[::2]+([rad[-1]] if len(rad) % 2 == 0 else []))
    return _tube(path, rad, max(4, round(seg*RIDKE[0])), *a, **k)
def ball(r=(1, 1, 1), loc=(0, 0, 0), sub=3, *a): return _ball(r, loc, max(1, sub-1) if RIDKE[0] < 1 else sub, *a)
def pruh(barvy, k=3.2, tz=1., faze=0.):
    """Šroubovité pruhy jako na cukrové holi. Potřebuje hustou síť."""
    n = len(barvy)
    def f(co, no): a = math.atan2(no.y, no.x)/TAU; return lin(barvy[int(math.floor((co.z*k*tz+a+faze) % 1*n)) % n])[:3]
    return f
def hul(m, p0, h, r, hak=.0, c=(CE2, BI), u="", k=2.4, smer_x=1):
    """Cukrová hůl; hak = poloměr zahnutí."""
    x, y, z = p0; pts = [(x, y, z+h*i/22) for i in range(23)]
    if hak: pts += [(x+smer_x*hak*(1-math.cos(t)), y, z+h+hak*math.sin(t)) for t in np.linspace(.15, pi*1.12, 14)]
    b = tube(pts, r, 12); L = lambda co: co.z if abs(co.x-x) < r*1.05 or not hak else z+h+hak*math.atan2(co.z-z-h, smer_x*(x+smer_x*hak-co.x)); n = len(c)
    def f(co, no): a = math.atan2(co.y-y, co.x-x)/TAU if co.z < z+h else 0; return lin(c[int(((L(co)*k+a) % 1)*n) % n])[:3]
    m.p(b, G, BI, shade=f, u=u, sh=0, ang=180)
def poleva(m, R, z, n=11, seed=0, c=("#ffe9ee", "#ffffff"), u="", d=(.06, .2)): m.p(kapky_dolu(R, z, n, seed, (.04, .07), d), G, *c, u=u, sh=.1)
def slehacka(m, p, R, h, ot=3.2, c=("#f4dfe6", "#ffffff"), u=""):
    """Stočená čepice krému."""
    n = 54; m.p(tube([(p[0]+R*(1-t)**.8*math.cos(t*ot*TAU), p[1]+R*(1-t)**.8*math.sin(t*ot*TAU), p[2]+h*t**.9) for t in np.linspace(0, 1, n)], [R*.42*(1-t*.86) for t in np.linspace(0, 1, n)], 8), "hladka", *c, u=u, sh=.12); m.p(lathe([(R*1.0, p[2]-.02), (R*.9, p[2]+h*.25), (R*.5, p[2]+h*.6), (0, p[2]+h*.85)], 14, (p[0], p[1], 0)), "hladka", *c, u=u)
def tresen(m, p, r=.1, u=""): m.p(ball(r, p, 2), G, "#a50f24", "#ff3a4a", u=u, sh=.1); m.p(tube(curve([p, (p[0]+.02, p[1], p[2]+r*1.6), (p[0]+.09, p[1], p[2]+r*2.6)], 4), .014, 5), "hladka", "#5d7a2c", u=u)
def obalka(R, r, h, n=22, z=0, c=("#d8455e", "#ff94a4")):
    """Skládaný papírový košíček."""
    b = lathe([(r, z), (lerp(r, R, .5), z+h*.5), (R, z+h), (R*.93, z+h)], n*2); return fn(b, lambda v: Vector((v.x*(1+.05*math.cos(math.atan2(v.y, v.x)*n)), v.y*(1+.05*math.cos(math.atan2(v.y, v.x)*n)), v.z)))
def bonbon(m, p, r, c, u="", m_=G): m.p(lathe([(r, 0), (r*1.02, r*.2), (r*.86, r*.85), (r*.5, r*1.25), (0, r*1.35)], 12, p), m_, *c, u=u, sh=.15)
SL = [("#c81e4a", "#ff6a8c"), ("#d98a10", "#ffd45a"), ("#2f9a5c", "#8ae08e"), ("#7a3cc0", "#c894ff"), ("#d8541c", "#ffa060")]

# ================= věci, které mění pohyb (game/scripts/pohyb) =================
def zele_blok():
    """Kostka želé na papírovém košíčku, barví se ve hře."""
    m = Model(); m.uzel("zele", (0, 0, 0)); b = fn(polstar((1.92, 1.92, .54), (0, 0, .31), .20, (9, 9, 4)), lambda v: Vector((v.x*(1-.10*max(0, v.z)), v.y*(1-.10*max(0, v.z)), v.z+.03*math.sin(v.x*4)*math.sin(v.y*4)*(v.z > .4)))); m.p(b, "lesk.krystal", "#c8c8d0", "#ffffff", u="zele", sh=.1)
    m.p(polstar((1.2, .34, .05), (-.12, .42, .575), .10, (5, 3, 2)), G, "#ffffff", "#ffffff", u="zele", sh=0)
    for i in range(22): a = i*2.4; r = .84*math.sqrt((i+.5)/22); m.p(ball(.034, P(r, a, .585), 1), "hladka", "#fff4f8", "#ffffff", sh=0, ao=0)
    m.p(lat((1.98, 1.98, .06), (0, 0, .03), .02), "hladka", "#d8455e", "#ff94a4", sh=0); m.hotovo(ao=.3)
def _tycka(m, tenky):
    R = 1.08; m.p(lathe([(0, -.16), (.30, -.15), (.36, -.20), (.42, -.14), (R*.74, -.06), (R, .02), (R*.985, .045), (R*.72, .0), (.5, -.005), (0, 0)], 40), G, *(("#dfe8ff", "#ffffff") if not tenky else ("#a9c6f4", "#dcebff")), sh=.12)
    m.p(lathe([(R*.90, .028), (R*1.012, .040), (R*1.0, .056), (R*.89, .036)], 40, cap=False), G, *((MO, MO2) if not tenky else ("#d0a040", "#ffe08a")), sh=0)
    if tenky:
        for i in range(10): m.p(kvitek(.085, P(R*.80, TAU*i/10, .035), 0), G, "#7ea6e8", "#a8c8ff", sh=0)
    else:
        for i in range(8): m.p(kvitek(.13, P(R*.76, TAU*i/8, .03), 0), G, MO, MO2, sh=0)
        m.p(lathe([(.30, .0), (.33, .012), (.36, 0)], 28, cap=False), G, MO, MO2, sh=0)
    r = .035 if tenky else .06; m.p(tube([(0, 0, -.16), (0, 0, -3.0), (0, 0, -6.5)], r, 8), "hladka", "#a8683c", "#e8b070", sh=.3)
def talir_tycka(): m = Model(); _tycka(m, False); m.hotovo(ao=.3)
def talir_tycka_tenky(): m = Model(); _tycka(m, True); m.hotovo(ao=.3)
# ================= les: sladkosti =================
def brana__les():
    m = Model(); m.uzel("mriz")
    for s in (-1, 1):
        m.p(obalka(.42, .32, .42), "papir", "#b8324a", "#ff8296", sh=.2) if 0 else m.p(move(obalka(.42, .32, .42), (s*1.78, 0, 0)), "hladka", "#c23450", "#ff8c9c", sh=.2)
        hul(m, (s*1.78, 0, .35), 1.75, .19, 0, (CE2, BI), k=1.6); slehacka(m, (s*1.78, 0, 2.08), .33, .42); tresen(m, (s*1.78, 0, 2.60), .13); slehacka(m, (s*1.78, 0, .36), .36, .22, 1.5)
    for i in range(7):       # mříž z oplatkových trubiček
        x = -1.23+i*.41; m.p(tube([(x, 0, .06+j*.21) for j in range(11)], .075, 10), "pernik", "#c98a48", "#f4c47c", u="mriz", shade=lambda co, no: lin("#8a4c28" if (co.z*3.2+math.atan2(no.y, no.x)/TAU) % 1 < .28 else "#f0bd74")[:3]); m.p(ball((.085, .085, .06), (x, 0, 2.18), 2), "hladka", "#fff3e8", "#ffffff", u="mriz", sh=0)
    for z in (.5, 1.72): m.p(polstar((2.86, .15, .17), (0, 0, z), .06, (12, 3, 3)), G, "#f29ab0", "#ffd0da", u="mriz", sh=.1)
    m.p(move(lathe([(0, -.07), (.40, -.07), (.44, 0), (.40, .07), (0, .07)], 28), (0, 0, 1.1), (pi/2, 0, 0)), G, "#ff8aa0", "#ffc0cc", u="mriz", sh=0); m.p(move(spirala(.36, .06, 2.4, 60), (0, -.07, 1.1)), G, "#d81e44", "#ff4a6a", u="mriz", sh=0); m.hotovo()
def kasna__les():
    m = Model(); m.uzel("barva", (0, 0, .3)); m.p(obalka(.90, .74, .42, 26), "hladka", "#a83a72", "#f08cc0", sh=.25); m.p(fn(lathe([(.95, .40), (1.0, .46), (.95, .54), (.82, .56), (.72, .50)], 40), lambda c: Vector((c.x, c.y, c.z+.03*math.sin(math.atan2(c.y, c.x)*13)))), "hladka", "#f6dfe4", "#ffffff", sh=.1)
    m.p(lathe([(.17, .3), (.13, .7), (.12, .95), (.2, 1.0)], 14), G, "#6a3a24", "#a8683c"); m.p(lathe([(.1, .96), (.34, 1.0), (.44, 1.09), (.40, 1.13), (.30, 1.1), (0, 1.07)], 28), "pernik", "#c98a48", "#ffd08a", sh=.2)
    for i in range(9): bonbon(m, P(.90, TAU*i/9, .53), .085, SL[i % 5])
    m.p(lathe([(.74, .47), (.5, .49), (.42, .47), (.2, .5)], 26, cap=False), G, "#ffffff", u="barva", sh=.1); m.p(lathe([(.38, 1.11), (.25, 1.15), (.1, 1.18), (.07, 1.32), (0, 1.36)], 24), G, "#ffffff", u="barva", sh=.1); m.p(kolem(lambda i: tube(curve([(.36, 0, 1.12), (.46, 0, 1.10), (.50, 0, .85), (.52, 0, .48)], 5), [.05]*5+[.045]*6+[.055]*5, 7), 7), G, "#ffffff", u="barva", sh=.1); m.hotovo()
def lampa__les():
    m = Model(); m.uzel("svetlo", (.60, 0, 1.62)); hul(m, (0, 0, 0), 2.1, .085, .30, (CE2, BI), k=2.6); slehacka(m, (0, 0, .02), .22, .20, 1.6); m.p(tube([(.60, 0, 2.02), (.60, 0, 1.88)], .016, 5), "hladka", "#7a4a34")
    m.p(lathe([(.0, 1.90), (.10, 1.88), (.22, 1.80), (.24, 1.76)][::-1], 16, (.60, 0, 0)), G, "#c23450", "#ff8c9c"); m.p(lathe([(0, 1.42), (.12, 1.44), (.19, 1.56), (.19, 1.68), (.15, 1.78)], 16, (.60, 0, 0), cap=False), "hladka.svit", "#ffb02c", "#ffe68a", u="", sh=0, ao=0); m.hotovo(ao=.4)
def plot__les():
    m = Model(); q = rnd(2)
    for i in range(6):
        x = -.85+i*.34; h = .78+q.uniform(-.06, .08); m.p(move(polstar((.26, .10, h), (0, 0, h/2), .09, (3, 3, 4)), (x, 0, 0), (0, q.uniform(-.06, .06), 0)), "pernik", "#c07a34", "#f2bd70", var=.08); m.p(polstar((.29, .14, .20), (x, 0, h-.06), .07, 3), G, *(("#ffd9e2", "#ffffff") if i % 2 else ("#f08aa6", "#ffc2d0")), sh=0)
    for z in (.28, .56): m.p(lat((2.0, .05, .09), (0, .08, z), .02), G, "#6a3a24", "#9a5c38")
    m.hotovo()
def bedna__les():
    m = Model(); m.p(polstar((.92, .92, .94), (0, 0, .5), .07, 4), "pernik", "#b8743a", "#d89a54", sh=.15)
    for s in range(5):
        parts = [lat((.075, .07, .84), (-.30+i*.20, -.455, .5), .02) for i in range(4)]+[lat((.84, .07, .075), (0, -.455, .20+i*.20), .02) for i in range(4)]; b = merge(*parts)
        if s < 4: move(b, rot=(0, 0, s*pi/2))
        else: natoc(b, (0, 0, .5), (-pi/2, 0, 0))
        m.p(b, "pernik", "#d89248", "#ffcf86", sh=.1)
    for s in range(4):
        for z in (.075, .925): m.p(move(polstar((1., .13, .13), (0, -.435, z), .06, (5, 3, 3)), rot=(0, 0, s*pi/2)), G, "#f7d8de", "#ffffff", sh=0)
        m.p(move(polstar((.13, .13, .96), (-.435, -.435, .5), .06, (3, 3, 5)), rot=(0, 0, s*pi/2)), G, "#f7d8de", "#ffffff", sh=.1)
    for x in (-1, 1):
        for y in (-1, 1): m.p(ball((.085, .085, .06), (x*.43, y*.43, .97), 2), G, *SL[(x+y*2) % 5], sh=0)
    m.hotovo()
def lizatko():
    m = Model(); m.p(tube([(0, 0, -.1), (.03, 0, 1.2), (0, 0, 2.3)], .075, 8), "hladka", "#e8dcd2", "#ffffff"); D = lambda b: move(b, (0, 0, 2.95), (0, 0, .5))
    m.p(D(move(lathe([(0, -.13), (.72, -.13), (.84, -.05), (.84, .05), (.72, .13), (0, .13)], 34), rot=(pi/2, 0, 0))), G, "#ff9ab2", "#ffd2dc", sh=.1)
    for y in (-.12, .12): m.p(D(move(spirala(.74, .11, 2.6, 84, 7), (0, y, 0))), G, "#d01c44", "#ff4868", sh=.1)
    m.p(D(move(merge(nafouk_obrys(obrys([(0, 0), (.30, .20), (.34, -.16)], 4), .12, 2), nafouk_obrys(obrys([(0, 0), (-.34, -.16), (-.30, .20)], 4), .12, 2)), (0, 0, -.95))), "hladka", "#3a8ad0", "#8ad0ff", sh=0); m.hotovo(ao=.4)
def lizatko_2():
    m = Model(); m.p(tube([(0, 0, -.1), (-.04, 0, .8), (0, 0, 1.6)], .06, 8), "hladka", "#e8dcd2", "#ffffff"); m.p(ball((.56, .56, .60), (0, 0, 2.05), 4), G, "#ffffff", sh=0, ang=180, shade=pruh(("#ffb01c", "#fff2c8", "#ff7a2c", "#fff2c8"), .9)); m.hotovo(ao=.3)
def vata():
    """Strom z cukrové vaty."""
    m = Model(); hul(m, (0, 0, -.1), 1.5, .14, 0, ("#e8c8a8", BI), k=1.5); K = [((-.55, 0, 1.75), .62), ((.60, .1, 1.8), .64), ((0, -.45, 1.8), .60), ((0, .5, 2.0), .64), ((-.22, 0, 2.45), .62), ((.35, 0, 2.5), .52), ((.05, 0, 2.95), .40)]
    b = blend([ball((r, r, r*.86), p, 2) for p, r in K], .13, 3, .7); wobble(b, .10, 2.6, 4); m.p(b, "listi.vitr", "#d8588e", "#ffc4e0", nrm=od((0, 0, 2.0), .75), sh=.35, ang=180); m.hotovo(ao=.45, dosah=.8)
def vata_2():
    m = Model(); hul(m, (0, 0, -.1), 1.2, .12, 0, ("#e8c8a8", BI), k=1.5); b = blend([ball((r, r, r*.8), p, 2) for p, r in (((0, 0, 1.55), .82), ((.12, 0, 2.15), .62), ((-.04, 0, 2.65), .42))], .12, 3, .7); wobble(b, .10, 2.6, 7); m.p(b, "listi.vitr", "#3f9cc8", "#c0f0f4", nrm=od((0, 0, 1.8), .75), sh=.35, ang=180); m.hotovo(ao=.45, dosah=.8)
def hulky():
    m = Model(); hul(m, (-.2, 0, -.05), 1.5, .11, .30, (CE2, BI), k=2.2); hul(m, (.45, .15, -.05), .95, .09, .22, ("#3fae6a", BI), k=2.6, smer_x=-1); slehacka(m, (.1, 0, 0), .34, .20, 1.4); m.hotovo(ao=.4)
def dortik():
    m = Model(); m.p(obalka(.46, .33, .42, 20), "hladka", "#2f86b4", "#8ad8ea", sh=.25); slehacka(m, (0, 0, .42), .46, .58, 3.0, ("#e88aa8", "#ffe0ea")); tresen(m, (.02, 0, 1.06), .12)
    for i in range(12): a = i*2.4; t = (i+.5)/12; r = .50*(1-t)**.8+.05; m.p(ball(.032, P(r, a, .50+.45*t), 1), G, *SL[i % 5], sh=0, ao=0)
    m.hotovo()
def zele():
    m = Model(); bonbon(m, (-.17, .02, 0), .20, SL[2]); bonbon(m, (.17, .10, 0), .16, SL[1]); bonbon(m, (.06, -.17, 0), .14, SL[0]); m.hotovo(ao=.35)
def pusinky():
    m = Model()
    for p, r, h, c in (((-.13, .05, 0), .13, .24, ("#f0c8d4", "#ffffff")), ((.14, .09, 0), .10, .18, ("#f8e2a8", "#fffbe8")), ((.05, -.13, 0), .09, .16, ("#bfe8d0", "#ffffff"))): slehacka(m, p, r, h, 2.2, c)
    m.hotovo(ao=.3)

# ================= mlýn: porcelán =================
def cibulak(k=6, z0=-1, z1=9, hust=1.): 
    """Modrá malba na bílém: vlnky a tečky do vrcholů."""
    def f(co, no):
        a = math.atan2(co.y, co.x); v = math.sin(a*k)*.5+math.sin(co.z*22*hust)*.6; return lin(MO2 if v > .62 and z0 < co.z < z1 else "#f2f6ff")[:3]
    return f
def salek(m, p, R, h, c=None, ucho=True, u="", ot=0., maz=True):
    """Šálek s modrým okrajem a kytkou."""
    D = lambda b: move(b, p, (0, 0, ot)); m.p(D(lathe([(R*.42, 0), (R*.46, h*.06), (R*.40, h*.10), (R*.72, h*.30), (R*.93, h*.62), (R*.98, h*.92), (R*1.02, h), (R*.95, h), (R*.90, h*.9), (0, h*.82)], 28)), G, *(c or (PO, PO2)), u=u, sh=.25); m.p(D(lathe([(R*.985, h*.86), (R*1.0, h*.86), (R*1.045, h*1.0), (R*1.02, h*1.025), (R*.96, h*1.01)], 28, cap=False)), G, MO, MO2, u=u, sh=0)
    if ucho: m.p(D(tube(curve([(R*.93, 0, h*.80), (R*1.28, 0, h*.88), (R*1.38, 0, h*.60), (R*1.1, 0, h*.36), (R*.82, 0, h*.40)], 4), R*.085, 7)), G, MO, MO2, u=u, sh=0)
    if maz:
        for i in range(6): a = TAU*i/6+.5; m.p(D(kvitek(R*.17, P(R*.90, a, h*.50), a)), G, MO, MO2, u=u, sh=0, ao=0)
def kvitek(r, p, a): return move(merge(ball((r*.42, r*.2, r*.42), (0, 0, 0), 1), *[ball((r*.36, r*.12, r*.36), (r*.72*math.cos(TAU*i/5), 0, r*.72*math.sin(TAU*i/5)), 1) for i in range(5)]), p, (0, 0, a+pi/2))
def talir(m, p, R, u=""): m.p(lathe([(R*.5, 0), (R*.55, .03), (R*.97, .09), (R, .12), (R*.96, .125), (R*.6, .06), (0, .055)], 30, p), G, PO, PO2, u=u, sh=.1); m.p(lathe([(R*.93, .108), (R*1.01, .122), (R*.99, .14), (R*.90, .118)], 30, p, cap=False), G, MO, MO2, u=u, sh=0)
def konev(m, p, R, u="", ot=0., c=None):
    """Čajník: hubička míří na -X."""
    D = lambda b: move(b, p, (0, 0, ot)); m.p(D(lathe([(R*.55, 0), (R*.6, R*.06), (R*.95, R*.45), (R*1.02, R*.85), (R*.85, R*1.3), (R*.48, R*1.55), (R*.45, R*1.6)], 30)), G, *(c or (PO, PO2)), u=u, sh=.25); m.p(D(lathe([(R*.52, R*1.54), (R*.5, R*1.64), (R*.3, R*1.80), (R*.1, R*1.86), (R*.10, R*1.92), (R*.16, R*2.0), (R*.10, R*2.12), (0, R*2.14)], 24)), G, MO, MO2, u=u, sh=.1)
    m.p(D(tube(curve([(-R*.85, 0, R*.62), (-R*1.35, 0, R*.80), (-R*1.55, 0, R*1.30), (-R*1.86, 0, R*1.52)], 5), [R*.26]*5+[R*.19]*5+[R*.13]*5+[R*.12], 10)), G, *(c or (PO, PO2)), u=u, sh=.1); m.p(D(tube(curve([(R*.80, 0, R*1.28), (R*1.42, 0, R*1.48), (R*1.62, 0, R*.98), (R*1.28, 0, R*.50), (R*.92, 0, R*.52)], 5), R*.11, 9)), G, MO, MO2, u=u, sh=0)
    for i in range(7): a = TAU*i/7; m.p(D(kvitek(R*.24, P(R*1.0, a, R*.88), a)), G, MO, MO2, u=u, sh=0, ao=0)
def lzice(h, k=1.): return merge(move(ball((.12*k, .035*k, .17*k), (0, 0, h), 2)), tube([(0, 0, -.05), (.01, 0, h*.5), (0, 0, h-.12*k)], [.034*k, .022*k, .030*k], 6))
def brana__mlyn():
    m = Model(); m.uzel("mriz")
    for s in (-1, 1):
        z = 0
        for i, (R, h) in enumerate(((.42, .56), (.38, .52), (.34, .48))): salek(m, (s*1.80, 0, z), R, h, ot=(i*2.1+.6)*s, ucho=i != 1); z += h*.86
        konev(m, (s*1.80, 0, z+.02), .30, ot=0 if s > 0 else pi)
    for i in range(7):
        x = -1.23+i*.41; b = lzice(1.98+.12*(i % 2)); m.p(move(b, (x, 0, .06)), "lesk.kov", "#8a94b4", "#eef4ff", u="mriz", sh=0)
    for z in (.5, 1.6): m.p(tube([(-1.45, 0, z), (0, 0, z+.03), (1.45, 0, z)], .065, 9), G, MO, MO2, u="mriz", sh=0)
    m.p(move(lathe([(0, -.05), (.30, -.04), (.46, .0), (.48, .03), (.30, .04), (0, .04)], 30), (0, 0, 1.06), (pi/2, 0, 0)), G, PO, PO2, u="mriz", sh=0); m.p(move(lathe([(.42, .0), (.50, .0), (.50, .05), (.42, .05), (.42, .0)], 30, cap=False), (0, 0, 1.06), (pi/2, 0, 0)), G, MO, MO2, u="mriz", sh=0); m.p(kvitek(.30, (0, -.05, 1.06), -pi/2), G, MO, MO2, u="mriz", sh=0); m.hotovo()
def kasna__mlyn():
    m = Model(); m.uzel("barva", (0, 0, .3)); talir(m, (0, 0, 0), 1.0); salek(m, (0, 0, .06), .78, .62, ucho=True, ot=.5); konev(m, (.10, 0, .84), .27, ot=-.6); m.p(tube([(.12, 0, .4), (.12, 0, .88)], .09, 10), G, MO, MO2); m.p(lathe([(.72, .60), (.5, .625), (.3, .61), (0, .63)], 28), G, "#ffffff", u="barva", sh=.1)
    q = Vector((-.50*math.cos(-.6)+.10, -.50*math.sin(-.6), 1.24)); m.p(tube(curve([q, q+Vector((-.10, .07, -.04)), q+Vector((-.14, .10, -.3)), q+Vector((-.14, .10, -.62))], 5), [.045]*16, 8), G, "#ffffff", u="barva", sh=.1); m.p(ball((.05, .05, .07), q+Vector((-.02, .01, .05)), 2), G, "#ffffff", u="barva", sh=0); m.hotovo()
def lampa__mlyn():
    m = Model(); m.uzel("svetlo", (.62, 0, 1.55)); talir(m, (0, 0, 0), .34); m.p(tube(curve([(0, 0, .04), (0, 0, 1.0), (.02, 0, 1.9), (.22, 0, 2.28), (.52, 0, 2.22), (.62, 0, 2.02)], 5), [.05]*20+[.045]*6, 8), "lesk.kov", "#8a94b4", "#eef4ff", sh=0); m.p(lathe([(.30, 1.62), (.285, 1.72), (.24, 1.86), (.13, 1.98), (.06, 2.04), (0, 2.05)], 24, (.62, 0, 0), cap=False), G, PO, PO2, sh=0); m.p(lathe([(.285, 1.70), (.315, 1.615), (.28, 1.60), (.22, 1.80)], 24, (.62, 0, 0), cap=False), G, MO, MO2, sh=0); m.p(ball((.15, .15, .17), (.62, 0, 1.64), 2), "hladka.svit", "#ffc84a", "#fff0a8", sh=0, ao=0); m.hotovo(ao=.4)
def plot__mlyn():
    m = Model()
    for i in range(5): m.p(move(lzice(.78+.06*(i % 2), 1.15), (-.8+i*.4, 0, 0)), "lesk.kov", "#8a94b4", "#eef4ff", sh=0)
    for z in (.28, .54): m.p(tube([(-1, 0, z), (0, 0, z+.02), (1, 0, z)], .04, 7), G, MO, MO2, sh=0)
    m.hotovo()
def bedna__mlyn():
    """Plechovka na čaj."""
    m = Model(); m.p(polstar((.96, .96, .80), (0, 0, .41), .10, 5), G, PO, PO2, sh=.2); m.p(polstar((1., 1., .20), (0, 0, .89), .08, 4), G, MO, MO2, sh=.05); m.p(polstar((1., 1., .10), (0, 0, .05), .04, 4), G, MO, MO2, sh=0)
    for s in range(4): m.p(move(kvitek(.21, (0, -.49, .44), -pi/2), rot=(0, 0, s*pi/2)), G, MO, MO2, sh=0, ao=0); [m.p(move(kvitek(.075, (x, -.48, z), -pi/2), rot=(0, 0, s*pi/2)), G, ZL, ZL2, sh=0, ao=0) for x in (-.32, .32) for z in (.20, .68)]
    m.p(kvitek(.0001, (0, 0, 0), 0), G, MO) if 0 else None; m.p(lathe([(.30, .985), (.33, 1.0), (.29, 1.004), (0, 1.0)], 24), G, PO, PO2, sh=0); m.hotovo()
def salky():
    """Vysoký komín ze šálků s kytkou nahoře."""
    m = Model(); z = 0; q = rnd(3)
    for i, (R, h) in enumerate(((.62, .78), (.52, .66), (.56, .62), (.42, .52))): salek(m, (q.uniform(-.06, .06), q.uniform(-.06, .06), z), R, h, ot=i*2.3, c=(PO, PO2) if i % 2 == 0 else ("#b8d4f0", "#e6f4ff")); z += h*.88
    m.p(stebla(9, .16, .7, .07, 4, 3, .8), "trava", "#2f7a6a", "#8fd8b0", nrm=up()); [m.p(move(kvitek(.17, (0, 0, 0), a), P(.24, a, z+.42)), G, "#d8486a", "#ffa0b0", sh=0, ao=0) for a in (0, 2, 4.2)]; m.parts[-4]["V"] = m.parts[-4]["V"]+np.array([0, 0, z-.1]); m.hotovo()
def cajnik(): m = Model(); konev(m, (0, 0, .08), .72); talir(m, (0, 0, 0), .86); m.hotovo()
def lzicky():
    """Rákosí ze lžiček."""
    m = Model()
    for i, (x, y, h, a) in enumerate(((0, 0, 1.45, .05), (.20, .10, 1.15, .16), (-.18, .06, 1.2, -.14), (.08, -.16, .92, .10), (-.12, -.14, .80, -.18))): m.p(move(lzice(h, 1.1), (x, y, 0), (0, a, i*1.1)), "lesk.kov", "#8a94b4", "#f4f8ff", sh=0)
    m.p(stebla(9, .26, .55, .06, 3), "trava.trs", "#2a6a86", "#8fd0dc", nrm=up()); m.hotovo(ao=.3)
def cukr():
    m = Model()
    for s, p, a in ((.24, (-.12, .03, .12), .3), (.21, (.15, .10, .105), 1.), (.19, (.03, -.17, .095), .7), (.19, (-.02, .05, .33), .1)): m.p(move(polstar((s, s, s), (0, 0, 0), .025, 3), p, (0, 0, a)), "snih", "#dfe4f4", "#ffffff", sh=.1)
    m.hotovo(ao=.4)
def kvet_porcelan():
    m = Model(); m.p(stebla(7, .12, .34, .06, 6), "trava.trs", "#2f7a86", "#90d4cc", nrm=up())
    for x, y, h, c in ((0, 0, .52, (MO, MO2)), (.15, .08, .38, ("#9cb8f0", "#ffffff")), (-.14, .05, .42, ("#9cb8f0", "#ffffff"))): m.p(tube([(x*.5, y*.5, 0), (x, y, h)], .014, 5), "hladka.trs", "#2f7a6a"); m.p(kolem(lambda i: move(ball((.055, .042, .085), (.045, 0, .05), 1)), 5), G, *c, sh=.1); q = m.parts[-1]; q["V"] = q["V"]+np.array([x, y, h-.02])
    m.hotovo(ao=.3)

def sud__mlyn():
    """Cukřenka."""
    m = Model(); m.p(lathe([(.30, 0), (.34, .05), (.44, .30), (.42, .62), (.33, .78), (.36, .82)], 28), G, PO, PO2, sh=.25); m.p(lathe([(.38, .80), (.39, .86), (.26, .98), (.08, 1.03), (.07, 1.07), (.11, 1.13), (0, 1.19)], 26), G, MO, MO2, sh=0); [m.p(kvitek(.13, P(.45, TAU*i/5, .42), TAU*i/5), G, MO, MO2, sh=0, ao=0) for i in range(5)]
    for s in (-1, 1): m.p(tube(curve([(s*.41, 0, .60), (s*.60, 0, .62), (s*.58, 0, .38), (s*.43, 0, .34)], 5), .04, 7), G, MO, MO2, sh=0)
    m.hotovo()

# ================= jeskyně: pastelky, voskovky =================
VO = [("#c4182c", "#ff5a50"), ("#d87a10", "#ffc23c"), ("#1f9a58", "#6ae08a"), ("#2456c8", "#5aa8ff"), ("#8a2cc0", "#e07aff"), ("#d0307a", "#ff8ac0")]
def pastelka(m, p, h, r, c, naklon=(0, 0, 0), u="", spicka=True, dul=False):
    """Šestihranná pastelka stojící na konci, špička nahoru."""
    D = lambda b: move(b, p, naklon); hs = r*2.3; m.p(D(lathe([(r, -.1), (r, h-hs)], 6)), G, *c, u=u, sh=.25, ang=20); m.p(D(lathe([(r*.99, h-hs), (r*.34, h-r*.6)], 12)), "drevo", "#d8a468", "#ffdca4", u=u, sh=0); m.p(D(lathe([(r*.36, h-r*.66), (r*.10, h-.01), (0, h)], 10)), "hladka.svit", *c, u=u, sh=0, ao=0)
def voskovka(m, p, h, r, c, naklon=(0, 0, 0), u=""):
    """Tlustá voskovka s papírovou páskou."""
    D = lambda b: move(b, p, naklon); m.p(D(lathe([(r, 0), (r, h*.80), (r*.92, h*.82), (r*.55, h*.97), (r*.42, h), (0, h)], 14)), "hladka", *c, u=u, sh=.2); m.p(D(lathe([(r*1.05, h*.10), (r*1.05, h*.70)], 14)), "papir", "#2a2438", "#4a4066", u=u, sh=.1); [m.p(D(lathe([(r*1.08, h*z), (r*1.08, h*(z+.035))], 14)), "hladka", *c, u=u, sh=0) for z in (.16, .60)]
def brana__jeskyne():
    m = Model(); m.uzel("mriz")
    for s, c in ((-1, VO[3]), (1, VO[0])): voskovka(m, (s*1.80, 0, 0), 2.5, .30, c); m.p(polstar((.86, .86, .28), (s*1.80, 0, .12), .08, 3), "hladka", "#1c1830", "#3a3258")
    for i in range(7): pastelka(m, (-1.23+i*.41, 0, .05), 2.25+.10*(i % 2), .115, VO[(i*2+1) % 6], u="mriz")
    for z in (.55, 1.45): m.p(polstar((2.9, .13, .15), (0, -.06, z), .05, 3), "hladka", "#1c1830", "#4a4070", u="mriz")
    m.p(move(hvezda(.36, .18, 5, .14, .03, 0), (0, -.14, 1.0)), "hladka.svit", "#ffb41c", "#ffe874", u="mriz", sh=0); m.hotovo()
def kasna__jeskyne():
    """Kelímek na štětce s vodou."""
    m = Model(); m.uzel("barva", (0, 0, .3)); m.p(lathe([(.92, 0), (.95, .06), (.80, .12), (.70, .13), (.78, .5), (.84, .56), (.82, .62), (.74, .60), (.70, .5), (0, .44)], 30), "hladka", "#241e40", "#4a4078", sh=.2); m.p(kolem(lambda i: move(hvezda(.13, .065, 5, .04, .01), (.745, 0, .33), (0, 0, pi/2)), 8), "hladka.svit", "#ff6ab0", "#ffd05a", sh=0, ao=0)
    m.p(lathe([(.74, .55), (.5, .57), (.3, .55), (0, .58)], 26), G, "#ffffff", u="barva", sh=.1)
    for a, h, c, t in ((.4, 1.25, VO[1], .22), (2.4, 1.05, VO[2], .28), (4.3, 1.15, VO[5], .25)): q = Vector((math.cos(a), math.sin(a), 0)); p0 = q*.12+Vector((0, 0, .3)); p1 = q*(.12+t*h)+Vector((0, 0, .3+h)); m.p(tube([p0, p0.lerp(p1, .72)], .045, 7), "hladka", *c); m.p(tube([p0.lerp(p1, .70), p0.lerp(p1, .80)], .055, 8), "lesk.kov", ZL, ZL2, sh=0); m.p(tube([p0.lerp(p1, .79), p0.lerp(p1, .88), p1], [.05, .085, .01], 9), G, "#ffffff", u="barva", sh=.1)
    m.hotovo()
def lampa__jeskyne():
    m = Model(); m.uzel("svetlo", (0, 0, 1.55)); voskovka(m, (0, 0, 0), 1.35, .15, VO[4]); m.p(tube([(0, 0, 1.3), (0, 0, 1.42)], .02, 5), "hladka", "#2a2438"); m.p(move(plamen_tvar(.42, .13, 2, 2), (0, 0, 1.38)), "hladka.svit", "#ffd23c", shade=lambda co, no: mix(lin("#fff0a0"), lin("#ff8a1e"), min(1, max(0, (co.z-1.38)/.42)))[:3], sh=0, ao=0); m.p(kapky_dolu(.15, 1.18, 7, 2, (.03, .05), (.08, .3)), "hladka", *VO[4]); m.p(polstar((.5, .5, .14), (0, 0, .05), .05, 3), "hladka", "#1c1830", "#3a3258"); m.hotovo(ao=.4)
def bedna__jeskyne():
    """Krabička pastelek."""
    m = Model(); m.p(polstar((.96, .96, .74), (0, 0, .38), .06, 4), "hladka", "#231d3e", "#40376a", sh=.15); m.p(polstar((.88, .88, .1), (0, 0, .72), .03, 3), "hladka", "#0e0b1a", sh=0)
    for i in range(4):
        for j in range(4): c = VO[(i*2+j*3) % 6]; x = -.33+i*.22; y = -.33+j*.22; m.p(lathe([(.105, .5), (.105, .86)], 6, (x, y, 0)), G, *c, sh=0, ang=20); m.p(lathe([(.104, .86), (.05, .95)], 10, (x, y, 0)), "drevo", "#d8a468", "#ffdca4", sh=0); m.p(lathe([(.05, .95), (.03, .995), (0, 1.0)], 8, (x, y, 0)), "hladka", *c, sh=0)
    for s in range(4):
        for i in range(3): m.p(move(tube(curve([(-.36, -.485, .20+i*.17), (-.12, -.49, .27+i*.17), (.12, -.49, .16+i*.17), (.36, -.485, .24+i*.17)], 5), .026, 5), rot=(0, 0, s*pi/2)), "hladka.svit", *VO[(s+i*2) % 6], sh=0, ao=0)
    m.hotovo()
def sud__jeskyne():
    """Kelímek barvy."""
    m = Model(); m.p(lathe([(.38, 0), (.40, .04), (.40, .72), (.36, .74)], 26), "hladka", "#2c2546", "#5a5080", sh=.2); m.p(lathe([(.405, .20), (.405, .56)], 26, cap=False), "papir", "#e8d8b4", "#fff4d8", sh=0); m.p(lathe([(.37, .70), (.43, .74), (.40, .80), (.2, .79), (0, .80)], 26), G, *VO[5], sh=0); m.p(kapky_dolu(.415, .76, 8, 5, (.04, .06), (.08, .34)), G, *VO[5], sh=0); m.p(move(hvezda(.12, .06, 5, .03, .01), (0, -.41, .38)), G, *VO[5], sh=0); m.hotovo()
def pastelky_obri():
    m = Model()
    for x, y, h, r, c, n in ((0, 0, 3.4, .34, VO[3], (.05, .04, 0)), (.68, .15, 2.4, .28, VO[5], (0, .16, .4)), (-.62, .1, 2.0, .26, VO[1], (.05, -.18, .2)), (.12, -.55, 1.3, .20, VO[2], (.14, .02, 0))): pastelka(m, (x, y, 0), h, r, c, n)
    m.hotovo(dosah=.8)
def pastelky_obri_2():
    m = Model(); voskovka(m, (0, 0, -.1), 2.4, .42, VO[0], (.04, -.08, 0)); voskovka(m, (.80, .2, -.1), 1.5, .34, VO[2], (0, .12, 0)); pastelka(m, (-.72, -.1, 0), 1.9, .24, VO[4], (.05, -.16, 0)); m.hotovo(dosah=.8)
def hobliny():
    """Hoblina z ořezávátka: vějíř se zoubkovaným barevným okrajem."""
    m = Model()
    for p, R, c, a0, n in (((-.05, 0, .02), .30, VO[0], 0, (.25, .1, .3)), ((.24, .12, .02), .20, VO[3], 1.2, (-.2, .2, 0))):
        bm = bmesh.new(); N = 26; A = []; B = []; C = []
        for i in range(N+1): t = i/N; a = a0+t*TAU*1.15; z = .13*t; w = 1+.06*(1 if i % 2 else -1); A.append(bm.verts.new((.05*math.cos(a), .05*math.sin(a), z+.10))); B.append(bm.verts.new((R*.86*math.cos(a), R*.86*math.sin(a), z+.03))); C.append(bm.verts.new((R*w*math.cos(a), R*w*math.sin(a), z+.05)))
        for i in range(N): bm.faces.new([A[i], B[i], B[i+1], A[i+1]]); bm.faces.new([B[i], C[i], C[i+1], B[i+1]])
        s = bmesh.ops.duplicate(bm, geom=bm.verts[:]+bm.faces[:]); bmesh.ops.reverse_faces(bm, faces=[f for f in s["geom"] if isinstance(f, bmesh.types.BMFace)]); r1 = R*.9
        m.p(move(bm, p, n), "hladka", *c, shade=lambda co, no, p=p, r1=r1, c=c: lin(c[1] if (co-Vector(p)).length > r1 else "#f2cf9a")[:3], nrm=up(.7), sh=0)
    m.hotovo(ao=.3)
def voskovky():
    m = Model(); voskovka(m, (-.12, 0, 0), .55, .10, VO[5], (0, -.10, 0)); voskovka(m, (.12, .06, 0), .40, .10, VO[1], (0, .14, 0)); voskovka(m, (.02, -.20, .09), .42, .085, VO[2], (0, pi/2-.05, .5)); m.hotovo(ao=.4)

# ================= led: pletení a peřiny =================
PL = "vlna.plet.hladke"; PZ = "vlna.prize.hladke"
def bambule(m, p, r, c=("#e4e8fa", "#ffffff"), u=""): m.p(wobble(ball(r, p, 3), r*.22, 7/r*.25, 3), "vlna.plst.hladke", *c, u=u, sh=.15, ang=180)
def klubko(m, p, r, c, u=""):
    m.p(ball(r*.95, p, 3), PZ, *c, u=u, sh=.2); q = rnd(int(r*100))
    for i in range(7):
        R = Euler((q.uniform(0, 3), q.uniform(0, 3), 0)).to_matrix(); m.p(tube([Vector(p)+R @ Vector((r*math.cos(t), r*math.sin(t), (i % 3-1)*r*.18)) for t in np.linspace(0, TAU, 18)], r*.10, 5), PZ, *c, u=u, sh=.1, ao=.6)
def polstarek(m, s, p, c, rot=(0, 0, 0), pr=None, mat_="vlna.plocha.hladke"):
    b = polstar((s[0], s[1], s[2]*.5), (0, 0, 0), s[2]*.24, (7, 7, 3), (0, 0, s[2]*.42)); f = (lambda co, no: lin(pr if int(math.floor((move_inv(co, p, rot).x/s[0]+.5)*7)) % 2 else c[1])[:3]) if pr else None
    m.p(move(b, p, rot), mat_, *c, shade=f, sh=.2, ang=180)
    for x in (-1, 1):
        for y in (-1, 1): m.p(move(ball(s[2]*.17, (x*s[0]*.49, y*s[1]*.49, 0), 1), p, rot), "hladka", ZL, ZL2, sh=0)
def move_inv(co, p, rot): return Euler(rot).to_matrix().inverted() @ (Vector(co)-Vector(p))
def jehlice(m, p, h, r, c, u="", n=(0, 0, 0)): D = lambda b: move(b, p, n); m.p(D(tube([(0, 0, -.05), (0, 0, h*.94), (0, 0, h)], [r, r, r*.2], 8)), "lesk.kov", *c, u=u, sh=0); m.p(D(ball(r*2.1, (0, 0, h*.99), 2)), G, *c, u=u, sh=0)
SV = [("#a81c34", "#f0485a"), ("#1f56a8", "#5a9cf0"), ("#c98a1c", "#ffd666"), ("#2c8a72", "#7ad8b8")]
def brana__led():
    m = Model(); m.uzel("mriz")
    for s, c in ((-1, SV[0]), (1, SV[1])):
        z = 0
        for i in range(5): m.p(move(lathe([(0, 0), (.30, .0), (.40, .10), (.42, .20), (.40, .30), (.30, .40), (0, .40)], 20), (s*1.80, 0, z)), PL, *(c if i % 2 == 0 else ("#cfd6f0", "#ffffff")), sh=.15); z += .385
        bambule(m, (s*1.80, 0, z+.30), .36)
    for i in range(7): jehlice(m, (-1.23+i*.41, 0, .05), 2.12+.10*(i % 2), .045, SV[2] if i % 2 else ("#8a94b4", "#eef4ff"), u="mriz")
    for z, c in ((.5, SV[0]), (1.6, SV[1])): m.p(tube([(-1.45+i*.145, -.06*math.sin(i*pi/2), z+.05*math.sin(i*1.4)) for i in range(21)], .075, 7), PZ, *c, u="mriz", sh=.1)
    klubko(m, (0, -.05, 1.06), .36, SV[3], u="mriz"); m.hotovo()
def kasna__led():
    """Hrnek horkého kakaa s pěnovými bonbony v pleteném návleku."""
    m = Model(); m.uzel("barva", (0, 0, .3)); m.p(lathe([(.66, 0), (.74, .05), (.80, .45), (.82, .78), (.86, .84), (.80, .87), (.74, .80), (.70, .7), (0, .66)], 32), G, "#c8d4f0", "#ffffff", sh=.2); m.p(lathe([(.80, .14), (.86, .18), (.89, .40), (.89, .58), (.85, .64)], 32, cap=False), PL, *SV[0], sh=.1); m.p(lathe([(.885, .34), (.90, .39), (.885, .44)], 32, cap=False), PL, "#e8ecfa", "#ffffff", sh=0)
    m.p(tube(curve([(.80, 0, .70), (1.12, 0, .76), (1.20, 0, .48), (1.05, 0, .24), (.80, 0, .26)], 5), .085, 9), G, "#c8d4f0", "#ffffff"); m.p(lathe([(.76, .79), (.5, .81), (.3, .79), (0, .82)], 28), G, "#ffffff", u="barva", sh=.1)
    for x, y, s, a in ((-.28, -.18, .26, .3), (.22, -.30, .24, 1.1), (.10, .22, .28, .6), (-.32, .30, .20, 0)): m.p(move(polstar((s, s, s*.8), (0, 0, 0), .06, 3), (x, y, .88), (.1, .05, a)), "snih", "#f0dfe6", "#ffffff", sh=.1)
    m.p(tube(curve([(.02, .02, .8), (-.05, .05, 1.1), (.08, .0, 1.35), (0, .02, 1.62)], 6), [.06, .10, .10, .09, .08, .08, .09, .09, .08, .07, .06, .06, .05, .05, .04, .03, .02, .01, .01], 7), G, "#ffffff", u="barva", sh=0, ao=0); m.hotovo()
def lampa__led():
    """Noční lampička s látkovým stínidlem."""
    m = Model(); m.uzel("svetlo", (0, 0, 1.55)); m.p(lathe([(.30, 0), (.32, .05), (.12, .12), (.06, .2), (.10, .5), (.14, .66), (.08, .84), (.045, .95), (.045, 1.5)], 18), G, "#5a78c8", "#b8d0ff", sh=.2)
    m.p(fn(lathe([(.46, 1.36), (.27, 1.90)], 40, cap=False), lambda c: Vector((c.x*(1+.03*math.cos(math.atan2(c.y, c.x)*20)), c.y*(1+.03*math.cos(math.atan2(c.y, c.x)*20)), c.z))), "hladka.svit", "#ff9a5a", "#ffe6a0", sh=0, ao=0)
    for i in range(16): bm = ball(.045, P(.465, TAU*i/16, 1.35), 1); m.p(bm, "vlna.plst.hladke", "#e8ecfa", "#ffffff", sh=0, ao=0)
    bambule(m, (0, 0, 1.96), .10, SV[0]); m.hotovo(ao=.4)
def bedna__led():
    """Dárek převázaný přízí."""
    m = Model(); m.p(polstar((.96, .96, .96), (0, 0, .49), .08, 5, .0), "vlna.plocha.hladke", *SV[1], sh=.2)
    for s in range(2): m.p(move(polstar((.22, 1.0, 1.0), (0, 0, .5), .06, (3, 5, 5)), rot=(0, 0, s*pi/2)), PL, *SV[0], sh=.1)
    for s in range(4):
        for x, z in ((-.30, .28), (.30, .72), (-.29, .75), (.31, .25)): m.p(move(ball((.07, .02, .07), (x, -.475, z), 1), rot=(0, 0, s*pi/2)), "hladka", "#dfe6fb", "#ffffff", sh=0, ao=0)
    m.hotovo()
def smrk_pleteny():
    m = Model(); m.p(tube([(0, 0, -.1), (0, 0, .7)], .15, 9), "kura", "#7a4a34", "#b87e50"); z = .45
    for i, (R, h) in enumerate(((1.0, 1.15), (.80, 1.05), (.58, .95))): m.p(fn(lathe([(R*.9, z), (R, z+.07), (R*.93, z+.18), (R*.45, z+h*.7), (R*.12, z+h)], 26), lambda c: Vector((c.x, c.y, c.z+.04*math.sin(math.atan2(c.y, c.x)*7)))), PL, *(("#1f6a62", "#6accb0") if i != 1 else ("#d4dcf4", "#ffffff")), sh=.3); m.p(lathe([(R*.88, z-.03), (R*1.03, z+.02), (R*1.03, z+.12), (R*.9, z+.15)], 26, cap=False), "vlna.plst.hladke", "#dfe6fb", "#ffffff", sh=0); z += h*.62
    bambule(m, (0, 0, z+.52), .22, SV[0]); m.hotovo(dosah=.8)
def smrk_pleteny_2():
    m = Model(); m.p(tube([(0, 0, -.1), (0, 0, .5)], .12, 9), "kura", "#7a4a34", "#b87e50"); m.p(lathe([(.62, .35), (.70, .42), (.62, .60), (.36, 1.4), (.10, 2.2), (0, 2.3)], 26), PL, "#8a2438", "#f06a70", sh=.3)
    for k, zz in enumerate((.75, 1.2, 1.62)): R = np.interp(zz, [.6, 1.4, 2.2], [.62, .36, .10]); m.p(tube([P(R+.02, a, zz+.05*math.sin(a*6)) for a in np.linspace(0, TAU, 37)], .035, 5), PZ, "#e8ecfa", "#ffffff", sh=0)
    m.p(lathe([(.60, .30), (.74, .36), (.74, .46), (.62, .50)], 26, cap=False), "vlna.plst.hladke", "#dfe6fb", "#ffffff", sh=0); bambule(m, (0, 0, 2.34), .17); m.hotovo(dosah=.8)
def polstare():
    m = Model(); polstarek(m, (1.5, 1.25, .50), (0, 0, .24), ("#b8c4ec", "#ffffff"), (0, 0, .2)); polstarek(m, (1.25, 1.05, .46), (.08, .04, .64), SV[0], (.05, .03, .7), "#f0485a"); polstarek(m, (.95, .85, .40), (-.04, 0, 1.0), SV[2], (-.04, .06, .1)); m.hotovo()
def klubka():
    m = Model(); klubko(m, (-.20, .04, .23), .25, SV[0]); klubko(m, (.22, .10, .18), .20, SV[2]); klubko(m, (.06, -.24, .14), .15, SV[3]); m.p(tube(curve([(.12, -.36, .03), (.36, -.44, .02), (.42, -.24, .02), (.62, -.30, .02)], 5), .022, 5), PZ, *SV[3]); m.hotovo()
def knofliky():
    m = Model()
    for p, r, c, n in (((-.12, .03, .035), .15, SV[1], (.08, 0, 0)), ((.15, .08, .03), .11, SV[2], (0, -.1, 0)), ((.05, -.16, .03), .10, SV[0], (0, 0, 0))): m.p(move(lathe([(r*.9, -.03), (r, 0), (r*.95, .035), (r*.75, .03), (r*.7, .012), (0, .012)], 18), p, n), G, *c, sh=0); m.p(move(merge(*[ball((r*.13, r*.13, .012), (x*r*.27, y*r*.27, .016), 1) for x in (-1, 1) for y in (-1, 1)]), p, n), "hladka", "#1c1830", sh=0, ao=0)
    m.hotovo(ao=.4)

# ================= zámek: knihy, psací stůl =================
KN = [("#7a1c30", "#c8405a"), ("#1c3a72", "#4a7ac8"), ("#1f5a4c", "#4aa88c"), ("#a8661c", "#f0b04a"), ("#4a2466", "#9058b8")]
def brana__zamek():
    m = Model(); m.uzel("mriz"); q = rnd(6)
    for s in (-1, 1):
        z = 0; 
        for i in range(7): T = q.uniform(.24, .38); kniha(m, (.74+q.uniform(-.06, .06), .86+q.uniform(-.08, .08), T), (s*1.80, 0, z+T/2), q.uniform(-.25, .25)+pi/2, KN[(i*2+(s > 0)) % 5]); z += T
        m.p(lathe([(.26, z), (.30, z+.05), (.32, z+.22), (.24, z+.32), (.13, z+.36), (.15, z+.44), (.10, z+.45), (0, z+.40)], 20, (s*1.80, 0, 0)), "lesk.inkoust", "#141030", "#3a3070")
    for i in range(7):       # mříž z psacích per hrotem vzhůru
        x = -1.23+i*.41; m.p(tube([(x, 0, .05), (x, 0, 1.0), (x, 0, 1.72)], [.05, .075, .06], 9), G, *KN[(i*2) % 5], u="mriz", sh=.1); m.p(tube([(x, 0, 1.66), (x, 0, 1.80)], .072, 9), "lesk.kov", ZL, ZL2, u="mriz", sh=0); m.p(move(lathe([(.055, 0), (.085, .12), (.05, .34), (0, .50)], 10), (x, 0, 1.78), s=(1, .5, 1)), "lesk.kov", "#8a94b4", "#ffffff", u="mriz", sh=0)
    for z in (.5, 1.5): m.p(polstar((2.9, .10, .14), (0, -.02, z), .04, 3), "lesk.kov", ZL, ZL2, u="mriz", sh=0)
    m.p(move(lathe([(0, -.08), (.36, -.08), (.42, -.03), (.42, .03), (.36, .08), (0, .08)], 24), (0, 0, 1.0), (pi/2, 0, 0)), G, "#8a1428", "#e0384c", u="mriz", sh=0); m.p(move(hvezda(.22, .11, 5, .05, .015, 0), (0, -.10, 1.0)), "lesk.kov", ZL, ZL2, u="mriz", sh=0); m.hotovo()
def kasna__zamek():
    """Velký kalamář na stohu knih s brkem."""
    m = Model(); m.uzel("barva", (0, 0, .3)); kniha(m, (1.5, 1.7, .22), (0, 0, .11), .2, KN[0]); kniha(m, (1.3, 1.45, .20), (0, 0, .32), -.25, KN[1]); m.p(lathe([(.52, .42), (.60, .48), (.62, .70), (.54, .86), (.40, .94), (.36, 1.02), (.42, 1.06), (.42, 1.12), (.34, 1.12), (.30, 1.02), (0, .98)], 30), "lesk.krystal", "#8a90c0", "#e4ecff", sh=.1)
    m.p(lathe([(.33, 1.07), (.2, 1.09), (0, 1.12)], 22), G, "#ffffff", u="barva", sh=.1); m.p(kapky_dolu(.42, 1.10, 9, 4, (.045, .075), (.10, .42), 1.18), G, "#ffffff", u="barva", sh=.1)
    m.p(tube(curve([(.05, 0, 1.0), (.18, .05, 1.4), (.42, .1, 1.85)], 5), [.03]*6+[.022]*5, 6), "hladka", "#e8dcc8", "#ffffff"); m.p(move(list_tvar(.95, .34, .03, 8, ohyb=.25, zub=.10), (.10, .02, 1.22), (.4, -1.05, .2)), "hladka", "#c8d0f0", "#ffffff", sh=0); m.hotovo()
def lampa__zamek():
    """Kancelářská lampička."""
    m = Model(); m.uzel("svetlo", (.55, 0, 1.55)); kniha(m, (.56, .70, .14), (0, 0, .07), .3, KN[4]); m.p(lathe([(.22, .14), (.22, .19), (.06, .22)], 18), "lesk.kov", ZL, ZL2, sh=0); m.p(tube(curve([(0, 0, .2), (0, 0, 1.2), (.05, 0, 1.8), (.28, 0, 2.05), (.50, 0, 1.92)], 5), .038, 8), "lesk.kov", ZL, ZL2, sh=0); D = lambda b: move(b, (.55, 0, 1.80), (0, -.18, 0)); m.p(D(lathe([(.32, -.20), (.30, -.10), (.22, .04), (.09, .11), (0, .12)], 22, cap=False)), G, "#0f5a4c", "#3ab890", sh=0); m.p(D(lathe([(.29, -.12), (.33, -.205), (.30, -.21), (.2, .0)], 22, cap=False)), "lesk.kov", ZL, ZL2, sh=0); m.p(D(ball((.15, .15, .14), (0, 0, -.13), 2)), "hladka.svit", "#ffd060", "#fff4c0", sh=0, ao=0); m.hotovo(ao=.4)
def bedna__zamek():
    """Balík knih svázaný stuhou."""
    m = Model(); z = 0
    for i, T in enumerate((.27, .22, .26, .245)): kniha(m, (.96, .98, T-.005), (0, 0, z+T/2), 0, KN[(i*2) % 5], hrbet=-1 if i % 2 else 1); z += T
    for s in range(2): m.p(move(polstar((.14, 1.0, 1.0), (0, 0, .5), .03, (3, 4, 4)), rot=(0, 0, s*pi/2)), "latka", "#c8203c", "#ff6a70", sh=.1)
    m.hotovo()

if __name__ == "__main__":
    POM = ("pruh", "hul", "poleva", "slehacka", "tresen", "obalka", "bonbon", "cibulak", "salek", "kvitek", "talir", "konev", "lzice", "pastelka", "voskovka", "bambule", "klubko", "polstarek", "move_inv", "jehlice", "_tycka", "lathe", "tube", "ball")
    POROST = {'salky': .5, 'cajnik': .55, 'klubka': .6, 'lzicky': .7, 'pusinky': .55, 'kvet_porcelan': .7, 'dortik': .55, 'polstare': .8, 'knofliky': .6, 'lizatko': .6, 'hulky': .6, 'zele': .7, 'smrk_pleteny': .7, 'smrk_pleteny_2': .7, 'voskovky': .7, 'brana__mlyn': .6, 'bedna__jeskyne': .8}
    def s_siti(n, f): return lambda: (RIDKE.__setitem__(0, POROST.get(n, 1.)), f())
    main({k: s_siti(k, v) for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and k not in POM+("s_siti",)})
