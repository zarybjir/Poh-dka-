"""Step 7: exact road/rail SDF from Overture centre lines (roads_sdf in metres, positive inside)."""
import shapely, numba as nb
from shapely.ops import substring
from common import *
PAD = 128
# widths are slightly generous: below ~6.6 m a line breaks into dashes on the 6 m grid
W = dict(motorway=22, trunk=10, primary=9, secondary=8.2, tertiary=7.4, unclassified=6.9, residential=6.9, living_street=6.8, service=6.6)
RAIL = dict(standard_gauge=6.8, narrow_gauge=6.6, funicular=6.6, light_rail=6.6)
PAVED = {'paved', 'asphalt', 'concrete', 'paving_stones'}

def cuts(x, key, flag):
    out = []
    for f in x.get(key) or []:
        if flag in (f.get('values') or []):
            b = f.get('between') or [0, 1]; out.append((b[0] or 0, b[1] if b[1] is not None else 1))
    return out

def keep_parts(g, bad):
    if not bad: return [g]
    pts = [0.0]; bad = sorted(bad); out = []; p = 0.0
    for a, b in bad:
        if a > p: out.append(substring(g, p, a, normalized=True))
        p = max(p, b)
    if p < 1: out.append(substring(g, p, 1, normalized=True))
    return [q for q in out if q.geom_type == 'LineString' and q.length > 1]

@nb.njit(cache=True)
def paint(d, seg, wid, org, step, reach):
    N = d.shape[0]
    for k in range(len(seg)):
        ax, az, bx, bz = seg[k]; hw = wid[k] / 2; R = reach + hw
        i0 = max(int((min(ax, bx) - R - org) / step), 0); i1 = min(int((max(ax, bx) + R - org) / step) + 1, N)
        j0 = max(int((min(az, bz) - R - org) / step), 0); j1 = min(int((max(az, bz) + R - org) / step) + 1, N)
        ux, uz = bx - ax, bz - az; L2 = ux * ux + uz * uz + 1e-9
        for j in range(j0, j1):
            pz = org + (j + .5) * step - az
            for i in range(i0, i1):
                px = org + (i + .5) * step - ax; t = (px * ux + pz * uz) / L2; t = min(max(t, 0.), 1.)
                q = hw - math.sqrt((px - t * ux) ** 2 + (pz - t * uz) ** 2)
                if q > d[j, i]: d[j, i] = q

def lines(r):
    """[(LineString, width, class, subtype, name)] on the surface: no tunnels; paved roads and railways."""
    out = []; water = [w['geom'] for w in ov_load(r, 'water') if w['geom'].geom_type in ('Polygon', 'MultiPolygon') and w['subtype'] not in ('human_made',) and w['geom'].area > 3000 and w['class'] != 'sea']
    tree = shapely.STRtree(water)
    for x in ov_load(r, 'segment'):
        g = x['geom']
        if x['subtype'] == 'road':
            c = x['class']; surf = [s.get('value') for s in (x.get('road_surface') or [])]
            if c in W:
                w = W[c]
                if c == 'service' and x.get('subclass') in ('driveway', 'parking_aisle', 'alley'): continue
                if c in ('service', 'unclassified') and surf and not any(s in PAVED for s in surf): continue
            elif c in ('track', 'path') and c == 'track' and surf and all(s in PAVED for s in surf): w = 6.6
            else: continue
            bad = cuts(x, 'road_flags', 'is_tunnel') + cuts(x, 'road_flags', 'is_covered'); br = cuts(x, 'road_flags', 'is_bridge')
        elif x['subtype'] == 'rail':
            if x['class'] not in RAIL: continue
            c, w = x['class'], RAIL[x['class']]; bad = cuts(x, 'rail_flags', 'is_tunnel') + cuts(x, 'rail_flags', 'is_covered') + cuts(x, 'rail_flags', 'is_disused') + cuts(x, 'rail_flags', 'is_abandoned'); br = cuts(x, 'rail_flags', 'is_bridge')
        else: continue
        for p in keep_parts(g, bad):
            if br:  # do not paint asphalt on the lake surface
                hit = tree.query(p, 'intersects')
                for k in hit: p = p.difference(water[k])
            for q in shapely.get_parts(p):
                if q.geom_type == 'LineString' and q.length > 0: out.append((q, w, c, x['subtype'], x['name']))
    return out

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS:
        r = Region(rid); N = NEAR_N + 2 * PAD; S = []; WW = []
        L = lines(r)
        for g, w, *_ in L:
            c = shapely.get_coordinates(g); S.append(np.c_[c[:-1], c[1:]]); WW.append(np.full(len(c) - 1, w))
        d = np.full((N, N), -200, np.float32); paint(d, np.concatenate(S), np.concatenate(WW).astype(float), -N * 3.0, 6.0, 60.0)
        r.save('road_sdf', d); from collections import Counter
        print(rid, len(L), Counter(q[2] for q in L), 'inside frac', float((d > 0).mean()), flush=True)
