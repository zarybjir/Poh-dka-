"""Sestaví všechny zvukové efekty a ruchy prostředí. Použití: sfx_build.py [klíč ...]"""
import functools, json, struct, sys, zlib
from synth import *
R = {}   # klíč -> popis pro index
def reg(key, src=(), loop=False, typ=None, db=0, syn=False):
    def w(f): R[key] = dict(fn=f, src=list(src), loop=loop, type=typ or ("sfx_loop" if loop else "sfx"), db=db, syn=syn); return f
    return w
def rms(x): return x/np.sqrt(np.mean(x**2)+1e-15)
def wrap(x, n):
    """Zkrátí či zopakuje smyčku x na n vzorků (opakování po celých periodách, zbytek dorovná malá změna rychlosti)."""
    k = max(1, round(n/len(x))); return np.interp(np.arange(n)*(len(x)*k/n) % len(x), np.arange(len(x)+1), np.append(x, x[0]))
def lay(*xs):
    n = max(len(x) for x, *_ in xs) ; y = np.zeros(n)
    for x, g in [(a[0], a[1]) for a in xs]: y[:len(x)] += peak(x, 0)*g
    return y
@functools.lru_cache(64)
def cut(i, a, b, r=1., lo=None, hi=None, f=.03):
    x = fs(i, True, a, b-a); x = pitch(x, r) if r != 1 else x; x = bp(x, lo, hi) if lo or hi else x
    return peak(fade(x, .002, f), 0)
def onset(x, th=.3): return x[max(0, int(np.argmax(np.abs(x) > th*np.abs(x).max())) - 40):]   # usekne náběh před úderem
def sat(x, d): return np.tanh(x*d)/np.tanh(d)

# ---------- motory ----------
def eng(rec, syn, gr, gs): return rms(rec)*gr + rms(wrap(syn, len(rec)))*gs
@reg("engine_radial_low", [142900], True)
def _(): return eng(loopify(bp(fs(142900, True, 41, 8.5), 45), .6), engine(1150, 18, 4, .5, 8, .22, .45, .25, 1.6, bright=1800), .75, .8)
@reg("engine_radial_mid", [440163], True)
def _(): return eng(loopify(bp(fs(440163, True, 30, 8.5), 45), .6), engine(1890, 18, 4, .8, 8, .16, .5, .3, 1.7), .6, .85)
@reg("engine_radial_high", [437726], True)
def _(): return eng(loopify(bp(fs(437726, True, 26, 8.5), 60), .6), engine(2700, 18, 4, .66, 8, .12, .5, .35, 2.0, bright=3500), .7, .85)
@reg("engine_small", [607776, 789390], True)
def _():
    nt = lambda x, *q: functools.reduce(lambda y, f: S.filtfilt(*S.iirnotch(f, 12, SR), y), q, x)   # pískání záznamníku
    a = loopify(nt(bp(fs(607776, True, 0, 4), 45), 3674), .3); a = np.tile(a, 2); b = loopify(nt(bp(fs(789390, True, 0, 5.87), 45), 2527), .4)
    return eng(rms(a) + .7*rms(wrap(b, len(a))), engine(2262, 6, 2, 1, 8, .10, .45, .3, 1.5, ((190, .5), (420, .4), (980, .2)), 3000), .8, .7)
@reg("engine_jet", [883850, 341005], True)
def _():
    T = 9.; n = int(T*SR); t = np.arange(n)/SR; w = sum(a*np.sin(2*np.pi*round(f*T)/T*t + wobble(T, .8)) for f, a in ((2380, 1), (3170, .6), (4760, .35), (5510, .22)))
    roar = loopify(bp(fs(341005, True, 9, 10), 40), 1.0, False)[:n]; cock = loopify(fs(883850, True, 0, 9.8), .8, False)
    return rms(roar)*.8 + rms(wrap(cock, len(roar)))*.5 + wrap(rms(w)*.10 + cnoise(T, band(300, 5000, -2))*.25, len(roar))
