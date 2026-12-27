"""Rorýs: vlastní návrh extrémně rychlého letounu. Vztlakový trup, dopředu šípová otočná křídla, prstencový motor, dva laserové kanony.
usage: python rorys.py [geo] [paint] [export]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build import *
from aircraft import log
from paint import *
from liveries import Skin, upsample, A as V, side, topd
from procedural import Kit, lathe, poly, tube, xf, dup, T, R, bake_all
from scipy.interpolate import PchipInterpolator
WK=W+'/work'; F=np.float32; ID='rorys'
# třídy povrchu pro lakování
HULL,HEAT,STEEL,GLOW,DARK,CREW,COPPER,TYRE=0,1,2,3,4,5,6,7
OB=['Body','WingL','WingR','ElevatorL','ElevatorR']
PIV=(1.55,-.90,.02)                       # čep křídla
# y, polovina šířky, vršek, spodek, tvar průřezu
ST=np.array([(6.62,.03,-.02,-.06,2.),(6.50,.17,.045,-.12,2.1),(6.1,.36,.13,-.20,2.2),(5.4,.58,.23,-.30,2.3),(4.4,.80,.35,-.41,2.4),(3.3,.96,.47,-.52,2.5),(2.0,1.07,.58,-.63,2.55),(.6,1.14,.65,-.72,2.6),(-.9,1.12,.66,-.76,2.6),(-2.3,1.0,.60,-.72,2.5),(-3.4,.80,.47,-.58,2.3),(-4.4,.52,.27,-.38,2.1),(-5.3,.22,.07,-.18,2.),(-5.75,.02,-.04,-.07,2.)])
S_=[PchipInterpolator(ST[::-1,0],ST[::-1,k]) for k in range(1,5)]
def mesh(v,f,n):
    me=bpy.data.meshes.new(n); me.from_pydata([tuple(map(float,p)) for p in v],[],f); o=bpy.data.objects.new(n,me); bpy.context.scene.collection.objects.link(o)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); return o
def grid(rows,n,closed=True):
    v=[p for r in rows for p in r]; m=len(rows[0]); f=[(i*m+k,i*m+(k+1)%m,(i+1)*m+(k+1)%m,(i+1)*m+k) for i in range(len(rows)-1) for k in range(m if closed else m-1)]
    if closed: f+= [tuple(range(m))[::-1],tuple((len(rows)-1)*m+k for k in range(m))]
    return mesh(v,f,n)
def fuselage(ns=120,na=72,S_=S_,y0=6.62,L=12.37):
    y=y0-(1-np.cos(np.linspace(0,np.pi,ns)))/2*L; a=np.linspace(0,2*np.pi,na,endpoint=False); rows=[]
    for q in y:
        w,zt,zb,n=[float(s(q)) for s in S_]; c,s=np.cos(a),np.sin(a); zc=zb+(zt-zb)*.44; x=w*np.sign(c)*np.abs(c)**(2/n); z=np.sign(s)*np.abs(s)**(2/n); z=np.where(z>0,zc+z*(zt-zc),zc+z*(zc-zb)); rows.append(np.stack([x,np.full(na,q),z],-1))
    return grid(rows,'fus')
def foil(sec,n=15,name='w'):
    """sec: [x, náběžná hrana y, odtoková hrana y, z, tloušťka v metrech]"""
    t=(1-np.cos(np.linspace(0,np.pi,n)))/2; h=5*(.2969*np.sqrt(t)-.126*t-.3516*t**2+.2843*t**3-.1015*t**4); h=h/h.max()*.5+.012*t; rows=[]
    for x,le,te,z,th in sec:
        up=np.stack([np.full(n,x),le+(te-le)*t,z+h*th],-1); lo=np.stack([np.full(n,x),le+(te-le)*t,z-h*th],-1)[1:-1][::-1]; rows.append(np.concatenate([up,lo]))
    return grid(rows,name)
def smoothsec(sec,k=14):
    s=np.array(sec,float); u=np.linspace(s[0,0],s[-1,0],k); return np.stack([u]+[PchipInterpolator(s[:,0],s[:,i])(u) for i in range(1,5)],-1)
def cutter(o,c):
    m=o.modifiers.new('b','BOOLEAN'); m.operation='DIFFERENCE'; m.object=c; m.solver='EXACT'; sel([o]); bpy.ops.object.modifier_apply(modifier='b'); bpy.data.objects.remove(c)
def mirror(o): n=dup(o,Matrix.Scale(-1,4,(1,0,0))); recalc(n); return n
def canopy(top=None):
    """slzový překryt; vrací sklo a dolní obrys"""
    y0,y1=1.18,4.35; ns,na=40,25; rows=[]
    for i in range(ns):
        q=i/(ns-1); y=y1+(y0-y1)*q; e=math.sin(math.pi*q**.80)**.62 if 0<q<1 else 0.; w=.50*e; b=float((top or S_[1])(y))-.035; h=.50*e*(.80+.32*q); a=np.linspace(0,np.pi,na)
        zz=b-.10*(np.abs(np.cos(a))*w/1.05)**2*1.6; rows.append(np.stack([w*np.cos(a),np.full(na,y),zz+np.sin(a)**.92*h],-1))
    g=grid(rows,'Glass',False); return g,[tuple(r[0]) for r in rows],[tuple(r[-1]) for r in rows],rows
def cockpit(k,r0,r1,rows):
    # vnitřek kabiny: vana, křeslo, palubní deska
    tub=box((0,2.75,.10),(.735,2.14,.62),.11,3); bm=bmesh.new(); bm.from_mesh(tub.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_center_median().z>.38],context='FACES'); bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.to_mesh(tub.data); bm.free(); k.add(tub,DARK)
    k.add(box((0,3.42,.44),(.66,.30,.20),.05,3,(math.radians(-14),0,0)),DARK); k.add(box((0,3.30,.40),(.60,.05,.22),.02,2,(math.radians(-14),0,0)),STEEL); k.add(box((0,3.55,.545),(.60,.36,.05),.024,3),DARK)
    k.add(box((0,2.02,.28),(.44,.14,.86),.05,3,(math.radians(12),0,0)),DARK); k.add(box((0,2.30,-.10),(.44,.55,.14),.05,3),DARK); k.add(box((0,1.95,.70),(.26,.12,.20),.05,3,(math.radians(10),0,0)),CREW)
    for s in(-1,1): k.add(box((s*.31,2.75,.20),(.11,1.05,.10),.02),STEEL); k.add(cyl((s*.31,2.86,.24),(s*.30,2.90,.36),.018,seg=10),DARK); k.add(sphere((s*.30,2.90,.38),.032,12,8),CREW)
    pi=pilot((0,2.33,.66),True,(.12,.30,.33)); [pi.data.uv_layers.remove(u) for u in list(pi.data.uv_layers)]; pi.data.materials.clear(); attr(pi,'part',CREW); k.u['Body'].append(pi)
    for r in(r0,r1): k.add(tube([(p[0]*1.012,p[1],p[2]+.004) for p in r[::2]],.021,8),STEEL)
    arch=[tuple(p) for p in rows[int(len(rows)*.40)]]; k.add(tube([(p[0]*1.006,p[1],p[2]+.004) for p in arch],.019,8),STEEL)
def geo():
    reset(); k=Kit(); k.unit('Body')
    fu=fuselage(); g,r0,r1,rows=canopy()
    # kabina a šachta robota jsou opravdové otvory
    c=box((0,2.75,.42),(.74,2.15,1.25),.12,3); cutter(fu,c); c=box((0,.12,.72),(.60,.98,.62),.05,2); cutter(fu,c); k.add(fu,HULL)
    cockpit(k,r0,r1,rows)
    # šachta robota: rám a kolébka
    for s in(-1,1): k.add(box((s*.315,.12,.655),(.035,1.04,.045),.010),STEEL); k.add(poly([(.62,.60),(-.38,.60),(-.33,.80),(.52,.78)],.022,'x',(s*.345,0,0),.007),HULL)
    for y in(.62,-.38): k.add(box((0,y,.655),(.66,.035,.045),.010),STEEL)
    k.add(box((0,.12,.43),(.58,.96,.03),.01),DARK); [k.add(cyl((-.26,y,.455),(.26,y,.455),.018,seg=10),STEEL) for y in(-.2,.12,.44)]
    # hřbetní žebro za šachtou a lapače
    sp=foil([(-.17,-.45,-3.0,.60,.02),(-.10,-.42,-3.4,.62,.26),(0,-.40,-3.6,.63,.36),(.10,-.42,-3.4,.62,.26),(.17,-.45,-3.0,.60,.02)],13); k.add(sp,HULL)
    # pevný kořen křídla; otočná část se zasouvá dovnitř
    gl=foil(smoothsec([(.62,3.7,-3.7,-.02,.50),(1.15,2.35,-3.35,0,.44),(1.62,1.10,-3.0,.01,.37),(1.98,.42,-2.62,.02,.33),(2.20,.02,-2.25,.02,.27)],12),19)
    gr=mirror(gl); k.add(gl,HULL); k.add(gr,HULL)
    for s in(-1,1):
        k.add(cyl((s*PIV[0],PIV[1],-.182),(s*PIV[0],PIV[1],.222),.17,seg=28),STEEL); k.add(cyl((s*PIV[0],PIV[1],.218),(s*PIV[0],PIV[1],.232),.11,seg=6),COPPER)
        # laserové kanony v lících trupu
        x,z=s*1.02,-.20; ch=lathe([(1.2,.0),(1.35,.10),(1.9,.205),(2.7,.235),(3.5,.20),(3.95,.145),(4.0,.11)],28,c=(x,0,z)); k.add(ch,HULL)
        k.add(lathe([(3.9,.10),(3.95,.108),(4.55,.098),(4.6,.075),(5.55,.066),(5.58,.082),(5.78,.082),(5.80,.066),(5.80,.050),(5.60,.048)],24,c=(x,0,z)),STEEL)
        for i in range(9): k.add(lathe([(4.62+.095*i,.066),(4.625+.095*i,.112-.003*i),(4.645+.095*i,.112-.003*i),(4.65+.095*i,.066)],22,c=(x,0,z)),COPPER)
        k.add(lathe([(5.62,.0),(5.62,.047)],18,c=(x,0,z)),GLOW); k.add(lathe([(4.02,.111),(4.04,.116),(4.10,.116),(4.12,.108)],24,c=(x,0,z)),GLOW)
        for a in(90,210,330): u=math.radians(a); k.add(box((x+math.cos(u)*.092,5.86,z+math.sin(u)*.092),(.020,.26,.034),.006,1,(0,-u,0)),STEEL)
        k.add(tube([(x-s*.06,3.7,z+.17),(x-s*.10,2.9,z+.25),(x-s*.16,2.2,z+.27)],.020,8),COPPER)
        # vstup chlazení na boku
        k.add(poly([(2.2,-.02),(.9,.10),(.9,-.20),(2.1,-.16)],.05,'x',(s*1.135,-.6,.02),.012),DARK)
        k.add(box((s*.52,5.55,-.06),(.012,.34,.05),.004,1,(0,0,s*.30)),DARK)
    # prstencový motor
    k.add(lathe([(-3.30,1.13),(-3.36,1.20),(-3.60,1.285),(-4.1,1.33),(-4.8,1.30),(-5.5,1.18),(-5.62,1.135)],72,c=(0,0,-.05)),HULL)
    inn=lathe([(-3.30,1.13),(-3.38,1.075),(-3.7,1.04),(-4.4,1.03),(-5.0,1.055),(-5.62,1.115)],72,c=(0,0,-.05)); bm=bmesh.new(); bm.from_mesh(inn.data)
    if sum((f.normal.dot(Vector((f.calc_center_median().x,0,f.calc_center_median().z+.05))) for f in bm.faces))>0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bm.to_mesh(inn.data); bm.free(); k.add(inn,HEAT); k.add(lathe([(-5.60,1.138),(-5.60,1.112),(-5.66,1.112),(-5.66,1.138)],72,c=(0,0,-.05)),COPPER)
    k.add(lathe([(-3.31,1.150),(-3.27,1.135),(-3.31,1.112)],72,c=(0,0,-.05)),COPPER)
    n=26 # lopatky statoru, rovnoměrně dokola
    for i in range(n):
        a=360/n*i; b=poly([(-4.05,.42),(-4.30,.42),(-4.38,1.05),(-4.02,1.05)],.022,'x',(0,0,0),.006); xf(b,T(0,0,-.05)@R(a,'Y')@T(0,-4.2,.7)@R(24,'Z')@T(0,4.2,-.7)); k.add(b,HEAT)
    for i in range(48):
        a=360/48*i; b=box((0,-5.30,1.100),(.075,.44,.018),.005,1); xf(b,T(0,0,-.05)@R(a,'Y')); k.add(b,HEAT)
    k.add(lathe([(-4.42,.36),(-4.42,1.03),(-4.44,1.03),(-4.44,.36)],72,c=(0,0,-.05)),GLOW)
    # ploutve na prstenci
    fin=foil(smoothsec([(-.10,-3.55,-5.30,0,.17),(.35,-3.95,-5.45,0,.135),(1.0,-4.62,-5.80,0,.10),(1.62,-5.30,-6.15,0,.07),(1.72,-5.55,-6.12,0,.02)],12),15)
    for s in(-1,1):
        f=dup(fin,T(0,0,-.05)@R(s*33,'Y')@T(0,0,1.29)@R(-90,'Y')); recalc(f); k.add(f,HULL)
        t=Vector((0,-6.02,1.29+1.70)); t.rotate(R(s*33,'Y').to_3x3()); k.add(sphere((t.x,t.y,t.z-.05),.035,12,8,(1,2.2,1)),GLOW)
    bpy.data.objects.remove(fin)
    for a in(0,120,240): b=foil([(.35,-3.75,-4.75,0,.10),(1.10,-3.75,-4.75,0,.10)],11); xf(b,T(0,0,-.05)@R(a,'Y')@R(-90,'Y')); recalc(b); k.add(b,HULL)
    # drobnosti: antény, sání, šachty podvozku
    k.add(poly([(.0,.0),(-.34,.0),(-.30,.20),(-.18,.20)],.016,'x',(0,-.9,-.77),.004),STEEL); k.add(cyl((0,6.55,-.04),(0,7.05,-.05),.014,.006,10),STEEL)
    for s in(-1,1): k.add(box((s*.42,-.2,-.735),(.36,.9,.035),.012,2,(0,s*.08,0)),HULL); k.add(sphere((s*.30,5.0,-.315),.055,14,8),GLOW)
    # křídla
    wing=foil(smoothsec([(1.18,-.42,-1.42,.02,.10),(1.6,.02,-1.82,.02,.135),(2.35,.42,-1.55,.02,.135),(3.5,.93,-.62,.035,.105),(4.7,1.46,.36,.055,.070),(5.45,1.79,.98,.065,.045),(5.62,1.74,1.12,.067,.014)],26),21)
    k.unit('WingR'); k.add(wing,HULL); w2=mirror(wing); k.add(lathe([(-.30,.0),(-.24,.045),(.35,.055),(.62,.0)],14,c=(5.60,1.42,.067)),COPPER)
    k.unit('WingL'); k.add(w2,HULL); k.add(lathe([(-.30,.0),(-.24,.045),(.35,.055),(.62,.0)],14,c=(-5.60,1.42,.067)),COPPER)
    e=foil(smoothsec([(1.02,-3.42,-4.25,.0,.12),(1.45,-3.17,-4.05,.0,.11),(1.86,-2.86,-3.74,.01,.085),(2.0,-2.80,-3.50,.01,.02)],12),17)
    k.unit('ElevatorR'); k.add(e,HULL); e2=mirror(e); k.unit('ElevatorL'); k.add(e2,HULL)
    U=k.join(); [attr(U[n],'obj',i) for i,n in enumerate(OB)]; o=join([U[n] for n in OB],'hull'); print('tris',tris(o))
    g.data.uv_layers.new(name='atlas'); smooth(g,60); w=np.ones(len(o.data.polygons),F); w[np.isin(getattr_(o,'part'),(HEAT,))]=.6; w[getattr_(o,'part')==CREW]=1.5
    bake_all(o,ID,int(os.environ.get('RES','4096')),.7,weights=w,smooth_=32); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{ID}.blend')

def bird(px=512,c='e9e2d0'):
    """znak: silueta rorýse v letu"""
    im=Image.new('RGBA',(px*2,px*2),tuple(int(v*255) for v in hexc(c))+(0,)); d=ImageDraw.Draw(im); q=lambda p:[(x*px*2,y*px*2) for x,y in p]; col=tuple(int(v*255) for v in hexc(c))+(255,)
    def bz(a,b,e,n=30): return [((1-t)**2*a[0]+2*t*(1-t)*b[0]+t*t*e[0],(1-t)**2*a[1]+2*t*(1-t)*b[1]+t*t*e[1]) for t in np.linspace(0,1,n)]
    w=bz((.50,.30),(.72,.22),(.98,.62))+bz((.98,.62),(.74,.40),(.55,.50)); d.polygon(q(w),fill=col); d.polygon(q([(1-x,y) for x,y in w]),fill=col)
    d.polygon(q(bz((.5,.16),(.60,.28),(.54,.58))+[(.62,.86),(.5,.70),(.38,.86)]+bz((.46,.58),(.40,.28),(.5,.16))),fill=col); return np.asarray(im.resize((px,px),Image.LANCZOS)).astype(F)/255
def paint():
    res=int(os.environ.get('RES','4096')); m=dict(np.load(f'{WK}/{ID}.npz')); p=Paint(m,res); print('px',p.px,'texels',len(p.m)); P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; pt=p.part
    rr=np.hypot(P[:,0],z+.05)
    def reg(P,N):
        r=np.zeros(len(P),np.int8); a=np.abs(P[:,0]); ring=(P[:,1]<-3.25)&(np.hypot(P[:,0],P[:,2]+.05)>1.09); fin=(P[:,1]<-3.5)&(np.hypot(P[:,0],P[:,2]+.05)>1.345); r[(a>1.12)&(P[:,1]>-2.6)&(np.abs(P[:,2]-.03)<.27)&(a>2.2)]=1; r[ring]=2; r[fin]=3; return r
    s=Skin(p,reg,17); h=s.hull; TEAL=hexc('0f4148'); GRA=hexc('2b3136'); SAND=hexc('b9ab8c'); COP=hexc('b06a3a'); W_=hexc('e4dcc8'); p.alb[h]=TEAL
    # písková spodní strana s měkkým lomem, grafitový hřbet
    p.mix(SAND,h*ss(.02,-.05,z+.16+.035*np.sin(y*1.3))*(N[:,2]<.25)*(s.reg==0)); p.mix(SAND,h*(s.reg==1)*(N[:,2]<-.2)); p.mix(GRA,h*(s.reg==0)*ss(.43,.40,x+.05*np.clip(y,0,7)-.02)*(N[:,2]>.2)*(y<4.6)); p.mix(GRA,h*(s.reg==2)*1.)
    p.mix(GRA,h*(s.reg==0)*ss(4.95,5.05,y+.9*x))
    # měděné hrany: náběžná hrana křídel, oblouk na trupu, ploutve
    e=y-(-.62+.442*(x-1.2)); 
    q=(s.reg==1); le=np.interp(x,[2.2,2.35,3.5,4.7,5.45,5.62],[.36,.42,.93,1.46,1.79,1.74]); te=np.interp(x,[2.2,2.35,3.5,4.7,5.45,5.62],[-1.6,-1.55,-.62,.36,.98,1.12]); c=(le-y)/np.maximum(le-te,.05)
    p.mix(COP,q*ss(.085,.075,c)); p.mix(W_,q*(N[:,2]>0)*ss(4.15,4.17,x+.25*c)*ss(4.47,4.45,x+.25*c)); p.mix(COP,q*(N[:,2]>0)*ss(4.55,4.57,x+.25*c)*ss(4.67,4.65,x+.25*c)); p.mix(GRA,q*ss(5.0,5.02,x+.25*c))
    a=y+1.9*x; b=(s.reg==0)&(N[:,2]>.1)&(x<2.25)&(z>-.12); p.mix(W_,b*ss(3.70,3.72,a)*ss(3.95,3.93,a)*(y>-1)*(x>.62)); p.mix(COP,b*ss(4.03,4.05,a)*ss(4.15,4.13,a)*(y>-1)*(x>.62))
    f=s.reg==3; fh=np.abs(P[:,0])*math.sin(math.radians(33))+(z+.05)*math.cos(math.radians(33)); k=fh+.30*(y+4.5); p.mix(W_,f*ss(2.02,2.04,k)*ss(2.26,2.24,k)); p.mix(COP,f*ss(2.32,2.34,k)*ss(2.42,2.40,k))
    # panely a nýty
    s.wing(1,0,(.12,.36,.68),(.80,.55,.65)); s.wing(3,2,(.33,.7),(.35,.40)); s.fuselage([5.9,5.05,4.3,3.35,2.5,1.65,.8,-.1,-.85,-1.6,-2.4,-3.1,-3.9],[28,62,92,118,150]); 
    q=s.reg==2; th=np.degrees(np.arctan2(P[:,0],z+.05)); 
    for yy in(-3.62,-4.35,-5.05): s.line(q,np.abs(y[q]-yy)); s.rivets(q,np.abs(y[q]-yy),np.radians(th[q])*1.3)
    d=np.abs((th/30)%1-.5)*30*np.pi/180*1.3; s.line(q,np.radians(1.)*0+np.abs(np.pi/12*1.3-d[q]),(th[q]//30).astype(np.int64))
    for sg in(-1,1):
        for cy,cz,hy,hz in((4.75,-.03,.20,.09),(1.35,.32,.26,.10),(-1.75,.28,.30,.12)): s.hatch((s.reg==0)&(N[:,0]*sg>.35)&(x>.4),cy,cz,hy,hz,(1,2))
        s.hatch((s.reg==0)&(N[:,2]>.6)&(P[:,0]*sg>.9),sg*1.52,-2.1,.20,.24); s.hatch((s.reg==0)&(N[:,2]<-.5),sg*.55,1.6,.16,.62); s.hatch((s.reg==1)&(N[:,2]>.3),sg*3.2,.0,.18,.15)
    s.hatch((s.reg==0)&(N[:,2]<-.5),0,4.1,.17,.45)
    B=bird(); topd(p,s,B,-3.55,.05,.95,1); side(p,s,text('RORÝS',W_,240),-4.35,-.62,.95,region=(2,)); side(p,s,text('RX-1',W_,240),4.35,.02,.42); side(p,s,B,-4.35,.05,.80,region=(2,))
    for sg in(-1,1): p.decal(text('NESTOUPAT',hexc('d8c9a0'),160),(sg*1.55,-2.72,.2),(sg*0+1,0,0),(0,1,0),(.52,.07),(s.reg==0)&(N[:,2]>.5)&(P[:,0]*sg>.9)); p.decal(text('SERVISNÍ ROBOT',hexc('e0b040'),160),(sg*.52,.12,.62),(0,sg,0),(-sg*.95,0,.3),(.80,.075),(s.reg==0)&(N[:,2]>.35)&(P[:,0]*sg>.36)&(x<.75))
    s.finish(dirt=.34,tint=.05,wave=.0008,chip=.55,rough=.34,gloss_var=.09,streak=.20,line_dark=.46,rivet=.55)
    # žár: konec prstence a okolí hlavní
    n1=fbm(P,(7,26,7),3,61); fi=noise(P,60,2); hot=h*(s.reg==2)*ss(-4.75,-5.5,y); p.alb+=((V(.30,.25,.24)*(.6+.7*n1)[:,None]+V(.06,.01,-.02)*n1[:,None]+V(-.03,.0,.07)*ss(-5.1,-5.35,y)[:,None])-p.alb)*(hot*.9)[:,None]; p.metal+=(.85-p.metal)*hot; p.rough+=(.38-p.rough)*hot
    for sg in(-1,1): s.soot((sg*1.02,4.1,-.20),1.5,.13,.45,mask=(P[:,0]*sg>.7)&(z<.25))
    # ostatní třídy
    n2=fbm(P,9,3,8)
    k=pt==HEAT; cc=V(.27,.235,.225)*(.55+.9*n1[k])[:,None]; p.alb[k]=cc+V(.05,.0,.05)*ss(.5,.8,fi[k])[:,None]; p.metal[k]=.8; p.rough[k]=.45+.2*n2[k]
    k=pt==STEEL; p.alb[k]=V(.235,.24,.25)*(.72+.5*n2[k])[:,None]*(.9+.2*fi[k])[:,None]; p.metal[k]=.9; p.rough[k]=.30+.18*n2[k]
    k=pt==COPPER; p.alb[k]=V(.66,.40,.25)*(.65+.55*n2[k])[:,None]; p.metal[k]=.92; p.rough[k]=.28+.18*n2[k]
    k=pt==DARK; p.alb[k]=V(.052,.055,.058)*(.8+.5*n2[k])[:,None]; p.rough[k]=.72
    k=pt==GLOW; p.alb[k]=V(.55,.85,.88); p.rough[k]=.25; k=k&(rr<1.08)&(y<-4.3); p.alb[k]=V(.035,.04,.045)
    k=pt==CREW; pc=np.where((y[k]>2.05)&(z[k]>.52)&(x[k]<.17),1,0)[:,None]; vis=((y[k]>2.36)&(z[k]>.60)&(z[k]<.74)&(x[k]<.12)); p.alb[k]=np.where(pc>0,V(.78,.75,.68)*(.9+.2*n2[k])[:,None],V(.17,.18,.17)*(.7+.6*n2[k])[:,None]); p.rough[k]=np.where(pc[:,0]>0,.30,.85); i=np.nonzero(k)[0][vis]; p.alb[i]=V(.015,.02,.025); p.rough[i]=.06
    ed=np.isin(pt,(STEEL,DARK,COPPER))*(1-p.ao)*ss(.3,.65,n2)*.7; p.mix(V(.07,.06,.05),ed)
    p.save(f'{WK}/{ID}',size=res,ao_in_alb=.45); em=np.zeros((len(P),3),F); k=pt==GLOW; em[k]=V(.10,.86,1.); k2=k&(rr<1.08)&(y<-4.3); q_=rr[k2]; th=np.arctan2(P[k2,0],z[k2]+.05); lop=(.5+.5*np.cos(18*th+7.5*q_))**3; ven=ss(.80,.93,q_)*ss(1.035,.985,q_); vni=ss(.50,.42,q_)*ss(.36,.40,q_); em[k2]=V(.05,.70,1.)*(.05+.42*lop*ss(.40,.62,q_)*(.55+.45*noise(P[k2],9,5)))[:,None]+V(.30,.95,1.)*(ven*.85+vni*.40)[:,None]; im=(p.fill(p.image(em))[::-1]*255).clip(0,255).astype(np.uint8); cv2.imwrite(f'{WK}/{ID}_emi.png',cv2.resize(im,(1024,1024),interpolation=cv2.INTER_AREA)[...,::-1]); log('paint')

def export_():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/{ID}.blend'); o=bpy.data.objects['hull']; g=bpy.data.objects['Glass']; ma=pbr_material(ID,f'{WK}/{ID}'); nt=ma.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{WK}/{ID}_emi.png'); t.image.name=ID+'_emi'; u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='atlas'; nt.links.new(u.outputs[0],t.inputs[0]); nt.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=6.
    o.data.materials.clear(); o.data.materials.append(ma); g.data.materials.clear(); g.data.materials.append(glass_material((.05,.13,.15),.26)); out={}
    # výška hřbetu pro robota: mřížka 5 cm, řádky od přídě
    from mathutils.bvhtree import BVHTree
    bo=dup(o); part=getattr_(bo,'part'); obj=getattr_(bo,'obj'); drop=split_faces(bo,(obj!=0)|np.isin(part,(CREW,GLOW,HEAT)),'pryc'); bvh=BVHTree.FromObject(bo,bpy.context.evaluated_depsgraph_get()); gx=np.arange(-2.2,2.21,.05); gy=np.arange(6.0,-5.61,-.05); H=[]
    for yy in gy:
        for xx in gx:
            hit=bvh.ray_cast(Vector((xx,yy,3)),Vector((0,0,-1))); H.append(round(float(hit[0].z),3) if hit[0] and hit[0].z>-.25 else -9)
    json.dump(dict(x0=-2.2,z0=-6.0,krok=.05,nx=len(gx),nz=len(gy),h=H),open(f'{OUT}/aircraft/rorys_hrbet.json','w'),separators=(',',':')); bpy.data.objects.remove(bo); bpy.data.objects.remove(drop)
    for i in range(4,0,-1): out[OB[i]]=split_faces(o,getattr_(o,'obj')==i,OB[i])
    out['Body']=o; o.name='Body'; out['Glass']=g
    for s,n in((-1,'WingL'),(1,'WingR')): pivot(out[n],(s*PIV[0],PIV[1],PIV[2]))
    for s,n in((-1,'ElevatorL'),(1,'ElevatorR')): a=Vector((s*1.02,-3.42,0)); c=Vector((s*1.95,-2.80,.01)); pivot(out[n],(a+c)/2,xaxis=(c-a) if s>0 else (a-c))
    es=[empty('WingtipL',(-5.6,1.15,.067),out['WingL']),empty('WingtipR',(5.6,1.15,.067),out['WingR']),empty('CockpitCam',(0,2.42,.70)),empty('Gun_1',(-1.02,6.0,-.20)),empty('Gun_2',(1.02,6.0,-.20)),empty('Exhaust_1',(0,-5.5,-.05)),empty('RobotBay',(0,.12,.47))]
    for q in out.values(): finish_uvs(q)
    al=list(out.values()); path=f'{OUT}/aircraft/{ID}.glb'; export(path,al+es,92); t1=report(path); bpy.context.view_layer.update()
    v=np.concatenate([arr(q)@np.array(q.matrix_world)[:3,:3].T+np.array(q.matrix_world)[:3,3] for q in al]); d=v.max(0)-v.min(0); json.dump(dict(tris=t1,length=round(float(d[1]),2),span=round(float(d[0]),2),height=round(float(d[2]),2)),open(f'{WK}/{ID}.json','w')); print('rozměry',d)
if __name__=='__main__':
    st=sys.argv[1:] or ['geo','paint','export']
    if 'geo' in st: geo()
    if 'paint' in st: paint()
    if 'export' in st: export_()
