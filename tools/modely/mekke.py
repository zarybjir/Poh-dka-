"""Měkké postavy: málo dílů, oblé tvary, čisté barvy. Pohyb a končetiny dělá hra (scripts/mekky.gd).
Uzly: telo (pánev, tělo od z=0 do .23), hlava (krk), oko_*, rad_* (smějící se oko), usta, klobouk, cupryna, dlan_* (zápěstí), bota_* (kotník), v_* = pružné přívěsky."""
from postavy_lib import *
M = "hladka.ciste"; TMA = "#2b2030"
def hl(p, uz, f, lo, hi, c, res=.016, dec=.35, stin=.35, m=M): p.dej(uz, sit(f, lo, hi, res, dec), c if callable(c) else mal(c, sum_=0), m, stin)
def zaklad(krk=.52, vrch=.96):
    p = Postava(); p.uzel("telo", (0, 0, .27)); p.uzel("hlava", (0, 0, krk)); p.uzel("klobouk", (0, .01, vrch), "hlava"); p.uzel("cupryna", (0, .01, vrch), "hlava")
    for s, n in ((1, "l"), (-1, "p")): p.uzel("dlan_"+n, (s*.165, 0, .275)); p.uzel("bota_"+n, (s*.072, 0, .045))
    return p
def ruce(p, c, r=.047):
    """Palčák: oblá dlaň s palcem."""
    for s, n in ((1, "l"), (-1, "p")): q = v3((s*.165, 0, .275)); f = un(.018, ell(q+[0, -.004, -.030], (r*.86, r, r)), kap(q+[-s*.010, -.026, -.016], q+[-s*.014, -.050, -.034], .016, .015)); hl(p, "dlan_"+n, f, q-.1, q+.1, c, .013, .45, 0)
def boty(p, c, podr="#fff4df", r=1.):
    for s, n in ((1, "l"), (-1, "p")):
        x = s*.072; f = un(.03, ell((x, -.030, .034), v3((.052, .080, .044))*r), ell((x, .002, .050), v3((.046, .046, .046))*r)); f = pru(.008, f, lambda P: -P[:, 2]+.001); po, ba = L3(podr), mal(c, sum_=0)
        hl(p, "bota_"+n, f, (x-.08, -.14, -.01), (x+.08, .08, .12), lambda P, N: np.where((P[:, 2] < .017)[:, None], po, ba(P, N)), .012, .5, 0)
def tvar(p, f, x, z, rx, rz, c, off, uz="hlava", n=18, k=3, **kw): p.dej(uz, nalep(f, kruh(x, z, rx, rz, n), off, k, **kw), ploch(c), M, 0)
def oblicej(p, f, x=.072, z=.735, r=.027, rz=.040, uz=-.062, lice="#ff8f80", sir=.036, oboci=None, nos=None, lz=-.036, lx=.052, usmev=None):
    """Jednoduchý obličej: oválné oči s odleskem, tváře, pusa, která se otevírá, a volitelně obočí a nos."""
    for s, n in ((1, "l"), (-1, "p")):
        c = paprsek(f, A([[s*x, -1.5, z]]), A([[0, 1., 0]]))[0]; p.uzel("oko_"+n, c, "hlava"); tvar(p, f, s*x, z, r, rz, TMA, .004, "oko_"+n); tvar(p, f, s*x+r*.30, z+rz*.40, r*.34, r*.36, "#ffffff", .007, "oko_"+n, 10, 1); tvar(p, f, s*x-r*.28, z-rz*.42, r*.18, r*.18, "#ffffff", .007, "oko_"+n, 8, 1)
        p.uzel("rad_"+n, c, "hlava"); p.dej("rad_"+n, obly_pas(f, [(s*x-r*1.15, z-rz*.25), (s*x-r*.6, z+rz*.38), (s*x, z+rz*.58), (s*x+r*.6, z+rz*.38), (s*x+r*1.15, z-rz*.25)], .0085, .003, seg=6, n=3), ploch(TMA), M, 0)
        tvar(p, f, s*(x+lx), z+lz, .030, .020, lice, .002)
        if oboci: p.dej("hlava", obly_pas(f, [(s*(x-.022), z+rz+.022), (s*(x+.004), z+rz+.032), (s*(x+.028), z+rz+.022)], [.004, .0075, .004], .003, seg=6, n=3), ploch(oboci), M, 0)
    if nos: q = paprsek(f, A([[0, -1.5, z-.030]]), A([[0, 1., 0]]))[0]; p.dej("hlava", elip(q+[0, -.004, 0], (.021, .020, .018), sub=2), mal(nos, sum_=0), M, 0)
    if usmev: p.uzel("usmev", (0, 0, 0), "hlava"); p.dej("usmev", obly_pas(f, [(x, z+uz+y) for x, y in usmev], [.003]+[.0062]*(len(usmev)-2)+[.003], .003, seg=6, n=3), ploch("#8a3a3a"), M, 0)
    zu = z+uz; c = paprsek(f, A([[0, -1.5, zu]]), A([[0, 1., 0]]))[0]; p.uzel("usta", c, "hlava"); a = np.linspace(0, np.pi, 11); O = [(sir*math.cos(t), zu-.046*math.sin(t)**.8) for t in a]; O = O+[(-sir*.5, zu+.003), (sir*.5, zu+.003)]
    p.dej("usta", nalep(f, O, .004, 3), ploch("#7d2436"), M, 0); p.dej("usta", nalep(f, kruh(0, zu-.034, sir*.55, .013, 12), .0065, 1), ploch("#ff8b8b"), M, 0)
