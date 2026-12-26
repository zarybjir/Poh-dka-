"""Náhled modelu v Blenderu (Cycles CPU): stavby_nahled.py jmeno vystup.png [pohled ...]
pohled = az:el:vzdalenost:cil_y:rezim[:fov[:cil_x:cil_z]]; az = odkud se díváme (0 = ze severu, 90 = z východu); rezim d/n/v (v = soumrak)."""
import sys, os, json, struct, math
import numpy as np, bpy
from mathutils import Vector, Matrix
from PIL import Image
from scipy.ndimage import gaussian_filter
OUT = os.environ.get('STAVBY_OUT', os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'models', 'city'))
# styl: pole, podlaží, podíl okna u, v, barva stěny, barva skla, kovovost stěny
ST = {0: (1.5, 4, .94, .74, (.10, .16, .22), (.05, .10, .16)), 1: (1.5, 3.9, .8, .7, (.05, .04, .03), (.03, .025, .02)), 2: (1.5, 3.9, .97, .5, (.6, .6, .6), (.05, .07, .09)), 3: (1.5, 3.9, .93, .55, (.08, .2, .17), (.04, .09, .08)), 4: (3, 3.8, .6, .7, (.4, .41, .42), (.04, .05, .06)), 5: (2.8, 3.8, .5, .55, (.55, .5, .42), (.05, .055, .06)), 6: (3, 3.9, .5, .55, (.6, .55, .45), (.05, .055, .06)),
      12: (4.7, 4.7, .65, .65, (.7, .7, .68), (.05, .06, .07)), 18: (4, 3.3, .8, .6, (.6, .57, .5), (.07, .09, .1)), 19: (1.5, 3.9, .94, .7, (.4, .28, .12), (.25, .17, .07)), 20: (1.5, 4, .94, .68, (.45, .5, .55), (.12, .17, .22)), 21: (3.6, 3.4, .55, .6, (.55, .46, .35), (.06, .1, .15)), 22: (3, 3.6, .5, .6, (.5, .4, .28), (.06, .07, .08)), 25: (3, 6, .92, .9, (.3, .3, .3), (.08, .1, .12))}
def nacti(p):
    d = open(p, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; J = json.loads(d[20:20+n]); B = d[28+n:]
    def a(i):
        c = J['accessors'][i]; v = J['bufferViews'][c['bufferView']]; t = {5126: '<f4', 5123: '<u2', 5125: '<u4'}[c['componentType']]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[c['type']]
        return np.frombuffer(B, t, c['count'] * k, v['byteOffset']).reshape(-1, k)
    r = {}
    for q in J['meshes'][0]['primitives']: A = q['attributes']; r[J['materials'][q['material']]['name']] = (a(q['indices']).reshape(-1, 3), *[a(A[k]) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'TEXCOORD_1', 'COLOR_0')])
    return r
