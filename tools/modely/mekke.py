"""Měkké postavy: málo dílů, oblé tvary, čisté barvy. Pohyb a končetiny dělá hra (scripts/mekky.gd).
Uzly: telo (pánev, tělo od z=0 do .23), hlava (krk), oko_*, rad_* (smějící se oko), usta, klobouk, cupryna, dlan_* (zápěstí), bota_* (kotník), v_* = pružné přívěsky."""
from postavy_lib import *
M = "hladka.ciste"; TMA = "#2b2030"
import lib
HM = {k: "lesk.inkoust" for k in ("kanka", "velka_kanka", "letavka", "pichlous", "plivnik", "tlustokanka", "kalamarnik")} | {"rampouch": "lesk.krystal", "srdce_led": "lesk.krystal", "brcal": "vlna.plst", "vahadlo": M}
def hl(p, uz, f, lo, hi, c, res=.016, dec=.35, stin=.35, m=None):
    """m neuvedeno = hmota postavy: plst, inkoust nebo led."""
    p.dej(uz, sit(f, lo, hi, res, dec), c if callable(c) else mal(c, sum_=0), m or HM.get(lib.TED, "vlna.plst"), stin)
def zaklad(krk=.52, vrch=.96):
    p = Postava(); p.uzel("telo", (0, 0, .27)); p.uzel("hlava", (0, 0, krk)); p.uzel("klobouk", (0, .01, vrch), "hlava"); p.uzel("cupryna", (0, .01, vrch), "hlava")
    for s, n in ((1, "l"), (-1, "p")): p.uzel("dlan_"+n, (s*.165, 0, .275)); p.uzel("bota_"+n, (s*.072, 0, .045))
    return p
PLST = "vlna.plst"; PLET = "vlna.plet"; PRIZE = "vlna.prize"; HL = "vlna.plst.hladke"
def ruce(p, c, r=.047):
    """Palčák z plsti: oblá dlaň s palcem."""
    for s, n in ((1, "l"), (-1, "p")): q = v3((s*.165, 0, .275)); f = un(.018, ell(q+[0, -.004, -.030], (r*.90, r, r*1.05)), kap(q+[-s*.010, -.026, -.016], q+[-s*.016, -.052, -.036], .017, .016)); hl(p, "dlan_"+n, f, q-.1, q+.1, c, .013, .45, 0, PLST)
def boty(p, c, podr="#fff4df", r=1., ponozka="#ffffff"):
    """Kotníkové boty: kulatá špička, vysoká podrážka, ohrnutá pletená ponožka, tkaničky z příze."""
    for s, n in ((1, "l"), (-1, "p")):
        x = s*.072; f = un(.03, ell((x, -.036, .046), v3((.056, .084, .046))*r), ell((x, .004, .064), v3((.049, .050, .050))*r)); f = pru(.006, f, lambda P: -P[:, 2]+.012); hl(p, "bota_"+n, f, (x-.08, -.14, -.01), (x+.08, .08, .14), c, .012, .5, 0, PLST)
        pod = pru(.008, un(.02, ell((x, -.036, .016), v3((.062, .092, .05))*r), ell((x, .006, .016), v3((.055, .058, .05))*r)), lambda P: P[:, 2]-.026, lambda P: -P[:, 2]+.001); hl(p, "bota_"+n, pod, (x-.09, -.16, -.01), (x+.09, .09, .05), podr, .012, .5, 0, HL)
        p.dej("bota_"+n, hadice([(x+math.sin(a)*.047, .004-math.cos(a)*.047, .108) for a in np.linspace(0, 2*math.pi, 17)], .015, 8, 1, False, konec=False), mal(ponozka, sum_=0), PLET, 0)
        for k in (0, 1): z = .088-k*.018; y = -.050-k*.024; p.dej("bota_"+n, prize([(x-.028, y+.012, z-.010), (x, y, z+.004), (x+.028, y+.012, z-.010)], .0060, 6), mal("#fffaf0", sum_=0), "vlna.prize.hladke", 0)