@reg("enemy_prop_loop", [42969], True, db=-2)
def _(): return eng(loopify(bp(fs(42969, True, 12, 6.5), 45), .6), engine(2585, 12, 3, .5, 6, .14, .5, .25, 1.8), .8, .55)
@reg("airship_drone", [578181], True, db=0)
def _():
    T = 12.; y = sum(engine(r, 12, 3, .5, T, .15, .7, .15, 1.3, ((70, .6), (150, .4), (310, .2)), 900)*g for r, g in ((860, 1), (875, .9), (890, .8), (842, .8)))
    rec = loopify(pitch(fs(578181, True, 1.5, 9.5), .75), .8); return rms(wrap(rec, len(y)))*.6 + rms(y) + .15*cnoise(T, band(30, 200))*(1+wobble(T, .5))
@reg("drone_loop", [854354], True, db=-2)
def _():
    x = loopify(bp(fs(854354, True, .2, 3.4), 120), .5); T = len(x)/SR; t = np.arange(len(x))/SR
    s = sum(sum(np.cos(h*2*np.pi*round(f*T)/T*t)/h for h in range(1, 9)) for f in (212, 219, 226, 231)); return rms(x) + .3*rms(s)
@reg("missile_loop", [146770, 854470], True)
def _():
    a = loopify(fs(146770, True, 0, 4.75), .4, False); b = loopify(bp(fs(854470, True, .1, 1.45), 300), .3, False); return rms(a) + .55*rms(wrap(b, len(a)))
# ---------- proudění, poškození ----------
@reg("wind_cabin", [162414], True)
def _():
    a = loopify(fs(162414, True, 0, 9.9), 1.2, False); return rms(a) + .5*wrap(cnoise(8, band(120, 1800, -4))*(1+wobble(8, .25)), len(a))
@reg("wind_whistle", [], True, db=-3, syn=True)
def _():
    T = 10.; n = int(T*SR); y = .35*cnoise(T, band(500, 5000, -2))
    for f, g, q in ((840, 1, 26), (1265, .7, 32), (1730, .45, 34), (2540, .25, 30)):
        c = cnoise(T, lambda x: np.exp(-.5*((x-60)/(f/q/2))**2)) ; c2 = cnoise(T, lambda x: np.exp(-.5*((x)/(f/q/2))**2)); t = np.arange(n)/SR
        ph = 2*np.pi*round(f*T)/T*t + wobble(T, 2.2, (1, 2, 3)); y += g*(c2*np.cos(ph))*(1+wobble(T, .45, (1, 2, 4)))
    return y
@reg("stall_buffet", [777958, 777956], True)
def _():
    T = 6.; y = np.zeros(int(T*SR)); k = int(T*10.5)
    for i in range(k):
        m = int(.16*SR); t = np.arange(m)/SR; f = rng.uniform(38, 62); th = np.sin(2*np.pi*f*t*(1-.8*t))*np.exp(-t/.045) + .5*bp(rng.standard_normal(m), 60, 700)*np.exp(-t/.03)
        at = i*T/k + rng.normal(0, .012); g = rng.uniform(.55, 1); place(y, th, at, g)
        if rng.random() < .55: place(y, pitch(cut(int(rng.choice([777958, 777956])), 0, .3), rng.uniform(.35, .6)), at+.01, .16*g)
    return rms(y) + .45*cnoise(T, band(80, 1200, -3))*(1+.6*np.cos(2*np.pi*k/T*np.arange(len(y))/SR))
@reg("damage_rattle", [777956, 777957, 777958, 777959, 777960, 778012, 778014], True)
def _():
    T = 7.; y = np.zeros(int(T*SR)); ids = [777956, 777957, 777958, 777959, 777960, 778012, 778014]
    for i in range(150):
        g = rng.beta(1.3, 3); place(y, pitch(cut(int(rng.choice(ids)), 0, .5), rng.uniform(.3, .85)), i*T/150 + rng.normal(0, .015), g)
    for i in range(26):
        t = np.arange(int(.12*SR))/SR; place(y, np.sin(2*np.pi*rng.uniform(70, 120)*t)*np.exp(-t/.025), rng.uniform(0, T), rng.uniform(.3, 1.1))
    return rms(cconv(y, np.exp(-np.arange(2000)/300.)*np.cos(np.arange(2000)*.05)) + 2*y) + .25*cnoise(T, band(150, 2500, -3))
