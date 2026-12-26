"""Mesta, krok 4: barva zeme (16384², 1,5 m), masky, vzdaleny snimek a svetelna mapa.
zem_0..7.bin (WebP) = 8 dilu 8192 x 4096 (po radcich), far_albedo.webp 2048², masks.png 4096² (R stromy, G pisek, B voda SDF, A zpevneno), svetelna.webp 2048² (odmocnina ozareni)"""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'terrain'))
import cv2, shapely, pickle, collections
from common import *
from teren import clip
BN = 16384; ST = NEAR_SIZE / BN
rng = np.random.default_rng(1)

def noise(n, cell, seed):
    m = 4096; k = max(int(m / cell), 4); g = np.random.default_rng(seed).random((k, k), dtype=np.float32); g = np.pad(g, 4, mode='wrap'); b = 4 * m // k   # opakuje se po 6 km
    a = cv2.resize(g, (round(m * (k + 8) / k),) * 2, interpolation=cv2.INTER_CUBIC); o = (a.shape[0] - m) // 2; return a[o:o + m, o:o + m]
def paint(img, g, col):
    q = lambda c: np.round(((np.asarray(c)[:, :2] + NEAR_SIZE / 2) / ST - .5) * 16).astype(np.int32)
    for p in shapely.get_parts(g):
        if p.geom_type == 'Polygon' and not p.is_empty: cv2.fillPoly(img, [q(p.exterior.coords)] + [q(i.coords) for i in p.interiors], col, cv2.LINE_8, 4)
def srgb(l): l = np.clip(l, 0, 1); return np.where(l < .0031308, l * 12.92, 1.055 * l ** (1 / 2.4) - .055)
def lin(s): return np.where(s < .04045, s / 12.92, ((s + .055) / 1.055) ** 2.4)

def s2_tone(rid, a):
    """Odrazivost Sentinel-2 (B,G,R) -> linearni barva pro hru."""
    k = 1.0 if rid == 'dubaj' else 1.15
    c = np.clip(a[::-1] - np.array([.004, .006, .010], np.float32)[:, None, None], 0, 1) * k
    return np.moveaxis(c, 0, -1)

