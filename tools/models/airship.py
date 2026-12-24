"""Boss airship 'Leviatan': fully procedural armoured airship, 170 m. Units are modelled once, painted in one atlas and instanced."""
from procedural import *
from scipy.interpolate import PchipInterpolator
L0,RAD=172.,18.
_t=np.array([0,.012,.035,.08,.14,.22,.32,.45,.58,.70,.80,.88,.94,.98,1.]); _r=np.array([.0,.20,.36,.555,.735,.89,.98,1.,.985,.90,.755,.57,.375,.20,.0]); PR=PchipInterpolator(_t,_r)
def hr(y): return RAD*float(PR(np.clip(.5-y/L0,0,1)))
def hull(y0,y1,seg=32,n=30):
    """right half of the envelope between two stations, polygonal cross-section with flat gores"""
    if y0>70: tt=np.concatenate([np.linspace(0,1,n)**1.7]); ys=y0+(y1-y0)*tt
    elif y1<-70: tt=1-np.linspace(1,0,n)**1.7; ys=y0+(y1-y0)*tt
    else: ys=np.linspace(y0,y1,n)
    return lathe([(y,hr(y)) for y in ys],seg,'y',a0=0,a1=180)
UN=['engine','prop','turret','gondola','deck','radar','gen','fin','bow','pods']; OFF={n:i*220. for i,n in enumerate(UN)}
def panelbox(k,c,s,cls=STEEL,bev=.06): k.add(box(c,s,bev,1),cls)
def rail(k,pts,h=1.05,cls=METAL,step=2.2):
    """walkway railing along a polyline"""
    P=[Vector(p) for p in pts]; up=Vector((0,0,h)); k.add(tube([p+up for p in P],.05,5,False),cls); k.add(tube([p+up*.55 for p in P],.035,4,False),cls)
    for a,b in zip(P[:-1],P[1:]):
        m=max(1,int((b-a).length/step))
        for i in range(m+1): q=a.lerp(b,i/m); k.add(cyl(q,q+up,.045,seg=4,caps=False),cls)
