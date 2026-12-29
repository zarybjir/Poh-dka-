"""Vlastní modely pro jeskyně a tajemství: pavouk po dílech (nohy ohýbá hra), runový kámen, ruda na stěně, krumpáč, oštěp, netopýr a padák.
usage: python jeskynni.py <game/models/pobyt>   (potřebuje bpy, numpy, scipy a scikit-image). Osy: Z nahoru, vpřed -Y (v Godotu +Z). Barva je v barvě vrcholů, alfa = lesk."""
import bpy, sys, math, os, numpy as np
from skimage.measure import marching_cubes
OUT = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True); nech = []
def ss(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def hluk(P, f, s=0):
    q = P*f+17.3*s; i = np.floor(q).astype(np.int64); r = q-i; r = r*r*(3-2*r); o = np.zeros(len(P))
    for c in range(8):
        d = np.array([(c >> k) & 1 for k in range(3)]); j = i+d; h = (j[:, 0]*73856093 ^ j[:, 1]*19349663 ^ j[:, 2]*83492791) & 0x7FFFFFFF; h = (h*1103515245+12345) & 0x7FFFFFFF
        o += (h/0x3FFFFFFF-1)*np.prod(np.where(d, r, 1-r), axis=1)
    return o
def smin(a, b, k): h = np.clip(.5+.5*(b-a)/k, 0, 1); return b*(1-h)+a*h-k*h*(1-h)
def pole(lo, hi, res, f):
    lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi-lo)/res).astype(int)+1; G = np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*res for i in range(3)], indexing="ij"), -1).reshape(-1, 3)
    F = np.concatenate([f(G[i:i+400000]) for i in range(0, len(G), 400000)]).reshape(n); V, T, _, _ = marching_cubes(F, 0., spacing=(res,)*3); return V+lo, T[:, ::-1]
def elip(P, c, r): q = (P-np.array(c))/np.array(r); return (np.linalg.norm(q, axis=1)-1)*min(r)
def kapsle(P, a, b, ra, rb): a, b = np.array(a, float), np.array(b, float); d = b-a; t = np.clip(((P-a)@d)/(d@d), 0, 1); return np.linalg.norm(P-a-t[:, None]*d, axis=1)-(ra+(rb-ra)*t)
def objekt(jm, V, T, barva, n=None, hladce=True):
    m = bpy.data.meshes.new(jm); m.from_pydata(V.tolist(), [], T.tolist()); m.update(); o = bpy.data.objects.new(jm, m); bpy.context.scene.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    # správná strana ploch: ven
    import bmesh
    b = bmesh.new(); b.from_mesh(m); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(m); b.free()
    if n and len(m.polygons) > n: d = o.modifiers.new("d", "DECIMATE"); d.ratio = n/len(m.polygons); bpy.ops.object.modifier_apply(modifier="d")
    P = np.empty(len(m.vertices)*3); m.vertices.foreach_get("co", P); P = P.reshape(-1, 3); N = np.empty_like(P).ravel(); m.vertices.foreach_get("normal", N); C = barva(P, N.reshape(-1, 3)).astype(np.float32)
    a = m.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", C.ravel()); m.color_attributes.active_color = a
    u = m.uv_layers.new(name="UV"); L = np.empty(len(m.loops), np.int32); m.loops.foreach_get("vertex_index", L); uv = np.stack([P[L, 0]*.7+P[L, 1]*.35, P[L, 2]*.7+P[L, 1]*.2], 1); u.data.foreach_set("uv", uv.ravel().astype(np.float32))
    m.polygons.foreach_set("use_smooth", [hladce]*len(m.polygons)); nech.append(o); print(jm, len(m.polygons), P.min(0).round(2), P.max(0).round(2)); return o
