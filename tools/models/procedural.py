"""Ground targets and the boss airship. usage: python procedural.py flak|sam|airship [geo] [paint] [export]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build import *
from aircraft import log
from paint import *
from liveries import Skin, upsample, emblem, A as V
from enemy_paint import badge, RED, BONE, splinter
WK=W+'/work'; F=np.float32
# material classes painted by the shared weathering code
STEEL,METAL,RUBBER,CONC,BAG,MISS,WOOD,LENS,RED_,DARK,EARTH=range(11)
class Kit:
    """collects primitives per unit; every face carries the paint class"""
    def __init__(s): s.u={}; s.cur=None
    def unit(s,n): s.cur=n; s.u.setdefault(n,[])
    def add(s,o,cls):
        o.data.materials.clear(); 
        for u in list(o.data.uv_layers): o.data.uv_layers.remove(u)
        attr(o,'part',cls); s.u[s.cur].append(o); return o
    def join(s): return {n:join(v,n) for n,v in s.u.items() if v}
def lathe(prof,seg=24,axis='y',c=(0,0,0),a0=0,a1=360,sx=1.,sz=1.):
    """prof: list of (along, radius)"""
    full=abs(a1-a0)>=360; n=seg if full else seg+1; th=np.radians(np.linspace(a0,a1,seg+1))[:n]; Vv=[];Fc=[]
    for t,r in prof:
        for a in th:
            p=(math.sin(a)*r*sx,t,math.cos(a)*r*sz); Vv.append(p if axis=='y' else (p[0],p[2],p[1]) if axis=='z' else (p[1],p[0],p[2]))
    m=len(prof)
    for i in range(m-1):
        for k in range(seg): k2=(k+1)%n; Fc.append((i*n+k,i*n+k2,(i+1)*n+k2,(i+1)*n+k))
    me=bpy.data.meshes.new('l'); me.from_pydata(Vv,[],Fc); o=bpy.data.objects.new('l',me); bpy.context.scene.collection.objects.link(o)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if not full or prof[0][1]>1e-3 or prof[-1][1]>1e-3:  # open shells: make sure they face outwards
        q=max(bm.faces,key=lambda f:f.calc_area()); ce=q.calc_center_median(); d=Vector(ce); d['xyz'.index(axis)]=0
        if q.normal.dot(d)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bm.to_mesh(me); bm.free(); me.transform(Matrix.Translation(Vector(c))); return o
def poly(pts,th,axis='x',c=(0,0,0),bev=.01,taper=None):
    """extruded outline; pts in the plane normal to axis: x->(y,z), y->(x,z), z->(x,y)"""
    n=len(pts); f={'x':lambda p,h:(h,p[0],p[1]),'y':lambda p,h:(p[0],h,p[1]),'z':lambda p,h:(p[0],p[1],h)}[axis]; Vv=[f(p,-th/2) for p in pts]+[f(p,th/2) for p in pts]; Fc=[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    me=bpy.data.meshes.new('p'); me.from_pydata(Vv,[],Fc); o=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(o); me.transform(Matrix.Translation(Vector(c)))
    if bev: sel([o]); m=o.modifiers.new('b','BEVEL'); m.width=bev; m.segments=1; bpy.ops.object.modifier_apply(modifier='b')
    recalc(o); return o
def tube(pts,r,seg=8,cap=True):
    out=[cyl(a,b,r,seg=seg,caps=cap) for a,b in zip(pts[:-1],pts[1:])]+[sphere(p,r*1.02,seg,max(4,seg//2)) for p in pts[1:-1]]; return join(out,'t')
def xf(o,M): o.data.transform(M); return o
def dup(o,M=Matrix()): n=o.copy(); n.data=o.data.copy(); bpy.context.scene.collection.objects.link(n); n.data.transform(M); return n
def T(x=0,y=0,z=0): return Matrix.Translation((x,y,z))
def R(a,ax): return Matrix.Rotation(math.radians(a),4,ax)
def bake_all(o,id,res,ao=.6,samples=24,weights=None,smooth_=34,angle=60,cols=False):
    o.name='hull'; smooth(o,smooth_)
    if (getattr_(o,'part')==BAG).any():
        bm=bmesh.new(); bm.from_mesh(o.data); L=bm.faces.layers.int['part']
        for f in bm.faces:
            if f[L]==BAG:
                for e in f.edges: e.smooth=True
        bm.to_mesh(o.data); bm.free()
    if not o.data.materials: o.data.materials.append(simple_mat('m0',(.5,.5,.5)))
    bk.AO_DIST=ao; unwrap(o,res,4,angle=angle,weights=weights); log('uv',id); bpy.context.view_layer.update(); mp={}
    for kd,sm in(('pos',1),('nrm',1),('part',1),('mat',1),('color',4),('point',1))+((('normal',1),('rough',1),('metal',1)) if cols else ()): mp[kd]=bake(o,kd,res,sm)[...,:4 if kd=='pos' else 3 if kd in('nrm','color','normal') else 1].astype(F)
    a=bake(o,'ao',res//2,samples)[...,0]; a=cv2.bilateralFilter(a,5,.15,3); mp['ao']=cv2.resize(a,(res,res),interpolation=cv2.INTER_LINEAR)[...,None]; np.savez(f'{WK}/{id}.npz',**mp); log('baked',id)
def edges(p,k,lo=.51,hi=.60,sc=30.,amt=1.):
    return ss(lo,hi,p.point)*ss(.42,.62,fbm(p.P,sc,2,91))*k*amt
def weather(p,cls,scale=1.,dirt=.6,steel=None,down=True):
    """paint by class; scale: size of the weathering pattern in metres relative to a 5 m vehicle"""
    P=p.P/scale; k=p.part; n=fbm(P,1.6,4,5); fi=noise(P,40,3)*.6+noise(P,90,4)*.4; gr=fbm(P,5.,4,6); st=fbm(P*V(1,1,.06),(14,14,14),3,7)
    col=np.zeros_like(p.alb); ro=np.full(len(P),.6,F); me=np.zeros(len(P),F); D=V(.105,.10,.092)
    def put(c,colr,r,m=0.,nz=.12):
        q=k==c
        if q.any(): col[q]=(np.asarray(colr,F) if np.ndim(colr)==1 else colr[q])*(1+nz*(n[q]-.5)*2+nz*.5*(fi[q]-.5))[:,None]; ro[q]=r+.12*(n[q]-.5)+.06*(fi[q]-.5); me[q]=m
    put(STEEL,steel if steel is not None else hexc('3f463a'),.55); put(METAL,(.21,.215,.22),.38,.85); put(RUBBER,(.045,.045,.045),.9); put(CONC,(.46,.45,.42),.92,0,.22); put(BAG,(.44,.385,.28),.97,0,.2); put(MISS,hexc('b9b8ae'),.42,0,.07); put(WOOD,(.36,.27,.17),.85,0,.25); put(LENS,(.02,.03,.035),.05,0,.0); put(RED_,hexc(RED),.45,0,.1); put(DARK,(.05,.05,.052),.7,0,.1); put(EARTH,(.27,.225,.165),.98,0,.35)
    p.alb[:]=col; p.rough[:]=ro; p.metal[:]=me; pt=np.isin(k,(STEEL,MISS,RED_)); rm=p.rim(max(.030*scale,p.px*3)); ed=pt*ss(.72,1.0,rm*.75+.55*fbm(P,9.,3,91)*ss(.0,.3,rm)+.10*(fi-.5)); p.mix(V(.50,.50,.49),ed*.85); p.metal+=(.8-p.metal)*ed*.8; p.rough+=(.4-p.rough)*ed; rust=pt*ss(.62,.74,gr)*ss(.75,.35,p.ao)*.5; p.mix(V(.27,.13,.06),rust)
    g=np.clip(dirt*((1-p.ao)*.9*ss(.15,.6,gr)+.35*ss(.55,.8,st)*(np.abs(p.N[:,2])<.6)+.30*(p.N[:,2]>.6)*ss(.45,.7,gr)),0,.8)*~np.isin(k,(LENS,EARTH)); p.mix(D+V(.05,.04,.025)*(p.N[:,2]>.6)[:,None],g); p.rough+=(.88-p.rough)*g*.7; p.metal*=1-g*.6
    p.h+=scale*.0012*(gr-.5)*np.isin(k,(CONC,BAG,EARTH,WOOD))+.0006*scale*(fi-.5)*np.isin(k,(CONC,EARTH)); q=k==BAG; p.h[q]+=.010*scale*(fbm(P[q],9,3,12)-.5); q=k==WOOD; p.h[q]+=.002*fbm(P[q]*V(1,.08,1),60,2,14)
    return n,fi,gr
# ================================================================= ground targets
def sandbags(k,R0,layers=3,gap=(75,105),seg=30,bl=.62,seed=2):
    r=np.random.default_rng(seed)
    for L in range(layers):
        rad=R0-.05*L; 
        for i in range(seg):
            a=360*(i+.5*(L%2))/seg
            if gap[0]<a<gap[1]: continue
            b=sphere((0,0,0),1,12,8); v=arr(b); x,rr,th=v[:,2],np.hypot(v[:,0],v[:,1]),np.arctan2(v[:,1],v[:,0]); ph=np.arctan2(x,rr); lx=np.sign(x)*np.abs(np.sin(ph))**.62; rr=np.abs(np.cos(ph))**.42
            q=np.stack([lx,rr*np.sign(np.cos(th))*np.abs(np.cos(th))**.78,rr*np.sign(np.sin(th))*np.abs(np.sin(th))**.85],1); q*=np.array([math.pi*rad/seg*1.04,.21,.112]); q[:,2]*=1-.10*np.abs(lx)**2; b.data.vertices.foreach_set('co',q.astype(np.float32).ravel()); ro=math.radians(a); 
            xf(b,T(math.cos(ro)*rad,math.sin(ro)*rad,.12+.185*L+r.uniform(-.012,.012))@R(a+90+r.uniform(-5,5),'Z')@R(r.uniform(-5,5),'X')); k.add(b,BAG)
def crate(k,c,s,rot=0,cls=WOOD):
    M=T(*c)@R(rot,'Z'); k.add(xf(box((0,0,s[2]/2),s,.012,1),M),cls)
    for z in(.12,.88): k.add(xf(box((0,0,s[2]*z),(s[0]+.03,s[1]+.03,s[2]*.11),.008,1),M),cls)
    for sx in(-1,1): k.add(xf(box((sx*(s[0]/2+.03),0,s[2]*.6),(.035,s[1]*.4,.04),.01,1),M),METAL)
def geo_flak():
    reset(); o,_=load('ae14b',180,.0165,off=(-.6856,0,-.33)); weld(o); fc,t=comps(o); lo,hi=t['lo']/.0165,t['hi']/.0165; Z0=.33/.0165; lo=lo+np.array([0,0,Z0]); hi=hi+np.array([0,0,Z0])
    b=[ (lo[i][2]>=88 and lo[i][2]<117 and lo[i][0]>-28.5 and hi[i][0]<28.5) for i in range(len(lo))]; b=np.array(b); base=np.arange(len(lo))==7
    B=split_faces(o,b[fc],'Barrel'); o.name='Turret'; k=Kit(); k.unit('Base'); 
    k.add(lathe([(-.5,3.7),(.02,3.7),(.10,3.45),(.10,0)],40,'z'),EARTH); k.add(lathe([(.0,2.05),(.17,2.05),(.20,2.02),(.20,0)],36,'z'),CONC); k.add(lathe([(.18,1.02),(.27,1.02),(.29,1.0),(.29,0)],32,'z'),METAL)
    for i in range(12): a=i*30*math.pi/180; k.add(cyl((math.cos(a)*.93,math.sin(a)*.93,.28),(math.cos(a)*.93,math.sin(a)*.93,.325),.035,seg=6),METAL)
    sandbags(k,2.95,4,(255,285),34); crate(k,(2.05,-1.35,.12),(.9,.42,.36),25); crate(k,(1.98,-1.33,.50),(.9,.42,.30),18); crate(k,(-2.15,-1.15,.12),(.9,.45,.36),-35); crate(k,(-1.75,1.55,.12),(.8,.4,.4),50)
    for i,(x,y) in enumerate(((2.3,.6),(2.36,.38),(2.2,.42),(-2.35,.3))): k.add(lathe([(0,.075),(.32,.075),(.36,.045),(.5,.03),(.52,0)],10,'z',(x,y,.12)),METAL)
    base_=k.join()['Base']; bpy.context.scene['pivot']=0
    for q,n in((o,0),(B,1)): attr(q,'part',20); attr(q,'obj',1+n); smooth(q,34); q.data.uv_layers[0].name='atlas'
    attr(base_,'obj',0); base_.data.materials.append(simple_mat('m0',(.5,.5,.5))); bake_all(base_,'flak',2048,.8)
    bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/flak.blend')
def paint_flak(p):
    n,fi,gr=weather(p,None,1.); k=p.part==EARTH; r=np.hypot(p.P[:,0],p.P[:,1]); g=ss(3.2,3.68,r)*k; p.mix(V(.20,.23,.11)*(.7+.6*fi)[:,None],g*.8*ss(.35,.6,gr))
def srcimg(o,out,res=2048,grade=None):
    """re-grade the photo-scanned style texture set of a source model"""
    m=o.data.materials[0]; I=[n.image for n in m.node_tree.nodes if n.type=='TEX_IMAGE']; bs=[n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]
    def back(sock):
        l=sock.links[0].from_node
        while l.type!='TEX_IMAGE': l=[i for i in l.inputs if i.links][0].links[0].from_node
        return l.image
    for k,s in(('col','Base Color'),('orm','Roughness'),('nrm','Normal')):
        im=back(bs.inputs[s]); w,h=im.size; a=np.empty(w*h*4,F); im.pixels.foreach_get(a); a=a.reshape(h,w,4)[::-1,:,:3]
        a=grade(a) if k=='col' and grade else a; cv2.imwrite(f'{out}_{k}.png',(np.clip(a,0,1)[...,::-1]*255+.5).astype(np.uint8))
def export_flak():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/flak.blend'); b,t,g=[bpy.data.objects[n] for n in('hull','Turret','Barrel')]
    def grade(a): # tame the orange seats, darken towards the faction colours
        l=a.mean(-1,keepdims=True); red=np.clip((a[...,:1]-a[...,1:2])*4-.4,0,1); a=a*(1-red)+red*(l*np.array([.75,.70,.62])); return a*np.array([.95,.95,.98])
    srcimg(t,f'{WK}/flakgun',grade=grade); m2=pbr_material('flak_gun',f'{WK}/flakgun'); m1=pbr_material('flak_base',f'{WK}/flak')
    for q,m in((b,m1),(t,m2),(g,m2)): q.data.materials.clear(); q.data.materials.append(m)
    b.name='Body'; pz=1.047*1.65-.33; pivot(t,(0,0,0)); pivot(g,(0,-.376,pz)); set_parent(g,t); es=[]
    for i,x in enumerate((-.23,.23)): es.append(empty(f'Gun_{i+1}',(x,2.72,pz),g))
    finish_export('flak',[b,t,g],es)
def geo_sam():
    reset(); k=Kit(); k.unit('Body')
    k.add(lathe([(-.6,4.5),(.0,4.5),(.08,4.25),(.08,0)],40,'z'),EARTH); k.add(box((0,0,.10),(5.6,5.6,.24),.03,1),CONC)
    for a in(45,135,225,315):
        M=R(a,'Z'); k.add(xf(box((1.75,0,.50),(2.5,.34,.26),.03),M),STEEL); k.add(xf(poly([(.6,.63),(1.7,.63),(.6,1.0)],.10,'y'),M),STEEL); k.add(xf(cyl((2.85,0,.24),(2.85,0,.95),.075,seg=12),M),METAL); k.add(xf(cyl((2.85,0,.62),(2.85,0,.70),.13,seg=12),M),STEEL); k.add(xf(lathe([(.22,.33),(.27,.33),(.30,.26),(.30,0)],20,'z',(2.85,0,0)),M),METAL); k.add(xf(cyl((2.85,-.22,.93),(2.85,.22,.93),.022,seg=8),M),METAL)
    k.add(lathe([(.22,1.02),(.42,1.02),(.50,.92),(1.02,.86),(1.10,.98),(1.22,.98),(1.24,.95),(1.24,0)],32,'z'),STEEL)
    for i in range(16): a=i*22.5*math.pi/180; k.add(cyl((math.cos(a)*.92,math.sin(a)*.92,1.10),(math.cos(a)*.92,math.sin(a)*.92,1.27),.03,seg=6),METAL)
    k.add(box((1.9,-2.1,.62),(1.0,.62,.80),.03),STEEL); k.add(box((1.9,-2.43,.70),(.8,.03,.5),.01,1),DARK); k.add(box((1.9,-2.1,1.05),(1.06,.68,.05),.015,1),STEEL)
    k.add(tube([(1.45,-1.95,.35),(1.0,-1.5,.26),(.8,-1.1,.27),(.6,-.75,.45)],.045),RUBBER); k.add(tube([(1.45,-2.15,.32),(.9,-1.75,.25),(.5,-1.3,.26),(.35,-.85,.5)],.035),RUBBER)
    crate(k,(-2.0,-2.0,.22),(1.1,.6,.5),12,STEEL); crate(k,(-2.05,-1.98,.73),(.7,.45,.35),30,WOOD)
    # rotating mount
    k.unit('Turret'); k.add(lathe([(1.25,.95),(1.42,.95),(1.46,.9),(1.46,0)],32,'z'),STEEL); k.add(box((0,-.1,1.60),(1.7,2.3,.30),.04),STEEL)
    for s in(-1,1):
        k.add(poly([(-1.1,1.70),(.85,1.70),(.42,2.95),(.16,3.18),(-.16,3.18),(-.42,2.95)],.16,'x',(s*.66,0,0),.02),STEEL); k.add(cyl((s*.56,0,2.95),(s*.90,0,2.95),.27,seg=20),METAL); k.add(cyl((s*.90,0,2.95),(s*.95,0,2.95),.15,seg=12),STEEL)
        for yy in(-.62,.38): k.add(poly([(.0,1.70),(.32,1.70),(.0,2.2)],.05,'y',(0,yy,0),.008),STEEL) if s>0 else 0
        k.add(tube([(s*.8,-.9,1.76),(s*.86,-.6,2.2),(s*.80,-.2,2.7)],.03),RUBBER)
    k.add(box((0,-1.65,1.95),(1.35,.85,.85),.04),STEEL); k.add(box((0,-2.09,1.95),(1.05,.03,.6),.01,1),STEEL); k.add(box((.42,-2.115,1.95),(.05,.03,.18),.008,1),METAL)
    for i in range(6): k.add(box((-.695,-1.65+.0,1.72+.085*i),(.03,.6,.035),.006,1),DARK)
    k.add(box((0,1.28,1.62),(1.1,.5,.18),.03),STEEL); k.add(cyl((0,-1.15,1.82),(0,-.2,2.55),.11,seg=14),STEEL); k.add(cyl((0,-.5,2.32),(0,-.12,2.60),.06,seg=12),METAL)
    k.add(tube([(-.75,-2.0,1.75),(-.75,-2.0,2.9),(.75,-2.0,2.9),(.75,-2.0,1.75)],.025),METAL)
    # elevating beam with four missiles
    k.unit('Barrel'); z0=2.95; k.add(box((0,.1,z0),(.86,3.9,.36),.04),STEEL); k.add(cyl((-.62,0,z0),(.62,0,z0),.20,seg=18),METAL)
    for y in(-1.25,1.35):
        k.add(box((0,y,z0),(3.0,.24,.24),.03),STEEL)
        for s in(-1,1): k.add(box((s*1.15,y,z0),(.12,.2,1.0),.02),STEEL)
    pro=[(-2.35,0),(-2.35,.20),(-2.30,.245),(-.55,.245),(-.40,.19),(-.15,.185),(1.75,.185),(2.15,.165),(2.55,.115),(2.85,.045),(2.95,0)]
    for sx in(-1,1):
        for sz in(-1,1):
            x,z=sx*1.15,z0+sz*.72; M=T(x,.25,z); k.add(box((x,.05,z0+sz*.45),(.13,4.3,.12),.015,1),STEEL)
            for yy in(-1.4,1.0): k.add(box((x,yy,z0+sz*.50),(.20,.16,.12),.01,1),METAL)
            k.add(xf(lathe(pro,24),M),MISS); k.add(xf(lathe([(-2.40,.15),(-2.30,.19)],20),M),DARK); k.add(xf(lathe([(1.80,.188),(1.93,.181)],24),M),RED_); k.add(xf(lathe([(-.10,.188),(.02,.188)],24),M),RED_)
            for a in(45,135,225,315):
                Q=M@R(a,'Y'); k.add(xf(poly([(-2.30,.22),(-1.35,.22),(-1.75,.60),(-2.32,.60)],.022,'x',(0,0,0),.004),Q),MISS); k.add(xf(poly([(-.10,.17),(.95,.17),(.35,.46),(-.08,.46)],.016,'x',(0,0,0),.004),Q),MISS); k.add(xf(poly([(1.35,.17),(1.66,.17),(1.46,.36),(1.35,.36)],.014,'x',(0,0,0),.003),Q),STEEL)
    U=k.join(); names=['Body','Turret','Barrel']
    for i,n in enumerate(names): attr(U[n],'obj',i)
    o=join([U[n] for n in names],'hull'); print('tris',tris(o)); w=np.ones(len(o.data.polygons),np.float32); w[getattr_(o,'part')==EARTH]=.4; bake_all(o,'sam',2048,.7,weights=w); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/sam.blend')
def paint_sam(p):
    P=p.P; cam=splinter(P,[hexc('343a33'),hexc('4b5246'),hexc('2a2e2b'),hexc('59604f')],.95,8); n,fi,gr=weather(p,None,1.,steel=cam); st=p.part==STEEL
    b=badge(); p.decal(b,(.0,-2.1,1.98),(1,0,0),(0,0,1),(.42,.42),st&(p.N[:,1]<-.7)&(P[:,1]<-1.9)&(P[:,2]>1.2)); 
    for s in(-1,1): p.decal(b,(s*.8,-.05,2.3),(0,s,0),(0,0,1),(.5,.5),st&(p.N[:,0]*s>.7)&(np.abs(P[:,0])>.6)&(np.abs(P[:,0])<.8)); p.decal(text('K-4',hexc(BONE),160),(s*.5,.72,2.96),(0,s,0),(0,0,1),(.36,.16),st&(p.N[:,0]*s>.7)&(np.abs(P[:,0])<.5)&(P[:,2]>2.7)); p.decal(text('POZOR',hexc(RED),160),(s*1.33,-.6,0),(0,s,0),(0,0,1),(.5,.1),(p.part==99))
    m=p.part==MISS; ly=np.minimum.reduce([np.abs(P[:,1]-.25-v) for v in(-1.5,-.7,.35,.9,1.35,1.72)]); p.mix(V(.12,.12,.12),m*np.exp(-(ly/.006)**2)*.7*(np.hypot(np.abs(P[:,0])-1.15,np.abs(P[:,2]-2.95)-.72)<.25)); p.mix(V(.09,.085,.08),m*ss(-1.75,-2.1,P[:,1])*.55*ss(.3,.6,gr))
    q=st&(np.abs(np.mod(P[:,2]*9,1)-.5)<.03)&(P[:,1]<-1.9)*False; k=p.part==EARTH; r=np.hypot(P[:,0],P[:,1]); p.mix(V(.20,.23,.11)*(.7+.6*fi)[:,None],ss(3.9,4.45,r)*k*.8*ss(.35,.6,gr))
def export_sam():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/sam.blend'); o=bpy.data.objects['hull']; o.data.materials.clear(); o.data.materials.append(pbr_material('sam',f'{WK}/sam')); g=split_faces(o,getattr_(o,'obj')==2,'Barrel'); t=split_faces(o,getattr_(o,'obj')==1,'Turret'); o.name='Body'
    pivot(t,(0,0,0)); pivot(g,(0,0,2.95)); set_parent(g,t); es=[empty(f'Gun_{i+1}',(sx*1.15,3.2,2.95+sz*.72),g) for i,(sx,sz) in enumerate(((-1,1),(1,1),(-1,-1),(1,-1)))]; finish_export('sam',[o,t,g],es)
def finish_export(id,al,es,lodt=3600,dims=None,q=90,lodpx=512):
    for a in al: finish_uvs(a)
    T_=sum(tris(a) for a in al); path=f'{OUT}/enemies/{id}.glb'; export(path,al+es,q); report(path); bpy.context.view_layer.update()
    vv=np.concatenate([arr(a)@np.array(a.matrix_world)[:3,:3].T+np.array(a.matrix_world)[:3,3] for a in al]); d=vv.max(0)-vv.min(0)
    for e in es: bpy.data.objects.remove(e)
    for a in al:
        if a.data.users>1: a.data=a.data.copy()
    for im in bpy.data.images:
        if im.size[0]>lodpx: im.scale(lodpx,lodpx) if im.name.split('.')[0].endswith('_col') else im.scale(lodpx//2,lodpx//2)
    from aircraft import weldkeep
    tot=sum(tris(a) for a in al)
    for a in al:
        fc,tb=comps(a); sz=(tb['hi']-tb['lo']).max(1); lim=.22 if id!='airship' else 1.2
        if (sz<lim).any() and not (sz<lim).all(): split_faces(a,(sz<lim)[fc],'x'); bpy.data.objects.remove(bpy.data.objects['x'])
        weldkeep(a); decimate(a,max(12,int(tris(a)*lodt/tot))); smooth(a,50)
    path=f'{OUT}/enemies/{id}_lod1.glb'; export(path,al,85); t1=report(path); D=dims or dict(length=round(float(d[1]),2),span=round(float(d[0]),2),height=round(float(d[2]),2)); json.dump(dict(tris=T_,lodtris=t1,bbox=[round(float(v),2) for v in d],**D),open(f'{WK}/{id}.json','w'))
def paint_run(id,fn,res=2048,strength=1.):
    m=upsample(dict(np.load(f'{WK}/{id}.npz')),res*2); p=Paint(m,res*2); print('px',p.px); fn(p); p.save(f'{WK}/{id}',strength,size=res,ao_in_alb=.5)
if __name__=='__main__':
    id=sys.argv[1]; st=sys.argv[2:] or ['geo','paint','export']
    if id=='airship': import airship; airship.main(st)
    else:
        if 'geo' in st: globals()['geo_'+id]()
        if 'paint' in st: paint_run(id,globals()['paint_'+id])
        if 'export' in st: globals()['export_'+id]()
