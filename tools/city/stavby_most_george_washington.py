"""Most George Washingtona (1931): dvě mřížové ocelové věže 184 m s oblouky, čtyři kabely, dvoupatrová mostovka, hlavní pole 1067 m."""
from stavby_mosty import *
ID = 'most_george_washington'; VEZ = 533.1; OC = (srgb('#a7adb1'), .55, .3); OCT = (srgb('#868d92'), .6, .3); KAM = (srgb('#a49b8b'), .9, 0.); K = (-17.6, -14.7, 14.7, 17.6); KZ, KV = -715., 735.
def yk(u):
    u = np.asarray(u, float); a = np.abs(u); lv = np.clip((a - VEZ) / (abs(KZ) - VEZ), 0, 1); pv = np.clip((a - VEZ) / (KV - VEZ), 0, 1); return np.where(a <= VEZ, 82.5 + 97.5 * (u / VEZ) ** 2, np.where(u < 0, 180 + (78 - 180) * lv - 4 * 4 * lv * (1 - lv), 180 + (67 - 180) * pv - 4 * 5 * pv * (1 - pv)))
def vez(m, u, dal):
    for v in (-25, 25): m.kvadr((u, -2, v), (30, 16, 26), KAM, vynech='b')
    su = lambda y: np.interp(y, [6, 72, 180], [9.4, 8.2, 6.6]); vn = lambda y: np.interp(y, [6, 72, 180], [33.5, 28.5, 23.5]); vi = lambda y: np.interp(y, [6, 72, 180], [16.5, 11.0, 9.5]); cv = lambda y: (vn(y) + vi(y)) / 2; tl = lambda y: (vn(y) - vi(y)) / 2
    fd = krivka(MOSTY[ID]['pal'][1][1])(u)
    if dal:
        for s in (-1, 1): m.tah(body(u, [6, 72, 180], [s * cv(y) for y in (6, 72, 180)]), np.array([15, 15.5, 13]), np.array([17, 15, 12.]), Z, OC, konce=False)
        m.kvadr((u, 173, 0), (12, 16, 26), OC); m.kvadr((u, 56, 0), (12, 9, 28), OC); m.bod([A(u, 187, 0)], 2, CERVENA, 1., .25)
        for s in (-1, 1): m.pasek(A(u + s * 7.5, 80, 0), A(u + s * 7.5, 166, 0), X * s, .1, STUDENA, .1)
        return
    N = 15
    for s in (-1, 1):
        # noha: 2 x 3 sloupy, patra s vodorovnými pásy a křížením
        y = np.linspace(6, 180, N + 1); f = lambda a, b, y: body(u + a * su(y), y, s * (cv(y) + b * tl(y)))
        for a in (-1, 1):
            for b in (-1, 0, 1): P = f(a, b, y); m.pruty(P[[0]], P[[5]], 1.5, 1.5, OC, up=Z); m.pruty(P[[5]], P[[-1]], 1.35, 1.35, OC, up=Z)
            for b0, b1 in ((-1, 0), (0, 1)):
                p, q = f(a, b0, y), f(a, b1, y); m.pruty(p[:-1], q[1:], .55, .5, OCT, up=X); m.pruty(q[:-1], p[1:], .55, .5, OCT, up=X); m.pruty(p[1:], q[1:], .6, 1.0, OC, up=X)
        for b in (-1, 0, 1):
            p, q = f(-1, b, y), f(1, b, y); m.pruty(p[1:], q[1:], .6, 1.0, OC, up=Z)
            if b: m.pruty(p[:-1], q[1:], .55, .5, OCT, up=Z); m.pruty(q[:-1], p[1:], .55, .5, OCT, up=Z)
        m.kvadr((u, 181.2, s * 16.2), (15.5, 2.6, 15.5), OC); m.kvadr((u, 183.2, s * 16.2), (12, 1.8, 7), OC)
    # horní portál s obloukem a oblouk pod mostovkou
    for y0, y1, vr in ((150, 180, 163), (22, 58, 48)):
        w = lambda y: vi(y) + .4; W = vi((y0 + vr) / 2); n = 16; t = np.linspace(0, math.pi, n + 1); ob = np.c_[-W * np.cos(t), y0 + (vr - y0) * np.sin(t)]
        for a in (-1, 1):
            o = body(u + a * su(ob[:, 1]), ob[:, 1], ob[:, 0]); h = o.copy(); h[:, 1] = y1; i = np.arange(n)
            m.pruty(o[:-1], o[1:], 1.0, 1.1, OC, up=X); m.pruty(h[:-1], h[1:], 1.0, 1.1, OC, up=X); m.pruty(o[1:-1], h[1:-1], .55, .55, OCT, up=X); m.pruty(np.where((i < n / 2)[:, None], h[:-1], o[:-1])[1:-1], np.where((i < n / 2)[:, None], o[1:], h[1:])[1:-1], .5, .5, OCT, up=X)
            for yy in np.arange(vr + 2, y1 - 1, 5.5): m.pruty(A(u + a * su(yy), yy, -vi(yy)), A(u + a * su(yy), yy, vi(yy)), .7, .8, OC)
            if y0 > 100: m.pasek(o[:-1] + X * a * .7, o[1:] + X * a * .7, X * a, .5, A(.85, .93, 1), .5, obe=True)
        for i in range(0, n + 1, 2): m.pruty(A(u - su(ob[i, 1]), ob[i, 1], ob[i, 0]), A(u + su(ob[i, 1]), ob[i, 1], ob[i, 0]), .6, .7, OCT)
    # nasvícení zevnitř nohou (věže svítí při svátcích)
    for s in (-1, 1):
        for a in (-1, 1): 
            for b in (-1, 1): m.pasek(A(u + a * su(8), 8, s * (cv(8) + b * tl(8) * .5)), A(u + a * su(178), 178, s * (cv(178) + b * tl(178) * .5)), X * a, .5, A(.86, .93, 1), .28, obe=True)
    for v in K: m.kvadr((u, 184.2, v), (8, 1.4, 1.4), OCT)
    m.rotacni((u, 0), [(2.4, 180), (2.0, 183), (.6, 184), (.5, 188)], OC, 10); m.bod(A(u, 188.6, 0), 1.0, BILE, 1., 0); m.bod([A(u, 185.6, v) for v in (-23, 23)], .5, CERVENA, 1., .25)
