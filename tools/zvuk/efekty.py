"""Sestaví zvukové efekty do game/audio/efekty. efekty.py [klíč...]
Zvonkohra, harfa, marimba a pizzicato (VSCO 2 CE, CC0) drží všechny kouzelné zvuky v jedné stupnici C D E G A, takže ladí s hudbou i mezi sebou."""
import sys
from nastroje import *
PENTA = [0, 2, 4, 7, 9]
E = {}    # klíč -> (funkce, cílová hlasitost, smyčka)
def ef(k, cil=-17, sm=False):
    def d(f): E[k] = (f, cil, sm); return f
    return d
def r_(a, b): return float(rng.uniform(a, b))
def skrtnuti(T, lo, hi, vrch=.45, q=1.2):
    """Švihnutí: šum s pásmem, které vyjede a sjede."""
    n = int(T*SR); x = nahodny(T); out = np.zeros(n); B = 512; w = np.hanning(2*B); t = np.linspace(0, 1, n)
    for i in range(0, n-2*B, B):
        c = lo*(hi/lo)**np.sin(np.pi*min(1, t[i]/vrch*.5 if t[i] < vrch else .5+.5*(t[i]-vrch)/(1-vrch)))
        X = np.fft.rfft(x[i:i+2*B]*w); f = np.maximum(np.fft.rfftfreq(2*B, 1/SR), 1); out[i:i+2*B] += np.fft.irfft(X*np.exp(-(np.log2(f/c)*q)**2))*w**.5
    return spicka(out*obal(n, (0, 0), (vrch*.7, .7), (vrch, 1), (.75, .35), (1, 0)), 0)
def trpyt(T, kolik, lo=84, hi=103, g=.3, klesa=True, nastr="glock"):
    """Hrst třpytivých tónů z pentatoniky."""
    m = Mix(T); st = [n_ for n_ in range(lo, hi+1) if n_ % 12 in PENTA]
    for i in range(kolik):
        c = (i + r_(0, .7))/kolik*T; m.pridej(n(nastr, st[int(rng.integers(len(st)))], .5, g*(1-.6*c/T if klesa else .5+.5*c/T), .35), c)
    return m.x
def beh(noty, krok, nastr="harfa", g=.5, T=.9, roste=0.):
    m = Mix(.1)
    for i, q in enumerate(noty): m.pridej(n(nastr, q, T, g*(1+roste*i/len(noty)), .3), i*krok)
    return m.x
def akord(noty, nastr="harfa", g=.4, T=1.2, rozklad=.02): return beh(noty, rozklad, nastr, g, T)
def zvon(q, T=1.2, g=.8): return spicka(n("glock", q, T, 1, .6) + np.pad(.35*n("harfa", q-12, T, 1, .5), (0, 0))[:int((T+.6)*SR)] if False else n("glock", q, T, 1, .6), 0)*g
def bum(f0=120, f1=48, T=.18, g=1.): n_ = int(T*SR); return sweep(f0, f1, T)*np.exp(-np.linspace(0, 5, n_))*g
def kapnuti(f=900, T=.09, g=1., nahoru=1.9): n_ = int(T*SR); return sweep(f, f*nahoru, T)*np.exp(-np.linspace(0, 6, n_))*np.minimum(1, np.arange(n_)/60)*g
def delka(x, T, b=.08): return okraje(x[:int(T*SR)], .001, min(b, T/2))

# --- kroky a pohyb ---
def krok(i, ids, hp, lp, r=1., T=.32): return delka(vyska(bp(orez(fs(ids[i]), -34), hp, lp), r), T, .08)
E["krok_trava"] = ([lambda i=i: krok(i, [421128, 421129, 421130, 421131], 150, 9000, 1.12) for i in range(4)], -25, False)
E["krok_kamen"] = ([lambda i=i: krok(i, [517126, 517137, 390763, 517126], 160, 9000, [1.1, 1.12, 1.0, 1.24][i], .22) for i in range(4)], -25, False)
E["krok_drevo"] = ([lambda i=i: krok(i, [421140, 421152, 421149, 421148], 110, 8000, [1, 1, 1.05, 1.05][i], .22) for i in range(4)], -25, False)
E["krok_snih"] = ([lambda i=i: krok(i, [384421, 384422, 384423, 384424], 180, 9000, 1.15, .4) for i in range(4)], -25, False)
def latka(i, r=1.1): return bp(orez(fs(i), -30), 250, 9000)*1.
def skok(v):
    m = Mix(.1); T = .17; k = int(T*SR); m.pridej(sweep(330*v, 760*v, T, harm=((1, 1), (2, .18), (3, .05)))*obal(k, (0, 0), (.08, 1), (.5, .6), (1, 0)), 0, .5)
    m.pridej(spicka(delka(latka(494794 if v == 1 else 494789), .28), 0), 0, .35); m.pridej(n("pizz", 72 if v == 1 else 74, .15, 1), .0, .25); return m.x
E["skok"] = ([lambda: skok(1.), lambda: skok(1.09)], -21, False)
@ef("dopad", -21)
def _():
    m = Mix(.1); m.pridej(bum(130, 55, .14), 0, .8); m.pridej(spicka(krok(1, [421128, 421129], 120, 7000, .85), 0), .004, .5); m.pridej(spicka(delka(latka(494791), .2), 0), .01, .2); return m.x
@ef("drep", -24)
def _():
    m = Mix(.1); m.pridej(spicka(delka(latka(494789), .3), 0), 0, .8); T = .14; m.pridej(sweep(420, 230, T, harm=((1, 1), (2, .15)))*obal(int(T*SR), (0, 0), (.15, 1), (1, 0)), 0, .22); return m.x

# --- štětec a barvy ---
def stetec(v):
    m = Mix(.1); T = [.30, .27, .33][v]; m.pridej(skrtnuti(T, [420, 520, 360][v], [2600, 3100, 2300][v]), 0, .75)
    m.pridej(spicka(bp(delka(fs(86114, [.25, 1.15, 2.05][v], .3), .3, .15), 500, 9000), 0), .02, .3); m.pridej(trpyt(.35, 5, 86, 105, .5), .10, .55); return dozvuk(m.x, .7, .22)
E["stetec"] = ([lambda v=v: stetec(v) for v in range(3)], -20, False)
@ef("namoceni", -18)
def _():
    m = Mix(.1); m.pridej(spicka(orez(fs(737233), -35), 0), 0, .8); m.pridej(spicka(orez(fs(882265), -35), 0), .03, .5)
    for i, f in enumerate((700, 980, 1250)): m.pridej(kapnuti(f, .07), .16+.07*i, .35-.08*i)
    m.pridej(beh([76, 79], .08, "glock", .3, .4), .18); return dozvuk(m.x, .6, .15)
@ef("vymyti", -19)
def _():
    m = Mix(.1); m.pridej(spicka(orez(fs(737232), -35), 0), 0, .7); m.pridej(spicka(orez(fs(737234), -35), 0), .22, .7); m.pridej(spicka(vyska(orez(fs(737232), -35), 1.2), 0), .46, .5)
    m.pridej(skrtnuti(.6, 900, 2600), .05, .2); m.pridej(beh([84, 88], .1, "glock", .16, .5), .75); return dozvuk(m.x, .6, .15)
