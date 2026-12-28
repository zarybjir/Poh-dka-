"""Step 3: list Sentinel-2 C1 L2A scenes and score cloud/snow inside the near and far squares using SCL."""
import re, pickle, rasterio
from rasterio.windows import from_bounds
from pyproj import Transformer
from common import *
S2 = 'https://e84-earth-search-sentinel-data.s3.us-west-2.amazonaws.com/'
TILES = {'hallstatt': ['33/T/UN', '33/T/VN', '33/U/UP', '33/U/VP'], 'glockner': ['33/T/UN', '33/T/UM', '32/T/QT', '32/T/QS'],
         'geiranger': ['32/V/LP', '32/V/MP', '32/V/LQ', '32/V/MQ'],
         'eiger': ['32/T/MS', '32/T/LS', '32/T/MT', '32/T/LT'],
         'zion': ['12/S/TG', '12/S/UG', '12/S/TF', '12/S/UF'],
         'yosemite': ['11/S/KB', '11/S/KC', '11/S/LB', '11/S/LC'], 'fitzroy': ['18/F/XL', '18/F/XK', '18/F/WL', '18/F/WK'],
         'newyork': ['18/T/WL', '18/T/WK', '18/T/XL', '18/T/XK'], 'dubaj': ['40/R/CN', '40/R/BN', '40/R/CP', '40/R/BP']}
MONTHS = {'hallstatt': (7, 8, 9), 'glockner': (7, 8, 9), 'geiranger': (7, 8, 9), 'eiger': (7, 8, 9), 'zion': (5, 6, 7), 'yosemite': (7, 8, 9), 'fitzroy': (1, 2, 3, 12), 'newyork': (6, 7), 'dubaj': (5, 6)}      # zion: sun 65-73 deg, before/around the solstice
YEARS = range(2019, 2027)
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif', GDAL_HTTP_MAX_RETRY='5', GDAL_HTTP_RETRY_DELAY='2',
                  CURL_CA_BUNDLE='/root/.ccr/ca-bundle.crt', AWS_NO_SIGN_REQUEST='YES', GDAL_CACHEMAX='256', VSI_CACHE='TRUE')

def scenes(tile, months=(7, 8, 9)):
    out = []
    for y in YEARS:
        for m in months:
            t = requests.get(S2, params={'list-type': 2, 'prefix': f'sentinel-2-c1-l2a/{tile}/{y}/{m}/', 'delimiter': '/'}, timeout=60).text
            out += [p for p in re.findall(r'<Prefix>([^<]+_L2A/)</Prefix>', t)]
    return out

def score(r, pre):
    n = pre.rstrip('/').split('/')[-1]
    try:
        meta = json.loads(fetch(S2 + pre + n + '.json'))
        p = meta['properties']
        if p.get('eo:cloud_cover', 100) > 75: return None
        with rasterio.open('/vsicurl/' + S2 + pre + 'SCL.tif', overview_level=1) as d:   # 80 m
            tr = Transformer.from_crs(r.crs, d.crs, always_xy=True); res = {}
            for nm, half in (('near', 12288), ('far', 49152)):
                q = np.array([(a, b) for a in (-half, half) for b in (-half, half)]); X, Y = tr.transform(q[:, 0], q[:, 1])
                a = d.read(1, window=from_bounds(X.min(), Y.min(), X.max(), Y.max(), d.transform), boundless=True, fill_value=0)
                tot = a.size; v = a > 0
                res[nm] = dict(valid=float(v.mean()), cloud=float(np.isin(a, (3, 8, 9, 10)).sum() / max(v.sum(), 1)), snow=float((a == 11).sum() / max(v.sum(), 1)), dark=float((a == 2).sum() / max(v.sum(), 1)))
    except Exception as e:
        print('ERR', n, str(e)[:100]); return None
    if 'red' not in meta['assets']: return None
    a = meta['assets']['red']; rb = (a.get('raster:bands') or [{}])[0]
    return dict(pre=pre, name=n, date=p['datetime'][:10], az=p['view:sun_azimuth'], el=p['view:sun_elevation'], epsg=p['proj:epsg'],
                scale=rb.get('scale'), offset=rb.get('offset'), base=p.get('s2:processing_baseline'), **{f'{k}_{q}': v for k, d in res.items() for q, v in d.items()})

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS:
        r = Region(rid); p = os.path.join(r.work, 's2_scenes.pkl'); al = []
        for t in TILES[rid]:
            s = scenes(t, MONTHS[rid])
            with ThreadPoolExecutor(6) as ex: got = [x for x in ex.map(lambda q: score(r, q), s) if x]
            for g in got: g['tile'] = t
            al += got; print(rid, t, len(s), len(got), flush=True)
        pickle.dump(al, open(p, 'wb'))
        for x in sorted([x for x in al if x['near_valid'] > .5], key=lambda x: x['near_cloud'] + x['near_snow'])[:25]:
            print(x['name'], x['epsg'], *(f"{q}={x[q]:.3f}" for q in ('near_valid', 'near_cloud', 'near_snow', 'near_dark', 'far_valid', 'far_cloud', 'far_snow')), round(x['el'], 1), x['scale'], x['offset'], flush=True)
