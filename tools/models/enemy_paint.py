"""Liveries of the enemy side: a fictional faction, black / dark grey with red wedge markings (no real insignia)."""
from liveries import *
from paint import *
from scipy.spatial import cKDTree
RED='a01a16'; BONE='cfc8b6'
def badge(px=512):
    """faction badge: red rhombus with a pale rim and a black falling wedge"""
    s=px*3; im=Image.new('RGBA',(s,s),(207,200,182,0)); d=ImageDraw.Draw(im); q=lambda r:[(s/2,s/2-s*r),(s/2+s*r*.78,s/2),(s/2,s/2+s*r),(s/2-s*r*.78,s/2)]; c=lambda h,a=255: tuple(int(h[i:i+2],16) for i in(0,2,4))+(a,)
    d.polygon(q(.49),fill=c(BONE)); d.polygon(q(.44),fill=c(RED)); P=lambda p:[(x*s,y*s) for x,y in p]
    d.polygon(P([(.28,.36),(.47,.44),(.47,.74)]),fill=c('121214')); d.polygon(P([(.72,.36),(.53,.44),(.53,.74)]),fill=c('121214')); d.polygon(P([(.50,.27),(.545,.36),(.50,.42),(.455,.36)]),fill=c('121214'))
    return np.asarray(im.resize((px,px),Image.LANCZOS)).astype(F)/255
def splinter(P,cols,scale=1.3,seed=1,st=(1,.55,.6),warp=.0):
    """hard-edged polygonal camouflage"""
    r=np.random.default_rng(seed); lo,hi=P.min(0)*st-1,P.max(0)*st+1; n=int(np.prod(hi-lo)/scale**3)+8; pts=(r.random((n,3))*(hi-lo)+lo); q=P*np.array(st); _,i=cKDTree(pts).query(q,workers=2); return np.array(cols,F)[r.integers(0,len(cols),n)[i]]