@ef("spatna_barva", -20)
def _():
    m = Mix(.1)
    for i, q in enumerate((64, 60)): m.pridej(n("marimba", q, .22, .8, .1), i*.17); m.pridej(n("fagot_st", q-12, .16, .5, .05), i*.17); m.pridej(n("pizz", q, .16, .5, .05), i*.17)
    return dozvuk(m.x, .4, .1)
@ef("rozliti", -16)
def _():
    m = Mix(2.0); m.pridej(spicka(orez(fs(445109), -35), 0), 0, .35); m.pridej(spicka(orez(fs(737234), -35), 0), .02, .4)
    m.pridej(skrtnuti(1.5, 260, 2400, .6), .0, .35); st = [q for q in range(55, 97) if q % 12 in PENTA]; m.pridej(beh(st, .062, "harfa", .35, .9, .8), .05)
    m.pridej(trpyt(1.3, 16, 84, 105, .4, klesa=False), .45, .7); m.pridej(akord([72, 76, 79, 84, 88], "glock", .28, 1.2, .025), 1.25); m.pridej(akord([48, 55, 60, 64], "harfa", .5, 1.3, .02), 1.25)
    z = spicka(delka(bp(fs(880769, 0, 3.0), 400), 2.6, 1.), 0); m.pridej(z, .1, .22); return delka(dozvuk(m.x, 1.3, .28), 3.0, .8)

# --- sbírání a úspěch ---
def kapka(v):
    m = Mix(.1); m.pridej(kapnuti([1050, 1180, 940][v], .06), 0, .35); m.pridej(n("glock", 84, .45, .9, .4), .022); m.pridej(n("harfa", 72, .3, .35, .25), .022)
    if v: m.pridej(n("glock", [0, 96, 91][v], .3, .16, .3), .05)
    return dozvuk(m.x, .6, .16)
E["kapka"] = ([lambda v=v: kapka(v) for v in range(3)], -19, False)
@ef("pismeno", -16)
def _():
    m = Mix(.1); m.pridej(beh([60, 64, 67, 72, 76, 79, 84], .055, "harfa", .5, 1.2, .4)); m.pridej(beh([79, 84, 88, 91], .13, "glock", .7, .9), .38); m.pridej(n("fletna_st", 79, .13, .35), .38); m.pridej(n("fletna_st", 84, .13, .35), .51); m.pridej(n("fletna_st", 88, .13, .35), .64); m.pridej(n("fletna", 91, .7, .4, .4), .77)
    m.pridej(akord([48, 60, 67, 76], "harfa", .5, 1.4), .77); m.pridej(bici("Percussion/BellTree_Stroke1*"), .6, .14); return delka(dozvuk(m.x, 1.2, .25), 2.4, .7)
@ef("srdicko", -18)
def _():
    m = Mix(.1)
    for c, q in ((0, (72, 76)), (.16, (76, 79)), (.34, (79, 84))): [m.pridej(n("harfa", a, .8, .6, .4), c) for a in q]; m.pridej(n("glock", q[1], .6, .35, .4), c)
    m.pridej(n("smycce", 72, .5, .16, .4), .25); return delka(dozvuk(m.x, .9, .22), 1.4, .5)
@ef("spravne", -18)
def _(): m = Mix(.1); m.pridej(beh([79, 84, 88], .085, "glock", .8, .6)); m.pridej(beh([67, 72, 76], .085, "pizz", .6, .3)); m.pridej(n("harfa", 60, .8, .5, .4), .17); return delka(dozvuk(m.x, .8, .2), 1.1, .4)
@ef("vyreseno", -16)
def _():
    m = Mix(.1); b = .125   # G C E | G - E G | C
    for i, (q, d) in enumerate(((67, 1), (72, 1), (76, 1), (79, 2), (76, 1), (79, 1), (84, 5))):
        c = b*sum((1, 1, 1, 2, 1, 1, 5)[:i]); m.pridej(n("glock", q+12 if q < 79 else q+5 if q == 79 and False else q+12 if q <= 84 else q, .5, .45, .4), c); m.pridej(n("fletna_st" if d < 3 else "fletna", q, b*d*.9, .55, .08 if d < 3 else .4), c); m.pridej(n("pizz", q, .2, .5), c)
    for c, ch in ((0, (48, 55, 64)), (3, (52, 60, 67)), (5, (43, 59, 65)), (7, (48, 60, 64, 67, 72))): [m.pridej(n("harfa", q, 1.1, .4, .4), c*b + .012*j) for j, q in enumerate(ch)]
    m.pridej(n("basa_pizz", 36, .6, .5, .2), 7*b); m.pridej(bici("Percussion/Triangle6-Hit_v2_rr1*")[:int(1.0*SR)], 7*b, .12); m.pridej(trpyt(.7, 9, 88, 105, .25), 7*b+.05); return delka(dozvuk(m.x, 1.2, .24), 2.5, .8)
@ef("kontrolni_bod", -18)
def _():
    m = Mix(.1); m.pridej(spicka(orez(fs(737233), -35), 0), 0, .3); m.pridej(beh([60, 67, 72, 76], .09, "harfa", .55, 1.1), .06); m.pridej(beh([84, 91], .14, "glock", .55, .9), .33)
    for i in range(4): m.pridej(kapnuti(620*1.25**i, .08), .05+.09*i, .22)
    return delka(dozvuk(m.x, 1., .24), 1.6, .6)
def zvonek(q):
    m = Mix(.1); m.pridej(spicka(n("glock", q, 1.0, 1, .7), 0)); m.pridej(spicka(n("harfa", q, .6, 1, .6), 0), 0, .2); return delka(dozvuk(m.x, .9, .18), 1.7, .8)
for i, q in enumerate((72, 74, 76, 79, 81, 84), 1): E[f"zvonek_{i}"] = ((lambda q=q: zvonek(q)), -18, False)
@ef("truhla", -17)
def _():
    m = Mix(.1); m.pridej(spicka(orez(fs(771164), -40), 0), 0, .55); m.pridej(beh([67, 72, 76, 79, 84, 88], .05, "harfa", .4, 1.), .55); m.pridej(akord([84, 88, 91], "glock", .4, .9, .05), .9); m.pridej(trpyt(.6, 8, 86, 103, .22), .95); return delka(dozvuk(m.x, 1., .22), 2.2, .7)
@ef("klic", -18)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(788310), -35), 0), 0, .7); m.pridej(beh([88, 91], .09, "glock", .22, .5), .3); return dozvuk(m.x, .6, .15)
@ef("odemknuti", -18)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(422852), -35), 0), 0, .9); m.pridej(bici("Percussion/LogDrumLo_MedM_v2_rr1*"), .32, .35); m.pridej(akord([72, 79, 84], "harfa", .25, .8, .04), .5); m.pridej(n("glock", 88, .6, .15, .4), .6); return delka(dozvuk(m.x, .7, .16), 1.4, .5)

