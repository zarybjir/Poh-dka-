#!/usr/bin/env python3
"""Atlas rozsvícených místností za okny -> game/textures/city/pokoje.webp (2048², 4×4 po 512; viz ROZHRANI.md)

Skutečné vybavené pokoje (modely Poly Haven CC0 + vlastní kancelářský nábytek) spočítané v Blender Cycles.
Kamera stojí v ose místnosti ve vzdálenosti její hloubky před rovinou okna: rovina okna = okraj dlaždice,
zadní stěna = prostřední polovina. Poměry stran místnosti se při zmenšení na čtverec normalizují na 1:1:1.

  python pokoje.py 0 1 2 …    jednotlivé pokoje (0–15)
  python pokoje.py stahni     modely nábytku
  python pokoje.py atlas      složení atlasu
"""
import sys, os, math, random, glob
import numpy as np
PRACE = os.environ.get('FASADY_PRACE', '/tmp/claude-0/s/607502375828/scratchpad/mesto/fasady_work')
VEN = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/textures/city'))
VZORKY = int(os.environ.get('VZORKY', 160)); SIR = int(os.environ.get('SIRKA', 800))

def cerne(T):
    """barva záření podle teploty při vyvážení bílé 4900 K, jak by ji zachytil fotoaparát (lineární sRGB, jas 1)"""
    c = _cerne(T) / _cerne(4900); return c / (c @ [.2126, .7152, .0722])
def _cerne(T):
    t = T / 100.; r = 255 if t <= 66 else 329.7 * (t - 60) ** -.1332; g = 99.47 * math.log(t) - 161.1 if t <= 66 else 288.1 * (t - 60) ** -.0755; b = 255 if t >= 66 else (0 if t <= 19 else 138.5 * math.log(t - 10) - 305)
    c = (np.clip([r, g, b], 0, 255) / 255) ** 2.2; return c / (c @ [.2126, .7152, .0722])

