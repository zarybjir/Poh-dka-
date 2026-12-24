"""Real 3D gas simulation (stable fluids, MacCormack scalars, vorticity confinement) -> 8x8 flipbooks.
smoke_atlas.png  RGB = response to light from right / top / viewer side, A = opacity;  smoke_atlas_b.png RGB = left / bottom / behind
explosion_atlas.png RGB = fire + lit smoke colour (sRGB), A = opacity; explosion_heat.png R = emission strength (HDR multiplier mask)"""
import sys, os, math, numpy as np, numba as nb, cv2
nb.set_num_threads(2); cv2.setNumThreads(2); OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/textures'); SC = os.environ.get('ENV_SCRATCH', '/tmp/claude-0/s/607502375828/scratchpad/env')
P = nb.njit(cache=True, fastmath=True, parallel=True)
@nb.njit(cache=True, fastmath=True, inline='always')
def tri(a, z, y, x):
    Z, Y, X = a.shape; z = min(max(z, 0.), Z-1.001); y = min(max(y, 0.), Y-1.001); x = min(max(x, 0.), X-1.001); k = int(z); j = int(y); i = int(x); f = z-k; g = y-j; h = x-i
    return ((a[k, j, i]*(1-h)+a[k, j, i+1]*h)*(1-g)+(a[k, j+1, i]*(1-h)+a[k, j+1, i+1]*h)*g)*(1-f)+((a[k+1, j, i]*(1-h)+a[k+1, j, i+1]*h)*(1-g)+(a[k+1, j+1, i]*(1-h)+a[k+1, j+1, i+1]*h)*g)*f
@P
def adv(a, u, v, w, dt, o):
    Z, Y, X = a.shape
    for k in nb.prange(Z):
        for j in range(Y):
            for i in range(X): o[k, j, i] = tri(a, k-dt*w[k, j, i], j-dt*v[k, j, i], i-dt*u[k, j, i])
@P
def mac(a, f, b, u, v, w, dt, o):
    """MacCormack correction with clamping; f forward, b = backward of f"""
    Z, Y, X = a.shape
    for k in nb.prange(Z):
        for j in range(Y):
            for i in range(X):
                q = f[k, j, i]+.5*(a[k, j, i]-b[k, j, i]); z = min(max(k-dt*w[k, j, i], 0.), Z-1.001); y = min(max(j-dt*v[k, j, i], 0.), Y-1.001); x = min(max(i-dt*u[k, j, i], 0.), X-1.001); K, J, I = int(z), int(y), int(x); lo = 1e9; hi = -1e9
                for c in range(2):
                    for d in range(2):
                        for e in range(2): s = a[K+c, J+d, I+e]; lo = min(lo, s); hi = max(hi, s)
                o[k, j, i] = min(max(q, lo), hi)
@P
def project(u, v, w, p, src, it):
    Z, Y, X = u.shape; d = np.zeros_like(u)
    for k in nb.prange(1, Z-1):
        for j in range(1, Y-1):
            for i in range(1, X-1): d[k, j, i] = -.5*(u[k, j, i+1]-u[k, j, i-1]+v[k, j+1, i]-v[k, j-1, i]+w[k+1, j, i]-w[k-1, j, i])+src[k, j, i]
    for q in range(it):
        for c in range(2):
            for k in nb.prange(1, Z-1):
                for j in range(1, Y-1):
                    for i in range(1+((k+j+c) & 1), X-1, 2): r = (d[k, j, i]+p[k, j, i-1]+p[k, j, i+1]+p[k, j-1, i]+p[k, j+1, i]+p[k-1, j, i]+p[k+1, j, i])/6; p[k, j, i] += 1.7*(r-p[k, j, i])
    for k in nb.prange(1, Z-1):
        for j in range(1, Y-1):
            for i in range(1, X-1): u[k, j, i] -= .5*(p[k, j, i+1]-p[k, j, i-1]); v[k, j, i] -= .5*(p[k, j+1, i]-p[k, j-1, i]); w[k, j, i] -= .5*(p[k+1, j, i]-p[k-1, j, i])
