"""Fitz Roy, step 1 (replaces height_raw.py): Copernicus GLO-30 (30 m surface model, AWS open data) -> raw_near, raw_far."""
import cv2, rasterio
from rasterio.windows import from_bounds
from common import *
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', CURL_CA_BUNDLE='/root/.ccr/ca-bundle.crt', GDAL_HTTP_MAX_RETRY='5')
BASE = '/vsicurl/https://copernicus-dem-30m.s3.amazonaws.com/'

def mosaic(r, half):
    w, s, e, n = r.bbox_ll(half + 600); P = []
    for la in range(math.floor(s), math.floor(n) + 1):
        for lo in range(math.floor(w), math.floor(e) + 1):
            nm = f'Copernicus_DSM_COG_10_{"N" if la >= 0 else "S"}{abs(la):02d}_00_{"E" if lo >= 0 else "W"}{abs(lo):03d}_00_DEM'
            with rasterio.open(f'{BASE}{nm}/{nm}.tif') as d:
                win = from_bounds(max(w, lo), max(s, la), min(e, lo + 1), min(n, la + 1), d.transform).round_offsets().round_lengths(); P.append((d.read(1, window=win), d.window_transform(win)))
    T = P[0][1]; X0, Y0 = min(t.c for _, t in P), max(t.f for _, t in P); ij = [(round((Y0 - t.f) / -t.e), round((t.c - X0) / t.a)) for _, t in P]
    M = np.full((max(j + p.shape[0] for (j, _), (p, _) in zip(ij, P)), max(i + p.shape[1] for (_, i), (p, _) in zip(ij, P))), np.nan, np.float32)
    for (j, i), (p, _) in zip(ij, P): M[j:j + p.shape[0], i:i + p.shape[1]] = p
    print(r.id, 'mosaic', M.shape, 'nan', int(np.isnan(M).sum()), 'cell', T.a, T.e); return M, X0, Y0, T.a, -T.e

def sample(r, c, half):
    M, X0, Y0, a, e = mosaic(r, half); step = c[1] - c[0]
    if step > 36: M = cv2.GaussianBlur(M, (0, 0), .45 * step / 30)
    # 30 m cells to 6 m: a cubic spline surface (C2) shows no facets on the slopes, unlike Lanczos or bicubic convolution
    from scipy import ndimage as ni
    S = ni.spline_filter(M.astype(np.float64), 3).astype(np.float32); out = np.empty((len(c), len(c)), np.float32)
    for i in range(0, len(c), 256):
        X, Z = np.meshgrid(c, c[i:i + 256]); lon, lat = r.to_ll(X, Z); out[i:i + 256] = ni.map_coordinates(S, [(Y0 - lat) / e - .5, (lon - X0) / a - .5], order=3, prefilter=False, mode='nearest')
    return out

if __name__ == '__main__':
    r = Region(sys.argv[1] if len(sys.argv) > 1 else 'fitzroy'); N = NEAR_N + 256
    a = sample(r, (np.arange(N) + .5) * 6 - N * 3., N * 3.); r.save('raw_near', a); b = sample(r, axis(FAR_N, FAR_SIZE), FAR_SIZE / 2); r.save('raw_far', b); print('near', a.min(), a.max(), 'far', b.min(), b.max())
