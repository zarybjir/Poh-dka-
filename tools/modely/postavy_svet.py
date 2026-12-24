"""Průvodce, postavy světa a drobnosti: jiskra, jezibaba, sova, zajic, jezek, zaba, permonik, snehulak, princezna, kral, mysak, pernicek, motyl, kvetina."""
from postavy_lib import *
import postavy as P0
from postavy import ust, masle, sukne, hlava_f, hlava_dej, oblicej, koren, bota, ruka_sit, bod, drat, cop, PLET, PLET_S, LICE, H
from postavy_kanky import oci, pusa, nad_zemi, bodlina, kridlo_net, lesk
from postavy_bosove import kost, ob, STR
def ruce(p, R0, L0, W, r, c, cd, mt="srst", md="srst", dl=1.25, palec=True, res=.0145, rl=None):
    """Paže, předloktí a tlapka s palcem. Body levé strany, r = poloměr paže, dl = zvětšení tlapky."""
    rl = rl or r*.92
    for s, n in STR:
        a, b, w = [v3((s*q[0], q[1], q[2])) for q in (R0, L0, W)]; p.dej("ruka_"+n, sit(kap(a, b, r, rl), a*0+np.minimum(a, b)-r*1.5, np.maximum(a, b)+r*1.5, res), c, mt); p.dej("predlokti_"+n, sit(kap(b, w, rl*1.06, rl), np.minimum(b, w)-r*1.6, np.maximum(b, w)+r*1.6, res), c, mt)
        d = norm(w-b); h = w+d*r*.9; q = r*dl; F = [ell(h, (q*.95, q*1.05, q*1.05)), kap(h, h+v3((-s*q*.4, -q*1.25, -q*.15)), q*.42, q*.38)]+[kap(h, h+d*q*.9+v3((0, y*q, 0)), q*.45, q*.40) for y in (-.55, .05, .6)]
        p.dej("predlokti_"+n, sit(un(q*.22, *F), h-q*2.6, h+q*2.6, res*.95), cd, md)
def nohy(p, kyc, r, st, c, cs, mt="srst", ms="srst", res=.016, prsty=0, dopredu=.5):
    """Nohy s oválnou stopou st = (rx, ry, rz)."""
    for s, n in STR:
        x, y, z = s*kyc[0], kyc[1], kyc[2]; p.dej("noha_"+n, sit(un(.02, ell((x, y, z), (r*1.12, r*1.12, r*1.05)), kap((x, y, z), (x, y*.5, st[2]), r, r*.86)), (x-r*1.6, y-r*1.8, st[2]*.3), (x+r*1.6, y+r*1.8, z+r*1.5), res), c, mt)
        F = [ell((x*1.08, y*.5-st[1]*dopredu, st[2]*.92), st)]+[ell((x*1.08+i*st[0]*.60, y*.5-st[1]*(dopredu+.86-.10*abs(i)), st[2]*.72), (st[0]*.36, st[1]*.28, st[2]*.66)) for i in ([-1, 0, 1] if prsty else [])]
        p.dej("noha_"+n, sit(nad_zemi(.006, un(st[0]*.25, *F)), (x-st[0]*1.9, y-st[1]*2.3, -.02), (x+st[0]*1.9, y+st[1]*1.3, st[2]*2.4), res), cs, ms)
def cum(p, f, z, r, c="#3a2430", uz="hlava", od=.4): q = paprsek(f, A([[0, -3, z]]), A([[0, 1., 0]]), 4.)[0]; p.dej(uz, elip(q+[0, -r*od, 0], (r*1.15, r*.8, r*.85), sub=2), mal(c, sum_=0, fn=lambda P, N, C: np.where((N @ norm(v3((-.3, -.5, .8))) > .93)[:, None], L3("#ffffff")*.8, C)), stin=.4); return q
def vousky(p, f, x, z, L, uz="hlava", c="#fff8ec", r=.0035):
    for s in (1, -1):
        for dz in (-.018, .004, .026): q = paprsek(f, A([[s*x, -3, z+dz*.5]]), A([[0, 1., 0]]), 4.)[0]; p.dej(uz, hadice([q, q+[s*L*.55, -.022, dz*1.0], q+[s*L, -.006, dz*1.9]], [r, r*.9, r*.2], 4, 3), ploch(c), stin=0)
def usmev(p, f, z, s, uz="usta", rodic="hlava", typ="otevreny", **k): c = paprsek(f, A([[0, -3, z]]), A([[0, 1., 0]]), 4.)[0]; p.uzel(uz, c, rodic); ust(p, f, typ, z=z, s=s, uz=uz, **k)
def lice(x, y, z, r, c=LICE, sila=.7): return [((s*x, y, z), r, c, sila) for s in (1, -1)]
def bryle(p, x, z, r, y, uz="hlava", c="#e3b23f", tl=.0065, uhel=8, dz=0, zpet=.16):
    for s in (1, -1):
        M = rotm((0, 0, s*uhel)); C = v3((s*x, y, z)); p.dej(uz, hadice([C+M @ v3((r*math.sin(a), 0, r*math.cos(a))) for a in np.linspace(0, 2*np.pi, 21)], tl, 6, 1, False), mal(c, "#a9762a", "#ffe08a", sum_=0), "kov", stin=0)
        e = C+M @ v3((s*r, 0, r*.1)); p.dej(uz, hadice([e, e+[s*.02, zpet*.4, .004], e+[s*.022, zpet, .004]], tl*.8, 5, 2), mal(c, "#a9762a", "#ffe08a", sum_=0), "kov", stin=0)
    p.dej(uz, hadice([(-x+r*.95, y-.004, z+r*.18), (0, y-.012, z+r*.36), (x-r*.95, y-.004, z+r*.18)], tl*.85, 5, 3), mal(c, "#a9762a", "#ffe08a", sum_=0), "kov", stin=0)

def jiskra():
    """Světluška, modelovaná v 1 m a zmenšená na 0,3 m."""
    p = Postava(); p.uzel("telo", (0, 0, .30)); p.uzel("hlava", (0, 0, .50), "telo"); K = "#ffdf9e"; f = un(.08, ell((0, 0, .73), (.255, .235, .225)), ell((0, -.02, .64), (.235, .205, .145)))
    p.dej("hlava", sit(f, (-.31, -.30, .44), (.31, .30, 1.0), .027, .5), mal(K, "#f0ae72", "#fff0c4", skvrny=lice(.16, -.17, .635, (.07, .12, .055)), sum_=.02), stin=.6)
    oci(p, f, .105, .73, .098, "#c0672a", rodic="hlava", kuze="#ffd890", sklon=8, vicko=60, smer=(.28, -1, .12), ocasek=True); usmev(p, f, .610, 1.25)
    vl = mal("#a8542a", "#74331f", "#d9833c", z=(.6, 1.0), sum_=.1, fr=10); Hd = v3((0, .0, .73)); cap = pru(.02, nafoukni(f, .020), lambda P: -ell((0, -.27, .64), (.285, .26, .285))(P), rov((0, 0, .60), (0, .4, -1))); p.dej("hlava", sit(cap, (-.32, -.31, .5), (.32, .31, 1.0), .031, .45), vl)
    pr = lambda *b, w=.06: p.dej("hlava", pramen([bod(f, *q, st=Hd) for q in b], w, od=Hd), vl, stin=.7)
    pr((-30, 82, .01), (-8, 62, .045), (30, 45, .045), (52, 28, .034), w=.066); pr((-60, 78, .01), (-40, 56, .04), (-14, 46, .04), (6, 40, .03), w=.058); pr((-80, 66, .01), (-66, 42, .035), (-60, 24, .03), w=.050); pr((60, 76, .01), (72, 45, .035), (74, 14, .03), w=.055)
    for a in range(95, 275, 26): pr((a, 74, .01), (a, 32, .036), (a, -8, .040), (a+4, -26, .055), w=.062)
    for s, n in STR:
        p.uzel("tykadlo_"+n, (s*.07, -.03, .94), "hlava"); C = [(s*.07, -.03, .93), (s*.095, -.06, 1.05), (s*.165, -.12, 1.115), (s*.215, -.16, 1.085)]; p.dej("tykadlo_"+n, hadice(C, [.017, .013, .011], 6, 4), mal("#7a3d20", sum_=0)); p.dej("tykadlo_"+n, elip(C[-1], .040, sub=2), mal("#ffe45c", "#ffc23a", "#fff6b0", sum_=0), "hladka.svit")
        p.uzel("kridlo_"+n, (s*.05, .10, .43), "telo")
        for (a, L, w0) in ((38, .50, .17), (-12, .36, .125)): d = v3((s*math.cos(math.radians(a)), .45, math.sin(math.radians(a)))); q = v3((-s*math.sin(math.radians(a)), 0, math.cos(math.radians(a)))); fn = lambda u, v: v3((s*.05, .10, .43))+d*(L*u)[:, None]+q*((v-.5)*2*w0*np.sin(np.pi*(u*.86+.05))**.75*(.5+.5*u))[:, None]+v3((0, 1, 0))*(.03*np.sin(np.pi*u))[:, None]; p.dej("kridlo_"+n, plocha(fn, 11, 5, tl=.012, ven=s), mal("#d6f4ff", "#a8e0f6", "#ffffff", sum_=0), "hladka.sklo", 0)
    # kabátek z listů, zadeček svítí
    t = un(.04, ell((0, .0, .40), (.105, .095, .12)), kap((0, 0, .46), (0, 0, .54), .06, .055)); p.dej("telo", sit(t, (-.15, -.14, .26), (.15, .14, .6), .021), mal("#5a9e46", "#35703a", "#86c25a"), "latka")
    for i in range(8): a = 2*np.pi*(i+.5)/8; d = v3((math.sin(a), -math.cos(a), 0)); w = v3((d[1], -d[0], 0)); fn = lambda u, v: v3((0, 0, .41))+d*(.085+.10*u)[:, None]+w*((v-.5)*.125*np.sin(np.pi*(u*.8+.2))**.7)[:, None]-v3((0, 0, 1))*(.15*u*u+.02*u)[:, None]; S = plocha(fn, 6, 5, tl=.012); S = S if S.normaly()[12][2] > 0 else S.otoc(); p.dej("telo", S, mal("#74b84e" if i % 2 else "#5a9e46", "#35703a", "#a5d66a"), "latka")
    for i in range(8): a = 2*np.pi*i/8; p.dej("telo", elip((.088*math.sin(a), -.082*math.cos(a), .495), (.036, .032, .024), None, 1), mal("#ffd84a", sum_=0))
    p.uzel("zadecek", (0, .06, .32), "telo"); Z = ell((0, .13, .245), (.115, .155, .110), (-24, 0, 0)); p.dej("zadecek", hvezda(Z, (0, .13, .245), 3, .3), mal("#ffe45c", "#ffb52e", "#fff6b0", sum_=0, fn=lambda P, N, C: np.where((np.sin((P[:, 1]*.9-P[:, 2]*.4)*62) > .72)[:, None], C*A([.92, .60, .30]), C)), "hladka.svit", 0)
    for s, n in STR: p.uzel("ruka_"+n, (s*.095, 0, .455), "telo"); p.uzel("predlokti_"+n, (s*.150, -.005, .385), "ruka_"+n); p.uzel("noha_"+n, (s*.045, 0, .29))
    ruce(p, (.095, 0, .455), (.150, -.005, .385), (.170, -.035, .325), .029, mal("#5a9e46", "#35703a", "#86c25a"), mal(K, "#f0ae72"), "latka", "hladka", 1.35); nohy(p, (.045, 0, .27), .033, (.045, .062, .036), mal(K, "#f0ae72"), mal("#7a3d20", "#4a2418"), "hladka", "hladka")
    p.zvetsi(list(p.u), (0, 0, 0), .30); p.hotovo(dosah=.05)

