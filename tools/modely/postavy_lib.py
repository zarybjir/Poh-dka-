"""Základ pro postavy: tvary jako vzdálenostní funkce (SDF), oblečení a vlasy promítané na tělo, malování vrcholů, zapečené zastínění.
Všechno se modeluje v souřadnicích celé postavy (Blender: Z nahoru, předek -Y, levá strana +X), uzly si polohu odečtou samy."""
import math, os, sys
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
import lib
from lib import lin, mat, export, reset
A = np.array
def v3(p): return np.asarray(p, float)
def norm(a): return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
def rotm(rot): return np.array(Euler([math.radians(a) for a in rot]).to_matrix())
def hlad(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)

# ---------- vzdálenostní funkce ----------
def ell(c, r, rot=None):
    c = v3(c); r = v3([r]*3 if isinstance(r, (int, float)) else r); M = rotm(rot) if rot else None
    def f(P):
        q = P-c; q = q @ M if M is not None else q
        a = np.linalg.norm(q/r, axis=1); b = np.linalg.norm(q/(r*r), axis=1); return np.where(a < 1e-6, -r.min(), a*(a-1)/np.maximum(b, 1e-9))
    return f
def kap(a, b, ra, rb=None):
    a = v3(a); b = v3(b); rb = ra if rb is None else rb; d = b-a; L = max(d @ d, 1e-9)
    def f(P): t = np.clip((P-a) @ d / L, 0, 1); return np.linalg.norm(P-a-t[:, None]*d, axis=1) - (ra+(rb-ra)*t)
    return f
def cara(pts, rad, k=.02):
    """Hladký hadec z kapslí; rad = seznam poloměrů."""
    return un(k, *[kap(pts[i], pts[i+1], rad[i], rad[i+1]) for i in range(len(pts)-1)])
def kva(c, s, r=.02, rot=None):
    c = v3(c); h = v3(s)/2-r; M = rotm(rot) if rot else None
    def f(P):
        q = P-c; q = q @ M if M is not None else q; q = np.abs(q)-h
        return np.linalg.norm(np.maximum(q, 0), axis=1)+np.minimum(q.max(1), 0)-r
    return f
def tor(c, R, r, rot=None):
    c = v3(c); M = rotm(rot) if rot else None
    def f(P):
        q = P-c; q = q @ M if M is not None else q
        return np.hypot(np.hypot(q[:, 0], q[:, 1])-R, q[:, 2])-r
    return f
def rov(p, n):
    """Poloprostor: uvnitř je strana proti směru n."""
    p = v3(p); n = norm(v3(n)); return lambda P: (P-p) @ n
def un(k, *F):
    def f(P):
        a = F[0](P)
        for g in F[1:]:
            b = g(P)
            if k <= 0: a = np.minimum(a, b)
            else: h = np.clip(.5+.5*(b-a)/k, 0, 1); a = b*(1-h)+a*h-k*h*(1-h)
        return a
    return f
def pru(k, *F): g = un(k, *[(lambda q: (lambda P: -q(P)))(x) for x in F]); return lambda P: -g(P)
def roz(k, a, b): return pru(k, a, lambda P: -b(P))
def nafoukni(f, d): return lambda P: f(P)-d
def zrcf(f): return lambda P: f(P*[-1, 1, 1])
def obe(k, f): return un(k, f, zrcf(f))
def vlna(f, amp, fr, seed=0):
    s = seed*1.7; return lambda P: f(P)+amp*(np.sin(P[:, 0]*fr+s)*np.sin(P[:, 1]*fr*1.1+s*2)*np.sin(P[:, 2]*fr*.9+s*3))
def gradient(f, P, e=1e-3):
    G = np.stack([f(P+d)-f(P-d) for d in np.eye(3)*e], 1); return norm(G)

# ---------- sítě ----------
class Sit:
    """V vrcholy, F stěny; barvy se počítají až při vložení do postavy."""
    def __init__(s, V, F): s.V = np.asarray(V, float).reshape(-1, 3); s.F = [tuple(int(i) for i in f) for f in F]
    def __add__(s, o): return Sit(np.vstack([s.V, o.V]), s.F+[tuple(i+len(s.V) for i in f) for f in o.F])
    def pos(s, loc=(0, 0, 0), rot=None, m=1, stred=(0, 0, 0)):
        st = v3(stred); V = (s.V-st)*(m if isinstance(m, (int, float)) else v3(m))
        if rot: V = V @ rotm(rot).T
        return Sit(V+st+v3(loc), s.F)
    def zrc(s): return Sit(s.V*[-1, 1, 1], [f[::-1] for f in s.F])
    def obe(s): return s+s.zrc()
    def otoc(s): return Sit(s.V, [f[::-1] for f in s.F])
    def ohni(s, fn): return Sit(fn(s.V.copy()), s.F)
    def ven(s):
        """Otočí stěny ven podle znaménka objemu (jen pro uzavřené tvary)."""
        c = s.V.mean(0); return s if sum((s.V[f[0]]-c) @ np.cross(s.V[f[i]]-c, s.V[f[i+1]]-c) for f in s.F for i in range(1, len(f)-1)) > 0 else s.otoc()
    def normaly(s):
        N = np.zeros_like(s.V)
        for n in (3, 4):
            F = np.array([f for f in s.F if len(f) == n], int)
            if len(F):
                a = s.V[F]; c = np.cross(a[:, 1]-a[:, 0], a[:, 2]-a[:, 0]) if n == 3 else np.cross(a[:, 2]-a[:, 0], a[:, 3]-a[:, 1])
                for i in range(n): np.add.at(N, F[:, i], c)
        return norm(N)
