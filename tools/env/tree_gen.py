"""Trees assembled from scanned twigs (Poly Haven, CC0). Each species: a plan (branch / spray list) from which both a
high-poly tree (for impostor baking) and a <=1200 tri card tree (mid LOD) are built. z up, metres, trunk at origin."""
import sys, os, glob, math; sys.path.insert(0, os.path.dirname(__file__))
import numpy as np, rast as R, cv2
SC = os.environ.get('ENV_SCRATCH', '/tmp/claude-0/s/607502375828/scratchpad/env')
tx = lambda a, k: (sorted(glob.glob(f'{SC}/raw/blend/{a}_2k/textures/{a}_{k}*'))+[None])[0]
_c = {}
def S(a):
    if a not in _c: _c[a] = np.load(f'{SC}/src/{a}.npz', allow_pickle=True)['d'].item()
    return _c[a]
def nrm(v): return v/np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
UP = np.array([0, 0, 1.])
class B:
    def __init__(s): s.p = []
    def add(s, V, U, N, m): s.p.append((np.asarray(V, np.float32), np.asarray(U, np.float32), np.asarray(N, np.float32), np.full(len(V), m, np.int64)))
    def place(s, o, m, pos, fwd, up, sc):
        """object with +Y along fwd, +Z towards up"""
        f = nrm(np.asarray(fwd, float)); r = nrm(np.cross(f, up)); u = np.cross(r, f); M = np.stack([r, f, u], 1).astype(np.float32); sc = np.asarray(sc, np.float32)
        s.add((o['V']*sc)@M.T+np.asarray(pos, np.float32), o['U'], nrm(o['N']/np.maximum(sc, 1e-3))@M.T, m)
    def tube(s, pts, rad, m, k=6, vs=1., uvr=None):
        pts = np.asarray(pts, float); n = len(pts); d = nrm(np.gradient(pts, axis=0)); ref = UP if abs(d[0][2]) < .8 else np.array([1., 0, 0])
        a = nrm(np.cross(d, ref)); b = np.cross(d, a); th = np.arange(k+1)/k*2*math.pi; ring = pts[:, None]+(a[:, None]*np.cos(th)[None, :, None]+b[:, None]*np.sin(th)[None, :, None])*np.asarray(rad)[:, None, None]
        nn = nrm(ring-pts[:, None]); ln = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); uv = np.stack(np.broadcast_arrays((th/(2*math.pi))[None], (ln*vs)[:, None]), -1)
        if uvr: uv = np.stack(np.broadcast_arrays((uvr[0]+(uvr[2]-uvr[0])*th/(2*math.pi))[None], (uvr[1]+(uvr[3]-uvr[1])*ln/ln[-1])[:, None]), -1)
        i, j = np.meshgrid(np.arange(n-1), np.arange(k), indexing='ij'); i = i.ravel(); j = j.ravel()
        q = lambda A: np.concatenate([np.stack([A[i, j], A[i+1, j], A[i+1, j+1]], 1), np.stack([A[i, j], A[i+1, j+1], A[i, j+1]], 1)])
        s.add(q(ring), q(uv), q(nn), m)
    def card(s, P0, P1, bend, side, w, uvr, m, seg=2, taper=None):
        """strip along P0->P1 with sag `bend` (vector at the middle), half width vector side*w; uv x across, y along"""
        t = np.linspace(0, 1, seg+1)[:, None]; c = P0*(1-t)+P1*t+bend*(4*t*(1-t)); l = c-side*w; r = c+side*w; u0, v0, u1, v1 = uvr; vv = v0+(v1-v0)*t[:, 0]
        nn = np.cross(np.broadcast_to(side, c.shape), np.gradient(c, axis=0)); nn = nrm(nn)
        for k in range(seg):
            V = np.array([[l[k], r[k], r[k+1]], [l[k], r[k+1], l[k+1]]]); U = np.array([[[u0, vv[k]], [u1, vv[k]], [u1, vv[k+1]]], [[u0, vv[k]], [u1, vv[k+1]], [u0, vv[k+1]]]]); N = np.array([[nn[k], nn[k], nn[k+1]], [nn[k], nn[k+1], nn[k+1]]]); s.add(V, U, N, m)