# --- zranění a návrat ---
@ef("au", -19)
def _(): m = Mix(.1); m.pridej(n("marimba", 67, .15, .8, .08), 0); m.pridej(n("marimba", 60, .2, .8, .1), .07); m.pridej(spicka(orez(fs(882275), -35), 0), 0, .45); m.pridej(bum(170, 80, .1), 0, .5); return dozvuk(m.x, .4, .1)
@ef("pad", -20)
def _():
    T = .95; k = int(T*SR); t = np.arange(k)/SR; f = 1500*(330/1500)**(t/T)*(1+.02*np.sin(2*np.pi*7*t)); x = np.sin(2*np.pi*np.cumsum(f)/SR) + .12*np.sin(4*np.pi*np.cumsum(f)/SR)
    s = bp(nahodny(T), 900, 5000)*.05; m = Mix(.1); m.pridej((x + s)*obal(k, (0, 0), (.05, .8), (.7, .7), (1, 0)), 0, .7); m.pridej(spicka(orez(fs(882265), -35), 0), T-.02, .5); return dozvuk(m.x, .6, .15)
@ef("navrat", -19)
def _(): m = Mix(.1); m.pridej(spicka(delka(fs(882270, 0, 1.0), .9, .3), 0), 0, .5); m.pridej(spicka(orez(fs(882269), -35), 0), .75, .7); m.pridej(beh([72, 76, 79, 84], .07, "harfa", .45, .7), .72); m.pridej(n("glock", 91, .5, .35, .4), 1.0); return delka(dozvuk(m.x, .8, .2), 1.8, .5)

# --- předměty a mechanismy ---
@ef("paka", -19)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(696746), -35), 0), 0, .8); m.pridej(bici("Percussion/LogDrumHi_MedM_v2_rr1*"), .16, .5); m.pridej(n("pizz", 67, .2, .3), .16); return delka(dozvuk(m.x, .4, .1), .8, .2)
@ef("deska_dolu", -19)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(743243), -35), 0), 0, .7); m.pridej(bum(110, 60, .12), .05, .6); m.pridej(n("marimba", 55, .25, .5, .1), .06); m.pridej(n("glock", 79, .3, .18, .3), .08); return delka(dozvuk(m.x, .5, .12), .8, .3)
@ef("deska_nahoru", -21)
def _(): m = Mix(.1); m.pridej(spicka(vyska(orez(fs(743245), -35), 1.12), 0), 0, .7); m.pridej(n("marimba", 60, .2, .45, .1), .05); m.pridej(n("marimba", 55, .2, .25, .1), .0); return delka(dozvuk(m.x, .4, .1), .6, .2)
@ef("bedna_tlaceni", -24, True)
def _(): x = bp(fs(327909, .8, 3.6), 90, 5000); return smycka(eq(x, (90, 0), (400, 2), (2500, -4), (6000, -12)), .6)
@ef("bedna_dopad", -18)
def _(): m = Mix(.1); m.pridej(bici("Percussion/LogDrumLo_MedM_v3_rr1*"), 0, .8); m.pridej(bum(140, 50, .2), 0, .8); m.pridej(bici("Percussion/LogDrumLo_MedM_v1_rr2*"), .09, .3); m.pridej(spicka(krok(0, [421140], 100, 7000), 0), 0, .4); return delka(dozvuk(m.x, .4, .1), .7, .3)
@ef("brana", -18)
def _(): m = Mix(.1); m.pridej(spicka(orez(bp(fs(788015), 90, 8000), -28), 0), 0, .8); m.pridej(bum(120, 45, .25), 1.9, .5); m.pridej(bici("Percussion/LogDrumLo_MedM_v3_rr2*"), 1.9, .5); m.pridej(akord([55, 60, 67], "harfa", .16, 1., .06), 1.95); return delka(dozvuk(m.x, .8, .15), 2.8, .5)
@ef("most", -17)
def _():
    m = Mix(.1); st = [q for q in range(60, 90) if q % 12 in PENTA]
    for i, q in enumerate(st): m.pridej(n("marimba", q, .22, .55, .1), i*.075); m.pridej(n("glock", q+12, .5, .22+.02*i, .4), i*.075)
    m.pridej(skrtnuti(1.0, 400, 2600, .8), 0, .18); m.pridej(akord([60, 67, 72, 76, 84], "harfa", .4, 1.3, .015), 1.0); return delka(dozvuk(m.x, 1., .25), 2.2, .7)
@ef("skok_houba", -18)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(882272), -35), 0), 0, .8); T = .22; m.pridej(sweep(220, 700, T, harm=((1, 1), (2, .3)))*obal(int(T*SR), (0, 0), (.08, 1), (1, 0)), 0, .35); m.pridej(beh([72, 79, 84], .05, "pizz", .5, .2), .03); return delka(dozvuk(m.x, .5, .12), 1.1, .4)
@ef("gejzir", -21, True)
def _():
    T = 6.; a = smycka(bp(fs(36086, 3, T+1), 150, 9000), 1., False)[:int(T*SR)]; b = kruh_sum(T, pasmo(250, 3500, -3))*(1+vlneni(T, .15)); k = kruh_sum(T, pasmo(60, 200, -3)); m = min(len(a), len(b)); y = spicka(a[:m], 0)*.8 + .10*b[:m] + .05*k[:m]; return smycka(y, .4, False)
@ef("stonek_roste", -18)
def _():
    m = Mix(.1); st = [q for q in range(48, 86) if q % 12 in PENTA]
    for i, q in enumerate(st): m.pridej(n("pizz" if q > 55 else "cello_pizz", q, .18, .5+.02*i, .1), i*.07)
    T = 1.15; k = int(T*SR); t = np.arange(k)/SR; f = 140*(520/140)**(t/T)*(1+.05*np.sin(2*np.pi*11*t)); m.pridej(bp(S.sawtooth(2*np.pi*np.cumsum(f)/SR, .3), 200, 2200)*obal(k, (0, 0), (.2, 1), (.9, 1), (1, 0)), 0, .10)
    l = bp(fs(353125), 1200, 9000); [m.pridej(spicka(delka(vyska(l, 1+.12*i), .3), 0), .15+.28*i, .22) for i in range(4)]; m.pridej(spicka(orez(fs(882264), -35), 0), 1.13, .45); m.pridej(n("glock", 88, .6, .4, .4), 1.15); return delka(dozvuk(m.x, .8, .18), 2.0, .5)
@ef("ohen", -23, True)
def _(): return smycka(bp(fs(558967, 1, 9), 100, 11000), 1., False)
@ef("led_taje", -19)
def _():
    m = Mix(1.6); m.pridej(spicka(delka(bp(fs(262635), 500, 11000), .6, .3), 0), 0, .8); s = bp(nahodny(1.1), 3000, 9000)*obal(int(1.1*SR), (0, 0), (.1, 1), (1, 0)); m.pridej(spicka(s, 0), .05, .10)
    for i in range(9): m.pridej(kapnuti(r_(700, 1600), .07), .35+.13*i+r_(0, .05), .35)
    m.pridej(beh([100, 96, 93, 91, 88, 84, 81, 79], .11, "glock", .16, .6), .3); return delka(dozvuk(m.x, .9, .22), 2.2, .6)
