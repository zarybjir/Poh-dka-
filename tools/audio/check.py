"""Kontrola: špička, hlasitost, ticho, ořez, spoj smyčky (skok a spektrální shoda). check.py [adresář]"""
import glob, json, sys
from dsp import *
def seam(x):
    m = x if x.ndim == 1 else x.mean(1); d = np.abs(np.diff(m)); j = abs(m[0]-m[-1]); jump = j/(np.percentile(d, 99.5)+1e-9)
    n = min(len(m)//4, SR//2); W = np.hanning(2048)
    def sp(a): f = S.stft(a, SR, nperseg=2048)[2]; return 10*np.log10(np.mean(np.abs(f)**2, 1)[3:700:1]+1e-12)
    a, b = sp(m[:n]), sp(m[-n:]); k = np.ones(9)/9; sd = np.abs(np.convolve(a-b, k, "valid"))
    # skok obálky přes spoj proti běžnému kolísání uvnitř
    y = np.concatenate([m[-n:], m[:n]]); w = int(.02*SR)
    e = 20*np.log10(np.sqrt(np.mean(y[:len(y)//w*w].reshape(-1, w)**2, 1))+1e-6); return jump, sd.mean(), abs(e[len(e)//2-3:len(e)//2].mean()-e[len(e)//2:len(e)//2+3].mean())
if __name__ == "__main__":
    M = json.load(open(f"{TMP}/sfx_meta.json")); 
    for p in sorted(glob.glob(f"{ROOT}/{sys.argv[1] if len(sys.argv) > 1 else 'sfx'}/*")):
        if p.endswith((".import", ".json")): continue
        k = os.path.basename(p).rsplit(".", 1)[0]; x, sr = sf.read(p); assert sr == SR, p
        lp = M.get(k, {}).get("loop"); a = np.abs(x); mono = x if x.ndim == 1 else x.mean(1)
        w = SR//50; e = np.sqrt(np.mean(mono[:len(mono)//w*w].reshape(-1, w)**2, 1)); lead = np.argmax(e > e.max()*.05)/50
        clip = int(np.sum(a >= .9999)); s = f"{k:24} {len(x)/SR:6.2f}s ch{x.ndim} pk {20*np.log10(a.max()):6.1f} LUFS {lufs(x):6.1f} clip {clip} start {lead:.2f} DC {mono.mean():+.4f} sil {np.mean(e < 1e-4):.2f}"
        if lp: j, sd, en = seam(x); s += f" | spoj skok {j:.2f} spektrum {sd:.1f} dB obálka {en:.1f} dB" + ("  <<<" if j > 1 or sd > 3 or en > 3 else "")
        print(s)
