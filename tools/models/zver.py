"""Zvěř na břehu: jelen, laň, vlk a medvěd. Sjednotí osy a měřítko, dá kostru vhodnou pro krok na nerovném terénu, barvu srsti a délku chlupů.
Pohyb počítá hra (scripts/zver.gd), srst kreslí shaders/srst.gdshader.
usage: python zver.py <jelen|lan|vlk|medved> <zdrojový glb nebo -> <výstup.glb> [náhled.png]     (potřebuje bpy a numpy)
Osy při práci: X vpravo, Y vzad, Z nahoru (v Godotu hledí model k +Z, Y nahoru). Délka chlupu v alfě barvy: 0 = lesklé oko a čenich, 0,005 = rohovina."""
import bpy, bmesh, sys, math, numpy as np
from mathutils import Vector as V, Matrix, kdtree
argv = [a for a in sys.argv if not a.startswith("--")]; DR, SRC, OUT = argv[1:4]; NAHLED = argv[4] if len(argv) > 4 else None
rg = np.random.default_rng(5)
def log(*a): print(*a, flush=True)
def smooth(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def hluk(P, f, s=0):
    """hladký šum v prostoru, -1 až 1"""
    q = P*f + 17.3*s; i = np.floor(q).astype(np.int64); r = q-i; r = r*r*(3-2*r); o = np.zeros(len(P))
    for c in range(8):
        d = np.array([(c >> k) & 1 for k in range(3)]); j = i+d
        h = (j[:, 0]*73856093 ^ j[:, 1]*19349663 ^ j[:, 2]*83492791) & 0x7FFFFFFF; h = (h*1103515245+12345) & 0x7FFFFFFF
        o += (h/0x3FFFFFFF-1)*np.prod(np.where(d, r, 1-r), axis=1)
    return o
bpy.ops.wm.read_factory_settings(use_empty=True)
def aktivni(o):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
def spoj(L):
    bpy.ops.object.select_all(action="DESELECT")
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active = L[0]; bpy.ops.object.join(); return bpy.context.view_layer.objects.active
def nacti():
    bpy.ops.import_scene.gltf(filepath=SRC); L = []
    dg = bpy.context.evaluated_depsgraph_get()
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        e = o.evaluated_get(dg); m = bpy.data.meshes.new_from_object(e, preserve_all_data_layers=True, depsgraph=dg); m.transform(o.matrix_world); m.materials.clear()
        n = bpy.data.objects.new(o.name, m); bpy.context.scene.collection.objects.link(n); n["mat"] = o.material_slots[0].name if o.material_slots else ""; L.append(n)
    for o in list(bpy.data.objects):
        if o not in L: bpy.data.objects.remove(o)
    return L
def body(o): a = np.empty(len(o.data.vertices)*3); o.data.vertices.foreach_get("co", a); return a.reshape(-1, 3)
def nastav(o, P): o.data.vertices.foreach_set("co", P.ravel()); o.data.update()
def zjednodus(o, n):
    aktivni(o); k = sum(len(p.vertices)-2 for p in o.data.polygons)
    if k > n: d = o.modifiers.new("d", "DECIMATE"); d.ratio = n/k; bpy.ops.object.modifier_apply(modifier="d")
    log("trojúhelníků", k, "->", sum(len(p.vertices)-2 for p in o.data.polygons))
def ostrovy(o):
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); lab = np.full(len(bm.verts), -1); n = 0
    for v in bm.verts:
        if lab[v.index] >= 0: continue
        st = [v]; lab[v.index] = n
        while st:
            x = st.pop()
            for e in x.link_edges:
                y = e.other_vert(x)
                if lab[y.index] < 0: lab[y.index] = n; st.append(y)
        n += 1
    bm.free(); return lab, n
