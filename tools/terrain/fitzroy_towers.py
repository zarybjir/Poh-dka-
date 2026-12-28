"""Fitz Roy, step 5b: the 30 m radar model rounds the granite towers off (Monte Fitz Roy comes out 550 m too low). Rebuild them from their
mapped summits (OpenStreetMap position and elevation) with profiles measured on photographs: raw_near -> raw_near with towers."""
import cv2
from common import *
from detail import noise, smooth, blur
PAD = 128
# name, x, z, summit [m], profile [(drop below the summit, half width north-south)], east-west / north-south ratio, rotation [deg]
T = [
 ('Monte Fitz Roy', -2781, -1529, 3405, [(0, 14), (45, 60), (120, 112), (260, 185), (450, 262), (700, 335), (950, 410), (1150, 500)], .80, 12),
 ('Fitz Roy – severní rameno', -2700, -1760, 3085, [(0, 20), (80, 75), (250, 125), (500, 180), (800, 240)], .8, 0),
 ('Fitz Roy – jihozápadní rameno', -2925, -1330, 2960, [(0, 25), (100, 80), (300, 140), (600, 210)], .9, 30),
 ('Aguja Poincenot', -2531, -505, 3002, [(0, 7), (45, 26), (130, 58), (260, 92), (420, 128), (600, 178), (800, 235), (1000, 310)], .85, 0),
 ('Aguja Kakito', -2552, -790, 2720, [(0, 8), (60, 28), (180, 60), (350, 100)], .9, 0),
 ('Brecha', -2600, -1010, 2690, [(0, 12), (70, 45), (200, 90), (400, 140)], .8, 0),
 ('Aguja Rafael Juárez', -2530, -58, 2482, [(0, 8), (50, 28), (160, 62), (330, 105), (520, 160)], .85, 0),
 ('Aguja Saint-Exupéry', -2460, 354, 2558, [(0, 7), (50, 24), (150, 55), (320, 95), (520, 145), (720, 215)], .9, 0),
 ('Aguja de la S', -2430, 864, 2335, [(0, 8), (50, 26), (150, 60), (300, 110)], .9, 0),
 ('Aguja de la Silla', -3129, -1041, 2938, [(0, 10), (60, 34), (200, 75), (400, 130), (650, 200)], .9, 0),
 ('Aguja Desmochada', -3192, -753, 2550, [(0, 28), (40, 52), (150, 80), (350, 115), (600, 165)], .9, 0),
 ('Aguja Val de Biois', -2596, -2024, 2653, [(0, 8), (50, 32), (160, 72), (330, 120), (550, 180)], .7, 25),
 ('Aguja Mermoz', -2370, -2350, 2732, [(0, 12), (50, 60), (150, 130), (300, 200), (500, 265), (700, 330)], .55, 38),
 ('Aguja Guillaumet', -2037, -2680, 2574, [(0, 9), (50, 36), (160, 86), (320, 145), (520, 215)], .75, 40),
 ('Cerro Torre', -6855, 776, 3128, [(0, 12), (22, 28), (60, 33), (170, 52), (290, 78), (430, 118), (580, 168), (760, 225), (980, 285), (1200, 360)], .85, 0),
 ('Torre Egger', -6846, 560, 2850, [(0, 8), (25, 20), (110, 42), (230, 72), (380, 108), (560, 155), (800, 215)], .85, 0),
 ('Punta Herrón', -6790, 408, 2750, [(0, 7), (30, 20), (110, 44), (230, 74), (380, 108), (600, 165)], .85, 0),
 ('Cerro Standhardt', -6700, 205, 2730, [(0, 8), (40, 28), (140, 66), (290, 112), (470, 160), (700, 220)], .85, 0),
 ('Col de la Esperanza', -6960, 1010, 2640, [(0, 12), (80, 50), (250, 110)], .8, 0),
 ('Aguja Bífida', -6829, -645, 2394, [(0, 8), (60, 34), (170, 72), (330, 120)], .8, 0),
 ('Aguja Cuatro Dedos', -6860, -1250, 2281, [(0, 8), (60, 32), (180, 75), (330, 125)], .8, 0),
 ('Aguja CAT', -7100, -1560, 2275, [(0, 8), (50, 32), (150, 70)], .8, 0),
 ('Cerro Piergiorgio', -6560, -3149, 2700, [(0, 18), (50, 80), (180, 190), (380, 270), (650, 350)], .5, 10),
 ('Cerro Pollone', -6167, -3556, 2579, [(0, 10), (50, 45), (150, 100), (300, 160)], .8, 0),
 ('Aguja Pollone', -4767, -3726, 2313, [(0, 8), (50, 34), (160, 80), (300, 130)], .9, 0),
 ('El Mocho', -5398, 883, 1953, [(0, 60), (20, 100), (120, 135), (300, 175)], 1.2, 0),
 ('Torre de la Medialuna', -5850, 640, 2070, [(0, 10), (50, 40), (180, 90), (330, 140)], .9, 0),
 ('Techado Negro', -597, 1705, 2152, [(0, 10), (50, 50), (150, 120)], .9, 0)]
