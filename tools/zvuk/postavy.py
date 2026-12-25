"""Hlasy postav. Každá mluví podle vzoru z hlasy/<vzor>.npy (vybral je obsazeni.py z hlasů, které si model vymyslel sám).
tempo = slabiky za sekundu i s nádechy (klidné čtení pohádky má 3,5 až 4,2), pasek = lehký posun výšky i barvy hlasu (délka věty zůstává),
pokusy = z kolika povedených pokusů se vybírá. NALADY mění vzor nebo tempo u některých vět (podle id)."""
import hashlib, json, os, re
POSTAVY = {
 "vypravec":  dict(vzor="vypravec", tempo=3.9, pokusy=2),
 "jiskra":    dict(vzor="jiskra", tempo=4.3),
 "sova":      dict(vzor="babicka", tempo=3.6, pasek=.96),
 "vodnik":    dict(vzor="deda", tempo=3.7, pasek=.95, bubliny=True),
 "drak":      dict(vzor="hlubas", tempo=3.9, pasek=.96),
 "kankal":    dict(vzor="skret", tempo=4.4, pasek=1.26),
 "jezibaba":  dict(vzor="babicka", tempo=4.0, pasek=1.06),
 "kral":      dict(vzor="hlubas", tempo=3.6),
 "princezna": dict(vzor="divka", tempo=4.1),
 "zajic":     dict(vzor="kluk", tempo=4.4, pasek=1.14),
 "pernicek":  dict(vzor="kluk", tempo=4.2, pasek=1.06),
 "mysak":     dict(vzor="divka", tempo=4.3, pasek=1.22),
 "zaba":      dict(vzor="deda", tempo=4.0, pasek=1.08),
 "permonik":  dict(vzor="deda", tempo=4.0, pasek=1.12),
 "snehulak":  dict(vzor="hlubas", tempo=3.9, pasek=1.18),
 "jezek":     dict(vzor="skret", tempo=4.0, pasek=1.06),
 "anicka":    dict(vzor="anicka", tempo=4.0),      # prostřední, zasněná
 "kubik":     dict(vzor="kluk", tempo=4.0),        # nejmenší, důrazný a vážný
 "lucinka":   dict(vzor="lucinka", tempo=4.2),     # nejstarší, klidná a sebejistá
 "rak":       dict(vzor="kluk", tempo=4.2, pasek=1.25),
 "medved":    dict(vzor="hlubas", tempo=3.6, pasek=.94),
 "kral_led":  dict(vzor="deda", tempo=3.5, pasek=1.0),
}
NALADY = [   # (kdo, vzor id, změny proti základnímu hlasu)
 ("vypravec", r"s53_9|s53_10|zaver_\d+", dict(tempo=3.7)),
 ("vypravec", r"s53_\d+", dict(tempo=3.5, pasek=.90)),          # slovo KONEC
 ("vypravec", r"s11_[35][bc]?|s13_2|guma_v|cukr_3|lez_5|brcal_3|d1_vypr", dict(tempo=4.4)),
 ("vypravec", r"cukr_1|ruka_v", dict(tempo=3.4)),
 ("jiskra", r"balvan_1|lavina_1|guma_[12]", dict(tempo=4.8)),
 ("kankal", r"kankal_\d+|s5[123]_\d+", dict(tempo=4.0, pasek=1.2)),
]
VERZE = 3
# Kde má řeč jinou interpunkci než titulek, aby věta získala správnou melodii.
CASTI = {"cukr_1": "Cukr… káva… limonáda… čaj… rum… BUM!"}
# Písmena samotná a slova psaná verzálkami přečte model špatně, proto se pro řeč přepíší.
VYSLOVNOST = [(r"\bN\b", "en"), (r"\bE\b", "é"), (r"\bR\b", "er"), (r"\bA(?=\.)", "á"), (r"\b[A-ZÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ]{3,}\b", lambda m: m[0].capitalize())]
def vyslov(t):
    for a, b in VYSLOVNOST: t = re.sub(a, b, t)
    return t
def postava(kdo, i=""):
    P = {"pasek": 1.0, **POSTAVY.get(kdo, POSTAVY["vypravec"])}
    for k, vzor, z in NALADY:
        if k == kdo and re.fullmatch(vzor, i): return {**P, **z}
    return P
def _soubor(v):
    f = os.path.join(os.path.dirname(os.path.abspath(__file__)), f"hlasy/{v}.npy"); return hashlib.sha1(open(f, "rb").read()).hexdigest()[:8] if os.path.exists(f) else ""
def otisk(kdo, text, i=""): P = postava(kdo, i); return hashlib.sha1(json.dumps([VERZE, {k: v for k, v in P.items() if k != "pokusy"}, _soubor(P["vzor"]), text, CASTI.get(i, "")], sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:16]
