"""Swiss region, replaces height_raw / height_clean / detail: swisstopo 2 m terrain -> 6 m cells without blurring.
swiss_height.py <region> raw     2 m samples per cell -> (mean + median) / 2 = raw_near; terrain tiles outside = raw_far
swiss_height.py <region> clean   water flattening and carving -> h_clean, h_detail (no invented relief), water arrays"""
import cv2, pickle
from common import *
from swiss_fetch import Grid
import height_raw, water
PAD = 128; N = NEAR_N + 2 * PAD

def sampler(g, M, inter=cv2.INTER_LINEAR, sub=3, B=256):
    """yields (j, i, block [hh*sub, w*sub(,c)]) of the local grid at 6/sub metres, read from an LV95 mosaic."""
    org = -N * 3.0; st = 6.0 / sub
    for j in range(0, N, B):
        for i in range(0, N, B):
            hh, w = min(B, N - j), min(B, N - i); x = org + i * 6 + (np.arange(w * sub) + .5) * st; z = org + j * 6 + (np.arange(hh * sub) + .5) * st
            u, v = g.uv(np.array([x[0], x[-1], x[0], x[-1]]), np.array([z[0], z[0], z[-1], z[-1]])); f = np.linspace(0, 1, len(x)); q = np.linspace(0, 1, len(z))[:, None]      # affine to < 1 cm within 1.5 km
            bl = lambda c: (c[0] * (1 - f) + c[1] * f) * (1 - q) + (c[2] * (1 - f) + c[3] * f) * q
            U, V = bl(u), bl(v); u0, v0 = max(int(U.min()) - 4, 0), max(int(V.min()) - 4, 0); a = np.array(M[v0:int(V.max()) + 6, u0:int(U.max()) + 6])
            yield j, i, cv2.remap(a, (U - u0).astype(np.float32), (V - v0).astype(np.float32), inter, borderMode=cv2.BORDER_REPLICATE)

def cells(s, sub=3):
    h, w = s.shape[0] // sub, s.shape[1] // sub; return s.reshape(h, sub, w, sub).swapaxes(1, 2).reshape(h, w, sub * sub)

def raw(r):
    g = Grid(r); M = np.load(os.path.join(g.dir, 'dem.npy'), mmap_mode='r'); out = np.zeros((N, N), np.float32)
    for j, i, s in sampler(g, M): c = cells(s); out[j:j + c.shape[0], i:i + c.shape[1]] = (c.mean(2) + np.median(c, 2)) / 2
    bad = ~np.isfinite(out); print('voids', int(bad.sum()))
    if bad.any(): t = height_raw.resample(r, 14, NEAR_N, NEAR_SIZE, pad=PAD); out[bad] = t[bad]
    r.save('raw_near', out); f = height_raw.resample(r, 12, FAR_N, FAR_SIZE); r.save('raw_far', f); b = cv2.resize(out[PAD:-PAD, PAD:-PAD], (512, 512), interpolation=cv2.INTER_AREA); d = b - f[768:1280, 768:1280]
    print('near', out.min(), out.max(), 'far', f.min(), f.max(), 'near - far tiles: median %.2f p5 %.1f p95 %.1f' % (np.median(d), *np.percentile(d, [5, 95])), flush=True)

_bodies = water.bodies
def bodies(r, half, min_area):
    """Lakes joined in one multipolygon get their own levels; unnamed ponds mapped on a slope (relief over 6 m inside) are dropped."""
    import shapely; h = r.load('raw_near', 'r'); out = []
    for b in _bodies(r, half, min_area):
        P = [g for g in shapely.get_parts(b['geom']) if g.geom_type == 'Polygon']
        if b['kind'] == 'river' or len(P) < 2: P = [b['geom']]
        for k, g in enumerate(P):
            if g.area < min_area: continue
            x0, z0, x1, z1 = [(v + N * 3) / 6 for v in g.bounds]
            if b['kind'] != 'river' and not b['name'] and g.area < 2e4 and min(x0, z0) > 1 and max(x1, z1) < N - 2:
                c = shapely.points(*[v.ravel() for v in np.meshgrid(*[np.linspace(g.bounds[q], g.bounds[q + 2], 12) for q in (0, 1)])]); c = c[shapely.contains(g, c)]; v = [h[int((p.y + N * 3) / 6), int((p.x + N * 3) / 6)] for p in c]
                if len(v) > 3 and np.percentile(v, 90) - np.percentile(v, 10) > 6: print('  dropped pond', g.centroid); continue
            out.append(dict(b, id=b['id'] + (f'#{k}' if len(P) > 1 else ''), geom=g, full=g if len(P) > 1 else b['full']))
    return sorted(out, key=lambda b: -b['geom'].area)
water.bodies = bodies

def clean(r):
    h = r.load('raw_near'); w = water.run(r, 'near', h.copy(), NEAR_N, NEAR_SIZE, PAD, 700, 2)
    for k, q in dict(h_clean='h', h_detail='h', w_sdf='sdf', w_level='level', w_river='river').items(): r.save(k, w[q])
    wf = water.run(r, 'far', r.load('raw_far'), FAR_N, FAR_SIZE, 0, 40000, 3, {b['_id']: b['level'] for b in w['info']})
    for k, q in dict(far_clean='h', far_w_sdf='sdf', far_w_level='level', far_w_river='river').items(): r.save(k, wf[q])
    pickle.dump((w['info'], wf['info']), open(r.work + '/water_info.pkl', 'wb')); print('bodies', len(w['info']), len(wf['info']))
    d = w['h'] - h; land = w['sdf'] < -60; print('changed away from water: max', float(np.abs(d[land]).max()))
    for b in sorted(w['info'], key=lambda b: -b['area'])[:30]: print('  ', b['name'], b['kind'], b['level'], b['area'], 'at', b['center'], 'spread', b['_spread'], 'CUT' if b['_cut'] else '')

if __name__ == '__main__': dict(raw=raw, clean=clean)[sys.argv[2]](Region(sys.argv[1]))