def tvar(p, f, x, z, rx, rz, c, off, uz="hlava", n=18, k=3, **kw): p.dej(uz, nalep(f, kruh(x, z, rx, rz, n), off, k, **kw), ploch(c), M, 0)
def oblicej(p, f, x=.074, z=.722, r=.036, rz=.046, uz=-.074, duhovka="#7a4a24", sir=.034, oboci="#a8763c", obo=(.0, .0), usmev=None, rasy=0, nos="#f2a487", vyr=.0):
    """Skleněné knoflíkové oči zasazené do plsti, vyšívaná pusa a obočí z příze."""
    n0 = lambda q: gradient(f, A([q]))[0]
    for s, n in ((1, "l"), (-1, "p")):
        c = paprsek(f, A([[s*x, -1.5, z]]), A([[0, 1., 0]]))[0]; N = n0(c); N = norm(N+v3((0, -.55, 0))); H = norm(np.cross([0, 0, 1], N)); H = H if H[0] > 0 else -H; U = np.cross(H, N); U = U if U[2] > 0 else -U
        p.uzel("oko_"+n, c, "hlava"); b = koule(3); V = c-N*.012+np.outer(b.V[:, 0], H)*r+np.outer(b.V[:, 2], U)*rz+np.outer(b.V[:, 1], N)*.026*-1
        D = L3("#120c14"); I = L3(duhovka); q = b.V; rr = np.sqrt((q[:, 0]/.80)**2+((q[:, 2]+.04)/.84)**2); k = (hlad(1.08, .86, rr)*hlad(.42, .56, rr)*(.30+.70*hlad(.45, -.75, q[:, 2])))[:, None]; B = D*(1-k)+I*1.25*k
        S = Sit(V, b.F).ven(); p.dej("oko_"+n, S, lambda P, N_, B=B: np.clip(B, 0, 1), "lesk.oko", 0)
        for hx, hz, hr in ((.32, .40, .25), (-.34, -.42, .13)): q = c+H*(r*hx)+U*(rz*hz)+N*.0135; p.dej("oko_"+n, Sit(q+np.outer(b.V[:, 0], H)*r*hr+np.outer(b.V[:, 2], U)*r*hr*1.1+np.outer(b.V[:, 1], N)*.004, b.F).ven(), ploch("#ffffff"), M+".svit", 0)
        p.dej("hlava", obly_pas(f, [(s*x+math.cos(a)*r*1.10, z+math.sin(a)*rz*1.08) for a in np.linspace(-.35*math.pi, 1.35*math.pi, 13)][:: 1], [.004]+[.0075]*11+[.004], .001, seg=7, n=2), mal("#e9a98a", sum_=0), HL, 0)
        for i in range(rasy): a = math.radians(38+i*24) if s > 0 else math.radians(142-i*24); q0 = (s*x+math.cos(a)*r*1.12, z+math.sin(a)*rz*1.10); q1 = (s*x+math.cos(a)*r*1.62, z+math.sin(a)*rz*1.50); P0 = [paprsek(f, A([[q[0], -1.5, q[1]]]), A([[0, 1., 0]]))[0]+v3((0, -.012-.008*w, 0)) for w, q in enumerate((q0, q1))]; p.dej("oko_"+n, hadice([P0[0], (P0[0]+P0[1])/2+[0, -.004, -.002], P0[1]], [.0055, .0045, .0015], 5, 3), ploch(TMA), M, 0)
        p.uzel("rad_"+n, c, "hlava"); p.dej("rad_"+n, obly_pas(f, [(s*x-r*1.2, z-rz*.30), (s*x-r*.62, z+rz*.36), (s*x, z+rz*.56), (s*x+r*.62, z+rz*.36), (s*x+r*1.2, z-rz*.30)], .0110, .004, seg=7, n=3), ploch(TMA), HL, 0)
        o0, o1 = obo; p.dej("hlava", obly_pas(f, [(s*(x-.034), z+rz+.020+o0), (s*(x+.002), z+rz+.034+(o0+o1)/2), (s*(x+.036), z+rz+.020+o1)], [.006, .0105, .005], .005, seg=7, n=3), mal(oboci, sum_=0), PLST, 0)
    q = paprsek(f, A([[0, -1.5, z-.036]]), A([[0, 1., 0]]))[0]; p.dej("hlava", elip(q+[0, -.006, 0], (.024, .022, .020), sub=3), mal(nos, sum_=0), PLST, 0)
    if usmev: p.uzel("usmev", (0, 0, 0), "hlava"); p.dej("usmev", obly_pas(f, [(a, z+uz+b) for a, b in usmev], [.004]+[.0068]*(len(usmev)-2)+[.004], .004, seg=6, n=3), ploch("#8a3440"), HL, 0)
    zu = z+uz; c = paprsek(f, A([[0, -1.5, zu]]), A([[0, 1., 0]]))[0]; p.uzel("usta", c, "hlava"); a = np.linspace(0, np.pi, 11); O = [(sir*math.cos(t), zu-.050*math.sin(t)**.8) for t in a]; O = O+[(-sir*.5, zu+.004), (sir*.5, zu+.004)]
    p.dej("usta", nalep(f, O, .006, 3), ploch("#6b1c30"), M, 0); p.dej("usta", nalep(f, kruh(0, zu-.036, sir*.60, .014, 12), .0085, 1), ploch("#ff8b8b"), M, 0); p.dej("usta", nalep(f, [(-sir*.62, zu-.001), (sir*.62, zu-.001), (sir*.50, zu-.013), (-sir*.50, zu-.013)], .0088, 1), ploch("#fffaf0"), M, 0)
