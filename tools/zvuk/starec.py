"""Stařecký hlas: chraplavost (každý druhý kmit hlasivek slabší), třes, kolísání výšky, dech a nosová barva."""
import numpy as np, scipy.signal as S
def zestarni(x, sr, sila=1., vyska=1., rozpeti=1.25, seed=7):
    """sila 0 až 1,5; vyska = násobek výšky hlasu; rozpeti = kolikrát výraznější melodie."""
    import parselmouth; from parselmouth.praat import call
    from prednes import vyska_hlasu
    r = np.random.default_rng(seed); n = len(x); T = n/sr; _, f = vyska_hlasu(x, sr); st = float(np.median(f[f > 0])); snd = parselmouth.Sound(x, sr); m = call(snd, "To Manipulation", .01, max(60, st*.5), st*1.9); pt = call(m, "Extract pitch tier")
    P = [(call(pt, "Get time from index", i), call(pt, "Get value at index", i)) for i in range(1, call(pt, "Get number of points") + 1)]; t0 = np.array([p[0] for p in P]); v0 = 12*np.log2(np.array([p[1] for p in P])/st)
    t = np.arange(t0[0], t0[-1], .004); v = np.interp(t, t0, v0)*rozpeti
    pomalu = np.interp(t, np.arange(0, T + .5, .11), r.normal(0, .45, len(np.arange(0, T + .5, .11))))            # nejistá výška
    tres = np.sin(2*np.pi*np.cumsum(5.6 + np.interp(t, np.arange(0, T + 1, .3), r.normal(0, .8, len(np.arange(0, T + 1, .3)))))*.004)*.55      # třes asi 5,5krát za sekundu
    v = v + sila*(pomalu + tres + r.normal(0, .28, len(t))); call(pt, "Remove points between", 0, T)
    for a, b in zip(t, v): call(pt, "Add point", float(a), float(st*vyska*2**(b/12)))
    call([m, pt], "Replace pitch tier"); y = call(m, "Get resynthesis (overlap-add)").values[0]; y = np.pad(y, (0, max(0, n - len(y))))[:n]
    # chrapot: střídání silných a slabých kmitů, síla se vlní a ke konci úseků roste
    q = parselmouth.Sound(y, sr); pp = call(q, "To PointProcess (periodic, cc)", max(60, st*vyska*.45), st*vyska*2.1); K = np.array([call(pp, "Get time from index", i) for i in range(1, call(pp, "Get number of points") + 1)])
    if len(K) > 4:
        mez = np.flatnonzero(np.diff(K) > .03); konce = K[np.append(mez, len(K) - 1)]; do_konce = konce[np.minimum(np.searchsorted(konce, K), len(konce) - 1)] - K
        h = np.clip(.38 + .25*np.interp(K, np.arange(0, T + .5, .16), r.normal(0, 1, len(np.arange(0, T + .5, .16)))) + .35*np.exp(-do_konce/.12), 0, .9)*sila; g = 1 - np.clip(h, 0, .85)*(np.arange(len(K)) % 2) - np.abs(r.normal(0, .10*sila, len(K)))
        hr = np.arange(n)/sr; G = np.interp(hr, K, g); y = y*S.sosfiltfilt(S.butter(1, 900/(sr/2), output="sos"), G)
    # dech: šum tvarovaný hlasitostí řeči
    ob = np.sqrt(S.sosfiltfilt(S.butter(2, 25/(sr/2), output="sos"), y*y).clip(0)); s = S.sosfilt(S.butter(2, [1400/(sr/2), 7500/(sr/2)], "band", output="sos"), r.normal(0, 1, n)); y = y + s/np.std(s)*ob*.13*sila
    from dsp import eq; return eq(y, (60, -10), (200, -4), (450, -1), (950, 4), (1500, 1), (2600, 5), (4500, 1), (8000, -3), (16000, -8))      # nosová barva, bez spodku
