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
 "Utah terrain: U.S. Geological Survey, 3D Elevation Program (3DEP) 1-meter DEM, projects UT_ZionNP_QL1_2016, UT_ZionNP_QL2_2016, UT_WashingtonCo_2016, UT_StatewideKane_2020_A20, and 1/3 arc-second DEM (public domain). Data courtesy of the U.S. Geological Survey, https://www.usgs.gov/3d-elevation-program",
 "Yosemite terrain: U.S. Geological Survey, 3D Elevation Program (3DEP) 1-meter DEM, project CA_YosemiteNP_2019_D19, and 1/3 arc-second DEM (public domain). Data courtesy of the U.S. Geological Survey, https://www.usgs.gov/3d-elevation-program",
 "Patagonia terrain: Copernicus DEM GLO-30, produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved. Granite towers remodelled from OpenStreetMap summit data.",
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
SCENIC['zion'] = [
  ('Angels Landing – ohyb řeky', 'gorge', 2480, -330, None, 'Velký oblouk řeky Virgin kolem skály The Organ, stěny kolem 600 m na obou stranách.'),
  ('The Great White Throne', 'cliff', 1950, 550, None, 'Průlet pod bílou stěnou vysokou přes 700 m, dno kaňonu u řeky.'),
  ('Temple of Sinawava', 'gorge', 2190, -2300, None, 'Místo, kde se široký kaňon svírá do The Narrows.'),
  ('The Narrows – ústí Orderville Canyon', 'gorge', 2010, -4250, None, 'Nejužší část kaňonu; nad 200 m nade dnem se stěny rozestupují.'),
  ('Dvůr patriarchů', 'cliff', 350, 2550, None, 'Tři vrcholy Abraham, Isaac a Jacob nad západním břehem.'),
  ('The Watchman', 'cliff', -1750, 8450, None, 'Vstup do kaňonu nad Springdale mezi Watchmanem a Mount Kinesava.'),
  ('Pine Creek – Great Arch', 'gorge', 2050, 5480, None, 'Boční kaňon pod silnicí Zion–Mount Carmel, na konci prudké stoupání k tunelu.'),
  ('Checkerboard Mesa', 'cliff', 7950, 4550, None, 'Bílý pískovec s křížovým zvrstvením u východního vjezdu do parku.'),
  ('Parunuweap Canyon', 'gorge', 5500, 9250, None, 'Rovný kaňon východní Virgin, dlouhý průlet se stěnami 300 až 600 m.'),
  ('Levá větev North Creek – k Subway', 'gorge', -7300, -5000, None, 'Kaňon pod Severním a Jižním strážným andělem.')]

SCENIC['yosemite'] = [
  ('El Capitan – jihozápadní a jihovýchodní stěna', 'cliff', -4400, 1950, 80, 'Žulová stěna vysoká přes 900 m; let podél ní nad loukou El Capitan Meadow.'),
  ('Tunnel View – vstup do údolí', 'gorge', -7000, 2950, 80, 'Pohled do Yosemitského údolí: vlevo El Capitan, vpravo Bridalveil Fall, v pozadí Half Dome.'),
  ('Bridalveil Fall', 'waterfall', -5400, 2900, None, 'Vodopád vysoký 189 m mezi Cathedral Rocks a Leaning Tower.'),
  ('Yosemitské vodopády', 'waterfall', -1050, -650, None, 'Tři stupně s celkovou výškou 739 m, nejvyšší vodopád oblasti.'),
  ('Half Dome – severozápadní stěna', 'cliff', 4250, -500, 50, 'Kolmá stěna vysoká asi 650 m nad kaňonem Tenaya; let podél ní směrem na severovýchod.'),
  ('Kaňon Tenaya', 'gorge', 5650, -2050, None, 'Úzký ledovcový kaňon mezi Half Dome, Clouds Rest a Mount Watkins.'),
  ('Glacier Point', 'cliff', 1100, 1300, None, 'Vyhlídka 980 m nade dnem údolí naproti Half Dome.'),
  ('Vernal a Nevada Fall', 'waterfall', 4050, 2000, None, 'Dva vodopády řeky Merced nad sebou, 97 m a 181 m, pod skálou Liberty Cap.'),
  ('Cathedral Rocks a Cathedral Spires', 'cliff', -4300, 3000, 60, 'Trojice skalních bloků a dvě štíhlé věže naproti El Capitanu.'),
  ('Clouds Rest', 'summit', 8436, -2540, None, 'Úzký žulový hřeben ve výšce 3025 m, pod ním 1300 m vysoká hladká stěna.')]
