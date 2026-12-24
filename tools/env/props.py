"""Gameplay props on the shared kit atlas: ring gate, pylon, balloon, airfield, cable car, radar, bunker, boats, sheep. -> models/env/*.glb + props.json
usage: props.py [names]   preview: $ENV_SCRATCH/prop_<name>.jpg"""
import sys, os, json, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, rast as R, glb, kit_atlas as KA
from kit_atlas import TEX, PXM, A as AT
from buildings import K, X, Y, Z, v3, nrm, MOD, SC, WHITE
W = (1., .99, .97); ORG = (1., .235, .018); RED = (.74, .035, .022); DARK = (.09, .095, .10); MID = (.36, .37, .38); NAVY = (.045, .10, .24); GRN = (.10, .19, .11)
LIGHTS = {}                                                # material name -> (colour, energy)
def L_(name, col, e, rough=.4): LIGHTS[name] = (col, e, rough)
L_('ring_light', (1., .55, .12), 6.); L_('nav_red', (1., .03, .02), 5.); L_('nav_green', (.05, 1., .25), 5.); L_('strobe', (1., 1., 1.), 8.); L_('lamp_warm', (1., .78, .5), 5.)
class P(K):
    def __init__(s): super().__init__(KA); s.mn = ['kit']
    def use(s, name=None):
        name = name or 'kit'
        if name not in s.mn: s.mn.append(name)
        s.cur = s.mn.index(name); return s
    def g(s, Pt, u, v, band, tint=W, ref=(0, 0, 0), closed=False, smooth=True, hard=False):
        """grid facing away from ref (point or per-point array)"""
        Pt = np.asarray(Pt, float); d = Pt-np.asarray(ref, float); n = np.cross(Pt[:-1, 1:]-Pt[:-1, :-1], Pt[1:, :-1]-Pt[:-1, :-1]); fl = (n*(d[:-1, :-1]+d[1:, 1:])).sum() < 0; s.grid(Pt, u, v, band, tint, flip=bool(fl), closed=closed, smooth=smooth)
    def cyl(s, p, q, r0, r1=None, n=12, band='steel', tint=W, caps=(True, True), cap=None, smooth=True, rows=1, vscale=1.):
        r1 = r0 if r1 is None else r1; p, q = np.asarray(p, float), np.asarray(q, float); f = nrm(q-p); a = nrm(np.cross(f, Z if abs(f[2]) < .9 else X)); b = np.cross(f, a); th = np.linspace(0, 2*math.pi, n+1); D = a*np.cos(th)[:, None]+b*np.sin(th)[:, None]; L = np.linalg.norm(q-p); t = np.linspace(0, 1, rows+1); isc = band in s.flat
        Pt = np.array([p+f*L*x+D*(r0+(r1-r0)*x) for x in t]); hm = 1. if isc else s.band_uv(band)[2]; u = th/(2*math.pi)*(1. if isc else max(2*math.pi*max(r0, r1), .01)); s.g(Pt, u, t if isc else t*min(L*vscale, hm*rows), band, tint, ref=(p+q)/2 if False else np.array([p+f*L*x for x in t])[:, None], closed=True, smooth=smooth)
        for on, c, r, ff in ((caps[0], p, r0, -f), (caps[1], q, r1, f)):
            if on and r > 1e-4: s.disc(c, ff, r, n, cap or band, tint, D)
    def beam(s, p, q, w, h, band='steel', tint=W, ends=True): super().beam(p, q, w, h, band, tint, ends)
    def disc(s, c, f, r, n, band, tint=W, D=None):
        if D is None: a = nrm(np.cross(f, Z if abs(f[2]) < .9 else X)); b = np.cross(f, a); th = np.linspace(0, 2*math.pi, n+1); D = a*np.cos(th)[:, None]+b*np.sin(th)[:, None]
        n = len(D)-1; a = D[0]; b = np.cross(f, a); isc = band in s.flat; q = s.cell_uv(band) if isc else None; bu = None if isc else s.band_uv(band)
        def uv(d): x, y = d@a, d@b; return np.array([q[0]+(q[2]-q[0])*(.5+.5*x), q[1]+(q[3]-q[1])*(.5+.5*y)]) if isc else np.array([x*r*PXM/AT, bu[0]+(bu[1]-bu[0])*np.clip(.5+y*r/bu[2], 0, 1)])
        for j in range(1, n-1):
            i, k = (j, j+1) if np.cross(D[j]-D[0], D[j+1]-D[0])@f > 0 else (j+1, j); s.tri(c+D[0]*r, c+D[i]*r, c+D[k]*r, uv(D[0]), uv(D[i]), uv(D[k]), tint)
    def cbox(s, a, b, ch=.04, band='panel', tint=W, faces='xXyYzZ', M=None, o=(0, 0, 0)):
        """box with chamfered edges, optional 3x3 frame M (rows = axes) about o"""
        a, b = np.asarray(a, float), np.asarray(b, float); c = (a+b)/2; h = (b-a)/2; M = np.eye(3) if M is None else np.asarray(M, float); o = np.asarray(o, float); w = lambda p: o+np.asarray(p)@M
        for ax in range(3):
            for sg in (-1, 1):
                nm = 'xyz'[ax] if sg < 0 else 'XYZ'[ax]
                if nm not in faces: continue
                u_, v_ = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[ax]; e = np.eye(3); eu = e[u_]; ev = e[v_]
                if np.cross(eu, ev)[ax]*sg < 0: eu = -eu
                hu, hv = h[u_]-ch, h[v_]-ch; p = c+e[ax]*sg*h[ax]-eu*hu-ev*hv; f = s.cell if band in s.flat else s.rect; f(w(p), eu@M, ev@M, 2*hu, 2*hv, band, tint)
        E = lambda x, y, z: c+np.array([x*(h[0]-ch*(abs(x) < 1.5)), 0, 0])
        for ax in range(3):                                 # edges
            i, j = [q for q in range(3) if q != ax]; e = np.eye(3)
            for si in (-1, 1):
                for sj in (-1, 1):
                    if ch <= 0: continue
                    p = c+e[i]*si*h[i]+e[j]*sj*(h[j]-ch); q = c+e[i]*si*(h[i]-ch)+e[j]*sj*h[j]; d = e[ax]*(h[ax]-ch); n = nrm(e[i]*si+e[j]*sj); A_, B_, C_, D_ = w(p-d), w(p+d), w(q+d), w(q-d); L = 2*(h[ax]-ch)
                    if band in s.flat: x = s.cell_uv(band); U = [np.array(t) for t in ((x[0], x[1]), (x[2], x[1]), (x[2], x[3]), (x[0], x[3]))]
                    else: x = s.band_uv(band); U = [np.array(t) for t in ((0, x[0]+.4*(x[1]-x[0])), (L*PXM/AT, x[0]+.4*(x[1]-x[0])), (L*PXM/AT, x[0]+.42*(x[1]-x[0])), (0, x[0]+.42*(x[1]-x[0])))]
                    T = [(A_, B_, C_, U[0], U[1], U[2]), (A_, C_, D_, U[0], U[2], U[3])]
                    if np.cross(B_-A_, C_-A_)@(n@M) < 0: T = [(t[0], t[2], t[1], t[3], t[5], t[4]) for t in T]
                    for t in T: s.tri(*t, tint)
        if ch > 0:
            U = [np.array(t) for t in (((lambda x: ((x[0]+x[2])/2, (x[1]+x[3])/2))(s.cell_uv(band)),)*3 if band in s.flat else ((.01, (lambda x: x[0]+.4*(x[1]-x[0]))(s.band_uv(band))),)*3)]
            for sx in (-1, 1):
                for sy in (-1, 1):
                    for sz in (-1, 1): g_ = np.array([sx, sy, sz]); q = [w(c+g_*(h-ch*(1-np.eye(3)[i]))) for i in range(3)]; q = q if np.cross(q[1]-q[0], q[2]-q[0])@(g_@M) > 0 else [q[0], q[2], q[1]]; s.tri(*q, *U, tint)
    def sphere(s, c, r, n=10, m=16, band='white', tint=W, sq=(1, 1, 1), z0=-1.):
        t = np.linspace(math.asin(z0), math.pi/2, n+1); th = np.linspace(0, 2*math.pi, m+1); c = np.asarray(c, float); Pt = np.array([[c+np.array([math.cos(a)*math.cos(b)*sq[0], math.cos(a)*math.sin(b)*sq[1], math.sin(a)*sq[2]])*r for b in th] for a in t]); isc = band in s.flat; s.g(Pt, th/(2*math.pi)*(1 if isc else 2*math.pi*r), np.linspace(0, 1, n+1)*(1 if isc else s.band_uv(band)[2]*max(1, round(math.pi*r/s.band_uv(band)[2]))), band, tint, ref=c, closed=True)
    def tube(s, pts, r, n=6, band='steel', tint=W):
        pts = np.asarray(pts, float); t = np.gradient(pts, axis=0); t = t/np.linalg.norm(t, axis=1, keepdims=True); a = nrm(np.cross(t[0], Z if abs(t[0][2]) < .9 else X)); th = np.linspace(0, 2*math.pi, n+1); rings = []; r = np.broadcast_to(r, len(pts))
        for i in range(len(pts)): a = nrm(a-t[i]*(a@t[i])); b = np.cross(t[i], a); rings.append(pts[i]+r[i]*(a*np.cos(th)[:, None]+b*np.sin(th)[:, None]))
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); isc = band in s.flat; s.g(np.array(rings), th/(2*math.pi)*(1 if isc else .5), (L/L[-1]) if isc else np.minimum(L % s.band_uv(band)[2], s.band_uv(band)[2]), band, tint, ref=pts[:, None], closed=True)
    def lattice(s, p, q, w0, w1, n, r=.06, tint=W, band='steel'):
        """square lattice mast from p to q (vertical-ish)"""
        p, q = np.asarray(p, float), np.asarray(q, float); C = lambda t: [p+(q-p)*t+np.array([sx, sy, 0])*(w0+(w1-w0)*t)/2 for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        a, b = C(0), C(1)
        for i in range(4): s.beam(a[i], b[i], r*2, r*2, band, tint)
        for j in range(n):
            u, v = C(j/n), C((j+1)/n)
            for i in range(4): k = (i+1) % 4; (s.beam(u[i], v[k], r, r, band, tint, ends=False) if j % 2 else s.beam(u[k], v[i], r, r, band, tint, ends=False)); s.beam(v[i], v[k], r, r, band, tint, ends=False)
    def rail(s, pts, h=1.05, tint=W, step=1.6, r=.022, closed=False):
        """hand rail along a polyline on the floor"""
        pts = [np.asarray(p, float) for p in pts]; pts = pts+[pts[0]] if closed else pts
        for a, b in zip(pts[:-1], pts[1:]):
            L = np.linalg.norm(b-a); n = max(1, round(L/step))
            for z in (h, h*.55): s.beam(a+Z*z, b+Z*z, r*2, r*2, 'white', tint, ends=False)
            for i in range(n+1): p = a+(b-a)*i/n; s.beam(p, p+Z*h, r*2, r*2, 'white', tint, ends=False)
def vao(V, N, C, lo, hi, ground=True, amt=.72, both=False):
    s = R.Scene(V, np.zeros(V.shape[:2]+(2,), np.float32), N, np.zeros(len(V), int), [R.mat()]); p = V.reshape(-1, 3); n = N.reshape(-1, 3); G = np.cross(V[:, 1]-V[:, 0], V[:, 2]-V[:, 0]); G = np.repeat(G/np.maximum(np.linalg.norm(G, axis=1, keepdims=True), 1e-9), 3, 0); cen = np.repeat(V.mean(1), 3, 0); e = float(np.linalg.norm(hi-lo)); q = p*.94+cen*.06+G*max(.02, e*.0015); ao = s.skyvis(q, n if not ground else n, 40, 640, e*.0012, up_only=not both, bounds=(lo, hi)); K_ = np.concatenate([np.round(p*200), np.round(n*6)], 1).astype(np.int64); _, iv = np.unique(K_, axis=0, return_inverse=True); iv = iv.reshape(-1); ao = (np.bincount(iv, ao)/np.bincount(iv))[iv]; ao = np.clip(1-amt+amt*1.12*ao, 0, 1).reshape(-1, 3); C = C.copy(); C[..., :3] *= ao[..., None]; return C
def emit_glb(name, nodes, both=False, amt=.72, info=None):
    """nodes: {node name: (P, position)}"""
    g = glb.GLB(); m0 = None; prev = []; tot = 0
    for nn, (k, pos) in nodes.items():
        V, U, N, C = k.arrays(); M = np.array(k.m); C = np.clip(C, 0, 1); lo, hi = V.reshape(-1, 3).min(0)-.05, V.reshape(-1, 3).max(0)+.05; C = np.clip(vao(V, N, C, lo, hi, both=both, amt=amt), 0, 1); pr = []
        for i, mn in enumerate(k.mn):
            q = M == i
            if not q.any(): continue
            if mn == 'kit': m = g.material('kit-vcol', albedo=TEX+'/kit_albedo.jpg', normal=TEX+'/kit_normal.jpg', orm=TEX+'/kit_orm.jpg', metal=1.); pr.append((V[q], U[q], N[q], m, C[q]))
            else: c, e, r = LIGHTS[mn]; m = g.material(mn, color=tuple(min(1, .15+.8*x) for x in c), rough=r, emit=c, emit_k=e); pr.append((V[q], U[q], N[q], m))
        g.mesh(nn, pr, pos=pos); tot += len(V); Cl = C.copy(); prev.append((V+np.asarray(pos if pos is not None else (0, 0, 0), np.float32), U, N, M, k.mn, Cl))
    for i in g.j['images']: i.pop('bufferView'); i.pop('mimeType'); i['uri'] = 'tex/'+i['name']+'.jpg'
    used = sorted({a['bufferView'] for a in g.j['accessors']}); nb = bytearray(); mp = {}
    for u in used: v = g.j['bufferViews'][u]; mp[u] = len(mp); nb += b'\0'*(-len(nb) % 4); o = len(nb); nb += g.b[v['byteOffset']:v['byteOffset']+v['byteLength']]; v['byteOffset'] = o
    g.j['bufferViews'] = [g.j['bufferViews'][u] for u in used]; g.b = nb
    for a in g.j['accessors']: a['bufferView'] = mp[a['bufferView']]
    g.save(f'{MOD}/{name}.glb'); allv = np.concatenate([p[0].reshape(-1, 3) for p in prev]); lo, hi = allv.min(0), allv.max(0); f = MOD+'/props.json'; J = json.load(open(f)) if os.path.exists(f) else {}
    J[name] = dict(file=name+'.glb', nodes=list(nodes), tris=int(tot), aabb_min=[round(float(x), 2) for x in (lo[0], lo[2], -hi[1])], aabb_max=[round(float(x), 2) for x in (hi[0], hi[2], -lo[1])], **(info or {})); json.dump(J, open(f, 'w'), indent=1); print(name, 'tris', tot, 'size', np.round(hi-lo, 2), flush=True); return prev
_mats = None
def scene(prev, ground=None, extra=None):
    global _mats; V, U, N, M, C = [], [], [], [], []; names = sorted({n for p in prev for n in p[4]}|{'kit'}, key=lambda n: n != 'kit'); a = R.imread(TEX+'/kit_albedo.jpg'); mats = [R.mat(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), nor=TEX+'/kit_normal.jpg', rough=.45) if n == 'kit' else R.mat(color=tuple(min(1, .15+.8*x) for x in LIGHTS[n][0]), emit=LIGHTS[n][1]*.35) for n in names]
    for v, u, n, m, mn, c in prev: V.append(v); U.append(u); N.append(n); M.append(np.array([names.index(q) for q in mn])[m]); C.append(np.where((M[-1] == 0)[:, None, None], c[..., :3], 1))
    if ground is not None: q = R.quad(ground, 400, len(mats), n=40); mats.append(R.mat(color=(.09, .12, .05), rough=.95)); V.append(q[0]); U.append(q[1]); N.append(q[2]); M.append(q[3]); C.append(np.ones((len(q[0]), 3, 3)))
    s = R.Scene(np.concatenate(V), np.concatenate(U), np.concatenate(N), np.concatenate(M), mats); s.C = np.concatenate(C).astype(np.float32); return s
