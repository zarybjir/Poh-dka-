"""Brooklynský most (1883): žulové novogotické věže, čtyři kabely, svislé závěsy a šikmá lana, příhradové nosníky, lávka uprostřed."""
from stavby_mosty import *
ID = 'most_brooklyn'; VEZ = 243.25; ZULAB = (srgb('#a3937c'), .9, 0.); ZULAS = (srgb('#8a7c69'), .92, 0.); OCEL = (srgb('#a59b86'), .55, .2); LANO = (srgb('#c9c4b6'), .5, .3); TM = (srgb('#4b443b'), .95, 0.)
def yk(u):   # kabel: hlavní pole parabola, krajní pole k ukotvení
    u = np.abs(np.asarray(u, float)); t = np.clip((u - VEZ) / (527 - VEZ), 0, 1); return np.where(u <= VEZ, 45.2 + 36.6 * (u / VEZ) ** 2, 81.8 + (28.6 - 81.8) * t - 4 * 7.5 * t * (1 - t))
def gotika(c, w, y0, yp, n=10):   # lomený oblouk
    a = np.linspace(0, math.pi / 3, n); r = np.c_[c + w / 2 - w * (1 - np.cos(a)), yp + w * np.sin(a)]; l = np.c_[2 * c - r[::-1][1:, 0], r[::-1][1:, 1]]; return np.r_[[[c - w / 2, y0], [c + w / 2, y0]], r, l]
def vez(m, u, dal):
    n = 3 if dal else 10; o = A(u, 0, 0); E = (Z, Y)   # ea x eb = Z x Y = -X
    m.kvadr((u, 3, 0), (18.5, 16, 43.5), ZULAB, vynech='b')
    if not dal: m.kvadr((u, 12, 0), (17.6, 2.6, 42.6), ZULAB, vynech='b'); m.kvadr((u, 32.3, 0), (17.4, 1.2, 42.4), ZULAS)
    m.kvadr((u, 22, 0), (16.8, 22, 41.6), ZULAB, vynech='bt'); d = Polygon([(-20.8, 33), (20.8, 33), (20.2, 78), (-20.2, 78)])
    ot = [Polygon(gotika(s * 8.1, 10.4, 34.6, 62.9, n)) for s in (-1, 1)]; ot = [q.union(sbox(s * 8.1 - 5.2, 32, s * 8.1 + 5.2, 36)) for q, s in zip(ot, (-1, 1))]; t = d.difference(unary_union(ot))
    m.vytlac(t, o, *E, -6.6, 6.6, ZULAB)
    if not dal:   # opěráky, ostění oblouků, římsy
        for v, w in ((0, 5.2), (16.9, 6.2), (-16.9, 6.2)):
            for sg in (-1, 1): m.kvadr((u + sg * 7.1, 54.6, v), (1.5, 43.4, w - 1.2), ZULAB, vynech='b'); m.kvadr((u + sg * 7.35, 44, v), (1.6, 22, w - 2.4), ZULAB, vynech='b')
        for sg in (-1, 1):
            m.kvadr((u, 54, sg * 21), (8.6, 42, 1.6), ZULAB, vynech='b'); m.kvadr((u, 44, sg * 21.5), (6, 22, 1.6), ZULAB, vynech='b')
        ram = unary_union([Polygon(gotika(s * 8.1, 12., 60, 62.9, n)) for s in (-1, 1)]).difference(unary_union(ot)); m.vytlac(ram, o, *E, -6.95, 6.95, ZULAS)
        for y, h, a in ((76.6, .9, 1.0), (78.2, 1.4, 1.6), (80, 2.4, 1.0), (82, 1.6, 2.0), (83.4, 1.3, 1.2)): m.kvadr((u, y, 0), (13.6 + 2 * a, h, 40.6 + 2 * a), ZULAB if h > 1 else ZULAS)
        for v in (-13.6, -4.6, 4.6, 13.6): m.kvadr((u, 82.2, v), (17.2, 2.2, 1.6), TMAVY_KOV)
        # reliéf spár: tmavší vrstvy kvádrů
        for y in np.arange(37.5, 76, 3.6):
            for sg in (-1, 1):
                for v, w in ((0, 5.05), (16.9, 6.05), (-16.9, 6.05)): m.kvadr((u + sg * 7.25, y, v), (1.35, .22, w - 1.1), ZULAS, vynech='tb')
        # nasvícení věže od mostovky a u římsy
        for sg in (-1, 1):
            q = A(u + sg * 7.95, 37.6, 0); 
            for v in (0, 16.9, -16.9): p, r = q + Z * (v - 1.8), q + Z * (v + 1.8); p, r = (r, p) if sg > 0 else (p, r); m.pasek(p, r, X * sg, .35, A(1, .86, .62), .9)
            for v in (-14, -8.1, -2.2, 2.2, 8.1, 14): m.pasek(A(u + sg * 6.97, 39 if abs(v) != 8.1 else 72.8, v), A(u + sg * 6.97, 60 if abs(v) != 8.1 else 75.6, v), X * sg, .35 if abs(v) != 8.1 else .8, A(1, .84, .6), .22)
    else: m.kvadr((u, 81, 0), (16.4, 6, 43.4), ZULAB); [m.pasek(A(u + s * 6.8, 42, -sg * 14.5), A(u + s * 6.8, 74, -sg * 14.5), X * s, 3.4, A(1, .84, .6), .12) for s in (-1, 1) for sg in (-1, 1)]
    m.bod([A(u, 85, v) for v in (-19, 19)], .4 if not dal else 1., CERVENA, 1., .25)
