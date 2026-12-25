"""Měkké čepičky do šatny. Počátek = uzel `klobouk` dětí (z = .96 modelu), hlava s vlasy je elipsoid VL pod ním.
Uzly v_* hra rozhýbe (Rig.hat je přidá k pružinám), `vrtule` se točí."""
from mekke import *
S0 = v3((0, -.010, -.234)); VL = ell(S0, (.207, .192, .192)); ZL = lambda: mal("#ffcf45", "#eb9d2a", "#ffe68a", sum_=0); BI = lambda: mal("#f3eee6", "#cfc6da", "#fffaf0", sum_=0)
def okraj(z=-.150, od=.020, n=33, sk=.24, vl=lambda a: 0): # kruh kolem vlasů, vpředu výš
    a = np.linspace(0, 2*np.pi, n); d = np.stack([np.sin(a), -np.cos(a), 0*a], 1); o = np.stack([0*a, 0*a-.01, z+sk*.19*np.cos(a)+np.array([vl(q) for q in a])], 1); P = paprsek(VL, o+d, -d, 1.)+d*od; P[-1] = P[0]; return P
def rovina(z=-.150, sk=.24): return rov((0, 0, z), (0, -sk, -1)) # řez, který nechá volné čelo
def kopule_c(tl=.030, z=-.150, vrch=0.): return pru(.014, un(.05, nafoukni(VL, tl), ell((0, 0, -.10+vrch), (.13, .13, .10))) if vrch else nafoukni(VL, tl), rovina(z))
def dom(p, f, c, uz="koren", res=.019, lo=(-.4, -.4, -.36), hi=(.4, .4, .45), dec=.5): hl(p, uz, f, lo, hi, c, res, dec, 0)
def lem(p, r, c, z=-.150, od=.026, splost=1., **k): p.dej("koren", hadice(okraj(z, od, **k), r, 8, 1, False, splost, nor=(0, 0, 1), konec=False), c if callable(c) else mal(c, sum_=0), M, 0)
def na(a, z, od=0): q = math.radians(a); d = v3((math.sin(q), -math.cos(q), 0)); return paprsek(VL, (v3((0, -.01, z))+d)[None], -d[None], 1.)[0]+d*od
def konec(p, sklon=0):
    """sklon = o kolik stupňů posadit do týla, aby krempa nezakryla oči."""
    if sklon:
        a = math.radians(-sklon); Q = A([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); b = v3((0, .10, -.12)); t = lambda V: (V-b) @ Q.T+b
        for u in p.d: p.d[u] = [(Sit(t(S.V), S.F), *z) for S, *z in p.d[u]]
        p.u = {k: (o, t(l) if k != "koren" else l) for k, (o, l) in p.u.items()}
    p.hotovo(ao=0, strop=3500)
def hvezda5(r, r2=.50): return [((r if i % 2 == 0 else r*r2)*math.sin(math.radians(36*i)), (r if i % 2 == 0 else r*r2)*math.cos(math.radians(36*i))) for i in range(10)]

def cep_papirova():
    p = Postava(); PA = mal("#f4ecd8", "#d8c8ae", "#fffaf0", sum_=0)
    def fn(u, v): a = u*2*np.pi; k = 1-v; c, s = np.sin(a), -np.cos(a); return np.stack([c*(.225*k**.85+.012), -.01+s*(.200*k**.9+.010), -.135+.33*v+.045*np.abs(c)**3*k-.02*s*k], 1)
    def le(u, v): a = u*2*np.pi; c, s = np.sin(a), -np.cos(a); w = 1-.10*v; return np.stack([np.sign(c)*np.abs(c)**.85*(.270+.030*v), -.01+s*(.222-.014*v), -.165+.115*v+(.085*v+.02)*np.abs(c)**3-.045*s*(1-v*.5)], 1)
    for g, n, m in ((fn, 32, 8), (le, 32, 5)): W = plocha(g, n, m, True, .014); i = m*8+1; W = W if W.normaly()[i] @ v3((1, 0, .2)) > 0 else plocha(g, n, m, True, .014, ven=-1); p.dej("koren", W, PA, M, 0)
    for v in (.30, .55, .80):
        U = np.linspace(-.10, .10, 14); P = le(U % 1., 0*U+v); P[:, 1] -= .006; p.dej("koren", hadice(P[1:-1] if v != .55 else P[2:-4], .0055, 4, 1, False), mal("#5a4a8f", sum_=0), M, 0)
    konec(p, 5)
def cep_koruna():
    p = Postava(); fk = lambda u, v: (lambda a: np.stack([np.sin(a)*(.205+.030*v), -.01-np.cos(a)*(.195+.030*v), -.135+.040*np.cos(a)+v*(.085+.125*np.maximum(0, np.cos(a*2.5)**2)**1.6)], 1))(u*2*np.pi); W = plocha(fk, 60, 6, True, .030); W = W if W.normaly()[15*6+1] @ v3((1, 0, 0)) > 0 else plocha(fk, 60, 6, True, .030, ven=-1); p.dej("koren", W, ZL(), M, 0)
    for i in range(5): a = 2*np.pi*i/5; p.dej("koren", elip((math.sin(a)*.226, -.01-math.cos(a)*.216, .088+.040*math.cos(a)), .030, sub=2), mal("#ff6b5e" if i == 0 else "#5cc4f0", sum_=0), M, 0)
    p.dej("koren", elip((0, -.232, -.045), (.030, .018, .030), sub=2), mal("#ff6b5e", sum_=0), M, 0); konec(p)
def cep_carodej():
    p = Postava(); FI = mal("#5b4bc4", "#41359c", "#7c6ae2", sum_=0)
    def br(u, v): a = 2*np.pi*u; r = .185+.145*v; return np.stack([r*np.sin(a), -.01-r*.96*np.cos(a), -.120+.035*np.cos(a)*(1-.3*v)-.035*v+.040*v*v*np.cos(2*a)], 1)
    W = plocha(br, 36, 5, True, .026); W = W if W.normaly()[7][2] > 0 else plocha(br, 36, 5, True, .026, ven=-1); p.dej("koren", W, FI, M, 0)
    dom(p, un(.05, cara([(0, 0, -.10), (0, .015, .02), (.01, .03, .12)], [.200, .150, .098], .05)), FI); p.uzel("v_spicka", (.01, .03, .11), "koren"); dom(p, cara([(.01, .03, .11), (.02, .05, .21), (.07, .07, .285), (.14, .07, .30)], [.100, .066, .040, .022], .04), FI, "v_spicka", .017)
    p.dej("koren", hadice([(.198*math.sin(a), -.01-.195*math.cos(a), -.098+.036*math.cos(a)) for a in np.linspace(0, 2*np.pi, 33)], .022, 7, 1, False, 1.3, nor=(0, 0, 1), konec=False), ZL(), M, 0); f = cara([(0, 0, -.10), (0, .015, .02), (.01, .03, .12)], [.200, .150, .098], .05)
    p.dej("koren", nalep(f, [(x, z+.025) for x, z in hvezda5(.055)], .008, 2), ploch("#ffd95a"), M, 0); konec(p, 12)
def cep_muchomurka():
    p = Postava(); f = pru(.03, ell((0, 0, -.150), (.310, .295, .265)), rovina(-.135, .16)); dom(p, f, lambda P, N: np.where(((N[:, 2] < -.55) | (P[:, 2] < -.128+.0))[:, None] & (rovina(-.120, .16)(P) > 0)[:, None], L3("#ffeed6"), mal("#ee4338", "#c62f37", "#ff6650", sum_=0)(P, N)), res=.020)
    for a, z, r in ((0, .035, .050), (62, -.02, .042), (118, .045, .046), (180, .0, .055), (238, .045, .042), (300, -.02, .046), (0, .115, 0)):
        if r: d = v3((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)); e = ell((0, 0, -.150), (.310, .295, .265)); q = paprsek(e, (v3((0, 0, z))+d)[None], -d[None], 1.)[0]; n = gradient(e, q[None])[0]; p.dej("koren", elip(q-n*.004, (r, r, r*.35), (math.degrees(math.acos(n[2])), 0, math.degrees(math.atan2(n[0], -n[1]))), 2), BI(), M, 0)
    p.dej("koren", elip((0, .01, .113), (.055, .055, .016), sub=2), BI(), M, 0); konec(p, 9)
def cep_kvetiny():
    p = Postava(); lem(p, .026, mal("#6fbf4e", "#4b9a48", sum_=0), -.085, .010); C = ["#ff7fa8", "#ffd24a", "#fff6ec", "#ff8a5c", "#b58cf0", "#fff6ec", "#ff7fa8", "#ffd24a"]
    for i, c in enumerate(C):
        a = 360*i/len(C); z = -.085+.0456*math.cos(math.radians(a)); q = na(a, z, .026); d = norm(v3((math.sin(math.radians(a)), -math.cos(math.radians(a)), .75))); h = norm(np.cross([0, 0, 1], d)); w = np.cross(d, h); r = .072 if i % 2 == 0 else .058
        g = un(.012, *[ell(q+(h*math.cos(t)+w*math.sin(t))*r*.62, r*.46) for t in np.linspace(0, 2*np.pi, 5, False)+.3]); sq = lambda P, g=g, q=q, d=d: np.maximum(g(P), np.abs((P-q) @ d)-r*.32); hl(p, "koren", sq, q-.13, q+.13, mal(c, sum_=0), .0125, .30, 0); p.dej("koren", elip(q+d*r*.26, r*.30, sub=1), mal("#ffb12e" if c != "#ffd24a" else "#c9713a", sum_=0), M, 0)
    konec(p)
def cep_kuchar():
    p = Postava(); dom(p, un(.045, *[ell((.125*math.sin(a), -.01-.115*math.cos(a), .075+.012*math.cos(a*2)), (.115, .110, .100)) for a in np.linspace(0, 2*np.pi, 6, False)], ell((0, 0, .115), (.13, .13, .10))), BI(), res=.022)
    dom(p, pru(.014, lambda P: np.hypot(P[:, 0]/1.04, P[:, 1]+.01)-.205, lambda P: P[:, 2]-.07, rovina(-.150)), BI(), res=.022); lem(p, .020, "#ff7a5a", -.130, .010); konec(p)
def cep_rytir():
    p = Postava(); KO = mal("#aebdd2", "#7f8fb0", "#d5e0ee", sum_=0); dom(p, kopule_c(.034, -.165), KO); lem(p, .023, "#7a89ab", -.160, .026)
    hl(p, "koren", pru(.012, nafoukni(VL, .062), lambda P: -nafoukni(VL, .015)(P), rov((0, 0, -.115), (0, -.35, -1)), rov((0, 0, .000), (0, -.55, 1))), (-.32, -.34, -.25), (.32, .02, .2), mal("#8fa0c0", "#6f7fa4", "#b4c2da", sum_=0), .017, .5, 0)
    for s in (1, -1): p.dej("koren", elip((s*.246, -.02, -.135), (.022, .040, .040), sub=2), ZL(), M, 0)
    p.uzel("v_peri", (0, .03, .0), "koren"); dom(p, un(.03, cara([(0, .03, .0), (0, .06, .11), (0, .15, .175), (0, .26, .125), (0, .30, .02)], [.030, .060, .068, .058, .022], .03)), mal("#ff5f52", "#d63d48", "#ff8a6a", sum_=0), "v_peri", .018); konec(p)
def cep_zajic():
    p = Postava(); SR = mal("#efe3d6", "#cdb7ac", "#fff9f0", sum_=0); RU = mal("#ff9fb0", sum_=0); p.dej("koren", hadice([paprsek(VL, A([[math.sin(t)*1., .02, -.20+math.cos(t)]]), A([[-math.sin(t), 0, -math.cos(t)]]), 1.)[0]+v3((math.sin(t), 0, math.cos(t)))*.012 for t in np.linspace(-1.45, 1.45, 17)], .023, 8, 1, False), SR, M, 0)
    for s, n in STR:
        o = v3((s*.085, .02, -.045)); p.uzel("v_ucho_"+n, o, "koren"); d = 1 if s > 0 else 0; C = [o+[0, 0, -.02], o+[s*.030, 0, .13], o+[s*.050, .01, .27], o+[s*.055, .02, .37]] if d else [o+[0, 0, -.02], o+[s*.035, 0, .13], o+[s*.075, -.01, .235], o+[s*.165, -.04, .230], o+[s*.215, -.06, .150]]
        p.dej("v_ucho_"+n, hadice(C, [.036, .056, .066, .058, .020], 10, 4, True, .45, nor=(0, -1, .1)), SR, M, 0); p.dej("v_ucho_"+n, hadice([q+v3((0, -.019, .004)) for q in C[1:]], [.012, .036, .036, .010], 8, 4, True, .35, nor=(0, -1, .1)), RU, M, 0)
    konec(p)
STR = ((1, "l"), (-1, "p"))
def cep_ledova():
    p = Postava(); LE = mal("#9ad8f8", "#5fb0ec", "#dcf5ff", sum_=0); lem(p, .032, LE, -.105, .010, .8)
    for i, a in enumerate(np.arange(8)*45.): h = (.255, .13, .19, .13)[i % 4] if i else .27; z = -.105+.0456*math.cos(math.radians(a)); q = na(a, z, .012); d = v3((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)); p.dej("koren", hadice([q+v3((0, 0, -.01)), q+d*.018+v3((0, 0, h*.45)), q+d*.045+v3((0, 0, h))], [.036, .034, .007], 8, 3), LE, M, 0)
    p.dej("koren", elip(na(0, -.055, .035), (.028, .020, .034), sub=2), mal("#fff6ff", "#c9a8ff", sum_=0), M, 0); konec(p)
def cep_drak():
    p = Postava(); VI = mal("#a62f55", "#7a2349", "#c94a69", sum_=0); OR = mal("#ffac3f", "#f0802f", sum_=0); dom(p, un(.03, kopule_c(.034, -.165), *[pru(.01, ell((s*.095, -.105, .010), (.062, .060, .062)), lambda P: -nafoukni(VL, .006)(P)) for s in (1, -1)]), VI); lem(p, .023, "#ffdfae", -.160, .026)
    for s, n in STR:
        e = ell((s*.095, -.105, .010), (.062, .060, .062)); p.dej("koren", nalep(e, kruh(s*.095, .018, .044, .046, 16), .006, 2), ploch(BILA), M, 0); p.dej("koren", nalep(e, kruh(s*.088, .012, .018, .022, 12), .011, 2), ploch(TMA), M, 0); p.dej("koren", hadice([(s*.13, .03, -.05), (s*.165, .045, .045), (s*.21, .04, .115)], [.036, .028, .008], 8, 3), mal("#ffe7be", sum_=0), M, 0)
    for y, z, r in ((-.01, -.005, .046), (.085, -.045, .050), (.160, -.120, .046)): p.dej("koren", elip((0, y+.02, z+.02), (.018, r, r*1.15), (-35 if y > 0 else 0, 0, 0), 2), OR, M, 0)
    konec(p)
def cep_namornik():
    p = Postava(); dom(p, un(.03, ell((0, .0, .000), (.265, .250, .070)), pru(.014, lambda P: np.hypot(P[:, 0]/1.04, P[:, 1]+.01)-.205, lambda P: P[:, 2]+.0, rovina(-.140))), lambda P, N: np.where((P[:, 2] < -.048+.24*-P[:, 1]*.0)[:, None], L3("#2f5fb0"), BI()(P, N)), res=.0175)
    p.dej("koren", elip((0, 0, .085), .046, sub=2), mal("#ff5f52", "#d8404a", sum_=0), M, 0); p.uzel("v_stuha", (0, .19, -.09), "koren")
    for s in (1, -1): p.dej("v_stuha", hadice([(s*.015, .19, -.09), (s*.045, .235, -.14), (s*.050, .25, -.22), (s*.085, .265, -.29)], [.018, .026, .028, .030], 8, 3, True, .30, nor=(0, 1, .2)), mal("#2f5fb0", sum_=0), M, 0)
    konec(p)
def cep_duha():
    p = Postava(); CL = [L3(c) for c in ("#ff6258", "#ffc93c", "#5cc46a", "#4aa3f0", "#a57bf0", "#ff8fc0")]
    # klíny zvlášť, ať jsou hranice barev ostré
    for i in range(6):
        a0 = 2*np.pi*i/6; g = lambda u, v, a0=a0: (lambda a, t: np.stack([S0[0]+.237*np.sin(a)*np.sin(t), S0[1]-.222*np.cos(a)*np.sin(t), S0[2]+.222*np.cos(t)], 1))(a0+u*np.pi/3, .03+v*(1.19-.20*np.cos(a0+u*np.pi/3))); W = plocha(g, 9, 9, False, .022, obla=False); n = W.normaly()[40]; W = W if n @ (W.V[40]-S0) > 0 else plocha(g, 9, 9, False, .022, obla=False, ven=-1); p.dej("koren", W, ploch(CL[i]), M, 0)
    lem(p, .020, "#fff3dc", -.162, .022); hl(p, "koren", pru(.01, nafoukni(ell((0, -.185, -.102), (.145, .120, .028), (-14, 0, 0)), 0), lambda P: -nafoukni(VL, .012)(P)), (-.2, -.4, -.2), (.2, -.05, -.05), mal("#4aa3f0", sum_=0), .014, .5, 0)
    p.dej("koren", hadice([(0, -.01, -.02), (0, -.01, .055)], .011, 7, 1), mal("#fff3dc", sum_=0), M, 0); p.uzel("vrtule", (0, -.01, .060), "koren")
    for s in (1, -1): p.dej("vrtule", elip((s*.085, -.01, .060), (.088, .036, .012), (s*22, 0, 0), 2), mal("#ffc93c" if s > 0 else "#ff6258", sum_=0), M, 0)
    p.dej("vrtule", elip((0, -.01, .064), .024, sub=2), mal("#4aa3f0", sum_=0), M, 0); konec(p)
if __name__ == "__main__": bezi({k: v for k, v in list(globals().items()) if k.startswith("cep_") and callable(v)})
