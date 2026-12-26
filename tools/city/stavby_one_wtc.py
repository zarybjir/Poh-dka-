"""One World Trade Center (541,3 m): čtvercová podnož se skleněnými lamelami, osmiboký antiprisma, komunikační prstenec a jehla s majákem."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
ROT = 0.476447; WX, WZ = -2381.98, 3553.26; B = 31.2; YB, YT = 57., 417.; SV = A(.8, .9, 1.)
def stavba(dal=False):
    m = Model('one_wtc', 0, .44); R = 31.0
    dol = np.array([[-B, -B], [-B, B], [B, B], [B, -B]]); hor = np.array([[-R, 0], [0, R], [R, 0], [0, -R]])   # pořadí tak, aby obvod shora (z dolů) šel proti směru hodin
    V = lambda p, y: A(p[0], y, p[1]); YA = YT - 11.5; zast = lambda a, b, y: a + (b - a) * (y - YB) / (YT - YB)
    def tro(P, vod, y0=None):
        o = P[0]; uv = np.array([[(q - o) @ vod, q[1]] for q in P]); m.tri('fasada', np.array(P)[None], uv[None], (1, 1, 1), (0, m.rnd))
    for k in range(4):
        a, b = dol[k], dol[(k + 1) % 4]; c = hor[(k + 1) % 4] if False else hor[k]; d = hor[(k + 1) % 4]
        # svislý trojúhelník nad stranou a-b, jeho vrchol je uprostřed strany; c = vrchol nad stranou a-b
        t = min(hor, key=lambda h: np.linalg.norm(h - (a + b) / 2)); t2 = min(hor, key=lambda h: np.linalg.norm(h - (b + dol[(k + 2) % 4]) / 2)); e = nz(b - a)
        yp = YA
        def rez(p, q, y): return V(p, YB) + (V(q, YT) - V(p, YB)) * (y - YB) / (YT - YB)
        A1, B1 = rez(a, t, yp), rez(b, t, yp); vod = A(e[0], 0, e[1]); o = V(a, YB)
        Q = [V(a, YB), V(b, YB), B1, A1]; m.quad('fasada', *Q, np.array([[(q - o) @ vod, q[1]] for q in Q])[None], (1, 1, 1), (0, m.rnd))
        C1 = rez(b, t2, yp); g = nz(np.r_[t2 - t]); vod2 = A(g[0], 0, g[1]); tro([V(b, YB), C1, B1], vod2)
        # prosklená atika s nasvícením
        T, T2 = V(t, YT), V(t2, YT); kz = (srgb('#5a6a78'), .2, .6)
        m.tri('pevne', np.array([A1, B1, T])[None], None, kz[0], kz[1:]); m.quad('pevne', B1, C1, T2, T, None, kz[0], kz[1:])
        n = nz(np.cross(C1 - B1, T - B1)); m.quad('pevne', T, T2, T2 - UP * 7 , T - UP * 7, None, kz[0], kz[1:], -n) if not dal else None
        for i in range(1 if dal else 4):
            f = (.5 if dal else (i + .5) / 4); p, q = B1 + (T - B1) * f, C1 + (T2 - C1) * f; m.pasek(p + n * .12, q + n * .12, n, 5 if dal else .55, SV, .5 if dal else .75, .5)
        # nerezové hrany
        w = .9 if not dal else 1.4
        for p, q in ((V(a, YB), T), (V(b, YB), T)): m.pruty(p, q, w, w, NEREZ, up=A(*(nz(np.r_[(a + b) / 2])), 0)[[0, 2, 1]])
        m.pruty(T, T2, .8, 1.2, NEREZ)
        if not dal:
            for i in range(24): f = (i + .5) / 24; m.pruty(B1 + (C1 - B1) * f + n * .02, T + (T2 - T) * f + n * .02, .16, .16, HLINIK, up=n)
    zak = Polygon(dol[::-1]); m.deska(Polygon(hor), YT - 7 if not dal else YT, (srgb('#54585c'), .8, .2))
    # podnož
    kb = (srgb('#8fa0ac'), .22, .55)
    if dal: m.plast(zak, 0, YB, kb); m.plast(zak.buffer(.1, join_style='mitre'), 0, 18, None, 'fasada', 25)
    else:
        m.plast(zak, 0, YB, (srgb('#4c5a66'), .2, .6)); m.plast(zak.buffer(1.1, join_style='mitre'), YB - 1.6, YB + .2, NEREZ); m.deska(zak.buffer(1.1, join_style='mitre').difference(zak.buffer(-.5)), YB + .2, NEREZ); m.deska(zak.buffer(1.1, join_style='mitre').difference(zak), YB - 1.6, NEREZ, True)
        for k in range(4):
            a, b = dol[k], dol[(k + 1) % 4]; e = nz(b - a); L = 2 * B; n = A(-e[1], e[0]); s = np.arange(.8, L - .5, 1.52); st = np.abs(s - L / 2) < 11
            for y0, y1, ok in ((0, 18, ~st), (18, 31, s > 0), (31, 44, s > 0), (44, YB - 1.6, s > 0)):
                p = a + e * s[ok][:, None]; m.zebra(p, np.repeat(n[None], len(p), 0), y0 + .25, y1 - .25, .75, .22, kb)
                j = np.arange(len(p)) % 2 == 0; pp = p[j] + e * .76; m.pasek(np.c_[pp[:, 0] + n[0] * .1, 0 * pp[:, 0] + y0 + .6, pp[:, 1] + n[1] * .1], np.c_[pp[:, 0] + n[0] * .1, 0 * pp[:, 0] + y1 - .6, pp[:, 1] + n[1] * .1], A(n[0], 0, n[1]), .32, A(.75, .88, 1), .28)
            # vstupní portál
            c0, c1 = a + e * (L / 2 - 11), a + e * (L / 2 + 11); m.stena(np.array([c0, c1]) + n * .5, 0, 17.6, None, 'fasada', 25); c = (c0 + c1) / 2 + n * 1.4; f = math.atan2(e[1], e[0]); m.kvadr((c[0], 17.9, c[1]), (23.4, .7, 3.4), NEREZ, f)
            for q in (c0, c1): m.kvadr((q[0] + n[0] * .8, 9, q[1] + n[1] * .8), (.7, 18, 2), NEREZ, f)
            q0, q1 = c0 + n * 3.12, c1 + n * 3.12; m.pasek(A(q0[0], 17.9, q0[1]), A(q1[0], 17.9, q1[1]), A(n[0], 0, n[1]), .3, SV, 1.)
    # komunikační prstenec
    tm = (srgb('#6f777d'), .45, .7)
    if dal: m.rotacni((0, 0), [(20.5, 418), (20.5, 432)], tm, 12); m.rotacni((0, 0), [(19.9, 432), (19.9, 418)], tm, 12)
    else:
        for y in (418.5, 424.5, 430.5): m.rotacni((0, 0), [(17.8, y), (20.8, y), (20.8, y + .7), (17.8, y + .7), (17.8, y)], tm, 40)
        f = np.arange(20) * math.pi / 10; d = np.c_[np.cos(f), 0 * f, np.sin(f)]
        for r in (18.2, 20.4): m.pruty(d * r + UP * 410, d * r + UP * 432.4, .35, .35, tm, konce=True)
        m.pruty(d * 18.2 + UP * 410.2, np.roll(d, -1, 0) * 18.2 + UP * 418.4, .2, .2, tm); f = f + .16; d = np.c_[np.cos(f), 0 * f, np.sin(f)]
        for y in (421.3, 427.4):
            for q, g in zip(d * 20.7 + UP * y, f): m.kvadr(q, (.6, 3.6, 1.5), BILA, g)
        for g in np.arange(8) * math.pi / 4 + .39: m.pruty(A(18.3 * math.cos(g), 431, 18.3 * math.sin(g)), A(1.5 * math.cos(g), 470, 1.5 * math.sin(g)), .2, .2, tm)
        m.kvadr((0, 413, 0), (14, 6, 14), tm, .5)
    # jehla
    y0 = 410
    if dal: m.rotacni((0, 0), [(2.4, y0), (1.5, 480), (.5, 535), (0, 541.3)], tm, 5); m.svetlo(A(0, 435, 2.2), A(0, 532, .8), 1.3, SV, .7, .5)
    else:
        prof = [(3.1, y0), (3.1, 434), (2.5, 435), (2.5, 452), (2.0, 453), (2.0, 470), (1.6, 471), (1.55, 488), (1.2, 489), (1.15, 505), (.85, 506), (.8, 521), (.55, 522), (.5, 533)]
        m.rotacni((0, 0), prof, (srgb('#8b949a'), .4, .8), 12)
        for r, y in ((3.1, 434.4), (2.5, 452.4), (2., 470.4), (1.55, 488.4), (1.15, 505.4), (.8, 521.4), (.5, 533)): m.rotacni((0, 0), [(r, y), (r + .8, y), (r + .8, y + .8), (r * .7, y + .8)], tm, 12); m.rotacni((0, 0), [(r + .82, y + .15), (r + .82, y + .6)], (SV, .9, .5), 12, 'svetlo')
        g = np.arange(6) * math.pi / 3
        for i in range(0, len(prof) - 1, 2): r = prof[i][0] + .12; q = np.c_[np.cos(g), 0 * g, np.sin(g)]; m.pasek(q * r + UP * (prof[i][1] + 1.5), q * r + UP * (prof[i+1][1] - 1), q, .5 * r / 2 + .1, SV, .55, .5)
        m.rotacni((0, 0), [(.5, 533.8), (1.3, 534.6), (1.45, 537), (1.2, 539.4), (.3, 540), (.12, 541.3), (0, 541.3)], (BILE, 1., .75), 12, 'svetlo')
    m.bod(A(0, 541.6, 0), .6 if not dal else 1.8, CERVENA, 1., .25); m.bod([V(h, YT + 1) for h in hor], .4 if not dal else 1.3, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('one_wtc' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); q = lambda a, r=ROT: obd(0, 0, 2 * a, 2 * a, r)
    k = [krabice(q(31.2), 0, 150), krabice(q(29), 150, 250), krabice(q(25), 250, 417), krabice(q(22, ROT + math.pi / 4), 250, 417), krabice(q(15), 417, 432), krabice(q(2.4), 432, 480), krabice(q(1.3), 480, 541)]
    zapis('one_wtc', 'newyork', 'One World Trade Center', WX, WZ, 541.3, ['619188bb-d1a3-4dae-9399-b971a791a5d4'], k)
