"""Měkcí bossové, inkoustové kaňky a loutkářovy věci. Pohyb dělá scripts/mekky.gd (tabulka R: pud = pudink na zemi, vys, kyv, vitr...).
Bossové mají prázdné uzly nit_hlava, nit_l, nit_p pro nitky."""
from mekke import *
I1, I2, I3, PAP, ZOR = "#0d0820", "#1d1346", "#3a2a86", "#fffaf0", "#1d1638"; STR = ((1, "l"), (-1, "p"))
def ink(z): return mal(I2, I1, I3, sum_=0, z=z)
def zem(k, f): return pru(k, f, rov((0, 0, 0), (0, 0, -1)))
def bod(f, x, z): return paprsek(f, A([[x, -4., z]]), A([[0, 1., 0]]), 5.)[0]
def kapky(R, r, n, seed, y=.93, sp=.75):
    """Oblé cípy kolem spodku, jako rozteklý pudink."""
    g = np.random.default_rng(seed); return [ell((R*math.sin(a)*q, -R*y*math.cos(a)*q, r*.45), (r*w, r*w, r*sp)) for a, q, w in zip(np.linspace(0, 2*np.pi, n, False)+.35, g.uniform(.94, 1.06, n), g.uniform(.85, 1.25, n))]
def oko2(p, f, s, x, z, r, rz, uz="hlava", zr=.50, poh=(-.10, -.02), rad=PAP, belmo=PAP, zc=ZOR, off=.05):
    """Papírově bílé oko s tmavou zornicí; rad_* je oblouček smíchu."""
    n = "l" if s > 0 else "p"; c = bod(f, s*x, z); o = r*off; px, pz = s*(x+poh[0]*r), z+poh[1]*rz; p.uzel("oko_"+n, c, uz); p.uzel("rad_"+n, c, uz); q = lambda X, Z, a, b, k, off, m=20, kr=3: p.dej("oko_"+n, nalep(f, kruh(X, Z, a, b, m), off, kr, R=4.), ploch(k), M, 0)
    q(s*x, z, r, rz, belmo, o); q(px, pz, r*zr, rz*zr, zc, o*2.2, 16, 2); q(px+r*zr*.35, pz+rz*zr*.38, r*zr*.36, rz*zr*.34, "#ffffff", o*3.4, 10, 1)
    p.dej("rad_"+n, obly_pas(f, [(s*x+r*a, z+rz*b) for a, b in ((-1.0, -.35), (-.55, .28), (0, .50), (.55, .28), (1.0, -.35))], [r*.09, r*.17, r*.19, r*.17, r*.09], o, seg=6, n=3, R=4.), ploch(rad), M, 0)
def oko1(p, f, s, x, z, r, rz, uz="hlava"):
    """Tmavé oválné oko jako u dětí."""
    n = "l" if s > 0 else "p"; c = bod(f, s*x, z); p.uzel("oko_"+n, c, uz); p.uzel("rad_"+n, c, uz); q = lambda X, Z, a, b, k, off, m=18, kr=3: p.dej("oko_"+n, nalep(f, kruh(X, Z, a, b, m), off, kr, R=4.), ploch(k), M, 0)
    q(s*x, z, r, rz, TMA, r*.12); q(s*x+r*.30, z+rz*.40, r*.34, r*.36, "#ffffff", r*.25, 10, 1); q(s*x-r*.28, z-rz*.42, r*.18, r*.18, "#ffffff", r*.25, 8, 1)
    p.dej("rad_"+n, obly_pas(f, [(s*x+r*a, z+rz*b) for a, b in ((-1.15, -.25), (-.6, .38), (0, .58), (.6, .38), (1.15, -.25))], r*.30, r*.1, seg=6, n=3, R=4.), ploch(TMA), M, 0)
def pusa(p, f, z, sir, hl_, uz="hlava", c="#7d2436", jaz="#ff8b8b", zuby=(), x=0, prohyb=.12, off=None, usmev=None):
    """Pusa: rovná horní linka, dole oblouk. Hra ji otevírá výškou, počátek je na horní lince. zuby = [(x, šířka, výška)] v násobcích."""
    if usmev: p.uzel("usmev", bod(f, x, z), uz); p.dej("usmev", obly_pas(f, [(x+sir*a, z+sir*b) for a, b in usmev], [sir*.08]+[sir*.17]*(len(usmev)-2)+[sir*.08], sir*.06, seg=6, n=3, R=4.), ploch(c), M, 0) # zavřená pusa
    o = off or sir*.05; q = bod(f, x, z); p.uzel("usta", q, uz); a = np.linspace(0, np.pi, 15); O = [(x+sir*math.cos(t), z-hl_*math.sin(t)**.75) for t in a]+[(x+sir*k, z-hl_*prohyb*(1-k*k)) for k in (-.7, -.35, 0, .35, .7)]
    def ven(S, d): # při přivření (menší výška) pusa neklesne pod povrch
        for k in (.55, .7, .85): Q = S.V.copy(); Q[:, 2] = q[2]+(Q[:, 2]-q[2])*k; S.V[:, 1] = np.minimum(S.V[:, 1], paprsek(f, Q*[1, 0, 1]-[0, 4., 0], np.tile([0, 1., 0], (len(Q), 1)), 5.)[:, 1]-d)
        return S
    S = ven(nalep(f, O, o, 5, stred=None, R=4.), o); n = len(O); E = S.V[-n:]+[0, sir*.25, 0]; b = len(S.V); k = S.F[-n:]; kr = [(b-n+i, b-n+(i+1) % n) for i in range(n)]; L = Sit(np.vstack([S.V[-n:], E]), [(i, n+i, n+(i+1) % n, (i+1) % n) for i in range(n)]).ven()
    p.dej("usta", S, ploch(c), M, 0); p.dej("usta", L, ploch(c), M, 0)
    if jaz: p.dej("usta", ven(nalep(f, kruh(x+sir*.05, z-hl_*.76, sir*.52, hl_*.20, 14), o*1.7, 2, R=4.), o*1.7), ploch(jaz), M, 0)
    for a, w, h in zuby:
        T = [(x+sir*(a+w*u), z-hl_*prohyb*(1-a*a)-hl_*h*v) for u, v in ((-1, -.05), (-.9, .75), (-.45, 1), (.45, 1), (.9, .75), (1, -.05))]; p.dej("usta", ven(nalep(f, T, o*2.2, 2, R=4.), o*2.2), ploch(PAP), M, 0)
