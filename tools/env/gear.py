"""Retractable landing gear of a piston fighter -> game/models/env/gear_main.glb, gear_nose.glb, gear_tail.glb (shared atlas 'gear')
usage: python gear.py [geo] [ao] [paint] [export]
Frame here: +Z up, +Y forward, +X outboard; origin in the upper hinge, the leg points down. In Godot: leg to -Y, forward -Z, door on +X.
Nodes: Leg > Wheel (spins about X), Leg > Door. Own work, no downloaded assets."""
import carrier as C
from carrier import *
UNITS = ['mleg', 'mwheel', 'mdoor', 'nleg', 'nwheel', 'ndoor', 'tleg', 'twheel', 'tdoor']
C.GROUP['gear'] = UNITS; C.STRIP = 4
GEAR = dict(main=dict(L=1.7, r=.38, w=.205, x=-.185), nose=dict(L=1.6, r=.30, w=.17, x=0.), tail=dict(L=.55, r=.16, w=.085, x=0.))
# paint classes: leg enamel, chrome, bare steel, rubber tyre, hub, brake, hose, door outside, door inside, brass
ENAM, CHROME, STEEL, TYRE, HUB, BRAKE, HOSE, DOUT, DIN, DARKR = range(30, 40)
def bolt(k, c, d, r=.009, h=.008, cls=STEEL): k.cyl(c, np.asarray(c)+nrm(d)*h, r, cls, seg=6)
def wheel_(k, r, w, seg, holes, hub=.56):
    """tyre with shoulder and grooves, forged disc with lightening holes, brake drum on +X (towards the leg)"""
    h = hub*r; b = w/2; P = [(-b*.70, h*1.02), (-b*.80, h*1.10), (-b*.96, r*.74), (-b, r*.84), (-b*.93, r*.92), (-b*.78, r*.965)]
    tr = [(-.60, .984), (-.36, .996), (0, 1.), (.36, .996), (.60, .984)]   # grooves live in the normal map
    if r < .2: tr = [(-.60, .984), (-.25, .998), (.25, .998), (.60, .984)]
    P += [(a*b, q*r) for a, q in tr]+[(-a, q) for a, q in P[::-1]]; k.lathe(P, TYRE, seg, d=(1, 0, 0))
    k.lathe([(-b*.62, h*.93), (-b*.76, h*1.0), (-b*.76, h*1.08), (-b*.66, h*1.10)], HUB, seg, d=(1, 0, 0)); k.lathe([(b*.62, h*.93), (b*.76, h*1.0), (b*.76, h*1.08), (b*.66, h*1.10)], HUB, seg, d=(1, 0, 0))
    k.lathe([(-b*.62, h*.93), (-b*.44, h*.86), (-b*.40, h*.60), (-b*.56, h*.36), (-b*.62, h*.24), (-b*.62, 0)], HUB, seg, d=(1, 0, 0)); k.lathe([(b*.62, h*.93), (b*.40, h*.86), (b*.36, h*.60), (b*.44, h*.36), (b*.44, 0)], HUB, seg, d=(1, 0, 0))
    for i in range(holes):
        a = i*2*math.pi/holes; c = (0, math.sin(a)*h*.70, math.cos(a)*h*.70); R_ = h*.125
        k.lathe([(-b*.36, 0), (-b*.365, R_*.92), (-b*.47, R_), (-b*.48, R_*1.18), (-b*.36, R_*1.25)], HUB, 8, c, (1, 0, 0)); k.lathe([(-b*.366, R_*.90), (-b*.368, 0)], DARKR, 8, c, (1, 0, 0))
        a += math.pi/holes; e = [(-b*.40, math.sin(a)*h*q, math.cos(a)*h*q) for q in (.40, .84)]; k.beam((-b*.50, *e[0][1:]), (-b*.44, *e[1][1:]), .016*r/.38, HUB, h=.02*r/.38); bolt(k, (-b*.55, math.sin(a)*h*.33, math.cos(a)*h*.33), (-1, 0, 0), .010*r/.38, .012, STEEL)
    k.lathe([(-b*.60, h*.22), (-b*.80, h*.21), (-b*.90, h*.15), (-b*.92, 0)], HUB, 16, d=(1, 0, 0)); k.cyl((-b*.40, 0, h*.93), (-b*.80, 0, h*.88), .005, BRAKE, seg=6)   # dust cap, valve
