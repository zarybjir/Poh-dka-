"""Hrdinové a jejich věci: matysek, anicka, stetec."""
from postavy_lib import *
PLET = "#f6c9a4"; PLET_S = "#dd9a78"; LICE = "#ee7f73"
H = v3((0, 0, .765))
def hlava_f(): return un(.07, ell((0, .008, .785), (.192, .178, .168)), ell((0, -.018, .695), (.17, .148, .112)))
def bod(f, az, el, h=0., st=H):
    """Bod nad povrchem hlavy: az 0 = vpředu, 90 = levá strana, el = výška ve stupních."""
    a, e = math.radians(az), math.radians(el); d = v3((math.sin(a)*math.cos(e), -math.cos(a)*math.cos(e), math.sin(e))); return paprsek(f, (st+d*1.)[None], -d[None], 1.)[0]+d*h
def drat(f, *b, st=H): return [bod(f, *q, st=st) for q in b]
def ruka_sit(c, s=1., x=1, smer=0):
    """Palčatá dlaň: čtyři oblé prsty mírně pokrčené a palec dopředu. c = zápěstí, x = strana."""
    c = v3(c); q = lambda *a: c+v3((a[0]*x, a[1], a[2]))*s
    F = [ell(q(.004, -.004, -.035), v3((.032, .036, .036))*s)]
    F += [kap(q(.006, -.030+i*.021, -.050), q(-.004, -.036+i*.024, -.082+abs(i-1.3)*.006), .0135*s, .0125*s) for i in range(4)]
    F += [kap(q(-.004, -.030, -.024), q(-.018, -.055, -.048), .0145*s, .013*s)]
    r = .11*s; return sit(un(.010*s, *F), c-[r*.7, r*.75, r*1.05], c+[r*.7, r*.75, r*.25], .0125*s)
def bota(x, s=1., vys=.105, dl=.075, c="#8a4b2a", podr="#4a2a20", lem="#d9a05c", uzel="noha_l", p=None):
    """Oblá bota s podrážkou, lemem a tkaničkou."""
    f = un(.035, ell((x, -.035, .045), (.052, dl, .046)), ell((x, -.075, .043), (.05, .05, .042)), kap((x, .005, .05), (x, .005, vys), .046, .05)); f2 = pru(.012, f, rov((0, 0, .022), (0, 0, -1)))
    p.dej(uzel, sit(f2, (x-.08, -.15, .0), (x+.08, .08, vys+.05), .0150), mal(c, spod=None, z=(0, .12), skvrny=[((x, -.11, .075), .05, "#c98350", .55)]))
    g = pru(.008, nafoukni(f, .008), rov((0, 0, .028), (0, 0, 1)), rov((0, 0, .002), (0, 0, -1)))
    p.dej(uzel, sit(g, (x-.08, -.15, -.01), (x+.08, .08, .045), .0155), mal(podr, sum_=0))
    p.dej(uzel, hadice([(x+.052*math.sin(a), .005-.052*math.cos(a), vys+.012) for a in np.linspace(0, 2*math.pi, 15)], .016, 6, 1, False, konec=False), mal(lem, sum_=0), "latka")
    for k, z in ((0, .083), (1, .062)):
        p.dej(uzel, obly_pas(f, [(-.026, z+.004), (0, z-.004+.006*k), (.026, z+.004)], .0055, .002, (0, -.6, .6), 5, .3, 1, 3, (x, 0, -.012)), mal("#f3dfb4", sum_=0))
