"""Společné funkce zvuku: načtení zdrojů, filtry, hlasitost, smyčky, tóny, export."""
import functools, json, os, subprocess, tempfile
import numpy as np, soundfile as sf, pyloudnorm as pyln
from scipy import signal as S
SR = 44100
KOREN = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
AUDIO = os.path.join(KOREN, "game", "audio")
TMP = os.environ.get("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk"))  # stažené zdroje a modely, nepatří do repozitáře
rng = np.random.default_rng(7)

def nacti(p, mono=False, ss=0, t=None):
    a = ["ffmpeg", "-v", "error", "-ss", str(ss)] + (["-t", str(t)] if t else []) + ["-i", p, "-f", "f32le", "-ar", str(SR), "-ac", "1" if mono else "2", "-"]
    x = np.frombuffer(subprocess.run(a, capture_output=True, check=True).stdout, np.float32).astype(np.float64)
    return x if mono else x.reshape(-1, 2)
@functools.lru_cache(32)
def _fs(i, mono): return nacti(f"{TMP}/fs/{i}.ogg", mono)
POUZITO = set()  # zdroje použité právě sestavovaným zvukem
def fs(i, ss=0, t=None, mono=True):
    """Zvuk z Freesoundu podle čísla."""
    POUZITO.add(f"fs:{i}"); return _fs(i, mono)[int(ss*SR):int((ss+t)*SR) if t else None].copy()

def bp(x, lo=None, hi=None, rad=2):
    n = SR / 2
    if lo: x = S.sosfiltfilt(S.butter(rad, lo/n, "high", output="sos"), x, axis=0)
    if hi and hi < n: x = S.sosfiltfilt(S.butter(rad, hi/n, "low", output="sos"), x, axis=0)
    return x
def eq(x, *body):
    """Hladký ekvalizér: body (Hz, dB)."""
    n = len(x); f = np.maximum(np.fft.rfftfreq(n, 1/SR), 10); p = sorted(body)
    g = 10**(np.interp(np.log(f), np.log([a for a, _ in p]), [b for _, b in p])/20)
    return np.fft.irfft(np.fft.rfft(x, axis=0)*(g if x.ndim == 1 else g[:, None]), n, axis=0)
def spicka(x, db=-3): return x * 10**(db/20) / (np.abs(x).max() + 1e-12)
def db(v): return 10**(v/20)
def lufs(x):
    y = x if len(x) >= .5*SR else np.concatenate([x]*int(np.ceil(.5*SR/len(x))))
    return pyln.Meter(SR).integrated_loudness(y)
def hlas_max(x):
    """Hlasitost nejsilnějších 100 ms (vážená podle K), vhodná pro krátké efekty."""
    m = x if x.ndim == 1 else x.mean(1)*np.sqrt(2)
    y = np.pad(m, (0, max(0, int(.1*SR)-len(m)))); y = bp(y, 90, 12000); y = y + .4*bp(y, 1500)
    w = int(.1*SR); c = np.cumsum(np.concatenate([[0], y*y])); return 10*np.log10((c[w:]-c[:-w]).max()/w + 1e-12)
def limit(x, strop=-1.0):
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    c = db(strop); a = np.abs(x) if x.ndim == 1 else np.abs(x).max(1)
    if a.max() <= c: return x
    g = np.minimum(1, c/np.maximum(a, 1e-9)); w = int(.004*SR); g = uniform_filter1d(minimum_filter1d(g, 2*w+1, mode="nearest"), w, mode="nearest")
    return np.clip(x*(g if x.ndim == 1 else g[:, None]), -c, c)
def hlasitost(x, cil, strop=-1.0):
    for _ in range(3): x = limit(x*db(cil-lufs(x)), strop)
    return x
def okraje(x, a=.002, b=.02):
    x = x.copy(); n = int(a*SR); m = min(int(b*SR), len(x)); e = (slice(None), None) if x.ndim == 2 else slice(None)
    if n: x[:n] *= (np.sin(np.linspace(0, np.pi/2, n))**2)[e]
    if m: x[-m:] *= (np.cos(np.linspace(0, np.pi/2, m))**2)[e]
    return x
def orez(x, prah=-46, pred=.004):
    a = np.abs(x) if x.ndim == 1 else np.abs(x).max(1); i = np.flatnonzero(a > a.max()*db(prah))
    if not len(i): return x
    return x[max(0, i[0]-int(pred*SR)):i[-1]+1]
def vyska(x, r):
    """Změna výšky převzorkováním (r > 1 výš a kratší)."""
    y = S.resample_poly(x, *_zlomek(1/r), axis=0); return y
