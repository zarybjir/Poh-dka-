"""Step 17: race lines through canyons, computed and verified on the delivered height.zst -> meta.json "routes".
Each line keeps clear of the walls at flight height, follows the canyon and is relaxed until the bends are as wide as the canyon allows."""
import cv2, zstandard, shapely
from scipy import ndimage as ni
from common import *
from zion_water import thalweg
# id, name, flight height above the floor (one value or [(x, z, height)] knots along the canyon), guide points (x, z) along the canyon, trim start/end [m]
ROUTES = {'zion': [
    ('zion_canyon', 'Kaňon Zion: Springdale – Temple of Sinawava', [(1700, 100, 130), (2350, -350, 265), (2350, -1000, 265), (2200, -1900, 140)], [(-1750, 7600), (-900, 6500), (300, 4800), (700, 2500), (1300, 1000), (1700, 100), (2550, -300), (2900, -650), (2500, -900), (2200, -1600), (2250, -2900)], 0, 60),
    ('narrows', 'The Narrows', [(2220, -2500, 170), (1900, -3900, 290), (1500, -6500, 290), (1500, -9500, 290), (1400, -10400, 270)], [(2200, -1700), (2250, -2750), (1900, -3700), (1900, -4600), (1500, -6500), (1550, -9000), (1300, -10400)], 0, 0),
    ('parunuweap', 'Parunuweap – východní Virgin', [(7000, 9000, 130), (8600, 8900, 210), (9900, 8950, 210)], [(700, 11150), (1200, 11000), (3400, 9800), (5500, 9200), (7700, 8900), (9900, 8950)], 0, 350),
    ('left_fork', 'Levá větev North Creek – k Subway', 170, [(-10800, -900), (-9700, -2700), (-8200, -4200), (-6800, -5400), (-5100, -7000)], 0, 0),
    ('right_fork', 'Pravá větev North Creek', 150, [(-10700, -900), (-8500, -1000), (-6800, -1100), (-4900, -1500), (-3000, -2800)], 0, 0),
    ('pine_creek', 'Pine Creek a Clear Creek – Checkerboard Mesa', 170, [(-700, 5150), (900, 5400), (2500, 5600), (4500, 5000), (6500, 4600), (8300, 4500)], 0, 350)]}
ROUTES['yosemite'] = [
    ('yosemite_valley', 'Yosemitské údolí: řeka Merced – Mirror Lake', 180, [(-11400, 2700), (-9300, 2300), (-7000, 2950), (-5200, 2550), (-3000, 2100), (-1200, 900), (500, 500), (2000, 500), (3100, -380)], 0, 0),
    ('tenaya', 'Kaňon Tenaya: Mirror Lake – Tenaya Lake', 200, [(2700, 100), (3150, -380), (4400, -1500), (5700, -2050), (6730, -3280), (8300, -4750), (9400, -6200), (10300, -7800), (10700, -9000)], 0, 0),
    ('merced_falls', 'Vodopády Vernal a Nevada – Little Yosemite Valley', 230, [(1900, 900), (2300, 1800), (3630, 1940), (4550, 2220), (6200, 1700), (7400, 1350), (9000, 700), (9800, 350), (10800, -100)], 0, 0),
    ('illilouette', 'Soutěska Illilouette', 230, [(2300, 1700), (2250, 2900), (2100, 3480), (2700, 4600), (3400, 6200), (4300, 7800)], 0, 0)]
ROUTES['fitzroy'] = [
    ('vueltas', 'Údolí Río de las Vueltas', 180, [(10700, 8800), (9600, 6400), (9050, 5160), (8770, 1330), (9000, -3170), (6680, -6660), (5400, -9300), (4900, -11000)], 0, 0),
    ('torre', 'Río Fitz Roy – Laguna Torre – ledovec Torre', 200, [(8350, 5660), (6000, 5700), (4080, 5580), (1800, 4900), (200, 4250), (-2000, 3700), (-4000, 2700), (-4900, 1500), (-4900, 0), (-4540, -1050)], 0, 0),
    ('electrico', 'Údolí Río Eléctrico – Lago Eléctrico', 200, [(6700, -6700), (5270, -6240), (3000, -6100), (900, -6180), (-1500, -6700), (-3200, -7550), (-5600, -8000)], 0, 0),
    ('rio_blanco', 'Río Blanco – Laguna Capri', 200, [(5270, -5850), (4590, -4770), (3500, -2500), (3060, -1450), (3300, 200), (3900, 1800), (5000, 2250)], 0, 0)]
