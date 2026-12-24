"""Step 16: names, water bodies, airfield, scenic spots, sources -> meta.json + buildings.bin"""
import pickle, struct, cv2
from common import *
PAD = 128
ATTRIB = [
 "Contains modified Copernicus Sentinel data 2019-2026, processed by ESA; Sentinel-2 L2A COGs by Element 84 Earth Search (AWS Open Data).",
 "© ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium (CC BY 4.0).",
 "© OpenStreetMap contributors, Overture Maps Foundation (ODbL 1.0). https://www.openstreetmap.org/copyright",
 "Overture Maps buildings may include Microsoft ML Buildings (ODbL), Google Open Buildings (CC BY 4.0) and Esri Community Maps contributors (CC BY 4.0).",
 "Terrain Tiles: Mapzen / Tilezen Joerd, AWS Open Data.",
 "Austria terrain: © offene Daten Österreichs – Digitales Geländemodell (DGM) Österreich (CC BY 3.0 AT / CC BY 4.0).",
 "Norway terrain: © Kartverket (CC BY 4.0).",
 "Global fallback terrain: SRTM / GMTED2010 / ETOPO1 – courtesy of the U.S. Geological Survey and NOAA; EU-DEM produced using Copernicus data and information funded by the European Union.",
]
SCENIC = {
 'hallstatt': [
  ('Hallstätter See u Hallstattu', 'lake', 1750, -3700, None, 'Nízký průlet nad jezerem podél starého města pod 900 m stěnou, ze severu na jih.'),
  ('Echerntal – Waldbachstrub', 'gorge', -500, -2420, None, 'Úzké údolí se stěnami přes 700 m a vodopády na konci; vlet od jezera přes Lahn směrem na západ, výjezd prudkým stoupáním.'),
  ('Vorderer Gosausee', 'lake', -9270, 250, None, 'Jezero sevřené Gosaukammem, na jihovýchodě výhled na Dachstein; průlet v ose jezera.'),
  ('Steiglpass (Gosaukamm)', 'saddle', -8194, 3967, None, 'Sedlo mezi zubatými věžemi vedle Bischofsmütze; průlet přes hřeben kolmo na něj.'),
  ('Dachstein – jižní stěna', 'cliff', -1700, 6750, 90, 'Přes 800 m vysoká stěna; let podél ní ve směru východ–západ.'),
  ('Hunerscharte', 'saddle', -154, 6969, None, 'Sedlo u horní stanice lanovky mezi Hunerkogelem a Koppenkarsteinem, přechod z ledovce do hloubky na jihu.'),
  ('Obere Windlucke', 'saddle', -2153, 6260, None, 'Zářez v hřebeni hned vedle vrcholu Hoher Dachstein.'),
  ('Koppental', 'gorge', 7347, -6469, None, 'Zalesněná soutěska řeky Traun mezi Obertraunem a Bad Aussee, vhodná na slalom.')],
 'glockner': [
  ('Pasterze', 'glacier', 200, 750, None, 'Údolí největšího rakouského ledovce pod Großglocknerem; dlouhý přímý průlet.'),
  ('Glocknerscharte', 'summit', -1955, 1738, None, 'Zářez mezi Großglocknerem a Kleinglocknerem, nejvyšší bod mapy; kroužek těsně nad hřebenem.'),
  ('Fuscherkarscharte', 'saddle', 936, -1817, None, 'Přechod z Pasterze do Käfertalu, za sedlem klesání o 1300 m.'),
  ('Untere Pfandlscharte', 'saddle', 4904, -278, None, 'Široké sedlo mezi Ferleitentalem a Heiligenblutem.'),
  ('Mooserboden – hráz', 'lake', -300, -7500, None, 'Přehradní jezero ve výšce 2025 m, pod hrází druhé jezero Wasserfallboden o 360 m níž.'),
  ('Wasserfallboden', 'gorge', 60, -10600, None, 'Údolí s nádrží sevřené stěnami Wiesbachhornu a Kitzsteinhornu.'),
  ('Wiesbachhorn – severozápadní stěna', 'cliff', 2150, -7900, None, 'Strmá stěna až na 3564 m přímo nad jezerem.'),
  ('Käfertal', 'gorge', 4122, -3265, None, 'Závěr Ferleitentalu obklopený třítisícovkami, vhodný na soubojovou arénu.')],
 'geiranger': [
  ('Sedm sester (Dei sju systrene)', 'waterfall', 2350, 2950, None, 'Průlet nad fjordem mezi vodopády Sedm sester a Nápadník, stěny přes 1000 m.'),
  ('Závoj nevěsty – ohyb fjordu', 'fjord', 800, 4250, None, 'Zatáčka Geirangerfjordu u vodopádu Brudesløret; průlet nízko nad hladinou.'),
  ('Åkerneset', 'cliff', -3000, -4700, None, 'Skalní stěna nad Sunnylvsfjordem, let podél útesu.'),
  ('Korsfjorden – křižovatka fjordů', 'fjord', -4071, 2662, None, 'Rozcestí Sunnylvsfjordu a Geirangerfjordu, vhodné na velký oblouk.'),
  ('Ljøfossen', 'waterfall', -6100, 1250, None, 'Vodopád nad západním břehem fjordu.'),
  ('Geiranger – konec fjordu', 'village', 7900, 2900, None, 'Přístav a serpentiny Ørnevegen, stoupání o 600 m k Eidsvatnetu.'),
  ('Dalsnibba', 'summit', 11578, 9135, None, 'Vyhlídkový vrchol s převýšením 1400 m nad Geirangerem.'),
  ('Oaldsvatnet – sedlo', 'saddle', 2600, -5000, None, 'Horské jezero mezi hřebeny Tretindane a Oaldsegga.')],
}

