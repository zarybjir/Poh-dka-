#!/usr/bin/env python3
"""Kresby ke střípkům příběhu: jako by je kreslily děti voskovkou. Vše vzniká zde, bez cizích předloh.
Spuštění: python3 tools/kresby/stripky.py   → game/ui/stripky/u??.png (900 × 675) a u31_skala.png (jen tahy, pro skálu)
          python3 tools/kresby/stripky.py dokresli   → game/ui/dokresli/: výřezy k dokreslení (<klíč>.jpg bez chybějící věci, <klíč>_cele.jpg s ní), předlohy a kartičky s výběrem.
Výřezy a tahy k obtažení (game/scripts/kresby.gd) mají stejné souřadnice."""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
W, H = 900, 675
KAM = os.path.join(os.path.dirname(__file__), "../../game/ui/stripky")
B = dict(r=(214,58,52), b=(52,110,196), y=(240,186,36), g=(74,150,66), o=(236,126,40), p=(128,80,168), k=(58,48,62), h=(134,88,56), s=(150,146,154), l=(246,176,190), t=(120,190,226), w=(252,250,244), z=(38,34,60), c=(232,196,160))

class Papir:
    def __init__(s, seed, pruhl=False):
        s.r = random.Random(seed); n = np.random.default_rng(seed); s.sk = pruhl
        g = n.random((H, W)); im = Image.fromarray((g*255).astype("uint8"))
        a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.1)), float); b = np.asarray(im.filter(ImageFilter.GaussianBlur(3.2)), float)
        s.zr = (a-a.mean())/a.std()*.75 + (b-b.mean())/b.std()*.45
        s.o = np.ones((H, W, 3))*np.array([250, 242, 220.]) + s.zr[..., None]*2.0; s.a = np.zeros((H, W)); s.vyr = None; s.chybi = False; s.jen = False; s.ted = False
    def _v(s, b): return [((x-s.vyr[0])*s.vyr[2]+W/2, (y-s.vyr[1])*s.vyr[2]+H/2) for x, y in b] if s.vyr else b
    def _k(s): return s.vyr[2]**.8 if s.vyr else 1.
    # ---- tahy
    def _hladce(s, b, uz=False):
        if len(b) < 3: return s._deli(b)
        q = [b[-1]]+list(b)+[b[0], b[1]] if uz else [b[0]]+list(b)+[b[-1]]; v = []
        for i in range(1, len(q)-2):
            p0, p1, p2, p3 = q[i-1:i+3]; n = max(4, int(math.dist(p1, p2)/5))
            for k in range(n):
                t = k/n; v.append(tuple(.5*((2*p1[j])+(-p0[j]+p2[j])*t+(2*p0[j]-5*p1[j]+4*p2[j]-p3[j])*t*t+(-p0[j]+3*p1[j]-3*p2[j]+p3[j])*t**3) for j in (0, 1)))
        v.append(q[-2]); return v
    def _deli(s, b):
        v = []
        for a, c in zip(b, b[1:]):
            n = max(2, int(math.dist(a, c)/5)); v += [(a[0]+(c[0]-a[0])*k/n, a[1]+(c[1]-a[1])*k/n) for k in range(n)]
        return v+[b[-1]]
    def tah(s, b, c="k", w=9, uz=False, rovne=False, tl=.85, tres=1.6):
        b = s._v(b); w *= s._k()
        v = s._deli(b+[b[0]] if uz else b) if rovne else s._hladce(b, uz); f = [s.r.uniform(0, 6.3) for _ in range(4)]
        m = Image.new("L", (W, H), 0); d = ImageDraw.Draw(m)
        for i, (x, y) in enumerate(v):
            x += tres*(math.sin(i*.21+f[0])+.6*math.sin(i*.53+f[1])); y += tres*(math.sin(i*.19+f[2])+.6*math.sin(i*.47+f[3])); q = w*.5*(1+.16*math.sin(i*.11+f[1])); d.ellipse((x-q, y-q, x+q, y+q), fill=255)
        s._vosk(np.asarray(m.filter(ImageFilter.GaussianBlur(.8)), float)/255, c, tl)
    def _vosk(s, m, c, tl):
        if s.chybi and s.ted: return      # věc, kterou má dítě dokreslit; náhoda běží dál, ostatní tahy zůstanou stejné
        if s.sk and c == "k": c = (250, 236, 206)      # na tmavé skále světlé obrysy
        k = np.clip((m*(.62+tl*1.15)+s.zr*.42-.42)*1.7, 0, 1)*np.clip(m*1.6, 0, 1)*.94; s.a = np.maximum(s.a, k); s.o = s.o*(1-k[..., None])+np.array(B[c] if isinstance(c, str) else c, float)*k[..., None]
    def vypln(s, b, c, uhel=-40, krok=11, w=12, tl=.62, hl=True):
        b = s._v(b); krok *= s._k()**.6; w *= s._k()**.6
        v = s._hladce(b, True) if hl else b+[b[0]]; m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon([tuple(q) for q in v], fill=255); m = np.asarray(m.filter(ImageFilter.MaxFilter(5)), float)/255
        u = math.radians(uhel+s.r.uniform(-7, 7)); e = (math.cos(u), math.sin(u)); n = (-e[1], e[0]); cx = sum(q[0] for q in v)/len(v); cy = sum(q[1] for q in v)/len(v); R = max(math.dist(q, (cx, cy)) for q in v)+14; t = -R; pts = []; z = 1
        while t < R: j = s.r.uniform(-3, 3); pts.append((cx+n[0]*(t+j)+e[0]*R*z, cy+n[1]*(t+j)+e[1]*R*z)); z = -z; t += krok
        l = Image.new("L", (W, H), 0); d = ImageDraw.Draw(l); d.line(pts, fill=255, width=round(w), joint="curve"); s._vosk(np.asarray(l.filter(ImageFilter.GaussianBlur(1)), float)/255*m, c, tl)
    # ---- tvary
    def kr(s, x, y, a, b=None, n=9, t=.05): b = b or a; return [(x+a*math.cos(i*6.283/n)*(1+s.r.uniform(-t, t)), y+b*math.sin(i*6.283/n)*(1+s.r.uniform(-t, t))) for i in range(n)]
    def bub(s, x, y, a, b=None, c=None, o="k", w=8, uhel=-40):
        q = s.kr(x, y, a, b)
        if c: s.vypln(q, c, uhel)
        s.tah(q+[q[0], q[1]], o, w)
    def oci(s, x, y, d, r=5):
        for k in (-1, 1): s.tah([(x+k*d-1, y), (x+k*d+1, y+1)], "k", r*2, tl=1)
    def usm(s, x, y, a, n=1, c="k", w=6): s.tah([(x-a, y), (x-a*.5, y+a*.45*n), (x, y+a*.6*n), (x+a*.5, y+a*.45*n), (x+a, y)], c, w)
    def slunce(s, x=95, y=90):
        s.bub(x, y, 42, c="y", o="o")
        for i in range(9): u = i*.698+.2; s.tah([(x+60*math.cos(u), y+60*math.sin(u)), (x+92*math.cos(u), y+92*math.sin(u))], "y", 9)
    def trava(s, y=590, c="g"):
        x = 10
        while x < W-14: h = s.r.uniform(18, 40); s.tah([(x, y+s.r.uniform(-4, 6)), (x+s.r.uniform(-7, 7), y-h)], c, 7); x += s.r.uniform(13, 21)
        s.tah([(8, y+4), (300, y+8), (600, y), (W-8, y+6)], c, 11)
    def srdce(s, x, y, a, c="r"): q = [(x, y+a), (x-a, y-.1*a), (x-.62*a, y-.78*a), (x, y-.3*a), (x+.62*a, y-.78*a), (x+a, y-.1*a)]; s.vypln(q, c, krok=9); s.tah(q, c, 8, uz=True)
    def mraz(s, n=16):
        for _ in range(n): x, y = s.r.uniform(30, W-30), s.r.uniform(25, 470); s.tah([(x-6, y), (x+6, y)], "t", 6); s.tah([(x, y-6), (x, y+6)], "t", 6)
    def nitka(s, x, y, yh=8, c="s"): s.tah([(x, y), (x+s.r.uniform(-8, 8), (y+yh)/2), (x+s.r.uniform(-14, 14), yh)], c, 4, tl=1, tres=.8)
    def pastelka(s, x, y, c, u=-60, d=92):
        u = math.radians(u); e = (math.cos(u), math.sin(u)); n = (-e[1]*12, e[0]*12); P = lambda t, k: (x+e[0]*t+n[0]*k, y+e[1]*t+n[1]*k); q = [P(0, -1), P(d, -1), P(d, 1), P(0, 1)]
        s.vypln(q, c, krok=7, w=9, tl=.9, hl=False); s.tah(q, "k", 5, uz=True, rovne=True); s.tah([P(d, -1), P(d+24, 0), P(d, 1)], "k", 5, rovne=True); s.tah([P(d+14, 0), P(d+24, 0)], c, 8)
    # ---- děti: Anička šaty a culíky, Kubík čepice, Lucinka malá s mašlí
    def dite(s, k, x, y, v=1.0, ruka=0):
        c, vl = {"anicka": ("r", "h"), "kubik": ("b", "h"), "lucinka": ("p", "y")}[k]; h = 210*v; hy = y-h+42*v
        if k == "kubik":
            q = [(x-30*v, y-h*.62), (x+30*v, y-h*.62), (x+30*v, y-h*.27), (x-30*v, y-h*.27)]
        else: q = [(x-16*v, y-h*.62), (x+16*v, y-h*.62), (x+46*v, y-h*.24), (x-46*v, y-h*.24)]
        s.vypln(q, c, tl=.8, hl=False); s.tah(q, "k", 7, uz=True, rovne=True)
        for z in (-1, 1):
            s.tah([(x+z*16*v, y-h*.25), (x+z*18*v, y-6), (x+z*34*v, y-4)], "k", 7, rovne=True); u = (x+z*74*v, y-h*(.66 if z == ruka or ruka == 2 else .36)); s.tah([(x+z*22*v, y-h*.56), u], "k", 7)
        s.bub(x, hy, 42*v, 40*v, c="c", uhel=20); s.oci(x, hy-4*v, 15*v, 4.5); s.usm(x, hy+13*v, 16*v, c="r")
        if k == "anicka":
            for z in (-1, 1): s.tah([(x, hy-42*v), (x+z*34*v, hy-30*v)], vl, 13); s.tah([(x+z*42*v, hy-14*v), (x+z*66*v, hy+4*v), (x+z*60*v, hy+34*v)], vl, 14); s.tah([(x+z*46*v, hy-12*v), (x+z*52*v, hy-4*v)], "r", 11)
        elif k == "kubik": s.vypln([(x-44*v, hy-16*v), (x-30*v, hy-52*v), (x+20*v, hy-54*v), (x+44*v, hy-16*v)], "g", krok=8); s.tah([(x-46*v, hy-16*v), (x+72*v, hy-14*v)], "g", 12)
        else:
            s.tah([(x-44*v, hy+18*v), (x-46*v, hy-18*v), (x, hy-46*v), (x+46*v, hy-18*v), (x+44*v, hy+18*v)], vl, 15)
            for z in (-1, 1): s.tah([(x, hy-52*v), (x+z*30*v, hy-74*v), (x+z*30*v, hy-38*v), (x, hy-52*v)], "l", 9)
        return (x+74*v, y-h*.66), (x-74*v, y-h*.66)
    def deti(s, y=600, v=1.0, x=(230, 450, 670), ruka=0):
        for k, q in zip(("anicka", "kubik", "lucinka"), x): s.dite(k, q, y, v*(.82 if k == "lucinka" else 1), ruka)
    def kankal(s, x, y, v=1.0, c="z", nes=()):
        q = [(x-92*v, y), (x-84*v, y-70*v), (x-38*v, y-150*v), (x-6*v, y-196*v), (x+26*v, y-146*v), (x+82*v, y-72*v), (x+92*v, y), (x+48*v, y-12*v), (x, y+5*v), (x-48*v, y-12*v)]
        s.vypln(q, c, tl=.95, krok=9); s.tah(q, "z", 9, uz=True)
        for z in (-1, 1): s.bub(x+z*28*v, y-84*v, 19*v, 22*v, c="w", w=5); s.tah([(x+z*28*v+4, y-82*v), (x+z*28*v+5, y-81*v)], "k", 13*v)
        s.usm(x, y-46*v, 24*v, c="w", w=7)
    def slovo(s, t, x, y, v=60, c="k", w=9):
        P = {"K": [[(0,0),(0,1)],[(.6,0),(0,.55),(.6,1)]], "O": None, "N": [[(0,1),(0,0),(.6,1),(.6,0)]], "E": [[(.55,0),(0,0),(0,1),(.55,1)],[(0,.5),(.45,.5)]], "C": [[(.6,.12),(.3,0),(0,.4),(.05,.8),(.35,1),(.6,.88)]], "?": [[(.05,.2),(.3,0),(.55,.2),(.3,.55),(.3,.7)],[(.3,.97),(.31,1)]], "A": [[(0,1),(.3,0),(.6,1)],[(.12,.62),(.48,.62)]], "I": [[(.3,0),(.3,1)]], "Č": [[(.6,.12),(.3,0),(0,.4),(.05,.8),(.35,1),(.6,.88)],[(.15,-.3),(.3,-.14),(.45,-.3)]], "U": [[(0,0),(.02,.75),(.3,1),(.58,.75),(.6,0)]], "B": [[(0,0),(0,1)],[(0,0),(.45,.08),(.42,.42),(0,.48),(.55,.6),(.5,.95),(0,1)]], "Í": [[(.3,0),(.3,1)],[(.28,-.12),(.45,-.3)]], "L": [[(0,0),(0,1),(.5,1)]], "·": [[(.3,.95),(.31,1)]]}
        for ch in t:
            q = P.get(ch, []); y2 = y+s.r.uniform(-5, 5)
            if ch == "O": s.bub(x+.3*v, y2+.5*v, .32*v, .5*v, o=c, w=w)
            for l in q or []: s.tah([(x+a*v, y2+b*v) for a, b in l], c, w, rovne=ch in "NKAELI")
            x += v*.92
    def kniha(s, x, y, a=230, b=170):
        for z in (-1, 1): q = [(x, y-b*.5), (x+z*a*.5, y-b*.62), (x+z*a, y-b*.5), (x+z*a, y+b*.5), (x+z*a*.5, y+b*.38), (x, y+b*.5)]; s.vypln(q, "w", hl=False, tl=.9); s.tah(q, "h", 10, uz=True)
    def uloz(s, jm):
        if s.sk: a = Image.fromarray(np.dstack([np.clip(s.o, 0, 255), s.a*255]).astype("uint8"), "RGBA"); a.save(f"{KAM}/{jm}.png", optimize=True); return
        k = np.zeros((H, W)); y, x = np.mgrid[0:H, 0:W]; e = np.minimum(np.minimum(x, W-1-x), np.minimum(y, H-1-y))+s.zr*1.3; al = np.clip((e-7)*.7, 0, 1); st = np.clip(1-(e-7)/16, 0, 1)*14
        a = Image.fromarray(np.dstack([np.clip(s.o-st[..., None]*np.array([.5, .8, 1.3]), 0, 255), al*255]).astype("uint8"), "RGBA"); a.save(f"{KAM}/{jm}.png", optimize=True)