def lesk(p, uz, f, x, z, rx, rz, rot=25, c="#9484e0"): p.dej(uz, nalep(f, kruh(x, z, rx, rz, 14, rot), rx*.05, 2, R=4.), ploch(c), M, 0)
def dlane(p, poz, r, c, nit=True, res=None):
    """Palčáky pro velké postavy, uzel v zápěstí."""
    for s, n in STR:
        o = v3((s*poz[0], poz[1], poz[2])); p.uzel("dlan_"+n, o); k = r/.047; f = un(.018*k, ell(o+v3((0, -.004, -.030))*k, (r*.88, r, r)), kap(o+v3((-s*.010, -.026, -.016))*k, o+v3((-s*.014, -.052, -.036))*k, .017*k, .016*k)); hl(p, "dlan_"+n, f, o-.1*k, o+.1*k, c, res or .015*k, .45, 0)
        if nit: p.uzel("nit_"+n, o+v3((0, 0, .02))*k, "dlan_"+n)
def rasa(p, uz, pts, w, c, rodic, tl=.35, nor=(0, -1, .1), prof=(.8, 1., .95, 1., .7, .12)):
    """Vlající řasa: plochý oblý pramen, uzel v místě uchycení."""
    p.uzel(uz, pts[0], rodic); p.dej(uz, hadice(pts, [w*k for k in prof], 6, 3, True, tl, nor=nor), c, M, 0)

def kanka():
    p = Postava(); p.uzel("telo", (0, 0, 0)); f = zem(.025, un(.07, ell((0, 0, .20), (.245, .225, .215)), ell((0, .01, .34), (.135, .125, .12)), *kapky(.215, .080, 6, 3))); K = ink((0, .55)); hl(p, "telo", f, (-.38, -.36, -.03), (.38, .36, .52), K, .024, .45)
    p.uzel("v_spicka", (0, .012, .39), "telo"); hl(p, "v_spicka", cara([(0, .012, .385), (.005, .02, .46), (.035, .02, .535), (.095, .01, .565)], [.100, .062, .040, .026], .03), (-.14, -.12, .27), (.16, .15, .62), K, .017, .5, 0)
    for s in (1, -1): oko2(p, f, s, .082, .275, .064 if s > 0 else .056, .082 if s > 0 else .070, "telo")
    pusa(p, f, .178, .070, .085, "telo", zuby=[(-.35, .20, .30)]); lesk(p, "telo", f, -.150, .335, .016, .030, 35); p.hotovo(ao=.25, strop=5000)
def velka_kanka():
    p = Postava(); p.uzel("telo", (0, 0, 0)); p.uzel("hlava", (0, .02, .98)); K = ink((0, 2.2))
    d = zem(.06, un(.24, ell((0, .02, .50), (1.02, .90, .62)), *kapky(.92, .27, 9, 7))); hl(p, "telo", d, (-1.4, -1.3, -.05), (1.4, 1.3, 1.25), K, .085, .5)
    f = un(.20, ell((0, .02, 1.42), (.80, .72, .66)), ell((.04, .04, 1.92), (.44, .42, .30)))
    st = [un(.10, *[]) if 0 else cara([(.66*math.sin(a), .02-.60*math.cos(a), 1.20), (.86*math.sin(a), .02-.78*math.cos(a), 1.02), (.90*math.sin(a), .02-.81*math.cos(a), 1.02-L)], [.20, .13, .15], .05) for a, L in ((.95, .20), (1.75, .34), (2.7, .22), (3.7, .30), (4.6, .24), (5.35, .36))]
    g = un(.10, f, *st); hl(p, "hlava", g, (-1.2, -1.1, .5), (1.2, 1.1, 2.35), K, .075, .5)
    oko2(p, g, 1, .27, 1.80, .185, .225); oko2(p, g, -1, .24, 1.77, .145, .175, poh=(-.2, -.05)); pusa(p, g, 1.50, .50, .50, zuby=[(-.42, .16, .30), (.30, .20, .36)]); lesk(p, "hlava", g, -.50, 1.72, .045, .085, 35)
    # co všechno spolkla: stromek a bota
    p.uzel("v_stromek", (.10, .06, 2.12), "hlava"); ZE = mal("#5fae4a", "#3c8a4a", "#a3d45c", sum_=0, z=(2.2, 2.85)); o = v3((.10, .06, 2.12)); R = (0, 13, 0)
    p.dej("v_stromek", hadice([(0, 0, -.12), (0, 0, .22)], .055, 8, 2).pos(o, R), mal("#8a5a3a", sum_=0), M, 0)
    for z, r, h in ((.12, .27, .30), (.30, .21, .27), (.46, .145, .25)): p.dej("v_stromek", rot_t(hl_prof([(0, z-.01), (r*.7, z-.015), (r, z+.035), (r*.72, z+h*.42), (r*.26, z+h*.86), (0, z+h)], 4), 14).pos(o, R), lambda P, N: ZE(P, N), M, 0)
    b = v3((-.78, -.30, .90)); p.uzel("v_bota", b, "telo"); ax = norm(v3((-.80, -.42, .50))); sp_ = v3((.10, -.55, .80)); sp_ = norm(sp_-ax*(sp_ @ ax)); bo = np.cross(ax, sp_); Mb = A([bo, sp_, ax]).T # bota trčí ven podrážkou, špičkou nahoru
    lo = lambda g: (lambda P: g((P-b) @ Mb)); kus = un(.06, kap((0, 0, -.12), (0, -.02, .30), .150, .145), ell((0, .13, .36), (.150, .30, .130))); podr = pru(.03, un(.05, ell((0, .16, .44), (.170, .290, .2)), ell((0, -.03, .44), (.150, .165, .2))), lambda Q: np.abs(Q[:, 2]-.475)-.045)
    hl(p, "v_bota", lo(pru(.02, kus, rov((0, 0, .46), (0, 0, 1)))), b-.65, b+.75, mal("#ff8a3d", "#e2622c", "#ffb35c", sum_=0), .038, .5, 0); hl(p, "v_bota", lo(podr), b-.65, b+.75, "#fff0cf", .034, .5, 0)
    p.uzel("nit_hlava", (0, .04, 2.20), "hlava"); p.hotovo(ao=.3, dosah=.4, strop=12000)