# ---------------------------------------------------------------- spruce
def spruce_plan(H=26, Rb=2.6, seed=1, droop=.5, dens=1., h0=.05, ragged=.18, lean=0.):
    g = np.random.default_rng(seed); lob = g.uniform(0, 6.28, 5); br = []; z = H*h0; ang = g.uniform(0, 6.28)
    ctr = lambda z: np.array([lean*np.sin(z/H*2)*H*.02+.10*np.sin(z*.31+seed), .10*np.cos(z*.27+seed*2), z])
    while z < H-.35:
        t = (H-z)/(H*(1-h0)); prof = (t**.74)*(1-.2*max(0, t-.82)/.18); n = max(3, int(round(g.normal(5.4, .8)*(1 if t > .15 else .85)*dens))); w = ang+g.uniform(0, 6.28)
        for i in range(n):
            a = w+i*2*math.pi/n+g.normal(0, .22); lobe = 1+ragged*(.6*math.sin(a*2+lob[0]+z*.35)+.7*math.sin(a+lob[1]-z*.22)+.5*math.sin(z*1.3+lob[2])); L = Rb*prof*lobe*g.uniform(.72, 1.1)+.10
            if g.random() < .03 and t > .2: continue
            br.append(dict(z=z+g.uniform(-.16, .16), a=a, L=L, t=t, el=math.radians(np.interp(t, [0, .06, .15, .5, 1], [66, 48, 22, 2, -14])+g.normal(0, 5)), dr=droop*np.interp(t, [0, .2, 1], [.1, .5, 1.]), s=int(g.integers(1 << 30))))
        z += np.interp(t, [0, .1, 1], [.20, .30, .46])*g.uniform(.8, 1.2)/dens**.5; ang += 2.4
    return dict(kind='spruce', H=H, br=br, ctr=ctr, r0=H*.0085, h0=h0, droop=droop, seed=seed)
def branch_curve(b, K=6):
    o = np.array([math.cos(b['a']), math.sin(b['a'])]); p = np.zeros(3); pts = [p]
    for k in range(K):
        s_ = (k+.5)/K; e = b['el']-b['dr']*math.sin(s_*math.pi*.72)*.95+b['dr']*.95*max(0, s_-.62)*2.0; p = p+np.array([o[0]*math.cos(e), o[1]*math.cos(e), math.sin(e)])*b['L']/K; pts.append(p)
    return np.array(pts), np.array([-o[1], o[0], 0])
