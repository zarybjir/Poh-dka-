"""Vystřihne hlášky, přidá rádiový filtr a zaklapnutí klíčování, srovná hlasitost."""
import json, sys
import numpy as np
from scipy import signal as S
from dsp import *
from voice_lines import L
FIX = {  # ruční opravy střihu (dávka, od, do)
 "vo_mission_start_1": ("V1", 25.72, 28.48), "vo_mission_start_2": ("V1", 31.32, 34.07),
 "vo_ring_streak_2": ("V1", 36.98, 38.66), "vo_ring_missed_2": ("V1", 41.80, 43.83)}
def noise(n, lo, hi): return bp(rng.standard_normal(n + 2000), lo, hi)[1000:1000+n]
def radio(x, who):
    x = bp(x, 300, 3400, 4); x /= np.sqrt(np.mean(x**2)) + 1e-9
    env = np.sqrt(bp(x**2, None, 12).clip(1e-6)); x = x / (env.clip(.25)**.45)            # komprese
    d = 1.5 if who == "V" else 2.2; x = np.tanh(x*d*.45)/d*2
    x = bp(x, 300, 3400, 3); x /= np.abs(x).max()
    k = int(.07*SR); q = int(.16*SR); y = np.zeros(len(x) + k + q); y[k:k+len(x)] = x
    bed = noise(len(y), 400, 3200); bed /= np.abs(bed).max(); y += bed * (.012 if who == "V" else .022)
    if who == "J": t = np.arange(len(y))/SR; y += .012*bp(S.sawtooth(2*np.pi*98*t)+S.sawtooth(2*np.pi*131*t), 300, 1500)
    c = int(.018*SR); e = np.exp(-np.arange(c)/(.004*SR)); y[:c] += .55*noise(c, 500, 3400)/3*e                  # cvaknutí na začátku
    n = int(.11*SR); s = noise(n, 700, 3400); s /= np.abs(s).max(); s *= np.exp(-np.linspace(0, 3.2, n)); y[-q:-q+n] += .42*s  # šum na konci
    c2 = noise(c, 500, 3000)/3*e; y[-q+n:-q+n+c] += .3*c2
    return fade(y, .001, .01)
if __name__ == "__main__":
    cuts = json.load(open(f"{TMP}/gem/cuts.json")); cuts.update({k: list(v) for k, v in FIX.items()}); json.dump(cuts, open(f"{TMP}/gem/cuts.json", "w"))
    for k, who, _ in L:
        b, a, e = cuts[k]; x = load(f"{TMP}/gem/vo_{b}.wav", True, max(0, a-.05), e-a+.17)
        y = loud(radio(fade(x, .02, .03), who), -18); save(y, f"voice/{k}.ogg")
    print(len(L), "hotovo")