def rgba(n, c, a): o = np.empty((n, 4)); o[:, :3] = c; o[:, 3] = a; return o
# ---------------------------------------------------------------- pavouk, rozpětí asi 1,5 m
def telo(P):
    f = elip(P, (0, -.06, 0), (.115, .15, .075)); f = smin(f, elip(P, (0, .23, .045), (.15, .20, .135)), .035); f = smin(f, elip(P, (0, .075, .005), (.035, .06, .032)), .03)
    for s in (-1, 1):
        f = smin(f, kapsle(P, (s*.035, -.19, .0), (s*.042, -.245, -.045), .032, .026), .02); f = smin(f, kapsle(P, (s*.042, -.250, -.05), (s*.030, -.238, -.115), .013, .003), .006)   # klepítka
        f = smin(f, kapsle(P, (s*.075, -.17, -.01), (s*.10, -.27, .015), .017, .014), .012); f = smin(f, kapsle(P, (s*.10, -.27, .015), (s*.075, -.36, -.055), .014, .009), .01)       # makadla
        for y in (-.14, -.085, -.03, .025): f = smin(f, elip(P, (s*.105, y, -.012), (.035, .026, .026)), .02)
        f = smin(f, kapsle(P, (s*.018, .42, .02), (s*.022, .455, .015), .012, .006), .01)
    return f+hluk(P, 26)*.0022+hluk(P, 60, 2)*.0012
def b_telo(P, N):
    c = rgba(len(P), (.050, .034, .022), .55); z = ss(.0, .04, P[:, 1]); vz = ss(.02, .0, np.abs(np.abs(P[:, 0])-.05-.03*np.sin(P[:, 1]*42)))*ss(.05, .12, P[:, 2])*z     # kresba na zadečku
    c[:, :3] = c[:, :3]*(1+hluk(P, 40, 3)[:, None]*.35)+vz[:, None]*np.array([.17, .115, .055]); br = ss(.03, .0, np.abs(P[:, 0]))*(1-z); c[:, :3] += br[:, None]*np.array([.05, .035, .02])
    k = ss(-.20, -.235, P[:, 1])*ss(-.03, -.06, P[:, 2]); c[:, :3] = c[:, :3]*(1-k[:, None])+k[:, None]*np.array([.03, .008, .005]); c[:, 3] = .55-.4*k; return c
V, T = pole((-.2, -.42, -.15), (.2, .48, .22), .0075, telo); objekt("pavouk_telo", V, T, b_telo, 5200)
def koule(S):
    Vs, Ts, k = [], [], 0
    for c, r in S:
        a = np.array([[math.sin(v)*math.cos(u), math.sin(v)*math.sin(u), math.cos(v)] for v in np.linspace(0, math.pi, 7) for u in np.linspace(0, 2*math.pi, 9)[:-1]]); Vs.append(a*r+np.array(c))
        for i in range(6):
            for j in range(8): p, q = i*8+j, i*8+(j+1) % 8; Ts += [[k+p, k+q, k+q+8], [k+p, k+q+8, k+p+8]]
        k += len(a)
    return np.concatenate(Vs), np.array(Ts)
V, T = koule([((s*x, y, z), r) for s in (-1, 1) for x, y, z, r in ((.018, -.193, .042, .0125), (.047, -.180, .040, .0095), (.030, -.170, .060, .008), (.062, -.155, .050, .007))]); objekt("pavouk_oci", V, T, lambda P, N: rgba(len(P), (.035, .004, .003), .05))
def noha(jm, ra, rb, zes, tm):
    """článek nohy délky 1 podél +Y, šířka v metrech; hra ho protáhne na skutečnou délku"""
    def f(P): q = P*[1, .42, 1]; return kapsle(q, (0, 0, 0), (0, .42, 0), ra, rb)+hluk(q, 55)*.0016+hluk(q, 120, 1)*.0009
    V, T = pole((-.05, -.1, -.05), (.05, 1.1, .05), .0082, f); objekt(jm, V, T, lambda P, N: np.concatenate([(np.array([.052, .036, .023])*(1+hluk(P*[1, .4, 1], 45, 3)[:, None]*.4)+np.array([.10, .065, .032])*(ss(.12, .0, np.abs(P[:, 1:2]-zes))*tm)), np.full((len(P), 1), .55)], 1), 380)
noha("pavouk_stehno", .021, .017, .93, 1.); noha("pavouk_holen", .017, .011, .9, .8); noha("pavouk_chodidlo", .011, .004, .5, .5)
# chlupy nohou a zad jako tenké jehlany
rg = np.random.default_rng(2)
def jehly(jm, B, D, l, r):
    Vs, Ts = [], []
    for i, (b, d) in enumerate(zip(B, D)): x = np.cross(d, [.3, .5, .8]); x /= np.linalg.norm(x); y = np.cross(d, x); Vs += [b+x*r, b-x*.5*r+y*.8*r, b-x*.5*r-y*.8*r, b+d*l*rg.uniform(.6, 1.2)]; k = i*4; Ts += [[k, k+1, k+3], [k+1, k+2, k+3], [k+2, k, k+3]]
    return np.array(Vs), np.array(Ts)