def spruce_branch(T, b, p0, droop):
    d = S('fir_tree_01'); main = [d[f'fir_tree_01_twig_main_{c}_LOD1'] for c in 'abc']; tip = [d[f'fir_tree_01_twig_tip_{c}_LOD1'] for c in 'abcd']; g = np.random.default_rng(b['s']); L = b['L']; t = b['t']; K = 6
    pts, sv = branch_curve(b, K); pts = pts+p0; T.tube(pts, np.linspace(.008+.011*L, .004, K+1), 1, 3, 1)
    at = lambda s_: np.array([np.interp(s_*K, np.arange(K+1), pts[:, q]) for q in range(3)]); dirv = lambda s_: nrm(at(min(1, s_+.08))-at(max(0, s_-.08)))
    sc = np.clip(L*.36, .16, .62)*g.uniform(.85, 1.1); T.place(main[g.integers(3)], 0, at(max(.0, 1-sc*1.6/L)), dirv(.95), UP+sv*g.normal(0, .25), (sc, sc*.98, sc*1.2)); m = max(2, int(L/.27)); sg = 1
    for q in range(m):
        s_ = .16+(q+g.random()*.7)/m*.80; sg = -sg; b_ = at(s_); dv = dirv(s_)
        for side in ((sg, -sg) if g.random() < .55 else (sg,)):
            l = np.clip((1.05-s_)*L*.50+.12, .17, 1.05)*g.uniform(.75, 1.15); hang = (g.uniform(.15, .55)+.55*droop*(1-s_)*t)*min(1, t*8); f = nrm(dv*g.uniform(.45, .9)+sv*side*g.uniform(.6, .95)-UP*hang); x = main[g.integers(3)] if l > .42 else tip[g.integers(4)]; k = l/(2.1 if l > .42 else 1.05)
            T.place(x, 0, b_-UP*.02, f, UP+sv*side*g.uniform(.0, .5)+dv*g.normal(0, .2), (k*.92, k, k*1.3))
        if t > .12 and g.random() < .85*droop+.25: k = g.uniform(.28, .55)*min(1, L/1.3); f = nrm(-UP+dv*g.uniform(.15, .6)+sv*g.normal(0, .3)); T.place(tip[(0, 1, 3)[g.integers(3)]], 0, b_, f, dv+sv*g.normal(0, .6), (k, k*1.15, k*1.2))
def stem(P): H = P['H']; zz = np.linspace(-1.5, H*.985, 24); return [P['ctr'](z) for z in zz], [max(.012, P['r0']*(1-max(z, 0)/H)**.9*(1.3 if z < .5 else 1)) for z in zz]
def spruce_high(P):
    T = B(); H = P['H']; ctr = P['ctr']; g = np.random.default_rng(P['seed']+77); d = S('fir_tree_01'); main = [d[f'fir_tree_01_twig_main_{c}_LOD1'] for c in 'abc']; tip = [d[f'fir_tree_01_twig_tip_{c}_LOD1'] for c in 'abcd']; dead = [v for k, v in d.items() if 'dead_branch' in k]
    T.tube(*stem(P), 1, 10, .5)
    for b in P['br']: spruce_branch(T, b, ctr(b['z']), P['droop'])
    for b in P['br'][::1]:
        if g.random() < .95: a = g.uniform(0, 6.28); k = g.uniform(.3, .55)*min(1, .12+b['L']/2.4); T.place(main[g.integers(3)], 0, ctr(b['z']), (math.cos(a), math.sin(a), g.uniform(-.5, .3)), UP, (k, k, k))
    for k in range(5): T.place(tip[(2, 2, 2, 0, 0)[k]], 0, ctr(H-(.45, .6, .8, .9, 1.1)[k]), (g.normal(0, .05+.04*k), g.normal(0, .05+.04*k), 1), (math.cos(k*2.1), math.sin(k*2.1), 0), (.25+.05*k, .62-.05*k, .25+.05*k))
    if P['h0'] > .1:
        for _ in range(int(160*P['h0'])):
            zq = g.uniform(1.2, H*P['h0']+1); a = g.uniform(0, 6.28); x = dead[g.integers(len(dead))]; sw = lambda q: np.stack([q[..., 0], q[..., 2], q[..., 1]], -1); T.place(dict(V=sw(x['V']), U=x['U'], N=sw(x['N'])), 2, ctr(zq), (math.cos(a), math.sin(a), g.uniform(-.25, .1)), UP, (1.3,)*3)
    return T.p
def spruce_mats(tint=(1, 1, 1)):
    a = R.imread(tx('fir_tree_01', 'twig_diff')); al = R.imread(tx('fir_tree_01', 'twig_alpha'))[..., :1]
    return [R.mat(a, al, tint=tint, rough=.75), R.mat(tx('fir_tree_01', 'bark_diff'), tint=(.8, .78, .78), rough=.95), R.mat(color=(.09, .075, .06), rough=.95)]