def oblicej(p, f, duh, vlasy, usmev="otevreny", obo_r=.0135, pihy=False, rx=.054, r=.066, ex=.080, ez=.772, nos=PLET, lice=True, **ok):
    ok = dict(sklon=7, velikost=.77) | ok
    for s, n in ((1, "l"), (-1, "p")):
        c = paprsek(f, A([[s*ex, -1, ez]]), A([[0, 1., 0]]))[0]; p.uzel("oko_"+n, c, "hlava")
        oko(p, "oko_"+n, c+[0, .010, 0], r, duh, rx, (-.05*s, -.04), (s*.30, -1, .16), .38, **ok)
        p.dej("hlava", obly_pas(f, [(s*(ex-.046), ez+.076), (s*(ex-.004), ez+.089), (s*(ex+.038), ez+.071)], [.006, obo_r, obo_r, .004], .004, (0, -1, .1), 6), mal(vlasy, sum_=0), stin=.3)
    p.dej("hlava", elip((0, bod(f, 0, -16)[1]-.004, .720), (.025, .023, .021), sub=2), mal(nos, "#e2856e", z=(.69, .745), sum_=0), stin=.4)
    ust(p, f, usmev)
    if pihy:
        for s in (1, -1):
            for x, z in ((.075, .690), (.100, .700), (.092, .678)): p.dej("hlava", nalep(f, kruh(s*x, z, .0055, n=8), .003, 1), ploch("#c9764e"), stin=0)
def ust(p, f, typ="otevreny", z=.672, s=1., uz="hlava", zuby=True, sx=1., linka="#5c2430", dno="#6b1f2e", off=1., stred=None):
    """Pusa na povrchu f: otevreny (úsměv se zuby a jazykem), usmev (linka), smutny. z = výška, s = velikost, sx = šířka navíc."""
    O = lambda *q: A(q)*[s*sx, s]+[0, z]; k = {"stred": stred}; o = off*max(s, .8)
    if typ == "otevreny":
        hor = [(x, .012+.010*(abs(x)/.045)**2) for x in np.linspace(.045, -.045, 9)]; dol = [(.045*math.cos(a), .02+.052*math.sin(a)) for a in np.linspace(math.pi, 2*math.pi, 11)[1:-1]]
        p.dej(uz, nalep(f, O(*(hor+dol)), .002*o, 3, **k), ploch(dno), "hladka.ciste", 0)
        p.dej(uz, nalep(f, O(*[(.026*math.cos(a), -.019+.013*math.sin(a)+(.004 if math.sin(a) > 0 else 0)) for a in np.linspace(0, 2*math.pi, 12, False)]), .0045*o, 1, **k), ploch("#ef7d7f"), "hladka.ciste", 0)
        if zuby:
            zu = [(x*.86, .015+.010*(abs(x)/.045)**2) for x in np.linspace(.045, -.045, 9)]+[(x*.80, -.007+.009*(abs(x)/.045)**2) for x in np.linspace(-.045, .045, 9)]
            if zuby is True: p.dej(uz, nalep(f, O(*zu), .0045*o, 2, **k), ploch("#fffaf0"), "hladka.ciste", 0)
            else:
                for x, w, h in zuby: p.dej(uz, nalep(f, O(*[(x-w, .016+.009*(abs(x)/.045)**2), (x+w, .016+.009*(abs(x)/.045)**2), (x+w*.85, .014-h*.7), (x+w*.35, .013-h), (x-w*.35, .013-h), (x-w*.85, .014-h*.7)]), .0055*o, 1, **k), ploch("#fffaf0"), "hladka.ciste", 0)
        p.dej(uz, obly_pas(f, O((.054, .029), (.046, .021), (.02, .0125), (0, .0115), (-.02, .0125), (-.046, .021), (-.054, .029)), [q*s for q in (.002, .0052, .0052, .0052, .002)], .004*o, seg=5, n=2, **k), ploch(linka), "hladka.ciste", 0)
    else:
        q = 1 if typ == "usmev" else -1
        p.dej(uz, obly_pas(f, O((.045, .012*q), (.028, -.004*q), (0, -.011*q), (-.028, -.004*q), (-.045, .012*q)), [q*s for q in (.003, .006, .007, .006, .003)], .002*o, seg=5, n=3, **k), ploch(linka), "hladka.ciste", 0)
def hlava_dej(p, f, usi=True, barva=PLET, spod=PLET_S):
    p.dej("hlava", sit(f, (-.22, -.21, .56), (.22, .21, .98), .0175, .34), mal(barva, spod, z=(.57, .80), sum_=.02, skvrny=[((s*.115, -.14, .688), (.052, .09, .040), LICE, .8) for s in (1, -1)]), stin=.6)
    if usi:
        for s in (1, -1):
            e = roz(.012, ell((s*.192, .012, .728), (.022, .036, .044), (0, 0, s*18)), ell((s*.214, -.012, .73), (.016, .022, .028)))
            p.dej("hlava", sit(e, (min(s*.15, s*.24), -.05, .66), (max(s*.15, s*.24), .07, .80), .0125), mal(barva, spod, sum_=0, skvrny=[((s*.205, -.01, .728), .03, "#e8836f", .8)]))