def jezibaba():
    p = Postava(); koren(p, krk=.575); f = un(.07, ell((0, .008, .785), (.188, .176, .165)), ell((0, -.022, .690), (.168, .150, .108)), ell((0, -.060, .615), (.055, .05, .035))); K = "#f0c19c"; hlava_dej(p, f, False, K, "#cf8f70")
    oblicej(p, f, "#4f7f9c", "#d9d4d4", ex=.076, ez=.765, r=.050, rx=.044, vicko=44, kuze="#e3ae8a", obo_r=.014) if 0 else None
    oci(p, f, .076, .765, .050, "#4f8f6a", rodic="hlava", kuze="#e3ae8a", vicko=46, sklon=12, smer=(.28, -1, .12)); vl = mal("#dcd6dc", "#a59bb0", "#ffffff", sum_=.12, fr=14)
    for s in (1, -1): p.dej("hlava", obly_pas(f, [(s*.034, .838), (s*.078, .850), (s*.122, .830)], [.008, .013, .005], .005), vl, stin=.3)
    p.dej("hlava", sit(cara([(0, -.150, .735), (0, -.205, .715), (.004, -.235, .680)], [.024, .031, .020], .02), (-.06, -.28, .62), (.06, -.1, .78), .0125), mal(K, "#e08a70", sum_=0)); p.dej("hlava", elip((.024, -.222, .722), .0085, sub=1), mal("#c98068", sum_=0))
    usmev(p, f, .645, .95, zuby=[(.012, .0085, .013)]); bryle(p, .077, .758, .064, -.222, uhel=16, zpet=.14)
    # vlasy a šátek
    pr = lambda *b, w=.045: p.dej("hlava", pramen(drat(f, *b), w, od=H), vl, stin=.7)
    for s in (1, -1): pr((s*4, 58, .012), (s*22, 44, .024), (s*46, 26, .026), (s*62, 2, .020), w=.036); pr((s*20, 52, .012), (s*46, 36, .026), (s*62, 10, .026), (s*64, -14, .030), w=.034)
    SA = "#c8372f"; sat = mal(SA, "#8e2436", "#e2604a", z=(.58, .99)); sf = nafoukni(un(.05, f, ell((0, .05, .73), (.200, .175, .20))), .026); vyr = ell((0, -.235, .700), (.200, .200, .215)); s2 = pru(.012, sf, lambda P: -vyr(P), rov((0, 0, .575), (0, .30, -1))); p.dej("hlava", sit(s2, (-.26, -.25, .5), (.26, .27, 1.03), .020, .42), sat, "latka")
    rng = np.random.default_rng(2)
    for i in range(34):
        z = 1-(i+.5)/34*1.55; a = i*2.39996; h = math.sqrt(max(0, 1-z*z)); d = v3((h*math.sin(a), -h*math.cos(a), z)); q = paprsek(sf, (H+d)[None], -d[None], 1.)[0]
        if vyr(q[None])[0] < .035 or q[2] < .60: continue
        p.dej("hlava", nalep(sf, kruh(0, 0, .0135, n=8), .003, 1, d, H), ploch("#ffe9b8"), "latka", 0)
    LE = []; [LE.append(paprsek(sf, (H+[0, 0, 0]+norm(v3((math.sin(a), -.62, math.cos(a)*1.02+.02)))*1.)[None], -norm(v3((math.sin(a), -.62, math.cos(a)*1.02+.02)))[None], 1.)[0]) for a in np.radians(np.linspace(-135, 135, 25))]
    for s in (1, -1): p.dej("hlava", hadice([(s*.012, -.165, .578), (s*.055, -.190, .545), (s*.075, -.200, .490)], [.012, .026, .010], 7, 4, splost=.5, nor=(0, 1, 0)), sat, "latka")
    p.dej("hlava", elip((0, -.168, .582), (.024, .022, .022), sub=2), sat, "latka")
    # tělo
    t = un(.05, ell((0, .003, .35), (.128, .112, .09)), ell((0, 0, .445), (.120, .10, .115)), kap((0, .005, .5), (0, .01, .60), .052, .05)); BL = mal("#7a5a9e", "#4c3a78", "#9c7cbc"); p.dej("telo", sit(t, (-.18, -.16, .24), (.18, .16, .65), .022), BL, "latka")
    S, sf_ = sukne(.055, .37, .225, .120, 9, .08); p.dej("telo", S, mal("#3f7a64", "#254f50", "#5c9c78"), "latka"); S2, _ = sukne(.075, .105, .232, .224, 9, .08, nv=3); p.dej("telo", S2, mal("#e8a83c", sum_=0), "latka")
    ze = lambda th: .130+.05*(abs(th)/44)**3.; bi = mal("#fbf1dc", "#d9c4c0"); p.dej("telo", plat(sf_, (0, 0), -46, 46, ze, .375, .014, .012, 14, 7), bi, "latka"); p.dej("telo", plat(un(0, t, sf_), (0, 0), 0, 360, .350, .382, .014, .012, 28, 3), bi, "latka"); masle(p, "telo", (0, .150, .368), "#fbf1dc", .058, 0, True)
    p.dej("telo", nalep(sf_, kruh(.075, .245, .034, .028, 14, 0, 4), .018, 2, hloub=.006), mal("#6f9fd0", sum_=0), "latka"); p.dej("telo", nalep(sf_, kruh(-.070, .215, .026, .024, 14, 12, 4), .018, 2, hloub=.006), mal("#e2574c", sum_=0), "latka")
    SH = mal("#d98a3c", "#a8583a", "#f0b05c"); p.dej("telo", plat(nafoukni(un(.03, t, obe(.02, ell((.12, .005, .515), (.05, .05, .05)))), 0), (0, 0), 12, 348, lambda th: .425-.075*np.clip((np.abs(np.asarray(th)-180)-0)/180, 0, 1)*0-.055*np.cos(np.radians(np.asarray(th)-180))**2, .555, .016, .016, 30, 6), SH, "latka"); p.dej("telo", elip((0, -.118, .535), (.020, .013, .020), sub=2), mal("#f2c14e", sum_=0), "kov")
    for s, n in STR:
        R0, L0, W = v3((s*.122, .005, .51)), v3((s*.165, .0, .405)), v3((s*.180, -.045, .325)); p.dej("ruka_"+n, sit(kap(R0, L0, .046, .043), *ob(s, (.05, -.08, .34), (.24, .08, .58)), .0175), BL, "latka"); p.dej("predlokti_"+n, sit(kap(L0, W, .0455, .046), *ob(s, (.10, -.11, .26), (.25, .06, .47)), .0175), BL, "latka"); p.dej("predlokti_"+n, rot_t(hl_prof([(.026, -.010), (.045, -.012), (.050, .002), (.047, .014), (.03, .016)], 2), 14, W+[0, -.006, -.010], (24, -s*8, 0)), bi, "latka"); p.dej("predlokti_"+n, ruka_sit(W+[0, -.010, -.014], 1.15, s), mal(K, "#cf8f70", sum_=0)); x = s*.066; bota(x, p=p, uzel="noha_"+n, c="#4a3a5c", lem="#c8372f", vys=.09); p.dej("noha_"+n, rot_t([(.0, .08), (.045, .09), (.045, .24), (0, .26)], 12, (x, 0, 0)), mal("#d9b0a0"), "latka")
    w = v3((-.186, -.082, .262)); p.dej("predlokti_p", hadice([w+[0, .0, -.13], w, w+[0, -.02, .20]], [.010, .0115, .010], 6, 3), mal("#c98a4e", "#8f5a34", "#e0a868"), "drevo"); p.dej("predlokti_p", elip(w+[0, -.026, .245], (.034, .018, .048), sub=2), mal("#c98a4e", "#8f5a34", "#e0a868"), "drevo")
    p.zvetsi(list(p.u), (0, 0, 0), 1.27); p.hotovo(dosah=.17)

