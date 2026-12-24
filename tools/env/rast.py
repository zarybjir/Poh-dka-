"""Small numba deferred rasteriser: orthographic asset bakes (albedo / normal / depth / sky visibility) and sunlit previews.
Scene = dict(V=(T,3,3) world pos, U=(T,3,2) uv, N=(T,3,3) normals, M=(T,) material index, mats=[...])"""
import numpy as np, numba as nb, cv2, math, os
nb.set_num_threads(2); cv2.setNumThreads(2)
s2l = lambda x: np.where(x <= .04045, x/12.92, ((x+.055)/1.055)**2.4).astype(np.float32)
l2s = lambda x: np.where(x <= .0031308, x*12.92, 1.055*np.maximum(x, 1e-9)**(1/2.4)-.055).astype(np.float32)
def imread(p, mode='rgb'):
    a = cv2.imread(p, cv2.IMREAD_UNCHANGED)
    if a.dtype == np.uint16: a = (a/257).astype(np.uint8)
    if a.dtype == np.float32: a = (np.clip(a, 0, 1)*255).astype(np.uint8)
    if a.ndim == 2: a = a[..., None].repeat(3, 2)
    a = np.dstack([a[..., 2::-1], a[..., 3:]]) if a.shape[2] > 3 else a[..., ::-1]
    return np.ascontiguousarray(a if mode == 'rgba' else a[..., :3])
