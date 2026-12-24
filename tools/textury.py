"""Kreslené bezešvé textury. Tahy štětcem podle cílového obrazu, pak tušové linky a světlé hrany.
Použití: python3 textury.py [název...]; výstup game/textures/*.png"""
import os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy import ndimage as nd
N = 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "textures")

def col(h): h = h.lstrip("#"); return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)])/255.
def noise(r, f, o=4, n=N, ax=1.0):
    """Periodický šum 0..1 ze spektra; f = počet vln na dlaždici, ax>1 protáhne podél x."""
    fy = np.fft.fftfreq(n)*n; fx = np.fft.rfftfreq(n)*n; k = np.hypot(fy[:, None], fx[None]*ax)
    a = sum(np.exp(-((k - f*2**i)/(f*2**i*.5))**2)*.55**i/(2**i) for i in range(o))
    x = np.fft.irfft2(np.fft.rfft2(r.standard_normal((n, n)))*a, (n, n)); lo, hi = np.percentile(x, (1, 99)); return np.clip((x-lo)/(hi-lo), 0, 1)
def blur(x, s): return nd.gaussian_filter(x, (s, s) + (0,)*(x.ndim-2), mode="wrap")
def ramp(v, *c):
    c = np.array([col(k) for k in c]); p = np.clip(v, 0, 1)*(len(c)-1); i = np.minimum(p.astype(int), len(c)-2); f = (p-i)[..., None]; return c[i]*(1-f) + c[i+1]*f
def voronoi(r, nx, ny, jit=.8, brick=False, warp=0):
    """Vrací (index buňky, vzdálenost k hranici v px, posun od středu)."""
    gx, gy = np.meshgrid(np.arange(nx), np.arange(ny)); sx, sy = N/nx, N/ny
    px = (gx + .5 + (gy % 2)*.5*brick + (r.random(gx.shape)-.5)*jit)*sx; py = (gy + .5 + (r.random(gx.shape)-.5)*jit)*sy
    P = np.stack([px.ravel(), py.ravel()], 1); y, x = np.mgrid[0:N, 0:N].astype(float)
    if warp: x = x + (noise(r, 6)-.5)*warp; y = y + (noise(r, 6)-.5)*warp
    from scipy.spatial import cKDTree
    Q = np.concatenate([P + (i*N, j*N) for i in (-1, 0, 1) for j in (-1, 0, 1)]); t = cKDTree(Q); q = np.stack([x.ravel(), y.ravel()], 1)
    d, i = t.query(q, 2); a, b = Q[i[:, 0]], Q[i[:, 1]]; m = (a+b)/2; e = b-a; L = np.linalg.norm(e, axis=1)
    edge = np.abs(((m-q)*e).sum(1)/L); off = (q-a).reshape(N, N, 2)
    return (i[:, 0] % len(P)).reshape(N, N), edge.reshape(N, N), off

_S = {}
def stamp(L, W, a, seed):
    k = (L, W, a, seed)
    if k not in _S:
        r = np.random.default_rng(seed); R = int(np.hypot(L, W)/2)+2; y, x = np.mgrid[-R:R+1, -R:R+1].astype(float); t = a*np.pi/16
        u = (x*np.cos(t)+y*np.sin(t))/(L/2); v = (-x*np.sin(t)+y*np.cos(t))/(W/2); v = v + .25*u*u*(1 if seed % 2 else -1)
        br = np.interp(v.ravel(), np.linspace(-1, 1, 24), nd.gaussian_filter1d(r.random(24), .8)).reshape(v.shape)  # štětiny
        end = np.interp(v.ravel(), np.linspace(-1, 1, 24), r.random(24)*.35).reshape(v.shape)
        m = np.clip((1-np.abs(v))*W*.35, 0, 1)*np.clip((1-end-np.abs(u))*L*.12, 0, 1); _S[k] = (R, m*(.55+.45*np.clip(br*1.6-.2, 0, 1)), (br-.5))
    return _S[k]