HS = v3((0, .005, .725))
def hlava_t(rx=.196, ry=.178, rz=.172, z=.725, br=.0):
    """Hlava jako plstěná koule: plné tváře, malá brada."""
    return un(.07, ell((0, 0, z+.012), (rx, ry, rz)), ell((0, -.022, z-.062), (rx*(.96+br), ry*.95, rz*.66)))
def kuze(c="#f8c9a6", lice="#f27f72", z=.655, x=.112):
    """Plst pleti: růžové tváře, teplejší brada a nos, světlejší čelo."""
    return mal(c, "#eba886", "#fdd9ba", sum_=.03, z=(.53, .92), skvrny=[((s*x, -.150, z), (.062, .10, .046), lice, .75) for s in (1, -1)]+[((0, -.19, z+.03), (.05, .06, .04), "#f0957f", .35)])
def usi(p, K, x=.190, z=.700, r=1.): 
    for s in (1, -1): hl(p, "hlava", roz(.012, ell((s*x, .012, z), v3((.028, .034, .044))*r), ell((s*(x+.018), -.012, z), v3((.018, .020, .026))*r)), (s*x-.07, -.06, z-.08), (s*x+.07, .08, z+.08), K, .012, m=PLST)
def smer(th, fi, osa=(0, .34, 1)):
    """Směr z hlavy: th úhel od temene (stupně), fi kolem temene (0 vpředu, 90 levá strana postavy)."""
    o = norm(v3(osa)); e = norm(v3((0, -1, 0))-o*(o @ v3((0, -1, 0)))); q = np.cross(o, e); q = q if q[0] > 0 else -q; t, a = math.radians(th), math.radians(fi); return norm(o*math.cos(t)+(e*math.cos(a)+q*math.sin(a))*math.sin(t))
def na_hlave(f, th, fi, off, osa=(0, .34, 1)): d = smer(th, fi, osa); return paprsek(f, A([HS+d*1.2]), A([-d]), 1.4)[0]+d*off
def podklad(p, f, c, tl, vyrez, dole):
    """Plstěný podklad pod vlasy: tmavší, drží tvar účesu."""
    cap = pru(.02, nafoukni(f, tl), lambda P: -vyrez(P), rov((0, 0, dole), (0, .30, -1))); hl(p, "hlava", cap, (-.26, -.24, .50), (.26, .26, .98), c, .015, .4, .2, PLST)
def barvy_v(c, n, rozptyl=.10, seed=1): r = np.random.default_rng(seed); C = L3(c); return [ploch(np.clip(C*(1+(r.random()-.5)*2*rozptyl)*[1, 1+(r.random()-.5)*.06, 1+(r.random()-.5)*.14], 0, 1)) for _ in range(n)]