# ---------------------------------------------------------------- vlastní tělo z vyhlazených válců a elipsoidů
def z_kapsli(K, res, k=.05):
    """K: [(a, b, ra, rb)] v metrech, výsledek je uzavřená hladká síť"""
    A = np.array([x[0] for x in K], float); B = np.array([x[1] for x in K], float); R0 = np.array([x[2] for x in K], float); R1 = np.array([x[3] for x in K], float)
    KK = np.array([x[4] if len(x) > 4 else k for x in K], float)
    lo = np.minimum(A, B).min(0)-max(R0.max(), R1.max())-.05; hi = np.maximum(A, B).max(0)+max(R0.max(), R1.max())+.05; lo[2] = max(lo[2], -.03)
    n = np.ceil((hi-lo)/res).astype(int)+1; g = [lo[i]+np.arange(n[i])*res for i in range(3)]
    F = np.full(tuple(n), 9., np.float32); X, Y = np.meshgrid(g[0], g[1], indexing="ij")
    for z in range(n[2]):
        P = np.stack([X, Y, np.full_like(X, g[2][z])], -1); f = np.full(X.shape, 9.)
        for i in range(len(K)):
            d = B[i]-A[i]; L = max((d*d).sum(), 1e-9); t = np.clip(((P-A[i])@d)/L, 0, 1); q = np.sqrt(((P-A[i]-t[..., None]*d)**2).sum(-1))-(R0[i]+(R1[i]-R0[i])*t)
            h = np.clip(.5+.5*(f-q)/KK[i], 0, 1); f = f*(1-h)+q*h-KK[i]*h*(1-h)
        F[:, :, z] = f
    return F, lo, res
def plocha(F, lo, res):
    """povrchová síť: metoda povrchových krychlí se středem v průměru průsečíků"""
    s = F < 0; idx = -np.ones(tuple(np.array(F.shape)-1), np.int64); c = np.zeros(idx.shape, np.int32)
    for a in (0, 1):
        for b in (0, 1):
            for d in (0, 1): c += s[a:F.shape[0]-1+a, b:F.shape[1]-1+b, d:F.shape[2]-1+d]
    akt = (c > 0) & (c < 8); I = np.argwhere(akt); idx[akt] = np.arange(len(I)); S = np.zeros((len(I), 3)); N = np.zeros(len(I))
    for a in range(8):
        for ax in range(3):
            if (a >> ax) & 1: continue
            o0 = np.array([(a >> k) & 1 for k in range(3)]); o1 = o0.copy(); o1[ax] = 1
            f0 = F[tuple((I+o0).T)]; f1 = F[tuple((I+o1).T)]; m = (f0 < 0) != (f1 < 0); t = np.where(m, f0/np.where(m, f0-f1, 1), 0)
            p = o0+0.; q = np.repeat(p[None], len(I), 0); q[:, ax] += t; S[m] += q[m]; N[m] += 1
    P = lo+(I+S/N[:, None])*res; Q = []
    for ax in range(3):
        u, v = (ax+1) % 3, (ax+2) % 3; sl0 = [slice(None)]*3; sl1 = [slice(None)]*3; sl0[ax] = slice(0, -1); sl1[ax] = slice(1, None)
        zm = s[tuple(sl0)] != s[tuple(sl1)]; E = np.argwhere(zm); E = E[(E[:, u] > 0) & (E[:, v] > 0) & (E[:, u] < F.shape[u]-1) & (E[:, v] < F.shape[v]-1)]
        du = np.zeros(3, int); dv = np.zeros(3, int); du[u] = 1; dv[v] = 1
        q = np.stack([idx[tuple((E-du-dv).T)], idx[tuple((E-dv).T)], idx[tuple(E.T)], idx[tuple((E-du).T)]], 1); vn = s[tuple(E.T)]; q[~vn] = q[~vn][:, ::-1]; Q.append(q)
    m = bpy.data.meshes.new("telo"); m.from_pydata(P.tolist(), [], np.concatenate(Q).tolist()); m.update(); o = bpy.data.objects.new("telo", m); bpy.context.scene.collection.objects.link(o); return o