@ef("oblacek", -20)
def _(): m = Mix(.1); m.pridej(skrtnuti(.55, 250, 1100, .35, 1.), 0, .5); m.pridej(spicka(vyska(orez(fs(882263), -35), .8), 0), .06, .35); m.pridej(beh([72, 79, 84], .09, "harfa", .4, .9), .1); m.pridej(n("smycce", 79, .4, .10, .4), .12); return delka(dozvuk(m.x, 1., .28), 1.5, .6)
@ef("zvednuti", -21)
def _(): m = Mix(.1); m.pridej(beh([64, 71], .06, "pizz", .7, .15)); m.pridej(spicka(delka(latka(494794), .22), 0), 0, .3); return dozvuk(m.x, .3, .08)
@ef("hod", -20)
def _(): m = Mix(.1); m.pridej(skrtnuti(.32, 350, 1900, .4), 0, .8); T = .2; m.pridej(sweep(420, 760, T)*obal(int(T*SR), (0, 0), (.2, 1), (1, 0)), .03, .2); return m.x
@ef("prasknuti", -18)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(262635), -32), 0), 0, .7); m.pridej(bici("Percussion/Claves1_Hit_v2_rr1*"), 0, .3); m.pridej(spicka(orez(fs(882262), -35), 0), .02, .5); m.pridej(spicka(delka(krok(0, [517126], 200, 9000), .2), 0), .13, .25); return delka(dozvuk(m.x, .4, .1), .9, .3)
@ef("kolo", -23, True)
def _():
    T = 2.4; m = Mix(T); rat = bici("Percussion/Ratchet1-Crank_v1_rr1*"); z = rat[:int(.05*SR)]; k = 16
    for i in range(k): c = i*T/k; m.pridej(okraje(z, .0005, .03), c, .45 if i % 4 else .7); m.pridej(bici("Percussion/LogDrumHi_MedM_v1_rr1*" if i % 2 else "Percussion/LogDrumLo_MedM_v1_rr1*")[:int(.13*SR)]*np.exp(-np.linspace(0, 5, int(.13*SR))), c, .35 if i % 4 else .6)
    x = m.x; L = int(T*SR); y = x[:L].copy(); o = x[L:]; y[:len(o)] += o; y = bp(np.tile(y, 3), 120, 7000)[L:2*L]; g = smycka(bp(fs(698991, 4, 3.0), 150, 7000), .6, False)[:L]; return spicka(y, 0)*.7 + spicka(g, 0)*.35
@ef("zrcadlo", -19)
def _(): m = Mix(.1); m.pridej(spicka(delka(bp(fs(667284), 200, 7000), .4, .2), 0), 0, .5); m.pridej(n("glock", 91, .9, .5, .5), .16); m.pridej(n("glock", 98, .7, .3, .5), .21); m.pridej(trpyt(.35, 5, 93, 105, .2), .2); return delka(dozvuk(m.x, 1., .28), 1.4, .6)
@ef("paprsek", -25, True)
def _():
    T = 4.; t = np.arange(int(T*SR))/SR; y = np.zeros(len(t))
    for q, a in ((60, .5), (67, .45), (72, .5), (76, .25), (79, .25), (84, .18), (91, .10), (96, .06)):
        f = round(440*2**((q-69)/12)*T)/T; y += a*sum(np.sin(2*np.pi*(f+d/T)*t+rng.uniform(0, 6.28)) for d in (-1, 0, 1))*(1+.35*np.sin(2*np.pi*int(rng.integers(1, 5))*t/T+rng.uniform(0, 6.28)))
    return y + .25*kruh_sum(T, pasmo(5000, 9000))*(1+vlneni(T, .3))
@ef("lucerna", -19)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(676469), -30), 0), 0, .8); s = bp(nahodny(.5), 150, 1600)*obal(int(.5*SR), (0, 0), (.12, 1), (.5, .3), (1, 0)); m.pridej(spicka(s, 0), .08, .45); m.pridej(akord([64, 72, 76], "harfa", .25, 1., .05), .3); m.pridej(n("glock", 84, .7, .15, .4), .4); return delka(dozvuk(m.x, .9, .2), 1.5, .6)

# --- nepřátelé ---
def kanka_skok(v): m = Mix(.1); m.pridej(spicka(vyska(orez(fs(442772), -30), [1.1, 1.25, 1.][v]), 0), 0, .7); T = .16; m.pridej(sweep(*[(260, 520), (300, 640), (230, 470)][v], T, harm=((1, 1), (2, .25)))*obal(int(T*SR), (0, 0), (.15, 1), (1, 0)), .01, .35); return delka(m.x, .4, .1)
E["kanka_skok"] = ([lambda v=v: kanka_skok(v) for v in range(3)], -24, False)
def zahnana(v):
    m = Mix(.1); m.pridej(spicka(orez(fs([882269, 882262, 882264][v]), -35), 0), 0, .8); m.pridej(spicka(vyska(orez(fs(445117), -30), 1.25), 0), .01, .3)
    m.pridej(beh([(84, 88, 91), (86, 91, 93), (84, 91, 96)][v], .06, "glock", .55, .6), .07); m.pridej(trpyt(.45, 6, 91, 105, .2), .2); return delka(dozvuk(m.x, .8, .22), 1.3, .5)