def paint(r, tgt, passes, flow=None, bristle=.10, jit=.035, op=.85):
    """passes: (počet, délka, šířka). flow = úhel v radiánech nebo None (náhodně)."""
    c = tgt.copy() if tgt.ndim == 3 else np.repeat(tgt[..., None], 3, 2); c = blur(c, 6)
    for n, L, W in passes:
        ys, xs = r.integers(0, N, n), r.integers(0, N, n)
        for y, x in zip(ys, xs):
            an = (r.random()*np.pi if flow is None else (flow[y, x] if isinstance(flow, np.ndarray) else flow) + r.normal(0, .22))
            R, m, b = stamp(int(L*r.choice((.7, 1, 1.25))), W, int(round(an*16/np.pi)) % 16, int(r.integers(4)))
            iy = np.arange(y-R, y+R+1) % N; ix = np.arange(x-R, x+R+1) % N; g = np.ix_(iy, ix)
            k = tgt[y, x] * (1 + r.normal(0, jit)) + r.normal(0, jit*.4, 3)
            A = (m*op)[..., None]; c[g] = c[g]*(1-A) + (k*(1 + b[..., None]*bristle*2))*A
    return c
def ink(r, img, d, w=2.2, colr="#3a2a35", a=.75, hi=.16, shade=.0):
    """d = vzdálenost od čáry v px. Tloušťka linky kolísá, vedle je světlá hrana."""
    v = noise(r, 9)*1.5 + .35; l = np.clip(w*v - d + .7, 0, 1)*a*np.clip(noise(r, 5)*2.2, .25, 1); dr = np.roll(np.roll(d, -5, 0), -4, 1)
    h = np.exp(-((dr - w*2.4)/2.6)**2)*hi*noise(r, 7); img = img*(1 - shade*np.exp(-d/14)[..., None]); img = img + h[..., None]; return img*(1-l[..., None]) + col(colr)*l[..., None]
def save(n, c, up=1):
    c = np.clip(c, 0, 1); Image.fromarray((c*255+.5).astype(np.uint8)).save(os.path.join(OUT, n + ".png"), optimize=True)
def neutral(c, mean=.86):
    """Převod na násobicí texturu: průměrný jas kolem mean."""
    return c*(mean/c.mean())

def t_trava(r):
    v = noise(r, 3)*.6 + noise(r, 10)*.4; c = ramp(v, "#4f9440", "#6bb04a", "#86c455", "#a6d565"); c = paint(r, c, [(2600, 90, 26), (7000, 46, 13), (9000, 26, 7)], flow=noise(r, 3)*3+.6, bristle=.09, jit=.05)
    for _ in range(150):  # trsy stébel
        x, y = r.integers(0, N, 2); k = col(r.choice(["#3f8238", "#b9e070", "#4b8f3f"]))
        for j in range(r.integers(3, 6)):
            a = r.normal(-np.pi/2, .45); L = r.integers(12, 30)
            for s in np.linspace(0, 1, L*2):
                px = int(x + j*5 + np.cos(a)*L*s + 5*s*s*(j-2)); py = int(y + np.sin(a)*L*s); w = int(round(2.4*(1-s)))
                g = np.ix_(np.arange(py-w, py+w+1) % N, np.arange(px-w, px+w+1) % N); c[g] = c[g]*.3 + k*.7
    return c
def t_lesni(r):
    v = noise(r, 4)*.6 + noise(r, 12)*.4; c = ramp(v, "#3c6a48", "#4f8450", "#6b9a55", "#8aa95a"); return paint(r, c, [(2600, 80, 26), (7000, 40, 14), (7000, 22, 8)], bristle=.1, jit=.06)
def t_cesta(r):
    v = noise(r, 4)*.6 + noise(r, 14)*.4; c = ramp(v, "#c08a5a", "#d6a36b", "#e6bd84", "#efcf9b"); c = paint(r, c, [(2400, 90, 30), (6000, 50, 15), (4000, 24, 8)], flow=noise(r, 2)*2, jit=.035)
    i, d, o = voronoi(r, 9, 9, .95); rad = r.uniform(8, 34, i.max()+1)*(r.random(i.max()+1) < .6); q = np.hypot(o[..., 0], o[..., 1]*1.35)*(1+.25*(noise(r, 12)-.5)); e = rad[i]-q; m = np.clip(e, 0, 1)[..., None]
    s = ramp(r.random(i.max()+1)[i]*.6 + .4*np.clip(.5-o[..., 1]/60, 0, 1), "#b38f79", "#cdb19a", "#ead9c2"); c = c*(1-m)+s*m; return ink(r, c, np.where(rad[i] > 0, np.abs(e), 99), 1.8, "#7a5140", .7, .1)
