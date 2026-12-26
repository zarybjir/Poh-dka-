"""Vessel (46 m): plástev propojených schodišť rozšiřující se vzhůru, měděný podhled, skleněná zábradlí."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -1448.98, -977.87; ROT = -.5618; MED = (srgb('#c47a4a'), .22, .95); KAM = (srgb('#8a8682'), .8, 0.); OC = (srgb('#4b4744'), .4, .7); SK = (srgb('#9fb4ba'), .12, .3); SV = A(1., .74, .48)
N, HP = 10, 5.62; R = lambda y: 7.6 + 15.4 * (np.asarray(y) / 45.) ** .78
def stavba(dal=False):
    m = Model('vessel', 0, .5); K = [(i, j) for i in range(9) for j in range(N)]; uh = lambda i, j: 2 * math.pi * (j + .5 * (i % 2)) / N
    def bod(i, j, dr=0.): f = uh(i, j); y = i * HP + .6; r = float(R(y)) + dr; return A(r * math.cos(f), y, r * math.sin(f))
    for i, j in K:   # podesty
        f = uh(i, j); c = bod(i, j); w = 2 * math.pi * float(R(c[1])) / N * (.36 if i else .5); 
        if dal:
            t = A(-math.sin(f), 0, math.cos(f)); n = A(math.cos(f), 0, math.sin(f)); m.pruty(c - UP * .5 - t * w * .55, c - UP * .5 + t * w * .55, 3.6, 2.2, MED, strany=3) if i else None
            if i and j % 4 == 0: q = c - UP * .6 + n * 2.; m.pasek(q + t * w * .5, q - t * w * .5, n, .7, SV, .9)
            continue
        q = np.array([[-1.9, -w / 2], [1.5, -w / 2 - .25], [2.1, 0], [1.5, w / 2 + .25], [-1.9, w / 2]]); q = np.c_[q[:, 0] * math.cos(f) - q[:, 1] * math.sin(f), q[:, 0] * math.sin(f) + q[:, 1] * math.cos(f)] + c[[0, 2]]; g = Polygon(q)
        m.plast(g, c[1] - 1.1, c[1], MED); m.deska(g, c[1], KAM); m.deska(g, c[1] - 1.1, MED, True)
        # zábradlí na vnější hraně a uvnitř
        for a, b in ((q[1], q[2]), (q[2], q[3]), (q[4], q[0])): A1, B1 = A(a[0], c[1], a[1]), A(b[0], c[1], b[1]); m.pruty(A1 + UP * 1.12, B1 + UP * 1.12, .09, .09, OC); m.dvoustranne('pevne', (A1 + UP * .12, B1 + UP * .12, B1 + UP * 1.05, A1 + UP * 1.05), SK, .01); m.pruty(np.array([A1, B1]), np.array([A1, B1]) + UP * 1.12, .07, .07, OC, strany=3)
        n = A(math.cos(f), 0, math.sin(f)); t = A(-math.sin(f), 0, math.cos(f)); m.pasek(c - UP * 1.12 + n * .2 + t * w * .35, c - UP * 1.12 + n * .2 - t * w * .35, -UP, .22, SV, .9)
    for i in range(8):   # schodiště: z každé podesty dvě ramena vzhůru
        for j in range(N):
            for s in (0, 1):
                a, b = bod(i, j), bod(i + 1, (j + s - (1 if i % 2 == 0 else 0)) % N); d = b - a; hor = nz(d * [1, 0, 1]); L = np.linalg.norm(d * [1, 0, 1]); wa = 2 * math.pi * float(R(a[1])) / N * (.18 if i else .2); wb = 2 * math.pi * float(R(b[1])) / N * .18; a2, b2 = a + hor * wa, b - hor * wb; bk = nz(np.cross(UP, hor)); e = b2 - a2; W = 2.5
                if dal: m.pruty(a2 - UP * .4, b2 - UP * .4, W, 1.5, MED, strany=3); continue
                up = nz(np.cross(hor, bk)); up = up if up[1] > 0 else -up
                # nosník s měděným podhledem
                u = -UP * 1.15; o = bk * W / 2; A0, B0 = a2 - nz(e) * .35, b2 + nz(e) * .35
                for p, q in ((-o, o),):
                    sg = np.sign(np.cross(e, bk)[1]); dn = UP * e[1] / 13; F = [(A0 + o, B0 + o, u), (B0 - o, A0 - o, u)]
                    for x, y, v in F: m.dvoustranne('pevne', (x + v, y + v, y + dn, x + dn), MED, .01)
                    m.dvoustranne('pevne', (A0 - o * 1.06 + u, B0 - o * 1.06 + u, B0 + o * 1.06 + u, A0 + o * 1.06 + u), MED, .01)
                ns = 13; t = np.arange(ns)[:, None]; st = a2 + e * [1, 0, 1] * t / ns + UP * (e[1] * (t + 1) / ns); hl = e * [1, 0, 1] / ns
                qa = (st - o, st + o, st + o + hl, st - o + hl); m.quad('pevne', *(qa if np.cross(qa[1][0] - qa[0][0], qa[2][0] - qa[0][0])[1] > 0 else qa[::-1]), None, KAM[0], KAM[1:]); dn = UP * e[1] / ns; qa = (st - o - dn, st + o - dn, st + o, st - o); m.quad('pevne', *(qa if np.cross(qa[1][0] - qa[0][0], qa[2][0] - qa[0][0]) @ hor < 0 else qa[::-1]), None, KAM[0] * .7, KAM[1:])
                for g in (-1, 1):
                    x, y = a2 + bk * g * W / 2, b2 + bk * g * W / 2; m.pruty(x + UP * 1.2, y + UP * 1.2, .09, .09, OC); m.dvoustranne('pevne', (x + UP * .15, y + UP * .15, y + UP * 1.1, x + UP * 1.1), SK, .01); f = np.linspace(.15, .85, 4)[:, None]; m.pruty(x + (y - x) * f, x + (y - x) * f + UP * 1.2, .07, .07, OC, strany=3)
                dv = nz(np.cross(e, bk)); dv = dv if dv[1] < 0 else -dv; m.pasek(a2 + u + dv * .1 + e * .08, a2 + u + dv * .1 + e * .92, dv, .25, SV, .85)
    if dal:
        pass
    else: m.hranol(kruh(0, 0, 12.5, 40), 0, .3, (srgb('#9b968e'), .8, 0.))
    m.otoc(ROT); m.uloz('vessel' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = []
    for i in range(4):   # dutý pohár: po patrech osm stěn
        y0, y1 = i * 11.5, (i + 1) * 11.5; r = float(R(y1)) 
        for j in range(8): f = j * math.pi / 4; q = r - 2 if i else 6; k.append(krab(q * math.cos(f), q * math.sin(f), 2 * (q + 2) * math.tan(math.pi / 8), 5, f + math.pi / 2, y0, y1))
    zapis('vessel', 'newyork', 'Vessel', WX, WZ, 46.7, ['4865ce8b-6a18-4b6e-b5b8-79170d9d2075'], k)
