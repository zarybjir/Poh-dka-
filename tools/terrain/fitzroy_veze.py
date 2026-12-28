"""Patagonia, step 21: there is no laser survey of Fitz Roy and Cerro Torre, so the granite towers are modelled in 3D from photographs.
A tower = plan polygons at several heights (widths measured on photographs), broken into pillars, corners and roofs by blocky cells, then the same
mesh pipeline as the laser walls (steny.py). The height map is raised to the same shape.
  fitzroy_veze.py vyska   -> heights of the towers into game/regions/fitzroy/height.zst (from work/fitzroy/vyska0.zst)
  fitzroy_veze.py body    -> points for steny.py (STENY/fitzroy/b/)"""
import cv2, struct, zstandard, shutil
from numba import njit, prange
from common import *
import steny
from steny import SIZ, BLK, NB
import fitzroy_towers as old
# (east, north) of the corners from the summit [m] at the given drop below it; corners go around from the southeast edge over the northeast one
FITZ = [(0, [(8, -14), (14, 4), (10, 18), (-5, 20), (-14, 12), (-16, 0), (-11, -12), (0, -16)]),
        (40, [(50, -75), (70, 10), (60, 95), (-15, 105), (-75, 70), (-90, 0), (-70, -70), (-5, -90)]),
        (130, [(70, -130), (78, 0), (95, 150), (-25, 160), (-120, 110), (-150, 0), (-115, -120), (-10, -150)]),
        (240, [(80, -265), (80, -20), (130, 192), (-30, 215), (-170, 140), (-200, -20), (-170, -200), (-40, -285)]),
        (400, [(100, -400), (82, -40), (165, 250), (-25, 285), (-220, 180), (-250, -30), (-235, -290), (-70, -430)]),
        (620, [(135, -450), (92, -70), (205, 316), (-20, 345), (-275, 220), (-310, -40), (-290, -350), (-80, -495)]),
        (750, [(165, -470), (105, -90), (235, 365), (-20, 395), (-310, 240), (-345, -50), (-320, -380), (-90, -525)]),
        (950, [(200, -500), (125, -100), (275, 415), (-20, 450), (-360, 270), (-400, -60), (-370, -410), (-100, -560)]),
        (1150, [(240, -530), (150, -100), (320, 470), (-20, 500), (-420, 300), (-470, -60), (-430, -440), (-110, -600)]),
        (1500, [(300, -560), (230, -60), (320, 520), (-20, 540), (-520, 330), (-570, -60), (-520, -470), (-120, -640)])]
GORETTA = [(0, [(35, -25), (45, 25), (10, 40), (-35, 25), (-40, -20), (0, -40)]), (60, [(60, -45), (70, 45), (15, 70), (-60, 50), (-70, -40), (0, -60)]), (300, [(95, -110), (100, 110), (10, 140), (-105, 95), (-120, -80), (-10, -120)]),
           (500, [(120, -150), (125, 175), (10, 210), (-140, 140), (-160, -110), (-10, -160)]), (750, [(150, -180), (155, 280), (10, 310), (-190, 200), (-210, -140), (-10, -190)]), (1300, [(210, -200), (220, 370), (10, 400), (-270, 270), (-290, -170), (-10, -210)])]
# slender head with an ice cap over a broad south-west shoulder
TORRE = [(0, [(9, -10), (12, 4), (6, 12), (-8, 11), (-12, -2), (-6, -12)]), (35, [(32, -38), (38, 8), (20, 32), (-24, 30), (-38, -4), (-20, -42)]), (110, [(42, -52), (50, 8), (28, 48), (-34, 46), (-52, -6), (-26, -58)]),
         (240, [(50, -58), (58, 8), (36, 74), (-42, 70), (-64, -8), (-34, -66)]), (330, [(54, -108), (66, 6), (42, 88), (-50, 82), (-78, -10), (-44, -118)]), (490, [(66, -236), (80, 0), (58, 106), (-66, 100), (-104, -14), (-70, -252)]),
         (800, [(112, -262), (124, 0), (96, 185), (-110, 175), (-160, -20), (-100, -276)]), (1200, [(185, -320), (190, 0), (150, 270), (-190, 260), (-250, -30), (-150, -340)])]
# the wall that carries all the towers of the group: sheer, about 500 m high, with a snowy shelf on top
ZAKLAD = [(0, [(40, -340), (50, 0), (70, 380), (30, 440), (-150, 430), (-190, 0), (-140, -380)]), (120, [(165, -410), (190, 0), (240, 450), (130, 520), (-180, 500), (-230, 0), (-170, -450)]), (450, [(195, -450), (210, 0), (275, 500), (150, 580), (-260, 560), (-330, 0), (-240, -490)]), (900, [(280, -520), (290, 0), (360, 580), (190, 670), (-380, 640), (-460, 0), (-340, -560)])]