def t_skala(r):
    i, d, o = voronoi(r, 5, 6, .85, warp=46); g = r.random(i.max()+1)[i]; v = g*.45 + noise(r, 7)*.3 + np.clip(.5 - o[..., 1]/190, 0, 1)*.35; c = ramp(v, "#7d6a86", "#9b8399", "#bda1a8", "#dcc3b8", "#eedcc6")
    c = paint(r, c, [(2600, 70, 26), (7000, 44, 14), (6000, 24, 8)], flow=.4+noise(r, 2), jit=.035); i2, d2, _ = voronoi(r, 11, 12, .95, warp=60); d2 = np.where(noise(r, 4) > .62, d2, 99)
    return ink(r, ink(r, c, d, 3.2, "#4a3852", .85, .2, .16), d2, 1.3, "#5d4863", .5, .06)
def t_kamen(r):  # dlažba
    i, d, o = voronoi(r, 6, 6, .55, warp=20); g = r.random(i.max()+1)[i]; v = g*.6 + noise(r, 9)*.3 + np.clip(.3-o[..., 1]/260, 0, .3); c = ramp(v, "#8d90a6", "#a9a9b8", "#c7c2c6", "#e0d8d0"); c = paint(r, c, [(2400, 70, 26), (7000, 40, 13), (5000, 22, 8)], flow=.3, jit=.03)
    m = np.clip(5-d, 0, 1)[..., None]; c = c*(1-m) + col("#6d7a68")*m; return ink(r, c, np.abs(d-6), 2.0, "#454055", .8, .22, .06)
def t_cihla(r):
    y, x = np.mgrid[0:N, 0:N].astype(float); wx = x + (noise(r, 5)-.5)*16; wy = y + (noise(r, 5)-.5)*16; ry = np.floor(wy/128) % 8; ox = (wx + (ry % 2)*96) % N; bx = np.floor(ox/192.); bx = np.floor(ox/(N/5)); w = N/5
    dx = np.minimum(ox % w, w - ox % w); dy = np.minimum(wy % 128, 128 - wy % 128); d = np.minimum(dx, dy); g = r.random((8, 6))[ry.astype(int), bx.astype(int) % 5]; v = g*.6 + noise(r, 8)*.3 + (1-(wy % 128)/128)*.15; c = ramp(v, "#a19bb0", "#b9b2bf", "#d3cac9", "#e9dfd2")
    c = paint(r, c, [(2400, 70, 24), (7000, 42, 13), (5000, 22, 8)], flow=.1, jit=.03); m = np.clip(6-d, 0, 1)[..., None]; c = c*(1-m)+col("#8b839a")*m; return ink(r, c, np.abs(d-7), 2.2, "#4c4359", .85, .22, .06)
def t_snih(r):
    v = noise(r, 3)*.7 + noise(r, 9)*.3; c = ramp(v, "#c3d7f2", "#dce9fa", "#f2f7ff", "#ffffff"); return paint(r, c, [(2400, 110, 34), (5000, 60, 18), (2500, 28, 8)], flow=noise(r, 2)*1.5, jit=.012, bristle=.04)
def t_led(r):
    v = noise(r, 3)*.6 + noise(r, 7, ax=.4)*.4; c = ramp(v, "#6fb7e0", "#93d0ee", "#b9e6f7", "#e6fbff"); c = paint(r, c, [(2400, 120, 24), (5000, 70, 12)], flow=.8, jit=.02, bristle=.06); i, d, _ = voronoi(r, 4, 4, .95, warp=50); d = np.where(noise(r, 3) > .45, d, 99); return ink(r, c, d, 2.0, "#4a86bd", .6, .35)
def t_pisek(r):
    v = noise(r, 3)*.5 + noise(r, 5, ax=.25)*.5; c = ramp(v, "#dcb878", "#ecd093", "#f7e3ae", "#fdf1ca"); return paint(r, c, [(2400, 120, 28), (6000, 60, 13)], flow=.1+.4*noise(r, 2), jit=.02, bristle=.06)
def t_bahno(r):  # mokřad u mlýna
    v = noise(r, 4)*.6 + noise(r, 12)*.4; c = ramp(v, "#4d7a5d", "#66966a", "#86ad72", "#a9c281"); c = paint(r, c, [(2600, 90, 28), (7000, 44, 14), (5000, 24, 8)], flow=noise(r, 3)*2, jit=.05); return c