def naip(r):
    """Slozi snimky stazene skriptem naip.py do mrizky 1,5 m; vraci RGBN uint8 a masku."""
    D = WORK + '/naip/'
    if not os.path.exists(D + 'meta.json'): return None, None
    x0, y0, x1, y1, N, P = json.load(open(D + 'meta.json')); T = Transformer.from_crs(r.crs, 'EPSG:3857', always_xy=True); out = np.zeros((BN, BN, 4), np.uint8); ok = np.zeros((BN, BN), np.uint8)
    from PIL import Image
    M = np.zeros((N * P, N * P, 4), np.uint8); h = np.zeros((N, N), np.uint8)
    for j in range(N):
        for i in range(N):
            f = f'{D}{i}_{j}.tif'
            if os.path.exists(f): M[j * P:(j + 1) * P, i * P:(i + 1) * P] = np.asarray(Image.open(f)); h[j, i] = 1
    c = axis(BN, NEAR_SIZE); lat = np.linspace(0, BN - 1, 129); cc = np.interp(lat, np.arange(BN), c); X, Y = T.transform(*np.meshgrid(cc, -cc))
    U = ((X - x0) / (x1 - x0) * N * P - .5).astype(np.float32); V = ((y1 - Y) / (y1 - y0) * N * P - .5).astype(np.float32)
    for j in range(0, BN, 1024):
        gx = (np.arange(BN) / (BN - 1) * 128).astype(np.float32); gy = ((np.arange(j, j + 1024)) / (BN - 1) * 128).astype(np.float32); mx, my = np.meshgrid(gx, gy); u, v = cv2.remap(U, mx, my, cv2.INTER_LINEAR), cv2.remap(V, mx, my, cv2.INTER_LINEAR)
        r0, r1 = max(int(v.min()) - 4, 0), min(int(v.max()) + 5, N * P); r1 = max(r1, r0 + 1)
        for a in range(0, BN, 8192): out[j:j + 1024, a:a + 8192] = cv2.remap(M[r0:r1], u[:, a:a + 8192], v[:, a:a + 8192] - r0, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        ok[j:j + 1024] = cv2.remap(h, (u / P - .5).round(), (v / P - .5).round(), cv2.INTER_NEAREST)
    return out, ok

GREEN = {'park', 'grass', 'garden', 'pitch', 'golf_course', 'fairway', 'green', 'rough', 'meadow', 'cemetery', 'recreation_ground', 'nature_reserve', 'state_park', 'orchard', 'playground', 'farmland', 'grave_yard', 'national_park'}
def main(rid):
    t0 = time.time(); r = Region(rid); ny = rid == 'newyork'; S = s2_tone(rid, r.load('s2_rgb_near')); S = np.nan_to_num(S, nan=.1).astype(np.float32); nir = r.load('s2_nir_near'); red = r.load('s2_rgb_near')[2]
    ndvi = np.nan_to_num((nir - red) / np.maximum(nir + red, .02)); sdw = r.load('water_sdf'); V = pickle.load(open(r.work + '/vol.pkl', 'rb')); B = np.load(r.work + '/bld.npz'); K = pickle.load(open(r.work + '/cesty.pkl', 'rb'))
    # --- tridy zeme: 0 nic, 1 zelen, 2 sportovni plocha, 3 parkoviste/beton, 4 pisek, 5 bazen, 6 namesti, 7 letiste, 8 staveniste
    cl = np.zeros((BN, BN), np.uint8); U = clip(ov_load(r, 'land_use'), 12288); U.sort(key=lambda q: -q[1].area)
    for x, g in U:
        c = x['class']
        if c in GREEN: paint(cl, g, 2 if c == 'pitch' else 1)
        elif c in ('pedestrian', 'plaza'): paint(cl, g, 6)
        elif c in ('industrial', 'commercial', 'retail', 'railway'): paint(cl, g, 3)
        elif c in ('construction', 'brownfield', 'bunker', 'greenfield', 'beach'): paint(cl, g, 8 if ny else 4)
    for x, g in clip(ov_load(r, 'infrastructure'), 12288):
        c = x['class']
        if c in ('parking',): paint(cl, g, 3)
        elif c in ('pier', 'breakwater', 'platform', 'bridge'): paint(cl, g, 6)
        elif c in ('apron', 'runway', 'taxiway', 'helipad'): paint(cl, g, 7)
    for x, g in clip(ov_load(r, 'water'), 12288):
        if x['class'] in ('swimming_pool', 'reflecting_pool'): paint(cl, g, 5)
    print(rid, 'tridy', np.bincount(cl.ravel()).tolist(), round(time.time() - t0), 's', flush=True)
    road = np.zeros((BN, BN), np.uint8)       # 1 chodnik, 2 vozovka, 3 trat
    for ps in (1, 2):
        for p, w, c, rail, tu in K['pc']:
            if tu: continue
            q = np.round(((p + NEAR_SIZE / 2) / ST - .5) * 16).astype(np.int32); city = c in ('primary', 'secondary', 'tertiary', 'residential', 'unclassified')
            if ps == 1 and city and not rail: cv2.polylines(road, [q], False, 1, max(int((w + 7.5) / ST), 1), cv2.LINE_8, 4)
            if ps == 2: cv2.polylines(road, [q], False, 3 if rail else 2, max(int(round(w / ST)), 1), cv2.LINE_8, 4)
    roof = np.zeros((BN, BN), np.int32); h15 = np.zeros((BN, BN), np.uint8); od = np.argsort(V['v1'], kind='stable')
    for k in od:
        q = [np.round(((shapely.get_coordinates(V['vg'][k].exterior) + NEAR_SIZE / 2) / ST - .5) * 16).astype(np.int32)]; cv2.fillPoly(roof, q, int(V['vi'][k]) + 1, cv2.LINE_8, 4); cv2.fillPoly(h15, q, int(min(max(V['v1'][k], 1), 255)), cv2.LINE_8, 4)
    print('strechy', round(time.time() - t0), 's', flush=True)
    A, okA = naip(r) if ny else (None, None)
    # snimky z ruznych dnu a statu maji jiny zavoj: hrube barvy se srovnaji podle druzice
    if A is not None:
        v5 = cv2.resize((okA > 0).astype(np.float32), (512, 512), interpolation=cv2.INTER_AREA); a5 = lin(cv2.resize(A[..., :3], (512, 512), interpolation=cv2.INTER_AREA).astype(np.float32) / 255); s5 = cv2.resize(S, (512, 512), interpolation=cv2.INTER_AREA); m5 = (v5 > .99).astype(np.float32)[..., None]
        bl = lambda q: cv2.GaussianBlur(q, (0, 0), 4); w5 = bl(m5[..., 0])[..., None] + 1e-4; ratio = np.clip((bl(s5 * m5) / w5 + .004) / (bl(a5 * m5) / w5 + .004), .4, 2.2).astype(np.float32); print('pomer barev', ratio[m5[..., 0] > 0].mean(0), flush=True)
    # kde stoji vysoke domy, je letecky snimek nakloneny a zem se kresli z mapy
    if ny: tl = cv2.GaussianBlur(cv2.dilate((cv2.resize((h15 > 45).astype(np.float32), (2048, 2048), interpolation=cv2.INTER_AREA) > .02).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15))).astype(np.float32), (0, 0), 2)
    rt = {0: (.115, .11, .105), 1: (.50, .50, .49), 2: (.30, .29, .28), 3: (.12, .105, .095), 4: (.34, .17, .10), 5: (.40, .41, .41), 6: (.44, .39, .31)}
    rc = np.array([rt[int(q)] for q in B['rf']], np.float32) * (.65 + .7 * np.random.default_rng(4).random(len(B['rf']), dtype=np.float32))[:, None]; rc = np.r_[np.zeros((1, 3), np.float32), rc]
    n1, n2, n3 = noise(BN, 3, 1), noise(BN, 14, 2), noise(BN, 90, 3); mean = np.zeros((len(B['X']) + 1, 3)); cnt = np.zeros(len(B['X']) + 1); out = np.zeros((BN, BN, 3), np.uint8); trees = np.zeros((NEAR_N, NEAR_N), np.float32); hard = np.zeros((NEAR_N, NEAR_N), np.float32); sand = np.zeros((NEAR_N, NEAR_N), np.float32)
    for j in range(0, BN, 1024):
        s = slice(j, j + 1024); my, mx = np.mgrid[j:j + 1024, 0:BN].astype(np.float32); mx = (mx + .5) / 4 - .5; my = (my + .5) / 4 - .5
        low = np.stack([np.concatenate([cv2.remap(S[..., q], mx[:, a:a + 8192], my[:, a:a + 8192], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE) for a in (0, 8192)], 1) for q in range(3)], -1)
        nd = np.concatenate([cv2.remap(ndvi, mx[:, a:a + 8192], my[:, a:a + 8192], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE) for a in (0, 8192)], 1); a1, a2, a3 = (np.tile(q_[j % 4096:j % 4096 + 1024], (1, 4)) for q_ in (n1, n2, n3)); c, q, R = cl[s], road[s], roof[s]
        nz = (a1 * .5 + a2 * .5)[..., None]; col = low * (.78 + .44 * nz)
        if not ny:        # Dubaj: pisek, dlazdene dvory a zahrady
            g = (c == 1) | (nd > .22); gg = np.array([.055, .085, .028], np.float32) * (.6 + .9 * nz); k = np.clip((nd - .06) * 5, 0, 1); k = np.where(c == 1, np.maximum(k, .55), k) * (a2 > .30); col = col * (1 - k[..., None]) + gg * k[..., None]
        syn = col.copy()
        def put(m, rgb, v=.35): syn[m] = (np.array(rgb, np.float32) * (1 - v / 2 + v * nz))[m]
        if ny:
            syn[:] = np.array([.20, .195, .185], np.float32) * (.7 + .6 * nz) * (.85 + .3 * a3[..., None]); m = (c == 1); k = np.clip(.35 + a2, 0, 1)[..., None]; syn[m] = (np.array([.055, .08, .025], np.float32) * (.6 + .8 * nz) * k + low * (1 - k))[m]
        put(c == 2, (.045, .12, .04)); put(c == 3, (.17, .165, .16) if ny else (.24, .22, .19)); put(c == 6, (.33, .32, .30) if ny else (.46, .41, .33), .2); put(c == 7, (.26, .26, .25), .2); put(c == 8, (.33, .27, .20)); put(c == 4, (.50, .40, .27))
        if ny:
            use = (A[s][..., :3].any(-1) & (okA[s] > 0)) if A is not None else np.zeros(R.shape, bool)
            if A is not None:
                ph = lin(A[s][..., :3].astype(np.float32) / 255) * cv2.resize(ratio[j // 32:(j + 1024) // 32], (BN, 1024), interpolation=cv2.INTER_LINEAR); l = ph.mean(-1); nd2 = (A[s][..., 3].astype(np.float32) - A[s][..., 0]) / np.maximum(A[s][..., 3].astype(np.float32) + A[s][..., 0], 8); shd = np.clip((.055 - l) / .05, 0, 1)[..., None]; ph = ph * (1 + 1.3 * shd) * 1.02    # stiny ve snimku zesvetlit
                w = cv2.resize(tl[j // 8:(j + 1024) // 8], (BN, 1024), interpolation=cv2.INTER_LINEAR); w = np.where(use, 1 - np.clip(w * 1.3, 0, 1), 0); w = np.where((c == 1) & use & (h15[s] < 1), np.maximum(w, .85), w)[..., None]; col = ph * w + syn * (1 - w)
                m = use & (R > 0) & (w[..., 0] > .8); id_ = R[m]; np.add.at(mean, id_, ph[m]); np.add.at(cnt, id_, 1)
            else: col = syn; w = np.zeros(R.shape + (1,), np.float32)
            rr = rc[R] * (.85 + .3 * nz); mm = (R > 0) & (w[..., 0] < .8); col[mm] = rr[mm]
        else:
            col = np.where(((c > 1) & (c != 5))[..., None], syn, col); rr = rc[R] * (.85 + .3 * nz); k = np.clip(low / np.maximum(low.mean(-1, keepdims=True), .01), .7, 1.4); mm = R > 0; col[mm] = (rr * k)[mm]
        w_ = w[..., 0] if ny else 0; e = (R == 0) & (q == 1) & (w_ < .5 if ny else True); col[e] = (np.array([.30, .29, .275] if ny else [.40, .36, .29], np.float32) * (.85 + .3 * nz))[e]; e = (R == 0) & (q == 2); col[e] = (np.array([.085, .085, .087] if ny else [.13, .125, .118], np.float32) * (.8 + .4 * nz))[e]
        e = (R == 0) & (q == 3); col[e] = (np.array([.16, .14, .125], np.float32) * (.7 + .6 * nz))[e]; e = c == 5; col[e] = np.array([.06, .30, .36], np.float32)
        out[s] = (srgb(col) * 255 + .5).astype(np.uint8)
        # stromy
        if ny and A is not None: tr = np.where(use, np.clip((nd2 - .13) * 7, 0, 1) * (l < .16) * (w[..., 0] > .5), 0); tr = np.where((c == 1) & ~use, np.clip((nd - .35) * 3.5, 0, .9) * (a2 > .3), tr)
        elif ny: tr = np.where(c == 1, np.clip((nd - .35) * 3.5, 0, .9) * (a2 > .3), np.clip((nd - .45) * 3, 0, .7) * (a2 > .45))
        else: tr = np.clip((nd - .16) * 3, 0, .6) * (a2 > .5)
        tr = np.where((R > 0) | (q >= 2) | (c == 2) | (c == 7), 0, tr); d4 = lambda a: a.reshape(256, 4, NEAR_N, 4).mean((1, 3)); trees[j // 4:j // 4 + 256] = d4(tr.astype(np.float32)); hard[j // 4:j // 4 + 256] = d4(((q > 0) | (R > 0) | np.isin(c, (3, 6, 7))).astype(np.float32)); sand[j // 4:j // 4 + 256] = d4(((c == 4) | ((c == 0) & (q == 0) & (R == 0) & (not ny))).astype(np.float32) * np.clip(1 - nd * 5, 0, 1))
        del my, mx, low, nd, col, syn, rr
        if j % 4096 == 0: print(j, round(time.time() - t0), 's', flush=True)
    # poulicni stromy v Manhattanu
    for i in range(8): y, x = i // 2, i % 2; cv2.imencode('.webp', cv2.cvtColor(out[y * 4096:(y + 1) * 4096, x * 8192:(x + 1) * 8192], cv2.COLOR_RGB2BGR), [cv2.IMWRITE_WEBP_QUALITY, 82])[1].tofile(f'{r.out}/zem_{i}.bin')
    print('zem', round(sum(os.path.getsize(f'{r.out}/zem_{i}.bin') for i in range(8)) / 1e6, 1), 'MB', round(time.time() - t0), 's', flush=True)
    enc = lambda d, k: np.clip(127.5 + d / k * 127.5, 0, 255).astype(np.uint8)
    trees[sdw > -4] = 0; q17 = lambda a: (np.round(np.clip(cv2.GaussianBlur(a, (0, 0), .8), 0, 1) * 15) * 17).astype(np.uint8); ma = np.stack([q17(trees), q17(sand), enc(sdw, 48), q17(hard)], -1); cv2.imwrite(f'{r.out}/masks.png', cv2.cvtColor(ma, cv2.COLOR_RGBA2BGRA), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    f = s2_tone(rid, np.nan_to_num(r.load('s2_rgb_far'), nan=.05)); n0 = int((FAR_SIZE - NEAR_SIZE) / 2 / 48); sm = lin(cv2.resize(out, (512, 512), interpolation=cv2.INTER_AREA).astype(np.float32) / 255); f[n0:n0 + 512, n0:n0 + 512] = sm; cv2.imwrite(f'{r.out}/far_albedo.webp', cv2.cvtColor((srgb(f) * 255).astype(np.uint8), cv2.COLOR_RGB2BGR), [cv2.IMWRITE_WEBP_QUALITY, 88])
    cv2.imwrite(f'{WORK}/../out/zem_{rid}.jpg', cv2.cvtColor(cv2.resize(out, (1400, 1400), interpolation=cv2.INTER_AREA), cv2.COLOR_RGB2BGR))
    if cnt.any(): np.save(r.work + '/roof_mean.npy', np.where(cnt[1:, None] > 6, mean[1:] / np.maximum(cnt[1:, None], 1), -1).astype(np.float32))
    # --- svetelna mapa: ozareni ulic (teple lampy), obchodni tridy, rozptyl ---
    L = np.zeros((2048, 2048, 3), np.float32); P = K['pts']; i = ((P[:, 0] + 12288) / 12).astype(int).clip(0, 2047); jx = ((P[:, 2] + 12288) / 12).astype(int).clip(0, 2047)
    for k, c in ((0, (1., .62, .30) if ny else (1., .74, .46)), (1, (1.5, 1.05, .62) if ny else (1.7, 1.45, 1.1))): m = P[:, 3] == k; [np.add.at(L[..., q], (jx[m], i[m]), c[q]) for q in range(3)]
    d = np.zeros((2048, 2048), np.float32); m = (B['H'] > 28); np.add.at(d, (((B['Z'][m] + 12288) / 12).astype(int).clip(0, 2047), ((B['X'][m] + 12288) / 12).astype(int).clip(0, 2047)), np.minimum(B['H'][m] * np.sqrt(B['A'][m]) / 2500, 4))
    d = cv2.GaussianBlur(d, (0, 0), 3); L = cv2.GaussianBlur(L, (0, 0), 1.3) * 1.6 + cv2.GaussianBlur(L, (0, 0), 9) * .35 + d[..., None] * np.array([1.0, .86, .66], np.float32) * 1.4
    if ny:   # Times Square
        X, Z = r.from_ll(-73.9855, 40.7580); yy, xx = np.mgrid[0:2048, 0:2048]; q = np.exp(-(((xx - (X + 12288) / 12) / 14) ** 2 + ((yy - (Z + 12288) / 12) / 26) ** 2)); L += q[..., None].astype(np.float32) * np.array([3.4, 3.2, 3.8], np.float32)
    print('svetlo prumer', L.mean((0, 1)), 'max', L.max()); cv2.imwrite(f'{r.out}/svetelna.webp', cv2.cvtColor((np.sqrt(np.clip(L / 6, 0, 1)) * 255).astype(np.uint8), cv2.COLOR_RGB2BGR), [cv2.IMWRITE_WEBP_QUALITY, 92]); print(rid, 'HOTOVO', round(time.time() - t0), 's', flush=True)
if __name__ == '__main__':
    for rid in sys.argv[1:] or CITY: main(rid)