def stavba(dal=False):
    m = Model(ID); f = krivka(MOSTY[ID]['pal'][0][1]); K = (-13.7, -4.7, 4.7, 13.7)
    for s in (-1, 1): vez(m, s * VEZ, dal)
    U = np.linspace(-527, 527, 230 if not dal else 11); y = f(U)
    deska_mostu(m, U[::4] if not dal else U, y[::4] - .08 if not dal else y - .08, -14, 14, ASFALT, .5)
    for v in K if not dal else (-13.7, 13.7):
        S = np.r_[np.linspace(-527, -VEZ, 14), np.linspace(-VEZ, VEZ, 37)[1:], np.linspace(VEZ, 527, 14)[1:]] if not dal else np.r_[-527, np.linspace(-VEZ, VEZ, 9), 527]; kabel(m, S, yk, v, .3 if not dal else .6, LANO, 6 if not dal else 3)
        if dal: m.bod(body(S := np.linspace(-520, 520, 8), yk(S) + .5, v), .8, A(.85, .93, 1), .7); nosnik_dal(m, U, y - 1.2, y + 1.6, v, OCEL); continue
        H = np.arange(-520, 521, 3.45); H = H[np.abs(np.abs(H) - VEZ) > 8]; zavesy(m, H, f(H) + 4, yk(H), v, .09, LANO)
        # šikmá lana z vrcholu věže
        for s in (-1, 1):
            for r in (-1, 1): d = np.arange(12, 125, 6.9); P = s * VEZ + r * d; k = f(P) + 4 < yk(P); m.pruty(np.repeat(A(s * VEZ + r * 2, 81.2, v)[None], k.sum(), 0), body(P[k], f(P[k]) + 4, v), .09, .09, LANO, strany=3)
        k = np.abs(np.abs(U) - VEZ) > 7.6 if abs(v) < 10 else np.ones(len(U), bool); nosnik(m, U, y - .9, y + 4., v, OCEL, .42, .22, .16, 'X', 3)
        R = np.arange(-517, 518, 11.5); retez(m, R[np.abs(np.abs(R) - VEZ) > 5], yk, v, A(.82, .92, 1.))
    if not dal:
        pricniky(m, U, y - .5, -14.6, 14.6, 1.5, .4, OCEL)
        for v in (-9, 0, 9): m.pruty(body(U[:-1:4], y[:-1:4] - 1.2, v), body(U[4::4], y[4::4] - 1.2, v), .35, .9, stin(OCEL)) if len(U[:-1:4]) == len(U[4::4]) else m.pruty(body(U[::4][:-1], y[::4][:-1] - 1.2, v), body(U[::4][1:], y[::4][1:] - 1.2, v), .35, .9, stin(OCEL))
        # lávka pro pěší nad vozovkou (dřevo), u věží se dělí
        W = U[::4]; k = np.abs(np.abs(W) - VEZ) > 9; DR = (srgb('#8d7a60'), .9, 0.)
        for a, b in ((-527, -VEZ - 12), (-VEZ + 12, VEZ - 12), (VEZ + 12, 527)):
            q = np.linspace(a, b, max(8, int((b - a) / 14))); deska_mostu(m, q, f(q) + 4.6, -2.7, 2.7, DR, .3, OCEL)
            for v in (-2.7, 2.7): m.pruty(body(q[:-1], f(q[:-1]) + 5.7, v), body(q[1:], f(q[1:]) + 5.7, v), .08, .1, OCEL)
            l = np.arange(a + 10, b, 21.); m.pruty(body(l, f(l) + 4.6, 0 * l + 2.8), body(l, f(l) + 8, 2.8), .12, .12, OCEL, strany=3); m.bod(body(l, f(l) + 8.3, 2.8), .28, A(1, .85, .6), 1.)
        for s in (-1, 1):
            for v in (-4.2, 4.2): q = np.linspace(s * VEZ - 12, s * VEZ + 12, 3); deska_mostu(m, q, f(q) + 4.6, min(v, v / 6), max(v, v / 6), DR, .3, OCEL) if False else None
            deska_mostu(m, np.array([s * VEZ - 13, s * VEZ - 7.6]), f(np.array([s * VEZ - 13, s * VEZ - 7.6])) + 4.6, -10, 10, DR, .3, OCEL); deska_mostu(m, np.array([s * VEZ + 7.6, s * VEZ + 13]), f(np.array([s * VEZ + 7.6, s * VEZ + 13])) + 4.6, -10, 10, DR, .3, OCEL)
            for v in (-5.2, 5.2): q = np.array([s * VEZ - 7.6, s * VEZ + 7.6]); deska_mostu(m, q, f(q) + 4.6, v - 1.9, v + 1.9, DR, .3, OCEL)
        # příčné rámy nad vozovkou
        q = U[2::6]; q = q[np.abs(np.abs(q) - VEZ) > 9]
        for sg in (-1, 1): m.pruty(body(q, f(q) + 4.2, sg * 4.7), body(q, f(q) + 4.2, sg * 13.7), .2, .3, OCEL)
    # kotevní bloky a zděné nájezdy
    for s, L in ((-1, 38), (1, 45)): m.kvadr((s * (527 + L / 2), 11.6, 0), (L, 29, 33), ZULAB, vynech='bt'); m.kvadr((s * (527 + L / 2), 26.6, 0), (L + 1.4, 1.0, 34.4), ZULAS); m.kvadr((s * (527 + L / 2), 27.6, 16.4), (L, 1.4, .7), ZULAB); m.kvadr((s * (527 + L / 2), 27.6, -16.4), (L, 1.4, .7), ZULAB)
    for a, b in ((-880, -565), (572, 752)): viadukt_zdivo(m, a, b, f, 14.2, ZULAB, TM, dal, 15.75)
    for a, b in ((-565, -527), (527, 572)): q = np.array([a, b]); deska_mostu(m, q, f(q) - .08, -14, 14, ASFALT, .3)
    ven(m, ID, '', 0, dal, None)
