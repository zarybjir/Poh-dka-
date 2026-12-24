"""Inkoustoví nepřátelé: kanka, letavka, pichlous, plivnik, tlustokanka, kalamarnik, velka_kanka."""
from postavy_lib import *
from postavy import ust
K1, K2, K3, LESK = "#261d49", "#3a2d7a", "#5646a4", "#b7acf7"; ZL = "#f0ab2a"
def inkoust(z=None, c=K2, spod=K1, vrch=K3, sila=.45):
    """Lesklý inkoust: tmavý základ, měkký fialový odlesk shora zepředu a modrý lem dole."""
    S = norm(v3((-.45, -.55, .70)))
    def fn(P, N, C): k = hlad(.62, .98, N @ S)[:, None]*sila; r = hlad(.35, -.5, N[:, 2])[:, None]*.35; return C*(1-k)+L3("#7f6cd8")*k+L3("#3c55b8")*r*.45
    return mal(c, spod, vrch, z=z, sum_=.05, fr=5, fn=fn)
def lesk(p, uz, f, x, z, r, rot=28, stred=None, smer=(0, -1, 0), b=LESK):
    p.dej(uz, nalep(f, kruh(x, z, r*.46, r, 16, rot, 2.3), r*.08, 2, smer, stred), ploch(b), "hladka.ciste", 0)
    a = math.radians(rot); p.dej(uz, nalep(f, kruh(x+math.sin(a)*r*1.62, z-math.cos(a)*r*1.62, r*.30, r*.34, 10), r*.08, 1, smer, stred), ploch(b), "hladka.ciste", 0)
def louze(R, r, n, seed=0, y=.92):
    """Kapky inkoustu kolem spodku."""
    g = np.random.default_rng(seed); return [ell((R*g.uniform(.86, 1.12)*math.sin(a), -R*y*g.uniform(.86, 1.12)*math.cos(a), r*.38), (r*g.uniform(.8, 1.25), r*g.uniform(.8, 1.25), r*.62)) for a in np.linspace(0, 2*np.pi, n, False)+.3]
def nad_zemi(k, f): return pru(k, f, rov((0, 0, 0), (0, 0, -1)))
def oci(p, f, x, z, r, duh=ZL, rodic="telo", kuze=K2, smer=(.22, -1, .15), rx=None, L={}, P={}, dr=(1, 1), **k):
    """Dvojice očí na tělese f."""
    for s, n in ((1, "l"), (-1, "p")):
        q = r*dr[0 if s > 0 else 1]; c = paprsek(f, A([[s*x, -3, z]]), A([[0, 1., 0]]), 4.)[0]; p.uzel("oko_"+n, c+v3((0, q*.10, 0)), rodic)
        oko(p, "oko_"+n, c+[0, q*.10, 0], q, duh, (rx or .9)*q, (-.10*s, -.05), (s*smer[0], smer[1], smer[2]), .42, kuze=kuze, **({"ocasek": False} | k | (L if s > 0 else P)))
def pusa(p, f, z, s, rodic="telo", **k): c = paprsek(f, A([[0, -3, z]]), A([[0, 1., 0]]), 4.)[0]; p.uzel("usta", c, rodic); ust(p, f, z=z, s=s, uz="usta", linka="#1d1638", **k)

def kanka():
    p = Postava(); p.uzel("telo", (0, 0, 0))
    f = nad_zemi(.02, un(.06, un(.09, ell((0, 0, .20), (.215, .195, .20)), cara([(0, .01, .30), (0, .02, .43), (.03, .03, .535), (.085, .025, .565)], [.13, .062, .036, .022], .03)), obe(0, ell((.215, -.05, .20), (.055, .05, .075), (0, 25, 0))), *louze(.20, .075, 7, 1)))
    p.dej("telo", sit(f, (-.36, -.34, -.02), (.36, .34, .64), .020), inkoust((0, .55))); oci(p, f, .078, .285, .078, sklon=8, vicko=58); pusa(p, f, .165, 1.25, zuby=[(-.022, .008, .016), (.020, .007, .013)]); lesk(p, "telo", f, -.092, .392, .034)
    for x, y, r in ((.30, -.16, .030), (-.31, .06, .024), (.12, .30, .028)): p.dej("telo", elip((x, y, r*.3), (r, r, r*.6), sub=2), inkoust())
    p.hotovo()
