"""Last step: coarser quantisation of noisy PNGs (invisible under foliage/smoke noise) to keep the repository small. Idempotent."""
import os, sys, numpy as np, cv2
T = os.path.dirname(os.path.abspath(__file__))+'/../../game/textures/'
# file: (levels rgb, levels alpha)
L = {'tree_mid_albedo': (63, 31), 'tree_mid_snow_albedo': (51, 31), 'tree_mid_normal': (42, 15), 'ice_frost': (85, 63), 'explosion_atlas': (73, 85), 'smoke_atlas': (63, 85), 'smoke_atlas_b': (51, 85)}
for n, (c, a) in L.items():
    p = T+n+'.png'
    if not os.path.exists(p): continue
    im = cv2.imread(p, cv2.IMREAD_UNCHANGED).astype(np.float32); s = os.path.getsize(p); f = lambda x, k: np.round(x/255*k)/k*255
    im[..., :3] = f(im[..., :3], c); im[..., 3] = f(im[..., 3], a); ok, b = cv2.imencode('.png', np.round(im).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); open(p+'.part', 'wb').write(b.tobytes()); os.replace(p+'.part', p); print(n, round(s/1e6, 2), '->', round(os.path.getsize(p)/1e6, 2), flush=True)
