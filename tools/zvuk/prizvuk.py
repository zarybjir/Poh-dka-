"""Pozná přízvuk: jak moc zní věty rozpoznávači česky. Věta delší než 2 s s jistotou češtiny pod 0.6 má slyšitelný cizí přízvuk (nejčastěji slovenský).
prizvuk.py postava|věta …   bez argumentů projde všechny věty (desítky minut)"""
import os, sys, json
import numpy as np, librosa
from faster_whisper import WhisperModel
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/audio"); H = json.load(open(f"{A}/hlasy.json"))
m = WhisperModel(os.path.join(os.environ.get("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")), "tts/whisper"), device="cpu", compute_type="int8", cpu_threads=int(os.environ.get("VLAKEN", "2")))
for i in [i for i in H if len(sys.argv) < 2 or i in sys.argv or H[i]["kdo"] in sys.argv]:
    y, _ = librosa.load(f"{A}/hlasy/{i}.ogg", sr=16000); L = dict(m.detect_language(np.pad(y, (0, 4000)))[2]); a = max(L, key=L.get); T = len(y)/16000
    print("!!" if L["cs"] < .6 and T > 2 else "  ", H[i]["kdo"], i, "%.1f s, cs %.2f, nejblíž %s %.2f" % (T, L["cs"], a, L[a]), "|", H[i]["text"][:60], flush=True)
