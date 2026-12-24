"""Shared bpy/numpy helpers for the aircraft pipeline.
Working frame (Blender): nose +Y, up +Z, right wing +X, metres. glTF export turns that into nose -Z, up +Y, right +X."""
import bpy, bmesh, math, os, glob, json
import numpy as np
from mathutils import Matrix, Vector
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

W='/tmp/claude-0/s/607502375828/scratchpad/models'
SRC=W+'/src'; OUT='/home/user/poh-dka-/game/models'; HDRI=W+'/hdri/sky.hdr'

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.render.threads_mode='FIXED'; s.render.threads=int(os.environ.get('THREADS','2'))
    return s

def sel(obs,active=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=active or obs[0]

def load(uid,rotz=0.0,scale=1.0,pre=None,drop=None,rot=None,pitch=0.,off=(0,0,0)):
    """import a source GLB, bake all transforms, join to one object 'src' in the working frame"""
    f=glob.glob(f'{SRC}/{uid}*.glb')[0]
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f)
    obs=[o for o in bpy.data.objects if o not in before]
    ms=[o for o in obs if o.type=='MESH' and len(o.data.polygons) and not (drop and drop(o))]
    M=Matrix.Scale(scale,4)@Matrix.Rotation(math.radians(rotz),4,'Z')
    if rot: M=M@rot
    M=Matrix.Translation(Vector(off))@Matrix.Rotation(math.radians(-pitch),4,'X')@M
    bpy.context.view_layer.update()
    mats=[(o,o.matrix_world.copy()) for o in ms]
    for o,m in mats:
        if o.data.users>1: o.data=o.data.copy()
        o.parent=None; o.modifiers.clear(); o.vertex_groups.clear()
        if o.data.shape_keys: o.shape_key_clear()
        a=o.data.attributes.get('src_obj') or o.data.attributes.new('src_obj','INT','FACE')
        a.data.foreach_set('value',[mats.index((o,m))]*len(o.data.polygons))
        o.matrix_world=Matrix(); o.data.transform(M@m)
        if (M@m).determinant()<0: o.data.flip_normals()
    for o in obs:
        if o not in ms: bpy.data.objects.remove(o)
    names=[o.name for o in ms]
    sel(ms); bpy.ops.object.join(); o=bpy.context.view_layer.objects.active; o.name='src'
    # one uv layer called 'src'
    uv=o.data.uv_layers
    if len(uv)==0: uv.new(name='src')
    keep=uv[0].name
    for n in [u.name for u in uv if u.name!=keep]: uv.remove(uv[n])
    uv[0].name='src'
    for i in range(len(o.data.color_attributes)-1,-1,-1): o.data.color_attributes.remove(o.data.color_attributes[i])
    return o,names

def weld(o,d=1e-4):
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=d)
    bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=d*.1)
    bm.to_mesh(o.data); bm.free(); o.data.update()
    if o.data.has_custom_normals: 
        sel([o]); bpy.ops.mesh.customdata_custom_splitnormals_clear()

def arr(o):
    me=o.data; n=len(me.vertices); v=np.empty(n*3,np.float32); me.vertices.foreach_get('co',v)
    return v.reshape(-1,3)

def faces(o):
    me=o.data; nf=len(me.polygons)
    ls=np.empty(nf,np.int32); lt=np.empty(nf,np.int32); mi=np.empty(nf,np.int32)
    me.polygons.foreach_get('loop_start',ls); me.polygons.foreach_get('loop_total',lt); me.polygons.foreach_get('material_index',mi)
    lv=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',lv)
    fid=np.repeat(np.arange(nf),lt)
    return ls,lt,mi,lv,fid

