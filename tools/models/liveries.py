"""Paint schemes for the player aircraft: panel lines, rivets, dirt and markings are computed in object space at atlas resolution."""
import numpy as np, cv2, math, os
from paint import *
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter1d
A=lambda *v: np.array(v,F)

# ------------------------------------------------------------------ emblems (RGBA, top row first)
def emblem(px=512,ring='12325e',field='f4f1e8',peak='12325e',snow='ffffff',sky=None):
    """player squadron badge: snowy ridge inside a ring"""
    s=px*3; im=Image.new('RGBA',(s,s),(0,0,0,0)); d=ImageDraw.Draw(im); c=lambda h: tuple(int(h[i:i+2],16) for i in(0,2,4))+(255,)
    d.ellipse((4,4,s-4,s-4),fill=c(field)); d.ellipse((s*.035,s*.035,s*.965,s*.965),fill=c(ring)); d.ellipse((s*.13,s*.13,s*.87,s*.87),fill=c(field))
    m=Image.new('RGBA',(s,s),(0,0,0,0)); e=ImageDraw.Draw(m); P=lambda pts: [(x*s,y*s) for x,y in pts]
    e.polygon(P([(.05,.78),(.30,.42),(.40,.54),(.56,.25),(.70,.47),(.76,.40),(.97,.78)]),fill=c(peak))
    e.polygon(P([(.56,.25),(.635,.367),(.60,.42),(.565,.38),(.53,.45),(.485,.387)]),fill=c(snow)); e.polygon(P([(.30,.42),(.345,.473),(.32,.52),(.295,.49),(.265,.53),(.255,.487)]),fill=c(snow))
    mk=Image.new('L',(s,s),0); ImageDraw.Draw(mk).ellipse((s*.13,s*.13,s*.87,s*.87),fill=255); im.paste(m,(0,0),Image.fromarray((np.asarray(mk)//255*np.asarray(m)[...,3]).astype(np.uint8)))
    return np.asarray(im.resize((px,px),Image.LANCZOS)).astype(F)/255
def shark(px=1400):
    """shark mouth, drawn for the right side (nose to the right)"""
    s=px; h=int(px*.52); im=Image.new('RGBA',(s*2,h*2),(20,18,18,0)); d=ImageDraw.Draw(im)
    def bez(p,n=60): 
        p=np.array(p,float); t=np.linspace(0,1,n)[:,None]; return ((1-t)**3*p[0]+3*(1-t)**2*t*p[1]+3*(1-t)*t*t*p[2]+t**3*p[3])
    up=np.concatenate([bez([(.03,.40),(.22,.44),(.40,.20),(.62,.14)]),bez([(.62,.14),(.78,.10),(.90,.06),(.985,.10)])]); lo=np.concatenate([bez([(.985,.10),(.96,.40),(.90,.70),(.74,.88)]),bez([(.74,.88),(.50,.99),(.20,.72),(.03,.40)])])
    S=lambda P,k=0: [(x*s*2,y*h*2) for x,y in P]
    poly=np.concatenate([up,lo]); c=poly.mean(0); d.polygon(S(c+(poly-c)*1.0),fill=(16,14,14,255)); inn=c+(poly-c)*A(.955,.90); d.polygon(S(inn),fill=(150,22,20,255))
    # tongue
    d.polygon(S(c+(poly-c)*A(.62,.40)+A(-.02,.10)),fill=(196,52,46,255))
    def teeth(curve,n,L,sg):
        cv=c+(curve-c)*A(.955,.90); t=np.linspace(0,len(cv)-1,n+1)
        for a,b in zip(t[:-1],t[1:]):
            p=np.array([cv[int(round(k))] for k in np.linspace(a,b,6)]); m=(p[0]+p[-1])/2; dr=c+A((m[0]-c[0])*.55,0)-m; dr/=np.linalg.norm(dr*A(1,.52))+1e-9; l=L*np.linalg.norm((p[-1]-p[0])*A(1,.52)); tip=m+dr*l
            d.polygon(S(np.concatenate([p,[tip]])),fill=(240,236,222,255),outline=(30,20,20,255))
    teeth(up,13,1.75,1); teeth(lo[:-14],14,1.7,-1)
    return np.asarray(im.resize((s,h),Image.LANCZOS)).astype(F)/255
def eye(px=300,yellow=False):
    im=Image.new('RGBA',(px*2,px*2),(15,15,15,0)); d=ImageDraw.Draw(im); s=px*2
    d.ellipse((4,s*.12,s-4,s*.88),fill=(15,14,14,255)); d.ellipse((s*.07,s*.18,s*.93,s*.82),fill=(244,240,228,255)); d.ellipse((s*.42,s*.24,s*.86,s*.70),fill=(176,30,26,255)); d.ellipse((s*.55,s*.34,s*.76,s*.58),fill=(10,10,10,255))
    return np.asarray(im.resize((px,px),Image.LANCZOS)).astype(F)/255

# ------------------------------------------------------------------ surface structure
class Skin:
    """classifies hull texels (0 fuselage 1 wing 2 tailplane 3 fin) and draws panel lines, rivets, waviness"""
    def __init__(s,p,reg,seed=1):
        s.p=p; P,N=p.P,p.N; s.hull=np.isin(p.part,(0,)); s.reg=np.full(len(P),-1,np.int8); r=reg(P,N); s.reg[s.hull]=r[s.hull]; s.d=np.full(len(P),9.,F); s.rv=np.full(len(P),9.,F); s.cell=np.zeros(len(P),np.int64); s.rng=np.random.default_rng(seed)
    def prof(s,mask,ax,n=160):
        """leading / trailing edge as a function of span"""
        P=s.p.P[mask]; t=np.abs(P[:,ax]); a,b=t.min(),t.max(); k=np.clip(((t-a)/(b-a)*n).astype(int),0,n-1); le=np.full(n,-9.); te=np.full(n,9.); np.maximum.at(le,k,P[:,1]); np.minimum.at(te,k,P[:,1])
        x=np.arange(n); ok=(le>-9)&(te<9)
        def fit(v):  # straight taper through the middle of the panel, ignores fillets, tips and guns
            q=ok&(x>n*.12)&(x<n*.80); xs,vs=x[q],v[q]
            for _ in range(6): k=np.polyfit(xs,vs,1); r=np.abs(np.polyval(k,xs)-vs); z=r<=max(np.median(r)*2.5,.004); xs,vs=xs[z],vs[z]
            return k
        tq=(t-a)/(b-a)*n-.5; return a,b,np.polyval(fit(le),tq).astype(F),np.polyval(fit(te),tq).astype(F),t
    def line(s,m,dist,cell=None,mul=1):
        s.d[m]=np.minimum(s.d[m],dist)
        if cell is not None: s.cell[m]=s.cell[m]*31+cell*mul+7
    def rivets(s,m,dist,along,pitch=.045,off=.014):
        a=np.abs((along/pitch)%1-.5)*pitch; r=np.hypot(np.minimum(np.abs(dist-off),9),a); s.rv[m]=np.minimum(s.rv[m],r)
    def wing(s,region=1,ax=0,chords=(.13,.34,.64),pitch=(.95,.62,.8),jitter=.12,rib=True):
        m=s.reg==region; a,b,le,te,t=s.prof(m,ax); ch=np.maximum(le-te,.05); c=(le-s.p.P[m][:,1])/ch; up=(s.p.N[m][:,2]>0) if ax==0 else (s.p.N[m][:,0]>0)
        for q in chords: s.line(m,np.abs(c-q)*ch); s.rivets(m,np.abs(c-q)*ch,t)
        band=np.digitize(c,chords); cell=band.astype(np.int64)*2+up
        for bd in range(len(chords)+1):
            pt=pitch[bd%len(pitch)]; st=[a+pt*.6]; 
            while st[-1]<b-.15: st.append(st[-1]+pt*(1+s.rng.uniform(-jitter,jitter)))
            st=np.array(st[:-1],F)
            if len(st)==0: continue
            q=band==bd; i=np.searchsorted(st,t[q]); dd=np.minimum(np.abs(t[q]-st[np.clip(i,0,len(st)-1)]),np.abs(t[q]-st[np.clip(i-1,0,len(st)-1)])); mm=np.nonzero(m)[0][q]
            s.line(mm,dd); s.rivets(mm,dd,s.p.P[mm][:,1]); cell[q]+=i*17
            if rib: # rivet rows only (hidden ribs)
                r2=np.abs(((t[q]-a)/(pt/3))%1-.5)*(pt/3); r2=np.abs(pt/6-r2); s.rv[mm]=np.minimum(s.rv[mm],np.hypot(r2,np.abs((s.p.P[mm][:,1]/.05)%1-.5)*.05))
        s.cell[m]=cell*7+region*1009+(s.p.P[m][:,ax]>0)*3; s.c=np.zeros(len(s.p.P),F); s.c[m]=c; return c
    def fuselage(s,stations,angles,zc=None,region=0,xc=0.):
        m=s.reg==region; P=s.p.P[m].copy(); P[:,0]=np.abs(P[:,0])-xc if xc else P[:,0]; y=P[:,1]; n=200; lo,hi=y.min(),y.max(); k=np.clip(((y-lo)/(hi-lo)*n).astype(int),0,n-1); a=np.full(n,9.); b=np.full(n,-9.)
        cen=np.abs(P[:,0])<.5; np.minimum.at(a,k[cen],P[cen,2]); np.maximum.at(b,k[cen],P[cen,2]); ok=b>-9; x=np.arange(n); a=np.interp(x,x[ok],a[ok]); b=np.interp(x,x[ok],b[ok]); mid=gaussian_filter1d((a+b)/2,22); z0=np.interp((y-lo)/(hi-lo)*n,x,mid) if zc is None else zc
        st=np.array(sorted(stations),F); i=np.searchsorted(st,y); dd=np.minimum(np.abs(y-st[np.clip(i,0,len(st)-1)]),np.abs(y-st[np.clip(i-1,0,len(st)-1)])); r=np.hypot(P[:,0],P[:,2]-z0); th=np.degrees(np.arctan2(np.abs(P[:,0]),P[:,2]-z0))
        s.line(m,dd); s.rivets(m,dd,np.radians(th)*r); an=np.array(angles,F); cell=i.astype(np.int64)*13
        for jj in(0,1):  # stagger longitudinal seams between bays
            q=(i%2)==jj; aa=an if jj==0 else an[::2]; d2=np.abs(th[q][:,None]-aa[None])*np.pi/180*r[q][:,None]; mm=np.nonzero(m)[0][q]; k2=d2.min(1); s.line(mm,k2); s.rivets(mm,k2,y[q]); cell[q]+=np.searchsorted(aa,th[q])*3
        s.cell[m]=cell+(P[:,0]>0)*1; return th
    def hatch(s,mask,cx,cy,hx,hy,ax=(0,1),r=.03):
        """rounded access panel with fasteners"""
        P=s.p.P[mask]; qx=np.abs(P[:,ax[0]]-cx)-hx+r; qy=np.abs(P[:,ax[1]]-cy)-hy+r; e=np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0)-r; s.d[mask]=np.minimum(s.d[mask],np.abs(e)); per=np.where(np.abs(qx-0)>np.abs(qy),P[:,ax[1]],P[:,ax[0]]); ins=np.abs(e+.018); s.rv[mask]=np.minimum(s.rv[mask],np.hypot(ins,np.abs((per/.07)%1-.5)*.07)*np.where(e<0,1,9)); idx=np.nonzero(mask)[0][e<0]; s.cell[idx]+=int(cx*977+cy*3571)%997
    def cutline(s,p0,p1,ax=0,ext=0):
        """dark gap along a control surface hinge"""
        a=np.asarray(p0,F); b=np.asarray(p1,F); i=[ax,1]; ba=(b-a)[i]; q=s.p.P[:,i]-a[i]; L=np.linalg.norm(ba); t=q@ba/L; dd=np.abs(q@A(-ba[1],ba[0])/L); m=(t>0)&(t<L)&s.hull&(s.reg>0); s.d[m]=np.minimum(s.d[m],dd[m]*.35)
        for e in(0,L): m2=(np.abs(t-e)<.05)&(q@A(-ba[1],ba[0])/L*(1 if ba[0]*1>0 else -1)<0)&s.hull&(s.reg>0); s.d[m2]=np.minimum(s.d[m2],np.abs(t[m2]-e)*.5)
    def finish(s,dirt=.5,tint=.05,wave=.0011,line_dark=.42,chip=0.,chipcol=(.72,.73,.74),streak=.18,rough=.42,gloss_var=.12,rivet=1.,seed=5,depth=.0016):
        p=s.p; h=s.hull; w=max(.0026,p.px*.8); P=p.P; ln=np.exp(-(s.d/w)**2)*h; wide=np.exp(-(s.d/.016)**2)*h; rr=max(.0042,p.px*1.1); rv=ss(rr*1.5,rr*.5,s.rv)*h*rivet
        t=np.sin(s.cell*12.9898)*43758.5453; t=(t-np.floor(t)).astype(F)-.5
        n1=fbm(P,(2.2,1.6,2.2),4,seed); st=fbm(P,(22.,.9,22.),3,seed+9); fine=fbm(P,(55.,45.,55.),2,seed+17); grime=fbm(P,(6.,3.,6.),4,seed+4)
        k=(1+tint*2*t+(n1-.5)*tint*1.6+(fine-.5)*.035); p.alb[h]*=k[h][:,None]
        fade=ss(.45,.75,n1)*.07; p.mix(p.alb*.6+.4*A(.78,.77,.74),fade*h)
        dc=A(.13,.11,.09); g=np.clip(dirt*(wide*.30*ss(.25,.7,grime)+(1-p.ao)*.75*ss(.2,.7,grime)+streak*ss(.56,.8,st)*ss(.3,.7,grime)),0,.85)*h; p.mix(dc,g)
        p.mix(A(.05,.05,.05),ln*line_dark); p.mix(A(.10,.10,.10),rv*.16)
        p.rough[h]=np.clip(rough+(n1-.5)*gloss_var*2+(fine-.5)*.10+g*.55+t*.05,.08,.95)[h]
        if chip>0:
            e=ss(.50,.62,p.point)*np.where((s.reg==0)|(p.N[:,1]>.25),1,.45); c0=ss(.42,.68,fbm(P,(1.6,1.6,1.6),2,77)); c1=noise(P,42,3)*.6+noise(P,95,4)*.4; edge=np.clip(e*1.2+ln*.35+rv*.3+getattr(s,'chipmask',0),0,1.6); q=ss(1.02,1.1,edge*.62*chip*(.55+.5*c0)+c1*.72)*h; p.mix(A(*chipcol),q*.92); p.metal+=(1-p.metal)*q*.9; p.rough+=(.34-p.rough)*q; p.h-=q*.00025; s.chips=q
        p.h+=(-ln*depth+rv*.0007*rivet+wave*(noise(P,(5.5,3.2,5.5),21)-.5)*2+.00012*(fine-.5))*h
        s.ln=ln; s.g=g; s.st=st; s.n1=n1; return s
    def soot(s,origin,length,width,strength=.7,mask=None,col=(.05,.045,.04),spread=.10,vert=2,drop=0.):
        """exhaust / gun smoke drawn backwards (-Y) from origin"""
        p=s.p; m=s.hull if mask is None else (s.hull&mask); b=origin[1]-p.P[:,1]; ot=0 if vert==0 else 2; i=np.nonzero(m&(b>-.12)&(b<length)&(np.abs(p.P[:,ot]-origin[ot])<3*(width+spread*length)))[0]
        if len(i)==0: return
        b=b[i]; w=width+np.maximum(b,0)*spread; lat=(p.P[i,ot]-origin[ot]+drop*np.maximum(b,0))/w; near=np.exp(-lat**2)*ss(-.12,.05,b)*np.clip(1-b/length,0,1)**1.3; q=np.clip(near*(.55+.9*fbm(p.P[i],(16.,1.3,16.),3,31))*strength,0,.95)
        p.alb[i]+=(np.asarray(col,F)-p.alb[i])*q[:,None]; p.rough[i]+=(.85-p.rough[i])*q*.8; p.metal[i]*=1-q*.8
def common(p,s,id):
    """non-hull parts: propeller, tyres, interior, exhaust, pilot"""
    P=p.P; pr=p.part==1; fine=noise(P,60,2); n=fbm(P,9,3,8)
    k=p.part==2; p.alb[k]=np.clip(p.alb[k]*.8*(.85+.3*n[k])[:,None],.02,1); p.rough[k]=.7
    k=p.part==4; l=p.src.mean(1); p.alb[k]=np.clip(p.src[k]*.8*(.8+.4*n[k])[:,None],.03,.8); p.rough[k]=np.where(l[k]<.35,.88,.45); 
    k=p.part==5; p.alb[k]=(A(.23,.17,.13)*(.55+.9*n[k])[:,None]+A(.10,.04,.0)*ss(.5,.8,fine[k])[:,None]); p.rough[k]=.62; p.metal[k]=.65
    k=p.part==6; ln=p.src.mean(1)[k]; p.alb[k]=A(.17,.175,.18)*(.6+.8*n[k])[:,None]; p.rough[k]=.45+.2*n[k]; p.metal[k]=.55
    k=p.part==3; f=np.maximum(np.abs(((P[k]*A(260,260,260))%1)-.5).max(1),0); p.alb[k]=p.src[k]*(.88+.24*n[k])[:,None]; lum=p.src[k].mean(1); p.rough[k]=np.where(lum>.75,.35,np.where(lum<.06,.10,.88)); p.h[k]+=.0006*(noise(P,26,5)[k]-.5)
def props(p,cg,rad,tip=(.85,.62,.06),blade=(.055,.055,.06),spin=None,rough=.45,tipw=.10,metal=0.,yb=None):
    """blades: dark paint, coloured tip, abraded leading edge, spinner colour"""
    k=p.part==1; P=p.P; r=np.hypot(P[:,0],P[:,2]-cg); b=k&(r>rad*.0) ; sp=k&(r<spin[1]) if spin else np.zeros_like(k); bl=k&~sp; n=fbm(P,(30,30,30),3,41)
    p.alb[bl]=A(*blade)*(.8+.5*n[bl])[:,None]; p.rough[bl]=rough+.15*(n[bl]-.5); p.metal[bl]=metal; tm=bl&(r>rad*(1-tipw)); p.alb[tm]=A(*tip)*(.85+.25*n[tm])[:,None]; p.metal[tm]=0
    w=ss(.52,.75,n)*ss(rad*.45,rad*.95,r)*bl*.55; p.mix(A(.55,.55,.55),w*ss(.5,.6,p.point)); 
    if spin: p.alb[sp]=A(*spin[0])*(.93+.12*n[sp])[:,None]; p.rough[sp]=.32; p.metal[sp]=spin[2] if len(spin)>2 else 0
def side(p,s,img,y,z,w,mask=None,region=(0,),alpha=1.):
    """decal readable from both sides; img faces the viewer"""
    h=w*img.shape[0]/img.shape[1]; rg=np.isin(s.reg,region)
    for sg in(1,-1): p.decal(img,(0,y,z),(0,sg,0),(0,0,1),(w,h),rg&(p.P[:,0]*sg>0)&(p.N[:,0]*sg>.15)&(True if mask is None else mask),alpha)
def topd(p,s,img,x,y,w,up=1,rot=False,region=(1,),alpha=1.):
    h=w*img.shape[0]/img.shape[1]; rg=np.isin(s.reg,region); u=(1,0,0) if up>0 else (-1,0,0); p.decal(img,(x,y,0),u,(0,1,0),(w,h),rg&(p.N[:,2]*up>.2)&(np.abs(p.P[:,0]-x)<w),alpha)

# ------------------------------------------------------------------ schemes
def warhawk(p):
    P,N=p.P,p.N; x=np.abs(P[:,0])
    def reg(P,N):
        r=np.zeros(len(P),np.int8); r[(np.abs(P[:,0])>.46+.30*ss(1.9,2.4,P[:,1])+.0)&(P[:,1]>-1.1)&(P[:,1]<2.32)&(P[:,2]<.25)]=1; r[(P[:,1]<-2.9)&(np.abs(P[:,0])>.17)&(P[:,2]>.35)&(P[:,2]<.9)]=2; r[(P[:,1]<-3.05)&(P[:,2]>.86)|(P[:,1]<-4.0)&(np.abs(P[:,0])<.12)]=3; return r
    s=Skin(p,reg,3); cam=fbm(P*A(1,1,.55),.62,3,3)+.10*(fbm(P,3.,2,6)-.5); od=hexc('4a4a34'); br=hexc('6d5a3f'); un=hexc('8d9596')
    h=s.hull; p.alb[h]=od; p.mix(br,ss(.496,.504,cam)*h)
    zl=np.where(s.reg==0,-.02+.05*np.sin(P[:,1]*1.7),-9); under=np.where(s.reg==0,ss(.02,-.02,P[:,2]-zl)*(1),np.where(s.reg==3,0,ss(.05,-.05,N[:,2]))); p.mix(un,under*h)
    s.wing(1,0,(.11,.33,.62),(.98,.66,.74)); s.wing(2,0,(.18,.45),(.5,.42)); s.wing(3,2,(.3,),(.38,.45)); th=s.fuselage([-3.35,-2.75,-2.2,-1.65,-1.05,-.55,.0,1.55,2.05,2.42,3.05,3.62,4.0],[32,68,100,140])
    c=[z for z in s.p.P[:0]]; 
    for sg in(-1,1):
        for q in((sg*1.86,1.25,.24,.30),(sg*2.75,1.35,.2,.12),(sg*4.2,1.45,.12,.10)): s.hatch((s.reg==1)&(N[:,2]>0),*q)
        for q in((sg*1.86,1.35,.24,.22),(sg*2.75,1.2,.14,.14),(sg*3.7,1.3,.10,.12)): s.hatch((s.reg==1)&(N[:,2]<0),*q)
        s.hatch((s.reg==0)&(N[:,0]*sg>.4),-1.55,.42,.16,.13,(1,2)); s.hatch((s.reg==0)&(N[:,0]*sg>.4),2.85,.02,.24,.12,(1,2))
    for a,b in(((3.12,.57),(5.16,1.02)),): 
        for sg in(-1,1): s.cutline((sg*a[0],a[1],0),(sg*b[0],b[1],0))
    s.cutline((.12,-4.1,0),(1.95,-4.1,0)); s.cutline((-1.95,-4.1,0),(-.12,-4.1,0)); s.d[(s.reg==3)]=np.minimum(s.d[s.reg==3],np.abs(P[s.reg==3][:,1]+4.0)*.35)
    # markings
    em=emblem(); side(p,s,em,-1.25,.38,.86); [topd(p,s,em,x,1.18,1.25,1) for x in(-3.9,)]; topd(p,s,em,3.9,1.18,1.25,-1)
    side(p,s,text('07',hexc('e9e4d2'),300),-2.35,.47,.72); side(p,s,text('NH-407',hexc('d8c98c'),160),-3.62,1.12,.52,region=(3,))
    band=(s.reg==0)&(np.abs(P[:,1]+2.88)<.13); p.mix(hexc('e9e4d2'),band*.96)
    s.chipmask=ss(.10,.0,np.where(s.reg==1,s.c if hasattr(s,'c') else 1,1))*.0+ss(.75,.35,np.hypot(x-.75,P[:,1]-.6))*(N[:,2]>.5)*(s.reg==1)*.45
    s.finish(dirt=.62,tint=.055,chip=1.0,rough=.56,streak=.32,line_dark=.42)
    # shark mouth over the weathering base, then a light wear
    m=(s.reg==0)&(np.abs(N[:,0])>.02); sh=shark(); wm=np.clip(1-s.chips*1.2-.18*ss(.5,.8,s.n1),0,1)
    for sg in(1,-1): p.decal(sh,(0,3.33,-.36),(0,sg,0),(0,0,1),(1.36,1.36*.52*1.12),(s.reg==0)&(P[:,0]*sg>0)&(P[:,2]<.05)&(P[:,1]<3.98)&(N[:,0]*sg>.03),wm,rough=.45); p.decal(eye(),(0,3.55,.13),(0,sg,0),(0,0,1),(.25,.17),(s.reg==0)&(P[:,0]*sg>0)&(N[:,0]*sg>.3),wm)
    p.mix(A(.05,.05,.05),s.ln*.35*(P[:,1]>2.4)*(P[:,2]<.2))
    for sg in(-1,1):
        for y in np.linspace(2.62,3.5,6): s.soot((0,y,.37),2.6,.055,.50,P[:,0]*sg>0,spread=.055,drop=.02)
        for gx in(1.725,1.855,1.985): s.soot((sg*gx,2.12,0),1.1,.035,.75,(s.reg==1),vert=0,spread=.03)
        s.soot((0,1.0,-.62),2.6,.10,.35,(s.reg==0),vert=0)
    ag=(s.reg==0)&(P[:,2]>.62)&(P[:,1]>1.15); 
    common(p,s,'warhawk'); props(p,.27,1.42,spin=(hexc('8e1f1b'),.36)); 
    # wheel wells
    w=s.hull&(s.reg==1)&(N[:,2]<-.2)&(np.minimum(np.hypot(x-1.045,P[:,1]-.965),9)<.405)&(P[:,2]>-.50); p.mix(hexc('5c5f3e')*.55,w*.9); p.rough[w]=.8

def rays(P,cx,cy,n,w=.5,ph=0.): return ss(-.012,.012,np.cos((np.arctan2(P[:,0]-cx,P[:,1]-cy)*n+ph))-math.cos(math.pi*w)*1.)
def zlin(p):
    """aerobatic scheme: white / blue / red sunburst on top, bold stripes below"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    def reg(P,N):
        x=np.abs(P[:,0]); r=np.zeros(len(P),np.int8); r[(x>.39)&(P[:,1]>-.4)&(P[:,1]<1.86)&(P[:,2]<-.1)]=1; r[(P[:,1]<-1.95)&(x>.10)&(P[:,2]>.28)&(P[:,2]<.5)]=2; r[(P[:,2]>.50)&(P[:,1]<-1.5)|(P[:,1]<-2.6)&(x<.085)]=3; return r
    s=Skin(p,reg,8); h=s.hull; W=hexc('eceae4'); B=hexc('123a86'); R=hexc('c21f26'); G=hexc('d9a53a'); p.alb[h]=W
    # wing top: rays fanning out from behind the cockpit
    top=(s.reg==1)&(N[:,2]>0); ang=np.degrees(np.arctan2(x,y+1.35)); e=np.array([31,37.5,44,49,55,59.5,66,70,78]); k=np.searchsorted(e,ang)
    col=np.array([[.925,.918,.894]]*10,F); col[1]=B; col[3]=B; col[5]=R; col[7]=R; 
    def bands(m,ang,e,col,soft=.12):
        a=ang[m]; o=col[0][None].repeat(len(a),0)
        for i,t in enumerate(e): o+=(col[i+1]-o)*ss(t-soft,t+soft,a)[:,None]
        p.alb[m]=o
    bands(top,ang,e,col); bot=(s.reg==1)&(N[:,2]<=0); st=ss(-.02,.02,np.sin((y+.34*x)*np.pi/.36)); p.alb[bot]=(B+(W-B)*st[:,None])[bot]
    tt=(s.reg==2)&(N[:,2]>0); a2=np.degrees(np.arctan2(x,y+3.6)); bands(tt,a2,np.array([24,36,46,56,66]),np.array([W,B,W,R,W,W],F)); tb=(s.reg==2)&(N[:,2]<=0); p.alb[tb]=(B+(W-B)*ss(-.02,.02,np.sin((y+.34*x)*np.pi/.30))[:,None])[tb]
    # fuselage: blue belly sweeping up to the fin, red + gold cheat line
    f=(s.reg==0)|(s.reg==3); c=-.02-.10*np.clip(y-1.6,0,2)+.0*y+np.where(y<.2,(np.clip(.2-y,0,9)/2.8)**2.1*1.30,0); d=z-c
    p.mix(B,(ss(.006,-.006,d)*f)); p.mix(R,ss(-.006,.006,d-.035)*ss(.006,-.006,d-.115)*f); p.mix(G,ss(-.004,.004,d-.135)*ss(.004,-.004,d-.155)*f)
    p.mix(hexc('16181c'),ss(.235,.255,z)*ss(1.0,1.05,y)*(x<.33)*(s.reg==0)*.97)
    s.wing(1,0,(.16,.56),(.9,.75,.8)); s.wing(2,0,(.45,),(.6,.5)); s.wing(3,2,(.4,),(.6,.5)); s.fuselage([-2.4,-1.75,-1.05,-.35,1.05,1.82,2.3],[55,120])
    for sg in(-1,1): s.cutline((sg*2.51,.71,0),(sg*4.19,.775,0)); s.cutline((sg*1.05,.66,0),(sg*2.5,.70,0)); s.hatch((s.reg==0)&(N[:,0]*sg>.4),-1.35,.02,.14,.12,(1,2)); s.hatch((s.reg==0)&(N[:,0]*sg>.4),2.12,-.05,.12,.10,(1,2))
    s.cutline((.1,-2.565,0),(1.75,-2.585,0)); s.cutline((-1.75,-2.585,0),(-.1,-2.565,0))
    side(p,s,text('OK-NHR',hexc('f2f0ea'),300),-.98,.02,.92); side(p,s,emblem(),-2.62,1.02,.40,region=(3,)); 
    topd(p,s,text('OK-NHR',hexc('ffffff'),300,outline=hexc('0c2759'),ow=14),2.7,1.15,1.9,-1); topd(p,s,text('7',hexc('ffffff'),400,outline=hexc('0c2759'),ow=16),-3.55,1.15,.42,1)
    s.finish(dirt=.22,tint=.018,wave=.0007,chip=.35,rough=.20,gloss_var=.05,streak=.10,line_dark=.34,rivet=.55)
    for sg in(-1,1): s.soot((sg*.28,2.2,0),3.4,.05,.55,(s.reg==0)&(z<-.2),vert=0,spread=.05)
    common(p,s,'zlin'); g=(p.part==0)&(s.reg==0)&(z<-.42)&(x>.42); props(p,-.02,.98,tip=(.85,.85,.82),blade=(.06,.06,.065),spin=(hexc('c21f26'),.20),rough=.3,tipw=.12)
    st=(p.part==0)&(z<-.53)&(y>1.6)&(x>.35); p.alb[st]=W*.97; p.rough[st]=.25
def mb5(p):
    """polished metal racer, dark blue spine and nose, red bands"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    def reg(P,N):
        x=np.abs(P[:,0]); r=np.zeros(len(P),np.int8); r[(x>.57)&(P[:,1]>-.75)&(P[:,1]<2.35)&(P[:,2]<.1)]=1; r[(P[:,1]<-3.02)&(x>.13+.05*ss(-3.6,-3.,P[:,1]))&(P[:,2]>.36)&(P[:,2]<.62)]=2; r[(P[:,2]>.80)&(P[:,1]<-3.6)|(P[:,1]<-4.95)&(x<.12)]=3; return r
    s=Skin(p,reg,12); h=s.hull; M=A(.77,.775,.78); p.alb[h]=M; p.metal[h]=1.; B=hexc('10264f'); R=hexc('b3201f'); W=hexc('eae7de'); pw=np.zeros(len(P),F)
    def paint(c,w): p.mix(c,w); pw[:]=np.maximum(pw,w)
    c=.30+np.where(y>1.2,-(np.clip(y-1.2,0,9)*.085),0)-np.where(y<-3,(np.clip(-3-y,0,9))*.35,0); f=(s.reg==0); paint(B,ss(-.006,.006,z-c)*f); paint(R,(ss(-.004,.004,z-c+.075)*ss(.004,-.004,z-c+.02))*f)
    paint(B,(s.reg==3)*1.); paint(B,ss(.275,.265,x)*(s.reg==2)*(z>.3)*(y<-3.02)); paint(R,((s.reg==3)&(z>1.62)&(z<1.80))*1.); paint(W,((s.reg==3)&(z>1.56)&(z<=1.62)|(s.reg==3)&(z>=1.80)&(z<1.86))*1.)
    for a,b,cc in((4.35,5.4,B),(4.12,4.25,R)): paint(cc,((s.reg==1)&(x>a)&(x<b))*1.)
    paint(B,((s.reg==2)&(x>1.75))*1.); paint(R,((s.reg==2)&(x>1.6)&(x<1.68))*1.); paint(hexc('15171b'),(f&(z>.52-.03*(y-1.8))&(y>1.65)&(x<.32))*.96); paint(hexc('24262a'),((s.reg==1)&(N[:,2]>.3)&(x<.95)&(y>-.45)&(y<1.4))*.92)
    s.wing(1,0,(.12,.38,.66),(1.02,.68,.78)); s.wing(2,0,(.2,.48),(.55,.5)); s.wing(3,2,(.33,),(.42,.5)); s.fuselage([-4.3,-3.6,-2.95,-2.3,-1.65,-1.0,-.3,1.6,2.25,2.95,4.45],[28,62,96,135])
    for sg in(-1,1):
        for q in((sg*2.77,1.15,.22,.28),(sg*3.28,1.12,.2,.28),(sg*4.0,1.3,.12,.10)): s.hatch((s.reg==1)&(N[:,2]>0),*q)
        s.hatch((s.reg==1)&(N[:,2]<0),sg*3.0,1.1,.3,.25); s.cutline((sg*3.18,.26,0),(sg*5.2,.61,0)); s.cutline((sg*.16,-4.13,0),(sg*2.4,-4.13,0)); s.hatch((s.reg==0)&(N[:,0]*sg>.4),3.6,-.12,.45,.17,(1,2)); s.hatch((s.reg==0)&(N[:,0]*sg>.4),-2.0,.1,.15,.13,(1,2))
        q=(s.reg==1)&(N[:,2]<0); import build; d=build.sdf(P[q][:,0],P[q][:,1],[('c',sg*1.07,1.17,sg*1.071,1.17,.5),('c',sg*1.3,1.2,sg*2.4,1.46,.17)]); s.d[q]=np.minimum(s.d[q],np.abs(d))
    s.d[s.reg==3]=np.minimum(s.d[s.reg==3],np.abs(y[s.reg==3]+4.95)*.6)
    # panel to panel variation of the bare metal
    t=np.sin(s.cell*78.233)*43758.5; t=(t-np.floor(t)).astype(F); br=fbm(P,(3.,60.,60.),3,51); bare=(1-pw)*h; p.metal*=(1-pw*1.); p.alb+=((M*(.80+.24*t)[:,None]*(.95+.10*br)[:,None])-p.alb)*bare[:,None]
    side(p,s,emblem(),-1.75,.0,.92); topd(p,s,emblem(),-3.75,1.25,1.25,1); topd(p,s,emblem(),3.75,1.25,1.25,-1); side(p,s,text('5',W,400),-2.75,.02,.38); side(p,s,text('RACEK',W,200),2.45,.42,.62); topd(p,s,text('NH-5',hexc('15171b'),300),3.6,1.25,1.5,1)
    r0=.24+.20*t+.10*(br-.5); 
    s.finish(dirt=.30,tint=.02,wave=.0009,chip=.45,rough=.28,streak=.22,line_dark=.5,rivet=.8); p.rough[:]=np.where(h&(pw<.5),np.clip(r0+s.g*.5+.12*(s.n1-.5),.16,.8),p.rough); mk=h&(pw<.5); dm=np.clip(np.abs(p.alb-M*(.80+.24*t)[:,None]).max(1)*2.2-.25,0,1); p.metal[mk]=np.minimum(p.metal,1-dm)[mk]
    for sg in(-1,1):
        for yy in(3.2,3.6,4.0,4.35): s.soot((0,yy,.15),3.2,.05,.50,(P[:,0]*sg>0)&(s.reg==0),spread=.045,drop=.03)
        for gx in(2.77,3.28): s.soot((sg*gx,2.1,0),1.,.035,.65,(s.reg==1),vert=0,spread=.03)
    k=(s.reg==0)&(y<.35)&(y>-.1)&(z<-.86)&(N[:,1]>-.2)&(x<.36)&(z>-1.13)&(p.ao<.55); p.mix(A(.05,.05,.05),k*.7)
    common(p,s,'mb5'); props(p,.08,2.0,spin=(hexc('10264f'),.42)); q=(p.part==1)&(np.hypot(P[:,0],P[:,2]-.08)<.5)&(y>5.02-.02)&(y<5.02+.035)&(np.hypot(P[:,0],P[:,2]-.08)>.2); p.alb[q]=R
def trojan(p):
    """high visibility trainer: white and signal orange, black anti-glare panel"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    def reg(P,N):
        x=np.abs(P[:,0]); r=np.zeros(len(P),np.int8); fw=.74-.10*ss(1.2,-.1,P[:,1]); r[(x>fw)&(P[:,1]>-.1)&(P[:,1]<2.45)&(P[:,2]<.05)]=1; r[(P[:,1]<-2.78)&(x>.24+.10*ss(-3.6,-2.8,P[:,1]))&(P[:,2]>.08)&(P[:,2]<.36)]=2; r[(P[:,1]<-2.3)&(P[:,2]>.52-.28*ss(-2.4,-3.6,P[:,1]))&(x<.16)|(P[:,1]<-4.3)&(x<.13)]=3; return r
    s=Skin(p,reg,20); h=s.hull; W=hexc('e9e7e0'); O=hexc('e0561b'); K=hexc('17181b'); p.alb[h]=W; f=s.reg==0
    c=y+.55*(z+.2); p.mix(O,ss(-.006,.006,c-2.95)*f); p.mix(K,ss(-.004,.004,c-2.86)*ss(.004,-.004,c-2.93)*f); p.mix(O,ss(.006,-.006,c+2.55)*f); p.mix(K,ss(.004,-.004,c+2.47)*ss(-.004,.004,c+2.53)*f)
    p.mix(O,((s.reg==1)&(x>4.35))*1.); p.mix(K,((s.reg==1)&(x>4.22)&(x<4.30))*1.); p.mix(O,((s.reg==2)&(x>1.45))*1.); p.mix(K,((s.reg==2)&(x>1.35)&(x<1.40))*1.)
    p.mix(O,(s.reg==3)*1.); p.mix(W,((s.reg==3)&(np.mod(z*1.-(y+4.)*.35,.42)<.21)&(y<-4.32+.0-(z-0)*.095))*1.)
    p.mix(K,(f&(z>.40+.0*(y-3))&(y>2.2)&(x<.36+.0*y))*.97); p.mix(K,((s.reg==1)&(N[:,2]>.3)&(x<1.15)&(y>.55)&(y<2.1))*.9)
    s.wing(1,0,(.12,.36,.68),(1.05,.7,.8)); s.wing(2,0,(.2,.5),(.55,.5)); s.wing(3,2,(.3,),(.45,.5)); s.fuselage([-3.9,-3.3,-2.6,-1.95,-1.35,-.75,2.35,2.95,3.45,3.95],[40,78,112,150])
    for sg in(-1,1):
        for q in((sg*2.6,1.35,.2,.22),(sg*4.0,1.5,.12,.12)): s.hatch((s.reg==1)&(N[:,2]>0),*q); s.hatch((s.reg==1)&(N[:,2]<0),*q)
        s.cutline((sg*3.73,.83,0),(sg*5.91,.955,0)); s.cutline((sg*.27,-3.6,0),(sg*2.5,-3.66,0)); s.hatch(f&(N[:,0]*sg>.4),-1.6,.1,.16,.15,(1,2)); s.hatch(f&(N[:,0]*sg>.4),1.6,-.45,.2,.14,(1,2)); s.hatch(f&(N[:,0]*sg>.4),3.2,.1,.2,.2,(1,2))
    s.cutline((0,-4.2,-.6),(0,-4.44,1.9)); q=s.reg==3; yy=-4.2-(z+.63)*.0848; s.d[q]=np.minimum(s.d[q],np.abs(y[q]-yy[q])*.35)
    for sh in([('b',-.21,1.97,.21,3.62)],[('b',.12,.86,1.45,1.64)],[('b',-1.45,.86,-.12,1.64)]):
        import build; q=(N[:,2]<-.3)&h; d=build.sdf(P[q][:,0],P[q][:,1],sh); s.d[q]=np.minimum(s.d[q],np.abs(d)); 
    side(p,s,emblem(),-1.55,-.12,.95); topd(p,s,emblem(),-3.35,1.45,1.35,1); topd(p,s,emblem(),3.35,1.45,1.35,-1); side(p,s,text('LETECKÁ ŠKOLA',K,220),.35,.18,1.75); side(p,s,text('28',W,400,outline=K,ow=12),3.42,.12,.55); topd(p,s,text('28',K,400),3.3,1.4,1.15,1)
    s.finish(dirt=.42,tint=.022,wave=.0009,chip=.6,rough=.34,gloss_var=.08,streak=.24,line_dark=.42,rivet=.75)
    for sg in(-1,1):
        for zz in(-.35,-.25,-.45): s.soot((0,3.5,zz),4.6,.08,.55,(P[:,0]*sg>0)&(P[:,2]<.25),spread=.05,drop=.03)
    s.soot((0,2.0,0),3.,.12,.3,f&(z<-.8),vert=0)
    common(p,s,'trojan'); props(p,-.26,1.42,tip=(.86,.84,.80),spin=((.62,.63,.64),.13,.9))
def viper(p):
    """jet trainer: deep blue with a white / red arrow"""
    P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    def reg(P,N):
        x=np.abs(P[:,0]); r=np.zeros(len(P),np.int8); r[(x>.50+.52*ss(.75,1.0,P[:,1]))&(P[:,1]>-1.3)&(P[:,1]<1.2)&(P[:,2]<-.45)]=1; r[(P[:,1]<-3.75)&(x>.44)&(P[:,2]>-.5)&(P[:,2]<-.05)]=2; r[(P[:,2]>.10)&(P[:,1]<-2.3)&(x<.2)]=3; return r
    s=Skin(p,reg,31); h=s.hull; B=hexc('0f2a5c'); W=hexc('e8e6df'); R=hexc('c0231f'); G=hexc('d8a83c'); p.alb[h]=B; f=(s.reg==0)|(s.reg==3)
    c=-.98+.060*(5.4-y)+.012*np.clip(-y,0,9)**1.7; t=np.clip((5.2-y)/8,0,1); a=.02+.30*t; d=(z-c); p.mix(W,ss(-.005,.005,d)*ss(.005,-.005,d-a)*(s.reg==0)); p.mix(R,ss(-.005,.005,d-a-.02)*ss(.005,-.005,d-a-.02-.14*t)*(s.reg==0)); 
    k=np.mod(z*.85-(y+4.2)*.62,.9); p.mix(W,((s.reg==3)&(k<.30))*1.); p.mix(R,((s.reg==3)&(k>.34)&(k<.50))*1.)
    e=y+.42*x; p.mix(W,((s.reg==1)&(e>1.02)&(e<1.42))*1.); p.mix(R,((s.reg==1)&(e>1.46)&(e<1.62))*1.); q=(s.reg==1)&(N[:,2]<0); p.mix(W,(q&(x>3.9))*1.); e2=y+.35*x; p.mix(W,((s.reg==2)&(x>1.35))*1.); p.mix(R,((s.reg==2)&(x>1.2)&(x<1.3))*1.)
    p.mix(hexc('121316'),((s.reg==0)&(z>-.40-.115*(y-3.45))&(y>3.45)&(x<.27))*.97)
    s.wing(1,0,(.15,.42,.70),(.85,.6,.7)); s.wing(2,0,(.25,.55),(.5,.5)); s.wing(3,2,(.33,),(.4,.45)); s.fuselage([-4.75,-4.2,-3.5,-2.9,-2.3,-1.7,-1.1,-.5,.15,.8,4.15,4.7],[35,75,110,150])
    for sg in(-1,1):
        s.cutline((sg*3.3,-.685,0),(sg*4.985,-.775,0)); s.cutline((sg*.47,-4.745,0),(sg*2.1,-4.87,0)); s.hatch((s.reg==0)&(N[:,0]*sg>.3),4.45,-.72,.2,.10,(1,2)); s.hatch((s.reg==0)&(N[:,0]*sg>.3),-1.95,-.55,.22,.15,(1,2)); s.hatch((s.reg==0)&(N[:,0]*sg>.3),-3.2,-.45,.16,.12,(1,2)); s.hatch((s.reg==1),sg*2.0,.25,.16,.14)
        import build; q=(N[:,2]<-.3)&(s.reg==1); d=build.sdf(P[q][:,0],P[q][:,1],[('b',min(sg*.95,sg*1.62),-.35,max(sg*.95,sg*1.62),.4)]); s.d[q]=np.minimum(s.d[q],np.abs(d))
    q=s.reg==3; yy=-3.95-(z-.09)*.25; s.d[q]=np.minimum(s.d[q],np.abs(y[q]-yy[q])*.35)
    side(p,s,emblem(ring='ffffff',field='0f2a5c',peak='e8e6df',snow='c0231f'),-3.55,.62,.62,region=(3,)); topd(p,s,emblem(),-3.0,.05,1.0,1); topd(p,s,emblem(),3.0,.05,1.0,-1); side(p,s,text('NAD HŘEBENY',W,240),1.9,-.42,1.5); side(p,s,text('39',W,300),4.95,-.83,.27)
    s.finish(dirt=.25,tint=.03,wave=.0007,chip=.35,rough=.22,gloss_var=.06,streak=.12,line_dark=.42,rivet=.5)
    noz=h&(y<-4.95)&(s.reg==0)&(z<-.28); n=fbm(P,(8,30,8),3,61); m=noz*ss(-4.95,-5.1,y); p.alb+=((A(.36,.33,.31)*(.7+.6*n)[:,None]+A(.05,.02,-.01)*n[:,None])-p.alb)*m[:,None]; p.metal+=(.9-p.metal)*m; p.rough+=(.42-p.rough)*m; ins=noz&(p.ao<.5); p.mix(A(.03,.03,.03),ins*.85)
    common(p,s,'viper')
SCHEMES=dict(warhawk=warhawk,zlin=zlin,mb5=mb5,trojan=trojan,viper=viper)
def upsample(m,res):
    r=m['pos'].shape[0]
    if r==res: return m
    ok=(m['pos'][...,3]>.5).astype(np.uint8)
    for k in list(m):
        near=k in('part','mat'); v=cv2.resize(m[k],(res,res),interpolation=cv2.INTER_NEAREST if near else cv2.INTER_LINEAR); m[k]=v if v.ndim==3 else v[...,None]
    m['pos'][...,3]=cv2.resize(ok,(res,res),interpolation=cv2.INTER_NEAREST); return m
def run(id,wk,cfg):
    res=int(os.environ.get('RES',cfg['res'])); ssaa=int(os.environ.get('SSAA','2')) if res<4096 else 1; m=upsample(dict(np.load(f'{wk}/{id}.npz')),res*ssaa);  p=Paint(m,res*ssaa); p.out=res; print('px',p.px,'texels',len(p.m)); SCHEMES[id](p); p.save(f'{wk}/{id}',size=res,ao_in_alb=.45)