def zrc(L): return L+[((-x[0][0], *x[0][1:]), (-x[1][0], *x[1][1:]), *x[2:]) for x in L if abs(x[0][0]) > 1e-6 or abs(x[1][0]) > 1e-6]
def parohy(k=1.):
    """desaterák: kmen lodyhy, očník, nadočník, opěrák a koruna"""
    L = []; b = V((.055, 0, 0))
    kmen = [V((.050, .0, .0)), V((.10, .06, .13)), V((.20, .11, .28)), V((.275, .10, .45)), V((.285, .04, .60)), V((.26, -.01, .70))]; r = [.021, .019, .018, .016, .014, .009]
    def drah(P, R):
        for i in range(len(P)-1): L.append((tuple(P[i]*k), tuple(P[i+1]*k), R[i]*k, R[i+1]*k, .010))
    drah(kmen, r); drah([kmen[0]+V((.005, 0, .015)), V((.085, -.10, .035)), V((.105, -.17, .10)), V((.10, -.19, .17))], [.016, .013, .010, .004])
    drah([V((.085, .045, .09)), V((.14, -.05, .13)), V((.15, -.10, .19))], [.013, .010, .004]); drah([kmen[2], V((.27, .02, .31)), V((.29, -.05, .39))], [.014, .010, .004])
    drah([kmen[4], V((.34, .06, .70)), V((.36, .06, .77))], [.013, .009, .004]); drah([kmen[4], V((.30, .10, .72)), V((.29, .13, .78))], [.012, .008, .004]); return zrc(L)
def drap(c, sm, d, r, n=7):
    """zahnutý dráp"""
    m = bmesh.new(); P = []
    for i in range(5):
        t = i/4; p = V(c)+V(sm)*d*t+V((0, 0, -1))*d*.42*t*t; q = r*(1-t)**.8+.0006; P.append([m.verts.new(p+V((math.cos(6.2832*j/n)*q, 0, math.sin(6.2832*j/n)*q*1.25))) for j in range(n)])
    for a, b in zip(P, P[1:]):
        for j in range(n): m.faces.new((a[j], a[(j+1) % n], b[(j+1) % n], b[j]))
    x = bpy.data.meshes.new("drap"); m.to_mesh(x); o = bpy.data.objects.new("drap", x); bpy.context.scene.collection.objects.link(o); return o
def oko(c, r):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=9, radius=r, location=c); o = bpy.context.object; o.data.transform(o.matrix_world); o.matrix_world = Matrix(); return o
def obarvi(o, rgb, srst):
    """barva srsti (lineární) a délka chlupu v metrech / 0,1"""
    n = len(o.data.vertices); C = np.empty((n, 4), np.float32); C[:, :3] = rgb; C[:, 3] = np.clip(np.asarray(srst)/.1, 0, 1)
    for a in list(o.data.color_attributes): o.data.color_attributes.remove(a)
    a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", C.ravel()); o.data.color_attributes.active_color = a
