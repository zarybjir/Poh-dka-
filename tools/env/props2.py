"""Second half of the props: airfield, cable car, radar, bunker, boats, sheep"""
import math, numpy as np
from props import *
T1 = (1, 1, 1)
def arc_roof(k, L, Wd, he, rise, band='corrug', tint=W, n=12, th=.12, y0=0., ox=.35):
    """barrel roof along X"""
    R_ = (Wd*Wd/4+rise*rise)/(2*rise); a = math.asin(min(1, Wd/2/R_)); t = np.linspace(-a*1.04, a*1.04, n+1); c = v3(0, y0, he+rise-R_)
    for r, ref, tt in ((R_+th, c, tint), (R_, None, tuple(q*.6 for q in tint))):
        for x0 in np.arange(-L/2-ox, L/2+ox-.01, (L+2*ox)/4):    # columns so that the corrugation (U axis) runs over the arch
            x1 = x0+(L+2*ox)/4; Pt = np.array([[v3(x, math.sin(q)*r, math.cos(q)*r)+c for x in (x0, x1)] for q in t]); s_ = (t-t[0])*R_
            k.g(Pt, np.array([x0, x1]), s_ % 1.4 if False else s_, band, tt, ref=np.array([[v3(x, 0, 0)+c for x in (x0, x1)]]*len(t)) if ref is not None else Pt*0+Pt+np.array([[[0, math.sin(q), math.cos(q)]]*2 for q in t]))
    for x, sx in ((-L/2-ox, -1), (L/2+ox, 1)): k.g(np.array([[v3(x, math.sin(q)*r, math.cos(q)*r)+c for q in t] for r in (R_, R_+th)]), t*R_, [0, .1], 'panel', DARK, ref=(0, 0, he))
    return lambda y: c[2]+math.sqrt(max(R_*R_-(y-y0)**2, 0)), t, R_, c
def hangar_small():
    k = P(); L, Wd, he, rise = 26., 22., 5.2, 3.6; top, t, R_, c = arc_roof(k, L, Wd, he, rise, tint=(.80, .86, .92))
    pan = (.46, .55, .60)
    for sy in (-1, 1): o = v3(-L/2 if sy < 0 else L/2, sy*Wd/2, 0); ex = X*(-sy); k.rect(o+Z*.9, ex, Z, L, he-.7, 'corrug', pan); k.rect(o-Z*2, ex, Z, L, 2.9, 'concrete')
    ys = np.linspace(-Wd/2, Wd/2, 13)
    k.pf((-L/2, Wd/2, 0), -Y, Z, [(0, .9), (Wd, .9)]+[(Wd/2-y, top(y)) for y in ys], 'corrug', pan); k.rect((-L/2, Wd/2, -2), -Y, Z, Wd, 2.9, 'concrete')
    dw, dh = 16., 6.; k.pf((L/2, -Wd/2, 0), Y, Z, [(0, 0), ((Wd-dw)/2, 0), ((Wd-dw)/2, dh), (0, dh)][:4] if False else [(0, 0), ((Wd-dw)/2, 0), ((Wd-dw)/2, 5.2), (0, 5.2)], 'corrug', pan); k.pf((L/2, dw/2, 0), Y, Z, [(0, 0), ((Wd-dw)/2, 0), ((Wd-dw)/2, 5.2), (0, 5.2)], 'corrug', pan)
    k.pf((L/2, -Wd/2, 0), Y, Z, [(0, 5.2), ((Wd-dw)/2, 5.2), ((Wd-dw)/2, dh), (Wd-(Wd-dw)/2, dh), (Wd-(Wd-dw)/2, 5.2), (Wd, 5.2)]+[(y+Wd/2, top(y)) for y in ys[::-1][1:-1]], 'corrug', pan) if False else [k.pf((L/2, 0, 0), Y, Z, [(ys[i], max(dh if abs((ys[i]+ys[i+1])/2) < dw/2 else 5.2, 0)), (ys[i+1], max(dh if abs((ys[i]+ys[i+1])/2) < dw/2 else 5.2, 0)), (ys[i+1], top(ys[i+1])), (ys[i], top(ys[i]))], 'corrug', pan) for i in range(12)]
    # sliding doors (one half open), dark interior shell
    for i, (y, x) in enumerate(((-dw/2-2.6, .55), (-dw/2+1.2, .34), (dw/2-4.6, .55), (dw/2-.2-.6, .34))): k.cbox((L/2+x-.09, y, .05), (L/2+x+.09, y+3.95, dh+.1), .02, 'corrug', (.80, .84, .86)); k.cell((L/2+x+.10, y+1.3, 3.2), Y, Z, 1.4, .6, 'tower_win')
    k.box((L/2+.05, -Wd/2+.3, dh+.1), (L/2+.75, Wd/2-.3, dh+.32), 'steel', MID); k.rect((L/2+2.5, -Wd/2, .02), Y, -X, Wd, L+2.5, 'concrete', (.8, .8, .8))
    for sy in (-1, 1): k.rect((-L/2+.1 if sy > 0 else L/2-.1, sy*(Wd/2-.1), 0), X*sy, Z, L-.2, he, 'corrug', (.35, .4, .42))
    k.rect((-L/2+.1, -Wd/2, 0), Y, Z, Wd, he+1, 'corrug', (.35, .4, .42))
    for i in range(6):
        x = -L/2+1+i*(L-2)/5; q = np.linspace(t[1], t[-2], 9); a = [c+v3(x, math.sin(b)*(R_-.12), math.cos(b)*(R_-.12)) for b in q]
        for u, v in zip(a[:-1], a[1:]): k.beam(u, v, .16, .22, 'steel', MID, ends=False)
        for sy in (-1, 1): k.box((x-.12, sy*(Wd/2-.3)-.12, 0), (x+.12, sy*(Wd/2-.3)+.12, he), 'steel', MID, 'xXyY'); k.box((x-.15, sy*(Wd/2+.18)-.15, -1), (x+.15, sy*(Wd/2+.18)+.15, he-.1), 'steel', MID, 'xXyYZ')
    for sy in (-1, 1): o = facade_(L, Wd, sy); [k.cell(o[0]+o[1]*u-Y*0+v3(0, sy*.06, 3.), o[1], Z, 2.6, 1.3, 'tower_win') for u in (2.2, 7.0, 11.7, 16.4, 21.)]
    k.cell((-L/2-.05, 3.2, 0), -Y, Z, 1.1, 2.2, 'door_steel'); k.cell((L/2+.13, -4.2, 7.05), Y, Z, 8.4, 2.1*.62, 'mark1', vv=(.0, 1.)); k.use('lamp_warm')
    for y in (-7.6, 7.6): k.sphere((L/2+.55, y, 6.5), .16, 3, 8, z0=-1)
    k.use(); return {'hangar_small': (k, None)}, dict(note='open door faces +X (Godot +X)'), [((34, -24, 9), (4, 0, 3), 50), ((-30, 22, 13), (0, 0, 3), 50)]