def leg_common(k, L, rw, s, z0, z1, zp, cls=ENAM):
    """upper cylinder z0..z1, chromed piston down to zp; s = overall scale of the section"""
    k.cyl((0, -.15*s, 0), (0, .15*s, 0), .050*s, cls, seg=12); [k.lathe([(0, .036*s), (.03*s, .036*s), (.034*s, .030*s), (.035*s, 0)], STEEL, 14, (0, q*.15*s, 0), (0, q, 0)) for q in (-1, 1)]; [k.lathe([(0, .058*s), (.018*s, .058*s)], cls, 10, (0, q*s, 0), (0, 1, 0)) for q in (-.125, .107)]
    k.lathe([(z0, 0), (z0, .052*s), (z0-.05*s, .064*s), (z0-.17*s, .056*s), (z1+.16*s, .056*s), (z1+.15*s, .064*s), (z1+.10*s, .064*s), (z1+.09*s, .060*s), (z1+.04*s, .067*s), (z1+.005*s, .067*s), (z1, .058*s), (z1, .046*s)], cls, 14)
    k.cyl((0, 0, z1+.02), (0, 0, zp), .043*s, CHROME, seg=14, caps=False); k.lathe([(z1-.002, .058*s), (z1-.012*s, .054*s), (z1-.014*s, .043*s)], BRAKE, 14)
    for i in range(6): a = i*math.pi/3; bolt(k, (.066*s*math.cos(a), .066*s*math.sin(a), z1+.022*s), (math.cos(a), math.sin(a), 0), .008*s, .007*s)
def scissors(k, za, zb, y0, reach, s, sg=1):
    """torque links on the front side: two tapered forgings with a pin at the knee"""
    zm = (za+zb)/2; K = V3(0, sg*(y0+reach), zm)
    for z, t in ((za, 1), (zb, -1)):
        A = V3(0, sg*y0, z); d = nrm(K-A); n = np.cross(d, (1, 0, 0))
        for q in (-1, 1): k.loft([[p+V3(x*s, 0, 0)+n*y*s for x, y in ((q*w0-.007, -.018), (q*w0+.007, -.018), (q*w0+.007, .018), (q*w0-.007, .018))] for p, w0 in ((A, .042), (A*.5+K*.5, .027), (K, .013+(.008 if t < 0 else 0)))], ENAM)
        k.beam(A*.62+K*.38-V3(.032*s, 0, 0), A*.62+K*.38+V3(.032*s, 0, 0), .014*s, ENAM, h=.028*s); k.cyl(A-V3(.056*s, 0, 0), A+V3(.056*s, 0, 0), .012*s, STEEL, seg=8); k.box((0, sg*y0*.72, z), (.062*s, y0*.66, .046*s), ENAM)
    k.cyl(K-V3(.034*s, 0, 0), K+V3(.034*s, 0, 0), .013*s, STEEL, seg=8); bolt(k, K+V3(.034*s, 0, 0), (1, 0, 0), .017*s, .008*s)