# ---------------------------------------------------------------- broadleaf and pine
def crown_plan(H=17, R0=3.4, seed=1, kind='birch', h0=.18, nl=34, dens=1., spray=.9):
    """limbs + leafy sprays inside a crown envelope"""
    g = np.random.default_rng(seed); limbs = []; sp = []; bi = kind == 'birch'; pine = kind == 'pine'; lob = g.uniform(0, 6.28, 6); r0 = H*(.0085 if bi else .012 if not pine else .0095); am = .32 if pine else .22
    ctr = lambda z: np.array([am*math.sin(z*.30+seed)*min(1, max(z, 0)/4), am*math.cos(z*.23+seed*2)*min(1, max(z, 0)/4), z])
    env = lambda t: R0*{'birch': math.sin(math.pi*min(1, max(.02, t))**.60)**.75, 'beech': math.sin(math.pi*min(1, max(.02, t))**.72)**.5, 'pine': math.sin(math.pi*min(1, max(.02, t))**.95)**.55}[kind]+.12
    def limb(p0, a, el, L, r, depth):
        K = 7; p = np.array(p0, float); pts = [p]; e = el
        for k in range(K):
            a += g.normal(0, .20 if pine else .13); e += (.05 if depth == 0 and not bi else .0)+g.normal(0, .14 if pine else .08)-(.22*(k/K) if bi else 0); p = p+np.array([math.cos(a)*math.cos(e), math.sin(a)*math.cos(e), math.sin(e)])*L/K; pts.append(p)
        pts = np.array(pts); limbs.append((pts, r, depth)); at = lambda s: np.array([np.interp(min(1, s)*K, np.arange(K+1), pts[:, q]) for q in range(3)])
        if depth == 0:
            ns = int(max(4, L*(1.6 if pine else 2.6)*dens))
            for q in range(ns): s = (.45 if pine else .2)+(.55 if pine else .8)*(q+g.random())/ns; limb(at(s), a+g.choice([-1, 1])*g.uniform(.4, 1.2), e+g.normal(.0, .45), L*g.uniform(.22, .40)*(1.15-.5*s)+.25, r*.35, 1)
        n = max(2, int(L*(4.2 if depth else 1.5)*dens/(spray/.9)))
        for q in range(n):
            s = (.25 if depth else .55)+(.75 if depth else .45)*(q+.3+.7*g.random())/n; dv = nrm(at(s+.1)-at(s-.12)); f = nrm(dv+g.normal(0, .5, 3)+(-UP*.75 if bi else UP*.45 if pine else UP*.05)); sp.append((at(s), f, nrm(UP+g.normal(0, .45, 3)+dv*.2), spray*g.uniform(.7, 1.2)*(1 if depth else .85), int(g.integers(4)), 1-s))
    for i in range(nl):
        t = (i+g.random())/nl; zt = H*h0+(H*(1-h0)-.5)*t; a = i*2.39996+g.normal(0, .3); lb = 1+(.3 if pine else .16)*math.sin(a*2+lob[0]+t*5)+(.25 if pine else .14)*math.sin(a+lob[1]-t*7)+.1*math.sin(t*17+lob[2])
        E = max(.4, env(t)*lb*g.uniform(.82, 1.08)-spray*.45); el = np.interp(t, [0, .5, 1], {'birch': [.25, .75, 1.2], 'beech': [0, .5, 1.2], 'pine': [-.1, .25, .9]}[kind]); L = min(E/max(.42, math.cos(el)), (H-zt)*1.02+.35 if el > .6 else 99)
        limb(ctr(max(zt-max(0, math.sin(el))*L*.45, H*h0*.75)), a, el, L, r0*(1-t)**.6*.40+.010, 0)
    for k in range(int(14*dens/(spray/.9))): sp.append((ctr(H*.955)+np.array([g.normal(0, .3), g.normal(0, .3), g.uniform(-1.4, -.2)]), nrm(np.array([g.normal(0, .5), g.normal(0, .5), 1])), nrm(g.normal(0, 1, 3)), spray*.75, int(g.integers(4)), .2))
    return dict(kind=kind, H=H, limbs=limbs, sp=sp, ctr=ctr, r0=r0, h0=h0, seed=seed)