def mottle(P,seed,f=2.2,lo=.50,hi=.58): return ss(lo,hi,fbm(P,f,3,seed)*.8+.2*noise(P,9,seed+1))
def e1(p):
    """light fighter: grey-green mottle, red nose, bone fuselage band"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    def reg(P,N):
        x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; r=np.zeros(len(P),np.int8); r[(x>.42)&(y>-.55)&(y<1.75)]=1; r[(y<-3.25)&(x>.085)&(z>.40)&(z<.60)]=2; r[(y<-3.15)&(z>.60)|(y<-3.92)&(x<.085)]=3; return r
    s=Skin(p,reg,41); h=s.hull; D=hexc('2f3330'); G=hexc('4b5148'); U=hexc('6d7472'); f=s.reg==0; p.alb[h]=D
    p.alb[h]=splinter(P,[D,G,D,hexc('3a403a')],1.5,4)[h]
    side_=f|(s.reg==3); p.mix(U,ss(.12,-.10,z+.10*(fbm(P,3.,3,5)-.5))*f); p.mix(D,mottle(P,7,3.0,.55,.60)*side_*(z<.35)*.85); p.mix(U,((s.reg==1)|(s.reg==2))*ss(.05,-.05,N[:,2]))
    R=hexc(RED); p.mix(R,(f&(y>2.38))*1.); p.mix(hexc('151517'),(f&(z>.24)&(y>.72)&(x<.27))*.95); p.mix(hexc(BONE),(f&(y>-1.98)&(y<-1.70))*.95); p.mix(R,((s.reg==1)&(x>3.72)&(N[:,2]<0))*1.); p.mix(R,((s.reg==3)&(y<-3.92)&(z>.62)&(z<.62+.33))*1.)
    s.wing(1,0,(.12,.36,.66),(.85,.6,.7)); s.wing(2,0,(.25,.55),(.4,.35)); s.wing(3,2,(.35,),(.35,.4)); s.fuselage([-3.6,-3.0,-2.45,-1.98,-1.45,-.95,-.45,.72,1.5,2.1,2.62],[30,75,115,155])
    for sg in(-1,1):
        s.cutline((sg*2.75,.33,0),(sg*4.25,.52,0)); s.cutline((sg*.5,.12,0),(sg*2.72,.33,0)); s.hatch((s.reg==1)&(N[:,2]>0),sg*2.0,1.0,.16,.2); s.hatch(f&(N[:,0]*sg>.4),-1.2,.12,.14,.11,(1,2)); s.hatch(f&(N[:,0]*sg>.4),2.0,.02,.36,.16,(1,2))
        import build; q=(s.reg==1)&(N[:,2]<0); d=build.sdf(P[q][:,0],P[q][:,1],[('c',sg*1.33,.90,sg*1.331,.90,.29),('c',sg*1.1,.94,sg*.52,1.10,.085)]); s.d[q]=np.minimum(s.d[q],np.abs(d))
    b=badge(); side(p,s,b,-2.35,.06,.66); topd(p,s,b,-3.1,.85,.95,1); topd(p,s,b,3.1,.85,.95,1); topd(p,s,b,3.0,.85,.95,-1); topd(p,s,b,-3.0,.85,.95,-1); side(p,s,text('13',hexc(BONE),300),-1.32,.13,.52)
    s.finish(dirt=.7,tint=.05,chip=.9,rough=.58,streak=.35,line_dark=.42); 
    for sg in(-1,1):
        for yy in(1.55,1.8,2.05,2.3): s.soot((0,yy,-.28),2.6,.05,.55,(P[:,0]*sg>0)&f,spread=.05)
        s.soot((sg*2.0,1.4,0),.9,.03,.7,s.reg==1,vert=0,spread=.03)
    common(p,s,'e1'); props(p,-.16,1.33,tip=hexc(BONE),blade=(.07,.085,.07),spin=(hexc(RED),.30)); q=(p.part==1); an=np.degrees(np.arctan2(P[:,0],P[:,2]+.16)); sp=q&(np.hypot(P[:,0],P[:,2]+.16)<.29)&(np.mod(an/360+(y-2.9)*1.6,1)<.12); p.alb[sp]=hexc(BONE)
def e2(p):
    """heavy twin-boom fighter"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; bx_=np.abs(x-2.405)
    def reg(P,N):
        x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; b=np.abs(x-2.405); r=np.full(len(P),1,np.int8); r[(x<.53)&(y>-.3)]=0; r[(b<.52)&~((np.abs(N[:,2])>.97)&(z<.66)&(z>.2)&(y<2.6)&(y>.1)&(b>.44))]=4; r[(b<.66)&(y<-.9)&(y>-2.4)]=4
        r[(y<-4.25)&(z>.53)&(z<.70)&(b>.05)]=2; r[(y<-4.25)&(b<.10)&((z>.70)|(z<.53)|(y<-4.85))]=3; return r
    s=Skin(p,reg,53); h=s.hull; D=hexc('23272d'); G=hexc('3c434c'); U=hexc('7b8388'); R=hexc(RED); f=s.reg==0; bm=s.reg==4
    p.alb[h]=splinter(P,[D,G,D,hexc('2f353d'),G],1.9,9)[h]; low=ss(-.02,-.16,z+.06*np.sin(y*1.7)); p.mix(U,low*(f|bm)); p.mix(U,((s.reg==1)|(s.reg==2))*ss(.05,-.05,N[:,2]))
    p.mix(R,(bm&(y<-3.05)&(y>-3.45))*1.); p.mix(R,((s.reg==3)&(z>1.35))*1.); p.mix(R,(f&(y>5.0))*1.); p.mix(R,((s.reg==1)&(x>7.25))*1.); p.mix(hexc('141517'),(f&(z>.42)&(y>2.5)&(y<5.0)&(x<.3))*.95); p.mix(hexc('141517'),(bm&(z>.40)&(y>1.3)&(y<3.9)&(x<2.405))*.9)
    s.wing(1,0,(.13,.38,.68),(1.05,.7,.85)); s.wing(2,0,(.3,.6),(.6,.55)); s.fuselage([.5,1.1,1.75,2.6,3.2,3.9,4.55],[35,80,125]); s.fuselage([-4.1,-3.45,-3.05,-2.45,-.9,-.3,.5,1.35,2.1,2.8,3.4,3.85],[32,75,118,155],region=4,xc=2.405)
    q=s.reg==3; s.d[q]=np.minimum(s.d[q],np.abs(y[q]+5.13)*.6); s.d[q]=np.minimum(s.d[q],np.abs(z[q]-1.35))
    for sg in(-1,1): s.cutline((sg*4.57,1.08,0),(sg*7.05,1.30,0)); s.hatch((s.reg==1)&(N[:,2]>0),sg*3.7,1.6,.2,.25); s.hatch((s.reg==1)&(N[:,2]>0),sg*1.2,1.6,.3,.25); s.hatch(f&(N[:,0]*sg>.4),4.2,.05,.35,.17,(1,2)); s.hatch(bm&(np.abs(N[:,0])>.4),3.0,.05,.42,.17,(1,2))
    s.cutline((-2.2,-4.94,0),(2.2,-4.94,0)); w=bm&(N[:,2]<-.5)&(bx_<.03)&(y<1.8)&(y>-1.); s.d[w]=np.minimum(s.d[w],bx_[w])
    b=badge(); side(p,s,b,-2.75+.0,.30,.52,region=(4,)); side(p,s,b,1.55,-.02,.55); topd(p,s,b,-5.4,1.55,1.15,1); topd(p,s,b,5.4,1.55,1.15,1); topd(p,s,b,5.4,1.55,1.15,-1); topd(p,s,b,-5.4,1.55,1.15,-1); side(p,s,text('71',hexc(BONE),300),2.95,.08,.5)
    s.finish(dirt=.6,tint=.05,chip=.9,rough=.5,streak=.32,line_dark=.42)
    for sg in(-1,1): s.soot((sg*2.405,.25,0),4.6,.13,.6,(s.reg==4)&(z>.3),vert=0,spread=.03)
    s.soot((0,5.3,0),1.2,.12,.35,f&(z>.1),vert=0)
    common(p,s,'e2')
    pr=p.part==1; r=np.hypot(x-2.405,z-.13); q=P.copy(); q[:,0]=(x-2.405); sp=pr&(r<.40)&((y>4.27)|(y<4.12)|(r<.2)|(y>4.06)&(r<.30)); n=fbm(P,(30,30,30),3,41); bl=pr&~sp; p.alb[bl]=(A(.07,.075,.08)*(.8+.5*n)[:,None])[bl]; p.rough[bl]=.45; tm=bl&(r>1.55); p.alb[tm]=hexc(BONE); p.alb[sp]=R; p.rough[sp]=.35