def zbm(bm):
    bm.verts.index_update(); r = Sit([v.co[:] for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces]); bm.free(); return r
def spoj(*L):
    r = L[0]
    for x in L[1:]: r = r+x
    return r
def _krok(f, V, it=4, e=1e-3, lim=None):
    for _ in range(it):
        d = f(V); g = np.stack([f(V+q)-f(V-q) for q in np.eye(3)*e], 1)/(2*e); D = g*(d/np.maximum((g*g).sum(1), .05))[:, None]
        if lim: D *= np.minimum(1, lim/np.maximum(np.linalg.norm(D, axis=1), 1e-9))[:, None]
        V = V-D
    return V
def sit(f, lo, hi, res=.02, dec=.44, lim=None):
    """Síť z libovolné SDF (surface nets + dotažení na povrch). lo, hi = rohy oblasti."""
    lo = v3(lo); hi = v3(hi); n = np.ceil((hi-lo)/res).astype(int)+1
    g = np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*res for i in range(3)], indexing="ij"), -1); D = np.concatenate([f(c) for c in np.array_split(g.reshape(-1, 3), max(1, g.size//600000))]).reshape(n); I = D < 0
    C = np.zeros(n-1, int); K = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    sl = lambda k: tuple(slice(k[i], n[i]-1+k[i]) for i in range(3))
    for k in K: C += I[sl(k)]
    act = (C > 0) & (C < 8); idx = -np.ones(n-1, int); idx[act] = np.arange(act.sum()); acc = np.zeros((*(n-1), 3)); cnt = np.zeros(n-1)
    for ax in range(3):
        for k in K:
            if k[ax]: continue
            k2 = list(k); k2[ax] = 1; a = D[sl(k)]; b = D[sl(k2)]; m = (a < 0) != (b < 0); t = np.where(m, a/np.where(m, a-b, 1), 0)
            for i in range(3): acc[..., i] += m*(k[i]+(t if i == ax else 0))
            cnt += m
    ii = np.argwhere(act); V = lo+(ii+acc[act]/cnt[act][:, None])*res; F = []
    for ax in range(3):
        u, w = [(1, 2), (2, 0), (0, 1)][ax]; s0 = [slice(1, n[i]-1) for i in range(3)]; s0[ax] = slice(0, n[ax]-1); s1 = list(s0); s1[ax] = slice(1, n[ax])
        a = I[tuple(s0)]; b = I[tuple(s1)]; off = v3([s0[i].start for i in range(3)]).astype(int)
        for want in (True, False):
            q = np.argwhere((a != b) & (a == want))+off
            if not len(q): continue
            def at(du, dw): r = q.copy(); r[:, u] += du; r[:, w] += dw; return idx[r[:, 0], r[:, 1], r[:, 2]]
            Q = np.stack([at(-1, -1), at(0, -1), at(0, 0), at(-1, 0)], 1); F.append(Q if want else Q[:, ::-1])
    V = _krok(f, V, lim=lim); s = Sit(V, np.vstack(F)); return zjemni(s, f, dec, lim) if dec < 1 else s
def zjemni(s, f=None, pomer=.5, lim=None):
    """Zjednoduší síť (decimace) na daný poměr stěn."""
    me = bpy.data.meshes.new("d"); me.from_pydata(s.V.tolist(), [], s.F); o = bpy.data.objects.new("d", me); bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = pomer; e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V = A([v.co[:] for v in e.vertices]); F = [tuple(p.vertices) for p in e.polygons]; bpy.data.objects.remove(o); return Sit(_krok(f, V, 2, lim=lim) if f else V, F)
def paprsek(f, O, D, L=2., n=60):
    """Průsečík paprsků zvenku: od bodů O směrem D, najde první povrch f."""
    O = np.broadcast_to(v3(O), D.shape); t = np.zeros(len(D))
    for _ in range(n): t = np.minimum(t+np.maximum(f(O+D*t[:, None]), -.02)*.8, L)
    return O+D*t[:, None]
def koule(sub=3):
    return zbm(lib.ball(1, sub=sub))
def hvezda(f, stred, sub=4, R=1.):
    """Hvězdicový tvar: koule stažená na povrch f."""
    b = koule(sub); st = v3(stred); return Sit(paprsek(f, st+b.V*R, -b.V, R), b.F)
def elip(c, r, rot=None, sub=3): return koule(sub).pos(c, rot, r if not isinstance(r, (int, float)) else (r, r, r))
def plocha(fn, nu, nv, uzavr=False, tl=.01, dno=True, ven=1, obla=True):
    """Parametrická plocha fn(u, v)->body, u i v v 0..1. tl = tloušťka dovnitř, okraje oblé."""
    u = np.linspace(0, 1, nu, endpoint=not uzavr); v = np.linspace(0, 1, nv); U, W = np.meshgrid(u, v, indexing="ij"); P = fn(U.ravel(), W.ravel()).reshape(nu, nv, 3)
    if uzavr: Pu = np.roll(P, -1, 0)-np.roll(P, 1, 0)
    else: Pu = np.gradient(P, axis=0)
    N = norm(np.cross(Pu, np.gradient(P, axis=1)))*ven; V = [P.reshape(-1, 3)]; F = []; g = lambda i, j, o=0: (i % nu)*nv+j+o*nu*nv; mu = nu if uzavr else nu-1
    q = lambda a: F.append(tuple(a if ven > 0 else a[::-1]))
    for i in range(mu):
        for j in range(nv-1): q([g(i, j), g(i+1, j), g(i+1, j+1), g(i, j+1)])
    if tl:
        V.append((P-N*tl).reshape(-1, 3))
        if dno:
            for i in range(mu):
                for j in range(nv-1): q([g(i, j+1, 1), g(i+1, j+1, 1), g(i+1, j, 1), g(i, j, 1)])
        B = [[(i, 0) for i in range(nu)], [(i, nv-1) for i in range(nu)][::-1]] if uzavr else [[(i, 0) for i in range(nu)]+[(nu-1, j) for j in range(1, nv)]+[(i, nv-1) for i in range(nu-2, -1, -1)]+[(0, j) for j in range(nv-2, 0, -1)]]
        base = 2*nu*nv
        for b in B:
            m = len(b); ii = A([x[0] for x in b]); jj = A([x[1] for x in b]); C = P[ii, jj]; n = N[ii, jj]
            t = np.roll(C, -1, 0)-np.roll(C, 1, 0); ou = norm(np.cross(t, n))*ven if obla else 0*n; V.append(C-n*tl*.5+ou*tl*.55)
            for i in range(m):
                k = (i+1) % m; a, c = b[i], b[k]; q([g(*c), g(*a), base+i, base+k]); q([base+k, base+i, g(*a, 1), g(*c, 1)])
            base += m
    return Sit(np.vstack(V), F)
def plat(f, osa, th0, th1, z0, z1, off=.01, tl=.012, nu=24, nv=8, dno=False, R=1.):
    """Kus látky na těle f: úhly ve stupních (0 = vpředu, 90 = levá strana postavy), z0/z1/off číslo nebo funkce úhlu (off i výšky v)."""
    ux = not callable(th0) and abs(th1-th0) >= 359.9; g = lambda x, *a: x(*a) if callable(x) else x
    def fn(u, v):
        t0 = g(th0, v); th = t0+(g(th1, v)-t0)*u; a = np.radians(th); d = np.stack([np.sin(a), -np.cos(a), 0*a], 1); lo = g(z0, th); hi = g(z1, th); z = lo+(hi-lo)*v
        o = np.stack([osa[0]+0*z, osa[1]+0*z, z], 1); try_ = off(th, v) if callable(off) else off
        return paprsek(f, o+d*R, -d, R)+d*np.reshape(try_, (-1, 1))
    return plocha(fn, nu, nv, ux, tl, dno)
def promit(f, Q, s, R):
    """Promítne body Q ze směru s na povrch f; kde paprsek mine, přitáhne bod k nejbližšímu povrchu."""
    P = paprsek(f, Q+s*R, np.broadcast_to(-s, Q.shape), 2*R); zle = np.abs(f(P)) > .004
    if zle.any(): hl_ = ((P[~zle]-Q[~zle]) @ s).min() if (~zle).any() else 0; P[zle] = _krok(f, Q[zle]+s*hl_, 12)
    return P
def nalep(f, obrys, off=.003, kruhu=4, smer=(0, -1, 0), stred=None, R=1., hloub=0):
    """Nálepka: hvězdicový obrys [(x, z)] promítnutý na povrch f ze směru smer. Souřadnice x, z jsou v rovině kolmé na směr (vodorovná osa, svislá osa) kolem bodu stred."""
    s = norm(v3(smer)); o = v3(stred if stred is not None else (0, 0, 0)); h = norm(np.cross(s, [0, 0, 1])); 
    if s[1] < 0 and h[0] < 0 or abs(s[0]) > .9 and False: h = -h
    w = np.cross(h, s) if np.cross(h, s)[2] > 0 else np.cross(s, h); O = A(obrys, float); c = O.mean(0); n = len(O); pts = [c]
    if np.sum(O[:, 0]*np.roll(O[:, 1], -1)-O[:, 1]*np.roll(O[:, 0], -1)) < 0: O = O[::-1]
    for k in range(1, kruhu+1): pts += list(c+(O-c)*k/kruhu)
    q = A(pts); P = o+q[:, :1]*h+q[:, 1:]*w; P = promit(f, P, s, R)
    P = P+gradient(f, P)*off
    F = [(0, 1+i, 1+(i+1) % n) for i in range(n)]+[(1+(k-1)*n+i, 1+k*n+i, 1+k*n+(i+1) % n, 1+(k-1)*n+(i+1) % n) for k in range(1, kruhu) for i in range(n)]
    if hloub:
        E = P[-n:]; E = E-gradient(f, E)*hloub; b = len(P); P = np.vstack([P, E]); F += [(b-n+i, b+i, b+(i+1) % n, b-n+(i+1) % n) for i in range(n)]
    S = Sit(P, F); return S if (S.normaly()[0] @ s) > 0 else S.otoc()
def kruh(x, z, rx, rz=None, n=20, rot=0, p=2.):
    rz = rz or rx; a = np.linspace(0, 2*np.pi, n, False); c, s = np.cos(a), np.sin(a); X = rx*np.sign(c)*abs(c)**(2/p); Z = rz*np.sign(s)*abs(s)**(2/p); r = math.radians(rot); return np.stack([x+X*math.cos(r)-Z*math.sin(r), z+X*math.sin(r)+Z*math.cos(r)], 1)
def okvet(u, od=.25, kde=.6):
    """Šířka oblého okvětního lístku podél u (0 až 1): u stonku od, nejširší v kde, na konci kulatá."""
    a = od+(1-od)*np.sin(np.pi/2*np.clip(u/kde, 0, 1)); b = np.sqrt(np.clip(1-((u-kde)/(1-kde)*.985)**2, 0, 1)); return np.where(u < kde, a, b)
def krivka(p, n=8): return A([q[:] for q in lib.curve([tuple(map(float, q)) for q in p], n)])
def hadice(p, rad, seg=8, n=6, hlad_=True, splost=1., nor=None, konec=True):
    """Trubice hladkou křivkou, rad seznam (interpoluje se). splost = poměr tloušťky ke šířce, nor = směr tloušťky (bod nebo funkce(P))."""
    C = krivka(p, n) if hlad_ else v3(p); m = len(C); r = np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(rad)), rad) if hasattr(rad, "__len__") else np.full(m, rad)
    kolo = m > 4 and np.linalg.norm(C[0]-C[-1]) < 1e-6; T = norm(np.gradient(C, axis=0)); V = []; up = None
    if kolo: T[0] = T[-1] = norm(C[1]-C[-2])
    for i in range(m):
        if nor is not None: w = v3(nor(C[i]) if callable(nor) else nor)
        else: w = up if up is not None else np.cross(T[i], [0, 0, 1] if abs(T[i][2]) < .9 else [0, 1, 0])
        w = norm(w-T[i]*(w @ T[i])); up = w; s = np.cross(T[i], w); a = np.linspace(0, 2*np.pi, seg, False)[:, None]; V.append(C[i]+(np.cos(a)*s+np.sin(a)*w*splost)*r[i])
    if kolo: # uzavřený prstenec navazuje bez švu
        n_ = norm(np.cross(T, np.roll(T, 1, 0)).sum(0)); V = [C[i]+(np.cos(a)*norm(np.cross(T[i], n_))+np.sin(a)*n_*splost)*r[i] for i in range(m-1)]; m -= 1
        return Sit(np.vstack(V), [(i*seg+j, i*seg+(j+1) % seg, (i+1) % m*seg+(j+1) % seg, (i+1) % m*seg+j) for i in range(m) for j in range(seg)]).ven()
    F = [(i*seg+j, i*seg+(j+1) % seg, (i+1)*seg+(j+1) % seg, (i+1)*seg+j) for i in range(m-1) for j in range(seg)]; V = np.vstack(V)
    if konec: V = np.vstack([V, C[0], C[-1]]); k = m*seg; F += [(k, (j+1) % seg, j) for j in range(seg)]+[(k+1, k-seg+j, k-seg+(j+1) % seg) for j in range(seg)]
    return Sit(V, F).ven()
def prize(p, r, seg=7, krok=.016):
    """Pramen příze: trubice s UV (obvod, délka v metrech), konce zakulacené. r = číslo nebo seznam podél délky."""
    C = krivka(p, 10); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; m = max(4, int(d[-1]/krok)+1); t = np.linspace(0, d[-1], m); C = np.stack([np.interp(t, d, C[:, i]) for i in range(3)], 1)
    R = np.interp(t/d[-1], np.linspace(0, 1, len(r)), r) if hasattr(r, "__len__") else np.full(m, float(r)); T = norm(np.gradient(C, axis=0)); up = norm(np.cross(T[0], [0, 0, 1] if abs(T[0][2]) < .9 else [0, 1, 0])); V = []; UV = []; j0 = np.random.default_rng(int(abs(C[0] @ [917, 531, 277])*1e4)).random()
    for i in range(m):
        up = norm(up-T[i]*(up @ T[i])); s = np.cross(T[i], up); a = np.linspace(0, 2*np.pi, seg+1); k = R[i]*(.45 if i in (0, m-1) else 1); V.append(C[i]+(np.cos(a)[:, None]*s+np.sin(a)[:, None]*up)*k); UV.append(np.stack([a/2/np.pi, np.full(seg+1, t[i]+j0+1e-4)], 1))
    g = seg+1; F = [(i*g+j, i*g+j+1, (i+1)*g+j+1, (i+1)*g+j) for i in range(m-1) for j in range(seg)]; k = m*g; V = np.vstack(V+[C[:1]-T[:1]*R[0]*.4, C[-1:]+T[-1:]*R[-1]*.4]); UV = np.vstack(UV+[[[.5, j0]], [[.5, t[-1]+j0]]])
    F += [(k, j+1, j) for j in range(seg)]+[(k+1, k-g+j, k-g+j+1) for j in range(seg)]; S = Sit(V, F).ven(); N = S.normaly()
    for i in range(m): q = norm(N[i*g]+N[i*g+seg]); N[i*g] = N[i*g+seg] = q
    S.uv = UV; S.nor = N; return S
def pramen(p, w, tl=.45, od=None, seg=6, n=3, profil=(.55, .95, 1., .85, .55, .03), smer=None):
    """Pramen vlasů: plochá zašpičatělá trubice, od = střed hlavy (tloušťka míří ven)."""
    C = krivka(p, n); m = len(C); r = w*np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(profil)), profil); T = norm(np.gradient(C, axis=0)); V = []; st = v3(od if od is not None else C.mean(0)+[0, 0, -1])
    for i in range(m):
        u = C[i]-st if smer is None else np.cross(T[i], norm(np.cross([0, 0, 1], v3(smer)))); u = norm(u-T[i]*(u @ T[i])); s = np.cross(T[i], u); a = np.linspace(0, 2*np.pi, seg, False)[:, None]; V.append(C[i]+(np.cos(a)*s+np.sin(a)*u*tl)*r[i])
    F = [(i*seg+j, i*seg+(j+1) % seg, (i+1)*seg+(j+1) % seg, (i+1)*seg+j) for i in range(m-1) for j in range(seg)]; k = m*seg
    V = np.vstack(V+[C[:1], C[-1:]]); F += [(k, (j+1) % seg, j) for j in range(seg)]+[(k+1, k-seg+j, k-seg+(j+1) % seg) for j in range(seg)]
    return Sit(V, F).ven()
