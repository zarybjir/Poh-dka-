"""Step 5: water bodies -> levels, vector-smooth SDF, flat surface map. Uses Overture polygons, levels from the DEM."""
import cv2, shapely, pickle
from scipy import ndimage as ni
from common import *
PAD = 128
SS = 2  # supersampling for the SDF
LEVELS = {}   # manual level overrides by name

def raster(geoms, n, step, ss=SS, x0=None):
    """Even-odd polygon fill into an n*ss square grid (sub-pixel exact vertices)."""
    m = np.zeros((n * ss, n * ss), np.uint8); org = x0 if x0 is not None else -n * step / 2; k = ss / step; F = 4
    for g in geoms:
        for p in shapely.get_parts(g) if g.geom_type != 'Polygon' else [g]:
            if p.geom_type != 'Polygon': continue
            rings = [np.asarray(q.coords)[:, :2] for q in [p.exterior, *p.interiors]]
            cv2.fillPoly(m, [np.round(((q - org) * k - .5) * (1 << F)).astype(np.int32) for q in rings], 1, cv2.LINE_8, F)
    return m

def sdf(mask, step, ss=SS):
    """Signed distance in metres (positive inside), averaged down to the grid."""
    a = cv2.distanceTransform(mask, cv2.DIST_L2, cv2.DIST_MASK_PRECISE); b = cv2.distanceTransform(1 - mask, cv2.DIST_L2, cv2.DIST_MASK_PRECISE)
    d = np.where(mask > 0, a - .5, .5 - b).astype(np.float32); del a, b
    if ss > 1:
        d = cv2.GaussianBlur(d, (0, 0), 1.2); d = cv2.resize(d, None, fx=1 / ss, fy=1 / ss, interpolation=cv2.INTER_AREA)
    return d * (step / ss)

def bodies(r, half, min_area):
    box = shapely.box(-half, -half, half, half); out = []
    for x in ov_load(r, 'water'):
        g = x['geom']
        if g.geom_type not in ('Polygon', 'MultiPolygon') or x['class'] in ('swimming_pool', 'wastewater', 'basin', 'sea') : continue
        if not g.intersects(box): continue
        if not g.is_valid: g = shapely.make_valid(g)
        c = g.intersection(box)
        if c.area < min_area: continue
        river = x['subtype'] in ('river', 'stream', 'canal')
        if river:
            w = 2 * c.area / max(c.length, 1)
            if w < 14: continue
        out.append(dict(id=x['id'], geom=c, full=g, name=x['name'], kind='sea' if x['class'] == 'ocean' else 'river' if river else x['subtype']))
    return sorted(out, key=lambda b: -b['geom'].area)

def level_of(h, m, kind):
    """Water surface height inside a mask: DEM is normally already flat there."""
    if kind == 'sea': return 0.0
    v = h[m]; q = np.percentile(v, [2, 10, 25, 50, 75, 90])
    # densest 0.6 m bin of the lower half = the flat surface
    lo = v[v <= q[3] + .3]; k = np.floor((lo - lo.min()) / .3).astype(int); c = np.bincount(k); c2 = np.convolve(c, [1, 1], 'same'); i = c2.argmax()
    mode = float(np.median(lo[np.abs(k - i) <= 1])); return mode if c2[i] > .15 * len(lo) else float(q[1])

