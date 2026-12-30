"""Kontrola zvuku: úplnost, délky, hlasitost, přebuzení, ticho na začátku, spoje smyček, velikost. kontrola.py [--vse] vypíše i soubory v pořádku."""
import glob, hashlib, json, sys
from dsp import *
HUDBA = "menu les mlyn jeskyne led zamek boss kankal zaver konec honicka ticho vitezstvi".split()
VAR = dict(kresleni=3, krok_trava=4, krok_kamen=4, krok_drevo=4, krok_snih=4, skok=2, stetec=3, kapka=3, kanka_skok=3, kanka_zahnana=3, kvak=3, pip=3)
EFEKTY = ("kvak pip krok_trava krok_kamen krok_drevo krok_snih skok dopad drep stetec namoceni vymyti spatna_barva rozliti kapka pismeno srdicko au pad navrat kontrolni_bod paka deska_dolu deska_nahoru bedna_tlaceni bedna_dopad brana most skok_houba gejzir "
 "stonek_roste ohen led_taje oblacek klic odemknuti zvednuti hod zvonek_1 zvonek_2 zvonek_3 zvonek_4 zvonek_5 zvonek_6 spravne vyreseno kanka_skok kanka_zahnana netopyr plivnuti plac_inkoust stit boss_dopad boss_au boss_konec drak_rev led_klouzani "
 "rev guma balvan lavina oci obrys den_noc vytrzena_stranka vlak pist hop_dvere nitka razitko promena skrt ruka pismeno_rana potlesk kolo zrcadlo paprsek lucerna menu_pohyb menu_ok menu_zpet stranka truhla prasknuti mluvi okoli_les okoli_mlyn okoli_jeskyne okoli_led okoli_zamek kresleni vysati").split()
