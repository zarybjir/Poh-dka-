"""DHC-2 „Ledňáček“: obojživelný letoun na plovácích. Předloha "Seaplane" (Amvall.Vall, CC-BY 4.0): tvar zůstává, nově prosklená
kabina s vnitřkem a budíky, oddělená kormidla, klapky, vrtule, zatahovací kola a pilot, nové textury. usage: python ledna.py [geo] [paint] [export]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build import *
from aircraft import WK, lod, log
from liveries import *
from bake import *
ID='ledna'; A3=np.array; SC=.0106
CG=(0,1.95,.95)             # těžiště v souřadnicích předlohy (po otočení nosem vpřed)
EYE=(-.27,2.16,1.93)
HULL,PROP,INT,PIL,TYRE,EXH,DET=range(7)
OB=['Body','Propeller','AileronL','AileronR','FlapL','FlapR','Elevator','Rudder','KolaPL','KolaPR','KolaZL','KolaZR','Pilot']
CUTS=[('AileronR',(3.56,1.605,2.22),(6.52,1.545,2.33)),('AileronL',(-6.52,1.545,2.33),(-3.56,1.605,2.22)),('FlapR',(.70,1.655,2.1),(3.52,1.605,2.22)),('FlapL',(-3.52,1.605,2.22),(-.70,1.655,2.1)),
 ('ElevatorR',(.13,-3.985,1.18),(2.42,-3.985,1.18)),('ElevatorL',(-2.42,-3.985,1.18),(-.13,-3.985,1.18))]
RUD=((0,-3.845,1.47),(0,-3.845,3.6))
HZP=(5.235,-.86); HZZ=(1.78,-1.55)   # osa předních kol; střed zadních

def dark(o,fc):
    """skla poznaná podle tmavé barvy v textuře předlohy a podle polohy"""
    im=next(n.image for n in o.data.materials[[m.name for m in o.data.materials].index('phongE1SG')].node_tree.nodes if n.type=='TEX_IMAGE' and n.outputs[0].links and n.outputs[0].links[0].to_socket.name=='Base Color')
    W_,H=im.size; a=np.empty(W_*H*4,np.float32); im.pixels.foreach_get(a); a=a.reshape(H,W_,4)[...,:3]
    uv=np.empty(len(o.data.loops)*2,np.float32); o.data.uv_layers['src'].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); ls,lt,mi,lv,fid=faces(o)
    c=np.stack([np.bincount(fid,weights=uv[:,k])/lt for k in(0,1)],1); px=a[np.clip((c[:,1]%1*H).astype(int),0,H-1),np.clip((c[:,0]%1*W_).astype(int),0,W_-1)]
    ce=centroid(o); N=nrm(o); m=(fc==0)&(px.max(1)<.32)&(np.abs(N[:,0])>.6)&(np.abs(ce[:,0])>.4)&(ce[:,1]>-.3)&(ce[:,1]<2.9)&(ce[:,2]>1.6)
    keep=np.zeros(len(m),bool)     # jen souvislé plochy oken, ne tečky kolem
    for y0,y1 in((.25,.80),(2.05,2.70)): q=m&(ce[:,1]>y0)&(ce[:,1]<y1); keep|=q
    y,z=ce[:,1],ce[:,2]; return keep|(fc==0)&(np.abs(N[:,0])>.6)&(y>2.42)&(z>1.67)&((y-2.42)/.38+(z-1.67)/.42<1)   # trojúhelníkové okénko má pod sklem ještě plech
def nrm(o): N=np.empty(len(o.data.polygons)*3,np.float32); o.data.polygons.foreach_get('normal',N); return N.reshape(-1,3)
def mk(o,obj,part): attr(o,'part',part); attr(o,'obj',obj); return o
def paintm(o,col,rough=.7,metal=0.): o.data.materials.clear(); o.data.materials.append(simple_mat('i_%02x%02x%02x_%d_%d'%(*[int(c*255) for c in col],int(rough*100),int(metal*100)),lin(col),rough,metal)); return o

def person():
    """pilot v bundě s čepicí a sluchátky"""
    x,y,z=EYE; L=[]; add=lambda o,c,r=.85,m=0.: L.append(paintm(o,c,r,m))
    skin=(.74,.55,.44); jac=(.16,.24,.27); cap=(.72,.36,.12); jean=(.17,.20,.27); dk=(.04,.04,.045)
    add(sphere((x,y-.055,z+.005),.098,24,16,(.86,1.0,1.18)),skin,.6); add(sphere((x,y-.065,z+.055),.106,24,14,(.90,1.03,.82)),cap,.9); add(box((x,y+.075,z+.065),(.135,.11,.010),.004,2,(-.18,0,0)),cap,.9)
    add(sphere((x,y+.038,z-.022),.018,10,8,(.7,1.1,1.)),skin,.6); add(box((x,y+.030,z+.004),(.135,.02,.034),.008,2),dk,.12)
    for s in(-1,1):
        add(cyl((x+s*.088,y-.06,z-.005),(x+s*.118,y-.06,z-.005),.040,.034,16),dk,.5)
        add(sphere((x+s*.18,y-.10,z-.26),.088,14,10),jac); add(cyl((x+s*.195,y-.09,z-.27),(x+s*.235,y+.05,z-.50),.062,.050,12),jac); add(cyl((x+s*.235,y+.05,z-.50),(x+s*.12,y+.36,z-.44),.050,.036,12),jac); add(sphere((x+s*.115,y+.385,z-.435),.042,12,8,(.8,1.1,1.1)),skin,.6)
        add(cyl((x+s*.09,y-.06,z-.72),(x+s*.12,y+.38,z-.70),.085,.066,12),jean); add(cyl((x+s*.12,y+.38,z-.70),(x+s*.12,y+.52,z-1.08),.062,.05,12),jean); add(box((x+s*.12,y+.58,z-1.12),(.10,.27,.09),.03,2),dk)
    add(cyl((x,y-.065,z-.09),(x,y-.075,z-.18),.052,.06,14),skin,.6); add(cyl((x,y-.075,z-.15),(x,y-.08,z-.20),.075,.09,14),jac); add(box((x,y-.09,z-.42),(.37,.22,.50),.09,4),jac)
    o=join(L,'pilot'); o.data.uv_layers[0].name='src'; return mk(o,OB.index('Pilot'),PIL)

def cabin(src):
    """vnitřek: obložení (odsazená kopie trupu), podlaha, přepážka, sedadla, palubní deska a řízení"""
    ce=centroid(src); m=(np.abs(ce[:,0])<.72)&(ce[:,1]>-.62)&(ce[:,1]<3.12)&(ce[:,2]>.55)&(ce[:,2]<2.52)&(getattr_(src,'cid')==0)
    w=src.copy(); w.data=src.data.copy(); bpy.context.scene.collection.objects.link(w)
    bm=bmesh.new(); bm.from_mesh(w.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in np.nonzero(~m)[0]],context='FACES'); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); bm.normal_update()
    for v in bm.verts: v.co-=v.normal*.022
    bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.to_mesh(w.data); bm.free(); decimate(w,2600); L=[paintm(w,(.46,.47,.45),.8)]; add=lambda o,c,r=.7,mm=0.: L.append(paintm(o,c,r,mm))
    lea=(.30,.17,.10); blk=(.045,.046,.05); alu=(.62,.63,.64)
    add(box((0,1.35,.80),(.84,3.1,.03),.004,1),(.13,.13,.14),.9); add(box((0,-.40,1.32),(.80,.04,.96),.01,1),(.40,.41,.40),.85)
    for sx,sy in((-.27,2.02),(.27,2.02),(-.27,1.02),(.27,1.02)):
        add(box((sx,sy+.06,1.16),(.44,.46,.13),.045,3),lea,.55); add(box((sx,sy-.17,1.45),(.42,.11,.56),.045,3,(.16,0,0)),lea,.55); add(box((sx,sy-.225,1.80),(.24,.08,.15),.03,3,(.12,0,0)),lea,.55); add(box((sx,sy+.04,.97),(.34,.36,.28),.01,1),blk,.6)
    # palubní deska s krytem, střední panel, páky
    add(box((0,3.00,1.625),(1.10,.10,.40),.015,2),blk,.55); add(box((0,2.955,1.845),(1.14,.24,.035),.016,3,(-.10,0,0)),(.05,.05,.052),.95); add(box((0,2.98,1.30),(.30,.16,.42),.02,2),(.09,.09,.095),.6)
    for k,(dx,c) in enumerate(((-.06,(.06,.06,.06)),(0,(.62,.10,.08)),(.06,(.10,.25,.52)))): add(cyl((dx,2.93,1.47),(dx,2.82,1.53),.006,seg=8),alu,.3,1.); add(sphere((dx,2.81,1.535),.019,12,8),c,.4)
    for sx in(-.27,.27):
        add(cyl((sx,2.95,1.50),(sx,2.63,1.50),.013,seg=10),alu,.35,1.); a=np.linspace(math.radians(-55),math.radians(235),17); P=[(sx+.13*math.cos(t),2.62,1.50-.10*math.sin(t)) for t in a]
        for p,q in zip(P[:-1],P[1:]): add(cyl(p,q,.013,seg=8,caps=False),blk,.5)
        add(box((sx,2.62,1.50),(.22,.022,.036),.008,2),blk,.5)
    for i in range(5):
        for j in range(3): add(box((.17+.085*i,2.944,1.72-.09*j),(.070,.012,.070),.004,1) if i<4 or j else box((.51,2.944,1.72),(.04,.012,.05),.004,1),(.10,.10,.105) if (i+j)%3 else (.16,.17,.18),.4)
    add(box((0,2.945,1.73),(.10,.014,.11),.004,1),(.02,.03,.035),.15); add(box((0,2.945,1.60),(.11,.014,.09),.004,1),(.08,.08,.085),.4)
    # výbava vzadu: bedna na náčiní a pouzdro s pruty
    add(box((.22,.20,.98),(.46,.34,.30),.03,2),(.20,.33,.24),.6); add(box((.22,.20,1.145),(.40,.05,.025),.008,1),blk,.5); [add(cyl((-.30+.05*i,-.34,.95),(-.34+.05*i,.70,1.0),.017,seg=10),(.25,.27,.20),.8) for i in range(3)]
    o=join(L,'kabina'); o.data.uv_layers[0].name='src'; return mk(o,0,INT)

def geo():
    reset(); o,_=load('446509f0',180,SC); weld(o,1e-5); fc,t=comps(o); n=len(t['tri']); C=[(t['lo'][i],t['hi'][i],(t['lo'][i]+t['hi'][i])/2,t['tri'][i]) for i in range(n)]
    gl=np.isin(fc,[i for i in range(n) if i and t['tri'][i]<200 and .4<C[i][1][1]+.6 and -.6<C[i][2][1]<3.1 and any(np.allclose([abs(C[i][2][0]),*C[i][2][1:]],q,atol=.05) for q in((.505,-.12,1.78),(.64,1.76,1.74),(.615,2.61,1.88)))]); big=[i for i in range(n) if i and 2.5<C[i][2][1]<3. and C[i][1][0]-C[i][0][0]>1. and C[i][2][2]>1.9]; print('čelní sklo',big,[C[i][3] for i in big]); gl|=np.isin(fc,big)|dark(o,fc)
    kind=np.zeros(n,int); obj=np.zeros(n,int); reg=np.zeros(n,int)
    for i,(lo,hi,c,tr) in enumerate(C):
        x=abs(c[0]); r=math.hypot(c[0],c[2]-1.272)
        if i==0: continue
        if 1.1<x<1.8 and c[2]<-.62 and c[1]>4.85 and hi[1]-lo[1]<1.: obj[i]=OB.index('KolaPR' if c[0]>0 else 'KolaPL'); kind[i]=TYRE if tr==780 else DET
        elif 1.1<x<1.8 and c[2]<-1.25 and 1.4<c[1]<2.1 and hi[1]-lo[1]<1.: obj[i]=OB.index('KolaZR' if c[0]>0 else 'KolaZL'); kind[i]=TYRE if tr==780 else DET
        elif c[1]>4.33 and x<.12 and hi[0]-lo[0]<.4 and .1<c[2]<2.5: obj[i]=1; kind[i]=PROP
        elif 3.85<c[1]<4.33 and r<.55 and hi[0]-lo[0]<1.: kind[i]=DET
    print({OB[k]:int((obj==k).sum()) for k in set(obj)}); attr(o,'part',kind[fc]); attr(o,'obj',obj[fc]); attr(o,'cid',fc)
    g=split_faces(o,gl,'Glass'); k=getattr_(o,'part'); D=split_faces(o,k==DET,'det'); T_=split_faces(o,k[~(k==DET)]==TYRE,'tyr'); k=getattr_(o,'part'); P=split_faces(o,k==PROP,'prop'); log('části',tris(o),tris(D),tris(T_),tris(P),tris(g))
    cab=cabin(o); decimate(D,13000); decimate(T_,3800); decimate(P,1700)
    parts=[]
    for nm,p0,p1 in CUTS: q=cut(o,p0,p1,nm,'z',hmax=.30); mk(q,OB.index(nm.rstrip('LR') if nm.startswith('Elev') else nm),0); parts.append(q); log(nm,tris(q))
    S=split_faces(o,getattr_(o,'cid')!=0,'drobne'); fl=np.isin(getattr_(S,'cid'),[i for i in range(n) if C[i][1][1]-C[i][0][1]>5]); F_=split_faces(S,fl,'plovaky'); 
    fin=[i for i in range(n) if i and C[i][1][2]>3. and C[i][3]>500]; V=split_faces(S,np.isin(getattr_(S,'cid'),fin),'kyl'); q=cut(V,*RUD,'Rud','x',hmax=.16); mk(q,OB.index('Rudder'),0); parts+=[q,V]; log('směrovka',tris(q))
    decimate(o,24000); decimate(S,15000); decimate(F_,4600)
    pl=person(); o=join([o,S,F_,D,T_,P,cab,pl]+parts,'hull'); smooth(o,38); smooth(g,50); print('tris',tris(o),tris(g))
    k=getattr_(o,'part'); w=np.ones(len(k),np.float32); w[k==INT]=.6; w[k==DET]=.6; w[k==TYRE]=.7; w[k==PIL]=.7; res=4096; unwrap(o,res,6,weights=w); log('uv'); bpy.context.view_layer.update(); mp={}
    for kd,sm in(('pos',1),('nrm',1),('part',1),('mat',1),('color',2),('point',1)): mp[kd]=bake(o,kd,2048,sm)[...,:4 if kd=='pos' else 3 if kd in('nrm','color') else 1].astype(np.float32); log('bake',kd)
    a=bake(o,'ao',1024,20)[...,0]; a=cv2.bilateralFilter(a,5,.15,3); mp['ao']=cv2.resize(a,(2048,2048),interpolation=cv2.INTER_LINEAR)[...,None]; np.savez(f'{WK}/{ID}.npz',**mp); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{ID}.blend'); log('hotovo')

def scheme(p):
    """modrozelený hřbet, bílá linka, oranžové břicho; plováky bílé s protiskluzovou palubou"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    def reg(P,N):
        x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; r=np.zeros(len(P),np.int8); r[(z>1.95)&(x>.66)&(y>.9)&(y<3.2)]=1; r[(y<-3.3)&(x>.20)&(z>1.0)&(z<1.32)]=2; r[(z>1.42)&(x<.12)&(y<-1.7)]=3; r[(z<-.40)]=4; r[(z<.42)&(z>=-.40)&(x>.35)|(z<2.35)&(z>.4)&(x>.70)&(y>1.7)&(y<2.4)&(np.abs(N[:,1])>.0)&(z<2.12+.03*x-.10)]=5; return r
    s=Skin(p,reg,44); h=s.hull; T=hexc('0d6379'); O=hexc('dd6f22'); W=hexc('e9e7df'); K=hexc('17191c'); p.alb[h]=W; f=(s.reg==0); fin=s.reg==3
    c=1.22+.045*np.clip(y-2.6,0,3)-.02*np.clip(-y,0,9)-.10*ss(3.2,4.3,y); d=z-c
    p.mix(T,ss(-.005,.005,d)*f); p.mix(W,ss(.005,-.005,d)*ss(-.005,.005,d+.060)*f); p.mix(O,ss(.005,-.005,d+.060)*f)
    p.mix(T,fin*1.); q=z-.55*(y+4.2); p.mix(O,(fin&(q>2.72))*1.); p.mix(W,(fin&(q>2.62)&(q<=2.72))*1.)
    p.mix(K,(f&(z>1.70-.0*(y))&(y>3.08)&(y<4.4)&(x<.40)&(N[:,2]>.45))*.97)
    up=N[:,2]>0; w1=s.reg==1; p.mix(T,(w1&up)*1.); p.mix(O,(w1&(x>5.55))*1.); p.mix(W,(w1&(x>5.38)&(x<=5.55))*1.); p.mix(T,(w1&~up&(x>5.26)&(x<=5.38))*1.); w2=s.reg==2; p.mix(T,(w2&up)*1.); p.mix(O,(w2&(x>1.72))*1.); p.mix(W,(w2&(x>1.63)&(x<=1.72))*1.)
    fl=s.reg==4; p.mix(T,(fl&(z>-.86)&(z<-.74)&(np.abs(N[:,0])>.5))*1.); p.mix(O,(fl&(z>-.90)&(z<-.875)&(np.abs(N[:,0])>.5))*1.); deck=fl&(N[:,2]>.55)&(z>-.72); p.mix(hexc('24272a'),deck*.96); p.mix(O,(fl&(y>4.62)&(y<4.80)&~deck)*1.)
    st=s.reg==5; p.alb[st]=hexc('b9bcbd')
    s.wing(1,0,(.14,.42),(.95,.62)); s.wing(2,0,(.3,),(.55,.5)); s.wing(3,2,(.35,),(.45,.5)); s.fuselage([-3.6,-2.9,-2.2,-1.5,-.8,-.1,1.2,3.05,3.5,3.92],[45,100,140])
    q=fl&~deck; dd=np.abs(((y+.3)/.62)%1-.5)*.62; dd=.31-dd; s.d[q]=np.minimum(s.d[q],dd[q]); s.rv[q]=np.minimum(s.rv[q],np.hypot(np.abs(dd[q]-.02),np.abs((z[q]/.05)%1-.5)*.05)); s.cell[q]=np.floor((y[q]+.3)/.62+.5).astype(int)*31+5
    for a,b in((CUTS[0][1:]),(CUTS[2][1:]),(CUTS[4][1:])):
        for sg in(1,-1): s.cutline((sg*a[0],a[1],0),(sg*b[0],b[1],0)) if sg>0 else s.cutline((-b[0],b[1],0),(-a[0],a[1],0))
    s.d[fin]=np.minimum(s.d[fin],np.abs(y[fin]+3.845)*.5)
    for sg in(-1,1): s.hatch(f&(N[:,0]*sg>.4),-1.35,1.25,.17,.14,(1,2)); s.hatch(f&(N[:,0]*sg>.4),3.35,1.05,.2,.14,(1,2)); s.hatch(w1&up,sg*2.4,2.1,.16,.12); s.hatch(w1&~up,sg*4.3,2.2,.14,.12); [s.hatch(deck,sg*1.43,yy,.14,.20) for yy in(3.9,2.4,.4)]
    side(p,s,text('OK-RYB',W,300),-1.75,1.43,.86); side(p,s,emblem(ring='dd6f22',field='f4f1e8',peak='0d6379'),-.62,1.36,.42); side(p,s,text('LEDŇÁČEK',W,220),3.52,1.36,.62); topd(p,s,text('OK-RYB',W,300),-3.4,1.95,1.9,1); topd(p,s,text('OK-RYB',K,300),3.4,2.0,1.9,-1)
    s.finish(dirt=.40,tint=.03,wave=.0008,chip=.55,rough=.30,gloss_var=.08,streak=.28,line_dark=.40,rivet=.7)
    wl=fl*ss(-.98,-1.10,z)*(.35+.5*s.n1); p.mix(A(.36,.34,.27),wl*.55*(~deck)); p.rough+=wl*.25; n=fbm(P,(130,130,130),2,9); p.rough[deck]=.92; p.h[deck]+=.0009*n[deck]; p.metal[st]=.85; p.rough[st]=np.clip(.36+.2*(s.n1[st]-.5),.2,.8)
    p.mix(A(.05,.05,.05),(f&(y>4.0)&(np.hypot(P[:,0],z-1.27)<.50)&(N[:,1]<.2)&(p.ao<.5))*.7)
    for sg in(-1,1): s.soot((0,3.45,.84),3.6,.07,.55,f&(P[:,0]*sg>0),spread=.05,drop=.02)
    common(p,s,ID); k=p.part==2; p.alb[k]=np.clip(p.src[k]*(.86+.28*fbm(P,9,3,8)[k])[:,None],.015,1); ln=p.src[k].mean(1); p.rough[k]=np.where(ln<.08,.62,.78); props(p,1.272,1.29,tip=(.86,.44,.13),blade=(.07,.072,.078),spin=(hexc('c9c7bf'),.17),rough=.36,tipw=.12)
    k=p.part==6; p.alb[k]=A(.24,.245,.25)*(.55+.9*fbm(P,9,3,8)[k])[:,None]