@reg("fire_loop", [249418], True, db=-2)
def _(): a = loopify(fs(249418, True, 0, 16), 1.0, False); return rms(a) + .3*wrap(cnoise(8, band(40, 260))*(1+wobble(8, .4)), len(a))
@reg("rain_loop", [242889, 37618], True, db=-2)
def _(): a = loopify(fs(242889, False, 5, 21), 1.5, False); b = loopify(fs(37618, False, 5, 21), 1.5, False); return a/a.std() + .8*b/b.std()
# ---------- zbraně ----------
def shots(T, n, ids, r, body, blast, hp=None):
    y = np.zeros(int(T*SR))
    for i in range(n):
        s = cut(ids[i % len(ids)], 0, .55, r*rng.uniform(.97, 1.03), hp); s = s*np.exp(-np.arange(len(s))/(.05/r*SR)); t = np.arange(int(.1*SR))/SR
        b = np.sin(2*np.pi*(body*t + body*.6*.02*(1-np.exp(-t/.02))))*np.exp(-t/.028); c = bp(rng.standard_normal(int(.05*SR)), 1500, 9000); c = peak(c, 0)*np.exp(-np.arange(len(c))/(.006*SR))
        at = i*T/n + rng.normal(0, .0012); g = rng.uniform(.88, 1); place(y, s, at, g); place(y, b, at, blast*g); place(y, c, at, .45*g)
    return sat(peak(y, 0), 1.15)
MG = [854183, 854185, 854184]
@reg("gun_loop_mg", MG, True, db=3)
def _(): return shots(1.2, 17, MG, 1.45, 105, .7)
@reg("gun_loop_cannon", MG + [621002], True, db=3)
def _():
    y = shots(1.2, 9, MG, .92, 68, 1.0); z = np.zeros(len(y))
    for i in range(9): place(z, cut(621002, 0, .5, 1.5), i*1.2/9, 1)
    return y + .5*peak(z, 0)
@reg("gun_tail_mg", [854186, 854183])
def _():
    t = cut(854186, .55, 1.92, 1.25, None, None, .4); return fade(verb(sat(lay((t, .8), (cut(854183, 0, .5, 1.45), .9)), 1.6), .9, .3, 3500), .001, .5)
@reg("gun_tail_cannon", [854186, 621002])
def _():
    t = cut(854186, .55, 1.92, .85, None, None, .4); return fade(verb(sat(lay((t, .8), (cut(621002, 0, 1.4, 1.3), .8)), 1.6), 1.2, .35, 3000), .001, .7)
@reg("missile_launch_1", [555063, 854470])
def _(): return fade(sat(lay((cut(555063, 0, 1.7, 1.05), 1), (cut(854470, 0, 2.95, 1.1, 120), .6)), 1.3), .002, .6)
@reg("missile_launch_2", [521377, 854473, 621002])
def _(): return fade(sat(lay((cut(521377, 0, 1.35, .85), 1), (cut(854473, .2, 3., 1.0, 120), .6), (cut(621002, 0, 1, 1.6), .5)), 1.3), .002, .6)
@reg("flare_pop", [621002, 587173])
def _():
    f = bp(fs(587173, True, .3, 1.7), 700); f *= np.exp(-np.arange(len(f))/(.45*SR)); return fade(lay((cut(621002, 0, .5, 2.1), 1), (f, .5)), .001, .3)
# ---------- výbuchy ----------
def boom(d, fr=52, dec=.35):
    t = np.arange(int(d*SR))/SR; return np.sin(2*np.pi*(fr*t + fr*.10*(1-np.exp(-t/.06))))*np.exp(-t/dec)
def crackle(d, dens, lo=900, dec=.6):
    n = int(d*SR); y = np.zeros(n); k = rng.random(n) < dens/SR*np.exp(-np.arange(n)/(dec*SR)); y[k] = rng.standard_normal(k.sum()); h = rng.standard_normal(500)*np.exp(-np.arange(500)/90.)
    return bp(S.fftconvolve(y, h)[:n], lo, 5500)
def ex(layers, d, room=1.5, mix=.22):
    x = sat(peak(lay(*layers), 0), 1.6); x = verb(x, room, mix, 2500)[:int(d*SR)]; return fade(x, .001, d*.45)