def e3(p):
    """jet flying wing: graphite, blood-red leading edge"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    def reg(P,N): x=np.abs(P[:,0]); r=np.ones(len(P),np.int8); r[(x<1.12)]=0; return r
    s=Skin(p,reg,67); h=s.hull; D=hexc('1f2124'); G=hexc('33363a'); U=hexc('4d5256'); R=hexc(RED); f=s.reg==0; up=N[:,2]>0
    p.alb[h]=splinter(P,[D,G,D,hexc('292c30')],2.0,14)[h]; p.mix(U,ss(.05,-.05,N[:,2])*h*(z<.62+0*x))
    s.wing(1,0,(.10,.34,.68),(1.05,.7,.85)); le=np.where(s.reg==1,s.c,1); p.mix(R,((s.reg==1)&(le<.085)&(x>1.35))*1.); p.mix(R,((s.reg==1)&(x>7.75))*1.)
    p.mix(R,(f&(np.abs(x-.645)<.40)&(y>2.72)&(y<2.92)&up)*1.); s.fuselage([-2.7,-2.0,-1.35,-.7,.0,.7,1.35,1.95,2.72],[40,95,140]); 
    s.line(f,np.abs(x[f]-.33)); s.line(f,np.abs(x[f]-1.0))
    for sg in(-1,1): s.cutline((sg*4.37,-1.25,0),(sg*7.9,-2.23,0)); s.cutline((sg*1.5,-1.0,0),(sg*4.3,-1.2,0)); s.hatch((s.reg==1)&up,sg*2.2,.6,.35,.3); s.hatch((s.reg==1)&up,sg*3.4,.1,.2,.2); s.hatch((s.reg==1)&~up,sg*2.4,.7,.4,.3)
    import build
    for sh in[('b',-.27,.84,.27,2.98)]+[('b',min(sg*.29,sg*1.9),-1.36,max(sg*.29,sg*1.9),-.46) for sg in(-1,1)]: q=h&(N[:,2]<-.3); s.d[q]=np.minimum(s.d[q],np.abs(build.sdf(P[q][:,0],P[q][:,1],[sh])))
    b=badge(); [topd(p,s,b,sx*4.3,-.15,1.35,u) for sx in(-1,1) for u in(1,-1)]; topd(p,s,text('3',hexc(BONE),400),2.9,.15,.45,1); topd(p,s,text('3',hexc(BONE),400),-2.9,.15,.45,1)
    s.finish(dirt=.5,tint=.05,chip=.6,rough=.42,gloss_var=.09,streak=.25,line_dark=.42)
    for sg in(-1,1): s.soot((sg*.645,-.65,0),2.6,.24,.85,h&(z>.2)&up,vert=0,spread=.02)
    noz=h&(np.abs(x-.645)<.42)&(y<-.45)&(y>-.85)&(z>.75); n=fbm(P,(8,30,8),3,61); p.alb[noz]=(A(.30,.26,.24)*(.6+.7*n)[:,None])[noz]; p.metal[noz]=.85; p.rough[noz]=.45
    ink=h&(y>2.75)&(np.abs(x-.645)<.33)&(p.ao<.45); p.mix(A(.03,.03,.03),ink*.7); common(p,s,'e3'); q=(p.part==6)&(p.ao<.5); p.alb[q]*=.6
def drone(p):
    """combat drone: source panel detail kept, regraded to dark gunmetal"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    def reg(P,N): r=np.zeros(len(P),np.int8); r[np.abs(P[:,0])>1.0]=1; return r
    s=Skin(p,reg,71); h=s.hull; l=p.src.mean(1); med=np.median(l[h]); rel=np.clip(l/med,.35,1.25); base=np.where((N[:,2]>0)[:,None],hexc('3a3e43'),hexc('5a5f64')); base=base+(hexc('2b2e33')-base)*(ss(-.01,.01,(y+1.1*x)-2.55)*(N[:,2]>0))[:,None]
    p.alb[h]=(base*(rel**1.3)[:,None])[h]; R=hexc(RED)
    e=y+.46*x; p.mix(R*rel[:,None],((x>2.45)&(x<2.62)&h)*1.); p.mix(R*rel[:,None],((x>2.70)&h)*1.*(y>-.52)*0); n1=fbm(P,(3,2,3),4,3); f2=noise(P,70,4); st=fbm(P,(30.,1.2,30.),3,8)
    p.alb[h]*=(.93+.14*n1+.05*(f2-.5)+.06*(st-.5))[h][:,None]; p.rough[h]=np.clip(.40+.18*(n1-.5)+.06*(f2-.5)+.10*(rel<.8),.2,.8)[h]; s.d[:]=9; s.chips=np.zeros(len(P),F); s.ln=s.chips; s.n1=n1
    b=badge(); [topd(p,s,b,sx*1.02,-.62,.42,1,region=(0,1)) for sx in(-1,1)]; side(p,s,text('D-117',hexc(BONE),200),1.05,-.03,.34,region=(0,1)); 
    e=ss(.51,.60,p.point)*ss(.45,.65,noise(P,30,9))*h*.5; p.mix(A(.55,.56,.57),e); p.metal[h]=.15; p.metal+=e*(.8-p.metal); p.h+=.0002*(f2-.5)*h
    ho=h&(y<-1.55)&(x<1.0)&(N[:,2]>-.5); p.mix(A(.05,.045,.04),ho*ss(-1.55,-2.1,y)*.6*(.5+n1))
    common(p,s,'drone'); k=p.part==5; p.alb[k]=(A(.34,.27,.22)*(.6+.8*n1)[:,None])[k]; p.metal[k]=.9; p.rough[k]=.38; k=p.part==6; p.alb[k]=np.where(l[k][:,None]>.3,A(.5,.52,.54),A(.05,.05,.055)); k=(p.part==0)&(y>.55)&(y<.80)&(x<.03)&(z>.18); p.alb[k]=A(.55,.02,.015); p.rough[k]=.12; p.metal[k]=0
    k=p.part==2; p.alb[k]=A(.02,.02,.022); p.rough[k]=.9
