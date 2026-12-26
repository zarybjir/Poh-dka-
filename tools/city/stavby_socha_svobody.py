"""Socha Svobody (93 m): socha podle modelu „Statue Of Liberty“ (Gravity Jack, CC-BY 4.0), zredukovaná, barva a zastínění přepečené do vrcholů; pevnost Fort Wood a podstavec vlastní.
1. krok (oddělený proces, python -I): stavby_socha_svobody.py priprav vstup.glb vystup.npz ; 2. krok: stavby_socha_svobody.py vystup.npz"""
import sys, os
def priprav(vst, vys):
    import bpy, numpy as np, tempfile
    from PIL import Image
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=vst); sc = bpy.context.scene; ob = [o for o in sc.objects if o.type == 'MESH']; out = {}
    for cil, jm in ((29000, 'blizko'), (1100, 'dal')):
        P, N, C, T = [], [], [], []; vs = []; n0 = 0
        for o in ob:
            q = o.copy(); q.data = o.data.copy(); sc.collection.objects.link(q); bpy.context.view_layer.objects.active = q; [s.select_set(False) for s in sc.objects]; q.select_set(True); bpy.ops.object.convert(target='MESH')
            w = q.modifiers.new('w', 'WELD'); w.merge_threshold = 1e-4; k = len(o.data.polygons) / 56931; d = q.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, cil / 56931 * (1.0 if jm == 'dal' else {'Statue_Liberty_MAT_0': 1.35}.get(o.name, .85))); bpy.ops.object.modifier_apply(modifier='w'); bpy.ops.object.modifier_apply(modifier='d'); me = q.data; me.calc_loop_triangles()
            v = np.array([q.matrix_world @ a.co for a in me.vertices]); t = np.array([a.vertices for a in me.loop_triangles]); l = np.array([a.loops for a in me.loop_triangles]); uv = np.empty(len(me.loops) * 2, 'f4'); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)
            im = [n.image for n in me.materials[0].node_tree.nodes if n.type == 'TEX_IMAGE' and any(k.to_socket.name == 'Base Color' for k in n.outputs[0].links)]; im = im or [n.image for n in me.materials[0].node_tree.nodes if n.type == 'TEX_IMAGE']; I = im[0]; W, H = I.size; px = np.empty(W * H * 4, 'f4'); I.pixels.foreach_get(px); px = px.reshape(H, W, 4)[..., :3]
            s = 8; px = px[:H // s * s, :W // s * s].reshape(H // s, s, W // s, s, 3).mean((1, 3)); u = uv[l]; x = np.clip((u[..., 0] % 1) * px.shape[1], 0, px.shape[1] - 1).astype(int); y = np.clip((u[..., 1] % 1) * px.shape[0], 0, px.shape[0] - 1).astype(int); c = px[y, x]; c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
            nn = np.zeros_like(v); g = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); [np.add.at(nn, t[:, i], g) for i in range(3)]; nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); f = g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9); m = nn[t]; ost = (m * f[:, None]).sum(-1) < .45; m = np.where(ost[..., None], f[:, None], m)
            P.append(v[t]); N.append(m); C.append(c); sc.collection.objects.unlink(q); vs.append(np.full(len(t), ob.index(o)))
        P, N, C, S = map(np.concatenate, (P, N, C, vs))
        # zastínění paprsky po vrcholech
        from mathutils.bvhtree import BVHTree; from mathutils import Vector
        pl = P.reshape(-1, 3); b = BVHTree.FromPolygons(pl.tolist(), np.arange(len(pl)).reshape(-1, 3).tolist()); U, iv = np.unique(np.round(np.c_[pl, N.reshape(-1, 3)], 2), axis=0, return_inverse=True); rg = np.random.default_rng(1); R = rg.normal(size=(40, 3)); R /= np.linalg.norm(R, axis=1, keepdims=True); ao = np.empty(len(U))
        for i, q in enumerate(U):
            n = q[3:]; d = R + n * 1.02; d /= np.linalg.norm(d, axis=1, keepdims=True); o = Vector(q[:3] + n * .06); ao[i] = np.mean([b.ray_cast(o, Vector(e), 7.)[0] is None for e in d])
        ao = ao[iv.ravel()].reshape(-1, 3); out.update({f'{jm}_P': P, f'{jm}_N': N, f'{jm}_C': C, f'{jm}_AO': ao, f'{jm}_S': S}); print(jm, len(P), 'AO', ao.mean(), P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0), [o.name for o in ob], C.reshape(-1, 3).mean(0))
    np.savez_compressed(vys, **out)