def ruka_loutkare():
    """Pravá rukavice: dlaní dolů, prsty k -Y (ve hře +Z), palec k +X."""
    p = Postava(); B = mal("#d3cde2", "#8f87bb", "#e2deed", sum_=0, z=(-.40, .42))
    f = un(.16, ell((0, .06, .02), (.60, .66, .30)), ell((0, -.30, .03), (.56, .36, .26)), kap((0, .5, .02), (0, .80, .03), .37, .37)); hl(p, "koren", f, (-.8, -.9, -.45), (.8, 1.4, .5), B, .062, .5)
    for i, (x, L, a) in enumerate(((.37, .80, .10), (0, .92, 0), (-.37, .76, -.11)), 1):
        k = v3((x, -.50, .04)); p.uzel("prst_%d" % i, k); d = v3((math.sin(a), -math.cos(a), 0)); hl(p, "prst_%d" % i, cara([k+[0, .10, 0], k+d*L*.45+[0, 0, .045], k+d*L+[0, 0, -.05]], [.185, .180, .190], .05), (x-.5, -1.75, -.4), (x+.5, -.2, .4), B, .05, .45, 0)
    k = v3((.46, .12, -.02)); p.uzel("palec", k); hl(p, "palec", cara([k+[-.10, .04, 0], k+[.26, -.16, -.03], k+[.42, -.48, -.07]], [.20, .175, .185], .05), (.0, -.8, -.4), (1.2, .5, .35), B, .05, .45, 0)
    for x in (-.19, 0, .19): p.dej("koren", hadice([bod_shora(f, x*.95, -.18), bod_shora(f, x*1.05, .02), bod_shora(f, x*1.0, .24)], [.012, .024, .012], 6, 4, True, .8), mal("#a9a3cc", sum_=0), M, 0)
    # manžeta: ohrnutý popsaný papír
    r0, r1, y0, y1 = .43, .56, .74, 1.36
    def fn(u, v): a = u*2*np.pi; r = r0+(r1-r0)*v**1.5+.012*np.sin(a*5)*v; return np.stack([r*np.sin(a), y0+(y1-y0)*v+.02*np.sin(a*3+1)*v, .03+r*.92*np.cos(a)], 1)
    S = plocha(fn, 40, 7, True, .035); S = S if (S.normaly()[3*7+0] @ (S.V[3*7]-v3((0, y0, .03)))) > 0 else plocha(fn, 40, 7, True, .035, ven=-1); p.dej("koren", S, mal("#ffeec4", "#e3c48e", "#fff6dd", sum_=0), "papir", .5)
    g = np.random.default_rng(5)
    for v in (.16, .36, .56, .76): # řádky rukopisu
        u = .02
        while u < .97:
            w = min(g.uniform(.05, .11), .99-u); m = int(w*330)+5; q = np.arange(m)*.95+g.uniform(0, 6); U = np.linspace(u, u+w, m)+.0075*np.sin(q+1.9); P = fn(U, v+(.040+.030*(np.sin(q*.31+u*9) > .45))*np.cos(q)); n_ = P-v3((0, 0, .03)); n_[:, 1] = 0; P = P+norm(n_)*.012; p.dej("koren", hadice(P, .0105, 3, 1, False, .6, nor=lambda q: v3((q[0], 0, q[2]-.03)), konec=False), ploch("#3a2d6b"), M, 0); u += w+.018
    p.dej("koren", elip((0, 1.12, .03), (.47, .05, .44), sub=3), ploch("#1d1638"), M, 0); p.hotovo(ao=.3, dosah=.3, strop=9000, skryte=False) # v rukavici nikdo není, jen tma