def bomber(p):
    """four-engined heavy bomber, black undersides"""
    P,N=p.P,p.N; X=P[:,0]-.03; x=np.abs(X); y,z=P[:,1],P[:,2]; ex=np.minimum(np.abs(x-3.78),np.abs(x-6.87))
    def reg(P,N):
        r=np.zeros(len(P),np.int8); r[(x>1.18-.25*ss(-0.,-1.5,y))&(y>-2.1)&(y<4.2)]=1; r[(ex<.95)&(y>1.0)&((z>.32)|(z<-.42)|(y>3.2))]=4; r[(y<-8.1)&(x>.45)&(z>.25)&(z<1.2)]=2; r[(y<-4.9)&(z>1.45+.02*(y+13))&(x<.26)]=3; return r
    s=Skin(p,reg,83); h=s.hull; D=hexc('2b2e2a'); G=hexc('41463d'); K=hexc('1a1b1d'); R=hexc(RED); f=s.reg==0; src=p.src; l=src.mean(1); grey=(np.abs(src-l[:,None]).max(1)<.022)&(l>.28)&(l<.52)
    p.alb[h]=D; m=fbm(P*A(1,1,1),.30,3,3)+.08*(fbm(P,1.6,2,6)-.5); p.mix(G,ss(.495,.505,m)*h); un=np.where((s.reg==0)|(s.reg==4),ss(.05,-.05,z+.25+.10*np.sin(y*.9)),ss(.05,-.05,N[:,2])); un=np.where(s.reg==3,0,un); p.mix(K,un*h)
    p.mix(R,((s.reg==3)&(y<-10.6+.0*z)&(z>2.6)&(z<4.3))*1.); p.mix(R,((s.reg==1)&(x>14.2))*1.); p.mix(R,((s.reg==2)&(x>5.4))*1.); p.mix(R,((s.reg==4)&(y>4.35))*1.); p.mix(hexc('16171a'),(f&(z>.85)&(y>5.95)&(x<.6)&(N[:,2]>.5))*.9)
    s.wing(1,0,(.12,.34,.62),(1.5,1.0,1.2)); s.wing(2,0,(.25,.55),(1.0,.9)); s.wing(3,2,(.35,.65),(.7,.8)); s.fuselage([-12.4,-11.3,-10.2,-9.0,-7.9,-6.8,-5.7,-4.3,-2.4,-1.2,.0,1.3,2.6,4.2,5.3,6.2,7.1],[28,62,98,135,160]); q=s.reg==4; s.line(q,np.abs(y[q]-4.35)); s.line(q,np.abs(y[q]-3.75)); s.line(q,np.abs(y[q]-2.6))
    for sg in(-1,1): s.cutline((sg*1.4,-.75,0),(sg*8.4,-.35,0)); s.cutline((sg*9.62,-.12,0),(sg*14.7,-.10,0)); s.cutline((sg*.7,-10.95,0),(sg*6.0,-11.2,0)); s.hatch((s.reg==1)&(N[:,2]>0),sg*5.3,1.6,.5,.45); s.hatch((s.reg==1)&(N[:,2]>0),sg*9.5,1.4,.4,.35); s.hatch((s.reg==1)&(N[:,2]<0),sg*5.3,1.4,.6,.5)
    q=f&(N[:,2]<-.5)&(x<.75)&(y>.2)&(y<3.4); s.d[q]=np.minimum(s.d[q],np.minimum(np.abs(x[q]-.6),np.minimum(x[q],np.minimum(np.abs(y[q]-.3),np.abs(y[q]-3.3)))))
    b=badge(); side(p,s,b,-6.35,.35,1.7); [topd(p,s,b,.03+sx*11.4,1.35,2.5,u) for sx in(-1,1) for u in(1,-1)]; side(p,s,text('K-09',hexc(BONE),300),-11.75,2.05,1.5,region=(3,)); side(p,s,b,-11.6,3.45,1.25,region=(3,)); 
    for sg in(-1,1): 
        for i in range(9): side(p,s,text('I',hexc(BONE),120),4.55-.16*i,.18,.05,mask=P[:,0]*sg>0)
    s.finish(dirt=.7,tint=.06,chip=.9,rough=.56,streak=.4,line_dark=.45,wave=.002)
    gm=cv2.morphologyEx((p.image(grey*1.)[...,0]>.5).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); gm=cv2.morphologyEx(gm,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(17,17))); gl=ss(.35,.65,cv2.GaussianBlur(gm.astype(F),(0,0),1.8).ravel()[p.m])*h*((z>.2)|(y>5.5)|(y<-12.8)|(z<-.6)); gl=gl*(f|(p.part==0)&(s.reg!=1)&(s.reg!=4)&(s.reg!=2)&(s.reg!=3)); n=fbm(P,2.,2,5); p.mix(A(.035,.045,.05)*(.8+.6*n)[:,None],gl*.97); p.rough+=(.07-p.rough)*gl; p.metal*=1-gl; p.h-=gl*.004
    nose=h&(y>7.17)&(x<.8); fr=np.minimum(np.abs(np.mod(np.degrees(np.arctan2(X,z-.17))+22.5,45)-22.5)*np.pi/180*np.hypot(X,z-.17),np.abs(y-7.45)); k=nose*ss(.022,.03,fr); p.mix(A(.035,.045,.05),k); p.rough+=(.06-p.rough)*k; p.metal*=1-k
    for cx in(-6.85,-3.75,3.8,6.9): s.soot((cx,1.2,0),4.5,.22,.7,(s.reg==1)|(s.reg==4),vert=0,spread=.05)
    common(p,s,'bomber'); pr=p.part==1; r=np.hypot(ex,z+.08); n=fbm(P,(20,20,20),3,41); p.alb[pr]=(A(.06,.062,.066)*(.8+.5*n)[:,None])[pr]; p.rough[pr]=.45; k=pr&(np.hypot(x-np.where(x>5.3,6.87,3.775),z-np.where(x>5.3,-.06,-.1))>1.42); p.alb[k]=hexc(BONE)
SCHEMES=dict(e1=e1,e2=e2,e3=e3,drone=drone,bomber=bomber)
