"""Emirates Towers: kancelářská věž (355 m) a hotel (309 m), trojúhelníkové půdorysy, šikmé hroty s jehlami, společná podnož."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = 4302.96, -5799.79; AL = (srgb('#c9cdd0'), .34, .8); TM = (srgb('#59636c'), .35, .7); SV = A(.88, .94, 1.); SB = (1.1, 1.12, 1.15)
POD = Polygon([(122.1,-106.9),(102.2,-108.2),(115.9,-88.4),(57.4,-91.8),(41.7,-96.7),(29,-104),(26.9,-102.6),(6,-115.2),(2.6,-119.9),(-21.2,-111.6),(-39.3,-101.9),(-60.9,-92.9),(-80.7,-83.1),(-91.9,-79.3),(-95.8,-81.9),(-103.2,-81.6),(-108.5,-79.2),(-124.9,-55.6),(-131.3,-58.9),(-139.7,-47),(-133.1,-44.4),(-141,-26.8),(-144,-17.3),(-145.3,-7.9),(-146.3,1.9),(-143.8,21),(-140.5,30.2),(-133.1,45.6),(-124.5,60.7),(-110.1,73.3),(-97.5,79.8),(-105.5,59.5),(-108.2,50.1),(-111.7,28.2),(-110.8,2.3),(-109.5,-8.6),(-102.1,-39.9),(-77,-37.2),(-89.3,-3.8),(-73.9,-2.2),(-88.7,21.7),(-70.9,22.2),(-70.7,22.9),(-74.8,25.8),(-74.1,27.5),(-63.9,22.2),(-52.5,20.9),(-35.9,22.2),(-22.4,29.2),(-17.3,42.6),(-10.1,30.4),(10.6,44.4),(18.8,51.4),(25,61.1),(32.6,46.3),(16.5,35.3),(41.3,-5.5),(67.7,-6.8),(89.8,40.3),(106.2,12.3),(122.7,11.4),(122.2,6.4),(112.7,.6),(115.1,-3.9),(130.1,-5.2),(122.2,-21.6),(125.4,-23.4),(136.5,-23.1),(136.6,-2.3),(133.9,20.2),(126.5,41.7),(117.3,59.1),(99.6,81.5),(116.5,80),(133,76.2),(149.3,67.1),(166.4,53.6),(182.6,31.1),(190,7.4),(188,-14.7),(183.2,-37.4),(175.6,-54.9),(163.6,-76.1),(151.4,-87.7),(137.9,-97.6)])
# vrchol hrotu, další dva vrcholy; výška paty, začátek šikmého hrotu, špička hrotu, jehla
VEZE = [dict(v=((-6.4, -9.0), (-60.3, -11.3), (-31.3, -56.6)), pata=44., lo=262., hi=313., top=355.), dict(v=((94.3, 1.3), (66.9, -45.0), (121.0, -45.4)), pata=36., lo=222., hi=268., top=309.)]
def vez(m, t, dal):
    v = np.array(t['v'], float); c = v.mean(0); T = Polygon(v); T = shapely.geometry.polygon.orient(T, -1); a = v[0] - (v[1] + v[2]) / 2; Lh = np.linalg.norm(a); a = a / Lh; o0 = (v[1] + v[2]) / 2; hv = lambda p: t['lo'] + (t['hi'] - t['lo']) * np.clip(((np.asarray(p) - o0) @ a) / Lh, 0, 1)
    # seříznuté rohy
    c0 = np.asarray(T.exterior.coords)[:-1]; R = []
    for i in range(3):
        p, q, r = c0[i - 1], c0[i], c0[(i + 1) % 3]; R += [q + nz(p - q) * 1.6, q + nz(r - q) * 1.6]
    R = np.array(R); g = Polygon(R); k = len(R); pata = t['pata']; lo = t['lo']; rohy = [g.intersection(Point(q).buffer(17)) for q in v]
    for i in range(k):
        p, q = R[i], R[(i + 1) % k]; L = np.linalg.norm(q - p); e = (q - p) / L; n = np.array([-e[1], e[0]])
        if L < 4:   # hrana: kovové ostří
            m.stena(np.array([p, q]), 0, np.r_[hv(p), hv(q)], AL)
            if not dal: s = (p + q) / 2 + n * .15; m.pasek(A(s[0], 14, s[1]), A(s[0], float(hv(s)) - 2, s[1]), A(n[0], 0, n[1]), .3, SV, .7)
            continue
        W0 = 8.5; mm = (p + q) / 2; b0, b1 = mm - e * W0, mm + e * W0; hs = lo - 46   # svislý skleněný výřez uprostřed stěny
        if dal: m.stena(np.array([p, q]), pata, lo, None, 'fasada', 20, SB); m.stena(np.array([p, q]), lo, np.r_[hv(p), hv(q)], AL); continue
        for x, y in ((p, b0), (b1, q)): m.stena(np.array([x, y]), pata, hs, None, 'fasada', 20, SB, u0=0)
        m.stena(np.array([p, q]), hs, lo, None, 'fasada', 20, SB)
        w = np.linspace(-1, 1, 9); ob = mm + e * (w * W0)[:, None] + n * (-2.6 + 1.9 * (1 - w ** 2))[:, None]; m.stena(np.r_[b0[None], ob, b1[None]], pata, hs, None, 'fasada', 0, (1, 1, 1), 30.); m.deska(Polygon(np.r_[ob, b1[None], b0[None]]), hs, AL, True); m.deska(Polygon(np.r_[ob, b1[None], b0[None]]), pata, AL)
        ys = np.arange(pata, hs + 1, 12.); f = math.atan2(e[1], e[0])
        for x, y in ((p, b0), (b1, q)): z = (x + y) / 2 + n * .15; ln = np.linalg.norm(y - x); [m.kvadr((z[0], yy, z[1]), (ln, 1.0, .7), AL, f, vynech='n') for yy in ys]
        for s in (b0, b1): m.pruty(A(s[0], pata, s[1]), A(s[0], hs, s[1]), .9, .9, AL)
        for yy in np.arange(hs + 6, lo, 12.): z = mm + n * .15; m.kvadr((z[0], yy, z[1]), (L, 1., .7), AL, f, vynech='n')
        # hrot: tmavá mříž s vodorovnými lamelami rovnoběžnými s podlažími
        m.stena(np.array([p, q]), lo, np.r_[hv(p), hv(q)], TM)
        for yy in np.arange(lo, t['hi'], 2.4):
            hh = np.array([hv(p), hv(q)])
            if yy >= hh.max(): break
            s0, s1 = 0., 1.
            if hh[0] < yy: s0 = (yy - hh[0]) / (hh[1] - hh[0])
            if hh[1] < yy: s1 = (yy - hh[0]) / (hh[1] - hh[0])
            x, y = p + (q - p) * s0, p + (q - p) * s1; z = (x + y) / 2 + n * .2; m.kvadr((z[0], yy, z[1]), (np.linalg.norm(y - x), .7, .8), AL, f, vynech='n')
            if int(round((yy - lo) / 2.4)) % 2 == 0: x, y = x + n * .25, y + n * .25; m.pasek(A(x[0], yy + 1.2, x[1]), A(y[0], yy + 1.2, y[1]), A(n[0], 0, n[1]), .5, SV, .6, .5)
    # šikmá střecha s žebry a osvětleným okrajem
    ys = hv(R); q3 = np.c_[R[:, 0], ys, R[:, 1]]; m.tri('pevne', np.array([[q3[0], q3[i], q3[i+1]] for i in range(1, k - 1)]), None, AL[0], AL[1:]) ; q4 = np.roll(q3, -1, 0)
    if not dal: m.pruty(q3, q4, 1.1, 1.1, AL); m.pruty(q3 + UP * .7, q4 + UP * .7, .3, .3, (SV, .95, 0.), 'svetlo')
    else: m.pruty(q3 + UP * .7, q4 + UP * .7, 1.3, 1.3, (SV, .8, 0.), 'svetlo')
    if not dal:
        for s in np.linspace(.12, .9, 9): l = LineString([o0 + a * Lh * s + np.array([-a[1], a[0]]) * 40, o0 + a * Lh * s - np.array([-a[1], a[0]]) * 40]).intersection(g); x, y = np.asarray(l.coords); h = float(hv(x)) + .25; m.pruty(A(x[0], h, x[1]), A(y[0], h, y[1]), .5, .5, TM)
    # jehla
    s = v[0] - a * 4.5; y0 = float(hv(s)) - 6
    if dal: m.rotacni(s, [(1.5, y0), (.5, t['top'] - 8), (0, t['top'])], AL, 4)
    else:
        m.rotacni(s, [(1.7, y0), (1.7, y0 + 14), (1.25, y0 + 15), (1.15, y0 + 27), (.8, y0 + 28), (.7, y0 + 38), (.4, y0 + 39), (.2, t['top']), (0, t['top'])], AL, 12); [m.rotacni(s, [(r + .15, y0 + y), (r + .15, y0 + y + .8)], (SV, .95, 0.), 12, 'svetlo') for r, y in ((1.7, 12.6), (1.15, 25.6), (.7, 36.6))]
    m.bod(A(s[0], t['top'] + .4, s[1]), .5 if not dal else 1.6, CERVENA, 1., .25)
    # pata: tři rohové pylony a skleněný válec
    for q in rohy:
        m.plast(q, 0, pata, AL)
        if not dal: m.plast(q.buffer(.08, join_style='mitre'), 12, pata - 2, None, 'fasada', 20, SB)
    r = 14.2 if not dal else 13.5; m.plast(kruh(c[0], c[1], r, 36 if not dal else 9), 0, pata, None, 'fasada', 0, hladke=30); m.deska(g.difference(unary_union(rohy + [kruh(c[0], c[1], r - .2, 24)])), pata, AL, True)
    if not dal: m.plast(kruh(c[0], c[1], r + .15, 36), pata - 1.2, pata - .7, (SV, 1., .5), 'svetlo'); [m.plast(kruh(c[0], c[1], r + .2, 36), y, y + .7, AL) for y in np.arange(16, pata - 3, 8.)]
def stavba(dal=False):
    m = Model('emirates_towers', 20, .52); p = POD.simplify(5 if dal else .3); [vez(m, t, dal) for t in VEZE]; HP = 12.
    if dal: m.plast(p, 0, HP, None, 'fasada', 25); m.deska(p, HP, BETON)
    else:
        m.plast(p, 0, HP, None, 'fasada', 25); v = p.buffer(1.6, join_style='bevel').simplify(.2); m.plast(v, HP - .2, HP + 1.1, BILA); m.deska(v, HP + 1.1, (srgb('#c4bca9'), .85, 0.)); m.deska(v.difference(p.buffer(-.2)), HP - .2, BILA, True); m.plast(v.buffer(.06, join_style='bevel'), HP + .2, HP + .45, (TEPLA, .8, 0.), 'svetlo'); m.plast(p.buffer(.25, join_style='bevel'), 5.7, 6.3, BILA)
        for q in polys(p.buffer(-9)): m.hranol(q.buffer(-1).simplify(.5), HP + 1.1, HP + 1.9, (srgb('#5d7a40'), .95, 0.)) if q.area > 150 else None
        for x, z, r in ((22, -32, 19), (-105, -62, 8)): m.rotacni((x, z), [(r, HP + 1), (r, HP + 3), (r * .8, HP + 6), (r * .45, HP + 8.4), (0, HP + 9.2)], (srgb('#7d95a4'), .2, .6), 28); m.rotacni((x, z), [(r + .1, HP + 2.2), (r + .1, HP + 2.8)], (TEPLA, .9, 0.), 28, 'svetlo')
    m.uloz('emirates_towers' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = [krabice(sbox(-140, -95, 0, 25), 0, 14), krabice(sbox(0, -115, 60, 40), 0, 14), krabice(sbox(60, -100, 185, 20), 0, 14)]
    for t in VEZE:
        v = np.array(t['v']); c = v.mean(0)
        for s, y0, y1 in ((.98, 0, t['lo']), ):
            for i in range(3): a, b = v[i], v[(i + 1) % 3]; o = (a + b) / 2 * .72 + c * .28; d = b - a; k.append(krab(o[0], o[1], 34, 13, math.atan2(d[1], d[0]), y0, y1))
            k += [krab(q[0] * .85 + c[0] * .15, q[1] * .85 + c[1] * .15, 11, 9, math.atan2(*(q - c)[::-1]), y0, y1 if i else t['hi']) for i, q in enumerate(v)]
        q = v[0] * .85 + c * .15; k += [krab(*(v[0] * .5 + c * .5), 20, 14, math.atan2(*(v[0] - c)[::-1]), t['lo'], t['lo'] * .4 + t['hi'] * .6), krab(q[0], q[1], 5, 5, 0, t['lo'], t['top'])]
    zapis('emirates_towers', 'dubaj', 'Emirates Towers', WX, WZ, 355, ['9e25a355-e5c1-42d0-a1ee-af73f7d8c149', 'c770cbb0-81d2-4b8c-812d-7397eef8753b', '35ce9f81-b5e2-45cd-9494-1d7a9dfa1534'], k)
