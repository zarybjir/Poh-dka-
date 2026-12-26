"""Ruch velkomesta z vysky: hluk dopravy, vzdalene klaksony a siréna. Vse spocitane, bez cizich nahravek -> audio/sfx/mesto.ogg (smycka)."""
import numpy as np, subprocess, os
R, T = 44100, 48; n = R * T; rg = np.random.default_rng(4); t = np.arange(n) / R; f = np.fft.rfftfreq(n, 1 / R)
def sum_(a): return np.fft.irfft(a * (rg.normal(size=len(f)) + 1j * rg.normal(size=len(f))), n)
nor = lambda x: x / np.abs(x).std()
env = lambda k, d: 1 + d * sum(np.sin(2 * np.pi * q * t / T + rg.random() * 7) / 3 for q in k)
def kanal():
    rum = nor(sum_(1 / (1 + (f / 90) ** 1.9) * (f > 28))) * env((2, 5, 9), .3); sw = nor(sum_((f > 250) * np.exp(-np.abs(np.log(np.maximum(f, 1) / 700)) * 1.5))) * env((3, 7, 13, 17), .6); return rum * .11 + sw * .035
L, P = kanal(), kanal()
def pridej(s, at, pan, g):
    i = (int(at * R) + np.arange(len(s))) % n; F = np.fft.rfft(np.r_[s, np.zeros(R // 2)]); fr = np.fft.rfftfreq(len(s) + R // 2, 1 / R); s = np.fft.irfft(F / (1 + (fr / 900) ** 2))[:len(s)]
    for q, a in ((L, 1 - pan), (P, pan)): np.add.at(q, i, s * g * a)
for k in range(9):       # klaksony v dalce, s ozvenou ulic
    d = rg.uniform(.18, .7); u = np.arange(int((d + 1.2) * R)) / R; a = rg.choice([370, 415, 440, 494]); o = sum(np.sign(np.sin(2 * np.pi * a * m * u)) * .5 + np.sin(2 * np.pi * a * m * u) for m in (1, 1.26)); e = np.where(u < d, np.minimum(u / .02, 1), np.exp(-(u - d) * 4.5) * .35)
    pridej(o * e, rg.uniform(0, T), rg.random(), rg.uniform(.004, .013))
u = np.arange(13 * R) / R; fr = 760 + 330 * np.sin(2 * np.pi * u / 3.7 - 1.5); pridej(np.sin(2 * np.pi * np.cumsum(fr) / R) * np.sin(np.pi * u / 13) ** 1.5, 21, .3, .012)
x = np.stack([L, P], 1); x = np.tanh(x / np.abs(x).max() * 1.1) * .6; out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'audio', 'sfx', 'mesto.ogg')
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', out], input=x.astype('<f4').tobytes(), check=True); print(os.path.getsize(out))
