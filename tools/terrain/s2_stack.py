"""Step 8: choose scenes, read the bands and resample them once (Lanczos) onto the game grids -> stacks on disk."""
import cv2, pickle, rasterio
from rasterio.windows import Window
from pyproj import Transformer
from common import *
os.environ.update(CPL_VSIL_CURL_CHUNK_SIZE='1048576', CPL_VSIL_CURL_CACHE_SIZE='200000000')
from s2_scan import S2
BANDS = ['B02', 'B03', 'B04', 'B08', 'B11', 'SCL']
NS = 11       # near dates
NF = 5        # far dates per tile

def choose(r):
    a = pickle.load(open(r.work + '/s2_scenes.pkl', 'rb')); g = {}
    utm = epsg(r.id)
    for x in a:
        if x['near_valid'] > .15 and x['epsg'] == utm: g.setdefault((x['date'], x['name'][:3]), []).append(x)
    for k, v in g.items():      # one granule per tile (reprocessed / split datatakes appear twice)
        b = {}
        for x in v:
            if x['tile'] not in b or x['near_valid'] > b[x['tile']]['near_valid']: b[x['tile']] = x
        g[k] = list(b.values())
    full = max(sum(x['near_valid'] for x in v) for v in g.values()); L = []
    for k, v in g.items():
        t = sum(x['near_valid'] for x in v)
        if t < .97 * full: continue
        c, s, d = (sum(x[q] * x['near_valid'] for x in v) / t for q in ('near_cloud', 'near_snow', 'near_dark'))
        L.append((c * 5 + s * 1.5 + d * .8 + (.9 * (1 - math.sin(math.radians(v[0]['el']))) if r.id == 'fitzroy' else 0), k, v, c, s, d))
    L.sort(key=lambda q: q[0]); near = L[:NS]
    far = {}
    for t in sorted({x['tile'] for x in a}):
        c = [x for x in a if x['tile'] == t and x['far_valid'] > .02]
        if not c: continue
        m = max(x['far_valid'] for x in c)
        c = [x for x in c if x['far_valid'] > .93 * m]; c.sort(key=lambda x: x['far_cloud'] * 4 + x['far_snow'] * 1.5 + x['far_dark'] * .8); far[t] = c[:NF]
    return near, far

def coarse_map(r, crs, c):
    """Target pixel -> UTM coordinates, evaluated on a 97² lattice (error < 0.05 m) and bilinearly expanded."""
    tr = Transformer.from_crs(r.crs, crs, always_xy=True); n = len(c); g = np.linspace(0, n - 1, 97); cc = c[0] + g * (c[1] - c[0])
    X, Y = tr.transform(*[q for q in np.meshgrid(cc, -cc)]); X0, Y0 = X[0, 0], Y[0, 0]
    t = (np.arange(n) * 96 / (n - 1)).astype(np.float64); i = np.minimum(t.astype(int), 95); f = t - i
    def up(A):
        A = A[:, i] * (1 - f) + A[:, i + 1] * f; return A[i] * (1 - f)[:, None] + A[i + 1] * f[:, None]
    return up(X - X0).astype(np.float32), up(Y - Y0).astype(np.float32), X0, Y0

def read_band(x, B, o, XY):
    X, Y, X0, Y0 = XY
    url = '/vsicurl/' + S2 + x['pre'] + B + '.tif'
    for k in range(6):
        try:
            with rasterio.open(url, **({} if o is None else dict(overview_level=o))) as d:
                T = d.transform
                u0, u1 = (X.min() + X0 - T.c) / T.a - 6, (X.max() + X0 - T.c) / T.a + 6; v0, v1 = (Y.max() + Y0 - T.f) / T.e - 6, (Y.min() + Y0 - T.f) / T.e + 6
                u0, v0 = max(int(u0), 0), max(int(v0), 0); u1, v1 = min(int(u1) + 1, d.width), min(int(v1) + 1, d.height)
                if u1 <= u0 + 4 or v1 <= v0 + 4: return None
                return d.read(1, window=Window(u0, v0, u1 - u0, v1 - v0)), T, u0, v0
        except Exception as ex:
            if k == 5: raise
            print('retry', str(ex)[:100], flush=True); time.sleep(4)

def warp(r, scenes, n, size, ovr10, ovr20):
    """Reflectance * 4e4 (5 bands) + SCL from one or more tiles of the same datatake."""
    c = axis(n, size); out = np.zeros((6, n, n), np.uint16)
    for x in scenes:
        XY = coarse_map(r, f"EPSG:{x['epsg']}", c); ov = [ovr10] * 4 + [ovr20] * 2
        with ThreadPoolExecutor(6) as ex: got = list(ex.map(lambda b: read_band(x, BANDS[b], ov[b], XY), range(6)))
        for b in range(6):
            if got[b] is None: continue
            a, T, u0, v0 = got[b]; got[b] = None
            u = ((XY[0] + (XY[2] - T.c)) / T.a - .5 - u0).astype(np.float32); v = ((XY[1] + (XY[3] - T.f)) / T.e - .5 - v0).astype(np.float32)
            if b < 5:
                dn = a.astype(np.float32); a = np.clip(dn * 1e-4 + (x['offset'] or 0), 0, 1.5) + 1e-3; z = dn == 0; a[z] = 0
                q = cv2.remap(a, u, v, cv2.INTER_LANCZOS4 if ov[b] is None and b < 4 else cv2.INTER_CUBIC, borderValue=0)
                ok = cv2.remap((~z).astype(np.float32), u, v, cv2.INTER_LINEAR, borderValue=0) > .999
                q = np.where(ok, np.clip(q, 1e-3, 1.6) * 4e4, 0)
            else: q = cv2.remap(a.astype(np.float32), u, v, cv2.INTER_NEAREST, borderValue=0)
            out[b] = np.where(out[b] == 0, q.astype(np.uint16), out[b])
    return out

if __name__ == '__main__':
    for rid in [a for a in sys.argv[1:] if a[0] != '-'] or REGIONS:
        r = Region(rid); near, far = choose(r); info = dict(near=[], far=[])
        S = np.lib.format.open_memmap(r.work + '/s2_near.npy', 'w+', np.uint16, (len(near), 6, NEAR_N, NEAR_N))
        for k, (_, key, sc, c, s, d) in enumerate(near):
            t = time.time(); S[k] = warp(r, sc, NEAR_N, NEAR_SIZE, None, None); info['near'].append(sc)
            print(rid, 'near', key, [x['tile'] for x in sc], round(c, 3), round(s, 3), round(sc[0]['el'], 1), round(time.time() - t), 's', flush=True)
        fl = [x for v in far.values() for x in v]
        if os.path.exists(r.work + '/s2_far.npy') and '--near' in sys.argv: info['far'] = [[x] for x in fl]; fl = []
        else: F = np.lib.format.open_memmap(r.work + '/s2_far.npy', 'w+', np.uint16, (len(fl), 6, FAR_N, FAR_N))
        for k, x in enumerate(fl):
            F[k] = warp(r, [x], FAR_N, FAR_SIZE, 1, 0); info['far'].append([x]); print(rid, 'far', x['name'], x['far_cloud'], round(x['el'], 1), flush=True)
        S.flush(); pickle.dump(info, open(r.work + '/s2_info.pkl', 'wb'))