def facade_(L, Wd, sy): return (v3(-L/2 if sy < 0 else L/2, sy*Wd/2, 0), X*(-sy))
def control_tower():
    k = P(); a = 2.6; H = 13.; k.cbox((-a, -a, -3), (a, a, H), .12, 'concrete', (1.15, 1.13, 1.08), 'xXyYZ'); k.cbox((-7.5, -4.2, -3), (-a+.05, 4.2, 4.), .06, 'concrete', (1.3, 1.28, 1.22), 'xXyYZ'); k.cbox((-7.7, -4.4, 4.), (-a, 4.4, 4.25), .05, 'panel', MID)
    for y in (-3, 0, 3): k.cell((-7.56, y+1.0, 1.1), -Y, Z, 2., 1.5, 'tower_win')
    for x in (-6.9, -4.9): k.cell((x, -4.26, 1.1), X, Z, 1.8, 1.45, 'tower_win'); k.cell((x+1.8, 4.26, 1.1), -X, Z, 1.8, 1.45, 'tower_win')
    k.cell((a+.06, -.55, 0), Y, Z, 1.1, 2.2, 'door_steel')
    for z in (4.6, 8.2): k.cell((-.6, -a-.06, z), X, Z, 1.2, 1.6, 'tower_win'); k.cell((.6, a+.06, z), -X, Z, 1.2, 1.6, 'tower_win'); k.cell((a+.06, -.6, z), Y, Z, 1.2, 1.6, 'tower_win')
    n = 8; th = np.arange(n+1)*2*math.pi/n+math.pi/8; D = np.stack([np.cos(th), np.sin(th), 0*th], 1); ring = lambda r, z: D*r+Z*z
    def band(r0, z0, r1, z1, bnd, tint, cell=None):
        for j in range(n):
            p, q, r, s_ = ring(r0, z0)[j], ring(r0, z0)[j+1], ring(r1, z1)[j+1], ring(r1, z1)[j]; ex = nrm(q-p); m = (r+s_)/2-(p+q)/2; ey = nrm(m); w0, w1, h = np.linalg.norm(q-p), np.linalg.norm(r-s_), np.linalg.norm(m); mid = (p+q)/2; o = mid-ex*max(w0, w1)/2; W_ = max(w0, w1)
            if cell:
                for i in range(2): c_ = k.cell_uv(cell); f = lambda a_, b_: mid+ex*((a_-.5)*(w0+(w1-w0)*b_))+ey*h*b_; U = lambda a_, b_: np.array([c_[0]+(c_[2]-c_[0])*((a_*2) % 1.0001), c_[1]+(c_[3]-c_[1])*b_]); u0, u1 = i/2, (i+1)/2-1e-4; k.tri(f(u0, 0), f(u1, 0), f(u1, 1), U(u0, 0), U(u1, 0), U(u1, 1), tint); k.tri(f(u0, 0), f(u1, 1), f(u0, 1), U(u0, 0), U(u1, 1), U(u0, 1), tint)
            else: k.pf(o, ex, ey, [(W_/2-w0/2, 0), (W_/2+w0/2, 0), (W_/2+w1/2, h), (W_/2-w1/2, h)], bnd, tint)
    band(3.0, H-.2, 4.7, H+1.2, 'panel', W); band(4.7, H+1.2, 4.7, H+1.5, 'panel', (.95, .30, .05)); band(4.7, H+1.5, 3.5, H+1.5, 'deck', MID); band(3.55, H+1.5, 3.55, H+2.4, 'panel', W); band(3.55, H+2.4, 4.05, H+4.5, None, T1, 'tower_win'); band(4.7, H+4.4, 4.6, H+4.85, 'panel', (.95, .30, .05)); band(4.05, H+4.4, 4.7, H+4.4, 'panel', DARK)
    k.pf((0, 0, H+4.85), X, Y, [tuple(D[j][:2]*4.6) for j in range(n)], 'concrete', (.7, .7, .7)); k.rail([ring(4.55, H+1.5)[j] for j in range(n)], closed=True, step=1.8, tint=W); k.pf((0, 0, H-.2), X, -Y, [tuple(D[j][:2]*3.) for j in range(n)], 'concrete', (.5, .5, .5)); k.pf((0, 0, H+1.2), X, Y, [tuple(D[j][:2]*3.5) for j in range(n)], 'concrete', (.3, .3, .3))
    k.cyl((0, 0, H+4.8), (0, 0, H+10.5), .09, .05, 8, 'steel'); k.cyl((1.6, .8, H+4.8), (1.6, .8, H+8.4), .03, None, 5, 'white'); k.cyl((-1.4, 1., H+4.8), (-1.4, 1., H+7.6), .03, None, 5, 'white'); k.cbox((-.9, -.9, H+4.85), (.9, .9, H+5.5), .05, 'panel', MID); k.cyl((0, 0, H+7.6), (0, 0, H+7.8), .75, None, 14, 'white', cap='white'); k.use('nav_red'); k.sphere((0, 0, H+10.6), .14, 4, 8); k.use(); return {'control_tower': (k, None)}, {}, [((22, -26, 11), (0, 0, 9), 48), ((8, -10.5, 18), (0, 0, 15.5), 55)]
def windsock():
    k = P(); k.cyl((0, 0, -.5), (0, 0, 7.2), .09, .06, 10, 'steel', W); k.cbox((-.5, -.5, -1), (.5, .5, .12), .05, 'concrete'); s = P()
    n = 16; th = np.linspace(0, 2*math.pi, n+1); xs = np.linspace(.35, 4.0, 21); dz = lambda x: -.035*(x-.35)**2-.02*math.sin(x*3.1); r = lambda x: .46-.065*x
    for i in range(5): xx = xs[i*4:i*4+5]; C_ = np.array([[x, .05*math.sin(x*2.2), dz(x)] for x in xx])[:, None]; Pt = C_+np.array([[[0, math.cos(a), math.sin(a)] for a in th] for x in xx])*np.array([r(x) for x in xx])[:, None, None]*(1+.03*np.sin(th*5+xx[:, None]*4))[..., None]; k_ = (1., .20, .015) if i % 2 == 0 else W; s.g(Pt, th*.4, (xx-xx[0])*1.2, 'fabric', k_, ref=C_, closed=True); s.g(C_+(Pt-C_)*.93, th*.4, (xx-xx[0])*1.2, 'fabric', tuple(q*.55 for q in k_), ref=C_+(Pt-C_)*2, closed=True)
    s.tube([v3(.35, .46*math.cos(a), .46*math.sin(a)) for a in np.linspace(0, 2*math.pi, 17)], .02, 5, 'steel'); s.beam((0, 0, .44), (.35, 0, .44), .04, .04); s.beam((0, 0, -.44), (.35, 0, -.44), .04, .04); s.cyl((0, 0, -.6), (0, 0, .6), .085, None, 8, 'steel', cap='steel'); return {'windsock_pole': (k, None), 'windsock_sleeve': (s, (0, 0, 6.7))}, dict(note='rotate node windsock_sleeve about Y; sleeve streams along +X'), [((-4, -11, 4), (1, 0, 4), 45), ((2, -6, 7.5), (1.8, 0, 6.6), 45)]
def runway_light():
    k = P(); k.cyl((0, 0, -.2), (0, 0, .05), .22, None, 14, 'concrete', cap='concrete'); k.cyl((0, 0, .05), (0, 0, .28), .045, None, 8, 'yellow', T1); k.cyl((0, 0, .28), (0, 0, .36), .09, .11, 12, 'yellow', T1, cap='yellow'); k.use('lamp_warm'); k.sphere((0, 0, .36), .095, 5, 12, sq=(1, 1, 1.25), z0=0.); k.use(); return {'runway_light': (k, None)}, {}, [((-.8, -1.3, .7), (0, 0, .2), 35)]
