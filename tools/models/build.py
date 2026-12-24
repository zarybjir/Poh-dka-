"""Geometry stage shared by all aircraft: components -> parts, subdivision, control-surface cuts, wells, pilot, export, LOD."""
from lib import *
from bake import unwrap, bake
import bake as bk
import cv2, sys, re
from scipy.interpolate import RBFInterpolator
from mathutils.bvhtree import BVHTree
KIND=dict(hull=0,prop=1,interior=2,pilot=3,tyre=4,exhaust=5,detail=6)

def attr(o,name,val):
    a=o.data.attributes.get(name) or o.data.attributes.new(name,'INT','FACE')
    a.data.foreach_set('value',np.broadcast_to(np.asarray(val,np.int32),len(o.data.polygons)).astype(np.int32).copy())
def getattr_(o,name):
    b=np.empty(len(o.data.polygons),np.int32); o.data.attributes[name].data.foreach_get('value',b); return b

def subdivide(o,levels=1,crease=30):
    """Catmull-Clark with creased hard edges; hides the coarse facets of the silhouettes"""
    bm=bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.join_triangles(bm,faces=bm.faces,angle_face_threshold=math.radians(12),angle_shape_threshold=math.radians(50),cmp_materials=True)
    cl=bm.edges.layers.float.get('crease_edge') or bm.edges.layers.float.new('crease_edge')
    a=math.radians(crease)
    for e in bm.edges: e[cl]=0. if len(e.link_faces)==2 and e.calc_face_angle(0)<a else 1.
    bm.to_mesh(o.data); bm.free()
    m=o.modifiers.new('s','SUBSURF'); m.levels=levels; m.boundary_smooth='PRESERVE_CORNERS'; sel([o]); bpy.ops.object.modifier_apply(modifier='s')

def cut(o,p0,p1,name,thick='z',hmax=.5,depth=3.,cap=True):
    """cut everything behind the hinge p0->p1 (within the hinge's span) into a new object; caps the openings"""
    p0,p1=Vector(p0),Vector(p1); ax=(p1-p0); L=ax.length; ax.normalize(); th=Vector((0,0,1)) if thick=='z' else Vector((1,0,0))
    back=ax.cross(th).normalized(); back=back if back.y<0 else -back
    def inside(c,m=0.): d=c-p0; return -m<d.dot(ax)<L+m and -m<d.dot(back)<depth and abs(d.dot(th))<hmax
    bm=bmesh.new(); bm.from_mesh(o.data)
    planes=[(p0,back),(p0,ax),(p1,ax)]
    for co,no in planes:
        fs=[f for f in bm.faces if any(inside(v.co,.02) for v in f.verts) or inside(f.calc_center_median(),.05)]
        es={e for f in fs for e in f.edges}; vs={v for f in fs for v in f.verts}
        bmesh.ops.bisect_plane(bm,geom=list(vs)+list(es)+fs,dist=1e-5,plane_co=co,plane_no=no)
    fl=[f for f in bm.faces if inside(f.calc_center_median())]
    keep=set(fl)
    sub=bmesh.new(); 
    for f in bm.faces: f.select=f in keep
    bm.to_mesh(o.data); bm.free()
    mask=np.empty(len(o.data.polygons),bool); o.data.polygons.foreach_get('select',mask)
    n=split_faces(o,mask,name)
    if cap and n:
        for ob in(n,o):
            bm=bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-5)
            for co,no in planes:
                es=[e for e in bm.edges if len(e.link_faces)==1 and all(abs((v.co-co).dot(no))<1e-4 for v in e.verts) and inside((e.verts[0].co+e.verts[1].co)/2,.003)]
                if len(es)>2:
                    r=bmesh.ops.triangle_fill(bm,edges=es,use_beauty=True,use_dissolve=False)
            bm.to_mesh(ob.data); bm.free()
    return n

def sdf(x,y,shapes):
    d=np.full(x.shape,1e9)
    for s in shapes:
        if s[0]=='c':
            a=np.array(s[1:3]); b=np.array(s[3:5]); ba=b-a; t=np.clip(((x-a[0])*ba[0]+(y-a[1])*ba[1])/max(ba@ba,1e-9),0,1); e=np.hypot(x-a[0]-t*ba[0],y-a[1]-t*ba[1])-s[5]
        else:
            cx,cy,hx,hy=(s[1]+s[3])/2,(s[2]+s[4])/2,(s[3]-s[1])/2,(s[4]-s[2])/2; r=.04; qx=np.abs(x-cx)-hx+r; qy=np.abs(y-cy)-hy+r; e=np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0)-r
        d=np.minimum(d,e)
    return d

