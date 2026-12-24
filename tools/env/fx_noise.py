"""Water normals (FFT ocean spectrum), foam, cloud noise volumes, blue noise, screen-space lens textures."""
import sys, os, math, numpy as np, numba as nb, cv2
nb.set_num_threads(2); cv2.setNumThreads(2); OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/textures')
wr = lambda n, a: (cv2.imwrite(f'{OUT}/{n}', a, [cv2.IMWRITE_PNG_COMPRESSION, 9]), print(n, a.shape, round(os.path.getsize(f'{OUT}/{n}')/1e6, 2), flush=True))
u8 = lambda x: np.clip(x*255+.5, 0, 255).astype(np.uint8)
def ocean(N, L, U, wdir, seed, lo, hi, choppy=1.2, spread=2., t=0):
    """directional JONSWAP-like spectrum on an L-metre periodic patch -> height, slopes (with choppy displacement folded in), jacobian"""
    r = np.random.default_rng(seed); k1 = np.fft.fftfreq(N, L/N)*2*math.pi; kx, ky = np.meshgrid(k1, k1); k = np.hypot(kx, ky); k[0, 0] = 1; g = 9.81; w = np.sqrt(g*k); wp = .855*g/U
    S = .0081*g*g/w**5*np.exp(-1.25*(wp/w)**4)*3.3**np.exp(-((w-wp)**2)/(2*(.08*wp)**2)); th = np.arctan2(ky, kx)-wdir; D = np.abs(np.cos(th/2))**(2*spread)+.12
    P = S*D*.5*np.sqrt(g/k)/k*(2*math.pi/L)**2*np.exp(-(k*.002)**2); P[(k < 2*math.pi/L*lo) | (k > 2*math.pi/L*hi)] = 0; P[0, 0] = 0
    h0 = (r.standard_normal((N, N))+1j*r.standard_normal((N, N)))*np.sqrt(P/2); H = h0*np.exp(1j*w*t)*N*N; f = lambda A: np.fft.ifft2(A).real
    h = f(H); dx = f(-1j*kx/k*H)*choppy; dy = f(-1j*ky/k*H)*choppy; yy, xx = np.meshgrid(np.arange(N), np.arange(N), indexing='ij'); s = N/L
    def w_(a): b = np.pad(a, 64, 'wrap').astype(np.float32); return cv2.remap(b, (np.mod(xx-dx*s, N)+64).astype(np.float32), (np.mod(yy-dy*s, N)+64).astype(np.float32), cv2.INTER_CUBIC)
    sx, sy = w_(f(1j*kx*H)), w_(f(1j*ky*H)); J = (1+f(kx*kx/k*H)*choppy)*(1+f(ky*ky/k*H)*choppy); return w_(h), sx, sy, w_(J)
def water():
    for n, L, U, d, s, lo, hi, g in (('water_normal_a.png', 60, 6.5, .35, 3, 2, 400, 1.), ('water_normal_b.png', 14, 3.2, -.5, 8, 2, 500, 1.1)):
        h, sx, sy, J = ocean(1024, L, U, d, s, lo, hi); q = np.stack([-sx*g, sy*g, np.ones_like(sx)], -1); q /= np.linalg.norm(q, axis=-1, keepdims=True); hh = np.clip((h-h.mean())/(6*h.std())+.5, 0, 1); print(n, 'rms slope', np.sqrt((sx**2+sy**2).mean()))
        wr(n, np.dstack([u8(hh), u8(q[..., 2]*.5+.5), u8(q[..., 1]*.5+.5), u8(q[..., 0]*.5+.5)])[..., [1, 2, 3, 0]])
@nb.njit(cache=True, parallel=True, fastmath=True)
def worley3(N, F, pts, out):
    """1-F1 distance, tiling; pts (F,F,F,3)"""
    for z in nb.prange(N):
        for y in range(N):
            for x in range(N):
                px, py, pz = (x+.5)/N*F, (y+.5)/N*F, (z+.5)/N*F; ix, iy, iz = int(px), int(py), int(pz); m = 9.
                for k in range(-1, 2):
                    for j in range(-1, 2):
                        for i in range(-1, 2):
                            p = pts[(iz+k) % F, (iy+j) % F, (ix+i) % F]; d = (ix+i+p[0]-px)**2+(iy+j+p[1]-py)**2+(iz+k+p[2]-pz)**2
                            if d < m: m = d
                out[z, y, x] = 1-min(1., math.sqrt(m))
