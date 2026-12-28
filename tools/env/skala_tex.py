"""Skalní stěny ve 4K -> game/textures/stena_<jméno>_{ah,nr}.webp a stena.json. Skeny Poly Haven (CC0).
Balení jako terrain_tex.py: ah = barva a výška, nr = normála, drsnost a zakrytí."""
import terrain_tex as T, ph, json, os, sys, numpy as np
from PIL import Image
T.N = 4096; ph_tex = ph.tex; ph.tex = lambda a: ph_tex(a, res='4k')
T.YY = T.XX = None
SRC = [('kvadry', 'marble_cliff_06', .30, [1.0, .99, .965], 36.0, .95), ('lomy', 'marble_cliff_02', .22, [1.0, .985, .955], 27.0, 1.0)]
info = {}
for nm, src, sat, tint, size, con in SRC:
    L = T.equalise(T.load(src), sat, tint, .27, 520, .85, con)
    # výška: snímek nese jen drobný tvar, hrubé prohnutí celé plochy by se při opakování prozradilo
    h = L['h']; h = h - T.wblur(h, 700) * .8; h = T.norm01(h, .3, 99.7)
    rgb = np.clip(T.l2s(L['c']) * 255 + .5, 0, 255).astype(np.uint8)
    Image.fromarray(np.dstack([rgb, (h * 255 + .5).astype(np.uint8)])).save(f'{T.OUT}/stena_{nm}_ah.webp', quality=93, alpha_quality=95, method=4, exact=True)
    n = L['n']; n = n / np.linalg.norm(n, axis=-1, keepdims=True); q = np.clip(np.round(n[..., :2] * 63) * 2 + 128, 0, 255).astype(np.uint8)
    Image.fromarray(np.dstack([q[..., 0], q[..., 1], T.dither(L['r'], 4, 3), T.dither(L['ao'], 5, 4)])).save(f'{T.OUT}/stena_{nm}_nr.webp', lossless=True, quality=70, method=3, exact=True)
    info[nm] = dict(zdroj=src, mean_linear=[round(float(x), 4) for x in L['c'].mean((0, 1))], tile_m=size, vyska=round(float(h.mean()), 3))
    print(nm, info[nm], h.std(), np.abs(n[..., :2]).mean(), [os.path.getsize(f'{T.OUT}/stena_{nm}_{k}.webp') / 1e6 for k in ('ah', 'nr')], flush=True)
json.dump(info, open(T.OUT + '/stena.json', 'w'), indent=1)
