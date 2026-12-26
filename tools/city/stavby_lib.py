"""Knihovna pro generování modelů staveb (viz ROZHRANI.md): tři povrchy, vlastní zápis GLB.
Souřadnice: x východ, y nahoru, z jih; metry; počátek = střed půdorysu na zemi."""
import os, json, math, struct, fcntl
import numpy as np, shapely
from shapely.geometry import Polygon, MultiPolygon, LineString, Point, box as sbox
from shapely import affinity
from shapely.ops import unary_union

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.environ.get('STAVBY_OUT', os.path.join(REPO, 'game', 'models', 'city'))
POVRCHY = ('fasada', 'pevne', 'svetlo')
UP = np.array([0., 1., 0.])

def srgb(h):
    """'#rrggbb' -> lineární barva"""
    c = np.array([int(h[i:i+2], 16) for i in (1, 3, 5)]) / 255.
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def nz(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
def A(*v): return np.array(v, float)

# běžné povrchy: (barva, drsnost, kovovost)
VAPENEC = (srgb('#cfc6b4'), .85, 0.); ZULA = (srgb('#a89a86'), .9, 0.); NEREZ = (srgb('#d2d6d8'), .28, 1.); HLINIK = (srgb('#b9bfc4'), .4, 1.)
TMAVY_KOV = (srgb('#3a4046'), .5, .8); BETON = (srgb('#b4b0a8'), .9, 0.); STRECHA = (srgb('#77746e'), .95, 0.); ASFALT = (srgb('#3b3b3d'), .92, 0.); BILA = (srgb('#eceeee'), .55, 0.)
TEPLA = A(1., .78, .5); BILE = A(1., .95, .88); STUDENA = A(.8, .9, 1.); CERVENA = A(1., .06, .03)

class Model:
    def __init__(self, jmeno, styl=0, rnd=.5):
        self.jmeno = jmeno; self.b = {s: [] for s in POVRCHY}; self.styl, self.rnd = styl, rnd

    # --- základ -------------------------------------------------------------
    def tri(self, s, P, uv=None, col=(1, 1, 1), uv2=(0, 0), N=None):
        """P (n,3,3); uv (n,3,2); col a uv2 skalární, po trojúhelnících nebo po vrcholech."""
        P = np.asarray(P, float).reshape(-1, 3, 3); n = len(P)
        if not n: return
        g = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); a = np.linalg.norm(g, axis=1); k = a > 1e-7
        if N is None: N = np.repeat(nz(g)[:, None], 3, 1)
        N = np.broadcast_to(N, (n, 3, 3)); col = np.asarray(col, float); uv2 = np.asarray(uv2, float)
        if col.ndim == 2 and col.shape == (n, 3): col = col[:, None]
        if uv2.ndim == 2 and uv2.shape == (n, 2): uv2 = uv2[:, None]
        if uv is None:  # metry podle převažující roviny
            ax = np.abs(g).argmax(1); uv = np.where((ax == 1)[:, None, None], P[:, :, [0, 2]], np.where((ax == 0)[:, None, None], P[:, :, [2, 1]], P[:, :, [0, 1]]))
        X = np.concatenate([P, N, np.broadcast_to(uv, (n, 3, 2)), np.broadcast_to(uv2, (n, 3, 2)), np.broadcast_to(col, (n, 3, 3))], 2)
        self.b[s].append(X[k].reshape(-1, 13))

    def quad(self, s, a, b, c, d, uv=None, col=(1, 1, 1), uv2=(0, 0), N=None):
        """Čtyřúhelníky a,b,c,d (n,3) proti směru hodin při pohledu zvenku; uv (n,4,2)."""
        Q = np.stack([np.atleast_2d(np.asarray(v, float)) * np.ones((1, 3)) for v in np.broadcast_arrays(*map(np.atleast_2d, (a, b, c, d)))], 1); n = len(Q)
        I = [[0, 1, 2], [0, 2, 3]]
        def f(v, w):
            if v is None: return None
            v = np.asarray(v, float)
            if v.ndim == 1: return v
            if v.ndim == 2 and v.shape == (n, w): v = np.repeat(v[:, None], 4, 1)
            v = np.broadcast_to(v, (n, 4, w)); return v[:, I].reshape(-1, 3, w)
        self.tri(s, Q[:, I].reshape(-1, 3, 3), f(uv, 2), f(col, 3), f(uv2, 2), f(N, 3))

    def dvoustranne(self, s, body, mat, t=.06):
        """Tenká plocha viditelná z obou stran (trojúhelník nebo čtyřúhelník), líce posunuté o t."""
        q = [np.atleast_2d(np.asarray(v, float)) for v in body]; n = nz(np.cross(q[1] - q[0], q[2] - q[0])) * t / 2; a = [v + n for v in q]; b = [v - n for v in q[::-1]]
        for w in (a, b):
            if len(w) == 3: self.tri(s, np.stack(w, 1), None, mat[0], mat[1:3])
            else: self.quad(s, *w, None, mat[0], mat[1:3])

    def grid(self, s, P, uv=None, mat=None, col=None, uv2=None, hladke=True, flip=False, N=None, uzavrene=False):
        """Mřížka P (h,w,3): řádky zdola nahoru, sloupce zleva doprava při pohledu zvenku."""
        P = np.asarray(P, float); h, w = P.shape[:2]
        if mat is not None: col, uv2 = mat[0], mat[1:3]
        if N is None and hladke:
            Q = P if not uzavrene else np.concatenate([P[:, -2:-1], P, P[:, 1:2]], 1)
            du = np.gradient(Q, axis=1); du = du if not uzavrene else du[:, 1:-1]; dv = np.gradient(P, axis=0) if h > 1 else np.zeros_like(P); N = nz(np.cross(du, dv))
        if flip and N is not None: N = -N
        f = lambda v: np.stack([v[:-1, :-1], v[:-1, 1:], v[1:, 1:], v[1:, :-1]], 2).reshape(-1, 4, v.shape[-1])
        def g(v, k):
            if v is None: return None
            v = np.asarray(v, float); return f(np.broadcast_to(v, (h, w, k))) if v.ndim == 3 else v
        q = f(P); u = g(uv, 2); c = g(col, 3); u2 = g(uv2, 2); n = g(N, 3)
        if flip:
            r = [1, 0, 3, 2]; q = q[:, r]; u, c, u2, n = [v[:, r] if v is not None and v.ndim == 3 else v for v in (u, c, u2, n)]
        self.quad(s, q[:, 0], q[:, 1], q[:, 2], q[:, 3], u, c if c is not None else (1, 1, 1), u2 if u2 is not None else (0, 0), n)

    # --- tělesa ---------------------------------------------------------------
    def kvadr(self, c, r, mat, rot=0., s='pevne', vynech='', uv2=None, zuz=1.):
        """Kvádr: střed c, rozměry r (x,y,z), rot kolem y (rad, od +x k +z), vynech = písmena stěn tbnsew (sever -z)."""
        x, y, z = np.asarray(r, float) / 2; C, S = math.cos(rot), math.sin(rot)
        V = np.array([[a * x * (zuz if b > 0 else 1), b * y, g * z * (zuz if b > 0 else 1)] for a in (-1, 1) for b in (-1, 1) for g in (-1, 1)]); V = np.c_[V[:, 0] * C - V[:, 2] * S, V[:, 1], V[:, 0] * S + V[:, 2] * C] + np.asarray(c, float)
        F = dict(w=(0, 1, 3, 2), e=(5, 4, 6, 7), b=(0, 4, 5, 1), t=(3, 7, 6, 2), n=(4, 0, 2, 6), s=(1, 5, 7, 3))
        I = np.array([F[k] for k in F if k not in vynech]); q = V[I]
        self.quad(s, q[:, 0], q[:, 1], q[:, 2], q[:, 3], None, mat[0], uv2 if uv2 is not None else mat[1:3])

    def pruty(self, P, Q, w, h, mat, s='pevne', up=UP, konce=False, uv2=None, strany=4):
        """Hranoly mezi body P a Q (n,3); w = vodorovná šířka, h = výška průřezu."""
        P = np.atleast_2d(np.asarray(P, float)); Q = np.atleast_2d(np.asarray(Q, float))
        if not len(P): return
        t = nz(Q - P); up = np.broadcast_to(np.asarray(up, float), P.shape); a = np.cross(t, up); bad = np.linalg.norm(a, axis=1) < 1e-3
        a = np.where(bad[:, None], np.cross(t, A(1, 0, 0)), a); a = nz(a); b = np.cross(a, t)
        w = np.broadcast_to(w, len(P))[:, None] / 2; h = np.broadcast_to(h, len(P))[:, None] / 2; L = np.linalg.norm(Q - P, axis=1)
        col = np.asarray(mat[0], float); u2 = uv2 if uv2 is not None else mat[1:3]
        if strany == 4: K = [a * w - b * h, a * w + b * h, -a * w + b * h, -a * w - b * h]
        else: K = [a * w * math.cos(f) + b * h * math.sin(f) for f in np.arange(strany) * 2 * math.pi / strany]
        k = len(K)
        for i in range(k):
            c, d = K[i], K[(i + 1) % k]; o = np.linalg.norm(c - d, axis=1); z = np.zeros_like(L)
            uv = np.stack([np.c_[z, z], np.c_[L, z], np.c_[L, o], np.c_[z, o]], 1)
            N = None
            if strany > 4: n0, n1 = nz(c / w), nz(d / w); N = np.stack([n0, n0, n1, n1], 1)
            self.quad(s, P + c, Q + c, Q + d, P + d, uv, col, u2, N)
        if konce:
            for i in range(1, k - 1):
                self.tri(s, np.stack([Q + K[0], Q + K[i + 1], Q + K[i]], 1), None, col, u2); self.tri(s, np.stack([P + K[0], P + K[i], P + K[i + 1]], 1), None, col, u2)

    def trubka(self, cesta, r, mat, n=8, s='pevne', uv2=None, konce=False):
        """Hladká trubka podél lomené čáry (k,3), poloměr skalár nebo (k,)."""
        C = np.asarray(cesta, float); k = len(C); r = np.broadcast_to(r, k); t = nz(np.gradient(C, axis=0)); a = np.empty_like(C); v = A(0, 1, 0) if abs(t[0][1]) < .9 else A(1, 0, 0)
        for i in range(k): v = v - t[i] * (v @ t[i]); v = v / np.linalg.norm(v); a[i] = v
        b = np.cross(t, a); f = np.linspace(0, 2 * math.pi, n + 1); N = a[:, None] * np.cos(f)[None, :, None] + b[:, None] * np.sin(f)[None, :, None]
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
        uv = np.stack(np.broadcast_arrays(np.linspace(0, 1, n + 1)[None] * 2 * math.pi * float(np.max(r)), L[:, None]), -1)
        self.grid(s, C[:, None] + N * r[:, None, None], uv, None, mat[0], uv2 if uv2 is not None else mat[1:3], N=N)
        if konce:
            for i, d in ((0, 1), (-1, -1)):
                R = C[i] + N[i] * r[i]; o = np.repeat(C[i][None], n, 0); self.tri(s, np.stack([o, R[:-1], R[1:]] if d < 0 else [o, R[1:], R[:-1]], 1), None, mat[0], uv2 if uv2 is not None else mat[1:3])

    def tah(self, cesta, w, h, bok, mat, s='pevne', konce=True, uv2=None):
        """Obdélníkový průřez tažený po cestě (k,3): w ve směru bok, h kolmo; w,h skalár nebo (k,)."""
        C = np.asarray(cesta, float); k = len(C); t = nz(np.gradient(C, axis=0)); b = np.broadcast_to(np.asarray(bok, float), C.shape); b = nz(b - t * (b * t).sum(1, keepdims=True)); n = np.cross(b, t)
        w = np.broadcast_to(w, k)[:, None] / 2; h = np.broadcast_to(h, k)[:, None] / 2; K = [C + b * w - n * h, C + b * w + n * h, C - b * w + n * h, C - b * w - n * h]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
        for i in range(4):
            c, d = K[i], K[(i + 1) % 4]; nn = nz(np.cross(t, d - c)); o = np.linalg.norm(d - c, axis=1); self.grid(s, np.stack([c, d]), np.stack([np.c_[L, 0 * L], np.c_[L, o]]), None, mat[0], uv2 if uv2 is not None else mat[1:3], N=np.stack([nn, nn]))
        if konce: self.quad(s, K[0][0], K[1][0], K[2][0], K[3][0], None, mat[0], uv2 if uv2 is not None else mat[1:3]); self.quad(s, K[3][-1], K[2][-1], K[1][-1], K[0][-1], None, mat[0], uv2 if uv2 is not None else mat[1:3])

    def rotacni(self, c, prof, mat, n=16, s='pevne', uv2=None, hladke=True, f0=0.):
        """Rotační těleso kolem svislé osy; prof [(r,y),...] zdola nahoru; c = (x,z)."""
        prof = np.asarray(prof, float); f = f0 - np.linspace(0, 2 * math.pi, n + 1); r, y = prof[:, 0], prof[:, 1]
        P = np.stack([c[0] + r[:, None] * np.cos(f), np.repeat(y[:, None], n + 1, 1), c[1] + r[:, None] * np.sin(f)], -1)
        uv = np.stack([np.repeat((-(f - f0) * max(r.max(), .1))[None], len(r), 0), np.repeat(y[:, None], n + 1, 1)], -1)
        dr, dy = np.diff(r), np.diff(y); nn = nz(np.c_[dy, -dr])  # po úsecích, hrany ostré
        for i in range(len(r) - 1):
            N = np.stack([nn[i, 0] * np.cos(f), np.full(n + 1, nn[i, 1]), nn[i, 0] * np.sin(f)], -1); N = np.stack([N, N]) if hladke else None
            self.grid(s, P[i:i+2], uv[i:i+2], None, mat[0], uv2 if uv2 is not None else mat[1:3], N=N, hladke=hladke)

    def deska(self, poly, y, mat, dolu=False, s='pevne', uv2=None):
        """Vodorovná plocha z (Multi)Polygonu."""
        for g in polys(poly):
            for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g)):
                c = np.asarray(t.exterior.coords)[:3]; a = (c[1, 0] - c[0, 0]) * (c[2, 1] - c[0, 1]) - (c[1, 1] - c[0, 1]) * (c[2, 0] - c[0, 0])
                if abs(a) < 1e-6: continue
                if (a > 0) != dolu: c = c[::-1]
                self.tri(s, np.c_[c[:, 0], np.full(3, y), c[:, 1]][None], c[None], mat[0], uv2 if uv2 is not None else mat[1:3])

    def plast(self, poly, y0, y1, mat=None, s='pevne', styl=None, barva=(1, 1, 1), hladke=0., u0=0., otvory=True):
        """Svislé stěny kolem polygonu. mat pro pevne/svetlo, styl pro fasada. hladke = max. úhel (st.) pro vyhlazení normál."""
        for g in polys(poly):
            for i, R in enumerate([g.exterior] + (list(g.interiors) if otvory else [])):
                c = np.asarray(R.coords)
                if R.is_ccw != (i > 0): c = c[::-1]
                self.stena(c, y0, y1, mat, s, styl, barva, hladke, u0, True)

    def stena(self, c, y0, y1, mat=None, s='pevne', styl=None, barva=(1, 1, 1), hladke=0., u0=0., uzavrena=False, obe=False):
        """Svislá stěna podél lomené čáry c (k,2) x,z; vnější strana je vlevo od směru při pohledu shora s z dolů (u roste doprava zvenku). y0,y1 skalár nebo (k,)."""
        c = np.asarray(c, float); d = np.diff(c, axis=0); L = np.linalg.norm(d, axis=1); k = L > 1e-6
        if not k.all(): c = np.r_[c[:-1][k], c[-1:]]; d = np.diff(c, axis=0); L = np.linalg.norm(d, axis=1); y0 = y0 if np.isscalar(y0) else np.r_[np.asarray(y0)[:-1][k], y0[-1]]; y1 = y1 if np.isscalar(y1) else np.r_[np.asarray(y1)[:-1][k], y1[-1]]
        u = u0 + np.r_[0, np.cumsum(L)]; y0 = np.broadcast_to(np.asarray(y0, float), len(c)); y1 = np.broadcast_to(np.asarray(y1, float), len(c))
        n = nz(np.c_[-d[:, 1], np.zeros(len(d)), d[:, 0]]); N = np.stack([n] * 4, 1)
        if hladke > 0:
            C = math.cos(math.radians(hladke)); pn = np.r_[n[-1:], n[:-1]]; nn = np.r_[n[1:], n[:1]]
            if not uzavrena: pn[0] = n[0]; nn[-1] = n[-1]
            a = np.where((np.sum(pn * n, 1) > C)[:, None], nz(pn + n), n); b = np.where((np.sum(nn * n, 1) > C)[:, None], nz(nn + n), n); N = np.stack([a, b, b, a], 1)
        P = lambda i, y: np.c_[c[i, 0], y[i], c[i, 1]]
        i = np.arange(len(d)); uv = np.stack([np.c_[u[:-1], y0[:-1]], np.c_[u[1:], y0[1:]], np.c_[u[1:], y1[1:]], np.c_[u[:-1], y1[:-1]]], 1)
        if s == 'fasada': col, uv2 = barva, (self.styl if styl is None else styl, self.rnd)
        else: col, uv2 = mat[0], mat[1:3]
        self.quad(s, P(i, y0), P(i + 1, y0), P(i + 1, y1), P(i, y1), uv, col, uv2, N)
        if obe: self.quad(s, P(i + 1, y0), P(i, y0), P(i, y1), P(i + 1, y1), uv[:, [1, 0, 3, 2]], col, uv2, -N[:, [1, 0, 3, 2]])

    def hranol(self, poly, y0, y1, mat, spodek=False, vrch=True, **k):
        self.plast(poly, y0, y1, mat, **k)
        if vrch: self.deska(poly, y1, mat)
        if spodek: self.deska(poly, y0, mat, True)

    def vytlac(self, poly, o, ea, eb, d0, d1, mat, s='pevne', cela=True, hladke=30.):
        """Vytlačí polygon (a,b) v rovině ea,eb ve směru en = ea x eb od d0 do d1."""
        o, ea, eb = (np.asarray(v, float) for v in (o, ea, eb)); en = np.cross(ea, eb); f = lambda c, d: o + c[:, :1] * ea + c[:, 1:2] * eb + en * d
        for g in polys(poly):
            if cela:
                T = []
                for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g)):
                    c = np.asarray(t.exterior.coords)[:3]; a = np.cross(np.r_[c[1] - c[0], 0], np.r_[c[2] - c[0], 0])[2]
                    if abs(a) > 1e-7: T.append(c if a > 0 else c[::-1])
                T = np.array(T); u = T.reshape(-1, 2); self.tri(s, f(u, d1).reshape(-1, 3, 3), T, mat[0], mat[1:3]); u = T[:, ::-1].reshape(-1, 2); self.tri(s, f(u, d0).reshape(-1, 3, 3), T[:, ::-1], mat[0], mat[1:3])
            for i, R in enumerate([g.exterior, *g.interiors]):
                c = np.asarray(R.coords)
                if R.is_ccw == (i > 0): c = c[::-1]
                d = np.diff(c, axis=0); k = np.linalg.norm(d, axis=1) > 1e-6; c = np.r_[c[:-1][k], c[-1:]]; d = np.diff(c, axis=0); L = np.r_[0, np.cumsum(np.linalg.norm(d, axis=1))]; n = nz(np.c_[d[:, 1], -d[:, 0]]); C = math.cos(math.radians(hladke))
                pn, nn = np.roll(n, 1, 0), np.roll(n, -1, 0); a = np.where((np.sum(pn * n, 1) > C)[:, None], nz(pn + n), n); b = np.where((np.sum(nn * n, 1) > C)[:, None], nz(nn + n), n); g3 = lambda v: v[:, :1] * ea + v[:, 1:2] * eb
                uv = np.stack([np.c_[L[:-1], 0 * L[1:] + d0], np.c_[L[1:], 0 * L[1:] + d0], np.c_[L[1:], 0 * L[1:] + d1], np.c_[L[:-1], 0 * L[1:] + d1]], 1)
                self.quad(s, f(c[:-1], d0), f(c[1:], d0), f(c[1:], d1), f(c[:-1], d1), uv, mat[0], mat[1:3], np.stack([g3(a), g3(b), g3(b), g3(a)], 1))

    # --- světla ---------------------------------------------------------------
    def svetlo(self, P, Q, w, barva=BILE, sila=1., druh=0., h=None, strany=4):
        """Svítící prut."""
        self.pruty(P, Q, w, h or w, (np.asarray(barva, float), sila, druh), 'svetlo', konce=True, strany=strany)
    def pasek(self, P, Q, n, w, barva=BILE, sila=1., druh=0., hloubka=0., obe=False):
        """Svítící pásek na stěně: od P do Q, normála n, šířka w. hloubka > 0 = stříška ze dvou ploch (viditelná i ze stran)."""
        P, Q, n = np.broadcast_arrays(*[np.atleast_2d(np.asarray(v, float)) for v in (P, Q, n)])
        if not len(P): return
        if obe: self.pasek(P - n * .05, Q - n * .05, -n, w, barva, sila, druh)
        a = nz(np.cross(n, nz(Q - P))) * w / 2; k = (np.asarray(barva, float), sila, druh)   # a = nahoru při pohledu zvenku s P vlevo
        if hloubka <= 0: self.quad('svetlo', P - a, Q - a, Q + a, P + a, None, k[0], k[1:]); return
        o = n * hloubka; self.quad('svetlo', P - a, Q - a, Q + o, P + o, None, k[0], k[1:]); self.quad('svetlo', P + o, Q + o, Q + a, P + a, None, k[0], k[1:])
    def bod(self, c, r, barva=BILE, sila=1., druh=0.):
        """Svítící osmistěn (žárovka, maják)."""
        c = np.atleast_2d(np.asarray(c, float)); X, Y, Z = np.eye(3) * r; T = []
        for a, b in ((X, Z), (Z, -X), (-X, -Z), (-Z, X)): T += [np.stack([c + b, c + a, c + Y], 1), np.stack([c + a, c + b, c - Y], 1)]
        self.tri('svetlo', np.concatenate(T), None, barva, (sila, druh))

    # --- odskočená hmota --------------------------------------------------------
    def hmota(self, casti, pasy=(), strecha=STRECHA, atika=0., hladke=25., zebra=None, na_stenu=None):
        """casti: [(Polygon, výška, {styl,barva,mat,strecha,y0})]. Stěny se kreslí jen tam, kde je nezakrývá jiná část.
        pasy: [(y0,y1,mat)] vodorovné pásy z povrchu pevne (mat = číslo: jiný styl fasády). zebra=dict(krok,vystup,sirka,mat,nad) svislá žebra.
        na_stenu(c,y0,y1,u0,i) se zavolá pro každý viditelný kus stěny."""
        G = [Polygon(p.exterior if isinstance(p, Polygon) else p) for p, h, o in casti]; H = [h for _, h, _ in casti]; AT = [o.get('atika', atika) for _, _, o in casti]; Y0 = [o.get('y0', 0.) for _, _, o in casti]
        for i, (_, h, o) in enumerate(casti):
            c = np.asarray(shapely.geometry.polygon.orient(G[i], -1).exterior.coords); jine = [j for j in range(len(G)) if j != i and G[j].intersects(G[i])]
            # rozdělení obvodu v průsečících
            kon = [G[j].exterior for j in jine]; R = LineString(c); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]; T = set(np.round(s, 4))
            for k in kon:
                X = R.intersection(k)
                for q in shapely.get_coordinates(X): T.add(round(R.project(Point(q)), 4))
            T = np.array(sorted(T)); T = T[np.r_[True, np.diff(T) > 2e-3]]; pt = shapely.get_coordinates(shapely.line_interpolate_point(R, T))
            mid = (pt[1:] + pt[:-1]) / 2; dd = nz(np.diff(pt, axis=0)); nn = np.c_[-dd[:, 1], dd[:, 0]] * .02
            y0 = np.full(len(mid), Y0[i])
            for j in jine:
                q = mid - nn if H[j] > h or (H[j] == h and j < i) else mid + nn; m = shapely.contains_xy(G[j], q[:, 0], q[:, 1])
                if Y0[j] <= y0.min() + 1e-6 or Y0[j] < h: y0 = np.where(m & (H[j] > y0) & (Y0[j] <= y0 + 1e-6), H[j] - (AT[j] if H[j] < h else 0), y0)
            # souvislé běhy se stejným y0
            k = 0
            while k < len(mid):
                e = k + 1
                while e < len(mid) and abs(y0[e] - y0[k]) < 1e-6: e += 1
                if y0[k] < h - 1e-3:
                    cc = pt[k:e+1]; dc = np.diff(cc, axis=0)  # zbytečné body pryč
                    ke = np.r_[True, np.abs(np.cross(np.c_[nz(dc[:-1]), 0 * dc[:-1, :1]], np.c_[nz(dc[1:]), 0 * dc[1:, :1]])[:, 2]) > 1e-4, True] if len(dc) > 1 else np.ones(len(cc), bool); cc = cc[ke]
                    self._pasy(cc, y0[k], h, pasy, o, hladke, T[k], e - k == len(mid))
                    if zebra and not o.get('bez_zeber'): self._zebra(cc, y0[k], h, T[k], {**zebra, **o.get('zebra', {})})
                    if na_stenu: na_stenu(cc, y0[k], h, T[k], i)
                k = e
            vyssi = [G[j] for j in range(len(G)) if H[j] > h + 1e-6 and Y0[j] <= h + 1e-6 and G[j].intersects(G[i])] + [G[j] for j in range(i) if abs(H[j] - h) < 1e-6]
            r = G[i].difference(unary_union(vyssi)) if vyssi else G[i]
            r = r.buffer(-.01).buffer(.01) if vyssi else r
            if not r.is_empty: self.deska(r.simplify(.02), h - (o.get('atika', atika)), o.get('strecha', strecha))
            a = o.get('atika', atika)
            if a > 0 and not r.is_empty:  # vnitřní strana atiky
                for q in polys(r): self._atika(q, h, a, o.get('mat_atika', o.get('strecha', strecha)), .35, G[i])
        return

    def _atika(self, g, h, a, mat, t, plny):
        """Atika jen podél vnějšího obvodu části (ne podél vyšších stěn)."""
        ob = plny.exterior; v = g.difference(ob.buffer(t, cap_style='square', join_style='mitre'))
        self.deska(g.difference(v), h, mat)
        for q in polys(v):
            for k, R in enumerate([q.exterior, *q.interiors]):
                c = np.asarray(R.coords)
                if R.is_ccw == (k > 0): c = c[::-1]
                md = shapely.distance(shapely.points((c[1:] + c[:-1]) / 2), ob); ok = np.abs(md - t) < .06; i = 0
                while i < len(ok):
                    e = i
                    while e < len(ok) and ok[e]: e += 1
                    if e > i: self.stena(c[i:e+1], h - a, h, mat)
                    i = e + 1

    def _pasy(self, c, y0, y1, pasy, o, hladke, u0, uz):
        y = y0
        for a, b, mat in sorted([p for p in pasy if p[1] > y0 and p[0] < y1], key=lambda p: p[0]) + [(y1, y1, None)]:
            a, b = max(a, y), min(b, y1)
            if a > y + 1e-3:
                if 'mat' in o: self.stena(c, y, a, o['mat'], hladke=hladke, u0=u0, uzavrena=uz)
                else: self.stena(c, y, a, None, 'fasada', o.get('styl'), o.get('barva', (1, 1, 1)), hladke, u0, uz)
            if b > a + 1e-3 and isinstance(mat, int): self.stena(c, a, b, None, 'fasada', mat, o.get('barva', (1, 1, 1)), hladke, u0, uz)
            elif b > a + 1e-3 and mat: self.stena(c, a, b, mat, hladke=hladke, u0=u0, uzavrena=uz)
            y = max(y, b)

    def _zebra(self, c, y0, y1, u0, z):
        L = LineString(c); k = z['krok']; s = np.arange(math.ceil(u0 / k) * k, u0 + L.length, k) - u0; s = s[(s > .1) & (s < L.length - .1)]
        if not len(s): return
        p = shapely.get_coordinates(shapely.line_interpolate_point(L, s)); q = shapely.get_coordinates(shapely.line_interpolate_point(L, np.minimum(s + .05, L.length))) - shapely.get_coordinates(shapely.line_interpolate_point(L, np.maximum(s - .05, 0))); t = nz(q)
        self.zebra(p, np.c_[-t[:, 1], t[:, 0]], y0, y1 + z.get('nad', 0.), z['vystup'], z['sirka'], z['mat'], zada=z.get('nad', 0.))

    def zebra(self, p, n, y0, y1, vystup, sirka, mat, vrch=True, s='pevne', dal=0., zada=0., spod=False):
        """Svislá žebra: body p (k,2), vnější normály n (k,2). Tři stěny + vršek."""
        p = np.atleast_2d(p); n = np.atleast_2d(n); t = np.c_[-n[:, 1], n[:, 0]] * sirka / 2; y0 = np.broadcast_to(y0, len(p)); y1 = np.broadcast_to(y1, len(p)); o = p + n * dal; v = p + n * (vystup + dal)
        P = lambda q, y: np.c_[q[:, 0], y, q[:, 1]]
        # zvenku je +t vlevo
        for a, b in ((o + t, v + t), (v + t, v - t), (v - t, o - t)): self.quad(s, P(a, y0), P(b, y0), P(b, y1), P(a, y1), None, mat[0], mat[1:3])
        if spod: self.quad(s, P(o - t, y0), P(v - t, y0), P(v + t, y0), P(o + t, y0), None, mat[0], mat[1:3])
        if zada > 0: self.quad(s, P(o - t, y1 - zada), P(o + t, y1 - zada), P(o + t, y1), P(o - t, y1), None, mat[0], mat[1:3])
        if vrch: self.quad(s, P(o + t, y1), P(v + t, y1), P(v - t, y1), P(o - t, y1), None, mat[0], mat[1:3])

    # --- zápis ------------------------------------------------------------------
    def pocet(self): return {s: sum(len(x) for x in v) // 3 for s, v in self.b.items()}
    def posun(self, dx=0, dy=0, dz=0):
        for v in self.b.values():
            for x in v: x[:, :3] += (dx, dy, dz)
    def otoc(self, uhel):
        """Otočení kolem y: +x -> (cos, sin) v rovině x,z."""
        C, S = math.cos(uhel), math.sin(uhel)
        for v in self.b.values():
            for x in v:
                for k in (0, 3): a, b = x[:, k].copy(), x[:, k+2].copy(); x[:, k] = a * C - b * S; x[:, k+2] = a * S + b * C
    def pridej(self, m):
        for s in POVRCHY: self.b[s] += [x.copy() for x in m.b[s]]
    def uloz(self, jmeno=None, cil=None):
        jmeno = jmeno or self.jmeno; cil = cil or OUT; os.makedirs(cil, exist_ok=True); prims, acc, views, mats, B = [], [], [], [], bytearray()
        def pridat(a, typ, comp, target, mm=False):
            while len(B) % 4: B.append(0)
            d = a.tobytes(); views.append(dict(buffer=0, byteOffset=len(B), byteLength=len(d), target=target)); B.extend(d); e = dict(bufferView=len(views) - 1, componentType=comp, count=len(a), type=typ)
            if mm: e.update(min=a.min(0).tolist(), max=a.max(0).tolist())
            acc.append(e); return len(acc) - 1
        info = {}
        for s in POVRCHY:
            if not self.b[s]: continue
            X = np.concatenate(self.b[s]); assert np.isfinite(X).all(), s
            Q = np.round(X * np.r_[[1000] * 3, [500] * 3, [1000] * 2, [1000] * 2, [500] * 3]).astype(np.int64); _, i, inv = np.unique(Q, axis=0, return_index=True, return_inverse=True); I = inv.reshape(-1, 3)
            I = I[(I[:, 0] != I[:, 1]) & (I[:, 1] != I[:, 2]) & (I[:, 0] != I[:, 2])]; o, r = np.unique(I.reshape(-1), return_inverse=True); X = X[i][o].astype('<f4'); I = r.reshape(-1)  # pořadí podle prvního výskytu není třeba
            f = 65535 if len(X) < 65535 else 0
            at = dict(POSITION=pridat(X[:, :3], 'VEC3', 5126, 34962, True), NORMAL=pridat(nz(X[:, 3:6]).astype('<f4'), 'VEC3', 5126, 34962), TEXCOORD_0=pridat(X[:, 6:8], 'VEC2', 5126, 34962), TEXCOORD_1=pridat(X[:, 8:10], 'VEC2', 5126, 34962), COLOR_0=pridat(X[:, 10:13], 'VEC3', 5126, 34962))
            idx = pridat(I.astype('<u2' if f else '<u4'), 'SCALAR', 5123 if f else 5125, 34963); mats.append(dict(name=s, pbrMetallicRoughness=dict(metallicFactor=0., roughnessFactor=.7))); prims.append(dict(attributes=at, indices=idx, material=len(mats) - 1)); info[s] = len(I) // 3
            if s == 'svetlo': mats[-1]['emissiveFactor'] = [1, 1, 1]
        while len(B) % 4: B.append(0)
        J = json.dumps(dict(asset=dict(version='2.0', generator='stavby_lib'), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=jmeno)], meshes=[dict(name=jmeno, primitives=prims)], materials=mats, accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(B))])).encode(); J += b' ' * (-len(J) % 4)
        p = os.path.join(cil, jmeno + '.glb')
        with open(p + '.tmp', 'wb') as f: f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(J) + len(B)) + struct.pack('<II', len(J), 0x4E4F534A) + J + struct.pack('<II', len(B), 0x004E4942) + bytes(B))
        os.replace(p + '.tmp', p); n = sum(info.values()); print(f'{jmeno}: {n} trojúhelníků {info}, {os.path.getsize(p) / 1e6:.2f} MB, výška {max(x[:, 1].max() for v in self.b.values() for x in v):.1f}'); return n