def fuel_tank():
    k = P(); n = 24; th = np.linspace(0, 2*math.pi, n+1); D = np.stack([0*th, np.cos(th), np.sin(th)], 1); xs = np.array([-4.3, -4.22, -4., -3.7, -1.85, 0, 1.85, 3.7, 4., 4.22, 4.3]); rr = np.array([0, .62, 1.05, 1.25, 1.25, 1.25, 1.25, 1.25, 1.05, .62, 0]); c = v3(0, 0, 1.95); xx = xs-xs[0]
    for i in range(10): q = xs[i:i+2]; Pt = np.array([[c+X*q[a]+D[j]*rr[i+a] for j in range(n+1)] for a in (0, 1)]); sl = rr[i+1]-rr[i]; N = np.array([[nrm(D[j]*abs(q[1]-q[0])-X*sl*(1.)) for j in range(n+1)]]*2); k.g(Pt, th*1.25, [0, abs(q[1]-q[0])+abs(sl)*.4], 'panel', W, ref=(c+X*q[:, None])[:, None]*1.+0, closed=True)
    for x in (-2.8, 0, 2.8): k.cbox((x-.16, -1.05, -.6), (x+.16, 1.05, 1.02), .03, 'concrete'); k.g(np.array([[c+X*(x+d)+D[j]*1.265 for j in range(n+1)] for d in (-.05, .05)]), th/6.29, [0, 1], 'black', T1, ref=np.array([[c+X*(x+d)] for d in (-.05, .05)]), closed=True)
    k.cyl((-1.2, 0, 3.1), (-1.2, 0, 3.4), .32, None, 14, 'panel', MID, cap='panel'); k.cyl((1.3, 0, 3.1), (1.3, 0, 3.75), .05, None, 8, 'steel'); k.cyl((1.3, 0, 3.75), (1.3, 0, 3.85), .12, None, 8, 'steel')
    for sy in (-1, 1): Pt = np.array([[c+X*x*sy*-1+v3(0, sy*math.cos(a)*1.275, math.sin(a)*1.275) for x in np.linspace(-1.9, 1.9, 5)] for a in np.linspace(-.38, .38, 7)]); k.g(Pt, np.linspace(0, 1, 5), np.linspace(0, 1, 7), 'mark2', T1, ref=c)
    k.cbox((4.6, -.7, -.3), (5.6, .7, .12), .04, 'concrete'); k.cbox((4.8, -.45, .12), (5.4, .45, 1.65), .05, 'panel', (.75, .05, .03)); k.cell((5.41, -.3, .5), Y, Z, .6, .6, 'grille'); k.cell((5.41, -.28, 1.2), Y, Z, .56, .28, 'num'); k.tube([(4.75, 0, .5), (4.45, 0, .45), (4.2, 0, .8), (4.05, 0, 1.4)], .05, 8, 'steel'); k.tube([(5.1, .46, 1.3), (5.2, .8, .9), (5.0, .95, .35), (5.3, .75, .25), (5.5, .6, .6), (5.3, .47, 1.)], .03, 6, 'black', T1)
    for y in (-.25, .25): k.beam((-3.25+y, -1.3, 0), (-3.25+y, -1.3, 3.1), .05, .05, 'white', T1)
    for z in np.arange(.3, 3.1, .3): k.beam((-3.5, -1.3, z), (-3., -1.3, z), .03, .03, 'white', T1, ends=False)
    k.cbox((-5., -1.9, -.5), (4.4, 1.9, .08), .05, 'concrete', (.9, .9, .9)); return {'fuel_tank': (k, None)}, {}, [((-6, -11, 4.5), (.4, 0, 1.4), 45), ((10, -7, 3.2), (3, 0, 1.4), 42)]
def cable_car():
    k = P(); L, Wd, z0, z1 = 5.6, 2.9, -6.4, -3.7      # origin = carrying cable; cabin hangs below, travels along X
    def sect(z, ins, n=6):
        r = .55; o = []
        for cx, cy, a0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
            for a in np.linspace(0, 90, n): t = math.radians(a0+a); o.append(v3(cx*(L/2-ins-r)+r*math.cos(t), cy*(Wd/2-ins-r)+r*math.sin(t), z))
        return np.array(o+[o[0]])
    zs = [(-6.42, .55), (-6.40, .22), (-6.30, .06), (-6.05, 0), (-5.35, 0)]; Q = np.array([sect(z, i) for z, i in zs]); pu = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q[3], axis=0), axis=1))]); pu = pu/pu[-1]*16; ref = v3(0, 0, -5.); k.g(Q, pu, [0, .2, .4, .65, .97], 'panel', (.86, .045, .03), ref=ref, closed=True)
    G_ = np.array([sect(z, i) for z, i in ((-5.35, .015), (-4.15, .06))]); k.g(G_, pu, [0, 1], 'glass', T1, ref=ref, closed=True, smooth=True) if False else k.g(G_, np.linspace(0, 1, len(pu)), [0, 1], 'glass', T1, ref=ref, closed=True)
    k.g(np.array([sect(z, i) for z, i in ((-4.15, .03), (-3.85, .06), (-3.68, .22), (-3.62, .6), (-3.60, 1.2))]), pu, [0, .3, .5, .9, 1.5], 'panel', W, ref=ref, closed=True); k.rect((-L/2+.9, -Wd/2+.9, -3.605), X, Y, L-1.8, Wd-1.8, 'panel', W); k.rect((-L/2+.5, Wd/2-.5, -6.42), X, -Y, L-1, Wd-1, 'panel', DARK)
    for i, p in enumerate(Q[4][:-1]):
        if i % 6 in (0, 5) or False: q = G_[1][i]; k.beam(v3(*(p[:2]*1.0), -5.36), v3(*(q[:2]*1.01), -4.14), .09, .09, 'white', T1, ends=False)
    for x in (-1.25, 0, 1.25):
        for sy in (-1, 1): k.beam((x, sy*(Wd/2-.0), -5.36), (x, sy*(Wd/2-.045), -4.14), .08, .06, 'white', T1, ends=False)
    k.cell((-1.6, -Wd/2-.012, -5.98), X, Z, 3.2, .62*1.0, 'mark1'); k.cell((1.6, Wd/2+.012, -5.98), -X, Z, 3.2, .62, 'mark1')
    k.beam((-L/2+.4, 0, -3.5), (L/2-.4, 0, -3.5), .3, .22, 'steel', DARK); k.beam((0, 0, -3.5), (0, 0, -.55), .28, .34, 'steel', MID); k.beam((-.9, 0, -3.42), (0, 0, -2.3), .14, .16, 'steel', MID); k.beam((.9, 0, -3.42), (0, 0, -2.3), .14, .16, 'steel', MID)
    k.beam((-1.9, 0, -.42), (1.9, 0, -.42), .2, .3, 'steel', DARK)
    for x in (-1.7, -1.05, -.4, .4, 1.05, 1.7): k.cyl((x, -.09, .13-.0), (x, .09, .13), .19, None, 14, 'black', T1, cap='wheel'); k.beam((x, .14, -.42), (x, .14, .13), .05, .12, 'steel', MID); k.beam((x, -.14, -.42), (x, -.14, .13), .05, .12, 'steel', MID)
    k.use('lamp_warm'); k.sphere((L/2-.02, 0, -5.9), .11, 3, 8); k.use('nav_red'); k.sphere((-L/2+.02, 0, -5.9), .11, 3, 8); k.use()
    return {'cable_car': (k, None)}, dict(note='origin = point on the carrying cable, cabin floor 6.4 m below, travels along X'), [((-6, -10, -3), (0, 0, -3.6), 44), ((9, -5, -6), (0, 0, -4.4), 44)]