SCENIC['fitzroy'] = [
  ('Monte Fitz Roy – východní stěna', 'cliff', -2100, -1450, 0, 'Přes 1200 m vysoká žulová stěna nad ledovcem Piedras Blancas; let podél hřebene Poincenot – Fitz Roy – Mermoz.'),
  ('Brecha de los Italianos', 'saddle', -2590, -930, None, 'Zářez mezi Fitz Royem a Aguja Poincenot, průlet kolmo na hřeben.'),
  ('Laguna de los Tres a Laguna Sucia', 'lake', 1050, -700, None, 'Dvě ledovcová jezera pod Fitz Royem ve výšce 1161 m a 879 m.'),
  ('Laguna Torre', 'lake', 190, 4250, None, 'Jezero pod ledovcem Torre s výhledem na Cerro Torre.'),
  ('Cerro Torre – východní stěna', 'cliff', -6250, 600, 0, 'Štíhlá věž vysoká 3128 m, vedle ní Torre Egger, Punta Herrón a Cerro Standhardt.'),
  ('Údolí ledovce Torre', 'glacier', -4900, 1400, None, 'Průlet mezi hřebenem Fitz Roye a skupinou Cerro Torre.'),
  ('Col Standhardt', 'saddle', -6700, -90, None, 'Sedlo v hřebeni věží, za ním Jižní patagonské ledovcové pole.'),
  ('Laguna Capri', 'lake', 5040, 2210, None, 'Lesní jezero s klasickým výhledem na celý hřeben Fitz Roye.'),
  ('El Chaltén – El Paredón de los Cóndores', 'cliff', 8900, 5000, None, 'Městečko na soutoku řek Fitz Roy a de las Vueltas pod skalním srázem.'),
  ('Údolí Río Eléctrico', 'gorge', 900, -6200, None, 'Úzké údolí pod Cerro Eléctrico, spojuje Río de las Vueltas s jezerem Lago Eléctrico.')]

DROP = {'yosemite': ('Austria', 'Norway', 'Terrain Tiles', 'Global fallback', 'Utah', 'Patagonia'), 'fitzroy': ('Austria', 'Norway', 'Terrain Tiles', 'Global fallback', 'Utah', 'Yosemite'), 'geiranger': ('Austria', 'Utah', 'Yosemite', 'Patagonia'), 'zion': ('Austria', 'Norway', 'Terrain Tiles', 'Global fallback', 'Yosemite', 'Patagonia')}      # source lines that do not apply

EXTRA = {'yosemite': ['El Capitan', 'Half Dome', 'Eagle Peak', 'Sentinel Dome', 'Sentinel Rock', 'North Dome', 'Mount Watkins', 'Liberty Cap', 'Mount Broderick', 'Higher Cathedral Rock', 'Middle Cathedral Rock', 'Basket Dome', 'Mount Starr King', 'Yosemite Point', 'Middle Brother', 'Washington Column', 'Lost Arrow Spire', 'Dewey Point', 'Taft Point', 'Leaning Tower', 'Quarter Domes', 'Sunrise Mountain', 'Mount Hoffmann'],
         'fitzroy': ['Aguja Poincenot', 'Aguja Saint-Exupéry', 'Aguja Mermoz', 'Aguja Guillaumet', 'Torre Egger', 'Punta Herrón', 'Cerro Standhardt', 'Aguja Rafael Juárez', 'Aguja de la S', 'Cerro Solo', 'El Mocho', 'Techado Negro', 'Cerro Eléctrico', 'Cerro Madsen', 'Loma del Pliegue Tumbado', 'Aguja Desmochada', 'Aguja Bífida']}      # further peaks per region, filled by regional scripts
