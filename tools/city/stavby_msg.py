"""Madison Square Garden (45 m): betonový válec se svislým žebrováním, visutá střecha, přístavby kolem a světelné obrazovky (bez nápisů)."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -717.14, -614.03; ROT = .507825; CX, CZ, RR = 2.8, .05, 64.3; BET = (srgb('#cdbb9e'), .85, 0.); TMB = (srgb('#a3917a'), .85, 0.); PL = (srgb('#8b9294'), .5, .4); TS = (srgb('#34343f'), .3, .5); SV = A(.8, .9, 1.)
PR = [(23, PL, [(-70.2,34.9),(-61.8,35),(-68.2,14.7),(-69.6,1.4),(-67.8,-17.4),(-61.7,-35.3),(-70.4,-35.1),(-71.9,-12.9),(-72.2,3.1),(-71.7,14.6)]), (30, TS, [(-54.6,-45.2),(-61.7,-35.3),(-66.9,-21.2),(-69.4,-5.7),(-69.2,8.5),(-65.9,24.1),(-61.8,35),(-54.8,44.9),(-45,36.7),(-52,0),(-45,-36.7)]), (38, TS, [(-33.4,-53),(-42.4,-57.1),(-47.5,-52.7),(-53.5,-46.5),(-54.6,-45.2),(-44,-36.7)]), (38, TS, [(47.4,-57.5),(39.3,-53.1),(50,-36.9),(59.9,-45.4),(54.4,-52.1)]), (38, TS, [(58,26.2),(70.3,29.5),(71.9,24),(68.4,22.6),(71.5,10.5),(72.4,-2.3),(70.1,-18),(68.3,-23.4),(72,-24.7),(69.9,-30.4),(58,-26.1)]), (38, TS, [(-42.4,57.5),(-34.4,52.8),(-45,33),(-54.8,44.9),(-51.1,49.1)]), (38, TS, [(50,37.1),(39.4,53),(47.8,56.8),(54.1,51.5),(60,44.6),(55.5,37.1)]), (45, PL, [(56,-29.8),(58,-24.1),(69.9,-30.4),(68,-34)]), (45, PL, [(68.3,33.6),(70.3,29.5),(58,24.2),(56,29.6)])]
def stavba(dal=False):
    m = Model('msg', 25, .4); n = 24 if dal else 96; b = kruh(CX, CZ, RR, n)
    m.hmota([(b, 45., dict(mat=BET, strecha=BET))] + [(Polygon(p).buffer(0), h, dict(mat=t, strecha=STRECHA)) for h, t, p in PR], pasy=[(0, 7, 25)], atika=0 if dal else 1., hladke=20)
    f = lambda k, o=0: (np.arange(k) + o) * 2 * math.pi / k; pt = lambda g, r, y: np.stack(np.broadcast_arrays(CX + r * np.cos(g), y, CZ + r * np.sin(g)), -1); rd = lambda g: np.c_[np.cos(g), np.sin(g)]
    # prstenec střechy: lem, prohnutá visutá plocha, středový blok
    RS = [(RR - .02, 45), (RR + 1.4, 45), (RR + 1.4, 48.4), (RR - 1.5, 48.4)] ; m.rotacni((CX, CZ), RS, BET, n); m.rotacni((CX, CZ), [(RR - 1.5, 48.4), (RR - 1.5, 46.2), (44, 44.2), (22, 43.0), (9, 42.8), (0, 42.8)], (srgb('#d9d8d3'), .7, 0.), n)
    if dal: m.rotacni((CX, CZ), [(RR + 1.6, 45.6), (RR + 1.6, 47.6)], (SV, .5, .5), n, 'svetlo'); m.rotacni((CX, CZ), [(9, 42), (9, 48), (0, 48)], PL, 8); g = f(16); m.zebra(np.c_[CX + RR * np.cos(g), CZ + RR * np.sin(g)], rd(g), 9, 45, 1, 3, TMB)
    else:
        g = f(96, .5); p = np.c_[CX + RR * np.cos(g), CZ + RR * np.sin(g)]; m.zebra(p, rd(g), 8.4, 45, 1.25, .9, BET); g = f(192, .25); p = np.c_[CX + RR * np.cos(g), CZ + RR * np.sin(g)]; m.zebra(p, rd(g), 9, 40.5, .5, .35, TMB)
        for y0, y1, r in ((7.2, 8.8, 1.5), (40.4, 42, 1.5), (24, 24.8, .7)): m.rotacni((CX, CZ), [(RR, y0), (RR + r, y0), (RR + r, y1), (RR, y1)], BET, n)
        g = f(96); m.pasek(pt(g + .012, RR + .08, 9.6), pt(g + .012, RR + .08, 39.6), np.c_[np.cos(g), 0 * g, np.sin(g)], .22, A(.75, .85, 1), .35, .5)
        m.rotacni((CX, CZ), [(RR + 1.46, 46), (RR + 1.46, 46.9)], (SV, .9, .5), n, 'svetlo'); m.rotacni((CX, CZ), [(RR + 1.52, 7.7), (RR + 1.52, 8.1)], (TEPLA, .9, 0.), n, 'svetlo')
        # radiální lana střechy, technologie
        g = f(48); m.pruty(pt(g, 60, 46.1), pt(g, 9, 43.2), .5, .5, HLINIK); g = f(24)
        for r, y in ((44, 44.5), (22, 43.3)): a = pt(f(48), r, y); m.pruty(a, np.roll(a, -1, 0), .4, .4, HLINIK)
        m.rotacni((CX, CZ), [(9, 42.8), (9, 49), (8, 50), (0, 50.4)], PL, 32); [m.kvadr((CX + 30 * math.cos(q), 46, CZ + 30 * math.sin(q)), (8, 4.6, 5), HLINIK, q) for q in (.4, 1.7, 2.9, 4.2, 5.4)]
        # obrazovky na nárožích vstupů: barevné plochy bez značek
        rg = np.random.default_rng(5)
        for a, y0, w, h, cols in ((math.pi - .12, 9, 26, 15, 9), (math.pi + .62, 9, 15, 20, 5), (math.pi - .78, 9, 15, 20, 5), (.02, 10, 22, 12, 8), (-.78, 10, 14, 18, 5), (.8, 10, 14, 18, 5)):
            r = 76.6 if 3 < a < 3.1 else 74.6 if abs(a) < 1 else 74.; nn = A(math.cos(a), 0, math.sin(a)); t = A(math.sin(a), 0, -math.cos(a)); c = A(CX, 0, CZ) + nn * r; m.kvadr(c - nn * .6 + UP * (y0 + h / 2), (1.1, h + 1, w + 1), TS, a); rows = int(h / 2.6)
            zak = rg.choice(6); PAL = np.array([(.05, .2, 1), (1, .16, .04), (.03, .7, .6), (.9, .05, .35), (1, .5, .08), (.35, .1, 1)])
            for i in range(cols):
                for j in range(rows): col = PAL[zak] * (.35 + .65 * math.sin((i + j * 1.7) * .8 + zak) ** 2) + PAL[(zak + 2) % 6] * .5 * math.cos(i * .9 - j) ** 2; x0, x1 = -w / 2 + w * i / cols, -w / 2 + w * (i + 1) / cols; ya, yb = y0 + h * j / rows, y0 + h * (j + 1) / rows; m.quad('svetlo', c + t * x0 + UP * ya, c + t * x1 + UP * ya, c + t * x1 + UP * yb, c + t * x0 + UP * yb, None, np.clip(col, 0, 1), (.32, .5))
    m.otoc(ROT); m.uloz('msg' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = [krab(*np.asarray(otocp(Point(CX, CZ), ROT).coords)[0], 125, 53, ROT + i * math.pi / 4, 0, 48.6) for i in range(4)] + [krabice(otocp(Polygon(p).buffer(0), ROT), 0, h) for h, t, p in PR]
    zapis('msg', 'newyork', 'Madison Square Garden', WX, WZ, 50, ['5beba8e9-7dc4-4284-8ed7-98377c3a59bc'], k)
