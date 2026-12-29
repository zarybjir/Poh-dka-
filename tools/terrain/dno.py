"""Mapy hloubek pro rybaření: game/rybareni/dno/<oblast>.zst (1024², u16 v decimetrech) a vody.json (vodní plochy).
Skutečná batymetrie v datech krajin není. Hloubka vychází z tvaru břehu (strmý sráz pokračuje pod hladinou), vzdálenosti od něj
a z největší skutečné hloubky jezera; hrboly, mělčiny a hrany jsou vymyšlené. usage: python -I dno.py [oblast…]"""
import zstandard, json, glob, os, sys, cv2, numpy as np
from scipy import ndimage as ni
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game'); R=G+'/regions'; O=G+'/rybareni/dno'; NEAR=24576.; M=2048; PX=NEAR/M
HL={'Hallstätter See':125,'Altausseer See':53,'Vorderer Gosausee':69,'Hinterer Gosausee':36,'Brienzersee':260,'Thunersee':217,'Bachalpsee':16,'Sägistalsee':9,'Tenaya Lake':35,'May Lake':20,
'Tauernmoossee':48,'Wasserfallboden':95,'Mooserboden':90,'Weißsee':45,'Sandersee':20,'Lago Viedma':140,'Bahía Túnel':60,'Laguna Torre':70,'Lago Eléctrico':60,'Laguna Cóndor':35,'Laguna Capri':18,'Eidsvatnet':50,'Djupvatnet':55,
'Řeka Hudson':17,'East River':18,'Newyorský záliv':20,'Dubajský záliv':8,'Perský záliv':22,'Nádrž v Central Parku':9}
FJ={'geiranger':[('Sunnylvsfjorden',(-9499,-4698,-2660,5430),390),('Geirangerfjorden',(-2660,520,8157,5100),255),('Norddalsfjorden',(-9000,-13056,5000,-2042),380)]}
def zst(p): return np.frombuffer(zstandard.ZstdDecompressor().stream_reader(open(p,'rb')).read(),'<u2')
def noise(seed,cell):
    r=np.random.default_rng(seed); n=int(NEAR/cell)+3; a=cv2.resize(r.random((n,n)).astype(np.float32),(int(n*cell/PX)+1,)*2,interpolation=cv2.INTER_CUBIC); return np.clip(a[:M,:M],0,1)