def t_jeskyne(r):
    v = noise(r, 4)*.5 + noise(r, 11)*.5; c = ramp(v, "#51507f", "#696596", "#847da9", "#a598b8"); c = paint(r, c, [(2600, 80, 28), (7000, 44, 14), (5000, 22, 8)], flow=noise(r, 3)*2, jit=.04); i, d, _ = voronoi(r, 7, 7, .95, warp=60); d = np.where(noise(r, 4) > .5, d, 99); return ink(r, c, d, 1.8, "#35325c", .6, .14)
def t_pernik(r):
    v = noise(r, 4)*.5 + noise(r, 16)*.5; c = ramp(v, "#b06a35", "#c67e43", "#d99655", "#e8ad6b"); c = paint(r, c, [(2600, 60, 24), (8000, 30, 12), (6000, 14, 7)], jit=.045)
    i, d, o = voronoi(r, 26, 26, .95); q = np.hypot(o[..., 0], o[..., 1]); rr = r.uniform(1.5, 5, i.max()+1)*(r.random(i.max()+1) < .5); m = np.clip(rr[i]-q, 0, 1)[..., None]*.6; return c*(1-m) + col("#8a4b24")*m
# násobicí textury pro modely
def t_drevo(r):
    y, x = np.mgrid[0:N, 0:N].astype(float); w = N/4; k = np.floor(x/w).astype(int); g = np.array([.45, .75, .3, .62])[k]; wx = x + (noise(r, 3, ax=.3)-.5)*8; dx = np.minimum(wx % w, w - wx % w); gr = noise(r, 26, 3, ax=.0001 + 0) if 0 else nd.gaussian_filter(r.standard_normal((N, N)), (90, 2.2), mode="wrap"); gr = (gr-gr.min())/np.ptp(gr)
    v = g*.45 + gr*.65; c = ramp(v, "#a98c78", "#cdb39b", "#e8d5bd", "#fbf0dc"); c = paint(r, c, [(2600, 130, 18), (7000, 90, 9)], flow=np.pi/2, jit=.03, bristle=.12)
    for _ in range(9):  # suky
        cx, cy = r.integers(0, N, 2); dy = (y-cy+N/2) % N - N/2; ddx = (x-cx+N/2) % N - N/2; q = np.hypot(ddx, dy*.55); c = ink(r, c, np.abs(q-12), 1.6, "#6d4c3f", .6, .0); c = ink(r, c, np.abs(q-5), 1.6, "#6d4c3f", .6, .0)
    return neutral(ink(r, c, dx, 3.4, "#5a4140", .9, .2, .1), .84)
def t_kura(r):
    y, x = np.mgrid[0:N, 0:N].astype(float); s = nd.gaussian_filter(r.standard_normal((N, N)), (70, 7), mode="wrap"); s = (s-np.percentile(s, 2))/(np.percentile(s, 98)-np.percentile(s, 2)); c = ramp(s, "#8f7774", "#c0a79a", "#e4d2bf", "#f7ecd9"); c = paint(r, c, [(2600, 110, 18), (7000, 60, 10)], flow=np.pi/2+.2*(noise(r, 4)-.5), jit=.04, bristle=.12); gx = np.abs(s-.33)/(np.abs(np.gradient(s, axis=1))+.004); return neutral(ink(r, c, gx, 2.0, "#5a4348", .75, .15), .84)
def t_listi(r):
    i, d, o = voronoi(r, 13, 15, .8, warp=30); g = r.random(i.max()+1)[i]; v = g*.45 + np.clip(.55 - o[..., 1]/70, 0, 1)*.55; c = ramp(v, "#93a59a", "#c0cdb4", "#e6ecc9", "#fffbdf"); c = paint(r, c, [(3000, 44, 22), (9000, 28, 12), (6000, 16, 7)], jit=.04)
    d = np.where(o[..., 1] > -8, d, 99); return neutral(ink(r, c, d, 2.0, "#4f6b62", .6, .14), .86)
def t_latka(r):
    y, x = np.mgrid[0:N, 0:N].astype(float); v = noise(r, 3)*.6 + .2*np.sin(x*2*np.pi/16) + .2*np.sin(y*2*np.pi/16) + .2; c = ramp(v, "#c9c2cc", "#e2dcdf", "#f5f0ea", "#ffffff"); return neutral(paint(r, c, [(2400, 80, 24), (5000, 36, 10)], flow=.8, jit=.02, bristle=.07), .9)
