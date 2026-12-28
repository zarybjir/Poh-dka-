"""Herní předměty. Rozměry v metrech, popis uzlů v SPEC a v komentářích."""
from prostredi_lib import *
D1, D2, D3 = "#c98a4b", "#e0a660", "#8a5230"   # dřevo: střední, světlé, tmavé
ZL, ZL2 = "#e0a024", "#ffd95e"                 # zlato/mosaz
KA, KA2 = "#a9a3b8", "#d6d0dc"                 # kámen
ZEL, ZEL2 = "#4f8f3a", "#9ccf52"               # list
def nyty(m, body, r=.03, c=ZL, c2=ZL2, u=""):
    for p in body: m.p(ball(r, p, 1), "kov", c, c2, u=u)
def bedna():
    m = Model(); m.p(polstar((.9, .9, .92), (0, 0, .5), .05), "drevo", D3, sh=.2)
    for s in range(5):       # 4 stěny a víko
        for i in range(4):
            b = lat((.205, .06, .86), (-.33+i*.22, -.455, .5), .022)
            if s < 4: move(b, (0, 0, 0), (0, 0, s*pi/2))
            else: natoc(b, (0, 0, .5), (-pi/2, 0, 0))
            m.p(b, "drevo", D1, D2, var=.13)
    for s in range(4):       # rámy
        for z in (.09, .91): m.p(move(lat((.98, .1, .16), (0, -.47, z), .035), rot=(0, 0, s*pi/2)), "hladka", "#a5632f", "#c17a3e", var=.06)
        m.p(move(lat((.16, .10, .98), (-.42, -.47, .5), .035), rot=(0, 0, s*pi/2)), "hladka", "#a5632f", "#c17a3e", var=.06)
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                m.p(polstar((.23, .23, .23), (x*.4, y*.4, .5+z*.4), .06), "kov", ZL, ZL2, sh=.2)
    R = [(x*.42, -.525, z) for x in (-1, 1) for z in (.09, .91)]
    for s in range(4): nyty(m, [Matrix.Rotation(s*pi/2, 3, "Z") @ Vector(q) for q in R], .035, "#fff0b0", "#fff6cf")
    m.hotovo()
def kalisek():
    m = Model(); m.uzel("barva", (0, 0, .82))
    # kamenný podstavec
    for k in kamenny_kruh(.24, .16, 7, .22, 0, 3, .05): m.p(k, "hladka", "#8f8aa3", "#c3bccb", var=.08)
    m.p(lathe([(.30, .13), (.31, .17), (.27, .21), (.17, .25), (.13, .32), (.14, .37), (.10, .40)], 14), "hladka", KA, KA2)
    # kalich
    m.p(lathe([(.10, .38), (.17, .41), (.18, .44), (.08, .48), (.075, .52), (.16, .555), (.28, .62), (.355, .71), (.375, .81), (.40, .845), (.385, .872), (.355, .87), (.33, .82), (0, .80)], 18), "hladka", "#cdb8a6", "#fffaf0", sh=.35)
    m.p(kolem(lambda i: ball((.035, .045, .06), (.345, 0, .69), 1), 8, faze=.2), "kov", ZL, ZL2)
    for s in (-1, 1): m.p(tube(curve([(s*.35, 0, .80), (s*.50, 0, .84), (s*.52, 0, .70), (s*.40, 0, .60), (s*.30, 0, .64)], 4), .032, 7), "kov", ZL, ZL2)
    # barva: hladina s vlnkou, přetékající kapky
    m.p(lathe([(.36, .815), (.375, .845), (.34, .875), (.24, .868), (.19, .89), (.12, .872), (.06, .90), (0, .915)], 20), "hladka", "#ffffff", u="barva", sh=.12, ao=.4)
    q = rnd(4); o = []
    for a, L, w in ((-2.0, .30, .05), (-1.35, .17, .042), (-2.75, .16, .04), (-.7, .26, .05), (.4, .2, .045), (1.5, .28, .05), (2.5, .2, .045)):
        o.append(tube([P(.33, a, .862), P(.41, a, .872), P(.425, a, .80), P(.405, a, .80-L*.6), P(.385-.05*(L > .25), a, .80-L)], [w*.5, w, w*.95, w*.75, w*1.15], 6)); o.append(ball((w*1.2, w*1.2, w*1.4), P(.385-.05*(L > .25), a, .795-L), 1))
    m.p(merge(*o), "hladka", "#ffffff", u="barva", sh=.15, ao=.5)
    # mech a kvítek u paty
    m.p(merge(*[ball((.09, .06, .05), P(.35, a, .02), 1) for a in (-1.9, -.4, .9, 2.6)]), "listi", ZEL, ZEL2, sh=.2)
    m.hotovo()
def houba_pruzna():
    m = Model(); m.uzel("klobouk", (0, 0, .42))
    m.p(wobble(lathe([(.30, 0), (.31, .05), (.25, .14), (.21, .26), (.20, .38), (.24, .47), (0, .5)], 18), .03, 4, 2), "hladka", "#f0d9b8", "#fff6e2", sh=.25)
    m.p(fn(lathe([(.20, .34), (.33, .25), (.36, .235), (.34, .27), (.21, .37)], 20), lambda c: Vector((c.x, c.y, c.z+.025*math.sin(math.atan2(c.y, c.x)*7)*(c.xy.length > .28)))), "hladka", "#f3dcc0", "#fff8ea", sh=.15)
    # klobouk
    pr = [(.20, .44), (.45, .43), (.62, .42), (.69, .44), (.70, .49), (.66, .57), (.57, .665), (.43, .745), (.25, .79), (0, .805)]
    def f(c): a = math.atan2(c.y, c.x); r = c.xy.length; k = 1+.022*math.sin(a*3+1)+.012*math.sin(a*5); return Vector((c.x*k, c.y*k, c.z+.012*math.sin(a*4)*r))
    def sc(co, no): return "#f5d7b4" if no.z < -.35 and co.z < .47 else mix(lin("#c51f2e"), lin("#ff5a45"), min(1, max(0, (co.z-.42)/.36)))[:3]
    m.p(fn(lathe(pr, 28), f), "hladka", "#e0322f", u="klobouk", shade=sc, sh=.0)
    m.p(kolem(lambda i: tube([(.24, 0, .435), (.45, 0, .418), (.63, 0, .425)], [.012, .018, .010], 4, False), 20), "hladka", "#e2b98e", u="klobouk")
    def povrch(r):
        for (r0, z0), (r1, z1) in zip(pr[4:], pr[5:]):
            if r1 <= r <= r0: t = (r0-r)/(r0-r1); n = Vector((z1-z0, 0, r0-r1)).normalized(); return lerp(z0, z1, t), n
    for r, a, w in ((.03, 0, .125), (.36, .3, .105), (.37, 1.55, .085), (.35, 2.65, .11), (.36, 3.9, .08), (.37, 5.05, .11), (.59, .95, .075), (.60, 2.1, .06), (.59, 3.3, .08), (.60, 4.45, .07), (.59, 5.7, .075)):
        z, n = povrch(r); n = Vector((n.x*math.cos(a), n.x*math.sin(a), n.z)); m.p(smer(ball((w, w*.94, w*.36), sub=2), n, P(r, a, z)), "hladka", "#ffe9cf", "#fffdf2", u="klobouk", sh=.12)
    m.p(kolem(lambda i: list_tvar(.26+.05*(i % 3), .12, .02, 4, ohyb=.3), 7, faze=.4), "listi", ZEL, ZEL2, sh=.2)
    m.hotovo()
def kasna():
    m = Model(); m.uzel("barva", (0, 0, .3))
    m.p(lathe([(.92, 0), (.92, .07), (.86, .10), (.5, .10)], 24), "hladka", "#8a859c", "#b5aebf")
    for i, k in enumerate(kamenny_kruh(.72, .34, 12, .2, .08, 5, .06, puff=.025)): m.p(k, "hladka", "#8d88a4", "#c9c2d0", var=.10)
    for k in kamenny_kruh(.73, .11, 9, .28, .41, 8, .045, faze=.2): m.p(k, "hladka", "#c2bbcb", "#efe9ee", var=.05)
    # sloup a horní miska ve tvaru květu
    m.p(lathe([(.24, .2), (.25, .40), (.17, .50), (.12, .62), (.105, .80), (.13, .90), (.19, .95), (.12, .98)], 14), "hladka", KA, KA2)
    m.p(kolem(lambda i: tube([(.245, 0, .42), (.165, 0, .52), (.115, 0, .66), (.10, 0, .82), (.12, 0, .9)], [.03, .026, .022, .02, .02], 4), 6), "hladka", KA, "#efe9ee")
    def kvet(c): a = math.atan2(c.y, c.x); r = c.xy.length; k = 1+.10*abs(math.sin(a*3))*min(1, r/.35); return Vector((c.x*k, c.y*k, c.z+.05*abs(math.sin(a*3))*(r/.4)**2))
    m.p(fn(lathe([(.10, .93), (.22, .97), (.35, 1.06), (.405, 1.15), (.40, 1.185), (.36, 1.18), (.31, 1.11), (0, 1.08)], 30), kvet), "hladka", KA, "#f2ecf0", sh=.35)
    m.p(kolem(lambda i: ball((.03, .075, .075), (.365, 0, 1.07), 1), 6, faze=pi/6), "kov", ZL, ZL2)
    # voda
    m.p(lathe([(.63, .42), (.50, .44), (.42, .425), (.30, .455), (.2, .43)], 24, cap=False), "hladka", "#ffffff", u="barva", sh=.1, ao=.35)
    m.p(fn(lathe([(.36, 1.14), (.25, 1.165), (.18, 1.15), (.09, 1.20), (.06, 1.30), (0, 1.31)], 24), kvet), "hladka", "#ffffff", u="barva", sh=.1, ao=.35)
    # velká kapka nahoře a stružky do mísy
    m.p(lathe([(0, 1.29), (.09, 1.31), (.125, 1.38), (.10, 1.47), (.05, 1.56), (.015, 1.64), (0, 1.66)], 14), "hladka", "#ffffff", u="barva", sh=.25, ao=0)
    def struzka(i):
        w = .05 if i % 2 else .062; return merge(tube([(.33, 0, 1.16), (.42, 0, 1.18), (.475, 0, 1.08), (.50, 0, .85), (.50, 0, .60), (.50, 0, .44)], [w*.8, w, w*.8, w*.7, w*.85, w*1.5], 6), ball((.10, .10, .035), (.50, 0, .44), 1))
    m.p(kolem(struzka, 6), "hladka", "#ffffff", u="barva", sh=.12, ao=.3)
    # mech, břečťan
    m.p(merge(*[ball((.12, .09, .05), P(.88, a, .09), 1) for a in (-2.2, -.9, .8, 2.4)]), "listi", ZEL, ZEL2, sh=.2)
    q = rnd(2)
    for a0 in (-1.9, .2):
        c = [P(.86-.02*t, a0+.35*math.sin(t*2.2), .06+.13*t) for t in range(5)]; m.p(tube(curve(c, 3), .015, 5), "hladka", "#5b7f35")
        for i, p in enumerate(curve(c, 2)): m.p(move(list_tvar(.15, .13, .015, 3, ohyb=.2), p+P(.02, a0), (.0, -.5+q.uniform(-.3, .3), a0+q.uniform(-1.3, 1.3))), "listi", ZEL, ZEL2, var=.15, sh=.1)
    m.hotovo()
def bedna_led():
    m = Model(); L1, L2 = "#7cc4ea", "#dff6ff"
    m.p(polstar((.98, .98, .98), (0, 0, .49), .09, 5, .02), "led", "#a9d8f2", "#ffffff", sh=.18)
    for i, (x, y, z, r) in enumerate(((-.44, -.44, .1, .1), (.42, -.45, .08, .13), (.44, .43, .09, .1), (-.40, -.40, .95, .12), (.38, .42, .96, .15), (.44, -.40, .97, .09))): m.p(kamen((r, r, r*.8), (x, y, z), i, 1, 5), "snih", "#cfe2f7", "#ffffff", sh=.1)
    m.p(fn(merge(*[ball((.2+.05*(i % 2), .17, .055), P(.26*(i > 0), i*1.25, 1.0), 2) for i in range(6)]), lambda c: c), "snih", "#c8daf4", "#eef4fd", sh=.05)
    for x, y, z, r in ((-.12, -.495, .56, .20), (.24, -.495, .30, .11)):   # vločka na čele
        for k in range(3): m.p(move(box((r*2, .03, .035), (0, 0, 0), .012, 1), (x, y, z), (0, k*pi/3, 0)), "hladka", "#f4fcff", sh=0)
        for k in range(6): m.p(move(box((r*.42, .03, .03), (0, 0, 0), .01, 1), (x+r*.62*math.cos(k*pi/3), y, z+r*.62*math.sin(k*pi/3)), (0, -k*pi/3+pi/2, 0)), "hladka", "#f4fcff", sh=0)
    for a, z0 in ((0, 0), (pi/2, 0), (pi, 0), (-pi/2, 0)):
        for i in range(4): m.p(move(lathe([(.045, .0), (.035, -.06-.03*(i % 3)), (0, -.16-.07*(i % 2))][::-1], 6), P(.49, a, .93)+P((i-1.5)*.21, a+pi/2)), "led", L2, "#ffffff", sh=.05)
    m.hotovo(ao=.4)
