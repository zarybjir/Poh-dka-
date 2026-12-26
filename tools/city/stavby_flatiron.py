"""Flatiron Building (87 m, 1902): klínový půdorys se zaobleným břitem, terakota, arkýře, mohutná římsa."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -393.0, 443.92; ROT = -1.0598216; VA = (srgb('#cfc3a8'), .85, 0.); TV = (srgb('#a99c82'), .88, 0.); SK = (srgb('#1b2126'), .12, .4)
OB = Polygon([(-21.7,15.9),(-21.5,16.7),(-21.2,17.2),(-20.8,17.7),(-20.1,18.2),(-19.3,18.4),(-18.5,18.4),(6.6,7.7),(31.7,-3.1),(33.2,-4.5),(33.6,-5.4),(33.7,-5.9),(33.7,-6.9),(33.6,-7.4),(33.3,-8.4),(32.7,-9.2),(32.3,-9.5),(31.5,-10.1),(30.5,-10.5),(-18,-10.5),(-18.9,-10.4),(-19.9,-10),(-20.6,-9.5),(-21.3,-8.7),(-21.6,-7.8),(-21.7,-7.4)])
def stavba(dal=False):
    m = Model('flatiron', 6, .55); g = OB.simplify(.7 if dal else .03); BR = (1.0, .95, .84); PS = [(0, 1.2, TV)]
    m.plast(g, 0, 1.2, TV); m.plast(g, 1.2, 7.8, None, 'fasada', 24 if False else 25, BR, 40); m.plast(g, 7.8, 78, None, 'fasada', 6, BR, 40); m.plast(g, 78, 84, VA, hladke=40); R = shapely.geometry.polygon.orient(g, -1).exterior
    def rim(y0, y1, v0, v1, mat=VA):
        """Profilovaná římsa po obvodu."""
        a, b = g.buffer(v0, quad_segs=3), g.buffer(v1, quad_segs=3); m.plast(b, (y0 + y1) / 2, y1, mat, hladke=40); m.plast(a, y0, (y0 + y1) / 2, mat, hladke=40); m.deska(b.difference(g.buffer(-.1)), y1, mat); m.deska(b.difference(a.buffer(-.1)), (y0 + y1) / 2, mat, True); m.deska(a.difference(g.buffer(-.1)), y0, mat, True)
    if dal: m.plast(g.buffer(1.6), 81.5, 84.8, VA); m.deska(g.buffer(1.6), 84.8, STRECHA); m.deska(g.buffer(1.6).difference(g), 81.5, VA, True); m.plast(g.buffer(.4), 14, 15.4, VA); m.hranol(Polygon([(25, -5), (25, -7), (-16.8, -6.9), (-16.7, 13)]), 84.8, 88, TV)
    else:
        for y0, y1, a, b in ((7.4, 8.4, .25, .6), (14.6, 16.2, .35, .95), (62.0, 63.2, .25, .6), (69.6, 70.6, .2, .5), (77.4, 78.6, .3, .7)): rim(y0, y1, a, b)
        rim(81.2, 83.4, .7, 1.5); rim(83.4, 84.6, 1.7, 2.1); v = g.buffer(1.0); m.plast(v, 84.6, 86.4, VA); m.deska(v.difference(g.buffer(-.1)), 86.4, VA); m.deska(g, 84.8, STRECHA); [m.stena((np.asarray(q.coords) if q.is_ccw else np.asarray(q.coords)[::-1]), 84.8, 86.4, VA) for q in g.buffer(-.1).difference(Point(1e4, 0)).exterior.coords and [g.buffer(-.1).exterior]]
        L = R.length; bd = lambda s: shapely.get_coordinates(shapely.line_interpolate_point(R, s)); tn = lambda s: nz(bd(np.minimum(s + .1, L)) - bd(np.maximum(s - .1, 0)))
        def zb(s, y0, y1, v, w, mat=VA): t = tn(s); m.zebra(bd(s), np.c_[-t[:, 1], t[:, 0]], y0, y1, v, w, mat, spod=y0 > 60)
        n = int(L / 3.0); s = (np.arange(n) + .5) * L / n; zb(s, 1.2, 7.4, .45, 1.1); zb(s, 8.4, 14.6, .3, 1.2); zb(s, 70.6, 77.4, .4, .8); zb((np.arange(n)) * L / n + .02, 16.2, 62, .14, .5); zb((np.arange(n * 2) + .25) * L / n / 2, 79.6, 81.4, 1.15, .45); zb(s, 85, 86.8, 1.25, .6)
        # rustika: vodorovné pásy v soklu a hustší kresba
        for y in np.arange(9.2, 14.5, 1.3): m.plast(g.buffer(.32, quad_segs=3), y, y + .75, VA, hladke=40)
        # arkýře ve střední části dlouhých stran
        for A0, B0 in ((np.array([-18.5, 18.4]), np.array([31.7, -3.1])), (np.array([30.5, -10.5]), np.array([-18, -10.5]))):
            d = nz(B0 - A0); nn = np.array([-d[1], d[0]]); LL = np.linalg.norm(B0 - A0)
            for f in (.2, .5, .8):
                c = A0 + d * LL * f; q = np.array([c - d * 3.1 - nn * .1, c - d * 1.9 + nn * 1.05, c + d * 1.9 + nn * 1.05, c + d * 3.1 - nn * .1]); m.stena(q, 28, 59, None, 'fasada', 6, BR); pp = Polygon(q); m.deska(pp, 59, VA); m.deska(pp, 28, VA, True)
                for y in np.arange(28, 59.1, 3.875): m.stena(q + nn * .12, y - .3, y + .3, VA)
                m.stena(q + nn * .3, 58.6, 60, VA); m.deska(Polygon(q + nn * .3), 60, VA)
        # osvětlení: teplé nasvícení soklu a římsy
        c = np.asarray(R.coords); P, Q = c[:-1], c[1:]; d = nz(Q - P); nn = np.c_[-d[:, 1], d[:, 0]]; 
        for y, v, w, si in ((8.7, .45, .18, .8), (16.5, .6, .16, .45), (78.9, .5, .3, .7)): m.pasek(np.c_[Q[:, 0] + nn[:, 0] * v, 0 * d[:, 0] + y, Q[:, 1] + nn[:, 1] * v], np.c_[P[:, 0] + nn[:, 0] * v, 0 * d[:, 0] + y, P[:, 1] + nn[:, 1] * v], np.c_[nn[:, 0], 0 * nn[:, 0], nn[:, 1]], w, TEPLA, si)
        m.hranol(Polygon([(25.4, -5.1), (25.1, -7.1), (-16.8, -6.9), (-16.7, 13.2)]), 84.8, 89, TV); m.kvadr((-12, 91, 0), (5, 4.4, 6), TV); m.rotacni((-4, -2), [(1.8, 89), (1.8, 92.4), (0, 93.8)], (srgb('#6d5640'), .9, 0.), 12)
        # prodejní "kravín" v břitu
        m.hranol(kruh(35.6, -6.6, 3.0, 16), 0, 4.6, (srgb('#4a4f4a'), .5, .4)); m.plast(kruh(35.6, -6.6, 3.06, 16), .6, 3.8, None, 'fasada', 25)
    m.otoc(ROT); m.uloz('flatiron' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); q = lambda p: krabice(otocp(Polygon(p), ROT), 0, 87)
    k = []
    for a, b in ((-22, -11), (-11, 0), (0, 11), (11, 22), (22, 34)): z = OB.intersection(sbox(a, -20, b, 30)).bounds; k.append(krabice(otocp(sbox(*z), ROT), 0, 87))
    zapis('flatiron', 'newyork', 'Flatiron Building', WX, WZ, 93, ['427a3a3a-77ad-48b4-b3bc-8fb14852e601'], k)