def comps(o):
    """connected components -> per-face component id (0 = largest) + table"""
    v=arr(o); ls,lt,mi,lv,fid=faces(o)
    first=lv[ls][fid]; n=len(v)
    _,lab=connected_components(coo_matrix((np.ones(len(lv),np.int8),(first,lv)),shape=(n,n)),directed=False)
    fl=lab[lv[ls]]; u,inv,cnt=np.unique(fl,return_inverse=True,return_counts=True)
    order=np.argsort(-cnt,kind='stable'); rank=np.empty_like(order); rank[order]=np.arange(len(order))
    fc=rank[inv]; tri=np.bincount(fc,weights=lt-2).astype(int)
    lo=np.full((len(u),3),1e9); hi=-lo; lc=fc[fid]
    for k in range(3):
        np.minimum.at(lo[:,k],lc,v[lv,k]); np.maximum.at(hi[:,k],lc,v[lv,k])
    m0=np.zeros(len(u),int); m0[fc]=mi
    return fc,dict(tri=tri,lo=lo,hi=hi,mat=m0)

def split_faces(o,mask,name):
    """move the masked faces to a new object"""
    mask=np.asarray(mask,bool)
    if not mask.any(): return None
    n=o.copy(); n.data=o.data.copy(); n.name=name; bpy.context.scene.collection.objects.link(n)
    for ob,m in((n,~mask),(o,mask)):
        bm=bmesh.new(); bm.from_mesh(ob.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm,geom=[bm.faces[i] for i in np.nonzero(m)[0]],context='FACES'); bm.to_mesh(ob.data); bm.free()
    return n

def centroid(o):
    v=arr(o); ls,lt,mi,lv,fid=faces(o); c=np.zeros((len(ls),3)); 
    for k in range(3): c[:,k]=np.bincount(fid,weights=v[lv,k])/lt
    return c

def tris(o): return int(sum(p.loop_total-2 for p in o.data.polygons))

def decimate(o,target,uvkeep=False):
    t=tris(o)
    if t<=target: return
    m=o.modifiers.new('d','DECIMATE'); m.ratio=target/t; m.use_collapse_triangulate=True
    sel([o]); bpy.ops.object.modifier_apply(modifier='d')

def smooth(o,ang=38):
    sel([o]); bpy.ops.object.shade_smooth(); 
    bm=bmesh.new(); bm.from_mesh(o.data); a=math.radians(ang)
    for e in bm.edges: e.smooth = len(e.link_faces)==2 and e.calc_face_angle(0)<a
    bm.to_mesh(o.data); bm.free()

def recalc(o):
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()

def join(obs,name):
    obs=[o for o in obs if o]
    sel(obs); 
    if len(obs)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active; o.name=name; o.data.name=name; return o

def empty(name,loc,parent=None,rot=None):
    e=bpy.data.objects.new(name,None); e.empty_display_size=.2; bpy.context.scene.collection.objects.link(e)
    e.matrix_world=Matrix.Translation(Vector(loc))@(rot.to_4x4() if rot else Matrix())
    if parent: set_parent(e,parent)
    return e

def set_parent(c,p):
    bpy.context.view_layer.update(); mw=c.matrix_world.copy(); c.parent=p; c.matrix_parent_inverse=Matrix(); c.matrix_local=p.matrix_world.inverted()@mw

def pivot(o,loc,xaxis=None,yaxis=None,zaxis=None):
    """put the object's origin at loc and orient local axes: glTF X = Blender X, glTF Y = Blender Z, glTF Z = -Blender Y"""
    if xaxis is not None:
        x=Vector(xaxis).normalized(); z=Vector((0,0,1)); z=(z-x*z.dot(x)).normalized(); y=z.cross(x)
    elif zaxis is not None:
        z=Vector(zaxis).normalized(); y=Vector((0,1,0)); y=(y-z*y.dot(z)).normalized(); x=y.cross(z)
    elif yaxis is not None:
        y=Vector(yaxis).normalized(); z=Vector((0,0,1)); z=(z-y*z.dot(y)).normalized(); x=y.cross(z)
    else: x,y,z=Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))
    M=Matrix((x,y,z)).transposed().to_4x4(); M.translation=Vector(loc)
    o.data.transform(M.inverted()); o.matrix_world=M
