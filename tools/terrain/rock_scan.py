"""Skutečný reliéf skalních stěn ze swissALTI3D (0,5 m, © swisstopo): výběr stěn, srovnání do roviny a bezešvé povrchy.
rock_scan.py PRACOVNÍ_SLOŽKA"""
import json,numpy as np,subprocess,sys
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/'); G=R+'regions/eiger/'; W=sys.argv[1]; os.makedirs(W,exist_ok=True)
m=json.load(open(G+'meta.json')); print({k:v for k,v in m.items() if not isinstance(v,(list,dict))})
h=np.frombuffer(__import__('zstandard').ZstdDecompressor().decompress(open(G+'height.zst','rb').read(),max_output_size=1<<26),np.uint16).reshape(4096,4096).astype(np.float32)/65535*(m['h_max']-m['h_min'])+m['h_min']
from PIL import Image
k=np.asarray(Image.open(G+'masks.png')); print(k.shape)
n=100; r=[]  # okna 600 m
yy,xx=np.mgrid[0:n,0:n]; A=np.c_[xx.ravel()*6.,yy.ravel()*6.,np.ones(n*n)]; P=np.linalg.pinv(A)
for j in range(0,4096-n,50):
    for i in range(0,4096-n,50):
        w=h[j:j+n,i:i+n]; c=P@w.ravel(); s=np.hypot(c[0],c[1]); 
        if not .8<s<1.7: continue
        q=k[j:j+n,i:i+n]
        if (q[...,0]>60).mean()>.05 or (q[...,1]>60).mean()>.08: continue
        res=w.ravel()-A@c; r.append((res.std()/s**.5,s,np.degrees(np.arctan2(c[1],c[0])),(i+n/2)*6-12288,(j+n/2)*6-12288,w.mean()))
r.sort(); 
for x in r[:14]: print([round(float(v),2) for v in x])
a=[x for x in r if x[1]<1.1][:3]+[x for x in r if x[1]>=1.15][:6]
print('strmé',[[round(float(v),2) for v in x] for x in a[3:]])
import pyproj,rasterio,os
from concurrent.futures import ThreadPoolExecutor
from scipy.ndimage import map_coordinates,gaussian_filter
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif')
T=pyproj.Transformer.from_crs(m['projection'],2056,always_xy=True)
def item(e,n):
    for y in range(2025,2018,-1):
        u=f'https://data.geo.admin.ch/ch.swisstopo.swissalti3d/swissalti3d_{y}_{e}-{n}/swissalti3d_{y}_{e}-{n}_0.5_2056_5728.tif'
        if subprocess.run(['curl','-sfI','-m','15','-o','/dev/null',u]).returncode==0: return u
def grab(q):
    i,x=q; s=x[1]; th=np.radians(x[2]); L=512.; N=1280
    # v = po spádnici dolů (délka po svahu), u = podél svahu
    v,u=np.meshgrid((np.arange(N)+.5)*.5-N*.25,(np.arange(N)+.5)*.5-N*.25,indexing='ij')
    cs=1/np.hypot(1,s); dx,dz=-np.cos(th),-np.sin(th)
    X=x[3]+dx*v*cs-dz*u; Z=x[4]+dz*v*cs+dx*u
    E,Nn=T.transform(X.ravel(),-Z.ravel()); E=np.array(E).reshape(N,N);Nn=np.array(Nn).reshape(N,N)
    o=np.full((N,N),np.nan,np.float32)
    for e in range(int(E.min()//1000),int(E.max()//1000)+1):
        for n in range(int(Nn.min()//1000),int(Nn.max()//1000)+1):
            k=(E//1000==e)&(Nn//1000==n)
            if not k.any(): continue
            u_=item(e,n)
            if not u_: print('chybí',e,n); return
            with rasterio.open('/vsicurl/'+u_) as d:
                cx=(E[k]-d.bounds.left)/.5-.5; cy=(d.bounds.top-Nn[k])/.5-.5
                a0,a1=max(int(cx.min())-2,0),min(int(cx.max())+3,d.width); b0,b1=max(int(cy.min())-2,0),min(int(cy.max())+3,d.height)
                im=d.read(1,window=((b0,b1),(a0,a1)))
            o[k]=map_coordinates(im,[cy-b0,cx-a0],order=1,mode='nearest')
    # výška kolmo k rovině svahu
    z=(o+v*cs*s)*cs
    np.save(fW+'/p{i}.npy',z); return i
print(list(ThreadPoolExecutor(3).map(grab,enumerate(a))))
rows=[]
for i in range(len(a)):
    if not os.path.exists(fW+'/p{i}.npy'): continue
    z=np.load(fW+'/p{i}.npy'); z=z-gaussian_filter(z,90); gy,gx=np.gradient(z,.5)
    sh=np.clip((-gx*.5+gy*.6+.65)/np.sqrt(1+gx**2+gy**2),0,1); im=Image.fromarray((sh**.6*255).astype(np.uint8)).resize((480,480),Image.LANCZOS); rows.append(im)
o=Image.new('L',(3*484,((len(rows)+2)//3)*484))
for i,im in enumerate(rows): o.paste(im,(i%3*484,i//3*484))
o.save(W+'/p.png')

import numpy as np
from scipy.ndimage import gaussian_filter as g
from PIL import Image
O=R+'textures/'
def tile(z,n=1024):
    b=z.shape[0]-n; t=np.clip(np.linspace(0,1,b),0,1); t=t*t*(3-2*t)
    for ax in (0,1):
        z=np.moveaxis(z,ax,0); w=t[:,None]
        s=np.sqrt(w**2+(1-w)**2)
        z=np.concatenate([((1-w)*z[n:n+b]+w*z[:b])/s, z[b:n]]); z=np.moveaxis(z,0,ax)
    return z
prev=[]
for nm,i,sg in (('stena_a',3,40),('stena_b',5,40),('skala_c',2,30)):
    z=np.load(f'{W}/p{i}.npy'); z=z-g(z,sg); z=14*np.tanh(z/14); z=tile(z); z=z-g(z,sg,mode='wrap')
    gy=(np.roll(z,-1,0)-np.roll(z,1,0)); gx=(np.roll(z,-1,1)-np.roll(z,1,1))  # krok 1 m
    l=np.sqrt(1+gx**2+gy**2); nx,ny=-gx/l,-gy/l
    ao=sum(w*np.clip(.5+(z-g(z,s,mode='wrap'))/(s*k),0,1) for s,w,k in ((2,.3,1.2),(6,.35,1.0),(18,.35,.7)))
    h=np.clip(.5+z/24,0,1)
    im=np.stack([nx*.5+.5,ny*.5+.5,ao,h],-1); Image.fromarray((im*255+.5).astype(np.uint8)).save(O+f'relief_{nm}.png',optimize=True)
    sh=np.clip((nx*.5-ny*.6+.65/l),0,1)**.7*(.35+.75*ao); p=np.tile(sh,(2,2))[512:1536,512:1536]; prev.append((np.clip(p,0,1)*255).astype(np.uint8)); print(nm,z.std(),ao.mean())
Image.fromarray(np.hstack(prev)).resize((1800,600),Image.LANCZOS).save(W+'/t.png')

# hrubší verze pro tvar terénu (relief.py), 3 m na bod, hodnoty v metrech
o=[]
for i in (3,5,7):
    z=np.load(f'{W}/p{i}.npy'); z=z-g(z,70); z=tile(25*np.tanh(z/25)); o.append(z[:1020,:1020].reshape(170,6,170,6).mean((1,3)))
np.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'rock_tiles.npy'),np.float16(o))
