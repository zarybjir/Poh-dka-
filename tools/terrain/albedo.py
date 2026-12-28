"""Step 15: PBR base colour from the composite -> albedo.webp, far_albedo.webp"""
import cv2
from common import *
from detail import smooth, blur, noise
PAD = 128
def srgb(a): a = np.clip(a, 0, 1); return np.where(a < .0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - .055)
def blurb(a, s):
    """Gaussian blur; large radii on a reduced grid (fast)."""
    if s < 8: return blur(a, s)
    k = min(int(s / 3), 16); n = a.shape[0]; b = cv2.resize(a, (n // k, n // k), interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(b, (0, 0), s / k), (n, n), interpolation=cv2.INTER_LINEAR)
def lum(a): return a[..., 0] * .2126 + a[..., 1] * .7152 + a[..., 2] * .0722
def fill(a, ok, s):
    """Normalised convolution: replace pixels with ok=0 from valid neighbours, growing scales."""
    out = a.copy(); done = ok > .5
    for sg in s:
        w = blurb((ok > .5).astype(np.float32), sg); v = np.dstack([blurb(a[..., k] * (ok > .5), sg) for k in range(3)]) / np.maximum(w, 1e-5)[..., None]
        t = ~done & (w > .02); out[t] = v[t]; done |= t
    return out

GAIN = {'hallstatt': 1.28, 'glockner': 1.28, 'geiranger': 1.28, 'yosemite': 1.12, 'fitzroy': 1.20}
def base(r, near):
    t = 'near' if near else 'far'; c = np.asarray(r.load('c_' + t)); a = c[[2, 1, 0]].transpose(1, 2, 0).astype(np.float32); del c; s = 1.0 if near else .35
    f = r.load('m_forest' if near else 'far_forest'); g = r.load('m_glacier' if near else 'far_glacier'); sn = r.load(f'c_{t}_snow'); best = r.load(f'c_{t}_best')
    w = r.load('w_sdf')[PAD:-PAD, PAD:-PAD] if near else r.load('far_w_sdf'); n = a.shape[0]; step = 6. if near else 48.
    h = r.load('h_final')[PAD:-PAD, PAD:-PAD] if near else r.load('far_final')
    # blue shadow light on a cliff looks like snow: real summer snow is on a glacier, high up, or seen lit by the sun
    hi = {'hallstatt': 2250., 'glockner': 2450., 'geiranger': 1150., 'eiger': 2750., 'yosemite': 3500., 'fitzroy': 1500.}[r.id]; sn = sn * np.maximum(np.maximum(smooth(best, .12, .3), smooth(g, .1, .4)), smooth(h, hi - 150, hi + 100))
    # hard switch snow / no snow between dates leaves speckled rims: median there
    hs = (sn > .5).astype(np.uint8); rim = cv2.dilate(hs, np.ones((5, 5), np.uint8)) - cv2.erode(hs, np.ones((5, 5), np.uint8)); k = blur(rim.astype(np.float32), 1)[..., None]
    if k.max() > 0: a = a + (np.dstack([cv2.medianBlur(a[..., q], 5) for q in range(3)]) - a) * np.clip(k * 1.5, 0, 1)
    # shadowed or weakly lit spots: hue and mean lightness from lit neighbours of the same kind, own fine texture kept
    q = smooth(best, .04, .30); L = lum(a); sl = np.hypot(*np.gradient(blur(h, 1.2), step)); lg = np.log(np.maximum(L, .004)); wc = r.load('wc_near')[PAD:-PAD, PAD:-PAD] if near else r.load('wc_far')
    bare = np.isin(wc, (50, 60, 70, 80)).astype(np.float32); fo = np.clip(f, 0, 1); rk = np.maximum(blur(bare, 1.5), smooth(sl, 1.15, 2.0)) * (1 - .55 * fo); fo = fo * (1 - rk); kinds = [(fo, fo > .7), (1 - fo - rk, (1 - fo - rk) > .7), (rk, rk > .6)]
    rgb = np.zeros_like(a); own = np.clip(lg - blurb(lg, 14 * s), -.55, .5); own = own - np.clip(blurb(own * (1 - q), 30 * s) / np.maximum(blurb(1 - q, 30 * s), .05), -.3, .3)
    for ki, (wt, pure) in enumerate(kinds):   # typical lit colour of each material around the spot; one smooth blend of all scales, hence no contour lines
        lit = (pure & (q > .8) & (sn < .25) & (w < -12)).astype(np.float32); num = 0; den = 1e-9
        for sg, cf in ((25, 1.), (70, .05), (220, .004)):
            num = num + np.dstack([blurb(np.log(np.maximum(a[..., k], .003)) * lit, sg * s) for k in range(3)]) * cf; den = den + blurb(lit, sg * s) * cf
        gm = np.log(np.maximum(np.median(a[lit > 0], axis=0), .003)) if lit.sum() > 200 else np.log(np.array([.08, .085, .06], np.float32)); num = num + gm * 1e-5; den = den + 1e-5
        c = np.exp(num / den[..., None])
        if ki == 2: l = lum(c)[..., None]; c = (c * .35 + l * np.array([1.03, 1.0, .945], np.float32) * .65) * .74      # north walls: neutral, damp and darker than sunny rock
        rgb += c * wt[..., None]; del num, den, lit, c
    if near: tx = sum(noise(n, n, lm, step, 300 + int(lm), False) * am for lm, am in ((26, .5), (55, .55), (140, .5))); own = blur(own, .8) + tx * (.24 * fo + .30 * rk + .16 * (1 - fo - rk)); del tx
    rgb *= np.exp(own)[..., None]; k = blur((1 - q) * (1 - smooth(sn, .3, .6)) * (w < 0), 1.0)[..., None]; a = a * (1 - k) + rgb * k; del rgb, own, k, bare, fo, rk, kinds, lg
    # aerosol left-over: remove blue so that dark conifer forest has a plausible hue
    m = f > .8; fm = np.median(a[m], axis=0) if m.sum() > 1000 else np.array([.02, .035, .015], np.float32); off = max(fm[2] - .62 * fm[1], 0); a[..., 2] = np.maximum(a[..., 2] - off * np.exp(-L / .12), .25 * a[..., 2]); a[..., 1] = np.maximum(a[..., 1] - off * .3 * np.exp(-L / .12), .3 * a[..., 1])
    a *= GAIN[r.id]; L = lum(a)
    # deconvolution of the 10 m sensor blur in the log domain
    lg = np.log(np.maximum(L, .004)); hp = lg - blur(lg, 1.5 if near else 1.0); hp2 = lg - blur(lg, 5 if near else 2.0); amt = (.85 * hp + .18 * hp2) * (1 - .5 * np.clip(g, 0, 1)) * (.2 if r.has('si_detail') else 1) if near else .45 * hp; del hp, hp2, lg
    a *= np.exp(np.clip(amt, -.45, .4))[..., None]
    sl = np.hypot(*np.gradient(h, step))
    if near:   # sub-pixel texture: crevices darker / ribs lighter on rock, crown mottling in forest, fine grain elsewhere
        cv = np.clip((h - blur(h, 1.6)) / 1.2, -1, 1); rock = smooth(sl, .45, 1.0) * (1 - np.clip(f * 1.3, 0, 1)) * (1 - .6 * g); a *= (1 + .16 * cv * rock)[..., None]
        rng = np.random.default_rng(7); z = blur(rng.standard_normal((n, n), dtype=np.float32), .75); z /= z.std(); a *= np.exp(z * (.10 * f + .045 * (1 - f) * (1 - g)))[..., None]
        z = noise(n, n, 60, 6, 77, False); a *= np.exp(z * .10 * (1 - g))[..., None]
    L = lum(a)
    # plausible PBR ranges per material
    Lf = np.median(L[m]) if m.sum() > 1000 else .04; a *= (1 + (np.clip(.042 / Lf, .7, 1.8) - 1) * np.clip(f * 1.2, 0, 1))[..., None]
    L = lum(a); snow = np.clip(np.maximum(g, smooth(sn, .4, .8)), 0, 1); ice = smooth(L, .25, .75)[..., None]
    tgt = np.array([.80, .82, .84], np.float32) * (.55 + .45 * ice); a = a + (np.minimum(a, 1.0) * .35 + tgt * .65 - a) * (snow * smooth(L, .2, .45))[..., None]; del tgt, ice
    a = np.where(L[..., None] > .9, a * (.9 / np.maximum(L, .9))[..., None], a)
    # slight chroma trim of extreme pixels
    L = lum(a)[..., None]; sat = np.clip((a.max(2) - a.min(2)) / np.maximum(a.max(2), 1e-3), 0, 1)[..., None]; a = L + (a - L) * np.where(sat > .72, .72 / sat, 1)
    # limestone and gneiss read pinkish in the composite: pull bare rock towards neutral
    nor = r.id == 'geiranger'; rk = smooth(lum(a), *((.085, .16) if nor else (.12, .24)))[..., None] * (1 - snow)[..., None]; L = lum(a)[..., None]; a = a + (L * np.array([1.03, 1.0, .945], np.float32) - a) * rk * .45; a = a * (1 + rk * .22) if nor else a
    if r.id == 'yosemite':      # granite as photographed in sunlight: R/G 1.07, B/G 0.94; soil and dry grass less pink
        L = lum(a)[..., None]; k = smooth(L, .10, .22) * (1 - snow)[..., None]; a = a + (L * np.array([1.045, .995, .925], np.float32) - a) * k * .6; a[..., 0] *= 1 - .05 * (1 - k[..., 0]) * smooth(L[..., 0], .05, .10)
    if r.id == 'fitzroy' and near:      # rebuilt towers: warm Fitz Roy granite with joints and rust streaks, snow only on ledges
        k = np.maximum(smooth(blur(r.load('tower_mask')[PAD:-PAD, PAD:-PAD], 1), .3, .9), .0) * smooth(sl, 1.2, 2.0); u = noise(n, n, 38, 6, 921, False); v = noise(n, n, 170, 6, 922, False); g0 = np.array([.300, .262, .205], np.float32) * np.exp(u * .28 + v * .22)[..., None]
        g0 = g0 * (1 + np.clip(v, 0, 1)[..., None] * np.array([.10, 0, -.12], np.float32)); a = a + (g0 - a) * (k * .85)[..., None]; del g0, u, v
    # water: no satellite water colour, shore pixels contaminated by water are refilled from land
    rim = 11. if near else 50.; land = fill(a, (w < -rim), [2.5, 6, 20, 60]); mix = smooth(-w, rim * .6, rim * 1.5)[..., None]; a -= land; a *= mix; a += land; del land, mix
    nz = noise(n, n, 90, step, 91, False)[..., None]; bank = np.array([.125, .12, .095], np.float32) * (1 + .3 * nz); deep = np.array([.030, .040, .036], np.float32); alg = np.array([.070, .080, .052], np.float32)
    d = np.maximum(w, 0)[..., None]; bed = bank * np.exp(-d / 9) + alg * (np.exp(-d / 34) - np.exp(-d / 9)) * 1.0 + deep * (1 - np.exp(-d / 34)); i = w > 0; a[i] = bed[i]; del bed, i, nz
    shore = smooth(w, -8, 0)[..., None] * .4 * (w <= 0)[..., None] * (1 - smooth(sl, .5, 1.))[..., None] if near else 0; a = a + (bank - a) * shore
    return a.astype(np.float32), dict(forest=np.median(L[m]).round(4) if m.sum() else 0, haze=round(float(off), 4), med=np.median(a[::4, ::4].reshape(-1, 3), 0).round(3).tolist())

def run(r):
    a, i = base(r, True); b, j = base(r, False); print(r.id, i, j, flush=True)
    X, Z = np.meshgrid(*[axis(NEAR_N, NEAR_SIZE).astype(np.float32)] * 2); d = airfield_dist(r.id, X, Z, 25, 12)
    wc = r.load('wc_near')[PAD:-PAD, PAD:-PAD]; m = (d < 700) & (wc == 30) & (r.load('m_forest') < .05) & (r.load('road_sdf')[PAD:-PAD, PAD:-PAD] < -15) & (r.load('w_sdf')[PAD:-PAD, PAD:-PAD] < -20)
    grass = np.median(a[m], 0) if m.sum() > 200 else np.array([.075, .10, .045], np.float32); z = noise(NEAR_N, NEAR_N, 40, 6, 13, False)[..., None]
    k = ((1 - smooth(d, 0, 22)) * (r.load('w_sdf')[PAD:-PAD, PAD:-PAD] < -4))[..., None]; a = a + (grass * (1 + .12 * z) - a) * k * (0 if AIRFIELD[r.id].get('paved') else .85)
    # far tone follows the near map at the seam: smooth log-ratio field, fading out over ~6 km
    na = cv2.resize(a, (512, 512), interpolation=cv2.INTER_AREA); o = (FAR_N - 512) // 2; s = slice(o, o + 512); lr = np.log(np.maximum(na, .003)) - np.log(np.maximum(b[s, s], .003)); ok = np.abs(lr).max(2) < 1.2
    lr = np.dstack([blur((lr[..., q] * ok).astype(np.float32), 24) for q in range(3)]) / np.maximum(blur(ok.astype(np.float32), 24), .05)[..., None]; E = np.dstack([np.pad(lr[..., q], o, 'edge') for q in range(3)])
    E = np.dstack([blur(E[..., q].astype(np.float32), 20) for q in range(3)]); f = axis(FAR_N, FAR_SIZE); FX, FZ = np.meshgrid(f, f); dd = np.maximum(np.abs(FX), np.abs(FZ)) - 12288
    mean = lr.reshape(-1, 3).mean(0); g = (1 - smooth(dd, 0, 9000))[..., None]; b = b * np.exp(E * g + mean * (1 - g) * .8)
    k = smooth(-dd, 0, 300)[..., None]; full = np.zeros_like(b); full[s, s] = na; b = np.where(dd[..., None] < 0, b * (1 - k) + full * k, b)
    for nm, im, qv in (('albedo', a, 95), ('far_albedo', b, 95)):
        rng = np.random.default_rng(1); u = srgb(im) * 255; u = np.clip(np.round(u + (rng.random(u.shape[:2], dtype=np.float32)[..., None] * .8 - .4)), 0, 255).astype(np.uint8); cv2.imwrite(f'{r.out}/{nm}.webp', u[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, qv])
    r.save('a_near', a.astype(np.float16)); r.save('a_far', b.astype(np.float16)); print(r.id, [round(os.path.getsize(f'{r.out}/{q}.webp') / 1e6, 2) for q in ('albedo', 'far_albedo')], flush=True)

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS: run(Region(rid))
