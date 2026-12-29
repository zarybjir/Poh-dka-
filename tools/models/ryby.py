"""Modely ryb z vědeckých ilustrací: výřez obrázku -> albedo + normálová mapa -> nafouknutá síť (GLB).
Použití: ryby.py maska|tex|geo|index|nahled [id ...]
  maska  oddělí rybu od papíru, uloží čistý obrázek (RGBA, čumák vlevo) a náhled se souřadnicovou sítí
  tex    <id>.webp a <id>_n.webp
  geo    <id>.glb (osy Godotu: Y nahoru, čumák k -Z, délka 1)
  index  index.json
Parametry druhů jsou v ryby.json. Souřadnice obrysů, ploutví a oka jsou v tisícinách šířky hotového obrázku (x doprava, y dolů).
Barva vrcholů: R = oko (lesk), G = tenkost ploutve (průsvit), B = slepá strana platýse."""
import os, sys, json, struct
for k in ('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS'): os.environ.setdefault(k,'2')
import numpy as np, cv2
cv2.setNumThreads(2)
TADY=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.normpath(TADY+'/../../game/models/ryby')
W0=os.environ.get('RYBY_PRAC','/tmp/claude-0/s/607502375828/scratchpad/ryby'); SRC=W0+'/src'; TMP=W0+'/tmp'; NET=W0+'/net'
OKRAJ=12/1024.
CFG=json.load(open(TADY+'/ryby.json'))