@reg("explosion_air_1", [587886, 753843])
def _(): return ex([(cut(587886, 0, 3.6, 1.12), 1), (cut(753843, .08, 3, 1.1, 400), .5), (crackle(2, 220), .11)], 3.2)
@reg("explosion_air_2", [753843, 621002])
def _(): return ex([(cut(753843, .08, 4.5, .88), 1), (cut(621002, 0, 2.6, .95), .8), (boom(1.5, 48), .4), (crackle(2.2, 160), .11)], 3.4)
@reg("explosion_air_3", [587887, 446625])
def _(): return ex([(cut(587887, 0, 3.2, .86), 1), (cut(446625, 0, 2.6, 1.1, 250), .4), (crackle(1.8, 300), .11)], 3.0)
@reg("explosion_air_4", [621000, 587886])
def _(): return ex([(cut(621000, 0, 2.8, .95), 1), (cut(587886, 0, 3.4, .9), .7), (boom(1.2, 60, .25), .4), (crackle(2.4, 140, 600), .11)], 3.3)
@reg("explosion_ground_1", [829680, 147876])
def _(): return ex([(cut(829680, .12, 5.4), 1), (cut(147876, 0, 4), .7)], 4.2, 1.8, .25)
@reg("explosion_ground_2", [829680, 621002, 147875])
def _(): return ex([(cut(829680, 5.92, 11.2, .92), 1), (cut(621002, 0, 2.8, .8), .7), (cut(147875, 0, 4), .6)], 4.4, 1.8, .25)
@reg("explosion_ground_3", [753843, 829680, 147876])
def _(): return ex([(cut(753843, .08, 5, .75), 1), (cut(829680, .5, 5.4, 1.2, 500), .55), (cut(147876, 0, 4, 1.15), .7)], 4.0, 1.8, .25)
@reg("explosion_huge", [587886, 587887, 621000, 621002, 147876, 744716], db=2)
def _():
    x = np.zeros(int(8*SR))
    for s, at, g in ((cut(587886, 0, 3.8, .6), 0, 1), (cut(621002, 0, 3, .62), .02, .8), (cut(147876, 0, 7.5, .85), 0, .8), (cut(587887, 0, 3.3, .7), .45, .6), (cut(621000, 0, 2.7, .7), .85, .5), (cut(744716, 1.2, 8.8, .8, None, 1500, 3), .2, .5), (crackle(4, 200, 400, 1.2), .1, .11)):
        i = int(at*SR); e = min(len(x), i+len(s)); x[i:e] += s[:e-i]*g
    return fade(verb(sat(peak(x, 0), 1.9), 2.5, .25, 1800)[:int(8*SR)], .001, 3.5)
@reg("flak_burst_1", [621000])
def _(): return ex([(cut(621000, 0, 2.6, 1.05, None, 2600), 1), (boom(.8, 70, .12), .5)], 2.2, 1.6, .4)
@reg("flak_burst_2", [753843])
def _(): return ex([(cut(753843, .08, 3, 1.25, None, 2200), 1), (boom(.8, 62, .14), .6)], 2.3, 1.6, .4)
@reg("flak_burst_3", [621002])
def _(): return ex([(cut(621002, 0, 2.6, 1.2, None, 2400), 1), (boom(.7, 78, .1), .5)], 2.0, 1.6, .45)
@reg("flak_burst_4", [587887, 104398])
def _(): return ex([(cut(587887, 0, 2.6, 1.2, None, 2300), 1), (cut(104398, 0, .5, .8, None, 3000), .5), (boom(.8, 66, .13), .5)], 2.2, 1.6, .4)
for i, (a, b, r) in enumerate(((.22, 1.15, .9), (1.32, 2.4, .85), (2.6, 3.45, 1.0), (3.5, 4.8, .75)), 1):
    def _(a=a, b=b, r=r, i=i): return fade(lay((onset(cut(854335, a, b, r)), 1), (cut([777958, 777956, 777960, 777957][i-1], 0, .3, .45), .5), (boom(.2, 160, .03), .5)), .0005, .25)
    reg(f"bullet_hit_metal_{i}", [854335, [777958, 777956, 777960, 777957][i-1]])(_)