def run(rid):
    d=f'{R}/{rid}/'; m=json.load(open(d+'meta.json')); s=m['h_max']-m['h_min']; h=zst(d+'height.zst').reshape(4096,4096); H=cv2.resize(h.astype(np.float32),(M,M),interpolation=cv2.INTER_AREA)/65535*s+m['h_min']
    b=cv2.imread([x for x in glob.glob(d+'masks.*') if not x.endswith('import')][0],-1)[...,0]; w=cv2.resize(b,(M,M),interpolation=cv2.INTER_AREA)>127
    pad=np.pad(w,1,mode='edge'); dist,idx=ni.distance_transform_edt(np.pad(pad,40,mode='edge'),return_indices=True); c=slice(41,41+M); dist=dist[c,c]*PX-PX*.5; iy=np.clip(idx[0][c,c]-41,0,M-1); ix=np.clip(idx[1][c,c]-41,0,M-1)
    # sklon souše kousek nad břehem, hladce přenesený na vodu
    hs=cv2.GaussianBlur(H,(0,0),3); gy,gx=np.gradient(hs,PX); sl=np.hypot(gx,gy); land=(~w).astype(np.float32); sl=cv2.GaussianBlur(sl*land,(0,0),5)/np.maximum(cv2.GaussianBlur(land,(0,0),5),1e-3); sl=cv2.GaussianBlur(sl[iy,ix],(0,0),6)
    lab,n=ni.label(w,np.ones((3,3))); mx=ni.maximum(dist,lab,np.arange(n+1)); mx=np.atleast_1d(mx); far=mx[lab]
    yy,xx=np.mgrid[0:M,0:M].astype(np.float32); X=(xx+.5)*PX-NEAR/2; Z=(yy+.5)*PX-NEAR/2
    D=np.minimum(3+.13*far,45.).astype(np.float32); nm=np.zeros((M,M),np.int16); L=[]
    ws=sorted([x for x in m['water'] if x.get('name') and (x.get('bbox') or x.get('kind')=='sea')],key=lambda x:-x['area'])
    if rid in FJ: ws=[dict(name=a,bbox=q,kind='sea',level=0,area=1e9) for a,q,_ in FJ[rid]]+ws; HL.update({a:q for a,_,q in FJ[rid]})
    sea=[x for x in ws if not x.get('bbox')]
    if sea: # města: nejbližší pojmenovaný bod
        dd=np.stack([(X-x['center'][0])**2+(Z-x['center'][1])**2 for x in sea]); park=[i for i,x in enumerate(sea) if 'Nádrž' in x['name']]
        for i in park: q=np.where(w,dd[i],9e18); j=lab[np.unravel_index(q.argmin(),q.shape)]; dd[i]=np.where(lab==j,-1,9e18)
        k=dd.argmin(0)
        for i,x in enumerate(sea): L.append(dict(name=x['name'],kind='nadrz' if 'Nádrž' in x['name'] else 'more')); q=w&(k==i); nm[q]=len(L); D[q]=HL.get(x['name'],15)
    for x in ws:
        if not x.get('bbox'): continue
        x0,z0,x1,z1=x['bbox']; q=w&(X>=x0-20)&(X<=x1+20)&(Z>=z0-20)&(Z<=z1+20)&(nm==0)
        if q.sum()<12: continue
        if x.get('kind')!='sea': # jen souvislé plochy, které obdélník opravdu vyplňují
            cs=np.bincount(lab[q]); i=cs.argmax(); q&=lab==i
        L.append(dict(name=x['name'],kind='more' if x.get('kind')=='sea' else ('prehrada' if x.get('kind')=='reservoir' else 'jezero'))); nm[q]=len(L); D[q]=min(HL.get(x['name'],D[q].max()),6+.35*float(far[q].max())) if x.get('kind')!='sea' else HL.get(x['name'],20)
    D=np.where(w,D,0); wf=w.astype(np.float32); D=np.where(w,cv2.GaussianBlur(D,(0,0),25)/np.maximum(cv2.GaussianBlur(wf,(0,0),25),1e-3),0)
    seed=sum(map(ord,rid)); n1,n2,n3=noise(seed,900),noise(seed+1,260),noise(seed+2,90); sh=np.clip(sl,.03,1.6)*(.55+.9*n1)
    # mělká lavice u břehu, za ní hrana
    shelf=6+46*np.clip(1-sl/.55,0,1)*n2+4*n3; e=np.maximum(dist-shelf,0); d0=np.minimum(dist,shelf)*np.clip(.05+.25*sl,.05,.4); dp=d0+(D*1.02-np.minimum(d0,D))*(1-np.exp(-e*np.clip(sh,.10,1.6)/np.maximum(D,1)))
    dp*=.86+.28*n2; hump=np.clip((n1*.5+n2*.5)-.66,0,.3)/.3; dp*=1-.62*hump*np.clip(e/120,0,1); dp+=(n3-.5)*np.minimum(dp*.18,5); dp=np.clip(dp,.25,D*1.04+.3)*w
    o=cv2.resize(dp.astype(np.float32),(1024,1024),interpolation=cv2.INTER_AREA); open(f'{O}/{rid}.zst','wb').write(zstandard.ZstdCompressor(level=19).compress(np.round(o*10).astype('<u2').tobytes()))
    ns=nm[::4,::4].astype(np.uint8); open(f'{O}/{rid}_v.zst','wb').write(zstandard.ZstdCompressor(level=19).compress(ns.tobytes()))
    out=[]
    for i,x in enumerate(L):
        q=nm==i+1
        if q.sum()*PX*PX<25000 and x['kind']!='more': continue
        # výchozí místo: dost daleko od břehu na rozjezd, přitom ne uprostřed prázdna
        dm=np.where(q&(np.abs(X)<11300)&(np.abs(Z)<11300),dist,0); 
        if dm.max()<60: continue
        t=np.abs(np.minimum(dm,9e9)-min(dm.max()*.8,170))+np.where(dm>0,0,1e6)+n3*30; k=np.unravel_index(t.argmin(),t.shape); lv=float(cv2.resize(zst(d+'water_level.zst').reshape(1024,1024).astype(np.float32),(M,M))[k]/65535*s+m['h_min'])
        out.append(dict(x,i=i+1,area=round(float(q.sum()*PX*PX/1e6),2),depth=round(float(dp[q].max())),sire=round(float(dm.max())),level=round(lv,1)+0.,spot=[round(float(X[k]),1),round(float(Z[k]),1)]))
    print(rid,os.path.getsize(f'{O}/{rid}.zst')//1024,'KB',[(x['name'],x['area'],x['depth'],x['sire'],x['level'],x['spot']) for x in out]); cv2.imwrite(f'/tmp/claude-0/s/607502375828/scratchpad/dno_{rid}.png',cv2.resize(cv2.applyColorMap((255*(1-np.sqrt(o/max(o.max(),1)))).astype(np.uint8),cv2.COLORMAP_OCEAN)*(o>0)[...,None].astype(np.uint8),(700,700))); return out
if __name__=='__main__':
    os.makedirs(O,exist_ok=True); p=O+'/vody.json'; J=json.load(open(p)) if os.path.exists(p) else {}
    for r in sys.argv[1:] or sorted(x for x in os.listdir(R) if os.path.exists(f'{R}/{x}/meta.json')): J[r]=run(r)
    json.dump(J,open(p,'w'),ensure_ascii=False,indent=1)
