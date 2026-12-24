"""Orchestrální nástroje ze sady VS Chamber Orchestra: Community Edition (CC0). n("glock", 72, 1.0) vrátí tón."""
import functools, glob, re
import librosa
from dsp import *
V = f"{TMP}/vsco"
CESTY = {"glock": "Percussion/Glock/*", "marimba": "Percussion/Marimba/*", "xylo": "Percussion/Xylo/*", "harfa": "Strings/Harp/*", "pizz": "Strings/Violin Section/Pizz/*_v1_*", "cello_pizz": "Strings/Cello Section/pizzT/*_v1_*",
 "basa_pizz": "Strings/Solo Contrabass/Pizz/*_v1_*", "smycce": "Strings/Violin Section/susVib/*", "fletna": "Woodwinds/Flute/susvib/*_v1_*", "fletna_st": "Woodwinds/Flute/stac/*_v2_*", "klarinet_st": "Woodwinds/Clarinet/stac/*_v2_*", "fagot_st": "Woodwinds/Bassoon/stac/*_v2_*",
 "roh_st": "Brass/F Horn/stac/*_v2_*", "roh": "Brass/F Horn/sus/*_v2_*", "trubka_st": "Brass/Trumpet/stac/*_v2_*", "trubka": "Brass/Trumpet/sus/*_v1_*"}
PC = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
def nacti_wav(p):
    x, sr = sf.read(p); x = x.mean(1) if x.ndim > 1 else x
    if sr != SR: x = S.resample_poly(x, SR, sr)
    i = np.argmax(np.abs(x) > np.abs(x).max()*.04); return x[max(0, i-int(.003*SR)):]
@functools.lru_cache(None)
def sada(k):
    """Skutečná výška vzorků: třída tónu ze jména, oktáva a doladění změřením."""
    out = []
    for p in sorted(glob.glob(f"{V}/{CESTY[k]}")):
        m = re.search(r"_([A-G]#?)(-?\d)[_.]", p.split("/")[-1])
        if not m: continue
        x = nacti_wav(p); s = x[int(.04*SR):int(.6*SR)]; f = None
        if len(s) < 2048: continue
        c = [12*(o+1) + PC[m[1]] for o in range(0, 9)]; X = np.abs(np.fft.rfft(s*np.hanning(len(s)), 1 << 18)); fr = np.fft.rfftfreq(1 << 18, 1/SR)
        if k in ("glock", "xylo", "marimba"): f = fr[np.argmax(X*(fr > 60))]
        else:
            y = librosa.yin(s.astype(np.float32), fmin=40, fmax=2500, sr=SR, frame_length=4096); f = float(np.median(y))
        h = 69 + 12*np.log2(f/440); n = min(c, key=lambda q: abs(q-h))
        if abs(n-h) > 1: continue  # nespolehlivé měření
        out.append((n, h, x))
    return out
_prvni = {}
def n(k, midi, T=1.0, g=1.0, dozniv=.08):
    """Tón nástroje k o délce T s; doznívání na konci."""
    POUZITO.add("vsco"); a = min(sada(k), key=lambda s: abs(s[0]-midi)); x = vyska(a[2], 2**((midi-a[1])/12))[:int((T+dozniv)*SR)]
    return spicka(okraje(x, .0005, min(dozniv, .5*len(x)/SR)), 0)*g
def bici(vzor, i=0):
    """Bicí a efekty podle vzoru jména."""
    POUZITO.add("vsco"); return spicka(nacti_wav(sorted(glob.glob(f"{V}/{vzor}"))[i]), 0)