def sova():
    p = Postava(); p.uzel("telo", (0, 0, .10)); p.uzel("hlava", (0, .0, .42), "telo"); p.uzel("klobouk", (0, 0, .70), "hlava"); PE = "#9a6b42"; pe = mal(PE, "#64402e", "#c08f5a", sum_=.16, fr=12); KR = mal("#f3dfb8", "#d1a878", "#fff3d6", sum_=.1, fr=14)
    t = un(.05, ell((0, .01, .27), (.215, .195, .215)), ell((0, 0, .40), (.18, .17, .12))); p.dej("telo", sit(t, (-.27, -.25, .03), (.27, .26, .56), .0255), pe, "srst")
    p.dej("telo", nalep(t, kruh(0, .265, .150, .170, 24, 0, 2.2), .006, 5, hloub=.008), KR, "srst")
    for r in range(4):
        n = 4 if r % 2 else 3; z = .375-.068*r
        for i in range(n): x = (i-(n-1)/2)*.068; p.dej("telo", obly_pas(t, [(x-.020, z+.011), (x, z-.013), (x+.020, z+.011)], [.0035, .0075, .0035], .008, seg=5, n=2), mal("#b07c4c", sum_=0), stin=0)
    f = un(.06, ell((0, .0, .545), (.225, .195, .165)), obe(.02, cara([(.13, -.02, .64), (.185, -.03, .715), (.215, -.03, .775)], [.075, .040, .010], .02))); p.dej("hlava", sit(f, (-.29, -.25, .33), (.29, .24, .84), .0245), pe, "srst")
    for s in (1, -1):
        p.dej("hlava", nalep(f, kruh(s*.092, .548, .100, .108, 22), .010, 3, hloub=.016), KR, "srst"); p.dej("hlava", obly_pas(f, [(s*.020, .652), (s*.085, .676), (s*.165, .664)], [.010, .020, .008], .014), mal("#64402e", sum_=.1), "srst", .3)
    oci(p, f, .088, .550, .068, "#e8952a", rodic="hlava", kuze="#e6c795", smer=(.22, -1, .08), vicko=54, sklon=4, rx=.98); bryle(p, .090, .550, .082, -.250, uhel=12, zpet=.18, tl=.0085)
    p.dej("hlava", sit(cara([(0, -.180, .535), (0, -.235, .515), (0, -.250, .465)], [.028, .026, .006], .01), (-.05, -.29, .42), (.05, -.13, .58), .0115), mal("#f0a83c", "#c9742a", "#ffd070", sum_=0))
    # čepička učence
    cp = mal("#34407c", "#232a5c", "#5a6ab0"); K = v3((.0, .01, .690)); R = (-4, 6, 0); p.dej("hlava", rot_t(hl_prof([(.13, -.055), (.135, -.03), (.128, .02), (.05, .03)], 3), 18, K, R), cp, "latka"); p.dej("hlava", kvader((0, 0, .032), (.33, .33, .022), .008, 2, (0, 0, 45)).pos(K, R), cp, "latka"); M = rotm(R)
    p.dej("hlava", spoj(elip((0, 0, .048), (.017, .017, .010), sub=1), hadice([(0, 0, .050), (.09, -.06, .054), (.165, -.115, .046), (.180, -.125, -.02)], .0055, 5, 4), hadice([(.180, -.125, -.015), (.182, -.127, -.045), (.184, -.128, -.085)], [.010, .016, .020], 7, 2)).pos(K, R), mal("#f2c14e", sum_=0), "latka")
    for s, n in STR:
        p.uzel("kridlo_"+n, (s*.185, .02, .42), "telo"); w = sit(un(.03, ell((s*.225, .03, .335), (.050, .115, .125), (0, -s*10, 0)), ell((s*.245, .055, .215), (.036, .080, .110), (0, -s*8, 0))), *ob(s, (.14, -.13, .06), (.32, .20, .50)), .021); p.dej("kridlo_"+n, w, mal("#83583a", "#553428", "#a87848", sum_=.16, fr=14), "srst")
        for i, (y, z, L) in enumerate(((-.045, .25, .10), (.005, .205, .11), (.055, .180, .11), (.105, .200, .09))): p.dej("kridlo_"+n, pramen([(s*.262, y, z+.06), (s*.285, y+.004, z), (s*.268, y+.012, z-L)], .034, .4, (0, .03, .28)), mal("#64402e" if i % 2 else "#83583a", "#553428"), "srst")
        x = s*.085; p.uzel("noha_"+n, (x, -.01, .10)); p.dej("noha_"+n, sit(nad_zemi(.005, un(.012, kap((x, -.01, .10), (x, -.02, .03), .024, .022), *[cara([(x, -.02, .026), (x+dx, dy, .024)], [.022, .017], .01) for dx, dy in ((-.045, -.085), (0, -.105), (.045, -.085), (0, .045))])), (x-.08, -.14, -.01), (x+.08, .08, .15), .013), mal("#f0a83c", "#c9742a", sum_=0))
    p.dej("telo", pramen([(0, .17, .20), (0, .25, .13), (0, .30, .07)], .07, .35, (0, 0, .4), profil=(.8, 1, 1, 1, .8, .3)), mal("#64402e"), "srst"); p.hotovo(dosah=.12)

def zajic():
    p = Postava(); kost(p, (0, 0, .20), (0, .0, .395), (.080, .0, .36), (.130, .0, .285), (.055, 0, .17), (.150, -.04, .20)); p.uzel("klobouk", (0, 0, .68), "hlava"); SR = "#c9a98a"; sr = mal(SR, "#94705e", "#ead0ae", sum_=.12, fr=12); BI = mal("#fdf3e2", "#dcc4b4", "#ffffff")
    f = un(.05, ell((0, .0, .545), (.150, .140, .140)), obe(.02, ell((.055, -.085, .485), (.075, .065, .055)))); p.dej("hlava", sit(f, (-.21, -.21, .36), (.21, .19, .72), .0185), mal(SR, "#b08a72", "#ead0ae", sum_=.1, fr=12, skvrny=[((0, -.15, .475), (.115, .08, .065), "#fff6e8", 1.)]+lice(.115, -.10, .50, (.04, .07, .035))), "srst", .6)
    oci(p, f, .066, .575, .056, "#5a3a22", rodic="hlava", kuze="#d8ba98", vicko=58, sklon=9, smer=(.3, -1, .12)); cum(p, f, .520, .019, "#e2707c"); usmev(p, f, .475, .72, zuby=[(-.0085, .0085, .024), (.0095, .0085, .024)]); vousky(p, f, .075, .495, .10)
    for s, n in STR:
        p.uzel("usi_"+n, (s*.060, .02, .660), "hlava"); C = [(s*.060, .02, .650), (s*.085, .025, .760), (s*.105, .025, .860), (s*.110, .015, .935)] if s > 0 else [(s*.060, .02, .650), (s*.090, .025, .760), (s*.125, .015, .835), (s*.185, -.03, .815), (s*.215, -.045, .755)]
        w = [.026, .044, .046, .034, .010]; p.dej("usi_"+n, hadice(C, w, 9, 4, splost=.5, nor=(0, 1, 0)), sr, "srst"); p.dej("usi_"+n, hadice([v3(q)+[0, -.0155, .0] for q in C], [v*.62 for v in w], 7, 4, splost=.30, nor=(0, 1, 0)), mal("#f0a8a4", sum_=0))
        p.dej("hlava", pramen([(s*.0, -.02, .672), (s*.02, -.07, .700), (s*.05, -.10, .690)], .022, .7, (0, 0, .5)), sr, "srst")
    t = un(.04, ell((0, .005, .225), (.110, .100, .095)), ell((0, 0, .32), (.086, .076, .085))); p.dej("telo", sit(t, (-.15, -.14, .1), (.15, .14, .45), .0185), sr, "srst"); VE = mal("#3f7fb8", "#2a5590", "#66a2d6"); p.dej("telo", plat(t, (0, 0), lambda v: 30-8*v, lambda v: 330+8*v, .185, .385, .012, .014, 22, 7), VE, "latka"); p.dej("telo", nalep(t, kruh(0, .235, .060, .075, 16), .004, 3), BI, "srst"); masle(p, "telo", (0, -.095, .385), "#e2574c", .050)
    p.uzel("ocas", (0, .10, .19), "telo"); p.dej("ocas", sit(un(.02, ell((0, .125, .19), (.048, .045, .048)), *[ell((.03*math.sin(a), .14, .19+.03*math.cos(a)), .028) for a in np.arange(5)*1.257]), (-.08, .06, .1), (.08, .21, .28), .0165), BI, "srst")
    ruce(p, (.080, 0, .36), (.130, .0, .285), (.150, -.03, .222), .030, sr, BI, dl=1.25); nohy(p, (.058, 0, .145), .048, (.050, .095, .038), sr, BI); p.hotovo(dosah=.1)

