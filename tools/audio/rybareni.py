"""Zvuky rybaření, člunu a přistání na vodě. Nahrávky z Freesoundu (fs.py d <čísla ze SADA>), odvíjení vlasce a tříšť doplněné syntézou.
Spouští se po index_build.py. usage: python rybareni.py [klíč ...]"""
import json, sys
from dsp import *
from index_build import src
OWN = dict(title="Vlastní syntéza", author="projekt", license="vlastní", license_url="", source="tools/audio/rybareni.py", modified=False)
rg = np.random.default_rng(11)
def rms(x): return x/np.sqrt(np.mean(x**2) + 1e-15)
def usek(i, a, b, lo=90, hi=None, r=1.): x = fs(i, True, a, b-a); x = pitch(x, r) if r != 1 else x; return bp(x, lo, hi)
def lay(*q):
    """vrstvy (zvuk, zesílení, začátek v s), zvuky srovnané na špičku"""
    n = max(int(t*SR) + len(x) for x, _, t in q); y = np.zeros(n)
    for x, g, t in q: k = int(t*SR); y[k:k+len(x)] += peak(x, 0)*g
    return y
def jednou(x, l, a=.002, b=.08, db=-46): x = trim(x, db); b = min(b, len(x)/SR*.7); return fade(loud(fade(x, a, b), l, -1.5), a, b)
def sum_kruh(T, lo, hi, sklon=0.):
    """šum zadaného pásma, který na sebe na konci navazuje"""
    n = int(T*SR); f = np.fft.rfftfreq(n, 1/SR); q = np.maximum(f, 1); A = 1/np.sqrt(1 + (lo/q)**6)/np.sqrt(1 + (q/hi)**6)*(q/1000)**sklon
    return rms(np.fft.irfft(A*(rg.normal(size=len(f)) + 1j*rg.normal(size=len(f))), n))
def vlneni(T, f0, f1): n = int(T*SR); f = np.fft.rfftfreq(n, 1/SR); q = (f >= f0) & (f <= f1); return rms(np.fft.irfft(q*(rg.normal(size=len(f)) + 1j*rg.normal(size=len(f))), n))
def dopasuj(x, n): return np.interp(np.arange(n)*len(x)/n, np.arange(len(x) + 1), np.append(x, x[0]))
def nahoz(): return [jednou(usek(i, 0, .72, 140, None, r), -19, .01, .12) for i, r in ((855754, .86), (855757, .92), (855761, .80))]
def odvijeni():
    y = loopify(usek(408252, 71.0, 77.6, 500), .4); T = len(y)/SR; z = round(34*T)
    t = np.arange(len(y))/SR; ph = 2*np.pi*(z*t/T) + .5*vlneni(T, .3, 2)[:len(y)]; smy = .35 + .65*np.clip(np.sin(ph), 0, 1)**2      # závity padající přes lem cívky
    s = sum_kruh(T, 2200, 8500, -.3)[:len(y)]*smy*(1 + .18*vlneni(T, 1, 7)[:len(y)]); return [loud(rms(y)*.65 + rms(s)*.60, -22, -2)]
def navijeni():
    y = loopify(usek(408252, 5.0, 13.6, 220, 9000), .4); c = loopify(usek(507071, .6, 4.5, 900, 5200), .3); c = np.tile(c, int(np.ceil(len(y)/len(c)))); c = dopasuj(c, len(y)) if len(c) != len(y) else c
    return [loud(rms(y)*.85 + rms(c)*.30, -25, -8)]
def brzda(): return [loud(loopify(usek(507098, 2.0, 7.6, 300), .35), -19, -2)]
def dopad():
    q = [(240278, .98, 1.7, 1.), (321490, .19, .95, .8), (693541, 1.60, 2.05, 1.12), (693542, 1.45, 2.0, 1.2)]; return [jednou(usek(i, a, b, 110, None, r), -23, .001, .12, -40) for i, a, b, r in q]
