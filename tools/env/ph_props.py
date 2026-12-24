"""Poly Haven glTF props -> decimated triangle soups with resized textures. usage: ph_props.py asset:tris ..."""
import sys, os, json, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, ph
SC = ph.S; CACHE = SC+'/src'; HERE = os.path.dirname(os.path.abspath(__file__)); TEX = HERE+'/../../game/models/env/tex'
def convert(asset, target):
    import bpy; from extract import mesh_arrays
    p = ph.model(asset, '1k'); J = json.load(open(p)); d = os.path.dirname(p); bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=p); ob = [o for o in bpy.data.objects if o.type == 'MESH']
    tot = 0
    for o in ob: o.data.calc_loop_triangles(); tot += len(o.data.loop_triangles)
    parts = []; mats = []
    for o in ob:
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
        if o.data.users > 1: o.data = o.data.copy()
        r = target/tot
        if r < .95:
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.object.mode_set(mode='OBJECT')
            try: bpy.ops.mesh.customdata_custom_splitnormals_clear()
            except Exception: pass
            m = o.modifiers.new('d', 'DECIMATE'); m.ratio = r; m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier='d'); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(42))
        v, u, n, m = mesh_arrays(o.data); W = np.array(o.matrix_world); v = v@W[:3, :3].T+W[:3, 3]; n = n@np.linalg.inv(W[:3, :3]); n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
        ix = []
        for s in o.data.materials:
            nm = s.name.split('.')[0] if s.name not in [q.get('name') for q in J['materials']] else s.name
            if nm not in mats: mats.append(nm)
            ix.append(mats.index(nm))
        parts.append((v, u, n, np.array(ix)[m]))
    V, U, N, M = (np.concatenate([q[i] for q in parts]) for i in range(4)); lo, hi = V.reshape(-1, 3).min(0), V.reshape(-1, 3).max(0); V = V-np.array([(lo[0]+hi[0])/2, (lo[1]+hi[1])/2, lo[2]])
    im = lambda t: d+'/'+J['images'][J['textures'][t['index']]['source']]['uri'] if t else None; info = []
    for nm in mats: q = next(x for x in J['materials'] if x['name'] == nm); b = q.get('pbrMetallicRoughness', {}); info.append(dict(name=nm, diff=im(b.get('baseColorTexture')), orm=im(b.get('metallicRoughnessTexture')), nor=im(q.get('normalTexture')), alpha=q.get('alphaMode'), col=b.get('baseColorFactor')))
    np.savez(f'{CACHE}/php_{asset}.npz', V=V.astype(np.float32), U=U.astype(np.float32), N=N.astype(np.float32), M=M, info=json.dumps(info)); print(asset, tot, '->', len(V), np.round(hi-lo, 2), [(i['name'], i['alpha']) for i in info], flush=True)
def load(asset): z = np.load(f'{CACHE}/php_{asset}.npz'); return z['V'], z['U'], z['N'], z['M'], json.loads(str(z['info']))
def gmat(g, i, ds=1024, ns=512, q=86):
    """register resized textures of a Poly Haven material in a GLB"""
    import cv2; o = {}
    for k, s, sf in (('diff', ds, 'diff'), ('nor', ns, 'nor'), ('orm', ns, 'arm')):
        if not i[k]: continue
        f = f"{TEX}/{i['name']}_{sf}.jpg"; o[k] = f
        if not os.path.exists(f): a = cv2.imread(i[k], cv2.IMREAD_COLOR); a = cv2.resize(a, (s, s), interpolation=cv2.INTER_AREA) if a.shape[0] > s else a; cv2.imwrite(f, a, [cv2.IMWRITE_JPEG_QUALITY, q])
    return g.material(i['name'], albedo=o.get('diff'), normal=o.get('nor'), orm=o.get('orm'), metal=1. if 'orm' in o else 0., color=(i['col'] or (1, 1, 1, 1)))
if __name__ == '__main__':
    for a in sys.argv[1:]: n, t = a.split(':'); convert(n, int(t))