@nb.njit(cache=True, parallel=True, fastmath=True)
def perlin3(N, F, G, out):
    for z in nb.prange(N):
        for y in range(N):
            for x in range(N):
                px, py, pz = (x+.5)/N*F, (y+.5)/N*F, (z+.5)/N*F; ix, iy, iz = int(px), int(py), int(pz); fx, fy, fz = px-ix, py-iy, pz-iz
                ux, uy, uz = fx*fx*fx*(fx*(fx*6-15)+10), fy*fy*fy*(fy*(fy*6-15)+10), fz*fz*fz*(fz*(fz*6-15)+10); s = 0.
                for k in range(2):
                    for j in range(2):
                        for i in range(2):
                            g = G[(iz+k) % F, (iy+j) % F, (ix+i) % F]; s += (g[0]*(fx-i)+g[1]*(fy-j)+g[2]*(fz-k))*(ux if i else 1-ux)*(uy if j else 1-uy)*(uz if k else 1-uz)
                out[z, y, x] = s
def W(N, F, seed): o = np.zeros((N,)*3, np.float32); worley3(N, F, np.random.default_rng(seed).random((F, F, F, 3)).astype(np.float32), o); return o
def Pn(N, F, seed): g = np.random.default_rng(seed).standard_normal((F, F, F, 3)); g /= np.linalg.norm(g, axis=-1, keepdims=True); o = np.zeros((N,)*3, np.float32); perlin3(N, F, g.astype(np.float32), o); return o
def wf(N, F, s): return W(N, F, s)*.625+W(N, F*2, s+1)*.25+W(N, F*4, s+2)*.125
rm = lambda x, a, b, c, d: c+(x-a)/(b-a)*(d-c)
def clouds():
    N = 128; p = sum(Pn(N, 4*2**i, 40+i)*.5**i for i in range(5)); p = np.clip((p-p.min())/np.ptp(p)*1.25-.12, 0, 1); p = np.abs(p*2-1)*.35+p*.65; p = (p-p.min())/np.ptp(p)
    w0 = wf(N, 4, 10); pw = np.clip(rm(p, 0, 1, w0*.92, 1), 0, 1); st = lambda x: np.clip((x-np.percentile(x, .3))/(np.percentile(x, 99.7)-np.percentile(x, .3)), 0, 1)
    v = np.stack([st(pw), st(wf(N, 6, 20)), st(wf(N, 12, 24)), st(wf(N, 22, 28))], -1); u8(v).tofile(OUT+'/cloud_shape_128.bin')
    n = 32; d = np.stack([st(wf(n, 2, 31)), st(wf(n, 4, 34)), st(W(n, 8, 37)*.7+W(n, 16, 38)*.3), st(Pn(n, 4, 39)+Pn(n, 8, 41)*.5)], -1); u8(d).tofile(OUT+'/cloud_detail_32.bin'); print('clouds', [os.path.getsize(OUT+f'/{f}.bin') for f in ('cloud_shape_128', 'cloud_detail_32')])
    cv2.imwrite(os.environ.get('ENV_SCRATCH', '/tmp/claude-0/s/607502375828/scratchpad/env')+'/clouds.jpg', np.vstack([np.hstack([np.tile(u8(v[40, ..., i]), (2, 2)) for i in range(4)]), np.hstack([cv2.resize(np.tile(u8(d[10, ..., i]), (2, 2)), (256, 256)) for i in range(4)])]))
@nb.njit(cache=True, fastmath=True)
def _add(E, x, y, G, s):
    n = E.shape[0]
    for j in range(n):
        for i in range(n): E[j, i] += s*G[(j-y) % n, (i-x) % n]
@nb.njit(cache=True)
def voidcluster(n, init, G):
    B = init.copy(); E = np.zeros((n, n), np.float32); R = np.zeros((n, n), np.int32); ys, xs = np.nonzero(B)
    for i in range(len(ys)): _add(E, xs[i], ys[i], G, 1.)
    def ext(E, B, v, big):
        bx = by = 0; b = -1e30 if big else 1e30
        for j in range(n):
            for i in range(n):
                if B[j, i] == v and ((E[j, i] > b) if big else (E[j, i] < b)): b = E[j, i]; bx, by = i, j
        return bx, by
    while True:
        x, y = ext(E, B, 1, True); B[y, x] = 0; _add(E, x, y, G, -1.); x2, y2 = ext(E, B, 0, False); B[y2, x2] = 1; _add(E, x2, y2, G, 1.)
        if x2 == x and y2 == y: break
    c = B.sum(); B1 = B.copy(); E1 = E.copy()
    for r in range(c-1, -1, -1): x, y = ext(E1, B1, 1, True); B1[y, x] = 0; _add(E1, x, y, G, -1.); R[y, x] = r
    for r in range(c, n*n): x, y = ext(E, B, 0, False); B[y, x] = 1; _add(E, x, y, G, 1.); R[y, x] = r
    return R
