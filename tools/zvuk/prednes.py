"""Přednes jedné věty: pauzy jen u interpunkce, rovnoměrné klidné tempo a správný konec věty.
Čeština: oznamovací věta a otázka s tázacím slovem klesají, zjišťovací otázka (ano/ne) stoupá, před čárkou hlas zůstává výš."""
import re
import numpy as np
from vyslovnost import KR, rozbor
TAZ = r"^(a |ale |tak |no |hej |tak co |víš |ach )*(kdo|koho|komu|kým|co|čeho|čemu|čím|kde|kdy|kam|kudy|odkud|jak|proč|který|která|které|jaký|jaká|jaké|čí|kolik|kdopak|copak|kdepak|kampak|jakpak|pročpak)\b"
CIL = {"klesa": (-6.5, -3.), "stoupa": (3., 8.), "volne": (-5., 1.)}      # kde má končit hlas proti středu věty (půltóny)
MIMO = lambda k, a, b: max(a - k, k - b, 0.)
def vety(text): return [v.strip() for v in re.findall(r"[^.!?…]+[.!?…]+[\"“”)]*|[^.!?…]+$", text) if re.search(r"\w", v)]
def typ(v):
    v = v.strip()
    if "?" in v[-3:]: return "klesa" if re.search(TAZ, re.sub(r"[^\w ]", "", v.lower())) else "stoupa"
    return "volne" if "…" in v[-2:] else "klesa"
def vyska_hlasu(x, sr):
    """Výška hlasu po 10 ms. Druhý průchod hledá jen kolem střední výšky, aby se zastřený konec věty nečetl o oktávu jinde."""
    import parselmouth; q = parselmouth.Sound(x, sr); f = q.to_pitch_ac(time_step=.01, pitch_floor=65, pitch_ceiling=600).selected_array["frequency"]
    s = np.median(f[f > 0]) if (f > 0).any() else 200.; p = q.to_pitch_ac(time_step=.01, pitch_floor=max(60, s*.5), pitch_ceiling=s*1.9); f = p.selected_array["frequency"].copy(); z = np.flatnonzero(f > 0)
    for k, i in enumerate(z):                                  # osamělý skok o víc než 7 půltónů proti okolí je chyba měření
        o = f[z[max(0, k-5):k+6]]
        if abs(12*np.log2(f[i]/np.median(o))) > 7: f[i] = 0
    return p.xs(), f
def ticha(x, sr, prah=-34):
    """Tichá místa uvnitř věty [(od, do)] v sekundách."""
    n = int(.01*sr); r = np.sqrt(np.convolve(x*x, np.ones(2*n)/(2*n), "same"))[::n]; t = r < np.percentile(r, 95)*10**(prah/20); o = []; i = 0
    while i < len(t):
        j = i
        while j < len(t) and t[j]: j += 1
        if j > i: o.append((i*.01, j*.01)); i = j
        else: i += 1
    return o, len(t)*.01
def srovnej_pauzy(x, sr, text, R, carka=.22):
    """Zkrátí pauzy: mezi slovy bez interpunkce na 60 ms, u čárky na `carka`. Vrátí zvuk, rozbor s posunutými časy a kolik pauz bylo mimo interpunkci."""
    slova = re.findall(r"\S+", text); A = [r for r in R if r]; T, cel = ticha(x, sr); y = []; od = 0.; chyba = 0.; rezy = []; n = int(.006*sr)
    for a, b in T:
        if a < .05 or b > cel - .05 or b - a < .10: continue
        w = max([r["w"] for r in A if r["t"] <= (a + b)/2] or [0]); dal = min([r["w"] for r in A if r["t"] > (a + b)/2] or [w]); u = any(re.search(r"[,;:–—-][\"“”)]*$", slova[k]) for k in range(w, max(dal, w + 1)) if k < len(slova)); cil = carka if u else .06
        if b - a <= cil + .03: continue
        if not u: chyba += max(0., b - a - .12)
        rezy.append((a + cil/2, b - cil/2))
    for a, b in rezy: y.append(x[int(od*sr):int(a*sr)]); od = b
    y.append(x[int(od*sr):]); v = y[0]
    for u in y[1:]:
        if len(v) > n and len(u) > n: k = np.linspace(0, 1, n); v = np.concatenate([v[:-n], v[-n:]*(1 - k) + u[:n]*k, u[n:]])
        else: v = np.concatenate([v, u])
    return v, [dict(r, t=r["t"] - sum(min(b, max(a, r["t"])) - a for a, b in rezy)) if r else None for r in R], chyba
def sila_konce(x, sr, R):
    """Hlasitost poslední slabiky proti zbytku věty (dB) a kde začíná."""
    A = [r for r in R if r and r["p"][0] in KR]
    if len(A) < 2: return 0., 0.
    e = lambda t: np.sqrt(np.mean(x[max(0, int((t - .02)*sr)):int((t + .09)*sr)]**2) + 1e-12); return float(20*np.log10(e(A[-1]["t"])/np.median([e(r["t"]) for r in A[:-1]]))), A[-1]["t"]