def rot_t(prof, seg=20, osa=(0, 0, 0), rot=None, cap=True):
    """Rotační těleso z profilu [(r, z)]; rot otočí kolem počátku, osa posune."""
    return zbm(lib.lathe([(max(r, 0), z) for r, z in prof], seg, cap=cap)).ven().pos(osa, rot)
def hl_prof(p, n=5): return [(max(q[0], 0), q[2]) for q in krivka([(r, 0, z) for r, z in p], n)]
def kvader(c, s, bev=.02, seg=2, rot=None): return zbm(lib.box(s, (0, 0, 0), bev, seg)).pos(c, rot)
def deska(pts, th=.03, bev=.008, loc=(0, 0, 0), rot=None, seg=2): return zbm(lib.flat_shape(pts, th, bev, seg)).ven().pos(loc, rot)

# ---------- barvy ----------
def L3(c): return A(lin(c)[:3]) if isinstance(c, str) else v3(c)
def mal(c, spod=None, vrch=None, z=None, skvrny=(), sum_=.05, fr=9., fn=None):
    """Malovaná barva: základ c, dole spod, nahoře vrch (rozsah z), skvrny [(střed, poloměr, barva, síla)], drobné kolísání. fn(P, N, C)->C nakonec."""
    c = L3(c); s = L3(spod) if spod else c*[.72, .68, .80]; h = L3(vrch) if vrch else np.minimum(c*1.06+.012, 1)
    def f(P, N):
        lo, hi = z or (P[:, 2].min(), P[:, 2].max()); t = np.clip((P[:, 2]-lo)/max(hi-lo, 1e-6), 0, 1)[:, None]; k = hlad(0, .5, t); C = s*(1-k)+c*k; k = hlad(.5, 1, t); C = C*(1-k)+h*k
        if sum_: C = C*(1+sum_*(np.sin(P[:, 0]*fr*3+P[:, 2]*fr)*np.sin(P[:, 1]*fr*2.3-P[:, 2]*fr*1.7+1))[:, None])
        for st, r, b, sl in skvrny: d = np.linalg.norm((P-v3(st))/v3([r]*3 if isinstance(r, (int, float)) else r), axis=1); k = ((1-hlad(.25, 1, d))*sl)[:, None]; C = C*(1-k)+L3(b)*k
        return np.clip(fn(P, N, C) if fn else C, 0, 1)
    return f