class Tex:
    """float32 linear RGBA mip chain"""
    def __init__(s, a, srgb=True, premul=True):
        a = a.astype(np.float32)/(255 if a.dtype == np.uint8 else 1)
        if a.ndim == 2: a = a[..., None].repeat(3, 2)
        if a.shape[2] == 3: a = np.dstack([a, np.ones(a.shape[:2], np.float32)])
        if srgb: a[..., :3] = s2l(a[..., :3])
        if premul: a[..., :3] *= a[..., 3:]
        L = [a]
        while min(L[-1].shape[:2]) > 4 and len(L) < 9: L.append(cv2.resize(L[-1], (L[-1].shape[1]//2, L[-1].shape[0]//2), interpolation=cv2.INTER_AREA))
        if premul: L = [np.dstack([m[..., :3]/np.maximum(m[..., 3:], 1e-3), m[..., 3]]) for m in L]
        s.L = L
def mat(diff=None, alpha=None, nor=None, rough=.8, metal=0., color=(.5, .5, .5), emit=0., tint=(1, 1, 1), spec=.04, two=True, srgb=True):
    """diff: path or uint8 array"""
    if diff is None: a = np.zeros((4, 4, 4), np.float32); a[..., :3] = color; a[..., 3] = 1; t = Tex(a, False)
    else:
        a = imread(diff, 'rgba') if isinstance(diff, str) else diff
        if alpha is not None:
            b = imread(alpha)[..., :1] if isinstance(alpha, str) else alpha
            if b.shape[:2] != a.shape[:2]: b = cv2.resize(b, a.shape[1::-1])[..., None]
            a = np.dstack([a[..., :3], b])
        t = Tex(a, srgb)
    n = None if nor is None else Tex(imread(nor) if isinstance(nor, str) else nor, False, False)
    r = rough if not isinstance(rough, (str, np.ndarray)) else Tex(imread(rough) if isinstance(rough, str) else rough, False, False)
    return dict(d=t, n=n, r=r, metal=metal, emit=emit, tint=np.array(tint, np.float32), spec=spec)
def pack(mats, key='d'):
    off = np.zeros((len(mats), 9), np.int64); wh = np.zeros((len(mats), 9, 2), np.int64); nl = np.zeros(len(mats), np.int64); D = []; o = 0; seen = {}
    for i, m in enumerate(mats):
        t = m[key]
        if t is None: continue
        k = id(t)
        if k not in seen:
            q = []
            for l in t.L: q.append((o, l.shape[1], l.shape[0])); D.append(l.reshape(-1, 4)); o += l.shape[0]*l.shape[1]
            seen[k] = q
        for j, (a, w, h) in enumerate(seen[k]): off[i, j] = a; wh[i, j] = w, h
        nl[i] = len(seen[k])
    return (np.concatenate(D) if D else np.zeros((1, 4), np.float32)), off, wh, nl
@nb.njit(cache=True, fastmath=True, inline='always')
def samp(D, o, w, h, u, v):
    x = (u-math.floor(u))*w-.5; y = (1-(v-math.floor(v)))*h-.5
    x0 = int(math.floor(x)); y0 = int(math.floor(y)); fx = x-x0; fy = y-y0
    a = x0 % w; b = (x0+1) % w; c = (y0 % h)*w; d = ((y0+1) % h)*w
    w0 = (1-fx)*(1-fy); w1 = fx*(1-fy); w2 = (1-fx)*fy; w3 = fx*fy
    p = D[o+c+a]; q = D[o+c+b]; r = D[o+d+a]; s = D[o+d+b]
    return (p[0]*w0+q[0]*w1+r[0]*w2+s[0]*w3, p[1]*w0+q[1]*w1+r[1]*w2+s[1]*w3, p[2]*w0+q[2]*w1+r[2]*w2+s[2]*w3, p[3]*w0+q[3]*w1+r[3]*w2+s[3]*w3)
@nb.njit(cache=True, fastmath=True, parallel=True)
def raster(P, U, M, D, off, wh, nl, W, H, seed, near):
    """P: (T,3,4) x,y in px, z depth (smaller = nearer), q = 1/w for perspective. returns z, tri id, barycentrics, mip"""
    zb = np.full((H, W), np.float32(1e30), np.float32); tb = np.full((H, W), -1, np.int32); bb = np.zeros((H, W, 2), np.float32); lb = np.zeros(P.shape[0], np.int8)
    B = 8
    for t in range(P.shape[0]):
        ax, ay = P[t, 0, 0], P[t, 0, 1]; ar = abs((P[t, 1, 0]-ax)*(P[t, 2, 1]-ay)-(P[t, 2, 0]-ax)*(P[t, 1, 1]-ay)); m = M[t]
        ua = abs((U[t, 1, 0]-U[t, 0, 0])*(U[t, 2, 1]-U[t, 0, 1])-(U[t, 2, 0]-U[t, 0, 0])*(U[t, 1, 1]-U[t, 0, 1]))*wh[m, 0, 0]*wh[m, 0, 1]
        l = 0
        if ar > 1e-9 and ua > 0: l = int(round(.5*math.log2(max(ua/ar, 1.)) ))
        lb[t] = min(max(l, 0), nl[m]-1)
    for b in nb.prange(B):
        y0b = H*b//B; y1b = H*(b+1)//B
        for t in range(P.shape[0]):
            if P[t, 0, 3] <= near or P[t, 1, 3] <= near or P[t, 2, 3] <= near: continue
            ax, ay, bx, by, cx, cy = P[t, 0, 0], P[t, 0, 1], P[t, 1, 0], P[t, 1, 1], P[t, 2, 0], P[t, 2, 1]
            my = max(y0b, int(math.ceil(min(ay, by, cy)-.5))); My = min(y1b-1, int(math.floor(max(ay, by, cy)-.5)))
            if my > My: continue
            mx = max(0, int(math.ceil(min(ax, bx, cx)-.5))); Mx = min(W-1, int(math.floor(max(ax, bx, cx)-.5)))
            if mx > Mx: continue
            ar = (bx-ax)*(cy-ay)-(cx-ax)*(by-ay)
            if ar == 0: continue
            ia = 1/ar; m = M[t]; l = lb[t]; o = off[m, l]; w = wh[m, l, 0]; h = wh[m, l, 1]
            for y in range(my, My+1):
                for x in range(mx, Mx+1):
                    px = x+.5; py = y+.5
                    w1 = ((px-ax)*(cy-ay)-(cx-ax)*(py-ay))*ia; w2 = ((bx-ax)*(py-ay)-(px-ax)*(by-ay))*ia; w0 = 1-w1-w2
                    if w0 < 0 or w1 < 0 or w2 < 0: continue
                    q0 = w0*P[t, 0, 3]; q1 = w1*P[t, 1, 3]; q2 = w2*P[t, 2, 3]; q = 1/(q0+q1+q2); q1 *= q; q2 *= q; q0 = 1-q1-q2
                    z = q0*P[t, 0, 2]+q1*P[t, 1, 2]+q2*P[t, 2, 2]
                    if z >= zb[y, x]: continue
                    if nl[m] > 1:
                        a = samp(D, o, w, h, q0*U[t, 0, 0]+q1*U[t, 1, 0]+q2*U[t, 2, 0], q0*U[t, 0, 1]+q1*U[t, 1, 1]+q2*U[t, 2, 1])[3]
                        if a < .98:
                            k = (x*73856093) ^ (y*19349663) ^ (t*83492791) ^ seed; k = (k ^ (k >> 13))*1274126177 & 0x7fffffff
                            if a < .02 or a < ((k ^ (k >> 16)) & 0xffff)/65536.: continue
                    zb[y, x] = z; tb[y, x] = t; bb[y, x, 0] = q1; bb[y, x, 1] = q2
    return zb, tb, bb, lb
@nb.njit(cache=True, fastmath=True)
def fetch(tid, bar, U, M, lb, D, off, wh, nl):
    out = np.zeros((tid.shape[0], 4), np.float32)
    for i in range(tid.shape[0]):
        t = tid[i]; m = M[t]
        if nl[m] == 0: continue
        l = min(lb[t], nl[m]-1); b1 = bar[i, 0]; b2 = bar[i, 1]; b0 = 1-b1-b2
        out[i] = samp(D, off[m, l], wh[m, l, 0], wh[m, l, 1], b0*U[t, 0, 0]+b1*U[t, 1, 0]+b2*U[t, 2, 0], b0*U[t, 0, 1]+b1*U[t, 1, 1]+b2*U[t, 2, 1])
    return out
@nb.njit(cache=True, fastmath=True, parallel=True)
def visacc(z, p0, r, u, f, k, pos, n, bias, pcf, w, out):
    res = z.shape[0]; g = (2*pcf+1)**2
    for i in nb.prange(pos.shape[0]):
        a = pos[i, 0]+n[i, 0]*bias-p0[0]; b = pos[i, 1]+n[i, 1]*bias-p0[1]; c = pos[i, 2]+n[i, 2]*bias-p0[2]
        x = int((a*r[0]+b*r[1]+c*r[2])*k+res/2); y = int(res/2-(a*u[0]+b*u[1]+c*u[2])*k); d = a*f[0]+b*f[1]+c*f[2]-bias; q = 0
        for yy in range(y-pcf, y+pcf+1):
            for xx in range(x-pcf, x+pcf+1):
                if d < z[min(max(yy, 0), res-1), min(max(xx, 0), res-1)]: q += 1
        out[i] += w[i]*q/g
def view(pos, target, up=(0, 0, 1)):
    f = np.array(target, float)-pos; f /= np.linalg.norm(f); r = np.cross(f, up); r /= np.linalg.norm(r); return np.array(pos, float), r, np.cross(r, f), f
class Scene:
    def __init__(s, V, U, N, M, mats):
        s.V = np.asarray(V, np.float32); s.U = np.asarray(U, np.float32); s.M = np.asarray(M, np.int64); s.mats = mats
        g = np.cross(s.V[:, 1]-s.V[:, 0], s.V[:, 2]-s.V[:, 0]); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-12); s.G = g.astype(np.float32)
        s.N = np.asarray(N, np.float32) if N is not None else np.repeat(s.G[:, None], 3, 1)
        s.pd = pack(mats); s.C = None
    def proj(s, v, W, H, ow=None, fov=None):
        p, r, u, f = v; d = s.V-p.astype(np.float32); x = d@r.astype(np.float32); y = d@u.astype(np.float32); z = d@f.astype(np.float32)
        if ow: k = W/ow; q = np.ones_like(z)
        else: q = np.where(z > .02, 1/np.maximum(z, .02), 0); k = W/2/math.tan(math.radians(fov)/2)*q
        return np.stack([x*k+W/2, H/2-y*k, z, q], -1).astype(np.float32)
    def gbuf(s, v, W, H, ow=None, fov=None, seed=1):
        P = s.proj(v, W, H, ow, fov); z, t, b, l = raster(P, s.U, s.M, *s.pd, W, H, seed, 0.); s.lb = l; return z, t, b
    def resolve(s, t, b, viewdir=None, posv=None):
        """per hit fragment attributes; two-sided normals face the viewer"""
        yx = np.nonzero(t >= 0); ti = t[yx]; ba = b[yx]; w = np.stack([1-ba.sum(1), ba[:, 0], ba[:, 1]], 1)[..., None]
        c = fetch(ti, ba, s.U, s.M, s.lb, *s.pd); mi = s.M[ti]; tint = np.array([m['tint'] for m in s.mats]); c[:, :3] *= tint[mi]
        if s.C is not None: c[:, :3] *= (s.C[ti]*w).sum(1)
        pos = (s.V[ti]*w).sum(1); n = (s.N[ti]*w).sum(1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        if any(m['n'] is not None for m in s.mats):
            x = fetch(ti, ba, s.U, s.M, s.lb, *pack(s.mats, 'n'))[:, :3]; has = np.array([m['n'] is not None for m in s.mats])[mi]
            V = s.V[ti]; U = s.U[ti]; e1 = V[:, 1]-V[:, 0]; e2 = V[:, 2]-V[:, 0]; d1 = U[:, 1]-U[:, 0]; d2 = U[:, 2]-U[:, 0]
            det = d1[:, 0]*d2[:, 1]-d2[:, 0]*d1[:, 1]; sg = np.sign(det)[:, None]; T = (e1*d2[:, 1:]-e2*d1[:, 1:])*sg; T -= n*(T*n).sum(1, keepdims=True); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
            Bt = np.cross(n, T)*sg; x = x*2-1; nn = T*x[:, :1]+Bt*x[:, 1:2]+n*np.maximum(x[:, 2:], .05); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); n = np.where(has[:, None], nn, n)
        g = s.G[ti]
        if posv is not None: vd = pos-posv; vd /= np.linalg.norm(vd, axis=1, keepdims=True)
        else: vd = np.broadcast_to(np.asarray(viewdir, np.float32), pos.shape)
        fl = (g*vd).sum(1) > 0; n = np.where((fl & ((n*g).sum(1) > 0))[:, None] | (~fl & ((n*g).sum(1) < -.0))[:, None], -n, n)
        rr = np.array([m['r'] if not isinstance(m['r'], Tex) else -1 for m in s.mats], np.float32)[mi]
        return yx, dict(c=c[:, :3], n=n, g=np.where(fl[:, None], -g, g), pos=pos, v=vd, m=mi, r=np.where(rr < 0, .7, rr), metal=np.array([m['metal'] for m in s.mats])[mi], emit=np.array([m['emit'] for m in s.mats])[mi], spec=np.array([m['spec'] for m in s.mats])[mi])
    def shadow(s, d, res=1024, bounds=None):
        """depth map looking along -d (d points to light)"""
        d = np.array(d, float); d /= np.linalg.norm(d); lo, hi = bounds if bounds is not None else (s.V.reshape(-1, 3).min(0), s.V.reshape(-1, 3).max(0)); c = (lo+hi)/2; R = np.linalg.norm(hi-lo)/2*1.01
        v = view(c+d*R*1.5, c, (0, 0, 1) if abs(d[2]) < .95 else (0, 1, 0)); z, _, _ = s.gbuf(v, res, res, ow=2*R, seed=7); return z, v, R
    @staticmethod
    def vis(sm, pos, n, bias, pcf=0):
        z, v, R_ = sm; o = np.zeros(len(pos), np.float32); w = np.ones(len(pos), np.float32)
        visacc(z, *(np.asarray(x, np.float32) for x in v), np.float32(z.shape[0]/(2*R_)), pos.astype(np.float32), n.astype(np.float32), bias, pcf, w, o); return o
    def sky_maps(s, nd=32, res=512, bounds=None, dirs=None):
        o = []
        for i in range(nd if dirs is None else len(dirs)):
            if dirs is None: zc = (i+.5)/nd; ph = i*2.399963; r = math.sqrt(1-zc*zc); d = np.array([r*math.cos(ph), r*math.sin(ph), zc], np.float32)
            else: d = np.array(dirs[i], np.float32); d /= np.linalg.norm(d)
            o.append((d, s.shadow(d, res, bounds)))
        return o
    @staticmethod
    def skyvis_maps(maps, pos, n, bias, wrap=.25, cosw=True):
        A = np.zeros(len(pos), np.float32); Wt = np.full(len(pos), 1e-4, np.float32); pos = pos.astype(np.float32); n = n.astype(np.float32)
        for d, (z, v, R_) in maps:
            w = np.clip(n@d*(1-wrap)+wrap, 0, 1) if cosw else np.ones(len(pos), np.float32); visacc(z, *(np.asarray(x, np.float32) for x in v), np.float32(z.shape[0]/(2*R_)), pos, n, bias, 0, w, A); Wt += w
        return A/Wt
    def skyvis(s, pos, n, nd=32, res=512, bias=.02, up_only=True, cosw=True, bounds=None):
        """cosine-weighted sky visibility per fragment"""
        A = np.zeros(len(pos), np.float32); Wt = np.full(len(pos), 1e-4, np.float32); pos = pos.astype(np.float32); n = n.astype(np.float32)
        for i in range(nd):
            zc = (i+.5)/nd if up_only else 1-2*(i+.5)/nd; ph = i*2.399963; r = math.sqrt(1-zc*zc); d = np.array([r*math.cos(ph), r*math.sin(ph), zc], np.float32)
            w = np.clip(n@d*.75+.25, 0, 1) if cosw else np.ones(len(pos), np.float32); z, v, R_ = s.shadow(d, res, bounds)
            visacc(z, *(np.asarray(x, np.float32) for x in v), np.float32(res/(2*R_)), pos, n, bias, 0, w, A); Wt += w
        return A/Wt
    def render(s, v, W, H, fov=40, ss=2, sun=(.5, -.6, .62), sunc=(3.3, 3.05, 2.7), skyc=(.32, .46, .75), sres=3072, nd=24, bg=None, exposure=1., bias=.03, ground=(.16, .17, .10), env=True, trans=0., bounds=None):
        """sunlit preview, ACES-ish; returns uint8 RGB"""
        z, t, b = s.gbuf(v, W*ss, H*ss, fov=fov); yx, F = s.resolve(t, b, posv=v[0].astype(np.float32)); sun = np.array(sun)/np.linalg.norm(sun); n = F['n']; c = F['c']; me = F['metal'][:, None]
        sh = s.vis(s.shadow(sun, sres, bounds), F['pos'], F['g'], bias, 1); nl = np.clip(n@sun, 0, 1); sv = s.skyvis(F['pos'], n, nd, 768, bias*2, bounds=bounds)
        nt = np.clip(-(n@sun), 0, 1); S = np.array(sunc)*(sh*(nl+trans*nt))[:, None]/math.pi*1.0
        A = np.array(skyc)*(sv*(.55+.45*n[:, 2]))[:, None]*.9+np.array(ground)*(np.clip(.5-.5*n[:, 2], 0, 1)*(.4+.6*sv))[:, None]*1.2
        o = c*(1-me)*(S+A)
        rf = F['v']-2*(F['v']*n).sum(1, keepdims=True)*n; fr = F['spec'][:, None]+(1-F['spec'][:, None])*(1-np.clip(-(F['v']*n).sum(1, keepdims=True), 0, 1))**5*(1-F['r'][:, None])**2; fr = fr*(1-me)+c*me
        e = np.where(rf[:, 2:] > 0, np.array([.55, .68, .9])*(1-.5*rf[:, 2:]), np.array(ground)*1.2); e = e*(.3+.7*sv[:, None])
        al = np.maximum(F['r'], .06)**2; hf = sun-F['v']; hf /= np.linalg.norm(hf, axis=1, keepdims=True); nh = np.clip((n*hf).sum(1), 0, 1); D = al**2/(math.pi*((nh*nh*(al**2-1)+1)**2)); o += fr*(e*(1-.5*F['r'][:, None])+(D*sh*nl)[:, None]*np.array(sunc)*.25)
        o += c*F['emit'][:, None]
        im = np.zeros((H*ss, W*ss, 3), np.float32)
        if bg is None: yy = np.linspace(0, 1, H*ss)[:, None, None]; im[:] = np.array([.35, .55, .95])*(1-yy)+np.array([.85, .9, 1.])*yy
        else: im[:] = bg
        im[yx] = o; im = cv2.resize(im, (W, H), interpolation=cv2.INTER_AREA)*exposure*.8; im = (im*(2.51*im+.03))/(im*(2.43*im+.59)+.14); return (np.clip(l2s(np.clip(im, 0, 1)), 0, 1)*255).astype(np.uint8)
def merge(parts, mats):
    return Scene(*(np.concatenate([p[i] for p in parts]) for i in range(4)), mats)
def quad(z, r, m, uv=1., n=24):
    g = np.linspace(-r, r, n+1); t = g*np.abs(g/r)**1.2; P = []
    for a in range(n):
        for b in range(n): x0, x1, y0, y1 = t[a], t[a+1], t[b], t[b+1]; P += [[(x0, y0, z), (x1, y0, z), (x1, y1, z)], [(x0, y0, z), (x1, y1, z), (x0, y1, z)]]
    V = np.array(P, np.float32); return V, V[..., :2]*uv, np.tile(np.array([0, 0, 1.]), (len(V), 3, 1)).astype(np.float32), np.full(len(V), m)
def save(p, im): cv2.imwrite(p, im[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 92])