def units():
    k=Kit()
    # ---- engine car: 15 m, tractor propeller, armoured cowl, pylon goes along +Z towards the hull
    k.unit('engine'); k.add(lathe([(-8.2,0),(-8.0,.35),(-6.6,1.05),(-4.4,1.72),(-1.5,2.12),(2.0,2.22),(4.6,2.12),(5.6,1.98),(5.62,1.55)],28),STEEL); k.add(lathe([(5.62,1.98),(5.75,1.86),(5.62,1.55),(5.0,1.5)],28),RED_); k.add(lathe([(5.05,1.52),(5.0,0)],28),DARK)
    for i in range(14): k.add(xf(box((0,5.2,1.02),(.10,.16,.95),0),R(i*360/14,'Y')),METAL)
    k.add(cyl((0,5.0,0),(0,6.2,0),.42,seg=16),METAL)
    for i in range(10):
        a=i*36+18; k.add(xf(tube([(0,3.5,2.15),(0,3.1,2.42),(0,2.3,2.46)],.14,6),R(a,'Y')),METAL) if not (-30<((a+180)%360-180)<30) else 0
    for i in range(18): k.add(xf(box((0,-.2,2.17),(.62,1.0,.07),.02,1),R(i*20+10,'Y')@T(0,0,0)@R(0,'X')),DARK if i%2 else STEEL)
    k.add(poly([(3.2,1.6),(-3.6,1.4),(-2.6,9.6),(2.4,9.6)],.95,'x',(0,0,0),.22),STEEL); 
    for y in(-1.8,1.5): k.add(cyl((-1.25,y,1.5),(-2.9,y,8.6),.13,seg=8),METAL); k.add(cyl((1.25,y,1.5),(2.9,y,8.6),.13,seg=8),METAL)
    k.add(box((0,-5.2,1.75),(1.5,3.4,.10),.02,1),METAL); rail(k,[(.7,-3.6,1.78),(.7,-6.8,1.78),(-.7,-6.8,1.78),(-.7,-3.6,1.78)],.95)
    # ---- propeller, four broad blades, radius 5
    k.unit('prop'); k.add(lathe([(-.35,.0),(-.35,.55),(.25,.62),(.9,.45),(1.25,.0)],20),RED_)
    for i in range(4):
        n=12; V_=[];Fc=[]
        for j in range(n):
            f=j/(n-1); r=.45+f*4.75; ch=(.28+.62*math.sin(min(1,f*1.35)*math.pi/2))*(1 if f<.86 else math.sqrt(max(.02,1-((f-.86)/.14)**2))); tw=math.radians(62-44*f); th_=.16*(1-f)+.035
            for x_,z_ in((-.5,0),(-.2,.5),(.25,.42),(.5,0),(.2,-.35),(-.25,-.42)): x=x_*ch; y=z_*th_; V_.append((x*math.cos(tw)-y*math.sin(tw),x*math.sin(tw)+y*math.cos(tw),r))
        for j in range(n-1):
            for q in range(6): Fc.append((j*6+q,j*6+(q+1)%6,(j+1)*6+(q+1)%6,(j+1)*6+q))
        Fc+=[tuple(range(6))[::-1],tuple((n-1)*6+q for q in range(6))]; me=bpy.data.meshes.new('b'); me.from_pydata(V_,[],Fc); o=bpy.data.objects.new('b',me); bpy.context.scene.collection.objects.link(o); recalc(o); k.add(xf(o,T(0,.3,0)@R(i*90,'Y')),METAL)
    # ---- turret (base on z=0, barrels to +Y)
    k.unit('turret'); k.add(lathe([(-1.2,2.75),(.12,2.75),(.22,2.62),(.22,0)],28,'z'),STEEL); k.add(lathe([(.2,2.3),(.55,2.3),(.62,2.2),(.62,0)],28,'z'),METAL)
    k.add(poly([(-2.2,.62),(1.55,.62),(2.05,1.05),(1.25,2.0),(-1.6,2.15),(-2.35,1.5)],3.3,'x',(0,0,0),.16),STEEL); k.add(box((0,-.6,2.16),(1.2,1.4,.12),.04,1),STEEL); k.add(lathe([(2.1,.42),(2.32,.40),(2.42,.28),(2.42,0)],14,'z',(.8,-.7,0)),METAL)
    for s in(-1,1): k.add(poly([(-1.3,.95),(1.0,.95),(.7,1.75),(-1.1,1.85)],.16,'x',(s*1.70,0,0),.05),STEEL); k.add(box((s*1.35,1.1,2.02),(.34,.4,.28),.05,1),METAL); k.add(sphere((s*1.35,1.32,2.02),.11,8,6),LENS)
    for s in(-1,1): x=s*.62; k.add(box((x,1.72,1.32),(.62,.7,.62),.08,1),METAL); k.add(lathe([(1.9,.24),(3.1,.22),(3.12,.15),(6.2,.115),(6.22,.18),(6.75,.18),(6.78,.10),(6.6,.08)],12,'y',(x,0,1.34)),METAL)
    # ---- gondola (right half is mirrored later): two decks of windows below the hull
    k.unit('gondola'); W2=4.3
    out=[(27,-3.2),(24.6,-5.4),(19,-6.6),(-19,-6.6),(-24.5,-5.6),(-28.5,-3.0),(-30,.8),(28.4,.8)]
    m=bpy.data.meshes.new('g'); prof=[(29.0,.0,.0),(27.6,.45,.42),(25,.74,.72),(20.5,.95,.92),(16,1.,1.),(-16,1.,1.),(-22,.93,.95),(-27,.70,.75),(-31,.32,.40),(-33.,.0,.12)]
    sec=[(0,1.6),(.96,1.6),(1.0,.2),(1.0,-2.7),(.90,-4.6),(.62,-6.1),(.30,-6.75),(0,-6.85)]; V_=[];Fc=[]
    for y,w,h in prof:
        for x,z in sec: V_.append((x*W2*w,y,(z-1.6)*h+1.6))
    n=len(sec)
    for i in range(len(prof)-1):
        for j in range(n-1): Fc.append((i*n+j,(i+1)*n+j,(i+1)*n+j+1,i*n+j+1))
    m.from_pydata(V_,[],Fc); o=bpy.data.objects.new('g',m); bpy.context.scene.collection.objects.link(o); bm=bmesh.new(); bm.from_mesh(m); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-3); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); q=max(bm.faces,key=lambda f:f.calc_area()); (q.normal.x<0) and bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.to_mesh(m); bm.free(); subdivide(o,1,40); k.add(o,STEEL)
    k.add(box((W2+.12,-1,-3.05),(.55,33,.16),.04,1),METAL); rail(k,[(W2+.36,15.4,-2.98),(W2+.36,-17.4,-2.98)],1.0,step=2.75); k.add(box((W2*.5,2,1.75),(W2+.8,40,.5),.12,1),STEEL)
    for y in(12,4,-4,-12): k.add(box((W2+.02,y+1,-1.0),(.22,.35,4.4),.05,1),STEEL)
    k.add(lathe([(-9.2,0),(-9.0,.5),(-8.4,.9),(-7.6,1.02),(-6.6,1.05),(-6.5,.9)],20,'z',(0,8,0),0,180),LENS); k.add(lathe([(-6.95,1.12),(-6.7,1.12)],20,'z',(0,8,0),0,180),METAL)
    for y,h in((-7,3.2),(-8.2,2.2),(20,2.6)): k.add(cyl((.0,y,-6.6),(0,y-.4,-6.6-h),.09,.03,6),METAL)
    # ---- dorsal deck, right half
    k.unit('deck'); k.add(box((1.9,-2,.45),(3.8,64,1.5),.14,1),STEEL); k.add(box((2.4,-2,-.35),(4.9,67,.9),.2,1),STEEL); rail(k,[(3.62,28,1.2),(3.62,-32,1.2)],1.05,step=3.)
    for i in range(5):
        y=8.-i*4.2; k.add(box((1.75,y,1.30),(2.5,3.0,.34),.07,1),STEEL); k.add(box((1.75,y,1.52),(2.0,2.4,.16),.05,1),RED_ if i==0 else STEEL); k.add(cyl((.62,y-1.3,1.5),(.62,y+1.3,1.5),.10,seg=8),METAL)
    k.add(box((0.9,20.5,1.9),(1.8,5.2,1.7),.14,1),STEEL); k.add(box((0.7,20.8,3.1),(1.4,3.0,.9),.12,1),STEEL); k.add(box((.75,22.42,3.15),(1.2,.08,.42),.02,1),LENS); k.add(box((1.42,20.8,3.15),(.08,2.3,.42),.02,1),LENS)
    for y in(-16,-22.5): k.add(box((1.7,y,1.55),(2.7,3.6,.8),.10,1),STEEL); [k.add(box((1.7,y-1.3+j*.44,1.99),(2.3,.14,.12),.02,1),DARK) for j in range(7)]
    for y,h in((24.,7.),(-28,5.)): k.add(cyl((.0,y,1),(0,y,1+h),.14,.05,6),METAL); k.add(cyl((0,y,1+h*.7),(1.6,y,1+h*.7),.05,seg=5),METAL)
    # ---- radar
    k.unit('radar'); k.add(lathe([(0,2.6),(.3,2.6),(.5,2.2),(2.6,1.5),(2.9,1.9),(3.3,1.9),(3.4,0)],20,'z'),STEEL); k.add(box((0,-.4,4.1),(1.2,1.6,1.6),.12,1),STEEL)
    n=9; V_=[];Fc=[]
    for i in range(n):
        for j in range(7): x=(i/(n-1)-.5)*11; z=(j/6-.5)*4.4; V_.append((x,1.2+.055*x*x+.10*z*z-.3,5.2+z))
    for i in range(n-1):
        for j in range(6): Fc.append((i*7+j,(i+1)*7+j,(i+1)*7+j+1,i*7+j+1))
    me=bpy.data.meshes.new('d'); me.from_pydata(V_,[],Fc); o=bpy.data.objects.new('d',me); bpy.context.scene.collection.objects.link(o); sel([o]); mo=o.modifiers.new('s','SOLIDIFY'); mo.thickness=.14; bpy.ops.object.modifier_apply(modifier='s'); recalc(o); k.add(o,STEEL)
    for x in(-3.6,-1.8,0,1.8,3.6): k.add(box((x,.72+.055*x*x-.05,5.2),(.14,.3,4.2),.03,1),STEEL)
    k.add(box((0,.4,5.2),(9.6,.22,.22),.04,1),STEEL); k.add(cyl((0,.9,3.2),(0,4.2,4.9),.09,seg=6),METAL); k.add(cyl((0,.9,7.2),(0,4.2,5.5),.09,seg=6),METAL); k.add(box((0,4.3,5.2),(.9,.7,.7),.1,1),RED_)
    # ---- generator pod under the tail: ribbed drum with glowing grille
    k.unit('gen'); k.add(lathe([(-6.2,0),(-6.1,1.6),(-5.6,2.3),(5.0,2.3),(5.9,1.7),(6.3,0)],28),STEEL)
    for y in(-4.6,-3.3,-2.0,2.0,3.3,4.6): k.add(lathe([(y-.22,2.28),(y-.18,2.55),(y+.18,2.55),(y+.22,2.28)],28),METAL)
    k.add(lathe([(-1.45,2.30),(-1.4,2.42),(1.4,2.42),(1.45,2.30)],28),LENS)
    for i in range(14): k.add(xf(box((0,0,2.46),(.16,3.0,.22),.03,1),R(i*360/14,'Y')),METAL)
    for y in(-3.6,3.6): k.add(box((0,y,3.0),(2.6,1.0,2.6),.12,1),STEEL)
    for s in(-1,1): k.add(tube([(s*1.2,5.2,1.8),(s*1.9,4.2,2.6),(s*2.0,1.5,3.6)],.16,7),RUBBER); k.add(tube([(s*1.2,-5.0,1.8),(s*2.1,-4.2,2.7),(s*2.0,-1.5,3.6)],.16,7),RUBBER)
    # ---- fin: root on z=0 plane, sticks out along +Z
    k.unit('fin'); ch=[(13.5,-6.,-12.5,2.1),(13.5,-1.5,-13.,2.1),(9.5,5.,-13.6,1.7),(4.2,11.,-14.2,1.1),(1.2,14.2,-14.4,.7),(-1.5,15.6,-13.4,.35)]; V_=[];Fc=[]; pf=[(0,0),(.06,.62),(.2,1),(.45,.92),(.70,.55),(.72,.40),(.74,.52),(1,.05)]; pf=pf+[(a,-b) for a,b in pf[-1:0:-1]]; n=len(pf)
    for yl,z,yt,th_ in ch:
        for a,b in pf: V_.append((b*th_/2,yl+(yt-yl)*a,z))
    for i in range(len(ch)-1):
        for j in range(n): Fc.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    Fc.append(tuple((len(ch)-1)*n+j for j in range(n))); me=bpy.data.meshes.new('f'); me.from_pydata(V_,[],Fc); o=bpy.data.objects.new('f',me); bpy.context.scene.collection.objects.link(o); recalc(o); k.add(o,STEEL)
    for z in(3.,8.): k.add(box((0,-6.6,z),(1.3,.5,.5),.08,1),METAL)
    for s in(-1,1): k.add(cyl((s*.8,2,1.),(s*5.5,3,-1.8),.12,seg=6),METAL); k.add(cyl((s*.7,-7,1.),(s*4.4,-8,-1.6),.12,seg=6),METAL)
    # ---- bow ram / mooring head
    k.unit('bow'); yb=[79.6,81,82.2,83.2,84.1,84.8,85.3]; k.add(lathe([(79.3,hr(79.3)-.3),(79.4,hr(79.4)+.38)]+[(y,hr(y)+.40) for y in yb]+[(85.75,2.2),(86.1,1.5),(87.6,1.25),(89.3,.55),(91.5,.12),(91.6,0)],40),STEEL)
    for i in range(20): o_=[(y,hr(y)+.75) for y in[79.2]+yb]; k.add(xf(poly([(y,hr(y)+.2) for y in[79.2]+yb]+[(86.4,1.6)]+[(86.6,1.9)]+o_[::-1],.24,'x',(0,0,0),0),R(i*18,'Y')),METAL)
    # ---- small sensor / life boat pods along the flank
    k.unit('pods'); k.add(lathe([(-3.4,0),(-3.2,.5),(-2.2,1.0),(1.6,1.1),(2.8,.7),(3.3,0)],18),STEEL); k.add(box((0,-.2,1.2),(.7,3.4,1.2),.12,1),STEEL); k.add(lathe([(1.62,1.12),(1.9,1.08),(2.75,.74)],18),LENS)
    return k.join()
