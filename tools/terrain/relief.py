#!/usr/bin/env python3
"""Zvýrazní plasticitu skutečného terénu: žlaby a žebra po spádnici, skalní lavice, ostřejší hřebeny.
Vstup je původní height.zst (složka --src), výstup game/regions/<id>/height.zst a "vscale" v meta.json.
Převýšení (vscale) se násobí až při načtení oblasti ve hře, data zůstávají ve skutečných metrech.
  relief.py <id> --src DIR [--vscale 1.4] [--gully 1.0] [--strata 1.0]"""
import argparse, json, os, struct
import numpy as np, zstandard
from PIL import Image
from scipy import ndimage as nd
Image.MAX_IMAGE_PIXELS = None
A = argparse.ArgumentParser(); A.add_argument('id'); A.add_argument('--src', required=True)
A.add_argument('--vscale', type=float, default=1.4); A.add_argument('--gully', type=float, default=0.35)
A.add_argument('--strata', type=float, default=0.25); A.add_argument('--scan', type=float, default=1.0, help='podíl reliéfu naměřených stěn'); A.add_argument('--out'); A.add_argument('--win', help='náhled výřezu: x,z,velikost v bodech')
a = A.parse_args()
R = os.path.join(os.path.dirname(__file__), '../../game/regions', a.id); OUT = a.out or R
N, PX = 4096, 6.0
def rd(p, n): return np.frombuffer(zstandard.ZstdDecompressor().decompress(open(p, 'rb').read(), max_output_size=n * n * 2), '<u2').reshape(n, n)
def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)
meta = json.load(open(os.path.join(R, 'meta.json')))
lo, hi = meta['h_min'], meta['h_max']
h0 = (lo + rd(os.path.join(a.src, 'height.zst'), N).astype(np.float32) / 65535 * (hi - lo)).astype(np.float32)
m = np.asarray(Image.open(os.path.join(R, 'masks.png')))
c = (np.arange(N, dtype=np.float32) + .5) * PX - N * PX / 2; cx = cz = c
if a.win:
    wx_, wz_, wn = [int(float(q)) for q in a.win.split(',')]; i0, j0 = int((wx_ + 12288) / PX) - wn // 2, int((wz_ + 12288) / PX) - wn // 2
    h0 = h0[j0:j0 + wn, i0:i0 + wn].copy(); m = m[j0:j0 + wn, i0:i0 + wn]; cx, cz = c[i0:i0 + wn], c[j0:j0 + wn]
forest = m[..., 0].astype(np.float32) / 255; ice = m[..., 1].astype(np.float32) / 255
sdw = (m[..., 2].astype(np.float32) / 255 - .5) * 96; sdr = (m[..., 3].astype(np.float32) / 255 - .5) * 48
X, Z = np.meshgrid(cx, cz)
# kde se terén nemění: voda, cesty, letiště, zástavba, okraj
W = ss(-4, -44, sdw) * ss(-1, -21, sdr) * ss(11900, 11200, np.maximum(abs(X), abs(Z)))
W *= 1 - .75 * ice
af = meta.get('airfield')
if af:
    t = np.radians(af['heading']); dx, dz = X - af['x'], Z - af['z']
    u = dx * np.sin(t) - dz * np.cos(t); v = dx * np.cos(t) + dz * np.sin(t)
    W *= ss(0, 260, np.maximum(abs(u) - af['length'] / 2 - 60, abs(v) - 60))
raw = open(os.path.join(R, 'buildings.bin'), 'rb').read(); n = struct.unpack('<i', raw[:4])[0]
b = np.frombuffer(raw[4:4 + n * 28], '<f4').reshape(-1, 7); occ = np.zeros((N, N), bool)
j = np.clip(((b[:, 1] + 12288) / PX).astype(int), 0, N - 1); i = np.clip(((b[:, 0] + 12288) / PX).astype(int), 0, N - 1); occ[j, i] = 1
if a.win: occ = occ[j0:j0 + wn, i0:i0 + wn]
W *= ss(3, 9, nd.distance_transform_edt(~occ).astype(np.float32)); W = W.astype(np.float32); del occ, X, Z