def zajic(s, x, y, v=1.0, c="s"):
    for z in (-1, 1): s.bub(x+z*24*v, y-292*v, 17*v, 58*v, c=c); s.tah([(x+z*24*v, y-262*v), (x+z*24*v, y-318*v)], "l", 9*v)
    s.bub(x, y-86*v, 74*v, 86*v, c=c); s.bub(x, y-200*v, 56*v, 50*v, c=c); s.oci(x, y-208*v, 21*v, 5*v); s.tah([(x-3, y-190*v), (x+3, y-190*v)], "l", 14*v); s.usm(x, y-180*v, 16*v)
def u11(s):
    s.slunce(); s.trava(); zajic(s, 380, 588, 1.15); s.ted = True; q = [(345, 470), (424, 470), (416, 540), (352, 540)]; s.vypln(q, "b", tl=.95); s.tah(q, "k", 7, uz=True); m = [(372, 484), (398, 482), (388, 400)]
    m = [(364, 480), (408, 478), (396, 428), (380, 428)]; s.vypln(m, "o", krok=7, w=9, tl=1); s.tah(m, "o", 6, uz=True); [s.tah([(388, 428), (388+k*22, 388)], "g", 8) for k in (-1, 0, 1)]; s.ted = False; s.dite("anicka", 690, 594, 1.0, -1); s.pastelka(606, 446, "b", -150, 60)