def geo():
    reset(); U=units()
    for i,n in enumerate(UN): attr(U[n],'obj',i); U[n].data.transform(T(OFF[n],0,0)); print(n,tris(U[n]))
    o=join([U[n] for n in UN],'hull'); print('tris',tris(o)); w=np.ones(len(o.data.polygons),np.float32); ob=getattr_(o,'obj'); w[ob==UN.index('gondola')]=1.15; w[ob==UN.index('fin')]=.8; w[ob==UN.index('bow')]=.8; w[ob==UN.index('turret')]=1.15
    bake_all(o,'airparts',2048,2.0,weights=w,smooth_=36); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/airparts.blend')
    for nm,a,b in(('airfore',86.,0.),('airaft',0.,-86.)):
        reset(); o=hull(a,b,30,32); attr(o,'part',STEEL); attr(o,'obj',0); o.data.materials.append(simple_mat('m0',(.5,.5,.5)))
        # developable strip layout keeps the texel density even along the gores
        o.data.uv_layers.new(name='atlas'); v=arr(o); ls,lt,mi,lv,fid=faces(o); ce=centroid(o); P=v[lv]; th=np.arctan2(np.maximum(P[:,0],0),P[:,2]); th=np.where(np.hypot(P[:,0],P[:,2])<1e-3,np.arctan2(ce[fid][:,0],ce[fid][:,2]),th); mid=1.5708; r=np.array([hr(y) for y in P[:,1]]); lo,hi=min(a,b),max(a,b)
        s_=(P[:,1]-lo)/(hi-lo); t_=.5+(th-mid)/math.pi*np.maximum(r/RAD,.0); uv=np.stack([s_*.98+.01,t_*.98+.01],1).astype(np.float32); o.data.uv_layers['atlas'].uv.foreach_set('vector',uv.ravel()); smooth(o,20); log('uv',nm); bk.AO_DIST=2.; mp={}; o.name='hull'
        for kd in('pos','nrm','part','mat','color','point'): mp[kd]=bake(o,kd,2048,1)[...,:4 if kd=='pos' else 3 if kd in('nrm','color') else 1].astype(F)
        mp['ao']=np.ones((2048,2048,1),F); np.savez(f'{WK}/{nm}.npz',**mp); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{nm}.blend')