def pevne(o, kost): o["kost"] = kost; return o
def mix(a, b, t): return a*(1-t[:, None])+np.asarray(b, float)*t[:, None]
def norm(o): o.data.update(); a = np.empty(len(o.data.vertices)*3); o.data.vertices.foreach_get("normal", a); return a.reshape(-1, 3)
CERNA = (.010, .009, .008)
doplnky = []
if DR in ("jelen", "lan"):
    L = nacti(); L = [o for o in L if len(o.data.vertices) > 100]; L.sort(key=lambda o: -len(o.data.vertices)); hl = [o for o in L if max(body(o)[:, 2]) > 104 or min(body(o)[:, 2]) < 0]; t = spoj(hl)
    for o in list(bpy.data.objects):
        if o is not t: bpy.data.objects.remove(o)
    bm = bmesh.new(); bm.from_mesh(t.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002); bm.to_mesh(t.data); bm.free()
    lab, n = ostrovy(t); P = body(t); vel = [((lab == i).sum(), i) for i in range(n)]; trup = max(vel)[1]
    bm = bmesh.new(); bm.from_mesh(t.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.nonzero(lab != trup)[0]], context="VERTS"); bm.to_mesh(t.data); bm.free(); t.data.validate()
    s = .0166 if DR == "jelen" else .0142; P = body(t); P = np.stack([-P[:, 1]-.4, P[:, 0]+15, P[:, 2]+1.9], 1)*s; nastav(t, P)
    # skutečný jelen má kratší nohy vůči trupu a silnější krk v říji; laň štíhlejší krk
    zjednodus(t, 11000); P = body(t); u = P/s # u = původní jednotky: y = x+15, z = z+1.9
    J = lambda x, y, z: V((x*s, (y+15)*s, (z+1.9)*s))
    kr = smooth(66, 80, u[:, 2])*smooth(104, 92, u[:, 2])*smooth(-20, -28, u[:, 1]-0)
    if DR == "jelen": st = np.stack([np.zeros(len(u)), -34+np.clip(u[:, 2]-70, 0, 40)*-.22, u[:, 2]], 1); P += (u-st)*[1, 1, 0]*(.16*kr)[:, None]*s; nastav(t, P)
    N = norm(t); z = u[:, 2]; y = u[:, 1]; h = hluk(P, 9)*.5+hluk(P, 23, 1)*.5
    zad = np.array((.155, .078, .034)) if DR == "lan" else np.array((.135, .067, .031))
    c = np.repeat(zad[None], len(P), 0)*(1+.16*h)[:, None]
    c = mix(c, (.052, .027, .015), smooth(.55, .95, N[:, 2])*smooth(66, 74, z)*.55)                      # tmavší hřbet
    c = mix(c, (.27, .19, .12), smooth(-.35, -.9, N[:, 2])*smooth(38, 48, z)*.8)                          # světlé břicho
    c = mix(c, (.085, .047, .028), smooth(44, 20, z)*.6); c = mix(c, (.040, .027, .020), smooth(9, 3, z)*.9)  # nohy a spěnky
    if DR == "jelen": c = mix(c, (.058, .032, .020), kr*.75)                                               # hříva
    zr = smooth(47, 53, y)*smooth(52, 60, z)*smooth(84, 74, z)*smooth(.1, .6, N[:, 1]); c = mix(c, (.42, .30, .17), zr) # obřitek
    ce = smooth(-36, -52, y)*smooth(92, 100, z); c = mix(c, (.12, .078, .048), ce*.6); c = mix(c, CERNA, smooth(-53.2, -55.2, y)*smooth(94, 97, z)) # nos
    fur = .011+.030*kr*(DR == "jelen")+.004*smooth(40, 55, z)+.012*zr; fur = fur*(1-.72*smooth(44, 30, z))*(1-.65*ce); fur[z < 5.5] = .0005; fur[(y < -54) & (z > 92)] = 0
    obarvi(t, c, fur); t.name = "telo"
    for q in (-1, 1): e = oko(J(q*4.15, -55.7, 100.6), 2.05*s); obarvi(e, CERNA, 0); doplnky.append(pevne(e, "Hlava"))
    if DR == "jelen":
        F, lo, res = z_kapsli(parohy(.92), .0065); a = plocha(F, lo, res); a.data.transform(Matrix.Translation(J(0, -46.5, 109.0))@Matrix.Rotation(-.34, 4, "X")); zjednodus(a, 2600)
        p = body(a); hh = hluk(p, 60); vys = (p[:, 2]-p[:, 2].min())/np.ptp(p[:, 2]); obarvi(a, mix(np.repeat(np.array([[.105, .062, .034]]), len(p), 0)*(1+.35*hh)[:, None], (.40, .33, .23), smooth(.75, 1., vys)*.7), .0005); doplnky.append(pevne(a, "Hlava"))
    Z = {"Kycle": (J(0, 25, 66), J(0, 6, 66)), "Bedra": (J(0, 6, 66), J(0, -12, 64)), "Hrud": (J(0, -12, 64), J(0, -32, 66)), "Krk1": (J(0, -32, 66), J(0, -41, 82)), "Krk2": (J(0, -41, 82), J(0, -46, 98)), "Hlava": (J(0, -46, 98), J(0, -70, 94)),
         "Ocas1": (J(0, 37, 66), J(0, 40, 58)), "UchoL": (J(-5, -44, 104), J(-12, -40, 110)), "UchoP": (J(5, -44, 104), J(12, -40, 110))}
    ROD = {"Bedra": "Kycle", "Hrud": "Bedra", "Krk1": "Hrud", "Krk2": "Krk1", "Hlava": "Krk2", "Ocas1": "Kycle", "UchoL": "Hlava", "UchoP": "Hlava"}
    for q, k in ((-1, "L"), (1, "P")):
        Z["Pr1"+k] = (J(q*7, -31, 59), J(q*8.8, -24.5, 47)); Z["Pr2"+k] = (J(q*8.8, -24.5, 47), J(q*9.4, -26, 25)); Z["Pr3"+k] = (J(q*9.4, -26, 25), J(q*10, -25, 5)); Z["Pr4"+k] = (J(q*10, -25, 5), J(q*10, -30.5, -1))
        Z["Za1"+k] = (J(q*6, 22, 62), J(q*9, 16, 45)); Z["Za2"+k] = (J(q*9, 16, 45), J(q*7.6, 31, 25.5)); Z["Za3"+k] = (J(q*7.6, 31, 25.5), J(q*7.6, 26, 5)); Z["Za4"+k] = (J(q*7.6, 26, 5), J(q*7.6, 20, -1))
