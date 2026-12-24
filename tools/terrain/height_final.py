"""Step 13: road benches, airfield, near/far fusion, quantisation -> height.zst, far_height.zst, water_level.zst, far_water_level.zst"""
import cv2, zstandard, pickle
from scipy import ndimage
from common import *
from detail import smooth, blur
PAD = 128
def wzst(p, a): open(p, 'wb').write(zstandard.ZstdCompressor(level=19, threads=2).compress(np.ascontiguousarray(a).tobytes())); return os.path.getsize(p)

def run(r):
    h = r.load('h_detail').astype(np.float32); w = r.load('w_sdf'); L = r.load('w_level'); rd = r.load('road_sdf'); river = r.load('w_river'); N = h.shape[0]; wat = w > 0
    # roads: smoothed along the line, bench blended into the slope
    m = ((rd > -2.5) & ~wat).astype(np.float32); hr = blur(h * m, 2.6) / np.maximum(blur(m, 2.6), 1e-4)
    k = np.where(blur(m, 2.6) > .02, smooth(rd, -9, 0), 0) * ~wat; h = h + (hr - h) * k
    c = (np.arange(N) - PAD + .5) * 6 - 12288; X, Z = np.meshgrid(c, c); d = airfield_dist(r.id, X, Z, 25, 12)
    a = AIRFIELD[r.id]; strip = d < 1; elev = float(np.median(h[strip & ~wat]))
    near_w = np.clip(L[strip], None, 1e9).max() if (w[strip] > -400).any() else -1e9
    if near_w > -1e8 and near_w > elev - 30: elev = max(elev, float(near_w) + 1.5)
    f = 1 - smooth(d, 0, 150); h = np.where(wat, h, h + (elev - h) * f)
    do = np.maximum(-w, 0); h = np.where(~wat & (do < 40), np.maximum(h, L + np.minimum(do * .1, .4) - np.maximum(do - 7, 0) * .45), h)
    r.save('h_final', h.astype(np.float32)); a = dict(a, elevation=round(elev, 2))
    json.dump(a, open(r.work + '/airfield.json', 'w'))
    near = h[PAD:-PAD, PAD:-PAD]
    # far: exact block mean inside the near square, offset faded out over 2.5 km outside
    F = r.load('far_clean').astype(np.float32); fw = r.load('far_w_sdf') > 0; na = cv2.resize(near, (512, 512), interpolation=cv2.INTER_AREA); o = (FAR_N - 512) // 2; s = slice(o, o + 512)
    # the padded ring of the near DEM gives a true overlap outside the border as well
    big = cv2.resize(h, (N // 8, N // 8), interpolation=cv2.INTER_AREA); q = PAD // 8; D = big - F[o - q:o + 512 + q, o - q:o + 512 + q]
    D = cv2.GaussianBlur(D, (0, 0), 1.2); P = o - q; E = np.pad(D, P, 'edge')
    fc = axis(FAR_N, FAR_SIZE); FX, FZ = np.meshgrid(fc, fc); dd = np.maximum(np.maximum(np.abs(FX), np.abs(FZ)) - 12288 - PAD * 6, 0); g = 1 - smooth(dd, 0, 2500)
    E = np.where(dd > 0, cv2.GaussianBlur(E, (0, 0), 6), E); out = F + np.where(fw, 0, E * g)
    ring = (dd == 0); out[o - q:o + 512 + q, o - q:o + 512 + q] = big; out[s, s] = na
    # far water: carved >= 0.6 m, dry land next to it lifted above the surface, so that `far_height < level` is a reliable test
    fl = r.load('far_w_level').copy(); fs = r.load('far_w_sdf'); fl[s, s] = np.where(fw[s, s], fl[s, s], L[PAD:-PAD, PAD:-PAD][4::8, 4::8])
    out = np.where(fw, np.minimum(out, fl - .6), np.where(fs > -130, np.maximum(out, fl + .5), out)).astype(np.float32)
    blk = lambda a: a.reshape(FAR_N // 2, 2, FAR_N // 2, 2)
    wet = blk(fw).any((1, 3)); lv = np.where(wet, (blk(fl) * blk(fw)).sum((1, 3)) / np.maximum(blk(fw).sum((1, 3)), 1), 0); idx = ndimage.distance_transform_edt(~wet, return_indices=True); lv = lv[idx[1][0], idx[1][1]]
    low = blk(np.where(fw, 1e9, out)).min((1, 3)) < lv            # dry ground below the lake level (under dams)
    lv = np.where((idx[0] > 2.1) | (low & ~wet), -1e9, lv)
    lo, hi = math.floor(min(near.min(), out.min()) - 2), math.ceil(max(near.max(), out.max()) + 2); enc = lambda a: np.round((np.clip(a, lo, hi) - lo) / (hi - lo) * 65535).astype('<u2')
    r.save('far_final', out); wl = L[PAD:-PAD, PAD:-PAD]
    # file size: 4 codes (~15-20 cm) are enough on rough steep ground, full precision on gentle ground, water and the runway
    e = enc(near); gy, gx = np.gradient(blur(near, 1.5), 6); st = np.hypot(gx, gy); c4 = ((e.astype(np.int32) + 2) // 4 * 4).clip(0, 65532).astype('<u2'); c2 = ((e.astype(np.int32) + 1) // 2 * 2).clip(0, 65534).astype('<u2')
    ok = w[PAD:-PAD, PAD:-PAD] < -12; e = np.where((st > .45) & ok, c4, np.where((st > .15) & ok, c2, e)); eo = enc(out); eo = np.where(fs < -200, ((eo.astype(np.int32) + 4) // 8 * 8).clip(0, 65528), eo).astype('<u2')
    sz = dict(height=wzst(r.out + '/height.zst', e), far=wzst(r.out + '/far_height.zst', eo), wl=wzst(r.out + '/water_level.zst', enc(wl[2::4, 2::4])), fwl=wzst(r.out + '/far_water_level.zst', np.where(lv < -1e8, 0, np.maximum(enc(lv), 1)).astype('<u2')))
    json.dump(dict(h_min=lo, h_max=hi), open(r.work + '/hrange.json', 'w')); print(r.id, lo, hi, 'airfield', a, {k: round(v / 1e6, 2) for k, v in sz.items()}, flush=True)

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS: run(Region(rid))
