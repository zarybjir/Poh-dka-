"""Numeric validation of one finished region, reading only the delivered files: check.py <region>"""
import sys, struct, json, os, math; import numpy as np, cv2, zstandard
from common import OUT
from PIL import Image
rid = sys.argv[1]; p = f'{OUT}/{rid}/'; m = json.load(open(p + 'meta.json')); lo, hi = m['h_min'], m['h_max']; bad = 0
def ck(name, ok, info=''):
    global bad; bad += not ok; print('ok  ' if ok else 'FAIL', name, info)
def grid(f, n):
    v = np.frombuffer(zstandard.ZstdDecompressor().decompress(open(p + f, 'rb').read()), '<u2'); ck(f, v.size == n * n, v.size); v = v.reshape(n, n); return v, lo + v.astype(np.float32) / 65535 * (hi - lo)
_, h = grid('height.zst', 4096); _, f = grid('far_height.zst', 2048); _, wl = grid('water_level.zst', 1024); fr, fwl = grid('far_water_level.zst', 1024)
for nm, n in (('albedo.webp', 4096), ('far_albedo.webp', 2048), ('masks.png', 4096), ('far_masks.png', 2048)):
    im = Image.open(p + nm); ck(nm, im.size == (n, n), im.mode)
k = cv2.imread(p + 'masks.png', -1); ck('masks RGBA', k.shape[2] == 4); wsd = (k[..., 0].astype(np.float32) / 255 - .5) * 96; road = (k[..., 3].astype(np.float32) / 255 - .5) * 48; forest = k[..., 2]
fk = cv2.imread(p + 'far_masks.png', -1); fw = fk[..., 0] > 127
W = cv2.resize(wl, (4096, 4096), interpolation=cv2.INTER_LINEAR); wet = wsd > 2; dry = (wsd < -2) & (wsd > -40)
ck('near water bed below level', (h[wet] < W[wet]).mean() > .995, round(float((h[wet] < W[wet]).mean()), 4)); print('     near shore band below level (flood risk)', round(float((h[dry] < W[dry]).mean()), 4))
B = cv2.resize(fwl, (2048, 2048), interpolation=cv2.INTER_LINEAR); fl = f < B; print('     far wet', int(fw.sum()), 'false flood', int((fl & ~fw).sum()), 'missed', int((~fl & fw).sum()), 'nonzero share', round(float((fr > 0).mean()), 3))
ck('far flood', (fl & ~fw).sum() < .01 * max(fw.sum(), 1) and (~fl & fw).sum() < .02 * max(fw.sum(), 1))
s = cv2.resize(h, (512, 512), interpolation=cv2.INTER_AREA); g = f[768:1280, 768:1280]; d = s - g; print('     near-far height diff: median %.2f p95 %.1f' % (np.median(d), np.percentile(abs(d), 95)))
e = np.concatenate([abs(d[0]), abs(d[-1]), abs(d[:, 0]), abs(d[:, -1])]); ck('seam height', np.percentile(e, 95) < 15, 'p95 %.1f max %.1f' % (np.percentile(e, 95), e.max()))
a, b = (np.asarray(Image.open(p + q).convert('RGB').resize((n, n), Image.BOX)).astype(np.float32) for q, n in (('albedo.webp', 512), ('far_albedo.webp', 2048))); c = b[768:1280, 768:1280]; print('     near-far albedo mean', a.mean((0, 1)).round(1), c.mean((0, 1)).round(1)); ck('albedo tone', abs(a.mean((0, 1)) - c.mean((0, 1))).max() < 4)
r = open(p + 'buildings.bin', 'rb').read(); n = struct.unpack('<i', r[:4])[0]; B = np.frombuffer(r[4:], '<f4').reshape(-1, 7); ck('buildings.bin', n == len(B) == m['buildings'] and np.isfinite(B).all() and abs(B[:, :2]).max() < 12288, (n, 'len %.0f-%.0f h %.1f-%.1f' % (B[:, 2].min(), B[:, 2].max(), B[:, 5].min(), B[:, 5].max()), np.bincount(B[:, 6].astype(int)).tolist()))
q = lambda A, x, z: A[min(max(int((z + 12288) / 6), 0), 4095), min(max(int((x + 12288) / 6), 0), 4095)]; print('     buildings standing in water', sum(q(wsd, x, z) > 3 for x, z in B[:, :2]))
A = m['airfield']; t = math.radians(A['heading']); u = np.array([math.sin(t), -math.cos(t)]); v = np.array([-u[1], u[0]]); P = [np.array([A['x'], A['z']]) + u * i + v * j for i in np.arange(-425, 426, 6) for j in np.arange(-20, 21, 5)]
hh = np.array([q(h, *w) for w in P]); ck('airfield flat', np.ptp(hh) < .5 and abs(hh.mean() - A['elevation']) < .5, 'range %.2f' % np.ptp(hh)); ck('airfield clear', max(q(forest, *w) for w in P) < 20 and max(q(wsd, *w) for w in P) < 0, 'forest %d water %.0f road %.0f' % (max(q(forest, *w) for w in P), max(q(wsd, *w) for w in P), max(q(road, *w) for w in P)))
for o in (1, -1):   # climb-out: obstacle angle along both runway directions
    c = np.array([A['x'], A['z']]); an = max(math.degrees(math.atan2(q(h, *(c + u * o * (425 + i))) - A['elevation'], i)) for i in range(60, 3000, 30)); print('     climb-out dir', o, 'max obstacle angle %.1f deg' % an)
for w in m['scenic']: print('     scenic', w['name'], w['heading'], w['ground'], w.get('surface'))
sz = {x: round(os.path.getsize(p + x) / 1e6, 2) for x in sorted(os.listdir(p))}; print('     MB', sz, 'total', round(sum(sz.values()), 1)); print('RESULT', rid, 'failures', bad)
