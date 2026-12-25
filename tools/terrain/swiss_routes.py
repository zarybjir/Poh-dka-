"""Race lines of a Swiss region, computed on the delivered height.zst -> meta.json "routes" (same keys as routes.py of the canyon region).
A guide line is relaxed like an elastic band: away from walls at flight height, bends at least RMIN where there is room; flight level = terrain or valley floor
+ clearance with a limited climb. All heights in real metres (before "vscale")."""
import cv2, zstandard
from scipy import ndimage as ni
from scipy.interpolate import CubicSpline
from common import *
# id, name, clearance above ground [m], valley floor half width searched [m] (0 = terrain under the line), steepest climb / descent, guide points in flight direction, note
ROUTES = {'eiger': [
    ('lauterbrunnen', 'Lauterbrunnental: Zweilütschinen – Schmadribach', 110, 260, (.12, .12), [(-5330, -4700), (-5250, -3700), (-5080, -2600), (-4850, -1500), (-4650, -300), (-4560, 700), (-4680, 1700), (-4950, 2700), (-5120, 3700), (-5250, 4700), (-5420, 5700), (-5520, 6700), (-5640, 7500)], 'Celé údolí mezi svislými stěnami až do závěru pod Schmadribachem.'),
    ('eiger_nordwand', 'Pod severní stěnou Eigeru do Grindelwaldu', 120, 0, (.10, .26), [(-3700, 2200), (-3000, 2260), (-2300, 2150), (-1300, 1500), (-300, 900), (700, 400), (1700, -100), (2700, -450), (3700, -950), (4600, -1650), (5300, -2700), (5600, -3700)], 'Z Trümmelbachtalu přes Kleine Scheidegg podél paty stěny k Hörnli a dolů do Grindelwaldu.'),
    ('jungfraujoch', 'Aletsch – Jungfraujoch – Kleine Scheidegg', 120, 0, (.16, .42), [(5700, 9300), (4900, 8500), (4000, 7700), (3000, 6900), (2100, 6000), (1300, 5200), (760, 4500), (300, 3700), (-150, 2800), (-450, 1900), (-600, 900), (-650, 0), (-900, -900)], 'Stoupání po Velkém Aletschském ledovci do sedla mezi Mönchem a Jungfrau a střemhlavý sestup přes severní stěny.'),
    ('sefinental', 'Sefinental: Stechelberg – Gspaltenhorn', 120, 200, (.16, .16), [(-4700, 2100), (-4980, 3000), (-5250, 3950), (-5800, 4800), (-6700, 5150), (-7700, 5500), (-8700, 5900), (-9700, 6500), (-10300, 7200)], 'Odbočka z Lauterbrunnentalu do úzkého bočního údolí pod Gspaltenhorn.'),
    ('luetschine', 'Lütschinental a soutěska Unterer Grindelwaldgletscher', 120, 220, (.14, .14), [(-4500, -5200), (-3400, -5450), (-2200, -5650), (-1000, -5650), (200, -5450), (1400, -5050), (2600, -4550), (3700, -3950), (4700, -3500), (5500, -3020), (6080, -2560), (6290, -2060), (6400, -1500), (6580, -850), (6790, -250)], 'Od Zweilütschinen Lütschinentalem do Grindelwaldu a mezi stěny Eigeru a Mättenbergu.'),
    ('rottal', 'Závěr údolí a Rottal pod Jungfrau', 130, 200, (.24, .20), [(-4650, 1300), (-4850, 2300), (-5100, 3400), (-5230, 4500), (-5050, 5500), (-4300, 6250), (-3300, 6550), (-2300, 6750), (-1500, 6900)], 'Ze dna Lauterbrunnentalu do visutého Rottalu pod západní stěnu Jungfrau.')]}
STEP = 25.0; RMIN = 350.0; CLEAR = 60.0

def load(rid):
    p = os.path.join(OUT, rid) + '/'; m = json.load(open(p + 'meta.json')); v = np.frombuffer(zstandard.ZstdDecompressor().decompress(open(p + 'height.zst', 'rb').read()), '<u2').reshape(4096, 4096); return m, m['h_min'] + v.astype(np.float32) / 65535 * (m['h_max'] - m['h_min'])
def samp(h, x, z):
    """Bilinear height, same cell centres as the game."""
    u = np.clip((np.asarray(x, np.float64) + 12288) / 6 - .5, 0, 4094.999); v = np.clip((np.asarray(z, np.float64) + 12288) / 6 - .5, 0, 4094.999); i = u.astype(int); j = v.astype(int); a = u - i; b = v - j
    return (h[j, i] * (1 - a) + h[j, i + 1] * a) * (1 - b) + (h[j + 1, i] * (1 - a) + h[j + 1, i + 1] * a) * b
