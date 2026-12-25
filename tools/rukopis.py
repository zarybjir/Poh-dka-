"""Dráha školního písma pro obří ruku v 5-3 -> game/scripts/dominanty/rukopis.gd. Potřebuje: pip install Hershey-Fonts numpy pillow scipy."""
import sys
import numpy as np
from HersheyFonts import HersheyFonts
from scipy.interpolate import splprep, splev
f=HersheyFonts(); print(f.default_font_names) if len(sys.argv)>1 else None
f.load_default_font("scripts")
L=["Byly jednou","tři děti. A pak","přišel konec."]
ZN={"ř":"r","ě":"e","š":"s"}
P=[]; M=[]
def tah(q,zv=True):
    q=np.array(q,float); d=np.r_[True,np.linalg.norm(np.diff(q,axis=0),axis=1)>1e-6]; q=q[d]
    if len(q)<2: return
    D=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]
    from scipy.ndimage import gaussian_filter1d as gf
    m=max(4,int(D[-1]/.03)); u=np.linspace(0,D[-1],m); h=np.stack([np.interp(u,D,q[:,k]) for k in (0,1)],1)
    if len(q)>3: e0,e1=h[0].copy(),h[-1].copy(); h=gf(h,2.6,axis=0,mode="nearest"); h[0]=e0; h[-1]=e1
    q=h[np.unique(np.linspace(0,m-1,max(2,int(D[-1]/.11))).astype(int))]
    for i,p in enumerate(q): P.append(p); M.append(1 if i==len(q)-1 else 0)
sc=1.62/21
for li,t in enumerate(L):
    y0=14.2-3.2-li*2.6; x=-6.9; spoj=[]; zn=[]
    def konec():
        global spoj,zn
        if spoj: tah(spoj)
        for z in zn: tah(z)
        spoj=[]; zn=[]
    for ch in t:
        if ch==" ": konec(); x+=.85; continue
        g=list(f.strokes_for_text(ZN.get(ch,ch))); g=[np.array(s,float) for s in g if len(s)]
        A=np.concatenate(g); x0=A[:,0].min() if ch in ".AB" else A[:,0].min()
        for s in g: s[:,0]=(s[:,0]-x0)*sc; s[:,1]=-s[:,1]*sc
        w=max(s[:,0].max() for s in g)
        g=[np.c_[s[:,0]+x,s[:,1]+y0] for s in g]
        if ch in "ABt." : konec() if ch!="t" else None
        for j,q_ in enumerate(g):
            if np.ptp(q_,0).max()<.25: c=q_.mean(0); zn.append([(c[0]+.13*np.cos(a),c[1]+.13*np.sin(a)) for a in np.linspace(0,6.8,14)])   # tečka je malé kolečko, krátká čárka by zanikla; continue
            if ch in ".AB" or (ch=="t" and j==len(g)-1) or (ch in "ij" and j==len(g)-1 and len(q_)<8 and len(g)>1): zn.append(q_); continue
            if j>0:
                if spoj and abs(spoj[-1][0]-q_[0][0])+abs(spoj[-1][1]-q_[0][1])>.12: tah(spoj); spoj=[]
            spoj+=list(map(tuple,q_))
        if ch in ".AB": konec()
        if ch in ZN: cx=x+w*.5; h=y0+.80; zn.append([(cx-.14,h+.26),(cx+.02,h),(cx+.24,h+.30)])
        x+=w-.0+(.12 if ch in "AB." else 0)
    konec()
P=np.array(P); print(len(P),P.min(0),P.max(0))
open(__import__("os").path.join(__import__("os").path.dirname(__file__), "../game/scripts/dominanty/rukopis.gd"),"w").write("class_name Rukopis\n## Psací písmo (Hershey Script Simplex, volné užití): body x, y ve stovkách, 1 = konec tahu. Píše obří ruka v 5-3.\nconst BODY := ["+", ".join(f"{round(a*100)}, {round(b*100)}, {m}" for (a,b),m in zip(P,M))+"]\n")