ELEV = {'Cerro Standhardt': 2730}      # wrong value in OpenStreetMap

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
            c.append((ELEV.get(x['name'], x['elevation']) or sample(p.x, p.y), x['name'], p.x, p.y))
        c.sort(reverse=True); out = []
        for e, nm, x, z in c:
            if all(math.hypot(x - o['x'], z - o['z']) > iso for o in out): out.append(dict(name=nm, x=round(x, 1), z=round(z, 1), elevation=round(e), y=round(sample(x, z), 1)))
            if len(out) >= n: break
        return out
    def local_peak(p):   # snap to the DEM summit
        i, j = int((p['x'] + 12288) / 6 + PAD), int((p['z'] + 12288) / 6 + PAD); q = 5 if r.id in ('yosemite', 'fitzroy') else 14; w = h[j - q:j + q + 1, i - q:i + q + 1]; k = np.unravel_index(w.argmax(), w.shape)
        p['x'], p['z'], p['y'] = round(float((i - q + k[1] - PAD + .5) * 6 - 12288), 1), round(float((j - q + k[0] - PAD + .5) * 6 - 12288), 1), round(float(w.max()), 1); return p
    if r.id == 'fitzroy':      # names sit on the rebuilt towers
        from fitzroy_towers import T; tw = {t[0]: t[1:3] for t in T}; lp = local_peak
        def local_peak(p):
            if p['name'] in tw: p['x'], p['z'] = tw[p['name']]
            return lp(p)
    F = lambda x, z: float(ff[int(np.clip((z + 49152) / 48, 0, 2047)), int(np.clip((x + 49152) / 48, 0, 2047))])
    pk = [local_peak(p) for p in peaks(12100, 22, 1500, H)]; extra = {'hallstatt': ['Große Bischofsmütze', 'Hoher Krippenstein', 'Hoher Sarstein', 'Plassen', 'Zwölferkogel'], 'glockner': ['Kitzsteinhorn', 'Johannisberg', 'Hoher Tenn'], 'geiranger': ['Dalsnibba', 'Kvitegga'], 'zion': ['The West Temple', 'Angels Landing', 'The Great White Throne', 'The Watchman', 'Checkerboard Mesa', 'Mount Kinesava', 'Observation Point', 'Abraham Peak', 'North Guardian Angel', 'Bridge Mountain', 'The East Temple', 'Cathedral Mountain', 'The Sentinel']}.get(r.id, EXTRA.get(r.id, []))
    for x in land:
        if x['class'] == 'peak' and x['name'] in extra and all(p['name'] != x['name'] for p in pk) and inside(x['geom'].centroid.x, x['geom'].centroid.y): c = x['geom'].centroid; pk.append(local_peak(dict(name=x['name'], x=c.x, z=c.y, elevation=ELEV.get(x['name'], x['elevation']) or round(H(c.x, c.y)))))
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
    if r.id == 'zion':      # spots on the canyon floor: lowest cell within 200 m
        for q, s in enumerate(SCENIC[r.id]):
            i, j = int((s[2] + 12288) / 6 + PAD), int((s[3] + 12288) / 6 + PAD); k = np.unravel_index(h[j - 33:j + 34, i - 33:i + 34].argmin(), (67, 67)); SCENIC[r.id][q] = (*s[:2], round(float(s[2] + (k[1] - 33) * 6)), round(float(s[3] + (k[0] - 33) * 6)), *s[4:])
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
             water=wb, water_far=fwb, waterfalls=pts(wat, {'waterfall'}), bays=pts(wat, {'bay', 'fjord', 'strait'}), saddles=pts(land, {'saddle'}), glaciers=pts(land, {'glacier'}), valleys=pts(land, {'valley'}), sources=[a for a in ATTRIB if not a.startswith(DROP.get(r.id, ('Norway', 'Utah', 'Yosemite', 'Patagonia')))])
    if r.id == 'zion': m['waterfalls'] = []      # desert falls: dry or a trickle, the names are pools and rappels
    if os.path.exists(r.work + '/routes.json'): m['routes'] = json.load(open(r.work + '/routes.json'))
    json.dump(m, open(r.out + '/meta.json', 'w'), ensure_ascii=False, indent=1); print(r.id, 'buildings', len(B), 'peaks', len(pk), 'places', len(towns), 'water', len(wb), 'airfield', air['elevation'], 'meta kB', os.path.getsize(r.out + '/meta.json') // 1000)
    for s in sc: print('   ', s['name'], s['kind'], s['ground'], s['heading'])

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS: run(Region(rid))
