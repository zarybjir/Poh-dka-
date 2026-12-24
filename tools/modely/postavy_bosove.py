"""Bossové: brcal (vodník), skvarek (drak), rampouch (ledový král), kankal a kankal_barevny. (velka_kanka je v postavy_kanky.py)"""
from postavy_lib import *
from postavy import ust, masle, sukne
from postavy_kanky import oci, pusa, kridlo_net, inkoust, lesk, nad_zemi, brko, bodlina, K1, K2, K3
def kost(p, telo, krk, ram, lok, kyc, zap=None):
    """Uzly těla. ram, lok, kyc, zap = body levé strany."""
    p.uzel("telo", telo); p.uzel("hlava", krk, "telo")
    for s, n in ((1, "l"), (-1, "p")):
        m = lambda q: (s*q[0], q[1], q[2]); p.uzel("ruka_"+n, m(ram), "telo"); p.uzel("predlokti_"+n, m(lok), "ruka_"+n); p.uzel("noha_"+n, m(kyc))
        if s < 0 and zap: p.uzel("dlan_p", m(zap), "predlokti_p")
STR = ((1, "l"), (-1, "p"))
def ob(s, a, b): return (min(s*a[0], s*b[0]), a[1], a[2]), (max(s*a[0], s*b[0]), b[1], b[2])

