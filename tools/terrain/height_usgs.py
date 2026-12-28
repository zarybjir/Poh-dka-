"""Zion, step 1 (replaces height_raw.py): USGS 3DEP 1 m lidar tiles -> local 1 m samples -> 6 m cells (area mean + quantiles); 1/3 arc-second DEM elsewhere.
height_usgs.py tiles   downloads each 1 m tile, resamples and deletes it (layers per project in work/zion/usgs/)
height_usgs.py merge   priority merge with feathered project borders -> raw_near, raw_near_lo (floor of slots), raw_far"""
import cv2, rasterio, glob
from rasterio.windows import from_bounds, Window
from common import *
from usgs_list import HOST, PROJ, PROJ_YOS
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', CURL_CA_BUNDLE='/root/.ccr/ca-bundle.crt', GDAL_HTTP_MAX_RETRY='5', GDAL_CACHEMAX='256')
PAD = 128; N = NEAR_N + 2 * PAD; NAD = 26912      # tiles: NAD83 UTM 12N (Yosemite 11N), NAVD88 (NAD83 = WGS84 within ~1 m here)
SUB = 6                                                   # 1 m samples per cell side

def tile(r, key, B=256):
    """Resample one 10 km tile into the 6 m grid; returns nothing, writes [mean, q15, q50, count] blocks of the project layer."""
    prj = key.split('Projects/')[1].split('/')[0]; nm = os.path.basename(key); d0 = os.path.join(WORK, r.id, 'dl'); os.makedirs(d0, exist_ok=True); p = os.path.join(d0, nm); lay = os.path.join(r.work, 'usgs'); os.makedirs(lay, exist_ok=True)
    done = os.path.join(lay, nm + '.done')
    if os.path.exists(done): return
    t0 = time.time()
    for k in range(5):
        try:
            with _get(HOST + key) as q, open(p, 'wb') as f:
                for c in q.iter_content(1 << 20): f.write(c)
            break
        except Exception:
            if k == 4: raise
            time.sleep(3 * k + 2)
    t1 = time.time(); fp = os.path.join(lay, prj + '.npy')
    A = np.lib.format.open_memmap(fp, 'r+' if os.path.exists(fp) else 'w+', np.float32, (4, N, N))
    tr = Transformer.from_crs(r.crs, f'EPSG:{NAD}', always_xy=True); inv = Transformer.from_crs(f'EPSG:{NAD}', r.crs, always_xy=True)
    with rasterio.open(p) as d:
        assert d.crs.to_epsg() == NAD, d.crs
        T = d.transform; b = d.bounds; nod = d.nodata if d.nodata is not None else -999999
        X, Y = inv.transform([b.left, b.right, b.left, b.right], [b.bottom, b.bottom, b.top, b.top]); org = -N * 3.0
        i0, i1 = [int(np.clip((v - org) / 6, 0, N)) for v in (min(X) - 6, max(X) + 6)]; j0, j1 = [int(np.clip((v - org) / 6, 0, N)) for v in (-max(Y) - 6, -min(Y) + 6)]; n = 0
        for j in range(j0 // B * B, j1, B):
            for i in range(i0 // B * B, i1, B):
                w = min(B, N - i); hh = min(B, N - j); x = org + (i * 6 + .5 + np.arange(w * 6)); z = org + (j * 6 + .5 + np.arange(hh * 6))
                # the UTM <-> tmerc mapping is linear to a few mm inside one 1.5 km block
                cx, cy = tr.transform([x[0], x[-1], x[0], x[-1]], [-z[0], -z[0], -z[-1], -z[-1]]); f = np.linspace(0, 1, len(x)); g = np.linspace(0, 1, len(z))[:, None]
                bl = lambda c: (c[0] * (1 - f) + c[1] * f) * (1 - g) + (c[2] * (1 - f) + c[3] * f) * g
                u = (bl(cx) - T.c) / T.a - .5; v = (bl(cy) - T.f) / T.e - .5
                u0, v0 = max(int(u.min()) - 3, 0), max(int(v.min()) - 3, 0); u1, v1 = min(int(u.max()) + 4, d.width), min(int(v.max()) + 4, d.height)
                if u1 - u0 < 4 or v1 - v0 < 4: continue
                a = d.read(1, window=Window(u0, v0, u1 - u0, v1 - v0)); ok = (a > -500) & (a != nod)
                if not ok.any(): continue
                # voids / borders: nearest valid value for the interpolation, coverage tracked separately
                if not ok.all():
                    from scipy import ndimage as ni
                    ix = ni.distance_transform_edt(~ok, return_distances=False, return_indices=True); a = a[ix[0], ix[1]]
                mu, mv = (u - u0).astype(np.float32), (v - v0).astype(np.float32)
                s = cv2.remap(a, mu, mv, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); c = cv2.remap(ok.astype(np.float32), mu, mv, cv2.INTER_NEAREST, borderValue=0)
                blk = lambda q: q.reshape(hh, 6, w, 6).swapaxes(1, 2).reshape(hh, w, 36)
                c = blk(c); s = blk(s); cnt = c.sum(2); m = (s * c).sum(2) / np.maximum(cnt, 1); s = np.where(c > 0, s, m[..., None]); s = np.sort(s, axis=2)
                old = A[3, j:j + hh, i:i + w]; tot = old + cnt; use = cnt > 0
                # cells cut by a tile border collect samples from both tiles
                for q, val in ((0, m), (1, s[..., 5]), (2, s[..., 18])): A[q, j:j + hh, i:i + w] = np.where(use, (A[q, j:j + hh, i:i + w] * old + val * cnt) / np.maximum(tot, 1), A[q, j:j + hh, i:i + w])
                A[3, j:j + hh, i:i + w] = np.minimum(tot, 9999); n += 1
    A.flush(); os.remove(p); open(done, 'w').write('1'); print(nm, 'blocks', n, 'dl %.0f s, %.0f s' % (t1 - t0, time.time() - t1), flush=True)

def _get(u):
    r = requests.get(u, stream=True, timeout=90); r.raise_for_status(); return r

def dem13(r, c, half):
    """1/3 arc-second DEM sampled at pixel centres c (area mean over the step when coarser)."""
    w, s, e, n = r.bbox_ll(half + 300); step = c[1] - c[0]; k = max(int(round(step / 8)), 1); out = np.zeros((len(c), len(c)), np.float32); P = []
    for la in range(int(math.floor(s)) + 1, int(math.floor(n)) + 2):
        for lo in range(int(math.floor(w)), int(math.floor(e)) + 1):
            with rasterio.open(f'/vsicurl/{HOST}StagedProducts/Elevation/13/TIFF/current/n{la:02d}w{-lo:03d}/USGS_13_n{la:02d}w{-lo:03d}.tif') as d:
                res = d.transform.a; q = 4 * res      # tiles overlap by 6 px
                x0, x1, y0, y1 = max(w, lo - q), min(e, lo + 1 + q), max(s, la - 1 - q), min(n, la + q)
                win = from_bounds(x0, y0, x1, y1, d.transform).round_offsets().round_lengths(); P.append((d.read(1, window=win), d.window_transform(win), res)); print('  1/3"', la, lo, P[-1][0].shape, flush=True)
    res = P[0][2]; W = int((e - w) / res) + 3; H = int((n - s) / res) + 3; M = np.full((H, W), np.nan, np.float32)
    for a, T, _ in P:
        i = int(round((T.c - w) / res)) + 1; j = int(round((n - T.f) / res)) + 1; ii, jj = max(i, 0), max(j, 0); a = a[jj - j:, ii - i:][:H - jj, :W - ii]; q = M[jj:jj + a.shape[0], ii:ii + a.shape[1]]; q[...] = np.where((a > -500) & np.isnan(q), a, q); wx = T.c - i * res; ny = T.f + j * res
    print('  mosaic', M.shape, 'nan', int(np.isnan(M).sum()), flush=True)
    o = (np.arange(k) + .5) / k * step - step / 2
    for i in range(0, len(c), 256):
        cc = (c[i:i + 256, None] + o).ravel(); X, Z = np.meshgrid((c[:, None] + o).ravel(), cc); lon, lat = r.to_ll(X, Z)
        v = np.vstack([cv2.remap(M, *[q[p:p + 512].astype(np.float32) for q in ((lon - wx) / res - .5, (ny - lat) / res - .5)], cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE) for p in range(0, len(cc), 512)]) if len(c) * k < 32000 else None
        out[i:i + 256] = v.reshape(-1, k, len(c), k).mean((1, 3))
    return out

def merge(r):
    from scipy import ndimage as ni
    c = (np.arange(N) + .5) * 6 - N * 3.0; base = dem13(r, c, N * 3.0); out = base.copy(); lo = base.copy(); lay = os.path.join(r.work, 'usgs')
    for p in PROJ[::-1]:
        fp = os.path.join(lay, p + '.npy')
        if not os.path.exists(fp): continue
        A = np.load(fp, mmap_mode='r'); ok = A[3] >= 30
        if not ok.any(): continue
        ok = cv2.erode(ok.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; d = cv2.distanceTransform(np.pad(ok.astype(np.uint8), 1, constant_values=1), cv2.DIST_L2, 5)[1:-1, 1:-1]
        w = np.clip(d / 12, 0, 1); w = w * w * (3 - 2 * w); e = (A[0] - out)[(d > 1) & (d < 12)]
        print(p, 'cover %.3f' % ok.mean(), 'border step median %.2f p5 %.2f p95 %.2f' % (np.median(e), *np.percentile(e, [5, 95])) if len(e) else '', flush=True)
        out += (A[0] - out) * w; lo += (A[1] - lo) * w; r.save('cov_' + p, ok)
    r.save('raw_near', out); r.save('raw_near_lo', lo); print('near', out.min(), out.max())
    f = dem13(r, axis(FAR_N, FAR_SIZE), FAR_SIZE / 2); r.save('raw_far', f); print('far', f.min(), f.max(), flush=True)

if __name__ == '__main__':
    r = Region(sys.argv[2] if len(sys.argv) > 2 else 'zion'); cv2.setNumThreads(1); yos = r.id == 'yosemite'
    if yos: PROJ, NAD = PROJ_YOS, 26911
    if sys.argv[1] == 'tiles':
        d = json.load(open(os.path.join(WORK, r.id, 'usgs_tiles.json'))); import re
        for p in PROJ:
            for k, s in d[p]:
                m = re.search(r'_x(\d+)y(\d+)_', k)
                if ('1M_11' in k) != yos or int(m[1]) not in ((25, 26, 27, 28) if yos else (31, 32, 33)) or int(m[2]) not in ((416, 417, 418, 419, 420) if yos else (412, 413, 414, 415)): continue
                tile(r, k)
    else: merge(r)