def run(r):
    h = r.load('h_final'); H = lambda x, z: float(h[int(np.clip((z + 12288) / 6 + PAD, 0, h.shape[0] - 1)), int(np.clip((x + 12288) / 6 + PAD, 0, h.shape[0] - 1))])
    rng = json.load(open(r.work + '/hrange.json')); air = json.load(open(r.work + '/airfield.json')); info, finfo = pickle.load(open(r.work + '/water_info.pkl', 'rb'))
    inside = lambda x, z, m=12200: abs(x) < m and abs(z) < m
    land = ov_load(r, 'land'); wat = ov_load(r, 'water'); div = ov_load(r, 'division'); ff = r.load('far_final')
    def peaks(lim, n, iso, sample, lo=0):
        c = []
        for x in land:
            if x['class'] not in ('peak', 'hill', 'volcano') or not x['name']: continue
            p = x['geom'].centroid
            if max(abs(p.x), abs(p.y)) > lim or max(abs(p.x), abs(p.y)) < lo: continue
            c.append((x['elevation'] or sample(p.x, p.y), x['name'], p.x, p.y))
        c.sort(reverse=True); out = []
        for e, nm, x, z in c:
            if all(math.hypot(x - o['x'], z - o['z']) > iso for o in out): out.append(dict(name=nm, x=round(x, 1), z=round(z, 1), elevation=round(e), y=round(sample(x, z), 1)))
            if len(out) >= n: break
        return out
    def local_peak(p):   # snap to the DEM summit
        i, j = int((p['x'] + 12288) / 6 + PAD), int((p['z'] + 12288) / 6 + PAD); q = 14; w = h[j - q:j + q + 1, i - q:i + q + 1]; k = np.unravel_index(w.argmax(), w.shape)
        p['x'], p['z'], p['y'] = round(float((i - q + k[1] - PAD + .5) * 6 - 12288), 1), round(float((j - q + k[0] - PAD + .5) * 6 - 12288), 1), round(float(w.max()), 1); return p
    F = lambda x, z: float(ff[int(np.clip((z + 49152) / 48, 0, 2047)), int(np.clip((x + 49152) / 48, 0, 2047))])
    pk = [local_peak(p) for p in peaks(12100, 22, 1500, H)]; extra = {'hallstatt': ['Große Bischofsmütze', 'Hoher Krippenstein', 'Hoher Sarstein', 'Plassen', 'Zwölferkogel'], 'glockner': ['Kitzsteinhorn', 'Johannisberg', 'Hoher Tenn'], 'geiranger': ['Dalsnibba', 'Kvitegga']}[r.id]
    for x in land:
        if x['class'] == 'peak' and x['name'] in extra and all(p['name'] != x['name'] for p in pk) and inside(x['geom'].centroid.x, x['geom'].centroid.y): c = x['geom'].centroid; pk.append(local_peak(dict(name=x['name'], x=c.x, z=c.y, elevation=x['elevation'] or round(H(c.x, c.y)))))
    pts = lambda src, cl: [dict(name=x['name'], x=round(x['geom'].centroid.x, 1), z=round(x['geom'].centroid.y, 1), y=round(H(x['geom'].centroid.x, x['geom'].centroid.y), 1)) for x in src if x['class'] in cl and x['name'] and inside(x['geom'].centroid.x, x['geom'].centroid.y)]
    towns = []
    for x in div:
        if x['subtype'] != 'locality' or x['geom'].geom_type != 'Point' or not x['name']: continue
        p = x['geom']
        if inside(p.x, p.y): towns.append(dict(name=x['name'], kind=x['class'], population=x.get('population'), x=round(p.x, 1), z=round(p.y, 1), y=round(H(p.x, p.y), 1)))
    rank = {'city': 0, 'town': 1, 'village': 2, 'hamlet': 3}; towns.sort(key=lambda t: (rank.get(t['kind'], 4), -(t['population'] or 0)))
    def axis_of(x, z):   # heading with the lowest skyline on both sides = natural fly-through direction
        best = None
        for a in range(0, 180, 5):
            d = (math.sin(math.radians(a)), -math.cos(math.radians(a))); m = sum(H(x + d[0] * t, z + d[1] * t) for t in (-1000, -700, -450, -250, 250, 450, 700, 1000)) / 8
            if best is None or m < best[0]: best = (m, a)
        return best[1]
    sc = [dict(name=n, kind=k, x=x, z=z, ground=round(H(x, z), 1), heading=axis_of(x, z) if a is None else a, note=t) for n, k, x, z, a, t in SCENIC[r.id]]
    lv0, sd0 = r.load('w_level', 'r'), r.load('w_sdf', 'r')
    for q in sc:      # surface = what one flies over: the water level where the spot lies on a lake or fjord
        j, i = int((q['z'] + 12288) / 6 + PAD), int((q['x'] + 12288) / 6 + PAD); q['surface'] = round(max(q['ground'], float(lv0[j, i])), 1) if sd0[j, i] > 0 else q['ground']
    # each 6 m cell under water knows its body through level; keep those with a real surface
    wb = [dict(id=i, name=b['name'], kind=b['kind'], level=b['level'], area=b['area'], bbox=b['bbox'], center=b['center']) for i, b in enumerate(sorted(info, key=lambda b: -b['area'])) if inside(b['center'][0], b['center'][1], 12288) or b['bbox'][0] < 12288 and b['bbox'][2] > -12288 and b['bbox'][1] < 12288 and b['bbox'][3] > -12288]
    # mean water-leaving reflectance (linear RGB) seen by Sentinel-2: lets the shader tint glacial lakes turquoise
    c = r.load('c_near', 'r'); lv, wsd0 = r.load('w_level', 'r'), r.load('w_sdf', 'r')
    for b in wb:
        q = [int(np.clip((v + 12288) / 6, 0, 4095)) for v in b['bbox']]; s = (slice(q[1], q[3] + 1), slice(q[0], q[2] + 1)); sp = (slice(q[1] + PAD, q[3] + 1 + PAD), slice(q[0] + PAD, q[2] + 1 + PAD))
        m = (np.abs(lv[sp] - b['level']) < .05); d = np.where(m, wsd0[sp], -1); m = d > min(30, d.max() * .5)
        if m.sum() > 8: b['color'] = [round(max(float(np.median(c[k][s][m])) - o, .002), 4) for k, o in ((2, .002), (1, .002), (0, .006))]
    fwb = [dict(name=b['name'], kind=b['kind'], level=b['level'], bbox=b['bbox'], center=b['center'], area=b['area']) for b in sorted(finfo, key=lambda b: -b['area'])[:25]]
    a = math.radians(air['heading']); d = (math.sin(a), -math.cos(a)); hl = air['length'] / 2
    air.update(start=[round(air['x'] - d[0] * hl, 1), round(air['z'] - d[1] * hl, 1)], end=[round(air['x'] + d[0] * hl, 1), round(air['z'] + d[1] * hl, 1)], note='heading: 0 = sever (-Z), po směru hodin; rovina je rozšířená o 25 m na koncích a 12 m po stranách, přechod do terénu 150 m')
    B = r.load('buildings'); far = airfield_dist(r.id, B[:, 0], B[:, 1], 60, 35); wsd = r.load('w_sdf', 'r'); j, i = ((B[:, 1] + 12288) / 6 + PAD).astype(int), ((B[:, 0] + 12288) / 6 + PAD).astype(int)
    keep = (far > 0) & (wsd[j, i] < 3); B = B[keep]; open(r.out + '/buildings.bin', 'wb').write(struct.pack('<i', len(B)) + B.astype('<f4').tobytes())
    m = dict(id=r.id, name=r.name, lat=r.lat, lon=r.lon, projection=f'+proj=tmerc +lat_0={r.lat} +lon_0={r.lon} +k=1 +datum=WGS84', size=NEAR_SIZE, far_size=FAR_SIZE, h_min=rng['h_min'], h_max=rng['h_max'],
             grids=dict(height=[4096, 4096], far_height=[2048, 2048], water_level=[1024, 1024], far_water_level=[1024, 1024]),
             sdf_range=dict(water=48, road=24, far_water=384), sea_level=0.0 if r.id == 'geiranger' else None, buildings=int(len(B)), airfield=air, scenic=sc, peaks=pk, peaks_far=peaks(49000, 14, 7000, F, 13500), places=towns,
             water=wb, water_far=fwb, waterfalls=pts(wat, {'waterfall'}), bays=pts(wat, {'bay', 'fjord', 'strait'}), saddles=pts(land, {'saddle'}), glaciers=pts(land, {'glacier'}), valleys=pts(land, {'valley'}), sources=[a for a in ATTRIB if not a.startswith('Norway' if r.id != 'geiranger' else 'Austria')])
    json.dump(m, open(r.out + '/meta.json', 'w'), ensure_ascii=False, indent=1); print(r.id, 'buildings', len(B), 'peaks', len(pk), 'places', len(towns), 'water', len(wb), 'airfield', air['elevation'], 'meta kB', os.path.getsize(r.out + '/meta.json') // 1000)
    for s in sc: print('   ', s['name'], s['kind'], s['ground'], s['heading'])

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS: run(Region(rid))
