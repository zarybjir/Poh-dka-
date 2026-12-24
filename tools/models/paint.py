"""Object-space texture painting on baked atlas arrays (numpy). Colours are sRGB 0..1 arrays, positions metres in the working frame."""
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
F=np.float32
import ctypes, os, subprocess, tempfile
_vol={}
def _lib():
    so=os.path.join(tempfile.gettempdir(),'nh_noise_%d.so'%os.getuid()); src=os.path.join(os.path.dirname(os.path.abspath(__file__)),'noise.c')
    if not os.path.exists(so) or os.path.getmtime(so)<os.path.getmtime(src): subprocess.check_call(['gcc','-O3','-march=native','-ffast-math','-fopenmp','-shared','-fPIC',src,'-o',so,'-lm'])
    return ctypes.CDLL(so)
_L=_lib()
def fbm(p,freq=1.,octaves=4,seed=0,gain=.5):
    """value noise 0..1; p (N,3); freq scalar or 3-tuple (cycles per metre)"""
    if (seed,octaves) not in _vol: _vol[(seed,octaves)]=np.concatenate([np.random.default_rng(seed+o).random(64**3,F) for o in range(octaves)])
    v=_vol[(seed,octaves)]; p=np.ascontiguousarray(p,F); out=np.empty(len(p),F); f=np.broadcast_to(np.asarray(freq,F),3).copy(); fp=ctypes.POINTER(ctypes.c_float); c=lambda x:x.ctypes.data_as(fp)
    _L.fbm(c(p),ctypes.c_long(len(p)),c(f),octaves,ctypes.c_float(gain),c(v),64**3,c(out)); return out
def noise(p,freq=1.,seed=0): return fbm(p,freq,1,seed)
def ss(a,b,x): 
    t=np.clip((x-a)/(b-a+1e-12),0,1); return t*t*(3-2*t)
def srgb(l): l=np.clip(l,0,None); return np.where(l<=.0031308,l*12.92,1.055*l**(1/2.4)-.055).astype(F)
def hexc(h): return np.array([int(h[i:i+2],16)/255 for i in(0,2,4)],F)

