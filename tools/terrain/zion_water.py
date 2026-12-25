"""Zion only: river surface. The Overture polygon covers the Virgin River up to the Temple of Sinawava; upstream (The Narrows) the bed is traced in the lidar DEM."""
import cv2, shapely
from scipy import sparse
from scipy.sparse import csgraph
from common import *
PAD = 128
ORG = -(NEAR_N + 2 * PAD) * 3.0
def ij(x, z): return (np.asarray(z) - ORG) / 6 - .5, (np.asarray(x) - ORG) / 6 - .5

def thalweg(h, guide, reach=60., k=.6):
    """Least-cost path that hugs the lowest cells within `reach` m of a guide line; returns [(x, z)] cell centres."""
    N = h.shape[0]; g = shapely.LineString(guide); m = np.zeros((N, N), np.uint8); c = shapely.get_coordinates(g.segmentize(3.0)); j, i = ij(c[:, 0], c[:, 1])
    cv2.polylines(m, [np.round(np.c_[i, j]).astype(np.int32).reshape(-1, 1, 2)], False, 1, max(int(2 * reach / 6), 1)); ys, xs = np.nonzero(m); y0, x0 = ys.min(), xs.min(); m = m[y0:ys.max() + 1, x0:xs.max() + 1]; H = h[y0:y0 + m.shape[0], x0:x0 + m.shape[1]].astype(np.float64)
    q = int(reach / 6) * 2 + 1; low = -cv2.dilate(-np.where(m > 0, H, 1e6).astype(np.float32), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (q, q))); w = 1 + k * np.maximum(H - low, 0)
    idx = np.full(m.shape, -1); idx[m > 0] = np.arange((m > 0).sum()); R, C, V = [], [], []
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
        a = idx[:m.shape[0] - dy, max(-dx, 0):m.shape[1] - max(dx, 0)]; b = idx[dy:, max(dx, 0):m.shape[1] + min(dx, 0)]; wa = w[:m.shape[0] - dy, max(-dx, 0):m.shape[1] - max(dx, 0)]; wb = w[dy:, max(dx, 0):m.shape[1] + min(dx, 0)]
        ok = (a >= 0) & (b >= 0); R.append(a[ok]); C.append(b[ok]); V.append(((wa + wb) * .5 * math.hypot(dx, dy))[ok])
    n = int((m > 0).sum()); G = sparse.coo_matrix((np.concatenate(V), (np.concatenate(R), np.concatenate(C))), (n, n)).tocsr(); G = G + G.T; pt = np.argwhere(m > 0)
    near = lambda p: int(np.argmin(np.hypot(pt[:, 0] + y0 - ij(*p)[0], pt[:, 1] + x0 - ij(*p)[1]) + .3 * (H[pt[:, 0], pt[:, 1]] - low[pt[:, 0], pt[:, 1]])))
    s, e = near(c[0]), near(c[-1]); d, pr = csgraph.dijkstra(G, indices=s, return_predecessors=True); P = [e]
    while P[-1] != s: P.append(pr[P[-1]])
    p = pt[P[::-1]]; return np.c_[(p[:, 1] + x0 + .5) * 6 + ORG, (p[:, 0] + y0 + .5) * 6 + ORG]

def narrows(r, h):
    """River without a polygon: The Narrows (OSM centre line down to the polygon) and the lower valley west of x = -9600."""
    L = [x['geom'] for x in ov_load(r, 'water') if x['class'] == 'river' and x['geom'].geom_type == 'LineString']
    pick = [g for g in L if abs(g.bounds[1] + 10457) < 3 and abs(g.bounds[3] + 3166) < 3] + [g for g in L if abs(g.bounds[1] + 12666) < 3 and abs(g.bounds[3] + 10457) < 3]
    pick += [g.intersection(shapely.box(-1e4, -1e4, 1e4, -2850)) for g in L if abs(g.bounds[1] + 3166) < 3 and g.length > 5000]      # overlap with the polygon at the mouth
    c = shapely.get_coordinates(shapely.line_merge(shapely.unary_union(pick))); c = c if c[0, 1] > c[-1, 1] else c[::-1]; P, t = trace(h, c, 36., 8.5, 1.4)
    low = [g.intersection(shapely.box(-13000, 5000, -9450, 13000)) for g in L if abs(g.bounds[0] + 28233) < 3]; Q, _ = trace(h, shapely.get_coordinates(low[0]), 40., 10., 1.6); return P, Q, t