if __name__ == '__main__':
    stavba(); stavba(True)
    k = kol_paluba(ID, -527, 527, 28.6, 1.8, 5)
    for s in (-1, 1): u = s * VEZ; k += [(u, 0, 18, 43, -20, 34), (u, 0, 15, 5.8, 34, 76), (u, 16.9, 15, 7.4, 34, 76), (u, -16.9, 15, 7.4, 34, 76), (u, 0, 17, 43, 72, 84.3)]
    k += [(-546, 0, 38, 33, -5, 28.3), (549.5, 0, 45, 33, -5, 28.3)] + kol_paluba(ID, -880, -565, 28.6, 40, 1.2) + kol_paluba(ID, 572, 752, 28.6, 40, 1.2)
    zapis_most(ID, 'Brooklynský most', 84.3, ['a7cc6ca5-41cd-40d4-b10c-00c262f08596', '5779a469-87ca-4eec-9e7d-10cdc46a1e4f', 'b2ec9408-7bed-4b4f-bfe7-4ad2bd3a3818', 'cd9952d2-7fb7-44d7-84dd-c18c0e3f1aae', '550702f5-4451-4e78-86b2-9109284444d2', '677da9a1-debe-4fbc-aac3-dc37eb3b6bb1', '68aa8f2d-067b-4fc7-bff8-db8238d8e1a1'], k)
