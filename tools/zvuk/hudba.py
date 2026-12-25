"""Hudba: najde nejlepší místo smyčky (podobnost harmonie, barvy a rytmu), prolne spoj a srovná hlasitost na -18 LUFS. hudba.py [klíč...]
Fanfára „vitezstvi“ je vlastní, zahraná na nástroje VSCO 2 CE (CC0). Zdroje stáhne tools/zvuk/zdroje.py."""
import glob, sys
import librosa
from nastroje import *
def G(p): return sorted(glob.glob(f"{TMP}/oga/{p}"))[0]
# klíč: (stránka na opengameart.org, soubor, úsek od-do v s, nejkratší smyčka v s)
HUDBA = {
 "menu":     ("waltz-no-i", "*.wav", (0, 146), 80),
 "les":      ("rpg-the-enchanted-forest-of-min", "*.ogg", (0, 170), 90),
 "mlyn":     ("fun-adventure", "*.ogg", (0, 110), 60),
 "jeskyne":  ("the-peculiar-habits-of-the-cave-hermits", "*.ogg", (0, 185), 90),
 "led":      ("realm-of-fantasy", "*looping.ogg", None, 0),
 "zamek":    ("fantasy-music-the-savvy-merchant", "*.ogg", (0, 170), 90),
 "boss":     ("the-great-mantazinis-marching-circus-theme", "*.ogg", (0, 95), 50),
 "kankal":   ("trick-or-treat", "*", (0, 99), 55),
 "zaver":    ("rpg-the-mysterious-companion", "*.ogg", (0, 185), 90),
}
def najdi(x, a, b, nejmin, w=5.0, xf=.35):
    x = x[int(a*SR):int(b*SR)]; z = np.flatnonzero(np.abs(x).max(1) > .003); x = x[z[0]:z[-1]]; m = x.mean(1).astype(np.float32); h = 1024
    c = librosa.feature.chroma_stft(y=m, sr=SR, n_fft=4096, hop_length=h); f = librosa.feature.mfcc(y=m, sr=SR, n_mfcc=14, hop_length=h)[1:]
    r = librosa.feature.rms(y=m, frame_length=4096, hop_length=h); o = librosa.onset.onset_strength(y=m, sr=SR, hop_length=h)[None]
    Z = lambda q: (q - q.mean(1, keepdims=True))/(q.std(1, keepdims=True)+1e-6); n_ = min(q.shape[1] for q in (c, f, r, o))
    F = np.concatenate([Z(c[:, :n_])*1.2, Z(f[:, :n_])*.7, Z(20*np.log10(r[:, :n_]+1e-5))*1.6, Z(o[:, :n_])*1.6]); W = int(w*SR/h); p = W//2; nej = (1e9, 0, 0); k = int(xf*SR)
    q = lambda s, e: np.mean((F[:, s-p:s+p] - F[:, e-p:e+p])**2) - .25*(e-s)/n_
    for s in range(max(p, k//h+1), int(n_*.45), 2):
        for e in range(s + int(nejmin*SR/h), n_-p, 3): nej = min(nej, (q(s, e), s, e))
    d, s, e = nej; d, e = min((q(s, i), i) for i in range(e-4, e+5) if i+p <= n_)
    S0, E0 = s*h, e*h; ref = m[S0-k:S0+k]; R = int(.03*SR); cc = [np.dot(ref, m[E0-k+i:E0+k+i])/np.linalg.norm(m[E0-k+i:E0+k+i]) for i in range(-R, R, 3) if E0+k+i <= len(m)]
    E0 += -R + 3*int(np.argmax(cc)); cor = max(0, max(cc)/np.linalg.norm(ref)); t = np.linspace(0, 1, 2*k)[:, None]; A, B = np.cos(t*np.pi/2), np.sin(t*np.pi/2); g = 1/np.sqrt(1 + 2*cor*A*B)
    mix = (x[E0-k:E0+k]*A + x[S0-k:S0+k]*B)*g; print(f"   smyčka {a+S0/SR:.2f}–{a+E0/SR:.2f} s, vzdálenost {d:.2f}, korelace {cor:.2f}"); return np.concatenate([mix[k:], x[S0+k:E0-k], mix[:k]])
def pan(x, p): return np.stack([x*np.cos(p*np.pi/2), x*np.sin(p*np.pi/2)], 1)*np.sqrt(2)
# Hlavní motiv hry: valčík z menu (KLY, Waltz No. I) převedený do 4/4 a c moll. (tón, délka v dobách) po taktech; 0 = pomlka
TEMA = [((75, 1.5), (75, .5), (75, 1), (67, 1)), ((74, 1.5), (74, .5), (77, 1), (74, 1)), ((77, 1.5), (75, .5), (77, 1), (79, 1)), ((80, 1.5), (80, .5), (79, 1), (80, 1)),
        ((79, 1.5), (72, .5), (75, 1), (79, 1)), ((79, 1), (77, .5), (75, .5), (74, 1), (71, 1)), ((71, 1.5), (72, .5), (74, 1), (71, 1)), ((72, 1), (67, 1), (72, 1), (0, 1))]
AKORDY = [(36, 60, 63, 67), (43, 59, 65, 67), (36, 60, 63, 67), (44, 60, 63, 68), (36, 60, 63, 67), (43, 59, 62, 65), (43, 59, 65, 67), (36, 60, 63, 67)]
def melodie(T, t0, hraj):
    for i, takt in enumerate(T):
        c = t0 + 4*i
        for q, d in takt:
            if q: hraj(q, d, c)
            c += d
class Pasmo:
    """Smyčka z not: p(zvuk, doba, zisk, panorama); uzavri() přelije doznění konce na začátek."""
    def __init__(s, bpm, takty): s.b = 60/bpm; s.N = int(takty*4*s.b*SR); s.m = {}
    def __call__(s, x, c, g, kde): s.m.setdefault(kde, Mix(s.N/SR+4)).pridej(x, c*s.b, g)
    def uzavri(s, T, mix, hi=5500):
        N = s.N; y = sum(np.pad(pan(v.x, k), ((0, max(0, N*2-len(v.x))), (0, 0)))[:N*2] for k, v in s.m.items()); y = y[:N] + y[N:]; return dozvuk(np.concatenate([y, y]), T, mix, hi, stereo=True)[N:2*N]
def honicka():
    """Honička: motiv hry v rychlém galopu, 24 taktů, 144 úderů za minutu, 40 s."""
    p = Pasmo(144, 24); b = p.b
    BEH = [(68, 72, 75, 80), (67, 71, 74, 79), (66, 70, 73, 78), (67, 71, 74, 77), (68, 72, 77, 80), (69, 72, 75, 78), (67, 71, 74, 77), (67, 71, 74, 79)]; BAS = (44, 43, 42, 43, 41, 45, 43, 43)
    def galop(i, ak, plno):
        c = 4*i; bas, *h = ak
        for j in range(4): p(n("basa_pizz" if bas < 44 else "cello_pizz", bas if j % 2 == 0 else (bas+7 if bas < 41 else bas-5), .22, .8, .06), c+j, .75, .45); [p(n("pizz", q, .1, .3, .04), c+j+.5, .8, .6) for q in h]; p(n("klarinet_st", h[j % 3], .1, .2, .04), c+j+.5, .5, .32)
        for j in range(8): p(bici(f"Percussion/Claves1_Hit_v1_rr{1+j % 2}*")[:int(.06*SR)], c+j/2, .06 if j % 2 else .10, .28)
        for j in (.5, 1.5, 2.5, 3.5): p(bici("Percussion/Tamb1-Hit_v1_rr1*")[:int(.12*SR)], c+j, .12 if plno else .07, .72)
        for j in (0, 2): p(bici("Percussion/BDrumNewhit_v3_rr1*")[:int(.3*SR)], c+j, .34 if plno else .22, .5)
    for i, a in enumerate(AKORDY): galop(i, a, False); galop(8+i, a, True)
    for i, (z, bs) in enumerate(zip(BEH, BAS)):
        galop(16+i, (bs, *z[:3]), True); f = z + z[::-1] if i % 2 == 0 else z[::-1] + z       # běh po schodech
        for j, q in enumerate(f): p(n("xylo", q, .1, .4, .05), 64+4*i+j/2, .55, .7); p(n("pizz", q, .1, .4, .04), 64+4*i+j/2, .7, .4)
        p(n("roh_st", z[0]-12, .2, .4, .08), 64+4*i, .5, .6); p(n("roh_st", z[0]-12, .2, .35, .08), 64+4*i+1.5, .45, .6)
    def lehce(q, d, c): p(n("fletna_st", q, .12, .8, .06), c, .8, .4); p(n("pizz", q, .14, .5, .05), c, .6, .55); p(n("xylo", q+12, .1, .25, .05), c, .4, .7)
    def naplno(q, d, c): p(n("trubka_st" if d < 1.2 else "trubka", q, d*b*.85, .5, .08), c, .7, .4); p(n("smycce", q, d*b*.9, .4, .1), c, .7, .3); p(n("smycce", q+12, d*b*.9, .25, .1), c, .5, .3); p(n("glock", q+12, .3, .3, .2), c, .45, .7)
    melodie(TEMA, 0, lehce); melodie(TEMA, 32, naplno)
    for c, t in ((28, 4), (60, 4), (92, 4)): x = bici("Percussion/Snare2-rollSN_v3_rr1*")[:int(t*b*SR)]; p(okraje(x*np.linspace(.05, 1, len(x))**1.5, .01, .03), c, .26, .55)
    for i in range(16): p(bici("Percussion/Timpani/Timpani2_Hit_v3_rr1*")[:int(.8*SR)], 32+4*i, .2, .5)
    return p.uzavri(1.1, .16)
def ticho():
    """Schovávaná: útržky motivu hry v pizzicatu, tikot a pomlky. 12 taktů, 96 úderů za minutu, 30 s."""
    p = Pasmo(96, 12)
    U = {0: ((75, 0), (75, 1.5)), 1: ((74, 0), (77, 1), (74, 2)), 3: ((77, 0), (75, 1.5), (79, 2)), 4: ((80, 0), (79, 1)), 6: ((79, 0), (72, 1.5), (75, 2)), 7: ((74, 0),), 9: ((71, 0), (72, .5), (74, 1)), 10: ((71, 0), (72, 2))}
    for t, noty in U.items():
        for i, (q, c) in enumerate(noty): p(n("pizz", q, .2, .8, .08), 4*t+c, .9, .4); p(n("harfa", q, .6, .5, .3), 4*t+c, .4, .55); (p(n("glock", q+12, .8, .3, .5), 4*t+c, .5, .7) if i == len(noty)-1 else None)
    for t, q in ((0, 48), (1, 43), (3, 48), (4, 44), (6, 48), (7, 43), (9, 43), (10, 48)): p(n("cello_pizz", q, .3, .8, .15), 4*t, .8, .45)
    for t, q in ((2, 51), (5, 50), (8, 51), (11, 47)): p(n("fagot_st", q, .16, .6, .06), 4*t+1, .55, .35); p(n("fagot_st", q-1, .16, .5, .06), 4*t+1.5, .5, .35)
    for c in range(48): p(bici("Percussion/Claves1_Hit_v1_rr1*" if c % 2 else "Percussion/LogDrumHi_MedM_v1_rr1*")[:int(.07*SR)], c, .15 if c % 2 else .19, .35+.3*(c % 2))
    p(n("smycce", 67, 3., .12, 1.), 20, .5, .3); p(n("smycce", 68, 3., .12, 1.), 44, .5, .3)
    return p.uzavri(1.5, .24)
def pochod():
    """Pochod loutek pro bosse KONEC: motiv valčíku z menu (KLY, Waltz No. I) převedený do 4/4 a c moll. Smyčka 24 taktů, 96 úderů za minutu, 60 s."""
    b = 60/96; L = 24*4*b; N = int(L*SR); m = {}
    def p(x, c, g, kde): m.setdefault(kde, Mix(L+4)).pridej(x, c*b, g)
    STRED = [((84, 2), (80, 1), (79, 1)), ((77, 1.5), (80, .5), (84, 2)), ((85, 2), (80, 1), (77, 1)), ((79, 1), (78, 1), (77, 1), (74, 1)), ((75, 1), (74, .5), (72, .5), (67, 2)), ((71, 1), (74, 1), (77, 1), (79, 1))]
    AK2 = [(44, 60, 63, 68), (41, 60, 65, 68), (37, 61, 65, 68), (43, 59, 65, 67), (36, 60, 63, 67), (43, 59, 65, 67)]
    def krok_loutek(i, ak, plno):   # um-pa: těžké kroky dole, dřevěné klapání nahoře
        c = 4*i; bas, *h = ak
        for j, q in enumerate((bas, bas+7 if bas < 41 else bas-5)):
            p(n("basa_pizz", q, .5, .8, .15), c+2*j, .85, .45); p(n("fagot_st", q+12, .2, .55, .06), c+2*j, .8, .4); p(n("roh_st", q+12, .2, .35, .06), c+2*j, .5 if plno else .25, .6); p(bici("Percussion/BDrumNewhit_v3_rr1*"), c+2*j, (.42 if plno else .26)*(1 if j == 0 else .75), .5)
            for q2 in h: p(n("pizz", q2, .14, .3, .05), c+2*j+1, .75, .62); p(n("klarinet_st", q2, .14, .18, .05), c+2*j+1, .6, .3)
        for j in (1, 3): p(bici("Percussion/LogDrumHi_MedM_v2_rr1*")[:int(.18*SR)], c+j, .30, .75)
        for j, g in ((0, .5), (.5, .25), (1, .4), (1.75, .2), (2, .5), (2.5, .25), (3, .4), (3.5, .3)): p(bici(f"Percussion/Claves1_Hit_v1_rr{1+int(j*2)%2}*")[:int(.07*SR)], c+j, g*.20, .25)
    for i in range(2): krok_loutek(i, (36, 60, 63, 67) if i == 0 else (43, 59, 65, 67), False)
    for q, c in ((60, 0), (63, 1.5), (62, 2), (59, 4), (62, 5.5), (59, 6)): p(n("fagot_st", q, .25, .5, .06), c, .8, .4)
    for i, a in enumerate(AKORDY): krok_loutek(2+i, a, False); krok_loutek(10+i, a, True)
    # poprvé tiše: fagot a pizzicato, po něm klarinet; podruhé žestě a smyčce
    def tise(q, d, c): p(n("fagot_st", q-12, min(.3, d*b*.8), .8, .08), c, 1, .42); p(n("pizz", q, .2, .5, .06), c, .7, .6); p(n("klarinet_st", q, .18, .35, .06), c, .7, .35)
    def plne(q, d, c):
        dl = d*b*.9; k, z = ("trubka_st", .06) if d < 1.2 else ("trubka", .25); p(n(k, q, dl, .55, z), c, .8, .4); p(n("roh" if d >= 1.2 else "roh_st", q-12, dl, .5, z), c, .8, .62); p(n("smycce", q, dl, .35, .12), c, .6, .3); p(n("xylo", q+12, .15, .3, .08), c, .5, .72)
    def hodiny(q, d, c): p(n("glock", q, 1., .5, .6), c, .8, .62); p(n("harfa", q-12, 1., .5, .5), c, .7, .4)
    melodie(TEMA, 8, tise); melodie(TEMA, 40, plne); melodie(STRED, 72, hodiny)
    for i, a in enumerate(AKORDY):
        for q in a[1:]: p(n("smycce", q+12 if q < 62 else q, 3.8*b, .14, .3), 40+4*i, .55, .35)
        p(bici("Percussion/Timpani/Timpani2_Hit_v3_rr1*"), 40+4*i, .26, .5)
    for i, a in enumerate(AK2):   # hrací skříňka a tikot
        c = 72+4*i; p(n("cello_pizz", a[0]+12, .5, .6, .2), c, .7, .45); p(n("roh", a[0]+12, 3.6*b, .25, .5), c, .5, .55)
        for j in range(4): p(bici("Percussion/Claves1_Hit_v1_rr1*" if j % 2 else "Percussion/LogDrumHi_MedM_v1_rr1*")[:int(.09*SR)], c+j, .16, .3+.4*(j % 2)); p(n("harfa", a[1+j % 3], .5, .3, .3), c+j+.5, .6, .6)
    for c, g in ((36, .3), (68, .3), (92, .34)): x = bici("Percussion/Snare2-rollSN_v3_rr1*")[:int(4*b*SR)]; p(okraje(x*np.linspace(.05, 1, len(x))**1.5, .01, .03), c, g, .55)
    p(bici("Percussion/Triangle3-HitM_v2_rr1*"), 8, .1, .7); p(bici("Percussion/Triangle3-HitM_v2_rr1*"), 72, .1, .7)
    y = sum(np.pad(pan(v.x, k), ((0, max(0, N*2-len(v.x))), (0, 0)))[:N*2] for k, v in m.items()); y = y[:N] + y[N:]      # doznění konce se přelije na začátek
    return dozvuk(np.concatenate([y, y]), 1.6, .20, 5000, stereo=True)[N:2*N]
def fanfara():
    """Tá-ta-ta-tá, ta-tá! v C dur: trubky, roh, zvonkohra, harfa, tympány."""
    b = .14; m = {}; 
    def p(x, c, g, kde): m.setdefault(kde, Mix(.1)).pridej(x, c, g)
    for c, d, tr, tr2 in ((0, 1, 67, 64), (1, 1, 67, 64), (2, 1, 67, 64), (3, 3, 72, 67), (6, 2, 71, 67), (8, 1, 72, 67), (9, 3, 74, 71), (12, 9, 76, 72)):
        nn = "trubka_st" if d < 3 else "trubka"; dl = b*d*.92; p(n(nn, tr, dl, .55, .06 if d < 3 else .5), c*b, 1, .4); p(n(nn, tr2, dl, .42, .06 if d < 3 else .5), c*b, 1, .62); p(n("glock", tr+12, .5, .30, .4), c*b, 1, .7); p(n("pizz", tr, .2, .4), c*b, 1, .3)
    for c, d, q in ((3, 3, 60), (6, 3, 55), (9, 3, 55), (12, 9, 60)): p(n("roh", q, b*d*.95, .45, .5), c*b, 1, .35); p(n("smycce", q+12, b*d, .25, .4), c*b, 1, .5)
    for c, ch in ((3, (48, 60, 64, 67)), (6, (55, 59, 62)), (9, (55, 59, 65)), (12, (48, 60, 64, 67, 72, 76))): [p(n("harfa", q, 1.2, .35, .5), c*b+.012*i, 1, .55) for i, q in enumerate(ch)]
    for c, g in ((3, .35), (9, .3), (12, .5)): p(bici("Percussion/Timpani/Timpani2_Hit_v3_rr1*"), c*b, g*.6, .5)
    for i, q in enumerate(q for q in range(72, 104) if q % 12 in (0, 2, 4, 7, 9)): p(n("glock", q, .5, .16, .4), 12*b+.1+.045*i, 1, .3+.03*i)
    p(bici("Percussion/Triangle6-Hit_v2_rr1*"), 12*b, .12, .7); N = int(5.2*SR); y = sum(np.pad(pan(v.x, k), ((0, max(0, N-len(v.x))), (0, 0)))[:N] for k, v in m.items()); d = dozvuk(y, 1.5, .22, 6500, stereo=True)[:N]; return okraje(d, .002, 1.6)
VLASTNI = dict(konec=pochod, honicka=honicka, ticho=ticho)
if __name__ == "__main__":
    P = f"{TMP}/hudba_meta.json"; M = json.load(open(P)) if os.path.exists(P) else {}
    for k in sys.argv[1:] or [*HUDBA, *VLASTNI, "vitezstvi"]:
        if k == "vitezstvi": x = fanfara(); zdroj = "vsco"
        elif k in VLASTNI: x = VLASTNI[k](); zdroj = "vsco"
        else:
            s, vzor, usek, mn = HUDBA[k]; x = nacti(G(f"{s}/{vzor}")); x = najdi(x, *usek, mn) if usek else x; zdroj = f"oga:{s}"
        x = hlasitost(x - x.mean(0), -18, -1.5); uloz(x, f"hudba/{k}.ogg", 4); M[k] = dict(soubor=f"hudba/{k}.ogg", delka=round(len(x)/SR, 2), smycka=k != "vitezstvi", zdroje=[zdroj]); print(k, M[k]["delka"], flush=True); json.dump(M, open(P, "w"), indent=1)
