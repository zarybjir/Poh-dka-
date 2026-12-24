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
if __name__ == "__main__":
    P = f"{TMP}/hudba_meta.json"; M = json.load(open(P)) if os.path.exists(P) else {}
    for k in sys.argv[1:] or [*HUDBA, "vitezstvi"]:
        if k == "vitezstvi": x = fanfara(); zdroj = "vsco"
        else:
            s, vzor, usek, mn = HUDBA[k]; x = nacti(G(f"{s}/{vzor}")); x = najdi(x, *usek, mn) if usek else x; zdroj = f"oga:{s}"
        x = hlasitost(x - x.mean(0), -18, -1.5); uloz(x, f"hudba/{k}.ogg", 4); M[k] = dict(soubor=f"hudba/{k}.ogg", delka=round(len(x)/SR, 2), smycka=k != "vitezstvi", zdroje=[zdroj]); print(k, M[k]["delka"], flush=True); json.dump(M, open(P, "w"), indent=1)