def shots(name, prev, cams, ground=None, W_=960, H_=640, sun=(-.45, -.65, .6), sky=None):
    if os.environ.get('NOPREV'): return
    s = scene(prev, ground); allv = np.concatenate([p[0].reshape(-1, 3) for p in prev]); lo, hi = allv.min(0)-.5, allv.max(0)+.5; ims = [s.render(R.view(np.array(p, float), t), W_, H_, fov=f, ss=2, nd=16, sun=sun, bounds=(lo, hi), bias=max(.01, float(np.linalg.norm(hi-lo))*.0008)) for p, t, f in cams]
    while len(ims) % 2: ims.append(ims[0]*0)
    R.save(f'{SC}/prop_{name}.jpg', np.concatenate([np.concatenate(ims[i:i+2], 1) for i in range(0, len(ims), 2)], 0))
# ======================================================================== race gate
def ring_gate():
    """ring in the XZ plane, flight direction along Y (Godot: ring in XY, fly along -Z). inner clear radius 20 m"""
    k = P(); R0 = 20.95; rad = lambda t: v3(math.cos(t), 0, math.sin(t)); NS = 24; sub = 6
    prof = [(-.80, .17), (-.95, .22), (-.95, .52), (-.80, .80), (-.55, .98), (-.20, 1.06), (.22, 1.04), (.60, .86), (.86, .55), (.96, .20), (.96, -.20), (.86, -.55), (.60, -.86), (.22, -1.04), (-.20, -1.06), (-.55, -.98), (-.80, -.80), (-.95, -.52), (-.95, -.22), (-.80, -.17)]
    pr = np.array(prof); pl = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))])
    def ringgrid(pts, ths, R_=R0): return np.array([[rad(t)*(R_+q[0])+Y*q[1] for t in ths] for q in pts])
    gap = .055/R0
    for i in range(NS):
        t0, t1 = (i-.5)*2*math.pi/NS+gap, (i+.5)*2*math.pi/NS-gap; th = np.linspace(t0, t1, sub+1); tint = W if i % 2 == 0 else ORG; ref = ringgrid([(0, 0)], th)
        for lo in range(0, len(pr)-1, 5):                   # strips keep to one atlas band row
            seg = pr[lo:lo+6]; s_ = pl[lo:lo+6]-pl[lo]; k.g(ringgrid(seg, th), (th-t0)*R0+i*.37, s_/max(s_[-1], 1e-6)*1.95 if lo in (5, 10) else s_/2.2+(.0 if lo == 0 else .98), 'panel', tint, ref=ref)
        for t, sg in ((t0, -1), (t1, 1)):                   # joint walls
            a = np.array([rad(t)*(R0+q[0])+Y*q[1] for q in pr]); b = np.array([rad(t+sg*gap)*(R0+q[0]*.88)+Y*q[1]*.90 for q in pr]); k.g(np.array([a, b]), np.linspace(0, 1, len(pr)), [0, 1], 'black', (1, 1, 1), ref=rad((t0+t1)/2)*R0, smooth=False)
    # channel floor + main light strip + two fine strips on the lips
    full = np.linspace(0, 2*math.pi, NS*sub+1); c0 = ringgrid([(0, 0)], full)
    k.g(ringgrid([(-.80, -.17), (-.74, -.17), (-.74, .17), (-.80, .17)], full), full/(2*math.pi)*40 % 1.0001, [0, .3, .6, 1], 'black', ref=ringgrid([(-3, 0)], full)*-1+2*ringgrid([(-.8, 0)], full) if False else ringgrid([(3, 0)], full))
    for i in range(NS):
        th = np.linspace((i-.5)*2*math.pi/NS+gap*2.2, (i+.5)*2*math.pi/NS-gap*2.2, sub+1); ref = ringgrid([(.5, 0)], th); k.use('ring_light'); k.g(ringgrid([(-.745, -.15), (-.80, -.12), (-.80, .12), (-.745, .15)], th), th, [0, .1, .9, 1], 'white', ref=ref)
        for sg in (-1, 1):
            a, b = np.array([-.80, .80*sg]), np.array([-.55, .98*sg]); d = b-a; n = np.array([-.18, .25*sg])/np.hypot(.18, .25)
            k.g(ringgrid([a+d*.22+n*.002, a+d*.30+n*.045, a+d*.70+n*.045, a+d*.78+n*.002], th), th, [0, .1, .9, 1], 'white', ref=ringgrid([(0, 0)], th))
        k.use()
    # marks on the front/back faces
    for ang, cell, w in ((90, 'mark1', 4.9), (270, 'mark1', 4.9), (0, 'mark2', 4.7), (180, 'mark3', 4.7)):
        for sg in (-1, 1):
            tc = math.radians(ang); h = w/8.; th = np.linspace(-w/2/R0, w/2/R0, 9); up = 1 if ang in (90, 0, 180) else -1; lr = -1 if (sg < 0) == (up > 0) else 1
            Pt = np.array([[rad(tc+lr*t)*(R0+r)+Y*sg*(1.075+(-.02 if abs(r) > .3 else 0)) for t in th] for r in (np.array([-h/2, 0, h/2])*up)]); k.g(Pt, np.linspace(0, 1, 9), [0, .5, 1], cell, (1, 1, 1), ref=rad(tc)*R0)
    # four stabiliser pods with twin ducted fans
    for a in (45, 135, 225, 315):
        t = math.radians(a); e = rad(t); tg = v3(-math.sin(t), 0, math.cos(t)); tg = tg if tg[0] > 0 else -tg; c = e*(R0+3.2)
        # strut: airfoil-like loft from ring to pod
        st = [(R0+.7, .75, .30), (R0+1.4, .52, .20), (R0+2.3, .50, .20), (R0+2.9, .70, .32)]; th = np.linspace(0, 2*math.pi, 13); Pt = np.array([[e*r+Y*math.cos(q)*w+np.cross(e, Y)*math.sin(q)*h for q in th] for r, w, h in st]); k.g(Pt, th*.5, [0, .6, 1.3, 1.9], 'panel', W, ref=np.array([e*r for r, _, _ in st])[:, None], closed=True)
        # pod body: ellipsoid-ish nacelle along Y
        ys = np.array([-1.35, -1.28, -1.05, -.6, 0, .6, 1.05, 1.28, 1.35]); rr = np.array([.0, .20, .38, .50, .54, .50, .38, .20, .0]); Pt = np.array([[c+Y*y+X*math.cos(q)*r*1.05+Z*math.sin(q)*r*.85 for q in th] for y, r in zip(ys, rr)]); k.g(Pt, th*.5, np.linspace(0, 1.95, 9), 'panel', ORG, ref=(c+Y*ys[:, None])[:, None], closed=True)
        for sg in (-1, 1):                                  # ducts, vertical thrust axis, left/right in X
            d = c+X*sg*1.72; q = np.linspace(0, 2*math.pi, 25); D = np.stack([np.cos(q), np.sin(q), 0*q], 1); prf = [(1.00, -.34), (1.02, .20), (1.08, .33), (1.17, .38), (1.27, .32), (1.31, .15), (1.27, -.12), (1.12, -.36), (1.00, -.34)]; Pt = np.array([[d+D[j]*r+Z*z for j in range(25)] for r, z in prf]); ctr = d+D*1.14; k.g(Pt[3:], q*1.15, np.linspace(0, .97, 6), 'panel', W, ref=ctr[None], closed=True); k.g(Pt[:4], np.linspace(0, 1, 25), [0, .3, .6, 1.0], 'black', (1, 1, 1), ref=ctr[None], closed=True)
            k.disc(d+Z*.04, Z, 1.01, 24, 'fan', (1, 1, 1)); k.disc(d-Z*.04, -Z, 1.01, 24, 'fan', (1, 1, 1)); k.sphere(d+Z*.02, .22, 4, 10, 'white', ORG, z0=0.); k.beam(c+X*sg*.45, c+X*sg*.78, .34, .16, 'panel', W, ends=False)
            for w in range(3): an = w*2*math.pi/3+.4; dd = v3(math.cos(an), math.sin(an), 0); k.beam(d+dd*.15-Z*.20, d+dd*1.02-Z*.20, .07, .16, 'black', (1, 1, 1), ends=False)
        k.use('nav_red' if e[0] < 0 else 'nav_green'); k.sphere(c+e*.52, .12, 4, 8, 'white'); k.use('strobe'); k.sphere(c+Y*-1.36, .07, 3, 8, 'white'); k.sphere(c+Y*1.36, .07, 3, 8, 'white'); k.use()
    # equipment boxes, antennas on the outer rim
    for a in (0, 90, 180, 270):
        t = math.radians(a); e = rad(t); tg = v3(-math.sin(t), 0, math.cos(t)); M = np.array([tg, Y, e]); k.cbox((-1.05, -.42, 0), (1.05, .42, .34), .06, 'panel', MID, M=M, o=e*(R0+.88)); k.cell(e*(R0+1.225)-tg*.36-Y*.36, *( (tg, Y) if np.cross(tg, Y)@e > 0 else (Y, tg)), .72, .72, 'grille')
        for y in (-.2, .2): k.cyl(e*(R0+1.2)+Y*y+tg*.75, e*(R0+2.3)+Y*y+tg*.75, .022, .008, 5, 'black', (1, 1, 1))
    pv = emit_glb('ring_gate', {'ring_gate': (k, None)}, both=True, amt=.55, info=dict(inner_radius_m=20.0, note='Ring stands in the XY plane, fly through along Z (symmetric). Material "ring_light" = recolourable light strips (emission + albedo). Collision: torus R=20.95, r=1.05.'))
    shots('ring_gate', pv, [((-26, -56, 6), (0, 0, 0), 60), ((8, -7.5, 21.5), (15, 0, 16.5), 50), ((-3., -12, 14), (-1, 0, 21), 42), ((16.5, -9, 21), (17.2, 0, 17.2), 40)])