E["kanka_zahnana"] = ([lambda v=v: zahnana(v) for v in range(3)], -18, False)
@ef("netopyr", -23)
def _(): m = Mix(.1); m.pridej(spicka(bp(delka(fs(877979, .35, .75), .75, .25), 200, 7000), 0), 0, .7); m.pridej(spicka(vyska(orez(fs(445958), -30), .95), 0), .15, .25); return m.x
@ef("plivnuti", -20)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(882263), -35), 0), 0, .8); m.pridej(spicka(orez(fs(737235), -35), 0), .03, .45); m.pridej(skrtnuti(.25, 500, 1700, .3), .02, .25); return delka(m.x, .5, .15)
@ef("plac_inkoust", -20)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(445109), -35), 0), 0, .8); m.pridej(spicka(orez(fs(445117), -35), 0), .02, .4); [m.pridej(kapnuti(f, .06), c, .25) for f, c in ((620, .2), (820, .29), (540, .36))]; return dozvuk(delka(m.x, .6, .2), .4, .08)
@ef("stit", -19)
def _(): m = Mix(.1); m.pridej(n("xylo", 79, .15, .8, .1)); m.pridej(bici("Percussion/Claves1_Hit_v3_rr1*"), 0, .4); m.pridej(bici("Percussion/Triangle3-HitM_v2_rr1*")[:int(.5*SR)], 0, .35); m.pridej(n("pizz", 72, .15, .4), .05); return delka(dozvuk(m.x, .5, .12), .7, .4)
@ef("boss_dopad", -15)
def _(): m = Mix(.1); m.pridej(bici("Percussion/BDrumNewhit_v3_rr1*"), 0, .8); m.pridej(bum(120, 38, .4), 0, .9); m.pridej(spicka(orez(fs(445118), -35), 0), .02, .35); m.pridej(bici("Percussion/Timpani/Timpani2_Hit_v3_rr1*"), 0, .4); m.pridej(spicka(orez(fs(882278), -35), 0), .12, .2); return delka(dozvuk(m.x, .8, .15), 1.5, .7)
@ef("boss_au", -16)
def _(): m = Mix(.1); m.pridej(spicka(orez(fs(882289), -35), 0), 0, .7); m.pridej(n("xylo", 72, .2, .5, .1), 0); m.pridej(spicka(orez(fs(882274), -35), 0), .08, .3); T = .5; k = int(T*SR); t = np.arange(k)/SR; f = 420*(210/420)**(t/T)*(1+.05*np.sin(2*np.pi*13*t)); m.pridej(bp(S.sawtooth(2*np.pi*np.cumsum(f)/SR, .4), 250, 1800)*obal(k, (0, 0), (.1, 1), (.6, .7), (1, 0)), .06, .3); m.pridej(beh([76, 72, 67], .09, "marimba", .4, .2), .1); return delka(dozvuk(m.x, .6, .14), 1.4, .5)
@ef("boss_konec", -15)
def _():
    m = Mix(.1); T = .9; k = int(T*SR); t = np.arange(k)/SR; f = 1300*(260/1300)**(t/T)*(1+.02*np.sin(2*np.pi*7*t)); m.pridej(np.sin(2*np.pi*np.cumsum(f)/SR)*obal(k, (0, 0), (.05, 1), (.9, .8), (1, 0)), 0, .4)
    m.pridej(spicka(orez(fs(445118), -35), 0), .88, .6); m.pridej(bici("Percussion/BDrumNewhit_v3_rr2*"), .88, .6); m.pridej(spicka(orez(fs(882272), -35), 0), 1.0, .35)
    m.pridej(bici("Miscellania Raw/Misc 2/glock_glisses/glock_fx_up_pentatonic_med_01*"), 1.15, .35); m.pridej(beh([60, 64, 67, 72, 76, 79, 84, 88], .06, "harfa", .4, 1.2, .5), 1.2); m.pridej(akord([72, 76, 79, 84, 91], "glock", .35, 1.4, .02), 1.75); m.pridej(akord([48, 60, 67, 76], "harfa", .5, 1.5), 1.75); m.pridej(bici("Percussion/BellTree_Stroke2*"), 1.7, .14); return delka(dozvuk(m.x, 1.3, .25), 3.6, 1.)
@ef("drak_rev", -16)
def _():
    T = 1.25; k = int(T*SR); t = np.arange(k)/SR; u = t/T; f = np.interp(u, [0, .18, .55, .85, 1], [120, 235, 200, 130, 95])*(1+.05*np.sin(2*np.pi*27*t)+.03*np.sin(2*np.pi*6*t)); ph = np.cumsum(f)/SR
    z = S.sawtooth(2*np.pi*ph, .15)*(1+.45*np.sin(2*np.pi*31*t)) + .35*bp(nahodny(T), 200, 5000); out = np.zeros(k); B = 1024; w = np.hanning(2*B)
    for i in range(0, k-2*B, B):    # klouzavé formanty „ro-á-u“
        c = i/k; F = [np.interp(c, [0, .3, .7, 1], v) for v in ((380, 820, 700, 330), (800, 1350, 1150, 700), (2500, 2700, 2600, 2300))]; fr = np.maximum(np.fft.rfftfreq(2*B, 1/SR), 1); H = sum(a*np.exp(-((fr-a_)/b)**2) for a_, b, a in zip(F, (130, 170, 300), (1, .7, .3))) + .02; out[i:i+2*B] += np.fft.irfft(np.fft.rfft(z[i:i+2*B]*w**.5)*H)*w**.5
    m = Mix(.1); m.pridej(spicka(out*obal(k, (0, 0), (.08, .8), (.4, 1), (.85, .6), (1, 0)), 0), 0, .9); m.pridej(spicka(orez(fs(882263), -35), 0), T+.12, .55); m.pridej(sweep(500, 820, .09)*obal(int(.09*SR), (0, 0), (.2, 1), (1, 0)), T+.12, .35); s = bp(nahodny(.35), 1500, 6000)*obal(int(.35*SR), (0, 0), (.1, 1), (1, 0)); m.pridej(spicka(s, 0), T+.2, .08); return delka(dozvuk(m.x, .8, .16), 2.1, .5)
@ef("led_klouzani", -24, True)
def _(): x = smycka(eq(bp(fs(612664, 1, 5), 300, 9000), (300, -6), (2000, 0), (8000, -6)), .8, False); T = len(x)/SR; return x + .04*kruh_sum(T, pasmo(3000, 6000))[:len(x)]*np.abs(x).max()

# --- nitky, písmena a KONEC ---
@ef("nitka", -18)
def _():
    m = Mix(.1); T = .34; k = int(T*SR); t = np.arange(k)/SR; f = 520*(2300/520)**(t/T); m.pridej(spicka(vyska(n("pizz", 67, .3, 1, .1), 1.12), 0), 0, .8); m.pridej(spicka(n("harfa", 79, .22, 1, .1), 0), .004, .5); m.pridej(bici("Percussion/Claves1_Hit_v1_rr1*")[:int(.05*SR)], 0, .25)
    m.pridej((np.sin(2*np.pi*np.cumsum(f)/SR)*.6 + bp(nahodny(T), 1500, 8000)*.10)*obal(k, (0, 0), (.15, 1), (.6, .5), (1, 0)), .05, .42); return delka(dozvuk(m.x, .5, .14), .65, .2)
@ef("razitko", -16)
def _():
    m = Mix(.1); m.pridej(skrtnuti(.14, 300, 900, .8), 0, .18); m.pridej(bum(150, 52, .26), .10, 1.); m.pridej(bici("Percussion/LogDrumLo_MedM_v3_rr1*"), .10, .75); m.pridej(spicka(orez(fs(743243), -35), 0), .10, .35); m.pridej(n("marimba", 48, .3, .5, .15), .10)
    m.pridej(n("glock", 84, .5, .14, .4), .15); return delka(dozvuk(m.x, .6, .16, 3500), .95, .35)
@ef("promena", -16)
def _():
    m = Mix(.1); st = [q for q in range(67, 97) if q % 12 in PENTA]; m.pridej(skrtnuti(.55, 350, 3200, .9), 0, .4); m.pridej(beh(st, .034, "harfa", .4, .6, .8), .02); T = .42; m.pridej(sweep(260, 1050, T, harm=((1, 1), (2, .25)))*obal(int(T*SR), (0, 0), (.3, .6), (.95, 1), (1, 0)), .03, .22)
    m.pridej(spicka(orez(fs(882264), -35), 0), .46, .8); m.pridej(spicka(orez(fs(882272), -35), 0), .50, .35); m.pridej(akord([72, 76, 79, 84], "glock", .5, .8, .03), .5); m.pridej(akord([60, 67, 72, 76], "pizz", .5, .3, .0), .5); m.pridej(trpyt(.55, 10, 88, 105, .28), .55); return delka(dozvuk(m.x, .9, .22), 1.6, .5)