def kridlo_net(s, L=.36, H=.27, x0=.12, z0=.36, y0=.03, n=3, tl=.012):
    """Blanité křídlo se zářezy dole: u podél rozpětí, v od dolního okraje nahoru. L = délka, H = hloubka blány."""
    k = L/.36
    def horni(u): return (.10*np.sin(np.pi*np.minimum(u*1.25, 1))*1.1-.055*np.clip(u-.75, 0, 1)*4)*k
    def fn(u, v):
        x = x0+L*u; t = horni(u); sp = -H*(1-u)**.55*(1-.30*np.abs(np.sin(np.pi*n*u)))-.02*k; z = z0+sp+(t-sp)*v; y = y0+(.05*np.sin(np.pi*u)*(1-v)-.02*u)*k; return np.stack([s*x, y, z], 1)
    return plocha(fn, 7*n+1, 6, tl=tl, ven=s), fn, horni
def letavka():
    p = Postava(); p.uzel("telo", (0, 0, .30)); f = un(.05, ell((0, 0, .31), (.150, .140, .150)), ell((0, .01, .20), (.085, .08, .07)), cara([(0, .01, .17), (0, .02, .10), (.012, .03, .06)], [.045, .024, .010], .02))
    for s in (1, -1): f = un(.03, f, roz(.02, cara([(s*.07, .01, .42), (s*.115, .01, .50), (s*.135, .015, .56)], [.055, .036, .010], .02), ell((s*.112, -.045, .49), (.026, .028, .055), (0, s*15, 0))))
    p.dej("telo", sit(f, (-.24, -.2, .02), (.24, .2, .62), .0165), inkoust((.05, .55)))
    for s in (1, -1): p.dej("telo", elip((s*.106, -.004, .485), (.018, .010, .040), (0, s*16, 0), 2), mal("#c66fc0", "#8a4aa0", sum_=0))
    oci(p, f, .068, .335, .072, "#ee6a4a", sklon=4); pusa(p, f, .222, 1.0, zuby=[(-.024, .0065, .021), (.024, .0065, .021)]); lesk(p, "telo", f, -.085, .425, .022)
    for s, n in ((1, "l"), (-1, "p")):
        p.uzel("kridlo_"+n, (s*.125, .03, .36), "telo"); S, fn, ho = kridlo_net(s); bl = lambda P, N, C: C*(1+.5*hlad(.38, .20, P[:, 2]))[:, None]
        p.dej("kridlo_"+n, S, mal("#6a4fb4", "#8b5fc8", "#4a3b96", fn=bl))
        U = np.linspace(0, 1, 9); p.dej("kridlo_"+n, hadice(fn(U, U*0+1), [.030, .026, .022, .018, .012], 7, 2), inkoust())
        for u0, u1 in ((.10, .333), (.22, .667), (.34, .985)): p.dej("kridlo_"+n, hadice([fn(A([u0]), A([1.]))[0], fn(A([(u0+u1)/2]), A([.55]))[0]+[0, -.006, 0], fn(A([u1]), A([.02]))[0]], [.015, .011, .006], 5, 3), inkoust())
        p.dej("kridlo_"+n, elip(fn(A([.40]), A([1.]))[0]+[0, 0, .012], (.018, .018, .026), sub=1), mal("#c66fc0", sum_=0)); 
        for x in (.05,): p.dej("telo", elip((s*x, -.035, .145), (.026, .034, .020), sub=2), inkoust())
    p.hotovo()