def loft(nm, x, z, H, prof, asp, rot):
    """tower of older profiles: planar faces between 6 corners, every corner steps out at its own heights (buttresses)"""
    rng = np.random.default_rng(int(H * 7 + abs(x))); K = 6; th = (np.arange(K) + rng.uniform(-.28, .28, K)) * 2 * math.pi / K + math.radians(rot); L = []; dr, hw = np.array(prof, float).T
    for d in np.unique(np.r_[dr, dr[-1] + 350]):
        k = 1.06 * rng.uniform(.90, 1.12, K) * (1. if d else 1.0); w = np.interp(d, dr, hw) if d <= dr[-1] else hw[-1] * 1.35; L.append((d, [(asp * w * q * math.cos(t), w * q * math.sin(t)) for q, t in zip(k, th)]))
    return x, z, H, L
def towers():
    skip = ('Monte Fitz Roy', 'Fitz Roy –', 'Cerro Torre'); T = [loft(*t) for t in old.T if not t[0].startswith(skip) and t[0] != 'Brecha']
    return [(-2781, -1529, 3405, FITZ), (-2840, -1529 - 345, 3110, GORETTA), (-6855, 776, 3128, TORRE), (-6780, 400, 2330, ZAKLAD)] + T

@njit(fastmath=True, cache=True)
def h3(i, j, k, s):
    n = np.uint32(i * 374761393 + j * 668265263 + k * 2147483647 + s * 1274126177); n = np.uint32((n ^ (n >> np.uint32(13))) * np.uint32(1103515245)); n = np.uint32(n ^ (n >> np.uint32(16))); return (n & np.uint32(0xffffff)) / 16777216.

@njit(fastmath=True, cache=True)
def cells(x, y, z, w, h, s):
    """granite blocks: offset and tilt of the nearest cell of the size w x h x w"""
    a, b, c = x / w, y / h, z / w; b += .55 * np.floor(h3(int(np.floor(a)), 0, int(np.floor(c)), s + 5) * 3); i0, j0, k0 = int(np.floor(a)), int(np.floor(b)), int(np.floor(c)); best = 1e9; o = 0.
    for i in range(i0 - 1, i0 + 2):
        for j in range(j0 - 1, j0 + 2):
            for k in range(k0 - 1, k0 + 2):
                px, py, pz = i + .15 + .7 * h3(i, j, k, s), j + .15 + .7 * h3(i, j, k, s + 1), k + .15 + .7 * h3(i, j, k, s + 2); d = (a - px) ** 2 + (b - py) ** 2 + (c - pz) ** 2
                if d < best: best = d; o = (h3(i, j, k, s + 3) - .5) * 2 + (a - px) * (h3(i, j, k, s + 4) - .5) * 1.6 + (c - pz) * (h3(i, j, k, s + 6) - .5) * 1.6 + (b - py) * (h3(i, j, k, s + 7) - .5) * .9
    return o

@njit(fastmath=True, cache=True)
def tower(x, y, z, tx, tz, H, dr, E, N):
    d = H - y
    if d < -60: return 90.
    n = len(dr); i = 0
    while i < n - 2 and d > dr[i + 1]: i += 1
    t = min(max((d - dr[i]) / (dr[i + 1] - dr[i]), 0.), 1.); px, pn = x - tx, -(z - tz); K = E.shape[1]; best = 1e18; ins = False
    ax = E[i, K - 1] * (1 - t) + E[i + 1, K - 1] * t; an = N[i, K - 1] * (1 - t) + N[i + 1, K - 1] * t
    for k in range(K):
        bx = E[i, k] * (1 - t) + E[i + 1, k] * t; bn = N[i, k] * (1 - t) + N[i + 1, k] * t; ex, en = bx - ax, bn - an; wx, wn = px - ax, pn - an; q = min(max((wx * ex + wn * en) / (ex * ex + en * en + 1e-9), 0.), 1.); u, v = wx - ex * q, wn - en * q; best = min(best, u * u + v * v)
        if (an > pn) != (bn > pn) and px < (bx - ax) * (pn - an) / (bn - an) + ax: ins = not ins
        ax, an = bx, bn
    s = np.sqrt(best); s = -s if ins else s; return max(s * .97, -d)

