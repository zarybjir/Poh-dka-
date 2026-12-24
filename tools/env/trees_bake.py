"""Impostor atlases + mid-LOD card trees.
  textures/tree_imp_{albedo,normal,snow_albedo}.png, tree_mid_{albedo,normal,snow_albedo}.png, trees.json, models/env/trees_mid.glb"""
import sys, os, json, math, struct; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2, rast as R, tree_gen as G
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE+'/../../game/textures'; MOD = HERE+'/../../game/models/env'; SC = G.SC; SS = 3
NAMES = list(G.SPECIES); AW = 4096; CW, CH, TW = 256, 512, 256; ELS = (10, 40, 80); LUM = np.array([.2126, .7152, .0722], np.float32)
smooth = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def hnoise(p, f):
    """cheap value noise on 3D points"""
    q = p*f; i = np.floor(q).astype(np.int64); u = q-i; u = u*u*(3-2*u); o = 0
    for k in range(8):
        d = np.array([k & 1, k >> 1 & 1, k >> 2]); j = i+d; h = (j[:, 0]*73856093 ^ j[:, 1]*19349663 ^ j[:, 2]*83492791) & 0xffffffff; h = ((h ^ (h >> 15))*2246822519 & 0xffffffff)/4294967295.; o = o+h*np.prod(np.where(d, u, 1-u), 1)
    return o.astype(np.float32)
def shade_attrs(s, F, maps, smaps, ctr, H, leafm, cam):
    """albedo with gentle AO, tree-space normal, sky visibility, snowy albedo"""
    pos, n = F['pos'], F['n']; ax = np.stack([ctr(z) for z in np.linspace(0, H, 40)]); cx = np.interp(pos[:, 2], ax[:, 2], ax[:, 0]); cy = np.interp(pos[:, 2], ax[:, 2], ax[:, 1])
    rad = np.stack([pos[:, 0]-cx, pos[:, 1]-cy, np.zeros(len(pos))], 1); rr = np.linalg.norm(rad, axis=1, keepdims=True); rad = rad/np.maximum(rr, .15); crown = R_ = rad*.9+np.array([0, 0, .42])+rad*0
    lf = np.isin(F['m'], leafm)[:, None]; dh = np.array([cam[0], cam[1], 0.]); dh /= np.linalg.norm(dh); rt = np.array([-dh[1], dh[0], 0.]); lat = np.clip((np.stack([pos[:, 0]-cx, pos[:, 1]-cy], 1)@rt[:2])/np.maximum(G_R(pos[:, 2], H), .3), -.96, .96); cyl = rt*lat[:, None]+dh*np.sqrt(1-lat**2)[:, None]+np.array([0, 0, .38]); top = min(1, abs(cam[2])**2); shp = G.nrm(cyl)*(1-top)+G.nrm(crown)*top; n2 = np.where(lf, G.nrm(shp*.66+n*.46), n)
    sv = s.skyvis_maps(maps, pos, G.nrm(crown+.4*n), .05, .45); ex = s.skyvis_maps(smaps, pos, n*0, .10, cosw=False)
    c = F['c']*(1+.30*(hnoise(pos, 1.1)-.5)+.16*(hnoise(pos, 4.)-.5))[:, None]*(np.array([1, 1, 1])+np.array([.18, .03, -.10])*(hnoise(pos+7, .8)-.5)[:, None])
    inner = np.clip(rr[:, 0]/np.maximum(.25, G_R(pos[:, 2], H)), 0, 1); c = np.where(lf, c*(.80+.28*inner[:, None]), c); c = c*(.52+.58*sv[:, None]**.8)
    nz = hnoise(pos, 2.3)*.6+hnoise(pos, 6.5)*.4; sn = smooth(ex*(.50+.55*np.clip(np.abs(n[:, 2])*lf[:, 0]+np.clip(n[:, 2], 0, 1)*(1-lf[:, 0]), 0, 1))+(nz-.5)*.75, .40, .68)*np.where(lf[:, 0], 1, .55)
    side = np.clip(.5+.5*rad[:, 1], 0, 1); sn = np.maximum(sn, .30*smooth(nz+.4*side-.2*(1-ex), .62, .95)); sc = c*.92*(1-sn[:, None])+np.array([.74, .765, .80])*(.62+.38*sv[:, None])*sn[:, None]
    return np.clip(c, 0, 1), n2, sv, sc, sn