@P
def confine(u, v, w, eps):
    Z, Y, X = u.shape; a = np.zeros_like(u); b = np.zeros_like(u); c = np.zeros_like(u); m = np.zeros_like(u)
    for k in nb.prange(1, Z-1):
        for j in range(1, Y-1):
            for i in range(1, X-1):
                a[k, j, i] = .5*(w[k, j+1, i]-w[k, j-1, i]-v[k+1, j, i]+v[k-1, j, i]); b[k, j, i] = .5*(u[k+1, j, i]-u[k-1, j, i]-w[k, j, i+1]+w[k, j, i-1]); c[k, j, i] = .5*(v[k, j, i+1]-v[k, j, i-1]-u[k, j+1, i]+u[k, j-1, i]); m[k, j, i] = math.sqrt(a[k, j, i]**2+b[k, j, i]**2+c[k, j, i]**2)
    for k in nb.prange(2, Z-2):
        for j in range(2, Y-2):
            for i in range(2, X-2):
                gx, gy, gz = m[k, j, i+1]-m[k, j, i-1], m[k, j+1, i]-m[k, j-1, i], m[k+1, j, i]-m[k-1, j, i]; l = math.sqrt(gx*gx+gy*gy+gz*gz)+1e-5; gx /= l; gy /= l; gz /= l
                u[k, j, i] += eps*(gy*c[k, j, i]-gz*b[k, j, i]); v[k, j, i] += eps*(gz*a[k, j, i]-gx*c[k, j, i]); w[k, j, i] += eps*(gx*b[k, j, i]-gy*a[k, j, i])
def noise3(Z, Y, X, beta, lo, hi, seed):
    M = max(Z, Y, X); f = np.fft.fftfreq(M)*M; fr = np.fft.rfftfreq(M)*M; k = np.sqrt(f[:, None, None]**2+f[None, :, None]**2+fr[None, None]**2); A = np.where((k >= lo) & (k <= hi), np.maximum(k, 1e-3)**(-beta/2-1), 0)
    o = np.fft.irfftn(np.fft.rfftn(np.random.default_rng(seed).standard_normal((M,)*3).astype(np.float32))*A, s=(M,)*3, axes=(0, 1, 2)).astype(np.float32)[:Z, :Y, :X]; return (o-o.mean())/o.std()
class Gas:
    def __init__(s, Z, Y, X): s.sh = (Z, Y, X); s.u, s.v, s.w, s.p = (np.zeros(s.sh, np.float32) for _ in range(4)); s.t = [np.zeros(s.sh, np.float32) for _ in range(3)]
    def adv(s, a, dt): f, b, o = s.t; adv(a, s.u, s.v, s.w, dt, f); adv(f, s.u, s.v, s.w, -dt, b); mac(a, f, b, s.u, s.v, s.w, dt, o); s.t[2] = np.zeros(s.sh, np.float32); return o
    def step(s, dt, src, it=22, eps=.25, damp=1.):
        o = [np.zeros(s.sh, np.float32) for _ in range(3)]
        for a, q in zip((s.u, s.v, s.w), o): adv(a, s.u, s.v, s.w, dt, q)
        s.u, s.v, s.w = (q*damp for q in o); confine(s.u, s.v, s.w, eps*dt); s.p *= .8; project(s.u, s.v, s.w, s.p, src, it)
def six(dn, k):
    """transmittance towards +x -x (right,left) +y -y (top,bottom) -z +z (viewer side, behind) by cumulative optical depth; dn is z,y,x with y up, viewer at z=0"""
    c = lambda a, ax, rev: (np.flip(np.cumsum(np.flip(a, ax), ax), ax) if rev else np.cumsum(a, ax))-a*.5
    return [np.exp(-k*c(dn, ax, r)) for ax, r in ((2, True), (2, False), (1, True), (1, False), (0, False), (0, True))]
