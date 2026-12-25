"""Zion, step 15 (instead of albedo.py): base colour of a sandstone canyon. Flat ground keeps the satellite colour; walls, where the 10 m image is
smeared from rim to foot, get colour by elevation learned from exposed rock around (local strata column) plus bedding and varnish streaks."""
import cv2, albedo
from common import *
from albedo import lum, fill, blurb
from detail import smooth, blur, noise
PAD = 128
GAIN = 1.0
#   canonical column relative to the base of the Navajo sandstone [m]: linear RGB; blended with the learned colours
COL = np.array([[-420, .20, .105, .070], [-200, .235, .115, .072], [-90, .25, .115, .070], [-15, .29, .135, .082], [40, .335, .165, .100], [150, .38, .205, .128], [270, .43, .275, .185], [360, .47, .345, .25], [460, .50, .39, .29], [700, .49, .39, .29]], np.float32)

def interp3(G, x, y, z):
    """Trilinear lookup in G[z, y, x, ch]."""
    x, y, z = [np.clip(a, 0, n - 1.001) for a, n in ((x, G.shape[2]), (y, G.shape[1]), (z, G.shape[0]))]; i, j, k = x.astype(np.int32), y.astype(np.int32), z.astype(np.int32); a, b, c = [(p - q)[..., None].astype(np.float32) for p, q in ((x, i), (y, j), (z, k))]; o = 0
    for dz, w in ((0, 1 - c), (1, c)): o = o + w * ((G[k + dz, j, i] * (1 - a) + G[k + dz, j, i + 1] * a) * (1 - b) + (G[k + dz, j + 1, i] * (1 - a) + G[k + dz, j + 1, i + 1] * a) * b)
    return o

def strata(a, h, ok, X, Z, step, lo):
    """Local colour column: samples splatted into (elevation, z, x) bins, normalised convolution at growing scales."""
    from scipy import ndimage as ni
    cs, dz = 256., 25.; n = int(NEAR_SIZE / cs) + 1; m = int((h.max() - lo) / dz) + 2; j, i = np.nonzero(ok); v = np.log(np.maximum(a[j, i], .004)); q = np.round((h[j, i] - lo) / dz).astype(int), np.round((Z[j, i] + 12288) / cs).astype(int), np.round((X[j, i] + 12288) / cs).astype(int)
    k = np.ravel_multi_index(q, (m, n, n)); w = np.bincount(k, minlength=m * n * n).reshape(m, n, n).astype(np.float32); s = np.stack([np.bincount(k, v[:, c], minlength=m * n * n).reshape(m, n, n) for c in range(3)], -1).astype(np.float32); num = 0; den = 1e-6
    for sg, sz, cf in ((1.5, .8, 1.), (4, 1.0, .06), (12, 1.6, .004)):
        g = (sz, sg, sg); num = num + ni.gaussian_filter(s, g + (0,), mode='nearest') * cf; den = den + ni.gaussian_filter(w, g, mode='nearest') * cf
    glob = (s.sum((1, 2)) + s.sum((0, 1, 2)) * 1e-3) / (w.sum((1, 2)) + w.sum() * 1e-3)[:, None]; glob = ni.gaussian_filter1d(glob, 1.5, axis=0); num = num + glob[:, None, None] * 2e-4; den = den + 2e-4
    G = np.concatenate([num / den[..., None], np.log(den)[..., None]], -1); return lambda x, z, y: interp3(G, (x + 12288) / cs, (z + 12288) / cs, (y - lo) / dz)

def navajo_base(X, Z): return 1475. + .0175 * (Z - 1000) * .8 - .010 * (X - 1500) * .4      # gentle dip to the north-east