if len(sys.argv) > 2 and sys.argv[1] == 'priprav': priprav(*sys.argv[2:4]); sys.exit()
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = -5033.07, 6190.05; RP = math.radians(27.4 + 29.237); PX, PZ = 0.0, 0.0     # podstavec
HVEZDA = Polygon([(-47.2, 13.3), (-32.9, 21.1), (-34, 36.2), (-17.9, 31.7), (-13.6, 46.9), (-1.3, 37.9), (15.8, 46.9), (20.8, 31), (46.1, 23.4), (38.1, -.6), (48.4, -13.7), (30.8, -22.6), (30.7, -38.1), (15.4, -32.6), (10.2, -47.4), (-.7, -38.7), (-14.9, -46.5), (-22.9, -31.9), (-38, -32), (-34, -21.1), (-36.6, -15.8), (-47.7, -12.4), (-38.6, -1.1)])
ZU = (srgb('#b3a48c'), .88, 0.); ZS = (srgb('#978a75'), .9, 0.); STIN = (srgb('#3b352c'), .95, 0.); TRAVA = (srgb('#5f6b3a'), .95, 0.); BET = (srgb('#a9a190'), .9, 0.); SV = A(1., .9, .74)
def ctverec(m, y0, y1, a0, a1, mat, vrch=True):
    for k in range(4):
        C, S = round(math.cos(k * math.pi / 2)), round(math.sin(k * math.pi / 2)); n = A(C, 0, S); t = A(S, 0, -C)   # t = doprava zvenku
        m.quad('pevne', n * a0 - t * a0 + UP * y0, n * a0 + t * a0 + UP * y0, n * a1 + t * a1 + UP * y1, n * a1 - t * a1 + UP * y1, np.array([[-a0, y0], [a0, y0], [a1, y1], [-a1, y1]])[None], mat[0], mat[1:])
    if vrch: m.deska(sbox(-a1, -a1, a1, a1), y1, mat)