def _zlomek(v):
    from fractions import Fraction
    f = Fraction(v).limit_denominator(400); return f.numerator, f.denominator
def nahodny(T): return rng.standard_normal(int(T*SR))
def smycka(x, xf=.5, shoda=True, okno=.05):
    """Bezešvá smyčka: konec se prolne do začátku; shoda = posun na nejlepší shodu fáze."""
    n = int(xf*SR); m = x if x.ndim == 1 else x.mean(1); L = len(x); r = 0
    if shoda:
        h = m[:n]; best = (-9, 0)
        for d in range(0, int(okno*SR), 2):
            s = m[L-n-d:L-d]; c = np.dot(h, s)/np.sqrt(np.dot(h, h)*np.dot(s, s)+1e-12)
            if c > best[0]: best = (c, d)
        r, d = best; x = x[:L-d]
    t = np.linspace(0, 1, n, endpoint=False); r = max(0, r); a, b = np.sin(t*np.pi/2), np.cos(t*np.pi/2); g = 1/np.sqrt(a*a + b*b + 2*r*a*b); a, b = a*g, b*g
    if x.ndim == 2: a, b = a[:, None], b[:, None]
    y = x[:-n].copy(); y[:n] = x[:n]*a + x[-n:]*b; return y
def kruh_sum(T, tvar):
    """Šum periodický v délce T; tvar(f) = amplituda spektra."""
    n = int(T*SR); f = np.fft.rfftfreq(n, 1/SR); x = np.fft.irfft(np.fft.rfft(rng.standard_normal(n))*tvar(np.maximum(f, 1)), n); return x/np.sqrt(np.mean(x**2))
def pasmo(lo, hi, sklon=0, o=2): return lambda f: (f/1000)**(sklon/6.02)/np.sqrt(1+(lo/f)**(2*o))/np.sqrt(1+(f/hi)**(2*o))
def vlneni(T, hloubka, k=(1, 2, 3, 5)):
    t = np.arange(int(T*SR))/SR; return hloubka*sum(np.sin(2*np.pi*q*t/T + rng.uniform(0, 6.28))/np.sqrt(len(k)) for q in k)
def dozvuk(x, T=1.0, mix=.18, hi=6000, seed=3, pre=.012, stereo=False):
    """Krátký teplý dozvuk společný všem kouzelným zvukům."""
    r = np.random.default_rng(seed); n = int(T*SR); ch = 2 if stereo else 1
    h = r.standard_normal((n, ch))*np.exp(-np.linspace(0, 6.9, n))[:, None]; h = bp(h, 250, hi); h /= np.sqrt((h**2).sum(0)); h = np.vstack([np.zeros((int(pre*SR), ch)), h])
    X = x[:, None] if x.ndim == 1 else x; X = np.vstack([X, np.zeros((len(h), X.shape[1]))]); d = X.mean(1)
    y = np.stack([S.fftconvolve(d, h[:, c])[:len(X)] for c in range(ch)], 1)*mix; y = X + y; return y if stereo else y[:, 0]
def sweep(f0, f1, T, tvar="exp", harm=((1, 1),)):
    """Klouzavý tón."""
    t = np.linspace(0, 1, int(T*SR), endpoint=False); f = f0*(f1/f0)**t if tvar == "exp" else f0 + (f1-f0)*t; ph = 2*np.pi*np.cumsum(f)/SR
    return sum(a*np.sin(k*ph) for k, a in harm)
def obal(n, *body):
    """Obálka z bodů (čas 0-1, úroveň)."""
    t = np.linspace(0, 1, n); return np.interp(t, [a for a, _ in body], [b for _, b in body])
class Mix:
    """Časová osa: mix.pridej(zvuk, čas, zisk)."""
    def __init__(s, T=.1): s.x = np.zeros(int(T*SR))
    def pridej(s, x, cas=0., g=1.):
        i = int(cas*SR); n = i + len(x)
        if n > len(s.x): s.x = np.pad(s.x, (0, n-len(s.x)))
        s.x[i:n] += x*g; return s
def uloz(x, rel, q=5):
    p = os.path.join(AUDIO, rel); os.makedirs(os.path.dirname(p), exist_ok=True)
    assert np.isfinite(x).all() and np.abs(x).max() <= 1, rel
    if p.endswith(".wav"): sf.write(p, x, SR, subtype="PCM_16"); return p
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        sf.write(t.name, x, SR, subtype="FLOAT"); subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", t.name, "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", p], check=True)
    return p
