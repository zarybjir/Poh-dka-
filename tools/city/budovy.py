"""Mesta, krok 2: budovy z Overture -> zaznamy sten a strech pro GPU (`budovy.zst` + `budovy.json`).
Zaznam = 12 x uint16: stena  x0 z0 x1 z1 | y0 ya yb u0 | u1 nadj idLo idHi+druh
                      strecha xa za xb zb | xc zc ya yb | yc 0 idLo idHi+druh
Tabulka budov = 8 x uint16: yref vyska podlazi styl | nahoda barvaRG barvaB+svetla strecha+koruna
Souradnice v dlazdici: (hodnota/65535*1536 - 384) + roh dlazdice 768 m; vysky: hodnota/65535*1000 - 20."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'terrain'))
import shapely, zstandard, collections
from common import *
TILE, NT, SPAN, PAD = 768.0, 32, 1536.0, 384.0
CLS = [60, 30, 18, 11, 6.5, 0]           # velikostni tridy, podle nich se vzdalene budovy vynechavaji
STY = json.load(open(os.path.join(os.path.dirname(__file__), 'styly.json')))
FM = {s['id']: s['floor_m'] for s in STY}; BM = {s['id']: s['bay_m'] for s in STY}
WALL, BLIND, ROOF, SLOPE, BOX = 0, 1, 2, 3, 4       # druh plochy

def h32(s):
    return int.from_bytes(hashlib.blake2b(s.encode(), digest_size=4).digest(), 'little')
def pick(rnd, w):
    k = list(w); s = sum(w.values()); q = rnd * s
    for a in k:
        q -= w[a]
        if q <= 0: return a
    return k[-1]

def zone_ny(lat, lon):
    # Manhattan lezi mezi Hudsonem a East River; hranice jako lomena cara podle zemepisne sirky
    L = np.interp(lat, [40.70, 40.71, 40.74, 40.77, 40.80, 40.835, 40.86], [-74.0185, -74.0185, -74.011, -73.9965, -73.976, -73.955, -73.935])
    R = np.interp(lat, [40.70, 40.709, 40.713, 40.735, 40.75, 40.775, 40.80, 40.835, 40.86], [-74.010, -73.998, -73.975, -73.971, -73.963, -73.942, -73.928, -73.934, -73.925])
    if L < lon < R and lat > 40.70:
        if lat < 40.7135: return 'fin'
        if lat < 40.7285 and lon < -73.994: return 'soho'
        if lat < 40.7415: return 'village'
        if lat < 40.7685: return 'midtown'
        if lat < 40.80: return 'upper'
        return 'harlem'
    if lon < -74.02 or (lat > 40.76 and lon < -73.97): return 'nj'
    if 40.660 < lat < 40.712 and -74.01 < lon < -73.93: return 'brooklyn'
    if 40.735 < lat < 40.76 and lon < -73.93: return 'lic'
    if lat > 40.80 and lon > -73.93: return 'bronx'
    return 'outer'

def style_ny(z, H, A, mat, cls, rnd, det, ind):
    if cls in ('parking', 'garages') and A > 400: return 23
    if ind and H < 25: return 14 if rnd < .45 else 15
    if mat == 'glass': return pick(rnd, {0: 4, 1: 2, 2: 3, 3: .7, 20: 1.2})
    if mat in ('concrete',): return pick(rnd, {12: 2, 4: 1, 2: 1})
    if mat == 'stone': return pick(rnd, {5: 2, 6: 2})
    if mat == 'metal': return pick(rnd, {4: 2, 20: 1})
    b = mat == 'brick'
    if H > 160: return pick(rnd, {0: 4, 5: 2.4, 1: 1.4, 2: 1, 4: 1.6, 12: .5, 20: 1})
    if H > 75:
        if z in ('fin', 'midtown'): return pick(rnd, {0: 2, 5: 3, 1: 1.2, 2: 1.8, 3: .5, 4: 1.6, 6: 1, 9: .8, 10: 1})
        return pick(rnd, {9: 2.4, 10: 2, 0: 1.6, 2: 1, 13: 1.2 if z in ('harlem', 'outer', 'bronx', 'brooklyn') else .3, 12: .4})
    if H > 32:
        if z in ('fin', 'midtown', 'soho'): return pick(rnd, {5: 2.2, 6: 2.6, 10: 1.8, 2: 1, 1: .5, 7: 1, 14: .6, 4: .5, 0: .6})
        if z == 'upper': return pick(rnd, {10: 3, 9: 2.4, 5: 1.4, 6: .8, 7: 1})
        return pick(rnd, {13: 2.4, 9: 1.6, 7: 1.8, 10: 1.6, 2: .5, 0: .4})
    if A > 2200 and H < 16: return pick(rnd, {14: 1.4, 15: 1.2, 2: .5, 13: .6})
    if z == 'soho': return pick(rnd, {11: 4, 7: 1.6, 6: 1.2, 14: .5})
    if z in ('village', 'fin'): return pick(rnd, {7: 4, 8: 1.4, 10: 1, 6: .8, 11: .6})
    if z in ('upper',): return pick(rnd, {8: 3, 7: 1.8, 6: 1.6, 10: 1.6})
    if z == 'midtown': return pick(rnd, {7: 2.6, 6: 1.6, 8: 1, 10: 1.4, 2: .5, 14: .4})
    if z in ('harlem', 'brooklyn'): return pick(rnd, {8: 3, 7: 3, 10: .9, 6: .3})
    if z == 'bronx': return pick(rnd, {7: 3, 10: 2.4, 16: 1 if H < 12 else 0, 13: .8})
    if det or b is False and H < 12: return 16 if rnd < .62 else (7 if rnd < .85 else 10)
    return pick(rnd, {7: 3, 10: 1.6, 13: 1, 16: .5})

def style_du(H, A, mat, cls, rnd, ind, res):
    if cls == 'parking' and A > 400: return 23
    if ind and H < 25: return 15 if rnd < .8 else 14
    if mat == 'glass' or H > 180: return pick(rnd, {0: 2.4, 20: 2.4, 19: .9, 2: .9, 21: 2 if H < 320 else .6, 18: 1.6 if H < 320 else .3})
    if H > 60: return pick(rnd, {21: 3, 18: 3.2, 0: 1.2, 20: 1.2, 19: .5, 2: .6})
    if H > 20: return pick(rnd, {21: 2.4, 18: 2.6, 22: .8, 2: .6, 17: .8})
    if cls == 'mosque': return 22
    if A > 1800: return pick(rnd, {15: 1.2, 22: 1, 2: .8, 17: 1.2})
    return 17 if rnd < .88 else 22

def main(rid):
    t0 = time.time(); r = Region(rid); ny = rid == 'newyork'
    B = ov_load(r, 'building'); P = ov_load(r, 'building_part')
    st = os.path.join(ROOT, 'game', 'models', 'city', 'stavby.json'); skip = set(); boxes = []
    if os.path.exists(st):
        for s in json.load(open(st)):
            if s['region'] == rid: skip |= set(s.get('replaces', []))
    B = [b for b in B if b['id'] not in skip]; P = [p for p in P if p['building_id'] not in skip and p['id'] not in skip]
    raw = np.load(r.work + '/h_near.npy', mmap_mode='r')
    def ground(x, z):
        i = np.clip(((np.asarray(x) + 12288) / 6).astype(int), 0, 4095); j = np.clip(((np.asarray(z) + 12288) / 6).astype(int), 0, 4095); return np.maximum(raw[j, i], .3)
    from teren import clip
    U = [(x, g) for x, g in clip(ov_load(r, 'land_use'), 12288)]
    IND = shapely.STRtree([g for x, g in U if x['class'] in ('industrial', 'works', 'railway', 'port', 'warehouse')])
    G = shapely.make_valid(np.array([b['geom'] for b in B])); G = np.array([max(shapely.get_parts(g), key=lambda q: q.area) if g.geom_type != 'Polygon' else g for g in G], object)
    A = shapely.area(G); C = shapely.centroid(G); X, Z = shapely.get_x(C), shapely.get_y(C)
    keep = (np.abs(X) < 12270) & (np.abs(Z) < 12270) & (A > 26)
    B = [b for b, k in zip(B, keep) if k]; G, A, X, Z = G[keep], A[keep], X[keep], Z[keep]
    lon, lat = r.to_ll(X, Z); ind = np.zeros(len(B), bool); ind[np.unique(IND.query(shapely.points(X, Z), 'within')[0])] = True
    parts = collections.defaultdict(list)
    for p in P: parts[p['building_id']].append(p)
    H = np.zeros(len(B)); rnd = np.array([h32(b['id']) / 2**32 for b in B]); rn2 = np.array([h32(b['id'] + 'b') / 2**32 for b in B])
    for i, b in enumerate(B):
        h = b['height'] or 0; f = b['num_floors'] or 0; c = b['class']
        if not h and f: h = f * (3.4 if f < 6 else 3.6) + 1.2
        if not h or h < 2.2:
            a = A[i]; k = .8 + .5 * rn2[i]
            if ny: h = (3.2 if c in ('garage', 'garages', 'shed') or a < 45 else 8.5 if a < 260 else 11) * k
            elif c in ('garage', 'carport', 'shed', 'guardhouse', 'kiosk') or a < 60: h = 3.6
            elif c in ('apartments', 'hotel', 'office'): h = 30 * k * (1 + (a > 1500) * .5)
            elif ind[i] or c in ('industrial', 'warehouse'): h = 9.5 * k
            elif c == 'mosque': h = 12
            elif a > 2500: h = 14 * k
            elif a > 700: h = 16 * k
            else: h = 7.6 * k
        H[i] = h
    print(rid, len(B), 'budov', round(time.time() - t0), 's', flush=True)
    # --- objemy ---
    V = []                 # polygon, budova, od, do, tvar strechy, vyska strechy, smer hrebene
    yref = ground(X, Z).astype(float)
    for i, b in enumerate(B):
        ps = parts.get(b['id']); hb = b['has_parts'] and ps
        cov = sum(p['geom'].area for p in ps if (p['min_height'] or 0) < 6) / A[i] if hb else 0
        if hb and (cov > .55 or len(ps) > 3):
            top = 0
            for p in ps:
                h = p['height'] or ((p['num_floors'] or 0) * 3.7) or H[i]; m = p['min_height'] or ((p['min_floor'] or 0) * 3.7)
                if h - m < .4: continue
                for g in shapely.get_parts(shapely.make_valid(p['geom'])):
                    if g.geom_type == 'Polygon' and g.area > 3: V.append((g, i, m, h, p['roof_shape'], p['roof_height'], p['roof_direction']))
                top = max(top, h)
            H[i] = max(top, 3)
            if cov < .55: V.append((G[i], i, 0, min([p['min_height'] or 1e9 for p in ps] + [H[i] * .35, 22]), None, None, None))
        else: V.append((G[i], i, b['min_height'] or 0, H[i], b['roof_shape'], b['roof_height'], b['roof_direction']))
    vg = shapely.orient_polygons(shapely.simplify(np.array([v[0] for v in V], object), .3)) if hasattr(shapely, 'orient_polygons') else None
    vi = np.array([v[1] for v in V]); v0 = np.array([v[2] for v in V], float); v1 = np.array([v[3] for v in V], float)
    ok = ~shapely.is_empty(vg) & (shapely.area(vg) > 2); vg, vi, v0, v1 = vg[ok], vi[ok], v0[ok], v1[ok]; shp = [V[k][4:7] for k in np.flatnonzero(ok)]
    # casti bez opory (podklad v datech chybi) se protahnou dolu; most mezi vezemi se vezi dotyka, takze zustane
    t_ = shapely.STRtree(vg); up = v0 > 3; opr = ~up; n_ = 0
    qa, qb = t_.query(vg[up], 'dwithin', 1.2); qa = np.flatnonzero(up)[qa]; s_ = qa != qb; dd = {}
    for a_, b_ in zip(qa[s_], qb[s_]): dd.setdefault(int(a_), []).append(int(b_))
    for k in np.flatnonzero(up)[np.argsort(v0[up], kind='stable')]:
        o_ = [j for j in dd.get(int(k), []) if opr[j] and yref[vi[j]] + v0[j] < yref[vi[k]] + v0[k] + .5]; dy = yref[vi[k]]
        if not any(yref[vi[j]] + v1[j] >= dy + v0[k] - 1.5 for j in o_): v0[k] = max([yref[vi[j]] + v1[j] - dy for j in o_] + [0]); n_ += 1
        opr[k] = True
    print('protazeno casti bez opory', n_, round(time.time() - t0), 's', flush=True)
    va = shapely.area(vg); vp = shapely.length(vg); print('objemu', len(vg), round(time.time() - t0), 's', flush=True)
    # --- styl ---
    obb = shapely.oriented_envelope(vg); oa = np.maximum(shapely.area(obb), 1e-3); rect = va / oa
    sty = np.zeros(len(B), int); zs = [zone_ny(a, o) for a, o in zip(lat, lon)] if ny else [''] * len(B)
    # sousedstvi: podil obvodu dotykajiciho se jine budovy
    tree = shapely.STRtree(vg)
    # --- hrany ---
    co, ix = shapely.get_coordinates(vg, return_index=True); rings, rix = shapely.get_rings(vg, return_index=True); rc, rk = shapely.get_coordinates(rings, return_index=True)
    e = rk[1:] == rk[:-1]; E0, E1 = rc[:-1][e], rc[1:][e]; er = rk[:-1][e]; ev = rix[er]; L = np.hypot(*(E1 - E0).T); q = L > .05; E0, E1, er, ev, L = E0[q], E1[q], er[q], ev[q], L[q]
    d = (E1 - E0) / L[:, None]
    # vnejsi okruh je po orientaci v (x, z) proti smeru: vnejsi strana lezi vpravo od smeru chuze
    nr = np.c_[d[:, 1], -d[:, 0]]; mid = (E0 + E1) / 2
    test = shapely.contains_xy(vg[ev[:2000]], *(mid[:2000] + nr[:2000] * .05).T).mean(); print('kontrola orientace (ma byt ~0):', round(float(test), 3)); assert test < .2
    yb = v0[ev].copy(); yt = v1[ev]; yr = yref[vi[ev]]
    # zakryta cast steny: nejnizsi ze sousednich strech ve trech bodech
    low = np.full(len(L), 1e9); touch = np.zeros(len(L), bool); other = np.zeros(len(L), bool)
    for f in (.15, .5, .85):
        p = shapely.points(E0 + (E1 - E0) * f + nr * .45); qi, ti = tree.query(p, 'within'); s = ti != ev[qi]; qi, ti = qi[s], ti[s]
        s = (v0[ti] <= yb[qi] + .5) & True; qi, ti = qi[s], ti[s]; ow_ = np.zeros(len(L), bool); np.logical_or.at(ow_, qi, vi[ti] != vi[ev[qi]]); other |= ow_; best = np.zeros(len(L)); np.maximum.at(best, qi, v1[ti] + (yref[vi[ti]] - yr[qi])); low = np.minimum(low, best); touch |= best > 0
    cover = low > yb + .01; blind = cover & (low < 1e8); yb = np.where(cover, np.maximum(yb, low - .3), yb); vis = yt - yb > .25
    print('stěn', len(L), 'viditelných', vis.sum(), round(time.time() - t0), 's', flush=True)
    tf = np.zeros(len(B)); per = np.zeros(len(B)); np.add.at(tf, vi[ev], L * touch); np.add.at(per, vi[ev], L); free = tf / np.maximum(per, 1) < .12
    for i, b in enumerate(B):
        m = b['facade_material'] or next((p['facade_material'] for p in parts.get(b['id'], []) if p['facade_material']), None)
        sty[i] = style_ny(zs[i], H[i], A[i], m, b['class'], rnd[i], free[i] and A[i] < 260 and H[i] < 13, ind[i]) if ny else style_du(H[i], A[i], m, b['class'], rnd[i], ind[i], False)
    low_ = H < 17
    grd = np.zeros(len(B), int)   # vrstva prizemi, 0 = zadna
    for i in range(len(B)):
        s = sty[i]
        if s in (14, 15): grd[i] = 27
        elif s in (16, 17, 23): grd[i] = 0
        elif not ny: grd[i] = 25 if s in (0, 1, 2, 19, 20) and rn2[i] < .7 else 28
        elif s in (0, 1, 2, 3, 4, 12) or H[i] > 110: grd[i] = 25 if rn2[i] < .65 else 24
        elif s == 13: grd[i] = 0
        elif low_[i]: grd[i] = 24 if (s == 11 or rn2[i] < {'midtown': .85, 'village': .6, 'fin': .8, 'soho': .8}.get(zs[i], .25)) else 26
        else: grd[i] = 24 if zs[i] in ('midtown', 'fin', 'soho', 'village') or rn2[i] < .4 else 26 if s in (7, 8, 10) else 25
    if ny: rf = np.where(sty == 16, 3, np.where(H > 45, 2, np.where(rn2 < .24, 1, 0)))
    else: rf = np.where(sty == 15, 5, np.where((sty == 17) & (rn2 < .25) & (H < 13) & (A < 700), 4, np.where((H > 40) & (rn2 < .5), 2, 6)))
    # --- u v okennich polich, oblouky se pocitaji jako jedna souvisla stena ---
    bay = np.array([BM[s] for s in range(29)])[sty[vi[ev]]]
    same = np.r_[er[1:] == er[:-1], False]; nx = np.r_[d[1:], d[:1]]; turn = np.degrees(np.arctan2(d[:, 0] * nx[:, 1] - d[:, 1] * nx[:, 0], (d * nx).sum(1)))
    cont = same & (np.abs(turn) < 24) & (((L < 7) & (np.r_[L[1:], 0] < 7)) | (np.abs(turn) < 4))
    grp = np.r_[0, np.cumsum(~cont)[:-1]]; gl = np.bincount(grp, L); n = np.maximum(np.round(gl / bay[np.r_[0, np.flatnonzero(np.diff(grp)) + 1]]), 0); n[(n == 0) & (gl > 1.5)] = 1
    cum = np.cumsum(L) - L; first = np.r_[0, np.flatnonzero(np.diff(grp)) + 1]; s0 = cum - cum[first][grp]; k = n[grp] / np.maximum(gl[grp], .01); u0, u1 = s0 * k, (s0 + L) * k
    na0 = np.where(np.r_[False, cont[:-1]], -np.r_[0, turn[:-1]] / 2, 0); na1 = np.where(cont, turn / 2, 0)   # odklon normaly na koncich (oblouky)
    # --- zaznamy ---
    tx = np.clip(((X + 12288) // TILE).astype(int), 0, NT - 1); tz = np.clip(((Z + 12288) // TILE).astype(int), 0, NT - 1); tid = tz * NT + tx
    ox, oz = tx * TILE - 12288 - PAD, tz * TILE - 12288 - PAD
    qx = lambda x, b: np.clip(np.round((x - ox[b]) / SPAN * 65535), 0, 65535); qz = lambda z, b: np.clip(np.round((z - oz[b]) / SPAN * 65535), 0, 65535); qy = lambda y: np.clip(np.round((y + 20) / 1000 * 65535), 0, 65535)
    size = np.maximum(H, np.sqrt(A) * .45); R, RB = [], []
    parap = np.where((H > 9) & (sty != 16) & (sty != 15), np.clip(H * .03, .5, 1.3), .0)
    def walls(b, x0, z0, x1, z1, ya, yb0, yb1, u0, u1, n0, n1, kind):
        nd = (np.clip(np.round(n0 / 45 * 127), -127, 127) + 128) + 256 * (np.clip(np.round(n1 / 45 * 127), -127, 127) + 128)
        a = np.stack([qx(x0, b), qz(z0, b), qx(x1, b), qz(z1, b), qy(ya), qy(yb0), qy(yb1), np.clip(np.round(u0 * 32), 0, 65535), np.clip(np.round(u1 * 32), 0, 65535), nd, b & 65535, (b >> 16) + 256 * kind], 1).astype(np.uint16)
        R.append(a); RB.append(b)
    def tris(b, T, kind):       # T: (n,3,3) x y z
        a = np.stack([qx(T[:, 0, 0], b), qz(T[:, 0, 2], b), qx(T[:, 1, 0], b), qz(T[:, 1, 2], b), qx(T[:, 2, 0], b), qz(T[:, 2, 2], b), qy(T[:, 0, 1]), qy(T[:, 1, 1]), qy(T[:, 2, 1]), 0 * b, b & 65535, (b >> 16) + 256 * kind], 1).astype(np.uint16)
        R.append(a); RB.append(b)
    # tvar strechy objemu
    nh = len(vg); shape = np.zeros(nh, int); rh = np.zeros(nh)     # 1 sedlova, 2 valbova, 3 jehlan, 4 kopule, 5 pultova, 6 valec
    M = {'gabled': 1, 'hipped': 2, 'pyramidal': 3, 'dome': 4, 'onion': 4, 'round': 6, 'mansard': 2, 'saltbox': 1, 'skillion': 5, 'half_hipped': 2, 'gambrel': 1, 'sawtooth': 0}
    for k in range(nh):
        s, h, _ = shp[k]
        if s in M and M[s]: shape[k] = M[s]; rh[k] = min(h or min(math.sqrt(va[k]) * .45, 12), (v1[k] - v0[k]))
        elif s is None and rect[k] > .82 and 40 < va[k] < 330 and v1[k] < 12.5 and v0[k] == 0:
            b = vi[k]
            if ny and sty[b] == 16 or (ny and free[b] and rn2[b] < .5): shape[k] = 1 if rn2[b] < .33 else 2; rh[k] = 2.6
            elif not ny and sty[b] == 17 and rf[b] == 4: shape[k] = 2; rh[k] = 1.9
    shape[(shape == 5)] = 0; shape[((shape == 1) | (shape == 2) | (shape == 6)) & (rect < .72)] = 0
    eave = np.where(shape > 0, v1 - rh, v1)
    w = vis; W = vi[ev[w]]; yT = np.minimum(yt, eave[ev]); w = vis & (yT - yb > .2); W = vi[ev[w]]
    kind = np.where(blind & other & (L > 3) & (yt - yb < (26 if ny else 5)), BLIND, WALL); kind = np.where((n[grp] == 0), BLIND, kind)
    base = np.where(yb < .5, yb - 3.0, yb)      # pata steny jde pod teren
    walls(W, E0[w, 0], E0[w, 1], E1[w, 0], E1[w, 1], (base + yr)[w], (yT + yr)[w], (yT + yr)[w], u0[w], u1[w], na0[w], na1[w], kind[w])
    # ploche strechy
    fl = np.flatnonzero(np.isin(shape, (0,))); tg = shapely.constrained_delaunay_triangles(vg[fl]); tp, ti = shapely.get_parts(tg, return_index=True); c = shapely.get_coordinates(tp).reshape(-1, 4, 2)[:, :3]
    k = fl[ti]; b = vi[k]; cr = (c[:, 1, 0] - c[:, 0, 0]) * (c[:, 2, 1] - c[:, 0, 1]) - (c[:, 1, 1] - c[:, 0, 1]) * (c[:, 2, 0] - c[:, 0, 0]); c[cr > 0] = c[cr > 0][:, ::-1]
    y = v1[k] - np.where(v1[k] > H[b] * .35, parap[b], 0) + yref[b]; T = np.zeros((len(k), 3, 3)); T[..., 0] = c[..., 0]; T[..., 2] = c[..., 1]; T[..., 1] = y[:, None]; tris(b, T, ROOF)
    # sikme strechy nad obdelnikem
    TT, TB = [], []
    for k in np.flatnonzero(shape > 0):
        b = vi[k]; y0 = eave[k] + yref[b]; y1 = v1[k] + yref[b]; s = shape[k]
        if s in (3, 4):
            c = shapely.get_coordinates(vg[k].exterior)[:-1]; ce = np.array(vg[k].centroid.coords[0]); steps = 1 if s == 3 else 5; prev, py = c, y0
            for q in range(1, steps + 1):
                a = q / steps * math.pi / 2; f = 0 if q == steps else math.cos(a); cur = ce + (c - ce) * f; cy = y0 + (y1 - y0) * (1 if s == 3 else math.sin(a))
                for i in range(len(c)):
                    j = (i + 1) % len(c); TT.append(((prev[i][0], py, prev[i][1]), (cur[i][0], cy, cur[i][1]), (prev[j][0], py, prev[j][1]))); TB.append(b)
                    if f > 0: TT.append(((prev[j][0], py, prev[j][1]), (cur[i][0], cy, cur[i][1]), (cur[j][0], cy, cur[j][1]))); TB.append(b)
                prev, py = cur, cy
            continue
        o = shapely.get_coordinates(obb[k])[:4]; o = o if np.hypot(*(o[1] - o[0])) >= np.hypot(*(o[2] - o[1])) else np.roll(o, -1, 0)
        ax = o[1] - o[0]; ay = o[3] - o[0]; Lx, Ly = np.hypot(*ax), np.hypot(*ay); ov = .35 if va[k] < 400 else 0; ax, ay = ax / max(Lx, .1), ay / max(Ly, .1); O = o[0] - ax * ov - ay * ov; Lx += 2 * ov; Ly += 2 * ov
        pt = lambda u, v, y: (O[0] + ax[0] * u + ay[0] * v, y, O[1] + ax[1] * u + ay[1] * v); yy = y0 - ov * .4
        if s == 6: prof = [(0.5 - .5 * math.cos(a), math.sin(a)) for a in np.linspace(0, math.pi, 7)]; ins = 0
        else: prof = [(0, 0), (.5, 1), (1, 0)]; ins = 0 if s == 1 else min(Ly * .5, Lx * .45)
        for (a0, h0), (a1, h1) in zip(prof[:-1], prof[1:]):
            i0, i1 = ins * h0, ins * h1; p = [pt(i0, a0 * Ly, yy + (y1 - yy) * h0), pt(Lx - i0, a0 * Ly, yy + (y1 - yy) * h0), pt(Lx - i1, a1 * Ly, yy + (y1 - yy) * h1), pt(i1, a1 * Ly, yy + (y1 - yy) * h1)]
            TT += [(p[0], p[1], p[2]), (p[0], p[2], p[3])]; TB += [b, b]
        ge = [pt(ins * h, a * Ly, yy + (y1 - yy) * h) for a, h in prof], [pt(Lx - ins * h, a * Ly, yy + (y1 - yy) * h) for a, h in prof]
        for g_ in ge:
            for i in range(1, len(g_) - 1): TT.append((g_[0], g_[i], g_[i + 1])); TB.append(b)
    if TT:
        T = np.array(TT, float); nn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); TB = np.array(TB); vk = np.c_[X[TB], Z[TB]]; out = (nn[:, 0] * (T[:, :, 0].mean(1) - vk[:, 0]) + nn[:, 2] * (T[:, :, 2].mean(1) - vk[:, 1])) + nn[:, 1] * 50
        T[out < 0] = T[out < 0][:, ::-1]; tris(TB, T, SLOPE)
    # --- nastavby na strechach: strojovny, vzduchotechnika ---
    rg = np.random.default_rng(5); top = {}
    for k in np.flatnonzero((shape == 0) & (va > 110)):
        b = vi[k]
        if v1[k] > 11 and v1[k] >= H[b] - .5 and (b not in top or va[k] > va[top[b]]): top[b] = k
    bx = []; tow = []
    for b, k in top.items():
        if sty[b] in (15, 16) or (sty[b] == 17 and rnd[b] < .4): continue
        o = shapely.get_coordinates(obb[k])[:4]; ax, ay = o[1] - o[0], o[3] - o[0]; nb_ = int(np.clip(va[k] / 260, 1, 5)); shapely.prepare(vg[k])
        for q in range(nb_):
            for _ in range(6):
                f, g_ = rg.uniform(.2, .8, 2); hw, hd = rg.uniform(1.6, 3.8, 2) * (1 + min(va[k], 2500) / 1500 * (q == 0)); hh = rg.uniform(2.4, 4.2) if q else rg.uniform(3.2, 6.0); hh *= 1 + (H[b] > 90) * .5
                c = o[0] + ax * f + ay * g_; e1 = ax / max(np.hypot(*ax), .1); e2 = ay / max(np.hypot(*ay), .1); pc = [c - e1 * hw - e2 * hd, c + e1 * hw - e2 * hd, c + e1 * hw + e2 * hd, c - e1 * hw + e2 * hd]
                if vg[k].contains(shapely.Polygon(pc).buffer(.8)): bx.append((b, pc, v1[k] - parap[b] + yref[b] - .1, hh)); break
        if ny and 18 < H[b] < 95 and sty[b] in (5, 6, 7, 10, 11, 14) and rnd[b] * 7919 % 1 < .62:
            for _ in range(8):
                f, g_ = rg.uniform(.2, .8, 2); c = o[0] + ax * f + ay * g_
                if vg[k].contains(shapely.Point(c).buffer(2.4)): tow.append((round(c[0], 1), round(float(v1[k] - parap[b] + yref[b]), 1), round(c[1], 1), round(float(rg.uniform(0, 6.28)), 2))); break
    if bx:
        b = np.array([q[0] for q in bx]); pc = np.array([q[1] for q in bx]); y = np.array([q[2] for q in bx]); hh = np.array([q[3] for q in bx]); e_, f_ = pc[:, 1] - pc[:, 0], pc[:, 2] - pc[:, 1]; s = e_[:, 0] * f_[:, 1] - e_[:, 1] * f_[:, 0] < 0; pc[s] = pc[s][:, ::-1]; zr = np.zeros(len(b))
        for i in range(4): a0, a1 = pc[:, i], pc[:, (i + 1) % 4]; walls(b, a0[:, 0], a0[:, 1], a1[:, 0], a1[:, 1], y, y + hh, y + hh, zr, zr + 1, zr, zr, np.full(len(b), BOX))
        for t_ in ((0, 2, 1), (0, 3, 2)): T = np.zeros((len(b), 3, 3)); T[..., 0] = pc[:, t_, 0]; T[..., 2] = pc[:, t_, 1]; T[..., 1] = (y + hh)[:, None]; tris(b, T, ROOF)
    R = np.concatenate(R); RB = np.concatenate(RB); print('zaznamu', len(R), 'nastaveb', len(bx), 'vodojemu', len(tow), round(time.time() - t0), 's', flush=True)
    # --- razeni: dlazdice, velikostni trida, prostorove; stejna budova pohromade ---
    cl = np.zeros(len(B), int)
    for q, s in enumerate(CLS): cl[(size >= s) & (size < (CLS[q - 1] if q else 1e9))] = q
    mort = lambda x, y: sum((((x >> i) & 1) << (2 * i)) | (((y >> i) & 1) << (2 * i + 1)) for i in range(5)); mo = mort(((X + 12288) % TILE / 24).astype(int), ((Z + 12288) % TILE / 24).astype(int))
    bo = np.lexsort((np.arange(len(B)), mo, cl, tid)); new = np.empty(len(B), int); new[bo] = np.arange(len(B))
    nb = new[RB]; o = np.argsort(nb, kind='stable'); R, nb = R[o], nb[o]; R[:, 10] = nb & 65535; R[:, 11] = (R[:, 11] & 0xff00) | (nb >> 16)
    key = (tid[bo] * 8 + cl[bo])[nb]; st_ = np.r_[0, np.flatnonzero(np.diff(key)) + 1, len(key)]
    CH = 1024; chunks = []; out = []; pos = 0
    ymn, ymx = yref - 4, yref + H + 8
    for a, z_ in zip(st_[:-1], st_[1:]):
        for q in range(a, z_, CH):
            s = R[q:min(q + CH, z_)]; bs = np.unique(bo[nb[q:min(q + CH, z_)]]); kk = int(key[q]); isw = (s[:, 11] >> 8 != ROOF) & (s[:, 11] >> 8 != SLOPE)
            xs = np.r_[s[:, 0], s[:, 2], s[~isw, 4]].astype(float) / 65535 * SPAN; zs_ = np.r_[s[:, 1], s[:, 3], s[~isw, 5]].astype(float) / 65535 * SPAN
            chunks.append([kk // 8, kk % 8, pos, len(s)] + [round(float(v), 1) for v in (xs.min(), xs.max(), zs_.min(), zs_.max(), ymn[bs].min(), ymx[bs].max())]); out.append(s); pos += len(s)
    R = np.concatenate(out)
    # --- tabulka budov ---
    fl = np.maximum(np.round((H - parap) / np.array([FM[s] for s in range(29)])[sty]), 1)
    rgbs = np.ones((len(B), 3)) * (.86 + .28 * rnd[:, None]); hue = (rn2 - .5) * .14; rgbs[:, 0] += hue; rgbs[:, 2] -= hue
    rt = np.array([(.13, .125, .12), (.42, .42, .41), (.30, .29, .28), (.12, .105, .095), (.27, .145, .095), (.40, .41, .41), (.36, .32, .26)])
    rc = rt[rf] * (.65 + .7 * np.random.default_rng(4).random(len(B)))[:, None]; f = r.work + '/roof_mean.npy'
    if os.path.exists(f):      # barva skutecne strechy z leteckeho snimku
        m = np.load(f)
        if len(m) == len(B): ok_ = m[:, 0] >= 0; rc[ok_] = np.clip(m[ok_] * 1.05, .02, .75); rf = np.where(ok_ & (sty != 16) & (rc.mean(1) > .28), 1, np.where(ok_ & (sty != 16) & (rf == 1), 0, rf))
    r8 = np.clip(np.round(np.sqrt(rc) * 255), 0, 255).astype(int)
    q8 = lambda v: np.clip(np.round(v * 128), 0, 255).astype(int)
    lit = np.clip(np.where(np.isin(sty, (0, 1, 2, 3, 4, 5, 12, 19, 20)), .30 + .4 * rnd, .22 + .3 * rnd) * np.where(np.isin(sty, (14, 15, 23)), .3, 1), 0, 1)
    TB = np.stack([qy(yref), np.round(H * 50), fl, sty + 32 * grd, np.round(rnd * 65535), q8(rgbs[:, 0]) + 256 * q8(rgbs[:, 1]), q8(rgbs[:, 2]) + 256 * np.round(lit * 255).astype(int), rf + 8 * np.round(parap * 20).astype(int) + 512 * (rn2 * 127).astype(int), r8[:, 0] + 256 * r8[:, 1], r8[:, 2], np.minimum(A, 65535).astype(int), 0 * rf], 1).astype(np.uint16)[bo]
    # --- srazky: obdelniky vysokych i nizkych budov v mrizce vysek 6 m ---
    import cv2
    top = np.zeros((NEAR_N, NEAR_N), np.float32); sub = 2; tb = np.zeros((NEAR_N * sub, NEAR_N * sub), np.float32); od = np.argsort(v1, kind='stable')
    for k in od:
        cv2.fillPoly(tb, [np.round(((shapely.get_coordinates(vg[k].exterior) + 12288) / (6 / sub) - .5) * 16).astype(np.int32)], float(v1[k] + yref[vi[k]]) if v0[k] < 12 or v0[k] < v1[k] * .5 else float(v1[k] + yref[vi[k]]), cv2.LINE_8, 4)
    if os.path.exists(st):      # vyznacne stavby: vlastni modely, do mapy vysek jen hmota stojici na zemi
        for s_ in json.load(open(st)):
            if s_['region'] != rid or s_['id'].startswith('most'): continue
            g0 = float(ground(s_['x'], s_['z'])); ro = -math.radians(s_.get('rot_y_deg') or 0); rot = lambda x, z: (x * math.cos(ro) - z * math.sin(ro) + s_['x'], x * math.sin(ro) + z * math.cos(ro) + s_['z'])
            for c in sorted(s_['collision'], key=lambda c: c['y1']):
                if c['y0'] > 5 and not any(abs(c['x'] - q['x']) < 40 and abs(c['z'] - q['z']) < 40 and q['y0'] < 5 for q in s_['collision']): continue
                ca, sa = math.cos(c['rot_rad']), math.sin(c['rot_rad']); a, b_ = c['half_len'], c['half_wid']; pg = np.array([rot(c['x'] + ca * u - sa * v, c['z'] + sa * u + ca * v) for u, v in ((-a, -b_), (a, -b_), (a, b_), (-a, b_))])
                cv2.fillPoly(tb, [np.round(((pg + 12288) / (6 / sub) - .5) * 16).astype(np.int32)], float(c['y1'] + g0), cv2.LINE_8, 4)
    q4 = np.sort(tb.reshape(NEAR_N, 2, NEAR_N, 2).transpose(0, 2, 1, 3).reshape(NEAR_N, NEAR_N, 4), -1); top = np.maximum(q4[..., 1], np.maximum(raw, 0)); del q4
    zc = lambda f, a: (open(os.path.join(r.out, f), 'wb').write(zstandard.ZstdCompressor(level=19, threads=2).compress(a.tobytes())), os.path.getsize(os.path.join(r.out, f)) >> 20)[1]
    print('budovy.zst', zc('budovy.zst', R), 'MB; tabulka', zc('budovy_tab.zst', TB), 'MB; vysky', zc('mesto_vyska.zst', np.clip(np.round((top + 20) / 1000 * 65535), 0, 65535).astype('<u2')), 'MB')
    json.dump(dict(records=len(R), buildings=len(B), tile=TILE, nt=NT, span=SPAN, pad=PAD, chunk=CH, classes=CLS, chunks=chunks, towers=tow), open(os.path.join(r.out, 'budovy.json'), 'w'), separators=(',', ':'))
    np.savez(r.work + '/bld.npz', X=X, Z=Z, H=H, A=A, sty=sty, rf=rf, yref=yref, bo=bo); import pickle; pickle.dump(dict(vg=vg, vi=vi, v1=v1, v0=v0), open(r.work + '/vol.pkl', 'wb'))
    print(rid, 'dilku', len(chunks), 'styly', collections.Counter(sty.tolist()).most_common(), round(time.time() - t0), 's', flush=True)
if __name__ == '__main__':
    for rid in sys.argv[1:] or CITY: main(rid)
