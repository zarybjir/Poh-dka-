"""Zvuky jeskyní, tajemství a událostí: krumpáč, zával, mříž, truhla, pavouk, netopýři, kopání, meteorit, přelet. Nahrávky z Freesoundu (fs.py d <čísla ze SADA>).
Spouští se po index_build.py. usage: python jeskyne.py [klíč ...]"""
import sys
import rybareni as R
from rybareni import *
def krumpac(): return [jednou(lay((onset(usek(i, 0, .16, 90, None, .85)), 1, 0), (onset(usek(389726, a, a+.55, 250)), .30, .05), (onset(usek(674388, 0, .5, 80, None, .8)), .45, .0)), -20, .001, .2) for i, a in ((760565, .2), (760566, 1.0), (760567, 1.7))]
def jeskyne():
    a = loopify(usek(136692, 2, 46, 90, 7000), 2., False); n = len(a); T = n/SR
    v = sum_kruh(T, 55, 330, -.7)[:n]*(1 + .30*vlneni(T, .05, .4)[:n]) + .25*sum_kruh(T, 330, 900, -1.)[:n]*(1 + .4*vlneni(T, .08, .5)[:n]); return [loud(rms(a)*.55 + rms(v)*.60, -31, -5)]
def kapka(): return [jednou(usek(395259, 0, 3., 150), -27, .001, .8, -60), jednou(usek(395258, 0, 3., 150), -27, .001, .8, -60), jednou(usek(532739, 0, 3., 150), -29, .001, .8, -60)]
def zaval(): return [jednou(lay((usek(841241, 0, 4.2, 40), 1, 0), (usek(389722, 0, 4., 80), .6, .15)), -17, .003, .9), jednou(lay((usek(389722, 0, 4.3, 45, None, .8), 1, 0), (usek(389726, 0, 2.8, 60, None, .7), .7, .3)), -18, .003, .8)]
def mriz(): return [jednou(lay((usek(399452, 0, 4.2, 90), 1, .25), (onset(usek(760567, 0, .16, 300, None, .6)), .5, 0)), -21, .002, .6)]
def truhla(): return [jednou(lay((usek(377552, 0, .9, 90, None, .8), .8, 0), (usek(647648, 0, 1.9, 90, None, .75), 1, .15), (usek(647646, 0, 1.2, 90, None, .7), .5, 1.3)), -21, .003, .5)]
def pavouk(): return [jednou(usek(800277, 0, 1.7, 200, None, r), -20, .004, .3) for r in (.72, .85, .62)]
def pavouk_smrt(): return [jednou(lay((usek(177433, 0, 2.4, 150, None, .9), 1, 0), (usek(800277, 0, 1.2, 250, None, 1.15), .5, 0)), -19, .003, .5)]
def netopyri(): return [jednou(lay((usek(437934, 1, 5.5, 900), 1, 0), (usek(437934, 6, 10., 900, None, 1.12), .7, .2)), -24, .05, 1.2, -60)]
def kopani(): return [jednou(lay((usek(651293, 0, .7, 90), 1, 0), (usek(213005, 0, 1.4, 90), .55, .18)), -22, .003, .2), jednou(usek(540264, 0, 1.1, 90), -22, .003, .2)]
def runa(): return [jednou(usek(271370, 0, 6.2, 90, None, .75), -23, .003, 2.5, -70)]
def meteorit():
    T = 3.6; n = int(T*SR); t = np.arange(n)/SR; s = sum_kruh(T, 60, 1500, -.5)[:n]*np.exp((t - T)*1.1)*(1 + .35*vlneni(T, 6, 22)[:n]); return [jednou(lay((s, 1, 0), (usek(683179, 0, 1.6, 60, None, .6), .6, .0), (usek(826377, 0, 2.2, 45, None, .8), .5, 1.6)), -17, .2, .25, -70)]
def letadlo_prelet(): return [jednou(usek(648720, 0, 14.2, 60), -23, .8, 2.5, -70)]
R.SADA.clear()
R.SADA.update(krumpac=(krumpac, [760565, 760566, 760567, 389726, 674388], 0, -2), jeskyne=(jeskyne, [136692, 0], 1, -4), kapka=(kapka, [395259, 395258, 532739], 0, -4), zaval=(zaval, [841241, 389722, 389726], 0, 0), mriz=(mriz, [399452, 760567], 0, -2),
 truhla=(truhla, [377552, 647648, 647646], 0, -2), pavouk=(pavouk, [800277], 0, 0), pavouk_smrt=(pavouk_smrt, [177433, 800277], 0, 0), netopyri=(netopyri, [437934], 0, 0), kopani=(kopani, [651293, 213005, 540264], 0, -4), runa=(runa, [271370], 0, -2), meteorit=(meteorit, [683179, 826377], 0, 0), letadlo_prelet=(letadlo_prelet, [648720], 0, -2))
if __name__ == "__main__": R.zapis(sys.argv[1:])