o = bpy.data.objects["pavouk_telo"]; m = o.data; i = rg.choice(len(m.vertices), 900); B = np.array([m.vertices[int(k)].co for k in i]); D = np.array([m.vertices[int(k)].normal for k in i])+np.array([0, .7, .2]); D /= np.linalg.norm(D, axis=1)[:, None]; V, T = jehly("", B, D, .026, .0011); objekt("pavouk_chlupy", V, T, lambda P, N: rgba(len(P), (.10, .070, .042), .7), None, False)
t = rg.uniform(.03, .97, 130); a = rg.uniform(0, 6.283, 130); B = np.stack([np.cos(a)*.015, t, np.sin(a)*.015], 1); D = np.stack([np.cos(a), np.full(130, .5), np.sin(a)], 1); D /= np.linalg.norm(D, axis=1)[:, None]; V, T = jehly("", B, D, .020, .0009); objekt("pavouk_chlup_nohy", V, T, lambda P, N: rgba(len(P), (.10, .070, .042), .7), None, False)
# ---------------------------------------------------------------- runový kámen se skutečně vyrytými znaky
TAH = {"f": [(0, 0, 0, 1), (0, .95, .45, 1.15), (0, .6, .4, .8)], "u": [(0, 0, 0, 1), (0, 1, .45, .7), (.45, .7, .45, 0)], "th": [(0, 0, 0, 1), (0, .78, .38, .5), (.38, .5, 0, .22)], "a": [(0, 0, 0, 1), (0, 1, .4, .75), (0, .68, .4, .43)], "r": [(0, 0, 0, 1), (0, 1, .4, .78), (.4, .78, 0, .5), (0, .5, .42, 0)], "k": [(.4, 1, 0, .5), (0, .5, .4, 0)], "g": [(0, 0, .5, 1), (.5, 0, 0, 1)], "h": [(0, 0, 0, 1), (.45, 0, .45, 1), (0, .65, .45, .4)], "n": [(.2, 0, .2, 1), (0, .62, .42, .4)], "i": [(.2, 0, .2, 1)], "s": [(.35, 1, .05, .68), (.05, .68, .35, .36), (.35, .36, .05, 0)], "t": [(.2, 0, .2, 1), (.2, 1, 0, .72), (.2, 1, .42, .72)], "b": [(0, 0, 0, 1), (0, 1, .35, .77), (.35, .77, 0, .5), (0, .5, .35, .25), (.35, .25, 0, 0)], "m": [(0, 0, 0, 1), (.5, 0, .5, 1), (0, 1, .5, .55), (.5, 1, 0, .55)], "l": [(0, 0, 0, 1), (0, 1, .35, .72)], "o": [(.25, 1, 0, .68), (0, .68, .25, .4), (.25, .4, .5, .68), (.5, .68, .25, 1), (.25, .4, 0, 0), (.25, .4, .5, 0)]}
def runy(x, z, text, x0, z0, v):
    d = np.full(len(x), 9.)
    for r, radek in enumerate(text):
        cx = x0
        for znak in radek:
            for a, b, c, e in TAH[znak]: ax, az, bx, bz = cx+a*v*.62, z0-r*v*1.5+b*v, cx+c*v*.62, z0-r*v*1.5+e*v; q = np.clip(((x-ax)*(bx-ax)+(z-az)*(bz-az))/((bx-ax)**2+(bz-az)**2), 0, 1); d = np.minimum(d, np.hypot(x-ax-q*(bx-ax), z-az-q*(bz-az)))
            cx += v*.62*(max(max(t[0], t[2]) for t in TAH[znak])+.38)
    return d
