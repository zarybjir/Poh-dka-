"""Aircraft carrier (own design in the spirit of the modernised Midway/Essex classes) -> game/models/env/carrier.glb + carrier.json
usage: python carrier.py [geo] [ao] [deck] [hull] [tower] [air] [export]
Working frame: bow +Y, up +Z, starboard +X, metres, z=0 waterline. glTF/Godot: bow -Z, up +Y, starboard +X.
Everything (shapes and textures) is generated here, no downloaded assets."""
import sys, os, math, json, pickle, shutil
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE+'/../models']
import numpy as np
F = np.float32
WK = os.environ.get('CARRIER_WORK', '/tmp/claude-0/s/607502375828/scratchpad/carrier_work'); OUT = HERE+'/../../game/models/env'
os.makedirs(WK, exist_ok=True); DZ = 17.0
def log(*a):
    import time; print(time.strftime('%H:%M:%S'), *a, flush=True)
# ================================================================= classes of surface (painted per texel)
CL = ['GREY', 'DECK', 'DARK', 'WHITE', 'METAL', 'WIN', 'YELLOW', 'RED', 'RUBBER', 'CANVAS', 'INT', 'SOOT', 'BLUE', 'GULL', 'ENGINE', 'PROP', 'ZINC', 'ORDN', 'GREEN', 'WOOD', 'RADAR', 'CAN']
for _i, _n in enumerate(CL): globals()[_n] = _i
SW = ['s_grey', 's_dark', 's_white', 's_yellow', 's_red', 's_black', 's_metal', 's_cable', 's_net', 's_blue', 's_gull', 's_green']   # flat swatches in the trim strip
# ================================================================= numpy mesh kit
V3 = lambda *a: np.array(a, float)
nrm = lambda v: np.asarray(v, float)/max(np.linalg.norm(v), 1e-12)
def T(x=0, y=0, z=0): M = np.eye(4); M[:3, 3] = x, y, z; return M
def R(a, ax):
    a = math.radians(a); c, s = math.cos(a), math.sin(a); M = np.eye(4); i, j = {'X': (1, 2), 'Y': (2, 0), 'Z': (0, 1)}[ax]; M[i, i] = c; M[i, j] = -s; M[j, i] = s; M[j, j] = c; return M
MIR = np.diag([-1., 1, 1, 1])
def ap(M, V): V = np.asarray(V, float); return V@M[:3, :3].T+M[:3, 3]
class Kit:
    """units of polygons; every face carries a paint class and optionally a trim tile with explicit uv"""
    def __init__(s): s.u = {}; s.cur = None; s.M = np.eye(4); s.tag = 0
    def unit(s, n): s.cur = s.u.setdefault(n, dict(V=[], F=[], P=[], T=[], UV=[], G=[], n=0)); s.M = np.eye(4); s.tag = 0; return s
    def add(s, V, Fc, cls, tile=None, uv=None, closed=True, M=None):
        V = np.asarray(V, float); Fc = [tuple(int(i) for i in f) for f in Fc]
        if closed:
            vol = 0.
            for f in Fc:
                a = V[f[0]]
                for i in range(1, len(f)-1): vol += a@np.cross(V[f[i]], V[f[i+1]])
            if vol < 0: Fc = [f[::-1] for f in Fc]; uv = [u[::-1] for u in uv] if uv is not None else None
        Q = s.M if M is None else s.M@M; V = ap(Q, V)
        if np.linalg.det(Q[:3, :3]) < 0: Fc = [f[::-1] for f in Fc]; uv = [u[::-1] for u in uv] if uv is not None else None
        c = s.cur; b = c['n']; c['V'].append(V); c['n'] += len(V); c['F'] += [tuple(i+b for i in f) for f in Fc]; n = len(Fc)
        c['P'] += [cls]*n if np.ndim(cls) == 0 else list(cls); c['T'] += [tile]*n; c['G'] += [s.tag]*n
        c['UV'] += [None]*n if tile is None else (uv if uv is not None else [[((0, 0), (1, 0), (1, 1), (0, 1))[i % 4] for i in range(len(f))] for f in Fc])
    # ---------- primitives
    def box(s, c, sz, cls, bev=0., tile=None, M=None, skip=''):
        c = np.asarray(c, float); h = np.asarray(sz, float)/2
        if bev <= 0:
            V = [c+h*np.array(q) for q in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1))]; f = {'z': (0, 3, 2, 1), 'Z': (4, 5, 6, 7), 'y': (0, 1, 5, 4), 'X': (1, 2, 6, 5), 'Y': (2, 3, 7, 6), 'x': (3, 0, 4, 7)}
            return s.add(V, [v for k, v in f.items() if k not in skip], cls, tile, None, False, M)
        b = min(bev, h.min()*.9); V = []; ix = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz_ in (-1, 1):
                    for a in range(3): q = np.array([sx, sy, sz_], float)*h; o = [i for i in range(3) if i != a]; q[o[0]] -= np.sign(q[o[0]])*b; q[o[1]] -= np.sign(q[o[1]])*b; ix[(sx, sy, sz_, a)] = len(V); V.append(c+q)
        Fc = []
        for a in range(3):
            o = [i for i in range(3) if i != a]
            for sg in (-1, 1):
                q = []
                for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)): k = [0, 0, 0]; k[a] = sg; k[o[0]] = u; k[o[1]] = v; q.append(ix[(*k, a)])
                Fc.append(q)
            for u in (-1, 1):
                for v in (-1, 1): k0 = [0, 0, 0]; k0[a] = -1; k0[o[0]] = u; k0[o[1]] = v; k1 = list(k0); k1[a] = 1; Fc.append([ix[(*k0, o[0])], ix[(*k1, o[0])], ix[(*k1, o[1])], ix[(*k0, o[1])]])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz_ in (-1, 1): Fc.append([ix[(sx, sy, sz_, a)] for a in range(3)])
        # orient every face away from the centre (convex)
        V = np.array(V); G = []
        for f in Fc: p = V[list(f)]; n = np.cross(p[1]-p[0], p[2]-p[0]); G.append(f if n@(p.mean(0)-c) > 0 else f[::-1])
        s.add(V, G, cls, tile, None, False, M)
    def prism(s, pts, z0, z1, cls, axis='z', bev=0., tile=None, M=None, top=None, caps=(1, 1), topcls=None):
        """extruded outline; axis z:(x,y) x:(y,z) y:(x,z); top: optional outline at z1; bev: chamfer at the z1 end"""
        f = {'z': lambda p, h: (p[0], p[1], h), 'x': lambda p, h: (h, p[0], p[1]), 'y': lambda p, h: (p[0], h, p[1])}[axis]; n = len(pts); top = pts if top is None else top; rings = [[f(p, z0) for p in pts]]
        if bev:
            from shapely.geometry import Polygon
            c = np.mean(top, 0); q = []; P = np.array(top, float); m = len(P); ar = sum(P[i][0]*P[(i+1) % m][1]-P[(i+1) % m][0]*P[i][1] for i in range(m))
            for i in range(m):
                a, b, d = P[i-1], P[i], P[(i+1) % m]; e0, e1 = nrm(b-a), nrm(d-b); n0, n1 = np.array([-e0[1], e0[0]]), np.array([-e1[1], e1[0]]); k = nrm(n0+n1); k = k/max(k@n0, .35); q.append(b+k*bev*(1 if ar > 0 else -1))
            rings += [[f(p, z1-bev*np.sign(z1-z0)) for p in top], [f(p, z1) for p in q]]
        else: rings.append([f(p, z1) for p in top])
        V = [p for r in rings for p in r]; Fc = []; P_ = []; k = len(rings)
        for r in range(k-1):
            for i in range(n): Fc.append((r*n+i, r*n+(i+1) % n, (r+1)*n+(i+1) % n, (r+1)*n+i)); P_.append(cls)
        if caps[0]: Fc.append(tuple(range(n))[::-1]); P_.append(cls)
        if caps[1]: Fc.append(tuple((k-1)*n+i for i in range(n))); P_.append(cls if topcls is None else topcls)
        s.add(V, Fc, P_, tile, None, True, M)
    def loft(s, rings, cls, caps=(1, 1), closed=True, tile=None, M=None, orient=True):
        """rings: list of equally long point loops"""
        n = len(rings[0]); V = [p for r in rings for p in r]; Fc = []; m = n if closed else n-1
        for r in range(len(rings)-1):
            for i in range(m): Fc.append((r*n+i, r*n+(i+1) % n, (r+1)*n+(i+1) % n, (r+1)*n+i))
        if caps[0]: Fc.append(tuple(range(n))[::-1])
        if caps[1]: Fc.append(tuple((len(rings)-1)*n+i for i in range(n)))
        s.add(V, Fc, cls, tile, None, orient, M)
    def cyl(s, a, b, r0, cls, r1=None, seg=10, caps=True, tile=None, M=None):
        a, b = np.asarray(a, float), np.asarray(b, float); r1 = r0 if r1 is None else r1; d = nrm(b-a); u = nrm(np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (1, 0, 0))); v = np.cross(d, u); th = np.arange(seg)*2*math.pi/seg
        s.loft([[a+(u*math.cos(t)+v*math.sin(t))*r0 for t in th], [b+(u*math.cos(t)+v*math.sin(t))*r1 for t in th]], cls, (caps, caps), True, tile, M)
    def lathe(s, prof, cls, seg=16, a=(0, 0, 0), d=(0, 0, 1), tile=None, M=None, sx=1., sy=1.):
        """prof: (along, radius); radius 0 closes the end"""
        a, d = np.asarray(a, float), nrm(d); u = nrm(np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (0, 1, 0))); v = np.cross(d, u); th = np.arange(seg)*2*math.pi/seg; V = []; I = []
        for t, r in prof:
            if r < 1e-5: I.append([len(V)]*seg); V.append(a+d*t)
            else: I.append(list(range(len(V), len(V)+seg))); V += [a+d*t+(u*math.cos(q)*sx+v*math.sin(q)*sy)*r for q in th]
        Fc = []
        for r in range(len(prof)-1):
            for i in range(seg):
                f = [I[r][i], I[r][(i+1) % seg], I[r+1][(i+1) % seg], I[r+1][i]]; g = [f[j] for j in range(4) if f[j] != f[j-1]]; Fc.append(g) if len(g) > 2 else 0
        op = prof[0][1] > 1e-5 or prof[-1][1] > 1e-5
        s.add(V, Fc, cls, tile, None, True, M)
    def tube(s, pts, r, cls, seg=6, caps=True, tile=None, M=None, close=False):
        P = [np.asarray(p, float) for p in pts]; n = len(P); rings = []; u = None; r = [r]*n if np.ndim(r) == 0 else r
        for i in range(n):
            d = nrm((P[(i+1) % n]-P[i-1]) if close or 0 < i < n-1 else (P[1]-P[0] if i == 0 else P[-1]-P[-2]))
            if u is None: u = nrm(np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (1, 0, 0)))
            u = nrm(u-d*(u@d)); v = np.cross(d, u); k = 1.
            if (close or 0 < i < n-1): k = 1/max(.5, abs(nrm(P[i]-P[i-1])@d))
            rings.append([P[i]+(u*math.cos(q)+v*math.sin(q))*r[i]*(k if seg > 4 else 1) for q in np.arange(seg)*2*math.pi/seg+(math.pi/4 if seg == 4 else 0)])
        if close: rings.append(rings[0])
        s.loft(rings, cls, (caps and not close,)*2, True, tile, M)
    def beam(s, a, b, w, cls, h=None, tile=None, caps=False, M=None):
        """square bar, w across, h along world up"""
        a, b = np.asarray(a, float), np.asarray(b, float); d = nrm(b-a); u = nrm(np.cross(d, (0, 0, 1) if abs(d[2]) < .95 else (0, 1, 0)))*w/2; v = nrm(np.cross(u, d))*(h or w)/2
        s.loft([[p+u*i+v*j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for p in (a, b)], cls, (caps, caps), True, tile, M)
    def quad(s, p, cls, tile=None, uv=None, two=False, M=None):
        n = len(p); s.add(p, [tuple(range(n))]+([tuple(range(n))[::-1]] if two else []), cls, tile, None if uv is None else [uv]+([uv[::-1]] if two else []), False, M)
    def rail(s, pts, h=1.05, step=1.6, tile='s_grey', r=.028, n=3, posts=True, close=False):
        P = [np.asarray(p, float) for p in pts]; P = P+[P[0]] if close else P; up = V3(0, 0, 1)
        for k in range(n): z = h*(1-k/n); [s.beam(a+up*z, b+up*z, r*2*(1 if k == 0 else .7), GREY, tile=tile) for a, b in zip(P[:-1], P[1:])]
        if posts:
            for a, b in zip(P[:-1], P[1:]):
                m = max(1, round(np.linalg.norm(b-a)/step))
                for i in range(m+(1 if b is P[-1] and not close else 0)): q = a+(b-a)*i/m; s.beam(q, q+up*h, r*2, GREY, tile=tile)
    def lattice(s, a, b, w, h, bays, r, cls=GREY, tile='s_grey', w1=None, h1=None):
        """four chord girder with diagonals"""
        a, b = np.asarray(a, float), np.asarray(b, float); d = nrm(b-a); u = nrm(np.cross(d, (0, 0, 1) if abs(d[2]) < .95 else (0, 1, 0))); v = np.cross(u, d); w1 = w if w1 is None else w1; h1 = h if h1 is None else h1
        C = lambda t, i, j: a+(b-a)*t+u*i*(w+(w1-w)*t)/2+v*j*(h+(h1-h)*t)/2; cs = ((-1, -1), (1, -1), (1, 1), (-1, 1))
        for i, j in cs: s.beam(C(0, i, j), C(1, i, j), r*2, cls, tile=tile, caps=True)
        for k in range(bays):
            t0, t1 = k/bays, (k+1)/bays
            for q in range(4): p0, p1 = cs[q], cs[(q+1) % 4]; p0, p1 = (p0, p1) if k % 2 else (p1, p0); s.beam(C(t0, *p0), C(t1, *p1), r*1.3, cls, tile=tile); (s.beam(C(t1, *p0), C(t1, *p1), r*1.3, cls, tile=tile) if k < bays-1 else 0)
    def ladder(s, a, b, w=.45, step=.32, out=(1, 0, 0), tile='s_grey'):
        a, b = np.asarray(a, float), np.asarray(b, float); u = nrm(np.cross(b-a, out))*w/2; [s.beam(a+q, b+q, .05, GREY, tile=tile) for q in (u, -u)]; n = int(np.linalg.norm(b-a)/step)
        for i in range(1, n): p = a+(b-a)*i/n; s.beam(p-u, p+u, .03, GREY, tile=tile)
    def stairs(s, a, b, w=.8, tile='s_grey'):
        a, b = np.asarray(a, float), np.asarray(b, float); h = b-a; side = nrm(np.cross(h, (0, 0, 1)))*w/2; [s.beam(a+q, b+q, .05, GREY, h=.2, tile=tile) for q in (side, -side)]; n = max(3, int(abs(h[2])/.24))
        for i in range(1, n): p = a+h*i/n; s.quad([p-side-nrm([h[0], h[1], 0])*.1, p+side-nrm([h[0], h[1], 0])*.1, p+side+nrm([h[0], h[1], 0])*.12, p-side+nrm([h[0], h[1], 0])*.12], GREY, tile, two=True)
        for q in (side, -side): s.beam(a+q+V3(0, 0, .95), b+q+V3(0, 0, .95), .045, GREY, tile=tile); [s.beam(a+h*t+q, a+h*t+q+V3(0, 0, .95), .04, GREY, tile=tile) for t in (.1, .5, .9)]
# ================================================================= ship layout
TAN8 = math.tan(math.radians(8)); S0 = np.array([3.0, -141.]); SD = np.array([-math.sin(math.radians(8)), math.cos(math.radians(8))]); SR = np.array([SD[1], -SD[0]]); SL = 190.0; SW_ = 26.0
WIRES = [48., 60., 72., 84.]
CATS = [dict(x=-9.5, y=64., h=1.0, L=76.), dict(x=5.0, y=64., h=0.0, L=76.)]
xc = lambda y: 3.-TAN8*(y+141)
PORT = [(-143, -12.9), (-100, -19.2), (-88, -23.4), (-66, -23.4), (-64, -24.), (0, -32.8), (40, -38.3), (47.5, -38.9), (56, -36.5), (76, -18.6), (90, -17.4), (115, -16.3), (130, -14.6), (138, -12.3), (142, -9.4), (144, -5.5)]
STBD = [(-143, 17.), (-125, 19.), (-66, 20.5), (-64.6, 18.3), (-44.4, 18.3), (-43, 24.), (-22, 25.), (-18, 30.5), (31, 30.5), (36.4, 18.3), (56.6, 18.3), (58.4, 21.5), (95, 21.3), (112, 19.5), (128, 16.), (138, 12.7), (142, 9.4), (144, 5.5)]
ELEV = [dict(y0=37., y1=56., x0=18.3, x1=30.8, s=1), dict(y0=-64., y1=-45., x0=18.3, x1=30.8, s=1), dict(y0=-87., y1=-67.5, x0=-23.4, x1=-36., s=-1)]
xp = lambda y: float(np.interp(y, *zip(*PORT)))
xs = lambda y: float(np.interp(y, *zip(*STBD)))
def ss(a, b, x): t = np.clip((x-a)/(b-a+1e-12), 0, 1); return t*t*(3-2*t)
def sdeck(): return [(x, y) for y, x in PORT]+[(x, y) for y, x in STBD[::-1]]
def deckpoly():
    from shapely.geometry import Polygon, box
    from shapely.ops import unary_union
    P = unary_union([Polygon(sdeck())]+[box(min(e['x0'], e['x1'])-(.02 if e['s'] > 0 else 0), e['y0'], max(e['x0'], e['x1'])+(0 if e['s'] > 0 else .02), e['y1']) for e in ELEV]).simplify(.02); return P
_z = lambda zz, vv: (lambda z: np.interp(z, zz, vv))
ystem = _z([-8, -4, 0, 6, 12, 16], [127, 131.5, 134, 137.5, 141, 143.2]); yst = _z([-8, -5, -2, 0, 4, 13], [-100, -118, -134, -138.5, -140.6, -141.6]); HBM = _z([-8, -7.2, -5.5, -2, 0, 8, 13.2], [12.8, 15.6, 17.0, 17.6, 17.7, 17.9, 18.25])
LB = _z([-8, 0, 6, 13.2], [128, 116, 92, 62]); PB = _z([-8, 0, 6, 13.2], [1.55, 1.7, 2.1, 2.7]); LS = _z([-8, -5, 0, 10], [95, 85, 50, 28]); TS = _z([-8, -4, 0, 4, 13], [.04, .12, .5, .74, .83])
def hb(y, z):
    d = np.maximum(ystem(z)-y, 0); a = 1-(1-np.minimum(d/LB(z), 1))**PB(z); e = np.maximum(y-yst(z), 0); t = TS(z); b = t+(1-t)*(1-(1-np.minimum(e/LS(z), 1))**2.2); return HBM(z)*a*b
HANG = [(37.8, 55.2, 1), (-63.2, -45.8, 1), (-86.2, -68.3, -1)]; HZ = (6.6, 12.6)
# ================================================================= hull: grid patches with explicit atlas rectangles
class Patches:
    def __init__(s, res): s.res = res; s.p = []
    def grid(s, P, dens, flip=False, mask=None, tag=0, wu=None, wv=None):
        """P (n along, m across, 3); dens px/m"""
        P = np.asarray(P, float); du = np.linalg.norm(np.diff(P, axis=0), axis=2).max(1); dv = np.percentile(np.linalg.norm(np.diff(P, axis=1), axis=2), 70, axis=0); U = np.concatenate([[0], np.cumsum(np.maximum(du, 1e-3))]); W_ = np.concatenate([[0], np.cumsum(np.maximum(dv, 1e-3))]); s.p.append(dict(P=P, U=U, W=W_, w=min(s.res-16, max(4, int(U[-1]*(wu or dens)))), h=max(4, int(W_[-1]*(wv or dens))), flip=flip, mask=mask, tag=tag))
    def pack(s, pad=6):
        y = pad; rows = []   # first-fit shelves, tallest first
        for q in sorted(s.p, key=lambda q: -q['h']):
            r = next((r for r in rows if r[1]+q['w']+pad <= s.res), None)
            if r is None: r = [y, pad]; rows.append(r); y += q['h']+pad
            q['x'], q['y'] = r[1], r[0]; r[1] += q['w']+pad
        s.used = y; print([(q['w'], q['h'], q['tag']) for q in s.p] if s.used > s.res else ''); print('hull atlas used', s.used, 'of', s.res); assert s.used <= s.res
    def soup(s):
        Vv, U, N, G = [], [], [], []
        for q in s.p:
            P = q['P']; n, m = P.shape[:2]; u = (q['x']+q['U']/q['U'][-1]*(q['w']-1)+.5)/s.res; v = (q['y']+q['W']/q['W'][-1]*(q['h']-1)+.5)/s.res
            f = np.zeros((n-1, m-1, 2, 3)); A, B, C, D = P[:-1, :-1], P[1:, :-1], P[1:, 1:], P[:-1, 1:]; n1 = np.cross(B-A, C-A); n2 = np.cross(C-A, D-A); fn = n1+n2; vn = np.zeros_like(P); vn[:-1, :-1] += fn; vn[1:, :-1] += fn; vn[1:, 1:] += fn; vn[:-1, 1:] += fn; vn /= np.maximum(np.linalg.norm(vn, axis=2, keepdims=True), 1e-9)
            if q['tag'] in (2, 9): fnn = fn/np.maximum(np.linalg.norm(fn, axis=2, keepdims=True), 1e-9)
            uu, vv = np.meshgrid(u, v, indexing='ij'); UV = np.stack([uu, vv], -1); sg = -1 if q['flip'] else 1
            for i in range(n-1):
                for j in range(m-1):
                    if q['mask'] is not None and q['mask'][i, j]: continue
                    ix = [(i, j), (i+1, j), (i+1, j+1), (i, j+1)]
                    for t in ((0, 1, 2), (0, 2, 3)):
                        t = t[::-1] if q['flip'] else t; a = np.array([P[ix[k]] for k in t])
                        if np.linalg.norm(np.cross(a[1]-a[0], a[2]-a[0])) < 1e-7: continue
                        Vv.append(a); U.append([UV[ix[k]] for k in t]); N.append([sg*(fnn[i, j] if q['tag'] in (2, 9) else vn[ix[k]]) for k in t]); G.append(q['tag'])
        return np.array(Vv, F), np.array(U, F), np.array(N, F), np.array(G, np.int16)
def hull_geo():
    H = Patches(4096); D = 27.6; zl = [-3.4, -1.2, 0, 2.2, 4.4, 6.6, 8.6, 10.6, 12.6, 13.2]; zb = [-8, -7.75, -7.2, -5.5, -3.4]
    st = sorted(set(np.round(np.concatenate([np.linspace(-141.6, 100, 60), np.linspace(100, 143.2, 26), [0.], [v for h in HANG for v in h[:2]]]), 2)))
    def Y(y, z): return y if -50 < y < 60 else (-50+(y+50)*(yst(z)+50)/(-141.6+50) if y <= -50 else 60+(y-60)*(ystem(z)-60)/(143.2-60))
    tr = []
    for sg in (1, -1):
        for fore in (0, 1):
            ys_ = [y for y in st if (y >= 0 if fore else y <= 0)]; G = np.array([[(sg*hb(Y(y, z), z), Y(y, z), z) for z in zl] for y in ys_]); mk = np.zeros((len(ys_)-1, len(zl)-1), bool)
            for a, b, q in HANG:
                if q == sg:
                    for i in range(len(ys_)-1):
                        for j in range(len(zl)-1):
                            if a-.05 <= ys_[i] and ys_[i+1] <= b+.05 and HZ[0]-.01 <= zl[j] and zl[j+1] <= HZ[1]+.01: mk[i, j] = True
            H.grid(G, D, sg < 0, mk, 1)
            B = np.array([[(0, Y(y, -8), -8.)]+[(sg*hb(Y(y, z), z), Y(y, z), z) for z in zb] for y in ys_]); H.grid(B, D, sg < 0, None, 1, wu=7., wv=7.)
    # transom with the fantail opening
    xg = [-1, -.8, -.4, 0, .4, .8, 1]; G = np.array([[(hb(yst(z), z)*x, yst(z), z) for z in zb[2:]+zl[1:]] for x in xg]).transpose(1, 0, 2); zz = zb[2:]+zl[1:]; mk = np.array([[abs((xg[i]+xg[i+1])/2) < .8 and zz[j] >= 6.59 and zz[j+1] <= 12.61 for j in range(len(zz)-1)] for i in range(6)]).T; H.grid(G, 20, True, mk, 1)
    # deck edge wall, sloped soffit
    def zh(o, y, e): return e*12.9+(1-e)*float(np.clip(13.2-.33*o, 6.7, 12.95))
    for sg, XF, K in ((-1, xp, PORT), (1, xs, STBD)):
        ys_ = sorted(set(np.round(np.concatenate([np.arange(-143, 100, 6.), np.linspace(100, 144, 23), [k[0] for k in K], [0.]]), 3)))
        for fore in (0, 1):
            W_, S_ = [], []
            for y in [y for y in ys_ if (y >= 0 if fore else y <= 0)]:
                x = XF(y); b = float(ss(84, 112, y)); el = max(float(ss(e['y0']-4, e['y0']-1, y)*ss(e['y1']+4, e['y1']+1, y)) if e['s'] == sg else 0. for e in ELEV); zw = 13.2+2.2*b
                yy = y if y < 100 else 100+(y-100)*(ystem(9.)-.02-100)/44.; o = abs(x)-hb(yy, 12.); z = zh(o, y, el); z = z*(1-b)+min(z, 10.4)*b; yy = y if y < 100 else 100+(y-100)*(ystem(z)-.02-100)/44.; yy = max(yy, yst(z)); hx = hb(yy, z)-.03
                a, c = V3(x, y, zw), V3(sg*hx, yy, z); m = (a+c)/2*(1-b)+b*V3(sg*(hx+.30*(abs(x)-hx)), yy+.25*(y-yy), z*.35+zw*.65)
                W_.append([(x, y, 17.), (x, y, (17+zw)/2), (x, y, zw)]); S_.append([(a*(1-t)**2+m*2*t*(1-t)+c*t*t) for t in np.linspace(0, 1, 6)])
            H.grid(W_, D, sg > 0, None, 3); H.grid(S_, D, sg > 0, None, 4, wu=13.8, wv=13.)
        if sg < 0: E0 = (W_[-1], S_[-1])
        else:
            # bow front: close between the port and starboard skirts
            t = np.linspace(0, 1, 5); f = lambda A, B: [[np.asarray(a)*(1-q)+np.asarray(b)*q for a, b in zip(A, B)] for q in t]
            H.grid(f(E0[0], W_[-1]), D, True, None, 3); H.grid(f(E0[1], S_[-1]), D, True, None, 4, wu=14., wv=14.)
    # stern: rounded-down ramp lip, wall, soffit to the transom
    x0, x1 = xp(-143), xs(-143); X_ = np.linspace(x0, x1, 7); arc = [(-143-1.5*math.sin(a), 17-1.5*(1-math.cos(a))) for a in np.linspace(0, math.pi/2, 6)]
    H.grid([[(x, y, z) for y, z in arc] for x in X_], D, True, None, 5); H.grid([[(x, -144.5, 15.5), (x, -144.5, 13.2)] for x in X_], D, True, None, 3); H.grid([[(x, -144.5, 13.2), (x, -141.55, 13.15)] for x in X_], D, True, None, 4, wv=12.)
    for x, fl in ((x0, True), (x1, False)): H.grid([[(x, y, z), (x, y, 13.2)] for y, z in arc], D, not fl, None, 3)
    for sg, x in ((-1, x0), (1, x1)): H.grid([[(x, -143, 13.2), (x, -143, 13.2)], [(sg*hb(-141.6, 13.2), -141.5, 13.2), (sg*hb(-141.6, 11.6), -141.5, 11.6)]], 14, sg > 0, None, 4)
    # hangar bays and fantail: lining boxes
    for a, b, sg in HANG:
        x0_ = lambda z: sg*hb((a+b)/2, z); xi = sg*3.; z0, z1 = HZ; w = sg*17.86
        H.grid([[(w, y, z0), (xi, y, z0)] for y in (a, (a+b)/2, b)], 10, sg < 0, None, 6); H.grid([[(w, y, z1), (xi, y, z1)] for y in (a, (a+b)/2, b)], 10, sg > 0, None, 6); H.grid([[(xi, y, z0), (xi, y, z1)] for y in (a, (a+b)/2, b)], 14, sg < 0, None, 6)
        for y, f in ((a, 0), (b, 1)): H.grid([[(w, y, z0), (w, y, z1)], [(xi, y, z0), (xi, y, z1)]], 14, (sg > 0) != bool(f), None, 6)
    hw = lambda z: .8*hb(yst(z), z); yi = -131.; z0, z1 = HZ
    H.grid([[(x*hw(z0), yst(z0), z0), (x*hw(z0), yi, z0)] for x in (-1, 0, 1)], 12, False, None, 6); H.grid([[(x*hw(z1), yst(z1), z1), (x*hw(z1), yi, z1)] for x in (-1, 0, 1)], 12, True, None, 6); H.grid([[(x*hw(z0), yi, z0), (x*hw(z1), yi, z1)] for x in (-1, 0, 1)], 14, False, None, 6)
    for s in (-1, 1): H.grid([[(s*hw(z0), yst(z0), z0), (s*hw(z1), yst(z1), z1)], [(s*hw(z0), yi, z0), (s*hw(z1), yi, z1)]], 14, s < 0, None, 6)
    H.pack(); return H.soup()
def tri2d(poly):
    """triangulate a shapely polygon (constrained)"""
    import bpy
    from mathutils.geometry import delaunay_2d_cdt
    from mathutils import Vector
    from shapely.geometry import Point
    P = list(poly.exterior.coords)[:-1]; n = len(P); v, _, f, _, _, _ = delaunay_2d_cdt([Vector(p) for p in P], [(i, (i+1) % n) for i in range(n)], [list(range(n))], 1, 1e-5); v = np.array([(p.x, p.y) for p in v]); f = [t for t in f if len(t) == 3]; o = []
    for t in f:
        a, b, c = v[list(t)]; ar = (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]); o.append((a, b, c) if ar > 0 else (a, c, b)) if abs(ar) > 1e-6 else 0
    return np.array(o)
