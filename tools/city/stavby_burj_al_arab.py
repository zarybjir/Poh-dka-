"""Burdž al-Arab (321 m): půdorys V, bílá membrána atria, dvě ocelové tětivy s příhradami, stožár, heliport a visutá restaurace."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -5511.3 - 55, 2638.6 - 57; ROT = math.radians(37.4); FI = math.radians(22.5); TF = math.tan(FI); H = 202.
from scipy.interpolate import PchipInterpolator, CubicSpline
xf = PchipInterpolator([0, 50, 100, 150, 202, 215], [88, 93.5, 90, 80, 65.5, 61.5]); BI = (srgb('#eef0f0'), .5, .05); MEM = (srgb('#f3f3ef'), .75, 0.); SV = A(.93, .97, 1.)
tet = CubicSpline([0, 60, 130, 195, 245, 279], np.array([[87, 48.5], [84.5, 46], [73, 38.5], [52, 27], [27, 14.5], [4, 5.0]]))
def T(y, s): p = tet(y); return np.stack(np.broadcast_arrays(p[..., 0], y, s * p[..., 1]), -1)
def stavba(dal=False):
    m = Model('burj_al_arab', 2, .71); Ys = np.linspace(0, H, 6 if dal else 15); bar = (.80, .95, 1.22); SI = 13.5   # šířka čela křídla
    X = xf(Ys); F = np.stack([X, Ys, X * TF], -1); L = X / math.cos(FI)
    for s in (-1, 1):
        a = np.stack([np.full(len(Ys), 1.5), Ys, np.full(len(Ys), s * 2.)], -1); f = F * [1, 1, s]; P = np.stack([a, f], 1); uv = np.stack([np.c_[0 * Ys, Ys], np.c_[L, Ys]], 1)
        if s > 0: P, uv = P[:, ::-1], uv[:, ::-1] * [-1, 1]
        P = P[:, ::-1] if False else P; m.grid('fasada', P[:, ::-1] if s < 0 else P[:, ::-1], uv[:, ::-1], None, bar, (2, m.rnd), hladke=False)
        # čelo křídla (modré pruhy) od hrany dovnitř
        i = f + (np.stack([X * 0 + 1.6, 0 * Ys, -s * SI * np.ones(len(Ys))], -1)); P = np.stack([i, f] if s > 0 else [f, i], 1); w = np.array([0, SI] if s > 0 else [0, SI]); uv = np.stack(np.broadcast_arrays(w[None], Ys[:, None]), -1); m.grid('fasada', P[:, ::-1], uv, None, bar, (2, m.rnd), hladke=False)
        if not dal:
            for y in np.arange(7.2, H, 7.2):   # bílé pásy dvoupodlaží
                x = float(xf(y)); p = [A(1.5, y, s * 2.), A(x, y, s * x * TF), A(x + 1.6, y, s * (x * TF - SI))]; k = A(math.sin(FI), 0, -s * math.cos(FI)) * -.0
                m.pruty(np.array(p[:2]), np.array(p[1:]), 1.1, .85, BI, konce=True)
            m.tah(np.array([[float(xf(y)) + .4, y, s * float(xf(y)) * TF] for y in np.linspace(0, H + 5, 16)]), 1.5, 1.5, A(0, 0, 1), BI)
    # membrána atria: mírně vypouklá, s 12 vodorovnými pásy
    n = 5 if dal else 13; v = np.linspace(-1, 1, n); Y2 = np.linspace(4, H, 5 if dal else 37); xx = xf(Y2)[:, None] + 1.6 + (6.5 * (1 - v ** 2))[None] + (0 if dal else (.55 * np.abs(np.sin(np.arange(37) * math.pi / 3)))[:, None]); zz = (xf(Y2) * TF - SI)[:, None] * v[None]
    M = np.stack([xx, np.repeat(Y2[:, None], n, 1), zz], -1); m.grid('pevne', M[:, ::-1], np.stack([-zz, np.repeat(Y2[:, None], n, 1)], -1)[:, ::-1], MEM)
    def pas(y0, y1, sila, d=.12):
        q = np.array([y0, y1]); x = xf(q)[:, None] + 1.6 + 6.5 * (1 - v ** 2)[None] + d + (0 if dal else .5); z = (xf(q) * TF - SI)[:, None] * v[None] * .985; P = np.stack([x, np.repeat(q[:, None], n, 1), z], -1); m.grid('svetlo', P[:, ::-1], None, None, A(.93, .96, 1.), (sila, .5))
    if dal: [pas(y, y + 16, .3, 1.) for y in np.arange(12, 190, 32.)]
    else:
        for i in range(12): y = 6 + i * 16.4; pas(y + 1.2, y + 5.2, .34); pas(y + 6.5, y + 9.5, .24); pas(y + 10.8, y + 12.6, .15); m.tah(M[min(3 * i, 36)][::-1] + A(.3, 0, 0), .35, .5, A(1, 0, 0), BI, konce=False)
    # střecha a atika
    r = Polygon([(1.5, -2), (float(xf(H)), -float(xf(H)) * TF), (float(xf(H)) + 1.6, -float(xf(H)) * TF + SI), (float(xf(H)) + 8, 0), (float(xf(H)) + 1.6, float(xf(H)) * TF - SI), (float(xf(H)), float(xf(H)) * TF), (1.5, 2)]); m.hranol(r, H, H + 1.2, BI)
    if not dal:
        m.deska(r.buffer(-1.5), H + 1.25, (srgb('#b9a88c'), .85, 0.)); m.hranol(obd(38, 0, 26, 18), H + 1.2, H + 7.5, BI); m.plast(obd(38, 0, 26.2, 18.2), H + 2.4, H + 5.6, None, 'fasada', 0); m.hranol(kruh(52, 0, 7, 20), H + 1.2, H + 4.5, BI)
        c = np.asarray(shapely.geometry.polygon.orient(r.buffer(.05), -1).exterior.coords); P = np.c_[c[:-1, 0], np.full(len(c) - 1, H + .7), c[:-1, 1]]; Q = np.c_[c[1:, 0], np.full(len(c) - 1, H + .7), c[1:, 1]]; d = nz(Q - P); m.pasek(P, Q, np.c_[-d[:, 2], 0 * d[:, 0], d[:, 0]], .35, SV, .9)
    # hřbet: dvě svislé nohy, prosklený výtah
    for s in (-1, 1):
        b = np.array([[-6, 0, s * 9.5], [-3.5, 26, s * 7.2], [-2.5, 60, s * 6.4], [-2.5, 205, s * 6.4], [-.5, 250, s * 5.4], [2.5, 279, s * 4.2]]); m.tah(b, 4.2, np.array([7, 6.4, 6, 6, 5, 2.4]), A(0, 0, 1), BI)
    m.hranol(obd(-1.5, 0, 7, 8.4), 0, 250 if not dal else 215, (srgb('#7f98a8'), .15, .6)); 
    if not dal:
        for y in np.arange(10, 268, 8.0): m.kvadr((-2.6 if y < 210 else -.5, y, 0), (6.6, .9, 9.5), BI)
        m.pasek(A(-5.05, 12, 0), A(-5.05, 246, 0), A(-1, 0, 0), .5, SV, .7)
    # tětivy
    Yt = np.linspace(0, 279, 8 if dal else 25)
    for s in (-1, 1):
        P = T(Yt, s); P[0] = T(0., s); m.tah(P, np.linspace(4.8, 2.6, len(Yt)), np.linspace(6.6, 3.0, len(Yt)), A(.4, 0, -s * 1.), BI)
        o = T(Yt, s); nn = nz(np.c_[np.full(len(Yt), .35), 0 * Yt, np.full(len(Yt), s * 1.)]); m.pasek(o[:-1] + nn[:-1] * 3.1, o[1:] + nn[1:] * 3.1, nn[1:], .5 if not dal else 1.6, SV, .85, obe=not dal)
        # vodorovná táhla a šikmé příhrady
        for j, (y0, y1) in enumerate(((58, 62), (116, 121), (172, 177))):
            p = T(float(y0), s); q = A(-2.5, y1, s * 7.5); d = q - p; q0 = p + d * .02
            m.pruty(p, q, 4.2, 4.6, BI, up=A(0, 1, 0)) if not dal else m.pruty(p, q, 4, 4.4, BI)
            p2, q2 = A(-2.5, (y1 - 53) if j else 8, s * 7.5), T(float(y0 - 5), s)
            if dal: m.pruty(p2, q2, 1.8, 1.8, BI); continue
            e = nz(q2 - p2); u = nz(np.cross(e, A(e[2], 0, -e[0]))); u = u if u[1] > 0 else -u; w = np.cross(e, u); N = 9; f = np.linspace(0, 1, N + 1)[:, None]; tr = [p2 + (q2 - p2) * f + o for o in (u * 1.5, -u * .9 + w * 1.4, -u * .9 - w * 1.4)]
            for a in tr: m.pruty(a[:1], a[-1:], .7, .7, BI)
            for a, b in ((0, 1), (1, 2), (2, 0)): m.pruty(tr[a][:-1], tr[b][1:], .35, .35, BI)
        if not dal: m.bod(T(np.arange(20, 275, 16.), s) + nn[0] * 3.4, .5, A(1, 1, 1), 1., .75)
    # stožár
    m.rotacni((1.5, 0), [(2.2, 205), (2.0, 270), (1.7, 300), (1.0, 318), (.4, 321), (0, 321)] if not dal else [(2.2, 205), (1.6, 300), (0, 321)], BI, 5 if dal else 14)
    if not dal:
        for y in np.arange(214, 276, 7.5): m.kvadr((1.5, y, 0), (1.6, .8, 11 - (y - 214) * .05), BI)
        for y in (285, 296, 307): m.rotacni((1.5, 0), [(2.1, y), (2.1, y + .6)], (SV, .9, 0.), 12, 'svetlo')
    m.svetlo(A(3.8, 282, 0), A(2.7, 316, 0), .4 if not dal else 1.4, SV, .8); m.bod(A(1.5, 321.6, 0), .7 if not dal else 1.8, CERVENA, 1., .25)
    # restaurace Al Muntaha: vodorovná kapsle napříč hřbetem
    kap = sbox(-11, -27, 3, 27).union(affinity.translate(kruh(0, 0, 7, 8 if dal else 24), -4, 27)).union(affinity.translate(kruh(0, 0, 7, 8 if dal else 24), -4, -27)); kap = kap if not dal else kap.convex_hull
    m.plast(kap, 196, 204.5, BI); m.deska(kap, 204.5, BI); m.deska(kap, 196, BI, True); m.plast(kap.buffer(.12), 198.2, 202.6, None, 'fasada', 0, (.8, .9, 1.1))
    if not dal:
        for y in (196.2, 203.2): m.plast(kap.buffer(.5), y, y + 1.1, BI); m.deska(kap.buffer(.5).difference(kap), y + 1.1, BI); m.deska(kap.buffer(.5).difference(kap), y, BI, True)
        m.plast(kap.buffer(.55), 197.35, 197.6, (SV, .9, .5), 'svetlo')
        for s in (-1, 1): m.pruty(np.array([[-4, 196, s * 20]]), np.array([[-2.5, 180, s * 8]]), 1.4, 1.6, BI)
    # heliport
    hx, hy = 78.5, 211.; m.rotacni((hx, 0), [(3.5, hy - 5.2), (9, hy - 2.6), (12.4, hy - 1.1), (12.4, hy)], BI, 10 if dal else 40); m.deska(kruh(hx, 0, 12.4, 10 if dal else 40), hy, (srgb('#4f7d5b'), .8, 0.)); m.pruty(A(hx - 2, hy - 4.2, 0), A(66, 200, 0), 3.4, 3, BI)
    if not dal:
        ring = kruh(hx, 0, 8.4, 40).difference(kruh(hx, 0, 7.7, 40)); m.deska(ring, hy + .05, (srgb('#e9d44a'), .7, 0.)); pis = unary_union([sbox(-2.2, -2.6, -1.4, 2.6), sbox(1.4, -2.6, 2.2, 2.6), sbox(-1.5, -.4, 1.5, .4)]); m.deska(affinity.translate(affinity.rotate(pis, 90, (0, 0)), hx, 0), hy + .05, BILA)
        for s in (-1, 1): m.pruty(np.array([[hx, hy - 3.4, s * 6.]]), np.array([[63, 196, s * 16]]), 1.0, 1.0, BI); m.pruty(np.array([[hx - 6, hy - 2.6, s * 7.]]), np.array([[62, 203, s * 17]]), .9, .9, BI)
        g = np.arange(24) * math.pi / 12; m.bod(np.c_[hx + 12.2 * np.cos(g), 0 * g + hy + .25, 12.2 * np.sin(g)], .22, A(.3, 1, .45), 1.); m.rotacni((hx, 0), [(13.8, hy - 1.4), (13.8, hy - 1.2)], HLINIK, 40)
        g = np.arange(40) * math.pi / 20; q = np.c_[np.cos(g), 0 * g, np.sin(g)]; m.pruty(q * 12.4 + A(hx, hy - .6, 0), q * 13.8 + A(hx, hy - 1.3, 0), .12, .12, HLINIK, strany=3)
    # podnož: terasy, vstup, přístavby
    if not dal:
        m.hranol(Polygon([(-14, -10), (60, -44), (100, -44), (108, 0), (100, 44), (60, 44), (-14, 10)]), 0, 1.0, (srgb('#c9b894'), .85, 0.)); m.hranol(obd(104, 0, 14, 22), 5.2, 6.2, BI, spodek=True); m.pasek(A(111.05, 5.7, 10.5), A(111.05, 5.7, -10.5), A(1, 0, 0), .4, TEPLA, 1.)
        for z in (-9, 9): m.rotacni((109, z), [(.5, 1), (.5, 5.2)], BI, 8)
        m.plast(obd(92, 0, 18, 46), 1, 7, None, 'fasada', 25); m.deska(obd(92, 0, 18, 46), 7, BI)
        for s in (-1, 1): m.hranol(obd(87, s * 48.5, 9, 9, .5 * s), 0, 5.5, (srgb('#d8ccb2'), .85, 0.))
    m.otoc(ROT); m.uloz('burj_al_arab' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); q = lambda g: otocp(g, ROT); vk = lambda x: Polygon([(1, -2), (x, -x * TF), (x + 6, 0), (x, x * TF), (1, 2)]); k = []
    for a, b in ((0, 100), (100, 160), (160, 203)): x = float(xf(a)); k += [krabice(q(obd(x * .5, s * x * TF * .5 - s * 3, x * 1.05, 17, s * FI)), a, b) for s in (-1, 1)] + [krabice(q(obd(x - 9, 0, 24, x * TF * 1.5)), a, b), krabice(q(obd(x * .62, 0, x * .4, x * TF * .8)), a, b)]
    for s in (-1, 1):
        for a, b in ((0, 60), (60, 120), (120, 170), (170, 210), (210, 245), (245, 279)): p0, p1 = T(float(a), s), T(float(b), s); k.append(krabice(q(LineString([p0[[0, 2]], p1[[0, 2]]]).buffer(3)), a, b))
        for y in (60, 118, 174): p0, p1 = T(float(y), s), A(-2.5, y, s * 7.5); k.append(krabice(q(LineString([p0[[0, 2]], p1[[0, 2]]]).buffer(2.2)), y - 3, y + 4))
    k += [krabice(q(obd(-2, 0, 9, 18)), 0, 279), krabice(q(obd(1.5, 0, 4, 4)), 279, 321), krabice(q(obd(-4, 0, 14, 68)), 196, 205), krabice(q(obd(78.5, 0, 25, 25)), 206, 211.5)]
    zapis('burj_al_arab', 'dubaj', 'Burdž al-Arab', WX, WZ, 321, ['aac5be58-34d6-4b14-9792-249e293eff6c', 'f3414b26-6918-405a-b767-cc7d9d6ca89b', '38bcb364-444b-4481-8859-83871a2f4a72', 'a48fdb87-fa55-4e89-be66-868eb452d401'], k)