def u12(s):
    s.vypln([(20, 20), (880, 20), (880, 200), (20, 200)], "z", krok=14, tl=.35, hl=False); s.bub(120, 110, 46, c="y", o="y"); x, y = 380, 380
    s.bub(x, y, 130, 160, c="h"); s.bub(x, y+50, 78, 96, c="c", w=5); [s.tah([(x+z*70, y-130), (x+z*108, y-196), (x+z*30, y-158)], "h", 14) for z in (-1, 1)]
    for z in (-1, 1): s.bub(x+z*52, y-62, 38, c="y", w=5); s.tah([(x+z*52, y-62), (x+z*52+2, y-60)], "k", 26); s.ted = True; s.tah(s.kr(x+z*52, y-62, 48)+[(x+z*52+48, y-62)], "r", 11); s.ted = False
    s.ted = True; s.tah([(x-6, y-64), (x+6, y-64)], "r", 11); s.ted = False; s.tah([(x-10, y-20), (x, y+4), (x+10, y-20)], "o", 12); s.tah([(110, 560), (380, 548), (560, 566)], "h", 24); [s.tah([(x+z*40, 530), (x+z*40, 556)], "o", 10) for z in (-1, 1)]; s.dite("kubik", 720, 610, 1.0, -1); s.pastelka(640, 462, "r", -160, 56)