def bodlina(a, b, r, c, n=6):
    a = v3(a); b = v3(b); return hadice([a, a+(b-a)*.45+[0, 0, r*.25], b], [r, r*.62, r*.06], n, 3, konec=False)
def pichlous():
    p = Postava(); p.uzel("telo", (0, 0, 0)); f = nad_zemi(.02, un(.05, ell((0, 0, .235), (.205, .195, .200)), *louze(.145, .070, 6, 4))); p.dej("telo", sit(f, (-.3, -.3, -.02), (.3, .3, .5), .020), inkoust((0, .44)))
    C = v3((0, .02, .22)); sp = lambda c: mal(K2, fn=lambda P, N, Q: (lambda t: Q*(1-t)+L3("#f08bb8")*t)(hlad(.215, .325, np.linalg.norm(P-C, axis=1))[:, None]))
    for i in range(46):
        z = 1-(i+.5)/46*1.32; a = i*2.39996; h = math.sqrt(max(0, 1-z*z)); d = v3((h*math.sin(a), -h*math.cos(a), z))
        if d[1] < -.52 and z < .70 or z < -.22: continue
        q = paprsek(f, (C+d)[None], -d[None], 1.)[0]; L = .125+.035*(i % 3 == 0)+.03*max(d[2], 0); p.dej("telo", bodlina(q-d*.03, q+d*L+[0, .02*(1-abs(z)), 0], .038, None), sp(None), stin=.6)
    oci(p, f, .076, .275, .070, "#f0ab2a", vicko=34, sklon=-24, oblouk=.8); pusa(p, f, .150, 1.0, typ="smutny")
    for s in (1, -1): p.dej("telo", elip((s*.085, -.165, .035), (.055, .070, .036), sub=2), inkoust())
    p.hotovo()
