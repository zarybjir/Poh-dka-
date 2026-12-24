"""Shared building atlas: horizontally tiling bands + window/door cells -> game/models/env/tex/buildings_{albedo,normal,orm}"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2, ph, rast as R
HERE = os.path.dirname(os.path.abspath(__file__)); TEX = HERE+'/../../game/models/env/tex'; os.makedirs(TEX, exist_ok=True)
A = 2048; PXM = 128.; s2l, l2s = R.s2l, R.l2s; LUM = np.array([.2126, .7152, .0722], np.float32)
# name: (height px, periods over the width, source, crop rows fraction, saturation, target linear mean, roughness, rotate)
BANDS = [('plaster', 272, 7, 'white_plaster_02', 1, .35, (.60, .585, .55), .9, 0), ('wood', 272, 7, 'weathered_brown_planks', 1, .9, (.085, .052, .030), .85, 0), ('boards', 240, 8, 'wood_plank_wall', .8, .25, (.62, .61, .59), .65, 0),
         ('tiles', 208, 8, 'clay_roof_tiles_03', 1, .8, (.150, .062, .038), .85, 0), ('slate', 208, 8, 'grey_roof_01', .5, .5, (.060, .062, .066), .6, 0), ('shingle', 160, 8, 'roof_slates_02', .7, .6, (.105, .090, .074), .9, 0),
         ('stone', 128, 10, 'stone_wall', 1, .5, (.21, .195, .17), .95, 0), ('grass', 96, 10, 'forrest_ground_01', .6, .8, (.075, .100, .030), .95, 0), ('metal', 80, 6, 'box_profile_metal_sheet', .5, .15, (.42, .42, .42), .45, 0)]
BY = {}; y = 0
for b in BANDS: BY[b[0]] = (y, b[1]); y += b[1]
CY = y                                                     # cells start, 384 px high
CELLS = {'win_green': (0, 0, 256, 192), 'win_red': (0, 192, 256, 192), 'win_nor': (256, 0, 192, 192), 'win_hotel': (256, 192, 192, 192), 'rail': (448, 0, 320, 160), 'flowers': (448, 160, 320, 56), 'clock': (448, 216, 168, 168), 'win_small': (616, 216, 152, 168),
         'win_arch': (768, 0, 168, 384), 'door_alp': (936, 0, 200, 384), 'door_nor': (1136, 0, 184, 384), 'door_barn': (1320, 0, 384, 384), 'win_french': (1704, 0, 208, 384), 'dark': (1912, 0, 136, 128), 'copper': (1912, 128, 136, 128), 'gold': (1912, 256, 64, 128), 'white': (1976, 256, 72, 128)}
def band_uv(name): y, h = BY[name]; return (1-(y+h-3)/A, 1-(y+3)/A, (h-6)/PXM)      # v0 bottom, v1 top, metres
def cell_uv(name): x, y, w, h = CELLS[name]; return ((x+2)/A, 1-(CY+y+h-2)/A, (x+w-2)/A, 1-(CY+y+2)/A)
class Cell:
    """supersampled painter: albedo (linear), height, roughness"""
    def __init__(s, w, h, wm, hm, base=(.05, .05, .05), S=3): s.S = S; s.w, s.h, s.wm, s.hm = w, h, wm, hm; s.c = np.ones((h*S, w*S, 3), np.float32)*np.array(base, np.float32); s.z = np.zeros((h*S, w*S), np.float32); s.r = np.full((h*S, w*S), .8, np.float32); s.y, s.x = np.meshgrid((np.arange(h*S)+.5)/(h*S)*hm, (np.arange(w*S)+.5)/(w*S)*wm, indexing='ij'); s.g = np.random.default_rng(w*7+h)
    def rect(s, x0, y0, x1, y1, c, z, r=.7, noise=.06, m=None):
        k = (s.x >= x0) & (s.x < x1) & (s.y >= y0) & (s.y < y1)
        if m is not None: k &= m
        n = cv2.GaussianBlur(s.g.standard_normal(s.z.shape).astype(np.float32), (0, 0), 2)*4; s.c[k] = np.array(c, np.float32)*(1+noise*n[k][:, None]); s.z[k] = z; s.r[k] = r; return k
    def glass(s, x0, y0, x1, y1, z=-.05, curtain=True, m=None):
        k = s.rect(x0, y0, x1, y1, (.012, .015, .018), z, .07, 0, m); u = (s.x-x0)/(x1-x0); v = (s.y-y0)/(y1-y0); s.c[k] *= (1.7-1.2*v[k])[:, None]
        if curtain: q = k & (np.minimum(u, 1-u) < .17+.10*np.clip(v, 0, 1)**1.5+.012*np.sin(v*9)) ; s.c[q] = (np.array([.26, .25, .235])*(.72+.28*np.sin(u*95))[..., None])[q]; q = k & (v < .13+.025*np.abs(np.sin(u*16))); s.c[q] = np.array([.30, .29, .27])*.9
    def done(s):
        f = lambda a: cv2.resize(a, (s.w, s.h), interpolation=cv2.INTER_AREA); z = cv2.GaussianBlur(s.z, (0, 0), s.S*.7); pm = s.w*s.S/s.wm; gx = cv2.Sobel(z, cv2.CV_32F, 1, 0, scale=.125)*pm*.8; gy = cv2.Sobel(z, cv2.CV_32F, 0, 1, scale=.125)*pm*.8; n = np.dstack([-gx, gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=-1, keepdims=True); ao = np.clip(1-np.clip(cv2.GaussianBlur(s.z, (0, 0), .045*pm)-s.z, 0, .06)*12, .35, 1); return f(s.c*(.45+.55*ao[..., None])), f(n), f(s.r), f(ao)
def shutters(col):
    c = Cell(256, 192, 2.0, 1.5, (.60, .585, .55)); W, H = 2., 1.5; c.rect(.50, .06, 1.5, 1.38, (.62, .60, .56), .03); c.rect(.56, .12, 1.44, 1.32, (.42, .40, .36), .035); 
    for i in range(2):
        for j in range(3): c.glass(.60+i*.42, .16+j*.39, .98+i*.42, .16+j*.39+.35, -.03, False)
    c.rect(.46, 1.36, 1.54, 1.44, (.45, .44, .42), .08)
    for x in (.02, 1.52):
        c.rect(x, .06, x+.46, 1.40, col, .045, .6); c.rect(x+.05, .12, x+.41, .68, tuple(q*.8 for q in col), .03); c.rect(x+.05, .76, x+.41, 1.34, tuple(q*.8 for q in col), .03)
        for j in range(13): y = .14+j*.092; y = y if y < .62 else y+.10; (y < 1.3) and c.rect(x+.06, y, x+.40, y+.05, tuple(q*1.05 for q in col), .042)
    return c.done()
def win_nor():
    c = Cell(192, 192, 1.35, 1.5, (.70, .69, .66)); c.rect(0, 0, 1.35, 1.5, (.70, .69, .66), .05); c.rect(.12, .14, 1.23, 1.36, (.66, .65, .62), .02)
    for i in range(2):
        for j in range(3): c.glass(.17+i*.53, .19+j*.39, .17+i*.53+.47, .19+j*.39+.34, -.03, False)
    c.rect(0, 1.40, 1.35, 1.5, (.64, .63, .60), .09); return c.done()
def win_hotel():
    c = Cell(192, 192, 1.5, 1.7, (.55, .53, .48)); c.rect(0, 0, 1.5, 1.7, (.52, .50, .45), .05); c.rect(.14, .14, 1.36, 1.52, (.30, .20, .12), .02); c.glass(.20, .46, .72, 1.47); c.glass(.78, .46, 1.30, 1.47); c.glass(.20, .20, 1.30, .40, curtain=False); c.rect(0, 1.56, 1.5, 1.7, (.48, .46, .42), .10); return c.done()
def win_small():
    c = Cell(152, 168, .9, 1., (.42, .40, .36)); c.rect(0, 0, .9, 1., (.18, .115, .07), .05); c.rect(.10, .10, .80, .90, (.55, .53, .49), .02)
    for i in range(2):
        for j in range(2): c.glass(.14+i*.32, .14+j*.37, .14+i*.32+.29, .14+j*.37+.34, -.02, False)
    return c.done()
def win_french():
    c = Cell(208, 384, 1.35, 2.4, (.55, .53, .49)); c.rect(0, 0, 1.35, 2.4, (.50, .47, .42), .05); c.rect(.12, .12, 1.23, 2.4, (.27, .18, .11), .02); c.glass(.18, .18, .64, 1.70); c.glass(.71, .18, 1.17, 1.70); c.rect(.18, 1.80, .64, 2.32, (.24, .155, .09), .035); c.rect(.71, 1.80, 1.17, 2.32, (.24, .155, .09), .035); return c.done()
def win_arch():
    c = Cell(168, 384, 1.1, 2.6, (.60, .585, .55)); inn = lambda o: ((c.y > .55) | (np.hypot(c.x-.55, c.y-.55) < .55-o)) & (c.x > o) & (c.x < 1.1-o) & (c.y < 2.6-o); c.rect(0, 0, 1.1, 2.6, (.50, .48, .44), .06, m=inn(.02)); g = inn(.13); c.rect(0, 0, 1.1, 2.6, (.08, .08, .085), .0, m=g)
    for i in range(3):
        for j in range(9): c.glass(.15+i*.275, .10+j*.27, .15+i*.275+.25, .10+j*.27+.245, -.05, False, m=inn(.15))
    return c.done()
def door_alp():
    c = Cell(200, 384, 1.25, 2.4, (.35, .33, .30)); c.rect(0, 0, 1.25, 2.4, (.36, .34, .31), .06); c.rect(.12, .12, 1.13, 2.4, (.10, .055, .028), .0, .55); c.glass(.28, .28, .97, .92, -.02, True)
    for j in range(2): c.rect(.24, 1.08+j*.62, 1.01, 1.60+j*.62, (.12, .066, .034), .03, .55)
    c.rect(1.02, 1.25, 1.08, 1.40, (.4, .34, .2), .05, .3); return c.done()
def door_nor():
    c = Cell(184, 384, 1.15, 2.4, (.70, .69, .66)); c.rect(0, 0, 1.15, 2.4, (.70, .69, .66), .06); c.rect(.12, .12, 1.03, .42, (.02, .02, .025), -.03, .07); c.rect(.12, .50, 1.03, 2.4, (.045, .085, .075), .0, .5)
    for i in range(2):
        for j in range(3): c.rect(.18+i*.43, .60+j*.60, .53+i*.43, 1.10+j*.60, (.055, .10, .088), .03, .5)
    return c.done()
def door_barn():
    c = Cell(384, 384, 3., 3., (.10, .062, .036))
    for i in range(20): k = c.g.uniform(.7, 1.25); c.rect(i*.15, 0, i*.15+.138, 3, (.115*k, .070*k, .040*k), .02, .85, .12)
    for x0 in (.0, 1.52):
        for q in (.25, 2.55): c.rect(x0+.04, q, x0+1.44, q+.2, (.085, .052, .030), .06, .85)
        d = np.abs((c.x-x0-.04)*(2.1/1.40)-(2.55-c.y)); m = (d < .16); c.rect(x0+.04, .45, x0+1.44, 2.55, (.085, .052, .030), .055, .85, m=m)
    c.rect(1.485, 0, 1.515, 3, (.01, .008, .006), -.06); return c.done()
def rail():
    c = Cell(320, 160, 2.4, 1.05, (.012, .009, .006)); 
    for i in range(16):
        x0 = i*.15; k = c.g.uniform(.8, 1.2); u = (c.x-x0)/.15; v = c.y/1.05; w = .47-.10*np.exp(-((v-.5)/.08)**2)-.05*np.exp(-((v-.24)/.05)**2)-.05*np.exp(-((v-.76)/.05)**2); c.rect(x0, .06, x0+.15, 1.0, (.125*k, .070*k, .036*k), .03, .8, .1, m=np.abs(u-.5) < w)
    c.rect(0, 0, 2.4, .09, (.13, .075, .040), .06); c.rect(0, .93, 2.4, 1.05, (.105, .060, .032), .06); return c.done()
def flowers():
    c = Cell(320, 56, 2.4, .42, (.028, .058, .012)); g = c.g
    for i in range(1500): x, y = g.uniform(0, 2.4), g.uniform(0, .42)**1.0; r = g.uniform(.010, .026); m = np.hypot(c.x-x, (c.y-y)) < r; k = g.random(); c.c[m] = (.05*k+.02, .11*k+.03, .015) if g.random() < .55 else ((.52, .015, .02) if g.random() < .7 else (.55, .10, .20)); c.z[m] = g.uniform(0, .04)
    return c.done()
def clock():
    c = Cell(168, 168, 2., 2., (.60, .585, .55)); r = np.hypot(c.x-1, c.y-1); th = np.arctan2(c.x-1, 1-c.y); c.rect(0, 0, 2, 2, (.30, .22, .08), .05, .4, m=r < .97); c.rect(0, 0, 2, 2, (.72, .70, .64), .02, .5, 0, m=r < .88); t = np.abs((th/(2*np.pi)*12+.5) % 1-.5); c.rect(0, 0, 2, 2, (.02, .02, .02), .03, .5, m=(r > .66) & (r < .82) & (t*r < .16))
    for a, l, w in ((.9, .5, .045), (-1.05, .72, .03)): u = (c.x-1)*np.sin(a)-(c.y-1)*np.cos(a); v = (c.x-1)*np.cos(a)+(c.y-1)*np.sin(a); c.rect(0, 0, 2, 2, (.02, .02, .02), .04, .4, m=(u > -.1) & (u < l) & (np.abs(v) < w))
    return c.done()
def flat(w, h, c, r, metal=0, nz=.15):
    g = np.random.default_rng(w+h); n = cv2.GaussianBlur(g.standard_normal((h, w)).astype(np.float32), (0, 0), 5)*5+cv2.GaussianBlur(g.standard_normal((h, w)).astype(np.float32), (0, 0), 1)*1.0; return np.clip(np.array(c, np.float32)*(1+nz*n[..., None]), 0, 1), np.dstack([np.zeros((h, w, 2)), np.ones((h, w))]), np.full((h, w), r), np.ones((h, w))
def make():
    alb = np.zeros((A, A, 3), np.float32); nor = np.zeros_like(alb); nor[..., 2] = 1; orm = np.ones((A, A, 3), np.float32); orm[..., 2] = 0; g0 = np.random.default_rng(0)
    for name, h, per, src, crop, sat, tgt, ro, rot in BANDS:
        t = ph.tex(src); y = BY[name][0]; w = A//per if A % per == 0 else None; rd = lambda k, cs: (R.imread(t[k]).astype(np.float32)/255 if k in t else None); c = s2l(rd('Diffuse', 0)); n = rd('nor_gl', 0)*2-1; ao = rd('AO', 0); ro_ = rd('Rough', 0); H = c.shape[0]; q = int(H*crop); f = lambda a, W: np.concatenate([cv2.resize(a[:q].astype(np.float32), (W, h), interpolation=cv2.INTER_AREA)]*per, 1)
        W = A//per; k = lambda a: cv2.resize(f(a, W), (A, h), interpolation=cv2.INTER_LINEAR) if W*per != A else f(a, W)
        c, n = k(c), k(n); ao = k(ao)[..., 0] if ao is not None else np.ones((h, A)); rr = k(ro_)[..., 0] if ro_ is not None else np.full((h, A), ro); Y = c@LUM; lf = cv2.GaussianBlur(np.tile(Y, (1, 1)).astype(np.float32), (0, 0), 40); Y2 = Y*(Y.mean()/lf)**.6; ch = c/np.maximum(Y, 1e-4)[..., None]; m = ch.mean((0, 1)); T = np.array(tgt); ty = T@LUM; ch = np.clip((T/ty)*(1+(ch/m-1)*sat), 0, None); c = ch*(Y2/Y2.mean())[..., None]*ty
        if name in ('plaster', 'boards'): lm = (c@LUM)[..., None]; c = c*np.minimum(1, ty*1.06/np.maximum(lm, 1e-3)); c = c**.8*(ty**.2)      # calmer contrast on painted surfaces
        c *= 1+.09*cv2.resize(cv2.GaussianBlur(g0.standard_normal((8, 34)).astype(np.float32), (0, 0), .8), (A, h), interpolation=cv2.INTER_CUBIC)[..., None]*1.6; c *= (.62+.38*ao)[..., None]
        if name == 'tiles': c *= 1+.25*(cv2.resize(cv2.GaussianBlur(g0.random((7, 200)).astype(np.float32), (0, 0), .4), (A, h), interpolation=cv2.INTER_NEAREST)[..., None]-.5)
        g = np.s_[y:y+h]; alb[g] = c; nor[g] = n; orm[g] = np.dstack([ao, np.clip(rr*.4+ro*.6, .05, 1), np.zeros_like(ao)])
    for nme, d in dict(win_green=shutters((.030, .085, .045)), win_red=shutters((.16, .032, .022)), win_nor=win_nor(), win_hotel=win_hotel(), win_small=win_small(), win_french=win_french(), win_arch=win_arch(), door_alp=door_alp(), door_nor=door_nor(), door_barn=door_barn(), rail=rail(), flowers=flowers(), clock=clock(), dark=flat(136, 128, (.10, .062, .036), .85), copper=flat(136, 128, (.14, .235, .19), .7, 0, .25), gold=flat(64, 128, (.62, .42, .12), .28), white=flat(72, 128, (.68, .67, .64), .6, 0, .04)).items():
        x, y, w, h = CELLS[nme]; g = np.s_[CY+y:CY+y+h, x:x+w]; alb[g] = d[0]; nor[g] = d[1]; orm[g] = np.dstack([d[3], d[2], np.ones((h, w))*(1. if nme == 'gold' else 0)])
    nor /= np.linalg.norm(nor, axis=-1, keepdims=True); b8 = lambda a: np.clip(a*255+.5, 0, 255).astype(np.uint8)[..., ::-1]
    cv2.imwrite(TEX+'/buildings_albedo.jpg', b8(l2s(np.clip(alb, 0, 1))), [cv2.IMWRITE_JPEG_QUALITY, 93]); cv2.imwrite(TEX+'/buildings_normal.jpg', b8(nor*.5+.5), [cv2.IMWRITE_JPEG_QUALITY, 92, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444]); cv2.imwrite(TEX+'/buildings_orm.jpg', b8(orm), [cv2.IMWRITE_JPEG_QUALITY, 90, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444])
if __name__ == '__main__': make()
