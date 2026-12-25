"""Swiss region: meta.py with regional names, sources and waterfalls placed on the cliff edges of the 6 m heights. swiss_meta.py <region>"""
import shapely
from common import *
import meta
PAD = 128
SWISSTOPO = ["Relief, surface model and aerial images of the inner area: swissALTI3D (2 m, 2024/2025), swissSURFACE3D raster (2021–2024) and SWISSIMAGE (2017–2024), © swisstopo (Open Government Data, https://www.swisstopo.admin.ch/en/geodata), resampled and altered."]
SCENIC = {'eiger': [
  ('Lauterbrunnental – mezi stěnami', 'gorge', -4700, 1700, None, 'Dno údolí mezi svislými stěnami vysokými 300 až 500 m; dlouhý nízký průlet směrem ke Stechelbergu.'),
  ('Staubbachfall', 'waterfall', -4850, -200, None, 'Vodopád vysoký téměř 300 m přímo nad vesnicí Lauterbrunnen; let těsně podél západní stěny.'),
  ('Mürren – hrana útesu', 'cliff', -5620, 3300, None, 'Vesnice na terase nad 700 m hlubokou stěnou, prudké klesání do údolí.'),
  ('Eiger – severní stěna', 'cliff', 2050, -50, None, 'Stěna vysoká přes 1600 m; let podél její paty směrem ke Grindelwaldu.'),
  ('Kleine Scheidegg', 'saddle', -666, 306, None, 'Travnaté sedlo mezi Lauterbrunnenem a Grindelwaldem pod trojicí Eiger, Mönch, Jungfrau.'),
  ('Jungfraujoch', 'saddle', 688, 4493, None, 'Ledové sedlo ve výšce 3470 m, na sever spád přes 1300 m, na jih Velký Aletschský ledovec.'),
  ('Konkordiaplatz – Aletschský ledovec', 'glacier', 5000, 9700, None, 'Soutok ledovců v nejdelším ledovci Alp; široký rovný průlet obklopený třítisícovkami.'),
  ('Rottal pod Jungfrau', 'cliff', -2100, 6800, None, 'Visuté údolí pod západní stěnou Jungfrau, výjezd zpět s klesáním přes 1500 m.'),
  ('Sefinental', 'gorge', -7700, 5500, None, 'Úzké boční údolí od Stechelbergu pod Gspaltenhorn.'),
  ('Soutěska Unterer Grindelwaldgletscher', 'gorge', 6370, -1650, None, 'Rozeklaná soutěska mezi Eigerem a Mättenbergem s ledovcovým jezerem.'),
  ('Bachalpsee', 'lake', 3900, -9070, None, 'Horské jezero nad Grindelwaldem s výhledem na čtyřtisícovky.')]}
PEAKS = {'eiger': ['Jungfrau', 'Eiger', 'Mönch', 'Schilthorn', 'Wetterhorn', 'Schreckhorn', 'Silberhorn', 'Schwarzmönch', 'Männlichen', 'Tschuggen', 'Faulhorn', 'Lobhörner', 'Gspaltenhorn', 'Grosshorn', 'Tschingelspitz', 'Mättenberg', 'Schwalmere', 'Bietenhorn', 'Rotstock', 'Sphinx']}
NAMES = {'eiger': [('Trümmelbachfälle', -4300, 2050), ('Giessbachfälle', 1e6, 0)]}      # falls without a named point in the source

