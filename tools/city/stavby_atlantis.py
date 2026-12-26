"""Atlantis The Palm (93 m): růžový hotel s lomeným obloukem uprostřed, stupňovitá křídla rozvětvená do Y, kopule s hroty."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -12395.48, 3820.84; ROT = -.889039; RUZ = (srgb('#dfb596'), .85, 0.); SVE = (srgb('#efd9c2'), .8, 0.); KOP = (srgb('#b8705a'), .45, .35); ZL = (srgb('#d8b25c'), .3, .9); BR = (1.18, .98, .84); Zz = A(0, 0, 1.); ZS = 4.5
def oblouk(w, y0, yp, yv, n=9):
    """Lomený (arabský) oblouk: polovina šířky w, svislé stojky do yp, vrchol yv."""
    t = np.linspace(0, 1, n); x = w * np.cos(t * math.pi / 2) ** .9; y = yp + (yv - yp) * (np.sin(t * math.pi / 2) * .82 + .18 * t ** 3); L = np.c_[x, y]; L[-1] = 0, yv; return np.r_[[[w, y0]], L, np.c_[-L[-2::-1, 0], L[-2::-1, 1]], [[-w, y0]]]
def kopule(m, x, z, y, r, h, dal):
    p = np.array([(1.0, 0), (1.12, .14), (1.1, .28), (.92, .44), (.62, .6), (.32, .76), (.12, .88), (.05, 1.)])[::2 if dal else 1]; m.rotacni((x, z), np.r_[[(r * 1.02, y - 2.4), (r * 1.02, y)], np.c_[p[:, 0] * r, y + p[:, 1] * h], [[0, y + h]]], KOP, 8 if dal else 24)
    if not dal:
        m.rotacni((x, z), [(r * 1.18, y - .8), (r * 1.18, y + .1), (r, y + .1)], SVE, 24); m.rotacni((x, z), [(r * 1.2, y - .6), (r * 1.2, y - .3)], (TEPLA, 1., 0.), 24, 'svetlo'); m.rotacni((x, z), [(.5, y + h - .6), (.9, y + h + .6), (.4, y + h + 1.8), (.12, y + h + 5), (0, y + h + 5)], ZL, 10)
        for f in np.arange(8) * math.pi / 4: q = np.c_[x + p[:-1, 0] * r * 1.015 * math.cos(f), y + p[:-1, 1] * h, z + p[:-1, 0] * r * 1.015 * math.sin(f)]; m.pruty(q[:-1], q[1:], .3, .3, ZL)
def stavba(dal=False):
    m = Model('atlantis', 18, .36); zs = lambda a, b, h, **o: (sbox(a, -9.2, b, 18.2), h, o)
    vet = lambda p, q, w: LineString([p, q]).buffer(w / 2, cap_style='flat'); V = dict(styl=21, barva=BR); K = dict(styl=18, barva=BR)
    C = [zs(-41, -14.5, 82, **V), zs(14.5, 41, 82, **V), zs(-62, -41, 70, **K), zs(41, 60, 70, **K), zs(-82, -62, 62, **K), zs(60, 78, 62, **K), zs(-96, -82, 56, **K), zs(78, 94, 56, **K)]
    for s, uz, r1, r2 in ((-1, (-108, 2.5), (-74, -45.5), (-126, 51.5)), (1, (104, 4.5), (128, -57.5), (112.5, 51.5))):
        if s < 0: uz = (-104, -3); 
        C.append((Polygon(np.array(uz) + 17.5 * np.c_[np.cos(np.arange(8) * math.pi / 4 + .39), np.sin(np.arange(8) * math.pi / 4 + .39)]), 68, V))
        for r, hh in ((r1, (56, 48)), (r2, (56, 48))): u, r = np.array(uz, float), np.array(r, float); h = u + (r - u) * .58; C += [(vet(u, h, 25), hh[0], K), (vet(h - (r - u) * .02, r, 24), hh[1], K)]
    pas = [(0, 7, SVE), (7, 7.8, RUZ)] + ([] if dal else [(y, y + .9, SVE) for y in (20.5, 34, 47.5, 61)])
    st = []
    m.hmota(C, pasy=pas, strecha=(srgb('#c9ab90'), .9, 0.), atika=0 if dal else 1.2, na_stenu=lambda c, y0, y1, u0, i: st.append((np.asarray(c), y0, y1, i)))
    # výzdoba stěn: pilastry na nárožích, římsy, svislé světelné pásy s lomenými výklenky
    if not dal:
        for c, y0, y1, i in st:
            for a, b in zip(c[:-1], c[1:]):
                L = np.linalg.norm(b - a); e = (b - a) / max(L, 1e-6); n = np.array([-e[1], e[0]]); f = math.atan2(e[1], e[0]); N = A(n[0], 0, n[1])
                if L < 3: continue
                q = (a + b) / 2; m.kvadr((q[0] + n[0] * .3, y1 - .6, q[1] + n[1] * .3), (L + .6, 1.6, 1.2), SVE, f)
                if y1 - y0 < 25: continue
                k = max(1, int(L // 15)); s = (np.arange(k + 1) / k * (L - 1.6) + .8); p = a + e * s[:, None]; m.zebra(p, np.repeat(n[None], len(p), 0), y0 + 1, y1 + 1.6, .8, 1.5, SVE, zada=2.8)
                w = p + n * .95; m.pasek(np.c_[w[:, 0], 0 * s + y0 + 8, w[:, 1]], np.c_[w[:, 0], 0 * s + min(y0 + 30, y1 - 6), w[:, 1]], N, .35, A(1, .66, .36), .55)
                for j in range(k):   # výklenek s lomeným obloukem pod římsou
                    o = a + e * (s[j] + s[j+1]) / 2; w2 = min((s[j+1] - s[j]) / 2 - 1.4, 4.2); g = Polygon(oblouk(w2 + .8, 0, 5, 9.4)).difference(Polygon(oblouk(w2, -.1, 4.6, 8.4))); m.vytlac(g, A(o[0], y1 - 12.5, o[1]), A(e[0], 0, e[1]), UP, .05, .7, SVE)
    # středový blok s obloukem
    hb = 78.; otv = Polygon(np.r_[oblouk(11.8, 0, 27, 55)]); T = Polygon([(-15.5, 0), (15.5, 0), (15.5, hb), (-15.5, hb)]).difference(otv); m.vytlac(T, A(0, 0, ZS), A(1, 0, 0), UP, -13.2, 13.2, RUZ)
    for sg in (1, -1):
        o = A(0, 0, ZS + sg * 13.2); e = A(sg, 0, 0)
        for y0, y1 in ((59.5, 75.5),): q = [o + e * a + UP * y + Zz * sg * .1 for a, y in ((-13, y0), (13, y0), (13, y1), (-13, y1))]; m.quad('fasada', *q, np.array([[(-13, y0), (13, y0), (13, y1), (-13, y1)]]), BR, (21, m.rnd))
        if dal: p = oblouk(12.4, 0, 27, 55.6, 4); w = np.c_[p[:, 0] * sg, p[:, 1], 0 * p[:, 0] + ZS + sg * 13.6]; m.pasek(w[:-1], w[1:], Zz * sg, 1.6, A(1, .7, .4), .9); continue
        g = Polygon(oblouk(14.6, 0, 28, 59, 13)).difference(Polygon(oblouk(11.8, -.1, 27, 55, 13))); m.vytlac(g, o, A(1, 0, 0), UP, *((0, 1.1) if sg > 0 else (-1.1, 0)), SVE); g = Polygon(oblouk(13.7, 0, 27.6, 57.4, 13)).difference(Polygon(oblouk(12.7, -.1, 27.2, 56.1, 13))); m.vytlac(g, o, A(1, 0, 0), UP, *((1.1, 1.5) if sg > 0 else (-1.5, -1.1)), ZL)
        p = oblouk(13.2, 0, 27.4, 56.7, 15); w = np.c_[p[:, 0] * sg, p[:, 1], 0 * p[:, 0] + ZS + sg * 14.8]; m.pasek(w[:-1], w[1:], Zz * sg, .55, A(1, .72, .4), 1., obe=True)
    if not dal:   # vnitřek oblouku: žebra a světla
        for z in (-7, 0, 7): p = oblouk(11.6, 0, 27, 54.6, 13); w = np.c_[p[:, 0], p[:, 1], 0 * p[:, 0] + ZS + z]; m.pruty(w[:-1], w[1:], .7, .5, SVE); m.pruty(w[:-1] * [.965, .995, 1] - UP * .2, w[1:] * [.965, .995, 1] - UP * .2, .25, .25, (A(.75, .85, 1), .8, .5), 'svetlo')
        m.kvadr((0, 57.6, ZS), (31, 1.4, 29), SVE, vynech='tb')
    m.hranol(sbox(-15.6, ZS - 11, 15.6, ZS + 11), hb - .5, hb + 3, SVE)
    # kopule a věžičky
    kopule(m, 0, ZS, hb + 6, 7.5 if not dal else 8, 11, dal)
    for x in (-27.8, 27.8): m.hranol(kruh(x, ZS, 10.5, 8, .39), 81, 85, SVE); kopule(m, x, ZS, 87, 8.6, 10.5, dal)
    for x, z in ((-104, -3), (104, 4.5)): m.hranol(kruh(x, z, 12, 8, .39), 67, 71.5, SVE); kopule(m, x, z, 74, 9.4, 11.5, dal)
    if not dal:
        for x in (-39.5, -16.2, 16.2, 39.5):
            for z in (-7.8, 16.8): m.hranol(kruh(x, z, 1.7, 8), 80, 86, SVE); m.rotacni((x, z), [(1.9, 86), (1.9, 86.8), (.9, 89), (.1, 93.5), (0, 93.5)], KOP, 8); m.bod(A(x, 93.8, z), .3, TEPLA, 1.)
        # podnož s arkádou a vstupní portál
        for sg in (-1, 1):
            z = ZS + sg * 19; m.hranol(sbox(-86, min(ZS + sg * 13.5, z), -17, max(ZS + sg * 13.5, z)), 0, 7.5, SVE); m.hranol(sbox(17, min(ZS + sg * 13.5, z), 84, max(ZS + sg * 13.5, z)), 0, 7.5, SVE)
            for x0 in np.r_[np.arange(-82, -18, 7.), np.arange(21, 83, 7.)]: g = Polygon(oblouk(2.6, 0, 3, 6.2, 5)); m.vytlac(g, A(x0, .3, z), A(1, 0, 0), UP, *((-.2, .06) if sg > 0 else (-.06, .2)), (srgb('#3a2c22'), .4, .1)); m.pasek(A(x0 - 2.2 * sg, 3.0, z + sg * .1), A(x0 + 2.2 * sg, 3.0, z + sg * .1), Zz * sg, 2.6, TEPLA, .3)
    m.bod([A(x, y, ZS) for x, y in ((-27.8, 103.2 if not dal else 98), (27.8, 103.2 if not dal else 98))], .4 if not dal else 1.2, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('atlantis' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); q = lambda g: otocp(g, ROT); b = lambda x0, x1, y0, y1: krabice(q(sbox(x0, -9.2, x1, 18.2)), y0, y1); vet = lambda p, r, w: LineString([p, r]).buffer(w / 2, cap_style='flat')
    k = [b(-41, -11.8, 0, 98), b(11.8, 41, 0, 98), b(-12, 12, 54, 95), b(-12, -7, 42, 54), b(7, 12, 42, 54), b(-62, -41, 0, 71), b(41, 60, 0, 71), b(-96, -62, 0, 62), b(60, 94, 0, 62)]
    for u, r1, r2 in (((-104, -3), (-74, -45.5), (-126, 51.5)), ((104, 4.5), (128, -57.5), (112.5, 51.5))): k += [krabice(q(kruh(*u, 17, 8)), 0, 86)] + [krabice(q(vet(u, r, 25)), 0, 57) for r in (r1, r2)]
    zapis('atlantis', 'dubaj', 'Atlantis The Palm', WX, WZ, 103, ['f5dd550a-700b-45de-88ef-7b403ffdec67'], k)