def plivnik():
    p = Postava(); p.uzel("telo", (0, 0, 0)); p.uzel("hlava", (0, .03, .47), "telo")
    f = nad_zemi(.015, un(.05, ell((0, 0, .04), (.14, .13, .075)), *louze(.15, .055, 7, 8), cara([(0, 0, .06), (.03, .035, .18), (.025, .055, .31), (0, .035, .46)], [.060, .042, .038, .046], .02)))
    p.dej("telo", sit(f, (-.28, -.28, -.02), (.28, .28, .56), .019), inkoust((0, .5)))
    for s, a, L in ((1, 35, .30), (-1, -25, .27), (1, 150, .22)):
        q = math.radians(a); d = v3((s*math.cos(q), -math.sin(q)*.8, 0)); w = v3((-d[1], d[0], 0)); b0 = v3((.028*s, .03, .15))
        fn = lambda u, v: b0+d*(L*u)[:, None]+w*((v-.5)*.125*np.sin(np.pi*np.minimum(u*.92+.06, 1))**.8)[:, None]+v3((0, 0, 1))*(.42*u*(1-u)*.55-.03*u+.030*abs(v-.5)*2*np.sin(np.pi*np.minimum(u*.92+.06, 1)))[:, None]
        S = plocha(fn, 9, 5, tl=.014); S = S if S.normaly()[22][2] > 0 else plocha(fn, 9, 5, tl=.014, ven=-1); p.dej("telo", S, mal("#4f6fc0", "#34408c", "#7fa0e6"))
    # hlava: baňka s velkou pusou dopředu
    c = v3((0, -.01, .62)); f = un(.03, ell(c, (.150, .150, .145)), ell(c+[0, .10, .0], (.10, .10, .10))); rt = tor((0, 0, 0), .082, .036, None); M = rotm((84, 0, 0)); uc = c+[0, -.135, -.035]; lip = lambda P: rt((P-uc) @ M)
    dira = ell(uc+[0, -.02, 0], (.074, .115, .074)); f2 = roz(.012, un(.03, f, lip), dira); mo = lambda P, N, C: np.where((nafoukni(dira, .006)(P) < 0)[:, None], L3("#8c2f5c")*(1-.6*hlad(uc[1]-.02, uc[1]+.10, P[:, 1]))[:, None], C)
    lp = lambda P, N, C: (lambda k: mo(P, N, C*(1-k)+L3("#e58ad0")*k))(hlad(.035, .0, lip(P))[:, None]*.85)
    p.dej("hlava", sit(f2, (-.25, -.30, .40), (.25, .26, .85), .017), inkoust((.48, .78)) if 0 else (lambda P, N: lp(P, N, inkoust((.48, .78))(P, N)))); p.dej("hlava", elip(uc+[0, .03, -.045], (.045, .055, .022), sub=2), mal("#ef7d9d", sum_=0))
    for i in range(8):
        a = 2*np.pi*i/8+.2; d = v3((math.sin(a), 0, math.cos(a))); w = v3((d[2], 0, -d[0])); b0 = c+[0, .055, 0]; L = .150
        fn = lambda u, v: b0+d*(.105+L*np.sin(u*np.pi/2))[:, None]+w*((v-.5)*.145*okvet(u, .35, .6))[:, None]+v3((0, 1, 0))*(.02-.075*u*u*1.0+.10*u*(1-u)+.028*(2*abs(v-.5))**2)[:, None]
        S = plocha(fn, 8, 5, tl=.016); S = S if S.normaly()[17][1] < 0 else plocha(fn, 8, 5, tl=.016, ven=-1); p.dej("hlava", S, mal("#a355c4" if i % 2 else "#c069c8", fn=lambda P, N, C: C*(.55+.6*hlad(.10, .24, np.hypot(P[:, 0]-c[0], P[:, 2]-c[2])))[:, None]))
    oci(p, f, .060, .715, .058, rodic="hlava", smer=(.25, -1, .45), vicko=44, sklon=-12); p.uzel("usta", uc+[0, -.05, 0], "hlava"); lesk(p, "hlava", f, -.112, .690, .018); p.hotovo()
def tlustokanka():
    p = Postava(); p.uzel("telo", (0, 0, 0))
    f = nad_zemi(.03, un(.10, ell((0, 0, .36), (.50, .44, .36)), ell((0, .0, .66), (.36, .33, .28)), cara([(0, .02, .85), (-.03, .03, 1.0), (-.09, .03, 1.10), (-.17, .02, 1.12)], [.17, .085, .055, .035], .05), obe(0, cara([(.44, -.04, .50), (.55, -.08, .40), (.58, -.13, .28)], [.11, .085, .075], .03)), *louze(.44, .14, 9, 5)))
    p.dej("telo", sit(f, (-.74, -.66, -.02), (.74, .66, 1.22), .040), inkoust((0, 1.1))); oci(p, f, .130, .745, .128, dr=(1, .86), vicko=46); pusa(p, f, .49, 3.0, sx=1.15, zuby=[(-.022, .010, .017), (.0, .008, .011), (.024, .0095, .016)]); lesk(p, "telo", f, -.215, .885, .058); lesk(p, "telo", f, .33, .47, .045, -20)
    p.dej("telo", obly_pas(f, [(-.13, .255), (0, .225), (.13, .255)], [.004, .013, .004], .002), ploch(K1), stin=0); p.dej("telo", nalep(f, kruh(0, .315, .020, .026, 10), .004, 1), ploch(K1), stin=0)
    for x, y, r in ((.60, -.34, .06), (-.62, .10, .05), (.25, .60, .055), (-.40, -.50, .045)): p.dej("telo", elip((x, y, r*.3), (r, r, r*.6), sub=2), inkoust())
    p.hotovo()