def podstavec(m, dal):
    """Místní osy: strany podél x a z."""
    c = affinity.rotate(affinity.translate(HVEZDA, .25, .2), math.radians(-27.4), (0, 0), use_radians=True)
    m.plast(c, 0, 8.6, ZU); m.deska(c, 8.6 if dal else 7.6, TRAVA)
    if not dal:
        m.plast(c.buffer(.35, join_style='mitre'), 7.5, 8.0, ZS); v = c.buffer(-1.4, join_style='mitre'); m.deska(c.difference(v), 8.6, ZU); g = np.asarray(shapely.geometry.polygon.orient(v, 1).exterior.coords); m.stena(g, 7.6, 8.6, ZU, uzavrena=True)
        m.deska(sbox(-23.5, -23.5, 23.5, 23.5), 7.75, BET); m.plast(sbox(-23.5, -23.5, 23.5, 23.5), 7.6, 7.75, BET)
        # stupňovitý základ
        for i in range(9): a = 20.4 - i * .78; ctverec(m, 7.75 + i * .75, 7.75 + (i + 1) * .75, a, a, BET)
    else: ctverec(m, 8.6, 14.5, 20.4, 13.6, BET)
    ctverec(m, 14.4, 18.4, 12.9, 12.7, ZU)
    if not dal: ctverec(m, 18.0, 18.7, 13.1, 13.1, ZS)
    ctverec(m, 18.4, 27.2, 9.75, 9.2, ZU, dal)
    # bosáž: vystupující řady
    if not dal:
        for y in np.arange(18.9, 26.4, 1.25): a = 9.75 - (y - 18.4) / 8.8 * .55; ctverec(m, y, y + 1.0, a + .22, a + .2, ZU)
        ctverec(m, 26.6, 27.6, 9.9, 10.1, ZS); 
        for k in range(4):   # terče na pásu
            C, S = round(math.cos(k * math.pi / 2)), round(math.sin(k * math.pi / 2)); n = A(C, 0, S); t = A(S, 0, -C)
            for j in range(10): p = n * 9.55 + t * (-7.9 + j * 1.755) + UP * 29.0; m.pruty(p, p + n * .25, 1.15, 1.15, ZS, konce=True, strany=8)
            # vstup
            m.pruty(n * 9.6 + UP * 20.6, n * 10.2 + UP * 20.6, 3.6, 4.4, ZS, konce=True); m.quad('pevne', *[n * 10.22 + t * x + UP * y for x, y in ((-1.2, 18.7), (1.2, 18.7), (1.2, 22), (-1.2, 22))], None, STIN[0], STIN[1:])
        ctverec(m, 27.6, 30.2, 9.4, 9.2, ZU); ctverec(m, 30.2, 30.8, 9.6, 9.6, ZS)
    else: ctverec(m, 27.2, 30.8, 9.4, 9.4, ZU)
    a0, a1 = 8.7, 7.9; y0, y1 = 30.8, 42.6
    if dal: ctverec(m, y0, y1, a0, a1, ZU); [m.quad('pevne', *[n * 8.6 + t * x + UP * y for x, y in ((-4, 33), (4, 33), (4, 40), (-4, 40))], None, STIN[0], STIN[1:]) for n, t in ((A(1, 0, 0), A(0, 0, -1)), (A(0, 0, 1), A(1, 0, 0)), (A(-1, 0, 0), A(0, 0, 1)), (A(0, 0, -1), A(-1, 0, 0)))]
    else:
        ctverec(m, y0, y1, 6.6, 6.4, STIN, False)
        for k in range(4):
            C, S = round(math.cos(k * math.pi / 2)), round(math.sin(k * math.pi / 2)); n = A(C, 0, S); t = A(S, 0, -C); f = lambda y: a0 + (a1 - a0) * (y - y0) / (y1 - y0)
            steny = Polygon([(-a0, y0), (a0, y0), (a1, y1), (-a1, y1)]).difference(sbox(-4.3, 32.6, 4.3, 40.2)); m.vytlac(steny, n * 6.6, t, UP, 0, 1.3 + .0, ZU)
            for x in (-4.0, -1.35, 1.35, 4.0): p = n * 7.3 + t * x; m.kvadr(p + UP * 36.1, (1.0, 7.0, 1.0), ZU, vynech='tb'); m.kvadr(p + UP * 39.6, (1.35, .7, 1.35), ZS); m.kvadr(p + UP * 32.9, (1.3, .6, 1.3), ZS)
            m.pruty(n * 7.3 - t * 4.2 + UP * 33.6, n * 7.3 + t * 4.2 + UP * 33.6, .3, 1.0, ZU)
            for sg in (-1, 1): m.kvadr(n * (f(36.5) + .1) + t * sg * 6.2 + UP * 36.5, (1.9 if S else .7, 11.2, 1.9 if C else .7) if False else ((.7, 11.2, 2.0) if C else (2.0, 11.2, .7)), ZU)
            for y in np.arange(31.6, 42, 1.3):
                for sg in (-1, 1): m.quad('pevne', *[n * (f(y) + .32) + t * (sg * 7.0 + x) + UP * (y + h) for x, h in ((-1.3, 0), (1.3, 0), (1.3, .12), (-1.3, .12))], None, ZS[0], ZS[1:])
            m.pasek(n * 6.75 - t * 4 + UP * 39.4, n * 6.75 + t * 4 + UP * 39.4, n, .5, SV, .6)
    for y, h, a in ((42.6, .7, 8.5), (43.3, 1.0, 8.1), (44.3, .8, 9.0), (45.1, .5, 9.4)) if not dal else ((42.6, 3., 9.1),): ctverec(m, y, y + h, a, a, ZS if h < .75 else ZU); (m.deska(sbox(-a, -a, a, a), y, ZS, True))
    if not dal:
        for k in range(4):
            C, S = round(math.cos(k * math.pi / 2)), round(math.sin(k * math.pi / 2)); n = A(C, 0, S); t = A(S, 0, -C); m.pruty(n * 9.2 - t * 9.3 + UP * 46.3, n * 9.2 + t * 9.3 + UP * 46.3, .3, 1.3, ZU, konce=True)
            for x in np.linspace(-7, 7, 8): m.pruty(n * 8.7 + t * x + UP * 43.8, n * 9.0 + t * x + UP * 43.8, .6, .8, ZS, konce=True)
    ctverec(m, 45.4, 47.1, 6.6, 6.4, ZU)