def koren(p, telo=.26, krk=.585, rx=.112, rz=.525, lok=.11, kyc=(.066, .245)):
    p.uzel("telo", (0, 0, telo)); p.uzel("hlava", (0, .01, krk), "telo"); p.uzel("klobouk", (0, .01, .965), "hlava")
    for s, n in ((1, "l"), (-1, "p")):
        p.uzel("ruka_"+n, (s*rx, .005, rz), "telo"); p.uzel("predlokti_"+n, (s*(rx+.043), .005, rz-lok), "ruka_"+n); p.uzel("noha_"+n, (s*kyc[0], 0, kyc[1]))
    p.uzel("dlan_p", (-(rx+.066), -.02, rz-lok-.145), "predlokti_p")

def matysek():
    p = Postava(); koren(p); f = hlava_f(); hlava_dej(p, f); VL = "#7a4526"; oblicej(p, f, "#7a4a22", "#5c321c", ocasek=False, rasa=.8)
    # --- vlasy
    vl = mal(VL, "#4f2a1a", "#a9683a", z=(.68, 1.0), sum_=.12, fr=14)
    cap = pru(.02, nafoukni(f, .016), lambda P: -un(.03, ell((0, -.20, .705), (.215, .195, .205)), obe(0, ell((.19, -.03, .67), (.07, .10, .115))))(P), rov((0, 0, .635), (0, .25, -1)))
    p.dej("hlava", sit(cap, (-.23, -.21, .60), (.23, .22, .99), .021, .36), vl)
    pr = lambda *b, w=.045, uz="hlava", **k: p.dej(uz, pramen(drat(f, *b), w, od=H, **k), vl, stin=.7)
    for i, a in enumerate(range(105, 260, 22)): pr((a, 30, .010), (a+4, 0, .026), (a+(6 if i % 2 else -6), -34-4*(i % 2), .030), w=.047)
    for i, a in enumerate(range(95, 280, 26)): pr((a+5, 72, .012), (a, 40, .034), (a+(8 if i % 2 else -8), 8, .040), w=.050)
    for s in (1, -1): pr((s*70, 50, .014), (s*80, 20, .026), (s*74, -16, .022), w=.034); pr((s*88, 55, .014), (s*98, 20, .030), (s*104, -14, .034), w=.042)
    pr((-60, 70, .012), (-24, 62, .034), (24, 46, .044), (50, 32, .036), w=.050); pr((-95, 66, .012), (-52, 58, .034), (-10, 47, .044), (12, 40, .036), w=.046); pr((-105, 52, .012), (-72, 46, .030), (-44, 39, .034), (-26, 34, .028), w=.040)
    pr((20, 74, .014), (45, 56, .034), (64, 38, .034), (72, 24, .030), w=.044)
    p.dej("hlava", elip((0, .008, .952), (.105, .100, .036), sub=2), vl, stin=0)
    p.uzel("cupryna", (0, .01, .95), "hlava"); pc = lambda pts, w: p.dej("cupryna", pramen([H+v3(q) for q in pts], w, .6, smer=[pts[-1][0]-pts[0][0], pts[-1][1]-pts[0][1], .02], n=3), vl, stin=.5)
    pc([(-.03, .0, .17), (-.035, -.02, .215), (-.005, -.045, .255), (.05, -.06, .275)], .046); pc([(.03, .03, .17), (.03, .03, .215), (.06, .025, .250), (.115, .015, .262)], .042); pc([(-.03, .05, .17), (-.045, .05, .215), (-.08, .045, .245), (-.125, .03, .250)], .042)
    pc([(.0, .08, .165), (.0, .09, .21), (-.015, .12, .238), (-.03, .165, .240)], .044); pc([(-.01, .02, .18), (-.01, .02, .23), (-.015, .035, .27), (-.045, .05, .305)], .044)
    # --- trup
    tr = un(.05, ell((0, .003, .335), (.118, .098, .10)), ell((0, 0, .445), (.104, .084, .115)), kap((0, .005, .5), (0, .01, .60), .055, .05))
    kos = mal("#f7f0e2", "#c9bfd2", z=(.28, .55)); p.dej("telo", sit(tr, (-.16, -.14, .22), (.16, .14, .65), .021), kos, "latka")
    ka = un(.03, ell((0, .003, .285), (.128, .108, .075)), obe(.02, ell((.066, 0, .25), (.066, .072, .06)))); KA = mal("#3f6fb0", "#2c4a86", z=(.10, .34)); p.dej("telo", sit(ka, (-.15, -.13, .17), (.15, .13, .37), .0215), KA, "latka")
    ve = mal("#c8372f", "#8c2333", "#e25a42", z=(.30, .54)); okr = lambda v: 24+16*hlad(.55, 1, v)+10*hlad(.25, 0, v)
    p.dej("telo", plat(tr, (0, 0), okr, lambda v: 360-okr(v), lambda t: .305-.012*np.cos(np.radians(t)), .548, lambda t, v: .013+.012*hlad(.25, 0, v), .015, 24, 7), ve, "latka")
    LE = mal("#f2c14e", "#d8963a", sum_=0); vo = lambda t, v: .017+.012*hlad(.25, 0, v)
    p.dej("telo", plat(tr, (0, 0), lambda v: okr(v)-1.5, lambda v: okr(v)+5, .292, .548, vo, .018, 3, 9), LE, "latka"); p.dej("telo", plat(tr, (0, 0), lambda v: 355-okr(v), lambda v: 361.5-okr(v), .292, .548, vo, .018, 3, 9), LE, "latka")
    for z in (.44, .385): p.dej("telo", nalep(tr, kruh(.0, z, .0125, n=12), .009, 2, hloub=.01), mal("#d8a64a", sum_=0))
    p.dej("telo", plat(tr, (0, .003), 0, 360, .287, .325, .017, .012, 26, 3), mal("#6b3d24", sum_=0)); p.dej("telo", kvader((0, -.119, .306), (.05, .016, .044), .008), mal("#f0c04a", sum_=0)); p.dej("telo", kvader((0, -.127, .306), (.024, .006, .020), .003, 1), mal("#6b3d24", sum_=0))
    for s in (1, -1): S = plat(tr, (0, 0), 6, 74, lambda t: .488+.032*hlad(20, 74, t)+.022*hlad(18, 6, t), .552, .028, .014, 8, 5); p.dej("telo", S if s > 0 else S.zrc(), kos, "latka")
    # --- šála
    SA = "#f4bd3a"; pruh = lambda P, N, C: np.where((np.sin(np.arctan2(P[:, 0], -P[:, 1])*7) > .55)[:, None], C*A([.93, .55, .35]), C)
    sa = un(.02, tor((0, .006, .568), .082, .034), tor((0, .0, .556), .092, .026)); p.dej("telo", sit(sa, (-.15, -.15, .50), (.15, .15, .62), .0165), mal(SA, "#d98a2a", fn=pruh), "latka")
    def konec(x0, dx, L, y0):
        def fn(u, v): t = 1-v; return np.stack([x0+dx*t+(u-.5)*(.052+.018*t), y0-.012*np.sin(t*3.1)+.004*np.cos(u*3.1), .565-L*t], 1)
        sp = lambda P, N, C: np.where((abs((.565-P[:, 2])/L-.80) < .07)[:, None] | (abs((.565-P[:, 2])/L-.60) < .06)[:, None], C*A([.93, .55, .35]), C)
        S = plocha(fn, 5, 11, tl=.018); p.dej("telo", S, mal(SA, sum_=.03, fn=sp), "latka")
        for i in range(4): b = fn(A([.12+.253*i]), A([0.]))[0]; p.dej("telo", hadice([b+[0, .008, .006], b+[.002*(i-1.5), .006, -.024]], [.008, .006], 5, 1, False), mal(SA, sum_=0), "latka")
    konec(.052, .022, .150, -.122); konec(.030, -.012, .105, -.118); p.dej("telo", elip((.044, -.112, .558), (.032, .026, .030), sub=2), mal(SA, "#d98a2a"), "latka")
    # --- ruce
    for s, n in ((1, "l"), (-1, "p")):
        R0 = v3((s*.112, .005, .525)); L0 = v3((s*.155, .005, .415)); W = v3((s*.176, -.004, .325))
        p.dej("ruka_"+n, sit(un(.02, kap(R0, L0, .046, .043), ell(L0+[0, 0, .0], .044)), (min(s*.05, s*.22), -.07, .35), (max(s*.05, s*.22), .08, .59), .0175), kos, "latka")
        p.dej("predlokti_"+n, sit(un(.02, ell(L0, .0465), kap(L0, W+[0, 0, .012], .0455, .044)), (min(s*.09, s*.24), -.07, .27), (max(s*.09, s*.24), .08, .47), .0175), kos, "latka")
        p.dej("predlokti_"+n, rot_t(hl_prof([(.026, -.010), (.043, -.012), (.047, .002), (.045, .016), (.03, .018)], 3), 14, W, (0, -s*12, 0)), mal("#fffaf0", "#d6cbd8", sum_=0), "latka")
        p.dej("predlokti_"+n, ruka_sit(W+[0, 0, -.004], 1.28, s), mal(PLET, PLET_S, sum_=0))
    # --- nohy
    for s, n in ((1, "l"), (-1, "p")):
        x = s*.066; p.dej("noha_"+n, sit(un(.02, ell((x, 0, .245), (.064, .070, .062)), kap((x, 0, .23), (x, 0, .125), .060, .057)), (x-.09, -.09, .06), (x+.09, .09, .32), .0195), KA, "latka")
        p.dej("noha_"+n, hadice([(x+.055*math.sin(a), -.055*math.cos(a), .128) for a in np.linspace(0, 2*math.pi, 15)], .015, 6, 1, False, konec=False), mal("#6b98d4", sum_=0), "latka"); bota(x, p=p, uzel="noha_"+n)
        if s > 0:
            g = kap((x, 0, .23), (x, 0, .125), .060, .057); p.dej("noha_l", nalep(g, kruh(.012, .192, .028, .026, 16, 8, 5), .004, 2, stred=(x, 0, 0), hloub=.01), mal("#e8a23c", sum_=0), "latka")
            for a in range(0, 360, 60): q = math.radians(a+30); p.dej("noha_l", nalep(g, kruh(.012+.023*math.cos(q), .192+.022*math.sin(q), .006, .0022, 6, a+30), .0075, 1, stred=(x, 0, 0)), ploch("#7a3d20"), stin=0)
    p.hotovo()
