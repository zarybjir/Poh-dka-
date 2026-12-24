"""Alpine + Norwegian building kit. Procedural modelling (metres, z up, long axis X) on the shared atlas -> models/env/bld_*.glb, buildings.json"""
import sys, os, json, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, rast as R, glb
from bld_atlas import band_uv, cell_uv, TEX, PXM, A as AT
HERE = os.path.dirname(os.path.abspath(__file__)); MOD = HERE+'/../../game/models/env'; SC = os.environ.get('ENV_SCRATCH', '/tmp/claude-0/s/607502375828/scratchpad/env')
v3 = lambda *a: np.array(a, float); X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1); nrm = lambda v: v/max(np.linalg.norm(v), 1e-12)
WHITE = (1, 1, 1)
def clip_poly(P, y0, y1):
    def half(P, f):
        o = []
        for i in range(len(P)):
            a, b = P[i], P[(i+1) % len(P)]; fa, fb = f(a), f(b)
            if fa >= -1e-9: o.append(a)
            if (fa > 1e-9 and fb < -1e-9) or (fa < -1e-9 and fb > 1e-9): t = fa/(fa-fb); o.append(a+(b-a)*t)
        return o
    P = half([np.array(p, float) for p in P], lambda p: p[1]-y0); return half(P, lambda p: y1-p[1]) if len(P) > 2 else []
FLAT0 = {'dark', 'copper', 'gold', 'white', 'flowers', 'rail'}
class K:
    def __init__(s, atlas=None):
        s.t = []; s.m = []; s.cur = 0; s.band_uv, s.cell_uv, s.flat = (atlas.band_uv, atlas.cell_uv, atlas.FLAT) if atlas else (band_uv, cell_uv, FLAT0)
    def tri(s, a, b, c, ua, ub, uc, tint=WHITE, n=None):
        nn = np.cross(b-a, c-a); l = np.linalg.norm(nn)
        if l < 1e-7: return
        nn = nn/l; N = [nn]*3 if n is None else n; s.t.append((a, b, c, ua, ub, uc, *N, tint)); s.m.append(s.cur)
    def pf(s, o, ex, ey, poly, band, tint=WHITE, u0=0., v0=0., rowk=1., flipv=False):
        """planar polygon in local (x,y) metres on a tiling band; ex x ey must point outward"""
        a, b, hm = s.band_uv(band); hm = hm*rowk; ys = [p[1] for p in poly]; y = v0+math.floor((min(ys)-v0)/hm+1e-6)*hm; o = np.asarray(o, float); k = PXM/AT/rowk
        while y < max(ys)-1e-6:
            q = clip_poly(poly, y, y+hm)
            if len(q) > 2:
                P = [o+ex*p[0]+ey*p[1] for p in q]; U = [np.array([(p[0]+u0)*k, a+(b-a)*np.clip((p[1]-y)/hm, 0, 1)]) for p in q]
                for i in range(1, len(q)-1): s.tri(P[0], P[i], P[i+1], U[0], U[i], U[i+1], tint)
            y += hm
    def rect(s, o, ex, ey, w, h, band, tint=WHITE, **k): s.pf(o, ex, ey, [(0, 0), (w, 0), (w, h), (0, h)], band, tint, **k)
    def cell(s, o, ex, ey, w, h, cell, tint=WHITE, u=(0, 1), vv=(0, 1)):
        c = s.cell_uv(cell); x0, x1 = c[0]+(c[2]-c[0])*u[0], c[0]+(c[2]-c[0])*u[1]; y0, y1 = c[1]+(c[3]-c[1])*vv[0], c[1]+(c[3]-c[1])*vv[1]; o = np.asarray(o, float); P = [o, o+ex*w, o+ex*w+ey*h, o+ey*h]; U = [np.array(q) for q in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]; s.tri(P[0], P[1], P[2], U[0], U[1], U[2], tint); s.tri(P[0], P[2], P[3], U[0], U[2], U[3], tint)
    def box(s, a, b, band, tint=WHITE, faces='xXyYzZ'):
        a, b = np.asarray(a, float), np.asarray(b, float); w = b-a
        F = dict(X=((b[0], a[1], a[2]), Y, Z, w[1], w[2]), x=((a[0], b[1], a[2]), -Y, Z, w[1], w[2]), Y=((b[0], b[1], a[2]), -X, Z, w[0], w[2]), y=((a[0], a[1], a[2]), X, Z, w[0], w[2]), Z=((a[0], a[1], b[2]), X, Y, w[0], w[1]), z=((a[0], b[1], a[2]), X, -Y, w[0], w[1]))
        for f in faces: o, ex, ey, p, q = F[f]; (s.cell if band in s.flat else s.rect)(o, ex, ey, p, q, band, tint)
    def beam(s, p, q, w, h, band='wood', tint=WHITE, ends=True):
        """box along p->q"""
        p, q = np.asarray(p, float), np.asarray(q, float); f = nrm(q-p); r = nrm(np.cross(f, Z)) if abs(f[2]) < .98 else X; u = np.cross(r, f); L = np.linalg.norm(q-p); c = p-r*w/2-u*h/2; fn = s.cell if band in s.flat else s.rect
        fn(c, f, u, L, h, band, tint) if False else None
        for o, ex, ey, a, b in ((p-r*w/2-u*h/2+f*L, -f, u, L, h), (p+r*w/2-u*h/2, f, u, L, h), (p-r*w/2+u*h/2+f*L, -f, r, L, w), (p-r*w/2-u*h/2, f, r, L, w)): fn(o, ex, ey, a, b, band, tint)
        if ends: fn(p-r*w/2-u*h/2, r, u, w, h, band, tint); fn(q+r*w/2-u*h/2, -r, u, w, h, band, tint)
    def lathe(s, c, prof, n, band, tint=WHITE, smooth=True, phase=0.):
        """prof: [(r, z)], c centre"""
        c = np.asarray(c, float); isc = band in s.flat; L = np.concatenate([[0], np.cumsum(np.hypot(np.diff([p[0] for p in prof]), np.diff([p[1] for p in prof])))]); th = np.arange(n+1)/n*2*math.pi+phase; D = np.stack([np.cos(th), np.sin(th), 0*th], 1); rm = max(p[0] for p in prof)
        va, vb, hm = (s.cell_uv(band)[1], s.cell_uv(band)[3], 1.) if isc else s.band_uv(band); T = [(prof[min(i+1, len(prof)-1)][0]-prof[max(i-1, 0)][0], prof[min(i+1, len(prof)-1)][1]-prof[max(i-1, 0)][1]) for i in range(len(prof))]
        for i in range(len(prof)-1):
            (r0, z0), (r1, z1) = prof[i], prof[i+1]; l = L[i+1]-L[i]; f0 = (L[i]/hm) % 1; f1 = f0+l/hm
            if f1 > 1.001: f0, f1 = (0, min(1, l/hm)) if l <= hm*1.6 else (0, 1)
            for j in range(n):
                if isc: q = s.cell_uv(band); ua, ub = q[0]+(q[2]-q[0])*(j/n), q[0]+(q[2]-q[0])*((j+1)/n)
                else: ua, ub = j/n*2*math.pi*rm*PXM/AT, (j+1)/n*2*math.pi*rm*PXM/AT
                P = [c+D[j]*r0+Z*z0, c+D[j+1]*r0+Z*z0, c+D[j+1]*r1+Z*z1, c+D[j]*r1+Z*z1]; U = [np.array(x) for x in ((ua, va+(vb-va)*f0), (ub, va+(vb-va)*f0), (ub, va+(vb-va)*f1), (ua, va+(vb-va)*f1))]; nn = lambda jj, ii: nrm(D[jj]*T[ii][1]-Z*T[ii][0]); N = [nn(j, i), nn(j+1, i), nn(j+1, i+1), nn(j, i+1)] if smooth else [None]*4
                s.tri(P[0], P[1], P[2], U[0], U[1], U[2], tint, N[:3] if smooth else None); s.tri(P[0], P[2], P[3], U[0], U[2], U[3], tint, [N[0], N[2], N[3]] if smooth else None)
    def grid(s, P, u, v, band, tint=WHITE, flip=False, closed=False, N=None, smooth=True):
        """smooth quad grid P[i][j]; u[j] metres along the band, v[i] metres across it (cells: 0..1). outward = dP/dj x dP/di unless flip"""
        P = np.asarray(P, float); n, m = P.shape[:2]; isc = band in s.flat; u = np.asarray(u, float); v = np.asarray(v, float); u = np.broadcast_to(u, (n, m)); v = np.broadcast_to(v[:, None] if v.ndim == 1 else v, (n, m))
        if N is None and smooth:
            di = np.gradient(P, axis=0); dj = np.empty_like(P)
            if closed: Q = np.concatenate([P[:, -2:-1], P, P[:, 1:2]], 1); dj = (Q[:, 2:]-Q[:, :-2])
            else: dj = np.gradient(P, axis=1)
            N = np.cross(dj, di); l = np.linalg.norm(N, axis=-1, keepdims=True); bad = l[..., 0] < 1e-9; N = N/np.maximum(l, 1e-12)
            for i, j in zip(*np.nonzero(bad)): q = min(max(i, 1), n-2) if n > 2 else i; N[i, j] = N[q, j] if not bad[q, j] else (0, 0, 1)
            if flip: N = -N
        if isc: c = s.cell_uv(band); fu = lambda x: c[0]+(c[2]-c[0])*x; fv = lambda y, b: c[1]+(c[3]-c[1])*y
        else: a, bb, hm = s.band_uv(band); fu = lambda x: x*PXM/AT; fv = lambda y, b: a+(bb-a)*min(1, max(0, y/hm-b))
        for i in range(n-1):
            for j in range(m-1):
                b = 0 if isc else math.floor((min(v[i, j], v[i+1, j], v[i, j+1], v[i+1, j+1]))/hm+1e-4); ix = [(i, j), (i, j+1), (i+1, j+1), (i+1, j)]; t = tint(i, j) if callable(tint) else tint
                U = [np.array([fu(u[q]), fv(v[q], b)]) for q in ix]; p = [P[q] for q in ix]; nn = [N[q] for q in ix] if smooth else None
                for T in ((0, 1, 2), (0, 2, 3)):
                    if flip: T = T[::-1]
                    s.tri(*(p[q] for q in T), *(U[q] for q in T), t, [nn[q] for q in T] if smooth else None)
    def arrays(s):
        V = np.array([t[:3] for t in s.t], np.float32); U = np.array([t[3:6] for t in s.t], np.float32); N = np.array([t[6:9] for t in s.t], np.float32); C = np.ones((len(V), 3, 4), np.float32); C[..., :3] = np.array([t[9] for t in s.t], np.float32)[:, None]; return V, U, N, C
