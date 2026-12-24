"""Shared atlas for gameplay props (gate, pylon, airfield, boats, bunker...) -> game/models/env/tex/kit_{albedo,normal,orm}.jpg. Same interface as bld_atlas."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2, ph, rast as R
from PIL import Image, ImageDraw, ImageFont
from bld_atlas import Cell, flat, TEX, LUM, s2l, l2s
A = 2048; PXM = 128.
# name: (px, kind/source, periods, crop, sat, target, rough, metal)
BANDS = [('concrete', 384, 'concrete_wall_004', 4, 1, .5, (.30, .29, .27), .9, 0), ('panel', 256, None, 1, 1, 0, (.62, .62, .61), .42, 0), ('hull', 256, None, 1, 1, 0, (.62, .62, .61), .45, 0), ('deck', 128, 'wood_floor_deck', 8, .5, .25, (.20, .145, .095), .8, 0),
         ('steel', 128, None, 1, 1, 0, (.40, .41, .42), .5, .35), ('fabric', 160, None, 1, 1, 0, (.66, .655, .64), .62, 0), ('corrug', 192, 'box_profile_metal_sheet', 5, 1, .2, (.42, .42, .42), .5, .0)]
BY = {}; y = 0
for b in BANDS: BY[b[0]] = (y, b[1]); y += b[1]
CY = y                                                     # 1504, cells 544 px
CELLS = {'tower_win': (0, 0, 256, 192), 'ship_win': (0, 192, 256, 96), 'port': (256, 0, 96, 96), 'grille': (256, 96, 96, 96), 'door_steel': (352, 0, 128, 256), 'hazard': (0, 288, 256, 64), 'mark1': (480, 0, 512, 128), 'mark2': (480, 128, 512, 128), 'mark3': (992, 0, 512, 128), 'fan': (992, 128, 192, 192), 'radarmesh': (1184, 128, 192, 192), 'num': (256, 256, 192, 96), 'wheel': (1376, 128, 128, 128),
         'white': (1504, 0, 64, 64), 'black': (1568, 0, 64, 64), 'red': (1632, 0, 64, 64), 'orange': (1696, 0, 64, 64), 'yellow': (1760, 0, 64, 64), 'glass': (1824, 0, 64, 64), 'chrome': (1888, 0, 64, 64), 'carbon': (1952, 0, 96, 64), 'green': (1504, 64, 64, 64), 'blue': (1568, 64, 64, 64), 'rubber': (1632, 64, 64, 64), 'rust': (1696, 64, 128, 128), 'wool': (1824, 64, 128, 128), 'camo': (0, 352, 512, 192), 'skin': (1504, 192, 128, 128), 'gold': (1952, 64, 64, 64), 'canvas': (512, 352, 384, 192)}
FLAT = set(CELLS)
def band_uv(name): y, h = BY[name]; return (1-(y+h-3)/A, 1-(y+3)/A, (h-6)/PXM)
def cell_uv(name): x, y, w, h = CELLS[name]; return ((x+3)/A, 1-(CY+y+h-3)/A, (x+w-3)/A, 1-(CY+y+3)/A)
G = np.random.default_rng(4)
def fn(h, w, sx, sy=None):
    """periodic gaussian noise, unit std"""
    sy = sy or sx; f = np.fft.rfft2(G.standard_normal((h, w))); ky = np.fft.fftfreq(h)[:, None]; kx = np.fft.rfftfreq(w)[None]; f *= np.exp(-2*np.pi**2*((kx*sx)**2+(ky*sy)**2)); n = np.fft.irfft2(f, (h, w)); return ((n-n.mean())/n.std()).astype(np.float32)
FONT = '/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf'
def text(w, h, s, frac=.62, S=3, font=FONT, track=0, slant=0.):
    im = Image.new('L', (w*S, h*S), 0); d = ImageDraw.Draw(im); f = ImageFont.truetype(font, int(h*S*frac)); b = d.textbbox((0, 0), s, font=f)
    while b[2]-b[0] > w*S*.94: f = ImageFont.truetype(font, int(f.size*.96)); b = d.textbbox((0, 0), s, font=f)
    d.text(((w*S-b[2]-b[0])/2, (h*S-b[3]-b[1])/2), s, font=f, fill=255); a = np.asarray(im, np.float32)/255
    if slant: a = cv2.warpAffine(a, np.float32([[1, -slant, slant*h*S/2], [0, 1, 0]]), (w*S, h*S))
    return cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)
def nrm_of(z, k):
    gx = (np.roll(z, -1, 1)-np.roll(z, 1, 1))*.5*k; gy = (np.roll(z, -1, 0)-np.roll(z, 1, 0))*.5*k; n = np.dstack([-gx, gy, np.ones_like(gx)]); return n/np.linalg.norm(n, axis=-1, keepdims=True)
def panel(h, t, kind):
    """painted metal: neutral white, tinted by vertex colour. panel = aircraft-like, hull = ship plates with rust streaks, fabric = PVC cloth"""
    S = 2; H, W = h*S, A*S; yy, xx = np.meshgrid(np.arange(H), np.arange(W), indexing='ij'); z = np.zeros((H, W), np.float32); c = np.ones((H, W, 3), np.float32)*np.array(t, np.float32); r = np.full((H, W), .4, np.float32); m = np.zeros((H, W), np.float32); px = PXM*S
    def groove(d, w, dep): return -dep*np.exp(-(d/w)**2)
    lx = lambda p, o=0: np.abs((xx-o+p/2) % p-p/2); ly = lambda v: np.abs(yy-v*H)
    if kind == 'fabric':
        z += (fn(H, W, 60, 14)*.0045+fn(H, W, 14, 26)*.0014+fn(H, W, 4)*.0006); seam = groove(lx(px*2), 5, .010); z += seam; c *= (1+.03*fn(H, W, 40)-.10*np.exp(-(lx(px*2)/4.)**2))[..., None]; st = np.abs(lx(px*2)-9) < 1.2; c[st & ((yy//6) % 2 == 0)] *= .72; r[:] = .55
    elif kind == 'steel': sp = fn(H, W, 7); c *= (1+.05*np.round(sp*1.5)/1.5+.04*fn(H, W, 60, 20)-.07*np.clip(fn(H, W, 5, 60)-.6, 0, 2))[..., None]; ru = np.clip(fn(H, W, 9, 14)-1.9, 0, .7)[..., None]; c = c*(1-ru)+np.array([.17, .075, .035])*ru; r += .10+.05*sp; m[:] = .35*(1-ru[..., 0]); z += fn(H, W, 30)*.0006
    else:
        p = 2 if kind == 'panel' else 4; rowsv = (0, .5, 1) if kind == 'panel' else (0, 1); jn = np.zeros((H, W), np.float32)
        for i, v in enumerate(rowsv):
            dd = ly(v); z += groove(dd, 2.2, .004); jn = np.maximum(jn, np.exp(-(dd/2.6)**2))
        for i in range(len(rowsv)-1):
            k = (yy >= rowsv[i]*H) & (yy < rowsv[i+1]*H); dd = lx(px*p, (i % 2)*px*p/2); z += np.where(k, groove(dd, 2.2, .004), 0); jn = np.maximum(jn, np.where(k, np.exp(-(dd/2.6)**2), 0))
            # rivets
            if kind == 'panel':
                for oy in (.06, .94): cy = (rowsv[i]+(rowsv[i+1]-rowsv[i])*oy)*H; q = np.hypot((xx % 32)-16, yy-cy); z += np.where(k, .0022*np.exp(-(q/3.2)**4), 0); jn = np.maximum(jn, np.where(k & (np.abs(q-4) < 1.1), .35, 0))
                q = np.hypot(np.abs(dd)-13, (yy % 32)-16); z += np.where(k, .0022*np.exp(-(q/3.2)**4), 0); jn = np.maximum(jn, np.where(k & (np.abs(q-4) < 1.1), .35, 0))
        z += fn(H, W, 70, 40)*(.0008 if kind == 'panel' else .0040); big = fn(H, W, 160, 40); streak = np.clip(fn(H, W, 5, 90)*.6+fn(H, W, 16, 120)*.5-.7, 0, 2); fine = fn(H, W, 1.5)
        dirt = np.clip(.035+.03*big+.05*streak, 0, .5)*(1. if kind == 'panel' else 1.8); c = c*(1-dirt[..., None])+np.array([.10, .085, .065])*dirt[..., None]; c *= (1+.015*fine)[..., None]; c *= (1-.62*np.clip(jn, 0, 1))[..., None]; r += .10*dirt*4+.03*fn(H, W, 12)
        chip = (fn(H, W, 3)+.8*fn(H, W, 12)+2.0*jn) > (4.3 if kind == 'panel' else 3.4); c[chip] = (.22, .215, .21) if kind == 'panel' else (.14, .055, .025); r[chip] = .6
        if kind == 'hull':
            src = np.clip(fn(H, W, 3, 2)-2.1, 0, 1)+.6*(chip & (jn > .3)); ru = np.zeros((H, W), np.float32); acc = np.zeros(W, np.float32)
            for q in range(2):
                for yv in range(H): acc = acc*.985+src[yv]*.16; ru[yv] = acc
            ru = np.clip(cv2.GaussianBlur(ru, (0, 0), 1.6), 0, .75)[..., None]; c = c*(1-ru)+np.array([.20, .085, .035])*ru; r += .3*ru[..., 0]
    f = lambda a: cv2.resize(a.astype(np.float32), (A, h), interpolation=cv2.INTER_AREA); return f(c), f(nrm_of(z, px)), f(np.clip(r, .1, 1)), np.ones((h, A), np.float32), f(m)
def mark(w, h, bg, fg, s, sub=None, stripe=None):
    c, n, r, a = flat(w, h, bg, .45, 0, .02); t = text(w, h if not sub else int(h*.72), s, .70, slant=.18); T = np.zeros((h, w), np.float32); T[:t.shape[0]] = t
    if sub: q = text(w, h-t.shape[0], sub, .62); T[t.shape[0]:] = q
    if stripe:
        for i, sc in enumerate(stripe): k = np.abs(np.arange(h)-(h*(.90+.0*i))) < 0; 
    return c*(1-T[..., None])+np.array(fg, np.float32)*T[..., None], n, r, a
def make():
    alb = np.zeros((A, A, 3), np.float32); nor = np.zeros_like(alb); nor[..., 2] = 1; orm = np.ones((A, A, 3), np.float32); orm[..., 2] = 0
    for name, h, src, per, crop, sat, tgt, ro, me in BANDS:
        g = np.s_[BY[name][0]:BY[name][0]+h]
        if src is None: c, n, r, ao, m = panel(h, tgt, name); alb[g] = c; nor[g] = n; orm[g] = np.dstack([ao, r, m]); continue
        t = ph.tex(src); rd = lambda k: R.imread(t[k]).astype(np.float32)/255 if k in t else None; c = s2l(rd('Diffuse')); n = rd('nor_gl')*2-1; ao = rd('AO'); rr = rd('Rough'); q = int(c.shape[0]*crop); W = A//per
        k = lambda a: cv2.resize(np.concatenate([cv2.resize(a[:q], (W, h), interpolation=cv2.INTER_AREA)]*per, 1), (A, h)); c, n = k(c), k(n); ao = k(ao) if ao is not None else np.ones((h, A), np.float32); rr = k(rr) if rr is not None else np.full((h, A), ro, np.float32); ao = ao if ao.ndim == 2 else ao[..., 0]; rr = rr if rr.ndim == 2 else rr[..., 0]
        T = np.array(tgt); ty = T@LUM; Y = c@LUM; lf = np.maximum(cv2.GaussianBlur(Y, (0, 0), 60), 1e-3); Y2 = Y*(Y.mean()/lf)**.6; ch = c/np.maximum(Y, 1e-4)[..., None]; ch = np.clip(T/ty*(1+(ch/ch.mean((0, 1))-1)*sat), 0, None); c = ch*(Y2/Y2.mean())[..., None]*ty; big = fn(h, A, 120, 60); c *= (1+.07*big)[..., None]
        if name == 'concrete': st = np.clip(fn(h, A, 6, 120)*.7+fn(h, A, 22, 160)*.6-.4, 0, 2); c *= (1-.16*st)[..., None]*np.array([1, .985, .95])
        alb[g] = c*(.6+.4*ao)[..., None]; nor[g] = n; orm[g] = np.dstack([ao, np.clip(rr*.5+ro*.5, .05, 1), np.full((h, A), me)])
    def tower_win():
        c = Cell(256, 192, 2., 1.5, (.10, .10, .10)); c.rect(0, 0, 2, 1.5, (.16, .165, .17), .05, .4); c.glass(.06, .06, 1.94, 1.44, -.02, False); k = (c.x > .06) & (c.x < 1.94) & (c.y > .06) & (c.y < 1.44); c.c[k] = (np.array([.020, .036, .038])*(1.5-.7*c.y[..., None]))[k]; c.c[k & (c.y > 1.12)] *= .45; return c.done()
    def ship_win():
        c = Cell(256, 96, 2., .75, (.62, .62, .61)); c.rect(0, 0, 2, .75, (.62, .62, .61), 0, .45, .03)
        for x in (.10, 1.10):
            rr = lambda o: (np.hypot(np.maximum(np.abs(c.x-x-.4)-.30, 0), np.maximum(np.abs(c.y-.375)-.18, 0)) < .10-o); c.rect(0, 0, 2, .75, (.40, .40, .40), .02, .4, m=rr(0)); c.rect(0, 0, 2, .75, (.012, .017, .020), -.02, .07, 0, m=rr(.03))
        return c.done()
    def port():
        c = Cell(96, 96, .75, .75, (.62, .62, .61)); r = np.hypot(c.x-.375, c.y-.375); c.rect(0, 0, 1, 1, (.62, .62, .61), 0, .45, .03); c.rect(0, 0, 1, 1, (.35, .35, .34), .03, .35, m=r < .26); c.rect(0, 0, 1, 1, (.012, .017, .020), -.02, .07, 0, m=r < .19); return c.done()
    def grille():
        c = Cell(96, 96, .75, .75, (.30, .30, .30)); c.rect(0, 0, 1, 1, (.33, .33, .33), .02, .5)
        for i in range(8): c.rect(.06, .07+i*.08, .69, .07+i*.08+.045, (.02, .02, .02), -.03, .7)
        return c.done()
    def door_steel():
        c = Cell(128, 256, 1.1, 2.2, (.3, .3, .3)); c.rect(0, 0, 1.1, 2.2, (.40, .40, .39), .03, .5); c.rect(.08, .08, 1.02, 2.14, (.085, .12, .13), 0, .5); c.rect(.32, .35, .78, .85, (.35, .35, .35), .02); c.glass(.36, .39, .74, .81, -.01, False); c.rect(.86, 1.10, .95, 1.22, (.5, .5, .5), .05, .3); c.rect(.2, 1.4, .9, 1.42, (.05, .07, .08), -.01); return c.done()
    def hazard():
        c = Cell(256, 64, 2., .5, (.6, .42, .03)); c.rect(0, 0, 2, .5, (.02, .02, .02), 0, .5, m=((c.x+c.y) % .5) < .25); return c.done()
    def fan():
        c = Cell(192, 192, 1., 1., (.012, .012, .013)); r = np.hypot(c.x-.5, c.y-.5)*2; th = np.arctan2(c.y-.5, c.x-.5); b = ((th/(2*np.pi)*7+r*.35) % 1); m = (b < .55) & (r < .93) & (r > .2); c.rect(0, 0, 1, 1, (.045, .046, .05), .02, .35, m=m); c.c[m] *= (.5+1.4*b[m])[:, None]; c.rect(0, 0, 1, 1, (.55, .55, .55), .04, .3, m=r < .20); c.rect(0, 0, 1, 1, (.60, .18, .02), .05, .3, m=r < .09); return c.done()
    def mesh_():
        c = Cell(192, 192, 1.5, 1.5, (.015, .017, .02)); c.rect(0, 0, 1.5, 1.5, (.55, .55, .54), .01, .5, m=((c.x % .125) < .035) | ((c.y % .125) < .035)); return c.done()
    def wheel():
        c = Cell(128, 128, 1, 1, (.02, .02, .02)); r = np.hypot(c.x-.5, c.y-.5)*2; c.rect(0, 0, 1, 1, (.45, .45, .44), .02, .4, m=r < .58); c.rect(0, 0, 1, 1, (.10, .10, .10), 0, .5, m=(r < .46) & (((np.arctan2(c.y-.5, c.x-.5)/(2*np.pi)*6) % 1) < .45) & (r > .2)); return c.done()
    def camo():
        c, n, r, a = flat(512, 192, (.075, .085, .040), .85, 0, .12); q = fn(192, 512, 16); p = fn(192, 512, 14); f = fn(192, 512, 1.); c[q > .5] = (.105, .080, .045); c[p > .75] = (.030, .042, .022); c[(q+p) < -1.6] = (.16, .15, .10); return np.clip(c*(1+.12*f[..., None]), 0, 1), nrm_of(fn(192, 512, 9)*.02, 60), r, a
    def wool():
        c, n, r, a = flat(128, 128, (.50, .455, .38), .95, 0, .1); z = fn(128, 128, 2.2); c *= (.86+.17*z+.10*fn(128, 128, 9))[..., None]; return np.clip(c, .05, .9), nrm_of(z*.02, 60), r, a
    def rust():
        c, n, r, a = flat(128, 128, (.15, .062, .028), .85, 0, .2); z = fn(128, 128, 5); c *= (1+.35*z)[..., None]; return np.clip(c, .01, 1), nrm_of(fn(128, 128, 1.5)*.01, 60), r, a
    def canvas():
        c, n, r, a = flat(384, 192, (.60, .585, .54), .8, 0, .05); z = fn(192, 384, 24, 8)*.03+fn(192, 384, 6)*.006; s = np.abs((np.arange(192) % 38)-19)[:, None]; c = c*(1-.18*(s < 1.2)[..., None]); return c, nrm_of(z, 40), r, a
    W_, O_, K_ = (.66, .655, .64), (.62, .155, .012), (.018, .019, .022)
    num = flat(192, 96, W_, .45, 0, .02); t = text(192, 96, 'H-07', .7)[..., None]; num = (num[0]*(1-t)+np.array(K_)*t, *num[1:])
    C = dict(tower_win=tower_win(), ship_win=ship_win(), port=port(), grille=grille(), door_steel=door_steel(), hazard=hazard(), fan=fan(), radarmesh=mesh_(), wheel=wheel(), num=num, camo=camo(), wool=wool(), rust=rust(), canvas=canvas(), mark1=mark(512, 128, W_, K_, 'NAD HŘEBENY', 'ALPINE AIR TROPHY'), mark2=mark(512, 128, W_, (.42, .02, .015), 'VEKTRA', 'AERO SYSTEMS'), mark3=mark(512, 128, W_, (.015, .06, .25), 'ORLÍK', 'FLIGHT INSTRUMENTS'),
             white=flat(64, 64, W_, .45, 0, .03), black=flat(64, 64, K_, .5), red=flat(64, 64, (.46, .022, .016), .42, 0, .05), orange=flat(64, 64, O_, .42, 0, .05), yellow=flat(64, 64, (.62, .42, .02), .45, 0, .05), glass=flat(64, 64, (.014, .020, .022), .06, 0, .02), chrome=flat(64, 64, (.62, .62, .62), .22, 0, .03), carbon=flat(96, 64, (.022, .022, .024), .35), green=flat(64, 64, (.03, .10, .045), .5, 0, .08), blue=flat(64, 64, (.02, .055, .17), .45, 0, .06), rubber=flat(64, 64, (.018, .018, .018), .9), skin=flat(128, 128, (.035, .028, .024), .8, 0, .2), gold=flat(64, 64, (.62, .42, .12), .28))
    for k, (x, y, w, h) in CELLS.items(): d = C[k]; g = np.s_[CY+y:CY+y+h, x:x+w]; alb[g] = d[0]; nor[g] = d[1]; orm[g] = np.dstack([d[3], d[2], np.ones((h, w))*(1. if k in ('chrome', 'gold') else 0)])
    nor /= np.maximum(np.linalg.norm(nor, axis=-1, keepdims=True), 1e-6); b8 = lambda a: np.clip(a*255+.5, 0, 255).astype(np.uint8)[..., ::-1]; f444 = [cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444]
    cv2.imwrite(TEX+'/kit_albedo.jpg', b8(l2s(np.clip(alb, 0, 1))), [cv2.IMWRITE_JPEG_QUALITY, 94]+f444); cv2.imwrite(TEX+'/kit_normal.jpg', b8(nor*.5+.5), [cv2.IMWRITE_JPEG_QUALITY, 92]+f444); cv2.imwrite(TEX+'/kit_orm.jpg', b8(orm), [cv2.IMWRITE_JPEG_QUALITY, 90]+f444)
if __name__ == '__main__': make()