def splouch_ryba():
    A = lambda a, b, r=1.: usek(507094, a, b, 90, None, r); B = lambda a, b, r=1.: usek(507093, a, b, 90, None, r); D = lambda a, b, r=1.: usek(679390, a, b, 200, None, r)
    q = [lay((A(.2, 1.85), 1, 0)), lay((B(.35, 1.75), 1, 0), (D(.5, 1.15), .35, .05)), lay((B(1.7, 2.9, 1.06), 1, 0), (usek(637974, 7.95, 9.2, 250), .6, .02)), lay((A(.2, 1.0, .92), 1, 0), (D(1.0, 2.5), .55, .12)), lay((A(1.05, 1.85, 1.1), 1, 0), (B(.4, 1.5, .94), .8, .28), (D(1.4, 2.3), .4, .1))]
    return [jednou(x, -19, .002, .25) for x in q]
def splouch_velky(): return [jednou(x, -17, .002, .4) for x in (lay((usek(442773, 0, 2.15, 45), 1, 0)), lay((usek(320330, 1.95, 5.0, 50, None, .93), 1, 0), (usek(609948, 0, .45, 50, None, .6), .5, 0)), lay((usek(811439, 0, 3.0, 45), 1, 0), (usek(442773, 0, 1.6, 200, None, 1.12), .35, .08)))]
def voda_clun():
    a = loopify(usek(637980, 6, 35.5, 90, 5200), 1.8, False); b = loopify(usek(350570, 27, 56.5, 70, 6000), 1.8, False); n = min(len(a), len(b)); return [loud(rms(dopasuj(a, n))*.55 + rms(dopasuj(b, n))*.75, -27, -3)]
def motor_clun(): return [loud(loopify(usek(637201, 141, 151.5, 45, None, 1.12), .6), -19, -2)]
def motor_start(): return [jednou(usek(637201, 28.62, 33.6, 45, None, 1.05), -19, .005, .7, -60)]
def vlasec_praskl():
    t = np.arange(int(.22*SR))/SR; tah = np.sin(2*np.pi*np.cumsum(900 + 2600*np.exp(-t/.02))/SR)*np.exp(-t/.030)
    return [jednou(lay((onset(usek(58491, 1.6, 2.1, 350)), .9, 0), (onset(usek(161650, .3, .75, 900, None, 1.25)), .55, .001), (tah, .30, .001)), -21, .001, .15)]
def onset(x, th=.25): return x[max(0, int(np.argmax(np.abs(x) > th*np.abs(x).max())) - 40):]
def zaber(): return [jednou(x, -26, .001, .35, -50) for x in (lay((usek(789548, 4.84, 5.55, 900), 1, 0)), lay((usek(789548, 6.77, 7.75, 900), 1, 0)))]
def podberak(): return [jednou(lay((usek(867713, 3.9, 6.2, 160), 1, 0), (usek(321490, .2, 1.5, 200), .28, 1.0), (usek(637974, 8.0, 9.4, 400), .35, .35)), -21, .03, .5)]
def ryba_na_palube():
    G = lambda r: usek(532139, 0, .4, 55, 5000, r); H = [usek(846430, a, a + .28, 150) for a in (3.35, 3.95, 4.7, 5.5, 5.95)]; K = [onset(usek(637530, a, a + .30, 200)) for a in (.0, 1.0, 3.2, 3.8, 5.0)]; o = []
    for ts in ((0, .13, .30, .39, .66, .75, .98, 1.32), (0, .10, .19, .47, .60, .69, 1.05, 1.14, 1.24, 1.62)):
        L = []
        for n, t in enumerate(ts): g = float(rg.uniform(.55, 1.))*(1 - .3*t/ts[-1]); L += [(G(float(rg.uniform(.62, .85))), g, t), (H[n % 5], g*.55, t + .004), (K[(n*2) % 5], g*.35, t + .002)]
        o.append(jednou(lay(*L), -20, .001, .15))
    return o
