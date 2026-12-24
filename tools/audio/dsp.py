"""Společné funkce: načtení, filtry, hlasitost, smyčky, export."""
import functools, os, subprocess
import numpy as np, soundfile as sf, pyloudnorm as pyln
from scipy import signal as S
SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "game", "audio"))
TMP = os.environ.get("AUDIO_TMP", "/tmp/claude-0/s/607502375828/scratchpad/audio")
rng = np.random.default_rng(7)
def load(p, mono=False, ss=0, t=None):
    a = ["ffmpeg", "-v", "error", "-ss", str(ss)] + (["-t", str(t)] if t else []) + ["-i", p, "-f", "f32le", "-ar", str(SR), "-ac", "1" if mono else "2", "-"]
    x = np.frombuffer(subprocess.run(a, capture_output=True, check=True).stdout, np.float32).astype(np.float64)
    return x if mono else x.reshape(-1, 2)
@functools.lru_cache(12)
def _fs(i, mono): return load(f"{TMP}/fs/{i}.ogg", mono)
def fs(i, mono=True, ss=0, t=None): x = _fs(i, mono); return x[int(ss*SR):int((ss+t)*SR) if t else None].copy()
def bp(x, lo=None, hi=None, order=2):
    n = SR / 2
    if lo: x = S.sosfiltfilt(S.butter(order, lo/n, "high", output="sos"), x, axis=0)
    if hi and hi < n: x = S.sosfiltfilt(S.butter(order, hi/n, "low", output="sos"), x, axis=0)
    return x
def peak(x, db=-3): return x * 10**(db/20) / (np.abs(x).max() + 1e-12)
def lufs(x):
    y = x if len(x) >= .5*SR else np.concatenate([x]*int(np.ceil(.5*SR/len(x))))
    return pyln.Meter(SR).integrated_loudness(y)
def limit(x, ceil_db=-1.0):
    """Jemný limiter se zpětným oknem, bez skoků na konci."""
    c = 10**(ceil_db/20); a = np.abs(x) if x.ndim == 1 else np.abs(x).max(1)
    if a.max() <= c: return x
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    g = np.minimum(1, c / np.maximum(a, 1e-9)); w = int(.004*SR)
    g = uniform_filter1d(minimum_filter1d(g, 2*w+1, mode="wrap"), w, mode="wrap")
    return np.clip(x * (g if x.ndim == 1 else g[:, None]), -c, c)
def loud(x, target, ceil_db=-1.0):
    for _ in range(3): x = limit(x * 10**((target - lufs(x))/20), ceil_db)
    return x
def fade(x, a=.002, b=.02):
    x = x.copy(); n = int(a*SR); m = int(b*SR); e = x.shape[1:] and (slice(None), None) or slice(None)
    if n: x[:n] *= (np.sin(np.linspace(0, np.pi/2, n))**2)[e]
    if m: x[-m:] *= (np.cos(np.linspace(0, np.pi/2, m))**2)[e]
    return x
def trim(x, db=-50, pre=.003):
    a = np.abs(x) if x.ndim == 1 else np.abs(x).max(1); i = np.flatnonzero(a > a.max()*10**(db/20))
    return x[max(0, i[0]-int(pre*SR)):i[-1]+1]
def pitch(x, r):
    """Změna výšky převzorkováním (r > 1 výš a kratší)."""
    n = int(len(x)/r); t = np.arange(n)*r; i = np.arange(len(x))
    return np.interp(t, i, x) if x.ndim == 1 else np.stack([np.interp(t, i, c) for c in x.T], 1)
def loopify(x, xf=.5, corr=True, search=.05):
    """Bezešvá smyčka: konec se prolne do začátku. corr = posun na nejlepší shodu fáze (tónové zvuky)."""
    n = int(xf*SR); m = x if x.ndim == 1 else x.mean(1); L = len(x)
    if corr:
        k = int(search*SR); head = m[:n]; best = (-9, 0)
        for d in range(0, k, 2):
            seg = m[L-n-d:L-d]; c = np.dot(head, seg)/np.sqrt(np.dot(head, head)*np.dot(seg, seg)+1e-12)
            if c > best[0]: best = (c, d)
        r, d = best; x = x[:L-d]
    else: r = 0
    t = np.linspace(0, 1, n, endpoint=False); r = max(0, r)
    a, b = np.sin(t*np.pi/2), np.cos(t*np.pi/2); g = 1/np.sqrt(a*a + b*b + 2*r*a*b)
    a, b = a*g, b*g
    if x.ndim == 2: a, b = a[:, None], b[:, None]
    y = x[:-n].copy(); y[:n] = x[:n]*a + x[-n:]*b
    return y
def save(x, rel):
    p = f"{ROOT}/{rel}"; os.makedirs(os.path.dirname(p), exist_ok=True)
    assert np.isfinite(x).all() and np.abs(x).max() <= 1, rel
    if p.endswith(".wav"): sf.write(p, x, SR, subtype="PCM_16")
    else:
        t = f"{TMP}/_enc_{os.getpid()}.wav"; sf.write(t, x, SR, subtype="FLOAT")
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", t, "-c:a", "libvorbis", "-q:a", "6", "-map_metadata", "-1", p], check=True); os.remove(t)
    return p