def t_srst(r):
    v = noise(r, 5)*.6 + noise(r, 14)*.4; c = ramp(v, "#bdb0b2", "#ddd2cb", "#f3ebdf", "#ffffff"); return neutral(paint(r, c, [(2600, 50, 12), (14000, 34, 6)], flow=np.pi/2+(noise(r, 3)-.5)*1.4, jit=.045, bristle=.14), .88)
def t_hladka(r):
    v = noise(r, 3)*.7 + noise(r, 8)*.3; c = ramp(v, "#d8d0d6", "#ebe5e4", "#f8f3ec", "#ffffff"); return neutral(paint(r, c, [(2400, 110, 34), (3500, 60, 18)], flow=noise(r, 2)*2, jit=.015, bristle=.05), .92)
def t_kov(r):
    v = noise(r, 3, ax=.3)*.6 + noise(r, 9, ax=.4)*.4; c = ramp(v, "#b3b6c6", "#d6d8df", "#f1f0ec", "#ffffff"); c = paint(r, c, [(2400, 130, 26), (4000, 80, 10)], flow=.5, jit=.03, bristle=.12); i, d, _ = voronoi(r, 5, 5, .95); d = np.where(noise(r, 6) > .72, d, 99); return neutral(ink(r, c, d, 1.2, "#5c5a70", .45, .3), .88)
def t_tasky(r):  # střešní tašky (šupiny)
    y, x = np.mgrid[0:N, 0:N].astype(float); h, w = 128., 128.; best = None; c0 = np.zeros((N, N)); d0 = np.full((N, N), 99.); g = r.random((8, 8)); done = np.zeros((N, N), bool)
    for k in (1, 0):
        ry = np.floor(y/h).astype(int) - k + 1; ox = x + ((ry % 2)*w/2); cx = np.floor(ox/w).astype(int); u = (ox/w-cx-.5)*2; t = (y - (ry-1)*h)/h  # 0 nahoře šupiny
        e = (1.35-t) - .42*(1-np.sqrt(np.clip(1-u*u, 0, 1))) - .2; m = (e > 0) & ~done if k == 1 else ~done; v = g[ry % 8, cx % 8]*.5 + .5*np.clip(1.1-t*.6, 0, 1)*.8 + noise(r, 8)*.15; c0 = np.where(m, v, c0); d0 = np.where(m, np.minimum(np.abs(e)*h, np.where(k == 1, 99, (1-np.abs(u))*w/2)), d0); done |= m
    c = ramp(c0, "#a69aa3", "#cdc1c0", "#eadfd4", "#fffaf0"); c = paint(r, c, [(5000, 40, 16), (8000, 26, 9)], flow=np.pi/2, jit=.03); return neutral(ink(r, c, d0, 2.6, "#54414c", .85, .2, .1), .84)
def t_papir(r):
    v = noise(r, 30, 3)*.5 + noise(r, 120, 2)*.5; f = nd.gaussian_filter(r.standard_normal((N, N)), (1.0, 6), mode="wrap") + nd.gaussian_filter(r.standard_normal((N, N)), (6, 1.0), mode="wrap"); f /= np.abs(f).max(); g = .955 + (v-.5)*.07 + f*.05 + (noise(r, 3)-.5)*.025; return np.stack([g, g*.992, g*.965], 2)
def t_sum(r): return np.stack([noise(r, 4), noise(r, 12), noise(r, 40)], 2)
def t_srafa(r):  # tužková šrafa: R = řídká, G = hustá, B = tahy tužkou
    y, x = np.mgrid[0:N, 0:N].astype(float); o = []
    for per, ang, th in ((32, 1, .35), (16, -1, .4)):
        ph = (x + ang*y)/per*2*np.pi*1.0 + (noise(r, 4)-.5)*3; o.append(np.clip((np.sin(ph)-th)*2.2, 0, 1)*np.clip(noise(r, 18)*1.8, .2, 1))
    o.append(noise(r, 60, 3)); return np.stack(o, 2)
T = {k[2:]: v for k, v in globals().items() if k.startswith("t_")}
def run(n):
    save(n, T[n](np.random.default_rng(abs(hash_(n))))); return n
def hash_(s): return sum(ord(c)*31**i for i, c in enumerate(s)) % 99991
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with Pool(4) as p:
        for n in p.imap_unordered(run, sys.argv[1:] or list(T)): print(n, flush=True)
