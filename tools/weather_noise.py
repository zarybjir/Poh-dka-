import numpy as np,sys
from PIL import Image
from scipy.spatial import cKDTree
rng=np.random.default_rng(5)
def worley(n,c):
    pts=(np.stack(np.meshgrid(*[np.arange(c)]*3,indexing='ij'),-1).reshape(-1,3)+rng.random((c**3,3)))/c
    t=cKDTree(pts,boxsize=1.0); g=(np.stack(np.meshgrid(*[np.arange(n)]*3,indexing='ij'),-1).reshape(-1,3)+.5)/n
    d,_=t.query(g,workers=2); return 1-np.clip(d.reshape(n,n,n)*c/1.1,0,1)
def perlin(n,c,dim=3):
    # spektrální tileable šum
    f=np.fft.fftn(rng.standard_normal((n,)*dim)); k=np.sqrt(sum(x*x for x in np.meshgrid(*[np.fft.fftfreq(n,1/n)]*dim,indexing='ij')))
    s=np.where(k>0,1/np.maximum(k,c)**(dim/2+.9),0)*(k>=c*.5); a=np.real(np.fft.ifftn(f*s)); a=(a-a.mean())/a.std(); return np.clip(a*.2+.5,0,1)
def fbm(n,c): return worley(n,c)*.625+worley(n,c*2)*.25+worley(n,c*4)*.125
n=128; p=perlin(n,3); w=fbm(n,4); pw=np.clip((p-(1-w)*-1*0-0)*1,0,1); pw=np.clip(w+(p-.5)*1.0*(1),0,1)
a=np.stack([pw,fbm(n,6),fbm(n,12),worley(n,24)],-1); d=sys.argv[1]
(a*255).astype(np.uint8).tofile(d+'/cloud_shape_128.bin')
n=32; b=np.stack([fbm(n,2),fbm(n,4),fbm(n,6),fbm(n,8)],-1); (b*255).astype(np.uint8).tofile(d+'/cloud_detail_32.bin')
w=np.stack([perlin(512,3,2),perlin(512,8,2),perlin(512,20,2)],-1); Image.fromarray((w*255).astype(np.uint8)).save(d+'/weather.png')
x=rng.random((128,128)); 
for _ in range(30):
    f=np.fft.fft2(x-.5); k=np.hypot(*np.meshgrid(np.fft.fftfreq(128),np.fft.fftfreq(128))); y=np.real(np.fft.ifft2(f*np.clip(k*2.5,0,1))); x=np.argsort(np.argsort(y.ravel())).reshape(128,128)/16383
Image.fromarray((x*255).astype(np.uint8)).save(d+'/blue_noise_128.png'); print(a.mean((0,1,2)),b.mean((0,1,2)))
