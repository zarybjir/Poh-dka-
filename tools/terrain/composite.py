"""Step 10: topographic correction (empirical illumination curves per cover class + cast shadows) and robust multi-date composite."""
import cv2, pickle, numba as nb
from common import *

@nb.njit(parallel=True, cache=True)
def sun_vis(h, step, ux, uz, tanel):
    """Soft visibility of the sun: marches along the azimuth (ux,uz towards the sun)."""
    N, M = h.shape; out = np.ones((N, M), np.float32); hm = h.max()
    for j in nb.prange(N):
        for i in range(M):
            t = 2.0 * step; v = 1.0; h0 = h[j, i] + 1.0
            while t < 9000:
                x, z = i + ux * t / step, j + uz * t / step
                if x < 0 or z < 0 or x >= M - 1 or z >= N - 1: break
                ray = h0 + t * tanel
                if ray > hm: break
                a, b = int(x), int(z); fx, fz = x - a, z - b
                q = (h[b, a] * (1 - fx) + h[b, a + 1] * fx) * (1 - fz) + (h[b + 1, a] * (1 - fx) + h[b + 1, a + 1] * fx) * fz
                k = .5 + (ray - q) / (t * .02 + 6)
                if k < v:
                    v = k
                    if v <= 0: v = 0.0; break
                t += max(step, t * .035)
            out[j, i] = v
    return out

def illum(h, step, az, el):
    """Direct illumination = visibility * cos(incidence)."""
    a, e = math.radians(az), math.radians(el); gy, gx = np.gradient(h, step)
    ci = np.clip((-gx * math.sin(a) * math.cos(e) + gy * math.cos(a) * math.cos(e) + math.sin(e)) / np.sqrt(gx * gx + gy * gy + 1), 0, 1)
    hs = cv2.resize(h, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA) if h.shape[0] > 2100 else h
    v = sun_vis(hs, step * h.shape[0] / hs.shape[0], math.sin(a), -math.cos(a), math.tan(e))
    if hs is not h: v = cv2.resize(v, h.shape[::-1], interpolation=cv2.INTER_LINEAR)
    return (ci * cv2.GaussianBlur(v, (0, 0), 1.0)).astype(np.float32)

GROUP = np.zeros(256, np.uint8); GROUP[[10, 95]] = 1; GROUP[[20, 30, 40, 90, 100]] = 2; GROUP[[50, 60]] = 3; GROUP[70] = 4    # 0 water/other
EB = np.linspace(0, 1, 26)

def curves(refl, e, g, ok, el, hue=False):
    """Median reflectance per illumination bin for each group & band -> multiplicative correction curves normalised to flat ground."""
    out = np.ones((5, 5, len(EB)), np.float32); ref = math.sin(math.radians(el))
    for k in (1, 2, 3, 4):
        m = ok & (g == k)
        if m.sum() < 3000: continue
        E = e[m]; ib = np.clip((E * 25 + .5).astype(int), 0, 25)
        for b in range(5):
            R = refl[b][m]; med = np.full(26, np.nan); cnt = np.bincount(ib, minlength=26)
            o = np.argsort(ib, kind='stable'); s = np.r_[0, np.cumsum(cnt)]
            for q in range(26):
                if cnt[q] > 60: med[q] = np.median(R[o[s[q]:s[q + 1]]])
            v = ~np.isnan(med)
            if v.sum() < 4: continue
            med = np.interp(EB, EB[v], med[v]); med = np.convolve(np.pad(med, 1, 'edge'), [.25, .5, .25], 'valid')
            med = np.convolve(np.pad(med, 1, 'edge'), [.25, .5, .25], 'valid')      # not forced monotonic: sen2cor over-corrects steep slopes
            out[k, b] = np.clip(np.interp(ref, EB, med) / med, .6, 6)
        if hue: out[k] = np.exp(np.log(out[k, :3]).mean(0))      # red walls below cream tops: brightness only, a per-band fit would bleach the walls
    return out

@nb.njit(parallel=True, cache=True)
def apply_curves(a, e, soft, c, gain, out):
    B, n, m = a.shape
    for j in nb.prange(n):
        for i in range(m):
            t = e[j, i] * 25; i0 = min(int(t), 24); f = t - i0
            for b in range(B):
                g = 0.0
                for q in range(5):
                    w = soft[q, j, i]
                    if w > 0: g += w * (c[q, b, i0] * (1 - f) + c[q, b, i0 + 1] * f) * gain[q, b]
                out[b, j, i] = a[b, j, i] * g

@nb.njit(parallel=True, cache=True)
def merge(R, W, SN):
    """R [K,5,n,m] corrected reflectance, W weights, SN snow flags -> robust mean, snow frequency, best illumination."""
    K, B, N, M = R.shape; out = np.zeros((B, N, M), np.float32); sf = np.zeros((N, M), np.float32); q = np.zeros((N, M), np.float32)
    for j in nb.prange(N):
        L = np.zeros(K); w = np.zeros(K)
        for i in range(M):
            tw = 0.0; ts = 0.0; mx = 0.0
            for k in range(K):
                w[k] = W[k, j, i]; tw += w[k]; ts += w[k] * SN[k, j, i]; mx = max(mx, w[k])
            q[j, i] = mx
            if tw <= 0: continue
            f = ts / tw; sf[j, i] = f; keep = 1 if f > .7 else 0
            for k in range(K):
                if SN[k, j, i] != keep: w[k] *= .02
                L[k] = R[k, 0, j, i] + R[k, 1, j, i] + R[k, 2, j, i]
            o = np.argsort(L); tw = w.sum(); c = 0.0; m = L[o[0]]
            for k in o:
                c += w[k]
                if c >= tw * (.45): m = L[k]; break
            tw = 0.0
            for k in range(K):
                w[k] *= math.exp(-((L[k] - m) / (.18 * m + .01)) ** 2); tw += w[k]
            if tw > 0:
                for b in range(B):
                    a = 0.0
                    for k in range(K): a += w[k] * R[k, b, j, i]
                    out[b, j, i] = a / tw
    return out, sf, q

