"""Unwrap a joined mesh, bake source colour / position / normal / AO / ids to a new atlas and expose it as numpy arrays."""
import bpy, numpy as np, os, math
from lib import *

def unwrap(o,res,margin_px=6,angle=60,weights=None):
    uv=o.data.uv_layers
    if 'atlas' in uv: uv.remove(uv['atlas'])
    n=uv.new(name='atlas'); uv.active=n; n.active_render=False
    if 'src' in uv: uv['src'].active_render=True
    sel([o]); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle),island_margin=0,area_weight=.6,correct_aspect=False,scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale()
    if weights is not None:
        bpy.ops.object.mode_set(mode='OBJECT'); _scale_faces(o,weights); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(margin_method='FRACTION',margin=margin_px/res,rotate=True,rotate_method='ANY',shape_method='AABB')
    bpy.ops.object.mode_set(mode='OBJECT')

def _scale_faces(o,w):
    d=o.data.uv_layers['atlas'].uv; a=np.empty(len(d)*2,np.float32); d.foreach_get('vector',a); lt=np.empty(len(o.data.polygons),np.int32); o.data.polygons.foreach_get('loop_total',lt)
    a=(a.reshape(-1,2)*np.repeat(w,lt)[:,None]).astype(np.float32); d.foreach_set('vector',a.ravel())

def _emit(mat,kind,idx):
    """re-route a material so that it emits one quantity; returns undo info"""
    if not mat.use_nodes: mat.use_nodes=True
    nt=mat.node_tree; out=next((n for n in nt.nodes if n.type=='OUTPUT_MATERIAL' and n.is_active_output),None) or nt.nodes.new('ShaderNodeOutputMaterial')
    old=out.inputs[0].links[0].from_socket if out.inputs[0].links else None
    em=nt.nodes.new('ShaderNodeEmission'); bs=next((n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'),None)
    def feed(sock,default):
        if sock is not None and sock.links: nt.links.new(sock.links[0].from_socket,em.inputs[0])
        else:
            v=sock.default_value if sock is not None else default
            em.inputs[0].default_value=(v,v,v,1) if isinstance(v,float) else tuple(v)[:3]+(1,)
    extra=[]
    if kind=='color': feed(bs.inputs['Base Color'] if bs else None,(.5,.5,.5,1))
    elif kind=='rough': feed(bs.inputs['Roughness'] if bs else None,.6)
    elif kind=='metal': feed(bs.inputs['Metallic'] if bs else None,0.)
    elif kind in('pos','nrm','point'):
        g=nt.nodes.new('ShaderNodeNewGeometry'); extra.append(g); nt.links.new(g.outputs[{'pos':'Position','nrm':'Normal','point':'Pointiness'}[kind]],em.inputs[0])
    elif kind=='part':
        g=nt.nodes.new('ShaderNodeAttribute'); g.attribute_name='part'; extra.append(g); nt.links.new(g.outputs['Fac'],em.inputs[0])
    elif kind=='mat': em.inputs[0].default_value=(idx,idx,idx,1)
    elif kind=='ao':
        g=nt.nodes.new('ShaderNodeAmbientOcclusion'); g.samples=8; g.inputs['Distance'].default_value=AO_DIST; extra.append(g); nt.links.new(g.outputs['AO'],em.inputs[0])
    nt.links.new(em.outputs[0],out.inputs[0])
    return nt,out,old,[em]+extra

AO_DIST=.6
def bake(o,kind,res,samples=1,margin=8,src=None,cage=.03):
    """returns HxWx4 float32, bottom row first. src: optional high-poly object (selected-to-active)"""
    s=bpy.context.scene; s.cycles.samples=samples; s.cycles.use_denoising=False; s.view_settings.view_transform='Raw' if False else s.view_settings.view_transform
    img=bpy.data.images.new('bk_'+kind,res,res,alpha=True,float_buffer=True); img.colorspace_settings.name='Non-Color'
    ems=[]; so=src or o; mats=[m for m in so.data.materials if m]
    if kind!='normal':
        for i,m in enumerate(mats): ems.append(_emit(m,kind,float(i)))
    tn=[]
    for m in o.data.materials:
        if not m: continue
        if not m.use_nodes: m.use_nodes=True
        n=m.node_tree.nodes.new('ShaderNodeTexImage'); n.image=img; m.node_tree.nodes.active=n; tn.append((m,n))
    o.data.uv_layers.active=o.data.uv_layers['atlas']
    sel([o] if src is None else [src,o],o)
    kw=dict(type='NORMAL' if kind=='normal' else 'EMIT',margin=margin,margin_type='EXTEND',use_clear=True,uv_layer='atlas')
    if src is not None: kw.update(use_selected_to_active=True,cage_extrusion=cage,max_ray_distance=cage*2.5)
    bpy.ops.object.bake(**kw)
    a=np.empty(res*res*4,np.float32); img.pixels.foreach_get(a)
    for nt,out,old,ns in ems:
        if old: nt.links.new(old,out.inputs[0])
        for n in ns: nt.nodes.remove(n)
    for m,n in tn: m.node_tree.nodes.remove(n)
    bpy.data.images.remove(img)
    return a.reshape(res,res,4)