TEXT = [["th", "u", "r"], ["g", "a", "r", "t"], ["h", "a", "l", "l"], ["s", "t", "i", "n"]]
def kamen(P):
    x, y, z = P.T; w = .47*(1-.30*ss(.9, 2.3, z)); q = np.stack([np.abs(x+.05*np.sin(z*1.7))-w, np.abs(y)-.15-.05*np.cos(z*1.3), np.abs(z-.95)-1.28+.22*np.abs(x)*2], 1); f = np.minimum(q.max(1), 0)+np.linalg.norm(np.maximum(q, 0), axis=1)-.055
    f += hluk(P, 2.1)*.05+hluk(P, 6, 1)*.022+np.abs(hluk(P, 15, 2))*.012+hluk(P, 38, 3)*.004; d = runy(x, z, TEXT, -.30, 1.62, .21); return np.where(y < 0, f+.024*ss(.024, .006, d), f)
def b_kamen(P, N):
    d = runy(P[:, 0], P[:, 2], TEXT, -.30, 1.62, .21); n = hluk(P, 3, 5)*.5+hluk(P, 11, 6)*.5; c = np.array([.17, .165, .155])*(1+n[:, None]*.35); l = ss(.15, .55, hluk(P, 7, 8)+N[:, 2]*.35); c = c*(1-l[:, None]*.75)+l[:, None]*.75*np.array([.17, .19, .09]); m = ss(.7, .0, P[:, 2]+hluk(P, 4, 9)*.3)*.7; c = c*(1-m[:, None])+m[:, None]*np.array([.045, .062, .02])
    r = ss(.026, .012, d)*(P[:, 1] < 0); c = c*(1-r[:, None]*.6); return np.concatenate([c, (.95-r*.9)[:, None]], 1)
V, T = pole((-.75, -.4, -.45), (.75, .4, 2.5), .0125, kamen); objekt("runa", V, T, b_kamen, 26000)
# ---------------------------------------------------------------- ruda na stěně: lůžko a kusy v něm (kusy mají alfu 0)
def ruda(P):
    f = elip(P, (0, 0, -.06), (.34, .30, .13))+hluk(P, 7)*.05+np.abs(hluk(P, 15, 2))*.03; return f
rr = np.random.default_rng(8); KU = [(np.array([math.cos(a)*r, math.sin(a)*r*.85, .045+rr.uniform(-.02, .03)-r*r*.55]), rr.uniform(.035, .075)) for a, r in zip(rr.uniform(0, 6.28, 17), np.sqrt(rr.uniform(0, 1, 17))*.27)]
def kusy(P):
    f = np.full(len(P), 9.)
    for c, r in KU: q = P-c; n = rr0(c); f = np.minimum(f, np.max(np.abs(q@n), axis=1)-r*.75)
    return f+hluk(P, 20, 4)*.010
def rr0(c): g = np.random.default_rng(int(abs(c[0]*1e5))+3); Q, _ = np.linalg.qr(g.normal(size=(3, 3))); return Q
V, T = pole((-.42, -.38, -.25), (.42, .38, .16), .013, ruda); objekt("ruda_lozisko", V, T, lambda P, N: rgba(len(P), (.13, .12, .11), .9), 2600); V, T = pole((-.42, -.38, -.12), (.42, .38, .2), .0095, kusy); objekt("ruda_kusy", V, T, lambda P, N: rgba(len(P), (1, 1, 1), .4), 2600, False)
# ---------------------------------------------------------------- krumpáč, oštěp; násada podél Z, hlava nahoře
def krumpac(P):
    x, y, z = P.T; f = kapsle(P*[1, .8, 1], (0, 0, -.42), (0, 0, .30), .016, .018)
    k = np.stack([x, y, z-.27+x*x*.55], 1); h = np.stack([np.abs(k[:, 0])-.30, np.abs(k[:, 1])-.018*(1-.75*np.abs(x)/.30), np.abs(k[:, 2])-.024*(1-.80*np.abs(x)/.30)], 1); g = np.minimum(h.max(1), 0)+np.linalg.norm(np.maximum(h, 0), axis=1)-.002; g = np.minimum(g, np.stack([np.abs(x)-.036, np.abs(y)-.029, np.abs(z-.27)-.036], 1).max(1)-.003); return np.minimum(f, g)
