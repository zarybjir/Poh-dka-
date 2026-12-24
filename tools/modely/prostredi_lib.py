"""Stavebnice pro prostředí a předměty: díly se skládají ve světových souřadnicích, na konci se sloučí podle uzlů,
dopočítají se vyhlazené normály a do barvy vrcholů se zapeče zastínění koutů."""
import math, random
import numpy as np
import bpy, bmesh
from mathutils import Matrix, Vector, noise, Euler
from mathutils.bvhtree import BVHTree
import lib
from lib import ball, box, lathe, tube, curve, wobble, flat_shape, merge, move, blend, lin
pi = math.pi; TAU = 2*pi
def rnd(s): return random.Random(s)
def lerp(a, b, t): return a+(b-a)*t
def mix(a, b, t): return [x+(y-x)*t for x, y in zip(a, b)]
def P(r, a, z=0): return Vector((r*math.cos(a), r*math.sin(a), z))

class Model:
    def __init__(s): s.parts = []; s.nodes = {"": (Vector((0, 0, 0)), None, None)}; s.seed = 1
    def uzel(s, name, loc=(0, 0, 0), parent=None, rot=None):
        """Pohyblivý uzel s počátkem v kloubu (světové souřadnice)."""
        s.nodes[name] = (Vector(loc), parent, rot); return name
    def p(s, bm, m="hladka", c="#ffffff", c2=None, u="", var=0., shade=None, nrm=None, ang=52, sh=.30, ao=1., zr=None, cn=.05):
        """Přidá díl. c dole, c2 nahoře (přechod), var náhodný odstín kusu, sh síla ztmavení spodku, nrm(co, no) vlastní normála."""
        bm.normal_update(); bm.verts.index_update(); bm.verts.ensure_lookup_table(); s.seed += 1; R = rnd(s.seed)
        V = np.array([v.co[:] for v in bm.verts]); N = np.array([v.normal[:] for v in bm.verts]); F = [[v.index for v in f.verts] for f in bm.faces]; bm.free()
        if not len(V): return
        z0, z1 = zr or (V[:, 2].min(), V[:, 2].max()); t = np.clip((V[:, 2]-z0)/max(z1-z0, 1e-6), 0, 1)[:, None]
        if shade: C = np.array([(lin(q) if isinstance(q, str) else ([x*q for x in lin(c)[:3]]+[1] if isinstance(q, (int, float)) else list(q)+[1]))[:3] for q in (shade(Vector(v), Vector(n)) for v, n in zip(V, N))])
        else: C = np.array(lin(c)[:3])*(1-t) + np.array(lin(c2 or c)[:3])*t
        k = (1-sh) + sh*t; C = C*k*(np.array([.90, .88, 1.04])*(1-k)*2.2 + np.array([1., 1., 1.])*(1-(1-k)*2.2) if sh else 1)
        if cn: C = C*(1+cn*np.array([noise.noise(Vector(v)*2.3+Vector((s.seed, 0, 0))) for v in V]))[:, None]*(1+.05*np.clip(N[:, 2:3], -1, 1))
        if var: C = C*(1+R.uniform(-var, var))*np.array([1+R.uniform(-var, var)*.35, 1, 1+R.uniform(-var, var)*.5])
        s.parts.append(dict(V=V, F=F, C=np.clip(C, 0, 1.2), m=m, u=u, nrm=nrm, ang=ang, ao=ao, NO=[nrm(Vector(v), Vector(n)) for v, n in zip(V, N)] if nrm else None))
    def deform(s, f, u=None):
        """Prožene body funkcí f(Vector)->Vector (křivení staveb). u=None všechny uzly."""
        for q in s.parts:
            if u is None or q["u"] in u: q["V"] = np.array([f(Vector(v))[:] for v in q["V"]])
        if u is None: s.nodes = {k: ((Vector(f(l)), p, r) if k else (l, p, r)) for k, (l, p, r) in s.nodes.items()}
    def tris(s): return sum(len(f)-2 for q in s.parts for f in q["F"])
    def _normals(s, q):
        V, F = q["V"], q["F"]; fn = []; fa = []
        for f in F:
            a = V[f]; n = np.zeros(3)
            for i in range(1, len(f)-1): n += np.cross(a[i]-a[0], a[i+1]-a[0])
            l = np.linalg.norm(n); fn.append(n/l if l > 1e-12 else np.array([0, 0, 1.])); fa.append(l)
        if q["NO"]: return [[q["NO"][i][:] for i in f] for f in F], fn
        fn = np.array(fn); fa = np.array(fa); L = [[] for _ in V]
        for i, f in enumerate(F):
            for v in f: L[v].append(i)
        cs = math.cos(math.radians(q["ang"])); o = []; cache = {}
        for i, f in enumerate(F):
            r = []
            for v in f:
                l = L[v]; d = fn[l] @ fn[i] > cs; n = (fn[l]*(fa[l]*d)[:, None]).sum(0); k = np.linalg.norm(n); r.append(n/k if k > 1e-12 else fn[i])
            o.append(r)
        return o, fn
    def hotovo(s, ao=.55, dosah=.5, zem=True, paprsku=20):
        """Sestaví objekty. ao = síla zapečeného zastínění, dosah v metrech."""
        AV = []; AF = []; k = 0; ns = [s._normals(q)[0] for q in s.parts]
        for q in s.parts: AV += [tuple(v) for v in q["V"]]; AF += [[i+k for i in f] for f in q["F"]]; k += len(q["V"])
        if zem:
            z = min(v[2] for v in AV); b = max(max(abs(v[0]), abs(v[1])) for v in AV)*2+1
            if z > -.05: AV += [(-b, -b, 0), (b, -b, 0), (b, b, 0), (-b, b, 0)]; AF.append([k, k+1, k+2, k+3])
        T = BVHTree.FromPolygons(AV, AF) if ao else None
        D = []; R = rnd(3)
        for i in range(paprsku): zz = 1-(i+.5)/paprsku*.92; a = i*2.39996; r = math.sqrt(1-zz*zz); D.append(Vector((r*math.cos(a), r*math.sin(a), zz)))
        by = {}
        for q, no in zip(s.parts, ns): by.setdefault(q["u"], []).append((q, no))
        obs = {}
        for u, (loc, par, rot) in s.nodes.items():
            if u not in by:
                if u: obs[u] = lib.empty(u)
                continue
            V = []; F = []; NL = []; CL = []; MI = []; ms = []; k = 0
            for q, no in by[u]:
                if q["m"] not in ms: ms.append(q["m"])
                mi = ms.index(q["m"]); cache = {}
                for f, nn in zip(q["F"], no):
                    F.append([i+k for i in f]); MI.append(mi)
                    for i, n in zip(f, nn):
                        n = Vector(n); NL.append(n[:]); w = 1.
                        if ao and q["ao"]:
                            key = (i, round(n.x, 1), round(n.y, 1), round(n.z, 1)); w = cache.get(key)
                            if w is None:
                                rm = Vector((0, 0, 1)).rotation_difference(n).to_matrix(); o = Vector(q["V"][i])+n*.012; w = 0.
                                for d in D:
                                    h = T.ray_cast(o, rm @ d, dosah)[3]
                                    w += 1. if h is None else min(1., h/dosah)**.7
                                w = w/len(D); w = 1-ao*q["ao"]*(1-w); cache[key] = w
                        c = q["C"][i]; CL.append([c[0]*w**1.05, c[1]*w**1.15, c[2]*w**.92, 1.])
                V += [v-np.array(loc) for v in q["V"]]; k += len(q["V"])
            me = bpy.data.meshes.new(u or "sit")
            if rot is not None: ri = rot.to_matrix().inverted(); V = [ri @ Vector(v) for v in V]; NL = [(ri @ Vector(n))[:] for n in NL]
            me.from_pydata([tuple(v) for v in V], [], F)
            for m in ms: me.materials.append(lib.mat(m))
            me.polygons.foreach_set("material_index", MI); me.polygons.foreach_set("use_smooth", [True]*len(F))
            at = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); at.data.foreach_set("color", np.array(CL, dtype=np.float32).ravel())
            me.color_attributes.active_color_name = "Col"; me.color_attributes.render_color_index = 0
            me.normals_split_custom_set(NL)
            o = bpy.data.objects.new(u or "sit", me); bpy.context.scene.collection.objects.link(o); obs[u] = o
        for u, (loc, par, rot) in s.nodes.items():
            if u in obs and u:
                o = obs[u]; o.location = loc - (s.nodes[par][0] if par else Vector())
                if par: o.parent = obs[par]
                if rot is not None: o.rotation_mode = "QUATERNION"; o.rotation_quaternion = rot.to_quaternion()
        print("   trojúhelníků", s.tris(), "uzly", [u for u in s.nodes if u], flush=True)