# --------------------------------------------------------------------------------------------- paint
DK,MD,LT=hexc('24272a'),hexc('33383b'),hexc('565c5e')
def rnd(c): t=np.sin(c*12.9898+4.1)*43758.5453; return (t-np.floor(t)).astype(F)
def paint_hull(p):
    P=p.P; y=P[:,1]; th=np.degrees(np.arctan2(np.maximum(P[:,0],0),P[:,2])); r=np.hypot(P[:,0],P[:,2]); G=180/15; g=np.floor(th/G); dg=np.abs(th/G-np.round(th/G))*G*np.pi/180*r; fr=6.; f=np.floor(y/fr); df=np.abs(y/fr-np.round(y/fr))*fr
    sub=np.floor((y-f*fr)/(fr/3)); ds=np.abs(y/(fr/3)-np.round(y/(fr/3)))*fr/3; half=np.floor(th/(G/2)); dh=np.abs(th/(G/2)-np.round(th/(G/2)))*G/2*np.pi/180*r; armour=(y>58+3*np.sin(g*2.1))|((th>62)&(th<118)&(np.mod(f+g,3)>0)&(y<40)&(y>-44)); cell=f*31+g*7+np.where(armour,sub*3+half*13,0); t=rnd(cell)
    n=fbm(P,.09,4,3); gr=fbm(P,.55,4,5); fi=noise(P,6,8)*.6+noise(P,14,9)*.4; st=fbm(np.stack([y,th*.02,0*y],1),(2.2,.5,1),3,11)
    up=ss(105,75,th); base=DK*(1-up[:,None])+MD*up[:,None]; base=base+(LT*.72-base)*(ss(128,150,th)*0)[:,None]; cam=fbm(P*V(1,.55,1),.075,3,21); base=base*(1-.24*ss(.50,.515,cam))[:,None]
    p.alb[:]=base*(1+.22*(t-.5)+.10*(n-.5)+.05*(fi-.5))[:,None]; p.rough[:]=.55+.14*(t-.5)+.12*(gr-.5); p.metal[:]=.25*armour
    # red bands with bone edging on the tail and the bow ring
    yb=y+.0*th; band=ss(-.05,.05,np.minimum(yb+58.5,-47.5-yb)); edge=ss(-.05,.05,np.minimum(yb+59.4,-46.6-yb))*(1-band); R_=hexc(RED)*.92; p.mix(hexc(BONE)*.8,edge); p.mix(R_*(1+.18*(t-.5))[:,None],band); b2=ss(-.05,.05,np.minimum(y-70.6,73.4-y)); p.mix(R_,b2)
    # structure: ring frames, longerons, panel seams, rivets
    seam=np.exp(-(np.minimum(df,dg)/.045)**2); fine=np.exp(-(np.minimum(ds,dh)/.035)**2)*armour; rib=ss(.42,.30,df); lon=ss(.30,.20,dg); riv=np.zeros(len(P),F)
    for d,al,pt in((df,np.radians(th)*r,.42),(dg,y,.42)): a=np.abs(np.mod(al/pt,1)-.5)*pt; riv=np.maximum(riv,ss(.075,.045,np.hypot(np.abs(d-.17),pt/2-a)))
    p.mix(V(.055,.057,.06),np.clip(seam*.55+fine*.5,0,.7)); p.mix(LT*.9,(np.maximum(rib,lon)*.16)*(1-seam)); p.mix(V(.10,.10,.10),riv*.35)
    # streaks running down from the seams, soot behind the engines, rain dirt, chipped edges
    p.mix(V(.075,.068,.06),np.clip(.50*ss(.52,.75,st)*ss(.35,.7,gr)+.30*ss(118,165,th)+.35*(np.exp(-(np.minimum(df,dg)/.35)**2))*ss(.4,.7,gr),0,.7)); p.mix(LT*1.15,ss(.60,.78,st)*ss(.62,.4,gr)*.20*(th<110))
    ch=ss(.66,.72,fi*.55+gr*.35+.18*(np.maximum(seam,riv)+.5*armour*fine)); p.mix(V(.50,.50,.49),ch*.65); p.metal+=(.8-p.metal)*ch*.8; p.rough+=(.38-p.rough)*ch; rust=ss(.63,.72,gr)*np.exp(-(np.minimum(df,dg)/.25)**2); p.mix(V(.23,.11,.055),rust*.55)
    for ey in(24.,-30.): so=ss(ey+2,ey-3,y)*ss(ey-46,ey-6,y)*np.exp(-((th-112)/8.)**2); p.mix(V(.035,.033,.03),np.clip(so*(.35+.9*st),0,.8))
    # access hatches and a lit porthole row between the armour belts
    hy=np.mod(y+1.5,18.)-9; e=np.maximum(np.abs(hy)-1.1,np.abs((th-54)*np.pi/180*r)-.8); hz=(np.abs(y)<62); p.mix(V(.05,.05,.052),np.exp(-(e/.06)**2)*hz*.8); inn=(e<-.1)&hz; p.alb[inn]*=.86
    # emblem on the flank (symmetrical, so mirroring the half hull is harmless)
    b=badge(1024); c=np.degrees(1)*0; ar=(90-th)*np.pi/180*RAD; w=13.; 
    for cy,sz in((-6.,13.),(52.,7.5)):
        a=(y-cy)/sz+.5; bb=.5-ar/sz; q=(a>0)&(a<1)&(bb>0)&(bb<1); 
        if not q.any(): continue
        import paint as _pt; smp=_pt._remap_big(b.astype(F),a[q]*1024-.5,bb[q]*1024-.5); al=smp[:,3]*.94*(1-ch[q]*.7)*(1-.35*seam[q]); p.alb[q]+=(smp[:,:3]*(.86+.2*(gr[q]-.5))[:,None]-p.alb[q])*al[:,None]
    p.h[:]=.055*np.maximum(rib,lon)-.030*seam-.014*fine+.022*riv+.030*np.cos((th/G-np.floor(th/G)-.5)*np.pi)*0+.10*(fbm(P,.5,2,31)-.5)*(1-armour)*.5+.012*(t-.5)*armour-.02*np.exp(-(e/.06)**2)*hz
