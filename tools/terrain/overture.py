"""Step 2: Overture Maps extracts via HTTPS range reads (pyarrow) -> pickles with WKB geometry."""
import pickle, re, struct, threading
import pyarrow as pa, pyarrow.parquet as pq
from common import *
HOST = 'https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com/'
REL = 'release/2026-12-16.0/'

class RangeFile(io.RawIOBase):
    """Read-only seekable file over HTTPS ranges."""
    def __init__(self, url, size):
        self.url, self.size_, self.pos = url, size, 0
    def readable(self): return True
    def seekable(self): return True
    def tell(self): return self.pos
    def size(self): return self.size_
    def seek(self, o, w=0):
        self.pos = o if w == 0 else self.pos + o if w == 1 else self.size_ + o
        return self.pos
    def read(self, n=-1):
        if n is None or n < 0: n = self.size_ - self.pos
        n = min(n, self.size_ - self.pos)
        if n <= 0: return b''
        for k in range(6):
            try:
                r = _sess().get(self.url, headers={'Range': f'bytes={self.pos}-{self.pos + n - 1}'}, timeout=90)
                r.raise_for_status()
                if len(r.content) != n: raise IOError('short read')
                break
            except Exception:
                if k == 5: raise
                time.sleep(2 * k + 1)
        self.pos += n
        return r.content
_tl = threading.local()
def _sess():
    if not hasattr(_tl, 's'): _tl.s = requests.Session()
    return _tl.s

def listing(theme, typ):
    out, tok = [], ''
    while True:
        t = requests.get(HOST, params={'list-type': 2, 'prefix': f'{REL}theme={theme}/type={typ}/', **({'continuation-token': tok} if tok else {})}, timeout=60).text
        out += [(k, int(s)) for k, s in re.findall(r'<Key>([^<]+)</Key>.*?<Size>(\d+)</Size>', t)]
        m = re.search(r'<NextContinuationToken>([^<]+)<', t)
        if not m: return out
        tok = m.group(1)

def index(theme, typ):
    """[(key, size, rowgroup, xmin, ymin, xmax, ymax)] from parquet footers, cached."""
    p = os.path.join(WORK, 'cache', f'ovidx_{typ}.pkl')
    if os.path.exists(p): return pickle.load(open(p, 'rb'))
    def one(ks):
        k, s = ks
        tail = RangeFile(HOST + k, s); tail.seek(s - 8); n = struct.unpack('<I', tail.read(8)[:4])[0]
        tail.seek(s - 8 - n); foot = tail.read(n + 8)
        md = pq.read_metadata(pa.BufferReader(b'PAR1' + foot)); out = []
        names = {md.schema.column(i).path: i for i in range(md.num_columns)}
        for g in range(md.num_row_groups):
            rg = md.row_group(g); st = lambda c: rg.column(names['bbox.' + c]).statistics
            out.append((k, s, g, st('xmin').min, st('ymin').min, st('xmax').max, st('ymax').max))
        return out
    with ThreadPoolExecutor(8) as ex: res = [x for l in ex.map(one, listing(theme, typ)) for x in l]
    pickle.dump(res, open(p, 'wb')); return res

COL = {
 'buildings/building': (12700, ['id', 'height', 'num_floors', 'subtype', 'class', 'names', 'roof_shape', 'has_parts', 'min_height', 'roof_height', 'roof_orientation', 'roof_direction', 'facade_material', 'facade_color', 'roof_color']),
 'buildings/building_part': (12700, ['id', 'building_id', 'height', 'num_floors', 'min_height', 'min_floor', 'roof_shape', 'roof_height', 'roof_orientation', 'roof_direction', 'facade_material', 'facade_color', 'roof_color', 'names']),
 'transportation/segment': (13500, ['id', 'subtype', 'class', 'names', 'road_surface', 'road_flags', 'rail_flags', 'width_rules', 'level_rules', 'connectors', 'access_restrictions']),
 'base/water': (50500, ['id', 'subtype', 'class', 'names', 'is_intermittent', 'elevation']),
 'base/land': (50500, ['id', 'subtype', 'class', 'names', 'elevation']),
 'base/land_use': (13500, ['id', 'subtype', 'class', 'names']),
 'base/infrastructure': (13500, ['id', 'subtype', 'class', 'names', 'height']),
 'divisions/division': (50500, ['id', 'subtype', 'class', 'names', 'population']),
}
LANDCLS = {'peak', 'saddle', 'cliff', 'volcano', 'valley', 'ridge', 'glacier', 'cape', 'peninsula', 'mountain_range', 'island'}

if __name__ == '__main__':
    only = os.environ.get('OV')  # one theme/type per process, so that they can run side by side
    for k, (half, cols) in COL.items():
        if only and k != only: continue
        th, ty = k.split('/'); t = time.time(); idx = index(th, ty)
        print(k, 'row groups', len(idx), round(time.time() - t), 's', flush=True)
        for rid in sys.argv[1:] or REGIONS:
            r = Region(rid); p = os.path.join(r.work, f'ov_{ty}.pkl')
            if os.path.exists(p): continue
            w, s, e, n = map(float, r.bbox_ll(half)); t = time.time()
            hit = [i for i in idx if i[3] <= e and i[5] >= w and i[4] <= n and i[6] >= s]
            by = {}
            for i in hit: by.setdefault((i[0], i[1]), []).append(i[2])
            rows = []
            for (key, size), rgs in by.items():
                f = pq.ParquetFile(pa.PythonFile(RangeFile(HOST + key, size), 'r'), pre_buffer=True)
                have = set(f.schema_arrow.names)
                for g in rgs:
                    tb = f.read_row_group(g, columns=[c for c in cols if c in have] + ['geometry', 'bbox'], use_threads=False)
                    b = tb['bbox'].combine_chunks().flatten(); nm = [x.name for x in tb.schema.field('bbox').type]
                    B = {q: np.asarray(v) for q, v in zip(nm, b)}
                    m = (B['xmin'] < e) & (B['xmax'] > w) & (B['ymin'] < n) & (B['ymax'] > s)
                    if m.any(): rows += tb.filter(pa.array(m)).to_pylist()
            for x in rows:
                x['wkb'] = x.pop('geometry'); nm = x.pop('names', None); x['name'] = (nm or {}).get('primary')
            if ty == 'land': rows = [x for x in rows if x['class'] in LANDCLS or x['subtype'] == 'physical']
            pickle.dump(rows, open(p, 'wb'))
            print('  ', rid, k, 'rowgroups', len(hit), 'rows', len(rows), round(time.time() - t), 's', flush=True)
