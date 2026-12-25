"""Hlasy postav. styl = směs přednastavených hlasů modelu Supertonic 3 (M1 až M5 mužské, F1 až F5 ženské), pasek = posun výšky i barvy hlasu (nad 1 menší a mladší),
tempo = slabiky za sekundu bez pauz (klidné čtení pohádky má 4 až 4,8), nadech = násobek pauz mezi větami, stari = [síla chrapotu a třesu, násobek výšky] (starec.py). NALADY mění hodnoty u některých vět (podle id)."""
import hashlib, json, os, re
POSTAVY = {
 "vypravec":  dict(styl={"M1": 1}, tempo=4.4),
 "jiskra":    dict(styl={"F2": .6, "F4": .4}, tempo=4.7, pasek=1.12),
 "sova":      dict(styl={"F1": .5, "F3": .5}, tempo=4.1, pasek=.94),
 "vodnik":    dict(styl={"M5": .6, "M3": .4}, tempo=4.2, pasek=.96, bubliny=True),
 "drak":      dict(styl={"M2": 1}, tempo=4.4, pasek=.94),
 "kankal":    dict(styl={"M4": .7, "M1": .3}, tempo=4.7, pasek=1.18),
 "jezibaba":  dict(styl={"F5": .7, "F3": .3}, tempo=3.9, pasek=.95, stari=[1.1, 1.18]),      # chraplavá stará bába
 "kral":      dict(styl={"M5": 1}, tempo=4.2),
 "princezna": dict(styl={"F4": 1}, tempo=4.5, pasek=1.04),
 "zajic":     dict(styl={"M1": .5, "F2": .5}, tempo=4.8, pasek=1.16),
 "pernicek":  dict(styl={"M4": .5, "F2": .5}, tempo=4.6, pasek=1.16),
 "mysak":     dict(styl={"F2": 1}, tempo=4.7, pasek=1.22),
 "zaba":      dict(styl={"F5": .5, "M4": .5}, tempo=4.4, pasek=1.1),
 "permonik":  dict(styl={"M3": 1}, tempo=4.4, pasek=1.1),
 "snehulak":  dict(styl={"M4": 1}, tempo=4.3, pasek=1.04),
 "jezek":     dict(styl={"M2": .5, "M4": .5}, tempo=4.4, pasek=1.12),
 "anicka":    dict(styl={"F1": 1}, tempo=4.5, pasek=1.15),      # prostřední, zasněná
 "kubik":     dict(styl={"F2": .7, "M1": .3}, tempo=4.4, pasek=1.2),        # nejmenší, důrazný a vážný
 "lucinka":   dict(styl={"F4": 1}, tempo=4.6, pasek=1.1),     # nejstarší, klidná a sebejistá
 "rak":       dict(styl={"M4": .6, "F5": .4}, tempo=4.6, pasek=1.15),
 "medved":    dict(styl={"M2": .7, "M5": .3}, tempo=4.0, pasek=.90),
 "kral_led":  dict(styl={"M3": .7, "M5": .3}, tempo=4.0, pasek=.97),
}
NALADY = [   # (kdo, vzor id, změny proti základnímu hlasu)
 ("vypravec", r"s53_9|s53_10|zaver_\d+", dict(tempo=4.2)),
 ("vypravec", r"s53_\d+", dict(tempo=4.0, pasek=.93)),          # slovo KONEC
 ("vypravec", r"s11_[35][bc]?|s13_2|guma_v|cukr_3|lez_5|brcal_3|d1_vypr", dict(tempo=4.7)),
 ("vypravec", r"cukr_1|ruka_v", dict(tempo=4.0)),
 ("jiskra", r"balvan_1|lavina_1|guma_[12]", dict(tempo=5.0)),
 ("kankal", r"kankal_\d+|s5[123]_\d+", dict(tempo=4.3, pasek=1.12)),
]
VERZE = 4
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
def otisk(kdo, text, i=""): P = postava(kdo, i); return hashlib.sha1(json.dumps([VERZE, {k: v for k, v in P.items() if k != "pokusy"}, text, CASTI.get(i, "")], sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:16]