def cover(o,shapes,step=.045,off=.003,zmax=None):
    """close a wheel well: skin patch interpolated from the surrounding lower surface"""
    pts=np.array([[s[1],s[2]] for s in shapes]+[[s[3],s[4]] for s in shapes]); r=max([s[5] for s in shapes if s[0]=='c']+[0])+.3
    x0,y0=pts.min(0)-r; x1,y1=pts.max(0)+r; X,Y=np.meshgrid(np.arange(x0,x1,step),np.arange(y0,y1,step)); D=sdf(X,Y,shapes)
    bm=bmesh.new(); bm.from_mesh(o.data); T=BVHTree.FromBMesh(bm)
    ring=(D>.03)&(D<.17); P=[];Z=[]
    for x,y in zip(X[ring],Y[ring]):
        h=T.ray_cast(Vector((x,y,-6)),Vector((0,0,1)))
        if h[0] and h[1].z<-.2 and (zmax is None or h[0].z<zmax): P.append((x,y)); Z.append(h[0].z)
    P=np.array(P); Z=np.array(Z)
    for _ in range(5):   # rays that slipped through gaps in the skin are outliers
        B=np.stack([np.ones(len(P)),P[:,0],P[:,1],P[:,0]**2,P[:,0]*P[:,1],P[:,1]**2],1); q=np.abs(B@np.linalg.lstsq(B,Z,rcond=None)[0]-Z); g_=q<=max(3*np.median(q),.05); P,Z=P[g_],Z[g_]
    f=RBFInterpolator(P,Z,smoothing=1e-3,kernel='thin_plate_spline',neighbors=60)
    # clip the grid to the outline by projecting border vertices onto it
    g=.012; e=1e-3; gx=(sdf(X+e,Y,shapes)-sdf(X-e,Y,shapes))/(2*e); gy=(sdf(X,Y+e,shapes)-sdf(X,Y-e,shapes))/(2*e)
    out=(D>g); near=out&(D<step*1.5); X=np.where(near,X-gx*(D-g),X); Y=np.where(near,Y-gy*(D-g),Y); ok=(~out)|near
    zz=np.zeros_like(X); zz[ok]=f(np.stack([X[ok],Y[ok]],1))-off
    zz[ok]=np.clip(zz[ok],Z.min()-.02,Z.max()+.02)
    m=bpy.data.meshes.new('cover'); idx=-np.ones(X.shape,int); idx[ok]=np.arange(ok.sum()); v=np.stack([X[ok],Y[ok],zz[ok]],1); F=[]
    ny,nx=X.shape; ins=~out
    for j in range(ny-1):
        for i in range(nx-1):
            q=[(j,i),(j+1,i),(j+1,i+1),(j,i+1)]
            if all(ok[a] for a in q) and any(ins[a] for a in q): F.append([idx[a] for a in q])
    m.from_pydata(v.tolist(),[],F); n=bpy.data.objects.new('cover',m); bpy.context.scene.collection.objects.link(n); m.uv_layers.new(name='src'); bm.free(); return n

def sphere(c,r,seg=20,ring=12,sc=(1,1,1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=ring,radius=r,location=c); o=bpy.context.object; o.scale=sc; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); return o
def box(c,s,bev=.02,seg=2,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=c,rotation=rot); o=bpy.context.object; o.scale=s; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bev: m=o.modifiers.new('b','BEVEL'); m.width=bev; m.segments=seg; bpy.ops.object.modifier_apply(modifier='b')
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); return o
def cyl(p0,p1,r0,r1=None,seg=20,caps=True):
    p0,p1=Vector(p0),Vector(p1); d=p1-p0; bpy.ops.mesh.primitive_cone_add(vertices=seg,radius1=r0,radius2=r0 if r1 is None else r1,depth=d.length,location=(p0+p1)/2,rotation=d.to_track_quat('Z','Y').to_euler(),end_fill_type='NGON' if caps else 'NOTHING'); o=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); return o