def jezek():
    p = Postava(); kost(p, (0, 0, .15), (0, -.01, .27), (.095, -.02, .27), (.140, -.03, .205), (.055, 0, .10), (.150, -.075, .13)); p.uzel("klobouk", (0, .02, .53), "hlava"); OB = "#ecc79a"; ob_ = mal(OB, "#c08c66", "#fbe3bd", skvrny=lice(.095, -.13, .345, (.04, .07, .035)))
    f = un(.05, ell((0, .0, .385), (.150, .140, .125)), kap((0, -.10, .365), (0, -.200, .375), .060, .026)); ob2 = lambda P, N: (lambda k: ob_(P, N)*(1-k)+L3("#5a3a2c")*k)(hlad(-.012, .012, P[:, 1]+.040-.35*np.maximum(.44-P[:, 2], 0)+.08*np.abs(P[:, 0]))[:, None]); p.dej("hlava", sit(f, (-.2, -.26, .22), (.2, .18, .55), .0165, .6), ob2, "srst", .6); cum(p, f, .380, .023); oci(p, f, .068, .415, .048, "#4a2f20", rodic="hlava", kuze="#e2ba8c", vicko=62, sklon=10, smer=(.35, -1, .15))
    g = un(.02, ell((0, -.04, .345), (.135, .125, .09)), kap((0, -.1, .36), (0, -.18, .372), .052, .03)); usmev(p, g, .318, .85, zuby=True)
    t = un(.03, ell((0, .01, .175), (.140, .130, .125))); p.dej("telo", sit(t, (-.18, -.16, .03), (.18, .18, .33), .0185), ob_, "srst"); cp = v3((0, .03, .24)); cb = ell((0, .035, .26), (.175, .165, .215)); BO = lambda c0: mal("#7a5238", fn=lambda P, N, C: (lambda k: L3("#5a3a2c")*(1-k)+L3("#e8c894")*k)(hlad(.03, .115, cb(P))[:, None]))
    for i in range(120):
        z = 1-(i+.5)/120*1.9; a = i*2.39996; h = math.sqrt(max(0, 1-z*z)); d = v3((h*math.sin(a), -h*math.cos(a), z)); q = paprsek(cb, (cp+d)[None], -d[None], 1.)[0]
        if d[1] < -.30-.10*z and z < .93 or q[1] < -.075 and q[2] < .455 or q[2] < .07: continue
        if q[2] > .30: q = q+d*max(0., -f(q[None])[0])*1.1
        e = norm(d+v3((0, .45, .10))); p.dej("hlava" if q[2] > .30 else "telo", bodlina(q-d*.035, q+e*.090, .028, None, 5), BO(0), stin=.5)
    # tmavý hřbet pod bodlinami
    p.dej("hlava", sit(pru(.01, nafoukni(cb, -.012), rov((0, -.045, .4), (0, -1, -.25)), rov((0, 0, .27), (0, 0, -1))), (-.2, -.15, .22), (.2, .22, .5), .022), mal("#5a3a2c")); p.dej("telo", sit(pru(.01, nafoukni(cb, -.010), rov((0, .01, .2), (0, -1, 0)), rov((0, 0, .31), (0, 0, 1)), rov((0, 0, .06), (0, 0, -1))), (-.2, -.05, .02), (.2, .22, .36), .022), mal("#5a3a2c"))
    J = v3((.045, .095, .540)); p.dej("hlava", rot_t(hl_prof([(0, -.052), (.026, -.058), (.058, -.030), (.066, .012), (.048, .046), (.018, .044), (0, .032)], 4), 16, J, (-16, 14, 0)), mal("#d9382f", "#a02432", "#f0694a", skvrny=[(J+[-.04, -.03, .02], .045, "#f2c14e", .5)])); p.dej("hlava", hadice([J+[.004, .008, .030], J+[.014, .016, .075]], [.006, .005], 5, 2), mal("#6b4226")); p.dej("hlava", pramen([J+[.010, .012, .052], J+[.045, .0, .078], J+[.085, -.01, .070]], .020, .25, J-[0, 0, .1]), mal("#5fae4a"), "listi")
    p.dej("hlava", pramen([(-.07, .10, .465), (-.09, .11, .515), (-.13, .10, .535)], .030, .2, (0, 0, .3)), mal("#e8923c"), "listi"); masle(p, "telo", (0, -.125, .262), "#3f9e8a", .050)
    ruce(p, (.095, -.02, .27), (.140, -.035, .205), (.148, -.075, .160), .026, ob_, mal("#d8a878", "#a87858")); nohy(p, (.060, -.01, .08), .040, (.045, .065, .030), ob_, mal("#d8a878", "#a87858")); p.hotovo(dosah=.08)

def zaba():
    p = Postava(); kost(p, (0, 0, .15), (0, .0, .285), (.095, -.01, .25), (.150, -.02, .175), (.085, .01, .11), (.160, -.07, .10)); p.uzel("klobouk", (0, .02, .50), "hlava"); ZE = "#6cb845"; ze = mal(ZE, "#3d7f45", "#a2d95e", sum_=.10, fr=9); ZL = mal("#f3e6a0", "#cfc47a", "#fdf6c8")
    f = un(.045, ell((0, .0, .375), (.190, .150, .100)), obe(.02, ell((.095, -.035, .465), (.066, .062, .062)))); p.dej("hlava", sit(f, (-.24, -.2, .24), (.24, .19, .57), .0185), mal(ZE, "#e6e094", "#a2d95e", z=(.28, .50), sum_=.08, fr=9, skvrny=lice(.135, -.11, .365, (.04, .07, .028))), stin=.6)
    oci(p, f, .095, .475, .056, "#d98a1f", rodic="hlava", kuze="#7cc24e", vicko=52, sklon=6, smer=(.22, -1, .18), rx=.95); usmev(p, f, .345, 1.30, sx=1.45, zuby=False)
    for s in (1, -1): p.dej("hlava", nalep(f, kruh(s*.018, .408, .0055, .0075, 8), .003, 1), ploch("#3d6f35"), stin=0)
    for x, y, r in ((.06, .06, .022), (-.05, .085, .026), (-.115, .02, .018), (.12, .04, .015)): q = paprsek(f, A([[x, y, 2.]]), A([[0, 0, -1.]]), 2.)[0]; p.dej("hlava", nalep(f, kruh(0, 0, r, n=10), .003, 1, gradient(f, q[None])[0], q), ploch("#4a9640"), stin=0)
    t = un(.04, ell((0, .01, .165), (.150, .130, .120)), ell((0, .0, .25), (.105, .095, .07))); p.dej("telo", sit(t, (-.2, -.17, .02), (.2, .19, .36), .0185), ze); p.dej("telo", nalep(t, kruh(0, .165, .098, .095, 20), .004, 4), ZL, stin=.5); masle(p, "telo", (0, -.100, .275), "#d9443c", .058)
    ruce(p, (.095, -.01, .25), (.150, -.025, .175), (.158, -.070, .120), .028, ze, ze, "hladka", "hladka", 1.45)
    for s, n in STR:
        x = s*.105; p.dej("noha_"+n, sit(un(.02, ell((x+s*.03, .0, .095), (.062, .085, .072)), kap((x+s*.03, .03, .06), (x+s*.02, -.06, .030), .030, .024)), *ob(s, (.03, -.13, .005), (.23, .12, .2)), .0165), ze); p.dej("noha_"+n, sit(nad_zemi(.005, un(.014, *[cara([(x+s*.02, -.05, .022), (x+s*.02+dx, dy, .018)], [.028, .020], .01) for dx, dy in ((-.055, -.135), (0, -.160), (.055, -.135))], *[ell((x+s*.02+dx, dy, .020), .026) for dx, dy in ((-.055, -.135), (0, -.160), (.055, -.135))], ell((x+s*.02, -.095, .013), (.055, .055, .010)))), *ob(s, (-.0, -.21, -.01), (.25, .0, .07)), .0145), ze)
    p.hotovo(dosah=.09)

