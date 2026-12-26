"""Mesta, krok 5: meta.json (rozsah vysek, letiste, pojmenovana mista, zdroje)."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'terrain'))
from common import *
P = {'newyork': [('Empire State Building', -73.9857, 40.7484, 443), ('Chrysler Building', -73.9754, 40.7516, 319), ('One World Trade Center', -74.0132, 40.7130, 541), ('Socha Svobody', -74.0445, 40.6892, 93), ('Brooklynský most', -73.9969, 40.7061, 84), ('Manhattanský most', -73.9903, 40.7075, 102), ('Williamsburský most', -73.9722, 40.7134, 102), ('Most Queensboro', -73.9544, 40.7566, 107),
        ('432 Park Avenue', -73.9718, 40.7616, 426), ('Central Park Tower', -73.9810, 40.7663, 472), ('Flatiron Building', -73.9897, 40.7411, 87), ('Rockefeller Center', -73.9793, 40.7590, 260), ('One Vanderbilt', -73.9787, 40.7530, 427)],
     'dubaj': [('Burdž Chalífa', 55.2744, 25.1972, 828), ('Burdž al-Arab', 55.1853, 25.1412, 321), ('Emirates Towers', 55.2828, 25.2175, 355), ('Dubajský rám', 55.3003, 25.2355, 150), ('Cayan Tower', 55.1451, 25.0869, 306), ('Atlantis The Palm', 55.1172, 25.1304, 93), ('Muzeum budoucnosti', 55.2820, 25.2192, 77), ('Ain Dubaj', 55.1235, 25.0797, 250), ('Princess Tower', 55.1469, 25.0886, 413)]}
L = {'newyork': [('Times Square', -73.9855, 40.7580), ('Central Park', -73.9665, 40.7812), ('Wall Street', -74.0089, 40.7060), ('Brooklyn Heights', -73.9936, 40.6960), ('Long Island City', -73.9485, 40.7447), ('Harlem', -73.9465, 40.8116), ('Hoboken', -74.0324, 40.7440), ('Greenwich Village', -73.9996, 40.7336)],
     'dubaj': [('Dubai Marina', 55.1390, 25.0800), ('Palma Džumejra', 55.1380, 25.1120), ('Deira', 55.3230, 25.2710), ('Business Bay', 55.2660, 25.1850), ('Bur Dubaj', 55.2970, 25.2560), ('Souostroví Svět', 55.1660, 25.2230), ('Džumejra', 55.2360, 25.1970)]}
W = {'newyork': [('Řeka Hudson', -74.0150, 40.7600), ('East River', -73.9650, 40.7370), ('Newyorský záliv', -74.0350, 40.6700), ('Nádrž v Central Parku', -73.9625, 40.7855)], 'dubaj': [('Dubajský záliv', 55.3330, 25.2430), ('Perský záliv', 55.2000, 25.1900)]}
# letiste: stred drahy, smer, delka
A = {'newyork': ('LaGuardia', -73.8740, 40.7785, 45., 2130., 46.), 'dubaj': ('Skydive Dubaj', 55.1335, 25.0892, 45., 700., 30.)}
SRC = {'newyork': ['Terén: USGS 3DEP (volné dílo).', 'Letecké snímky: USDA NAIP přes USGS The National Map (volné dílo).'], 'dubaj': ['Terén: Terrain Tiles (Mapzen, AWS Open Data) z dat SRTM (NASA, USGS), GMTED2010 (USGS) a ETOPO1 (NOAA).']}
for rid in sys.argv[1:] or CITY:
    r = Region(rid); xy = lambda lo, la: [round(float(v), 1) for v in r.from_ll(lo, la)]; h = r.load('h_near')
    def g(x, z): i, j = int((x / NEAR_SIZE + .5) * NEAR_N), int((z / NEAR_SIZE + .5) * NEAR_N); return float(h[min(max(j, 0), NEAR_N - 1), min(max(i, 0), NEAR_N - 1)])
    m = dict(id=rid, name={'newyork': 'New York', 'dubaj': 'Dubaj'}[rid], lat=r.lat if hasattr(r, 'lat') else None, h_min=-20, h_max=980, sea_level=0, vscale=1.0, size=NEAR_SIZE, far_size=FAR_SIZE, mesto=1)
    m['peaks'] = [dict(name=n, x=xy(a, b)[0], z=xy(a, b)[1], elevation=0, vyska=q, y=round(g(*xy(a, b)) + q, 1)) for n, a, b, q in P[rid]]
    m['places'] = [dict(name=n, kind='town', x=xy(a, b)[0], z=xy(a, b)[1], y=round(g(*xy(a, b)), 1)) for n, a, b in L[rid]]; m['water'] = [dict(name=n, kind='sea', center=xy(a, b), area=1e6, level=0) for n, a, b in W[rid]]
    n, a, b, hd, ln, wd = A[rid]; x, z = xy(a, b); m['airfield_'] = dict(name=n, x=x, z=z, heading=hd, length=ln, width=wd)
    m['waterfalls'] = []; m['bays'] = []; m['sources'] = ['Budovy, silnice a využití území: Overture Maps Foundation, © přispěvatelé OpenStreetMap (ODbL), Microsoft, Esri Community Maps.', 'Contains modified Copernicus Sentinel data 2019-2026, processed by ESA; Sentinel-2 L2A COGs by Element 84 Earth Search (AWS Open Data).'] + SRC[rid]
    json.dump(m, open(f'{r.out}/meta.json', 'w'), ensure_ascii=False, indent=0); print(rid, m['airfield_'], [(q['name'], q['x'], q['z'], q['y']) for q in m['peaks']], [(q['name'], q['x'], q['z']) for q in m['places']])