def brcal():
    p = Postava(); kost(p, (0, 0, .46), (0, .01, .99), (.235, .01, .87), (.350, .02, .665), (.115, 0, .44), (.415, -.09, .43)); p.uzel("klobouk", (0, .01, 1.46), "hlava")
    KU = "#9cc47a"; ku = mal(KU, "#5f9268", "#b9d98f", skvrny=[((s*.19, -.20, 1.13), (.085, .12, .06), "#e8a07a", .55) for s in (1, -1)]); ZE = "#2f8a4e"; ze = mal(ZE, "#1d5a48", "#4bab5c", z=(.3, .95)); BL = "#8fd0a8"
    # hlava široká jako žába
    f = un(.10, ell((0, .01, 1.27), (.255, .235, .225)), ell((0, -.03, 1.12), (.275, .225, .135))); p.dej("hlava", sit(f, (-.33, -.31, .94), (.33, .31, 1.54), .030, .5), ku, stin=.6)
    oci(p, f, .112, 1.265, .092, "#d9a52a", rodic="hlava", kuze="#86b06c", vicko=44, sklon=8, smer=(.28, -1, .12)); p.dej("hlava", sit(un(.02, ell((0, -.285, 1.165), (.066, .065, .056)), ell((0, -.24, 1.205), (.036, .05, .06))), (-.1, -.37, 1.08), (.1, -.16, 1.3), .017), mal(KU, "#c98f5c", "#c4dc98", z=(1.10, 1.26)))
    c = paprsek(f, A([[0, -3, 1.05]]), A([[0, 1., 0]]), 4.)[0]; p.uzel("usta", c, "hlava"); ust(p, f, z=1.055, s=2.3, sx=1.25, uz="usta", linka="#2f4a38", zuby=[(-.014, .007, .011), (.012, .007, .012)])
    vl = mal("#3f8f4c", "#22604a", "#7dbb58", z=(.85, 1.35), sum_=.15, fr=12); Hd = v3((0, .02, 1.22)); bd = lambda a, z, r: Hd*[1, 1, 0]+v3((r*math.sin(math.radians(a)), -r*.92*math.cos(math.radians(a)), z))
    for i, a in enumerate(np.linspace(68, 292, 15)): p.dej("hlava", pramen([bd(a, 1.375, .225), bd(a, 1.24, .292), bd(a+4*(-1)**i, 1.08, .315), bd(a+8*(-1)**i, .93-.05*(i % 2), .325+.02*(i % 3))], .058, .45, Hd), vl, stin=.6)
    for s in (1, -1): p.dej("hlava", pramen([(s*.012, -.268, 1.120), (s*.075, -.292, 1.110), (s*.155, -.272, 1.065), (s*.205, -.245, .985)], .034, .7, (0, 0, 1.1)), vl); p.dej("hlava", obly_pas(f, [(s*.045, 1.385), (s*.115, 1.402), (s*.20, 1.352)], [.014, .026, .010], .014, (0, -1, .1)), vl, stin=.3)
    # klobouk s pentlemi
    kl = mal("#355a3c", "#223f34", "#4d7a4a"); hr = (-7, -5, 0); K = v3((0, .02, 1.425)); p.dej("hlava", rot_t(hl_prof([(.05, -.012), (.24, -.024), (.375, .010), (.392, .032), (.37, .040), (.255, .018), (.232, .06), (.222, .20), (.250, .355), (.262, .395), (.235, .420), (.10, .428), (0, .420)], 3), 28, K, hr), kl, "latka")
    M = rotm(hr); kr = lambda r, z, n=33: [K+M @ v3((r*math.sin(a), -r*math.cos(a), z)) for a in np.linspace(0, 2*np.pi, n)]
    for z, c in ((.068, "#d9443c"), (.110, "#f2c14e"), (.150, "#3f7fc4")): p.dej("hlava", hadice(kr(.238-.05*(z-.06), z), .023, 6, 1, False, konec=False), mal(c, sum_=0), "latka")
    for k, (c, a) in enumerate((("#d9443c", 118), ("#f2c14e", 132), ("#3f7fc4", 146), ("#e88ab0", 160))):
        q = lambda r, z, d=0: K+M @ v3((r*math.sin(math.radians(a+d)), -r*math.cos(math.radians(a+d)), z)); w = norm(v3((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)))
        p.dej("hlava", hadice([q(.24, .10), q(.34, .13), q(.405, .02, 4), q(.42, -.14, 0), q(.45, -.27-.04*(k % 2), 6)], [.020, .030, .034, .034, .030], 6, 5, splost=.28, nor=lambda P: np.cross(w, [0, 0, 1])), mal(c, sum_=.04), "latka")
    p.dej("hlava", elip(q(.24, .10, -21), .042, sub=2), mal("#f7efe0", sum_=0)); 
    # tělo
    t = un(.09, ell((0, -.015, .60), (.230, .215, .185)), ell((0, .0, .80), (.200, .165, .155)), kap((0, .01, .9), (0, .01, 1.02), .10, .09)); VE = mal("#c9432f", "#8e2736", "#e0653f"); p.dej("telo", sit(t, (-.3, -.3, .36), (.3, .3, 1.08), .032), VE, "latka")
    pn = un(.05, ell((0, 0, .475), (.215, .200, .11)), obe(.02, ell((.115, 0, .43), (.112, .118, .095)))); pr = lambda P, N, C: np.where((np.sin(np.arctan2(P[:, 0], P[:, 1])*13) > .2)[:, None], C, L3("#7d4a34")*(.7+.4*N[:, 2:]*0+.2)); KH = mal("#e2b45a", "#b57f3c"); p.dej("telo", sit(pn, (-.28, -.26, .30), (.28, .26, .62), .032), KH, "latka")
    okr = lambda v: 26+20*hlad(.5, 0, v)+10*hlad(.7, 1, v); p.dej("telo", plat(t, (0, 0), okr, lambda v: 360-okr(v), lambda th: .47+.03*np.cos(np.radians(th)), .955, lambda th, v: .028+.018*hlad(.4, 0, v), .028, 30, 9), ze, "latka")
    for s in (1, -1): # klopy a stojatý límec
        S = plat(t, (0, 0), lambda v: 22+4*hlad(0, 1, v), lambda v: 34+38*hlad(0, .75, v)-14*hlad(.75, 1, v), .66, .955, .064, .022, 5, 8); p.dej("telo", S if s > 0 else S.zrc(), mal("#3fa35a", "#2a7a4e", "#66c069"), "latka")
    p.dej("telo", plocha(lambda u, v: (lambda a: np.stack([(.115+.055*v)*np.sin(a), .015-(.105+.05*v)*np.cos(a), .935+(.115-.03*np.cos(2*a))*v], 1))(np.radians(48+264*u)), 18, 4, tl=.022), mal("#3fa35a", "#2a7a4e", "#66c069"), "latka")
    for z in (.80, .70, .60, .52): p.dej("telo", nalep(t, kruh(0, z, .020, n=10), .010, 2, hloub=.02), mal("#f2c14e", "#b5822c", sum_=0))
    masle(p, "telo", (0, -.150, .955), "#f2c14e", .085)
    for s, L in ((1, .15), (-1, .10)): # šosy, z levého kape
        def fn(u, v): a = np.radians(180-s*(6+62*u)); w = 1-v; r = .235+.075*w+.03*np.sin(w*3); z = .52-(.52-L)*w*(1-.28*u**1.6)-.04*w*(np.sin(u*9)*.25); return np.stack([r*np.sin(a)*(1-.10*w), -r*np.cos(a)*(1+.18*w), z], 1)
        p.dej("telo", plocha(fn, 9, 9, tl=.024, ven=-s), mal(ZE, "#17504a" if s > 0 else "#1d5a48", "#4bab5c", z=(.12, .5)), "latka")
        if s > 0:
            for u in (.12, .5, .85): b = fn(A([u]), A([0.]))[0]; p.dej("telo", rot_t(hl_prof([(0, -.045), (.020, -.030), (.022, -.012), (.008, .012), (0, .022)], 3), 8, b+[0, .0, -.012]), mal("#6cc3e8", "#4a92d0", "#d2f3ff", sum_=0))
            p.uzel("kapky", (.10, .30, .10), "koren"); [p.dej("kapky", rot_t(hl_prof([(0, -.032), (.018, -.020), (.019, -.006), (.007, .014), (0, .026)], 3), 8, q), mal("#6cc3e8", "#4a92d0", "#d2f3ff", sum_=0)) for q in ((.05, .31, .07), (.17, .27, .10))]; p.dej("kapky", elip((.11, .33, .006), (.13, .10, .008), sub=2), mal("#8fd6ee", "#6cc3e8", "#d2f3ff", sum_=0))
    # fajfka
    fj = mal("#7a4526", "#4a2a1c", "#a8683c"); p.dej("hlava", hadice([(-.105, -.255, 1.050), (-.150, -.345, 1.030), (-.185, -.400, .965), (-.200, -.430, .930)], [.013, .015, .018, .024], 8, 4), fj, "drevo"); p.dej("hlava", rot_t(hl_prof([(0, -.055), (.040, -.045), (.052, 0), (.046, .055), (.052, .068), (.040, .072), (.034, .050), (0, .048)], 3), 14, (-.205, -.450, .975), (8, 0, 0)), mal("#f3ead6", "#c9a27a", "#fffaf0")); p.dej("hlava", elip((-.205, -.452, 1.026), (.034, .034, .012), sub=1), mal("#f0803c", sum_=0), "hladka.svit")
    for s, n in STR:
        R0, L0, W = v3((s*.235, .01, .87)), v3((s*.350, .02, .665)), v3((s*.405, -.05, .505))
        p.dej("ruka_"+n, sit(kap(R0, L0, .092, .078), *ob(s, (.08, -.13, .52), (.48, .14, 1.0)), .029), ze, "latka"); p.dej("predlokti_"+n, sit(kap(L0, W, .083, .088), *ob(s, (.22, -.18, .38), (.54, .14, .78)), .029), ze, "latka")
        d = norm(W-L0); p.dej("predlokti_"+n, rot_t(hl_prof([(.05, -.022), (.086, -.024), (.096, .0), (.088, .026), (.05, .028)], 3), 16, W+d*.055, (18, -s*18, 0)), mal("#f7efe0", "#cfc6dc", sum_=0), "latka")
        h0 = W+d*.115; F = [ell(h0+[0, -.004, -.02], (.055, .070, .062))]; tips = []
        for i, a in enumerate((-42, -13, 16, 44)): e = h0+v3((s*.012, -.155*math.sin(math.radians(a)), -.030-.155*math.cos(math.radians(a)))); tips.append(e); F += [kap(h0+[0, 0, -.02], e, .030, .022), ell(e, .031)]
        F += [cara([h0+[-s*.02, -.04, 0], h0+[-s*.070, -.100, -.03]], [.028, .026], .01)]
        for a, b in zip(tips, tips[1:]): m = (a+b)/2*.72+h0*.28; F += [ell((h0*.4+m*.6), (.015, .066, .068))]
        p.dej("predlokti_"+n, sit(un(.012, *F), *ob(s, (.24, -.34, .10), (.58, .16, .50)), .0185), ku)
        x = s*.115; p.dej("noha_"+n, sit(kap((x, 0, .43), (x, 0, .17), .105, .085), (x-.14, -.14, .06), (x+.14, .14, .56), .028), mal("#e2b45a", "#b57f3c", fn=pr), "latka"); p.dej("noha_"+n, rot_t(hl_prof([(.05, .125), (.098, .120), (.104, .145), (.094, .170), (.05, .172)], 3), 18, (x, 0, 0)), mal("#7d4a34", sum_=0), "latka")
        F = [kap((x, 0, .16), (x, .0, .06), .050, .055), ell((x, .035, .040), (.060, .055, .042))]; T = []
        for a in (-26, 0, 26): e = v3((x+s*.02+.235*math.sin(math.radians(a)), -.215*math.cos(math.radians(a))-.02, .026)); T.append(e); F += [kap((x, -.02, .050), e, .042, .026), ell(e, .033)]
        F += [ell((x+s*.012, -.105, .026), (.088, .105, .017))]; p.dej("noha_"+n, sit(nad_zemi(.008, un(.018, *F)), (x-.19, -.31, -.02), (x+.19, .13, .24), .021), ku)
    p.hotovo(dosah=.25, strop=25000)

