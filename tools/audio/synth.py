"""Syntéza: motory (sled zážehů po válcích), kruhové šumy, tóny. Vše periodické v délce smyčky, takže bez spoje."""
from dsp import *
def cconv(x, h):
    n = len(x); H = np.zeros(n); m = min(n, len(h)); H[:m] = h[:m]
    return np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(H), n)
def cnoise(T, shape):
    """Kruhový šum; shape(f) = amplituda spektra."""
    n = int(T*SR); f = np.fft.rfftfreq(n, 1/SR); X = np.fft.rfft(rng.standard_normal(n))*shape(np.maximum(f, 1)); x = np.fft.irfft(X, n); return x/np.sqrt(np.mean(x**2))
def band(lo, hi, tilt=0, o=2):
    return lambda f: (f/1000)**(tilt/6.02) / np.sqrt(1+(lo/f)**(2*o)) / np.sqrt(1+(f/hi)**(2*o))
def ceq(x, *pts):
    """Kruhový ekvalizér: body (Hz, dB)."""
    n = len(x); f = np.maximum(np.fft.rfftfreq(n, 1/SR), 10); p = sorted(pts)
    g = np.interp(np.log(f), np.log([a for a, _ in p]), [b for _, b in p]); return np.fft.irfft(np.fft.rfft(x)*10**(g/20), n)
def wobble(T, depth, k=(1, 2, 3, 5, 7)):
    t = np.arange(int(T*SR))/SR; return depth*sum(np.sin(2*np.pi*q*t/T + rng.uniform(0, 6.28))/np.sqrt(len(k)) for q in k)
def engine(rpm, cyl, blades, gear=1.0, T=8., rough=.12, prop=.5, noise=.35, drive=1.5, res=((140, .5), (330, .35), (720, .18)), bright=2500):
    n = int(T*SR); t = np.arange(n)/SR; cyc = max(1, round(rpm/120*T)); fc = cyc/T      # celý počet dvouotáček
    ph = fc*t + np.cumsum(wobble(T, .0025))*fc/SR; ph -= wobble(T, 0)[0]
    N = cyc*cyl; pos = np.interp((np.arange(N))/cyl, ph, np.arange(n))
    cg = 1 + rough*rng.standard_normal(cyl); cd = .0006*rough/.12*rng.standard_normal(cyl)*SR*.6; out = np.zeros(n)
    for bank in range(2):
        imp = np.zeros(n)
        for k in range(bank, N, 2):
            c = k % cyl; p = pos[k] + cd[c] + rng.normal(0, .00012*SR); g = cg[c]*(1 + .35*rough*rng.standard_normal())
            i = int(np.floor(p)); a = p - i; imp[i % n] += g*(1-a); imp[(i+1) % n] += g*a
        m = int(.09*SR); tk = np.arange(m)/SR; h = np.exp(-tk/.0011) - .55*np.exp(-tk/.0045)
        for f, a in res: h = h + a*np.exp(-tk/.012)*np.sin(2*np.pi*f*(1+.07*bank)*tk)
        h += .10*rng.standard_normal(m)*np.exp(-tk/.006); out += cconv(imp, h)
    out /= np.sqrt(np.mean(out**2)); out = np.tanh(out*drive*.6)/np.tanh(drive*.6)
    bf = max(1, round(blades*gear*rpm/60*T))/T; bph = 2*np.pi*bf*(t + np.cumsum(wobble(T, .0025))/SR); pr = sum(np.cos(h*bph + .7*h*h)/h**1.15 for h in range(1, 14)); pr /= np.sqrt(np.mean(pr**2))
    air = cnoise(T, band(180, bright, -3))*(1 + .7*np.cos(bph))/1.2
    y = out*(1-.3*prop) + prop*pr + noise*air
    return ceq(y, (20, -18), (35, -4), (60, 0), (2000, 0), (6000, -8), (16000, -26))/np.sqrt(np.mean(y**2))
def place(dst, x, at, g=1.0):
    """Přimíchá x do kruhového pole od času at."""
    i = (int(at*SR) + np.arange(len(x))) % len(dst); np.add.at(dst, i, x*g); return dst
def verb(x, T=1.2, mix=.25, hi=5000, seed=3):
    r = np.random.default_rng(seed); n = int(T*SR); h = r.standard_normal(n)*np.exp(-np.linspace(0, 6.9, n)); h = bp(h, 200, hi); h /= np.sqrt(np.sum(h**2))
    y = np.concatenate([x, np.zeros(n)]); return y + mix*S.fftconvolve(y, h)[:len(y)]
def tone(f, d, partials=((1, 1, 1),), a=.003, dec=.25, fm=0):
    """partials: (násobek, amplituda, poměr doznívání)."""
    t = np.arange(int(d*SR))/SR; y = sum(A*np.sin(2*np.pi*f*m*t + fm*np.sin(2*np.pi*f*m*2*t)*np.exp(-t/.04))*np.exp(-t/(dec*q)) for m, A, q in partials)
    return y*np.minimum(1, t/a)
GLASS = ((1, 1, 1), (2.0, .35, .6), (3.0, .16, .4), (4.17, .10, .25), (6.8, .05, .12))
BRASS = tuple((k, k**-1.1, 1) for k in range(1, 12))
