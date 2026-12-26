"""Mesta: palmy v Dubaji podel ulic a v zahradach -> `palmy.zst` (4 x uint16: x y z natoceni) a rejstrik dlazdic v `palmy.json`."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'terrain'))
import cv2, zstandard, pickle
from common import *
TILE, NT, SPAN, PAD = 768.0, 32, 1536.0, 384.0; rid = 'dubaj'
r = Region(rid); rg = np.random.default_rng(8); P = pickle.load(open(r.work + '/cesty.pkl', 'rb'))['pts']; P = P[P[:, 3] <= 1]
raw = np.load(r.work + '/h_near.npy'); top = np.frombuffer(zstandard.ZstdDecompressor().decompress(open(r.out + '/mesto_vyska.zst', 'rb').read()), '<u2').reshape(NEAR_N, NEAR_N) / 65535. * 1000 - 20; ma = cv2.imread(r.out + '/masks.png', -1); sd = r.load('water_sdf')
a = P[:, 4] / 65535 * 2 * np.pi if P[:, 4].max() > 7 else P[:, 4]; al = np.c_[-np.sin(a), np.cos(a)]; k = rg.random(len(P)) < .62; Q = [P[k][:, [0, 2]] + al[k] * o for o in (8., 17.)]
j, i = np.nonzero(ma[..., 2] > 60); m = rg.random(len(j)) < min(60000 / max(len(j), 1), 1); Q.append((np.c_[i[m], j[m]] + rg.random((m.sum(), 2))) * 6 - 12288)
Q = np.concatenate(Q); Q = Q[(np.abs(Q) < 12200).all(1)]; u = ((Q + 12288) / 6).astype(int); g = raw[u[:, 1], u[:, 0]]; ok = (top[u[:, 1], u[:, 0]] < g + 2.5) & (sd[u[:, 1], u[:, 0]] < -4); Q, g = Q[ok], g[ok]
t = ((Q[:, 1] + 12288) // TILE).astype(int) * NT + ((Q[:, 0] + 12288) // TILE).astype(int); o = np.argsort(t, kind='stable'); Q, g, t = Q[o], g[o], t[o]; ox, oz = t % NT * TILE - 12288 - PAD, t // NT * TILE - 12288 - PAD
S = np.stack([(Q[:, 0] - ox) / SPAN * 65535, (g + 20) / 1000 * 65535, (Q[:, 1] - oz) / SPAN * 65535, rg.random(len(Q)) * 65535], 1).round().clip(0, 65535).astype('<u2')
open(r.out + '/palmy.zst', 'wb').write(zstandard.ZstdCompressor(level=19).compress(S.tobytes())); json.dump(dict(pocet=len(S), dlazdice=[[int(q), int(np.searchsorted(t, q)), int((t == q).sum())] for q in np.unique(t)]), open(r.out + '/palmy.json', 'w'), separators=(',', ':')); print('palem', len(S))