def skvarek():
    p = Postava(); p.uzel("telo", (0, .05, .75)); p.uzel("hlava", (0, -.05, 2.12), "telo"); p.uzel("celist", (0, -.12, 2.28), "hlava"); p.uzel("klobouk", (0, .02, 2.95), "hlava")
    DR = "#a02f63"; dr = lambda z=None, c=DR: mal(c, "#5c2468", "#cf4a5c", z=z, sum_=.10, fr=4); BR = "#f6d9a4"
    t = un(.35, ell((0, .05, 1.02), (.86, .80, .82)), ell((0, .02, 1.65), (.60, .54, .52)), kap((0, -.02, 1.9), (0, -.06, 2.25), .34, .33)); p.dej("telo", sit(t, (-1.0, -.95, .1), (1.0, 1.0, 2.6), .085, .55), dr((.3, 2.3)))
    Z = np.linspace(.42, 2.10, 9); sir = lambda z: 26+24*np.sin(np.clip((z-.25)/1.95, 0, 1)*np.pi)**.8 # světlé břicho z pásů
    for i in range(8): z0, z1 = Z[i], Z[i+1]; w = sir((z0+z1)/2); p.dej("telo", plat(t, (0, 0), -w, w, lambda th: z0+.05*(np.abs(th)/w)**2-.012, lambda th: z1+.05*(np.abs(th)/w)**2+.012, lambda th, v: .030+.030*hlad(1, .1, v), .05, 13, 4, R=1.6), mal(BR, "#e5a878", "#fff0c8", sum_=.06, fr=5))
    # hlava
    h = un(.16, ell((0, -.05, 2.58), (.47, .46, .40)), ell((0, -.50, 2.47), (.35, .36, .20)), obe(.05, ell((.17, -.76, 2.53), (.105, .11, .105))), obe(.1, ell((.30, -.25, 2.42), (.17, .2, .16)))); hk = pru(.03, h, rov((0, 0, 2.325), (0, .12, -1)))
    p.dej("hlava", sit(un(.08, hk, kap((0, .02, 2.45), (0, -.02, 2.2), .33, .30)), (-.62, -1.0, 1.85), (.62, .52, 3.1), .058, .55), mal(DR, "#7a2a66", "#cf4a5c", z=(2.2, 2.95), sum_=.08, fr=4, skvrny=[((s*.36, -.42, 2.44), (.15, .22, .12), "#f0836a", .75) for s in (1, -1)]))
    for s in (1, -1): p.dej("hlava", nalep(h, kruh(s*.170, 2.555, .036, .052, 12, -s*20), .006, 2), ploch("#4a1a3c"), stin=0)
    j = un(.06, ell((0, -.46, 2.285), (.315, .37, .125)), ell((0, -.18, 2.28), (.30, .24, .13))); j2 = pru(.03, roz(.04, j, ell((0, -.50, 2.42), (.25, .30, .12))), rov((0, 0, 2.345), (0, -.12, 1))); p.dej("celist", sit(j2, (-.45, -.95, 2.05), (.45, .18, 2.5), .044, .6), mal(BR, "#e5a878", "#f3b888", z=(2.15, 2.4), fn=lambda P, N, C: np.where(((N[:, 2] > .35) & (P[:, 2] > 2.24) & (P[:, 1] < -.08))[:, None], L3("#8a2f4c"), C)))
    p.dej("celist", hadice([(0, -.12, 2.31), (0, -.40, 2.335), (.02, -.66, 2.325)], [.13, .14, .08], 10, 5, splost=.35, nor=(0, 0, 1)), mal("#ef7d8a", "#c9506a"))
    for x, y in ((.20, -.70), (-.20, -.70), (.275, -.50), (-.275, -.50)): p.dej("celist", bodlina((x, y, 2.31), (x*1.02, y, 2.43), .038, None, 8), mal("#fffaf0", "#e8d8c0", sum_=0))
    for x, y in ((.13, -.80), (-.13, -.80)): p.dej("hlava", bodlina((x, y, 2.38), (x, y-.01, 2.25), .036, None, 8), mal("#fffaf0", "#e8d8c0", sum_=0))
    oci(p, h, .190, 2.715, .168, "#e8a72a", rodic="hlava", kuze="#b53d64", vicko=46, sklon=20, smer=(.28, -1, .18), rasa=.9)
    for s in (1, -1):
        p.dej("hlava", obly_pas(h, [(s*.07, 2.935), (s*.17, 2.925), (s*.33, 2.800)], [.030, .046, .016], .05), mal("#5c2468", sum_=0))
        p.dej("hlava", hadice([(s*.22, .10, 2.86), (s*.33, .18, 3.02), (s*.36, .32, 3.12), (s*.30, .46, 3.18)], [.095, .080, .055, .012], 9, 4), mal("#f3dfb0", "#c99a5a", "#fff3d6", fn=lambda P, N, C: C*(1-.16*(np.sin(np.linalg.norm(P-v3((s*.22, .1, 2.86)), axis=1)*60) > .5))[:, None]))
        E = lambda u, v: np.stack([s*(.40+.30*u), .10+.16*u, 2.60+.20*u+(v-.5)*.30*np.sin(np.pi*np.clip(u*.85+.15, 0, 1))**.7*(1+.15*np.sin(v*14))], 1); S = plocha(E, 7, 8, tl=.03, ven=-s); p.dej("hlava", S, mal("#f08a4a", "#c9485a", "#f6b45c")); p.dej("hlava", hadice([(s*.38, .10, 2.60), (s*.56, .19, 2.71), (s*.70, .27, 2.80)], [.045, .035, .012], 7, 3), dr())
    # hřeben na zádech
    HR = mal("#f08a4a", "#c9485a", "#f8bf62"); hz = lambda y0, z0, d, k, uz: p.dej(uz, deska([(-.11*k, 0), (-.06*k, .12*k), (0, .24*k), (.07*k, .13*k), (.11*k, 0)], .07*k, .02*k, (0, y0, z0), (d, 0, 90)), HR)
    def hreb(uz, y0, z0, dy, dz, k): # trojúhelník v rovině YZ
        d = v3((0, dy, dz)); q = v3((0, -dz, dy)); b = v3((0, y0, z0)); p.dej(uz, hadice([b-d*.06*k, b+d*.10*k, b+d*.27*k-q*.05*k], [.115*k, .085*k, .010*k], 8, 3, splost=.36, nor=(1, 0, 0)), HR)
    for z in (2.62, 2.92): q = paprsek(h, A([[0, 2., z]]), A([[0, -1., 0]]), 3.)[0]; hreb("hlava", q[1], z, .75, .65, .85)
    for z, k in ((2.12, 1.), (1.82, 1.15), (1.48, 1.3), (1.12, 1.3), (.78, 1.1)): q = paprsek(t, A([[0, 2., z]]), A([[0, -1., 0]]), 3.)[0]; g = gradient(t, q[None])[0]; hreb("telo", q[1], z, g[1]*.9, g[2]*.6+.45, k)
    # ocas
    p.uzel("ocas", (0, .62, .52), "telo"); p.uzel("ocas2", (0, 1.22, .30), "ocas"); p.dej("ocas", sit(cara([(0, .50, .60), (0, .90, .37), (0, 1.22, .30)], [.40, .28, .195], .1), (-.5, .05, .02), (.5, 1.5, 1.1), .07, .6), dr((.1, .9)))
    p.dej("ocas2", sit(cara([(0, 1.22, .30), (0, 1.58, .34), (0, 1.85, .52), (0, 1.98, .74)], [.205, .145, .095, .05], .08), (-.3, .95, .05), (.3, 2.15, .9), .055, .6), dr((.1, .8)))
    for y, z, dy, dz, k, uz in ((.92, .66, .3, .95, 1.0, "ocas"), (1.22, .50, .15, 1., .85, "ocas2"), (1.55, .48, -.1, 1., .7, "ocas2")): hreb(uz, y, z, dy, dz, k)
    p.dej("ocas2", hadice([(0, 1.95, .68), (0, 2.03, .86), (0, 2.02, 1.02), (0, 1.94, 1.18)], [.05, .15, .11, .01], 9, 5, splost=.4, nor=(1, 0, 0)), mal("#f8a83c", "#e2574c", "#ffe07a"))
    for s, n in STR:
        p.uzel("kridlo_"+n, (s*.38, .42, 1.78), "telo"); S, fn, ho = kridlo_net(s, .95, .70, .34, 1.78, .46, 3, .035); p.dej("kridlo_"+n, S, mal("#f08a4a", "#d9505a", "#f6b45c", z=(1.1, 2.0))); U = np.linspace(0, 1, 9); p.dej("kridlo_"+n, hadice(fn(U, U*0+1), [.085, .072, .06, .048, .030], 8, 2), dr())
        for u0, u1 in ((.10, .333), (.22, .667), (.34, .985)): p.dej("kridlo_"+n, hadice([fn(A([u0]), A([1.]))[0], fn(A([(u0+u1)/2]), A([.55]))[0]+[0, -.015, 0], fn(A([u1]), A([.02]))[0]], [.042, .032, .016], 6, 3), dr())
        p.dej("kridlo_"+n, bodlina(fn(A([.40]), A([1.]))[0], fn(A([.40]), A([1.]))[0]+[0, -.02, .13], .04, None), mal("#f3dfb0", "#c99a5a"))
        # ruce, nohy
        R0, L0, W = v3((s*.55, -.12, 1.72)), v3((s*.80, -.26, 1.42)), v3((s*.76, -.52, 1.28)); p.uzel("ruka_"+n, R0, "telo"); p.uzel("predlokti_"+n, L0, "ruka_"+n)
        p.dej("ruka_"+n, sit(kap(R0, L0, .19, .145), *ob(s, (.3, -.5, 1.15), (1.05, .15, 2.0)), .055, .6), dr((1.2, 1.9))); G = [kap(L0, W, .152, .125), ell(W+[0, -.05, -.02], (.13, .13, .12))]+[kap(W+[s*x, -.10, -.03], W+[s*x*1.3, -.20, -.07], .058, .050) for x in (-.085, 0, .085)]
        p.dej("predlokti_"+n, sit(un(.05, *G), *ob(s, (.45, -.90, 1.0), (1.05, -.02, 1.65)), .047, .6), dr((1.1, 1.6)))
        for x in (-.085, 0, .085): p.dej("predlokti_"+n, bodlina(W+[s*x*1.3, -.21, -.07], W+[s*x*1.4, -.32, -.125], .040, None, 7), mal("#fff3d6", "#d9b27a", sum_=0))
        x = s*.46; p.uzel("noha_"+n, (x, 0, .62)); L = un(.12, ell((x, -.02, .52), (.33, .36, .36)), kap((x, -.05, .35), (x, -.08, .16), .22, .19), ell((x+s*.03, -.24, .13), (.245, .32, .15)), *[ell((x+s*.03+dx, -.50+abs(dx)*.25, .10), (.085, .11, .095)) for dx in (-.145, 0, .145)]); p.dej("noha_"+n, sit(nad_zemi(.03, L), *ob(s, (.06, -.75, -.03), (.90, .45, .98)), .064, .6), dr((0, .9)))
        for dx in (-.145, 0, .145): p.dej("noha_"+n, bodlina((x+s*.03+dx, -.565+abs(dx)*.25, .095), (x+s*.03+dx*1.1, -.70+abs(dx)*.25, .035), .055, None, 7), mal("#fff3d6", "#d9b27a", sum_=0))
        for q, r in (((s*.80, .10, 1.25), .10), ((s*.86, .02, 1.02), .085), ((s*.74, .32, 1.42), .075)): d = norm(v3(q)-v3((0, .05, 1.1))); p.dej("telo", nalep(t, kruh(0, 0, r, r*.8, 14), .012, 2, d, v3(q)*.6+v3((0, .05, 1.1))*.4), mal("#c9486a", sum_=0), stin=0)
    p.hotovo(dosah=.45, strop=25000)