def run(r, name, h, n, size, pad, min_area, ss, known={}):
    """h: DEM (n+2pad)². Returns dict with sdf, level map, per-body info; h modified: flattened + carved."""
    step = size / n; N = n + 2 * pad; org = -N * step / 2; B = bodies(r, N * step / 2, min_area)
    if r.id == 'zion': import zion_water; B = zion_water.adjust(r, h, name, B)
    still = np.zeros((N * ss, N * ss), np.uint8); info = []; lev = np.full((N, N), np.nan, np.float32)
    raw = h.copy(); cuts = []
    for b in B:
        if b['kind'] == 'river': continue
        x0, z0, x1, z1 = b['geom'].bounds
        i0, j0 = max(int((x0 - org) / step) - 3, 0), max(int((z0 - org) / step) - 3, 0); i1, j1 = min(int((x1 - org) / step) + 4, N), min(int((z1 - org) / step) + 4, N)
        q = 250 / step       # meltwater ponds of the vanished ice next to a dug-out lake: their DEM level is meaningless
        if not b['name'] and b['geom'].area < 2e4 and any(c[0][0].start - q < j1 and c[0][0].stop + q > j0 and c[0][1].start - q < i1 and c[0][1].stop + q > i0 for c in cuts): continue
        s = max(i1 - i0, j1 - j0); g = shapely.transform(b['geom'], lambda c: c - [org + i0 * step, org + j0 * step])
        m = raster([g], s, step, ss, 0)[:(j1 - j0) * ss, :(i1 - i0) * ss]
        ms = cv2.resize(m.astype(np.float32), (i1 - i0, j1 - j0), interpolation=cv2.INTER_AREA)
        hh = raw[j0:j1, i0:i1]; mm = ms > .5
        if mm.sum() < 4: continue
        L = level_of(hh, mm, b['kind'])
        sp = np.percentile(hh[mm], 90) - np.percentile(hh[mm], 10)
        if b['kind'] != 'sea' and sp > 2.5:      # lidar flown with a drawn-down lake: take the level from the shoreline instead
            rim = (cv2.dilate(mm.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0) & ~mm; Ls = float(np.percentile(hh[rim], 25))
            if Ls > L and (hh[mm] > Ls + 25).mean() < .08: L = Ls
        L = known.get(b['id'], LEVELS.get(b['name'], L))
        # young proglacial lakes: the DEM still shows the glacier tongue. Dig them out and lay a moraine slope around;
        # give up on the part that lies implausibly high above the lake.
        tall = hh > L + 110
        if b['kind'] != 'sea' and (tall & mm).any():
            keep = ~cv2.resize(cv2.GaussianBlur(tall.astype(np.float32), (0, 0), 2), None, fx=ss, fy=ss).__gt__(.5); m = m * keep.astype(np.uint8)
            ms = cv2.resize(m.astype(np.float32), (i1 - i0, j1 - j0), interpolation=cv2.INTER_AREA); mm = ms > .5
        if b['kind'] != 'sea' and mm.any() and (hh[mm] > L + 8).mean() > .05: b['cut'] = True; cuts.append(((slice(j0, j1), slice(i0, i1)), mm, L))
        still[j0 * ss:j1 * ss, i0 * ss:i1 * ss] |= m
        lev[j0:j1, i0:i1][ms > 0] = L
        c = b['full'].representative_point()
        info.append(dict(_id=b['id'], name=b['name'], kind=b['kind'], level=round(L, 2), area=round(float(b['geom'].area)), bbox=[round(v, 1) for v in (x0, z0, x1, z1)], center=[round(c.x, 1), round(c.y, 1)],
                         _spread=round(float(np.percentile(hh[mm], 90) - np.percentile(hh[mm], 10)), 2) if mm.any() else 0, _cut=b.get('cut', False)))
    # wide rivers: sloping surface = smoothed low envelope of the DEM along the channel
    rm = raster([b['geom'] for b in B if b['kind'] == 'river'], N, step, ss, org) & (1 - still)
    if rm.any():
        f = cv2.resize(rm.astype(np.float32), (N, N), interpolation=cv2.INTER_AREA); core = (f > .5) & np.isnan(lev)
        low = -cv2.dilate(-np.where(core, raw, 1e5).astype(np.float32), np.ones((3, 3), np.uint8)); w = (core & (low < 1e4)).astype(np.float32); sg = 60 / step
        a = cv2.GaussianBlur(np.where(w > 0, low, 0), (0, 0), sg); q = cv2.GaussianBlur(w, (0, 0), sg)
        surf = a / np.maximum(q, 1e-6); lev = np.where((f > 0) & np.isnan(lev) & (q > 1e-4), surf, lev)
    al = still | rm
    d_all = sdf(al, step, ss)
    wat = d_all > 0
    # nearest level, everywhere
    bad = np.isnan(lev); idx = ni.distance_transform_edt(bad, return_distances=False, return_indices=True); L = lev[idx[0], idx[1]]
    d_out = np.maximum(-d_all, 0)
    L = np.where(bad, L, lev)
    # carve: beds up to 25 m deep by distance to shore, wide rivers up to 1.8 m
    is_r = cv2.resize(rm.astype(np.float32), (N, N), interpolation=cv2.INTER_AREA) > .3
    dep = np.where(is_r, 1.8 * (1 - np.exp(-np.maximum(d_all, 0) / 6)), 25 * (1 - np.exp(-np.maximum(d_all, 0) / 70)))
    # banks: a low berm keeps the ground above the surface at the line, then falls away outward (no raised rings)
    land = np.maximum(h, np.where(d_out < 60, L + np.minimum(d_out * .1, .4) - np.maximum(d_out - 7, 0) * .45, -1e4))
    deep = np.clip(d_all / 40, 0, 1); dep = dep + (cv2.GaussianBlur(dep.astype(np.float32), (0, 0), 1.5) - dep) * deep
    if cuts:
        gy, gx = np.gradient(cv2.GaussianBlur(raw, (0, 0), 24 / step), step); st = lambda q: q * q * (3 - 2 * q); slope = np.hypot(gx, gy)
        rng = np.random.default_rng(3); rough = sum(cv2.GaussianBlur(rng.standard_normal((N, N), dtype=np.float32), (0, 0), k) * k * 3.5 * q for k, q in ((2, .5), (5, 1.2), (14, 3.)))
        for (sj, si), mm, Lb in cuts:
            q = int(420 / step); J, I = slice(max(sj.start - q, 0), min(sj.stop + q, N)), slice(max(si.start - q, 0), min(si.stop + q, N)); c = np.zeros((J.stop - J.start, I.stop - I.start), bool); c[sj.start - J.start:sj.stop - J.start, si.start - I.start:si.stop - I.start] = mm
            dc = ni.distance_transform_edt(~c) * step; cap = cv2.GaussianBlur((Lb + .5 + .36 * np.maximum(dc - step, 0)).astype(np.float32), (0, 0), 15 / step) + rough[J, I] * np.clip(dc / 60, 0, 1)
            ice = (1 - st(np.clip((slope[J, I] - .42) / .25, 0, 1))) * (1 - st(np.clip((dc - 160) / 240, 0, 1)))      # rock walls stay
            x = np.clip((land[J, I] - cap) / 8 + .5, 0, 1) * ice; land[J, I] = land[J, I] * (1 - x) + cap * x
        land = np.maximum(land, np.where(d_out < 60, L + np.minimum(d_out * .1, .4) - np.maximum(d_out - 7, 0) * .45, -1e4))
    out = np.where(wat, L - dep, land).astype(np.float32)
    return dict(h=out, sdf=d_all, level=L.astype(np.float32), info=info, river=is_r, dist=d_out)
