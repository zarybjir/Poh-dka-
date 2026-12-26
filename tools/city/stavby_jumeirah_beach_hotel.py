"""Jumeirah Beach Hotel (93 m, 26 podlaží): zvlněná deska ve tvaru mořské vlny, k moři prosklená, k pevnině balkony."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
from scipy.interpolate import PchipInterpolator as PI
WX, WZ = -4968.17, 2594.33; ROT = -1.098516; BI = (srgb('#eceae4'), .6, 0.); PI_ = (srgb('#dccdb6'), .85, 0.); STR = (srgb('#cfd4d8'), .35, .6); SV = A(.8, .92, 1.); FP = 3.55
ZA = PI([-144, -136.5, -119, -106, -86, -75, -59, -42, -35, -11.6, 10, 40, 62, 84.7, 97, 108.7, 121.4, 132, 139], [4.2, 6.5, 1, -1.5, -6.3, -7, -6.2, -4.8, -3, 5.5, 13, 20, 20, 14.9, 10.4, 4.9, -1.4, -7.4, -13.5])   # pevninská strana
ZB = PI([-144, -132, -118, -92, -75, -58, -45, -33, -20, -2, 7.5, 18, 36, 52, 67.5, 86, 102, 121, 133, 139], [-3.8, -9.5, -15.2, -20, -21.2, -19.9, -17.7, -14, -8.5, -1.6, 1.1, 3.4, 4.7, 4, 2.7, -1.5, -6.9, -15.6, -21.2, -18.5])   # strana k moři
H = PI([-144, -136, -100, -55, 0, 45, 82, 105, 124, 134, 139], [30, 34, 41, 54, 71, 86, 93, 91.5, 83, 71, 60])
def stavba(dal=False):
    m = Model('jumeirah_beach_hotel', 18, .47); X = np.linspace(-144, 139, 15 if dal else 57); X = np.r_[X[:-1], 136, 139] if not dal else X; X = np.unique(np.round(X, 3)); za, zb, h = ZA(X), ZB(X), H(X); lA = np.r_[0, np.cumsum(np.hypot(np.diff(X), np.diff(za)))]; lB = np.r_[0, np.cumsum(np.hypot(np.diff(X), np.diff(zb)))]
    # stěny: pevnina = balkony (zvenku zleva = -x při pohledu od +z), moře = modré sklo
    fA = np.c_[X, za]; fB = np.c_[X, zb][::-1]
    m.stena(fA, 0, h, None, 'fasada', 18, (1.1, 1.08, 1.02), 40, 0); m.stena(fB, 0, h[::-1], None, 'fasada', 0, (.85, 1., 1.15), 40, 0)
    for i, s in ((0, 1), (-1, -1)): c = np.array([[X[i], zb[i]], [X[i], za[i]]])[::s]; m.stena(c, 0, h[i], None, 'fasada', 0, (.85, 1., 1.15))
    # střecha: hladká vlna s přesahem
    p = 1.6; n = np.c_[-np.gradient((za + zb) / 2, X), 1 + 0 * X]; n = nz(n); a = np.c_[X + n[:, 0] * p, h + .3, za + n[:, 1] * p]; b = np.c_[X - n[:, 0] * p, h + .3, zb - n[:, 1] * p]; mid = (a + b) / 2 + UP * 1.6; m.grid('pevne', np.stack([a, mid, b]), None, STR)
    if not dal:
        m.grid('pevne', np.stack([b - UP * .1, a - UP * .1])[::-1], None, BI, flip=True)
        for q in (a, b): m.tah(q - UP * .1, 1.0, 1.1, A(0, 0, 1.), BI, konce=True)
        for q, s in ((a, 1), (b, -1)): d = nz(np.diff(q, axis=0)) * s; w = q + np.c_[n[:, 0], 0 * X, n[:, 1]] * s * .56; N = np.c_[n[:, 0], 0 * X, n[:, 1]] * s; P, Q = (w[:-1], w[1:]) if s > 0 else (w[1:], w[:-1]); m.pasek(P, Q, N[:-1], .4, SV, .95, .5)
        # vodorovné desky podlaží sledující vlnu
        for i in range(1, 27):
            y = i * FP
            for z, s, v in ((za, 1, 1.5), (zb, -1, .75)):
                ok = h > y + 1.2; j = np.flatnonzero(ok)
                if len(j) < 2: continue
                j = np.arange(j[0], j[-1] + 1); o = np.c_[X, 0 * X + y, z][j]; N = np.c_[n[:, 0], 0 * X, n[:, 1]][j] * s; q = o + N * v; t = .42 if s > 0 else .3
                k = slice(None) if s > 0 else slice(None, None, -1); o, q = o[k], q[k]
                m.grid('pevne', np.stack([q - UP * t, q + UP * t]), None, BI); m.grid('pevne', np.stack([q + UP * t, o + UP * t]), None, BI); m.grid('pevne', np.stack([o - UP * t, q - UP * t]), None, BI)
                if s > 0 and i % 2: d = q + N[k] * -.12 + UP * .95; m.pruty(d[:-1], d[1:], .06, .1, HLINIK, strany=3)
        # dělicí stěny balkonů: vodorovný rytmus po 8 m na pevninské straně
        for x in np.arange(-134, 130, 8.8): zz = float(ZA(x)); nn = nz(np.array([-float(ZA(x + .5) - ZA(x - .5)), 1.])); m.zebra(np.array([[x, zz]]), nn[None], 4, float(H(x)) - 1, 1.45, .35, PI_)
        # středové atrium: modrá skleněná příď a svislé světelné pásy
        t = np.linspace(-1, 1, 11); cx, R = 40, 15; pr = np.c_[cx + t * R, ZA(cx + t * R) + 6.5 * (1 - t ** 2) + .3]; m.stena(pr, 0, H(cx) - 9 + 0 * t, None, 'fasada', 0, (.8, 1., 1.2), 40); m.deska(Polygon(np.r_[pr, [[cx + R, ZA(cx + R) - .3], [cx - R, ZA(cx - R) - .3]]]), float(H(cx)) - 9, BI)
        for x, z in pr[[0, 2, 4, 6, 8, 10]]: m.pruty(A(x, 0, z + .2), A(x, float(H(cx)) - 8, z + .2), .7, .7, BI); m.pasek(A(x, 6, z + .62), A(x, float(H(cx)) - 10, z + .62), A(0, 0, 1), .22, SV, .7)
        # podnož
        for z, s in ((za, 1), (zb, -1)): j = np.arange(4, len(X) - 6); o = np.c_[X, z][j]; q = o + n[j] * s * 6; g = Polygon(np.r_[o - n[j] * s, q[::-1]]).buffer(0); m.hranol(g, 0, 5.4, PI_); m.plast(g.buffer(.05), .5, 4.7, None, 'fasada', 28); m.plast(g.buffer(.12), 4.9, 5.1, (TEPLA, .8, 0.), 'svetlo')
        # zakulacená příď na severovýchodním konci
        m.rotacni((133.5, -14.), [(8.4, 0), (8.4, 60), (7.6, 66), (5, 70), (0, 72)], (srgb('#7e98a8'), .12, .6), 24); [m.rotacni((133.5, -14.), [(8.4, y - .3), (9.1, y - .3), (9.1, y + .3), (8.4, y + .3)], BI, 24) for y in np.arange(FP, 60, FP)]
    else: q = a; m.pasek(q[:-1] + A(0, 0, .6), q[1:] + A(0, 0, .6), A(0, 0, 1.), 1.6, SV, .8, .5); q = b; m.pasek(q[1:] - A(0, 0, .6), q[:-1] - A(0, 0, .6), A(0, 0, -1.), 1.6, SV, .8, .5)
    m.bod(A(82, 96.5, 6.), .4 if not dal else 1.3, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('jumeirah_beach_hotel' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = []; E = np.linspace(-144, 141, 13)
    for a, b in zip(E[:-1], E[1:]): x = np.linspace(a, min(b, 139), 5); k.append(krabice(otocp(Polygon(np.r_[np.c_[x, ZA(x) + 1.5], np.c_[x, ZB(x) - 1][::-1]]), ROT), 0, float(H(x).max()) + 1.8))
    zapis('jumeirah_beach_hotel', 'dubaj', 'Jumeirah Beach Hotel', WX, WZ, 95, ['d0f03cfd-dab8-4aa0-a220-c9ed5ab4dc24'], k)