def hlava_t(rx=.182, ry=.168, rz=.165, z=.725, tv=.030):
    """Hlava jako měkká bublina s plnějšími tvářemi."""
    return un(.06, ell((0, 0, z), (rx, ry, rz)), ell((0, -.018, z-.055), (rx*.98, ry*.94, rz*.68)))

TRI = lambda: un(.035, ell((0, 0, .345), (.106, .090, .084)), ell((0, 0, .432), (.108, .074, .060)), kap((0, 0, .42), (0, 0, .49), .062, .050))
def trup(p, tricko, kratasy, pas=.325):
    """Tričko a kraťasy v jednom oblém těle. Vrací tvar pro potisk."""
    f = TRI(); ka, tr = L3(kratasy), mal(tricko, sum_=0); hl(p, "telo", f, (-.13, -.12, .24), (.13, .12, .56), lambda P, N: np.where((P[:, 2] < pas)[:, None], ka, tr(P, N)), .012, .6)
    p.dej("telo", hadice([(math.sin(a)*.106, -math.cos(a)*.093, pas+.004) for a in np.linspace(0, 2*math.pi, 25)], .011, 7, 1, False, .9, nor=(0, 0, 1), konec=False), mal(tricko, sum_=0), M, 0); return f
def krk_k(p, K): hl(p, "telo", kap((0, 0, .46), (0, 0, .53), .050, .046), (-.08, -.08, .42), (.08, .08, .58), K, .013)
def cepice_v(f, tl, vyrez, dole=(0, 0, .650), sm=(0, .2, -1)): return pru(.03, nafoukni(f, tl), lambda P: -vyrez(P), rov(dole, sm))