# ---------- maska ----------
def papir(im,ok):
    """hladký model barvy papíru (polynom 2. stupně) v Lab z bodů ok"""
    h,w=ok.shape; y,x=np.mgrid[0:h,0:w].astype(np.float32); x=x/w-.5; y=y/h-.5
    A=np.stack([np.ones_like(x),x,y,x*x,y*y,x*y],-1); lab=cv2.cvtColor(im.astype(np.float32)/255,cv2.COLOR_RGB2LAB)
    s=ok.copy()
    for _ in range(4):
        i=np.flatnonzero(s.ravel())[::max(1,int(s.sum()//40000))]
        c,*_=np.linalg.lstsq(A.reshape(-1,6)[i],lab.reshape(-1,3)[i],rcond=None)
        bg=(A@c).astype(np.float32); d=np.linalg.norm((lab-bg)*np.float32([1,1,1]),axis=-1); s=ok&(d<max(4,np.median(d[ok])*3))
    return bg,d
def sit(im):
    import sys; sys.path.insert(0,NET+'/lib')
    import onnxruntime as ort
    o=ort.SessionOptions(); o.intra_op_num_threads=2; o.inter_op_num_threads=1
    n=ort.InferenceSession(NET+'/isnet.onnx',o,providers=['CPUExecutionProvider'])
    x=(cv2.resize(im,(1024,1024),interpolation=cv2.INTER_AREA).astype(np.float32)/255-.5).transpose(2,0,1)[None]
    p=n.run(None,{n.get_inputs()[0].name:x})[0][0,0]; p=(p-p.min())/(np.ptp(p)+1e-6)
    return cv2.resize(p,im.shape[1::-1],interpolation=cv2.INTER_LINEAR)
def poly(m,ps,v,k):
    for p in ps: cv2.fillPoly(m,[np.round(np.float32(p)*k).astype(np.int32)],v)
def vypln(m):
    f=np.zeros((m.shape[0]+4,m.shape[1]+4),np.uint8); f[2:-2,2:-2]=m; g=f.copy(); cv2.floodFill(g,None,(0,0),1); return (f|(1-g))[2:-2,2:-2]
def nej(m,vse=0):
    n,l,s,_=cv2.connectedComponentsWithStats(m,connectivity=8)
    if n<2: return m
    a=s[1:,4]; keep=[i+1 for i in range(n-1) if a[i]==a.max() or (vse and a[i]>vse*a.max())]; return np.isin(l,keep).astype(np.uint8)
def maska(id):
    c=CFG[id]; z=c['zdroj']; im=cv2.cvtColor(cv2.imread(SRC+'/'+z['soubor'],cv2.IMREAD_COLOR),cv2.COLOR_BGR2RGB); H,W=im.shape[:2]
    if c.get('rot'):
        M=cv2.getRotationMatrix2D((W/2,H/2),c['rot'],1); im=cv2.warpAffine(im,M,(W,H),flags=cv2.INTER_AREA,borderMode=cv2.BORDER_REPLICATE)
    a=c.get('vyrez',[0,0,1,1]); im=im[int(a[1]*H):int(a[3]*H),int(a[0]*W):int(a[2]*W)]
    if c.get('zrcadlit'): im=im[:,::-1].copy()
    s=min(1,2600/im.shape[1]); 
    if s<1: im=cv2.resize(im,None,fx=s,fy=s,interpolation=cv2.INTER_AREA)
    H,W=im.shape[:2]; k=W/1000; g=c.get('maska',{})
    fp=TMP+f'/{id}_sit.npy'; key=f'{im.shape}{a}{c.get("rot")}{z["soubor"]}'
    if os.path.exists(fp) and os.path.exists(fp+'.k') and open(fp+'.k').read()==key: p=np.load(fp).astype(np.float32)
    else: p=sit(im); np.save(fp,p.astype(np.float16)); open(fp+'.k','w').write(key)
    r=int(W*.012)|1; okp=cv2.dilate((p>.05).astype(np.uint8),np.ones((r,r)))==0
    if okp.mean()<.05:
        okp[:]=False; b=max(3,int(H*.03)); okp[:b]=okp[-b:]=True; okp[:,:b]=okp[:,-b:]=True
    bg,d=papir(im,okp); d=cv2.GaussianBlur(d,(0,0),max(.6,W/2600))
    T=g.get('T',9); m=(d>T)
    pr=g.get('p',.5)            # práh sítě; body s p<pmin se zahodí i při odlišné barvě
    if g.get('jen_sit'): m=p>pr
    else: m=(m&(p>g.get('pmin',.02)))|(p>pr)
    m=m.astype(np.uint8)
    poly(m,g.get('pryc',[]),0,k); poly(m,g.get('pridat',[]),1,k)
    q=max(1,int(W*g.get('otevrit',.0006))); e=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*q+1,2*q+1))
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,e); m=vypln(m) if g.get('vyplnit',1) else m
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,e); m=nej(m,g.get('dily',0))
    poly(m,g.get('pryc2',[]),0,k)
    al=cv2.GaussianBlur(m.astype(np.float32),(0,0),max(.8,W/1500)); al=np.clip((al-.35)/.4,0,1)
    # barvy: papír -> neutrální
    b=c.get('barvy',{}); lin=(im.astype(np.float32)/255)**2.2; pb=cv2.cvtColor(bg,cv2.COLOR_LAB2RGB).clip(.05,1)**2.2
    wb=b.get('wb',.85); lin=lin/(pb**wb)*b.get('jas',.80)
    # okraj: barva papíru prosáklá na hranici se nahradí barvou zevnitř
    e=max(1,round(W*g.get('eroze',1.1)/1000)); inn=cv2.erode(m,np.ones((3,3),np.uint8),iterations=e)
    if g.get('vnitrek_d'): inn=inn&(d>g['vnitrek_d']).astype(np.uint8)
    if g.get('pridat'):                # v doplněných místech se bere jen barva ryby, ne papíru
        pm=np.zeros_like(m); poly(pm,g['pridat'],1,k); inn=inn&(1-(pm&(d<g.get('T',9)*1.2).astype(np.uint8)))
    _,lab=cv2.distanceTransformWithLabels(1-inn,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
    ys,xs=np.nonzero(inn); lut=np.zeros((lab.max()+1,3),np.float32); lut[lab[ys,xs]]=lin[ys,xs]; bl=lut[lab]
    bl=np.where(inn[...,None]>0,bl,cv2.GaussianBlur(bl,(0,0),W/500)); w=cv2.GaussianBlur(inn.astype(np.float32),(0,0),max(.7,W/2000))[...,None]*inn[...,None]; lin=lin*w+bl*(1-w)
    # tónování
    L=lin@np.float32([.2126,.7152,.0722]); lin=L[...,None]+(lin-L[...,None])*b.get('syt',1.08); lin=np.clip(lin,.002,None)
    lin=lin*np.float32(b.get('nasob',[1,1,1])); mx=lin.max(-1,keepdims=True); lin*=np.where(mx>.7,(.7+.2*(1-np.exp(-(mx-.7)/.2)))/mx,1)
    rgb=(np.clip(lin,0,1)**(b.get('gama',1.)/2.2)*255)
    # ořez podle siluety s okrajem
    ys,xs=np.nonzero(al>.5); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1; w=(x1-x0)/(1-2*OKRAJ); o=int(round(w*OKRAJ))
    print(id,'hotový->zdroj: x*%.4f%+.1f, y*%.4f%+.1f'%((w+0.)/W,(x0-o)*1000/W,(w+0.)/W,(y0-o)*1000/W),flush=True)
    A=np.dstack([rgb,al*255]); A=cv2.copyMakeBorder(A,o,o,o,o,cv2.BORDER_REPLICATE)[y0:y1+2*o,x0:x1+2*o]; mm=np.zeros(A.shape[:2],bool); mm[o:o+y1-y0,o:o+x1-x0]=True; A[~mm,3]=0
    if g.get('retus'):                 # zahladí rušivé detaily předlohy (souřadnice hotového obrázku)
        rm=np.zeros(A.shape[:2],np.uint8); poly(rm,g['retus'],255,A.shape[1]/1000); q=600/A.shape[1]; sm_=cv2.resize(np.clip(A[...,:3],0,255).astype(np.uint8),None,fx=q,fy=q,interpolation=cv2.INTER_AREA); r2=cv2.dilate(cv2.resize(rm,sm_.shape[1::-1]),np.ones((3,3)))
        r2=((r2>0)|(cv2.resize(A[...,3],sm_.shape[1::-1])<200)&(cv2.dilate(r2,np.ones((9,9)))>0)).astype(np.uint8); f=cv2.resize(cv2.inpaint(sm_,r2,4,cv2.INPAINT_TELEA),A.shape[1::-1],interpolation=cv2.INTER_CUBIC).astype(np.float32); w_=cv2.GaussianBlur(rm.astype(np.float32)/255,(0,0),A.shape[1]/500)[...,None]
        zr=A[...,:3]-cv2.GaussianBlur(A[...,:3],(0,0),A.shape[1]/250); A[...,:3]=A[...,:3]*(1-w_)+(f+np.clip(zr,-9,9))*w_
    for q_ in b.get('tonuj',[]):       # přebarvení oblasti: p body, b barva (násobek jasu), k síla, m měkkost, g gama jasu, s velikost skvrn, které se předtím zahladí (souřadnice hotového obrázku)
        tm=np.zeros(A.shape[:2],np.uint8); poly(tm,[q_['p']] if q_.get('p') else [[[-9,-9],[1009,-9],[1009,1009],[-9,1009]]],255,A.shape[1]/1000); tw=cv2.GaussianBlur(tm.astype(np.float32)/255,(0,0),max(.5,q_.get('m',6)*A.shape[1]/1000))[...,None]*q_.get('k',.7)
        if q_.get('s'):
            q=700/A.shape[1]; sm_=cv2.resize(np.clip(A[...,:3],0,255).astype(np.uint8),None,fx=q,fy=q,interpolation=cv2.INTER_AREA); f=cv2.resize(cv2.medianBlur(sm_,int(q_['s']*.7)|1),A.shape[1::-1],interpolation=cv2.INTER_CUBIC).astype(np.float32); zr=A[...,:3]-cv2.GaussianBlur(A[...,:3],(0,0),A.shape[1]/300)
            A[...,:3]=A[...,:3]*(1-tw/q_.get('k',.7))+(f+np.clip(zr,-22,22))*tw/q_.get('k',.7)
        l_=(np.clip(A[...,:3],0,255)/255)**2.2; lu=(l_@np.float32([.2126,.7152,.0722]))**q_.get('g',1.); A[...,:3]=np.clip(l_*(1-tw)+lu[...,None]*np.float32(q_['b'])*tw,0,1)**(1/2.2)*255
    # otevřená tlama: mezera mezi čelistmi dostane tmavou barvu, aby v těle nebyla díra
    m=A[...,3]>127; ws=A.shape[1]; u=int(ws*g.get('tlama',70)/1000); ma=np.maximum.accumulate; hole=(ma(m,0)&ma(m[::-1],0)[::-1]&~m); hole[:,u:]=False
    if hole.any() and not g.get('bez_tlamy'):
        hh=hole.astype(np.uint8); d=cv2.distanceTransform(hh,cv2.DIST_L2,5); f=np.clip(d/max(d.max(),1),0,1)[...,None]; A[...,:3]=np.where(hole[...,None],np.float32([92,52,46])*(1-f)+np.float32([34,18,18])*f,A[...,:3])
        A[hole,3]=255; hb=cv2.dilate(hh,np.ones((3,3)))>0; A[...,:3]=np.where(hb[...,None],cv2.GaussianBlur(A[...,:3],(0,0),1.2),A[...,:3]); A[...,3]=np.where(hb,255,A[...,3])*(A[...,3]>0)
    A=np.clip(A,0,255).astype(np.uint8); cv2.imwrite(TMP+f'/{id}.png',cv2.cvtColor(A,cv2.COLOR_RGBA2BGRA))
    if g.get('dbg',1): cv2.imwrite(TMP+f'/{id}_zdroj.jpg',mriz(im)[...,::-1])
    kresli(id)
def mriz(im,w=1500):
    s=w/im.shape[1]; im=cv2.resize(im,None,fx=s,fy=s,interpolation=cv2.INTER_AREA).copy()
    for i in range(0,1001,50):
        x=int(i*w/1000); cv2.line(im,(x,0),(x,im.shape[0]),(255,0,0) if i%100==0 else (190,190,255),1); y=x
        if y<im.shape[0]: cv2.line(im,(0,y),(w,y),(255,0,0) if i%100==0 else (190,190,255),1); 
        if i%100==0:
            cv2.putText(im,str(i),(x+2,11),0,.4,(255,0,0),1)
            if y<im.shape[0]: cv2.putText(im,str(i),(2,y-2),0,.4,(255,0,0),1)
    return im
def kresli(id):
    """náhled na zelené se sítí a obrysy z parametrů"""
    A=cv2.cvtColor(cv2.imread(TMP+f'/{id}.png',-1),cv2.COLOR_BGRA2RGBA).astype(np.float32); a=A[...,3:]/255; im=(A[...,:3]*a+np.float32([70,150,110])*(1-a)).astype(np.uint8); im=mriz(im); c=CFG[id]; k=1.5
    if 'ocas' in c:
        t=Telo(id); x=np.linspace(t.x0,t.x1,300)
        for f in(t.top,t.bot): cv2.polylines(im,[np.int32(np.stack([x,f(x)],1)*k)],False,(255,255,0),2)
        for p in c.get('prsni',[]): cv2.polylines(im,[np.int32(np.float32(p)*k)],True,(255,0,255),2)
        if 'oko' in c: cv2.circle(im,(int(c['oko'][0]*k),int(c['oko'][1]*k)),int(c['oko'][2]*k),(0,255,255),2)
        for q in c.get('par',[]): cv2.line(im,(int(q[0]*k),im.shape[0]-6),(int(q[1]*k),im.shape[0]-6),(255,0,255),4)
    cv2.imwrite(TMP+f'/{id}_sit.jpg',im[...,::-1])

# ---------- tvar těla ----------
def pchip(xs,ys):
    from scipy.interpolate import PchipInterpolator
    f=PchipInterpolator(xs,ys,extrapolate=False); a,b=xs[0],xs[-1]; return lambda x:f(np.clip(x,a,b))
PROF={'std':[(0,.26),(.04,.38),(.1,.58),(.2,.88),(.32,1),(.48,.95),(.65,.72),(.8,.44),(.92,.24),(1,.15)],
 'stihla':[(0,.30),(.04,.42),(.12,.68),(.25,.93),(.4,1),(.58,.92),(.72,.70),(.85,.42),(.94,.25),(1,.16)],   # losos, štika, barakuda
 'uhor':[(0,.45),(.03,.66),(.08,.88),(.2,1),(.5,.95),(.75,.68),(.9,.36),(1,.1)],
 'mnik':[(0,.55),(.03,.78),(.09,1),(.18,1),(.3,.92),(.45,.76),(.65,.50),(.82,.28),(1,.10)],                 # široká hlava
 'placka':[(0,.35),(.06,.55),(.15,.8),(.3,1),(.5,.95),(.7,.7),(.88,.4),(1,.2)]}
class Telo:
    """obrys těla bez ploutví: silueta mimo zadané úseky ploutví, v úsecích hladký přechod (volitelně přes body)"""
    def __init__(s,id):
        c=CFG[id]; s.c=c; A=cv2.imread(TMP+f'/{id}.png',-1); s.a=A[...,3]>127; s.H,s.W=s.a.shape; s.k=s.W/1000; s.x0=1000*OKRAJ; s.x1=c['ocas']; s.hm=1000*s.H/s.W
        t=s.a.argmax(0).astype(float); b=(s.H-s.a[::-1].argmax(0)).astype(float); e=~s.a.any(0); t[e]=b[e]=np.nan; s.st,s.sb=t/s.k,b/s.k
        s.top=s.uvnitr(s.obrys(s.st,c.get('nahore',[])),s.st,1); s.bot=s.uvnitr(s.obrys(s.sb,c.get('dole',[])),s.sb,-1)
    def obrys(s,si,us):
        xs=(np.arange(s.W)+.5)/s.k; ok=~np.isnan(si)&(xs>=s.x0)&(xs<=s.x1); pts=[]
        for u in us:
            ok&=~((xs>=u[0])&(xs<=u[1])); pts+=[tuple(p) for p in (u[2] if len(u)>2 else [])]
        x,y=xs[ok],si[ok]; g=max(3,int(s.k*6)); st=[]
        for q in np.arange(s.x0,s.x1+1,9.):      # medián po úsecích, u čumáku hustěji
            m=abs(x-q)<4.5
            if m.sum()>2: st.append((q,float(np.median(y[m]))))
        for q in s.x0+np.array([.5,2,4.5]): 
            m=abs(x-q)<1.
            if m.any(): st.append((q,float(np.median(y[m]))))
        d={round(a,1):b for a,b in st}; d.update({round(a,1):b for a,b in pts}); xx=np.array(sorted(d)); yy=np.array([d[i] for i in xx])
        return pchip(xx,yy)
    def uvnitr(s,f,si,z):
        """obrys těla nesmí přesáhnout siluetu (jinak by v těle byly díry)"""
        xs=(np.arange(s.W)+.5)/s.k; y=f(xs); m=~np.isnan(si); q=max(3,int(s.k*3))|1
        e=np.interp(xs,xs[m],si[m]*z).astype(np.float32); e=cv2.dilate(e[None],np.ones((1,q)))[0]+.6; y=np.maximum(y*z,e*1.)*z; g=cv2.GaussianBlur(y[None].astype(np.float32),(0,0),s.k*3,borderType=cv2.BORDER_REPLICATE)[0]
        w=np.clip((xs-s.x0-8)/12,0,1); y=g*w+y*(1-w); return lambda x:np.interp(x,xs,y)
    def tvar(s,x):
        t,b=s.top(x),s.bot(x); return (t+b)/2,np.maximum((b-t)/2,.6)
    def pul(s,x):
        c=s.c; q=(np.asarray(x,float)-s.x0)/(s.x1-s.x0); P=PROF[c.get('profil','std')] if isinstance(c.get('profil','std'),str) else c['profil']
        w=c['sirka']*500*pchip([p[0] for p in P],[p[1] for p in P])(q); n=c.get('cumak',.045); r=np.clip(q/n,0,1); w=w*np.sqrt(np.clip(1-(1-r)**2,0,1))
        yc,hy=s.tvar(x); return np.maximum(np.minimum(w,hy*c.get('max_pomer',1.15)),.5)

EX=2.15; MIX=.22; INS=.975
def g_tex(th): return INS*((1-MIX)*np.cos(th)+MIX*(1-2*th/np.pi))
_th=np.linspace(0,np.pi,721); _g=g_tex(_th)
def ring(th): c,s=np.cos(th),np.sin(th); return np.sign(c)*abs(c)**(2/EX),abs(s)**(2/EX)   # y, x v jednotkách poloos

# ---------- síť ----------
class Sit:
    def __init__(s): s.v=[];s.n=[];s.uv=[];s.c=[];s.f=[];s.k=0
    def add(s,v,n,uv,c,f):
        v=np.asarray(v,float); f=np.asarray(f,int); n=np.asarray(n,float); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); ar=np.linalg.norm(fn,axis=1); fl=(fn*n[f].sum(1)).sum(1)<0; f=f.copy(); f[fl]=f[fl][:,::-1]; f=f[ar>1e-9]
        s.v.append(v); s.n.append(n); s.uv.append(uv); s.c.append(np.broadcast_to(np.asarray(c,float),(len(v),3))); s.f.append(f+s.k); s.k+=len(v)