def six_xy(D, k): return six(D, k)[:4]
def up(a, S): return np.stack([cv2.resize(z, (S, S), interpolation=cv2.INTER_CUBIC) for z in a]).clip(0, None)
def atlas(frames, S): F = np.array(frames); return np.concatenate([np.concatenate(F[r*8:r*8+8], 1) for r in range(8)], 0)
def soft_edge(S): y, x = (np.mgrid[:S, :S]+.5)/S*2-1; d = np.maximum(np.abs(x), np.abs(y)); return np.clip((1-d)*9, 0, 1).astype(np.float32)
def smoke(N=112, S=256):
    q0 = int(N*.10); cr = np.s_[:, q0:N-q0, q0:N-q0]; NC = N-2*q0
    G = Gas(N, N, N); z, y, x = np.meshgrid(*(np.arange(N, dtype=np.float32),)*3, indexing='ij'); c = N/2; d = np.sqrt((x-c)**2+(y-c*.92)**2+(z-c)**2)/N; n1 = noise3(N, N, N, 1.7, 2, 40, 1); n2 = noise3(N, N, N, 1.2, 6, 50, 2)
    den = np.clip((.165+.036*n1-d)*30, 0, 1)*(.75+.25*np.clip(n2, -1, 1)); vs = [noise3(N, N, N, 1.6, 2, 24, 5+i) for i in range(3)]; g = np.exp(-(d/.2)**2); r = np.maximum(d, .02); G.u = ((x-c)/N/r*2.0+vs[0]*1.15)*g; G.v = ((y-c)/N/r*2.0+vs[1]*1.15+.25)*g; G.w = ((z-c)/N/r*2.0+vs[2]*1.15)*g; A = []; Bk = []; E = soft_edge(S)
    for f in range(64):
        for q in range(2):
            src = np.clip(den, 0, 1)*.046*math.exp(-f/13); G.step(.62, src, 20, .22, .993); G.v += den*.010; den = G.adv(den, .62)
        den = den*(.994-.0004*f)-.0006*(f > 24); den = np.clip(den, 0, None); D = up(den[cr], S); kv = .145; L = six(D, kv); fx = NC/S; L[:4] = six_xy(D, kv*fx)   # y index grows upward
        Tv = L[4]; al = 1-np.exp(-kv*D.sum(0)); w = Tv*(1-np.exp(-kv*D)); ms = [.72*l+.28*np.sqrt(l) for l in L]; o = [(w*m).sum(0)/np.maximum(w.sum(0), 1e-4) for m in ms]
        fade = np.clip((64-f)/20, 0, 1)**.8; a = al*fade*E; k = lambda l: np.dstack([*(np.flipud(q) for q in l), np.flipud(a)]).astype(np.float32); A.append(k((o[0], o[2], o[4]))); Bk.append(k((o[1], o[3], o[5])))
    for nme, F in (('smoke_atlas', A), ('smoke_atlas_b', Bk)):
        T = atlas(F, S); T[..., :3] = bleed_cells(T[..., :3], T[..., 3], S); T[..., :3] = np.clip(T[..., :3], 0, 1)**(1/2.2); wr(nme, T)
def bleed_cells(c, a, S):
    o = c.copy()
    for r in range(8):
        for q in range(8):
            g = np.s_[r*S:r*S+S, q*S:q*S+S]; w = a[g][..., None]; b = c[g]*w; bb = cv2.GaussianBlur(b, (0, 0), 14); ww = cv2.GaussianBlur(w[..., 0], (0, 0), 14)[..., None]; m = (b.sum((0, 1))/max(w.sum(), 1e-3)); k = np.clip(w*12, 0, 1); fl = np.where(ww > .004, bb/np.maximum(ww, 1e-4), m); o[g] = c[g]*k+fl*(1-k)
    return o