def kubik():
    """Nejmenší: blonďatý, krátké vlasy do čela, zamračený, odhodlaný."""
    p = zaklad(); f = hlava_t(.186, .170, .166); KU = "#fbd3b0"; K = mal(KU, "#f0b08a", sum_=0, z=(.55, .80)); hl(p, "hlava", f, (-.24, -.22, .52), (.24, .22, .94), K)
    for s in (1, -1): hl(p, "hlava", ell((s*.186, .012, .705), (.030, .030, .040)), (s*.18-.06, -.05, .64), (s*.18+.07, .07, .77), "#f5bf9a", .013)
    oblicej(p, f, z=.722, r=.028, rz=.038, uz=-.064, sir=.030, usmev=[(-.026, -.006), (-.010, .002), (.010, .002), (.026, -.004)], nos="#f7b28e", lice="#ffa08c")
    for s in (1, -1): p.dej("hlava", obly_pas(f, [(s*.040, .776), (s*.066, .786), (s*.104, .800)], [.0075, .0095, .005], .004, seg=6, n=3), ploch("#c58f45"), M, 0)
    VL = mal("#f3cf86", "#d9a95a", "#fbe3a6", sum_=0, z=(.68, .98)); cap = cepice_v(f, .017, un(.03, ell((0, -.20, .690), (.190, .150, .122)), ell((.20, -.03, .64), (.08, .10, .10)), ell((-.20, -.03, .64), (.08, .10, .10))), (0, 0, .640)); hl(p, "hlava", cap, (-.24, -.22, .58), (.24, .24, .96), VL, .014)
    p.uzel("v_vlasy", (0, -.04, .860), "hlava"); g = un(.03, *[cara([(x*.75, -.02, .872), (x*1.02, -.105, .868), (x*1.12+.016, -.150, .822+.010*math.cos(i*2.2))], [.034, .036, .014], .02) for i, x in enumerate((-.118, -.066, -.012, .042, .096))], *[cara([(x, y, .885), (x*1.15, y+.008, .905), (x*1.3+.012, y+.014, .930)], [.036, .028, .010], .02) for x, y in ((-.07, .02), (.00, .035), (.07, .015), (-.03, .09), (.05, .09))]); hl(p, "v_vlasy", g, (-.24, -.22, .76), (.24, .18, .98), VL, .013)
    t = trup(p, "#2f6fd8", "#f4f6fa"); krk_k(p, K)
    for x, z, r in ((0, .398, .024), (-.030, .427, .0115), (-.010, .440, .0115), (.012, .440, .0115), (.032, .427, .0115)): tvar(p, t, x, z, r, r*.88, "#9fd0ff", .004, "telo", 14, 2)
    for x in (-.055, .035): tvar(p, t, x, .296, .021, .008, "#3a5f8f", .004, "telo", 12, 1); p.dej("telo", nalep(t, [(x-.004, .300), (x+.010, .300), (x+.006, .317)], .004, 1), ploch("#3a5f8f"), M, 0); p.dej("telo", nalep(t, [(x+.018, .296), (x+.031, .305), (x+.030, .287)], .004, 1), ploch("#3a5f8f"), M, 0)
    ruce(p, KU); boty(p, "#9c958f", "#5d5854", r=.95); p.hotovo(ao=.35, strop=9000)
def anicka():
    """Prostřední: medové rozpuštěné vlasy, zasněná, tričko s laňkou."""
    p = zaklad(); f = hlava_t(.180, .166, .165); KU = "#fbd0ae"; K = mal(KU, "#efac88", sum_=0, z=(.55, .80)); hl(p, "hlava", f, (-.24, -.22, .52), (.24, .22, .94), K); oblicej(p, f, z=.726, r=.028, rz=.042, sir=.032, usmev=[(-.034, .008), (-.016, -.004), (.016, -.004), (.034, .008)], nos="#f8ae8c", lice="#ff9484")
    for s in (1, -1): p.dej("hlava", obly_pas(f, [(s*.050, .796), (s*.076, .803), (s*.102, .792)], [.004, .0065, .003], .004, seg=6, n=3), ploch("#a8763c"), M, 0)
    VL = mal("#dba052", "#b57a35", "#eec07a", sum_=0, z=(.45, .98)); cap = cepice_v(f, .022, un(.02, ell((.052, -.205, .690), (.118, .145, .135)), ell((-.052, -.205, .690), (.118, .145, .135)), ell((0, -.20, .660), (.155, .150, .100))), (0, 0, .62), (0, .35, -1)); hl(p, "hlava", cap, (-.24, -.22, .54), (.24, .24, .97), VL, .014)
    p.uzel("v_vlasy", (0, .06, .760), "hlava"); g = un(.035, *[cara([(x, .110, .790), (x*1.28, .135, .640), (x*1.36+.012*(i % 2), .120, .500), (x*1.22+.02*(-1)**i, .100, .415+.018*(i % 2))], [.075, .078, .062, .020], .02) for i, x in enumerate((-.110, -.040, .040, .110))]); hl(p, "v_vlasy", g, (-.26, -.02, .36), (.26, .26, .90), VL, .016)
    for s, n in ((1, "l"), (-1, "p")):
        c = v3((s*.165, -.005, .760)); p.uzel("v_pramen_"+n, c, "hlava"); g = cara([c+[0, .02, .03], c+[s*.026, -.014, -.090], c+[s*.022, -.034, -.200], c+[s*.002, -.044, -.285]], [.040, .046, .038, .012], .015); hl(p, "v_pramen_"+n, g, c+[-.09, -.12, -.33], c+[.11, .09, .10], VL, .014)
    t = trup(p, "#a9cdf6", "#d62f6c"); krk_k(p, K)
    for s in (1, -1): p.dej("telo", nalep(t, [(s*.012, .420), (s*.030, .452), (s*.050, .450), (s*.036, .414)], .004, 2), ploch("#c98a52"), M, 0)
    tvar(p, t, 0, .404, .033, .030, "#dca066", .006, "telo", 18, 2); tvar(p, t, 0, .384, .020, .017, "#fff6e6", .009, "telo", 14, 1); tvar(p, t, 0, .390, .0075, .0055, "#4a2f2a", .012, "telo", 10, 1)
    for s in (1, -1): tvar(p, t, s*.016, .409, .0058, .0082, "#3a2530", .010, "telo", 10, 1)
    for s in (1, -1): p.dej("telo", elip((s*.104, .0, .452), (.042, .050, .030), sub=2), mal("#eef4ff", sum_=0), M, 0)
    ruce(p, KU); boty(p, "#ff8fb4"); p.hotovo(ao=.35, strop=9000)