def bod_shora(f, x, y): return paprsek(f, A([[x, y, 3.]]), A([[0, 0, -1.]]), 5.)[0]
def brcal():
    p = Postava(); p.uzel("telo", (0, 0, .36)); p.uzel("hlava", (0, 0, .92)); KU = mal("#8fc65e", "#5fa054", "#b7de78", sum_=0, z=(.85, 1.6)); KB = mal("#2f6fa8", "#24538a", "#4289c0", sum_=0, z=(.2, 1.0))
    t = un(.12, ell((0, 0, .58), (.44, .40, .36)), ell((0, 0, .84), (.32, .29, .22))); 
    hl(p, "telo", t, (-.55, -.5, .15), (.55, .5, 1.12), lambda P, N: KU(P+[0, 0, .35], N), .045, .5, .5)
    vyr = un(.04, ell((0, -.42, .50), (.115, .30, .26)), ell((0, -.36, .95), (.20, .22, .22))); hl(p, "telo", pru(.022, nafoukni(t, .024), lambda P: -vyr(P)), (-.6, -.55, .15), (.6, .55, 1.12), KB, .034, .5, .5)
    for z in (.74, .56): p.dej("telo", elip(bod(nafoukni(t, .024), .17, z), (.030, .018, .030), sub=2), mal("#ffcf3f", sum_=0), M, 0)
    p.uzel("v_sos", (0, .30, .46), "telo"); hl(p, "v_sos", un(.05, *[cara([(s*.12, .28, .50), (s*.15, .42, .36), (s*.13, .47, .20)], [.12, .115, .05], .04) for s in (1, -1)]), (-.36, .1, .1), (.36, .6, .68), KB, .032, .5, 0)
    f = un(.12, ell((0, 0, 1.10), (.385, .345, .30)), ell((0, .01, 1.36), (.25, .235, .22))); hl(p, "hlava", f, (-.5, -.46, .74), (.5, .46, 1.66), KU, .038, .45)
    for s in (1, -1): oko2(p, f, s, .125, 1.265, .078, .092, belmo="#fffbe6", rad=TMA, poh=(-.15, -.12)); p.dej("hlava", nalep(f, kruh(s*.255, 1.10, .055, .038, 14), .004, 2, R=4.), ploch("#e8a36a"), M, 0)
    p.dej("hlava", elip(bod(f, 0, 1.165)+[0, -.02, 0], (.085, .080, .070), sub=3), mal("#c9d873", "#a9bf5c", sum_=0), M, 0)
    pusa(p, f, 1.045, .10, .115, usmev=[(-.95, -.35), (-.4, .10), (.4, .10), (.95, -.35)])
    VL = mal("#2f8a5a", "#1f6a52", "#54ab58", sum_=0, z=(.55, 1.45))
    for s, n in STR: rasa(p, "v_oboci_"+n, [(s*.045, -.265, 1.350), (s*.12, -.285, 1.385), (s*.215, -.255, 1.375), (s*.275, -.225, 1.315)], .036, VL, "hlava", .7, prof=(.5, 1, 1, .7, .15)); rasa(p, "v_knir_"+n, [(s*.02, -.365, 1.100), (s*.12, -.385, 1.085), (s*.23, -.360, 1.02), (s*.31, -.340, .90)], .048, VL, "hlava", .6, prof=(.6, 1, 1, .85, .2))
    for i, (x, L) in enumerate(((-.24, .30), (-.125, .42), (0, .52), (.125, .40), (.24, .32))): y = -.335+.45*x*x*4*.5; rasa(p, "v_vous%d" % i, [(x, y+.03, .965), (x*1.08, y-.045, .965-L*.33), (x*1.02+.03*(-1)**i, y-.05, .965-L*.68), (x*1.15, y-.035, .965-L)], .078, VL, "hlava", .40)
    pov = lambda d, z: paprsek(f, v3((0, 0, z))[None]+d*2, -d[None], 3.)[0]+d*.045
    for i, a in enumerate((76, 102, 128, 154, 180, 206, 232, 258, 284)): q = math.radians(a); d = v3((math.sin(q), -math.cos(q)*.95, 0)); L = .62+.08*(i % 2); w = v3((math.cos(q), math.sin(q), 0))*(.045*(-1)**i); rasa(p, "v_vlas%d" % i, [d*.20+v3((0, 0, 1.49)), pov(d, 1.36), pov(d, 1.22), pov(d, 1.10)+w, d*.50-w+v3((0, 0, 1.42-L))], .098, VL, "hlava", .32, nor=d+v3((0, 0, .2)))
    p.uzel("klobouk", (0, .01, 1.52), "hlava"); p.uzel("v_klobouk", (.02, .01, 1.535), "hlava"); KL = mal("#7a4a86", "#5a3570", "#9a63a4", sum_=0); R = (-8, 12, 0)
    p.dej("v_klobouk", rot_t(hl_prof([(0, .0), (.25, -.012), (.275, .008), (.25, .028), (.165, .035), (.155, .12), (.135, .20), (.06, .222), (0, .222)], 4), 20).pos((.02, .01, 1.535), R), KL, M, .3)
    p.dej("v_klobouk", hadice([(.163*math.sin(a), -.163*math.cos(a), .062) for a in np.linspace(0, 2*np.pi, 25)], .026, 7, 1, False, .6, nor=(0, 0, 1), konec=False).pos((.02, .01, 1.535), R), mal("#ff6b4a", sum_=0), M, 0)
    dlane(p, (.50, -.05, .46), .088, KU); p.uzel("nit_hlava", (0, .01, 1.74), "hlava")
    for s, n in STR:
        x = s*.17; p.uzel("bota_"+n, (x, 0, .10)); g = pru(.012, un(.05, ell((x, -.055, .075), (.105, .165, .090)), kap((x, .015, .08), (x, .015, .25), .088, .098)), lambda P: -P[:, 2]+.002, lambda P: P[:, 2]-.275); CE = mal("#e2553d", "#b83a34", "#f47a55", sum_=0, z=(0, .3))
        hl(p, "bota_"+n, g, (x-.16, -.28, -.02), (x+.16, .16, .32), lambda P, N: np.where(((P[:, 2] < .032) | (P[:, 2] > .235))[:, None], L3("#fff0d2"), CE(P, N)), .026, .5, 0)
    p.hotovo(ao=.35, dosah=.2, strop=14000)
def kridlo_d(s, pt, th, bev, vzad=0):
    """Ploché oblé křídlo z obrysu [(x, z)], s = strana, vzad = zešikmení dozadu."""
    c = krivka([(x, 0, z) for x, z in pt+pt[:1]], 4)[:-1, [0, 2]]; q = deska([(x, z) for x, z in c], th, bev); a = q.V; i = int(np.argmin(np.ptp(a, 0))); W = np.stack([a[:, 0]*s, a[:, i]+vzad*a[:, 0], a[:, 3-i]], 1); return Sit(W, q.F).ven()