def permonik():
    p = Postava(); koren(p, telo=.21, krk=.46, rx=.135, rz=.415, lok=.10, kyc=(.075, .19)); p.u["klobouk"] = ("hlava", v3((0, .01, .86))); d0 = v3((0, 0, -.115)); f1 = hlava_f(); f = lambda P: f1(P-d0); K = "#f0bb94"
    p.dej("hlava", sit(f, (-.22, -.21, .44), (.22, .21, .87), .0175, .4), mal(K, "#cf8a6c", z=(.45, .70), sum_=.02, skvrny=lice(.115, -.14, .588, (.055, .09, .042))), stin=.6)
    for s in (1, -1): p.dej("hlava", elip((s*.192, .01, .625), (.026, .036, .046), sub=2), mal(K, "#e08a70"))
    oci(p, f, .078, .655, .054, "#3f6fb0", rodic="hlava", kuze="#e2a87f", vicko=48, sklon=8, smer=(.3, -1, .1)); p.dej("hlava", elip((0, -.185, .600), (.042, .040, .036), sub=2), mal("#e8957a", "#c96a60", "#f6bb9c", sum_=0)); VO = mal("#efe6dc", "#b9a8b4", "#ffffff", sum_=.12, fr=14)
    for s in (1, -1): p.dej("hlava", obly_pas(f, [(s*.028, .722), (s*.080, .740), (s*.140, .712)], [.013, .021, .008], .010), VO, stin=.3); p.dej("hlava", pramen([(s*.008, -.196, .570), (s*.060, -.205, .572), (s*.115, -.185, .550), (s*.155, -.170, .575)], .030, .8, (0, 0, .5)), VO)
    pr = lambda *b, w=.045: p.dej("hlava", pramen([bod(f, a, e, h, H+d0) for a, e, h in b], w, od=H+d0), VO, stin=.6)
    Hb = lambda a, z, r: v3((r*math.sin(math.radians(a)), -r*.95*math.cos(math.radians(a)), z))
    for r, (zz, R, L, n) in enumerate(((.575, .180, .17, 11), (.545, .160, .235, 9), (.520, .120, .28, 5))):
        for a in np.linspace(-80, 80, n) if r < 2 else np.linspace(-46, 46, n): c = math.cos(math.radians(a)); p.dej("hlava", pramen([Hb(a, zz+.03, R*.92), Hb(a, zz-.03, R*1.10), Hb(a*.90, zz-L*(.45+.2*c), R*1.02+.012), Hb(a*.72, zz-L*(.60+.40*c), R*.86)], .042, .6, (0, .05, .5)), VO, stin=.6)
    for a in range(98, 270, 24): pr((a, 20, .008), (a, -8, .03), (a, -34, .035), w=.046)
    # čepice s kapsičkou a peříčkem (hornická kukla)
    CA = mal("#e07a2c", "#a84a2a", "#f5a04a", z=(.70, 1.05)); q = lambda P: P-d0; p.dej("hlava", rot_t(hl_prof([(.12, -.028), (.205, -.030), (.226, -.008), (.222, .022), (.205, .034)], 3), 26, (0, .018, .770), (9, 0, 0)), mal("#7a4a2c", "#4f2c20", "#a06a40"), "latka"); p.dej("hlava", sit(un(.04, ell((0, .020, .782), (.205, .193, .080)), cara([(0, .020, .83), (.01, .05, .91), (.05, .10, .985), (.115, .13, .975), (.150, .135, .925)], [.150, .098, .056, .036, .024], .04)), (-.25, -.23, .66), (.25, .25, 1.06), .024), CA, "latka"); p.dej("hlava", elip((.155, .137, .905), .030, sub=2), mal("#f2c14e", "#b17a26", "#ffe89a"), "kov")
    t = un(.05, ell((0, .0, .275), (.150, .132, .105)), ell((0, 0, .365), (.132, .108, .095)), kap((0, .005, .40), (0, .01, .47), .06, .055)); KB = mal("#4f7f4a", "#2f5540", "#74a45c"); p.dej("telo", sit(t, (-.2, -.18, .14), (.2, .18, .52), .0215), KB, "latka"); p.dej("telo", plat(t, (0, 0), 0, 360, .235, .280, .013, .013, 26, 3), mal("#6b3d24", sum_=0)); p.dej("telo", kvader((0, -.146, .257), (.060, .018, .052), .008), mal("#f0c04a", sum_=0), "kov"); p.dej("telo", kvader((0, -.156, .257), (.030, .006, .024), .003, 1), mal("#6b3d24", sum_=0))
    S, _ = sukne(.155, .25, .178, .146, 8, .05, nv=4, nu=32); p.dej("telo", S, KB, "latka")
    ZR = mal("#6a5a78", "#443a58", "#8f7f9c")
    for s, n in STR:
        R0, L0, W = v3((s*.135, .005, .415)), v3((s*.178, .0, .315)), v3((s*.196, -.030, .245)); p.dej("ruka_"+n, sit(kap(R0, L0, .052, .048), *ob(s, (.06, -.08, .24), (.26, .09, .49)), .0175), KB, "latka"); p.dej("predlokti_"+n, sit(kap(L0, W, .051, .052), *ob(s, (.11, -.11, .17), (.28, .07, .39)), .0175), KB, "latka"); p.dej("predlokti_"+n, rot_t(hl_prof([(.03, -.012), (.052, -.013), (.058, .002), (.053, .016), (.03, .018)], 2), 14, W+[0, -.004, -.008], (18, -s*10, 0)), mal("#e8a83c", "#b8742e"), "latka"); p.dej("predlokti_"+n, ruka_sit(W+[0, -.006, -.010], 1.35, s), mal(K, "#cf8a6c", sum_=0))
        x = s*.075; p.dej("noha_"+n, sit(kap((x, 0, .185), (x, 0, .09), .064, .058), (x-.1, -.1, .02), (x+.1, .1, .28), .0195), ZR, "latka"); bota(x, p=p, uzel="noha_"+n, c="#7a4a2c", vys=.075, dl=.085)
    # lucerna v pravé ruce
    L = v3((-.205, -.060, .010)); w = v3((-.205, -.055, .165)); KO = mal("#8a6a3c", "#5a4226", "#c9a05a"); p.uzel("lucerna", w, "predlokti_p"); p.dej("lucerna", hadice([w+[-.045, 0, -.030], w+[-.040, 0, .0], w, w+[.040, 0, .0], w+[.045, 0, -.030]], .0065, 5, 4), KO, "kov"); p.dej("lucerna", rot_t(hl_prof([(0, .0), (.050, .0), (.054, .010), (.046, .018)], 2), 12, L), KO, "kov"); p.dej("lucerna", rot_t(hl_prof([(.052, .098), (.056, .106), (.036, .128), (.014, .138), (0, .140)], 2), 12, L), KO, "kov"); p.dej("lucerna", rot_t(hl_prof([(.030, .018), (.043, .040), (.043, .075), (.032, .100)], 3), 12, L), mal("#ffdf6a", "#ffb03a", "#fff4b8", sum_=0), "hladka.svit", 0)
    for a in range(4): b = a*math.pi/2+.78; p.dej("lucerna", hadice([L+v3((.047*math.cos(b), .047*math.sin(b), z)) for z in (.012, .058, .102)], .0055, 5, 1), KO, "kov")
    p.zvetsi(list(p.u), (0, 0, 0), .95); p.hotovo(dosah=.13)

def snehulak():
    p = Postava(); p.uzel("telo", (0, 0, 0)); p.uzel("hlava", (0, 0, .76), "telo"); p.uzel("klobouk", (0, 0, 1.12), "hlava"); SN = mal("#f4f9ff", "#cfe0f4", "#ffffff", sum_=.03)
    t = nad_zemi(.02, un(.045, vlna(ell((0, 0, .255), (.315, .300, .265)), .008, 9), vlna(ell((0, 0, .620), (.225, .215, .200)), .006, 11, 2), *[ell((.30*math.sin(a), -.28*math.cos(a), .03), (.10, .10, .05)) for a in np.arange(7)*.9])); p.dej("telo", sit(t, (-.45, -.43, -.02), (.45, .43, .86), .033, .5), SN, "snih"); f = vlna(ell((0, 0, .925), (.190, .182, .175)), .004, 12, 4); p.dej("hlava", sit(f, (-.24, -.24, .70), (.24, .24, 1.14), .0225, .5), mal("#f4f9ff", "#c4d6ee", "#ffffff", skvrny=lice(.115, -.14, .870, (.045, .07, .035), "#f2a0a8", .75), sum_=.02), "snih", .6)
    U = mal("#3a3048", "#241c30", "#6a5c7c", sum_=0); oci(p, f, .066, .975, .046, "#2f3f6a", rodic="hlava", kuze="#dce9f8", vicko=60, sklon=10, smer=(.28, -1, .1)); p.dej("hlava", hadice([(0, -.165, .932), (.0, -.27, .934), (.006, -.365, .930)], [.038, .024, .003], 9, 4), mal("#f0893a", "#c95f2a", "#ffb05c", fn=lambda P, N, C: C*(1-.18*(np.sin(P[:, 1]*120) > .75))[:, None]))
    p.uzel("usta", (0, -.17, .84), "hlava")
    for x, z in ((-.092, .896), (-.058, .872), (-.014, .861), (.032, .865), (.074, .886)): q = paprsek(f, A([[x, -2, z]]), A([[0, 1., 0]]), 3.)[0]; p.dej("usta", elip(q, (.0135, .010, .0125), sub=1), U, "hladka", 0)
    for s in (1, -1): p.dej("hlava", obly_pas(f, [(s*.034, 1.036), (s*.068, 1.044), (s*.104, 1.026)], [.005, .009, .004], .003), U, stin=0)
    for z in (.70, .60, .50): q = paprsek(t, A([[0, -2, z]]), A([[0, 1., 0]]), 3.)[0]; p.dej("telo", elip(q, (.024, .018, .023), sub=2), U)
    # hrnec místo klobouku, šála
    HR = mal("#4f7fb8", "#30548f", "#8fb6e0"); K = v3((.0, .01, 1.055)); R = (-5, 9, 0); p.dej("hlava", rot_t(hl_prof([(.13, -.02), (.172, -.018), (.180, -.004), (.166, .010), (.160, .10), (.156, .165), (.140, .182), (.06, .186), (0, .186)], 3), 24, K, R), HR, "kov"); M = rotm(R)
    for s in (1, -1): p.dej("hlava", hadice([K+M @ v3(q) for q in ((s*.155, 0, .055), (s*.215, 0, .062), (s*.225, 0, .105), (s*.155, 0, .118))], .013, 6, 4), HR, "kov")
    p.dej("hlava", nalep(lambda P: f(P)*0+np.hypot(P[:, 0]-K[0], P[:, 1]-K[1])-.164, kruh(-.02, 1.155, .030, .020, 10, 20), .004, 1), ploch("#30548f"), stin=0)
    SA = mal("#d9443c", "#a02a3a", "#f0705a"); pru_ = lambda P, N, C: np.where((np.sin(np.arctan2(P[:, 0], -P[:, 1])*9) > .3)[:, None], C, L3("#fff3dc")*(.75+.25*np.clip(N[:, 2:]*.5+.5, 0, 1))); p.dej("telo", sit(un(.02, tor((0, .0, .785), .150, .048), tor((0, -.005, .765), .165, .035)), (-.23, -.23, .69), (.23, .23, .86), .0205), mal("#d9443c", "#a02a3a", fn=pru_), "latka")
    fn = lambda u, v: np.stack([.085+.03*(1-v)+(u-.5)*(.085+.015*(1-v)), -.190-.045*np.sin((1-v)*2.2), .775-.26*(1-v)], 1); p.dej("telo", plocha(fn, 5, 12, tl=.022), mal("#d9443c", "#a02a3a", fn=lambda P, N, C: np.where((np.sin(P[:, 2]*75) > .3)[:, None], C, L3("#fff3dc")*.9)), "latka"); p.dej("telo", elip((.085, -.192, .780), (.042, .034, .040), sub=2), SA, "latka")
    VE = mal("#7a4f34", "#4f3024", "#a87850")
    for s, n in STR:
        R0, L0 = v3((s*.185, .0, .665)), v3((s*.315, -.02, .640 if s < 0 else .690)); W = L0+v3((s*.105, -.05, .10 if s > 0 else -.04)); p.uzel("ruka_"+n, R0, "telo"); p.uzel("predlokti_"+n, L0, "ruka_"+n); p.dej("ruka_"+n, hadice([R0-[s*.03, 0, 0], (R0+L0)/2+[0, 0, .012], L0], [.020, .018, .017], 6, 3), VE, "kura"); p.dej("predlokti_"+n, elip(L0, .0185, sub=1), VE, "kura"); p.dej("predlokti_"+n, hadice([L0, W, W+(W-L0)*.45], [.017, .014, .004], 6, 3), VE, "kura"); d = norm(W-L0)
        for w, L in ((.8, .085), (-.7, .075)): p.dej("predlokti_"+n, hadice([W, W+d*L*.6+[0, -.02, w*L*.5], W+d*L+[0, -.03, w*L*.95]], [.012, .009, .003], 5, 2), VE, "kura")
    p.uzel("dlan_p", v3((-.43, -.075, .60)), "predlokti_p"); p.hotovo(dosah=.18)

