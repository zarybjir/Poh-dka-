"""Kreslené panely, tlačítka a rámečky (9 dílů). python3 tools/ui.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game"); O = os.path.join(R, "ui")
rng = np.random.default_rng(4)
pap = np.asarray(Image.open(os.path.join(R, "textures", "papir.png")).convert("RGB")).astype(float)/255
def nz(h, w, s): x = nd.gaussian_filter(rng.standard_normal((h, w)), s); return x/np.abs(x).max()
def panel(name, w, h, rad, col, ink=(58, 38, 58), lw=5, wob=5, shade=.10, dash=None, edge=None):
    S = 2; W, H = w*S, h*S; y, x = np.mgrid[0:H, 0:W].astype(float); m = 9*S; r = rad*S
    dx = np.maximum(np.abs(x-W/2)-(W/2-m-r), 0); dy = np.maximum(np.abs(y-H/2)-(H/2-m-r), 0); d = np.hypot(dx, dy)-r + nz(H, W, 26)*wob*S*.8 + nz(H, W, 9)*wob*S*.18
    a = np.clip(.5-d/2, 0, 1); t = lw*S*(.75+.5*nz(H, W, 14)); line = np.clip((t/2-np.abs(d+lw*S*.8))/1.5+.5, 0, 1)
    c = np.array(col)/255.; tex = np.tile(pap, (H//1024+1, W//1024+1, 1))[:H, :W]; v = 1 - shade*(y/H) + nz(H, W, 40)*.035; img = tex*c*v[..., None]*1.085
    if edge: e = np.exp(d/(14*S))[..., None]*.55; img = img*(1-e)+np.array(edge)/255.*e
    img = img*(1-line[..., None]) + np.array(ink)/255.*line[..., None]
    sh = nd.gaussian_filter(np.roll(np.clip(.5-d/2, 0, 1), (3*S, 0), (0, 1)), 3*S)*.30
    A = a + sh*(1-a); rgb = img*a[..., None]/np.maximum(A, 1e-3)[..., None] + np.array(ink)/255.*(1-a/np.maximum(A, 1e-3))[..., None]
    Image.fromarray((np.clip(np.dstack([rgb, A]), 0, 1)*255).astype(np.uint8)).resize((w, h), Image.LANCZOS).save(f"{O}/{name}.png")
panel("panel", 256, 256, 34, (253, 244, 222), edge=(222, 184, 130))
panel("rec", 256, 200, 44, (255, 250, 236), edge=(236, 206, 160))
panel("tlac", 200, 96, 34, (250, 226, 170), edge=(222, 160, 90), lw=4)
panel("tlac_f", 200, 96, 34, (255, 206, 92), edge=(236, 120, 60), lw=6)
panel("tlac_v", 200, 96, 34, (214, 206, 196), edge=(180, 170, 170), lw=3)
panel("znacka", 96, 96, 38, (255, 236, 170), edge=(240, 170, 80), lw=5, wob=2)
panel("karta", 240, 300, 26, (255, 252, 244), edge=(230, 214, 190), lw=4)
panel("karta_f", 240, 300, 26, (255, 246, 206), edge=(255, 170, 60), lw=8)
# maska akvarelového obrázku
H, W = 600, 900; y, x = np.mgrid[0:H, 0:W].astype(float); q = np.maximum(np.abs(x-W/2)/(W/2), np.abs(y-H/2)/(H/2)); n = nz(H, W, 30)*.10+nz(H, W, 8)*.05+nz(H, W, 3)*.03; a = np.clip((.90-(q+n))*18, 0, 1)
Image.fromarray((a*255).astype(np.uint8)).save(f"{O}/maska.png")
# otevřená kniha
W, H = 1760, 1100; y, x = np.mgrid[0:H, 0:W].astype(float); tex = np.tile(pap, (2, 2, 1))[:H, :W]; u = np.abs(x-W/2)/(W/2)
top = 60 - 34*np.sin(np.clip(u, 0, 1)*np.pi)*(1-u*.4) + 0*x; bot = H-70 - 34*np.sin(np.clip(u, 0, 1)*np.pi)*(1-u*.4); wx = 40 + nz(H, W, 20)*3
def msk(pad): return np.clip(np.minimum(np.minimum(y-top+pad, bot-y+pad), W/2-wx+pad-np.abs(x-W/2)), 0, 1.5)/1.5
c = np.array([253, 243, 218])/255.; sh = 1-.42*np.exp(-u*W/2/46)-.10*np.exp(-((1-u)*W/2-40)/60); img = tex*c*sh[..., None]
page = msk(0); pages = msk(14); cover = msk(34); ln = (np.sin(y*.0+(np.minimum(y-top, bot-y))*1.4+x*.0) > 0)*.10
o = np.dstack([np.full((H, W, 3), 0.)+np.array([128, 52, 48])/255.*(0.9+.25*nz(H, W, 40))[..., None], cover]); 
def over(o, rgb, a): a = a[..., None]; o[..., :3] = o[..., :3]*(1-a)+rgb*a; o[..., 3:] = np.maximum(o[..., 3:], a); return o
o = over(o, np.full((H, W, 3), 1.)*np.array([226, 206, 170])/255.*(1-ln)[..., None], pages); o = over(o, img, page)
def line(m, w): g = np.hypot(*np.gradient(nd.gaussian_filter(m, 1.2))); return np.clip(g*w, 0, 1)
for m, w in ((cover, 5), (pages, 2.5), (page, 3)): o = over(o, np.array([58, 38, 58])/255.*np.ones((H, W, 3)), line(m, w)*.9)
Image.fromarray((np.clip(o, 0, 1)*255).astype(np.uint8)).save(f"{O}/kniha.png")