# ---------- tvary ----------
def polstar(s=(1, 1, 1), loc=(0, 0, 0), r=.08, n=3, puff=0.):
    """Nafouklý kvádr se zaoblenými hranami. n = dílků na osu (3 a víc), puff = vyboulení stěn."""
    if isinstance(n, int): n = (n, n, n)
    if isinstance(puff, (int, float)): puff = (puff,)*3
    ax = []
    for i in range(3):
        h = s[i]/2; q = min(r, h*.98); ax.append([-h] + list(np.linspace(-(h-q), h-q, n[i]-1)) + [h])
    bm = bmesh.new(); D = {}; inn = [max(s[i]/2-r, s[i]/2*.02) for i in range(3)]
    def vt(I):
        if I in D: return D[I]
        p = [ax[i][I[i]] for i in range(3)]; q = [max(-inn[i], min(inn[i], p[i])) for i in range(3)]; d = [p[i]-q[i] for i in range(3)]; l = math.sqrt(sum(x*x for x in d)); w = [1-(p[i]/(s[i]/2))**2 for i in range(3)]
        if l > 1e-9:
            rr = [min(r, s[i]/2*.98) for i in range(3)]; p = [q[i]+d[i]/l*rr[i] for i in range(3)]
        for i in range(3):
            if I[i] in (0, n[i]): j, k = (i+1) % 3, (i+2) % 3; p[i] += (1 if I[i] else -1)*puff[i]*w[j]*w[k]
        D[I] = bm.verts.new([p[i]+loc[i] for i in range(3)]); return D[I]
    for a in range(3):
        b, c = (a+1) % 3, (a+2) % 3
        for e in (0, n[a]):
            for i in range(n[b]):
                for j in range(n[c]):
                    q = []
                    for x, y in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        I = [0]*3; I[a] = e; I[b] = i+x; I[c] = j+y; q.append(vt(tuple(I)))
                    bm.faces.new(q if e else q[::-1])
    return bm
