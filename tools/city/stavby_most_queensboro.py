"""Most Queensboro (1909): konzolový příhradový most s prohnutým horním pásem, čtyři věže s hroty, dvě patra vozovek."""
from stavby_mosty import *
ID = 'most_queensboro'; VZ = (-426.6, -66, 126, 426.4); KR = (-569, 566); OC = (srgb('#a89f8c'), .6, .2); OCT = (srgb('#82796a'), .62, .2); KAM = (srgb('#a99e8a'), .9, 0.); TM = (srgb('#4d463c'), .95, 0.); VP = 9.2
def horni(u):
    u = np.asarray(u, float); T = np.r_[KR[0], VZ, KR[1]]; y = np.empty_like(u); low = (56, 62.5, 70, 62.5, 54)
    for i in range(5):
        a, b = T[i], T[i+1]; k = (u >= a - 1e-6) & (u <= b + 1e-6); w = u[k]
        if i in (0, 4): c, o = (b, a) if i == 0 else (a, b); t = np.abs(w - c) / abs(o - c); y[k] = low[i] + (97 - low[i]) * (1 - t) ** 1.9
        else: t = np.abs(2 * (w - a) / (b - a) - 1); y[k] = low[i] + (97 - low[i]) * t ** 2.3
    return y
def vez(m, u, dal):
    pilir(m, u, -14, 27, 14, 36, KAM, dal, .93); 
    if not dal: m.kvadr((u, 28.2, 0), (11, 2.4, 33), KAM); 
    for v in (-VP, VP):
        if dal: m.tah(body(u, [27, 97, 104], v), 2., np.array([5., 3.6, 2.]), Z, OC); m.pruty(A(u, 103, v), A(u, 111, v), .8, .8, OC); continue
        for a in (-1, 1): m.tah(body([u + a * 2.6, u + a * 2.2, u + a * 1.7], [29, 60, 101], v), 2.0, .9, Z, OC, konce=False)
        n = 18; y = np.linspace(30, 100, n); i = np.arange(n - 1); w = np.interp(y, [29, 101], [2.6, 1.7]); m.pruty(body(u + np.where(i % 2, w[:-1], -w[:-1]), y[:-1], v), body(u + np.where(i % 2, -w[1:], w[1:]), y[1:], v), 1.7, .25, OCT, up=Z)
        # ozdobná hlavice s hrotem
        m.kvadr((u, 101.8, v), (5.4, 1.6, 4), OC); m.kvadr((u, 103.4, v), (4, 1.8, 3), OC); m.rotacni((u, v), [(1.5, 104.2), (1.2, 105.6), (1.45, 106.2), (.7, 107), (.35, 110), (.08, 113), (0, 113)], OC, 8)
        for sg in (-1, 1): m.tah(body([u + sg * .1, u + sg * 7, u + sg * 13], [29, 33.4, 38.4], v), 1.2, 1.2, Z, OC)
    for y, h in ((34, 2.4), (62, 3), (80, 2.6), (97, 4)):
        for a in (-1, 1):
            x = u + a * 2.
            if dal: m.kvadr((u, y, 0), (2, h, 2 * VP), OC) if a > 0 else None; continue
            for q in (y - h / 2, y + h / 2): m.pruty(A(x, q, -VP), A(x, q, VP), .6, .5, OC)
            z = np.linspace(-VP, VP, 9); i = np.arange(8); m.pruty(body(x, np.where(i % 2, y - h / 2, y + h / 2), z[:-1]), body(x, np.where(i % 2, y + h / 2, y - h / 2), z[1:]), .25, .3, OCT)
    if not dal:
        for ya, yb in ((64, 78), (82, 95)):
            for p in (-1, 1): m.pruty(A(u, ya, p * VP), A(u, yb, -p * VP), .7, .6, OC)
        for s in (-1, 1):
            for a in (-1, 1): m.pasek(A(u + a * 3.2, 31, s * VP), A(u + a * 2.4, 99, s * VP), X * a, .3, A(1, .82, .55), .35, obe=True)
    m.bod([A(u, 113.3 if not dal else 112, v) for v in (-VP, VP)], .4 if not dal else 1.1, CERVENA, 1., .25)