def spray_geo(kind, seed):
    """one leafy branchlet, 1 m long along +Y, flat-ish in XY -> parts with mats [leaves, bark]"""
    g = np.random.default_rng(seed); T = B(); pine = kind == 'pine'
    lv = [S('pine_tree_01')[f'pine_tree_01_branch_{c}'] for c in 'abcfg'] if pine else [S('tree_small_02')[f'tree_small_02_leaves_{c}_LOD1'] for c in 'abc']; sc = .60 if pine else {'birch': .52, 'beech': .72}[kind]
    def rec(p, a, L, r, dep):
        K = 5; pts = [np.array(p, float)]; aa = a; z = 0
        for k in range(K): aa += g.normal(0, .12); z += g.normal(-.02, .05); pts.append(pts[-1]+np.array([math.sin(aa), math.cos(aa), z])*L/K)
        pts = np.array(pts); T.tube(pts, np.linspace(r, .002, K+1), 1, 3, 1); at = lambda s: np.array([np.interp(s*K, np.arange(K+1), pts[:, q]) for q in range(3)])
        if dep < 1:
            m = 7 if not pine else 6
            for q in range(m): s = .10+.78*(q+.5*g.random())/m; rec(at(s), aa+(1 if q % 2 else -1)*g.uniform(.6, 1.0), L*(.56-.36*s)*g.uniform(.85, 1.15), r*.5, 1)
        n = int(max(2, L*(13 if not pine else 9)))
        for q in range(n+1):
            s = .15+.85*q/n; an = aa+((1 if q % 2 else -1)*g.uniform(.25, .9) if q < n else 0); f = np.array([math.sin(an), math.cos(an), g.uniform(-.35, .25)]); k = sc*g.uniform(.8, 1.2); T.place(lv[g.integers(len(lv))], 0, at(s), f, UP+g.normal(0, .35, 3), (k,)*3)
    rec((0, 0, 0), 0, .70, .007, 0); return T.p
def crown_high(P, nsp=4):
    T = B(); T.tube(*stem(P), 1, 10, .5)
    for pts, r, dep in P['limbs']: T.tube(pts, np.linspace(r, max(.004, r*.25), len(pts)), 1, 5 if dep == 0 else 3, 1)
    for p, f, u, l, k, _ in P['sp']:
        # bent card in the spray texture (4 tiles in a row)
        f = nrm(f); r = nrm(np.cross(f, u)); n = np.cross(r, f); T.card(p-f*l*.04, p+f*l-UP*l*.10, n*l*.07, r, l*.5, (k/nsp, 0, (k+1)/nsp, 1), 0, 2)
        r2 = nrm(r*.35+n); k2 = (k+1) % nsp; T.card(p-f*l*.04, p+f*l*.92, r*l*.05, r2, l*.36, (k2/nsp, 0, (k2+1)/nsp, 1), 0, 2)
    return T.p
def birch_bark():
    g = np.random.default_rng(5); W = 512; n = cv2.GaussianBlur(g.random((W, W)).astype(np.float32), (0, 0), 24); n = (n-n.min())/np.ptp(n); c = np.dstack([.80+.1*n, .78+.1*n, .74+.1*n])
    for _ in range(170): x, y, l, h = g.integers(W), g.integers(W), int(g.exponential(26)+4), int(g.integers(1, 5)); cv2.ellipse(c, (int(x), int(y)), (l, h), 0, 0, 360, (.16, .14, .13), -1)
    for _ in range(9): x, y = g.integers(W, size=2); cv2.ellipse(c, (int(x), int(y)), (int(g.integers(15, 45)), int(g.integers(8, 24))), 0, 0, 360, (.10, .09, .08), -1)
    return (np.clip(cv2.GaussianBlur(c, (0, 0), .8)+g.normal(0, .02, (W, W, 1)), 0, 1)*255).astype(np.uint8)