for i, (a, b, r) in enumerate(((0.02, .62, 1.0), (1.12, 1.62, 1.12), (2.03, 2.62, .92), (2.66, 3.3, 1.05)), 1):
    reg(f"bullet_whiz_{i}", [886465], db=-4)(lambda a=a, b=b, r=r: fade(cut(886465, a, b, r, 350), .004, .12))
# ---------- průlety, dopady ----------
def env(x, a, c, d):
    t = np.arange(len(x))/SR; return x*np.interp(t, [0, a, c, d], [0, 1, 1, 0])**1.5
reg("flyby_1", [143560])(lambda: env(sat(cut(143560, 5.2, 10.4, 1.0, 50), 1.4), .9, 3.2, 5.2))
reg("flyby_2", [142902])(lambda: env(sat(cut(142902, 7.0, 12.2, 1.08, 50), 1.4), .9, 2.8, 4.8))
reg("flyby_3", [437787])(lambda: env(sat(cut(437787, 12.0, 17.6, 1.0, 50, 9000), 1.4), .8, 3.0, 5.6))
@reg("boost_on", [413312, 877978, 621002])
def _(): return fade(sat(lay((cut(413312, 0.05, 2.4, .85), 1), (cut(877978, .05, 1.1, .7), .7), (cut(621002, 0, 1, 1.1, None, 900), .6)), 1.3), .003, .9)
@reg("boost_off", [413312])
def _():
    x = fs(413312, True, .3, 1.6); n = len(x); y = np.zeros(n); e = np.linspace(0, 1, n)
    for k, h in enumerate((6000, 3000, 1500, 700, 300)): y += bp(x, None, h)*np.clip(1-abs(e*4-k), 0, 1)
    return fade(lay((y*np.exp(-e*2.5), 1), (boom(.4, 70, .08), .35)), .005, .5)
@reg("water_splash", [442773, 469608, 147876])
def _(): return fade(lay((cut(442773, 0, 2.15, .8), 1), (cut(469608, 0, 2, .62), .8), (cut(147876, 0, 2.5, 1.3), .5)), .001, .9)
@reg("crash", [675462, 653294, 753843, 675460])
def _(): return fade(sat(lay((cut(653294, 0, 4), 1), (cut(675462, .1, 1.3, .8), .8), (cut(753843, .08, 4, .95), .8), (cut(675460, 1.4, 5, .9, 200), .45)), 1.6), .001, 1.5)
@reg("camera_shutter", [579883], db=-6)
def _(): return cut(579883, .045, .42, 1, 80, None, .15)
# ---------- tóny ----------
def seq(notes, d, part=GLASS, dec=.3, rv=(1.0, .22), a=.003, fm=.4):
    x = np.zeros(int(d*SR))
    for at, f, g, *k in notes:
        s = tone(f, d-at, part, a, k[0] if k else dec, fm); i = int(at*SR); x[i:i+len(s)] += s[:len(x)-i]*g
    return fade(verb(peak(x, 0), *rv)[:int(d*SR)], .0005, d*.35)
def N(s): n = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}; return 440*2**((n[s[0]] + (1 if "#" in s else -1 if "b" in s else 0) + 12*(int(s[-1])-4) - 9)/12)
def airy(x, g=.10):
    m = int(.22*SR); w = bp(rng.standard_normal(m), 2500, 9000)*np.hanning(m)**2; x = x.copy(); x[:m] += peak(w, 0)*g*np.abs(x).max(); return x
for i, p in enumerate((("G5", "D6"), ("A5", "E6"), ("B5", "F#6"), ("D6", "A6"), ("E6", "B6")), 1):
    reg(f"ring_pass_{i}", db=-4, syn=True)(lambda p=p: airy(seq([(0, N(p[0]), .8), (.055, N(p[1]), 1)], .75, dec=.16)))