elif DR == "vlk":
    L = nacti(); s = .0098; pr = lambda P: P/100*s
    L = {o["mat"].split(".")[0]: o for o in L}
    for o in L.values(): nastav(o, pr(body(o)))
    for k in list(L):
        if k not in ("Corpo", "Globo_Ocular", "Iris", "Boca_Interna"): bpy.data.objects.remove(L.pop(k))
    t = L["Corpo"]; bm = bmesh.new(); bm.from_mesh(t.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0002); bm.to_mesh(t.data); bm.free(); zjednodus(t, 11000)
    J = lambda x, y, z: V((x*s, -(z+4011)*s, (y-8119.6)*s)); P = body(t); N = norm(t); x, y, z = P.T; h = hluk(P, 11)*.5+hluk(P, 31, 1)*.5
    c = np.repeat(np.array([[.150, .128, .100]]), len(P), 0)*(1+.30*h)[:, None]
    c = mix(c, (.028, .025, .023), np.clip(smooth(.15, .85, N[:, 2]+.35*h)*smooth(.48, .62, z), 0, 1)*.85)       # černé sedlo a hřbet
    c = mix(c, (.36, .31, .25), smooth(-.2, -.8, N[:, 2])*.8); c = mix(c, (.24, .185, .125), smooth(.52, .36, z)*.8)   # světlé břicho, plavé nohy
    hl = smooth(-.55, -.72, y); c = mix(c, (.40, .35, .28), hl*smooth(.70, .64, z)*.9); c = mix(c, (.105, .082, .060), hl*smooth(.72, .79, z)*.7)
    ku = smooth(.78, .92, y); c = mix(c, (.020, .018, .017), ku*.9); c = mix(c, CERNA, smooth(-.915, -.935, y)*smooth(.60, .63, z))
    fur = .034+.030*smooth(-.62, -.45, y)*smooth(-.05, -.25, y)*smooth(.45, .62, z)+.022*smooth(.42, .6, y)*smooth(.7, .5, np.abs(x)*8); fur = fur*(1-.75*smooth(.42, .26, z)*(y < .6))*(1-.80*hl); fur[(y < -.90) & (z > .55)] = 0; fur[z < .015] = .002
    obarvi(t, c, np.clip(fur, 0, .1)); t.name = "telo"
    e = L["Globo_Ocular"]; obarvi(e, (.012, .009, .007), 0); doplnky.append(pevne(e, "Hlava")); e = L["Iris"]; obarvi(e, (.34, .20, .05), 0); doplnky.append(pevne(e, "Hlava")); e = L["Boca_Interna"]; obarvi(e, (.16, .035, .035), 0); doplnky.append(pevne(e, "Hlava"))
    Z = {"Kycle": (J(0, 8201, -4051), J(0, 8201, -4030)), "Bedra": (J(0, 8201, -4030), J(0, 8203, -4000)), "Hrud": (J(0, 8203, -4000), J(0, 8206, -3974)), "Krk1": (J(0, 8206, -3974), J(0, 8202, -3957)), "Krk2": (J(0, 8202, -3957), J(0, 8198, -3943)), "Hlava": (J(0, 8198, -3943), J(0, 8186, -3912)),
         "Ocas1": (J(0, 8200, -4053), J(0, 8178, -4067)), "Ocas2": (J(0, 8178, -4067), J(0, 8157, -4087)), "Ocas3": (J(0, 8157, -4087), J(0, 8150, -4115)), "UchoL": (J(-8.3, 8204, -3938), J(-10, 8214, -3941)), "UchoP": (J(8.3, 8204, -3938), J(10, 8214, -3941))}
    ROD = {"Bedra": "Kycle", "Hrud": "Bedra", "Krk1": "Hrud", "Krk2": "Krk1", "Hlava": "Krk2", "Ocas1": "Kycle", "Ocas2": "Ocas1", "Ocas3": "Ocas2", "UchoL": "Hlava", "UchoP": "Hlava"}
    for q, k in ((-1, "L"), (1, "P")):
        Z["Pr1"+k] = (J(q*13, 8190, -3972), J(q*15, 8168, -3986)); Z["Pr2"+k] = (J(q*15, 8168, -3986), J(q*13, 8138, -3984)); Z["Pr3"+k] = (J(q*13, 8138, -3984), J(q*12.1, 8125, -3981)); Z["Pr4"+k] = (J(q*12.1, 8125, -3981), J(q*12.1, 8121, -3967))
        Z["Za1"+k] = (J(q*11, 8192, -4047), J(q*13, 8166, -4040)); Z["Za2"+k] = (J(q*13, 8166, -4040), J(q*11.8, 8146, -4064)); Z["Za3"+k] = (J(q*11.8, 8146, -4064), J(q*11.8, 8126, -4060)); Z["Za4"+k] = (J(q*11.8, 8126, -4060), J(q*11.8, 8121, -4047))
