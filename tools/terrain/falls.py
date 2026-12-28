"""Step 16b: waterfalls follow their mapped stream over the lidar cliff: adds top, foot, drop and the line [x, z] to meta.json "waterfalls".
  falls.py <region> [--write]"""
import shapely
from shapely.ops import linemerge
from common import *
from routes import load, samp
# measured heights of the famous falls [m] (US National Park Service), only as a check
REAL = {'Upper Yosemite Fall': 436, 'Lower Yosemite Fall': 98, 'Bridalveil Fall': 189, 'Ribbon Fall': 491, 'Nevada Fall': 181, 'Vernal Fall': 97, 'Illilouette Fall': 113, 'Sentinel Fall': 610, 'Horsetail Fall': 480}
def run(rid, write):
    r = Region(rid); m, h = load(rid); S = [x['geom'] for x in ov_load(r, 'water') if x['geom'].geom_type in ('LineString', 'MultiLineString') and x['class'] not in ('waterfall',)]
    S = [g for q in S for g in (q.geoms if q.geom_type == 'MultiLineString' else [q])]; tree = shapely.STRtree(S); out = []
    for w in m['waterfalls']:
        p = shapely.Point(w['x'], w['z']); near = [S[i] for i in tree.query(p.buffer(900))]
        if near:
            u = shapely.unary_union(near); u = linemerge(u) if u.geom_type == 'MultiLineString' else u; L = list(u.geoms) if u.geom_type == 'MultiLineString' else [u]; g = min(L, key=lambda q: q.distance(p)); dist = g.distance(p)
        else: dist = 1e9
        if dist > 60: print('  bez toku', w['name'], round(dist)); out.append(w); continue
        s0 = g.project(p); s = np.arange(max(s0 - 900, 0), min(s0 + 900, g.length), 4.); q = np.array([g.interpolate(t).coords[0][:2] for t in s])
        y = np.minimum(samp(h, q[:, 0], q[:, 1]), 1e9)
        if y[0] < y[-1]: q = q[::-1]; y = y[::-1]; s = s[::-1]
        y = np.minimum.accumulate(y); k = np.abs(s - s0).argmin(); W = 15; sl = (y[:-W] - y[W:]) / (W * 4.)      # drop per metre over 60 m along the stream
        c = np.arange(max(k - 40 - W, 0), min(k + 40, len(sl))); a = c[sl[c].argmax()] if len(c) else 0; steep = .55; i = j = a
        while i > 0 and sl[i - 1] > steep: i -= 1
        while j < len(sl) - 1 and sl[j + 1] > steep: j += 1
        j = min(j + W, len(y) - 1); d1 = (y[:-1] - y[1:]) / 4
        while i < j - 3 and d1[i] < .35: i += 1
        while j > i + 3 and d1[j - 1] < .35: j -= 1
        drop = y[i] - y[j]; ln = shapely.LineString(q[i:j + 1]).simplify(3.)
        print('  %-24s drop %4.0f  (udává se %s)  top %d,%d,%d  foot %d,%d,%d  bodů %d' % (w['name'], drop, REAL.get(w['name'], '-'), *q[i], y[i], *q[j], y[j], len(ln.coords)))
        if drop < 25: continue
        out.append(dict(w, drop=round(float(drop)), top=[round(float(q[i][0]), 1), round(float(q[i][1]), 1), round(float(y[i]), 1)], foot=[round(float(q[j][0]), 1), round(float(q[j][1]), 1), round(float(y[j]), 1)], line=[[round(a, 1), round(b, 1)] for a, b in ln.coords]))
    if write: m['waterfalls'] = out; json.dump(m, open(os.path.join(OUT, rid, 'meta.json'), 'w'), ensure_ascii=False, indent=1); print('zapsáno', len(out))
if __name__ == '__main__': run(sys.argv[1], '--write' in sys.argv)
