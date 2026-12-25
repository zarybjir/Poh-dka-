"""swisstopo open data (data.geo.admin.ch, © swisstopo) -> 2 m LV95 mosaics around a Swiss region (work/<id>/swiss/).
swiss_fetch.py <region> list    STAC index of swissALTI3D, SWISSIMAGE and swissSURFACE3D raster tiles
swiss_fetch.py <region> dem     newest 2 m swissALTI3D tile per km² -> dem.npy (float32), dem_year.npy
swiss_fetch.py <region> img     every SWISSIMAGE year, 2 m asset -> img_<k>.npy (k = 0 newest), img_year.npy
swiss_fetch.py <region> dsm     surface model read through the 2 m COG overview -> dsm.npy
Tiles are held in memory only; nothing but the mosaics is stored."""
import cv2, rasterio, re
from rasterio.io import MemoryFile
from common import *
API = 'https://data.geo.admin.ch/api/stac/v0.9/collections/'
COLL = dict(dem='ch.swisstopo.swissalti3d', img='ch.swisstopo.swissimage-dop10', dsm='ch.swisstopo.swisssurface3d-raster')
PADM = 1100.0; RES = 2.0; T = 500
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif', GDAL_HTTP_MAX_RETRY='5', GDAL_HTTP_RETRY_DELAY='2', CURL_CA_BUNDLE='/root/.ccr/ca-bundle.crt', GDAL_CACHEMAX='128')

class Grid:
    """km tiles covering the padded near square; mosaic pixel (0,0) = north-west corner."""
    def __init__(s, r):
        tr = Transformer.from_crs(r.crs, 'EPSG:2056', always_xy=True); t = np.linspace(-1, 1, 41) * (NEAR_SIZE / 2 + PADM); o = np.full_like(t, t[-1])
        E, N = tr.transform(np.r_[t, t, -o, o], np.r_[-o, o, t, t]); s.e0, s.e1, s.n0, s.n1 = int(E.min() // 1000), int(E.max() // 1000), int(N.min() // 1000), int(N.max() // 1000)
        s.W, s.H = (s.e1 - s.e0 + 1) * T, (s.n1 - s.n0 + 1) * T; s.dir = os.path.join(r.work, 'swiss'); os.makedirs(s.dir, exist_ok=True); s.tr = tr
    def tiles(s): return [(e, n) for n in range(s.n1, s.n0 - 1, -1) for e in range(s.e0, s.e1 + 1)]
    def at(s, e, n): return slice((s.n1 - n) * T, (s.n1 - n + 1) * T), slice((e - s.e0) * T, (e - s.e0 + 1) * T)
    def uv(s, x, z):
        """game coordinates -> mosaic pixel coordinates"""
        E, N = s.tr.transform(x, -np.asarray(z)); return (E - s.e0 * 1000) / RES - .5, ((s.n1 + 1) * 1000 - N) / RES - .5

def listing(r, g, coll):
    inv = Transformer.from_crs('EPSG:2056', 'EPSG:4326', always_xy=True); out = []
    lo, la = inv.transform([g.e0 * 1000, (g.e1 + 1) * 1000, g.e0 * 1000, (g.e1 + 1) * 1000], [g.n0 * 1000, g.n0 * 1000, (g.n1 + 1) * 1000, (g.n1 + 1) * 1000])
    url = f'{API}{coll}/items?bbox={min(lo):.5f},{min(la):.5f},{max(lo):.5f},{max(la):.5f}&limit=100'
    while url:
        assert url.startswith('https://data.geo.admin.ch/'), url
        d = requests.get(url, timeout=60).json()
        for f in d['features']:
            m = re.search(r'_(\d{4})_(\d{4})-(\d{4})$', f['id'])
            if m: out.append(dict(year=int(m[1]), e=int(m[2]), n=int(m[3]), href=[a['href'] for a in f['assets'].values() if a['href'].endswith('.tif')]))
        url = next((l['href'] for l in d.get('links', []) if l.get('rel') == 'next'), None)
    return [x for x in out if g.e0 <= x['e'] <= g.e1 and g.n0 <= x['n'] <= g.n1]

def get(url):
    assert url.startswith('https://data.geo.admin.ch/'), url
    for k in range(5):
        try: q = requests.get(url, timeout=90); q.raise_for_status(); return q.content
        except Exception:
            if k == 4: raise
            time.sleep(2 * k + 2)

def check(d, e, n): b = d.bounds; assert d.crs.to_epsg() == 2056 and abs(b.left - e * 1000) < 1 and abs(b.top - (n + 1) * 1000) < 1, (d.crs, b)

if __name__ == '__main__':
    r = Region(sys.argv[1]); g = Grid(r); what = sys.argv[2]; ix = os.path.join(g.dir, 'index.json'); cv2.setNumThreads(1)
    if what == 'list':
        I = {k: listing(r, g, c) for k, c in COLL.items()}; json.dump(I, open(ix, 'w')); from collections import Counter
        print('grid', g.e0, g.e1, g.n0, g.n1, (g.H, g.W), 'tiles', len(g.tiles()))
        for k, v in I.items(): print(k, len(v), 'km2', len({(x['e'], x['n']) for x in v}), sorted(Counter(x['year'] for x in v).items()))
        sys.exit()
    I = json.load(open(ix))[what]; by = {}
    for x in I: by.setdefault((x['e'], x['n']), []).append(x)
    for v in by.values(): v.sort(key=lambda x: -x['year'])
    K = max(len(v) for v in by.values()) if what == 'img' else 1; yr = np.zeros((K, g.n1 - g.n0 + 1, g.e1 - g.e0 + 1), np.int16)
    nm = lambda k: os.path.join(g.dir, f'img_{k}.npy' if what == 'img' else what + '.npy')
    M = [np.lib.format.open_memmap(nm(k), 'w+', np.uint8 if what == 'img' else np.float32, (g.H, g.W) + ((3,) if what == 'img' else ())) for k in range(K)]
    if what != 'img': M[0][:] = np.nan
    def one(j):
        k, x = j; s = g.at(x['e'], x['n']); u = [h for h in x['href'] if '_2_2056' in h]
        if what == 'dsm':
            with rasterio.open('/vsicurl/' + x['href'][0], overview_level=1) as d:      # 0.5 m -> 2 m
                check(d, x['e'], x['n']); a = d.read(1).astype(np.float32); a[(a < -100) | (a > 5000)] = np.nan
            if a.shape != (T, T): a = cv2.resize(a, (T, T), interpolation=cv2.INTER_AREA)
        else:
            with MemoryFile(get(u[0])) as f, f.open() as d:
                check(d, x['e'], x['n']); a = d.read(); assert a.shape[1:] == (T, T), a.shape
                a = a[:3].transpose(1, 2, 0) if what == 'img' else np.where((a[0] < 0) | (a[0] > 5000), np.nan, a[0])
        M[k][s] = a; yr[k, g.n1 - x['n'], x['e'] - g.e0] = x['year']
    J = [(k, x) for v in by.values() for k, x in enumerate(v[:K])]; t = time.time()
    with ThreadPoolExecutor(6) as ex:
        for i, _ in enumerate(ex.map(one, J)):
            if i % 100 == 0: print(what, i, '/', len(J), round(time.time() - t), 's', flush=True)
    for m in M: m.flush()
    np.save(os.path.join(g.dir, what + '_year.npy'), yr); print(what, 'done', round(time.time() - t), 's', 'missing tiles', int((yr[0] == 0).sum()), 'nan', float(np.isnan(M[0][::7, ::7]).mean()) if what != 'img' else '')
