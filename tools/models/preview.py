"""Contact-sheet preview of GLB files (Cycles, outdoor HDRI).
usage: python preview.py --hdri sky.hdr --out DIR [--views v1,v2] [--res 480x300] [--samples 24] a.glb b.glb ...
Writes DIR/<stem>.jpg with the views side by side and prints bbox / tri / material stats."""
import bpy, sys, os, math, argparse
import numpy as np
from mathutils import Vector
VIEWS={'front':(35,18),'rear':(155,16),'top':(90,80),'side':(90,4),'rearl':(-150,14),'low':(40,-25),'close':(60,12),'chase':(176,10),'frontl':(-35,18),'nose':(5,8),'under':(150,-35)}
def setup(hdri,res,samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=samples
    s.cycles.use_denoising=True; s.render.threads_mode='FIXED'; s.render.threads=2
    s.cycles.max_bounces=5; s.cycles.transparent_max_bounces=12
    s.render.resolution_x,s.render.resolution_y=res; s.render.image_settings.file_format='PNG'
    s.view_settings.view_transform='AgX'; s.view_settings.exposure=0.3
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; nt=w.node_tree
    e=nt.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load(hdri)
    nt.links.new(e.outputs[0],nt.nodes['Background'].inputs[0])
    c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); s.collection.objects.link(co); s.camera=co; c.lens=60; c.clip_end=10000; c.clip_start=0.01
    return s,co
def bounds(obs):
    dg=bpy.context.evaluated_depsgraph_get(); lo=np.full(3,1e18); hi=-lo; tris=0
    for o in obs:
        if o.type!='MESH': continue
        ev=o.evaluated_get(dg); me=ev.to_mesh(); n=len(me.vertices)
        if n:
            a=np.empty(n*3,np.float32); me.vertices.foreach_get('co',a); a=a.reshape(-1,3); m=np.array(o.matrix_world)
            a=a@m[:3,:3].T+m[:3,3]; lo=np.minimum(lo,a.min(0)); hi=np.maximum(hi,a.max(0)); me.calc_loop_triangles(); tris+=len(me.loop_triangles)
        ev.to_mesh_clear()
    return lo,hi,tris
def main():
    a=argparse.ArgumentParser(); a.add_argument('files',nargs='+'); a.add_argument('--hdri'); a.add_argument('--out'); a.add_argument('--views',default='front,rear'); a.add_argument('--res',default='480x300'); a.add_argument('--samples',type=int,default=24); a.add_argument('--zoom',type=float,default=1); a.add_argument('--suffix',default='')
    a=a.parse_args(); res=tuple(map(int,a.res.split('x'))); os.makedirs(a.out,exist_ok=True)
    import cv2
    for f in a.files:
        stem=os.path.splitext(os.path.basename(f))[0]
        try:
            s,co=setup(a.hdri,res,a.samples); before=set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=f); obs=[o for o in bpy.data.objects if o not in before]
            for o in obs:
                if o.type in('LIGHT','CAMERA'): bpy.data.objects.remove(o)
            obs=[o for o in bpy.data.objects if o not in before]
            lo,hi,tris=bounds(obs); ctr=Vector((lo+hi)/2); r=float(np.linalg.norm(hi-lo))/2
            print(f'{stem} size={np.round(hi-lo,2)} tris={tris} objs={sum(o.type=="MESH" for o in obs)} mats={len(bpy.data.materials)} imgs={len(bpy.data.images)-1}',flush=True)
            ims=[]
            for v in a.views.split(','):
                az,el=VIEWS[v]; az=math.radians(az-90); el=math.radians(el)
                d=Vector((math.cos(az)*math.cos(el),math.sin(az)*math.cos(el),math.sin(el)))
                co.location=ctr+d*r*2.6/a.zoom; co.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
                s.render.filepath=f'/tmp/claude-0/s/607502375828/scratchpad/models/prev/_t{os.getpid()}.png'; bpy.ops.render.render(write_still=True); ims.append(cv2.imread(s.render.filepath)); os.remove(s.render.filepath)
            im=cv2.hconcat(ims) if len(ims)<4 else cv2.vconcat([cv2.hconcat(ims[i:i+2]) for i in range(0,len(ims)//2*2,2)])
            cv2.putText(im,stem[:28],(8,22),cv2.FONT_HERSHEY_SIMPLEX,.6,(255,255,255),2); cv2.imwrite(f'{a.out}/{stem}{a.suffix}.jpg',im,[1,90])
        except Exception as e: print('ERR',stem,repr(e)[:300],flush=True)
if __name__=='__main__': main()
