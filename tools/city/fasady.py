#!/usr/bin/env python3
"""Fasády a střechy měst (New York, Dubaj) -> game/textures/city/  (formát viz ROZHRANI.md)

Každý styl se nejdřív postaví jako skutečný reliéf (výškové pole v metrech, dvojnásobné rozlišení):
ostění, rámy, křídla, parapety, římsy, sloupky, cihly. Z reliéfu se počítá normála, zakrytí
a zašpinění (stékání pod parapety). Barva povrchů pochází z fotografických materiálů CC0.

  python fasady.py stahni            stáhne zdrojové materiály
  python fasady.py 0 5 7             jen vybrané styly
  python fasady.py strechy           střechy
  python fasady.py vse               všechno + fasady.json
  python fasady.py nahled            náhledové listy do pracovní složky
"""
import os, sys, json, glob, subprocess, math
os.environ.setdefault('NUMBA_NUM_THREADS', '2'); os.environ.setdefault('OMP_NUM_THREADS', '2')
import numpy as np, cv2, numba as nb
from PIL import Image, ImageDraw, ImageFont
cv2.setNumThreads(int(os.environ['OMP_NUM_THREADS']))
if os.environ.get('CHYBY'): np.seterr(invalid='raise')

PRACE = os.environ.get('FASADY_PRACE', '/tmp/claude-0/s/607502375828/scratchpad/mesto/fasady_work')
ZDROJ = PRACE + '/dl'
VEN = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/textures/city'))
N = 2048
POUZITE = set()

# ------------------------------------------------------------------ zdroje
def lin(a):
    a = np.asarray(a, np.float32)
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4).astype(np.float32)
def srgb(a):
    a = np.clip(a, 0, 1)
    return np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055)

_c = {}
def zdroj(name, kind='Color'):
    k = (name, kind)
    if k not in _c:
        POUZITE.add(name)
        f = glob.glob(f'{ZDROJ}/{name}/*_{kind}.jpg')
        if kind == 'Color':
            im = lin(cv2.imread(f[0])[..., ::-1] / 255.0)
        else:
            im = cv2.imread(f[0], 0).astype(np.float32) / 255 if f else np.full((64, 64), .5, np.float32)
        _c[k] = im
    return _c[k]

def rovnomerne(im, r=0.25):
    """odstraní velké skvrny, aby opakování nebylo vidět; vrací poměr k průměru"""
    h, w = im.shape[:2]; q = cv2.resize(im, (w // 16, h // 16), interpolation=cv2.INTER_AREA); p = min(q.shape[:2]) // 2
    b = cv2.GaussianBlur(cv2.copyMakeBorder(q, p, p, p, p, cv2.BORDER_WRAP), (0, 0), q.shape[1] * r)
    b = cv2.resize(b, None, fx=16, fy=16, interpolation=cv2.INTER_LINEAR)[p * 16:p * 16 + h, p * 16:p * 16 + w]
    m = im.mean((0, 1))
    return im / np.maximum(b, 1e-4) * (0.7 + 0.3 * b / m)

# ------------------------------------------------------------------ numba
@nb.njit(parallel=True, fastmath=True, cache=True)
def zakryti(z, px, py, rmax):
    n = z.shape[0]; out = np.empty((n, n), np.float32)
    nd = 12; ns = 11
    co = np.cos(np.arange(nd) * 2 * np.pi / nd + 0.13); si = np.sin(np.arange(nd) * 2 * np.pi / nd + 0.13)
    r0 = min(px, py) * 1.2; q = (rmax / r0) ** (1 / (ns - 1))
    for y in nb.prange(n):
        for x in range(n):
            s = 0.0; h0 = z[y, x]
            for d in range(nd):
                t = 0.0; r = r0
                for k in range(ns):
                    xx = int(round(x + co[d] * r / px)) % n; yy = int(round(y + si[d] * r / py)) % n
                    a = (z[yy, xx] - h0) / r
                    if a > t: t = a
                    r *= q
                s += 1 / (1 + t * t)
            out[y, x] = s / nd
    return out

@nb.njit(fastmath=True, cache=True)
def stekani(z, src, py, L):
    """voda stéká z hran říms a parapetů; y roste nahoru"""
    n = z.shape[0]; out = np.zeros((n, n), np.float32)
    k = math.exp(-py / L)
    for x in range(n):
        s = 0.0
        for it in range(2 * n):
            y = n - 1 - it % n
            up = z[(y + 1) % n, x]; dz = up - z[y, x]
            s *= k
            if dz > 0.012: s = max(s, min(dz / 0.06, 1.0) * src[y, x])
            elif dz < -0.05: s *= 0.25
            if it >= n: out[y, x] = s
    return out

@nb.njit(parallel=True, fastmath=True, cache=True)
def stin(z, px, py, lx, ly, lz, zmax):
    n = z.shape[0]; out = np.ones((n, n), np.float32)
    st = min(px, py); l = math.hypot(lx, ly); dx = lx / l; dy = ly / l; tg = lz / l
    for y in nb.prange(n):
        for x in range(n):
            h = z[y, x] + 0.007; r = 0.0; v = 1.0
            while True:
                r += st * (1 + r * 0.6); hh = h + r * tg
                if hh > zmax: break
                xx = int(round(x + dx * r / px)) % n; yy = int(round(y + dy * r / py)) % n
                e = (z[yy, xx] - hh) / (r * 0.03 + 0.004)
                if e > 0: v = min(v, max(0.0, 1 - e))
                if v <= 0: break
            out[y, x] = v
    return out

# ------------------------------------------------------------------ materiál
class M:
    """tint = cílová střední odrazivost (lineární), src = foto, m = rozměr fotky v metrech"""
    def __init__(s, tint, src=None, m=1.0, k=1.0, r=0.8, met=0.0, bump=0.0, rv=0.1, rot=False, sat=1.0):
        s.t = np.array(tint, np.float32); s.src = src; s.m = m; s.k = k; s.r = r; s.met = met
        s.b = bump; s.rv = rv; s.rot = rot; s.sat = sat
    def tint(s, *t):
        q = M(s.t * np.array(t, np.float32), s.src, s.m, s.k, s.r, s.met, s.b, s.rv, s.rot, s.sat); return q

class Fas:
    def __init__(s, id, name, bays, floors, bw, fh, seed=None):
        s.id, s.name, s.bays, s.floors, s.bw, s.fh = id, name, bays, floors, bw, fh
        s.W = bays * bw; s.H = floors * fh; s.px = s.W / N; s.py = s.H / N
        s.rng = np.random.default_rng(1000 + (id if seed is None else seed))
        s.z = np.zeros((N, N), np.float32); s.b = np.zeros((N, N), np.float32)
        s.c = np.zeros((N, N, 3), np.float32); s.r = np.full((N, N), .8, np.float32)
        s.m = np.zeros((N, N), np.float32); s.g = np.zeros((N, N), np.float32)
        s.e = np.zeros((N, N), np.float32)
        s.tx = np.zeros((N, N), np.float32); s.ty = np.zeros((N, N), np.float32)
        s.X = ((np.arange(N) + .5) * s.px).astype(np.float32); s.Y = ((np.arange(N) + .5) * s.py).astype(np.float32)
        s._d = {}
    # -- vzorek fotky v měřítku přes celý modul
    def det(s, src, m, rot=False):
        k = (src, m, rot)
        if k in s._d: return s._d[k]
        o = []
        for kind in ('Color', 'Displacement', 'Roughness'):
            im = zdroj(src, kind)
            if kind == 'Color': im = rovnomerne(im)
            if rot: im = np.rot90(im).copy()
            asp = im.shape[0] / im.shape[1]
            rx = max(1, round(s.W / m)); ry = max(1, round(s.H / (m * asp)))
            w = N / rx; h = N / ry
            t = cv2.resize(im, (max(8, int(round(w))), max(8, int(round(h)))), interpolation=cv2.INTER_AREA if w < im.shape[1] else cv2.INTER_CUBIC)
            u = (np.arange(N) * t.shape[1] / w).astype(int) % t.shape[1]; v = (np.arange(N) * t.shape[0] / h).astype(int) % t.shape[0]
            # u velkého opakování posun každé řady, ať není vidět mřížka
            o.append(t[v][:, u])
        c = o[0] / o[0].mean((0, 1)); r = o[2] - o[2].mean(); d = o[1] - o[1].mean()
        s._d[k] = (np.clip(c, .1, 4), d / (d.std() * 2 + 1e-5), r / (r.std() * 2 + 1e-5)); return s._d[k]
    def sum_(s, sx, sy=None, seed=None):
        """periodický šum, sx/sy = velikost skvrn v metrech; střed 0, odchylka 1"""
        sy = sy or sx
        g = np.random.default_rng(int(s.rng.integers(1 << 30)) if seed is None else seed).standard_normal((512, 512)).astype(np.float32)
        fx = np.fft.fftfreq(512, s.W / 512); fy = np.fft.fftfreq(512, s.H / 512)
        f = 1 / (1 + (fx[None] * sx * 2.2) ** 2 + (fy[:, None] * sy * 2.2) ** 2) ** 1.5
        a = np.fft.ifft2(np.fft.fft2(g) * f).real; a = (a - a.mean()) / a.std()
        a = np.pad(a, 2, mode='wrap'); k = N // 512
        a = cv2.resize(a.astype(np.float32), None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
        return a[2 * k:-2 * k, 2 * k:-2 * k]
    # -- oblast
    def reg(s, x0, x1, y0, y1):
        a = int(round(x0 / s.px)); b = max(a + 1, int(round(x1 / s.px)))
        c = int(round(y0 / s.py)); d = max(c + 1, int(round(y1 / s.py)))
        lx = ((np.arange(a, b) + .5) * s.px - x0).astype(np.float32)[None]; ly = ((np.arange(c, d) + .5) * s.py - y0).astype(np.float32)[:, None]
        if a >= 0 and c >= 0 and b <= N and d <= N: return (slice(c, d), slice(a, b)), lx, ly
        return np.ix_(np.arange(c, d) % N, np.arange(a, b) % N), lx, ly
    def paint(s, R, mat, mask=None, w=1.0):
        t = mat.t
        if mat.src:
            c, d, r = s.det(mat.src, mat.m, mat.rot)
            c = c[R]
            if mat.sat != 1: g = c.mean(-1, keepdims=True); c = g + (c - g) * mat.sat
            col = t * np.maximum(c, .05) ** mat.k; bb = d[R] * mat.b; rr = np.clip(mat.r + r[R] * mat.rv, .04, 1)
        else:
            sh = s.z[R].shape; col = np.broadcast_to(t, sh + (3,)); bb = np.zeros(sh, np.float32); rr = np.full(sh, mat.r, np.float32)
        if mask is None: mask = np.ones(bb.shape, bool)
        s.c[R] = np.where(mask[..., None], col, s.c[R]); s.b[R] = np.where(mask, bb, s.b[R])
        s.r[R] = np.where(mask, rr, s.r[R]); s.m[R] = np.where(mask, mat.met, s.m[R])
        s.g[R] = np.where(mask, 0, s.g[R]); s.tx[R] = np.where(mask, 0, s.tx[R]); s.ty[R] = np.where(mask, 0, s.ty[R]); s.e[R] = np.where(mask, 0, s.e[R])
    def put(s, R, h, mat=None, mode='set', mask=None):
        """nastaví výšku h (pole) v oblasti; mode max = jen kde vystupuje"""
        h = np.broadcast_to(np.asarray(h, np.float32), s.z[R].shape)
        m = np.ones(h.shape, bool) if mask is None else np.broadcast_to(mask, h.shape).copy()
        if mode == 'max': m &= h > s.z[R]
        elif mode == 'add': h = s.z[R] + h
        s.z[R] = np.where(m, h, s.z[R])
        if mat is not None: s.paint(R, mat, m)
        return m
    def box(s, x0, x1, y0, y1, z, mat=None, bev=0.0, mode='set', bx=True, by=True):
        R, lx, ly = s.reg(x0, x1, y0, y1); w = x1 - x0; hh = y1 - y0
        h = np.full(np.broadcast(lx, ly).shape, z, np.float32)
        if bev > 0:
            d = np.full(h.shape, 9.0, np.float32)
            if bx: d = np.minimum(d, np.minimum(lx, w - lx))
            if by: d = np.minimum(d, np.minimum(ly, hh - ly))
            q = np.clip(1 - d / bev, 0, 1); h = h - bev * (1 - np.sqrt(np.maximum(1 - q * q, 0)))
        s.put(R, h, mat, mode); return R
    def prof(s, x0, x1, y0, pts, mat=None, mode='max', mitre=0.0):
        """vodorovná římsa: pts = [(dy, z)...] profil zdola nahoru"""
        p = np.array(pts, np.float32); R, lx, ly = s.reg(x0, x1, y0, y0 + p[-1, 0])
        h = np.interp(ly[:, 0], p[:, 0], p[:, 1]).astype(np.float32)[:, None]
        h = np.repeat(h, lx.size, 1)
        s.put(R, h, mat, mode); return R
    def profv(s, x0, y0, y1, pts, mat=None, mode='max'):
        """svislý profil: pts = [(dx, z)...]"""
        p = np.array(pts, np.float32); R, lx, ly = s.reg(x0, x0 + p[-1, 0], y0, y1)
        h = np.interp(lx[0], p[:, 0], p[:, 1]).astype(np.float32)[None]
        s.put(R, np.repeat(h, ly.size, 0), mat, mode); return R
    def sloup(s, xc, r, y0, y1, zc, mat, drazky=0, dr=0.006, vyduti=0.0):
        R, lx, ly = s.reg(xc - r, xc + r, y0, y1); u = (lx - r) / r
        if vyduti: u = u / (1 - vyduti * (ly / (y1 - y0)))
        ok = np.abs(u) < 1; h = np.sqrt(np.clip(1 - u * u, 0, 1)) * r
        if drazky:
            a = np.arcsin(np.clip(u, -1, 1)) / np.pi * drazky; h = h - dr * np.abs(np.sin(a * np.pi)) ** .5 * 1.0 + 0
        s.put(R, zc + np.broadcast_to(h, s.z[R].shape), mat, 'max', np.broadcast_to(ok, s.z[R].shape))
    def koule(s, xc, yc, r, z0, mat=None, k=1.0):
        R, lx, ly = s.reg(xc - r, xc + r, yc - r, yc + r); q = ((lx - r) / r) ** 2 + ((ly - r) / r) ** 2
        s.put(R, z0 + r * k * np.sqrt(np.clip(1 - q, 0, 1)), mat, 'max', q < 1)
    # -- zdivo
    def zdivo(s, mat, bw, bh, spara=.006, hl=.003, bond=.5, tvar=.06, barvar=.02, R=None, bev=0.0, hvar=0.0, sparat=None, rows=None):
        """kvádry/obklad: každý blok má vlastní výřez fotky a odstín"""
        nr = rows or max(1, round(s.H / bh)); nc = max(1, round(s.W / bw)); bh = s.H / nr; bw = s.W / nc
        c, d, r = s.det(mat.src, mat.m, mat.rot)
        Y = s.Y[:, None]; X = s.X[None]
        ri = np.floor(Y / bh).astype(int); sh = (ri * bond % 1.0)
        xx = X / bw + sh; ci = np.floor(xx).astype(int) % nc
        fx = (xx % 1) * bw; fy = np.broadcast_to(Y - ri * bh, fx.shape); ri = np.broadcast_to(ri, fx.shape)
        rg = s.rng; ox = rg.integers(0, N, (nr, nc)); oy = rg.integers(0, N, (nr, nc))
        iy = (np.arange(N)[:, None] + oy[ri, ci]) % N; ix = (np.arange(N)[None] + ox[ri, ci]) % N
        tv = 1 + rg.normal(0, tvar, (nr, nc, 1)) + rg.normal(0, barvar, (nr, nc, 3)); hv = rg.normal(0, 1, (nr, nc)) * hvar
        cc = c[iy, ix]
        if mat.sat != 1: g = cc.mean(-1, keepdims=True); cc = g + (cc - g) * mat.sat
        col = mat.t * np.maximum(cc, .05) ** mat.k * tv[ri, ci].astype(np.float32)
        e = np.minimum(np.minimum(fx, bw - fx), np.minimum(fy, bh - fy))
        ww = max(spara, .6 * max(s.px, s.py) * 1.0)
        joint = np.clip(1 - (e - ww / 2) / max(s.px, s.py), 0, 1).astype(np.float32) * min(1, spara / ww + .25)
        st = np.array(sparat if sparat is not None else mat.t * .55, np.float32)
        col = col * (1 - joint[..., None]) + st * joint[..., None]
        b = d[iy, ix] * mat.b * (1 - joint) - joint * hl + hv[ri, ci]
        if bev: q = np.clip(1 - e / bev, 0, 1); b = b - bev * .6 * q * q
        rr = np.clip(mat.r + r[iy, ix] * mat.rv, .04, 1) + joint * .1
        s.polozi(col, b, rr, mat.met, R)
        return ri, ci
    def polozi(s, col, b, rr, met=0, R=None, mask=None):
        R = R if R is not None else (slice(None), slice(None))
        m = np.ones(s.z[R].shape, bool) if mask is None else mask
        s.c[R] = np.where(m[..., None], col[R], s.c[R]); s.b[R] = np.where(m, b[R], s.b[R]); s.r[R] = np.where(m, np.minimum(rr[R], 1), s.r[R]); s.m[R] = np.where(m, met, s.m[R])
        s.g[R] = np.where(m, 0, s.g[R])
    def cihly(s, bank, tint, k=1.0, vazba='bezna', malta=(.30, .28, .25), course=.0677, L=.213, sp=.010, tvar=.0, sat=1.0, tmave=0.0, r=.85):
        """cihelná vazba; každá cihla je výřez skutečné cihly z fotografie"""
        A, B = banka(bank); nr = max(2, 2 * round(s.H / course / 2)); nc = round(s.W / L)
        if vazba == 'americka': nr = 6 * max(1, round(s.H / course / 6))
        bh = s.H / nr; bw = s.W / nc; Y = s.Y[:, None]; X = s.X[None]
        ri = np.broadcast_to(np.floor(Y / bh).astype(int), (N, N)); fy = (Y / bh) % 1
        rg = s.rng; hdr = np.zeros((N, N), bool); off = (ri % 2) * .5
        if vazba == 'americka':
            hdr = ri % 6 == 5; off = np.where(hdr, .25, off)
        xx = X / bw + off
        if vazba == 'vlamska':
            xx = X / bw + (ri % 2) * .5 * 1.0; u = xx % 1.5
            nc2 = max(1, round(s.W / (1.5 * L))); uu = (X / s.W * nc2 + (ri % 2) * .5); ci = np.floor(uu); f = (uu - ci) * 1.5
            hdr = f > 1; ci = (ci.astype(int) % nc2) * 2 + hdr; fx = np.where(hdr, (f - 1) * 2, f); wd = np.where(hdr, .5, 1) * s.W / nc2 / 1.5
        else:
            f = xx % 1; ci = np.floor(xx).astype(int) % nc
            ci = np.where(hdr, ci * 2 + (f > .5), ci * 2); fx = np.where(hdr, (f * 2) % 1, f); wd = np.where(hdr, bw / 2, bw)
        nn = (nr, int(ci.max()) + 1)
        mx = sp / wd / 2; my = sp / bh / 2
        ux = np.clip((fx - mx) / (1 - 2 * mx), 0, .999); uy = np.clip((fy - my) / (1 - 2 * my), 0, .999)
        ex = np.minimum(fx, 1 - fx) * wd; ey = np.minimum(fy, 1 - fy) * bh
        aa = max(s.px, s.py) * .7
        jit = rg.normal(0, .0009, nn)[ri, ci]
        jo = np.clip((sp / 2 + jit - np.minimum(ex, ey)) / aa + .5, 0, 1).astype(np.float32)
        ia = rg.integers(0, len(A[0]), nn)[ri, ci]; ib = rg.integers(0, len(B[0]), nn)[ri, ci]
        def bs(T, i): h, w = T.shape[1:3]; return T[i, (uy * h).astype(int), (ux * w).astype(int)]
        cc = np.where(hdr[..., None], bs(B[0], ib), bs(A[0], ia)); dd = np.where(hdr, bs(B[1], ib), bs(A[1], ia))
        if sat != 1: g = cc.mean(-1, keepdims=True); cc = g + (cc - g) * sat
        tv = 1 + rg.normal(0, tvar, nn + (1,)); 
        if tmave: tv = tv * np.where(rg.random(nn + (1,)) < tmave, rg.uniform(.45, .75, nn + (1,)), 1)
        col = np.array(tint, np.float32) * np.maximum(cc, .05) ** k * tv[ri, ci].astype(np.float32)
        mc, md, mr = s.det('Concrete023', 1.5)
        ml = np.array(malta, np.float32) * mc ** 1.0
        s.wall = (col * (1 - jo[..., None]) + ml * jo[..., None], (dd * .0018 + rg.normal(0, .0008, nn)[ri, ci]).astype(np.float32) * (1 - jo) - jo * .0055, np.clip(r + dd * .05, 0, 1) * (1 - jo) + .95 * jo)
        s.polozi(*s.wall); s.bh = bh; s.bwid = bw
    def zed(s, R, z, mode='set', mask=None):
        """vrátí do oblasti cihlu/zdivo podle s.wall a výšku z"""
        m = s.put(R, z, None, mode, mask); s.polozi(*s.wall, 0, R, m); s.e[R] = np.where(m, 0, s.e[R]); s.tx[R] = np.where(m, 0, s.tx[R])
    def stojate(s, bank, tint, x0, x1, y0, y1, z, k=1.0, L=.0677, klin=0.0, malta=(.3, .28, .25)):
        """překlad z cihel na výšku, klin = rozevření klenutého pásu"""
        A, _ = banka(bank); n = max(1, round((x1 - x0) / L)); R, lx, ly = s.reg(x0 - klin, x1 + klin, y0, y1)
        t = ly / (y1 - y0); w = (x1 - x0) + 2 * klin * t; u = (lx - klin + klin * t) / w * n; ok = (u > 0) & (u < n)
        i = np.clip(np.floor(u).astype(int), 0, n - 1); f = u % 1; T = A[0]; h, ww = T.shape[1:3]; ia = s.rng.integers(0, len(T), n)[i]
        jo = np.clip((.005 - np.minimum(f, 1 - f) * L) / (s.px * .7) + .5, 0, 1)[..., None]
        fy = np.clip(np.broadcast_to(t, u.shape), 0, .999)
        c = np.array(tint, np.float32) * np.maximum(T[ia, (np.clip(f, 0, .99) * h).astype(int), (fy * ww).astype(int)], .05) ** k
        c = c * (1 - jo) + np.array(malta, np.float32) * jo; s.put(R, z, None, 'set', ok)
        s.c[R] = np.where(ok[..., None], c, s.c[R]); s.b[R] = np.where(ok, -.006 * jo[..., 0], s.b[R]); s.r[R] = np.where(ok, .88, s.r[R]); s.g[R] = np.where(ok, 0, s.g[R])
    # -- sklo
    def sklo(s, x0, x1, y0, y1, z, tint=(.030, .040, .048), r=.05, tilt=.6, pil=.0, var=.1, mask=None, g=1.0):
        R, lx, ly = s.reg(x0, x1, y0, y1); q = np.radians
        m = np.ones(s.z[R].shape, bool) if mask is None else mask
        a = s.rng.uniform(0, 2 * np.pi); t = q(s.rng.uniform(.5, 1.5) * tilt); w = x1 - x0; h = y1 - y0
        p = q(pil * s.rng.uniform(-.6, 1.4))
        s.z[R] = np.where(m, z, s.z[R]); s.b[R] = np.where(m, 0, s.b[R])
        s.c[R] = np.where(m[..., None], np.array(tint, np.float32) * (1 + s.rng.normal(0, var)), s.c[R])
        s.r[R] = np.where(m, r, s.r[R]); s.m[R] = np.where(m, 0, s.m[R]); s.g[R] = np.where(m, g, s.g[R]); s.e[R] = np.where(m, 0, s.e[R])
        s.tx[R] = np.where(m, math.cos(a) * t + p * (2 * lx / w - 1), s.tx[R]); s.ty[R] = np.where(m, math.sin(a) * t + p * (2 * ly / h - 1), s.ty[R])
    def zaclona(s, x0, x1, y0, y1, druh, barva=None, f=None, a=.35):
        """zastínění za sklem (jen tam, kde je sklo): roleta, zaluzie, zaves, vitraz"""
        rg = s.rng; R, lx, ly = s.reg(x0, x1, y0, y1); G = s.g[R] > .9; w = x1 - x0; h = y1 - y0
        if druh is None or not G.any(): return
        pal = [(.30, .27, .21), (.26, .26, .245), (.22, .195, .155), (.33, .32, .29), (.17, .15, .12), (.12, .13, .14)]
        t = np.array(barva if barva is not None else pal[rg.integers(len(pal))], np.float32) * rg.uniform(.75, 1.05)
        f = f if f is not None else rg.choice([.22, .35, .5, .5, .65, 1.0]); up = (h - ly) / h
        if druh == 'roleta':
            m = np.broadcast_to(up < f, G.shape); sh = 1 + .05 * np.sin(lx / w * 5 + rg.uniform(0, 6)) + .0 * ly
            sh = sh * np.where((f - up) * h < .035, .72, 1)
        elif druh == 'zaluzie':
            m = np.broadcast_to(up < f, G.shape); p = .05; q = (ly % p) / p; sh = .62 + .5 * q + 0 * lx
            sh = sh * np.where((np.abs(lx - .2 * w) < .008) | (np.abs(lx - .8 * w) < .008), .8, 1)
        elif druh == 'zaves':
            k = rg.uniform(.14, .34); e = np.minimum(lx, w - lx) / w; wob = .012 * np.sin(ly * 3 + rg.uniform(0, 6))
            m = np.broadcast_to(e < k + wob + .05 * (up ** 2), G.shape); ph = rg.uniform(0, 6)
            sh = .82 + .2 * np.sin(lx * 58 + ph + .8 * np.sin(lx * 13)) + .06 * np.sin(lx * 120) + 0 * ly
        else:   # průsvitná záclona přes celé okno
            m = np.ones(G.shape, bool); ph = rg.uniform(0, 6); sh = .85 + .12 * np.sin(lx * 45 + ph + 1.1 * np.sin(lx * 11)) + 0 * ly; a = a + .2; t = t * .8
        m = m & G; s.c[R] = np.where(m[..., None], t * np.asarray(sh)[..., None], s.c[R]); s.g[R] = np.where(m, a, s.g[R])
    def nahodna(s, x0, x1, y0, y1, p=.5, druhy=('roleta', 'zaluzie', 'zaves', 'vitraz'), **k):
        if s.rng.random() < p: s.zaclona(x0, x1, y0, y1, str(s.rng.choice(druhy)), **k)
    def posuvne(s, x0, x1, y0, y1, zf, ram, sl=(1, 1), rad=(1, 1), w=.055, tint=(.030, .038, .044), p=.55, mt=.02, stred=.5, druhy=('roleta', 'zaluzie', 'zaves', 'vitraz'), otevr=.12, fr=.06, **k):
        """dvoukřídlé svisle posuvné okno. zf = líc rámu; sl/rad = počet sloupců/řad tabulek horního a dolního křídla"""
        s.box(x0, x1, y0, y1, zf, ram, .012)
        a, b, c, d = x0 + fr, x1 - fr, y0 + fr * .8, y1 - fr; ym = c + (d - c) * stred
        op = s.rng.uniform(.08, .45) * (ym - c) if s.rng.random() < otevr else 0
        for (lo, hi, z, n, m) in ((ym - w * .3, d, zf - .025, sl[0], rad[0]), (c, ym + w * .7, zf - .055, sl[1], rad[1])):
            if z < zf - .04:
                if op: s.sklo(a, b, c, c + op, zf - .14, (.010, .010, .011), .5, 0, 0); lo += op; hi += op * .0
            s.box(a, b, lo, hi, z, ram, .010)
            A, B, C, D = a + w, b - w, lo + w * (1.25 if z < zf - .04 else .8), hi - w * .8
            for i in range(n):
                for j in range(m):
                    px0 = A + (B - A) * i / n + (mt / 2 if i else 0); px1 = A + (B - A) * (i + 1) / n - (mt / 2 if i < n - 1 else 0)
                    py0 = C + (D - C) * j / m + (mt / 2 if j else 0); py1 = C + (D - C) * (j + 1) / m - (mt / 2 if j < m - 1 else 0)
                    s.sklo(px0, px1, py0, py1, z - .025, tint)
        s.nahodna(a, b, c, d, p, druhy, **k)
        return a, b, c, ym
    def okenko(s, x0, x1, y0, y1, zf, ram, w=.05, tint=(.030, .040, .046), n=1, m=1, mt=.03, dz=.03, tilt=.6, bev=.01):
        """pevné zasklení v rámu, n×m tabulek"""
        s.box(x0, x1, y0, y1, zf, ram, bev); A, B, C, D = x0 + w, x1 - w, y0 + w, y1 - w
        for i in range(n):
            for j in range(m):
                s.sklo(A + (B - A) * i / n + (mt / 2 if i else 0), A + (B - A) * (i + 1) / n - (mt / 2 if i < n - 1 else 0), C + (D - C) * j / m + (mt / 2 if j else 0), C + (D - C) * (j + 1) / m - (mt / 2 if j < m - 1 else 0), zf - dz, tint, tilt=tilt)
    def klima(s, xc, y, z, w=.62, h=.40, ven=.20, mat=None, a=None, b=None, dop=None):
        """okenní klimatizace; a,b = strany otvoru k zaplnění bočními panely"""
        rg = s.rng; mat = mat or M(np.array(((.42, .40, .35), (.50, .49, .46), (.33, .33, .32))[rg.integers(3)]), 'Metal055A', 1.1, .5, .55, 0, .0004)
        if a is not None: s.box(a, b, y, y + h, z, dop or M((.45, .44, .41), 'Plaster001', 1, .6, .7), .008)
        x0 = xc - w / 2; s.box(x0, x0 + w, y, y + h, z + ven, mat, .022)
        R, lx, ly = s.reg(x0 + .05, x0 + w - .05, y + .05, y + h - .05); ok = np.broadcast_to((ly % .036) < .02, s.z[R].shape)
        s.z[R] = np.where(ok, z + ven - .018, s.z[R]); s.c[R] = np.where(ok[..., None], s.c[R] * .38, s.c[R])
        s.box(x0 + w * .62, x0 + w * .64, y + .05, y + h - .05, z + ven - .002, mat)
        # rezavý výtok pod přístrojem
        k = rg.uniform(.25, .9); R, lx, ly = s.reg(x0, x0 + w, y - 1.3, y); q = np.exp(-((lx - w * rg.uniform(.2, .8)) / .06) ** 2) * np.exp(-(1.3 - ly) / .55) * k
        G = s.g[R] < .1; s.c[R] = np.where(G[..., None], s.c[R] * (1 - q[..., None] * np.array([.35, .5, .62], np.float32)), s.c[R])
    # -- nápis
    def text(s, x0, x1, y0, y1, txt, font, barva, e=0.0, dz=0.0, vypln=.8, r=.4, stred=True, arab=False):
        W = int(round((x1 - x0) * 400)); H = int(round((y1 - y0) * 400)); im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im)
        kw = dict(direction='rtl', language='ar') if arab else {}
        sz = int(H * vypln); f = ImageFont.truetype(font, sz); bb = d.textbbox((0, 0), txt, font=f, **kw)
        z = min(1, W * .92 / (bb[2] - bb[0]), H * vypln / (bb[3] - bb[1])); f = ImageFont.truetype(font, max(6, int(sz * z))); bb = d.textbbox((0, 0), txt, font=f, **kw)
        d.text(((W - bb[2] + bb[0]) / 2 - bb[0] if stred else -bb[0], (H - bb[3] + bb[1]) / 2 - bb[1]), txt, 255, font=f, **kw)
        R, lx, ly = s.reg(x0, x1, y0, y1); a = cv2.resize(np.asarray(im), (lx.size, ly.size), interpolation=cv2.INTER_AREA)[::-1].astype(np.float32) / 255
        A = a[..., None]; s.c[R] = s.c[R] * (1 - A) + np.array(barva, np.float32) * A; s.z[R] = s.z[R] + dz * (a > .4); s.e[R] = np.maximum(s.e[R] * (1 - a), a * e); s.r[R] = s.r[R] * (1 - a) + r * a
        s.g[R] = np.where(a > .4, 0, s.g[R])
    # -- zašpinění a uložení
    def pocasi(s, stek=.35, L=1.0, barva=(.55, .54, .52), spina=.25, tony=.05, rmax=None, sirka=.05, saze=(.62, .60, .58)):
        z = cv2.resize(s.z, (1024, 1024), interpolation=cv2.INTER_AREA)
        rmax = rmax or min(1.6, max(.25, 2.5 * (z.max() - z.min())))
        ao = zakryti(z, 2 * s.px, 2 * s.py, rmax)
        no = cv2.resize(np.clip(.5 + .45 * s.sum_(sirka, 3.5) + .25 * s.sum_(sirka * 4, 2.), 0, 1.3), (1024, 1024))
        st = stekani(z, no.astype(np.float32), 2 * s.py, L); st = cv2.GaussianBlur(st, (3, 3), .6)
        up = lambda a: cv2.resize(a, (N, N), interpolation=cv2.INTER_LINEAR)
        ng = (1 - np.clip(s.g * 3, 0, 1)) * (1 - s.e)
        w = (up(st) * stek * ng)[..., None]; s.c *= 1 - w * (1 - np.array(barva, np.float32))
        w = np.clip((1 - up(ao)) * 1.4, 0, 1) * spina * ng * np.clip(1 + .35 * s.sum_(.5), .3, 2); s.c *= 1 - w[..., None] * (1 - np.array(saze, np.float32))
        t = 1 + ng * tony * (.7 * s.sum_(1.6, 2.6) + .5 * s.sum_(.25, .9)); s.c *= t[..., None]
        s.r = np.clip(s.r + (up(st) * stek * .15) * ng, .04, 1)
        # sklo: stékající špína mění jen drsnost
        s.r = np.where(s.g > .3, s.r + .03 * np.clip(up(no), 0, 1), s.r)
        s.rmax = rmax
    def zatek(s, x0, x1, y, L=1.2, k=.3, barva=(.5, .49, .47)):
        """tmavé stékance pod hranou ve výšce y (parapet, spára)"""
        R, lx, ly = s.reg(x0, x1, y - 2.6 * L, y); w = x1 - x0; h = np.zeros_like(lx); rg = s.rng
        for _ in range(int(w * 5) + 2): h += rg.uniform(.1, 1) ** 2 * np.exp(-((lx - rg.uniform(0, w)) / rg.uniform(.012, .09)) ** 2)
        d = 2.6 * L - ly; l = L * (.35 + .65 * np.clip(h, 0, 1)); q = np.clip(h, 0, 1.1) * np.exp(-(d / l) ** 1.3) * np.clip(np.minimum(lx, w - lx) / .05, 0, 1) * k * (s.g[R] < .1) * (s.z[R] > -.06)
        s.c[R] = s.c[R] * (1 - q[..., None] * (1 - np.array(barva, np.float32)))
    def hotovo(s, depth=None, slope=2.6, aomin=.06):
        z = s.z + s.b; zm = float(z.max()); depth = depth or round(float(zm - z.min()) + .004, 2)
        dx = (np.roll(z, -1, 1) - np.roll(z, 1, 1)) / (2 * s.px); dy = (np.roll(z, -1, 0) - np.roll(z, 1, 0)) / (2 * s.py)
        l = np.hypot(dx, dy); q = np.where(l > slope, slope / np.maximum(l, 1e-6), 1); dx = dx * q; dy = dy * q
        n = np.dstack([-dx + s.tx, -dy + s.ty, np.ones_like(dx)]); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        ar = lambda a: cv2.resize(a.astype(np.float32), (1024, 1024), interpolation=cv2.INTER_AREA)
        n = ar(n); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        zz = ar(z); ao = zakryti(ar(s.z), 2 * s.px, 2 * s.py, s.rmax)
        ao2 = zakryti(zz, 2 * s.px, 2 * s.py, .05); ao = np.clip(ao * (.5 + .5 * ao2), aomin, 1)
        d = {'a': np.dstack([srgb(ar(s.c)), ar(s.g)]), 'n': np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, np.clip(1 + (zz - zm) / depth, 0, 1)]),
             'm': np.dstack([ar(s.r), ar(s.m), ao, ar(s.e)])}
        s.depth = depth; os.makedirs(VEN, exist_ok=True)
        for k, v in d.items(): uloz(f'{VEN}/fas_{s.id:02d}_{k}.webp', np.clip(v[::-1], 0, 1), {'a': 91, 'n': 0, 'm': 0}[k])
        json.dump({'id': s.id, 'name': s.name, 'bays': s.bays, 'floors': s.floors, 'bay_m': s.bw, 'floor_m': s.fh, 'depth': depth, 'zero': round(float(np.clip(1 - zm / depth, 0, 1)), 3)}, open(f'{PRACE}/meta_{s.id:02d}.json', 'w'))
        g = s.g > .9; w = s.g < .1
        print(f'{s.id:02d} {s.name} hloubka {depth} sklo {s.g.mean():.2f} stena', s.c[w].mean(0).round(3), 'sklo', s.c[g].mean(0).round(3) if g.any() else '-', flush=True)

