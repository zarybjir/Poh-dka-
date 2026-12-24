"""Mid-LOD card trees (<=1200 tris), one per impostor variant, same silhouette. Shared atlas tree_mid_*.png"""
import sys, os, json, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2, rast as R, tree_gen as G, glb
from trees_bake import OUT, MOD, SC, NAMES, write, hnoise, smooth, q_
UP = G.UP; nrm = G.nrm; A_ = 2048
def tile_uv(x, y, w, h, pad=3): return ((x+pad)/A_, 1-(y+h-pad)/A_, (x+w-pad)/A_, 1-(y+pad)/A_)
TILES = {}
for k in range(4): TILES['spruce_top', k] = (k*256, 0, 256, 512); TILES['spruce_side', k] = (1024+k*256, 0, 256, 512)
for r, sp in enumerate(('birch', 'beech')):
    for k in range(4): TILES[sp, k] = (k*512, 512*(r+1), 512, 512)
for k in range(3): TILES['pine', k] = (k*512, 1536, 512, 512)
for k, sp in enumerate(('spruce', 'birch', 'beech', 'pine')): TILES['bark', sp] = (1536+k*128, 1536, 128, 512)
BL = 2.2; TW, SW0, SW1 = 1.5, -.95, .40          # branch tile: length, top width, side extents
def snowy(d, up_axis):
    """snow layer for a card bake; up_axis: 'face' (seen from above) or 'x-' (side view: up is -x)"""
    a = d['a']; H, W = a.shape; yy, xx = np.meshgrid(np.arange(H), np.arange(W), indexing='ij'); p = np.stack([xx.ravel()/W*2.2, yy.ravel()/H*2.2, np.zeros(H*W)], 1); nz = (hnoise(p, 5.)*.55+hnoise(p, 13.)*.45).reshape(H, W); lum = d['ao']
    if up_axis == 'face': s = smooth(lum*.55+nz*.75, .50, .82)
    else: top = np.zeros_like(a); acc = np.cumsum(a, 1); s = smooth(np.exp(-acc/ (W*.10))*.8+nz*.6, .55, .85)
    s = s[..., None]; return d['c']*(1-s)+np.array([.76, .78, .81])*(.7+.3*lum[..., None])*s