def paint_parts(p):
    P=p.P.copy(); u=np.clip(np.round(P[:,0]/220.),0,len(UN)-1).astype(int); X=P[:,0]-u*220.; Q=np.stack([X,P[:,1],P[:,2]],1); p.P=(Q+np.stack([u*0.,u*31.,u*17.],1)).astype(F); n,fi,gr=weather(p,None,3.2,dirt=.55,steel=np.where((p.N[:,2]>.0)[:,None],MD*1.05,MD*.9)); p.P=P; k=p.part; st=k==STEEL; y,z=Q[:,1],Q[:,2]; x=np.abs(X); U_=lambda nme:u==UN.index(nme)
    # panel joints on all steel by dominant axis
    N=np.abs(p.N); ax=np.argmax(N,1); a=np.where(ax==0,y,X); b=np.where(ax==2,y,z); 
    for d,s in((a,2.1),(b,1.35)): q=np.abs(d/s-np.round(d/s))*s; ln=np.exp(-(q/.022)**2)*st*~U_('fin'); p.mix(V(.05,.05,.052),ln*.6); p.h-=ln*.012; rv=np.exp(-((q-.09)/.02)**2)*(np.abs(np.mod((a+b)/.22,1)-.5)<.17)*st; p.h+=rv*.008
    t=rnd(np.floor(a/2.1)*13+np.floor(b/1.35)*7+ax*3+u); p.alb[st]*=(1+.16*(t-.5))[st][:,None]
    R_=hexc(RED)
    f=U_('fin')&st; yl=np.interp(z,[-1.5,5,11,14.2,15.6],[13.5,9.5,4.2,1.2,-1.5]); yt=np.interp(z,[-1.5,5,11,14.2,15.6],[-13,-13.6,-14.2,-14.4,-13.4]); c=(yl-y)/(yl-yt); p.mix(R_,(f&(z>7.6)&(z<12.4))*.97); p.mix(hexc(BONE)*.85,(f&((z>7.2)&(z<=7.6)|(z>=12.4)&(z<12.8)))*.95)
    for cc in(.14,.36,.55): ln=np.exp(-(np.abs(c-cc)*(yl-yt)/.03)**2)*f; p.mix(V(.05,.05,.052),ln*.6); p.h-=ln*.012
    for zz in np.arange(0.,15,1.9): ln=np.exp(-((z-zz)/.03)**2)*f; p.mix(V(.05,.05,.052),ln*.55); p.h-=ln*.012
    ln=np.exp(-(np.abs(c-.72)*(yl-yt)/.10)**2)*f; p.mix(V(.03,.03,.03),ln*.85)
    # gondola windows, two decks and the bridge
    g=U_('gondola')&st&(N[:,2]<.8); w1=(np.abs(np.mod(y/1.5,1)-.5)<.36)&(np.abs(z+1.35)<.50)&(np.abs(y)<17.4); w2=(np.abs(np.mod(y/1.5+.5,1)-.5)<.33)&(np.abs(z+4.05)<.42)&(np.abs(y)<16.4); br=(y>18.6)&(y<27.3)&(z<-1.4)&(z>-3.9)&(np.abs(np.mod(y/1.3,1)-.5)<.43)&(np.abs(np.mod((z+1.4)/1.25,1)-.5)<.43)
    win=g&(w1|w2|br); p.alb[win]=V(.03,.04,.045); p.rough[win]=.06; p.metal[win]=0; p.h[win]-=.03; lit=win&(rnd(np.floor(y/1.5+np.where(z<-2.7,.5,0))*3+np.floor(z))>.30); p.lit=lit
    p.mix(R_,(U_('gondola')&st&(np.abs(z+2.65)<.16)&(N[:,2]<.8))*.95); hz=U_('gondola')&st&(z<-6.3)&(y<-4)&(y>-15); p.mix(np.where((np.mod((y+X)/1.2,1)<.5)[:,None],V(.55,.40,.05),V(.05,.05,.05)),(hz&((np.abs(y+4.4)<.35)|(np.abs(y+14.6)<.35)|(np.abs(x-1.9)<.3)))*.85)
    gl=(k==LENS)&U_('gen'); p.alb[gl]=V(.9,.28,.05); p.rough[gl]=.5; p.lit=p.lit|gl; p.lit=p.lit|((k==LENS)&(U_('deck')))
    pr=U_('prop')&(k==METAL); r=np.hypot(X,z); p.alb[pr]=(V(.075,.078,.08)*(.8+.5*n)[:,None])[pr]; p.metal[pr]=.4; p.rough[pr]=.42; tp=pr&(r>4.55); p.alb[tp]=hexc(BONE)*.9; p.metal[tp]=0
    e=U_('engine')&st; so=e*ss(3.,1.5,y)*ss(-8,1.5,y)*(z<2.2)*ss(.35,.7,gr); p.mix(V(.04,.037,.034),so*.65); p.mix(R_,(e&(y>3.95)&(y<4.5)&(z<2.6))*.95)
    d=U_('deck')&st&(p.N[:,2]>.7)&(z<1.3)&(x>3.0); p.mix(V(.55,.40,.05),(d&(np.abs(x-3.28)<.08))*.7); b=badge(); 
    tr=U_('turret')&st; p.decal(b,(OFF['turret'],-.3,1.45),(0,1,0),(0,0,1),(.8,.8),tr&(p.N[:,0]>.7)&(x>1.5)); p.decal(b,(OFF['turret'],-.3,1.45),(0,-1,0),(0,0,1),(.8,.8),tr&(p.N[:,0]<-.7)&(x>1.5))