def polys(g):
    if g.is_empty: return []
    if isinstance(g, Polygon): return [g]
    return [p for p in getattr(g, 'geoms', []) if isinstance(p, Polygon) and p.area > 1e-4]
def obd(cx, cz, lx, lz, rot=0.):
    """Obdélník se středem, délkami a otočením (rad, od +x k +z)."""
    return affinity.translate(affinity.rotate(sbox(-lx / 2, -lz / 2, lx / 2, lz / 2), rot, (0, 0), use_radians=True), cx, cz)
def kruh(cx, cz, r, n=32, f0=0.): f = f0 + np.arange(n) * 2 * math.pi / n; return Polygon(np.c_[cx + r * np.cos(f), cz + r * np.sin(f)])
def otocp(g, rot): return affinity.rotate(g, rot, (0, 0), use_radians=True)
def krabice(poly, y0, y1):
    """Kolizní kvádr z nejmenšího opsaného obdélníku; half_len leží ve směru (cos rot, sin rot) v rovině x,z."""
    r = np.asarray(poly.minimum_rotated_rectangle.exterior.coords); a, b = r[1] - r[0], r[2] - r[1]
    if np.linalg.norm(a) < np.linalg.norm(b): a, b = b, a
    c = r[:4].mean(0); return dict(x=round(c[0], 2), z=round(c[1], 2), half_len=round(np.linalg.norm(a) / 2, 2), half_wid=round(np.linalg.norm(b) / 2, 2), rot_rad=round(math.atan2(a[1], a[0]), 5), y0=round(y0, 1), y1=round(y1, 1))
