"""Muzeum budoucnosti (77 m): nerezový prstenec s prázdným středem na zeleném pahorku, okna ve tvaru abstraktních kaligrafických tahů, v noci svítí."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = 4215.16, -5994.92; ROT = -.895646; CX = 15.; Zz = A(0, 0, 1.)
OB = np.array([(-15.9,-18.7),(-67.9,-14.3),(-70.3,-13.5),(-72.3,-12.0),(-73.7,-9.9),(-74.4,-7.5),(-74.3,-5.0),(-73.4,-2.7),(-71.9,-0.7),(-70.0,0.9),(-64.2,5.0),(-58.3,8.8),(-52.1,12.0),(-45.5,14.7),(-38.8,16.7),(-31.9,18.1),(-23.9,18.7),(-15.3,19.2),(29.0,20.0),(44.3,20.4),(48.7,20.2),(52.9,19.0),(56.8,16.9),(60.1,14.0),(62.6,10.5),(64.3,6.4),(65.1,2.1),(64.8,-2.3),(63.6,-6.5),(61.5,-10.4),(58.6,-13.7),(55.0,-16.3),(51.0,-18.0),(46.6,-18.7),(42.2,-18.5)])
OCEL = (srgb('#c6cbce'), .3, .85); SKLO = (srgb('#10171d'), .08, .5); TRAVA = (srgb('#5c7a3a'), .95, 0.); SV = A(.93, .97, 1.)
def S(t, f, d=0.):
    """Bod prstence: t po obvodu (svislá rovina), f kolem průřezu, d odstup od pláště."""
    t, f = np.broadcast_arrays(np.asarray(t, float), np.asarray(f, float)); c, s = np.cos(t), np.sin(t)
    O = np.stack([CX + 49 * c, 43.5 + 33.5 * s], -1); I = np.stack([CX + 3 + 19.5 * c, 48.5 + 14 * s], -1); M = (O + I) / 2; h = (O - I) / 2; a = np.linalg.norm(h, axis=-1); h = h / a[..., None]; b = 14.5 - 3.0 * s; g = lambda v: np.sign(v) * np.abs(v) ** .86
    x, z = (a + d) * g(np.cos(f)), (b + d) * g(np.sin(f)); return np.stack([M[..., 0] + h[..., 0] * x, M[..., 1] + h[..., 1] * x, z], -1)
def znaky(r):
    """Abstraktní kaligrafické tahy (ne skutečný text): seznam lomených čar v jednotkách výšky řádku a šířka znaku."""
    k = r.integers(0, 6); u = np.linspace(0, 1, 9); T = []
    if k == 0: T = [np.c_[.12 + .06 * np.sin(u * 2.4), .06 + .88 * u]]; w = .26
    elif k == 1: T = [np.c_[.08 + .92 * u, .42 - .36 * np.sin(u * math.pi) + .12 * u]]; w = 1.08
    elif k == 2: a = u * 5.6 - .4; T = [np.c_[.3 + .17 * np.cos(a), .42 + .14 * np.sin(a)], np.c_[.42 + .5 * u, .34 - .24 * np.sin(u * 2.6)]]; w = 1.0
    elif k == 3: v = np.linspace(0, 1, 15); T = [np.c_[.06 + .86 * v, .2 + .10 * np.abs(np.sin(v * 9.4))], np.c_[.92 + .05 * np.sin(u * 3), .2 + .66 * u]]; w = 1.06
    elif k == 4: a = -u * 4.1 + 1.2; T = [np.c_[.42 + .32 * np.cos(a), .32 + .26 * np.sin(a)], np.c_[.1 + .78 * u, .7 + .16 * u ** 2]]; w = .92
    else: T = [np.c_[.1 + .04 * np.sin(u * 3), .1 + .82 * u], np.c_[.1 + .5 * u, .1 + .1 * np.sin(u * 6)], np.c_[.62 - .03 * np.sin(u * 3), .12 + .74 * u]]; w = .76
    if r.random() < .75: x, y = w * r.uniform(.25, .75), r.uniform(.72, .9) if k in (1, 2) else r.uniform(-.02, .06); T += [np.array([[x + i * .13 - .045, y], [x + i * .13 + .045, y + .05]]) for i in range(r.integers(1, 3))]
    return T, w
def stavba(dal=False):
    m = Model('museum_budoucnosti', 20, .3); nt, nf = (25, 11) if dal else (97, 33); t = np.linspace(0, 2 * math.pi, nt); f = np.linspace(0, 2 * math.pi, nf); T, F = np.meshgrid(t, f, indexing='ij'); m.grid('pevne', S(T, F), None, OCEL, flip=True)
    r = np.random.default_rng(7); RAD = 9
    for k in range(RAD if not dal else 6):
        f0 = -math.pi + 2 * math.pi * k / (RAD if not dal else 6) + .2; df = 2 * math.pi / (RAD if not dal else 6); t0 = 0.
        while t0 < 2 * math.pi - .06:
            fm = f0 + df / 2; e = .01; Rt = np.linalg.norm(S(t0 + e, fm) - S(t0 - e, fm)) / (2 * e); Rf = np.linalg.norm(S(t0, fm + e) - S(t0, fm - e)) / (2 * e); H = Rf * df * .93
            if dal:
                dt = 9.5 / Rt; a, b, c = (t0 + dt * .1, t0 + dt * .8, fm + r.uniform(-.2, .2)); q = [S(a, c - .10, .5), S(b, c - .10, .5), S(b, c + .10, .5), S(a, c + .10, .5)]; m.quad('svetlo', *q, None, SV, (.3, 0)); t0 += dt; continue
            Z, w = znaky(r); h = H if H < 13 else 13; dt = w * h / Rt
            for p in Z:
                dot = len(p) == 2; X = p * h; d = np.gradient(X, axis=0); d = nz(np.c_[d, 0 * d[:, 0]])[:, :2]; per = np.c_[-d[:, 1], d[:, 0]]; u = np.linspace(0, 1, len(X)); sir = h * (.125 * (.35 + .65 * np.abs(np.sin(np.arctan2(d[:, 1], d[:, 0]) - .75))) * np.minimum(1, .35 + 4 * np.minimum(u, 1 - u)) if not dot else .065 + 0 * u)
                for kf, off, mat, s in ((1., .07, SKLO, 'pevne'), (.34, .14, (SV, .85, 0.), 'svetlo')):
                    L, P = [X + g * per * (sir * kf)[:, None] / (2 if not dot else 1.4) for g in (1, -1)]; W = np.stack([L, P], 0); m.grid(s, S(t0 + W[..., 0] / Rt, f0 + W[..., 1] / Rf + (df - h / Rf) / 2, off), None, mat, hladke=False, flip=True)
            t0 += dt * 1.06
    # pahorek
    n = 26 if dal else 72; R = shapely.geometry.polygon.orient(Polygon(OB), -1).exterior; c = shapely.get_coordinates(shapely.line_interpolate_point(R, np.linspace(0, R.length, n + 1))); s = np.linspace(1.04, .55, 3 if dal else 8); o = A(8, .5); y = 11.5 * (1 - np.clip((s - .55) / .49, 0, 1) ** 1.7)
    P = np.stack([np.c_[o[0] + (c[:, 0] - o[0]) * k, np.full(n + 1, h), o[1] + (c[:, 1] - o[1]) * k] for k, h in zip(s, y)]); m.grid('pevne', P, None, TRAVA); m.deska(Polygon(P[-1][:, [0, 2]]), y[-1], (srgb('#b8b2a6'), .8, 0.))
    if not dal:
        for i, w in ((0, .5), (3, .3), (5, .3)):
            q = P[i] + UP * .25; d = nz(q[1:] - q[:-1]); nn = np.c_[-d[:, 2], 0 * d[:, 0], d[:, 0]]; m.pruty(q[:-1], q[1:], .7, .5, (srgb('#cfcac0'), .8, 0.)); m.pasek(q[:-1] + nn * .4, q[1:] + nn * .4, nn, w * .4, TEPLA, .8)
        # prosklené vstupy v patě a čočka vchodu
        for sg in (-1, 1): m.hranol(obd(CX - 4, sg * 17.5, 30, 6), 0, 6.5, BILA); m.plast(obd(CX - 4, sg * 17.6, 28, 6.1), .4, 5.8, None, 'fasada', 25); m.pasek(A(CX - 4 - sg * 15, 6.2, sg * 20.7), A(CX - 4 + sg * 15, 6.2, sg * 20.7), Zz * sg, .25, TEPLA, 1.)
        g = np.linspace(0, 2 * math.pi, 65)[:-1]; a = S(g, math.pi, .1); 
        for zz in (-1, 1): p = S(g, math.pi - zz * .45, .15); q = np.roll(p, -1, 0); m.pruty(p, q, .22, .22, (SV, .8, 0.), 'svetlo', strany=3)
    m.bod(S(np.array([math.pi / 2]), 0., .6), .4 if not dal else 1.3, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('museum_budoucnosti' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = [krabice(otocp(Polygon(OB), ROT), 0, 9)]
    for i in range(12):   # prstenec po obloucích, střed zůstává volný
        t = np.linspace(i, i + 1, 5) * math.pi / 6; p = np.concatenate([S(t, 0.), S(t, math.pi)]); a, b = p.min(0), p.max(0)
        for u in np.linspace(0, .5, 2): ya, yb = a[1] + (b[1] - a[1]) * u, a[1] + (b[1] - a[1]) * (u + .5); q = S(np.repeat(t, 9), np.tile(np.linspace(0, 2 * math.pi, 9), 5)); q = q[(q[:, 1] >= ya - 1) & (q[:, 1] <= yb + 1)]; k.append(krabice(otocp(sbox(q[:, 0].min(), -13, q[:, 0].max(), 13), ROT), ya, yb)) if len(q) > 2 else None
    zapis('museum_budoucnosti', 'dubaj', 'Muzeum budoucnosti', WX, WZ, 77, ['ac3089e7-d94c-440d-8bbd-f8894ac55b2e', 'f88658ed-2674-4420-8a68-2712efeab4e0'], k)
