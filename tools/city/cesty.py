"""Mesta, krok 3: silnice, chodniky, trate, mosty a svetla z Overture -> zaznamy pro GPU (`cesty.zst`, `svetla.zst`, `cesty.json`).
Zaznam = 16 x uint16 (4 texely):  x0 z0 x1 z1 | y0 y1 pulka_sirky[cm] druh+256*priznaky | s0 s1 delka[dm] nahoda | uhel0 uhel1 krizeni0+256*krizeni1 pruhy+16*rychlost
druh: 0 vozovka 1 bok mostu (y0,y1 = horni hrana; s0,s1 = spodni hrana jako vyska) 2 krizovatka 3 chodnik 4 trat 5 pilir (sloup v x0 z0, sirky x1 z1 v cm)
priznaky: 1 jednosmerna, 2 dalnice, 4 vyska ze zaznamu (most, nasep), 8 bez chodniku, 16 zluta osa, 32 parkovani"""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'terrain'))
import shapely, zstandard, collections, heapq
from common import *
from roads import cuts
TILE, NT, SPAN, PAD = 768.0, 32, 1536.0, 384.0
#            sirka jednosmerne, sirka obousmerne, pruhy na smer, trida viditelnosti, rychlost m/s
C = {'newyork': dict(motorway=(12.5, 24, 3, 0, 24), trunk=(11, 20, 3, 0, 19), primary=(17, 18.5, 2, 1, 12), secondary=(14.5, 15, 2, 1, 11), tertiary=(10.5, 12, 1, 2, 10), residential=(9.2, 10, 1, 2, 7), unclassified=(8.5, 9.5, 1, 2, 8), living_street=(6, 7, 1, 2, 4), service=(5, 5.6, 1, 3, 4)),
     'dubaj': dict(motorway=(19, 30, 5, 0, 29), trunk=(16, 26, 4, 0, 25), primary=(13, 19, 3, 1, 19), secondary=(10.5, 14, 2, 1, 15), tertiary=(8, 10.5, 1, 2, 12), residential=(7, 7.8, 1, 2, 8), unclassified=(7, 7.8, 1, 2, 8), living_street=(6, 6.5, 1, 2, 4), service=(5, 5.6, 1, 3, 5))}
RAILS = {'standard_gauge': 4.4, 'subway': 8.4, 'light_rail': 4.6, 'monorail': 4.0, 'tram': 5.5}

def level_at(x, f):
    v = 0
    for l in x['level_rules'] or []:
        b = l.get('between') or [0, 1]
        if (b[0] or 0) - 1e-6 <= f <= (b[1] if b[1] is not None else 1) + 1e-6: v = l['value']
    return v
def inside(c, f): return any(a - 1e-6 <= f <= b + 1e-6 for a, b in c)

