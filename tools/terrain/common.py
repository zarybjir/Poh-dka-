"""Shared definitions for the terrain pipeline (regions, projection, grids, download cache)."""
import os, sys, io, math, json, hashlib, time
import numpy as np, requests
from concurrent.futures import ThreadPoolExecutor
from pyproj import Transformer, CRS

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'game', 'regions')
# Raw downloads + intermediate arrays; override with TERRAIN_CACHE.
WORK = os.environ.get('TERRAIN_CACHE', '/tmp/claude-0/s/607502375828/scratchpad/terrain')

NEAR_N, NEAR_SIZE = 4096, 24576.0
FAR_N, FAR_SIZE = 2048, 98304.0

REGIONS = {
    'hallstatt': dict(lat=47.530, lon=13.630, name='Hallstatt a Dachstein', utm=33),
    'glockner':  dict(lat=47.090, lon=12.720, name='Großglockner', utm=33),
    'geiranger': dict(lat=62.130, lon=7.050,  name='Geirangerfjord', utm=32),
    'eiger':     dict(lat=46.588, lon=7.970,  name='Eiger a Lauterbrunnen', utm=32),
    'zion':      dict(lat=37.265, lon=-112.970, name='Kaňon Zion', utm=12),
    'yosemite':  dict(lat=37.745, lon=-119.585, name='Yosemite', utm=11),
    'fitzroy':   dict(lat=-49.285, lon=-73.005, name='Fitz Roy', utm=18, south=True),
    'newyork':   dict(lat=40.745, lon=-73.985, name='New York', utm=18),
    'dubaj':     dict(lat=25.165, lon=55.240, name='Dubaj', utm=40),
}
def epsg(rid): return (32700 if REGIONS[rid].get('south') else 32600) + REGIONS[rid]['utm']
CITY = ('newyork', 'dubaj')

# centre x, z, heading [deg, 0 = north, clockwise], length, width
AIRFIELD = {
    'hallstatt': dict(x=4150., z=-2785., heading=108., length=850., width=40., name='Obertraun'),
    'glockner':  dict(x=5580., z=-5040., heading=12., length=850., width=40., name='Ferleiten'),
    'geiranger': dict(x=6335., z=-4405., heading=164., length=850., width=40., name='Eidsvatnet'),
    'zion':      dict(x=-7300., z=9900., heading=4., length=850., width=40., name='Rockville Bench'),
    'eiger':     dict(x=-7041., z=-9772., heading=226.5, length=850., width=40., name='Interlaken', paved=True),
    'yosemite':  dict(x=-4640., z=2380., heading=86., length=850., width=40., name='El Capitan Meadow'),
    'fitzroy':   dict(x=10320., z=7020., heading=324., length=850., width=40., name='Río de las Vueltas'),
}
def airfield_dist(rid, X, Z, grow_l=0., grow_w=0.):
    """Distance outside the (grown) runway rectangle in metres, 0 inside."""
    a = AIRFIELD[rid]; t = math.radians(a['heading']); d = (math.sin(t), -math.cos(t)); u = (X - a['x']) * d[0] + (Z - a['z']) * d[1]; v = -(X - a['x']) * d[1] + (Z - a['z']) * d[0]
    return np.hypot(np.maximum(np.abs(u) - a['length'] / 2 - grow_l, 0), np.maximum(np.abs(v) - a['width'] / 2 - grow_w, 0))

class Region:
    def __init__(self, rid):
        r = REGIONS[rid]
        self.id, self.lat, self.lon, self.name, self.utm = rid, r['lat'], r['lon'], r['name'], r['utm']
        self.crs = CRS.from_proj4(f"+proj=tmerc +lat_0={self.lat} +lon_0={self.lon} +k=1 +x_0=0 +y_0=0 +datum=WGS84 +units=m")
        self._to_ll = Transformer.from_crs(self.crs, 'EPSG:4326', always_xy=True)
        self._from_ll = Transformer.from_crs('EPSG:4326', self.crs, always_xy=True)
        self.out = os.path.join(OUT, rid); os.makedirs(self.out, exist_ok=True)
        self.work = os.path.join(WORK, 'work', rid); os.makedirs(self.work, exist_ok=True)

    # game coordinates: x east, z south
    def to_ll(self, x, z):
        return self._to_ll.transform(x, -np.asarray(z))
    def from_ll(self, lon, lat):
        x, n = self._from_ll.transform(lon, lat)
        return x, -np.asarray(n)
    def bbox_ll(self, half):
        t = np.linspace(-half, half, 41); o = np.full_like(t, half)
        lon, lat = self.to_ll(np.r_[t, t, -o, o], np.r_[-o, o, t, t])
        return lon.min(), lat.min(), lon.max(), lat.max()

    def save(self, name, a): np.save(os.path.join(self.work, name + '.npy'), a)
    def load(self, name, mmap=None): return np.load(os.path.join(self.work, name + '.npy'), mmap_mode=mmap)
    def has(self, name): return os.path.exists(os.path.join(self.work, name + '.npy'))

def axis(n, size):
    """Pixel centre coordinates."""
    return (np.arange(n) + 0.5) * (size / n) - size / 2

_s = requests.Session()
_s.mount('https://', requests.adapters.HTTPAdapter(pool_connections=16, pool_maxsize=16))
def fetch(url, retries=5, missing_ok=False):
    p = os.path.join(WORK, 'cache', hashlib.sha1(url.encode()).hexdigest())
    if os.path.exists(p):
        with open(p, 'rb') as f: return f.read()
    for k in range(retries):
        try:
            r = _s.get(url, timeout=90)
            if r.status_code == 404 and missing_ok: return None
            r.raise_for_status()
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p + f'.{os.getpid()}.{id(r)}', 'wb') as f: f.write(r.content)
            os.replace(f.name, p)
            return r.content
        except Exception:
            if k == retries - 1: raise
            time.sleep(2 * (k + 1))

def ov_load(reg, typ):
    """Overture rows with geometry converted to game coordinates (x east, z south)."""
    import pickle, shapely
    rows = pickle.load(open(os.path.join(reg.work, f'ov_{typ}.pkl'), 'rb'))
    if not rows: return rows
    g = shapely.from_wkb(np.array([x['wkb'] for x in rows], dtype=object))
    c = shapely.get_coordinates(g); X, Z = reg.from_ll(c[:, 0], c[:, 1]); g = shapely.set_coordinates(g, np.c_[X, Z])
    for x, q in zip(rows, g): x['geom'] = q; x.pop('wkb', None); x.pop('bbox', None)
    return rows