def base(r, near):
    t = 'near' if near else 'far'; c = np.asarray(r.load('c_' + t)); a = c[[2, 1, 0]].transpose(1, 2, 0).astype(np.float32); nd = (c[3] - c[2]) / (c[3] + c[2] + 1e-3); del c; best = r.load(f'c_{t}_best'); f = r.load('m_forest' if near else 'far_forest')
    w = r.load('w_sdf')[PAD:-PAD, PAD:-PAD] if near else r.load('far_w_sdf'); h = r.load('h_final')[PAD:-PAD, PAD:-PAD] if near else r.load('far_final'); wc = r.load('wc_near')[PAD:-PAD, PAD:-PAD] if near else r.load('wc_far'); n = a.shape[0]; step = 6. if near else 48.; ax = axis(n, NEAR_SIZE if near else FAR_SIZE).astype(np.float32); X, Z = np.meshgrid(ax, ax)
    if not near:      # corner outside every swath: neighbours; tone steps at the Sentinel tile edges: spread over some km
        a = fill(a, (a.min(2) > .003).astype(np.float32), [3, 12, 40, 120]); from pyproj import Transformer as Tr
        E, Nn = Tr.from_crs(r.crs, 'EPSG:32612', always_xy=True).transform(X, -Z); lg = np.log(np.maximum(a, .004))
        for D in (Nn - 4100040, Nn - 4090200, E - 300000, E - 309780):
            u = (D > 100) & (D < 1100); v = (D < -100) & (D > -1100); st = np.median(lg[u], 0) - np.median(lg[v], 0); near_far = (np.median(lg[(D > 1100) & (D < 2100)], 0) - np.median(lg[u], 0) + np.median(lg[v], 0) - np.median(lg[(D < -1100) & (D > -2100)], 0)) / 2; st = np.clip(st - near_far, -.2, .2); print('  tile step', st.round(3)); lg = lg - (np.sign(D) * .5 * np.exp(-np.abs(D) / 5000))[..., None] * st
        a = np.exp(lg).astype(np.float32); del E, Nn, lg
    # path radiance left by the atmospheric correction, then a little more chroma
    a = np.maximum(a - np.array([.002, .009, .010], np.float32), a * .35); L = lum(a)[..., None]; a = np.maximum(L + (a - L) * 1.30, .22 * a); a *= GAIN
    gy, gx = np.gradient(blur(h, .7) if near else h, step); sl = np.hypot(gx, gy)
    if near:
        veg = smooth(nd, .22, .40); big = cv2.dilate(sl, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))); wall = blur(smooth(big, 1.05, 1.55), 1.0)
        near_wall = cv2.dilate((sl > 1.15).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0; L = lum(a); lg = np.log(np.maximum(L, .004)); loc = blurb(lg, 40)
        ok = ~near_wall & (nd < .20) & (sl > .16) & (best > .45) & (f < .05) & (w < -30) & (np.abs(lg - loc) < .8) & (r.load('road_sdf')[PAD:-PAD, PAD:-PAD] < -12)
        wn = noise(n, n, 420, 6, 811, False) * 14 + noise(n, n, 95, 6, 812, False) * 5; col = strata(a, h, ok, X, Z, step, 1050.); s = np.empty((n, n, 4), np.float32)
        for j in range(0, n, 512): s[j:j + 512] = col(X[j:j + 512], Z[j:j + 512], h[j:j + 512] + wn[j:j + 512])
        rel = h + wn - navajo_base(X, Z); can = np.dstack([np.interp(rel, COL[:, 0], COL[:, 1 + k]) for k in range(3)]).astype(np.float32); conf = smooth(s[..., 3], -4.5, 1.5)[..., None]; print('  samples', int(ok.sum()), 'wall share', float(wall.mean()), 'confidence on walls', float(conf[wall > .5].mean()))
        rock = np.exp(s[..., :3]); mixk = .62 - .22 * conf; rock = np.exp(np.log(rock) * (1 - mixk) + np.log(can) * mixk) * np.array([1.04, .955, .92], np.float32); del s, can, conf
        # bedding: a random profile over elevation, slightly tilted and warped, cross-bed sets in the Navajo
        rng = np.random.default_rng(5); prof = rng.standard_normal((3, 4000)).astype(np.float32); y = h + wn * .6 + X * .012 - Z * .010; bed = 0
        for k, (per, am) in enumerate(((46., .11), (17., .10), (7., .06))): u = (y / per) % 3990; i = u.astype(np.int32); fr = u - i; fr = fr * fr * (3 - 2 * fr); bed = bed + (prof[k][i] * (1 - fr) + prof[k][i + 1] * fr) * am
        ledge = 1.5 - .9 * smooth(rel, -20, 60)      # strongly layered below the Navajo, massive above
        # varnish and seep streaks: noise in plan is almost constant down a wall, hence vertical streaks; densest under the rim
        st = noise(n, n, 44, 6, 821, False) + .7 * noise(n, n, 20, 6, 822, False); st = st / st.std(); top = cv2.dilate(h, np.ones((15, 15), np.uint8)); depth = np.clip((top - h) / 160, 0, 1.4); streak = smooth(st, .15, 1.3) * (.35 + .65 * np.exp(-depth * 1.2)) * smooth(sl, 1.3, 2.4) * smooth(rel, -40, 60)
        lt = noise(n, n, 70, 6, 823, False); rock *= np.exp(bed * ledge + lt * .13)[..., None]; rock = rock * (1 - .58 * streak[..., None] * np.array([1., .93, .86], np.float32))
        own = np.clip(lg - blurb(lg, 10), -.35, .25) * smooth(best, .3, .7); rock *= np.exp(blur(own, .8) * .30)[..., None]
        # deep, never lit spots off the walls (slot floors): local rock colour, damp and darker
        dark = (1 - smooth(best, .06, .28)) * (1 - veg * .6); k = np.maximum(wall, dark * .9)[..., None]; green = (veg * (1 - smooth(sl, 1.0, 1.6)) * smooth(best, .2, .5))[..., None]; k = k * (1 - green * .75); a = a * (1 - k) + rock * k
        # gentle slopes between: satellite colour, but smeared brightness jumps limited against the strata tone
        # sun-smeared or shadow-tinted ground at the foot of walls: too bright, or bluer than any rock here
        L = lum(a); R = lum(rock); near_w9 = smooth(cv2.dilate(sl, np.ones((13, 13), np.uint8)), .9, 1.4) * (1 - wall); odd = np.maximum(smooth(L / R, 1.0, 1.35), smooth(np.maximum(a[..., 2], .7 * a[..., 1]) / np.maximum(a[..., 0], 1e-3), .72, .90) * smooth(L, .05, .09)); k = blur(near_w9 * odd, .8)[..., None]; a = a + (rock * .8 - a) * k; del near_w9, odd
        L = lum(a); lim = np.clip(L, R * .45, np.maximum(R * 1.35, .02)); q = smooth(cv2.dilate(sl, np.ones((9, 9), np.uint8)), .9, 1.4) * (1 - wall); a *= (1 + (lim / np.maximum(L, 1e-3) - 1) * q)[..., None]; del rock, R, lim, own, streak, bed, top, st, lt
        L = lum(a); lg = np.log(np.maximum(L, .004)); hp = lg - blur(lg, 1.5); hp2 = lg - blur(lg, 5); a *= np.exp(np.clip((.8 * hp + .15 * hp2) * (1 - .8 * wall), -.4, .35))[..., None]; del hp, hp2, lg
        cv = np.clip((h - blur(h, 1.6)) / 2.0, -1, 1); a *= (1 + .13 * cv * smooth(sl, .35, 1.0))[..., None]
        z = blur(rng.standard_normal((n, n), dtype=np.float32), .75); z /= z.std(); a *= np.exp(z * (.09 * f + .04 * (1 - f)))[..., None]
    else:
        L = lum(a); wall = smooth(sl, .8, 1.4)[..., None]; rel = h - navajo_base(np.clip(X, -20000, 20000), np.clip(Z, -20000, 20000)); can = np.dstack([np.interp(rel, COL[:, 0], COL[:, 1 + k]) for k in range(3)]).astype(np.float32); a = a * (1 - wall * .45) + can * wall * .45
    # woodland tone as in the other regions' range, but keep the light, dry look
    m = f > .6; Lf = float(np.median(lum(a)[m])) if m.sum() > 1000 else .06; a *= (1 + (np.clip(.062 / Lf, .5, 1.3) - 1) * np.clip(f * 1.1, 0, 1))[..., None]
    L = lum(a); a = np.where(L[..., None] > .62, a * (.62 / np.maximum(L, .62))[..., None], a); a = np.clip(a, .004, .8)
    # sky light on shaded cream rock: no sandstone is bluer than about 0.7 of its red
    for ch, t0 in ((2, .70), (1, .90)): lim = a[..., 0] * t0; a[..., ch] = np.where((a[..., ch] > lim) & (nd < .28), lim + (a[..., ch] - lim) * .25, a[..., ch])
    # river: silty green-brown water over sand
    rim = 8. if near else 50.; land = fill(a, (w < -rim), [2.5, 6, 20, 60]); mix = smooth(-w, rim * .5, rim * 1.4)[..., None]; a = land + (a - land) * mix; bank = np.array([.27, .185, .115], np.float32); bed = np.array([.115, .095, .058], np.float32); deep = np.array([.055, .060, .040], np.float32); d = np.maximum(w, 0)[..., None]; i = w > 0; a[i] = (bank * np.exp(-d / 3) + bed * (np.exp(-d / 14) - np.exp(-d / 3)) + deep * (1 - np.exp(-d / 14)))[i]
    if near: a = a + (bank - a) * (smooth(w, -7, 0) * .45 * (w <= 0) * (1 - smooth(sl, .4, .9)))[..., None]
    return a.astype(np.float32), dict(forest=round(Lf, 3), med=np.median(a[::4, ::4].reshape(-1, 3), 0).round(3).tolist())

if __name__ == '__main__':
    albedo.base = base; albedo.run(Region('zion'))