def arc(p): return np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
def resample(p, step): s = arc(p); q = np.linspace(0, s[-1], max(int(round(s[-1] / step)), 2) + 1); return np.c_[np.interp(q, s, p[:, 0]), np.interp(q, s, p[:, 1])]
def radius(p, span=75.):
    """Radius of the circle through points span metres before and behind along the line."""
    s = arc(p); f = lambda t: np.c_[np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1])]; a, c = f(np.clip(s - span, 0, None)), f(np.clip(s + span, None, s[-1])); A, B, C = np.hypot(*(p - a).T), np.hypot(*(c - p).T), np.hypot(*(c - a).T)
    k = np.abs((p - a)[:, 0] * (c - a)[:, 1] - (p - a)[:, 1] * (c - a)[:, 0]) / 2; R = A * B * C / np.maximum(4 * k, 1e-6); R[(s < span * .9) | (s > s[-1] - span * .9)] = 1e5; return np.minimum(R, 1e5)
def side(p): d = np.gradient(p, axis=0); d /= np.hypot(*d.T)[:, None]; return np.c_[-d[:, 1], d[:, 0]]      # right-hand normal (x east, z south)
def widths(h, p, y, reach=1500.):
    """Free distance to the right and left at height y, smallest within +-25 deg of the normal."""
    n = side(p); t = np.arange(0, reach, 3.); o = []
    for sg in (1, -1):
        r = np.full(len(p), reach)
        for a in (-25, -12, 0, 12, 25):
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); u = sg * np.c_[n[:, 0] * c - n[:, 1] * s, n[:, 0] * s + n[:, 1] * c]; hit = samp(h, p[:, 0, None] + u[:, 0, None] * t, p[:, 1, None] + u[:, 1, None] * t) > y[:, None]; r = np.minimum(r, np.where(hit.any(1), t[hit.argmax(1)], reach))
        o.append(r)
    return o
def floor_of(h, p, half):
    if not half: f = samp(h, p[:, 0], p[:, 1])
    else: n = side(p); t = np.arange(-half, half + 1, 6.); f = samp(h, p[:, 0, None] + n[:, 0, None] * t, p[:, 1, None] + n[:, 1, None] * t).min(1)
    return ni.gaussian_filter1d(f, 4, mode='nearest')
def level(h, p, fl, up, half, g):
    """Lowest path that keeps the clearance above floor and terrain with climb <= g[0] and descent <= g[1]."""
    s = arc(p); need = np.maximum(fl + up, samp(h, p[:, 0], p[:, 1]) + (75 if half else up)); d = s[None] - s[:, None]      # d > 0: obstacle ahead
    y = (need[None] - np.where(d > 0, d * g[0], -d * g[1])).max(1); return ni.gaussian_filter1d(y, 5, mode='nearest')

def solve(h, up, half, g, guide):
    G = np.array(guide, float); s = arc(G); p = resample(CubicSpline(s, G)(np.arange(0, s[-1], 10.)), STEP)
    for it in range(1600):
        if it % 100 == 0:
            p = resample(p, STEP); fl = floor_of(h, p, half); y = level(h, p, fl, up, half, g)
        r, l = widths(h, p, y - 25, 400.) if it % 10 == 0 else (r, l); n = side(p); want = np.clip((l - r) / 2, -40, 40) * -1; tight = np.minimum(r, l); push = np.where(tight < 260, want * np.clip((260 - tight) / 200, 0, 1), 0) * .03; push = ni.gaussian_filter1d(push, 3 if half else 16)
        lap = np.zeros_like(p); lap[1:-1] = (p[:-2] + p[2:]) / 2 - p[1:-1]; bi = np.zeros_like(p); bi[1:-1] = (lap[:-2] + lap[2:]) / 2 - lap[1:-1]; k = np.hypot(*lap.T) * 2 / STEP ** 2; T = ni.maximum_filter1d(np.clip(k * RMIN * 1.15 - 1, 0, 3), 7)
        f = -bi * .3 + lap * np.minimum(T, 1)[:, None] * .4 + n * push[:, None]; f[[0, -1]] = 0; p = p + f
    p = resample(p, STEP)[6:-6]; fl = floor_of(h, p, half); return p, fl, level(h, p, fl, up, half, g)

