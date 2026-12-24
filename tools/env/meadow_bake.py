"""Bakes a tileable 4.8 m alpine meadow patch from Poly Haven grass models -> scratch/meadow.npz (used by terrain_tex.py)"""
import sys, os, glob, math; sys.path.insert(0, os.path.dirname(__file__))
import numpy as np, cv2, rast as R
SC = os.environ.get('ENV_SCRATCH', '/tmp/claude-0/s/607502375828/scratchpad/env'); T = 4.8; res = 2048; SS = 2; rg = np.random.default_rng(3)
tx = lambda a, k: sorted(glob.glob(f'{SC}/raw/blend/{a}_2k/textures/{a}_{k}*'))[0]
names = ['grass_medium_01', 'dandelion_01', 'celandine_01']
mats = [R.mat(tx(a, 'diff'), tx(a, 'alpha')) for a in names]+[R.mat(color=(.052, .066, .022))]
g = []; fl = []
for i, a in enumerate(names):
    for k, o in np.load(f'{SC}/src/{a}.npz', allow_pickle=True)['d'].item().items():
        (g if i == 0 else fl).append((k, o, i, np.ptp(o['V'][..., 0])))
big = [x for x in g if x[3] > .2]; small = [x for x in g if .1 < x[3] <= .2]; parts = [R.quad(0, 9, 3)]
def put(x, y, L, s):
    k, o, m, _ = L[rg.integers(len(L))]; a = rg.uniform(0, 6.28); c, q = math.cos(a), math.sin(a); M = np.array([[c, -q, 0], [q, c, 0], [0, 0, rg.uniform(.7, 1.1)]], np.float32); tl = rg.normal(0, .18, 2)
    V = o['V']@M.T*s; V = V+V[..., 2:]*np.array([tl[0], tl[1], 0], np.float32); N = o['N']@M.T
    for i in (-T, 0, T):
        for j in (-T, 0, T):
            if -.6 < x+i < T+.6 and -.6 < y+j < T+.6: parts.append((V+np.array([x+i, y+j, 0], np.float32), o['U'], N, np.full(len(V), m)))
n = 27
for i in range(n):
    for j in range(n): put((i+rg.random())*T/n, (j+rg.random())*T/n, big, rg.uniform(.9, 1.5))
for _ in range(3600): put(*rg.uniform(0, T, 2), small, rg.uniform(.9, 1.6))
for _ in range(50): put(*rg.uniform(0, T, 2), fl, rg.uniform(.8, 1.3))
s = R.merge(parts, mats); print(len(s.V)); v = R.view((T/2, T/2, 5), (T/2, T/2, 0), (0, 1, 0)); W = res*SS
z, t, b = s.gbuf(v, W, W, ow=T); yx, F = s.resolve(t, b, viewdir=(0, 0, -1)); ao = s.skyvis(F['pos'], F['n'], 16, 2048, .012, bounds=(np.array([-.3, -.3, 0.]), np.array([T+.3, T+.3, .5])))
def im(x):
    o = np.zeros((W, W)+x.shape[1:], np.float32); o[yx] = x; return cv2.resize(o, (res, res), interpolation=cv2.INTER_AREA).astype(np.float16)
D = dict(c=im(F['c']), n=im(F['n']), h=im(F['pos'][:, 2]), ao=im(ao)); np.savez(SC+'/meadow.npz', **D)
c = np.clip(R.l2s(D['c']), 0, 1)*255; cv2.imwrite(SC+'/meadow.jpg', np.hstack([c[:900, :900, ::-1], np.repeat(D['ao'][:900, :900, None], 3, 2)*255, (D['n'][:900, :900, ::-1]*.5+.5)*255]).astype(np.uint8))