def quads(nr,nc,wrap=False):
    f=[]
    for i in range(nr-1):
        for j in range(nc if wrap else nc-1):
            a,b=i*nc+j,i*nc+(j+1)%nc; c,d=a+nc,b+nc; f+=[(a,b,c),(b,d,c)]
    return f
def geo(id):
    t=Telo(id); c=CFG[id]; S=Sit(); slepa={'L':-1,'P':1}.get(c.get('slepa'),0)
    xx=np.linspace(t.x0,t.x1,400); yc,hy=t.tvar(xx); Y0=float((yc*hy).sum()/hy.sum()); L=1000*(1-2*OKRAJ)
    P=lambda x,y,w:np.stack([np.asarray(w)/L,-(np.asarray(y)-Y0)/L,(np.asarray(x)-t.x0)/L-.5],-1); UV=lambda x,y:np.stack([np.asarray(x)/1000,np.asarray(y)/t.hm],-1)
    # tělo
    N=c.get('stanic',38); M=c.get('obvod',22); q=np.linspace(0,1,N); a=.045
    zr=t.x1+c.get('presah',14); x=t.x0+(zr-t.x0)*np.where(q<.18,a*(q/.18)**2,a+(1-a)*(q-.18)/.82); x[0]=t.x0
    xc=np.minimum(x,t.x1); yc,hy=t.tvar(xc); hw=t.pul(xc); k=np.clip((x-t.x1)/(zr-t.x1),0,1); hw=hw*(1-k)+1.2*k; hy=hy*(1-.25*k*k)
    hy[0]*=.35; hw[0]*=.35
    th=np.arange(M)*2*np.pi/M; tt=np.where(th<=np.pi,th,2*np.pi-th); ry,rx=ring(tt); sg=np.where(th<=np.pi,1.,-1.); sg[(th==0)|(abs(th-np.pi)<1e-9)]=0
    gx=np.repeat(x[:,None],M,1); gy=yc[:,None]-hy[:,None]*ry; gw=hw[:,None]*rx*sg; V=P(gx,gy,gw); uv=UV(np.maximum(gx,t.x0+4),yc[:,None]-hy[:,None]*g_tex(tt)/INS*np.clip(1-3/hy[:,None],.3,INS))
    m_=~np.isnan(t.st); xs_=((np.arange(t.W)+.5)/t.k)[m_]; ux=np.maximum(gx,t.x0+4); lo,hi=np.interp(ux,xs_,t.st[m_])+1.8,np.interp(ux,xs_,t.sb[m_])-1.8   # textura těla jen uvnitř siluety
    uv[...,1]=np.where(hi>lo,np.clip(uv[...,1]*t.hm,lo,np.maximum(hi,lo)),(lo+hi)/2)/t.hm
    V=V.reshape(-1,3); F=np.array(quads(N,M,True)); fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); n=np.zeros_like(V)
    for i in range(3): np.add.at(n,F[:,i],fn)
    o=V-P(np.repeat(x,M),np.repeat(yc,M),0*np.repeat(x,M)); s=np.sign((n*o).sum()); n*=s
    col=np.zeros((N*M,3)); col[:,2]=(np.sign(V[:,0])==slepa)&(slepa!=0) if slepa else 0
    S.add(V,n,uv.reshape(-1,2),col,F)
    # čumák – víčko
    i=np.arange(M); vc=np.vstack([V[:M],P(t.x0-.4,yc[0],0)[None]]); S.add(vc,np.vstack([n[:M]/np.linalg.norm(n[:M],axis=1,keepdims=True)*.3+[0,0,-1],[[0,0,-1]]]),np.vstack([uv[0],UV(x[0]+5,yc[0])[None]]),(0,0,0),[(j,(j+1)%M,M) for j in i])
    def povrch(px,py):
        """bod textury -> (y,x) na boku těla"""
        y,h=t.tvar(px); g=np.clip((y-py)/h,-INS*.995,INS*.995); T=np.interp(-g,-_g,_th); a,b=ring(T); return y-h*a,t.pul(px)*b
    # ploutve mimo obrys
    def pas(px,ye,ys,par,rad):
        """px sloupce; ye obrys těla, ys vnější okraj; rad řad"""
        d=np.linspace(0,1,rad); X=np.repeat(px[:,None],rad,1); sm=np.sign(np.nanmean(ys-ye)); y0=ye-sm*c.get('vnor',5); Y=y0[:,None]+(ys-y0)[:,None]*d; h=3.2*(1-d)**1.3+.7
        kraj=np.clip(np.minimum(px-px[0],px[-1]-px)/8,0,1)[:,None]*.75+.25; tl=np.broadcast_to(h,X.shape)*kraj; g=np.broadcast_to(np.clip(d*1.6,0,1),X.shape); F=quads(len(px),rad)
        vlna=c.get('vlna',1.5)*np.sin(X/23.)*d**1.5
        for bok in ((-1,1) if par else (0,)):
            for s in (-1,1):
                if par:
                    al=np.radians(par[2] if len(par)>2 else 22); e=np.abs(Y-ye[:,None])*np.sign((Y-ye[:,None])*sm); w0=t.pul(np.minimum(px,t.x1))*.42; zd=(1-np.sqrt(1-.42**2))*t.tvar(np.minimum(px,t.x1))[1]
                    Yy=(ye-sm*zd)[:,None]+sm*e*np.cos(al); Xw=bok*(w0[:,None]+e*np.sin(al))+s*tl; nn=np.stack([np.full(X.shape,s*np.cos(al)),np.full(X.shape,s*bok*np.sin(al)*sm),0*X],-1)
                else: Yy=Y; Xw=s*tl+vlna; nn=np.stack([np.full(X.shape,float(s)),-.12*sm*np.ones(X.shape),0*X],-1)
                cc=np.stack([0*g,g,np.full(X.shape,float(s==slepa and slepa!=0))],-1)
                S.add(P(X,Yy,Xw).reshape(-1,3),nn.reshape(-1,3),UV(X,Y).reshape(-1,2),cc.reshape(-1,3),F)
    xs=(np.arange(t.W)+.5)/t.k; r=max(3,int(t.k*8))|1; inf=np.where(np.isnan(t.st),1e4,t.st); dt=cv2.erode(inf[None].astype(np.float32),np.ones((1,r)))[0]; db=cv2.dilate(np.where(np.isnan(t.sb),-1e4,t.sb)[None].astype(np.float32),np.ones((1,r)))[0]
    for z,q in((dt,dt<5e3),(db,db>-5e3)): z[~q]=np.interp(xs[~q],xs[q],z[q])
    kr=c.get('krok',13.)
    for f,sil,D,sm in((t.top,t.st,dt,-1),(t.bot,t.sb,db,1)):
        o=f(xs); v=np.where(xs<=t.x1,sm*(sil-o),0); m=(np.nan_to_num(v)>c.get('prah',4.5)).astype(np.uint8); m=cv2.dilate(m[None],np.ones((1,max(3,int(t.k*9))|1)))[0]; m[xs>t.x1]=0; m[xs<t.x0+c.get('hlava',30)]=0
        e=np.flatnonzero(np.diff(np.r_[0,m,0])); us=[(xs[a],xs[b-1]) for a,b in zip(e[::2],e[1::2]) if b-a>t.k*12]
        pary=[p for p in c.get('par',[])] if sm>0 else []
        for a,b in us:
            rez=[a]+sorted(q for p in pary for q in p[:2] if a+4<q<b-4)+[b]
            for a1,b1 in zip(rez[:-1],rez[1:]):
                p=next((p for p in pary if p[0]-3<=(a1+b1)/2<=p[1]+3),None); n_=max(3,int((b1-a1)/kr)+2); px=np.linspace(a1,b1,n_); ye=f(px); ys=np.interp(px,xs,D)+sm*2; ys=np.where(sm*(ys-ye)>2,ys,ye+sm*2)
                pas(px,ye,ys,p,5 if np.max(abs(ys-ye))>90 else 4)
    # ocas
    xe=1000*(1-OKRAJ)+2; R=c.get('ocas_rad',11); n_=max(5,int((xe-t.x1)/16)+2); px=np.linspace(t.x1-6,xe,n_); T_=np.interp(px,xs,dt)-2; B_=np.interp(px,xs,db)+2
    y,h=t.tvar(np.array([t.x1])); T_[0]=min(y[0]-h[0]*.97,np.interp(t.x1,xs,t.st)-1); B_[0]=max(y[0]+h[0]*.97,np.interp(t.x1,xs,t.sb)+1)
    X=np.repeat(px[:,None],R,1); d=np.linspace(0,1,R); Y=T_[:,None]+(B_-T_)[:,None]*d; e=((px-px[0])/(px[-1]-px[0]))[:,None]; tl=(3.*(1-e)**1.5+.7)*np.ones((1,R)); vl=c.get('vlna',1.5)*np.sin(d*np.pi*3)*e
    for s in(-1,1):
        cc=np.stack([0*X,np.clip(e*2.5,0,1)*np.ones((1,R)),np.full(X.shape,float(s==slepa and slepa!=0))],-1); nn=np.stack([np.full(X.shape,float(s)),0*X,.1*np.ones(X.shape)],-1)
        S.add(P(X,Y,s*tl+vl).reshape(-1,3),nn.reshape(-1,3),UV(X,Y).reshape(-1,2),cc.reshape(-1,3),quads(n_,R))
    # prsní ploutve: vyříznutý obrys odklopený od boku
    for p in c.get('prsni',[]):
        p=np.float32(p); b=(p[0]+p[-1])/2; dd=np.linalg.norm(p-b,axis=1); it=int(dd[1:-1].argmax())+1; n1=7; n2=4
        def rs(q,n): l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]; u=np.linspace(0,l[-1],n); return np.stack([np.interp(u,l,q[:,0]),np.interp(u,l,q[:,1])],1)
        h1=rs(p[:it+1],n1); h2=rs(p[it:][::-1],n1); w=np.linspace(0,1,n2)[None,:,None]; G=(h1[:,None]*(1-w)+h2[:,None]*w); os_=(p[it]-b)/dd[it]; al=np.radians(c.get('prsni_uhel',20))
        dist=np.maximum(((G-b)*os_).sum(-1),0); G3=G-os_*(dist*(1-np.cos(al)))[...,None]; yb,wb=povrch(np.array([b[0]]),np.array([b[1]])); dy=yb[0]-b[1]; 
        _,wl=povrch(G[...,0].ravel(),G[...,1].ravel()); wl=wl.reshape(dist.shape); w3=np.maximum(wb[0]-1+dist*np.sin(al)*(1-.25*dist/dist.max()),wl+1.2-2.5*(dist<1)); e=dist/dist.max()
        for bok in(-1,1):
            if bok==slepa and c.get('slepa_bez_ploutve'): continue
            for s in(-1,1):
                X,Yy=G3[...,0],G3[...,1]+dy; ww=bok*(w3+(s*bok)*(.9*(1-e)+.45)); nn=np.stack([np.full(X.shape,float(s)*np.cos(al)),-.15*np.ones(X.shape),-s*bok*np.sin(al)*np.ones(X.shape)],-1)
                cc=np.stack([0*e,np.clip(e*1.5,0,1),np.full(X.shape,float(bok==slepa and slepa!=0))],-1); S.add(P(X,Yy,ww).reshape(-1,3),nn.reshape(-1,3),UV(G[...,0],G[...,1]).reshape(-1,2),cc.reshape(-1,3),quads(n1,n2))
    # oko: mírně vypouklá čočka
    for ox,oy,r in [c['oko']]+c.get('oko2',[]) if 'oko' in c else []:
        K=14; ro=np.array([.45,.8,1.,1.22]); an=np.arange(K)*2*np.pi/K; X=ox+r*np.outer(ro,np.cos(an)); Y=oy+r*np.outer(ro,np.sin(an)); yp,wp=povrch(X.ravel(),Y.ravel()); yp=yp.reshape(X.shape); wp=wp.reshape(X.shape); y1,w1=povrch(np.array([ox]),np.array([oy])); vy=c.get('oko_vys',.17)*r
        ww=np.maximum(wp,w1[0]-r*.45)*[[.35],[.5],[.7],[1]]+w1[0]*np.array([[.65],[.5],[.3],[0]])+vy*np.array([[.93],[.62],[.22],[-.12]]); lesk=np.array([1,1,.6,0.])
        for bok in(-1,1):
            if bok==slepa and slepa: continue
            v=np.vstack([P(np.array([ox]),y1,bok*(w1+vy)),P(X,yp,bok*ww).reshape(-1,3)]); f=[(0,j+1,(j+1)%K+1) for j in range(K)]+[(a+1,b+1,d+1) for a,b,d in quads(4,K,True)]
            nx=np.r_[1,np.repeat([.93,.75,.6,.95],K)]*bok; nr=np.r_[0,np.repeat([.36,.62,.75,.2],K)]; an2=np.r_[0,np.tile(an,4)]; nn=np.stack([nx,-nr*np.sin(an2),nr*np.cos(an2)],-1)
            S.add(v,nn,np.vstack([UV(np.array([ox]),np.array([oy])),UV(X,Y).reshape(-1,2)]),np.stack([np.r_[1,np.repeat(lesk,K)],0*nx,0*nx],-1),f)
    v,n,u,cl,f=[np.concatenate(q) for q in(S.v,S.n,S.uv,S.c,S.f)]; v[:,2]=np.clip(v[:,2],-.5,None)
    ocas=v[:,2]>.5; v[ocas,2]=.5                       # okraj plátu ocasu, alfa zde končí
    glb(f'{OUT}/{id}.glb',id,v,n,u,cl,f); sir=float(np.ptp(v[S.f[0].min():N*M,0])); print(id,'troj.',len(f),'šířka',round(sir,3),'výška',round(float(np.ptp(v[:,1])),3),flush=True)