def _zenska_hlava(p, f, vl, pr, delka=True): pass
def princezna():
    p = Postava(); koren(p); f = hlava_f(); hlava_dej(p, f, True, "#fbd3b4", "#e2a48a"); ZL = "#f0c04a"; vl = mal(ZL, "#c9862e", "#ffe28a", z=(.35, 1.0), sum_=.12, fr=14); oblicej(p, f, "#4a86d0", "#c08a3a", rasa=1.1, obo_r=.0095, kuze="#f6c6a4", nos="#fbd3b4")
    cap = pru(.02, nafoukni(f, .018), lambda P: -un(.03, ell((0, -.20, .705), (.200, .195, .205)), obe(0, ell((.19, -.03, .67), (.07, .10, .115))))(P), rov((0, 0, .62), (0, .25, -1))); p.dej("hlava", sit(cap, (-.23, -.21, .55), (.23, .22, .99), .021, .36), vl); pr = lambda *b, w=.045: p.dej("hlava", pramen(drat(f, *b), w, od=H), vl, stin=.7)
    for s in (1, -1):
        for k, (a, e) in enumerate(((26, 40), (50, 24), (70, 4))): pr((s*2, 76-10*k, .012), (s*(a*.5), 60-8*k, .036), (s*a, e+9, .038), (s*(a+14), e-10, .030), w=.048-.003*k)
        q = lambda a, z, r: v3((s*r*math.sin(math.radians(a)), .01-r*.95*math.cos(math.radians(a)), z))
        p.dej("hlava", pramen([q(82, .84, .20), q(84, .72, .232), q(72, .60, .225), q(58, .52, .205), q(66, .45, .20), q(52, .40, .175)], .040, .7, (0, 0, .7)), vl)
        for a in (100, 122, 144, 168): p.dej("hlava", pramen([q(a+6, .93, .13), q(a, .80, .232), q(a, .66, .235), q(a+3, .53, .215), q(a-4, .42, .235), q(a+3, .33-.02*(a % 3), .215)], .058, .6, (0, 0, .7)), vl)
    p.dej("hlava", pramen([(0, .13, .93), (0, .245, .80), (0, .245, .64), (.01, .215, .50), (-.01, .235, .38), (.01, .22, .29)], .060, .6, (0, 0, .7)), vl)
    G = mal("#f6cf52", "#b9842a", "#fff0a8", sum_=.05); K = v3((0, .0, .945)); pts = []; p.uzel("korunka", K, "hlava")
    for i, a in enumerate(np.linspace(-72, 72, 25)): t = math.radians(a); pts.append(K+v3((.150*math.sin(t), -.128*math.cos(t), .010-.030*abs(math.sin(t)))))
    p.dej("korunka", hadice(pts, .0115, 6, 1, False), G, "kov")
    for a, h in ((-52, .045), (-27, .065), (0, .100), (27, .065), (52, .045)): t = math.radians(a); b = K+v3((.150*math.sin(t), -.128*math.cos(t), .010-.030*abs(math.sin(t)))); p.dej("korunka", hadice([b+[0, 0, -.004], b+[.0, -.006, h*.55], b+[0, -.004, h]], [.019, .015, .003], 7, 3), G, "kov"); p.dej("korunka", elip(b+[0, -.006, h+.006], .0115, sub=1), mal("#ff8fb8" if a else "#6fd0f0", sum_=0)); 
    RU = "#ee86ac"; R1 = mal(RU, "#b8508c", "#f9b4cc", z=(.02, .5)); BI = mal("#fff6f0", "#e2c4d4"); t = un(.05, ell((0, .003, .36), (.098, .084, .07)), ell((0, 0, .445), (.100, .080, .115)), kap((0, .005, .5), (0, .01, .60), .048, .046)); p.dej("telo", sit(t, (-.16, -.14, .27), (.16, .14, .65), .021), mal(RU, "#c8609a", "#f9b4cc", fn=lambda P, N, C: np.where((P[:, 2] > .512+.05*np.abs(P[:, 0])/.1)[:, None] & (np.abs(P[:, 0]) < .105)[:, None], L3("#f3c0a0"), C)), "latka")
    S, sf = sukne(.02, .375, .285, .092, 9, .07, .94, nu=45, nv=8, prohyb=.8); p.dej("telo", S, R1, "latka"); S2, s2 = sukne(.165, .378, .225, .100, 6, .10, .94, nu=42, nv=6, prohyb=.70); p.dej("telo", S2, BI, "latka"); p.dej("telo", hadice([(lambda r: (r*math.sin(a), -r*.94*math.cos(a), .030))(.288*(1+.07*math.cos(a*9))) for a in np.linspace(0, 2*np.pi, 73)], .013, 5, 1, False), mal("#f6cf52", "#c9862e", sum_=0), "latka")
    for i in range(6): a = math.radians(30+60*i); q = v3((math.sin(a), -math.cos(a), 0)); c = paprsek(s2, (q*1.+[0, 0, .180])[None], -q[None], 1.)[0]; masle(p, "telo", c+q*.012, "#ee5c8c", .030, math.degrees(math.atan2(q[1], q[0]))+90)
    p.dej("telo", plat(un(0, t, s2), (0, 0), 0, 360, .362, .392, .012, .012, 28, 3), mal("#f6cf52", "#b9842a", "#fff0a8", sum_=0), "kov"); p.dej("telo", elip((0, -.082, .512), (.018, .012, .021), sub=2), mal("#6fd0f0", "#3a80d0", "#ffffff", sum_=0)); p.dej("telo", hadice([(-.062, -.030, .560), (-.040, -.072, .528), (0, -.086, .520), (.040, -.072, .528), (.062, -.030, .560)], .0055, 5, 4), mal("#f6cf52", sum_=0), "kov")
    for s, n in STR:
        R0 = v3((s*.110, .005, .525)); L0 = v3((s*.155, .005, .415)); W = v3((s*.176, -.004, .325)); p.dej("ruka_"+n, sit(ell(R0+[s*.014, 0, -.012], (.058, .060, .062), (0, s*-22, 0)), *ob(s, (.04, -.08, .42), (.24, .09, .61)), .0175), mal(RU, "#c8609a", "#f9b4cc"), "latka"); p.dej("ruka_"+n, rot_t(hl_prof([(.030, -.012), (.045, -.010), (.047, .004), (.034, .012)], 2), 14, (s*.139, .005, .462), (0, -s*22, 0)), mal("#f6cf52", sum_=0), "latka"); p.dej("ruka_"+n, sit(kap(R0, L0, .034, .032), *ob(s, (.04, -.08, .36), (.24, .09, .58)), .016), mal("#fbd3b4", "#e2a48a", sum_=0))
        ru = mal("#fff6f0", "#dcbccc"); p.dej("predlokti_"+n, sit(kap(L0, W, .0360, .033), *ob(s, (.09, -.08, .27), (.24, .09, .47)), .016), ru, "latka"); p.dej("predlokti_"+n, ruka_sit(W+[0, 0, .004], 1.12, s), ru, "latka"); x = s*.060; p.dej("noha_"+n, rot_t([(0, .04), (.04, .05), (.045, .22), (0, .26)], 12, (x, 0, 0)), BI, "latka"); bota(x, p=p, uzel="noha_"+n, c="#e85c90", lem="#f6cf52", vys=.055)
    p.zvetsi(list(p.u), (0, 0, 0), 1.2); p.hotovo(dosah=.16)