def trup(p, uz, f, lo, hi, c, res): hl(p, uz, f, lo, hi, c, res, .5, .5)
def skvarek():
    """Drak, který se bojí: vínová hruška, vykulené oči, obří pusa."""
    p = Postava(); p.uzel("telo", (0, .08, .55)); p.uzel("hlava", (0, .04, 1.62)); V = mal("#99284e", "#6d1f46", "#b83c5e", sum_=0, z=(.2, 2.6)); SV, OR = mal("#ffdfae", "#f5bd86", sum_=0), mal("#ffac3f", "#f0802f", "#ffcb62", sum_=0)
    t = un(.28, ell((0, .08, .86), (.82, .76, .70)), ell((0, .06, 1.46), (.46, .42, .40))); trup(p, "telo", t, (-1, -.9, .05), (1, 1, 1.95), V, .070); p.dej("telo", nalep(t, kruh(0, .92, .50, .64, 36, 0, 2.2), .014, 7, R=4.), SV, M, 0)
    for z in (1.18, .92, .66): p.dej("telo", obly_pas(t, [(x, z+.05*(x/.4)**2) for x in (-.27, -.13, 0, .13, .27)], [.006, .020, .024, .020, .006], .016, n=3, R=4.), mal("#f0b27c", sum_=0), M, 0)
    for z, r_ in ((1.52, .13), (1.16, .16), (.76, .15)): q = paprsek(t, A([[0, 4., z]]), A([[0, -1., 0]]), 5.)[0]; p.dej("telo", hvezda(un(.05, ell(q, (.07, r_, r_)), ell(q+[0, r_*.55, r_*.55], (.05, r_*.6, r_*.6))), q, 3, .5), OR, M, 0)
    f = un(.16, ell((0, -.02, 2.14), (.62, .54, .44)), ell((0, -.34, 1.94), (.60, .46, .32))); g = un(.07, f, *[ell((s*.27, -.24, 2.46), (.215, .20, .215)) for s in (1, -1)]); trup(p, "hlava", g, (-.85, -1, 1.45), (.85, .75, 2.85), V, .060)
    for s, n in STR:
        oko2(p, g, s, .272, 2.475, .155, .175, zr=.34, poh=(-.05, -.10)); p.dej("hlava", nalep(f, kruh(s*.13, 2.115, .030, .040, 12, -s*20), .012, 2, R=4.), ploch("#6b1d42"), M, 0); p.dej("hlava", nalep(f, kruh(s*.45, 1.99, .085, .060, 14), .010, 2, R=4.), ploch("#ff8f80"), M, 0)
        p.dej("hlava", hadice([v3((s*.27, -.24, 2.46))+.232*v3((s*math.sin(q)*math.cos(e), -math.cos(q)*math.cos(e), math.sin(e))) for q, e in ((-.95, 1.22), (-.35, 1.06), (.35, .98), (1.0, .80))], [.020, .040, .038, .016], 8, 4, True, .8), ploch("#4f1535"), M, 0) # ustarané obočí
        p.dej("hlava", hadice([(s*.25, .10, 2.44), (s*.32, .14, 2.64), (s*.42, .13, 2.80), (s*.40, .10, 2.93)], [.105, .085, .055, .022], 9, 4), SV, M, .3)
        o = v3((s*.52, .10, 2.30)); p.uzel("v_ucho_"+n, o, "hlava"); p.dej("v_ucho_"+n, kridlo_d(s, [(0, .07), (.14, .10), (.30, .04), (.42, -.10), (.44, -.24), (.32, -.20), (.24, -.27), (.16, -.17), (.05, -.16), (-.03, -.05)], .060, .024, .25).pos(o), OR, M, 0)
        k = v3((s*.30, .42, 1.42)); p.uzel("kridlo_"+n, k, "telo"); p.dej("kridlo_"+n, kridlo_d(s, [(0, .02), (.16, .20), (.40, .36), (.60, .30), (.60, .12), (.52, -.06), (.42, .02), (.34, -.14), (.24, -.05), (.14, -.18), (.02, -.08)], .070, .028, .40).pos(k), OR, M, 0)
        x = s*.42; p.uzel("bota_"+n, (x, -.02, .17)); b = pru(.02, un(.08, ell((x, -.12, .14), (.215, .30, .165)), ell((x, .02, .22), (.17, .17, .16))), lambda P: -P[:, 2]+.004); hl(p, "bota_"+n, b, (x-.35, -.55, -.03), (x+.35, .3, .5), V, .050, .5, 0)
        for d in (-.12, 0, .12): p.dej("bota_"+n, elip((x+d, -.385+abs(d)*.35, .065), (.050, .075, .060), sub=2), SV, M, 0)
    pusa(p, f, 1.985, .44, .42, zuby=[(-.52, .13, .26), (.52, .13, .26)], prohyb=.16)
    p.uzel("v_ocas", (0, .70, .55), "telo"); hl(p, "v_ocas", cara([(0, .60, .58), (.06, .98, .36), (.17, 1.30, .28)], [.30, .22, .165], .1), (-.45, .2, -.05), (.5, 1.6, .95), V, .055, .5, 0); p.uzel("v_ocas2", (.17, 1.30, .28), "v_ocas"); hl(p, "v_ocas2", cara([(.17, 1.30, .28), (.33, 1.58, .34), (.44, 1.78, .56)], [.165, .11, .07], .06), (-.1, 1.05, 0), (.7, 2.0, .8), V, .045, .5, 0)
    o = v3((.46, 1.80, .62)); hl(p, "v_ocas2", un(.05, ell(o+v3((.09, 0, .10)), (.13, .06, .12)), ell(o+v3((-.09, 0, .10)), (.13, .06, .12)), kap(o+v3((0, 0, .10)), o+v3((0, 0, .30)), .10, .03)), o-.32, o+.42, OR, .036, .5, 0)
    dlane(p, (.70, -.34, 1.00), .105, V); p.uzel("nit_hlava", (0, .02, 2.60), "hlava"); p.uzel("klobouk", (0, .02, 2.58), "hlava"); p.hotovo(ao=.3, dosah=.35, strop=14000)
def srdce2(cx, cz, k=1.):
    """Srdce v rovině x-z (nekonečné do hloubky)."""
    def f(P):
        q = np.stack([np.abs(P[:, 0]-cx), P[:, 2]-cz], 1)/k; a, b = A([.082, .070]), A([0, -.125]); d = b-a; t = np.clip((q-a) @ d/(d @ d), 0, 1); return (np.linalg.norm(q-a-t[:, None]*d, axis=1)-(.098-.080*t))*k
    return f