def run(r, near):
    S = r.load('s2_near' if near else 's2_far', 'r'); info = pickle.load(open(r.work + '/s2_info.pkl', 'rb'))['near' if near else 'far']
    K, _, N, _ = S.shape; step = (NEAR_SIZE if near else FAR_SIZE) / N
    h = r.load('h_clean')[128:-128, 128:-128] if near else r.load('far_clean')
    h = np.ascontiguousarray(cv2.GaussianBlur(h, (0, 0), 1.3 if near else .6)); wc = r.load('wc_near')[128:-128, 128:-128] if near else r.load('wc_far'); g = GROUP[wc]
    sub = (slice(None, None, 3), slice(None, None, 3)); E = []; CU = []; med = np.full((K, 5, 5), np.nan)
    for k in range(K):
        x = info[k][0]; e = illum(h, step, x['az'], x['el']); p = os.path.join(r.work, f'_e{k}.npy'); np.save(p, e)
        scl = S[k, 5][sub]; refl = S[k, :5][(slice(None),) + sub].astype(np.float32) / 4e4; ndsi = (refl[1] - refl[4]) / (refl[1] + refl[4] + 1e-4)
        sn = (ndsi > .4) & (refl[1] > .12); ok = (refl[0] > 0) & ~np.isin(scl, (0, 1, 8, 9, 10)) & (sn == (g[sub] == 4))
        c = curves(refl, e[sub], g[sub], ok, x['el'], r.id == 'zion')
        E.append(p); CU.append(c)
        for q in (1, 2, 3, 4):
            m = ok & (g[sub] == q) & (e[sub] > .45)
            if m.sum() > 1500: med[k, q] = np.median(refl[:, m], axis=1)
        print('  ', x['name'], 'rock shadow gain', c[3, 2, [0, 5, 10, 15, 20, 25]].round(2), 'med forest', med[k, 1, [2, 1, 0]].round(3), 'grass', med[k, 2, [2, 1, 0]].round(3), 'rock', med[k, 3, [2, 1, 0]].round(3), flush=True)
    target = np.nanmedian(med, axis=0)
    gain = np.where(np.isfinite(med) & np.isfinite(target), np.clip(target / med, .7, 1.4), 1).astype(np.float32); gain[:, 4] = 1
    print("  merge", flush=True)
    out = np.zeros((5, N, N), np.float32); snow = np.zeros((N, N), np.float32); best = np.zeros((N, N), np.float32)
    soft = np.stack([cv2.GaussianBlur((g == q).astype(np.float32), (0, 0), 1.5 if near else .7) for q in range(5)])
    for j in range(0, N, 256):
        s = slice(j, j + 256); nr = soft[:, s].shape[1]; R = np.zeros((K, 5, nr, N), np.float32); W = np.zeros((K, nr, N), np.float32); SN = np.zeros((K, nr, N), np.uint8)
        for k in range(K):
            a = S[k][:, s].astype(np.float32); scl = a[5]; a = a[:5] / 4e4; e = np.load(E[k], mmap_mode='r')[s]; nd = (a[1] - a[4]) / (a[1] + a[4] + 1e-4)
            apply_curves(a, e.astype(np.float32), soft[:, s], CU[k], gain[k], R[k])
            bad = np.isin(scl, (0, 1, 8, 9, 10)).astype(np.uint8)
            if info[k][0]['near_cloud' if near else 'far_cloud'] > .004: bad |= ((scl == 3) & (e > .3)).astype(np.uint8)
            hard = np.isin(scl, (8, 9)).astype(np.uint8); w = cv2.GaussianBlur(1 - np.maximum(cv2.dilate(hard, np.ones((25, 25) if near else (5, 5), np.uint8)), bad).astype(np.float32), (0, 0), 2)
            SN[k] = (nd > .4) & (R[k, 1] > .15) & (a[1] > .11)
            # bright ice is often tagged as cloud by SCL: trust a low SWIR value
            w = np.maximum(w, ((nd > .6) & (a[4] < .12)) * .5)
            W[k] = np.where(a.min(0) > 0, w * (.03 + np.clip(e, 0, .9) ** 1.5), 0)
        out[:, s], snow[s], best[s] = merge(R, W, SN)
    for p in E: os.remove(p)
    n = 'c_near' if near else 'c_far'; r.save(n, out); r.save(n + '_snow', snow); r.save(n + '_best', best)

if __name__ == '__main__':
    nb.set_num_threads(2)
    for rid in sys.argv[1:] or REGIONS:
        for near in (True, False): t = time.time(); run(Region(rid), near); print(rid, near, round(time.time() - t), 's', flush=True)