PPM = 4096/146.; DX0 = -40.5
def deck_geo():
    """two flat halves, planar uv: u along the ship, v across"""
    from shapely.geometry import box
    P = deckpoly(); out = []
    for k, (a, b, o) in enumerate(((-150, 0, -145.5), (0, 150, -.5))):
        q = P.intersection(box(-100, a, 100, b)); t = np.concatenate([tri2d(g) for g in (q.geoms if q.geom_type == 'MultiPolygon' else [q])]); Vv = np.concatenate([t, np.full(t.shape[:2]+(1,), DZ)], 2); U = np.stack([(t[..., 1]-o)*PPM/4096, (t[..., 0]-DX0)*PPM/2048], -1); N = np.zeros_like(Vv); N[..., 2] = 1; out.append((Vv.astype(F), U.astype(F), N.astype(F)))
    return out
# ================================================================= superstructure and fittings (atlas 'tower')
def rrect(x0, y0, x1, y1, r=.6, n=2):
    """outline with chamfered / rounded corners, counter-clockwise"""
    r = r if np.ndim(r) else (r,)*4; o = []
    for (cx, cy, a0), q in zip(((x1-r[0], y0+r[0], -90), (x1-r[1], y1-r[1], 0), (x0+r[2], y1-r[2], 90), (x0+r[3], y0+r[3], 180)), r):
        for i in range(n+1): a = math.radians(a0+90*i/n); o.append((cx+math.cos(a)*q, cy+math.sin(a)*q))
    return o
def inset(P, d):
    from shapely.geometry import Polygon
    q = Polygon(P).buffer(-d, join_style=2); c = list(q.exterior.coords)[:-1]; a = sum(c[i][0]*c[(i+1) % len(c)][1]-c[(i+1) % len(c)][0]*c[i][1] for i in range(len(c))); return c if a > 0 else c[::-1]
def door(k, c, n, w=.86, h=1.85, cls=GREY):
    """watertight door: raised coaming, leaf, dogs"""
    n = nrm(n); u = nrm(np.cross((0, 0, 1), n)); M = np.eye(4); M[:3, 0] = u; M[:3, 1] = n; M[:3, 2] = (0, 0, 1); M[:3, 3] = c
    k.box((0, .02, h/2+.25), (w+.16, .10, h+.16), cls, .04, M=M); k.box((0, .08, h/2+.25), (w-.06, .06, h-.08), cls, .03, M=M)
    for s in (-1, 1): [k.box((s*(w/2-.02), .10, .25+h*t), (.14, .05, .05), METAL, 0, 's_metal', M=M) for t in (.12, .5, .88)]
    k.box((w*.25, .13, .25+h*.5), (.16, .03, .03), METAL, 0, 's_metal', M=M)
def vent(k, c, s, cls=GREY):
    k.box(c, s, cls, .05); 
def windows(k, P, z0, z1, i0, i1, step=1.05, lean=.0, cls=GREY, sill=.10):
    """glazed band around the outline edges i0..i1 with mullions; the glass sits slightly inside"""
    n = len(P); c = np.mean(P, 0)
    for i in range(i0, i1):
        a, b = np.array(P[i % n]), np.array(P[(i+1) % n]); L = np.linalg.norm(b-a); d = (b-a)/L; o = np.array([d[1], -d[0]]); m = max(1, round(L/step)); lo = o*.02; hi = o*(.02+lean)
        k.quad([(*(a+lo), z0), (*(b+lo), z0), (*(b+hi), z1), (*(a+hi), z1)], WIN)
        for j in range(m+1): p = a+(b-a)*j/m; k.beam((*(p+lo+o*.03), z0-.04), (*(p+hi+o*.03), z1+.04), .11, GREY, h=.09, tile='s_grey')
        for z, q, w in ((z0-.05, lo, .16), (z1+.05, hi, .16)): k.beam((*(a+q+o*.05-d*.04), z), (*(b+q+o*.05+d*.04), z), .14, GREY, h=w, tile='s_grey', caps=True)
def deckring(k, P, z, w, h=1.05, brk=True, th=.09, skip=()):
    """walkway plate with railing sticking out by w around an outline"""
    from shapely.geometry import Polygon
    Q = list(Polygon(P).buffer(w, join_style=2, mitre_limit=1.6).exterior.coords)[:-1]; ar = sum(Q[i][0]*Q[(i+1) % len(Q)][1]-Q[(i+1) % len(Q)][0]*Q[i][1] for i in range(len(Q))); Q = Q if ar > 0 else Q[::-1]
    z += .035; k.prism(Q, z-th, z, GREY, topcls=DECK); I = inset(Q, .06); k.rail([(x, y, z) for x, y in I], h, 1.5, close=True)
    if brk:
        for i in range(len(P)):
            a, b = np.array(P[i]), np.array(P[(i+1) % len(P)]); L = np.linalg.norm(b-a)
            if L < 1.2: continue
            d = (b-a)/L; o = np.array([d[1], -d[0]]); m = max(1, int(L/2.4))
            for j in range(m): p = a+(b-a)*(j+.5)/m; k.quad([(*p, z-th), (*(p+o*w*.92), z-th), (*p, z-th-w*.8)], GREY, 's_grey', two=True)
    return Q
def antenna(k, a, h, r=.05, tile='s_white'): k.cyl(a, (a[0], a[1], a[2]+h), r, GREY, r*.35, 5, True, tile); k.cyl(a, (a[0], a[1], a[2]+.5), r*2.4, GREY, seg=6, tile='s_grey')
def island(k):
    Z = DZ; k.unit('island')
    L1 = rrect(20.6, -13., 28.2, 27., (1.2, 1.6, 1.6, 1.0)); k.prism(L1, Z-.05, 20.1, GREY, caps=(0, 1), bev=.05, topcls=DECK)
    L2 = rrect(21.0, -11.4, 28.0, 25.4, (1.0, 1.6, 1.6, 1.0)); k.prism(L2, 20.0, 22.8, GREY, caps=(0, 1), bev=.05, topcls=DECK)
    L3 = rrect(21.4, 3.2, 27.8, 24.6, (.6, 1.8, 1.8, .6)); k.prism(L3, 22.7, 25.6, GREY, caps=(0, 1), bev=.05, topcls=DECK)
    L4 = rrect(20.7, 9.0, 28.3, 24.9, (.6, 2.2, 2.2, .6)); k.prism(L4, 25.5, 28.5, GREY, bev=.05, topcls=DECK)
    L5 = rrect(21.8, 8.4, 27.2, 20.6, (.6, 1.4, 1.4, .6)); k.prism(L5, 28.4, 31.0, GREY, caps=(0, 1), bev=.05, topcls=DECK)
    L6 = rrect(22.4, 9.2, 26.6, 15.0, .5); k.prism(L6, 30.9, 33.2, GREY, caps=(0, 1), bev=.05, topcls=DECK)
    deckring(k, L2, 22.8, .95); deckring(k, L3, 25.6, .9); deckring(k, L4, 28.5, .55, brk=False); deckring(k, L5, 31.0, .35, brk=False); k.rail([(x, y, 33.2) for x, y in inset(L6, .1)], 1.0, 1.5, close=True)
    # eyebrow roofs over the bridge windows
    windows(k, L3, 23.95, 24.95, 2, 9, 1.0); windows(k, L4, 26.75, 27.95, 1, 11, 1.0, .10); k.prism([(x, y) for x, y in rrect(20.3, 9.0, 28.7, 25.3, (.6, 2.4, 2.4, .6))], 28.18, 28.34, GREY); windows(k, L5, 29.6, 30.4, 3, 8, 1.1)
    # primary flying control, hung out over the deck, sloped glass
    PF = rrect(18.9, 3.4, 21.8, 9.4, (.2, .2, .7, .7)); k.prism(PF, 25.5, 26.6, GREY, topcls=DECK); k.prism([(x, y) for x, y in PF], 28.0, 28.5, GREY, bev=.05, topcls=DECK); k.prism(inset(PF, .10), 26.5, 28.1, GREY); windows(k, PF, 26.7, 27.95, 5, 12, .95, .02); k.prism(rrect(18.5, 3.0, 21.8, 9.8, (.2, .2, .8, .8)), 28.0, 28.12, GREY)
    for y in (4.2, 6.4, 8.6): k.beam((19.2, y, 25.5), (21.1, y, 23.4), .16, GREY, tile='s_grey')
    k.prism(rrect(21.2, 2.6, 23.4, 9.2, .3), 25.55, 28.45, GREY, topcls=DECK)
    # aft block, deck house, funnel casing
    k.prism(rrect(22.0, -10.6, 27.6, 3.6, .8), 22.7, 26.2, GREY, caps=(0, 1), bev=.06, topcls=DECK); k.prism(rrect(21.4, -12.4, 25.0, -9.2, .3), 20.0, 24.2, GREY, bev=.05, topcls=DECK); windows(k, rrect(21.4, -12.4, 25.0, -9.2, .3), 22.9, 23.7, 6, 12, .9)
    n = 20; th = np.arange(n)*2*math.pi/n; se = lambda t, p: np.sign(t)*np.abs(t)**p
    def sect(z, hx, hy, cx, cy): return [(cx+hx*se(math.cos(t), .55), cy+hy*se(math.sin(t), .62), z) for t in th]
    k.loft([sect(26.1, 2.75, 6.1, 24.9, -3.6), sect(29.5, 2.6, 5.5, 25.1, -3.9), sect(34.6, 2.45, 5.0, 25.5, -4.5)], GREY, (0, 0)); k.loft([sect(34.6, 2.62, 5.17, 25.5, -4.5), sect(36.9, 2.55, 5.05, 25.7, -4.75)], SOOT, (0, 0)); k.loft([sect(36.9, 2.55, 5.05, 25.7, -4.75), sect(36.95, 2.32, 4.8, 25.7, -4.75)], SOOT, (0, 0), orient=False); k.loft([sect(36.95, 2.32, 4.8, 25.7, -4.75), sect(35.4, 2.30, 4.75, 25.6, -4.6)], SOOT, (0, 0), orient=False)
    k.add(sect(35.6, 2.3, 4.7, 25.6, -4.6), [tuple(range(n))], SOOT, closed=False)
    for x, y, r in ((25., -7.4, .8), (26.3, -7.2, .7), (25.6, -5., .95), (25.6, -2.4, .9)): k.lathe([(0, r), (1.9, r), (1.92, r*.86), (.2, r*.84)], SOOT, 12, (x, y, 35.5), (0, 0, 1))
    for z in (27.3, 32.7): k.loft([sect(z-.07, 2.72, 5.62-(z-29.5)*.1, 25.1+(z-29.5)*.08, -3.9-(z-29.5)*.12), sect(z+.07, 2.72, 5.62-(z-29.5)*.1, 25.1+(z-29.5)*.08, -3.9-(z-29.5)*.12)], GREY, (1, 1))
    q = [np.array(p) for p in sect(33.2, 3.4, 6.0, 25.4, -4.3)]; k.loft([[p-V3(0, 0, .05) for p in q], q], GREY, (1, 1), tile='s_grey'); k.rail([tuple(p) for p in q], 1., 1.6, close=True)
    for i, a in enumerate(th[::2]): p = V3(*sect(33.15, 2.5, 5.1, 25.4, -4.3)[i*2]); o = V3(*sect(33.15, 3.35, 5.95, 25.4, -4.3)[i*2]); k.beam(o, p-V3(0, 0, 1.), .07, GREY, tile='s_grey')
    k.ladder((22.72, -4.2, 26.2), (22.95, -4.4, 33.2), out=(1, 0, 0))
    for x, y in ((22.6, 1.4), (23.6, 1.8)): k.lathe([(0, .32), (6.2, .32), (6.6, .34), (6.65, .28), (6.3, .25)], SOOT, 10, (x, y, 26.2))
    # mast: main tube with two raked legs, platforms, yard
    m = V3(24.6, 5.6, 0); k.cyl(m+V3(0, 0, 25.6), m+V3(0, 0, 44.), .52, GREY, .36, 12); k.cyl(m+V3(0, 0, 44.), m+V3(0, 0, 53.5), .30, GREY, .16, 8)
    for s in (-1, 1): k.cyl(m+V3(s*2.5, -3.2, 26.2), m+V3(s*.25, -.2, 43.), .27, GREY, .2, 8); [k.beam(m+V3(s*(2.5-2.25*t), -3.2+3*t, 26.2+16.8*t), m+V3(0, 0, 26.2+16.8*t+1.2), .13, GREY, tile='s_grey') for t in (.25, .5, .75)]
    for t in (.3, .55, .8): k.beam(m+V3(-(2.5-2.25*t), -3.2+3*t, 26.2+16.8*t), m+V3(2.5-2.25*t, -3.2+3*t, 26.2+16.8*t), .14, GREY, tile='s_grey')
    for z, r, dy in ((34.8, 1.7, .5), (39.4, 1.9, .9), (43.6, 1.55, .4), (47.6, 1.1, 0)):
        P = [(m[0]+r*math.cos(a), m[1]+dy+r*math.sin(a)) for a in np.arange(8)*math.pi/4+math.pi/8]; k.prism(P, z-.09, z, GREY, topcls=DECK); k.rail([(*p, z) for p in P], 1., 1.5, close=True); [k.beam((*p, z-.06), (m[0], m[1], z-1.5), .10, GREY, tile='s_grey') for p in P[::2]]
    k.ladder(m+V3(-.62, 0, 28.5), m+V3(-.5, 0, 47.4), out=(1, 0, 0))
    for z, w, y in ((41.6, 6.2, -.5), (45.8, 4.2, 0)):
        k.cyl(m+V3(-w, y, z), m+V3(w, y, z), .11, GREY, seg=6, tile='s_grey'); k.cyl(m+V3(-w, y, z), m+V3(0, y, z+1.6), .025, GREY, seg=3, tile='s_cable'); k.cyl(m+V3(w, y, z), m+V3(0, y, z+1.6), .025, GREY, seg=3, tile='s_cable')
        for s in (-1, 1):
            for f in (.35, .62, .88, 1.): k.cyl(m+V3(s*w*f, y, z), m+V3(s*w*f, y, z+(1.5 if f in (.62, 1.) else .5)), .035, GREY, seg=4, tile='s_white'); (k.box(m+V3(s*w*f, y, z-.3), (.32, .32, .5), GREY, .06) if f in (.35, .88) else 0)
            k.cyl(m+V3(s*w*.75, y, z), (m[0]+s*1.6, 8.7, 28.7), .012, DARK, seg=3, caps=False, tile='s_cable'); k.cyl(m+V3(s*w*.55, y, z), (m[0]+s*1.4, 8.9, 28.7), .012, DARK, seg=3, caps=False, tile='s_cable')
    k.lathe([(0, .55), (.12, .95), (1.55, .95), (1.75, .7), (1.8, 0)], WHITE, 16, m+V3(0, 0, 50.6)); k.lathe([(0, .0), (.02, .45), (.5, .45), (.52, 0)], WHITE, 10, m+V3(0, 0, 48.6)); k.lathe([(0, .0), (0, .05), (1.4, .03), (1.4, 0)], METAL, 5, m+V3(0, 0, 53.4), tile='s_metal')
    # ESM boxes and domes on the mast platforms
    for a in range(4): b = math.radians(45+90*a); k.lathe([(-.35, 0), (-.3, .30), (.3, .30), (.42, .18), (.46, 0)], WHITE, 10, (m[0]+1.45*math.cos(b), m[1]+.9+1.45*math.sin(b), 40.4)); k.box((m[0]+1.25*math.cos(b), m[1]+.4+1.25*math.sin(b), 44.2), (.5, .5, .9), GREY, .06)
    # aft mast for the air search radar
    k.lattice((24.6, -11.6, 24.2), (24.6, -11.6, 35.4), 2.4, 2.4, 5, .09, w1=1.5, h1=1.5); P = [(24.6+x, -11.6+y) for x, y in ((-1.7, -1.7), (1.7, -1.7), (1.7, 1.7), (-1.7, 1.7))]; k.prism(P, 35.3, 35.45, GREY, topcls=DECK); k.rail([(*p, 35.45) for p in P], 1., 1.7, close=True); k.lathe([(0, .55), (1.1, .45), (1.15, 0)], GREY, 12, (24.6, -11.6, 35.45)); k.ladder((23.5, -11.6, 24.4), (23.85, -11.6, 35.3), out=(1, 0, 0))
    # radar pedestal on the bridge roof
    k.lathe([(0, 1.05), (2.0, .85), (2.05, 1.15), (2.2, 1.15), (2.21, 0)], GREY, 14, (24.5, 12.2, 33.2))
    for x, y in ((22.6, 18.4), (26.4, 18.4)):   # signal searchlights
        k.lathe([(0, .16), (1.0, .10)], GREY, 8, (x, y, 31.)); k.lathe([(-.36, 0), (-.34, .26), (-.1, .34), (.3, .34), (.31, .29)], GREY, 14, (x, y, 32.2), (.0, 1, .1)); k.lathe([(0, .29), (.01, 0)], WIN, 14, (x, y+.27, 32.23), (0, 1, .1))
    for x, y in ((21.5, 22.8), (27.4, 22.8)): k.lathe([(0, .18), (1.05, .13), (1.1, .24), (1.32, .24), (1.34, 0)], GREY, 10, (x, y, 28.5))
    # doors, ladders, hoses, vents, pipes, lockers on the outside
    for y in (-10.4, -2.2, 5.4, 14.8, 21.6): door(k, (20.58, y, Z), (-1, 0, 0))
    for y in (-9., 4., 13.): door(k, (28.22, y, Z), (1, 0, 0))
    door(k, (24.4, 27.0, Z), (0, 1, 0)); door(k, (24.2, -13., Z), (0, -1, 0))
    for y in (-6.4, 8.4, 17.): door(k, (20.98, y, 20.1-.2), (-1, 0, 0)); door(k, (28.02, y, 19.9), (1, 0, 0))
    for y in (13., 21.): door(k, (21.38, y, 22.7), (-1, 0, 0)); door(k, (27.82, y, 22.7), (1, 0, 0))
    k.stairs((20.2, -7.0, Z), (20.2, -3.2, 20.1), .75); k.stairs((20.55, 12.3, 20.1), (20.55, 15.6, 22.8), .7); k.prism(rrect(19.75, -3.4, 21., 13.0, .1), 20.02, 20.1, GREY, topcls=DECK); k.rail([(19.8, -3.1, 20.1), (19.8, 12.9, 20.1)], 1.05, 1.6); [k.beam((19.85, y, 20.0), (20.6, y, 19.2), .08, GREY, tile='s_grey') for y in np.arange(-2.6, 13, 2.2)]
    rg = np.random.default_rng(4)
    for y in (-11.9, -8.3, -4.6, .5, 3.2, 7.6, 10.4, 12.7, 17.6, 19.4, 24.2):
        w, h, z = rg.uniform(.45, 1.1), rg.uniform(.5, 1.2), rg.uniform(17.5, 18.4); k.box((20.45, y, z+h/2), (.34, w, h), GREY if rg.random() < .8 else RED, .03)
    for y in np.arange(-11., 26, 2.9): k.box((28.32, y+.4, 17.6+rg.uniform(0, .8)), (.36, rg.uniform(.5, 1.4), rg.uniform(.6, 1.3)), GREY, .03)
    for y, z0, z1 in ((-12.2, 17.2, 22.6), (2.3, 17.2, 22.7), (6.5, 17.2, 25.4), (9.5, 17.2, 25.3), (18.7, 17.2, 22.7), (19.0, 17.2, 22.7), (23.2, 17.2, 25.4)):
        for x, s in ((20.52, 1), (28.28, -1)): k.cyl((x, y, z0), (x+s*.02, y, min(z1, 20.0)), .055, GREY, seg=5, caps=False, tile='s_grey'); k.cyl((x+s*.42, y, 20.1), (x+s*.42, y, z1), .05, GREY, seg=5, caps=False, tile='s_grey')
    for y in (-1., 10.6, 20.): k.lathe([(0, .33), (.10, .33), (.10, .20), (.26, .20), (.26, .33), (.36, .33), (.36, 0)], RED, 12, (20.52, y, 18.35), (-1, 0, 0))   # fire hose reels
    for y in (-9.5, -6.5, -3.4): k.box((21.92, y, 24.7), (.16, 1.7, 1.5), DARK, .03); [k.box((21.82, y, 24.1+j*.2), (.10, 1.75, .05), GREY, 0, 's_grey') for j in range(7)]; k.box((27.68, y, 24.7), (.16, 1.7, 1.5), DARK, .03); [k.box((27.78, y, 24.1+j*.2), (.10, 1.75, .05), GREY, 0, 's_grey') for j in range(7)]
    for x, y, z in ((26.9, 2.4, 26.2), (24., -8.4, 24.2)): k.lathe([(0, .3), (.8, .3), (.85, .55), (1.1, .55), (1.2, .35), (1.22, 0)], GREY, 10, (x, y, z))
    for x, y, z in ((22.9, 14.2, 33.2), (26.2, 14.4, 33.2), (26., 9.8, 33.2), (21.5, 24.0, 28.5), (27.6, 9.6, 28.5), (22.5, -.6, 26.2), (27.2, -10.2, 26.2), (21.3, 23.9, 25.55)): antenna(k, (x, y, z), 5.5 if z < 33 else 4.2)
    for x, y, z, n in ((20.4, 1., 24.6, -1), (20.4, 11.5, 24.6, -1), (20.6, 20.5, 24.6, -1), (20.9, -8., 24.9, -1), (28.5, 16., 24.6, 1)):   # deck flood lights
        k.beam((x+n*-.6, y, z), (x+n*.25, y, z+.1), .06, GREY, tile='s_grey'); k.lathe([(0, 0), (.02, .16), (.26, .24), (.27, .21)], GREY, 10, (x+n*.3, y, z+.12), (n*.75, 0, -.66)); k.lathe([(.25, .21), (.251, 0)], WIN, 10, (x+n*.3, y, z+.12), (n*.75, 0, -.66))
    for x in (21.2, 27.4): k.box((x, 24.2, 23.1), (.5, .8, .7), GREY, .05)
    k.box((24.3, 24.75, 24.2), (0.6, .2, .8), GREY, .04); k.box((24.4, 17.5, 31.35), (1.6, 1.8, .7), GREY, .06); k.box((24.4, 25.9, 21.0), (5.2, .25, 1.1), GREY, .04)
    # mobile gear stowed against the island
    for y in (-15.2, -16.6): k.box((23.2, y, Z+.55), (2.0, 1.1, 1.1), GREY, .06); k.box((25.8, y, Z+.45), (1.6, 1.0, .9), YELLOW if y > -16 else GREY, .05)
