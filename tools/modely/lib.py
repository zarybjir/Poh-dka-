"""Pomůcky pro modelování v bpy. Blender: Z nahoru, předek postavy míří do -Y (v Godotu +Z), levá strana postavy = +X."""
import math, os, sys
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "models")

def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def lin(c):
    if isinstance(c, str): c = c.lstrip("#"); c = [int(c[i:i+2], 16)/255 for i in (0, 2, 4)]
    return [x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c[:3]] + [1.]
TED = ""        # který model se právě staví
def mat(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)
def empty(name, loc=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(o); o.location = loc
    if parent: o.parent = parent
    return o
def obj(bm, name="m", m="hladka", c="#ffffff", parent=None, loc=(0, 0, 0), smooth=True, shade=None):
    """Z bmeshe udělá objekt s materiálem m a barvou c. shade(co, no)->násobek barvy nebo barva; výchozí mírně ztmaví spodek."""
    me = bpy.data.meshes.new(name); bm.normal_update()
    lay = bm.loops.layers.float_color.get("Col") or bm.loops.layers.float_color.new("Col"); L = lin(c)
    zs = [v.co.z for v in bm.verts]; z0, z1 = min(zs), max(zs)
    for f in bm.faces:
        f.smooth = smooth
        for l in f.loops:
            if shade: r = shade(l.vert.co, l.vert.normal)
            else: r = .78 + .22*((l.vert.co.z-z0)/max(z1-z0, 1e-6))
            if isinstance(r, (int, float)): l[lay] = [L[0]*r, L[1]*r, L[2]*r, 1.]
            else: l[lay] = lin(r)
    bm.to_mesh(me); bm.free(); me.materials.append(mat(m)); me.color_attributes.active_color_name = "Col"; me.color_attributes.render_color_index = 0
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.location = loc
    if parent: o.parent = parent
    return o
def ball(r=(1, 1, 1), loc=(0, 0, 0), sub=3, rot=None):
    if isinstance(r, (int, float)): r = (r, r, r)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bm.transform(Matrix.Translation(loc) @ (rot.to_matrix().to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*r, 1))); return bm
def box(s=(1, 1, 1), loc=(0, 0, 0), bev=.06, seg=2):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bm.transform(Matrix.Translation(loc) @ Matrix.Diagonal((*s, 1)))
    if bev: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bev, segments=seg, profile=.6, affect="EDGES")
    return bm
def lathe(pts, seg=16, loc=(0, 0, 0), cap=True):
    """Rotační těleso z profilu [(poloměr, z), ...] odspodu nahoru."""
    bm = bmesh.new(); R = []
    for r, z in pts:
        R.append([bm.verts.new((loc[0], loc[1], loc[2]+z))] if r < 1e-4 else [bm.verts.new((loc[0]+r*math.cos(a), loc[1]+r*math.sin(a), loc[2]+z)) for a in np.linspace(0, 2*math.pi, seg, False)])
    for a, b in zip(R, R[1:]):
        for i in range(seg):
            j = (i+1) % seg; q = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]; q = list(dict.fromkeys(q))
            if len(q) > 2: bm.faces.new(q)
    if cap:
        for r, f in ((R[0], True), (R[-1], False)):
            if len(r) > 1: bm.faces.new(r[::-1] if f else r)
    return bm
def tube(path, rad, seg=10, cap=True):
    """Trubice podél bodů; rad číslo nebo seznam poloměrů."""
    P = [Vector(p) for p in path]; n = len(P); rad = [rad]*n if isinstance(rad, (int, float)) else rad; bm = bmesh.new(); R = []; up = None
    for i, p in enumerate(P):
        t = (P[min(i+1, n-1)]-P[max(i-1, 0)]).normalized()
        if up is None: up = t.orthogonal().normalized()
        up = (up - t*up.dot(t)).normalized(); s = t.cross(up); R.append([bm.verts.new(p + (up*math.cos(a)+s*math.sin(a))*rad[i]) for a in np.linspace(0, 2*math.pi, seg, False)])
    for a, b in zip(R, R[1:]):
        for i in range(seg): bm.faces.new([a[i], a[(i+1) % seg], b[(i+1) % seg], b[i]])
    if cap: bm.faces.new(R[0][::-1]); bm.faces.new(R[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
def curve(p, n=12):
    """Hladká křivka (Catmull-Rom) skrz body."""
    P = [Vector(q) for q in p]; P = [P[0]*2-P[1]] + P + [P[-1]*2-P[-2]]; o = []
    for i in range(1, len(P)-2):
        for t in np.linspace(0, 1, n, False):
            a, b, c, d = P[i-1:i+3]; o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return o + [P[-2]]
def wobble(bm, amp=.05, freq=2., seed=0):
    bm.normal_update(); s = Vector((seed*7.3, seed*3.1, seed*1.7)); D = [(v, v.normal*noise.noise(v.co*freq+s)*amp) for v in bm.verts]
    for v, d in D: v.co += d
    return bm
def flat_shape(pts, th=.1, bev=.02, seg=2):
    """Vytažený obrys v rovině XZ (pts = [(x,z)]), tloušťka podél Y."""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, -th/2, z)) for x, z in pts]); r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(0, th, 0), verts=[e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if bev:
        E = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .9 and abs(e.verts[0].co.y-e.verts[1].co.y) < 1e-5]; bmesh.ops.bevel(bm, geom=E, offset=bev, segments=seg, profile=.6, affect="EDGES")
    return bm
def merge(*bms):
    o = bmesh.new()
    for b in bms: me = bpy.data.meshes.new("t"); b.to_mesh(me); b.free(); o.from_mesh(me); bpy.data.meshes.remove(me)
    return o
def move(bm, loc=(0, 0, 0), rot=(0, 0, 0), s=1):
    from mathutils import Euler
    bm.transform(Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4() @ (Matrix.Diagonal((*s, 1)) if not isinstance(s, (int, float)) else Matrix.Scale(s, 4))); return bm
def blend(parts, res=.05, smooth_it=4, dec=1.):
    """Splyne několik uzavřených bmeshů do jednoho hladkého tvaru (voxelové přesíťování). Pro organické tvary."""
    bm = merge(*parts); me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("b", me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = res; m = o.modifiers.new("s", "SMOOTH"); m.iterations = smooth_it; m.factor = .5
    if dec < 1: m = o.modifiers.new("d", "DECIMATE"); m.ratio = dec
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); bm = bmesh.new(); bm.from_mesh(e.to_mesh()); bpy.data.objects.remove(o); return bm
def join(root, keep=()):
    """Sloučí sítě přímo pod každým uzlem do jedné (méně vykreslovacích volání). Uzly v keep nechá být."""
    pass
def export(name):
    os.makedirs(OUT, exist_ok=True); p = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=p, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_texcoords=True, export_animations=False, export_materials="EXPORT", export_apply=False)
    print("ok", name, os.path.getsize(p)//1024, "kB", flush=True)
def main(reg):
    for n in sys.argv[1:] or list(reg): reset(); reg[n](); export(n)