def blue():
    n = 128; q = np.minimum(np.arange(n), n-np.arange(n)); G = np.exp(-(q[:, None]**2+q[None]**2)/(2*1.9**2)).astype(np.float32); ch = []
    for s in (1, 2): r = np.random.default_rng(s); b = np.zeros(n*n, np.int32); b[r.permutation(n*n)[:n*n//10]] = 1; ch.append((voidcluster(n, b.reshape(n, n), G)/(n*n)*256).astype(np.uint8))
    wr('blue_noise_128.png', np.dstack([np.roll(ch[0], (37, 61), (0, 1)), ch[1], ch[0], np.roll(ch[1], (61, 37), (0, 1))]))
def tn(N, beta, lo, hi, seed, ax=1, ay=1):
    f = np.fft.fftfreq(N)*N; k = np.hypot(f*ax, f[:, None]*ay); A = np.where((k >= lo) & (k <= hi), np.maximum(k, 1e-3)**(-beta/2-.5), 0); o = np.fft.ifft2(np.fft.fft2(np.random.default_rng(seed).standard_normal((N, N)))*A).real; return ((o-o.mean())/o.std()).astype(np.float32)
def pw(a, dx, dy):
    N = a.shape[0]; y, x = np.meshgrid(np.arange(N), np.arange(N), indexing='ij'); b = np.pad(a, 200, 'wrap'); return cv2.remap(b, (np.mod(x+dx, N)+200).astype(np.float32), (np.mod(y+dy, N)+200).astype(np.float32), cv2.INTER_LINEAR)
@nb.njit(cache=True, parallel=True, fastmath=True)
def worley2(N, F, P, o1, o2):
    for y in nb.prange(N):
        for x in range(N):
            px, py = (x+.5)/N*F, (y+.5)/N*F; ix, iy = int(px), int(py); a = b = 9.
            for j in range(-2, 3):
                for i in range(-2, 3):
                    p = P[(iy+j) % F, (ix+i) % F]; d = math.sqrt((ix+i+p[0]-px)**2+(iy+j+p[1]-py)**2)
                    if d < a: b = a; a = d
                    elif d < b: b = d
            o1[y, x] = a; o2[y, x] = b
def w2(N, F, s): a = np.zeros((N, N), np.float32); b = a.copy(); worley2(N, F, np.random.default_rng(s).random((F, F, 2)).astype(np.float32), a, b); return a, b
def foam():
    N = 1024; wx, wy = tn(N, 2.4, 1, 40, 1)*26, tn(N, 2.4, 1, 40, 2)*26; o = np.zeros((N, N), np.float32)
    # bubble rafts: webs at several scales, torn by warping, gated by a patchy mask
    m = np.clip(pw(tn(N, 1.8, 2, 40, 3), wx, wy)*.45+.55, 0, 1)
    for F, a in ((14, .9), (31, .8), (70, .6), (150, .45)):
        d1, d2 = w2(N, F, F); e = pw(np.exp(-((d2-d1)*6.5)**1.2), wx, wy); o = np.maximum(o, e*a*np.clip(m*1.6-.25+.25*(F > 40), 0, 1))
    o = np.clip(o*1.25-.12+np.clip(m-.75, 0, 1)*1.6*(.6+.4*pw(1-w2(N, 200, 9)[0], wx, wy)), 0, 1)**1.15; o *= .85+.15*tn(N, 0, 100, 512, 5).clip(-1, 1); wr('foam.png', u8(np.clip(o, 0, 1)))
def lens():
    H, Wd = 1080, 1920; r = np.random.default_rng(2); o = np.zeros((H, Wd), np.float32)
    def blob(x, y, R, a, soft):
        q = int(R*(1+soft)+3); x0, x1, y0, y1 = max(0, x-q), min(Wd, x+q), max(0, y-q), min(H, y+q)
        if x1 <= x0 or y1 <= y0: return
        yy, xx = np.mgrid[y0:y1, x0:x1]; d = np.hypot(xx-x, yy-y)/R; th = np.arctan2(yy-y, xx-x); d = d*(1+.06*np.sin(th*3+x)+.04*np.sin(th*5+y)); f = np.clip((1+soft-d)/(soft+.02), 0, 1); o[y0:y1, x0:x1] += a*f*(.75+.5*np.clip(d, 0, 1)**4)
    for _ in range(420): blob(int(r.integers(Wd)), int(r.integers(H)), float(r.exponential(9)+2), float(r.uniform(.02, .13)), float(r.uniform(.05, .7)))
    for _ in range(26): blob(int(r.integers(Wd)), int(r.integers(H)), float(r.uniform(35, 120)), float(r.uniform(.02, .06)), .5)
    sm = cv2.resize(tn(1024, 2.2, 1, 200, 7, .25, 1), (Wd, H)); sm2 = cv2.resize(tn(1024, 2.6, 1, 30, 8), (Wd, H)); o += np.clip(sm*.35+sm2*.6-.35, 0, 2)*.05; s = np.zeros_like(o)
    for _ in range(70): x, y = r.integers(Wd), r.integers(H); a = r.uniform(0, 6.28); l = r.uniform(20, 200); c = r.normal(0, .3); p = [(int((x+math.cos(a+c*t)*l*t)*8), int((y+math.sin(a+c*t)*l*t)*8)) for t in np.linspace(0, 1, 14)]; cv2.polylines(s, [np.array(p)], False, float(r.uniform(.05, .2)), 1, cv2.LINE_AA, 3)
    o = cv2.GaussianBlur(np.clip(o+s, 0, 1), (0, 0), .8); c = np.dstack([o*.93, o*.98, o]); wr('lens_dirt.png', u8(np.clip(c*1.6, 0, 1)))
def frost():
    """ice crystals: competitive anisotropic growth from the borders (dendrites) -> A coverage, RG normal, B thickness"""
    H, Wd = 1080, 1920; r = np.random.default_rng(4); o = np.zeros((H, Wd), np.float32)
    def dend(x, y, a, L, w, dep, k):
        n = int(L/6); q = [(x, y)]
        for i in range(n): a += r.normal(0, .035); x += math.cos(a)*6; y += math.sin(a)*6; q.append((x, y))
        for i in range(n):
            f = 1-i/n; cv2.line(o, (int(q[i][0]*8), int(q[i][1]*8)), (int(q[i+1][0]*8), int(q[i+1][1]*8)), k*(.45+.55*f), max(1, int(w*f)), cv2.LINE_AA, 3)
            if dep < 3 and i % 2 == 1:
                for sg in (-1, 1):
                    if r.random() < .82: dend(q[i][0], q[i][1], a+sg*1.047+r.normal(0, .05), L*(.42 if dep else .30)*f*r.uniform(.5, 1.1)+4, w*.55, dep+1, k*.88)
    P = 2*(H+Wd)
    for i in range(120):
        s = (i+r.random())/120*P; x, y, a = (s, 0, math.pi/2) if s < Wd else (Wd, s-Wd, math.pi) if s < Wd+H else (s-Wd-H, H, -math.pi/2) if s < 2*Wd+H else (0, s-2*Wd-H, 0); cor = min(math.hypot(x-cx, y-cy) for cx in (0, Wd) for cy in (0, H)); dend(x, y, a+r.normal(0, .5), r.uniform(120, 330)+260*math.exp(-cor/260), r.uniform(2, 4), 0, r.uniform(.6, 1))
    yy, xx = np.mgrid[:H, :Wd]; e = np.minimum(np.minimum(xx, Wd-xx), np.minimum(yy, H-yy)).astype(np.float32); nz = cv2.resize(tn(1024, 1.8, 2, 400, 6), (Wd, H)); vig = np.clip(1-(e+nz*28)/260, 0, 1); hz = cv2.resize(np.clip(.6+.4*tn(1024, .8, 60, 512, 9), 0, 1.5), (Wd, H))
    a = np.clip(o*np.clip(vig*2.2, 0, 1)+vig**2.2*.75*hz, 0, 1); h = cv2.GaussianBlur(a, (0, 0), 1.1); gx = cv2.Sobel(h, cv2.CV_32F, 1, 0)*1.3; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1)*1.3; n = np.dstack([-gx, gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=-1, keepdims=True); wr('ice_frost.png', np.dstack([u8(h), u8(n[..., 1]*.5+.5), u8(n[..., 0]*.5+.5), u8(a)]))
def rain():
    """tileable drops on glass: RG normal, B drop id/phase (for animated drying), A mask"""
    N = 1024; r = np.random.default_rng(6); h = np.zeros((N, N), np.float32); idm = np.zeros((N, N), np.float32); P = []
    for R0, cnt in ((34, 26), (20, 90), (10, 420), (5, 1500), (2.6, 3200)):
        for _ in range(cnt):
            for _t in range(12):
                x, y = r.random(2)*N; R = R0*r.uniform(.7, 1.25)
                if R0 < 5 or all(math.hypot(min(abs(x-a), N-abs(x-a)), min(abs(y-b), N-abs(y-b))) > (R+c)*1.05 for a, b, c in P): break
            else: continue
            if R0 >= 5: P.append((x, y, R))
            q = int(R*1.8+2); yy, xx = np.mgrid[-q:q+1, -q:q+1].astype(np.float32); p1, p2 = r.uniform(0, 6.28, 2); th = np.arctan2(yy, xx); el = 1+.18*min(1, R/20); d = np.hypot(xx, yy/el*(1-.12*np.sign(yy)*min(1, R/20)))/R*(1+.07*np.sin(2*th+p1)+.05*np.sin(3*th+p2)); s = np.clip(1-d**2.4, 0, 1)**.55*R*.55; ix = np.mod(np.arange(int(x)-q, int(x)+q+1), N); iy = np.mod(np.arange(int(y)-q, int(y)+q+1), N); g = np.ix_(iy, ix); mk = s > h[g]; t = h[g]; t[mk] = s[mk]; h[g] = t; t = idm[g]; t[mk] = r.uniform(.05, 1); idm[g] = t
    hp = np.pad(h, 4, 'wrap'); gx = cv2.Sobel(hp, cv2.CV_32F, 1, 0, scale=.125)[4:-4, 4:-4]; gy = cv2.Sobel(hp, cv2.CV_32F, 0, 1, scale=.125)[4:-4, 4:-4]; n = np.dstack([-gx, gy, np.ones_like(gx)*.9]); n /= np.linalg.norm(n, axis=-1, keepdims=True); a = np.clip(h/1.2, 0, 1); wr('rain_drops_normal.png', np.dstack([u8(idm), u8(n[..., 1]*.5+.5), u8(n[..., 0]*.5+.5), u8(a)]))
def flash():
    N = 512; yy, xx = (np.mgrid[:N, :N]+.5)/N*2-1; r = np.random.default_rng(3); d = np.hypot(xx, yy); th = np.arctan2(yy, xx); nz = tn(N, 1.6, 2, 120, 1)*.5; I = np.exp(-(d*7)**1.3)*3
    for k in range(9): a = k*2*math.pi/9+r.normal(0, .18); L = r.uniform(.45, .92); w = r.uniform(.05, .10); u = xx*math.cos(a)+yy*math.sin(a); v = -xx*math.sin(a)+yy*math.cos(a)+nz*.018*(1+u); q = np.clip(u/L, 0, 1); I += np.where(u > 0, np.exp(-(v/(w*(q*(1-q)*2.2+.10*(1-q)+.01)+.002))**2)*(1-q)**1.1*1.5, 0)
    I *= np.clip(1.15+.35*nz, 0, 2); I = np.clip(I-.015, 0, None)*np.clip((1-d)*5, 0, 1); c = np.dstack([1-np.exp(-I*3.2), 1-np.exp(-I*1.55), 1-np.exp(-I*.55)]); a = 1-np.exp(-I*3); m = np.maximum(c.max(-1, keepdims=True), 1e-3); wr('muzzle_flash.png', np.dstack([u8((c/m*np.clip(m*1.2, 0, 1)**.3)**(1/2.2))[..., ::-1], u8(a)]))
    N = 128; yy, xx = (np.mgrid[:N, :N]+.5)/N*2-1; d = np.hypot(xx, yy); I = np.exp(-(d*9)**2)*4+np.exp(-(d*3.4)**1.2)*.55+np.exp(-(xx*22)**2-np.abs(yy*2.8))*.5+np.exp(-(yy*22)**2-np.abs(xx*2.8))*.5; I *= np.clip((1-d)*3, 0, 1); c = np.dstack([1-np.exp(-I*3), 1-np.exp(-I*1.7), 1-np.exp(-I*.8)]); m = c.max(-1, keepdims=True).clip(1e-3); wr('spark.png', np.dstack([u8((c/m)**(1/2.2))[..., ::-1], u8(1-np.exp(-I*2.2))]))
if __name__ == '__main__':
    for f in (sys.argv[1:] or 'water clouds blue foam lens frost rain flash'.split()): globals()[f]()