# ---- building parts. facade frames: 0 = -Y (front), 1 = +X, 2 = +Y, 3 = -X
def facade(L, W, i): return [(v3(-L/2, -W/2, 0), X, L), (v3(L/2, -W/2, 0), Y, W), (v3(L/2, W/2, 0), -X, L), (v3(-L/2, W/2, 0), -Y, W)][i]
def shell(k, L, W, layers, pitch, gable='x', found='stone', c=(0, 0), z_eave=None, base=-3.):
    """layers: [(z0,z1,band,tint)], gable walls run up to the ridge. gable axis: ridge along X (gables on +-X) or along Y"""
    H = layers[-1][1]; span = W if gable == 'x' else L; rise = span/2*math.tan(math.radians(pitch)); c = v3(*c, 0)
    for i in range(4):
        o, ex, w = facade(L, W, i); g = (i in (1, 3)) == (gable == 'x'); out = np.cross(ex, Z)
        if found: k.rect(o+c+out*.05+Z*base, ex, Z, w, layers[0][0]-base, found, (.95, .95, .95)); k.rect(o+c+out*.05+Z*layers[0][0], ex, -out, w, .05, found)
        for n, (z0, z1, b, t) in enumerate(layers):
            P = [(0, z0), (w, z0), (w, z1), (0, z1)]
            if g and n == len(layers)-1: P = [(0, z0), (w, z0), (w, z1), (w/2, z1+rise), (0, z1)]
            k.pf(o+c, ex, Z, P, b, t, v0=z0, u0=i*2.7)
    return H, rise
def roof(k, L, W, H, pitch, band, tint=WHITE, ox=1., oy=1., th=.22, gable='x', c=(0, 0), under='wood', edge=(.8, .8, .8), ridge=True, edgeband='wood', snowstop=False):
    """two slabs with overhangs; ox along the ridge, oy over the eaves"""
    ax, ay = (X, Y) if gable == 'x' else (Y, -X); l, w = (L, W) if gable == 'x' else (W, L); a = math.radians(pitch); c = v3(*c, 0); top = H+w/2*math.tan(a); sl = (w/2+oy)/math.cos(a)
    for sg in (-1, 1):
        out = ay*sg; dn = nrm(out*math.cos(a)-Z*math.sin(a)); n = nrm(out*math.sin(a)+Z*math.cos(a)); r0 = c+Z*(top+.02); ex = ax*(-sg)*-1. ; ex = ax if sg < 0 else -ax; o = r0-ex*(l/2+ox)+dn*sl
        k.rect(o+n*th, ex, -dn, l+2*ox, sl+th*math.tan(a), band, tint, v0=0); k.rect(o+ex*(l+2*ox), -ex, -dn, l+2*ox, sl, under, (.75, .75, .75))
        k.rect(o, ex, n, l+2*ox, th, edgeband, edge)
        e_ = th*math.tan(a); k.pf(o+ex*(l+2*ox), -dn, n, [(0, 0), (sl, 0), (sl+e_, th), (0, th)], edgeband, edge); k.pf(o+(-dn)*sl, dn, n, [(0, 0), (sl, 0), (sl, th), (-e_, th)], edgeband, edge)
    if ridge: r = c+Z*(top+.02+th/math.cos(a)-.02); k.beam(r-ax*(l/2+ox), r+ax*(l/2+ox), .30, .13, band, tuple(q*.85 for q in tint))
    return top+th