def u13(s):
    s.trava(604); x = 330; q = [(x-90, 594), (x-44, 330), (x+44, 330), (x+90, 594)]; s.vypln(q, "p", tl=.7, hl=False); s.tah(q, "k", 8, uz=True, rovne=True); s.bub(x, 272, 58, 56, c="c", uhel=20); s.tah([(x-58, 280), (x-52, 222), (x, 204), (x+52, 222), (x+58, 280)], "s", 22); s.oci(x, 268, 20, 5); s.usm(x, 292, 22, c="r"); s.srdce(x, 420, 26)
    s.ted = True; q = [(x-46, 222), (x-50, 176), (x-78, 146), (x-50, 108), (x, 92), (x+50, 108), (x+78, 146), (x+50, 176), (x+46, 222)]; s.vypln(q, "w", tl=1, krok=7); s.tah(q, "b", 9); s.tah([(x-48, 220), (x, 226), (x+48, 220)], "b", 9); s.ted = False
    s.tah([(x+36, 372), (x+130, 420)], "k", 9); s.tah([(x+100, 430), (x+230, 430)], "s", 14); [s.bub(x+126+i*40, 404-(i%2)*4, 21, c="h", w=6) for i in range(3)]; [s.tah([(x+126+i*40, 372), (x+116+i*40, 346), (x+132+i*40, 318)], "s", 6) for i in range(3)]; s.dite("lucinka", 730, 604, 1.0, -1)
    for q in ((90, 130), (180, 70), (800, 110)): s.srdce(*q, 24, "l")
def zabka(s, x, y, v=1.0, c="g"):
    s.bub(x, y-80*v, 120*v, 82*v, c=c); [(s.bub(x+z*58*v, y-168*v, 34*v, c=c), s.tah([(x+z*58*v, y-168*v), (x+z*58*v+2, y-167*v)], "k", 20*v), s.tah([(x+z*100*v, y-40*v), (x+z*150*v, y-6*v), (x+z*70*v, y)], c, 20*v)) for z in (-1, 1)]; s.usm(x, y-92*v, 60*v, c="r", w=9)
def u21(s):
    q = [(60, 640), (70, 300), (250, 110), (450, 70), (650, 110), (830, 300), (840, 640)]; s.vypln(q, "b", tl=.4, krok=16); s.tah(q, "b", 13); [s.tah([(a, 130+abs(a-450)*.25), (a+(a-450)*.18, 300)], "t", 8) for a in range(200, 720, 100)]
    z = [(300, 470), (640, 330), (640, 610)]; s.vypln(z, "y", tl=.7, hl=False); s.tah([(255, 470), (315, 470)], "k", 26); zabka(s, 640, 590, .82)
    for k, x in (("anicka", 170), ("kubik", 330), ("lucinka", 470)): s.dite(k, x, 632, .72)
def podpisy(s, cele):
    """První stránka knihy: podpisy tří dětí. Rozmazané (střípek) jsou vidět jen první písmena."""
    for t, x, y, v, c in (("ANIČKA", 400, 180, 62, "r"), ("KUBÍK", 410, 310, 62, "b"), ("LUCINKA", 396, 436, 56, "p")):
        s.slovo(t if cele else t[0], x, y, v, c, 12)
        if not cele: s.vypln([(x+v*.95, y-6), (x+v*len(t)*.9, y+2), (x+v*len(t)*.92, y+v*.95), (x+v*.95, y+v)], c, krok=8, tl=.55, hl=False); [s.tah([(x+v*1.0, y+v*k), (x+v*len(t)*.55, y+v*k+s.r.uniform(-9, 9)), (x+v*len(t)*.93, y+v*k)], c, 17, tl=.6) for k in (.25, .5, .75)]
def u22(s):
    q = [(330, 70), (850, 70), (850, 600), (330, 600)]; s.vypln(q, "h", tl=.55, krok=15, hl=False); s.tah(q, "k", 9, uz=True, rovne=True); q = [(370, 120), (812, 120), (812, 550), (370, 550)]; s.vypln(q, "w", tl=1, krok=8, hl=False); podpisy(s, False)
    s.bub(190, 520, 92, 74, c="s"); s.bub(236, 430, 50, 42, c="s"); [s.bub(236+z*36, 388, 28, c="l", w=6) for z in (-1, 1)]; s.oci(244, 424, 16, 5); s.tah([(284, 438), (292, 440)], "k", 14); s.tah([(100, 540), (40, 500), (60, 430)], "l", 8); s.trava(612, "h")
def prvni(s):
    q = [(70, 50), (830, 50), (830, 625), (70, 625)]; s.tah(q, "h", 9, uz=True, rovne=True); podpisy(s, True); s.slunce(150, 140); s.srdce(770, 120, 30)
    s.dite("anicka", 140, 590, .60, 1); s.dite("kubik", 240, 590, .60); s.dite("lucinka", 322, 590, .48); [s.pastelka(500+i*92, 580, c, -12, 60) for i, c in enumerate("rbp")]; s.tah([(120, 604), (780, 606)], "g", 10)
def u23(s):
    s.vypln([(20, 20), (880, 20), (880, 330), (20, 330)], "z", krok=17, tl=.3, hl=False); [s.tah([(x, y), (x+2, y+1)], "y", 15) for x, y in ((120, 80), (260, 150), (420, 60), (600, 120), (770, 70), (820, 210))]; s.deti(620, .95, (180, 400, 610), 1)
    for x, y, c in ((300, 300, "r"), (520, 260, "b"), (700, 330, "p")): s.bub(x, y, 74, 46, c="w", o=c); s.tah([(x-20, y+44), (x-36, y+76), (x+4, y+46)], c, 8)
    s.srdce(300, 298, 20); s.bub(520, 258, 18, c="y", o="y", w=6); s.tah([(676, 344), (690, 306), (700, 340), (716, 304), (726, 342)], "g", 7); s.bub(800, 560, 62, 70, c="g"); s.oci(800, 540, 18, 6); s.usm(800, 566, 24)