def fn(bm, f):
    for v in bm.verts: v.co = f(v.co.copy())
    return bm
def prkno(s, loc=(0, 0, 0), r=.03, seed=0, rot=(0, 0, 0), n=None, amp=.012, puff=.0):
    """Mírně křivé prkno; nejdelší osa dostane víc dílků."""
    m = max(range(3), key=lambda i: s[i]); n = n or tuple(4 if i == m else 3 for i in range(3)); R = rnd(seed*17+5); ph = R.uniform(0, 9); q = R.uniform(-1, 1)
    b = polstar(s, (0, 0, 0), r, n, puff)
    def f(c):
        t = c[m]/s[m]; j = (m+1) % 3; k = (m+2) % 3
        c[j] += amp*math.sin(t*4+ph); c[k] += amp*q*math.cos(t*3+ph); g = 1+.06*math.sin(t*5+ph)*q; c[j] *= g; return c
    return move(fn(b, f), loc, rot)
def lat(s, loc=(0, 0, 0), r=.025, rot=(0, 0, 0)):
    """Úsporné prkno/hranol: 44 trojúhelníků."""
    return move(box(s, (0, 0, 0), min(r, min(s)*.45), 1), loc, rot)
def kamen(r=(.5, .5, .4), loc=(0, 0, 0), seed=0, sub=2, rezu=9, rot=None, hl=.86):
    """Osekaný balvan: koule seříznutá náhodnými rovinami, hrany zůstanou měkké."""
    if isinstance(r, (int, float)): r = (r, r, r)
    R = rnd(seed*31+7); b = ball(1, sub=sub); PL = []
    for i in range(rezu):
        z = R.uniform(-.5, 1); a = i*2.4+R.uniform(-.5, .5); q = math.sqrt(max(0, 1-z*z)); PL.append((Vector((q*math.cos(a), q*math.sin(a), z)), R.uniform(hl-.12, hl+.06)))
    for v in b.verts:
        for n, d in PL:
            e = v.co.dot(n)-d
            if e > 0: v.co -= n*e*.92
        v.co *= 1+.05*noise.noise(v.co*1.7+Vector((seed, 0, 0)))
    b.transform(Matrix.Translation(loc) @ Euler(rot or (0, 0, R.uniform(0, 6))).to_matrix().to_4x4() @ Matrix.Diagonal((*r, 1))); return b