def bark_mat(kind):
    return {'birch': lambda: R.mat(birch_bark(), rough=.8), 'beech': lambda: R.mat(tx('tree_small_02', 'branch_diff'), tint=(.75, .85, .95), rough=.9), 'pine': lambda: R.mat(tx('pine_tree_01', 'bark_diff'), tint=(1.35, .95, .72), rough=.9)}[kind]()
def leaf_src_mats(kind):
    a = 'pine_tree_01' if kind == 'pine' else 'tree_small_02'; q = 'twig' if kind == 'pine' else 'leaves'; return [R.mat(tx(a, q+'_diff'), tx(a, q+'_alpha'), rough=.6), bark_mat(kind) if kind != 'birch' else R.mat(color=(.10, .07, .055))]
# species colour targets: linear mean albedo of the foliage
LEAF = dict(spruce=(.030, .046, .0165), birch=(.066, .098, .024), beech=(.043, .074, .018), pine=(.036, .050, .021))
def grade(c, a, target, sat=.8):
    """move the alpha-weighted mean of linear rgb c to target, damp hue spread"""
    w = a[..., None]; m = (c*w).sum((0, 1))/w.sum(); y = c@np.array([.2126, .7152, .0722], np.float32); ch = c/np.maximum(y, 1e-4)[..., None]; mc = m/(m@np.array([.2126, .7152, .0722])); T = np.array(target, np.float32); tc = T/(T@np.array([.2126, .7152, .0722])); ch = np.clip(tc*(1+(ch/mc-1)*sat), 0, None)
    o = ch*y[..., None]; return (o*(T@np.array([.2126, .7152, .0722]))/((o*w).sum((0, 1))/w.sum()@np.array([.2126, .7152, .0722]))).astype(np.float32)
def bake_card(parts, mats, view, w, h, pw, ph, ss=4, nd=20, bias=.02):
    """ortho -> rgb linear, alpha, normal in view space (x right, y up, z to viewer), sky-independent AO"""
    s = R.merge(parts, mats); z, t, b = s.gbuf(view, pw*ss, ph*ss, ow=w); yx, F = s.resolve(t, b, viewdir=view[3]); ao = s.skyvis(F['pos'], F['n'], nd, 768, bias, up_only=False)
    n = np.stack([F['n']@view[1], F['n']@view[2], -(F['n']@view[3])], 1)
    def im(x):
        o = np.zeros((ph*ss, pw*ss)+x.shape[1:], np.float32); o[yx] = x; return cv2.resize(o, (pw, ph), interpolation=cv2.INTER_AREA)
    a = im(np.ones(len(ao), np.float32)); q = np.maximum(a, 1e-3)[..., None]; isleaf = im((F['m'] == 0).astype(np.float32))/np.maximum(a, 1e-3); return dict(c=im(F['c'])/q, a=a, n=im(n)/q, ao=im(ao)/q[..., 0], leaf=isleaf)