# pinnacles along the ridges, as in the photographs (name of the tower, offsets x, z and drop below its summit)
for nm, L in {'Aguja Mermoz': [(-75, 105, 70), (70, -110, 95), (120, -175, 190), (-130, 190, 200)], 'Aguja Guillaumet': [(-60, 80, 95), (65, -75, 120)], 'Aguja Val de Biois': [(-20, 85, 110), (25, -80, 90)],
              'Aguja Saint-Exupéry': [(10, 75, 130), (-5, -80, 170)], 'Aguja de la S': [(10, 80, 60), (0, 160, 120), (5, -75, 95)], 'Aguja Rafael Juárez': [(0, -85, 110), (0, 90, 150)], 'Aguja Poincenot': [(-15, 95, 260), (10, -90, 230)],
              'Monte Fitz Roy': [(30, 95, 70), (-60, 45, 60), (60, -120, 150)], 'Cerro Standhardt': [(10, -95, 190), (-5, 80, 160)], 'Torre Egger': [(5, 55, 190)], 'Cerro Piergiorgio': [(-30, 150, 90), (40, -140, 70)]}.items():
    q = next(t for t in T if t[0] == nm)
    for k, (ox, oz, dp) in enumerate(L): T.append((nm + ' – jehla %d' % (k + 1), q[1] + ox, q[2] + oz, q[3] - dp, [(0, 7), (30, 20), (90, 42), (220, 78), (400, 125)], .85, 0))
# broad summits that only lack some tens of metres: a smooth dome [x, z, elevation, radius]
DOME = [(-7121, 2215, 2938, 260), (-7202, 1520, 2825, 240), (-6576, 3007, 2840, 240), (-6480, 3727, 2797, 220), (-7052, 4489, 2665, 220), (-6757, 5962, 2751, 240), (-7191, -2014, 2700, 330), (-265, -3695, 2257, 200)]

