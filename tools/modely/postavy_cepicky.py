"""Čepičky do šatny. Počátek = uzel `klobouk` hrdinů (temeno hlavy). Hra při nasazení schová uzel `cupryna`."""
from postavy_lib import *
from postavy import masle
T0 = v3((0, -.002, -.180)); VL = ell(T0, (.244, .232, .222)) # obal vlasů hrdiny v souřadnicích čepičky
G = lambda: mal("#f2c14e", "#a9762a", "#ffe89a", sum_=.05)
def krouzek(z, r, off=.0, n=33, vl=lambda a: 0, pry=.955): # body kolem vlasů ve výšce z
    a = np.linspace(0, 2*np.pi, n); d = np.stack([np.sin(a), -np.cos(a), 0*a], 1); Z = z+np.array([vl(q) for q in a]); Z[-1] = Z[0]; P = paprsek(VL, np.stack([0*a, 0*a, Z], 1)+d, -d, 1.); P = P+d*off; P[-1] = P[0]; return P
def C(): p = Postava(); return p
def kopule_f(off, z0): return pru(.012, nafoukni(VL, off), rov((0, 0, z0), (0, 0, -1)))
def zaklon(p, st, dz=0., bod=(0, .10, -.10)):
    """Posadí klobouk do týla, aby z herní kamery (shora) nezakrýval oči."""
    a = math.radians(-st); M = A([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); b = v3(bod); p.d["koren"] = [(Sit((S.V-b) @ M.T+b+[0, 0, dz], S.F), *z) for S, *z in p.d["koren"]]
def hot(p, **k): p.hotovo(**({"dosah": .08} | k))

def cep_papirova():
    p = C(); PA = mal("#f6f1e4", "#c9c0cc", "#ffffff", sum_=.03)
    def fn(u, v, off=0., k=1.):
        a = 2*np.pi*u; x = np.sin(a); X = .285*np.sign(x)*np.abs(x)**.9*(1+.10*(1-v)); s = np.abs(X)/.30; zt = .205-.20*s**1.0; y = -(.232+off)*np.cos(a)*np.sqrt(np.clip(1-.35*x*x, 0, 1)); z0 = -.105+.075*s**2
        return np.stack([X*(1-.10*v), y*(1-v*.985)**.85, z0+(zt-z0)*v*k], 1)
    p.dej("koren", plocha(fn, 36, 8, True, .010), PA, "papir", hrana=40)
    def lem(u, v): P = fn(u, v*.30, .016); P[:, 2] += .045*(np.abs(P[:, 0])/.3)**2.5-.004; return P*[1.03, 1.02, 1]
    p.dej("koren", plocha(lem, 36, 5, True, .008), mal("#ffffff", "#d8d0dc", sum_=.03), "papir", hrana=40)
    for s in (0, .5): # řádky písma jako z knihy
        for r, (v, w) in enumerate(((.46, .13), (.54, .115), (.62, .09), (.70, .06))):
            for q in (-1, 1): u = np.linspace(.004, w*.62, 6)*q+s; p.dej("koren", hadice(fn(u % 1.0, 0*u+v)+A([0, -.004 if s == 0 else .004, .001]), .0035, 4, 1, False), ploch("#7a6f86"), stin=0)
    p.dej("koren", elip(lem(A([.95]), A([.55]))[0], (.030, .009, .026), (0, 20, 0), 2), ploch("#4a3b86"), stin=0); p.dej("koren", elip(lem(A([.982]), A([.35]))[0], (.010, .007, .010), sub=1), ploch("#4a3b86"), stin=0); zaklon(p, 7); hot(p)
def cep_koruna():
    p = C(); p.dej("koren", plat(VL, (0, 0), 0, 360, -.095, -.045, .012, .022, 40, 4), G(), "kov"); p.dej("koren", hadice(krouzek(-.095, 0, .012), .015, 7, 1, False), G(), "kov"); p.dej("koren", hadice(krouzek(-.045, 0, .008), .011, 7, 1, False), G(), "kov")
    p.dej("koren", sit(pru(.02, nafoukni(VL, .010), rov((0, 0, -.060), (0, 0, -1))), (-.28, -.27, -.09), (.28, .27, .08), .025), mal("#b8283c", "#7a1c38", "#e0505e"), "latka")
    for i in range(8):
        a = 2*np.pi*i/8; d = v3((math.sin(a), -math.cos(a), 0)); b = paprsek(VL, (d+[0, 0, -.045])[None], -d[None], 1.)[0]+d*.006; h = .135 if i % 2 == 0 else .095; w = v3((-d[1], d[0], 0)); p.dej("koren", hadice([b-[0, 0, .008], b+d*.012+[0, 0, h*.5], b+d*.022+[0, 0, h]], [.056, .036, .006], 8, 3, splost=.32, nor=d), G(), "kov"); p.dej("koren", elip(b+d*.024+[0, 0, h+.012], .019 if i % 2 == 0 else .014, sub=2), G(), "kov")
        c = ("#e2445c", "#3f8fd8", "#4fb86a", "#a65fd0")[i % 4]; p.dej("koren", elip(b+d*.014+[0, 0, -.024], (.021, .021, .021), sub=2), mal(c, sum_=0, fn=lambda P, N, C: np.where((N @ norm(v3((-.4, -.5, .7))) > .90)[:, None], L3("#ffffff"), C)))
    hot(p)
def hvezda5(r, r2=.45, rot=0): return [((r if i % 2 == 0 else r*r2)*math.sin(math.radians(36*i+rot)), (r if i % 2 == 0 else r*r2)*math.cos(math.radians(36*i+rot))) for i in range(10)]
def cep_carodej():
    p = C(); M = mal("#3b4fa8", "#26306e", "#5f78d0", z=(-.1, .40)); f = un(.05, pru(.02, nafoukni(VL, .014), rov((0, 0, -.10), (0, 0, -1))), cara([(0, .0, .0), (0, .012, .14), (.012, .035, .27), (.07, .06, .37), (.150, .055, .405), (.205, .045, .365)], [.190, .130, .080, .052, .034, .012], .05))
    p.dej("koren", sit(f, (-.30, -.29, -.13), (.30, .29, .48), .026), M, "latka")
    def br(u, v): a = 2*np.pi*u; w = 1-v; r = .215+(.120-.045*np.cos(a))*w; return np.stack([r*np.sin(a), -r*.96*np.cos(a), -.088-.012*w+.030*w*w*np.cos(2*a+.5)+.012*w*np.sin(3*a)], 1)
    S = plocha(br, 40, 5, True, .018); p.dej("koren", S if S.normaly()[2][2] > 0 else plocha(br, 40, 5, True, .018, ven=-1), M, "latka"); p.dej("koren", hadice(np.vstack([br(np.linspace(0, 1, 41)[:-1], np.zeros(40)), br(A([0.]), A([0.]))])-[0, 0, .008], .012, 6, 1, False), G(), "latka"); p.dej("koren", hadice(krouzek(-.062, 0, .020), .026, 7, 1, False, splost=.8), mal("#a65fd0", "#6a3a9c", "#c98ae8"), "latka")
    for az, z, r in ((8, .055, .046), (-48, .13, .030), (62, .15, .034), (118, .05, .044), (178, .12, .044), (-120, .06, .046), (-160, .22, .026), (40, .255, .022), (-20, .215, .024)): a = math.radians(az); d = v3((math.sin(a), -math.cos(a), .35)); p.dej("koren", nalep(f, hvezda5(r, .45, az), .005, 2, d, (0, .02*(z > .2), z), hloub=.004), mal("#ffd84a", "#f2b52e", "#fff0a0", sum_=0), stin=0)
    p.dej("koren", elip((.210, .045, .355), .026, sub=2), G(), "kov"); zaklon(p, 15, .004); hot(p)
def cep_muchomurka():
    p = C(); CE = mal("#d8322c", "#a02034", "#f0604a", z=(-.10, .16)); f = pru(.035, ell((0, 0, -.085), (.305, .295, .235)), rov((0, 0, -.095), (0, 0, -1))); p.dej("koren", hvezda(f, (0, 0, -.02), 4, .7), CE)
    p.dej("koren", rot_t(hl_prof([(.200, -.105), (.245, -.124), (.286, -.106), (.292, -.085), (.20, -.075)], 3), 36).ohni(lambda V: V*[1, .965, 1]), mal("#fff3dc", "#dcc0b0", "#fff8ea", sum_=0))
    for az, el, r in ((-12, 42, .060), (38, 28, .046), (-55, 24, .050), (75, 50, .044), (110, 22, .056), (160, 38, .060), (-150, 26, .050), (-100, 48, .046), (30, 74, .050), (-170, 72, .040), (5, 12, .034), (140, 8, .034), (-125, 6, .032), (-28, 8, .030), (62, 6, .030)): a, e = math.radians(az), math.radians(el); d = v3((math.sin(a)*math.cos(e), -math.cos(a)*math.cos(e), math.sin(e))); q = kruh(0, 0, r, r*.88, 14, az*3) if el > 60 else kruh(0, 0, r, r*.88, 14); p.dej("koren", nalep(f, q, .009, 3, d, (0, 0, -.04), hloub=.016), mal("#fffaf0", "#eadcd6", sum_=0), stin=.3)
    zaklon(p, 13, .004); hot(p)
def kvet(p, c, d, r, bar, n=5, stred="#f6c53a"):
    """Kytička natočená do směru d."""
    d = norm(v3(d)); w = norm(np.cross(d, [0, 0, 1])); h = np.cross(w, d); c = v3(c)
    for i in range(n): a = 2*np.pi*i/n; e = w*math.cos(a)+h*math.sin(a); g = np.cross(d, e); M = np.stack([e, g, d], 1); S = koule(2); p.dej("koren", Sit(c+e*r*.58+d*r*.10+(S.V*[r*.50, r*.40, r*.16]) @ M.T, S.F), mal(bar, fn=lambda P, N, C: C*(.72+.34*hlad(.1, .8, np.linalg.norm(P-c, axis=1)/r))[:, None], sum_=0), stin=.5)
    p.dej("koren", elip(c+d*r*.20, r*.26, sub=1), mal(stred, sum_=0), stin=.3)
def cep_kvetiny():
    p = C(); R = krouzek(-.075, 0, .012, 37, lambda a: .008*math.sin(3*a)); p.dej("koren", hadice(R, .017, 6, 1, False), mal("#4f8f3c", "#2f5f34", "#7ab850"), "hladka"); BA = ("#f08ab0", "#fff6f0", "#f2c33a", "#7fb0f0", "#e2574c", "#b98ae0")
    for i in range(11): a = 2*np.pi*i/11; d = v3((math.sin(a), -math.cos(a), .45)); b = paprsek(VL, (d*[1, 1, 0]+[0, 0, -.072])[None], -(d*[1, 1, 0])[None], 1.)[0]; kvet(p, b+norm(d)*.022, d, .062 if i % 2 == 0 else .047, BA[i % 6] if i != 0 else "#f08ab0", 5 if i % 2 == 0 else 6, "#f6c53a" if BA[i % 6] != "#f2c33a" else "#c9742a")
    for i in range(22): a = 2*np.pi*(i+.5)/22; d = v3((math.sin(a), -math.cos(a), 0)); b = paprsek(VL, (d+[0, 0, -.075])[None], -d[None], 1.)[0]+d*.012; t = v3((d[1], -d[0], 0))*(1 if i % 2 else -1); u = .030 if i % 3 else -.030; p.dej("koren", pramen([b, b+t*.028+[0, 0, u*.9]+d*.016, b+t*.050+[0, 0, u*1.9]+d*.018], .022, .3, b-d), mal("#6cb845" if i % 2 else "#4f9a48", "#2f6f3c", "#a2d95e"))
    hot(p)
def cep_kuchar():
    p = C(); BI = mal("#ffffff", "#c9c6de", "#ffffff", z=(-.1, .30), sum_=.02); p.dej("koren", plat(VL, (0, 0), 0, 360, -.115, .015, lambda t, v: .010+.040*v, .020, 40, 5), BI, "latka"); p.dej("koren", hadice(krouzek(-.112, 0, .010), .012, 6, 1, False), mal("#e2574c", sum_=0), "latka")
    f = un(.030, ell((0, 0, .10), (.215, .205, .10)), *[ell(((.165*math.sin(a)), -.158*math.cos(a), .135+.012*(i % 2)), (.095, .092, .090)) for i, a in enumerate(np.linspace(0, 2*np.pi, 9)[:-1])], ell((.01, .0, .215), (.150, .145, .080)), ell((0, 0, .02), (.215, .208, .06))); p.dej("koren", sit(f, (-.32, -.31, -.06), (.32, .31, .33), .028), BI, "latka"); zaklon(p, 7); hot(p, dosah=.12)
def cep_rytir():
    p = C(); KO = mal("#a9b4c6", "#6d7690", "#e4ecf4", sum_=.10); f0 = pru(.012, nafoukni(VL, .020), rov((0, 0, -.300), (0, .15, -1)), lambda P: -un(.02, ell((0, -.26, -.235), (.200, .20, .150)))(P)); f = roz(.01, f0, nafoukni(VL, -.030)); p.dej("koren", sit(f, (-.31, -.30, -.36), (.31, .30, .09), .0165, .42), KO, "kov")
    # zdvižené hledí a zlaté lemy
    p.dej("koren", plat(nafoukni(VL, .024), (0, 0), -74, 74, lambda t: -.075+.035*(np.abs(t)/74)**2, lambda t: .015-.045*(np.abs(t)/74)**2, .006, .018, 24, 5), mal("#c4cedc", "#7f8aa6", "#f2f7fb"), "kov")
    for x in (-.075, -.0375, 0, .0375, .075): q = paprsek(nafoukni(VL, .031), A([[x, -1, -.028]]), A([[0, 1., 0]]), 2.)[0]; p.dej("koren", elip(q, (.0085, .006, .020), sub=1), ploch("#3a3f58"), stin=0)
    for s in (1, -1): q = paprsek(nafoukni(VL, .030), A([[s, -.02, -.085]]), A([[-s, 0, 0.]]), 2.)[0]; p.dej("koren", elip(q, (.018, .030, .030), sub=2), G(), "kov")
    GR = [paprsek(nafoukni(VL, .024), A([[0, 3*math.sin(t)*-1, -.18+3*math.cos(t)]]), A([[0, math.sin(t), -math.cos(t)]]), 4.)[0] for t in np.radians(np.linspace(28, -112, 15))]; p.dej("koren", hadice(GR, .016, 7, 1, False), G(), "kov"); z0 = v3((0, .035, .058)); p.dej("koren", rot_t(hl_prof([(.030, -.02), (.034, .01), (.022, .03), (.028, .045)], 2), 10, z0), G(), "kov")
    PE = mal("#e23f4c", "#9c2440", "#ff7f78", sum_=.16, fr=20)
    for i, (L, x) in enumerate(((.30, 0), (.27, .030), (.27, -.030), (.22, .052), (.22, -.052), (.23, .0))): q = z0+[0, 0, .035]; p.dej("koren", pramen([q, q+[x*.6, -.02+.02*(i % 2), .080+.03*(i == 0)], q+[x*1.4, .085, .115-.02*(i % 3)], q+[x*1.7, .175, .06-.02*(i % 2)], q+[x*1.5, .16+L*.18, -.045-.02*i]], .052, .55, (0, .10, -.1)), PE, "srst")
    hot(p)
def cep_zajic():
    p = C(); BI = mal("#fffaf2", "#cfc2d2", "#ffffff"); P_ = []
    for t in np.radians(np.linspace(-92, 92, 25)): d = v3((math.sin(t), .02, math.cos(t))); d = norm(d); P_.append(paprsek(VL, (T0+d)[None], -d[None], 1.)[0]+d*.010)
    p.dej("koren", hadice(P_, .021, 7, 1, False, splost=.75), mal("#f08ab0", "#b8508c", "#ffb4cc"), "latka")
    for s in (1, -1):
        B = v3((s*.092, .0, .010)); CC = [B, B+[s*.022, .0, .11], B+[s*.045, .005, .23], B+[s*.055, .0, .325]] if s > 0 else [B, B+[s*.030, .0, .12], B+[s*.070, -.01, .215], B+[s*.140, -.045, .215], B+[s*.185, -.075, .150]]; w = [.040, .066, .070, .055, .014]; p.dej("koren", hadice(CC, w, 10, 5, splost=.45, nor=(0, 1, 0)), BI, "srst"); p.dej("koren", hadice([v3(q)-[0, .021, 0] for q in CC], [v*.62 for v in w], 8, 5, splost=.32, nor=(0, 1, 0)), mal("#f2a0ac", "#d97a90", sum_=0)); p.dej("koren", elip(B, (.050, .034, .030), sub=2), BI, "srst")
    masle(p, "koren", (.0, -.045, .062), "#5fa8e0", .055); hot(p)
def cep_ledova():
    p = C(); LE = lambda: mal("#8fd4f6", "#4a90dc", "#ffffff", sum_=.04); p.dej("koren", plat(VL, (0, 0), 0, 360, -.095, -.050, .008, .018, 40, 3), LE()); p.dej("koren", hadice(krouzek(-.095, 0, .010), .013, 6, 1, False), mal("#e8f8ff", "#a9d8f4", "#ffffff", sum_=0)); p.dej("koren", hadice(krouzek(-.050, 0, .006), .010, 6, 1, False), mal("#e8f8ff", "#a9d8f4", "#ffffff", sum_=0))
    for i in range(13):
        a = 2*np.pi*i/13; d = v3((math.sin(a), -math.cos(a), 0)); b = paprsek(VL, (d+[0, 0, -.055])[None], -d[None], 1.)[0]+d*.002; L = (.26 if i == 0 else (.12, .17, .10)[i % 3]); w = .036 if i == 0 else .028; p.dej("koren", hadice([b, b+d*L*.10+[0, 0, L*.55], b+d*L*.24+[0, 0, L]], [w, w*.95, .003], 5, 2), LE(), hrana=30)
    q = paprsek(VL, A([[0, -1., -.060]]), A([[0, 1., 0]]), 2.)[0]
    for i in range(6): a = math.pi*i/3; e = v3((math.sin(a), 0, math.cos(a))); p.dej("koren", hadice([q+[0, -.024, 0], q+[0, -.026, 0]+e*.030, q+[0, -.022, 0]+e*.058], [.010, .012, .003], 5, 2), mal("#ffffff", "#d8f0ff", "#ffffff", sum_=0), stin=.2)
    p.dej("koren", elip(q+[0, -.026, 0], (.017, .012, .017), sub=2), mal("#5fb4f0", "#3a7fd8", "#e8f8ff", sum_=0)); hot(p)
def cep_drak():
    p = C(); ZE = mal("#5aa848", "#2f6f4a", "#9ad05a", sum_=.10, fr=8); vyr = ell((0, -.265, -.230), (.205, .215, .170)); f = roz(.012, pru(.012, nafoukni(VL, .022), rov((0, 0, -.300), (0, .1, -1)), lambda P: -vyr(P)), nafoukni(VL, -.030)); p.dej("koren", sit(f, (-.31, -.30, -.36), (.31, .30, .09), .0165, .42), ZE)
    g = nafoukni(VL, .022)
    for i, t in enumerate(np.radians(np.linspace(-62, 62, 7))): d = norm(v3((math.sin(t)*.98, -.80, math.cos(t)*.74))); q = paprsek(g, (T0+d)[None], -d[None], 1.)[0]; p.dej("koren", hadice([q+[0, .004, .004], q+[0, -.018, -.028], q+[0, -.018, -.056]], [.021, .016, .002], 7, 2), mal("#fffaf0", "#e0d0c0", sum_=0)) # zoubky nad čelem
    for s in (1, -1):
        c = v3((s*.098, -.115, .012)); p.dej("koren", elip(c, (.056, .054, .060), sub=2), ZE); E = ell(c+[0, -.012, .004], (.046, .050, .050)); d = norm(v3((s*.12, -1, .12))); p.dej("koren", nalep(E, kruh(0, 0, .036, .042, 16), .004, 2, d, c+[0, 0, .004]), ploch("#fff6d0"), "hladka.ciste", 0); p.dej("koren", nalep(E, kruh(0, 0, .013, .030, 12), .0075, 1, d, c+[0, 0, .004]), ploch("#2a1a2c"), "hladka.ciste", 0); p.dej("koren", nalep(E, kruh(-.008, .013, .008, .009, 8), .010, 1, d, c+[0, 0, .004]), ploch("#ffffff"), "hladka.ciste", 0)
        B = v3((s*.135, .035, .005)); p.dej("koren", hadice([B, B+[s*.055, .03, .075], B+[s*.065, .085, .130], B+[s*.035, .13, .165]], [.040, .033, .022, .004], 9, 4), mal("#f3dfb0", "#c99a5a", "#fff6da")); B = v3((s*.225, .0, -.13)); w = lambda u, v: np.stack([B[0]+s*(.13*u), B[1]+.05*u, B[2]+.075*u+(v-.5)*.15*okvet(u, .55, .4)*(1+.10*np.sin(v*13))], 1); p.dej("koren", plocha(w, 8, 8, tl=.014, ven=-s), mal("#f0893a", "#c9485a", "#f8bf62"))
    for t, k in ((-6, 1.0), (-32, 1.1), (-58, 1.05), (-84, .9), (-108, .75)): a = math.radians(t); d = v3((0, -math.sin(a), math.cos(a))); q = paprsek(g, (T0+d)[None], -d[None], 1.)[0]; z = v3((0, math.cos(a), math.sin(a))); p.dej("koren", hadice([q-d*.02, q+d*.040*k, q+d*.092*k+z*.030*k], [.048*k, .034*k, .004], 8, 3, splost=.38, nor=(1, 0, 0)), mal("#f0893a", "#c9485a", "#f8bf62"))
    hot(p)
def cep_namornik():
    p = C(); BI = mal("#ffffff", "#c6c6e0", "#ffffff", sum_=.02); MO = mal("#34508f", "#22336a", "#5474b8"); p.dej("koren", plat(VL, (0, 0), 0, 360, -.115, -.040, lambda t, v: .010+.010*v, .020, 40, 4), MO, "latka"); f = pru(.03, un(.03, ell((0, .01, -.010), (.290, .280, .068)), ell((0, .0, .010), (.21, .20, .062))), rov((0, 0, -.065), (0, 0, -1))); p.dej("koren", sit(f, (-.34, -.33, -.11), (.34, .33, .12), .025, .5).ohni(lambda V: V+np.stack([0*V[:, 0], 0*V[:, 0], .06*V[:, 0]*(V[:, 2] > -.05)], 1)), BI, "latka")
    for z in (-.098, -.058): p.dej("koren", hadice(krouzek(z, 0, .016), .006, 5, 1, False), mal("#ffffff", sum_=0), "latka")
    p.dej("koren", elip((0, .01, .082), (.052, .052, .046), sub=3).ohni(lambda V: V+norm(V-[0, .01, .082])*(.004*np.sin(V[:, :1]*160)*np.sin(V[:, 1:2]*150))), mal("#e2443c", "#a02434", "#ff7a62"), "srst"); q = paprsek(VL, A([[0, -1., -.078]]), A([[0, 1., 0]]), 2.)[0]
    K = mal("#f2c14e", "#c98f2e", "#ffe89a", sum_=0); p.dej("koren", hadice([q+[.022*math.sin(a), -.030, .034+.0+.012*math.cos(a)*.9] for a in np.linspace(0, 2*np.pi, 13)], .0045, 5, 1, False), K, "kov"); p.dej("koren", spoj(hadice([q+[0, -.030, .022], q+[0, -.032, -.026]], .0058, 5, 2), hadice([q+[-.020, -.031, .010], q+[.020, -.031, .010]], .0050, 5, 2), hadice([q+[-.032, -.030, -.006], q+[-.018, -.032, -.026], q+[0, -.033, -.032], q+[.018, -.032, -.026], q+[.032, -.030, -.006]], .0058, 5, 3)), K, "kov")
    for s in (1, -1): p.dej("koren", hadice([(s*.012, .245, -.075), (s*.035, .285, -.135), (s*.030, .280, -.200), (s*.055, .300, -.275)], [.014, .020, .024, .026], 6, 4, splost=.3, nor=(0, 1, 0)), MO, "latka")
    zaklon(p, 7); hot(p)
def cep_duha():
    p = C(); B = ("#e2504f", "#f0893a", "#f2c933", "#6cc04f", "#38a5d8", "#8a5fd6"); f = kopule_f(.018, -.100); g = nafoukni(VL, .018); Z = [-.100, -.070, -.038, -.006, .022, .044, .0605]
    for i in range(6):
        z0, z1 = Z[i], Z[i+1]
        if i < 5: p.dej("koren", plat(g, (0, 0), 0, 360, z0, z1, lambda t, v: .006*np.sin(np.pi*v), .020, 36, 4), mal(B[i], sum_=.05), "latka")
        else: p.dej("koren", sit(pru(.006, nafoukni(VL, .022), rov((0, 0, z0-.004), (0, 0, -1))), (-.2, -.2, .02), (.2, .2, .1), .020, .7), mal(B[i], sum_=.05), "latka")
    p.dej("koren", hadice(krouzek(-.102, 0, .020), .020, 7, 1, False, splost=.9), mal("#fff6e6", "#d9c9d6"), "latka"); p.dej("koren", hadice([(0, 0, .04), (0, 0, .125)], .009, 6, 2), G(), "kov"); p.uzel("vrtule", (0, 0, .125))
    for s, c in ((1, "#e2504f"), (-1, "#3f8fd8")):
        fn = lambda u, v: np.stack([s*(.010+.170*np.sin(u*np.pi/2)), s*(v-.5)*.075*okvet(np.sin(u*np.pi/2), .3, .6), .125+(v-.5)*.030*okvet(np.sin(u*np.pi/2), .3, .6)], 1); S = plocha(fn, 9, 5, tl=.010); p.dej("vrtule", S if S.normaly()[22][2] > 0 else plocha(fn, 9, 5, tl=.010, ven=-1), mal(c, sum_=0))
    p.dej("vrtule", elip((0, 0, .130), (.022, .022, .020), sub=2), G(), "kov"); hot(p)
if __name__ == "__main__": bezi({k: v for k, v in list(globals().items()) if k.startswith("cep_")})