def rampouch():
    """Mrazivý král: obrácený rampouch na špičce, v hrudi chybí srdce."""
    p = Postava(); p.uzel("telo", (0, 0, .03)); p.uzel("hlava", (0, 0, 1.66)); LE = mal("#a5daf7", "#4f97dd", "#e2f6ff", sum_=0, z=(0, 2.1)); PL = mal("#5a55c8", "#3b3a9c", "#7a74e6", sum_=0, z=(.4, 1.7)); SN = mal("#e4ecf8", "#b4c8ea", "#f0f5fc", sum_=0); ZLA = mal("#ffd04a", "#f0a22c", "#ffe88f", sum_=0)
    sp = lambda g: (lambda P: g(P*[1, 1.28, 1])*.85); t = un(.06, sp(cara([(0, 0, .06), (0, 0, .45), (0, 0, .95), (0, 0, 1.32), (0, 0, 1.60)], [.045, .135, .30, .42, .30], .10)), kap((.27, -.02, 1.0), (.33, -.03, .66), .11, .025), kap((-.24, -.05, .90), (-.27, -.07, .50), .10, .022), kap((-.31, -.05, 1.16), (-.34, -.06, .88), .085, .02))
    di = srdce2(0, 1.275, 1.12); hl(p, "telo", roz(.006, t, nafoukni(di, .006)), (-.55, -.45, -.02), (.55, .45, 1.95), LE, .034, .45, .3); p.uzel("srdce", (0, 0, 1.275), "telo")
    p.uzel("dar_srdce", (0, 0, 1.275), "telo"); hl(p, "dar_srdce", pru(.03, nafoukni(di, -.022), nafoukni(t, .012)), (-.35, -.5, .9), (.35, .5, 1.65), mal("#f0463e", "#c22a38", "#ff8a70", sum_=0), .022, .6, 0, "hladka.ciste.svit")      # srdce od Aničky
    ka = np.linspace(0, 2*np.pi, 41); ob_ = [] # obrys srdce: prázdné místo má oblý okraj a tmavý vnitřek
    for a in ka: r_ = np.linspace(.4, .0, 400); q_ = np.stack([r_*math.sin(a), 0*r_, 1.26+r_*math.cos(a)], 1); ob_.append(q_[np.argmax(di(q_) < 0)])
    ob_ = A(ob_); ob_[-1] = ob_[0]; dy = lambda y: np.tile([0, y*1., 0], (len(ob_), 1)); L_ = [paprsek(t, ob_+dy(-2*z), dy(z), 3.) for z in (1, -1)]; L_[0][-1] = L_[0][0]; L_[1][-1] = L_[1][0]
    for q_ in L_: p.dej("telo", hadice(q_, .024, 7, 1, False, konec=False), mal("#6fb2ef", "#4a8fe0", sum_=0), M, 0)
    n_ = len(ob_); V_ = np.vstack([L_[0]+(L_[1]-L_[0])*k for k in (0, .33, .66, 1)]); F_ = [(k*n_+i, k*n_+i+1, (k+1)*n_+i+1, (k+1)*n_+i) for k in range(3) for i in range(n_-1)]; T_ = Sit(V_, F_); T_ = T_ if T_.normaly()[n_*1+10] @ (v3((0, V_[n_+10][1], 1.27))-V_[n_+10]) > 0 else T_.otoc()
    p.dej("telo", T_, lambda P, N: (lambda k: L3("#27408f")*(1-k)+L3("#5b8fe6")*k)(hlad(-.1, .3, P[:, 1])[:, None]), M, -1)
    f = un(.08, ell((0, -.02, 2.02), (.275, .25, .27)), ell((0, -.04, 1.84), (.24, .23, .20))); hl(p, "hlava", f, (-.4, -.4, 1.5), (.4, .4, 2.4), mal("#a9d6f0", "#78b2e4", "#c4e6f7", sum_=0, z=(1.6, 2.2)), .034, .5)
    for s, n in STR:
        oko1(p, f, s, .108, 2.045, .036, .052); p.dej("hlava", hadice([bod(f, s*.040, 2.165)+[0, -.022, 0], bod(f, s*.11, 2.150)+[0, -.026, 0], bod(f, s*.185, 2.085)+[0, -.022, 0]], [.018, .034, .016], 7, 4, True, .8), SN, M, 0); p.dej("hlava", nalep(f, kruh(s*.175, 1.955, .040, .028, 12), .005, 2, R=4.), ploch("#9fb4f2"), M, 0)
        rasa(p, "v_knir_"+n, [(s*.015, -.285, 1.895), (s*.10, -.300, 1.885), (s*.20, -.275, 1.82), (s*.27, -.250, 1.70)], .050, SN, "hlava", .65, prof=(.7, 1, 1, .8, .1))
    q = bod(f, 0, 1.965); p.dej("hlava", hadice([q+[0, .03, .01], q+[0, -.06, 0], q+[0, -.13, -.045]], [.044, .036, .010], 9, 4), mal("#7fb8ee", sum_=0), M, 0); pusa(p, f, 1.845, .055, .06, c="#3a4a9c", jaz=None, usmev=[(-.95, -.4), (-.4, .1), (.4, .1), (.95, -.4)])
    for i, (x, L) in enumerate(((-.13, .33), (.13, .30), (0, .40))): y = -.235-.03*(i == 2); rasa(p, "v_vous%d" % i, [(x, y+.02, 1.79), (x*1.15, y-.055, 1.79-L*.35), (x*1.0, y-.075, 1.79-L*.7), (x*.7, y-.06, 1.79-L)], .115-.01*(i < 2), SN, "hlava", .52, prof=(.9, 1.05, .9, .62, .3, .05))
    p.uzel("v_koruna", (0, .0, 2.24), "hlava"); R = (6, 8, 0); o = v3((0, 0, 2.24)); fk = lambda u, v: (lambda a: np.stack([np.sin(a)*(.205+.045*v), -np.cos(a)*(.195+.045*v), v*(.11+.17*np.maximum(0, np.cos(a*5))**1.2)], 1))(u*2*np.pi); p.dej("v_koruna", plocha(fk, 40, 4, True, .035).pos(o, R), ZLA, M, .3)
    for i in range(5): a = 2*np.pi*i/5; p.dej("v_koruna", elip((math.sin(a)*.25, -math.cos(a)*.24, .295), .036, sub=2).pos(o, R, 1, (0, 0, 0)), mal("#7fd4ff" if i else "#ff7a9a", sum_=0), M, 0)
    # plášť ze tří dílů, každý vlaje po svém
    def cip(a0, a1, z1, vl, r1): return lambda u, v: (lambda a: np.stack([np.sin(a)*(.40+.07*np.sin(np.pi*np.minimum(v*1.6, 1))+(r1-.40)*v**.8+.030*np.sin(a*9)*v), .02-np.cos(a)*(.34+.05*np.sin(np.pi*np.minimum(v*1.6, 1))+(r1-.34)*v**.8+.030*np.sin(a*9)*v), 1.66-(1.66-z1)*v+.055*np.abs(np.sin(a*vl))*v**3-.10*np.sin(np.pi*u)*v], 1))(np.radians(a0+(a1-a0)*u))
    for nm, a0, a1, z1, r1, c in (("v_plast", 128, 232, .42, .62, PL), ("v_plast_l", 62, 142, .62, .57, PL), ("v_plast_p", 218, 298, .62, .57, PL)):
        am = math.radians((a0+a1)/2); p.uzel(nm, (math.sin(am)*.30, -math.cos(am)*.27, 1.62), "telo"); fn = cip(a0, a1, z1, 3, r1); W = plocha(fn, 13, 7, tl=.030); i = 6*7+3; W = W if W.normaly()[i] @ v3((math.sin(am), -math.cos(am), 0)) > 0 else plocha(fn, 13, 7, tl=.030, ven=-1); p.dej(nm, W, c, M, 0)
    hl(p, "telo", un(.05, *[ell((.31*math.sin(a), -.27*math.cos(a), 1.625+.02*math.cos(a)), .098) for a in np.linspace(0, 2*np.pi, 12, False)]), (-.5, -.45, 1.45), (.5, .45, 1.8), SN, .038, .45, .3)
    dlane(p, (.50, -.10, 1.10), .072, mal("#c9ebfb", "#8cc4ee", sum_=0)); p.uzel("nit_hlava", (0, 0, 2.52), "hlava"); p.uzel("klobouk", (0, 0, 2.27), "hlava"); p.hotovo(ao=.3, dosah=.25, strop=14000)
