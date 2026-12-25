"""Hlasy postav. Základem jsou otisky dvou syntetických českých hlasů Piper (jirka CC0, kasandra CC BY 4.0) v hlasy/*.npy.
Postavu tvoří: základ, řízení modelu ZONOS3-Mini (věk, výška, barva, živost), tempo řeči (bajty textu za sekundu) a „zrychlení pásku“,
které posune výšku i formanty najednou (malý mluvčí > 1, velký < 1) a nepřidává žádné zkreslení.
NALADY upraví hlas jen u některých vět (podle id), barva hlasu zůstává stejná."""
import hashlib, json, re
G, V, P, R, Z, C = "identity.gender", "identity.age", "pitch.pitch", "pitch.pitch_range", "expressive.expressive", "room.clean"
H, D, S, O, A, X = "texture.husky", "texture.deep", "texture.soft", "texture.raspy", "texture.authoritative", "texture.shrill"
POSTAVY = {
 "vypravec":  dict(zaklad="jirka", pasek=1.0, tempo=11.7, rizeni={Z: 4, R: 1.5, S: 1.5, C: 2, V: .5}, pokusy=2),
 "jiskra":    dict(zaklad="kasandra", pasek=1.15, tempo=13.0, rizeni={Z: 3, "emotions.happy": 1.5, S: 1, C: 2}),
 "sova":      dict(zaklad="kasandra", pasek=.97, tempo=None, rizeni={V: 2.5, P: -1.5, H: 1.5, "delivery.tempo": -.7, Z: 4, C: 2}),
 "vodnik":    dict(zaklad="jirka", pasek=.95, tempo=12.3, rizeni={G: -1, V: 1, D: 3, H: 2, Z: 4, C: 2}, bubliny=True),
 "drak":      dict(zaklad="jirka", pasek=.86, tempo=13.5, rizeni={G: -1, D: 1.5, Z: 5, R: 1, C: 2}),
 "kankal":    dict(zaklad="jirka", pasek=1.28, tempo=13.2, rizeni={O: 1, X: 1, Z: 6, R: 1.5, "mood.arousal": 1, "emotions.happy": 1, C: 2}),
 "jezibaba":  dict(zaklad="kasandra", pasek=1.0, tempo=12.3, rizeni={V: 2.8, O: 4, X: 2, Z: 5, C: 2}),
 "kral":      dict(zaklad="jirka", pasek=.97, tempo=None, rizeni={V: 1.7, A: 3, D: 1.5, Z: 4, C: 2}),
 "princezna": dict(zaklad="kasandra", pasek=1.04, tempo=12.7, rizeni={V: -.8, S: 2, "emotions.cute": 1.5, Z: 3, C: 2}),
 "zajic":     dict(zaklad="jirka", pasek=1.42, tempo=11.1, rizeni={Z: 5, R: 1, C: 2}),
 "pernicek":  dict(zaklad="kasandra", pasek=1.26, tempo=12.0, rizeni={Z: 3, C: 2}),
 "mysak":     dict(zaklad="jirka", pasek=1.5, tempo=11.1, rizeni={Z: 4, R: 1, S: 1, C: 2}),
 "zaba":      dict(zaklad="jirka", pasek=1.1, tempo=12.3, rizeni={H: 2.5, D: 1.5, Z: 5, C: 2}),
 "permonik":  dict(zaklad="jirka", pasek=1.14, tempo=12.3, rizeni={V: 2, O: 1.5, A: 1, Z: 5, C: 2}),
 "snehulak":  dict(zaklad="jirka", pasek=.92, tempo=13.5, rizeni={S: 2, D: 1, "emotions.happy": 1.5, Z: 4, R: 1, C: 2}),
 "jezek":     dict(zaklad="jirka", pasek=1.24, tempo=11.7, rizeni={H: 1.5, V: 1, Z: 4, C: 2}),
 "anicka":    dict(zaklad="kasandra", pasek=1.17, tempo=12.2, rizeni={S: 2, Z: 3, R: 1, "emotions.serene": 1.5, C: 2}),   # prostřední, zasněná
 "kubik":     dict(zaklad={"jirka": .65, "kasandra": .35}, pasek=1.40, tempo=10.8, rizeni={Z: 5, R: 1, A: 1.5, C: 2}),   # nejmenší, důrazný a vážný
 "lucinka":   dict(zaklad={"kasandra": .75, "jirka": .25}, pasek=1.10, tempo=13.0, rizeni={Z: 4, A: 1, S: .5, C: 2}),   # nejstarší, klidná a sebejistá
 "rak":       dict(zaklad="jirka", pasek=1.62, tempo=11.0, rizeni={Z: 5, R: 1, "mood.arousal": 1, C: 2}),
 "medved":    dict(zaklad="jirka", pasek=.80, tempo=12.8, rizeni={D: 2, S: 1.5, "emotions.content": 2, Z: 4, C: 2}),
 "kral_led":  dict(zaklad="jirka", pasek=.94, tempo=10.8, rizeni={V: 1, D: 1, "emotions.sad": 2, "delivery.whisper": .5, Z: 3, C: 2}),
}
MAJESTAT = dict(pasek=.89, tempo=11.5, rizeni={S: 0, D: 2.5, A: 2.5})
NALADY = [   # (kdo, vzor id, změny proti základnímu hlasu)
 ("vypravec", r"s53_10|zaver_\d+", dict(tempo=11.0, rizeni={S: 2.5, Z: 5, "emotions.adoring": 1.5, "emotions.relieved": 1})),
 ("vypravec", r"s53_9", dict(pasek=.92, tempo=11.0, rizeni={S: 0, D: 2, P: -.8, "emotions.confused": 1})),
 ("vypravec", r"s53_\d+", MAJESTAT),
 ("vypravec", r"s11_3|skvarek_5|sk12_3", dict(tempo=12.7, rizeni={S: 0, Z: 5, P: -.8, "emotions.surprised": 1})),
 ("vypravec", r"s11_5[bc]?|s13_2|guma_v|cukr_3|lez_5|brcal_3|ramp_3|d1_vypr", dict(tempo=13.2, rizeni={S: 0, Z: 5, P: -.7, A: 1, "emotions.angry": .8, "mood.arousal": .3})),
 ("vypravec", r"ruka_v", dict(tempo=10.8, rizeni={S: 1, D: 1, "delivery.whisper": .4, "emotions.interested": 1})),
 ("jiskra", r"balvan_1|lavina_1|guma_[12]", dict(tempo=13.8, rizeni={S: 0, Z: 5, "emotions.happy": 0, "mood.arousal": .8})),
 ("kankal", r"kankal_\d+|s53_1|s52_1", dict(tempo=11.8, rizeni={O: .5, X: 0, S: 1.5, "mood.arousal": 0, "emotions.happy": 0, "emotions.relieved": 1, Z: 5})),
 ("kankal", r"s51_2", dict(tempo=12.2, rizeni={"delivery.whisper": 1.2, X: 0, "emotions.happy": 0})),
]
VERZE = 1
KRATCE = dict(tempo=9.5, rizeni={"mood.arousal": .5})   # samotná krátká slova potřebují víc času
# Věty složené z částí: (text, změny hlasu, zesílení v dB, pauza po části v s). Vypravěč odříkává líně, „bum!“ přijde ostře.
CASTI = {"cukr_1": [("Cukr, káva, limonáda,", dict(tempo=8.6, rizeni={S: 1, R: 2.5}), -2, .10), ("čaj, rum…", dict(tempo=8.0, rizeni={S: 1, R: 2}), -1, .28), ("Bum!", dict(tempo=None, rizeni={S: 0, Z: 5, "delivery.loud": 1}), 3, 0)],
 "s11_2": [("Dneska ne!", KRATCE, 0, .12), ("Šmik!", KRATCE, 1, 0)], "sk12_2": [("Nuda!", KRATCE, 0, .15), ("Škrt!", KRATCE, 1, 0)], "sk21_2": [("Škrt!", KRATCE, 1, .2), ("A vtom začaly pršet žáby!", {"rizeni": {}}, 0, 0)],
 "sk42_2": [("Škrt!", KRATCE, 1, .2), ("A přiletěla vánice!", {"rizeni": {}}, 0, 0)], "skvarek_1": [("Nekoušu! Já se bojím!", dict(tempo=12.5, rizeni={}), 0, .2), ("Za pusu mi tahají shora.", dict(tempo=12, rizeni={}), 0, .2), ("Já to nejsem!", dict(tempo=12, rizeni={}), 0, 0)],
 "guma_2": [("Větev!", dict(tempo=10.5, rizeni={}), 0, .12), ("Dřepni si!", dict(tempo=10.5, rizeni={}), 0, 0)]}
# Písmena samotná a slova psaná verzálkami přečte model špatně, proto se pro řeč přepíší.
VYSLOVNOST = [(r"\bN\b", "en"), (r"\bE\b", "é"), (r"\bR\b", "er"), (r"\bA(?=\.)", "á"), (r"\b[A-ZÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ]{3,}\b", lambda m: m[0].capitalize())]
def vyslov(t):
    for a, b in VYSLOVNOST: t = re.sub(a, b, t)
    return t
def uprav_hlas(P, z): return {**P, **z, "rizeni": {a: b for a, b in {**P["rizeni"], **z["rizeni"]}.items() if b}}
def postava(kdo, i=""):
    P = POSTAVY.get(kdo, POSTAVY["vypravec"])
    for k, vzor, z in NALADY:
        if k == kdo and re.fullmatch(vzor, i): return uprav_hlas(P, z)
    return P
def otisk(kdo, text, i=""): return hashlib.sha1(json.dumps([VERZE, postava(kdo, i), text] + ([CASTI[i]] if i in CASTI else []), sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:16]