STEP = 25.0; CLEAR = 45.0; RMIN = 350.0

def load(rid):
    p = os.path.join(OUT, rid) + '/'; m = json.load(open(p + 'meta.json')) if os.path.exists(p + 'meta.json') else json.load(open(os.path.join(WORK, 'work', rid, 'hrange.json'))); v = np.frombuffer(zstandard.ZstdDecompressor().decompress(open(p + 'height.zst', 'rb').read()), '<u2').reshape(4096, 4096)
    return m, m['h_min'] + v.astype(np.float32) / 65535 * (m['h_max'] - m['h_min'])
def samp(h, x, z):
    """Bilinear height, same cell centres as the game."""
    u = np.clip((np.asarray(x, np.float64) + 12288) / 6 - .5, 0, 4094.999); v = np.clip((np.asarray(z, np.float64) + 12288) / 6 - .5, 0, 4094.999); i = u.astype(int); j = v.astype(int); a = u - i; b = v - j
    return (h[j, i] * (1 - a) + h[j, i + 1] * a) * (1 - b) + (h[j + 1, i] * (1 - a) + h[j + 1, i + 1] * a) * b
def arc(p): return np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
def resample(p, step):
    s = arc(p); n = max(int(round(s[-1] / step)), 2); q = np.linspace(0, s[-1], n + 1); return np.c_[np.interp(q, s, p[:, 0]), np.interp(q, s, p[:, 1])]
def radius(p, span):
    """Radius of the circle through points span metres apart along an evenly spaced line."""
    s = arc(p); q = np.arange(len(p)); lo = np.clip(s - span, 0, None); hi = np.clip(s + span, None, s[-1]); f = lambda t: np.c_[np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1])]; a, c = f(lo), f(hi); A = np.hypot(*(p - a).T); B = np.hypot(*(c - p).T); C = np.hypot(*(c - a).T)
    cr = np.abs((p - a)[:, 0] * (c - a)[:, 1] - (p - a)[:, 1] * (c - a)[:, 0]) / 2; r = A * B * C / np.maximum(4 * cr, 1e-6); r[(s < span * .9) | (s > s[-1] - span * .9)] = 1e6; return np.minimum(r, 1e5)

def solve(h, H0, guide, t0, t1):
    full = np.pad(h, 128, 'edge'); t = thalweg(full, guide, 170., .12); t = resample(t, 6.); fl = samp(h, t[:, 0], t[:, 1])
    fl = np.minimum.accumulate(fl[::-1])[::-1] if fl[0] < fl[-1] else np.minimum.accumulate(fl); fl = ni.gaussian_filter1d(fl, 25, mode='nearest')      # floor profile along the stream
    st = arc(t); hk = np.full(len(t), float(H0)) if np.isscalar(H0) else np.interp(st, *zip(*sorted((st[np.hypot(*(t - q[:2]).T).argmin()], q[2]) for q in H0))); hk = ni.gaussian_filter1d(hk, 25, mode='nearest')
    # corridor: cells lower than floor + flight height, floor taken from the nearest thalweg point
    x0, z0 = t.min(0) - 900; x1, z1 = t.max(0) + 900; i0, j0 = [max(int((v + 12288) / 6), 0) for v in (x0, z0)]; i1, j1 = [min(int((v + 12288) / 6), 4096) for v in (x1, z1)]; H = h[j0:j1, i0:i1]
    seed = np.ones(H.shape, bool); ti, tj = ((t[:, 0] + 12288) / 6).astype(int) - i0, ((t[:, 1] + 12288) / 6).astype(int) - j0; seed[tj, ti] = False; F = np.zeros(H.shape, np.float32); F[tj, ti] = fl; U = np.zeros(H.shape, np.float32); U[tj, ti] = hk; dT, ix = ni.distance_transform_edt(seed, return_indices=True); F = F[ix[0], ix[1]]; U = U[ix[0], ix[1]]
    free = H < F + U - 45; lab, _ = ni.label(free); free = lab == np.bincount(lab[tj, ti])[1:].argmax() + 1; D = ni.distance_transform_edt(free).astype(np.float32) * 6 - ni.distance_transform_edt(~free).astype(np.float32) * 6
    # start: cheapest path through the middle, then an elastic band with bending stiffness
    C = 1 + (90 / np.clip(D, 6, 400)) ** 2 + (D < CLEAR) * 30 + dT * 6 / 400; band = thalweg_path(C.astype(np.float64), (tj[0], ti[0]), (tj[-1], ti[-1])); p = np.c_[(band[:, 1] + i0 + .5) * 6 - 12288, (band[:, 0] + j0 + .5) * 6 - 12288].astype(np.float64); p = resample(p, STEP); p = ni.gaussian_filter1d(p, 3, axis=0, mode='nearest')
    Ds = cv2.GaussianBlur(np.minimum(D, 260), (0, 0), 3); gz, gx = np.gradient(Ds, 6.); smp = lambda a, q: cv2.remap(a.astype(np.float32), ((q[:, 0] + 12288) / 6 - .5 - i0).astype(np.float32).reshape(1, -1), ((q[:, 1] + 12288) / 6 - .5 - j0).astype(np.float32).reshape(1, -1), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)[0]
    w = np.full(len(p), 1.0)
    for it in range(3500):
        d = smp(D, p); push = np.clip((CLEAR + 30 - d) / 40, 0, 2.5); g = np.c_[smp(gx, p), smp(gz, p)]
        lap = np.zeros_like(p); lap[1:-1] = (p[:-2] + p[2:]) / 2 - p[1:-1]; bi = np.zeros_like(p); bi[1:-1] = (lap[:-2] + lap[2:]) / 2 - lap[1:-1]
        k = np.hypot(*lap.T) * 2 / STEP ** 2; tight = np.clip(k * RMIN * 1.12 - 1, 0, 3); tight = ni.maximum_filter1d(tight, 7); f = -bi * .25 + lap * np.minimum(tight, 1.)[:, None] * .35 + g * (push * 1.5)[:, None]; f[[0, -1]] = 0; p = p + f
        if it % 100 == 99: p = resample(p, STEP)
    e = np.pad(p, ((40, 40), (0, 0)), mode='reflect', reflect_type='odd'); p = resample(ni.gaussian_filter1d(e, 4, axis=0)[40:-40], STEP)
    s = arc(p); a = np.searchsorted(s, t0); b = np.searchsorted(s, s[-1] - t1); p = p[a:b + 1]
    q = ((p[:, 1] + 12288) / 6 - j0).astype(int), ((p[:, 0] + 12288) / 6 - i0).astype(int); return p, ni.gaussian_filter1d(F[q], 6, mode='nearest'), ni.gaussian_filter1d(U[q], 6, mode='nearest')