def sukne(z0, z1, r0, r1, vln=8, amp=.10, pry=.92, tl=.012, nu=40, nv=6, prohyb=.75, osa=(0, 0)):
    """Zvonová sukně od pasu (z1, r1) k lemu (z0, r0) s vlnami. Vrací síť a její funkci pro nálepky."""
    def rr(a, z): t = np.clip((z1-z)/(z1-z0), 0, 1.1); return (r1+(r0-r1)*t**prohyb)*(1+amp*t*t*np.cos(a*vln))
    def fn(u, v): a = u*2*np.pi; z = z0+(z1-z0)*v; r = rr(a, z); return np.stack([osa[0]+r*np.sin(a), osa[1]-r*pry*np.cos(a), z], 1)
    f = lambda P: (np.hypot(P[:, 0]-osa[0], (P[:, 1]-osa[1])/pry)-rr(np.arctan2(P[:, 0]-osa[0], -(P[:, 1]-osa[1])/pry), P[:, 2]))*.6
    return plocha(fn, nu, nv, True, tl), f
def cop(p, uz, x, c, ob, ma="#38b5ad", n=5, r=.036, drah=None):
    """Pletený cop z překřížených pramenů s mašlí."""
    D = krivka(drah or [(x*.182, .035, .715), (x*.235, .02, .655), (x*.250, -.005, .575), (x*.262, -.015, .50)], 5); m = np.linspace(0, len(D)-1, n+1).astype(int)
    for i in range(n):
        a, b = D[m[i]], D[m[i+1]]; t = norm(b-a); q = norm(np.cross(t, [0, -1, 0])); k = r*(1-.07*i); c0 = (a+b)/2
        for w in (1, -1):
            o = c0+q*w*k*.42+v3((0, -.006*w, 0)); ang = 32*w; sm = t*math.cos(math.radians(ang))-q*math.sin(math.radians(ang)); L = np.linalg.norm(b-a)*.62
            p.dej(uz, hadice([o-sm*L, o, o+sm*L], [k*.35, k*.74, k*.30], 7, 2), c, stin=.8)
    e = D[-1]; t = norm(D[-1]-D[-4]); masle(p, uz, e, ma, .034)
    for w in (-1, 0, 1): p.dej(uz, pramen([e, e+t*.03+v3((w*.014, 0, 0)), e+t*.075+v3((w*.030, -.004*w, .006*abs(w)))], .021, .7, e+[0, .3, 0]), c)