def brko(p, uz, a, b, r=.06, c="#f3ecff", spod="#a99ad8", spicka=True, prohyb=(0, .04, 0)):
    """Husí brk od špičky a k vršku b, prapor mírně prohnutý, se zářezem."""
    a = v3(a); b = v3(b); C = krivka([a, a+(b-a)*.5+v3(prohyb), b], 9); n = len(C); T = norm(np.gradient(C, axis=0)); s = norm(np.cross(T, [0, 1, 0]))
    p.dej(uz, hadice(C, [.011, .013, .011, .004], 6, 1, False), mal("#efe2c0", sum_=0))
    if spicka: p.dej(uz, hadice([a, a-(b-a)*.09], [.013, .002], 6, 2), mal(K1, sum_=0))
    for w in (1, -1):
        def fn(u, v): t = .30+.70*u; i = t*(n-1); P = np.stack([np.interp(i, range(n), C[:, k]) for k in range(3)], 1); Q = np.stack([np.interp(i, range(n), s[:, k]) for k in range(3)], 1); W = r*np.sin(np.pi*(u*.93+.05))**.55*(1-.35*(np.sin(u*21) > .86)*(1 if w > 0 else .0))*(1.0 if w > 0 else .75); Z = np.stack([np.interp(i, range(n), T[:, k]) for k in range(3)], 1); return P+Q*(w*W*v)[:, None]+Z*(W*v*.55)[:, None]+A([0, 1, 0])*(-.018*v*v)[:, None]
        S = plocha(fn, 20, 4, tl=.010, ven=1); p.dej(uz, S if sum(S.normaly()[:80, 1]) < 0 else plocha(fn, 20, 4, tl=.010, ven=-1), mal(c, spod, sum_=.12, fr=30), "latka")