def pack(T):
    n = max(len(t[3]) for t in T); K = max(len(t[3][0][1]) for t in T); D = np.zeros((len(T), n)); E = np.zeros((len(T), n, K)); N = np.zeros((len(T), n, K)); C = np.zeros((len(T), 2), np.int64); P = np.array([[t[0], t[1], t[2]] for t in T], float)
    for q, t in enumerate(T):
        C[q] = len(t[3]), len(t[3][0][1])
        for i, (d, p) in enumerate(t[3]): D[q, i] = d; E[q, i, :len(p)] = [a for a, _ in p]; N[q, i, :len(p)] = [b for _, b in p]
    return P, D, E, N, C

@njit(fastmath=True, parallel=True, cache=True)
def grid(X, Y, Z, P, D, E, N, C, k=1.):
    """signed distance to the towers, with pillars, corners and roofs"""
    O = np.full((len(X), len(Y), len(Z)), 90., np.float32)
    for i in prange(len(X)):
        for l in range(len(Z)):
            for j in range(len(Y)):
                x, y, z = X[i], Y[j], Z[l]; f = 90.; hm = 0.
                for q in range(len(P)):
                    r = 200. + .62 * max(P[q, 2] - y, 0.)
                    if abs(x - P[q, 0]) > r or abs(z - P[q, 1]) > r: continue
                    v = tower(x, y, z, P[q, 0], P[q, 1], P[q, 2], D[q, :C[q, 0]], E[q, :C[q, 0], :C[q, 1]], N[q, :C[q, 0], :C[q, 1]])
                    if v < f: f = v; hm = P[q, 2] - y
                if abs(f) < 70.:
                    a = min(1., .25 + hm / 160.)                # finer blocks near the summits
                    wx = x + 5. * np.sin(y / 61. + z / 37.); wz = z + 5. * np.sin(y / 53. + x / 41. + 2.)
                    f += k * (a * a * 15. * cells(wx, y, wz, 128., 520., 7) + a * 7. * cells(wx, y, wz, 52., 240., 11) + a * 2.9 * cells(wx, y, wz, 21., 110., 23) + 1.1 * cells(wx, y, wz, 9., 42., 37) + .45 * cells(x, y, z, 4., 15., 51))
                O[i, j, l] = f
    return O

def pevne(U, n, big):
    """a rock that holds on to the tower only by a thin neck, or not at all, goes away; U = distance (x, y up, z)"""
    from scipy import ndimage as ni
    s = U < 0; e = ni.binary_erosion(s, iterations=n, border_value=1); lab, k = ni.label(e)
    if k < 2: return U
    c = np.bincount(lab.ravel()); ok = c > big; ok[np.unique(lab[:, 0])] = True; ok[0] = False; keep = ni.binary_dilation(ok[lab], iterations=n + 1); return np.where(s & ~keep, 1.5, U).astype(U.dtype)

def vyska():
    p = os.path.join(OUT, 'fitzroy/'); r = Region('fitzroy'); z0 = r.work + '/vyska0.zst'
    if not os.path.exists(z0): shutil.copy(p + 'height.zst', z0); shutil.copy(p + 'meta.json', r.work + '/meta0.json')
    m = json.load(open(r.work + '/meta0.json')); lo, hi = m['h_min'], m['h_max']; h = np.frombuffer(zstandard.ZstdDecompressor().decompress(open(z0, 'rb').read()), '<u2').reshape(4096, 4096).astype(np.float64) / 65535 * (hi - lo) + lo; h0 = h.copy(); T = towers(); Q = pack(T); c = (np.arange(4096) + .5) * 6 - SIZ
    for b0 in range(0, 4096, 64):
        for a0 in range(0, 4096, 64):
            X, Z = c[a0:a0 + 64], c[b0:b0 + 64]
            if not any(abs(t[0] - X.mean()) < 900 and abs(t[1] - Z.mean()) < 900 for t in T): continue
            y0 = h[b0:b0 + 64, a0:a0 + 64].min(); Y = np.arange(y0 - 4, 3420, 3.); S = pevne(grid(X, Y, Z, *Q), 1, 400).transpose(2, 0, 1) < 0; top = S.shape[2] - 1 - np.argmax(S[:, :, ::-1], 2); y = np.where(S.any(2), Y[top] + 1.5, -1e9); h[b0:b0 + 64, a0:a0 + 64] = np.maximum(h[b0:b0 + 64, a0:a0 + 64], y)
    d = h - h0; print('zvednuto %.2f km2, nejvíc %.0f m, vrchol %.0f' % ((d > 2).sum() * 36e-6, d.max(), h.max())); hi2 = max(hi, float(h.max()) + 1); m['h_max'] = hi2; json.dump(m, open(p + 'meta.json', 'w'), ensure_ascii=False, indent=1)
    open(p + 'height.zst', 'wb').write(zstandard.ZstdCompressor(level=19, threads=3).compress(np.round((h - lo) / (hi2 - lo) * 65535).clip(0, 65535).astype('<u2').tobytes())); np.save(r.work + '/veze_zvednuto.npy', d.astype(np.float32))