def kov(P, zel): o = ss(.16, .31, np.abs(P[:, 0]))[:, None]; c = np.where(zel[:, None], np.array([.050, .050, .054])*(1+hluk(P, 40)[:, None]*.6)*(1+1.9*o), np.array([.115, .068, .034])*(1+.45*hluk(P*[1, 1, .12], 90, 2)[:, None])); return np.concatenate([c, np.where(zel, .1, .8)[:, None]], 1)
V, T = pole((-.33, -.05, -.46), (.33, .05, .34), .0042, krumpac); objekt("krumpac", V, T, lambda P, N: kov(P, (np.abs(P[:, 0]) > .024) | ((P[:, 2] > .228) & (P[:, 2] < .312) & (np.abs(P[:, 1]) > .017))), 7000)
def hrot(P):
    x, y, z = P.T; s = .036*ss(1.0, .80, z)*ss(.62, .70, z); f = np.maximum(np.abs(x)/1.+np.abs(y)*3.2-s, np.maximum(.62-z, z-1.0)); return np.minimum(kapsle(P, (0, 0, -.85), (0, 0, .66), .0145, .013), f*.7)
def b_hrot(P, N): z = P[:, 2] > .665; c = kov(P, z); v = (np.abs(P[:, 2]-.63) < .035); c[v, :3] = np.array([.16, .12, .07]); return c
V, T = pole((-.05, -.03, -.9), (.05, .03, 1.02), .0040, hrot); objekt("ostep", V, T, b_hrot, 4200)
# ---------------------------------------------------------------- netopýr: tělo a blány, křídla ohýbá shader podle x
V = [(0, -.05, .012), (0, .05, 0), (.012, 0, -.008), (-.012, 0, -.008), (0, 0, .018), (.006, -.045, .028), (-.006, -.045, .028)]; T = [(0, 2, 4), (0, 4, 3), (0, 3, 2), (1, 4, 2), (1, 3, 4), (1, 2, 3), (0, 4, 5), (0, 6, 4)]
for s in (-1, 1): k = len(V); V += [(s*.01, -.03, .01), (s*.07, -.055, .012), (s*.16, -.03, .008), (s*.10, .03, .004), (s*.05, .03, .004), (s*.01, .04, .004)]; T += [(k, k+1, k+5), (k+1, k+4, k+5), (k+1, k+3, k+4), (k+1, k+2, k+3)]
objekt("netopyr", np.array(V), np.array(T), lambda P, N: rgba(len(P), (.035, .026, .022), .8), None, False)
# ---------------------------------------------------------------- padák: vrchlík ze 16 dílů, šňůry se sbíhají pod ním v počátku
V, T = [], []; nu, nv = 64, 9
for j in range(nv+1):
    v = j/nv*1.32; 
    for i in range(nu): u = i/nu*2*math.pi; z = 1-.045*abs(math.cos(u*8))*math.sin(v)**2; V.append((math.sin(v)*math.cos(u)*2.4*z, math.sin(v)*math.sin(u)*2.4*z, 3.4+math.cos(v)*1.9*(1+.03*abs(math.cos(u*8))*math.sin(v))))
T = [t for j in range(nv) for i in range(nu) for t in ((j*nu+i, (j+1)*nu+i, (j+1)*nu+(i+1) % nu), (j*nu+i, (j+1)*nu+(i+1) % nu, j*nu+(i+1) % nu))]
objekt("padak", np.array(V), np.array(T), lambda P, N: np.concatenate([np.where((np.floor(np.arctan2(P[:, 1], P[:, 0])/math.pi*8) % 2 == 0)[:, None], np.array([.80, .28, .05]), np.array([.70, .68, .62])), np.full((len(P), 1), .9)], 1))
B = [np.array([math.cos(u)*2.31, math.sin(u)*2.31, 3.86]) for u in np.arange(16)*2*math.pi/16]; Vs, Ts = [], []
for i, b in enumerate(B): x = np.array([-b[1], b[0], 0])/2.31*.004; e = np.array([b[0]*.12, b[1]*.12, .25]); k = i*4; Vs += [b-x, b+x, e+x, e-x]; Ts += [[k, k+1, k+2], [k, k+2, k+3]]
objekt("padak_snury", np.array(Vs), np.array(Ts), lambda P, N: rgba(len(P), (.6, .58, .52), .9), None, False)
for o in list(bpy.data.objects):
    if o not in nech: bpy.data.objects.remove(o)
f = f"{OUT}/jeskynni.glb"; bpy.ops.export_scene.gltf(filepath=f, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True); print(os.path.getsize(f)//1024, "KB")
