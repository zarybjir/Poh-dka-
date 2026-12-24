"""Hudba: najde nejlepší místo smyčky (podobnost harmonie a barvy), prolne spoj, srovná hlasitost na -18 LUFS."""
import glob, json, sys
import librosa
from dsp import *
O = f"{TMP}/oga/"; F = f"{TMP}/fs/"
def G(p): return sorted(glob.glob(O + p, recursive=True))[0]
# klíč: (soubor, režim, parametry, zdroj)
T = {
 "menu":          (lambda: G("the-pilgrimage-0/*"), "tail", (6.0,), "oga:the-pilgrimage-0"),
 "flight_alps":   (lambda: G("beyond-the-clouds*/*"), "find", (0, 135), "oga:beyond-the-clouds-orchestral-theme"),
 "flight_winter": (lambda: G("unforgiving*/*"), "loop", (), "oga:unforgiving-himalayas-looping"),
 "flight_fjord":  (lambda: G("rpg-misty*/*"), "find", (0, 250), "oga:rpg-misty-mountains"),
 "race":          (lambda: G("determined-pursuit*/*"), "ring", (), "oga:determined-pursuit-epic-orchestra-loop"),
 "combat_1":      (lambda: G("boss-battle-music/*"), "loop", (), "oga:boss-battle-music"),
 "combat_2":      (lambda: G("dream-raid*/**/*Full*"), "find", (38, 185), "oga:dream-raid-cinematic-action-soundtrack"),
 "boss":          (lambda: G("colossal*/**/*Loop (No*"), "loop", (), "oga:colossal-boss-battle-theme"),
 "victory":       (lambda: F + "689177.ogg", "cut", (40, 45, None, .02, .6), 689177),
 "defeat":        (lambda: G("you-were*/*"), "cut", (93.5, 97.5, None, .25, 1.5), "oga:you-were-my-brother-live-orchestra"),
}
def onset(x, a, b):
    m = x.mean(1); o = librosa.onset.onset_strength(y=m.astype(np.float32), sr=SR, hop_length=512); i = int(a*SR/512); j = int(b*SR/512); return (i + int(np.argmax(o[i:j])))*512 - 512
def find(x, a, b, w=5.0, xf=.35):
    x = x[int(a*SR):int(b*SR)]; x = x[np.flatnonzero(np.abs(x).max(1) > .003)[0]:]; m = x.mean(1).astype(np.float32); h = 1024
    c = librosa.feature.chroma_stft(y=m, sr=SR, n_fft=4096, hop_length=h); f = librosa.feature.mfcc(y=m, sr=SR, n_mfcc=14, hop_length=h)[1:]
    r = librosa.feature.rms(y=m, frame_length=4096, hop_length=h); o = librosa.onset.onset_strength(y=m, sr=SR, hop_length=h)[None]
    Z = lambda q: (q - q.mean(1, keepdims=True))/(q.std(1, keepdims=True)+1e-6); n = min(q.shape[1] for q in (c, f, r, o))
    Ft = np.concatenate([Z(c[:, :n])*1.2, Z(f[:, :n])*.7, Z(20*np.log10(r[:, :n]+1e-5))*1.6, Z(o[:, :n])*1.6]); W = int(w*SR/h); half = W//2
    best = (1e9, 0, 0); s2 = np.arange(half, int(n*.3), 2)
    for s in s2:
        A = Ft[:, s-half:s+half]; es = np.arange(max(int(n*.62), s + int(60*SR/h)), n-half, 1)
        for e in es[::3]:
            d = np.mean((A - Ft[:, e-half:e+half])**2) - .10*(e-s)/n
            if d < best[0]: best = (d, s, e)
    d, s, e = best
    for e2 in range(e-4, e+5):
        if e2+half <= n:
            q = np.mean((Ft[:, s-half:s+half] - Ft[:, e2-half:e2+half])**2) - .10*(e2-s)/n
            if q < d: d, e = q, e2
    k = int(xf*SR); S0 = s*h; E0 = e*h; ref = m[S0-k:S0+k]; R = int(.03*SR); cc = [np.dot(ref, m[E0-k+q:E0+k+q])/np.linalg.norm(m[E0-k+q:E0+k+q]) for q in range(-R, R, 3) if E0+k+q <= len(m)]
    q = -R + 3*int(np.argmax(cc)); cor = max(cc)/np.linalg.norm(ref); E0 += q
    t = np.linspace(0, 1, 2*k)[:, None]; g = 1/np.sqrt(np.sin(t*np.pi/2)**2 + np.cos(t*np.pi/2)**2 + 2*max(0, cor)*np.sin(t*np.pi/2)*np.cos(t*np.pi/2))
    mix = (x[E0-k:E0+k]*np.cos(t*np.pi/2) + x[S0-k:S0+k]*np.sin(t*np.pi/2))*g          # prolnutí kolem spoje
    y = np.concatenate([mix[k:], x[S0+k:E0-k], mix[:k]]); print(f"   smyčka {a+S0/SR:.2f}–{a+E0/SR:.2f} s, vzdálenost {d:.2f}, korelace {cor:.2f}"); return y
if __name__ == "__main__":
    mf = f"{TMP}/music_meta.json"; M = json.load(open(mf)) if os.path.exists(mf) else {}
    for k in sys.argv[1:] or T:
        f, mode, a, src = T[k]; x = load(f())
        if mode == "find": x = find(x, *a)
        elif mode == "tail":   # dozvuk konce se překryje s tichým úvodem
            i = np.flatnonzero(np.abs(x).max(1) > .003); x = x[i[0]:i[-1]]; n = int(a[0]*SR); y = x[:-n].copy(); y[:n] += x[-n:]*(np.cos(np.linspace(0, np.pi/2, n))**2)[:, None]; x = y
        elif mode == "ring":   # autorská smyčka začíná tiše: dozvuk konce se přelije přes spoj
            n = 2*SR; h = rng.standard_normal((n, 2))*np.exp(-np.linspace(0, 6.9, n))[:, None]; h = bp(h, 150, 5000); h /= np.sqrt((h**2).sum(0))
            for c in (0, 1): x[:n, c] += .5*np.append(S.fftconvolve(x[-n:, c], h[:, c])[n:], 0)
        elif mode == "cut":
            i = onset(x, a[0], a[1]); x = x[max(0, i):]; x = x[:np.flatnonzero(np.abs(x).max(1) > 2e-3)[-1]]; x = fade(x, a[3], a[4])
        x = loud(x, -18, -1.0); save(x, f"music/{k}.ogg"); M[k] = dict(file=f"music/{k}.ogg", type="music", loop=mode != "cut", db=0, src=[src], syn=False, dur=round(len(x)/SR, 2)); print(k, M[k]["dur"], flush=True)
        json.dump(M, open(mf, "w"), indent=1)