def u31(s):
    s.deti(560, 1.05, (200, 450, 690), 1); s.pastelka(286, 392, "r", -75, 90); s.pastelka(536, 392, "b", -75, 90); s.pastelka(760, 430, "y", -75, 80); [s.tah([(x, 628), (x+2, 629)], "o", 20) for x in (390, 450, 510)]; s.tah([(120, 120), (240, 70), (330, 130), (430, 64), (560, 130), (690, 60), (790, 120)], "o", 12)
def l31(s):
    """Permoník s lucernou: předloha k plamínku v 3-1."""
    s.vypln([(20, 20), (880, 20), (880, 650), (20, 650)], "z", krok=16, w=14, tl=.35, hl=False); x = 330; s.tah([(60, 620), (450, 612), (840, 622)], "h", 14)
    for z in (-1, 1): s.bub(x+z*44, 594, 38, 24, c="h")
    q = [(x-84, 560), (x-70, 392), (x+70, 392), (x+84, 560)]; s.vypln(q, "g", tl=.85, hl=False); s.tah(q, "k", 8, uz=True, rovne=True); s.tah([(x-80, 506), (x+80, 506)], "h", 16); s.tah([(x+66, 420), (x+140, 440), (x+226, 400)], "k", 12); s.tah([(x-66, 420), (x-120, 470), (x-104, 520)], "k", 12)
    s.bub(x, 320, 74, 70, c="c", uhel=20); s.bub(x, 392, 66, 62, c="w"); s.oci(x, 312, 26, 6); s.bub(x, 338, 17, 14, c="l"); q = [(x-86, 296), (x-72, 236), (x, 206), (x+72, 236), (x+86, 296)]; s.vypln(q, "y", tl=.95); s.tah(q, "k", 9); s.tah([(x-96, 298), (x, 290), (x+96, 298)], "k", 11)
    l = 590; s.tah([(l-34, 402), (l-28, 366), (l, 352), (l+28, 366), (l+34, 402)], "h", 9); q = [(l-58, 426), (l-40, 400), (l+40, 400), (l+58, 426)]; s.vypln(q, "h", hl=False, tl=.9); s.tah(q, "k", 7, uz=True, rovne=True); q = [(l-50, 430), (l+50, 430), (l+44, 566), (l-44, 566)]; s.vypln(q, "w", hl=False, tl=.9, krok=9); s.tah(q, "k", 8, uz=True, rovne=True); q = [(l-56, 568), (l+56, 568), (l+62, 594), (l-62, 594)]; s.vypln(q, "h", hl=False, tl=.9); s.tah(q, "k", 7, uz=True, rovne=True)
    s.ted = True; q = [(l+4, 446), (l+32, 498), (l+24, 542), (l, 554), (l-24, 542), (l-32, 500), (l-12, 478)]; s.vypln(q, "y", krok=8, tl=1); s.tah(q, "o", 10, uz=True)
    for i in range(8): u = i*.785+.4; s.tah([(l+92*math.cos(u), 500+104*math.sin(u)), (l+128*math.cos(u), 500+146*math.sin(u))], "y", 9)
    s.ted = False
def u32(s):
    s.vypln([(20, 20), (880, 20), (880, 240), (20, 240)], "z", krok=17, tl=.32, hl=False); s.bub(780, 110, 46, c="y", o="y"); s.kniha(450, 420, 330, 260); s.tah([(170, 340), (380, 330)], "r", 9); s.tah([(170, 385), (370, 378)], "b", 9); s.tah([(180, 430), (350, 424)], "g", 9); s.zpi = 0
    for k, x, y in (("h", 200, 575), ("g", 420, 600), ("y", 640, 585)): s.bub(x, y, 44, 38, c="c", uhel=20); s.tah([(x-42, y-8), (x-20, y-40), (x+24, y-40), (x+42, y-6)], k, 17); [s.usm(x+z*16, y-2, 8, w=5) for z in (-1, 1)]; s.usm(x, y+14, 9, c="r", w=5)
    for i, (x, y) in enumerate(((470, 545), (505, 510), (548, 468))): v = 20+i*9; s.tah([(x, y), (x+v, y), (x, y+v), (x+v, y+v)], "t", 8, rovne=True)
def u33(s):
    s.kniha(450, 370, 370, 400); s.tah([(120, 270), (380, 256)], "r", 9); s.tah([(120, 330), (370, 318)], "b", 9); s.tah([(120, 390), (380, 380)], "g", 9); s.tah([(120, 450), (330, 442)], "o", 9); s.slovo("KONEC", 500, 330, 62, "k", 15); s.vypln([(500, 420), (790, 414), (770, 446), (520, 452)], "s", tl=.3)
    s.slovo("???", 560, 60, 66, "r", 10); s.bub(92, 600, 44, 30, c="r"); s.oci(92, 592, 14, 5); [s.tah([(92+z*40, 592), (92+z*74, 560), (92+z*62, 540)], "r", 11) for z in (-1, 1)]
def u41(s):
    s.mraz(); s.tah([(10, 610), (300, 602), (600, 614), (890, 606)], "t", 14); x = 340; [s.bub(x, y, r, c="w", o="b") for y, r in ((520, 92), (380, 68), (272, 50))]; s.oci(x, 262, 18, 6); q = [(x+2, 272), (x+70, 286), (x+2, 292)]; s.vypln(q, "o", krok=6, w=8, tl=1, hl=False); s.tah(q, "o", 5, uz=True, rovne=True); s.usm(x, 300, 20)
    [s.tah([(x, y), (x+2, y+1)], "k", 16) for y in (370, 410, 500)]; s.ted = True; s.tah([(x-52, 322), (x, 336), (x+54, 322)], "o", 28, tl=1); s.tah([(x+40, 334), (x+62, 400), (x+52, 450)], "o", 26, tl=1); [s.tah([(x-52+k*22, 318), (x-54+k*22, 338)], "r", 6) for k in range(5)]; s.ted = False; s.tah([(x-34, 222), (x+34, 222), (x+24, 180), (x-24, 180), (x-34, 222)], "k", 12); s.dite("lucinka", 680, 614, 1.05, -1); s.pastelka(604, 452, "o", -150, 60)
