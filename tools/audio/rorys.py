"""Zvuky letounů Rorýs a Vážka a robota Šroubka, celé z vlastní syntézy. Zapíše WAV do game/audio/sfx a doplní index.json.
Spouští se po index_build.py. usage: python rorys.py"""
import json
from synth import *
T_ = lambda d: np.arange(int(d*SR))/SR
def glide(f0, f1, d, tau): t = T_(d); return 2*np.pi*np.cumsum(f1 + (f0-f1)*np.exp(-t/tau))/SR
def norm(x): return x/np.sqrt(np.mean(x**2)+1e-15)
def noise(d, lo, hi, order=2): return norm(bp(rng.standard_normal(int(d*SR)), lo, hi, order))
def sat(x, d): return np.tanh(x*d)/np.tanh(d)
OUT = {}
def reg(k, xs, loop=False, db=0.0):
    fs_ = []
    for i, x in enumerate(xs):
        n = f"sfx/{k}{'' if len(xs) == 1 else '_%d' % (i+1)}.wav"; save(x, n); fs_.append((n, round(len(x)/SR, 2)))
    OUT[k] = dict(files=[a for a, _ in fs_], type="sfx_loop" if loop else "sfx", loop=loop, volume_db=db, durations=[b for _, b in fs_], credits=[dict(title="Vlastní syntéza", author="projekt", license="vlastní", license_url="", source="", modified=False)])
# --- laser: ostrý výboj v ohřátém vzduchu, krátký klesající tón a tlaková rána
def laser(p, seed):
    d = .42; t = T_(d); ph = glide(2600*p, 230*p, d, .030); y = (np.sin(ph) + .45*np.sin(2.02*ph) + .30*np.sin(3.51*ph+.4*np.sin(ph)))*np.exp(-t/.060)
    y *= 1 + .45*np.sign(np.sin(2*np.pi*(118+7*seed)*t))*np.exp(-t/.05)                      # rozechvění výboje
    crack = noise(d, 2200, 11000)*np.exp(-t/.0065)*1.1; air = noise(d, 500, 4200)*np.exp(-t/.045)*.22
    thump = np.sin(glide(190, 46, d, .020))*np.exp(-t/.075)*1.5
    return fade(loud(fade(sat(verb(y*.9 + crack + air + thump, .5, .16, 4200, seed)[:int(.62*SR)], 1.5), .0006, .16), -13.5), .0006, .05)
reg("laser_shot", [laser(p, s) for p, s in ((1, 1), (1.06, 2), (.95, 3), (1.02, 4))], db=-3)
def tail():
    d = 1.5; t = T_(d); x = noise(d, 300, 3000)*np.exp(-t/.30)*.5 + np.sin(glide(900, 180, d, .35))*np.exp(-t/.28)*.18 + sum(np.exp(-np.maximum(t-a, 0)/.03)*(t > a)*np.sin(2*np.pi*f*t)*.12 for a, f in ((.16, 2100), (.31, 2500), (.52, 1900)))
    return fade(loud(verb(x, 1.2, .3, 3500), -20), .003, .6)
reg("laser_tail", [tail()], db=-4)
# --- prstencový motor: hučení prstence s rázy, svist lopatek a proud vzduchu
def ring():
    T = 8.; t = T_(T); w = np.cumsum(wobble(T, .004))/SR; q = lambda f: round(f*T)/T; y = np.zeros(len(t))
    for f, a in ((58, 1), (58.5, .8), (116, .7), (117.25, .5), (174, .45), (232.5, .30), (349, .20), (464, .14), (698, .08)): y += a*np.sin(2*np.pi*q(f)*(t+w) + rng.uniform(0, 6))
    y = sat(norm(y)*.7, 1.6); whine = sum(a*np.sin(2*np.pi*q(f)*(t+w) + b*np.sin(2*np.pi*q(6)*t)) for f, a, b in ((1508, .10, .3), (1511, .08, .2), (3016, .05, .5), (4524, .02, .4)))
    return ceq(norm(y) + whine*1.5 + .55*cnoise(T, band(90, 1400, -2)) + .16*cnoise(T, band(1800, 7000, -3)), (30, -14), (50, 0), (3000, 0), (9000, -9), (16000, -24))
reg("engine_ring", [loud(ring(), -17)], True)
def roar():
    T = 6.; t = T_(T); q = lambda f: round(f*T)/T; tear = np.maximum(cnoise(T, band(18, 60)), 0)**1.5; n = cnoise(T, band(70, 2400, -3)); y = n*(.55 + .55*tear) + .5*cnoise(T, band(28, 90)) + .25*cnoise(T, band(2500, 8000, -2))*(.4+.8*tear) + .30*np.sin(2*np.pi*q(87)*t+1.5*np.sin(2*np.pi*q(29)*t))
    return ceq(sat(norm(y)*.6, 1.7), (25, -12), (45, 0), (5000, 0), (15000, -18))