def ploch(c): c = L3(c); return lambda P, N: np.tile(c, (len(P), 1))

# ---------- postava ----------
def _skryte(L, paprsku=70):
    """Odstraní stěny, které zevnitř uzlu nejsou vidět (kůže pod vlasy, tělo pod kabátem)."""
    if not L: return
    V = np.vstack([S.V for S, *_ in L]); F = []; o = 0; W = []
    for q, (S, *_) in enumerate(L): F += [tuple(i+o for i in f) for f in S.F]; W += [q]*len(S.F); o += len(S.V)
    if len(F) < 200: return
    T = BVHTree.FromPolygons(V.tolist(), F); rng = np.random.default_rng(2); D = [Vector(d) for d in norm(rng.normal(size=(paprsku, 3)))]; K = [[] for _ in L]; o = [0]
    for S, *_ in L: o.append(o[-1]+len(S.V))
    for f, q in zip(F, W):
        P = V[list(f)]; n = Vector(norm(np.cross(P[1]-P[0], P[2]-P[0]) if len(f) == 3 else np.cross(P[2]-P[0], P[3]-P[1])).tolist()); ok = False
        for c in (P.mean(0), P[0]*.8+P.mean(0)*.2, P[1]*.8+P.mean(0)*.2, P[2]*.8+P.mean(0)*.2):
            c = Vector(c)+n*.002
            for d in D:
                d = d if d.dot(n) > 0 else -d
                if T.ray_cast(c, d)[0] is None: ok = True; break
            if ok: break
        if ok: K[q].append(tuple(i-o[q] for i in f))
    for (S, *_), k in zip(L, K):
        for _ in range(1): b = {i for f in k for i in f}; k = [f for f in S.F if any(i in b for i in f)]
        S.F = k