def window(k, L, W, i, u, z, w, h, cell, tint=WHITE, c=(0, 0), depth=.05, frame=(.85, .85, .85)):
    o, ex, _ = facade(L, W, i); out = np.cross(ex, Z); p = o+v3(*c, 0)+ex*(u-w/2)+Z*z+out*depth; k.cell(p, ex, Z, w, h, cell, tint)
def balcony(k, L, W, i, u0, u1, z, d=1.25, c=(0, 0), flowers=True, h=1.0, rf=True):
    o, ex, _ = facade(L, W, i); out = np.cross(ex, Z); p = o+v3(*c, 0)+Z*z; q = lambda u, y, zz: p+ex*u+out*y+Z*zz; w = u1-u0
    k.rect(q(u0, 0, 0)+out*d, ex, -out, w, d, 'wood', (.9, .9, .9)); k.rect(q(u0, 0, -.16), ex, out, w, d, 'wood', (.7, .7, .7)); k.rect(q(u0, d, -.16), ex, Z, w, .16, 'wood')
    m = max(1, round(w/2.4))
    for j in range(m): a = w/m; k.cell(q(u0+j*a, d, 0), ex, Z, a, h, 'rail'); k.cell(q(u0+(j+1)*a, d-.05, 0), -ex, Z, a, h, 'rail', (.8, .8, .8))
    for u, e in ((u0, -1), (u1, 1)): k.cell(q(u, 0 if e > 0 else d, 0) if e > 0 else q(u, 0, 0)+out*0, out if e > 0 else out, Z, d, h, 'rail', u=(0, .5)) if e > 0 else k.cell(q(u, d, 0), -out, Z, d, h, 'rail', u=(0, .5))
    if flowers:
        for j in range(m): a = w/m; k.cell(q(u0+j*a+.05, d+.24, h-.12), ex, Z, a-.1, .40, 'flowers'); k.cell(q(u0+j*a+.05, d+.24, h+.28), ex, -out, a-.1, .30, 'flowers')
    for u in np.linspace(u0+.1, u1-.1, max(2, int(w/2.6)+1)): k.beam(q(u, 0, -.24), q(u, d, -.24), .14, .16, tint=(.8, .8, .8))
def chimney(k, x, y, z0, z1, w=.6, band='plaster', tint=(.8, .78, .75)): k.box((x-w/2, y-w/2, z0), (x+w/2, y+w/2, z1), band, tint, 'xXyY'); k.box((x-w/2-.07, y-w/2-.07, z1), (x+w/2+.07, y+w/2+.07, z1+.12), 'stone', (.7, .7, .7)); k.box((x-w/2+.1, y-w/2+.1, z1+.12), (x+w/2-.1, y+w/2-.1, z1+.30), 'dark', (.3, .3, .3))
def purlins(k, L, W, H, pitch, ox, gable='x'):
    a = math.tan(math.radians(pitch)); l, w = (L, W) if gable == 'x' else (W, L); ax, ay = (X, Y) if gable == 'x' else (Y, -X)
    for y in (-w/2, 0, w/2):
        z = H+(w/2-abs(y))*a-.14
        for s in (-1, 1): k.beam(ax*s*(l/2-.02)+ay*y+Z*z, ax*s*(l/2+ox-.12)+ay*y+Z*z, .2, .24, tint=(.85, .85, .85))
def row(n, w, m=1.1): return np.linspace(m, w-m, n) if n > 1 else [w/2]
def cornerboards(k, L, W, H, c=(0, 0), t=(.95, .95, .95), w=.16):
    for sx in (-1, 1):
        for sy in (-1, 1): x, y = c[0]+sx*L/2, c[1]+sy*W/2; k.box((x-w/2 if sx > 0 else x-.03, y-w/2 if sy > 0 else y-.03, 0), (x+.03 if sx > 0 else x+w/2, y+.03 if sy > 0 else y+w/2, H), 'white', t, ('X' if sx > 0 else 'x')+('Y' if sy > 0 else 'y'))
# ---- buildings
def alp_house_a():      # Tyrolean chalet, shallow shingle roof, long balconies
    k = K(); L, W = 13., 10.; z1, z2 = 2.9, 5.7; H, r = shell(k, L, W, [(.3, z1, 'plaster', WHITE), (z1, z2, 'wood', WHITE)], 23); roof(k, L, W, H, 23, 'shingle', ox=1.6, oy=1.35); purlins(k, L, W, H, 23, 1.6)
    for i in (1, 3):
        for u in (2, 5, 8): window(k, L, W, i, u, 1.0, 1.9, 1.42, 'win_green')
        for u in (2.2, 7.8): window(k, L, W, i, u, z1+.95, 1.9, 1.35, 'win_green')
        window(k, L, W, i, 5, z1+.02, 1.25, 2.2, 'win_french'); balcony(k, L, W, i, .4, 9.6, z1)
        for u in (4.1, 5.9): window(k, L, W, i, u, z2+.45, .9, 1.0, 'win_small')
    for i in (0, 2):
        for u in row(4, L, 1.8): window(k, L, W, i, u, 1.0, 1.9, 1.42, 'win_green') if not (i == 0 and abs(u-row(4, L, 1.8)[1]) < .1) else window(k, L, W, i, u, .3, 1.25, 2.3, 'door_alp')
        for u in row(4, L, 1.8): window(k, L, W, i, u, z1+.8, 1.9, 1.42, 'win_green')
    balcony(k, L, W, 0, 1., 12., z1, 1.1); chimney(k, 2.2, 1.4, z2+1, z2+3.1); return k, L, W, 'alpine', 'house', dict(p=23, H=H, roof='shingle', lay=[(0, z1, 'plaster', WHITE), (z1, z2, 'wood', WHITE)], win=('win_green', 3))