def trup(p, tricko, kratasy, sirka=1., delka=.318):
    """Volné pletené tričko přes plstěné kraťasy. Vrací tvar trička pro nášivky."""
    ka = un(.03, ell((0, .002, .318), (.108, .094, .070)), ell((.052, 0, .282), (.060, .070, .050)), ell((-.052, 0, .282), (.060, .070, .050))); hl(p, "telo", ka, (-.15, -.13, .20), (.15, .13, .42), kratasy, .014, .5, m=PLST)
    f = un(.04, kap((0, 0, .372), (0, 0, .380), .122*sirka, .118*sirka), ell((0, 0, .430), (.112*sirka, .088, .066)), kap((0, 0, .44), (0, 0, .488), .070, .056)); f = pru(.012, f, lambda P: -(P[:, 2]-delka))
    hl(p, "telo", f, (-.17, -.16, .28), (.17, .16, .56), tricko, .012, .6, m=PLET)
    rad = lambda a: paprsek(f, A([[math.sin(a)*.5, -math.cos(a)*.5, delka+.016]]), A([[-math.sin(a), math.cos(a), 0]]))[0]
    L = [rad(a) for a in np.linspace(0, 2*math.pi, 33)]; L[-1] = L[0]; p.dej("telo", hadice(L, .015, 8, 1, False, 1.1, nor=(0, 0, 1), konec=False), mal(tricko if isinstance(tricko, str) else "#ffffff", sum_=0), PLET, 0); return f
def nasivka(p, f, O, c, off=.006, uz="telo", steh=None, k=3):
    """Plstěná nášivka se stehy po obvodu."""
    p.dej(uz, nalep(f, O, off, k, hloub=off*1.2), ploch(c), HL, 0)
    if steh:
        O = A(O, float); c0 = O.mean(0); Q = c0+(O-c0)*.86; Z = np.vstack([Q, Q[:1]]); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Z, axis=0), axis=1))]; n = max(6, int(d[-1]/.017))
        for i in range(n): a, b = (np.array([np.interp((i+q)/n*d[-1], d, Z[:, w]) for w in (0, 1)]) for q in (.18, .70)); p.dej(uz, obly_pas(f, [tuple(a), tuple(b)], .0028, off+.001, seg=4, n=1), ploch(steh), HL, 0)
def sala(p, c):
    """Pletený nákrčník; volný konec šály dokresluje hra (Mekky)."""
    for z, r, R in ((.490, .034, .084), (.528, .031, .080)): p.dej("telo", hadice([(math.sin(a)*R, -math.cos(a)*R*.94-.006, z+.010*math.cos(a+z*40)) for a in np.linspace(0, 2*math.pi, 25)], r, 10, 1, False, .85, nor=(0, 0, 1), konec=False), mal(c, sum_=0), "vlna.plocha", 0)
    p.dej("telo", elip((.052, -.070, .492), (.036, .030, .034), sub=3), mal(c, sum_=0), "vlna.plocha", 0); p.uzel("sala", (.070, -.070, .490), "telo")