def cable_pylon():
    k = P(); H = 32.; gt = (.62, .68, .66)
    for sx in (-1, 1):
        for sy in (-1, 1): k.cbox((sx*3.4-.8, sy*3.4-.8, -4), (sx*3.4+.8, sy*3.4+.8, .5), .08, 'concrete')
    P_ = lambda t: 3.4*(1-t)**1.15+.85*t; n = 9; hs = np.linspace(.4, H, n+1)
    for i in range(n):
        a, b = P_((hs[i]-.4)/H), P_((hs[i+1]-.4)/H); ca = [v3(sx*a, sy*a, hs[i]) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; cb = [v3(sx*b, sy*b, hs[i+1]) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for j in range(4): m = (j+1) % 4; k.beam(ca[j], cb[j], .24, .24, 'steel', gt, ends=False); k.beam(cb[j], cb[m], .11, .11, 'steel', gt, ends=False); k.beam(ca[j], cb[m], .09, .09, 'steel', gt, ends=False); k.beam(ca[m], cb[j], .09, .09, 'steel', gt, ends=False)
    k.cbox((-1.1, -6.2, H), (1.1, 6.2, H+.7), .06, 'panel', gt)
    for sy in (-1, 1):
        k.beam((0, sy*.9, H-4.6), (0, sy*4.6, H), .2, .24, 'steel', gt); q = np.linspace(-3.2, 3.2, 9); zz = H+1.55-.035*q**2; pts = [v3(x, sy*5.3, z) for x, z in zip(q, zz)]
        for a, b in zip(pts[:-1], pts[1:]): k.beam(a, b, .30, .22, 'steel', DARK, ends=False)
        for x in (-1.6, 1.6): k.beam((x*.5, sy*5.3, H+.6), (x, sy*5.3, H+1.4), .16, .16, 'steel', gt)
        k.rail([v3(-1.1, sy*2.2, H+.7), v3(-1.1, sy*6.2, H+.7), v3(1.1, sy*6.2, H+.7), v3(1.1, sy*2.2, H+.7)], tint=(.95, .75, .1))
        for x in (-2.6, -1.3, 0, 1.3, 2.6): k.cyl((x, sy*5.05-.05, H+1.27-.035*x*x), (x, sy*5.05+.05, H+1.27-.035*x*x), .2, None, 12, 'black', T1, cap='wheel')
    k.use('nav_red'); k.sphere((0, 0, H+.95), .18, 4, 8); k.use()
    for x in (-.22, .22): k.beam((x, -3.45, .5), (x, -.95, H-.1), .05, .05, 'white', T1, ends=False)
    return {'cable_pylon': (k, None)}, dict(height_m=32., cable_points=[[0, 33.66, 5.3], [0, 33.66, -5.3]], note='cables run along X; cable_points in Godot axes'), [((-26, -34, 12), (0, 0, 17), 52), ((-7, -14, 36), (0, 0, 32), 48)]
def radar_station():
    k = P(); k.cbox((-9, -6, -4), (9, 6, 4.2), .08, 'concrete', (1.2, 1.18, 1.12)); k.cbox((-9.25, -6.25, 4.2), (9.25, 6.25, 4.5), .05, 'panel', MID)
    for u in (-7.5, -4.2, 3., 6.2): k.cell((u, -6.06, 1.4), X, Z, 2., 1.5, 'tower_win'); k.cell((u+2., 6.06, 1.4), -X, Z, 2., 1.5, 'tower_win')
    k.cell((-.6, -6.06, 0), X, Z, 1.2, 2.4, 'door_steel'); k.cell((.9, -6.06, .4), X, Z, 1.1, 1.1, 'grille'); k.cyl((3.2, 0, 4.4), (3.2, 0, 7.2), 4.3, 4.1, 24, 'concrete', (1.15, 1.13, 1.08), caps=(False, True)); k.rail([v3(3.2+4.0*math.cos(a), 4.0*math.sin(a), 7.2) for a in np.linspace(0, 2*math.pi, 13)[:-1]], closed=True, step=2.4)
    # geodesic radome: icosphere with flat facets and dark seams
    f = (1+5**.5)/2; vs = [nrm(np.array(p, float)) for p in ((-1, f, 0), (1, f, 0), (-1, -f, 0), (1, -f, 0), (0, -1, f), (0, 1, f), (0, -1, -f), (0, 1, -f), (f, 0, -1), (f, 0, 1), (-f, 0, -1), (-f, 0, 1))]; F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]; T_ = [tuple(vs[i] for i in t) for t in F]
    for _ in range(2): T_ = [q for a, b, c in T_ for q in (lambda ab, bc, ca: ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)))(nrm(a+b), nrm(b+c), nrm(c+a))]
    cc = v3(3.2, 0, 11.4); R_ = 6.; cu = k.cell_uv('white'); g = np.random.default_rng(2)
    for a, b, c in T_:
        if max(a[2], b[2], c[2]) < -.62: continue
        P3 = [cc+v*R_ for v in (a, b, c)]; m = sum(P3)/3; nn = nrm(m-cc); t = .93+.07*g.random(); q = [m+(p-m)*.965+nn*.0 for p in P3]; U = [np.array(u) for u in ((cu[0], cu[1]), (cu[2], cu[1]), (cu[2], cu[3]))]; k.tri(*q, *U, (t, t, t*1.0), [nrm(p-cc)*.75+nn*.25 for p in P3])
    k.sphere(cc, R_*.985, 12, 24, 'white', (.5, .5, .5), z0=-.62)
    k.lattice((-6.4, 2.5, 4.5), (-6.4, 2.5, 16.5), 1.2, .5, 9, .05, (.95, .25, .06)); k.use('nav_red'); k.sphere((-6.4, 2.5, 16.8), .16, 4, 8); k.use()
    for z, a in ((11., .4), (13.6, 2.4)): d = v3(math.cos(a), math.sin(a), 0); o = v3(-6.4, 2.5, z)+d*.75; th = np.linspace(0, 2*math.pi, 17); s_ = np.cross(d, Z); Pt = np.array([[o+d*(.35*(r/.8)**2)+(s_*math.cos(t)+Z*math.sin(t))*r for t in th] for r in (0, .3, .6, .8)]); k.g(Pt, np.linspace(0, 1, 17), [0, .3, .6, 1], 'white', T1, ref=o-d*9); k.g(Pt, np.linspace(0, 1, 17), [0, .3, .6, 1], 'white', (.7, .7, .7), ref=o+d*9)
    k.cbox((-3.6, -2, 4.5), (-1.2, 1., 5.8), .06, 'panel', W); k.cell((-1.19, -1.6, 4.8), Y, Z, .9, .9, 'fan'); k.cell((-1.19, -.4, 4.8), Y, Z, .9, .9, 'fan'); return {'radar_station': (k, None)}, {}, [((-24, -32, 16), (0, 0, 7), 50), ((-10, -18, 12), (-1, 0, 8), 55)]