@ef("skrt", -17)
def _():
    m = Mix(.1); p = spicka(orez(fs(428338), -30), 0); m.pridej(delka(vyska(p, len(p)/SR/.36), .38, .06), 0, .8); m.pridej(spicka(orez(fs(632471), -30), 0)[:int(.4*SR)], .02, .45); m.pridej(skrtnuti(.36, 900, 4200, .75), 0, .45); m.pridej(n("marimba", 52, .1, .4, .06), .36); m.pridej(bum(170, 80, .08), .36, .45); return delka(m.x, .52, .08)
@ef("kresleni", -20)
def _k(d):
    """Pero po papíru: několik krátkých tahů různé délky, zrnitý šum a drobné škrábnutí na konci."""
    def f():
        m = Mix(.1); t = 0.
        for T, lo, hi in d: x = skrtnuti(T, lo, hi, .6, 1.6); z = .55 + .45*np.abs(np.interp(np.linspace(0, T*70, len(x)), np.arange(int(T*70)+2), rng.uniform(-1, 1, int(T*70)+2))); m.pridej(x*z, t, r_(.55, .9)); t += T*r_(.75, .95)
        return dozvuk(m.x, .4, .08)
    return f
E["kresleni"] = ([_k([(.16, 1500, 3600), (.13, 1300, 3000), (.28, 1200, 4200)]), _k([(.34, 1100, 3900), (.12, 1500, 3300)]), _k([(.10, 1700, 3600), (.10, 1500, 3200), (.12, 1600, 3800), (.24, 1200, 3500)])], -21, False)
@ef("vysati", -18)
def _():
    m = Mix(.1); T = .55; m.pridej(sweep(520, 130, T, harm=((1, 1), (2, .4)))*obal(int(T*SR), (0, 0), (.5, .5), (.92, 1), (1, 0)), 0, .4); m.pridej(skrtnuti(T, 300, 1600, .9, 1.), 0, .6); m.pridej(bum(210, 90, .1), T-.03, .6); return dozvuk(m.x, .4, .1)
@ef("ruka", -16)
def _():
    m = Mix(.1); m.pridej(skrtnuti(.85, 90, 420, .6, .9), 0, 1.); m.pridej(skrtnuti(.8, 260, 900, .7), .03, .16); T = .8; m.pridej(sweep(120, 58, T, harm=((1, 1), (2, .3)))*obal(int(T*SR), (0, 0), (.4, .8), (.8, 1), (1, 0)), 0, .38)
    for i in range(3): m.pridej(n("cello_pizz", 43-2*i, .12, .5, .08), .12+.2*i, .16)
    return delka(dozvuk(m.x, .7, .16, 2500), 1.15, .3)
@ef("pismeno_rana", -13)
def _():
    m = Mix(.1); m.pridej(skrtnuti(.25, 1400, 250, .5), 0, .22); c = .2; m.pridej(bum(110, 32, .7), c, 1.); m.pridej(bici("Percussion/BDrumNewhit_v3_rr1*"), c, .9); m.pridej(bici("Percussion/Timpani/Timpani2_Hit_v3_rr1*"), c, .5); m.pridej(bici("Percussion/LogDrumLo_MedM_v3_rr1*"), c, .5); m.pridej(spicka(bp(orez(fs(517126), -35), 100, 5000), 0), c, .4)
    for i, g in enumerate((.35, .22, .14)): m.pridej(spicka(vyska(orez(fs(667284, 0, .4), -35), .8+.1*i), 0), c+.18+.13*i, g*.5)
    m.pridej(n("roh", 48, .5, .3, .5), c); m.pridej(n("roh", 54, .5, .2, .5), c); return delka(dozvuk(m.x, 1.8, .3, 3000), 2.6, 1.1)
@ef("potlesk", -16)
def _():
    m = Mix(.1)
    for i, c in enumerate((.10, .56)): m.pridej(skrtnuti(.18, 200, 700, .8), c-.10, .25); m.pridej(bp(nahodny(.13), 180, 1100)*np.exp(-np.linspace(0, 6, int(.13*SR))), c, .5); m.pridej(bum(165-12*i, 62, .14), c, .9); m.pridej(spicka(bp(orez(fs(218214), -28), 150, 2600), 0)[:int(.2*SR)], c, .35)
    return delka(dozvuk(m.x, .7, .2, 2500), 1.15, .35)

# --- pronásledování, hodiny, vlak ---
def do_kruhu(x, T):
    """Přesah za konec smyčky přelije na začátek."""
    L = int(T*SR); y = np.zeros(L); np.add.at(y, np.arange(len(x)) % L, x); return y
@ef("guma", -21, True)
def _():
    T = 1.5; L = int(T*SR); m = Mix(T)
    for i in range(6):      # tam a zpátky po papíře, zpátky slaběji a výš
        d = .23; k = int(d*SR); x = (bp(nahodny(d), 600 if i % 2 else 450, 7000 if i % 2 else 5500) + 2.5*bp(rng.standard_normal(int(d*SR))*(rng.random(int(d*SR)) < .012), 700, 6000))*obal(k, (0, 0), (.25, 1), (.7, .9), (1, 0))*(1+.35*np.sin(2*np.pi*(62+6*(i % 3))*np.arange(k)/SR)); m.pridej(spicka(x, 0), i*.25+.01, (.8, .55)[i % 2]); m.pridej(sweep(150, 95, d)*obal(k, (0, 0), (.3, 1), (1, 0)), i*.25+.01, .06)
    return do_kruhu(m.x, T)
@ef("balvan", -17, True)
def _():
    T = 2.4; L = int(T*SR); t = np.arange(L)/SR; y = kruh_sum(T, pasmo(38, 170, -3))*(1+.35*np.sin(2*np.pi*3*t/T)+.25*np.sin(2*np.pi*5*t/T+1)); m = Mix(T); m.pridej(y, 0, .13); m.pridej(kruh_sum(T, pasmo(300, 1500, -4))*(1+.5*np.sin(2*np.pi*3*t/T)), 0, .025)
    for c, g in ((0, 1.), (.31, .45), (.62, .7), (.8, .35), (1.05, .5), (1.38, .8), (1.7, .4), (1.9, .65), (2.2, .4)): m.pridej(bum(r_(85, 125), 40, .22), c, .8*g); m.pridej(bici("Percussion/LogDrumLo_MedM_v1_rr1*")[:int(.16*SR)], c, .22*g); m.pridej(spicka(vyska(krok(0, [517126], 120, 5000), r_(.6, .85)), 0), c+.02, .28*g)
    return do_kruhu(m.x, T)
@ef("lavina", -17, True)
def _():
    T = 6.; y = kruh_sum(T, pasmo(35, 260, -4))*(1+vlneni(T, .22)); v = kruh_sum(T, pasmo(500, 5000, -5))*(1+vlneni(T, .35, (2, 3, 5, 7))); m = Mix(T); m.pridej(y, 0, .16); m.pridej(v, 0, .06)
    for i in range(22): m.pridej(bum(r_(70, 130), 38, .2), i*T/22+r_(0, .15), r_(.12, .4)); m.pridej(spicka(vyska(krok(i % 4, [384421, 384422, 384423, 384424], 150, 5000), r_(.55, .8)), 0), i*T/22+r_(0, .2), r_(.05, .2))
    return do_kruhu(m.x, T)