reg("ring_gold", db=-3, syn=True)(lambda: airy(seq([(0, N("G5"), .7), (.06, N("B5"), .75), (.12, N("D6"), .8), (.18, N("G6"), 1), (.24, N("B6"), .5)], 1.3, dec=.28), .15))
reg("ring_miss", db=-5, syn=True)(lambda: bp(seq([(0, N("Eb4"), 1), (.13, N("A3"), 1)], .6, ((1, 1, 1), (2, .3, .5), (3, .12, .3)), .12, (.5, .12), .006, 0), None, 3500))
reg("checkpoint", db=-3, syn=True)(lambda: seq([(0, N("D5"), .8), (0, N("A5"), .6), (.11, N("D6"), 1), (.11, N("F#6"), .5)], 1.0, dec=.22))
reg("trick_ok", db=-3, syn=True)(lambda: airy(seq([(0, N("D5"), .6), (.05, N("F#5"), .7), (.10, N("A5"), .8), (.15, N("D6"), 1)], .9, dec=.2)))
reg("combo_up", db=-4, syn=True)(lambda: seq([(0, N("A5"), .8), (.07, N("C#6"), .9), (.14, N("E6"), 1)], .65, dec=.12))
def fan(chords, d, br=1.0):
    x = np.zeros(int(d*SR))
    for at, ln, ns, g in chords:
        for q, nn in enumerate(ns):
            for dt in (-.0025, .0018, .004):
                m = int((ln+.35)*SR); t = np.arange(m)/SR; f = N(nn)*(1+dt); vib = .003*np.sin(2*np.pi*5.2*t)*np.clip(t-.25, 0, 1)
                ph = 2*np.pi*f*(t + np.cumsum(vib)/SR); e = np.minimum(1, t/.035)*np.where(t < ln, 1-.25*np.minimum(1, t/ln), .75*np.exp(-(t-ln)/.09)); bri = np.minimum(1, t/.06)*br
                s = sum(np.sin(k*ph)*k**-1.0*np.exp(-(k-1)*(.42-.17*bri)) for k in range(1, 14))*e; i = int(at*SR); r = min(m, len(x)-i); x[i:i+r] += g*s[:r]
    return x
def medal(ch, d, bells, tim=()):
    x = peak(fan(ch, d), 0); b = seq(bells, d, dec=.5)
    for at in tim: t = np.arange(int(.9*SR))/SR; s = np.sin(2*np.pi*(98*t+3*(1-np.exp(-t/.03))))*np.exp(-t/.22); i = int(at*SR); m = min(len(s), len(x)-i); x[i:i+m] += .5*s[:m]
    return fade(verb(peak(x, 0)*.8 + .3*b, 1.8, .3, 5000)[:int(d*SR)], .001, .8)