def list_tvar(L=1., W=.5, th=.03, n=6, pos=0., prohnuti=.15, ohyb=.0, zub=0., spic=1.):
    """Plný list podél +X od počátku (řapík), vypouklý, se středovým žebrem. prohnuti = klenutí napříč, ohyb = pokles špičky."""
    bm = bmesh.new(); T = []; B = []; q = 2
    for i in range(n+1):
        t = i/n; w = W/2*(math.sin(pi*min(1, t**.75*1.0))**.8 if 0 < t < 1 else 0); w = max(w, .004)
        if zub and 0 < i < n: w *= 1+(zub if i % 2 else -zub)
        row = []; rob = []
        for j in range(-q, q+1):
            y = j/q; h = -prohnuti*W*(y*y) + (.0 if j else -.02*W*4*0) + .04*W*(1-abs(y))*0
            crease = -.05*W if j == 0 else 0; z = h + crease - ohyb*L*t*t + .10*L*math.sin(pi*t)*(.5)
            row.append(bm.verts.new((L*t, w*y, z+pos))); e = th*(1-.75*abs(y))
            rob.append(bm.verts.new((L*t, w*y*.97, z+pos-e)))
        T.append(row); B.append(rob)
    for i in range(n):
        for j in range(2*q):
            bm.faces.new([T[i][j], T[i+1][j], T[i+1][j+1], T[i][j+1]]); bm.faces.new([B[i][j+1], B[i+1][j+1], B[i+1][j], B[i][j]])
        bm.faces.new([B[i][0], B[i+1][0], T[i+1][0], T[i][0]]); bm.faces.new([T[i][-1], T[i+1][-1], B[i+1][-1], B[i][-1]])
    bm.faces.new(T[0][::-1]+B[0]); bm.faces.new(T[-1]+B[-1][::-1])
    return bm
def stebla(n, R0, h, w=.05, seed=0, seg=2, sklon=.35, rozptyl=.5, hv=.35):
    """Trs stébel: trojboká ohnutá stébla. Vrací bmesh."""
    r = rnd(seed); bm = bmesh.new()
    for i in range(n):
        a = i*2.39996+r.uniform(-.3, .3); q = R0*math.sqrt((i+.5)/n); b = Vector((q*math.cos(a), q*math.sin(a), -.02)); d = Vector((math.cos(a), math.sin(a), 0)).lerp(Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0)), rozptyl); H = h*r.uniform(1-hv, 1+hv*.5); W = w*r.uniform(.8, 1.2); sk = sklon*(.3+q/R0)*r.uniform(.6, 1.3)
        side = Vector((-d.y, d.x, 0)); side = side.normalized() if side.length > .01 else Vector((1, 0, 0)); fr = d.normalized() if d.length > .01 else Vector((0, 1, 0)); rows = []
        for k in range(seg):
            t = k/seg; c = b + Vector((0, 0, H*t*(1-.15*sk*t))) + d*sk*H*t*t*1.2; ww = W*(1-.45*t)*(1.15 if k else .8)
            rows.append([bm.verts.new(c+side*ww/2), bm.verts.new(c+fr*ww*.35), bm.verts.new(c-side*ww/2)])
        tip = bm.verts.new(b + Vector((0, 0, H*(1-.15*sk))) + d*sk*H*1.2)
        for A, B in zip(rows, rows[1:]):
            for j in range(3): bm.faces.new([A[j], A[(j+1) % 3], B[(j+1) % 3], B[j]])
        for j in range(3): bm.faces.new([rows[-1][j], rows[-1][(j+1) % 3], tip])
    return bm
def up(k=.8):
    """Normála převážně nahoru (tráva, květy): trs je pak stejně světlý jako zem."""
    return lambda co, no: (Vector((0, 0, 1))*k+no*(1-k)).normalized()