def masle(p, uz, c, b, r=.04, rot=0, konce=False):
    c = v3(c); 
    for w in (1, -1):
        S = elip((w*r*.72, 0, 0), (r*.70, r*.30, r*.50), (0, -w*14, 0), 2); p.dej(uz, S.ohni(lambda V: V*np.stack([np.ones(len(V)), np.ones(len(V)), .45+.75*np.clip(abs(V[:, 0])/r, 0, 1)], 1)).pos(c, (0, 0, rot)), mal(b, sum_=0), "latka")
        if konce: p.dej(uz, hadice([c, c+rotm((0, 0, rot)) @ v3((w*r*.5, 0, -r*.9)), c+rotm((0, 0, rot)) @ v3((w*r*.8, 0, -r*2))], [r*.18, r*.30, r*.34], 6, 3, splost=.35, nor=rotm((0, 0, rot)) @ v3((0, 1, 0))), mal(b, sum_=0), "latka")
    p.dej(uz, elip(c, (r*.26, r*.34, r*.28), sub=1), mal(b, sum_=0), "latka")

def anicka():
    p = Postava(); koren(p); f = hlava_f(); hlava_dej(p, f); vl = mal("#d9622a", "#a83c1e", "#f08a3e", z=(.60, .98), sum_=.12, fr=14); oblicej(p, f, "#3f8f4a", "#a5451f", pihy=True, rasa=1.05, obo_r=.0105)
    cap = pru(.02, nafoukni(f, .016), lambda P: -un(.03, ell((0, -.20, .705), (.200, .195, .200)), obe(0, ell((.19, -.03, .67), (.07, .10, .115))))(P), rov((0, 0, .650), (0, .35, -1)))
    p.dej("hlava", sit(cap, (-.23, -.21, .60), (.23, .22, .99), .021, .36), vl)
    pr = lambda *b, w=.045, uz="hlava", **k: p.dej(uz, pramen(drat(f, *b), w, od=H, **k), vl, stin=.7)
    for s in (1, -1):
        for k, (a, e) in enumerate(((22, 41), (48, 27), (70, 8))): pr((s*3, 74-10*k, .012), (s*(a*.5), 58-8*k, .034), (s*a, e+9, .036), (s*(a+16), e-10, .026), w=.047-.003*k)
        for a, e0 in ((92, 0), (112, -14), (134, -18), (157, -20)): pr((s*a+s*12, 76, .010), (s*a, 42, .028), (s*(a-3), 12, .034), (s*(a-10), e0-8, .020), w=.050)
        pr((s*172, 72, .010), (s*170, 30, .030), (s*158, -8, .030), (s*140, -26, .022), w=.052)
        pr((s*72, 20, .012), (s*78, 0, .020), (s*72, -24, .016), w=.020)
        p.uzel("cop_"+("l" if s > 0 else "p"), (s*.182, .035, .715), "hlava"); cop(p, "cop_"+("l" if s > 0 else "p"), s, mal("#d9622a", "#b8461f", "#ee8238", z=(.40, .74), sum_=.12, fr=14), None)
    p.uzel("cupryna", (0, .01, .95), "hlava"); masle(p, "cupryna", bod(f, 20, 74, .055)+v3((0, -.012, .0)), "#38b5ad", .062)
    # --- šaty
    T = "#2fa8a4"; TS = mal(T, "#1d7487", "#4cc4b6", z=(.17, .55)); TR = mal(T, "#23858f", "#46bfb2", z=(.33, .56), fn=lambda P, N, C: np.where(((P[:, 2] > .545) & (np.hypot(P[:, 0], P[:, 1]) < .068))[:, None], L3("#e3a583"), C)); bi = mal("#fbf5ea", "#d9cfdd")
    tr = un(.05, ell((0, .003, .35), (.108, .09, .08)), ell((0, 0, .445), (.102, .082, .115)), kap((0, .005, .5), (0, .01, .60), .052, .05)); p.dej("telo", sit(tr, (-.16, -.14, .26), (.16, .14, .65), .021), TR, "latka")
    S, sf = sukne(.175, .385, .205, .098); p.dej("telo", S, TS, "latka"); S2, _ = sukne(.163, .30, .196, .11, tl=.01, nv=3); p.dej("telo", S2, bi, "latka")
    rng = np.random.default_rng(3)
    for r, z in enumerate((.205, .245, .290)):
        for i in range(9):
            a = (i+.5*(r % 2))*40+20
            if min(a, 360-a) < 48: continue
            q = math.radians(a); p.dej("telo", nalep(sf, kruh(0, 0, .0135-.0015*r, n=10), .003, 1, (math.sin(q), -math.cos(q), .15), (0, 0, z)), ploch("#fdf6e6"), "latka", 0)
    ze = lambda t: .195+.055*(abs(t)/44)**3.; p.dej("telo", plat(sf, (0, 0), -46, 46, ze, .385, .013, .012, 14, 7), bi, "latka")
    p.dej("telo", hadice([paprsek(sf, A([[math.sin(math.radians(t)), -math.cos(math.radians(t)), ze(t)]]), A([[-math.sin(math.radians(t)), math.cos(math.radians(t)), 0]]))[0]*[1.075, 1.075, 1]+[0, 0, .004*(-1)**i] for i, t in enumerate(np.linspace(-46, 46, 21))], .0085, 5, 1, False), mal("#ffffff", "#cfd9e6"), "latka")
    p.dej("telo", nalep(sf, [(q[0]*.030, q[1]*.028+.0) for q in [(0, -1), (.62, -.35), (1, .25), (.75, .75), (.3, .75), (0, .42), (-.3, .75), (-.75, .75), (-1, .25), (-.62, -.35)]], .018, 2, stred=(0, 0, .285), hloub=.004), mal("#e2574c", sum_=0), "latka")
    p.dej("telo", plat(un(0, tr, sf), (0, 0), 0, 360, .365, .398, .013, .012, 28, 3), mal("#fff8ee", "#d9cfdd"), "latka"); masle(p, "telo", (0, .125, .385), "#fbf5ea", .058, 0, True)
    for s in (1, -1): S = plat(tr, (0, 0), 3, 179.5, lambda t: .490+.022*abs(np.cos(np.radians(t*2.0-10))), lambda t: .548+.014*np.clip((t-80)/60, 0, 1), .020, .013, 20, 5); p.dej("telo", S if s > 0 else S.zrc(), bi, "latka")
    masle(p, "telo", (0, -.103, .520), "#e2574c", .034); 
    for z in (.465, .425): p.dej("telo", nalep(tr, kruh(0, z, .0105, n=10), .006, 1, hloub=.01), mal("#ffe9b8", sum_=0))
    # --- ruce
    for s, n in ((1, "l"), (-1, "p")):
        R0 = v3((s*.110, .005, .525)); L0 = v3((s*.155, .005, .415)); W = v3((s*.176, -.004, .325)); lo = lambda a, z: (min(s*a, s*.24), -.08, z); hi = lambda a, z: (max(s*a, s*.24), .09, z)
        p.dej("ruka_"+n, sit(ell(R0+[s*.012, 0, -.012], (.056, .058, .060), (0, s*-22, 0)), lo(.04, .42), hi(.04, .60), .0175), TR, "latka")
        p.dej("ruka_"+n, sit(kap(R0, L0, .036, .034), lo(.04, .36), hi(.04, .58), .016), mal(PLET, PLET_S, sum_=0)); p.dej("ruka_"+n, rot_t(hl_prof([(.030, -.012), (.045, -.010), (.047, .004), (.034, .012)], 2), 14, (s*.139, .005, .462), (0, -s*22, 0)), bi, "latka")
        p.dej("predlokti_"+n, sit(un(.02, ell(L0, .0365), kap(L0, W, .036, .033)), lo(.09, .27), hi(.09, .47), .016), mal(PLET, PLET_S, sum_=0)); p.dej("predlokti_"+n, ruka_sit(W+[0, 0, .004], 1.22, s), mal(PLET, PLET_S, sum_=0))
        # --- nohy: pruhované punčochy a botky
        x = s*.060; pun = lambda P, N, C: np.where((np.sin(P[:, 2]*165) > .1)[:, None], C, L3("#e8685a")*(.8+.2*np.clip(P[:, 2:]*4, 0, 1)))
        p.dej("noha_"+n, rot_t([(.04, .10)]+[(.049, z) for z in np.linspace(.105, .235, 15)]+[(.045, .26), (.02, .275), (0, .28)], 14, (x, 0, 0)), mal("#fbf3e6", "#d9cfdd", fn=pun), "latka"); bota(x, p=p, uzel="noha_"+n, c="#a8412f", lem="#f3dfb4", vys=.095)
    p.hotovo()

