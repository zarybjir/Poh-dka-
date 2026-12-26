"""Mesta, krok 1: vyskova mapa, voda a masky z Overture a verejnych vyskovych dat.
Zapise height.zst, far_height.zst, water_level.zst, far_water_level.zst; mezivysledky do WORK."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'terrain'))
import cv2, shapely, zstandard, scipy.ndimage as ni
from common import *

def fill(polys, n, size, ss=1, val=1):
    """Plochy do rastru n*ss; subpixelove hrany."""
    N = n * ss; st = size / N; out = np.zeros((N, N), np.uint8); SH = 6
    for g in polys:
        for p in shapely.get_parts(g):
            if p.geom_type != 'Polygon' or p.is_empty: continue
            q = lambda c: np.round(((np.asarray(c)[:, :2] + size / 2) / st - .5) * (1 << SH)).astype(np.int32)
            b = p.bounds
            if b[2] < -size / 2 or b[0] > size / 2 or b[3] < -size / 2 or b[1] > size / 2: continue
            cv2.fillPoly(out, [q(p.exterior.coords)] + [q(i.coords) for i in p.interiors], val, cv2.LINE_8, SH)
    return out

def sdf(m, st):
    return cv2.distanceTransform(m, cv2.DIST_L2, 5) * st - cv2.distanceTransform(1 - m, cv2.DIST_L2, 5) * st

def clip(R, half):
    b = shapely.box(-half, -half, half, half); shapely.prepare(b); o = []
    for x in R:
        g = x['geom']
        if g.geom_type in ('Polygon', 'MultiPolygon') and b.intersects(g): o.append((x, shapely.intersection(shapely.make_valid(g), b)))
    return o
SEA = ('ocean',)
def water_polys(r, half):
    """(more a zalivy v urovni 0, vnitrozemske vody)"""
    sea, inl = [], []
    for x, g in clip(ov_load(r, 'water'), half):
        s, c = x['subtype'], x['class']
        if c in ('cape', 'shoal', 'swimming_pool', 'wastewater', 'reflecting_pool', 'fairway', 'basin'): continue
        if s == 'ocean' or c in ('bay', 'strait', 'river', 'canal', 'dock', 'tidal_channel') : sea.append(g)
        elif g.area > 250: inl.append(g)
    return sea, inl

if __name__ == '__main__':
    for rid in sys.argv[1:] or CITY:
        r = Region(rid); t = time.time(); P = 128
        raw = r.load('raw_near')[P:-P, P:-P].copy(); far = r.load('raw_far').copy()
        for a in (raw, far):
            bad = (a < -40) | (a > 2500); a[cv2.dilate(bad.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0] = 0
        if rid == 'dubaj':   # radarova data obsahuji domy: zem je dolni obalka
            lo = cv2.resize(ni.percentile_filter(cv2.resize(raw, (1024, 1024), interpolation=cv2.INTER_AREA), 20, size=15), (NEAR_N, NEAR_N), interpolation=cv2.INTER_CUBIC); raw = cv2.GaussianBlur(np.maximum(lo, 0), (0, 0), 25)
            lf = ni.percentile_filter(far, 25, size=7); far = cv2.GaussianBlur(lf.astype(np.float32), (0, 0), 2)
        else: raw = cv2.GaussianBlur(raw, (0, 0), 1.0)
        sea, inl = water_polys(r, 12700)
        m = fill(sea, NEAR_N, NEAR_SIZE, 4); mi = fill(inl, NEAR_N, NEAR_SIZE, 4); mi[m > 0] = 0
        lab, k = ni.label(cv2.resize(mi, (NEAR_N, NEAR_N), interpolation=cv2.INTER_AREA) > 0)
        lev = np.zeros((NEAR_N, NEAR_N), np.float32)
        if k:
            L = ni.percentile(raw, lab, range(1, k + 1), 20) if False else np.array([np.percentile(raw[s][lab[s] == i + 1], 20) for i, s in enumerate(ni.find_objects(lab))])
            print(rid, 'vnitrozemske', k, 'nejvyssi', np.round(np.sort(L)[-6:], 1)); L = np.where(L < 1.2, 0, L)
            idx = ni.distance_transform_edt(lab == 0, return_distances=False, return_indices=True); near = L[lab[idx[0], idx[1]] - 1]
            di = cv2.resize(cv2.distanceTransform(1 - mi, cv2.DIST_L2, 5) * 1.5, (NEAR_N, NEAR_N), interpolation=cv2.INTER_AREA); ds = cv2.resize(cv2.distanceTransform(1 - m, cv2.DIST_L2, 5) * 1.5, (NEAR_N, NEAR_N), interpolation=cv2.INTER_AREA)
            lev = np.where(di < ds, near, 0).astype(np.float32)
        S = sdf(np.maximum(m, mi), 1.5); S = cv2.resize(S, (NEAR_N, NEAR_N), interpolation=cv2.INTER_AREA).astype(np.float32); r.save('water_sdf', S)
        np.save(r.work + '/water15.npy', np.maximum(m, mi))
        dep = 14 * (1 - np.exp(-np.maximum(S, 0) / 45)) + .8
        d = np.maximum(-S, 0); land = np.maximum(np.maximum(raw, 1.8), np.where(d < 45, lev + 1.4 - np.maximum(d - 10, 0) * .5, -1e4))
        if rid == 'dubaj': land = np.maximum(land, 1.8 + np.minimum(d * .01, 1.2))
        h = np.where(S > 0, lev - dep, land).astype(np.float32); r.save('h_near', h); r.save('w_near', lev)
        sf, _ = water_polys(r, FAR_SIZE / 2 + 200); mf = fill(sf, FAR_N, FAR_SIZE, 4); Sf = cv2.resize(sdf(mf, 12.), (FAR_N, FAR_N), interpolation=cv2.INTER_AREA)
        hf = np.where(Sf > 0, -np.minimum(Sf * .1, 12) - 2, np.maximum(far, 1.8)).astype(np.float32)
        n0 = int((FAR_SIZE - NEAR_SIZE) / 2 / 48); q = cv2.resize(h, (512, 512), interpolation=cv2.INTER_AREA); hf[n0:n0 + 512, n0:n0 + 512] = q; Sf[n0:n0 + 512, n0:n0 + 512] = cv2.resize(S, (512, 512), interpolation=cv2.INTER_AREA)
        r.save('h_far', hf); r.save('water_sdf_far', Sf)
        lo, hi = -20., 980.      # stejne kodovani jako vysky budov
        json.dump([lo, hi], open(r.work + '/range.json', 'w'))
        enc = lambda a: np.clip(np.round((a - lo) / (hi - lo) * 65535), 0, 65535).astype('<u2')
        z = lambda f, a: open(os.path.join(r.out, f), 'wb').write(zstandard.ZstdCompressor(level=19).compress(a.tobytes()))
        z('height.zst', enc(h)); z('far_height.zst', enc(hf)); z('water_level.zst', enc(cv2.resize(lev, (1024, 1024), interpolation=cv2.INTER_NEAREST)))
        fw = np.where(cv2.resize(Sf, (1024, 1024), interpolation=cv2.INTER_AREA) > -20, 0.0, -1e9)
        z('far_water_level.zst', np.where(fw < -1e8, 0, enc(np.maximum(fw, lo))).astype('<u2'))
        g = lambda a: cv2.resize(np.clip(a / max(np.percentile(a, 99.5), 1) * 255, 0, 255).astype(np.uint8), (900, 900), interpolation=cv2.INTER_AREA)
        cv2.imwrite(f'{WORK}/../out/ter_{rid}.png', np.hstack([g(np.maximum(h, 0)), g(np.maximum(hf, 0)), cv2.resize(((S > 0) * 200).astype(np.uint8), (900, 900), interpolation=cv2.INTER_AREA)]))
        print(rid, 'rozsah', lo, hi, 'voda', float((S > 0).mean()), round(time.time() - t), 's', flush=True)
