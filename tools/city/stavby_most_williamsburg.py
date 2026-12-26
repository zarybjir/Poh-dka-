"""Williamsburský most (1903): šedé příhradové věže 102 m, mohutné výztužné nosníky, krajní pole podepřená viaduktem."""
from stavby_mosty import *
ID = 'most_williamsburg'; VEZ = 244.; SED = (srgb('#8f9294'), .6, .2); SET = (srgb('#6f7376'), .6, .2); KAM = (srgb('#a39a89'), .9, 0.); K = (-12.8, -9.6, 9.6, 12.8); KON = 430.
def yk(u): u = np.abs(np.asarray(u, float)); t = np.clip((u - VEZ) / (KON - VEZ), 0, 1); return np.where(u <= VEZ, 53 + 47.5 * (u / VEZ) ** 2, 100.5 + (38 - 100.5) * t)
def vez(m, u, dal):
    for v in (-19, 19): m.kvadr((u, 1, v), (30, 14, 13), KAM, vynech='b')
    if not dal: [m.kvadr((u, 8.6, v), (28, 1.4, 11), KAM) for v in (-19, 19)]
    su = lambda y: np.interp(y, [8, 44, 101], [11, 7.2, 3.4]); cv = lambda y: np.interp(y, [8, 44, 60, 101], [20, 15.6, 14, 11.2]); tl = lambda y: np.interp(y, [8, 44, 101], [2.4, 2.3, 1.9])
    if dal:
        for s in (-1, 1): m.tah(body(u, [8, 44, 101], [s * cv(y) for y in (8, 44, 101)]), 3.4, np.array([16, 11, 6.]), Z, SED, konce=False)
        for y in (32, 66, 99): m.kvadr((u, y, 0), (4, 3.5, 2 * cv(y)), SED)
        m.bod([A(u, 103, v) for v in (-11, 11)], 1.1, CERVENA, 1., .25); return
    for s in (-1, 1):
        ram_vez(m, u, [8, 26, 44, 60, 80, 101], su, lambda y: s * cv(y), tl, SED, SET, 14, .5, 1.1)
        m.kvadr((u, 101.8, s * 11.2), (9, 2, 6.4), SED); [m.kvadr((u, 103.2, v), (5, 1.4, 1.6), SED) for v in K]
        m.rotacni((u, s * 11.2), [(1.2, 102.8), (.9, 105), (.15, 107), (0, 107)], SED, 8)
    for sg in (-1, 1):
        for y, h in ((30, 3.4), (63, 4.0), (98, 5.)):
            x = u + sg * su(y); z0 = cv(y) - tl(y); 
            for q in (y - h / 2, y + h / 2): m.pruty(A(x, q, -z0), A(x, q, z0), .9, .7, SED)
            z = np.linspace(-z0, z0, 11); i = np.arange(10); m.pruty(body(x, np.where(i % 2, y - h / 2, y + h / 2), z[:-1]), body(x, np.where(i % 2, y + h / 2, y - h / 2), z[1:]), .3, .35, SET)
        for ya, yb in ((66, 95), (10, 28)):
            za, zb = cv(ya) - tl(ya), cv(yb) - tl(yb)
            for p in (-1, 1): m.pruty(A(u + sg * su(ya), ya, p * za), A(u + sg * su(yb), yb, -p * zb), .9, .9, SED)
        for s in (-1, 1): m.pasek(A(u + sg * (su(12) + .6), 12, s * cv(12)), A(u + sg * (su(98) + .6), 98, s * cv(98)), X * sg, .35, A(1, .85, .6), .3, obe=True)
    m.bod([A(u, 107.3, v) for v in (-11.2, 11.2)], .4, CERVENA, 1., .25)
