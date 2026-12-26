"""Chrysler Building (319 m): cihlový dřík s odskoky, orli v 61. patře, nerezová koruna ze sedmi oblouků s trojúhelníkovými okny."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
ROT = 0.5061; WX, WZ = 813.99, -734.99; OX, OZ = 3.05, .6     # osa věže v soustavě budovy (otočené)
def P(s): return affinity.translate(Polygon([tuple(map(float, v.split(','))) for v in s.split()]), -OX, -OZ)
C4 = P('-29.1,32.7 22.7,32.8 23.7,26.5 25.6,13.9 27.9,2.7 34.7,-21.5 34.8,-30.2 -29.1,-30.1')
C15 = P('-20.6,14 -29.1,14 -29.1,32.6 22.7,32.8 24.1,23.5 25.6,13.9 17.3,14 17.3,-11.6 31.9,-11.6 34.7,-21.5 34.8,-30.2 -29.1,-30.1 -29.1,-11.6 -11.2,-11.6 -11.2,14')
C18 = P('-23.4,14 -23.3,26.4 23.7,26.5 25.6,13.9 17.3,14 17.3,-11.6 28.8,-11.6 28.8,-24.3 -23.5,-24.3 -23.4,-11.6 -11.2,-11.6 -11.2,14')
C23 = P('-20.5,14 -20.6,24 24.1,23.8 25.6,13.9 17.3,14 17.3,-11.6 26.2,-11.6 26.2,-21.7 -20.6,-21.7 -20.6,-11.6 -11.2,-11.6 -11.2,14')
C31 = P('-11.2,-18.6 17.4,-18.6 17.4,20.8 -11.3,20.8')
C59 = P('-11.3,-16.9 17.4,-16.9 17.4,18.1 -11.3,18.1')
C61 = P('10.7,-16.9 -5.3,-16.9 -6.8,-15.2 -6.8,-12 -9.7,-9.3 -11.2,-7.6 -11.3,8.4 -9.5,9.9 -6.6,13.1 -6.5,16.7 -4.7,18.1 11.1,18.1 12.5,16.7 12.5,12.7 15.9,10.2 17.3,8.5 17.4,-7.7 15.9,-9.2 12.7,-12.2 12.4,-15.4')
# oblouky koruny: poloviční šířka, pata, vrchol
OBL = [(11.5, 212, 233), (10.7, 221, 242.3), (9.2, 231, 251.3), (7.2, 241, 260), (5.2, 250, 267.8), (3.6, 258.5, 274.8), (2.35, 266, 281.5)]
OCEL = (srgb('#cdd3d8'), .3, 1.); OCELT = (srgb('#8d959c'), .35, 1.); SKLO = (srgb('#1b232b'), .12, .6); CIHLA = (srgb('#cfcdc6'), .85, 0.); SEDA = (srgb('#77797a'), .85, 0.); BAR = (1.14, 1.16, 1.2); SV = A(1., .96, .86)

def oblouk(a, s, t, f, k=.92): return np.stack([a * np.cos(f), s + (t - s) * np.sin(f) ** k], -1)
def strany(X, Y, Z):
    """Bod (příčně, výška, vzdálenost líce od osy) pro 4 strany; vrací seznam (…,3)."""
    r = []
    for k in range(4): C, S = round(math.cos(k * math.pi / 2)), round(math.sin(k * math.pi / 2)); n = (S, C); t = (C, -S); r.append(np.stack(np.broadcast_arrays(X * t[0] + Z * n[0], Y, X * t[1] + Z * n[1]), -1))
    return r
def smer(v): return [d - o for d, o in zip(strany(*[np.asarray(q, float) for q in v]), strany(0., 0., 0.))]

def koruna(m, dal):
    N = 8 if dal else 20; f = np.linspace(math.pi, 0, N + 1)
    # vikýř se svislými okny, tři ustupující rámy
    ram = [(6.5, 14.7, 226.6), (7.1, 13.5, 228), (7.7, 12.4, 229.4)]
    for j, (w, d, t) in enumerate(ram[:1] if dal else ram):
        s = 215.; o = oblouk(w, s, t, f); c = np.r_[[[-w, 197.5]], o, [[w, 197.5]]]
        for q in strany(np.stack([c[:, 0]] * 2), np.stack([c[:, 1]] * 2), np.stack([np.full(len(c), d), np.full(len(c), 8.)])): m.grid('pevne', q, None, OCEL)   # klenba (líc dolů -> ven)
        wi = 4.75 if j == 0 else ram[j-1][0]; ti = t - 2.1 if j == 0 else ram[j-1][2]; i = oblouk(wi, s, ti, f); ci = np.r_[[[-wi, 197.5]], i, [[wi, 197.5]]]
        for q in strany(np.stack([ci[:, 0], c[:, 0]]), np.stack([ci[:, 1], c[:, 1]]), np.full((2, len(c)), d)): m.grid('pevne', q, None, OCEL, hladke=False)
        if j == 0:
            for k, q in enumerate(strany(np.stack([ci[:, 0]] * 2), np.stack([np.full(len(c), 197.5), ci[:, 1]]), np.full((2, len(c)), d - .5))): m.grid('fasada', q, np.stack([np.stack([ci[:, 0] + 5.6] * 2), np.stack([np.full(len(c), 197.6), ci[:, 1]])], -1), None, BAR, (5, m.rnd), hladke=False)
            if not dal:
                for q in strany(np.stack([ci[:, 0]] * 2), np.stack([ci[:, 1]] * 2), np.stack([np.full(len(c), d - .5), np.full(len(c), d)])): m.grid('pevne', q, None, OCELT)
                for x in (-1.45, 1.45):
                    for q, r in zip(strany(np.array([x]), np.array([199.]), np.array([d - .4])), strany(np.array([x]), np.array([221.5]), np.array([d - .4]))): m.pruty(q, r, .8, .5, CIHLA)
    pred = (ram[-1][0], 215., ram[-1][2])
    for i, (a, s, t) in enumerate(OBL):
        n = max(6, N - 2 * i) if not dal else 6; f = np.linspace(math.pi, 0, n + 1); o = oblouk(a, s, t, f); lem = .55 if a > 4 else .35
        # křížová klenba: y = f(x) od líce k hřebeni |z| = |x|
        zad = np.abs(o[:, 0]) * .999; Q = strany(np.stack([o[:, 0]] * 2), np.stack([o[:, 1]] * 2), np.stack([np.full(n + 1, a), zad]))
        for q in Q: m.grid('pevne', q, None, OCEL)
        dol = 197.5 if i == 0 else OBL[i-1][1] - 2
        # líc mezi předchozím a tímto obloukem
        x = o[:, 0]; ap, sp, tp = pred; fi = np.where(np.abs(x) < ap, sp + (tp - sp) * np.clip(1 - (x / ap) ** 2, 0, 1) ** .46, sp if i else dol); fi = np.minimum(fi - .3, o[:, 1])
        if i == 0: fi = np.where(np.abs(x) > ap - .05, dol, fi)
        else: fi = np.minimum(fi, OBL[i-1][2]); fi = np.where(np.abs(x) > a - .4, s - 6, fi)
        for q in strany(np.stack([x] * 2), np.stack([fi, o[:, 1]]), np.full((2, n + 1), a)): m.grid('pevne', q, None, OCELT, hladke=False)
        if i == 0:  # boky mezi vikýřem a nárožím
            for sg in (-1, 1):
                xs = np.array([ap, a]) * sg if sg > 0 else np.array([-a, -ap])
                for q in strany(np.stack([xs] * 2), np.array([[dol, dol], [s + 1, s + 1]]), np.full((2, 2), a)): m.grid('pevne', q, None, OCELT, hladke=False)
        if dal:
            g = np.linspace(math.radians(150), math.radians(30), 4); b = oblouk((a + min(ap, a)) / 2 * .97, (s + sp) / 2, (t + tp) / 2, g)
            for q in strany(b[:, 0], b[:, 1], np.full(4, a + .1)):
                nn = np.repeat(nz(q.mean(0) * [1, 0, 1])[None], 3, 0); m.pasek(q[:-1], q[1:], nn, (t - tp) * .45, SV, .55)
            pred = (a, s, t); continue
        # lem oblouku
        ob, vn = oblouk(a, s, t, f), oblouk(a - lem, s, t - lem, f)
        for q in strany(np.stack([vn[:, 0], ob[:, 0]]), np.stack([vn[:, 1], ob[:, 1]]), np.full((2, n + 1), a + .28)): m.grid('pevne', q, None, OCEL, hladke=False)
        for q in strany(np.stack([ob[:, 0]] * 2), np.stack([ob[:, 1]] * 2), np.stack([np.full(n + 1, a + .28), np.full(n + 1, a - .3)])): m.grid('pevne', q, None, OCEL)
        for q in strany(np.stack([vn[:, 0]] * 2), np.stack([vn[:, 1]] * 2), np.stack([np.full(n + 1, a), np.full(n + 1, a + .28)])): m.grid('pevne', q, None, OCEL)
        # trojúhelníková okna se zářivkami
        K = [13, 11, 11, 9, 7, 5, 3][i]; ge = np.radians(np.linspace(168 if i else 178, 12 if i else 2, K + 1)); gm = (ge[1:] + ge[:-1]) / 2
        bi = min(ap, a) * (.985 if i else 1.); inn = lambda g: np.stack([bi * np.cos(g), sp + (tp - sp) * np.sin(g) ** .92 + .35], -1)
        A0, B0 = inn(ge[:-1]), inn(ge[1:]); V = oblouk(a - lem * 1.5, s, t - lem * 1.6, gm); M = (A0 + B0) / 2
        dl = np.linalg.norm(V - M, axis=1); ok = dl > .8; A0, B0, V, M, gg = A0[ok], B0[ok], V[ok], M[ok], gm[ok]
        A1, B1 = A0 + (M - A0) * .16 + (V - M) * .1, B0 + (M - B0) * .16 + (V - M) * .1; V1 = V - (V - M) * .06
        for sm, qa, qb, qv, qa0, qb0, qv0 in zip(smer((0, 0, 1)), *[strany(p[:, 0], p[:, 1], np.full(len(p), a + .06)) for p in (A1, B1, V1)], *[strany(p[:, 0], p[:, 1], np.full(len(p), a + .2)) for p in (A1, B1, V1)]):
            m.tri('pevne', np.stack([qa, qb, qv], 1), None, SKLO[0], SKLO[1:]); w = .3 if a > 5 else .2; nn = np.repeat(sm[None], len(qa), 0)
            m.pasek(qa0, qv0, nn, w, SV, .95); m.pasek(qv0, qb0, nn, w, SV, .95)
            # skleněná výplň svítí slabě zevnitř
            c = (qa + qb + qv) / 3; m.tri('svetlo', np.stack([c + (qa - c) * .55 + sm * .03, c + (qb - c) * .55 + sm * .03, c + (qv - c) * .55 + sm * .03], 1), None, A(1, .82, .55), (.22, 0))
        # paprsčitá žebra mezi okny
        r0, r1 = inn(ge[1:-1]), oblouk(a - lem, s, t - lem, ge[1:-1]); k = np.linalg.norm(r1 - r0, axis=1) > .6
        for sm, q, r in zip(smer((0, 0, 1)), strany(r0[k][:, 0], r0[k][:, 1], np.full(k.sum(), a + .05)), strany(r1[k][:, 0], r1[k][:, 1], np.full(k.sum(), a + .05))): m.pruty(q, r, .28, .3, OCEL, up=sm)
        # stojaté drážky na klenbě
        for g in np.radians(np.arange(30, 151, 20)):
            p = oblouk(a, s, t, np.array([g]))[0]
            if a - abs(p[0]) > .8:
                for q, r in zip(strany(np.array([p[0]]), np.array([p[1]]), np.array([abs(p[0])])), strany(np.array([p[0]]), np.array([p[1]]), np.array([a - .3]))): m.pruty(q, r, .16, .16, OCEL)
        pred = (a, s, t)
    # jehla: vydutý jehlan přecházející v hrot
    y = np.array([268, 278, 283, 288, 294, 302, 311, 319.]); r = np.array([2.2, 1.75, 1.35, 1.02, .72, .45, .22, .04]); n = 4 if dal else 8; y, r = (y[[0, 2, 4, 7]], r[[0, 2, 4, 7]]) if dal else (y, r)
    m.rotacni((0, 0), np.c_[r * (1.3 if dal else 1), y], OCEL, n, hladke=False, f0=math.pi / 4)
    if not dal:
        for k in range(4): f = k * math.pi / 2 + math.pi / 4; m.pruty(np.c_[r[1:-1] * math.cos(f), y[1:-1], r[1:-1] * math.sin(f)], np.c_[r[2:] * math.cos(f), y[2:], r[2:] * math.sin(f)], .22, .22, OCEL)
        for k in range(4): f = k * math.pi / 2; m.pasek(A(1.7 * math.cos(f), 279, 1.7 * math.sin(f)), A(.75 * math.cos(f), 294, .75 * math.sin(f)), A(math.cos(f), .1, math.sin(f)), .35, SV, .5)
    m.bod(A(0, 319.3, 0), .35 if not dal else 1.2, CERVENA, 1., .25)

def orel(m, x, y, z, f, v=1.):
    """Nerezová orlí hlava vystupující z nároží směrem f."""
    d = A(math.cos(f), 0, math.sin(f)); t = A(-d[2], 0, d[0]); o = A(x, y, z)
    pr = [(-1.2, 1.1, 1.5, -.2), (.6, 1.0, 1.3, 0), (1.7, .75, 1.0, .25), (2.5, .85, 1.05, .45), (3.2, .6, .7, .45), (3.9, .14, .2, .05)]
    R = [np.array([o + d * s * v + t * a * w * v + UP * (c + b * h) * v for a, b in ((1, -1), (1, .5), (.45, 1), (-.45, 1), (-1, .5), (-1, -1), (1, -1))]) for s, w, h, c in pr]
    m.grid('pevne', np.array(R).transpose(0, 1, 2)[:, ::-1], None, NEREZ, hladke=False)
    for sg in (-1, 1):   # křídla přitisknutá ke stěně
        p = o + t * sg * .8 * v; q = [p - d * .8 * v, p + d * 1.4 * v + UP * -.3 * v, p + t * sg * 1.6 * v - d * 1.6 * v + UP * -.2 * v, p + t * sg * 1.2 * v - d * 1.4 * v + UP * 1.0 * v]
        m.dvoustranne('pevne', q[:2] + q[3:], NEREZ); m.dvoustranne('pevne', q[1:], NEREZ)

def stavba(dal=False):
    m = Model('chrysler', 5, .23); o = dict(barva=BAR)
    casti = [(C4, 18, o), (C15, 50, o), (C18, 70, o), (C23, 80, o), (C31, 92, o), (C59, 185, o), (C61, 198.5, o)]
    if dal: casti = [(p.simplify(2.2), h, q) for p, h, q in casti if h not in (70,)]
    pil = []
    def st(c, y0, y1, u0, i):
        d = np.diff(c, axis=0); L = np.linalg.norm(d, axis=1); d = nz(d); n = np.c_[-d[:, 1], d[:, 0]]
        for k in range(len(d)):
            if L[k] > 5: N = max(1, round(L[k] / 5.6)); s = np.linspace(0, L[k], N + 1); pil.append((c[k] + d[k] * np.clip(s, .5, L[k] - .5)[:, None], np.repeat(n[k][None], len(s), 0), y0, y1, i))
    pasy = [(0, 6, 25), (6, 9, (srgb('#25282b'), .3, .1)), (16.5, 18, CIHLA), (48.5, 50, SEDA), (68.7, 70, SEDA), (78.7, 80, SEDA), (87, 88, SEDA), (90.4, 92, SEDA), (183, 185, SEDA), (196.3, 198.5, OCEL)]
    m.hmota(casti, () if dal else pasy, strecha=(srgb('#85827b'), .9, 0.), atika=0 if dal else 1., na_stenu=None if dal else st, hladke=0)
    for p, n, y0, y1, i in pil: m.zebra(p, n, 6 if y0 < 1 else y0, y1 + .5, .3, 1.0, CIHLA, zada=.6)
    koruna(m, dal)
    if not dal:
        # šedé cihlové pásy na nárožích dříku
        for sx in (-1, 1):
            for sz in (-1, 1):
                x, z = (14.35 if sx > 0 else -14.35), (17.5 if sz > 0 else -17.5)
                for y in np.arange(98, 182, 7.6): m.kvadr((x + sx * .02 - sx * 2.2, y, z + sz * .0 - sz * .0), (4.5, 1.1, .5), SEDA, vynech='tb'); m.kvadr((x, y, z - sz * 2.2), (.5, 1.1, 4.5), SEDA, vynech='tb')
        # chladičové uzávěry s křídly v 31. patře
        for sx, sz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            x, z = 14.35 * sx, (20.2 if sz > 0 else -19.2); f = math.atan2(sz, sx); X, Z = x + .6 * math.cos(f), z + .6 * math.sin(f)
            m.rotacni((X, Z), [(.5, 86.5), (1.3, 87.6), (1.75, 89), (1.55, 90.2), (.9, 90.8), (1.05, 91.4), (.5, 92.3), (.12, 93.4), (0, 93.5)], NEREZ, 12)
            for g in (f + 1.9, f - 1.9):
                d = A(math.cos(g), 0, math.sin(g)); p = A(X, 90, Z) + d; q = [p + UP * -.8, p + d * 5.5 + UP * .3, p + d * 5 + UP * 1.4, p + UP * 1.2]
                q = [v + A(math.cos(f), 0, math.sin(f)) * .5 for v in q]; m.dvoustranne('pevne', q, NEREZ, .12)
        # osm orlů v 61. patře
        for x, z, f in ((15.0, 8.7, .75), (10.6, 17.9, .82), (-10.3, 17.9, 2.32), (-14.6, 8.7, 2.39), (-14.6, -9, -2.39), (-10.3, -17.9, -2.32), (10.6, -17.9, -.82), (15, -9, -.75)): orel(m, x * .97, 197.6, z * .97, f, 1.15)
        # nasvícení koruny ze 61. patra
        R = C61.buffer(-1.2).exterior; s = np.arange(0, R.length, 3.2); q = shapely.get_coordinates(shapely.line_interpolate_point(R, s)); m.bod(np.c_[q[:, 0], np.full(len(q), 198.1), q[:, 1]], .28, SV, .9)
        # vchody: trojúhelníkový portál z černé žuly
        for z, sg in ((32.75 - OZ, 1), (-30.15 - OZ, -1)): m.kvadr((0, 6, z), (11, 12, .9), (srgb('#1d1b1b'), .2, .1)); m.kvadr((0, 5, z + sg * .3), (6.5, 9.5, .7), SKLO); m.pasek(A(-3 * sg, 5, z + sg * .7), A(3 * sg, 5, z + sg * .7), A(0, 0, sg), 7.5, TEPLA, .35)
        for x, z, a, b, h in ((-20, 0, 6, 9, 3.5), (24, -18, 6, 5, 4), (-20, 22, 7, 5, 3)): m.kvadr((x, (50 if abs(z) > 1 else 18) + h / 2, z), (a, h, b), SEDA, vynech='b')
    m.otoc(ROT); m.uloz('chrysler' + ('_dal' if dal else ''))

if __name__ == '__main__':
    stavba(); stavba(True); C, S = math.cos(ROT), math.sin(ROT); x, z = WX + OX * C - OZ * S, WZ + OX * S + OZ * C
    k = [krabice(otocp(g, ROT), a, b) for g, a, b in ((C4, 0, 18), (C15, 18, 50), (C18, 50, 70), (C23, 70, 80), (C31, 80, 92), (C59, 92, 185), (C61, 185, 199), (obd(0, 0, 26, 24), 199, 228), (obd(0, 0, 20, 20), 228, 248), (obd(0, 0, 12, 12), 248, 264), (obd(0, 0, 5, 5), 264, 283), (obd(0, 0, 1.6, 1.6), 283, 319))]
    zapis('chrysler', 'newyork', 'Chrysler Building', x, z, 319, ['fe60f143-3e28-4128-838a-4288974ebb9b', 'ec6c862d-d1da-44d3-82b7-c03be0416aaa'], k)