def thalweg_path(C, a, b):
    from scipy import sparse; from scipy.sparse import csgraph
    k = 2; n, m = C.shape; c = C[:n // k * k, :m // k * k].reshape(n // k, k, m // k, k).mean((1, 3)); n, m = c.shape; I = np.arange(n * m).reshape(n, m); R, Q, V = [], [], []      # 12 m grid
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1), (1, 2), (2, 1), (1, -2), (2, -1)):
        sa = (slice(0, n - dy), slice(max(-dx, 0), m - max(dx, 0))); sb = (slice(dy, n), slice(max(dx, 0), m + min(dx, 0))); R.append(I[sa].ravel()); Q.append(I[sb].ravel()); V.append(((c[sa] + c[sb]) * .5 * math.hypot(dx, dy)).ravel())
    G = sparse.coo_matrix((np.concatenate(V), (np.concatenate(R), np.concatenate(Q))), (n * m, n * m)).tocsr(); s, e = I[a[0] // k, a[1] // k], I[b[0] // k, b[1] // k]; _, pr = csgraph.dijkstra(G, directed=False, indices=s, return_predecessors=True); P = [e]
    while P[-1] != s: P.append(pr[P[-1]])
    P = np.array(P[::-1]); return np.c_[P // m, P % m] * k + k / 2 - .5

def measure(h, p, fl, up, reach=1200.):
    """Wall-to-wall distance across the line at floor + up: smallest over directions within 25 deg of the normal, each side."""
    d = np.gradient(p, axis=0); d /= np.hypot(*d.T)[:, None]; t = np.arange(0, reach, 3.); best = []
    for sg in (1, -1):
        r = np.full(len(p), reach)
        for o in (-25, -12, 0, 12, 25):
            c, s = math.cos(math.radians(o)), math.sin(math.radians(o)); n = np.c_[-sg * d[:, 1], sg * d[:, 0]]; u = np.c_[n[:, 0] * c - n[:, 1] * s, n[:, 0] * s + n[:, 1] * c]; g = samp(h, p[:, 0, None] + u[:, 0, None] * t, p[:, 1, None] + u[:, 1, None] * t); hit = g > (fl + up).reshape(-1, 1); r = np.minimum(r, np.where(hit.any(1), t[hit.argmax(1)], reach))
        best.append(r)
    wl = []; T = np.arange(0, 900, 6.)
    for sg in (1, -1): n = np.c_[-sg * d[:, 1], sg * d[:, 0]]; wl.append(samp(h, p[:, 0, None] + n[:, 0, None] * T, p[:, 1, None] + n[:, 1, None] * T).max(1) - fl)
    return best[0] + best[1], np.minimum(*best), wl       # wl[0] = right-hand wall seen in flight direction, wl[1] = left

def run(rid, only=None):
    m, h = load(rid); out = []
    for key, name, up, guide, t0, t1 in ROUTES[rid]:
        if only and key not in only: continue
        p, fl, up = solve(h, up, guide, t0, t1); L = arc(p)[-1]; w150, _, wl = measure(h, p, fl, 150.); wf, half, _ = measure(h, p, fl, up); R = radius(p, 75.); clr = (fl + up) - samp(h, p[:, 0], p[:, 1]); n = int(round(L / 220)); k = np.round(np.linspace(0, len(p) - 1, n + 1)).astype(int)
        near = [slice(max(q - 4, 0), q + 5) for q in k]; i = int(R.argmin())
        e = dict(id=key, name=name, length=round(float(L)), points=[[round(float(v), 1) for v in p[q]] for q in k], floor=[round(float(fl[q]), 1) for q in k], y=[round(float(fl[q] + up[q]), 1) for q in k], width150=[round(float(w150[s].min())) for s in near], width_flight=[round(float(wf[s].min())) for s in near], wall_right=[round(float(wl[0][q])) for q in k], wall_left=[round(float(wl[1][q])) for q in k],
                 min_width150=round(float(w150.min())), min_width_flight=round(float(wf.min())), min_side_clearance=round(float(half.min())), min_ground_clearance=round(float(clr.min())), wall_max=round(float(max(wl[0].max(), wl[1].max()))), min_radius=round(float(R.min())), min_radius_at=[round(float(v)) for v in p[i]], tight=[dict(x=round(float(p[q, 0])), z=round(float(p[q, 1])), radius=round(float(R[q]))) for q in range(len(p)) if R[q] < RMIN and R[q] == R[max(q - 12, 0):q + 13].min()])
        # the same check on the curve the game will rebuild from the points
        from scipy.interpolate import CubicSpline
        P = np.array(e['points']); s = arc(P); c = CubicSpline(s, P)(np.arange(0, s[-1], 10.)); f = np.interp(np.arange(0, s[-1], 10.), s, e['y']); wc, hc, _ = measure(h, c, f, 0.); e['_spline'] = (int(wc.min()), int(hc.min()), int((f - samp(h, c[:, 0], c[:, 1])).min()), int(radius(c, 75.).min()))
        med = np.minimum(*wl); print('%-12s len %5d  w150 min %4d med %4d  wflight(%s) min %4d side %3d  ground %3d  walls lower side med %d max %d  R min %d at %s  R<350: %s  spline(w,side,ground,R) %s spacing %d-%d' % (key, L, w150.min(), np.median(w150), '%d-%d' % (up.min(), up.max()), wf.min(), half.min(), clr.min(), np.median(med), e['wall_max'], e['min_radius'], e['min_radius_at'], [(q['x'], q['z'], q['radius']) for q in e['tight']], e.pop('_spline'), np.diff(s).min(), np.diff(s).max()), flush=True)
        out.append((e, p))
    return m, h, out

if __name__ == '__main__':
    rid = sys.argv[1]; m, h, out = run(rid, [a for a in sys.argv[2:] if a[0] != '-']); from view import shade, save
    im = np.repeat((shade(h, 6, 315, 45) * 170 + 50)[..., None], 3, 2).astype(np.uint8).copy(); C = [(255, 60, 60), (60, 200, 255), (255, 200, 40), (120, 255, 90), (255, 90, 255), (255, 140, 30)]
    for n, (e, p) in enumerate(out):
        cv2.polylines(im, [np.round((p + 12288) / 6).astype(np.int32)], False, C[n % 6], 7, cv2.LINE_AA)
        for q in e['points']: cv2.circle(im, (int((q[0] + 12288) / 6), int((q[1] + 12288) / 6)), 12, C[n % 6], -1)
    save(f'routes_{rid}.jpg', im, 1800)
    if '--write' in sys.argv: m['routes'] = [e for e, _ in out]; json.dump(m['routes'], open(os.path.join(WORK, 'work', rid, 'routes.json'), 'w'), ensure_ascii=False); json.dump(m, open(os.path.join(OUT, rid, 'meta.json'), 'w'), ensure_ascii=False, indent=1); print('written')