def atlas():
    rgb = np.zeros((A_, A_, 3), np.float32); sn = rgb.copy(); al = np.zeros((A_, A_), np.float32); no = np.zeros((A_, A_, 3), np.float32); no[..., 2] = 1; ao = np.ones((A_, A_), np.float32); mats = G.spruce_mats(G.spruce_tint())
    def put(t, d, s): x, y, w, h = t; g = np.s_[y:y+h, x:x+w]; m = d['a']; c = d['c']*(.55+.5*d['ao'][..., None]); rgb[g] = G.bleed(c, m); sn[g] = G.bleed(s*(.6+.45*d['ao'][..., None]), m); al[g] = np.where(m < .03, 0, np.clip(m*1.5, 0, 1)); q = G.bleed(d['n'], m); no[g] = nrm(q*np.array([1, 1, 1.0])+np.array([0, 0, .25])); ao[g] = G.bleed(d['ao'][..., None], m)[..., 0]
    for k in range(4):
        T = G.B(); G.spruce_branch(T, dict(a=math.pi/2, L=BL, t=.62, el=0., dr=0., s=100+k*7), np.zeros(3), .55)
        for q in range(3): b = dict(a=math.pi/2+(-1)**q*.42, L=BL*.62, t=.6, el=-.05, dr=.1, s=300+k*5+q); G.spruce_branch(T, b, np.array([0, .25+.35*q, 0]), .5)
        d = G.bake_card(T.p, mats, R.view((0, BL/2, 5), (0, BL/2, 0), (0, 1, 0)), TW, BL, 256, 512, 4, 20, .02); put(TILES['spruce_top', k], d, snowy(d, 'face'))
        zc = (SW0+SW1)/2; v = (np.array([5., BL/2, zc]), np.array([0, 0, -1.]), np.array([0, 1., 0]), np.array([-1., 0, 0])); d = G.bake_card(T.p, mats, v, SW1-SW0, BL, 256, 512, 4, 20, .02); put(TILES['spruce_side', k], d, snowy(d, 'x'))   # image right = down
    for sp in ('birch', 'beech', 'pine'):
        m = G.crown_mats(sp)
        for k in range(4 if sp != 'pine' else 3):
            g = np.random.default_rng(500+k); T = G.B(); T.tube([(0, 0, 0), (g.normal(0, .03), .45, 0), (g.normal(0, .05), .85, 0)], [.012, .008, .003], 1, 4)
            for q in range(22 if sp != 'pine' else 26):
                s = g.uniform(.05, .85); an = g.normal(0, .85); p = np.array([math.sin(an)*g.uniform(0, .16), s*.8, g.normal(0, .10)]); f = nrm(np.array([math.sin(an)*1.1, math.cos(an)*.8+.1, g.normal(0, .35)])); u = nrm(np.array([g.normal(0, .5), g.normal(0, .5), 1])); r = nrm(np.cross(f, u)); n = np.cross(r, f); l = g.uniform(.30, .46); j = int(g.integers(4)); T.card(p, p+f*l, n*l*.08, r, l*.5, (j/4, 0, (j+1)/4, 1), 0, 2)
            d = G.bake_card(T.p, m, R.view((0, .5, 3), (0, .5, 0), (0, 1, 0)), 1.12, 1.12, 512, 512, 3, 20, .01); put(TILES[sp, k], d, snowy(d, 'face'))
        print(sp, flush=True)
    for sp, m in (('spruce', mats[1]), ('birch', G.bark_mat('birch')), ('beech', G.bark_mat('beech')), ('pine', G.bark_mat('pine'))):
        t = m['d'].L[0][..., :3]*m['tint']; x, y, w, h = TILES['bark', sp]; c = cv2.resize(t, (128, 128), interpolation=cv2.INTER_AREA); c = np.concatenate([c]*4, 0); rgb[y:y+h, x:x+w] = c; sn[y:y+h, x:x+w] = c*.85+.1*(hnoise(np.stack(np.meshgrid(np.arange(w)/18., np.arange(h)/30., [0.]), -1).reshape(-1, 3), 1.).reshape(h, w)[..., None] > .72); al[y:y+h, x:x+w] = 1
    try:
        z = np.load(SC+'/imp.npz'); ref = {}
        for sp, r in (('spruce', 0), ('birch', 3), ('beech', 4), ('pine', 5)): a_ = z['al'][r*512:r*512+512, :2048].astype(np.float32); ref[sp] = (z['alb'][r*512:r*512+512, :2048].astype(np.float32)*a_[..., None])[:384].sum((0, 1))/a_[:384].sum()
        for (sp, k), (x, y, w, h) in TILES.items():
            if sp == 'bark': continue
            g = np.s_[y:y+h, x:x+w]; m = al[g] > .5; me = rgb[g][m].mean(0); q = ref[sp.split('_')[0]]/me*(1.12 if 'top' in sp or 'spruce' not in sp else .95); print(sp, k, me, q); rgb[g] *= q; sn[g] = sn[g]*np.clip(q, .8, 1.3)
    except FileNotFoundError: pass
    write('tree_mid_albedo', np.clip(R.l2s(rgb), 0, 1), al); write('tree_mid_snow_albedo', np.clip(R.l2s(sn), 0, 1), al); write('tree_mid_normal', q_(no*.5+.5, 127), q_(ao, 31))
def bark_uv(sp): x, y, w, h = TILES['bark', sp]; return ((x+2)/A_, 1-(y+h-2)/A_, (x+w-2)/A_, 1-(y+2)/A_)
def finish(T, P, H, rprof, cols):
    V, U, N, M = (np.concatenate([p[i] for p in T.p]) for i in range(4)); C = np.concatenate(cols); lf = M == 0; ax = np.array([P['ctr'](z) for z in np.linspace(0, H, 30)]); z = V[..., 2]; r = np.stack([V[..., 0]-np.interp(z, ax[:, 2], ax[:, 0]), V[..., 1]-np.interp(z, ax[:, 2], ax[:, 1]), np.zeros_like(z)], -1); rr = np.linalg.norm(r, axis=-1); out = nrm(r/np.maximum(rr, .2)[..., None]*.9+np.array([0, 0, .42]))
    n = N*np.where((N*out).sum(-1) < 0, -1, 1)[..., None]; N2 = np.where(lf[:, None, None], nrm(out*.72+n*.45), N); q = np.clip(rr/np.maximum(np.interp(z, rprof[0], rprof[1]), .3), 0, 1); C[..., 2] = np.where(lf[:, None], .55+.45*q**1.2, .8)*np.clip(.75+.25*np.clip(z/H*3, 0, 1), 0, 1); return V, U, N2, C