def u42(s):
    for i, (x, c) in enumerate(((190, "r"), (300, "b"), (410, "y"), (520, "g"), (630, "o"), (740, "p"))): y = 180+(i%2)*46; s.nitka(x+30, y+4); s.pastelka(x, y+92, c, -72, 80)
    s.deti(630, .82, (230, 450, 670), 2)
def u43(s):
    s.mraz(10); x = 330; q = [(x-110, 600), (x-74, 300), (x+74, 300), (x+110, 600)]; s.vypln(q, "b", tl=.7, hl=False); s.tah(q, "k", 8, uz=True, rovne=True); s.bub(x, 232, 64, 60, c="c", uhel=20); s.tah([(x-50, 250), (x-40, 300), (x, 330), (x+40, 300), (x+50, 250)], "w", 24); s.oci(x, 222, 22, 6); s.usm(x, 250, 20, c="r"); k = [(x-62, 184), (x-70, 110), (x-32, 146), (x, 94), (x+32, 146), (x+70, 110), (x+62, 184)]; s.vypln(k, "y", hl=False, tl=.95); s.tah(k, "o", 8, uz=True, rovne=True); s.ted = True; s.srdce(x, 420, 58); s.ted = False; [s.tah([(x+84*math.cos(u), 415+84*math.sin(u)), (x+108*math.cos(u), 415+108*math.sin(u))], "y", 8) for u in (0, .8, 1.6, 2.4, 3.2, 4, 4.8, 5.6)]; s.dite("anicka", 690, 604, 1.05, -1); s.pastelka(610, 448, "r", -155, 60)
def u51(s):
    s.vypln([(16, 16), (884, 16), (884, 660), (16, 660)], "z", krok=13, w=15, tl=.75, hl=False); s.slovo("KONEC", 230, 280, 96, "w", 15); [s.bub(348+z*22, 252, 17, 20, c="w", o="y", w=6) for z in (-1, 1)]; [s.tah([(348+z*22, 258), (349+z*22, 260)], "k", 12) for z in (-1, 1)]; s.usm(450, 442, 60, -1, "w", 8); s.tah([(318, 280), (308, 322)], "t", 11); s.tah([(382, 280), (390, 316)], "t", 11); s.tah([(60, 90), (450, 60), (840, 90)], "h", 12); s.tah([(60, 600), (450, 630), (840, 600)], "h", 12)
def u52(s):
    s.trava(620); s.kankal(330, 610, 1.35); [s.pastelka(210+i*44, 400-abs(i-2.5)*-14, c, -96+i*9, 78) for i, c in enumerate("rbygop")]
    for y in (420, 470, 530): s.tah([(60, y), (170, y-3)], "s", 7)
    s.deti(612, .62, (600, 710, 810), 0)
def u53(s):
    s.slunce(110, 100); s.kniha(500, 330, 330, 330); s.trava(636); s.bub(660, 300, 60, c=None, o="y", w=8); s.slovo("?", 640, 262, 74, "o", 12)
    for i, c in enumerate("rbg"): s.tah([(200, 230+i*52), (290, 222+i*52), (330, 236+i*52), (440, 226+i*52)], c, 9)
    s.deti(632, .74, (220, 400, 560), 2); s.kankal(752, 628, .8, "p")
def v22(s):
    """Vlak: předloha ke kolům ve 2-2."""
    s.slunce(110, 96); s.trava(640); s.tah([(20, 596), (450, 592), (880, 597)], "h", 12); [s.tah([(x, 600), (x-6, 626)], "h", 10) for x in range(50, 880, 74)]
    q = [(70, 380), (330, 380), (330, 516), (70, 516)]; s.vypln(q, "y", hl=False, tl=.9); s.tah(q, "k", 9, uz=True, rovne=True); [s.dite(j, x, 384, .56, 1) for j, x in (("anicka", 130), ("lucinka", 262))]; s.vypln(q, "y", hl=False, tl=.95); s.tah(q, "k", 9, uz=True, rovne=True); s.tah([(330, 480), (420, 480)], "k", 12)
    q = [(420, 260), (560, 260), (560, 516), (420, 516)]; s.vypln(q, "b", hl=False, tl=.9); s.tah(q, "k", 9, uz=True, rovne=True); q = [(446, 300), (534, 300), (534, 380), (446, 380)]; s.vypln(q, "w", hl=False, tl=1, krok=8); s.tah(q, "k", 7, uz=True, rovne=True); s.tah([(400, 250), (580, 250)], "r", 24, rovne=True)
    q = [(560, 366), (770, 366), (800, 440), (770, 516), (560, 516)]; s.vypln(q, "g", hl=False, tl=.9); s.tah(q, "k", 9, uz=True, rovne=True); q = [(690, 366), (676, 270), (756, 270), (742, 366)]; s.vypln(q, "r", hl=False, tl=.95); s.tah(q, "k", 8, uz=True, rovne=True); [s.bub(x, y, r, c="s", o="s", w=5) for x, y, r in ((700, 214, 30), (650, 160, 40), (580, 96, 52))]; s.oci(722, 432, 22, 6); s.usm(722, 462, 24)
    s.ted = True
    for x, r in ((200, 58), (490, 58), (690, 58)): s.bub(x, 532, r, c="w", w=16, o="r"); [s.tah([(x-r*.8*math.cos(u), 532-r*.8*math.sin(u)), (x+r*.8*math.cos(u), 532+r*.8*math.sin(u))], "r", 7) for u in (.5, 1.55, 2.6)]
    s.ted = False