class Postava:
    def __init__(s): s.u = {"koren": (None, v3((0, 0, 0)))}; s.d = {}
    def uzel(s, name, loc, rodic="koren"): s.u[name] = (rodic, v3(loc)); return s
    def dej(s, uzel, S, c="#ffffff", m="hladka", stin=1., hrana=None):
        """Vloží síť do uzlu. c = barva nebo funkce, stin = síla zapečeného zastínění, hrana = úhel (stupně) od kterého je hrana ostrá."""
        C = (c if callable(c) else mal(c))(getattr(S, "barvit", S.V), getattr(S, "nor", None) if hasattr(S, "nor") else S.normaly()); s.d.setdefault(uzel, []).append((S, C, m, stin, hrana)); return s
    def zvetsi(s, uzly, stred, k):
        """Zvětší hotové části uzlů (i jejich klouby) kolem bodu."""
        st = v3(stred)
        for u in uzly:
            if u in s.d: s.d[u] = [(Sit((S.V-st)*k+st, S.F), *z) for S, *z in s.d[u]]
            r, l = s.u[u]; s.u[u] = (r, (l-st)*k+st)
        return s
    def _dieta(s, strop):
        """Nad stropem trojúhelníků zjednoduší větší části (obličej, oči a nálepky nechá)."""
        poc = lambda S: sum(len(f)-2 for f in S.F); L = [(u, i) for u in s.d for i in range(len(s.d[u]))]; celk = sum(poc(s.d[u][i][0]) for u, i in L)
        L = [(u, i) for u, i in L if poc(s.d[u][i][0]) >= 100 and not hasattr(s.d[u][i][0], "barvit") and ".ciste" not in s.d[u][i][2] and "prize" not in s.d[u][i][2] and "oko" not in s.d[u][i][2] and not u.startswith("oko") and (u, i) != ("hlava", 0)]; k = sum(poc(s.d[u][i][0]) for u, i in L)
        if celk <= strop or not L: return
        r = max(.45, 1-(celk-strop*.995)/k); print("dieta %d na %.2f" % (celk, r))
        for u, i in L:
            S, C, *z = s.d[u][i]; N = zjemni(S, None, r); uz = np.unique([j for f in S.F for j in f]); W = S.V[uz]
            q = np.concatenate([np.argmin(((B[:, None]-W[None])**2).sum(-1), 1) for B in np.array_split(N.V, len(N.V)//200+1)]); s.d[u][i] = (N, C[uz][q], *z)
    def hotovo(s, ao=.55, dosah=.14, paprsku=20, skryte=True, strop=12000):
        V = []; F = []; o = 0
        if os.environ.get("ROZPIS"):
            for u in s.d: print(u, [sum(len(f)-2 for f in S.F) for S, *_ in s.d[u]])
        for u in s.d:
            for S, C, m, st, h in s.d[u]:
                if ".sklo" in m or st < 0 or u.startswith("oko"): continue
                V.append(S.V); F += [tuple(i+o for i in f) for f in S.F]; o += len(S.V)
        T = BVHTree.FromPolygons(np.vstack(V).tolist(), F) if ao and V else None
        for u in s.d:
            if skryte and not u.startswith("oko"): _skryte([x for x in s.d[u] if ".sklo" not in x[2]])
        s._dieta(strop)
        hl_v = [S.V[np.unique([i for f in S.F for i in f])] for u in s.d for S, C, m, st, h in s.d[u] if S.F and (not m.startswith("vlna") or "hladke" in m)]; KD = None
        if hl_v:
            Q = np.vstack(hl_v); KD = KDTree(len(Q)); [KD.insert(Vector(q), i) for i, q in enumerate(Q)]; KD.balance()
        rng = np.random.default_rng(1); D = norm(rng.normal(size=(paprsku, 3))); obj = {}; tri = 0
        for n, (r, loc) in s.u.items():
            if n not in s.d: obj[n] = lib.empty(n); continue
            V = []; F = []; C = []; M = []; H = []; W = []; L_ = []; o = 0; ms = []
            for S, c, m, st, h in s.d[n]:
                if not S.F: continue
                NO = S.nor if hasattr(S, "nor") else S.normaly()
                if T and st > 0:
                    N = NO; k = np.zeros(len(S.V))
                    for i in range(len(S.V)):
                        nn = Vector(N[i]); p = Vector(S.V[i])+nn*.006
                        for d in D:
                            d = Vector(d); d = d if d.dot(nn) > 0 else -d; hit = T.ray_cast(p, (d+nn*.4).normalized(), dosah)
                            if hit[0] is not None: k[i] += 1-hit[3]/dosah
                    k = np.clip(k/paprsku*1.7*ao*st, 0, .75)[:, None]; c = c*(1-k*A([.86, 1.0, .74]))
                V.append(S.V-loc); F += [tuple(i+o for i in f) for f in S.F]; L_.append(np.array([hlad(.012, .026, KD.find(Vector(v))[2]) for v in S.V]) if KD and m.startswith("vlna") and "hladke" not in m else np.ones(len(S.V))); C.append(c); W.append(getattr(S, "uv", np.zeros((len(S.V), 2)))); o += len(S.V)
                if m not in ms: ms.append(m)
                M += [ms.index(m)]*len(S.F); H += [h]*len(S.F)
            V = np.vstack(V); C = np.vstack(C); W = np.vstack(W); L_ = np.concatenate(L_); uz = np.unique([i for f in F for i in f]); pre = np.zeros(len(V), int); pre[uz] = np.arange(len(uz)); V = V[uz]; C = C[uz]; W = W[uz]; L_ = L_[uz]; F = [tuple(int(pre[i]) for i in f) for f in F]
            me = bpy.data.meshes.new(n); me.from_pydata(V.tolist(), [], F)
            for m in ms: me.materials.append(mat(m))
            me.polygons.foreach_set("material_index", M); me.polygons.foreach_set("use_smooth", [True]*len(F))
            li = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", li); at = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); at.data.foreach_set("color", np.hstack([C[li], L_[li][:, None]]).ravel())
            if W.any(): me.uv_layers.new(name="UV").data.foreach_set("uv", W[li].ravel())
            me.color_attributes.active_color_name = "Col"; me.color_attributes.render_color_index = 0
            if any(H):
                bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
                for e in bm.edges:
                    q = [H[f.index] for f in e.link_faces]
                    if len(q) == 2 and q[0] and q[1] and e.calc_face_angle(0) > math.radians(min(q)): e.smooth = False
                bm.to_mesh(me); bm.free()
            me.update(); ob = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(ob); obj[n] = ob; tri += sum(len(f)-2 for f in F)
        for n, (r, loc) in s.u.items(): obj[n].location = loc-(s.u[r][1] if r else 0); obj[n].parent = obj[r] if r else None
        Z = max((S.V[:, 2].max() for u in s.d for S, *_ in s.d[u])); print("trojuhelniku", tri, "vyska %.2f" % Z, flush=True)

# ---------- obličej ----------
BILA = "#fffdf6"; INK = "#2a1a2c"
def kopule(rx, ry, rz, seg=20, n=5):
    """Přední část elipsoidu (míří do -Y), vzadu otevřená kousek za polovinou."""
    a = np.linspace(-.35, np.pi/2, n+1)[:-1]; b = np.linspace(0, 2*np.pi, seg, False); V = [[rx*math.cos(i)*math.cos(j), -ry*math.sin(i), rz*math.cos(i)*math.sin(j)] for i in a for j in b]+[[0, -ry, 0]]
    F = [(i*seg+j, i*seg+(j+1) % seg, (i+1)*seg+(j+1) % seg, (i+1)*seg+j) for i in range(n-1) for j in range(seg)]+[((n-1)*seg+j, (n-1)*seg+(j+1) % seg, n*seg) for j in range(seg)]; return Sit(V, F)
def oko(p, uzel, c, r, duhovka="#5a3a22", rx=None, pohled=(0, .0), smer=(0, -1, 0), hloub=.45, rasa=1., velikost=.80, ink=INK, belmo=BILA, vicko=52, sklon=0, kuze="#f0bd98", zorn=.62, naklon=0, spodni=None, ocasek=True, oblouk=.95):
    """Oko: zploštělé bělmo, duhovka, zornice, dva odlesky, víčko s linkou řas. c = střed na povrchu hlavy, r = výška/2, pohled = posun duhovky.
    vicko = jak vysoko víčko začíná (stupně, 90 = oko dokořán), sklon > 0 smutné (vnější koutek dolů), < 0 rozzlobené. spodni = spodní víčko (stupně pod středem)."""
    rx = rx or r*.82; s = norm(v3(smer)); az = math.degrees(math.atan2(s[0], -s[1])); el = math.degrees(math.asin(s[2])); R = (-el, naklon, az); ry = r*hloub; c = v3(c)
    E = ell((0, 0, 0), (rx, ry, r)); m = "hladka.ciste"; T = lambda S: S.pos(c, R); z = 1 if c[0] >= 0 else -1
    p.dej(uzel, T(kopule(rx, ry, r)), mal(belmo, "#e9e4ee", belmo, sum_=0, fn=lambda P, N, C: C*(1-.16*hlad(.35, 1., (P[:, 2]-c[2])/r))[:, None]), m, 0)
    x, y = pohled[0]*rx, pohled[1]*r; q = velikost; D = L3(duhovka)
    def dc(P, N): t = np.clip((P[:, 2]-(c[2]+y-r*q))/(2*r*q), 0, 1)[:, None]; return np.clip(D*(1.9-1.45*t), 0, 1)
    rr = min(rx, r)*q; rz = rr*1.12
    p.dej(uzel, T(nalep(E, kruh(x, y, rr*1.1, rz*1.1, 20), r*.02, 2)), ploch(D*.28), m, 0)
    p.dej(uzel, T(nalep(E, kruh(x, y, rr, rz, 20), r*.04, 2)), dc, m, 0)
    p.dej(uzel, T(nalep(E, kruh(x, y, rr*zorn, rz*zorn, 16), r*.065, 1)), ploch(ink), m, 0)
    p.dej(uzel, T(nalep(E, kruh(x-rr*.34, y+rz*.36, rr*.32, rz*.32, 14), r*.095, 1)), ploch("#ffffff"), m, 0)
    p.dej(uzel, T(nalep(E, kruh(x+rr*.36, y-rz*.42, rr*.17, rz*.17, 10), r*.095, 1)), ploch("#ffffff"), m, 0)
    def na(a, e, k=1.): a = np.radians(a); e = np.radians(e); return np.stack([rx*k*np.sin(a)*np.cos(e), -ry*k*np.cos(a)*np.cos(e), r*k*np.sin(e)], -1)
    def okr(a, v): return np.clip(v*np.cos(np.radians(a)*oblouk)-sklon*np.sin(np.radians(a))*z, -80, 88)
    if vicko < 85:
        p.dej(uzel, T(plocha(lambda u, v: na(-108+216*u, okr(-108+216*u, vicko)*(1-v)+89*v, 1.11), 11, 4, tl=0)), mal(kuze, sum_=0), m, 0)
    if spodni is not None: p.dej(uzel, T(plocha(lambda u, v: na(-108+216*u, (-spodni*np.cos(np.radians(-108+216*u)*.6))*v-89*(1-v), 1.08), 11, 4, tl=0)), mal(kuze, sum_=0), m, 0)
    if rasa:
        a = np.linspace(-96, 96, 11)*z; O = na(a, okr(a, min(vicko, 78)), 1.12); w = [.25, .6, .85, 1, 1, 1, 1, 1, 1, .95, .8]
        if ocasek: O = np.vstack([O, O[-1]+[z*rx*.26, -ry*.1, r*.10]]); w.append(.1)
        p.dej(uzel, T(hadice(O, [k*r*.10*rasa for k in w], 5, 1)), ploch(ink), m, 0)
def obly_pas(f, pts, r, off=0, smer=(0, -1, 0), seg=6, R=1., splost=.7, n=5, stred=None):
    """Oblý proužek (obočí, úsměv, vrásky) podél bodů [(x, z)] promítnutých zepředu na povrch f. r číslo nebo seznam."""
    s = norm(v3(smer)); h = norm(np.cross([0, 0, 1], s)); h = h if h @ v3([1, 0, 0]) > -.01 else -h; w = np.cross(s, h); w = w if w[2] > 0 else -w; q = A(pts, float); o = v3(stred if stred is not None else (0, 0, 0)); P = o+q[:, :1]*h+q[:, 1:]*w
    C = promit(f, krivka(P, n), s, R); G = gradient(f, C); C = C+G*off; it = iter(G)
    return hadice(C, r, seg, 1, False, splost, lambda _: next(it))
def bezi(reg):
    """Jako lib.main: spustí vybrané (nebo všechny) modely."""
    for n in sys.argv[1:] or list(reg):
        if n not in reg: print("neznám", n); continue
        reset(); lib.TED = n; reg[n](); export(n)
