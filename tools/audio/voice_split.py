"""Rozdělí dávky TTS na hlášky: dynamické programování nad pauzami + délkou textu."""
import json, os, re, subprocess, sys
import numpy as np, soundfile as sf
from voice_gen import batches
TMP = os.environ.get("AUDIO_TMP", "/tmp/claude-0/s/607502375828/scratchpad/audio")
def speech(x, sr, thr=-42, mingap=0.25):
    n = int(sr * .01); e = np.sqrt(np.mean(x[:len(x)//n*n].reshape(-1, n)**2, 1) + 1e-12)
    on = 20*np.log10(e / np.percentile(e, 97)) > thr + 12
    idx = np.flatnonzero(on); s = []; st = pv = idx[0]
    for i in idx[1:]:
        if (i - pv) * .01 > mingap: s.append((st*.01, (pv+1)*.01)); st = i
        pv = i
    s.append((st*.01, (pv+1)*.01)); return [a for a in s if a[1]-a[0] > .06]
def align(seg, items):
    """seg = úseky řeči; items = délky textů. Úsek 0..p se smí zahodit jako předčítaný pokyn."""
    N, M = len(seg), len(items); L = np.array(items, float); best = None
    for p in range(0, max(1, N - M + 1)):
        S = seg[p:]; n = len(S)
        rate = sum(b-a for a, b in S) / L.sum()
        if not .035 < rate < .14: continue
        C = np.full((M+1, n+1), 1e9); B = np.zeros((M+1, n+1), int); C[0, 0] = 0
        for m in range(1, M+1):
            for j in range(m, n+1):
                for i in range(max(m-1, j-6), j):
                    if C[m-1, i] > 1e8: continue
                    dur = sum(b-a for a, b in S[i:j]); c = (np.log(dur / (rate * L[m-1])) / .25)**2
                    inner = [S[k+1][0]-S[k][1] for k in range(i, j-1)]
                    c += sum((g/.45)**2 for g in inner)
                    if j < n: c += 1.5 * max(0, 1.2 - (S[j][0]-S[j-1][1]))**2 * 4
                    if C[m-1, i] + c < C[m, j]: C[m, j] = C[m-1, i] + c; B[m, j] = i
        if C[M, n] < 1e8:
            cost = C[M, n] / M + abs(np.log(rate/.068))*3 + .02*p
            if best is None or cost < best[0]:
                cuts = []; j = n
                for m in range(M, 0, -1): i = B[m, j]; cuts.append((S[i][0], S[j-1][1])); j = i
                best = (cost, p, cuts[::-1], C[M, n]/M)
    return best
if __name__ == "__main__":
    out = {}
    for b, it in batches().items():
        x, sr = sf.read(f"{TMP}/gem/vo_{b}.wav"); seg = speech(x, sr)
        r = align(seg, [len(re.sub(r"[^\w]", "", t)) for *_, t in it])
        print(f"== {b} cost {r[0]:.2f} zahozeno {r[1]} úseků z {len(seg)}")
        for (k, _, t), (a, e) in zip(it, r[2]):
            out[k] = (b, a, e); print(f"  {k:24} {a:6.2f}-{e:6.2f} {(e-a)/len(t)*1000:4.0f} ms/zn  {t}")
    json.dump(out, open(f"{TMP}/gem/cuts.json", "w"))
