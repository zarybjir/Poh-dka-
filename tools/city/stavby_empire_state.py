"""Empire State Building: odskoky podle půdorysů částí, vápencové pilíře, stožár s křídly a anténa (443 m), nasvícená koruna."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
X0, Z0, ROT = -55.64, -382.23, 0.5062953
def P(s): return Polygon([tuple(map(float, v.split(','))) for v in s.split()])
C5 = P('-64.6,29.7 64.6,29.7 64.6,-29.7 -64.6,-29.7')
C20 = P('-46.8,-18.2 -46.8,23.1 -35.6,23.1 -35.6,27.9 -14.1,27.9 -14.1,23.1 14.1,23.1 14.1,27.9 35.6,27.9 35.6,23.1 47.2,23.1 47.2,-18.1 35.6,-18.1 35.6,-22.6 14.1,-22.6 14.1,-18.1 -14.1,-18.1 -14.1,-22.6 -35.6,-22.6 -35.6,-18.1')
C24 = P('35.6,-22.6 14.1,-22.6 14.1,-18.1 -14.1,-18.1 -14.1,-22.6 -35.6,-22.6 -35.6,-4.6 -34,-4.6 -34,9.8 -35.6,9.8 -35.6,27.9 -14.1,27.9 -14.1,23.1 14.1,23.1 14.1,27.9 35.6,27.9 35.6,10.4 33.9,10.4 33.9,-4.5 35.6,-4.5')
C29 = P('27.9,-18.1 -27.9,-18.1 -27.9,-11.9 -34,-11.9 -34,16.5 -28,16.5 -28,23.1 27.8,23.1 27.8,16.5 33.9,16.5 33.9,-11.8 27.9,-11.8')
C71 = P('-27.9,-18.1 -27.9,23.1 -9.1,23.1 -9.1,17 9.1,17 9.1,23.1 27.8,23.1 27.8,-18.1 9.1,-18.1 9.1,-11.8 -9.1,-11.8 -9.1,-18.1')
C80 = P('-11,17 11,17 11,21.1 25.8,21.1 25.8,-16.1 11,-16.1 11,-11.8 -11,-11.8 -11,-16.1 -25.8,-16.1 -25.8,21.1 -11,21.1')
C84 = P('-22.4,-10 -22.4,15 -20.6,17 20.6,17 22.6,15.2 22.6,-9.6 20.3,-11.8 -20.3,-11.8')
C86 = P('-21.4,-9.2 -21.4,14.6 -20.2,16 20.2,16 21.6,14.6 21.6,-8.6 19.2,-10.8 -19.7,-10.8')
VYH = P('-18.4,-6.3 -18.4,11.6 -17.1,12.9 17.1,12.9 18.7,11.5 18.7,-6.3 17.2,-7.8 -16.9,-7.8')
S = (0.35, 2.55)     # osa věže
VAP = (srgb('#cdc3ae'), .85, 0.); NIKL = (srgb('#c3c7c8'), .32, 1.); SVB = A(1., .95, .86)

def stavba(dal=False):
    m = Model('empire_state', 5, .61)
    casti = [(C5, 19.5, {}), (C20, 77, {}), (C24, 92, {}), (C29, 115, {}), (C71, 256, {}), (C80, 291, {}), (C84, 309, {}), (C86, 320, {}), (VYH, 326.5, dict(styl=25, barva=(.9, .9, .9), y0=0))]
    if dal: casti = [(p.simplify(1.9), h, o) for p, h, o in casti]
    pil = []
    def st(c, y0, y1, u0, i):
        if i == 8: return
        d = np.diff(c, axis=0); L = np.linalg.norm(d, axis=1); d = nz(d); n = np.c_[-d[:, 1], d[:, 0]]; u = u0
        for k in range(len(d)):
            if L[k] > 4:
                N = max(1, round(L[k] / 5.6)); s = np.linspace(0, L[k], N + 1) if not dal else np.linspace(0, L[k], max(1, round(L[k] / 16)) + 1)[1:-1]
                if len(s): pil.append((c[k] + d[k] * np.clip(s, .55, L[k] - .55)[:, None], np.repeat(n[k][None], len(s), 0), y0, y1, i))
            u += L[k]
    pasy = [(0, 6.5, 25), (6.5, 7.6, VAP), (18.4, 19.5, VAP), (75.6, 77, VAP), (90.6, 92, VAP), (113.4, 115, VAP), (254, 256, VAP), (288.6, 291, VAP), (307, 309, VAP), (317.6, 320, VAP)] if not dal else ()
    m.hmota(casti, pasy, strecha=(srgb('#8a857a'), .9, 0.), atika=0 if dal else 1.1, na_stenu=st, hladke=0)
    for p, n, y0, y1, i in pil:
        if not dal: m.zebra(p, n, y0 if y0 > 1 else 0, y1 + (.9 if i > 0 else .3), .42, 1.15, VAP, zada=1.2 if i else 0.)
        # nasvícený kámen: od 72. patra výš plné, níž jen náznak u paty odskoků
        if y1 > 250:
            f = [(max(y0, 256) + .3, y1 - .6, .30)] if y1 > 256 else [(238, 254, .10)]
            for a, b, sila in f:
                if b - a < 2: continue
                q = p + n * (.46 if not dal else .1); j = slice(None); T = np.c_[n[:, 0], 0 * p[:, 0], n[:, 1]]
                m.pasek(np.c_[q[j, 0], np.full(len(q[j]), a), q[j, 1]], np.c_[q[j, 0], np.full(len(q[j]), b), q[j, 1]], T, .95 if not dal else 3.4, SVB, sila * (1 if not dal else .8))
    # světlomety na odskocích (viditelné zdroje)
    if not dal:
        for g, y in ((C71, 256), (C80, 291), (C84, 309)):
            R = g.buffer(-.7, join_style='mitre').exterior; s = np.arange(1, R.length, 5.6); q = shapely.get_coordinates(shapely.line_interpolate_point(R, s)); 
            for x, z in q: m.kvadr((x, y + .1, z), (.7, .6, .7), TMAVY_KOV, vynech='b')
            m.quad('svetlo', *[np.c_[q[:, 0] + a, np.full(len(q), y + .42), q[:, 1] + b] for a, b in ((-.28, .28), (.28, .28), (.28, -.28), (-.28, -.28))], None, SVB, (.9, 0))
        # vchod z Páté avenue: vysoké okno mezi pylony, orli
        for z in (-6.2, 6.2): m.kvadr((64.9, 9.5, z), (1.6, 19, 2.2), VAP); m.kvadr((65, 20, z), (1.8, 2.4, 1.6), VAP)
        m.kvadr((64.75, 9, 0), (.5, 15, 10), NIKL); m.pasek(A(65.06, 8.5, 4.2), A(65.06, 8.5, -4.2), A(1, 0, 0), 12, TEPLA, .35)
        for z in np.arange(-3.4, 4, 1.7): m.kvadr((65.1, 8.5, z), (.35, 13, .25), NIKL)
        m.kvadr((65.6, 4.4, 0), (3.4, .5, 11), NIKL); m.pasek(A(67.32, 4.4, 5.4), A(67.32, 4.4, -5.4), A(1, 0, 0), .3, TEPLA, 1.)
        for x in (-40, -20, 0, 20, 40):
            for z in (-29.7, 29.7): m.kvadr((x, 4.6, z + math.copysign(1.2, z)), (7, .4, 2.4), NIKL); m.pasek(A(x - 3.4, 4.6, z + math.copysign(2.42, z)) if z > 0 else A(x + 3.4, 4.6, z - 2.42), A(x + 3.4, 4.6, z + 2.42) if z > 0 else A(x - 3.4, 4.6, z - 2.42), A(0, 0, math.copysign(1, z)), .25, TEPLA, .9)
        # střešní nástavby
        for x, z, a, b, h in ((-41, 2, 7, 12, 4), (41, 3, 7, 12, 4), (-31, 2, 4, 9, 3)): m.kvadr((x, 77 + h / 2, z), (a, h, b), VAP, vynech='b')
        # plot vyhlídky
        R = C86.buffer(-.4).exterior; s = np.arange(0, R.length, 2.); q = shapely.get_coordinates(shapely.line_interpolate_point(R, s)); m.pruty(np.c_[q[:, 0], q[:, 0] * 0 + 319, q[:, 1]], np.c_[q[:, 0], q[:, 0] * 0 + 322.6, q[:, 1]], .1, .1, NIKL)
        q2 = np.roll(q, -1, 0)
        for y in (320.8, 321.7, 322.6): m.pruty(np.c_[q[:, 0], q[:, 0] * 0 + y, q[:, 1]], np.c_[q2[:, 0], q[:, 0] * 0 + y, q2[:, 1]], .08, .08, NIKL)
    # stožár
    n = 8 if dal else 24; c = S
    m.rotacni(c, [(8.6, 326.5), (8.6, 329.5), (7.6, 330.2), (7.6, 332), (5.6, 332.6)] if not dal else [(8, 326), (5.6, 332.6)], NIKL, n)
    m.rotacni(c, [(5.5, 332), (5.5, 364.5)], (srgb('#5c6468'), .35, .6), n, hladke=False)
    m.rotacni(c, [(5.5, 364.5), (6.3, 365), (6.3, 366.2), (5.7, 366.6), (5.7, 370), (6.0, 370.3), (6.0, 371), (4.9, 371.5), (4.9, 374.5), (4.3, 375), (3.6, 378), (2.4, 380.4), (1.5, 381.2), (1.5, 382)] if not dal else [(5.5, 364.5), (5.9, 371), (4.3, 375), (1.5, 382)], NIKL, n)
    for k in range(4):   # křídla po diagonálách
        f = k * math.pi / 2 + math.pi / 4; d = A(math.cos(f), 0, math.sin(f)); t = A(-d[2], 0, d[0]); o = A(c[0], 0, c[1])
        for w, prof in ((2.6, [(326.5, 10.4), (337, 10.2), (337, 9.2), (347, 8.9), (347, 8.0), (356, 7.6), (356, 6.9), (363, 6.4), (363, 5)]), (1.3, [(326.5, 11.1), (340, 10.7), (340, 9.7), (350, 9.3), (350, 8.5), (359, 8.0), (359, 7.0), (366, 6.4), (366, 5)]))[:1 if dal else 2]:
            p = np.array([o + d * r + UP * y for y, r in prof]); a, b = p + t * w / 2, p - t * w / 2; i0 = o + d * 4 + UP * 326.5; i1 = o + d * 4 + UP * prof[-1][0]
            m.quad('pevne', a[:-1], b[:-1], b[1:], a[1:], None, NIKL[0], NIKL[1:])
            for h, sg in ((t * w / 2, 1), (-t * w / 2, -1)):
                for j in range(0, len(p) - 1, 2):
                    z = [i0 * [1, 0, 1] + UP * p[j][1] + h, p[j] + h, p[j+1] + h, i0 * [1, 0, 1] + UP * p[j+1][1] + h]; m.quad('pevne', *(z if sg > 0 else z[::-1]), None, NIKL[0], NIKL[1:])
            if w < 2 or dal: m.pasek(p[:-1:2] + d * .06, p[1::2] + d * .06, d, .5 if not dal else 1.6, SVB, .85, .5)
    if not dal:   # svislá okna a svítící pruhy mezi křídly
        f = np.arange(24) * 2 * math.pi / 24 + math.pi / 24; d = np.c_[np.cos(f), 0 * f, np.sin(f)]; o = A(c[0], 0, c[1])
        m.zebra(np.c_[c[0] + 5.45 * np.cos(f), c[1] + 5.45 * np.sin(f)], d[:, [0, 2]], 332, 364.6, .35, .5, NIKL)
        g = np.arange(24) * 2 * math.pi / 24; d = np.c_[np.cos(g), 0 * g, np.sin(g)]; m.pasek(o + d * 5.5 + UP * 333.5, o + d * 5.5 + UP * 363.5, d, .55, SVB, .8, .5)
        f = -np.linspace(0, 2 * math.pi, 25); 
        for r, y, h, s in ((5.74, 368.3, 2.2, .7), (4.94, 373, 2.2, 1.)): q = np.c_[c[0] + r * np.cos(f), 0 * f + y, c[1] + r * np.sin(f)]; k = nz(np.c_[np.cos((f[1:] + f[:-1]) / 2), 0 * f[1:], np.sin((f[1:] + f[:-1]) / 2)]); m.pasek(q[:-1] + k * .03, q[1:] + k * .03, k, h, SVB, s, .5)
    else:
        for k in range(4): d = A(math.cos(k * math.pi / 2), 0, math.sin(k * math.pi / 2)); m.pasek(A(c[0], 333, c[1]) + d * 5.7, A(c[0], 364, c[1]) + d * 5.7, d, 3., SVB, .7, .5); m.pasek(A(c[0], 365, c[1]) + d * 6, A(c[0], 374, c[1]) + d * 6, d, 4., SVB, .8, .5)
    # anténa
    m.rotacni(c, [(1.5, 382), (1.5, 396), (1.05, 397), (1.05, 412), (.7, 413), (.7, 428), (.35, 429), (.3, 441.5), (0, 443.2)] if not dal else [(1.6, 382), (.8, 415), (0, 443.2)], (srgb('#9aa0a4'), .45, .8), 5 if dal else 10)
    if not dal:
        for y, r, h, w in [(y, 1.9, 2.6, 1.3) for y in (384.5, 388.3, 392.1)] + [(y, 1.5, 2.4, 1.0) for y in (399, 402.6, 406.2, 409.8)] + [(y, 1.05, 2., .7) for y in (415, 418, 421, 424)]:
            for k in range(4):
                f = k * math.pi / 2 + math.pi / 4; m.kvadr((c[0] + r * math.cos(f), y, c[1] + r * math.sin(f)), (.35, h, w), (srgb('#c9cccd'), .5, .2), f)
        for y, r in ((382.4, 2.6), (396.5, 2.2), (412.5, 1.7), (428.5, 1.2)): m.rotacni(c, [(.5, y), (r, y), (r, y + .25), (.5, y + .25)], TMAVY_KOV, 10)
        for y, r in ((397.2, 1.8), (413.2, 1.4)): m.bod([A(c[0] + r * math.cos(f), y, c[1] + r * math.sin(f)) for f in (0, 2.1, 4.2)], .35, CERVENA, 1., .25)
        f = np.arange(4) * math.pi / 2; o = np.c_[np.cos(f), 0 * f, np.sin(f)]; b = A(c[0], 0, c[1])
        for y0, y1, r in ((383, 395.5, 1.55), (398, 411.5, 1.1), (414, 427, .75)): m.svetlo(b + o * r + UP * y0, b + o * r + UP * y1, .14, SVB, .75, .5)
    else: m.svetlo(A(c[0], 383, c[1] + 1.5), A(c[0], 427, c[1] + .8), 1., SVB, .7, .5)
    m.bod(A(c[0], 443.4, c[1]), .5 if not dal else 1.3, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('empire_state' + ('_dal' if dal else ''))

if __name__ == '__main__':
    stavba(); stavba(True)
    k = [krabice(otocp(g, ROT), a, b) for g, a, b in ((C5, 0, 19.5), (C20, 19.5, 77), (C24, 77, 92), (C29, 92, 115), (C71, 115, 256), (C80, 256, 291), (C84, 291, 320), (VYH, 320, 327), (kruh(*S, 8, 8), 327, 366), (kruh(*S, 4.5, 8), 366, 382), (kruh(*S, 1.6, 8), 382, 443))]
    zapis('empire_state', 'newyork', 'Empire State Building', X0, Z0, 443.2, ['0e8abfe5-a7f3-4e8e-b6f0-db1fb0bb5b0c'], k)