reg("medal_bronze", db=-3, syn=True)(lambda: medal([(0, .18, ("G3", "D4", "G4"), .8), (.22, .9, ("G3", "D4", "B4"), 1)], 2.2, [(.22, N("B5"), 1)], (.22,)))
reg("medal_silver", db=-3, syn=True)(lambda: medal([(0, .16, ("G3", "D4", "G4"), .8), (.2, .16, ("G3", "D4", "B4"), .85), (.4, 1.1, ("D4", "G4", "D5"), 1)], 2.6, [(.4, N("D6"), 1), (.5, N("G6"), .6)], (0, .4)))
reg("medal_gold", db=-3, syn=True)(lambda: medal([(0, .15, ("G3", "D4", "G4"), .8), (.18, .15, ("G3", "D4", "B4"), .85), (.36, .15, ("B3", "G4", "D5"), .9), (.56, .3, ("C4", "G4", "E5"), .95), (.92, 1.5, ("G3", "D4", "B4", "G5"), 1)], 3.6, [(.92, N("G6"), 1), (1.02, N("B6"), .7), (1.12, N("D7"), .5)], (0, .56, .92)))
reg("mission_complete", db=-3, syn=True)(lambda: medal([(0, .3, ("D3", "A3", "D4", "F#4"), .8), (.36, .3, ("G3", "B3", "D4", "G4"), .9), (.72, .3, ("A3", "C#4", "E4", "A4"), .95), (1.1, 1.7, ("D3", "A3", "D4", "F#4", "D5"), 1)], 4.0, [(1.1, N("D6"), 1), (1.2, N("F#6"), .6), (1.3, N("A6"), .5)], (0, .72, 1.1)))
reg("mission_failed", db=-3, syn=True)(lambda: bp(medal([(0, .45, ("D3", "A3", "D4", "F4"), .9), (.55, .45, ("C3", "G3", "C4", "Eb4"), .9), (1.1, 1.6, ("Bb2", "F3", "Bb3", "D4"), 1)], 3.8, [(1.1, N("D5"), .3)], (0, .55, 1.1)), None, 2600))
reg("ui_move", db=-12, syn=True)(lambda: fade(tone(1180, .06, ((1, 1, 1), (2.7, .3, .4)), .001, .012), .0005, .02))
reg("ui_select", db=-8, syn=True)(lambda: seq([(0, N("D6"), .8), (.045, N("A6"), 1)], .28, dec=.05, rv=(.3, .12)))
reg("ui_back", db=-9, syn=True)(lambda: seq([(0, N("A5"), 1), (.045, N("D5"), .9)], .28, dec=.05, rv=(.3, .12)))
reg("ui_error", db=-7, syn=True)(lambda: fade(np.concatenate([bp(tone(196, .11, BRASS, .004, .3), None, 1600), np.zeros(int(.04*SR)), bp(tone(185, .16, BRASS, .004, .2), None, 1600)]), .002, .05))
reg("unlock", db=-3, syn=True)(lambda: airy(seq([(i*.07, N(n), .6+.06*i) for i, n in enumerate(("D5", "F#5", "A5", "C#6", "E6", "A6"))], 1.9, dec=.4, rv=(1.6, .35)), .2))
def beepf(f, d, h=.18): t = np.arange(int(d*SR))/SR; return fade(np.sin(2*np.pi*f*t)+h*np.sin(4*np.pi*f*t)+h*.6*np.sin(6*np.pi*f*t), .004, .03)
reg("countdown_beep", db=-5, syn=True)(lambda: beepf(660, .16)); reg("countdown_go", db=-4, syn=True)(lambda: fade(beepf(1320, .55)*np.exp(-np.arange(int(.55*SR))/(.25*SR)), .002, .1))
reg("thermal_vario", db=-8, syn=True)(lambda: beepf(740, .13, .3))
@reg("stall_warning", db=-5, syn=True)
def _():
    t = np.arange(int(.9*SR))/SR; f = 420+14*np.sin(2*np.pi*6*t); p = 2*np.pi*np.cumsum(f)/SR; x = sum(np.sin(k*p)*k**-.7 for k in range(1, 12)); x = bp(x, 350, 4200); return fade(peak(x, 0)*(1+.15*np.sin(2*np.pi*23*t)), .02, .06)
@reg("warning_missile", db=-4, syn=True)
def _(): return np.concatenate([np.concatenate([beepf(f, .075, .35), np.zeros(int(.02*SR))]) for f in (1480, 1180)*4])
@reg("warning_pullup", db=-4, syn=True)
def _():
    o = []
    for _ in range(2):
        t = np.arange(int(.38*SR))/SR; f = 420*(1500/420)**(t/.38)**1.3; p = 2*np.pi*np.cumsum(f)/SR; o += [fade(sum(np.sin(k*p)*k**-1.2 for k in range(1, 7)), .02, .03), np.zeros(int(.09*SR))]
    return bp(np.concatenate(o), 300, 5000)
@reg("lock_beep", loop=True, db=-7, syn=True)
def _():
    y = np.zeros(int(1.0*SR))
    for i in range(4): place(y, beepf(1040, .07, .3), i*.25+.02)
    return y
@reg("lock_tone", loop=True, db=-8, syn=True)
def _():
    T = 1.; t = np.arange(int(T*SR))/SR; return (np.sin(2*np.pi*1560*t)+.3*np.sin(2*np.pi*3120*t))*(.8+.2*np.sin(2*np.pi*22*t)) + .25*np.sin(2*np.pi*780*t)