class Paint:
    def __init__(s,maps,res):
        """maps: dict of HxWx? float arrays, needs pos,nrm,ao,part,color; bottom row first"""
        s.res=res; s.m=np.nonzero(maps['pos'][...,3].ravel()>.5)[0]
        g=lambda k,c=3: maps[k].reshape(res*res,-1)[s.m,:c].astype(F)
        s.P=g('pos'); s.N=g('nrm'); s.ao=np.clip(g('ao',1)[:,0],0,1); s.part=np.round(g('part',1)[:,0]).astype(np.int16); s.src=srgb(g('color')); s.mat=np.round(g('mat',1)[:,0]).astype(np.int16) if 'mat' in maps else None
        s.point=g('point',1)[:,0] if 'point' in maps else np.full(len(s.m),.5,F)
        n=len(s.m); s.alb=s.src.copy(); s.rough=np.full(n,.5,F); s.metal=np.zeros(n,F); s.h=np.zeros(n,F); s.nsrc=None
        if 'normal' in maps: s.nsrc=maps['normal'].reshape(res*res,-1)[s.m,:3]*2-1
        s.px=s._texel(maps['pos'])
    def _texel(s,pos):
        d=np.linalg.norm(pos[1:,:-1,:3]-pos[:-1,:-1,:3],axis=-1); ok=(pos[1:,:-1,3]>.5)&(pos[:-1,:-1,3]>.5)&(d>1e-6)
        return float(np.median(d[ok]))
    def mix(s,col,w): 
        w=np.asarray(w,F); w=w[:,None] if w.ndim==1 else w; s.alb+= (np.asarray(col,F)-s.alb)*w
    def mul(s,k): s.alb*=np.asarray(k,F)[:,None] if np.ndim(k)==1 else np.asarray(k,F)
    def lerp(s,name,val,w): a=getattr(s,name); a+=(val-a)*w
    def image(s,flat,fill=0.):
        flat=np.asarray(flat,F); c=1 if flat.ndim==1 else flat.shape[1]
        im=np.full((s.res*s.res,c),fill,F); im[s.m]=flat.reshape(-1,c); return im.reshape(s.res,s.res,c)
    def fill(s,im):
        """dilate into the gutters so mips do not bleed"""
        mask=np.zeros(s.res*s.res,np.uint8); mask[s.m]=1; mask=mask.reshape(s.res,s.res)
        small=im.astype(F)*mask[...,None]; w=mask.astype(F); out=im.copy(); filled=mask.astype(bool)
        r=4
        for _ in range(6):
            k=(2*r+1,2*r+1); a=cv2.blur(small,k); a=a if a.ndim==3 else a[...,None]; b=cv2.blur(w,k); q=(~filled)&(b>1e-4); out[q]=a[q]/b[q][:,None]; filled|=q; r*=2
        q=~filled
        if q.any(): out[q]=im[mask>0].mean(0)
        return out
    def rim(s,width):
        """1 at UV island borders (hard edges of box-like parts) falling to 0 at `width` metres"""
        mk=np.zeros(s.res*s.res,np.uint8); mk[s.m]=1; d=cv2.distanceTransform(np.pad(mk.reshape(s.res,s.res),1),cv2.DIST_L2,5)[1:-1,1:-1].ravel()[s.m]*s.px
        return np.clip(1-d/width,0,1).astype(F)
    def normal(s,strength=1.):
        h=s.fill(s.image(s.h))[...,0]
        dx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)/8/s.px; dy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)/8/s.px
        n=np.stack([-dx*strength,-dy*strength,np.ones_like(dx)],-1).reshape(-1,3)[s.m]
        if s.nsrc is not None: n=np.stack([n[:,0]+s.nsrc[:,0]/np.maximum(s.nsrc[:,2],.2),n[:,1]+s.nsrc[:,1]/np.maximum(s.nsrc[:,2],.2),n[:,2]],-1)
        n/=np.linalg.norm(n,axis=1,keepdims=True); return n
    def save(s,stem,strength=1.,size=None,ao_in_alb=.25):
        """writes <stem>_col.png, _orm.png, _nrm.png (top row first)"""
        alb=np.clip(s.alb*(1-ao_in_alb*(1-s.ao))[:,None],0,1); orm=np.stack([s.ao,np.clip(s.rough,.04,1),np.clip(s.metal,0,1)],-1); n=s.normal(strength)
        for k,f in(('col',alb),('orm',orm),('nrm',n*.5+.5)):
            im=s.fill(s.image(f)); im=(np.clip(im,0,1)*255+.5).astype(np.uint8)[::-1]
            if size and size!=s.res: im=cv2.resize(im,(size,size),interpolation=cv2.INTER_AREA)
            cv2.imwrite(f'{stem}_{k}.png',im[...,::-1],[cv2.IMWRITE_PNG_COMPRESSION,3])
    # ---- decals: planar projection of an RGBA image
    def decal(s,img,center,u,v,size,mask,w=1.,rough=None):
        """img HxWx4 (0..1, sRGB, top row first); u,v unit axes (3,), size (w,h) metres"""
        d=s.P-np.asarray(center,F); a=d@np.asarray(u,F)/size[0]+.5; b=.5-d@np.asarray(v,F)/size[1]
        q=mask&(a>0)&(a<1)&(b>0)&(b<1); H,W=img.shape[:2]
        if not q.any(): return q
        c=cv2.remap(img.astype(F),(a[q]*W-.5).reshape(-1,1).astype(F),(b[q]*H-.5).reshape(-1,1).astype(F),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE).reshape(-1,4) if q.sum()<32000 else _remap_big(img.astype(F),a[q]*W-.5,b[q]*H-.5)
        al=c[:,3]*(w[q] if np.ndim(w) else w); s.alb[q]+=(c[:,:3]-s.alb[q])*al[:,None]
        if rough is not None: s.rough[q]+=(rough-s.rough[q])*al
        return q
def _remap_big(img,x,y):
    n=len(x); k=int(np.ceil(n/8192)); xx=np.zeros(k*8192,F); yy=xx.copy(); xx[:n]=x; yy[:n]=y
    return cv2.remap(img,xx.reshape(k,8192),yy.reshape(k,8192),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE).reshape(-1,img.shape[2])[:n]
def text(t,color,size=256,font='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',outline=None,ow=0,squeeze=1.):
    f=ImageFont.truetype(font,size); b=f.getbbox(t,stroke_width=ow); im=Image.new('RGBA',(b[2]-b[0]+20,b[3]-b[1]+20),tuple(int(c*255) for c in (outline if outline is not None else color))+(0,))
    ImageDraw.Draw(im).text((10-b[0],10-b[1]),t,font=f,fill=tuple(int(c*255) for c in color)+(255,),stroke_width=ow,stroke_fill=tuple(int(c*255) for c in outline)+(255,) if outline is not None else None)
    a=np.asarray(im).astype(F)/255; return a
