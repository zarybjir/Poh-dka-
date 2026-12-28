"""Step 20: real 3D cliff faces from airborne laser point clouds.
A height map holds one height per place, so a vertical wall is only a few stretched cells there. The big walls are rebuilt here as triangle meshes
from the laser points themselves (implicit moving least squares, marching cubes, 4 levels of detail); the game sinks the height map behind them.
  steny.py zona <region>            -> work/<region>/steny_zona.npy, list of tiles with walls
  steny.py body <region> <file..>   -> points of the tiles sorted into 192 m blocks (STENY/<region>/b/)
  steny.py dem  <region> <tif..>    -> the same from a 1 m height model where there is no point cloud
  steny.py jas  <region>            -> brightness of the echo against the slope, for each flight line
  steny.py sit  <region> [x0,z0,x1,z1]  -> meshes of the blocks (STENY/<region>/m/)
  steny.py balik <region>           -> game/regions/<region>/steny_*.zst + steny_zona.zst"""
import cv2, glob, struct, time, zstandard
from numba import njit
from scipy import ndimage as ni
from scipy.spatial import cKDTree
from common import *
from routes import load
DATA = os.environ.get('STENY', '/tmp/claude-0/s/607502375828/scratchpad/steny'); SIZ = 12288.; BLK = 192.; NB = 128
# epsg = system of the points, plocha = wall area to rebuild [km2], tridy = classes of rock (None = all but noise)
CFG = {'eiger': dict(epsg=2056, plocha=16.0, tridy=(2,)), 'yosemite': dict(epsg=6340, plocha=14.0, tridy=(1, 2)),
       'zion': dict(epsg=26912, plocha=15.0, tridy=(1, 2)), 'geiranger': dict(epsg=25833, plocha=15.0, tridy=(2,)), 'hallstatt': dict(epsg=3035, plocha=15.0, tridy=(2,)), 'fitzroy': dict(epsg=32718, plocha=15.0, tridy=None), 'glockner': dict(epsg=3035, plocha=14.0, tridy=(2,))}
AREA = (4.5, 16.0, 56.0, 240.0); MARG = (2., 4., 8., 16.)          # average triangle [m2] and overlap of blocks [m] per level
def disk(k): return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * k + 1, 2 * k + 1))
def bdir(r, s): p = f'{DATA}/{r.id}/{s}'; os.makedirs(p, exist_ok=True); return p