def letavka():
    p = Postava(); p.uzel("telo", (0, 0, .26)); f = un(.05, ell((0, 0, .33), (.170, .160, .160)), *[cara([(s*.085, .01, .44), (s*.125, .01, .52), (s*.150, .012, .575)], [.060, .040, .018], .02) for s in (1, -1)]); K = ink((.05, .55)); hl(p, "telo", f, (-.24, -.22, .1), (.24, .22, .64), K, .021, .5)
    p.uzel("v_kapka", (0, .01, .20), "telo"); hl(p, "v_kapka", cara([(0, .01, .23), (0, .02, .13), (.02, .035, .055)], [.095, .050, .022], .03), (-.14, -.12, .0), (.14, .16, .36), K, .018, .5, 0)
    for s in (1, -1): oko2(p, f, s, .068, .365, .058, .068, "telo", poh=(-.12, -.05))
    pusa(p, f, .285, .055, .055, "telo", zuby=[(-.5, .16, .5), (.5, .16, .5)]); KR = mal("#a486ee", "#7458c4", sum_=0, z=(.15, .5))
    for s, n in STR:
        o = v3((s*.13, .03, .37)); p.uzel("kridlo_"+n, o, "telo"); p.dej("kridlo_"+n, kridlo_d(s, [(0, 0), (.10, .115), (.23, .165), (.37, .12), (.385, .0), (.36, -.09), (.285, -.045), (.24, -.135), (.165, -.075), (.11, -.145), (.05, -.08)], .034, .014).pos(o), KR, M, 0); p.dej("kridlo_"+n, hadice([o+v3((s*x, -.004, z)) for x, z in ((-.03, -.02), (.10, .10), (.23, .15), (.37, .11))], [.034, .028, .022, .012], 7, 3), K, M, 0)
    p.hotovo(ao=.25, strop=6000)
def pichlous():
    p = Postava(); p.uzel("telo", (0, 0, 0)); f = zem(.02, un(.06, ell((0, 0, .23), (.225, .215, .205)), *kapky(.17, .075, 6, 4))); K = ink((0, .5)); hl(p, "telo", f, (-.32, -.32, -.03), (.32, .32, .5), K, .024, .5)
    C = v3((0, .01, .22)); p.uzel("v_trny", C, "telo"); sp = lambda P, N: (lambda k: L3(I2)*(1-k)+L3("#ff8fb8")*k)(hlad(.27, .33, np.linalg.norm(P-C, axis=1))[:, None])
    for i in range(34):
        z = 1-(i+.5)/34*1.05; a = i*2.39996; h = math.sqrt(max(0, 1-z*z)); d = v3((h*math.sin(a), -h*math.cos(a), z))
        if d[1] < -.50 and z < .72: continue
        q = C+d*.17; p.dej("v_trny", hadice([q, q+d*.10+[0, 0, .004], q+d*.225+[0, .02, .01]], [.050, .036, .010], 7, 2), sp, M, 0)
    for s in (1, -1): oko2(p, f, s, .078, .275, .055, .062, "telo", poh=(-.15, -.05)); p.dej("telo", obly_pas(f, [(s*.022, .318), (s*.08, .352), (s*.145, .372)], [.012, .018, .010], .010, n=3, R=4.), ploch("#ff8fb8"), M, 0)
    pusa(p, f, .185, .050, .050, "telo", zuby=[(0, .22, .4)]); p.hotovo(ao=.25, strop=6000)
def plivnik():
    p = Postava(); p.uzel("telo", (0, 0, 0)); K = ink((0, .8)); f = zem(.02, un(.09, ell((0, .02, .22), (.225, .215, .22)), ell((0, .03, .57), (.185, .170, .175)), *kapky(.20, .080, 6, 9))); hl(p, "telo", f, (-.38, -.36, -.03), (.38, .36, .82), K, .026, .5)
    for s in (1, -1): oko2(p, f, s, .082, .655, .064, .074, "telo", poh=(-.15, .05))
    p.uzel("v_trubka", (0, -.10, .37), "telo"); TR = mal("#ff9f43", "#e87432", "#ffc76a", sum_=0); C = [(0, -.06, .39), (0, -.21, .345), (0, -.32, .355), (0, -.41, .42)]; p.dej("v_trubka", hadice(C, [.070, .058, .058, .075], 12, 5, konec=False), TR, M, 0)
    d = norm(v3((0, -.80, .60))); e = v3(C[-1])-d*.02; R = (math.degrees(math.atan2(-d[1], d[2])), 0, 0); p.dej("v_trubka", rot_t(hl_prof([(.068, -.01), (.082, .05), (.118, .10), (.142, .118), (.135, .135), (.108, .115), (.07, .05), (0, .03)], 3), 18, cap=False).pos(e, R), lambda P, N: (lambda r_: np.where((((P-e) @ d) < .125)[:, None] & (np.linalg.norm(P-e-((P-e) @ d)[:, None]*d, axis=1) < np.interp((P-e) @ d, [-.02, .03, .05, .115, .13], [0, .05, .075, .112, .122]))[:, None], L3("#7d2436"), r_))(TR(P, N)), M, 0)
    p.uzel("v_spicka", (0, .04, .70), "telo"); hl(p, "v_spicka", cara([(0, .04, .68), (0, .06, .80), (.04, .08, .86)], [.095, .045, .024], .03), (-.14, -.1, .54), (.14, .2, .94), K, .02, .5, 0); p.hotovo(ao=.25, strop=6000)
def tlustokanka():
    p = Postava(); p.uzel("telo", (0, 0, 0)); K = ink((0, 1.0)); f = zem(.03, un(.14, ell((0, 0, .34), (.55, .49, .36)), ell((0, .01, .66), (.36, .33, .28)), *kapky(.49, .15, 8, 5))); hl(p, "telo", f, (-.78, -.72, -.03), (.78, .72, 1.02), K, .046, .5)
    for s in (1, -1): oko2(p, f, s, .125, .700, .088 if s < 0 else .100, .100 if s < 0 else .115, "telo", poh=(-.1, -.08))
    pusa(p, f, .535, .17, .17, "telo", zuby=[(.30, .20, .32)]); lesk(p, "telo", f, -.34, .50, .028, .050, 35)
    o = v3((.02, .04, .80)); p.uzel("v_hrnek", o, "telo"); R = (-9, 13, 0); H = mal("#ff7059", "#d94a48", "#ff967a", sum_=0, z=(.8, 1.2))
    p.dej("v_hrnek", rot_t(hl_prof([(0, .36), (.20, .358), (.250, .335), (.270, .25), (.285, .08), (.312, -.01), (.330, -.040), (.316, -.068), (.285, -.05), (.270, .05), (.20, .10), (0, .10)], 3), 24).pos(o, R), lambda P, N: (lambda z: np.where((z < .018)[:, None], L3("#fff3dc"), H(P, N)))((P-o) @ (rotm(R) @ v3((0, 0, 1)))), M, .3); p.dej("v_hrnek", hadice([(-.25, 0, .285), (-.38, 0, .29), (-.425, 0, .18), (-.37, 0, .075), (-.25, 0, .07)], .042, 8, 4).pos(o, R), H, M, 0); p.hotovo(ao=.3, dosah=.25, strop=7000)
