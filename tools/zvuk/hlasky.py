"""Krátké zvuky zvířat vystřižené z vlastních namluvených vět: kvákání žáby a pípnutí myšáka. Druhý svět je používá, když se zvířatům vrátí hlas."""
import json, librosa, numpy as np
from dsp import *
CO = {"kvak_1": ("zaba_3", .05, .50), "kvak_2": ("voda_4", .05, .54), "kvak_3": ("zaba_u23b", .05, .48), "pip_1": ("mysak_2", .05, .24), "pip_2": ("d1_mysak", .05, .29), "pip_3": ("skat_2", .05, .33)}
if __name__ == "__main__":
    import soundfile as sf
    f = f"{TMP}/efekty_meta.json"; E = json.load(open(f))
    for k, (v, a, d) in CO.items():
        x, _ = librosa.load(f"{AUDIO}/hlasy/{v}.ogg", sr=SR, offset=a, duration=d); n = int(.012*SR); x[:n//3] *= np.linspace(0, 1, n//3); x[-n:] *= np.linspace(1, 0, n); x = x/np.abs(x).max()*.75
        sf.write(f"{AUDIO}/efekty/{k}.ogg", x, SR, format="OGG", subtype="VORBIS"); E[k] = {"soubor": f"efekty/{k}.ogg", "delka": round(len(x)/SR, 2), "zdroje": []}; print(k, round(len(x)/SR, 2))
    json.dump(E, open(f, "w"))