def zona(r):
    """Walls worth a mesh: steep, tall, the largest ones the budget allows. 1 = the height map is sunk, 2 = footprint of the mesh around it"""
    m, h = load(r.id); C = CFG[r.id]; gz, gx = np.gradient(cv2.GaussianBlur(h, (0, 0), .8), 6.); t = np.hypot(gx, gz)
    x = (np.arange(4096) + .5) * 6 - SIZ; ins = (np.abs(x) < 11500)[None] & (np.abs(x) < 11500)[:, None]
    s = cv2.morphologyEx(((t > 1.45) & ins).astype(np.uint8), cv2.MORPH_CLOSE, disk(2)); s = cv2.morphologyEx(s, cv2.MORPH_OPEN, disk(1))
    lab, n = ni.label(s, np.ones((3, 3))); A = 36e-6 * np.sqrt(1 + t * t) * np.clip((t - 1.6) / 1.2, 0, 1)
    b = np.arange(4096) // 64; blk = b[:, None] * 64 + b[None]; a = np.bincount(blk.ravel(), (A * s).ravel(), 4096)      # 384 m pieces, a whole valley would be one otherwise
    hr = ni.maximum(h * s, lab, np.arange(n + 1)) - ni.minimum(np.where(s, h, 1e9), lab, np.arange(n + 1)); hr[0] = 0; ok = (s > 0) & (hr[lab] > 70)
    full = np.bincount(blk.ravel(), (36e-6 * np.sqrt(1 + t * t) * ok).ravel(), 4096); o = np.argsort(-a); keep = o[np.cumsum(full[o]) <= C['plocha']]; keep = keep[a[keep] > .01]
    z = np.isin(blk, keep) & ok; z = cv2.dilate(z.astype(np.uint8), disk(2)); f = cv2.dilate(z, disk(4)); np.save(r.work + '/steny_zona.npy', z + f)
    T = Transformer.from_crs(r.crs, f"EPSG:{C['epsg']}", always_xy=True); j, i = np.nonzero(f); E, N = T.transform((i + .5) * 6 - SIZ, -((j + .5) * 6 - SIZ)); k = (E // 1000).astype(int) * 10000 + (N // 1000).astype(int)
    u, c = np.unique(k, return_counts=True); u = u[c > 60]; json.dump([[int(q // 10000), int(q % 10000)] for q in u], open(bdir(r, '') + 'dlazdice.json', 'w'))
    print(r.id, 'stěny %.1f km2, půdorys sítě %.1f km2, dlaždic mračna %d' % ((36e-6 * np.sqrt(1 + t * t) * z).sum(), f.sum() * 36e-6, len(u)))

def body(r, files):
    import laspy
    C = CFG[r.id]; T = Transformer.from_crs(f"EPSG:{C['epsg']}", r.crs, always_xy=True); zn = np.load(r.work + '/steny_zona.npy'); use = cv2.dilate((zn > 0).astype(np.uint8), disk(3)) > 0; out = bdir(r, 'b')
    for p in files:
        nm = os.path.basename(os.path.dirname(p)) + os.path.basename(p).split('.')[0]; t0 = time.time(); acc = []; rok = int(nm[2:4]) if nm[:2] == '20' else 0
        with laspy.open(p) as f:
            H = f.header; ex = np.array([H.mins[0], H.maxs[0], H.mins[0], H.maxs[0], (H.mins[0] + H.maxs[0]) / 2]); ey = np.array([H.mins[1], H.mins[1], H.maxs[1], H.maxs[1], (H.mins[1] + H.maxs[1]) / 2]); e0, n0 = ex[4], ey[4]
            X, Y = T.transform(ex, ey); M = np.linalg.lstsq(np.c_[ex - e0, ey - n0, np.ones(5)], np.c_[X, -Y], rcond=None)[0]
            for c in f.chunk_iterator(6_000_000):
                k = np.asarray(c.classification); q = np.isin(k, C['tridy']) if C['tridy'] else (k != 7) & (k != 18)
                a = np.asarray(c.x)[q] - e0; b = np.asarray(c.y)[q] - n0; x = a * M[0, 0] + b * M[1, 0] + M[2, 0]; z = a * M[0, 1] + b * M[1, 1] + M[2, 1]
                i = np.clip(((x + SIZ) / 6).astype(int), 0, 4095); j = np.clip(((z + SIZ) / 6).astype(int), 0, 4095); u = use[j, i]
                acc.append((np.stack([x[u], np.asarray(c.z)[q][u], z[u]], 1).astype(np.float32), np.asarray(c.intensity)[q][u].astype(np.uint16), (np.asarray(c.point_source_id)[q][u].astype(np.int32) + rok * 100000), k[q][u].astype(np.uint8)))
        P, I, L, K = [np.concatenate(v) for v in zip(*acc)]; b = ((P[:, 2] + SIZ) // BLK).astype(int) * NB + ((P[:, 0] + SIZ) // BLK).astype(int); o = np.argsort(b, kind='stable'); u, s = np.unique(b[o], return_index=True)
        for v, s0, s1 in zip(u, s, np.r_[s[1:], len(o)]): w = o[s0:s1]; np.savez(f'{out}/{v:05d}_{nm}.npz', P=P[w], I=I[w], L=L[w], K=K[w])
        print(nm, len(P), 'bodů', len(u), 'bloků', '%.0f s' % (time.time() - t0), flush=True)

def dem(r, files, tag):
    """Where there is no point cloud: points spread evenly over the surface of a fine height model (1 m). They are weaker than the laser, block() drops them next to it."""
    import rasterio; from rasterio.windows import Window
    zn = np.load(r.work + '/steny_zona.npy'); w = (zn > 0).reshape(NB, 32, NB, 32).sum((1, 3)); out = bdir(r, 'b'); rng = np.random.default_rng(1); fc = f'{DATA}/{r.id}/{tag}_ok.npy'; cov = np.load(fc) if os.path.exists(fc) else np.zeros((4096, 4096), bool)      # what earlier (better) files already cover
    for p in files:
        t0 = time.time(); tot = 0; nb = 0
        with rasterio.open(p) as D:
            t = Transformer.from_crs(r.crs, D.crs, always_xy=True); inv = Transformer.from_crs(D.crs, r.crs, always_xy=True); T = D.transform
            for j, i in zip(*np.nonzero(w > 0)):
                x0, z0 = i * BLK - SIZ, j * BLK - SIZ; cx, cy = t.transform([x0 - 6, x0 + 198, x0 - 6, x0 + 198], [-z0 + 6, -z0 + 6, -z0 - 198, -z0 - 198]); u = (np.array(cx) - T.c) / T.a; v = (np.array(cy) - T.f) / T.e
                u0, v0 = int(max(u.min(), 0)), int(max(v.min(), 0)); u1, v1 = int(min(u.max() + 1, D.width)), int(min(v.max() + 1, D.height))
                if u1 - u0 < 8 or v1 - v0 < 8: continue
                a = D.read(1, window=Window(u0, v0, u1 - u0, v1 - v0)).astype(np.float32); a[(a < -500) | (a == D.nodata)] = np.nan
                if np.isnan(a).all(): continue
                gy, gx = np.gradient(a, abs(T.a)); c = a[:-1, :-1]; s = np.sqrt(1 + gx ** 2 + gy ** 2)[:-1, :-1] * T.a ** 2; ok = np.isfinite(a[:-1, :-1] + a[1:, 1:] + a[1:, :-1] + a[:-1, 1:]) & np.isfinite(s); n = np.where(ok, np.minimum(np.ceil(np.nan_to_num(s) * 1.6), 200), 0).astype(int)
                k = np.repeat(np.arange(n.size), n.ravel()); jj, ii = np.divmod(k, n.shape[1]); f, g = rng.random((2, len(k))); h = (a[jj, ii] * (1 - f) + a[jj, ii + 1] * f) * (1 - g) + (a[jj + 1, ii] * (1 - f) + a[jj + 1, ii + 1] * f) * g
                E = T.c + (u0 + ii + .5 + f) * T.a; N = T.f + (v0 + jj + .5 + g) * T.e; ex = np.array([E.min(), E.max(), E.min(), E.max()]); ey = np.array([N.min(), N.min(), N.max(), N.max()]); X, Y = inv.transform(ex, ey); M = np.linalg.lstsq(np.c_[ex - ex[0], ey - ey[0], np.ones(4)], np.c_[X, -np.array(Y)], rcond=None)[0]; Q = np.c_[E - ex[0], N - ey[0], np.ones(len(E))] @ M
                q = (Q[:, 0] >= x0) & (Q[:, 0] < x0 + BLK) & (Q[:, 1] >= z0) & (Q[:, 1] < z0 + BLK); P = np.stack([Q[q, 0], h[q], Q[q, 1]], 1).astype(np.float32); ci = ((P[:, 0] + SIZ) / 6).astype(int).clip(0, 4095); cj = ((P[:, 2] + SIZ) / 6).astype(int).clip(0, 4095); q = ~cov[cj, ci]; P = P[q]; cov[cj, ci] = True
                if len(P): np.savez(f'{out}/{j * NB + i:05d}_{tag}{os.path.basename(p).split(".")[0]}.npz', P=P, I=np.zeros(len(P), np.uint16), L=np.full(len(P), -1, np.int32), K=np.zeros(len(P), np.uint8)); tot += len(P); nb += 1
        print(os.path.basename(p), tot, 'bodů', nb, 'bloků', '%.0f s' % (time.time() - t0), flush=True)
    np.save(fc, cov)

@njit(cache=True, fastmath=True)
def splat(P, N, o, v, S, W, R):
    """implicit surface: Gaussian weighted mean of the distances from the tangent planes"""
    nx, ny, nz = S.shape; s2 = 1. / (2 * (R * .42) ** 2)
    for q in range(len(P)):
        a = (P[q, 0] - o[0]) / v; b = (P[q, 1] - o[1]) / v; c = (P[q, 2] - o[2]) / v; r = int(R + 1)
        for i in range(max(int(a) - r, 0), min(int(a) + r + 2, nx)):
            for j in range(max(int(b) - r, 0), min(int(b) + r + 2, ny)):
                for k in range(max(int(c) - r, 0), min(int(c) + r + 2, nz)):
                    dx, dy, dz = i - a, j - b, k - c; d = dx * dx + dy * dy + dz * dz
                    if d > R * R: continue
                    w = np.exp(-d * s2); W[i, j, k] += w; S[i, j, k] += w * (dx * N[q, 0] + dy * N[q, 1] + dz * N[q, 2]) * v

def normals(P, ref, k=14):
    t = cKDTree(P); d, ix = t.query(P, k, workers=1); Q = P[ix]; Q = Q - Q.mean(1, keepdims=True); C = np.einsum('nki,nkj->nij', Q, Q); w, V = np.linalg.eigh(C); n = V[:, :, 0]
    n *= np.where((n * ref).sum(1) < 0, -1, 1)[:, None]; return n, d[:, -1], w[:, 0] / np.maximum(w.sum(1), 1e-9), ix

@njit(cache=True, fastmath=True)
def bil(a, x, z):
    o = np.empty(len(x), np.float32); H, W = a.shape
    for q in range(len(x)):
        u = min(max((x[q] + 12288.) / 6 - .5, 0.), W - 1.001); v = min(max((z[q] + 12288.) / 6 - .5, 0.), H - 1.001); i, j = int(u), int(v); f, g = u - i, v - j
        o[q] = (a[j, i] * (1 - f) + a[j, i + 1] * f) * (1 - g) + (a[j + 1, i] * (1 - f) + a[j + 1, i + 1] * f) * g
    return o

@njit(cache=True, fastmath=True)
def addup(S, W, s, w, f, e):
    """adds a grid f times coarser"""
    nx, ny, nz = S.shape; r = np.arange(max(nx, ny, nz)) / f
    for i in range(nx):
        a = min(int(r[i]), s.shape[0] - 2); fa = r[i] - a
        for j in range(ny):
            b = min(int(r[j]), s.shape[1] - 2); fb = r[j] - b; w0, w1, w2, w3 = (1 - fa) * (1 - fb), (1 - fa) * fb, fa * (1 - fb), fa * fb
            for k in range(nz):
                c = min(int(r[k]), s.shape[2] - 2); fc = r[k] - c
                W[i, j, k] += e * ((w0 * w[a, b, c] + w1 * w[a, b + 1, c] + w2 * w[a + 1, b, c] + w3 * w[a + 1, b + 1, c]) * (1 - fc) + (w0 * w[a, b, c + 1] + w1 * w[a, b + 1, c + 1] + w2 * w[a + 1, b, c + 1] + w3 * w[a + 1, b + 1, c + 1]) * fc)
                S[i, j, k] += e * ((w0 * s[a, b, c] + w1 * s[a, b + 1, c] + w2 * s[a + 1, b, c] + w3 * s[a + 1, b + 1, c]) * (1 - fc) + (w0 * s[a, b, c + 1] + w1 * s[a, b + 1, c + 1] + w2 * s[a + 1, b, c + 1] + w3 * s[a + 1, b + 1, c + 1]) * fc)

def thin(P, v):
    k = np.floor(P / v).astype(np.int64); k -= k.min(0); m = k.max(0) + 1; return np.unique((k[:, 0] * m[1] + k[:, 1]) * m[2] + k[:, 2], return_index=True)[1]

def surface(P, N, v):
    """marching cubes over three scales; the coarse ones only fill places the laser did not see"""
    from skimage.measure import marching_cubes
    lo = P.min(0) - 3 * v; dim = np.ceil((P.max(0) - lo) / v).astype(int) + 4; dim = (dim + 8) // 9 * 9 + 1
    S = np.zeros(dim, np.float32); W = np.zeros(dim, np.float32); splat(P, N, lo, v, S, W, 2.3)
    for f, e, R in ((3, 2e-2, 2.6), (9, 2e-5, 2.6)):
        d = (dim - 1) // f + 1; s = np.zeros(d, np.float32); w = np.zeros(d, np.float32); q = thin(P, v * f / 3); splat(P[q], N[q], lo, v * f, s, w, R)
        addup(S, W, s, w, f, e)
    m = W > 1e-7; S = np.where(m, S / np.maximum(W, 1e-12), 9.)
    V, F, G, _ = marching_cubes(S, 0., mask=ni.binary_erosion(m, iterations=1), gradient_direction='ascent'); return V * v + lo, F, W, lo

def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def basis(n): return np.c_[np.ones(len(n)), n, n ** 2, n[:, :1] * n[:, 2:]]
def jas(r):
    """How the brightness of the echo depends on the slope, one fit for each flight line over the whole region (no seams between the blocks)"""
    _init(r.id); n = G[4]; Q = {}
    for p in sorted(glob.glob(f'{DATA}/{r.id}/b/*.npz')):
        d = np.load(p); s = slice(None, None, 40); P = d['P'][s]; i = np.clip(((P[:, 0] + SIZ) / 6).astype(int), 0, 4095); j = np.clip(((P[:, 2] + SIZ) / 6).astype(int), 0, 4095); y = np.log(np.maximum(d['I'][s].astype(float), 1.)); A = basis(n[j, i].astype(float)); L = d['L'][s]
        for l in np.unique(L): q = L == l; a = A[q]; e = Q.setdefault(int(l), [0, 0, 0]); e[0] = e[0] + a.T @ a; e[1] = e[1] + a.T @ y[q]; e[2] += int(q.sum())
    json.dump({k: np.linalg.solve(a + np.eye(8) * 1e-3 * c, b).tolist() for k, (a, b, c) in Q.items() if c > 200}, open(bdir(r, '') + 'jas.json', 'w')); print('pásů', len(Q))

def block(r, b, zn, ed, h, ref, jas_c):
    j0, i0 = b // NB, b % NB; x0, z0 = i0 * BLK - SIZ, j0 * BLK - SIZ; acc = []; M = 26.; ln = 0
    for dj in (-1, 0, 1):
        for di in (-1, 0, 1):
            for p in sorted(glob.glob(f'{DATA}/{r.id}/b/{(j0 + dj) * NB + i0 + di:05d}_*.npz')):
                d = np.load(p); P = d['P']; q = (P[:, 0] > x0 - M) & (P[:, 0] < x0 + BLK + M) & (P[:, 2] > z0 - M) & (P[:, 2] < z0 + BLK + M); acc.append((P[q], d['I'][q].astype(np.float32), d['L'][q])) 
    if not acc: return None
    P, I, L = [np.concatenate(a) for a in zip(*acc)]
    if len(P) < 3000: return None
    if (L < 0).any() and (L >= 0).any():
        a = L >= 0; d, _ = cKDTree(P[a][::3]).query(P, distance_upper_bound=9., workers=1); q = a | ~np.isfinite(d); P, I, L = P[q], I[q], L[q]
    laser = (L >= 0).mean() > .1; v = 1.4 if laser else 2.; q = thin(P, .42 if laser else .62); P, I, L = P[q].astype(np.float64), I[q], L[q]
    smp = bil
    R = np.stack([smp(ref[..., c], P[:, 0], P[:, 2]) for c in range(3)], 1); N, d, fl, ix = normals(P, R)
    # lone points in the air (birds, dust, ropes) and shapeless clumps (bushes)
    ok = (d < 4.) & (fl < .16); med = np.abs(((P[ix] - P[:, None]) * N[:, None]).sum(2)).mean(1); ok &= med < 1.5
    # reflectance: every flight line sees the wall from another side; remove its dependence on the slope and slow changes
    J = np.log(np.maximum(I, 1.)); A = basis(R)
    for l in np.unique(L):
        q = L == l
        if int(l) in jas_c: J[q] -= A[q] @ jas_c[int(l)]
        else: J[q] = np.nan
    P, N, J = P[ok], N[ok], J[ok]
    if len(P) < 3000: return None
    V, F, _, _ = surface(P, N, v)
    # only the footprint of the zone inside this block
    c = V[F].mean(1); g = (c[:, 0] > x0 - MARG[3]) & (c[:, 0] < x0 + BLK + MARG[3]) & (c[:, 2] > z0 - MARG[3]) & (c[:, 2] < z0 + BLK + MARG[3]) & (smp(ed, c[:, 0], c[:, 2]) > .5); F = F[g]
    if len(F) < 50: return None
    # drop small loose pieces
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    e = np.r_[F[:, :2], F[:, 1:]]; n, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (len(V), len(V))), False); cnt = np.bincount(lab[F[:, 0]], minlength=n); F = F[cnt[lab[F[:, 0]]] > max(400, .02 * len(F))]
    if len(F) < 50: return None
    u, F = np.unique(F, return_inverse=True); F = F.reshape(-1, 3); V = V[u]
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); vn = np.stack([sum(np.bincount(F[:, k], fn[:, c], len(V)) for k in range(3)) for c in range(3)], 1); vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-9)
    if (vn * np.stack([smp(ref[..., c], V[:, 0], V[:, 2]) for c in range(3)], 1)).sum(1).mean() < 0: vn = -vn; F = F[:, ::-1]; fn = -fn
    ar = .5 * np.linalg.norm(fn, axis=1); t = cKDTree(V); st = smp(ref[..., 1], V[:, 0], V[:, 2])
    # reflectance and hollows on the fine mesh; both are shape-independent of the level of detail
    ok = np.isfinite(J)
    if ok.sum() < 50: ok[:] = True; J = np.zeros(len(P)); jv = False
    else: jv = True
    tp = cKDTree(P[ok]); d, ix = tp.query(V, 10, workers=1, distance_upper_bound=3.5); Jx = np.r_[J[ok], 0.]; w = np.exp(-(np.where(np.isfinite(d), d, 99) / 1.1) ** 2); js = (w * Jx[ix]).sum(1) / (w.sum(1) + .05); lz = np.clip(w.sum(1), 0, 1) * jv
    va = sum(np.bincount(F[:, k], ar / 3, len(V)) for k in range(3)); cav = np.zeros(len(V))
    for vox, rad, k in ((1.5, 5., 1.0), (4., 14., 3.)):
        key = np.floor(V / vox).astype(np.int64); key -= key.min(0); mm = key.max(0) + 1; uu, inv = np.unique((key[:, 0] * mm[1] + key[:, 1]) * mm[2] + key[:, 2], return_inverse=True); wa = np.bincount(inv, va); C = np.stack([np.bincount(inv, va * V[:, c]) / np.maximum(wa, 1e-9) for c in range(3)], 1)
        tc = cKDTree(C); d, ix = tc.query(V, 24, workers=1, distance_upper_bound=rad); ww = np.where(np.isfinite(d), np.exp(-(np.minimum(d, 99) / rad * 1.6) ** 2), 0) * np.r_[wa, 0.][ix]; Cx = np.r_[C, [[0, 0, 0]]]; mean = (ww[..., None] * Cx[ix]).sum(1) / np.maximum(ww.sum(1), 1e-9)[:, None]; cav += np.clip(((V - mean) * vn).sum(1) / k, -1.5, 1.5)
    out = []; import pyfqmr
    for l in range(4):
        c = V[F].mean(1); m = MARG[l]; g = (c[:, 0] > x0 - m) & (c[:, 0] < x0 + BLK + m) & (c[:, 2] > z0 - m) & (c[:, 2] < z0 + BLK + m)
        if g.sum() < 4: out.append(None); continue
        f = F[g]; u, f = np.unique(f, return_inverse=True); f = f.reshape(-1, 3); s = pyfqmr.Simplify(); s.setMesh(V[u] - [x0, 0, z0], f); s.simplify_mesh(target_count=max(int(ar[g].sum() / AREA[l] * (1. if laser else .55)), 12), aggressiveness=5, max_iterations=1200, preserve_border=False, verbose=False); a, f, _ = s.getMesh(); a = a + [x0, 0, z0]
        if len(f) < 2: out.append(None); continue
        # attributes averaged over about the size of the new triangles
        rad = max(np.sqrt(AREA[l]) * .55, v * .8); kk = [4, 8, 14, 20][l]; q = np.arange(len(V)) if l < 2 else thin(V, rad / 2); tt = t if l < 2 else cKDTree(V[q]); d, ix = tt.query(a, kk, workers=1); w = np.exp(-(d / rad) ** 2) + 1e-6; w /= w.sum(1, keepdims=True)
        n = (w[..., None] * vn[q][ix]).sum(1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); A = (w * js[q][ix]).sum(1); B = (w * cav[q][ix]).sum(1); Lz = (w * lz[q][ix]).sum(1)
        # rim of the mesh dives under the terrain
        e = smp(ed, a[:, 0], a[:, 2]); a = a - n * ((1 - smooth(.5, 3., e)) * (2.5 + [0, .5, 2., 6.][l]))[:, None]; out.append((a.astype(np.float32), n.astype(np.float32), A.astype(np.float32), B.astype(np.float32), smooth(1., 4., e).astype(np.float32), f.astype(np.int32), Lz.astype(np.float32)))
    return out, float(ar.sum())

def _init(rid):
    global G; r = Region(rid); zn = np.load(r.work + '/steny_zona.npy'); m, h = load(rid); g = cv2.GaussianBlur(h, (0, 0), 1.); gz, gx = np.gradient(g, 6.); n = np.stack([-gx, np.ones_like(gx), -gz], -1).astype(np.float32); n /= np.linalg.norm(n, axis=-1, keepdims=True); cv2.setNumThreads(1)
    p = f'{DATA}/{rid}/jas.json'; G = r, zn, ni.distance_transform_edt(zn > 0).astype(np.float32), h, n, {int(k): np.array(v) for k, v in json.load(open(p)).items()} if os.path.exists(p) else {}
def _one(b):
    r = G[0]; t0 = time.time(); q = block(r, b, *G[1:]); p = f'{bdir(r, "m")}/{b:05d}.npz'
    if q is None: return b, 0, 0, 0
    d = {}; [d.update({f'v{l}': L[0], f'n{l}': L[1], f'j{l}': L[2], f'c{l}': L[3], f'e{l}': L[4], f'f{l}': L[5], f'l{l}': L[6]}) for l, L in enumerate(q[0]) if L is not None]; np.savez(p, **d); return b, q[1], [0 if L is None else len(L[5]) for L in q[0]], time.time() - t0
def sit(r, okno=None):
    from multiprocessing import Pool
    zn = np.load(r.work + '/steny_zona.npy') > 0; w = zn.reshape(NB, 32, NB, 32).sum((1, 3)); bl = [int(j * NB + i) for j, i in zip(*np.nonzero(w > 6))]
    if okno: bl = [b for b in bl if okno[0] < (b % NB + .5) * BLK - SIZ < okno[2] and okno[1] < (b // NB + .5) * BLK - SIZ < okno[3]]
    bl = [b for b in bl if '--znovu' in sys.argv or not os.path.exists(f'{bdir(r, "m")}/{b:05d}.npz')]; print(len(bl), 'bloků', flush=True); A = 0; T = np.zeros(4)
    with Pool(int(os.environ.get('JADRA', 3)), _init, (r.id,)) as p:
        for b, a, t, s in p.imap_unordered(_one, bl):
            A += a; T += t; print(b, '%.0f m2' % a, t, '%.0f s' % s, flush=True)
    print('hotovo', '%.2f km2' % (A / 1e6), T)

def pevne(fs, l):
    """triangles of one level that hang on to the ground: a wall always reaches the rim of the footprint somewhere, a piece that does not is a crown of a tree, a floating flake or a hollow inside"""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as cc
    n0 = 0; A = []; B = []; K = {}; X = []; I = []; O = []; rim = []; VV = []
    for p in fs:
        d = np.load(p)
        if f'v{l}' not in d: continue
        v, f = d[f'v{l}'], d[f'f{l}']; b = int(os.path.basename(p)[:5]); x = v[:, 0] - ((b % NB) * BLK - SIZ); z = v[:, 2] - ((b // NB) * BLK - SIZ); m = [2., 3., 5., 9.][l]; q = np.nonzero(np.minimum(np.minimum(x, BLK - x), np.minimum(z, BLK - z)) < m)[0]
        A += [f[:, 0] + n0, f[:, 1] + n0]; B += [f[:, 1] + n0, f[:, 2] + n0]; X.append(v[q]); I.append(q + n0); O.append(np.full(len(q), b)); rim.append(d[f'e{l}'] < .1); VV.append(v); K[p] = (n0, len(v)); n0 += len(v)
    X, I, O = map(np.concatenate, (X, I, O)); t = cKDTree(X); pr = t.query_pairs([1.6, 2.6, 5., 10.][l], output_type='ndarray'); pr = pr[O[pr[:, 0]] != O[pr[:, 1]]]
    a = np.concatenate(A + [I[pr[:, 0]]]); b = np.concatenate(B + [I[pr[:, 1]]]); n, lab = cc(coo_matrix((np.ones(len(a), np.int8), (a, b)), (n0, n0)), False); ok = np.zeros(n, bool); ok[lab[np.concatenate(rim)]] = True; o = np.argsort(lab, kind='stable'); st = np.searchsorted(lab[o], np.arange(n)); W = np.concatenate(VV)[o]
    ok |= (np.maximum.reduceat(W, st) - np.minimum.reduceat(W, st)).max(1) > 100.     # a plate that big is a part of the wall cut off by a gap in the survey
    ok = ok[lab]
    return {p: ok[i:i + k] for p, (i, k) in K.items()}

def balik(r):
    """One file: table of the parts, then vertices (x y z quantised in the box of the part, w unused), attributes (reflectance, hollows, blend, seen by the laser; normal) and triangles"""
    zn = np.load(r.work + '/steny_zona.npy'); fs = sorted(glob.glob(f'{DATA}/{r.id}/m/*.npz')); T = []; B = []; off = 0; tot = np.zeros(4, int); have = np.zeros((NB, NB), bool)
    m, h6 = load(r.id); ed = ni.distance_transform_edt(zn > 0).astype(np.float32); smp = bil
    drzi = [pevne(fs, l) for l in range(4)]; pryc = 0
    for p in fs:
        d = dict(np.load(p)); b = int(os.path.basename(p)[:5]); org = np.array([(b % NB) * BLK - SIZ, 0, (b // NB) * BLK - SIZ]); have[b // NB, b % NB] = True
        for l in range(4):     # triangles are stored clockwise, that is the front side for the game
            if f'v{l}' not in d: continue
            v, f = d[f'v{l}'], d[f'f{l}']; g = drzi[l][p][f[:, 0]]; pryc += (~g).sum(); f = f[g]
            if not len(f): continue
            e = smp(ed, v[:, 0], v[:, 2]); dive = (1 - smooth(.5, 3., e)) * (2.5 + [0, .5, 2., 6.][l]); dist = (smp(h6, v[:, 0], v[:, 2]) - v[:, 1]) * d[f'n{l}'][:, 1] - dive
            v = v + d[f'n{l}'] * (np.clip(dist, -15, 15) * (1 - smooth(1., 4.5, e)))[:, None]; y = v[f].mean(1)[:, 1]; sl = np.floor(y / 160).astype(int) if l < 2 else np.zeros(len(f), int); at = np.c_[np.clip(d[f'j{l}'] * .5 / 1.5 + .5, 0, 1), np.clip(d[f'c{l}'] * .5 / 1.5 + .5, 0, 1), d[f'e{l}'], d[f'l{l}']]; at = np.round(at * 255).astype(np.uint8); nr = np.round(np.c_[d[f'n{l}'], np.zeros(len(v))] * 127).astype(np.int8)
            for s in np.unique(sl):
                g = f[sl == s]; c = v[g].mean(1); lo, hi = c.min(0), c.max(0) + 1e-3; q = ((c - lo) / (hi - lo) * 15).astype(int); k = sum(((q[:, a] >> n) & 1) << (3 * n + a) for n in range(4) for a in range(3)); g = g[np.argsort(k, kind='stable')]    # neighbours together, for the vertex cache
                u, first, inv = np.unique(g.ravel(), return_index=True, return_inverse=True); rank = np.empty(len(u), int); rank[np.argsort(first)] = np.arange(len(u)); g = rank[inv].reshape(-1, 3)[:, ::-1]; w = u[np.argsort(first)]
                assert len(w) < 65535; x = v[w] - org; lo = x.min(0); sz = np.maximum(x.max(0) - lo, .01); qv = np.zeros((len(w), 4), np.uint16); qv[:, :3] = np.round((x - lo) / sz * 65535); n = d[f'n{l}'][g].mean(1); ax = n.mean(0); ax /= max(np.linalg.norm(ax), 1e-6)
                raw = [qv.tobytes(), np.concatenate([at[w], nr[w].view(np.uint8)], 1).tobytes(), g.astype(np.uint16).tobytes() + b'\0' * (2 * (g.size % 2))]; T.append(struct.pack('<4i10f', l, len(w), g.size, off, *(org + lo), *sz, *ax, float((n @ ax).min()))); B += raw; off += sum(map(len, raw)); tot[l] += len(g)
    raw = struct.pack('<2i', len(T), off) + b''.join(T) + b''.join(B); out = os.path.join(OUT, r.id); z = zstandard.ZstdCompressor(level=int(os.environ.get('ZSTD', 19)), threads=4).compress(raw); [os.remove(q) for q in glob.glob(out + '/steny_*.zst')]; n = -(-len(z) // 80_000_000)
    json.dump(dict(raw=len(raw), casti=n), open(out + '/steny.json', 'w'))
    for k in range(n): open(f'{out}/steny_{k}.zst', 'wb').write(z[k * 80_000_000:(k + 1) * 80_000_000])
    # where the terrain steps back: only under blocks that really have a mesh
    e = ni.distance_transform_edt((zn == 2) & np.kron(have, np.ones((32, 32), bool))); m = smooth(0, 2.5, e); m = m.reshape(2048, 2, 2048, 2).mean((1, 3)); open(out + '/steny_zona.zst', 'wb').write(zstandard.compress(np.round(m * 255).astype(np.uint8).tobytes(), 19))
    print(r.id, 'visících trojúhelníků pryč', pryc, 'dílů', len(T), 'trojúhelníků', tot, 'surově %.0f MB, soubor %.0f MB' % (len(raw) / 1e6, len(z) / 1e6))

if __name__ == '__main__':
    r = Region(sys.argv[2]); a = [x for x in sys.argv[3:] if not x.startswith('--')]
    if sys.argv[1] == 'zona': zona(r)
    elif sys.argv[1] == 'body': body(r, a)
    elif sys.argv[1] == 'dem': dem(r, a, 'dem')
    elif sys.argv[1] == 'jas': jas(r)
    elif sys.argv[1] == 'balik': balik(r)
    elif sys.argv[1] == 'sit': sit(r, [float(v) for v in a[0].split(',')] if a else None)