def grad(h, s):
    q = nd.gaussian_filter(h, s); gz, gx = np.gradient(q, PX); return gx, gz
gx, gz = grad(h0, 2.5); sl = np.hypot(gx, gz)
# ostřejší hřebeny a hlubší údolí v malém i velkém měřítku
d1 = h0 - nd.gaussian_filter(h0, 4.5); d2 = h0 - nd.gaussian_filter(h0, 30)
h = h0 + W * ss(.25, .7, sl) * (np.clip(d1, -9, 9) * .75 + np.clip(d2, -60, 60) * .22)
del d1, d2

import numba as nb
nb.set_num_threads(min(3, nb.get_num_threads()))
@nb.njit(inline='always')
def hashv(ix, iz, k):
    u = ((ix & 0xffffffff) * 1597334677 ^ (iz & 0xffffffff) * 3812015801 ^ (k * 2654435761)) & 0xffffffff
    u = ((u ^ (u >> 15)) * 2246822519) & 0xffffffff
    return u ^ (u >> 13)
@nb.njit(inline='always')
def vn(x, z, k):
    ix, iz = int(np.floor(x)), int(np.floor(z)); fx, fz = x - ix, z - iz
    fx = fx * fx * (3 - 2 * fx); fz = fz * fz * (3 - 2 * fz)
    g = lambda ox, oz: (hashv(ix + ox, iz + oz, k) & 65535) / 65535
    return (g(0, 0) * (1 - fx) + g(1, 0) * fx) * (1 - fz) + (g(0, 1) * (1 - fx) + g(1, 1) * fx) * fz
@nb.njit(parallel=True, fastmath=True)
def erode(h, amp, gx, gz, cx, cz, L, am, o):
    """Vlny kolmé na spádnici se středem v náhodných bodech buněk; hrany jsou hřbítky, dna žlaby."""
    for y in nb.prange(h.shape[0]):
        for x in range(h.shape[1]):
            A = amp[y, x]
            if A < 1e-3: continue
            g = np.sqrt(gx[y, x] ** 2 + gz[y, x] ** 2) + 1e-3
            dx, dz = -gz[y, x] / g * .95, gx[y, x] / g * .95
            X, Z = cx[x], cz[y]; q = L * 1.7
            px = (X + (vn(X / q, Z / q, 40 + o) - .5) * L * .7) / L; pz = (Z + (vn(X / q, Z / q, 60 + o) - .5) * L * .7) / L
            ix, iz = int(np.floor(px)), int(np.floor(pz)); fx, fz = px - ix, pz - iz
            C = 0.; T = 1e-6
            for oz in range(-1, 2):
                for ox in range(-1, 2):
                    u = hashv(ix + ox, iz + oz, o)
                    qx = fx - ox - (u & 1023) / 1023 * .8 - .1; qz = fz - oz - ((u >> 10) & 1023) / 1023 * .8 - .1
                    w = 1 - (qx * qx + qz * qz) / 1.9
                    if w <= 0: continue
                    w = w * w * w; C += w * np.cos((qx * dx + qz * dz) * 6.2831853 + ((u >> 20) & 1023) / 1023 * .9); T += w
            e = min(max(C / T, -1.), 1.); r = 1 - 2 * abs(e) ** .8          # ostré hřbítky, oblá dna
            h[y, x] += A * L * am * (-.75 * r + .25 * e) * 1.6
@nb.njit(parallel=True, fastmath=True)
def ledges(h, cl, cx, cz, st, am):
    """Skalní lavice: schodovitý průběh výšky na strmých stěnách."""
    for y in nb.prange(h.shape[0]):
        for x in range(h.shape[1]):
            if cl[y, x] < 1e-3: continue
            X, Z = cx[x], cz[y]
            q = (h[y, x] + (vn(X / 420, Z / 420, 7) - .5) * 60 + (vn(X / 90, Z / 90, 8) - .5) * 14 + X * .045 + Z * .03) / st
            f = q - np.floor(q); t = min(max((f - .18) / .64, 0.), 1.); t = t * t * (3 - 2 * t)
            h[y, x] += cl[y, x] * (t - f) * st * am