# ======================================================================== pylon + balloon
def pylon():
    k = P(); H = 25.; n = 24; z = np.concatenate([np.linspace(0, .5, 3), np.linspace(1.2, 24., 40), [24.45, 24.75, 24.92, 25.]]); th = np.linspace(0, 2*math.pi, n+1); rb = lambda h: 2.45*(1-h/H)**.92+.40
    r = np.array([rb(h) for h in z]); r[0] *= .93; r[-4:] = [.44, .34, .19, 0.]; seams = [2.2, 5.6, 9.2, 12.8, 16.2, 19.4, 22.2]
    for s in seams: r *= 1-.035*np.exp(-((z-s)/.16)**2)
    cols = [RED, W, W, RED, W, RED, W, RED]; zi = lambda h: sum(h > s for s in seams)
    cuts = sorted(set([0., H]+seams)); 
    for q in range(len(cuts)-1):
        zz = np.unique(np.concatenate([[cuts[q], cuts[q+1]], z[(z > cuts[q]+.05) & (z < cuts[q+1]-.05)], [cuts[q]+.12, cuts[q+1]-.12]])); rr = np.array([rb(h) for h in zz]); hh = cuts[q+1]-cuts[q]; f = (zz-cuts[q])/hh
        rr = rr*(1+.030*np.sin(np.pi*np.clip(f, 0, 1))**.5-.02)
        if q == 0: rr[0] *= .94
        if q == len(cuts)-2: zz = np.array([cuts[q], cuts[q]+.12, 23.2, 24., 24.45, 24.75, 24.92, 25.]); rr = np.array([rb(cuts[q])*.98, rb(cuts[q]), rb(23.2)*1.02, .52, .45, .33, .18, 0.])
        puff = 1+.018*np.abs(np.sin(th*n/4)); Pt = np.array([[v3(math.cos(t)*a*p, math.sin(t)*a*p, h) for t, p in zip(th, puff)] for h, a in zip(zz, rr)]); v = (zz-zz[0])/hh*1.2; k.g(Pt, th/(2*math.pi)*16*max(1, round(rr.max()*math.pi*2/8))/max(1, round(16/(rr.max()*math.pi*2+6))), v, 'fabric', cols[q], ref=np.array([[0, 0, h] for h in zz])[:, None], closed=True)
    # printed marks wrapped on the cone
    for z0, cell, wd in ((7.4, 'mark1', 5.2), (3.9, 'mark2', 5.2), (14.5, 'mark3', 3.6)):
        for a0 in (-math.pi/2, math.pi/2):
            h = wd/4; rows = np.linspace(-h/2, h/2, 5); Pt = np.array([[v3(math.cos(a0+x/rb(z0))*(rb(z0+y)*1.035+.02), math.sin(a0+x/rb(z0))*(rb(z0+y)*1.035+.02), z0+y) for x in np.linspace(-wd/2, wd/2, 11)] for y in rows]); k.g(Pt, np.linspace(0, 1, 11), np.linspace(0, 1, 5), cell, (1, 1, 1), ref=np.array([[0, 0, z0+y] for y in rows])[:, None])
    # base: ballast ring, blowers, guy lines
    q = np.linspace(0, 2*math.pi, 25); D = np.stack([np.cos(q), np.sin(q), 0*q], 1); k.g(np.array([[D[j]*(2.78+.20*math.cos(a))+Z*(.18+.20*math.sin(a)) for j in range(25)] for a in np.linspace(-.6, math.pi+.3, 7)]), q*2.7, np.linspace(0, 1.2, 7), 'fabric', DARK, ref=(D*2.78+Z*.18)[None], closed=True)
    for a in (.5, 2.6, 4.7):
        d = v3(math.cos(a), math.sin(a), 0); M = np.array([np.cross(d, Z), d, Z]); k.cbox((-.42, 0, 0), (.42, .8, .85), .05, 'panel', (.95, .55, .03), M=M, o=d*3.0); k.disc(d*3.81+Z*.44, d, .30, 14, 'fan', (1, 1, 1))
    for i in range(6): a = i*math.pi/3+.2; d = v3(math.cos(a), math.sin(a), 0); k.cyl(d*rb(9.2)+Z*9.2, d*7.4, .018, None, 5, 'black', (1, 1, 1), caps=(False, False)); k.cbox((-.2, -.2, -.3), (.2, .2, .22), .03, 'concrete', o=d*7.4)
    pv = emit_glb('pylon', {'pylon': (k, None)}, info=dict(height_m=25., base_radius_m=2.8)); shots('pylon', pv, [((-14, -34, 7), (0, 0, 12), 50), ((-5.5, -11, 3), (0, 0, 5), 52)], ground=0.)
