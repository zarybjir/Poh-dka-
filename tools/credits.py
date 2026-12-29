"""Sestaví CREDITS.md a game/credits.txt z údajů u zvuků, modelů, textur a krajiny."""
import json, os, glob
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = R + '/game/'
def j(p): return json.load(open(G + p)) if os.path.exists(G + p) else {}
L = []
def sec(t): L.append(('h', t))
def it(t):
    if ('i', t) not in L: L.append(('i', t))
sec('Krajina')
for m in sorted(glob.glob(G + 'regions/*/meta.json')):
    for s in json.load(open(m)).get('sources', []): it(s)
it('Rock relief textures (game/textures/relief_*.png) and cliff detail in all Alpine and Norwegian areas (tools/terrain/rock_tiles.npy): derived from swissALTI3D 0.5 m, © swisstopo (Open Government Data).')
it('Soubory game/regions/*/buildings.bin a kanál cest v masks.png jsou odvozené z dat OpenStreetMap a Overture Maps a šíří se pod licencí ODbL 1.0, https://opendatacommons.org/licenses/odbl/1-0/')
sec('Letadla a protivníci')
for d in ('aircraft', 'enemies'):
    a = j(f'models/{d}/index.json'); a = a.get('models', list(a.values())) if isinstance(a, dict) else a
    for e in a:
        if e.get('url') or e.get('author'): it(f'"{e.get("title") or e.get("name")}" – {e.get("author", "")}, {e.get("license", "")}, {e.get("url") or e.get("source") or ""} (upraveno)')
sec('Prostředí a textury')
for l in open(R + '/tools/env/credits.txt').read().splitlines() if os.path.exists(R + '/tools/env/credits.txt') else []:
    if l.strip(): it(l.strip().lstrip('- '))
sec('Města')
for z in json.load(open(R + '/tools/city/zdroje_stavby.json')): it(f'"{z["nazev"]}" – {z["autor"]}, {z["licence"]}, {z["url"]} ({z["asset"]}; {z["upravy"]})')
fa = {}
for z in json.load(open(R + '/tools/city/zdroje_fasady.json')): fa.setdefault((z['author'], z['licence']), []).append(z['id'])
for (a, l), v in fa.items(): it(f'Podklady fasád a střech: {a}, {l}: ' + ', '.join(sorted(set(v))))
it('Soubory game/regions/newyork a game/regions/dubaj (budovy.zst, budovy_tab.zst, cesty.zst, svetla.zst, mesto_vyska.zst, palmy.zst a masky) jsou odvozené z dat OpenStreetMap a Overture Maps a šíří se pod licencí ODbL 1.0, https://opendatacommons.org/licenses/odbl/1-0/')
sec('Hudba a zvuky')
for c in j('audio/index.json').get('_credits', []): it(c)
sec('Rybaření')
it('"First Person arms" – bumstrum (DJMaesen), CC-BY 4.0, https://sketchfab.com/3d-models/e3c42c05b22944e5839deb8e003f0987 (rybareni/ruce, rybareni/ruce_ryba; vlastní póza, rukávy zkrácené, textury přebarvené a doplněné)')
for e in j('models/ryby/index.json') or []: it(f'Ryba {e["name"]} ({e["id"]}): podle "{e["title"]}" – {e["author"]}, {e["license"]}, {e["url"]} ({e["changes"].rstrip(".")})')
sec('Program')
it('Godot Engine 4.7, © Juan Linietsky, Ariel Manzur a přispěvatelé, licence MIT, https://godotengine.org/license')
it('Písmo Barlow Condensed, © The Barlow Project Authors, licence SIL OFL 1.1, https://github.com/jpt/barlow')
md, tx = ['# Zdroje a licence', '', 'Převzaté soubory a data použité ve hře Nad hřebeny. Soubor vytváří `tools/credits.py`.'], []
for k, t in L:
    if k == 'h': md += ['', '## ' + t, '']; tx += ['', '# ' + t]
    else: md.append('- ' + t); tx.append(t)
open(R + '/CREDITS.md', 'w').write('\n'.join(md) + '\n'); open(G + 'credits.txt', 'w').write('\n'.join(tx).strip() + '\n'); print(len(L), 'záznamů')
