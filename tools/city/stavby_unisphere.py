"""Unisphere (43 m, 1964): nerezový glóbus z poledníků a rovnoběžek, zjednodušené světadíly, tři oběžné prstence, trojnohý podstavec v bazénu."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = 11816.36, -163.77; R = 18.3; CY = 24.6; OC = (srgb('#c9cdd0'), .32, .95); OCS = (srgb('#aeb4b8'), .4, .9); SV = A(.95, .98, 1.); C = A(0, CY, 0); TILT = math.radians(23.5)
KONT = [[(-168,66),(-156,71),(-128,70),(-110,68),(-95,72),(-82,68),(-93,60),(-80,52),(-78,60),(-65,59),(-56,52),(-65,48),(-70,43),(-75,36),(-81,31),(-80,25),(-84,30),(-95,29),(-97,22),(-88,21),(-84,10),(-78,8),(-86,12),(-95,16),(-105,20),(-112,29),(-117,33),(-124,40),(-124,48),(-134,58),(-150,60),(-160,56),(-165,62)],
 [(-78,8),(-70,12),(-60,9),(-50,2),(-35,-6),(-39,-16),(-48,-26),(-57,-36),(-64,-42),(-68,-53),(-74,-50),(-72,-35),(-70,-18),(-80,-5)], [(-55,60),(-42,60),(-22,70),(-20,80),(-40,83),(-65,80),(-56,72)],
 [(-16,15),(-17,22),(-9,32),(-2,35),(10,37),(20,31),(32,31),(37,20),(43,12),(51,12),(42,-2),(40,-15),(33,-26),(27,-34),(18,-34),(13,-20),(9,-1),(8,5),(-8,5)],
 [(-9,37),(-9,43),(-2,44),(-4,48),(5,53),(9,58),(5,60),(15,69),(28,71),(42,66),(60,69),(75,73),(105,77),(140,73),(170,69),(178,65),(162,59),(156,51),(140,54),(138,46),(128,41),(126,35),(118,38),(121,30),(110,20),(107,10),(103,2),(99,10),(94,17),(88,22),(80,14),(77,8),(72,20),(62,25),(57,26),(50,30),(56,24),(58,20),(45,13),(39,21),(34,29),(36,36),(27,37),(23,37),(19,42),(13,45),(17,39),(9,44),(3,42),(0,38),(-5,36)],
 [(114,-22),(122,-18),(130,-12),(137,-12),(141,-17),(143,-11),(150,-23),(153,-30),(150,-38),(140,-38),(131,-31),(116,-35)], [(44,-25),(47,-25),(50,-15),(44,-17)], [(130,31),(140,35),(142,43),(145,44),(140,38),(133,33)], [(-5,50),(1,51),(-2,57),(-5,58),(-3,54)], [(131,-1),(141,-3),(148,-9),(138,-8)], [(109,1),(117,6),(118,0),(114,-4)], [(95,5),(106,-5),(103,-1)], [(167,-46),(174,-41),(178,-38),(172,-44)], [(-23,64),(-14,65),(-16,66.5),(-23,66)], [(-85,22),(-77,20),(-70,19),(-76,21)]]
HL = [(-77,39),(-99,19),(-58,-34),(-48,-16),(-70,-33),(-77,-12),(-74,4),(-76,45),(0,51),(2,49),(-4,40),(13,42),(13,52),(37,56),(31,30),(37,-1),(28,-26),(77,28),(116,40),(140,36),(149,-35),(174,-41),(101,14),(107,-6),(51,36),(33,40),(-17,15),(3,6),(18,59),(127,37)]
def S(lon, lat, r=R):
    lon, lat = np.radians(np.asarray(lon, float)), np.radians(np.asarray(lat, float)); p = np.stack(np.broadcast_arrays(np.cos(lat) * np.cos(lon), np.sin(lat), -np.cos(lat) * np.sin(lon)), -1) * r; c, s = math.cos(TILT), math.sin(TILT); return np.stack([p[..., 0] * c - p[..., 1] * s, p[..., 0] * s + p[..., 1] * c, p[..., 2]], -1) + C
def stavba(dal=False):
    m = Model('unisphere', 0, .5); ks = 18 if dal else 10
    # poledníky a rovnoběžky
    for lo in np.arange(0, 360, 60 if dal else 15): la = np.linspace(-90, 90, 9 if dal else 31); p = S(lo, la); n = nz(p - C); m.pruty(p[:-1], p[1:], .5 if dal else .34, .2, OC, up=n[:-1], strany=3 if dal else 4)
    for la in ((-60, -30, 0, 30, 60) if dal else np.arange(-75, 76, 15)): lo = np.linspace(0, 360, 11 if dal else 49); p = S(lo, la); n = nz(p - C); m.pruty(p[:-1], p[1:], .5 if dal else .3, .2, OC, up=n[:-1], strany=3 if dal else 4)
    # světadíly: plechy na kouli, oboustranné
    for k in KONT:
        g = Polygon(k).buffer(0); st = 30 if dal else 7.5
        if dal and g.area < 400: continue
        if dal: g = g.simplify(6)
        x0, y0, x1, y1 = g.bounds
        for a in np.arange(math.floor(x0 / st) * st, x1, st):
            for b in np.arange(math.floor(y0 / st) * st, y1, st):
                for q in polys(g.intersection(sbox(a, b, a + st, b + st))):
                    for t in shapely.get_parts(shapely.constrained_delaunay_triangles(q)):
                        c = np.asarray(t.exterior.coords)[:3]; T = S(c[:, 0], c[:, 1], R + .22); n = np.cross(T[1] - T[0], T[2] - T[0]); T = T if n @ (T[0] - C) > 0 else T[::-1]; T2 = S(c[:, 0], c[:, 1], R + .12); T2 = T2 if n @ (T[0] - C) < 0 else T2[::-1]; N = nz(T - C); m.tri('pevne', T[None], None, OC[0], OC[1:], N[None]); m.tri('svetlo', T2[None], None, A(.62, .74, .85), (.10, 0.), -nz(T2 - C)[None])
        if not dal: c = np.asarray(g.exterior.segmentize(8).coords); p = S(c[:, 0], c[:, 1], R + .2); m.pruty(p[:-1], p[1:], .3, .3, OCS, up=nz(p[:-1] - C), strany=3)
    # oběžné prstence
    for i, (r, a, b) in enumerate(((21.6, 62, 20), (22.6, 38, 140), (20.8, 80, 255))):
        f = np.linspace(0, 2 * math.pi, 19 if dal else 73); u = A(math.cos(math.radians(b)), 0, math.sin(math.radians(b))); v = nz(np.cross(u, UP)) * math.cos(math.radians(a)) + UP * math.sin(math.radians(a)); p = C + r * (np.cos(f)[:, None] * u + np.sin(f)[:, None] * v); m.pruty(p[:-1], p[1:], .42 if dal else .3, .3, OC, up=nz(p[:-1] - C), strany=3 if dal else 4)
        if not dal: g = np.arange(0, 72, 12); [m.pruty(p[j], C + nz(p[j] - C) * (R + .1), .06, .06, OCS, strany=3) for j in g]
    # světla hlavních měst a nasvícení
    h = np.array(HL, float); m.bod(S(h[:, 0], h[:, 1], R + .5), .28 if not dal else .7, SV, 1., .75)
    # trojnohý podstavec
    for i in range(3):
        f = i * 2 * math.pi / 3 + .5; d = A(math.cos(f), 0, math.sin(f)); t = A(-d[2], 0, d[0]); p = np.array([d * 8.5 + UP * .3, d * 4.4 + UP * 2.8, d * 2.4 + UP * 5.2, d * 2.6 + UP * 7.4]) if not dal else np.array([d * 8.5, d * 2.4 + UP * 7.4]); m.tah(p, np.array([1.2, 1.7, 2.0, 2.6]) if not dal else 1.8, np.array([1.0, 1.4, 1.6, 1.6]) if not dal else 1.4, t, OCS)
        if not dal:
            for g in (.5, .95): m.pruty(d * 2.4 + UP * 6.8, C + (nz(d * g + UP * -1.) * R), .5, .6, OCS)
    m.rotacni((0, 0), [(3.2, 5.6), (3.8, 6.4), (3.6, 7.2), (0, 7.4)] if not dal else [(3.4, 5.6), (0, 7.4)], OCS, 24 if not dal else 6)
    # okraj bazénu a trysky
    if not dal:
        m.rotacni((0, 0), [(47, 0), (47, .7), (45.6, .7), (45.6, .1)], (srgb('#b9b5ab'), .85, 0.), 64); m.deska(kruh(0, 0, 45.6, 64), .12, (srgb('#33474d'), .15, .1)); m.rotacni((0, 0), [(26.6, .1), (26.6, .5), (26.0, .5), (26.0, .1)], (srgb('#9a968c'), .85, 0.), 48)
        g = np.arange(48) * math.pi / 24; m.bod(np.c_[26.3 * np.cos(g), 0 * g + .75, 26.3 * np.sin(g)], .22, A(.8, .92, 1.), 1.); g = np.arange(12) * math.pi / 6; q = np.c_[np.cos(g), 0 * g, np.sin(g)]; [m.kvadr(p * 13 + UP * .6, (1, .9, 1), TMAVY_KOV, a) for p, a in zip(q, g)]; m.pasek(q * 13 + UP * 1.08 - A(.4, 0, 0), q * 13 + UP * 1.08 + A(.4, 0, 0), UP, .8, SV, 1.)
    else: m.deska(kruh(0, 0, 46, 16), .15, (srgb('#33474d'), .15, .1))
    m.uloz('unisphere' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = [krab(0, 0, 6, 6, 0, 0, 8)] + [krab(0, 0, 2 * R * math.sqrt(max(0, 1 - f * f)) * .92 + 1, 2 * R * math.sqrt(max(0, 1 - f * f)) * .92 + 1, i * .4, CY + R * a, CY + R * b) for i, (a, b, f) in enumerate(((-1, -.8, .85), (-.8, -.4, .55), (-.4, .4, 0), (.4, .8, .55), (.8, 1., .85)))]
    zapis('unisphere', 'newyork', 'Unisphere', WX, WZ, 43, [], k)
