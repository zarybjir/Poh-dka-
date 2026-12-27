"""Vážka: vlastní návrh extrémně obratného letounu. Čtyři samostatně natáčená křídla, článkovaný ocas s vějířem,
dva výkyvné motory a otočná hlaveň pod přídí. usage: python vazka.py [geo] [paint] [export]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rorys as Q
from rorys import *
from scipy.spatial import cKDTree
ID='vazka'; WING,POD,TAIL,FIN=8,9,10,11
OB=['Body','Tail1','Tail2','Tail3','Tail4','Tail5','TailFinT','TailFinL','TailFinR','Wing1L','Wing1R','Wing2L','Wing2R','EngineL','EngineR','Turret']
HUB=((.80,1.15,.42),(.80,-1.65,.42)); ENG=(1.42,-.25,-.12); GUN=(0,3.90,-.60); TY=[-2.50-.80*i for i in range(5)]; TR=[.41,.365,.32,.275,.23,.185]
ST=np.array([(5.30,.03,-.10,-.16,2.),(5.20,.20,.0,-.26,2.1),(4.9,.42,.14,-.38,2.2),(4.4,.66,.30,-.50,2.3),(3.7,.86,.42,-.60,2.35),(3.0,.92,.50,-.64,2.4),(2.2,.86,.56,-.62,2.4),(1.4,.72,.60,-.58,2.35),(.7,.72,.66,-.60,2.35),(-.2,.82,.72,-.64,2.4),(-1.2,.80,.66,-.60,2.4),(-1.9,.64,.52,-.48,2.2),(-2.45,.46,.38,-.36,2.),(-2.60,.38,.30,-.28,2.)])
S2=[PchipInterpolator(ST[::-1,0],ST[::-1,k]) for k in range(1,5)]
W1=[(.97,.17,-.17,.42,.13),(1.4,.36,-.32,.425,.125),(2.4,.70,-.44,.45,.10),(3.6,1.02,-.36,.49,.075),(4.6,1.22,-.06,.535,.05),(5.1,1.22,.28,.56,.032),(5.28,1.10,.56,.565,.012)]
W2=[(.97,.17,-.17,.42,.13),(1.4,.30,-.46,.425,.125),(2.4,.22,-1.02,.44,.10),(3.4,-.08,-1.36,.46,.075),(4.3,-.52,-1.54,.48,.05),(4.75,-.88,-1.56,.49,.032),(4.9,-1.10,-1.46,.492,.012)]
def zuby(sec,k,n):
    """zubatá odtoková hrana vnější poloviny křídla"""
    s=smoothsec(sec,k); u=(s[:,0]-s[0,0])/(s[-1,0]-s[0,0]); a=(u*n)%1; s[:,2]+=(.13*a*ss(.22,.34,u)*ss(.93,.86,u)); return s
def flip(o): bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def inner(prof,seg,c):
    """vnitřní stěna: normály k ose"""
    o=lathe(prof,seg,c=c); n=0.
    for f in o.data.polygons: q=f.center; n+=f.normal.x*(q.x-c[0])+f.normal.z*(q.z-c[2])
    return flip(o) if n>0 else o
def surf(y,a,off=0.):
    """bod na povrchu trupu; a = úhel od vršku ve stupních (+ doprava)"""
    w,zt,zb,n=[float(q(y)) for q in S2]; c,s=math.sin(math.radians(a)),math.cos(math.radians(a)); zc=zb+(zt-zb)*.44; X=w*np.sign(c)*abs(c)**(2/n); Z=np.sign(s)*abs(s)**(2/n); Z=Z*((zt-zc) if Z>0 else (zc-zb)); d=np.hypot(X,Z)+1e-6; return np.array([X*(1+off/d),y,zc+Z*(1+off/d)])
def plate(y0,y1,a0,a1,o0,o1,cut=.0,n=9,m=16):
    """pancéřový plát nad trupem: vpředu přiléhá, vzadu odstává; cut = zašpičatění zadní hrany"""
    rows=[]
    for off in(1,0):
        for q in np.linspace(0,1,n):
            r=[]
            for u in np.linspace(0,1,m): e=min(u,1-u)*2; yy=y0+(y1-y0-cut*(1-abs(2*u-1)))*q; r.append(surf(yy,a0+(a1-a0)*u,(o0+(o1-o0)*q)*(min(1,e*6)*.75+.25) if off else -.03))
            rows.append(r)
    f=[]; v=[p for r in rows for p in r]; I=lambda k,i,j:k*n*m+i*m+j
    for i in range(n-1):
        for j in range(m-1): f+=[(I(0,i,j),I(0,i,j+1),I(0,i+1,j+1),I(0,i+1,j)),(I(1,i,j),I(1,i+1,j),I(1,i+1,j+1),I(1,i,j+1))]
        f+=[(I(0,i,0),I(0,i+1,0),I(1,i+1,0),I(1,i,0)),(I(0,i,m-1),I(1,i,m-1),I(1,i+1,m-1),I(0,i+1,m-1))]
    for j in range(m-1): f+=[(I(0,0,j),I(1,0,j),I(1,0,j+1),I(0,0,j+1)),(I(0,n-1,j),I(0,n-1,j+1),I(1,n-1,j+1),I(1,n-1,j))]
    return mesh(v,f,'plat')
def chine():
    """ostrá hrana po boku přídě až k rameni"""
    ys=np.concatenate([np.linspace(5.12,4.4,8),np.linspace(4.2,1.55,16)]); rows=[]
    for y in ys:
        w=float(S2[0](y)); u=(5.12-y)/3.57; e=.03+.20*np.sin(np.pi*min(u*1.08,1))**.8+.05*(u>.0); z=-.075+.05*u; h=.055; rows.append([(w-.10,y,z+h),(w+e,y-.05*e,z),(w-.10,y,z-h)])
    return grid(rows,'hrana')
def geo():
    reset(); k=Kit(); k.unit('Body')
    fu=fuselage(S_=S2,y0=5.30,L=7.90); g,r0,r1,rows=canopy(S2[1]); c=box((0,2.75,.42),(.74,2.15,1.25),.12,3); cutter(fu,c); k.add(fu,HULL); cockpit(k,r0,r1,rows)
    for s in(-1,1): h=chine(); k.add(h if s>0 else xf(h,Matrix.Scale(-1,4,(1,0,0))),HULL); recalc(h)
    # hřbetní pláty se překrývají jako zadečkové články
    for i,(a,b) in enumerate(((1.02,.10),(.22,-.70),(-.58,-1.45),(-1.34,-2.10),(-2.0,-2.52))): k.add(plate(a,b,-74+4*i,74-4*i,.012,.050,.16),HULL)
    for s in(-1,1):
        k.add(plate(4.95,3.95,s*128,s*98,.010,.035,.10),HULL); k.add(plate(4.0,2.75,s*132,s*100,.010,.035,.12),HULL); k.add(plate(4.98,4.42,s*62,s*10,.008,.028,.08),HULL); k.add(plate(1.5,.62,s*140,s*112,.010,.04,.12),HULL); k.add(plate(-.9,-2.3,s*150,s*104,.010,.04,.12),HULL)
    # hřbet: svítící páteř a sání
    y=np.linspace(.95,-2.3,14); k.add(tube([(0,q,float(S2[1](q))+.040) for q in y],.030,8),GLOW)
    for s in(-1,1):
        k.add(tube([(s*.055,q,float(S2[1](q))+.036) for q in y],.022,8),STEEL)
        k.add(poly([(.62,.0),(-.55,.05),(-.60,.17),(.45,.12)],.06,'x',(s*.60,.05,.40),.015),DARK)
        for hx,hy,hz in HUB:
            k.add(sphere((s*.58,hy,hz-.03),.30,28,16,(1.05,1.7,.58)),HULL); k.add(lathe([(.74,.165),(.79,.178),(.845,.165),(.85,.12)],28,'x',c=(0,hy,hz)) if s>0 else xf(lathe([(.74,.165),(.79,.178),(.845,.165),(.85,.12)],28,'x',c=(0,hy,hz)),Matrix.Scale(-1,4,(1,0,0))),COPPER)
            k.add(sphere((s*hx,hy,hz),.125,22,14),STEEL)
        # závěs motoru
        ex,ey,ez=ENG; k.add(cyl((s*.62,ey,ez),(s*.96,ey,ez),.115,seg=26),STEEL); k.add(cyl((s*.70,ey,ez),(s*.86,ey,ez),.19,.165,seg=28),HULL); k.add(cyl((s*.858,ey,ez),(s*.875,ey,ez),.15,seg=28),COPPER)
        k.add(tube([(s*.60,ey+.34,.24),(s*.80,ey+.26,.10),(s*.90,ey+.10,.0)],.022,8),DARK); k.add(tube([(s*.62,ey-.34,.20),(s*.80,ey-.26,.08),(s*.90,ey-.10,.0)],.022,8),COPPER)
        # tykadla, řídicí trysky na hlavě, světla
        k.add(tube([(s*.14,5.12,.0),(s*.20,5.45,.05),(s*.30,5.95,.03)],.012,8),STEEL); k.add(sphere((s*.30,5.95,.03),.022,10,6),GLOW)
        k.add(sphere((s*.60,4.42,-.08),.085,18,10,(.5,1.5,1.)),DARK); k.add(sphere((s*.625,4.42,-.08),.05,16,8,(.5,1.5,1.)),GLOW)
        k.add(box((s*.30,-.2,-.635),(.34,.95,.035),.012,2,(0,s*.07,0)),HULL); k.add(tube([(s*(float(S2[0](q))+.045),q,.022) for q in np.linspace(3.9,2.2,10)],.012,8),GLOW)
        for i in range(4): k.add(box((s*.735,1.02-.17*i,-.20-.02*i),(.05,.09,.30),.012,1,(0,s*.10,s*.25)),DARK)
    k.add(sphere((0,4.72,.235),.034,16,8),GLOW); k.add(lathe([(-2.50,.43),(-2.54,.46),(-2.60,.455),(-2.62,.40)],44,c=(0,0,.01),sz=.92),COPPER)
    k.add(lathe([(-.565,.27),(-.60,.255),(-.625,.22)],32,'z',c=(0,GUN[1],0)),STEEL)
    # otočná hlaveň
    k.unit('Turret'); x,y,z=GUN; k.add(sphere((x,y,z),.215,30,18),HULL); k.add(box((x,y+.08,z-.10),(.36,.34,.17),.05,3),DARK)
    for s in(-1,1):
        cx=x+s*.105; cz=z-.10; k.add(lathe([(y+.14,.0),(y+.16,.062),(y+.42,.066),(y+.46,.046),(y+1.02,.040),(y+1.04,.052),(y+1.15,.052),(y+1.16,.040),(y+1.16,.028),(y+1.04,.026)],20,c=(cx,0,cz)),STEEL)
        for i in range(6): k.add(lathe([(y+.50+.075*i,.042),(y+.504+.075*i,.066),(y+.52+.075*i,.066),(y+.524+.075*i,.042)],18,c=(cx,0,cz)),COPPER)
        k.add(lathe([(y+1.05,.0),(y+1.05,.026)],14,c=(cx,0,cz)),GLOW)
    k.add(sphere((x,y+.24,z-.045),.045,16,10),GLOW)
    # články ocasu: každý další vězí v předním límci předchozího
    for i,y0 in enumerate(TY):
        k.unit(OB[1+i]); a,b=TR[i],TR[i+1]; c=(0,0,.01); sz=.92
        k.add(sphere((0,y0,.01),a*.80,24,14,(1,1,.92)),DARK)
        for j in range(3): k.add(lathe([(y0+.03-.045*j,a*.80),(y0+.012-.045*j,a*.90),(y0-.006-.045*j,a*.80)],36,c=c,sz=sz),DARK)
        k.add(lathe([(y0-.10,a*.84),(y0-.10,a*.96),(y0-.13,a*1.02),(y0-.30,a*1.03),(y0-.58,b*1.10),(y0-.74,b*1.03),(y0-.79,b*.94),(y0-.79,b*.70)],44,c=c,sz=sz),TAIL)
        k.add(lathe([(y0-.335,a*1.018),(y0-.345,a*1.034),(y0-.375,a*1.022),(y0-.385,a*1.0)],44,c=c,sz=sz),GLOW)
        f=poly([(y0-.18,.0),(y0-.62,.0),(y0-.98,.27-.028*i),(y0-.70,.235-.024*i)],.026,'x',(0,0,a*.94),.008); k.add(f,TAIL)
        for s in(-1,1): k.add(tube([(s*a*.99,y0-.14,.03),(s*(a+b)*.515,y0-.45,.03),(s*b*1.03,y0-.72,.03)],.016,8),COPPER)
    b=TR[5]; ye=TY[4]-.80; k.add(lathe([(ye+.02,b*.7),(ye,b*.95),(ye-.10,b*1.02),(ye-.34,b*.72),(ye-.36,b*.60),(ye-.30,b*.55)],36,c=(0,0,.01)),STEEL); k.add(lathe([(ye-.29,.0),(ye-.29,b*.56)],28,c=(0,0,.01)),GLOW)
    # vějíř
    blade=[(.02,-.06,-.30,0,.050),(.12,-.05,-.48,0,.050),(.45,-.28,-.98,0,.042),(.90,-.72,-1.36,0,.030),(1.12,-1.02,-1.46,0,.020),(1.18,-1.18,-1.44,0,.010)]
    for n,a in(('TailFinT',0),('TailFinL',-116),('TailFinR',116)):
        f=foil(smoothsec(blade,12),15); xf(f,T(0,0,.01)@R(a,'Y')@T(0,ye+.06,b*.92)@R(-90,'Y')); recalc(f); k.unit(n); k.add(f,FIN)
        h=cyl((-.07,ye-.02,b*1.0),(.07,ye-.02,b*1.0),.035,seg=16); xf(h,T(0,0,.01)@R(a,'Y')); k.add(h,STEEL)
        q=sphere((0,ye-1.24,b+1.10),.026,12,8,(1,2.4,1)); xf(q,T(0,0,.01)@R(a,'Y')); k.add(q,GLOW)
    # křídla
    for i,(sec,(hx,hy,hz)) in enumerate(zip((W1,W2),HUB)):
        s=[(x,le+hy,te+hy,z,th) for x,le,te,z,th in sec]; w=foil(zuby(s,64,9),13); m=mirror(w); tip=s[-2]; sm=smoothsec(s,16)
        for sg,o in((1,w),(-1,m)):
            k.unit(f"Wing{i+1}{'R' if sg>0 else 'L'}"); k.add(o,WING); k.add(cyl((sg*.88,hy,hz),(sg*1.12,hy,hz),.085,.070,seg=22),STEEL); k.add(lathe([(.955,.09),(.965,.115),(1.0,.115),(1.01,.085)],24,'x',c=(0,hy,hz)) if sg>0 else xf(lathe([(.955,.09),(.965,.115),(1.0,.115),(1.01,.085)],24,'x',c=(0,hy,hz)),Matrix.Scale(-1,4,(1,0,0))),COPPER)
            k.add(tube([(sg*q[0],q[1]-.012,q[3]) for q in sm[1:-1]],.020,8),STEEL); k.add(sphere((sg*tip[0],tip[1]-.10,tip[3]),.035,14,8,(1,2.6,1)),GLOW)
    # motory
    for sg,n in((-1,'EngineL'),(1,'EngineR')):
        k.unit(n); ex,ey,ez=sg*ENG[0],ENG[1],ENG[2]; c=(ex,ey,ez)
        k.add(lathe([(.70,.350),(.745,.372),(.70,.405),(.35,.450),(-.15,.452),(-.50,.395),(-.62,.365)],48,c=c),POD); k.add(inner([(.70,.350),(.50,.330),(0,.330),(-.45,.300),(-.80,.292)],48,c),HEAT)
        k.add(lathe([(.742,.356),(.762,.372),(.742,.390)],48,c=c),COPPER); k.add(lathe([(.225,.455),(.215,.468),(.165,.468),(.155,.455)],48,c=c),GLOW)
        k.add(lathe([(.62,.0),(.58,.05),(.46,.105),(.40,.115),(-.30,.11),(-.55,.0)],24,c=c),STEEL); k.add(lathe([(-.28,.10),(-.28,.325)],40,c=c),GLOW)
        for i in range(13): b=poly([(.47,.09),(.36,.09),(.33,.325),(.45,.325)],.014,'x',(0,0,0),.004); xf(b,T(*c)@R(360/13*i,'Y')@T(0,.4,.2)@R(28,'Z')@T(0,-.4,-.2)); k.add(b,STEEL)
        for i in range(14): b=poly([(-.56,.368),(-.60,.392),(-.88,.318),(-.88,.296)],.148,'x',(0,0,0),.006); xf(b,T(*c)@R(360/14*i,'Y')); k.add(b,HEAT)
        for a in(35,145,215,325): b=poly([(.32,.44),(-.34,.44),(-.46,.52),(.05,.54)],.022,'x',(0,0,0),.006); xf(b,T(*c)@R(a,'Y')); k.add(b,POD)
        k.add(cyl((ex-sg*.50,ey,ez),(ex-sg*.40,ey,ez),.145,.17,seg=26),STEEL); k.add(cyl((ex+sg*.44,ey,ez),(ex+sg*.475,ey,ez),.13,.11,seg=26),COPPER)
    U=k.join(); [attr(U[n],'obj',i) for i,n in enumerate(OB)]; o=join([U[n] for n in OB],'hull'); print('tris',tris(o))
    g.data.uv_layers.new(name='atlas'); smooth(g,60); pt=getattr_(o,'part'); w=np.ones(len(o.data.polygons),F); w[pt==HEAT]=.6; w[pt==CREW]=1.5; w[pt==WING]=1.25
    bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{ID}.blend')
    if 'nobake' in sys.argv: return
    bake_all(o,ID,int(os.environ.get('RES','4096')),.7,weights=w,smooth_=32); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{ID}.blend')

def znak(px=512,c='efe6c8'):
    """silueta vážky"""
    col=tuple(int(v*255) for v in hexc(c)); im=Image.new('RGBA',(px*2,px*2),col+(0,)); d=ImageDraw.Draw(im); q=lambda p:[(x*px*2,y*px*2) for x,y in p]; col+=(255,)
    for a,l,w in((-14,.44,.055),(16,.40,.065)):
        for s in(-1,1):
            u=math.radians(a); p=[]
            for t in np.linspace(0,2*np.pi,40): r=(.5-.5*np.cos(t)) if t<np.pi else (.5-.5*np.cos(t)); h=np.sin(t)*w*(.35+.9*r); X=r*l+.03; p.append((.5+s*(X*math.cos(u)-h*math.sin(u)),.36+(a>0)*.05+X*math.sin(u)+h*math.cos(u)))
            d.polygon(q(p),fill=col)
    d.ellipse(q([(.455,.20),(.545,.29)])[0]+q([(.455,.20),(.545,.29)])[1],fill=col); d.polygon(q([(.465,.29),(.535,.29),(.55,.40),(.52,.50),(.512,.90),(.488,.90),(.48,.50),(.45,.40)]),fill=col); return np.asarray(im.resize((px,px),Image.LANCZOS)).astype(F)/255
def paint():
    res=int(os.environ.get('RES','4096')); m=dict(np.load(f'{WK}/{ID}.npz')); p=Paint(m,res); P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; pc=p.part.copy(); p.part[np.isin(pc,(WING,POD,TAIL,FIN))]=0; pt=p.part; print('px',p.px,'texels',len(P))
    er=np.hypot(x-ENG[0],z-ENG[2]); ey=y-ENG[1]
    s=Skin(p,lambda P,N:np.select([pc==WING,pc==TAIL,pc==POD,pc==FIN],[1,2,3,4],0).astype(np.int8),23); h=s.hull; r=s.reg
    EM=hexc('167a55'); DK=hexc('17302b'); IV=hexc('d9d2b8'); YE=hexc('d99a12'); GR=hexc('23292b'); VI=hexc('4a3390'); TL=hexc('0c7284'); GO=hexc('94902c')
    p.alb[h]=EM; b=r==0
    # trup: tmavý hřbet, smaragdové boky, světlé břicho; klikatá hranice s měkkým lomem
    p.mix(DK,b*ss(.30,.38,z+.05*np.sin(y*2.2)+.10*(x<.2))); p.mix(IV,b*ss(-.26,-.33,z+.05*np.sin(y*1.7+.6))*(N[:,2]<.35)); p.mix(GR,b*ss(4.62,4.72,y+.25*x))
    q=y+.75*np.abs(z); p.mix(YE,b*(z>-.28)*ss(4.30,4.32,q)*ss(4.46,4.44,q)); p.mix(IV,b*(z>-.28)*ss(4.18,4.20,q)*ss(4.25,4.23,q))
    q=y-.55*z; p.mix(YE,b*(z<.42)*(z>-.30)*(ss(-1.98,-1.96,q)*ss(-1.82,-1.84,q)+ss(-2.26,-2.24,q)*ss(-2.10,-2.12,q)))
    # články: žlutý pruh vpředu, smaragdový kov, tmavý hřbet
    t=r==2; ti=np.clip(((TY[0]-y)/.80).astype(int),0,4); tl=TY[0]-y-.80*ti; p.mix(DK,t*ss(.15,.22,z)); p.mix(YE,t*ss(.395,.405,tl)*ss(.50,.49,tl)); p.mix(IV,t*ss(.525,.532,tl)*ss(.555,.548,tl)); p.mix(GR,t*ss(.715,.72,tl))
    # motory a vějíř
    e=r==3; p.mix(GR,e); p.mix(EM,e*ss(-.10,-.08,ey)*ss(.60,.58,ey)); p.mix(YE,e*ss(.42,.43,ey)*ss(.55,.54,ey)); p.mix(IV,e*ss(-.17,-.16,ey)*ss(-.12,-.13,ey))
    f=r==4; fr=np.hypot(x,z-.01); p.mix(TL,f); p.mix(YE,f*ss(.86,.87,fr)*ss(1.02,1.01,fr)); p.mix(DK,f*ss(1.04,1.05,fr))
    # panely
    s.fuselage([4.85,4.05,3.2,1.75,1.0,.35,-.45,-1.15,-1.9],[32,64,96,126,154]); s.wing(4,2,(.4,),(.5,.6))
    for sg in(-1,1):
        for cy,cz,hy,hz in((3.35,-.28,.30,.10),(.55,.16,.20,.09),(-1.25,.02,.22,.12)): s.hatch(b&(N[:,0]*sg>.35)&(x>.35),cy,cz,hy,hz,(1,2))
        s.hatch(b&(N[:,2]<-.5),sg*.38,2.4,.16,.40)
    s.hatch(b&(N[:,2]<-.5),0,1.2,.20,.30); th=np.degrees(np.arctan2(P[:,0],z)); s.line(t,np.abs(tl[t]-.20)); s.rivets(t,np.abs(tl[t]-.20),np.radians(th[t])*.35); s.rivets(t,np.abs(tl[t]-.66),np.radians(th[t])*.3)
    s.line(e,np.abs(ey[e]+.32)); s.rivets(e,np.abs(ey[e]+.32),np.arctan2(np.abs(P[e,0])-ENG[0],z[e]-ENG[2])*.43)
    A_=znak(); side(p,s,A_,2.35,-.12,.46); side(p,s,text('RX-2',IV,240),1.98,-.12,.30) if False else None
    side(p,s,text('RX-2',IV,240),3.12,.06,.44); side(p,s,text('VÁŽKA',IV,240),-.95,.27,.42)
    for sg in(-1,1): p.decal(text('POHYBLIVÉ ČÁSTI',hexc('e6c14a'),160),(sg*.80,.62,.02),(0,sg,0),(0,0,1),(.40,.045),b&(P[:,0]*sg>.5))
    s.finish(dirt=.26,tint=.05,wave=.0006,chip=.40,rough=.30,gloss_var=.08,streak=.14,line_dark=.5,rivet=.5)
    met=h*(1-ss(.25,.5,p.alb.mean(1)))*.55; p.metal=np.maximum(p.metal,met)
    # křídla: žilky a buňky, každá láme světlo trochu jinak
    w=np.nonzero(r==1)[0]; em=np.zeros((len(P),3),F); rng=np.random.default_rng(4)
    for i,(sec,(hx,hy,hz)) in enumerate(zip((W1,W2),HUB)):
        sec=np.array(sec); q=w[(y[w]>.35) if i==0 else (y[w]<=.35)]; X=x[q]; le=np.interp(X,sec[:,0],sec[:,1])+hy; te=np.interp(X,sec[:,0],sec[:,2])+hy; ch=np.maximum(le-te,.05); c=(le-y[q])/ch
        gx,gy=np.meshgrid(np.arange(.9,5.5,.27),np.arange(-3.6,2.7,.235)); c0=np.stack([gx+.135*(np.arange(gx.shape[0])%2)[:,None],gy],-1).reshape(-1,2)+rng.uniform(-.075,.075,(gx.size,2))
        d,j=cKDTree(c0).query(np.stack([X,y[q]],-1),k=2); L=np.linalg.norm(c0[j[:,1]]-c0[j[:,0]],axis=1); ve=(d[:,1]**2-d[:,0]**2)/(2*L); v1,v2=rng.random(len(c0))[j[:,0]],rng.random(len(c0))[j[:,0]]
        sp=np.minimum(np.abs(c-.20)*ch,np.abs(c-.42-.05*np.sin(X*1.7))*ch); ve=np.where(c<.20,np.abs(((X/.24)%1)-.5)*.24,ve); hr=ss(.004,.010,np.minimum(ve,9)); sr=ss(.009,.016,np.minimum(sp,(c-.055)*ch))
        u=(X-1)/4.2; col=EM*(1-v1)[:,None]+TL*v1[:,None]; col=col+(VI-col)*(ss(.55,.95,v2)*ss(.15,.6,u))[:,None]+(GO-col)*(ss(.80,.95,v1)*.6)[:,None]; col=col*(.52+.45*v2)[:,None]
        tipc=ss(.0,.02,X-(4.62 if i==0 else 4.22))*(c<.42); col=col+(YE-col)*tipc[:,None]
        me=np.where(tipc>.5,.1,.72); ro=.24+.10*v2; vein=1-np.minimum(hr,sr); col=col+(hexc('0b1110')-col)*vein[:,None]; me=me*(1-vein); ro=ro+(.42-ro)*vein
        g=s.g[q]; p.alb[q]=col*(1-.55*g)[:,None]; p.metal[q]=me*(1-.6*g); p.rough[q]=np.clip(ro+.35*g+.06*(s.n1[q]-.5),.1,.9); p.h[q]+=(vein*.0022)*np.where(N[q,2]>0,1,1)
        em[q]=V(.10,1.,.52)*((1-hr)*.10*(1-u*.7)+(1-ss(.003,.008,sp))*.55*(1-.45*u))[:,None]*(np.abs(N[q,2])>.5)[:,None]
    # žár trysek
    n1=fbm(P,(7,20,7),3,61); n2=fbm(P,9,3,8); fi=noise(P,60,2); hot=e*ss(-.30,-.62,ey); p.alb+=(V(.26,.22,.22)*(.6+.7*n1)[:,None]-p.alb)*(hot*.8)[:,None]; p.metal+=(.85-p.metal)*hot
    k=pt==HEAT; p.alb[k]=V(.25,.225,.225)*(.55+.9*n1[k])[:,None]+V(-.02,.0,.09)*ss(-.62,-.86,ey[k])[:,None]+V(.05,.02,0)*ss(.5,.8,fi[k])[:,None]; p.metal[k]=.82; p.rough[k]=.42+.2*n2[k]
    k=pt==STEEL; p.alb[k]=V(.235,.245,.25)*(.72+.5*n2[k])[:,None]*(.9+.2*fi[k])[:,None]; p.metal[k]=.9; p.rough[k]=.28+.18*n2[k]
    k=pt==COPPER; p.alb[k]=V(.62,.47,.22)*(.65+.55*n2[k])[:,None]; p.metal[k]=.92; p.rough[k]=.26+.18*n2[k]
    k=pt==DARK; p.alb[k]=V(.045,.050,.052)*(.8+.5*n2[k])[:,None]; p.rough[k]=.70
    k=pt==CREW; c=np.where((y[k]>2.05)&(z[k]>.52)&(x[k]<.17),1,0)[:,None]; vis=((y[k]>2.36)&(z[k]>.60)&(z[k]<.74)&(x[k]<.12)); p.alb[k]=np.where(c>0,V(.80,.62,.12)*(.9+.2*n2[k])[:,None],V(.15,.19,.17)*(.7+.6*n2[k])[:,None]); p.rough[k]=np.where(c[:,0]>0,.30,.85); i=np.nonzero(k)[0][vis]; p.alb[i]=V(.015,.02,.02); p.rough[i]=.06
    ed=np.isin(pt,(STEEL,DARK,COPPER))*(1-p.ao)*ss(.3,.65,n2)*.7; p.mix(V(.06,.06,.05),ed)
    k=pt==GLOW; p.alb[k]=V(.55,.85,.70); p.rough[k]=.25; em[k]=V(.12,1.,.55); k2=k&(np.abs(ey+.28)<.02)&(er<.33); p.alb[k2]=V(.03,.04,.04); a=np.arctan2(P[k2,0]*np.sign(P[k2,0])-ENG[0],z[k2]-ENG[2]); em[k2]=V(.10,.95,.60)*(.18+.85*(.5+.5*np.cos(9*a+16*er[k2]))**2*ss(.10,.24,er[k2]))[:,None]
    p.save(f'{WK}/{ID}',size=res,ao_in_alb=.45); im=(p.fill(p.image(em))[::-1]*255).clip(0,255).astype(np.uint8); cv2.imwrite(f'{WK}/{ID}_emi.png',cv2.resize(im,(2048,2048),interpolation=cv2.INTER_AREA)[...,::-1]); log('paint')

def export_():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/{ID}.blend'); o=bpy.data.objects['hull']; g=bpy.data.objects['Glass']; ma=pbr_material(ID,f'{WK}/{ID}'); nt=ma.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{WK}/{ID}_emi.png'); t.image.name=ID+'_emi'; u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='atlas'; nt.links.new(u.outputs[0],t.inputs[0]); nt.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=6.
    o.data.materials.clear(); o.data.materials.append(ma); g.data.materials.clear(); g.data.materials.append(glass_material((.10,.13,.05),.24)); out={}
    for i in range(len(OB)-1,0,-1): out[OB[i]]=split_faces(o,getattr_(o,'obj')==i,OB[i])
    out['Body']=o; o.name='Body'; out['Glass']=g
    for i,y in enumerate(TY): pivot(out[OB[1+i]],(0,y,.01))
    ye=TY[4]-.80
    for n,a in(('TailFinT',0),('TailFinL',-116),('TailFinR',116)): m=R(a,'Y').to_3x3(); q=m@Vector((0,ye-.02,TR[5])); pivot(out[n],(q.x,q.y,q.z+.01),xaxis=m@Vector((1,0,0)))
    for i,(hx,hy,hz) in enumerate(HUB):
        for s,c in((-1,'L'),(1,'R')): pivot(out[f'Wing{i+1}{c}'],(s*hx,hy,hz))
    for s,c in((-1,'L'),(1,'R')): pivot(out['Engine'+c],(s*ENG[0],ENG[1],ENG[2]))
    pivot(out['Turret'],GUN); bpy.context.view_layer.update()
    for i in range(1,5): set_parent(out[OB[1+i]],out[OB[i]])
    for n in OB[6:9]: set_parent(out[n],out['Tail5'])
    es=[]
    for i,(sec,h) in enumerate(zip((W1,W2),HUB)):
        for s,c in((1,'R'),(-1,'L')): q=sec[-2]; es.append(empty(f'Wingtip{i+1}{c}',(s*q[0],(q[1]+q[2])/2+h[1],q[3]),out[f'Wing{i+1}{c}']))
    es+=[empty('CockpitCam',(0,2.42,.70)),empty('Gun_1',(-.105,GUN[1]+1.2,GUN[2]-.10),out['Turret']),empty('Gun_2',(.105,GUN[1]+1.2,GUN[2]-.10),out['Turret']),empty('Exhaust_1',(-ENG[0],ENG[1]-.80,ENG[2]),out['EngineL']),empty('Exhaust_2',(ENG[0],ENG[1]-.80,ENG[2]),out['EngineR'])]
    for q in out.values(): finish_uvs(q)
    al=list(out.values()); path=f'{OUT}/aircraft/{ID}.glb'; export(path,al+es,92); t1=report(path); bpy.context.view_layer.update()
    v=np.concatenate([arr(q)@np.array(q.matrix_world)[:3,:3].T+np.array(q.matrix_world)[:3,3] for q in al]); d=v.max(0)-v.min(0); json.dump(dict(tris=t1,length=round(float(d[1]),2),span=round(float(d[0]),2),height=round(float(d[2]),2)),open(f'{WK}/{ID}.json','w')); print('rozměry',d)
if __name__=='__main__':
    st=[a for a in sys.argv[1:] if a!='nobake'] or ['geo','paint','export']
    if 'geo' in st: geo()
    if 'paint' in st: paint()
    if 'export' in st: export_()
