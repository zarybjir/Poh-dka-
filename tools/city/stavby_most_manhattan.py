"""Manhattanský most (1909): modré ocelové věže 102 m se zavětrováním a kulovými hlavicemi, čtyři kabely, dvoupatrová příhradová mostovka."""
from stavby_mosty import *
ID = 'most_manhattan'; VEZ = 222.8; MOD = (srgb('#6c8ca6'), .55, .25); MOT = (srgb('#566f86'), .6, .25); KAM = (srgb('#a89e8c'), .9, 0.); TM = (srgb('#4d463c'), .95, 0.); KON = 443.8; K = (-16.6, -6.1, 6.1, 16.6)
def yk(u): u = np.abs(np.asarray(u, float)); t = np.clip((u - VEZ) / (KON - VEZ), 0, 1); return np.where(u <= VEZ, 55 + 43.5 * (u / VEZ) ** 2, 98.5 + (42 - 98.5) * t - 4 * 7 * t * (1 - t))
def vez(m, u, dal):
    m.kvadr((u, -4, 0), (19, 24, 46), KAM, vynech='b')
    if not dal: m.kvadr((u, 6.4, 0), (20, 1.2, 47), KAM); m.kvadr((u, 8.4, 0), (15, 2.4, 42), KAM)
    y0, y1 = 9., 98.5; sir = lambda y: 9.2 - 5.0 * (y - y0) / (y1 - y0)       # rozměr sloupu podél mostu
    if dal:
        for v in K: a = [[u, y0, v], [u, y1, v]]; m.tah(np.array(a), 2.4, np.array([9.2, 4.2]), Z, MOD, konce=False)
        for y in (30, 38, 60, 78, 95): m.kvadr((u, y, 0), (3.5, 3, 34), MOD)
        m.bod([A(u, 101, v) for v in (-16.6, 16.6)], 1.1, CERVENA, 1., .25); return
    Yv = np.array([y0, 24, 34, 47.5, 60, 71, 82, 92, y1])
    for v in K:   # každý sloup: čtyři pásnice s mřížováním
        for sg in (-1, 1):
            P = np.array([[u + sg * sir(y) / 2, y, v] for y in (y0, y1)]); m.tah(P, 2.6, 1.0, Z, MOD, konce=False)
        n = 22; y = np.linspace(y0 + .5, y1 - .5, n); a = np.array([[u - sir(q) / 2, q, v] for q in y]); b = np.array([[u + sir(q) / 2, q, v] for q in y])
        for d in (-1.1, 1.1): m.pruty(a[:-1] + Z * d, b[1:] + Z * d, .32, .12, MOT, up=Z, strany=4); m.pruty(b[:-1] + Z * d, a[1:] + Z * d, .32, .12, MOT, up=Z, strany=4)
        for q in Yv[1:]: m.kvadr((u, q, v), (sir(q) + .6, .9, 3.0), MOD)
        # sedlo a kulová hlavice
        m.kvadr((u, 99.4, v), (6.2, 1.8, 3.4), MOD); m.rotacni((u, v), [(1.5, 100.3), (1.2, 101), (.7, 101.6), (1.25, 102.2), (1.6, 103.2), (1.25, 104.3), (.35, 105), (.12, 106.6), (0, 106.6)], MOD, 12)
    for sg in (-1, 1):   # příčná zavětrování mezi sloupy
        for a, b in zip(K[:-1], K[1:]):
            for y, h in ((26, 3.0), (60, 2.4), (78, 2.4), (95.5, 3.4)):
                x = u + sg * sir(y) / 2
                for q in (y - h / 2, y + h / 2): m.pruty(A(x, q, a), A(x, q, b), .8, .55, MOD)
                nn = 6 if b - a > 11 else 7; z = np.linspace(a + 1.3, b - 1.3, nn); i = np.arange(nn - 1); P = body(x, np.where(i % 2, y - h / 2, y + h / 2), z[:-1]); Q = body(x, np.where(i % 2, y + h / 2, y - h / 2), z[1:]); m.pruty(P, Q, .25, .3, MOT)
            for ya, yb in ((61.5, 76.5), (79.5, 93.5)):   # X mezi poli
                xa, xb = u + sg * sir(ya) / 2, u + sg * sir(yb) / 2
                for p, q in ((a, b), (b, a)): m.pruty(A(xa, ya, p), A(xb, yb, q), .7, .7, MOD)
            f = np.linspace(0, math.pi, 9); w = (b - a) / 2 - 1.3; P = body(u + sg * sir(56) / 2, 53.5 + 4.6 * np.sin(f), (a + b) / 2 - w * np.cos(f)); m.pruty(P[:-1], P[1:], .5, .7, MOD)   # oblouk pod příčlí
        for z in (-18.2, 18.2): m.pasek(A(u + sg * 6, 9.8, z - 1), A(u + sg * 6, 9.8, z + 1), X * sg, .4, STUDENA, .7, obe=True)
    for v in K: m.pasek(A(u - 5.3, 12, v), A(u - 2.8, 96, v), -X, .3, A(.6, .8, 1), .35); m.pasek(A(u + 5.3, 12, v), A(u + 2.8, 96, v), X, .3, A(.6, .8, 1), .35)
    m.bod([A(u, 107, v) for v in (-16.6, 16.6)], .4, CERVENA, 1., .25)
