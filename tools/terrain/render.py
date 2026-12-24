"""Oblique preview ray-cast from the final files only: render.py <region> <out.jpg> x z height_above_ground heading pitch [fov] [sun_az sun_el]"""
import cv2, numba as nb, zstandard, struct
from view import *

def dec(p, n, m): return np.frombuffer(zstandard.ZstdDecompressor().decompress(open(p, 'rb').read()), '<u2').reshape(n, n).astype(np.float32) / 65535 * (m['h_max'] - m['h_min']) + m['h_min']
def lin(a): a = a[..., ::-1].astype(np.float32) / 255; return np.where(a < .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4).astype(np.float32)
K = np.array([[.32, .50, .80], [.35, .28, .18], [.02, .045, .05], [.38, .5, .68], [.11, .11, .115], [1., .95, .86], [.42, .52, .68], [.55, .66, .80]])
class Data: pass
def load_out(rid):
    d = Data(); p = os.path.join(OUT, rid) + '/'; m = d.m = json.load(open(p + 'meta.json')); d.h = dec(p + 'height.zst', 4096, m); d.f = dec(p + 'far_height.zst', 2048, m); d.wl = dec(p + 'water_level.zst', 1024, m); d.fwl = dec(p + 'far_water_level.zst', 1024, m)
    d.a = lin(cv2.imread(p + 'albedo.webp')); d.fa = lin(cv2.imread(p + 'far_albedo.webp')); d.mk = cv2.imread(p + 'masks.png', cv2.IMREAD_UNCHANGED)[..., [2, 1, 0, 3]]; d.fm = cv2.imread(p + 'far_masks.png')[..., ::-1].copy()
    b = open(p + 'buildings.bin', 'rb').read(); n = struct.unpack('<i', b[:4])[0]; d.b = np.frombuffer(b[4:], '<f4').reshape(n, 7); return d

@nb.njit(cache=True)
def samp(a, x, z, size):
    n = a.shape[0]; u = (x / size + .5) * n - .5; v = (z / size + .5) * n - .5; i = min(max(int(math.floor(u)), 0), n - 2); j = min(max(int(math.floor(v)), 0), n - 2); fx = min(max(u - i, 0.), 1.); fz = min(max(v - j, 0.), 1.)
    return (a[j, i] * (1 - fx) + a[j, i + 1] * fx) * (1 - fz) + (a[j + 1, i] * (1 - fx) + a[j + 1, i + 1] * fx) * fz
@nb.njit(cache=True)
def hh(h, f, x, z):
    if abs(x) < 12285 and abs(z) < 12285: return samp(h, x, z, 24576.)
    return samp(f, x, z, 98304.)
@nb.njit(parallel=True, cache=True)
def cast(h, f, wl, fwl, mk, fm, a, fa, W, H, P, R, U, F, tf, sun, trees, K):
    out = np.zeros((H, W, 3), np.float32); hmax = max(h.max(), f.max()) + 30
    for y in nb.prange(H):
        for x in range(W):
            u = (x + .5 - W / 2) / (W / 2) * tf; v = -(y + .5 - H / 2) / (W / 2) * tf; d = F + u * R + v * U; d = d / math.sqrt((d * d).sum()); t = 5.0; hit = False; tp = t
            while t < 60000:
                p = P + d * t
                if p[1] > hmax and d[1] > 0: break
                if abs(p[0]) > 49100 or abs(p[2]) > 49100: break
                g = hh(h, f, p[0], p[2]); near = abs(p[0]) < 12285 and abs(p[2]) < 12285
                s = samp(mk[..., 2], p[0], p[2], 24576.) if near else samp(fm[..., 2], p[0], p[2], 98304.)
                if s > 127.5: g = max(g, samp(wl, p[0], p[2], 24576.) if near else samp(fwl, p[0], p[2], 98304.))
                elif near and trees > 0: g += trees * samp(mk[..., 0], p[0], p[2], 24576.) / 255
                q = p[1] - g
                if q < 0:
                    if t - tp < .3 + t * .0003: hit = True; break
                    t = (t + tp) * .5; continue
                tp = t; t += max(q * .35, .6 + t * .0012)
            sky = K[0] * (1 - .55 * max(d[1], 0.)) + K[1] * math.exp(-max(d[1], 0.) * 7)
            if not hit: out[y, x] = sky; continue
            e = 6.0 if near else 48.0; X, Z = p[0], p[2]; n = np.empty(3); n[0] = hh(h, f, X - e, Z) - hh(h, f, X + e, Z); n[1] = 2 * e; n[2] = hh(h, f, X, Z - e) - hh(h, f, X, Z + e); n /= math.sqrt((n * n).sum())
            c = np.empty(3)
            for k in range(3): c[k] = samp(a[..., k], X, Z, 24576.) if near else samp(fa[..., k], X, Z, 98304.)
            sh = 1.0; tt = 25.0
            while tt < 9000:
                q = p + sun * tt; k = q[1] + 3 - hh(h, f, q[0], q[2])
                if k < 0: sh = 0.0; break
                sh = min(sh, k / (tt * .02 + 4)); tt += max(12., k * .5)
            if s > 127.5:
                fr = .03 + .97 * (1 - max(-d[1], 0.)) ** 5; col = K[2] * (.4 + .6 * sh) * (1 - fr) + fr * K[3] * .75
            else:
                if near and samp(mk[..., 3], X, Z, 24576.) > 127.5: c[:] = K[4]
                col = c * (3.0 * sh * max((n * sun).sum(), 0.) * K[5] + (.5 + .5 * n[1]) * K[6])
            fo = 1 - math.exp(-t * 2.2e-5); out[y, x] = col * (1 - fo) + K[7] * fo
    return out

def render(d, name, x, z, up, hd, pitch, fov=70, az=135, el=38, W=1280, H=720, trees=16.):
    g = float(hh(d.h, d.f, x, z)); P = np.array([x, max(g, float(samp(d.wl, x, z, 24576.)) if abs(x) < 12200 and abs(z) < 12200 and samp(d.mk[..., 2].astype(np.float32), x, z, 24576.) > 127 else g) + up, z]); a, p = math.radians(hd), math.radians(pitch)
    F = np.array([math.sin(a) * math.cos(p), math.sin(p), -math.cos(a) * math.cos(p)]); R = np.array([math.cos(a), 0, math.sin(a)]); U = np.cross(R, F); sa, se = math.radians(az), math.radians(el); sun = np.array([math.sin(sa) * math.cos(se), math.sin(se), -math.cos(sa) * math.cos(se)])
    im = cast(d.h, d.f, d.wl, d.fwl, d.mk, d.fm, d.a, d.fa, W, H, P, R, U, F, math.tan(math.radians(fov / 2)), sun, trees, K); im = im * .62; im = (im * (2.51 * im + .03)) / (im * (2.43 * im + .59) + .14); save(name, np.clip(im, 0, 1) ** (1 / 2.2) * 255, 2000)

if __name__ == '__main__':
    v = sys.argv[1:]; render(load_out(v[0]), v[1], *[float(q) for q in v[2:]])