def final():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/{ID}.blend'); o=bpy.data.objects['hull']; g=bpy.data.objects['Glass']; cg=Vector(CG)
    o.data.materials.clear(); o.data.materials.append(pbr_material(ID,f'{WK}/{ID}')); g.data.materials.clear(); g.data.materials.append(glass_material()); out={}
    for i in range(len(OB)-1,0,-1):
        ob=getattr_(o,'obj')
        if (ob==i).any(): out[OB[i]]=split_faces(o,ob==i,OB[i])
    out['Body']=o; o.name='Body'; out['Glass']=g
    for q in out.values(): q.data.transform(Matrix.Translation(-cg))
    def hz(q,p,tol=.15): v=arr(q); m=(np.abs(v[:,0]-p.x)<tol)&(np.abs(v[:,1]-p.y)<.04); return float((v[m,2].min()+v[m,2].max())/2) if m.any() else p.z
    for nm,a,b in CUTS[:4]:
        q=out[nm]; p0,p1=Vector(a)-cg,Vector(b)-cg; p0.z=hz(q,p0); p1.z=hz(q,p1); pivot(q,(p0+p1)/2,xaxis=p1-p0); print(nm,p0,p1)
    q=out['Elevator']; pivot(q,(0,-3.985-cg.y,hz(q,Vector((1.,-3.985,1.18))-cg,.4)),xaxis=(1,0,0)); pivot(out['Rudder'],(Vector(RUD[0])+Vector(RUD[1]))/2-cg,zaxis=(0,0,1))
    v=arr(out['Propeller']); m=np.hypot(v[:,0],v[:,2]-(1.272-cg.z))>.6; pivot(out['Propeller'],(0,float(np.median(v[m,1])),1.272-cg.z))
    for s,l in((1,'R'),(-1,'L')): pivot(out['KolaP'+l],(s*1.51,HZP[0]-cg.y,HZP[1]-cg.z)); pivot(out['KolaZ'+l],(s*1.51,HZZ[0]-cg.y,HZZ[1]-cg.z))
    v=arr(o); tip=v[np.argmax(v[:,0])]; E=lambda n,p: empty(n,Vector(p)-cg); es=[empty('WingtipR',tip),empty('WingtipL',(-tip[0],tip[1],tip[2])),E('CockpitCam',(EYE[0],EYE[1]+.04,EYE[2]+.01)),E('Exhaust_1',(.33,3.45,.70)),E('Exhaust_2',(-.33,3.45,.70)),
      E('PlovakR',(1.51,2.0,-1.45)),E('PlovakL',(-1.51,2.0,-1.45)),E('PlovakPR',(1.51,4.9,-1.05)),E('PlovakPL',(-1.51,4.9,-1.05)),E('PlovakZR',(1.42,-1.6,-.84)),E('PlovakZL',(-1.42,-1.6,-.84)),E('Paluba',(-1.51,2.7,-.55))]
    for q in out.values(): finish_uvs(q)
    al=list(out.values()); T=sum(tris(q) for q in al); print('TRIS',T); path=f'{OUT}/aircraft/{ID}.glb'; export(path,al+es,92); report(path)
    v=np.concatenate([arr(q)@np.array(q.matrix_world)[:3,:3].T+np.array(q.matrix_world)[:3,3] for q in al]); dim=v.max(0)-v.min(0); print('meze',v.min(0),v.max(0))
    for e in es: bpy.data.objects.remove(e)
    pr=out.pop('Propeller'); gl=out.pop('Glass'); b=join([out['Body']]+[q for k,q in out.items() if k!='Body'],'Body'); b.parent=None
    for im in bpy.data.images:
        if im.name.startswith(ID): im.scale(512,512) if im.name.endswith('_col') else im.scale(256,256)
    lod(b,4200,.35); lod(gl,220); lod(pr,420); path=f'{OUT}/aircraft/{ID}_lod1.glb'; export(path,[b,gl,pr],85); t1=report(path); json.dump(dict(tris=T,length=round(float(dim[1]),2),span=round(float(dim[0]),2),height=round(float(dim[2]),2),lodtris=t1),open(f'{WK}/{ID}.json','w'))
if __name__=='__main__':
    st=sys.argv[1:] or ['geo','paint','export']
    if 'geo' in st: geo()
    if 'paint' in st: SCHEMES[ID]=scheme; run(ID,WK,dict(res=4096))
    if 'export' in st: final()
