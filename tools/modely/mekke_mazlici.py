"""Zvířátka z krámku: kotatko, stenatko, kachnatko, dracek. Uzly telo, hlava, v_ocas (dráček i kridlo_l/p); poskakuje s nimi game/scripts/mazlik.gd."""
from mekke_svet import *
import lib
def tlapky(p, c, pr=(.062, -.085), za=(.080, .105), r=(.040, .052, .036)):
    for x, y in (pr, za):
        for s in (1, -1): hl(p, "telo", pru(.01, un(.02, ell((s*x, y, r[2]*.9), r), kap((s*x*.80, y*.72, .105), (s*x, y*.92, .040), .034, .032)), lambda P: -P[:, 2]+.001), (s*x-.07, y-.08, -.01), (s*x+.07, y+.08, .15), c, .012, .5, 0)
def telicko(p, c, bricho, t=None):
    t = t or un(.05, ell((0, .055, .155), (.118, .150, .118)), kap((0, -.02, .17), (0, -.045, .27), .095, .07)); hl(p, "telo", t, (-.16, -.16, .02), (.16, .25, .36), c, .015, .5); p.dej("telo", nalep(t, kruh(0, .165, .062, .070, 18), .005, 4), mal(bricho, sum_=0), M, .2); return t
def kotatko():
    p = kostra(.12, .27, .50); Z = mal("#f4a04c", "#e08436", "#ffbd72", sum_=0); KR = "#fff1d8"; TM = ploch("#c9682a"); telicko(p, Z, KR); tlapky(p, mal(KR, sum_=0))
    f = un(.03, ell((0, -.050, .375), (.158, .138, .124)), ell((0, -.085, .335), (.105, .105, .075))); us = [kap((s*.095, -.03, .440), (s*.118, -.035, .530), .052, .012) for s in (1, -1)]; g = un(.02, f, *us); hl(p, "hlava", g, (-.20, -.23, .22), (.20, .13, .57), Z, .015, .5)
    for s in (1, -1):
        p.dej("hlava", nalep(g, [(s*.082, .455), (s*.112, .518), (s*.134, .452), (s*.108, .440)], .004, 3), ploch("#ff9fa0"), M, 0)
        for z, dz in ((.338, .012), (.322, -.018)): p.dej("hlava", hadice([(s*.060, -.180, z), (s*.115, -.190, z+dz*.5), (s*.175, -.175, z+dz*1.6)], [.0045, .004, .0025], 4, 2), ploch("#fff8ec"), M, 0)
    mz = un(.012, *[ell((s*.026, -.178, .328), (.036, .026, .026)) for s in (1, -1)]); hl(p, "hlava", mz, (-.08, -.22, .28), (.08, -.13, .37), mal(KR, sum_=0), .011, .5, 0); p.dej("hlava", elip((0, -.206, .345), (.015, .010, .010), sub=2), ploch("#ff7f8c"), M, 0)
    oci(p, f, .072, .390, .028, .040); tvare(p, f, .122, .335)
    for x in (-.045, 0, .045): p.dej("hlava", nalep(f, [(x-.009, .470), (x+.009, .470), (x+.005, .425+abs(x)*.3), (x-.005, .425+abs(x)*.3)], .004, 3), TM, M, 0)
    q = v3((0, .185, .14)); p.uzel("v_ocas", q, "telo"); O = [q, q+[0, .090, .0], q+[.02, .165, .05], q+[.05, .175, .14]]; p.dej("v_ocas", hadice(O, [.034, .034, .032, .024], 10, 5), Z, "vlna.plst", 0); p.dej("v_ocas", elip(O[-1]+v3((.003, -.004, .012)), .032, sub=3), mal(KR, sum_=0), M, 0)
    hotovo(p, .25, .08)
def stenatko():
    p = kostra(.12, .27, .50); Z = mal("#fff0d6", "#eed4ac", "#fffaf0", sum_=0); H = mal("#a8683c", "#87502c", "#c4824e", sum_=0); telicko(p, Z, "#fffaf0"); tlapky(p, Z)
    f = un(.04, ell((0, -.045, .375), (.150, .138, .126)), ell((0, -.135, .325), (.080, .075, .058))); SK = lambda P, N: np.where((np.hypot((P[:, 0]-.085)/.075, (P[:, 2]-.405)/.075) < 1)[:, None] & (P[:, 1] < .02)[:, None], H(P, N), Z(P, N)); hl(p, "hlava", f, (-.19, -.24, .22), (.19, .13, .54), SK, .013, .55)
    p.dej("hlava", elip((0, -.208, .350), (.028, .018, .020), sub=2), mal("#3a2a30", sum_=0), M, 0); oci(p, f, .072, .398, .027, .038); tvare(p, f, .125, .338); pusa(p, f, .300, .034, .034, prohn=.05)
    for s, n in STR: q = v3((s*.120, -.005, .465)); p.uzel("v_ucho_"+n, q, "hlava"); hl(p, "v_ucho_"+n, un(.03, ell(q+[s*.028, -.005, -.045], (.034, .058, .060)), ell(q+[s*.042, -.012, -.120], (.030, .056, .062))), q-[.10, .09, .21], q+[.10, .08, .05], H, .013, .5, 0)
    ob = hadice([(math.sin(a)*.092, -.040-math.cos(a)*.088, .262+.012*math.cos(a)) for a in np.linspace(0, 2*PI, 21)], .016, 6, 1, False, konec=False); p.dej("telo", ob, ploch("#e8443a"), M, 0); p.dej("telo", elip((0, -.140, .245), .024, sub=2), ploch("#ffd050"), M, 0)
    q = v3((0, .190, .20)); p.uzel("v_ocas", q, "telo"); p.dej("v_ocas", hadice([q, q+[0, .055, .04], q+[0, .065, .115]], [.030, .028, .014], 9, 4), H, "vlna.plst", 0); hotovo(p, .25, .08)