else:
    K = [((0, -.42, .79), (0, .05, .75), .345, .355), ((0, .05, .75), (0, .52, .77), .355, .325), ((0, -.50, 1.00), (0, -.30, 1.02), .16, .15, .12), ((0, -.55, .88), (0, -.90, .84), .27, .185, .10), ((0, -.93, .855), (0, -1.00, .85), .150, .135, .05),
         ((.062, -.99, .81), (.055, -1.03, .81), .095, .085, .04), ((0, -1.04, .825), (0, -1.255, .770), .088, .052, .035), ((0, -1.05, .775), (0, -1.215, .738), .062, .038, .025), ((0, -1.262, .787), (0, -1.272, .785), .034, .030, .010), ((.055, -1.055, .895), (.05, -1.02, .92), .030, .040, .03),
         ((.118, -.915, .985), (.135, -.905, 1.015), .042, .046, .020), ((.17, -.48, .84), (.235, -.40, .50), .20, .135, .08), ((.235, -.40, .50), (.225, -.445, .15), .128, .092, .05), ((.225, -.455, .085), (.23, -.605, .062), .090, .072, .04),
         ((.15, .46, .74), (.215, .34, .45), .245, .165, .09), ((.215, .34, .45), (.215, .56, .20), .140, .088, .06), ((.215, .56, .20), (.215, .555, .085), .088, .080, .04), ((.215, .555, .070), (.22, .37, .058), .074, .070, .04), ((0, .84, .84), (0, .88, .76), .055, .04, .05)]
    F, lo, res = z_kapsli(zrc(K), .0135, .06); t = plocha(F, lo, res); P = body(t); P[:, 2] = np.maximum(P[:, 2], 0)
    P += norm(t)*(hluk(P, 7)*.008+hluk(P, 3.1, 2)*.014)[:, None]*smooth(-1.0, -.8, P[:, 1])[:, None]; nastav(t, P); zjednodus(t, 11000); P = body(t); N = norm(t); x, y, z = P.T; h = hluk(P, 10)*.5+hluk(P, 27, 1)*.5
    c = np.repeat(np.array([[.082, .046, .024]]), len(P), 0)*(1+.34*h)[:, None]; c = mix(c, (.030, .018, .011), smooth(.60, .25, z)*.85); c = mix(c, (.165, .098, .052), smooth(.2, .9, N[:, 2])*smooth(.75, 1.05, z)*.55)
    hl = smooth(-.95, -1.08, y); c = mix(c, (.135, .088, .052), hl*.75); c = mix(c, CERNA, smooth(-1.262, -1.278, y)*smooth(.765, .775, z))
    fur = .050+.030*smooth(.8, 1.05, z)*smooth(-.75, -.5, y)*smooth(.1, -.1, y)+.012*smooth(.45, .7, z)*smooth(0, .5, y); fur = fur*(1-.62*smooth(.40, .15, z))*(1-.84*hl)*(1-.45*smooth(-.85, -.95, y)); fur[(y < -1.262) & (z > .755)] = 0; fur[z < .012] = .002
    obarvi(t, c, np.clip(fur, 0, .1)); t.name = "telo"; J = lambda x, y, z: V((x, y, z))
    for q in (-1, 1):
        iv = np.argmin(((P-[q*.11, -1.075, .892])**2).sum(1)); e = oko(tuple(P[iv]-N[iv]*.004), .0165); obarvi(e, (.020, .011, .006), 0); doplnky.append(pevne(e, "Hlava"))
        for i in range(5):
            a = (i-2)*.028; d = drap((q*.23+a, -.665+abs(i-2)*.008, .052), (a*1.2, -1, .12), .062, .0085); obarvi(d, (.075, .058, .040), .0005); doplnky.append(pevne(d, "Pr4"+("L" if q < 0 else "P")))
            d = drap((q*.22+a, .305+abs(i-2)*.008, .050), (a*1.2, -1, .05), .036, .0075); obarvi(d, (.075, .058, .040), .0005); doplnky.append(pevne(d, "Za4"+("L" if q < 0 else "P")))
    Z = {"Kycle": (J(0, .56, .82), J(0, .25, .82)), "Bedra": (J(0, .25, .82), J(0, -.10, .82)), "Hrud": (J(0, -.10, .82), J(0, -.52, .88)), "Krk1": (J(0, -.52, .88), J(0, -.74, .87)), "Krk2": (J(0, -.74, .87), J(0, -.92, .86)), "Hlava": (J(0, -.92, .86), J(0, -1.27, .78)),
         "Ocas1": (J(0, .80, .84), J(0, .89, .76)), "UchoL": (J(-.115, -.92, .97), J(-.14, -.90, 1.04)), "UchoP": (J(.115, -.92, .97), J(.14, -.90, 1.04))}
    ROD = {"Bedra": "Kycle", "Hrud": "Bedra", "Krk1": "Hrud", "Krk2": "Krk1", "Hlava": "Krk2", "Ocas1": "Kycle", "UchoL": "Hlava", "UchoP": "Hlava"}
    for q, k in ((-1, "L"), (1, "P")):
        Z["Pr1"+k] = (J(q*.19, -.50, .78), J(q*.235, -.38, .50)); Z["Pr2"+k] = (J(q*.235, -.38, .50), J(q*.225, -.45, .20)); Z["Pr3"+k] = (J(q*.225, -.45, .20), J(q*.225, -.46, .075)); Z["Pr4"+k] = (J(q*.225, -.46, .075), J(q*.23, -.66, .03))
        Z["Za1"+k] = (J(q*.15, .46, .76), J(q*.215, .32, .46)); Z["Za2"+k] = (J(q*.215, .32, .46), J(q*.215, .57, .22)); Z["Za3"+k] = (J(q*.215, .57, .22), J(q*.215, .56, .075)); Z["Za4"+k] = (J(q*.215, .56, .075), J(q*.22, .33, .03))
