"""Ain Dubai (250 m): největší vyhlídkové kolo, čtyři šikmé nohy, příhradový věnec, 48 kabin, lanové paprsky s LED."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -11723.86, 9405.12; ROT = 1.371484; HY = 127.5; BI = (srgb('#e6e8ea'), .45, .1); SE = (srgb('#b7bcc1'), .45, .5); SKLO = (srgb('#15212b'), .08, .5); SV = A(.75, .88, 1.); Zz = A(0, 0, 1.); NOHY = [(32.5, 39.3), (-37.2, 38), (34.4, -35.8), (-35.8, -36.7)]
def stavba(dal=False):
    m = Model('ain_dubai', 25, .2); C = A(0, HY, 0); E = lambda f: np.stack([np.cos(f), np.sin(f), 0 * f], -1); n = 24 if dal else 96; f = np.arange(n + 1) * 2 * math.pi / n; e = E(f)
    R1, R0, W = 113., 105.5, 3.6
    # věnec
    for r, z, t in ((R1, W, 1.1), (R1, -W, 1.1), (R0, 0, 1.3)):
        p = C + e * r + Zz * z
        if dal: m.pruty(p[:-1], p[1:], 2.4, 2.4, BI, up=Zz, strany=4 if z == 0 else 3)
        else: m.trubka(p, t, BI, 8)
    if not dal:
        a, b, c = C + e * R1 + Zz * W, C + e * R1 - Zz * W, C + e * R0; j = np.arange(n)
        for p, q, w in ((a, b, .5), (a, c, .5), (b, c, .5)): m.pruty(p[:-1], q[:-1], w, w, BI, up=Zz + A(.1, .1, 0))
        m.pruty(a[:-1:2], b[1::2], .4, .4, BI); m.pruty(b[1:-1:2], a[2::2], .4, .4, BI); 
        for p in (a, b): m.pruty(p[:-1:2], c[1::2], .4, .4, BI, up=Zz); m.pruty(c[1:-1:2], p[2::2], .4, .4, BI, up=Zz)
    # náboj a paprsky
    m.trubka(np.array([[0, HY, z] for z in (-22, -20, -14, 14, 20, 22)]), np.array([3.4, 4.6, 4.6, 4.6, 4.6, 3.4]) if not dal else 4.6, BI, 24 if not dal else 6, konce=True)
    if not dal:
        for z in (-15, -7.5, 7.5, 15): m.trubka(np.array([[0, HY, z - 1], [0, HY, z + 1]]), 6.6, SE, 28, konce=True)
        for z in (-22.3, 22.3): m.trubka(np.array([[0, HY, z - .1], [0, HY, z + .1]]), 2.2, (SV, .8, .5), 16, 'svetlo', (.8, .5), konce=True)
    k = 24 if dal else 96; g = np.arange(k) * 2 * math.pi / k; d = E(g); z = np.where(np.arange(k) % 2, 7.5, -7.5) if k > 24 else np.where(np.arange(k) % 2, 4., -4.); m.pruty(C + d * 6 + Zz * z[:, None], C + d * R0, .17 if not dal else .4, .17 if not dal else .4, SE, up=Zz, strany=3)
    if not dal: h = g[::2] + .01; q = E(h); [m.pasek(C + q * 20 + Zz * s * 6.4, C + q * 103 + Zz * s * .9, Zz * s, .2, SV, .55, .5, obe=True) for s in (-1, 1)]
    # světelné kruhy
    for s in (-1, 1):
        for r, w, si in ((R1, .7, .9), (R0, .5, .7)) if not dal else ((R1, 2.4, .8),):
            p = C + e * r + Zz * s * ((W + 1.12) if r == R1 else 1.32) * (1 if not dal else 1.1); m.pasek(p[:-1], p[1:], Zz * s, w, SV, si, .5)
    # kabiny
    kf = (np.arange(48) + .5) * 2 * math.pi / 48
    if dal: m.bod(C + E(kf) * 118.3, 2.2, A(.8, .9, 1), .5)
    else:
        zz = np.array([-5.2, -4.8, -3.6, 0, 3.6, 4.8, 5.2]); rr = np.array([.9, 1.8, 2.35, 2.45, 2.35, 1.8, .9])
        for u in E(kf):
            c = C + u * 118.2; m.trubka(c + Zz * zz[:, None], rr, SKLO, 10, konce=True)
            for q in (-3.6, 0, 3.6): m.trubka(c + Zz * np.array([q - .22, q + .22])[:, None], 2.55, BI, 12)
            m.pruty(np.array([c + Zz * q for q in (-3.2, 3.2)]), np.array([C + u * R1 + Zz * q for q in (-3.2, 3.2)]), .5, .5, BI, up=Zz); m.kvadr(c - UP * 1.9, (1.6, .35, 8.6), BI); m.pasek([c + A(s * 1.3, -2.15, -4 * s) for s in (-1, 1)], [c + A(s * 1.3, -2.15, 4 * s) for s in (-1, 1)], -UP, .3, A(1, .92, .8), .9, obe=True)
    # nohy
    for x, zf in NOHY:
        s = np.sign(zf); a, b = A(x, 3, zf), A(np.sign(x) * 2.5, HY - 1.5, s * 19.5)
        if dal: m.tah(np.array([a, b]), np.array([7.5, 4.5]), np.array([7.5, 4.5]), Zz, BI, konce=False); continue
        t = np.linspace(0, 1, 9)[:, None]; m.trubka(a + (b - a) * t, np.interp(t[:, 0], [0, .35, 1], [3.1, 3.9, 2.3]), BI, 18); m.kvadr((x, 1.6, zf), (11, 3.2, 11), BETON, vynech='b')
        o = nz(np.array([A(x, 0, zf)])); q = nz(np.cross(b - a, np.cross(UP, b - a))); 
        for w in (.12, .88): c = a + (b - a) * w; m.trubka(np.array([c - (b - a) * .006, c + (b - a) * .006]), 4.2 if w < .5 else 3.2, SE, 18)
        m.pasek(a + (b - a) * .05 + Zz * s * 4.0, a + (b - a) * .97 + Zz * s * 2.6, Zz * s, .5, SV, .6, .5)
    # příčné rozpěry nohou nad nástupištěm a stanice
    for s in (-1, 1): m.pruty(A(-26, 30, s * 34.) if not dal else A(-26, 30, s * 34), A(26, 30, s * 34), 2.2, 2.2, BI) if not dal else None
    m.hranol(obd(0, 0, 96, 9), 0, 3.4, (srgb('#c8c4bc'), .8, 0.))
    if not dal:
        for s in (-1, 1): m.hranol(obd(0, s * 13, 70, 13), 0, 8.4, BILA); m.plast(obd(0, s * 13.05, 68, 13.2), .5, 7.4, None, 'fasada', 25); m.pasek(A(-35 * s, 7.9, s * 19.65), A(35 * s, 7.9, s * 19.65), Zz * s, .35, SV, .9, .5); m.hranol(obd(0, s * 13, 40, 9), 8.4, 11.4, SE)
    m.bod(C + E(np.array([math.pi / 2])) * 121.4, .6 if not dal else 1.8, CERVENA, 1., .25); m.bod([C + Zz * z for z in (-23.4, 23.4)], .6 if not dal else 1.5, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('ain_dubai' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = []; q = lambda g: otocp(g, ROT)
    for i in range(24):
        a, b = i * math.pi / 12, (i + 1) * math.pi / 12; x = [r * math.cos(t) for r in (104, 121) for t in (a, (a + b) / 2, b)]; y = [HY + r * math.sin(t) for r in (104, 121) for t in (a, (a + b) / 2, b)]; k.append(krabice(q(sbox(min(x), -5, max(x), 5)), max(0, min(y)), max(y)))
    k.append(krabice(q(sbox(-6, -22, 6, 22)), HY - 6, HY + 6))
    for x, z in NOHY:
        for i in range(5): f = lambda t: (x + (np.sign(x) * 2.5 - x) * t, z + (np.sign(z) * 19.5 - z) * t); k.append(krabice(q(LineString([f(i / 5), f((i + 1) / 5)]).buffer(3.5)), HY * i / 5, HY * (i + 1) / 5))
    k.append(krabice(q(sbox(-36, -20, 36, 20)), 0, 11.4))
    zapis('ain_dubai', 'dubaj', 'Ain Dubai', WX, WZ, 249, ['1951ad83-0420-415e-b86f-eb7b4582597a', '331d1288-2ac9-44a5-874c-c161b2477f48', '1e11ffad-36cf-4489-ade6-2199d509a71c', 'e56222cf-2f01-47e6-abff-ca38261746b8', 'f33daf46-8568-428f-b8bb-cae98d10efef'], k)