SMYCKY = "guma balvan lavina vlak bedna_tlaceni gejzir ohen led_klouzani kolo paprsek okoli_les okoli_mlyn okoli_jeskyne okoli_led okoli_zamek".split()
chyby, varovani = [], []
def spoj(x):
    """Skok ve spoji proti běžným rozdílům vzorků a rozdíl hlasitosti kolem spoje proti běžnému kolísání (dB)."""
    m = x if x.ndim == 1 else x.mean(1); d = np.abs(np.diff(m)); s = abs(m[0]-m[-1])/(np.percentile(d, 99.5)+1e-9)
    w = int(.1*SR); y = np.concatenate([m, m]); r = 10*np.log10(np.convolve(y*y, np.ones(w)/w, "valid")[::w//4]+1e-9); q = np.abs(r[4:]-r[:-4]); i = int((len(m)-w)/(w//4)); jinde = q[8:max(9, i-8)]; return s, float(q[max(0, i-3):i+4].max()), float(np.percentile(jinde, 99.7))
def soubor(rel, nazev, sm, hlidka):
    p = os.path.join(AUDIO, rel)
    if not os.path.exists(p): chyby.append(f"{nazev}: chybí {rel}"); return
    x, sr = sf.read(p); pr = np.abs(x).max(); m = x if x.ndim == 1 else np.abs(x).max(1); a = np.flatnonzero(np.abs(m) > pr*.02); T = len(x)/sr; L = lufs(x) if sr == SR else 0; z = []
    if sr != SR: z.append(f"vzorkování {sr}")
    if pr > .995: z.append(f"přebuzení {pr:.3f}")
    if not sm and a[0]/sr > .05: z.append(f"ticho na začátku {a[0]/sr*1000:.0f} ms")
    if not sm and np.abs(m[-int(.005*sr):]).max() > .05*pr: z.append("useknutý konec")
    if abs(x.mean()) > .003: z.append("stejnosměrná složka")
    if sm:
        s, q, b = spoj(x)
        if s > 1.6: z.append(f"lupnutí ve spoji {s:.1f}×")
        if q > max(b*1.1, 3): z.append(f"skok hlasitosti ve spoji {q:.1f} dB (běžně {b:.1f})")
    z += hlidka(T, L, x) or []; (varovani if z else [None]).append(f"{nazev}: " + ", ".join(z)) if z else None
    if "--vse" in sys.argv: print(f"{rel:36} {T:6.2f} s {L:6.1f} LUFS {'smyčka' if sm else ''} {'! ' + ', '.join(z) if z else ''}")
if __name__ == "__main__":
    I = json.load(open(f"{AUDIO}/index.json"))
    for k in HUDBA:
        e = I["hudba"].get(k)
        if not e: chyby.append(f"hudba {k}: není v indexu"); continue
        lo, hi = (3, 7) if k == "vitezstvi" else (28, 200); soubor(e["soubor"], f"hudba {k}", e["smycka"], lambda T, L, x: ([f"délka {T:.1f} s"] if not lo <= T <= hi else []) + ([f"hlasitost {L:.1f}"] if abs(L+18) > 1.5 else []) + (["není stereo"] if x.ndim == 1 else []))
    for k in EFEKTY:
        e = I["efekty"].get(k)
        if not e: chyby.append(f"efekt {k}: není v indexu"); continue
        if len(e["varianty"]) < VAR.get(k, 1): chyby.append(f"efekt {k}: jen {len(e['varianty'])} variant")
        if e["smycka"] != (k in SMYCKY): chyby.append(f"efekt {k}: smyčka {e['smycka']}")
        for v in e["varianty"]: soubor(v, v, e["smycka"], lambda T, L, x: ([f"délka {T:.2f} s"] if not (.5 if e["smycka"] else .03) <= T <= (40 if e["smycka"] else 4) else []))
    mam = {os.path.relpath(p, AUDIO) for d in ("hudba", "efekty") for p in glob.glob(f"{AUDIO}/{d}/*") if not p.endswith(".import")}; vedene = {e["soubor"] for e in I["hudba"].values()} | {v for e in I["efekty"].values() for v in e["varianty"]}
    if mam - vedene: varovani.append(f"soubory mimo index: {sorted(mam-vedene)}")
    vel = sum(os.path.getsize(f"{AUDIO}/{p}") for p in mam)/1e6
    if vel > 45: chyby.append(f"velikost {vel:.1f} MB přes 45 MB")
    from postavy import otisk
    H = json.load(open(f"{AUDIO}/hlasy.json")); O = json.load(open(f"{AUDIO}/hlasy/_hash.json")) if os.path.exists(f"{AUDIO}/hlasy/_hash.json") else {}; n = T = 0
    for i, h in H.items():
        p = f"{AUDIO}/hlasy/{i}.ogg"
        if not os.path.exists(p) or O.get(i, {}).get("hash") != otisk(h["kdo"], h["text"], i): chyby.append(f"hlas {i}: chybí nebo je zastaralý"); continue
        x, sr = sf.read(p); L = pyln.Meter(sr).integrated_loudness(x) if len(x) > .45*sr else -18; n += 1; T += len(x)/sr; a = np.flatnonzero(np.abs(x) > .02*np.abs(x).max()); z = []
        if abs(L+18) > 1.6: z.append(f"hlasitost {L:.1f}")
        if a[0]/sr > .12: z.append(f"ticho na začátku {a[0]/sr:.2f} s")
        if O[i].get("cer", 0) > .15: z.append(f"rozpoznání řeči nesedí (chybovost {O[i]['cer']:.2f}: „{O[i].get('slyset', '')}“)")
        if z: varovani.append(f"hlas {i}: " + ", ".join(z))
    velh = sum(map(os.path.getsize, glob.glob(f"{AUDIO}/hlasy/*.ogg")))/1e6
    print(f"hudba a efekty: {len(mam)} souborů, {vel:.1f} MB; hlasy: {n}/{len(H)}, {T/60:.1f} min, {velh:.1f} MB")
    for v in varovani: print("VAROVÁNÍ", v)
    for c in chyby: print("CHYBA", c)
    print("v pořádku" if not chyby else f"{len(chyby)} chyb"); sys.exit(bool(chyby))