def target_balloon():
    k = P(); ng = 16; sub = 3; m = ng*sub; th = np.linspace(0, 2*math.pi, m+1); la = np.linspace(-math.pi/2, math.pi/2, 25); c = Z*0; bul = 1-.018*(1-np.abs(np.sin(th*ng/2)))**3
    for g_ in range(ng):
        i = np.arange(g_*sub, g_*sub+sub+1)
        for lo, hi in ((0, 4), (4, 12), (12, 20), (20, 24)):
            a = la[lo:hi+1]; Pt = np.array([[v3(math.cos(x)*math.cos(th[j]), math.cos(x)*math.sin(th[j]), math.sin(x)*1.03)*4.*(1-(1-bul[j])*math.cos(x)) for j in i] for x in a]); red = (g_ % 2 == 0) if (lo in (4, 12)) else (lo == 20); N = Pt/np.linalg.norm(Pt, axis=-1, keepdims=True)
            k.grid(Pt, th[i]*4*math.cos((a[0]+a[-1])/2)*1.0+g_*2.0, (a-a[0])/(a[-1]-a[0])*1.2, 'fabric', RED if red else W, N=N, flip=(np.cross(Pt[0, 1]-Pt[0, 0], Pt[1, 0]-Pt[0, 0])@Pt[0, 0] < 0) if lo else (np.cross(Pt[1, 1]-Pt[1, 0], Pt[2, 0]-Pt[1, 0])@Pt[1, 0] < 0))
    q = np.linspace(0, 2*math.pi, m+1); k.g(np.array([[v3(math.cos(t)*4.03, math.sin(t)*4.03, z) for t in q] for z in (-.13, .13)]), q*4, [.4, .6], 'fabric', DARK, ref=np.array([[0, 0, -.13], [0, 0, .13]])[:, None], closed=True)
    k.cyl((0, 0, -4.05), (0, 0, -4.45), .28, .20, 12, 'black', (1, 1, 1)); k.disc(v3(0, 0, 4.11), Z, .45, 16, 'red', W)
    t = P(); 
    for i in range(6): a = i*math.pi/3; t.cyl((3.2*math.cos(a), 3.2*math.sin(a), -2.6), (0, 0, -7.5), .02, None, 4, 'black', (1, 1, 1), caps=(False, False))
    t.cyl((0, 0, -7.5), (0, 0, -13), .03, None, 5, 'black', (1, 1, 1)); t.cbox((-.45, -.45, -13.9), (.45, .45, -13.), .05, 'hazard', (1, 1, 1)); t.use('strobe'); t.sphere((0, 0, -12.95), .1, 3, 8); t.use()
    pv = emit_glb('target_balloon', {'target_balloon': (k, None), 'tether': (t, None)}, amt=.5, both=True, info=dict(radius_m=4.0, note='origin = balloon centre; node "tether" hangs below (hide it when popped)')); shots('target_balloon', pv, [((-9, -17, 2), (0, 0, -4), 58), ((-5, -8.5, 3), (0, 0, 0), 55)])
if __name__ == '__main__':
    import props2
    ALL = dict(ring_gate=ring_gate, pylon=pylon, target_balloon=target_balloon, **props2.ALL)
    for n in (sys.argv[1:] or ALL): ALL[n]()