def od(stred, k=1., z=.25):
    """Normály od středu chuchvalce, trochu nahoru."""
    c = Vector(stred)
    return lambda co, no: ((co-c).normalized()*k+no*(1-k)+Vector((0, 0, z))).normalized()
def kapky_dolu(R, z, n, seed=0, r=(.03, .055), d=(.06, .22), tl=1.):
    """Prstenec stékající polevy/barvy: vlnitý okraj z kapek kolem kruhu poloměru R ve výšce z."""
    q = rnd(seed); o = []
    for i in range(n):
        a = TAU*i/n+q.uniform(-.1, .1); w = q.uniform(*r); L = q.uniform(*d); o.append(tube([P(R, a, z+w*.3), P(R*tl, a, z-L*.6), P(R*tl, a, z-L)], [w*.9, w*.75, w*1.05], 6)); o.append(ball((w*1.05, w*1.05, w*1.15), P(R*tl, a, z-L), 1))
    return merge(*o)
def spirala(R, th, ot=2.2, n=40, seg=6, z=0):
    """Placatá spirála v rovině XZ (lízátko, šnek)."""
    return tube([(R*(1-t*.93)*math.cos(t*ot*TAU), 0, R*(1-t*.93)*math.sin(t*ot*TAU)+z) for t in np.linspace(0, 1, n)], [th*(1-.35*t) for t in np.linspace(0, 1, n)], seg)
def hvezda(R=.3, r=.15, n=5, th=.12, bev=.03, z=0, seg=2):
    return flat_shape([((R if i % 2 == 0 else r)*math.sin(pi*i/n), (R if i % 2 == 0 else r)*math.cos(pi*i/n)+z) for i in range(2*n)], th, bev, seg)
def nafouk_obrys(pts, th=.2, kroku=3, ok=.82):
    """Baculatý tvar z obrysu v rovině XZ (střed uvnitř): vrstvy se zmenšují a zvedají jako polštář."""
    bm = bmesh.new(); n = len(pts); c = (sum(p[0] for p in pts)/n, sum(p[1] for p in pts)/n); rings = {}
    def ring(sd, k):
        t = k/kroku; q = 1-(1-ok)*0-t*.82 if k else 1; y = th/2*math.sqrt(max(0, 1-(1-t)**2)) if k else 0
        return [bm.verts.new((c[0]+(x-c[0])*q, -sd*y, c[1]+(z-c[1])*q)) for x, z in pts]
    mid = ring(1, 0)
    for sd in (1, -1):
        A = mid
        for k in range(1, kroku+1):
            B = ring(sd, k)
            for i in range(n):
                j = (i+1) % n; bm.faces.new([A[i], A[j], B[j], B[i]] if sd > 0 else [A[j], A[i], B[i], B[j]])
            A = B
        o = bm.verts.new((c[0], -sd*th/2*1.0, c[1]))
        for i in range(n): bm.faces.new([A[i], A[(i+1) % n], o] if sd > 0 else [A[(i+1) % n], A[i], o])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return bm
def retez(p0, p1, prohnuti=.1, n=8):
    a, b = Vector(p0), Vector(p1); return [a.lerp(b, t)-Vector((0, 0, prohnuti*4*t*(1-t))) for t in np.linspace(0, 1, n)]
def natoc(bm, stred, rot):
    """Otočí kolem bodu."""
    c = Vector(stred); bm.transform(Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Translation(-c)); return bm
def smer(bm, d, loc=(0, 0, 0), nahoru="Z"):
    """Natočí tvar tak, aby jeho +Z mířilo ve směru d, a posune."""
    q = Vector((0, 0, 1)).rotation_difference(Vector(d).normalized()); bm.transform(Matrix.Translation(loc) @ q.to_matrix().to_4x4()); return bm
def kolem(bm_fn, n, R=0, faze=0):
    """n kopií kolem osy Z; bm_fn(i) vrací bmesh umístěný na +X."""
    return merge(*[move(bm_fn(i), (0, 0, 0), (0, 0, faze+TAU*i/n)) for i in range(n)])
