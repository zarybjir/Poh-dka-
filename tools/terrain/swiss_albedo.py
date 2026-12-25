"""Swiss region: masks and base colour on top of masks.py / albedo.py. swiss_albedo.py <region> masks | albedo
masks    forest from the measured canopy (swissSURFACE3D - swissALTI3D) and NDVI, none above 50 deg of slope
albedo   albedo.base on the SWISSIMAGE-sharpened composite, then: bare rock without any green cast, stretched pixels on walls replaced
         by the tone of exposed limestone near by, own fine relief kept"""
import cv2
from common import *
from detail import smooth, blur, noise
import masks, albedo
PAD = 128
GAIN, SNOWLINE = {'eiger': 1.28}, {'eiger': 2750.}
def slope_deg(h, step, s): return np.degrees(np.arctan(np.hypot(*np.gradient(blur(h, s), step))))
def ndvi(c): return (c[3] - c[2]) / (c[3] + c[2] + 1e-3)

_forest = masks.forest
def forest(r, near, c, snow):
    h = r.load('h_final')[PAD:-PAD, PAD:-PAD] if near else r.load('far_final'); st = 6. if near else 48.; sl = slope_deg(h, st, 1.0 if near else .5)
    cut = 1 - smooth(np.maximum(sl, np.degrees(np.arctan(np.hypot(*np.gradient(h, st))))), 42, 49)
    if not near: return _forest(r, near, c, snow) * (1 - smooth(sl, 38, 48))
    ch = r.load('chm')[:, PAD:-PAD, PAD:-PAD]; share = blur(ch[1], .8); tall = blur(ch[0], 1.2); v = ndvi(np.maximum(r.load('c_near0', 'r'), 1e-3)); v = blur(v, 1.)
    e = smooth(share, .18, .55) * smooth(v, .38, .56) * cut * (1 - np.clip(snow * 2, 0, 1)); d = np.clip(.45 + .55 * smooth(share, .3, .95), 0, 1) * (.75 + .25 * smooth(tall, 4, 14))
    e = cv2.morphologyEx(e.astype(np.float32), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); print('  canopy forest', round(float((e * d).mean()), 3)); return e * d * np.minimum(cut * 2, 1)

_base = albedo.base
def base(r, near):
    a, i = _base(r, near); t = 'near' if near else 'far'; h = r.load('h_final')[PAD:-PAD, PAD:-PAD] if near else r.load('far_final'); step = 6. if near else 48.; sl = slope_deg(h, step, 1.0 if near else .6); s = 1. if near else .35
    c = np.maximum(np.asarray(r.load('c_near0' if near else 'c_far', 'r')), 1e-3); v = blur(ndvi(c), 1.); g = r.load('m_glacier' if near else 'far_glacier'); sn = np.maximum(g, smooth(r.load(f'c_{t}_snow'), .4, .8) * smooth(h, 2400, 2700)); f = r.load('m_forest' if near else 'far_forest')
    w = r.load('w_sdf')[PAD:-PAD, PAD:-PAD] if near else r.load('far_w_sdf'); L = albedo.lum(a); k = np.array([1.03, 1.0, .945], np.float32)
    # 1. no green or blue cast on rock: bare by NDVI, or too steep for turf
    k0, k1 = (50, 60) if near else (38, 50); bare = 1 - smooth(v, .30, .48); rock = np.maximum(bare * smooth(sl, 8, 25), smooth(sl, k0, k1) * (1 - .35 * smooth(v, .6, .75)))
    if near: q = r.load('si_0', 'r'); gb = blur(np.asarray(q[1]).astype(np.float32), 1.5) / np.maximum(blur(np.asarray(q[2]).astype(np.float32), 1.5), 200); rock = np.maximum(rock, (1 - smooth(gb, 1.12, 1.42)) * smooth(sl, 36, 45)); del q, gb      # aerial colour tells grey rock from turf in shade as well
    rock = np.maximum(rock, smooth(L, .105, .16) * smooth(sl, 24, 33) * (.9 if near else 0))      # pale green talus and cliff rims are mixed pixels
    rock = rock * (1 - sn) * (w < -8) * (1 - np.clip(f * 1.5, 0, 1)); rock = blur(rock.astype(np.float32), .8)
    neu = L[..., None] * k; hue = a * .25 + neu * .75; hue[..., 1] = np.minimum(hue[..., 1], hue[..., 0]); a += (hue - a) * smooth(rock, 0, .7)[..., None]
    # 2. walls: tone of lit exposed rock near by (stretched pixels carry smeared meadow, forest or shadow colours)
    lit = ((v < .30) & (sl > 28) & (sl < 56) & (sn < .1) & (w < -12) & (r.load(f'c_{t}_best') > .3) & (L > .03)).astype(np.float32); lg = np.log(np.maximum(L, .004)); num = 0; den = 1e-9
    for sg, cf in ((40, 1.), (120, .05), (400, .002)): num = num + albedo.blurb(lg * lit, sg * s) * cf; den = den + albedo.blurb(lit, sg * s) * cf
    m = float(np.median(L[lit > 0])); ref = np.clip(np.exp((num + 1e-6 * math.log(m)) / (den + 1e-6)), m * .6, m * 1.5); wall = smooth(sl, 54, 66) * (1 - sn * .8) * (w < -8) if near else smooth(sl, 46, 58) * (1 - sn)
    own = np.clip(lg - albedo.blurb(lg, 6 * s), -.5, .4) * (.7 - .42 * smooth(sl, 56, 70))      # a 6 m cell covers 15 m and more of a wall: strong contrast would read as vertical bars
    if near: own = own + noise(4096, 4096, 45, 6, 611, False) * .10 + noise(4096, 4096, 160, 6, 612, False) * .14
    T = (ref * .92 * np.exp(own))[..., None] * k; a += (T - a) * (wall * .85)[..., None]
    ro = rock > .7; i['rock'] = np.median(a[ro], 0).round(3).tolist(); i['green_rock_share'] = round(float((a[ro][:, 1] > a[ro][:, 0] * 1.02).mean()), 4); i['ref'] = round(m, 3); return a.astype(np.float32), i

if __name__ == '__main__':
    r = Region(sys.argv[1]); albedo.GAIN.update(GAIN); masks.forest, albedo.base = forest, base
    if sys.argv[2] == 'masks': masks.run(r)
    else: albedo.run(r)