def mat(jm, noc):
    m = bpy.data.materials.new(jm); m.use_nodes = True; T = m.node_tree; N, L = T.nodes, T.links; b = N['Principled BSDF']; o = N['Material Output']
    at = lambda n: (lambda q: (setattr(q, 'attribute_name', n), q)[1])(N.new('ShaderNodeAttribute'))
    def ma(op, x, y=None):
        q = N.new('ShaderNodeMath'); q.operation = op
        for i, v in enumerate((x, y)):
            if v is None: continue
            if isinstance(v, (int, float)): q.inputs[i].default_value = v
            else: L.new(v, q.inputs[i])
        return q.outputs[0]
    def mix(f, x, y):
        q = N.new('ShaderNodeMix'); q.data_type = 'RGBA'
        for i, v in ((0, f), (6, x), (7, y)):
            if isinstance(v, (int, float)): q.inputs[i].default_value = v
            elif isinstance(v, tuple): q.inputs[i].default_value = (*v, 1)
            else: L.new(v, q.inputs[i])
        return q.outputs[2]
    c = at('col'); par = at('par'); sp = N.new('ShaderNodeSeparateXYZ'); L.new(par.outputs['Vector'], sp.inputs[0])
    if jm == 'pevne':
        L.new(c.outputs['Color'], b.inputs['Base Color']); L.new(sp.outputs[0], b.inputs['Roughness']); L.new(sp.outputs[1], b.inputs['Metallic'])
    elif jm == 'svetlo':
        L.new(c.outputs['Color'], b.inputs['Base Color']); L.new(c.outputs['Color'], b.inputs['Emission Color']); L.new(ma('MULTIPLY', sp.outputs[0], 5. if noc else .3), b.inputs['Emission Strength'])
    else:
        w = at('wall'); g = at('sklo'); u = at('uvb'); s2 = N.new('ShaderNodeSeparateXYZ'); L.new(u.outputs['Vector'], s2.inputs[0]); q = at('okno'); s3 = N.new('ShaderNodeSeparateXYZ'); L.new(q.outputs['Vector'], s3.inputs[0])
        fx, fy = ma('FRACT', s2.outputs[0]), ma('FRACT', s2.outputs[1]); f = ma('MULTIPLY', ma('LESS_THAN', ma('ABSOLUTE', ma('SUBTRACT', fx, .5)), s3.outputs[0]), ma('LESS_THAN', ma('ABSOLUTE', ma('SUBTRACT', fy, .55)), s3.outputs[1]))
        k = N.new('ShaderNodeCombineXYZ'); L.new(ma('FLOOR', s2.outputs[0]), k.inputs[0]); L.new(ma('FLOOR', s2.outputs[1]), k.inputs[1]); r = N.new('ShaderNodeTexWhiteNoise'); L.new(k.outputs[0], r.inputs[0])
        z = N.new('ShaderNodeMix'); z.data_type = 'RGBA'; z.blend_type = 'MULTIPLY'; z.inputs[0].default_value = 1; L.new(w.outputs['Color'], z.inputs[6]); L.new(c.outputs['Color'], z.inputs[7])
        L.new(mix(f, z.outputs[2], g.outputs['Color']), b.inputs['Base Color']); L.new(ma('SUBTRACT', .55, ma('MULTIPLY', f, .43)), b.inputs['Roughness']); L.new(ma('MULTIPLY', f, .55), b.inputs['Metallic'])
        L.new(mix(r.outputs['Value'], (1, .55, .22), (.9, .85, .75)), b.inputs['Emission Color']); L.new(ma('MULTIPLY', ma('MULTIPLY', f, ma('GREATER_THAN', r.outputs['Value'], .62)), 1.3 if noc else 0.), b.inputs['Emission Strength'])
    # obrácené stěny svítí fialově
    e = N.new('ShaderNodeEmission'); e.inputs[0].default_value = (1, 0, 1, 1); e.inputs[1].default_value = 3; h = N.new('ShaderNodeMixShader'); gm = N.new('ShaderNodeNewGeometry'); lp = N.new('ShaderNodeLightPath'); L.new(ma('MULTIPLY', gm.outputs['Backfacing'], lp.outputs['Is Camera Ray']), h.inputs[0]); L.new(b.outputs[0], h.inputs[1]); L.new(e.outputs[0], h.inputs[2]); L.new(h.outputs[0], o.inputs[0]); return m