def kamenny_kruh(R, h, n, th=.18, z=0, seed=0, r=.05, var=.0, puff=.02, faze=0, d=(3, 3, 3)):
    """Věnec z tesaných kamenů (obloukové kvádry)."""
    q = rnd(seed); o = []
    for i in range(n):
        a = TAU/n; g = a*.93; hh = h*q.uniform(.95, 1.06); b = polstar((th*q.uniform(.95, 1.08), 1, hh), (0, 0, hh/2), r, d, (puff, 0, puff)); f0 = faze+i*a
        def f(c, f0=f0, g=g): t = c.y*g+f0; return P(R+c.x, t, c.z+z)
        o.append(fn(b, f))
    return o
def main(reg):
    import sys
    for n in sys.argv[1:] or list(reg): lib.reset(); reg[n](); lib.export(n)
def obrys(pts, n=4):
    """Uzavřená hladká křivka v rovině (x, z)."""
    k = len(pts); o = []
    for i in range(k):
        a, b, c, d = [np.array(pts[(i+j) % k], float) for j in (-1, 0, 1, 2)]
        for t in np.linspace(0, 1, n, False): o.append(tuple(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)))
    return o
def srdce(s=.3, n=18):
    return [(s*.062*16*math.sin(t)**3, s*.062*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))) for t in np.linspace(0, TAU, n*2, False)]
def velky_list(L=1.3, W=1.1, th=.07, n=20, zarez=.16, lem=.05, prsteny=(.45, .85, 1.), vlna=.02, seed=0):
    """Nášlapný list v rovině XY, řapík na -X straně, povrch z=0 (okraj se zvedá o lem). Vrací (list, žilky)."""
    bm = bmesh.new(); T = []; B = []; q = rnd(seed); ph = q.uniform(0, 6)
    def rr(a):   # tvar srdčitého listu: špička na +X, zářez u řapíku na -X
        c, s = math.cos(a), math.sin(a); k = 1-zarez*max(0, -c)**14*2.2+.10*max(0, c)**6; return Vector((c*L/2*k, s*W/2*(1+.12*(-c)), 0))
    for i in range(n):
        a = TAU*i/n; p = rr(a); T.append([bm.verts.new((p.x*k, p.y*k, (lem+vlna*math.sin(a*5+ph))*max(0, (k-.6)/.4)**2)) for k in prsteny]); B.append([bm.verts.new((p.x*k*.97, p.y*k*.97, T[-1][j].co.z-th*(1.2-.75*k))) for j, k in enumerate(prsteny)])
    ct = bm.verts.new((0, 0, 0)); cb = bm.verts.new((0, 0, -th*1.3)); m = len(prsteny)
    for i in range(n):
        j = (i+1) % n; bm.faces.new([ct, T[i][0], T[j][0]]); bm.faces.new([cb, B[j][0], B[i][0]])
        for k in range(m-1): bm.faces.new([T[i][k], T[i][k+1], T[j][k+1], T[j][k]]); bm.faces.new([B[i][k], B[j][k], B[j][k+1], B[i][k+1]])
        bm.faces.new([T[i][-1], B[i][-1], B[j][-1], T[j][-1]])
    z = [tube([(-L*.45, 0, .005), (0, 0, .012), (L*.42, 0, .012)], [.03, .024, .008], 4)]
    for s in (-1, 1):
        for x0, x1, y in ((-.25, .02, .36), (-.02, .24, .32), (.18, .36, .18)): z.append(tube([(x0*L, 0, .008), ((x0+x1)/2*L, s*y*W*.55, .012), (x1*L, s*y*W, .012)], [.018, .014, .005], 4))
    return bm, merge(*z)
def plamen_tvar(h=.6, r=.2, seed=0, jazyky=3):
    """Plamen: hlavní jazyk a menší kolem, stočené špičky."""
    q = rnd(seed); o = []
    def jazyk(h, r, a, d):
        b = lathe([(0, 0), (r*.75, h*.05), (r, h*.2), (r*.86, h*.38), (r*.5, h*.62), (r*.2, h*.84), (0, h)], 9)
        f = q.uniform(0, 6); return fn(b, lambda c: Vector((c.x+d*math.cos(a)+r*.55*math.sin(c.z/h*4.2+f)*(c.z/h)**1.2, c.y+d*math.sin(a)+r*.35*math.cos(c.z/h*4+f)*(c.z/h)**1.2, c.z)))
    o.append(jazyk(h, r, 0, 0))
    for i in range(jazyky): o.append(jazyk(h*q.uniform(.5, .72), r*.62, TAU*i/jazyky-.9, r*.72))
    return merge(*o)