def pokoj(s):
    """Dětský pokoj v albu: prázdný, věci do něj přidávají zlaté slabiky (game/scripts/zlata.gd)."""
    s.vypln([(14, 14), (886, 14), (886, 470), (14, 470)], "t", krok=26, w=13, tl=.34, hl=False); s.vypln([(14, 470), (886, 470), (886, 662), (14, 662)], "h", uhel=4, krok=17, w=14, tl=.5, hl=False); s.tah([(12, 470), (450, 466), (888, 471)], "h", 12)
    q = [(330, 60), (560, 60), (560, 268), (330, 268)]; s.vypln(q, "z", krok=9, tl=.95, hl=False); s.tah(q, "h", 20, uz=True, rovne=True); s.tah([(445, 66), (445, 262)], "h", 10); s.tah([(336, 164), (554, 164)], "h", 10); s.bub(502, 112, 24, c="y", o="y", w=5); [s.tah([(x, y), (x+2, y+1)], "y", 11) for x, y in ((372, 98), (404, 130), (372, 206), (418, 226), (478, 200), (524, 226))]
    s.tah([(318, 46), (300, 140), (312, 290)], "r", 26); s.tah([(572, 46), (592, 140), (580, 290)], "r", 26); s.tah([(296, 42), (594, 42)], "h", 12)
    s.tah([(622, 190), (872, 188)], "h", 18); s.tah([(650, 196), (650, 228)], "h", 10); s.tah([(846, 196), (846, 228)], "h", 10)
    s.bub(430, 590, 250, 58, c="l", o="p", w=10); s.bub(430, 590, 160, 33, o="p", w=7)
    for x in (52, 372): s.tah([(x, 330 if x < 100 else 392), (x, 566)], "h", 26, rovne=True)
    q = [(58, 440), (368, 440), (368, 520), (58, 520)]; s.vypln(q, "h", hl=False, tl=.95); s.tah(q, "k", 8, uz=True, rovne=True); s.vypln([(66, 398), (362, 398), (362, 446), (66, 446)], "w", hl=False, tl=1); s.tah([(66, 398), (362, 398)], "s", 7); s.bub(112, 386, 48, 24, c="w", o="s", w=7)
    q = [(674, 430), (862, 430), (862, 452), (674, 452)]; s.vypln(q, "o", hl=False, tl=.9); s.tah(q, "k", 8, uz=True, rovne=True); s.tah([(694, 456), (688, 584)], "k", 11); s.tah([(842, 456), (850, 584)], "k", 11)
# ---- dokreslování: klíč → (obrázek, střed x, y, zvětšení)
VYREZ = {"u11": ("u11", 384, 462, 2.3), "u12": ("u12", 380, 326, 2.2), "u13": ("u13", 330, 190, 2.3), "u22": ("v22", 445, 480, 1.35), "u31": ("l31", 590, 492, 2.2), "u41": ("u41", 350, 370, 2.3), "u43": ("u43", 330, 408, 2.0)}
def kapsa(s): q = [(300, 220), (610, 220), (590, 480), (450, 530), (310, 480)]; s.vypln(q, "b", tl=.95, hl=False); s.tah(q, "k", 16, uz=True, rovne=True); s.tah([(312, 280), (600, 280)], "w", 9)
def destnik(s): q = [(220, 330), (270, 190), (450, 120), (630, 190), (680, 330), (560, 300), (450, 330), (340, 300)]; s.vypln(q, "r", tl=.9); s.tah(q, "k", 14, uz=True); s.tah([(450, 330), (450, 540), (410, 575), (376, 540)], "h", 18)
def balonek(s): s.bub(450, 260, 130, 150, c="y", w=14); s.tah([(450, 412), (430, 480), (470, 540), (440, 590)], "k", 9)
def bryle(s):
    for z in (-1, 1): s.bub(450+z*115, 340, 92, c="w", o="r", w=22); s.tah([(450+z*205, 320), (450+z*262, 290)], "r", 20)
    s.tah([(428, 330), (450, 316), (472, 330)], "r", 20)
