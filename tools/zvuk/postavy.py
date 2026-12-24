"""Hlasy postav. Základem jsou otisky dvou syntetických českých hlasů Piper (jirka CC0, kasandra CC BY 4.0) v hlasy/*.npy.
Postavu tvoří: základ, řízení modelu ZONOS3-Mini (věk, výška, barva, živost), tempo řeči (bajty textu za sekundu) a „zrychlení pásku“,
které posune výšku i formanty najednou (malý mluvčí > 1, velký < 1) a nepřidává žádné zkreslení."""
import hashlib, json
G, V, P, R, Z, C = "identity.gender", "identity.age", "pitch.pitch", "pitch.pitch_range", "expressive.expressive", "room.clean"
H, D, S, O, A, X = "texture.husky", "texture.deep", "texture.soft", "texture.raspy", "texture.authoritative", "texture.shrill"
POSTAVY = {
 "vypravec":  dict(zaklad="jirka", pasek=1.0, tempo=11.7, rizeni={Z: 4, R: 1.5, S: 1.5, C: 2, V: .5}, pokusy=2),
 "jiskra":    dict(zaklad="kasandra", pasek=1.15, tempo=13.0, rizeni={Z: 3, "emotions.happy": 1.5, S: 1, C: 2}),
 "sova":      dict(zaklad="kasandra", pasek=.97, tempo=None, rizeni={V: 2.5, P: -1.5, H: 1.5, "delivery.tempo": -.7, Z: 4, C: 2}),
 "vodnik":    dict(zaklad="jirka", pasek=.95, tempo=12.3, rizeni={G: -1, V: 1, D: 3, H: 2, Z: 4, C: 2}, bubliny=True),
 "drak":      dict(zaklad="jirka", pasek=.86, tempo=13.5, rizeni={G: -1, D: 1.5, Z: 5, R: 1, C: 2}),
 "kankal":    dict(zaklad="jirka", pasek=1.25, tempo=11.7, rizeni={O: 2, H: 1, Z: 6, R: 1, V: 1, C: 2}),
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
}
DALSI = {"matysek": "zajic", "anicka": "jiskra"}   # zástupci pro postavy bez vlastního hlasu
VERZE = 1
def postava(kdo): return POSTAVY.get(kdo) or POSTAVY.get(DALSI.get(kdo, ""), POSTAVY["vypravec"])
def otisk(kdo, text): return hashlib.sha1(json.dumps([VERZE, postava(kdo), text], sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:16]