def catwalks(k):
    """perimeter galleries below the flight deck, safety nets, rafts, whips"""
    k.unit('walk'); Z = 15.65; W_ = 1.45
    def per(XF, sg, a, b):
        K = [y for y, _ in (PORT if sg < 0 else STBD) if a < y < b]; m = [a]+K+[b]; P = np.array([(XF(y), y) for y in m]); d = np.diff(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; n = np.stack([-d[:, 1], d[:, 0]], 1) if sg < 0 else np.stack([d[:, 1], -d[:, 0]], 1); vn = np.concatenate([n[:1], n[:-1]+n[1:], n[-1:]]); vn /= np.linalg.norm(vn, axis=1)[:, None]
        for i in range(1, len(P)-1): vn[i] /= max(.6, vn[i]@n[i])
        return P, vn
    def walk(sg, a, b):
        P, n = per(xp if sg < 0 else xs, sg, a, b)
        for i in range(len(P)-1):
            L = np.linalg.norm(P[i+1]-P[i]); m = max(1, round(L/6.)); A = lambda t, w: (P[i]+(P[i+1]-P[i])*t)+(n[i]+(n[i+1]-n[i])*t)*w
            for j in range(m):
                t0, t1 = j/m, (j+1)/m; q = [(*A(t0, 0), Z), (*A(t1, 0), Z), (*A(t1, W_), Z), (*A(t0, W_), Z)]; u = [(0, 0), (1, 0), (1, 1), (0, 1)]; q, u = (q, u) if sg < 0 else (q[::-1], u[::-1]); k.quad(q, GREY, 'grate', u); k.quad([(x, y, Z-.10) for x, y, _ in q][::-1], GREY, 'grate', u[::-1])
            k.beam((*A(0, W_), Z), (*A(1, W_), Z), .07, GREY, h=.24, tile='s_grey')
            m = max(1, round(L/4.4))
            for j in range(m+1): t = min(max(j/m, .01), .99); k.beam((*A(t, .02), Z-1.25), (*A(t, W_), Z-.1), .10, GREY, tile='s_grey')
        k.rail([(*(p+q*(W_-.03)), Z) for p, q in zip(P, n)], 1.12, 2.2, n=3)
        for i in (0, len(P)-1): k.rail([(*(P[i]+n[i]*.05), Z), (*(P[i]+n[i]*(W_-.03)), Z)], 1.12, 1.3, n=3)
        return P, n
    def nets(sg, a, b, w=1.7):
        P, n = per(xp if sg < 0 else xs, sg, a, b)
        for i in range(len(P)-1):
            L = np.linalg.norm(P[i+1]-P[i]); m = max(1, round(L/3.2)); A = lambda t, q: V3(*((P[i]+(P[i+1]-P[i])*t)+(n[i]+(n[i+1]-n[i])*t)*q*w), 16.62+q*.18)
            for j in range(m):
                t0, t1 = (j+.03)/m, (j+.97)/m; C = [A(t0, 0), A(t1, 0), A(t1, 1), A(t0, 1)]; [k.beam(C[i_], C[(i_+1) % 4], .075, GREY, tile='s_grey') for i_ in range(4)]
                def st(p, q):
                    d = nrm(q-p); s_ = nrm(np.cross(d, (0, 0, 1)))*.016; k.quad([p-s_, p+s_, q+s_, q-s_], DARK, 's_net', two=True)
                g = lambda u, v: C[0]+(C[1]-C[0])*u+(C[3]-C[0])*v-V3(0, 0, .16*4*u*(1-u)*4*v*(1-v)*.5)
                for q in np.linspace(0, 1, 9)[1:-1]: st(g(q, 0), g(q, .5)); st(g(q, .5), g(q, 1))
                for q in np.linspace(0, 1, 6)[1:-1]: st(g(0, q), g(.5, q)); st(g(.5, q), g(1, q))
                k.beam(A((t0+t1)/2, 0)-V3(0, 0, .7), A((t0+t1)/2, .75), .06, GREY, tile='s_grey')
    WALK = [(-1, -126, -119.5), (-1, -103.5, -87.6), (-1, -67., -42), (-1, -26.5, 8), (-1, 77, 85), (-1, 95.5, 112), (1, -140, -105), (1, -95, -64.7), (1, -43, -33), (1, -28, -18.5), (1, 58.4, 73), (1, 83, 96.), (1, 103, 111)]
    NET = [(-1, -142.5, -126.5), (-1, 9, 47.3), (-1, 48, 55.5), (-1, 57, 75.5), (-1, 112.5, 137), (1, -17.5, 30.5), (1, 112, 137)]
    runs = [walk(*q) for q in WALK]; [nets(*q) for q in NET]; rg = np.random.default_rng(8)
    for (sg, a, b), (P, n) in zip(WALK, runs):
        XF = xp if sg < 0 else xs
        for y in np.arange(a+2.5, b-1.5, 6.5):   # life rafts outside the railing, lockers and access steps inside
            x = XF(y); i = max(0, min(len(P)-2, int(np.searchsorted(P[:, 1], y))-1)); d = P[i+1]-P[i]; an = math.degrees(math.atan2(d[1], d[0])); M = T(x+n[i][0]*(W_+.42), y+n[i][1]*(W_+.42), 15.75)@R(an, 'Z')
            if rg.random() < .75: k.lathe([(-.75, 0), (-.74, .24), (-.66, .33), (.66, .33), (.74, .24), (.75, 0)], WHITE, 10, d=(1, 0, 0), M=M); [k.box((q, .05, -.36), (.08, .8, .08), GREY, 0, 's_grey', M=M) for q in (-.45, .45)]; [k.lathe([(-.03, .345), (.03, .345)], DARK, 8, (q, 0, 0), (1, 0, 0), 's_dark', M=M) for q in (-.45, .45)]
            else: k.box((0, -.95, .35), (rg.uniform(.7, 1.6), .5, .9), GREY, .03, M=M)
            if rg.random() < .5: M2 = T(x+n[i][0]*.36, y+2.6+n[i][1]*.36, 0)@R(an, 'Z'); [k.box((0, -.05-.14*j*0, 15.95+j*.3), (.8, .30, .04), GREY, 0, 's_grey', M=M2) for j in range(4)]
    for sg, y in ((-1, -121), (-1, 80), (-1, 99), (1, -124), (1, 69), (1, 106), (1, -36), (-1, -50)):   # whips, tilted outboard for flight operations
        x = (xp if sg < 0 else xs)(y); a = V3(x+sg*1.7, y, 15.3); d = nrm(V3(sg*.94, .1, .34)); k.lathe([(-.5, .2), (.5, .2), (.9, .11), (.95, 0)], WHITE, 8, a, d); k.cyl(a+d*.9, a+d*10.4, .075, WHITE, .02, 5, tile='s_white'); k.beam(a-V3(sg*.9, 0, .1), a, .16, GREY, tile='s_grey')
def edges_(k):
    k.unit('edge')
    # deck edge elevators: platform slab, girders below, guide rails on the hull
    for e in ELEV:
        x0, x1, y0, y1, s = e['x0'], e['x1'], e['y0'], e['y1'], e['s']; a, b = min(x0, x1), max(x0, x1); c = (a+b)/2; z = 16.985
        k.prism([(a+.02, y0+.02), (b, y0+.02), (b, y1-.02), (a+.02, y1-.02)] if s > 0 else [(a, y0+.02), (b-.02, y0+.02), (b-.02, y1-.02), (a, y1-.02)], 16.35, z, GREY, caps=(1, 0))
        for y in np.linspace(y0+.6, y1-.6, 5): k.prism([(x0+s*.2, 16.4), (x1-s*.3, 16.4), (x1-s*.3, 16.0), (x0+s*.2, 14.7)], y-.09, y+.09, GREY, 'y')
        for t in (.3, .62, .95): x = x0+(x1-x0)*t; h = 1.5-1.05*t; k.beam((x, y0+.4, 16.35-h/2), (x, y1-.4, 16.35-h/2), .16, GREY, h=h)
        for y in (y0+2.2, y1-2.2):
            k.box((s*(abs(x0)+.05 if s < 0 and False else 18.15), y, 10.4), (.5, .55, 9.0), GREY, .05); k.beam((x0+s*.35, y, 14.6), (x0+s*.35, y, 16.4), .5, GREY, h=.5)
            for q in (-.2, .2): k.cyl((x0+s*.55, y+q, 16.), (s*18.5, y+q, 6.8), .03, DARK, seg=4, caps=False, tile='s_cable')
        k.rail([(x0+s*.3, y0-.12, 16.7), (x1, y0-.12, 16.7)], .28, 2.0, n=1, tile='s_yellow'); k.rail([(x0+s*.3, y1+.12, 16.7), (x1, y1+.12, 16.7)], .28, 2., n=1, tile='s_yellow')
    # gun sponsons: half-round tubs carried on cones
    for (x, y, z, r, s) in SPON:
        k.lathe([(-r*1.15, r*.25), (-.35, r), (0, r), (0, 0)], GREY, 18, (x, y, z)); X0 = s*hb(y, z-1)-s*.4; k.prism([(X0, y-r*.96), (x, y-r*.96), (x, y+r*.96), (X0, y+r*.96)] if s > 0 else [(x, y-r*.96), (X0, y-r*.96), (X0, y+r*.96), (x, y+r*.96)], z-.4, z, GREY, topcls=DECK)
        for q in (-.6, 0, .6): k.prism([(X0, z-.4), (x+s*r*.5, z-.4), (X0, z-r*1.35)], y+q*r-.07, y+q*r+.07, GREY, 'y')
        a = np.radians(np.linspace(-90, 90, 13)); P = [(x+s*r*.985*math.cos(q), y+r*.985*math.sin(q)) for q in a]; I = [(x+s*(r-.08)*math.cos(q), y+(r-.08)*math.sin(q)) for q in a]; h = 1.0
        for i in range(12): p, q, u, v = P[i], P[i+1], I[i], I[i+1]; f = [(*p, z), (*q, z), (*q, z+h), (*p, z+h)]; g = [(*v, z), (*u, z), (*u, z+h), (*v, z+h)]; t_ = [(*p, z+h), (*q, z+h), (*v, z+h), (*u, z+h)]; [k.quad(w if s > 0 else w[::-1], GREY) for w in (f, g, t_)]
    # LSO platform with the wind screen, port quarter
    y0, y1 = -110., -104.; x = xp(-107)-.3; k.prism([(x-3.0, y0), (x+.8, y0), (x+.8, y1), (x-3.0, y1)], 16.55, 16.7, GREY, topcls=DECK); k.prism([(x-2.9, 15.2), (x+.6, 13.6), (x+.6, 16.55), (x-2.9, 16.55)], y0+.5, y0+.7, GREY, 'y'); k.prism([(x-2.9, 15.2), (x+.6, 13.6), (x+.6, 16.55), (x-2.9, 16.55)], y1-.7, y1-.5, GREY, 'y')
    k.box((x-1.4, y1-.05, 17.55), (2.8, .06, 1.7), CANVAS); [k.beam((x-1.4+q, y1+.03, 16.7), (x-1.4+q, y1+.03, 18.5), .06, GREY, tile='s_grey') for q in (-1.4, -.7, 0, .7, 1.4)]; [k.beam((x-1.4+q, y1+.9, 16.7), (x-1.4+q, y1+.05, 18.3), .05, GREY, tile='s_grey') for q in (-1.4, 1.4)]; k.box((x-.3, y1-.75, 17.2), (.7, .45, 1.0), GREY, .05); k.box((x-.3, y1-.85, 17.75), (.6, .35, .1), DARK, .02); k.rail([(x+.7, y0, 16.7), (x-2.95, y0, 16.7), (x-2.95, y1, 16.7)], 1.0, 1.4)
    # optical landing aid platform
    lx, ly = LENS[0], LENS[1]; k.prism([(lx-1.6, ly-2.4), (xp(ly), ly-2.4), (xp(ly), ly+2.4), (lx-1.6, ly+2.4)], 15.9, 16.05, GREY, topcls=DECK); [k.prism([(lx-1.5, 15.9), (xp(ly)+.2, 15.9), (xp(ly)+.2, 13.9)], ly+q-.06, ly+q+.06, GREY, 'y') for q in (-2., 0, 2.)]; k.rail([(xp(ly), ly+2.35, 16.05), (lx-1.55, ly+2.35, 16.05), (lx-1.55, ly-2.35, 16.05), (xp(ly), ly-2.35, 16.05)], .85, 1.3)
    # propellers, shafts, rudders, bilge keels
    for s in (-1, 1):
        for x, y, z in ((5.2, -112, -5.4), (11., -98, -5.9)):
            k.cyl((s*x, y, z), (s*x*.98, y+34, z-.6), .32, RED, seg=8); k.beam((s*x, y+3, z), (s*(x-.8), y+4, -2.6), .5, RED, h=.9); k.lathe([(-.9, 0), (-.7, .4), (.6, .62), (.8, .5)], METAL, 12, (s*x, y, z), (0, 1, 0))
            for b in range(4): M = T(s*x, y, z)@R(b*90, 'Y'); k.loft([[(q*c, .35*q*c*t, r_) for q in (-1, 1)]+[(c, .35*c*t+.09, r_), (-c, -.35*c*t+.09, r_)] for r_, c, t in ((.45, .35, 1.6), (1.4, .85, 1.1), (2.3, .7, .8), (2.75, .15, .6))], METAL, M=M)
        k.loft([[(s*5.2+w, y, z) for w, y in ((0, a0), (.35, a0-1.2), (.04, a1), (-.35, a0-1.2))] for z, a0, a1 in ((-2.4, -115.5, -122.5), (-7.6, -116.2, -121.8))], RED)
    # hull side fittings: rubbing strakes, pipes, rungs, stowed accommodation ladder, boats under the overhang, fantail rail
    for s in (-1, 1):
        for zz in (5.7,): k.beam((s*17.92, -60, zz), (s*17.92, 58, zz), .26, GREY, h=.30, caps=True)
        for yy in (-41., -39.4, -12.5, 3., 28., 33.5, 59.): k.cyl((s*17.98, yy, 1.4), (s*18.28, yy, 12.9), .075, GREY, seg=5, caps=False, tile='s_grey')
        for yy in (-36.5, 31.): k.ladder((s*18.08, yy, 1.3), (s*18.32, yy, 12.8), .42, .5, (s, 0, 0))
        for yy in (-30., 14.) if s > 0 else (-14., 30.):
            c = V3(s*20.4, yy, 7.0); sec = lambda y_, w_, d_: [(c[0]+x_*w_, c[1]+y_, c[2]+z_) for x_, z_ in ((-1., .55), (-.96, .1), (-.62, -d_*.75), (0, -d_), (.62, -d_*.75), (.96, .1), (1., .55))]
            k.loft([sec(y_, w_, d_) for y_, w_, d_ in ((-4., .55, .45), (-3.4, .95, .62), (-1., 1.18, .72), (1.5, 1.12, .72), (3.2, .62, .62), (4.1, .05, .30))], WHITE); k.box((c[0], c[1]-.6, c[2]+.85), (1.7, 2.6, .7), CANVAS, .15)
            for q in (-2.8, 2.6): k.tube([(s*17.9, yy+q, 6.6), (s*19.4, yy+q, 7.0), (s*20.4, yy+q, 8.6)], .11, GREY, 6, tile='s_grey'); k.cyl((s*20.4, yy+q, 8.6), (s*20.4, yy+q, 7.3), .03, GREY, seg=4, tile='s_cable'); k.beam((s*17.9, yy+q, 5.9), (s*20.4, yy+q, 6.25), .16, GREY, tile='s_grey')
    k.lattice((18.25, 24., 8.6), (18.25, 36., 8.6), .30, 1.0, 9, .05)
    fx = .8*float(hb(yst(6.6), 6.6)); k.rail([(-fx, -140.0, 6.62), (fx, -140.0, 6.62)], 1.1, 1.6); [k.lathe([(0, .30), (.75, .30), (.8, .38), (.95, .38), (.97, 0)], DARK, 12, (q, -137.6, 6.6)) for q in (-9.6, -8.4, 8.4, 9.6)]; k.box((-4.5, -132.2, 7.7), (3.2, 1.6, 2.2), GREY, .06); k.box((3.8, -132.0, 7.4), (4.4, 1.4, 1.6), GREY, .06); k.lathe([(-1.5, 0), (-1.45, .55), (1.45, .55), (1.5, 0)], METAL, 12, (4.2, -135., 7.7), (1, 0, 0)); [k.box((4.2+q, -135., 6.9), (.15, 1.0, .7), YELLOW, .02) for q in (-.9, .9)]
    # anchors and hawse pipes
    for s in (-1, 1):
        y = 122.; z = 9.6; x = s*float(hb(y, z)); n = nrm(np.cross(V3(s*(hb(y+1, z)-hb(y-1, z)), 2, 0), V3(s*(hb(y, z+1)-hb(y, z-1)), 0, 2))); n = n if n[0]*s > 0 else -n; c = V3(x, y, z)
        k.lathe([(-.3, 1.0), (.25, 1.15), (.45, .95), (.3, .7), (-.2, .62)], GREY, 14, c, n); k.lathe([(.05, .7), (.06, 0)], DARK, 12, c, n); dn = nrm(V3(0, 0, -1)-n*n[2]*-1); tn = np.cross(n, dn); k.beam(c+n*.45, c+n*.5+dn*2.5, .32, DARK); k.beam(c+n*.5+dn*2.4-tn*1.25, c+n*.5+dn*2.4+tn*1.25, .5, DARK, caps=True); [k.beam(c+n*.55+dn*2.4+tn*q*1.05, c+n*.55+dn*1.1+tn*q*1.2, .28, DARK, caps=True) for q in (-1, 1)]
    # gallery clutter under the overhang: struts, ducts, platforms, accommodation doors
    for y in np.arange(-20, 46, 9.4):
        x = xp(y); hx = -float(hb(y, 9.)); 
        if abs(x-hx) > 8: k.beam((x+1.2, y, 13.3), (hx+.3, y, 6.4 if abs(x) > 34 else 7.4), .34, GREY)
    for y in np.arange(-14, 30, 8.6): k.beam((29.2, y, 13.3), (17.7, y, 7.6), .34, GREY)
    # deck edge gear: padeye strip lights housings, fuelling stations, crane
    for sg, ys_ in ((-1, np.arange(-122, 140, 12.)), (1, np.arange(-138, 140, 12.))):
        for y in ys_:
            x = (xp if sg < 0 else xs)(y)
            if any(e['s'] == sg and e['y0']-1 < y < e['y1']+1 for e in ELEV): continue
            k.box((x+sg*.12, y, 16.86), (.24, .3, .2), GREY, .03)
def crane(k):
    k.unit('crane'); c = V3(22.9, -29.5, 0); k.lathe([(0, 1.25), (.35, 1.25), (.4, 1.0), (3.6, .85), (3.65, 1.15), (4.1, 1.15), (4.12, 0)], GREY, 16, c+V3(0, 0, 16.9)); k.box(c+V3(.1, 1.1, 22.0), (2.0, 2.6, 1.9), GREY, .1); k.box(c+V3(-.75, -.5, 21.9), (.85, 1.2, 1.7), GREY, .06); k.quad([c+V3(-1.10, -1.115, 21.8), c+V3(-.4, -1.115, 21.8), c+V3(-.4, -1.115, 22.6), c+V3(-1.10, -1.115, 22.6)], WIN); k.quad([c+V3(-1.19, .0, 21.8), c+V3(-1.19, -.95, 21.8), c+V3(-1.19, -.95, 22.6), c+V3(-1.19, 0, 22.6)][::1], WIN, two=True)
    a, b = c+V3(.35, -.9, 21.6), c+V3(.35, -11.2, 25.4); k.lattice(a, b, 1.1, 1.1, 8, .055, w1=.5, h1=.5); k.beam(c+V3(.35, 1.6, 22.9), c+V3(.35, .9, 25.9), .2, GREY); k.beam(c+V3(.35, -.4, 22.9), c+V3(.35, .9, 25.9), .2, GREY)
    for q in (-.22, .22): k.cyl(c+V3(.35+q, .9, 25.9), b+V3(q, 0, .2), .022, DARK, seg=4, caps=False, tile='s_cable'); k.cyl(b+V3(q, -.1, 0), b+V3(q*.3, -.1, -3.6), .018, DARK, seg=4, caps=False, tile='s_cable')
    k.lathe([(-.5, 0), (-.45, .2), (.3, .26), (.4, 0)], YELLOW, 10, b+V3(0, -.1, -3.9)); k.tube([b+V3(0, -.1, -4.3), b+V3(0, -.1, -4.6), b+V3(.16, -.1, -4.8), b+V3(.3, -.1, -4.6)], .05, METAL, 6, tile='s_metal')
    k.ladder(c+V3(-1.1, .1, 17.), c+V3(-1.1, .1, 21.2), out=(1, 0, 0))
LENS = (-29.4, -38., 18.7)
SPON = [(25.9, 78., 12.4, 3.7, 1), (-22.1, 90., 12.4, 3.7, -1), (24.4, -100., 12.4, 3.7, 1), (-22.6, -115., 12.0, 3.7, -1), (24.2, 99.6, 14.2, 2.6, 1), (28.0, -30.5, 14.2, 2.6, 1), (-31.4, -30., 14.0, 2.6, -1)]
def lens(k):
    """faces local -Y (towards the approaching aircraft); origin in the middle of the light column"""
    k.unit('lens'); k.box((0, .12, 0), (.62, .5, 2.0), GREY, .05); [k.box((0, -.15, -.72+i*.36), (.46, .06, .30), WIN) for i in range(5)]; k.box((0, .30, 0), (.4, .3, 1.5), DARK, .04)
    for s in (-1, 1): k.box((s*1.75, .1, 0), (2.3, .16, .22), GREY, .03); k.box((s*.62, .08, 0), (.34, .24, 1.7), GREY, .04); k.beam((s*.35, .35, -2.4), (s*.35, .2, -.9), .14, GREY, tile='s_grey'); k.beam((s*1.6, .7, -2.5), (s*1.2, .2, -.05), .07, GREY, tile='s_grey'); [k.lathe([(0, .11), (.12, .13), (.13, .10)], GREY, 8, (s*(.95+.36*i), 0, 0), (0, -1, 0)) for i in range(6)]
    k.box((0, .4, -2.45), (1.6, 1.4, .3), GREY, .05); k.box((0, .55, -1.6), (.8, .5, 1.3), GREY, .05)
def guns(k):
    k.unit('gun5'); k.lathe([(0, 2.0), (.35, 2.0), (.4, 1.85), (.4, 0)], GREY, 20)   # base ring; origin on the platform, barrel to +Y
    sh = [(-2.3, .4), (1.35, .4), (1.95, 1.1), (1.55, 2.6), (.5, 3.15), (-1.7, 3.15), (-2.4, 2.5)]; k.prism(sh, 1.55, 1.65, GREY, 'x', M=np.eye(4)) if False else None
    k.loft([[(x*q, y, z) for y, z in sh] for x, q in ((-1.7, .92), (-1.7, 1.), (1.7, 1.), (1.7, .92))] if False else [[(x, y*q, .4+(z-.4)*q) for y, z in sh] for x, q in ((-1.72, .93), (-1.55, 1.), (1.55, 1.), (1.72, .93))], GREY)
    k.box((0, 1.65, 1.85), (.9, .9, 1.0), GREY, .1); k.lathe([(1.7, .24), (3.3, .2), (3.35, .13), (6.9, .085), (6.92, .11), (7.1, .11), (7.12, .06), (6.8, .05)], METAL, 12, (0, 0, 1.85), (0, 1, .09)); k.lathe([(0, .42), (.35, .40), (.5, .25), (.52, 0)], GREY, 12, (-1.05, -.3, 3.12)); k.box((.9, -.4, 3.3), (.6, 1., .35), GREY, .05); door(k, (0, -2.33, .35), (0, -1, 0), .7, 1.3); [k.ladder((s*1.74, -1.2, .4), (s*1.62, -1.2, 3.1), out=(1, 0, 0)) for s in (1,)]; k.box((-.95, 1.72, 2.2), (.4, .1, .22), WIN)
    k.unit('gun3'); k.lathe([(0, 1.15), (.3, 1.15), (.34, .95), (.8, .8), (.82, 0)], GREY, 16)
    for s in (-1, 1): k.prism([(-1.1, .8), (.9, .8), (.6, 2.1), (-.2, 2.3), (-.9, 1.7)], s*.72-.05, s*.72+.05, GREY, 'x'); k.lathe([(-1.1, .16), (-.2, .17), (.3, .13), (.32, .075), (3.6, .05), (3.62, .085), (3.95, .085), (3.96, 0)], METAL, 10, (s*.32, .1, 1.75), (0, 1, .35)); k.lathe([(0, .30), (.24, .30), (.25, 0)], METAL, 12, (s*.32, -.55, 1.95), (s, 0, 0)); k.box((s*1.05, -.5, 1.0), (.42, .5, .08), DARK, .02); k.box((s*1.05, -.75, 1.3), (.42, .08, .55), DARK, .02)
    k.quad([(-1.0, .95, .75), (1.0, .95, .75), (1.0, .7, 2.2), (-1.0, .7, 2.2)], GREY, two=True); k.box((0, -.4, 1.35), (1.2, 1.2, .5), GREY, .05); k.lathe([(0, .3), (.1, .42), (.14, .42), (.2, 0)], RADAR, 12, (0, .25, 2.35), (0, 1, .3))
def radars(k):
    k.unit('radarA'); k.lathe([(0, .45), (.5, .35), (.55, 0)], GREY, 12); w, h = 6.4, 1.75   # long mattress antenna, front to +Y, origin on the axis
    for z in np.linspace(-h, h, 5): k.beam((-w, .5, 1.9+z), (w, .5, 1.9+z), .09, GREY, tile='s_grey')
    for x in np.linspace(-w, w, 15): k.beam((x, .5, 1.9-h), (x, .5, 1.9+h), .06, GREY, tile='s_grey')
    for z in np.linspace(-h+.3, h-.3, 6):
        for x in np.linspace(-w+.35, w-.35, 18): k.beam((x, .5, 1.9+z), (x, .95, 1.9+z), .045, GREY, tile='s_white'); k.quad([(x-.33, .95, 1.9+z-.03), (x+.33, .95, 1.9+z-.03), (x+.33, .95, 1.9+z+.03), (x-.33, .95, 1.9+z+.03)], WHITE, 's_white', two=True)
    k.quad([(-w, .46, 1.9-h), (w, .46, 1.9-h), (w, .46, 1.9+h), (-w, .46, 1.9+h)], RADAR, two=True); k.lattice((-w+.4, .1, 1.9), (w-.4, .1, 1.9), .9, 1.0, 9, .045); k.beam((0, 0, .4), (0, 0, 2.6), .5, GREY); [k.beam((s*2.6, .1, 1.5), (0, -.1, .5), .12, GREY, tile='s_grey') for s in (-1, 1)]
    k.unit('radarB'); k.lathe([(0, .7), (.3, .7), (.35, .5), (1.0, .5), (1.02, 0)], GREY, 12); k.box((0, -.5, 1.7), (1.6, 1.5, 1.5), GREY, .1); n = 20; th = np.arange(n)*2*math.pi/n; rg_ = [(r, .42+.17*r*r) for r in (.0, .6, 1.2, 1.7, 2.1)]
    M = T(0, .1, 2.7)@R(18, 'X'); k.lathe([(z, r) for r, z in rg_]+[(rg_[-1][1]-.02, 2.17), (rg_[-1][1]-.12, 2.17)]+[(z-.10, r) for r, z in rg_[::-1]], RADAR, n, d=(0, 1, 0), M=M); [k.beam((2.0*math.cos(a), 1.05, 2.0*math.sin(a)), (0, 2.6, 0), .05, GREY, tile='s_grey', M=M) for a in np.arange(3)*2*math.pi/3+.5]; k.lathe([(2.45, .0), (2.46, .2), (2.8, .2), (2.82, 0)], GREY, 8, d=(0, 1, 0), M=M); [k.beam((0, .3, 0), (1.9*math.cos(a), .82, 1.9*math.sin(a)), .12, GREY, h=.12, tile='s_grey', M=M) for a in np.arange(8)*math.pi/4]
    k.unit('radarC'); k.lathe([(0, .22), (.5, .18), (.52, 0)], GREY, 10); th = np.linspace(-1.55, 1.55, 11); k.loft([[(x, .15+.10*x*x, .85+z), (x, .10+.10*x*x, .85+z)] for x in th for z in (0,)], GREY, (0, 0)) if False else [k.quad([(a, .1+.1*a*a, .55), (b, .1+.1*b*b, .55), (b, .18+.1*b*b, 1.15), (a, .18+.1*a*a, 1.15)], RADAR, two=True) for a, b in zip(th[:-1], th[1:])]; k.beam((0, .1, .8), (0, 1.0, .75), .07, GREY, tile='s_grey'); k.beam((-1.2, .08, .8), (1.2, .08, .8), .08, GREY, tile='s_grey')
def jbd(k):
    """blast deflector, origin on the hinge, panel lies towards -Y when lowered (z=0 flush with the deck)"""
    k.unit('jbd')
    for i in range(3):
        x = (i-1)*3.05; k.box((x, -2.1, -.04), (2.98, 4.15, .07), DECK, 0); k.box((x, -2.1, -.12), (2.7, 3.9, .10), DARK, 0)
        for y in (-.8, -2.1, -3.4): k.beam((x-1.35, y, -.2), (x+1.35, y, -.2), .14, METAL)
        for s in (-.9, .9): k.beam((x+s, -.2, -.24), (x+s, -3.9, -.24), .16, DARK)
JBD_ANG = 52.
def jbd_legs(k):
    a = math.radians(JBD_ANG); 
    for i in range(3):
        for s in (-.9, .9): x = CATS[1]['x']+(i-1)*3.05+s; k.cyl((x, 58.-.4, DZ-.02), (x, 58.-2.9*math.cos(a)-.1, DZ+2.9*math.sin(a)-.25), .09, METAL, seg=8, tile='s_metal')
def deckgear(k):
    """arresting wires with sheaves, catapult shuttles, bow and stern bits standing on the deck"""
    k.unit('dgear')
    for w in WIRES:
        c = np.array([*(S0+SD*w), DZ]); L = 15.2; p = lambda t, z: c+V3(*(SR*t), 0)+V3(0, 0, z)
        ts = np.linspace(-L, L, 13); hz = .10+.05*np.cos(ts/L*math.pi*5)*0+.05; k.tube([p(-L, .03)]+[p(t, .13) for t in ts[1:-1]]+[p(L, .03)], .021, METAL, 5, tile='s_cable')
        for t in (-9., -4.5, 0, 4.5, 9.): k.loft([[p(t+q, z)+V3(*(SD*y), 0) for y, z in ((-.42, 0), (0, .115), (.42, 0))] for q in (-.035, .035)], METAL, tile='s_metal')
        for s in (-1, 1): k.lathe([(-.02, .42), (.05, .42), (.09, .30), (.10, 0)], METAL, 14, p(s*(L+.25), 0)); k.box(p(s*(L+.75), .05), (.5, .5, .12), METAL, .03)
    for c in CATS:
        h = math.radians(c['h']); d = V3(math.sin(h), math.cos(h), 0); r = V3(d[1], -d[0], 0); o = V3(c['x'], c['y'], DZ); q = lambda x, y, z: o+r*x+d*y+V3(0, 0, z)
        k.loft([[q(x, y, z) for x, z in ((-w, 0), (-w*.7, h_), (w*.7, h_), (w, 0))] for y, w, h_ in ((-.75, .10, .02), (-.35, .17, .13), (.3, .17, .17), (.62, .09, .05))], METAL); k.box(q(0, .1, .16), (.10, .3, .10), METAL, .02); [k.box(q(x, -1.6, .02), (.12, 1.2, .05), METAL, 0, 's_metal') for x in (-.4, .4)]
        k.loft([[q(x, 76.2+y, z) for x, z in ((-.5, 0), (-.4, .10), (.4, .10), (.5, 0))] for y in (0, 1.1)], METAL)
    for x, y in ((-6., 143.2), (6., 143.2), (-13.6, 131), (14.2, 131)): [k.lathe([(0, .16), (.35, .16), (.4, .2), (.44, .2), (.46, 0)], GREY, 10, (x+q, y, DZ)) for q in (-.4, .4)] if False else None
    jbd_legs(k)
def lights():
    """small emissive markers: (kind, position, size)"""
    o = []; 
    for t in np.arange(4, SL, 8.): 
        for s in (-1, 1): p = S0+SD*t+SR*s*13.35; o.append(('b', (*p, DZ+.01), .06))
    for y in np.arange(-138, 140, 9.):
        o.append(('m', (xp(y)-.14, y, 16.99), .055)); o.append(('m', (xs(y)+.14, y, 16.99), .055)) if not any(e['s'] > 0 and e['y0']-1 < y < e['y1']+1 for e in ELEV) else 0
    for x in np.linspace(xp(-143)+1, xs(-143)-1, 11): o.append(('c', (x, -144.52, 15.9), .10))
    o += [('c', (24.6, 5.6, 54.9), .16), ('c', (24.6, -11.6, 39.6), .13), ('b', (25., 24.95, 31.3), .12), ('z', (28.75, 20., 28.7), .14), ('c', (18.6, 9., 28.3), .12)]
    return o
# ================================================================= parked aircraft and deck vehicles (atlas 'air')
def ring(y, xc_, zc, hw, hh, p=1., n=18, flat=0.):
    """superellipse section across the fuselage"""
    o = []
    for a in np.arange(n)*2*math.pi/n+math.pi/n:
        c, s = math.sin(a), math.cos(a); x, z = np.sign(c)*abs(c)**p*hw, np.sign(s)*abs(s)**p*hh; z = z*(1-flat*(z < 0)); o.append((xc_+x, y, zc+z))
    return o
AF = [(1, .0), (.72, .30), (.42, .50), (.18, .43), (.05, .24), (0, 0), (.05, -.20), (.18, -.34), (.42, -.38), (.72, -.22)]
def wing(k, st, cls, cap=(1, 1), up=None, M=None):
    """st: (span position point (x,z), leading edge y, chord, thickness ratio); up: section plane normal, 'v' for fins"""
    rs = []
    for (x, z), le, c, t in st: rs.append([(x+(h*c*t if up == 'v' else 0), le-u*c, z+(0 if up == 'v' else h*c*t)) for u, h in AF])
    k.loft(rs, cls, cap, M=M)
def wheel(k, c, r, w, seg=16, ax=(1, 0, 0)):
    k.lathe([(-w/2, r*.55), (-w/2, r*.82), (-w*.30, r*.98), (0, r), (w*.30, r*.98), (w/2, r*.82), (w/2, r*.55)], RUBBER, seg, c, ax); k.lathe([(-w*.40, 0), (-w*.42, r*.30), (-w*.30, r*.42), (-w*.46, r*.58), (w*.46, r*.58), (w*.30, r*.42), (w*.42, r*.30), (w*.40, 0)], GULL, seg, c, ax)
AIR = dict(ad=dict(fold=3.45, hz=.0, ang=108., piv=(-.30,), main=(1.95, 1.35, -2.62, .42), tail=(0, -5.45, -1.02, .19)), jet=dict(fold=2.75, ang=112., piv=(-.28,), main=(1.35, -.75, -1.78, .33), tail=(0, 3.7, -1.78, .25)))
def ad(k):
    """radial engined attack aircraft, span 14.6 m, length 11.7 m; tag 1/2 = folding outer panels (right/left)"""
    k.unit('ad'); B = BLUE
    k.loft([ring(y, 0, zc, hw, hh, p) for y, zc, hw, hh, p in ((4.62, 0, .60, .60, 1), (4.55, 0, .68, .68, 1), (4.30, 0, .77, .77, 1), (3.8, 0, .82, .82, 1), (3.05, 0, .84, .84, 1), (2.98, 0, .80, .81, 1))], B, (0, 0)); k.lathe([(0, .605), (-.25, .56), (-.5, .56), (-.52, .2), (-.52, 0)], ENGINE, 18, (0, 4.62, 0), (0, 1, 0)); k.lathe([(0, 0), (.45, .20), (.62, .16), (.66, 0)], METAL, 12, (0, 4.0, 0), (0, 1, 0))
    for i in range(9): a = i*2*math.pi/9; k.cyl((.2*math.sin(a), 4.32, .2*math.cos(a)), (.52*math.sin(a), 4.32, .52*math.cos(a)), .095, ENGINE, seg=6)
    k.loft([ring(y, 0, zc, hw, hh, p) for y, zc, hw, hh, p in ((3.1, 0, .72, .74, 1), (2.4, .01, .73, .86, .92), (1.4, .02, .70, .95, .88), (.2, .02, .66, .98, .88), (-1.2, .05, .58, .90, .9), (-2.8, .13, .44, .70, .95), (-4.4, .23, .29, .50, 1), (-5.8, .34, .15, .32, 1), (-6.7, .44, .05, .14, 1))], B)
    k.loft([[(w*math.sin(a), y, .62+h*max(math.cos(a), -.2)) for a in np.linspace(-math.pi*.62, math.pi*.62, 11)] for y, w, h in ((2.05, .05, .16), (1.72, .36, .42), (1.35, .43, .72), (.7, .45, .86), (.0, .43, .84), (-.7, .38, .70), (-1.4, .28, .45), (-2.1, .10, .14))], CAN, (0, 0), closed=False, orient=False)
    for s in (1, -1):
        M = np.eye(4) if s > 0 else MIR; f = 3.45
        wing(k, [((0, -.52), 2.05, 3.35, .17), ((1.95, -.47), 1.95, 3.15, .165), ((f, -.36), 1.83, 2.85, .155)], B, (0, 0), M=M); k.add([(f, 1.83-u*2.85, -.36+h*2.85*.155) for u, h in AF], [tuple(range(len(AF)))[::-1]], ZINC, closed=False, M=M)
        k.tag = 1 if s > 0 else 2; wing(k, [((f+.02, -.36), 1.83, 2.85, .155), ((5.5, -.18), 1.66, 2.30, .135), ((7.0, -.05), 1.52, 1.85, .12), ((7.32, -.02), 1.28, 1.35, .09)], B, (0, 1), M=M); k.add([(f+.02, 1.83-u*2.85, -.36+h*2.85*.155) for u, h in AF], [tuple(range(len(AF)))], ZINC, closed=False, M=M)
        for x in (4.3, 5.0, 5.7): k.prism([(1.15, -.42), (.15, -.42), (.25, -.75), (.95, -.75)], x-.04, x+.04, B, 'x', M=M@T(0, 0, (x-3.45)*.07))
        k.tag = 0; k.cyl((2.75, 1.5, -.42), (2.75, 2.75, -.42), .055, METAL, .04, 8, M=M); k.prism([(1.5, -.75), (.2, -.75), (.3, -1.02), (1.35, -1.02)], 2.72, 2.84, B, 'x', M=M)
        k.lathe([(-1.55, 0), (-1.4, .10), (-.7, .25), (.6, .27), (1.3, .17), (1.6, 0)], ORDN, 12, (2.78, .85, -1.28), (0, 1, 0), M=M); [k.prism([(-.75, .1), (-1.5, .1), (-1.55, .42), (-1.15, .42)], -.015, .015, ORDN, 'x', M=M@T(2.78, .85, -1.28)@R(a, 'Y')) for a in (45, 135, 225, 315)]
        x, y, z, r = AIR['ad']['main']; k.cyl((x, 1.5, -.5), (x, y+.02, z+r), .085, METAL, .07, 8, M=M); k.cyl((x, 1.5, -.7), (x, y+.02, z+r+.3), .11, GULL, .11, 8, M=M); k.cyl((x, .6, -.62), (x, y, z+r+.75), .05, GULL, seg=6, M=M); wheel(k, (x+s*0+.14, y, z+r), r, .24) if s > 0 else wheel(k, (-x-.14, y, z+r), r, .24); k.prism([(1.85, -.55), (.95, -.55), (1.05, -1.75), (1.6, -1.75)], x-.16, x-.13, B, 'x', M=M); k.prism([(2.1, -.6), (.4, -.62), (.55, -.95), (1.9, -1.0)], x+.33, x+.36, B, 'x', M=M)
        wing(k, [((0, .50), -4.75, 1.65, .10), ((1.4, .52), -4.95, 1.38, .10), ((2.75, .54), -5.2, 1.0, .09), ((2.9, .54), -5.4, .7, .07)], B, (0, 1), M=M)
        for i in range(4): k.cyl((.70, 2.92-.10*i, -.10-.16*i), (.86, 2.62-.10*i, -.12-.16*i), .06, METAL, seg=6, M=M); k.cyl((.70, 2.92-.10*i, .14+.14*i*.8), (.84, 2.62-.10*i, .15+.14*i*.8), .055, METAL, seg=6, M=M)
    wing(k, [((0, .60), -3.3, 3.4, .045), ((0, 1.0), -4.6, 2.35, .08), ((0, 2.0), -5.05, 1.85, .09), ((0, 2.75), -5.4, 1.32, .08), ((0, 2.92), -5.65, .9, .06)], B, (1, 1), 'v')
    x, y, z, r = AIR['ad']['tail']; k.cyl((0, y+.15, .0), (0, y, z+r+.05), .055, METAL, seg=8); wheel(k, (0, y, z+r), r, .12, 12); k.tube([(0, -4.4, -.28), (0, -5.2, -.42), (0, -6.6, -.32)], .045, METAL, 6); k.box((0, -6.68, -.34), (.12, .22, .07), METAL, .02)
    k.lathe([(-1.9, 0), (-1.7, .13), (-.8, .33), (.8, .35), (1.7, .2), (2.0, 0)], B, 14, (0, .6, -1.45), (0, 1, 0)); k.prism([(1.5, -.8), (-.2, -.8), (0, -1.15), (1.3, -1.15)], -.05, .05, B, 'x'); k.cyl((0, -.9, 1.35), (0, -1.05, 2.05), .025, METAL, .012, 5)
    k.lathe([(0, 0), (-.02, .24), (.28, .25), (.52, .17), (.66, 0)], METAL, 14, (0, 4.72, 0), (0, 1, 0))
    for i in range(4):
        rs = []
        for r_, c, t, h in ((.2, .20, 58, .13), (.55, .34, 47, .075), (1.1, .40, 34, .045), (1.6, .37, 25, .032), (1.95, .28, 20, .022), (2.04, .12, 18, .012)):
            a = math.radians(t); rs.append([(u*c*math.cos(a)-v*math.sin(a), 4.92+u*c*math.sin(a)+v*math.cos(a), r_) for u, v in ((-.5, 0), (-.15, h/2), (.25, h/2.4), (.5, 0), (.2, -h/2.2), (-.2, -h/2.2))])
        k.loft(rs, PROP, M=T(0, 4.92, 0)@R(i*90+17, 'Y')@T(0, -4.92, 0))
def jet(k):
    """single engined jet, span 9.8 m, length 11.6 m; tags 1/2 = folding panels"""
    k.unit('jet'); G = GULL
    k.loft([ring(y, 0, zc, hw, hh, p) for y, zc, hw, hh, p in ((5.75, -.18, .03, .03, 1), (5.4, -.17, .16, .16, 1), (4.6, -.12, .34, .36, 1), (3.6, -.04, .47, .52, .97), (2.6, .02, .54, .64, .95), (1.4, .05, .60, .74, .9), (0, .08, .66, .78, .9), (-1.6, .12, .62, .72, .95), (-3.2, .18, .52, .58, 1), (-4.6, .22, .42, .46, 1), (-5.0, .23, .40, .43, 1))], G, (1, 0)); k.lathe([(0, .415), (-.08, .38), (.25, .36), (.9, .33), (.92, 0)], SOOT, 18, (0, -5.0, .23), (0, 1, 0), sx=1, sy=1.0)
    k.loft([[(w*math.sin(a), y, .42+h*max(math.cos(a), -.2)) for a in np.linspace(-math.pi*.6, math.pi*.6, 11)] for y, w, h in ((4.15, .05, .10), (3.7, .27, .34), (3.1, .37, .58), (2.4, .39, .66), (1.7, .36, .58), (.9, .28, .42), (-.4, .12, .32))], CAN, (0, 0), closed=False, orient=False)
    for s in (1, -1):
        M = np.eye(4) if s > 0 else MIR; f = 2.75
        k.loft([[(xc_+(hw*np.sign(math.sin(a))*abs(math.sin(a))**.8), y, .10+hh*np.sign(math.cos(a))*abs(math.cos(a))**.8) for a in np.arange(14)*2*math.pi/14] for y, xc_, hw, hh in ((1.95, .74, .24, .50), (1.85, .75, .27, .54), (1.2, .74, .30, .58), (0, .66, .30, .58), (-1.4, .52, .26, .50), (-2.6, .40, .18, .40))], G, (0, 1), M=M); k.loft([[(xc_+hw*np.sign(math.sin(a))*abs(math.sin(a))**.8, y, .10+hh*np.sign(math.cos(a))*abs(math.cos(a))**.8) for a in np.arange(14)*2*math.pi/14] for y, xc_, hw, hh in ((1.95, .74, .24, .50), (1.5, .74, .22, .48), (1.2, .74, .22, .48))], SOOT, (0, 1), M=M, orient=False)
        wing(k, [((0, -.40), 1.9, 4.6, .085), ((.6, -.38), 1.55, 4.15, .08), ((f, -.30), -.05, 2.75, .075)], G, (0, 0), M=M); k.add([(f, -.05-u*2.75, -.30+h*2.75*.075) for u, h in AF], [tuple(range(len(AF)))[::-1]], ZINC, closed=False, M=M)
        k.tag = 1 if s > 0 else 2; wing(k, [((f+.02, -.30), -.05, 2.75, .075), ((4.0, -.26), -.98, 1.95, .07), ((4.75, -.24), -1.53, 1.45, .065), ((4.92, -.24), -1.85, 1.0, .05)], G, (0, 1), M=M); k.add([(f+.02, -.05-u*2.75, -.30+h*2.75*.075) for u, h in AF], [tuple(range(len(AF)))], ZINC, closed=False, M=M); k.tag = 0
        x, y, z, r = AIR['jet']['main']; k.cyl((x, y+.2, -.4), (x, y, z+r), .075, METAL, .065, 8, M=M); k.cyl((x, y+.2, -.5), (x, y, z+r+.35), .095, WHITE, seg=8, M=M); wheel(k, (s*(x+.13), y, z+r), r, .20); k.prism([(.3, -.45), (-.7, -.45), (-.6, -1.25), (.1, -1.25)], x+.02, x+.045, WHITE, 'x', M=M); k.prism([(.5, -.6), (-1.2, -.6), (-1.1, -.95), (.4, -.95)], x-.55, x-.525, WHITE, 'x', M=M)
        k.lathe([(-1.9, 0), (-1.6, .12), (-.8, .25), (.8, .26), (1.6, .13), (1.95, 0)], WHITE, 12, (2.05, .05, -.98), (0, 1, 0), M=M); k.prism([(.55, -.35), (-1.2, -.35), (-.9, -.8), (.45, -.8)], 2.01, 2.09, G, 'x', M=M)
        wing(k, [((0, .62), -3.5, 1.75, .06), ((1.0, .62), -3.95, 1.25, .06), ((1.75, .62), -4.35, .8, .05)], G, (0, 1), M=M)
    wing(k, [((0, .5), -2.6, 2.9, .05), ((0, 1.1), -3.35, 2.15, .06), ((0, 2.5), -4.55, 1.25, .06), ((0, 2.65), -4.8, .85, .05)], G, (1, 1), 'v'); k.tube([(0, -3.0, -.40), (0, -5.1, -.55)], .05, METAL, 6); k.box((0, -5.2, -.57), (.14, .25, .08), METAL, .02)
    x, y, z, r = AIR['jet']['tail']; k.cyl((0, y-.1, -.3), (0, y, z+r), .07, METAL, .06, 8); k.cyl((0, y-.1, -.5), (0, y-.03, z+r+.4), .09, WHITE, seg=8); [k.cyl((q, y, z+r+.4), (q, y, z+r), .03, METAL, seg=6) for q in (-.12, .12)]; wheel(k, (0, y, z+r), r, .15, 14)
    for q in (-.26, .26): k.prism([(y+.5, -.45), (y-.7, -.5), (y-.6, -.95), (y+.4, -.95)], q-.012, q+.012, WHITE, 'x')
    k.cyl((0, 5.7, -.18), (0, 6.45, -.18), .025, METAL, .012, 6); k.box((0, -1.0, .95), (.05, .5, .22), WHITE, .02)
def vehicles(k):
    k.unit('tug')   # low aircraft tractor, 4.3 m, front +Y
    k.prism([(-2.1, .35), (2.1, .35), (2.15, .85), (1.7, 1.0), (.35, 1.08), (.25, .78), (-1.05, .78), (-1.15, 1.05), (-2.1, 1.02)], -.95, .95, YELLOW, 'x'); k.box((0, 1.2, 1.06), (1.3, 1.3, .05), DARK, .01); k.box((0, 2.17, .62), (1.2, .06, .36), DARK, .01); k.box((0, 2.24, .42), (1.7, .16, .22), DARK, .04); k.box((0, -2.18, .5), (.35, .22, .22), METAL, .04)
    for x in (-.42, .42): k.box((x, -.45, .95), (.55, .5, .12), CANVAS, .04); k.box((x, -.78, 1.22), (.55, .12, .5), CANVAS, .04)
    k.tube([(-.42, .25, 1.05), (-.42, .02, 1.38)], .025, METAL, 6); k.lathe([(-.02, .20), (.02, .20)], DARK, 12, (-.42, .0, 1.40), (0, -.8, 1)); [k.lathe([(-.05, 0), (-.04, .10), (.04, .11), (.05, 0)], WIN, 10, (x, 2.17, .80), (0, 1, 0)) for x in (-.72, .72)]
    for x in (-1, 1): [wheel(k, (x*.86, y, .42), .42, .30, 14) for y in (-1.35, 1.35)]; k.box((x*.86, 1.35, .90), (.36, 1.1, .05), YELLOW, .02)
    k.lathe([(0, .05), (.3, .05), (.31, .09), (.42, .09), (.44, 0)], RED, 8, (.75, -1.6, 1.02)); k.box((.0, -1.65, 1.12), (1.2, .7, .2), YELLOW, .04)
    k.unit('tilly')  # crash crane, 8 m, front +Y
    k.box((0, .2, 1.0), (2.7, 7.6, .75), YELLOW, .08); k.box((0, .2, 1.40), (2.6, 7.3, .06), DARK, 0)
    for x in (-1, 1): [wheel(k, (x*1.25, y, .62), .62, .46, 16) for y in (-2.2, -.7, 2.7)]; k.box((x*1.25, 2.7, 1.33), (.5, 1.6, .07), YELLOW, .02); k.box((x*1.25, -1.45, 1.33), (.5, 3.2, .07), YELLOW, .02)
    k.box((-.75, 2.6, 2.15), (1.1, 1.5, 1.5), YELLOW, .08); k.quad([(-1.25, 3.37, 2.1), (-.25, 3.37, 2.1), (-.25, 3.37, 2.75), (-1.25, 3.37, 2.75)][::-1], WIN); [k.quad([(q, 2.0, 2.1), (q, 3.2, 2.1), (q, 3.2, 2.75), (q, 2.0, 2.75)], WIN, two=True) for q in (-1.315, -.185)]; k.box((.55, 2.9, 1.75), (1.2, 1.1, .75), YELLOW, .06); k.box((0, -3.0, 2.0), (2.4, 1.4, 1.2), YELLOW, .08); [k.box((q, -3.0, 2.0), (.04, 1.0, .7), DARK, 0) for q in (-1.21, 1.21)]
    k.lathe([(0, .9), (.25, .9), (.27, 0)], DARK, 16, (0, -1.0, 1.42)); 
    for s in (-1, 1): k.lattice((s*.95, -1.6, 1.7), (s*.28, 5.6, 6.3), .38, .42, 9, .045, YELLOW, 's_yellow', .24, .26); k.beam((s*.9, -1.7, 1.7), (s*.5, -2.6, 4.6), .16, YELLOW); k.cyl((s*.5, -2.6, 4.6), (s*.28, 5.5, 6.35), .03, DARK, seg=4, caps=False, tile='s_cable'); k.cyl((s*.5, -2.6, 4.6), (s*.9, -3.6, 1.7), .03, DARK, seg=4, caps=False, tile='s_cable')
    for t in (.25, .5, .75, 1.): a = 1-t; k.beam((-.95*a-.28*t, -1.6+7.2*t, 1.7+4.6*t), (.95*a+.28*t, -1.6+7.2*t, 1.7+4.6*t), .11, YELLOW, tile='s_yellow')
    k.beam((-.5, -2.6, 4.6), (.5, -2.6, 4.6), .16, YELLOW); k.cyl((0, 5.6, 6.2), (0, 5.6, 4.0), .03, DARK, seg=4, caps=False, tile='s_cable'); k.lathe([(-.25, 0), (-.2, .17), (.2, .17), (.25, 0)], RED, 10, (0, 5.6, 3.8)); k.tube([(0, 5.6, 3.55), (0, 5.6, 3.35), (.13, 5.6, 3.2), (.25, 5.6, 3.35)], .04, METAL, 6)
    k.unit('fire')   # small crash truck, 5 m
    k.box((0, 0, .78), (1.9, 4.8, .45), RED, .06); k.box((0, 1.25, 1.55), (1.8, 1.2, 1.2), RED, .10); k.quad([(-.75, 1.86, 1.5), (.75, 1.86, 1.5), (.75, 1.86, 2.02), (-.75, 1.86, 2.02)][::-1], WIN); [k.quad([(q, .85, 1.5), (q, 1.65, 1.5), (q, 1.65, 2.02), (q, .85, 2.02)], WIN, two=True) for q in (-.912, .912)]; k.box((0, 2.1, 1.2), (1.7, .6, .55), RED, .08); k.box((0, 2.42, 1.1), (1.2, .04, .35), DARK, 0); k.box((0, -1.1, 1.45), (1.8, 2.4, .9), RED, .06); k.lathe([(-.9, 0), (-.85, .35), (.85, .35), (.9, 0)], METAL, 14, (0, -.7, 2.0), (0, 1, 0)); k.lathe([(-.35, .3), (.35, .3)], WHITE, 14, (0, -1.95, 2.0), (1, 0, 0)); k.box((0, 2.5, .72), (1.9, .14, .25), METAL, .03); k.lathe([(0, .1), (.18, .1), (.2, 0)], RED, 8, (0, 1.25, 2.15))
    for x in (-1, 1): [wheel(k, (x*.82, y, .42), .42, .26, 14) for y in (-1.5, 1.65)]; k.lathe([(0, .11), (.03, .11), (.04, 0)], WIN, 10, (x*.7, 2.42, 1.15), (0, 1, 0))
    k.unit('cart')   # ordnance trolley with three stores, 3.2 m
    k.box((0, 0, .42), (1.0, 2.6, .10), YELLOW, .02); [wheel(k, (x, y, .24), .24, .14, 12) for x in (-.55, .55) for y in (-.95, .95)]; k.beam((0, 1.3, .42), (0, 2.5, .30), .07, YELLOW); k.beam((-.3, 2.5, .3), (.3, 2.5, .3), .06, YELLOW)
    for x, z in ((-.30, .70), (.30, .70), (0, 1.12)):
        k.lathe([(-1.25, 0), (-1.15, .08), (-.6, .20), (.55, .215), (1.05, .13), (1.25, 0)], ORDN, 12, (x, 0, z), (0, 1, 0)); [k.prism([(-.65, .06), (-1.2, .06), (-1.25, .27), (-.95, .27)], -.01, .01, ORDN, 'x', M=T(x, 0, z)@R(a, 'Y')) for a in (45, 135, 225, 315)]
    k.unit('fork')   # forklift
    k.box((0, -.3, .65), (1.05, 1.9, .65), YELLOW, .08); k.box((0, -1.1, 1.05), (1.05, .55, .5), YELLOW, .08); k.box((0, -.35, 1.05), (.5, .5, .14), CANVAS, .03); k.box((0, -.62, 1.35), (.5, .1, .5), CANVAS, .03)
    for x in (-1, 1): wheel(k, (x*.48, .45, .32), .32, .22, 12); wheel(k, (x*.45, -.95, .27), .27, .2, 12); k.beam((x*.48, .4, .9), (x*.42, .2, 2.0), .06, YELLOW, tile='s_yellow'); k.beam((x*.48, -.95, 1.2), (x*.42, -.75, 2.0), .06, YELLOW, tile='s_yellow'); k.beam((x*.42, .2, 2.0), (x*.42, -.75, 2.0), .06, YELLOW, tile='s_yellow'); k.beam((x*.32, .85, .15), (x*.32, .85, 2.2), .12, DARK, tile='s_dark'); k.beam((x*.25, .92, .2), (x*.25, 1.95, .2), .11, METAL, h=.05, tile='s_metal', caps=True)
    k.beam((-.38, .85, 2.15), (.38, .85, 2.15), .10, DARK, tile='s_dark'); k.beam((-.4, .92, .55), (.4, .92, .55), .06, DARK, h=.3, tile='s_dark')
def stance(t):
    """matrix that puts the wheels of a parked aircraft on z=0"""
    a = AIR[t]; ym, zm, yt, zt = a['main'][1], a['main'][2], a['tail'][1], a['tail'][2]; an = math.degrees(math.atan2(zm-zt, ym-yt)) if t == 'ad' else 0.; M = R(-an, 'X'); z = min(ap(M, V3(0, ym, zm))[2], ap(M, V3(0, yt, zt))[2]); return T(0, 0, -z)@M
def place(x, y, hd, u=None): return T(x, y, DZ)@R(-hd, 'Z')@(stance(u) if u else np.eye(4))
PARK = [('jet', 1, 16.6, 68.5, -14), ('jet', 1, 16.4, 82., -16), ('ad', 1, 16.0, 97.0, -18), ('jet', 0, 24.9, 45.8, 0), ('ad', 1, 14.6, 5.5, -28), ('ad', 1, 14.4, -9.5, -28), ('ad', 1, 15.0, -78., -22), ('ad', 1, 15.4, -93., -22)]
VEH = [('tilly', 16.8, 31.0, -92), ('tug', 17.4, 21.6, -12), ('tug', 11.6, -26.6, -30), ('tug', 17.8, 57.8, 80), ('fire', 18.0, 15.6, 4), ('cart', 17.8, -21.0, 12), ('cart', 19.2, -24.6, 5), ('cart', 16.4, -106.5, 60), ('fork', 20.6, -34.5, 160), ('tug', 14.6, -112., -140)]
# ================================================================= meshes -> atlas -> numpy
GROUP = dict(tower=['island', 'walk', 'edge', 'crane', 'dgear', 'lens', 'gun5', 'gun3', 'radarA', 'radarB', 'radarC', 'jbd'], air=['ad', 'jet', 'tug', 'tilly', 'fire', 'cart', 'fork'])
STRIP = 144; ATL = 4096
def strip_rects():
    """trim strip at the bottom of the atlas: grating 512x128 (6 m x 1.45 m) and flat swatches; pixels x0,y0,w,h from the bottom"""
    d = dict(grate=(8, 8, 512, 128)); x = 536
    for n in SW: d[n] = (x, 8, 128, 128); x += 144
    return d
def build_units():
    k = Kit(); island(k); catwalks(k); edges_(k); crane(k); deckgear(k); lens(k); guns(k); radars(k); jbd(k); ad(k); jet(k); vehicles(k); return k
def to_bpy(u, name):
    import bpy
    me = bpy.data.meshes.new(name); me.from_pydata(np.concatenate(u['V']).tolist(), [], [list(f) for f in u['F']]); n = len(u['F']); assert len(me.polygons) == n, (name, len(me.polygons), n)
    for an, val in (('part', u['P']), ('tag', u['G']), ('tilei', [-1 if t is None else (['grate']+SW).index(t) for t in u['T']])): a = me.attributes.new(an, 'INT', 'FACE'); a.data.foreach_set('value', np.array(val, np.int32))
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def unwrap_group(g, k):
    """smart unwrap of all unique faces of a group into one atlas; returns soups per unit"""
    import bpy, bmesh
    from lib import reset, sel, join
    import bake as bk
    reset(); obs = []; W_ = dict(walk=.45, edge=.45, dgear=1.2, gun5=1.15, gun3=1.2, lens=1.6, radarA=.9, radarB=1.1, jbd=1.2, crane=1., tug=1.0, fire=1., cart=1., tilly=.75)
    names = GROUP[g]; 
    for i, n in enumerate(names): o = to_bpy(k.u[n], n); a = o.data.attributes.new('unit', 'INT', 'FACE'); a.data.foreach_set('value', np.full(len(o.data.polygons), i, np.int32)); obs.append(o)
    o = join(obs, g); me = o.data; nf = len(me.polygons); G = lambda n: (lambda b: (me.attributes[n].data.foreach_get('value', b), b)[1])(np.empty(nf, np.int32))
    bpy.ops.object.shade_smooth(); bm = bmesh.new(); bm.from_mesh(me); an = math.radians(35)
    for e in bm.edges: e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < an
    bm.to_mesh(me); bm.free(); til = G('tilei'); un = G('unit'); wt = np.array([W_.get(n, 1.) for n in names], F)[un]; pt = G('part'); wt[np.isin(pt, (RADAR,)) & (un == names.index('radarA') if g == 'tower' else False)] *= .5
    c = np.empty(nf*3, F); me.polygons.foreach_get('normal', c); nz = c.reshape(-1, 3)[:, 2]; wt[(nz < -.7)] *= .5   # undersides need less
    if g == 'tower': il = un == names.index('island'); wt[il & (pt == DECK)] *= .5; wt[il & (np.abs(nz) < .5)] *= 1.35; c = np.empty(nf*3, F); me.polygons.foreach_get('center', c); wt[(un == names.index('edge')) & (c.reshape(-1, 3)[:, 2] < -1.5)] *= .4
    # unwrap only the unique faces: tiled ones go to a separate object first
    from lib import split_faces
    x = split_faces(o, til >= 0, 'tiled'); wt = wt[til < 0]; bk.unwrap(o, ATL, 3, angle=50, weights=wt); out = {}
    for ob in (o, x):
        if ob is None: continue
        me = ob.data; me.calc_loop_triangles(); nt = len(me.loop_triangles); lp = np.empty(nt*3, np.int32); me.loop_triangles.foreach_get('loops', lp); tv = np.empty(nt*3, np.int32); me.loop_triangles.foreach_get('vertices', tv); pi = np.empty(nt, np.int32); me.loop_triangles.foreach_get('polygon_index', pi)
        v = np.empty(len(me.vertices)*3, F); me.vertices.foreach_get('co', v); cn = np.empty(len(me.loops)*3, F); me.corner_normals.foreach_get('vector', cn); nf = len(me.polygons); A = {n: (lambda b: (me.attributes[n].data.foreach_get('value', b), b)[1])(np.empty(nf, np.int32))[pi] for n in ('part', 'tag', 'unit', 'tilei')}
        V_ = v.reshape(-1, 3)[tv].reshape(-1, 3, 3); N_ = cn.reshape(-1, 3)[lp].reshape(-1, 3, 3)
        if ob is o:
            uv = np.empty(len(me.loops)*2, F); me.uv_layers['atlas'].uv.foreach_get('vector', uv); U_ = uv.reshape(-1, 2)[lp].reshape(-1, 3, 2); U_[..., 1] = (STRIP+U_[..., 1]*(ATL-STRIP-4))/ATL; U_[..., 0] = np.clip(U_[..., 0], 0, 1)
        else:   # rebuild the uv of tiled faces: join() keeps the order of units, split_faces the order of faces
            Uf = [q for n in names for q, t in zip(k.u[n]['UV'], k.u[n]['T']) if t is not None]; ls = np.empty(nf, np.int32); me.polygons.foreach_get('loop_start', ls); lt = np.empty(nf, np.int32); me.polygons.foreach_get('loop_total', lt); assert [len(q) for q in Uf] == lt.tolist(); L = np.concatenate([np.array(q, F) for q in Uf]); U_ = L[lp].reshape(-1, 3, 2); rc = strip_rects(); R4 = np.array([rc[n] for n in ['grate']+SW], F)[A['tilei']]; U_ = (R4[:, None, :2]+.5+U_*(R4[:, None, 2:]-1))/ATL
        for i, n in enumerate(names): m = A['unit'] == i; out.setdefault(n, []).append((V_[m], U_[m], N_[m], A['part'][m], A['tag'][m], A['tilei'][m]))
    out = {n: tuple(np.concatenate(z) for z in zip(*v)) for n, v in out.items()}; print(g, {n: len(v[0]) for n, v in out.items()}); return out
def bent(s, t, fold):
    """soup of an aircraft with the outer wings folded"""
    V_, U_, N_, P_, G_, L_ = s
    if not fold: return s
    V_, N_ = V_.copy(), N_.copy(); a = AIR[t]
    for tg, sg in ((1, 1), (2, -1)): m = G_ == tg; M = T(sg*a['fold'], 0, a['piv'][0])@R(-sg*a['ang'], 'Y')@T(-sg*a['fold'], 0, -a['piv'][0]); V_[m] = ap(M, V_[m]); N_[m] = N_[m]@M[:3, :3].T
    return V_.astype(F), U_, N_.astype(F), P_, G_, L_
def geo():
    k = build_units(); D = dict(hull=hull_geo(), deck=deck_geo()); log('hull tris', len(D['hull'][0]), 'deck', [len(d[0]) for d in D['deck']])
    for g in ('tower', 'air'): D[g] = unwrap_group(g, k); log('unwrapped', g)
    pickle.dump(D, open(WK+'/geo.pkl', 'wb')); n = len(D['hull'][0])+sum(len(d[0]) for d in D['deck']); cnt = placements(); t = {u: len(D[g][u][0]) for g in ('tower', 'air') for u in D[g]}; n += sum(t[u] for u, *_ in cnt); print('total tris', n)
def placements():
    """(unit, node name, matrix, folded)"""
    I = np.eye(4); o = [(u, u.capitalize(), I, 0) for u in ('island', 'walk', 'edge', 'crane', 'dgear')]; h = math.degrees(math.atan2(SD[0], SD[1])); o.append(('lens', 'Lens', T(*LENS)@R(-h, 'Z'), 0))
    yaw = [80, -75, 115, -140, 60, 75, -85]; o += [('gun5' if i < 4 else 'gun3', f'Gun_{i+1}', T(x, y, z)@R(-yaw[i], 'Z'), 0) for i, (x, y, z, r, s) in enumerate(SPON)]
    o += [('radarA', 'Radar_1', T(24.6, -11.6, 36.55)@R(-70, 'Z'), 0), ('radarB', 'Radar_2', T(24.5, 12.2, 35.4)@R(-40, 'Z'), 0), ('radarC', 'Radar_3', T(24.6, 7.0, 43.6)@R(-120, 'Z'), 0)]
    o += [('jbd', 'JBD_1', T(CATS[0]['x'], 58., DZ-.005)@R(-CATS[0]['h'], 'Z'), 0), ('jbd', 'JBD_2', T(CATS[1]['x'], 58., DZ-.005)@R(-JBD_ANG, 'X'), 0)]
    o += [(t, f'Parked_{i+1}', place(x, y, hd, t), f) for i, (t, f, x, y, hd) in enumerate(PARK)]; o += [(t, f'Vehicle_{i+1}', place(x, y, hd), 0) for i, (t, x, y, hd) in enumerate(VEH)]
    o += [('ad', 'Hangar_1', T(8.6, 41.5, 6.62)@R(-65, 'Z')@stance('ad'), 1), ('ad', 'Hangar_2', T(9.2, -53.5, 6.62)@R(-110, 'Z')@stance('ad'), 1), ('tug', 'Hangar_3', T(13.5, 51.5, 6.62)@R(20, 'Z'), 0), ('cart', 'Hangar_4', T(-12.5, -72., 6.62)@R(80, 'Z'), 0)]   # seen through the open hangar bays
    return o
def moved(s, M): return ap(M, s[0].reshape(-1, 3)).reshape(-1, 3, 3).astype(F), s[1], (s[2]@M[:3, :3].T).astype(F)
# ================================================================= ambient occlusion (Cycles) and rasterising the atlas
def soup_obj(name, V_, U_=None, N_=None):
    import bpy
    n = len(V_); me = bpy.data.meshes.new(name); me.from_pydata(V_.reshape(-1, 3).tolist(), [], np.arange(n*3).reshape(-1, 3).tolist())
    if U_ is not None: me.uv_layers.new(name='atlas').uv.foreach_set('vector', U_.astype(F).ravel())
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def ao_bake(o, w, h, dist, samples, path):
    import bpy, cv2
    from lib import sel
    s = bpy.context.scene; s.cycles.samples = samples; s.cycles.use_denoising = False; m = bpy.data.materials.new('ao'); m.use_nodes = True; nt = m.node_tree; img = bpy.data.images.new('ao', w, h, alpha=True, float_buffer=True); img.colorspace_settings.name = 'Non-Color'
    a = nt.nodes.new('ShaderNodeAmbientOcclusion'); a.samples = 8; a.inputs['Distance'].default_value = dist; e = nt.nodes.new('ShaderNodeEmission'); nt.links.new(a.outputs['AO'], e.inputs[0]); nt.links.new(e.outputs[0], next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL').inputs[0]); t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; nt.nodes.active = t; o.data.materials.append(m); sel([o]); bpy.ops.object.bake(type='EMIT', margin=6, margin_type='EXTEND', use_clear=True)
    b = np.empty(w*h*4, F); img.pixels.foreach_get(b); b = b.reshape(h, w, 4)[..., 0]; b = cv2.bilateralFilter(b, 5, .12, 2.5); np.save(path, b.astype(np.float16)); log('ao', path, w, h, float(b.mean()))
def ao(which=('hull', 'deck', 'tower', 'air')):
    from lib import reset
    D = pickle.load(open(WK+'/geo.pkl', 'rb')); A = {**D['tower'], **D['air']}
    for g in which:
        reset(); seen = set(); mine = []; rest = []; P = placements()
        if g == 'air':
            x = 0.
            for u in GROUP['air']: s = A[u]; M = T(x, 0, 0)@(stance(u) if u in AIR else np.eye(4)); V_ = moved(s, M)[0]; m = s[5] < 0; mine.append((V_[m], s[1][m])); rest.append(V_[~m]) if (~m).any() else 0; x += 30
            rest.append(np.array([[(-20, -20, 0), (400, -20, 0), (400, 20, 0)], [(-20, -20, 0), (400, 20, 0), (-20, 20, 0)]], F))
        else:
            for u, nm, M, f in P:
                s = bent(A[u], u, f) if u in AIR else A[u]; V_ = moved(s, M)[0]; m = s[5] < 0
                if g == 'tower' and u in GROUP['tower'] and u not in seen: mine.append((V_[m], s[1][m])); rest.append(V_[~m]); seen.add(u)
                else: rest.append(V_)
            H = [(D['hull'][0], D['hull'][1])]; K = [(d[0], d[1]) for d in D['deck']]; rest += [v for v, _ in H+K] if g == 'tower' else [v for v, _ in (K if g == 'hull' else H)]
            if g == 'hull': mine = H
        r = soup_obj('rest', np.concatenate(rest)); r.name = 'rest'
        if g == 'deck':
            os_ = [soup_obj('d', *K[i]) for i in (0, 1)]
            for i in (0, 1): ao_bake(os_[i], 2048, 1024, 5., 10, f'{WK}/ao_deck{i}.npy')
        else: ao_bake(soup_obj('m', np.concatenate([m[0] for m in mine]), np.concatenate([m[1] for m in mine])), 2048, 2048, dict(hull=9., tower=2.6, air=1.1)[g], dict(hull=8, tower=12, air=14)[g], f'{WK}/ao_{g}.npy')
def raster(V_, U_, N_, ch, res):
    """texel -> triangle; returns maps for paint.Paint (bottom row first). ch: extra per-triangle integers"""
    import numba as nb
    @nb.njit(cache=False, fastmath=True)
    def go(U, w, h, T_, B):
        for t in range(len(U)):
            x0, y0, x1, y1, x2, y2 = U[t, 0, 0], U[t, 0, 1], U[t, 1, 0], U[t, 1, 1], U[t, 2, 0], U[t, 2, 1]; d = (x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
            if abs(d) < 1e-9: continue
            for y in range(max(0, int(min(y0, y1, y2)-.5)), min(h, int(max(y0, y1, y2)+1.5))):
                for x in range(max(0, int(min(x0, x1, x2)-.5)), min(w, int(max(x0, x1, x2)+1.5))):
                    a = ((x1-x-.5)*(y2-y-.5)-(x2-x-.5)*(y1-y-.5))/d; b = ((x2-x-.5)*(y0-y-.5)-(x0-x-.5)*(y2-y-.5))/d; c = 1-a-b
                    if a >= -1e-4 and b >= -1e-4 and c >= -1e-4: T_[y, x] = t; B[y, x, 0] = a; B[y, x, 1] = b
    T_ = np.full((res, res), -1, np.int32); B = np.zeros((res, res, 2), F); go(U_.astype(np.float64)*res, res, res, T_, B); q = T_ >= 0; t = T_[q]; b = B[q]; w = np.concatenate([b, 1-b.sum(1, keepdims=True)], 1).astype(F); P = np.zeros((res, res, 4), F); P[q, :3] = np.einsum('ij,ijk->ik', w, V_[t]); P[q, 3] = 1; n = np.einsum('ij,ijk->ik', w, N_[t]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); N = np.zeros((res, res, 3), F); N[q] = n
    return dict(pos=P, nrm=N, idx=T_, q=q, **{k: np.where(q, v[T_], 0) for k, v in ch.items()})
# ================================================================= painting
def pt():
    global cv2, fbm, noise, Paint, text
    import cv2; from paint import fbm, noise, Paint, text; cv2.setNumThreads(2)
A3 = lambda *a: np.array(a, F)
def rnd(c, k=12.9898): t = np.sin(np.asarray(c, np.float64)*k+4.1)*43758.5453; return (t-np.floor(t)).astype(F)
def save_png(path, a, size=None):
    im = (np.clip(a, 0, 1)*255+.5).astype(np.uint8)[::-1]; im = cv2.resize(im, size, interpolation=cv2.INTER_AREA) if size else im; cv2.imwrite(path, im[..., ::-1], [cv2.IMWRITE_PNG_COMPRESSION, 2])
DIG = {'4': [[(3.0, 0), (4.2, 0), (4.2, 12), (3.0, 12)], [(0, 3.4), (5, 3.4), (5, 4.6), (0, 4.6)], [(0, 3.4), (1.25, 3.4), (4.2, 12), (3.0, 12)]], '7': [[(0, 10.8), (5, 10.8), (5, 12), (0, 12)], [(1.1, 0), (2.4, 0), (5, 10.8), (3.7, 10.8)]]}
def deck(aa=1):
    """both deck textures are cut from one 28 px/m master, rows = x (starboard up), columns = y"""
    pt(); W_, H_ = int(291*PPM), 2048; x = (DX0+(np.arange(H_, dtype=F)+.5)/PPM)[:, None]; y = (-145.5+(np.arange(W_, dtype=F)+.5)/PPM)[None, :]; X = np.broadcast_to(x, (H_, W_)); Y = np.broadcast_to(y, (H_, W_)); S = lambda q: q.astype(F)
    Pq = np.stack([X.ravel(), Y.ravel(), np.zeros(H_*W_, F)], 1); N = lambda f, o=4, s=0: fbm(Pq, f, o, s).reshape(H_, W_); rg = np.random.default_rng(47); px = PPM
    t = S((X-S0[0])*SD[0]+(Y-S0[1])*SD[1]); s = S((X-S0[0])*SR[0]+(Y-S0[1])*SR[1])
    cov = lambda d, w=1.: np.clip(.5-d*px*w, 0, 1)                      # signed distance in metres -> antialiased coverage
    rect = lambda a, b, a0, a1, b0, b1: cov(np.maximum(np.maximum(a0-a, a-a1), np.maximum(b0-b, b-b1)))
    n1, n2, n3 = N(.035, 4, 1), N(.22, 4, 2), N(1.3, 4, 3); fi = N(9., 2, 4); gr = rg.random((H_, W_), F); gr = .6*cv2.GaussianBlur(gr, (0, 0), .7)+.4*gr; log('noise')
    # ---- non-skid coating laid in lanes, older and newer coats
    la = np.floor((X+.6*np.round((n1-.5)*0))/3.66); ln = np.floor((Y+rnd(la)*14)/14.6); cell = la*17+ln*5; tone = rnd(cell)-.5; b = .228+.020*tone+.075*(n1-.5)+.060*(n2-.5)+.035*(n3-.5)+.075*(gr-.5); alb = np.stack([b*.985, b*1.0, b*1.035], -1).astype(F); rough = S(.86+.06*(n2-.5)+.05*tone); metal = np.zeros((H_, W_), F); h = S(.0042*(gr-.5)+.0016*(fi-.5))
    def mix(c, w): alb.__iadd__((A3(*c) if np.ndim(c[0]) == 0 else c)*w[..., None]-alb*w[..., None])
    def lerp(a, v, w): a += (v-a)*w
    for _ in range(46):   # fresh patches
        a, c = rg.uniform(-36, 28), rg.uniform(-140, 138); w_, l_ = rg.choice([1.8, 3.66, 3.66, 7.3]), rg.uniform(3, 18); q = (slice(max(0, int((a-DX0)*px)), max(0, int((a+w_-DX0)*px))), slice(int((c+145.5)*px), int((c+l_+145.5)*px))); d = rg.choice([-.030, -.020, .018]); alb[q] += d; rough[q] += .04*np.sign(-d)
    seam = np.minimum(np.abs(X/3.66-np.round(X/3.66))*3.66, np.abs((Y+rnd(la)*14)/14.6-np.round((Y+rnd(la)*14)/14.6))*14.6); w = np.exp(-(seam/.045)**2)*(.25+.5*n3); mix((.17, .17, .175), w*.55); h -= w*.0022; pl = np.abs(Y/7.3-np.round(Y/7.3))*7.3; h += np.exp(-(pl/.05)**2)*.0016; log('base')
    # ---- tie-down cups with worn rims
    gx, gy = X/1.83-np.round(X/1.83), Y/1.83+.5*(np.round(X/1.83) % 2); gy = gy-np.round(gy); r = np.hypot(gx, gy)*1.83; cup = cov(r-.115); rim = np.exp(-((r-.15)/.030)**2); mix((.36, .35, .33), rim*.45); mix((.085, .078, .072), cup*.9); h -= cup*.012; h += rim*.0025; cs = np.exp(-(r/.42)**2)*ss(.5, .7, n3); mix((.25, .165, .11), cs*.35)
    # ---- expansion joints, hatches, weapon elevators
    for yy in (-96., -20., 60.7): q = np.abs(Y-yy); mix((.30, .30, .30), np.exp(-(q/.16)**4)*.55); mix((.05, .05, .05), cov(np.abs(q-.17)-.02)*.9); lerp(rough, .55, np.exp(-(q/.16)**4)*.6); h += np.exp(-(q/.16)**4)*.004
    HAT = [(14.6, 40., 2.4, 4.2), (9.5, 28., 3.0, 3.0), (17.5, -38.5, 2.6, 4.), (-3.2, 100., 1.6, 1.6), (14., 118., 2.2, 3.2), (16.2, -116., 2., 2.), (-14.8, 118., 1.2, 1.8), (10., -68., 1.4, 1.4)]
    for a, c, w_, l_ in HAT: d = np.maximum(np.abs(X-a)-w_/2, np.abs(Y-c)-l_/2); mix((.05, .05, .05), cov(np.abs(d)-.03)*.9); mix((.60, .46, .08), cov(np.abs(d-.22)-.09)*ss(.32, .5, n3)*.8); mix((.31, .31, .31), cov(d+.05)*.18); h -= cov(np.abs(d)-.03)*.008
    # ---- deck edge: coaming strip, scuppers, rust
    from shapely.geometry import Polygon
    pg = np.array([((yy+145.5)*px, (xx-DX0)*px) for xx, yy in list(deckpoly().exterior.coords)], np.float32); m8 = np.zeros((H_, W_), np.uint8); cv2.fillPoly(m8, [np.round(pg*16).astype(np.int32)], 1, shift=4); ed = np.minimum(cv2.distanceTransform(m8, cv2.DIST_L2, 5)/px, 50.); sp = np.array([((yy+145.5)*px, (xx-DX0)*px) for xx, yy in sdeck()], np.float32); m8[:] = 0; cv2.fillPoly(m8, [np.round(sp*16).astype(np.int32)], 1, shift=4); ed2 = np.minimum(cv2.distanceTransform(m8, cv2.DIST_L2, 5)/px, 50.)
    mix((.33, .335, .34), cov(ed-.22)*.6); mix((.08, .08, .08), cov(np.abs(ed-.24)-.025)*.8); h += cov(ed-.22)*.01; mix((.27, .16, .095), np.exp(-ed/.8)*ss(.48, .7, n2*.5+n3*.5)*.65)
    # ---- catapults: cover plates, slot, grease and steam stains
    for c in CATS:
        a = math.radians(c['h']); u = S((X-c['x'])*math.sin(a)+(Y-c['y'])*math.cos(a)); v = S((X-c['x'])*math.cos(a)-(Y-c['y'])*math.sin(a)); c['u'], c['v'] = u, v; L = c['L']; on = rect(v, u, -.72, .72, -3., L+2.2)
        st = N((.4, 3., 1), 3, 21); mix(np.stack([.300+.10*(st-.5), .290+.10*(st-.5), .275+.09*(st-.5)], -1), on*.92); lerp(metal, .55, on*(.4+.6*st)); lerp(rough, .42, on); q = np.abs(u/1.85-np.round(u/1.85))*1.85; mix((.06, .055, .05), on*cov(q-.018)*.8); h -= on*cov(q-.02)*.004; bt = np.hypot(np.abs(np.abs(v)-.60), (u/.31-np.round(u/.31))*.31); mix((.10, .095, .09), on*cov(bt-.035)*.6); h += on*(cov(bt-.035)*.004+.006)
        for e in (-.74, .74): mix((.07, .065, .06), rect(v, u, e-.03, e+.03, -3., L+2.2)*.8)
        mix((.012, .011, .010), rect(v, u, -.055, .055, -.6, L+.5)); h -= rect(v, u, -.055, .055, -.6, L+.5)*.03; mix((.42, .41, .39), (rect(v, u, -.13, -.06, -.6, L)+rect(v, u, .06, .13, -.6, L))*.55)
        g = np.exp(-(v/1.3)**2)*ss(-6, 0, u)*ss(L+4, L-4, u)*ss(.38, .68, N((.9, .16, 1), 4, 22)); mix((.085, .078, .070), g*.60*(1-on*.4)); lerp(rough, .55, g*.5); g = np.exp(-(v/2.4)**2)*ss(.55, .72, N((.25, .9, 1), 3, 23))*ss(0, 5, u)*ss(L, L-5, u); mix((.44, .42, .39), g*.16)
        ll = np.maximum(rect(v, u, -3.35, -3.15, 2, L-3), rect(v, u, 3.15, 3.35, 2, L-3))*(np.mod(u, 6) < 4.2); c['ln'] = ll; soot = np.exp(-(v/3.6)**2)*ss(-14, -5, u)*ss(3, -3, u); mix((.10, .097, .093), soot*(.35+.4*n2)*.8)
        # blast deflector seat behind the shuttle
        J = np.maximum(np.abs(v)-4.6, np.abs(u+8.1)-2.15); inn = cov(J); mix(np.stack([.36+.12*(st-.5), .34+.10*(st-.5), .32+.08*(st-.5)], -1), inn*.8); lerp(metal, .45, inn*.7); lerp(rough, .5, inn*.8); mix((.03, .03, .03), cov(np.abs(J)-.05)); mix((.05, .05, .05), inn*cov(np.abs(np.abs(v)-1.525)-.03)); h -= cov(np.abs(J)-.05)*.02; mix((.62, .46, .07), cov(np.abs(J-.32)-.13)*(np.mod((u+v)/.9, 1) < .5)*ss(.3, .5, n3)*.85); mix((.21, .13, .085), inn*ss(.5, .72, n3)*.5)
        if c['x'] > 0: mix((.022, .022, .022), inn*.93); lerp(metal, 0., inn); h -= inn*.05
    log('catapults')
    # ---- elevators
    for e in ELEV:
        a0, a1 = min(e['x0'], e['x1']), max(e['x0'], e['x1']); d = np.maximum(np.maximum(a0-X, X-a1), np.maximum(e['y0']-Y, Y-e['y1'])); mix((.02, .02, .02), cov(np.abs(d)-.055)); h -= cov(np.abs(d)-.055)*.02; band = cov(np.abs(d+.42)-.17)+cov(np.abs(d-.34)-.12)*(ed2 > 0); st = np.mod((X+Y)/1.1, 1) < .5; wr = ss(.30, .52, n3*.7+n2*.3); mix(np.where(st[..., None], A3(.60, .45, .07), A3(.42, .07, .05)), np.clip(band, 0, 1)*wr*.85)
        ix = np.clip(d, -9, 0); mix((.24, .235, .23), cov(np.abs(np.mod(X-a0, 4.17)-2.08)*-1+2.06)*cov(d)*.4); rust = np.exp(-np.abs(d)/.7)*ss(.45, .65, n3); mix((.28, .165, .10), rust*.45)
    # ---- markings
    paint_ = np.zeros((H_, W_), F); yel = np.zeros((H_, W_), F); red = np.zeros((H_, W_), F); hw = SW_/2
    paint_ = np.maximum(paint_, np.maximum(rect(s, t, -hw, -hw+.55, 1.5, SL), rect(s, t, hw-.55, hw, 1.5, SL))); paint_ = np.maximum(paint_, rect(s, t, -.32, .32, 3, SL-2)*(np.mod(t-3, 13.) < 8.6)); fl = rect(s, t, 15.35, 15.65, 2, SL-30); red = np.maximum(red, fl*(np.mod(t, 3) < 1.5)); paint_ = np.maximum(paint_, fl*(np.mod(t, 3) >= 1.5))
    bars = rect(s, Y, -hw+.9, hw-.9, -142.2, -138.2)*(np.mod(s+.85, 1.7) < .95); paint_ = np.maximum(paint_, bars); paint_ = np.maximum(paint_, cov(np.abs(Y+142.7)-.22)*cov(-ed+.25))
    for w_ in WIRES: yel = np.maximum(yel, np.maximum(rect(s, t, -hw-1.7, -hw-.5, w_-.35, w_+.35), rect(s, t, hw+.5, hw+1.7, w_-.35, w_+.35)))   # wire stations
    zz = (ed2 > .3)*(s < -hw-.5)*(t > 6)*(t < SL)*(np.mod((s+t)/2.4, 1) < .22)*cov(-ed+.6)*(s > -hw-3.); yel = np.maximum(yel, S(zz))
    for c in CATS: paint_ = np.maximum(paint_, c['ln']); yel = np.maximum(yel, rect(c['v'], c['u'], -.9, -.78, -4, 74)+rect(c['v'], c['u'], .78, .9, -4, 74)); paint_ = np.maximum(paint_, rect(c['v'], c['u'], -2.6, 2.6, -2.9, -2.6))
    num = np.zeros((H_, W_), F)   # reads from ahead of the ship
    for dg, ox in (('4', 3.75), ('7', -2.75)):
        for q in DIG[dg]: p = np.array([(((-(0*vv)+(136.5-vv))+145.5)*px, ((ox-uu)-DX0)*px) for uu, vv in q], np.float32); m8[:] = 0; cv2.fillPoly(m8, [np.round(p*16).astype(np.int32)], 255, cv2.LINE_AA, shift=4); num = np.maximum(num, m8/F(255))
    paint_ = np.maximum(paint_, num)
    sl = rect(X, Y, 19.55, 19.75, -14, 28)+rect(X, Y, 10.2, 10.35, 60, 112); red = np.maximum(red, np.clip(sl, 0, 1)); 
    for px_, py_, th in ((-20, 86, .5), (13, -40, 0), (12.5, 31, 0)): q = np.hypot(X-px_, Y-py_)-1.1; yel = np.maximum(yel, cov(np.abs(q)-.09))
    # ---- rubber: hundreds of single streaks laid over the landing area, faint taxi arcs elsewhere
    rub = np.zeros((H_, W_), F); P2 = lambda q: np.round(np.stack([(q[:, 1]+145.5)*px, (q[:, 0]-DX0)*px], 1)*16).astype(np.int32)
    for bt in range(26):
        m8[:] = 0
        for _ in range(9):
            tr = rg.choice([1.25, 1.35, 1.95, 2.2]); c0 = rg.normal(0, 1.9); t0 = rg.normal(50, 13) if rg.random() < .8 else rg.uniform(15, 140); L = rg.gamma(3., 9.)+6; an = rg.normal(0, .012); 
            for sd in (-1, 1, 0):
                if sd == 0 and rg.random() < .5: continue
                tt = np.linspace(t0+(rg.uniform(2, 6) if sd == 0 else rg.normal(0, .5)), t0+L*(1 if sd else .6), 8); ss_ = c0+sd*tr+an*(tt-t0)+np.cumsum(rg.normal(0, .012, 8)); q = S0+SD*tt[:, None]+SR*ss_[:, None]; cv2.polylines(m8, [P2(q)], False, int(rg.uniform(60, 220)), max(2, int(rg.uniform(.10, .32)*px)), cv2.LINE_AA, 4)
        rub = 1-(1-rub)*(1-cv2.GaussianBlur(m8, (0, 0), 1.4)/F(255)*.17)
    broad = np.exp(-(s/4.6)**2)*ss(26, 52, t)*ss(185, 95, t); tx = N((2.2, .11, 1), 4, 31); q0 = N((1.2, .05, 1), 3, 32); rub = np.clip(rub*(.55+.9*tx)+broad*(.16+.42*ss(.35, .7, tx*.6+q0*.4)), 0, .88); log('rubber')
    tax = np.zeros((H_, W_), F)
    for bt in range(8):
        m8[:] = 0
        for _ in range(8):
            a = V3(rg.uniform(-28, -6), rg.uniform(-60, 45), 0)[:2]; k_ = rg.integers(0, 4); b_ = [(CATS[0]['x'], 62.), (CATS[1]['x'], 62.), (rg.uniform(11, 17), rg.uniform(-100, 10)), (24.5, 46.)][k_]; c_ = np.array([(a[0]+b_[0])/2+rg.uniform(-8, 8), a[1]*.35+b_[1]*.65]); u_ = np.linspace(0, 1, 30)[:, None]; q = a*(1-u_)**2+2*c_*u_*(1-u_)+np.array(b_)*u_**2; d = np.gradient(q, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; nn = np.stack([-d[:, 1], d[:, 0]], 1)
            for o in (-1.6, 1.6, 0): cv2.polylines(m8, [P2(q+nn*o)], False, 130, 6, cv2.LINE_AA, 4)
        tax = np.maximum(tax, cv2.GaussianBlur(m8, (0, 0), 1.6)/F(255))
    tax *= .5*ss(.35, .65, n2)
    # paint over, worn away by traffic
    wear = np.clip(ss(.22, .50, n3*.55+n2*.25+fi*.20)*(1-.45*rub)-.25*(gr > .80), 0, 1)
    for m, c in ((paint_, (.72, .715, .69)), (yel, (.64, .47, .08)), (red, (.45, .085, .06))): k = np.clip(m, 0, 1)*wear; mix(np.stack([S(c[i]*(.90+.18*(n2-.5)+.12*(gr-.5)))*1. for i in range(3)], -1), k*.93); lerp(rough, .66, k*.6); h += k*.0008; h -= k*.0010*(gr-.5)
    mix((.105, .102, .10), rub*.92); lerp(rough, .74, rub); mix((.12, .118, .115), tax); h *= 1-.45*rub
    # scars of the wires and hooks
    scr = np.zeros((H_, W_), F); m8[:] = 0
    for w_ in WIRES:
        for _ in range(22): a, l_ = rg.normal(0, 4), rg.uniform(4, 13); f = rg.uniform(.5, 16); th = np.linspace(-1, 1, 12); q = S0+SD*(w_+f*(1-np.abs(th)**1.5))[:, None]+SR*(a*.2+th*l_)[:, None]; cv2.polylines(m8, [P2(q)], False, int(rg.uniform(40, 150)), 1, cv2.LINE_AA, 4)
        d = np.abs(t-w_); mix((.33, .325, .32), np.exp(-(d/.35)**2)*(np.abs(s) < 15.4)*ss(.35, .6, n3)*.45)
    for _ in range(260): a, t0, l_ = rg.normal(0, 1.6), rg.uniform(40, 100), rg.uniform(1, 9); cv2.polylines(m8, [P2(S0+SD*np.array([t0, t0+l_])[:, None]+SR*np.array([a, a+rg.normal(0, .1)])[:, None])], False, int(rg.uniform(60, 210)), 1, cv2.LINE_AA, 4)
    scr = m8/F(255); mix((.46, .455, .44), scr*.6); lerp(metal, .7, scr*.5); lerp(rough, .4, scr*.5); h -= scr*.001
    # ---- drips, spills, rust blooms, salt
    m8[:] = 0; B = [(x_, y_) for _, _, x_, y_, _ in PARK]
    for _ in range(620):
        c = B[rg.integers(len(B))] if rg.random() < .6 else (rg.uniform(8, 21), rg.uniform(-120, 110)); a, b_ = rg.normal(c[0], 2.6), rg.normal(c[1], 3.6)
        for _ in range(int(rg.integers(1, 7))): r_ = rg.exponential(.075)+.03; cv2.ellipse(m8, (int((b_+rg.normal(0, .5)+145.5)*px*16), int((a+rg.normal(0, .5)-DX0)*px*16)), (int(r_*px*16*rg.uniform(1, 2.4)), int(r_*px*16)), rg.uniform(0, 180), 0, 360, int(rg.uniform(60, 220)), -1, cv2.LINE_AA, 4)
    oil = cv2.GaussianBlur(m8, (0, 0), 2.2)/F(255)*(.4+.8*n3); mix((.075, .070, .064), np.clip(oil, 0, 1)*.5); lerp(rough, .48, np.clip(oil, 0, 1)*.7)
    ru = ss(.66, .80, N(.55, 5, 41)*.75+fi*.12+.13*n1); mix((.30, .175, .105), ru*.42*(1-rub)); mix((.40, .395, .385), ss(.62, .82, N((.30, .12, 1), 5, 42))*.13); mix((.15, .15, .15), ss(.58, .80, N((.10, .28, 1), 5, 43))*.32); log('stains')
    ao_ = np.concatenate([cv2.resize(np.load(f'{WK}/ao_deck{i}.npy').astype(F), (4096, 2048), interpolation=cv2.INTER_LINEAR)[:, sl_] for i, sl_ in ((0, slice(0, 4082)), (1, slice(14, 4096)))], 1); ao_ = cv2.resize(ao_, (W_, H_)) if ao_.shape[1] != W_ else ao_
    ao_[m8 < 0] = 1; alb *= (1-.42*(1-ao_))[..., None]
    dx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=3)/8*px; dy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=3)/8*px; nn = np.stack([-dx, -dy, np.ones_like(dx)], -1); nn /= np.linalg.norm(nn, axis=2, keepdims=True); orm = np.stack([ao_, np.clip(rough, .05, 1), np.clip(metal, 0, 1)], -1)
    for i, a in ((0, 0), (1, int(145*px))):
        q = (slice(None), slice(a, a+4096)); f = lambda im: im[q] if im[q].shape[1] == 4096 else np.pad(im[q], ((0, 0), (0, 4096-im[q].shape[1]), (0, 0)), mode='edge'); nm = 'deckaft' if i == 0 else 'deckfore'; save_png(f'{WK}/{nm}_col.png', f(alb)); save_png(f'{WK}/{nm}_nrm.png', f(nn)*.5+.5); save_png(f'{WK}/{nm}_orm.png', f(orm))
    log('deck done', W_)
def maps(g):
    """rasterised attributes of an atlas group"""
    D = pickle.load(open(WK+'/geo.pkl', 'rb'))
    if g == 'hull': V_, U_, N_, P_ = D['hull']; ch = dict(part=P_, unit=P_*0)
    else:
        q = [(u, D[g][u]) for u in GROUP[g]]; m = [s[5] < 0 for _, s in q]; V_, U_, N_, P_, G_ = [np.concatenate([s[i][k] for (_, s), k in zip(q, m)]) for i in range(5)]; ch = dict(part=P_, unit=np.concatenate([np.full(k.sum(), i, np.int16) for i, k in enumerate(m)]))
    r = raster(V_, U_, N_, {k: v.astype(np.int16) for k, v in ch.items()}, ATL); a = cv2.resize(np.load(f'{WK}/ao_{g}.npy').astype(F), (ATL, ATL), interpolation=cv2.INTER_LINEAR)
    p = Paint(dict(pos=r['pos'], nrm=r['nrm'], ao=a[..., None], part=r['part'][..., None], color=np.full((ATL, ATL, 1), .5, F).repeat(3, 2)), ATL); p.unit = r['unit'][r['q']]; p.q = r['q']; log('maps', g, 'texel %.4f m' % p.px, 'fill %.2f' % r['q'].mean()); return p
def smear(p, src, down, decay):
    """rust and dirt run down the texture rows; down=-1: down is towards lower rows"""
    im = p.image(src)[..., 0]; q = p.q; out = np.zeros_like(im); acc = np.zeros(ATL, F); rg = np.random.default_rng(3); dc = decay*(.985+.03*cv2.GaussianBlur(rg.random((1, ATL), F), (0, 0), 1.2)[0])
    for r in (range(ATL-1, -1, -1) if down < 0 else range(ATL)): acc = np.maximum(im[r], acc*np.minimum(dc, .9985))*q[r]; out[r] = acc
    return cv2.GaussianBlur(out, (0, 0), .8)[q]
GRY = (.478, .512, .522)
def finish(p, nm, strength=1., ao_in=.42, orm_half=True, size=None):
    """write col/nrm/orm; ORM at half resolution"""
    alb = np.clip(p.alb*(1-ao_in*(1-p.ao))[:, None], 0, 1); n = p.normal(strength); z = size or ATL
    for k, f, sz in (('col', alb, z), ('nrm', n*.5+.5, z), ('orm', np.stack([p.ao, np.clip(p.rough, .04, 1), np.clip(p.metal, 0, 1)], -1), z//2 if orm_half else z)):
        im = p.fill(p.image(f)); strip(nm, k, im) if nm in ('tower', 'air') else 0; save_png(f'{WK}/{nm}_{k}.png', im, None if sz == ATL else (sz, sz))
    log('painted', nm)
def hull():
    pt(); p = maps('hull'); P = p.P; x, y, z = P[:, 0], P[:, 1], P[:, 2]; tg = p.part; sd = np.sign(x); y0_ = y; y = np.where(np.abs(p.N[:, 1]) > .8, x+300, y); Q = np.stack([x*0+sd*40, y, z], 1).astype(F); wall = np.isin(tg, (1, 3, 5)); side = tg == 1
    n1 = fbm(Q, .05, 4, 1); n2 = fbm(Q, .3, 4, 2); n3 = fbm(Q, 1.5, 4, 3); fi = noise(Q, 9., 4)*.6+noise(Q, 17., 5)*.4; st = fbm(np.stack([y, z*.05, sd*9], 1).astype(F), 1.6, 4, 6)
    alb = p.alb; alb[:] = A3(*GRY)*(1+.13*(n1-.5)+.10*(n2-.5)+.05*(fi-.5))[:, None]; p.rough[:] = .60+.12*(n2-.5)
    # shell plating: strakes and staggered butts, welds, panels pushed in between the frames
    so = np.where(tg == 4, np.abs(x), z); zs = np.floor(so/2.3); dz = np.abs(so/2.3-np.round(so/2.3))*2.3; of = rnd(zs+sd*3)*9.; yb = np.floor((y+of)/9.); db = np.abs((y+of)/9.-np.round((y+of)/9.))*9.; seam = np.minimum(dz, db); w = np.exp(-(seam/.035)**2); t = rnd(yb*7+zs*31+sd*5)-.5
    alb *= (1+.055*t)[:, None]; p.mix((.36, .385, .39), w*.55); p.h += w*.004; fr = np.abs(np.mod(y/1.22, 1)-.5)*2; lo = np.abs(np.mod(so/1.15, 1)-.5)*2; dent = (1-fr**2)*(1-lo**2); p.h -= dent*(.006+.014*n2)*(tg != 6)
    oy = np.argsort(y0_); ysr = y0_[oy]; near = lambda a, b: oy[np.searchsorted(ysr, a):np.searchsorted(ysr, b)]   # texels between two stations
    # touched-up patches of newer paint with straight edges, scrubbed areas
    r_ = np.random.default_rng(12)
    for _ in range(90):
        yy, zz, a, b, s_ = r_.uniform(-138, 135), r_.uniform(1.5, 16), r_.uniform(.8, 7), r_.uniform(.5, 2.4), r_.choice([-1, 1]); q = near(yy-a, yy+a); q = q[wall[q] & (np.abs(z[q]-zz) < b) & (sd[q] == s_)]; alb[q] *= r_.choice([.90, .94, 1.05, 1.08]); p.rough[q] += r_.uniform(-.08, .08)
    # closed roller doors, vents, side scuttles
    def rectf(s_, y0, y1, z0, z1, k=(1,)): return np.maximum(np.maximum(y0-y, y-y1), np.maximum(z0-z, z-z1))+99*(sd != s_)+99*(~np.isin(tg, k)); 
    DO = [(1, -118, -108), (1, -92, -78), (1, -34, -22), (1, 4, 18), (1, 64, 74), (-1, -132, -126), (-1, -60, -48), (-1, -34, -22), (-1, 62, 74), (-1, 80, 88)]
    for s_, a, b in DO:
        d = rectf(s_, a, b, 7.0, 12.3); inn = d < 0; rib = np.sin(z*2*math.pi/.24); alb[inn] = alb[inn]*(.90+.05*rib[inn])[:, None]; p.h[inn] += .010*rib[inn]-.05; f = np.exp(-((d-.12)/.10)**2); p.h += f*.05; p.mix((.42, .45, .46), f*.4); e = np.exp(-(d/.05)**2); p.mix((.10, .10, .10), e*.75)
    for s_ in (-1, 1):
        for yy in np.arange(-130, 120, 5.6):
            for zz in (4.7, 9.6):
                if r_.random() < .42 or any(q == s_ and a-1 < yy < b+1 for q, a, b in DO): continue
                i_ = near(yy-.5, yy+.5); i_ = i_[(sd[i_] == s_) & (tg[i_] == 1)]; rr = np.hypot(y[i_]-yy, z[i_]-zz); e = np.exp(-((rr-.27)/.05)**2); alb[i_] += (A3(.33, .35, .355)-alb[i_])*e[:, None]*.8; p.h[i_] += e*.02; k = i_[rr < .21]; alb[k] = (.03, .04, .045); p.rough[k] = .12; p.h[k] -= .03
        for yy, zz in ((-70, 9.4), (-12, 10.2), (30, 9.4), (58, 10.), (96, 9.)):
            i_ = near(yy-1.3, yy+1.3); i_ = i_[(sd[i_] == s_) & (tg[i_] == 1)]; d = np.maximum(np.abs(y[i_]-yy)-1.1, np.abs(z[i_]-zz)-.7); k = i_[d < 0]; sl = np.mod(z[k]/.16, 1); alb[k] = alb[k]*(.25+.55*sl)[:, None]; p.h[k] += .03*sl-.04; e = np.exp(-((d-.05)/.05)**2)*.6; alb[i_] += (A3(.30, .32, .33)-alb[i_])*e[:, None]
    # gallery deck row: doors, dark openings and lockers behind the catwalk railing
    g = tg == 3; c = np.floor(y/2.7); dy = (y/2.7-c-.5)*2.7; q = rnd(c+sd*11); dr = np.maximum(np.abs(dy)-.42, np.abs(z-14.75+.0)-.0-.95+.0); hole = g & (q > .62) & (dr < 0) & (z > 13.6) & (z < 15.6); p.mix((.36, .385, .39), g*(q > .4)*np.exp(-(dr/.05)**2)*.8); alb[hole] = alb[hole]*.92; p.h[hole] += .02; op = g & (q < .12) & (np.abs(dy) < .8) & (np.abs(z-14.4) < .55); alb[op] = (.045, .047, .05); p.rough[op] = .9; p.h -= op*.05
    vb = g & (np.abs(np.mod(y/1.35, 1)-.5) < .035); alb[vb] *= .93; p.h[vb] += .03; lip = g & (z > 16.25); alb[lip] = alb[lip]*.96; p.mix((.20, .20, .205), g*np.exp(-((z-16.22)/.05)**2)*.7)
    sf = tg == 4; bm = np.exp(-(np.minimum(np.abs(np.mod(y/2.44, 1)-.5)*2.44, np.abs(np.mod(np.abs(x)/3.2, 1)-.5)*3.2)/.13)**2); p.mix((.42, .45, .455), sf*bm*.4); p.h += sf*bm*.06; alb[sf] *= .93
    # water line: antifouling, boot topping, scum and salt
    wz = z+.12*(n2-.5)+.03*(fi-.5); und = tg == 1; p.mix(A3(.27, .085, .065)*(.75+.5*n2)[:, None], und*ss(-.55, -.62, z)); p.mix((.055, .057, .06), und*ss(-.62, -.55, z)*ss(1.02, .97, z)); p.mix((.12, .15, .075), und*ss(-.1, .15, wz)*ss(.75, .25, wz)*ss(.35, .65, n3)*.65); p.mix((.40, .41, .39), und*ss(.5, .8, wz)*ss(1.7, .85, wz)*ss(.45, .75, st*.6+n3*.4)*.42)
    # sources of the rust streaks: scuppers, seams, damaged spots, hawse pipes, everything below the deck edge
    src = np.zeros(len(x), F); up = side | (tg == 3); r2 = np.random.default_rng(5)
    for s_ in (-1, 1):
        for yy in np.concatenate([np.arange(-138, 138, 5.1)+r2.uniform(-2, 2, 55), r2.uniform(-138, 138, 90)]):
            zz = r2.choice([13., 10.6, 8.6, 6.3, 4.1, 15.9]); a = r2.uniform(.25, 1.); i_ = near(yy-.4, yy+.4); i_ = i_[up[i_] & (sd[i_] == s_)]; ro = np.hypot(y[i_]-yy, z[i_]-zz); src[i_] = np.maximum(src[i_], a*np.clip(1.25-ro/.3, 0, 1)*(ro < .34)); k2 = i_[ro < .13]; alb[k2] = (.05, .045, .04); p.h[k2] -= .03
        for zz in (15.9,): src = np.maximum(src, (up & (sd == s_) & (np.abs(z-zz) < .09))*ss(.52, .75, st)*.55)
    k = up & (np.abs(y-122) < 1.2) & (np.abs(z-8.6) < .4); src[k] = np.maximum(src[k], .9*n3[k]+.2); src = np.maximum(src, up*w*ss(.60, .74, n3*.6+n2*.4)*.6); src = np.maximum(src, (sf & (np.abs(z-13.2) < .25))*ss(.5, .7, st)*.5)
    run = np.where(tg == 1, smear(p, src*(tg == 1), -1, .9925), smear(p, src*(tg != 1), 1, .990)); run = np.clip(run, 0, 1); lp = ss(.30, .62, fi*.35+st*.65); a = run*(.35+.8*lp)*(z > 1.0); p.mix((.295, .165, .095), np.clip(a*.72, 0, .85)); p.mix((.40, .235, .13), np.clip((run-.55)*1.5, 0, 1)*lp*(z > 1.0)*.6); p.rough += (.88-p.rough)*np.clip(a, 0, 1)*.7
    p.mix((.235, .245, .245), up*np.clip(ss(.50, .74, st)*ss(.25, .6, n2)*(.30+.25*ss(5, 1, z)), 0, .55)); p.mix((.62, .645, .645), up*ss(.60, .80, 1-st)*ss(.4, .7, n2)*.22*(z > 1.2))
    ch = up*ss(.70, .80, fi*.45+n3*.35+.22*w+.1*n2); p.mix((.26, .14, .085), ch*.8); p.h -= ch*.003; bl = ss(.66, .80, n3*.55+n2*.45)*(tg != 6); p.mix((.36, .24, .165), bl*.45)
    # rounded-down ramp lip: deck coating with a white band and black target strips
    rd = tg == 5; p.mix(A3(.225, .228, .235)*(1+.25*(n3-.5)+.15*(fi-.5))[:, None], rd*1.); p.rough[rd] = .82; p.mix((.68, .675, .65), rd*(np.abs(z-16.55) < .20)*ss(.28, .5, n3)*.9); p.mix((.45, .085, .06), rd*(np.abs(z-15.95) < .28)*(np.mod(x/2.2, 1) < .5)*ss(.28, .5, n3)*.85); p.mix((.30, .175, .11), rd*ss(.60, .74, n3)*.5)
    # draught marks
    for s_ in (-1, 1):
        for yy in (124.0, -126.):
            for i, f in enumerate(range(26, 44, 2)):
                zz = -.2+i*.61+1.2
                if zz > 6: continue
                p.decal(text(str(f), (.75, .76, .75), 96), (s_*12, yy, zz), (0, s_, 0), (0, 0, 1), (.62, .34), side & (sd == s_), .9)
    # inside of the hangar and the fantail
    k = tg == 6; fl, cl_ = k & (p.N[:, 2] > .7), k & (p.N[:, 2] < -.7); wl = k & ~fl & ~cl_; ho = np.where(np.abs(p.N[:, 0]) > .5, y, x); alb[wl] = (A3(.50, .52, .48)*(1+.2*(n2-.5))[:, None])[wl]; low = wl & (z < 8.1); alb[low] = (A3(.23, .33, .29)*(1+.2*(n3-.5))[:, None])[low]; ri = np.exp(-((np.mod(ho/1.6, 1)-.5)*1.6/.10)**2); p.mix((.40, .42, .40), wl*ri*.6); p.h += wl*ri*.12; pi_ = np.zeros(len(x), F)
    for zz, c_ in ((11.6, (.55, .12, .08)), (11.2, (.30, .32, .33)), (10.9, (.55, .50, .20))): q = np.exp(-((z-zz)/.09)**2); p.mix(c_, wl*q*.9); p.h += wl*q*.08
    bx = wl & (rnd(np.floor(ho/1.9)+sd*7) > .55) & (np.abs(np.mod(ho/1.9, 1)-.5) < .36) & (z > 6.6) & (z < 7.2+1.5*rnd(np.floor(ho/1.9)*3+1)); alb[bx] = (A3(.32, .35, .36)*(.6+.8*rnd(np.floor(ho/1.9)*5))[:, None])[bx]; p.h[bx] += .1
    alb[fl] = (A3(.20, .20, .205)*(1+.4*(n3-.5))[:, None])[fl]; p.rough[fl] = .5+.3*n2[fl]; p.mix((.60, .46, .08), fl*(np.abs(np.abs(x)-8.5) < .07)*.7); alb[cl_] = (A3(.30, .31, .30)*(1+.2*(n2-.5))[:, None])[cl_]; gb = np.exp(-(np.minimum(np.abs(np.mod(y/2.44, 1)-.5)*2.44, np.abs(np.mod(x/3., 1)-.5)*3.)/.15)**2); p.mix((.42, .43, .42), cl_*gb*.8); p.h += cl_*gb*.12; p.mix((.10, .09, .08), k*ss(.55, .75, n2*.6+n3*.4)*.35)
    finish(p, 'hull')
SWC = dict(s_grey=(.47, .50, .51), s_dark=(.12, .12, .125), s_white=(.74, .745, .73), s_yellow=(.66, .46, .06), s_red=(.45, .08, .06), s_black=(.05, .05, .05), s_metal=(.40, .39, .37), s_cable=(.16, .15, .14), s_net=(.23, .22, .19), s_blue=(.125, .16, .24), s_gull=(.60, .61, .60), s_green=(.16, .28, .17))
def strip(nm, k, im):
    """fills the trim strip: swatches for thin bars and the catwalk grating"""
    rc = strip_rects(); im[:STRIP-2] = dict(col=(.45, .48, .49), nrm=(.5, .5, 1), orm=(1, .6, 0))[k]; g = np.random.default_rng(9)
    for n in SW:
        x, y, w, h = rc[n]; a = cv2.GaussianBlur(g.random((h, w), F), (0, 0), 1.3); b = cv2.GaussianBlur(g.random((h, w), F), (0, 0), 7); a = (a-.5)*2.2; b = (b-.5)*9; q = (slice(y-4, y+h+4), slice(x-4, x+w+4)); pad = lambda c: np.pad(c, ((4, 4), (4, 4), (0, 0)), mode='edge')
        if k == 'col': c = A3(*SWC[n])*(1+.10*a+.09*b)[..., None]; ru = ss(.55, .95, b*.6+a*.35+.25)[..., None]*(.0 if n in ('s_net', 's_cable', 's_black') else .55); im[q] = pad(c*(1-ru)+A3(.27, .15, .09)*ru)
        elif k == 'orm': me = dict(s_metal=.75, s_cable=.55).get(n, 0.); im[q] = pad(np.stack([np.ones((h, w), F), np.full((h, w), .42 if me else .62, F)+.06*a, np.full((h, w), me, F)], -1))
    x, y, w, h = rc['grate']; X, Y = np.meshgrid(np.arange(w), np.arange(h)); bar = ((Y % 8) < 3) | ((X % 21) < 3); edge = (Y < 5) | (Y > h-6) | ((X % 128) < 5); n = cv2.GaussianBlur(g.random((h, w), F), (0, 0), 5); n = (n-.5)*7
    if k == 'col': c = np.where((bar | edge)[..., None], A3(.36, .375, .38)*(1+.16*n)[..., None], A3(.085, .09, .095)); r = ss(.35, .9, n)[..., None]*.5*bar[..., None]; im[y:y+h, x:x+w] = c*(1-r)+A3(.26, .15, .09)*r
    elif k == 'orm': im[y:y+h, x:x+w] = np.stack([np.where(bar | edge, 1, .45), np.full((h, w), .68, F), np.zeros((h, w), F)], -1)
def weathered(p, scale=1., dirt=.5, rust=.5):
    """shared ageing: chips on edges, dirt in corners, streaks; returns noises"""
    P = (p.P+p.unit[:, None]*A3(13.7, 5.1, 3.3)).astype(F)/scale; n = fbm(P, .55, 4, 5); m = fbm(P, 2.6, 4, 6); fi = noise(P, 22, 3)*.6+noise(P, 47, 4)*.4; st = fbm((P*A3(1, 1, .055)).astype(F), 4.6, 4, 7); return n, m, fi, st
def tower():
    pt(); p = maps('tower'); P = p.P; x, y, z = P[:, 0], P[:, 1], P[:, 2]; k = p.part; N = p.N; nm = GROUP['tower']; un = lambda n: p.unit == nm.index(n); n, m, fi, st = weathered(p); alb = p.alb; vert = np.abs(N[:, 2]) < .6; isl = un('island')
    C = dict(GREY=(GRY, .56, 0), DECK=((.235, .245, .255), .85, 0), DARK=((.07, .07, .072), .7, 0), WHITE=((.70, .705, .69), .5, 0), METAL=((.36, .355, .35), .4, .75), WIN=((.028, .040, .046), .055, 0), YELLOW=((.62, .44, .06), .5, 0), RED=((.42, .075, .06), .5, 0), RUBBER=((.05, .05, .05), .9, 0), CANVAS=((.30, .31, .24), .95, 0), SOOT=((.055, .054, .053), .85, 0), RADAR=((.40, .425, .43), .6, 0), ENGINE=((.1, .1, .1), .6, .3))
    for c, (col, r, me) in C.items(): q = k == globals()[c]; alb[q] = (A3(*col)*(1+.12*(n-.5)+.07*(m-.5)+.04*(fi-.5))[:, None])[q]; p.rough[q] = (r+.10*(m-.5)*(c != 'WIN'))[q]; p.metal[q] = me
    q = (k == GREY) & (N[:, 2] > .75); alb[q] *= .82; g = (k == GREY)
    # welded plates of the deck houses
    ax = np.argmax(np.abs(N), 1); a = np.where(ax == 0, y, x); lv = np.floor((z-17)/2.75); of = rnd(lv+ax)*2.4; big = (isl | un('edge') | un('crane')) & g & vert; da = np.abs((a+of)/2.4-np.round((a+of)/2.4))*2.4; dz = np.abs((z-17)/2.75-np.round((z-17)/2.75))*2.75; w = np.exp(-(np.minimum(da, dz)/.020)**2)*big; t = rnd(np.floor((a+of)/2.4)*7+lv*31+ax*3)-.5; alb[big] *= (1+.05*t)[big][:, None]; p.h += w*.004; p.mix((.36, .385, .39), w*.4)
    f1 = np.abs(np.mod((a+of)/.8, 1)-.5)*2; f2 = np.abs(np.mod((z-17)/.92, 1)-.5)*2; p.h -= big*(1-f1**2)*(1-f2**2)*(.003+.005*n)
    # markings: hull number, warnings, bridge name boards
    white = (.76, .765, .75)
    def lbl(t_, c, u, sz, mask, col=white, w_=.92): im = text(t_, col, 220); p.decal(im, c, u, (0, 0, 1), (sz*im.shape[1]/im.shape[0], sz), mask, w_*(1-.55*ss(.62, .74, m*.5+fi*.5)), .5)
    for s_ in (-1, 1):
        mk = isl & (N[:, 0]*s_ > .6) & (z > 26.5) & (y < 2.5) & (np.abs(x-25.1) > 1.2); im = text('47', (.06, .06, .06), 220)
        for o, c in (((.16, -.16), (.05, .05, .055)), ((0, 0), white)): lbl('47', (25, -4.05+o[0]*s_, 30.1+o[1]), (0, s_, 0), 4.6, mk, c)
    pw = isl & (N[:, 0] < -.7) & (x < 20.75) & (z < 20.1); lbl('BEWARE OF JET BLAST  PROPELLERS AND ROTORS', (20.6, 6.5, 19.55), (0, -1, 0), .62, pw, (.74, .60, .12)); lbl('NO SMOKING WITHIN 50 FEET', (20.6, 20.4, 18.75), (0, -1, 0), .40, pw, (.60, .10, .08)); lbl('NO SMOKING WITHIN 50 FEET', (20.6, -8.5, 18.75), (0, -1, 0), .40, pw, (.60, .10, .08))
    fo = isl & (np.abs(z-17.35) < .35) & vert & g & (z < 17.7); p.mix((.10, .10, .105), fo*.85)
    hz = isl & vert & g & (z > 17.7) & (z < 17.9) & (x < 20.75); p.mix((.62, .46, .07), hz*.8)
    # stack soot
    so = isl*ss(29.5, 35.5, z)*(x > 22.4)*(y < 4)*(y > -11)*ss(.25, .6, n); p.mix((.07, .068, .066), so*.55*g); a2 = isl*(np.hypot(x-24.6, y-5.6) < 2.6)*ss(33, 46, z); p.mix((.10, .098, .095), a2*.55*g)
    # radar reflectors: perforated sheet
    r_ = k == RADAR; u_ = np.where(np.abs(N[:, 1]) > .6, x, x+y); hole = r_ & (np.abs(np.mod(u_/.14, 1)-.5) < .33) & (np.abs(np.mod(z/.14, 1)-.5) < .33); alb[hole] *= .22; p.h[hole] -= .01
    # blast deflector plates
    j = un('jbd') & (k == DECK); alb[j] = (A3(.36, .335, .315)*(1+.25*(n-.5)+.2*(m-.5))[:, None])[j]; p.metal[j] = .4; p.rough[j] = .55; p.mix((.10, .095, .09), j*ss(.40, .70, n)*.65); jl = j & ((np.abs(np.mod(x/.5+.5, 1)-.5) < .02) | (np.abs(np.mod(y/.5, 1)-.5) < .02)); p.mix((.12, .11, .10), jl*.6); p.mix((.60, .44, .07), j*(y < -3.95)*.8); p.mix((.27, .16, .10), j*ss(.55, .72, m)*.5)
    # elevator platforms, padeyes of the dark tops; optical landing aid
    l = un('lens'); alb[l & g] = (.09, .13, .10); c5 = l & (k == WIN); i5 = np.floor((z+.90)/.36); alb[c5] = (.30, .33, .30); p.rough[c5] = .18; q = c5 & (i5 == 2); alb[q] = (.95, .55, .08); q = l & g & (y < -.02) & (np.abs(z) < .16); alb[q] = (.10, .42, .20); q = l & g & (np.abs(np.abs(x)-.62) < .13) & (y < -.03) & (np.mod((z+.8)/.32, 1) < .7); alb[q] = (.45, .06, .04)
    gun = (un('gun5') | un('gun3')); q = gun & g & vert; da = np.abs(np.mod(z/.9, 1)-.5)*.9; p.mix((.33, .355, .36), q*np.exp(-(da/.012)**2)*.5); q = gun & (k == METAL); alb[q] = (.20, .205, .21); p.mix((.05, .05, .05), gun*(k == METAL)*(y > 6.7)*.6)
    # ageing
    solid = np.isin(k, (GREY, WHITE, YELLOW, RED, DECK)); rm = p.rim(max(.05, p.px*3)); e = solid*ss(.80, 1.05, rm*.70+.50*ss(.4, .75, m)+.10*(fi-.5)); p.mix((.31, .19, .125), e*.55); p.rough += (.8-p.rough)*e*.5
    rs = solid*vert*ss(.585, .73, st)*ss(.34, .62, n); p.mix((.315, .185, .115), rs*.50); p.mix((.24, .245, .245), solid*vert*ss(.52, .72, 1-st)*ss(.3, .6, m)*.28); p.mix((.60, .625, .625), solid*vert*ss(.60, .78, st)*ss(.66, .42, n)*.18)
    d = np.clip((1-p.ao)*ss(.15, .6, m)*.75, 0, .7)*np.isin(k, (GREY, WHITE, DECK, METAL, YELLOW)); p.mix((.17, .165, .155), d*.6); q = (k == DECK) & ~un('jbd'); p.mix((.31, .30, .29), q*ss(.5, .7, m)*.35); p.mix((.28, .17, .11), q*ss(.62, .74, m*.6+fi*.4)*.5); p.h += (k == DECK)*.0025*(fi-.5)
    bl = solid*ss(.70, .80, m*.6+fi*.4)*ss(.45, .6, n); p.mix((.30, .175, .11), bl*.6)
    ud = un('edge') & (z < -1.5); alb[ud & (k != METAL)] = (.25, .08, .06); q = ud & (k == METAL); alb[q] = (.42, .30, .14)
    finish(p, 'tower')
def air():
    pt(); p = maps('air'); P = p.P; x, y, z = P[:, 0], P[:, 1], P[:, 2]; k = p.part; N = p.N; nm = GROUP['air']; un = lambda n_: p.unit == nm.index(n_); n, m, fi, st = weathered(p, .5); alb = p.alb; ax = np.abs(x)
    C = dict(BLUE=((.105, .140, .215), .36, 0), GULL=((.585, .60, .595), .42, 0), WHITE=((.74, .745, .735), .42, 0), DARK=((.06, .06, .062), .7, 0), METAL=((.42, .42, .41), .36, .8), WIN=((.025, .032, .036), .05, 0), CAN=((.022, .030, .034), .05, 0), YELLOW=((.66, .46, .05), .48, 0), RED=((.46, .06, .045), .42, 0), RUBBER=((.055, .055, .054), .92, 0), CANVAS=((.20, .20, .16), .95, 0), SOOT=((.05, .048, .046), .8, .2), ENGINE=((.12, .12, .125), .5, .5), PROP=((.055, .056, .058), .5, 0), ZINC=((.42, .44, .20), .7, 0), ORDN=((.22, .235, .155), .7, 0))
    for c, (col, r, me) in C.items(): q = k == globals()[c]; alb[q] = (A3(*col)*(1+.10*(n-.5)+.06*(m-.5)+.03*(fi-.5))[:, None])[q]; p.rough[q] = (r+.10*(m-.5)*(c not in ('WIN', 'CAN')))[q]; p.metal[q] = me
    line = lambda d, w=.006: np.exp(-(d/w)**2)
    def lbl(t_, c, u, v, sz, mask, col=(.76, .765, .75), sq=1.): im = text(t_, col, 200); p.decal(im, c, u, v, (sz*sq*im.shape[1]/im.shape[0], sz), mask, .95*(1-.5*ss(.62, .75, m*.5+fi*.5)), .45)
    def roundel(c, u, v, r, mask, dark=(.08, .10, .16)):
        yy, xx = np.mgrid[-1:1:256j, -1:1:256j]; rr = np.hypot(xx, yy); a = np.clip((.98-rr)*64, 0, 1); c_ = np.where((rr < .80)[..., None], np.where((rr < .42)[..., None], A3(.72, .55, .12), A3(*dark)), A3(.76, .765, .75)); p.decal(np.dstack([c_, a]).astype(F), c, u, v, (2*r, 2*r), mask, .95, .42)
    for t_, body in (('ad', BLUE), ('jet', GULL)):
        u = un(t_); b = u & np.isin(k, (body,)); f = AIR[t_]['fold']; wing_ = b & (np.abs(N[:, 2]) > .55) & (ax > (.72 if t_ == 'ad' else 1.0)) & (y > -3.6 if t_ == 'ad' else y > -3.4); fus = b & (ax < (.9 if t_ == 'ad' else 1.02)) & ~wing_; up = N[:, 2] > 0
        if t_ == 'jet': lo = ss(-.10, -.30, N[:, 2]); q = b & (k == body); p.mix((.73, .735, .725), q*lo)
        ys_ = (3.05, 2.4, 1.75, 1.0, .2, -.6, -1.2, -2.0, -2.8, -3.6, -4.4, -5.2, -5.9) if t_ == 'ad' else (4.9, 4.3, 3.5, 2.6, 1.8, 1.0, .2, -.7, -1.6, -2.4, -3.2, -4.0, -4.6); th = np.arctan2(x, z)/math.pi*6; L = np.zeros(len(x), F); rv = L.copy()
        for q in ys_: L = np.maximum(L, fus*line(y-q)); rv = np.maximum(rv, fus*(np.abs(np.abs(y-q)-.03) < .006)*(np.mod(th*12, 1) < .35))
        L = np.maximum(L, fus*line((np.abs(th-np.round(th)))*.26*np.pi*.7)*(rnd(np.floor(th+.5)*3+np.floor(y/1.4)) > .35)); xs_ = np.arange(1.0, 7.4, .62)
        for q in xs_: L = np.maximum(L, wing_*line(ax-q, .005)); rv = np.maximum(rv, wing_*(np.abs(np.abs(ax-q)-.03) < .006)*(np.mod(y*16, 1) < .35))
        le = lambda a: np.interp(a, (0, 3.45, 7.0, 7.32), (2.05, 1.83, 1.52, 1.28)) if t_ == 'ad' else np.interp(a, (0, .6, 2.75, 4.75, 4.92), (1.9, 1.55, -.05, -1.53, -1.85)); ch = lambda a: np.interp(a, (0, 3.45, 7.0, 7.32), (3.35, 2.85, 1.85, 1.35)) if t_ == 'ad' else np.interp(a, (0, .6, 2.75, 4.75, 4.92), (4.6, 4.15, 2.75, 1.45, 1.0)); cf = (le(ax)-y)/ch(ax)
        for q, w_ in ((.12, .005), (.42, .005), (.74, .012)): L = np.maximum(L, wing_*line((cf-q)*ch(ax), w_)); 
        fin = b & (np.abs(N[:, 0]) > .7) & (ax < .16) & (z > .95); L = np.maximum(L, fin*line(np.mod(z, .5)-.25)); L = np.maximum(L, fin*line(y+(5.75 if t_ == 'ad' else 4.95)-(z-1)*(-.12 if t_ == 'ad' else -.28), .012)); tail_ = b & (np.abs(N[:, 2]) > .6) & (y < -3.7) & (ax > .3); L = np.maximum(L, tail_*line(np.mod(ax, .55)-.27)); L = np.maximum(L, tail_*line(y+(5.75 if t_ == 'ad' else 4.75), .012))
        p.mix(alb*.45, np.clip(L, 0, 1)*.8); p.h -= L*.0012; p.h += rv*.0006; p.mix(alb*1.25, rv*.25); pc = rnd(np.floor(ax/.62)*7+np.floor(cf*4)*3+np.floor(y/.8)*11+(x > 0)*5)-.5; alb[b] *= (1+.05*pc)[b][:, None]
        p.mix((.24, .26, .31) if t_ == 'ad' else (.66, .67, .66), b*up*ss(.42, .72, n)*.20); wk = wing_ & up & (ax > .75) & (ax < (1.35 if t_ == 'ad' else 1.45)) & (cf > .1) & (cf < .72); p.mix((.055, .055, .056), wk*(.85-.4*ss(.55, .7, m))); p.rough += (.9-p.rough)*wk
        # canopy: metal frames and dim cockpit under the glass
        c = u & (k == CAN); fr = np.zeros(len(x), F)
        for q in ((1.74, .7, -.35, -1.1) if t_ == 'ad' else (3.35, 1.35, .75)): fr = np.maximum(fr, np.abs(y-q) < .035)
        q = c & ((fr > 0) | (z < (.70 if t_ == 'ad' else .47)) | (y > (1.98 if t_ == 'ad' else 4.05)) | (y < (-1.2 if t_ == 'ad' else .72))); alb[q] = (A3(*C['BLUE' if t_ == 'ad' else 'GULL'][0]))*1.02; p.rough[q] = .42; p.h[q] += .012
    # ---- attack aircraft: squadron colours, codes, exhaust
    a = un('ad'); b = a & (k == BLUE); col = (.62, .43, .06); p.mix(col, b*(y > 3.86)*(y < 4.30)*(ax < 1)); p.mix(col, b*(np.abs(N[:, 0]) > .6)*(ax < .2)*(z > 2.45)); p.mix((.10, .10, .10), a*(k == METAL)*(y > 4.6)*(np.hypot(x, z) < .3)*0)
    for s_ in (-1, 1):
        sm = b & (N[:, 0]*s_ > .35) & (ax < .95); lbl('405', (s_, -3.2, .22), (0, s_, 0), (0, 0, 1), .52, sm); lbl('K', (s_*.1, -5.75 if s_ < 0 else -5.75, 1.75), (0, s_, 0), (0, 0, 1), .85, b & (N[:, 0]*s_ > .6) & (ax < .2) & (z > .9)); lbl('405', (s_, 3.45, .15), (0, s_, 0), (0, 0, 1), .36, sm); roundel((s_, -1.9, .14), (0, s_, 0), (0, 0, 1), .40, sm)
        ex = a*np.exp(-((z-.10+.03*(y-2.5))/.42)**2)*ss(2.75, 2.2, y)*ss(-3.4, 1.6, y)*(N[:, 0]*s_ > .2)*(ax < 1.0)*(k == BLUE); p.mix((.075, .067, .062), ex*(.45+.7*ss(.35, .65, fbm(np.stack([y*.25, z*5, x*0+s_], 1).astype(F), 1.5, 3, 9)))); p.rough += (.8-p.rough)*ex*.7
    W1 = b & (N[:, 2] > .6); roundel((-5.6, .55, 0), (1, 0, 0), (0, 1, 0), .72, W1 & (y > -2)); lbl('405', (5.4, .55, 0), (1, 0, 0), (0, 1, 0), .95, W1 & (y > -2) & (x > 3.5)); roundel((5.6, .55, 0), (-1, 0, 0), (0, 1, 0), .72, b & (N[:, 2] < -.6) & (y > -2)); q = a & (k == PROP); rr = np.hypot(x, z); p.mix((.66, .48, .05), q*(rr > 1.92)); p.mix((.35, .34, .33), q*ss(.55, .7, m)*ss(.8, 1.8, rr)*.4)
    sa = fbm((P*A3(1, .09, .3)).astype(F), 9., 3, 11)   # streaks along the airflow
    oil = a*(N[:, 2] < -.2)*(y < 3)*(ax < .8)*ss(.42, .66, sa)*(k == BLUE); p.mix((.05, .046, .042), oil*.6)
    # ---- jet
    j = un('jet'); b = j & (k == GULL); ag = b & (N[:, 2] > .35) & (y > 3.95) & (ax < .4); p.mix((.05, .05, .05), ag*.95); p.mix((.05, .05, .05), b*(y > 5.35)); p.mix((.42, .06, .045), b*(np.abs(N[:, 0]) > .6)*(ax < .2)*(z > 2.25)); p.mix((.42, .06, .045), b*(np.abs(N[:, 0]) > .6)*(ax < .2)*(z > 1.95)*(z < 2.1)); lip = b & (y > 1.80) & (y < 2.0) & (ax > .5) & (ax < 1.1); p.mix((.50, .06, .045), lip*.95)
    for s_ in (-1, 1): sm = b & (N[:, 0]*s_ > .35) & (ax < 1.12); lbl('212', (s_, 4.35, -.08), (0, s_, 0), (0, 0, 1), .36, sm, (.06, .06, .065)); roundel((s_, -2.35, .12), (0, s_, 0), (0, 0, 1), .36, sm); lbl('K', (s_*.1, -4.3, 1.35), (0, s_, 0), (0, 0, 1), .75, b & (N[:, 0]*s_ > .6) & (ax < .2) & (z > .8), (.06, .06, .065))
    W1 = b & (N[:, 2] > .6); roundel((-3.6, -1.7, 0), (1, 0, 0), (0, 1, 0), .52, W1 & (ax > 1.3)); lbl('212', (3.5, -1.75, 0), (1, 0, 0), (0, 1, 0), .7, W1 & (x > 1.5), (.06, .06, .065)); p.mix((.24, .22, .20), b*ss(-3.9, -4.8, y)*(ax < .6)*(z < .8)*(.35+.6*n)); q = b & (y < -4.55) & (z < .75) & (ax < .55); p.mix((.30, .28, .26), q*.8); p.metal += (.7-p.metal)*q
    p.mix((.30, .28, .25), j*(N[:, 2] < -.3)*ss(.5, .75, sa)*(k == GULL)*(.10+.30*(ax < .9)))
    # ---- vehicles
    v = un('tug') | un('tilly') | un('fire') | un('cart') | un('fork'); yv = v & (k == YELLOW); bu = v & (k == DARK) & (np.abs(y) > 2.0) & un('tug'); p.mix((.62, .44, .05), bu*(np.mod((x+z)/.24, 1) < .5)*.9); q = un('tilly') & yv & (np.abs(z-.78) < .14) & (np.abs(N[:, 2]) < .5); p.mix((.05, .05, .05), q*(np.mod((x+y+z)/.5, 1) < .5)*.9)
    for s_ in (-1, 1): lbl('TR-6', (s_, -.9 if 0 else -1.6, .72), (0, s_, 0), (0, 0, 1), .26, un('tug') & yv & (N[:, 0]*s_ > .7), (.05, .05, .05)); lbl('CRASH CRANE 47', (s_*1.35, -.2, 1.12), (0, s_, 0), (0, 0, 1), .30, un('tilly') & yv & (N[:, 0]*s_ > .7) & (z < 1.4), (.05, .05, .05)); lbl('FIRE 2', (s_, -1.1, 1.48), (0, s_, 0), (0, 0, 1), .42, un('fire') & (N[:, 0]*s_ > .7) & (k == RED))
    q = (k == ORDN) & un('cart'); p.mix((.62, .46, .06), q*(y > .72)*(y < .84)); p.mix((.62, .46, .06), (k == ORDN)*un('ad')*(y > 1.55)*(y < 1.66))
    # ageing
    sv = v & np.isin(k, (YELLOW, RED, WHITE)); rm = p.rim(max(.02, p.px*3)); e = sv*ss(.72, 1.0, rm*.65+.5*ss(.4, .72, m)+.1*(fi-.5)); p.mix((.27, .25, .23), e*.8); p.metal += (.6-p.metal)*e*.6; p.mix((.32, .19, .11), sv*ss(.68, .84, m*.6+fi*.4)*.35); p.mix((.10, .092, .084), v*np.clip((1-p.ao)*.8*(.35+.5*n)+.35*ss(.50, .85, st)*(np.abs(N[:, 2]) < .5)+.30*ss(1.0, .4, z)*ss(.35, .6, n), 0, .75)*~np.isin(k, (WIN,)))
    e = np.isin(k, (BLUE, GULL, WHITE))*~v*ss(.92, 1.15, rm*.75+.40*ss(.45, .75, m)); p.mix((.45, .45, .44), e*.45); p.metal += (.7-p.metal)*e*.5; q = ~v & ~np.isin(k, (CAN, WIN)); p.mix((.12, .115, .11), q*np.clip((1-p.ao)*(.25+.45*n), 0, .38)); q = k == RUBBER; p.mix((.17, .16, .15), q*ss(.45, .7, n)*.35)
    finish(p, 'air', size=int(os.environ.get('AIR', '4096')))
# ================================================================= export
def webp_glb():
    """GLB writer of the environment models with embedded webp textures (as the aircraft use)"""
    from glb import GLB
    class G(GLB):
        def image(s, path, q=None):
            if path in s._im: return s._im[path]
            import cv2
            k = path[:-4].rsplit('_', 1)[1]; q = q or dict(col=int(os.environ.get('QC', 93)), nrm=int(os.environ.get('QN', 92)), orm=86)[k]; ok, b = cv2.imencode('.webp', cv2.imread(path), [cv2.IMWRITE_WEBP_QUALITY, q]); d = b.tobytes(); s.j['images'].append(dict(bufferView=s.view(d), mimeType='image/webp', name=os.path.basename(path)[:-4])); s.j['textures'].append(dict(sampler=0, extensions=dict(EXT_texture_webp=dict(source=len(s.j['images'])-1)))); s.j['extensionsUsed'] = sorted(set(s.j.get('extensionsUsed', []))|{'EXT_texture_webp'}); s.j['extensionsRequired'] = ['EXT_texture_webp']; s._im[path] = len(s.j['textures'])-1; print('  ', os.path.basename(path), len(d)//1024, 'KB', flush=True); return s._im[path]
        def material(s, name, **kw):
            r = GLB.material(s, name, **kw); s.j['extensionsUsed'] = sorted(set(s.j.get('extensionsUsed', []))|({'KHR_materials_emissive_strength'} if kw.get('emit') else set())); return r
        def save(s, path): GLB.save(s, WK+'/tmp_'+os.path.basename(path)); shutil.copy(WK+'/tmp_'+os.path.basename(path), path+'.part'); os.replace(path+'.part', path)   # atomic: the project may be importing
    return G()
def quat(M):
    """z-up matrix -> y-up quaternion xyzw"""
    C = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float); m = C@M[:3, :3]@C.T; w = math.sqrt(max(0, 1+m[0, 0]+m[1, 1]+m[2, 2]))/2; x = math.copysign(math.sqrt(max(0, 1+m[0, 0]-m[1, 1]-m[2, 2]))/2, m[2, 1]-m[1, 2]); y = math.copysign(math.sqrt(max(0, 1-m[0, 0]+m[1, 1]-m[2, 2]))/2, m[0, 2]-m[2, 0]); z = math.copysign(math.sqrt(max(0, 1-m[0, 0]-m[1, 1]+m[2, 2]))/2, m[1, 0]-m[0, 1]); return [x, y, z, w]
def export():
    D = pickle.load(open(WK+'/geo.pkl', 'rb')); g = webp_glb(); W = lambda n: dict(albedo=f'{WK}/{n}_col.png', normal=f'{WK}/{n}_nrm.png', orm=f'{WK}/{n}_orm.png', metal=1.)
    m = dict(da=g.material('paluba_a', **W('deckaft')), db=g.material('paluba_b', **W('deckfore')), hull=g.material('trup', **W('hull')), tower=g.material('nastavby', **W('tower')), air=g.material('letouny', **W('air')))
    g.mesh('Deck', [(*D['deck'][0], m['da']), (*D['deck'][1], m['db'])]); g.mesh('Hull', [(D['hull'][0], D['hull'][1], D['hull'][2], m['hull'])]); I = np.eye(4); mesh = {}; tr = sum(len(d[0]) for d in D['deck'])+len(D['hull'][0])
    for u, nm, M, f in placements():
        gr = 'tower' if u in D['tower'] else 'air'
        if (u, f) not in mesh: s = bent(D[gr][u], u, f) if u in AIR else D[gr][u]; mesh[(u, f)] = (g.mesh(u+('_slozeny' if f else ''), [(s[0], s[1], s[2], m[gr])], node=False), len(s[0]))
        i, n = mesh[(u, f)]; tr += n; g.node(nm, i, *((None, None, None) if np.allclose(M, I) else (M[:3, 3], None, quat(M))))
    # emissive markers
    col = dict(b=(1., .93, .78), m=(.12, .30, 1.), c=(1., .06, .03), z=(.05, 1., .30), o=(1., .45, .06)); L = [(k, p, r) for k, p, r in lights()]; ML = next(M for u, _, M, _ in placements() if u == 'lens')
    L += [('o', ap(ML, V3(0, -.20, 0)), .13)]+[('z', ap(ML, V3(s*(.95+.36*i), -.14, 0)), .07) for s in (-1, 1) for i in range(6)]+[('b', (q, -133., 12.45), .14) for q in (-8, -2.7, 2.7, 8)]+[('b', (s*(4+4.5*i), y, 12.5), .16) for y0, y1, s in HANG for i in range(3) for y in (y0+3, (y0+y1)/2, y1-3)]
    O = np.array([(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)], float); T8 = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)]
    for k in col:
        q = [np.array([[np.asarray(p, float)+O[i]*r for i in t] for t in T8]) for k_, p, r in L if k_ == k]
        if q: v = np.concatenate(q); n = np.cross(v[:, 1]-v[:, 0], v[:, 2]-v[:, 0]); n /= np.linalg.norm(n, axis=1, keepdims=True); g.mesh('Svetla_'+k, [(v, np.zeros(v.shape[:2]+(2,)), n[:, None].repeat(3, 1), g.material('svetla_'+k, color=tuple(.6*c for c in col[k]), rough=.4, emit=col[k], emit_k=2.))]); tr += len(v)
    g.save(OUT+'/carrier.glb'); print('triangles', tr, 'nodes', len(g.j['nodes'])); meta(tr)
def meta(tr=0):
    c = S0+SD*SL/2; r2 = lambda v: round(float(v), 2); P = deckpoly(); xy = list(P.exterior.coords)[:-1]
    j = dict(deck_y=DZ, strip=dict(x=r2(c[0]), z=r2(-c[1]), heading=-8.0, length=SL, width=SW_), wires=WIRES, cat=[dict(x=c_['x'], z=-c_['y'], heading=c_['h'], length=c_['L']) for c_ in CATS], deck_poly=[[r2(a), r2(-b)] for a, b in xy],
        tower=[[24.6, 10.6, 4.3, 41.], [24.7, 4.2, 4.6, 37.5], [24.6, -2.0, 4.6, 37.5], [24.6, -5.6, 1.6, 55.], [24.0, -8.4, 5.2, 34.5], [24.5, -14.5, 4.9, 39.], [24.5, -20.5, 4.9, 33.], [24.4, -23.6, 4.0, 31.]], lens=[LENS[0], LENS[2], -LENS[1]],
        note=dict(cat='x,z = zacatek drahy (raznice), smer heading, delka length', tower='x, z, polomer, vyska vrcholu nad hladinou (y)', wires='od zacatku pruhu; zacatek = stred minus length/2 ve smeru heading'), crane=[22.9, 29.5, 1.6, 26.], jbd_nodes=['JBD_1', 'JBD_2'], elevators=[[r2(min(e['x0'], e['x1'])), r2(-e['y1']), r2(max(e['x0'], e['x1'])), r2(-e['y0'])] for e in ELEV], parked=[[x, -y, 6.5] for _, _, x, y, _ in PARK]+[[x, -y, 4.2 if t == 'tilly' else 2.4] for t, x, y, _ in VEH], tris=tr, bbox=[r2(P.bounds[2]-P.bounds[0]), r2(P.bounds[3]-P.bounds[1])])
    open(WK+'/carrier.json', 'w').write(json.dumps(j, ensure_ascii=False)); shutil.copy(WK+'/carrier.json', OUT+'/carrier.json'); print(json.dumps(j)[:400])
STAGES = dict(export=lambda: export(), meta=lambda: meta(), tower=lambda: tower(), air=lambda: air(), hull=lambda: hull(), deck=lambda: deck(), geo=lambda: geo(), ao=lambda *a: ao(*a))
if __name__ == '__main__':
    for a in sys.argv[1:]: log('stage', a); STAGES[a.split(':')[0]](*([a.split(':')[1].split(',')] if ':' in a else []))