def glb(path,name,v,n,u,c,f):
    bl=[v.astype('<f4'),n.astype('<f4'),u.astype('<f4'),np.c_[np.round(np.clip(c,0,1)*255),np.full(len(c),255)].astype(np.uint8),f.astype('<u2').ravel()]; bv=[];off=0;out=b''
    for i,b in enumerate(bl): d=b.tobytes(); d+=b'\0'*(-len(d)%4); bv.append(dict(buffer=0,byteOffset=off,byteLength=b.nbytes,target=34963 if i==4 else 34962)); off+=len(d); out+=d
    ac=[dict(bufferView=0,componentType=5126,count=len(v),type='VEC3',min=[float(q) for q in bl[0].min(0)],max=[float(q) for q in bl[0].max(0)]),dict(bufferView=1,componentType=5126,count=len(v),type='VEC3'),dict(bufferView=2,componentType=5126,count=len(v),type='VEC2'),dict(bufferView=3,componentType=5121,normalized=True,count=len(v),type='VEC4'),dict(bufferView=4,componentType=5123,count=f.size,type='SCALAR')]
    j=dict(asset=dict(version='2.0',generator='ryby.py'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=name)],meshes=[dict(name=name,primitives=[dict(attributes=dict(POSITION=0,NORMAL=1,TEXCOORD_0=2,COLOR_0=3),indices=4,material=0)])],materials=[dict(name='ryba',pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.4))],accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(out))])
    J=json.dumps(j).encode(); J+=b' '*(-len(J)%4); open(path,'wb').write(struct.pack('<III',0x46546C67,2,12+8+len(J)+8+len(out))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(out),0x004E4942)+out)