def main(rid):
    t0 = time.time(); r = Region(rid); cfg = C[rid]; R = [x for x in ov_load(r, 'segment') if x['geom'].geom_type == 'LineString']; ny = rid == 'newyork'
    raw = np.load(r.work + '/h_near.npy', mmap_mode='r'); wat = np.load(r.work + '/w_near.npy', mmap_mode='r'); sd = np.load(r.work + '/water_sdf.npy', mmap_mode='r')
    def gr(p):
        p = np.atleast_2d(p); u = np.clip((p[:, 0] + 12288) / 6 - .5, 0, 4094.99); v = np.clip((p[:, 1] + 12288) / 6 - .5, 0, 4094.99); i, j = u.astype(int), v.astype(int); f, g = u - i, v - j
        S = lambda a: (a[j, i] * (1 - f) + a[j, i + 1] * f) * (1 - g) + (a[j + 1, i] * (1 - f) + a[j + 1, i + 1] * f) * g
        h = S(raw); return np.where(S(sd) > 0, np.maximum(h, S(wat)), h), S(sd) > 0
    E = []; deg = collections.Counter(); wid = collections.defaultdict(float)
    for x in R:
        g = x['geom']; b = g.bounds
        if b[2] < -12280 or b[0] > 12280 or b[3] < -12280 or b[1] > 12280: continue
        rail = x['subtype'] == 'rail'; c = x['class']
        if rail:
            if c not in RAILS or any(k in str(x['rail_flags']) for k in ('is_abandoned', 'is_disused', 'under_construction')): continue
            fl = 'rail_flags'
        else:
            if x['subtype'] != 'road' or c not in cfg: continue
            fl = 'road_flags'
            if cuts(x, fl, 'is_indoor') or (cuts(x, fl, 'is_under_construction') and ny): continue
            if c == 'service' and g.length < 45: continue
        E.append((x, rail, cuts(x, fl, 'is_tunnel') + cuts(x, fl, 'is_covered'), cuts(x, fl, 'is_bridge'), bool(cuts(x, fl, 'is_link'))))
    for x, rail, *_ in E:
        if rail: continue
        n = len(x['connectors'] or [])
        for q in x['connectors'] or []: deg[q['connector_id']] += 1 if q['at'] in (0, 1) else 2
    pc = []      # useky mezi krizovatkami: body, vyska, most?, trida, ...
    nodes = {}
    for x, rail, tun, bri, link in E:
        g = x['geom']; c = x['class']; L = g.length
        if L < 1: continue
        ow = (not rail) and any((a.get('when') or {}).get('heading') == 'backward' and a['access_type'] == 'denied' and not (a['when'].get('mode') or a['when'].get('vehicle')) for a in x['access_restrictions'] or [])
        if rail: w, lan, vis, sp = RAILS[c], 1, 1, 18
        else:
            w1, w2, lan, vis, sp = cfg[c]; w = w1 if ow else w2
            if link: w, lan, ow = 7.0, 1, True
            for q in x['width_rules'] or []:
                if q.get('value') and 4 < q['value'] < 40: w = q['value']
        cs = [(0.0, None)] + [(q['at'], q['connector_id']) for q in x['connectors'] or [] if deg[q['connector_id']] > 2 and 0 < q['at'] < 1] + [(1.0, None)]
        ends = {q['at']: q['connector_id'] for q in x['connectors'] or []}
        if not rail:
            for q in x['connectors'] or []: wid[q['connector_id']] = max(wid[q['connector_id']], w)
        cs = sorted({a for a, _ in cs}); cr = shapely.get_coordinates(g); cl = np.r_[0, np.cumsum(np.hypot(*np.diff(cr, axis=0).T))] / L
        for a, b in zip(cs[:-1], cs[1:]):
            if (b - a) * L < 1.5: continue
            m = (cl > a + 1e-6) & (cl < b - 1e-6); f = np.r_[a, cl[m], b]; f2 = [f[0]]
            for q in f[1:]:
                k = int(np.ceil((q - f2[-1]) * L / 22)); f2 += list(np.linspace(f2[-1], q, k + 1)[1:])
            f = np.array(f2); p = np.c_[np.interp(f, cl, cr[:, 0]), np.interp(f, cl, cr[:, 1])]; mid = (f[1:] + f[:-1]) / 2
            tu = np.array([inside(tun, q) or level_at(x, q) < 0 and not inside(bri, q) and rail for q in mid]); br = np.array([inside(bri, q) for q in mid]); lv = np.array([max(level_at(x, q), 1) if inside(bri, q) else 0 for q in mid])
            if tu.all(): continue
            pc.append(dict(p=p, tu=tu, br=br, lv=lv, w=w, lan=lan, ow=ow, vis=vis, sp=sp, c=c, rail=rail, link=link, n0=ends.get(a), n1=ends.get(b), id=x['id'], name=x['name']))
    print(rid, 'useku', len(pc), round(time.time() - t0), 's', flush=True)
    # --- vysky: sit bodu, mosty zvednute, najezdy se sklonem ---
    P = np.concatenate([q['p'] for q in pc]); off = np.r_[0, np.cumsum([len(q['p']) for q in pc])]; g0, onw = gr(P); z = g0.copy()
    key = {}; nid = np.arange(len(P))
    for k, q in enumerate(pc):
        for n, i in ((q['n0'], off[k]), (q['n1'], off[k + 1] - 1)):
            if n: nid[i] = key.setdefault((n, q['rail']), i)
    adj = collections.defaultdict(list); want = np.full(len(P), -1e9)
    MOST = {}
    try:
        from stavby_mosty import paluba; MOST = paluba(rid)          # vyska vozovky na modelech velkych mostu
    except Exception as e: print('bez modelu mostu', e)
    fixed = {}
    for k, q in enumerate(pc):
        a = off[k]; n = len(q['p']); d = np.hypot(*np.diff(q['p'], axis=0).T)
        for i in range(n - 1): adj[nid[a + i]].append((nid[a + i + 1], d[i])); adj[nid[a + i + 1]].append((nid[a + i], d[i]))
        if q['br'].any():
            lin = np.interp(np.r_[0, np.cumsum(d)], [0, d.sum()], [g0[a], g0[a + n - 1]])
            for i in range(n):
                s = max(i - 1, 0); on = q['br'][max(i - 1, 0):i + 1]
                if not on.all() and not (q['br'][min(i, n - 2)] and q['br'][s]): continue
                l = q['lv'][min(i, n - 2)]; up = (7.2 if q['rail'] else 5.6) * l; low = g0[a + max(i - 3, 0):a + i + 4].min()
                want[nid[a + i]] = max(want[nid[a + i]], max(lin[i], low + up) if lin[i] - low < 4.4 or q['rail'] else lin[i], (g0[a + i] + 9 if onw[a + i] else -99))
        for i in range(n):
            y = MOST(q['p'][i], q['lv'][min(i, n - 2)]) if MOST and q['br'][min(i, n - 2)] else None
            if y is not None: fixed[nid[a + i]] = y; want[nid[a + i]] = y
    h = [(-w, i) for i, w in enumerate(want) if w > -1e8]; heapq.heapify(h); zz = dict((i, -w) for w, i in h)
    while h:
        w, i = heapq.heappop(h); w = -w
        if w < zz.get(i, -1e9) - 1e-6: continue
        for j, d in adj[i]:
            if j in fixed: continue
            v = w - d * (.032 if ny else .04)
            if v > g0[j] + .25 and v > zz.get(j, -1e9) + .02: zz[j] = v; heapq.heappush(h, (-v, j))
    for i, v in zz.items(): z[i] = max(v, g0[i]) if i not in fixed else v
    z = z[nid]; print('vysky', len(zz), 'velke mosty', len(fixed), round(time.time() - t0), 's', flush=True)
    # --- zaznamy ---
    qy = lambda y: int(min(max(round((y + 20) / 1000 * 65535), 0), 65535)); rec = []; lamps = []; rg = np.random.default_rng(3)
    def tile(x, y): return min(max(int((y + 12288) // TILE), 0), NT - 1) * NT + min(max(int((x + 12288) // TILE), 0), NT - 1)
    def put(cl, x0, y0, x1, y1, rest, xy=True):
        t = tile((x0 + x1) / 2, (y0 + y1) / 2); ox, oz = t % NT * TILE - 12288 - PAD, t // NT * TILE - 12288 - PAD; e = lambda v, o: int(min(max(round((v - o) / SPAN * 65535), 0), 65535))
        rec.append((t, cl, [e(x0, ox), e(y0, oz), e(x1, ox), e(y1, oz)] + rest))
    ang = lambda v: int(round((math.atan2(v[1], v[0]) / (2 * math.pi) % 1) * 65535))
    nd = {}
    for k, q in enumerate(pc):
        p = q['p']; a = off[k]; y = z[a:a + len(p)]; gy = g0[a:a + len(p)]; d = np.diff(p, axis=0); L = np.hypot(*d.T); u = d / np.maximum(L, .01)[:, None]; n = np.c_[-u[:, 1], u[:, 0]]
        N = np.r_[n[:1], n[:-1] + n[1:], n[-1:]]; N /= np.maximum(np.hypot(*N.T), .1)[:, None]; s = np.r_[0, np.cumsum(L)]; T = s[-1]; hw = q['w'] / 2; seed = int(rg.integers(65536)); lev = y - gy > .5
        cut = [min(int(round(wid.get(m, 0) / 2 * 10 * 1.0)), 255) if m and deg[m] > 2 else 0 for m in (q['n0'], q['n1'])]; city = q['c'] in ('primary', 'secondary', 'tertiary', 'residential', 'unclassified', 'living_street') and not q['link']
        fl = (1 if q['ow'] else 0) | (2 if q['c'] in ('motorway', 'trunk') else 0) | (8 if not city else 0) | (16 if not q['ow'] and ny else 0) | (32 if city and q['w'] > 8 and (ny or rnd_park(seed)) else 0)
        kind = 4 if q['rail'] else 0
        for i in range(len(L)):
            if q['tu'][i] or L[i] < .05: continue
            up = lev[i] or lev[i + 1] or q['br'][i]; f = fl | (4 if up else 0)
            rs = [qy(y[i]), qy(y[i + 1]), int(hw * 100), kind + 256 * f, min(int(s[i] * 10), 65535), min(int(s[i + 1] * 10), 65535), min(int(T * 10), 65535), seed, ang(N[i]), ang(N[i + 1]), cut[0] + 256 * cut[1], q['lan'] + 16 * int(q['sp'])]
            put(q['vis'], *p[i], *p[i + 1], rs)
            if city and not up: rs2 = list(rs); rs2[2] = int((hw + (4.2 if ny else 2.8)) * 100); rs2[3] = 3 + 256 * f; put(max(q['vis'], 2), *p[i], *p[i + 1], rs2)
            if up and (y[i] - gy[i] > .8 or y[i + 1] - gy[i + 1] > .8) and not (nid[a + i] in fixed and nid[a + i + 1] in fixed):
                for sg in (1, -1):
                    A = p[i] + N[i] * hw * sg; B = p[i + 1] + N[i + 1] * hw * sg
                    b0, b1 = (y[i] - 1.7, y[i + 1] - 1.7) if q['br'][i] else (gy[i] - 1, gy[i + 1] - 1)
                    if sg < 0: A, B, ya, yb, b0, b1 = B, A, y[i + 1], y[i], b1, b0
                    else: ya, yb = y[i], y[i + 1]
                    put(q['vis'], *A, *B, [qy(ya + .9), qy(yb + .9), 0, 1 + 256 * (f | (0 if q['br'][i] else 64)), qy(b0), qy(b1), 0, seed, 0, 0, 0, 0])
                if q['br'][i] and a + i not in fixed and nid[a + i] not in fixed and y[i] - gy[i] > 3 and not onw[a + i]:
                    if i % 2 == 0 or not q['rail']: put(max(q['vis'], 1), *p[i], *p[i], [qy(y[i] - 1.6), qy(gy[i] - 2), int(hw * 100), 5 + 256 * f, ang(N[i]), 0, 0, seed, 0, 0, 0, 0])
        # lampy
        if not q['rail'] and q['c'] != 'service':
            st = 34 if ny else 38
            if q['c'] in ('motorway', 'trunk'): st = 45
            for j, sp in enumerate(np.arange(st * .5, T, st)):
                i = min(np.searchsorted(s, sp) - 1, len(L) - 1); i = max(i, 0)
                if q['tu'][i]: continue
                f = (sp - s[i]) / max(L[i], .01); sg = 1 if j % 2 else -1; o = p[i] * (1 - f) + p[i + 1] * f + N[i] * (hw + .7) * sg; lamps.append((o[0], y[i] * (1 - f) + y[i + 1] * f, o[1], 1 if q['c'] in ('motorway', 'trunk', 'primary') else 0, ang(-N[i] * sg)))
        if not q['rail']:
            for m, i in ((q['n0'], 0), (q['n1'], -1)):
                if m and deg[m] > 2 and not q['tu'][i]:
                    v = nd.setdefault(m, [p[i][0], p[i][1], y[i], 0, 9, bool(lev[i])]); v[3] = max(v[3], hw); v[4] = min(v[4], q['vis'])
    for m, (x, zc, y, hw, vis, up) in nd.items(): put(vis, x, zc, x, zc, [qy(y), qy(y), int(hw * 104), 2 + 256 * (4 if up else 0), 0, 0, 0, 0, 0, 0, 0, 0])
    print('zaznamu', len(rec), 'lamp', len(lamps), collections.Counter(q[2][7] % 256 for q in rec), round(time.time() - t0), 's', flush=True)
    rec.sort(key=lambda q: (q[0], q[1])); A = np.array([q[2] for q in rec], np.uint16); K = np.array([q[0] * 8 + q[1] for q in rec]); st = np.r_[0, np.flatnonzero(np.diff(K)) + 1, len(K)]; ch = []; CH = 1024; out = []; pos = 0
    yy = lambda v: float(v) / 65535 * 1000 - 20
    for a, b in zip(st[:-1], st[1:]):
        for q in range(a, b, CH):
            s = A[q:min(q + CH, b)]; ch.append([int(K[q]) // 8, int(K[q]) % 8, pos, len(s), 0, SPAN, 0, SPAN, round(yy(s[:, 4:6].min()) - 9, 1), round(yy(s[:, 4:6].max()) + 3, 1)]); m = s[:, 7] % 256 != 5
            if m.any(): c = s[m][:, :4].astype(float) / 65535 * SPAN; ch[-1][4:8] = [round(float(v), 1) for v in (c[:, 0::2].min() - 25, c[:, 0::2].max() + 25, c[:, 1::2].min() - 25, c[:, 1::2].max() + 25)]
            out.append(s); pos += len(s)
    # --- svetelne body: 0 lampa, 1 vysoka lampa, 2 semafor, 3 letecke znaceni ---
    B = np.load(r.work + '/bld.npz'); pts = [(x, y + (8.6 if not k else 11.5), z_, k, a) for x, y, z_, k, a in lamps]
    for x in ov_load(r, 'infrastructure'):
        if x['class'] == 'traffic_signals': c = x['geom'].centroid; pts.append((c.x, float(gr([[c.x, c.y]])[0][0]) + 5.4, c.y, 2, 0))
    for i in np.flatnonzero(B['H'] > (125 if ny else 95)): pts.append((B['X'][i], B['yref'][i] + B['H'][i] + 1.5, B['Z'][i], 3, 0))
    pts = [q for q in pts if abs(q[0]) < 12280 and abs(q[2]) < 12280]; tk = np.array([tile(q[0], q[2]) for q in pts]); o = np.argsort(tk, kind='stable'); tk = tk[o]; Pp = np.array([pts[i] for i in o]); ox, oz = tk % NT * TILE - 12288 - PAD, tk // NT * TILE - 12288 - PAD
    S = np.stack([np.round((Pp[:, 0] - ox) / SPAN * 65535), np.round((Pp[:, 1] + 20) / 1000 * 65535), np.round((Pp[:, 2] - oz) / SPAN * 65535), Pp[:, 3] + 16 * np.floor(Pp[:, 4] / 16)], 1).clip(0, 65535).astype(np.uint16)
    li = [[int(t), int(np.searchsorted(tk, t)), int((tk == t).sum())] for t in np.unique(tk)]
    zw = lambda f, a: (open(os.path.join(r.out, f), 'wb').write(zstandard.ZstdCompressor(level=19, threads=2).compress(a.tobytes())), round(os.path.getsize(os.path.join(r.out, f)) / 1e6, 1))[1]
    print('cesty', zw('cesty.zst', np.concatenate(out)), 'MB, svetla', zw('svetla.zst', S), 'MB')
    json.dump(dict(records=pos, chunk=CH, chunks=ch, lights=len(S), light_tiles=li), open(os.path.join(r.out, 'cesty.json'), 'w'), separators=(',', ':'))
    # mapa pro barvu zeme a svetelnou mapu mesta
    import pickle; pickle.dump(dict(pc=[(q['p'], q['w'], q['c'], q['rail'], q['tu'].any()) for q in pc], pts=Pp), open(r.work + '/cesty.pkl', 'wb')); print(rid, 'HOTOVO', round(time.time() - t0), 's', flush=True)
def rnd_park(s): return s % 3 == 0
if __name__ == '__main__':
    for rid in sys.argv[1:] or CITY: main(rid)