def lip(h, r, streams, x, z):
    """Edge of the tallest drop of the stream passing (x, z): (lip x, lip z, lip height, drop, length, foot x, foot z)."""
    H = lambda X, Z: h[np.clip(((np.asarray(Z) + 12288) / 6 + PAD).astype(int), 0, h.shape[0] - 1), np.clip(((np.asarray(X) + 12288) / 6 + PAD).astype(int), 0, h.shape[0] - 1)]
    P = shapely.Point(x, z); near = sorted((g.distance(P), k) for k, g in enumerate(streams)); best = None
    for d, k in near[:4]:
        if d > 40: break
        g = streams[k]; s0 = g.project(P); s = np.arange(max(s0 - 350, 0), min(s0 + 350, g.length), 4.); c = shapely.get_coordinates(shapely.line_interpolate_point(g, s)); y = H(c[:, 0], c[:, 1]).astype(float)
        if len(s) < 8: continue
        if y[0] < y[-1]: c, y = c[::-1], y[::-1]
        y = np.minimum.accumulate(y); sl = -np.gradient(np.convolve(np.pad(y, 2, 'edge'), np.ones(5) / 5, 'valid'), 4.); st = sl > .9; q = 0
        while q < len(s):      # steep runs, short benches (<= 24 m) are part of the same fall
            if not st[q]: q += 1; continue
            e = q
            while e + 1 < len(s) and st[e + 1:e + 8].any(): e += 1
            drop = y[q] - y[e]; best = max(best or (0,), (float(drop), q, e, k)); C = c if best[3] == k and best[1] == q else None
            if C is not None: res = (*c[q], y[q], drop, (e - q) * 4., *c[e])
            q = e + 1
    return res if best else None

def run(rid):
    r = Region(rid); meta.SCENIC[rid] = SCENIC[rid]; meta.EXTRA[rid] = PEAKS[rid]; meta.ATTRIB[:0] = SWISSTOPO; meta.DROP[rid] = ('Austria', 'Norway', 'Utah'); meta.run(r)
    p = r.out + '/meta.json'; m = json.load(open(p)); h = r.load('h_final'); L = [g for w in ov_load(r, 'water') if w['subtype'] in ('stream', 'river') and w['geom'].geom_type in ('LineString', 'MultiLineString') for g in shapely.get_parts(w['geom']) if g.intersects(shapely.box(-12200, -12200, 12200, 12200))]
    # several summits share a name (Wetterhorn, Mättenberg): keep the highest one, snapped to the 6 m heights
    pk = []; have = {q['name'] for q in m['peaks']} | set(PEAKS[rid])
    for n in have:
        c = [(w['elevation'], w['geom'].centroid.x, w['geom'].centroid.y) for w in ov_load(r, 'land') if w['class'] == 'peak' and w['name'] == n and w['elevation'] and max(abs(w['geom'].centroid.x), abs(w['geom'].centroid.y)) < 12100]
        if not c: pk += [q for q in m['peaks'] if q['name'] == n]; continue
        e, x, z = max(c); i, j = int((x + 12288) / 6 + PAD), int((z + 12288) / 6 + PAD); w = h[j - 14:j + 15, i - 14:i + 15]; k = np.unravel_index(w.argmax(), w.shape); pk.append(dict(name=n, x=round(float((i - 14 + k[1] - PAD + .5) * 6 - 12288), 1), z=round(float((j - 14 + k[0] - PAD + .5) * 6 - 12288), 1), y=round(float(w.max()), 1), elevation=round(e)))
    m['peaks'] = sorted(pk, key=lambda q: -q['elevation'])
    names = {f['name'] for f in m['waterfalls']}; F = [(f['name'], f['x'], f['z']) for f in m['waterfalls']] + [q for q in NAMES[rid] if q[0] not in names and abs(q[1]) < 12200]; out = []
    for n, x, z in F:
        q = lip(h, r, L, x, z)
        if not q: print('  no drop:', n, x, z); out.append(dict(name=n, x=x, z=z, y=round(float(h[int((z + 12288) / 6 + PAD), int((x + 12288) / 6 + PAD)]), 1))); continue
        out.append(dict(name=n, x=round(float(q[0]), 1), z=round(float(q[1]), 1), y=round(float(q[2]), 1), drop=round(float(q[3])), foot=[round(float(q[5]), 1), round(float(q[6]), 1)])); print('  %-22s lip %.0f %.0f at %.0f m, drop %.0f m within %.0f m, moved %.0f m' % (n, q[0], q[1], q[2], q[3], q[4], math.hypot(q[0] - x, q[1] - z)))
    out.sort(key=lambda f: -f.get('drop', 0)); m['waterfalls'] = out; json.dump(m, open(p, 'w'), ensure_ascii=False, indent=1); print('waterfalls', len(out))

if __name__ == '__main__': run(sys.argv[1])