for k in "LP":
    for n in "234": ROD["Pr"+n+k] = "Pr"+str(int(n)-1)+k; ROD["Za"+n+k] = "Za"+str(int(n)-1)+k
    ROD["Pr1"+k] = "Hrud"; ROD["Za1"+k] = "Kycle"
# ---------------------------------------------------------------- kostra a váhy
ad = bpy.data.armatures.new("Kostra"); ar = bpy.data.objects.new("Kostra", ad); bpy.context.scene.collection.objects.link(ar); aktivni(ar); bpy.ops.object.mode_set(mode="EDIT")
for k, (a, b) in Z.items(): e = ad.edit_bones.new(k); e.head = a; e.tail = b; e.roll = 0
for k, r in ROD.items(): ad.edit_bones[k].parent = ad.edit_bones[r]
bpy.ops.object.mode_set(mode="OBJECT")
P = body(t); W = np.zeros((len(P), len(Z))); jm = list(Z); D = np.zeros_like(W)
for i, k in enumerate(jm):
    a, b = np.array(Z[k][0]), np.array(Z[k][1]); d = b-a; q = np.clip(((P-a)@d)/(d@d), 0, 1); D[:, i] = np.linalg.norm(P-a-q[:, None]*d, axis=1)
bpy.ops.object.select_all(action="DESELECT"); t.select_set(True); ar.select_set(True); bpy.context.view_layer.objects.active = ar; bpy.ops.object.parent_set(type="ARMATURE_AUTO")
gi = {g.index: jm.index(g.name) for g in t.vertex_groups if g.name in jm}
for v in t.data.vertices:
    for g in v.groups:
        if g.group in gi: W[v.index, gi[g.group]] = g.weight