def kral():
    p = Postava(); koren(p, rx=.135); f = un(.07, ell((0, .008, .785), (.195, .180, .168)), ell((0, -.018, .690), (.185, .158, .115))); K = "#f4bc98"; hlava_dej(p, f, True, K, "#d98a70"); oci(p, f, .078, .770, .054, "#6a4a2a", rodic="hlava", kuze="#e6a683", vicko=50, sklon=9, smer=(.3, -1, .12)); VO = mal("#f6eee4", "#c0b0bc", "#ffffff", sum_=.12, fr=14)
    p.dej("hlava", elip((0, -.185, .712), (.040, .038, .034), sub=2), mal("#ea9078", "#c96a60", "#f8bca0", sum_=0)); usmev(p, f, .632, .80, zuby=True)
    for s in (1, -1): p.dej("hlava", obly_pas(f, [(s*.030, .848), (s*.080, .862), (s*.132, .836)], [.009, .015, .006], .006), VO, stin=.3); p.dej("hlava", pramen([(s*.006, -.196, .680), (s*.060, -.208, .684), (s*.115, -.188, .662), (s*.160, -.165, .705)], .030, .8, (0, 0, .6)), VO)
    Hb = lambda a, z, r: v3((r*math.sin(math.radians(a)), -r*.93*math.cos(math.radians(a)), z))
    for zz, R, L, n, A0 in ((.665, .190, .15, 13, 88), (.615, .165, .19, 9, 62)):
        for a in np.linspace(-A0, A0, n):
            if zz > .65 and abs(a) < 22: continue
            c = math.cos(math.radians(a)); p.dej("hlava", pramen([Hb(a, zz+.035, R*.90), Hb(a, zz-.02, R*1.10), Hb(a*.94, zz-L*(.4+.2*c), R*1.06), Hb(a*.80, zz-L*(.55+.45*c), R*.92)], .044, .6, (0, .05, .6)), VO, stin=.6)
    cap = pru(.02, nafoukni(f, .016), lambda P: -un(.03, ell((0, -.20, .705), (.215, .195, .205)), obe(0, ell((.19, -.03, .67), (.07, .10, .115))))(P), rov((0, 0, .635), (0, .25, -1))); p.dej("hlava", sit(cap, (-.23, -.21, .58), (.23, .22, .99), .022, .36), VO)
    for a in range(82, 280, 22): p.dej("hlava", pramen(drat(f, (a, 34, .010), (a, 4, .028), (a, -28, .036), (a+3, -46, .055)), .046, od=H), VO, stin=.6)
    G = mal("#f2c14e", "#a9762a", "#ffe89a", sum_=.05); KZ = (0, .008, .890); p.dej("hlava", rot_t(hl_prof([(.185, -.020), (.212, -.022), (.218, -.006), (.208, .006), (.208, .032), (.218, .044), (.206, .054), (.185, .050)], 2), 28, KZ), G, "kov"); p.dej("hlava", rot_t(hl_prof([(.188, .02), (.200, .07), (.150, .115), (.05, .118), (0, .112)], 4), 22, KZ), mal("#b8283c", "#7a1c38", "#d9485a"), "latka")
    for i in range(8): a = 2*np.pi*i/8; d = v3((math.sin(a), -math.cos(a), 0)); b = v3(KZ)+d*.210; p.dej("hlava", hadice([b+[0, 0, .035], b+d*.014+[0, 0, .085], b+d*.012+[0, 0, .150]], [.036, .026, .004], 7, 3, splost=.5, nor=d), G, "kov"); p.dej("hlava", elip(b+d*.012+[0, 0, .158], .015, sub=1), mal("#fff6e6", sum_=0)); p.dej("hlava", elip(b+d*.006+[0, 0, .018], (.016, .016, .016), sub=1), mal(("#3f8fd0", "#4fb06a")[i % 2], sum_=0))
    t = un(.06, ell((0, -.018, .345), (.175, .165, .125)), ell((0, 0, .465), (.135, .110, .105)), kap((0, .005, .5), (0, .01, .60), .06, .055)); KA = mal("#3f62a8", "#28427c", "#6488cc"); p.dej("telo", sit(t, (-.22, -.22, .18), (.22, .19, .65), .0245), KA, "latka"); S, sf = sukne(.115, .335, .200, .172, 7, .05, .95, nv=5, nu=36); p.dej("telo", S, KA, "latka"); S2, _ = sukne(.112, .140, .208, .204, 7, .05, .95, nv=3, nu=36, tl=.018); p.dej("telo", S2, G, "latka")
    for z in (.50, .455, .345, .295): p.dej("telo", nalep(t, kruh(0, z, .014, n=10), .008, 1, hloub=.012), G, "kov")
    p.dej("telo", plat(t, (0, 0), 0, 360, .375, .420, .013, .014, 30, 3), mal("#8a4a2a", "#5a2c20")); p.dej("telo", kvader((0, -.186, .397), (.070, .020, .056), .010), G, "kov")
    CV = mal("#c0303c", "#7c1c38", "#dc5450", z=(.05, .55)); BI = mal("#fffaf2", "#cfc2d6"); tec = "#3a3048"
    pl = lambda u, v: (lambda a, w: np.stack([(.160+.135*w**.8+.014*np.cos(a*9)*w)*np.sin(a), .015-(.135+.155*w**.85+.014*np.cos(a*9)*w)*np.cos(a), .035+.510*v], 1))(np.radians(58+244*u), 1-v)
    p.dej("telo", plocha(pl, 30, 8, tl=.016), CV, "latka"); le = [pl(A([0.]), A([v]))[0] for v in np.linspace(1, 0, 7)]+[pl(A([u]), A([0.]))[0] for u in np.linspace(.04, .96, 24)]+[pl(A([1.]), A([v]))[0] for v in np.linspace(0, 1, 7)]; p.dej("telo", hadice(le, .024, 7, 1, False), BI, "srst"); lc = un(.02, *[ell((.135*math.sin(a), .008-.118*math.cos(a), .552-.018*math.cos(a)), .040) for a in np.linspace(0, 2*np.pi, 15)[:-1]]); p.dej("telo", sit(lc, (-.2, -.19, .46), (.2, .2, .63), .0195), BI, "srst")
    for a in range(20, 360, 40): q = math.radians(a); p.dej("telo", nalep(lc, kruh(0, 0, .006, .013, 7), .004, 1, (math.sin(q), -math.cos(q), .1), (0, 0, .552)), ploch(tec), "srst", 0)
    for s, n in STR:
        R0 = v3((s*.135, .005, .525)); L0 = v3((s*.178, .005, .415)); W = v3((s*.199, -.012, .325)); p.dej("ruka_"+n, sit(kap(R0, L0, .056, .048), *ob(s, (.05, -.08, .34), (.27, .09, .61)), .0175), KA, "latka"); p.dej("predlokti_"+n, sit(kap(L0, W, .051, .052), *ob(s, (.10, -.10, .25), (.28, .09, .49)), .0175), KA, "latka"); p.dej("predlokti_"+n, rot_t(hl_prof([(.03, -.012), (.054, -.014), (.060, .002), (.054, .018), (.03, .020)], 2), 14, W+[0, 0, -.006], (8, -s*12, 0)), BI, "srst"); p.dej("predlokti_"+n, ruka_sit(W+[0, 0, -.010], 1.30, s), mal(K, "#d98a70", sum_=0)); x = s*.075; p.dej("noha_"+n, sit(kap((x, 0, .24), (x, 0, .10), .060, .052), (x-.1, -.1, .02), (x+.1, .1, .33), .0195), mal("#f6eee4", "#c0b0bc"), "latka"); bota(x, p=p, uzel="noha_"+n, c="#8a3a2c", lem="#f2c14e", vys=.09, dl=.085)
    p.zvetsi(list(p.u), (0, 0, 0), 1.32); p.hotovo(dosah=.18)

def mysak():
    p = Postava(); kost(p, (0, 0, .14), (0, .0, .245), (.058, .0, .222), (.092, -.005, .170), (.038, 0, .11), (.105, -.04, .115)); p.uzel("klobouk", (0, .01, .43), "hlava"); SE = "#a9a4b4"; se = mal(SE, "#716a86", "#d0cad4", sum_=.12, fr=14); BI = mal("#f4ecec", "#c9b8c4")
    f = un(.035, ell((0, .005, .345), (.108, .102, .095)), kap((0, -.06, .325), (0, -.130, .322), .050, .024)); p.dej("hlava", sit(f, (-.15, -.19, .21), (.15, .14, .47), .0145), mal(SE, "#8d86a0", "#d0cad4", sum_=.1, fr=14, skvrny=[((0, -.12, .300), (.07, .08, .035), "#fff6f0", .9)]+lice(.075, -.075, .315, (.028, .05, .024))), "srst", .6); cum(p, f, .335, .0165, "#e2707c"); oci(p, f, .048, .372, .040, "#3a2a3a", rodic="hlava", kuze="#bdb6c6", vicko=62, sklon=9, smer=(.35, -1, .15)); g = un(.03, ell((0, -.02, .310), (.09, .09, .07)), kap((0, -.06, .315), (0, -.115, .312), .042, .024)); usmev(p, g, .290, .58, zuby=[(-.007, .008, .024), (.010, .008, .024)]); vousky(p, f, .035, .322, .085)
    for s, n in STR:
        p.uzel("usi_"+n, (s*.068, .02, .415), "hlava"); C = v3((s*.108, .022, .468)); p.dej("usi_"+n, sit(roz(.008, ell(C, (.070, .024, .070), (0, s*20, 0)), ell(C+[0, -.022, 0], (.050, .017, .050))), C-.095, C+.095, .0150), se, "srst"); p.dej("usi_"+n, elip(C+[0, -.006, 0], (.050, .010, .050), (0, s*20, 0), 2), mal("#f0a8b0", sum_=0))
    t = un(.03, ell((0, .0, .160), (.078, .072, .072)), ell((0, 0, .215), (.062, .056, .055))); PR = lambda P, N, C: np.where((np.sin(P[:, 2]*190) > 0)[:, None], C, L3("#3f6fb0")*.95); p.dej("telo", rot_t(hl_prof([(.0, .085), (.055, .092), (.081, .135), (.083, .165), (.070, .215), (.050, .252), (0, .256)], 7), 20).ohni(lambda V: V*[1, .93, 1]), mal("#fff6e8", "#d6c8d6", fn=PR), "latka"); p.dej("telo", sit(un(.02, tor((0, 0, .248), .042, .020), ell((.0, -.055, .238), (.022, .016, .016)), ell((.018, -.062, .205), (.014, .010, .028))), (-.08, -.09, .16), (.08, .08, .29), .0125), mal("#e2574c", "#a83040"), "latka")
    p.uzel("ocas", (0, .065, .13), "telo"); p.dej("ocas", hadice([(0, .05, .13), (.0, .13, .09), (.05, .20, .07), (.10, .24, .13), (.085, .25, .20), (.05, .25, .235)], [.012, .011, .010, .008, .004], 6, 5), mal("#e2a0a8", "#b87488"))
    ruce(p, (.058, 0, .222), (.092, -.005, .170), (.102, -.035, .130), .0195, se, BI, res=.011, dl=1.35); nohy(p, (.040, 0, .085), .030, (.032, .052, .020), se, mal("#e2a0a8", "#b87488"), res=.012, ms="hladka")
    # kousek sýra
    S = v3((-.112, -.075, .118)); p.uzel("syr", S, "predlokti_p"); p.dej("syr", deska([(-.050, -.022), (.050, -.022), (.050, .022), (-.050, .034)], .055, .006, S+[0, -.012, .012], (0, 0, 30)), mal("#f6cf52", "#d99a2e", "#ffe88a")); 
    for q in ((-.02, -.036, .008), (.018, -.036, .018), (.0, -.036, .030)): p.dej("syr", elip(S+[0, -.012, .012]+rotm((0, 0, 30)) @ (v3(q)*[1, .78, 1]), (.009, .004, .008), (0, 0, 30), 1), ploch("#c9862a"), stin=0)
    p.hotovo(dosah=.07)