@ef("oci", -17)
def _():
    m = Mix(.1)
    for c, g in ((0, .9), (.07, .6)): m.pridej(bici("Percussion/Claves1_Hit_v3_rr1*")[:int(.12*SR)], c, .5*g); m.pridej(bici("Percussion/LogDrumHi_MedM_v3_rr1*"), c, .7*g)
    m.pridej(n("marimba", 51, .5, .7, .3), .09); m.pridej(n("fagot_st", 51, .3, .5, .12), .09); m.pridej(n("roh", 57, .5, .28, .4), .09); m.pridej(n("glock", 87, .5, .12, .4), .1); return delka(dozvuk(m.x, 1., .22), 1.1, .5)
@ef("obrys", -19)
def _():
    m = Mix(.1); p = spicka(orez(bp(fs(428338), 250, 9000), -30), 0); q = spicka(orez(bp(fs(632471), 250, 9000), -30), 0)
    for c, r, T in ((0, 1.1, .5), (.42, .95, .55), (.9, 1.2, .5), (1.32, 1.35, .35)): z = vyska(p, r)[:int(T*SR)]; m.pridej(okraje(z, .03, .08), c, .7)
    m.pridej(q, .5, .25); [m.pridej(n("glock", a, .4, .13, .3), c) for a, c in ((79, .1), (84, .55), (88, 1.0), (91, 1.55))]; m.pridej(akord([72, 79], "harfa", .22, .7, .03), 1.55); return delka(dozvuk(m.x, .6, .14), 2.2, .4)
@ef("den_noc", -16)
def _():
    m = Mix(.1); rat = bici("Percussion/Ratchet1-Crank_v1_rr1*")[:int(.05*SR)]
    for i in range(7): m.pridej(okraje(rat, .0005, .03), .02+.055*i, .35+.04*i)
    m.pridej(bici("Percussion/LogDrumLo_MedM_v3_rr1*"), .45, .8); m.pridej(bum(120, 50, .2), .45, .6); m.pridej(spicka(orez(fs(696746), -35), 0), .43, .3)
    for i, q in enumerate((88, 84, 86, 79, 79, 86, 88, 84)): m.pridej(n("glock", q, 1., .5 if i != 7 else .65, .6), .62+.17*i); m.pridej(n("harfa", q-12, .8, .3, .4), .62+.17*i)
    m.pridej(akord([48, 60, 67], "harfa", .4, 1.3, .03), .62+.17*7); m.pridej(bici("Percussion/BellTree_Stroke2*"), .6, .07); return delka(dozvuk(m.x, 1.3, .25), 3.0, .9)
@ef("vytrzena_stranka", -17)
def _():
    m = Mix(.1); m.pridej(spicka(orez(bp(fs(353125), 300, 10000), -30), 0)[:int(.35*SR)], 0, .4); m.pridej(n("smycce", 63, .5, .2, .3), .05); m.pridej(n("smycce", 68, .5, .14, .3), .05)
    for c, q, g in ((.12, 75, .4), (.28, 74, .4), (.44, 77, .5)): m.pridej(n("glock", q+12, .5, g*.8, .4), c); m.pridej(n("harfa", q, .6, g, .3), c)
    m.pridej(akord([60, 67, 72, 76, 79], "harfa", .5, 1.2, .025), .68); m.pridej(akord([84, 88, 91], "glock", .45, 1., .04), .70); m.pridej(n("fletna", 79, .5, .3, .4), .68); m.pridej(trpyt(.5, 7, 88, 105, .2), .8); return delka(dozvuk(m.x, 1.1, .25), 1.9, .7)
@ef("vlak", -20, True)
def _():
    T = 1.4; m = Mix(T); m.pridej(kruh_sum(T, pasmo(60, 220, -3)), 0, .03); m.pridej(kruh_sum(T, pasmo(2500, 7000)), 0, .012)
    for i in range(4):      # čtyři výfuky páry na otáčku, první těžší
        c = i*T/4; d = .33; k = int(d*SR); x = bp(nahodny(d), 180, 1500)*1. + .35*bp(nahodny(d), 1500, 6000); x = x*obal(k, (0, 0), (.05, 1), (.25, .55), (.6, .15), (1, 0)); m.pridej(spicka(x, 0), c, (.95, .6, .8, .6)[i]); m.pridej(bum(95, 55, .10), c, (.35, .15, .25, .15)[i])
        m.pridej(bici("Percussion/LogDrumLo_MedM_v1_rr1*")[:int(.08*SR)], c+T/8, .10)
    return do_kruhu(m.x, T)
@ef("pist", -19)
def _():
    m = Mix(.1)
    for c, d in ((0, .22), (.30, .75)):
        k = int(d*SR); t = np.arange(k)/SR; w = np.minimum(1, t/.05); x = sum(a*np.sin(2*np.pi*np.cumsum(f*(.94+.06*w)*(1+.006*np.sin(2*np.pi*6*t)))/SR) for f, a in ((622, .6), (740, .5), (932, .5), (1244, .16), (1865, .08))); m.pridej((x + bp(nahodny(d), 900, 6000)*.16)*obal(k, (0, 0), (min(.4, .04/d), 1), (.8, .8), (1, 0)), c, .5)
    return delka(dozvuk(m.x, .9, .22), 1.6, .5)
@ef("hop_dvere", -16)
def _():
    m = Mix(.1); m.pridej(bici("Percussion/LogDrumHi_MedM_v3_rr1*"), 0, .4); m.pridej(spicka(orez(fs(882274), -35), 0), .02, .7); m.pridej(skrtnuti(.2, 250, 1400, .8), 0, .3); m.pridej(bum(180, 65, .15), .13, .9); m.pridej(bp(nahodny(.09), 200, 1400)*np.exp(-np.linspace(0, 6, int(.09*SR))), .13, .4); T = .35; m.pridej(sweep(300, 900, T, harm=((1, 1), (2, .2)))*obal(int(T*SR), (0, 0), (.1, 1), (1, 0)), .16, .22); return delka(dozvuk(m.x, .5, .12), 1.3, .4)