def stavba(dal=False):
    m = Model(ID); fh, fd = [krivka(b) for _, b in MOSTY[ID]['pal']]; T = np.r_[KR[0], VZ, KR[1]]
    for u in VZ: vez(m, u, dal)
    U = np.unique(np.concatenate([np.linspace(a, b, max(2, 2 * int(round((b - a) / (15.2 if not dal else 140) / 2)) + 1)) for a, b in zip(T[:-1], T[1:])])); yd, yt = fd(U) - 1.6, horni(U); W = U if not dal else U[::2]
    deska_mostu(m, U, fd(U) - .08, -13.6, 13.6, ASFALT, .7, OCT); deska_mostu(m, U, fh(U) - .08, -8.6, 8.6, ASFALT, .7, OCT)
    for v in (-VP, VP):
        D, H = body(U, yd, v), body(U, yt, v)
        if dal: m.pruty(D[:-1], D[1:], 1.5, 1.5, OC, strany=3); m.pruty(H[:-1], H[1:], 1.5, 1.5, OC, strany=3); i = np.arange(len(U) - 1); P, Q = np.where((i % 2 == 0)[:, None], D[:-1], H[:-1]), np.where((i % 2 == 0)[:, None], H[1:], D[1:]); m.pruty(P, Q, 1.2, 1.2, OC, up=Z, strany=3); continue
        m.pruty(D[:-1], D[1:], 1.1, 1.3, OC); m.pruty(H[:-1], H[1:], 1.1, 1.4, OC)
        for a, b in zip(T[:-1], T[1:]):   # diagonály se sbíhají k věžím, dělené svislicemi
            k = np.flatnonzero((U >= a - 1e-6) & (U <= b + 1e-6)); mid = (a + b) / 2 if a in VZ and b in VZ else (a if a not in VZ else b)
            for i, j in zip(k[:-1], k[1:]):
                kv = (U[i] + U[j]) / 2 < mid; p, q = (H[i], D[j]) if kv else (D[i], H[j]); m.pruty(p, q, .8, .75, OC, up=Z)
                if yt[i] - yd[i] > 30 or yt[j] - yd[j] > 30: c = (p + q) / 2; e = D[j] if not kv else D[i]; e = (D[i] + D[j]) / 2; m.pruty(c, e, .4, .4, OCT, up=Z); o = j if not kv else i; m.pruty(c, (D[i] if kv else D[j]) * .5 + (H[i] if kv else H[j]) * .5, .4, .4, OCT, up=Z)
        m.pruty(D, H, .75, .7, OC, up=Z)
        # světla po horním pásu
        R = np.arange(-560, 561, 13.); m.bod(body(R, np.interp(R, U, yt) + 1.0, v), .3, A(1, .9, .72), 1.)
    if not dal:
        pricniky(m, U, fd(U) - .7, -14.6, 14.6, 1.8, .7, OCT); u2 = (U[1:] + U[:-1]) / 2; pricniky(m, u2, fd(u2) - .7, -14, 14, 1.2, .45, OCT); pricniky(m, U, fh(U) - .7, -VP, VP, 1.4, .5, OCT)
        m.pruty(body(U, yt, -VP), body(U, yt, VP), .6, .8, OC); m.pruty(body(U[:-1], yt[:-1], -VP), body(U[1:], yt[1:], VP), .4, .4, OCT); m.pruty(body(U[:-1], yt[:-1], VP), body(U[1:], yt[1:], -VP), .4, .4, OCT)
        for v in (-14, 14, -8.8, 8.8):
            g = fd if abs(v) > 10 else fh
            for h in (.6, 1.3): m.pruty(body(U[:-1], g(U[:-1]) + h, v), body(U[1:], g(U[1:]) + h, v), .12, .16, OC)
        for v in (-13.8, 13.8): R = np.arange(-560, 561, 27.); m.bod(body(R, fd(R) + 6, v), .22, A(1, .8, .5), .9); m.pruty(body(R, fd(R), v), body(R, fd(R) + 6, v), .14, .14, OCT, strany=3)
    else: [m.bod(body(np.arange(-540, 541, 120.), np.interp(np.arange(-540, 541, 120.), U, yt) + 1.4, v), .9, A(1, .9, .72), .7) for v in (-VP, VP)]
    for c in KR: pilir(m, c, -5, 34 if c < 0 else 32, 9, 38, KAM, dal)
    viadukt_zdivo(m, -692, -573, fd, 16, KAM, TM, dal, 15, 2.); Q = np.linspace(-692, -569, 9 if not dal else 3); viadukt_ocel(m, Q, fh, 8.6, OC, OCT, True)
    if not dal: m.pruty(body(Q[:-1], fd(Q[:-1]), -8), body(Q[:-1], fh(Q[:-1]) - 1, -8), .8, .8, OC); m.pruty(body(Q[:-1], fd(Q[:-1]), 8), body(Q[:-1], fh(Q[:-1]) - 1, 8), .8, .8, OC)
    viadukt_ocel(m, np.linspace(570, 1362, 45 if not dal else 4), fd, 13.8, OC, OCT, dal, -2.); Q = np.linspace(570, 1180, 35 if not dal else 3); viadukt_ocel(m, Q, fh, 8.4, OC, OCT, True)
    if not dal:
        P = Q[(fh(Q) - fd(Q)) > 2.5]; [m.pruty(body(P, fd(P), v), body(P, fh(P) - 1, v), .7, .7, OC) for v in (-7.6, 7.6)]
    ven(m, ID, '', 0, dal, None)
if __name__ == '__main__':
    stavba(); stavba(True); k = kol_paluba(ID, -692, 1362, 29, 2.6, 1.2)
    for u in VZ: k += [(u, 0, 14, 36, -20, 29)] + [(u, v, 6, 3, 29, 113) for v in (-VP, VP)] + [(u, 0, 5, 18, y - 2, y + 2) for y in (62, 80, 97)]
    T = np.linspace(-569, 566, 23)
    for a, b in zip(T[:-1], T[1:]): ya, yb = horni(np.array([a, b])); k += [((a + b) / 2, v, b - a, 2, 38, float(max(ya, yb)) if min(ya, yb) < 70 else float((ya + yb) / 2)) for v in (-VP, VP)]
    zapis_most(ID, 'Most Queensboro', 113, ['7ac3bf55-5fc1-4f60-a96a-7b5ac7fd609b', 'a03e33ed-e3f2-44b7-ab17-7be1c922bdb7', '1ddfea3c-fcad-4b32-8902-8613edf16eda', '3aac8c10-f96e-496e-b5c6-28337118091b'], k)