def stavba(dal=False):
    m = Model(ID); fh, fd = [krivka(b) for _, b in MOSTY[ID]['pal']]
    for s in (-1, 1): vez(m, s * VEZ, dal)
    U = np.linspace(-700, 715, 156 if not dal else 11); yh, yd = fh(U), fd(U)
    W = U[::3] if not dal else U; W = np.unique(np.r_[W, U[-1]]); deska_mostu(m, W, fh(W) - .08, -18, 18, ASFALT, .8, OCT); deska_mostu(m, W, fd(W) - .08, -15.4, 15.4, ASFALT, .8, OCT)
    for v in (-16.1, 16.1):
        if dal: nosnik_dal(m, U, yd - 1, yh + .8, v, OC); continue
        nosnik(m, U, yd - .9, yh - .9, v, OC, .9, .5, .5, 'W', 4)
    for v in K:
        if dal and abs(v) < 16: continue
        S = np.r_[np.linspace(KZ, -VEZ, 10), np.linspace(-VEZ, VEZ, 49)[1:], np.linspace(VEZ, KV, 10)[1:]] if not dal else np.r_[KZ, np.linspace(-VEZ, VEZ, 11), KV]; kabel(m, S, yk, v, .55 if not dal else 1., OC, 7 if not dal else 3)
        if dal: B = np.linspace(-690, 700, 21); m.bod(body(B, yk(B) + 1, v), 1.0, A(.9, .95, 1), .75); continue
        H = np.r_[np.arange(-690, 710, 18.25)]; H = H[np.abs(np.abs(H) - VEZ) > 10]
        for d in (-.45, .45): zavesy(m, H, fh(H) - .5, yk(H), v + d, .12, OC, 4)
        R = H; m.bod(body(R, yk(R) + .95, v), .42, A(.9, .95, 1.), 1.) if abs(v) > 16 else None
    if not dal:
        pricniky(m, U, yh - .7, -18.6, 18.6, 1.7, .5, OCT); pricniky(m, U, yd - .7, -16.4, 16.4, 1.6, .5, OCT)
        m.pruty(body(U[:-1:2], yd[:-1:2] - 1, -16), body(U[1::2], yd[1::2] - 1, 16), .5, .4, OCT); m.pruty(body(U[:-1:2], yd[:-1:2] - 1, 16), body(U[1::2], yd[1::2] - 1, -16), .5, .4, OCT)
        for v in (-18.3, 18.3):
            for h in (.6, 1.3): m.pruty(body(W[:-1], fh(W[:-1]) + h, v), body(W[1:], fh(W[1:]) + h, v), .12, .14, OC)
        R = np.arange(-690, 710, 36.5)
        for v in (-15.2, 15.2): m.bod(body(R, fd(R) + 5.6, v), .3, A(1, .82, .55), .9)
    # kotvení: portál ve skále Palisades a kamenný blok na Manhattanu
    m.kvadr((752, 24, 0), (74, 78, 52), KAM, vynech='b'); Q = np.array([715, 791.]); deska_mostu(m, Q, fh(Q) + 1.0 - 1.08 if False else fh(Q) - .08, -18, 18, ASFALT, 1.); m.kvadr((-703, 60, 0), (9, 36, 44), KAM, vynech='b')
    if not dal:
        m.kvadr((752, 62.4, 25), (75, 2.6, 2), KAM); m.kvadr((752, 62.4, -25), (75, 2.6, 2), KAM)
        for sg in (-1, 1):
            for x in np.linspace(722, 782, 6): m.kvadr((x, 30, sg * 26.4), (5, 60, 1.4), KAM, vynech='b')
    ven(m, ID, '', 0, dal, None)
if __name__ == '__main__':
    stavba(); stavba(True); k = kol_paluba(ID, -700, 715, 37.5, 2.6, 1.4)
    for s in (-1, 1):
        u = s * VEZ; k += [(u, 0, 30, 76, -20, 6), (u, 0, 16, 24, 160, 184), (u, 0, 17, 26, 46, 62)] + [(u, v * 25, 19, 17, 6, 62) for v in (-1, 1)] + [(u, v * 18.6, 16, 16.5, 62, 184) for v in (-1, 1)]
    k += [(752, 0, 74, 52, -5, 63.5)]
    zapis_most(ID, 'Most George Washingtona', 188, [], k)