reg("ring_boost", [loud(roar(), -15)], True)
# --- sonický třesk: dvě rázové vlny těsně po sobě a doznívání v údolí
def boom_():
    d = 3.4; t = T_(d); x = np.zeros(len(t))
    for a, g in ((.004, 1.), (.105, .8)): s = t-a; k = s > 0; x += g*k*(np.exp(-np.maximum(s, 0)/.012)*2.4*np.sin(2*np.pi*46*np.maximum(s, 0)+1.4) + np.exp(-np.maximum(s, 0)/.09)*1.2*np.sin(2*np.pi*31*np.maximum(s, 0))) + g*k*np.exp(-np.maximum(s, 0)/.007)*noise(d, 150, 5200)*.9
    x += noise(d, 25, 190)*np.exp(-t/.7)*.45*np.minimum(1, t/.05); return fade(loud(sat(verb(x, 2.6, .35, 1500, 9)[:int(d*SR)], 1.4), -13), .001, 1.2)
reg("sonic_boom", [boom_()])
# --- skládání křídel: hydraulický pohon a dosednutí zámku
def fold(up):
    d = .85; t = T_(d); f = 150 + (260 if up else -40)*t/d + (0 if up else 220)*(1-t/d); ph = 2*np.pi*np.cumsum(f)/SR; e = np.minimum(1, t/.05)*np.minimum(1, (d-t)/.09); y = (sat(np.sin(ph)+.5*np.sin(2*ph)+.4*np.sin(5*ph), 1.5)*.30 + noise(d, 700, 4200)*.10)*e
    c = np.zeros(int(.35*SR)); tt = T_(.35); c += (np.sin(2*np.pi*92*tt)*np.exp(-tt/.04) + .5*np.sin(2*np.pi*410*tt)*np.exp(-tt/.018) + noise(.35, 900, 6000)*np.exp(-tt/.006)*.5); return fade(loud(verb(np.concatenate([y, c]), .5, .15, 4000), -19), .003, .12)
reg("wing_fold", [fold(True), fold(False)], db=-3)
# --- Šroubek: krátké bublavé tóny z malého reproduktoru a cvaknutí relé
def talk(notes):
    out = []
    for f0, f1, d in notes:
        t = T_(d); f = f0+(f1-f0)*np.sin(np.pi/2*t/d); ph = 2*np.pi*np.cumsum(f)/SR; y = np.sin(ph + 1.6*np.sin(ph*.5)*np.exp(-t/.10)) + .25*np.sin(3*ph); e = np.minimum(1, t/.008)*np.minimum(1, (d-t)/.03); c = noise(d, 1800, 7000)*np.exp(-t/.0022)*.6; out += [y*e*(.8+.2*np.sin(2*np.pi*27*t)) + c, np.zeros(int(.028*SR))]
    x = bp(np.concatenate(out), 260, 4200); return fade(loud(verb(sat(norm(x)*.5, 1.8), .25, .12, 3500), -20), .002, .05)
reg("robot_talk", [talk(n) for n in (((340, 480, .10), (480, 430, .09), (560, 720, .16)), ((520, 380, .12), (400, 400, .07), (400, 610, .14)), ((300, 330, .07), (300, 330, .07), (450, 640, .18)), ((620, 470, .16), (470, 520, .10)))], db=-4)
def done(): return talk(((420, 430, .09), (530, 540, .09), (640, 850, .22)))
reg("robot_done", [done()], db=-3)
# --- sváření: shluky výbojů kolem 100 Hz s praskáním
def weld():
    T = 4.; n = int(T*SR); x = np.zeros(n); m = int(.012*SR); tk = np.arange(m)/SR; a = np.clip(1+.8*wobble(T, 1.)[:n], .1, 2)
    for i in range(int(T*100)):
        if rng.random() < .12: continue
        at = (i + rng.normal(0, .10))/100 % T; h = rng.standard_normal(m)*np.exp(-tk/rng.uniform(.0008, .004)); place(x, h, at, a[int(at*SR) % n]*rng.uniform(.4, 1.3))
    for i in range(150): h = rng.standard_normal(int(.004*SR))*np.exp(-T_(.004)[:int(.004*SR)]/.0006); place(x, h, rng.uniform(0, T), rng.uniform(1, 4))
    return ceq(norm(x) + .22*cnoise(T, band(2500, 9000)), (120, -20), (500, -4), (2500, 0), (7000, 1), (14000, -10))
reg("weld_loop", [loud(weld(), -22)], True, -2)
# --- Vážka: dvojice výkyvných motorů s jemným rázováním, bzukot křídel
def dragon():
    T = 8.; t = T_(T); w = np.cumsum(wobble(T, .005))/SR; w2 = np.cumsum(wobble(T, .006))/SR; q = lambda f: round(f*T)/T; y = np.zeros(len(t))
    for f, a in ((92, 1), (184, .75), (276, .5), (368, .38), (552, .24), (828, .13), (1104, .08)): y += a*np.sin(2*np.pi*q(f)*(t+w) + rng.uniform(0, 6)) + a*.9*np.sin(2*np.pi*q(f*1.0165)*(t+w2) + rng.uniform(0, 6))
    y = sat(norm(y)*.7, 1.5); buzz = .6 + .4*np.maximum(np.sin(2*np.pi*q(31)*t), 0)**2; air = cnoise(T, band(500, 5200, -2))*buzz
    whine = sum(a*np.sin(2*np.pi*q(f)*(t+w) + b*np.sin(2*np.pi*q(5)*t)) for f, a, b in ((2210, .07, .4), (2246, .06, .3), (4420, .03, .5)))
    return ceq(norm(y)*buzz + whine*1.4 + .42*air + .30*cnoise(T, band(80, 700, -2)), (40, -14), (80, 0), (3000, 0), (9000, -8), (16000, -24))
