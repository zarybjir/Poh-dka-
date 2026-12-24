"""Player aircraft. usage: python aircraft.py <id> [geo] [paint] [export]   (stages are cached in the work directory)"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build import *
WK=W+'/work'; os.makedirs(WK,exist_ok=True)
A=np.array
CFG=dict(
 zlin=dict(uid='c2d943',cg=(0,.95,-.12),eye=(0,.14,.40),res=2048,
   drop=lambda c: False, spinner=[('Propeller',2.955,9)], blades=lambda c:'Propeller' if c['lo'][1]>2.9 else None,
   surf=[('AileronR',(2.51,.71,-.4),(4.19,.775,-.4)),('AileronL',(-4.19,.775,-.4),(-2.51,.71,-.4)),('ElevatorR',(.1,-2.565,.4),(1.75,-2.585,.4)),('ElevatorL',(-1.75,-2.585,.4),(-.1,-2.565,.4))],
   rudder=lambda c: c['lo'][1]<-3.15 and c['hi'][2]>.38 and abs(c['lo'][0])<.1, rud_hinge=((0,-2.55,-.1),(0,-2.66,1.2)),
   tyre=lambda c: c['tri']==1600, tris=60000),
 warhawk=dict(uid='4Wh27',cg=(0,1.15,-.05),eye=(0,.32,.86),res=4096,
   drop=lambda c: (c['lo'][2]<-.6 and c['hi'][2]<-.4 and abs(c['lo'][0])>.8 and c['tri']!=1600) or (c['hi'][1]<-3 and c['hi'][2]<.12) or (c['hi']-c['lo'])[1]>4 and c['tri']<500,
   blades=lambda c:'Propeller' if c['lo'][1]>3.9 else None, spinner=[],
   surf=[('AileronR',(3.12,.57,0),(5.16,1.02,0)),('AileronL',(-5.16,1.02,0),(-3.12,.57,0)),('ElevatorR',(.12,-4.1,.6),(1.95,-4.1,.6)),('ElevatorL',(-1.95,-4.1,.6),(-.12,-4.1,.6))],
   rudder=lambda c: c['lo'][1]<-4.75 and c['hi'][2]>1.5, rud_hinge=((0,-4.0,.0),(0,-4.0,1.7)), wells='p40', tyre=lambda c: c['tri']==1600, tris=60000),
 mb5=dict(uid='7Bj1jv',cg=(0,1.05,-.2),eye=(0,.62,.98),res=2048,
   drop=lambda c: (c['lo'][2]<-1. and abs(c['lo'][0])>1.8) or (c['hi'][1]<-3.7 and c['hi'][2]<-.4),
   blades=lambda c: None if c['lo'][1]<4.6 else ('Propeller' if (c['lo'][1]+c['hi'][1])/2>5.02 else 'Propeller2'), spinner=[('Propeller',5.02,9),('Propeller2',4.665,5.02)],
   delbox=[((-1.2,.4,-3),(1.2,1.9,-.85),lambda n:abs(n[0])>.5),((.5,.3,-3),(.75,1.9,-.80),lambda n:True),((-.75,.3,-3),(-.5,1.9,-.80),lambda n:True)],
   covers=[[('c',s*1.07,1.17,s*1.071,1.17,.5),('c',s*1.3,1.2,s*2.4,1.46,.17),('b',min(s*.58,s*1.1),.66,max(s*.58,s*1.1),1.5)] for s in(-1,1)],
   surf=[('AileronR',(3.18,.26,-.4),(5.2,.61,-.3)),('AileronL',(-5.2,.61,-.3),(-3.18,.26,-.4)),('ElevatorR',(.16,-4.13,.48),(2.4,-4.13,.48)),('ElevatorL',(-2.4,-4.13,.48),(-.16,-4.13,.48))],
   elev_comp=lambda c: c['hi'][1]<-2.9 and c['hi'][0]>2 , rudder=None, rud_cut=((0,-4.95,-.6),(0,-4.95,2.4)), tris=60000),
 trojan=dict(uid='aea092',cg=(0,1.35,-.25),eye=(0,1.62,1.13),res=2048,
   drop=lambda c: (c['lo'][2]<-1.1 and c['hi'][2]<-.55) or (c['lo'][2]<-.95 and c['hi'][2]<-.6 and abs(c['lo'][0]+c['hi'][0])<.8) or (c['hi'][1]<-1.9 and c['hi'][2]<-.75) or (c['lo'][2]<-1.15 and .4<c['lo'][1] and c['hi'][1]<1.95 and c['size']<1.5 and abs(c['lo'][0]+c['hi'][0])>2) ,
   blades=lambda c:'Propeller' if c['lo'][1]>4.46 else None, spinner=[],
   delbox=[((-2.6,.7,-3),(2.6,1.8,-1.005),lambda n:True),((2.02,.7,-3),(2.6,1.8,-.92),lambda n:True),((-2.6,.7,-3),(-2.02,1.8,-.92),lambda n:True)],
   covers=[[('b',-.21,1.97,.21,3.62)]]+[[('b',min(s*.1,s*1.45),.84,max(s*.1,s*1.45),1.66),('b',min(s*1.3,s*2.05),.9,max(s*1.3,s*2.05),1.55)] for s in(-1,1)],
   surf=[('AileronR',(3.73,.83,-.3),(5.91,.955,-.2)),('AileronL',(-5.91,.955,-.2),(-3.73,.83,-.3)),('ElevatorR',(.27,-3.6,.2),(2.5,-3.66,.2)),('ElevatorL',(-2.5,-3.66,.2),(-.27,-3.6,.2))],
   rudder=None, rud_cut=((0,-4.2,-.63),(0,-4.44,2.2)), delz=[(1.95,2.7,.6,1.7,-1.0)], tris=52000),
 viper=dict(uid='ab6694',cg=(0,.05,-.55),eye=(0,2.86,-.03),res=2048,
   drop=lambda c: (c['lo'][2]<-1.25 and c['hi'][2]<-1.) or (c['hi'][2]<-1.0 and c['lo'][1]>3.9) or (c['lo'][2]<-1.07 and 1.0<min(abs(c['lo'][0]),abs(c['hi'][0]))<1.4 and c['size']<.8) ,
   blades=lambda c:None, spinner=[], delbox=[],
   covers=[[('b',min(s*.95,s*1.62),-.35,max(s*.95,s*1.62),.4)] for s in(-1,1)]+[[('b',-.20,4.16,.20,4.78)]],
   surf=[('AileronR',(3.3,-.685,-.8),(4.985,-.775,-.7)),('AileronL',(-4.985,-.775,-.7),(-3.3,-.685,-.8)),('ElevatorR',(.47,-4.745,-.3),(2.1,-4.87,-.3)),('ElevatorL',(-2.1,-4.87,-.3),(-.47,-4.745,-.3))],
   rudder=None, rud_cut=((0,-3.98,.21),(0,-4.28,1.41)), tris=70000, jet=True),
)
import time
T0=time.time()
def log(*a): print('[%.0fs]'%(time.time()-T0),*a,flush=True)
def geo(id):
    c=CFG[id]; s=reset(); o,_=load(c['uid'],-90); mats=[m.name if m else '' for m in o.data.materials]
    ls,lt,mi,lv,fid=faces(o); g=split_faces(o,np.isin(mi,[i for i,m in enumerate(mats) if re.search('trans|glass',m,re.I)]),'glassraw'); weld(o); weld(g)
    # glass: keep only canopy-size pieces
    fc,t=comps(g); big=(t['hi']-t['lo']).max(1)>.3; split_faces(g,~big[fc],'x') and bpy.data.objects.remove(bpy.data.objects['x'])
    fc,t=comps(o); n=len(t['tri']); size=(t['hi']-t['lo']).max(1); C=[dict(lo=t['lo'][i],hi=t['hi'][i],tri=t['tri'][i],mat=mats[t['mat'][i]],size=size[i]) for i in range(n)]
    hull=0; cls=np.zeros(n,int); names=['Body']; prop={}
    drop=np.zeros(n,bool); kind=np.full(n,KIND['hull']); objn=np.zeros(n,int); OB=['Body','Propeller','Propeller2','AileronL','AileronR','Elevator','Rudder']
    for i,k in enumerate(C):
        ismain=i==hull
        if ismain: continue
        if c['drop'](k): drop[i]=True; continue
        if k['size']<.055 or (k['size']<.12 and k['tri']>500): drop[i]=True; continue
        b=c['blades'](k)
        if b: objn[i]=OB.index(b); kind[i]=KIND['prop']; continue
        if c.get('rudder') and c['rudder'](k): objn[i]=OB.index('Rudder'); continue
        if c.get('tyre') and c['tyre'](k): kind[i]=KIND['tyre']; continue
        if not re.search('texture|DefaultWhite$|DefaultWhite.0',k['mat']) or k['size']<.3 and k['tri']>400: kind[i]=KIND['interior'] if k['lo'][1]<c['eye'][1]+1.6 else KIND['detail']
    if id=='trojan':
        for i,k in enumerate(C):
            if k['lo'][1]>3.75 and k['hi'][1]<4.5 and i!=hull and k['mat'].endswith('DefaultWhite'): kind[i]=KIND['detail']
            if k['tri']==288 and k['lo'][1]>3.4: kind[i]=KIND['exhaust']
    if id in('warhawk','mb5'):
        for i,k in enumerate(C):
            if k['lo'][1]>2.4 and k['hi'][1]<4.6 and k['size']<.35 and abs(k['lo'][0])>.3 and i!=hull: kind[i]=KIND['exhaust']
    attr(o,'part',kind[fc]); attr(o,'obj',objn[fc]); attr(o,'cid',fc)
    if drop.any(): split_faces(o,drop[fc],'dropped'); 
    fc=getattr_(o,'cid')
    det=np.isin(kind[fc],[KIND['interior'],KIND['detail'],KIND['tyre']])
    D=split_faces(o,det,'det')
    if c.get('wells')=='p40':   # main wheels lie flat in the open wells
        dc=getattr_(D,'cid'); 
        for sd in(-1,1):
            ids=[i for i in range(n) if C[i]['tri']==1600 and C[i]['lo'][1]>0 and np.sign(C[i]['lo'][0])==sd]
            w=split_faces(D,np.isin(getattr_(D,'cid'),ids),'w'); v=arr(w); ce=(v.min(0)+v.max(0))/2
            w.data.transform(Matrix.Translation((sd*1.045,.965,-.52))@Matrix.Rotation(math.radians(90),4,'Y')@Matrix.Translation(-Vector(ce))); D=join([D,w],'det')
    bpy.data.objects.remove(bpy.data.objects['dropped']) if 'dropped' in bpy.data.objects else 0
    P=split_faces(o,getattr_(o,'part')==KIND['prop'],'propraw')
    ce=centroid(o); 
    for lo,hi,fn in c.get('delbox',[]):
        ce=centroid(o); N=np.empty(len(o.data.polygons)*3,np.float32); o.data.polygons.foreach_get('normal',N); N=N.reshape(-1,3)
        m=(ce>A(lo)).all(1)&(ce<A(hi)).all(1)&A([bool(fn(x)) for x in N]); m&=getattr_(o,'cid')==hull; print('delbox',m.sum())
        if m.any(): split_faces(o,m,'x'); bpy.data.objects.remove(bpy.data.objects['x'])
    for x0,x1,y0,y1,zl in c.get('delz',[]):   # faces of open gear doors that reach below the skin
        v=arr(o); ls,lt,mi,lv,fid=faces(o); ax=np.abs(v[:,0]); b=(ax>x0)&(ax<x1)&(v[:,1]>y0)&(v[:,1]<y1)&(v[:,2]<zl); m=np.zeros(len(ls),bool); np.logical_or.at(m,fid,b[lv]); print('delz',b.sum(),m.sum())
        if m.any(): split_faces(o,m,'x'); bpy.data.objects.remove(bpy.data.objects['x'])
    log('split',tris(o)); subdivide(o,1); log('subd',tris(o)); decimate(o,c['tris']-22000); 
    if g: subdivide(g,1); smooth(g,50)
    for sh in c.get('covers',[]): 
        k=cover(o,sh); attr(k,'part',0); attr(k,'obj',0); attr(k,'cid',hull); k.data.materials.append(o.data.materials[0]); o=join([o,k],'src')
    parts={}
    for nm,ya,yb in c['spinner']:
        ce=centroid(o); 
        for yy in(ya,yb):
            bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm,geom=[*bm.verts,*bm.edges,*bm.faces],dist=1e-5,plane_co=(0,yy,0),plane_no=(0,1,0)); bm.to_mesh(o.data); bm.free()
        ce=centroid(o); q=split_faces(o,(ce[:,1]>ya)&(ce[:,1]<yb)&(np.abs(ce[:,0])<.6),nm+'sp'); attr(q,'obj',OB.index(nm)); attr(q,'part',KIND['prop']); parts[nm+'sp']=q
    log('sub'); 
    for nm,p0,p1 in c['surf']:
        if nm.startswith('Elev') and c.get('elev_comp'):
            ids=[i for i in range(n) if c['elev_comp'](C[i])]; e=split_faces(o,np.isin(getattr_(o,'cid'),ids),'etmp') if 'etmp' not in bpy.data.objects else bpy.data.objects['etmp']
            q=cut(e,p0,p1,nm,'z')
        else: q=cut(o,p0,p1,nm,'z')
        attr(q,'obj',OB.index('Elevator' if nm.startswith('Elev') else nm)); parts[nm]=q
    if 'etmp' in bpy.data.objects: o=join([o,bpy.data.objects['etmp']],'src')
    if c.get('rud_cut'):
        q=cut(o,*c['rud_cut'],'Rud','x',hmax=.14); attr(q,'obj',OB.index('Rudder')); parts['Rudder']=q
    log('cuts')
    if D:
        dk=getattr_(D,'part'); 
        for kd,tg in((KIND['interior'],9000),(KIND['detail'],14000),(KIND['tyre'],1800)):
            if (dk==kd).any():
                q=split_faces(D,getattr_(D,'part')==kd,f'd{kd}'); print('detail',kd,tris(q)); decimate(q,tg); parts[f'd{kd}']=q
        bpy.data.objects.remove(D) if len(D.data.polygons)==0 else parts.update(D=D)
    pl=pilot(c['eye'],c.get('jet')); attr(pl,'part',KIND['pilot']); attr(pl,'obj',0); attr(pl,'cid',-1); parts['pilot']=pl; parts['P']=P
    o=join([o]+[q for q in parts.values() if q],'hull'); smooth(o,36); print('hull tris',tris(o),'glass',tris(g))
    log('joined'); k=getattr_(o,'part'); w=np.ones(len(k),np.float32); w[k==KIND['interior']]=.55; w[k==KIND['detail']]=.45; w[k==KIND['tyre']]=.6; w[k==KIND['pilot']]=.8
    unwrap(o,c['res'],5,weights=w); g.name='Glass'; log('uv')
    bpy.context.view_layer.update()
    res=min(c['res'],2048); mp={}
    for kd,sm in(('pos',1),('nrm',1),('part',1),('mat',1),('color',4),('point',1)): mp[kd]=bake(o,kd,res,sm)[...,:4 if kd=='pos' else 3 if kd in('nrm','color') else 1].astype(np.float32); log('baked',kd)
    a=bake(o,'ao',res//2,24)[...,0]; a=cv2.bilateralFilter(a,5,.15,3); mp['ao']=cv2.resize(a,(res,res),interpolation=cv2.INTER_LINEAR)[...,None]
    log('ao'); np.savez(f'{WK}/{id}.npz',**mp); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{id}.blend')

def final(id):
    c=CFG[id]; bpy.ops.wm.open_mainfile(filepath=f'{WK}/{id}.blend'); o=bpy.data.objects['hull']; g=bpy.data.objects['Glass']
    OB=['Body','Propeller','Propeller2','AileronL','AileronR','Elevator','Rudder']; cg=Vector(c['cg'])
    ob=getattr_(o,'obj'); kd=getattr_(o,'part'); C=dict(c['surf'] and [(s[0],(Vector(s[1]),Vector(s[2]))) for s in c['surf']])
    o.data.materials.clear(); o.data.materials.append(pbr_material(id,f'{WK}/{id}')); g.data.materials.clear(); g.data.materials.append(glass_material())
    out={}
    for i in range(6,0,-1):
        ob=getattr_(o,'obj')
        if (ob==i).any(): out[OB[i]]=split_faces(o,ob==i,OB[i])
    out['Body']=o; o.name='Body'; out['Glass']=g
    for q in out.values(): q.data.transform(Matrix.Translation(-cg))
    def ctr(q): v=arr(q); return (v.min(0)+v.max(0))/2
    def zmid(q,pt,tol=.12):
        v=arr(q); m=np.abs(v[:,1]-pt[1])<tol; return float((v[m,2].min()+v[m,2].max())/2) if m.any() else pt[2]
    for nm in('Propeller','Propeller2'):
        if nm in out:
            v=arr(out[nm]); r=v[:,0].max(); z=(v[:,2][np.abs(v[:,0])<.06]); sp=c.get('shaft'); vv=v[v[:,1]>v[:,1].max()-.25]; cz=float((vv[:,2].min()+vv[:,2].max())/2); pivot(out[nm],(0,float((lambda f:np.median(f[np.hypot(f[:,0],f[:,2]-cz)>r*.45][:,1]))(centroid(out[nm]))),cz)); out[nm]['shaftz']=cz
    if 'Propeller2' in out:
        a,b=out['Propeller'],out['Propeller2']; z=a.location.z; M=b.matrix_world.copy(); d=z-M.translation.z; b.data.transform(Matrix.Translation((0,0,-d))); M.translation.z=z; b.matrix_world=M
    def hinge(nm,p0,p1,q):
        p0=Vector(p0)-cg; p1=Vector(p1)-cg
        for p in(p0,p1):
            v=arr(q); m=(np.abs(v[:,0]-p.x)<.12)&(np.abs(v[:,1]-p.y)<.03)
            if m.any(): p.z=float((v[m,2].min()+v[m,2].max())/2)
        pivot(q,(p0+p1)/2,xaxis=(p1-p0) if p1.x>p0.x else (p0-p1))
    for nm in('AileronL','AileronR'): hinge(nm,*C[nm],out[nm])
    p0,p1=C['ElevatorL'][0],C['ElevatorR'][1]; q=out['Elevator']; hl=(C['ElevatorR'][0]+C['ElevatorL'][1])/2; v=arr(q); m=np.abs(v[:,1]-(hl.y-cg.y))<.05; pivot(q,(0,hl.y-cg.y,float((v[m,2].min()+v[m,2].max())/2)),xaxis=(1,0,0))
    rh=c.get('rud_cut') or c['rud_hinge']; pivot(out['Rudder'],(Vector(rh[0])+Vector(rh[1]))/2-cg,zaxis=Vector(rh[1])-Vector(rh[0]))
    es=[]
    v=arr(o); tip=v[np.argmax(v[:,0])]
    E=c.get('empties',{}); 
    es+=[empty('WingtipR',tip),empty('WingtipL',(-tip[0],tip[1],tip[2])),empty('CockpitCam',Vector(c['eye'])-cg+Vector((0,.05,.02)))]
    for nm,pts in EMP[id].items():
        for i,p in enumerate(pts): es.append(empty(f'{nm}_{i+1}',Vector(p)-cg))
    for q in out.values(): finish_uvs(q)
    al=list(out.values()); T=sum(tris(q) for q in al); print('TRIS',T); mv=[]
    path=f'{OUT}/aircraft/{id}.glb'; export(path,al+es,92); report(path)
    v=np.concatenate([arr(q)@np.array(q.matrix_world)[:3,:3].T+np.array(q.matrix_world)[:3,3] for q in al]); dim=v.max(0)-v.min(0)
    # ---- lod1
    for e in es: bpy.data.objects.remove(e)
    pr=out.pop('Propeller',None); p2=out.pop('Propeller2',None); gl=out.pop('Glass')
    b=join([out['Body']]+[q for k,q in out.items() if k!='Body'],'Body'); b.parent=None
    v=arr(b)
    for im in bpy.data.images:
        if im.name.startswith(id): im.scale(512,512) if im.name.endswith('_col') else im.scale(256,256)
    lod(b,2700 if pr else 3500,.6 if id in('trojan','viper') else .25); lod(gl,220)
    ks=[b,gl]
    for q in(pr,p2):
        if q: lod(q,420 if p2 else 700); ks.append(q)
    path=f'{OUT}/aircraft/{id}_lod1.glb'; export(path,ks,85); t1=report(path)
    json.dump(dict(tris=T,length=round(float(dim[1]),2),span=round(float(dim[0]),2),height=round(float(dim[2]),2),lodtris=t1),open(f'{WK}/{id}.json','w'))
def lod(o,t,mn=.25):
    fc,tb=comps(o); size=(tb['hi']-tb['lo']).max(1); small=size<mn
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()
    if small.any() and not small.all(): fc,tb=comps(o); size=(tb['hi']-tb['lo']).max(1); split_faces(o,(size<mn)[fc],'x'); x=bpy.data.objects.get('x'); x and bpy.data.objects.remove(x)
    weldkeep(o); decimate(o,t); (tris(o)>t*1.1) and decimate(o,t); smooth(o,60)
def weldkeep(o):
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); bm.to_mesh(o.data); bm.free()
EMP=dict(
 zlin=dict(Exhaust=[(.28,2.27,-.56),(-.28,2.27,-.56)],Gun=[(.6,1.85,-.42),(-.6,1.85,-.42)]),
 warhawk=dict(Gun=[(s*x,2.18,-.2) for x in(1.725,1.855,1.985) for s in(-1,1)],Exhaust=[(s*.5,y,.38) for s in(-1,1) for y in(2.6,3.45)]),
 mb5=dict(Gun=[(s*x,2.58,-.42) for x in(2.77,3.28) for s in(-1,1)],Exhaust=[(s*.63,y,.16) for s in(-1,1) for y in(3.15,4.15)]),
 trojan=dict(Gun=[(s*2.22,2.97,-.81) for s in(-1,1)],Exhaust=[(s*.72,3.5,-.35) for s in(-1,1)]),
 viper=dict(Gun=[(s*2.78,1.55,-1.12) for s in(-1,1)],Exhaust=[(0,-5.3,-.5)]))
if __name__=='__main__':
    id=sys.argv[1]; st=sys.argv[2:] or ['geo','paint','export']
    if 'geo' in st: geo(id)
    if 'paint' in st:
        import liveries; liveries.run(id,WK,CFG[id])
    if 'export' in st: final(id)
