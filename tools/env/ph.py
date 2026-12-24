"""Poly Haven / ambientCG download helper (cached)."""
import json, os, urllib.request, sys
S = os.environ.get('ENV_SCRATCH', '/tmp/claude-0/s/607502375828/scratchpad/env')
RAW = S + '/raw'
UA = {'User-Agent': 'asset-fetch-script/1.0'}
def get(url, dst):
    if os.path.exists(dst) and os.path.getsize(dst) > 0: return dst
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    for k in range(4):
        try:
            d = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=180).read()
            open(dst + '.tmp', 'wb').write(d); os.replace(dst + '.tmp', dst); return dst
        except Exception as e: err = e
    raise err
def files(a):
    return json.load(open(get(f'https://api.polyhaven.com/files/{a}', f'{RAW}/meta/{a}.json')))
def tex(a, maps=('Diffuse', 'nor_gl', 'Rough', 'AO', 'Displacement'), res='2k', fmt=('jpg','png')):
    f = files(a); out = {}
    for m in maps:
        k = next((x for x in f if x.lower() == m.lower()), None)
        if not k: continue
        r = f[k].get(res) or f[k][sorted(f[k])[0]]
        ff = 'png' if (m == 'Displacement' and 'png' in r) else next((x for x in fmt if x in r), None)
        if not ff: continue
        u = r[ff]['url']; out[m] = get(u, f'{RAW}/tex/{a}/{os.path.basename(u)}')
    return out
def model(a, res='1k'):
    g = files(a)['gltf']; g = (g.get(res) or g[sorted(g)[0]])['gltf']
    d = f'{RAW}/model/{a}_{res}'; p = get(g['url'], f'{d}/{os.path.basename(g["url"])}')
    for k, v in g.get('include', {}).items():
        assert '..' not in k; get(v['url'], f'{d}/{k}')
    return p
def blend(a, res='2k'):
    g = files(a)['blend']; g = (g.get(res) or g[sorted(g)[0]])['blend']
    d = f'{RAW}/blend/{a}_{res}'; p = get(g['url'], f'{d}/{os.path.basename(g["url"])}')
    for k, v in g.get('include', {}).items():
        assert '..' not in k; get(v['url'], f'{d}/{k}')
    return p