def pernicek():
    p = Postava(); kost(p, (0, 0, .22), (0, .0, .44), (.120, .0, .385), (.195, .0, .345), (.062, 0, .20), (.265, 0, .315)); p.uzel("klobouk", (0, 0, .75), "hlava"); PE = "#c07a3e"; pe = mal(PE, "#8f5228", "#dc9c5a", sum_=.10, fr=9); BI = mal("#fffaf0", "#e0d2d8", sum_=0); T = .052
    pl = lambda c, r: (lambda P: np.maximum(0, 0)+ell(c, (r[0], T, r[1]))(P)); f2 = lambda c, rx, rz: (lambda P: pru(.03, lambda Q: (np.sqrt(((Q[:, 0]-c[0])/rx)**2+((Q[:, 2]-c[2])/rz)**2)-1)*min(rx, rz), lambda Q: np.abs(Q[:, 1]-c[1])-T)(P))
    f = f2((0, 0, .59), .168, .158); p.dej("hlava", sit(f, (-.22, -.09, .39), (.22, .09, .80), .0165), mal(PE, "#8f5228", "#dc9c5a", sum_=.10, fr=9, skvrny=lice(.105, -.05, .550, (.036, .05, .030), "#ef7f73", .9)), "pernik", .6); oci(p, f, .058, .620, .044, "#4a2a1c", rodic="hlava", kuze="#cf8a4a", vicko=66, sklon=9, smer=(.1, -1, .08), hloub=.6) if 0 else oci(p, f, .058, .620, .044, "#4a2a1c", rodic="hlava", kuze="#cf8a4a", vicko=66, sklon=9, smer=(.1, -1, .08)); usmev(p, f, .548, .95, zuby=False); p.dej("hlava", elip((0, -.056, .580), (.014, .012, .012), sub=2), mal("#e2574c", sum_=0))
    a = np.linspace(-150, 150, 31); vl = lambda c, rx, rz, A0, A1, n, am=.008, k=9: [(c[0]+(rx+am*math.sin(t*k))*math.sin(t), c[2]+(rz+am*math.sin(t*k))*math.cos(t)) for t in np.radians(np.linspace(A0, A1, n))]
    for s in (1, -1): p.dej("hlava", obly_pas(f, [(s*.030, .684), (s*.060, .694), (s*.092, .682)], [.004, .007, .004], .004), BI, stin=0)
    p.dej("hlava", hadice([(x, -T-.004, z) for x, z in vl((0, 0, .59), .134, .125, -112, 112, 41)], .0085, 6, 1, False), BI, stin=.3)
    # kučery z polevy a mašle
    p.dej("hlava", hadice([(-.03, -T-.008, .712), (.0, -T-.012, .695), (.028, -T-.012, .712), (.012, -T-.012, .732), (-.008, -T-.01, .722)], .0095, 6, 4), BI, stin=0)
    t = un(.04, f2((0, 0, .30), .118, .125), f2((0, 0, .39), .09, .07)); p.dej("telo", sit(t, (-.17, -.09, .13), (.17, .09, .50), .0165), pe, "pernik"); masle(p, "telo", (0, -T-.022, .440), "#e2574c", .062)
    for z, c in ((.365, "#4fb06a"), (.300, "#f2c14e"), (.235, "#3f8fd0")): p.dej("telo", elip((0, -T-.004, z), (.022, .016, .022), sub=2), mal(c, sum_=0))
    for s, n in STR:
        A_ = v3((s*.110, 0, .390)); B = v3((s*.195, 0, .345)); W = v3((s*.262, 0, .318)); fl = lambda a_, b, r1, r2: pru(.026, lambda P: kap(a_*[1, 0, 1], b*[1, 0, 1], r1, r2)(P*[1, 0, 1]), lambda Q: np.abs(Q[:, 1])-T*.96)
        p.dej("ruka_"+n, sit(fl(A_, B, .058, .054), *ob(s, (.04, -.08, .26), (.27, .08, .47)), .0165), pe, "pernik"); p.dej("predlokti_"+n, sit(fl(B, W, .0555, .058), *ob(s, (.12, -.08, .24), (.34, .08, .42)), .0165), pe, "pernik"); d = norm(W-B); w = v3((-d[2], 0, d[0]))
        p.dej("predlokti_"+n, hadice([W-d*.005+w*(-.044+.088*i/8)+d*.010*(-1)**i+[0, -T-.002, 0] for i in range(9)], .0080, 6, 1, False), BI, stin=.3); x = s*.062; Kb = v3((x+s*.030, 0, .062)); q = fl(v3((x, 0, .20)), Kb, .062, .062); p.dej("noha_"+n, sit(nad_zemi(.012, q), *ob(s, (-.03, -.08, -.01), (.18, .08, .30)), .0165), pe, "pernik"); d = norm(Kb-v3((x, 0, .20))); w = v3((-d[2], 0, d[0])); p.dej("noha_"+n, hadice([Kb+w*(-.048+.096*i/8)+d*.010*(-1)**i+[0, -T-.002, 0] for i in range(9)], .0080, 6, 1, False), BI, stin=.3)
    p.hotovo(dosah=.08)

def motyl():
    p = Postava(); TM = mal("#5a4a68", "#3a2e48", "#84749a", sum_=0); p.dej("koren", hadice([(0, .070, .10), (0, .02, .105), (0, -.03, .11), (0, -.055, .115)], [.004, .011, .013, .010], 8, 4), TM, "srst"); p.dej("koren", elip((0, -.066, .118), .016, sub=2), TM, "srst")
    for s, n in STR:
        p.dej("koren", elip((s*.008, -.078, .122), .0062, sub=1), ploch("#fffdf6"), "hladka.ciste", 0); p.dej("koren", hadice([(s*.005, -.070, .130), (s*.018, -.095, .155), (s*.032, -.105, .165)], [.0022, .002, .002], 4, 3), TM); p.dej("koren", elip((s*.033, -.106, .166), .0052, sub=1), TM); p.uzel("kridlo_"+n, (s*.006, -.005, .110), "koren")
        for a, L, w0, y0 in ((24, .172, .066, -.018), (-38, .125, .052, .012)):
            d = v3((s*math.cos(math.radians(a)), -math.sin(math.radians(a)), .16)); q = v3((s*math.sin(math.radians(a)), math.cos(math.radians(a)), 0)); O = v3((s*.006, y0, .110)); fn = lambda u, v, k=1., dz=0: O+d*(L*np.sin(u*np.pi/2))[:, None]+q*((v-.5)*2*w0*1.12*k*okvet(np.sin(u*np.pi/2), .16, .66))[:, None]+v3((0, 0, 1))*(.012*np.sin(np.pi*u)+dz)[:, None]
            S = plocha(fn, 12, 7, tl=.005); S = S if S.normaly()[38][2] > 0 else plocha(fn, 12, 7, tl=.005, ven=-1); p.dej("kridlo_"+n, S, mal("#ffffff", "#ffffff", "#ffffff", sum_=.03, fn=lambda P, N, C: C*(1-.30*hlad(.78, 1., np.linalg.norm((P-O)/L, axis=1)))[:, None]), "papir", .4)
            for u, v, r in ((.45, .5, .023), (.68, .25, .011), (.68, .75, .011)): c = fn(A([u]), A([v]))[0]; [p.dej("kridlo_"+n, elip(c+[0, 0, dz], (r, r, .0018), sub=2), mal("#dcd2ea", "#dcd2ea", "#dcd2ea", sum_=0), stin=0) for dz in (.002, -.006)]
    p.hotovo(dosah=.04, ao=.4)
def kvetina():
    p = Postava(); p.uzel("barva", (0, -.012, .315)); ZE = mal("#5aa845", "#327040", "#8fd05c"); p.dej("koren", hadice([(0, 0, 0), (.012, .010, .11), (-.004, .012, .22), (0, 0, .315)], [.014, .011, .010, .012], 7, 4), ZE, "listi" if 0 else "hladka")
    for a, L, z in ((15, .17, .02), (165, .16, .03), (268, .13, .015)): d = v3((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)); w = v3((-d[1], d[0], 0)); fn = lambda u, v: v3((0, 0, z))+d*(L*u)[:, None]+w*((v-.5)*.075*np.sin(np.pi*(u*.94+.03))**.8)[:, None]+v3((0, 0, 1))*(.34*u*(1-u*.72)*.8+.018*abs(v-.5)*2*np.sin(np.pi*(u*.94+.03)))[:, None]; S = plocha(fn, 9, 5, tl=.008); S = S if S.normaly()[22][2] > 0 else plocha(fn, 9, 5, tl=.008, ven=-1); p.dej("koren", S, ZE)
    M = rotm((38, 0, 0)); O = v3((0, -.012, .315))
    for k, (n, L, w0, zz) in enumerate(((7, .098, .062, 0), (7, .072, .050, .012))):
        for i in range(n): a = 2*np.pi*(i+.5*k)/n; d = v3((math.cos(a), math.sin(a), 0)); w = v3((-d[1], d[0], 0)); fn = lambda u, v: O+(d*(.018+L*np.sin(u*np.pi/2))[:, None]+w*((v-.5)*w0*okvet(u))[:, None]+v3((0, 0, 1))*(zz+.030*np.sin(np.pi*u*.8)+.010*(2*abs(v-.5))**2)[:, None]) @ M.T; S = plocha(fn, 8, 5, tl=.008); S = S if S.normaly()[17] @ (M @ v3((0, 0, 1))) > 0 else plocha(fn, 8, 5, tl=.008, ven=-1); p.dej("barva", S, mal("#ffffff", "#ffffff", "#ffffff", sum_=.03, fn=lambda P, N, C: C*(.72+.28*hlad(.02, .085, np.linalg.norm(P-O, axis=1)))[:, None]))
    p.dej("koren", elip(O+M @ v3((0, 0, .020)), (.032, .032, .020), (38, 0, 0), 2), mal("#f6c53a", "#c98a22", "#ffe88a", sum_=.3, fr=60)); p.hotovo(dosah=.06)
if __name__ == "__main__": bezi({f.__name__: f for f in (jiskra, jezibaba, sova, zajic, jezek, zaba, permonik, snehulak, princezna, kral, mysak, pernicek, motyl, kvetina)})
