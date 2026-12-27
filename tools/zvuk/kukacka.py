"""Zakukání dřevěné kukačky (dva tóny s dechem) a tikání hodin. Vlastní syntéza, bez cizích nahrávek."""
import json, os, subprocess, tempfile, wave
import numpy as np
SR = 44100; A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/audio"); rng = np.random.default_rng(7)
def ton(f, T):
    t = np.arange(int(T*SR))/SR; o = np.minimum(1, t/.018)*np.clip((T - t)/.09, 0, 1)*np.exp(-t*2.2); vib = 1 + .004*np.sin(2*np.pi*5.5*t)
    s = np.sin(2*np.pi*f*t*vib) + .16*np.sin(4*np.pi*f*t) + .07*np.sin(6*np.pi*f*t); sum_ = rng.normal(0, 1, len(t)); k = np.exp(-np.arange(400)/60); sum_ = np.convolve(sum_, k/k.sum(), "same")
    return (s + .5*sum_*np.exp(-t*14))*o
def uloz(jm, x):
    x = x/np.abs(x).max()*.5; f = tempfile.mktemp(".wav")
    with wave.open(f, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f, "-c:a", "libvorbis", "-q:a", "4", f"{A}/efekty/{jm}.ogg"], check=True); os.remove(f)
    J = f"{A}/index.json"; d = json.load(open(J)); d["efekty"][jm] = {"varianty": [f"efekty/{jm}.ogg"], "smycka": False, "db": 0}; json.dump(d, open(J, "w"), ensure_ascii=False, indent=1)
x = np.zeros(int(.85*SR)); a = ton(698.5, .24); b = ton(554.4, .42); x[:len(a)] += a; x[int(.27*SR):int(.27*SR) + len(b)] += b
for d, g in ((.061, .22), (.113, .14), (.187, .08)): k = int(d*SR); x[k:] += g*x[:-k]
uloz("kukacka", x)
t = np.arange(int(.09*SR))/SR; uloz("tik", (np.sin(2*np.pi*1900*t)*np.exp(-t*160) + .6*np.sin(2*np.pi*620*t)*np.exp(-t*70)))
