"""Step 18: after relief.py the listed heights follow the delivered height.zst: meta_y.py <region>"""
import sys, json, os
from routes import load, samp
from common import OUT
rid = sys.argv[1]; m, h = load(rid)
for k in ('peaks', 'waterfalls', 'saddles', 'glaciers', 'valleys', 'places', 'bays'):
    for p in m[k]: p['y'] = round(float(samp(h, p['x'], p['z'])), 1)
for s in m['scenic']:
    g = round(float(samp(h, s['x'], s['z'])), 1); s['surface'] = g if s['surface'] <= s['ground'] + .05 else s['surface']; s['ground'] = g
json.dump(m, open(os.path.join(OUT, rid, 'meta.json'), 'w'), ensure_ascii=False, indent=1); print(rid, 'ok')
