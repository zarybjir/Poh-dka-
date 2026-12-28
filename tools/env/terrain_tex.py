"""Terrain detail layers -> game/textures/<name>_ah.webp, <name>_nr.webp, terrain.json"""
import sys, os, json, numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__)); import ph
OUT = os.path.join(os.path.dirname(__file__), '../../game/textures'); N = 2048
cv2.setNumThreads(2)
s2l = lambda x: np.where(x <= .04045, x/12.92, ((x+.055)/1.055)**2.4)
l2s = lambda x: np.where(x <= .0031308, x*12.92, 1.055*np.maximum(x, 1e-9)**(1/2.4)-.055)
LUM = np.array([.2126, .7152, .0722], np.float32)
def rd(p):
    a = cv2.imread(p, cv2.IMREAD_UNCHANGED); m = 65535. if a.dtype == np.uint16 else 255.
    a = a.astype(np.float32)/m
    if a.ndim == 3: a = a[..., :3][..., ::-1]
    if a.shape[0] != N: a = cv2.resize(a, (N, N), interpolation=cv2.INTER_AREA)
    return a
def wblur(a, s):
    p = int(min(N//2, s*3+2)); b = np.pad(a, ((p, p), (p, p))+((0, 0),)*(a.ndim-2), 'wrap')
    f = max(1, int(s//6))
    if f > 1:
        h = cv2.resize(b, None, fx=1/f, fy=1/f, interpolation=cv2.INTER_AREA)
        h = cv2.GaussianBlur(h, (0, 0), s/f); b = cv2.resize(h, (b.shape[1], b.shape[0]), interpolation=cv2.INTER_CUBIC)
    else: b = cv2.GaussianBlur(b, (0, 0), s)
    return b[p:p+N, p:p+N]
def load(a):
    t = ph.tex(a); g = lambda k, d: rd(t[k]) if k in t else np.full((N, N), d, np.float32)
    f1 = lambda x: x[..., 0] if x.ndim == 3 else x
    n = rd(t['nor_gl'])*2-1
    return dict(c=s2l(rd(t['Diffuse'])).astype(np.float32), n=n, r=f1(g('Rough', .9)), ao=f1(g('AO', 1)), h=f1(g('Displacement', .5)))
def norm01(h, lo=1, hi=99):
    a, b = np.percentile(h[::4, ::4], (lo, hi)); return np.clip((h-a)/(b-a), 0, 1)
def equalise(L, sat, tint, mean, lf=300, lfk=.75, contrast=1.):
    """remove low-frequency luminance blotches (visible repeats), pull chroma to a tint, set mean"""
    c = L['c']; y = c@LUM
    c = c*(y.mean()/np.maximum(wblur(y, lf), 1e-3)[..., None])**lfk; y = c@LUM
    ch = c/np.maximum(y, 1e-4)[..., None]; m = ch.mean((0, 1)); ch = 1+(ch-m)*sat
    ch = ch*(np.array(tint)/(np.array(tint)@LUM))
    y = y/y.mean(); y = np.maximum(y, .02)**contrast; y = y/y.mean()
    k = np.percentile(y, 99.7); lim = .93/mean
    if k > lim: y = np.where(y > lim*.6, lim*.6+(lim*.4)*(1-np.exp(-(y-lim*.6)/(lim*.4))), y)
    c = np.clip(ch, 0, None)*y[..., None]*mean; L['c'] = np.clip(c*(mean/(c@LUM).mean()), 0, 1).astype(np.float32); return L
rng = np.random.default_rng(7)
def spec(beta, lo, hi, ax=1., ay=1., seed=None, n=N):
    """tileable fBm by spectral synthesis, band lo..hi cycles per tile, anisotropy ax/ay stretch"""
    r = np.random.default_rng(seed) if seed is not None else rng
    fx = np.fft.fftfreq(n)*n; fy = fx[:, None]; k = np.hypot(fx*ax, fy*ay)
    A = np.where((k >= lo) & (k <= hi), np.maximum(k, 1e-3)**(-beta/2-.5), 0)
    f = np.fft.ifft2(np.fft.fft2(r.standard_normal((n, n)))*A).real; return ((f-f.mean())/f.std()).astype(np.float32)
YY, XX = np.meshgrid(np.arange(N, dtype=np.float32), np.arange(N, dtype=np.float32), indexing='ij')
def warp(a, dx, dy):
    p = 256; b = np.pad(a, p, 'wrap'); mx = np.mod(XX+dx, N)+p; my = np.mod(YY+dy, N)+p
    return cv2.remap(b, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_CUBIC)
def nrm(h, k):
    """height (px units*k) -> OpenGL normal (row down = -Y)"""
    gx = (np.roll(h, -1, 1)-np.roll(h, 1, 1))*.5*k; gy = -(np.roll(h, -1, 0)-np.roll(h, 1, 0))*.5*k
    n = np.stack([-gx, -gy, np.ones_like(h)], -1); return n/np.linalg.norm(n, axis=-1, keepdims=True)
def ao_h(h, k):
    a = np.ones_like(h)
    for s in (3, 8, 20, 50): a -= np.clip((wblur(h, s)-h)*k/s**.7, 0, .25)
    return np.clip(a, 0, 1)
def combine(n1, n2):  # UDN-ish reoriented
    n = np.stack([n1[..., 0]+n2[..., 0], n1[..., 1]+n2[..., 1], n1[..., 2]*n2[..., 2]], -1); return n/np.linalg.norm(n, axis=-1, keepdims=True)
def tile(L, k):
    def t(a):
        M = N//k+(N%k > 0); s = cv2.resize(a, (M, M), interpolation=cv2.INTER_AREA); s = np.tile(s, (k, k)+(1,)*(a.ndim-2))
        return s if M*k == N else cv2.resize(s, (N, N), interpolation=cv2.INTER_AREA)
    return {q: t(v) for q, v in L.items()}
def snow():
    b = spec(2.4, 2, 60, 1.0, .33, 1)                              # wind along x: long features
    b2 = spec(2.0, 8, 200, 1., .4, 2); w = spec(3, 1, 8, seed=3)*18; w2 = spec(3, 1, 8, seed=4)*18
    b = warp(b, w, w2); b2 = warp(b2, w, w2)
    h = b*.9+b2*.33*np.clip(.6+b*.4, .1, 1.4)
    for _ in range(3): h = warp(h, -7*(h-h.min()), 0*h)             # steepen lee faces (sastrugi)
    ridge = 1-np.abs(np.tanh(warp(spec(2, 5, 40, 1, .3, 5), w, w2)*1.4)); h = h+ridge**3*.45
    h = wblur(h, 1.2); fine = spec(.6, 150, 900, seed=6)
    n = combine(nrm(h, 3.6), nrm(fine, .05)); a = ao_h(h, .10); H = norm01(h)
    y = .80*(.90+.10*a)*(1+.012*fine)*(.97+.05*H); sh = np.clip((1-a)*2+(.5-H)*.25, 0, 1)[..., None]
    c = y[..., None]*(np.array([1, 1.0, 1.0])*(1-sh)+np.array([.90, .975, 1.07])*sh)
    r = np.clip(.62+.14*H+.05*fine*.3, 0, 1)
    return dict(c=c.astype(np.float32), n=n, r=r, ao=a, h=H)
def ice():
    """bare alpine glacier: grey-white firn, fine crevasse field, melt pits, foliation + dust bands"""
    w = spec(3, 1, 10, seed=11)*60; w2 = spec(3, 1, 10, seed=12)*60+spec(2, 10, 120, seed=13)*4.0
    dep = np.zeros((N, N), np.float32)
    for q, (k, kx, wid, sd, off) in enumerate([(23, 2, .085, 14, 0), (41, -1, .06, 15, .3), (13, 9, .030, 16, .7)]):
        ph_ = (YY+w2*(1+.4*q))/N*k+(XX+w)/N*kx+off; d = np.abs(ph_-np.floor(ph_)-.5)
        am = wid*np.clip(spec(2.4, 2, 24, 1, 2.2, sd)*.8-.35, 0, 1.6)
        dep = np.maximum(dep, np.clip((am-d)/.03, 0, 1)*np.clip(am/wid*2, 0, 1))
    dep = wblur(dep, .8); surf = warp(spec(2.1, 3, 500, 1, 1.5, 17), w*.5, w2*.5); fine = spec(1.1, 80, 1000, seed=18)
    fol = warp(spec(1.6, 8, 260, 5, .6, 23), w, w2*1.5)                   # foliation: thin bands along flow
    pits = np.clip(warp(spec(1.2, 60, 420, seed=19), w*.2, w2*.2)-.9, 0, 2)
    h = surf*.9+fol*.25+fine*.14-dep*7-pits*.5; n = nrm(h, 1.1); H = norm01(surf*.16-dep*1.2-pits*.08, .3, 99.9)
    a = np.clip(ao_h(surf*.5-dep*3, .10), 0, 1)*(1-.6*dep)
    s = 1/(1+np.exp(-(surf*.8+spec(2, 2, 40, seed=20)*.6+fine*.5+.3)*1.4)); s = s[..., None]
    firn = np.array([.70, .72, .735]); bare = np.array([.52, .575, .605]); c = bare*(1-s)+firn*s
    dirt = np.clip(warp(spec(1.9, 3, 300, 4, .7, 21), w, w2)*.55+fine*.25-.35, 0, 1)[..., None]*.40+pits[..., None].clip(0, 1)*.35
    c = c*(1-dirt)+np.array([.25, .235, .21])*dirt; c = c*(1+.05*fol[..., None])*(1+.05*fine[..., None])
    e = np.clip(dep*1.4, 0, 1)[..., None]; mid = np.array([.27, .43, .50]); deep = np.array([.05, .13, .18]); f = np.clip(dep*1.8-.7, 0, 1)[..., None]
    c = c*(1-e)+(mid*(1-f)+deep*f)*e
    return dict(c=np.clip(c, 0, 1).astype(np.float32), n=n, r=np.clip(.42+.35*s[..., 0]+.04*fine+.2*dirt[..., 0], .2, 1), ao=a, h=H)
def grass():
    """real rendered meadow (meadow_bake.py), 4.8 m tile"""
    z = np.load(ph.S+'/meadow.npz'); L = {k: z[k].astype(np.float32) for k in z.files}
    n = L['n']; n = n/np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-3); n[..., 2] = np.maximum(n[..., 2], .25); L['n'] = n*np.array([.8, .8, 1], np.float32)
    L['h'] = norm01(L['h'], .5, 99.7); L['ao'] = np.clip(.25+.85*L['ao'], 0, 1)
    L['c'] = L['c']*(.45+.55*L['ao'])[..., None]                          # part of the occlusion into albedo: survives mips
    L = equalise(L, .8, [.84, 1.03, .50], .20, lf=120, lfk=.9, contrast=.85); L['r'] = np.full((N, N), .82, np.float32)-.1*L['h']; return L
def soil():
    """dug-out crater soil: dry clods with darker gravel and stones showing between them"""
    A = load('brown_mud_dry'); B = load('brown_mud_rocks_01'); ha = norm01(A['h']); hb = norm01(B['h'])
    m = spec(2.2, 1, 9, seed=31)*.16; k = np.clip((hb+m-ha*.75-.02)/.16+.5, 0, 1)                    # stones win where they stand higher
    L = {q: A[q]*(1-(k[..., None] if A[q].ndim == 3 else k))+B[q]*(k[..., None] if A[q].ndim == 3 else k) for q in ('c', 'n', 'r', 'ao')}
    L['h'] = np.maximum(ha*.9, hb*k); n = L['n']*np.array([1.5, 1.5, 1], np.float32); L['n'] = n/np.linalg.norm(n, axis=-1, keepdims=True)
    L['c'] = L['c']*(.30+.70*np.clip(L['ao'], 0, 1)*np.clip(.45+.9*L['h'], 0, 1.25))[..., None]     # gaps between clods stay dark in mips
    return equalise(L, 1.0, [1.10, .97, .78], .12, 220, .8, 1.15)
def make():
    Y = {}
    L = equalise(load('marble_cliff_04'), .22, [1.0, .985, .955], .27, 260, .8, .80); yield 'rock_cliff', L, 17
    L = equalise(load('rocks_ground_01'), .40, [1.0, .985, .955], .27, 200, .9, .95); yield 'rock_scree', L, 5
    yield 'grass_alpine', grass(), 5
    L = equalise(load('aerial_rocks_01'), .85, [.99, 1.01, .78], .22, 200, .85, .95); yield 'grass_rocky', L, 40
    L = equalise(load('forest_leaves_02'), .45, [1.0, .98, .66], .11, 200, .85, .9); yield 'forest_floor', L, 4
    yield 'snow', snow(), 18
    yield 'ice', ice(), 60
    L = equalise(load('asphalt_04'), .5, [1., 1., 1.], .13, 60, .85, .9); yield 'asphalt', L, 12
    yield 'hlina', soil(), 6
def dither(a, bits, seed):
    q = 2**bits-1; r = np.random.default_rng(seed).random(a.shape)-.5 if bits < 7 else 0
    return np.clip(np.round(np.round(np.clip(a, 0, 1)*q+r*0)*255/q), 0, 255).astype(np.uint8)
if __name__ == '__main__':
    info = {'size': N, 'order': [], 'packing': {'ah': 'RGB sRGB albedo, A height 0..1 linear', 'nr': 'R,G tangent normal XY (OpenGL, +Y up in image), B roughness, A ambient occlusion'}, 'layers': {}}
    jp = OUT+'/terrain.json'; only = sys.argv[1:]
    if only and os.path.exists(jp): info = json.load(open(jp))
    left = set(only)
    for name, L, size in make():
        if name not in info['order']: info['order'].append(name)
        if only and name not in only: continue
        mean = L['c'].mean((0, 1)); h = norm01(L['h'], .5, 99.5)
        S = np.clip(l2s(L['c']), 0, 1); rgb = dither(S, 7, 1); A = dither(h, 7, 2)
        rgb = np.clip(S*255+.5, 0, 255).astype(np.uint8)
        Image.fromarray(np.dstack([rgb, A])).save(f'{OUT}/{name}_ah.webp', quality=93, alpha_quality=90, method=5, exact=True)
        n = L['n']; n = n/np.linalg.norm(n, axis=-1, keepdims=True)
        # 128 must stay the flat normal
        nq = np.clip(np.round(n[..., :2]*63)*2+128, 0, 255).astype(np.uint8)
        nr = np.dstack([nq[..., 0], nq[..., 1], dither(L['r'], 4, 3), dither(L['ao'], 4, 4)])
        if name in ('grass_alpine', 'forest_floor', 'grass_rocky', 'rock_scree', 'asphalt', 'hlina'): nr = np.dstack([np.clip(np.round((nr[..., :2]-127.5)/4)*4+127.5, 0, 255), np.clip(np.round(nr[..., 2:]/12.)*12, 0, 255)]).round().astype(np.uint8)      # noisy layers: coarser steps, smaller files
        Image.fromarray(nr).save(f'{OUT}/{name}_nr.webp', lossless=True, quality=80, method=4, exact=True)
        info['layers'][name] = dict(index=info['order'].index(name), files=[f'{name}_ah.webp', f'{name}_nr.webp'], mean_linear=[round(float(x), 4) for x in mean], mean_roughness=round(float(L['r'].mean()), 3), height_mean=round(float(h.mean()), 3), tile_m=size)
        print(name, mean, os.path.getsize(f'{OUT}/{name}_ah.webp')/1e6, os.path.getsize(f'{OUT}/{name}_nr.webp')/1e6, flush=True)
        left.discard(name)
        if only and not left: break
    json.dump(info, open(jp, 'w'), indent=1)