def alp_house_b():      # tall steep lake house (Hallstatt), plaster with timber gable
    k = K(); L, W = 10., 8.2; f = [.4, 3.1, 5.8, 8.2]; t = (1., .90, .72); H, r = shell(k, L, W, [(f[0], f[2], 'plaster', t), (f[2], f[3], 'wood', (1.25, 1.15, 1.05))], 47); roof(k, L, W, H, 47, 'slate', ox=.7, oy=.75, tint=(1.15, 1.05, 1.0)); purlins(k, L, W, H, 47, .7)
    for i in (1, 3):
        for z in (f[0]+.8, f[1]+.7):
            for u in (1.5, 4.1, 6.7): window(k, L, W, i, u, z, 1.75, 1.35, 'win_red')
        for u in (2.1, 6.1): window(k, L, W, i, u, f[2]+.7, 1.1, 1.3, 'win_hotel')
        window(k, L, W, i, 4.1, f[2]+.03, 1.15, 2.1, 'win_french'); balcony(k, L, W, i, .8, 7.4, f[2], 1.0)
        for u in (3.2, 5.): window(k, L, W, i, u, f[3]+.9, .9, 1., 'win_small')
    for i in (0, 2):
        for z in (f[0]+.8, f[1]+.7, f[2]+.65):
            for j, u in enumerate((1.5, 3.9, 6.2, 8.5)): window(k, L, W, i, u, f[0], 1.2, 2.3, 'door_alp') if (i == 0 and z < 2 and j == 2) else window(k, L, W, i, u, z, 1.75 if z < 6 else 1.1, 1.35, 'win_red' if z < 6 else 'win_hotel')
    for sx in (-2.4, 2.2):  # dormers
        D = 1.7; yb = -W/2+.7; zb = f[3]+.75; k.rect((sx-D/2, yb, zb), X, Z, D, 1.6, 'wood'); window(k, L, W, 0, 0, 0, 0.01, .01, 'dark') if False else k.cell(v3(sx-.55, yb-.04, zb+.35), X, Z, 1.1, 1.15, 'win_hotel')
        for s in (-1, 1): dp = 1.9; k.pf((sx+s*D/2, yb if s > 0 else yb+dp, zb), Y*s, Z, [(0, 0), (dp, 1.6), (0, 1.6)] if s > 0 else [(dp, 0), (dp, 1.6), (0, 1.6)], 'wood'); o = v3(sx, yb-.35, zb+2.25); e = nrm(v3(s*(D/2+.25), 0, -.75)); w = math.hypot(D/2+.25, .75); q = o+e*w; k.rect(q if s < 0 else q+Y*3., Y*(-1 if s < 0 else 1)*-1. if s < 0 else -Y, -e, 3., w, 'slate') if s > 0 else k.rect(q+Y*3., -Y, -e, 3., w, 'slate') if False else k.pf(o if s > 0 else o+Y*3., (e if s > 0 else e), (Y if s > 0 else -Y), [(0, 0), (w, 0), (w, 3), (0, 3)], 'slate')
        k.pf((sx-D/2, yb, zb+1.6), X, Z, [(0, 0), (D, 0), (D/2, .62)], 'wood')
    chimney(k, -1., 1.1, H+2.4, H+5.6); return k, L, W, 'alpine', 'house', dict(p=47, H=H, roof='slate', lay=[(0, f[2], 'plaster', t), (f[2], f[3], 'wood', (1.25, 1.15, 1.05))], win=('win_red', 3))
def alp_house_c():      # red tile farmhouse, white, with timber barn half
    k = K(); L, W = 18., 9.6; z1, z2 = 2.9, 5.5; H = z2; roof(k, L, W, H, 36, 'tiles', ox=.8, oy=.95); shell(k, 10.5, W, [(.3, z2, 'plaster', WHITE)], 36, c=(-3.75, 0)); shell(k, 7.5, W, [(.3, z1, 'plaster', (.92, .9, .87)), (z1, z2, 'wood', (1.1, 1.05, 1.)),], 36, c=(5.25, 0)); purlins(k, L, W, H, 36, .8); c = (-3.75, 0); l = 10.5
    for i in (0, 2):
        for j, u in enumerate(row(4, l, 1.6)): window(k, l, W, i, u, .3, 1.25, 2.3, 'door_alp', c=c) if (i == 0 and j == 2) else window(k, l, W, i, u, 1.0, 1.9, 1.42, 'win_green', c=c); window(k, l, W, i, u, z1+.75, 1.9, 1.42, 'win_green', c=c)
        window(k, 7.5, W, i, 3.75, .3, 3.0, 2.6, 'door_barn', c=(5.25, 0)); window(k, 7.5, W, i, 3.75, z1+.6, .9, 1., 'win_small', c=(5.25, 0))
    for u in (1.8, 4.8, 7.8): window(k, l, W, 3, u, 1., 1.9, 1.42, 'win_green', c=c); window(k, l, W, 3, u, z1+.75, 1.9, 1.42, 'win_green', c=c)
    for u in (3.7, 5.9): window(k, l, W, 3, u, z2+.8, .9, 1., 'win_small', c=c); window(k, 7.5, W, 1, u, z1+.6, .9, 1., 'win_small', c=(5.25, 0))
    balcony(k, l, W, 3, 1.2, 8.4, z1, 1.1, c=c); chimney(k, -5.5, .8, H+2., H+4.6); chimney(k, -.5, -.6, H+2.2, H+4.7); return k, L, W, 'alpine', 'house', dict(p=36, H=H, roof='tiles', lay=[(0, H, 'plaster', WHITE)], win=('win_green', 3))
def alp_house_d():      # small dark chalet on a stone base, gable to the front (Y ridge is modelled as X ridge)
    k = K(); L, W = 9., 7.4; z1, z2 = 2.5, 4.9; H, r = shell(k, L, W, [(-.2, z1, 'stone', (1.15, 1.1, 1.05)), (z1, z2, 'wood', (.8, .72, .65))], 31); roof(k, L, W, H, 31, 'shingle', ox=1.5, oy=1.1, tint=(.85, .85, .88)); purlins(k, L, W, H, 31, 1.5)
    for i in (1, 3):
        for u in (1.8, 5.6): window(k, L, W, i, u, .9, 1., 1.05, 'win_small'); window(k, L, W, i, u, z1+.9, 1.2, 1.2, 'win_hotel')
        window(k, L, W, i, 3.7, z1+.02, 1.2, 2.1, 'win_french'); balcony(k, L, W, i, .5, 6.9, z1, 1.2); window(k, L, W, i, 3.7, z2+.55, .9, 1., 'win_small')
    for i in (0, 2):
        for j, u in enumerate((1.6, 4.5, 7.4)): window(k, L, W, i, u, 0, 1.2, 2.2, 'door_alp') if (i == 0 and j == 1) else window(k, L, W, i, u, .9, 1., 1.05, 'win_small'); window(k, L, W, i, u, z1+.85, 1.2, 1.2, 'win_hotel')
    chimney(k, -1.8, .9, H+1., H+3., .7, 'stone', (.9, .9, .9)); return k, L, W, 'alpine', 'house', dict(p=31, H=H, roof='shingle', lay=[(0, z1, 'stone', WHITE), (z1, z2, 'wood', (.8, .72, .65))], win=('win_hotel', 2))
def alp_barn():
    k = K(); L, W = 12., 8.; H, r = shell(k, L, W, [(.1, 4., 'wood', (.95, .85, .78))], 29); roof(k, L, W, H, 29, 'shingle', ox=.9, oy=1.1, tint=(.8, .82, .86)); purlins(k, L, W, H, 29, .9)
    window(k, L, W, 0, 6, .1, 3.2, 3.2, 'door_barn'); window(k, L, W, 2, 3, .1, 3.2, 3.2, 'door_barn'); window(k, L, W, 1, 4, 3.9, 1.8, 1.8, 'door_barn')
    for u in (2., 10.): window(k, L, W, 0, u, 1.7, .9, .9, 'win_small')
    for u in (1.5, 6.5): window(k, L, W, 1, u, 1.6, .9, .9, 'win_small'); window(k, L, W, 3, u, 1.6, .9, .9, 'win_small')
    for i in range(4): k.box((-5.6+i*.05, W/2+.02, .0+i*.32), (-1.2-i*.1, W/2+.5, .3+i*.32), 'dark', (1.5, 1.3, 1.1), 'xXYZ')
    return k, L, W, 'alpine', 'barn', dict(p=29, H=H, roof='shingle', lay=[(0, H, 'wood', (.95, .85, .78))], win=('win_small', 2))
