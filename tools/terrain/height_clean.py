"""Step 6: repair the source DEM (seams, spikes, artefact pits), flatten + carve water. -> h_clean, water arrays."""
import cv2, pickle
from common import *
import water
PAD = 128
SEAMS = {'geiranger': [(2427, 130)]}         # x at row 0 (padded raw px), drift over the full height
PITS = {'hallstatt': [(-1105, -5, 75)]}      # x, z, radius [m]: broken interpolation in the source

def repair(r, h):
    N = h.shape[0]
    for x0, dr in SEAMS.get(r.id, []):
        for y in range(N):
            c = int(round(x0 + dr * y / N)) + 1; a, b = c - 5, c + 5; t = np.linspace(0, 1, b - a + 1)[1:-1]; w = b - a
            m0, m1 = (h[y, a] - h[y, a - 3]) / 3 * w, (h[y, b + 3] - h[y, b]) / 3 * w      # cubic Hermite across the seam
            h[y, a + 1:b] = (2 * t**3 - 3 * t**2 + 1) * h[y, a] + (t**3 - 2 * t**2 + t) * m0 + (3 * t**2 - 2 * t**3) * h[y, b] + (t**3 - t**2) * m1
    for x, z, R in PITS.get(r.id, []):
        i, j = int((x + 12288) / 6 + PAD), int((z + 12288) / 6 + PAD); q = int(R / 6); w = 3 * q; s = h[j - w:j + w, i - w:i + w].copy()
        yy, xx = np.mgrid[-w:w, -w:w]; m = np.hypot(xx, yy) < q; f = s.copy(); f[m] = f[~m & (np.hypot(xx, yy) < q + 3)].mean()
        for _ in range(3000):
            f[m] = ((np.roll(f, 1, 0) + np.roll(f, -1, 0) + np.roll(f, 1, 1) + np.roll(f, -1, 1)) / 4)[m]
        h[j - w:j + w, i - w:i + w] = f
    # isolated spikes: far from the 5x5 median relative to the local relief
    med = cv2.medianBlur(h, 5); d = np.abs(h - med); loc = cv2.blur(d, (9, 9)); m = (d > 4) & (d > 4.5 * loc); print(' spikes', int(m.sum()))
    m = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; h[m] = med[m]
    return h

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS:
        r = Region(rid); h = r.load('raw_near').copy(); lidar = r.has('raw_near_lo')
        if lidar:      # 6 m block means of 1 m lidar: no filtering; hollows take the lower quantile so that slot canyon floors stay open
            lo = r.load('raw_near_lo'); q = cv2.GaussianBlur(h, (0, 0), 1.6) - h; k = np.clip((q - 1.) / 4, 0, 1); h += (lo - h) * k * k * (3 - 2 * k); del lo, q, k
        else: h = repair(r, h)
        # slight low-pass: removes the grid pattern left by the 10 m -> tile resampling of the source
        if not lidar: h = cv2.GaussianBlur(h, (0, 0), .75 if rid != 'geiranger' else 1.0)
        if rid == 'geiranger':     # lumpy interpolation blobs on the fjord walls: smooth them, detail.py rebuilds the relief
            q = cv2.GaussianBlur(h, (0, 0), 5); gy, gx = np.gradient(q, 6); k = np.clip((np.hypot(gx, gy) - .8) / .5, 0, 1); k = cv2.GaussianBlur(k, (0, 0), 4)
            h = h + (cv2.GaussianBlur(h, (0, 0), 4) - h) * k * .85
        w = water.run(r, 'near', h, NEAR_N, NEAR_SIZE, PAD, 700, 2)
        r.save('h_clean', w['h']); r.save('w_sdf', w['sdf']); r.save('w_level', w['level']); r.save('w_river', w['river'])
        f = r.load('raw_far'); wf = water.run(r, 'far', f, FAR_N, FAR_SIZE, 0, 40000, 3, {b['_id']: b['level'] for b in w['info']})
        r.save('far_clean', wf['h']); r.save('far_w_sdf', wf['sdf']); r.save('far_w_level', wf['level']); r.save('far_w_river', wf['river'])
        pickle.dump((w['info'], wf['info']), open(r.work + '/water_info.pkl', 'wb'))
        print(rid, 'bodies', len(w['info']), len(wf['info']))
        for b in sorted(w['info'], key=lambda b: -b['area'])[:24]: print('  ', b['name'], b['kind'], b['level'], b['area'], 'spread', b['_spread'], 'CUT' if b['_cut'] else '')
