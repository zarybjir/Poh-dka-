"""Minimal GLB writer for numpy triangle soups (Blender z-up in, glTF/Godot y-up out)."""
import numpy as np, json, struct, os
yup = lambda a: np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1)
class GLB:
    def __init__(s): s.b = bytearray(); s.j = dict(asset=dict(version='2.0', generator='tools/env/glb.py'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[], textures=[], images=[], samplers=[dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497)]); s._im = {}; s._mt = {}
    def view(s, d, tgt=None):
        while len(s.b) % 4: s.b.append(0)
        v = dict(buffer=0, byteOffset=len(s.b), byteLength=len(d)); s.b += d
        if tgt: v['target'] = tgt
        s.j['bufferViews'].append(v); return len(s.j['bufferViews'])-1
    def acc(s, a, ct, ty, tgt=34962, norm=False):
        d = dict(bufferView=s.view(a.tobytes(), tgt), componentType=ct, count=len(a), type=ty)
        if norm: d['normalized'] = True
        if ty == 'VEC3' and ct == 5126 and tgt == 34962: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        s.j['accessors'].append(d); return len(s.j['accessors'])-1
    def image(s, path):
        if path in s._im: return s._im[path]
        d = open(path, 'rb').read(); mt = 'image/png' if path.endswith('png') else 'image/jpeg'; s.j['images'].append(dict(bufferView=s.view(d), mimeType=mt, name=os.path.splitext(os.path.basename(path))[0])); s.j['textures'].append(dict(sampler=0, source=len(s.j['images'])-1)); s._im[path] = len(s.j['textures'])-1; return s._im[path]
    def material(s, name, color=(1, 1, 1, 1), rough=1., metal=0., albedo=None, normal=None, orm=None, emit=None, emit_tex=None, emit_k=1., double=False, alpha=None, cutoff=.5, nscale=1.):
        if name in s._mt: return s._mt[name]
        c = list(color)+[1.]*(4-len(color)); p = dict(baseColorFactor=[float(x) for x in c], roughnessFactor=float(rough), metallicFactor=float(metal)); m = dict(name=name, pbrMetallicRoughness=p)
        if albedo: p['baseColorTexture'] = dict(index=s.image(albedo))
        if orm: p['metallicRoughnessTexture'] = dict(index=s.image(orm)); m['occlusionTexture'] = dict(index=s.image(orm))
        if normal: m['normalTexture'] = dict(index=s.image(normal), scale=nscale)
        if emit:
            m['emissiveFactor'] = [float(x) for x in emit]
            if emit_k != 1: m['extensions'] = dict(KHR_materials_emissive_strength=dict(emissiveStrength=float(emit_k))); s.j.setdefault('extensionsUsed', ['KHR_materials_emissive_strength'])
        if emit_tex: m['emissiveTexture'] = dict(index=s.image(emit_tex))
        if double: m['doubleSided'] = True
        if alpha: m['alphaMode'] = alpha
        if alpha == 'MASK': m['alphaCutoff'] = cutoff
        s.j['materials'].append(m); s._mt[name] = len(s.j['materials'])-1; return s._mt[name]
    def mesh(s, name, prims, node=True, pos=None, parent=None, rot=None, scale=None):
        """prims: list of (V,U,N,material index[,C]) with (T,3,*) arrays"""
        P = []
        for pr in prims:
            V, U, N, m = pr[:4]; C = pr[4] if len(pr) > 4 else None
            if not len(V): continue
            if C is not None and s.j['materials'][m]['name'].endswith('-vcol'): C = np.array(C, np.float32); c = np.clip(C[..., :3], 0, 1); C[..., :3] = np.where(c <= .0031308, c*12.92, 1.055*c**(1/2.4)-.055)      # Godot reads '-vcol' vertex colours as sRGB
            v = yup(V.reshape(-1, 3)).astype(np.float32); n = yup(N.reshape(-1, 3)).astype(np.float32); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); u = U.reshape(-1, 2).astype(np.float32)*np.array([1, -1], np.float32)+np.array([0, 1], np.float32)
            K = np.concatenate([np.round(v*2000), np.round(n*200), np.round(u*8192)]+([np.round(C.reshape(-1, 4)*255)] if C is not None else []), 1).astype(np.int64); _, ix, inv = np.unique(K, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
            od = np.argsort(np.argsort(ix)); ix = np.sort(ix); inv = od[inv]   # keep original order (cache friendly)
            tri = inv.reshape(-1, 3); tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])]; a = dict(POSITION=s.acc(v[ix], 5126, 'VEC3'), NORMAL=s.acc(n[ix], 5126, 'VEC3'), TEXCOORD_0=s.acc(u[ix], 5126, 'VEC2'))
            if C is not None: a['COLOR_0'] = s.acc(np.clip(C.reshape(-1, 4)[ix]*255+.5, 0, 255).astype(np.uint8), 5121, 'VEC4', norm=True)
            I = tri.reshape(-1).astype(np.uint16 if len(ix) < 65535 else np.uint32); P.append(dict(attributes=a, indices=s.acc(I, 5123 if I.dtype == np.uint16 else 5125, 'SCALAR', 34963), material=m))
        s.j['meshes'].append(dict(name=name, primitives=P)); mi = len(s.j['meshes'])-1
        return s.node(name, mi, pos, parent, rot, scale) if node else mi
    def node(s, name, mesh=None, pos=None, parent=None, rot=None, scale=None):
        """pos in z-up metres; rot = quaternion xyzw already in y-up"""
        n = dict(name=name)
        if mesh is not None: n['mesh'] = mesh
        if pos is not None: n['translation'] = [float(pos[0]), float(pos[2]), float(-pos[1])]
        if rot is not None: n['rotation'] = [float(x) for x in rot]
        if scale is not None: n['scale'] = [float(x) for x in scale]
        s.j['nodes'].append(n); i = len(s.j['nodes'])-1
        if parent is None: s.j['scenes'][0]['nodes'].append(i)
        else: s.j['nodes'][parent].setdefault('children', []).append(i)
        return i
    def save(s, path):
        j = {k: v for k, v in s.j.items() if v or k in ('scene',)}
        while len(s.b) % 4: s.b.append(0)
        j['buffers'] = [dict(byteLength=len(s.b))]; d = json.dumps(j, separators=(',', ':')).encode(); d += b' '*(-len(d) % 4)
        with open(path, 'wb') as f: f.write(struct.pack('<III', 0x46546C67, 2, 28+len(d)+len(s.b))+struct.pack('<II', len(d), 0x4E4F534A)+d+struct.pack('<II', len(s.b), 0x004E4942)+s.b)
        print(os.path.basename(path), round(os.path.getsize(path)/1e6, 2), 'MB', flush=True)