@nb.njit(parallel=True, fastmath=True)
def scan(h, hs, W, gx, gz, cx, cz, T, L, am):
    """Reliéf skutečných stěn promítnutý na svah: odchylka kolmo ke stěně převedená na výšku."""
    n = T.shape[1]
    for y in nb.prange(h.shape[0]):
        for x in range(h.shape[1]):
            if W[y, x] < 1e-3: continue
            g = np.sqrt(gx[y, x] ** 2 + gz[y, x] ** 2) + 1e-3; ax = (gx[y, x] / g) ** 2
            k = min(max((ax - .3) / .4, 0.), 1.); k = k * k * (3 - 2 * k)
            v = -hs[y, x] * 1.05 / L; r = 0.
            m = min(max((vn(cx[x] / 900, cz[y] / 900, 91) - .35) / .3, 0.), 1.)
            for a, wa in ((0, 1 - k), (1, k)):
                if wa <= 0: continue
                u = (cz[y] if a else cx[x]) / L + .37 * a
                for t, wt in ((a, 1 - m), (2, m)):
                    if wt <= 0: continue
                    p = (u % 1.) * n; q = (v % 1.) * n; i = int(p); j = int(q); f = p - i; e = q - j; i %= n; j %= n; i1 = (i + 1) % n; j1 = (j + 1) % n
                    r += wa * wt * ((T[t, j, i] * (1 - f) + T[t, j, i1] * f) * (1 - e) + (T[t, j1, i] * (1 - f) + T[t, j1, i1] * f) * e)
            h[y, x] += W[y, x] * r * am * np.sqrt(1 + min(g, 2.2) ** 2)

rough = np.clip(sl / .9, 0, 1.25) * ss(.20, .60, sl)
amp = (W * (1 - .35 * forest) * rough * a.gully).astype(np.float32)
for o, (L, am) in enumerate([(300., .062), (150., .060), (75., .055), (38., .050)]):
    gx, gz = grad(h, [6, 4, 2.2, 1.5][o]); erode(h, amp, gx, gz, cx, cz, L, am, o)
tiles = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'rock_tiles.npy')).astype(np.float32)
tiles = nd.gaussian_filter(tiles, (0, 2.6, 1.0), mode='wrap')  # svisle jen to, co unese mřížka 6 m
hs = nd.gaussian_filter(h, 3.0); gx, gz = grad(h, 4); w = (W * ss(.55, 1.05, np.hypot(gx, gz)) * (1 - .5 * forest) * a.scan).astype(np.float32)
scan(h, hs, w, gx, gz, cx, cz, tiles, 860., 1.5)
gx, gz = grad(h, 1.6); cl = (W * ss(.75, 1.35, np.hypot(gx, gz)) * (1 - .5 * forest) * a.strata).astype(np.float32)
for st, am in ((46., .62), (19., .45)): ledges(h, cl, cx, cz, st, am)
h = nd.gaussian_filter(h, .45) * (W > .02) + h * (W <= .02)
h = np.where(sdw > -4, h0, h); h = np.clip(h, lo, hi)
print('změna m: std %.1f, 1%% %.1f, 99%% %.1f, max %.1f' % ((h - h0).std(), *np.percentile(h - h0, [1, 99]), abs(h - h0).max()))
if a.win: np.save(a.out, np.stack([h0, h])); raise SystemExit
v = np.round((h - lo) / (hi - lo) * 65535).clip(0, 65535).astype('<u2')
open(os.path.join(OUT, 'height.zst'), 'wb').write(zstandard.ZstdCompressor(level=12, threads=3).compress(v.tobytes()))
if not a.out:
    meta['vscale'] = a.vscale; json.dump(meta, open(os.path.join(R, 'meta.json'), 'w'), ensure_ascii=False, indent=1)