def col(n, flex0, flex1, ph, seg): c = np.ones((n, 3, 4), np.float32); c[..., 0] = np.linspace(flex0, flex1, n)[:, None]; c[..., 1] = ph; return c
def build(name, budget=1190):
    kind, kw = G.SPECIES[name]; T = G.B(); cols = []; g = np.random.default_rng(1)
    def add(c): cols.append(c)
    def count(): return sum(len(p[0]) for p in T.p)
    if kind == 'spruce':
        P = G.spruce_plan(**kw); H = P['H']; zz = np.linspace(-1.5, H*.97, 7); n0 = count(); T.tube([P['ctr'](z) for z in zz], [max(.015, P['r0']*(1-max(z, 0)/H)**.9*(1.2 if z < 0 else 1)) for z in zz], 1, 5, 1, bark_uv('spruce')); add(col(count()-n0, 0, 0, 0, 1)); br = sorted(P['br'], key=lambda b: b['z']); Lz = np.array([[b['z'], b['L']] for b in br]); zb0 = Lz[0, 0]; RL = lambda z: float(np.interp(z, zg, Rg)); zg = np.linspace(zb0, H, 28); Rg = np.array([np.percentile(Lz[np.abs(Lz[:, 0]-q) < H/22, 1], 70) if (np.abs(Lz[:, 0]-q) < H/22).any() else .25 for q in zg]); Rg[-1] = .12; Rg = np.maximum(Rg, .12)
        # shell of drooping sprays in two layers: closes the crown so it is not see-through
        ns = [118, 78]
        for lay, (n_, r0, r1, dz, wk) in enumerate(((ns[0], .30, 1.0, .62, 1.0), (ns[1], .06, .60, .75, 1.15))):
            cw = np.cumsum(np.maximum(Rg, .5)); cw = np.concatenate([[0], cw])/cw[-1]
            for q in range(n_):
                z = float(np.interp((q+.5)/n_, cw, np.concatenate([[zb0-.2], zg]))); R_ = RL(z)*g.uniform(.90, 1.12)+.12; an = q*2.399963+g.normal(0, .18); d = np.array([math.cos(an), math.sin(an), 0]); sd = np.array([-d[1], d[0], 0])+UP*g.normal(0, .12); c0 = P['ctr'](z); Lc = np.clip(R_*1.15, .55, 2.3); p = c0+d*R_*r0+UP*Lc*dz*.55; e = c0+d*R_*r1-UP*Lc*dz*.45; T.card(p, e, UP*0, nrm(sd), np.clip(R_*.52*wk, .28, 1.15), tile_uv(*TILES['spruce_top', int(g.integers(4))]), 0, 1); c = np.ones((2, 3, 4), np.float32); c[..., 0] = .2; c[..., 1] = g.random(); add(c)
        n = (budget-count()-12)//8; sel = [br[int(i)] for i in np.linspace(0, len(br)-1, n)]
        for b in sel:
            pts, sv = G.branch_curve(b); p0 = P['ctr'](b['z']); L = b['L']*1.12+.12; pts = pts*(L/b['L'])+p0; a, m, e = pts[0], pts[3], pts[6]; bend = m-(a+e)/2; k = int(g.integers(4)); w = np.clip(L*.36, .30, .95); ph = g.random(); T.card(a, e, bend, sv, w, tile_uv(*TILES['spruce_top', k]), 0, 2)
            f = nrm(e-a); dn = nrm(-UP+f*(f@UP)); wv = np.clip(L*.36, .25, .75); x0, y0, w_, h_ = TILES['spruce_side', k]; off = dn*wv*((SW1-SW0)/2-SW1)/((SW1-SW0)/2)   # side card: image right = down
            T.card(a+off, e+off, bend, dn, wv, tile_uv(x0, y0, w_, h_), 0, 2); c = np.ones((8, 3, 4), np.float32); c[..., 0] = np.array([.05, .05, .35, .35, .05, .05, .35, .35]).reshape(8, 1); c[..., 1] = ph; add(c)
        a = P['ctr'](H-1.7); e = np.array([*P['ctr'](H)[:2], H+.05])
        for q in range(2): sd = np.array([math.cos(q*1.57), math.sin(q*1.57), 0]); T.card(a, e, sd*0, sd, .34, tile_uv(*TILES['spruce_top', q]), 0, 1); add(col(2, .3, .6, .5, 1))
    else:
        P = G.crown_plan(**kw); H = P['H']; zz = np.linspace(-1.5, H*.93, 8); n0 = count(); T.tube([P['ctr'](z) for z in zz], [max(.02, P['r0']*(1-max(z, 0)/H)**.9*(1.2 if z < 0 else 1)) for z in zz], 1, 5, 1, bark_uv(kind)); add(col(count()-n0, 0, 0, 0, 1)); L0 = sorted([l for l in P['limbs'] if l[2] == 0], key=lambda l: -l[1])[:{'pine': 16, 'birch': 12, 'beech': 14}[kind]]
        for pts, r, _ in L0: n0 = count(); T.tube(pts[[0, 3, 6]], [r, r*.7, r*.3], 1, 3, 1, bark_uv(kind)); add(col(count()-n0, .05, .2, g.random(), 1))
        X = np.array([p+f*l*.5 for p, f, u, l, k, _ in P['sp']]); D = np.array([f for p, f, u, l, k, _ in P['sp']]); K = (budget-count())//4; ce = X[g.choice(len(X), min(K, len(X)), replace=False)].copy()
        for _ in range(14):
            lab = np.argmin(((X[:, None]-ce[None])**2).sum(-1), 1)
            for i in range(len(ce)):
                if (lab == i).any(): ce[i] = X[lab == i].mean(0)
        nt = {'birch': 4, 'beech': 4, 'pine': 3}[kind]; sl = np.mean([s[3] for s in P['sp']])
        for i in range(len(ce)):
            m = lab == i
            if not m.any(): continue
            c = ce[i]; ax = P['ctr'](min(c[2], H*.9)); o = c-ax; o[2] *= .3; f = nrm(nrm(D[m].mean(0))*.7+nrm(o+1e-3)*.6+UP*(.15 if kind != 'birch' else -.25)); ext = np.sqrt(((X[m]-c)**2).sum(1)).mean() if m.sum() > 1 else 0; l = np.clip(sl*1.10+ext*1.45, .7, 2.2); up = nrm(UP+g.normal(0, .35, 3)); r = nrm(np.cross(f, up)); n_ = np.cross(r, f); k = int(g.integers(nt)); ph = g.random()
            T.card(c-f*l*.5, c+f*l*.5, n_*l*.10, r, l*.5, tile_uv(*TILES[kind, k]), 0, 1); r2 = nrm(n_+r*.35); T.card(c-f*l*.47, c+f*l*.47, r*l*.08, r2, l*.45, tile_uv(*TILES[kind, (k+1) % nt]), 0, 1); cc = np.ones((4, 3, 4), np.float32); cc[..., 0] = .45; cc[..., 1] = ph; add(cc)
    allv = np.concatenate([p[0] for p in T.p]).reshape(-1, 3); zb = np.linspace(0, H, 24); d = np.hypot(allv[:, 0], allv[:, 1]); rp = np.array([np.percentile(d[np.abs(allv[:, 2]-z) < H/16], 92) if (np.abs(allv[:, 2]-z) < H/16).any() else .3 for z in zb]); return finish(T, P, H, (zb, rp), cols)
