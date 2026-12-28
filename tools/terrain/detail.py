"""Step 9: plausible sub-resolution rock detail: slope-following gullies, crags, limestone ledges. h_clean -> h_detail."""
import cv2, numba as nb
from common import *
PAD = 128

@nb.njit(cache=True)
def h2(ix, iy, s):
    n = (ix * 374761393 + iy * 668265263 + s * 1274126177) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff; n = n ^ (n >> 16)
    return (n & 0xffff) / 65536.0, ((n >> 16) & 0xffff) / 65536.0

@nb.njit(parallel=True, cache=True)
def gully(dx, dz, W, lam, step, seed):
    """Sum of cosine waves running across the slope (stripes run downhill), cell based so that phase follows direction changes."""
    N, M = dx.shape; out = np.zeros((N, M), np.float32); cell = lam * 1.15
    for j in nb.prange(N):
        for i in range(M):
            if W[j, i] < .003: continue
            x, z = i * step, j * step; ux, uz = -dz[j, i], dx[j, i]
            cx, cz = int(x // cell), int(z // cell); c = s = w = 0.0
            for a in range(-1, 3):
                for b in range(-1, 3):
                    u, v = h2(cx + a, cz + b, seed); px, pz = x - (cx + a + u - .5) * cell, z - (cz + b + v - .5) * cell
                    d2 = (px * px + pz * pz) / (cell * cell); g = math.exp(-2.6 * d2) - .02
                    if g <= 0: continue
                    ph = 6.2831853 * ((px * ux + pz * uz) / lam + v * 3.1); c += g * math.cos(ph); s += g * math.sin(ph); w += g
            if w > 0:
                m = math.hypot(c, s) / w; k = math.atan2(s, c)
                # sharp V gully, rounded rib; fades where the waves cancel
                out[j, i] = (abs(math.sin(k * .5)) ** .7 * 2 - 1.25) * min(1.0, m * 1.8)
    return out

@nb.njit(parallel=True, cache=True)
def noise(N, M, lam, step, seed, ridged):
    """Gradient noise fBm (4 octaves), optionally ridged."""
    out = np.zeros((N, M), np.float32)
    for j in nb.prange(N):
        for i in range(M):
            t = 0.0; amp = 1.0; f = 1 / lam; prev = 1.0
            for o in range(4):
                if 1 / f < 2.2 * step: break
                x = i * step * f + 17.3 * o; z = j * step * f + 9.1 * o; xi, zi = math.floor(x), math.floor(z); fx, fz = x - xi, z - zi
                u, v = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fz * fz * fz * (fz * (fz * 6 - 15) + 10); val = 0.0
                for a in range(2):
                    for b in range(2):
                        g, _ = h2(int(xi) + a, int(zi) + b, seed + o * 7); an = g * 6.2831853
                        val += (u if a else 1 - u) * (v if b else 1 - v) * (math.cos(an) * (fx - a) + math.sin(an) * (fz - b))
                val *= 1.5
                if ridged:
                    q = 1 - abs(val) * 2; q = q * q * prev; prev = min(max(q, 0.), 1.); t += amp * (q - .45)
                else: t += amp * val
                amp *= .5; f *= 2.03
            out[j, i] = t
    return out

def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def blur(a, s): return cv2.GaussianBlur(a, (0, 0), s)
def grad(h, s):
    q = blur(h, s); return cv2.Scharr(q, cv2.CV_32F, 1, 0) / (32 * 6), cv2.Scharr(q, cv2.CV_32F, 0, 1) / (32 * 6)

#            gully octaves (wavelength, amplitude), crag (wavelength, amplitude), ledges amplitude, plateau amplitude
CFG = {'hallstatt': dict(g=[(70, 1.2), (36, 1.0), (20, .4)], crag=[(60, 1.8)], ledge=1.2, plat=.2, bump=3.0),
       'glockner':  dict(g=[(70, 1.3), (36, 1.1), (20, .4)], crag=[(60, 2.0)], ledge=0, plat=.2, bump=3.0),
       'fitzroy':   dict(g=[(120, 5.0), (58, 2.4), (28, .8)], crag=[(150, 6.), (70, 3.0)], ledge=0, plat=.5, bump=6.0),
       'geiranger': dict(g=[(260, 11.), (120, 6.0), (58, 2.6), (28, .8)], crag=[(210, 9.), (70, 3.4)], ledge=0, plat=1.6, bump=9.0)}

def run(r):
    C = CFG[r.id]; h = r.load('h_clean').astype(np.float32); wc = r.load('wc_near'); N = h.shape[0]
    cls = np.zeros(256, np.float32); cls[[10, 20, 30, 40, 50, 60, 70, 90, 95, 100]] = [.6, .8, .7, 0, 0, 1, .55, .1, 0, .9]
    K = blur(cls[wc], 2.5); d = np.maximum(-r.load('w_sdf'), 0); rd = np.maximum(-r.load('road_sdf'), 0)
    keep = smooth(d, 2, 22) * smooth(rd, 3, 28)
    gx, gz = grad(h, 3.5); s = np.hypot(gx, gz); steep = smooth(s, .55, 1.25)          # ~29° .. 51°
    W = steep * K * keep
    var = np.clip(.75 + noise(N, N, 900, 6, 5, False) * .9, .3, 1.4)                    # patchiness
    cx = blur(h, 4); conv = np.clip((blur(h, 14) - cx) / 12, -1, 1)                     # + in hollows, - on ribs
    out = h.copy(); tot = np.zeros_like(h)
    for k, (lam, A) in enumerate(C['g']):
        gx, gz = grad(out, max(lam / 6 / 3.2, 1.3)); s_ = np.hypot(gx, gz) + 1e-6
        a = gully(gx / s_, gz / s_, W, float(lam), 6.0, 11 + k) * A * W * var * (1 + .5 * conv); out += a; tot += a
    for k, (lam, A) in enumerate(C['crag']): out += noise(N, N, float(lam), 6.0, 31 + k, True) * A * W * (1.6 - var)
    if C['ledge']:   # banked limestone: stepped profile on bare cliffs
        bare = blur((wc == 60).astype(np.float32), 3); warp = noise(N, N, 700, 6, 41, False) * 60
        ph = (h + warp) / 34 * 6.2831853; out += C['ledge'] * np.sin(ph + .6 * np.sin(ph)) * smooth(s, .5, 1.) * (1 - smooth(s, 1.9, 2.6)) * bare * keep
    p = noise(N, N, 85, 6, 51, False) * np.clip(1.1 + 2 * noise(N, N, 400, 6, 61, False), .1, 2); nat = blur(np.isin(wc, (30, 60, 100, 20)).astype(np.float32), 3)
    hi = smooth(h, 500, 800) if r.id == 'geiranger' else smooth(h, 900, 1200) if r.id == 'fitzroy' else smooth(h, 1300, 1700)
    out += p * C['plat'] * smooth(s, .06, .3) * (1 - steep) * nat * hi * keep
    # outcrops: rock that is brighter than its surroundings in the satellite composite stands slightly proud of it
    c = np.log(np.maximum(np.asarray(r.load('c_near', 'r')[:3]).mean(0), .02)); sn = (r.load('c_near_snow') > .12).astype(np.float32); fo = (wc[PAD:-PAD, PAD:-PAD] == 10).astype(np.float32)
    ok = 1 - np.clip(blur(cv2.dilate(np.maximum(sn, fo), np.ones((5, 5), np.uint8)), 2), 0, 1); hp = np.clip(blur(c, .9) - blur(c, 9), -.45, .45); hp = np.pad(hp * ok, PAD)
    out += cv2.GaussianBlur(hp, (0, 0), .8) * C['bump'] * nat * keep * smooth(s, .02, .15) * (1 - .5 * steep)
    return out

if __name__ == '__main__':
    nb.set_num_threads(2)
    for rid in sys.argv[1:] or REGIONS:
        r = Region(rid); t = time.time(); o = run(r) if rid in CFG else r.load('h_clean');      # no entry in CFG = lidar relief, nothing invented
        r.save('h_detail', o); d = o - r.load('h_clean'); print(rid, 'detail rms', float(d.std()), 'max', float(np.abs(d).max()), round(time.time() - t), 's', flush=True)