def stavba(dal=False):
    m = Model(ID); f = krivka(MOSTY[ID]['pal'][0][1])
    for s in (-1, 1): vez(m, s * VEZ, dal)
    U = np.linspace(-KON, KON, 140 if not dal else 9); y = f(U); W = U[::3] if not dal else U
    if not dal: W = np.linspace(-KON, KON, 48)
    deska_mostu(m, W, f(W) - .08, -19.4, 19.4, ASFALT, .7, SET)
    for v in (-11.2, 11.2):
        if dal: nosnik_dal(m, U, y - 1, y + 8, v, SED); continue
        nosnik(m, U, y - 2.4, y + 9.4, v, SED, .8, .42, .4, 'X', 4)
    for v in K:
        S = np.r_[-KON, np.linspace(-VEZ, VEZ, 37), KON] if not dal else np.r_[-KON, np.linspace(-VEZ, VEZ, 9), KON]
        if dal and abs(v) < 10: continue
        kabel(m, S, yk, v, .3 if not dal else .6, SED, 6 if not dal else 3)
        if dal: B = np.linspace(-420, 420, 13); m.bod(body(B, yk(B) + .6, v), .8, A(1, .9, .72), .7); continue
        H = np.arange(-232, 233, 6.1); zavesy(m, H, f(H) + 9.6, yk(H), v, .11, SED)
        if abs(v) > 11: R = np.arange(-424, 425, 12.); retez(m, R[np.abs(np.abs(R) - VEZ) > 5], yk, v, A(1, .92, .78))
    if not dal:
        pricniky(m, U[::2], f(U[::2]) - .6, -20.4, 20.4, 2.0, .5, SET)
        for v in (-19.8, 19.8):
            for h in (.6, 1.3): m.pruty(body(W[:-1], f(W[:-1]) + h, v), body(W[1:], f(W[1:]) + h, v), .12, .14, SED)
        q = U[1::4]; m.pruty(body(q, f(q) + 9.2, -11.2), body(q, f(q) + 9.2, 11.2), .35, .5, SET); m.pruty(body(q[:-1], f(q[:-1]) + 9.2, -11.2), body(q[1:], f(q[1:]) + 9.2, 11.2), .3, .3, SET)
        for v in (-4, 4): deska_mostu(m, W, f(W) + 9.7, v - 1.8, v + 1.8, (srgb('#7e4a45'), .85, 0.), .3, SET)     # lávky nad kolejemi
        for v in (-2.7, 2.7):
            for d in (-.72, .72): m.pruty(body(W[:-1], f(W[:-1]) + .06, v + d), body(W[1:], f(W[1:]) + .06, v + d), .09, .16, HLINIK)
        for s in (-1, 1):   # podpěry krajních polí
            for d in (306, 366):
                u = s * d; y1 = float(f(u)) - 2.6
                for a in (-3, 3):
                    for v in (-11.2, 11.2): m.pruty(A(u + a, -2, v * 1.25), A(u + a * .7, y1, v), 1.1, 1.1, SED)
                    m.pruty(A(u + a, 2, -13.5), A(u + a, y1 - 2, 11.2), .5, .5, SET); m.pruty(A(u + a, 2, 13.5), A(u + a, y1 - 2, -11.2), .5, .5, SET); m.pruty(A(u + a * .7, y1 - 1, -11.2), A(u + a * .7, y1 - 1, 11.2), .9, 1.6, SED)
    for s, c in ((-1, -437), (1, 436)): m.kvadr((c, 15, 0), (52, 40, 44), KAM, vynech='b'); (m.kvadr((c, 34.4, 0), (53.4, 1.4, 45.4), KAM), [m.kvadr((c + x, 17, sg * 22.3), (3, 34, 1.4), KAM, vynech='b') for x in (-22, -11, 0, 11, 22) for sg in (-1, 1)]) if not dal else None
    for a, b in ((-1098, -463), (462, 948)): viadukt_ocel(m, np.linspace(a, b, 37 if not dal else 5), f, 19., SED, SET, dal)
    ven(m, ID, '', 0, dal, None)
if __name__ == '__main__':
    stavba(); stavba(True); k = kol_paluba(ID, -1098, 948, 41, 3, 1.2) + kol_paluba(ID, -430, 430, 23.5, 3, 9.8)
    for s in (-1, 1): u = s * VEZ; k += [(u, 0, 30, 51, -20, 9)] + [(u, v, 17, 7, 9, 62) for v in (-17, 17)] + [(u, v, 11, 6, 62, 107) for v in (-12, 12)] + [(u, 0, 10, 28, 60, 66), (u, 0, 7, 24, 94, 101)]
    k += [(-437, 0, 52, 44, -5, 35), (436, 0, 52, 44, -5, 35)]
    zapis_most(ID, 'Williamsburský most', 107, ['bf65429d-6ba2-4ee3-9c1b-7dadc523a15e', '2986f69a-e5fd-4bd4-9b91-5162b4b89126', 'f60ff34e-1bf2-4db1-9a3a-bca7207de02f', '366c276a-eadb-4b68-8583-6cd6eed0979c'], k)