def uloz(p, v, q):
    v = (v * 255 + .5).astype(np.uint8)
    if q == 0:   # normály, výška a masky bezeztrátově: ztrátový WebP půlí barevné kanály a rozbíjí sklon skel (1 krok = 0,45°)
        if v.shape[-1] == 4: v = np.dstack([v[..., 0] // 3 * 3, v[..., 1] // 4 * 4, v[..., 2] // 3 * 3, v[..., 3]])
        Image.fromarray(v, 'RGBA' if v.shape[-1] == 4 else 'RGB').save(p, lossless=True, quality=60, method=4, exact=True); return
    if v.shape[-1] == 4: Image.fromarray(v, 'RGBA').save(p, quality=q, method=5, exact=True, alpha_quality=95)
    else: Image.fromarray(v, 'RGB').save(p, quality=q, method=5)

_b = {}
def banka(name):
    """vystřihne z fotografie zdi jednotlivé cihly: (podélné, hlavy) -> (barva/průměr, výška)"""
    if name in _b: return _b[name]
    c = zdroj(name); d = zdroj(name, 'Displacement')
    dd = (cv2.GaussianBlur(d, (0, 0), 1.5) * 255).astype(np.uint8)
    loc = cv2.resize(cv2.GaussianBlur(cv2.resize(d, None, fx=.125, fy=.125, interpolation=cv2.INTER_AREA), (0, 0), 5), (d.shape[1], d.shape[0])); t = ((cv2.GaussianBlur(d, (0, 0), 1.2) > loc * 1.0) * 255).astype(np.uint8)
    t = cv2.erode(t, np.ones((3, 3), np.uint8), iterations=2)
    n, lab, st, _ = cv2.connectedComponentsWithStats(t); H, W = d.shape; hs = np.median([q[3] for q in st[1:] if q[4] > 300]); A = []; B = []
    for x, y, w, h, a in st[1:]:
        if h < .75 * hs or h > 1.3 * hs or a < .72 * w * h or x < 2 or y < 2 or x + w > W - 2 or y + h > H - 2: continue
        asp = w / h
        if asp < 1: continue
        p = 2; C = c[y + p:y + h - p, x + p:x + w - p]; D = d[y + p:y + h - p, x + p:x + w - p]
        if asp > 2.2: A.append((cv2.resize(C, (48, 14), interpolation=cv2.INTER_AREA)[::-1], cv2.resize(D, (48, 14), interpolation=cv2.INTER_AREA)[::-1]))
        elif asp < 2.0: B.append((cv2.resize(C, (24, 14), interpolation=cv2.INTER_AREA)[::-1], cv2.resize(D, (24, 14), interpolation=cv2.INTER_AREA)[::-1]))
    if len(B) < 8: B = B + [(a[:, 12:36], b[:, 12:36]) for a, b in A]
    if len(A) < 8: A = A + [(np.tile(a, (1, 2, 1)), np.tile(b, (1, 2))) for a, b in B]
    mb = np.median(np.stack([a.mean((0, 1)) for a, _ in A]), 0)
    cist = lambda L: [q for q in L if ((q[0] / mb)[..., 2] > 1.9).mean() < .02] or L
    A, B = cist(A), cist(B)
    f = lambda L: (np.stack([a for a, _ in L]), np.stack([b for _, b in L]))
    A, B = f(A), f(B); m = A[0].mean((0, 1, 2)); q = lambda T: (np.clip(T[0] / m, .1, 3), (T[1] - T[1].mean()) / (T[1].std() * 2))
    _b[name] = (q(A), q(B)); return _b[name]

# ================================================================== styly
def ornament_rozeta(s, xc, yc, r, z, v=.03, n=8, mat=None):
    R, lx, ly = s.reg(xc - r, xc + r, yc - r, yc + r); u = (lx - r) / r; w = (ly - r) / r; q = np.hypot(u, w); a = np.arctan2(w, u)
    pet = np.abs(np.cos(a * n / 2)) ** .6 * np.sin(np.clip(q / .95, 0, 1) * np.pi).clip(0) ** .7
    vnitr = np.sqrt(np.clip(1 - (q / .24) ** 2, 0, 1)); h = np.maximum(pet * (q > .2), vnitr) * v + v * .35 * (np.abs(q - .97) < .06)
    s.put(R, z + h, mat, 'max', q < 1.02)
def ornament_list(s, x0, x1, y0, y1, z, v=.03, per=.3, mat=None):
    """úponek: vlnovka se stočenými listy"""
    R, lx, ly = s.reg(x0, x1, y0, y1); w = x1 - x0; H = y1 - y0; n = max(1, round(w / per)); u = lx / w * n; t = ly / H * 2 - 1
    st = .45 * np.sin(u * 2 * np.pi); a = np.exp(-((t - st) / .16) ** 2)
    f = (u * 2) % 1; sg = np.where((u * 2).astype(int) % 2 == 0, -1, 1); cx = .5; cy = sg * .12
    q = np.hypot((f - cx) * 1.5, t - cy * 1.0); an = np.arctan2(t - cy, (f - cx) * 1.5)
    sp = (np.cos(6 * q * np.pi - an * sg) * .5 + .5) * (q < .62) * np.clip(1.25 - q * 1.4, 0, 1)
    s.put(R, z + np.maximum(a * .8, sp) * v, mat, 'max')
def vejcovec(s, x0, x1, y0, y1, z, v=.03, per=.12, mat=None):
    R, lx, ly = s.reg(x0, x1, y0, y1); w = x1 - x0; H = y1 - y0; n = max(1, round(w / per)); u = (lx / w * n) % 1 - .5; t = ly / H - .45
    q = (u / .30) ** 2 + (t / .45) ** 2; e = np.sqrt(np.clip(1 - q, 0, 1)); d = np.clip(1 - np.abs(np.abs(u) - .47) / .06, 0, 1) * (t > -.4)
    s.put(R, z + np.maximum(e, d * .7) * v, mat, 'max')
def zuborez(s, x0, x1, y0, y1, z, mat, per=.14, k=.6):
    n = max(1, round((x1 - x0) / per)); p = (x1 - x0) / n
    for i in range(n): s.box(x0 + p * (i + (1 - k) / 2), x0 + p * (i + (1 + k) / 2), y0, y1, z, mat, .006, 'max')

HLINIK = lambda t=(.55, .56, .57), r=.38, met=.6: M(t, 'Metal009', .9, .5, r, met, .0001, .12, rot=True)
KOV = lambda t, r=.45, met=.3: M(t, 'Metal046B', 1.3, .25, r, met, .0002, .1)

def pas_skla(s, x0, x1, y0, y1, z, tint, **k):
    s.sklo(x0, x1, y0, y1, z, tint, **k)

def s00(s):   # hladká modrá stěna
    ram = HLINIK((.20, .22, .24), .35, .7); tm = KOV((.03, .032, .035), .5, .2)
    s.box(0, s.W, 0, s.H, -.10, tm)
    G = (.028, .058, .092)
    for j in range(s.floors):
        y = j * s.fh; zavr = s.rng.random() < .3
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .022, x + s.bw - .022
            # parapetní sklo: smaltované, před stropem
            s.sklo(a, b, y - .42, y + .30, -.035, (.020, .036, .055), r=.09, tilt=.35, g=0.0); R, _, _ = s.reg(a, b, y - .42, y + .30)
            s.c[R] *= s.det('Metal046B', 1.6)[0][R] ** .25
            s.sklo(a, b, y + .335, y + s.fh - .455, -.035, G, tilt=.7, var=.12)
            if s.rng.random() < (.55 if zavr else .16): s.zaclona(a, b, y + .335, y + s.fh - .455, 'roleta', (.19, .215, .235), f=(.35 if zavr else None))
            s.box(x, x + s.bw, y + .30, y + .335, -.022, ram, .008); s.box(x, x + s.bw, y + s.fh - .455, y + s.fh - .42, -.022, ram, .008)
        s.box(0, s.W, y - .064, y - .056, -.05, tm)
    for i in range(s.bays):
        x = i * s.bw; s.box(x - .03, x + .03, 0, s.H, 0, ram, .014, by=False)
        for j in range(s.floors): s.box(x - .03, x + .03, j * s.fh + .31, j * s.fh + .322, -.012, tm)
    s.pocasi(.18, .5, spina=.15, tony=.03, rmax=.4); s.hotovo(.12)

def s01(s):   # Seagram
    br = M((.050, .036, .024), 'Metal046B', 1.2, .5, .42, .55, .0003, .15); brl = M((.075, .052, .032), 'Metal046B', 1.0, .5, .36, .6, .0002, .15)
    s.box(0, s.W, 0, s.H, -.17, br); G = (.030, .023, .016)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .05, x + s.bw - .05
            s.box(a, b, y - .50, y + .22, -.165, M(br.t * s.rng.uniform(.8, 1.25), 'Metal046B', 1.2, .6, .45, .5, .0004), .01)
            s.box(a + .1, b - .1, y - .40, y + .12, -.158, None, .008, 'max')
            s.okenko(a, b, y + .22, y + s.fh - .50, -.145, brl, .035, G, dz=.03, tilt=.4)
            f = s.rng.choice([0, 0, .5, .5, 1.0, .0]); 
            if f: s.zaclona(a, b, y + .22, y + s.fh - .5, 'zaluzie', (.27, .22, .155), f=f)
        s.box(0, s.W, y + .19, y + .235, -.125, brl, .01); s.box(0, s.W, y - .53, y - .49, -.125, brl, .01)
    for i in range(s.bays):
        x = i * s.bw
        s.profv(x - .10, 0, s.H, [(0, -.14), (.045, -.14), (.046, -.05), (.05, -.006), (.056, 0), (.144, 0), (.15, -.006), (.154, -.05), (.155, -.14), (.2, -.14)], brl)
        for j in range(s.floors): s.box(x - .05, x + .05, j * s.fh + .2, j * s.fh + .206, -.006, br)
    s.pocasi(.3, .8, (.7, .78, .72), .3, .10, rmax=.45); s.hotovo(.20)

def s02(s):   # pásová okna
    al = M((.52, .53, .53), 'Metal055A', 2.2, .7, .42, .35, .0003); tm = KOV((.045, .047, .05), .4, .5); al2 = HLINIK((.40, .41, .42))
    s.box(0, s.W, 0, s.H, -.05, al)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; m = al.tint(*(s.rng.uniform(.94, 1.05) * np.ones(3)))
            s.box(x + .006, x + s.bw - .006, y - .78, y + .86, 0, m, .014)
            s.box(x + .006, x + s.bw - .006, y - .78, y - .62, -.012, m, .01); 
            for k in range(3): s.box(x + .1, x + s.bw - .1, y - .36 + k * .36, y - .325 + k * .36, -.005, m, .012)
            s.box(x - .006, x + .006, y - .78, y + .86, -.05, tm)
        s.box(0, s.W, y + .86, y + .92, .035, al2, .012); s.box(0, s.W, y + .92, y + s.fh - .78, -.19, tm)
        dr = s.rng.random()
        for i in range(s.bays):
            x = i * s.bw; s.okenko(x + .02, x + s.bw - .02, y + .92, y + s.fh - .78, -.12, tm, .045, (.024, .034, .040), tilt=.4)
            if s.rng.random() < .25 + .5 * dr: s.zaclona(x, x + s.bw, y + .92, y + s.fh - .78, 'zaluzie' if j % 2 else 'roleta', (.27, .265, .24))
        s.box(0, s.W, y + s.fh - .81, y + s.fh - .78, -.02, al2, .01)
    s.pocasi(.42, .7, (.55, .53, .50), .3, .05); s.hotovo(.24)

def s03(s):   # Lever House
    oc = HLINIK((.50, .52, .52), .28, .85); G = (.020, .050, .048)
    s.box(0, s.W, 0, s.H, -.06, KOV((.03, .04, .04)))
    for j in range(s.floors):
        y = j * s.fh; dr = s.rng.random()
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .02, x + s.bw - .02
            for y0, y1 in ((y - .72, y + .10), (y + .10, y + .92)):
                t = np.array((.026, .074, .068)) * s.rng.uniform(.85, 1.15)
                s.sklo(a, b, y0 + .012, y1 - .012, -.040, t, r=.12, tilt=.3, g=0.0); R, _, _ = s.reg(a, b, y0, y1); s.c[R] *= s.det('Metal046B', 1.4)[0][R] ** .3
            s.sklo(a, b, y + .94, y + s.fh - .74, -.040, G, tilt=.7)
            if s.rng.random() < .25 + .45 * dr: s.zaclona(a, b, y + .94, y + s.fh - .74, 'zaluzie', (.20, .26, .22))
        for q, w in ((-.72, .025), (.10, .014), (.92, .03)): s.box(0, s.W, y + q - w, y + q + w, -.015, oc, .01)
    for i in range(s.bays): x = i * s.bw; s.box(x - .024, x + .024, 0, s.H, 0, oc, .012, by=False)
    s.pocasi(.25, .6, (.6, .62, .58), .2, .05, rmax=.4); s.hotovo(.10)

def s04(s):   # husté piloty
    al = M((.47, .475, .47), 'Metal055A', 2.4, .8, .40, .45, .0004); sp = M((.30, .31, .32), 'Metal055A', 1.8, .7, .45, .5, .0003); tm = KOV((.035, .037, .04), .4, .5)
    s.box(0, s.W, 0, s.H, -.34, tm); n = 3 * s.bays; p = s.W / n
    for j in range(s.floors):
        y = j * s.fh
        for i in range(n):
            x = i * p + .26; b = i * p + p - .26 + .0
            s.okenko(x - .02, b + .02, y + .78, y + s.fh - .52, -.31, tm, .03, (.022, .026, .030), tilt=.3)
            s.nahodna(x, b, y + .78, y + s.fh - .52, .38, ('zaluzie', 'roleta'))
            s.box(x - .02, b + .02, y - .52, y + .78, -.27, sp.tint(*(np.ones(3) * s.rng.uniform(.9, 1.1))), .012); s.box(x - .02, b + .02, y - .004, y + .004, -.285, tm)
    for i in range(n):
        x = i * p; w = .235
        for j in range(s.floors):
            y = j * s.fh; m = al.tint(*(np.ones(3) * s.rng.uniform(.93, 1.06)))
            q = [(0, -.32), (.004, -.14), (.03, -.075), (.075, -.02), (.12, 0), (2 * w - .12, 0), (2 * w - .075, -.02), (2 * w - .03, -.075), (2 * w - .004, -.14), (2 * w, -.32)]
            s.profv(x - w, y + .006, y + s.fh - .006, q, m); s.profv(x - w, y - .006, y + .006, [(a, max(b - .012, -.33)) for a, b in q], tm)
    s.pocasi(.35, 1.2, (.6, .59, .57), .4, .05, rmax=.8); s.hotovo(.36)

def s05(s):   # vápenec, art deco
    va = M((.47, .425, .345), 'Concrete048', 2.0, .75, .78, 0, .0012, .1, sat=.6); kov = M((.055, .053, .050), 'Metal046B', 1.0, .6, .42, .45, .0004); ner = HLINIK((.50, .50, .49), .28, .9)
    ok = M((.085, .035, .028), 'Metal046B', .8, .4, .5, .1)
    s.zdivo(va, 1.4, .95, .006, .003, tvar=.05, barvar=.012, bev=.006); s.wall = (s.c.copy(), s.b.copy(), s.r.copy())
    s.zed(*[s.reg(0, s.W, 0, s.H)[0]], 0)
    for i in range(s.bays):
        x = i * s.bw; a, b = x + .575, x + s.bw - .575
        R, lx, ly = s.reg(a - .10, b + .10, 0, s.H); s.zed(R, -.07); s.z[R] = -.07
        R, lx, ly = s.reg(a, b, 0, s.H); s.put(R, -.24, kov)
        for j in range(s.floors):
            y = j * s.fh; y0, y1 = y + .92, y + s.fh - .62
            # parapet z litého hliníku: kanelury a krokve
            s.box(a, b, y - .62, y + .92, -.20, kov.tint(*(np.ones(3) * s.rng.uniform(.85, 1.2))), .015)
            R, lx, ly = s.reg(a + .14, b - .14, y - .46, y + .70); w = b - a - .28; u = np.abs(lx / w * 2 - 1); t = ly / 1.16
            f = np.abs(np.sin((t * 5 - u * 1.6) * np.pi)) ** .7 * (u > .30) * (t > .12) * (t < .9); k = (np.cos(lx / .062 * 2 * np.pi) * .5 + .5) * (u <= .26)
            s.put(R, -.195 + .032 * np.maximum(f, k * 1.2), None, 'max')
            s.box(a + .14, b - .14, y - .52, y - .47, -.155, None, .015, 'max'); s.box(a + .14, b - .14, y + .70, y + .76, -.150, None, .015, 'max')
            s.box(a, b, y + .82, y + .92, -.12, kov, .015)
            s.posuvne(a + .05, b - .05, y0, y1, -.17, ok, (1, 1), (1, 1), .05, (.026, .030, .034), .5, druhy=('roleta', 'zaluzie', 'roleta'), fr=.05)
        for q in (a, b): s.profv(q - .045, 0, s.H, [(0, -.12), (.012, -.05), (.03, -.035), (.06, -.035), (.078, -.05), (.09, -.12)], ner)
        # svislá drážka v pilíři
        for q in (x - .12, x + .12): s.box(q - .02, q + .02, 0, s.H, -.025, None)
    s.pocasi(.45, 1.3, (.52, .50, .47), .42, .07, rmax=.9)
    for j in range(s.floors):
        for i in range(s.bays): s.zatek(i * s.bw - .55, i * s.bw + .55, j * s.fh + .95 * s.rng.integers(0, 3), .9, .30, (.45, .43, .40))
    s.hotovo(.28)

def s06(s):   # terakota
    te = M((.60, .55, .44), 'Plaster007', 2.2, .45, .34, 0, .0006, .12, sat=.55); ok = M((.12, .14, .11), 'Metal046B', .8, .3, .5)
    s.zdivo(te, .60, .325, .005, .0025, tvar=.045, barvar=.02, bev=.006, sparat=(.36, .32, .25)); w = s.wall = (s.c.copy(), s.b.copy(), s.r.copy()); A = s.reg(0, s.W, 0, s.H)[0]; s.zed(A, -.10)
    bz = te
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .42, x + s.bw - .42; m = (a + b) / 2
            y0, y1 = y + .95, y + s.fh - .55
            for c, d in ((a, m - .11), (m + .11, b)):
                R, _, _ = s.reg(c - .09, d + .09, y0 - .02, y1 + .09); s.zed(R, -.14)
                R, _, _ = s.reg(c - .045, d + .045, y0, y1 + .045); s.zed(R, -.20)
                s.posuvne(c, d, y0, y1, -.30, ok, (1, 1), (1, 1), .05, p=.55)
                # segmentový nadpražní list
                R, lx, ly = s.reg(c, d, y1 - .16, y1); u = (lx / (d - c) * 2 - 1); s.zed(R, -.20, mask=np.broadcast_to(ly > .16 - .15 * u ** 2, s.z[R].shape))
            # středový sloupek
            s.sloup(m, .055, y0, y1, -.15, bz, drazky=0); s.box(m - .085, m + .085, y0, y0 + .12, -.10, bz, .02, 'max'); s.box(m - .09, m + .09, y1 - .14, y1 + .02, -.085, bz, .03, 'max')
            # parapetní pole s ornamentem
            s.prof(a - .12, b + .12, y + .80, [(0, -.10), (.03, -.05), (.06, -.02), (.12, -.01), (.15, -.04)], bz)
            for c, d in ((a, m - .06), (m + .06, b)):
                s.box(c, d, y - .02, y + .74, -.135, bz, .03); s.box(c + .06, d - .06, y + .04, y + .68, -.12, None, .02, 'max')
                R, lx, ly = s.reg(c + .10, d - .10, y + .08, y + .64); s.put(R, -.155, None)
                q = (c + d) / 2; ornament_rozeta(s, q, y + .36, .22, -.155, .06, 8); ornament_list(s, c + .10, q - .21, y + .16, y + .56, -.155, .045, .24); ornament_list(s, q + .21, d - .10, y + .16, y + .56, -.155, .045, .24)
        # patrová římsa
        yy = y + s.fh - .42
        s.prof(0, s.W, yy, [(0, -.10), (.02, -.075), (.05, -.07), (.06, -.05), (.14, -.045), (.16, -.02), (.20, .005), (.27, .015), (.30, -.01), (.32, -.10)], bz)
        vejcovec(s, 0, s.W, yy + .055, yy + .145, -.055, .035, .11); 
        for i in range(s.bays):      # pilastr s kanelurou a hlavicí
            x = i * s.bw
            s.profv(x - .27, y + .86, yy, [(0, -.10), (.01, -.05), (.04, -.035), (.075, -.06), (.095, -.06), (.11, -.03)] + [(.11 + .32 * t, -.03 - .022 * abs(math.sin(t * 4 * math.pi)) ** .6) for t in np.linspace(0, 1, 41)[1:]] + [(.445, -.06), (.465, -.06), (.50, -.035), (.53, -.05), (.54, -.10)], None)
            s.box(x - .29, x + .29, yy - .34, yy, -.03, None, .03, 'max'); ornament_rozeta(s, x, yy - .17, .15, -.03, .04, 6); vejcovec(s, x - .27, x + .27, yy - .42, yy - .34, -.05, .03, .09)
            s.box(x - .30, x + .30, y - .10, y + .86, -.05, None, .02, 'max'); s.box(x - .22, x + .22, y + .02, y + .72, -.065, None, .02)
            ornament_rozeta(s, x, y + .37, .17, -.065, .04, 10)
    s.pocasi(.45, .9, (.50, .48, .44), .55, .06, rmax=.8); s.hotovo(.34)

def cihla_okno(s, a, b, y0, y1, dz, ram, kam, prek=.24, par=.10, presah=.08, sl=(1, 1), rad=(1, 1), klima=.25, prekl='kamen', bank='Bricks101', tint=(.2, .08, .05), p=.55, zf=None, **k):
    """okno v cihelné zdi s kamenným překladem a parapetem"""
    R, _, _ = s.reg(a, b, y0, y1); s.put(R, -dz, kam)
    zf = zf if zf is not None else -dz + .06
    r = s.posuvne(a, b, y0, y1, zf, ram, sl, rad, p=p, **k)
    if prekl == 'kamen': s.box(a - presah * 1.6, b + presah * 1.6, y1, y1 + prek, .018, kam.tint(*(np.ones(3) * s.rng.uniform(.92, 1.06))), .012)
    elif prekl == 'cihla': s.stojate(bank, tint, a - .02, b + .02, y1, y1 + prek, .004, klin=.05 * 0)
    # parapet: šikmý vršek
    s.box(a - presah, b + presah, y0 - par, y0, .05, kam.tint(*(np.ones(3) * s.rng.uniform(.92, 1.06))), .014)
    R, lx, ly = s.reg(a, b, y0, y0 + .05); s.put(R, .04 - ly * 2.5, kam, 'max')
    if s.rng.random() < klima: s.klima((a + b) / 2 + s.rng.uniform(-.05, .05), y0 + .05, zf - .03, min(.66, (b - a) * .72), .40, dz + .13, a=r[0], b=r[1])
    return r

def s07(s):   # červená cihla
    T = (.165, .060, .040); s.cihly('Bricks101', T, .75, 'americka', (.27, .23, .19), tvar=.07, tmave=.05)
    kam = M((.40, .34, .27), 'Concrete048', 1.6, .6, .8, 0, .001, sat=.7); s.zed(s.reg(0, s.W, 0, s.H)[0], 0)
    for j in range(s.floors):
        y = j * s.fh; 
        for i in range(s.bays):
            x = i * s.bw + s.bw / 2; w = .52
            ram = M([(.52, .50, .45), (.52, .50, .45), (.10, .12, .10), (.55, .55, .54)][s.rng.integers(4)], 'Plaster001', .8, .5, .55, 0, .0003)
            cihla_okno(s, x - w, x + w, y + .82, y + .82 + 1.78, .20, ram, kam, .26, .11, sl=(2, 2), rad=(1, 1), klima=.38, druhy=('roleta', 'zaluzie', 'zaves', 'vitraz', 'roleta'))
    s.pocasi(.50, 1.1, (.42, .40, .38), .35, .10, rmax=.8); s.hotovo()

def s08(s):   # brownstone
    T = (.155, .088, .058); br = M(T, 'Concrete012', 2.0, .75, .85, 0, .0022, .1, sat=.4)
    s.zdivo(br, 1.1, .425, .004, .003, tvar=.035, barvar=.01, bev=.0); s.wall = (s.c.copy(), s.b.copy(), s.r.copy()); s.zed(s.reg(0, s.W, 0, s.H)[0], -.02)
    brs = br.tint(1.08, 1.08, 1.08)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw + s.bw / 2; w = .50; a, b = x - w, x + w; y0, y1 = y + .62, y + .62 + 2.02
            ram = M([(.030, .028, .026), (.06, .035, .025), (.42, .40, .35)][s.rng.integers(3)], 'Metal046B', .8, .3, .45)
            # šambrána s uchy
            s.box(a - .21, b + .21, y0 - .05, y1 + .20, .045, brs, .012); s.box(a - .165, b + .165, y0 - .05, y1 + .155, .075, None, .02, 'max'); s.box(a - .09, b + .09, y0 - .05, y1 + .08, .045, None, .02); 
            R, _, _ = s.reg(a, b, y0, y1); s.put(R, -.24, brs); r = s.posuvne(a, b, y0, y1, -.17, ram, (1, 1), (1, 1), .055, p=.6, druhy=('roleta', 'zaves', 'vitraz', 'zaluzie'))
            # parapet na konzolkách
            s.prof(a - .24, b + .24, y0 - .19, [(0, .02), (.03, .07), (.06, .10), (.07, .13), (.15, .135), (.17, .11), (.19, -.0)], brs); s.box(a, b, y0 - .02, y0 + .02, .05, brs, .01)
            for q in (a - .13, b + .13): s.box(q - .06, q + .06, y0 - .40, y0 - .17, .075, brs, .025, 'max')
            # nadokenní římsa na konzolách
            yh = y1 + .22; s.box(a - .21, b + .21, y1 + .06, yh + .02, .05, brs, .01, 'max'); ornament_list(s, a + .02, b - .02, y1 + .085, yh - .0, .05, .025, .25)
            s.prof(a - .34, b + .34, yh, [(0, .05), (.02, .09), (.05, .10), (.07, .14), (.10, .17), (.13, .20), (.18, .205), (.20, .18), (.23, .02)], brs)
            for q in (a - .17, b + .17):
                R, lx, ly = s.reg(q - .065, q + .065, y1 - .18, yh + .02); t = ly / .42; s.put(R, .06 + .12 * t ** 1.8 + .012 * np.cos(lx / .13 * 4 * np.pi) + 0, brs, 'max')
        s.prof(0, s.W, y - .06, [(0, -.02), (.02, .02), (.06, .025), (.08, .045), (.12, .05), (.14, -.02)], brs)
    s.pocasi(.45, .9, (.50, .48, .46), .5, .10, rmax=.8, saze=(.55, .53, .52)); s.hotovo()

def s09(s):   # poválečný dům, bílá glazovaná cihla
    T = (.56, .535, .475); s.cihly('Bricks082A', T, .38, 'bezna', (.36, .34, .30), course=.0677, sat=.35, tvar=.045, r=.42)
    s.zed(s.reg(0, s.W, 0, s.H)[0], 0); al = M((.42, .43, .43), 'Metal055A', 1.2, .5, .4, .45); kam = M((.44, .42, .37), 'Concrete048', 1.6, .6, .8, sat=.5); vetr = M((.36, .35, .32), 'Metal055A', 1, .6, .5, .3)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .52, x + s.bw - .52; y0, y1 = y + .92, y + .92 + 1.52
            R, _, _ = s.reg(a, b, y0, y1); s.put(R, -.16, kam); w = b - a; d = s.rng.choice(['roleta', 'zaluzie', 'zaves', 'vitraz']); p = .75
            s.okenko(a + w * .27, b - w * .27, y0, y1, -.11, al, .045, dz=.03)
            s.nahodna(a + w * .27, b - w * .27, y0, y1, .5, (d,))
            for c, e in ((a, a + w * .27), (b - w * .27, b)): s.posuvne(c, e, y0, y1, -.10, al, (1, 1), (1, 1), .035, p=.5, druhy=(d,), fr=.03, otevr=.15)
            s.box(a - .06, b + .06, y0 - .075, y0, .035, kam, .012); s.box(a, b, y1, y1 + .012, .006, KOV((.10, .09, .08)))
            if s.rng.random() < .75:       # prostup klimatizace pod oknem
                c = (a + b) / 2 + s.rng.choice([-.35, 0, .35]); s.box(c - .36, c + .36, y0 - .60, y0 - .17, .045, vetr.tint(*(np.ones(3) * s.rng.uniform(.65, 1.15))), .012); R, lx, ly = s.reg(c - .32, c + .32, y0 - .56, y0 - .21); q = np.broadcast_to(ly % .035 < .02, s.z[R].shape); s.z[R] = np.where(q, .028, s.z[R]); s.c[R] = np.where(q[..., None], s.c[R] * .4, s.c[R])
            elif s.rng.random() < .5: s.klima(a + w * .135, y0 + .03, -.12, .42, .36, .28)
        s.box(0, s.W, y - .012, y + .008, -.008, KOV((.16, .15, .13), .8, 0))     # dilatační spára
    s.pocasi(.55, .95, (.52, .49, .43), .25, .05, rmax=.7); s.hotovo()

def s10(s):   # okrová cihla
    T = (.345, .235, .125); s.cihly('Bricks105', T, .8, 'vlamska', (.36, .32, .25), tvar=.05, sat=.8); s.zed(s.reg(0, s.W, 0, s.H)[0], 0)
    kam = M((.47, .43, .35), 'Concrete048', 1.6, .7, .8, 0, .001, sat=.6); ram = M((.055, .07, .058), 'Metal046B', .8, .3, .5); ram2 = M((.42, .41, .37), 'Plaster001', .8, .5, .55)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; m = x + s.bw / 2; y0, y1 = y + .80, y + .80 + 1.68; ra = ram if s.rng.random() < .8 else ram2
            for c, d in ((m - 1.0, m - .09), (m + .09, m + 1.0)):
                R, _, _ = s.reg(c, d, y0, y1); s.put(R, -.20, kam); r = s.posuvne(c, d, y0, y1, -.14, ra, (3, 1), (2, 1), .045, p=.6, mt=.022, stred=.5)
                if s.rng.random() < .26: s.klima((c + d) / 2, y0 + .05, -.17, .6, .38, .32, a=r[0], b=r[1])
            s.zed(s.reg(m - .09, m + .09, y0, y1)[0], -.05); 
            s.box(m - 1.10, m + 1.10, y0 - .10, y0, .055, kam, .014)
            s.stojate('Bricks105', T, m - 1.02, m + 1.02, y1, y1 + .215, .006, .8)
            s.box(m - .13, m + .13, y1 - .02, y1 + .30, .035, kam, .015)
            # vsazené cihlové pole pod oknem
            R, lx, ly = s.reg(m - .62, m + .62, y0 - .62, y0 - .22); s.zed(R, -.014)
            R, lx, ly = s.reg(m - .56, m + .56, y0 - .56, y0 - .28); s.zed(R, .008)
        for i in range(s.bays):            # bosované nároží mezi okny: každá šestá vrstva ustoupí
            x = i * s.bw
            for k in range(int(s.fh / (s.bh * 6)) + 1):
                if (k + 1) * s.bh * 6 <= s.fh + .01: s.zed(s.reg(x - .32, x + .32, y + k * s.bh * 6, y + k * s.bh * 6 + s.bh)[0], -.013)
        if j % 2 == 1: s.prof(0, s.W, y - .10, [(0, 0), (.02, .03), (.05, .035), (.07, .065), (.15, .07), (.18, .05), (.20, 0)], kam)
    s.pocasi(.5, 1.0, (.46, .43, .39), .4, .08, rmax=.8); s.hotovo()

def s11(s):   # litina SoHo
    li = M((.56, .535, .46), 'Plaster001', 1.4, .8, .42, 0, .0005, .12); ram = M((.10, .11, .10), 'Metal046B', .8, .3, .45)
    s.box(0, s.W, 0, s.H, -.30, li)
    for j in range(s.floors):
        y = j * s.fh; yr = y + s.fh - .62
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .34, x + s.bw - .34; y0, y1 = y + .62, yr - .05; w = b - a
            R, lx, ly = s.reg(a, b, y0, y1); u = lx / w * 2 - 1; ar = ly < (y1 - y0) - .10 - .30 * (1 - np.sqrt(np.clip(1 - u * u, 0, 1))) ; ok = np.broadcast_to(ar, s.z[R].shape).copy(); z0 = s.z[R].copy(); c0 = s.c[R].copy(); b0 = s.b[R].copy(); r0 = s.r[R].copy(); m0 = s.m[R].copy()
            s.posuvne(a, b, y0, y1, -.42, ram, (2, 2), (1, 1), .06, (.028, .036, .042), .45, mt=.035, fr=.05, druhy=('roleta', 'roleta', 'vitraz', 'zaluzie'))
            for A, B in ((s.z, z0), (s.c, c0), (s.b, b0), (s.r, r0), (s.m, m0)): A[R] = np.where(ok if A.ndim == 2 else ok[..., None], A[R], B)
            for A in (s.g, s.tx, s.ty): A[R] = np.where(ok, A[R], 0)
            # lišta oblouku
            t = (y1 - y0) - .10 - .30 * (1 - np.sqrt(np.clip(1 - u * u, 0, 1))); d = ly - t; s.put(R, -.24 - .06 * np.clip(np.abs(d - .045) / .045, 0, 1) ** 2, li, 'max', np.broadcast_to((d > 0) & (d < .09), s.z[R].shape))
            ornament_rozeta(s, a + .13, y1 - .12, .085, -.30, .03, 6, li); ornament_rozeta(s, b - .13, y1 - .12, .085, -.30, .03, 6, li)
            s.box((a + b) / 2 - .08, (a + b) / 2 + .08, y1 - .16, y1 + .05, -.17, li, .03)
            # parapetní pole
            s.box(a, b, y + .02, y0 - .10, -.32, li, .02); s.box(a + .08, b - .08, y + .09, y0 - .17, -.30, li, .02, 'max'); s.box(a + .13, b - .13, y + .14, y0 - .22, -.33, li, .015)
            for k in range(3): ornament_rozeta(s, a + w * (k + .5) / 3, y + .27, .10, -.33, .035, 8, li)
            s.prof(a - .02, b + .02, y0 - .12, [(0, -.30), (.02, -.22), (.05, -.20), (.09, -.20), (.12, -.30)], li)
            # polosloup
            s.box(x - .30, x + .30, y, yr, -.27, li, .02, 'max'); s.box(x - .27, x + .27, y + .02, y + .50, -.13, li, .025, 'max'); s.box(x - .20, x + .20, y + .09, y + .43, -.145, li, .015); s.box(x - .15, x + .15, y + .14, y + .38, -.125, li, .015, 'max')
            s.box(x - .24, x + .24, y + .50, y + .58, -.10, li, .03, 'max'); s.sloup(x, .20, y + .58, y + .66, -.24, li); s.sloup(x, .165, y + .64, yr - .40, -.24, li, 12, .014, .10)
            # hlavice s listy
            for q, r0_, h0 in ((yr - .42, .165, .035), (yr - .40, .19, .02)): s.sloup(x, r0_ + .015, q, q + h0, -.24, li)
            R, lx, ly = s.reg(x - .26, x + .26, yr - .37, yr - .05); t = ly / .32; rr = .165 + .085 * t ** 1.8; u = (lx - .26) / rr; l = np.abs(np.sin(u * 3.2 * np.pi)) ** .5 * (np.sin(np.clip(t * 2 % 1, 0, 1) * np.pi)) ** .5 * .035
            s.put(R, -.24 + np.sqrt(np.clip(1 - u * u, 0, 1)) * (.165 + .05 * t) + l, li, 'max', np.broadcast_to(np.abs(u) < 1, s.z[R].shape)); s.box(x - .27, x + .27, yr - .06, yr, -.02, li, .02, 'max')
        # hlavní římsa patra
        s.prof(0, s.W, yr, [(0, -.12), (.01, -.10), (.10, -.10), (.11, -.075), (.20, -.075), (.215, -.05), (.23, -.05)], li)
        s.prof(0, s.W, yr + .23, [(0, -.05), (.10, -.05), (.12, .00), (.17, .02), (.20, .10), (.27, .115), (.30, .17), (.34, .18), (.36, .15), (.39, -.28)], li)
        zuborez(s, 0, s.W, yr + .235, yr + .33, .0, li, .15, .58)
        for i in range(s.bays):
            x = i * s.bw; R, lx, ly = s.reg(x - .10, x + .10, yr + .02, yr + .44); t = ly / .42; s.put(R, -.06 + .20 * t ** 1.5 + .01 * np.cos(lx / .2 * 6 * np.pi), li, 'max')
            for k in range(1, 5): s.box(x + s.bw * k / 5 - .045, x + s.bw * k / 5 + .045, yr + .30, yr + .43, .09, li, .015, 'max')
    s.pocasi(.5, .7, (.50, .45, .38), .5, .05, rmax=.9, saze=(.55, .52, .47)); s.hotovo()

def s12(s):   # 432 Park
    be = M((.60, .59, .56), 'Concrete034', 3.4, 1.15, .62, 0, .0010, .1, sat=.3); tm = KOV((.05, .052, .055), .4, .5)
    s.zdivo(be, 4.7, 4.7, .010, .006, bond=0, tvar=.04, barvar=.004, sparat=(.33, .32, .30)); s.wall = (s.c.copy(), s.b.copy(), s.r.copy()); s.zed(s.reg(0, s.W, 0, s.H)[0], 0); w = .80
    for j in range(s.floors):
        for i in range(s.bays):
            x, y = i * s.bw, j * s.fh; a, b, c, d = x + w, x + s.bw - w, y + w, y + s.fh - w
            s.zed(s.reg(a, b, c, d)[0], -.02); R, lx, ly = s.reg(a, b, c, d); q = np.minimum(np.minimum(lx, b - a - lx), np.minimum(ly, d - c - ly)); s.put(R, -np.clip(q / .025, 0, 1) * .30 , None)
            s.okenko(a + .03, b - .03, c + .03, d - .03, -.42, tm, .07, (.026, .034, .042), dz=.05, tilt=.4); 
            s.nahodna(a, b, c, d, .30, ('roleta', 'roleta', 'vitraz'))
            for q in (x + .36, x + s.bw - .36):          # otvory po táhlech bednění
                for t in (y + 1.4, y + 3.3): s.box(q - .018, q + .018, t - .018, t + .018, -.012, be.tint(.6, .6, .6), .008)
    s.pocasi(.60, 1.9, (.55, .54, .52), .32, .08, rmax=1.4, sirka=.07)
    for j in range(s.floors):
        for i in range(s.bays): x, y = i * s.bw, j * s.fh; s.zatek(x + w - .1, x + s.bw - w + .1, y + w, .75, .50); s.zatek(x, x + s.bw, y, .5, .16)
    s.hotovo()

def s13(s):   # sídliště
    T = (.150, .068, .048); s.cihly('Bricks082A', T, .7, 'bezna', (.20, .18, .16), tvar=.05, tmave=.03, sat=.8); s.zed(s.reg(0, s.W, 0, s.H)[0], 0)
    al = M((.40, .40, .39), 'Metal055A', 1.2, .5, .45, .35); kam = M((.33, .31, .27), 'Concrete023', 1.6, .6, .85)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; m = x + s.bw / 2 + (.0); y0, y1 = y + .88, y + .88 + 1.36
            uzke = i % 4 == 2
            ok = ((m - .36, m + .36),) if uzke else ((m - .82, m - .02), (m + .02, m + .82)); a, b = ok[0][0], ok[-1][1]
            if uzke: y0 += .42
            R, _, _ = s.reg(a, b, y0, y1); s.put(R, -.14, kam)
            for c, d in ok:
                r = s.posuvne(c, d, y0, y1, -.09, al, (1, 1), (1, 1), .038, p=.68, fr=.03, otevr=.2)
                if not uzke and s.rng.random() < .30: s.klima((c + d) / 2, y0 + .04, -.12, .56, .38, .32, a=r[0], b=r[1])
            s.box(a - .05, b + .05, y0 - .07, y0, .03, kam, .012); s.box(a - .10, b + .10, y1, y1 + .02, .005, KOV((.09, .07, .06), .7, 0))
            if s.rng.random() < .22 and not uzke:           # dětská mříž
                R, lx, ly = s.reg(a, b, y0 + .02, y0 + .62)
                for k in range(5): s.box(a + .01, b - .01, y0 + .08 + k * .11, y0 + .10 + k * .11, -.05, M((.30, .30, .29), None, r=.5, met=.3), .006)
    s.pocasi(.5, 1.0, (.46, .44, .42), .32, .09, rmax=.7); s.hotovo()

def s14(s):   # sklad s ocelovými okny
    T = (.165, .072, .046); s.cihly('Bricks059', T, .6, 'americka', (.24, .20, .16), tvar=.07, tmave=.07); s.zed(s.reg(0, s.W, 0, s.H)[0], 0)
    oc = M((.085, .10, .085), 'PaintedMetal006', .9, .35, .55, .1, .0003, sat=.35); kam = M((.32, .30, .26), 'Concrete023', 1.4, .8, .85, 0, .001)
    for j in range(s.floors):
        y = j * s.fh; s.box(0, s.W, y - .02, y + .02, .0, None)
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .46, x + s.bw - .46; y0, y1 = y + .85, y + s.fh - .55; w = b - a; ob = .26; n, m = 6, 5
            R, lx, ly = s.reg(a, b, y0, y1); u = lx / w * 2 - 1; ar = np.broadcast_to(ly < (y1 - y0) - ob * u * u, s.z[R].shape); s.put(R, -.24, oc, 'set', ar); s.zed(R, 0, mask=~ar)
            fx0, fx1, fy0, fy1 = a + .05, b - .05, y0 + .05, y1 - .03; pw = (fx1 - fx0) / n; ph = (fy1 - fy0) / m
            for p in range(n):
                for q in range(m):
                    xx, yy = fx0 + p * pw, fy0 + q * ph; R, lx, ly = s.reg(xx + .013, xx + pw - .013, yy + .013, yy + ph - .013); mk = np.broadcast_to((ly + yy + .013 - y0) < (y1 - y0) - ob * (((lx + xx + .013 - a) / w * 2 - 1) ** 2) - .06, s.z[R].shape)
                    t = s.rng.random(); vent = 1 <= p <= 4 and 1 <= q <= 2; zz = -.245 if vent else -.265
                    tin = np.array((.035, .043, .045)) * s.rng.uniform(.7, 1.6); s.sklo(xx + .013, xx + pw - .013, yy + .013, yy + ph - .013, zz, tin, .05 + .25 * (s.rng.random() < .3), tilt=1.1, mask=mk)
                    if t < .16: # zamalované, zaslepené nebo vyměněné tabulky
                        cc = np.array([(.20, .21, .19), (.10, .11, .11), (.26, .25, .20), (.045, .05, .055)][s.rng.integers(4)]); s.c[R] = np.where(mk[..., None], cc * s.det('Plaster007', 1.0)[0][R], s.c[R]); s.g[R] = np.where(mk, .12, s.g[R]); s.r[R] = np.where(mk, .45, s.r[R])
                    elif t < .34: s.g[R] = np.where(mk, .55, s.g[R]); s.c[R] = np.where(mk[..., None], s.c[R] * 2.6, s.c[R])
            for c, d, e, f in ((fx0 + pw, fx0 + 5 * pw, fy0 + ph - .02, fy0 + ph + .02), (fx0 + pw, fx0 + 5 * pw, fy0 + 3 * ph - .02, fy0 + 3 * ph + .02), (fx0 + pw - .018, fx0 + pw + .018, fy0 + ph, fy0 + 3 * ph), (fx0 + 5 * pw - .018, fx0 + 5 * pw + .018, fy0 + ph, fy0 + 3 * ph)): s.box(c, d, e, f, -.215, oc, .01)
            # dvojitý cihelný oblouk
            R, lx, ly = s.reg(a - .02, b + .02, y1 - ob - .02, y1 + .28); u = (lx - .02) / w * 2 - 1; t = (ly - ob - .02 + ob * u * u); ok = np.broadcast_to((t >= 0) & (t < .215), s.z[R].shape); nn = round(w / .072); f = ((lx / (w + .04)) * nn) % 1; ii = np.broadcast_to((lx / (w + .04) * nn).astype(int), ok.shape)
            A, _ = banka('Bricks059'); ia = s.rng.integers(0, len(A[0]), nn + 1)[ii]; bb = A[0][ia, np.broadcast_to((np.clip(f, 0, .99) * 14).astype(int), ok.shape), (np.clip(t / .215, 0, .99) * 47).astype(int)]
            jo = np.broadcast_to((np.minimum(f, 1 - f) * .072 < .006) | (np.abs(t - .107) < .005), ok.shape); s.put(R, .012, None, 'set', ok); s.c[R] = np.where(ok[..., None], np.where(jo[..., None], (.24, .20, .16), np.array(T) * 1.05 * bb ** .7), s.c[R]); s.b[R] = np.where(ok, -.005 * jo, s.b[R])
            s.box(a - .07, b + .07, y0 - .13, y0, .05, kam, .015)
            R, lx, ly = s.reg(a, b, y0, y0 + .06); s.put(R, .02 - ly * 4, kam, 'max')
        for i in range(s.bays):          # kotevní talíře stropních trámů
            x = i * s.bw; s.koule(x, y + .02, .12, .0, M((.05, .035, .028), 'MetalPlates013', .8, .6, .6, .3), .25); s.koule(x, y + .02, .03, .03, None, 1)
    s.pocasi(.55, 1.3, (.44, .42, .40), .42, .12, rmax=.8); s.hotovo()

def s15(s):   # trapézový plech
    pl = M((.40, .43, .45), 'CorrugatedSteel005', 5.0, .55, .42, .15, .0002, .12, sat=.5); tm = KOV((.05, .05, .05), .6, .2)
    n = 24 * s.bays; p = s.W / n; X = (s.X / p) % 1; h = np.interp(X, [0, .10, .22, .78, .90, 1.0], [-.045, -.045, 0, 0, -.045, -.045]); h = h - .006 * np.interp(X, [.40, .45, .55, .60], [0, 1, 1, 0])
    A = s.reg(0, s.W, 0, s.H)[0]; s.put(A, np.repeat(h[None].astype(np.float32), N, 0), pl)
    # tabule 1 m: odstíny a přesahy
    k = 6; tn = 1 + s.rng.normal(0, .035, (8, n // k)); ti = (s.X / p / k).astype(int) % (n // k); tj = (s.Y / 2.5).astype(int) % 4; s.c *= tn[tj][:, ti][..., None].astype(np.float32)
    for q in range(n // k): s.box(q * k * p - .004, q * k * p + .004, 0, s.H, -.048, tm)
    for j in range(4):
        R, lx, ly = s.reg(0, s.W, j * 2.5 - .02, j * 2.5); s.z[R] -= .012 * (1 - ly / .02)
        for i in range(n):                 # šrouby s podložkou
            for dy in (.10, 1.3): s.koule((i + .5) * p + .11, j * 2.5 + dy, .013, -.002, M((.33, .34, .34), None, r=.4, met=.6), .5)
    for j in range(s.floors):
        y = j * s.fh; s.box(0, s.W, y - .07, y + .09, .012, pl.tint(.62, .66, .70), .01); s.prof(0, s.W, y + .09, [(0, .0), (.012, -.02), (.02, -.045)], None, 'max')
        for i in range(s.bays):
            x = i * s.bw
            if (i + 2 * j) % 4 == 1:
                a, b = x + 1.0, x + 5.0; s.box(a - .06, b + .06, y + 3.4, y + 4.5, .015, pl.tint(.5, .52, .55), .015)
                for q in range(4): s.okenko(a + q, a + q + 1, y + 3.46, y + 4.44, -.0, KOV((.12, .12, .12)), .04, (.036, .042, .044), dz=.05, tilt=.8)
            if (i + 3 * j) % 8 == 3:
                a, b = x + 2.2, x + 3.6; s.box(a - .05, b + .05, y + 2.9, y + 4.1, .02, pl.tint(.6, .62, .64), .015); R, lx, ly = s.reg(a, b, y + 2.95, y + 4.05); s.put(R, -.03 + .045 * ((ly % .11) / .11), pl.tint(.55, .56, .58))
        x = s.W * (.25 * j * 2 + .5) - .0; s.box(x - .055, x + .055, 0, s.H, .07, pl.tint(.7, .72, .74), .035, by=False) if j == 0 else None
    n = s.sum_(.10, 1.4) * .5 + s.sum_(.9) * .8; q = np.clip((n - 1.75) * 1.4, 0, .55)[..., None] * (s.g < .1)[..., None]; s.c = s.c * (1 - q) + q * np.array([.17, .085, .045], np.float32) * s.det('MetalPlates013', 1.4)[0]
    s.pocasi(.45, 1.6, (.58, .50, .42), .25, .07, rmax=.4); s.hotovo()

def s16(s):   # vinylové obložení
    vi = M((.56, .56, .52), 'Wood049', 1.6, .10, .55, 0, .0006, .06, sat=.1); bi = M((.68, .68, .66), 'Plaster001', 1.0, .4, .45); ok_ = M((.055, .065, .08), 'Wood051', 1.0, .4, .6, 0, .0006, rot=True, sat=.3)
    n = round(s.H / .1035); p = s.H / n; f = (s.Y / p) % 1; h = np.where(f < .12, -.012 + .002, -.002 - .011 * (f - .12) / .88)       # každé prkno je dole nejvíc vpředu
    h = np.where(f > .93, -.016, np.interp(f, [0, .06, .93, 1], [.0, .001, -.012, -.012]))
    A = s.reg(0, s.W, 0, s.H)[0]; s.put(A, np.repeat(h[:, None].astype(np.float32), N, 1), vi); r = (s.Y / p).astype(int); tn = 1 + s.rng.normal(0, .014, n); s.c *= tn[r % n][:, None, None].astype(np.float32)
    for k in range(0, n, 2):              # přesahy dílů
        x = s.rng.uniform(0, s.W); R, lx, ly = s.reg(x, x + .006, k * p, (k + 2) * p); s.b[R] -= .003; s.c[R] *= .72
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; m = x + s.bw / 2; w = .46; y0, y1 = y + .84, y + .84 + 1.42; dv = i % 4 == 3
            a, b = (m - w * 1.95, m + w * 1.95) if dv else (m - w, m + w)
            s.box(a - .10, b + .10, y0 - .04, y1 + .11, .035, bi, .01); s.box(a - .13, b + .13, y1 + .10, y1 + .16, .065, bi, .012); s.box(a - .13, b + .13, y0 - .10, y0 - .03, .06, bi, .012); R, _, _ = s.reg(a, b, y0, y1); s.put(R, -.04, bi)
            if dv: s.posuvne(a, m - .03, y0, y1, 0, bi, (1, 1), (1, 1), .045, p=.7, fr=.03); s.posuvne(m + .03, b, y0, y1, 0, bi, (1, 1), (1, 1), .045, p=.7, fr=.03)
            else:
                r = s.posuvne(a, b, y0, y1, 0, bi, (2, 2), (1, 1), .045, p=.7, fr=.03, mt=.018)
                if s.rng.random() < .2: s.klima(m, y0 + .04, -.02, .56, .38, .26, a=r[0], b=r[1])
            if not dv:                    # okenice
                for q0 in (a - .13 - .33, b + .13):
                    s.box(q0, q0 + .33, y0 - .03, y1 + .08, .035, ok_, .008)
                    for e, g in ((y0 + .04, (y0 + y1) / 2 - .02), ((y0 + y1) / 2 + .06, y1 + .01)): R, lx, ly = s.reg(q0 + .045, q0 + .285, e, g); s.put(R, .012 + .018 * ((ly % .045) / .045), ok_)
    s.pocasi(.35, .7, (.62, .62, .56), .22, .035, rmax=.4); s.hotovo()

def s17(s):   # vila v Dubaji
    om = M((.50, .40, .275), 'Plaster003', 2.2, .55, .85, 0, .0016, .08, sat=.3); ol = om.tint(1.22, 1.26, 1.34); ram = M((.10, .058, .032), 'Wood026', .8, .5, .5); hl = KOV((.10, .075, .05), .4, .5); s.box(0, s.W, 0, s.H, 0, om)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; m = x + s.bw / 2; w = .62; y0, y1 = y + .50, y + .50 + 2.15; a, b = m - w, m + w; ob = (i + j) % 2 == 0
            R, lx, ly = s.reg(a - .16, b + .16, y0 - .02, y1 + .16); u = (lx - .16 - w) / w; top = (y1 - y0 + .02) - ((w * (1 - np.sqrt(np.clip(1 - u * u, 0, 1)))) * .7 if ob else 0 * u)
            U = (lx - .16 - w) / (w + .16); top2 = (y1 - y0 + .18) - (((w + .16) * (1 - np.sqrt(np.clip(1 - U * U, 0, 1)))) * .7 if ob else 0 * U)
            s.put(R, .055, ol, 'max', np.broadcast_to(ly < top2, s.z[R].shape)); mk = np.broadcast_to((np.abs(u) < 1) & (ly < top), s.z[R].shape)
            st = [A[R].copy() for A in (s.z, s.c, s.b, s.r, s.m)]
            s.box(a, b, y0, y1, -.30, ol)
            for c, d in ((a, m), (m, b)): s.okenko(c + .01, d - .01, y0 + .02, y1 - .02, -.22, hl, .05, (.026, .044, .052), 1, 3 if not ob else 2, .025)
            s.nahodna(a, b, y0, y1, .55, ('vitraz', 'zaves', 'zaves', 'roleta'))
            for A, B in zip((s.z, s.c, s.b, s.r, s.m), st): A[R] = np.where(mk if A.ndim == 2 else mk[..., None], A[R], B)
            for A in (s.g, s.tx, s.ty): A[R] = np.where(mk, A[R], 0)
            # parapet a kované zábradlí francouzského okna
            s.prof(a - .24, b + .24, y0 - .16, [(0, 0), (.03, .05), (.06, .09), (.09, .13), (.15, .135), (.16, .10)], ol)
            if not ob:
                for q in np.linspace(a + .04, b - .04, 13): s.box(q - .009, q + .009, y0, y0 + .78, .06, hl, .006, by=False)
                s.box(a - .02, b + .02, y0 + .76, y0 + .81, .085, hl, .012); s.box(a - .02, b + .02, y0 + .06, y0 + .09, .07, hl, .008)
            else: s.box(m - .07, m + .07, y1 - .10, y1 + .16, .085, ol, .02)
        s.prof(0, s.W, y - .11, [(0, 0), (.02, .02), (.05, .03), (.07, .05), (.13, .055), (.15, .03), (.17, 0)], ol)
    s.pocasi(.42, .9, (.66, .60, .52), .30, .07, rmax=.8, saze=(.70, .64, .55)); s.hotovo()

def s18(s):   # balkony
    om = M((.60, .575, .52), 'Plaster002', 2.2, .7, .8, 0, .0008, .08, sat=.4); al = HLINIK((.42, .43, .44), .35, .7); tm = KOV((.06, .062, .065), .4, .4); dl = M((.30, .27, .23), 'Tiles139', 1.2, .5, .6)
    s.box(0, s.W, 0, s.H, -1.40, om.tint(.92, .92, .92)); G = (.024, .036, .044)
    for j in range(s.floors):
        y = j * s.fh; y0, y1 = y + .16, y + s.fh - .36
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .36, x + s.bw - .36; w = (b - a) / 3
            s.box(x, x + s.bw, y, y + .16, -1.2, dl)
            s.box(a, b, y0, y1, -1.42, al); dr = s.rng.choice(['zaves', 'vitraz', 'zaves', 'roleta']); op = s.rng.random() < .22
            for k in range(3): s.okenko(a + k * w - .03 * (k > 0), a + (k + 1) * w + .03 * (k < 2), y0, y1, -1.40 + .03 * (k == 1), al, .055, G, dz=.03)
            if op: s.sklo(a + w + .03, a + 2 * w - .03, y0 + .06, y1 - .06, -1.55, (.012, .012, .013), .6)
            s.nahodna(a, b, y0, y1, .72, (dr,), f=None)
            # nábytek na balkoně
            t = s.rng.random(); q = x + s.rng.uniform(.6, s.bw - 1.2)
            if t < .30: s.box(q, q + .55, y + .16, y + .60, -.75, M(((.16, .11, .07), (.33, .32, .30), (.05, .05, .055))[s.rng.integers(3)], 'Wood049', .6, .5), .05); s.box(q, q + .55, y + .60, y + .98, -1.05, M((.22, .20, .17), 'Fabric045', .5), .06)
            elif t < .62:
                s.box(q + .06, q + .34, y + .16, y + .52, -.75, M(((.28, .13, .07), (.42, .41, .39))[s.rng.integers(2)], 'Concrete023', .5), .05)
                for _ in range(70): r = abs(s.rng.normal(0, .17)); an = s.rng.uniform(0, 6.3); s.koule(q + .20 + r * math.cos(an), y + .78 + abs(s.rng.normal(0, .25)), s.rng.uniform(.03, .07), s.rng.uniform(-.95, -.68), M(np.array((.030, .062, .018)) * s.rng.uniform(.5, 1.7), None, r=.6), .6)
            elif t < .74: s.box(q, q + .8, y + .16, y + .9, -1.15, M((.40, .40, .38), 'Metal055A', 1, .5, .5), .03); s.koule(q + .4, y + .55, .28, -1.17, M((.10, .10, .10), None, r=.6), .1)
        s.box(0, s.W, y - .22, y + .16, 0, om, .012, bx=False); s.box(0, s.W, y - .22, y - .19, -.02, om.tint(.8, .8, .8)); s.box(0, s.W, y + .14, y + .16, -.012, al)
        # skleněné zábradlí: skla po 1,33 m, madlo, sloupky
        for i in range(s.bays * 3):
            x0 = i * s.W / (s.bays * 3); R, lx, ly = s.reg(x0 + .012, x0 + s.W / (s.bays * 3) - .012, y + .16, y + 1.22); vid = s.c[R].copy(); vg = s.g[R].copy(); s.sklo(x0 + .012, x0 + s.W / (s.bays * 3) - .012, y + .16, y + 1.22, -.05, (.07, .095, .10), .06, .5)
            s.c[R] = vid * np.array((.42, .50, .49), np.float32) + s.c[R] * .55; s.g[R] = np.where(vg > .3, .55, .40)
            s.box(x0 - .012, x0 + .012, y + .16, y + 1.22, -.09, al)
            for q in (.25, .95): s.box(x0 + .02, x0 + .07, y + q, y + q + .05, -.03, al, .01); s.box(x0 + s.W / (s.bays * 3) - .07, x0 + s.W / (s.bays * 3) - .02, y + q, y + q + .05, -.03, al, .01)
        s.box(0, s.W, y + 1.21, y + 1.26, -.02, al, .015)
    for i in range(s.bays): x = i * s.bw; s.box(x - .11, x + .11, 0, s.H, -.10 if i % 2 == 0 else -.62, om, .015, 'max', by=False)
    s.pocasi(.45, .8, (.58, .55, .50), .12, .045, rmax=1.6); s.hotovo()

def s19(s):   # zlaté sklo
    ram = M((.24, .16, .07), 'Metal046B', 1.0, .4, .3, .8, .0002); tm = KOV((.03, .022, .014), .5, .3); G = (.135, .085, .036); s.box(0, s.W, 0, s.H, -.05, tm)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .009, x + s.bw - .009
            for y0, y1, v in ((y + .02, y + .96, 0), (y + .98, y + 2.78, 1), (y + 2.80, y + s.fh, 0)):
                s.sklo(a, b, y0, y1 - .009, -.012, np.array(G) * (1 if v else s.rng.uniform(.78, .95)), .05 if v else .08, .7, g=1.0 if v else 0.0, var=.07)
            if s.rng.random() < .14: s.zaclona(a, b, y + .98, y + 2.77, 'roleta', (.24, .18, .10))
        for q in (.97, 2.79): s.box(0, s.W, y + q - .022, y + q + .022, 0, ram, .01, bx=False)
    s.pocasi(.2, .5, (.7, .66, .60), .12, .03, rmax=.3); s.hotovo(.08)

def s20(s):   # stříbrné sklo s lamelami
    al = HLINIK((.60, .61, .62), .32, .75); tm = KOV((.05, .055, .06), .4, .4); G = (.060, .085, .108); s.box(0, s.W, 0, s.H, -.34, tm)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .02, x + s.bw - .02
            s.sklo(a, b, y - .42, y + .28, -.31, (.085, .105, .125), .10, .5, g=0.0, var=.08); s.sklo(a, b, y + .32, y + s.fh - .46, -.31, G, .05, .7, var=.10)
            if s.rng.random() < .2: s.zaclona(a, b, y + .32, y + s.fh - .46, 'roleta', (.24, .25, .26))
            s.box(x - .02, x + .02, y, y + s.fh, -.29, al, .008, by=False)
        for q in (.30, -.44): s.box(0, s.W, y + q - .02, y + q + .02, -.285, al, .008, bx=False)
        for q, h, z in ((.30, .055, 0), (1.45, .04, -.05), (2.55, .04, -.05), (3.56, .055, 0)):    # lamely a jejich konzolky
            for i in range(s.bays): s.box(i * s.bw - .012, i * s.bw + .012, y + q - .07, y + q + .07, -.12, al, .004)
            s.prof(0, s.W, y + q - h / 2, [(0, z - .04), (h * .2, z - .012), (h * .5, z), (h * .8, z - .012), (h, z - .04)], al)
            for i in range(0, s.bays, 2): s.box(i * s.bw - .004, i * s.bw + .004, y + q - h / 2, y + q + h / 2, z - .03, tm)
    s.pocasi(.22, .4, (.68, .67, .64), .2, .03, rmax=.6); s.hotovo(.35)

def s21(s):   # béžová věž
    om = M((.52, .425, .31), 'PaintedPlaster017', 2.4, .7, .8, 0, .0008, .08, sat=.4); ot = om.tint(.72, .68, .62); al = KOV((.30, .30, .29), .4, .5); G = (.022, .048, .078); s.box(0, s.W, 0, s.H, -.12, om)
    for j in range(s.floors):
        y = j * s.fh; y0, y1 = y + .75, y + s.fh - .42
        for i in range(s.bays):
            x = i * s.bw; a, b = x + .62, x + s.bw - .62; s.box(a, b, y - .42, y + .75, -.26, ot, .01)
            s.box(a, b, y - .40, y + .70, -.24, None); 
            for k in range(3): s.sklo(a + (b - a) * k / 3 + .02, a + (b - a) * (k + 1) / 3 - .02, y - .36, y + .66, -.27, (.018, .036, .056), .10, .4, g=0)
            s.box(a, b, y0 - .06, y0, -.10, om.tint(1.1, 1.1, 1.12), .015)
            s.okenko(a, b, y0, y1, -.24, al, .045, G, 3, 1, .05, .03); s.nahodna(a, b, y0, y1, .5, ('zaves', 'vitraz', 'roleta')); s.box(a, b, y0 + .62, y0 + .655, -.24, al, .008)
    for i in range(s.bays):           # svislé pásy
        x = i * s.bw
        s.box(x - .62, x + .62, 0, s.H, -.10, om, .01, by=False); s.box(x - .40, x + .40, 0, s.H, 0, om.tint(1.13, 1.15, 1.18) if i % 2 == 0 else om, .02, by=False)
        for q in (-.13, .13): s.box(x + q - .025, x + q + .025, 0, s.H, -.03, ot, .01, by=False)
    R = s.reg(0, s.W, 0, s.H)[0]
    for j in range(s.floors): R, lx, ly = s.reg(0, s.W, j * s.fh - .009, j * s.fh + .009); m = s.z[R] > -.13; s.b[R] = np.where(m, -.010, s.b[R]); s.c[R] = np.where(m[..., None], s.c[R] * .62, s.c[R])
    s.pocasi(.45, 1.3, (.62, .55, .46), .28, .055, rmax=.8, saze=(.68, .61, .52))
    for j in range(s.floors):
        for i in range(s.bays): s.zatek(i * s.bw - .62, i * s.bw + .62, j * s.fh, .8, .30, (.62, .55, .46))
    s.hotovo()

def girih(lx, ly, p):
    """osmicípá hvězda s kříži: šířka pásku podle vzdálenosti k přímkám"""
    u = (lx / p) % 1 - .5; v = (ly / p) % 1 - .5; U = np.abs(u); V = np.abs(v)
    a = np.maximum(U, V) - .27; b = (U + V) / np.sqrt(2) - .27; hv = np.minimum(a, b)       # hvězda = sjednocení čtverce a kosočtverce
    d1 = np.abs(hv); c = np.minimum(np.abs(U - V) / np.sqrt(2) + 9 * (np.maximum(U, V) < .30), 9); e = np.minimum(np.abs(U - .5) + 9 * (V < .27) * 0, np.abs(V - .5)) + 9 * (np.minimum(U, V) > .14)
    r = np.abs(np.hypot(U - .5, V - .5) - .16); s2 = np.abs(np.maximum(U, V) * 0 + np.hypot(U, V) - .13)
    return np.minimum.reduce([d1, c, r, s2 + 0 * U, e])
def s22(s):   # pískovec a mříže
    pi = M((.46, .335, .205), 'Concrete012', 2.0, .8, .82, 0, .0016, .1, sat=.6); ps = pi.tint(1.13, 1.17, 1.24); mr = M((.115, .070, .038), 'Wood026', .9, .5, .5, 0, .0004); G = (.024, .036, .040)
    s.zdivo(pi, .75, .45, .006, .004, tvar=.06, barvar=.012, bev=.005); s.wall = (s.c.copy(), s.b.copy(), s.r.copy()); s.zed(s.reg(0, s.W, 0, s.H)[0], 0)
    for j in range(s.floors):
        y = j * s.fh
        for i in range(s.bays):
            x = i * s.bw; m = x + s.bw / 2; w = .66; a, b = m - w, m + w; y0, y1 = y + .62, y + 2.95; mriz = (i + j) % 2 == 0
            # lomený oblouk (dva kruhové oblouky)
            def obl(lx, ly, w, y1): R0 = w * 1.45; q = np.abs(lx); return ly < y1 - (R0 ** 2 - (R0 - w) ** 2) ** .5 + np.sqrt(np.clip(R0 ** 2 - (q + R0 - w) ** 2, 0, None))
            s.box(a - .30, b + .30, y0 - .10, y1 + .30, .035, ps, .012); R, lx, ly = s.reg(a - .24, b + .24, y1 - .86, y1 + .24); s.put(R, .012, ps); g = girih(lx, ly, .24); s.put(R, .012 + .022 * (1 - np.clip((g * .24 - .010) / .008, 0, 1)), None, 'max')
            for ex, zz in ((.12, .05), (.07, .02), (0, None)):
                R, lx, ly = s.reg(a - ex, b + ex, y0, y1 + ex); mk = np.broadcast_to(obl(lx - w - ex, ly, w + ex, y1 - y0 + ex) & (np.abs(lx - w - ex) < w + ex), s.z[R].shape)
                if zz is not None: s.put(R, zz, ps, 'set', mk)
            st = [A[R].copy() for A in (s.z, s.c, s.b, s.r, s.m)]
            s.box(a, b, y0, y1, -.28, ps); s.okenko(a, m + .02, y0, y1, -.24, mr, .05, G, 1, 2); s.okenko(m - .02, b, y0, y1, -.24, mr, .05, G, 1, 2); s.nahodna(a, b, y0, y1, .4, ('zaves', 'vitraz'))
            if mriz:
                R, lx, ly = s.reg(a, b, y0, y1); g = girih(lx - w, ly, .33) * .33; k = g < .017; s.put(R, -.10 - .006 * np.clip(g / .017, 0, 1), mr, 'set', np.broadcast_to(k, s.z[R].shape))
                s.box(a, a + .05, y0, y1, -.08, mr, .01); s.box(b - .05, b, y0, y1, -.08, mr, .01); s.box(m - .025, m + .025, y0, y1, -.08, mr, .01); s.box(a, b, y0, y0 + .06, -.08, mr, .01); s.box(a, b, y0 + 1.40, y0 + 1.46, -.08, mr, .01)
            R, _, _ = s.reg(a, b, y0, y1)
            for A, B in zip((s.z, s.c, s.b, s.r, s.m), st): A[R] = np.where(mk if A.ndim == 2 else mk[..., None], A[R], B)
            for A in (s.g, s.tx, s.ty): A[R] = np.where(mk, A[R], 0)
            s.prof(a - .36, b + .36, y0 - .20, [(0, .0), (.03, .06), (.07, .09), (.17, .095), (.20, .04)], ps)
        # vlys s geometrickým pásem
        s.box(0, s.W, y - .26, y + .14, .03, ps, .01, bx=False); R, lx, ly = s.reg(0, s.W, y - .20, y + .08); s.put(R, .010, ps); g = girih(lx, ly, .28 * 1.0714); s.put(R, .010 + .024 * (1 - np.clip((g * .30 - .012) / .008, 0, 1)), None, 'max')
        s.prof(0, s.W, y + .12, [(0, .03), (.02, .07), (.06, .08), (.08, .03)], ps)
    s.pocasi(.42, .9, (.62, .56, .48), .36, .08, rmax=.7, saze=(.66, .58, .48)); s.hotovo()

def s23(s):   # parkovací dům
    be = M((.34, .325, .295), 'Concrete023', 3.0, 1.0, .85, 0, .0016, .1, sat=.5); bs = M((.36, .35, .32), 'Concrete031', 3.2, .8, .85, 0, .0012, sat=.4); tma = M((.085, .082, .076), 'Concrete030', 3.0, .8, .9); la = KOV((.28, .28, .27), .5, .4)
    s.box(0, s.W, 0, s.H, -1.45, tma); barvy = [(.02, .02, .022), (.32, .32, .32), (.12, .13, .14), (.20, .015, .012), (.02, .04, .10), (.45, .45, .44), (.07, .075, .08)]
    for j in range(s.floors):
        y = j * s.fh; yv = y + 1.10
        # strop s žebry a zářivkami
        s.box(0, s.W, y + s.fh - .55, y + s.fh - .2, -1.0, tma.tint(1.5, 1.5, 1.45))
        for i in range(s.bays * 2):
            x = (i + .5) * s.bw / 2; s.box(x - .16, x + .16, y + s.fh - .75, y + s.fh - .2, -.7, tma.tint(1.9, 1.9, 1.85), .02)
        for i in range(s.bays):
            x = i * s.bw
            if s.rng.random() < .85: R = s.box(x + 1.75, x + 3.05, y + s.fh - .70, y + s.fh - .64, -.62, M((.75, .78, .72), None, r=.4), .01); s.e[R] = .85
            for k in range(2):                # zaparkovaná auta čelem ven (vidět je horní část)
                if s.rng.random() < .74:
                    c = x + .45 + (2.15 * k) + s.rng.uniform(0, .2); w = 1.80; col = np.array(barvy[s.rng.integers(len(barvy))]); au = M(col, None, r=.3); h = s.rng.uniform(1.38, 1.72); zz = -.45 - s.rng.uniform(0, .15)
                    s.box(c, c + w, y, y + .98, zz, au, .10); R, lx, ly = s.reg(c + .05, c + w - .05, y + .92, y + h); t = ly / (h - .92); u = np.abs(lx - (w - .1) / 2); half = .80 - .17 * t; mk = np.broadcast_to(u < half, s.z[R].shape); s.put(R, zz - .25 - .45 * t, au, 'set', mk)
                    mk2 = np.broadcast_to((u < half - .075) & (t < .86) & (t > .02), s.z[R].shape); s.put(R, zz - .27 - .45 * t, M((.016, .019, .021), None, r=.08), 'set', mk2)
                    for q in (.12, w - .42): s.box(c + q, c + q + .30, y + .70, y + .84, zz + .02, M((.35, .36, .36), None, r=.15), .05)
        # parapetní nosník a svodidlo
        for i in range(s.bays):
            x = i * s.bw; m = be.tint(*(np.ones(3) * s.rng.uniform(.90, 1.08))); s.box(x + .012, x + s.bw - .012, y - .42, yv, 0, m, .02)
            for k in range(7): R, lx, ly = s.reg(x + .30 + k * .64, x + .30 + k * .64 + .56, y - .24, y + .92); 
            s.box(x + .28, x + s.bw - .28, y - .20, y + .88, -.035, m, .02)
            for q in (.6, s.bw - .6): s.box(x + q - .04, x + q + .04, y - .34, y - .28, -.02, M((.10, .09, .08)), .01)
        for q in (.18, .36): s.box(0, s.W, yv + q - .016, yv + q + .016, -.16, la, .012, bx=False)
    for i in range(s.bays): x = i * s.bw; s.box(x - .27, x + .27, 0, s.H, .10, bs, .03, by=False)
    for i in range(s.bays):
        for j in range(s.floors): x = i * s.bw; y = j * s.fh; s.box(x - .27, x + .27, y - .45, y - .435, .085, bs.tint(.5, .5, .5))
    n = s.sum_(.06, 1.8) * .6 + s.sum_(.8, 1.2) * .7; q = np.clip((n - 1.2) * .6, 0, .4)[..., None] * (s.z > -.2)[..., None]; s.c = s.c * (1 - q) + q * np.array([.16, .10, .06], np.float32)
    s.pocasi(.70, .9, (.38, .36, .33), .15, .10, rmax=1.6, sirka=.09); s.e = np.maximum(s.e, .09 * (s.z < -.3)); s.hotovo(aomin=.30)

# ------------------------------------------------------------------ přízemí
PIS = '/usr/share/fonts/'
FI = PIS + 'opentype/inter/Inter-Black.otf'; FB = PIS + 'opentype/inter/InterDisplay-Bold.otf'; FL = PIS + 'opentype/inter/InterDisplay-Medium.otf'; FS = PIS + 'truetype/crosextra/Caladea-Bold.ttf'; FSI = PIS + 'truetype/crosextra/Caladea-BoldItalic.ttf'; FA = PIS + 'truetype/dejavu/DejaVuSans-Bold.ttf'
def vystava(s, x0, x1, y0, y1, druh, a=.35):
    """zboží za výlohou: malované do skla s maskou 0,35 (pokoj za ním prosvítá)"""
    rg = s.rng
    def maluj(kresli):          # kresli(d, S) do obrázku 300 px/m (y dolů), alfa = kde je zboží
        S = 300; W = int((x1 - x0) * S); H = int((y1 - y0) * S); im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); T = lambda x, y: (x * S, H - y * S); kresli(d, T)
        R, lx, ly = s.reg(x0, x1, y0, y1); q = np.asarray(im).astype(np.float32) / 255; al = q[..., 3:]; pr = cv2.resize(np.dstack([lin(q[..., :3]) * al, al]), (lx.size, ly.size), interpolation=cv2.INTER_AREA)[::-1]
        A = pr[..., 3:] * (s.g[R] > .5)[..., None]; s.c[R] = s.c[R] * (1 - A) + pr[..., :3] * (A > 0); s.g[R] = s.g[R] * (1 - A[..., 0]) + a * A[..., 0]
    C = lambda c, k=1.0: tuple(int(v) for v in srgb(np.clip(np.array(c) * k, 0, 1)) * 255) + (255,)
    W, H = x1 - x0, y1 - y0
    def rect(d, T, c, e, f, g, col): d.rectangle([T(c, g), T(e, f)], fill=col)
    if druh in ('police', 'knihy', 'parfemy', 'zlato'):
        pal, kr, ws, hs = {'police': ([(.20, .045, .03), (.24, .18, .05), (.05, .10, .05), (.045, .07, .14), (.30, .29, .26), (.16, .09, .045), (.22, .10, .04)], .36, (.05, .13), (.15, .29)),
            'knihy': ([(.13, .035, .03), (.05, .075, .11), (.18, .15, .09), (.035, .065, .05), (.24, .23, .20), (.07, .045, .03)], .34, (.018, .05), (.18, .29)),
            'parfemy': ([(.34, .26, .22), (.40, .37, .33), (.28, .17, .07), (.22, .10, .12), (.10, .09, .09)], .42, (.045, .09), (.07, .17)), 'zlato': ([(.42, .27, .08), (.50, .35, .13), (.33, .20, .05)], .46, (.03, .07), (.05, .16))}[druh]
        def k(d, T):
            if druh == 'zlato': rect(d, T, 0, W, 0, min(H, 2.1), C((.055, .012, .016)))
            for y in np.arange(.06, min(2.0, H - .3), kr):
                x = .02; rect(d, T, 0, W, y - .03, y, C((.12, .10, .08) if druh != 'parfemy' else (.30, .29, .28)))
                while x < W - .06:
                    n = int(rg.integers(1, 5)) if druh in ('police', 'parfemy') else 1; w = rg.uniform(*ws); h = rg.uniform(*hs); c = np.array(pal[rg.integers(len(pal))])
                    for _ in range(n):
                        if x + w > W - .02: break
                        col = C(c, rg.uniform(.75, 1.2))
                        if druh == 'parfemy': rect(d, T, x + .006, x + w - .01, y, y + h * .7, col); rect(d, T, x + w * .35, x + w * .6, y + h * .7, y + h, C((.35, .27, .12)))
                        elif druh == 'zlato': d.arc([T(x, y + h), T(x + w, y)], 0, 360, fill=col, width=5); d.ellipse([T(x + w * .35, y + h * .3), T(x + w * .65, y)], fill=col)
                        else: rect(d, T, x + .003, x + w - .003, y, y + h, col); rect(d, T, x + .006, x + w - .006, y + h * .35, y + h * .6, C(c * .5 + .12)) if druh == 'police' else None
                        x += w
                    x += rg.uniform(.0, .03) if druh in ('police', 'knihy') else rg.uniform(.03, .16)
        maluj(k)
    elif druh == 'figuriny':
        def k(d, T):
            rect(d, T, 0, W, 0, .12, C((.33, .32, .30)))
            for x in np.arange(.42, W - .25, .72):
                m = x + rg.uniform(-.08, .08); o = np.array([(.30, .28, .25), (.035, .035, .04), (.20, .045, .05), (.07, .11, .18), (.20, .15, .09)][rg.integers(5)]); kuze = C((.42, .37, .32)); P = lambda L, c: d.polygon([T(m + u, v + .12) for u, v in L] , fill=c); sat = rg.random() < .5
                for q in (-1, 1): P([(q * .03, 0), (q * .09, 0), (q * .12, .85), (q * .01, .85)], C(o * .45) if not sat else kuze); P([(q * .16, 1.42), (q * .20, 1.40), (q * .27, .95), (q * .25, .78), (q * .21, .80), (q * .22, .97)], C(o * .9) if rg.random() < .6 else kuze)
                P([(-.10, .92), (.10, .92), (.09, 1.12), (.17, 1.42), (.06, 1.48), (-.06, 1.48), (-.17, 1.42), (-.09, 1.12)], C(o))
                P([(-.11, .92), (.11, .92), (.25 if sat else .13, .45 if sat else .82), (-.25 if sat else -.13, .45 if sat else .82)], C(o * .85)); P([(-.035, 1.46), (.035, 1.46), (.03, 1.56), (-.03, 1.56)], kuze); d.ellipse([T(m - .07, 1.88), T(m + .07, 1.64)], fill=kuze)
        maluj(k)
    elif druh == 'stolky':
        def k(d, T):
            tm = C((.045, .035, .03))
            for x in np.arange(.5, W - .3, 1.15):
                rect(d, T, x - .34, x + .34, .70, .74, C((.20, .115, .06))); rect(d, T, x - .02, x + .02, 0, .70, tm); rect(d, T, x - .05, x + .0, .74, .86, C((.35, .34, .31)))
                for q in (-1, 1): c = x + q * .45; rect(d, T, c - .02 + q * .10, c + .02 + q * .10, 0, .92, tm); rect(d, T, min(c - q * .1, c + q * .1), max(c - q * .1, c + q * .1), .42, .47, tm); rect(d, T, c - .015 - q * .10, c + .015 - q * .10, 0, .44, tm)
                lz = rg.uniform(1.75, 1.95); d.ellipse([T(x - .16, lz + .10), T(x + .16, lz - .12)], fill=C((.45, .30, .14))); rect(d, T, x - .006, x + .006, lz + .1, H, tm)
        maluj(k)
def sprej(s, x0, x1, y0, y1, barvy, n=7):
    """tahy sprejem na roletě"""
    S = 200; W, H = int((x1 - x0) * S), int((y1 - y0) * S); R, lx, ly = s.reg(x0, x1, y0, y1)
    for b in barvy:
        im = np.zeros((H, W), np.uint8); t = np.linspace(0, 1, 260); cx = np.linspace(.1, .9, 260) * W; c = s.rng.uniform(.35, .65) * H; am = H * s.rng.uniform(.18, .3); f = s.rng.uniform(3, 6); fa = s.rng.uniform(0, 6)
        X = cx + W * .05 * np.sin(t * 2 * np.pi * f * 1.0 + fa); Y = c + am * np.sin(t * 2 * np.pi * f + fa * 2) * np.sin(t * np.pi) ** .3 + am * .35 * np.sin(t * 31); cv2.polylines(im, [np.stack([X, Y], 1).astype(np.int32)], False, 255, int(S * s.rng.uniform(.035, .06)), cv2.LINE_AA)
        a = cv2.resize(cv2.GaussianBlur(im, (0, 0), 2.5), (lx.size, ly.size), interpolation=cv2.INTER_AREA)[..., None].astype(np.float32) / 255 * .85; s.c[R] = s.c[R] * (1 - a) + np.array(b, np.float32) * a
def dvere(s, x0, x1, y0, y1, z, ram, madlo=1, tint=(.024, .032, .036)):
    s.box(x0, x1, y0, y1, z, ram, .012); s.sklo(x0 + .10, x1 - .10, y0 + .26, y1 - .10, z - .03, tint); s.box(x0 + .10, x1 - .10, y0 + .05, y0 + .24, z + .004, None, .01)
    xm = x1 - .07 if madlo > 0 else x0 + .07; s.box(xm - .017, xm + .017, y0 + .85, y0 + 1.25, z + .06, HLINIK(), .012)
def markyza(s, x0, x1, y0, y1, z0, z1, barvy, volan=.22, per=.30):
    """šikmá látková stříška: dole vystupuje (z1), nahoře u zdi (z0)"""
    R, lx, ly = s.reg(x0, x1, y0, y1); w = x1 - x0; n = max(2, 2 * round(w / per / 2)); i = np.floor(lx / w * n).astype(int); h = y1 - y0; v = ly < volan
    zz = np.where(v, z1 - .004, z1 + (z0 - z1) * ((ly - volan) / (h - volan)).clip(0) ** .92) + .012 * np.sin(lx / w * n * np.pi) * v + -.006 * np.cos(lx * 9) * ~v
    d, _, _ = s.det('Fabric036', .8); c = np.array(barvy, np.float32)[i % len(barvy)]; f = np.broadcast_to(ly > volan * (.30 + 0 * lx) - .05 * np.abs(np.sin(lx / w * n * np.pi)) , s.z[R].shape)
    m = s.put(R, zz, M((1, 1, 1), 'Fabric036', .8, .7, .85, 0, .0004), 'set', f); s.c[R] = np.where(m[..., None], s.c[R] * c * .8, s.c[R])
def roleta(s, x0, x1, y0, y1, z, mat, p=.076):
    R, lx, ly = s.reg(x0, x1, y0, y1); f = (ly / p) % 1; s.put(R, z - .012 * (1 - np.abs(np.sin(f * np.pi)) ** .6) - .010 * (f < .12), mat)
    s.box(x0 - .05, x0, y0, y1, z + .03, mat.tint(.8, .8, .8), .01); s.box(x1, x1 + .05, y0, y1, z + .03, mat.tint(.8, .8, .8), .01); s.box(x0, x1, y0, y0 + .08, z + .015, mat.tint(.7, .7, .7), .015)
def lampa(s, x, y, z, e=1.0):
    s.box(x - .015, x + .015, y, y + .30, z + .10, KOV((.03, .03, .03)), .008); s.koule(x, y, .11, z + .12, KOV((.03, .035, .03)), .8); R, lx, ly = s.reg(x - .08, x + .08, y - .08, y - .01); s.put(R, z + .16, M((.80, .70, .50), None, r=.4)); s.e[R] = e

def s24(s):   # newyorské obchody
    s.cihly('Bricks101', (.15, .062, .044), .75, 'bezna', (.24, .21, .18), tvar=.06, tmave=.05); s.zed(s.reg(0, s.W, 0, s.H)[0], -.08); H = s.H
    kam = M((.40, .37, .31), 'Concrete048', 1.6, .8, .8, 0, .001, sat=.6); al = M((.40, .41, .41), 'Metal055A', 1.2, .6, .4, .5); cer = M((.028, .030, .030), 'Metal046B', .9, .4, .45, .2); zel = M((.022, .060, .042), 'PaintedWood008C', 1, .35, .45, sat=.2)
    s.box(0, s.W, 0, .12, .0, M((.22, .215, .20), 'Concrete023', 1.6, .9, .9), .01)
    for i in range(4):
        x = i * 5.0; a, b = x + .32, x + 4.68; s.zed(s.reg(x - .32, x + .32, .12, H - .55)[0], -.02); s.box(x - .34, x + .34, 0, .55, .02, kam, .02); s.box(x - .30, x + .30, H - .78, H - .55, .03, kam, .02)
        ram = (al, zel, cer, al)[i]; s.box(a, b, .12, H - .55, -.42, ram)
        if i == 0:      # večerka
            s.box(a, b, .12, .62, -.30, ram, .015); s.okenko(a, a + 1.55, .62, 2.92, -.34, ram, .05); s.okenko(a + 1.5, a + 3.05, .62, 2.92, -.34, ram, .05); s.okenko(a + 3.0, b, 2.35, 2.92, -.40, ram, .05); dvere(s, a + 3.05, b, .12, 2.36, -.42, ram, -1)
            vystava(s, a, a + 3.0, .66, 2.9, 'police')
            for k in range(6):   # bedny s ovocem
                q = a + .06 + k * .48; s.box(q, q + .45, .30, .62, .10, M((.20, .115, .06), 'Wood049', .5, .6), .02)
                bv = [(.35, .035, .02), (.45, .17, .02), (.12, .22, .03), (.42, .33, .03), (.05, .13, .03), (.36, .06, .03)][k]
                for _ in range(26): s.koule(q + s.rng.uniform(.05, .40), s.rng.uniform(.60, .74), .042, s.rng.uniform(.03, .09), M(np.array(bv) * s.rng.uniform(.7, 1.2), None, r=.45))
            s.box(a - .1, b + .1, 3.12, 4.0, .04, M((.40, .30, .04), 'Plaster001', 1.4, .5, .35), .02); R = s.reg(a - .06, b + .06, 3.16, 3.96)[0]; s.e[R] = .55; s.text(a, b, 3.36, 3.94, 'CORNER DELI', FI, (.30, .015, .012), 1.0, .006); s.text(a + .3, b - .3, 3.17, 3.36, 'GROCERY  ·  FLOWERS  ·  COFFEE', FB, (.03, .10, .04), 1.0, 0)
            markyza(s, a - .1, b + .1, 2.50, 3.12, .04, .75, [(.030, .11, .055), (.50, .48, .42)]); s.text(a + .55, a + 1.35, 1.95, 2.30, 'OPEN', FI, (.75, .06, .04), 1, 0)
        elif i == 1:    # knihkupectví
            s.box(a, b, .12, .72, -.26, zel, .02)
            for q in np.linspace(a, b, 5)[:-1]: s.box(q + .10, q + .98, .22, .62, -.235, None, .02, 'max'); s.box(q + .16, q + .92, .28, .56, -.25, zel, .015)
            for c, d in ((a, a + 1.62), (b - 1.62, b)): s.okenko(c, d, .72, 2.45, -.28, zel, .07); s.okenko(c, d, 2.40, 3.0, -.28, zel, .06, n=3); vystava(s, c, d, .78, 2.4, 'knihy')
            dvere(s, a + 1.64, b - 1.64, .12, 2.40, -.40, zel); s.okenko(a + 1.62, b - 1.62, 2.40, 3.0, -.34, zel, .06)
            for q in (a, a + 1.62, b - 1.62, b): s.profv(q - .07, .12, 3.0, [(0, -.20), (.02, -.15), (.04, -.165), (.07, -.15), (.10, -.165), (.12, -.15), (.14, -.20)], zel)
            s.box(a - .12, b + .12, 3.02, 3.78, -.02, zel, .02); s.box(a, b, 3.10, 3.70, -.012, None, .01); s.text(a + .2, b - .2, 3.14, 3.66, 'Harlan & Finch Books', FS, (.55, .40, .15), .35, .012); s.prof(a - .16, b + .16, 3.76, [(0, -.02), (.03, .04), (.06, .05), (.10, .13), (.14, .15), (.17, .10), (.19, -.05)], zel)
            for q in np.linspace(a + .6, b - .6, 4): lampa(s, q, 3.80, .02)
        elif i == 2:    # nudle
            s.box(a, b, .12, .60, -.28, M((.10, .012, .010), 'Tiles107', .8, 1, .25), .01); s.okenko(a, a + 2.1, .60, 3.0, -.30, cer, .05); s.okenko(a + 3.05, b, .60, 3.0, -.30, cer, .05); s.okenko(a + 2.05, a + 3.1, 2.35, 3.0, -.36, cer, .05); dvere(s, a + 2.1, a + 3.05, .12, 2.36, -.40, cer)
            vystava(s, a, a + 2.1, .62, 2.6, 'stolky'); vystava(s, a + 3.05, b, .62, 2.6, 'stolky')
            s.box(a - .1, b + .1, 3.08, 3.95, .06, M((.30, .018, .014), 'Plaster001', 1.3, .4, .3), .02); R = s.reg(a - .06, b + .06, 3.12, 3.91)[0]; s.e[R] = .45; s.text(a + .1, b - .1, 3.18, 3.86, 'LUCKY NOODLE', FI, (.80, .76, .66), 1.0, .005)
            R, lx, ly = s.reg(a + .35, a + 1.65, 1.75, 2.35); u = (lx / 1.3 * 2 - 1); t = ly / .6; hh = np.abs(t - .35 + .25 * np.sqrt(np.clip(1 - u * u, 0, 1)) - .10) < .025; m = np.broadcast_to(hh | ((np.abs(t - .35) < .03) & (np.abs(u) < 1)), s.z[R].shape); s.c[R] = np.where(m[..., None], (.05, .55, .70), s.c[R]); s.e[R] = np.where(m, 1, s.e[R]); s.g[R] = np.where(m, 0, s.g[R])
            for k in range(3): R, lx, ly = s.reg(a + .75 + k * .22, a + .83 + k * .22, 2.15, 2.55); m = np.broadcast_to(np.abs(lx - .04 - .022 * np.sin(ly * 22)) < .012, s.z[R].shape); s.c[R] = np.where(m[..., None], (.8, .12, .25), s.c[R]); s.e[R] = np.where(m, 1, s.e[R]); s.g[R] = np.where(m, 0, s.g[R])
        else:           # stažená roleta
            ro = M((.30, .305, .30), 'CorrugatedSteel005', 1.6, .8, .5, .35, .0002, sat=.6); s.box(a, b, .12, 3.05, -.30, al); roleta(s, a + .08, a + 3.05, .12, 2.92, -.22, ro); s.box(a, a + 3.15, 2.90, 3.10, -.05, ro, .02)
            dvere(s, a + 3.2, b - .02, .12, 2.42, -.34, cer); s.okenko(a + 3.18, b, 2.42, 3.05, -.32, cer, .05)
            sprej(s, a + .3, a + 2.7, .6, 2.1, [(.05, .13, .26), (.30, .05, .13), (.035, .035, .04)])
            s.box(a - .1, b + .1, 3.12, 3.92, .02, M((.46, .45, .41), 'Plaster007', 1.5, .8, .5), .02); s.text(a + .1, b - .1, 3.28, 3.86, 'SHOE REPAIR', FB, (.035, .06, .18), .25, .006); s.text(a + .4, b - .4, 3.15, 3.28, 'KEYS CUT WHILE YOU WAIT', FB, (.25, .03, .02), .25, 0)
    s.prof(0, s.W, H - .55, [(0, -.05), (.03, .02), (.10, .03), (.12, .08), (.20, .09), (.24, .20), (.34, .24), (.40, .24), (.44, .16), (.55, -.05)], kam); zuborez(s, 0, s.W, H - .43, H - .33, .14, kam, .16)
    s.pocasi(.45, .8, (.45, .43, .40), .4, .08, rmax=.9); s.hotovo()

def s25(s):   # skleněná hala
    zu = M((.10, .10, .10), 'Granite002A', 1.1, .8, .22, 0, .0002, sat=.4); ne = HLINIK((.42, .43, .44), .30, .8); tm = KOV((.035, .037, .04), .35, .6); G = (.022, .030, .034); H = s.H; s.box(0, s.W, 0, H, -.55, tm)
    s.zdivo(zu, 1.5, .75, .006, .004, bond=0, tvar=.05); s.wall = (s.c.copy(), s.b.copy(), s.r.copy()); s.z[:] = -.55
    for i in range(4):
        x = i * 3.0; a, b = x, x + 3.0
        for k in range(2):
            c = x + 1.5 * k
            for y0, y1 in ((.10, 2.55), (2.60, 4.95)): s.sklo(c + .02, c + 1.48, y0, y1, -.42, G, tilt=.5)
        s.box(a, b, 2.55, 2.61, -.36, ne, .012, bx=False); s.box(a, b, 0, .10, -.38, ne, .012, bx=False)
        if i == 1:      # karuselové dveře
            s.box(a + .35, b - .35, .02, 2.55, -.40, tm); R, lx, ly = s.reg(a + .40, b - .40, .06, 2.38); w = 2.2; u = lx / w * 2 - 1; 
            for k in range(6): c = a + .42 + k * 2.16 / 6; s.sklo(c + .015, c + .345, .10, 2.34, -.30 + .16 * math.sqrt(max(0, 1 - ((k + .5) / 3 - 1) ** 2)), G, tilt=.4); R2 = s.reg(c + .015, c + .345, .10, 2.34)[0]; s.tx[R2] += .5 * ((k + .5) / 3 - 1)
            s.box(a + .35, b - .35, 2.36, 2.62, -.10, ne, .05); s.box(a + 1.48, a + 1.52, .10, 2.34, -.12, ne, .01); s.box(a + .38, b - .38, .02, .10, -.14, ne, .02)
        elif i in (0, 2):
            for k in range(2): dvere(s, x + .55 + .95 * k, x + 1.48 + .95 * k, .02, 2.40, -.38, ne, 1 if k == 0 else -1, G)
        s.box(x - .04, x + .04, .0, 5.0, -.20, ne, .015); s.box(x + 1.485, x + 1.515, 2.6, 5.0, -.32, ne, .01)
    for i in (0, 2): s.zed(s.reg(i * 3.0 - .42, i * 3.0 + .42, 0, H)[0], -.02)
    s.zed(s.reg(0, s.W, 5.0, H)[0], 0); s.box(0, s.W, 4.93, 5.02, -.03, ne, .015, bx=False)
    # markýza z nerezu nad vchodem + číslo domu
    s.box(.6, 5.4, 2.70, 2.98, .30, ne, .03); s.box(.6, 5.4, 2.70, 2.74, .28, M((.75, .72, .64), None, r=.4)); R = s.reg(.75, 5.25, 2.70, 2.735)[0]; s.e[R] = .9
    s.text(1.6, 4.4, 5.22, 5.74, '240 ALDER PLAZA', FL, (.62, .60, .56), 1.0, .025); s.text(8.35, 9.65, 5.22, 5.70, '240', FB, (.62, .60, .56), 1.0, .025)
    s.pocasi(.2, .7, (.6, .59, .57), .2, .03, rmax=.9); s.hotovo()

def s26(s):   # přízemí řadového domu
    T = (.150, .085, .056); br = M(T, 'Concrete012', 2.0, .8, .85, 0, .0022, .1, sat=.4); zel = KOV((.018, .018, .019), .5, .4); H = s.H
    s.zdivo(br, 1.0, .38, .022, .016, tvar=.05, barvar=.012, bev=.02, rows=10); s.wall = (s.c.copy(), s.b.copy(), s.r.copy()); s.zed(s.reg(0, s.W, 0, H)[0], 0); drv = M((.055, .020, .012), 'Wood026', .9, .8, .35, 0, .0005)
    for i in range(4):
        x = i * 3.0; m = x + 1.5
        if i == 0:      # schodiště a hlavní dveře
            y0 = 1.32; a, b = m - .62, m + .62; s.box(a - .28, b + .28, y0, H - .24, .06, br, .02); s.box(a - .10, b + .10, y0, H - .30, .02, br, .02); R, _, _ = s.reg(a, b, y0, H - .38); s.put(R, -.40, br)
            for c, d, e in ((a + .04, m - .01, 1), (m + .01, b - .04, 1)):
                s.box(c, d, y0, y0 + 1.72, -.33, drv, .01); s.sklo(c + .10, d - .10, y0 + .80, y0 + 1.60, -.36, (.028, .034, .036)); s.zaclona(c, d, y0 + .8, y0 + 1.6, 'vitraz', (.26, .25, .23)); s.box(c + .09, d - .09, y0 + .12, y0 + .66, -.31, None, .02); s.box(c + .14, d - .14, y0 + .17, y0 + .61, -.325, None, .015)
            s.koule(m + .06, y0 + .72, .03, -.33, M((.45, .30, .10), None, r=.25, met=1)); s.okenko(a + .02, b - .02, y0 + 1.74, H - .39, -.33, drv, .05); s.text(m - .25, m + .25, y0 + 1.82, y0 + 2.0, '418', FS, (.60, .45, .16), .2, 0)
            s.prof(a - .42, b + .42, H - .31, [(0, .05), (.03, .10), (.06, .11), (.10, .20), (.16, .24), (.20, .24), (.24, .10)], br)
            for q in (a - .20, b + .20): R, lx, ly = s.reg(q - .08, q + .08, H - .80, H - .29); s.put(R, .06 + .13 * (ly / .5) ** 1.7, br, 'max')
            for k in range(8): s.box(a - .20, b + .20, 1.32 - .165 * (k + 1), 1.32 - .165 * k, .06 + .115 * k, br.tint(*(np.ones(3) * s.rng.uniform(.9, 1.08))), .018); R = s.reg(a - .2, b + .2, 1.32 - .165 * (k + 1), 1.32 - .165 * (k + 1) + .02)[0]; s.c[R] *= .6
            for sg in (-1, 1):       # zídky a kované zábradlí
                q = m + sg * .95; R, lx, ly = s.reg(q - .13, q + .13, 0, 1.40); s.put(R, .12 + .85 * (1 - ly / 1.4), br)
                for k in range(9): yy = .30 + k * .15; s.box(q - .012, q + .012, yy, yy + .92, .95 - .085 * k, zel, .008, 'max')
                R, lx, ly = s.reg(q - .03, q + .03, 1.1, 2.4); s.put(R, .97 - .55 * (ly / 1.3), zel, 'max')
                s.box(q - .07, q + .07, 0, 1.18, .97, zel, .02, 'max'); s.koule(q, 1.24, .08, .95, zel)
            lam = M((.78, .66, .45), None, r=.3)
            for q in (a - .19, b + .19): R = s.box(q - .06, q + .06, y0 + 1.45, y0 + 1.72, .16, lam, .02); s.e[R] = .9; s.box(q - .075, q + .075, y0 + 1.70, y0 + 1.80, .18, zel, .03); s.box(q - .05, q + .05, y0 + 1.38, y0 + 1.46, .15, zel, .02)
        else:
            w = .55; y0, y1 = 1.62, 3.26; a, b = m - w, m + w; s.box(a - .16, b + .16, y0, y1 + .20, .05, br, .02); R, _, _ = s.reg(a, b, y0, y1); s.put(R, -.24, br); ram = KOV((.035, .030, .026) if i != 2 else (.36, .35, .31)); s.posuvne(a, b, y0, y1, -.17, ram, p=.9, druhy=('roleta', 'zaluzie', 'vitraz'))
            s.prof(a - .22, b + .22, y0 - .15, [(0, .03), (.03, .08), (.06, .11), (.13, .12), (.15, .06)], br); s.prof(a - .24, b + .24, y1 + .18, [(0, .05), (.04, .10), (.07, .15), (.12, .17), (.15, .05)], br)
            for q in np.linspace(a + .06, b - .06, 8): s.box(q - .010, q + .010, y0, y1 - .02, .03, zel, .007, by=False)     # mříž
            for q in (.10, .78, 1.45): s.box(a - .01, b + .01, y0 + q, y0 + q + .035, .035, zel, .008)
            R, lx, ly = s.reg(a + .06, b - .06, y0 + .82, y0 + 1.42); f = np.abs(np.hypot((lx % .14) - .07, (ly % .14) - .07) - .055) < .010; s.put(R, .03, zel, 'max', np.broadcast_to(f & (ly < .14), s.z[R].shape))
            # sklepní okno a popelnice / květináč
            s.box(a - .06, b + .06, .28, .98, .03, br, .02); R, _, _ = s.reg(a, b, .34, .92); s.put(R, -.20, br); s.okenko(a, b, .34, .92, -.15, KOV((.10, .10, .09)), .05, n=2); s.nahodna(a, b, .34, .92, .8, ('zaluzie', 'vitraz'))
            for q in np.linspace(a + .05, b - .05, 9): s.box(q - .010, q + .010, .32, .94, .02, zel, .007, by=False)
            if i == 2:
                for q, c in ((x + .30, (.03, .055, .035)), (x + .62 - .62, (.05, .05, .055))): s.box(q - .22, q + .22, 0, .85, .55, M(c, 'Plaster001', .7, .4, .5), .05); s.box(q - .24, q + .24, .82, .92, .60, M(np.array(c) * 1.2, None, r=.5), .03)
    s.prof(0, s.W, 1.14, [(0, 0), (.02, .05), (.08, .06), (.10, .08), (.13, .08), (.16, 0)], br); s.prof(0, s.W, H - .14, [(0, 0), (.03, .06), (.07, .08), (.10, .13), (.14, .05)], br)
    s.pocasi(.45, .8, (.48, .46, .44), .5, .10, rmax=1.0, saze=(.52, .50, .49)); s.hotovo()

def s27(s):   # nákladové rampy
    H = s.H; be = M((.33, .32, .295), 'Concrete023', 2.4, .9, .85, 0, .0012, sat=.5); s.cihly('Bricks059', (.34, .325, .29), .35, 'bezna', (.30, .28, .25), course=.0677, sat=.25, tvar=.03); s.zed(s.reg(0, s.W, 0, H)[0], -.02); pl = [(.30, .31, .31), (.075, .13, .20), (.36, .35, .32), (.13, .055, .035)]
    zl = M((.50, .32, .02), 'Plaster007', .8, .8, .6); gu = M((.018, .018, .018), 'Asphalt015', .6, .5, .9)
    s.box(0, s.W, 0, 1.15, .06, be, .02, bx=False)
    for i in range(4):
        x = i * 6.0; a, b = x + 1.0, x + 4.3; ro = M(pl[i], 'CorrugatedSteel005', 1.8, .7, .5, .25, .0003, sat=.5); y0, y1 = 1.18, 4.18
        s.box(a - .16, b + .16, y0, y1 + .16, .07, KOV((.10, .10, .10), .5, .3), .015); s.box(a, b, y0, y1, -.20, ro)
        otev = i == 1
        # sekční vrata: 6 sekcí
        for k in range(6):
            yy = y0 + (y1 - y0) * k / 6
            if otev and k < 3: continue
            s.box(a, b, yy + .008, yy + (y1 - y0) / 6 - .004, -.12, ro.tint(*(np.ones(3) * s.rng.uniform(.93, 1.05))), .015)
            for q in np.arange(.10, .48, .075): s.box(a + .02, b - .02, yy + q, yy + q + .02, -.13, ro, .008)
            if k == 3:
                for q in (a + .45, b - 1.05): s.okenko(q, q + .6, yy + .14, yy + .38, -.11, KOV((.03, .03, .03)), .035)
        if otev:         # otevřená vrata: tmavý vnitřek s paletami, svítí
            R = s.box(a, b, y0, y0 + 1.5, -.75, M((.045, .043, .040), 'Concrete030', 1.5, .8, .9)); s.e[R] = .10
            for q in (a + .35, a + 1.75):
                for t in range(3): s.box(q, q + 1.05, y0 + .12 + t * .36, y0 + .46 + t * .36, -.60, M((.20, .125, .065), 'Wood049', .7, .4, .8).tint(*(np.ones(3) * s.rng.uniform(.7, 1.1))), .015)
        for q in (a - .02, b - .20): s.box(q, q + .22, .62, 1.14, .22, gu, .03)       # nárazníky
        for q in (a - .40, b + .28):                      # žlutočerné sloupky
            R = s.box(q, q + .12, 0, 1.25, .30, zl, .04, by=False); Rr, lx, ly = s.reg(q, q + .12, 0, 1.25); s.c[Rr] = np.where((((lx + ly) / .22) % 1 < .5)[..., None], np.array((.02, .02, .02), np.float32), s.c[Rr])
        s.box(x + 1.0, x + 1.62, 4.44, 4.94, .03, M((.55, .55, .52), 'Plaster001', 1, .4, .5), .01); s.text(x + 1.02, x + 1.60, 4.47, 4.91, str(i + 1), FI, (.025, .025, .03), 0, .003)
        R = s.box(x + 2.45, x + 2.85, 4.52, 4.70, .22, KOV((.12, .12, .12)), .02); R = s.box(x + 2.48, x + 2.82, 4.51, 4.555, .24, M((.8, .75, .6), None, r=.4)); s.e[R] = 1
        if i % 2 == 0:   # dveře pro obsluhu a schody
            s.box(x + 4.75, x + 5.65, 1.15, 3.25, .03, KOV((.10, .11, .12)), .012); s.box(x + 4.81, x + 5.59, 1.17, 3.19, -.03, M((.16, .17, .165), 'Metal055A', 1.2, .6, .5, .1), .012); s.okenko(x + 5.05, x + 5.35, 2.45, 2.95, -.02, KOV((.08, .08, .08)), .03); s.koule(x + 5.52, 2.12, .035, -.03, HLINIK())
            for k in range(6): s.box(x + 4.7, x + 5.7, 1.15 - .19 * (k + 1), 1.15 - .19 * k, .10 + .10 * k, be, .012)
        else:
            s.box(x + 4.8, x + 5.45, 1.9, 2.7, .16, M((.32, .33, .33), 'Metal055A', 1, .6, .5, .2), .015); s.box(x + 5.09, x + 5.14, 2.7, H, .09, HLINIK(), .02); s.box(x + 4.85, x + 5.4, 3.3, 3.75, .02, M((.55, .53, .48), 'Plaster001', 1, .4, .5), .01); s.text(x + 4.88, x + 5.37, 3.52, 3.72, 'DOCK', FI, (.35, .03, .02), 0, 0); s.text(x + 4.88, x + 5.37, 3.33, 3.5, 'NO IDLING', FB, (.03, .03, .03), 0, 0)
    s.prof(0, s.W, H - .10, [(0, -.02), (.01, .05), (.08, .06), (.10, .0)], KOV((.16, .17, .17), .5, .3))
    n = s.sum_(.05, 1.0) * .6 + s.sum_(.7) * .7; q = np.clip((n - 1.3) * .8, 0, .5)[..., None] * (s.g < .1)[..., None] * (1 - s.e)[..., None]; s.c = s.c * (1 - q) + q * np.array([.12, .075, .05], np.float32)
    s.pocasi(.6, 1.1, (.42, .40, .37), .4, .10, rmax=1.0); s.hotovo()

def s28(s):   # dubajské arkády
    pi = M((.47, .355, .225), 'Concrete012', 2.0, .75, .82, 0, .0016, .1, sat=.55); ps = pi.tint(1.13, 1.17, 1.24); H = s.H; br = KOV((.10, .070, .040), .4, .6); G = (.026, .034, .036)
    s.zdivo(pi, .80, .50, .006, .004, tvar=.05, barvar=.012, bev=.005); s.wall = (s.c.copy(), s.b.copy(), s.r.copy()); s.zed(s.reg(0, s.W, 0, H)[0], 0)
    ob = [('مقهى', 'CAFÉ', (.06, .045, .03), (.75, .62, .40), 'stolky'), ('عطور', 'PERFUMES', (.05, .015, .035), (.72, .60, .46), 'parfemy'), ('ذهب', 'GOLD & JEWELLERY', (.02, .035, .03), (.80, .58, .18), 'zlato'), ('أزياء', 'FASHION', (.40, .39, .36), (.05, .05, .06), 'figuriny')]
    for i in range(4):
        x = i * 5.0; m = x + 2.5; w = 1.95; a, b = m - w, m + w; yk = 2.22; R0 = w * 1.10; top = yk + (R0 ** 2 - (R0 - w) ** 2) ** .5
        def mask(lx, ly, ex): q = np.abs(lx); r = R0 + ex; return (q < w + ex) & ((ly < yk) | (np.hypot(q + R0 - w, np.maximum(ly - yk, 0)) < r))
        R, lx, ly = s.reg(x + .12, x + 4.88, 2.24, H - .35); s.put(R, .02, ps); g = girih(lx, ly, .42); s.put(R, .02 + .028 * (1 - np.clip((g * .42 - .014) / .010, 0, 1)), None, 'max')
        for ex, z in ((.24, .07), (.17, .03), (.10, .06), (0, -.15)): R, lx, ly = s.reg(a - ex, b + ex, 0 if ex < .2 else yk, top + ex); s.put(R, z, ps, 'set', np.broadcast_to(mask(lx - w - ex, ly + (0 if ex < .2 else yk), ex), s.z[R].shape))
        R, lx, ly = s.reg(a, b, 0, top); mk = np.broadcast_to(mask(lx - w, ly, 0), s.z[R].shape); st = [A[R].copy() for A in (s.z, s.c, s.b, s.r, s.m)]
        ar, en, bg, fg, dr = ob[i]; bm = M(bg, 'Plaster001', 1.4, .4, .4)
        s.box(a, b, 0, top, -1.15, ps); s.box(a, b, 0, .06, -.9, M((.30, .27, .23), 'Marble012', 1.2, .5, .3)); s.okenko(a + .1, m - .55, .10, 2.72, -1.08, br, .05, G); s.okenko(m + .55, b - .1, .10, 2.72, -1.08, br, .05, G)
        for k in (0, 1): dvere(s, m - .55 + .55 * k, m + .55 * k, .06, 2.40, -1.10, br, 1 - 2 * k, G)
        s.okenko(m - .55, m + .55, 2.40, 2.72, -1.10, br, .04, G); vystava(s, a + .1, m - .55, .14, 2.7, dr); vystava(s, m + .55, b - .1, .14, 2.7, dr)
        s.box(a, b, 2.74, 3.62, -.98, bm, .02); R2 = s.reg(a + .04, b - .04, 2.78, 3.58)[0]; s.e[R2] = .10 if max(bg) < .1 else .55; s.text(a + .5, b - .5, 3.14, 3.58, ar, FA, fg, 1.0, .015, arab=True); s.text(a + .5, b - .5, 2.82, 3.10, en, FL, fg, 1.0, .015)
        s.okenko(a, b, 3.66, top, -1.10, br, .05, G, 5, 1)
        R3 = s.box(m - .11, m + .11, top - .62, top - .24, -.55, M((.80, .62, .35), None, r=.4), .05); s.e[R3] = .9; s.box(m - .012, m + .012, top - .25, top, -.55, br); s.box(m - .13, m + .13, top - .27, top - .22, -.52, br, .02); s.box(m - .13, m + .13, top - .64, top - .60, -.52, br, .02)
        for A, B in zip((s.z, s.c, s.b, s.r, s.m), st): A[R] = np.where(mk if A.ndim == 2 else mk[..., None], A[R], B)
        for A in (s.g, s.tx, s.ty, s.e): A[R] = np.where(mk, A[R], 0)
        # pilíř: sokl, patka oblouku, lampa
        s.box(x - .56, x + .56, 0, .60, .10, ps, .03, 'max'); s.prof(x - .56, x + .56, yk - .16, [(0, .0), (.03, .07), (.06, .10), (.12, .12), (.16, .06)], ps); R4 = s.box(x - .09, x + .09, 1.72, 2.10, .20, M((.80, .64, .40), None, r=.4), .03); s.e[R4] = .8; s.box(x - .11, x + .11, 2.08, 2.18, .22, br, .03); s.box(x - .11, x + .11, 1.66, 1.74, .22, br, .03)
    s.prof(0, s.W, H - .34, [(0, .0), (.03, .06), (.08, .07), (.10, .12), (.18, .14), (.22, .22), (.30, .24), (.34, .10)], ps); vejcovec(s, 0, s.W, H - .24, H - .14, .13, .03, .16, ps)
    s.pocasi(.35, .8, (.64, .58, .50), .25, .07, rmax=1.4, saze=(.70, .62, .52)); s.hotovo()

# ------------------------------------------------------------------ střechy, dlaždice 12 m, nahoru = proti spádu
STRECHY = ['lepenka', 'folie', 'dlazba', 'sindel', 'taska', 'plech', 'beton_prach']
def skvrny(s, m, prah, k, barva, ost=2.0):
    q = np.clip((s.sum_(m) - prah) * ost, 0, 1)[..., None] * k; s.c = s.c * (1 - q * (1 - np.array(barva, np.float32))); return q[..., 0]
def strecha(i):
    s = Fas(100 + i, STRECHY[i], 1, 1, 12., 12.); A = s.reg(0, 12, 0, 12)[0]
    if i == 0:
        s.put(A, 0, M((.115, .112, .106), 'Gravel040', 1.5, .9, .92, 0, .006)); c2 = s.c.copy()
        s.paint(A, M((.070, .069, .068), 'Asphalt015', 1.5, .8, .85, 0, .001)); lep = s.c.copy(); lb = s.b.copy(); n = s.sum_(.8) * .7 + s.sum_(.12) * .5; q = np.clip(n * 1.3 + 1.7, 0, 1); s.c = c2 * q[..., None] + lep * (1 - q[..., None])
        d = s.det('Gravel040', 1.5)[1] * .005; s.b = d * q + lb * (1 - q)
        for k in range(12): R, lx, ly = s.reg(0, 12, k - .05, k + .05); w = .5 + .5 * np.cos((ly - .05) / .05 * np.pi); s.b[R] += .006 * w; s.c[R] *= 1 - .35 * w[..., None]
        for _ in range(9):
            x, y, w, h = s.rng.uniform(0, 12), s.rng.uniform(0, 12), s.rng.uniform(.4, 2.2), s.rng.uniform(.4, 1.5); R, _, _ = s.reg(x, x + w, y, y + h); s.put(R, .006, M(np.array((.060, .060, .061)) * s.rng.uniform(.8, 1.5), 'Asphalt031', 1.2, .8, .8, 0, .001))
        skvrny(s, 1.8, .7, .4, (.55, .53, .50), 1.0); s.r = np.clip(s.r - .15 * np.clip(s.sum_(1.8) - .7, 0, 1), 0, 1)
    elif i == 1:
        s.put(A, 0, M((.60, .60, .575), 'PaintedPlaster017', 3.0, .7, .45, 0, .0010, sat=.4))
        for k in range(6): s.box(0, 12, k * 2, k * 2 + .13, .006, None, .008, bx=False); R = s.reg(0, 12, k * 2 - .03, k * 2)[0]; s.c[R] *= .72
        for k in range(6): x = s.rng.uniform(0, 12); s.box(x, x + .13, k * 2, k * 2 + 2, .008, None, .008); R = s.reg(x - .03, x, k * 2, k * 2 + 2)[0]; s.c[R] *= .75
        for _ in range(7): x, y = s.rng.uniform(0, 12, 2); w, h = s.rng.uniform(.25, .9, 2); s.box(x, x + w, y, y + h, .008, M(np.array((.66, .66, .64)) * s.rng.uniform(.85, 1.05), 'Plaster001', 1.5, .5, .4), .01)
        for m, p, k, b in ((1.6, .5, .5, (.52, .48, .42)), (.35, 1.0, .35, (.6, .56, .5)), (3, .2, .3, (.66, .63, .58)), (.05, 1.6, .3, (.45, .43, .4))): skvrny(s, m, p, k, b, 1.1)
        s.b += .003 * s.sum_(.9)
    elif i == 2:
        s.zdivo(M((.29, .28, .255), 'Concrete023', 1.6, 1.1, .85, 0, .0016, sat=.7), .60, .60, .012, .014, bond=0, tvar=.09, barvar=.01, bev=.006, hvar=.0012, sparat=(.06, .058, .05))
        for m, p, k, b in ((1.4, .5, .5, (.50, .50, .46)), (.3, 1.1, .45, (.45, .47, .38)), (.08, 1.7, .5, (.35, .36, .30))): skvrny(s, m, p, k, b, 1.2)
    elif i == 3:
        nr, nc = 84, 40; ry = 12 / nr; rx = 12 / nc; r = np.floor(s.Y / ry).astype(int); f = (s.Y / ry) % 1; off = s.rng.random(nr); X = s.X[None] / rx + off[r % nr][:, None] * 3; c = np.floor(X).astype(int) % nc; fx = X % 1
        t = 1 + s.rng.normal(0, .11, (nr, nc)); bv = s.rng.normal(0, .035, (nr, nc, 3)); s.paint(A, M((.105, .098, .090), 'Asphalt031', 1.4, 1.2, .92, 0, .0014)); s.c *= (t[r % nr][np.arange(N)[:, None], c][..., None] + bv[r % nr][np.arange(N)[:, None], c]).astype(np.float32)
        s.z[:] = (.010 * (1 - f))[:, None]; sl = (np.minimum(fx, 1 - fx) * rx < .005); s.z -= .007 * sl * (f < .93)[:, None]; s.c *= np.where(sl, .45, 1)[..., None]; s.c *= (1 - .45 * np.clip((f - .90) / .1, 0, 1))[:, None, None]
        for m, p, k, b in ((1.5, .5, .35, (.55, .55, .52)), (.35, 1.0, .3, (.6, .62, .5)), (.12, 1.8, .3, (1.5, 1.45, 1.35))): skvrny(s, m, p, k, b, 1.2)
    elif i == 4:
        nr, nc = 36, 54; ry = 12 / nr; rx = 12 / nc; r = np.floor(s.Y / ry).astype(int); f = (s.Y / ry) % 1; X = s.X[None] / rx; c = np.floor(X).astype(int) % nc; u = X % 1
        s.paint(A, M((.27, .125, .072), 'RoofingTiles012A', 2.2, .9, .8, 0, .0012, sat=.9)); t = 1 + s.rng.normal(0, .10, (nr, nc)); bv = s.rng.normal(0, .03, (nr, nc, 3)); s.c *= (t[r][:, c[0]][..., None] + bv[r][:, c[0]]).astype(np.float32).clip(.35, 1.7)
        pr = np.where(u < .62, np.sqrt(np.clip(1 - ((u - .31) / .33) ** 2, 0, 1)) * .055, -.018 * np.sqrt(np.clip(1 - ((u - .81) / .21) ** 2, 0, 1))); jit = s.rng.normal(0, .003, (nr, nc))
        s.z[:] = pr + (.020 * (1 - f))[:, None] + jit[r][:, c[0]]; s.c *= (1 - .55 * np.clip((f - .92) / .08, 0, 1))[:, None, None]
        for m, p, k, b in ((1.2, .5, .4, (.55, .5, .45)), (.15, 1.2, .4, (.4, .4, .33))): skvrny(s, m, p, k, b, 1.2)
    elif i == 5:
        s.put(A, 0, M((.34, .36, .37), 'CorrugatedSteel005', 4.0, .8, .42, .5, .0004, sat=.5)); nc = 26; p = 12 / nc; t = 1 + s.rng.normal(0, .04, nc); s.c *= t[(s.X / p).astype(int) % nc][None, :, None].astype(np.float32); s.b += .0025 * s.sum_(.35, 1.8)
        for k in range(nc): s.profv(k * p - .025, 0, 12, [(0, 0), (.008, .035), (.012, .045), (.038, .045), (.042, .035), (.05, 0)], None); R = s.reg(k * p + .025, k * p + .05, 0, 12)[0]; s.c[R] *= .75
        for k in range(3): R = s.reg(0, 12, k * 4 + 1, k * 4 + 1.02)[0]; s.c[R] *= .55; s.z[R] -= .004
        q = skvrny(s, .5, 1.0, .5, (.62, .42, .30), .9); skvrny(s, 2, .4, .3, (.7, .68, .66), 1.)
    else:
        s.put(A, 0, M((.40, .335, .25), 'Concrete012', 3.0, 1.0, .9, 0, .0018, sat=.7)); s.c *= (.8 + .4 * s.det('Concrete023', 2.0)[0] ** 1.0) / 1.2
        for k in range(3): R = s.reg(0, 12, k * 4, k * 4 + .02)[0]; s.z[R] = -.008; s.c[R] *= .5; R = s.reg(k * 4, k * 4 + .02, 0, 12)[0]; s.z[R] = -.008; s.c[R] *= .5
        n = s.sum_(1.3) * .7 + s.sum_(.2) * .35; q = np.clip(n * .9, 0, .85)[..., None]; s.c = s.c * (1 - q) + q * np.array((.47, .36, .235), np.float32) * s.det('Plaster003', 1.5)[0]; s.b = s.b * (1 - q[..., 0]) + .006 * q[..., 0]
        for _ in range(4): x, y = s.rng.uniform(0, 12, 2); w, h = s.rng.uniform(.4, 1.6, 2); R = s.reg(x, x + w, y, y + h)[0]; s.c[R] *= s.rng.uniform(.75, 1.2)
        for m, p, k, b in ((.9, .8, .4, (.5, .47, .43)), (.06, 1.7, .4, (.45, .42, .4))): skvrny(s, m, p, k, b, 1.2)
    z = s.z + s.b; zm = float(z.max()); dep = max(.02, zm - float(z.min())); dx = (np.roll(z, -1, 1) - np.roll(z, 1, 1)) / (2 * s.px); dy = (np.roll(z, -1, 0) - np.roll(z, 1, 0)) / (2 * s.py)
    l = np.hypot(dx, dy); q = np.where(l > 2.2, 2.2 / np.maximum(l, 1e-6), 1); n = np.dstack([-dx * q, -dy * q, np.ones_like(dx)]); n /= np.linalg.norm(n, axis=-1, keepdims=True); ar = lambda a: cv2.resize(a.astype(np.float32), (1024, 1024), interpolation=cv2.INTER_AREA); n = ar(n); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    os.makedirs(VEN, exist_ok=True); uloz(f'{VEN}/strecha_{i}_a.webp', np.clip(np.dstack([srgb(ar(s.c)), ar(s.r)])[::-1], 0, 1), 91); uloz(f'{VEN}/strecha_{i}_n.webp', np.clip(np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, 1 + (ar(z) - zm) / dep])[::-1], 0, 1), 0)
    json.dump({'id': i, 'name': STRECHY[i], 'depth': round(dep, 3)}, open(f'{PRACE}/smeta_{i}.json', 'w')); json.dump(sorted(POUZITE), open(f'{PRACE}/zdroje_s{i}.json', 'w')); print('strecha', i, STRECHY[i], round(dep, 3), s.c.mean((0, 1)).round(3), flush=True)

# --konec stylu--
STYLY = [('sklo_modre', 8, 4, 1.5, 4.0), ('sklo_tmave', 8, 4, 1.5, 3.9), ('sklo_pasy', 8, 4, 1.5, 3.9), ('sklo_zelene', 8, 4, 1.5, 3.9), ('hlinik_piloty', 4, 4, 3.0, 3.8),
    ('vapenec', 4, 4, 2.8, 3.8), ('terakota', 4, 4, 3.0, 3.9), ('cihla_cervena', 4, 4, 2.6, 3.2), ('cihla_hneda', 4, 4, 2.2, 3.4), ('cihla_bila', 4, 4, 3.4, 2.9), ('cihla_svetla', 4, 4, 3.0, 3.1),
    ('litina', 4, 4, 2.4, 4.2), ('beton_rastr', 4, 4, 4.7, 4.7), ('sidliste', 4, 4, 3.2, 2.8), ('sklad', 4, 4, 3.6, 4.4), ('plech', 4, 2, 6.0, 5.0), ('siding', 4, 4, 3.0, 2.9), ('omitka_vila', 4, 4, 3.4, 3.4),
    ('balkony', 4, 4, 4.0, 3.3), ('sklo_zlate', 8, 4, 1.5, 3.9), ('sklo_stribrne', 8, 4, 1.5, 4.0), ('omitka_vez', 4, 4, 3.6, 3.4), ('arabeska', 4, 4, 3.0, 3.6), ('garaz', 4, 4, 5.0, 3.1),
    ('vyklad_ny', 4, 1, 5.0, 4.6), ('vyklad_moderni', 4, 1, 3.0, 6.0), ('vyklad_dum', 4, 1, 3.0, 3.8), ('rampa_sklad', 4, 1, 6.0, 5.0), ('vyklad_dubaj', 4, 1, 5.0, 5.0)]

def stahni():
    """stáhne použité materiály ambientCG (CC0) do pracovní složky"""
    for q in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'zdroje_fasady.json'))):
        if q['author'].startswith('Lennart') and not glob.glob(f"{ZDROJ}/{q['id']}/*_Color.jpg"):
            d = f"{ZDROJ}/{q['id']}"; os.makedirs(d, exist_ok=True); subprocess.run(['curl', '-sL', '-o', d + '.zip', f"https://ambientcg.com/get?file={q['id']}_1K-JPG.zip"], check=True); subprocess.run(['unzip', '-qo', '-j', d + '.zip', '*.jpg', '-d', d], check=True)
