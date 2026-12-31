"""Má postava všude stejný hlas? Vypíše u každé věty výšku (Hz) a vzdálenost barvy hlasu od průměru postavy (do 20 je v pořádku).
jeden_hlas.py zajic medved …"""
import os, sys, json, warnings
import numpy as np, librosa
warnings.filterwarnings("ignore"); A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/audio"); H = json.load(open(f"{A}/hlasy.json"))
for k in sys.argv[1:]:
    r = []
    for i in [i for i in H if H[i]["kdo"] == k]:
        y, _ = librosa.load(f"{A}/hlasy/{i}.ogg", sr=16000); f = librosa.pyin(y, fmin=60, fmax=500, sr=16000, frame_length=1024, hop_length=512)[0]; r.append((i, np.nanmedian(f), librosa.feature.mfcc(y=y, sr=16000, n_mfcc=20)[1:].mean(1), len(y)/16000))
    c = np.mean([q[2] for q in r], 0); print(k); [print("   %-16s %4.0f Hz, barva %2.0f, %.1f s" % (i, f, np.linalg.norm(b - c), t)) for i, f, b, t in r]