def krab(cx, cz, lx, lz, rot, y0, y1): return dict(x=round(float(cx), 2), z=round(float(cz), 2), half_len=round(lx / 2, 2), half_wid=round(lz / 2, 2), rot_rad=round(float(rot), 5), y0=round(float(y0), 1), y1=round(float(y1), 1))

# návrh světlometů pro noc (nepovinné pole "svetla"): poloha a cíl v místních souřadnicích, úhel kužele (st.), dosah (m), barva sRGB, sila 0-1
def _sv(x, y, z, cx, cy, cz, uhel, dosah, barva='#ffe2b8', sila=1.): return dict(poloha=[round(float(v), 1) for v in (x, y, z)], cil=[round(float(v), 1) for v in (cx, cy, cz)], uhel=uhel, dosah=dosah, barva=barva, sila=sila)
def _kolem(r, y, cy, uhel, dosah, barva, n=4, sila=1., f0=.4, cr=0.): return [_sv(r * math.cos(f), y, r * math.sin(f), cr * math.cos(f), cy, cr * math.sin(f), uhel, dosah, barva, sila) for f in f0 + np.arange(n) * 2 * math.pi / n]
SVETLA = dict(socha_svobody=lambda: _kolem(42, 3, 26, 55, 90, '#ffd9a0') + _kolem(30, 21, 72, 40, 95, '#eaf6ff', 4, 1., 1.2), empire_state=lambda: _kolem(24, 322, 372, 40, 90, '#fff4e0'), chrysler=lambda: _kolem(20, 215, 262, 45, 80, '#fff1d8'),
    burj_al_arab=lambda: [_sv(150 * math.cos(a), 6, 150 * math.sin(a), 60 * math.cos(.65), 95, 60 * math.sin(.65), 60, 280, '#dfeeff') for a in (.3, .65, 1.0)], unisphere=lambda: _kolem(26, 1, 25, 60, 60, '#dcecff', 6), flatiron=lambda: _kolem(48, 14, 60, 60, 110, '#ffe0b0', 3), oculus=lambda: _kolem(20, 10, 36, 80, 60, '#fff4e4', 2),
    atlantis=lambda: [_sv(55 * math.cos(a) + d * .63, 4, 55 * math.sin(a) - d * .777, d * .63, 50, -d * .777, 70, 130, '#ffc890') for a in (.68, .68 + math.pi) for d in (-70, 0, 70)], most_brooklyn=lambda: [], vessel=lambda: _kolem(16, 1, 24, 70, 50, '#ffcf9a', 4))
def zapis(id, region, name, x, z, height, replaces, collision, rot_y_deg=0):
    """Vloží nebo přepíše záznam ve stavby.json."""
    os.makedirs(OUT, exist_ok=True); p = os.path.join(OUT, 'stavby.json')
    with open(os.path.join(os.environ.get('TMPDIR', '/tmp'), 'stavby.lock'), 'w') as l:
        fcntl.flock(l, fcntl.LOCK_EX); d = json.load(open(p)) if os.path.exists(p) else []; d = [e for e in d if e['id'] != id]
        d.append(dict(id=id, region=region, name=name, x=round(float(x), 2), z=round(float(z), 2), rot_y_deg=rot_y_deg, height=round(float(height), 1), replaces=list(replaces), collision=collision))
        d[-1]['zaklad'] = 'hladina' if id.startswith('most_') else 'teren'
        if SVETLA.get(id, lambda: [])(): d[-1]['svetla'] = SVETLA[id]()
        json.dump(d, open(p + '.tmp', 'w'), ensure_ascii=False, indent=1); os.replace(p + '.tmp', p)