def kalamarnik():
    """Chobotnička v kalamáři, vpředu si drží víčko jako štít."""
    p = Postava(); p.uzel("telo", (0, 0, 0)); p.uzel("hlava", (0, 0, .50)); K = mal("#5a45b4", I2, "#8672dc", sum_=0, z=(.4, .95)); SK = mal("#4fc3cf", "#2b93ae", "#a5ecec", sum_=0, z=(0, .5))
    t = zem(.03, un(.04, ell((0, 0, .20), (.275, .260, .225)), kva((0, 0, .17), (.48, .45, .34), .12))); hl(p, "telo", t, (-.34, -.33, -.03), (.34, .33, .5), SK, .024, .6); p.dej("telo", rot_t(hl_prof([(.150, .36), (.158, .42), (.150, .50)], 3), 24, cap=False), SK, M, 0); p.dej("telo", hadice([(.172*math.sin(a), -.172*math.cos(a), .485) for a in np.linspace(0, 2*np.pi, 25)], .038, 8, 1, False, konec=False), mal("#c9f6f2", "#7fd6da", sum_=0), M, 0); p.dej("telo", nalep(t, kruh(-.155, .30, .022, .055, 12, 8), .004, 2, R=4.), ploch("#e6fffb"), M, 0)
    f = un(.06, ell((0, .0, .70), (.200, .185, .185)), ell((0, 0, .53), (.135, .13, .10))); hl(p, "hlava", f, (-.27, -.25, .4), (.27, .25, .92), K, .022, .5)
    for s in (1, -1): oko2(p, f, s, .080, .735, .058, .068, poh=(-.15, -.08))
    pusa(p, f, .645, .045, .045); p.uzel("klobouk", (0, 0, .87), "hlava")
    for i, a in enumerate((62, 128, 232, 298)):
        q = math.radians(a); d = v3((math.sin(q), -math.cos(q), 0)); u = v3((0, 0, 1)); o = d*.12+u*.49; p.uzel("v_chapadlo%d" % i, o, "telo"); p.dej("v_chapadlo%d" % i, hadice([o, d*.235+u*.555, d*.330+u*.45, d*.385+u*.31, d*.470+u*.285, d*.500+u*.365, d*.455+u*.395], [.058, .056, .048, .040, .030, .022, .014], 8, 4), K, M, 0)
    c = v3((.0, -.345, .245)); p.uzel("v_viko", (0, -.13, .49), "telo"); p.dej("v_viko", hadice([(0, -.11, .49), (.02, -.235, .545), (.02, -.33, .48), (.01, -.375, .36), (0, -.385, .27)], [.056, .054, .046, .040, .036], 8, 4), K, M, 0); p.dej("v_viko", rot_t(hl_prof([(0, -.012), (.175, -.012), (.195, .008), (.185, .035), (.12, .046), (0, .052)], 3), 22).pos(c, (82, 0, 0)), mal("#ffc94a", "#ee9b2c", "#ffe58c", sum_=0), M, .2); p.dej("v_viko", elip((0, -.392, .245), (.062, .045, .062), sub=2), K, M, 0); p.hotovo(ao=.3, strop=8000)
def vahadlo():
    p = Postava(); D = mal("#c98a4b", "#96602f", "#e5b06d", sum_=0, z=(-.05, .06)); T = mal("#8a5530", sum_=0)
    hl(p, "koren", un(.02, kva((0, 0, 0), (1.56, .13, .075), .034), kva((0, 0, .035), (.13, .96, .075), .034)), (-.85, -.55, -.1), (.85, .55, .15), D, .026, .4, .4); p.dej("koren", elip((0, 0, .075), (.075, .075, .035), sub=2), T, M, 0); p.dej("koren", hadice([(.055*math.sin(a), 0, .135+.055*math.cos(a)) for a in np.linspace(0, 2*np.pi, 17)], .014, 7, 1, False, konec=False), mal("#ffcf4a", sum_=0), M, 0)
    for i, (x, y) in enumerate(((.72, 0), (-.72, 0), (0, -.42), (0, .42)), 1): z = .035*(x == 0); p.dej("koren", hadice([(x+.052*math.cos(a)*(x == 0), y+.052*math.cos(a)*(y == 0), z+.056*math.sin(a)) if 0 else ((x, y+.074*math.cos(a), z+.050*math.sin(a)) if y == 0 else (x+.074*math.cos(a), y, z+.050*math.sin(a))) for a in np.linspace(0, 2*np.pi, 17)], .015, 7, 1, False, konec=False), mal("#fff3dc", sum_=0), M, 0); p.uzel("nit_%d" % i, (x, y, z-.05))
    p.uzel("nit_stred", (0, 0, -.04)); p.hotovo(ao=.3, strop=4000)
def srdce_led():
    p = Postava(); a = un(.03, *[kap((s*.115, 0, .085), (0, 0, -.175), .142, .040) for s in (1, -1)]); f = lambda P: a(P*[1, 1.25, 1])*.85; hl(p, "koren", f, (-.32, -.2, -.3), (.32, .2, .3), mal("#dc2f5e", "#a81a56", "#f0567a", sum_=0, z=(-.22, .23)), .022, .5, 0, "hladka.ciste.svit"); p.dej("koren", nalep(f, kruh(-.125, .125, .030, .048, 14, 30), .006, 2, R=4.), ploch("#fff2ee"), "hladka.ciste.svit", 0); p.hotovo(ao=0, strop=3000)
if __name__ == "__main__": bezi({f.__name__: f for f in (kanka, velka_kanka, ruka_loutkare, brcal, skvarek, rampouch, letavka, pichlous, plivnik, tlustokanka, kalamarnik, vahadlo, srdce_led)})