def kubik():
    """Nejmenší: rozcuchané krátké vlasy z příze, odhodlaný, modré tričko s tlapkou, bílé kraťasy se žraloky, oranžová šála."""
    p = zaklad(); f = hlava_t(.198, .180, .170, br=.02); K = kuze(); hl(p, "hlava", f, (-.26, -.24, .50), (.26, .24, .96), K, .015, .5, m=PLST); usi(p, "#f0ae8a")
    oblicej(p, f, z=.716, r=.037, rz=.046, uz=-.076, duhovka="#4d86c9", sir=.032, usmev=[(-.030, .000), (-.010, -.006), (.014, -.004), (.032, .008)], oboci="#c9954a", obo=(-.012, .004))
    podklad(p, f, "#c98f42", .012, un(.03, ell((0, -.22, .722), (.205, .165, .150)), ell((.21, -.03, .66), (.07, .10, .09)), ell((-.21, -.03, .66), (.07, .10, .09))), .640)
    p.uzel("v_vlasy", (0, .0, .880), "hlava"); R = np.random.default_rng(4); n = 0
    for th0, poc, dl in ((4, 7, 34), (26, 14, 40), (48, 20, 38), (70, 20, 32), (92, 15, 26)):
        for i in range(poc):
            fi = i/poc*360+th0*3.1+R.uniform(-6, 6); konec = th0+dl; vp = abs((fi+180) % 360-180); st = 1-hlad(40, 70, vp)
            if st > .5 and konec > 66: konec = 74+R.uniform(0, 9)
            if 60 < vp < 112 and konec > 88: konec = 84
            if th0 >= 66 and st > .3 or (th0 >= 85 and vp < 118): continue
            tw = R.uniform(8, 26); zv = R.uniform(.016, .036) if konec < 80 or st > .5 else R.uniform(.006, .016)
            P = [na_hlave(f, th0+(konec-th0)*t, fi+tw*t*t, .016+.010*math.sin(t*math.pi)+zv*t**3) for t in np.linspace(0, 1, 5)]; r = R.uniform(.0165, .0205); n += 1
            p.dej("v_vlasy" if th0 < 20 else "hlava", prize(P, [r*.9, r*1.05, r, r*.8, r*.42]), barvy_v("#eebe66", 1, .13, n)[0], PRIZE, .55)
    for i, (x, y, dx) in enumerate(((-.02, .03, -.06), (.03, .05, .05), (.00, .00, .02), (-.05, .06, -.09))): c = na_hlave(f, 6, 0, .0)+[x, y, 0]; p.dej("v_vlasy", prize([c, c+[dx*.3, .004, .045], c+[dx, .000, .078], c+[dx*1.7, -.012, .082]], [.019, .019, .015, .007]), barvy_v("#f7cf80", 1, .08, 70+i)[0], PRIZE, .3)
    t = trup(p, "#2f6fd8", mal("#f4f6fa", sum_=0), 1.04); sala(p, "#ff9a2e")
    for x, z, r in ((0, .392, .029), (-.037, .424, .0135), (-.013, .440, .0140), (.013, .440, .0140), (.037, .424, .0135)): nasivka(p, t, kruh(x, z, r, r*.88, 16), "#bfe2ff", .006, steh="#5d8fd0" if r > .02 else None)
    ruce(p, K); boty(p, "#e2574c", "#fff4df", .98, "#bfe2ff"); p.hotovo(ao=.45, strop=26000)