def bunker():
    k = P(); ct = (.78, .80, .72); L, Wd, H = 11., 8., 2.7; o = lambda x, y, z: v3(x, y, z); b = [(-L/2, -Wd/2), (L/2, -Wd/2), (L/2, Wd/2), (-L/2, Wd/2)]; ins = .9
    for i in range(4):
        p, q = np.array([*b[i], 0.]), np.array([*b[(i+1) % 4], 0.]); ex = nrm(q-p); w = np.linalg.norm(q-p); inn = -np.cross(ex, Z); ey = nrm(Z*H+inn*ins); h = math.hypot(H, ins); sh = ins/h; f = lambda y: sh*(y)
        front = i == 0
        if front:
            e0, e1 = h*.52, h*.76; x0, x1 = 1.6, w-1.6; k.pf(p, ex, ey, [(0, 0), (w, 0), (w-f(e0), e0), (f(e0), e0)], 'concrete', ct); k.pf(p, ex, ey, [(f(e1), e1), (w-f(e1), e1), (w-ins, h), (ins, h)], 'concrete', ct); k.pf(p, ex, ey, [(f(e0), e0), (x0, e0), (x0, e1), (f(e1), e1)], 'concrete', ct); k.pf(p, ex, ey, [(x1, e0), (w-f(e0), e0), (w-f(e1), e1), (x1, e1)], 'concrete', ct)
            dp = inn*.75; A_, B_ = p+ex*x0+ey*e0, p+ex*x1+ey*e0; C_, D_ = p+ex*x1+ey*e1, p+ex*x0+ey*e1; zz = lambda a, b_, c, d: k.pf(a, nrm(b_-a), nrm(d-a), [(0, 0), (np.linalg.norm(b_-a), 0), (np.linalg.norm(b_-a), np.linalg.norm(d-a)), (0, np.linalg.norm(d-a))], 'concrete', tuple(q*.8 for q in ct)); zz(A_, B_, B_+dp, A_+dp); zz(A_, A_+dp, D_+dp, D_); zz(B_+dp, B_, C_, C_+dp); k.cell(A_+dp, ex, ey, x1-x0, e1-e0, 'black', (.25, .25, .25)); k.pf(D_, ex, nrm(dp), [(0, .75), (x1-x0, .75), (x1-x0, 0), (0, 0)], 'concrete', (.3, .3, .3))
        else: k.pf(p, ex, ey, [(0, 0), (w, 0), (w-ins, h), (ins, h)], 'concrete', ct)
        k.rect(p-Z*4, ex, Z, w, 4., 'concrete', ct)
    k.cbox((-L/2+.35, -Wd/2+.2, H), (L/2-.35, Wd/2-.5, H+.75), .22, 'concrete', (.72, .75, .66)); 
    for x, y in ((-2.4, .4),): k.cyl((x, y, H+.7), (x, y, H+1.35), .95, .8, 14, 'panel', GRN); k.sphere((x, y, H+1.35), .8, 4, 14, 'camo', T1, sq=(1, 1, .45), z0=0.); k.cell((x-.35, y-.93, H+.92), X, Z, .7, .22, 'black')
    k.cyl((3.2, 1.6, H+.7), (3.2, 1.6, H+4.4), .045, .02, 6, 'black', T1); k.cyl((2.2, 2.2, H+.7), (2.2, 2.2, H+1.3), .16, None, 10, 'panel', GRN); k.cyl((2.2, 2.2, H+1.3), (2.2, 2.2, H+1.42), .26, .2, 10, 'panel', GRN)
    # rear entrance with wing walls, sandbags in front
    k.cell((-1.6, Wd/2-.02, 0), -X, Z, .01, .01, 'black'); k.cbox((-1.5, Wd/2-.7, -2), (1.5, Wd/2+1.3, 2.4), .08, 'concrete', ct); k.cell((.55, Wd/2+1.31, 0), -X, Z, 1.1, 2.1, 'door_steel', GRN); g = np.random.default_rng(3)
    for r in range(3):
        for i in range(15-r): x = -4.6+(i+r*.5)*.62; k.sphere((x, -Wd/2-1.6-.35*math.sin((x+4.6)/8.7*math.pi)+g.normal(0, .03), .14+r*.25), .34, 4, 8, 'canvas', (.62, .55, .40), sq=(1.0, .62, .48))
    return {'bunker': (k, None)}, dict(note='embrasure faces Blender -Y = Godot +Z'), [((-9, -14, 6), (0, 0, 1), 45), ((8, 14, 5), (0, 0, 1), 45)]