LED = lambda z=None: mal("#a9dcf4", "#5a9fdc", "#f4fcff", z=z, sum_=.05)
def rampouch_cep(a, b, r, n=7): a, b = v3(a), v3(b); return hadice([a, a+(b-a)*.35, a+(b-a)*.75, b], [r*.35, r, r*.86, r*.5, r*.03], n, 3)
def rampouch():
    p = Postava(); kost(p, (0, 0, .55), (0, .0, 1.60), (.36, .02, 1.43), (.56, .0, 1.12), (.17, 0, .40), (.635, -.20, .83)); p.uzel("klobouk", (0, .02, 2.22), "hlava")
    KU = "#a6cbe8"; ku = mal(KU, "#7a9fd6", "#d3ecf8", skvrny=[((s*.21, -.27, 1.80), (.10, .16, .08), "#d98ab8", .6) for s in (1, -1)]); RO = "#3b62b4"; ro = mal(RO, "#27397f", "#5b8fd6", z=(.05, 1.4)); KO = mal("#f8fbff", "#b9cfe8", "#ffffff")
    f = un(.10, ell((0, .01, 1.92), (.30, .28, .28)), ell((0, -.02, 1.76), (.265, .235, .18))); p.dej("hlava", sit(f, (-.38, -.36, 1.5), (.38, .36, 2.28), .035, .5), ku, stin=.6)
    oci(p, f, .118, 1.925, .088, "#3f8fd0", rodic="hlava", kuze="#8fb6de", vicko=36, sklon=-12, smer=(.25, -1, .12)); p.dej("hlava", sit(un(.03, ell((0, -.315, 1.825), (.075, .075, .064)), ell((0, -.27, 1.87), (.04, .05, .06))), (-.12, -.42, 1.73), (.12, -.18, 1.97), .02), mal("#c9a3d4", "#a07ac0", "#d3ecf8", z=(1.76, 1.92)))
    # obočí, vousy, knír, vlasy z rampouchů
    for s in (1, -1):
        for i, (x, L) in enumerate(((.05, .10), (.105, .13), (.165, .14), (.22, .13))): q = paprsek(f, A([[s*x, -2, 2.045-.012*i*i*.6]]), A([[0, 1., 0]]), 3.)[0]; p.dej("hlava", rampouch_cep(q+[0, -.015, .01], q+[s*L, -.075, .055+.02*i], .036), LED((2.0, 2.15)))
        for i in range(4): p.dej("hlava", rampouch_cep((s*(.02+.045*i), -.300+.012*i, 1.765-.004*i), (s*(.085+.085*i), -.355+.03*i, 1.60+.035*i), .040), LED((1.55, 1.8)))
    g = np.random.default_rng(4)
    for r, (z0, R, n, L, w) in enumerate(((1.80, .262, 13, .42, .058), (1.72, .245, 11, .58, .062), (1.64, .200, 8, .66, .062))):
        for i in range(n): a = math.radians(-88+176*(i+.5*(r % 2)*0+.5)/n); l = L*(.55+.45*math.cos(a))*g.uniform(.85, 1.12); b = v3((R*.94*math.sin(a), .0-R*.90*math.cos(a), z0+.05*abs(math.sin(a)))); p.dej("hlava", rampouch_cep(b, b+[.05*math.sin(a), -.085*math.cos(a)-.02*r, -l], w), LED((1.05, 1.85)))
    for i in range(12): a = math.radians(95+170*i/11); b = v3((.235*math.sin(a), .01-.22*math.cos(a), 2.11-.02*(i % 2))); p.dej("hlava", rampouch_cep(b, b+[.13*math.sin(a), -.13*math.cos(a), -.52-.08*(i % 2)], .078), LED((1.55, 2.05)))
    # koruna z ledu
    K = v3((0, .015, 2.115)); p.dej("hlava", rot_t([(.245, 0), (.285, -.005), (.300, .03), (.290, .085), (.250, .090)], 22, K), mal("#e9b93c", "#b17a26", "#ffe08a"), "kov"); p.dej("hlava", elip(K+[0, 0, .06], (.262, .262, .10), sub=3), mal("#6a3f9c", "#43297a", "#8f5cc0"), "latka")
    for i in range(9): a = 2*np.pi*i/9; d = v3((math.sin(a), -math.cos(a), 0)); L = .30 if i % 3 == 0 else .19; b = K+d*.262+[0, 0, .05]; p.dej("hlava", hadice([b, b+d*.03+[0, 0, L*.45], b+d*.07+[0, 0, L]], [.055, .058, .004], 5, 2), mal("#8fd4f6", "#4f9fe0", "#ffffff"), hrana=30); p.dej("hlava", elip(K+d*.302+[0, 0, .042], (.026, .026, .030), sub=1), mal(("#e2574c", "#6fd0f0", "#8a5fd0")[i % 3], sum_=0))
    # roucho a plášť
    t = un(.12, ell((0, .0, 1.20), (.31, .25, .34)), ell((0, -.02, .85), (.34, .30, .34)), kap((0, .01, 1.4), (0, .01, 1.66), .16, .14)); p.dej("telo", sit(t, (-.45, -.40, .45), (.45, .40, 1.75), .046), ro, "latka")
    S, sf = sukne(.10, .92, .52, .315, 7, .07, .92, .03, 44, 7, .85); p.dej("telo", S, ro, "latka"); Sk, _ = sukne(.085, .20, .55, .525, 7, .07, .92, .05, 44, 3, .85); p.dej("telo", Sk, KO, "srst")
    for i in range(7): # sněhové vločky na lemu
        a = math.radians(-54+18*i); q = (math.sin(a), -math.cos(a), 0)
        for k in range(3): p.dej("telo", nalep(sf, kruh(0, 0, .046, .008, 8, 60*k+30), .010, 1, q, (0, 0, .36+.10*(i % 2))), ploch("#d3ecf8"), stin=0)
    p.dej("telo", plat(un(0, t, sf), (0, 0), 0, 360, .84, .93, .02, .03, 30, 3), mal("#e9b93c", "#b17a26", "#ffe08a", sum_=0), "kov"); p.dej("telo", elip((0, -.345, .885), (.062, .030, .062), sub=2), mal("#6fd0f0", "#3a80d0", "#ffffff", sum_=0))
    PL = mal("#6a3f9c", "#43297a", "#8f5cc0", z=(.1, 1.5))
    def pl(u, v): a = np.radians(62+236*u); w = 1-v; r = .335+.36*w**.8+.035*np.cos(a*9)*w; return np.stack([r*np.sin(a)*(1.02+.06*np.sin(v*3)), .02-r*np.cos(a)*(.88+.25*w), .06+1.44*v], 1)
    p.dej("telo", plocha(pl, 34, 9, tl=.035), PL, "latka"); lem = [pl(A([0.]), A([v]))[0] for v in np.linspace(1, 0, 8)]+[pl(A([u]), A([0.]))[0] for u in np.linspace(.03, .97, 30)]+[pl(A([1.]), A([v]))[0] for v in np.linspace(0, 1, 8)]
    tec = lambda P, N, C: np.where((np.sin(np.linalg.norm(P*[1, 1, 1.0], axis=1)*0+np.arctan2(P[:, 0], P[:, 1])*13+P[:, 2]*21) > .93)[:, None], L3("#3a3560"), C)
    p.dej("telo", hadice(lem, .062, 8, 1, False), KO, "srst"); lc = un(.05, *[ell((.30*math.sin(a), .02-.255*math.cos(a), 1.49-.045*math.cos(a)), .098) for a in np.linspace(0, 2*np.pi, 15)[:-1]]); p.dej("telo", sit(lc, (-.45, -.42, 1.3), (.45, .42, 1.66), .043, .6), KO, "srst")
    for a in range(20, 360, 40): q = math.radians(a); p.dej("telo", nalep(lc, kruh(0, 0, .014, .030, 8), .008, 1, (math.sin(q), -math.cos(q), .25), (0, 0, 1.50)), ploch("#4a4470"), "srst", 0)
    for s, n in STR:
        R0, L0, W = v3((s*.36, .02, 1.43)), v3((s*.56, .0, 1.12)), v3((s*.62, -.12, .95)); p.dej("ruka_"+n, sit(kap(R0, L0, .145, .125), *ob(s, (.15, -.2, .92), (.76, .2, 1.62)), .044), ro, "latka")
        p.dej("predlokti_"+n, sit(kap(L0, W, .130, .155), *ob(s, (.38, -.35, .74), (.84, .18, 1.28)), .044), ro, "latka"); d = norm(W-L0); p.dej("predlokti_"+n, rot_t(hl_prof([(.09, -.045), (.155, -.05), (.185, .0), (.155, .05), (.09, .05)], 3), 18, W+d*.09, (30, -s*16, 0)), KO, "srst")
        h0 = W+d*.17; G = [ell(h0, (.085, .090, .080))]+[kap(h0+[s*.01, -.06+.04*i, -.03], h0+[-s*.02, -.075+.045*i, -.115], .034, .030) for i in range(4)]+[kap(h0+[-s*.03, -.06, 0], h0+[-s*.065, -.115, -.035], .034, .030)]; p.dej("predlokti_"+n, sit(un(.02, *G), *ob(s, (.42, -.42, .58), (.80, .06, .96)), .027), mal("#7a9fd6", "#4f6fb8", "#a6cbe8") if 0 else mal("#e9f3fb", "#a9c4e6"), "latka")
        x = s*.17; L = un(.06, kap((x, 0, .38), (x, 0, .12), .10, .10), ell((x+s*.01, -.13, .085), (.105, .185, .085)), kap((x+s*.01, -.27, .09), (x+s*.01, -.33, .20), .045, .022)); p.dej("noha_"+n, sit(nad_zemi(.015, L), *ob(s, (.02, -.42, -.02), (.34, .16, .5)), .032), mal("#43297a", "#2c1c58", "#6a3f9c"))
    zz = v3((-.655, -.235, .80)); p.dej("predlokti_p", hadice([zz+[0, 0, -.62], zz+[0, 0, .2], zz+[0, 0, .72]], [.026, .032, .026], 8, 3), mal("#e9b93c", "#b17a26", "#ffe08a"), "kov"); T = zz+[0, 0, .86]
    for i in range(6): a = 2*np.pi*i/6; d = v3((math.cos(a), 0, math.sin(a))); p.dej("predlokti_p", hadice([T+d*.03, T+d*.11, T+d*(.21 if i % 2 else .25)], [.030, .038, .003], 5, 2), LED(), hrana=30)
    p.dej("predlokti_p", elip(T, (.075, .065, .075), sub=2), mal("#4f9fe0", "#3a6fd0", "#d3f3ff"), "hladka.svit"); p.dej("predlokti_p", elip(zz+[0, 0, .70], .045, sub=2), mal("#e9b93c", "#b17a26", "#ffe08a"), "kov")
    p.zvetsi(("hlava", "klobouk", "oko_l", "oko_p"), (0, 0, 1.60), 1.17); p.hotovo(dosah=.4, strop=25000)