def run(rid):
    m, h = load(rid); out = []
    for key, name, up, half, g, guide, note in ROUTES[rid]:
        p, fl, y = solve(h, up, half, g, guide); s = arc(p); r5, l5 = widths(h, p, fl + 150); rf, lf = widths(h, p, y); w150, wf = r5 + l5, rf + lf; R = radius(p); clr = y - samp(h, p[:, 0], p[:, 1]); n = side(p); T = np.arange(0, 1500, 6.)
        W = [samp(h, p[:, 0, None] + sg * n[:, 0, None] * T, p[:, 1, None] + sg * n[:, 1, None] * T).max(1) - fl for sg in (1, -1)]; cnt = int(round(s[-1] / 220)); k = np.round(np.linspace(0, len(p) - 1, cnt + 1)).astype(int); near = [slice(max(q - 4, 0), q + 5) for q in k]; i = int(R.argmin()); ro = lambda v, d=0: round(float(v), d) if d else round(float(v))
        e = dict(id=key, name=name, note=note, length=ro(s[-1]), points=[[ro(v, 1) for v in p[q]] for q in k], floor=[ro(fl[q], 1) for q in k], y=[ro(y[q], 1) for q in k], width150=[ro(w150[q].min()) for q in near], width_flight=[ro(wf[q].min()) for q in near], wall_right=[ro(W[0][q]) for q in k], wall_left=[ro(W[1][q]) for q in k],
                 min_width150=ro(w150.min()), min_width_flight=ro(wf.min()), min_side_clearance=ro(np.minimum(rf, lf).min()), min_ground_clearance=ro(clr.min()), wall_max=ro(max(W[0].max(), W[1].max())), min_radius=ro(R.min()), min_radius_at=[ro(v) for v in p[i]], max_climb=ro(np.gradient(y, s).max(), 3), max_descent=ro(-np.gradient(y, s).min(), 3),
                 tight=[dict(x=ro(p[q, 0]), z=ro(p[q, 1]), radius=ro(R[q])) for q in range(len(p)) if R[q] < RMIN and R[q] == R[max(q - 12, 0):q + 13].min()])
        P = np.array(e['points']); sp = arc(P); t = np.arange(0, sp[-1], 10.); c = CubicSpline(sp, P)(t); f = np.interp(t, sp, e['y']); a, b = widths(h, c, f); chk = dict(width=ro((a + b).min()), side=ro(np.minimum(a, b).min()), ground=ro((f - samp(h, c[:, 0], c[:, 1])).min()), radius=ro(radius(c).min()))      # curve rebuilt from the coarse points
        lo = np.minimum(*W); print(f"{key:15s} len {e['length']} pts {len(P)} spacing {np.diff(sp).min():.0f}-{np.diff(sp).max():.0f} | w150 min {e['min_width150']} med {np.median(w150):.0f} | wflight min {e['min_width_flight']} side {e['min_side_clearance']} ground {e['min_ground_clearance']}-{clr.max():.0f} | walls right med {np.median(W[0]):.0f} max {W[0].max():.0f} left med {np.median(W[1]):.0f} max {W[1].max():.0f} | R min {e['min_radius']} at {e['min_radius_at']} tight {e['tight']} | y {y[0]:.0f} max {y.max():.0f} end {y[-1]:.0f} climb {e['max_climb']} desc {e['max_descent']} | rebuilt {chk}", flush=True); out.append((e, p))
    return m, h, out

if __name__ == '__main__':
    rid = sys.argv[1]; m, h, out = run(rid); from view import shade, save
    im = np.repeat((shade(h, 6, 315, 45) * 170 + 50)[..., None], 3, 2).astype(np.uint8).copy(); C = [(255, 60, 60), (60, 200, 255), (255, 200, 40), (120, 255, 90), (255, 90, 255), (255, 140, 30)]
    for n, (e, p) in enumerate(out):
        cv2.polylines(im, [np.round((p + 12288) / 6).astype(np.int32)], False, C[n % 6], 9, cv2.LINE_AA)
        for q in e['points']: cv2.circle(im, (int((q[0] + 12288) / 6), int((q[1] + 12288) / 6)), 13, C[n % 6], -1)
    save(f'routes_{rid}.jpg', im, 1800)
    if '--write' in sys.argv: m['routes'] = [e for e, _ in out]; json.dump(m, open(os.path.join(OUT, rid, 'meta.json'), 'w'), ensure_ascii=False, indent=1); print('written')