def anicka():
    """Prostřední: rozpuštěné medové vlasy po bradu, zasněná, bledě modré tričko s laňkou, malinová šála."""
    p = zaklad(); f = hlava_t(.192, .175, .170); K = kuze(); hl(p, "hlava", f, (-.26, -.24, .50), (.26, .24, .96), K, .015, .5, m=PLST)
    oblicej(p, f, z=.718, r=.038, rz=.050, uz=-.078, duhovka="#8a5a2c", sir=.033, usmev=[(-.036, .010), (-.016, -.005), (.016, -.005), (.036, .010)], oboci="#9c6a34", obo=(.004, .000), rasy=2)
    podklad(p, f, "#9c6a30", .014, un(.02, ell((.055, -.225, .705), (.128, .160, .158)), ell((-.055, -.225, .705), (.128, .160, .158))), .60)
    R = np.random.default_rng(9); OS = (.05, .12, 1); n = 0
    for vr, (off, r0, z1) in enumerate(((.016, .021, .545), (.036, .019, .575))):
        for i in range(30 if vr == 0 else 22):
            u = (i+.5*vr)/(30 if vr == 0 else 22); fi = 50+u*260+R.uniform(-3, 3)
            if vr == 1 and (fi < 62 or fi > 298): continue
            P = [na_hlave(f, th, fi+(1-min(1, abs(fi-180)/130))*0, off+.004*math.sin(th*.05), OS) for th in (6+vr*8, 28, 52, 78)]; q = P[-1]; d = norm(v3((q[0], q[1]-.005, 0))); zk = z1-.045*(1-abs(fi-180)/130)+R.uniform(-.012, .012)
            P += [q+d*.012+[0, 0, -.070], v3((*(q[:2]+d[:2]*.018), (q[2]-.07+zk)/2)), v3((*(q[:2]+d[:2]*(.010+.010*vr)), zk+.02)), v3((*(q[:2]-d[:2]*.030), zk-.012))]; n += 1; r = r0*R.uniform(.9, 1.12)
            u_ = "hlava" if vr == 0 else ("v_vlasy" if 110 < fi < 250 else "v_pramen_l" if fi < 180 else "v_pramen_p")
            if u_ not in p.u: p.uzel(u_, {"v_vlasy": (0, .10, .80), "v_pramen_l": (.17, .0, .80), "v_pramen_p": (-.17, .0, .80)}[u_], "hlava")
            p.dej(u_, prize(P, [r*.8, r, r, r, r*1.02, r, r*.6], 7, .018), barvy_v("#cf9142", 1, .13, n)[0], PRIZE, .55)
    for i, (fi, th1, tw) in enumerate(((26, 64, 22), (12, 60, 26), (0, 62, 14), (-10, 63, -10), (-22, 61, -22), (-34, 65, -20), (40, 70, 20), (-48, 72, -14))): P = [na_hlave(f, 6+(th1-6)*t, fi+tw*t*t, .020+.012*math.sin(t*3.1), OS) for t in np.linspace(0, 1, 5)]; p.dej("hlava", prize(P, [.016, .021, .021, .017, .008]), barvy_v("#dba052", 1, .10, 80+i)[0], PRIZE, .5)
    c = na_hlave(f, 52, 58, .052, OS); hl(p, "hlava", un(.004, *[ell(c+[math.cos(a)*.020, -.006, math.sin(a)*.020], (.0155, .010, .0155)) for a in np.linspace(0, 2*math.pi, 5, endpoint=False)]), c-.05, c+.05, "#ff5f86", .008, .6, 0, HL); p.dej("hlava", elip(c+[0, -.014, 0], (.011, .008, .011), sub=2), mal("#ffd24a", sum_=0), "lesk.glazura", 0)
    t = trup(p, "#9cc6f5", mal("#d62f6c", sum_=0)); sala(p, "#e23b6d")
    for s in (1, -1): nasivka(p, t, [(s*.012, .424), (s*.030, .458), (s*.054, .454), (s*.038, .414)], "#b87840", .005, k=2)
    nasivka(p, t, kruh(0, .400, .038, .034, 18), "#dca066", .007, steh="#8a5a30"); nasivka(p, t, kruh(0, .382, .021, .017, 14), "#fff6e6", .011, k=1)
    for x, z, r in ((0, .388, .007), (.017, .408, .0072), (-.017, .408, .0072)): p.dej("telo", elip(paprsek(t, A([[x, -1.5, z]]), A([[0, 1., 0]]))[0]+[0, -.013, 0], (r, .005, r), sub=2), ploch("#2a1620"), "lesk.oko", 0)
    ruce(p, K); boty(p, "#7a4fc0", "#fff4df", .96, "#ffd0e0"); p.hotovo(ao=.45, strop=34000)