def emi(p,stem,res):
    """emission mask for lit windows and the generator"""
    m=p.lit; c=np.zeros((len(m),3),F); u=np.round(p.P[:,0]/220.).astype(int); c[m]=V(1.,.72,.36); g=m&(u==UN.index('gen')); c[g]=V(1.,.30,.06); im=p.image(c); im=cv2.GaussianBlur(im,(0,0),1.2); im=(np.clip(im,0,1)*255).astype(np.uint8)[::-1]; cv2.imwrite(f'{stem}_emi.png',cv2.resize(im,(res,res),interpolation=cv2.INTER_AREA)[...,::-1])
def paint():
    for nm in('airfore','airaft'): m=upsample(dict(np.load(f'{WK}/{nm}.npz')),4096); p=Paint(m,4096); print('px',nm,p.px); paint_hull(p); p.save(f'{WK}/{nm}',1.,size=2048,ao_in_alb=.0); log('painted',nm)
    m=upsample(dict(np.load(f'{WK}/airparts.npz')),4096); p=Paint(m,4096); print('px parts',p.px); paint_parts(p); p.save(f'{WK}/airparts',1.,size=2048,ao_in_alb=.5); emi(p,f'{WK}/airparts',1024); log('painted parts')
# --------------------------------------------------------------------------------------------- assembly
ENG=[(1,24.),(-1,24.),(1,-30.),(-1,-30.)]; EA=112
def assemble():
    reset(); obs=[]
    for nm in('airfore','airaft','airparts'):
        with bpy.data.libraries.load(f'{WK}/{nm}.blend') as (a,b): b.objects=['hull']
        o=b.objects[0]; bpy.context.scene.collection.objects.link(o); o.name=nm; o.data.materials.clear(); mt=pbr_material({'airfore':'trup_a','airaft':'trup_b','airparts':'dily'}[nm],f'{WK}/{nm}'); o.data.materials.append(mt); obs.append(o)
    nt=mt.node_tree; b=nt.nodes['Principled BSDF']; n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(f'{WK}/airparts_emi.png'); u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='atlas'; nt.links.new(u.outputs[0],n.inputs[0]); nt.links.new(n.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=2.5
    H=[]
    for o in obs[:2]:
        for a in [a.name for a in o.data.attributes if a.name in('obj',)]: o.data.attributes.remove(o.data.attributes[a])
        q=dup(o,Matrix.Scale(-1,4,(1,0,0))); q.data.flip_normals(); H+=[o,q]
    U={}
    for i,nm in enumerate(UN): o=obs[2]; U[nm]=split_faces(o,getattr_(o,'obj')==i,nm); U[nm].data.transform(T(-OFF[nm],0,0))
    bpy.data.objects.remove(obs[2]); body=H[:]; mir=Matrix.Scale(-1,4,(1,0,0)); nodes=[]; es=[]
    def put(nm,M,mirror=False):
        q=dup(U[nm],M); (M.determinant()<0) and q.data.flip_normals(); body.append(q); return q
    G=T(0,18,-hr(18)-.2); put('gondola',G); put('gondola',G@mir)
    D=T(0,2,hr(2)-.35); put('deck',D); put('deck',D@mir); put('bow',Matrix())
    M=T(0,-30,hr(-30)-.6); put('radar',T(0,-39,hr(-39)-.5)); hp=[]
    for i,(s,y) in enumerate(ENG):
        a=math.radians(EA); r=hr(y)+7.4; c=Vector((s*math.sin(a)*r,y,math.cos(a)*r)); Q=T(*c)@R(-s*(180-EA) if True else 0,'Y'); put('engine',Q); hp.append(c)
        pr=bpy.data.objects.new(f'Propeller_{i+1}',U['prop'].data); bpy.context.scene.collection.objects.link(pr); pr.matrix_world=T(*(Q@Vector((0,6.15,0)))); nodes.append(pr)
    put('gen',T(0,-46,-hr(-46)-3.9)); hp+=[Vector((0,-39,hr(-39)+4.8)),Vector((0,-46,-hr(-46)-3.9))]
    for a in(0,90,180,270): y=-66.; put('fin',R(a,'Y')@T(0,y,hr(y)-1.2))
    for s in(-1,1):
        for y in(44.,10.,-20.): a=math.radians(100); r=hr(y)+1.6; put('pods',T(s*math.sin(a)*r,y,math.cos(a)*r)@R(-s*80,'Y'))
    TU=[(0,46,0,0),(0,-52,0,180),(66,30,1,0),(-66,30,1,0),(66,-8,1,180),(-66,-8,1,180),(180,52,1,0),(180,-22,1,180)]  # angle from the top, station, -, yaw
    for i,(a,y,_,yaw) in enumerate(TU):
        r=hr(y)+.25; M=R(a,'Y')@T(0,y,r)@R(yaw,'Z'); q=bpy.data.objects.new(f'Turret_{i+1}',U['turret'].data); bpy.context.scene.collection.objects.link(q); q.matrix_world=M; nodes.append(q)
    for i,c in enumerate(hp): es.append(empty(f'Hardpoint_{i+1}',c))
    for i,(s,y) in enumerate(ENG): es.append(empty(f'Exhaust_{i+1}',hp[i]+Vector((0,-2,0))))
    for u in U.values():
        if u.users_collection: bpy.data.objects.remove(u)
    B=join(body,'Body'); B.data.validate(); print('body',tris(B)); return [B]+nodes,es
def export_():
    al,es=assemble(); finish_export('airship',al,es,lodt=3900,dims=dict(length=176.,span=44.,height=45.),q=88)
def main(st):
    if 'geo' in st: geo()
    if 'paint' in st: paint()
    if 'export' in st: export_()