def kachnatko():
    p = kostra(.12, .25, .47); Z = mal("#ffd84a", "#f4b92e", "#ffec86", sum_=0); OR = mal("#ff9438", "#ea7622", sum_=0)
    t = un(.04, ell((0, .035, .160), (.122, .150, .112)), kap((0, .12, .18), (0, .200, .235), .06, .018)); hl(p, "telo", t, (-.16, -.15, .03), (.16, .25, .30), Z, .014, .5)
    f = ell((0, -.045, .345), (.130, .122, .118)); hl(p, "hlava", f, (-.16, -.20, .20), (.16, .11, .49), Z, .014, .5); hl(p, "hlava", un(.012, ell((0, -.180, .335), (.062, .062, .017)), ell((0, -.172, .312), (.050, .048, .014))), (-.08, -.26, .28), (.08, -.10, .37), OR, .010, .5, 0); oci(p, f, .066, .375, .026, .036); tvare(p, f, .102, .325, "#ff9a5a")
    for x, a in ((-.022, -.35), (0, 0), (.022, .35)): p.dej("hlava", hadice([(x*.4, -.04, .450), (x, -.045, .490), (x+a*.06, -.060, .512)], [.014, .012, .004], 6, 3), Z, M, 0)
    for s, n in STR: q = v3((s*.112, .00, .195)); p.uzel("kridlo_"+n, q, "telo"); hl(p, "kridlo_"+n, un(.02, ell(q+[s*.010, .045, -.015], (.026, .078, .052)), ell(q+[s*.012, .105, .008], (.018, .040, .026))), q-[.06, .06, .09], q+[.06, .17, .06], mal("#ffcb3a", "#eda624", sum_=0), .012, .5, 0)
    for s in (1, -1): hl(p, "telo", un(.012, *[kap((s*.055, -.005, .016), (s*.055+o, -.085, .012), .018, .015) for o in (-.032, 0, .032)]), (s*.055-.07, -.12, -.01), (s*.055+.07, .04, .05), OR, .010, .5, 0); p.dej("telo", hadice([(s*.055, .01, .07), (s*.055, .0, .015)], [.016, .015], 7, 2), OR, M, 0)
    hotovo(p, .25, .08)
def dracek():
    p = kostra(.13, .28, .54); Z = mal("#7ed0a0", "#4fae88", "#a8ecc0", sum_=0); KR = "#fff0b8"; RU = mal("#ff8fa8", "#ea6a88", sum_=0); telicko(p, Z, KR); tlapky(p, Z)
    f = un(.04, ell((0, -.045, .385), (.150, .135, .124)), ell((0, -.130, .335), (.095, .085, .062))); hl(p, "hlava", f, (-.19, -.24, .23), (.19, .13, .55), Z, .014, .5); oci(p, f, .074, .410, .028, .040); tvare(p, f, .122, .345); pusa(p, f, .312, .044, .036, prohn=.05)
    for s in (1, -1): p.dej("hlava", elip((s*.030, -.205, .362), (.008, .006, .007), sub=1), ploch("#3f8f6c"), M, 0); p.dej("hlava", hadice([(s*.070, .0, .480), (s*.092, .012, .540), (s*.086, .010, .580)], [.026, .020, .006], 8, 4), mal("#ffe49a", "#f4c868", sum_=0), M, 0)
    for u, y, z, r in (("hlava", .035, .500, .030), ("hlava", .085, .435, .028), ("telo", .130, .275, .026), ("telo", .185, .215, .024)): p.dej(u, kuzel((0, y, z-.02), (0, .5, 1), r, r*2.2), RU, M, 0)
    for s, n in STR:
        q = v3((s*.075, .075, .265)); p.uzel("kridlo_"+n, q, "telo"); K = [q, q+[s*.10, .02, .115], q+[s*.205, .03, .100], q+[s*.170, .035, .030], q+[s*.110, .035, .020], q+[s*.060, .02, -.020]]; F = lambda P, K=K: np.min([kap(K[0], K[1], .018, .014)(P), kap(K[1], K[2], .014, .008)(P)], 0); p.dej("kridlo_"+n, hadice([K[0], K[1], K[2]], [.018, .015, .008], 7, 4), Z, M, 0)
        c = sum(K, v3((0, 0, 0)))/6; hl(p, "kridlo_"+n, un(.02, *[kap(K[0]*.6+c*.4, k*.86+c*.14, .012, .009) for k in K[1:]], ell(c, (.062, .010, .045))), np.min(K, 0)-.03, np.max(K, 0)+.03, RU, .009, .6, 0)
    q = v3((0, .180, .12)); p.uzel("v_ocas", q, "telo"); O = [q, q+[0, .10, -.02], q+[.03, .19, .02], q+[.05, .23, .10]]; p.dej("v_ocas", hadice(O, [.050, .036, .024, .012], 10, 5), Z, "vlna.plst", 0); p.dej("v_ocas", kuzel(O[-1]-v3((0, 0, .01)), (.1, .2, 1), .034, .062), RU, M, 0); hotovo(p, .25, .08)
if __name__ == "__main__": bezi({f.__name__: f for f in (kotatko, stenatko, kachnatko, dracek)})
