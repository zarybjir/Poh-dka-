"""Step 11: Overture footprints -> oriented rectangles (L/T/U shapes split) -> array [x,z,len,wid,rot,height,type]."""
import shapely, zlib
from shapely import affinity
from common import *
CHURCH = {'church', 'chapel', 'cathedral', 'monastery', 'religious', 'shrine', 'temple', 'wayside_shrine'}
BARN = {'barn', 'farm_auxiliary', 'shed', 'garage', 'garages', 'hut', 'agricultural', 'stable', 'cowshed', 'sty', 'greenhouse', 'carport', 'boathouse', 'outbuilding', 'roof', 'storage_tank', 'silo', 'service', 'transformer_tower', 'allotment_house'}
BIG = {'hotel', 'industrial', 'commercial', 'retail', 'warehouse', 'school', 'hospital', 'train_station', 'office', 'factory', 'manufacture', 'civic', 'public', 'government', 'supermarket', 'sports_hall', 'sports_centre', 'university', 'college', 'hangar', 'transportation', 'parking', 'fire_station', 'castle', 'museum', 'kindergarten', 'townhall', 'dormitory'}

def mbr(p):
    """-> (cx, cz, length, width, angle of the long side in x/z plane)"""
    c = np.asarray(shapely.minimum_rotated_rectangle(p).exterior.coords)[:4]; a, b = c[1] - c[0], c[2] - c[1]; la, lb = np.hypot(*a), np.hypot(*b)
    m = c.mean(0); return (m[0], m[1], la, lb, math.atan2(a[1], a[0])) if la >= lb else (m[0], m[1], lb, la, math.atan2(b[1], b[0]))

def split(p, depth=0):
    """Cut along the wall directions through a reflex corner when two rectangles fit clearly better than one."""
    x = mbr(p); A = x[2] * x[3]
    if depth > 2 or p.area / A > .80 or p.area < 70: return [p]
    q = affinity.rotate(p, -math.degrees(x[4]), origin=(x[0], x[1])); c = np.asarray(q.exterior.coords); x0, z0, x1, z1 = q.bounds; best = None
    for v in c:
        for ax in (0, 1):
            t = v[ax]
            a, b = ((shapely.box(x0 - 1, z0 - 1, t, z1 + 1), shapely.box(t, z0 - 1, x1 + 1, z1 + 1)) if ax == 0 else (shapely.box(x0 - 1, z0 - 1, x1 + 1, t), shapely.box(x0 - 1, t, x1 + 1, z1 + 1)))
            P = [g for s in (a, b) for g in shapely.get_parts(q.intersection(s)) if g.geom_type == 'Polygon' and g.area > 12]
            if len(P) < 2 or len(P) > 3: continue
            s = sum((lambda e: (e[2] - e[0]) * (e[3] - e[1]))(g.bounds) for g in P)
            if min(min(g.bounds[2] - g.bounds[0], g.bounds[3] - g.bounds[1]) for g in P) < 3: continue
            if best is None or s < best[0]: best = (s, P)
    if best is None or best[0] > .87 * A: return [p]
    return [g for P in best[1] for g in split(affinity.rotate(P, math.degrees(x[4]), origin=(x[0], x[1])), depth + 1)]

def run(r):
    out = []; names = []
    for b in ov_load(r, 'building'):
        g = b['geom']
        if not g.is_valid: g = shapely.make_valid(g)
        for p in shapely.get_parts(g):
            if p.geom_type != 'Polygon' or p.area < 25: continue
            c = p.centroid
            if abs(c.x) > 12280 or abs(c.y) > 12280: continue
            cl = b.get('class') or b.get('subtype') or ''; nm = (b.get('name') or '').lower(); A = p.area
            u = (zlib.crc32(str(b['id']).encode()) & 0xffff) / 65535.0
            if cl in CHURCH or any(k in nm for k in ('kirche', 'kapelle', 'kyrkje', 'kirke', 'dom ')): t = 3
            elif cl in BIG or 'hotel' in nm or 'gasthof' in nm: t = 2
            elif cl in BARN: t = 1
            elif A > 520: t = 2
            elif A < 55: t = 1
            elif cl in ('', 'None') and u < .12: t = 1
            else: t = 0
            H = b.get('height') or 0
            if not H and b.get('num_floors'): H = b['num_floors'] * 3.0 + 2.5
            if not H or H < 2.2: H = [6.5 + 3.5 * u, 3.0 + 3.6 * u * min(A / 90, 1.4) ** .5 + min(A, 200) * .008, 8 + 6 * u, 10 + 6 * u if A > 90 else 6 + 3 * u][t]
            if t in (0, 2) and A > 75: H = max(H, 5.6 + 2.6 * u)      # remotely sensed heights are low for alpine houses
            H = float(np.clip(H, 2.6, 45))
            for q in split(p):
                x, z, l, w, a = mbr(q); k = (q.area / max(l * w, 1)) ** .5; k = max(k, .85); l *= k; w *= k      # keep the footprint area
                if l * w < 25: continue
                # local +X is the long side; world direction = (cos rot, 0, -sin rot) = Godot's rotation about +Y
                out.append((x, z, l, w, (-a) % math.pi, H, t))
    return np.array(out, np.float32).reshape(-1, 7)

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS:
        r = Region(rid); a = run(r); r.save('buildings', a); print(rid, len(a), 'types', np.bincount(a[:, 6].astype(int)), 'len', np.percentile(a[:, 2], [5, 50, 95]).round(1), 'wid', np.percentile(a[:, 3], [5, 50, 95]).round(1), 'h', np.percentile(a[:, 5], [5, 50, 95]).round(1), flush=True)