def lucinka():
    """Nejstarší: dlouhé rovné vlasy s pramenem přes rameno, klidný úsměv, tílko se zmrzlinou."""
    p = zaklad(); f = hlava_t(.172, .162, .168, .726); KU = "#fcd2b2"; K = mal(KU, "#f0ae8b", sum_=0, z=(.55, .80)); hl(p, "hlava", f, (-.24, -.22, .52), (.24, .22, .95), K); oblicej(p, f, z=.728, r=.026, rz=.036, sir=.034, usmev=[(-.024, -.004), (-.004, -.006), (.018, .000), (.036, .013)], nos="#f9b190", lice="#ff9c8e")
    p.dej("hlava", obly_pas(f, [(-.106, .782), (-.076, .790), (-.050, .782)], [.004, .007, .004], .004, seg=6, n=3), ploch("#8a6238"), M, 0); p.dej("hlava", obly_pas(f, [(.050, .792), (.078, .803), (.106, .793)], [.004, .007, .004], .004, seg=6, n=3), ploch("#8a6238"), M, 0)
    hl(p, "hlava", ell((-.172, -.002, .705), (.026, .030, .040)), (-.23, -.06, .64), (-.12, .06, .77), "#f6bd9b", .013); p.dej("hlava", elip((-.186, -.012, .660), (.012, .012, .012), sub=1), mal("#ffd23f", sum_=0), M, 0)
    VL = mal("#c29058", "#99683a", "#dcb280", sum_=0, z=(.35, .98)); cap = cepice_v(f, .020, un(.02, ell((-.060, -.200, .700), (.135, .145, .140)), ell((.080, -.205, .680), (.090, .140, .120)), ell((-.20, -.02, .690), (.060, .070, .070))), (0, 0, .62), (0, .35, -1)); hl(p, "hlava", cap, (-.24, -.22, .54), (.24, .24, .98), VL, .014)
    p.uzel("v_vlasy", (0, .06, .760), "hlava"); g = un(.03, *[cara([(x, .105, .800), (x*1.18, .130, .620), (x*1.12, .115, .440), (x*.95, .098, .300)], [.070, .070, .056, .024], .02) for x in (-.105, -.036, .036, .105)]); hl(p, "v_vlasy", g, (-.24, -.02, .24), (.24, .25, .92), VL, .016)
    c = v3((.158, -.020, .770)); p.uzel("v_pramen", c, "hlava"); g = cara([c+[-.03, -.03, .06], c+[.020, -.045, -.070], c+[.000, -.075, -.220], c+[-.050, -.100, -.350], c+[-.066, -.100, -.450]], [.036, .046, .040, .034, .012], .015); hl(p, "v_pramen", g, c+[-.16, -.18, -.50], c+[.11, .08, .15], VL, .014)
    t = trup(p, "#f58fc0", "#3b3444"); krk_k(p, K)
    for i in range(16): a = i/16*2*math.pi; p.dej("telo", elip((math.sin(a)*.060, -math.cos(a)*.058, .500), (.013, .013, .013), sub=1), ploch(["#ff5a5a", "#ffc93c", "#5cc46a", "#4aa3f0"][i % 4]), M, 0)
    p.dej("telo", nalep(t, [(-.036-.015, .404), (-.036+.015, .404), (-.036, .366)], .004, 2), ploch("#f2b25c"), M, 0); tvar(p, t, -.036, .414, .019, .017, "#c9f2ea", .006, "telo", 14, 2)
    ruce(p, KU, .044); boty(p, "#ff7fae", "#8a4a66"); p.hotovo(ao=.35, strop=9000)
if __name__ == "__main__": bezi({f.__name__: f for f in (kubik, anicka, lucinka)})