_prof = {}
def G_R(z, H): return np.interp(z, _prof['z'], _prof['r'])
def set_profile(s, H):
    v = s.V.reshape(-1, 3); r = np.hypot(v[:, 0], v[:, 1]); zb = np.linspace(0, H, 24); _prof['z'] = zb; _prof['r'] = np.array([np.percentile(r[np.abs(v[:, 2]-z) < H/20], 95) if (np.abs(v[:, 2]-z) < H/20).any() else .3 for z in zb])
def frame(s, el, w, h, az):
    a = math.radians(az); e = math.radians(el); d = np.array([math.sin(a)*math.cos(e), -math.cos(a)*math.cos(e), math.sin(e)]); return d
def impostors():
    rows = len(NAMES); alb = np.zeros((4096, AW, 3), np.float32); al = np.zeros((4096, AW), np.float32); nor = np.zeros((4096, AW, 3), np.float32); ao = np.ones((4096, AW), np.float32); snw = np.zeros_like(alb); lay = []
    for vi, name in enumerate(NAMES):
        P, parts, mats = G.high(name); s = R.merge(parts, mats); H = float(s.V.reshape(-1, 3)[:, 2].max()); set_profile(s, H); keep = s.V.reshape(-1, 3); keep = keep[keep[:, 2] > 0]; rmax = float(np.percentile(np.hypot(keep[:, 0], keep[:, 1]), 99.95))
        bd = (np.array([-rmax, -rmax, 0.]), np.array([rmax, rmax, H])); maps = s.sky_maps(30, 640, bd); smaps = s.sky_maps(dirs=[(.0, 0, 1), (.32, .1, 1), (-.2, .28, 1), (-.15, -.3, 1), (.3, -.35, 1), (.02, .5, 1)], res=1280, bounds=bd); leafm = [0]; V = {'name': name, 'height_m': round(H, 2), 'crown_radius_m': round(rmax, 2), 'views': []}
        for ei, el in enumerate(ELS):
            e = math.radians(el); top, bot = [], []
            u = keep[:, 2]*math.cos(e); rr = np.hypot(keep[:, 0], keep[:, 1])*math.sin(e); hi = float((u+rr).max()); lo = float((u-rr).min()); cw, ch = (CW, CH) if ei < 2 else (TW, TW); pad = 6
            need_w = 2*rmax*cw/(cw-2*pad); need_h = (hi-lo)*ch/(ch-2*pad); mpp = max(need_w/cw, need_h/ch); w, h = mpp*cw, mpp*ch; mid = (hi+lo)/2
            for az in range(8):
                d = frame(s, el, w, h, az*45); r = np.cross(-d, (0, 0, 1)); r /= np.linalg.norm(r); up = np.cross(r, -d); v = (d*100+up*mid, r, up, -d); W_, H_ = cw*SS, ch*SS; z, t, b = s.gbuf(v, W_, H_, ow=w, seed=1+az); yx, F = s.resolve(t, b, viewdir=-d)
                ok = F['pos'][:, 2] > -.05; yx = (yx[0][ok], yx[1][ok]); F = {k: x[ok] for k, x in F.items()}; c, n, sv, sc, sn = shade_attrs(s, F, maps, smaps, P['ctr'], H, leafm, d)
                def im(x): o = np.zeros((H_, W_)+x.shape[1:], np.float32); o[yx] = x; return cv2.resize(o, (cw, ch), interpolation=cv2.INTER_AREA)
                a = im(np.ones(len(sv), np.float32)); q = np.maximum(a, 1e-3)[..., None]
                x0, y0 = ((az+8*ei)*CW, vi*CH) if ei < 2 else (((vi*8+az) % 16)*TW, rows*CH+((vi*8+az)//16)*TW); g = np.s_[y0:y0+ch, x0:x0+cw]
                alb[g] = im(c)/q; snw[g] = im(sc)/q; nor[g] = im(n)/q; ao[g] = im(sv)/q[..., 0]; al[g] = a
                if az == 0: V['views'].append(dict(elevation_deg=el, x0=x0, y0=y0, cell_w=cw, cell_h=ch, width_m=round(w, 3), height_m=round(h, 3), pivot_u=.5, pivot_v_from_bottom=round(.5-mid/h, 4)))
        lay.append(V); print(name, len(s.V), H, rmax, 'mean', (alb[vi*CH:(vi+1)*CH]*al[vi*CH:(vi+1)*CH, :, None]).sum((0, 1))/al[vi*CH:(vi+1)*CH].sum(), flush=True)
    np.savez(SC+'/imp.npz', alb=alb.astype(np.float16), al=al.astype(np.float16), nor=nor.astype(np.float16), ao=ao.astype(np.float16), snw=snw.astype(np.float16)); json.dump(lay, open(SC+'/imp.json', 'w')); finish_imp()
def sharpen_alpha(a, k=1.55, cut=.5):
    """coverage alpha pushed so that alpha test at .5 keeps the silhouette mass"""
    return np.clip(a*k, 0, 1)
def write(name, rgb, a, cells=None, lossless=False):
    from PIL import Image
    im = np.dstack([np.clip(rgb*255+.5, 0, 255).astype(np.uint8), np.clip(a*255+.5, 0, 255).astype(np.uint8)]); t_ = f'{SC}/tmp_{name}.png'; cv2.imwrite(t_, im[..., [2, 1, 0, 3]], [cv2.IMWRITE_PNG_COMPRESSION, 7]); import shutil; shutil.copy(t_, f'{OUT}/.{name}.part'); os.replace(f'{OUT}/.{name}.part', f'{OUT}/{name}.png'); print(name, im.shape, round(os.path.getsize(f'{OUT}/{name}.png')/1e6, 2), flush=True)
q_ = lambda x, n: np.round(x*n)/n
def cellbleed(img, a, cells):
    o = np.zeros_like(img)
    for x, y, w, h in cells: g = np.s_[y:y+h, x:x+w]; o[g] = G.bleed(img[g], a[g])
    return o
def finish_imp():
    z = {k: v.astype(np.float32) for k, v in np.load(SC+'/imp.npz').items()}; lay = json.load(open(SC+'/imp.json')); al = z['al']; H = 3072+768 if len(NAMES) == 6 else 4096
    cells = [(x*CW, y*CH, CW, CH) for y in range(len(NAMES)) for x in range(16)]+[(x*TW, len(NAMES)*CH+y*TW, TW, TW) for y in range(math.ceil(len(NAMES)/2)) for x in range(16)]
    A = np.where(al < .03, 0, sharpen_alpha(al)); far = cv2.dilate((al > 0).astype(np.uint8), np.ones((17, 17))) == 0
    alb = cellbleed(z['alb'], al, cells); snw = cellbleed(z['snw'], al, cells); nor = cellbleed(z['nor'], al, cells); nor /= np.maximum(np.linalg.norm(nor, axis=-1, keepdims=True), 1e-3); ao = cellbleed(z['ao'][..., None], al, cells)[..., 0]
    # far from any coverage: flat per-cell colour (compresses, keeps mips clean)
    for x, y, w, h in cells:
        g = np.s_[y:y+h, x:x+w]; m = far[g]
        for q in (alb, snw, nor): 
            if (~m).any(): q[g][m] = q[g][~m].mean(0)
        ao[g][m] = .5
    nor /= np.maximum(np.linalg.norm(nor, axis=-1, keepdims=True), 1e-3); ng = np.stack([nor[..., 0], nor[..., 2], -nor[..., 1]], -1)   # Blender z-up -> Godot y-up
    write('tree_imp_albedo', q_(np.clip(R.l2s(alb), 0, 1), 73)[:H], q_(A, 31)[:H]); write('tree_imp_snow_albedo', q_(np.clip(R.l2s(snw), 0, 1), 51)[:H], q_(A, 31)[:H]); write('tree_imp_normal', np.where(far[..., None], .5, q_((ng*.5+.5)-.5, 20)+.5)[:H], np.where(far, 1, q_(ao, 9))[:H])
    meta = json.load(open(OUT+'/trees.json')) if os.path.exists(OUT+'/trees.json') else {}
    meta['impostor'] = dict(files=dict(albedo='tree_imp_albedo.png', normal='tree_imp_normal.png', snow='tree_imp_snow_albedo.png'), atlas_size=[AW, H], azimuths=8, azimuth_step_deg=45, elevations_deg=list(ELS),
        convention='Godot axes, tree up +Y. View k: camera direction seen from the tree = (sin(k*45deg)*cos(el), sin(el), cos(k*45deg)*cos(el)); image right = (cos, 0, -sin). Consecutive azimuth cells go right by cell_w from x0 (top views wrap inside a 2048 px half row, never across). y0 counts from the top of the image. Billboard plane is perpendicular to the view direction, size width_m x height_m, tree origin (ground, trunk centre) at pivot.',
        albedo='sRGB, gentle AO baked, A = coverage (x1.55, use alpha test/scissor 0.5 or alpha-to-coverage)', normal='RGB = tree-space normal *0.5+0.5 in Godot axes, A = sky visibility 0..1', variants=lay); json.dump(meta, open(OUT+'/trees.json', 'w'), indent=1)
if __name__ == '__main__':
    if len(sys.argv) > 1: globals()[sys.argv[1]]()
    else: impostors()