def zesil_konec(x, sr, R, cil=-7., nejvic=9.):
    d, t = sila_konce(x, sr, R)
    if d >= cil: return x
    k = np.clip((np.arange(len(x))/sr - (t - .10))/.08, 0, 1); return x*10**(min(nejvic, cil - d)*k/20)
def rozhodni(x, sr, text, R):
    """Číselný popis přednesu: tempo (slabiky/s bez pauz), nerovnost tempa, konec věty v půltónech proti středu, rozsah melodie."""
    A = [r for r in R if r]; sam = np.array([r["t"] for r in A if r["p"][0] in KR]); d = np.diff(sam) if len(sam) > 1 else np.array([.22])
    T, _ = ticha(x, sr); 
    for a, b in T:
        if b - a > .12:
            for i in range(len(sam) - 1):
                if sam[i] < (a + b)/2 < sam[i+1]: d[i] = max(.08, d[i] - (b - a) + .05)
    kl = np.array([np.mean(d[max(0, i-1):i+2]) for i in range(len(d))])
    t, f = vyska_hlasu(x, sr); z = f > 0; o = dict(tempo=float(1/np.mean(d)), nerovnost=float(np.std(kl)/np.mean(kl)) if len(kl) > 3 else 0., nejrychleji=float(1/np.min(kl)), rozsah=0., konec=0., vrchol=0.)
    o["sila"] = sila_konce(x, sr, R)[0]
    if z.sum() > 8:
        p = 12*np.log2(f[z]/np.median(f[z])); tz = t[z]; o["rozsah"] = float(np.percentile(p, 95) - np.percentile(p, 5)); o["vrchol"] = float(np.percentile(p, 95)); zac = sam[-1] - .02 if len(sam) else tz[-1] - .15; k = p[tz >= zac]; k = k[-10:] if len(k) else p[-6:]; o["konec"] = float(np.median(k[-6:]))
    return o
def body(o, z, chyba_pauz, text, cil_tempo):
    """Nižší = lepší. o = rozhodni(), z = vyslovnost.znamka()"""
    k = o["konec"]; ty = typ(text); kon = MIMO(k, *CIL[ty])*.22
    return 2.2*(1 - z["dlouhe"]) + 1.5*(1 - z["kratke"]) + 2.5*(1 - z["konce"]) + 2*(1 - z["hlasky"]) + 3*chyba_pauz + 1.2*abs(np.log2(max(o["tempo"], .5)/cil_tempo))*2 + 1.5*max(0, o["nerovnost"] - .16) + .25*max(0, o["nejrychleji"] - cil_tempo*1.5) + kon + .10*max(0., -8 - o["sila"]) + .06*MIMO(o["rozsah"], 7, 13)
def dlouhe_samohlasky(R, sr, n):
    """Úseky dlouhých samohlásek, které jsou na dlouhé moc krátké: [(od, do, kolikrát natáhnout)]. Míra je střední délka krátkých samohlásek ve větě."""
    A = [r for r in R if r]; kr = []; dl = []
    for k, r in enumerate(A):
        if r["p"][0] not in KR: continue
        b = A[k+1]["t"] if k + 1 < len(A) else min(n/sr, r["t"] + .22); d = b - r["t"]
        if d > .35: continue                                  # za samohláskou je pauza, délka se nedá určit
        (dl if "ː" in r["p"] else kr).append((r["t"], b, d))
    if not dl: return []
    m = float(np.median([d for _, _, d in kr])) if len(kr) > 1 else .085
    return [(a, b, float(np.clip(1.9*max(m, .07)/d, 1., 1.9))) for a, b, d in dl if d < 1.75*max(m, .07)]
def natahni(x, sr, V):
    """Protáhne jen dlouhé samohlásky (na hotové nahrávce)."""
    import parselmouth; from parselmouth.praat import call
    if not V: return x
    t, f = vyska_hlasu(x, sr); st = np.median(f[f > 0]) if (f > 0).any() else 200.; m = call(parselmouth.Sound(x, sr), "To Manipulation", .01, max(60, st*.5), st*1.9); dt = call("Create DurationTier", "d", 0, len(x)/sr); call(dt, "Add point", 0, 1.)
    for a, b, q in V:
        for p, h in ((a, 1.), (a + .006, q), (b - .006, q), (b, 1.)): call(dt, "Add point", p, h)
    call([m, dt], "Replace duration tier"); return call(m, "Get resynthesis (overlap-add)").values[0]
