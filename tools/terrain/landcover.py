"""Step 4: ESA WorldCover 2021 v200 classes in the near (6 m, pad 128) and far grids."""
import cv2, rasterio
from rasterio.windows import from_bounds
from common import *
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', CURL_CA_BUNDLE='/root/.ccr/ca-bundle.crt', GDAL_HTTP_MAX_RETRY='5')

def grid_classes(r, n, size, pad, ovr):
    step = size / n; half = size / 2 + (pad + 4) * step
    w, s, e, nn = r.bbox_ll(half)
    name = f'N{int(s // 3 * 3):02d}{"E" if w >= 0 else "W"}{abs(int(w // 3 * 3)):03d}'
    kw = {} if ovr is None else dict(overview_level=ovr)
    with rasterio.open(f'/vsicurl/https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_{name}_Map.tif', **kw) as d:
        win = from_bounds(w, s, e, nn, d.transform).round_offsets().round_lengths()
        a = d.read(1, window=win); t = d.window_transform(win)
    c = (np.arange(-pad, n + pad) + 0.5) * step - size / 2; out = np.empty((len(c), len(c)), np.uint8)
    for i in range(0, len(c), 512):
        X, Z = np.meshgrid(c, c[i:i + 512]); lon, lat = r.to_ll(X, Z)
        out[i:i + 512] = cv2.remap(a, ((lon - t.c) / t.a - .5).astype(np.float32), ((lat - t.f) / t.e - .5).astype(np.float32), cv2.INTER_NEAREST, borderMode=cv2.BORDER_REPLICATE)
    return out

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS:
        r = Region(rid)
        for nm, a in (('wc_near', grid_classes(r, NEAR_N, NEAR_SIZE, 128, None)), ('wc_far', grid_classes(r, FAR_N, FAR_SIZE, 0, 1))):
            r.save(nm, a); u, k = np.unique(a, return_counts=True); print(rid, nm, dict(zip(u.tolist(), (k / a.size).round(3).tolist())), flush=True)
