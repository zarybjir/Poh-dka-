"""Oculus (WTC Transportation Hub): bílá ocelová žebra jako křídla ptáka, prosklená páteř, uvnitř svítí."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -2231.93, 3714.85; ROT = .66514; BI = (srgb('#f1f0ec'), .4, .05); SK = (srgb('#a9b9bf'), .1, .35); SV = A(1., .97, .92); LX = 54.5
B = lambda x: 16.4 * np.maximum(1 - (np.abs(x) / 55.6) ** 2.1, 0) ** .62; q_ = lambda x: np.maximum(1 - (np.asarray(x) / 58.) ** 2, 0)
YS = lambda x: 7.5 + 21.5 * q_(x) ** .8; KZ = lambda x: 25.5 * q_(np.asarray(x) * 1.02) ** .55; KY = lambda x: 16.5 * q_(np.asarray(x) * 1.02) ** .5
def spodek(x, s, t):
    """Klenba od země (t=0) k páteři (t=1)."""
    b, y = B(x), YS(x); a = t * math.pi / 2; return np.stack(np.broadcast_arrays(x, y * np.sin(a) ** .95, s * (1.7 + (b - 1.7) * np.cos(a) ** .9)), -1)
def kridlo(x, s, t): return np.stack(np.broadcast_arrays(x + .10 * x * t, YS(x) + KY(x) * (t ** .8), s * (1.7 + KZ(x) * t ** 1.25)), -1)
def stavba(dal=False):
    m = Model('oculus', 0, .5); n = 13 if dal else 52; X = np.linspace(-LX + 1.2, LX - 1.2, n)
    # sklo mezi žebry
    xs = np.linspace(-LX, LX, 13 if dal else 40); t = np.linspace(0, 1, 4 if dal else 9); T, XX = np.meshgrid(t, xs, indexing='ij')
    for s in (-1, 1): G = spodek(XX, s, T) - np.array([0, .35, s * .35]); m.grid('svetlo', G if s > 0 else G[:, ::-1], None, None, SV * .9, (.16, 0.)) if dal else m.grid('pevne', G if s > 0 else G[:, ::-1], None, SK)
    P = np.stack([np.c_[xs, YS(xs) - .2, 0 * xs + 1.75], np.c_[xs, YS(xs) - .2, 0 * xs - 1.75]]); m.grid('pevne', P, None, (srgb('#1d2a33'), .08, .5))
    for s in (-1, 1):
        for x in X:
            if dal:
                a = spodek(x, s, np.array([0., .5, 1.])); b = kridlo(x, s, np.array([0, 1.])); W = np.r_[a, b[1:]]; m.pruty(W[:-1], W[1:], np.array([1., 1., 1.2]), .9, BI, up=A(0, .3, s)); continue
            a = spodek(x, s, np.linspace(0, 1, 8)); m.tah(a, .36, np.linspace(1.5, 1.1, 8), A(1, 0, 0), BI, konce=False)
            if abs(x) < 51: b = kridlo(x, s, np.linspace(0, 1, 7)); m.tah(b, .36, np.array([1.9, 1.8, 1.6, 1.35, 1.0, .7, .3]), A(1, 0, 0), BI)
        # obloukové nosníky páteře
        e = np.linspace(-LX, LX, 13 if dal else 41); c = np.c_[e, YS(e) + .2, 0 * e + s * 1.9]; m.tah(c, 1.1, 1.6 if not dal else 1.8, A(0, 0, 1), BI)
        # světlo: prosvícená klenba mezi žebry
        if dal:
            pass
        else:
            xm = (X[1:] + X[:-1]) / 2; tt = np.linspace(.1, .97, 6)
            for x in xm:
                p = spodek(x, s, tt) + np.array([0, -.12, -s * .12]); w = .55; v = np.stack([p - A(w, 0, 0), p + A(w, 0, 0)], 1); m.grid('svetlo', v if s > 0 else v[:, ::-1], None, None, SV, (.32, 0.))
            f = np.linspace(-50, 50, 41); h = kridlo(f, s, .0) + UP * .9 + A(0, 0, s * .4); m.bod(h, .16, SV, .8)
    if not dal: m.pasek(np.c_[e[:-1], YS(e[:-1]) - .05, 0 * e[1:]], np.c_[e[1:], YS(e[1:]) - .05, 0 * e[1:]], UP, 1.6, SV, .55); o = Polygon(np.r_[np.c_[e, B(e) + 1.6], np.c_[e, -B(e) - 1.6][::-1]]).buffer(.5); m.hranol(o, 0, .45, (srgb('#c9c7c1'), .7, 0.)); [m.kvadr((sg * 54.9, 6.0, 0), (1.6, 12.0, 6.4), BI) for sg in (-1, 1)]; [m.kvadr((sg * 55.72, 8.2, 0), (.1, 6, 4), (SV, .5, 0.), s='svetlo', uv2=(.5, 0.)) for sg in (-1, 1)]; [m.hranol(obd(sg * 53.5, 0, 6, 8), 0, 4.6, BI) for sg in (-1, 1)]; [m.plast(obd(sg * 53.6, 0, 6.1, 6.4), .5, 4, None, 'fasada', 25) for sg in (-1, 1)]
    else: [m.kvadr((sg * 54.9, 6.0, 0), (1.6, 12.0, 6.4), BI) for sg in (-1, 1)]
    m.otoc(ROT); m.uloz('oculus' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = []; E = np.linspace(-55, 55, 8)
    for a, b in zip(E[:-1], E[1:]):
        x = 0. if a < 0 < b else min(abs(a), abs(b)); bb, ys = float(B(x)), float(YS(x)); k += [krabice(otocp(sbox(a, -bb, b, bb), ROT), 0, ys * .8), krabice(otocp(sbox(a, -bb * .6, b, bb * .6), ROT), ys * .8, ys + 2)]
        for s in (-1, 1): kz, ky = float(KZ(x)), float(KY(x)); [k.append(krabice(otocp(sbox(a, *sorted((s * (1.7 + kz * u), s * (1.7 + kz * (u + .5)))), b) if False else Polygon([(a, s * (1.7 + kz * u)), (b, s * (1.7 + kz * u)), (b, s * (1.7 + kz * (u + .5))), (a, s * (1.7 + kz * (u + .5)))]), ROT), ys + ky * u * .9, ys + ky * min(1, u + .55) + .5)) for u in (0, .5)]
    zapis('oculus', 'newyork', 'Oculus', WX, WZ, 46, ['b63251e6-3c2b-44cb-8fb9-dd5de3984930'], k)