def kalamarnik():
    p = Postava(); p.uzel("telo", (0, 0, .16)); SK = "#7fc4cf"
    f = un(.05, pru(.05, kva((0, 0, .355), (.42, .38, .34), .09), ell((0, 0, .34), (.30, .29, .26))), rot_sdf := kap((0, 0, .52), (0, 0, .58), .115, .10)); hl = lambda P: .40+.012*np.sin(P[:, 0]*22)+.010*np.sin(P[:, 1]*19)
    def sk(P, N, C): k = hlad(.012, -.012, P[:, 2]-hl(P))[:, None]; return (C*(1-k)+inkoust((.17, .42))(P, N)*k)
    p.dej("telo", sit(f, (-.26, -.25, .14), (.26, .25, .70), .0165, .5), mal(SK, "#5c9fb8", "#a9dfe2", z=(.4, .62))); p.dej("telo", sit(pru(.006, nafoukni(f, .005), lambda P: (P[:, 2]-hl(P))*.9), (-.26, -.25, .14), (.26, .25, .46), .0165, .6), inkoust((.17, .42))); p.dej("telo", rot_t(hl_prof([(.085, .600), (.125, .600), (.138, .620), (.125, .642), (.09, .646)], 3), 20), mal("#9ad6dc", "#6fb3c4", sum_=0))
    # inkoust přetéká z hrdla, zátka jako baret
    g = un(.03, ell((0, 0, .645), (.110, .105, .050)), cara([(-.085, -.075, .645), (-.120, -.115, .60), (-.128, -.128, .545)], [.030, .026, .024], .02), cara([(.10, -.045, .645), (.142, -.075, .60)], [.028, .024], .02), cara([(.02, .10, .645), (.03, .145, .58), (.03, .155, .52)], [.03, .024, .026], .02))
    p.dej("telo", sit(g, (-.2, -.2, .46), (.2, .22, .72), .015), inkoust()); p.dej("telo", rot_t(hl_prof([(0, 0), (.075, 0), (.080, .02), (.088, .09), (.080, .105), (0, .112)], 3), 16, (.012, .01, .675), (-6, 12, 0)), mal("#c9935a", "#8f5c34", "#e0b27a", sum_=.3, fr=26), "kura", hrana=50)
    oci(p, f, .078, .495, .066, kuze="#8fcdd6", vicko=36, sklon=-16); pusa(p, f, .350, 1.0, typ="smutny"); lesk(p, "telo", f, -.165, .47, .030, 8, b="#e9fbff"); ink = inkoust()
    p.uzel("stit", (.02, -.31, .285), "telo")
    for s, n in ((1, "l"), (-1, "p")):
        p.uzel("ruka_"+n, (s*.20, -.02, .42), "telo"); p.uzel("noha_"+n, (s*.095, 0, .20)); E = v3((s*.285, -.04, .33)); W = v3((s*.265, -.15, .27)) if s < 0 else v3((s*.17, -.225, .285)); p.uzel("predlokti_"+n, E, "ruka_"+n)
        p.dej("ruka_"+n, sit(cara([(s*.19, -.02, .42), (s*.25, -.02, .39), E], [.038, .034, .034], .02), (min(s*.1, s*.36), -.12, .24), (max(s*.1, s*.36), .08, .50), .0165), ink)
        p.dej("predlokti_"+n, sit(un(.015, kap(E, W, .034, .036), ell(W, (.050, .052, .048)), ell(W+[0, -.03, .03], .024)), (min(s*.1, s*.38), -.29, .17), (max(s*.1, s*.38), .04, .42), .0155), ink)
        L = un(.03, kap((s*.095, 0, .22), (s*.10, 0, .08), .040, .038), ell((s*.105, -.035, .038), (.068, .092, .040))); p.dej("noha_"+n, sit(nad_zemi(.008, L), (min(s*.0, s*.2), -.15, -.02), (max(s*.0, s*.2), .08, .28), .0165), ink)
    p.uzel("dlan_p", (-.265, -.155, .27), "predlokti_p"); brko(p, "predlokti_p", (-.262, -.165, .10), (-.300, -.13, .88), .075, prohyb=(0, .03, 0))
    # štít: dřevěný kulatý s kovovým lemem a kaňkou
    sc = v3((.02, -.31, .285)); R = lambda S: S.pos(sc, (90, 0, 0)); pr_ = lambda r: .050*(1-(r/.19)**2)
    p.dej("stit", R(rot_t(hl_prof([(0, -.016), (.12, -.022), (.175, -.030), (.18, -.012), (.12, .028), (.06, .044), (0, .050)], 3), 24)), mal("#c58a4e", "#8f5a34", "#dca564", sum_=.1), "drevo"); p.dej("stit", hadice([sc+v3((.180*math.sin(a), .016, .180*math.cos(a))) for a in np.linspace(0, 2*np.pi, 27)], .021, 7, 1, False, konec=False), mal("#e3b23f", "#a9762a", "#ffe08a"), "kov")
    p.dej("stit", R(rot_t(hl_prof([(.040, .040), (.034, .064), (0, .074)], 3), 14)), mal("#e3b23f", "#a9762a", "#ffe08a"), "kov"); ek = mal("#5a48b0", "#3a2d7a", sum_=0)
    for i in range(5): a = 2*np.pi*i/5+.3; r = .098; p.dej("stit", elip(sc+v3((r*math.sin(a), -.036, r*math.cos(a))), (.026, .010, .040), (0, math.degrees(a), 0), 2), ek); p.dej("stit", elip(sc+v3((.142*math.sin(a+.25), -.022, .142*math.cos(a+.25))), (.011, .008, .011), None, 1), ek)
    p.hotovo()
