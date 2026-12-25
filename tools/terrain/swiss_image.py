"""Swiss region: SWISSIMAGE (2 m) + swissSURFACE3D on the 6 m grid. swiss_image.py <region> grid | fuse
grid   per epoch linear-light cell means -> si_<k>.npy (uint16, 6e4 = 1.0), canopy height -> chm.npy (mean height of vegetation, share above 3 m)
fuse   sharpens the topographically corrected Sentinel-2 composite c_near with de-shaded SWISSIMAGE detail (keeps c_near0 as input)"""
import cv2
from common import *
from swiss_fetch import Grid
from swiss_height import sampler, cells
PAD = 128
LUT = np.array([v / 12.92 if v < .04045 else ((v + .055) / 1.055) ** 2.4 for v in np.arange(256) / 255.], np.float32)

def grid(r):
    g = Grid(r); N = NEAR_N + 2 * PAD; ks = [k for k in range(9) if os.path.exists(f'{g.dir}/img_{k}.npy')]
    for k in ks:
        M = np.load(f'{g.dir}/img_{k}.npy', mmap_mode='r'); out = np.zeros((3, N, N), np.uint16)
        class L:      # linear light on read
            def __getitem__(s, q): return LUT[M[q]]
        for j, i, s in sampler(g, L()):
            for c in range(3): q = cells(s[..., c]).mean(2); out[c, j:j + q.shape[0], i:i + q.shape[1]] = np.round(q * 6e4)
        r.save(f'si_{k}', out[:, PAD:-PAD, PAD:-PAD]); print('si', k, float((out[:, ::9, ::9].max(0) > 0).mean()), flush=True)
    D = np.load(g.dir + '/dem.npy', mmap_mode='r'); S = np.load(g.dir + '/dsm.npy', mmap_mode='r'); ch = np.zeros((2, N, N), np.float32)
    class C:
        def __getitem__(s, q): a = S[q] - D[q]; return np.where(np.isfinite(a), np.clip(a, -5, 60), 0).astype(np.float32)
    for j, i, s in sampler(g, C()): q = cells(s); ch[0, j:j + q.shape[0], i:i + q.shape[1]] = q.mean(2); ch[1, j:j + q.shape[0], i:i + q.shape[1]] = (q > 3).mean(2)
    r.save('chm', ch); print('canopy', float((ch[1] > .5).mean()))

def fuse(r):
    from detail import smooth, blur
    if not r.has('c_near0'): os.replace(r.work + '/c_near.npy', r.work + '/c_near0.npy')
    S = np.maximum(r.load('c_near0'), 1e-3); wat = r.load('w_sdf')[PAD:-PAD, PAD:-PAD] > -6; SG = 2.5; vis = S[[2, 1, 0]]; s2l = np.log(blur(vis.mean(0), 3.)); num = np.zeros((3,) + s2l.shape, np.float32); den = np.full(s2l.shape, 1e-4, np.float32); lb = lambda a: np.log(np.maximum(a, 1e-4)); top = np.full(s2l.shape, -9, np.float32)
    for k in range(9):
        if not r.has(f'si_{k}'): break
        a = r.load(f'si_{k}').astype(np.float32) / 6e4; have = a.max(0) > 0; m = a.mean(0); d = lb(blur(m, 1.5)) - s2l; sub = (slice(None, None, 7),) * 2; d = d - np.median(d[sub][(have & ~wat)[sub]])
        d = d - .6 * blur(np.clip(d, -.4, .4), 60)      # exposure of the flight strip
        sh = 1 - smooth(d, -1.25, -.55); hi = smooth(d, .55, 1.1); blue = smooth(lb(blur(a[2], 1.)) - lb(blur(a[0], 1.)), .35, .65); lit = np.clip(1 - sh - hi, 0, 1); top = np.maximum(top, np.where(have & (blue < .3), d, -9)); sh = np.maximum(sh, lit * blue); lit = lit * (1 - blue)      # cast shadow in this flight / late snow or cloud / usable
        w = have * (lit ** 2 + .02) * (5. if k == 0 else 1.); print('epoch', k, 'cover %.3f shadow %.3f snow or cloud %.3f' % (have.mean(), (sh * have).mean(), (hi * have).mean()), flush=True)
        # local mean taken inside the same illumination class: no halos along shadow edges
        cl = [np.maximum(q, 0) * have for q in (lit, sh, hi)]; bl = [blur(q, SG) for q in cl]
        for c in range(3):
            v = np.maximum(a[c], 2e-3); base = sum(q * lb(blur(v * q, SG) / np.maximum(g, 1e-3)) for q, g in zip(cl, bl)); num[c] += w * np.clip(lb(v) - base, -1.2, 1.1) * have
        den += w; del cl, bl, a
    # over-corrected satellite brightness (terrain edges): no unshaded flight shows the spot nearly as bright
    fix = blur(np.where(top > -8, np.clip(np.minimum(top + .35, 0) * .85, -.7, 0), 0).astype(np.float32), 2.); print('toned down', float((fix < -.1).mean()))
    D = num / den; L = D.mean(0); D = L + .7 * (D - L); out = r.load('c_near0')
    for q, c in ((2, 0), (1, 1), (0, 2)): b = blur(out[q], SG); out[q] = np.where(wat | (b <= 0), out[q], b * np.exp(np.clip(D[c], -1.0, .9) + fix))
    r.save('c_near', out); r.save('si_detail', L.astype(np.float16)); print('detail std', D.std((1, 2)))

if __name__ == '__main__': dict(grid=grid, fuse=fuse)[sys.argv[2]](Region(sys.argv[1]))