def body():
    """marching cubes of the union of the towers and the terrain -> evenly spread points"""
    from skimage.measure import marching_cubes
    r = Region('fitzroy'); m, h = steny.load('fitzroy'); zn = np.load(r.work + '/steny_zona.npy') > 0; Q = pack(towers()); out = steny.bdir(r, 'b'); [os.remove(p) for p in glob_(out)]; w = zn.reshape(NB, 32, NB, 32).sum((1, 3)); tot = 0; rng = np.random.default_rng(3); v = 2.
    g = cv2.GaussianBlur(h, (0, 0), .7); gz, gx = np.gradient(g, 6.); ny = (1 / np.sqrt(1 + gx ** 2 + gz ** 2)).astype(np.float32); W0 = towers()
    for j, i in zip(*np.nonzero(w > 0)):
        x0, z0 = i * BLK - SIZ, j * BLK - SIZ; X = np.arange(x0 - 4, x0 + BLK + 4.1, v); Z = np.arange(z0 - 4, z0 + BLK + 4.1, v); ii, jj = np.meshgrid((X + SIZ) / 6 - .5, (Z + SIZ) / 6 - .5); rm = lambda a: cv2.remap(a.astype(np.float32), ii.astype(np.float32), jj.astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
        H, NY = rm(h), np.clip(rm(ny), .05, 1); Y = np.arange(H.min() - 25, H.max() + 25, v); S = grid(X, Y, Z, *Q); near = any(abs(t[0] - x0 - 96) < 900 and abs(t[1] - z0 - 96) < 900 for t in W0)
        # natural slopes of the height map get the same blocks, weaker; under the towers the height map only repeats them, so it steps back there
        G = ((Y[None, :, None] - H.T[:, None, :]) * NY.T[:, None, :]).astype(np.float32); B = blocks(X, Y, Z, G, NY.T.astype(np.float32)); U = np.minimum(S, np.where(S < 14, B + 5 * np.clip((14 - S) / 8, 0, 1), B))
        U = pevne(U, 3, 20000)
        try: V, F, _, _ = marching_cubes(U, 0.)
        except ValueError: continue
        V = V * v + [X[0], Y[0], Z[0]]; e1, e2 = V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]; a = .5 * np.linalg.norm(np.cross(e1, e2), axis=1); k = np.repeat(np.arange(len(F)), rng.poisson(a * 1.8)); s, t = rng.random((2, len(k))); q = s + t > 1; s[q], t[q] = 1 - s[q], 1 - t[q]; P = V[F[k, 0]] + s[:, None] * e1[k] + t[:, None] * e2[k]
        q = (P[:, 0] >= x0) & (P[:, 0] < x0 + BLK) & (P[:, 2] >= z0) & (P[:, 2] < z0 + BLK); P = P[q].astype(np.float32); np.savez(f'{out}/{j * NB + i:05d}_veze.npz', P=P, I=np.zeros(len(P), np.uint16), L=np.full(len(P), -1, np.int32), K=np.zeros(len(P), np.uint8)); tot += len(P)
    json.dump({}, open(steny.bdir(r, '') + 'jas.json', 'w')); print('bodů', tot, 'bloků', int((w > 0).sum()))
def glob_(d): import glob; return glob.glob(d + '/*')

@njit(fastmath=True, parallel=True, cache=True)
def blocks(X, Y, Z, G, NY):
    O = G.copy()
    for i in prange(len(X)):
        for l in range(len(Z)):
            k = min(max((.80 - NY[i, l]) / .3, 0.), 1.)
            if k <= 0: continue
            for j in range(len(Y)):
                if abs(G[i, j, l]) > 20: continue
                x, y, z = X[i], Y[j], Z[l]; wx = x + 5. * np.sin(y / 61. + z / 37.); wz = z + 5. * np.sin(y / 53. + x / 41. + 2.); O[i, j, l] += k * (4.2 * cells(wx, y, wz, 52., 200., 11) + 2.4 * cells(wx, y, wz, 21., 80., 23) + 1.1 * cells(wx, y, wz, 9., 30., 37) + .45 * cells(x, y, z, 4., 12., 51))
    return O

if __name__ == '__main__': {'vyska': vyska, 'body': body}[sys.argv[1]]()