def bota(s): q = [(330, 150), (480, 150), (490, 360), (640, 420), (650, 510), (320, 510)]; s.vypln(q, "g", tl=.9, hl=False); s.tah(q, "k", 15, uz=True, rovne=True); s.tah([(310, 530), (660, 530)], "h", 24)
def trubka(s): q = [(260, 320), (520, 300), (660, 190), (660, 470), (520, 360), (260, 340)]; s.vypln(q, "y", hl=False, tl=.95); s.tah(q, "k", 14, uz=True, rovne=True); [s.tah([(x, 300), (x, 250)], "o", 18) for x in (330, 400, 470)]
def cepice(s): q = [(340, 480), (330, 370), (240, 290), (320, 170), (450, 130), (580, 170), (660, 290), (570, 370), (560, 480)]; s.vypln(q, "w", tl=1, krok=9); s.tah(q, "b", 16); s.tah([(338, 480), (450, 496), (562, 480)], "b", 16); s.tah([(336, 410), (450, 424), (564, 410)], "b", 10)
def kola(s): [(s.bub(x, 340, 118, c="w", w=26, o="r"), [s.tah([(x-96*math.cos(u), 340-96*math.sin(u)), (x+96*math.cos(u), 340+96*math.sin(u))], "r", 12) for u in (.5, 1.55, 2.6)]) for x in (310, 590)]
def koste(s): s.tah([(610, 120), (400, 420)], "h", 24); q = [(420, 380), (460, 420), (380, 590), (250, 480)]; s.vypln(q, "y", hl=False, tl=.95); s.tah(q, "o", 12, uz=True, rovne=True); [s.tah([(420, 420), (270+k*34, 500+k*26)], "o", 9) for k in range(4)]
def spicak(s): q = [(330, 480), (430, 120), (500, 200), (570, 480)]; s.vypln(q, "z", hl=False, tl=.95); s.tah(q, "z", 14, uz=True, rovne=True); s.tah([(220, 500), (450, 520), (680, 500)], "z", 30); s.tah([(338, 440), (450, 452), (562, 440)], "p", 24)
def plamen(s): q = [(470, 110), (590, 330), (560, 500), (450, 550), (340, 500), (310, 340), (400, 270)]; s.vypln(q, "y", tl=1); s.tah(q, "o", 20, uz=True); s.tah([(450, 370), (490, 450), (450, 500), (410, 450), (450, 370)], "r", 13)
def ryba(s): s.bub(410, 340, 160, 100, c="t", w=14); q = [(560, 340), (690, 240), (690, 440)]; s.vypln(q, "t", hl=False); s.tah(q, "k", 14, uz=True, rovne=True); s.tah([(330, 315), (334, 317)], "k", 24)
def kytka(s): s.tah([(450, 360), (440, 590)], "g", 18); [s.bub(450+92*math.cos(i*1.257-1.57), 260+92*math.sin(i*1.257-1.57), 58, c="l", w=11) for i in range(5)]; s.bub(450, 260, 46, c="y", w=11); s.tah([(444, 510), (520, 460)], "g", 18)
def sala(s): s.tah([(250, 230), (450, 300), (650, 230)], "o", 78, tl=1); s.tah([(570, 290), (620, 430), (590, 560)], "o", 70, tl=1); [s.tah([(270+k*90, 215+(k%4 > 0)*40), (262+k*90, 280+(k%4 > 0)*40)], "r", 15) for k in range(5)]; [s.tah([(560+k*28, 590), (556+k*28, 630)], "o", 12) for k in range(3)]
def plavky(s): q = [(260, 220), (640, 220), (680, 470), (480, 490), (450, 350), (420, 490), (220, 470)]; s.vypln(q, "b", hl=False, tl=.9); s.tah(q, "k", 15, uz=True, rovne=True); [s.bub(x, y, 26, c="y", o="y", w=6) for x, y in ((330, 300), (570, 310), (320, 420), (580, 420))]
def zmrzlina(s): q = [(340, 330), (560, 330), (450, 600)]; s.vypln(q, "o", hl=False, tl=.8); s.tah(q, "h", 14, uz=True, rovne=True); s.bub(450, 240, 122, 108, c="l", w=14)
def srdicko(s): s.srdce(450, 340, 190)
def budik(s): [s.bub(450+z*110, 180, 56, c="y", w=13) for z in (-1, 1)]; s.bub(450, 350, 165, c="w", o="r", w=24); s.tah([(450, 350), (450, 250)], "k", 16); s.tah([(450, 350), (520, 390)], "k", 16)
def klic(s): s.bub(330, 340, 88, c="y", w=16); s.bub(330, 340, 34, c="w", w=11); s.tah([(424, 340), (680, 340)], "y", 30); [s.tah([(x, 350), (x, 420)], "y", 26) for x in (590, 660)]
KARTY = "kola kapsa destnik balonek bryle bota trubka cepice koste spicak plamen ryba kytka sala plavky zmrzlina srdicko budik klic".split()
def dokresli(co):
    D = os.path.join(KAM, "../dokresli"); os.makedirs(D, exist_ok=True); jpg = lambda s, n: Image.fromarray(np.clip(s.o, 0, 255).astype("uint8")).save(f"{D}/{n}.jpg", quality=88)
    if co in KARTY:
        s = Papir(sum(map(ord, co))*3); globals()[co](s); a = Image.fromarray(np.dstack([np.clip(s.o, 0, 255), np.clip(s.a*330, 0, 255)]).astype("uint8"), "RGBA").crop((170, 60, 730, 650)); m = Image.new("RGBA", (620, 620)); m.paste(a, (30, 15)); m.resize((300, 300), Image.LANCZOS).save(f"{D}/k_{co}.png", optimize=True); return
    if co == "prazdna": jpg(Papir(9), co); return      # čistý papír na poslední stránku
    f, x, y, z = VYREZ[co]
    for chybi in (True, False): s = Papir(sum(map(ord, f))*7); s.vyr = (x, y, z); s.chybi = chybi; globals()[f](s); jpg(s, co if chybi else co+"_cele")
    if f != co: s = Papir(5); globals()[f](s); s.uloz(f)
def voskovka():
    """Textura tahu voskovkou, opakuje se podél čáry."""
    n = np.random.default_rng(8); g = Image.fromarray((n.random((64, 256*3))*255).astype("uint8")); g = np.asarray(g.filter(ImageFilter.GaussianBlur(1.3)), float)[:, 256:512]; g = (g-g.mean())/g.std(); y = np.abs(np.arange(64)-31.5)/32
    a = np.clip(1.25-g*.34-y[:, None]**6*1.6, 0, 1)*(y[:, None] < .97); r = np.linspace(0, 1, 40); a[:, -40:] = a[:, -40:]*(1-r)+a[:, :40][:, ::-1]*r
    Image.fromarray(np.dstack([np.full((64, 256, 3), 255), a*255]).astype("uint8"), "RGBA").save(os.path.join(KAM, "../dokresli/voskovka.png"))
if __name__ == "__main__":
    if sys.argv[1:2] == ["dokresli"]:
        from concurrent.futures import ProcessPoolExecutor
        with ProcessPoolExecutor(4) as e: list(e.map(dokresli, sys.argv[2:] or list(VYREZ)+["prazdna"]+KARTY))
        voskovka(); sys.exit()
    os.makedirs(KAM, exist_ok=True); from concurrent.futures import ProcessPoolExecutor
    def _1(a): k, sk = a; s = Papir(sum(map(ord, k))*7, sk); globals()[k](s); s.uloz(k+("_skala" if sk else ""))
    v = sys.argv[1:] or [f"u{a}{b}" for a in range(1, 6) for b in range(1, 4)]; import multiprocessing as mp
    pr = [mp.Process(target=_1, args=((k, False),)) for k in v]+([mp.Process(target=_1, args=(("u31", True),))] if "u31" in v else [])
    while pr:
        d = pr[:4]; pr = pr[4:]; [p.start() for p in d]; [p.join() for p in d]