def hotel(k, L, W, floors, fh, p, roofb, tint, cell, c=(0, 0), rt=WHITE, ox=1.3, oy=1.3, bal=(0, 1, 3), woodtop=True, z0=.5):
    H = z0+floors*fh; top = floors-1 if woodtop else floors; lay = [(z0, z0+top*fh, 'plaster', tint)]+([(z0+top*fh, H, 'wood', (1.1, 1., .95))] if woodtop else []); shell(k, L, W, lay, p, c=c); roof(k, L, W, H, p, roofb, rt, ox=ox, oy=oy, c=c); n = int(L/2.7)
    for f in range(floors):
        z = z0+f*fh
        for i in (0, 2):
            for j, u in enumerate(row(n, L, 1.5)):
                if f == 0 and i == 0 and abs(j-n//2) < 1: window(k, L, W, i, u, z, 2.2, 2.6, 'win_french', c=c)
                else: window(k, L, W, i, u, z+(.05 if (f and i in bal) else .75), 1.25, 2.25 if (f and i in bal) else 1.5, 'win_french' if (f and i in bal) else cell, c=c)
        for i in (1, 3):
            for u in row(max(2, int(W/3.1)), W, 1.9): window(k, L, W, i, u, z+.75, 1.3, 1.5, cell, c=c)
        if f:
            if 0 in bal: balcony(k, L, W, 0, .6, L-.6, z, 1.35, c=c, flowers=True)
            for i in (1, 3):
                if i in bal and f == floors-1: balcony(k, L, W, i, 1., W-1., z, 1.2, c=c)
    return H, lay
def alp_hotel_a():
    k = K(); L, W = 27., 14.; H, lay = hotel(k, L, W, 4, 2.9, 25, 'shingle', (1., .95, .85), 'win_hotel'); purlins(k, L, W, H, 25, 1.3)
    for i in (1, 3):
        for u in (5.2, 8.8): window(k, L, W, i, u, H+.7, 1.3, 1.5, 'win_hotel')
    chimney(k, 6, 1.5, H+2, H+4.6, .9); chimney(k, -8, -1.2, H+2, H+4.6, .9); k.box((-3., -W/2-3.2, 2.95), (3., -W/2-.05, 3.2), 'wood'); 
    for x in (-2.7, 2.7): k.box((x-.14, -W/2-3., -.5), (x+.14, -W/2-2.72, 2.95), 'wood', faces='xXyY')
    return k, L, W, 'alpine', 'large', dict(p=25, H=H, roof='shingle', lay=[(0, lay[0][1], 'plaster', (1., .95, .85)), (lay[1][0], H, 'wood', (1.1, 1., .95))], win=('win_hotel', 4, 2, .95))
def alp_hotel_b():      # historic guesthouse, yellow render, steep red roof with dormers
    k = K(); L, W = 23., 13.; H, lay = hotel(k, L, W, 3, 3.2, 45, 'tiles', (1.05, .86, .52), 'win_hotel', ox=.5, oy=.6, bal=(), woodtop=False, rt=(.9, .9, .92))
    for i in (0, 2):
        o, ex, w = facade(L, W, i); out = np.cross(ex, Z); 
        for u in (3.2, 8.7, 14.3, 19.8):
            q = o+ex*u-out*1.1+Z*(H+.55); D = 1.7; k.rect(q-ex*D/2, ex, Z, D, 1.75, 'plaster', (1.05, .86, .52)); k.cell(q-ex*.55+out*.04+Z*.3, ex, Z, 1.1, 1.3, 'win_hotel'); k.pf(q-ex*D/2+Z*1.75, ex, Z, [(0, 0), (D, 0), (D/2, .7)], 'plaster', (1.05, .86, .52))
            for s in (-1, 1):
                sd = q+ex*s*D/2; k.pf(sd if s > 0 else sd-out*1.75, -out if s > 0 else out, Z, [(0, 0), (1.75, 1.75), (0, 1.75)] if s > 0 else [(1.75, 0), (1.75, 1.75), (0, 1.75)], 'plaster', (.95, .78, .47)); e = nrm(ex*s*(D/2+.22)-Z*.85); wd = math.hypot(D/2+.22, .85); r0 = q+Z*2.62+out*.3; k.pf(r0 if s < 0 else r0-out*2.9, e, (-out if s < 0 else out), [(0, 0), (wd, 0), (wd, 2.9), (0, 2.9)], 'tiles', (.9, .9, .92))
    for i in (1, 3):
        for z, us in ((H+.9, (3.6, 6.5, 9.4)), (H+3.6, (6.5,))):
            for u in us: window(k, L, W, i, u, z, 1.2, 1.5, 'win_hotel')
    for x, y in ((-6, 1.2), (5.5, -1.)): chimney(k, x, y, H+4, H+7.4, .9)
    for z in (3.7, 6.9): 
        for i in range(4): o, ex, w = facade(L, W, i); out = np.cross(ex, Z); k.rect(o+Z*(z-.18)+out*.07, ex, Z, w, .2, 'plaster', (1.1, 1.08, 1.0))
    return k, L, W, 'alpine', 'large', dict(p=45, H=H, roof='tiles', lay=[(0, H, 'plaster', (1.05, .86, .52))], win=('win_hotel', 4, 2, .8))
def alp_church():       # baroque village church with onion tower
    k = K(); L, W = 20., 9.6; Hn = 8.; cx = 3.2; c = (cx, 0); shell(k, L, W, [(.4, Hn, 'plaster', WHITE)], 46, c=c); roof(k, L, W, Hn, 46, 'slate', ox=.35, oy=.5, c=c, tint=(1.1, .95, .9))
    for i in (0, 2):
        for u in (3.2, 7.4, 11.6, 15.8): window(k, L, W, i, u, 2.6, 1.5, 3.9, 'win_arch', c=c)
    # apse
    n = 8; r = 3.6; a0 = L/2+cx; pts = [(a0+r*math.cos(t), r*math.sin(t)) for t in np.linspace(-math.pi/2, math.pi/2, 6)]
    for i in range(5):
        p, q = v3(*pts[i], 0), v3(*pts[i+1], 0); ex = nrm(q-p); w = np.linalg.norm(q-p); k.rect(p-Z*3, ex, Z, w, 3.4, 'stone'); k.rect(p+Z*.4, ex, Z, w, 6.4, 'plaster', v0=.4); (i in (1, 3)) and k.cell(p+ex*(w/2-.6)+np.cross(ex, Z)*.05+Z*2.4, ex, Z, 1.2, 3.1, 'win_arch'); ap = v3(a0-.2, 0, 10.2); o_ = np.cross(ex, Z)*.3; P0, P1 = p*1+Z*6.75+o_, q*1+Z*6.75+o_; m = (P0+P1)/2; ey = ap-m; h = np.linalg.norm(ey); k.pf(P0, ex, nrm(ey), [(0, 0), (w, 0), (w/2, h)], 'slate', (1.1, .95, .9))
    # tower
    T = 5.; tx = cx-L/2-T/2+.35; Ht = 19.; shell(k, T, T, [(.4, Ht, 'plaster', WHITE)], 1., c=(tx, 0))
    for z in (8.2, 13.6, Ht-.05): k.box((tx-T/2-.14, -T/2-.14, z), (tx+T/2+.14, T/2+.14, z+.28), 'plaster', (1.05, 1.02, .98))
    for i in range(4):
        window(k, T, T, i, T/2, 14.1, 1.3, 2.6, 'win_arch', c=(tx, 0)); o, ex, w = facade(T, T, i); k.cell(o+v3(tx, 0, 0)+ex*(T/2-1.05)+np.cross(ex, Z)*.07+Z*16.75, ex, Z, 2.1, 2.1, 'clock')
    window(k, T, T, 3, T/2, .4, 1.8, 3., 'door_alp', c=(tx, 0)); window(k, T, T, 0, T/2, 9.6, .8, 1.6, 'win_arch', c=(tx, 0)); window(k, T, T, 2, T/2, 9.6, .8, 1.6, 'win_arch', c=(tx, 0))
    pr = [(3.75, 0), (3.3, .35), (2.45, 1.0), (1.95, 1.75), (2.2, 2.5), (2.65, 3.3), (2.72, 4.0), (2.35, 4.9), (1.5, 5.8), (.75, 6.5), (.5, 7.0), (.55, 7.5), (.78, 7.9), (.6, 8.5), (.22, 9.2), (.06, 11.2)]; k.lathe((tx, 0, Ht+.2), pr, 8, 'copper', (.36, .50, .47), phase=math.pi/8); k.lathe((tx, 0, Ht+10.7), [(.03, 0), (.28, .22), (.03, .5)], 8, 'gold'); k.box((tx-.05, -.05, Ht+11), (tx+.05, .05, Ht+13), 'gold'); k.box((tx-.05, -.5, Ht+12.15), (tx+.05, .5, Ht+12.27), 'gold')
    return k, L+T, W, 'alpine', 'church', dict(p=46, H=Hn, roof='slate', lay=[(0, Hn, 'plaster', WHITE)], win=('win_arch', 2), body=(L, W, c), tower=(tx, T, Ht, 'onion'))
RED, YEL, WHT = (.40, .055, .038), (.93, .62, .22), (1.05, 1.04, 1.0)
def nor_house(L, W, tint, roofb, rt, p, floors=1.6, porch=True, rs=.2, dormer=False):
    k = K(); z0 = .55; H = z0+(2.7 if floors < 1.8 else 5.3); shell(k, L, W, [(z0, H, 'boards', tint)], p); roof(k, L, W, H, p, roofb, rt, ox=.45, oy=.5, th=rs, edgeband='white' , edge=(.95, .95, .95), under='boards') if False else roof(k, L, W, H, p, roofb, rt, ox=.45, oy=.5, th=rs, edge=(.95, .95, .95), edgeband='boards', under='boards', ridge=roofb != 'grass')
    cornerboards(k, L, W, H); n = int(L/2.6); zs = [z0+.8]+([z0+3.4] if floors > 1.8 else [])
    for i in (0, 2):
        for z in zs:
            for j, u in enumerate(row(n, L, 1.5)): window(k, L, W, i, u, z0, 1.15, 2.3, 'door_nor') if (i == 0 and z == zs[0] and j == n//2) else window(k, L, W, i, u, z, 1.2, 1.4, 'win_nor')
    for i in (1, 3):
        for z in zs:
            for u in row(2 if W < 9 else 3, W, 2.): window(k, L, W, i, u, z, 1.2, 1.4, 'win_nor')
        for u in ((W/2-1, W/2+1) if p > 35 else (W/2,)): window(k, L, W, i, u, H+.55, 1.05, 1.25, 'win_nor')
    if porch:
        u = row(n, L, 1.5)[n//2]-L/2; y = -W/2; k.box((u-1.3, y-1.6, -1.), (u+1.3, y, z0-.05), 'stone'); 
        for s in (-1, 1): k.box((u+s*1.15-.07, y-1.55, z0-.05), (u+s*1.15+.07, y-1.41, z0+2.3), 'white')
        for s in (-1, 1): e = nrm(v3(s*1.55, 0, -.8)); r = v3(u, y-1.85, z0+3.2); w = math.hypot(1.55, .8); k.pf(r if s > 0 else r+Y*1.95, e, Y*s, [(0, 0), (w, 0), (w, 1.95), (0, 1.95)], roofb, rt)
        k.pf((u-1.45, y-1.7, z0+2.3), X, Z, [(0, 0), (2.9, 0), (1.45, .78)], 'boards', tint)
    chimney(k, L*.14, .5, H+1.2, H+W/2*math.tan(math.radians(p))+1.1, .65, 'stone', (.8, .75, .7)); return k, L, W, 'norwegian', 'house', dict(p=p, H=H, roof=roofb, rt=rt, lay=[(0, H, 'boards', tint)], win=('win_nor', 3))
def nor_house_red(): return nor_house(10.5, 7.6, RED, 'slate', (1.05, 1.05, 1.1), 42)
def nor_house_white(): return nor_house(12.5, 8.4, WHT, 'slate', (.85, .85, .9), 38, floors=2)
def nor_house_yellow(): return nor_house(11., 7.2, YEL, 'grass', (1., 1., 1.), 30, rs=.34)
def nor_barn():
    k = K(); L, W = 21., 10.; H = 5.2; shell(k, L, W, [(-.1, 1.2, 'stone', WHITE), (1.2, H, 'boards', RED)], 40, found=None); 
    for i in range(4): o, ex, w = facade(L, W, i); k.rect(o-Z*3, ex, Z, w, 2.9, 'stone')
    roof(k, L, W, H, 40, 'metal', (.42, .44, .47), ox=.5, oy=.55, edgeband='boards', edge=(.95, .95, .95), under='boards'); cornerboards(k, L, W, H); window(k, L, W, 0, 10.5, 1.2, 3.8, 3.7, 'door_barn'); window(k, L, W, 1, 5, 1.2, 3.4, 3.4, 'door_barn')
    k.pf((-2.2, -W/2, 1.2), X, nrm(v3(0, -6., -1.7)), [(0, 0), (4.4, 0), (4.4, 6.2), (0, 6.2)][::-1], 'stone', (.8, .8, .8)); 
    for s in (-1, 1): k.pf((s*2.2, -W/2 if s < 0 else -W/2-6, -.5), Y*(1 if s > 0 else -1), Z, [(0, 0), (6, 0), (6, 1.7)] if s > 0 else [(0, 0), (6, 0), (0, 1.7)], 'stone', (.7, .7, .7))
    for i in (0, 2):
        for u in (2, 4.5, 16.5, 19): window(k, L, W, i, u, 1.9, 1., 1., 'win_nor')
    for u in (2.2, 7.8): window(k, L, W, 3, u, 1.9, 1., 1., 'win_nor'); 
    for i in (1, 3): window(k, L, W, i, 5, H+1.2, 1., 1.2, 'win_nor')
    k.box((-.9, -.9, H+3.6), (.9, .9, H+5.2), 'boards', RED, 'xXyY'); k.lathe((0, 0, H+5.2), [(1.5, -.1), (.04, 1.1)], 4, 'metal', (.42, .44, .47), False, math.pi/4); return k, L, W, 'norwegian', 'barn', dict(p=40, H=H, roof='metal', rt=(.42, .44, .47), lay=[(0, 1.2, 'stone', WHITE), (1.2, H, 'boards', RED)], win=('win_nor', 3))
def nor_church():       # white wooden church with a west tower and spire
    k = K(); L, W = 17., 9.; H = 6.2; cx = 2.4; c = (cx, 0); shell(k, L, W, [(.6, H, 'boards', WHT)], 50, c=c); roof(k, L, W, H, 50, 'slate', (.8, .8, .85), ox=.3, oy=.45, c=c, edgeband='boards', edge=(.95, .95, .95), under='boards'); cornerboards(k, L, W, H, c)
    for i in (0, 2):
        for u in (2.6, 6.6, 10.6, 14.4): window(k, L, W, i, u, 1.9, 1.35, 3.3, 'win_arch', c=c)
    sx = cx+L/2+2.4; sh = (5., 6.4); shell(k, *sh, [(.6, 4.6, 'boards', WHT)], 50, c=(sx, 0)); roof(k, *sh, 4.6, 50, 'slate', (.8, .8, .85), ox=.25, oy=.4, c=(sx, 0), edgeband='boards', edge=(.95, .95, .95), under='boards'); window(k, *sh, 1, 3.2, 1.8, 1.2, 2.7, 'win_arch', c=(sx, 0)); 
    T = 4.6; tx = cx-L/2-T/2+.4; Ht = 14.; shell(k, T, T, [(.6, Ht, 'boards', WHT)], 1., c=(tx, 0)); cornerboards(k, T, T, Ht, (tx, 0))
    for z in (7.6, Ht-.06): k.box((tx-T/2-.2, -T/2-.2, z), (tx+T/2+.2, T/2+.2, z+.3), 'white')
    for i in range(4): window(k, T, T, i, T/2, 10., 1.4, 2.7, 'win_arch', c=(tx, 0)); (i != 3) and window(k, T, T, i, T/2, 4., 1., 2., 'win_arch', c=(tx, 0))
    window(k, T, T, 3, T/2, .6, 1.7, 2.8, 'door_nor', c=(tx, 0)); k.box((tx-T/2-1.4, -1.5, -2), (tx-T/2, 1.5, .5), 'stone', faces='xyYZ')
    k.lathe((tx, 0, Ht+.24), [(3.55, 0), (2.2, 1.0), (1.55, 2.6), (.05, 12.5)], 8, 'slate', (.8, .8, .85), True, math.pi/8); k.lathe((tx, 0, Ht+12.6), [(.02, 0), (.24, .2), (.02, .45)], 8, 'gold'); k.box((tx-.04, -.04, Ht+13), (tx+.04, .04, Ht+14.6), 'gold'); k.box((tx-.04, -.4, Ht+13.9), (tx+.04, .4, Ht+14.), 'gold')
    return k, 26., W, 'norwegian', 'church', dict(p=50, H=H, roof='slate', rt=(.8, .8, .85), lay=[(0, H, 'boards', WHT)], win=('win_arch', 2), body=(L, W, c), tower=(tx, T, Ht, 'spire'))
def far(k0, L, W, f):
    """<=60 tris"""
    k = K(); l, w, c = f.get('body', (L, W, (0, 0))); H = f['H']; p = f['p']; rt = f.get('rt', WHITE); rise = w/2*math.tan(math.radians(p)); fb = lambda o, ex, ey, P, b, t: (lambda a, bb, hm: [k.tri(*(o+ex*q[0]+ey*q[1] for q in tr), *(np.array([q[0]*PXM/AT, a+(bb-a)*min(1, max(0, (q[1]-min(y[1] for y in P))/(max(y[1] for y in P)-min(y[1] for y in P))))]) for q in tr), t) for tr in [(P[0], P[i], P[i+1]) for i in range(1, len(P)-1)]])(*band_uv(b))
    for i in range(4):
        o, ex, ww = facade(l, w, i); o = o+v3(*c, 0)
        for n, (z0, z1, b, t) in enumerate(f['lay']):
            z0 = -3 if n == 0 else z0; last = n == len(f['lay'])-1; fb(o, ex, Z, [(0, z0), (ww, z0), (ww, z1), (ww/2, z1+rise), (0, z1)] if (last and i in (1, 3)) else [(0, z0), (ww, z0), (ww, z1), (0, z1)], b, t)
        cell, m, rw, asp = (tuple(f['win'])+(1, 1.25))[:4] if len(f['win']) > 2 else (*f['win'], 1, 1.25 if 'tower' not in f else .42); m = min(m, 3) if rw == 1 else m; m = m if i in (0, 2) else 0
        for u in (row(m, ww, ww/(2*m)) if m else []):
            for q in range(rw): hh = min(H/rw*.44, ww/m*.72/asp); k.cell(o+ex*(u-hh*asp/2)+np.cross(ex, Z)*.05+Z*(H*(q+.5)/rw+.15*H/rw-hh/2), ex, Z, hh*asp, hh, cell)
    a = math.radians(p); oy = .9
    for s in (-1, 1): out = Y*s; dn = nrm(out*math.cos(a)-Z*math.sin(a)); ex = X if s < 0 else -X; sl = (w/2+oy)/math.cos(a); r = v3(*c, H+rise+.25); fb(r-ex*(l/2+.8)+dn*sl, ex, -dn, [(0, 0), (l+1.6, 0), (l+1.6, sl), (0, sl)], f['roof'], rt)
    if 'tower' in f:
        tx, T, Ht, kind = f['tower']; b, t = f['lay'][0][2:]
        for i in range(4): o, ex, ww = facade(T, T, i); fb(o+v3(tx, 0, 0), ex, Z, [(0, -3), (ww, -3), (ww, Ht), (0, Ht)], b, t)
        k.lathe((tx, 0, Ht), [(3.4, 0), (2.0, 1.4), (2.7, 3.6), (.3, 7.5), (.05, 11)] if kind == 'onion' else [(3.4, 0), (1.5, 2.8), (.05, 12.5)], 4, 'copper' if kind == 'onion' else 'slate', (.36, .50, .47) if kind == 'onion' else rt, True, math.pi/4)
    return k
ALL = [alp_house_a, alp_house_b, alp_house_c, alp_house_d, alp_barn, alp_hotel_a, alp_hotel_b, alp_church, nor_house_red, nor_house_white, nor_house_yellow, nor_barn, nor_church]
def vao(V, N, C, L, W, H):
    """sky visibility into vertex colour (under eaves, balconies)"""
    s = R.Scene(V, np.zeros(V.shape[:2]+(2,), np.float32), N, np.zeros(len(V), int), [R.mat()]); p = V.reshape(-1, 3); n = N.reshape(-1, 3); cen = np.repeat(V.mean(1), 3, 0); q = p*.9+cen*.1+n*.12; q[:, 2] = np.maximum(q[:, 2], .1); g = np.array([[-60, -60, -.05], [60, -60, -.05], [60, 60, -.05], [-60, 60, -.05]], np.float32)
    ao = s.skyvis(q, n, 40, 512, .05, bounds=(np.array([-L*.8, -W*1.1, -1.]), np.array([L*.8, W*1.1, H+2]))); ao = np.clip(.38+.75*ao, 0, 1).reshape(-1, 3); C = C.copy(); C[..., :3] *= ao[..., None]; return C
def main(names):
    info = []; prev = []; x = 0
    for f in ALL:
        n = f.__name__
        if names and n not in names: continue
        k, L, W, reg, cat, fp = f(); V, U, N, C = k.arrays(); kf = far(k, L, W, fp); F = kf.arrays(); H = float(V[..., 2].max()); Cm = vao(V, N, C, L, W, H); Cf = F[3].copy(); mx = C[..., :3].max(); g = glb.GLB(); fac = 1.0
        # tints above 1 cannot live in 8-bit colours: scale through the material factor
        fac = 1.; Cm = np.clip(Cm, 0, 1); Cf = np.clip(Cf, 0, 1)
        m = g.material('buildings-vcol', albedo=TEX+'/buildings_albedo.jpg', normal=TEX+'/buildings_normal.jpg', orm=TEX+'/buildings_orm.jpg', color=(fac, fac, fac, 1) if fac == 1 else (1, 1, 1, 1), metal=1.); g.mesh(n, [(V, U, N, m, np.clip(Cm*(1 if fac == 1 else 1), 0, 1))]); g.mesh(n+'_far', [(F[0], F[1], F[2], m, np.clip(Cf, 0, 1))]); prev.append((n, V, U, N, Cm*np.array([fac, fac, fac, 1]), F, Cf*fac))
        info.append(dict(id=n, region=reg, category=cat, size=[round(float(np.ptp(V[..., 0])), 2), round(float(np.ptp(V[..., 1])), 2), round(H, 2)], footprint=[L, W], tris=len(V), far_tris=len(F[0]), eave_h=round(fp['H'], 2))); print(info[-1], fac, flush=True); g.j['_n'] = n; del g.j['_n']; SAVE.append((n, g))
    return info, prev
SAVE = []
def export(info):
    """one GLB with all buildings (shared atlas embedded once would be repeated per file) -> per-building GLBs reference external textures"""
    for n, g in SAVE:
        for i in g.j['images']: nm = i['name']; i.pop('bufferView'); i.pop('mimeType'); i['uri'] = f'tex/{nm}.jpg'
        used = sorted({a['bufferView'] for a in g.j['accessors']}); nb = bytearray(); mp = {}
        for u in used: v = g.j['bufferViews'][u]; mp[u] = len(mp); nb += b'\0'*(-len(nb) % 4); o = len(nb); nb += g.b[v['byteOffset']:v['byteOffset']+v['byteLength']]; v['byteOffset'] = o
        g.j['bufferViews'] = [g.j['bufferViews'][u] for u in used]; g.b = nb
        for a in g.j['accessors']: a['bufferView'] = mp[a['bufferView']]
        g.save(f'{MOD}/{n}.glb')
    json.dump(dict(note='GLB per building: node <id> (near) and <id>_far (<=60 tris). Metres, origin at ground centre, long axis X, foundations 3 m below ground. One material "buildings" (named buildings-vcol in the file: the Godot importer enables sRGB vertex colour as albedo), textures in models/env/tex/ (shared). Vertex colour = tint x ambient occlusion, sRGB encoded. size = [x, z, height above ground incl. overhangs]; footprint = wall size [x, z].', buildings=info), open(MOD+'/buildings.json', 'w'), indent=1)
def preview(prev, out, el=.35, far_=False):
    a = R.imread(TEX+'/buildings_albedo.jpg'); a4 = np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]); M = []; P = []; ims = []
    import cv2; rough = R.imread(TEX+'/buildings_orm.jpg')
    for q, (n, V, U, N, C, F, Cf) in enumerate(prev):
        if far_: V, U, N = F[:3]; C = Cf
        # vertex colours: one material per tint would be slow -> bake by monkey-patching resolve
        g_ = R.quad(0, 90, 1); s = R.Scene(np.concatenate([V, g_[0]]), np.concatenate([U, g_[1]]), np.concatenate([N, g_[2]]), np.concatenate([np.zeros(len(V), int), g_[3]]), [R.mat(a4, nor=TEX+'/buildings_normal.jpg', rough=.7), R.mat(color=(.09, .13, .045))]); CC = np.concatenate([C[..., :3], np.ones((len(g_[0]), 3, 3))]).astype(np.float32); rs = s.resolve
        def res(t, b, viewdir=None, posv=None, rs=rs, CC=CC):
            yx, X_ = rs(t, b, viewdir, posv); ti = t[yx]; ba = b[yx]; w = np.stack([1-ba.sum(1), ba[:, 0], ba[:, 1]], 1)[..., None]; X_['c'] = X_['c']*(CC[ti]*w).sum(1); return yx, X_
        s.resolve = res; sz = max(np.ptp(V[..., 0]), np.ptp(V[..., 1])*1.2, V[..., 2].max()*1.25); d = sz*1.55; ang = (.62, -.75, .62, .75)[q % 4] if False else -.62; h = V[..., 2].max(); v = R.view((math.sin(ang)*d, -math.cos(ang)*d, h*.5+d*el), (0, 0, h*.42)); ims.append(s.render(v, 640, 480, fov=48, ss=2, nd=16, sun=(-.25, -.65, .6), bounds=(np.array([-sz*.9, -sz*.9, -.5]), np.array([sz*.9, sz*.9, h+1.]))))
    while len(ims) % 3: ims.append(ims[0]*0)
    R.save(out, np.concatenate([np.concatenate(ims[i:i+3], 1) for i in range(0, len(ims), 3)], 0))
if __name__ == '__main__':
    i, p = main(sys.argv[1:])
    if not sys.argv[1:]: export(i)
    if os.environ.get('NOPREV'): sys.exit()
    preview(p[:6], SC+'/bld1.jpg'); len(p) > 6 and preview(p[6:], SC+'/bld2.jpg'); preview(p[::2], SC+'/bldf.jpg', far_=True)