def wr(n, T): b = np.clip(T*255+.5, 0, 255).astype(np.uint8); cv2.imwrite(f'{OUT}/{n}.png', b[..., [2, 1, 0, 3]] if b.ndim == 3 and b.shape[2] == 4 else b, [cv2.IMWRITE_PNG_COMPRESSION, 9]); print(n, b.shape, round(os.path.getsize(f'{OUT}/{n}.png')/1e6, 2), flush=True)
def fire_col(T):
    """temperature 0..1+ -> linear rgb emission (photographic look: deep red -> orange -> yellow white)"""
    T = np.clip(T, 0, 1.6); return np.stack([3.2*T**2.1, 1.75*T**3.3, .75*T**5.2], -1)
def explosion(N=120, S=256):
    cr = np.s_[:, :, :]
    G = Gas(N, N, N); z, y, x = np.meshgrid(*(np.arange(N, dtype=np.float32),)*3, indexing='ij'); c = N/2; rg = np.random.default_rng(4); n1 = noise3(N, N, N, 1.6, 2, 36, 11); n2 = noise3(N, N, N, 1.1, 5, 55, 12)
    den = np.zeros((N,)*3, np.float32); tmp = den.copy(); fuel = den.copy(); dirs = rg.normal(0, 1, (11, 3)); dirs[:, 1] = np.abs(dirs[:, 1])*.9-.2; dirs[:, [0, 2]] -= dirs[:, [0, 2]].mean(0); dirs /= np.linalg.norm(dirs, axis=1, keepdims=True); cy = c*.68
    blob = [(c+d[0]*N*.085*q, cy+d[1]*N*.085*q, c+d[2]*N*.085*q, N*r) for d, q, r in zip(dirs, rg.uniform(.5, 1.5, 11), rg.uniform(.050, .095, 11))]
    for bx, by, bz, r in blob: q = np.sqrt((x-bx)**2+(y-by)**2+(z-bz)**2); fuel = np.maximum(fuel, np.clip((r*(1+.32*n1)-q)/3, 0, 1))
    tmp = fuel*1.5; den = fuel*.5; r = np.sqrt((x-c)**2+(y-cy)**2+(z-c)**2)+1; g = np.clip(fuel*1.2, 0, 1); G.u = g*((x-c)/r*4.4+n2*.8); G.v = g*((y-cy)/r*4.4+1.0+np.roll(n2, 17, 0)*.8); G.w = g*((z-c)/r*4.4+np.roll(n2, 31, 1)*.8)
    for d in dirs[:8]:   # fast jets that become trailing fingers
        q = ((x-c)*d[0]+(y-cy)*d[1]+(z-c)*d[2])/r; m = np.clip((q-.965)/.03, 0, 1)*np.clip(1-r/(N*.16), 0, 1); s = 8.0; G.u += m*d[0]*s; G.v += m*d[1]*s; G.w += m*d[2]*s; tmp = np.maximum(tmp, m*1.35); den = np.maximum(den, m*.5)
    A = []; Ht = []; E = soft_edge(S)
    for f in range(64):
        sub = 3 if f < 36 else 2
        for q in range(sub):
            dt = .62 if f < 8 else .60; burn = np.minimum(fuel, .16*dt*(f*.1+1)); fuel -= burn; tmp += burn*1.25; den += burn*2.6; src = burn*1.7*max(0, 1-f/16)+np.clip(tmp-.3, 0, 1)*.060*math.exp(-f/8)
            G.step(dt, src, 20, .33 if f < 20 else .24, .988 if f < 10 else .993); G.v += dt*(tmp*.052+den*.0012*(f < 24)); tmp = G.adv(tmp, dt); den = G.adv(den, dt); fuel = G.adv(fuel, dt); tmp = np.clip(tmp-dt*(.009+.022*tmp**3+.005*(f > 14)), 0, 2)
        den = np.clip(den*(.996 if f < 26 else .990)-.0005*(f > 26), 0, None); D = up(den[cr], S); T = up(tmp[cr], S); kv = .16; Tv = np.exp(-(kv*(np.cumsum(D, 0)-D*.5))); w = Tv*(1-np.exp(-kv*(D+.35*T))); Lt = np.exp(-kv*.8*(np.flip(np.cumsum(np.flip(D, 1), 1), 1)-D*.5)); Lr = np.exp(-kv*.8*(np.flip(np.cumsum(np.flip(D, 2), 2), 2)-D*.5))
        heat = np.clip(T-.10, 0, None); em = fire_col(heat*.98); I = (em*(w[..., None])).sum(0)*3.1; lit = (w*(.35+.65*(.6*np.sqrt(Lt)+.4*Lt))).sum(0); lr = (w*Lr).sum(0); a = np.clip(1-np.exp(-kv*(D+.25*heat*3).sum(0)), 0, 1); glow = cv2.GaussianBlur(I, (0, 0), 7)*.10
        sm = (lit*.24+lr*.10)[..., None]*np.array([.62, .58, .55]); fade = np.clip((64-f)/18, 0, 1)**.9; col = I+glow+sm; aa = np.clip(a+glow.max(-1)*.6, 0, 1); aa *= fade*E; un = col/np.maximum(a, .05)[..., None]; Hn = np.clip((I.max(-1))/6, 0, 1)**.5; un = 1-np.exp(-un*np.array([1.05, 1.05, 1.05]))
        A.append(np.flipud(np.dstack([un, aa])).astype(np.float32)); Ht.append(np.flipud(Hn*fade).astype(np.float32))
    # keep the cloud centred: follow the centre of mass, then one common scale so that no frame touches its border
    cm = []; ext = []
    for a in A: w = a[..., 3]+1e-6; yy, xx = np.mgrid[0:S, 0:S]; cm.append(((w*xx).sum()/w.sum(), (w*yy).sum()/w.sum()))
    cm = np.array(cm); k5 = np.ones(9)/9; cm = np.stack([np.convolve(np.pad(cm[:, q], 4, 'edge'), k5, 'valid') for q in (0, 1)], 1); cm[:, 1] = cm[:, 1]*.6+cm[0, 1]*.4
    for a, m in zip(A, cm): yy, xx = np.nonzero(a[..., 3] > .035); ext.append(max(np.abs(xx-m[0]).max(), np.abs(yy-m[1]).max()))
    k = min(1.25, S*.475/max(ext)); print('extent', max(ext), 'scale', k, flush=True); W = lambda a, m: cv2.warpAffine(a, np.float32([[k, 0, S/2-k*m[0]], [0, k, S/2-k*m[1]]]), (S, S), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)); PM = [np.dstack([a[..., :3]*a[..., 3:], a[..., 3]]) for a in A]; A = [W(p, m) for p, m in zip(PM, cm)]; A = [np.dstack([p[..., :3]/np.maximum(p[..., 3:], 1e-3), p[..., 3]]) for p in A]; Ht = [W(h, m) for h, m in zip(Ht, cm)]
    T = atlas(A, S); T[..., :3] = np.clip(bleed_cells(T[..., :3], T[..., 3], S), 0, 1)**(1/2.2); wr('explosion_atlas', T); wr('explosion_heat', cv2.resize(atlas(Ht, S), (1024, 1024), interpolation=cv2.INTER_AREA))
def prev():
    o = []
    for n in ('smoke_atlas', 'explosion_atlas'):
        t = cv2.imread(f'{OUT}/{n}.png', -1).astype(np.float32)/255; c = t[..., :3]**2.2
        if n == 'smoke_atlas': c = (c[..., 2:3]*.55+c[..., 1:2]*.7+c[..., :1]*.22)*np.array([1.0, .95, .9])*.8
        bg = np.array([.60, .40, .22])[None, None]*np.ones_like(t[..., :3]); r = c*t[..., 3:]+bg*(1-t[..., 3:]); o.append(np.clip(r, 0, 1)**(1/2.2)*255)
    cv2.imwrite(SC+'/fluid.jpg', cv2.resize(np.hstack(o).astype(np.float32), (2400, 1200), interpolation=cv2.INTER_AREA).astype(np.uint8))
if __name__ == '__main__':
    for f in (sys.argv[1:] or ('smoke', 'explosion', 'prev')): globals()[f]()