def duha(z0, z1, k=1.):
    R = A([L3(c) for c in ("#8a5fd6", "#4a7fe0", "#38b5ad", "#6cc04f", "#f2c933", "#f0893a", "#e2504f")]); return lambda P: (lambda t: np.stack([np.interp(t, range(7), R[:, i]) for i in range(3)], 1)*k)(np.clip((P[:, 2]-z0)/(z1-z0), 0, 1)*6)
def _kankal(bar):
    p = Postava(); kost(p, (0, 0, .44), (0, .005, .74), (.105, .01, .665), (.200, .02, .505), (.055, 0, .43), (.258, -.055, .285)); p.uzel("klobouk", (0, .01, 1.11), "hlava")
    if bar: dz = lambda a, b, k=1.: mal("#ffffff", "#c9c2d6", "#ffffff", fn=lambda P, N, C: duha(a, b)(P)*C*k); ku = mal("#7fd0c4", "#4fa3b8", "#b0ead2", skvrny=[((s*.115, -.13, .885), (.05, .09, .035), "#f08aa0", .85) for s in (1, -1)]); FR = dz(.10, .72); KL = dz(1.52, 1.06); POD = mal("#fff0c0"); KA = mal("#4a7fe0", "#8a5fd6"); BO = mal("#e2504f", "#a83250"); VE = mal("#fff6e0", "#e6d3c4"); DU, STU, RU, KZ, OB = "#8a5fd6", "#f2c933", mal("#fff6e6", "#d9cfe0"), "#66bdb8", "#4a7fe0"
    else: ku = inkoust((.70, 1.1), "#4a3b86", "#332a66", "#6a58b8"); FR = mal("#2c2148", "#1c1534", "#473672", z=(.1, .72), sum_=.10); KL = mal("#2c2148", "#1c1534", "#4a3876", sum_=.10); POD = mal("#b03a78", "#7a2560", "#d95a8c"); KA = mal("#4b4470", "#2e2850"); BO = mal("#1c1534", "#120d24", "#4a3876"); VE = mal("#b03a78", "#7a2560", "#d95a8c"); DU, STU, RU, KZ, OB = "#c3e03a", "#b03a78", mal("#efe6fa", "#b7a8d8"), "#43357c", "#1c1534"
    f = un(.06, ell((0, .008, .965), (.172, .158, .138)), ell((0, -.01, .880), (.140, .128, .095)), kap((0, -.02, .84), (0, -.045, .765), .070, .030)); p.dej("hlava", sit(f, (-.24, -.23, .70), (.24, .22, 1.14), .0185, .5), ku, stin=.6)
    for s in (1, -1): # uši
        e = roz(.010, cara([(s*.155, .015, .95), (s*.225, .035, .985), (s*.300, .05, 1.045)], [.046, .034, .008], .02), cara([(s*.175, -.022, .955), (s*.225, .0, .985), (s*.27, .015, 1.02)], [.024, .020, .008], .01)); p.dej("hlava", sit(e, *ob(s, (.09, -.06, .88), (.34, .11, 1.09)), .0145), ku)
    oci(p, f, .072, .965, .064, DU, rodic="hlava", kuze=KZ, smer=(.28, -1, .12), **(dict(sklon=7, vicko=56) if bar else dict(vicko=26, sklon=-17, oblouk=.75, pohled=0) | {})) if 0 else None
    for s, n in STR:
        q = .066 if s > 0 else .060; c = paprsek(f, A([[s*.072, -3, .965]]), A([[0, 1., 0]]), 4.)[0]; p.uzel("oko_"+n, c+[0, .007, 0], "hlava"); oko(p, "oko_"+n, c+[0, .007, 0], q, DU, .9*q, (.12 if not bar else -.05*s, -.08), (s*.28, -1, .12), .42, kuze=KZ, **(dict(vicko=56, sklon=7) if bar else dict(vicko=30, sklon=-16, oblouk=.8)))
        o = [(s*.028, 1.034), (s*.075, 1.050), (s*.122, 1.030)] if bar else [(s*.024, 1.006), (s*.072, 1.040), (s*.128, 1.046)]; p.dej("hlava", obly_pas(f, o, [.007, .013, .004], .005, (0, -1, .1)), mal(OB, sum_=0), stin=.3)
    p.dej("hlava", sit(cara([(0, -.120, .925), (0, -.200, .912), (.004, -.265, .885), (.010, -.300, .858)], [.032, .027, .019, .010], .02), (-.06, -.34, .82), (.06, -.08, .98), .0125), ku)
    c = paprsek(f, A([[0, -3, .845]]), A([[0, 1., 0]]), 4.)[0]; p.uzel("usta", c, "hlava")
    if bar: ust(p, f, z=.850, s=1.35, sx=1.2, uz="usta")
    else: # šibalský křivý úsměv se zuby
        X = np.linspace(-1, 1, 11); ho_ = [(.092*x+.006, .848+.040*x*x+.012*x) for x in X]; do = [(.092*x+.006, .848+.040*x*x+.012*x-.036*(1-x*x)**.7) for x in X[::-1][1:-1]]; p.dej("usta", nalep(f, ho_+do, .003, 3), ploch("#fff4e0"), "hladka.ciste", 0); p.dej("usta", obly_pas(f, [ho_[i] for i in (0, 2, 5, 8, 10)], [.003, .005, .005, .005, .003], .004, seg=5), ploch("#17102c"), "hladka.ciste", 0); p.dej("usta", obly_pas(f, [(ho_[i][0], (do[::-1][i-1][1] if 0 < i < 10 else ho_[i][1])) for i in (0, 2, 5, 8, 10)], [.003, .005, .005, .005, .003], .004, seg=5), ploch("#17102c"), "hladka.ciste", 0)
        for i in (2, 4, 6, 8): a, b = ho_[i], do[::-1][i-1]; p.dej("usta", obly_pas(f, [a, ((a[0]+b[0])/2, (a[1]+b[1])/2), b], .0025, .004, seg=4, n=2), ploch("#17102c"), "hladka.ciste", 0)
    # cylindr
    hr = (-6, 9, 0); K = v3((.0, .015, 1.065)); M = rotm(hr); p.dej("hlava", rot_t(hl_prof([(.05, -.010), (.15, -.016), (.232, .012), (.243, .026), (.230, .032), (.155, .010), (.140, .030), (.132, .18), (.152, .36), (.160, .392), (.148, .405), (.06, .410), (0, .408)], 3), 26, K, hr), KL, "latka")
    p.dej("hlava", hadice([K+M @ v3((.140*math.sin(a), -.140*math.cos(a), .045)) for a in np.linspace(0, 2*np.pi, 29)], [.026], 7, 1, False, splost=.95, konec=False), mal(STU, sum_=0), "latka"); q = K+M @ v3((-.135, -.045, .05)); brko(p, "hlava", q, q+v3((-.20, .10, .40)), .055, "#fff6e6" if bar else "#e9dcff", "#f0893a" if bar else "#8f7fe6", False, (-.05, 0, .02)); p.dej("hlava", elip(q+[-.012, -.012, 0], (.026, .020, .026), sub=2), mal("#f2c14e", "#b17a26", "#ffe08a"), "kov")
    # tělo, vesta, frak
    t = un(.05, ell((0, .0, .50), (.082, .070, .080)), ell((0, .005, .635), (.092, .072, .085)), kap((0, .005, .69), (0, .005, .78), .038, .036)); p.dej("telo", sit(t, (-.13, -.11, .38), (.13, .11, .84), .0175), VE, "latka"); okr = lambda v: 26+22*hlad(.45, 0, v)+8*hlad(.7, 1, v)
    p.dej("telo", plat(t, (0, 0), okr, lambda v: 360-okr(v), .425, .715, lambda th, v: .013+.014*hlad(.4, 0, v), .013, 24, 8), FR, "latka")
    for z in (.62, .575, .53, .485): p.dej("telo", nalep(t, kruh(0, z, .0085, n=8), .006, 1, hloub=.01), mal("#f2c14e", sum_=0))
    for s in (1, -1): S = plat(t, (0, 0), lambda v: 22+6*hlad(0, 1, v), lambda v: 36+44*hlad(0, .7, v)-20*hlad(.75, 1, v), .53, .712, .029, .011, 5, 7); p.dej("telo", S if s > 0 else S.zrc(), POD, "latka")
    p.dej("telo", plocha(lambda u, v: (lambda a: np.stack([(.050+.060*v)*np.sin(a), .012-(.046+.052*v)*np.cos(a), .695+(.085+.045*np.sin(a)**2)*v], 1))(np.radians(50+260*u)), 18, 4, tl=.012), POD if 0 else FR, "latka"); p.dej("telo", plocha(lambda u, v: (lambda a: np.stack([(.044+.058*v)*np.sin(a), .010-(.040+.050*v)*np.cos(a), .700+(.075+.043*np.sin(a)**2)*v], 1))(np.radians(54+252*u)), 16, 3, tl=.006, ven=-1), POD, "latka"); masle(p, "telo", (0, -.072, .708), STU, .042)
    for s in (1, -1): # dva páry cípů
        for a0, a1, L, off in ((2, 64, .085, .0), (52, 112, .245, .008)):
            def fn(u, v): w = 1-v; a = np.radians(180-s*(a0+(a1-a0)*u)); r = .098+off+.105*w**1.2+.012*np.sin(w*7+s); z = .47-(.47-L)*w*(1-.62*np.abs(2*u-1.)**1.5); return np.stack([r*np.sin(a), .005-r*np.cos(a)*(1+.15*w), z], 1)
            p.dej("telo", plocha(fn, 9, 9, tl=.012, ven=-s), FR, "latka"); p.dej("telo", plocha(lambda u, v: fn(u*.92+.04, v*.95+.045)*[.93, .93, 1], 7, 7, tl=0, ven=s), POD, "latka")
    p.dej("telo", sit(un(.02, ell((0, 0, .435), (.080, .070, .045)), obe(0, ell((.052, 0, .425), (.040, .044, .036)))), (-.12, -.1, .36), (.12, .1, .5), .0165), KA, "latka")
    for s, n in STR:
        R0, L0, W = v3((s*.105, .01, .665)), v3((s*.200, .02, .505)), v3((s*.245, -.025, .365)); p.dej("ruka_"+n, sit(un(.01, kap(R0, L0, .032, .025), ell(R0+[s*.004, 0, .008], (.040, .042, .040))), *ob(s, (.04, -.06, .45), (.26, .08, .74)), .0145), FR, "latka"); p.dej("predlokti_"+n, sit(kap(L0, W, .027, .034), *ob(s, (.14, -.09, .30), (.30, .07, .56)), .0145), FR, "latka")
        d = norm(W-L0); p.dej("predlokti_"+n, rot_t(hl_prof([(.018, -.012), (.036, -.013), (.042, .002), (.036, .014), (.018, .015)], 2), 12, W+d*.024, (18, -s*18, 0)), RU, "latka"); h0 = W+d*.062; G = [ell(h0, (.026, .034, .032))] # dlouhé prsty
        for i in range(4): y = -.028+.019*i; G += [cara([h0+[s*.004, y, -.015], h0+[s*.016, y*1.35-.012, -.075], h0+[s*.000, y*1.5-.026, -.128+abs(i-1.4)*.010]], [.0125, .0110, .0065], .006)]
        G += [cara([h0+[-s*.010, -.026, 0], h0+[-s*.034, -.060, -.022], h0+[-s*.036, -.088, -.055]], [.012, .011, .0065], .006)]; p.dej("predlokti_"+n, sit(un(.008, *G), *ob(s, (.17, -.16, .12), (.34, .06, .36)), .0098, .5), RU if 0 else ku)
        x = s*.055; p.dej("noha_"+n, sit(cara([(x, 0, .43), (x*1.15, -.004, .25), (x*1.12, .004, .085)], [.042, .027, .023], .02), *ob(s, (.0, -.06, .03), (.13, .07, .50)), .0155), KA, "latka"); L = un(.02, ell((x*1.15, -.040, .034), (.040, .078, .036)), kap((x*1.12, .004, .05), (x*1.12, .004, .095), .030, .032), cara([(x*1.15, -.085, .032), (x*1.2, -.150, .030), (x*1.2, -.185, .062), (x*1.2, -.170, .092)], [.030, .020, .012, .008], .015)); p.dej("noha_"+n, sit(nad_zemi(.006, L), *ob(s, (.0, -.23, -.01), (.13, .06, .15)), .0145), BO)
        p.dej("noha_"+n, elip((x*1.2, -.166, .098), .014, sub=1), mal("#f2c14e", sum_=0))
    p.zvetsi(("hlava", "klobouk", "oko_l", "oko_p", "usta"), (0, 0, .745), 1.13); p.hotovo(strop=25000)
def kankal(): _kankal(False)
def kankal_barevny(): _kankal(True)
if __name__ == "__main__": bezi({f.__name__: f for f in (brcal, skvarek, rampouch, kankal, kankal_barevny)})
