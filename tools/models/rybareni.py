"""Vybavení pro rybaření: nafukovací člun s motorem a sonarem, navijáky, rukojeť prutu, nástrahy. Vlastní práce.
Ruce (ruce.glb, ruce_ryba.glb) vycházejí z cizího modelu, viz CREDITS.md; stažený soubor patří do pracovní složky (RUCE_ZDROJ), ne do repa.
Pracovní osy (Blender): příď a špička prutu +Y, nahoru +Z, vpravo +X. Export otočí na -Z vpřed, +Y nahoru.
Každá plocha nese třídu povrchu 'part' a souřadnice 'loc' (délka v metrech, úhel 0..1, náhodné číslo kusu), ze kterých se malují švy, vinutí a opletení.
usage: python rybareni.py clun|navijak|navijak_mor|rukojet|nastrahy|splavek…|ruce [geo] [paint] [export]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build import *
from aircraft import log
from paint import *
from scipy.interpolate import CubicSpline
WK=os.environ.get('VYBAVA','/tmp/claude-0/s/607502375828/scratchpad/vybava'); F=np.float32; CIL=OUT+'/rybareni'
V=lambda *a: np.array(a,F)
rg=np.random.default_rng(5)
(PVC,PVC2,GUMA,LANO,HLINIK,DREVO,LATKA,PLAST,PLAST2,NEREZ,KAPOTA,CERVENA,KOREK,EVA,UHLIK,LINKA,ZLATO,LAK,SKLO,PERO,MASO,OLOVO,DISPLEJ,SIT,STRIBRO,OKO,OCEL)=range(27)
# ================================================================= stavební díly
def T(x=0,y=0,z=0): return Matrix.Translation((x,y,z))
def R(a,ax): return Matrix.Rotation(math.radians(a),4,ax)
def xf(o,M):
    o.data.transform(M)
    if M.determinant()<0: o.data.flip_normals()
    return o
def dup(o,M=None):
    n=o.copy(); n.data=o.data.copy(); bpy.context.scene.collection.objects.link(n); return xf(n,M) if M else n
def sit(rows,u=None,v=None,closed=True,caps=(False,False)):
    """mřížka bodů [n][m][3] -> plochy; řada stažená do bodu se spojí v jeden vrchol; loc = (u, v)"""
    A=np.asarray(rows,float); n,m=A.shape[:2]
    if u is None: u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(A,axis=0),axis=2).mean(1))]
    if v is None: v=np.linspace(0,1,m+1 if closed else m)
    P=[];I=[]; pt=np.ptp(A,axis=1).max(1)<1e-7
    for i in range(n):
        if pt[i]: I.append([len(P)]*m); P.append(A[i,0])
        else: I.append(list(range(len(P),len(P)+m))); P+=list(A[i])
    Fc=[];L=[]
    for i in range(n-1):
        for k in range(m if closed else m-1):
            k2=(k+1)%m; q=[(I[i][k],u[i],v[k]),(I[i][k2],u[i],v[k+1]),(I[i+1][k2],u[i+1],v[k+1]),(I[i+1][k],u[i+1],v[k])]
            if pt[i]: q=q[1:]
            if pt[i+1]: q=q[:2]+q[3:] if not pt[i] else []
            if len(q)>2: Fc.append([a[0] for a in q]); L+=[(a[1],a[2],0) for a in q]
    for e,i in((0,0),(1,n-1)):
        if caps[e] and not pt[i]: r=list(range(m)); r=r[::-1] if e==0 else r; Fc.append([I[i][k] for k in r]); L+=[(u[i],v[k],0) for k in r]
    me=bpy.data.meshes.new('s'); me.from_pydata([tuple(map(float,p)) for p in P],[],Fc); o=bpy.data.objects.new('s',me); bpy.context.scene.collection.objects.link(o)
    a=me.attributes.new('loc','FLOAT_VECTOR','CORNER'); a.data.foreach_set('vector',np.asarray(L,F).ravel()); return o
def ramy(p,closed=False,up=(0,0,1)):
    """tečny a rovnoběžně přenášené normály podél křivky"""
    p=np.asarray(p,float); t=np.roll(p,-1,0)-np.roll(p,1,0) if closed else np.gradient(p,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True)+1e-12
    a=np.asarray(up,float);
    if abs(a@t[0])>.95: a=np.array([1.,0,0]) if abs(t[0][0])<.9 else np.array([0,1.,0])
    N=[];
    for q in t: a=a-q*(a@q); a/=np.linalg.norm(a); N.append(a)
    N=np.array(N)
    if closed:
        e=N[0]; q=np.cross(t[0],N[-1]); an=math.atan2(e@q,e@N[-1]); k=np.linspace(0,an,len(p),endpoint=False)[:,None]; N=N*np.cos(k)+np.cross(t,N)*np.sin(k)
    return t,N,np.cross(t,N)
def hadice(p,r,seg=8,closed=False,caps=True,prof=None,up=(0,0,1)):
    """průřez tažený po křivce; prof = body průřezu (n,b) násobené r"""
    p=np.asarray(p,float); t,N,B=ramy(p,closed,up); r=np.broadcast_to(np.asarray(r,float),len(p)); a=np.linspace(0,2*np.pi,seg,endpoint=False)
    q=np.stack([np.cos(a),np.sin(a)],1) if prof is None else np.asarray(prof,float)
    rows=p[:,None]+(N[:,None]*q[None,:,:1]+B[:,None]*q[None,:,1:])*r[:,None,None]
    u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    if closed: rows=np.concatenate([rows,rows[:1]]); u=np.r_[u,u[-1]+np.linalg.norm(p[0]-p[-1])]
    return sit(rows,u,caps=(caps and not closed,)*2)
def krivka(c,n,closed=False):
    """hladká křivka řídicími body, vzorkovaná po délce"""
    c=np.asarray(c,float); c=np.concatenate([c,c[:1]]) if closed else c; s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c[:,:3],axis=0),axis=1))]
    f=CubicSpline(s,c,bc_type='periodic' if closed else 'natural'); q=f(np.linspace(0,s[-1],n*12)); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q[:,:3],axis=0),axis=1))]
    t=np.linspace(0,d[-1],n,endpoint=not closed); return np.stack([np.interp(t,d,q[:,k]) for k in range(c.shape[1])],1)
def soustruh(prof,seg=24,axis='y',c=(0,0,0)):
    """rotační tvar; prof = (podél osy, poloměr)"""
    a=np.linspace(0,2*np.pi,seg,endpoint=False); E={'x':(0,1,2),'y':(1,2,0),'z':(2,0,1)}[axis]; A=np.zeros((len(prof),seg,3))
    for i,(t,r) in enumerate(prof): A[i,:,E[0]]=t; A[i,:,E[1]]=np.cos(a)*r; A[i,:,E[2]]=np.sin(a)*r
    o=sit(A,caps=(prof[0][1]>1e-6,prof[-1][1]>1e-6)); xf(o,T(*c))
    if prof[-1][0]>prof[0][0] or True: srovnej(o)
    return o
def srovnej(o): bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def deska(pts,th,axis='x',c=(0,0,0),bev=.002,seg=2):
    """vytažený obrys se zkosenou hranou; x->(y,z), y->(x,z), z->(x,y)"""
    n=len(pts); f={'x':lambda p,h:(h,p[0],p[1]),'y':lambda p,h:(p[0],h,p[1]),'z':lambda p,h:(p[0],p[1],h)}[axis]; Vv=[f(p,-th/2) for p in pts]+[f(p,th/2) for p in pts]; Fc=[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    me=bpy.data.meshes.new('p'); me.from_pydata([tuple(map(float,q)) for q in Vv],[],Fc); o=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(o); me.transform(T(*c)); return zkos(srovnej(o),bev,seg)
def zkos(o,w,seg=2,ang=35):
    if w: sel([o]); m=o.modifiers.new('b','BEVEL'); m.width=w; m.segments=seg; m.limit_method='ANGLE'; m.angle_limit=math.radians(ang); m.harden_normals=False; bpy.ops.object.modifier_apply(modifier='b')
    return o
def kvadr(c,s,bev=.003,seg=2,rot=None):
    seg=1 if max(s)<.07 else seg
    x,y,z=[q/2 for q in s]; o=deska([(-y,-z),(y,-z),(y,z),(-y,z)],2*x,'x',(0,0,0),bev,seg); return xf(o,T(*c)@(rot or Matrix()))
def elipsy(sec,m=32,axis='z'):
    """plášť ze superelips: sec = (podél, střed a, střed b, půlosa a, půlosa b, mocnina)"""
    a=np.linspace(0,2*np.pi,m,endpoint=False); E={'z':(2,0,1),'y':(1,0,2),'x':(0,1,2)}[axis]; A=np.zeros((len(sec),m,3))
    for i,(t,ca,cb,ra,rb,n) in enumerate(sec): c,s=np.cos(a),np.sin(a); A[i,:,E[0]]=t; A[i,:,E[1]]=ca+np.sign(c)*np.abs(c)**(2/n)*ra; A[i,:,E[2]]=cb+np.sign(s)*np.abs(s)**(2/n)*rb
    return srovnej(sit(A,caps=(True,True)))
def valec(a,b,r,r1=None,seg=12,zk=0.):
    a,b=np.asarray(a,float),np.asarray(b,float); r1=r if r1 is None else r1; d=b-a; L=np.linalg.norm(d); d=d/L
    if zk: p=[a,a,a+d*zk,b-d*zk,b,b]; rr=[0,r-zk,r,r1,r1-zk,0]
    else: p=[a,a,b,b]; rr=[0,r,r1,0]
    t=Vector(d); q=t.to_track_quat('Y','Z').to_matrix().to_4x4(); o=soustruh([(float((x-a)@d),float(z)) for x,z in zip(p,rr)],seg); return xf(o,T(*a)@q)
def soustruh_(c,n,prof,seg):
    o=soustruh(prof,seg); 
    return xf(o,T(*c)@Vector(n).to_track_quat('Y','Z').to_matrix().to_4x4())
def zaobl(w,h,r,n=5):
    """obdélník se zaoblenými rohy, bod po bodu"""
    return [(sx*(w-r)+r*math.cos(b+a*math.pi/2/n),sy*(h-r)+r*math.sin(b+a*math.pi/2/n)) for sx,sy,b in((1,1,0),(-1,1,math.pi/2),(-1,-1,math.pi),(1,-1,3*math.pi/2)) for a in range(n+1)]
def koule(c,r,seg=14,ring=8,sc=(1,1,1)):
    t=np.linspace(0,np.pi,ring+1); o=soustruh([(-math.cos(x),math.sin(x) if 0<i<ring else 0) for i,x in enumerate(t)],seg); return xf(o,T(*c)@Matrix.Diagonal((r*sc[0],r*sc[1],r*sc[2],1)))
def sroub(c,n,r=.006,h=.004,seg=6):
    """hlava šroubu s podložkou"""
    n=np.asarray(n,float); n/=np.linalg.norm(n); c=np.asarray(c,float); return join([soustruh_(c,n,[(0,r*1.6),(h*.35,r*1.55),(h*.35,0)],12),soustruh_(c,n,[(h*.35,r),(h*.9,r),(h,r*.85),(h,0)],seg)],'s')
class Sada:
    """sbírá díly podle uzlů; každá plocha nese třídu povrchu, číslo uzlu a loc"""
    def __init__(s): s.u={}; s.cur=None
    def uzel(s,n): s.cur=n; s.u.setdefault(n,[])
    def pridej(s,o,cls):
        o.data.materials.clear(); [o.data.uv_layers.remove(u) for u in list(o.data.uv_layers)]
        me=o.data; a=me.attributes.get('loc'); n=len(me.loops); L=np.zeros((n,3),F)
        if a: a.data.foreach_get('vector',q:=np.empty(n*3,F)); L[:]=q.reshape(-1,3)
        else: a=me.attributes.new('loc','FLOAT_VECTOR','CORNER')
        L[:,2]=rg.random(); a.data.foreach_set('vector',L.ravel()); attr(o,'part',cls); s.u[s.cur].append(o); return o
    def spoj(s,uzly=None):
        U={n:join(v,n) for n,v in s.u.items() if v and (uzly is None or n in uzly)}; [attr(o,'obj',i) for i,o in enumerate(U.values())]; return U
# ================================================================= pečení a export
def peci(o,id,res,ao=.3,samples=24,uhel=32,weights=None,klad=60,okraj=4,rozvin=None):
    o.name='hull'; smooth(o,uhel); o.data.materials.append(simple_mat('m0',(.5,.5,.5))); m=o.data.materials[0]; bk.AO_DIST=ao; rozvin(o) if rozvin else unwrap(o,res,okraj,angle=klad,weights=weights); log('uv',id); mp={}
    a=o.data.attributes['loc'];
    for kd in('pos','nrm','part','point','loc'):
        if kd=='loc':
            nt=m.node_tree; b=nt.nodes['Principled BSDF']; g=nt.nodes.new('ShaderNodeAttribute'); g.attribute_name='loc'; nt.links.new(g.outputs['Vector'],b.inputs['Base Color']); mp[kd]=bake(o,'color',res,1)[...,:3].astype(F); nt.nodes.remove(g)
        else: mp[kd]=bake(o,kd,res,1)[...,:4 if kd=='pos' else 3 if kd=='nrm' else 1].astype(F)
    q=bake(o,'ao',res//2,samples)[...,0]; q=cv2.bilateralFilter(q,5,.15,3); mp['ao']=cv2.resize(q,(res,res))[...,None]; mp['color']=np.zeros((res,res,3),F); np.savez(f'{WK}/{id}.npz',**mp); o.name=id; log('upečeno',id,'tris',tris(o))
class Malba(Paint):
    """malování z upečených map; měřítko texelu je místní, protože díly mají různou váhu v atlasu"""
    def __init__(s,id,res):
        m=dict(np.load(f'{WK}/{id}.npz')); super().__init__(m,res); s.loc=m['loc'].reshape(res*res,3)[s.m]; s.id=id
        d=np.full((res,res),np.nan,F); P=m['pos']; e=np.linalg.norm(P[1:,:-1,:3]-P[:-1,:-1,:3],axis=-1); ok=(P[1:,:-1,3]>.5)&(P[:-1,:-1,3]>.5)&(e<s.px*6)&(e>1e-9); d[:-1,:-1][ok]=e[ok]
        q=np.isfinite(d).astype(F); k=(25,25); s.pmap=np.where(cv2.blur(q,k)>1e-3,cv2.blur(np.nan_to_num(d),k)/np.maximum(cv2.blur(q,k),1e-3),s.px); s.pt=s.pmap.reshape(-1)[s.m]; print(id,'texel %.2f mm'%(s.px*1e3))
    def normal(s,strength=1.):
        q=s.px; s.px=s.pmap; n=super().normal(strength); s.px=q; return n
    def rim(s,w):
        q=s.px; s.px=1.; mk=np.zeros(s.res*s.res,np.uint8); mk[s.m]=1; d=cv2.distanceTransform(np.pad(mk.reshape(s.res,s.res),1),cv2.DIST_L2,5)[1:-1,1:-1].ravel()[s.m]*s.pt; s.px=q; return np.clip(1-d/w,0,1).astype(F)
    def zaklad(s,tab,f=6.):
        """tab: třída -> (barva, drsnost, kovovost, rozptyl barvy)"""
        P=s.P; s.n=fbm(P,f,4,5); s.f=noise(P,f*22,3)*.6+noise(P,f*50,4)*.4; s.g=fbm(P,f*2.6,4,6); s.kus=s.loc[:,2]
        for c,(col,r,m,a) in tab.items():
            q=s.part==c
            if q.any(): s.alb[q]=np.asarray(col,F)*(1+2*a*(s.n[q]-.5)+a*.6*(s.f[q]-.5)+a*.5*(s.kus[q]-.5))[:,None]; s.rough[q]=r+.16*(s.g[q]-.5)+.05*(s.f[q]-.5); s.metal[q]=m
    def je(s,*c): return np.isin(s.part,c)
    def hrany(s,tr,sirka,barva,rough=.35,metal=.8,sila=.9,f=60):
        rm=s.rim(np.maximum(sirka,s.pt*2.5)); e=s.je(*tr)*ss(.60,.95,rm*.72+.55*fbm(s.P,f,3,91)*ss(0,.3,rm))*sila; s.mix(barva,e); s.metal+=(metal-s.metal)*e; s.rough+=(rough-s.rough)*e; return e
    def decal(s,img,c,u,v,size,mask,w=1.,rough=None):
        n=np.cross(u,v); return super().decal(img,c,u,v,size,mask&(s.N@np.asarray(n,F)>.15),w,rough)
    def spina(s,barva,sila=.6,f=20,krome=()):
        g=np.clip(sila*((1-s.ao)*1.2*ss(.15,.6,s.g)+.30*ss(.52,.8,fbm(s.P,f,4,7))),0,.8)*~np.isin(s.part,krome); s.mix(barva,g); s.rough+=(.8-s.rough)*g*.6; s.metal*=1-g*.5; return g
    def uloz(s,res=None,sila=1.,ao=.4): s.save(f'{WK}/{s.id}',sila,size=res or s.res,ao_in_alb=ao); log('namalováno',s.id)
def umisti(o,M,rodic=None):
    """počátek a osy uzlu podle M (pracovní osy); data se přepočtou"""
    o.data.transform(M.inverted()); o.matrix_world=M
    if rodic: set_parent(o,rodic)
def vahy(o):
    """normály vážené plochou: zkosené hrany nedělají falešné přechody na rovných plochách"""
    sel([o]); m=o.modifiers.new('w','WEIGHTED_NORMAL'); m.keep_sharp=True; m.weight=60; bpy.ops.object.modifier_apply(modifier='w')
def cisti(o):
    for n in [u.name for u in o.data.uv_layers if u.name!='atlas']: o.data.uv_layers.remove(o.data.uv_layers[n])
    for a in [a.name for a in o.data.attributes if a.name in('part','obj','loc')]: o.data.attributes.remove(o.data.attributes[a])
def vyvez(id,obs,q=88):
    p=f'{CIL}/{id}.glb'; export(p,obs,q); report(p); bpy.context.view_layer.update()
    for o in obs: print('  %-16s'%o.name,'rodič',o.parent.name if o.parent else '-','počátek (Godot)',[round(v,4) for v in (o.matrix_world.translation.x,o.matrix_world.translation.z,-o.matrix_world.translation.y)], 'tris %d'%tris(o) if o.type=='MESH' else 'prázdný')
def prazdny(n,M,rodic=None):
    e=bpy.data.objects.new(n,None); bpy.context.scene.collection.objects.link(e); e.matrix_world=M
    if rodic: set_parent(e,rodic)
    return e
def osy(poloha,vpred,nahoru=(0,0,1)):
    """matice uzlu: v Godotu -Z míří ve směru vpred"""
    y=Vector(vpred).normalized(); z=Vector(nahoru); z=(z-y*z.dot(y)).normalized(); x=y.cross(z); M=Matrix((x,y,z)).transposed().to_4x4(); M.translation=Vector(poloha); return M
# ================================================================= člun
LEV,PRAV=-1,1
class Valec:
    """nafukovací válec do U: osa, poloměr a povrch v souřadnicích (délka s, úhel th ve stupních; 0 nahoře, + dovnitř, - ven)"""
    RID=[(.64,-1.80,.105),(.64,-1.35,.092),(.64,-.6,.09),(.64,.2,.09),(.628,.62,.104),(.570,.98,.145),(.44,1.29,.197),(.235,1.505,.240),(0,1.585,.258)]
    def __init__(s,n=100):
        c=s.RID+[(-x,y,z) for x,y,z in s.RID[:-1][::-1]]; s.C=krivka(c,n); s.s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(s.C,axis=0),axis=1))]; s.L=s.s[-1]; t=np.gradient(s.C,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True)
        u=np.array([0,0,1.]); N=u-t*(t@u)[:,None]; N/=np.linalg.norm(N,axis=1,keepdims=True); s.t,s.N,s.B=t,N,np.cross(t,N)
        s.svy=[.42,1.30,2.12,2.62,3.02,s.L-3.02,s.L-2.62,s.L-2.12,s.L-1.30,s.L-.42]
    def r(s,x):
        d=np.minimum(x,s.L-x); r=np.interp(d,[0,.012,.035,.07,.42],[.030,.055,.074,.087,.21]); r=np.where(d>2.3,.21-.012*ss(2.3,3.3,d),r)
        for q in s.svy: r=r*(1-.007*np.exp(-((x-q)/.03)**2))
        return r
    def bod(s,x,th,off=0.):
        x=np.asarray(x,float); th=np.radians(np.asarray(th,float)); I=lambda A: np.stack([np.interp(x,s.s,A[:,k]) for k in range(3)],-1); N,B=I(s.N),I(s.B); d=np.cos(th)[...,None]*N-np.sin(th)[...,None]*B; d/=np.linalg.norm(d,axis=-1,keepdims=True); return I(s.C)+d*(s.r(x)+off)[...,None],d,I(s.t)
    def plast(s,m=32):
        rov=(s.s>.5)&(s.s<2.05)|(s.s<s.L-.5)&(s.s>s.L-2.05); x=np.unique(np.r_[s.s[~rov|(np.arange(len(s.s))%3==0)],.012,.035,.07,[q+e for q in s.svy for e in(-.016,.016)],s.L-.012,s.L-.035,s.L-.07]); th=-np.linspace(0,360,m,endpoint=False); A=s.bod(x[:,None].repeat(m,1),th[None].repeat(len(x),0))[0]; A=np.concatenate([A[:1]*0+A[:1].mean(1,keepdims=True),A,A[-1:]*0+A[-1:].mean(1,keepdims=True)]); return sit(A,np.r_[x[0],x,x[-1]])
    def lista(s,a,b,th,prof,krok=.05,th2=None):
        """profil (šířka po obvodu, výška) tažený po povrchu"""
        x=np.linspace(a,b,max(2,int((b-a)/krok)+1)); x=np.sort(np.r_[x,a+.002,b-.002]); th=np.broadcast_to(th,len(x)); rows=[]
        for w,h in prof: hh=np.full(len(x),float(h)); hh[[0,-1]]=-.002; rows.append(s.bod(x,th+np.degrees(w/s.r(x)),hh)[0])
        o=sit(np.stack(rows,1),x,np.linspace(0,1,len(prof)),closed=False); return s.ven(o,s.bod((a+b)/2,th[0])[1] if b-a<1 else None)
    def ven(s,o,d=None):
        """natočí plášť ven z válce"""
        bm=bmesh.new(); bm.from_mesh(o.data); f=sorted(bm.faces,key=lambda f:-f.calc_area())[:12]; c=0
        for q in f: p=np.array(q.calc_center_median()); k=np.argmin(((s.C-p)**2).sum(1)); c+=np.dot(p-s.C[k],q.normal)
        if c<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
        bm.to_mesh(o.data); bm.free(); return o
    def zaplata(s,x,th,ls,lt,h=.0022,n=2.,m=20,pol=0.):
        """nalepená záplata (superelipsa) s mírně vystouplým okrajem"""
        a=np.linspace(0,2*np.pi,m,endpoint=False); c,q=np.cos(a),np.sin(a); c=np.sign(c)*np.abs(c)**(2/n); q=np.sign(q)*np.abs(q)**(2/n); R_=float(s.r(np.array(x))); rows=[]
        for k,o in((0,h+pol),(.5,h+pol*.7),(.96,h),(1.,-.0005)): rows.append(s.bod(x+c*ls*k,th+np.degrees(q*lt*k/R_),np.full(m,o))[0])
        return s.ven(sit(np.array(rows),[0,ls*.5,ls*.96,ls]))
def podlaha_sirka(V_,zf=.035):
    """poloviční šířka mezi válci ve výšce podlahy jako funkce y"""
    k=len(V_.s)//2+1; r=V_.r(V_.s[:k]); d=np.sqrt(np.maximum(r**2-(V_.C[:k,2]-zf)**2,1e-4)); p=V_.C[:k]-V_.B[:k]*d[:,None]; return lambda y: np.interp(y,p[:,1],p[:,0])
OFF=dict(Clun=(0,0,0),Motor=(4,0,0),Vrtule=(5.5,0,0),Echolot=(4,3,0),Podberak=(5.5,3,0))
OSA=(0,-1.535,0); HRIDEL=(0,-1.700,-.355); OKO_=(0,-.07,.985)
SON=(.545,.40,.455)                                   # kloub sonaru
def sonar_M():
    d=Vector(OKO_)+Vector((.22,0,0))-Vector(SON); return osy(SON,-d)      # displej kouká k očím: místní +Z v Godotu
POD_M=T(.205,.50,.037)@R(-9,'Z')                      # podběrák na podlaze: počátek ve spoji násady a obruče
def geo_valce(k,W_):
    k.pridej(W_.plast(),PVC); L=W_.L
    # oděrka po celém obvodu a nášlapné pásy na lavici
    k.pridej(W_.lista(.10,L-.10,-93,[(-.030,-.001),(-.027,.007),(-.014,.009),(-.008,.017),(.008,.017),(.014,.009),(.027,.007),(.030,-.001)],.075),GUMA)
    for a,b in((1.24,1.98),(L-1.98,L-1.24)): k.pridej(W_.lista(a,b,43,[(-.034,-.001),(-.031,.003),(-.015,.003),(-.013,.010),(.013,.010),(.015,.003),(.031,.003),(.034,-.001)],.18),GUMA)
    # ochranné pásy dna
    k.pridej(W_.lista(.35,L-.35,172,[(-.05,-.001),(-.048,.003),(.048,.003),(.05,-.001)],.12),PVC2)
    # záchytné lano s kováním
    fit=[.72,1.22,1.72,2.22,2.68]; fit=[(q,-44.) for q in fit]+[(L-q,-44.) for q in fit[::-1]]
    for x,th in fit:
        k.pridej(W_.zaplata(x,th,.052,.036,.0028,2.3,16),PVC2); p,n,t=W_.bod(x,th); b=np.cross(t,n); k.pridej(W_.zaplata(x,th,.030,.018,.0075,3,10),PLAST)
        a=np.linspace(-.15,math.pi+.15,7); k.pridej(hadice([p+n*(.004+.0135*math.sin(q))+b*.0145*math.cos(q) for q in a],.0046,6,up=t,caps=False),PLAST)
    for g in(fit[:5],fit[5:]):
        P_=[]
        for (a,th),(b,_) in zip(g[:-1],g[1:]):
            q=np.linspace(0,1,13)[:-1]; e=4*q*(1-q); P_.append(W_.bod(a+(b-a)*q,th-15*e**.8,.0062+.0045*(1-e)**6)[0])
        P_.append(W_.bod(np.array([g[-1][0]]),g[-1][1],np.array([.0107]))[0]); P_=np.concatenate(P_); k.pridej(hadice(P_,.0056,6),LANO)
        for q,sg in((0,-1),(-1,1)): k.pridej(koule(P_[q]+(P_[q]-P_[1 if q==0 else -2])*.55,.011,10,6,(1,1,.9)),LANO)
    # držadla: dvě u přídě uvnitř, jedno na přídi, dvě u zádi
    for x,th in((2.42,38),(L-2.42,38),(L/2,8),(.78,34),(L-.78,34)):
        k.pridej(W_.zaplata(x,th,.125,.040,.0026,3.2,20),PVC2); q=np.linspace(-1,1,13); P_=W_.bod(x+q*.088,np.full(13,th),.004+.030*(1-np.abs(q)**4.))[0]; k.pridej(hadice(P_,1.,8,caps=False,prof=[(math.cos(a)*.0058,math.sin(a)*.0125) for a in np.linspace(0,2*math.pi,8,endpoint=False)],up=W_.bod(x-.088,th)[1]),GUMA)
        for s in(-1,1): k.pridej(W_.zaplata(x+s*.092,th,.024,.021,.0085,2.6,14,.002),GUMA)
    # ventily
    for x,th in((.98,64),(L-2.32,66),(L-.98,64)):
        p,n,t=W_.bod(x,th); M=osy(p,n,t); k.pridej(W_.zaplata(x,th,.047,.047,.0025,2,24),PVC2)
        k.pridej(xf(soustruh([(.000,.034),(.006,.034),(.008,.031),(.008,.0)],28),M),PLAST); k.pridej(xf(soustruh([(.008,.0275),(.017,.0275),(.0195,.025),(.0195,.017),(.0165,.015),(.0165,0)],28),M),PLAST2)
        for i in range(3): k.pridej(xf(kvadr((0,.019,0),(.032,.007,.0045),.0012,1,R(60*i,'Y')),M),PLAST2)
        k.pridej(hadice([p+n*.013+np.asarray(M.to_3x3()@Vector((math.cos(a)*q,0,math.sin(a)*q))) for a,q in zip(np.linspace(0,.9,7),np.linspace(.028,.046,7))],.0022,6),PLAST2)
    # tažné oko na přídi vně
    p,n,t=W_.bod(L/2,-112); k.pridej(W_.zaplata(L/2,-112,.075,.06,.003,2.2,24),PVC2); b=np.cross(t,n); a=np.linspace(0,2*math.pi,18,endpoint=False); k.pridej(hadice([p+n*.018+t*.026*math.cos(q)-Vector((0,0,1))*0+np.array([0,0,-1])*(.012+.026*math.sin(q)) for q in a],.0042,8,True),NEREZ); k.pridej(W_.zaplata(L/2,-108,.022,.02,.016,2.5,14),PVC2)
def geo_vnitrek(k,W_):
    hw=podlaha_sirka(W_); zc=lambda y: np.interp(y,W_.C[:len(W_.s)//2+1,1],W_.C[:len(W_.s)//2+1,2]); xc=lambda y: np.interp(y,W_.C[:len(W_.s)//2+1,1],W_.C[:len(W_.s)//2+1,0])
    # dno: kýlová plachta, nahoře vnitřní strana
    rows=[]; yy=np.r_[np.linspace(-1.42,.6,12),np.linspace(.75,1.52,12)]; t=np.linspace(-1,1,13)
    for y in yy:
        z=zc(y)-.21; w=xc(y)*.985; vr=max(.010,z+.035); a=np.abs(t); rows.append(np.concatenate([np.stack([t*w,np.full(13,y),vr+.030*a**6],1),np.stack([-t*w,np.full(13,y),z+.012-.062*(1-a)**1.2],1)]))
    k.pridej(srovnej(sit(rows,caps=(True,True))),PVC2)
    # lamelová podlaha z hliníkových profilů
    y0,p=-1.375,.1215
    for i in range(21):
        a,b=y0+i*p+.002,y0+(i+1)*p-.0025; m=(a+b)/2; w0,w1=hw(a)-.012,hw(b)-.012; dz=rg.normal(0,.0007); o=deska([(-w0,a),(w0,a),(w1,b),(-w1,b)],.020,'z',(0,0,.025+dz),.0028,1); k.pridej(o,HLINIK)
        for s in(-1,1): k.pridej(xf(kvadr((0,0,0),(.030,p-.012,.0125),.003,1,R(0,'Z')),T(s*(min(w0,w1)-.004),m,.0275+dz)),PLAST)
    # zrcadlo: lodní překližka s kováním
    ob=[(-.455,-.03),(.455,-.03),(.478,.02),(.482,.10),(.462,.185),(.415,.262),(.30,.288),(.205,.292),(.165,.322),(-.165,.322),(-.205,.292),(-.30,.288),(-.415,.262),(-.462,.185),(-.482,.10),(-.478,.02)]; k.pridej(deska(ob,.036,'y',(0,-1.42,0),.004,2),DREVO)
    k.pridej(kvadr((0,-1.396,.225),(.27,.012,.17),.004,2),PLAST); k.pridej(kvadr((0,-1.444,.225),(.27,.012,.17),.004,2),PLAST); k.pridej(kvadr((0,-1.42,.3235),(.31,.050,.010),.003,2),HLINIK)
    for s in(-1,1):
        k.pridej(kvadr((s*.462,-1.394,.100),(.050,.016,.140),.004,2,R(-s*5,'Y')),GUMA)
        for z in(.065,.105,.145): k.pridej(sroub((s*(.455+.05*z),-1.386,z),(0,1,0),.0062),NEREZ)
        for x in(.105,): 
            for z in(.165,.285): k.pridej(sroub((s*x,-1.390,z),(0,1,0),.0058),NEREZ)
    k.pridej(xf(soustruh([(.0,.026),(.005,.026),(.007,.023),(.007,.016),(.013,.015),(.014,.012),(.014,0)],22),T(.30,-1.402,.070)),PLAST2)
    # lavice: lakované prkno, polstr s lemem, příchytky
    k.pridej(deska([(-.545,-.125),(.545,-.125),(.56,-.11),(.56,.11),(.545,.125),(-.545,.125),(-.56,.11),(-.56,-.11)],.024,'z',(0,-.15,.262),.006,3),DREVO)
    for s in(-1,1):
        k.pridej(kvadr((s*.515,-.15,.2775),(.062,.262,.007),.002,2),HLINIK); k.pridej(kvadr((s*.535,-.15,.246),(.050,.20,.018),.004,2),PLAST)
        for q in(-.085,.085): k.pridej(sroub((s*.515,-.15+q,.281),(0,0,1),.0062),NEREZ)
    sx=np.r_[-1,-.995,-.975,-.93,-.80,-.5,0,.5,.80,.93,.975,.995,1]; A=[]
    for q in sx:
        e=(1-abs(q)**14)**(1/3); a=np.linspace(0,2*np.pi,30,endpoint=False); c,s=np.cos(a),np.sin(a); hy,hz=.112*(.90+.10*e),.024*max(e,.05); y=np.sign(c)*np.abs(c)**(2/9.)*hy; z=np.sign(s)*np.abs(s)**(2/3.6)*hz; pu=1+.16*(1-(y/.115)**2)*(1-q**6)*(z>0); pu*=1-.10*np.exp(-((abs(q)-.33)/.035)**2)*(z>0); A.append(np.stack([np.full(30,q*.415),y-.15,.299+z*pu],1))
    k.pridej(srovnej(sit(A,caps=(True,True))),LATKA)
    for z in(.317,.283): k.pridej(hadice([(x,y-.15,z) for x,y in zaobl(.4165,.1145,.028)],.0030,6,True),PLAST)
    # popruhy pod lavici
    for s in(-1,1): k.pridej(kvadr((s*.30,-.15,.262),(.040,.262,.0285),.004,2),PLAST)
    # smotané lano na přídi
    n=125; a=np.linspace(0,2*math.pi*5.3,n); r=.135+.018*np.sin(a*.37+1)+.012*np.sin(a*1.13)+.006*np.sin(a*2.7); z=.044+.0085*np.clip(np.floor(a/(2*math.pi))*.62+.35*np.sin(a*.9)**2,0,9); P_=np.stack([-.03+r*np.cos(a)*1.12+.010*np.sin(a*.21),.985+r*.72*np.sin(a),z],1); kon=[(.14,1.09,.046),(.08,1.18,.052),(.03,1.27,.085),(.0,1.35,.13)]; k.pridej(hadice(np.concatenate([P_,krivka([P_[-1]]+kon,18)[1:]]),.0062,6),LANO)
    k.pridej(hadice([P_[0]+np.array([math.cos(q)*.02,math.sin(q)*.02,.002]) for q in np.linspace(0,5.8,14)],.0062,6),LANO)
def list_(R0,R1,ch,sto,tl=.007,n=9,m=14):
    """list lodního šroubu, osa Y"""
    A=[]
    for r in np.linspace(R0,R1,n):
        q=(r-R0)/(R1-R0); c=ch*(.62+.9*q-1.35*q**3)*math.sqrt(max(1-q**7,.02)); b=math.atan(sto/(2*math.pi*r)); a=np.linspace(0,2*np.pi,m,endpoint=False); u=np.cos(a)*c/2+.010*q*q; w=np.sin(a)*tl/2*(1-.75*q)-.012*(u/ch)**2; A.append(np.stack([u*math.cos(b)-w*math.sin(b),u*math.sin(b)+w*math.cos(b)-.012*q,np.full(m,r)],1))
    return srovnej(sit(A,caps=(True,True)))
def geo_vybava(k,W_):
    k.uzel('Clun')
    # kufřík na nástrahy
    M=T(-.225,.47,.036)@R(7,'Z'); q=lambda o,c: k.pridej(xf(o,M),c)
    q(elipsy([(0,0,0,.170,.088,9),(.004,0,0,.173,.091,9),(.095,0,0,.180,.098,9),(.097,0,0,.180,.098,9)],36),PLAST2); q(elipsy([(.099,0,0,.186,.104,9),(.112,0,0,.186,.104,9),(.114,0,0,.181,.099,9),(.140,0,0,.176,.094,8),(.150,0,0,.168,.086,7),(.152,0,0,.150,.070,6)],36),KAPOTA)
    for s in(-1,1): q(kvadr((s*.105,-.101,.098),(.036,.012,.050),.003,2),PLAST); q(kvadr((s*.105,-.108,.080),(.030,.006,.012),.002,2),PLAST); q(kvadr((s*.100,.100,.104),(.050,.012,.020),.004,2),PLAST)
    q(hadice(krivka([(-.066,0,.152),(-.064,0,.170),(-.050,0,.182),(0,0,.185),(.050,0,.182),(.064,0,.170),(.066,0,.152)],17),1.,10,prof=[(math.cos(a)*.0065,math.sin(a)*.0115) for a in np.linspace(0,2*math.pi,10,endpoint=False)]),PLAST)
    for s in(-1,1): q(kvadr((s*.066,0,.153),(.022,.030,.008),.003,2),PLAST)
    for y in(-.05,0,.05): q(kvadr((0,y,.151),(.236 if y else .001,.010,.004),.0015,1),KAPOTA) if y else 0
    # držák prutu na levoboku
    x,th=W_.L-2.02,20; p,n,t=W_.bod(x,th); k.pridej(W_.zaplata(x,th,.070,.060,.004,2.3,26),PVC2); k.pridej(W_.zaplata(x,th,.050,.042,.011,2.6,24,.004),PLAST); D=DRZAK_SM; a0=p+n*.012; k.pridej(valec(a0,a0+n*.050,.021,.017,18,.002),PLAST); k.pridej(koule(a0+n*.055,.021,16,10),PLAST); M=osy(DRZAK_KLOUB,D)
    k.pridej(xf(soustruh([(-.105,.0),(-.105,.021),(-.100,.024),(.080,.024),(.086,.028),(.100,.028),(.103,.026),(.103,.0205),(-.080,.0195),(-.080,.0)],26),M@T(0,0,.030)),PLAST); k.pridej(xf(kvadr((0,-.01,.005),(.022,.06,.030),.004,2),M),PLAST)
    for s in(-1,1): k.pridej(xf(valec((s*.010,-.01,.004),(s*.020,-.01,.004),.010,seg=14,zk=.002),M),PLAST2)
    # rameno sonaru na pravoboku a kabel
    x,th=2.12,18; p,n,t=W_.bod(x,th); k.pridej(W_.zaplata(x,th,.066,.056,.004,2.3,26),PVC2); k.pridej(W_.zaplata(x,th,.046,.040,.010,2.6,24,.003),PLAST); S=np.array(SON); a0=p+n*.012; k.pridej(valec(a0,a0+n*.018,.016,.012,16,.002),PLAST); k.pridej(koule(a0+n*.026,.0155,16,10),GUMA); e=np.array(sonar_M()@Vector((0,.052,-.028))); b0=a0+n*.026; d=(e-b0)/np.linalg.norm(e-b0)
    k.pridej(xf(elipsy([(-.012,0,0,.013,.017,3),(-.006,0,0,.018,.022,3),(.0,0,0,.018,.022,3),(np.linalg.norm(e-b0),0,0,.017,.020,3),(np.linalg.norm(e-b0)+.008,0,0,.012,.015,3)],20,'y'),osy(b0,d,t)),PLAST); mm=(b0+e)/2; side=np.cross(d,t); side/=np.linalg.norm(side); k.pridej(valec(mm+side*.012,mm+side*.034,.0045,seg=10),NEREZ); k.pridej(xf(kvadr((0,.0,0),(.040,.012,.014),.004,2),osy(mm+side*.036,side,d)),PLAST)
    c=[tuple(sonar_M()@Vector(q)) for q in((-.03,.030,-.035),(-.035,.065,-.075))]+[tuple(W_.bod(2.10,-6,.012)[0]),tuple(W_.bod(1.95,-2,.005)[0]),tuple(W_.bod(1.6,6,.005)[0]),tuple(W_.bod(1.1,4,.005)[0]),tuple(W_.bod(.75,16,.005)[0]),tuple(W_.bod(.52,42,.006)[0]),(.43,-1.40,.262),(.30,-1.385,.297),(.285,-1.42,.302),(.28,-1.452,.27),(.28,-1.452,.0)]; k.pridej(hadice(krivka(c,64),.0032,6),GUMA)
    for x,th in((1.85,1),(1.35,5.5),(.9,12)): k.pridej(W_.zaplata(x,th,.016,.024,.0085,2.6,14,.0),PVC2)
    # závěs motoru: svěrky na zrcadle
    for s in(-1,1):
        k.pridej(deska([(-1.372,.215),(-1.372,.300),(-1.385,.340),(-1.47,.350),(-1.515,.325),(-1.515,.06),(-1.485,.04),(-1.452,.06),(-1.452,.312),(-1.398,.312),(-1.398,.215)],.016,'x',(s*.066,0,0),.003,2),KAPOTA); k.pridej(valec((s*.066,-1.400,.243),(s*.066,-1.345,.243),.0065,seg=12),NEREZ); k.pridej(valec((s*.066,-1.402,.243),(s*.066,-1.396,.243),.020,seg=18,zk=.001),NEREZ); k.pridej(koule((s*.066,-1.345,.243),.011,12,8),PLAST); k.pridej(xf(kvadr((0,0,0),(.066,.009,.014),.004,2),T(s*.066,-1.342,.243)@R(35*s+12,'Y')),PLAST)
    k.pridej(kvadr((0,-1.49,.10),(.125,.030,.05),.005,2),KAPOTA); k.pridej(valec((-.085,-1.495,.318),(.085,-1.495,.318),.010,seg=14,zk=.002),NEREZ)
    # ----- motor, osa řízení OSA
    k.uzel('Motor'); K=k.pridej; x0,y0,_=OSA
    K(xf(elipsy([(.372,0,-.040,.078,.115,3.2),(.385,0,-.045,.097,.146,3.4),(.425,0,-.050,.108,.164,3.4),(.432,0,-.050,.108,.164,3.4)],36),T(0,y0,0)),PLAST)
    K(xf(elipsy([(.436,0,-.050,.112,.168,3.4),(.446,0,-.050,.114,.171,3.4),(.50,0,-.052,.117,.176,3.3),(.58,0,-.056,.116,.174,3.2),(.645,0,-.062,.110,.163,3.0),(.690,0,-.068,.097,.142,2.8),(.715,0,-.072,.078,.114,2.6),(.728,0,-.076,.050,.074,2.4),(.731,0,-.078,.020,.030,2.2)],40),T(0,y0,0)),KAPOTA)
    K(kvadr((0,y0-.238,.555),(.120,.012,.075),.004,2),PLAST); [K(kvadr((0,y0-.246,.530+.016*i),(.105,.010,.006),.002,1),PLAST) for i in range(4)]
    K(kvadr((0,y0+.122,.575),(.070,.016,.034),.006,2,R(-6,'X')),PLAST); K(xf(elipsy([(-.008,0,0,.030,.009,2.6),(.008,0,0,.030,.009,2.6)],20),T(0,y0+.140,.575)),PLAST2); K(valec((.052,y0-.03,.700),(.052,y0-.03,.735),.026,.024,22,.004),PLAST2)
    K(kvadr((-.112,y0+.02,.470),(.012,.050,.026),.004,2),PLAST2)
    K(xf(elipsy([(-.165,0,-.030,.017,.055,2.2),(-.05,0,-.024,.021,.057,2.3),(.12,0,-.018,.028,.060,2.5),(.26,0,-.015,.036,.066,2.6),(.35,0,-.025,.052,.085,2.8),(.374,0,-.035,.062,.100,3)],30),T(0,y0,0)),KAPOTA); K(valec((0,y0+.030,.05),(0,y0+.030,.345),.024,seg=18,zk=.003),NEREZ)
    zp=-.175; K(deska([(-.030,.060),(.030,.060),(.070,-.010),(.082,-.12),(.070,-.225),(.040,-.262),(-.040,-.262),(-.070,-.225),(-.082,-.12),(-.070,-.010)],.008,'z',(0,y0,zp),.003,2),KAPOTA); K(xf(elipsy([(-.300,0,-.030,.020,.062,2.2),(-.17,0,-.030,.017,.056,2.2)],26),T(0,y0,0)),KAPOTA)
    hz=HRIDEL[2]; K(soustruh([(y0+.075,0),(y0+.070,.010),(y0+.055,.020),(y0+.02,.031),(y0-.04,.036),(y0-.10,.035),(HRIDEL[1]+.014,.031),(HRIDEL[1]+.012,.0)],26,'y',(0,0,hz)),KAPOTA); K(deska([(-1.500,-.030),(-1.60,-.032),(-1.655,-.030),(-1.640,-.115),(-1.615,-.128),(-1.590,-.115)],.008,'x',(0,0,hz),.0025,2),KAPOTA); K(xf(elipsy([(-.33,0,-.030,.022,.062,2.2),(-.295,0,-.030,.020,.062,2.2)],26),T(0,y0,0)),KAPOTA)
    K(kvadr((0,y0+.115,.405),(.050,.08,.042),.008,2,R(6,'X')),PLAST); m0,m1=np.array([0,y0+.13,.410]),np.array([0,y0+.40,.450]); K(xf(elipsy([(0,0,0,.017,.015,3),(.272,0,0,.014,.0125,3)],18,'y'),osy(m0,m1-m0)),KAPOTA); d=(m1-m0)/np.linalg.norm(m1-m0); M=osy(m1,d); K(xf(soustruh([(-.012,.0),(-.012,.0185),(.0,.0185),(.002,.0165)]+[(.006+.0085*i+e,r) for i in range(13) for e,r in((0,.0165),(.0015,.0182),(.0055,.0182),(.007,.0165))]+[(.120,.019),(.128,.019),(.131,.016),(.131,0)],20),M),GUMA); K(xf(valec((0,.131,0),(0,.139,0),.009,seg=16,zk=.002),M),CERVENA)
    K(hadice(krivka([(.030,y0+.13,.425),(.045,y0+.16,.455),(.040,y0+.12,.50),(.028,y0+.105,.485)],14),.0045,8),GUMA)
    # ----- vrtule
    k.uzel('Vrtule'); o0=T(*HRIDEL)
    K(xf(soustruh([(.010,.0),(.010,.030),(-.045,.0265),(-.050,.022),(-.052,.0)],24),o0),PLAST); K(xf(soustruh([(-.050,.012),(-.066,.011),(-.070,.008),(-.071,.0)],14),o0),NEREZ)
    for i in range(3): K(xf(list_(.022,.098,.092,.115),o0@R(120*i,'Y')@T(0,-.018,0)),KAPOTA)
    # ----- sonar: místní osy uzlu, displej kouká v ose -Y (pracovní)
    k.uzel('Echolot'); M=sonar_M(); q=lambda o,c: k.pridej(xf(o,M),c)
    q(elipsy([(-.013,0,0,.122,.079,8),(-.011,0,0,.1245,.0815,8),(.006,0,0,.1245,.0815,8),(.012,0,0,.118,.075,8),(.030,0,0,.095,.058,6),(.034,0,0,.088,.052,6)],36,'y'),PLAST); q(deska([(-.110,-.0635),(.110,-.0635),(.110,.0665),(-.110,.0665)],.002,'y',(0,-.0130,0),.0006,1),PLAST2)
    for i in range(5): q(kvadr((-.066+.033*i,-.0142,-.0715),(.021,.0035,.0075),.0012,1),GUMA)
    for s in(-1,1): q(valec((s*.122,.008,0),(s*.146,.008,0),.017,.015,20,.002),PLAST); q(kvadr((s*.134,.030,-.004),(.010,.052,.022),.003,2),PLAST)
    q(kvadr((0,.052,-.006),(.278,.010,.024),.003,2),PLAST); q(valec((0,.045,-.028),(0,.060,-.028),.018,seg=18,zk=.002),PLAST); q(kvadr((0,.052,-.018),(.032,.012,.022),.003,1),PLAST); [q(valec((x,.030,.010),(x,.044,.006),.008,seg=12,zk=.001),PLAST2) for x in(-.03,.03)]
    # ----- podběrák
    k.uzel('Podberak'); geo_podberak(k,POD_M)
OBRUC=[(0,.0),(.075,.012),(.165,.085),(.218,.215),(.205,.345),(.140,.440),(.0,.468),(-.140,.440),(-.205,.345),(-.218,.215),(-.165,.085),(-.075,.012)]
def geo_podberak(k,M):
    q=lambda o,c: k.pridej(xf(o,M),c); C=[(x,y,.007) for x,y in OBRUC]; q(hadice(krivka(C,54,True),.0055,8,True),HLINIK)
    q(kvadr((0,-.012,.008),(.060,.058,.022),.006,3),PLAST); q(valec((0,-.030,.008),(0,-.060,.008),.014,.0125,18,.002),PLAST); q(valec((0,-.055,.008),(0,-.33,.008),.0095,seg=16),HLINIK); q(soustruh([(-.345,.0),(-.345,.0135),(-.340,.0145),(-.322,.0145),(-.318,.0125),(-.318,0)],18,c=(0,0,.008)),PLAST2); q(valec((0,-.335,.008),(0,-.44,.008),.0115,seg=16),HLINIK); q(soustruh([(-.625,.0),(-.625,.012),(-.622,.0155),(-.612,.0165),(-.45,.0155),(-.440,.0145),(-.438,.0)],20,c=(0,0,.008)),EVA)
    a=np.linspace(0,2*math.pi,14,endpoint=False); q(hadice([(math.cos(t)*.016,-.640-math.sin(t)*.022,.008+.004*math.cos(t)) for t in a],.0022,6,True),LANO)
def sitovina(hloubka,lezi,m=44,n=12):
    """vak ze síťoviny; UV podle skutečné délky, oko 15 mm"""
    C=krivka([(x,y,.007) for x,y in OBRUC],m,True)[:,:2]; s=np.array([0,.235]); A=[]; r2=np.random.default_rng(3); ph=r2.uniform(0,6,6)
    for i in range(n+1):
        q=i/n; a=np.linspace(0,2*np.pi,m,endpoint=False)
        if lezi: k_=1-q; z=.005+.030*np.sin(q*math.pi)*(.5+.5*np.sin(3*a+ph[0]+q*2))+.016*np.sin(q*math.pi)*np.sin(7*a+ph[1]-q*3); z=np.maximum(z,.002+.002*np.sin(5*a)); p=s+(C-s)*(k_+.05*np.sin(q*math.pi)*np.sin(4*a+ph[2]))[:,None]
        else: k_=math.sqrt(max(1-q**2.6,0))*(1-.12*q); z=.007-hloubka*q**.85+.006*np.sin(6*a+ph[0])*q; p=s+(C-s)*k_
        A.append(np.concatenate([p,np.broadcast_to(z,m)[:,None]],1))
    A[-1][:]=A[-1].mean(0); o=sit(A); L=np.empty(len(o.data.loops)*3,F); o.data.attributes['loc'].data.foreach_get('vector',L); L=L.reshape(-1,3); L[:,0]*=1/.12; ob=np.linalg.norm(np.roll(C,-1,0)-C,axis=1).sum(); L[:,1]*=round(ob/.12); uv=o.data.uv_layers.new(name='atlas'); uv.data.foreach_set('uv',L[:,:2].ravel()); o.data.attributes.remove(o.data.attributes['loc']); o.data.materials.append(mat_sit()); bpy.context.view_layer.objects.active=o; smooth(o,80); return o
def tex_sit(res=512,n=8):
    """gumovaná síť s oky: barva s průhledností a normály"""
    y,x=np.mgrid[0:res,0:res].astype(F)/res*n; a=np.abs((x+y)%2-1); b=np.abs((x-y)%2-1); s=.085; h1=np.clip(1-(a/s)**2,0,1)**.5; h2=np.clip(1-(b/s)**2,0,1)**.5; kn=np.clip(1-(np.hypot(a,b)/.19)**2,0,1)**.5; h=np.maximum(np.maximum(h1,h2),kn*1.25); al=(np.maximum(np.maximum(h1,h2),kn)>.02).astype(F); al=cv2.GaussianBlur(al,(0,0),.8)
    P=np.stack([x.ravel(),y.ravel(),0*x.ravel()],1); g=fbm(P,(6,6,6),3,4).reshape(res,res); col=V(.115,.135,.095)[None,None]*(.75+.5*g)[...,None]; nx=cv2.Sobel(h,cv2.CV_32F,1,0)/4; ny=-cv2.Sobel(h,cv2.CV_32F,0,1)/4; N=np.stack([-nx*2,-ny*2,np.ones_like(nx)],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True)
    cv2.imwrite(f'{WK}/sit_col.png',(np.dstack([col[...,::-1],al]).clip(0,1)*255).astype(np.uint8)); cv2.imwrite(f'{WK}/sit_nrm.png',((N*.5+.5)[...,::-1]*255).astype(np.uint8))
def mat_sit():
    m=bpy.data.materials.get('sit')
    if m: return m
    if not os.path.exists(f'{WK}/sit_col.png'): tex_sit()
    m=bpy.data.materials.new('sit'); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{WK}/sit_col.png'); u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='atlas'; nt.links.new(u.outputs[0],t.inputs[0]); nt.links.new(t.outputs[0],b.inputs['Base Color'])
    g=nt.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.5; nt.links.new(t.outputs[1],g.inputs[0]); nt.links.new(g.outputs[0],b.inputs['Alpha']); e=nt.nodes.new('ShaderNodeTexImage'); e.image=bpy.data.images.load(f'{WK}/sit_nrm.png'); e.image.colorspace_settings.name='Non-Color'; nt.links.new(u.outputs[0],e.inputs[0]); q=nt.nodes.new('ShaderNodeNormalMap'); q.uv_map='atlas'; nt.links.new(e.outputs[0],q.inputs['Color']); nt.links.new(q.outputs[0],b.inputs['Normal']); b.inputs['Roughness'].default_value=.62; m.use_backface_culling=False; return m
DRZAK_SM=Vector((-.34,.80,.50)).normalized()
DRZAK_KLOUB=None
def pripoj_drzak(W_):
    global DRZAK_KLOUB
    p,n,t=W_.bod(W_.L-2.02,20); DRZAK_KLOUB=tuple(p+n*.080)
def geo_clun():
    reset(); W_=Valec(); pripoj_drzak(W_); S={}
    k=Sada(); k.uzel('Valce'); geo_valce(k,W_); S['clun_valce']=k.spoj()['Valce']; k=Sada(); k.uzel('Vnitrek'); geo_vnitrek(k,W_); S['clun_vnitrek']=k.spoj()['Vnitrek']; k=Sada(); geo_vybava(k,W_); U=k.spoj(); print({n:tris(o) for n,o in {**S,**U}.items()},'soucet',sum(tris(o) for o in [S['clun_valce'],S['clun_vnitrek'],*U.values()]))
    for n,o in U.items(): xf(o,T(*OFF[n]))
    S['clun_vybava']=join(list(U.values()),'v'); bpy.context.scene['uzly']=list(U)
    for id,o in S.items(): o.name=id; o.data.name=id
    bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/clun_geo.blend')
def nahled_geo():
    """rychlý pohled na geometrii bez textur"""
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/clun_geo.blend'); C={PVC:(.30,.34,.29),PVC2:(.13,.15,.14),GUMA:(.03,.03,.03),LANO:(.5,.45,.35),HLINIK:(.55,.56,.57),DREVO:(.35,.20,.10),LATKA:(.07,.08,.09),PLAST:(.04,.04,.045),PLAST2:(.10,.14,.12),NEREZ:(.6,.6,.6),KAPOTA:(.10,.13,.17),CERVENA:(.6,.05,.03),EVA:(.05,.05,.05)}; U=list(bpy.context.scene['uzly'])
    for id in('clun_valce','clun_vnitrek','clun_vybava'):
        o=bpy.data.objects[id]; pt=getattr_(o,'part'); ks=sorted(set(pt)); o.data.materials.clear(); [o.data.materials.append(simple_mat('n%d'%c,C.get(c,(.5,.1,.5)),.5,.8 if c in(HLINIK,NEREZ) else 0)) for c in ks]; o.data.polygons.foreach_set('material_index',np.searchsorted(ks,pt).astype(np.int32)); smooth(o,32)
        if id=='clun_vybava':
            ob=getattr_(o,'obj')
            for i in range(len(U)-1,0,-1): n=split_faces(o,getattr_(o,'obj')==i,U[i]); xf(n,T(*[-v for v in OFF[U[i]]]))
    s=sitovina(0,True); xf(s,POD_M); bpy.ops.export_scene.gltf(filepath=f'{WK}/clun_geo.glb',export_apply=True)
def pruhy(x,perioda,ostrost=4.): return 1-np.abs(np.mod(x/perioda,1)*2-1)**ostrost
def lano_malba(p,q,barva,nit,krok=.020,h=.0011):
    """točené lano ze tří pramenů, jeden barevný"""
    f=3*(p.loc[:,1]+p.loc[:,0]/krok); s_=np.abs(np.sin(np.pi*f)); vl=noise(np.stack([p.loc[:,0]*900,f*9,0*f],1),1.,8); p.alb[q]=(V(*barva)*(.80+.25*vl)[:,None]*(.45+.55*s_**.6)[:,None])[q]; w=q&(np.floor(f)%3==0); p.alb[w]=(V(*nit)*(.8+.3*vl)[:,None]*(.45+.55*s_**.6)[:,None])[w]; p.rough[q]=.88; p.h[q]+=(h*s_**.7+.0002*vl)[q]
def skrabance(p,q,f=(5,120,120),prah=.72,sila=.5,barva=(.62,.64,.60),osa=None):
    Q=p.P if osa is None else osa; w=q*ss(prah,prah+.07,fbm(Q,f,2,31))*ss(.45,.7,fbm(p.P,3.,3,32))*sila; p.mix(V(*barva),w); p.rough+=(.62-p.rough)*w; return w
def paint_valce(p):
    W_=Valec(); L=W_.L; P,N=p.P,p.N
    p.zaklad({PVC:((.455,.495,.425),.46,0,.06),PVC2:((.205,.225,.215),.50,0,.09),GUMA:((.052,.053,.055),.62,0,.12),LANO:((.62,.58,.47),.9,0,.1),PLAST:((.055,.057,.06),.45,0,.1),PLAST2:((.19,.21,.20),.45,0,.1),NEREZ:((.60,.61,.62),.28,1,.05)},4.)
    q=p.je(PVC); s_=p.loc[:,0]; th=(-360*p.loc[:,1]+180)%360-180; ob=np.radians(th)*.21; Q=np.stack([s_,ob,0*s_],1)
    p.mix(V(.56,.585,.52),q*ss(.2,1.,N[:,2])*.35); p.rough+=q*(.10*ss(.3,.7,fbm(P,2.2,4,17))-.04)+.05*q*(noise(P,700,2)-.5); p.h+=q*.00025*(noise(P,420,5)-.5)
    # lepené švy: přesah pásu, zašpiněná hrana, zvlnění od napětí
    for a in W_.svy:
        d=s_-a; e=d+.0012*(fbm(Q,(1,40,1),2,int(a*50))-.5)*2; w=q*ss(.0205,.0185,np.abs(e)); p.h+=.00085*w; p.mul(1-.055*w); p.rough-=.05*w; p.mix(V(.13,.135,.12),q*np.exp(-((np.abs(e)-.0205)/.0016)**2)*(.35+.35*p.g)); p.mix(V(.52,.50,.38),q*ss(.031,.021,np.abs(e))*ss(.0195,.021,np.abs(e))*ss(.45,.7,fbm(Q,(20,14,1),3,9))*.25)
        v=np.exp(-(np.abs(d)-.02).clip(0)/.045)*ss(.018,.022,np.abs(d)); p.h+=q*v*.0021*(fbm(Q,(5,34,1),2,int(a*37)+3)-.5)
    for t0 in(112,-152): d=(th-t0)/360*1.32; w=q*ss(.0205,.0185,np.abs(d)); p.h+=.0008*w; p.mul(1-.05*w); p.mix(V(.13,.135,.12),q*np.exp(-((np.abs(d)-.0205)/.0016)**2)*.45)
    # příčné vlnky na vnitřní straně ohybu přídě
    b=q*ss(2.2,2.7,s_)*ss(L-2.2,L-2.7,s_)*np.exp(-((th-95)/42)**2); p.h+=b*.0050*(fbm(Q,(17,2.2,1),2,41)-.5)
    # záplaty
    for a,o,x,y,c in((1.02,.085,.060,.040,(.37,.42,.36)),(L-2.75,.155,.045,.045,(.50,.53,.45))): d=np.maximum(np.abs(s_-a)-x+.014,0)**2+np.maximum(np.abs(ob-o)-y+.014,0)**2; d=np.sqrt(d)-.014; w=q*ss(.0008,-.0008,d); p.mix(V(*c),w*.8); p.h+=.0009*w; p.mix(V(.12,.12,.10),q*np.exp(-(d/.0016)**2)*.6); p.rough+=.08*w
    # nápisy
    BI,TM=V(.80,.81,.77),V(.10,.115,.11); im=text('VYDRA 360',TM,220,squeeze=1); c,n,t=W_.bod(L/2,60); u=np.array([1.,0,0]); v=np.cross(n,-u); v=v if v[2]>0 else -v; ot=.93-.5*(fbm(P,90,3,51)>.66); p.decal(im,c,u,v,(.36,.062),q&(P[:,1]>1.1),ot)
    for x,uu in((1.72,1),(L-1.72,-1)): c,n,t=W_.bod(x,-66); u=np.array([0,float(uu),0]); v=np.cross(n,u); v=v if v[2]>0 else -v; p.decal(im,c,u,v,(.62,.105),q&(P[:,0]*uu>.5),ot)
    for x,th0 in((.98,64),(L-2.32,66),(L-.98,64)): c,n,t=W_.bod(x,th0-19); u=t if x>L/2 else t; u=-u if x<L/2 and False else u; v=np.cross(n,u); v=v if v[2]>0 else -v; u=np.cross(v,n); p.decal(text('0,25 bar',TM,120),c,u,v,(.058,.012),q,.8)
    # provoz: odřeniny, vodní linka, prach
    skrabance(p,q,(3.5,130,1),.70,.45,(.62,.65,.58),Q); skrabance(p,q,(90,4,1),.74,.35,(.33,.36,.31),Q); vl=q|p.je(PVC2); z=P[:,2]+.012*(fbm(P,7,3,14)-.5)*2; ven=(np.hypot(P[:,0],np.maximum(P[:,1]-.6,0))>.66)
    w=vl*ven*ss(.045,.0,z)*(.30+.45*fbm(P*V(1,1,.3),24,4,15)); p.mix(V(.235,.235,.155),w*.75); p.rough+=.2*w; p.mix(V(.62,.62,.55),vl*ven*np.exp(-((z-.048)/.007)**2)*.35*ss(.3,.7,p.g))
    lano_malba(p,p.je(LANO),(.66,.61,.49),(.17,.30,.24)); p.h+=p.je(GUMA)*.0004*(p.f-.5)
    p.hrany((PLAST,PLAST2,GUMA),.002,V(.16,.165,.17),.5,0,.5,90); p.spina(V(.20,.185,.14),.55,16,(NEREZ,))
    d=vl*(~ven)*ss(.5,1,N[:,2]*.5+.5)*ss(.42,.75,fbm(P,9,5,61))*.22; p.mix(V(.30,.275,.21),d); p.rough+=.2*d
def paint_vnitrek(p):
    W_=Valec(); P,N=p.P,p.N; x,y,z=P.T
    p.zaklad({PVC2:((.33,.36,.315),.52,0,.07),GUMA:((.052,.053,.055),.65,0,.12),LANO:((.62,.58,.47),.9,0,.1),PLAST:((.058,.06,.063),.48,0,.1),PLAST2:((.19,.21,.20),.45,0,.1),NEREZ:((.60,.61,.62),.28,1,.05),HLINIK:((.74,.75,.755),.42,.92,.05),DREVO:((.42,.255,.13),.26,0,.05),LATKA:((.118,.132,.140),.95,0,.10)},4.)
    # podlahové profily: podélné drážky, kartáčování, škrábance
    h_=p.je(HLINIK); f=h_&(z<.05); pp=.1215; yy=(y+1.375)%pp; d=np.abs((yy-.0045)%(pp-.009)/((pp-.009)/7)%1-.5); w=f*(N[:,2]>.6)*ss(.30,.42,d); p.h-=.0011*w; p.mix(V(.30,.30,.29),w*.42); p.rough+=.14*w; br=fbm(P,(2.5,900,900),2,21); p.alb*=(1+h_*.13*(br-.5))[:,None]; p.rough+=h_*.18*(br-.5); p.h+=h_*.00006*br
    for k_,(fr,pr) in enumerate((((60,7,7),.70),((9,80,9),.70),((25,25,9),.72))): s_=f*ss(pr,pr+.05,fbm(P@np.array([[.9,.3*(k_-1),0],[-.3*(k_-1),.9,0],[0,0,1]],F),fr,2,70+k_)); p.mix(V(.78,.79,.79),s_*.45); p.rough-=.08*s_
    pr_=np.hypot((x+.02)/.34,(y-.30)/.42); sl=f*ss(1.3,.3,pr_)*ss(.35,.7,fbm(P,14,4,24)); p.mix(V(.50,.495,.48),sl*.35); p.rough+=.14*sl; bl=f*ss(.60,.68,fbm(P,5,4,25)); p.mix(V(.45,.42,.36),bl*.22); p.rough+=bl*.22; ka=f*ss(.68,.72,fbm(P,11,3,26)); p.rough-=.22*ka; p.alb*=(1-.10*ka)[:,None]
    # lakované dřevo: kresba podél x, vrstvy překližky na hranách, oprýskaný lak
    d_=p.je(DREVO); zr=y<-1.3; Q=np.stack([x*1.1+.05*fbm(P,2,2,3),np.where(zr,z,y)*1.,np.where(zr,y,z)*.4],1); g1=fbm(Q,(1.6,34,30),4,33); g2=fbm(Q,(5,240,120),2,34); let=np.abs(np.sin(np.where(zr,z,y)*95+g1*9+x*1.4)); c=V(.50,.315,.165)*(1-.0*g1)[:,None]*(.62+.55*g1)[:,None]; c=c*(1-.30*(let**6))[:,None]*(.86+.28*g2)[:,None]; p.alb[d_]=c[d_]; vr=np.where(zr,y+1.42,z-.262); hr=d_&np.where(zr,np.abs(N[:,1])<.5,np.abs(N[:,2])<.5); lp=np.floor((vr+.03)/.0029).astype(int)%2; p.alb[hr]*=np.where(lp==0,.62,1.05)[hr][:,None]; p.h+=d_*.00012*(g2-.5)
    e=p.hrany((DREVO,),.010,V(.55,.43,.30),.75,0,.75,40); o=d_*ss(.69,.72,fbm(P*V(.6,1,1),26,4,36))*.8; p.mix(V(.50,.40,.29),o); p.rough+=(.8-p.rough)*o; p.h-=.0002*o; vo=d_*zr*ss(.10,.02,z)*ss(.3,.6,fbm(P,18,3,37)); p.mix(V(.17,.12,.075),vo*.55)
    # polstr: tkanina, prošití, vyblednutí
    l=p.je(LATKA); tk=(np.sin(x*2*np.pi/.0036)*np.sin((y+z)*2*np.pi/.0036)); p.alb*=(1+l*.16*tk+l*.22*(noise(P,650,4)-.5))[:,None]; p.h+=l*(.00030*tk+.0012*(fbm(P,28,3,42)-.5)); sv=np.abs(np.abs(x)-.137); p.h-=l*.0022*np.exp(-(sv/.004)**2); p.mix(V(.05,.055,.06),l*np.exp(-(sv/.0016)**2)*.8)
    for o_ in(-.0065,.0065): st=l*ss(.0013,.0007,np.abs(sv-abs(o_)))*(np.mod(y/.0065,1)<.62); p.mix(V(.42,.43,.41),st*.75); p.h+=.0004*st
    p.mix(V(.24,.25,.245),l*ss(.55,1.,N[:,2])*ss(.35,.7,fbm(P,7,4,43))*.35); lano_malba(p,p.je(LANO),(.66,.61,.49),(.17,.30,.24),.022)
    # výrobní štítek na zrcadle
    n=(256,460); im=np.ones((*n,4),F); im[...,:3]=V(.72,.73,.72); im8=(im[...,:3]*255).astype(np.uint8).copy(); cv2.rectangle(im8,(8,8),(451,247),(40,45,45),3)
    for t_,yy_,sc in(('VYDRA 360',52,1.35),('KAT. D   4 os.',104,1.),('max. 620 kg',150,1.),('max. 7,5 kW',196,1.),('v.c. 0360-1187',234,.7)): cv2.putText(im8,t_,(24,yy_),cv2.FONT_HERSHEY_DUPLEX,sc,(30,34,34),2,cv2.LINE_AA)
    im[...,:3]=im8/255.; q=p.decal(im,(-.30,-1.40,.215),(-1,0,0),(0,0,1),(.108,.060),d_&(N[:,1]>.7)&zr,.95); p.rough[q]=.35
    p.hrany((PLAST,GUMA,PLAST2),.002,V(.16,.165,.17),.5,0,.5,90); g_=p.alb.copy(); m_=p.metal.copy(); p.spina(V(.17,.155,.115),.75,14,(NEREZ,)); p.alb[f]=(.6*g_+.4*p.alb)[f]; p.metal[f]=(.5*m_+.5*p.metal)[f]; s_=p.je(PVC2)*ss(.4,.75,fbm(P,8,5,61))*ss(.3,1,N[:,2]); p.mix(V(.25,.22,.15),s_*.45)
def paint_vybava(p):
    P,N=p.P,p.N; x,y,z=P.T; mo=(x>3)&(y<1.4)&(x<4.9); so=(x>3)&(x<4.9)&(y>1.4); po=(x>4.9)&(y>1.4); cl=x<2; bx=cl&(y>.2)&(x<.02)&(x>-.45)&(z<.24)
    p.zaklad({PVC2:((.205,.225,.215),.50,0,.09),PLAST:((.060,.062,.065),.46,0,.10),PLAST2:((.17,.185,.18),.45,0,.1),GUMA:((.048,.049,.05),.70,0,.12),NEREZ:((.60,.61,.62),.26,1,.05),HLINIK:((.56,.57,.575),.36,.95,.05),KAPOTA:((.085,.105,.125),.27,0,.05),CERVENA:((.55,.06,.04),.4,0,.05),LANO:((.10,.11,.11),.9,0,.1),EVA:((.070,.072,.074),.88,0,.14)},7.)
    q=p.je(PLAST2)&bx; p.alb[q]=(V(.165,.215,.175)*(.94+.12*p.n)[:,None])[q]; p.rough[q]=.42+.1*p.g[q]; q=p.je(KAPOTA)&bx; p.alb[q]=(V(.105,.14,.115)*(.94+.12*p.n)[:,None])[q]; p.rough[q]=.44+.1*p.g[q]; q=(p.je(KAPOTA,PLAST2)&bx); p.h+=q*.00022*(noise(P,520,7)-.5); q=p.je(KAPOTA)&cl&~bx; p.alb[q]=(V(.075,.08,.085)*(.9+.2*p.n)[:,None])[q]; p.rough[q]=.45
    M=np.array(T(-.225,.47,.036)@R(7,'Z')); p.decal(text('RYBOLOV',V(.60,.62,.55),200),M@np.array([-.105,-.05,.152,1])@np.eye(4)[:,:3],M[:3,0],M[:3,1],(.075,.013),bx&(N[:,2]>.7),.85)
    # kapota motoru: pruhy, nápis, dělicí spára, odřeniny
    K=mo&p.je(KAPOTA); yl=y-OSA[1]; w=K*(z>.43)*(np.abs(N[:,0])>.35); a=z-(.565+.10*yl); p.mix(V(.72,.73,.72),w*ss(.0010,-.0010,np.abs(a+.052)-.007)*.95); p.mix(V(.62,.10,.05),w*ss(.0010,-.0010,np.abs(a+.069)-.0035)*.95)
    for s_ in(-1,1): u=np.array([0,s_*1.,.10*s_]); u/=np.linalg.norm(u); v=np.cross([s_,0,0],u); p.decal(text('VLTAVA',V(.78,.79,.78),220),(4+s_*.115,OSA[1]-.055,.598),u,v,(.17,.034),K&(N[:,0]*s_>.4),.96); p.decal(text('6',V(.72,.14,.07),220),(4+s_*.115,OSA[1]-.055-s_*0+.0,.640),u,v,(.020,.028),K&(N[:,0]*s_>.4),.96)
    p.rough+=K*(.10*ss(.35,.7,fbm(P,9,4,71))); sk=K*ss(.70,.76,fbm(P,(60,14,60),3,72))*.55; p.mix(V(.30,.32,.33),sk*.6); p.rough+=.25*sk; vo=K*ss(-.02,-.12,z); p.mix(V(.20,.20,.15),vo*(.25+.45*fbm(P,26,4,73))); p.rough+=.25*vo; ho=K*(z<.0)*ss(.62,.72,fbm(P,48,4,74)); p.mix(V(.52,.53,.53),ho*.8); p.metal+=(.9-p.metal)*ho*.8
    v_=(x>4.9)&(y<1.4)&p.je(KAPOTA); p.alb[v_]=(V(.42,.43,.435)*(.9+.2*p.n)[:,None])[v_]; p.metal[v_]=.9; p.rough[v_]=.36+.15*p.g[v_]
    # sonar: jemně zrnitý plast, popisky kláves
    p.h+=so*p.je(PLAST)*.00012*(noise(P,1100,8)-.5); S=np.array(T(*OFF['Echolot'])@sonar_M()); B=lambda a,b,c: (S@np.array([a,b,c,1]))[:3]
    p.decal(text('HLUBINA 9',V(.70,.72,.72),180),B(-.082,-.014,.0715),S[:3,0],S[:3,2],(.044,.0062),so,.9)
    for i,t_ in enumerate(('MENU','+','−','GPS','ZAP')): p.decal(text(t_,V(.78,.8,.8),120),B(-.066+.033*i,-.016,-.0715),S[:3,0],S[:3,2],(.012,.0042) if len(t_)>1 else (.004,.004),so&p.je(GUMA),.9)
    # podběrák: závit v pěnové rukojeti
    q=p.je(EVA); p.h+=q*(.0007*pruhy(p.loc[:,0]+p.loc[:,1]*.012,.012,3)+.0003*(noise(P,600,3)-.5)); p.alb*=(1+q*.35*(noise(P,480,6)-.5))[:,None]
    br=fbm(P,(300,14,300),2,81); p.alb*=(1+p.je(HLINIK)*.14*(br-.5))[:,None]; p.rough+=p.je(HLINIK)*.16*(br-.5)
    p.hrany((KAPOTA,),.0025,V(.42,.43,.43),.4,.7,.7,70); p.hrany((PLAST,PLAST2,GUMA),.0018,V(.17,.175,.18),.52,0,.55,110); p.hrany((HLINIK,NEREZ),.002,V(.75,.76,.76),.3,1,.4,90); p.spina(V(.16,.15,.12),.55,22,(NEREZ,))
def uv_valce(o,vyska=.80,dilu=5):
    """válec rozvinutý do čtyř rovných pásů (šev dole), ostatní díly v několika čtvercích pod nimi"""
    me=o.data; pt=getattr_(o,'part'); nl=len(me.loops); L=np.empty(nl*3,F); me.attributes['loc'].data.foreach_get('vector',L); L=L.reshape(-1,3); ls,lt,_,lv,fid=faces(o); W_=Valec(); g=pt==PVC
    kus=np.zeros(len(pt)); np.maximum.at(kus,fid,L[:,2]); ks=np.unique(kus[~g]); pl=np.array([p.area for p in me.polygons]); w=np.ones(len(pt),F); n=np.empty(len(pt)*3,F); me.polygons.foreach_get('normal',n); n=n.reshape(-1,3); w[(~g)&(n[:,2]<-.35)]=.5
    A=np.array([(pl*w*w)[(~g)&(kus==k)].sum() for k in ks]); sk=np.zeros(dilu); kam={}
    for i in np.argsort(-A): j=int(np.argmin(sk)); kam[ks[i]]=j; sk[j]+=A[i]
    skup=np.array([-1 if a else kam[k] for a,k in zip(g,kus)]); uv=me.uv_layers.new(name='atlas'); me.uv_layers.active=uv
    for j in range(dilu):
        sel([o]); me.polygons.foreach_set('select',skup==j); me.update(); bpy.context.tool_settings.mesh_select_mode=(False,False,True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=0,area_weight=.6,correct_aspect=False,scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin_method='FRACTION',margin=.010,rotate=True,rotate_method='ANY',shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
    U=np.empty(nl*2,F); me.uv_layers['atlas'].uv.foreach_get('vector',U); U=U.reshape(-1,2).astype(float); gs=skup[fid]
    for j in range(dilu): q=gs==j; e=(1-vyska)-.004; e=min(e,1/dilu-.004); U[q]=U[q]*e+[j/dilu+.002,vyska+.002]
    s_=np.unique(np.round(L[g[fid],0],5)); br=[0]+[float(s_[np.argmin(np.abs(s_-W_.L*k/4))]) for k in(1,2,3)]+[W_.L]; m=np.zeros(len(pt)); np.add.at(m,fid,L[:,0]); m/=lt; pas=np.clip(np.searchsorted(br,m)-1,0,3)[fid]; q=g[fid]; lm=max(np.diff(br)); vv=(L[:,1]+.5)%1; 
    vf=np.zeros(len(pt)); np.maximum.at(vf,fid,np.where(np.abs(vv)<1e-6,0,vv)); vv=np.where((np.abs(vv)<1e-6)&(vf[fid]>.5),1.,vv); br=np.array(br); cu=np.array([.003,.503,.003,.503]); cv_=np.array([.003,.003,vyska/2+.001,vyska/2+.001]); U[q,0]=(cu[pas]+(L[:,0]-br[pas])/lm*.494)[q]; U[q,1]=(cv_[pas]+vv*(vyska/2-.006))[q]
    me.uv_layers['atlas'].uv.foreach_set('vector',U.astype(F).ravel()); print('pásy',br,'měřítko',lm/.494/2048*1e3,1.32/(vyska/2-.006)/2048*1e3)
def bake_clun(st):
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/clun_geo.blend'); s=bpy.context.scene; s.render.engine='CYCLES'
    for id in('clun_valce','clun_vnitrek','clun_vybava'):
        if st and id not in st: continue
        o=bpy.data.objects[id]; w=np.ones(len(o.data.polygons),F); c=centroid(o); pt=getattr_(o,'part')
        if id=='clun_vnitrek': n=np.empty(len(w)*3,F); o.data.polygons.foreach_get('normal',n); n=n.reshape(-1,3); w[(n[:,2]<-.4)]=.3; w[(pt==HLINIK)&(n[:,2]<.5)]=.5; w[np.isin(pt,(LATKA,LANO))&(n[:,2]>-.4)]=1.25; w[(pt==DREVO)&(n[:,1]<-.5)]=.6
        elif id=='clun_vybava': x,y=c[:,0],c[:,1]; w[(x>3)&(x<4.9)&(y<1.4)&(c[:,2]<.0)]=.5; w[(x>4.9)&(y<1.4)]=.6; w[(x>3)&(x<4.9)&(y>1.4)]=2.; w[(x>4.9)&(y>1.4)]=1.25; w[(x<2)]=1.3
        peci(o,id,2048,.35,20,weights=w,uhel=32,okraj=3,rozvin=uv_valce if id=='clun_valce' else None)
    bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/clun.blend' )
def tex_sonar(w=768,h=432):
    """ukázkový obraz sonaru; hra ho nahradí vlastním"""
    y,x=np.mgrid[0:h,0:w].astype(F); P=np.stack([x.ravel()/w*3,y.ravel()/h*1.7,0*x.ravel()],1); d=h*(.66+.09*np.sin(x/w*5)+.03*np.sin(x/w*17+1)); g=fbm(P,(26,40,1),3,5).reshape(h,w); im=np.zeros((h,w,3),F)+V(.015,.05,.13); im+=V(.05,.16,.30)[None,None]*(ss(.62,.85,g)*(y>20))[...,None]; b=np.exp(-((y-d)/5.)**2)+ss(0,6,y-d)*np.exp(-(y-d).clip(0)/50)*(.55+.6*g); L_=np.array([[.02,.06,.16],[.1,.45,.75],[.85,.80,.15],[.90,.35,.05],[.55,.05,.02]]); b=np.clip(b*1.05,0,1); c=np.stack([np.interp(b,np.linspace(0,1,5),L_[:,k]) for k in range(3)],-1); m=ss(.02,.2,b)[...,None]; im=im*(1-m)+c*m
    for cx,cy,s_ in((210,150,34),(470,205,46),(505,120,22),(620,236,30)): a=np.exp(-((y-cy-((x-cx)/s_)**2*14)/3.2)**2)*np.exp(-((x-cx)/s_)**4); im+=(V(.9,.6,.1)*a[...,None])
    im=(im.clip(0,1)*255).astype(np.uint8)[...,::-1].copy(); [cv2.putText(im,t,p_,cv2.FONT_HERSHEY_DUPLEX,s_,(235,240,240),k,cv2.LINE_AA) for t,p_,s_,k in(('6,4 m',(16,52),1.4,2),('14,2 C',(16,92),.8,1))]; [cv2.putText(im,f'{i*2}',(w-34,int(i*h/5)+16),cv2.FONT_HERSHEY_DUPLEX,.5,(200,210,210),1,cv2.LINE_AA) for i in range(5)]; cv2.imwrite(f'{WK}/displej.png',im)
def displej():
    """rovný obdélník 196 x 110 mm s UV 0..1 přes celou plochu"""
    a,b=.098,.0551; o=sit([[(-a,0,-b),(a,0,-b)],[(-a,0,b),(a,0,b)]],closed=False); o.data.attributes.remove(o.data.attributes['loc']); uv=o.data.uv_layers.new(name='atlas'); C=arr(o); lv=faces(o)[3]; uv.data.foreach_set('uv',np.stack([C[lv,0]/(2*a)+.5,C[lv,2]/(2*b)+.5],1).astype(F).ravel()); n=o.data.polygons[0].normal
    if n.y>0: o.data.flip_normals()
    if not os.path.exists(f'{WK}/displej.png'): tex_sonar()
    m=bpy.data.materials.new('displej'); m.use_nodes=True; nt=m.node_tree; b_=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{WK}/displej.png'); u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='atlas'; nt.links.new(u.outputs[0],t.inputs[0]); b_.inputs['Base Color'].default_value=(.01,.01,.012,1); nt.links.new(t.outputs[0],b_.inputs['Emission Color']); b_.inputs['Emission Strength'].default_value=1.; b_.inputs['Roughness'].default_value=.12; o.data.materials.append(m); o.name='EcholotDisplej'; return o
def export_clun():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/clun.blend'); W_=Valec(); pripoj_drzak(W_); U=list(bpy.context.scene['uzly']); B={}
    for id in('clun_valce','clun_vnitrek','clun_vybava'): o=bpy.data.objects[id]; o.data.materials.clear(); o.data.materials.append(pbr_material(id,f'{WK}/{id}')); B[id]=o
    v=B['clun_vybava']; D={}
    for i in range(len(U)-1,0,-1): D[U[i]]=xf(split_faces(v,getattr_(v,'obj')==i,U[i]),T(*[-q for q in OFF[U[i]]]))
    for o in [*B.values(),*D.values()]: vahy(o); cisti(o)
    s=sitovina(0,True); xf(s,POD_M); D['Podberak']=join([D['Podberak'],s],'Podberak'); C=join(list(B.values()),'Clun')
    umisti(D['Motor'],T(*OSA)); umisti(D['Vrtule'],T(*HRIDEL),D['Motor']); umisti(D['Echolot'],sonar_M()); umisti(D['Podberak'],POD_M@T(0,-.53,.008)); d=displej(); d.matrix_world=sonar_M()@T(0,-.0146,.0015); set_parent(d,D['Echolot'])
    for n in('Motor','Echolot','Podberak'): set_parent(D[n],C)
    e=[prazdny('Oko',T(*OKO_),C),prazdny('Drzak',osy(Vector(DRZAK_KLOUB)+osy((0,0,0),DRZAK_SM).to_3x3()@Vector((0,0,.030))+DRZAK_SM*(-.080+.300),DRZAK_SM),C)]
    vyvez('clun',[C,*D.values(),d,*e]); 
    # maska vnitřku člunu: víko, kterým hra vyřízne hladinu
    bpy.ops.wm.read_factory_settings(use_empty=True); k=len(W_.s); pr=[tuple(W_.C[i]+np.array([0,0,0])) for i in range(k) if W_.C[i,1]>-1.42]; pr=[(pr[0][0],-1.42,.12)]+[(x,y,.12+max(0,z-.09)*.9) for x,y,z in pr]+[(pr[-1][0],-1.42,.12)]; me=bpy.data.meshes.new('Maska'); n=len(pr); me.from_pydata(pr,[],[(i,n-1-i-1,n-1-i) if False else (i,i+1,n-2-i,n-1-i) for i in range(n//2-1)]); o=bpy.data.objects.new('Maska',me); bpy.context.scene.collection.objects.link(o)
    if me.polygons[0].normal.z<0: me.flip_normals()
    export(f'{CIL}/clun_maska.glb',[o]); print('maska',n)
# ================================================================= navijáky a rukojeť
def geo_navijak(mor):
    """smekací naviják; počátek v patce na prutu, osa prutu +Y, tělo visí dolů. mor = těžší mořské provedení"""
    reset(); k=Sada(); P_=k.pridej; g=1.32 if mor else 1.; z0=-.0640*g; yb=-.030*g; B,A,C=(LAK,ZLATO,UHLIK) if not mor else (LAK,STRIBRO,UHLIK); mg=T(0,0,z0)
    k.uzel('Telo')
    # patka: zakřivená deska, ke koncům tenčí
    n=15; A_=[]
    for t in np.linspace(-1,1,n): h=.0052*(1-abs(t)**2.2)+.0012; w=.0078*(1-.35*abs(t)**3); x=np.linspace(-1,1,7); top=-(x*w)**2/(2*.0125)*1.; A_.append(np.concatenate([np.stack([x*w,np.full(7,t*.0305),top],1),np.stack([-x*w*.96,np.full(7,t*.0305),top-h],1)]))
    P_(srovnej(sit(A_,caps=(True,True))),B)
    # noha: prohnutý profil od patky k tělu
    sec=[]; q=np.linspace(0,1,12)
    for t in q: z=-.004+(z0+.012*g+.004)*t; y=yb*.30*math.sin(t*math.pi)*.6+(yb*.55)*t**1.5; sec.append((z,0,y,(.0062-.0016*math.sin(t*math.pi)+.0035*t**4)*(1.15 if mor else 1),(.0150-.0045*math.sin(t*math.pi*.9)+.006*t**4)*(1.1 if mor else 1),2.4))
    P_(elipsy(sec[::-1],22,'z'),B)
    # skříň převodu: zaoblené těleso, boční víka
    sk=[]; 
    for t in np.linspace(-1,1,15): e=max(1-abs(t)**3.2,0)**(1/2.4); sk.append((t*.0135*g,yb-.001*g,z0+.001*g,(.0235*(.55+.45*e))*g,(.0205*(.55+.45*e))*g,2.35))
    P_(elipsy(sk,34,'x'),B); 
    for s in(-1,1): P_(soustruh([(s*.0100*g,.0170*g),(s*.0142*g,.0165*g),(s*.0150*g,.0155*g),(s*.0150*g,.0125*g),(s*.0142*g,.0118*g),(s*.0142*g,.0)],34,'x',(0,yb,z0+.001*g)),C if not mor else B); [P_(xf(soustruh([(s*.0142*g,.0016*g),(s*.0152*g,.0016*g),(s*.0154*g,.0010*g),(s*.0150*g,.0006*g),(s*.0150*g,.0)],10,'x'),T(0,yb+math.cos(a)*.0143*g,z0+.001*g+math.sin(a)*.0143*g)),NEREZ) for a in(.6,2.7,4.7)]
    P_(xf(elipsy([(yb-.0215*g,0,.001*g,.0085*g,.0125*g,2.4),(yb-.0265*g,0,.001*g,.0075*g,.0110*g,2.4),(yb-.0285*g,0,.001*g,.0055*g,.0085*g,2.3)],22,'y'),mg),C); P_(kvadr((0,yb-.022*g,z0-.0155*g),(.006*g,.010*g,.004*g),.001,1),A)
    P_(soustruh([(yb+.013*g,.0165*g),(yb+.0185*g,.0195*g),(yb+.0225*g,.0205*g),(yb+.0230*g,.0195*g),(yb+.0230*g,.0)],34,'y',(0,0,z0)),B); P_(soustruh([(yb+.0185*g,.0198*g),(yb+.0192*g,.0207*g),(yb+.0212*g,.0211*g),(yb+.0218*g,.0205*g)],34,'y',(0,0,z0)),A)
    P_(xf(valec((.0150*g,yb,z0+.001*g),(.0185*g,yb,z0+.001*g),.0062*g,seg=20,zk=.0006),Matrix()),A)      # krytka na straně bez kliky
    # rotor: miska se dvěma rameny
    k.uzel('Rotor'); yr=yb+.0240*g; ry=lambda q: yr+q*g
    P_(soustruh([(ry(0),.0),(ry(0),.0150*g),(ry(.0010),.0195*g),(ry(.004),.0222*g),(ry(.012),.0232*g),(ry(.016),.0232*g),(ry(.0165),.0222*g),(ry(.0162),.0205*g),(ry(.006),.0195*g),(ry(.005),.0)],40,'y',(0,0,z0)),B); P_(soustruh([(ry(.0095),.02315*g),(ry(.0100),.0239*g),(ry(.0118),.0239*g),(ry(.0123),.0232*g)],40,'y',(0,0,z0)),A)
    yh=ry(.0275); rx=.0272*g
    for s in(-1,1):
        sec=[]; 
        for t in np.linspace(0,1,10): y=ry(.003)+(yh+.0035*g-ry(.003))*t; sec.append((y,s*(.0205+.0063*math.sin(min(t*1.5,1)*math.pi/2))*g,0,(.0030-.0008*t)*g,(.0098-.0042*t+.0012*math.sin(t*math.pi))*g,2.6))
        P_(xf(elipsy(sec,18,'y'),mg),B); P_(xf(valec((s*rx*.93,yh,0),(s*(rx+.0035*g),yh,0),.0058*g,seg=20,zk=.0007),mg),A if s>0 else B); P_(xf(valec((s*(rx+.0034*g),yh,0),(s*(rx+.0042*g),yh,0),.0024*g,seg=6),mg),NEREZ)
    # překlapěč: drát a vodicí kladka; osa otáčení prochází konci ramen (místní X)
    k.uzel('Trmen'); w=[]; R_=.0292*g; nak=math.radians(24)
    for a in np.linspace(math.radians(9),math.radians(171),30): f=1+.10*math.sin(a)**2; w.append((math.cos(a)*R_*(1.03 if abs(math.cos(a))>.9 else 1.0),yh+math.sin(a)*R_*f*math.sin(nak),z0-math.sin(a)*R_*f*math.cos(nak)))
    P_(hadice(w,.00125*g if not mor else .0019,8),NEREZ)
    for s in(-1,1): P_(xf(elipsy([(s*(rx+.0036*g),yh,0,.0050*g,.0062*g,2.4),(s*(rx+.0064*g),yh,-.0004*g,.0046*g,.0056*g,2.4)],18,'x'),mg),B); e=np.array(w[0 if s>0 else -1]); P_(valec((s*(rx+.0045*g),yh,z0-.001*g),tuple(e+(np.array(w[2 if s>0 else -3])-e)*.6),.0026*g,.0020*g,12,.0004),B if s>0 else A)
    e=np.array(w[2]); P_(xf(soustruh([(-.0030*g,.0),(-.0030*g,.0034*g),(-.0012*g,.0024*g),(.0012*g,.0024*g),(.0030*g,.0034*g),(.0030*g,.0)],18),osy(e,np.array(w[4])-np.array(w[0]))),A)
    # cívka: tělo, vlasec, přední lem, knoflík brzdy
    k.uzel('Cp'); ys=ry(.0075); L=.0165*g; r0,r1=.0200*g,.0212*g
    P_(soustruh([(ys-.0015*g,.0),(ys-.0015*g,.0196*g),(ys-.0008*g,.0203*g),(ys+.0010*g,.0203*g),(ys+.0018*g,.0195*g),(ys+.0018*g,.0150*g)],44,'y',(0,0,z0)),B)
    P_(soustruh([(ys+.0018*g,.0150*g),(ys+.0018*g,.0188*g),(ys+.0030*g,.0193*g),(ys+L-.0012*g,.0190*g),(ys+L,.0183*g),(ys+L,.0150*g)],44,'y',(0,0,z0)),LINKA)
    P_(soustruh([(ys+L,.0150*g),(ys+L,.0190*g),(ys+L+.0014*g,r1-.0002*g),(ys+L+.0024*g,r1),(ys+L+.0034*g,r1-.0008*g),(ys+L+.0044*g,.0186*g),(ys+L+.0052*g,.0178*g)],44,'y',(0,0,z0)),A); P_(soustruh([(ys+L+.0052*g,.0178*g),(ys+L+.0056*g,.0170*g),(ys+L+.0050*g,.0140*g),(ys+L+.0050*g,.0)],44,'y',(0,0,z0)),B)
    for i in range(6): a=i*math.pi/3; P_(xf(valec((0,ys+L+.0046*g,.0163*g),(0,ys+L+.00545*g,.0163*g),.0016*g,seg=10),mg@R(math.degrees(a),'Y')),PLAST)
    P_(soustruh([(ys+L+.0048*g,.0132*g),(ys+L+.0062*g,.0136*g),(ys+L+.0082*g,.0134*g),(ys+L+.0088*g,.0124*g),(ys+L+.0090*g,.0)],36,'y',(0,0,z0)),A)
    a=np.linspace(0,2*np.pi,48,endpoint=False); pr=lambda r,h: np.stack([np.cos(a)*r*(1+.045*np.cos(8*a)),np.full(48,h),np.sin(a)*r*(1+.045*np.cos(8*a))+z0],1); P_(srovnej(sit([pr(.0104*g,ys+L+.0086*g),pr(.0106*g,ys+L+.0095*g),pr(.0106*g,ys+L+.0140*g),pr(.0099*g,ys+L+.0150*g),pr(.0072*g,ys+L+.0154*g),pr(.0068*g,ys+L+.0148*g),pr(.0002,ys+L+.0148*g)],caps=(True,True))),B)
    # klika na levé straně
    k.uzel('Klika'); xk=-.0150*g; z1=z0+.001*g; H=.052*g; P_(valec((xk+.001,yb,z1),(xk-.0100*g,yb,z1),.0050*g,.0040*g,20,.0005),B); P_(valec((xk-.0080*g,yb,z1),(xk-.0092*g,yb,z1),.0053*g,seg=20,zk=.0004),A)
    sec=[]; 
    for t in np.linspace(0,1,12): sec.append((-t*H,xk-.0110*g-.0065*g*math.sin(t*math.pi/2)**2,0,(.0026-.0006*math.sin(t*math.pi))*g,(.0062-.0026*math.sin(t*math.pi)**.8+.0002*t)*g,2.8))
    o=elipsy(sec[::-1],18,'z'); P_(xf(o,T(0,yb,z1)),B); xe=xk-.0175*g; P_(valec((xe+.0030*g,yb,z1-H),(xe-.0050*g,yb,z1-H),.0058*g,.0050*g,20,.0006),B); P_(valec((xe-.0045*g,yb,z1-H),(xe-.0080*g,yb,z1-H),.0028*g,seg=14),NEREZ)
    if mor: P_(soustruh([(-t,r) for t,r in((.0078*g,.0),(.0078*g,.0060*g),(.0090*g,.0085*g),(.0125*g,.0118*g),(.0180*g,.0138*g),(.0235*g,.0136*g),(.0280*g,.0112*g),(.0300*g,.0060*g),(.0302*g,.0))][::-1],26,'x',(xe,yb,z1-H)),EVA)
    else: P_(soustruh([(-t,r) for t,r in((.0078,.0),(.0078,.0058),(.0088,.0072),(.0120,.0078),(.0165,.0068),(.0215,.0064),(.0265,.0074),(.0295,.0076),(.0308,.0066),(.0310,.0))][::-1],24,'x',(xe,yb,z1-H)),EVA); P_(soustruh([(-.0318,.0),(-.0318,.0050),(-.0308,.0056),(-.0300,.0056)],20,'x',(xe,yb,z1-H)),A)
    U=k.spoj(); id='navijak_mor' if mor else 'navijak'; print(id,{n:tris(o) for n,o in U.items()},sum(tris(o) for o in U.values()))
    of=dict(Telo=(0,0,0),Rotor=(.4,0,0),Trmen=(.8,0,0),Cp=(0,.4,0),Klika=(.4,.4,0)); [xf(o,T(*of[n])) for n,o in U.items()]; bpy.context.scene['uzly']=list(U); bpy.context.scene['of']=[of[n][i] for n in U for i in range(3)]
    bpy.context.scene['piv']=[0,0,0, 0,yr,z0, 0,yh,z0, 0,ys,z0, xk,yb,z1]; bpy.context.scene['knof']=[xe-(.0180*g if mor else .0190),yb,z1-H]
    peci(join(list(U.values()),id),id,1024,.03,24,uhel=36,okraj=3); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{id}.blend')
BARVY_NAV=dict(navijak={LAK:((.050,.053,.058),.30,.55,.05),ZLATO:((.70,.50,.24),.27,1.,.05),UHLIK:((.040,.042,.045),.24,.1,.06),NEREZ:((.68,.69,.70),.20,1.,.04),LINKA:((.30,.42,.20),.55,0,.05),PLAST:((.04,.04,.042),.5,0,.1),EVA:((.060,.060,.062),.86,0,.12),STRIBRO:((.6,.6,.62),.25,1,.05)},
 navijak_mor={LAK:((.165,.18,.20),.33,.85,.05),STRIBRO:((.66,.68,.70),.24,1.,.05),UHLIK:((.045,.047,.05),.28,.2,.06),NEREZ:((.68,.69,.70),.20,1.,.04),LINKA:((.72,.66,.18),.6,0,.05),PLAST:((.03,.05,.09),.4,.3,.1),EVA:((.055,.055,.058),.88,0,.12),ZLATO:((.10,.25,.45),.28,.9,.05)})
def paint_navijak(p):
    p.zaklad(BARVY_NAV[p.id],60.); P,N=p.P,p.N; g=1.32 if p.id=='navijak_mor' else 1.; m=p.je(LAK,ZLATO,STRIBRO,NEREZ)
    # soustružnické stopy na kovu, jemná zrnitost laku, vinutí vlasce
    q=p.je(ZLATO,STRIBRO); t=fbm(np.stack([p.loc[:,0]*3000,p.loc[:,1]*2,0*p.loc[:,0]],1),1.,2,3); p.rough+=q*.14*(t-.5); p.alb*=(1+q*.16*(t-.5))[:,None]; p.h+=p.je(LAK)*.000006*(noise(P,5000,4)-.5)
    q=p.je(UHLIK); u=(P[:,0]*.7+P[:,1])/.0032; v=(P[:,2]+P[:,0]*.2)/.0032; tw=((np.floor(u)+np.floor(v))%2)*(.6+.4*np.sin(u*np.pi)**2)+(1-(np.floor(u)+np.floor(v))%2)*(.35+.25*np.sin(v*np.pi)**2); p.alb[q]*=(.65+.9*tw)[q][:,None]; p.rough[q]+=(.14*(tw-.5))[q]
    q=p.je(LINKA); a=p.loc[:,1]; r_=(P[:,1]); d1=np.abs(np.sin(np.pi*(r_/.00036+a*3))); d2=np.abs(np.sin(np.pi*(r_/.0021-a*5))); d3=np.abs(np.sin(np.pi*(r_/.0021+a*5))); w=np.maximum(d1*.8,np.maximum(ss(.80,1,d2),ss(.80,1,d3))); p.alb*=(1-q*.45*(1-w))[:,None]; p.h+=q*.00010*w
    q=p.je(EVA); p.alb*=(1+q*.45*(noise(P,2600,6)-.5))[:,None]; p.h+=q*.00005*(noise(P,2200,3)-.5)
    # nápisy na bocích
    x=P[:,0]; jm,ve=('VOLAVKA','2500') if g==1 else ('MOŘSKÝ VLK','6000'); c=V(.80,.62,.34) if g==1 else V(.80,.82,.84); yb=-.030*g; z0=-.063*g
    for s in(-1,1): p.decal(text(jm,c,200),(s*.0142*g,yb,z0+.0042*g),(0,s,0),(0,0,1),((.0175 if g==1 else .0195)*g,.0030*g),(np.abs(x)<.03)&(P[:,1]<.1),.95,.3); p.decal(text(ve,c,200),(s*.0142*g,yb,z0-.0050*g),(0,s,0),(0,0,1),(.0100*g,.0036*g),(np.abs(x)<.03)&(P[:,1]<.1),.95,.3)
    p.hrany((LAK,),.0011,V(.46,.46,.47),.34,.9,.50,420); p.hrany((ZLATO,STRIBRO),.0008,V(.86,.80,.68) if g==1 else V(.85,.86,.87),.2,1,.4,420); p.spina(V(.10,.09,.075),.45,160,(NEREZ,LINKA))
def export_navijak(id):
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/{id}.blend'); o=bpy.data.objects[id]; o.data.materials.clear(); o.data.materials.append(pbr_material(id,f'{WK}/{id}')); s=bpy.context.scene; U=list(s['uzly']); of=np.array(s['of']).reshape(-1,3); pv=np.array(s['piv']).reshape(-1,3); D={}
    for i in range(len(U)-1,0,-1): D[U[i]]=xf(split_faces(o,getattr_(o,'obj')==i,U[i]),T(*-of[i]))
    o.name='Navijak'
    for q in [o,*D.values()]: vahy(q); cisti(q)
    piv=dict(zip(('Telo','Rotor','Trmen','Cp','Klika'),pv)); 
    for n,q in D.items(): umisti(q,T(*piv[n]))
    for n in('Rotor','Cp','Klika'): set_parent(D[n],o)
    set_parent(D['Trmen'],D['Rotor']); e=prazdny('Knoflik',T(*s['knof']),D['Klika']); vyvez(id,[o,*D.values(),e])
def geo_rukojet():
    """spodní díl prutu: počátek na ose prutu nad patkou navijáku, patka navijáku přijde do uzlu Navijak"""
    reset(); k=Sada(); k.uzel('Rukojet'); P_=k.pridej; s_=lambda pr,c,m=36: P_(soustruh(pr,m),c)
    s_([(-.3000,.0),(-.3000,.0105),(-.2985,.0128),(-.2950,.0142),(-.2860,.0146),(-.2800,.0142),(-.2795,.0136)],EVA); s_([(-.2795,.0131),(-.2770,.0131),(-.2765,.0128)],ZLATO)
    s_([(-.2765,.0128),(-.2700,.0134),(-.2500,.0139),(-.2200,.0136),(-.1800,.0124),(-.1300,.0116),(-.1000,.0119),(-.0760,.0131),(-.0700,.0134),(-.0690,.0130)],KOREK,40); s_([(-.0690,.0128),(-.0670,.0131),(-.0650,.0128)],ZLATO)
    # sedlo navijáku: tělo s vybráním pro patku, závit a převlečná matice
    rows=[]; m=40; a=np.linspace(0,2*np.pi,m,endpoint=False)
    for y,r in((-.0650,.0124),(-.0640,.0130),(-.0560,.0131),(-.0480,.0129),(-.0400,.0123),(-.0385,.0117),(-.0300,.0115),(0,.0115),(.0300,.0115),(.0330,.0116),(.0345,.0116)):
        fl=np.where(np.abs(((a-3*np.pi/2+np.pi)%(2*np.pi))-np.pi)<.70,1.,0.)*(1. if -.0385<y<.034 else 0.); rr=np.full(m,r); x,z=np.cos(a)*rr,np.sin(a)*rr; z=np.where(fl>0,np.maximum(z,-.0106),z); rows.append(np.stack([x,np.full(m,y),z],1))
    P_(srovnej(sit(rows)),LAK); s_([(-.0420,.0124),(-.0405,.0134),(-.0365,.0136),(-.0330,.0131)],LAK); 
    P_(xf(kvadr((0,-.036,-.0128),(.013,.016,.0040),.0014,2),Matrix()),LAK)
    s_([(.0345,.0116)]+[(.0350+.0013*i+e,r) for i in range(15) for e,r in((0,.0112),(.00065,.0119))]+[(.0550,.0112)],LAK,28)
    a_=np.linspace(0,2*np.pi,60,endpoint=False); pr=lambda y,r,e: np.stack([np.cos(a_)*(r+e*np.cos(15*a_)),np.full(60,y),np.sin(a_)*(r+e*np.cos(15*a_))],1); P_(srovnej(sit([pr(.0300,.0122,0),pr(.0302,.0136,0),pr(.0325,.0139,0),pr(.0335,.0139,.0004),pr(.0445,.0139,.0004),pr(.0452,.0137,0),pr(.0470,.0134,0),pr(.0474,.0122,0)])),LAK); s_([(.0474,.0122),(.0476,.0131),(.0494,.0131),(.0498,.0118)],ZLATO)
    s_([(.0550,.0112),(.0560,.0128),(.0580,.0134),(.0640,.0134),(.1000,.0121),(.1350,.0104),(.1540,.0088),(.1550,.0082)],KOREK,40); s_([(.1550,.0084),(.1558,.0092),(.1578,.0092),(.1590,.0080),(.1605,.0072)],ZLATO)
    # ovin před rukojetí, očko na nástrahu, holý blank
    s_([(.1595,.0066),(.1605,.0071),(.1900,.0068),(.1915,.0062)],LINKA,28); s_([(.1540,.0064),(.2500,.0058)],UHLIK,28)
    P_(hadice([(.0,.1760+math.cos(q)*.0045,-.0075-math.sin(q)*.0048) for q in np.linspace(.2,math.pi-.2,10)],.0007,7),NEREZ)
    U=k.spoj(); o=U['Rukojet']; print('rukojet',tris(o)); peci(o,'rukojet',1024,.02,24,uhel=36,okraj=3); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/rukojet.blend')
def paint_rukojet(p):
    p.zaklad({EVA:((.060,.060,.062),.88,0,.12),ZLATO:((.70,.50,.24),.27,1.,.05),KOREK:((.70,.53,.34),.80,0,.06),LAK:((.045,.047,.05),.33,.1,.06),UHLIK:((.045,.052,.050),.16,.05,.05),LINKA:((.10,.20,.15),.16,0,.05),NEREZ:((.68,.69,.70),.2,1,.04)},40.); P=p.P; y=P[:,1]; a=p.loc[:,1]
    # korek: kotouče 12 mm, tmavé póry, tmel
    q=p.je(KOREK); kot=np.floor((y+.3)/.0125); sp=np.abs((y+.3)/.0125%1-.5); O=P*V(1,.55,1)+(kot*.0371)[:,None]; g1=fbm(O,170,4,12); po=ss(.66,.74,fbm(O,(520,260,520),3,13)); ve=ss(.71,.75,fbm(O,(210,60,210),3,14)); to=(kot*.6180339)%1; p.alb[q]=(V(.735,.565,.365)*(.86+.20*to+.32*(g1-.5))[:,None])[q]; p.mix(V(.40,.255,.14),q*po*.62); p.mix(V(.27,.165,.09),q*ve*.80); p.h-=q*(.00022*po+.00038*ve); p.mix(V(.50,.36,.21),q*ss(.488,.497,sp)*.55); p.rough+=q*.08*po
    ru=q*np.maximum(np.exp(-((y+.20)/.055)**2),.8*np.exp(-((y-.085)/.035)**2))*ss(.25,.7,fbm(P,55,4,15)); p.mix(V(.34,.245,.16),ru*.42); p.rough-=.20*ru     # ohmataný korek
    q=p.je(EVA); p.alb*=(1+q*.5*(noise(P,2400,6)-.5))[:,None]; p.h+=q*.00006*(noise(P,2000,3)-.5)
    # blank: křížové opletení pod lakem, ovin nití s barevným proužkem
    q=p.je(UHLIK); u=y/.0042+a*8; v=y/.0042-a*8; w=np.sin(u*np.pi)**2*np.sin(v*np.pi)**2; p.alb*=(1+q*(w*1.4-.4))[:,None]; p.rough+=q*.05*w
    q=p.je(LINKA); n=np.abs(np.sin(np.pi*y/.00028)); p.alb*=(1-q*.25*(1-n))[:,None]; p.h+=q*.000012*n; p.mix(V(.72,.53,.24),q*((np.abs(y-.1640)<.0008)|(np.abs(y-.1870)<.0008))*.9)
    C=V(.80,.62,.34); p.decal(text('VOLAVKA',C,200),(0,.2210,.0062),(0,1,0),(-1,0,0),(.030,.0042),p.je(UHLIK),.95,.16); p.decal(text('2,70 m  10-40 g',C,200),(0,.2400,.0060),(0,1,0),(-1,0,0),(.018,.0022),p.je(UHLIK),.95,.16)
    p.decal(text('VOLAVKA',C,200),(0,-.004,.0116),(0,1,0),(-1,0,0),(.034,.0052),p.je(LAK),.9,.3)
    t=fbm(np.stack([y*2600,a*2,0*y],1),1.,2,3); q=p.je(ZLATO); p.rough+=q*.14*(t-.5); p.hrany((LAK,),.0010,V(.26,.26,.27),.4,.2,.45,400); p.spina(V(.13,.10,.07),.40,120,(NEREZ,UHLIK,LINKA))
def export_rukojet():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/rukojet.blend'); o=bpy.data.objects['rukojet']; o.data.materials.clear(); o.data.materials.append(pbr_material('rukojet',f'{WK}/rukojet')); vahy(o); cisti(o); o.name='Rukojet'; vyvez('rukojet',[o,prazdny('Konec',T(0,.25,0),o),prazdny('Navijak',T(0,0,-.0106),o)])
# ================================================================= nástrahy, plováky a zátěže
# počátek v očku pro vlasec, vše visí dolů (-Y v Godotu), hřbet nástrah míří na +Z (Godot), tedy -Y pracovní
def kruh(c,R_,r,n=(0,1,0),m=16,seg=6,zav=1.):
    """kroužek; zav > 1 = pružinový kroužek o více závitech"""
    c=np.asarray(c,float); n=np.asarray(n,float); n/=np.linalg.norm(n); a=np.cross(n,[0,0,1.]); a=a/np.linalg.norm(a) if np.linalg.norm(a)>.1 else np.array([1.,0,0]); b=np.cross(n,a); k=int(m*zav); t=np.linspace(0,2*np.pi*zav,k,endpoint=zav>1); P_=c+R_*(np.cos(t)[:,None]*a+np.sin(t)[:,None]*b)+(n*(np.linspace(-.5,.5,k)*r*2.0)[:,None] if zav>1 else 0); return hadice(P_,r,seg,closed=zav<=1)
def hacek(c,L,g,r,smer,seg=6,ocko=True,k=9):
    """háček: ramínko dolů, oblouk, hrot s protihrotem; smer = strana hrotu"""
    c=np.asarray(c,float); d=np.asarray(smer,float); d/=np.linalg.norm(d); z=np.array([0,0,-1.]); R_=g/2; o=[]; P_=[c,c+z*L*.5,c+z*(L-R_)]+[c+z*(L-R_)+d*(R_-R_*math.cos(a))+z*R_*math.sin(a)*1.08 for a in np.linspace(0,math.pi,k)[1:]]+[c+z*(L-R_-L*.20)+d*g*1.0,c+z*(L-R_-L*.34)+d*g*.985]; rr=[r]*(len(P_)-2)+[r*.95,r*.08]; o.append(hadice(P_,rr,seg,up=d)); q=P_[-2]; o.append(hadice([q+z*r*.5,q-d*r*1.9+z*L*.075],[r*.7,r*.08],4,up=d))
    if ocko: o.append(kruh(c-z*(-r*1.6) if False else c+z*(-r*1.4),r*2.0,r*.85,np.cross(d,z),12,5))
    return join(o,'h')
def trojhacek(c,L,g,r,seg=6,rot=0.): return join([hacek(c,L,g,r,(math.cos(a),math.sin(a),0),seg,i==0,7) for i,a in enumerate(np.radians([rot,rot+120,rot+240]))],'t')
def telo(pr,m=20,tail=None):
    """tělo ryby hlavou nahoru: pr = (vzdálenost od nosu, půlšířka, výška hřbetu, výška břicha)"""
    pr=np.array(pr,float); f=[PchipInterpolator(pr[:,0],pr[:,k]) for k in(1,2,3)]; n=26; t=pr[0,0]+(pr[-1,0]-pr[0,0])*(1-np.cos(np.linspace(0,math.pi,n)))/2; a=np.linspace(0,2*np.pi,m,endpoint=False); A=[]
    for q in t: w,u,d=[float(v(q)) for v in f]; c,s_=np.cos(a),np.sin(a); A.append(np.stack([np.sign(c)*np.abs(c)**.9*w,-np.where(s_>0,s_*u,s_*d),np.full(m,-q)],1))
    A[0][:]=A[0].mean(0); return srovnej(sit(A,-t,caps=(False,True)))
def ploutev(pts,th,x=0.): return deska(pts,th,'x',(x,0,0),0)
from scipy.interpolate import PchipInterpolator
def vlakno(a,b,r): a,b=np.asarray(a,float),np.asarray(b,float); return hadice([a,(a+b)/2,b],[r,r*.8,r*.15],3,caps=False)
def geo_nastraha(id):
    reset(); k=Sada(); k.uzel(id); P_=k.pridej; r2=np.random.default_rng(8); ex={}
    if id=='splavek':
        P_(soustruh([(-.112,.0),(-.112,.0005),(-.078,.0006),(-.0775,.0012),(-.074,.0019),(-.062,.0040),(-.048,.0056),(-.034,.0060),(-.020,.0052),(-.008,.0034),(-.002,.0021),(.0,.0016)],20,'z'),LAK); P_(soustruh([(.0,.00125),(.0520,.00115),(.0530,.0017),(.0555,.0019),(.0580,.0015),(.0588,.0)],14,'z'),CERVENA); P_(soustruh([(-.0800,.0010),(-.0790,.0018),(-.0725,.0021),(-.0715,.0016)],12,'z'),GUMA); P_(kruh((0,0,-.1130),.0011,.00028,(0,1,0),12,5),NEREZ); ex['Vlasec']=(0,0,-.113)
    elif id=='splavek_velky':
        P_(soustruh([(-.098,.0),(-.098,.0014),(-.052,.0014),(-.0515,.0030),(-.048,.0062),(-.036,.0118),(-.022,.0148),(-.010,.0150),(.0,.0132),(.010,.0092),(.017,.0050),(.020,.0030)],26,'z'),LAK); P_(soustruh([(.019,.0021),(.066,.0021),(.067,.0034),(.073,.0040),(.078,.0034),(.0798,.0)],16,'z'),CERVENA); P_(soustruh([(-.060,.0019),(-.0590,.0027),(-.0510,.0029),(-.0500,.0022)],14,'z'),GUMA); P_(soustruh([(-.0980,.0),(-.0980,.0021),(-.0930,.0023),(-.0920,.0015)],12,'z'),GUMA); P_(kruh((0,0,-.0998),.0017,.00045,(0,1,0),14,6),NEREZ); ex['Vlasec']=(0,0,-.0998)
    elif id=='olovo':
        P_(kruh((0,0,-.0018),.0018,.00045),NEREZ); P_(soustruh([(-.0038,.0),(-.0040,.0013),(-.0060,.0016),(-.0078,.0013),(-.0080,.0)],12,'z'),ZLATO); P_(kruh((0,0,-.0098),.0018,.00045,(1,0,0)),NEREZ); P_(soustruh([(-.0112,.0),(-.0114,.0019),(-.0145,.0024),(-.0200,.0044),(-.0290,.0076),(-.0370,.0091),(-.0425,.0085),(-.0465,.0058),(-.0485,.0026),(-.0488,.0)],22,'z'),OLOVO)
        P_(kruh((0,0,-.0503),.0017,.00045),NEREZ); v=krivka([(0,0,-.0520),(.0015,.0005,-.065),(-.001,.0,-.080),(0,0,-.0955)],14); P_(hadice(v,.00017,4),LINKA); P_(soustruh([(-.1015,.0),(-.1015,.00085),(-.0962,.00085),(-.0955,.0004)],8,'z'),LINKA); P_(hacek((0,0,-.0965),.019,.0088,.00048,(1,0,0),7,k=12),NEREZ)
    elif id=='trpytka':
        P_(kruh((0,0,-.0020),.0020,.00042,(0,1,0)),NEREZ); P_(valec((0,0,-.0040),(0,0,-.0480),.00042,seg=6),NEREZ); P_(hadice([(.0007*math.cos(a),.0007*math.sin(a),-.0045-.00055*a/2) for a in np.linspace(0,10*math.pi,40)],.00035,4),NEREZ)
        P_(koule((0,0,-.0185),.0017,12,8),ZLATO); P_(soustruh([(-.0205,.0),(-.0206,.0014),(-.0225,.0026),(-.0250,.0031),(-.0268,.0024),(-.0276,.0017),(-.0290,.0025),(-.0318,.0032),(-.0345,.0025),(-.0355,.0014),(-.0357,.0)],18,'z'),ZLATO); P_(koule((0,0,-.0377),.0021,12,8),CERVENA); P_(soustruh([(-.0398,.0),(-.0400,.0013),(-.0440,.0016),(-.0450,.0)],12,'z'),ZLATO); P_(kruh((0,0,-.0492),.0017,.00042,(1,0,0)),NEREZ); P_(trojhacek((0,0,-.0520),.0165,.0082,.00050,6,30),NEREZ)
        for i in range(26): a=r2.uniform(0,2*math.pi); u=r2.uniform(.4,1); P_(vlakno((math.cos(a)*.0007,math.sin(a)*.0007,-.0525),(math.cos(a)*.0052*u,math.sin(a)*.0052*u,-.0525-r2.uniform(.013,.020)),.00022),PERO)
        k.uzel('List'); A=[]; q=np.linspace(0,1,15); 
        for t in q: w=.0078*math.sin(math.pi*t**.80)**.62 if 0<t<1 else .0; w=max(w,.0009 if t==0 else .0); x=np.linspace(-1,1,11); dp=.0030*math.sin(math.pi*min(t*1.05,1))**.7; A.append(np.stack([x*w,.0012+dp*(1-x**2)*1.0+t*.0085,np.full(11,-.0150-.0275*t)],1))
        o=sit(A,closed=False); sel([o]); m=o.modifiers.new('t','SOLIDIFY'); m.thickness=.0005; m.offset=0; bpy.ops.object.modifier_apply(modifier='t'); srovnej(o); P_(o,ZLATO); P_(hadice([(-.0010,.0012,-.0155),(-.0011,.0,-.0140),(0,-.0012,-.0135),(.0011,.0,-.0140),(.0010,.0012,-.0155)],.00035,5),NEREZ)
    elif id=='plandavka':
        A=[]; n=24
        for t in np.linspace(0,1,n): w=.0135*(math.sin(math.pi*t**1.45)**.55 if 0<t<1 else 0); w=max(w,.0022 if t<.5 else .0030); w=max(w,.0045*(1-t*4)) if t<.2 else w; x=np.linspace(-1,1,13); y=.0055*math.sin((t-.12)*math.pi*1.55)*(1-.2*t)-.0032*(1-x**2)*math.sin(math.pi*t)**.8; A.append(np.stack([x*w,y,np.full(13,-.0045-.0680*t)],1))
        o=sit(A,closed=False); sel([o]); m=o.modifiers.new('t','SOLIDIFY'); m.thickness=.0011; m.offset=0; bpy.ops.object.modifier_apply(modifier='t'); srovnej(o); P_(o,STRIBRO); y0,y1=A[0][6][1],A[-1][6][1]
        P_(kruh((0,y0+.0002,-.0032),.0032,.00048,(1,0,0),14,5,1.9),NEREZ); P_(kruh((0,y1,-.0752),.0036,.00050,(1,0,0),14,5,1.9),NEREZ); P_(trojhacek((0,y1,-.0790),.0200,.0100,.00062,6,90),NEREZ)
    elif id in('wobler','rybicka'):
        if id=='wobler':
            P_(telo([(.0045,.0,.0,.0),(.0060,.0026,.0030,.0030),(.0120,.0052,.0063,.0062),(.0250,.0070,.0092,.0086),(.0400,.0072,.0096,.0088),(.0600,.0056,.0074,.0068),(.0780,.0034,.0046,.0044),(.0880,.0020,.0030,.0030),(.0900,.0011,.0018,.0018)],20),LAK); P_(kruh((0,0,-.0022),.0019,.00042,(1,0,0),14,5),NEREZ)
            for s_ in(-1,1): P_(koule((s_*.00505,-.0022,-.0145),.0021,12,6,(.55,1,1)),OKO)
            for z,y in((-.036,.0088),(-.086,.0)):
                e=(0,y+.0010,z) if y else (0,0,-.0912); n_=(1,0,0); P_(kruh(e,.0014,.00040,n_,10,5),NEREZ); q=(0,e[1]+.0022,e[2]-.0030) if y else (0,0,-.0945); P_(kruh(q,.0024,.00036,(0,1,0) if not y else (0,.8,.6),10,5,1.9),NEREZ); P_(xf(trojhacek((0,0,0),.0145,.0076,.00046,5,90 if y else 30),T(q[0],q[1]+(.0022 if y else 0),q[2]-.0024)@R(32 if y else 0,'X')),NEREZ)
            lp=[(-.0030,0),(.0030,0),(.0050,-.007),(.0055,-.012),(.0042,-.0165),(0,-.0182),(-.0042,-.0165),(-.0055,-.012),(-.0050,-.007)]; o=deska(lp,.0011,'z',(0,0,0),.0003,1); xf(o,T(0,.0022,-.0095)@R(180,'Z')@R(-26,'X')); P_(o,SKLO)
        else:
            P_(telo([(.0000,.0,.0,.0),(.0012,.0014,.0014,.0012),(.0090,.0040,.0050,.0048),(.0220,.0052,.0074,.0082),(.0340,.0046,.0068,.0080),(.0480,.0028,.0045,.0046),(.0570,.0014,.0028,.0026),(.0620,.0008,.0026,.0024)],22),MASO)
            for s_ in(-1,1): P_(koule((s_*.00300,-.0012,-.0068),.0019,14,8,(.42,1,1)),OKO); P_(xf(ploutev([(-.0004,0),(.0018,-.0022),(.0030,-.0050),(.0026,-.0078),(.0010,-.0080),(-.0008,-.0055)],.00022),T(s_*.0044,.0022,-.0150)@R(s_*-24,'Y')),PERO)
            P_(ploutev([(.0024,-.0600),(.0050,-.0640),(.0074,-.0690),(.0086,-.0735),(.0066,-.0722),(.0036,-.0692),(.0006,-.0675),(-.0030,-.0690),(-.0062,-.0720),(-.0084,-.0732),(-.0072,-.0688),(-.0050,-.0638),(-.0026,-.0600)],.00030),PERO); P_(ploutev([(-.0066,-.0235),(-.0108,-.0268),(-.0120,-.0292),(-.0108,-.0310),(-.0085,-.0338),(-.0062,-.0345)],.00028),PERO); P_(ploutev([(.0066,-.0375),(.0096,-.0412),(.0098,-.0432),(.0072,-.0452),(.0044,-.0468)],.00028),PERO); P_(ploutev([(.0074,-.0225),(.0100,-.0255),(.0106,-.0280),(.0088,-.0286),(.0074,-.0275)],.00028),PERO)
            P_(xf(hacek((0,0,0),.0210,.0100,.00055,(0,-1,0),7,k=11),T(0,-.0016,.0012)@R(-10,'X')),NEREZ); ex['posun']=1
    elif id=='guma':
        P_(kruh((0,0,-.0019),.0018,.00048,(1,0,0),14,6),NEREZ); P_(koule((0,.0004,-.0092),.0062,18,12,(.80,1.0,1.22)),OLOVO); [P_(koule((s_*.0044,-.0002,-.0078),.0018,12,8,(.5,1,1)),OKO) for s_ in(-1,1)]; P_(soustruh([(-.0165,.0022),(-.0150,.0040),(-.0130,.0046)],16,'z'),OLOVO)
        P_(telo([(.0112,.0,.0,.0),(.0114,.0043,.0050,.0052),(.0150,.0050,.0062,.0066),(.0220,.0056,.0066,.0080),(.0360,.0048,.0064,.0078),(.0520,.0032,.0044,.0050),(.0640,.0019,.0027,.0028),(.0720,.0014,.0020,.0020)],20),MASO)
        A=[]; 
        for t in np.linspace(0,1,9): w=.0020+.0072*math.sin(math.pi*min(t*.62+.02,1))**1.3 if t<1 else .0040; A.append((-(.0700+.0135*t),0,.0 +.0050*t**2,.0009+.0016*t*(1-t)*2+(.0008 if t>.6 else 0),w,2.2))
        P_(elipsy(A[::-1],18,'z'),MASO); h=xf(hacek((0,0,0),.0430,.0128,.00062,(0,-1,0),7,False,12),T(0,.0008,-.0060)); P_(h,NEREZ)
    elif id=='muska':
        P_(hacek((0,0,-.0009),.0112,.0052,.00026,(0,1,0),6,True,11),NEREZ); P_(soustruh([(-.0082,.0),(-.0082,.00045),(-.0070,.0009),(-.0050,.0012),(-.0034,.0011),(-.0030,.0)],12,'z'),PERO); P_(soustruh([(-.0021,.0),(-.0021,.0006),(-.0016,.0008),(-.0011,.0005),(-.0011,.0)],10,'z'),LAK)
        for i in range(84): a=r2.uniform(0,2*math.pi); l=r2.uniform(.0048,.0070); z=-.0022-.0016*r2.random(); P_(vlakno((math.cos(a)*.0004,math.sin(a)*.0004,z),(math.cos(a)*l,math.sin(a)*l,z+r2.uniform(-.0011,.0009)),.00008),PERO)
        for i in range(9): P_(vlakno((r2.uniform(-.0002,.0002),-.0003,-.0080),(r2.uniform(-.0022,.0022),-.0010+r2.uniform(-.0008,.0008),-.0168-r2.uniform(0,.002)),.00009),PERO)
        for s_ in(-1,1):
            for i in range(11): P_(vlakno((s_*.0002,-.0004,-.0022),(s_*(.0016+.0024*i/10),-.0082+.0012*abs(i-5)/5,-.0022+r2.uniform(-.0005,.0005)),.00013),KOREK)
    elif id=='pilker':
        sec=[]; 
        for t in np.linspace(0,1,14): e=math.sin(math.pi*(t*.92+.04))**.55; sec.append((-.0060-.1200*t,0,.0030*math.sin((t-.5)*math.pi*1.3),.0100*e*(1.05-.25*abs(t-.55)),.0062*e,1.35))
        o=elipsy(sec[::-1],16,'z'); P_(o,STRIBRO); y0=sec[0][2]; y1=sec[-1][2]
        for z,y,d in((-.0052,y0,1),(-.1268,y1,-1)): P_(kruh((0,y,z),.0024,.0007,(1,0,0),14,6),NEREZ)
        P_(kruh((0,y0,-.0002-.0005),.0042,.00065,(0,1,0),14,5,1.9),NEREZ); P_(kruh((0,y1,-.1325),.0048,.00070,(0,1,0),14,5,1.9),NEREZ); P_(trojhacek((0,y1,-.1385),.0290,.0150,.00090,6,30),NEREZ); [P_(koule((s_*.0,-.0,0),.0001,4,3),OKO) if False else None for s_ in(-1,1)]
        for s_ in(-1,1): P_(koule((s_*.0046,y0*.72+.0002,-.0185),.0030,16,8,(.45,1,1)),OKO)
    elif id=='zizala':
        P_(hacek((0,0,-.0012),.0170,.0088,.00046,(1,0,0),7,True,11),NEREZ); g=.0044; c=[(-.0128,.0040,-.0010),(-.0088,.0020,-.0068),(-.0030,-.0014,-.0052),(.0006,.0,-.0088),(.0002,.0,-.0130),(.0018,.0002,-.0170),(.0050,.0,-.0184),(.0082,.0,-.0160),(.0110,.0016,-.0200),(.0085,.0040,-.0265),(.0128,.0030,-.0330),(.0104,.0,-.0405),(.0130,-.0022,-.0455)]; pt=krivka(c,64); t=np.linspace(0,1,64); rr=.00205*(np.minimum(1,(t/.10))**.55*np.minimum(1,((1-t)/.16))**.6*.95+.05)*(1+.13*np.exp(-((t-.30)/.045)**4)); rr[0]=rr[-1]=.0002; P_(hadice(pt,rr,12),MASO)
    U=k.spoj(); L=list(U); ob=[]; 
    for i,n in enumerate(L): ob.append(xf(U[n],T(.1*i,0,0)))
    o=join(ob,id); print(id,'tris',tris(o)); w=np.ones(len(o.data.polygons),F); w[np.isin(getattr_(o,'part'),(OKO,))]=1.5; peci(o,id,512,.006 if id!='pilker' else .012,24,uhel=40,okraj=2,weights=w); s=bpy.context.scene; s['uzly']=L; s['prazdne']=json.dumps(ex); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{id}.blend')
def paint_nastraha(p):
    id=p.id; P,N=p.P,p.N; x,y,z=P.T; X=np.where(x>.05,x-.1,x)
    p.zaklad({LAK:((.10,.16,.12),.22,0,.04),CERVENA:((.90,.26,.04),.34,0,.04),GUMA:((.05,.05,.05),.6,0,.05),NEREZ:((.36,.355,.35),.26,1.,.05),ZLATO:((.76,.57,.28),.24,1.,.05),STRIBRO:((.80,.80,.80),.16,1.,.03),OLOVO:((.33,.335,.345),.50,.75,.08),LINKA:((.55,.60,.60),.3,0,.02),PERO:((.42,.30,.20),.85,0,.25),KOREK:((.80,.78,.72),.85,0,.1),MASO:((.52,.30,.26),.35,0,.08),OKO:((.85,.68,.20),.10,0,.0),SKLO:((.8,.85,.88),.05,0,0)},300.)
    ok=p.je(OKO)
    def oci(cy,cz,r,duha):
        d=np.hypot(y-cy,z-cz); p.alb[ok]=(V(*duha)[None]*(.75+.5*noise(P,2500,2))[:,None])[ok]; p.mix(V(.012,.012,.014),ok*ss(r*.56,r*.50,d)); p.mix(V(.03,.03,.03),ok*ss(r*.88,r*.98,d)); p.rough[ok]=.07
    if id=='splavek':
        L=p.je(LAK); p.alb[L]=V(.055,.085,.065); p.mix(V(.80,.62,.30),L*(z<-.0785)); p.mix(V(.85,.83,.76),L*(z>-.0195)*(z<-.0125)); p.mix(V(.75,.14,.06),L*((np.abs(z+.0225)<.0009)|(np.abs(z+.0095)<.0009))); p.mix(V(.03,.03,.03),L*(z>-.0060)); C=p.je(CERVENA); p.alb[C]=V(1.,.30,.03); p.mix(V(.03,.03,.03),C*(np.abs(z-.0400)<.0022)); p.mix(V(.98,.86,.08),C*(z>.0125)*(z<.0265)); p.mix(V(.03,.03,.03),C*(z<.0030)); p.decal(text('2 g',V(.85,.83,.76),200),(0,-.0055,-.034),(1,0,0),(0,0,1),(.0050,.0030),L,.95)
    if id=='splavek_velky':
        L=p.je(LAK); p.alb[L]=(V(.62,.44,.26)*(.8+.4*fbm(P,(900,900,90),3,2))[:,None])[L]; p.mix(V(.92,.26,.05),L*ss(-.0030,-.0024,z)); p.mix(V(.04,.05,.045),L*ss(-.0205,-.0211,z)); p.mix(V(.88,.86,.80),L*(z>-.0062)*(z<-.0030)); p.mix(V(.70,.55,.35),L*(z<-.0525)); C=p.je(CERVENA); p.alb[C]=V(1.,.32,.03); p.mix(V(.03,.03,.03),C*(z>.040)*(z<.046)); p.decal(text('12 g',V(.85,.83,.76),200),(0,-.0140,-.0280),(1,0,0),(0,0,1),(.0100,.0050),L,.95)
    if id in('splavek','splavek_velky'): sk=p.je(LAK)*ss(.72,.76,fbm(P,(700,700,180),2,9))*.4; p.mix(V(.6,.58,.52),sk); p.rough+=.2*sk
    if id=='olovo': q=p.je(OLOVO); p.rough[q]+=.12*(p.g[q]-.5); p.h+=q*.00006*(fbm(P,420,3,4)-.5); w=q*ss(.60,.70,fbm(P,260,3,5)); p.mix(V(.56,.565,.57),w*.6); p.mix(V(.17,.17,.175),q*ss(.45,.25,p.g)*.5); p.h-=q*.00012*np.exp(-(X/.00015)**2)
    if id=='trpytka':
        q=(x>.05)&p.je(ZLATO); p.alb[q]=V(.90,.89,.86); p.rough[q]=.12; p.metal[q]=1; t=(-z-.0150)/.0275; p.h+=q*.00008*np.cos(np.hypot(X*1.1,(t-.5)*.0275)*2*np.pi/.0016)*(np.abs(X)<.0075); 
        for cz,cx in((-.0245,-.0030),(-.0290,.0030),(-.0335,-.0025),(-.0250,.0028),(-.0375,.0010)): d=np.hypot(X-cx,z-cz); p.mix(V(.80,.09,.05),q*(N[:,1]>0)*ss(.00125,.00115,d)*.95); w=q*(N[:,1]>0)*(d<.00115); p.metal[w>0]=0; p.rough[w>0]=.2
        f=p.je(PERO); p.alb[f]=(np.where((p.kus>.45)[:,None],V(.72,.10,.06),V(.78,.72,.60)))[f]; C=p.je(CERVENA); p.alb[C]=V(.72,.05,.04); p.rough[C]=.08
    if id=='plandavka':
        q=p.je(STRIBRO); f=q&(N[:,1]<0); g=np.array([1.,0]); rgx=np.random.default_rng(3); hx=rgx.uniform(-.013,.013,170); hz=rgx.uniform(-.073,-.004,170); d=np.full(len(P),1.,F)
        for a,b in zip(hx,hz): d=np.minimum(d,np.hypot(X-a,z-b))
        p.h-=q*.00022*np.clip(1-(d/.0019)**2,0,1); lin_=X*1.0+(z+.040)*.34; w=f*ss(.0002,-.0002,np.abs(lin_)-.0034); p.mix(V(.72,.055,.04),w); p.metal*=1-w; p.rough+=(.18-p.rough)*w; b=q&(N[:,1]>=0); p.alb[b]=V(.78,.47,.29); od=q*ss(.70,.76,fbm(P,(260,260,900),3,8))*w; p.mix(V(.72,.71,.69),od); p.metal+=od*(1-p.metal)
    if id=='wobler':
        L=p.je(LAK); u=-y/.0094; zz=-z; bk=ss(.15,.75,u); bel=ss(-.30,-.80,u); p.alb[L]=V(.62,.60,.30); p.mix(V(.78,.76,.66),L*bel*.9); p.mix(V(.12,.20,.09),L*bk); st=ss(.25,.7,np.sin(zz*2*np.pi/.0112+.8+.6*np.sin(u*3)))*ss(-.75,-.15,u)*(zz>.022)*(zz<.082); p.mix(V(.06,.10,.055),L*st*.88); p.mix(V(.85,.22,.05),L*ss(-.45,-.9,u)*(zz>.018)*(zz<.05)*.85); sup=np.stack([zz*1.,y+.00065*(np.floor(zz/.0013)%2),0*z],1); sc=np.hypot((zz/.0013%1-.5),(sup[:,1]/.0013%1-.5)); p.h-=L*(zz>.02)*.00005*ss(.35,.55,sc); p.alb*=(1-L*(zz>.02)*.16*ss(.35,.55,sc))[:,None]; p.metal+=L*.45*(1-st*.8)*(1-bk*.6); p.rough[L]=.14; gi=np.abs(np.hypot(y-.0004,zz-.0105)-.0088); p.mix(V(.05,.06,.04),L*(zz>.0150)*(zz<.0205)*ss(.0006,.0003,gi)*.8); oci(-.0022,-.0145,.0021,(.92,.72,.16))
    if id=='rybicka':
        L=p.je(MASO); u=-y/.0072; zz=-z; p.alb[L]=V(.74,.75,.74); p.mix(V(.20,.25,.22),L*ss(.15,.72,u)); p.mix(V(.42,.50,.46),L*np.exp(-((u-.22)/.16)**2)*.6); p.mix(V(.90,.89,.86),L*ss(-.2,-.8,u)*.7); s_=.00115; a=np.hypot(zz/s_%1-.5,(y+s_*.5*(np.floor(zz/s_)%2))/s_%1-.5); q=L*(zz>.0125)*(zz<.060); p.h-=q*.00004*ss(.34,.52,a); p.alb*=(1-q*.22*ss(.34,.52,a))[:,None]; p.metal+=L*.55*ss(.5,.0,u); p.rough[L]=.20; gi=np.abs(np.hypot(y+.0005,zz-.0060)-.0062); p.mix(V(.42,.42,.41),L*(zz>.0088)*ss(.0004,.0001,gi)*.6); p.mix(V(.70,.42,.38),L*(zz>.0088)*(zz<.0125)*ss(.0010,.0002,gi)*.35); p.mix(V(.16,.18,.16),L*np.exp(-(np.hypot(y+.0002,zz-.0008)/.0012)**2)*.6); f=p.je(PERO); p.alb[f]=(V(.46,.45,.41)*(.70+.45*np.abs(np.sin((z*.5+y)*5200)))[:,None])[f]; p.mix(V(.62,.36,.26),f*(y>.004)*(zz<.05)*.45); p.rough[f]=.35; oci(-.0012,-.0068,.0019,(.80,.62,.30))
    if id=='guma':
        L=p.je(MASO); u=-y/.0068; zz=-z; p.alb[L]=V(.80,.80,.74); p.mix(V(.14,.30,.15),L*ss(-.05,.40,u)); fl=ss(.76,.80,noise(P,1500,4)); p.mix(V(.92,.88,.60),L*fl*.8); p.metal+=L*fl*.6; p.mix(V(.88,.30,.12),L*(zz>.0775)*.85); p.rough[L]=.24+.10*p.g[L]; p.h-=L*.00016*ss(.75,.95,np.sin(zz*2*np.pi/.0030))*(zz>.020)*(zz<.066)*.55; p.mix(V(.62,.66,.60),L*ss(.0016,.0004,np.abs(y+.0002))*(zz>.016)*(zz<.07)*.5); p.mix(V(.55,.50,.62),L*ss(.0,-.6,u)*.18); O=p.je(OLOVO); p.alb[O]=V(.80,.80,.74); p.metal[O]=0; p.rough[O]=.25; p.mix(V(.14,.30,.15),O*ss(.0,.35,-y/.0050)); oci(-.0002,-.0078,.0018,(.90,.78,.18))
    if id=='muska': f=p.je(PERO); p.alb[f]=(np.where((p.kus>.5)[:,None],V(.42,.26,.13),V(.30,.19,.11))*(.7+.6*noise(P,6000,3))[:,None])[f]; b=f&(np.hypot(X,y)<.0013)&(z<-.0030); p.alb[b]=(V(.45,.42,.22)*(.6+.8*noise(P,9000,4))[:,None])[b]; p.mix(V(.70,.58,.30),b*(np.sin(z*2*np.pi/.0011+np.arctan2(y,X))>.75)); p.h+=b*.00010*noise(P,7000,5); p.alb[p.je(LAK)]=V(.05,.035,.03)
    if id=='pilker':
        q=p.je(STRIBRO); h_=fbm(np.stack([X+z*.35,z*.4+X,0*z],1),(900,240,1),2,6); u=-(y-.0030*np.sin((-(z+.006)/.12-.5)*np.pi*1.3))/.0062; p.alb[q]=V(.84,.85,.86); p.mix(V(.10,.26,.52),q*ss(.10,.55,u)*.92); p.mix(np.stack([.75+.25*np.sin(h_*16),.80+.18*np.sin(h_*16+2),.82+.18*np.sin(h_*16+4)],1).astype(F),q*ss(.5,-.1,u)*.55); s_=.0036; a=np.hypot(z/s_%1-.5,(X*1.3+y+s_*.5*(np.floor(z/s_)%2))/s_%1-.5); p.h-=q*.00010*ss(.36,.52,a); p.alb*=(1-q*.20*ss(.36,.52,a))[:,None]; p.rough[q]=.15+.10*h_[q]; od=q*ss(.72,.77,fbm(P,(120,120,60),4,9)); p.mix(V(.36,.365,.37),od*.8); p.rough+=.25*od; d=np.hypot(y,z+.0185); oci(float(np.mean(y[ok])),-.0185,.0030,(.90,.86,.25))
    if id=='zizala':
        L=p.je(MASO); u=p.loc[:,0]/.0885; a=p.loc[:,1]; rg_=np.abs(np.sin(np.pi*p.loc[:,0]/.00062)); p.alb[L]=(V(.50,.255,.225)*(.86+.28*p.n)[:,None])[L]; p.mix(V(.35,.14,.15),L*ss(.35,.05,u)*.7); p.mix(V(.62,.42,.36),L*ss(.55,1.,u)*.5); sd=np.exp(-((u-.30)/.05)**4); p.mix(V(.66,.40,.33),L*sd*.85); p.h-=L*(1-.7*sd)*.00007*(1-rg_)**2; p.alb*=(1-L*.20*(1-rg_)*(1-.6*sd))[:,None]; p.mix(V(.30,.08,.09),L*np.exp(-(np.abs((a%1)-.25)/.035)**2)*.45); p.rough[L]=.20+.08*p.g[L]
    g=p.je(NEREZ)*ss(.55,.75,p.g)*.25; p.mix(V(.25,.17,.10),g)
def export_nastraha(id):
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/{id}.blend'); o=bpy.data.objects[id]; ma=pbr_material(id,f'{WK}/{id}'); o.data.materials.clear(); o.data.materials.append(ma); s=bpy.context.scene; L=list(s['uzly']); ex=json.loads(s['prazdne']); D=[]
    if id=='wobler': o.data.materials.append(glass_material((.80,.88,.92),.30)); o.data.polygons.foreach_set('material_index',(getattr_(o,'part')==SKLO).astype(np.int32))
    if len(L)>1: n=xf(split_faces(o,getattr_(o,'obj')==1,L[1]),T(-.1,0,0)); D.append(n)
    if id=='trpytka': bpy.data.materials[id].use_backface_culling=True
    o.name=id.capitalize()
    for q in [o,*D]: vahy(q); cisti(q)
    for n in D: umisti(n,T(0,0,-.0150)); set_parent(n,o)
    vyvez(id,[o,*D]+[prazdny(n,T(*c),o) for n,c in ex.items() if n!='posun'],90)
NASTRAHY=['splavek','splavek_velky','olovo','trpytka','plandavka','wobler','guma','muska','pilker','zizala','rybicka']
# ================================================================= ruce (předloha "First Person arms", DJMaesen, CC-BY 4.0)
RUCE_ZDROJ=WK+'/ruce/e3c42c05b22944e5839deb8e003f0987.glb'
PRSTY=('point','middle','ring','pink')
def rot_(o,u,a):
    """otočení o úhel a kolem osy u jdoucí bodem o"""
    u=np.asarray(u,float); u=u/np.linalg.norm(u); K=np.array([[0,-u[2],u[1]],[u[2],0,-u[0]],[-u[1],u[0],0]]); R_=np.eye(3)+math.sin(a)*K+(1-math.cos(a))*K@K; M=np.eye(4); M[:3,:3]=R_; M[:3,3]=np.asarray(o)-R_@np.asarray(o); return M
def ap(M,p): return np.asarray(p)@M[:3,:3].T+M[:3,3]
jed=lambda v: v/np.linalg.norm(v)
class Ruka:
    """jedna ruka s vlastní kinematikou: klouby v klidové poloze, ohyb prstů kolem os odvozených z dlaně; metry"""
    def __init__(s,strana):
        s.o=bpy.data.objects['Object_6']; a=[q for q in bpy.data.objects if q.type=='ARMATURE'][0]; s.S=strana; s.J={}
        for b in a.data.bones:
            if b.name.startswith(strana+'_'): s.J[b.name.split('_')[1]]=np.array(a.matrix_world@b.head_local)*.01
        me=s.o.data; s.v=arr(s.o).astype(float)@np.array(s.o.matrix_world)[:3,:3].T*.01+np.array(s.o.matrix_world)[:3,3]*.01; g={v.index:v.name.split('_')[1] if v.name.startswith(strana+'_') else None for v in s.o.vertex_groups}; K=list(s.J); s.K=K; s.w=np.zeros((len(s.v),len(K)))
        for i,v in enumerate(me.vertices):
            for q in v.groups:
                n=g.get(q.group)
                if n: s.w[i,K.index(n)]+=q.weight
        s.moje=s.w.sum(1)>.5; s.w/=np.maximum(s.w.sum(1,keepdims=True),1e-6); J=s.J
        for f in ('thumb',)+PRSTY:      # konec prstu z nejvzdálenějšího vrcholu posledního článku
            d=jed(J[f+'3']-J[f+'2']); q=(s.w[:,K.index(f+'3')]>.6)|(s.w[:,K.index(f+'4')]>.6); J[f+'T']=J[f+'3']+d*((s.v[q]-J[f+'3'])@d).max()
        s.f=jed(sum(J[q+'1'] for q in PRSTY)/4-J['wrist']); s.L=J['pink1']-J['point1']; s.L=jed(s.L-s.f*(s.L@s.f)); n=np.cross(s.f,s.L); c=sum(J[q+'T'] for q in PRSTY)/4-sum(J[q+'1'] for q in PRSTY)/4; s.n=n if n@c>0 else -n      # n míří z dlaně ven
        s.os={}
        for q in PRSTY: d=jed(J[q+'2']-J[q+'1']); u=s.L-d*(s.L@d); u=jed(u); s.os[q]=u if np.cross(u,d)@s.n>0 else -u
        d=jed(J['thumb3']-J['thumb2']); e=jed(J['thumbT']-J['thumb3']); u=np.cross(d,s.n); s.pal=jed(u) ; s.pal2=jed(np.cross(d,s.pal))
    def poza(s,P):
        """P: prst -> (ohyb1, ohyb2, ohyb3, roztažení) ve stupních; palec -> (k dlani, stočení, ohyb2, ohyb3); zapesti -> (osa, úhel)"""
        G={}; J=s.J; I=np.eye(4); W_=I
        for u,a in P.get('zapesti',()): W_=W_@rot_(J['wrist'],u,math.radians(a))
        G['wrist']=I; G['elbow']=np.linalg.inv(W_); G['arm']=G['elbow']; b,c=(P.get('palm',(0,0))); G['palm']=rot_(J['wrist'],s.L,0)
        for q in PRSTY:
            a=np.radians(P[q]); u=s.os[q]; pr=G['palm']; G[q+'1']=pr@rot_(J[q+'1'],s.n,a[3])@rot_(J[q+'1'],u,a[0]); G[q+'2']=G[q+'1']@rot_(J[q+'2'],u,a[1]); G[q+'3']=G[q+'2']@rot_(J[q+'3'],u,a[2]); G[q+'4']=G[q+'3']
        a=np.radians(P['thumb']); G['thumb1']=rot_(J['thumb1'],s.f,a[1])@rot_(J['thumb1'],s.pal,a[0]); G['thumb2']=G['thumb1']@rot_(J['thumb2'],s.pal,a[2]*.6)@rot_(J['thumb2'],s.pal2,P.get('palec_bok',0)*math.pi/180); G['thumb3']=G['thumb2']@rot_(J['thumb3'],s.pal,a[3]); G['thumb4']=G['thumb3']; s.G=G
        return G
    def bod(s,n,kl=None): return ap(s.G[kl or n.replace('T','3')],s.J[n])
    def kuze(s):
        # dvojité kvaterniony by byly přesnější, u těchto úhlů stačí vážený průměr matic
        M=np.stack([s.G.get(k,np.eye(4)) for k in s.K]); A=np.einsum('vk,kij->vij',s.w,M); return np.einsum('vij,vj->vi',A[:,:3,:3],s.v)+A[:,:3,3]
def usecka_osa(a,b,o,u,t=.5): p=a+(b-a)*t-o; return p-u*(p@u)
def uchop(R_,o,u,r,polomery=(.0098,.0088,.0078),prsty=PRSTY,x0=(55,60,35),roz=None,vaha=None):
    """najde ohyb prstů tak, aby se bříška článků dotýkala válce (osa o,u; poloměr r)"""
    from scipy.optimize import least_squares
    P={}
    for q in prsty:
        ro=(roz or {}).get(q,0.)
        def f(x):
            R_.poza({**{k:(20,20,10,0) for k in PRSTY},'thumb':(0,0,0,0),q:(x[0],x[1],x[2],ro)}); b=[R_.bod(q+'1'),R_.bod(q+'2'),R_.bod(q+'3'),R_.bod(q+'T')]; e=[]
            for i in range(3): e+=[(np.linalg.norm(usecka_osa(b[i],b[i+1],o,u,t))-r-polomery[i])*(1.4 if i else .5)*100 for t in((.55,) if i<2 else (.35,.75))]
            return e+[(x[0]-x0[0])*.004,(x[1]-x0[1])*.004,(x[2]-x[1]*.62)*.012]
        P[q]=(*least_squares(f,x0,bounds=((-10,0,0),(95,110,80))).x,ro)
    return P
def palec(R_,P,o,u,r,smer,podel,x0=(10,10,15,20,0),rp=.0104):
    """palec přiloží bříškem na válec na stranu smer, ve vzdálenosti podel od bodu o"""
    from scipy.optimize import least_squares
    u=jed(np.asarray(u,float)); smer=jed(smer-u*(smer@u))
    def f(x):
        P['thumb']=tuple(x[:4]); P['palec_bok']=x[4]; R_.poza(P); a,b=R_.bod('thumb3'),R_.bod('thumbT'); e=[]
        for t,w in((.75,1.),(.30,.6)): q=usecka_osa(a,b,o,u,t); d=np.linalg.norm(q); e+=[(d-r-rp)*w*100]; e+=list((q/d-smer)*.9*w)
        return e+[(((a+b)/2-o)@u-podel)*25]+[(v-w)*.008 for v,w in zip(x,x0)]
    q=least_squares(f,x0,bounds=((-45,-60,-25,-15,-35),(60,60,60,75,35))).x; P['thumb']=tuple(q[:4]); P['palec_bok']=q[4]; return P
def nacti_ruce():
    """import, svaření, vyhlazení; bez nadloktí"""
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=RUCE_ZDROJ); o=bpy.data.objects['Object_6']; o.modifiers.clear(); weld(o,1e-3); g={v.index:v.name for v in o.vertex_groups}; bm=bmesh.new(); bm.from_mesh(o.data); dl=bm.verts.layers.deform.active; el={n:i for i,n in g.items()}
    ob=[v for v in bm.verts if v[dl].get(el['L_arm_02'],0)+v[dl].get(el['R_arm_025'],0)>.55 or v[dl].get(el['chest_01'],0)>.4]; bmesh.ops.delete(bm,geom=ob,context='VERTS'); bmesh.ops.join_triangles(bm,faces=bm.faces,angle_face_threshold=math.radians(40),angle_shape_threshold=math.radians(60)); bm.to_mesh(o.data); bm.free()
    sel([o]); m=o.modifiers.new('s','SUBSURF'); m.levels=1; m.uv_smooth='PRESERVE_BOUNDARIES'; bpy.ops.object.modifier_apply(modifier='s')
    bm=bmesh.new(); bm.from_mesh(o.data); L=bm.loops.layers.uv.active; ed=[e for e in bm.edges if len(e.link_faces)==1]; n=len(bm.faces); bmesh.ops.holes_fill(bm,edges=ed,sides=0); bm.faces.ensure_lookup_table()
    for f in bm.faces[n:]:      # uzavřený konec rukávu
        for l in f.loops: l[L].uv=(.60,.04)
    bm.to_mesh(o.data); bm.free(); return o
def ramec(a0,a1,b0,b1,o):
    """otočení, které převede dvojici směrů (a0,a1) na (b0,b1) a bod o do počátku"""
    B=lambda x,y: np.stack([jed(x),jed(y-jed(x)*(y@jed(x))),np.cross(jed(x),jed(y-jed(x)*(y@jed(x))))],1); R_=B(np.asarray(b0,float),np.asarray(b1,float))@B(np.asarray(a0,float),np.asarray(a1,float)).T; M=np.eye(4); M[:3,:3]=R_; M[:3,3]=-R_@o; return M
def ruka_obj(R_,M,jm):
    """zapózovaná ruka jako samostatný objekt v pracovních osách"""
    v=ap(M,R_.kuze()); o=R_.o.copy(); o.data=R_.o.data.copy(); bpy.context.scene.collection.objects.link(o); o.parent=None; o.matrix_world=Matrix(); o.vertex_groups.clear(); o.data.vertices.foreach_set('co',v.astype(F).ravel()); bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.verts[i] for i in np.nonzero(~R_.moje)[0]],context='VERTS'); bm.to_mesh(o.data); bm.free(); o.name=jm; o.data.name=jm; o.data.uv_layers[0].name='atlas'; sel([o]); bpy.ops.object.shade_smooth(); return o
def tex_ruce():
    """předloha barev přebarvená: olivová softshellová bunda, tmavé rukavice bez prstů; doplněná tkanina a póry"""
    import struct,io
    b=open(RUCE_ZDROJ,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]; I=[]
    for im in j['images']: v=j['bufferViews'][im['bufferView']]; I.append(cv2.resize(np.asarray(Image.open(io.BytesIO(B[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])).convert('RGB')).astype(F)/255,(2048,2048),interpolation=cv2.INTER_CUBIC))
    col,orm,nrm=[q.clip(0,1) for q in I]; o=bpy.data.objects['Object_6']; ls,lt,_,lv,fid=faces(o); K={v.index:v.name for v in o.vertex_groups}; uv=np.empty(len(lv)*2,F); o.data.uv_layers[0].uv.foreach_get('vector',uv); uv=uv.reshape(-1,2)
    key=np.round(uv*4096).astype(np.int64); key=key[:,0]*100000+key[:,1]; _,ki=np.unique(key,return_inverse=True); m=ki.max()+1; first=ki[ls][fid]; _,lab=connected_components(coo_matrix((np.ones(len(ki)),(first,ki)),shape=(m,m)),directed=False); fl=lab[ki[ls]]; lok=np.array([sum(q.weight for q in v.groups if 'elbow' in K[q.group]) for v in o.data.vertices]); mask=np.zeros((2048,2048),np.uint8)
    for i in np.unique(fl):
        f=np.nonzero(fl==i)[0]
        if np.mean([lok[lv[ls[k]]] for k in f])>.35: [cv2.fillPoly(mask,[(np.stack([uv[ls[k]:ls[k]+lt[k],0],1-uv[ls[k]:ls[k]+lt[k],1]],1)*2048).astype(np.int32)],255) for k in f]
    ruk=cv2.GaussianBlur(cv2.dilate(mask,np.ones((9,9),np.uint8)).astype(F)/255,(0,0),2)[...,None]; lum=col.mean(-1,keepdims=True); kuz=np.clip((col[...,:1]-col[...,2:]-.10)/.10,0,1)*(1-ruk); y,x=np.mgrid[0:2048,0:2048].astype(F); P=np.stack([x.ravel()/2048,y.ravel()/2048,0*x.ravel()],1); G=lambda f,o_,sd: fbm(P,f,o_,sd).reshape(2048,2048)[...,None]
    tk=(np.sin(x*2*np.pi/6)*np.sin(y*2*np.pi/6))[...,None]; me=np.median(lum[ruk>.9]); ba=V(.225,.262,.215)[None,None]*(np.clip(lum/me,.35,2.6)**.55)*(1+.06*tk+.16*(G(700,2,3)-.5)+.14*(G(9,4,4)-.5)); rk=V(.115,.120,.125)[None,None]*(np.clip(lum/.06,.5,3.)**.45)*(1+.25*(G(500,2,6)-.5)); hu=G(260,3,7); ku=col*V(.98,.955,.955)*(1+.07*(hu-.5)+.10*(G(26,3,8)-.5)); c=ba*ruk+(1-ruk)*(ku*kuz+rk*(1-kuz)); ro=orm[...,1:2]; ro=np.clip((.86+.05*tk)*ruk+(1-ruk)*((.50+.25*(ro-.5)+.18*(hu-.5))*kuz+(.70+.25*(ro-.6))*(1-kuz)),.2,1); ao=np.clip(orm[...,:1],.35,1)
    h=(.5*tk*ruk+.7*(G(420,2,9)-.5)*(1-ruk)*(1-kuz)+.9*(hu-.5)*kuz)[...,0]; dx=cv2.Sobel(h,cv2.CV_32F,1,0)/8; dy=cv2.Sobel(h,cv2.CV_32F,0,1)/8; N_=nrm*2-1; N_[...,0]-=dx*.55; N_[...,1]+=dy*.55; N_/=np.linalg.norm(N_,axis=-1,keepdims=True); W=lambda k,a: cv2.imwrite(f'{WK}/ruce_{k}.png',(np.clip(a,0,1)*255+.5).astype(np.uint8)[...,::-1]); W('col',c); W('orm',np.concatenate([ao,ro,0*ro],-1)); W('nrm',N_*.5+.5)
def zapesti(R_,P,M,cil,mez=(34,42)):
    """ohne zápěstí v přirozených mezích tak, aby předloktí mířilo k lokti ve směru cil"""
    cil=jed(np.asarray(cil,float)); J=R_.J; best=(9,None)
    for a in np.arange(-mez[0],mez[0]+1,4.):
        for b in np.arange(-mez[1],mez[1]+1,4.):
            W_=np.linalg.inv(rot_(J['wrist'],R_.n,math.radians(a))@rot_(J['wrist'],R_.L,math.radians(b))); e=M[:3,:3]@(ap(W_,J['elbow'])-J['wrist']); c=1-jed(e)@cil+.10*((a/mez[0])**4+(b/mez[1])**4)
            if c<best[0]: best=(c,(a,b))
    P['zapesti']=((R_.n,best[1][0]),(R_.L,best[1][1])); R_.poza(P); print('  zápěstí',best)
def poza_prut():
    """pravá ruka na prutu nad patkou navijáku, patka mezi prostředníkem a prsteníkem"""
    R_=Ruka('R'); J=R_.J; r=.0122; t=math.radians(36); D=jed(-R_.L*math.cos(t)+R_.f*math.sin(t)); kn=sum(J[q+'1'] for q in PRSTY)/4; o=kn+R_.f*.016+R_.n*(.0165+r)
    P=uchop(R_,o,D,r+.0008,(.0150,.0118,.0088),roz=dict(point=-5,middle=-5,ring=6,pink=9)); 
    palec(R_,P,o,D,r,R_.n*.75-R_.f*.65,.048); R_.poza(P); c=sum(R_.bod(q+k) for q in('middle','ring') for k in('2','3'))/4; o=o+D*((c-o)@D+.004); q=math.radians(-12); M=ramec(D,R_.n,(0,1,0),(-math.cos(q),0,-math.sin(q)),o); zapesti(R_,P,M,(.34,-.90,-.25)); return R_,P,M
def poza_klika():
    """levá ruka drží knoflík kliky (osa X) mezi palcem, ukazovákem a prostředníkem"""
    R_=Ruka('L'); J=R_.J; r=.0072; kn=(J['point1']+J['middle1'])/2; D=jed(R_.L*.25+R_.n*.0+R_.L*0+np.cross(R_.f,R_.n)*0+R_.n*1.) ; o=kn+R_.f*.040+R_.n*.046-R_.L*.004; D=jed(R_.n*.55-R_.f*.20-R_.L*.60)
    P=uchop(R_,o,D,r,(.030,.0135,.0088),('point','middle'),(45,50,25),roz=dict(point=2,middle=0)); P['ring']=(62,58,30,2); P['pink']=(66,60,30,5); palec(R_,P,o,D,r,-R_.f*.8+R_.n*.2-R_.L*.3,.0); R_.poza(P); M=ramec(D,R_.f,(1,0,0),(0,.80,.60),o); zapesti(R_,P,M,(-.50,-.74,-.42)); return R_,P,M
def poza_ryba(S):
    """ruka dlaní vzhůru, prsty mírně zvednuté: podepírá rybu"""
    R_=Ruka(S); J=R_.J; P=dict(point=(20,22,12,2),middle=(18,22,12,0),ring=(20,24,14,-2),pink=(24,26,16,-4),thumb=(-12,-15,5,10),palec_bok=0,zapesti=((R_.L,14 if S=='R' else -14),)); R_.poza(P); kn=sum(J[q+'1'] for q in PRSTY)/4; o=kn+R_.f*.005+R_.n*.024; s_=1 if S=='R' else -1; M=ramec(R_.f,R_.n,(-.42*s_,.90,.10),(-.10*s_,-.05,1),o); return R_,P,M
def sestav_ruce(st):
    nacti_ruce(); 
    if 'paint' in st or not os.path.exists(f'{WK}/ruce_col.png'): tex_ruce()
    D={}
    for jm,fn in(('Prava',poza_prut),('Leva',poza_klika)): R_,P,M=fn(); print(jm,{k:np.round(v,0) if k!='zapesti' else '' for k,v in P.items()}); D['ruce',jm]=ruka_obj(R_,M,jm); e=ap(M,R_.bod('elbow')); w=ap(M,R_.bod('wrist')); print('  předloktí',jed(e-w).round(2),'zápěstí',w.round(3))
    for S,jm in(('R','Prava'),('L','Leva')): R_,P,M=poza_ryba(S); o=ruka_obj(R_,M,jm+'_r'); D['ruce_ryba',jm]=o
    ma=pbr_material('ruce',f'{WK}/ruce')
    for (id,jm),o in D.items(): o.data.materials.clear(); o.data.materials.append(ma); o.data.polygons.foreach_set('material_index',np.zeros(len(o.data.polygons),np.int32)); cisti(o)
    for id in('ruce','ruce_ryba'):
        for (i2,jm),o in D.items(): o.name='x_'+i2+jm
        L=[]; 
        for (i2,jm),o in D.items():
            if i2==id: o.name=jm; o.location=(KNOFLIK if jm=='Leva' else (0,0,0)) if id=='ruce' else ((.16 if jm=='Prava' else -.16),0,0); L.append(o)
        vyvez(id,L)
KNOFLIK=(-.0515,-.030,-.1257)     # knoflík kliky navijáku usazeného na rukojeti
def spust(id,st):
    if id=='clun':
        if 'geo' in st: geo_clun()
        if 'nahled' in st: nahled_geo()
        cast=[x for x in st if x.startswith('clun_')]
        if 'geo' in st or 'bake' in st: bake_clun(cast)
        for n,f in(('valce',paint_valce),('vnitrek',paint_vnitrek),('vybava',paint_vybava)):
            if 'paint' in st and (not cast or 'clun_'+n in cast): p=Malba('clun_'+n,2048); f(p); p.uloz(ao=.45)
        if 'export' in st: export_clun()
    elif id in('navijak','navijak_mor'):
        if 'geo' in st: geo_navijak(id=='navijak_mor')
        if 'paint' in st: p=Malba(id,1024); paint_navijak(p); p.uloz(ao=.4)
        if 'export' in st: export_navijak(id)
    elif id=='rukojet':
        if 'geo' in st: geo_rukojet()
        if 'paint' in st: p=Malba(id,1024); paint_rukojet(p); p.uloz(ao=.4)
        if 'export' in st: export_rukojet()
    elif id=='ruce': sestav_ruce(st)
    elif id=='nastrahy' or id in NASTRAHY:
        for n in NASTRAHY if id=='nastrahy' else [id]:
            if 'geo' in st: geo_nastraha(n)
            if 'paint' in st: p=Malba(n,512); paint_nastraha(p); p.uloz(ao=.4)
            if 'export' in st: export_nastraha(n)
if __name__=='__main__':
    id=sys.argv[1]; spust(id,sys.argv[2:] or ['geo','paint','export'])
