"""F-35B „Poštolka“: proporce podle modelu "Low poly 1:1 USAF F35A" (WTigerTw, CC-BY 4.0), všechny plochy vymodelované znovu.
Navíc části pro svislý start: zvedací ventilátor s kryty, sklopná tryska ze tří článků. usage: python f35.py [geo] [paint] [export]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rorys as Q
from rorys import *
from vazka import inner
from liveries import emblem, side, topd
from scipy.interpolate import CubicSpline
from mathutils.bvhtree import BVHTree
ID='f35'; WHITE,OPT=8,9
CG=(0,-.90,2.25)          # těžiště v souřadnicích předlohy
OB=['Body','AileronL','AileronR','ElevatorL','ElevatorR','RudderL','RudderR','FanDoor','AuxL','AuxR','FanLowL','FanLowR','NozDoorL','NozDoorR','Fan','Noz1','Noz2','Noz3']
FAN=(0,1.95,2.70); NZ=[(0,-4.95,2.14),(0,-5.40,2.14),(0,-5.85,2.14)]; FD=(1.24,2.62); AX=(.02,.98); NB=(-5.92,-4.42); FL=(1.42,2.48)
# příď: y, polovina šířky, vršek, hrana, spodek
A_=np.array([(7.76,.012,2.0,1.99,1.98),(7.66,.085,2.05,1.995,1.90),(7.4,.18,2.15,2.01,1.80),(7.0,.31,2.30,2.03,1.68),(6.5,.44,2.44,2.06,1.55),(6.0,.545,2.555,2.10,1.47),(5.5,.635,2.65,2.15,1.42),(5.0,.715,2.73,2.20,1.38),(4.4,.80,2.83,2.25,1.33),(3.8,.88,2.96,2.30,1.29),(3.35,.93,3.05,2.34,1.265),(3.02,.92,3.10,2.35,1.25),(2.70,.88,3.02,2.35,1.24)])
FA=[PchipInterpolator(A_[::-1,0],A_[::-1,k]) for k in range(1,5)]
# střední trup: y, vršek, p1 z, p2 z, p3 (x,z), hrana (x,z), p5 (x,z), p6 (x,z), p7 z, spodek
B_=np.array([(3.50,3.04,2.98,2.80,1.10,2.46,1.66,2.27,1.55,1.92,1.20,1.25,1.21,1.20),
(3.02,3.28,3.22,2.93,1.12,2.49,1.68,2.27,1.55,1.91,1.21,1.24,1.20,1.19),(2.70,3.35,3.29,2.97,1.14,2.51,1.70,2.27,1.55,1.91,1.22,1.24,1.20,1.19),(2.2,3.37,3.31,3.00,1.15,2.52,1.72,2.27,1.55,1.91,1.24,1.24,1.19,1.18),
(1.5,3.35,3.29,2.99,1.16,2.55,1.75,2.27,1.54,1.88,1.26,1.23,1.18,1.17),(.8,3.29,3.23,2.95,1.17,2.57,1.80,2.27,1.54,1.86,1.26,1.23,1.17,1.16),(0,3.21,3.15,2.91,1.18,2.58,1.88,2.26,1.58,1.83,1.26,1.23,1.17,1.16),
(-1.0,3.13,3.07,2.88,1.18,2.57,1.95,2.25,1.68,1.80,1.24,1.25,1.17,1.155),(-2.0,3.07,3.01,2.85,1.18,2.56,1.97,2.25,1.74,1.82,1.20,1.32,1.17,1.14),(-3.0,3.03,2.97,2.81,1.18,2.55,1.95,2.25,1.70,1.88,1.16,1.42,1.20,1.10),
(-3.8,3.0,2.94,2.78,1.18,2.54,1.88,2.25,1.62,1.93,1.10,1.53,1.28,1.12),(-4.6,2.96,2.90,2.73,1.16,2.52,1.74,2.25,1.50,1.97,1.04,1.66,1.40,1.22),(-5.2,2.90,2.84,2.66,1.05,2.47,1.44,2.22,1.24,1.98,.88,1.74,1.50,1.35),(-5.7,2.80,2.73,2.55,.80,2.38,.94,2.18,.84,1.94,.66,1.74,1.55,1.46),(-6.10,2.71,2.655,2.50,.60,2.36,.665,2.16,.625,1.95,.50,1.735,1.60,1.555)])
FB=[PchipInterpolator(B_[::-1,0],B_[::-1,k]) for k in range(1,14)]
NU=22
def half(P,n,top):
    """hladká křivka řídicími body od osy k hraně"""
    P=np.array(P,float); s=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; u=np.linspace(0,s[-1],n); fx=CubicSpline(s,P[:,0],bc_type=((1,1.),(2,0.))) ; fz=CubicSpline(s,P[:,1],bc_type=((1,0.),(2,0.))); return np.stack([fx(u),fz(u)],-1)
def secA(y,n=NU):
    w,zt,zc,zb=[float(f(y)) for f in FA]; h,d=zt-zc,zc-zb
    up=half([(0,zt),(.36*w,zt-.09*h),(.67*w,zt-.36*h),(.87*w,zt-.69*h),(w,zc)],n,1); lo=half([(0,zb),(.46*w,zb+.13*d),(.80*w,zb+.52*d),(w,zc)],n,0); return up,lo
def secB(y,n=NU):
    zt,z1,z2,x3,z3,x4,z4,x5,z5,x6,z6,z7,zb=[float(f(y)) for f in FB]; k=min(1.,x4/1.2)
    up=half([(0,zt),(.32*k,z1),(.66*k,z2),(x3,z3),(x4,z4)],n,1); lo=half([(0,zb),(.60*k,z7),(x6,z6),(x5,z5),(x4,z4)],n,0); return up,lo
def ring(up,lo): # celý obvod od vršku přes pravý bok dolů a levým zpět
    r=np.concatenate([up,lo[:-1][::-1]]); l=r[1:-1][::-1]*np.array([-1,1]); return np.concatenate([r,l])
def ztop(x,y,off=0.): u,_=secB(y,60); return float(np.interp(abs(x),u[:,0],u[:,1]))+off
def zbot(x,y,off=0.): _,u=secB(y,60); return float(np.interp(abs(x),u[:,0],u[:,1]))-off
def shear(p,y):
    """náběžná hrana vstupů vzduchu je šikmá shora i ze strany"""
    x=np.abs(p[:,0]); z=p[:,1]; f=float(ss(1.45,3.50,y)); up=z>2.27
    s=np.where(up,-np.abs(x-1.36)*np.where(x<1.36,1.0,1.25)*ss(.62,.98,x),-.375-.62*np.clip((2.27-z)/1.05,0,1)); return y+f*s
def fore():
    ys=np.concatenate([7.76-(1-np.cos(np.linspace(0,np.pi/2,14)))*.9,np.linspace(6.75,2.70,46)]); return grid([np.stack([r[:,0],np.full(len(r),y),r[:,1]],-1) for y in ys for r in [ring(*secA(y))]],'prid')
def mid():
    ys=np.concatenate([np.linspace(3.50,1.4,26),np.linspace(1.3,-4.4,58),np.linspace(-4.5,-6.10,22)]); rows=[]; inn=[]
    for y in ys: r=ring(*secB(y)); rows.append(np.stack([r[:,0],shear(r,y),r[:,1]],-1))
    for i,y in enumerate(np.linspace(3.50,1.75,14)):
        r=ring(*secB(y)); c=np.roll(r,-1,0)-np.roll(r,1,0); n=np.stack([c[:,1],-c[:,0]],-1); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; o=.008+.040*min(i,2)/2+.10*i/13; q=r-n*o*np.sign((n*(r-np.array([0,2.2]))).sum(1,keepdims=True)); inn.append(np.stack([q[:,0],shear(r,y)-.012*(i==0),q[:,1]],-1))
    o=grid(inn[::-1]+rows,'trup'); d=grid(inn,'kanal'); return o,d
def bvh(o): bm=bmesh.new(); bm.from_mesh(o.data); b=BVHTree.FromBMesh(bm); bm.free(); return b
def carve(o,cs):
    """vyřízne otvory; vrací stromy řezných těles, podle nich se pozná vnitřek"""
    T_=[]
    for c in cs: T_.append(bvh(c)); cutter(o,c)
    return T_
def mark(o,trees,cls,tol=2.5e-3):
    k=getattr_(o,'part'); ce=centroid(o)
    for i,c in enumerate(ce):
        for t in trees:
            h=t.find_nearest(Vector(c),tol*2)
            if h[0] is not None and h[3]<tol: k[i]=cls
    attr(o,'part',k)
def lid(fz,y0,y1,x0,x1,out,off=.012,th=.040,cham=.10,n=14,m=13):
    """kryt kopírující povrch trupu, se zkosenými rohy"""
    rows=[]
    for t in(0,1):
        for y in np.linspace(y0,y1,n):
            e=min(y-y0,y1-y); c=max(cham-e,0.); r=[]
            for u in np.linspace(0,1,m):
                a,b=x0+(c if x0!=0 else 0),x1-(c if x1!=0 else 0); x=a+(b-a)*u; r.append((x,y,fz(x,y)+out*(off-th*t)))
            rows.append(r)
    v=[p for r in rows for p in r]; I=lambda t,i,j:(t*n+i)*m+j; f=[]
    for i in range(n-1):
        for j in range(m-1): f+=[(I(0,i,j),I(0,i,j+1),I(0,i+1,j+1),I(0,i+1,j)),(I(1,i,j),I(1,i+1,j),I(1,i+1,j+1),I(1,i,j+1))]
        f+=[(I(0,i,0),I(0,i+1,0),I(1,i+1,0),I(1,i,0)),(I(0,i,m-1),I(1,i,m-1),I(1,i+1,m-1),I(0,i+1,m-1))]
    for j in range(m-1): f+=[(I(0,0,j),I(1,0,j),I(1,0,j+1),I(0,0,j+1)),(I(0,n-1,j),I(0,n-1,j+1),I(1,n-1,j+1),I(1,n-1,j))]
    return mesh(v,f,'kryt')
def lidpart(o,out,fz):
    """vnitřní strana krytu je bílá"""
    k=np.zeros(len(o.data.polygons),int); N=np.array([p.normal.z for p in o.data.polygons]); k[N*out<-.3]=WHITE; attr(o,'part',k)
def ball(c,r):
    """kloub článku: koule bez zadní části, aby nezakryla vnitřek trysky"""
    a=np.radians(np.linspace(0,104,20)); return lathe([(c[1]+r*math.cos(q),r*math.sin(q)) for q in a],56,c=(0,0,c[2]))
def glasscan():
    yy=[5.82,5.66,5.45,5.1,4.7,4.3,3.9,3.5,3.2,2.98]; tp=[2.60,2.72,2.86,3.05,3.23,3.355,3.42,3.43,3.40,3.36]; ww=[.03,.20,.33,.44,.51,.54,.55,.545,.53,.51]
    ft,fw=[PchipInterpolator(yy[::-1],v[::-1]) for v in(tp,ww)]; rows=[]; a=np.linspace(0,np.pi,27)
    for y in np.linspace(5.82,2.98,40):
        w=float(fw(y)); u,_=secA(max(y,2.98),60); b=float(np.interp(w,u[:,0],u[:,1]))-.03; t=max(float(ft(y)),b+.01); rows.append(np.stack([w*np.sign(np.cos(a))*np.abs(np.cos(a))**.94,np.full(len(a),y),b+(t-b)*np.sin(a)**.86],-1))
    return grid(rows,'Glass',False),[tuple(r[0]) for r in rows],[tuple(r[-1]) for r in rows],rows
def geo():
    reset(); k=Kit(); k.unit('Body'); CD=(0,1.74,2.29)
    # --- příď s kabinou
    pr=fore(); g,r0,r1,rows=glasscan(); c=box((0,4.44,2.74),(.80,2.24,1.30),.10,3); carve(pr,[c]); k.add(pr,HULL)
    kk=Kit(); kk.unit('Body'); ln=[(.3,2.0+.1*i,.4) for i in range(5)]; Q.cockpit(kk,ln,ln,[ln]*4) # rám skla Rorýse zmizí pod sedadlem
    for o in kk.u['Body'][:-3]: xf(o,T(*CD)@Matrix.Diagonal((.86,.93,1,1))); k.u['Body'].append(o)
    for o in kk.u['Body'][-3:]: bpy.data.objects.remove(o)
    for r in(r0,r1): k.add(tube([(p[0]*1.006,p[1],p[2]+.012) for p in r[::2]],.020,16),HULL)
    for q,rd in((14,.020),(39,.030)): k.add(tube([(p[0]*1.004,p[1],p[2]+.004) for p in rows[q]],rd,16),HULL if q==39 else DARK)
    # --- střední trup s otvory
    B,d=mid(); dt=bvh(d); bpy.data.objects.remove(d)
    cs=[cyl((0,FAN[1],2.22),(0,FAN[1],4.),.60,seg=56),box((0,(FL[0]+FL[1])/2,1.0),(.84,FL[1]-FL[0],1.5),.03,2),cyl((0,-6.6,2.14),(0,-4.40,2.14),.555,seg=56),box((0,(NB[0]+NB[1])/2,1.10),(.98,NB[1]-NB[0]-.06,1.6),.03,2)]+[box((s*.29,(AX[0]+AX[1])/2,3.25),(.42,AX[1]-AX[0]-.08,1.0),.03,2) for s in(-1,1)]
    tr=carve(B,cs); k.add(B,HULL); mark(B,tr+[dt],DARK)
    # rám šachty ventilátoru a lapač uvnitř vstupů
    k.add(lathe([(2.40,.60),(2.62,.585),(2.86,.575),(2.90,.60)],56,'z',c=(0,FAN[1],0)),STEEL)
    for i in range(5): b=box((0,FL[0]+.14+.195*i,1.32),(.82,.150,.016),.004,1); xf(b,T(0,FL[0]+.14+.195*i,1.32)@R(-32,'X')@T(0,-FL[0]-.14-.195*i,-1.32)); k.add(b,STEEL)
    for s in(-1,1):
        for i in range(4): k.add(box((s*.29,AX[0]+.20+.18*i,2.86),(.40,.03,.10),.006,1),STEEL)
        k.add(box((s*.44,1.95,1.255),(.02,1.04,.05),.005,1),WHITE)
    # nosníky ocasních ploch
    by=[-3.9,-4.6,-5.2,-5.8,-6.6,-7.2,-7.7,-7.97]; fz=[PchipInterpolator(by[::-1],v[::-1]) for v in([.30,.44,.48,.475,.46,.44,.42,.40],[2.40,2.50,2.505,2.475,2.43,2.38,2.315,2.262],[2.05,1.78,1.80,1.90,2.02,2.11,2.185,2.228])]
    for s in(-1,1):
        R_=[]; a=np.linspace(0,2*np.pi,40,endpoint=False)
        for y in np.linspace(-3.9,-7.97,40):
            w,zt,zb=[float(f(y)) for f in fz]; cc,sn=np.cos(a),np.sin(a); R_.append(np.stack([s*1.262+w*np.sign(cc)*np.abs(cc)**.72,np.full(40,y),(zt+zb)/2+(zt-zb)/2*np.sign(sn)*np.abs(sn)**.9],-1))
        k.add(grid(R_,'nosnik'),HULL)
    # --- křídla s klapkami
    W_=foil(smoothsec([(1.30,1.35,-4.72,2.245,.30),(1.72,.78,-4.80,2.25,.30),(2.12,.0,-4.735,2.258,.255),(3.2,-.76,-4.46,2.265,.185),(4.4,-1.60,-4.16,2.272,.125),(5.22,-2.18,-3.955,2.277,.082),(5.36,-2.33,-3.91,2.278,.030)],30),23)
    X=mirror(W_); FLA=((1.80,-4.13,2.25),(5.03,-3.395,2.27))
    f=cut(W_,*FLA,'fl','z',hmax=.3); f2=cut(X,(-5.03,-3.395,2.27),(-1.80,-4.13,2.25),'fl2','z',hmax=.3); k.add(W_,HULL); k.add(X,HULL); k.unit('AileronR'); k.add(f,HULL); k.unit('AileronL'); k.add(f2,HULL); k.unit('Body')
    for s,o in((1,None),(-1,None)): k.add(sphere((s*5.345,-2.75,2.278),.028,12,8,(1,3.4,1)),GLOW)
    # --- svislé ocasní plochy, odkloněné
    F_=foil(smoothsec([(-.14,-3.62,-6.00,0,.19),(.30,-4.03,-6.29,0,.165),(1.3,-4.93,-6.83,0,.115),(2.35,-5.84,-7.35,0,.065),(2.62,-6.10,-7.44,0,.024)],22),19)
    ru=cut(F_,(.10,-5.47,0),(2.30,-6.93,0),'ru','z',hmax=.2)
    for s,n in((1,'R'),(-1,'L')):
        M=T(s*1.36,0,2.36)@R(s*26.4,'Y')@R(-90,'Y')
        for q,u in((F_,'Body'),(ru,'Rudder'+n)): o=dup(q,M); recalc(o); k.unit(u); k.add(o,HULL)
        k.unit('Body')
    bpy.data.objects.remove(F_); bpy.data.objects.remove(ru)
    # --- plovoucí výškovky
    S1=foil(smoothsec([(1.70,-5.10,-7.83,2.242,.165),(2.3,-5.50,-7.66,2.242,.125),(3.1,-6.03,-7.43,2.242,.075),(3.52,-6.31,-7.31,2.242,.045),(3.63,-6.42,-7.27,2.242,.018)],18),19); S2_=mirror(S1); k.unit('ElevatorR'); k.add(S1,HULL); k.unit('ElevatorL'); k.add(S2_,HULL); k.unit('Body')
    # --- kryty
    fd=lid(ztop,FD[0],FD[1],-.68,.68,1,cham=.16,n=22,m=25); lidpart(fd,1,ztop); k.unit('FanDoor'); k.u['FanDoor'].append(fd)
    for i in range(3): yy=FD[0]+.30+.36*i; k.add(lid(ztop,yy,yy+.055,-.50,.50,1,off=-.026,th=.055,cham=0,n=3,m=15),WHITE)
    for s in(-1,1): k.add(lid(ztop,FD[0]+.12,FD[1]-.14,min(s*.34,s*.39),max(s*.34,s*.39),1,off=-.026,th=.055,cham=0,n=12,m=3),WHITE)
    for s,n in((-1,'L'),(1,'R')):
        q=lid(ztop,AX[0],AX[1],min(s*.055,s*.54),max(s*.055,s*.54),1,cham=.07,n=12,m=9); lidpart(q,1,ztop); k.unit('Aux'+n); k.u['Aux'+n].append(q)
        q=lid(zbot,FL[0]-.04,FL[1]+.04,min(0,s*.46),max(0,s*.46),-1,cham=.08,n=12,m=9); lidpart(q,-1,zbot); k.unit('FanLow'+n); k.u['FanLow'+n].append(q)
        q=lid(zbot,NB[0]+.02,NB[1]+.03,min(0,s*.53),max(0,s*.53),-1,cham=.10,n=16,m=9); lidpart(q,-1,zbot); k.unit('NozDoor'+n); k.u['NozDoor'+n].append(q)
    # --- ventilátor
    k.unit('Fan'); x,y,z=FAN; k.add(sphere((x,y,z+.02),.17,28,14,(1,1,.8)),STEEL); k.add(cyl((x,y,z-.30),(x,y,z),.15,seg=28),DARK)
    for i in range(26): b=poly([(.12,-.045),(.565,-.030),(.565,.034),(.12,.045)],.012,'z',(0,0,0),.003); xf(b,T(x,y,z)@R(360/26*i,'Z')@R(34,'X')); k.add(b,STEEL)
    # --- sklopná tryska
    r=.505; k.unit('Noz1'); a,b_=NZ[0],NZ[1]; c0=(0,0,2.14); k.add(ball(a,r*.985),HEAT); k.add(lathe([(-4.90,r*.99),(-4.98,r*1.03),(-5.03,r*1.0),(-5.36,r*.985),(-5.40,r*1.02),(-5.44,r*.985)],56,c=c0),HEAT)
    k.unit('Noz2'); k.add(ball(b_,r*.955),HEAT); k.add(lathe([(-5.42,r*.965),(-5.47,r*1.015),(-5.53,r*.98),(-5.80,r*.965),(-5.85,r*1.0),(-5.89,r*.96)],56,c=c0),HEAT)
    k.unit('Noz3'); c=NZ[2]; k.add(ball(c,r*.93),HEAT); k.add(lathe([(-5.87,r*.94),(-5.92,r*1.0),(-5.98,r*1.01),(-6.04,r*.985)],56,c=c0),STEEL); k.add(inner([(-6.02,r*.90),(-6.25,r*.83),(-6.50,r*.80)],56,c0),HEAT)
    for i in range(15):
        h=math.pi/15*r*.985; h2=h*.86; b=mesh([(-h,-6.0,r*.985),(h,-6.0,r*.985),(h2,-6.44,r*.875),(0,-6.60,r*.83),(-h2,-6.44,r*.875),(-h*.98,-6.0,r*.94),(h*.98,-6.0,r*.94),(h2*.98,-6.44,r*.835),(0,-6.585,r*.80),(-h2*.98,-6.44,r*.835)],[(0,1,2,3,4),(9,8,7,6,5),(0,5,6,1),(1,6,7,2),(2,7,8,3),(3,8,9,4),(4,9,5,0)],'platek'); xf(b,T(*c0)@R(360/15*i,'Y')); k.add(b,HEAT)
        b=box((0,-6.20,r*.955),(.020,.36,.018),.004,1,(math.radians(14),0,0)); xf(b,T(*c0)@R(360/15*i,'Y')); k.add(b,STEEL)
    k.add(lathe([(-6.03,.0),(-6.03,r*.89)],44,c=c0),GLOW); k.add(lathe([(-6.05,.0),(-6.10,.07),(-6.04,.13)],28,c=c0),HEAT)
    for i in range(18): b=box((0,-6.06,.27),(.012,.05,.33),.003,1,(0,0,.4)); xf(b,T(*c0)@R(20*i,'Y')); k.add(b,HEAT)
    k.unit('Body')
    # --- kanonové pouzdro, zaměřovač, senzory, světla
    P_=[]; a=np.linspace(0,2*np.pi,36,endpoint=False)
    for y,w,h in((1.02,.02,.02),(.98,.075,.065),(.75,.15,.12),(.35,.20,.16),(-.6,.21,.17),(-1.35,.17,.13),(-1.85,.07,.05),(-1.95,.01,.01)): P_.append(np.stack([w*np.cos(a),np.full(36,y),1.07+h*np.sin(a)],-1))
    k.add(grid(P_,'kanon'),HULL); k.add(cyl((0,.80,1.06),(0,1.17,1.06),.036,seg=18),STEEL); k.add(lathe([(1.171,.0),(1.171,.026)],14,c=(0,0,1.06)),DARK); k.add(box((0,-.4,1.13),(.10,1.6,.14),.02,2),HULL)
    vb=[(0,6.42,1.60),(.17,6.16,1.60),(.17,5.80,1.52),(0,5.62,1.50),(-.17,5.80,1.52),(-.17,6.16,1.60),(0,6.16,1.375),(.085,6.03,1.36),(.085,5.86,1.352),(0,5.76,1.352),(-.085,5.86,1.352),(-.085,6.03,1.36)]
    k.add(mesh(vb,[(i,(i+1)%6,6+(i+1)%6,6+i) for i in range(6)]+[(6,7,8,9,10,11),(5,4,3,2,1,0)],'eots'),OPT)
    for (x,y),s in(((.0,6.02),1),((.0,2.90),0)):
        if s: k.add(box((0,6.02,2.547),(.17,.20,.024),.010,2,(math.radians(-12),0,0)),OPT)
    for s in(-1,1):
        k.add(box((s*.548,5.92,2.03),(.030,.17,.11),.010,2,(0,0,s*.22)),OPT); k.add(box((s*1.40,2.45,2.405),(.16,.20,.02),.008,2,(0,s*.33,0)),OPT)
        for (x,y,z,w,l,rx) in((.905,3.95,2.32,.012,.62,0),(1.79,-4.42,2.27,.014,.42,0)): k.add(box((s*x,y,z+.02),(w,l,.035),.004,1,(0,0,s*.14 if x<1 else -s*.18)),GLOW)
        k.add(cyl((s*2.62,-2.35,2.16),(s*2.62,-2.35,2.135),.085,seg=22),DARK); k.add(lathe([(2.16,.085),(2.128,.10),(2.16,.115)],24,'z',c=(s*2.62,-2.35,0)),STEEL)
        k.add(cyl((s*.16,6.75,2.08+.0),(s*.255,7.05,2.05),.012,.008,8),STEEL) if s>0 else None
    k.add(poly([(.0,.0),(-.24,.0),(-.22,.12),(-.10,.12)],.014,'x',(0,.15,ztop(0,.15)-.0+.0 if False else 1.17-.12),.003),STEEL)
    k.add(sphere((0,-3.6,1.07),.05,14,8,(1,1.6,.7)),GLOW)
    U=k.join(); [attr(U[n],'obj',i) for i,n in enumerate(OB)]; o=join([U[n] for n in OB],'hull'); print('tris',tris(o))
    g.data.uv_layers.new(name='atlas'); smooth(g,60); pt=getattr_(o,'part'); w=np.ones(len(o.data.polygons),F); w[pt==HEAT]=.7; w[pt==DARK]=.35; w[pt==WHITE]=.5; w[pt==CREW]=1.4; w[pt==STEEL]=.7
    bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{ID}.blend')
    if 'nobake' in sys.argv: return
    bake_all(o,ID,int(os.environ.get('RES','4096')),.7,weights=w,smooth_=30); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{ID}.blend')

def kestrel(px=700,c='e8e2d2'):
    """znak: poštolka visící v letu s roztaženým ocasem"""
    s=px*2; col=tuple(int(v*255) for v in hexc(c)); im=Image.new('RGBA',(s,s),col+(0,)); d=ImageDraw.Draw(im); q=lambda p:[(x*s,y*s) for x,y in p]; col+=(255,)
    def bz(a,b,e,n=30): return [((1-t)**2*a[0]+2*t*(1-t)*b[0]+t*t*e[0],(1-t)**2*a[1]+2*t*(1-t)*b[1]+t*t*e[1]) for t in np.linspace(0,1,n)]
    w=bz((.53,.40),(.66,.16),(.97,.10))+[(.90,.18),(.955,.20),(.865,.265),(.915,.30),(.815,.345),(.855,.39),(.75,.42)]+bz((.75,.42),(.64,.46),(.555,.56)); d.polygon(q(w),fill=col); d.polygon(q([(1-x,y) for x,y in w]),fill=col)
    d.polygon(q(bz((.5,.20),(.60,.26),(.565,.48))+bz((.565,.48),(.56,.62),(.52,.70))+[(.5,.71),(.48,.70)]+bz((.48,.70),(.44,.62),(.435,.48))+bz((.435,.48),(.40,.26),(.5,.20))),fill=col)
    for a in(-24,-12,0,12,24): u=math.radians(a); n=(math.cos(u),math.sin(u)); e=(math.sin(u),math.cos(u)); b=(.5,.62); d.polygon(q([(b[0]-n[0]*.012,b[1]+n[1]*.012),(b[0]+n[0]*.012,b[1]-n[1]*.012),(b[0]+e[0]*.31+n[0]*.032,b[1]+e[1]*.31-n[1]*.032),(b[0]+e[0]*.335,b[1]+e[1]*.335),(b[0]+e[0]*.31-n[0]*.032,b[1]+e[1]*.31+n[1]*.032)]),fill=col)
    d.polygon(q([(.485,.215),(.515,.215),(.5,.165)]),fill=col); return np.asarray(im.resize((px,px),Image.LANCZOS)).astype(F)/255
def paint():
    res=int(os.environ.get('RES','4096')); m=dict(np.load(f'{WK}/{ID}.npz')); p=Paint(m,res); print('px',p.px,'texels',len(p.m)); P,N=p.P,p.N; x=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; pt=p.part
    ca,sa=math.cos(math.radians(26.4)),math.sin(math.radians(26.4)); fd_=(x-1.36)*ca-(z-2.36)*sa; fh=(x-1.36)*sa+(z-2.36)*ca
    r=np.zeros(len(P),np.int8); r[(x>1.93)&(y>-4.95)&(np.abs(z-2.262)<.17)]=1; r[(x>1.735)&(y<-4.98)&(np.abs(z-2.242)<.11)]=2; r[(y<-3.4)&(np.abs(fd_)<.13)&(fh>.17)]=3
    s=Skin(p,lambda P,N:r,41); h=s.hull; DK=hexc('4c5155'); LT=hexc('7c8285'); MD=hexc('5c6266'); OR=hexc('c4562a'); IV=hexc('d9d4c4'); f0=s.reg==0
    p.alb[h]=DK; p.mix(MD,h*(N[:,2]<-.35)*.65)
    # světlejší pásy na hranách a kolem panelů, na příčných spojích zubaté
    tri=lambda a,per: np.abs((a/per)%1-.5)*2
    def band(d,w,m,c=LT,k=.55): p.mix(c,h*m*ss(w*.62,w*.62-.005,np.abs(d))*k)
    up=N[:,2]>.15; dn=N[:,2]<-.15
    for y0,am,per in((2.80,.075,.20),(-.10,.08,.22),(-2.35,.08,.22),(-4.75,.07,.20)): band(y-y0-am*(tri(x,per)-.5),.034,f0&up&(x<1.9))
    for y0,am,per in((2.62,.07,.20),(-2.95,.08,.22),(-4.32,.06,.20)): band(y-y0-am*(tri(x,per)-.5),.032,f0&dn&(x<1.6))
    side_=f0&(np.abs(N[:,0])>.45)&(np.abs(N[:,2])<.86); band(y-5.90-.07*(tri(z,.18)-.5),.032,f0&(y>5)); band(y+.55-.07*(tri(z,.18)-.5),.028,side_&(z<2.2))
    # šachty zbraní na břiše: obrys se zuby
    for sg in(-1,1):
        q=f0&dn&(P[:,0]*sg>0)&(z<1.45); ys=np.minimum(np.abs(y-1.18-.09*(tri(x,.24)-.5)),np.abs(y+2.72-.09*(tri(x,.24)-.5))); ins=(y<1.25)&(y>-2.80); inx=(x>.30)&(x<1.14); p.mix(LT,h*q*inx*ss(.030,.024,ys)*.85); [band(x-v-.0*y,.026,q&ins) for v in(.30,.72,1.14)]; w_=np.minimum(np.where(inx,ys,9),np.where(ins,np.minimum(np.minimum(np.abs(x-.30),np.abs(x-.72)),np.abs(x-1.14)),9)); s.d[q]=np.minimum(s.d[q],w_[q])
    # vstupy vzduchu, chine, křídla, ocasy
    fr=shearv(P); p.mix(LT,h*f0*(y>1.6)*ss(.20,.19,fr)*(z>1.1)*(x>.9)*.9)
    def edge(reg,X,L,TE,wl,wt): q=s.reg==reg; le,te=np.interp(X,*L),np.interp(X,*TE); p.mix(LT,h*q*np.maximum(ss(wl,wl-.006,le-y),ss(wt,wt-.006,y-te))*.9); return le,te
    lw=([1.93,2.12,3.2,4.4,5.22,5.36],[.33,0,-.76,-1.60,-2.18,-2.33]); tw=([1.93,2.12,3.2,4.4,5.22,5.36],[-4.77,-4.735,-4.46,-4.16,-3.955,-3.91]); edge(1,x,lw,tw,.17,.11); edge(2,x,([1.7,3.63],[-5.10,-6.42]),([1.7,3.63],[-7.83,-7.27]),.14,.10)
    lf=([-.14,.30,1.3,2.35,2.62],[-3.62,-4.03,-4.93,-5.84,-6.10]); tf=([-.14,.30,1.3,2.35,2.62],[-6.0,-6.29,-6.83,-7.35,-7.44]); edge(3,fh,lf,tf,.13,.09); p.mix(LT,h*(s.reg==1)*ss(5.20,5.21,x)*.9)
    q=(s.reg==3)*1.; p.mix(OR,h*q*ss(2.10,2.105,fh)*.96); p.mix(IV,h*q*ss(2.02,2.025,fh)*ss(2.07,2.065,fh)*.9)
    p.mix(hexc('2c2f31'),h*f0*ss(.0,.03,y-7.05)*.75); band(y-7.05,.02,f0)
    # spáry a panely
    s.wing(1,0,(.17,.50),(1.05,.85,.95),jitter=.05,rib=False); s.wing(3,2,(.40,),(.70,.8),rib=False); s.wing(2,0,(.45,),(.9,.9),rib=False)
    for sg in(-1,1):
        s.cutline((sg*1.93,-4.10,0),(sg*5.03,-3.395,0)); q=(s.reg==1)&(P[:,0]*sg>0); L_=-.69+(-2.72+.69)*(x-2.16)/(5.38-2.16); s.d[q]=np.minimum(s.d[q],np.where(x[q]>2.16,np.abs(y[q]-L_[q])*.7,9))
        for cx,cy,hx,hy in((1.05,-.85,.16,.22),(.86,-2.45,.14,.26),(1.42,1.25,.12,.18),(1.36,-2.6,.12,.20),(.45,-3.7,.16,.22)): s.hatch(f0&up&(P[:,0]*sg>0),sg*cx,cy,hx,hy)
        for cy,cz,hy,hz in((5.05,1.86,.22,.13),(3.85,1.80,.24,.16),(6.45,1.98,.16,.09)): s.hatch(f0&(N[:,0]*sg>.35)&(z<2.3),cy,cz,hy,hz,(1,2))
        s.hatch(f0&dn&(P[:,0]*sg>0)&(x>1.2),sg*1.62,-2.15,.17,.62)
    s.hatch(f0&dn,0,4.35,.24,.85); s.hatch(f0&dn&(x<.3),0,-3.35,.13,.42)
    q=(s.reg==3); yy=-5.43-.655*fh; s.d[q]=np.minimum(s.d[q],np.where((fh[q]>.10)&(fh[q]<2.3),np.abs(y[q]-yy[q])*.5,9))
    B=kestrel(c='b9b7ab')
    for sg in(-1,1):
        o=np.array([sg*(1.36+1.16*sa),-5.72,2.36+1.16*ca]); u=(0,sg,0); v=(sg*sa,0,ca); q=(s.reg==3)&(P[:,0]*sg>0)&(N[:,0]*sg>0); p.decal(B,o,u,v,(1.02,1.02),q)
        o2=np.array([sg*(1.36+.42*sa),-5.30,2.36+.42*ca]); im=text('NH-35',hexc('a9aaa4'),240); p.decal(im,o2,u,v,(.62,.62*im.shape[0]/im.shape[1]),q)
    side(p,s,text('POŠTOLKA',hexc('a9aaa4'),240),4.72,2.10,.62); side(p,s,text('35',hexc('a9aaa4'),300),6.62,1.99,.20); topd(p,s,emblem(ring='8f9496',field='5a5f63',peak='8f9496',snow='b9bcbc'),-3.95,-2.25,.80,1); topd(p,s,emblem(ring='8f9496',field='5a5f63',peak='8f9496',snow='b9bcbc'),3.95,-2.25,.80,1)
    for sg in(-1,1): im=text('VENTILÁTOR',hexc('c9a43c'),160); p.decal(im,(sg*.52,1.95,3.0),(0,sg,0),(-sg*.8,0,.6),(.52,.52*im.shape[0]/im.shape[1]),f0&up&(P[:,0]*sg>.4)&(x<.68)); im=text('NESTOUPAT',hexc('8f9496'),160); p.decal(im,(sg*3.2,-3.85,2.3),(1,0,0),(0,1,0),(.42,.055),(s.reg==1)&up)
    s.finish(dirt=.22,tint=.035,wave=.0005,chip=.10,rough=.46,gloss_var=.07,streak=.16,line_dark=.36,rivet=.10,depth=.0013)
    p.metal[h]=np.maximum(p.metal[h],.30); hot=h*f0*ss(-5.35,-6.1,y)*(x<.75); p.mix(V(.20,.18,.17),hot*.55); p.rough+=(.55-p.rough)*hot
    # ostatní třídy
    n2=fbm(P,9,3,8); fi=noise(P,60,2); n1=fbm(P,(7,26,7),3,61)
    k=pt==HEAT; pet=ss(-6.02,-6.3,y[k]); cc=V(.20,.185,.18)*(.6+.8*n1[k])[:,None]; cc=cc+(V(.27,.22,.18)-cc)*(pet*.6)[:,None]+V(-.02,.0,.05)*ss(-6.35,-6.55,y[k])[:,None]; p.alb[k]=cc; p.metal[k]=.8; p.rough[k]=.42+.2*n2[k]
    k=pt==STEEL; p.alb[k]=V(.30,.31,.32)*(.72+.5*n2[k])[:,None]*(.9+.2*fi[k])[:,None]; p.metal[k]=.85; p.rough[k]=.32+.18*n2[k]
    k=pt==COPPER; p.alb[k]=V(.35,.34,.32); p.metal[k]=.8; p.rough[k]=.4
    k=pt==DARK; p.alb[k]=V(.050,.053,.057)*(.8+.5*n2[k])[:,None]; p.rough[k]=.75
    k=pt==WHITE; p.ao[k]=.55+.45*p.ao[k]; p.alb[k]=V(.74,.75,.73)*(.90+.14*n2[k])[:,None]; p.rough[k]=.38; p.mix(V(.30,.27,.22),k*ss(.62,.80,n2)*.35)
    k=pt==OPT; p.alb[k]=V(.075,.055,.030)*(.9+.2*n2[k])[:,None]; p.metal[k]=.65; p.rough[k]=.07
    k=pt==GLOW; noz=k&(y<-5.95)&(x<.5); p.alb[k]=V(.62,.80,.58); p.rough[k]=.3; p.alb[noz]=V(.05,.045,.04)
    k=pt==CREW; Y=(y-1.74)/.93; Z=z-2.29; pc=(Y[k]>2.05)&(Z[k]>.52)&(x[k]<.17); vis=(Y[k]>2.36)&(Z[k]>.60)&(Z[k]<.74)&(x[k]<.12); p.alb[k]=np.where(pc[:,None],V(.16,.165,.17)*(.9+.2*n2[k])[:,None],V(.20,.21,.16)*(.7+.6*n2[k])[:,None]); p.rough[k]=np.where(pc,.34,.85); i=np.nonzero(k)[0][vis]; p.alb[i]=V(.05,.03,.012); p.metal[i]=.6; p.rough[i]=.07
    ed=np.isin(pt,(STEEL,DARK))*(1-p.ao)*ss(.3,.65,n2)*.6; p.mix(V(.07,.06,.05),ed)
    p.save(f'{WK}/{ID}',size=res,ao_in_alb=.40); em=np.zeros((len(P),3),F); k=(pt==GLOW)&~noz; em[k]=V(.22,.62,.20); rr=np.hypot(P[noz,0],z[noz]-2.14); th=np.arctan2(P[noz,0],z[noz]-2.14); em[noz]=V(1.,.36,.08)*((.05+.45*(.5+.5*np.cos(18*th))**2*ss(.10,.22,rr)*ss(.46,.36,rr)))[:,None]
    im=(p.fill(p.image(em))[::-1]*255).clip(0,255).astype(np.uint8); cv2.imwrite(f'{WK}/{ID}_emi.png',cv2.resize(im,(1024,1024),interpolation=cv2.INTER_AREA)[...,::-1]); log('paint')
def shearv(P):
    """vzdálenost od náběžné hrany vstupu vzduchu"""
    x=np.abs(P[:,0]); z=P[:,2]; up=z>2.27; e=3.5+np.where(up,-np.abs(x-1.36)*np.where(x<1.36,1.0,1.25)*ss(.62,.98,x),-.375-.62*np.clip((2.27-z)/1.05,0,1)); return np.abs(e-P[:,1])

def export_():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/{ID}.blend'); o=bpy.data.objects['hull']; g=bpy.data.objects['Glass']; ma=pbr_material(ID,f'{WK}/{ID}'); nt=ma.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{WK}/{ID}_emi.png'); t.image.name=ID+'_emi'; u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='atlas'; nt.links.new(u.outputs[0],t.inputs[0]); nt.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=6.
    o.data.materials.clear(); o.data.materials.append(ma); g.data.materials.clear(); g.data.materials.append(glass_material((.20,.14,.05),.30)); out={}; c=Vector(CG)
    for i in range(len(OB)-1,0,-1): out[OB[i]]=split_faces(o,getattr_(o,'obj')==i,OB[i])
    out['Body']=o; o.name='Body'; out['Glass']=g
    for q in out.values(): q.data.transform(Matrix.Translation(-c))
    W=lambda *v: Vector(v)-c
    for s,n in((-1,'L'),(1,'R')):
        a,b2=W(s*1.80,-4.13,2.25),W(s*5.03,-3.395,2.27); pivot(out['Aileron'+n],(a+b2)/2,xaxis=(b2-a) if s>0 else (a-b2)); pivot(out['Elevator'+n],W(s*1.72,-6.45,2.242))
        d=lambda h,y_: W(s*(1.36+h*math.sin(math.radians(26.4))),y_,2.36+h*math.cos(math.radians(26.4))); a,b2=d(.10,-5.47),d(2.30,-6.93); pivot(out['Rudder'+n],(a+b2)/2,zaxis=b2-a)
        pivot(out['Aux'+n],W(s*.54,sum(AX)/2,ztop(.54,.5))); pivot(out['FanLow'+n],W(s*.46,1.95,zbot(.46,1.95))); pivot(out['NozDoor'+n],W(s*.53,sum(NB)/2,zbot(.53,sum(NB)/2)))
    pivot(out['FanDoor'],W(0,FD[0]+.02,ztop(0,FD[0])-.02)); pivot(out['Fan'],W(*FAN)); [pivot(out[f'Noz{i+1}'],W(*NZ[i])) for i in range(3)]
    bpy.context.view_layer.update()
    for i in(1,2): set_parent(out[f'Noz{i+1}'],out[f'Noz{i}'])
    es=[empty('WingtipL',W(-5.35,-3.2,2.278)),empty('WingtipR',W(5.35,-3.2,2.278)),empty('CockpitCam',W(0,1.74+2.44*.93,2.29+.70)),empty('Gun_1',W(0,1.18,1.06)),empty('Exhaust_1',W(0,-6.45,2.14),out['Noz3'])]
    for q in out.values(): finish_uvs(q)
    al=list(out.values()); path=f'{OUT}/aircraft/{ID}.glb'; export(path,al+es,92); t1=report(path); bpy.context.view_layer.update()
    v=np.concatenate([arr(q)@np.array(q.matrix_world)[:3,:3].T+np.array(q.matrix_world)[:3,3] for q in al]); d=v.max(0)-v.min(0); json.dump(dict(tris=t1,length=round(float(d[1]),2),span=round(float(d[0]),2),height=round(float(d[2]),2)),open(f'{WK}/{ID}.json','w')); print('rozměry',d,v.min(0),v.max(0))
if __name__=='__main__':
    st=[a for a in sys.argv[1:] if a!='nobake'] or ['geo','paint','export']
    if 'geo' in st: geo()
    if 'paint' in st: paint()
    if 'export' in st: export_()