def stavba(dal=False):
    m = Model(ID); fh, fd = [krivka(b) for _, b in MOSTY[ID]['pal']]
    for s in (-1, 1): vez(m, s * VEZ, dal)
    U = np.linspace(-KON, KON, 112 if not dal else 9); yd, yh = fd(U), fh(U)
    for v0, v1 in ((-18.2, -6.6), (6.6, 18.2)): deska_mostu(m, U[::3] if not dal else U, (yh[::3] if not dal else yh) - .08, v0, v1, ASFALT, .5, MOT)
    W = U[::3] if not dal else U; deska_mostu(m, W, fd(W) - .08, -18.2, 18.2, ASFALT if False else (srgb('#4a4a4c'), .9, 0.), .6, MOT)
    for v in K:
        S = np.r_[np.linspace(-KON, -VEZ, 13), np.linspace(-VEZ, VEZ, 35)[1:], np.linspace(VEZ, KON, 13)[1:]] if not dal else np.r_[-KON, np.linspace(-VEZ, VEZ, 9), KON]
        if dal and abs(v) < 10: continue
        kabel(m, S, yk, v, .32 if not dal else .6, MOD, 6 if not dal else 3)
        if dal: B = np.linspace(-430, 430, 9); m.bod(body(B, yk(B) + .6, v), .8, A(.8, .9, 1), .7); nosnik_dal(m, U, yd - .8, yd + 1.2, v, MOD); nosnik_dal(m, U, yh - 1, yh + 1, v, MOD); continue
        nosnik(m, U, yd - .9, yh + .9, v, MOD, .7, .45, .34, 'W', 4)
        H = U[1:-1]; H = H[np.abs(np.abs(H) - VEZ) > 6]
        for d in (-.35, .35): zavesy(m, H, fh(H) + 1.2, yk(H), v + d, .1, MOD)
        R = np.arange(-436, 437, 12.6); retez(m, R[np.abs(np.abs(R) - VEZ) > 5], yk, v, A(.75, .88, 1.)) if abs(v) > 10 else None
    if not dal:
        pricniky(m, U, yd - .6, -19.4, 19.4, 1.6, .5, MOT); pricniky(m, U[::2], yh[::2] - .5, -19, 19, .9, .4, MOT)
        for v in (-19.6, 19.6):   # krajní lávky a zábradlí
            deska_mostu(m, W, fd(W) + .9, v - .9, v + .9, MOT, .25)
            for h in (1.5, 2.1): m.pruty(body(W[:-1], fd(W[:-1]) + .9 + h - 1, v + np.sign(v) * .9), body(W[1:], fd(W[1:]) + .9 + h - 1, v + np.sign(v) * .9), .08, .1, MOD)
        for v in (-3.5, 3.5, -12, 12):   # koleje metra
            for d in (-.72, .72): m.pruty(body(W[:-1], fd(W[:-1]) + .06, v + d), body(W[1:], fd(W[1:]) + .06, v + d), .09, .16, HLINIK) if abs(v) > 5 else None
        l = np.arange(-430, 431, 24.); [m.bod(body(l, fd(l) + 4.6, v), .2, A(1, .8, .5), .9) for v in (-19.5, 19.5)]
    # kotevní bloky s kolonádou
    for s, c, L in ((-1, -464, 58), (1, 482, 62)):
        y = 30.; m.kvadr((s * abs(c), (y - 4) / 2 - 2, 0), (L - 8, y, 42), KAM, vynech='b')
        if not dal:
            m.kvadr((s * abs(c), y - 4.2, 0), (L - 6, 1.6, 44), KAM)
            for sg in (-1, 1):
                for x in np.linspace(-L / 2 + 8, L / 2 - 8, 9): m.kvadr((s * abs(c) + x, y + 3.2, sg * 19.6), (1.7, 13, 1.7), KAM); m.kvadr((s * abs(c) + x, 11, sg * 21.4), (2.6, 27, 1.2), KAM, vynech='b')
                m.kvadr((s * abs(c), y + 9.6, sg * 19.6), (L - 10, 1.6, 2.6), KAM)
        else: m.kvadr((s * abs(c), 32, 0), (L - 8, 10, 40), KAM, vynech='b')
    # nájezdy: ocelový viadukt na sloupech
    for a, b in ((-940, -435), (453, 912)):
        n = 16 if not dal else 4; Q = np.linspace(a, b, n * 2 + 1) if not dal else np.linspace(a, b, 5); deska_mostu(m, Q, fh(Q) - .08, -18, -6.6, ASFALT, .9, MOT); deska_mostu(m, Q, fh(Q) - .08, 6.6, 18, ASFALT, .9, MOT); deska_mostu(m, Q, fd(Q) - .08, -18, 18, (srgb('#4a4a4c'), .9, 0.), .9, MOT)
        for v in (-18, 18): m.pruty(body(Q[:-1], fh(Q[:-1]) + .4, v), body(Q[1:], fh(Q[1:]) + .4, v), .3, 1.4, MOD) if not dal else nosnik_dal(m, Q, fh(Q) - 1, fh(Q) + 1, v, MOD)
        if not dal:
            for v in K: nosnik(m, Q, fd(Q) - 2.6, fd(Q) - .6, v, MOT, .5, .3, .25, 'W', 3)
            P = Q[::2]; P = P[(np.abs(P + 464) > 32) & (np.abs(P - 482) > 34)]
            for v in K: m.pruty(body(P, 0 * P - 2, v), body(P, fh(P) - .5, v), .9, .9, MOD)
            m.pruty(body(P, fd(P) - 3.4, -18), body(P, fd(P) - 3.4, 18), .8, 1.4, MOD)
    ven(m, ID, '', 0, dal, None)
if __name__ == '__main__':
    stavba(); stavba(True); k = kol_paluba(ID, -940, 912, 40, 2.8, 2)
    for s in (-1, 1): k += [(s * VEZ, 0, 19, 46, -20, 9)] + [(s * VEZ, v, 9, 3, 9, 60) for v in K] + [(s * VEZ, v, 6, 3, 60, 106) for v in K] + [(s * VEZ, 0, 7, 34, y - 2, y + 2) for y in (26, 60, 78, 96)]
    k += [(-464, 0, 52, 44, -5, 40), (482, 0, 56, 44, -5, 40)]
    zapis_most(ID, 'Manhattanský most', 106.6, ['dd0a42c3-3c29-4ffc-be04-0d1d9cf8866f', '88678e21-92d3-4f81-b08c-eb52cb454db9', '28e92286-6c38-4812-9bf8-0f4671be834a', '1297b5df-51c9-4161-8635-087269f950ce'], k)
