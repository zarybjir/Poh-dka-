"""Velké mosty New Yorku. Místní soustava: x podél osy mostu, z napříč (vpravo), y nad hladinou moře; nakonec otočeno do světa.
paluba(rid) vrací funkci f(p, lv=None) -> výška vozovky (m n. m.) nebo None; používá ji generátor silnic."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
X, Y, Z = np.eye(3)
MOSTY = {   # střed mezi věžemi, směr osy, půlšířka, rozsah osy, výšky vozovek [(úroveň >= , [(u, y)…])] odshora
    'most_brooklyn': dict(c=(-958.68, 4365.68), e=(.69132055, .72254819), w=16., u=(-880, 752), pal=[(-99, [(-880, 8.6), (-527, 27.2), (-243, 37.6), (-120, 41.6), (0, 43.), (120, 41.6), (243, 37.6), (527, 27.2), (752, 15.6)])]),
    'most_manhattan': dict(c=(-461.57, 4223.88), e=(.38915967, .92117032), w=22., u=(-940, 912), pal=[(3, [(-940, 15.5), (-700, 26), (-443, 41.), (-223, 47.6), (0, 51.), (223, 47.6), (443, 41.), (700, 31), (912, 22)]), (-99, [(-940, 14.8), (-880, 14.8), (-700, 20), (-443, 34.2), (-223, 40.8), (0, 44.2), (223, 40.8), (443, 34.2), (700, 25), (850, 20.), (912, 21)])]),
    'most_williamsburg': dict(c=(1086.71, 3489.49), e=(.92816166, .3721773), w=22., u=(-1098, 948), pal=[(-99, [(-1098, 9.2), (-800, 21), (-435, 36.8), (-244, 41.8), (0, 45.), (244, 41.8), (435, 36.8), (700, 26), (948, 17.6)])]),
    'most_queensboro': dict(c=(2555.01, -1330.19), e=(.86853112, .49563464), w=16., u=(-692, 1362), pal=[(3, [(-692, 40), (-569, 46.), (-427, 49.), (-66, 51), (126, 51), (426, 47.8), (566, 44.), (900, 28), (1180, 14.5)]), (-99, [(-692, 27), (-569, 38.5), (-427, 41.5), (-66, 43.6), (126, 43.6), (426, 40.4), (566, 36.8), (1250, 12), (1362, 9)])]),
    'most_george_washington': dict(c=(2727.67, -11845.85), e=(.96838211, .24947163), w=20., u=(-705, 791), pal=[(2, [(-705, 76), (-533, 74.4), (0, 79.4), (533, 72.4), (715, 65), (791, 62)]), (-99, [(-705, 67.4), (-533, 65.6), (0, 70.6), (533, 63.6), (715, 56.4), (791, 53.5)])]),
}
def krivka(b):
    b = np.array(b, float)
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(b[:, 0], b[:, 1])
def paluba(rid):
    if rid != 'newyork': return {}
    M = [(k, m, [(l, krivka(b)) for l, b in m['pal']]) for k, m in MOSTY.items()]
    def f(p, lv=None):
        for k, m, P in M:
            d = np.asarray(p, float)[:2] - m['c']; u = d @ m['e']; v = d @ np.array([-m['e'][1], m['e'][0]])
            if m['u'][0] <= u <= m['u'][1] and abs(v) <= m['w']:
                for l, c in P:
                    if lv is None or lv >= l or l == P[-1][0]: return float(c(u))
        return None
    return f

# --- společné díly ---------------------------------------------------------------
def body(u, y, v): return np.stack(np.broadcast_arrays(*[np.asarray(q, float) for q in (u, y, v)]), -1)
def kabel(m, U, yf, v, r, mat, n=6): m.trubka(body(U, yf(U), v), r, mat, n)
def zavesy(m, U, y0, y1, v, w, mat, strany=3):
    k = y1 - y0 > .5; m.pruty(body(U[k], y0[k], v), body(U[k], y1[k], v), w, w, mat, strany=strany)
def nosnik(m, U, yd, yh, v, mat, pas=.5, sl=.3, dg=.22, vzor='X', strany=4, sirka=None):
    """Příhradový nosník: pásy, svislice, diagonály."""
    s = sirka or pas; D, H = body(U, yd, v), body(U, yh, v)
    m.pruty(D[:-1], D[1:], s, pas, mat); m.pruty(H[:-1], H[1:], s, pas, mat)
    if sl: m.pruty(D, H, sl, sl, mat, up=Z, strany=strany)
    if vzor in 'X': m.pruty(D[:-1], H[1:], dg * .5, dg, mat, up=Z, strany=strany); m.pruty(H[:-1], D[1:], dg * .5, dg, mat, up=Z, strany=strany)
    elif vzor == 'W':
        a = np.arange(len(U) - 1); e = a % 2 == 0; P = np.where(e[:, None], D[:-1], H[:-1]); Q = np.where(e[:, None], H[1:], D[1:]); m.pruty(P, Q, dg, dg, mat, up=Z, strany=strany)
    elif vzor == 'N': c = U[:-1] + U[1:] < 2 * vzor_stred[0]; m.pruty(np.where(c[:, None], H[:-1], D[:-1]), np.where(c[:, None], D[1:], H[1:]), dg, dg, mat, up=Z, strany=strany)
vzor_stred = [0.]
def deska_mostu(m, U, y, v0, v1, mat, t=.6, spodek=TMAVY_KOV, obruba=None):
    """Mostovka: horní plocha, spodek a čela mezi příčnými souřadnicemi v0 < v1."""
    y = np.asarray(y, float); L = np.r_[0, np.cumsum(np.diff(U))]; P = np.stack([body(U, y, v1), body(U, y, v0)]); uv = np.stack([np.c_[L, 0 * L + v1], np.c_[L, 0 * L + v0]]); m.grid('pevne', P, uv, mat)
    P = np.stack([body(U, y - t, v0), body(U, y - t, v1)]); m.grid('pevne', P, uv, spodek); b = obruba or spodek
    m.grid('pevne', np.stack([body(U, y - t, v1), body(U, y, v1)]), None, b); m.grid('pevne', np.stack([body(U, y, v0), body(U, y - t, v0)]), None, b)
    for i, k in ((0, -1), (-1, 1)):
        a, c = (v0, v1) if k < 0 else (v1, v0); m.quad('pevne', A(U[i], y[i] - t, a), A(U[i], y[i] - t, c), A(U[i], y[i], c), A(U[i], y[i], a), None, b[0], b[1:])
def stin(mat): return (mat[0], mat[1], -mat[2] - .01)   # zaporna kovovost = trvale ve stinu mostovky (veci.gdshader)
def pricniky(m, U, y, v0, v1, h, w, mat): m.pruty(body(U, y - h / 2, v0), body(U, y - h / 2, v1), w, h, stin(mat), konce=True)
def ven(m, id, nazev, y, dal, extra):
    M = MOSTY[id]; m.otoc(math.atan2(M['e'][1], M['e'][0])); m.uloz(id + ('_dal' if dal else ''))
def zapis_most(id, nazev, H, repl, kol):
    """kol v místní soustavě mostu (x podél osy, z napříč) -> otočit."""
    M = MOSTY[id]; r = math.atan2(M['e'][1], M['e'][0]); K = [krab(k[0] * M['e'][0] - k[1] * M['e'][1], k[0] * M['e'][1] + k[1] * M['e'][0], k[2], k[3], r, k[4], k[5]) for k in kol]
    zapis(id, 'newyork', nazev, *M['c'], H, repl, K)
def kol_paluba(id, u0, u1, sir, dolu, nahoru, krok=80, i=0):
    f = krivka(MOSTY[id]['pal'][i][1]); g = krivka(MOSTY[id]['pal'][-1][1]); U = np.linspace(u0, u1, max(2, int((u1 - u0) / krok) + 1)); return [((a + b) / 2, 0, b - a, sir, float(min(g(a), g(b))) - dolu, float(max(f(a), f(b))) + nahoru) for a, b in zip(U[:-1], U[1:])]
def viadukt_zdivo(m, u0, u1, yf, w, mat, tm, dal, oblouk=15., y_dole=-3.):
    """Zděný nájezd se slepými oblouky."""
    n = max(1, round(abs(u1 - u0) / oblouk)); U = np.linspace(u0, u1, n + 1); y = yf(U)
    for s in (-1, 1):
        a, b = (U, s * w) ; P = np.stack([body(U, 0 * U + y_dole, s * w), body(U, y + 1.1, s * w)]); m.grid('pevne', P if s > 0 else P[:, ::-1], None, mat, hladke=False)
        if not dal:
            for i in range(n):
                um = (U[i] + U[i+1]) / 2; h = min(y[i], y[i+1]) - 2.6; r = abs(U[1] - U[0]) * .36
                if h < 4: continue
                f = np.linspace(math.pi, 0, 9); c = np.r_[[[-r, y_dole]], np.c_[r * np.cos(f), max(h - r, 1) + r * np.sin(f)], [[r, y_dole]]]; poly = Polygon(c)
                T = [np.asarray(t.exterior.coords)[:3] for t in shapely.get_parts(shapely.constrained_delaunay_triangles(poly))]
                for t in T:
                    if np.cross(np.r_[t[1] - t[0], 0], np.r_[t[2] - t[0], 0])[2] * s < 0: t = t[::-1]
                    m.tri('pevne', body(um + t[:, 0], t[:, 1], s * (w + .04))[None], None, tm[0], tm[1:])
            m.grid('pevne', (lambda P: P if s > 0 else P[:, ::-1])(np.stack([body(U, y - .5, s * (w + .35)), body(U, y + .15, s * (w + .35))])), None, mat, hladke=False)
            P = np.stack([body(U, y + .15, s * (w + .35)), body(U, y + .15, s * w)]); m.grid('pevne', P if s > 0 else P[:, ::-1], None, mat, hladke=False)
        P = np.stack([body(U, y + 1.1, s * (w - .5)), body(U, y - .2, s * (w - .5))]); m.grid('pevne', P if s > 0 else P[:, ::-1], None, mat, hladke=False); P = np.stack([body(U, y + 1.1, s * w), body(U, y + 1.1, s * (w - .5))]); m.grid('pevne', P if s > 0 else P[:, ::-1], None, mat, hladke=False)
    deska_mostu(m, U, y - .08, -w + .4, w - .4, ASFALT, .3)
def retez(m, U, yf, v, barva=BILE, r=.32, sila=1., nad=.55): m.bod(body(U, yf(U) + nad, v), r, barva, sila)
def nosnik_dal(m, U, y0, y1, v, mat, t=.5):
    """Nosník pro dálku: plný úzký pás ze dvou stran."""
    for d in (t / 2, -t / 2): P = np.stack([body(U, y0, v + d), body(U, y1, v + d)]); m.grid('pevne', P if d > 0 else P[:, ::-1], None, mat)
    m.grid('pevne', np.stack([body(U, y1, v + t / 2), body(U, y1, v - t / 2)]), None, mat)
def ram_vez(m, u, yy, su, sv, tl, mat, mr, pole, dalmr=.45, sir=1.0):
    """Příhradová noha: 4 pásnice podle výšek yy, polorozměry su(y), střed cv(y) a pološířka tl(y); mřížování ve 4 stěnách."""
    cv = sv
    P = {(a, b): body([u + a * su(y) for y in yy], yy, [cv(y) + b * tl(y) for y in yy]) for a in (-1, 1) for b in (-1, 1)}
    for k in P: m.pruty(P[k][:-1], P[k][1:], sir, sir, mat, up=Z)
    y = np.interp(np.linspace(0, len(yy) - 1, pole + 1), np.arange(len(yy)), yy); Q = {(a, b): body([u + a * su(t) for t in y], y, [cv(t) + b * tl(t) for t in y]) for a in (-1, 1) for b in (-1, 1)}
    for a, b, o in (((-1, -1), (1, -1), Z), ((-1, 1), (1, 1), Z), ((-1, -1), (-1, 1), X), ((1, -1), (1, 1), X)):
        m.pruty(Q[a][:-1], Q[b][1:], dalmr, .3, mr, up=o); m.pruty(Q[b][:-1], Q[a][1:], dalmr, .3, mr, up=o); m.pruty(Q[a][1:], Q[b][1:], dalmr, .4, mr, up=o)
def pilir(m, u, y0, y1, lx, lz, mat, dal, zuz=.96):
    m.kvadr((u, (y0 + y1) / 2, 0), (lx, y1 - y0, lz), mat, vynech='b', zuz=zuz)
    if not dal: m.kvadr((u, y1 - .6, 0), (lx + .8, 1.2, lz + .8), mat)
def viadukt_ocel(m, U, yf, w, mat, mr, dal, dole=-3., vrstvy=1, dy=0., vyn=()):
    deska_mostu(m, U, yf(U) - .08, -w, w, ASFALT, .9, mr)
    if dal: return [nosnik_dal(m, U, yf(U) - 1.8, yf(U) + .9, s * w, mat) for s in (-1, 1)]
    for v in (-w, w): m.pruty(body(U[:-1], yf(U[:-1]) + .3, v), body(U[1:], yf(U[1:]) + .3, v), .3, 1.5, mat)
    for v in (-w * .62, w * .62): nosnik(m, U, yf(U) - 3.6, yf(U) - 1.1, v, mr, .5, .3, .25, 'W', 3)
    P = U[::2]; P = P[[all(abs(p - a) > b for a, b in vyn) for p in P]]; P = P[yf(P) > 6]
    for v in (-w * .62, w * .62): m.pruty(body(P, 0 * P + dole, v), body(P, yf(P) - 1, v), 1., 1., mat)
    m.pruty(body(P, yf(P) - 4.2, -w * .62), body(P, yf(P) - 4.2, w * .62), .8, 1.2, stin(mat))