def build(h):
    N = h.shape[0]; c = (np.arange(N) - PAD + .5) * 6 - 12288; h = h.copy(); src = h.copy(); mask = np.zeros_like(h)
    # columns and chimneys: noise in plan stays constant down a wall, so it reads as vertical jointing
    fl = noise(N, N, 105, 6, 401, False) * 1.0 + noise(N, N, 46, 6, 402, True) * .8
    for x, z, e, R in DOME:
        i, j = int((x + 12288) / 6 + PAD), int((z + 12288) / 6 + PAD); q = int(R * 3 / 6); s = (slice(j - q, j + q), slice(i - q, i + q)); X, Z = np.meshgrid(c[s[1]], c[s[0]]); d = np.hypot(X - x, Z - z)
        up = e - h[s][d < 90].max(); h[s] += max(up, 0) * np.exp(-(d / R) ** 2 * 1.4)
    for nm, x, z, H, pr, asp, rot in T:
        dr, hw = np.array(pr, np.float64).T; R = hw[-1] + 260; q = int(R / 6) + 2; i, j = int((x + 12288) / 6 + PAD), int((z + 12288) / 6 + PAD); s = (slice(j - q, j + q), slice(i - q, i + q))
        X, Z = np.meshgrid(c[s[1]] - x, c[s[0]] - z); t = math.radians(rot); u = X * math.cos(t) + Z * math.sin(t); v = -X * math.sin(t) + Z * math.cos(t); u = u / asp      # v north-south, u east-west
        # planar granite faces that meet in sharp edges: every face has its own distance and steepness
        rng = np.random.default_rng(int(H * 7 + abs(x))); K = 8; th = (np.arange(K) + rng.uniform(-.33, .33, K)) * 2 * math.pi / K; y = np.full(X.shape, 1e9, np.float32); wob = fl[s]
        for th_k, sk, qk in zip(th, rng.uniform(.84, 1.10, K), rng.uniform(.80, 1.22, K)):
            d = (u * math.cos(th_k) + v * math.sin(th_k)) / sk; dd = np.clip(d, 0, hw[-1] + 400); fade = 1 - smooth(dd, hw[-1] * .75, hw[-1] * 1.05)
            dd = np.maximum(dd + wob * np.minimum(.045 * dd, 9) * fade, 0); 
            # ledges and steps: every face is resampled into short steep walls separated by gentler shelves
            t0 = np.linspace(0, 1, 9)[1:] + rng.uniform(-.045, .045, 8); D = np.interp(t0 * hw[-1], hw, dr) * (1 + rng.uniform(-.13, .13, 8)); D = np.maximum.accumulate(D); W2 = np.r_[0, hw[1], t0 * hw[-1], hw[-1] * 1.05 + 400]; D2 = np.r_[0, dr[1], D, D[-1] + 700]; o = np.argsort(W2)
            y = np.minimum(y, H - np.interp(dd, W2[o], np.maximum.accumulate(D2[o]) * qk))
        y = y.astype(np.float32)
        y = cv2.GaussianBlur(y, (0, 0), .8); y += H - y.max()
        a = h[s]; k = 22.; m = np.clip((y - a) / k * .5 + .5, 0, 1); new = np.maximum(a * (1 - m) + y * m, np.maximum(a, y)); mask[s] = np.maximum(mask[s], m); h[s] = new
        w = h[s][np.hypot(X, Z) < 60]; print('  %-30s cíl %d  výsledek %.0f  model před %.0f' % (nm, H, w.max(), src[s][np.hypot(X, Z) < 60].max()))
    return h, mask

def tops(src):
    """After relief.py: the tower summits keep their true height and shape (relief faded out within ~110 m of each summit)."""
    import zstandard
    p = os.path.join(OUT, 'fitzroy/'); m = json.load(open(p + 'meta.json')); lo, hi = m['h_min'], m['h_max']; rd = lambda f: np.frombuffer(zstandard.ZstdDecompressor().decompress(open(f, 'rb').read()), '<u2').reshape(4096, 4096)
    a = rd(p + 'height.zst').astype(np.float32); b = rd(src + '/height.zst').astype(np.float32); c = (np.arange(4096) + .5) * 6 - 12288
    for t in T:
        i, j = int((t[1] + 12288) / 6), int((t[2] + 12288) / 6); s = (slice(j - 22, j + 23), slice(i - 22, i + 23)); X, Z = np.meshgrid(c[s[1]] - t[1], c[s[0]] - t[2]); k = 1 - smooth(np.hypot(X, Z), 30, 110); a[s] += (b[s] - a[s]) * k
        if 'jehla' not in t[0]: print('  %-30s %d -> %.0f' % (t[0], t[3], lo + a[s][np.hypot(X, Z) < 60].max() / 65535 * (hi - lo)))
    open(p + 'height.zst', 'wb').write(zstandard.ZstdCompressor(level=19, threads=2).compress(np.round(a).clip(0, 65535).astype('<u2').tobytes()))

if __name__ == '__main__':
    if sys.argv[1:2] == ['--tops']: tops(sys.argv[2]); raise SystemExit
    r = Region('fitzroy')
    if not r.has('raw_near0'): r.save('raw_near0', r.load('raw_near'))
    h, m = build(r.load('raw_near0')); r.save('raw_near', h); r.save('tower_mask', m); print(h.max())