def trace(h, c, reach, half, top):
    """Cells within `half` m of the thalweg and less than `top` m above its running level -> polygons."""
    t = thalweg(h, c, reach)
    j, i = [v.astype(int) for v in np.round(ij(t[:, 0], t[:, 1]))]; lv = h[j, i]; lv = np.minimum.accumulate(lv[::-1])[::-1] if lv[0] < lv[-1] else np.minimum.accumulate(lv); lv = np.convolve(np.pad(lv, 12, 'edge'), np.ones(25) / 25, 'valid')      # never rises downstream
    N = h.shape[0]; from scipy import ndimage as ni
    seed = np.zeros((N, N), np.uint8); seed[j, i] = 1; lev = np.zeros((N, N), np.float32); lev[j, i] = lv; b = (slice(max(j.min() - 9, 0), j.max() + 10), slice(i.min() - 9, i.max() + 10)); d, ix = ni.distance_transform_edt(seed[b] == 0, return_indices=True); f = lev[b][ix[0], ix[1]]; s = 4
    up = lambda a: cv2.resize(a.astype(np.float32), None, fx=s, fy=s, interpolation=cv2.INTER_LINEAR)
    m = ((up(d) * 6 < half) & (up(h[b]) < up(f) + top)) | (up(d) * 6 < 5.0); m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); cs, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); out = []
    for q in cs:
        if len(q) < 60: continue
        q = q[:, 0].astype(np.float64); p = shapely.Polygon(np.c_[(b[1].start + (q[:, 0] + .5) / s) * 6 + ORG, (b[0].start + (q[:, 1] + .5) / s) * 6 + ORG]).buffer(1.2).simplify(.6)
        if p.area > 1500: out.append(p)
    print('  traced', len(t), 'cells', [round(p.area) for p in out], 'level', round(float(lv[0]), 1), round(float(lv[-1]), 1)); return out, t

def trim(h, g, top=2.2):
    """Cut the parts of a river polygon that climb the banks (map vs. lidar offset at the canyon walls)."""
    from water import raster
    N = h.shape[0]; s = 3; m = raster([g], N, 6., s, ORG); f = cv2.resize(m.astype(np.float32), (N, N), interpolation=cv2.INTER_AREA) > .34
    low = np.where(f, h, 1e5).astype(np.float32); low = -cv2.dilate(-low, np.ones((7, 7), np.uint8)); w = (low < 9e4).astype(np.float32); env = cv2.GaussianBlur(np.where(w > 0, low, 0), (0, 0), 5) / np.maximum(cv2.GaussianBlur(w, (0, 0), 5), 1e-6)
    up = lambda a: cv2.resize(a.astype(np.float32), None, fx=s, fy=s, interpolation=cv2.INTER_LINEAR)
    k = (m > 0) & (up(h) < up(env) + top); print('  river trimmed', round(1 - k.sum() / m.sum(), 3)); k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); cs, hi = cv2.findContours(k, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); out = []
    for q in cs:
        if len(q) < 60: continue
        q = q[:, 0].astype(np.float64); p = shapely.Polygon((q + .5) / s * 6 + ORG).buffer(1.2).simplify(.5)
        if p.area > 3000: out.append(p)
    return shapely.union_all(out)

def adjust(r, h, name, B):
    if name != 'near': return [b for b in B if b['kind'] != 'river']
    out = []
    for b in B:
        if b['kind'] == 'river':
            g = b['geom']; q = g.buffer(-4.).buffer(5.).intersection(g); g = shapely.union_all([p for p in shapely.get_parts(q) if p.area > 4000]); g = trim(h, g); out.append(dict(b, geom=g, full=g, name='Virgin River'))
        elif b['geom'].area > 2000:
            ci = shapely.maximum_inscribed_circle(b['geom'], 2.); p = shapely.Point(ci.coords[0]); j, i = [int(round(float(v))) for v in ij(p.x, p.y)]; q = max(int(ci.length / 6 * .6), 2)
            if np.ptp(h[max(j - q, 0):j + q + 1, max(i - q, 0):i + q + 1]) < 5: out.append(b)      # polygons lying on slopes are mapping errors or pools in slots
    P, Q, t = narrows(r, h); np.save(os.path.join(r.work, 'narrows.npy'), t)
    if P: g = shapely.union_all(P); out.append(dict(id='narrows', geom=g, full=g, name='Virgin River (The Narrows)', kind='river'))
    if Q: g = shapely.union_all(Q); out.append(dict(id='lower', geom=g, full=g, name='Virgin River', kind='river'))
    return out