@ef("rev", -14)
def _():
    """Lev: hluboký, ale přátelský řev (hlas na řasených vlnách, klouzavé formanty, chrapot)."""
    T = 1.5; k = int(T*SR); t = np.arange(k)/SR; u = t/T; f = np.interp(u, [0, .15, .45, .8, 1], [88, 138, 128, 92, 68])*(1+.03*np.sin(2*np.pi*23*t)); ph = np.cumsum(f)/SR
    z = S.sawtooth(2*np.pi*ph, .1)*(1+.5*np.sin(2*np.pi*ph/2)) + .5*bp(nahodny(T), 150, 3500)*(1+.6*np.sin(2*np.pi*ph)); out = np.zeros(k); B = 1024; w = np.hanning(2*B); fr = np.maximum(np.fft.rfftfreq(2*B, 1/SR), 1)
    for i in range(0, k-2*B, B):
        c = i/k; F = [np.interp(c, [0, .3, .7, 1], v) for v in ((280, 640, 560, 260), (650, 1080, 900, 560), (1900, 2300, 2100, 1700))]; Hf = sum(a*np.exp(-((fr-q)/b)**2) for q, b, a in zip(F, (120, 180, 350), (1, .65, .25))) + .03; out[i:i+2*B] += np.fft.irfft(np.fft.rfft(z[i:i+2*B]*w**.5)*Hf)*w**.5
    m = Mix(.1); m.pridej(spicka(out*obal(k, (0, 0), (.12, .8), (.4, 1), (.8, .6), (1, 0)), 0), 0, .9); m.pridej(sweep(75, 48, T)*obal(k, (0, 0), (.3, 1), (1, 0)), 0, .3); return delka(dozvuk(m.x, 1.1, .2, 4000), 2.2, .6)
# --- nabídky a knížka ---
@ef("menu_pohyb", -26)
def _(): return delka(n("marimba", 79, .1, .8, .08) + .0, .18, .06)
@ef("menu_ok", -21)
def _(): m = Mix(.1); m.pridej(n("harfa", 72, .4, .6, .3)); m.pridej(n("harfa", 79, .5, .6, .3), .07); m.pridej(n("glock", 91, .4, .4, .3), .07); return delka(dozvuk(m.x, .5, .15), .8, .3)
@ef("menu_zpet", -22)
def _(): m = Mix(.1); m.pridej(n("harfa", 67, .3, .6, .2)); m.pridej(n("harfa", 60, .4, .6, .3), .07); m.pridej(n("marimba", 60, .15, .4, .1), .07); return delka(dozvuk(m.x, .4, .1), .6, .25)
@ef("stranka", -20)
def _(): m = Mix(.1); m.pridej(spicka(bp(orez(fs(20250), -40), 150, 11000), 0), 0, .9); m.pridej(trpyt(.5, 4, 86, 103, .06), .6); return delka(dozvuk(m.x, .6, .12), 1.5, .4)
@ef("mluvi", -29)
def _(): T = .05; k = int(T*SR); return delka(sweep(520, 600, T, harm=((1, 1), (2, .3), (3, .1)))*obal(k, (0, 0), (.1, 1), (.5, .5), (1, 0)), T, .02)

# --- prostředí (stereo smyčky) ---
def st(i, ss, T, lo=None, hi=None): return bp(fs(i, ss, T, mono=False), lo, hi)
def sire(x, seed): d = int(.011*SR); return np.stack([x, np.roll(x, d)], 1)
def kapky(T, kolik, seed, lo=500, hi=1500):
    r = np.random.default_rng(seed); L = int(T*SR); y = np.zeros((L+SR*4, 2))
    for c in np.sort(r.uniform(0, T, kolik)): x = dozvuk(np.concatenate([kapnuti(r.uniform(lo, hi), r.uniform(.05, .1)), np.zeros(int(.3*SR))]), 2.2, .9, 4500, int(r.integers(99)), .02, True)*r.uniform(.3, 1); p = r.uniform(.25, .75); i = int(c*SR); y[i:i+len(x)] += x*np.array([np.sqrt(1-p), np.sqrt(p)])
    o = y[L:]; y = y[:L]; y[:len(o)] += o; return y
@ef("okoli_les", -30, True)
def _(): return smycka(st(850507, 5, 30, 300, 11000), 3., False)
@ef("okoli_mlyn", -30, True)
def _():
    T = 28; a = smycka(st(201925, 4, T+2, 90, 8000), 2., False); f = smycka(st(18755, 5, T+2, 300, 7000), 2., False); m = min(len(a), len(f)); a, f = a[:m], f[:m]; return smycka(a/np.sqrt(np.mean(a**2))*.8 + f/np.sqrt(np.mean(f**2))*.35, .5, False)
@ef("okoli_jeskyne", -32, True)
def _(): a = smycka(st(553080, 5, 27, 60, 6000), 3., False); k = kapky(len(a)/SR, 16, 5)[:len(a)]; return a/np.sqrt(np.mean(a**2))*.03 + k*.35
@ef("okoli_led", -31, True)
def _():
    a = smycka(st(877971, 1, 28, 120, 5000), 3., False); L = len(a); y = np.zeros((L+3*SR, 2)); r = np.random.default_rng(4)
    for c in np.sort(r.uniform(0, L/SR, 12)): x = dozvuk(n("glock", int(r.choice([91, 93, 96, 98, 100, 103])), .8, 1, .6), 1.8, .6, 7000, int(r.integers(99)), .02, True)[:3*SR-9]*r.uniform(.3, 1); i = int(c*SR); y[i:i+len(x)] += x*np.array([r.uniform(.4, 1), r.uniform(.4, 1)])
    o = y[L:]; y = y[:L]; y[:len(o)] += o; return a/np.sqrt(np.mean(a**2))*.1 + y*.10
@ef("okoli_zamek", -33, True)
def _():
    T = 24.; a = smycka(st(877973, 2, T+2, 150, 3000), 2., False)[:int(T*SR)]; tik = spicka(orez(fs(212181, 0, .5), -30), 0)[:int(.12*SR)]; y = np.zeros((int(T*SR), 2))
    for i in range(24): x = dozvuk(okraje(bp(tik, 300, 4000), .001, .04)*(1 if i % 2 else .75), 1.2, .5, 3500, 3, .02, True); j = (int(i*SR) + np.arange(len(x))) % len(y); y[j] += x*np.array([.6, .4])
    return a/np.sqrt(np.mean(a**2))*.08 + y*.12

def postav(k):
    f, cil, sm = E[k]; fce = f if isinstance(f, list) else [f]; out = []
    for i, g in enumerate(fce):
        global rng
        import dsp; dsp.rng = np.random.default_rng(sum(map(ord, k))+i); globals()["rng"] = dsp.rng; POUZITO.clear()
        x = np.asarray(g(), float); x = x - x.mean(0); okoli = k.startswith("okoli")
        if sm: x = spicka(x, -6); x = x*db(cil-lufs(np.concatenate([x, x]))); x = limit(x, -2)
        else:
            x = okraje(orez(x, -52), .001, .03); x = spicka(x, -6)
            for _ in range(2): x = limit(x*db(cil-hlas_max(x)), -1.5)
        j = f"{k}_{i+1}" if len(fce) > 1 else k; r = f"efekty/{j}.ogg"; uloz(x, r, 4 if okoli else 5); out.append((j, dict(soubor=r, delka=round(len(x)/SR, 3), smycka=sm, zdroje=sorted(POUZITO))))
    return out
if __name__ == "__main__":
    P = os.path.join(TMP, "efekty_meta.json"); M = json.load(open(P)) if os.path.exists(P) else {}
    for k in sys.argv[1:] or E:
        for j, m in postav(k): M[j] = m; print(j, m["delka"], *m["zdroje"], flush=True)
        json.dump(M, open(P, "w"), indent=1)
