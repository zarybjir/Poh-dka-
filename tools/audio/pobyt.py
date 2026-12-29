"""Zvuky pobytu na břehu: kroky po trávě, lese, kamení, sněhu a brodění. Nahrávky z Freesoundu (fs.py d <čísla ze SADA>).
Spouští se po index_build.py. usage: python pobyt.py [klíč ...]"""
import sys
import rybareni as R
from rybareni import *
def kroky(i, n, a=0, b=None, lo=70, mez=.30, od=.30, L=.42):
    """n nejčistších kroků z nahrávky chůze: začátky podle nárůstu hlasitosti, mezi sebou nejméně od sekund"""
    x = fs(i, True, a, (b or 24) - a); x = bp(x, lo, None); m = x if x.ndim == 1 else x.mean(1)
    k = int(.012*SR); e = np.sqrt(np.convolve(m**2, np.ones(k)/k, "same")); p = np.quantile(e, .985); z, t = [], 0
    while t < len(e) - int(L*SR):
        if e[t] > mez*p: z.append(t); t += int(od*SR)
        else: t += 32
    sil = [np.sqrt(np.mean(m[t:t+int(L*SR)]**2)) for t in z]; med = np.median(sil)
    z = sorted(z, key=lambda t: abs(np.log(np.sqrt(np.mean(m[t:t+int(L*SR)]**2))/med)))[:n]
    return [x[max(0, t-int(.012*SR)):t+int(L*SR)] for t in sorted(z)]
def sada(q, l): return [jednou(x, l, .004, .13, -52) for x in q]
def krok_trava(): return sada([usek(i, 0, .55, 70) for i in (421131, 421130, 421129, 421128, 421135)], -27)
def krok_les(): return sada(kroky(398685, 6), -26)
def krok_kameni(): return sada(kroky(521588, 3, L=.36) + [usek(166511, 0, .5, 70)], -25)
def krok_snih(): return sada(kroky(453168, 5, od=.4, L=.5), -26)
def krok_voda(): return sada([usek(i, 0, .8, 90) for i in (672202, 672201, 672200, 672199, 672205)], -23)
def raz(i, a, b, lo=70, l=-24, r=1., v=.12): x = onset(usek(i, a, b, lo, None, r)); return jednou(x, l, .001, min(v, len(trim(x, -46))/SR*.6))
# výroba a stavba
def seknuti(): return [raz(537434, 0, 1, 60, -19), raz(537435, 0, 1.5, 60, -19)] + [raz(655325, a, a+.75, 60, -19) for a in (1., 3.0, 5.1)]
def strom_pad(): return [jednou(usek(637910, 1.6, 4.9, 60), -21, .02, .25)]
def strom_dopad(): return [jednou(lay((usek(637910, 4.55, 7.4, 45), 1, 0), (usek(258051, 0, 1.1, 45, 3000, .6), .5, .02)), -16, .01, .8)]
def stavba(): return [jednou(lay((usek(25062, 1.5, 4.2, 90), 1, 0), (onset(usek(258062, 0, 1.1, 70)), .45, .7), (usek(707864, 0, 1.6, 90), .35, 1.5)), -21, .005, .4)]
def ohen(): return [loud(loopify(usek(558967, 0, 12.6, 60), 1.), -23, -2)]
def zapaleni(): return [jednou(lay((usek(193299, 0, 1.6, 90), 1, 0), (usek(558967, 2, 4.4, 60), .55, .35)), -23, .003, .9)]
def prilozit(): return [jednou(lay((onset(usek(258062, 0, .9, 90, None, 1.3)), .7, 0), (usek(558967, 5, 7, 200), 1, .03)), -24, .002, .8)]
# sběr, jídlo a pití
def sber_drevo(): return [raz(868644, 0, .4, 120, -27), jednou(usek(460149, .42, 1.2, 150), -27, .003, .2)]
def sber_kamen(): return [raz(258062, 0, .4, 260, -27, 1.9), raz(258051, 0, .4, 260, -27, 2.1)]
def sber_list(): return [jednou(usek(i, 0, .8, 150), -27, .01, .15) for i in (489939, 489937, 489934)]
def piti(): return [jednou(lay((usek(440429, 0, 1.2, 200), .45, 0), (usek(517173, 2.6, 3.3, 80), 1, .75)), -24, .01, .25)]
def jidlo(): return [jednou(lay((usek(20266, 0, .95, 120), 1, 0), (usek(20267, 0, .95, 120), .7, .62)), -25, .005, .2)]
# luk a nářadí
def mach(): return [jednou(usek(i, 0, .32, 90, None, .8), -26, .01, .08) for i in (422495, 422501, 422494)]
def luk_napnuti(): return [jednou(usek(649336, 0, 1.35, 90), -26, .01, .15)]
def luk_vystrel(): return [raz(394180, 0, .64, 90, -20), jednou(usek(384917, 0, 1.0, 90), -20, .002, .3)]
def sip_zem(): return [raz(384911, 0, .6, 90, -22), raz(205938, 0, .6, 90, -22, .92)]
# zvěř
def zasah_zver(): return [jednou(lay((onset(usek(413495, 0, .5, 70)), 1, 0), (onset(usek(205938, 0, .5, 60, 2500, .8)), .8, 0)), -20, .001, .12)]
def pad_tela(): return [raz(417994, 0, 1.2, 45, -21, .8, .3)]
def vlk_vrceni(): return [jednou(usek(338674, .1, 2.3, 50), -21, .05, .4), jednou(usek(338674, 1.6, 4.0, 50, None, 1.08), -22, .1, .5)]
def vlk_utok(): return [jednou(usek(342204, .0, 1.3, 60, None, 1.1), -17, .01, .25), jednou(usek(342204, 1.3, 2.7, 60, None, 1.15), -17, .01, .25)]
def vlk_vyti():
    """tah hlasu vlka: základ s vyššími složkami, nástup, držení a pokles, lehké chvění"""
    o = []
    for n, (f0, d, hh) in enumerate(((410, 4.6, 1.), (520, 3.6, .8), (345, 5.2, 1.1))):
        t = np.arange(int(d*SR))/SR; u = t/d
        f = f0*(.62 + .38*np.minimum(u/.16, 1)**.6 - .20*np.clip((u - .68)/.32, 0, 1)**1.6 + .012*np.sin(2*np.pi*5.1*t + n)*np.clip(u*3, 0, 1) + .006*vlneni(d, .8, 4)[:len(t)])
        ph = 2*np.pi*np.cumsum(f)/SR; a = np.minimum(u/.10, 1)*np.clip((1 - u)/.30, 0, 1)**1.2
        x = sum(g*np.sin(k*ph + k) for k, g in ((1, 1.), (2, .42*hh), (3, .20), (4, .07), (5, .035))) + .05*sum_kruh(d, 500, 2600, -.5)[:len(t)]
        y = x*a; m = np.zeros(int((d + 2.4)*SR)); m[:len(y)] += y
        for k, (dt, g) in enumerate(((.31, .34), (.57, .25), (.93, .18), (1.37, .12), (1.9, .07))): j = int(dt*SR); m[j:j+len(y)] += bp(y, 200, 1700 - 200*k)[:len(m)-j]*g
        o.append(jednou(m, -23, .05, 1.2, -60))
    return o