def fasada(i):
    n, b, f, w, h = STYLY[i]; s = Fas(i, n, b, f, w, h); globals()[f's{i:02d}'](s)
    json.dump(sorted(POUZITE), open(f'{PRACE}/zdroje_{i:02d}.json', 'w'))
def tabulka():
    L = [json.load(open(p)) for p in sorted(glob.glob(PRACE + '/meta_*.json'))]; json.dump({'layers': L}, open(VEN + '/fasady.json', 'w'), indent=1)

# ================================================================== náhledy
def nacti(i, pre='fas_%02d'):
    f = lambda k: np.asarray(Image.open(f'{VEN}/{pre % i}_{k}.webp')).astype(np.float32)[::-1] / 255
    return f('a'), f('n'), f('m')
_ok = {}
def okoli():
    if 'e' not in _ok:
        g = np.random.default_rng(5); n = cv2.GaussianBlur(np.tile(g.standard_normal((1024, 1024)).astype(np.float32), (1, 3)), (0, 0), 60)[:, 1024:2048]; n2 = cv2.GaussianBlur(g.standard_normal((1024, 1024)).astype(np.float32), (0, 0), 14); n = n / n.std() + .5 * n2 / n2.std()
        t = np.linspace(0, 1, 1024)[:, None, None]; e = np.array([.62, .72, .85]) * (1 - t) + np.array([.20, .38, .75]) * t; m = np.clip(n - .3, 0, 1)[..., None]; e = e * (1 - m) + .95 * m; x = 0
        while x < 1024:
            w = int(g.integers(50, 130)); h = int(g.integers(150, 640)); c = np.array([.20, .18, .16]) * g.uniform(.4, 1.3); e[:h, x:x + w] = c
            for yy in range(8, h - 8, 14): e[yy:yy + 8, x + 5:min(x + w - 5, 1024)] *= .55
            x += w + int(g.integers(0, 60))
        _ok['e'] = cv2.GaussianBlur(e.astype(np.float32), (0, 0), 1.2)
    return _ok['e']
