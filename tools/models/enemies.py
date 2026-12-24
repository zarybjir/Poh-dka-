"""Enemy aircraft built from CC-BY sources. usage: python enemies.py <id> [geo] [paint] [export]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build import *
import aircraft as ac, liveries as lv
from liveries import *
from aircraft import lod, log
from scipy.spatial import cKDTree
WK=W+'/work'
def rng(c,k): return c['lo'][k],c['hi'][k]
# ---------------------------------------------------------------- component assignment: returns (object, kind) or None to drop
def a_109(i,c):
    if i==2: return 'Body','hull'
    if i in(0,1): return 'Body','exhaust'
    if i in(3,8,9,10): return 'Propeller','prop'
    if i in(12,13): return 'Elevator','hull'
    if i in(4,5): return 'Body','hull'
    if c['hi'][2]<-.5: return None
    if c['size']<.05 or i in(11,18,22): return None
    if c['mat']=='109_Landing_Gear_and_Exausts': return None
    return 'Body','hull' if i in(21,23) or c['mat']=='109_Wings' else 'interior'
def a_p38(i,c):
    (x0,x1),(y0,y1),(z0,z1)=rng(c,0),rng(c,1),rng(c,2); ax=min(abs(x0),abs(x1))
    if i==91: return 'Elevator','hull'
    if i<=4: return 'Body','hull'
    if y0>4.1 and y1<4.3 and ax>.6 and c['size']>.5: return ('Propeller_1' if x0+x1<0 else 'Propeller_2'),'prop'
    if i in(21,22,118,119,120,121,88,82,133,151) or c['tri']==1600 or z1<-.58 or c['size']<.05: return None
    if i in(10,11,23,24,31,32): return 'Body','exhaust'
    if y0>4.7 and ax<.35 and x1-x0<.12: return 'Body','detail'
    if i>=36 and i<=39 or c['size']>.3 and c['mat'].endswith('_texture.png') : return 'Body','hull'
    if ax>.6: return ('Body','detail') if c['size']>.15 and z1>-.6 else None
    return 'Body','interior'
def a_229(i,c):
    (x0,x1),(y0,y1),(z0,z1)=rng(c,0),rng(c,1),rng(c,2); ax=min(abs(x0),abs(x1))
    if i==0: return 'Body','hull'
    if z0<-.02 or c['size']<.05 or i==1 or ax>6: return None
    if i in(52,53): return 'Body','exhaust'
    if i in(10,11,25,26) or 124<=i<=129 or 186<=i<=193: return 'Body','detail'
    if ax<.3 and y0>1.8 and c['mat']!='DefaultWhite': return 'Body','interior'
    return None if ax>.3 or y0<1.8 else ('Body','interior')
def a_drone(i,c):
    if c['mat']=='stickers' or c['size']<.02: return None
    if i==4: return 'AileronR','hull'
    if i==5: return 'AileronL','hull'
    return 'Body',{'GOLD':'exhaust','enginemetal':'exhaust','blackhole':'interior','REDLIGHT':'detail','GREENLIGHT':'detail'}.get(c['mat'],'hull')
B17T={1:'Turret_1',2:'Turret_1',62:'Turret_1',36:'Turret_2',5:'Turret_2',10:'Turret_2',34:'Turret_2',35:'Turret_2',51:'Turret_2',52:'Turret_2',42:'Turret_3',8:'Turret_3',9:'Turret_3',45:'Turret_4',3:'Turret_4',4:'Turret_4',6:'Turret_5',7:'Turret_6'}
def a_b17(i,c):
    (x0,x1),(y0,y1),(z0,z1)=rng(c,0),rng(c,1),rng(c,2); xm=(x0+x1)/2
    if i in B17T: return B17T[i],'detail' if c['mat']=='Guns' else 'hull'
    if 22<=i<=33: return 'Propeller_%d'%(1 if xm<-5.3 else 2 if xm<0 else 3 if xm<5.3 else 4),'prop'
    if i in(16,17,38,41,48,49,50,54,56,59,60,61,65,67,68,69,70,71,72): return None
    if c['mat']=='Guns': return 'Body','detail'
    if 18<=i<=21: return 'Body','detail'
    return 'Body','hull'
def loft(o,xc,y0,y1,zc0,zc1,n=26,m=25,a=(92,268),w=.0):
    """skin patch between two fuselage stations (closes open wheel bays of booms)"""
    bm=bmesh.new(); bm.from_mesh(o.data); T=BVHTree.FromBMesh(bm); th=np.radians(np.linspace(*a,m)); R=[]
    for y,zc in((y0,zc0),(y1,zc1)):
        r=[]
        for t in th:
            d=Vector((math.sin(t),0,math.cos(t))); c=Vector((xc,y,zc)); h=T.ray_cast(c+d*2,-d); r.append((h[0]-c).length if h[0] else .3)
        R.append(gaussian_filter1d(np.array(r),1.))
    bm.free(); V=[];F_=[]
    for j in range(n):
        f=j/(n-1); g=f*f*(3-2*f); y=y0+(y1-y0)*f; zc=zc0+(zc1-zc0)*g
        for k,t in enumerate(th): r=R[0][k]*(1-g)+R[1][k]*g; V.append((xc+math.sin(t)*r,y,zc+math.cos(t)*r))
    for j in range(n-1):
        for k in range(m-1): q=(j*m+k,j*m+k+1,(j+1)*m+k+1,(j+1)*m+k); F_.append(q if y1<y0 else q[::-1])
    me=bpy.data.meshes.new('loft'); me.from_pydata(V,[],F_); me.uv_layers.new(name='src'); q=bpy.data.objects.new('loft',me); bpy.context.scene.collection.objects.link(q); return q
S2=(-1,1); srt=lambda a,b:(min(a,b),max(a,b))
def bx(s,x0,y0,x1,y1): a,b=srt(s*x0,s*x1); return ('b',a,y0,b,y1)
CFG=dict(
 e1=dict(uid='5a14d8',load=dict(rotz=180,pitch=16.45,off=(0,-10,-6)),post=1.12,cg=(0,.75,-.12),eye=(0,.08,.46),res=2048,tris=34500,assign=a_109,sub=1,
   dec={('Body','hull'):22500,('Body','exhaust'):900,('Propeller','prop'):3200,('Elevator','hull'):1500,('Body','interior'):900},glass='Glass',glasstris=700,pil=1500,
   covers=[[('c',s*1.33,.90,s*1.331,.90,.29),('c',s*1.1,.94,s*.52,1.10,.085)] for s in S2],
   surf=[('AileronR',(2.75,.33,0),(4.25,.52,.2)),('AileronL',(-4.25,.52,.2),(-2.75,.33,0))],
   piv=dict(Propeller=dict(shaft=(0,2.99)),Elevator=dict(loc=(0,-3.63,.50),x=(1,0,0))),
   emp=dict(Gun=[(s*x,y,z) for x,y,z in((.16,2.4,.33),(1.98,1.66,-.28)) for s in S2],Exhaust=[(s*.40,1.6,-.29) for s in S2])),
 e2=dict(uid='gIvHC',load=dict(rotz=-90),post=1.,cg=(0,1.45,.12),eye=(0,1.95,.78),res=2048,tris=35000,assign=a_p38,sub=1,
   dec={('Body','hull'):23000,('Body','exhaust'):1500,('Propeller_1','prop'):700,('Propeller_2','prop'):700,('Elevator','hull'):600,('Body','interior'):1800,('Body','detail'):1100},glass='trans|glass',glasstris=900,pil=1500,
   covers=[[('b',-.20,1.95,.21,4.32)]],lofts=[(s*2.405,1.86,-1.02,.10,.36) for s in S2],
   spinner=[('Propeller_1',(-2.95,-1.85),4.055,9),('Propeller_2',(1.85,2.95),4.055,9)],
   surf=[('AileronR',(4.57,1.08,.4),(7.05,1.30,.55)),('AileronL',(-7.05,1.30,.55),(-4.57,1.08,.4))],
   piv=dict(Propeller_1=dict(shaft=(-2.405,4.19)),Propeller_2=dict(shaft=(2.405,4.19)),Elevator=dict(loc=(0,-4.94,.62),x=(1,0,0))),
   emp=dict(Gun=[(x,5.75,z) for x,z in((-.245,.21),(.245,.21),(-.09,.32),(.09,.32),(0,.16))],Exhaust=[(s*2.4,.35,.68) for s in S2])),
 e3=dict(uid='fira2',load=dict(rotz=-90),post=1.,cg=(0,.1,.52),eye=(0,2.38,.93),res=2048,tris=34000,assign=a_229,sub=1,
   dec={('Body','hull'):24500,('Body','exhaust'):700,('Body','interior'):1600,('Body','detail'):1600},glass='trans|glass',glasstris=700,pil=1500,
   covers=[[('b',-.27,.84,.27,2.98)]]+[[bx(s,.29,-1.36,.93,-.46),bx(s,.85,-1.36,1.9,-.46)] for s in S2],
   surf=[('AileronR',(4.37,-1.25,.6),(7.9,-2.23,.7)),('AileronL',(-7.9,-2.23,.7),(-4.37,-1.25,.6))],
   piv={},emp=dict(Gun=[(s*1.1,3.4,.5) for s in S2],Exhaust=[(s*.645,-.85,.66) for s in S2])),
 drone=dict(uid='c1f0b',load=dict(rotz=90,scale=.01),post=1.75,cg=(0,-.35,-.05),res=2048,tris=30000,assign=a_drone,sub=0,nrm=True,dec={},ao=.25,
   piv=dict(AileronR=dict(loc=(1.94,-1.255,.0),x=(1.69,.975,0)),AileronL=dict(loc=(-1.94,-1.255,.0),x=(1.69,-.975,0))),
   emp=dict(Gun=[(s*.42,.9,-.34) for s in S2],Exhaust=[(s*.45,-2.25,.03) for s in S2])),
 bomber=dict(uid='68660b',load=dict(rotz=133.9,scale=.635,pitch=7.2,off=(-.95,-5,-1.5)),post=1.,cg=(.03,-3.1,.35),res=2048,tris=35000,assign=a_b17,sub=0,nrm=False,ao=1.2,covers=[[('b',3.53,1.96,4.10,4.22)],[('b',-4.03,1.96,-3.46,4.22)]],lodmin=1.0,
   dec={('Body','hull'):17500,('Body','detail'):1900,**{('Propeller_%d'%i,'prop'):750 for i in(1,2,3,4)},**{('Turret_%d'%i,'hull'):1000 for i in(1,2,3,4)},**{('Turret_%d'%i,'detail'):500 for i in(1,2,3,4,5,6)}},
   piv={**{'Propeller_%d'%(i+1):dict(shaft=(x,y)) for i,(x,y) in enumerate(((-6.845,4.92),(-3.74,5.19),(3.81,5.20),(6.90,4.94)))},
        'Turret_1':dict(loc=(.02,3.54,1.75)),'Turret_2':dict(loc=(.04,-3.13,-.70)),'Turret_3':dict(loc=(.05,-13.1,.62),back=True),'Turret_4':dict(loc=(.02,6.34,-.95)),'Turret_5':dict(loc=(1.05,-4.9,.68)),'Turret_6':dict(loc=(-1.0,-4.9,.68))},
   emp=dict(Exhaust=[(-6.85,.1,-.3),(-3.75,.35,-.4),(3.8,.35,-.4),(6.9,.1,-.3)])),
)
def geo(id):
    c=CFG[id]; bk.AO_DIST=c.get('ao',.6); reset(); o,_=load(c['uid'],**c['load']); mats=[m.name if m else '' for m in o.data.materials]; g=None
    ls,lt,mi,lv,fid=faces(o)
    if c.get('glass'):
        k=np.isin(mi,[i for i,m in enumerate(mats) if re.search(c['glass'],m,re.I)])
        if id=='e1': weld(o); ls,lt,mi,lv,fid=faces(o); k=np.isin(mi,[i for i,m in enumerate(mats) if re.search(c['glass'],m)])
        g=split_faces(o,k,'Glass')
    weld(o)
    if g:
        weld(g); f,t=comps(g); print('glass comps',[(int(a),b.round(2).tolist(),d.round(2).tolist()) for a,b,d in zip(t['tri'],t['lo'],t['hi'])][:12]); big=(t['hi']-t['lo']).max(1)>.2; x=split_faces(g,~big[f],'x'); x and bpy.data.objects.remove(x)
    if id=='e1': # component numbers in the table were taken with the glass still attached
        T=[('exh',0),('exh',1)]
    fc,t=comps(o); n=len(t['tri']); C=[dict(lo=t['lo'][i],hi=t['hi'][i],tri=int(t['tri'][i]),mat=mats[t['mat'][i]],size=float((t['hi'][i]-t['lo'][i]).max())) for i in range(n)]
    A=[c['assign'](i,C[i]) for i in range(n)]
    if os.environ.get('LIST'): [print(i,C[i]['tri'],C[i]['lo'].round(2),C[i]['hi'].round(2),C[i]['mat'],A[i]) for i in range(n) if C[i]['size']>.12]
    attr(o,'cid',fc); groups={}
    for key in sorted({a for a in A if a}):
        fcc=getattr_(o,'cid'); m=np.isin(fcc,[i for i in range(n) if A[i]==key]); q=split_faces(o,m,'g_'+'_'.join(key)); attr(q,'part',KIND[key[1]]); groups[key]=q
    bpy.data.objects.remove(o); h=groups[('Body','hull')]; log('split',{k:tris(q) for k,q in groups.items()})
    if c['sub']: subdivide(h,1)
    for k,q in groups.items():
        t=c['dec'].get(k)
        if t and k!=('Body','hull') and k[1]!='hull' or t and k[0]!='Body': decimate(q,t)
    decimate(h,c['dec'].get(('Body','hull'),99999))
    if g: (id!='e2') and subdivide(g,1); decimate(g,c['glasstris']); smooth(g,50)
    add=[]
    for sh in c.get('covers',[]): add.append(cover(h,sh))
    for a in c.get('lofts',[]): add.append(loft(h,*a))
    for k in add: attr(k,'part',0); attr(k,'cid',0); k.data.materials.append(h.data.materials[0])
    if add: h=join([h]+add,'hh')
    for nm,(xa,xb),ya,yb in c.get('spinner',[]):
        bm=bmesh.new(); bm.from_mesh(h.data); bmesh.ops.bisect_plane(bm,geom=[*bm.verts,*bm.edges,*bm.faces],dist=1e-5,plane_co=(0,ya,0),plane_no=(0,1,0)); bm.to_mesh(h.data); bm.free()
        ce=centroid(h); q=split_faces(h,(ce[:,1]>ya)&(ce[:,1]<yb)&(ce[:,0]>xa)&(ce[:,0]<xb),nm+'sp'); attr(q,'part',KIND['prop']); groups[(nm,'prop')]=join([groups[(nm,'prop')],q],nm)
    groups[('Body','hull')]=h
    for nm,p0,p1 in c.get('surf',[]): groups[(nm,'hull')]=cut(h,p0,p1,nm,'z')
    if c.get('pil'):
        p=pilot(c['eye'],helmet=(.12,.12,.13)); attr(p,'part',KIND['pilot']); attr(p,'cid',-1); decimate(p,c['pil']); groups[('Body','pilot')]=p
    names=['Body']+sorted({k[0] for k in groups}-{'Body'})
    for k,q in groups.items(): attr(q,'obj',names.index(k[0]))
    o=join(list(groups.values()),'hull'); smooth(o,36); o['names']=json.dumps(names); print('tris',tris(o),'glass',tris(g) if g else 0)
    k=getattr_(o,'part'); w=np.ones(len(k),np.float32); w[k==2]=.5; w[k==6]=.5; w[k==3]=.7
    unwrap(o,c['res'],5,weights=w); log('uv'); bpy.context.view_layer.update(); res=c['res']; mp={}
    for kd,sm in(('pos',1),('nrm',1),('part',1),('mat',1),('color',4),('point',1))+((('normal',1),) if c.get('nrm') else ()): mp[kd]=bake(o,kd,res,sm)[...,:4 if kd=='pos' else 3 if kd in('nrm','color','normal') else 1].astype(np.float32)
    a=bake(o,'ao',res//2,24)[...,0]; a=cv2.bilateralFilter(a,5,.15,3); mp['ao']=cv2.resize(a,(res,res),interpolation=cv2.INTER_LINEAR)[...,None]
    log('baked'); json.dump([m.name for m in o.data.materials],open(f'{WK}/{id}_mats.json','w')); np.savez(f'{WK}/{id}.npz',**mp); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{id}.blend')

def final(id):
    c=CFG[id]; bpy.ops.wm.open_mainfile(filepath=f'{WK}/{id}.blend'); o=bpy.data.objects['hull']; g=bpy.data.objects.get('Glass'); names=json.loads(o['names']); cg=Vector(c['cg']); ps=c['post']; X=Matrix.Scale(ps,4)@Matrix.Translation(-cg); pt=lambda p:X@Vector(p)
    o.data.materials.clear(); o.data.materials.append(pbr_material(id,f'{WK}/{id}')); out={}
    if g: g.data.materials.clear(); g.data.materials.append(glass_material((.035,.04,.045),.62))
    for i in range(len(names)-1,0,-1):
        ob=getattr_(o,'obj')
        if (ob==i).any(): out[names[i]]=split_faces(o,ob==i,names[i])
    out['Body']=o; o.name='Body'; o.data.name='Body'
    if g: out['Glass']=g
    for q in out.values(): q.data.transform(X)
    for nm,k in c['piv'].items():
        q=out[nm]; v=arr(q)
        if 'shaft' in k:
            p=pt((k['shaft'][0],k['shaft'][1],0)); r=np.hypot(v[:,0]-p.x,0); hub=v[(r<.13*ps)]; f=v[v[:,1]>v[:,1].max()-.10*ps]; z=float((f[:,2].min()+f[:,2].max())/2); p.x=float((f[:,0].min()+f[:,0].max())/2) if abs(p.x)>.01 else 0; pivot(q,(p.x,p.y,z))
        else:
            pivot(q,pt(k['loc']),xaxis=Vector(k['x']) if 'x' in k else None)
            if k.get('back'): R=Matrix.Rotation(math.pi,4,'Z'); q.data.transform(R.inverted()); q.matrix_world=q.matrix_world@R
    for s in c.get('surf',[]):
        nm=s[0]; q=out[nm]; p0,p1=pt(s[1]),pt(s[2]); v=arr(q)
        for p in(p0,p1):
            m=(np.abs(v[:,0]-p.x)<.15)&(np.abs(v[:,1]-p.y)<.05)
            if m.any(): p.z=float((v[m,2].min()+v[m,2].max())/2)
        pivot(q,(p0+p1)/2,xaxis=p1-p0)
    es=[]; v=arr(o); al=[q for k,q in out.items()]; 
    vv=np.concatenate([arr(q)@np.array(q.matrix_world)[:3,:3].T+np.array(q.matrix_world)[:3,3] for q in al]); tip=vv[np.argmax(vv[:,0])]; es+=[empty('WingtipR',tip),empty('WingtipL',(-tip[0],tip[1],tip[2]))]
    for nm,pts in c['emp'].items(): es+=[empty(f'{nm}_{i+1}',pt(p)) for i,p in enumerate(pts)]
    for q in al: finish_uvs(q)
    T=sum(tris(q) for q in al); path=f'{OUT}/enemies/{id}.glb'; export(path,al+es,90); report(path); dim=vv.max(0)-vv.min(0)
    for e in es: bpy.data.objects.remove(e)
    pr={k:q for k,q in out.items() if k.startswith('Prop')}; b=join([out['Body']]+[q for k,q in out.items() if k not in pr and k not in('Body','Glass')],'Body')
    for im in bpy.data.images:
        if im.name.startswith(id): im.scale(512,512) if im.name.endswith('_col') else im.scale(256,256)
    if c.get('lodmin'):
        fc,tb=comps(b); sz=(tb['hi']-tb['lo']).max(1); x=split_faces(b,(sz<c['lodmin'])[fc],'x'); x and bpy.data.objects.remove(x)
    lod(b,3000-(250 if g else 0)); 
    if tris(b)>3100: decimate(b,3000); smooth(b,60)
    ks=[b]
    if g: lod(g,220); ks.append(g)
    for q in pr.values(): lod(q,560//max(len(pr),1)); ks.append(q)
    path=f'{OUT}/enemies/{id}_lod1.glb'; export(path,ks,85); t1=report(path)
    json.dump(dict(tris=T,length=round(float(dim[1]),2),span=round(float(dim[0]),2),height=round(float(dim[2]),2),lodtris=t1),open(f'{WK}/{id}.json','w'))
from enemy_paint import SCHEMES as ES
if __name__=='__main__':
    id=sys.argv[1]; st=sys.argv[2:] or ['geo','paint','export']
    if 'geo' in st: geo(id)
    if 'paint' in st: lv.SCHEMES.update(ES); lv.run(id,WK,CFG[id])
    if 'export' in st: final(id)