reg("engine_vazka", [loud(dragon(), -17)], True)
# --- servo: krátké přehození křídel a ocasu, na konci měkký doraz
def servo(up, seed):
    d = .26; t = T_(d); f = 420 + (520 if up else -170)*np.minimum(t/.14, 1)**.7; ph = 2*np.pi*np.cumsum(f)/SR; e = np.minimum(1, t/.006)*np.exp(-np.maximum(t-.10, 0)/.035)
    y = (sat(np.sin(ph)+.6*np.sin(2.01*ph)+.3*np.sin(5.02*ph), 1.8)*.5 + noise(d, 1200, 6500)*.22)*e; tk = np.maximum(t-.12, 0); y += (t > .12)*(np.sin(2*np.pi*145*tk)*np.exp(-tk/.020)*.9 + noise(d, 600, 3500)*np.exp(-tk/.005)*.4)
    return fade(loud(verb(y, .3, .12, 3800, seed), -21), .002, .08)
reg("vazka_servo", [servo(True, 1), servo(False, 2), servo(True, 3), servo(False, 4)], db=-4)
# --- obrácení tahu: motory se přehodí dopředu a proud vzduchu narazí na letoun
def brzda():
    d = 1.3; t = T_(d); e = np.minimum(1, t/.09)*np.exp(-np.maximum(t-.25, 0)/.32); y = noise(d, 90, 1500)*e*.8 + noise(d, 1500, 7000)*e*.25*(.6+.4*np.sin(2*np.pi*27*t)); y += np.sin(glide(150, 52, d, .12))*np.exp(-t/.20)*1.1
    return fade(loud(sat(verb(y, .9, .22, 3000, 6)[:int(d*SR)], 1.4), -16), .003, .5)
reg("vazka_brzda", [brzda()], db=-2)
# --- Poštolka: zvedací ventilátor s pískáním lopatek a otevírání krytů
def fan():
    T = 6.; t = T_(T); w = np.cumsum(wobble(T, .003))/SR; q = lambda f: round(f*T)/T; y = np.zeros(len(t))
    for f, a in ((112, 1), (224, .6), (336, .35), (448, .25), (672, .15)): y += a*np.sin(2*np.pi*q(f)*(t+w) + rng.uniform(0, 6))
    whine = sum(a*np.sin(2*np.pi*q(f)*(t+w) + b*np.sin(2*np.pi*q(7)*t) + rng.uniform(0, 6)) for f, a, b in ((1456, .55, .5), (1463, .35, .3), (2912, .22, .6), (4368, .08, .5)))
    chop = .8 + .2*np.sin(2*np.pi*q(28)*t); return ceq(sat(norm(y)*.6, 1.4)*.8 + whine*.55 + 1.0*cnoise(T, band(120, 2600, -3))*chop + .25*cnoise(T, band(2600, 9000, -3)), (40, -12), (90, 0), (4000, 0), (10000, -8), (16000, -22))
reg("lift_fan", [loud(fan(), -17)], True)
def kryty():
    d = 1.5; t = T_(d); f = 118 + 60*np.minimum(t/.5, 1) - 30*np.maximum(t-1.0, 0); ph = 2*np.pi*np.cumsum(f)/SR; e = np.minimum(1, t/.06)*np.clip((1.18-t)/.12, 0, 1)
    y = (sat(np.sin(ph)+.6*np.sin(2.01*ph)+.35*np.sin(7.03*ph), 1.6)*.32 + noise(d, 500, 3600)*.12)*e
    for a, g in ((.03, .7), (.42, .45), (1.15, 1.)): s = np.maximum(t-a, 0); y += (t > a)*g*(np.sin(2*np.pi*74*s)*np.exp(-s/.05) + .5*np.sin(2*np.pi*310*s)*np.exp(-s/.02) + noise(d, 700, 5000)*np.exp(-s/.007)*.5)
    return fade(loud(verb(y, .6, .16, 3600, 12)[:int(d*SR)], -19), .003, .2)
reg("f35_kryty", [kryty()], db=-2)
p = f"{ROOT}/index.json"; j = json.load(open(p)); (j["sounds"] if "sounds" in j else j).update(OUT); raw = open(p).read(); ind = 1 if raw.startswith("{\n \"") else 2 if raw.startswith("{\n  \"") else None
open(p, "w").write(json.dumps(j, ensure_ascii=False, indent=ind) + ("\n" if raw.endswith("\n") else ""))
for k, v in OUT.items(): print(k, v["durations"], "%.1f LUFS" % lufs(load(f"{ROOT}/{v['files'][0]}", True)))