def lucinka():
    """Nejstarší: vysoký culík z dlouhé příze, klidný úsměv, růžové tričko se zmrzlinou, tyrkysová šála."""
    p = zaklad(); f = hlava_t(.184, .170, .172, .728, br=-.02); K = kuze(); hl(p, "hlava", f, (-.26, -.24, .50), (.26, .24, .97), K, .015, .5, m=PLST); usi(p, "#f0b08c", .180, .706, .95)
    for s in (1, -1): p.dej("hlava", elip((s*.200, -.002, .655), (.013, .013, .013), sub=2), mal("#ffcf3a", sum_=0), "lesk.kov", 0)
    oblicej(p, f, z=.724, r=.036, rz=.046, uz=-.078, duhovka="#4f8f6a", sir=.035, usmev=[(-.028, .000), (-.006, -.007), (.018, -.002), (.038, .014)], oboci="#b0803e", obo=(.000, .004), rasy=2)
    podklad(p, f, "#b98238", .012, un(.02, ell((0, -.225, .705), (.180, .165, .165)), ell((.20, -.05, .66), (.06, .09, .09)), ell((-.20, -.05, .66), (.06, .09, .09))), .60)
    UZ = HS+v3((0, .135, .190)); p.uzel("v_culik", UZ, "hlava"); R = np.random.default_rng(6)
    for i in range(34):
        fi = 28+i/33*304; vp = abs(fi-180); th = 74 if vp > 100 else 74+(100-vp)*.34
        d0 = smer(th, fi, (0, 0, 1)); s0 = paprsek(f, A([HS+d0*1.2]), A([-d0]), 1.4)[0]+d0*.014; P = []
        for t in np.linspace(0, 1, 6): q = s0*(1-t)+(UZ+v3((0, .0, -.010)))*t; d = norm(q-HS); P.append(paprsek(f, A([HS+d*1.2]), A([-d]), 1.4)[0]+d*(.016+.016*t))
        r = .0185*R.uniform(.92, 1.08); p.dej("hlava", prize(P, [r*.7, r, r, r*.95, r*.8]), barvy_v("#e6b45e", 1, .11, i)[0], PRIZE, .5)
    p.dej("hlava", hadice([UZ+v3((math.cos(a)*.040, -.010+math.sin(a)*.028, math.sin(a)*.040)) for a in np.linspace(0, 2*math.pi, 17)], .018, 9, 1, False, konec=False), mal("#22c3b4", sum_=0), "vlna.plocha", 0)
    for i in range(22):
        a = i*2.4; q = .040*math.sqrt((i+.5)/22); o = v3((math.cos(a)*q, 0, math.sin(a)*q)); L = R.uniform(.86, 1.06); w = 1.9
        P = [UZ+o*.5+[0, .0, 0], UZ+o*1.1+[0, .058, .038], UZ+o*w+[0, .118, .000], UZ+o*w*1.15+[0, .142, -.130*L], UZ+o*w+[0, .128, -.290*L], UZ+o*w*.72+[0, .092, -.430*L], UZ+o*.5+[0, .076, -.520*L]]; r = .0195*R.uniform(.9, 1.1); p.dej("v_culik", prize(P, [r*.8, r, r*1.05, r, r*.95, r*.8, r*.45], 7, .020), barvy_v("#eabb68", 1, .12, 40+i)[0], PRIZE, .5)
    for i, (s, fi, th1) in enumerate(((1, 46, 84), (1, 60, 98), (-1, 46, 78), (-1, 58, 94), (1, 24, 64), (-1, 14, 60), (1, 8, 62), (-1, 34, 66), (1, 38, 70), (-1, 2, 63))):
        P = [na_hlave(f, 14+(th1-14)*t, s*(fi*.55+fi*.55*t), .022+.012*math.sin(t*3.1), (0, .1, 1)) for t in np.linspace(0, 1, 5)]
        if fi > 40: q = P[-1]; P += [q+[s*.008, -.010, -.050], q+[s*.000, -.012, -.105]]
        p.dej("hlava", prize(P, [.013, .017, .017, .015, .006]), barvy_v("#eec071", 1, .08, 90+i)[0], PRIZE, .5)
    t = trup(p, "#f58fc0", mal("#3b3444", sum_=0), .96); sala(p, "#1fbfae")
    nasivka(p, t, [(-.026, .398), (.026, .398), (0, .338)], "#e8a552", .006, k=2, steh="#b5732c"); nasivka(p, t, kruh(-.013, .414, .021, .019, 14), "#c9f2ea", .009, k=2); nasivka(p, t, kruh(.014, .414, .021, .019, 14), "#fff3d6", .010, k=2); nasivka(p, t, kruh(0, .432, .020, .018, 14), "#ff6f8f", .012, k=2)
    ruce(p, K, .044); boty(p, "#ffc52e", "#fff4df", .96, "#c9f2ea"); p.hotovo(ao=.45, strop=34000)
if __name__ == "__main__": bezi({f.__name__: f for f in (kubik, anicka, lucinka)})
