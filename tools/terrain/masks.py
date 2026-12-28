"""Step 14: forest / glacier / water SDF / road SDF -> masks.png (near) and far_masks.png."""
import cv2, shapely
from common import *
from detail import smooth, blur, noise
from water import raster
PAD = 128

def forest(r, near, c, snow):
    wc = r.load('wc_near')[PAD:-PAD, PAD:-PAD] if near else r.load('wc_far'); n = wc.shape[0]; s = 1.0 if near else .5
    t = blur((wc == 10).astype(np.float32), 1.35 * s); vis = c[1] + c[2] * .7; nd = (c[3] - c[2]) / (c[3] + c[2] + 1e-3)
    sub = (slice(None, None, 5),) * 2; core = blur((wc == 10).astype(np.float32), 4 * s); op = blur((wc == 30).astype(np.float32), 4 * s)
    F = np.median(vis[sub][core[sub] > .98]); G = np.median(vis[sub][op[sub] > .95]) if (op[sub] > .95).sum() > 500 else F * 1.8
    dark = np.clip((G - vis) / (G - F), -1, 1.6)                    # 1 = as dark as closed forest, 0 = meadow
    veg = smooth(nd, *((.20, .40) if r.id == 'yosemite' else (.35, .55)))      # dry Sierra conifers: weaker red edge
    sc = t + .55 * (np.clip(dark, -.3, 1.15) - .55) * smooth(t, .02, .35)      # land cover decides roughly, the 10 m image draws the edge
    e = smooth(sc, .38, .62) * veg * (1 - np.clip(snow * 2, 0, 1))
    if near: e = np.where(cv2.dilate((wc == 10).astype(np.uint8), np.ones((7, 7), np.uint8)) > 0, e, 0)
    dens = np.clip(.80 + .35 * np.clip(dark - .6, -.6, .5), .35, 1)       # thin near the tree line, dense in dark stands
    print('  forest vis', round(float(F), 4), 'meadow', round(float(G), 4), 'cover', round(float(e.mean()), 3)); return e * dens

def glacier(r, near, snow, c):
    n, size, pad = (NEAR_N, NEAR_SIZE, 0) if near else (FAR_N, FAR_SIZE, 0); step = size / n
    g = [x['geom'] for x in ov_load(r, 'land') if x['class'] == 'glacier' and x['geom'].geom_type in ('Polygon', 'MultiPolygon')]
    g = [q if q.is_valid else shapely.make_valid(q) for q in g]; pol = cv2.resize(raster(g, n, step, 2).astype(np.float32), (n, n), interpolation=cv2.INTER_AREA) if g else np.zeros((n, n), np.float32)
    vis = c[:3].mean(0); s = smooth(blur(snow, .8), .45, .85) * smooth(vis, .14, .3)
    # permanent snow without a mapped glacier: keep patches larger than ~1 ha only
    b = (s > .5).astype(np.uint8); k, lab, st, _ = cv2.connectedComponentsWithStats(b, connectivity=8); ok = (st[:, cv2.CC_STAT_AREA] * step * step > 10000).astype(np.float32); ok[0] = 0
    s = s * np.maximum(blur(cv2.dilate(ok[lab], np.ones((3, 3), np.uint8)), 1), 0)
    dirty = pol * smooth(vis, .10, .22) * smooth(snow, .05, .35)        # bare / dirty ice inside mapped glaciers
    return np.clip(np.maximum(s, dirty * .85), 0, 1)

def run(r):
    w = r.load('w_sdf')[PAD:-PAD, PAD:-PAD]; rd = r.load('road_sdf')[PAD:-PAD, PAD:-PAD]; c = r.load('c_near', 'r'); sn = r.load('c_near_snow'); B = r.load('buildings')
    ax = axis(NEAR_N, NEAR_SIZE); X, Z = np.meshgrid(ax, ax)
    f = forest(r, True, np.array(c), sn); g = glacier(r, True, sn, np.array(c)); f *= smooth(-w, 3, 12) * smooth(-rd, 2, 7) * (1 - np.clip(g * 1.5, 0, 1))
    if r.id == 'zion':      # pinyon-juniper on ledges, nothing on the walls
        gy, gx = np.gradient(blur(r.load('h_final')[PAD:-PAD, PAD:-PAD], .8), 6); f *= 1 - smooth(np.hypot(gx, gy), .70, 1.0); g[:] = 0
    if r.id in ('yosemite', 'fitzroy'):      # no trees on the walls; no permanent snow left in the Yosemite square
        gy, gx = np.gradient(blur(r.load('h_final')[PAD:-PAD, PAD:-PAD], .8), 6); q = np.hypot(gx, gy); f *= 1 - smooth(q, 1.0, 1.4)
        if r.id == 'yosemite': g[:] = 0
        else:      # rebuilt towers: bare granite, snow stays only on ledges
            g *= 1 - smooth(q, 1.5, 2.3) * .95
    occ = np.ones((NEAR_N, NEAR_N), np.uint8)
    for b in B:
        t = b[4]; u = np.array([math.cos(t), -math.sin(t)]); v = np.array([u[1], -u[0]]); p = np.array([[b[0], b[1]] + sx * u * (b[2] / 2 + 4) + sz * v * (b[3] / 2 + 4) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        cv2.fillConvexPoly(occ, np.round(((p + 12288) / 6 - .5) * 16).astype(np.int32), 0, cv2.LINE_8, 4)
    f *= blur(occ.astype(np.float32), .7); ad = airfield_dist(r.id, X, Z, 60, 45); f *= smooth(ad, 0, 40)
    far = np.zeros((FAR_N, FAR_N, 4), np.uint8); fc = np.array(r.load('c_far', 'r')); fs = r.load('c_far_snow'); fw = r.load('far_w_sdf')
    ff = forest(r, False, fc, fs) * smooth(-fw, 0, 40); fg = glacier(r, False, fs, fc)
    o = (FAR_N - 512) // 2; q = slice(o, o + 512); ff[q, q] = cv2.resize(f, (512, 512), interpolation=cv2.INTER_AREA); fg[q, q] = cv2.resize(g, (512, 512), interpolation=cv2.INTER_AREA)
    enc = lambda s, R: np.clip(np.round((s / (2 * R) + .5) * 255), 0, 255).astype(np.uint8); u8 = lambda a: np.clip(np.round(a * 255), 0, 255).astype(np.uint8)
    # OpenCV order BGRA; R forest, G glacier, B water, A roads
    cv2.imwrite(r.out + '/masks.png', np.dstack([enc(w, 48), u8(np.round(g * 32) / 32), u8(np.round(f * 24) / 24), enc(rd, 24)]), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    cv2.imwrite(r.out + '/far_masks.png', np.dstack([enc(fw, 384), u8(np.round(fg * 24) / 24), u8(np.round(ff * 20) / 20)]), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    r.save('m_forest', f); r.save('m_glacier', g); r.save('far_forest', ff); r.save('far_glacier', fg)
    print(r.id, 'masks', round(os.path.getsize(r.out + '/masks.png') / 1e6, 1), round(os.path.getsize(r.out + '/far_masks.png') / 1e6, 1), 'forest', f.mean().round(3), 'glacier', g.mean().round(4), flush=True)

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS: run(Region(rid))