def stetec():
    """Kouzelný štětec: počátek v úchopu, délka 0,75 m (0,20 pod úchopem)."""
    p = Postava(); p.uzel("barva", (0, 0, .385)); D = mal("#c98242", "#8a4a26", "#e0a35c", z=(-.2, .33), sum_=.12)
    p.dej("koren", rot_t(hl_prof([(0, -.200), (.016, -.197), (.026, -.17), (.024, -.13), (.015, -.09), (.0175, -.02), (.020, .05), (.0175, .14), (.022, .23), (.028, .29), (.026, .31)], 4), 14), D, "drevo")
    p.dej("koren", rot_t(hl_prof([(.018, .278), (.034, .284), (.0385, .298), (.034, .310), (.036, .33), (.040, .372), (.046, .384), (.046, .397), (.034, .404)], 3), 18), mal("#f2c14e", "#b87a26", "#ffe08a", sum_=.05), "kov")
    p.dej("koren", spoj(*[elip((.0375*math.cos(a), .0375*math.sin(a), .345), .008, sub=1) for a in np.linspace(0, 2*np.pi, 7)[:-1]]), mal("#e2574c", sum_=0))
    p.dej("koren", elip((0, 0, -.193), (.022, .022, .020), sub=2), mal("#e2574c", "#9c2c3a")); 
    C = [(.023*math.sin(t*3.3), .023*math.cos(t*3.3), -.055+.105*t) for t in np.linspace(0, 1, 22)]; p.dej("koren", hadice([(q[0]*.95, q[1]*.95, q[2]) for q in C], .0055, 5, 1, False), mal("#2fa8a4", sum_=0), "latka")
    vl = mal("#ffffff", "#d8d2dc", "#ffffff", sum_=.06, fr=30); K = v3((0, 0, .385))
    p.dej("barva", rot_t(hl_prof([(.034, .388), (.050, .42), (.054, .455), (.040, .50), (.012, .535)], 4), 14), vl)
    for k, (n, r0, r1, z1, w) in enumerate(((9, .030, .046, .505, .026), (6, .022, .026, .535, .024), (1, 0, 0, .555, .020))):
        for i in range(n): a = 2*math.pi*(i+.5*k)/n; c, s = math.cos(a), math.sin(a); p.dej("barva", pramen([(r0*c, r0*s, .39), (r1*1.12*c, r1*1.12*s, .44), (r1*.8*c-.004*s, r1*.8*s+.004*c, .485+.01*k), (r1*.30*c+.010, r1*.30*s, z1)], w, .6, smer=(c+1e-3, s, 0), profil=(.8, 1, 1, .8, .45, .03)), vl)
    p.hotovo()
if __name__ == "__main__": bezi({"matysek": matysek, "anicka": anicka, "stetec": stetec})