def pokojik(i, W, H):
    '''vnitřek pokojů z atlasu (jen pro náhled): výřez dlaždice na každou buňku'''
    p = VEN + '/pokoje.webp'
    if not os.path.exists(p): return 0.
    A = lin(np.asarray(Image.open(p).convert('RGB')) / 255.); b, f = STYLY[i][1:3]; o = np.zeros((1024, 1024, 3), np.float32); g = np.random.default_rng(i); w = 1024 // b; h = 1024 // f
    for y in range(f):
        for x in range(b): r, c = g.integers(0, 4, 2); o[y * h:y * h + h, x * w:x * w + w] = cv2.resize(A[r * 512:r * 512 + 512, c * 512:c * 512 + 512], (w, h), interpolation=cv2.INTER_AREA)[::-1]
    return o
def nasvit(i, W, H, depth, slunce=(-.55, .62, .56), noc=False, ox=0., oy=0.):
    """přímé světlo + stín + obloha*AO; sklo odráží oblohu podle normály"""
    a, n, m = nacti(i); alb = lin(a[..., :3]); g = a[..., 3:]; nn = np.dstack([n[..., 0] * 2 - 1, n[..., 1] * 2 - 1]); nz = np.sqrt(np.clip(1 - (nn ** 2).sum(-1), .02, 1)); nn = np.dstack([nn, nz])
    L = np.array(slunce) / np.linalg.norm(slunce); z = (n[..., 2] * depth).astype(np.float32); sh = stin(z, W / 1024, H / 1024, *L.astype(np.float32), float(z.max()))[..., None]
    nl = np.clip((nn * L).sum(-1, keepdims=True), 0, 1); ao = m[..., 2:3]; r = m[..., :1]; met = m[..., 1:2]
    ob = np.array([.42, .60, .95]) * (.55 + .45 * nn[..., 1:2]) * .62 * ao + np.array([.30, .27, .23]) * .22 * (1 - nn[..., 1:2]) * ao
    sun = np.array([1.0, .93, .82]) * 3.0
    hv = L + np.array([0, 0, 1]); hv /= np.linalg.norm(hv); nh = np.clip((nn * hv).sum(-1, keepdims=True), 0, 1); al = np.maximum(r, .12) ** 2; D = al ** 2 / (np.pi * (nh ** 2 * (al ** 2 - 1) + 1) ** 2)
    F0 = .04 * (1 - met) + alb * met; spec = F0 * D * .25
    c = alb * (1 - met) * (sun * nl * sh / np.pi * 1.6 + ob) + spec * sun * nl * sh + F0 * met * np.array([.5, .6, .75]) * .8 * ao
    if noc: c = c * np.array([.010, .012, .020])
    # sklo: odraz protější strany (obloha, mraky, domy) posunutý sklonem tabulky; uvnitř pokoj
    E = okoli(); D = 150.; X = ox + (np.arange(1024) + .5) * W / 1024; Y = oy + (np.arange(1024) + .5) * H / 1024
    u = (X[None] * 1.0 + D * 2 * nn[..., 0]) / 240 * 1024; v = (Y[:, None] + D * 2 * nn[..., 1] + 60) / 240 * 1024
    refl = cv2.remap(E, (u % 1024).astype(np.float32), np.clip(v, 0, 1023).astype(np.float32), cv2.INTER_LINEAR)
    k = {0: .5, 1: .22, 2: .3, 3: .35, 4: .28, 12: .3, 18: .25, 19: .55, 20: .6, 21: .4, 25: .3}.get(i, .16); ti = alb / alb.max(-1, keepdims=True).clip(.02)
    gl = alb * 1.3 * ao + pokojik(i, W, H) * .25 * (g > .6) * .35 + refl * k * (ti * .6 + .4 if i in (0, 1, 3, 19, 20, 21) else 1) * (.4 + .6 * ao)
    if noc:     # rozsvícené pokoje: náhodné buňky, rolety prosvítají
        b, f = STYLY[i][1:3]; rg = np.random.default_rng(int(i * 7 + ox * 3 + oy * 11)); on = (rg.random((f, b)) < .42) * rg.uniform(.6, 1.2, (f, b)); on = np.kron(on, np.ones((1024 // f, 1024 // b)))[..., None]
        P = pokojik(i, W, H); q = np.clip((g - .1) / .9, 0, 1); gl = (P * q + alb * np.array([1.5, 1.05, .6]) * (1 - q) * (g > .1)) * on * 1.5 + alb * .003
    c = c * (1 - g) + gl * np.clip(g * (2.2 if noc else 1), 0, 1); e = m[..., 3:4]; c = c + alb * e * (2.2 if noc else 1.5)
    return c[::-1]
def ton(c): c = c * .95; return srgb(np.clip(c * (2.51 * c + .03) / (c * (2.43 * c + .59) + .14), 0, 1))
SKLA = (0, 1, 2, 3, 4, 12, 18, 19, 20, 21)
def nahled(ids):
    from PIL import Image as I
    for i in ids:
        q = json.load(open(f'{PRACE}/meta_{i:02d}.json')); W = q['bays'] * q['bay_m']; H = q['floors'] * q['floor_m']; c = ton(nasvit(i, W, H, q['depth']))
        im = I.fromarray((c * 255).astype(np.uint8)); os.makedirs(PRACE + '/nah', exist_ok=True); k = 1024 / max(W, H); im.save(f'{PRACE}/nah/lit_{i:02d}.png')
        I.fromarray((ton(nasvit(i, W, H, q['depth'], noc=True)) * 255).astype(np.uint8)).resize((int(W * k * .7), int(H * k * .7)), 3).save(f'{PRACE}/nah/noc_{i:02d}.png')
        t = np.vstack([np.hstack([ton(nasvit(i, W, H, q['depth'], ox=W * u, oy=H * v))[::2, ::2] if i in SKLA else c[::2, ::2] for u in range(3)]) for v in (2, 1, 0)]); t = cv2.resize(t.astype(np.float32), (int(3 * W * k * .5), int(3 * H * k * .5)), interpolation=cv2.INTER_AREA); I.fromarray((t * 255).astype(np.uint8)).save(f'{PRACE}/nah/t3_{i:02d}.png')
def listy(ids):
    from PIL import Image as I
    A = []; B = []; C = []; D = []
    for i in ids:
        a, n, m = nacti(i); A.append((i, a[::-1, :, :3])); B.append((i, np.asarray(I.open(f'{PRACE}/nah/t3_{i:02d}.png')) / 255.)); C.append((i, a[::-1, :, 3:].repeat(3, -1)))
        if os.path.exists(f'{PRACE}/nah/noc_{i:02d}.png'): D.append((i, np.asarray(I.open(f'{PRACE}/nah/noc_{i:02d}.png')) / 255.))
    for nm, L, S in (('noc', D, 620), ('albeda', A, 400), ('nasvicene_3x3', B, 620), ('sklo', C, 220)):
        T = []
        for i, im in L:
            h, w = im.shape[:2]; k = S / max(h, w); q = cv2.resize(im.astype(np.float32), (int(w * k), int(h * k)), interpolation=cv2.INTER_AREA); p = np.ones((S + 22, S + 6, 3), np.float32) * .1; p[20:20 + q.shape[0], 2:2 + q.shape[1]] = q
            p = (p * 255).astype(np.uint8).copy(); cv2.putText(p, f'{i:02d} {STYLY[i][0]}', (4, 15), 0, .5, (255, 255, 0), 1, cv2.LINE_AA); T.append(p)
        nc = 6
        while len(T) % nc: T.append(T[0] * 0)
        I.fromarray(np.vstack([np.hstack(T[r:r + nc]) for r in range(0, len(T), nc)])).save(f'{PRACE}/nahled_{nm}.png')

if __name__ == '__main__':
    a = sys.argv[1:]
    for x in a:
        if x == 'vse':
            for i in range(29): fasada(i)
        elif x == 'strechy':
            for i in range(7): strecha(i)
        elif x == 'stahni': stahni()
        elif x == 'nahled': I = [i for i in range(29) if os.path.exists(f'{PRACE}/meta_{i:02d}.json')]; nahled(I); listy(I)
        elif x == 'listy': listy([i for i in range(29) if os.path.exists(f'{PRACE}/nah/t3_{i:02d}.png')])
        elif x == 'tabulka': tabulka()
        elif x.isdigit(): fasada(int(x)); nahled([int(x)])