def simple_mat(name,col,rough=.6,metal=0.):
    m=bpy.data.materials.get(name)
    if m: return m
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=tuple(col)+(1,); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; return m
def lin(c): return tuple(((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in c)

def pilot(eye,jet=False,helmet=(.86,.86,.84)):
    x,y,z=eye; mk=[]
    def add(o,m): o.data.materials.clear(); o.data.materials.append(m); mk.append(o)
    suit=simple_mat('p_suit',lin((.27,.29,.2)),.9); hm=simple_mat('p_helm',lin(helmet),.35); vis=simple_mat('p_visor',lin((.03,.03,.035)),.08); skin=simple_mat('p_skin',lin((.72,.53,.42)),.6); strap=simple_mat('p_strap',lin((.55,.5,.38)),.9); mask=simple_mat('p_mask',lin((.08,.08,.075)),.6)
    add(sphere((x,y-.045,z+.025),.135,24,16,(.93,1.08,1.05)),hm); add(sphere((x,y+.02,z-.035),.098,16,12,(.85,.95,1.15)),skin)
    add(sphere((x,y+.03,z+.01),.112,20,10,(.92,.95,.52)),vis); add(sphere((x,y+.075,z-.085),.052,12,8,(1,1,1.1)),mask); add(cyl((x,y+.11,z-.11),(x+.09,y+.02,z-.33),.017,seg=8),mask)
    add(cyl((x,y-.05,z-.12),(x,y-.05,z-.2),.065,seg=14),skin)
    t=box((x,y-.07,z-.44),(.36,.22,.5),.09,4); add(t,suit)
    for s in(-1,1):
        add(sphere((x+s*.185,y-.06,z-.27),.095,14,10),suit); add(cyl((x+s*.2,y-.05,z-.28),(x+s*.235,y+.06,z-.52),.066,.055,12),suit); add(cyl((x+s*.235,y+.06,z-.52),(x+s*.1,y+.3,z-.56),.055,.042,12),suit); add(sphere((x+s*.09,y+.32,z-.56),.05,10,8),mask)
        add(box((x+s*.085,y+.045,z-.42),(.045,.02,.42),.005,1),strap)
        add(cyl((x+s*.1,y-.02,z-.68),(x+s*.14,y+.42,z-.62),.085,.07,12),suit)
    o=join(mk,'pilot'); o.data.uv_layers.new(name='src') if not o.data.uv_layers else setattr(o.data.uv_layers[0],'name','src'); return o

# ---------------------------------------------------------------- materials / export
def pbr_material(name,stem):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    def tex(k,cs):
        n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(f'{stem}_{k}.png'); n.image.colorspace_settings.name=cs; n.image.name=f'{os.path.basename(stem)}_{k}'
        u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='atlas'; nt.links.new(u.outputs[0],n.inputs[0]); return n
    nt.links.new(tex('col','sRGB').outputs[0],b.inputs['Base Color'])
    o=tex('orm','Non-Color'); sp=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(o.outputs[0],sp.inputs[0]); nt.links.new(sp.outputs[1],b.inputs['Roughness']); nt.links.new(sp.outputs[2],b.inputs['Metallic'])
    g=bpy.data.node_groups.get('glTF Material Output')
    if not g: g=bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree'); g.interface.new_socket('Occlusion',in_out='INPUT',socket_type='NodeSocketFloat')
    gn=nt.nodes.new('ShaderNodeGroup'); gn.node_tree=g; nt.links.new(sp.outputs[0],gn.inputs[0])
    nm=nt.nodes.new('ShaderNodeNormalMap'); nm.uv_map='atlas'; nt.links.new(tex('nrm','Non-Color').outputs[0],nm.inputs['Color']); nt.links.new(nm.outputs[0],b.inputs['Normal']); return m

def glass_material(col=(.10,.13,.14),alpha=.22):
    m=bpy.data.materials.new('glass'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=col+(1,); b.inputs['Alpha'].default_value=alpha; b.inputs['Roughness'].default_value=.04; b.inputs['Metallic'].default_value=0; m.surface_render_method='BLENDED'; m.use_backface_culling=False; return m

def export(path,obs,q=90):
    os.makedirs(os.path.dirname(path),exist_ok=True); sel(obs)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_image_format='WEBP',export_image_quality=q,export_tangents=False,export_animations=False,export_skins=False,export_morph=False,export_attributes=False,export_vertex_color='NONE',export_extras=False)

def finish_uvs(o):
    for n in [u.name for u in o.data.uv_layers if u.name!='atlas']: o.data.uv_layers.remove(o.data.uv_layers[n])
    for a in [a.name for a in o.data.attributes if a.name in('part','obj','src_obj','crease_edge')]: o.data.attributes.remove(o.data.attributes[a])
def report(path):
    import struct
    b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); t=sum(j['accessors'][p['indices']]['count']//3 for m in j['meshes'] for p in m['primitives'])
    print('EXPORT',path,len(b)//1024,'KB tris',t,'nodes',[x['name'] for x in j['nodes']],'mats',[m['name'] for m in j['materials']]); return t