def hose(k, pts, r=.0075, cls=HOSE, n=5):
    """smooth tube through control points (Catmull-Rom)"""
    P = [np.asarray(p, float) for p in pts]; P = [2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; q = []
    for i in range(1, len(P)-2):
        for t in np.arange(n)/n: a, b, c, d = P[i-1:i+3]; q.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    k.tube(q+[P[-2]], r, cls, 5)
def door_(k, z0, z1, x, w0, w1, bow, clips, s=1.):
    """skin with a stiffened inner pan, clamped to the leg"""
    n, m = 8, 5; G = lambda u, v, o: V3(x+bow*(1-(2*u-1)**2)+o+.03*s*(v > .99), (u-.5)*(w0+(w1-w0)*v), z0+(z1-z0)*v); U = np.linspace(0, 1, m); V = [0, .02]+list(np.linspace(.08, .92, n-2))+[.98, 1.]; V = [v for v in V if v < .995]+[.995]
    for o, cls, fl in ((.012*s, DOUT, 0), (0, DIN, 1)):
        P = [G(u, v, o) for v in V for u in U]; F_ = [(i*m+j, i*m+j+1, (i+1)*m+j+1, (i+1)*m+j) for i in range(len(V)-1) for j in range(m-1)]; nn = np.cross(P[F_[0][1]]-P[F_[0][0]], P[F_[0][3]]-P[F_[0][0]]); F_ = F_ if (nn[0] > 0) != bool(fl) else [f[::-1] for f in F_]; k.add(P, F_, cls, closed=False)
    ed = [(u, 0) for u in U]+[(1, v) for v in V[1:]]+[(u, .995) for u in U[::-1][1:]]+[(0, v) for v in V[::-1][1:-1]]
    for i in range(len(ed)): a, b = ed[i], ed[(i+1) % len(ed)]; q = [G(*a, 0), G(*b, 0), G(*b, .012*s), G(*a, .012*s)]; k.quad(q[::-1], DOUT)
    # pressed inner pan: raised frame and cross ribs
    for u in (.10, .90): k.loft([[G(u+du, v, -o) for du, o in ((-.045, 0), (-.03, .018*s), (.03, .018*s), (.045, 0))] for v in np.linspace(.04, .95, 7)], DIN)
    for v in np.linspace(.06, .93, clips+3): k.loft([[G(u, v+dv, -o) for dv, o in ((-.022, 0), (-.014, .018*s), (.014, .018*s), (.022, 0))] for u in np.linspace(.08, .92, 5)], DIN)
def geo_():
    k = Kit(); g = GEAR['main']; L, r, w, wx = g['L'], g['r'], g['w'], g['x']; k.unit('mleg'); leg_common(k, L, r, 1., .02, -1.02, -1.34)
    # forged gusset below the hinge, side brace lug, lower casting with the axle
    k.prism([(-.12, -.02), (.12, -.02), (.055, -.30), (-.055, -.30)], -.018, .018, ENAM, 'x'); k.box((-.075, 0, -.42), (.07, .05, .09), ENAM, .010); k.cyl((-.10, -.045, -.42), (-.10, .045, -.42), .022, STEEL, seg=12)
    k.lathe([(-.40, .064), (-.41, .071), (-.44, .071), (-.45, .064)], ENAM, 14);
    k.lathe([(-1.30, .043), (-1.30, .060), (-1.33, .064), (-1.36, .058), (-1.56, .056), (-1.62, .068), (-1.76, .066), (-1.79, .045), (-1.80, 0)], ENAM, 14); k.lathe([(-.06, 0), (-.058, .050), (0, .056), (.06, .050), (.085, .034)], ENAM, 14, (0, 0, -L), (-1, 0, 0)); k.lathe([(.05, .030), (-wx+.07, .026), (-wx+.075, 0)], STEEL, 10, (0, 0, -L), (-1, 0, 0)); k.lathe([(0, .040), (.010, .040), (.016, .022), (.022, .020), (.023, 0)], STEEL, 6, (.055, 0, -L), (1, 0, 0))
    scissors(k, -.96, -1.38, .075, .135, 1.)
    # brake: backing plate, drum, cylinders and bolts on the inner face of the wheel
    bx = wx+w/2; k.lathe([(-.055, .150), (-.02, .155), (.004, .150), (.010, .11), (.022, .075), (.024, 0)], BRAKE, 18, (bx-.012, 0, -L), (1, 0, 0)); [bolt(k, (bx+.004, .093*math.cos(a), -L+.093*math.sin(a)), (1, 0, 0), .008, .012) for a in np.arange(6)*math.pi/3]; [k.cyl((bx+.012, .055*q, -L+.112), (bx+.012, .015*q, -L+.128), .017, STEEL, seg=10) for q in (-1, 1)]; k.beam((bx+.012, .0, -L+.06), (-.02, 0, -L+.17), .035, ENAM, h=.02)
    # hydraulic line down the back with a flexible loop at the piston
    hose(k, [(.02, -.09, .03), (.018, -.085, -.10), (.015, -.070, -.25), (.012, -.069, -.60), (.010, -.073, -.92)], .0055, STEEL, 3); hose(k, [(.010, -.073, -.92), (.0, -.125, -1.04), (-.01, -.165, -1.18), (-.012, -.13, -1.33), (-.015, -.078, -1.44), (-.035, -.065, -1.54), (bx+.04, -.03, -1.585), (bx+.014, -.012, -1.575)], .0085, HOSE, 3); [k.cyl((.010, -.072, z), (.010, -.072, z-.028), .011, STEEL, seg=6) for z in (-.91, )]; [k.lathe([(z, .0600), (z-.004, .0635), (z-.018, .0635), (z-.022, .0600)], STEEL, 10) for z in (-.30, -.76)]; [k.box((.012, -.069, z-.011), (.028, .018, .018), STEEL) for z in (-.30, -.76)]
    k.lathe([(0, .012), (.025, .012), (.03, .007), (.04, .007), (.041, 0)], BRAKE, 8, (.045, .035, -.13), (.8, .6, 0)); k.box((.0, .062, -.52), (.05, .006, .08), STEEL)   # charging valve, data plate
    k.tube([(0, .062+.035*math.sin(a), -1.70-.035*math.cos(a)) for a in np.linspace(0, 2*math.pi, 11)][:-1], .007, STEEL, 4, close=True); k.prism([(-.02, -1.78), (.02, -1.78), (.012, -1.83), (-.012, -1.83)], -.02, .02, STEEL, 'y')
    for z in (-.30, -.70, -1.02+.12): k.beam((.055, 0, z-.035), (.128, 0, z-.035), .030, ENAM, h=.018); k.lathe([(-.022, .0665), (.022, .0665)], ENAM, 10, (0, 0, z-.035)); [bolt(k, (.122, q, z-.035), (1, 0, 0), .007, .008) for q in (-.02, .02)]
    k.unit('mwheel'); wheel_(k, r, w, 34, 6); k.unit('mdoor'); door_(k, -.10, -1.52, .128, .36, .46, .022, 3); [k.box((.124, 0, z-.035), (.014, .11, .07), DIN) for z in (-.30, -.70, -.90)]
    # nose leg: symmetrical fork
    g = GEAR['nose']; L, r, w = g['L'], g['r'], g['w']; k.unit('nleg'); leg_common(k, L, r, .92, .02, -.80, -1.10); k.prism([(-.10, -.02), (.10, -.02), (.05, -.26), (-.05, -.26)], -.016, .016, ENAM, 'x'); k.lathe([(-1.06, .040), (-1.06, .056), (-1.10, .060), (-1.17, .058), (-1.20, .046), (-1.205, 0)], ENAM, 14); k.lathe([(-.34, .056), (-.345, .066), (-.40, .066), (-.405, .056)], ENAM, 14); k.box((0, -.085, -.37), (.05, .07, .06), ENAM, .008); k.cyl((-.04, -.115, -.37), (.04, -.115, -.37), .018, STEEL, seg=12)
    for q in (-1, 1):
        k.loft([[V3(q*x+a*.5*tx, y+b*wy, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for x, y, z, tx, wy in ((.020, 0, -1.10, .05, .045), (.075, -.004, -1.165, .045, .048), (.112, -.010, -1.26, .030, .046), (.116, -.02, -1.42, .024, .040), (.116, -.0, -1.60, .026, .036), (.116, 0, -1.645, .024, .020))], ENAM); k.lathe([(0, .034), (.016, .034), (.02, .020), (.032, .020), (.033, 0)], STEEL, 6, (q*.128, 0, -L), (q, 0, 0)); [bolt(k, (q*.126, -.01, z), (q, 0, 0), .007, .006) for z in (-1.30, -1.36)]
    k.cyl((-.128, 0, -L), (.128, 0, -L), .018, STEEL, seg=12); scissors(k, -.745, -1.12, .068, .115, .92); k.cyl((-.075, -.05, -.70), (-.075, .12, -.70), .022, ENAM, seg=12); k.cyl((-.075, .12, -.70), (-.075, .17, -.70), .010, CHROME, seg=10); k.box((-.05, -.01, -.70), (.05, .05, .05), ENAM, .006)   # shimmy damper
    hose(k, [(.02, -.08, .02), (.012, -.066, -.20), (.012, -.063, -.68)], .005, STEEL, 3); k.lathe([(0, 0), (.01, .045), (.05, .058), (.055, .05)], STEEL, 14, (0, .075, -.55), (0, 1, 0)); k.lathe([(.050, .050), (.058, .03), (.06, 0)], CHROME, 14, (0, .075, -.55), (0, 1, 0)); k.beam((0, .05, -.55), (0, .08, -.55), .03, ENAM)   # taxi light
    for z in (-.25, -.62): k.beam((.05, 0, z), (.118, 0, z), .026, ENAM, h=.016); k.lathe([(-.018, .0605), (.018, .0605)], ENAM, 10, (0, 0, z)); [bolt(k, (.112, q, z), (1, 0, 0), .006, .008) for q in (-.018, .018)]
    k.unit('nwheel'); wheel_(k, r, w, 34, 6); k.unit('ndoor'); door_(k, -.09, -1.05, .118, .30, .34, .016, 2, .9); [k.box((.114, 0, z), (.012, .10, .06), DIN, .003) for z in (-.25, -.62)]
    # tail leg: short castoring fork
    g = GEAR['tail']; L, r, w = g['L'], g['r'], g['w']; k.unit('tleg'); s = .55; k.cyl((-.075, 0, 0), (.075, 0, 0), .026, ENAM, seg=14); [k.cyl((q*.075, 0, 0), (q*.088, 0, 0), .017, STEEL, seg=10) for q in (-1, 1)]; k.lathe([(.015, 0), (.01, .030), (-.05, .036), (-.17, .033), (-.175, .040), (-.20, .040), (-.205, .025)], ENAM, 12); k.cyl((0, 0, -.19), (0, 0, -.275), .024, CHROME, seg=14, caps=False); k.lathe([(-.262, .025), (-.262, .036), (-.30, .038), (-.325, .030), (-.33, 0)], ENAM, 12)
    for q in (-1, 1): k.loft([[V3(q*x+a*.5*tx, y+b*wy, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for x, y, z, tx, wy in ((.012, 0, -.285, .03, .028), (.045, 0, -.325, .024, .030), (.060, 0, -.38, .014, .026), (.060, 0, -.55, .014, .022), (.060, 0, -.575, .012, .012))], ENAM); k.lathe([(0, .017), (.009, .017), (.010, .010), (.018, .010), (.019, 0)], STEEL, 6, (q*.067, 0, -L), (q, 0, 0))
    k.cyl((-.066, 0, -L), (.066, 0, -L), .010, STEEL, seg=10); scissors(k, -.185, -.30, .040, .055, .5, -1); [bolt(k, (.041*math.cos(a), .041*math.sin(a), -.188), (math.cos(a), math.sin(a), 0), .005, .004) for a in np.arange(6)*math.pi/3]; k.beam((.03, 0, -.12), (.082, 0, -.12), .018, ENAM, h=.012); k.lathe([(-.012, .0385), (.012, .0385)], ENAM, 14, (0, 0, -.12))
    k.unit('twheel'); wheel_(k, r, w, 24, 5, .50); k.unit('tdoor'); door_(k, -.03, -.36, .082, .13, .15, .008, 1, .5)
    D = dict(gear=unwrap_group('gear', k)); pickle.dump(D, open(WK+'/gear.pkl', 'wb')); [print(n, sum(len(D['gear'][u][0]) for u in UNITS if u[0] == n[0])) for n in GEAR]
def parts(): return [(n, [(u, n[0]+u, T(GEAR[n]['x'], 0, -GEAR[n]['L']) if u == 'wheel' else np.eye(4)) for u in ('leg', 'wheel', 'door')]) for n in GEAR]
def ao_():
    from lib import reset
    reset(); D = pickle.load(open(WK+'/gear.pkl', 'rb'))['gear']; Vv, Uu = [], []
    for i, (n, ps) in enumerate(parts()):
        for u, key, M in ps: s = D[key]; Vv.append(moved(s, T(i*5., 0, 0)@M)[0]); Uu.append(s[1])
    ao_bake(soup_obj('gear', np.concatenate(Vv), np.concatenate(Uu)), 2048, 2048, .16, 24, WK+'/ao_gear.npy')
def paint_():
    C.pt(); from paint import fbm, noise, Paint, text; import cv2
    D = pickle.load(open(WK+'/gear.pkl', 'rb'))['gear']; q = [D[u] for u in UNITS]; V_, U_, N_, P_ = [np.concatenate([s[i] for s in q]) for i in range(4)]; un = np.concatenate([np.full(len(s[0]), i, np.int16) for i, s in enumerate(q)]); r = raster(V_, U_, N_, dict(part=P_.astype(np.int16), unit=un), ATL); a = cv2.resize(np.load(WK+'/ao_gear.npy').astype(F), (ATL, ATL), interpolation=cv2.INTER_LINEAR)
    p = Paint(dict(pos=r['pos'], nrm=r['nrm'], ao=a[..., None], part=r['part'][..., None], color=np.full((ATL, ATL, 3), .5, F)), ATL); p.unit = r['unit'][r['q']]; p.q = r['q']; log('gear texel mm', p.px*1000, 'fill', r['q'].mean()); P = p.P; x, y, z = P[:, 0], P[:, 1], P[:, 2]; k = p.part; Q = (P+p.unit[:, None]*A3(3.1, 1.7, 2.3)).astype(F); n = fbm(Q, 6., 4, 1); m = fbm(Q, 28., 4, 2); fi = noise(Q, 240., 3)*.5+noise(Q, 520., 4)*.5; st = fbm((Q*A3(1, 1, .07)).astype(F), 60., 3, 5); alb = p.alb
    COL = {ENAM: ((.545, .565, .56), .42, 0), CHROME: ((.80, .80, .79), .10, 1.), STEEL: ((.48, .47, .45), .36, .9), TYRE: ((.062, .062, .062), .86, 0), HUB: ((.56, .575, .575), .40, .25), BRAKE: ((.17, .17, .172), .55, .5), HOSE: ((.045, .045, .047), .62, 0), DOUT: ((.62, .63, .63), .36, .15), DIN: ((.43, .455, .24), .58, 0), DARKR: ((.03, .03, .03), .9, 0)}
    for c, (col, ro, me) in COL.items(): g = k == c; alb[g] = (A3(*col)*(1+.09*(n-.5)+.05*(m-.5)+.03*(fi-.5))[:, None])[g]; p.rough[g] = (ro+(.10*(m-.5)+.05*(fi-.5))*(c != CHROME)+.05*(c == CHROME)*(m-.5))[g]; p.metal[g] = me
    p.h += (k == ENAM)*.00016*(m-.5)*2+(k == BRAKE)*.0002*(fi-.5)
    # tyres: tread blocks between the grooves, side wall rings and raised lettering, dust
    for i, nm in ((1, 'main'), (4, 'nose'), (7, 'tail')):
        g = GEAR[nm]; r0, w = g['r'], g['w']; ty = (p.unit == i) & (k == TYRE); rr = np.hypot(y, z); an = np.arctan2(y, z); s = r0/.38; tr = ty & (rr > r0*.955); nb = int(74*s+8); ph = an/(2*math.pi)*nb; ax = np.abs(x)/(w/2); cg = tr & ((ax < .045) | (np.abs(ax-.365) < .035)); p.h[cg] -= .002*s; alb[cg] = (.03, .03, .03); zig = np.mod(ph+.55*np.abs(np.mod(x/(w*.20), 1)*2-1), 1); gr = tr & (ax > .06) & (ax < .74) & (zig < .20); p.h[gr] -= .0022*s; alb[gr] = (.030, .030, .030); sip = tr & (ax < .74) & (np.abs(zig-.60) < .035); p.h[sip] -= .0010*s; alb[sip] *= .6
        sw = ty & (rr < r0*.93); rb = np.exp(-((rr-r0*.86)/(.0016))**2)+np.exp(-((rr-r0*.68)/(.0014))**2); p.h += sw*rb*.0009; rd = sw & (rr > r0*.875) & (rr < r0*.925); p.h += rd*.0007*(np.mod(an*150, 1) < .5)
        for t_, a0 in (('AERO  30 x 7.7  10 PLY', 0.), ('NYLON  47-1186', math.pi)):
            im = text(t_, (1, 1, 1), 120)[..., 3]; hh = .036*s; ln = hh*im.shape[1]/im.shape[0]; rm_ = r0*.775; da = (np.mod(an-a0+math.pi, 2*math.pi)-math.pi)*np.sign(x); u = da*rm_/ln+.5; v = .5-(rr-rm_)/hh; o = sw & (u > 0) & (u < 1) & (v > 0) & (v < 1); l = im[(v[o]*(im.shape[0]-1)).astype(int), (u[o]*(im.shape[1]-1)).astype(int)]; p.h[o] += .0009*l; alb[o] += (.028*l)[:, None]
        cr = tr & (ax < .7); p.mix((.115, .110, .102), cr*(.45+.4*ss(.4, .65, m))*~gr); p.rough[cr] += .05; p.mix((.24, .205, .16), ty*ss(.45, .75, n*.7+m*.3)*(.22+.35*gr)); p.mix((.022, .022, .022), tr*ss(.62, .72, fbm((Q*A3(1, .4, .4)).astype(F), 40., 3, 9))*.4)
        hu = (p.unit == i) & (k == HUB); p.mix((.12, .10, .085), hu*np.clip(ss(.8, .25, p.ao)*.55+ss(.55, .75, m)*.35*ss(.3, .6, n), 0, .75)); p.mix((.58, .07, .05), hu*np.exp(-((an-2.2)/(.022/r0*.5))**2)*(rr > r0*.50)*.0)
        sl = (p.unit == i) & (np.abs(np.mod(an-1.1+math.pi, 2*math.pi)-math.pi)*rr < .008*s) & (rr > r0*.53) & (rr < r0*.66); alb[sl] = (.60, .08, .05); p.rough[sl] = .5   # creep mark across rim and tyre
    # oil on the piston, streaks under the gland, dirt in corners, chipped enamel
    c = k == CHROME; p.mix((.42, .37, .28), c*ss(.60, .78, st)*.35); p.rough += c*ss(.55, .75, st)*.10; e = np.isin(k, (ENAM, HUB, DOUT, DIN)); rm = p.rim(.0045); ch = e*ss(.86, 1.05, rm*.62+.55*ss(.42, .72, m)+.08*(fi-.5)); p.mix((.52, .515, .50), ch*.85); p.metal += (.85-p.metal)*ch*.8; p.rough += (.36-p.rough)*ch; p.h -= ch*.00008
    d = np.clip((1-p.ao)*(.5+.9*ss(.3, .65, m)), 0, .8)*np.isin(k, (ENAM, HUB, STEEL, BRAKE, DIN)); p.mix((.13, .115, .098), d*.72); p.rough += (.8-p.rough)*d*.6; p.metal *= 1-d*.5
    lg = np.isin(p.unit, (0, 3, 6)); p.mix((.085, .070, .055), lg*(k == ENAM)*ss(.60, .78, st)*ss(.35, .6, n)*.55); low = lg*(k == ENAM); zl = np.where(p.unit == 0, -1.30, np.where(p.unit == 3, -1.06, -.28)); p.mix((.27, .235, .185), low*ss(zl+.05, zl-.35, z)*ss(.38, .62, m)*.45)
    # stencils, data plate, servicing stripe
    def dec(t_, c_, u, v, sz, mask, col=(.10, .10, .10)): im = text(t_, col, 120); p.decal(im, c_, u, v, (sz*im.shape[1]/im.shape[0], sz), mask, .85*(1-ss(.6, .72, m)*.6))
    ml = (p.unit == 0) & (k == ENAM); dec('HYD OIL MIL-5606', (.06, 0, -.80), (0, 0, 1), (0, -1, 0), .016, ml & (p.N[:, 0] > .4) & (np.abs(y) < .04)); dec('INFLATE 48 PSI', (0, .06, -.70), (0, 0, 1), (1, 0, 0), .014, ml & (p.N[:, 1] > .4)); pl = (p.unit == 0) & (k == STEEL) & (np.abs(z+.52) < .042) & (y > .055); alb[pl] = (.10, .10, .11); dec('P/N 47-3310', (0, .065, -.505), (-1, 0, 0), (0, 0, 1), .010, pl, (.7, .7, .68)); dec('SER 0118', (0, .065, -.53), (-1, 0, 0), (0, 0, 1), .010, pl, (.7, .7, .68)); rg = ml & (np.abs(z+1.03+.02) < .010); 
    for i, z0, z1, xx in ((2, -.10, -1.52, .13), (5, -.09, -1.05, .12), (8, -.03, -.36, .08)):
        o = (p.unit == i) & (k == DOUT); L = z0-z1; ln = np.zeros(len(x), F)
        for f in (.03, .34, .66, .97): ln = np.maximum(ln, np.exp(-((z-(z0-L*f))/.0016)**2))
        hw = (.18, .15, .065)[i//3]; rv = np.zeros(len(x), F); s = (1, .9, .5)[i//3]
        for f in (.03, .34, .66, .97): q_ = np.hypot(z-(z0-L*f)+.014*s, (np.mod(y/(.024*s), 1)-.5)*.024*s); rv = np.maximum(rv, np.exp(-(q_/(.0034*s))**4))
        for e_ in (-1, 1): q_ = np.hypot(np.abs(y)-hw*.86, (np.mod(z/(.026*s), 1)-.5)*.026*s); rv = np.maximum(rv, np.exp(-(q_/(.0034*s))**4))
        p.mix((.25, .25, .25), o*ln*.7); p.h -= o*ln*.0006; p.h += o*rv*.00035; ring = o*rv*(1-rv)*4; p.mix((.32, .32, .31), np.clip(ring, 0, 1)*.5); p.mix((.17, .15, .13), o*ss(.52, .72, st)*ss(z0-.2*L, z1, z)*.4); ins = (p.unit == i) & (k == DIN); hl = ins*(np.exp(-(np.abs(np.hypot(y, (np.mod((z-z0)/(L/5), 1)-.5)*L/5)-.035*s)/.004)**2)); p.h += hl*.0008; p.mix((.20, .21, .11), hl*.4)
    dec('NO STEP', (.14, 0, -.42), (0, 1, 0), (0, 0, 1), .030, (p.unit == 2) & (k == DOUT), (.45, .07, .05))
    finish(p, 'gear', 1., .35, orm_half=False, size=2048)
def export_():
    D = pickle.load(open(WK+'/gear.pkl', 'rb'))['gear']; os.environ.setdefault('QC', '88')
    for n, ps in parts():
        g = webp_glb(); m = g.material('podvozek', albedo=WK+'/gear_col.png', normal=WK+'/gear_nrm.png', orm=WK+'/gear_orm.png', metal=1.); mk = lambda key: g.mesh(key, [(*D[key][:3], m)], node=False); lg = g.node('Leg', mk(n[0]+'leg')); g.node('Wheel', mk(n[0]+'wheel'), (GEAR[n]['x'], 0, -GEAR[n]['L']), lg); g.node('Door', mk(n[0]+'door'), None, lg); g.save(OUT+f'/gear_{n}.glb')
if __name__ == '__main__':
    for a in sys.argv[1:] or ['geo', 'ao', 'paint', 'export']: log('stage', a); dict(geo=geo_, ao=ao_, paint=paint_, export=export_)[a]()