def export():
    import trees_bake; g = glb.GLB(); m = g.material('tree_mid', albedo=None, double=True, alpha='MASK', cutoff=.5, rough=.85); meta = json.load(open(OUT+'/trees.json')) if os.path.exists(OUT+'/trees.json') else {}; ms = []; S_ = {}
    for n in NAMES: V, U, N, C = build(n); S_[n] = (V, U, N, C); g.mesh(n, [(V, U, N, m, C)]); ms.append(dict(name=n, tris=len(V))); print(n, len(V))
    g.save(MOD+'/trees_mid.glb'); meta['mid'] = dict(file='res://models/env/trees_mid.glb', textures=dict(albedo='tree_mid_albedo.png', normal='tree_mid_normal.png', snow='tree_mid_snow_albedo.png'), meshes=ms, note='One surface, material "tree_mid" without textures (assign the atlas). Double sided, alpha scissor 0.5. Vertex colour: R wind flex 0..1, G random phase, B ambient occlusion. Normals are already blended to a crown sphere. tree_mid_normal: RGB tangent space (OpenGL), A = AO.')
    json.dump(meta, open(OUT+'/trees.json', 'w'), indent=1); return S_
def preview():
    S_ = export(); P = []; X = 0; m = R.mat(R.imread(OUT+'/tree_mid_albedo.png', 'rgba'), rough=.8); ms = R.mat(R.imread(OUT+'/tree_mid_snow_albedo.png', 'rgba'), rough=.8); M = [m, ms, R.mat(color=(.1, .12, .05))]
    for q, n in enumerate(NAMES): V, U, N, C = S_[n]; P += [(V+np.array([X, 0, 0], np.float32), U, N, np.zeros(len(V), int)), (V+np.array([X+4, 24, 0], np.float32), U, N, np.ones(len(V), int))]; X += 10
    P.append(R.quad(0, 200, 2)); s = R.merge(P, M); bd = (np.array([-5, -5, 0.]), np.array([X, 29, 30.])); s.C = np.concatenate([np.repeat(np.concatenate([S_[n][3][..., 2:3]]*2), 3, 2) for n in NAMES]+[np.ones((len(P[-1][0]), 3, 3))]).astype(np.float32); R.save(SC+'/mid.jpg', s.render(R.view((X/2-5, -62, 12), (X/2-5, 0, 13)), 1900, 1000, fov=52, nd=12, trans=.3, bounds=bd, ss=3))
if __name__ == '__main__':
    for f in (sys.argv[1:] or ('atlas', 'preview')): globals()[f]()
