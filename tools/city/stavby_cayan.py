"""Cayan Tower (306 m): 75 podlaží, každé pootočené o 1,2 stupně, celkem 90."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -9566.28, 8654.17; ROT = -.879398; N = 75; HP = 4.0; Y0 = 6.; KOV = (srgb('#cfc9bd'), .42, .55); PAN = (srgb('#b9b3a7'), .5, .45); SV = A(.95, .97, 1.)
PUD = np.array([(-20, -13), (-15, -18.6), (0, -19.4), (15, -18.6), (20, -13), (20.6, 0), (20, 13), (15, 18.6), (0, 19.4), (-15, 18.6), (-20, 13), (-20.6, 0)], float)
def stavba(dal=False):
    m = Model('cayan', 21, .62); g0 = Polygon(PUD) if not dal else Polygon([(-18.6, -17), (18.6, -17), (18.6, 17), (-18.6, 17)]); r = np.random.default_rng(3)
    if dal:
        k = 16; ys = np.linspace(0, Y0 + N * HP, k + 1); ang = np.radians(90) * np.clip((ys - Y0) / (N * HP), 0, 1); c = np.asarray(shapely.geometry.polygon.orient(g0.buffer(1.5, join_style='bevel'), -1).exterior.coords); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
        P = np.stack([np.c_[c[:, 0] * math.cos(a) - c[:, 1] * math.sin(a), np.full(len(c), y), c[:, 0] * math.sin(a) + c[:, 1] * math.cos(a)] for a, y in zip(ang, ys)]); uv = np.stack(np.broadcast_arrays(L[None], ys[:, None] * .85), -1); m.grid('fasada', P, uv, None, (1.25, 1.25, 1.3), (21, m.rnd), hladke=False); m.deska(Polygon(P[-1][:, [0, 2]]), ys[-1], STRECHA)
    else:
        for i in range(N):
            a = math.radians(90) * i / (N - 1); g = otocp(g0, a); y = Y0 + i * HP; c = np.asarray(shapely.geometry.polygon.orient(g, -1).exterior.coords); d = np.diff(c, axis=0); L = np.linalg.norm(d, axis=1); nn = nz(np.c_[-d[:, 1], d[:, 0]]); uu = np.r_[0, np.cumsum(np.maximum(1, np.round(L / 3.2)) * 3.6)]
            q = lambda j, yy: np.c_[c[j][:, 0], np.full(len(j), yy), c[j][:, 1]]; j = np.arange(len(d)); N3 = np.repeat(np.c_[nn[:, 0], 0 * nn[:, 0], nn[:, 1]][:, None], 4, 1); uv = np.stack([np.c_[uu[:-1], 0 * j + i * 3.4], np.c_[uu[1:], 0 * j + i * 3.4], np.c_[uu[1:], 0 * j + (i + 1) * 3.4], np.c_[uu[:-1], 0 * j + (i + 1) * 3.4]], 1)
            m.quad('fasada', q(j, y), q(j + 1, y), q(j + 1, y + HP), q(j, y + HP), uv, (1.25, 1.25, 1.3), (21, m.rnd), N3)
            v = g.buffer(.55, join_style='mitre'); m.plast(v, y - .42, y + .42, KOV); pr = v.difference(g.buffer(-.5)); m.deska(pr, y + .42, KOV); m.deska(pr, y - .42, KOV, True)
            # sloupky v rozích a perforované stínicí panely
            p = c[:-1]; o = nz(p); m.pruty(np.c_[p[:, 0] + o[:, 0] * .15, 0 * p[:, 0] + y + .4, p[:, 1] + o[:, 1] * .15], np.c_[p[:, 0] + o[:, 0] * .15, 0 * p[:, 0] + y + HP - .4, p[:, 1] + o[:, 1] * .15], .8, .8, KOV)
            for k in range(len(d)):
                n = int(L[k] / 3.2)
                for z in range(n):
                    if (z * 2 + i + k) % 5 not in (0, 2): continue
                    s = (z + .5) / n; t = c[k] + d[k] * s + nn[k] * .38; e = d[k] / L[k]; b = 1.25; P = [A(t[0] - e[0] * b, y + .42, t[1] - e[1] * b), A(t[0] + e[0] * b, y + .42, t[1] + e[1] * b)]; m.quad('pevne', P[0], P[1], P[1] + UP * (HP - .84), P[0] + UP * (HP - .84), None, PAN[0], PAN[1:])
        g = otocp(g0, math.pi / 2); y = Y0 + N * HP; m.deska(g, y - 1.2, STRECHA); m.plast(g.buffer(.4, join_style='mitre'), y - .4, y + 3.4, KOV); at = g.buffer(.4, join_style='mitre').difference(g.buffer(-.3)); m.deska(at, y + 3.4, KOV); [m.stena(np.asarray(R.coords) if R.is_ccw else np.asarray(R.coords)[::-1], y - 1.2, y + 3.4, KOV) for R in at.interiors]
        m.hranol(obd(0, 0, 16, 14), y - 1.2, y + 4.6, BILA); m.plast(g.buffer(.5, join_style='mitre'), y + 2.2, y + 2.6, (SV, .9, 0.), 'svetlo')
        for a in range(4):   # svislé stoupající linky světla v rozích
            p = PUD[[0, 4, 6, 10][a]]; i = np.arange(0, N); f = np.radians(90) * i / (N - 1); w = p * 1.055; Q = np.c_[w[0] * np.cos(f) - w[1] * np.sin(f), Y0 + i * HP + .5, w[0] * np.sin(f) + w[1] * np.cos(f)]; o = nz(Q * [1, 0, 1]); m.pasek(Q, Q + UP * (HP - 1), o, .22, SV, .5)
        # přízemí
        m.plast(Polygon(PUD * .93), 0, Y0, None, 'fasada', 25); m.hranol(Polygon(PUD * 1.3), 0, .5, (srgb('#a9a296'), .8, 0.)); m.hranol(Polygon(PUD * 1.14), Y0 - 1.1, Y0 - .3, KOV, spodek=True); m.plast(Polygon(PUD * 1.145), Y0 - .85, Y0 - .6, (TEPLA, 1., 0.), 'svetlo'); [m.kvadr((x, 2.7, z), (1.2, 5.4, 1.2), KOV) for x, z in PUD * 1.04]
    if dal: m.plast(otocp(g0.buffer(1.7), math.pi / 2), 303, 305, (SV, .8, 0.), 'svetlo')
    m.bod([A(x, 310.6 if not dal else 308, z) for x, z in ((-14, -14), (14, 14))], .4 if not dal else 1.3, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('cayan' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = []
    for i in range(6): a = ROT + math.radians(90) * (i + .5) / 6; k.append(krab(0, 0, 41, 38, a, i * 51, (i + 1) * 51 + (4.6 if i == 5 else 0)))
    zapis('cayan', 'dubaj', 'Cayan Tower', WX, WZ, 310, ['3a897338-dd7e-48f9-a18c-8bae740f7795'], k)