def hull(k, st, band, tint, zt, ref=(0, 0, 0)):
    """st: list of stations (x, [(half breadth, z)...]) mirrored"""
    for sy in (-1, 1):
        Pt = np.array([[v3(x, sy*y, z) for x, pr in st for y, z in [pr[i]]] for i in range(len(st[0][1]))]); xs = np.array([s[0] for s in st]); z = np.array([p[1] for p in st[len(st)//2][1]]); k.g(Pt, xs, (z-z[0]) % 1.96 if False else np.minimum(z-z[0], 99), band, tint, ref=Pt*np.array([1, 0, 1]))
def boat_ferry():
    """double-ended-looking Norwegian car ferry, 74 m, waterline at z=0"""
    k = P(); L = 74.; B = 13.6; bl = lambda x, p, q=1.: (1-abs(x/(L/2*q))**p) if abs(x) < L/2*q else 0.; xs = np.concatenate([[-L/2], -L/2+np.array([.4, 1.5, 4, 8, 14]), np.linspace(-14, 14, 5), L/2-np.array([14, 8, 4, 1.5, .4]), [L/2]]); NVY = (.035, .075, .17)
    zr = [(-2.0, .72, 2.2, .90), (-.6, .90, 2.4, .95), (.15, .95, 2.6, .965), (.5, .96, 2.7, .97)]; zu = [(.5, .96, 2.7, .97), (2.2, .99, 3.2, .99), (3.6, 1., 3.8, 1.)]
    f = lambda x, a, p, q: max(.02 if a < .9 else .6*(a >= .95), B/2*a*max(0, bl(x, p, q))**.62)
    for zz, tint in ((zr, (.34, .03, .02)), (zu, NVY)):
        for sy in (-1, 1): Pt = np.array([[v3(np.clip(x, -L/2*q, L/2*q), sy*f(x, a, p, q), z) for x in xs] for z, a, p, q in zz]); k.g(Pt, xs, np.array([0, .7, 1.2, 1.9])[:len(zz)] if len(zz) > 3 else np.array([0, 1., 1.95]), 'hull', tint, ref=Pt*np.array([1, 0, 1]))
    ed = [v3(x, f(x, 1., 3.8, 1.), 3.6) for x in xs]
    for i in range(len(xs)-1): a, b = ed[i], ed[i+1]; k.pf((0, 0, 3.6), X, Y, [(a[0], -a[1]), (b[0], -b[1]), (b[0], b[1]), (a[0], a[1])], 'panel', (.20, .30, .25)); 
    for sy in (-1, 1):
        for i in range(len(xs)-1): a, b = ed[i]*np.array([1, sy, 1]), ed[i+1]*np.array([1, sy, 1]); k.beam(a, b, .22, .25, 'white', T1, ends=False)
    # end faces (visor)
    for sx in (-1, 1): y = ed[0][1]; k.rect((sx*L/2, -y*sx, .5), Y*sx, Z, 2*y, 3.1, 'hull', NVY)
    # car deck side walls, then superstructure
    dk = 3.6; z1 = 8.2
    for sy in (-1, 1):
        o = v3(-24 if sy < 0 else 24, sy*(B/2-.05), dk); ex = X*(-sy); k.rect(o, ex, Z, 48, 1.4, 'hull', W, u0=3); k.rect(o+Z*3.1, ex, Z, 48, 1.5, 'hull', W, u0=7)
        for i in range(17): u = i*48/16; k.rect(o+ex*min(max(u-.45, 0), 47.1)+Z*1.4, ex, Z, .9, 1.7, 'hull', W, u0=i*1.3)
        for i in range(16): k.rect(o+ex*(i*3)-Y*sy*.35+Z*1.4, ex, Z, 3, 1.7, 'panel', (.05, .055, .06))
    for sx in (-1, 1):                                       # portal ends of the car deck
        o = v3(sx*24, -sx*(B/2-.05), dk); ey = Y*sx; w = B-.1; k.rect(o, ey, Z, 2.2, 4.6, 'hull', W); k.rect(o+ey*(w-2.2), ey, Z, 2.2, 4.6, 'hull', W); k.rect(o+ey*2.2+Z*4., ey, Z, w-4.4, .6, 'cream' if False else 'hull', W); k.rect(o+ey*2.2-X*sx*2.5, ey, Z, w-4.4, 4., 'panel', (.03, .033, .036)); k.cell(o+ey*(w/2-2.6)+Z*4.02+X*sx*.03, ey, Z, 5.2, .56, 'hazard')
    k.box((-26, -B/2-.25, z1), (26, B/2+.25, z1+.25), 'panel', W); zz = z1+.25
    # passenger saloon
    sx0, sx1, sb = -17., 17., 5.3; k.cbox((sx0, -sb, zz), (sx1, sb, zz+2.9), .18, 'hull', W, 'xXyYZ')
    for sy in (-1, 1):
        for i in range(12): u = sx0+1.1+i*2.72; k.cell((u if sy < 0 else u+2., sy*(sb+.03), zz+1.15), X*(-sy), Z, 2., 1.0, 'ship_win')
    for sx in (-1, 1):
        for y in (-4.2, -1., 2.2): k.cell((sx*(17.03), (y if sx > 0 else y+2.), zz+1.15), Y*sx, Z, 2., 1., 'ship_win')
    k.rail([v3(-25.8, -B/2, zz), v3(25.8, -B/2, zz), v3(25.8, B/2, zz), v3(-25.8, B/2, zz)], closed=True, step=2.6, r=.03); z2 = zz+2.9; k.box((sx0-.5, -sb-.6, z2), (sx1+.5, sb+.6, z2+.16), 'panel', W); z2 += .16; k.rail([v3(sx0, -sb-.4, z2), v3(sx1, -sb-.4, z2), v3(sx1, sb+.4, z2), v3(sx0, sb+.4, z2)], closed=True, step=2.6, r=.03)
    # bridge
    q0, q1 = np.array([[-3.6, -4.2], [3.6, -4.2], [3.6, 4.2], [-3.6, 4.2]]), np.array([[-4.1, -4.6], [4.1, -4.6], [4.1, 4.6], [-4.1, 4.6]])
    for i in range(4):
        a, b = v3(*q0[i], z2), v3(*q0[(i+1) % 4], z2); ex = nrm(b-a); w = np.linalg.norm(b-a); k.rect(a, ex, Z, w, 1.1, 'hull', W); c, d = v3(*q1[i], z2+2.4), v3(*q1[(i+1) % 4], z2+2.4); a1, b1 = a+Z*1.1, b+Z*1.1; n = 4; cu = k.cell_uv('tower_win')
        for j in range(n): P4 = [a1+(b1-a1)*j/n, a1+(b1-a1)*(j+1)/n, c+(d-c)*(j+1)/n, c+(d-c)*j/n]; U = [np.array(u) for u in ((cu[0], cu[1]), (cu[2], cu[1]), (cu[2], cu[3]), (cu[0], cu[3]))]; k.tri(P4[0], P4[1], P4[2], U[0], U[1], U[2], T1); k.tri(P4[0], P4[2], P4[3], U[0], U[2], U[3], T1)
    k.cbox((-4.5, -5., z2+2.4), (4.5, 5., z2+2.75), .06, 'panel', W); zt = z2+2.75; k.lattice((0, 0, zt), (0, 0, zt+5.), .7, .3, 5, .045, W); k.beam((0, -1.6, zt+3.2), (0, 1.6, zt+3.2), .1, .1, 'white', T1); k.cbox((-.12, -1.1, zt+3.7), (.12, 1.1, zt+3.95), .03, 'white', T1); k.sphere((1.6, 1.2, zt+.45), .5, 5, 10, 'white', T1); k.use('strobe'); k.sphere((0, 0, zt+5.1), .13, 3, 8); k.use('nav_red'); k.sphere((0, 4.7, z2+2.), .14, 3, 8); k.use('nav_green'); k.sphere((0, -4.7, z2+2.), .14, 3, 8); k.use()
    # funnels with a dark top and stripe
    for x in (-11., 11.):
        for a, b, t in ((0, 1.9, NVY), (1.9, 2.4, W), (2.4, 3.4, NVY), (3.4, 3.7, DARK)): k.cbox((x-1.5, -1., z2+a), (x+1.5, 1., z2+b), .0 if b < 3.5 else .05, 'panel', t, 'xXyY' if b < 3.5 else 'xXyYZ')
        for d in (-.6, .3): k.cyl((x+d, 0, z2+3.6), (x+d, 0, z2+4.4), .22, None, 10, 'black', T1)
    for sy in (-1, 1):                                       # rescue boats and raft canisters
        for x in (-20.5, 20.5):
            c = v3(x, sy*5.3, zz+1.3); k.sphere(c, 1., 7, 14, 'orange', T1, sq=(2.6, .95, .85)); k.cbox((x-1., c[1]-.45, zz+1.9), (x+1., c[1]+.45, zz+2.45), .1, 'orange', T1)
            for dx in (-1.8, 1.8): k.tube([(x+dx, sy*3.7, zz), (x+dx, sy*3.7, zz+2.3), (x+dx, sy*4.6, zz+3.), (x+dx, sy*5.4, zz+2.9)], .09, 6, 'white', T1)
        for i in range(5): k.cyl((-6+i*3-.6, sy*(B/2-.55), zz+.45), (-6+i*3+.6, sy*(B/2-.55), zz+.45), .33, None, 10, 'white', T1, cap='white')
    k.cell((-8., -B/2+.0-.03, dk+3.35), X, Z, 6., .95, 'mark3', vv=(.25, 1)); k.cell((8., B/2+.03, dk+3.35), -X, Z, 6., .95, 'mark3', vv=(.25, 1))
    return {'boat_ferry': (k, None)}, dict(note='origin at the waterline amidships, bow along +X, draught 2 m'), [((-52, -58, 20), (0, 0, 5), 50), ((38, -26, 14), (8, 0, 6), 55)]
def sail_curve(k, a, b, c, belly, n=8, tint=W, side=1., band='canvas'):
    """triangular sail: luff a(bottom)->b(top), clew c"""
    rows = []
    for i in range(n+1):
        t = i/n; p, q = a+(b-a)*t, c+(b-c)*t; m = []
        for j in range(n+1): s = j/n; m.append(p+(q-p)*s+Y*side*belly*np.linalg.norm(q-p)*(s*(1-s)**1.35)*3.0*(.6+.8*math.sin(math.pi*min(1, t*.9+.05))))
        rows.append(m)
    Pt = np.array(rows); k.g(Pt, np.linspace(0, 1, n+1), np.linspace(0, 1, n+1), band, tint, ref=Pt+Y*side*3); k.g(Pt+Y*side*.03, np.linspace(0, 1, n+1), np.linspace(0, 1, n+1), band, tuple(q*.92 for q in tint), ref=Pt-Y*side*3)
def boat_shell(k, L, B, fb, dr, tintl, tintu, band='hull', transom=.62, n=13, sheer=.28):
    x = np.linspace(-L/2, L/2, n); u = (x+L/2)/L; b = B/2*np.where(u < .42, transom+(1-transom)*np.sin(np.clip(u/.42, 0, 1)*math.pi/2), np.cos(np.clip((u-.42)/.58, 0, 1)**1.7*math.pi/2)**.85); zt = fb*(1+sheer*(2*u-.9)**2*np.sign(u-.45)*np.sign(u-.45)); keel = -dr*np.clip(1-((u-.45)/.55)**2, 0, 1)
    rows = [(0., 0.), (.45, .10), (.78, .42), (.93, .72), (.985, 1.)]; wl = lambda i: 0
    G_ = lambda sy, r: np.array([v3(x[i]+(.10*L*0), sy*max(b[i]*r[0], .015 if u[i] > .99 else 0), keel[i]+(0.0-keel[i])*min(1, r[1]/.42) if r[1] <= .42 else zt[i]*(r[1]-.42)/.58) for i in range(n)])
    for sy in (-1, 1): P1 = np.array([G_(sy, r) for r in rows[:3]]); k.g(P1, x if band not in k.flat else u, [0, .5, .9], band, tintl, ref=P1*np.array([1, 0, 1])+Z*.6); P2 = np.array([G_(sy, r) for r in rows[2:]]); k.g(P2, x if band not in k.flat else u, [1., 1.4, 1.9] if band not in k.flat else [0, .5, 1], band, tintu, ref=P2*np.array([1, 0, 1]))
    top = [v3(x[i], b[i]*.985, zt[i]) for i in range(n)]; bk = np.array([G_(sy, r)[0] for sy, rr in ((-1, rows[::-1]), (1, rows[1:])) for r in rr]); c = bk.mean(0)
    for i in range(len(bk)): U = k.cell_uv('white'); m = np.array([U[0]+.01, U[1]+.01]); T = (c, bk[i], bk[(i+1) % len(bk)]); fl = np.cross(T[1]-T[0], T[2]-T[0])[0] > 0; k.tri(*(T if not fl else (T[0], T[2], T[1])), m, m, m, tintu)
    return x, b, zt, top
def boat_sail():
    k = P(); L = 11.; x, b, zt, top = boat_shell(k, L, 3.5, 1.15, .5, (.30, .03, .02), T1, band='white')
    for i in range(len(x)-1): k.pf((0, 0, 0), X, Y, [], 'deck') if False else [k.tri(*t, *(np.array([p[0]*PXM/AT, .5*(k.band_uv('deck')[0]+k.band_uv('deck')[1])+p[1]*.9*.5*(k.band_uv('deck')[1]-k.band_uv('deck')[0])/1.8]) for p in t), (1.7, 1.6, 1.5) if False else (1, 1, 1)) for t in ((top[i]*np.array([1, -1, 1])-Z*.06, top[i+1]*np.array([1, -1, 1])-Z*.06, top[i+1]-Z*.06), (top[i]*np.array([1, -1, 1])-Z*.06, top[i+1]-Z*.06, top[i]-Z*.06))]
    for sy in (-1, 1): k.tube([t*np.array([1, sy, 1]) for t in top], .035, 5, 'white', T1); k.tube([v3(x[i], sy*max(b[i]*.985+.012, .03), zt[i]-.22) for i in range(len(x))], .03, 4, 'blue', T1)
    st = [(-1.6, .95, .10), (-1.4, .98, .52), (.6, .92, .50), (2.0, .70, .30), (2.7, .45, .04)]; Pt = np.array([[v3(xx, w*q, 1.12+h*zq) for q, zq in ((-1, 0), (-.93, .8), (-.6, 1.), (0, 1.06), (.6, 1.), (.93, .8), (1, 0))] for xx, w, h in st]); k.g(Pt, np.linspace(0, 1, 7), np.linspace(0, 1, 5), 'white', T1, ref=(0, 0, .5))
    for sy in (-1, 1): k.g(np.array([[v3(xx, sy*(w*.985+.012), 1.12+h*zq) for xx, w, h in ((-1.1, .97, .52), (.5, .92, .50), (1.7, .74, .34))] for zq in (.25, .72)]), [0, .5, 1], [0, 1], 'glass', T1, ref=(0, 0, 1.3))
    k.cbox((-4.6, -.75, 1.0), (-1.9, .75, 1.08), .02, 'deck'); k.cbox((-4.7, -1.15, 1.0), (-1.8, -.8, 1.42), .05, 'white', T1); k.cbox((-4.7, .8, 1.0), (-1.8, 1.15, 1.42), .05, 'white', T1); k.cyl((-3.9, 0, 1.0), (-3.9, 0, 1.8), .06, None, 6, 'white', T1); th = np.linspace(0, 2*math.pi, 13); k.tube([v3(-4.0, .42*math.cos(a), 1.85+.42*math.sin(a)) for a in th], .025, 5, 'chrome', T1)
    mx = .9; mt = v3(mx, 0, 15.6); k.cyl((mx, 0, 1.2), mt, .095, .06, 8, 'white', T1); bo = v3(-3.7, -.75, 2.45); k.cyl((mx, 0, 2.45), bo, .075, .06, 8, 'white', T1)
    sail_curve(k, v3(mx-.1, 0, 2.6), v3(mx-.1, 0, 15.3), bo+Z*.1, .10, side=-1.); sail_curve(k, v3(5.1, 0, 1.75), v3(mx+.15, 0, 13.6), v3(.2, -1.25, 1.95), .13, side=-1., tint=(.98, .97, .95))
    for a_, b_ in ((v3(5.4, 0, 1.5), mt-Z*1.6), (v3(-5.3, 0, 1.4), mt), (v3(mx-.1, 1.6, 1.2), mt-Z*1.6), (v3(mx-.1, -1.6, 1.2), mt-Z*1.6)): k.cyl(a_, b_, .012, None, 4, 'black', T1, caps=(False, False))
    for sx in (.42, .75): k.beam((mx, -1.2*(1-sx*.5), 1.2+14*sx), (mx, 1.2*(1-sx*.5), 1.2+14*sx), .05, .03, 'white', T1)
    return {'boat_sail': (k, None)}, dict(note='waterline at origin, bow +X, keel omitted'), [((-13, -21, 6), (0, 0, 6), 48), ((-9, -7, 5), (0, 0, 1.6), 42)]
def boat_small():
    k = P(); L = 6.2; x, b, zt, top = boat_shell(k, L, 2.2, .78, .28, (.62, .62, .60), (.045, .10, .20)); n = len(x)
    for sy in (-1, 1):
        inn = [v3(x[i], sy*max(b[i]*.985-.09, .01), zt[i]) for i in range(n)]; o_ = [t*np.array([1, sy, 1]) for t in top]; k.g(np.array([o_, inn]), x, [.2, .3], 'white' if False else 'panel', W, ref=(0, 0, -5)); k.g(np.array([inn, [v3(p[0], p[1]*.93, .16) for p in inn]]), x, [0, .6], 'panel', (.8, .8, .78), ref=np.array(inn)+v3(0, sy*3, 0)); k.tube([p+Z*.02 for p in o_], .035, 5, 'rubber', T1)
    for i in range(n-1): a, c = b[i]*.92-.08, b[i+1]*.92-.08; k.pf((0, 0, .17), X, Y, [(x[i], -a), (x[i+1], -max(c, .01)), (x[i+1], max(c, .01)), (x[i], a)], 'deck')
    k.cbox((.2, -.42, .17), (1.1, .42, .95), .06, 'white', T1); k.g(np.array([[v3(1.05-.25*z-abs(y)*.25, y, .95+z*.45) for y in np.linspace(-.6, .6, 7)] for z in (0, 1)]), np.linspace(0, 1, 7), [0, 1], 'glass', T1, ref=(-3, 0, .8)); k.g(np.array([[v3(1.05-.25*z-abs(y)*.25, y, .95+z*.45) for y in np.linspace(-.6, .6, 7)] for z in (0, 1)]), np.linspace(0, 1, 7), [0, 1], 'glass', T1, ref=(6, 0, .8))
    for xx in (-1.6, -.5): k.cbox((xx-.22, -.85, .5), (xx+.22, .85, .57), .02, 'deck'); k.cbox((xx-.15, -.3, .17), (xx+.15, .3, .5), .02, 'white', T1)
    k.cbox((-3.55, -.2, .55), (-3.08, .2, 1.25), .09, 'black', T1); k.cbox((-3.45, -.1, -.35), (-3.2, .1, .6), .04, 'black', T1); return {'boat_small': (k, None)}, dict(note='waterline at origin, bow +X'), [((-5, -7, 3), (0, 0, .4), 44), ((6, -5, 1.8), (0, 0, .4), 44)]
def sheep_flock():
    nodes = {}; g = np.random.default_rng(6)
    def sheep(k, o, ang, graze, s, woolt, skint):
        c, sn = math.cos(ang), math.sin(ang); M = np.array([[c, sn, 0], [-sn, c, 0], [0, 0, 1]]); w = lambda p: np.asarray(o)+(np.asarray(p, float)*s)@M; th = np.linspace(0, 2*math.pi, 9)
        prof = [(-.52, .02, .66), (-.49, .15, .66), (-.33, .235, .645), (0, .25, .63), (.28, .22, .65), (.44, .14, .70), (.50, .02, .72)]; Pt = np.array([[w((x, math.cos(t)*r*.88, z+math.sin(t)*r*(1.08 if math.sin(t) > 0 else .95))) for t in th] for x, r, z in prof]); k.g(Pt, th/(2*math.pi), np.linspace(0, 1, 7), 'wool', woolt, ref=np.array([w((x, 0, z)) for x, r, z in prof])[:, None], closed=True)
        n0, hd = (.40, 0, .76), ((.66, 0, .26) if graze else (.62, 0, .98)); nz = (hd[0]+(.10 if graze else .19), 0, hd[2]-(.17 if graze else .07)); k.cyl(w(n0), w(hd), .115*s, .075*s, 6, 'wool', woolt, caps=(False, False)); k.cyl(w(hd-np.array([.05, 0, -.02])), w(nz), .078*s, .042*s, 6, 'skin', skint)
        for sy in (-1, 1): e = np.array(hd)+np.array([-.02, sy*.06, .04]); k.cyl(w(e), w(e+np.array([-.02, sy*.11, -.02])), .028*s, .008*s, 4, 'skin', skint)
        for x in (-.33, .30):
            for sy in (-1, 1): k.cyl(w((x+g.normal(0, .02), sy*.12, 0)), w((x, sy*.12, .52)), .024*s, .04*s, 5, 'skin', skint, caps=(False, False))
    lay = [(g.uniform(-9, 9), g.uniform(-7, 7)) for _ in range(60)]; pts = []
    for p in lay:
        if all(np.hypot(p[0]-q[0], p[1]-q[1]) > 1.7 for q in pts): pts.append(p)
        if len(pts) == 14: break
    k = P()
    for i, p in enumerate(pts): bl = i % 7 == 3; sheep(k, (*p, 0), g.uniform(0, 6.28), i % 3 != 0, g.uniform(.88, 1.08)*(.65 if i % 5 == 4 else 1), (.16, .13, .11) if bl else (1., .97, .9), (1, 1, 1) if i % 2 else (4., 4., 3.8) if False else (1, 1, 1))
    nodes['sheep_flock'] = (k, None); a, b = P(), P(); sheep(a, (0, 0, 0), 0, False, 1., (1., .97, .9), T1); sheep(b, (0, 0, 0), 0, True, 1., (1., .97, .9), T1); nodes['sheep_stand'] = (a, (14, 0, 0)); nodes['sheep_graze'] = (b, (16, 0, 0)); return nodes, dict(note='sheep_flock = 14 merged animals in ~18x14 m; sheep_stand / sheep_graze = single animals for MultiMesh (node offsets only separate them, mesh is centred)'), [((-6, -17, 6), (0, 0, 0), 48), ((12.5, -3.2, 1.3), (15, 0, .55), 42)]
def wrap(n, f):
    def r(): nodes, info, cams = f(); pv = emit_glb(n, nodes, info=info); shots(n, pv, cams, ground=0. if n not in ('cable_car',) and 'boat' not in n else (-.0 if 'boat' in n else None))
    return r
def rocks():
    import ph_props as PP
    f = MOD+'/props.json'
    for n, a, sc in (('rock_a', 'boulder_01', 2.0), ('rock_b', 'namaqualand_boulder_04', 2.2), ('rock_c', 'namaqualand_boulder_02', 1.7)):
        v, u, nn, m, info = PP.load(a); g = glb.GLB(); v = v*sc-np.array([0, 0, .12*sc*np.ptp(v[..., 2])], np.float32); g.mesh(n, [(v, u, nn, PP.gmat(g, info[0], 1024, 1024))])
        for i in g.j['images']: i.pop('bufferView'); i.pop('mimeType'); i['uri'] = 'tex/'+i['name']+'.jpg'
        used = sorted({q['bufferView'] for q in g.j['accessors']}); g.b = g.b[:]; nb = bytearray(); mp = {}
        for u_ in used: w = g.j['bufferViews'][u_]; mp[u_] = len(mp); nb += b'\0'*(-len(nb) % 4); o = len(nb); nb += g.b[w['byteOffset']:w['byteOffset']+w['byteLength']]; w['byteOffset'] = o
        g.j['bufferViews'] = [g.j['bufferViews'][u_] for u_ in used]; g.b = nb
        for q in g.j['accessors']: q['bufferView'] = mp[q['bufferView']]
        g.save(f'{MOD}/{n}.glb'); J = json.load(open(f)); J[n] = dict(file=n+'.glb', nodes=[n], tris=len(v), size=[round(float(np.ptp(v[..., i])), 2) for i in (0, 2, 1)], note='sunk 12 % into the ground'); json.dump(J, open(f, 'w'), indent=1)
ALL = {f.__name__: wrap(f.__name__, f) for f in (hangar_small, control_tower, windsock, runway_light, fuel_tank, cable_car, cable_pylon, radar_station, bunker, boat_ferry, boat_sail, boat_small, sheep_flock)}; ALL['rocks'] = rocks