def main():
    a = sys.argv[1:]; W, H, SP = [int(v) for v in os.environ.get('RES', '640x800x24').split('x')]; I = []
    for v in a[2:] or ['30:15:600:150:d', '30:15:600:150:n']:
        q = v.split(':'); az, el, D, ty = map(float, q[:4]); rez = q[4] if len(q) > 4 else 'd'; fov = float(q[5]) if len(q) > 5 else 50; tx, tz = (float(q[6]), float(q[7])) if len(q) > 7 else (0, 0); noc = rez == 'n'
        bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
        for jm in a[0].split(','):
            for s, (T, P, N, UV, U2, C) in nacti(jm if jm.endswith('.glb') else os.path.join(OUT, jm + '.glb')).items():
                me = bpy.data.meshes.new(s); me.from_pydata(np.c_[P[:, 0], -P[:, 2], P[:, 1]].tolist(), [], T.tolist()); n = len(P)
                def pa(jn, X, t='FLOAT_VECTOR'): x = me.attributes.new(jn, t, 'POINT'); x.data.foreach_set('color' if t == 'FLOAT_COLOR' else 'vector', np.asarray(X, 'f4').ravel())
                pa('col', np.c_[C, np.ones(n)], 'FLOAT_COLOR'); pa('par', np.c_[U2, np.zeros(n)])
                if s == 'fasada':
                    S = np.array([[*ST.get(int(round(i)), ST[0])[:4], *ST.get(int(round(i)), ST[0])[4], *ST.get(int(round(i)), ST[0])[5]] for i in U2[:, 0]])
                    pa('uvb', np.c_[UV / S[:, :2], np.zeros(n)]); pa('okno', np.c_[S[:, 2:4] / 2, np.zeros(n)]); pa('wall', np.c_[S[:, 4:7], np.ones(n)], 'FLOAT_COLOR'); pa('sklo', np.c_[S[:, 7:10], np.ones(n)], 'FLOAT_COLOR')
                me.shade_smooth(); me.normals_split_custom_set_from_vertices(np.c_[N[:, 0], -N[:, 2], N[:, 1]].tolist()); me.materials.append(mat(s, noc)); ob = bpy.data.objects.new(s, me); sc.collection.objects.link(ob)
        gy = float(os.environ.get('ZEM', '0')); bpy.ops.mesh.primitive_plane_add(size=20000, location=(0, 0, gy - .02)); g = bpy.data.materials.new('z'); g.use_nodes = True; pb = g.node_tree.nodes['Principled BSDF']; vd = os.environ.get('VODA'); pb.inputs['Base Color'].default_value = (.02, .045, .05, 1) if vd else (.16, .15, .14, 1); pb.inputs['Roughness'].default_value = .15 if vd else .9; bpy.context.object.data.materials.append(g)
        w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; T = w.node_tree; bg = T.nodes['Background']
        if rez == 'd':
            sk = T.nodes.new('ShaderNodeTexSky'); sk.sky_type = 'MULTIPLE_SCATTERING'; sk.sun_elevation = math.radians(38); sk.sun_rotation = math.radians(float(os.environ.get('SLUNCE', az + 55))); sk.sun_disc = True; sk.sun_intensity = .35; T.links.new(sk.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = .11
        else: bg.inputs[0].default_value = (.012, .018, .04, 1) if noc else (.10, .13, .24, 1); bg.inputs[1].default_value = .5
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; ra, re = math.radians(az), math.radians(el); d = Vector((math.sin(ra) * math.cos(re), math.cos(ra) * math.cos(re), math.sin(re))); c = Vector((tx, -tz, ty)); cam.location = c + d * D
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); cam.data.angle = math.radians(fov); cam.data.clip_end = 40000; cam.data.clip_start = .5
        sc.render.engine = 'CYCLES'; sc.cycles.samples = SP; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.cycles.sample_clamp_indirect = 3; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.render.resolution_x, sc.render.resolution_y = W, H
        f = a[1] + '.tmp.png'; sc.render.filepath = os.path.abspath(f); bpy.ops.render.render(write_still=True); x = np.asarray(Image.open(f).convert('RGB')).astype(float) / 255
        if rez != 'd': y = np.maximum(x - .45, 0); x = np.clip(x + .5 * gaussian_filter(y, (3, 3, 0)) + .45 * gaussian_filter(y, (12, 12, 0)), 0, 1)
        I.append((x * 255).astype(np.uint8)); os.remove(f)
    Image.fromarray(np.concatenate(I, 1)).save(a[1])
if __name__ == '__main__': main()
