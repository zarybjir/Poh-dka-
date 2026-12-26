"""Mesta: trasy mezi domy -> meta.json "routes" ([x, z, y] v absolutni vysce). Cesta se hleda ve vyskach strech tak, aby drzela odstup."""
import sys, os, heapq; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'terrain'))
import cv2, zstandard
from scipy.ndimage import gaussian_filter1d, maximum_filter1d
from common import *
# id: [(x, z, vyska)...], jen nad vodou
TRASY = {
    'newyork': {
        'mosty': ([(-4300, 7900, 45), (-3350, 6000, 34), (-1900, 5150, 26), (-958, 4365, 21), (-461, 4224, 21), (1086, 3489, 22), (1750, 2000, 26), (1900, 200, 24), (2300, -1190, 22), (3500, -3000, 45), (4300, -4700, 60)], True),
        'manhattan': ([(-3300, 6100, 150), (-2350, 4300, 215), (-1500, 2600, 120), (-560, 700, 110), (-330, -330, 190), (330, -1250, 205), (420, -2500, 150), (1100, -3700, 55), (2300, -5900, 60), (3000, -7000, 110)], False),
        'pristav': ([(-2300, 5900, 60), (-4300, 7200, 40), (-5400, 6700, 70), (-5150, 5600, 70), (-4000, 4300, 45), (-3300, 2300, 45), (-2900, 1100, 90), (-2000, 1700, 120), (-1700, 3300, 190), (-1700, 4700, 110)], False),
    },
    'dubaj': {
        'silnice': ([(8300, -9700, 90), (6082, -7806, 74), (4900, -6500, 100), (3330, -4950, 110), (2700, -3900, 130), (2650, -2900, 130), (3000, -1900, 110), (2300, -1200, 80), (500, -300, 80), (-1200, 800, 60)], False),
        'pobrezi': ([(-2500, -1300, 50), (-4300, 1000, 35), (-5750, 2350, 70), (-7000, 4100, 40), (-8300, 6700, 60), (-9050, 7900, 75), (-9700, 8650, 75), (-10500, 9300, 60), (-11500, 8800, 80), (-11700, 7300, 60), (-10800, 5200, 50)], False),
        'okruh': ([(3900, -2500, 150), (4300, -3700, 150), (3600, -4500, 150), (2700, -4100, 170), (2500, -3000, 170), (3100, -2150, 150)], False),
    }}