def bedna_kamen():
    m = Model(); m.p(polstar((.94, .94, .94), (0, 0, .48), .08, 3), "hladka", "#7b7592", "#a49db4", sh=.3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for z in (.20, .77): m.p(wobble(polstar((.36, .36, .40), (sx*.32, sy*.32, z), .08, 3, .01), .02, 3, z), "hladka", "#8f89a4", "#cdc6d3", var=.08, sh=.15)
    for s in range(4): m.p(move(polstar((.52, .12, .52), (0, -.45, .5), .07, 3, .015), rot=(0, 0, s*pi/2)), "hladka", "#a59fb6", "#d8d1dc", sh=.12)
    for s in range(4):   # runa: spirála se třemi tečkami
        for b in (tube([(.15*(1-t*.8)*math.cos(t*9+1), -.515, .5+.15*(1-t*.8)*math.sin(t*9+1)) for t in np.linspace(0, 1, 18)], .022, 5), ball(.035, (.17, -.515, .33), 1), ball(.035, (-.17, -.515, .67), 1)): m.p(move(b, rot=(0, 0, s*pi/2)), "hladka.svit", "#2aa7b8", sh=0, ao=0)
    m.p(polstar((.5, .5, .1), (0, 0, .95), .05, 3, .02), "hladka", "#b4adc2", "#ddd6e0", sh=.05)
    m.p(merge(*[ball((.10, .08, .04), p, 1) for p in ((-.35, -.3, .98), (-.42, -.2, .95), (.38, .36, .97), (.4, -.44, .05), (-.44, -.42, .04))]), "listi", ZEL, ZEL2, sh=.1)
    m.hotovo()
def paka():
    m = Model(); m.uzel("rameno", (0, 0, .26))
    for k in kamenny_kruh(.24, .14, 7, .20, 0, 4, .05): m.p(k, "hladka", "#8f8aa3", "#c9c2d0", var=.08)
    m.p(polstar((.40, .30, .20), (0, 0, .20), .07, 4, .01), "drevo", D3, D1)
    for y in (-.1, .1): m.p(natoc(lathe([(.20, -.04), (.21, -.03), (.21, .03), (.20, .04)], 16, (0, 0, 0)), (0, 0, 0), (pi/2, 0, 0)) if 0 else move(lathe([(.20, -.035), (.215, -.02), (.215, .02), (.20, .035)], 16), (0, y*1.6, .26), (pi/2, 0, 0)), "kov", ZL, ZL2)
    m.p(move(lathe([(.05, -.22), (.05, .22)], 8), (0, 0, .26), (pi/2, 0, 0)), "kov", "#c07a1c", ZL2)
    m.p(tube([(0, 0, .20), (0, 0, .5), (.01, 0, .82)], [.05, .04, .036], 8), "drevo", D1, D2, u="rameno")
    m.p(lathe([(.055, .56), (.06, .58), (.055, .62)], 8), "kov", ZL, ZL2, u="rameno"); m.p(lathe([(.05, .78), (.075, .80), (.05, .84)], 8), "kov", ZL, ZL2, u="rameno")
    m.p(ball(.125, (.01, 0, .93), 2), "hladka", "#c3272f", "#ff6a55", u="rameno"); m.p(ball((.03, .02, .035), (-.045, -.10, .985), 1), "hladka", "#ffe3d8", u="rameno", sh=0)
    m.hotovo()
def deska():
    m = Model(); m.uzel("deska", (0, 0, .05))
    for i in range(12):
        a = i//3; t = (i % 3-1)*.39; m.p(move(polstar((.385, .15, .085), (t, -.53, .042), .03, 3), rot=(0, 0, a*pi/2)), "hladka", "#857f99", "#b9b2c4", var=.1)
    for a in range(4): m.p(move(polstar((.17, .17, .11), (-.53, -.53, .055), .04, 3), rot=(0, 0, a*pi/2)), "kov", ZL, ZL2)
    m.p(polstar((.90, .90, .09), (0, 0, .075), .04, 3, (0, 0, .012)), "hladka", "#d8955a", "#f0b878", u="deska", sh=.15)
    m.p(move(flat_shape([(p[0], p[1]) for p in obrys([(.27*math.cos(a), .27*math.sin(a)) for a in np.linspace(0, TAU, 8, False)], 3)], .03, .0), (0, 0, .125), (pi/2, 0, 0)), "hladka", "#fff0c8", u="deska", sh=0)
    m.p(move(hvezda(.21, .10, 5, .03, 0), (0, 0, .138), (-pi/2, 0, 0)), "hladka", "#e8632f", u="deska", sh=0)
    m.hotovo()
def sloupek(m, x, h=2.5, r=.26, seed=0, hlavice=True):
    """Kamenný sloupek z balvanů se zlatou koulí."""
    q = rnd(seed); n = 5; z = 0
    for i in range(n):
        hh = h/n; m.p(natoc(polstar((r*2*q.uniform(.94, 1.06)*(1.14 if i == 0 else 1), r*2*q.uniform(.94, 1.06)*(1.14 if i == 0 else 1), hh*.985), (x+q.uniform(-.02, .02), 0, z+hh/2), .07, 3, .02), (x, 0, z), (0, 0, q.uniform(-.09, .09))), "hladka", "#8f89a4", "#cbc4d1", var=.09, sh=.2); z += hh
    if hlavice:
        m.p(polstar((r*2.5, r*2.5, .14), (x, 0, z+.06), .05, 3), "hladka", "#b9b2c4", "#ece6ec"); m.p(lathe([(.10, z+.12), (.13, z+.15), (.09, z+.18), (.15, z+.24), (.18, z+.32), (.15, z+.41), (.06, z+.48), (0, z+.52)], 12, (x, 0, 0)), "kov", ZL, ZL2)
def brectan(m, body, n=2, s=.13, seed=0, u=""):
    q = rnd(seed); K = curve(body, 3); m.p(tube(K, .014, 4), "hladka", "#5b7f35", u=u)
    for i, p in enumerate(curve(body, n)): m.p(move(list_tvar(s*q.uniform(.8, 1.2), s*.9, .015, 3, ohyb=.2), p, (q.uniform(-.4, .4), q.uniform(-.2, .8), q.uniform(-2.8, -.3))), "listi", ZEL, ZEL2, var=.15, sh=.1, u=u)
def brana():
    m = Model(); m.uzel("mriz", (0, 0, 0))
    for s in (-1, 1): sloupek(m, s*1.78, 2.5, .25, 5+s)
    for s in (-1, 1):
        for y in (-.1, .1): m.p(lat((.05, .06, 2.4), (s*1.52, y, 1.2), .02), "kov", "#8a5a20", ZL)
    for i in range(7):
        x = -1.26+i*.42; m.p(tube([(x, 0, .10), (x, 0, 2.18)], .052, 7), "kov", "#4d4a78", "#8c8cc4", u="mriz"); m.p(lathe([(0, -.0), (.055, .10), (.052, .14)], 7, (x, 0, 0)), "kov", ZL, ZL2, u="mriz"); m.p(lathe([(.05, 2.16), (.085, 2.21), (.05, 2.25), (.06, 2.31), (0, 2.46)], 7, (x, 0, 0)), "kov", ZL, ZL2, u="mriz")
    for z in (.45, 1.75): m.p(polstar((2.94, .12, .13), (0, 0, z), .04, 3), "kov", "#4d4a78", "#8c8cc4", u="mriz"); [m.p(ball((.055, .035, .055), (-1.26+i*.42, -.07, z), 1), "kov", ZL, ZL2, u="mriz") for i in range(7)]
    m.p(hvezda(.34, .17, 5, .12, .03, 1.1), "kov", ZL, ZL2, u="mriz"); m.p(move(lathe([(.36, -.05), (.42, -.05), (.42, .05), (.36, .05), (.36, -.05)], 20, cap=False), (0, 0, 1.1), (pi/2, 0, 0)), "kov", ZL, ZL2, u="mriz")
    brectan(m, [(-1.95, -.3, 0), (-1.72, -.32, .5), (-1.92, -.3, 1.0), (-1.7, -.3, 1.6)], 2, .17, 2)
    m.hotovo()
def oblouk(m, R, z, n, th, d, seed=0, c=("#9a94ad", "#dcd5df"), klenak=True, k=1., u=""):
    """Kamenný oblouk v rovině XZ se středem ve výšce z."""
    q = rnd(seed)
    for i in range(n):
        a0 = pi*i/n; a1 = pi*(i+1)/n; g = (a1-a0)*.95; mid = (a0+a1)/2; big = klenak and i == n//2; t = th*(1.35 if big else q.uniform(.94, 1.06))
        def f(co, mid=mid, g=g, t=t): r = R+(co.x+.5)*t; a = mid+co.z*g; return Vector((r*math.cos(a), co.y, z+r*math.sin(a)*k))
        m.p(fn(polstar((1, d*(1.12 if big else q.uniform(.96, 1.04)), 1), (0, 0, 0), .10, (3, 3, 4)), f), "kov" if big else "hladka", *((ZL, ZL2) if big else c), var=.08, sh=.15, u=u)
def brana_velka():
    m = Model(); H = 2.5
    for s, k in ((-1, "kridlo_l"), (1, "kridlo_p")): m.uzel(k, (s*2.42, 0, 0))
    for s in (-1, 1): sloupek(m, s*2.85, H, .38, 3+s, False)
    oblouk(m, 2.5, H, 11, .62, .8, 2, k=.8)
    m.p(move(hvezda(.33, .165, 5, .14, .04, H+2.5*.8+.36), (0, -.46, 0)), "hladka", "#e8632f", "#ffb347"); 
    # křídla: prkna do oblouku
    for s, kk in ((-1, "kridlo_l"), (1, "kridlo_p")):
        for i in range(5):
            x = .245+i*.48; h = H+math.sqrt(max(0, 2.44**2-min(2.43, max(0, x-.24))**2))*.8+.12
            m.p(lat((.465, .14, h), (s*x, .02, h/2+.03), .035), "drevo", "#a86234", "#d8944f", u=kk, var=.1, sh=.25)
        for z, l in ((.6, 2.1), (2.2, 2.1)):
            m.p(lat((l, .06, .17), (s*1.35, -.08, z), .03), "kov", "#4d4a78", "#8c8cc4", u=kk)
            m.p(tube([(s*(.42-.0), -.09, z), (s*.32, -.09, z+.13), (s*.18, -.09, z+.10), (s*.2, -.09, z-.02)], [.05, .045, .035, .03], 6), "kov", "#4d4a78", "#8c8cc4", u=kk); m.p(tube([(s*(.42-.0), -.09, z), (s*.32, -.09, z-.13), (s*.18, -.09, z-.10), (s*.2, -.09, z+.02)], [.05, .045, .035, .03], 6), "kov", "#4d4a78", "#8c8cc4", u=kk)
            for i in range(4): m.p(ball((.05, .035, .05), (s*(.7+i*.5), -.115, z), 1), "kov", ZL, ZL2, u=kk)
        m.p(move(lathe([(.13, -.03), (.17, -.03), (.17, .03), (.13, .03), (.13, -.03)], 12, cap=False), (s*.30, -.12, 1.35), (pi/2, 0, 0)), "kov", ZL, ZL2, u=kk)
    for s in (-1, 1): m.p(kolem(lambda i: ball((.14, .12, .10), (.32, 0, 0), 1), 5), "listi", ZEL, ZEL2) if 0 else brectan(m, [(s*3.1, -.45, 0), (s*2.7, -.46, .7), (s*3.05, -.44, 1.5), (s*2.75, -.44, 2.3), (s*2.9, -.44, 2.9)], 2, .24, 7+s)
    m.hotovo()
def dvere_barevne():
    m = Model(); m.uzel("barva", (0, 0, 0))
    for s in (-1, 1): sloupek(m, s*1.78, 2.35, .27, 12+s)
    m.p(prkno((4.1, .5, .34), (0, 0, 2.5), .1, 3, n=(6, 3, 3), amp=.03, puff=.02), "hladka", "#8a5230", "#c98a4b")
    # výplň k obarvení: polštářovaná vrata zajíždějící do země, uprostřed štětcový terč
    for i in range(5): m.p(polstar((.60, .20, 2.26), (-1.21+i*.605, 0, 1.14), .06, (3, 3, 4), (0, .02, 0)), "hladka", "#ffffff", u="barva", sh=.22, var=.03)
    for z in (.35, 1.95): m.p(polstar((3.0, .28, .2), (0, 0, z), .07, 3), "hladka", "#f2f2f2", "#ffffff", u="barva", sh=.12)
    m.p(move(lathe([(0, .0), (.36, .0), (.44, .04), (.46, .09), (.42, .13), (.36, .10), (0, .10)], 22), (0, -.10, 1.15), (pi/2, 0, 0)), "hladka", "#ffffff", u="barva", sh=.08)
    m.p(move(lathe([(0, .19), (.07, .20), (.10, .25), (.06, .33), (0, .42)], 10), (0, -.19, .98), (0, 0, 0)) if 0 else fn(lathe([(0, .90), (.14, .95), (.19, 1.07), (.14, 1.22), (.05, 1.38), (0, 1.45)], 14), lambda c: Vector((c.x, c.y*.5-.2, c.z))), "hladka", "#ffffff", u="barva", sh=.1)
    m.hotovo()
def lano(m, a, b, sag=.12, r=.035, u="", n=8): m.p(tube(retez(a, b, sag, n), r, 6), "latka", "#b98a4e", "#e6c184", u=u, sh=.1)
def most_drevo():
    m = Model(); q = rnd(5)
    for i in range(9): m.p(natoc(lat((.315, 2.0+q.uniform(-.08, .08), .09), (-1.335+i*.334, q.uniform(-.03, .03), -.045), .025), (-1.335+i*.334, 0, -.045), (0, 0, q.uniform(-.025, .025))), "drevo", D1, D2, var=.13)
    for y in (-.72, .72): m.p(lat((3.0, .13, .13), (0, y, -.155), .03), "drevo", D3, D1)
    for y in (-.92, .92):
        for x in (-1.36, 0, 1.36):
            m.p(tube([(x, y, -.2), (x+.01, y, .35), (x, y, .72)], [.07, .062, .068], 7), "kura", "#9a6236", "#c98d52"); m.p(ball((.085, .085, .05), (x, y, .73), 1), "hladka", "#e8c48a", "#f7dfb0")
            m.p(lathe([(.072, .50), (.088, .52), (.088, .57), (.072, .59)], 7, (x, y, 0)), "latka", "#e6c184")
        for x in (-1.36, 0): lano(m, (x, y, .56), (x+1.36, y, .56), .16)
    m.hotovo(zem=False)
def prkno_():
    m = Model(); q = rnd(8)
    for i in range(5): m.p(natoc(prkno((.385, 2.0+q.uniform(-.1, .06), .17), (-.8+i*.4, q.uniform(-.03, .03), -.085), .04, i, n=(3, 3, 3), amp=.004), (-.8+i*.4, 0, 0), (0, 0, q.uniform(-.02, .02))), "drevo", D1, D2, var=.14)
    for y in (-.62, .62): m.p(prkno((1.94, .2, .12), (0, y, -.235), .04, 9, amp=.004), "drevo", D3, D1)
    for y in (-.62, .62):
        for x in (-.8, -.4, 0, .4, .8):
            for d in (-.035, .035): m.p(natoc(move(lathe([(.205, -.026), (.225, 0), (.205, .026)], 8, cap=False), (0, 0, 0), (0, pi/2, 0), 1), (0, 0, 0), (0, 0, 0)) if 0 else tube([(x+d-.03, y-.13, -.10), (x+d, y-.12, .012), (x+d+.03, y+.12, .012), (x+d+.03, y+.13, -.10)], .026, 5), "latka", "#c79a5c", "#edcc92", sh=.05)
    m.p(ball((.07, .07, .05), (.8, -.60, .025), 1), "latka", "#c79a5c", "#edcc92"); m.p(tube([(.8, -.62, .02), (.93, -.80, .01), (.98, -1.02, -.08), (.96, -1.04, -.25)], [.025, .024, .022, .03], 5), "latka", "#c79a5c", "#edcc92")
    m.hotovo(zem=False)
def plosina_kamen():
    m = Model(); q = rnd(4)
    m.p(polstar((1.9, 1.9, .26), (0, 0, -.2), .08, 3), "hladka", "#6f6888", "#8f88a4")
    for i in range(4):
        for j in range(4):
            if i in (1, 2) and j in (1, 2): continue
            m.p(natoc(polstar((.485, .485, .24), (-.75+i*.5, -.75+j*.5, -.12-q.uniform(0, .012)), .05, 3, (.01, .01, .0)), (-.75+i*.5, -.75+j*.5, 0), (0, 0, q.uniform(-.03, .03))), "hladka", "#918ba6", "#cdc6d3", var=.11, sh=.2)
    m.p(polstar((.96, .96, .22), (0, 0, -.115), .05, 3), "hladka", "#a59fb6", "#e2dbe4", sh=.15)
    m.p(tube([(.30*(1-t*.85)*math.cos(t*11), .30*(1-t*.85)*math.sin(t*11), -.002) for t in np.linspace(0, 1, 24)], .024, 4), "hladka", "#6f9fb8", sh=0)
    for i in range(9): x, y = (q.uniform(-.8, .8), -.97) if i % 2 else (-.97, q.uniform(-.8, .8)); m.p(kamen((.13, .13, .15), (x*.93, y*.93, -.36), i, 1, 5), "hladka", "#6f6888", "#9a93ac")
    m.p(merge(*[ball((.12, .09, .035), p, 1) for p in ((-.93, -.8, -.01), (-.85, -.93, -.015), (.9, .8, -.01), (.93, -.35, -.02))]), "listi", ZEL, ZEL2, sh=.1)
    m.hotovo(zem=False)
def oblacek():
    m = Model(); q = rnd(6); B = [ball((.80, .80, .30), (0, 0, -.28), 3)]
    for i in range(9): a = TAU*i/9; r = q.uniform(.30, .40); B.append(ball((r, r, r*.82), P(.76, a, -.24+q.uniform(-.03, .05)), 3))
    for i in range(5): a = TAU*i/5+.3; B.append(ball((.34, .34, .3), P(.42, a, -.44), 3))
    b = blend(B, .07, 3, .5)
    m.p(fn(b, lambda c: Vector((c.x, c.y, c.z if c.z < -.02 or c.xy.length > .8 else -.02+(c.z+.02)*.2))), "snih", "#ffffff", sh=.0, shade=lambda co, no: mix(lin("#c9d2f2"), lin("#ffffff"), min(1, max(0, (co.z+.62)/.45)))[:3], ang=180)
    m.hotovo(ao=.45, zem=False)
def stonek():
    """Květina jako schodiště: 9 širokých listů stoupá podél +X do výšky 3 m (vodorovně 4,4 m), nahoře leží rozevřený květ jako podesta. Celkem 5,4 m."""
    m = Model(); N = 9; X = 4.4; H = 3.0; sk = H/X
    osa = lambda x: Vector((x, .10*math.sin(x*2.1), max(-.05, x*sk-.34-.10*math.exp(-x))))
    m.p(tube([osa(x) for x in np.linspace(-.35, 5.0, 26)], [.20*(1-.35*t) for t in np.linspace(0, 1, 26)], 9), "hladka", "#3f8a34", "#7fc34a", sh=.15)
    m.p(tube([osa(x)+Vector((0, .20*math.cos(x*3.6), .17*math.sin(x*3.6))) for x in np.linspace(-.2, 4.9, 46)], [.06*(1-.4*t) for t in np.linspace(0, 1, 46)], 6), "hladka", "#5ea53c", "#a5dc5c", sh=.1)
    for i in range(N):
        s = 1 if i % 2 else -1; z = (i+.5)*H/N; c = Vector(((i+.5)*X/N, 0, z)); k = f"list_{i+1}"; m.uzel(k, c); A, Z = velky_list(1.95, .86, .08, 22, .10, .05, vlna=.012, seed=i)
        r = (0, 0, s*pi/2+(-.07 if i % 3 else .06)); m.p(move(A, c, r), "listi", "#4f9a35", "#93cf4c" if i % 2 else "#a4da58", u=k, sh=.1, var=.05, cn=.1); m.p(move(Z, c, r), "hladka", "#d2f08c", u=k, sh=0)
        o = osa(c.x); m.p(tube(curve([o, o+Vector((0, -s*.35, -.04)), Vector((c.x, -s*.62, z-.13)), Vector((c.x, -s*.86, z-.02))], 4), [.055]*8+[.045, .04, .035, .03, .025], 6), "hladka", "#4f9a35", "#8fce4e", u=k, sh=.1)
        if i > 1:      # opěrný úponek k zemi, aby byla cesta podepřená
            y = s*.62; m.p(tube(curve([(c.x-.1, y, 0), (c.x+.12, y*1.12, z*.35), (c.x-.08, y*.95, z*.7), (c.x, y*.8, z-.08)], 4), [.05]*6+[.045]*4+[.04]*3, 6), "hladka", "#3f8a34", "#7fc34a", sh=.1)
            f = Vector((c.x+.02, y*1.12+s*.10, z*.42)); m.p(merge(*[move(ball((.085, .055, .024), (.085, 0, 0), 1), f, (s*1.2, 0, 0+j*0)) if 0 else move(move(ball((.085, .055, .024), (.085, 0, 0), 1), (0, 0, 0), (0, 0, j*TAU/5)), f, (-s*1.25, 0, 0)) for j in range(5)]), "hladka", ("#e86a9c", "#f2b23a", "#7a8cf0")[i % 3], ("#ffd0e0", "#fff0a8", "#d5dcff")[i % 3], sh=0); m.p(ball(.04, f+Vector((0, s*.03, .0)), 1), "hladka", "#ffe27a")
    # květ: rovný terč ve výšce H, okvětní lístky kolem něj jen mírně vzhůru
    k = m.uzel("kvet", (4.9, 0, H-.1)); c = Vector((4.88, 0, H))
    for n, R, r0, col in ((11, .62, .10, ("#d8407e", "#ff9cc4")), (11, .46, .0, ("#ee6aa0", "#ffc4dc"))):
        m.p(merge(*[move(list_tvar(.62, .46, .05, 6, prohnuti=-.10, ohyb=-.10), (0, 0, 0), (0, 0, 0)) if 0 else move(move(list_tvar(.62, .46, .05, 6, prohnuti=-.10, ohyb=-.12), (R, 0, -.07-r0*.5)), c, (0, 0, TAU*(j+(.5 if r0 else 0))/n)) for j in range(n)]), "hladka", *col, u=k, sh=.12)
    m.p(move(lathe([(0, -.16), (.40, -.14), (.66, -.06), (.70, -.02), (.62, .0), (0, .012)], 26), c), "hladka", "#f0a81c", "#ffe27a", u=k, sh=.08)
    m.p(merge(*[move(ball((.045, .045, .022), P(.09+.125*(j//7), j*2.4, .012), 1), c) for j in range(34)]), "hladka", "#e8932a", "#ffc94a", u=k, sh=0)
    m.p(tube(curve([osa(4.75), osa(4.75)+Vector((.1, 0, .12)), c+Vector((0, 0, -.12))], 4), [.13]*9, 8), "hladka", "#5ea53c", "#8fce4e", u=k, sh=.1)
    m.p(kolem(lambda i: move(list_tvar(.62+.12*(i % 2), .32, .03, 4, ohyb=.3), (.12, 0, .03), (0, -.25, 0)), 7), "listi", ZEL, ZEL2)
    m.hotovo()
def poupe():
    """Zavřené bílé poupě na krátkém stonku: čeká na barvu."""
    m = Model(); m.p(tube([(0, 0, 0), (.03, .02, .22), (0, 0, .42)], [.07, .055, .06], 8), "hladka", "#3f8a34", "#7fc34a", sh=.15)
    m.p(kolem(lambda i: move(list_tvar(.56, .30, .035, 5, ohyb=.25), (.05, 0, .06), (0, -.45, 0)), 4, faze=.4), "listi", ZEL, ZEL2)
    m.p(fn(ball((.27, .27, .36), (0, 0, .74), 3), lambda c: Vector((c.x*(1-.55*max(0, (c.z-.74)/.36)**2), c.y*(1-.55*max(0, (c.z-.74)/.36)**2), c.z+.10*max(0, (c.z-.74)/.36)**2))), "hladka", "#f1e6d8", "#ffffff", sh=.12)
    for j in range(5):
        a = TAU*j/5; m.p(tube([P(.10, a, .42), P(.285, a+.25, .64), P(.275, a+.55, .84), P(.10, a+.95, 1.10), P(.015, a+1.1, 1.2)], [.02, .034, .034, .026, .012], 6), "hladka", "#e6d2c6", "#fff6ee", sh=.05)
    m.p(kolem(lambda i: move(list_tvar(.30, .20, .03, 4, ohyb=-.3), (.06, 0, .42), (0, -.95, 0)), 5), "hladka", "#5ea53c", "#93cf4c", sh=.1)
    m.hotovo()
def list_plosina():
    m = Model(); A, Z = velky_list(1.75, 1.6, .09, 26, .15, .06, seed=4)
    m.p(A, "listi", "#4f9a35", "#93cf4c", sh=.1, cn=.1); m.p(Z, "hladka", "#c4e87a", sh=0)
    m.p(tube(curve([(-.35, 0, -.10), (-.75, .02, -.13), (-1.0, .12, -.32), (-.95, .2, -.5)], 3), [.05]*9+[.04], 6), "hladka", "#5ea53c", "#8fce4e")
    m.p(ball((.05, .05, .07), (.35, -.25, .035), 2), "hladka", "#bfeaff", "#f4fdff", sh=.1); m.p(ball((.03, .03, .035), (.46, -.17, .02), 1), "hladka", "#bfeaff", "#f4fdff", sh=.1)
    m.hotovo(zem=False)
def vedro():
    m = Model(); q = rnd(3)
    for i in range(12): m.p(move(fn(lat((.045, .155, .5), (0, 0, .25), .015), lambda c: Vector((c.x+.25+c.z*.13, c.y*(1+c.z*.45), c.z+.02))), rot=(0, 0, TAU*i/12)), "drevo", D1, D2, var=.12)
    for z, r in ((.12, .30), (.42, .34)): m.p(lathe([(r-.02, z-.035), (r+.012, z-.03), (r+.018, z+.03), (r-.015, z+.035)], 18, cap=False), "kov", "#4d6aa0", "#a6c8ea")
    m.p(lathe([(.29, .44), (.18, .46), (.08, .45), (0, .465)], 16), "hladka", "#5fc3ee", "#a6e6ff", sh=0)
    for a, r, R in ((0, .11, .17), (.9, .08, .23), (1.8, .10, .19), (2.9, .12, .18), (3.7, .07, .25), (4.4, .10, .20), (5.4, .09, .21), (0, .13, .02)): m.p(ball(r, P(R, a, .50+r*.25), 2), "hladka", "#d5ecfa", "#ffffff", sh=.1)
    for p, r in (((.30, -.18, .74), .06), ((-.25, -.1, .84), .045), ((.05, .05, .95), .07), ((-.38, .06, .62), .035)): m.p(ball(r, p, 2), "hladka.sklo", "#c8f0ff", sh=0, ao=0)
    for p in ((.30, -.55, .03), (-.28, -.42, .025), (.42, -.40, .02)): m.p(ball((.09, .07, .035), p, 1), "hladka", "#8ed8f5", "#d8f4ff", sh=0)
    H = [P(.335, .0, .5), Vector((.36, -.06, .62)), Vector((.22, -.25, .68)), Vector((0, -.33, .66)), Vector((-.22, -.25, .68)), Vector((-.36, -.06, .62)), P(-.335, 0, .5)]
    m.p(tube(curve(H, 3), .02, 5), "kov", "#4d6aa0", "#a6c8ea"); m.p(tube([(-.10, -.315, .665), (0, -.335, .66), (.10, -.315, .665)], .036, 6), "hladka", "#c3272f", "#ff6a55")
    m.hotovo()
def klic():
    m = Model(); q = move(lathe([(.10, -.035), (.135, -.045), (.17, -.03), (.18, 0), (.17, .03), (.135, .045), (.10, .035), (.09, 0), (.10, -.035)], 18, cap=False), (0, 0, 0), (pi/2, 0, 0))
    for a in range(3): m.p(move(lathe([(.045, -.035), (.075, -.045), (.105, -.03), (.11, 0), (.105, .03), (.075, .045), (.045, .035), (.04, 0), (.045, -.035)], 12, cap=False), (.105*math.cos(pi/2+a*TAU/3), 0, .47+.105*math.sin(pi/2+a*TAU/3)), (pi/2, 0, 0)), "kov", ZL, ZL2, zr=(0, .7), sh=.15)
    q.free(); m.p(ball((.05, .065, .05), (0, 0, .47), 2), "hladka", "#c3272f", "#ff7a65")
    m.p(lathe([(.045, .10), (.05, .30), (.075, .325), (.05, .35), (.045, .40)], 10), "kov", ZL, ZL2, zr=(0, .7), sh=.15); m.p(lathe([(0, 0), (.045, .015), (.06, .05), (.045, .10)], 10), "kov", ZL, ZL2, sh=.1)
    for z, l in ((.075, .16), (.17, .12)): m.p(polstar((l, .07, .065), (.03+l/2, 0, z), .02, 3), "kov", ZL, ZL2, sh=.1)
    m.p(polstar((.05, .07, .10), (.155, 0, .10), .02, 3), "kov", ZL, ZL2, sh=.1); m.hotovo(ao=.4)
def zamek():
    m = Model(); m.uzel("oblouk", (.17, 0, .38))
    m.p(tube(curve([(.17, 0, .30), (.17, 0, .50), (.12, 0, .63), (0, 0, .68), (-.12, 0, .63), (-.17, 0, .50), (-.17, 0, .36)], 3), .042, 8), "kov", "#6a6f9c", "#c9d2ee", u="oblouk")
    b = polstar((.54, .26, .42), (0, 0, .22), .10, 5, (.01, .05, .01)); m.p(b, "kov", ZL, ZL2)
    m.p(fn(polstar((.58, .30, .07), (0, 0, .40), .03, 4), lambda c: c), "kov", "#b8731c", "#f0b540"); m.p(polstar((.58, .30, .06), (0, 0, .05), .03, 4), "kov", "#b8731c", "#f0b540")
    m.p(move(lathe([(0, 0), (.10, 0), (.11, .02), (.09, .035), (0, .035)], 16), (0, -.155, .24), (pi/2, 0, 0)), "kov", "#b8731c", "#f0b540")
    m.p(ball((.036, .02, .036), (0, -.195, .265), 2), "hladka", "#3a2440", sh=0); m.p(polstar((.032, .03, .09), (0, -.195, .20), .012, 3), "hladka", "#3a2440", sh=0)
    nyty(m, [(x, -.165, z) for x in (-.23, .23) for z in (.05, .40)], .025, "#ffe9a8", "#fff6cf"); m.hotovo()
def truhla():
    m = Model(); m.uzel("viko", (0, .30, .46)); W, D = 1.0, .64
    for z in (.12, .32): 
        for s in (-1, 1): m.p(lat((W, .07, .20), (0, s*(D/2-.035), z+.01), .025), "hladka", "#96552a", "#c67c3e", var=.1); m.p(lat((.07, D-.1, .20), (s*(W/2-.035), 0, z+.01), .025), "hladka", "#96552a", "#c67c3e", var=.1)
    m.p(box((W-.1, D-.1, .06), (0, 0, .06), 0), "hladka", D3); m.p(polstar((W-.12, D-.12, .2), (0, 0, .28), .08, 4, .02), "kov", ZL, ZL2)
    q = rnd(2)
    for i in range(12): m.p(move(lathe([(.055, 0), (.06, .012), (.055, .024)], 8), (q.uniform(-.38, .38), q.uniform(-.2, .2), .385+q.uniform(0, .03)), (q.uniform(-.5, .5), q.uniform(-.5, .5), 0)), "kov", ZL, "#fff0a0", sh=0)
    for p, c in (((-.2, -.1, .42), "#e23a4e"), ((.15, .05, .43), "#3a9ae8"), ((.3, -.12, .42), "#58c85a")): m.p(kamen(.06, p, 3, 1, 6), "hladka", c)
    for x in (-.40, .40):
        for s in (-1, 1): m.p(lat((.11, .05, .45), (x, s*(D/2), .235), .02), "kov", ZL, ZL2)
    m.p(lat((W+.04, D+.04, .07), (0, 0, .035), .025), "hladka", D3, "#a5632f")
    def vik(r0, r1, x0, x1, n=9):
        bm = bmesh.new(); rr = []
        for x in (x0, x1): rr.append([[bm.verts.new((x, r*math.cos(a)*(D/2+.01)/.33, .46+r*math.sin(a)*.9)) for a in np.linspace(0, pi, n)] for r in (r1, r0)])
        for i in range(n-1):
            (a, b), (c, d) = rr; bm.faces.new([a[i], a[i+1], c[i+1], c[i]]); bm.faces.new([b[i], d[i], d[i+1], b[i+1]]); bm.faces.new([a[i], b[i], b[i+1], a[i+1]]); bm.faces.new([c[i], c[i+1], d[i+1], d[i]])
        for i in (0, n-1): (a, b), (c, d) = rr; bm.faces.new([a[i], c[i], d[i], b[i]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
    m.p(vik(.26, .33, -W/2, W/2), "drevo", "#b06a34", "#dc9850", u="viko")
    for x in (-.47, .47): m.p(vik(0.02, .33, x-.03, x+.03), "hladka", "#96552a", "#c67c3e", u="viko")
    for x in (-.40, .40): m.p(vik(.30, .365, x-.055, x+.055), "kov", ZL, ZL2, u="viko"); nyty(m, [(x, .36*math.cos(a)*1.0, .46+.36*math.sin(a)*.9) for a in (.6, 1.57, 2.54)], .03, "#fff0b0", "#fff6cf", u="viko")
    m.p(polstar((.17, .06, .19), (0, -.36, .47), .03, 3), "kov", ZL, ZL2, u="viko"); m.p(ball((.028, .015, .035), (0, -.395, .46), 1), "hladka", "#3a2440", u="viko", sh=0)
    m.hotovo()
def kapka():
    m = Model(); m.uzel("barva", (0, 0, .15))
    m.p(lathe([(0, .02), (.07, .03), (.115, .075), (.125, .125), (.105, .185), (.065, .25), (.028, .31), (0, .35)], 16), "hladka", "#ffffff", u="barva", sh=.22, ao=0)
    m.p(ball((.03, .014, .042), (-.055, -.098, .155), 1), "hladka.svit", "#ffffff", sh=0, ao=0); m.p(ball((.014, .01, .016), (-.075, -.093, .095), 1), "hladka.svit", "#ffffff", sh=0, ao=0); m.hotovo(ao=0)
def srdicko():
    m = Model(); m.p(move(nafouk_obrys(srdce(.27, 16), .26, 4), (0, 0, .27)), "hladka", "#d11f3c", "#ff5a6e", sh=.2); m.p(natoc(ball((.045, .02, .075), (-.13, -.105, .36), 2), (-.13, -.105, .36), (0, .6, 0)), "hladka", "#ffd6da", sh=0); m.hotovo(ao=0)
def lucerna():
    m = Model(); m.uzel("svetlo", (0, 0, .22))
    m.p(lathe([(.15, 0), (.17, .02), (.17, .05), (.13, .08)], 8), "kov", "#8a5a20", ZL); m.p(lathe([(.175, .33), (.185, .35), (.15, .39), (.09, .43), (.05, .45), (.05, .48), (0, .49)], 8), "kov", "#8a5a20", ZL2)
    for i in range(4): m.p(tube([P(.125, i*pi/2+pi/4, .06), P(.165, i*pi/2+pi/4, .2), P(.14, i*pi/2+pi/4, .35)], .016, 5), "kov", "#8a5a20", ZL)
    m.p(lathe([(.09, .075), (.125, .14), (.13, .22), (.115, .30), (.09, .34)], 14), "hladka.svit", "#ffa628", "#ffe07a", u="svetlo", sh=0, ao=0)
    m.p(tube([(.09*math.cos(a), 0, .47+.10*math.sin(a)) for a in np.linspace(-.1, pi+.1, 9)], .014, 5), "kov", "#8a5a20", ZL); m.hotovo()
def ohniste():
    m = Model(); m.uzel("plamen", (0, 0, .12)); q = rnd(3)
    for i in range(9): r = q.uniform(.12, .16); m.p(kamen((r, r*1.15, r*.85), P(.48, TAU*i/9, .07), i, 2, 7), "hladka", "#7d7893", "#c4bccb", var=.1)
    m.p(ball((.42, .42, .05), (0, 0, .01), 2), "hladka", "#5a4560", sh=0)
    for i in range(5): a = TAU*i/5+.3; m.p(tube([P(.36, a, .05), P(.18, a, .16), P(-.03, a, .33)], [.065, .06, .05], 7), "kura", "#7a4a2c", "#b57a48"); m.p(ball((.05, .05, .05), P(.37, a, .045), 1), "hladka", "#f2d09a", sh=0)
    m.p(merge(*[kamen(.06, P(.2, a, .05), int(a*9), 1, 5) for a in (.1, 1.4, 2.6, 3.9, 5.2)]), "hladka.svit", "#e8481c", sh=0, ao=0)
    b = move(plamen_tvar(.85, .24, 4, 4), (0, 0, .06)); m.p(b, "hladka.svit", shade=OHEN(.9, ("#ffc030", "#f07a18", "#d83a18")), u="plamen", sh=0, ao=0)
    m.p(move(plamen_tvar(.48, .15, 9, 2), (-.05, -.12, .10)), "hladka.svit", "#ffe070", u="plamen", sh=0, ao=0); m.hotovo()
def plamen_modry():
    m = Model(); m.uzel("plamen", (0, 0, 0)); m.p(plamen_tvar(.8, .22, 5, 4), "hladka.svit", shade=OHEN(.8, ("#9af0ff", "#2f9ae8", "#4a4ad8")), u="plamen", sh=0, ao=0); m.p(move(plamen_tvar(.45, .13, 8, 2), (-.05, -.11, .04)), "hladka.svit", "#d8fbff", u="plamen", sh=0, ao=0); m.hotovo(ao=0)
def svicen():
    m = Model(); m.uzel("plamen", (0, 0, 1.08))
    m.p(lathe([(.20, 0), (.21, .03), (.15, .06), (.06, .11), (.045, .16), (.07, .20), (.04, .25), (.035, .45), (.065, .50), (.035, .55), (.04, .62), (.12, .66), (.13, .69), (.06, .69)], 12), "kov", ZL, ZL2)
    for s in (-1, 1): m.p(tube(curve([(0, 0, .48), (s*.14, 0, .42), (s*.26, 0, .48), (s*.27, 0, .60)], 4), .025, 6), "kov", ZL, ZL2); m.p(lathe([(.03, .58), (.085, .61), (.09, .635), (.04, .635)], 10, (s*.27, 0, 0)), "kov", ZL, ZL2)
    for x, z0, h in ((0, .68, .30), (-.27, .62, .22), (.27, .62, .17)):
        m.p(lathe([(.045, z0), (.047, z0+h*.9), (.035, z0+h), (0, z0+h-.008)], 10, (x, 0, 0)), "hladka", "#f0dcb8", "#fff8e6"); m.p(tube([(x-.04, -.03, z0+h*.95), (x-.045, -.035, z0+h*.5)], [.012, .018], 5), "hladka", "#fff8e6")
        m.p(move(plamen_tvar(.17, .042, 3, 0), (x, 0, z0+h+.005)), "hladka.svit", shade=lambda co, no, z=z0+h: mix(lin("#ffe070"), lin("#f0801c"), min(1, max(0, (co.z-z)/.15)))[:3], u="plamen", sh=0, ao=0)
    m.hotovo()
def zrcadlo():
    m = Model(); m.uzel("hlava", (0, 0, .82))
    for k in kamenny_kruh(.24, .16, 7, .24, 0, 6, .05): m.p(k, "hladka", "#8f8aa3", "#c9c2d0", var=.08)
    m.p(lathe([(.28, .14), (.24, .20), (.12, .24), (.08, .30), (.10, .33)], 12), "hladka", KA, KA2)
    m.p(lathe([(.075, .30), (.07, .36), (.10, .40), (0, .42)], 10), "kov", ZL, ZL2, u="hlava"); m.p(tube(curve([(-.46, 0, .82), (-.42, 0, .56), (-.2, 0, .43), (0, 0, .40), (.2, 0, .43), (.42, 0, .56), (.46, 0, .82)], 3), .038, 7), "kov", ZL, ZL2, u="hlava")
    for s in (-1, 1): m.p(ball(.065, (s*.46, 0, .82), 1), "kov", "#c07a1c", ZL2, u="hlava")
    v = lambda r: lathe(r, 26)
    m.p(move(v([(.30, -.03), (.36, -.06), (.41, -.03), (.41, .03), (.36, .06), (.30, .03), (.30, -.03)]), (0, 0, .85), (pi/2, 0, 0)), "kov", ZL, ZL2, u="hlava", zr=(.4, 1.3))
    m.p(move(v([(0, -.02), (.31, -.02), (.31, .02), (0, .03)]), (0, 0, .85), (pi/2, 0, 0)), "hladka", u="hlava", sh=0, ao=.5, shade=lambda co, no: "#7a5a94" if no.y > .5 else mix(lin("#7cc6ee"), lin("#effcff"), min(1, max(0, .5+(co.x+co.z-.85)*1.1)))[:3])
    for x, w in ((-.10, .05), (.02, .022)): m.p(move(polstar((w, .012, .36), (0, 0, 0), .01, 3), (x, -.032, .87), (0, .6, 0)), "hladka.svit", "#ffffff", u="hlava", sh=0, ao=0)
    m.p(kolem(lambda i: ball((.045, .045, .03), (.37, 0, -.055), 1), 8) if 0 else merge(*[ball((.04, .03, .04), (.365*math.cos(a), -.06, .85+.365*math.sin(a)), 1) for a in np.linspace(0, TAU, 8, False)]), "hladka", "#d6456a", "#ff8ca8", u="hlava")
    m.p(hvezda(.10, .05, 5, .06, .015, 1.30), "kov", ZL, ZL2, u="hlava"); m.hotovo()
def krystal_hrot(h, r, seed=0, seg=6):
    q = rnd(seed); return fn(lathe([(r*.62, 0), (r, h*.55), (r*.78, h*.78), (0, h)], seg), lambda c: Vector((c.x+.05*r*math.sin(c.z*9), c.y, c.z)))
def krystal_cil():
    m = Model(); m.uzel("barva", (0, 0, .62))
    for k in kamenny_kruh(.26, .20, 7, .26, 0, 9, .05): m.p(k, "hladka", "#8f8aa3", "#c9c2d0", var=.08)
    m.p(lathe([(.30, .18), (.22, .24), (.16, .34), (.19, .42), (.28, .47), (.30, .52), (.24, .54), (0, .52)], 12), "hladka", KA, KA2)
    for i in range(4): a = i*pi/2+pi/4; m.p(tube(curve([P(.24, a, .48), P(.33, a, .62), P(.27, a, .78)], 4), [.045]*4+[.04, .035, .03, .025, .01], 6), "kov", ZL, ZL2)
    m.p(merge(krystal_hrot(.80, .19, 1), *[move(krystal_hrot(.42, .10, i), P(.13, a, .02), (-.45*math.sin(a), .45*math.cos(a), 0)) for i, a in enumerate((-1.2, .6, 2.6))]) if 0 else merge(move(krystal_hrot(.80, .19, 1), (0, 0, .50)), *[move(krystal_hrot(.42, .10, i), P(.12, a, .52), (-.45*math.sin(a), .45*math.cos(a), 0)) for i, a in enumerate((-1.2, .6, 2.6))]), "hladka", "#ffffff", u="barva", ang=20, sh=.35, ao=.4); m.hotovo()
def zdroj_paprsku():
    m = Model(); m.uzel("barva", (0, -.12, .92))
    for k in kamenny_kruh(.30, .20, 8, .28, 0, 4, .05): m.p(k, "hladka", "#8f8aa3", "#c9c2d0", var=.08)
    m.p(lathe([(.34, .18), (.25, .25), (.17, .36), (.15, .5), (.2, .6)], 12), "hladka", KA, KA2)
    for i in range(12):   # paprsky
        a = i*TAU/12; L = .22 if i % 2 == 0 else .14; m.p(move(fn(lathe([(.075, 0), (.06, L*.5), (0, L)], 6), lambda c: Vector((c.x+(.03*math.sin(c.z*14) if i % 2 == 0 else 0), c.y*.7, c.z))), (.38*math.sin(a), 0, .92+.38*math.cos(a)), (0, a, 0)), "kov", "#e8901c", ZL2, sh=.1)
    m.p(move(lathe([(0, -.11), (.30, -.11), (.38, -.07), (.41, 0), (.38, .07), (.30, .10), (.27, .06), (0, .06)], 26), (0, 0, .92), (pi/2, 0, 0)), "kov", ZL, ZL2)
    m.p(move(lathe([(.285, .02), (.28, .055), (.20, .10), (.10, .125), (0, .13)], 24, cap=False), (0, -.05, .92), (pi/2, 0, 0)), "hladka", "#ffffff", u="barva", sh=.12, ao=.3)
    for s in (-1, 1): m.p(ball((.032, .02, .045), (s*.095, -.172, .97), 1), "hladka", "#4a2a3a", sh=0, ao=0); m.p(ball((.045, .02, .03), (s*.16, -.145, .885), 1), "hladka", "#ff9a8a", sh=0, ao=0)
    m.p(tube([(.09*math.sin(t), -.172, .895-.055*math.cos(t)) for t in np.linspace(-1.1, 1.1, 8)], .014, 5), "hladka", "#4a2a3a", sh=0, ao=0); m.hotovo()
def zvonek():
    m = Model(); m.uzel("barva", (0, 0, 1.10))
    for s in (-1, 1): m.p(tube([(s*.50, 0, 0), (s*.46, 0, .6), (s*.40, 0, 1.12)], [.085, .07, .065], 8), "kura", "#9a6236", "#c98d52"); m.p(kamen((.17, .17, .12), (s*.50, 0, .05), 3+s, 2, 7), "hladka", "#8f8aa3", "#c9c2d0"); m.p(kamen((.11, .11, .09), (s*.42+.0, -.17, .03), 5+s, 1, 7), "hladka", "#8f8aa3", "#c9c2d0")
    m.p(tube(curve([(-.62, 0, 1.12), (-.3, 0, 1.17), (0, 0, 1.19), (.3, 0, 1.17), (.62, 0, 1.12)], 3), .075, 8), "kura", "#9a6236", "#c98d52")
    for s in (-1, 1): m.p(lathe([(.09, 0), (.095, .03), (.09, .10)], 8, (s*.41, 0, 1.06)), "latka", "#c79a5c", "#edcc92"); m.p(ball((.05, .07, .07), (s*.63, 0, 1.12), 1), "hladka", "#f2d09a", sh=0)
    m.p(lathe([(.10, .0), (.10, .06)], 8, (0, 0, 1.09)), "latka", "#c79a5c", "#edcc92")
    m.p(lathe([(.02, 1.09), (.06, 1.07), (.05, 1.02), (.12, .98), (.17, .88), (.19, .72), (.225, .60), (.30, .50), (.31, .455), (.27, .44), (.23, .50), (0, .60)][::-1], 22), "hladka", "#ffffff", u="barva", sh=.25); m.p(lathe([(.196, .66), (.21, .68), (.198, .70)], 22, cap=False), "hladka", "#e8e8e8", u="barva", sh=0); m.p(ball(.075, (0, 0, .42), 2), "kov", ZL, ZL2, u="barva" if 0 else "")
    m.hotovo()
def houba_zvuk():
    m = Model(); m.uzel("klobouk", (0, 0, .36))
    m.p(wobble(lathe([(.17, 0), (.18, .04), (.13, .14), (.115, .26), (.13, .38), (0, .42)], 14), .02, 4, 5), "hladka", "#f0d9b8", "#fff6e2", sh=.2)
    m.p(lathe([(.11, .37), (.22, .345), (.345, .335), (.37, .37), (.35, .45), (.29, .55), (.19, .635), (.09, .68), (0, .69)], 22), "hladka", "#ffffff", u="klobouk", sh=.25)
    for a, z, r in ((-1.9, .52, .30), (-.9, .56, .27), (.3, .5, .315), (1.6, .55, .28), (2.8, .5, .31)):   # noty na klobouku
        n = P(1, a, .75).normalized(); c = P(r+.005, a, z); m.p(smer(ball((.055, .042, .02), sub=1), n, c), "hladka", "#b9b9cf", u="klobouk", sh=0); t = (Vector((0, 0, 1))-n*n.z).normalized(); s = n.cross(t); m.p(tube([c+s*.045, c+s*.045+t*.14, c+s*.10+t*.12], [.013, .013, .009], 4), "hladka", "#b9b9cf", u="klobouk", sh=0)
    for s in (-1, 1): m.p(ball((.02, .012, .03), (s*.05, -.135, .22), 1), "hladka", "#4a2a3a", sh=0, ao=0)
    m.p(tube([(.035*math.sin(t), -.135, .175-.02*math.cos(t)) for t in np.linspace(-1.2, 1.2, 6)], .008, 4), "hladka", "#4a2a3a", sh=0, ao=0)
    m.p(kolem(lambda i: list_tvar(.2, .1, .02, 4, ohyb=.3), 6, faze=.4), "listi", ZEL, ZEL2, sh=.2); m.hotovo()
def podstavec():
    m = Model(); q = rnd(7)
    for s in range(4):
        for i in range(2): m.p(move(polstar((.49, .24, .20), (-.25+i*.5, -.38, .10), .05, 3, .01), rot=(0, 0, s*pi/2)), "hladka", "#857f99", "#b2abbf", var=.09)
    m.p(polstar((.78, .78, .36), (0, 0, .36), .06, 4, (.015, .015, 0)), "hladka", KA, KA2)
    for s in range(4): m.p(move(polstar((.46, .05, .22), (0, -.40, .36), .025, 3), rot=(0, 0, s*pi/2)), "hladka", "#beb7c8", "#e6dfe7")
    m.p(lathe([(.68, .52), (.70, .55), (.70, .63), (.66, .70), (.38, .70), (.33, .66), (.28, .615), (0, .60)], 4) if 0 else fn(lathe([(.49, .52), (.515, .55), (.515, .65), (.48, .70), (.36, .70), (.32, .67), (.28, .62), (0, .605)], 24), lambda c: c if c.xy.length < .4 else Vector((*(c.xy.normalized()*c.xy.length*(1/max(abs(c.xy.normalized().x), abs(c.xy.normalized().y))**.75)), c.z))), "hladka", "#b2abbf", "#ece6ec")
    m.p(merge(*[ball((.10, .08, .045), p, 1) for p in ((-.42, -.46, .03), (-.5, -.3, .025), (.45, -.40, .03))]), "listi", ZEL, ZEL2, sh=.1); m.hotovo()
def sokl_tvar():
    m = Model(); m.uzel("barva", (0, -.30, .42))
    for s in range(4):
        for i in range(2): m.p(move(polstar((.47, .22, .18), (-.24+i*.48, -.37, .09), .05, 3, .01), rot=(0, 0, s*pi/2)), "hladka", "#857f99", "#b2abbf", var=.09)
    m.p(fn(polstar((.76, .70, .56), (0, 0, .42), .07, 4, (.015, 0, 0)), lambda c: Vector((c.x, c.y+(c.z-.2)*.35*(1 if c.y < 0 else 0), c.z))), "hladka", KA, KA2)
    m.p(natoc(polstar((.60, .06, .46), (0, -.30, .44), .03, 3), (0, -.30, .44), (-.34, 0, 0)), "kov", ZL, ZL2); m.p(natoc(polstar((.48, .06, .35), (0, -.325, .44), .03, 3, (0, .012, 0)), (0, -.30, .44), (-.34, 0, 0)), "hladka", "#ffffff", u="barva", sh=.08, ao=.4)
    m.p(polstar((.84, .66, .10), (0, .07, .73), .04, 3), "hladka", "#b2abbf", "#ece6ec"); m.p(lathe([(.27, .775), (.24, .795), (.20, .78), (0, .765)], 18, (0, .06, 0)), "hladka", "#8f8aa3", "#b2abbf"); m.hotovo()
def kolo_oz(R, n, ramen):
    # Všechna kola mají stejné zuby: roztečný poloměr je R*.925 a mezi hřídeli je součet roztečných poloměrů, aby do sebe zapadala.
    m = Model(); t = .16; rp = R*.925; r = rp-.095; sg = 48 if R > 1 else 32 if R > .6 else 20
    m.p(move(lathe([(r*.74, -t/2), (r, -t/2), (r*1.005, 0), (r, t/2), (r*.74, t/2), (r*.74, -t/2)], sg, cap=False), rot=(pi/2, 0, 0)), "hladka", "#a5632f", "#dc9850", sh=.15)
    m.p(move(lathe([(r*.80, -t/2-.02), (r*.92, -t/2-.02), (r*.92, t/2+.02), (r*.80, t/2+.02), (r*.80, -t/2-.02)], sg, cap=False), rot=(pi/2, 0, 0)), "kov", ZL, ZL2, sh=.15)
    w = TAU*rp/n*.52; l = .215
    for i in range(n): a = TAU*i/n; m.p(move(fn(polstar((w, t*.95, l), (0, 0, 0), .025, 3), lambda c: Vector((c.x*(1-.42*(c.z/l+.5)), c.y, c.z))), ((rp-.028)*math.sin(a), 0, (rp-.028)*math.cos(a)), (0, a, 0)), "hladka", "#b8733a", "#e0a058", var=.06)
    for i in range(ramen): a = TAU*i/ramen; m.p(move(polstar((R*.15, t*.7, r*.62), (0, 0, r*.46), .025, 3), rot=(0, a, 0)), "hladka", "#a5632f", "#c98a4b")
    h = max(.10, R*.2); m.p(move(lathe([(0, -t*.75), (h*.8, -t*.75), (h, -t*.6), (h, t*.6), (h*.8, t*.75), (0, t*.75)], 14), rot=(pi/2, 0, 0)), "kov", ZL, ZL2, sh=.1)
    for s in (-1, 1): m.p(ball((h*.4, .035, h*.4), (0, s*t*.78, 0), 1), "hladka", "#c3272f", "#ff7a65")
    m.hotovo(zem=False)
def ozubene_kolo_s(): kolo_oz(.5, 10, 4)
def ozubene_kolo_m(): kolo_oz(.8, 16, 5)
def ozubene_kolo_l(): kolo_oz(1.2, 24, 6)
def hridel():
    m = Model(); m.uzel("cep", (0, 0, 1.3))
    m.p(polstar((.80, .60, .16), (0, .30, .08), .05, 3), "hladka", "#857f99", "#b2abbf")
    for s in (-1, 1): m.p(tube([(s*.32, .34, .1), (s*.16, .30, .8), (0, .28, 1.32)], [.085, .075, .07], 8), "kura", "#9a6236", "#c98d52")
    m.p(lat((.44, .10, .11), (0, .31, .55), .03), "hladka", "#a5632f", "#c98a4b"); m.p(move(lathe([(0, -.14), (.14, -.14), (.16, -.10), (.16, .10), (.14, .14), (0, .14)], 14), (0, .28, 1.3), (pi/2, 0, 0)), "kov", ZL, ZL2)
    m.p(move(lathe([(0, -.42), (.055, -.42), (.065, -.38), (.065, .0)], 10), (0, .22, 1.3), (-pi/2 if 0 else pi/2, 0, 0)) if 0 else move(lathe([(.065, 0), (.065, .38), (.05, .42), (0, .42)], 10), (0, .20, 1.3), (pi/2, 0, 0)), "kov", "#6a6f9c", "#c9d2ee", u="cep"); m.hotovo()
def cedule():
    m = Model(); m.p(tube([(-.42, 0, 0), (-.40, 0, .5), (-.43, 0, 1.02)], [.07, .06, .065], 8), "kura", "#9a6236", "#c98d52"); m.p(tube([(.42, 0, 0), (.43, 0, .5), (.40, 0, 1.0)], [.07, .06, .065], 8), "kura", "#9a6236", "#c98d52")
    for x, z in ((-.43, 1.03), (.40, 1.01)): m.p(ball((.08, .08, .05), (x, 0, z), 1), "hladka", "#f2d09a", sh=0)
    for i, (z, r) in enumerate(((.45, .02), (.67, -.015), (.89, .012))): m.p(natoc(prkno((1.18+.04*(i == 1), .08, .215), (0, -.08, z), .035, i, amp=.008), (0, 0, z), (0, r, 0)), "hladka", "#c48a4c", "#ecc182", var=.05, sh=.12)
    nyty(m, [(x, -.125, z) for x in (-.44, .44) for z in (.45, .67, .89)], .025); m.p(kolem(lambda i: list_tvar(.2, .1, .02, 4, ohyb=.3), 5, faze=.4) if 0 else merge(*[move(list_tvar(.24, .11, .02, 4, ohyb=.3), (sx*.42, 0, .01), (0, -.5, a)) for sx in (-1, 1) for a in (-2.6, -1.6, -.5)]), "listi", ZEL, ZEL2, sh=.2); m.hotovo()
def kvetinac():
    m = Model(); m.uzel("hlina", (0, 0, .5))
    m.p(lathe([(.30, 0), (.33, .02), (.42, .40), (.47, .42), (.50, .46), (.50, .55), (.47, .58), (.42, .57), (.40, .50), (0, .49)], 24), "hladka", "#a8482c", "#ec9464", sh=.3)
    m.p(fn(lathe([(.41, .47), (.28, .52), (.12, .50), (0, .53)], 18), lambda c: c), "hladka", "#5a3626", "#8a5a3c", u="hlina", sh=.1); m.p(merge(*[ball((.05, .04, .03), P(r, a, .515), 1) for r, a in ((.2, .4), (.3, 2.), (.24, 3.6), (.12, 5.2), (.33, 4.8))]), "hladka", "#6e4630", u="hlina", sh=0)
    for i in range(10): a = TAU*i/10; m.p(ball((.045, .045, .05), P(.375, a, .24), 1), "hladka", "#ffe2a8" if i % 2 else "#fff6e2", sh=0)
    m.p(tube([P(.395+.012*math.sin(t*20), t*TAU, .31+.018*math.sin(t*TAU*10)) for t in np.linspace(0, 1, 61)], .013, 4, False), "hladka", "#fff0d0", sh=0); m.p(lathe([(.50, .03), (.55, .05), (.53, .07), (.36, .03)], 22) if 0 else lathe([(.40, 0), (.47, .01), (.50, .05), (.47, .06), (.42, .03), (.34, .03)], 22), "hladka", "#a8482c", "#dc7e50", sh=.1); m.hotovo()
def jablko_tvar(m, s, z=0, c=("#c4182c", "#ff5a48"), list_=True):
    b = lathe([(0, .10), (.10, .03), (.20, .02), (.32, .12), (.40, .30), (.40, .47), (.32, .62), (.18, .665), (.07, .62), (0, .56)], 20)
    m.p(move(fn(b, lambda q: Vector((q.x*(1+.05*math.cos(5*math.atan2(q.y, q.x))*(1 if q.z < .3 else .3)), q.y*(1+.05*math.cos(5*math.atan2(q.y, q.x))*(1 if q.z < .3 else .3)), q.z))), (0, 0, z), s=s), "hladka", *c, sh=.15)
    m.p(move(tube([(0, 0, .55), (.02, 0, .70), (.07, 0, .80)], [.035, .03, .04], 6), (0, 0, z), s=s), "hladka", "#6a4028", "#9a6238"); 
    if list_: m.p(move(move(list_tvar(.34, .2, .03, 5, ohyb=.25), (.02, 0, .70), (.3, -.35, -.5)), (0, 0, z), s=s), "listi", ZEL, ZEL2, sh=.1)
    m.p(move(natoc(ball((.055, .03, .10), (-.225, -.335, .48), 2), (-.225, -.335, .48), (-.2, .35, -.6)), (0, 0, z), s=s), "hladka", "#ffe0d4", sh=0, ao=0)
def jablko_bile():
    # Obarvuje se ve hře, proto je dužnina bílá a zvlášť (uzel "barva"), lístek a stopka zůstanou svoje.
    m = Model(); m.uzel("barva", (0, 0, 0)); s = .5
    b = lathe([(0, .10), (.10, .03), (.20, .02), (.32, .12), (.40, .30), (.40, .47), (.32, .62), (.18, .665), (.07, .62), (0, .56)], 20)
    m.p(move(fn(b, lambda q: Vector((q.x*(1+.05*math.cos(5*math.atan2(q.y, q.x))*(1 if q.z < .3 else .3)), q.y*(1+.05*math.cos(5*math.atan2(q.y, q.x))*(1 if q.z < .3 else .3)), q.z))), s=s), "hladka", "#d8d2cc", "#ffffff", sh=.12, u="barva")
    m.p(move(tube([(0, 0, .55), (.02, 0, .70), (.07, 0, .80)], [.035, .03, .04], 6), s=s), "hladka", "#6a4028", "#9a6238")
    m.p(move(move(list_tvar(.34, .2, .03, 5, ohyb=.25), (.02, 0, .70), (.3, -.35, -.5)), s=s), "listi", ZEL, ZEL2, sh=.1); m.hotovo()
def jablko():
    m = Model(); jablko_tvar(m, .5); m.hotovo()
def mrkev():
    m = Model(); q = rnd(2)
    b = lathe([(0, 0), (.025, .02), (.06, .12), (.085, .25), (.105, .36), (.10, .42), (.05, .45), (0, .445)], 14); m.p(fn(b, lambda c: Vector((c.x+.04*math.sin(c.z*6), c.y, c.z))), "hladka", "#e05f14", "#ff9a3a", sh=.12)
    for i, z in enumerate((.12, .19, .26, .33, .38)): a = -2.6+i*.55; m.p(tube([P(.03+z*.21+.004, a+t, z)+Vector((.04*math.sin(z*6), 0, 0)) for t in (-.4, 0, .4)], [.004, .009, .004], 4), "hladka", "#b8480e", sh=0)
    for i in range(6): a = i*TAU/6; m.p(tube(curve([(.03, 0, .44), P(.05, a, .55), P(.12, a, .66+.03*(i % 2))], 2), [.018, .02, .03, .036, .02], 5), "listi", ZEL, ZEL2, sh=.1)
    m.hotovo()
def syr():
    m = Model(); bm = bmesh.new(); A = np.linspace(-.42, .42, 6); R = .52; O = (0, .24)
    pts = [(0, .24)]+[(R*math.sin(a), .24-R*math.cos(a)) for a in A]; pts = [(x, y) for x, y in pts]
    lo = [bm.verts.new((x, y, 0)) for x, y in pts]; hi = [bm.verts.new((x, y, .26)) for x, y in pts]; bm.faces.new(lo[::-1]); bm.faces.new(hi)
    for i in range(len(pts)): j = (i+1) % len(pts); bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.03, segments=2, profile=.6, affect="EDGES")
    m.p(bm, "hladka", "#f0a820", "#ffe06a", sh=.1)
    for p, r, d in (((.02, -.05, .262), .05, (0, 0, 1)), ((-.09, -.17, .262), .035, (0, 0, 1)), ((.10, -.18, .262), .04, (0, 0, 1)), ((.0, .10, .262), .028, (0, 0, 1)), ((-.08, .05, .15), .045, (-.9, .4, 0)), ((-.155, -.12, .09), .035, (-.9, .4, 0)), ((.10, .02, .12), .05, (.9, .4, 0)), ((.0, -.285, .15), .04, (0, -1, 0)), ((-.12, -.26, .08), .03, (-.3, -1, 0))): m.p(smer(ball((r, r, .008), sub=2), d, p), "hladka", "#c97a10", sh=0)
    m.hotovo()
def houba_jedla():
    m = Model(); m.p(lathe([(0, 0), (.09, .01), (.125, .07), (.11, .16), (.075, .25), (.07, .30)], 14), "hladka", "#e8c89a", "#fff4dc", sh=.15); m.p(wobble(lathe([(.06, .27), (.20, .245), (.245, .27), (.235, .34), (.17, .42), (.08, .455), (0, .465)], 18), .015, 5, 3), "hladka", "#7c4526", "#c47a42", sh=.15)
    m.p(natoc(ball((.05, .02, .03), (-.09, -.175, .395), 1), (-.09, -.175, .395), (.7, .2, 0)), "hladka", "#f0c090", sh=0, ao=0); m.p(kolem(lambda i: list_tvar(.14, .07, .015, 3, ohyb=.3), 5), "listi", ZEL, ZEL2, sh=.1); m.hotovo()
def rohlik():
    m = Model(); q = [(.27*math.sin(t), .16-.27*math.cos(t)*.75, .085) for t in np.linspace(-1.75, 1.75, 23)]; r = [.03+.075*math.cos(t*.86)**.7+.022*abs(math.sin(i*pi/3.2)) for i, t in enumerate(np.linspace(-1.75, 1.75, 23))]
    m.p(move(tube(q, r, 9), (0, 0, .03)), "hladka", sh=.1, shade=lambda c, n: mix(lin("#f8d9a0"), lin("#d8893a"), min(1, max(0, c.z*6.5-.35)))[:3]); z = rnd(1)
    for i in range(16): t = z.uniform(-1.1, 1.1); m.p(ball((.014, .009, .007), (.27*math.sin(t)+z.uniform(-.04, .04), .16-.2*math.cos(t)+z.uniform(-.04, .04), .20), 1), "hladka", "#fff2cc", sh=0, ao=0)
    m.hotovo()
def rybicka():
    m = Model(); m.p(fn(ball((.24, .085, .15), (0, 0, .18), 3), lambda c: Vector((c.x, c.y, .18+(c.z-.18)*(1-.35*max(0, c.x/.24))))), "hladka", sh=.1, shade=lambda c, n: mix(lin("#fff0c0"), lin("#ff8a2c"), min(1, max(0, (c.z-.08)*8)))[:3])
    m.p(flat_shape([(p[0], p[1]) for p in obrys([(.18, .18), (.30, .27), (.42, .32), (.38, .18), (.42, .05), (.30, .10)], 3)], .035, .01), "hladka", "#e8501c", "#ffb040", sh=.1); m.p(flat_shape(obrys([(-.08, .30), (.02, .40), (.14, .38), (.12, .27)], 3), .03, .01), "hladka", "#e8501c", "#ffb040", sh=0)
    for s in (-1, 1): m.p(ball((.036, .02, .04), (-.14, s*.068, .215), 2), "hladka.ciste", "#ffffff", sh=0, ao=0); m.p(ball((.02, .012, .025), (-.146, s*.084, .215), 1), "hladka.ciste", "#2a1a30", sh=0, ao=0); m.p(natoc(ball((.06, .012, .035), (.02, s*.09, .15), 1), (.02, s*.09, .15), (0, .5, 0)), "hladka", "#ff6a24", sh=0)
    for i, x in enumerate((-.04, .06)): m.p(lathe([(.0, 0)], 3) if 0 else move(tube([(.0, -.078, .11), (.02, -.09, .18), (.0, -.07, .25)], [.005, .011, .005], 4), (x, 0, 0)), "hladka", "#e8601c", sh=0)
    m.hotovo()
def koruna():
    m = Model(); n = 40; bm = bmesh.new(); R = []
    f = lambda i: .16+.15*max(0, 1-abs(((i/n*5) % 1)-.5)*2.6)**.9
    for r, k in ((.215, 0), (.235, 0), (.25, .5), (.265, 1), (.245, 1), (.225, .4)): R.append([bm.verts.new(P(r, TAU*i/n, .0+(k*f(i)))) for i in range(n)])
    for a, b in zip(R, R[1:]+R[:1]):
        for i in range(n): bm.faces.new([a[i], a[(i+1) % n], b[(i+1) % n], b[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); m.p(bm, "kov", ZL, ZL2, sh=.15); m.p(lathe([(.235, 0), (.262, .015), (.262, .06), (.235, .075)], 24, cap=False), "kov", "#c07a1c", ZL2)
    for i in range(5): a = TAU*(i+.5)/5; m.p(ball(.036, P(.268, a, .335), 2), "hladka", "#c3272f", "#ff7a65", sh=.1); a = TAU*i/5; m.p(ball((.032, .032, .035), P(.255, a, .115), 1), "hladka", ("#3a9ae8", "#58c85a")[i % 2], sh=0)
    m.p(ball((.20, .20, .17), (0, 0, .07), 2), "latka", "#a02848", "#d8506a"); m.hotovo()
def knizka():
    m = Model(); m.p(polstar((.40, .52, .09), (.02, 0, .075), .025, 3), "papir", "#efe0bc", "#fff8e6"); 
    for z in (.02, .13): m.p(polstar((.46, .58, .035), (0, 0, z), .015, 3), "hladka", "#a8283c", "#e0485a", sh=.1)
    m.p(move(tube([(0, -.285, 0), (0, .285, 0)], .068, 8), (-.215, 0, .075), s=(.7, 1, 1)), "hladka", "#a8283c", "#e0485a"); m.p(move(hvezda(.12, .06, 5, .025, .008), (.02, 0, .155), (-pi/2, 0, 0)), "kov", ZL, ZL2, sh=0)
    for x in (-.17, .20):
        for y in (-.26, .26): m.p(polstar((.08, .08, .05), (x, y, .13), .015, 3), "kov", ZL, ZL2, sh=0)
    m.p(tube([(.05, -.26, .10), (.05, -.33, .06), (.06, -.38, .012)], .018, 4), "latka", "#3a7ad0"); m.hotovo()
def sipka():
    m = Model(); m.p(tube([(0, .02, 0), (.02, .02, .5), (0, .02, 1.12)], [.085, .07, .075], 8), "kura", "#9a6236", "#c98d52"); m.p(ball((.09, .09, .05), (0, .02, 1.13), 1), "hladka", "#f2d09a", sh=0)
    b = flat_shape([(-.48, .66), (.24, .64), (.24, .52), (.62, .80), (.24, 1.08), (.24, .95), (-.48, .97), (-.40, .81)], .11, .03); m.p(natoc(move(b, (0, -.08, 0)), (0, 0, .8), (0, -.05, 0)), "hladka", "#c98a4b", "#f0c080", sh=.12)
    m.p(natoc(move(flat_shape([(-.28, .76), (.32, .75), (.32, .69), (.47, .80), (.32, .91), (.32, .85), (-.28, .86)], .03, 0), (0, -.145, 0)), (0, 0, .8), (0, -.05, 0)), "hladka", "#d8402c", "#ff7a50", sh=0); nyty(m, [(-.02, -.145, .70), (-.02, -.145, .915)], .025)
    m.p(kolem(lambda i: list_tvar(.26, .12, .02, 4, ohyb=.35), 6), "listi", ZEL, ZEL2, sh=.2); m.hotovo()
def cil():
    m = Model(); m.uzel("stranky", (0, 0, .5)); q = rnd(3)
    # stupeň
    for i in range(14): a = TAU*i/14; m.p(move(polstar((.5, .62, .16), (0, 0, .08), .05, 3), P(1.42, a), (0, 0, a+q.uniform(-.05, .05))), "hladka", "#8a849d", "#c2bbcb", var=.09)
    m.p(lathe([(1.45, 0), (1.45, .13), (1.30, .15), (1.28, .28), (1.22, .30), (0, .30)], 30), "hladka", "#a9a3b8", "#ddd6df")
    # kniha rozevřená, nakloněná k divákovi
    T = lambda bm: natoc(move(bm, (0, 0, .42)), (0, 0, .42), (.30, 0, 0))
    m.p(T(polstar((2.46, 1.62, .10), (0, 0, -.05), .04, (6, 4, 3))), "hladka", "#8e2438", "#d8485a", sh=.1); m.p(T(polstar((.22, 1.64, .14), (0, 0, -.05), .05, 3)), "hladka", "#7a1c30", "#b8384c")
    m.p(T(polstar((1.2, .7, .5), (0, .28, -.28), .08, 3)), "hladka", "#8a849d", "#b2abbf")
    for x in (-1, 1):
        for y in (-1, 1): m.p(T(polstar((.24, .24, .14), (x*1.13, y*.71, -.05), .04, 3)), "kov", ZL, ZL2, sh=.1)
    def lst(s, k, w=1.1):   # klenutý blok listů
        pr = [(0, .035), (.10, .13), (.28, .19), (.52, .19), (.80, .13), (w, .05)]; bm = bmesh.new(); r0 = []; r1 = []
        for y in (-.72*k, .72*k): r0.append([bm.verts.new((s*x, y, z*1.0)) for x, z in pr]); r1.append([bm.verts.new((s*x, y, 0)) for x, z in pr])
        for i in range(len(pr)-1): bm.faces.new([r0[0][i], r0[0][i+1], r0[1][i+1], r0[1][i]]); bm.faces.new([r0[0][i], r1[0][i], r1[0][i+1], r0[0][i+1]]); bm.faces.new([r0[1][i], r0[1][i+1], r1[1][i+1], r1[1][i]])
        bm.faces.new([r0[0][-1], r1[0][-1], r1[1][-1], r0[1][-1]]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
    zz = lambda x: float(np.interp(abs(x), (0, .10, .28, .52, .80, 1.1), (.035, .13, .19, .19, .13, .05)))
    for s in (-1, 1): m.p(T(lst(s, 1)), "hladka.svit", "#d8b070", "#e8cf96", u="stranky", sh=0, ao=.5)
    def obr(pts, r, c): m.p(T(tube([(x, y, zz(x)+.012) for x, y in pts], r, 5)), "hladka", c, u="stranky", sh=0, ao=0)
    for i, c in enumerate(("#e8404a", "#ff9a2c", "#ffd83a", "#5ac85a", "#3a9ae8", "#9a5ae0")): obr([(.58+(.40-i*.055)*math.cos(a), -.22+(.62-i*.075)*math.sin(a)) for a in np.linspace(0, pi, 12)], .028, c)
    for j in range(5): obr([(-1.0+.0*j, .5-j*.23), (-.8, .52-j*.23), (-.55, .49-j*.23), (-.3+(-.2 if j == 4 else 0), .51-j*.23)], .016, "#8a5a94")
    m.p(T(tube(curve([(.03, .7, .06), (.03, -.6, .08), (.06, -.85, -.02), (.12, -1.05, -.10)], 4), [.05]*13, 4)), "latka", "#2a6ac0", "#5aa0f0")
    for a, r in ((-2.4, 1.5), (-.75, 1.52), (2.6, 1.5)): m.p(merge(*[ball((.14, .11, .06), P(r, a+i*.13, .02+.13*(i == 1)), 1) for i in range(3)]), "listi", ZEL, ZEL2, sh=.2)
    for x, y, z, r in ((-.55, .05, 1.35, .11), (.42, .25, 1.6, .14), (.05, .0, 1.15, .07), (.95, .1, 1.2, .08), (-1.0, .2, 1.05, .07)): m.p(move(hvezda(r, r*.45, 5, r*.5, .01), (x, y, z), (0, x, .3)), "hladka.svit", "#f0b028", "#ffe070", u="stranky", sh=0, ao=0)
    m.hotovo()
def leknovy_kvet(m, p, s, u="", c=("#e0558c", "#ffc4da")):
    for n, r, h, sk in ((9, .5, .22, .35), (7, .38, .34, .75), (5, .22, .40, 1.15)):
        m.p(move(kolem(lambda i: move(list_tvar(r, .26, .035, 4, prohnuti=-.35, ohyb=-.25), (.05, 0, .03), (0, -sk, 0)), n, faze=n), p, s=s), "hladka", *c, sh=.05, u=u)
    m.p(move(ball((.12, .12, .10), (0, 0, .12), 1), p, s=s), "hladka", "#f0a820", "#ffe06a", sh=0, u=u)
def lekin():
    m = Model(); bm = bmesh.new(); n = 26; pr = (.35, .75, .95, 1.0); G = .30; T = []; B = []
    for i in range(n+1):
        a = -pi/4+G/2+(TAU-G)*i/n; w = 1+.015*math.sin(a*7); T.append([bm.verts.new(P(.9*k*w, a, (0, 0, .03, .10)[j])) for j, k in enumerate(pr)]); B.append([bm.verts.new(P(.9*k*w*.985, a, (0, 0, .03, .07)[j]-.07)) for j, k in enumerate(pr)])
    t0 = bm.verts.new(P(.08, -pi/4+pi, 0)); b0 = bm.verts.new(P(.08, -pi/4+pi, -.07))
    for i in range(n):
        bm.faces.new([t0, T[i][0], T[i+1][0]]); bm.faces.new([b0, B[i+1][0], B[i][0]])
        for k in range(3): bm.faces.new([T[i][k], T[i][k+1], T[i+1][k+1], T[i+1][k]]); bm.faces.new([B[i][k], B[i+1][k], B[i+1][k+1], B[i][k+1]])
        bm.faces.new([T[i][3], B[i][3], B[i+1][3], T[i+1][3]])
    for i, r in ((0, 1), (n, -1)): bm.faces.new(([t0, b0]+B[i]+T[i][::-1])[::r])
    m.p(bm, "listi", shade=lambda c, no: mix(lin("#a4d85a"), lin("#4d9a44"), min(1, max(0, c.xy.length/.9-.15)))[:3] if c.z < .06 else lin("#c86a7a")[:3], sh=0, cn=.1)
    for i in range(9): a = -pi/4+G/2+.25+(TAU-G-.5)*i/8; m.p(tube([P(.08, -pi/4+pi, .006), P(.45, a, .014), P(.80, a, .012)], [.018, .015, .005], 4), "hladka", "#d4f09a", sh=0)
    leknovy_kvet(m, P(.70, 1.9, .03), .62); m.p(ball((.05, .05, .055), (-.3, -.35, .03), 2), "hladka", "#bfeaff", "#f4fdff", sh=.1); m.hotovo(zem=False)
def vor():
    m = Model(); q = rnd(6)
    for i in range(7): x = -1.03+i*.343; L = 2.4+q.uniform(-.12, .06); r = .165+q.uniform(-.008, .008); m.p(tube([(x, -L/2, -r), (x+.01, 0, -r), (x, L/2, -r)], [r*.97, r, r*.96], 10, False), "kura", "#a86c3c", "#dca468", var=.1, sh=.25); [m.p(move(lathe([(0, .035), (r*.6, .035), (r*.97, 0)], 10, cap=False), (x, s*L/2, -r), (-s*pi/2, 0, 0)), "hladka", "#ffdca6", "#ffe9c4", sh=0) for s in (-1, 1)]
    for y in (-.8, .8):
        m.p(prkno((2.36, .17, .07), (0, y, .012), .03, 3, n=(5, 3, 3), amp=.008), "hladka", "#96552a", "#c67c3e")
        for x in (-.86, -.17, .52): m.p(merge(tube([(x-.12, y-.12, -.02), (x, y, .062), (x+.12, y+.12, -.02)], .028, 5), tube([(x-.12, y+.12, -.02), (x, y, .062), (x+.12, y-.12, -.02)], .028, 5)), "latka", "#c79a5c", "#edcc92", sh=.05)
    m.hotovo(zem=False)
def terc():
    m = Model(); m.uzel("deska", (0, -.02, .95))
    for s in (-1, 1): m.p(tube([(s*.42, .05, 0), (s*.10, .05, 1.35)], [.055, .045], 7), "kura", "#9a6236", "#c98d52")
    m.p(tube([(0, .45, 0), (0, .10, 1.15)], [.055, .045], 7), "kura", "#9a6236", "#c98d52"); R = [(.50, "#c79a5c", "#edcc92", .10), (.46, "#e84a3a", "#ff7a5a", .02), (.35, "#fff0dc", "#fffaf0", .02), (.24, "#e84a3a", "#ff7a5a", .02), (.12, "#ffc42c", "#ffe26a", .025)]; y = -.02
    for r, c, c2, t in R: m.p(move(lathe([(0, 0), (r*.97, 0), (r, t*.4), (r*.97, t), (0, t+.008)], 24), (0, y, .95), (pi/2, 0, 0)), "latka" if t > .05 else "hladka", c, c2, u="deska", sh=.05); y -= t
    m.hotovo()
def sud():
    m = Model(); n = 13
    for i in range(n): m.p(move(fn(polstar((.05, TAU*.40/n*1.0, .96), (0, 0, .48), .018, (3, 3, 5)), lambda c: Vector((c.x+.335+.085*math.sin(pi*min(1, max(0, c.z/.96))), c.y*(.86+.2*math.sin(pi*min(1, max(0, c.z/.96)))), c.z))), rot=(0, 0, TAU*i/n)), "drevo", D1, D2, var=.1)
    for z, r in ((.13, .415), (.35, .462), (.61, .462), (.83, .415)): m.p(lathe([(r-.05, z-.04), (r+.008, z-.035), (r+.008, z+.035), (r-.05, z+.04)], 22, cap=False), "kov", "#4d4a78", "#9a9ad0")
    m.p(lathe([(.33, .86), (.33, .90), (0, .905)], 18), "drevo", "#a5632f", "#c98a4b"); m.p(ball((.05, .05, .03), (.12, -.1, .91), 1), "hladka", "#f2d09a"); m.hotovo()
def vozik():
    m = Model(); m.uzel("kola", (0, 0, .2))
    # vana: rozšířená nahoru, plochá paluba nahoře pro stání
    def sir(c): k = 1+.16*(c.z-.35); return Vector((c.x*k, c.y*k, c.z))
    for s in (-1, 1):
        for z in (.40, .62, .84): m.p(fn(lat((1.36, .09, .21), (0, s*.47, z), .03), sir), "hladka", "#96552a", "#c67c3e", var=.12, sh=.12); m.p(fn(lat((.09, .92, .21), (s*.66, 0, z), .03), sir), "hladka", "#96552a", "#c67c3e", var=.12, sh=.12)
        for x in (-.52, 0, .52): m.p(fn(lat((.12, .05, .66), (x, s*.52, .62), .02), sir), "kov", "#4d4a78", "#9a9ad0"); nyty(m, [sir(Vector((x, s*.555, z))) for z in (.42, .82)], .028)
    m.p(fn(polstar((1.52, 1.12, .10), (0, 0, .30), .04, 3), lambda c: c), "kov", "#4d4a78", "#8c8cc4")
    for s in (-1, 1): m.p(fn(lat((1.50, .13, .08), (0, s*.48, .965), .03), sir), "kov", "#4d4a78", "#9a9ad0"); m.p(fn(lat((.13, 1.0, .08), (s*.67, 0, .965), .03), sir), "kov", "#4d4a78", "#9a9ad0")
    for i in range(4): m.p(lat((.33, .93, .08), (-.495+i*.33, 0, .93), .025), "drevo", D1, D2, var=.1)
    for x in (-.45, .45):
        m.p(move(lathe([(.045, -.55), (.045, .55)], 8), (x, 0, .2), (pi/2, 0, 0)), "kov", "#3a3860", "#6a68a0", u="kola")
        for s in (-1, 1):
            m.p(move(lathe([(0, -.045), (.18, -.045), (.20, -.02), (.20, .03), (.225, .04), (.225, .06), (.0, .06)][::1], 16), (x, s*.46, .2), (pi/2*s, 0, 0)), "kov", "#5a5888", "#a8a8d8", u="kola", sh=.1); m.p(ball((.06, .03, .06), (x, s*.52, .2), 1), "kov", ZL, ZL2, u="kola")
            for k in range(3): m.p(ball((.03, .015, .03), (x+.12*math.cos(k*TAU/3+.5), s*.515, .2+.12*math.sin(k*TAU/3+.5)), 1), "hladka", "#3a3860", u="kola", sh=0)
    m.p(tube([(.80, 0, .30), (.92, 0, .30), (.97, 0, .36)], [.05, .05, .04], 6), "kov", ZL, ZL2); m.hotovo()
# ---------- překážky, tunely, koule ----------
OBL = lambda t: (-1.80*math.copysign(abs(math.cos(pi*t))**.75, math.cos(pi*t)), 2.08*math.sin(pi*t)**.62 if 0 < t < 1 else -.03)
DIRA = lambda t: (-1.56*math.copysign(abs(math.cos(pi*t))**.35, math.cos(pi*t)), .69*min(1, math.sin(pi*t)*2.2)**.8 if 0 < t < 1 else -.03)
def stena_led():
    m = Model(); q = rnd(4)
    for i in range(6): x = -1.25+i*.5; h = (1.75, 2.15, 1.95, 2.3, 2.0, 1.8)[i]; m.p(natoc(fn(polstar((.58, .50+.08*(i % 2), h), (x, 0, h/2-.05), .10, (3, 3, 4)), lambda c: Vector((x+(c.x-x)*(1-.28*(c.z/h)), c.y*(1-.35*(c.z/h)), c.z))), (x, 0, 0), (q.uniform(-.05, .05), q.uniform(-.06, .06), q.uniform(-.25, .25))), "led", "#8ecbee", "#ffffff", var=.05, sh=.22)
    for i in range(9): x = -1.4+i*.35; s = -1 if i % 3 else 1; h = q.uniform(.5, 1.15); m.p(move(lathe([(.15, -.05), (.17, h*.6), (.10, h*.85), (0, h)], 6), (x, s*q.uniform(.22, .30), 0), (s*-.25*1, q.uniform(-.3, .3), q.uniform(0, 1))), "hladka", "#5fb0e4", "#e8faff", ang=20, sh=.15)
    for i in range(6): x = -1.25+i*.5; h = (1.75, 2.15, 1.95, 2.3, 2.0, 1.8)[i]; m.p(ball((.30, .27, .12), (x, 0, h-.04), 2), "snih", "#c6d8f2", "#eef4fd", sh=.1)
    for i in range(7): x = -1.5+i*.5; m.p(ball((.34, .36, .16), (x, -.12+.2*(i % 2), .02), 1), "snih", "#c6d8f2", "#eef4fd", sh=.1)
    m.hotovo(ao=.5)
def stena_trny():
    m = Model(); q = rnd(9); T = []
    for i in range(11):
        x0 = -1.4+i*.28; pts = [(x0, q.uniform(-.25, .25), -.05)]; x = x0; d = 1 if i % 2 else -1
        for k in range(1, 6): x = max(-1.38, min(1.38, x+d*q.uniform(.15, .55))); d = -d if q.random() < .45 else d; pts.append((x, .30*math.sin(k*2.1+i*1.7), k*.40+q.uniform(-.1, .1)))
        pts.append((x+d*.2, .1*math.cos(i), 2.0+q.uniform(-.25, .1))); K = curve(pts, 3); r0 = q.uniform(.065, .10); m.p(tube(K, [r0*(1-.7*t) for t in np.linspace(0, 1, len(K))], 5), "kura", "#5a3a5c", "#8f6a8a", var=.12, sh=.1)
        for k in range(3, len(K)-1, 3): a = q.uniform(0, TAU); dr = (K[k+1]-K[k-1]).normalized(); n = dr.orthogonal().normalized(); n = Matrix.Rotation(a, 3, dr) @ n; T.append(smer(lathe([(.042, 0), (.022, .08), (0, .17)], 4), n+dr*.3, K[k]+n*.03))
    for x, z, r in ((-1.1, .45, .48), (-.45, .7, .55), (.3, .55, .55), (1.0, .6, .52), (-.8, 1.25, .42), (.05, 1.35, .45), (.75, 1.3, .42)): m.p(wobble(ball((r, .30, r*.95), (x, .08, z), 2), .12, 3, x), "listi", "#24503a", "#4f8a48", sh=.2, var=.06)
    m.p(merge(*T), "hladka", "#d8a8c0", "#ffe4ea", sh=0)
    for i in range(24): p = Vector((q.uniform(-1.35, 1.35), q.uniform(-.42, -.25), q.uniform(.25, 1.95))); m.p(move(list_tvar(.30, .17, .02, 3, ohyb=.2), p, (q.uniform(-.5, .5), q.uniform(-.6, .4), q.uniform(-3, .2))), "listi", "#3c6e4a", "#7fae58", var=.15, sh=.1)
    for x, y, z in ((-1.0, -.36, 1.5), (-.15, -.40, .75), (.55, -.36, 1.85), (1.15, -.36, .95), (-.6, -.3, 1.98)):
        for r, h, n in ((.17, .02, 6), (.11, .06, 5)): m.p(move(kolem(lambda i: ball((.075*r/.15, .075*r/.15, .03), (r*.6, 0, h), 1), n, faze=n), (x, y, z), (.9, 0, x)), "hladka", "#b81c48", "#ff6a8c", sh=.1)
        m.p(ball(.05, (x, y-.07, z+.05), 1), "hladka", "#ff9ab0", sh=0)
    m.hotovo(ao=.6, zem=True)
def kmen_tunel():
    m = Model(); m.uzel("kura_x", (0, 0, 0), rot=Euler((0, pi/2, 0))); q = rnd(3); f = lambda t: (OBL(t)[0]*(1+.03*math.sin(t*31)), OBL(t)[1]*(1+.025*math.sin(t*31)))
    A, B, C = profil(f, DIRA, [-1.0, -.93, -.5, 0, .5, .93, 1.0], 30, .10, 2, .96); m.p(A, "kura", "#7a4a34", "#c08a5c", u="kura_x", sh=.3); m.p(B, "hladka", "#5a3626"); m.p(C, "hladka", "#c08a50", "#f2d29a", sh=.15)
    for s in (-1, 1):
        for k in (.25, .5, .75): m.p(tube([(s*1.005, lerp(DIRA(t)[0], f(t)[0], k), lerp(DIRA(t)[1], f(t)[1], k)) for t in np.linspace(.0, 1, 26)], .02, 4), "hladka", "#a8703a", sh=0)
    m.p(tube([(.35, -1.45, 1.35), (.42, -1.75, 1.75), (.40, -1.80, 1.95)], [.20, .15, .14], 8), "kura", "#7a4a34", "#c08a5c"); m.p(ball((.135, .135, .05), (.40, -1.80, 1.96), 1), "hladka", "#f2d29a", sh=0)
    for x, y, r in ((-.5, .1, .42), (.25, .35, .38), (.55, -.3, .30), (-.2, -.6, .34), (-.75, .8, .3), (.1, .95, .28)): t = next(t for t in np.linspace(.01, .99, 99) if OBL(t)[0] >= y); m.p(ball((r, r*.9, .13), (x, y, OBL(t)[1]*1.0-.02), 2), "listi", "#4f9a3a", "#a4d850", sh=.1, var=.05)
    for x, y, h in ((-.62, -.5, .42), (-.40, -.72, .28), (.62, .25, .36)): t = next(t for t in np.linspace(.01, .99, 99) if OBL(t)[0] >= y); z = OBL(t)[1]; m.p(lathe([(.05, z-.05), (.04, z+h*.8)], 7, (x, y, 0)), "hladka", "#f0d9b8", "#fff6e2"); m.p(lathe([(.04, z+h*.72), (h*.5, z+h*.70), (h*.46, z+h*.85), (h*.25, z+h), (0, z+h*1.04)], 12, (x, y, 0)), "hladka", "#c51f2e", "#ff5a45"); m.p(merge(*[ball((.035, .035, .02), (x+h*.3*math.cos(a), y+h*.3*math.sin(a), z+h*.97), 1) for a in (0, 2, 4)]), "hladka", "#fff6e2", sh=0)
    for x in (-.95, .95):
        for y in (-1.72, 1.72): m.p(kolem(lambda i: list_tvar(.36, .15, .02, 3, ohyb=.4), 5, faze=x+y) if 0 else move(kolem(lambda i: list_tvar(.36, .15, .02, 3, ohyb=.4), 5), (x, y, 0)), "listi", ZEL, ZEL2, sh=.1)
    m.hotovo()
def skala_tunel():
    m = Model(); q = rnd(5); g = lambda t: (OBL(t)[0]*.90, OBL(t)[1]*.84)
    A, B, C = profil(g, DIRA, [-.95, -.6, 0, .6, .95], 22, .16, 4, .95); m.p(A, "hladka", "#6f6888", "#a29bb2", sh=.2); m.p(B, "hladka", "#4e4866"); m.p(C, "hladka", "#6f6888", "#9a93ac", sh=.2)
    for s in (-.78, 0, .78):     # klenáky a balvany
        n = 9
        for i in range(n):
            t = (i+.5)/n; y, z = lerp(DIRA(t)[0], OBL(t)[0], .60), lerp(DIRA(t)[1], OBL(t)[1], .66); r = q.uniform(.38, .46); m.p(kamen((.40, r, r*(1.15 if 1 < i < n-2 else 1)), (s+q.uniform(-.04, .04), y, max(z, .36)), int(i*3+s*10+20), 2, 7, hl=.80), "hladka", "#857d9c", "#cfc6d4", var=.09, sh=.2, ang=40)
    # nic nesmí viset do průlezu
    for p in m.parts[3:]: V = p["V"]; k = (np.abs(V[:, 1]) < 1.5) & (V[:, 2] < .70); V[k, 2] = .70; k = (np.abs(V[:, 1]) < 1.52) & (V[:, 2] < .69); V[k, 1] = np.sign(V[k, 1])*1.52
    m.p(merge(*[ball((.3, .26, .10), p, 1) for p in ((-.4, .2, 2.05), (.3, -.35, 2.0), (.1, .7, 1.95), (-.7, -1.0, 1.7))]), "listi", ZEL, ZEL2, sh=.1); m.p(merge(*[ball((.2, .16, .08), (x, y, .04), 1) for x in (-.9, .9) for y in (-1.95, 1.95)]), "listi", ZEL, ZEL2); m.hotovo()
def led_tunel():
    m = Model(); q = rnd(8); A, B, C = profil(OBL, DIRA, [-1.0, -.92, -.45, .0, .45, .92, 1.0], 26, .10, 6, .95); m.p(A, "led", "#9fd2f0", "#ffffff", sh=.2); m.p(B, "hladka", "#4f8fc8"); m.p(C, "led", "#bfe4f8", "#ffffff", sh=.1)
    sn = profil(lambda t: (OBL(.12+.76*t)[0]*1.03, OBL(.12+.76*t)[1]*1.03+.10*math.sin(t*pi)+.035*math.sin(t*25)), lambda t: (OBL(.12+.76*t)[0]*.96, OBL(.12+.76*t)[1]*.96), [-1.10, -1.02, -.4, .4, 1.02, 1.10], 24, .07, 3, .985)
    m.p(merge(*sn), "snih", "#d0e0f6", "#f2f6fd", sh=.12)
    for s in (-1, 1):
        for i, (x, r) in enumerate(((-.8, .38), (-.22, .24), (.25, .42), (.78, .30))): m.p(ball((r, .15, r*.72), (x, s*1.80, 1.08-r*.15), 2), "snih", "#cfdef5", "#eef4fd", sh=.05)
        for i in range(9): y = -1.35+i*.34; L = q.uniform(.14, .34); t = next(t for t in np.linspace(.01, .99, 199) if OBL(t)[0] >= y); z = min(OBL(t)[1]*.97, 1.98); m.p(lathe([(0, z-L), (.03, z-L*.6), (.055, z)], 6, (s*1.06, y, 0)), "hladka", "#7cc4ea", "#eefaff", sh=0)
        for y in (-1.7, 1.7): m.p(kamen((.32, .30, .26), (s*.9, y*1.05, .08), int(y*3+s+9), 2, 6), "snih", "#c6d8f2", "#eef4fd")
    m.hotovo()
def kniha_tunel():
    m = Model(); q = rnd(6); B = [("#a8283c", "#e0485a"), ("#2a5aa8", "#5a94e0"), ("#3a7a44", "#6ab860"), ("#8a5a1c", "#d89a3c"), ("#6a3a94", "#a470d0"), ("#1f7a80", "#4ab8b4")]; k = 0
    for s in (-1, 1):
        z = 0
        for h in ((.24, .20, .24), (.20, .26, .22))[s > 0]: kniha(m, (1.75+q.uniform(-.1, .1), .62, h), (q.uniform(-.05, .05), s*1.86, z+h/2), q.uniform(-.06, .06), B[k % 6], hrbet=-1); z += h; k += 1
    z = .69
    for W, L, h, rz in ((2.0, 4.15, .50, 0), (1.7, 3.3, .40, .10), (1.35, 2.5, .36, -.12)): kniha(m, (W, L, h), (0, .05*k % .1, z+h/2), rz, B[k % 6]); z += h; k += 1
    m.p(move(hvezda(.45, .22, 5, .05, .015), (0, 0, z+.0), (-pi/2, 0, .3)), "kov", ZL, ZL2, sh=0)
    m.p(tube(curve([(.55, -1.0, .95), (.9, -1.3, .92), (1.06, -1.35, .7), (1.08, -1.33, .42)], 3), .035, 4), "latka", "#c3272f", "#ff6a55"); m.hotovo()
def koule_v(m, r=.6): return m.uzel("koule", (0, 0, r))
def klubko():
    m = Model(); u = koule_v(m); q = rnd(2); m.p(ball(.555, (0, 0, .6), 2), "latka", "#b8385c", u=u, sh=0, ao=0)
    for i, (rx, rz) in enumerate(((.3, 0), (1.35, .4), (.9, 1.5), (1.9, 2.4), (2.6, .9))):
        for j in range(5): w = (j-2)*.115; r = math.sqrt(.565**2-w*w); lay = .012+.010*i; m.p(move(tube([((r+lay)*math.cos(a), (r+lay)*math.sin(a), w) for a in np.linspace(0, TAU, 20)], .062, 4, False), (0, 0, .6), (rx, 0, rz)), "latka", "#d8506e" if j % 2 else "#f07a90", u=u, sh=0, var=.05, ao=.8)
    m.p(tube(curve([(.30, -.30, .98), (.42, -.42, 1.02), (.55, -.34, .92), (.60, -.18, .80)], 3), .045, 4), "latka", "#ffb0bc", u=u, sh=0); m.hotovo(ao=.6, dosah=.15, zem=False)
def koule_snih():
    m = Model(); u = koule_v(m); q = rnd(3); m.p(wobble(wobble(ball(.585, (0, 0, .6), 3), .05, 3, 2), .02, 8, 3), "snih", "#c8daf4", "#eef4fd", u=u, sh=0)
    for i in range(12): zz = 1-(i+.5)/6; a = i*2.4; rr = math.sqrt(1-zz*zz); n = Vector((rr*math.cos(a), rr*math.sin(a), zz)); m.p(smer(ball((.17, .14, .05), sub=1), n, Vector((0, 0, .6))+n*.565), "snih", "#c8daf4", "#eef4fd", u=u, sh=0)
    for n in ((.6, -.6, .5), (-.8, .2, .3), (.1, .7, -.7), (-.2, -.9, -.3)): n = Vector(n).normalized(); m.p(tube([Vector((0, 0, .6))+n*.5, Vector((0, 0, .6))+n*.62, Vector((0, 0, .6))+n*.66+Vector((.05, .02, .03))], [.03, .025, .015], 5), "kura", "#9a6236", "#c98d52", u=u, sh=0)
    m.hotovo(ao=.45, dosah=.3, zem=False)
def kniha_plosina():
    m = Model(); kniha(m, (2.0, 1.96, .33), (0, 0, -.165), 0, ("#3a4a9c", "#6a86dc"))
    for x in (-.86, .86):
        for y in (-.84, .84): m.p(polstar((.26, .26, .06), (x+.02, y, -.015), .02, 3), "kov", ZL, ZL2, sh=0)
    m.p(move(lathe([(.50, -.01), (.56, .006), (.62, -.01)], 26, cap=False), (0, 0, 0)), "kov", ZL, ZL2, sh=0); m.p(move(hvezda(.34, .16, 5, .03, .01), (0, 0, 0), (-pi/2, 0, 0)), "kov", ZL, ZL2, sh=0)
    m.p(tube(curve([(.4, -.9, -.1), (.42, -1.05, -.12), (.40, -1.12, -.3), (.44, -1.10, -.5)], 3), .035, 4), "latka", "#c3272f", "#ff6a55"); m.hotovo(zem=False)
# ---------- značky barev ----------
def tvar_jablko():
    m = Model(); jablko_tvar(m, .75); m.hotovo(ao=.3)
def tvar_kapka():
    m = Model(); m.p(lathe([(0, .02), (.13, .035), (.215, .12), (.225, .21), (.185, .32), (.11, .44), (.045, .55), (0, .62)], 22), "hladka", "#1c62d0", "#5ab8ff", sh=.12); m.p(natoc(ball((.04, .018, .085), (-.10, -.175, .25), 2), (-.10, -.175, .25), (0, .15, -.4)), "hladka", "#dff2ff", sh=0, ao=0); m.hotovo(ao=.3)
def tvar_hvezda():
    m = Model(); m.p(move(nafouk_obrys(obrys([((.35 if i % 2 == 0 else .20)*math.sin(pi*i/5), (.35 if i % 2 == 0 else .20)*math.cos(pi*i/5)) for i in range(10)], 3), .28, 4), (0, 0, .31)), "hladka", "#f0a010", "#ffe84a", sh=.08)
    for s in (-1, 1): m.p(ball((.022, .014, .035), (s*.06, -.135, .34), 1), "hladka", "#6a3a10", sh=0, ao=0)
    m.p(tube([(.05*math.sin(t), -.137, .285-.03*math.cos(t)) for t in np.linspace(-1.1, 1.1, 7)], .011, 4), "hladka", "#6a3a10", sh=0, ao=0); m.hotovo(ao=.2)
def tvar_list():
    m = Model(); m.p(move(nafouk_obrys(obrys([(0, -.29), (.16, -.20), (.235, -.03), (.18, .14), (.06, .27), (0, .34), (-.06, .27), (-.18, .14), (-.235, -.03), (-.16, -.20)], 3), .16, 4), (0, 0, .36)), "listi", "#3c9a34", "#98e04a", sh=.1)
    m.p(tube([(0, -.05, -.0), (0, -.08, .12), (0, -.092, .36), (0, -.05, .62)], [.035, .026, .02, .008], 5), "hladka", "#d8f58a", sh=0, ao=0)
    for s in (-1, 1):
        for z, x, h in ((.20, .15, .10), (.32, .165, .10), (.44, .10, .09)): m.p(tube([(0, -.09, z), (s*x*.5, -.082, z+h*.6), (s*x, -.055, z+h)], [.014, .013, .005], 4), "hladka", "#d8f58a", sh=0, ao=0)
    m.hotovo(ao=.2)
def tvar_plamen():
    m = Model(); O = [(0, -.30), (.17, -.25), (.24, -.10), (.21, .06), (.15, .15), (.12, .06), (.09, .20), (.02, .36), (-.06, .22), (-.12, .10), (-.19, .16), (-.24, .0), (-.23, -.14), (-.15, -.26)]; m.p(move(nafouk_obrys(obrys(O, 3), .24, 4), (0, 0, .31)), "hladka", "#e8481c", "#ff9a2c", sh=0)
    m.p(move(nafouk_obrys(obrys([(x*.58, z*.55-.10) for x, z in O], 2), .10, 3), (0, -.095, .32)), "hladka", "#ffb020", "#ffe860", sh=0); m.hotovo(ao=.2)
def tvar_oblacek():
    m = Model(); b = blend([ball((.16, .13, .15), (-.17, 0, .17), 2), ball((.21, .15, .21), (0, 0, .27), 2), ball((.16, .13, .15), (.18, 0, .19), 2), ball((.24, .13, .11), (0, 0, .13), 2)], .035, 2, .55); m.p(b, "hladka", "#7a3ad0", "#c890ff", sh=.05, ang=180); m.p(natoc(ball((.07, .018, .035), (-.06, -.14, .37), 1), (-.06, -.14, .37), (-.3, .2, 0)), "hladka", "#f0e0ff", sh=0, ao=0); m.hotovo(ao=.3)
def tvar_mesic():
    m = Model(); T = np.linspace(-2.05, 2.05, 21); m.p(fn(tube([(-.04-.0+.20*-math.cos(t)+.06, 0, .30+.23*math.sin(t)) for t in T], [.015+.095*max(0, math.cos(t*.74))**.8 for t in T], 9), lambda c: c), "hladka", "#f0b428", "#fff0a0", sh=.05); m.p(ball((.014, .01, .022), (-.155, -.105, .34), 1), "hladka", "#6a3a10", sh=0, ao=0)
    m.p(move(hvezda(.10, .05, 5, .07, .015), (.15, 0, .33)), "hladka", "#ffd23a", "#fff4b0", sh=0); m.hotovo(ao=.2)
def tvar_srdce():
    m = Model(); m.p(move(nafouk_obrys(srdce(.34, 16), .30, 4), (0, 0, .33)), "hladka", "#d11f5c", "#ff6a9a", sh=.1); m.p(natoc(ball((.05, .02, .085), (-.165, -.12, .45), 2), (-.165, -.12, .45), (0, .6, 0)), "hladka", "#ffdce8", sh=0, ao=0); m.hotovo(ao=.2)
# ---------- písmena ----------
def pismeno(ch):
    import bpy
    cu = bpy.data.curves.new("p", "FONT"); cu.font = bpy.data.fonts.load("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"); cu.body = ch; cu.size = 2.4; cu.extrude = .20; cu.offset = -.03; cu.bevel_depth = .06; cu.bevel_resolution = 1; cu.resolution_u = 4; o = bpy.data.objects.new("p", cu); bpy.context.scene.collection.objects.link(o)
    me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); bm = bmesh.new(); bm.from_mesh(me); bpy.data.objects.remove(o); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    b = blend([bm], .055, 5, .22); bm = move(b, rot=(pi/2, 0, 0)); X = [v.co for v in bm.verts]; x0, x1 = min(c.x for c in X), max(c.x for c in X); z0, z1 = min(c.z for c in X), max(c.z for c in X); k = .6/(z1-z0)
    move(bm, (-(x0+x1)/2*k, 0, -z0*k), s=k); m = Model(); m.p(bm, "kov", "#f0a81c", "#ffe86a", sh=.12, ang=180); m.hotovo(ao=.25)
PIS = {f"pismeno_{c}": (lambda c=c: pismeno(c)) for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ"}
## Zlaté slabiky: tři v každé úrovni složí jedno slovo (game/scripts/zlata.gd, SLABIKY). Velikost je podle výšky velkého písmene, háčky a čárky přečnívají.
SLAB = dict(u11="PE ŘI NA", u12="MED VÍ DEK", u13="PAS TEL KA", u21="BA TER KA", u22="MA ŠIN KA", u23="LO DIČ KA", u31="SVĚ TÝL KO", u32="MO TÝ LEK", u33="KA MA RÁD", u41="KA KA O", u42="POL ŠTÁ ŘE", u43="LAM PIČ KA", u51="PO HÁD KA", u52="POD PI SY", u53="ZA ČÁ TEK")
def slabika(tx, vys=.42, c=("#f0a81c", "#ffe86a")):
    import bpy
    cu = bpy.data.curves.new("p", "FONT"); cu.font = bpy.data.fonts.load("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"); cu.body = tx; cu.size = 2.4; cu.space_character = 1.06; cu.extrude = .20; cu.offset = -.03; cu.bevel_depth = .06; cu.bevel_resolution = 1; cu.resolution_u = 4; o = bpy.data.objects.new("p", cu); bpy.context.scene.collection.objects.link(o)
    me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); bm = bmesh.new(); bm.from_mesh(me); bpy.data.objects.remove(o); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    b = blend([bm], .06, 4, .22); bm = move(b, rot=(pi/2, 0, 0)); X = [v.co.x for v in bm.verts]; k = vys/(.729*2.4)
    move(bm, (-(min(X)+max(X))/2*k, 0, 0), s=k); m = Model(); m.p(bm, "kov", *c, sh=.12, ang=180); m.hotovo(ao=.25)
for k_, v_ in SLAB.items(): PIS.update({f"slabika_{k_}_{i}": (lambda t=t: slabika(t)) for i, t in enumerate(v_.split())})
PIS.update({f"pismeno_{n}": (lambda c=c: slabika(c, .905)) for n, c in (("AA", "Á"), ("OO", "Ó"), ("YY", "Ý"))}); PIS["pismeno_VEL"] = lambda: slabika("VEL", .905)      # verzálka vyjde 0,6 m jako u ostatních písmen
if __name__ == "__main__":
    R = {k.rstrip("_"): v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and k not in ("nyty", "sloupek", "brectan", "oblouk", "lano", "krystal_hrot", "kolo_oz", "pismeno", "slabika", "jablko_tvar", "leknovy_kvet", "OHEN", "OBL", "DIRA", "koule_v")}; R = {k: v for k, v in R.items() if k != "<lambda>"}; R.update(PIS); main(R)