def dotvar(x, sr, text, R, cil_tempo):
    """Dolaďuje vybraný pokus (PSOLA): odbytá slova zpomalí k tempu postavy a hlas na konci věty posune tam, kam patří."""
    import parselmouth; from parselmouth.praat import call
    c0, c1 = CIL[typ(text)]; o = rozhodni(x, sr, text, R); posun = c0 + .8 - o["konec"] if o["konec"] < c0 else c1 - .5 - o["konec"] if o["konec"] > c1 else 0.; posun = 0. if abs(posun) < .9 else float(np.clip(posun, -8, 8))
    A = [r for r in R if r]; sam = np.array([r["t"] for r in A if r["p"][0] in KR]); W = sorted({r["w"] for r in A}); zakl = float(np.clip(o["tempo"]/cil_tempo, 1., 1.4)) if o["tempo"] > cil_tempo*1.05 else 1.; zac = {w: min(r["t"] for r in A if r["w"] == w) for w in W}; D = []
    for k, w in enumerate(W):
        a = zac[w]; b = zac[W[k+1]] if k + 1 < len(W) else len(x)/sr; s = sam[(sam >= a) & (sam < b)]
        if len(s) < 2: continue
        r = (len(s) - 1)/max(.05, s[-1] - s[0]); m = float(np.clip(r/(cil_tempo*1.28), zakl, zakl*1.3))
        if m > zakl*1.04: D.append((a, b, m))
    V = dlouhe_samohlasky(R, sr, len(x))
    if not D and not V and not posun and zakl == 1: return x, 1.
    s = parselmouth.Sound(x, sr); t, f = vyska_hlasu(x, sr); st = np.median(f[f > 0]) if (f > 0).any() else 200.; m = call(s, "To Manipulation", .01, max(60, st*.5), st*1.9)
    if posun and len(sam) and call(call(m, "Extract pitch tier"), "Get number of points") > 4:
        pt = call(m, "Extract pitch tier"); P = [(call(pt, "Get time from index", i), call(pt, "Get value at index", i)) for i in range(1, call(pt, "Get number of points") + 1)]; z = max(zac[W[-1]], sam[-3] - .05 if len(sam) > 2 else 0.); z = min(z, sam[-1] - .12); call(pt, "Remove points between", 0, len(x)/sr)
        for t, v in P: call(pt, "Add point", t, float(v*2**(posun*float(np.clip((t - z)/max(.1, sam[-1] - z), 0, 1))/12)))
        call([m, pt], "Replace pitch tier")
    if D or V or zakl > 1:
        dt = call("Create DurationTier", "d", 0, len(x)/sr); meze = sorted({0., len(x)/sr, *(t for a, b, _ in D for t in (a - .01, b - .02)), *(t for a, b, _ in V for t in (a, b))}); meze = [t for t in meze if 0 <= t <= len(x)/sr]
        for a, b in zip(meze, meze[1:]):
            if b - a < .012: continue
            s_ = (a + b)/2; q = next((m_ for u, v, m_ in D if u - .01 <= s_ < v - .02), zakl)*next((m_ for u, v, m_ in V if u <= s_ < v), 1.); call(dt, "Add point", a + .004, q); call(dt, "Add point", b - .004, q)
        call([m, dt], "Replace duration tier")
    return call(m, "Get resynthesis (overlap-add)").values[0], zakl
def kraje(x, sr):
    """Kolik ticha je na začátku a na konci (doznění slova se neřeže, jen se započítá do pauzy)."""
    T, cel = ticha(x, sr); return (T[0][1] if T and T[0][0] < .02 else 0.), (cel - T[-1][0] if T and T[-1][1] > cel - .02 else 0.)
def zkrat_mezery(x, sr, text):
    """Pauzy mezi větami hotové nahrávky zkrátí na půl vteřiny. Řeže se jen prostředek pauzy, doznění slova zůstává. Věty se třemi tečkami mají pauzu schválně delší."""
    if "…" in text: return x
    T, cel = ticha(x, sr); o = []; od = 0
    for a, b in T:
        if a < .05 or b > cel - .05 or b - a < .6: continue
        o.append(x[od:int((a + .26)*sr)]); od = int((b - .22)*sr)
    o.append(x[od:]); y = o[0]; n = int(.02*sr); k = np.linspace(0, 1, n)
    for u in o[1:]: y = np.concatenate([y[:-n], y[-n:]*(1 - k) + u[:n]*k, u[n:]])
    return y
def stoupa(x, sr, text, R):
    """Kolik oznamovacích vět nahrávky končí výš, než je střední výška hlasu."""
    t, f = vyska_hlasu(x, sr); z = f > 0; n = 0
    if not z.any(): return 0
    for k, w in enumerate(re.findall(r"\S+", text)):
        q = [r["t"] for r in R if r and r["w"] == k and r["p"][0] in KR]
        if re.search(r"\.[\"“”)]*$", w) and q: m = z & (t >= q[-1] - .02) & (t <= q[-1] + .12); n += bool(m.any() and 12*np.log2(np.median(f[m])/np.median(f[z])) >= 2)
    return n