# ---------- textury ----------
def tex(id):
    c=CFG[id]; A=cv2.imread(TMP+f'/{id}.png',-1); W=c.get('px',1024); H=max(8,int(round(W*A.shape[0]/A.shape[1]/4))*4); s=W/A.shape[1]
    it=cv2.INTER_AREA if s<1 else cv2.INTER_CUBIC; B=np.dstack([cv2.resize(A[...,:3],(W,H),interpolation=it),cv2.resize(A[...,3],(W,H),interpolation=it)])
    o=c.get('ostrit',.35); g=cv2.GaussianBlur(B[...,:3].astype(np.float32),(0,0),1.2); B[...,:3]=np.clip(B[...,:3]+o*(B[...,:3]-g),0,255)
    # RGB pod průhlednou částí se musí zachovat (webp -exact)
    from PIL import Image
    Image.fromarray(cv2.cvtColor(B,cv2.COLOR_BGRA2RGBA)).save(f'{OUT}/{id}.webp',quality=c.get('kvalita',91),method=6,exact=True)
    # normály
    t=Telo(id); lum=cv2.cvtColor(B[...,:3],cv2.COLOR_BGR2GRAY).astype(np.float32)/255; al=B[...,3].astype(np.float32)/255; r=W/1024
    bp=cv2.GaussianBlur(lum,(0,0),.8*r)-cv2.GaussianBlur(lum,(0,0),5*r); sm=cv2.GaussianBlur(abs(bp),(0,0),14*r)+.012; h=np.clip(bp/sm,-2,2)*np.clip(sm*9,.15,.9)*1.1*c.get('kresba',1.)   # kresba předlohy
    y,x=np.mgrid[0:H,0:W].astype(np.float32); x=(x+.5)*1000/W; y=(y+.5)*1000/W; xx=np.clip(x[0],t.x0,t.x1); yc,hy=t.tvar(xx); hy=hy.astype(np.float32); vv=(y-yc.astype(np.float32))/np.maximum(hy,6)
    telo=np.clip((1.02-abs(vv))*8,0,1)*np.clip((t.x1+6-x)/12,0,1); sk=c.get('skrele',240); telo_s=telo*np.clip((x-sk-25*(1-vv*vv))/25,0,1)
    sup=c.get('supiny',9.); 
    if sup:                                                                     # překrývající se šupiny, velikost v tisícinách délky
        hs=np.maximum(np.median(hy[(xx>sk)])*1.0,6); py=np.arcsin(np.clip(vv,-1,1))*hs*.9/sup*1.25; px=(x-t.x0)/sup; best=np.full((H,W),-9.,np.float32)
        for k in(0,1):
            a=np.floor(px+k*.5)-k*.5+.5+np.array(0); 
        rj=np.floor(py); 
        for dj in(-1,0,1):
            j=rj+dj; of=np.mod(j,2)*.5
            for di in(0,-1):
                i=np.floor(px-of)+di; cx=i+of+.05; cy=j+.5; u=px-cx; w=(py-cy)/.95; d=np.sqrt((u-.35)**2*.95+w*w)     # oblouk šupiny směrem k ocasu
                z=np.where((d<1.)&(u>-.2),.5*(1-u*.55)+.5*(1-d**6)*.6-np.where(d>.86,(d-.86)*3,0),-9); best=np.maximum(best,np.where(z>-9,z,-9))
        sh=np.where(best>-9,best,.3); sh=sh-cv2.GaussianBlur(sh,(0,0),sup*.9*W/1000); h+=sh*telo_s*c.get('supiny_sila',.9)
    ma=cv2.GaussianBlur(al,(0,0),2*r); h=h*np.clip(ma*2-1,0,1)
    nw,nh=W//2,H//2; h=cv2.GaussianBlur(h,(0,0),.55*r); gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)/8; gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)/8; f=c.get('relief',1.7)*r
    N=np.stack([-gx*f,gy*f,np.ones_like(h)],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True); N=cv2.resize(N,(nw,nh),interpolation=cv2.INTER_AREA); N/=np.linalg.norm(N,axis=-1,keepdims=True)
    Image.fromarray(np.round((N*.5+.5)*255).astype(np.uint8)).save(f'{OUT}/{id}_n.webp',quality=86,method=6); print(id,W,H,os.path.getsize(f'{OUT}/{id}.webp')//1024,os.path.getsize(f'{OUT}/{id}_n.webp')//1024,'KB',flush=True)

def index():
    from collections import OrderedDict
    L=[]
    for id,c in CFG.items():
        if not os.path.exists(f'{OUT}/{id}.glb'): continue
        z=c['zdroj']; b=open(f'{OUT}/{id}.glb','rb').read(); j=json.loads(b[20:20+struct.unpack('<I',b[12:16])[0]]); a=j['accessors'][0]; t=Telo(id); x=np.linspace(t.x0,t.x1,200)
        L.append(OrderedDict(id=id,name=c['jmeno'],latin=c['latin'],file=id+'.glb',albedo=id+'.webp',normal=id+'_n.webp',sirka=round(float(2*t.pul(x).max()/(1000*(1-2*OKRAJ))),3),vyska=round(a['max'][1]-a['min'][1],3),placata=bool(c.get('placata')),slepa_strana={'L':'-X','P':'+X'}.get(c.get('slepa'),''),tris=j['accessors'][4]['count']//3,
            author=z['autor'],title=z['nazev'],url=z['url'],license=z['licence'],license_url=z.get('licence_url',''),changes=c.get('zmeny','Vyříznuto z podkladu, vyrovnané barvy, odvozená normálová mapa a prostorový model.'),notes=c.get('poznamka','')))
    json.dump(L,open(OUT+'/index.json','w'),ensure_ascii=False,indent=1); open(OUT+'/index.json','a').write('\n'); print(len(L),'druhů',round(sum(os.path.getsize(OUT+'/'+f) for f in os.listdir(OUT))/1e6,2),'MB')

if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); os.makedirs(TMP,exist_ok=True); k=sys.argv[1]; ids=sys.argv[2:] or [i for i in CFG if os.path.exists(TMP+f'/{i}.png') or k=='maska']
    if k=='index': index()
    else:
        for i in ids: dict(maska=maska,obrys=kresli,tex=tex,geo=geo)[k](i)