def skluz_vody():
    y = loopify(usek(690162, 2, 14.5, 260, 9000), 1.2, False); T = len(y)/SR; n = len(y); s = sum_kruh(T, 500, 6500, -.55)[:n]*(1 + .22*vlneni(T, .5, 9)[:n]); h = sum_kruh(T, 70, 420, -.4)[:n]*(1 + .35*vlneni(T, 1.5, 7)[:n]); return [loud(rms(y)*.45 + rms(s)*.65 + rms(h)*.40, -20, -2)]
def dosednuti_voda():
    o = []
    for a, r, d in (((811439, 0, 3.0), .82, 2.6), ((320330, 1.95, 5.0), .72, 3.2)):
        n = int(d*SR); t = np.arange(n)/SR; tr = sum_kruh(d, 350, 6000, -.5)[:n]*(1 - np.exp(-t/.05))*np.exp(-t/(.33*d))*(1 + .3*vlneni(d, 3, 14)[:n]); du = np.sin(2*np.pi*np.cumsum(46 + 50*np.exp(-t/.05))/SR)*np.exp(-t/.16)
        o.append(jednou(lay((usek(*a, 40, None, r), 1, 0), (usek(609948, 0, .5, 40, None, .5), .7, 0), (tr, .45, .03), (du, .45, 0)), -16, .002, .8, -44))
    return o
#        funkce, zdroje (0 = vlastní syntéza), smyčka, hlasitost v rejstříku
SADA = dict(nahoz=(nahoz, [855754, 855757, 855761], 0, -3), odvijeni=(odvijeni, [408252, 0], 1, -4), navijeni=(navijeni, [408252, 507071], 1, -4), brzda=(brzda, [507098], 1, -3), dopad=(dopad, [240278, 321490, 693541, 693542], 0, -3),
 splouch_ryba=(splouch_ryba, [507094, 507093, 679390, 637974], 0, -1), splouch_velky=(splouch_velky, [442773, 320330, 811439, 609948], 0, 0), voda_clun=(voda_clun, [637980, 350570], 1, -2), motor_clun=(motor_clun, [637201], 1, -3), motor_start=(motor_start, [637201], 0, -2),
 vlasec_praskl=(vlasec_praskl, [58491, 161650, 0], 0, -2), zaber=(zaber, [789548], 0, -4), podberak=(podberak, [867713, 321490, 637974], 0, -3), ryba_na_palube=(ryba_na_palube, [532139, 846430, 637530], 0, -2), skluz_vody=(skluz_vody, [690162, 0], 1, -2), dosednuti_voda=(dosednuti_voda, [811439, 320330, 609948, 0], 0, 0))
def zapis(vyber):
    vyber = vyber or list(SADA); N = {}
    for k in vyber:
        fn, zd, lp, db = SADA[k]; f, d = [], []
        for n, x in enumerate(xs := fn()): r = f"sfx/{k}{'' if len(xs) == 1 else '_%d' % (n+1)}.wav"; save(x, r); f.append(r); d.append(round(len(x)/SR, 2))
        N[k] = dict(files=f, type="sfx_loop" if lp else "sfx", loop=bool(lp), volume_db=db, durations=d, credits=[src(i) if i else OWN for i in zd])
    # rejstřík a CREDITS.md: jen doplnění položek
    p = f"{ROOT}/index.json"; j = json.load(open(p)); j.update(N); cp = f"{ROOT}/../../CREDITS.md"; C = open(cp).read(); nove = []
    for k in N:
        for c in N[k]["credits"]:
            if c is OWN: continue
            t = f'"{c["title"]}" – {c["author"]}, {c["license"]}, {c["source"]} (upraveno)'
            if t not in j["_credits"]: j["_credits"].append(t)
            if t not in C and t not in nove: nove.append(t)
    open(p, "w").write(json.dumps(j, ensure_ascii=False, indent=1))
    if nove:
        L = C.split("\n"); i = max(n for n, l in enumerate(L) if "freesound.org/people/" in l); L[i+1:i+1] = ["- " + t for t in nove]; open(cp, "w").write("\n".join(L))
    print({k: N[k]["durations"] for k in N}, len(nove), "nových autorských záznamů")
if __name__ == "__main__": zapis(sys.argv[1:])