def stavba(d, dal=False):
    m = Model('socha_svobody'); podstavec(m, dal); q = np.load(d); j = 'dal' if dal else 'blizko'; P, N, C, AO, S = (q[f'{j}_{k}'] for k in ('P', 'N', 'C', 'AO', 'S'))
    if dal:   # do dálky: bez řetězů u nohou, tenká deska v ruce z obou stran
        zz = P[..., 2]; k = ~((zz > 37.2) & (zz < 37.8)).all(1); P, N, C, AO, S = (v[k] for v in (P, N, C, AO, S)); o = (P[..., 1].mean(1) > 4.6) & (P[..., 2].mean(1) > 52) & (P[..., 2].mean(1) < 64); P, N, C, AO, S = (np.r_[v, (v[o][:, ::-1] if v.ndim > 1 else v[o]) * g] for v, g in ((P, 1), (N, -1), (C, 1), (AO, 1), (S, 1)))
    # z = nahoru, čelem k -x+? -> otočení řeší CELO; do os y nahoru
    P = np.stack([P[..., 0], P[..., 2], -P[..., 1]], -1); N = np.stack([N[..., 0], N[..., 2], -N[..., 1]], -1); dol = q['blizko_P'][..., 2].min(); hor = q['blizko_P'][..., 2].max(); s = 46.05 / (hor - dol); z = P[..., 1] < dol + 3 if not dal else np.zeros(P.shape[:2], bool)
    bl = q['blizko_P'].reshape(-1, 3); pa = bl[bl[:, 2] < dol + 4]; cx, cz = (pa[:, 0].min() + pa[:, 0].max()) / 2, -(pa[:, 1].min() + pa[:, 1].max()) / 2; P = (P - A(cx, dol, cz)) * s; a = CELO; R = lambda v: np.stack([v[..., 0] * math.cos(a) - v[..., 2] * math.sin(a), v[..., 1], v[..., 0] * math.sin(a) + v[..., 2] * math.cos(a)], -1); P, N = R(P), R(N); P[..., 1] += 47.0 - .5 * dal
    zlato = (C[..., 0] > C[..., 1] * 1.25) & (P[..., 1] > 88); pat = np.clip(C, 0, 1); lum = pat.mean(-1, keepdims=True) / pat[~zlato].mean(); med = srgb('#7fa693') * .93; col = med * np.clip(lum, .35, 1.6) ** .8 * (.42 + .58 * AO[..., None]); col = np.where(zlato[..., None], srgb('#e0a63a'), col); uv2 = np.where(zlato[..., None], A(.3, 1.), A(.62, .15))
    pl = zlato.all(1); m.tri('pevne', P[~pl], P[~pl][..., [0, 1]], col[~pl], uv2[~pl], N[~pl])
    if pl.any(): m.tri('pevne', P[pl], P[pl][..., [0, 1]], col[pl], uv2[pl], N[pl]); c = P[pl].reshape(-1, 3); st = (c.min(0) + c.max(0)) / 2; m.tri('svetlo', (P[pl] - st) * .94 + st + N[pl] * .16, None, A(1, .6, .16), (.5, 0), N[pl]) if not dal else m.bod(st, 1.6, A(1, .74, .3), .9)
    if not dal:   # okna v koruně: tmavá místa textury svítí
        o = (pat.mean(-1).mean(1) < .06) & (P[..., 1].mean(1) > 79) & (P[..., 1].mean(1) < 83.5); print('okna koruny', o.sum()); m.tri('svetlo', P[o] + N[o].mean(1, keepdims=True) * .07, None, TEPLA, (.7, 0), N[o])
    return m, P
CELO = 0.
def uloz(d):
    global CELO
    for dal in (False, True):
        m, P = stavba(d, dal)
        if not dal:   # okna koruny
            h = P.reshape(-1, 3); k = h[(h[:, 1] > 76) & (h[:, 1] < 84)]; print('hlava', k.min(0), k.max(0))
        m.otoc(RP); m.uloz('socha_svobody' + ('_dal' if dal else ''))
if __name__ == '__main__':
    uloz(sys.argv[1]); K = [krabice(HVEZDA.buffer(-3).minimum_rotated_rectangle.buffer(-4), 0, 9), krab(0, 0, 30, 30, RP, 9, 15), krab(0, 0, 19, 19, RP, 15, 47), krab(0, 0, 11, 11, RP, 47, 72), krab(0, 0, 6, 6, RP, 72, 84)]
    zapis('socha_svobody', 'newyork', 'Socha Svobody', WX, WZ, 93, ['901ab1bd-6c20-4da2-b411-e1141adcfa9c'], K)
