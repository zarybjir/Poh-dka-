"""Menu hangar: brick + steel hall 30 x 26 m, open door towards Blender +Y (Godot -Z). -> models/env/hangar.glb"""
import json, cv2, ph, ph_props as PP
from props import *
import kit_atlas as KA
TILE = {'hangar_floor': 5., 'hangar_brick': 2.6, 'hangar_roof': 3.}
SRC = {'hangar_floor': ('hangar_concrete_floor', 2048, (.17, .165, .155), .5), 'hangar_brick': ('factory_brick', 1024, (.17, .085, .055), .75), 'hangar_roof': ('worn_corrugated_iron', 1024, (.13, .145, .145), .5)}
def textures():
    for n, (a, s, tgt, sat) in SRC.items():
        t = ph.tex(a, ('Diffuse', 'nor_gl', 'Rough', 'AO')); rs = lambda im: cv2.resize(im, (s, s), interpolation=cv2.INTER_AREA); c = R.s2l(R.imread(t['Diffuse']).astype(np.float32)/255); y = c@KA.LUM; ch = c/np.maximum(y, 1e-4)[..., None]; T = np.array(tgt); ty = T@KA.LUM; c = np.clip(T/ty*(1+(ch/ch.mean((0, 1))-1)*sat), 0, None)*(y/y.mean())[..., None]*ty; b8 = lambda q: np.clip(q*255+.5, 0, 255).astype(np.uint8)[..., ::-1]
        cv2.imwrite(f'{TEX}/{n}_diff.jpg', b8(R.l2s(np.clip(rs(c.astype(np.float32)), 0, 1))), [cv2.IMWRITE_JPEG_QUALITY, 90]); cv2.imwrite(f'{TEX}/{n}_nor.jpg', rs(cv2.imread(t['nor_gl'])), [cv2.IMWRITE_JPEG_QUALITY, 90]); g = lambda k, d: cv2.resize(cv2.imread(t[k], 0), (s//2, s//2), interpolation=cv2.INTER_AREA) if k in t else np.full((s//2, s//2), d, np.uint8)
        cv2.imwrite(f'{TEX}/{n}_arm.jpg', np.dstack([np.zeros((s//2, s//2), np.uint8), g('Rough', 200), g('AO', 255)]), [cv2.IMWRITE_JPEG_QUALITY, 88])
def stains(W_=30., D=26., S=2048):
    """alpha decal: worn yellow lines, oil, tyre marks. x right = +X, up = +Y"""
    H = int(S*D/W_); px = S/W_; KA.G = np.random.default_rng(11); fn = KA.fn; c = np.zeros((H, S, 3), np.float32); a = np.zeros((H, S), np.float32); g = np.random.default_rng(5); X_ = lambda x: (x+W_/2)*px; Y_ = lambda y: (D/2-y)*px
    wear = np.clip(.78+.28*fn(H, S, 3)+.35*fn(H, S, 22), 0, 1)*(fn(H, S, 1.2) > -1.5)
    m = np.zeros((H, S), np.float32); P_ = lambda pts: np.array([(X_(x), Y_(y)) for x, y in pts], np.int32)
    cv2.polylines(m, [P_([(0, 13), (0, -8)])], False, 1., int(.14*px), cv2.LINE_AA)
    for s in (-1, 1): cv2.polylines(m, [P_([(s*11.5, 13), (s*11.5, -10.5), (0, -10.5)])], False, 1., int(.10*px), cv2.LINE_AA)
    cv2.polylines(m, [P_([(-1.2, -8), (1.2, -8)])], False, 1., int(.14*px), cv2.LINE_AA); a = m*wear*.8; c[:] = np.array([.42, .27, .025])
    t = KA.text(int(3.2*px), int(1.5*px), '07', .9); y0, x0 = int(Y_(-8.4)), int(X_(-1.6)); q = np.zeros_like(m); q[y0:y0+t.shape[0], x0:x0+t.shape[1]] = t; b = q*wear*.8; c = np.where(b[..., None] > a[..., None], np.array([.5, .49, .46]), c); a = np.maximum(a, b)
    dk = np.zeros_like(m)
    for _ in range(46):
        x, y = g.normal(0, 4.2), g.normal(-.5, 4.5); r = g.exponential(.20)+.05
        for _ in range(int(g.integers(3, 9))): cv2.circle(dk, (int(X_(x+g.normal(0, r))), int(Y_(y+g.normal(0, r)))), int(max(2, r*px*g.uniform(.3, .9))), float(g.uniform(.45, .95)), -1, cv2.LINE_AA)
    dk = cv2.GaussianBlur(dk, (0, 0), 2.5)*np.clip(.75+.25*fn(H, S, 6), 0, 1)
    for x, w in ((-1.55, .20), (1.55, .20), (0., .14)):
        for k in range(3): xs = np.linspace(13, g.uniform(-6, -2), 40); o = g.normal(0, .12); pts = [(x+o+.25*math.sin(yy*.22+k*2+x), yy) for yy in xs]; l = np.zeros_like(m); cv2.polylines(l, [P_(pts)], False, 1., int(w*px), cv2.LINE_AA); dk = np.maximum(dk, l*.26*np.clip(.6+.5*fn(H, S, 4, 30), 0, 1))
    dk = np.maximum(dk, .30*np.clip(fn(H, S, 60)*.5+fn(H, S, 14)*.35-.35, 0, 1)); k = dk[..., None]; c = c*(1-k)+np.array([.012, .011, .010])*k; a = 1-(1-a)*(1-dk)
    # premultiplied order: dark over paint; RGB bleed is safe because c is defined everywhere
    f = 1024 if False else S; im = np.dstack([np.clip(R.l2s(np.clip(c, 0, 1))*255, 0, 255), np.clip(a*255, 0, 255)]).astype(np.uint8); im = (im//4)*4; cv2.imwrite(TEX+'/hangar_stains.png', im[..., [2, 1, 0, 3]], [cv2.IMWRITE_PNG_COMPRESSION, 9]); print('stains', os.path.getsize(TEX+'/hangar_stains.png')/1e6)
class H(P):
    def surf(s, mat, o, ex, ey, w, h, step=1.0, tint=W, u0=0., v0=0., f=None):
        """subdivided wall/floor quad with tiling UV in its own material"""
        s.use(mat); t = TILE[mat]; o = np.asarray(o, float); nx, ny = max(1, round(w/step)), max(1, round(h/step)); n = np.cross(ex, ey); xs, ys = np.linspace(0, w, nx+1), np.linspace(0, h, ny+1)
        for i in range(nx):
            for j in range(ny): p = [(xs[i], ys[j]), (xs[i+1], ys[j]), (xs[i+1], ys[j+1]), (xs[i], ys[j+1])]; q = [o+ex*a+ey*b for a, b in p]; U = [np.array([(a+u0)/t, (b+v0)/t]) for a, b in p]; s.tri(q[0], q[1], q[2], U[0], U[1], U[2], tint, [n]*3); s.tri(q[0], q[2], q[3], U[0], U[2], U[3], tint, [n]*3)
        s.use()
def build():
    k = H(); hw, hd, he, rise = 15., 13., 7.6, 3.6; GN = (.16, .23, .20); CR = (.62, .60, .52); R_ = (hw*hw+rise*rise)/(2*rise); zc = he+rise-R_; amax = math.asin(hw/R_); topz = lambda x: zc+math.sqrt(R_*R_-x*x); blobs = []
    k.surf('hangar_floor', (-hw, -hd, 0), X, Y, 2*hw, 2*hd, .5); k.surf('hangar_floor', (-hw-12, hd, 0), X, Y, 2*hw+24, 34, 2., tint=(1.35, 1.35, 1.33))
    bays = [(-hd+1.1+i*(2*hd-2.2)/5, -hd+1.1+(i+1)*(2*hd-2.2)/5) for i in range(5)]; wz0, wz1 = 2.6, 6.4
    for sx in (-1, 1):                                       # side walls with tall steel windows
        ex = Y*(-sx)*-1. if False else (Y if sx > 0 else -Y)*-1.; o0 = lambda y: v3(sx*hw, y, 0); ex = -Y if sx > 0 else Y; ex = -ex if np.cross(ex, Z)[0]*sx > 0 else ex; st = lambda a, b: (a if ex[1] > 0 else b)
        k.surf('hangar_brick', o0(-hd if ex[1] > 0 else hd), ex, Z, 2*hd, wz0, .65); k.surf('hangar_brick', o0(-hd if ex[1] > 0 else hd)+Z*wz1, ex, Z, 2*hd, he-wz1+.25, .7, v0=wz1)
        edges = [-hd]+[q for b in bays for q in (b[0]+.45, b[1]-.45)]+[hd]
        for i in range(0, len(edges), 2): a, b = edges[i], edges[i+1]; k.surf('hangar_brick', o0(st(a, b))+Z*wz0, ex, Z, b-a, wz1-wz0, .7, u0=a, v0=wz0)
        for a, b in bays:
            a, b = a+.45, b-.45; nx_, nz = 5, 5; d = .32
            for yy, sg in ((a, 1), (b, -1)): k.surf('hangar_brick', v3(sx*hw, yy, wz0), X*sx if (np.cross(X*sx, Z)[1]*sg > 0) else X*sx, Z, d, wz1-wz0, .8) if np.cross(X*sx, Z)[1]*sg > 0 else k.surf('hangar_brick', v3(sx*(hw+d), yy, wz0), -X*sx, Z, d, wz1-wz0, .8)
            k.cbox((min(sx*(hw-.12), sx*(hw+d)), a-.06, wz0-.12), (max(sx*(hw-.12), sx*(hw+d)), b+.06, wz0), .02, 'concrete'); k.box((min(sx*(hw), sx*(hw+d)), a, wz1), (max(sx*(hw), sx*(hw+d)), b, wz1+.02), 'concrete', (.6, .6, .6), 'z')
            for i in range(nx_+1): y = a+(b-a)*i/nx_; k.box((sx*(hw+.16)-.025, y-(.045 if i in (0, nx_) else .02), wz0), (sx*(hw+.16)+.025, y+(.045 if i in (0, nx_) else .02), wz1), 'steel', GN, 'xXyY')
            for i in range(nz+1): z = wz0+(wz1-wz0)*i/nz; k.box((sx*(hw+.16)-.025, a, z-.02), (sx*(hw+.16)+.025, b, z+.02), 'steel', GN, 'xXzZ')
            k.use('hangar_glass'); g0 = np.random.default_rng(int(a*10+500)); 
            for i in range(nx_):
                for j in range(nz):
                    if g0.random() < .05: continue
                    y0_, y1_ = a+(b-a)*i/nx_, a+(b-a)*(i+1)/nx_; z0_, z1_ = wz0+(wz1-wz0)*j/nz, wz0+(wz1-wz0)*(j+1)/nz; k.rect(v3(sx*(hw+.16), y0_ if ex[1] > 0 else y1_, z0_), ex, Z, y1_-y0_, z1_-z0_, 'panel')
            k.use()
        for y in [-hd+.35]+[b[0] for b in bays[1:]]+[hd-.35]: k.cbox((min(sx*hw, sx*(hw-.38)), y-.36, 0), (max(sx*hw, sx*(hw-.38)), y+.36, he), .0, 'concrete', (.9, .85, .78)); k.cbox((min(sx*(hw-.38), sx*(hw-.42)), y-.37, 0), (max(sx*(hw-.38), sx*(hw-.42)), y+.37, 1.2), .0, 'hazard', T1_) if y > 9 else None
    # back wall (camera side) and door wall
    xs = np.linspace(-hw, hw, 31)
    for i in range(30):
        x0, x1 = xs[i], xs[i+1]; zt = (topz(max(min(x0, hw-.01), -hw+.01)), topz(max(min(x1, hw-.01), -hw+.01)))
        def col(y, ex, z0, a, b, za, zb, mat='hangar_brick', tint=W):
            n = max(1, int((min(za, zb)-z0)/.8)); k.use(mat); t = TILE[mat]
            for j in range(n):
                f = lambda fx, fz: (a+(b-a)*fx, z0+((za+(zb-za)*fx)-z0)*fz); p = [f(0, j/n), f(1, j/n), f(1, (j+1)/n), f(0, (j+1)/n)]; q = [v3(x, y, z) for x, z in p]; U = [np.array([x*ex/t, z/t]) for x, z in p]; nn = v3(0, 1 if ex < 0 else -1, 0); od = (0, 1, 2), (0, 2, 3)
                for tr in od: s_ = tr if np.cross(q[tr[1]]-q[tr[0]], q[tr[2]]-q[tr[0]])@nn > 0 else (tr[0], tr[2], tr[1]); k.tri(*(q[m] for m in s_), *(U[m] for m in s_), tint, [nn]*3)
            k.use()
        col(-hd, -1, 0, x0, x1, *zt)
        if abs((x0+x1)/2) > 11.5: col(hd, 1, 0, x0, x1, *zt)
        else: col(hd, 1, 6.7, x0, x1, *zt, 'hangar_roof', (.9, .95, .95))
    # door: header beam, stacked leaves outside, guide rail in the floor
    k.cbox((-11.9, hd-.25, 6.45), (11.9, hd+.25, 6.95), .03, 'steel', GN); k.box((-14.9, hd-.02, -.0), (14.9, hd+.0, .012), 'steel', MID, 'Z'); k.cbox((-13.6, hd-.06, 6.95), (13.6, hd+.7, 7.1), .02, 'steel', DARK)
    for y in (.12, .3, .48): k.box((-14.8, hd+y-.03, .0), (14.8, hd+y+.03, .02), 'chrome', (.6, .6, .6), 'Zy')
    for sx in (-1, 1):
        for i in range(3): x = sx*(12.6-i*.45); y = hd+.12+i*.18; k.cbox((x-1.9, y-.06, .05), (x+1.9, y+.06, 6.7), .015, 'corrug', (.42, .55, .52)); [k.box((x-1.9, y-.10, z), (x+1.9, y-.06, z+.14), 'steel', GN, 'yzZxX') for z in (.1, 2.2, 4.4, 6.5)]
        k.cbox((sx*11.5-.28, hd-.3, 0), (sx*11.5+.28, hd+.08, 6.6), .02, 'hazard', T1_, 'xXyY') if False else k.cbox((sx*11.55-.2, hd-.22, 0), (sx*11.55+.2, hd+.05, 6.5), .02, 'steel', GN)
    # barrel roof with two rows of roof lights
    t = np.linspace(-amax, amax, 25); ys = np.linspace(-hd, hd, 14); k.use('hangar_roof')
    for i in range(24):
        for j in range(13):
            sky = i in (6, 17) and 1 <= j <= 11 and j % 2 == 1; k.use('hangar_glass' if sky else 'hangar_roof'); p = lambda a, y: v3(math.sin(a)*R_, y, zc+math.cos(a)*R_); n = lambda a: v3(-math.sin(a), 0, -math.cos(a)); q = [p(t[i], ys[j]), p(t[i], ys[j+1]), p(t[i+1], ys[j+1]), p(t[i+1], ys[j])]; T = TILE['hangar_roof']; U = [np.array([yy/T, a*R_/T]) for a, yy in ((t[i], ys[j]), (t[i], ys[j+1]), (t[i+1], ys[j+1]), (t[i+1], ys[j]))]; N = [n(t[i])]*2+[n(t[i+1])]*2
            for tr in ((0, 1, 2), (0, 2, 3)): s_ = tr if np.cross(q[tr[1]]-q[tr[0]], q[tr[2]]-q[tr[0]])@N[0] > 0 else (tr[0], tr[2], tr[1]); k.tri(*(q[m] for m in s_), *(U[m] for m in s_), W, [N[m] for m in s_])
    k.use()
    tr_y = [-hd+.35]+[b[0] for b in bays[1:]]+[hd-.35]
    for y in tr_y:                                           # bowstring trusses
        n = 12; X0 = np.linspace(-hw+.2, hw-.2, n+1); up = [v3(x, y, topz(min(max(x, -hw+.05), hw-.05))-.16) for x in X0]; lo = [v3(x, y, he-.15) for x in X0]
        for a, b in zip(up[:-1], up[1:]): k.beam(a, b, .16, .20, 'steel', GN, ends=False)
        k.beam(lo[0], lo[-1], .16, .18, 'steel', GN)
        for i in range(1, n): k.beam(lo[i], up[i], .07, .08, 'steel', GN, ends=False)
        for i in range(n): a, b = (lo[i], up[i+1]) if i < n/2 else (lo[i+1], up[i]); k.beam(a, b, .06, .07, 'steel', GN, ends=False)
    for a in t[2:-2:3]: k.beam(v3(math.sin(a)*(R_-.1), -hd, zc+math.cos(a)*(R_-.1)), v3(math.sin(a)*(R_-.1), hd, zc+math.cos(a)*(R_-.1)), .08, .12, 'steel', GN, ends=False)
    # services: cable tray, pipes, radiator pipes, fuse box, clock-like mark board, flag banner
    for sx in (-1, 1): k.tube([v3(sx*(hw-.5), -hd+.2, 7.), v3(sx*(hw-.5), hd-.3, 7.)], .06, 8, 'steel', (.75, .75, .72)); k.tube([v3(sx*(hw-.62), -hd+.2, 6.8), v3(sx*(hw-.62), hd-.3, 6.8)], .035, 6, 'steel', (.8, .4, .2))
    k.tube([v3(-13.2, -hd+.12, 0), v3(-13.2, -hd+.12, 5.6), v3(-13.2, -hd+.5, 6.4), v3(-13.2, -hd+2, 7.)], .055, 8, 'steel', (.7, .7, .7))
    M_ = np.array([-X, Y, Z]); k.cbox((-10.9, -hd, 1.2), (-10.1, -hd+.24, 2.3), .03, 'panel', (.45, .48, .47)); k.cell((-10.2, -hd+.245, 1.85), -X, Z, .56, .28, 'num')
    k.cbox((-4.2, -hd, 3.6), (4.2, -hd+.08, 5.75), .03, 'panel', W); k.cell((4.1, -hd+.085, 3.65), -X, Z, 8.2, 2.05, 'mark1')
    for x, c in ((-9.2, 'mark2'), (9.2, 'mark3')): k.cbox((x-1.6, -hd, 4.1), (x+1.6, -hd+.05, 4.95), .02, 'panel', W); k.cell((x+1.55, -hd+.055, 4.13), -X, Z, 3.1, .78, c)
    k.cell((13.2, -hd+.03, 0), -X, Z, 1.1, 2.2, 'door_steel')
    # work benches
    def bench(x0, y0, x1, y1):
        k.cbox((x0, y0, .86), (x1, y1, .93), .01, 'deck', (.95, .9, .85)); [k.box((x-.03, y-.03, 0), (x+.03, y+.03, .86), 'steel', GN, 'xXyY') for x in (x0+.06, x1-.06) for y in (y0+.06, y1-.06)]; k.box((x0+.05, y0+.05, .22), (x1-.05, y1-.05, .25), 'steel', GN); blobs.append(((x0+x1)/2, (y0+y1)/2, (x1-x0)/2, (y1-y0)/2))
    bench(-14.4, -8.2, -13.6, -4.4); bench(6.2, -12.75, 9.6, -11.95)
    k.cbox((-14.92, -8.0, 1.25), (-14.86, -4.6, 2.35), .01, 'deck', (.8, .75, .7)); g = np.random.default_rng(8)       # tool board
    for i in range(22): y = -7.8+g.uniform(0, 3.0); z = 1.35+g.uniform(0, .75); l = g.uniform(.10, .24); k.box((-14.86, y, z), (-14.835, y+.028, z+l), ['chrome', 'black', 'red', 'chrome'][i % 4], (.7, .7, .7), 'XyYzZ')
    return k, blobs
T1_ = (1, 1, 1)
# asset, x, y, z, yaw deg, scale
PLACE = [('tool_cart', -5.9, -6.3, 0, 25, 1), ('metal_tool_chest', -13.9, -3.6, 0, 90, 1.25), ('metal_tool_chest', 7.4, -12.35, .93, 180, .75), ('metal_toolbox', -14.0, -5.0, .93, 75, 1), ('metal_toolbox', -4.8, -6.7, 0, 30, 1), ('Barrel_01', 13.9, -9.2, 0, 10, 1), ('Barrel_01', 13.2, -9.7, 0, 80, 1), ('Barrel_01', 14.1, -10.0, 0, 200, 1), ('barrel_03', 13.5, -10.6, 0, 0, 1), ('barrel_03', -13.8, 6.2, 0, 40, 1), ('barrel_03', -14.2, 6.95, 0, 120, 1),
         ('old_military_crate', 13.7, -5.2, 0, 94, 1), ('old_military_crate', 13.75, -5.15, .30, 86, 1), ('old_military_crate', 13.6, -3.4, 0, 80, 1), ('wooden_crate_02', 13.7, -3.3, .30, 5, 1), ('wooden_crate_02', 12.3, -5.6, 0, 25, 1), ('wooden_crate_02', -13.9, 4.2, 0, 4, 1), ('wooden_crate_02', -13.85, 4.25, .46, 12, 1), ('cardboard_box_01', 8.9, -12.4, .93, 15, 1), ('cardboard_box_01', -13.8, 2.9, 0, 40, 1.2),
         ('steel_frame_shelves_01', -9.0, -12.65, 0, 180, .125), ('steel_frame_shelves_01', -7.55, -12.65, 0, 180, .125), ('cardboard_box_01', -9.2, -12.65, 1.02, 5, .9), ('metal_jerrycan', -7.4, -12.6, .28, 95, 1), ('metal_jerrycan', -7.75, -12.6, .28, 85, 1),
         ('hand_truck', 11.6, -10.9, 0, 215, 1), ('wooden_ladder', 9.3, -5.8, 0, 60, 1.35), ('metal_jerrycan', 12.6, -7.9, 0, 30, 1), ('metal_jerrycan', 12.95, -7.7, 0, 100, 1), ('drill_press_01', -14.0, -7.6, .93, 90, 1), ('old_tyre', -13.6, .6, .30, 0, 1.15), ('old_tyre', 11.9, 9.6, 0, 0, 1.2), ('korean_fire_extinguisher_01', 14.35, 3.3, 0, -90, 1), ('korean_fire_extinguisher_01', -14.35, 1.6, 0, 90, 1), ('portable_welding_cart', -13.4, -1.4, 0, 110, 1)]
LAMPS = [(-7.5, -7.2), (7.5, -7.2), (-7.5, 2.4), (7.5, 2.4), (0, -2.4), (0, 8.)]
def main():
    if not os.path.exists(TEX+'/hangar_floor_diff.jpg') or 'tex' in sys.argv: textures()
    if not os.path.exists(TEX+'/hangar_stains.png') or 'tex' in sys.argv: stains()
    k, blobs = build(); V, U, N, C = k.arrays(); M = np.array(k.m); A = {}
    for a in sorted({p[0] for p in PLACE}|{'hanging_industrial_lamp'}): A[a] = PP.load(a)
    inst = []
    for i, (a, x, y, z, yaw, s) in enumerate(PLACE):
        v = A[a][0]; c, sn = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); Rz = np.array([[c, -sn, 0], [sn, c, 0], [0, 0, 1]]); w = (v.reshape(-1, 3)*s)@Rz.T
        if a == 'old_tyre' and z == 0: tl = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]]); w = ((v.reshape(-1, 3)-np.array([0, 0, .30]))*s)@tl.T@Rz.T+np.array([0, 0, .10]); inst.append((a, Rz@tl, (x, y, .10), s, True))
        else:
            if a == 'old_tyre': z = 0
            inst.append((a, Rz, (x, y, z), s, False))
        if z < .3: e = w[w[:, 2] < .5]; blobs.append((x+(e[:, 0].min()+e[:, 0].max())/2, y+(e[:, 1].min()+e[:, 1].max())/2, np.ptp(e[:, 0])/2, np.ptp(e[:, 1])/2))
    # analytic ambient occlusion: corners, contact blobs, under-roof
    p = V.reshape(-1, 3); n = N.reshape(-1, 3); ins = np.abs(p[:, 1]) < 13.01; f = np.ones(len(p)); ao = lambda d, r, w: 1-w*np.exp(-np.maximum(d, 0)/r)
    f *= np.where(ins & (np.abs(n[:, 0]) < .6), ao(15-np.abs(p[:, 0]), .8, .45), 1); f *= np.where(ins & (np.abs(n[:, 2]) < .6), ao(p[:, 2], .7, .5), 1); f *= np.where(ins & (n[:, 1] > -.6), ao(p[:, 1]+13, .8, .45)*0+1, 1); f *= np.where(ins & (np.abs(n[:, 1]) < .6), ao(p[:, 1]+13, .8, .45), 1); f *= np.where(p[:, 2] > 8.2, .72, 1); fl = (p[:, 2] < .05) & (n[:, 2] > .9)
    for bx, by, rx, ry in blobs: d = np.hypot(np.maximum(np.abs(p[fl, 0]-bx)-rx, 0), np.maximum(np.abs(p[fl, 1]-by)-ry, 0)); f[fl] *= 1-.62*np.exp(-(d/.30)**2)
    g_ = np.random.default_rng(3); wet = R.hnoise(p) if hasattr(R, 'hnoise') else 1.; C = C.copy(); C[..., :3] *= f.reshape(-1, 3)[..., None]; C = np.clip(C, 0, 1)
    g = glb.GLB(); mats = {'kit': g.material('kit-vcol', albedo=TEX+'/kit_albedo.jpg', normal=TEX+'/kit_normal.jpg', orm=TEX+'/kit_orm.jpg', metal=1.)}
    for m in SRC: mats[m] = g.material(m+'-vcol', double=m != 'hangar_floor', albedo=f'{TEX}/{m}_diff.jpg', normal=f'{TEX}/{m}_nor.jpg', orm=f'{TEX}/{m}_arm.jpg', metal=0.)
    mats['hangar_glass'] = g.material('hangar_glass', color=(.55, .62, .60, .28), rough=.25, alpha='BLEND', double=True); mats['hangar_stains'] = g.material('hangar_stains', albedo=TEX+'/hangar_stains.png', rough=.42, alpha='BLEND'); mats['lamp_bulb'] = g.material('lamp_bulb', color=(1, .9, .75), rough=.4, emit=(1., .80, .55), emit_k=12.)
    g.mesh('hangar', [(V[M == i], U[M == i], N[M == i], mats[mn], C[M == i]) for i, mn in enumerate(k.mn) if (M == i).any()]); q = v3(-15, -13, .004); sq = np.array([[q, q+X*30, q+X*30+Y*26], [q, q+X*30+Y*26, q+Y*26]]); g.mesh('floor_stains', [(sq, np.array([[(0, 0), (1, 0), (1, 1)], [(0, 0), (1, 1), (0, 1)]], float), np.tile(Z, (2, 3, 1)), mats['hangar_stains'])]); tot = len(V)
    mi = {}
    for a, (v, u, n_, m, info) in A.items(): mi[a] = g.mesh(a, [(v[m == i], u[m == i], n_[m == i], PP.gmat(g, x)) for i, x in enumerate(info) if x['alpha'] != 'BLEND' and (m == i).any() and not x['name'].endswith('_glass')], node=False)
    B2G = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)
    def quat(Rm):
        m = B2G@Rm@B2G.T; w = math.sqrt(max(0, 1+m[0, 0]+m[1, 1]+m[2, 2]))/2
        if w > 1e-3: return ((m[2, 1]-m[1, 2])/(4*w), (m[0, 2]-m[2, 0])/(4*w), (m[1, 0]-m[0, 1])/(4*w), w)
        ax = np.sqrt(np.maximum(0, (np.diag(m)+1)/2)); i = int(np.argmax(ax)); return tuple((m[i]+np.eye(3)[i])/(2*ax[i]))+(0.,) if False else tuple(np.array([m[0, i]+(i == 0), m[1, i]+(i == 1), m[2, i]+(i == 2)])/(2*ax[i]))+(0.,)
    prev = []
    for i, (a, Rm, pos, s, ty) in enumerate(inst):
        v, u, n_, m, info = A[a]; off = Rm@np.array([0, 0, -.30*s]) if ty else np.zeros(3); g.node(f'{a}_{i:02d}', mi[a], pos=np.array(pos)+off, rot=quat(Rm), scale=(s,)*3); tot += len(v); prev.append((a, (v.reshape(-1, 3)*s@Rm.T+np.array(pos)+off).reshape(-1, 3, 3), (n_.reshape(-1, 3)@Rm.T).reshape(-1, 3, 3)))
    lv = A['hanging_industrial_lamp'][0]; lh = float(lv[..., 2].max()); LS = 1.7; topl = 7.35
    for i, (x, y) in enumerate(LAMPS):
        z = topl-lh*LS; g.node(f'lamp_mesh_{i+1}', mi['hanging_industrial_lamp'], pos=(x, y, z), scale=(LS,)*3); tot += len(lv); prev.append(('hanging_industrial_lamp', lv*LS+np.array([x, y, z], np.float32), A['hanging_industrial_lamp'][2])); b = P(); b.disc(v3(x, y, z+.13), -Z, .30, 16, 'white'); b.sphere((x, y, z+.16), .13, 4, 8, 'white'); bv, bu, bn, _ = b.arrays(); g.mesh(f'lamp_bulb_{i+1}', [(bv, bu, bn, mats['lamp_bulb'])]); tot += len(bv); g.node(f'Lamp{i+1}', pos=(x, y, z-.05))
    g.node('PlaneSpot', pos=(0, 0, 0)); g.node('CamA', pos=(7.6, -10.6, 1.7)); g.node('CamATarget', pos=(-.4, .4, 1.5)); g.node('CamB', pos=(-9.6, -6.2, 2.6)); g.node('CamBTarget', pos=(0, 0, 1.4)); g.node('DoorCentre', pos=(0, 13, 3.3))
    for i in g.j['images']: i.pop('bufferView'); mt = i.pop('mimeType'); i['uri'] = 'tex/'+i['name']+('.png' if mt.endswith('png') else '.jpg')
    used = sorted({a['bufferView'] for a in g.j['accessors']}); nb = bytearray(); mp = {}
    for u_ in used: v = g.j['bufferViews'][u_]; mp[u_] = len(mp); nb += b'\0'*(-len(nb) % 4); o = len(nb); nb += g.b[v['byteOffset']:v['byteOffset']+v['byteLength']]; v['byteOffset'] = o
    g.j['bufferViews'] = [g.j['bufferViews'][u_] for u_ in used]; g.b = nb
    for a in g.j['accessors']: a['bufferView'] = mp[a['bufferView']]
    g.save(MOD+'/hangar.glb'); print('tris', tot); fj = MOD+'/props.json'; J = json.load(open(fj)); J['hangar'] = dict(file='hangar.glb', tris=tot, note='Interior 30 x 26 m, door 23 m wide x 6.5 m high towards Godot -Z. Empties: PlaneSpot (floor centre), CamA/CamATarget, CamB/CamBTarget (positions, use look_at), Lamp1..6 (under each lamp shade), DoorCentre. Apron extends 34 m outside; use hangar_env HDRI as sky.'); json.dump(J, open(fj, 'w'), indent=1); return k, V, U, N, M, C, A, prev
def view(res):
    k, V, U, N, M, C, A, prev = res; mt = []; key = {}; Vs, Us, Ns, Ms, Cs = [], [], [], [], []
    def add(n, m): key[n] = len(mt); mt.append(m)
    a = R.imread(TEX+'/kit_albedo.jpg'); add('kit', R.mat(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), nor=TEX+'/kit_normal.jpg', rough=.5))
    for m in SRC: add(m, R.mat(TEX+f'/{m}_diff.jpg', nor=TEX+f'/{m}_nor.jpg', rough=.6))
    for i, mn in enumerate(k.mn):
        if mn == 'hangar_glass': continue
        q = M == i; Vs.append(V[q]); Us.append(U[q]); Ns.append(N[q]); Ms.append(np.full(q.sum(), key[mn])); Cs.append(C[q][..., :3])
    for a_, (v, u, n, m, info) in A.items():
        for x in info:
            if x['diff'] and x['alpha'] != 'BLEND': add(x['name'], R.mat(f"{TEX}/{x['name']}_diff.jpg", nor=f"{TEX}/{x['name']}_nor.jpg" if os.path.exists(f"{TEX}/{x['name']}_nor.jpg") else None, rough=.5))
            else: add(x['name'], R.mat(color=(.8, .75, .6), emit=2.))
    for a_, v, n in prev: Vs.append(v); Us.append(A[a_][1]); Ns.append(n); Ms.append(np.array([key[x['name']] for x in A[a_][4]])[A[a_][3]]); Cs.append(np.ones((len(v), 3, 3)))
    s = R.Scene(np.concatenate(Vs), np.concatenate(Us), np.concatenate(Ns), np.concatenate(Ms), mt); s.C = np.concatenate(Cs).astype(np.float32); ims = []; bd = (np.array([-28, -14, -.1]), np.array([28., 48., 12.])); w = [L_ for L_ in LAMPS]
    old = s.skyvis; s.skyvis = lambda pos, n, nd=32, res=512, bias=.02, bounds=None, **q: np.clip(old(pos, n, 40, 900, bias, bounds=bounds)*1.0+.10+sum(.9*np.clip((n*((np.array([x, y, 5.])-pos)/np.linalg.norm(np.array([x, y, 5.])-pos, axis=1, keepdims=True))).sum(1), 0, 1)*4/(4+((np.array([x, y, 5.])-pos)**2).sum(1)*.35) for x, y in w), 0, 1.4)
    for p, t, f in (((7.6, -10.6, 1.7), (-.4, .4, 1.5), 72), ((-9.6, -6.2, 2.6), (3, 1.5, 1.7), 75), ((0, 24, 3), (0, 0, 3), 62), ((10, 9, 3), (-6, -12, 2.4), 72)): ims.append(s.render(R.view(np.array(p, float), t), 1000, 640, fov=f, ss=2, sun=(.55, .45, .62), exposure=1.9, bounds=bd, bias=.03, sres=4096))
    R.save(SC+'/prop_hangar.jpg', np.concatenate([np.concatenate(ims[:2], 1), np.concatenate(ims[2:], 1)], 0))
if __name__ == '__main__':
    res = main(); os.environ.get('NOPREV') or view(res)