def bleed(c, a, it=9):
    """push-pull colour bleed outside alpha"""
    if c.shape[2] == 1: return bleed(np.repeat(c, 3, 2), a)[..., :1]
    L = [(c*a[..., None], a)]
    while min(L[-1][1].shape) > 2: x, y = L[-1]; sz = (max(1, y.shape[1]//2), max(1, y.shape[0]//2)); L.append((cv2.resize(x, sz, interpolation=cv2.INTER_AREA), cv2.resize(y, sz, interpolation=cv2.INTER_AREA)))
    o = L[-1][0]/np.maximum(L[-1][1], 1e-4)[..., None]
    for x, y in L[-2::-1]: up = cv2.resize(o, (y.shape[1], y.shape[0]), interpolation=cv2.INTER_LINEAR); k = np.clip(y*4, 0, 1)[..., None]; o = up*(1-k)+x/np.maximum(y, 1e-3)[..., None]*k
    return o
def spray_tex(kind, px=512):
    """4 sprays in a row -> dict of arrays (px, 4px)"""
    p = f'{SC}/spray_{kind}.npz'
    if os.path.exists(p): return dict(np.load(p))
    M = leaf_src_mats(kind); O = []
    for k in range(4):
        q = spray_geo(kind, 10+k*3+{'birch': 0, 'beech': 100, 'pine': 200}[kind]); print(kind, k, sum(len(x[0]) for x in q)); O.append(bake_card(q, M, R.view((0, .5, 3), (0, .5, 0), (0, 1, 0)), 1.04, 1.04, px, px, 4, 16, .008))
    d = {k: np.concatenate([o[k] for o in O], 1) for k in O[0]}; lf = d['a']*(d['leaf'] > .5); g = grade(d['c'], lf, LEAF[kind]); d['c'] = np.where(d['leaf'][..., None] > .5, g, d['c']); np.savez(p, **d); return d
def crown_mats(kind):
    d = spray_tex(kind); c = R.l2s(np.clip(bleed(d['c'], d['a']), 0, 1)); a = np.dstack([c, d['a']]); return [R.mat((a*255+.5).astype(np.uint8), rough=.6), bark_mat(kind)]
def spruce_tint():
    """leaf tint so that the twig texture hits the target mean"""
    a = R.s2l(R.imread(tx('fir_tree_01', 'twig_diff')).astype(np.float32)/255); al = R.imread(tx('fir_tree_01', 'twig_alpha'))[..., 0] > 128; al[:, :a.shape[1]//6] = False; al[int(a.shape[0]*.72):] = False; return tuple(np.array(LEAF['spruce'])*1.12/a[al].mean(0))
SPECIES = {
 'spruce_a': ('spruce', dict(H=27, Rb=3.3, seed=1)),
 'spruce_b': ('spruce', dict(H=21, Rb=3.4, seed=5, droop=.8, ragged=.3)),
 'spruce_c': ('spruce', dict(H=30, Rb=3.3, seed=9, droop=.35, h0=.16)),
 'birch_a': ('birch', dict(H=15, R0=2.9, seed=2, kind='birch', nl=40, spray=1.05, dens=1.45)),
 'beech_a': ('beech', dict(H=20, R0=4.7, seed=3, kind='beech', nl=48, spray=1.35, h0=.12, dens=1.1)),
 'pine_a': ('pine', dict(H=19, R0=3.5, seed=4, kind='pine', nl=34, spray=1.15, h0=.36, dens=2.0)),
}
def high(name):
    k, kw = SPECIES[name]
    if k == 'spruce': P = spruce_plan(**kw); return P, spruce_high(P), spruce_mats(spruce_tint())
    P = crown_plan(**kw); return P, crown_high(P), crown_mats(k)
if __name__ == '__main__':
    P = []; X = 0; M = [R.mat(color=(.1, .12, .05))]
    for n in (sys.argv[1:] or SPECIES):
        pl, p, m = high(n); print(n, sum(len(x[0]) for x in p), len(pl.get('sp', [])), flush=True); P += [(v+np.array([X, 0, 0], np.float32), u, nn, mi+len(M)) for v, u, nn, mi in p]; M += m; X += 10
    P.append(R.quad(0, 200, 0)); s = R.merge(P, M); bd = (np.array([-5, -5, 0.]), np.array([X-5, 5, 30.]))
    R.save(SC+'/spr.jpg', s.render(R.view((X/2-5, -60, 9), (X/2-5, 0, 14)), 1900, 1200, fov=min(60, 4+X*.85), nd=12, trans=.3, bounds=bd, ss=2))