def velka_kanka():
    p = Postava(); p.uzel("telo", (0, 0, 0))
    f = nad_zemi(.05, un(.22, ell((0, 0, .75), (.92, .82, .78)), ell((0, .02, 1.45), (.66, .60, .62)), ell((0, .03, 1.95), (.38, .36, .28)), *louze(.88, .28, 10, 11)))
    for x, y, z, L, r in ((.62, -.30, 1.30, .30, .075), (-.66, -.12, 1.15, .36, .085), (-.42, .50, 1.35, .4, .08), (.50, .45, 1.2, .45, .08)): f = un(.10, f, cara([(x*.92, y*.92, z), (x*1.18, y*1.18, z-L*.5), (x*1.24, y*1.24, z-L)], [r, r*.75, r*1.05], .04))
    p.dej("telo", sit(f, (-1.35, -1.25, -.03), (1.35, 1.25, 2.4), .075, .55), inkoust((0, 2.1))); oci(p, f, .245, 1.58, .245, dr=(1, .84), vicko=40, sklon=-10); pusa(p, f, 1.06, 6.4, sx=1.25, zuby=[(-.034, .0075, .013), (-.013, .009, .016), (.011, .0075, .011), (.032, .008, .015)]); lesk(p, "telo", f, -.40, 1.86, .10); lesk(p, "telo", f, .62, .92, .11, -18)
    # korunka z kapek
    p.uzel("korunka", (0, .03, 2.17), "telo"); b = v3((0, .03, 2.15)); KC = mal("#7ec8f0", "#4b7fd0", "#d8f4ff"); p.dej("korunka", hadice([b+v3((.275*math.sin(a), -.275*math.cos(a), .02)) for a in np.linspace(0, 2*np.pi, 25)], .050, 8, 1, False, konec=False), KC)
    for i in range(7):
        a = 2*np.pi*i/7; d = v3((math.sin(a), -math.cos(a), 0)); h = .27+.05*(i == 0); q = rot_t(hl_prof([(0, -.075), (.050, -.055), (.070, 0), (.050, .065), (.018, .13), (0, .17)], 4), 12); p.dej("korunka", q.pos(b+d*.300+v3((0, 0, h-.185)), (math.degrees(.22)*-d[1]*-1, math.degrees(.22)*d[0], 0), 1.25 if i == 0 else 1.08), KC); p.dej("korunka", elip(b+d*.366+v3((-.012, 0, h-.165)), (.014, .014, .024), sub=1), ploch("#ffffff"), "hladka.ciste", 0)
    for s, n in ((1, "l"), (-1, "p")):
        S = v3((s*.62, -.05, 1.42)); E = v3((s*1.02, -.16, 1.10)); W = v3((s*1.10, -.38, .78)); p.uzel("ruka_"+n, S, "telo"); p.uzel("predlokti_"+n, E, "ruka_"+n)
        p.dej("ruka_"+n, sit(cara([S, (s*.86, -.08, 1.32), E], [.20, .165, .140], .08), (min(s*.3, s*1.4), -.5, .7), (max(s*.3, s*1.4), .4, 1.8), .062), inkoust((.7, 1.7)))
        h = un(.07, kap(E, W, .162, .15), ell(W+[0, -.05, -.10], (.21, .19, .18)), *[cara([W+[s*x, -.08+y, -.16], W+[s*x*1.35, -.13+y, -.31], W+[s*x*1.35, -.17+y, -.39]], [.085, .070, .055], .03) for x, y in ((-.13, 0), (0, -.06), (.13, 0))], cara([W+[-s*.13, -.12, -.03], W+[-s*.24, -.24, -.10]], [.075, .062], .03))
        p.dej("predlokti_"+n, sit(h, (min(s*.6, s*1.6), -.9, .2), (max(s*.6, s*1.6), .15, 1.35), .058), inkoust((.3, 1.2)))
    for x, y, r in ((1.15, -.75, .12), (-1.22, -.50, .10), (.6, 1.15, .12), (-.9, .95, .09)): p.dej("telo", elip((x, y, r*.3), (r, r, r*.6), sub=2), inkoust())
    p.hotovo(dosah=.35)
if __name__ == "__main__": bezi({f.__name__: f for f in (kanka, letavka, pichlous, plivnik, tlustokanka, kalamarnik, velka_kanka)})