N = 2048; C = NEAR_SIZE / N
def main(rid):
    r = Region(rid); top = np.frombuffer(zstandard.ZstdDecompressor().decompress(open(r.out + '/mesto_vyska.zst', 'rb').read()), '<u2').reshape(NEAR_N, NEAR_N) / 65535. * 1000 - 20
    t2 = top.reshape(N, 2, N, 2).max((1, 3)).astype(np.float32); sd = cv2.resize(r.load('water_sdf').astype(np.float32), (N, N), interpolation=cv2.INTER_AREA)
    el = lambda R: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * int(R / C) + 1,) * 2)
    w30, w60 = cv2.dilate(t2, el(30)), cv2.dilate(t2, el(75)); out = []; g = lambda v: int((v + 12288) / C)
    for id_, (W, voda) in TRASY[rid].items():
        P = []
        for (x0, z0, y0), (x1, z1, y1) in zip(W[:-1], W[1:]):
            y = min(y0, y1); m = 1400; bx = max(g(min(x0, x1) - m), 0), min(g(max(x0, x1) + m), N - 1); bz = max(g(min(z0, z1) - m), 0), min(g(max(z0, z1) + m), N - 1); s = slice(bz[0], bz[1] + 1), slice(bx[0], bx[1] + 1)
            cost = 1 + np.where(w30[s] > y - 14, 25, 0) + np.where(w60[s] > y - 14, .35, 0) + (np.where(sd[s] < 25, 25, 0) + np.clip(120 - sd[s], 0, 95) / 40 if voda else 0)
            H, Wd = cost.shape; a, b = (g(z0) - bz[0], g(x0) - bx[0]), (g(z1) - bz[0], g(x1) - bx[0]); D = np.full((H, Wd), 1e18); D[a] = 0; F = {}; h = [(0, a)]
            while h:
                d, p = heapq.heappop(h)
                if p == b: break
                if d > D[p] + math.hypot(p[0] - b[0], p[1] - b[1]) + 1e-6: continue
                for dz, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1), (1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)):
                    q = p[0] + dz, p[1] + dx
                    if not (0 <= q[0] < H and 0 <= q[1] < Wd): continue
                    e = D[p] + math.hypot(dz, dx) * cost[q]
                    if e < D[q]: D[q] = e; F[q] = p; heapq.heappush(h, (e + math.hypot(q[0] - b[0], q[1] - b[1]), q))
            c = [b]
            while c[-1] != a: c.append(F[c[-1]])
            c = np.array(c[::-1], float)[:, ::-1] * C + C / 2 - 12288 + np.array([bx[0], bz[0]]) * C; n = len(c); P.append(np.c_[c, np.linspace(y0, y1, n)][:-1])
        P = np.concatenate(P + [np.array([W[-1]], float)]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]; S = np.arange(0, s[-1], 10.); Q = np.stack([np.interp(S, s, P[:, i]) for i in range(3)], 1); X = Q[:, :2].copy()
        for i in range(2): X[:, i] = gaussian_filter1d(X[:, i], 18, mode='nearest')
        # pruzna cara: vyhlazuje se a zaroven ji domy odtlacuji
        yq = gaussian_filter1d(Q[:, 2], 15, mode='nearest'); lev = np.round(yq / 20).astype(int); DT = {}; X0 = X.copy()
        for l in np.unique(lev): dt = cv2.distanceTransform((t2 < l * 20 - 12).astype(np.uint8), cv2.DIST_L2, 5) * C; dt = cv2.GaussianBlur(dt, (0, 0), 1); DT[l] = (dt, cv2.Sobel(dt, cv2.CV_32F, 1, 0) / 8, cv2.Sobel(dt, cv2.CV_32F, 0, 1) / 8)
        for it in range(260):
            u = ((X + 12288) / C).astype(int).clip(0, N - 1); f = np.zeros_like(X)
            for l in DT: k = lev == l; dt, gx, gz = DT[l]; v = u[k]; w = np.clip((44 - dt[v[:, 1], v[:, 0]]) / 44, 0, 1); G = np.c_[gx[v[:, 1], v[:, 0]], gz[v[:, 1], v[:, 0]]]; f[k] = G / np.maximum(np.hypot(*G.T), .3 * C)[:, None] * w[:, None]
            X = X + np.stack([gaussian_filter1d(f[:, i], 6) for i in (0, 1)], 1) * 9
            if it < 240: X = X * .55 + .45 * np.stack([gaussian_filter1d(X[:, i], 7, mode='nearest') for i in (0, 1)], 1)
        u = ((X + 12288) / C).astype(int).clip(0, N - 1); need = cv2.dilate(t2, el(20))[u[:, 1], u[:, 0]] + 16; y = Q[:, 2].copy(); y = gaussian_filter1d(y, 15, mode='nearest')
        nd = maximum_filter1d(need, 21); over = np.maximum(nd - y, 0); y = np.maximum(y + gaussian_filter1d(maximum_filter1d(over, 25), 10, mode='nearest'), 0)
        d = np.gradient(X, axis=0); hd = np.unwrap(np.arctan2(d[:, 1], d[:, 0])); R = 10 / np.maximum(np.abs(np.gradient(gaussian_filter1d(hd, 6))), 1e-5); side = np.array([max(top[int((q[1] + 12288) / 6 + dz * 12), int((q[0] + 12288) / 6 + dx * 12)] for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1))) for q in X.clip(-12000, 12000)])
        print(rid, id_, round(S[-1]), 'm, vyska', round(y.min()), round(y.max()), 'zvyseni', round(over.max()), 'nejm. polomer', round(R[20:-20].min()), 'domy nad trasou v okoli 75 m', round(float((side > y).mean()), 2))
        j = np.flatnonzero(over > 5); print('   zvyseno v', [tuple(X[i].round().astype(int)) + (int(over[i]),) for i in j[::12]])
        k = np.linspace(0, len(X) - 1, int(S[-1] / 85)).round().astype(int); out.append(dict(id=id_, points=[[round(float(v), 1) for v in (*X[i], y[i])] for i in k]))
    m = json.load(open(r.out + '/meta.json')); m['routes'] = out; json.dump(m, open(r.out + '/meta.json', 'w'), ensure_ascii=False, indent=1)
    im = (np.clip(t2, 0, 300) / 300 * 255).astype(np.uint8); im = cv2.cvtColor(im, cv2.COLOR_GRAY2BGR); im[sd > 0] = (90, 50, 20)
    for k, q in enumerate(out): cv2.polylines(im, [np.array([[(p[0] + 12288) / C, (p[1] + 12288) / C] for p in q['points']], np.int32)], False, [(80, 80, 255), (80, 255, 80), (255, 200, 60)][k], 5)
    cv2.imwrite(os.environ.get('NAHLED', '/tmp') + f'/trasy_{rid}.jpg', im)
if __name__ == '__main__':
    for rid in sys.argv[1:] or CITY: main(rid)
