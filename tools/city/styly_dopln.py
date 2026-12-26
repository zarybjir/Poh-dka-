"""Doplni styly fasad pro hru: prumerna barva zdi, podil skla, odrazivost. Zapise game/textures/city/styly.json."""
import json, os, numpy as np
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'textures', 'city') + '/'
st = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'styly.json'))); F = {}
if os.path.exists(R + 'fasady.json'): F = {l['id']: l for l in json.load(open(R + 'fasady.json'))['layers']}
lin = lambda s: np.where(s < .04045, s / 12.92, ((s + .055) / 1.055) ** 2.4)
# odrazivost skla, podil pokoveni (barevny odraz), poli na mistnost
G = {0: (.34, .55, 3), 1: (.16, .6, 3), 2: (.20, .3, 3), 3: (.24, .7, 3), 4: (.14, .2, 1), 19: (.42, .9, 3), 20: (.40, .4, 3), 21: (.26, .6, 1), 12: (.12, .1, 1), 18: (.16, .4, 1), 25: (.12, .1, 2)}
for s in st:
    i = s['id']; s['depth'] = F.get(i, {}).get('depth', .15); s['wall'] = [.35, .33, .3]; s['glass'] = .4; s['refl'], s['coat'], s['per'] = G.get(i, (.07, .1, 1)); f = R + f'fas_{i:02d}_a.webp'
    if os.path.exists(f):
        a = np.asarray(Image.open(f).convert('RGBA')).astype(float) / 255; m = a[..., 3] < .3; s['glass'] = round(float(a[..., 3].mean()), 3)
        if m.mean() > .03: s['wall'] = [round(float(v), 4) for v in lin(a[m][:, :3]).mean(0)]
rm = []
for i in range(7):
    f = R + f'strecha_{i}_a.webp'; rm.append(round(float(lin(np.asarray(Image.open(f).convert('RGB')).astype(float) / 255).mean()), 4) if os.path.exists(f) else .2)
st[0]['roof_mean'] = rm; json.dump(st, open(R + 'styly.json', 'w')); print(len(st), rm)
