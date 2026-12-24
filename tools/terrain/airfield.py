"""Step 12: search the flattest valley strip (900 x 40 m) with free approaches. -> airfield.json candidates"""
import cv2, shapely
from common import *
PAD = 128
def run(r, top=8, box=None):
    h = r.load('h_clean', 'r'); wat = r.load('w_sdf', 'r'); wc = r.load('wc_near', 'r'); road = r.load('road_sdf', 'r'); B = r.load('buildings')
    N = h.shape[0]; ij = lambda x, z: (np.clip(((z + 12288) / 6 + PAD).astype(int), 0, N - 1), np.clip(((x + 12288) / 6 + PAD).astype(int), 0, N - 1))
    occ = np.zeros((N, N), np.uint8); j, i = ij(B[:, 0], B[:, 1]); occ[j, i] = 1; occ = cv2.dilate(occ, np.ones((7, 7), np.uint8))
    hb = cv2.GaussianBlur(np.array(h), (0, 0), 8); gy, gx = np.gradient(hb, 6); sl = np.hypot(gx, gy)
    g = np.arange(-11400, 11401, 60.); X, Z = np.meshgrid(g, g); j, i = ij(X, Z); ok = (sl[j, i] < .07) & (np.array(wat)[j, i] < -30); C = np.c_[X[ok], Z[ok]]
    if box: C = C[(C[:, 0] > box[0]) & (C[:, 0] < box[2]) & (C[:, 1] > box[1]) & (C[:, 1] < box[3])]
    L = np.linspace(-450, 450, 31); res = []
    for deg in range(0, 180, 6):
        a = math.radians(deg); d = np.array([math.sin(a), -math.cos(a)]); p = np.array([-d[1], d[0]])
        S = np.stack([(l * d + w * p) for l in L for w in (-45, -20, 0, 20, 45)])
        x = C[:, None, 0] + S[None, :, 0]; z = C[:, None, 1] + S[None, :, 1]; j, i = ij(x, z)
        hh = h[j, i].reshape(len(C), 31, 5); m = hh.mean(2); s = ((m * L).sum(1) / (L ** 2).sum()); res_ = hh - m.mean(1)[:, None, None] - s[:, None, None] * L[None, :, None]
        rms = np.sqrt((res_ ** 2).mean((1, 2))); mx = np.abs(res_).max((1, 2))
        w = (wat[j, i] > -8).mean(1); f = (wc[j, i] == 10).mean(1); b = occ[j, i].mean(1); rd = (road[j, i] > -3).mean(1)
        # obstacle angle along the approach, best of the two ends (and penalise the other)
        E = []
        for sg in (1, -1):
            t = np.linspace(200, 4000, 24); ax = C[:, None, 0] + sg * d[0] * (450 + t); az = C[:, None, 1] + sg * d[1] * (450 + t); j, i = ij(ax, az)
            E.append(((hb[j, i] + 25 - m[:, [-1 if sg > 0 else 0]]) / t).max(1))
        e0, e1 = np.minimum(*E), np.maximum(*E)
        score = rms * 1.0 + mx * .25 + np.abs(s) * 120 + w * 60 + f * 4 + b * 60 + rd * 14 + np.maximum(e0 - .06, 0) * 60 + np.maximum(e1 - .12, 0) * 14
        for k in np.argsort(score)[:12]: res.append((float(score[k]), float(C[k, 0]), float(C[k, 1]), deg, float(m[k].mean()), float(s[k]), float(rms[k]), float(mx[k]), float(f[k]), float(b[k]), float(rd[k]), float(e0[k]), float(e1[k])))
    res.sort(); out = []
    for q in res:
        if all(math.hypot(q[1] - o[1], q[2] - o[2]) > (240 if box else 900) for o in out): out.append(q)
        if len(out) >= top: break
    return out
if __name__ == '__main__':
    box = [float(v) for v in sys.argv[2].split(',')] if len(sys.argv) > 2 and ',' in sys.argv[2] else None
    for rid in [sys.argv[1]] if box else sys.argv[1:] or REGIONS:
        r = Region(rid); print(rid)
        for q in run(r, box=box): lon, lat = r.to_ll(q[1], q[2]); print('  score %.2f x %.0f z %.0f hdg %d elev %.0f grad %.4f rms %.2f max %.1f forest %.2f bld %.2f road %.2f appr %.3f %.3f' % q, 'll %.4f,%.4f' % (lat, lon), flush=True)