def medved_vrceni(): return [jednou(usek(763026, 1.8, 3.6, 45, None, .92), -20, .06, .4), raz(416862, 0, 1.6, 45, -20, .95, .3)]
def medved_rev(): return [raz(416861, 0, 2.4, 40, -15, .95, .4), raz(416858, 0, 3.3, 40, -15, .95, .5)]
def jelen_troubeni(): return [jednou(usek(104580, .3, 3.5, 60), -22, .1, .5), jednou(usek(104581, 0, 3.3, 60), -22, .1, .5)]
def jelen_varovani(): return [jednou(usek(569926, 3.0, 4.2, 90), -20, .01, .4), jednou(usek(569926, 9.0, 10.1, 90), -20, .01, .4)]
R.SADA.clear()
R.SADA.update(krok_trava=(krok_trava, [421131, 421130, 421129, 421128, 421135], 0, -6), krok_les=(krok_les, [398685], 0, -6), krok_kameni=(krok_kameni, [521588, 166511], 0, -6),
 krok_snih=(krok_snih, [453168], 0, -6), krok_voda=(krok_voda, [672202, 672201, 672200, 672199, 672205], 0, -4),
 seknuti=(seknuti, [537434, 537435, 655325], 0, -2), strom_pad=(strom_pad, [637910], 0, 0), strom_dopad=(strom_dopad, [637910, 258051], 0, 2), stavba=(stavba, [25062, 258062, 707864], 0, -3), ohen=(ohen, [558967], 1, -3),
 zapaleni=(zapaleni, [193299, 558967], 0, -3), prilozit=(prilozit, [258062, 558967], 0, -4), sber_drevo=(sber_drevo, [868644, 460149], 0, -5), sber_kamen=(sber_kamen, [258062, 258051], 0, -6), sber_list=(sber_list, [489939, 489937, 489934], 0, -5),
 piti=(piti, [440429, 517173], 0, -4), jidlo=(jidlo, [20266, 20267], 0, -5), mach=(mach, [422495, 422501, 422494], 0, -6), luk_napnuti=(luk_napnuti, [649336], 0, -6), luk_vystrel=(luk_vystrel, [394180, 384917], 0, -2), sip_zem=(sip_zem, [384911, 205938], 0, -4),
 zasah_zver=(zasah_zver, [413495, 205938], 0, -2), pad_tela=(pad_tela, [417994], 0, -3), vlk_vrceni=(vlk_vrceni, [338674], 0, -3), vlk_utok=(vlk_utok, [342204], 0, 0), vlk_vyti=(vlk_vyti, [0], 0, -4), medved_vrceni=(medved_vrceni, [763026, 416862], 0, -1),
 medved_rev=(medved_rev, [416861, 416858], 0, 2), jelen_troubeni=(jelen_troubeni, [104580, 104581], 0, -4), jelen_varovani=(jelen_varovani, [569926], 0, -3))
if __name__ == "__main__": R.zapis(sys.argv[1:])