bez = W.sum(1) < .05; log("vrcholy bez vah", int(bez.sum()), "z", len(P))
if bez.any(): # doplní nejbližší kosti
    w = np.exp(-(D[bez]/(D[bez].min(1, keepdims=True)+.02))**2*2.2); W[bez] = w
# noha jedné strany nesmí táhnout druhou
for i, k in enumerate(jm):
    if k[:2] in ("Pr", "Za"): W[:, i] *= smooth(.02, -.015, P[:, 0]) if k[-1] == "L" else smooth(-.02, .015, P[:, 0])
# vyhlazení vah po síti
E_ = np.empty(len(t.data.edges)*2, int); t.data.edges.foreach_get("vertices", E_); E_ = E_.reshape(-1, 2); gr = np.bincount(E_.ravel(), minlength=len(P)).astype(float)
W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
for _ in range(5):
    S_ = np.zeros_like(W); np.add.at(S_, E_[:, 0], W[E_[:, 1]]); np.add.at(S_, E_[:, 1], W[E_[:, 0]]); W = .5*W+.5*S_/np.maximum(gr, 1)[:, None]
tp = np.sort(W, 1)[:, -4][:, None]; W = np.where(W >= tp, W, 0); W /= W.sum(1, keepdims=True); t.vertex_groups.clear()
for i, k in enumerate(jm):
    g = t.vertex_groups.new(name=k)
    for v in np.nonzero(W[:, i] > .004)[0]: g.add([int(v)], float(W[v, i]), "REPLACE")
for o in doplnky:
    g = o.vertex_groups.new(name=o["kost"]); g.add(list(range(len(o.data.vertices))), 1., "REPLACE")
o = spoj([t]+doplnky); o.name = o.data.name = DR; aktivni(o); bpy.ops.object.shade_smooth()
if not any(m.type == "ARMATURE" for m in o.modifiers): o.modifiers.new("a", "ARMATURE").object = ar
o.parent = ar; P = body(o); log(DR, "vrcholů", len(P), "rozměr", np.round(np.ptp(P, 0), 2), "min z", round(P[:, 2].min(), 3))
mt = bpy.data.materials.new("srst"); mt.use_nodes = True; nd = mt.node_tree; ca = nd.nodes.new("ShaderNodeVertexColor"); ca.layer_name = "Col"; nd.links.new(ca.outputs[0], nd.nodes["Principled BSDF"].inputs["Base Color"]); nd.nodes["Principled BSDF"].inputs["Roughness"].default_value = .8; o.data.materials.clear(); o.data.materials.append(mt)
bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); ar.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_animations=False, export_vertex_color="ACTIVE", export_all_influences=False, export_materials="NONE", export_active_vertex_color_when_no_material=True)
if NAHLED:
    sc = bpy.context.scene; cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; c = V(((P.min(0)+P.max(0))/2).tolist()); r = np.ptp(P, 0).max()
    d = V((1, -.45, .22)).normalized(); cam.location = c+d*r*2.1; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = 60
    l = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); l.data.energy = 4; l.rotation_euler = (.8, .5, .3); sc.collection.objects.link(l); w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.5, .55, .6, 1)
    # zkušební póza ověří váhy
    if "POZA" in __import__("os").environ:
        for k, a in (("Pr1L", .5), ("Pr2L", -.9), ("Pr3L", 1.), ("Za1L", -.5), ("Za2L", .5), ("Krk1", .5), ("Hlava", -.3)): b = ar.pose.bones[k]; b.rotation_mode = "XYZ"; b.rotation_euler = (a, 0, 0)
    sc.render.engine = "CYCLES"; sc.cycles.samples = 10; sc.cycles.use_denoising = False; sc.render.threads_mode = "FIXED"; sc.render.threads = 1; sc.render.resolution_x = 620; sc.render.resolution_y = 460; sc.render.filepath = NAHLED; bpy.ops.render.render(write_still=True)