OHEN = lambda h, a=("#ffd23c", "#ff8a1e", "#e8401c"): (lambda co, no: mix(lin(a[0]), lin(a[1]), min(1, co.z/h*2))[:3] if co.z < h*.5 else mix(lin(a[1]), lin(a[2]), min(1, co.z/h*2-1))[:3])
def kniha(m, s, loc, rz=0, c=("#a8283c", "#e0485a"), u="", ozd=True, hrbet=-1, rot=None):
    """Zavřená kniha naležato: s = (šířka od hřbetu, délka, tloušťka). hrbet = strana hřbetu na ose X."""
    W, L, T = s; k = min(.05, T*.16); parts = []
    D = lambda b: move(b, loc, rot or (0, 0, rz))
    m.p(D(polstar((W*.93, L*.94, T*.82), (-hrbet*W*.0, 0, 0), min(.03, T*.2), 3)), "papir", "#e6d2a4", "#fff6dc", u=u, sh=.15)
    for sd in (-1, 1): m.p(D(polstar((W, L, k), (0, 0, sd*(T/2-k/2)), k*.45, 3)), "hladka", *c, u=u, sh=.1)
    m.p(D(move(tube([(0, -L/2, 0), (0, 0, 0), (0, L/2, 0)], T/2, 10), (hrbet*(W/2-.01), 0, 0), s=(.55, 1, 1))), "hladka", *c, u=u, sh=.1)
    if ozd:
        for y in (-.32, .32): m.p(D(move(tube([(0, y*L-.03*L, 0), (0, y*L+.03*L, 0)], T/2*1.05, 10), (hrbet*(W/2-.01), 0, 0), s=(.6, 1, 1))), "kov", "#d09024", "#ffe07a", u=u, sh=0)
def profil(vnejsi, vnitrni, xs, n=20, amp=0., seed=0, k0=.94):
    """Klenutý tunel podél osy X: vnejsi/vnitrni(t) -> (y, z) pro t 0..1. Vrací (plášť, vnitřek, čela)."""
    A = bmesh.new(); B = bmesh.new(); C = bmesh.new(); m = len(xs); s = Vector((seed, seed*2, 0))
    def O(x, t, i): y, z = vnejsi(t); k = k0 if i in (0, m-1) else 1; g = 1+amp*noise.noise(Vector((x*1.5, y*1.5, z*1.5))+s); return Vector((x, y*k*g, z*k*g))
    I = lambda x, t: Vector((x, *vnitrni(t))); T = np.linspace(0, 1, n+1)
    a = [[A.verts.new(O(x, t, i)) for t in T] for i, x in enumerate(xs)]; b = [[B.verts.new(I(x, t)) for t in T] for x in (xs[0], xs[-1])]
    for i in range(m-1):
        for j in range(n): A.faces.new([a[i][j], a[i][j+1], a[i+1][j+1], a[i+1][j]])
    for j in range(n): B.faces.new([b[0][j], b[1][j], b[1][j+1], b[0][j+1]])
    for i, x in ((0, xs[0]), (m-1, xs[-1])):
        o = [C.verts.new(O(x, t, i)) for t in T]; q = [C.verts.new(I(x, t)) for t in T]
        for j in range(n): f = [o[j], q[j], q[j+1], o[j+1]]; C.faces.new(f if i == 0 else f[::-1])
    for bm, z in ((A, 1), (C, 0), (B, 0)): bm.normal_update()
    f = max(A.faces, key=lambda f: f.calc_center_median().z)
    if f.normal.z < 0: bmesh.ops.reverse_faces(A, faces=A.faces[:])
    f = max(B.faces, key=lambda f: f.calc_center_median().z)
    if f.normal.z > 0: bmesh.ops.reverse_faces(B, faces=B.faces[:])
    for f in C.faces:
        if f.normal.x*f.calc_center_median().x < 0: f.normal_flip()
    return A, B, C
