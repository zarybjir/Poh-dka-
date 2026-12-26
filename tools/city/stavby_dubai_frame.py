"""Dubai Frame (150 m): zlatý rám ze dvou věží a visuté lávky, obklad s prstencovým vzorem."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = 6082.5, -7806.46; ROT = .372959; ZLATO = (srgb('#d9ab45'), .3, .9); ZT = (srgb('#9c7428'), .42, .85); SKL = (.95, .9, .8); SV = A(1., .74, .32)
XI, XO, D, HB, H = 28.2, 46.2, 7.4, 140., 150.3
def stavba(dal=False):
    m = Model('dubai_frame', 19, .37); LX = Polygon([(-XO, 0), (XO, 0), (XO, H), (-XO, H)], [[(-XI, 9.5), (-XI, HB), (XI, HB), (XI, 9.5)]])
    m.vytlac(LX, A(0, 0, .3), A(1, 0, 0), UP, -D, D, ZT)
    pr = 3.4   # šířka zlatého lemu
    # skleněné pásy ve středu ploch
    def pole(o, ea, a0, a1, y0, y1, svisle=True):
        """Plocha v rovině (ea, y) s normálou ea x y: sklo uprostřed, zlaté lemy s prstenci."""
        n = np.cross(ea, UP); g = lambda a, y, d: o + ea * a + UP * y + n * d
        m.quad('fasada', g(a0 + pr, y0, .06), g(a1 - pr, y0, .06), g(a1 - pr, y1, .06), g(a0 + pr, y1, .06), np.array([[(a0 + pr, y0), (a1 - pr, y0), (a1 - pr, y1), (a0 + pr, y1)]]), SKL, (19, m.rnd))
    hrany = []
    def lem(o, ea, eb, L, w):
        """Pás šířky w a délky L od o ve směru eb; dvě velikosti prstenců a okrajové lišty."""
        n = np.cross(ea, eb)
        for a in (.12, w - .12): m.pruty(o + ea * a + n * .15, o + ea * a + eb * L + n * .15, .3, .35, ZLATO, up=n)
        if dal: return
        k = max(1, int(round(L / (w * .92)))); s = L / k; f = np.arange(9) * math.pi / 4 + math.pi / 8
        for r0, r1, c, d in ((w * .47, w * .36, np.arange(k) + .5, .16), (w * .24, w * .13, np.arange(k) + .5, .2), (w * .2, w * .1, np.arange(1, k), .2)):
            C = o + ea * w / 2 + eb * (c * s)[:, None] + n * d; e = np.cos(f)[:, None] * ea + np.sin(f)[:, None] * eb
            a, b = C[:, None] + e[None] * r0, C[:, None] + e[None] * r1; m.quad('pevne', a[:, :-1].reshape(-1, 3), a[:, 1:].reshape(-1, 3), b[:, 1:].reshape(-1, 3), b[:, :-1].reshape(-1, 3), None, ZLATO[0], ZLATO[1:])
    for sg in (1, -1):
        ea = A(sg, 0, 0); o = A(0, 0, .3 + sg * D)
        for a0, a1 in ((-XO, -XI), (XI, XO)): pole(o, ea, a0, a1, 1, H - 2); lem(o + ea * a0, ea, UP, H, pr); lem(o + ea * (a1 - pr), ea, UP, H, pr)
        n = np.cross(ea, UP); q = [o + ea * a + UP * y + n * .06 for a, y in ((-XI, HB + 2.6), (XI, HB + 2.6), (XI, H - 2.6), (-XI, H - 2.6))]; m.quad('fasada', *q, np.array([[(-XI, 0), (XI, 0), (XI, 5.2), (-XI, 5.2)]]), SKL, (19, m.rnd))
        for y in (HB, H - 2.6): lem(o + ea * XI + UP * y, UP, -ea, 2 * XI, 2.6)
        q = [o + ea * a + UP * y + n * .06 for a, y in ((-XI, .6), (XI, .6), (XI, 8.4), (-XI, 8.4))]; m.quad('fasada', *q, np.array([[(-XI, 0), (XI, 0), (XI, 6), (-XI, 6)]]), (1, 1, 1), (25, m.rnd))
        # vnější a vnitřní boky věží
        for x, s2, y0, y1 in ((XO, 1, 0, H), (XI, -1, 9.5, HB)):
            X = sg * x; e2 = A(0, 0, -s2 * sg); o2 = A(X, 0, .3); pole(o2, e2, -D, D, y0 + 1, y1 - 1); lem(o2 - e2 * D + UP * y0, e2, UP, y1 - y0, pr); lem(o2 + e2 * (D - pr) + UP * y0, e2, UP, y1 - y0, pr)
        # světelné linky: vnější i vnitřní obrys
        N = n; w = .45 if not dal else 1.5; k = .55 if not dal else .8
        for x0, y0, x1, y1 in ((-XO + .1, 0, -XO + .1, H), (XO - .1, 0, XO - .1, H), (-XO, H - .1, XO, H - .1), (-XI - .1, 9.5, -XI - .1, HB), (XI + .1, 9.5, XI + .1, HB), (-XI, HB + .1, XI, HB + .1), (-XI, 9.4, XI, 9.4)): m.pasek(A(x0, y0, .3 + sg * (D + k)), A(x1, y1, .3 + sg * (D + k)), N, w, SV, .9, obe=not dal)
        if not dal:
            for x in (-37.2, 37.2):
                m.pasek([A(x + d, 14, .3 + sg * (D + .2)) for d in (-2.6, 0, 2.6)], [A(x + d, 138, .3 + sg * (D + .2)) for d in (-2.6, 0, 2.6)], N, .28, A(1, .85, .55), .55, .5)
                yy = np.arange(12, 146, 6.); m.pruty(np.c_[yy * 0 + x - 5.5, yy, yy * 0 + .3 + sg * (D + .12)], np.c_[yy * 0 + x + 5.5, yy + 0., yy * 0 + .3 + sg * (D + .12)], .3, .3, ZLATO)
                m.pruty(np.c_[yy[:-1] * 0 + x - 5.5, yy[:-1], yy[:-1] * 0 + .3 + sg * (D + .12)], np.c_[yy[:-1] * 0 + x + 5.5, yy[1:], yy[:-1] * 0 + .3 + sg * (D + .12)], .22, .22, ZLATO); m.pruty(np.c_[yy[:-1] * 0 + x + 5.5, yy[:-1], yy[:-1] * 0 + .3 + sg * (D + .12)], np.c_[yy[:-1] * 0 + x - 5.5, yy[1:], yy[:-1] * 0 + .3 + sg * (D + .12)], .22, .22, ZLATO)
            xx = np.arange(-27, 27.1, 3.); m.pruty(np.c_[xx, 0 * xx + HB + 2.6, 0 * xx + .3 + sg * (D + .12)], np.c_[xx, 0 * xx + H - 2.6, 0 * xx + .3 + sg * (D + .12)], .25, .25, ZLATO)
            m.kvadr((0, 5, sg * 10.6 + .3), (60, .5, 6), ZLATO); m.pasek(A(-30 * sg, 5, .3 + sg * 13.65), A(30 * sg, 5, .3 + sg * 13.65), N, .3, TEPLA, 1.); [m.rotacni((x, sg * 12.6 + .3), [(.3, 0), (.3, 4.8)], ZLATO, 8) for x in np.linspace(-28, 28, 8)]
    if not dal:   # skleněná podlaha lávky a střecha
        m.deska(obd(0, .3, 50, 5), HB - .05, (srgb('#16202a'), .08, .5), True); m.pasek([A(-26, HB - .1, z) for z in (-3, 3.6)], [A(26, HB - .1, z) for z in (-3, 3.6)], -UP, .3, BILE, .7)
        m.deska(obd(0, .3, 88, 11), H + .05, STRECHA); [m.kvadr((x, H + 1, .3), (9, 2, 6), HLINIK, vynech='b') for x in (-37, 37)]
    m.bod([A(x, H + (2.6 if not dal else 1.4), .3) for x in (-37, 37)], .4 if not dal else 1.2, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('dubai_frame' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); q = lambda cx, lx: otocp(obd(cx, .3, lx, 15), ROT)
    zapis('dubai_frame', 'dubaj', 'Dubai Frame', WX, WZ, 150.3, ['33aef9c5-788f-45e9-b9ca-951841c8f8ad'], [krabice(q(-37.2, 18), 0, 150.3), krabice(q(37.2, 18), 0, 150.3), krabice(q(0, 57), 0, 9.5), krabice(q(0, 57), HB, 150.3)])