class Pokoj:
    def __init__(s, W, H, D, seed):
        import bpy; s.bpy = bpy; bpy.ops.wm.read_factory_settings(use_empty=True); s.W, s.H, s.D = W, H, D; s.sc = bpy.context.scene; s.rg = random.Random(seed); s.mats = {}; s.mod = {}
        w = bpy.data.worlds.new('w'); s.sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.010, .014, .025, 1)
    def mat(s, barva=(.5, .5, .5), tex=None, m=1.0, r=.6, met=0, e=0, rot=0, sat=1.0, sklo=False, rel=.3):
        k = (tuple(np.round(barva, 4)), tex, m, r, met, e, rot, sat, sklo)
        if k in s.mats: return s.mats[k]
        b = s.bpy; M = b.data.materials.new('m'); M.use_nodes = True; n = M.node_tree.nodes; l = M.node_tree.links; p = n['Principled BSDF']; p.inputs['Base Color'].default_value = (*barva, 1); p.inputs['Roughness'].default_value = r; p.inputs['Metallic'].default_value = met
        if e: p.inputs['Emission Color'].default_value = (*barva, 1); p.inputs['Emission Strength'].default_value = e
        if sklo: p.inputs['Transmission Weight'].default_value = 1; p.inputs['IOR'].default_value = 1.05
        if tex:
            f = f'{PRACE}/dl/{tex}/{tex}_1K-JPG_Color.jpg'; im = b.data.images.load(f, check_existing=True); px = np.array(im.pixels[:], np.float32).reshape(-1, 4)[::97, :3]; mean = np.where(px < .04045, px / 12.92, ((px + .055) / 1.055) ** 2.4).mean(0)
            tc = n.new('ShaderNodeTexCoord'); mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1 / m,) * 3; mp.inputs['Rotation'].default_value = (0, 0, math.radians(rot)); l.new(tc.outputs['Object'], mp.inputs[0])
            def I(im, cs=True):
                t = n.new('ShaderNodeTexImage'); t.image = im; t.projection = 'BOX'; t.projection_blend = .1; l.new(mp.outputs[0], t.inputs[0])
                if not cs: im.colorspace_settings.name = 'Non-Color'
                return t
            t = I(im); mx = n.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs['Factor'].default_value = 1; l.new(t.outputs[0], mx.inputs['A']); g = np.array(barva) / np.maximum(mean, .01); mx.inputs['B'].default_value = (*g, 1); mx.clamp_result = False; l.new(mx.outputs['Result'], p.inputs['Base Color'])
            d = b.data.images.load(f.replace('Color', 'Displacement'), check_existing=True); q = I(d, False); bu = n.new('ShaderNodeBump'); bu.inputs['Strength'].default_value = rel; bu.inputs['Distance'].default_value = .01; l.new(q.outputs[0], bu.inputs['Height']); l.new(bu.outputs[0], p.inputs['Normal'])
        s.mats[k] = M; return M
    def box(s, x0, x1, y0, y1, z0, z1, mat, bev=0.0, rz=0, stred=None):
        b = s.bpy; me = b.data.meshes.new('b'); c = np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]); h = np.array([x1 - x0, y1 - y0, z1 - z0]) / 2
        v = [(sx * h[0], sy * h[1], sz * h[2]) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]; me.from_pydata(v, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]); o = b.data.objects.new('b', me); s.sc.collection.objects.link(o); o.data.materials.append(mat)
        if stred is not None and rz: a = math.radians(rz); d = c[:2] - stred; c[0] = stred[0] + d[0] * math.cos(a) - d[1] * math.sin(a); c[1] = stred[1] + d[0] * math.sin(a) + d[1] * math.cos(a)
        o.location = c; o.rotation_euler[2] = math.radians(rz)
        if bev: m = o.modifiers.new('v', 'BEVEL'); m.width = min(bev, h.min() * .95); m.segments = 3
        return o
    def valec(s, x, y, z0, z1, r, mat, r2=None):
        b = s.bpy; b.ops.mesh.primitive_cone_add(vertices=40, radius1=r, radius2=r if r2 is None else r2, depth=z1 - z0, location=(x, y, (z0 + z1) / 2)); o = b.context.object; o.data.materials.append(mat); b.ops.object.shade_auto_smooth(angle=.6); return o
    def model(s, name, x, y, z=0, rz=0, k=1.0, stena=False):
        """model Poly Haven; střed půdorysu na x,y, spodek na z; stena: záda k y"""
        b = s.bpy
        if name not in s.mod:
            old = set(b.data.objects); b.ops.import_scene.gltf(filepath=f'{PRACE}/mod/{name}/{name}.gltf'); new = [o for o in b.data.objects if o not in old]; b.context.view_layer.update(); me = [o for o in new if o.type == 'MESH']
            P = np.array([o.matrix_world @ v.co for o in me for v in o.data.vertices]); s.mod[name] = ([(o.data, o.matrix_world.copy()) for o in me], P.min(0), P.max(0))
            for o in new: b.data.objects.remove(o)
        from mathutils import Matrix
        L, lo, hi = s.mod[name]; c = (lo + hi) / 2
        T = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, 'Z') @ Matrix.Scale(k, 4) @ Matrix.Translation((-c[0], -(hi[1] if stena else c[1]), -lo[2]))
        for d, m in L: o = b.data.objects.new(name, d); s.sc.collection.objects.link(o); o.matrix_world = T @ m
        return (hi - lo) * k
    def svetlo(s, x, y, z, sx, sy, W, T, dolu=True, viditelne=False, rot=None):
        b = s.bpy; L = b.data.lights.new('l', 'AREA'); L.shape = 'RECTANGLE'; L.size = sx; L.size_y = sy; L.energy = W; L.color = cerne(T); o = b.data.objects.new('l', L); s.sc.collection.objects.link(o); o.location = (x, y, z); o.visible_camera = viditelne
        if rot: o.rotation_euler = rot
        return o
    def bod(s, x, y, z, W, T, r=.05): b = s.bpy; L = b.data.lights.new('p', 'POINT'); L.energy = W; L.color = cerne(T); L.shadow_soft_size = r; o = b.data.objects.new('p', L); s.sc.collection.objects.link(o); o.location = (x, y, z)
    # ---- skořepina
    def steny(s, zed, podlaha, strop, zadni=None, sokl=(.5, .5, .48)):
        W, H, D = s.W, s.H, s.D; t = .1; s.box(-W / 2, W / 2, -.12, D, -t, 0, podlaha); s.box(-W / 2, W / 2, -.12, D, H, H + t, strop); s.box(-W / 2 - t, -W / 2, -.12, D, -t, H + t, zed); s.box(W / 2, W / 2 + t, -.12, D, -t, H + t, zed); s.box(-W / 2 - t, W / 2 + t, D, D + t, -t, H + t, zadni or zed)
        if sokl: m = s.mat(sokl, r=.5); s.box(-W / 2, W / 2, D - .015, D, 0, .09, m); s.box(-W / 2, -W / 2 + .015, 0, D, 0, .09, m); s.box(W / 2 - .015, W / 2, 0, D, 0, .09, m)
    def podhled(s, T, panely, P=38, r=.6, e=5.0):
        """kazetový podhled 60×60 se svítícími panely [(i, j, délka v kazetách)]"""
        nx, ny = max(1, round(s.W / r)), max(1, round(s.D / r)); rx, ry = s.W / nx, s.D / ny; m = s.mat((.72, .72, .70), 'Plaster001', .7, .9); k = s.mat((.78, .78, .77), r=.4); z = s.H
        for i in range(nx):
            for j in range(ny): s.box(-s.W / 2 + i * rx + .012, -s.W / 2 + (i + 1) * rx - .012, j * ry + .012, (j + 1) * ry - .012, z - .035, z - .005, m, .003)
        for i in range(nx + 1): x = -s.W / 2 + i * rx; s.box(max(x - .012, -s.W / 2), min(x + .012, s.W / 2), 0, s.D, z - .028, z - .01, k)
        for j in range(ny + 1): s.box(-s.W / 2, s.W / 2, max(j * ry - .012, 0), min(j * ry + .012, s.D), z - .028, z - .01, k)
        em = s.mat(tuple(cerne(T) * .82), e=e, r=.5); ra = s.mat((.8, .8, .8), r=.3, met=.5)
        for i, j, n in panely:
            x0, y0 = -s.W / 2 + i * rx, j * ry; s.box(x0 + .015, x0 + rx - .015, y0 + .015, y0 + n * ry - .015, z - .044, z - .03, ra); s.box(x0 + .05, x0 + rx - .05, y0 + .05, y0 + n * ry - .05, z - .048, z - .04, em); s.svetlo(x0 + rx / 2, y0 + n * ry / 2, z - .052, rx - .1, n * ry - .1, P * n, T)
    # ---- kancelářské vybavení
    def monitor(s, x, y, z, rz=0, w=.55, sviti=1, barva=None):
        c = np.array([x, y]); k = s.mat((.02, .02, .022), r=.35); s.box(x - w / 2, x + w / 2, y - .015, y + .015, z + .14, z + .14 + w * .58, k, .006, rz, c); s.box(x - .02, x + .02, y + .015, y + .045, z, z + .32, k, 0, rz, c); s.box(x - .12, x + .12, y - .07, y + .10, z, z + .012, k, .004, rz, c)
        if sviti:   # obsah obrazovky na přední straně (-y)
            rg = s.rg; bg = barva or rg.choice([(.75, .78, .82), (.08, .12, .22), (.85, .85, .83), (.10, .10, .12)]); s.box(x - w / 2 + .012, x + w / 2 - .012, y - .0165, y - .0155, z + .152, z + .128 + w * .58, s.mat(bg, e=1.0 * sviti), 0, rz, c); t0 = z + .16; h = w * .58 - .04; tm = sum(bg) < 1
            for _ in range(11):
                a = x + rg.uniform(-w / 2 + .03, w / 2 - .25); b0 = rg.uniform(t0, t0 + h - .02); s.box(a, a + rg.uniform(.05, .22), y - .0175, y - .0168, b0, b0 + rg.uniform(.005, .035), s.mat(rg.choice([(.25, .55, .9), (.9, .5, .15), (.3, .7, .4), (.6, .62, .65)] if tm else [(.2, .25, .35), (.15, .4, .75), (.7, .3, .2), (.55, .57, .6)]), e=.9 * sviti), 0, rz, c) if not rz else None
    def stul(s, x, y, rz=0, w=1.4, d=.7, deska=(.62, .60, .56), monitory=1, sviti=1, nohy=(.55, .56, .57), z=.73, tex=None):
        """stůl; pracovník sedí na straně +y při rz=0 (monitor zády k oknu), rz=180 obrazovka k oknu"""
        c = np.array([x, y]); D = s.mat(deska, tex, 1.2, .35); N = s.mat(nohy, r=.35, met=.7); a = lambda *q, **k: s.box(*q, rz=rz, stred=c, **k); a(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z, z + .028, D, bev=.004)
        for sx in (-1, 1):
            q = x + sx * (w / 2 - .05); a(q - .02, q + .02, y - d / 2 + .04, y + d / 2 - .04, z - .04, z, N); a(q - .02, q + .02, y - d / 2 + .05, y - d / 2 + .09, 0, z, N); a(q - .02, q + .02, y + d / 2 - .09, y + d / 2 - .05, 0, z, N)
        a(x + w / 2 - .50, x + w / 2 - .10, y - d / 2 + .08, y + d / 2 - .04, .04, .56, s.mat((.45, .45, .44), r=.4, met=.2), bev=.008)
        rr = math.radians(rz)
        for i in range(monitory):
            ox = (i - (monitory - 1) / 2) * .60 - .08; oy = -.16; mx = x + ox * math.cos(rr) - oy * math.sin(rr); my = y + ox * math.sin(rr) + oy * math.cos(rr); s.monitor(mx, my, z + .028, rz + 180 if rz == 0 else 0, sviti=sviti)
        a(x - .30, x + .12, y + .08, y + .21, z + .028, z + .045, s.mat((.05, .05, .055), r=.5), bev=.004); a(x + .20, x + .26, y + .10, y + .20, z + .028, z + .05, s.mat((.05, .05, .055), r=.4), bev=.01)
        for _ in range(s.rg.randint(1, 3)): px = x + s.rg.uniform(-w / 2 + .15, -w / 2 + .3) if s.rg.random() < .6 else x + w / 2 - .22; a(px - .105, px + .105, y - .05, y + .24, z + .029, z + .029 + s.rg.uniform(.004, .06), s.mat(s.rg.choice([(.78, .78, .75), (.7, .66, .5), (.25, .35, .5)]), r=.7))
        if s.rg.random() < .6: hx = x + s.rg.choice((-1, 1)) * w * .36; s.valec(*(c + [((hx - x) * math.cos(rr)), (hx - x) * math.sin(rr)]), z + .028, z + .12, .038, s.mat(s.rg.choice([(.7, .7, .68), (.08, .2, .35), (.5, .1, .08)]), r=.3))
    def zidle(s, x, y, rz=0, barva=(.10, .105, .115)):
        c = np.array([x, y]); M = s.mat(barva, 'Fabric030', .3, .85); K = s.mat((.05, .05, .05), r=.4, met=.3); a = lambda *q, **k: s.box(*q, rz=rz, stred=c, **k); a(x - .24, x + .24, y - .23, y + .23, .44, .52, M, bev=.035); a(x - .22, x + .22, y + .20, y + .26, .60, 1.06, M, bev=.028); a(x - .03, x + .03, y + .24, y + .28, .46, .8, K); s.valec(x, y, .09, .44, .028, K)
        for i in range(5): t = rz + i * 72; s.box(x, x + .29, y - .02, y + .02, .055, .09, K, .008, t, c); q = math.radians(t); s.valec(x + .28 * math.cos(q), y + .28 * math.sin(q), 0, .055, .028, K)
        for sx in (-1, 1): a(x + sx * .27 - .025, x + sx * .27 + .025, y - .12, y + .14, .66, .69, K, bev=.01); a(x + sx * .27 - .012, x + sx * .27 + .012, y - .02, y + .02, .48, .67, K)
    def paravan(s, x0, x1, y0, y1, h, barva=(.30, .33, .36)): M = s.mat(barva, 'Fabric045', .5, .9); s.box(x0, x1, y0, y1, .06, h, M, .008); s.box(x0 - .01, x1 + .01, y0 - .01, y1 + .01, h, h + .025, s.mat((.55, .55, .55), r=.35, met=.6), .004)
    def police(s, x0, x1, y0, y1, z0, z1, n, mat, plne=.8, sanony=False, smer='y'):
        """regál s knihami / šanony; otevřený k -y (smer y) nebo do strany (smer x: +1 / -1)"""
        t = .022; s.box(x0, x1, y0, y1, z0, z0 + t, mat); s.box(x0, x1, y0, y1, z1 - t, z1, mat); rg = s.rg
        if smer == 'y':
            s.box(x0, x0 + t, y0, y1, z0, z1, mat); s.box(x1 - t, x1, y0, y1, z0, z1, mat); s.box(x0, x1, y1 - .01, y1, z0, z1, mat); u0, u1 = x0 + t, x1 - t
        else: s.box(x0, x1, y0, y0 + t, z0, z1, mat); s.box(x0, x1, y1 - t, y1, z0, z1, mat); xx = x0 if smer > 0 else x1 - .01; s.box(xx, xx + .01, y0, y1, z0, z1, mat); u0, u1 = y0 + t, y1 - t
        h = (z1 - z0) / n; pal = [(.35, .07, .05), (.06, .12, .22), (.55, .50, .38), (.05, .16, .10), (.62, .60, .56), (.10, .08, .07), (.45, .25, .08), (.2, .2, .22)] if not sanony else [(.05, .06, .07), (.08, .15, .32), (.6, .6, .58), (.35, .06, .05), (.5, .5, .5)]
        for k in range(n):
            z = z0 + k * h; 
            if k: (s.box(x0, x1, y0, y1, z, z + t, mat))
            u = u0 + rg.uniform(0, .1); kon = u0 + (u1 - u0) * (1 if rg.random() < plne else rg.uniform(.3, .7))
            while u < kon - .08:
                w = rg.uniform(.02, .055) if not sanony else .075; hh = min(h - t - .02, rg.uniform(.19, .30) if not sanony else .31); d = rg.uniform(.15, .22); m = s.mat(rg.choice(pal), r=.6)
                if smer == 'y': s.box(u, u + w - .003, max(y1 - .02 - d, y0), y1 - .02, z + t, z + t + hh, m)
                elif smer > 0: s.box(x0 + .02, min(x0 + .02 + d, x1), u, u + w - .003, z + t, z + t + hh, m)
                else: s.box(max(x1 - .02 - d, x0), x1 - .02, u, u + w - .003, z + t, z + t + hh, m)
                u += w
                if rg.random() < .06: u += rg.uniform(.05, .22)
    def dvere(s, xc, w=.9, h=2.1, mat=None, y=None, sklo=False):
        y = y or s.D; r = s.mat((.6, .59, .56), r=.4); s.box(xc - w / 2 - .06, xc + w / 2 + .06, y - .035, y, 0, h + .06, r); s.box(xc - w / 2, xc + w / 2, y - .045, y - .02, .005, h, mat or s.mat((.27, .17, .10), r=.35)); s.valec(xc + w / 2 - .08, y - .09, 1.0, 1.02, .022, s.mat((.7, .7, .7), r=.25, met=1)); s.box(xc + w / 2 - .18, xc + w / 2 - .06, y - .10, y - .085, 1.0, 1.02, s.mat((.7, .7, .7), r=.25, met=1), .004)
    def lampa_stojaci(s, x, y, T=2700, P=22, h=1.55, r=.21):
        k = s.mat((.08, .07, .06), r=.35, met=.8); s.valec(x, y, 0, .03, .14, k); s.valec(x, y, .03, h, .012, k); s.valec(x, y, h, h + .27, r, s.mat(tuple(cerne(T) * .62), e=1.6, r=.8), r * .72); s.bod(x, y, h + .32, P * .5, T, .08); s.bod(x, y, h - .06, P * .5, T, .08)
    def lampicka(s, x, y, z, T=2700, P=9, r=.14):
        k = s.mat((.35, .28, .2), r=.3); s.valec(x, y, z, z + .22, .055, k, .03); s.valec(x, y, z + .23, z + .43, r, s.mat(tuple(cerne(T) * .62), e=1.8, r=.8), r * .7); s.bod(x, y, z + .47, P * .5, T, .05); s.bod(x, y, z + .2, P * .5, T, .05)
    def koberec(s, x0, x1, y0, y1, barva, tex='Carpet015'): s.box(x0, x1, y0, y1, 0, .014, s.mat(barva, tex, .8, .95), .004)
    def zavesy(s, barva=(.45, .42, .36), hl=.30):
        """závěsy po stranách okna (uvnitř místnosti)"""
        import bmesh; b = s.bpy
        for sg in (-1, 1):
            me = b.data.meshes.new('z'); V = []; F = []; n = 60
            for i in range(n + 1): u = i / n; x = sg * (s.W / 2 - .02 - u * hl); y = .10 + .035 * math.sin(u * 40); V += [(x, y, .02), (x, y, s.H - .06)]
            F = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)]; me.from_pydata(V, [], F); o = b.data.objects.new('z', me); s.sc.collection.objects.link(o); 
            M = b.data.materials.new('zaves'); M.use_nodes = True; nt = M.node_tree; nt.nodes.clear(); O = nt.nodes.new('ShaderNodeOutputMaterial'); mx = nt.nodes.new('ShaderNodeMixShader'); mx.inputs[0].default_value = .5
            for j, tp in enumerate(('ShaderNodeBsdfDiffuse', 'ShaderNodeBsdfTranslucent')): q = nt.nodes.new(tp); q.inputs[0].default_value = (*(min(1, v * (1 + .5 * j)) for v in barva), 1); nt.links.new(q.outputs[0], mx.inputs[1 + j])
            nt.links.new(mx.outputs[0], O.inputs[0]); me.materials.append(M)
    def obraz(s, x, z, w, h, y=None, barvy=None):
        y = y or s.D; rg = s.rg; s.box(x - w / 2, x + w / 2, y - .03, y, z - h / 2, z + h / 2, s.mat((.05, .045, .04), r=.4), .004); s.box(x - w / 2 + .03, x + w / 2 - .03, y - .034, y - .03, z - h / 2 + .03, z + h / 2 - .03, s.mat((.68, .66, .60), r=.8)); B = barvy or [(.08, .18, .28), (.55, .25, .10), (.65, .50, .20), (.15, .25, .15)]
        for i in range(9): a = rg.uniform(x - w * .36, x + w * .2); c = rg.uniform(z - h * .36, z + h * .2); s.box(a, a + rg.uniform(.08, .2) * w, y - .036 - i * .0003, y - .034, c, c + rg.uniform(.08, .28) * h, s.mat(rg.choice(B), r=.8))
    # ---- výpočet
    def render(s, i, jas=.20):
        b = s.bpy; sc = s.sc; c = b.data.cameras.new('c'); o = b.data.objects.new('c', c); sc.collection.objects.link(o); sc.camera = o; o.location = (0, -s.D, s.H / 2); o.rotation_euler = (math.pi / 2, 0, 0); c.sensor_fit = 'HORIZONTAL'; c.sensor_width = 36; c.lens = 36 * s.D / s.W; c.clip_start = s.D * .5
        sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = VZORKY; sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = .02; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 6; sc.cycles.diffuse_bounces = 4; sc.cycles.sample_clamp_indirect = 4; sc.cycles.caustics_reflective = False; sc.cycles.caustics_refractive = False
        sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('VLAKEN', 2)); sc.render.resolution_x = SIR; sc.render.resolution_y = round(SIR * s.H / s.W); sc.render.resolution_percentage = 100; f = f'{PRACE}/pokoj_{i:02d}.exr'; sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_depth = '16'; sc.render.filepath = f; sc.view_settings.view_transform = 'Standard'
        b.ops.render.render(write_still=True); im = b.data.images.load(f); a = np.array(im.pixels[:], np.float32).reshape(im.size[1], im.size[0], 4)[::-1, :, :3]
        import cv2; L = a @ np.array([.2126, .7152, .0722], np.float32); a = a * (jas / np.exp(np.log(L + .01).mean())) ; a = cv2.resize(a, (512, 512), interpolation=cv2.INTER_AREA)
        m = a.max(-1, keepdims=True); k = np.where(m > .55, .55 + .40 * (1 - np.exp(-(m - .55) / .8)), m) / np.maximum(m, 1e-5); a = a * k      # měkké stlačení světel, bez přepalů
        np.save(f'{PRACE}/pokoj_{i:02d}.npy', a.astype(np.float32)); from PIL import Image; q = np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 0, 1) ** (1 / 2.4) - .055); Image.fromarray((np.clip(q, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{PRACE}/pokoj_{i:02d}.png'); print('pokoj', i, flush=True)

def kancl(s, T, zed=(.62, .62, .60), kob=(.10, .12, .15), panely=None, P=30, zadni=None):
    s.steny(s.mat(zed, 'Plaster001', 1.5, .8), s.mat(kob, 'Carpet012', 1.0, .95), s.mat((.6, .6, .6)), zadni); s.podhled(T, panely or [(1, 1, 2), (5, 1, 2), (1, 5, 2), (5, 5, 2)], P)
def p00():   # otevřená kancelář
    s = Pokoj(4.8, 3.0, 5.4, 1); kancl(s, 4300, zadni=s.mat((.16, .27, .36), 'Plaster001', 1.5, .8))
    for y, r in ((1.0, 180), (3.3, 180)):
        for x in (-1.35, 1.35): s.stul(x, y, r, monitory=2); s.zidle(x + s.rg.uniform(-.2, .2), y - .75 if r == 180 else y + .75, 180 + s.rg.uniform(-30, 30))
    s.police(-2.3, -.9, 5.05, 5.38, 0, 1.15, 3, s.mat((.6, .6, .58)), sanony=True); s.model('potted_plant_01', 1.95, 4.9); s.obraz(.7, 1.75, 1.3, .8); s.render(0)
def p01():   # pracovna vedoucího
    s = Pokoj(4.2, 3.0, 4.6, 2); s.steny(s.mat((.50, .46, .40), 'Plaster001', 1.5, .8), s.mat((.17, .10, .055), 'WoodFloor051', 2.0, .35), s.mat((.68, .67, .64)), s.mat((.20, .11, .06), 'Wood026', 1.4, .4)); s.koberec(-1.5, 1.5, .8, 3.6, (.16, .06, .05))
    for x in (-1.2, 0, 1.2):
        for y in (1.0, 2.4, 3.8): s.valec(x, y, 2.985, 2.999, .07, s.mat(tuple(cerne(3200) * .8), e=9)); s.svetlo(x, y, 2.97, .12, .12, 17, 3200)
    s.stul(.25, 2.3, 0, 1.9, .85, (.16, .085, .045), 1, tex='Wood026'); s.zidle(.25, 3.05, 0, (.045, .03, .022)); s.model('GreenChair_01', -.35, 1.15, rz=180 + 20); s.model('GreenChair_01', .95, 1.15, rz=180 - 15); s.police(-1.9, -.3, 4.25, 4.58, 0, 2.5, 7, s.mat((.17, .09, .05), 'Wood026', 1, .4)); s.model('modern_wooden_cabinet', 1.05, 4.58, stena=True, k=.72); s.lampicka(.65, 4.35, .49); s.obraz(1.1, 1.75, 1.0, .7); s.model('potted_plant_02', -1.7, .6, k=1.0); s.render(1)
def p02():   # zasedačka
    s = Pokoj(4.6, 3.0, 5.0, 3); kancl(s, 3800, (.66, .65, .62), (.13, .13, .13), [(1, 1, 1), (6, 1, 1), (1, 4, 1), (6, 4, 1), (1, 7, 1), (6, 7, 1)], 24, s.mat((.40, .13, .07), 'Plaster001', 1.5, .8)); m = s.mat((.34, .21, .12), 'Wood049', 1.4, .3); s.box(-.62, .62, 1.0, 4.1, .72, .76, m, .015); k = s.mat((.4, .4, .4), r=.3, met=.9); s.box(-.25, .25, 1.6, 1.7, 0, .72, k); s.box(-.25, .25, 3.4, 3.5, 0, .72, k)
    for y in (1.35, 2.1, 2.85, 3.6): s.zidle(-1.05, y, 90 + s.rg.uniform(-15, 15), (.09, .09, .10)); s.zidle(1.05, y, -90 + s.rg.uniform(-15, 15), (.09, .09, .10))
    s.box(-.95, .95, 4.93, 4.98, 1.05, 2.12, s.mat((.015, .015, .018), r=.2), .008); s.box(-.92, .92, 4.925, 4.929, 1.08, 2.09, s.mat((.12, .22, .42), e=1.2))
    for i in range(6): s.box(-.7 + i * .22, -.55 + i * .22, 4.92, 4.924, 1.25, 1.25 + s.rg.uniform(.15, .6), s.mat((.85, .55, .2) if i % 2 else (.5, .75, .9), e=1.2))
    s.box(-2.28, -2.26, 1.2, 3.8, .9, 2.1, s.mat((.75, .76, .76), r=.15)); s.model('potted_plant_01', 1.9, 4.6); s.box(-.3, -.1, 2.2, 2.45, .76, .775, s.mat((.75, .75, .72))); s.box(.15, .36, 3.0, 3.3, .76, .77, s.mat((.75, .75, .72))); s.render(2)
def p03():   # kóje, studené světlo
    s = Pokoj(5.0, 2.9, 5.4, 4); kancl(s, 5000, (.60, .61, .60), (.14, .14, .13), [(1, 0, 2), (6, 0, 2), (1, 3, 2), (6, 3, 2), (1, 6, 2), (6, 6, 2)], 27)
    for y in (1.75, 3.55):
        s.paravan(-2.45, -.45, y, y + .05, 1.35); s.paravan(.45, 2.45, y, y + .05, 1.35); s.paravan(-.50, -.45, y - 1.55, y, 1.35); s.paravan(.45, .50, y - 1.55, y, 1.35)
        for x in (-1.5, 1.5): s.stul(x, y - .42, 180, 1.5, .7, monitory=1); s.zidle(x, y - 1.15, 180 + s.rg.uniform(-40, 40), (.06, .10, .18))
    s.police(-2.4, .2, 5.05, 5.38, 0, 1.9, 5, s.mat((.55, .55, .54)), sanony=True); s.dvere(1.5); s.model('wall_clock', .75, 5.4, 2.2, stena=True); s.render(3, .22)
def p04():   # pozdě večer: jen stolní lampa a monitory
    s = Pokoj(4.6, 3.0, 5.0, 5); s.steny(s.mat((.55, .55, .55), 'Plaster001', 1.5, .8), s.mat((.09, .10, .12), 'Carpet012', 1, .95), s.mat((.6, .6, .6))); s.podhled(3800, [(1, 7, 1), (6, 7, 1)], 9, e=2.5)
    for x, y in ((-1.2, 1.3), (1.2, 1.3), (-1.2, 3.4), (1.2, 3.4)): s.stul(x, y, 180, monitory=2, sviti=1.6 if x < 0 else .8); s.zidle(x, y - .8, 180 + s.rg.uniform(-40, 40))
    s.model('desk_lamp_arm_01', -1.7, 1.35, .76, 40, .62); s.bod(-1.55, 1.2, 1.18, 14, 2800, .04); s.svetlo(-1.2, 1.1, 1.2, .5, .3, 4, 6500, rot=(math.radians(-90), 0, 0)); s.model('drawer_cabinet', 1.6, 4.98, stena=True); s.dvere(-.2, mat=s.mat((.4, .4, .4), r=.4)); s.model('potted_plant_02', -1.95, 4.5); s.render(4, .085)
def p05():   # teplá architektonická kancelář
    s = Pokoj(5.0, 3.2, 5.0, 6); s.steny(s.mat((.64, .62, .58), 'Plaster001', 1.5, .8), s.mat((.33, .23, .14), 'WoodFloor051', 2.2, .4), s.mat((.30, .29, .27), 'Concrete023', 2, .9), s.mat((.24, .085, .055), 'Bricks101', 1.6, .85, rel=.8))
    for x in (-1.15, 1.15):
        s.stul(x, 1.6, 180, 1.7, .8, (.45, .30, .17), 1, tex='Wood049', nohy=(.03, .03, .03)); s.zidle(x, .85, 180 + s.rg.uniform(-25, 25), (.35, .33, .30)); s.stul(x, 3.4, 180, 1.7, .8, (.45, .30, .17), 2, tex='Wood049', nohy=(.03, .03, .03)); s.zidle(x, 2.6, 180 + s.rg.uniform(-25, 25), (.35, .33, .30))
        for y in (1.6, 3.4): s.model('hanging_industrial_lamp', x, y, 1.95, k=.92); s.bod(x, y, 2.02, 26, 3000, .05)
    s.svetlo(0, 2.5, 3.15, 4, 4, 24, 3200); s.model('steel_frame_shelves_02', -2.05, 4.98, stena=True); s.model('steel_frame_shelves_02', -1.4, 4.98, stena=True); s.model('steel_frame_shelves_02', -.75, 4.98, stena=True); s.model('book_encyclopedia_set_01', -1.4, 4.75, 1.02); s.model('potted_plant_01', 2.0, 4.6); s.obraz(1.0, 1.9, 1.2, .8); s.render(5)
def p06():   # zadní kancelář účtárny
    s = Pokoj(4.4, 2.8, 4.8, 7); kancl(s, 4000, (.62, .60, .52), (.18, .15, .11), [(1, 1, 2), (5, 1, 2), (1, 5, 2), (5, 5, 2)], 28); s.model('metal_office_desk', -1.15, 1.5, rz=180); s.monitor(-1.2, 1.55, .79, 0); s.model('metal_office_desk', 1.1, 3.0, rz=180); s.monitor(1.0, 3.05, .79, 0); s.zidle(-1.2, .75, 170); s.zidle(1.05, 2.2, 195); s.model('SchoolChair_01', 1.7, 1.1, rz=-70)
    s.model('drawer_cabinet', -1.55, 4.78, stena=True); s.model('drawer_cabinet', -.35, 4.78, stena=True); s.dvere(1.3); s.model('wall_clock', .6, 4.8, 2.15, stena=True); s.police(-2.18, -1.85, 2.6, 4.2, 0, 2.1, 6, s.mat((.5, .5, .48)), sanony=True, smer=1); s.model('potted_plant_02', 1.8, 4.3); s.render(6)
def p07():   # recepce / lounge
    s = Pokoj(5.0, 3.2, 5.0, 8); s.steny(s.mat((.60, .59, .56), 'Plaster001', 1.5, .8), s.mat((.42, .39, .34), 'Marble012', 1.6, .15), s.mat((.68, .68, .67)), s.mat((.27, .16, .085), 'Wood049', 1.2, .4)); s.koberec(-1.9, 1.3, .7, 3.0, (.28, .27, .25))
    for x in (-1.7, 0, 1.7):
        for y in (.9, 2.5, 4.1): s.valec(x, y, 3.185, 3.199, .08, s.mat(tuple(cerne(3500) * .8), e=9)); s.svetlo(x, y, 3.17, .14, .14, 22, 3500)
    s.model('sofa_03', -.5, 2.75, rz=0); s.model('mid_century_lounge_chair', -1.7, 1.2, rz=140); s.model('mid_century_lounge_chair', .9, 1.2, rz=-140); s.model('modern_coffee_table_01', -.4, 1.5); s.box(.2, 2.3, 3.9, 4.45, 0, 1.08, s.mat((.70, .69, .66), 'Marble012', 1, .2), .01); s.monitor(1.4, 4.15, 1.08, 180, .5); s.box(-2.1, .1, 4.93, 4.98, 1.7, 1.75, s.mat(tuple(cerne(3000)), e=2.5)); s.obraz(-1.1, 2.3, 1.7, .8); s.model('potted_plant_01', -2.1, 4.5); s.render(7)
def byt(s, zed, podl=((.25, .15, .085), 'WoodFloor051'), strop=(.68, .67, .65), zadni=None): s.steny(s.mat(zed, 'Plaster001', 1.8, .85), s.mat(podl[0], podl[1], 2.0, .4), s.mat(strop, 'Plaster001', 2, .9), zadni, (.66, .65, .62))
def p08():   # obývák, stojací lampa
    s = Pokoj(4.6, 2.8, 4.6, 9); byt(s, (.60, .55, .46)); s.zavesy((.30, .16, .12)); s.koberec(-1.6, 1.5, .8, 3.0, (.30, .10, .07)); s.model('sofa_02', -.5, 4.05, k=1.12); s.model('throw_pillows_01', -.5, 3.95, .45, k=.8); s.lampa_stojaci(.95, 4.2, 2700, 60); s.lampa_stojaci(-1.95, 4.2, 2700, 26, 1.4); s.model('modern_coffee_table_01', -.35, 2.3); s.model('ArmChair_01', 1.5, 2.0, rz=-60); s.obraz(-.95, 1.72, .75, .95); s.obraz(-.05, 1.72, .75, .95); s.model('potted_plant_01', 1.85, 4.15, k=1.05); s.model('side_table_01', -1.9, 2.3); s.model('ceramic_vase_01', -1.9, 2.3, .56, k=.8); s.svetlo(0, 2.2, 2.75, 1.0, 1.0, 9, 2800); s.render(8, .13)
def p09():   # obývák s knihovnou
    s = Pokoj(4.4, 2.8, 4.4, 10); byt(s, (.20, .28, .30)); s.zavesy((.55, .52, .46), .28); w = s.mat((.62, .61, .58), r=.4); s.police(-2.15, .3, 4.05, 4.38, 0, 2.55, 7, w, .85); s.police(.3, 2.15, 4.05, 4.38, 0, .9, 2, w, .8); s.box(.45, 1.95, 4.05, 4.10, 1.02, 1.88, s.mat((.012, .012, .014), r=.15), .008); s.box(.48, 1.92, 4.045, 4.049, 1.05, 1.85, s.mat((.16, .26, .42), e=1.4)); [s.box(a, a + w, 4.0445 - j * .0004, 4.0452, z, z + h, s.mat(c, e=1.3)) for j, (a, w, z, h, c) in enumerate([(.48, 1.44, 1.05, .26, (.05, .16, .07)), (.48, 1.44, 1.27, .06, (.14, .26, .10)), (.48, .52, 1.31, .20, (.10, .16, .24)), (.80, .34, 1.45, .14, (.16, .22, .32)), (1.18, .30, 1.13, .34, (.42, .12, .08)), (1.27, .12, 1.45, .13, (.55, .38, .28)), (1.52, .22, 1.10, .22, (.60, .52, .30))])]; s.svetlo(1.2, 4.0, 1.45, 1.3, .7, 9, 7500, rot=(math.radians(90), 0, 0)); s.koberec(-1.4, 1.5, .8, 3.1, (.42, .40, .36), 'Carpet016'); s.model('sofa_03', -.6, 2.7, rz=0, k=.86); s.model('coffee_table_round_01', .1, 1.35, k=.8); s.model('modern_arm_chair_01', 1.55, 1.7, rz=-70); s.lampa_stojaci(-1.9, 3.3, 2900, 60); s.model('modern_ceiling_lamp_01', .2, 1.6, 1.85); s.bod(.2, 1.6, 1.98, 30, 2900, .06); s.render(9, .15)
def p10():   # kuchyně
    s = Pokoj(4.2, 2.8, 4.2, 11); byt(s, (.62, .61, .56), ((.40, .38, .35), 'Tiles139')); b = s.mat((.62, .63, .62), r=.35); pd = s.mat((.12, .12, .12), 'Granite002A', .8, .2); kach = s.mat((.66, .68, .66), 'Tiles107', .8, .15); s.box(-2.1, 2.1, 4.185, 4.2, .9, 1.5, kach)
    x = -2.08
    for w in (.6, .6, .8, .6): s.box(x + .004, x + w - .004, 3.6, 4.2, .1, .86, b, .004); s.box(x + w - .09, x + w - .07, 3.57, 3.59, .55, .8, s.mat((.6, .6, .6), r=.3, met=1)); x += w
    s.box(-2.1, .52, 3.58, 4.2, .87, .91, pd, .004); s.model('electric_stove', .80, 4.19, stena=True, k=1.05); s.box(1.12, 1.45, 3.6, 4.2, .1, .86, b, .004); s.box(1.10, 1.47, 3.58, 4.2, .87, .91, pd); s.box(1.5, 2.08, 3.5, 4.2, 0, 1.85, s.mat((.55, .56, .57), r=.25, met=.8), .015); s.box(1.5, 2.08, 3.49, 3.5, 1.15, 1.16, s.mat((.05, .05, .05)))
    x = -2.08
    for w in (.7, .7, .7): s.box(x + .004, x + w - .004, 3.85, 4.2, 1.5, 2.25, b, .004); x += w
    s.box(.52, 1.08, 3.8, 4.2, 1.62, 1.72, s.mat((.5, .5, .5), r=.25, met=1), .01); s.svetlo(-1.0, 3.95, 1.49, 2.0, .06, 14, 3000); s.model('vintage_electric_kettle', -1.6, 3.9, .91); s.model('vintage_microwave', -.6, 3.95, .91, k=.5); s.model('wine_bottles_01', -.05, 3.95, .91, k=.6); s.model('round_wooden_table_01', -.1, 1.7, k=.86, z=0)
    for a in (20, 110, 200, 290): q = math.radians(a); s.model('dining_chair_02', -.1 + .78 * math.cos(q), 1.7 + .78 * math.sin(q), rz=a - 90)
    s.model('ceramic_vase_01', -.1, 1.7, .86, k=.7); s.model('modern_ceiling_lamp_01', -.1, 1.7, 1.85); s.bod(-.1, 1.7, 1.95, 45, 2900, .06); s.svetlo(0, 2.4, 2.78, 1.2, 1.2, 38, 3300); s.valec(0, 2.6, 2.72, 2.79, .22, s.mat(tuple(cerne(3300) * .75), e=2.2)); s.render(10)
def postel(s, x, y, w, l, dek, cel=(.20, .11, .06)):
    s.box(x - w / 2, x + w / 2, y - l, y, .08, .30, s.mat(cel, 'Wood026', 1, .4), .01); s.box(x - w / 2 + .02, x + w / 2 - .02, y - l + .02, y, .30, .54, s.mat((.72, .71, .68), 'Fabric036', .6, .9), .07); s.box(x - w / 2 - .02, x + w / 2 + .02, y - l - .01, y - .65, .34, .60, s.mat(dek, 'Fabric045', .6, .95), .07); s.box(x - w / 2 - .06, x + w / 2 + .06, y, y + .07, 0, 1.15, s.mat(cel, 'Wood026', 1, .4), .02)
    for q in (-1, 1): p = s.box(x + q * w * .25 - .30, x + q * w * .25 + .30, y - .52, y - .08, .54, .70, s.mat((.76, .75, .72), 'Fabric036', .5, .9), .075); p.rotation_euler[0] = math.radians(18)
def p11():   # ložnice
    s = Pokoj(4.0, 2.7, 4.2, 12); byt(s, (.48, .42, .46), zadni=s.mat((.22, .19, .26), 'Plaster001', 1.8, .85)); s.zavesy((.58, .54, .50), .32); s.koberec(-1.4, 1.4, 1.1, 3.4, (.50, .46, .40), 'Carpet016'); postel(s, 0, 4.10, 1.6, 2.05, (.10, .16, .25))
    for q in (-1.25, 1.25): s.model('painted_wooden_nightstand', q, 3.88, k=.95); s.lampicka(q, 3.88, .59, 2700, 26)
    s.obraz(0, 1.85, 1.3, .7); s.model('Ottoman_01', .2, 1.35, k=.9); s.model('modern_wooden_cabinet', -1.72, 2.0, rz=90, k=.6); s.svetlo(0, 2, 2.65, 1, 1, 7, 2700); s.render(11, .12)
def p12():   # moderní byt, bílé světlo
    s = Pokoj(5.0, 2.8, 4.8, 13); byt(s, (.68, .68, .66), ((.44, .33, .23), 'WoodFloor051'), zadni=s.mat((.40, .40, .39), 'Concrete034', 2.6, .8)); s.koberec(-1.9, 1.2, .8, 2.9, (.20, .21, .22)); s.model('sofa_03', -.6, 2.95, k=.95); s.model('modern_coffee_table_02', -.4, 1.5, k=.85); s.model('modern_arm_chair_01', 1.6, 1.5, rz=-75); s.model('modern_wooden_cabinet', -.6, 4.78, stena=True, k=.9); s.obraz(-.6, 1.6, 1.7, 1.0, barvy=[(.55, .12, .06), (.08, .10, .13), (.60, .45, .15), (.3, .3, .3)]); s.lampicka(.25, 4.5, .62, 3000, 18); s.model('potted_plant_01', 1.75, 4.3, k=1.15); s.model('side_table_tall_01', -2.2, 3.0); s.lampicka(-2.2, 3.0, .76, 3000, 22)
    for x in (-1.8, -.6, .6, 1.8):
        for y in (1.0, 2.6, 4.2): s.valec(x, y, 2.788, 2.799, .055, s.mat(tuple(cerne(3600) * .8), e=9)); s.svetlo(x, y, 2.78, .1, .1, 12, 3600)
    s.render(12)
def p13():   # hotelový pokoj
    s = Pokoj(4.0, 2.7, 5.0, 14); byt(s, (.55, .48, .38), ((.22, .15, .10), 'Carpet016'), zadni=s.mat((.30, .19, .11), 'Wood049', 1.4, .45)); s.zavesy((.42, .30, .18), .42); postel(s, .35, 4.88, 1.8, 2.05, (.38, .30, .20), (.26, .16, .09))
    for q in (-.85, 1.55): s.model('ClassicNightstand_01', q, 4.72, k=.85); s.lampicka(q, 4.72, .60, 2700, 28)
    s.obraz(.35, 1.75, 1.2, .6); s.box(-1.98, -1.50, 1.2, 3.4, .72, .76, s.mat((.26, .16, .09), 'Wood049', 1, .35), .005); s.box(-1.98, -1.52, 1.22, 1.62, .1, .72, s.mat((.26, .16, .09), 'Wood049', 1, .35)); s.box(-1.98, -1.94, 1.7, 2.9, 1.1, 1.8, s.mat((.012, .012, .014), r=.15), .008); s.model('dining_chair_02', -1.25, 2.6, rz=90); s.model('GreenChair_01', 1.35, 1.2, rz=-140); s.model('side_table_tall_01', 1.6, 1.95, k=.85); s.lampa_stojaci(1.7, 2.6, 2700, 34, 1.4, .18); s.svetlo(0, 2.5, 2.65, 1.5, 3, 12, 2800); s.render(13, .15)
def p14():   # chodba
    s = Pokoj(3.0, 2.7, 5.4, 15); byt(s, (.60, .57, .49), ((.17, .055, .045), 'Carpet015'), zadni=s.mat((.52, .47, .38), 'Plaster001', 1.8, .85)); r = s.mat((.55, .53, .48), r=.45); d = s.mat((.26, .14, .075), 'Wood026', 1, .35)
    for y in (.9, 2.6, 4.3):
        for q in (-1, 1): x = q * 1.5; a, b = sorted((x, x - q * .04)); s.box(a, b, y - .52, y + .52, 0, 2.15, r); a, b = sorted((x - q * .02, x - q * .055)); s.box(a, b, y - .45, y + .45, .01, 2.08, d); a, b = sorted((x - q * .05, x - q * .1)); s.box(a, b, y + .33, y + .40, 1.0, 1.03, s.mat((.7, .6, .4), r=.25, met=1), .005); s.box(*sorted((x, x - q * .012)), y - .72, y - .58, 1.5, 1.62, s.mat((.6, .5, .3), r=.3, met=1))
    for y in (1.75, 3.45):
        for q in (-1, 1): x = q * 1.41; s.valec(x, y, 1.65, 1.90, .065, s.mat(tuple(cerne(2800) * .75), e=3.0), .09); s.bod(x - q * .06, y, 1.98, 13, 2800, .05); s.bod(x - q * .06, y, 1.58, 9, 2800, .05)
    s.dvere(0, .95, 2.1, s.mat((.40, .42, .42), r=.4)); s.box(-.22, .22, 5.33, 5.36, 2.28, 2.44, s.mat((.05, .55, .16), e=1.6)); 
    for y in (1.2, 3.0, 4.8): s.valec(0, y, 2.62, 2.69, .17, s.mat(tuple(cerne(3000) * .75), e=2.6)); s.svetlo(0, y, 2.6, .3, .3, 20, 3000)
    s.render(14)
def p15():   # jídelna
    s = Pokoj(4.6, 2.9, 4.6, 16); byt(s, (.44, .47, .38)); s.zavesy((.60, .56, .46), .25); s.koberec(-1.5, 1.5, .8, 3.4, (.14, .16, .22)); s.model('dining_table', 0, 2.1, k=.9)
    for x in (-.62, .62): s.model('dining_chair_02', x, 1.32, rz=180); s.model('dining_chair_02', x, 2.92, rz=0)
    s.model('dining_chair_02', -1.35, 2.1, rz=90); s.model('dining_chair_02', 1.35, 2.1, rz=-90); s.model('modern_ceiling_lamp_01', -.45, 2.1, 1.95); s.model('modern_ceiling_lamp_01', .45, 2.1, 1.95); s.bod(-.45, 2.1, 2.05, 32, 2800, .06); s.bod(.45, 2.1, 2.05, 32, 2800, .06); s.model('vintage_cabinet_01', -1.05, 4.58, stena=True, k=.95); s.model('ornate_mirror_01', 1.0, 4.58, 1.25, stena=True, k=1.2); s.model('modern_wooden_cabinet', 1.1, 4.58, stena=True, k=.7); s.lampicka(1.65, 4.35, .48, 2700, 18); s.model('wine_bottles_01', .15, 2.1, .79, k=.55); s.model('ceramic_vase_01', -.4, 2.1, .79, k=.6); s.svetlo(0, 2.3, 2.85, 1, 1, 12, 2800); s.render(15, .15)

def stahni():
    """modely Poly Haven (CC0) podle zdroje_fasady.json; materiály stahuje fasady.py stahni"""
    import json, subprocess
    for q in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'zdroje_fasady.json'))):
        if 'polyhaven' not in q['url']: continue
        n = q['id']; g = json.loads(subprocess.check_output(['curl', '-s', 'https://api.polyhaven.com/files/' + n]))['gltf']['1k']['gltf']
        for u, f in [(g['url'], n + '.gltf')] + [(v['url'], k) for k, v in g['include'].items()]:
            f = os.path.normpath(f); assert not f.startswith(('/', '..')); c = f'{PRACE}/mod/{n}/{f}'; os.makedirs(os.path.dirname(c), exist_ok=True)
            if not os.path.exists(c): subprocess.run(['curl', '-sfL', '-o', c, u], check=True)

def atlas():
    from PIL import Image
    A = np.zeros((2048, 2048, 3), np.uint8)
    for i in range(16): A[i // 4 * 512:i // 4 * 512 + 512, i % 4 * 512:i % 4 * 512 + 512] = np.asarray(Image.open(f'{PRACE}/pokoj_{i:02d}.png').convert('RGB'))
    os.makedirs(VEN, exist_ok=True); Image.fromarray(A).save(VEN + '/pokoje.webp', quality=92, method=6); Image.fromarray(A).save(PRACE + '/nahled_pokoje.png')
if __name__ == '__main__':
    for a in sys.argv[1:]:
        if a == 'atlas': atlas()
        elif a == 'stahni': stahni()
        else: globals()[f'p{int(a):02d}']()
