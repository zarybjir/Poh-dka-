"""blend/GLB objects -> npz triangle soup (V,U,N,M per tri + material names)"""
import bpy, numpy as np, sys
def mesh_arrays(me, uvname=None):
    me.calc_loop_triangles(); T = len(me.loop_triangles); L = np.empty(T*3, np.int32); me.loop_triangles.foreach_get('loops', L); mi = np.empty(T, np.int32); me.loop_triangles.foreach_get('material_index', mi)
    vi = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    n = np.empty(len(me.loops)*3, np.float32); me.corner_normals.foreach_get('vector', n); n = n.reshape(-1, 3)
    uv = np.zeros(len(me.loops)*2, np.float32)
    if me.uv_layers: (me.uv_layers[uvname] if uvname else me.uv_layers.active).data.foreach_get('uv', uv)
    uv = uv.reshape(-1, 2); return co[vi[L]].reshape(T, 3, 3), uv[L].reshape(T, 3, 2), n[L].reshape(T, 3, 3), mi.astype(np.int64)
def blend_objs(path, names, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(path) as (a, b): b.objects = [n for n in a.objects if (names(n) if callable(names) else n in names)]
    d = {}
    for o in b.objects:
        if o.type != 'MESH': continue
        v, u, n, m = mesh_arrays(o.data); nm = [x.name if x else '' for x in o.data.materials]
        d[o.name] = dict(V=v, U=u, N=n, M=m, mats=nm)
    np.savez(out, d=np.array(d, dtype=object)); return d