# ---------- prostředí (stereo ogg) ----------
def st(i, a, d, xf=3, lo=None, hi=None): x = fs(i, False, a, d+xf); x = bp(x, lo, hi) if lo or hi else x; x = loopify(x, xf, False); return x/x.std()
def fit(x, n): return np.stack([np.resize(x[:, c], n) for c in (0, 1)], 1)
@reg("alpine_valley", [454213, 733782, 494073], True, "ambience", -6)
def _():
    w = st(454213, 22, 44, 4, 60, 2500); n = len(w); b = fs(733782, False, 1, 33); b = b/b.std(); y = w*1.0
    for at, g, r in ((2, .55, 1), (23, .35, .97)):
        q = pitch(b, r)[:int(18*SR)]; e = np.clip(np.minimum(np.arange(len(q)), len(q)-np.arange(len(q)))/(2.5*SR), 0, 1)[:, None]; ii = (int(at*SR)+np.arange(len(q))) % n; y[ii] += q*e*g
    c = fs(494073, False, 2, 35); c = bp(c, 350, 2600); c = c/c.std(); cr = np.stack([verb(c[:, k], 2.8, 1.6, 2200, 5+k)[:len(c)] for k in (0, 1)], 1); cr /= cr.std()
    e = np.clip(np.minimum(np.arange(len(cr)), len(cr)-np.arange(len(cr)))/(5*SR), 0, 1)[:, None]; ii = (int(6*SR)+np.arange(len(cr))) % n; y[ii] += cr*e*.32; return y
@reg("winter_wind", [454213, 591664], True, "ambience", -4)
def _(): a = st(454213, 74, 33, 4, 50); b = fs(591664, False); b = loopify(b, 1, False); b = b/b.std(); return a + .7*np.stack([wrap(b[:, c], len(a)) for c in (0, 1)], 1)
@reg("fjord", [505271, 234055], True, "ambience", -6)
def _(): a = st(505271, 20, 50, 4, 70, 9000); b = st(234055, 4, 50, 4, 70); return a + .7*b[:len(a)]
@reg("hangar_room", [848923], True, "ambience", -10)
def _(): return st(848923, 78, 30, 4, 35)
def thun(i, a, b, r=1): return lambda: fade(bp(pitch(fs(i, False, a, b-a), r), 28), .05, 3)
reg("thunder_1", [744716], typ="ambience_oneshot")(thun(744716, .7, 13)); reg("thunder_2", [744720], typ="ambience_oneshot")(thun(744720, 3.2, 14, .92)); reg("thunder_3", [732992], typ="ambience_oneshot")(thun(732992, .5, 10.5, .85))

FAM = {"explosion_air": -18, "explosion_ground": -19, "flak_burst": -20, "bullet_hit_metal": -22.5, "bullet_whiz": -18, "ring_pass": -18, "flyby": -15, "missile_launch": -15.5, "gun_tail": -21, "thunder": -19}  # varianty stejně hlasité
def wavloop(p, n):
    """Doplní chunk smpl, aby Godot při importu poznal smyčku."""
    d = open(p, "rb").read(); c = struct.pack("<4sI9I6I", b"smpl", 60, 0, 0, int(1e9/SR), 60, 0, 0, 0, 1, 0, 0, 0, 0, n-1, 0, 0); d = d + c
    open(p, "wb").write(d[:4] + struct.pack("<I", len(d)-8) + d[8:])
if __name__ == "__main__":
    want = sys.argv[1:]; mf = f"{TMP}/sfx_meta.json"; M = json.load(open(mf)) if os.path.exists(mf) else {}
    for key, r in R.items():
        if want and key not in want: continue
        globals()["rng"] = np.random.default_rng(zlib.crc32(key.encode()))
        import dsp, synth; dsp.rng = synth.rng = rng
        x = r["fn"](); lp = r["loop"]
        ogg = r["type"].startswith("ambience") or key in ("fire_loop", "rain_loop")
        if lp: x = loud(x - x.mean(0), -20, -1.5)
        else:
            x = peak(x, -3); fam = next((v for k, v in FAM.items() if key.startswith(k)), None)
            if fam: x = loud(x, fam, -3); x = peak(x, -3) if np.abs(x).max() < .6 else x
        f = f"sfx/{key}.{'ogg' if ogg else 'wav'}"; p = save(x, f)
        if lp and not ogg: wavloop(p, len(x))
        M[key] = dict(file=f, type=r["type"], loop=lp, db=r["db"], src=r["src"], syn=r["syn"], dur=round(len(x)/SR, 2)); print(key, f"{len(x)/SR:.2f}s", flush=True)
        json.dump(M, open(mf, "w"), indent=1)
    json.dump(M, open(mf, "w"), indent=1)
