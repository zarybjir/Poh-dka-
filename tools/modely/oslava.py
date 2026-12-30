"""1. svět, Zrušená oslava: obří věc každého místa a jeho porost. Pohyblivé části jsou vlastní uzly, rozhýbe je game/scripts/oslava/*.
Čelo do -Y (v Godotu +Z), 1 jednotka = 1 m."""
import svety
from svety import *
from prostredi_stavby import okno, dvere
K = "lesk.kov"; H = "hladka"; BAR = [("#c81e4a", "#ff6a8c"), ("#d98a10", "#ffd45a"), ("#2f7ac8", "#7ac4ff"), ("#2f9a5c", "#8ae08e"), ("#7a3cc0", "#c894ff"), ("#d8541c", "#ffa060")]
def pr(m, bm, barvy, k=1., u="", mat=G, seg=0): m.p(bm, mat, BI, shade=pruh(barvy, k), u=u, sh=0, ang=180)
def masle(m, p, s=.5, c=("#c81e4a", "#ff6a8c"), u="", rz=0.):
    """Mašle: dvě oka, uzel a dva cípy."""
    for z in (-1, 1):
        o = [(z*s*x, 0, s*y) for x, y in ((.05, .05), (.45, .52), (.95, .62), (1.05, .28), (.70, .02), (.05, .02))]; m.p(move(tube(curve(o, 4), [s*.10]+[s*.17]*18+[s*.10]*3 if 0 else s*.15, 6), p, (0, 0, rz)), H, *c, u=u, sh=.12)
        m.p(move(flat_shape([(z*s*.05, 0), (z*s*.70, -s*.50), (z*s*.62, -s*.22), (z*s*.95, -s*.28), (z*s*.22, s*.12)][::z], s*.07, .01), p, (0, 0, rz)), H, *c, u=u, sh=.05)
    m.p(ball((s*.20, s*.18, s*.20), p, 2), H, *c, u=u, sh=.1)
def darek(m, x, y, z, s, h, c, c2, u="", rz=0., vzor=0, viko=True, n=3):
    """Krabice s víkem a stuhou; s = šířka, h = výška."""
    A = lambda b: move(b, (x, y, z), (0, 0, rz)); hv = h*.22
    m.p(A(polstar((s, s, h-hv*.6), (0, 0, (h-hv*.6)/2), s*.05, n)), H, *c, u=u if not viko else u.split("|")[0], sh=.22); v = u.split("|")[-1]
    if vzor:
        q = rnd(int(x*10+z*7)+vzor)
        for f in range(4):
            for i in range(3):
                for j in range(2): a = f*pi/2; px = (i-1)*s*.30; pz = (h-hv)*(.28+.42*j); m.p(A(move(ball((s*.062, .012, s*.062), (px+(j % 2)*s*.1-s*.05, -s/2, pz), 0), (0, 0, 0), (0, 0, a))), H, "#fffaf0", u=u.split("|")[0], sh=0, ao=0)
    m.p(A(polstar((s*1.08, s*1.08, hv), (0, 0, h-hv/2), s*.05, n)), H, *c, u=v, sh=.1)
    for a in (0, pi/2): m.p(A(move(polstar((s*.20, s*1.03, h-hv*.7), (0, 0, (h-hv*.7)/2), .02, 2), (0, 0, 0), (0, 0, a))), H, *c2, u=u.split("|")[0], sh=.12); m.p(A(move(polstar((s*.20, s*1.11, hv*1.05), (0, 0, h-hv/2), .02, 2), (0, 0, 0), (0, 0, a))), H, *c2, u=v, sh=0)
    masle(m, A_(x, y, z, 0, 0, h, rz), s*.36, c2, v, rz+pi/4*0)
def A_(x, y, z, a, b, c, rz): return (x+a*math.cos(rz)-b*math.sin(rz), y+a*math.sin(rz)+b*math.cos(rz), z+c)
def plamen_(m, p, s, u=""): m.p(lathe([(0, p[2]-s*.12), (s*.30, p[2]+s*.05), (s*.36, p[2]+s*.32), (s*.20, p[2]+s*.78), (0, p[2]+s*1.35)], 10, (p[0], p[1], 0)), "hladka.svit", "#ffa020", "#fff2a8", u=u, sh=0, ao=0)
def pasek_kruh(m, R, z, r, c, u="", n=40): m.p(lathe([(R-r, z), (R, z-r), (R+r, z), (R, z+r), (R-r, z)], n, cap=False), K, *c, u=u, sh=0)
# ================= 1. hostina =================
def hostina():
    """Prostřený stůl osm metrů dlouhý. Hosté sedí okolo, konvice pustí páru, až se začne."""
    m = Model(); m.uzel("vicko", (.0, .1, 2.62)); L, W, Z = 8.0, 2.1, .84
    ub = fn(polstar((L, W, .10), (0, 0, Z-.05), .05, (24, 7, 1)), lambda v: v); m.p(ub, H, "#f4e8e4", "#fffaf6", sh=0)
    n = 132; per = 2*(L+W)
    def okr(t):      # obvod stolu
        d = t*per
        for a, b, l in (((-L/2, -W/2), (L/2, -W/2), L), ((L/2, -W/2), (L/2, W/2), W), ((L/2, W/2), (-L/2, W/2), L), ((-L/2, W/2), (-L/2, -W/2), W)):
            if d <= l: k = d/l; nx, ny = (b[1]-a[1])/l, -(b[0]-a[0])/l; return Vector((lerp(a[0], b[0], k), lerp(a[1], b[1], k), 0)), Vector((nx, ny, 0))
            d -= l
        return Vector((-L/2, -W/2, 0)), Vector((0, -1, 0))
    bm = bmesh.new(); rad = []
    for j, (z, o) in enumerate(((Z, .0), (Z-.08, .05), (Z*.62, .07), (Z*.34, .10), (.16, .13))):
        r = []
        for i in range(n): p, no = okr(i/n); s = math.sin(i*1.18)*.5+.5; dz = -.10*abs(math.sin(i*pi/6)) if j == 4 else 0; r.append(bm.verts.new((p.x+no.x*(o+s*.05*j*.5), p.y+no.y*(o+s*.05*j*.5), z+dz)))
        rad.append(r)
    for j in range(4): [bm.faces.new([rad[j][i], rad[j+1][i], rad[j+1][(i+1) % n], rad[j][(i+1) % n]]) for i in range(n)]
    ck = lambda co, no: (("#f04a58" if (math.floor((co.x+.0)*1.6)+math.floor(co.y*1.6)) % 2 else "#fff6f2") if co.z > .30 else "#ffd98a"); m.p(bm, H, shade=ck, sh=0, ang=70)
    # koberec na stůl
    m.p(polstar((L*.96, .74, .025), (0, 0, Z+.012), .01, (8, 2, 1)), H, "#7ac0e8", "#a8dcf8", sh=0)
    for s in (-1, 1): m.p(polstar((L*.96, .05, .03), (0, s*.37, Z+.016), .01, (8, 1, 1)), H, "#ffffff", sh=0)
    for i in range(7):      # talíře a hrnky po obou stranách
        for s in (-1, 1):
            x = -3.45+i*1.15; y = s*.74; m.p(lathe([(.10, Z), (.16, Z+.01), (.27, Z+.045), (.28, Z+.055), (.15, Z+.03), (0, Z+.03)], 18, (x, y, 0)), G, *(("#e8e4f4", "#ffffff") if i % 2 else ("#a8d4f0", "#e4f6ff")), sh=0); c = BAR[(i*2+(s > 0)) % 6]
            if (i+(s > 0)) % 3 == 0: m.p(lathe([(.12, Z+.03), (.17, Z+.16), (.15, Z+.17)], 12, (x, y, 0)), H, *c, sh=.1); slehacka(m, (x, y, Z+.17), .15, .15, 2); tresen(m, (x, y, Z+.36), .05)
            elif (i+(s > 0)) % 3 == 1: m.p(lathe([(.08, Z+.03), (.14, Z+.10), (.15, Z+.24), (.13, Z+.24), (.12, Z+.12), (0, Z+.10)], 14, (x, y, 0)), G, *c, sh=.05); m.p(tube(curve([(x+.14, y, Z+.21), (x+.24, y, Z+.18), (x+.14, y, Z+.10)], 4), .018, 5), G, *c)
            else: m.p(ball((.14, .14, .08), (x, y, Z+.08), 2), G, "#a85a1c", "#ffb45a", sh=.1)
    # velká konvice uprostřed, patrový dortík a svícen
    C = ("#2a56b8", "#5a92f0"); m.p(lathe([(.42, Z+.04), (.50, Z+.08), (.86, Z+.48), (.92, Z+.92), (.72, Z+1.36), (.42, Z+1.58), (.40, Z+1.62)], 30, (0, .1, 0)), G, *C, sh=.15); m.p(lathe([(.45, 2.42), (.47, 2.47), (.36, 2.62), (.10, 2.74), (.08, 2.80), (.15, 2.88), (.13, 2.98), (0, 3.02)], 24, (0, .1, 0)), G, "#e8a82a", "#ffe07a", u="vicko", sh=.05)
    m.p(tube(curve([(.70, .1, 1.35), (1.20, .1, 1.45), (1.32, .1, 1.95), (1.55, .1, 2.25)], 6), [.20, .19, .18, .17, .16, .15, .14, .13, .12, .115, .11, .105, .10, .10, .10, .10, .10, .11, .12][:19], 10), G, *C, sh=0); m.p(tube(curve([(-.80, .1, 2.0), (-1.35, .1, 2.05), (-1.45, .1, 1.50), (-.86, .1, 1.25)], 6), .085, 8), G, *C, sh=0)
    for i in range(9): a = TAU*i/9; m.p(move(flat_shape(srdce(.13, 6), .03, 0), P(.90, a, 1.72)+Vector((0, .1, 0)), (0, 0, a+pi/2)), H, "#fff6ec", sh=0, ao=0)
    for x in (-2.35, 2.55):
        z = Z
        for r, h, c in ((.46, .26, BAR[0]), (.33, .24, BAR[1]), (.20, .22, BAR[2])): m.p(lathe([(r*.98, z), (r, z+h*.9), (r*.9, z+h), (0, z+h)], 22, (x, 0, 0)), H, *c, sh=.08); m.p(move(kapky_dolu(r*.98, z+h, 12, int(r*30), (.03, .045), (.03, .10)), (x, 0, 0)), G, "#fff2f4", "#ffffff", sh=0); z += h
        tresen(m, (x, 0, z+.06), .09)
    m.hotovo(ao=.4, dosah=.6)
def konvice_dum():
    """Čajová konvice veliká jako dům: dvířka, okénka, z hubičky jde pára."""
    m = Model(); m.uzel("vicko", (0, 0, 2.75)); C = ("#d8486a", "#ff9ab0"); R = 1.55
    m.p(lathe([(.95, 0), (1.05, .06), (1.10, .18), (1.45, .75), (R, 1.35), (1.42, 1.95), (1.05, 2.48), (.82, 2.66), (.80, 2.74)], 34), G, *C, sh=.22); m.p(lathe([(.88, 2.70), (.95, 2.76), (.80, 3.02), (.28, 3.26), (.18, 3.34), (.30, 3.50), (.26, 3.68), (0, 3.76)], 28), G, "#e8e2f0", "#ffffff", u="vicko", sh=.08)
    m.p(tube(curve([(1.30, 0, 1.0), (2.05, 0, 1.15), (2.20, 0, 1.95), (2.60, 0, 2.40)], 7), list(np.linspace(.36, .19, 21))+[.24], 12), G, *C, sh=0); m.p(tube(curve([(-1.25, 0, 2.20), (-2.25, 0, 2.30), (-2.40, 0, 1.30), (-1.45, 0, .85)], 7), .15, 10), G, *C, sh=0)
    for i in range(12): a = TAU*i/12; m.p(ball((.13, .13, .13), P(R*.955+.02, a, 1.98 if i % 2 else 2.08), 1), G, "#fff4f0", sh=0, ao=0)
    dvere(m, (0, -1.30, .05), .72, 1.10, 0, ("#8a5230", "#d89a5c"), ("#e8dff0", "#ffffff"), n=4); okno(m, (.92, -1.10, 1.52), .42, .46, .72, ("#ffffff", "#ffffff"), truhlik=("#2f7ac8", "#7ac4ff")); okno(m, (-.92, -1.10, 1.52), .42, .46, -.72, ("#ffffff", "#ffffff"), truhlik=("#2f7ac8", "#7ac4ff"))
    m.p(lathe([(1.5, -.02), (1.75, .03), (1.9, .10), (1.84, .12), (1.2, .06), (0, .06)], 36), G, "#e8e2f0", "#ffffff", sh=0); m.hotovo(ao=.5, dosah=1.)
def hrnek_dum():
    """Domek z obráceného hrnku."""
    m = Model(); C = ("#2a7ac0", "#8ad0ff"); m.p(lathe([(1.20, 0), (1.24, .06), (1.18, .4), (1.02, 1.45), (.86, 1.72), (.55, 1.80), (.52, 1.92), (.44, 1.92), (.40, 1.82), (0, 1.82)], 30), G, *C, sh=.2); m.p(tube(curve([(-1.08, 0, 1.30), (-1.75, 0, 1.25), (-1.72, 0, .55), (-1.14, 0, .40)], 6), .12, 9), G, *C, sh=0)
    for i in range(10): a = TAU*i/10; m.p(ball((.12, .12, .12), P(1.10, a, .95+.16*(i % 2)), 1), G, "#fffaf0", sh=0, ao=0)
    dvere(m, (0, -1.13, .0), .58, .92, 0, ("#8a5230", "#d89a5c"), ("#e8dff0", "#ffffff"), n=3); okno(m, (.80, -.80, .95), .34, .38, .78, ("#ffffff", "#ffffff")); m.p(tube(curve([(.2, .1, 1.8), (.25, .1, 2.2), (.42, .1, 2.5)], 4), .10, 8), G, "#e8a82a", "#ffe07a"); m.hotovo(ao=.5, dosah=.8)
def _pribor(druh, h=3.6):
    m = Model(); C = ("#a8b4cc", "#f4f8ff"); m.p(tube([(0, 0, -.2), (0, 0, h*.3), (0, 0, h*.62)], [.16, .10, .07], 8), K, *C, sh=0)
    if druh == 0: m.p(fn(ball((.52, .13, .80), (0, 0, 0), 2), lambda v: Vector((v.x*(1-.18*v.z), v.y-.16*(1-(v.x/.52)**2-(v.z/.8)**2)*(v.y < 0)*-1, v.z+h*.62+.68))), K, *C, sh=0)
    else:
        z = h*.62; m.p(flat_shape([(-.09, z-.05), (.09, z-.05), (.44, z+.36), (.44, z+.62), (-.44, z+.62), (-.44, z+.36)], .10, .03), K, *C, sh=0); [m.p(tube([(x, 0, z+.5), (x, 0, z+1.0), (x*.94, 0, z+1.42)], [.075, .065, .03], 6), K, *C, sh=0) for x in (-.36, -.12, .12, .36)]
    masle(m, (0, -.12, h*.34), .30, BAR[0] if druh == 0 else BAR[2]); m.hotovo(ao=.3)
def lzice_strom(): _pribor(0)
def vidlicka_strom(): _pribor(1)
# ================= 2. kolotoč =================
def _konik(m, u, x, y, z, a, c):
    """Houpací koník z pár oblých dílů, hledí po směru točení."""
    A = lambda b: move(b, (x, y, z), (0, 0, a)); hr = ("#e8a82a", "#ffe88a")
    m.p(A(ball((.46, .24, .26), (0, 0, .62), 2)), G, *c, u=u, sh=.15); m.p(A(tube(curve([(.28, 0, .70), (.44, 0, .98), (.50, 0, 1.16)], 3), [.20, .18, .16, .15, .15, .15, .15], 8)), G, *c, u=u, sh=0); m.p(A(ball((.24, .14, .15), (.62, 0, 1.18), 2)), G, *c, u=u, sh=0); m.p(A(ball((.10, .12, .11), (.80, 0, 1.12), 2)), G, "#ffe6dc", "#fff6f0", u=u, sh=0)
    for s in (-1, 1):
        m.p(A(ball((.045, .03, .055), (.68, s*.125, 1.24), 1)), "hladka.ciste", "#2a1a2c", u=u, sh=0, ao=0); m.p(A(lathe([(.05, 0), (.03, .12), (0, .16)], 6, (.50, s*.08, 1.28))), G, *c, u=u, sh=0)
        for fx, dx in ((.28, .20), (-.28, -.14)): m.p(A(tube([(fx, s*.13, .52), (fx+dx*.7, s*.14, .28), (fx+dx*(1.1 if s > 0 else .3), s*.14, .10)], [.10, .075, .07], 7)), G, *c, u=u, sh=.1)
    m.p(A(tube(curve([(.56, 0, 1.36), (.36, 0, 1.20), (.24, 0, .92)], 4), [.05, .09, .10, .10, .10, .09, .08, .07, .05], 6)), H, *hr, u=u, sh=0); m.p(A(tube(curve([(-.42, 0, .72), (-.66, 0, .74), (-.74, 0, .42)], 4), [.05, .08, .10, .11, .10, .09, .07, .05, .03], 6)), H, *hr, u=u, sh=0); m.p(A(polstar((.36, .52, .10), (-.02, 0, .86), .04, 3)), H, "#c81e4a", "#ff5a7a", u=u, sh=0)
def kolotoc():
    """Kolotoč, na kterém se dá jet: plošina s koníky a pruhovaná střecha se točí, koníci stoupají a klesají."""
    m = Model(); m.uzel("toc"); R = 3.1; [m.uzel("kun_%d" % i, (0, 0, 0), "toc") for i in range(6)]
    m.p(lathe([(R*1.03, -.05), (R*1.03, .16), (R*.98, .20)], 48, cap=False), K, ZL, ZL2, sh=0)
    def vr(co, no):
        r = math.hypot(co.x, co.y); a = math.atan2(co.y, co.x)
        return ("#ffd45a" if r > R*.93 or .95 < r < 1.08 else "#ff8aa6" if int(math.floor(a*12/TAU)) % 2 else "#fff4ea")
    b = bmesh.new(); N = 72; rs = [0, .95, 1.08, 2.0, R*.93, R]; V = [[b.verts.new((r*math.cos(TAU*i/N), r*math.sin(TAU*i/N), .44)) for i in range(N)] for r in rs[1:]]
    for j in range(4): [b.faces.new([V[j][i], V[j+1][i], V[j+1][(i+1) % N], V[j][(i+1) % N]]) for i in range(N)]
    bmesh.ops.split_edges(b, edges=b.edges[:]); m.p(b, G, shade=lambda co, no: vr(co*1, no), u="toc", sh=0, ao=.6); m.p(lathe([(R, .20), (R*1.01, .30), (R, .44)], 48, cap=False), G, "#b81a3c", "#e8405e", u="toc", sh=0)
    for i in range(24): m.p(ball(.055, P(R*1.02, TAU*i/24, .32), 1), "hladka.svit", "#ffe07a", "#fff6c8", u="toc", sh=0, ao=0)
    m.p(lathe([(.78, .44), (.80, .60), (.66, .72), (.62, 2.6), (.74, 2.9), (.92, 3.3), (1.0, 3.6)], 24, cap=False), H, "#5ab0e8", "#b8ecff", u="toc", sh=.1)
    for i in range(6): a = TAU*i/6; m.p(move(flat_shape([(-.20, 1.0), (.20, 1.0), (.20, 1.9), (0, 2.2), (-.20, 1.9)], .05, .02), P(.66, a), (0, 0, a+pi/2)), K, "#fff2c0", "#ffffff", u="toc", sh=0, ao=.3); m.p(move(tube([(-.22, -.03, .95), (.22, -.03, .95), (.22, -.03, 1.92), (0, -.03, 2.26), (-.22, -.03, 1.92), (-.22, -.03, .95)], .035, 5), P(.68, a), (0, 0, a+pi/2)), K, ZL, ZL2, u="toc", sh=0)
    # střecha
    Rs = 2.55; b = bmesh.new(); N = 48; pr_ = [(Rs, 3.72), (Rs*.72, 4.10), (Rs*.40, 4.62), (.16, 5.35)]; V = [[b.verts.new((r*math.cos(TAU*i/N)*(1+.0*j), r*math.sin(TAU*i/N), z)) for i in range(N)] for j, (r, z) in enumerate(pr_)]
    for j in range(3): [b.faces.new([V[j][i], V[j][(i+1) % N], V[j+1][(i+1) % N], V[j+1][i]]) for i in range(N)]
    bmesh.ops.split_edges(b, edges=[e for e in b.edges if abs(e.verts[0].co.z-e.verts[1].co.z) > .01]); m.p(b, H, shade=lambda co, no: "#fff6ee" if int(math.floor((math.atan2(no.y, no.x)+TAU)*12/TAU)) % 2 else "#ee3f5e", u="toc", sh=0, ao=.3, ang=60)
    m.p(lathe([(1.0, 3.55), (Rs*.98, 3.70), (Rs, 3.72)], 48, cap=False), H, "#ffe6d8", "#fff6ee", u="toc", sh=.1)
    for i in range(24): a = TAU*(i+.5)/24; m.p(move(fn(ball((Rs*pi/24*1.02, .05, .26), (0, 0, 0), 1), lambda v: v if v.z < 0 else Vector((v.x, v.y, 0))), P(Rs*.995, a, 3.74), (0, 0, a+pi/2)), H, *(("#c81e4a", "#ff5a7a") if i % 2 else ("#e8a82a", "#ffe07a")), u="toc", sh=0); 
    for i in range(12): m.p(ball(.07, P(Rs*1.03, TAU*i/12, 3.80), 1), "hladka.svit", "#ffe07a", "#fff6c8", u="toc", sh=0, ao=0)
    m.p(ball(.20, (0, 0, 5.42), 2), K, ZL, ZL2, u="toc", sh=0); m.p(flat_shape([(0, 5.55), (0, 6.35), (.75, 6.12), (.10, 5.90), (.05, 5.55)], .04, .01), H, *BAR[2], u="toc", sh=0)
    for i in range(6): a = TAU*i/6+.3; p = P(2.05, a); m.p(tube([p+Vector((0, 0, .44)), p+Vector((0, 0, 3.75))], .045, 7), K, ZL, ZL2, u="toc", sh=0); _konik(m, "kun_%d" % i, p.x, p.y, .50, a+pi/2, [("#e8e0f0", "#ffffff"), ("#e87a9a", "#ffc0d0"), ("#5aa0e0", "#b0e0ff"), ("#e8e0f0", "#ffffff"), ("#6ac07a", "#c0f0b8"), ("#a07ad8", "#e0c8ff")][i])
    m.hotovo(ao=.35, dosah=.8)
def vlajky():
    """Šňůra praporků mezi dvěma tyčemi, šest metrů, vlaje ve větru."""
    m = Model()
    for s in (-1, 1): hul(m, (s*3.0, 0, 0), 2.9, .09, 0, (CE2, BI), k=1.2); m.p(ball(.15, (s*3.0, 0, 2.98), 2), K, ZL, ZL2, sh=0)
    f = lambda t: Vector((lerp(-3, 3, t), 0, 2.85-1.6*t*(1-t))); m.p(tube([f(t) for t in np.linspace(0, 1, 16)], .022, 5), H, "#fff2e0", sh=0)
    for i in range(12): a, b = f((i+.14)/12), f((i+.86)/12); c = (a+b)/2-Vector((0, 0, .50)); m.p(flat_shape([(a.x, a.z), (b.x, b.z), (c.x, c.z)][::-1], .025, 0), "hladka.vitr", *BAR[i % 6], sh=0, ao=0)
    m.hotovo(ao=.2)
# ================= 3. gramofon =================
def gramofon():
    """Gramofon s troubou jako květ. Trouba dýchá do rytmu, klika se točí."""
    m = Model(); m.uzel("trouba", (.55, .5, 1.75)); m.uzel("klika", (1.42, 0, .95)); W = 2.7
    m.p(polstar((W, 2.3, .20), (0, 0, .10), .06, 3), H, "#5a2c1c", "#8a4a2c", sh=0); m.p(polstar((W*.93, 2.1, 1.15), (0, 0, .78), .10, 4), H, "#8a4a24", "#d88a48", sh=.15); m.p(polstar((W, 2.3, .16), (0, 0, 1.42), .06, 3), H, "#6a3420", "#a85a30", sh=0)
    for x in (-.78, 0, .78): m.p(move(flat_shape([(-.28, -.34), (.28, -.34), (.28, .20), (0, .40), (-.28, .20)], .04, .01), (x, -1.06, .78)), H, "#ffcf6a", "#ffe8a8", sh=0); m.p(move(flat_shape(srdce(.17, 7), .05, 0), (x, -1.09, .76)), H, *BAR[0], sh=0)
    m.p(tube(curve([(1.28, 0, .95), (1.62, 0, .95)], 2), .06, 7), K, ZL, ZL2, u="klika", sh=0); m.p(tube([(1.62, 0, .95), (1.62, 0, 1.45)], .06, 7), K, ZL, ZL2, u="klika", sh=0); m.p(tube([(1.58, 0, 1.45), (1.95, 0, 1.45)], .10, 8), G, *BAR[0], u="klika", sh=0)
    O = Vector((.55, .5, 1.5)); dr = [O, O+Vector((0, .25, .55)), O+Vector((-.05, .15, 1.15)), O+Vector((-.25, -.45, 1.75))]; c = curve([tuple(q) for q in dr], 6); m.p(tube(c, list(np.linspace(.16, .26, len(c))), 12), K, ZL, ZL2, u="trouba", sh=0)
    S, D = Vector(c[-1]), Vector((-.30, -.80, .42)).normalized(); up = Vector((0, 0, 1)); X = D.cross(up).normalized(); Y = X.cross(D); N = 48; bm = bmesh.new(); V = []; pf = [(0, .24), (.35, .34), (.75, .56), (1.10, .92), (1.35, 1.42), (1.42, 1.92), (1.34, 2.12)]
    for j, (d, r) in enumerate(pf): V.append([bm.verts.new(S+D*(d-(.10*math.cos(8*TAU*i/N) if j > 3 else 0)*(j-3)*.5)+(X*math.cos(TAU*i/N)+Y*math.sin(TAU*i/N))*r*(1+(.05*(j-2) if j > 2 else 0)*.35*math.cos(8*TAU*i/N))) for i in range(N)])
    for j in range(len(pf)-1): [bm.faces.new([V[j][i], V[j][(i+1) % N], V[j+1][(i+1) % N], V[j+1][i]]) for i in range(N)]
    ot = bmesh.new(); 
    def sh_(co, no):
        q = co-S; d = q.dot(D); a = math.atan2(q.dot(Y), q.dot(X)); r = (q-D*d).length; k = min(1, r/2.1); return [x*y for x, y in zip(lin("#ff5a86" if int(math.floor(a*8/TAU+.5)) % 2 else "#ff9ab4")[:3], [1.05-.55*(1-k)]*3)] if r < 1.98 else lin("#ffe07a")[:3]
    b2 = bm.copy(); bmesh.ops.reverse_faces(b2, faces=b2.faces[:]); bmesh.ops.translate(b2, verts=b2.verts[:], vec=D*-.035); m.p(bm, G, shade=sh_, u="trouba", sh=0, ao=.5, ang=80); m.p(b2, G, shade=lambda co, no: "#ffb84a", u="trouba", sh=0, ao=.5, ang=80)
    # noty na bedně
    m.p(lathe([(.9, 1.50), (.92, 1.55), (.3, 1.56), (0, 1.56)], 32, (-.45, -.25, 0)), G, "#2a1c48", "#4a3478", sh=0); m.p(lathe([(.30, 1.565), (0, 1.57)], 20, (-.45, -.25, 0)), H, *BAR[1], sh=0); m.hotovo(ao=.4, dosah=.8)
def gramodeska():
    """Točící se gramofonová deska, na kterou se dá vyskočit. Poloměr 2,6 m."""
    m = Model(); R = 2.6; N = 96; m.p(lathe([(R*.98, 0), (R, .05), (R, .16), (R*.985, .20)], 64, cap=False), G, "#2a1c48", "#5a40a0", sh=0); b = bmesh.new(); rs = [0.001]+[.78, .84]+[.84+i*.088 for i in range(1, 20)]+[R*.985]; V = [[b.verts.new((r*math.cos(TAU*i/N), r*math.sin(TAU*i/N), .20)) for i in range(N)] for r in rs]
    for j in range(len(rs)-1): [b.faces.new([V[j][i], V[j+1][i], V[j+1][(i+1) % N], V[j][(i+1) % N]]) for i in range(N)]
    bmesh.ops.split_edges(b, edges=b.edges[:]); bs = [lin(q[1])[:3] for q in BAR]
    def f(co, no):
        r, a = math.hypot(co.x, co.y), math.atan2(co.y, co.x)
        if r < .81: return bs[int((a+pi)/TAU*6) % 6] if r > .30 else lin("#fff4e0")[:3]
        k = abs(math.cos(a+.5))**10; return [x*(.8+.35*(int(r/.088) % 2))+.30*k*y for x, y in zip(lin("#4a3488")[:3], bs[int(r/.3) % 6])]
    m.p(b, G, shade=f, sh=0, ao=0); m.p(lathe([(.10, .20), (.10, .42), (.06, .50), (0, .52)], 12), K, ZL, ZL2, sh=0); m.hotovo(ao=.2)
def trubka_strom():
    """Trubka rostoucí ze země: zlatý stonek se smyčkou a zvonem nahoře."""
    m = Model(); m.uzel("zvon", (0, 0, 2.5)); m.p(tube(curve([(0, 0, -.2), (.08, 0, .7), (.46, 0, 1.1), (.40, 0, 1.6), (-.10, 0, 1.55), (-.14, 0, 1.15), (.12, 0, 1.2), (.05, 0, 1.9), (0, 0, 2.55)], 4), .085, 7), K, "#b87a18", "#ffd95e", sh=0); 
    b = lathe([(.09, 2.45), (.14, 2.75), (.26, 3.05), (.50, 3.28), (.80, 3.38), (.84, 3.36), (.78, 3.32), (.46, 3.20), (.20, 2.98), (0, 2.9)], 20); m.p(move(b, (0, 0, 0), (.0, 0, 0)), K, "#d89a22", "#ffe88a", u="zvon", sh=0)
    for i, (x, z) in enumerate(((.17, .9), (.52, 1.35), (-.20, 1.35))): m.p(ball(.075, (x, -.12, z), 1), G, *BAR[i*2], sh=0)
    m.p(list_tvar(.8, .34, .03, 6, ohyb=.3) if 0 else move(list_tvar(.9, .36, .03, 6, ohyb=.4), (0, 0, .1), (.9, 0, .5)), H, "#2f8a4c", "#8ae08e", sh=0); m.p(move(list_tvar(.8, .34, .03, 6, ohyb=.4), (0, 0, .1), (.9, 0, 3.4)), H, "#2f8a4c", "#8ae08e", sh=0); m.hotovo(ao=.3)
# ================= 4. limonáda =================
def fontana_limo():
    """Fontána z poháru limonády: tři mísy, brčko a kolečko pomeranče. Vodu dělá hra."""
    m = Model(); m.uzel("platek", (.95, -.1, 4.5)); C = ("#e8a040", "#ffe6a0")
    for r, z, t in ((2.3, .1, .9), (1.45, 1.75, .55), (.85, 3.0, .42)): m.p(lathe([(r*.25, z-t*.9), (r*.40, z-t*.5), (r*.86, z-.02), (r, z+.22), (r*1.05, z+.30), (r*.98, z+.33), (r*.86, z+.18), (0, z+.12)], 36), G, "#ff9ab8", "#ffe4ec", sh=.12); m.p(lathe([(r*.90, z+.20), (0, z+.21)], 36), "lesk.louze", "#ffb020", "#ffcf4a", sh=0, ao=0); [m.p(ball(r*.07+.03, P(r*1.02, TAU*i/12, z+.34), 1), G, *BAR[i % 6], sh=0) for i in range(12)]
    m.p(lathe([(.42, .3), (.30, .7), (.26, 1.2), (.34, 1.5)], 18, cap=False), G, *C, sh=0); m.p(lathe([(.26, 1.9), (.20, 2.3), (.24, 2.7)], 16, cap=False), G, *C, sh=0); m.p(lathe([(.20, 3.1), (.24, 3.5), (.60, 3.85), (.66, 4.35), (.60, 4.36), (.52, 3.95), (0, 3.9)], 24), G, "#ffb050", "#ffe6a8", sh=0)
    pr(m, tube([(-.10, .05, 3.9), (-.42, .12, 5.2), (-.75, .15, 5.55)], .085, 10), (CE2, BI), 2.2); A = lambda b: move(b, (.55, -.10, 4.55), (0, .15, 0))
    m.p(A(move(lathe([(.62, -.05), (.66, 0), (.62, .05), (0, .05)], 28), (0, 0, 0), (pi/2, 0, 0))), G, "#ff8a1c", "#ffb04a", sh=0); m.p(A(move(lathe([(.55, .055), (.55, .065), (0, .065)], 28), (0, 0, 0), (pi/2, 0, 0))), H, "#fff2c8", sh=0)
    for i in range(8): a = TAU*(i+.5)/8; m.p(A(move(flat_shape([(.05, .0), (.47, -.13), (.51, 0), (.47, .13)], .03, .01), (0, -.075, 0), (0, a, 0))), G, "#ff9a20", "#ffc04a", sh=0, ao=0)
    m.hotovo(ao=.35, dosah=.8)
def kobliha():
    """Plovoucí kobliha s polevou, dá se na ní stát. Horní plocha v nule."""
    m = Model(); R, r = .74, .40; m.p(fn(lathe([(R+r*math.cos(a), r*.72*math.sin(a)) for a in np.linspace(-pi, pi, 17)], 32, cap=False), lambda v: Vector((v.x, v.y, v.z-.30))), G, "#b8702a", "#f0b860", sh=.15)
    N = 64; b = bmesh.new(); V = []
    for j, a in enumerate(np.linspace(.0, pi, 9)): V.append([b.verts.new(P(R+(r+.045)*math.cos(a)*(1+(.10*math.sin(i*TAU*7/N)+.05*math.sin(i*TAU*11/N) if j in (0, 8) else 0)), TAU*i/N, (r+.02)*.74*math.sin(a)-.30+(-.05*math.sin(i*TAU*9/N) if j == 0 else 0))) for i in range(N)])
    for j in range(8): [b.faces.new([V[j][i], V[j+1][i], V[j+1][(i+1) % N], V[j][(i+1) % N]][::-1]) for i in range(N)]
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); m.p(b, G, "#ff7aa8", "#ffc0d8", u="", sh=0, ang=180, cn=.0); q = rnd(4)
    for i in range(34): a = q.uniform(0, TAU); d = R+q.uniform(-.27, .27); z = .74*math.sqrt(max(0, (r+.02)**2-(d-R)**2))-.30; m.p(move(tube([(-.05, 0, 0), (.05, 0, 0)], .020, 5), P(d, a, z+.012), (0, 0, q.uniform(0, pi))), G, BAR[i % 6][1], sh=0, ao=0)
    m.hotovo(ao=.2, zem=False)
def brcko():
    """Porost u limonády: pruhované brčko s kolečkem citronu."""
    m = Model(); C = (("#ffd21f", BI)); pr(m, tube([(0, 0, -.2), (.05, 0, 1.4), (.12, 0, 2.3), (.55, 0, 2.75)], .12, 9), ("#5ac86a", BI), 1.3); A = lambda b: move(b, (.05, -.14, 1.35), (.1, .2, 0)); m.p(A(move(lathe([(.52, -.045), (.56, 0), (.52, .045), (0, .045)], 22), rot=(pi/2, 0, 0))), G, "#e8c01c", "#ffe85a", sh=0); m.p(A(move(lathe([(.46, .05), (.46, .06), (0, .06)], 22), rot=(pi/2, 0, 0))), H, "#fffbe0", sh=0)
    for i in range(7): m.p(A(move(flat_shape([(.05, 0), (.38, -.12), (.42, 0), (.38, .12)], .03, .008), (0, -.07, 0), (0, TAU*i/7, 0))), G, "#ffdc3a", "#fff08a", sh=0, ao=0)
    m.hotovo(ao=.3)
# ================= 5. městečko =================
def _domek_p(c, st, seed, patro=0):
    m = Model(); m.uzel("komin", (.55, .3, 2.6+patro)); W, D, Z = 1.9, 1.6, 1.5+patro; PE = ("#9a5426", "#d8904a") if seed % 2 else ("#b0682e", "#e8a860"); m.p(polstar((W, D, Z), (0, 0, Z/2), .08, 4), "pernik", *PE, sh=.15)
    m.p(flat_shape([(-W/2, Z-.05), (W/2, Z-.05), (0, Z+1.15)], D*.96, .02), "pernik", *PE, sh=0)
    for s in (-1, 1):
        A = lambda b: move(b, (s*(W/4+.10), 0, Z+.56), (0, s*math.atan2(1.2, W/2+.12), 0)); m.p(A(polstar((1.62, D+.42, .14), (0, 0, .06), .06, 4)), G, *st, sh=0); [m.p(A(ball((.10, .10, .07), (-.55+.36*i, -.65+.65*j+(i % 2)*.2, .15), 1)), G, *BAR[(i+j*2+seed) % 6], sh=0) for i in range(4) for j in range(3)]
    for s in (-1, 1): m.p(tube([(x, s*(D/2+.21), z) for x, z in ((-W/2-.24, Z-.16), (0, Z+1.26), (W/2+.24, Z-.16))], .075, 7), G, "#ffe9ee", "#ffffff", sh=0)
    m.p(tube([(0, -D/2-.22, Z+1.27), (0, D/2+.22, Z+1.27)], .13, 8), G, "#ffe9ee", "#ffffff", sh=0)
    dvere(m, (0, -D/2-.03, 0), .56, .92, 0, ("#7a3a20", "#a85a30"), ("#fff0ec", "#ffffff"), n=3); [okno(m, (x, -D/2-.03, .88), .34, .40, 0, ("#ffffff", "#ffffff"), srdicko="#ff5a7a") for x in (-.62, .62)]; [okno(m, (x, -D/2-.03, Z-.35), .36, .42, 0, ("#ffffff", "#ffffff")) for x in ((-.42, .42) if patro else ())]; m.p(move(flat_shape(srdce(.20, 7), .06, 0), (0, -D/2-.03, Z+.42)), G, *BAR[0], sh=0)
    for s in (-1, 1): m.p(tube([(s*W/2, -D/2, .05), (s*W/2, -D/2, Z)], .065, 6), G, "#ffe9ee", "#ffffff", sh=0)
    m.p(lathe([(.17, Z+.55), (.18, Z+1.35), (.23, Z+1.40), (.23, Z+1.52), (.12, Z+1.52)], 12, (.55, .3, 0)), G, *BAR[(seed+3) % 6], sh=.1); m.hotovo(ao=.5, dosah=.7)
def domek_pernik_1(): _domek_p(0, ("#c81e4a", "#ff7a96"), 1)
def domek_pernik_2(): _domek_p(0, ("#2f7ac8", "#8accff"), 2, .9)
def domek_pernik_3(): _domek_p(0, ("#2f9a5c", "#9ae8a0"), 5)
def stromek_pernik():
    m = Model(); hul(m, (0, 0, -.1), .7, .09, 0, (CE2, BI), k=2.4)
    for r, z, h in ((.82, .45, .75), (.62, 1.0, .70), (.40, 1.5, .70)): m.p(lathe([(r*.5, z+.05), (r, z), (r*.96, z+.10), (r*.55, z+h*.55), (.04, z+h)], 14), H, "#3aa05c", "#8ae89a", sh=.1); m.p(lathe([(r*.86, z+.18), (r*1.02, z+.03), (r*1.0, z-.05), (r*.90, z-.02)], 14, cap=False), G, "#ffe9ee", "#ffffff", sh=0); [m.p(ball(.062, P(r*.78, TAU*i/6+z, z+.26), 0), G, *BAR[i], sh=0) for i in range(6)]
    m.p(move(hvezda(.20, .09, 5, .08, .02, 0), (0, 0, 2.28)), K, ZL, ZL2, sh=0); m.hotovo(ao=.35)
def masinka():
    """Perníková mašinka, jede do +X."""
    m = Model(); m.uzel("kola"); PE = ("#9a5426", "#e09a50"); m.p(polstar((1.9, .86, .22), (0, 0, .36), .06, 3), H, "#7a3a20", "#b0623a", sh=0); m.p(move(lathe([(.36, -.02), (.40, 0), (.40, .95), (.34, 1.02), (0, 1.04)], 22), (-.12, 0, .84), (0, pi/2, 0)), G, *BAR[0], sh=0); m.p(polstar((.72, .92, 1.10), (-.60, 0, 1.0), .07, 3), H, *PE, sh=.1); m.p(polstar((.92, 1.10, .14), (-.60, 0, 1.60), .06, 3), G, "#ffe9ee", "#ffffff", sh=0)
    m.p(polstar((.46, .96, .40), (-.60, 0, 1.20), .04, 2), "hladka.svit", *OKNA, sh=0, ao=0); [m.p(move(lathe([(.415, -.03), (.43, 0), (.415, .03)], 22, cap=False), (x, 0, .84), (0, pi/2, 0)), K, ZL, ZL2, sh=0) for x in (.12, .46, .80)]
    m.p(lathe([(.11, 1.18), (.12, 1.55), (.22, 1.72), (.22, 1.80), (.13, 1.80)], 14, (.62, 0, 0)), G, *BAR[1], sh=0); m.p(ball((.12, .12, .10), (.22, 0, 1.28), 2), K, ZL, ZL2, sh=0); m.p(ball((.10, .16, .16), (.94, 0, .86), 2), "hladka.svit", "#ffd060", "#fff6c8", sh=0, ao=0)
    m.p(flat_shape([(.86, .10), (1.28, .10), (.90, .46)], .74, .03), G, *BAR[2], sh=0)
    for x, r in ((-.60, .30), (.10, .24), (.62, .24)):
        for q in (-1, 1): m.uzel("k%d%d" % (int(x*10+10), q+1), (x, q*.47, r)); A = lambda b: move(b, (x, q*.47, r), (pi/2, 0, 0)); u = "k%d%d" % (int(x*10+10), q+1); m.p(A(lathe([(0, -.06), (r, -.06), (r, .06), (0, .06)], 18)), G, "#ffe9ee", "#ffffff", u=u, sh=0); m.p(A(merge(*[move(lat((r*1.5, .07, .15), (0, 0, 0), .02), rot=(0, 0, a)) for a in (0, pi/2)])), G, *BAR[0], u=u, sh=0)
    m.hotovo(ao=.4)
def vagonek():
    """Vagonek z koláčku. Paluba ve výšce 0,5."""
    m = Model(); m.p(polstar((1.5, .96, .24), (0, 0, .38), .07, 3), H, "#9a5426", "#e09a50", sh=0); m.p(polstar((1.44, .92, .05), (0, 0, .49), .02, 2), G, "#ffc0d4", "#ffdce8", sh=0); [m.p(tube([(-.74, q*.48, .52), (.74, q*.48, .52)], .055, 6), G, "#ffe9ee", "#ffffff", sh=0) for q in (-1, 1)]; [m.p(ball(.08, (x, q*.50, .38), 1), G, *BAR[(i+q+1) % 6], sh=0) for i, x in enumerate((-.5, 0, .5)) for q in (-1, 1)]; m.p(tube([(.72, 0, .36), (1.02, 0, .36)], .05, 5), K, ZL, ZL2, sh=0)
    for x in (-.46, .46): [m.p(move(lathe([(0, -.06), (.22, -.06), (.22, .06), (0, .06)], 16), (x, q*.46, .22), (pi/2, 0, 0)), G, *BAR[2], sh=0) for q in (-1, 1)]
    m.hotovo(ao=.4)
def prazec():
    """Kousek kolejí 0,7 m podél X."""
    m = Model(); m.p(polstar((.22, 1.25, .08), (0, 0, .03), .03, 2), H, "#fff0e8", "#ffffff", sh=0); [m.p(lat((.74, .08, .09), (0, q*.46, .09), .02), G, "#a8203c", "#e8486a", sh=0) for q in (-1, 1)]; m.hotovo(ao=.2)
OKNA = ("#ffb040", "#ffe08a")
# ================= 6. balónky =================
def _bal(m, p, r, c, u=""): m.p(fn(ball((r, r, r*1.16), (0, 0, 0), 2), lambda v: Vector((v.x*(1+.16*v.z/r), v.y*(1+.16*v.z/r), v.z)) + Vector(p)), G, *c, u=u, sh=.1); m.p(lathe([(r*.16, p[2]-r*1.34), (r*.05, p[2]-r*1.14)], 7, (p[0], p[1], 0)), G, *c, u=u, sh=0)
def balonky():
    """Trs balónků uvázaný k zemi, každý se kolébá zvlášť."""
    m = Model(); q = rnd(3); m.p(lathe([(.34, 0), (.36, .22), (.22, .32), (0, .32)], 14), G, *BAR[4], sh=.1)
    for i in range(7): a = TAU*i/7+q.uniform(-.2, .2); d = (.0 if i == 6 else .95); h = 2.6+(1.1 if i == 6 else (i % 3)*.42); m.uzel("b%d" % i, (0, 0, .3)); p = P(d, a, h); m.p(tube(curve([(0, 0, .3), (p.x*.35, p.y*.35, h*.5), (p.x, p.y, h-.6)], 4), .016, 4), H, "#fff2e0", u="b%d" % i, sh=0); _bal(m, p, .52, BAR[i % 6], "b%d" % i)
    m.hotovo(ao=.25)
def balonek(): m = Model(); _bal(m, (0, 0, 0), .42, ("#e8e8e8", "#ffffff")); m.p(tube(curve([(0, 0, -.5), (.05, 0, -.9), (-.04, 0, -1.4)], 4), .014, 4), H, "#fff2e0", sh=0); m.hotovo(ao=.1, zem=False)
def vzducholod():
    """Pruhovaná vzducholoď s košem. Dno koše v nule, přední konec do +X."""
    m = Model(); m.uzel("vrtule", (-2.35, 0, .85)); m.uzel("vlajka", (-3.4, 0, 3.4)); Z, L, R = 3.35, 3.9, 1.55; N = 36; b = bmesh.new(); V = []
    for j in range(25): t = -1+2*j/24; r = R*max(.0, 1-abs(t)**2.4)**.5*(1+.10*t)+.02; V.append([b.verts.new((t*L, r*math.cos(TAU*i/N), Z+r*math.sin(TAU*i/N))) for i in range(N)])
    for j in range(24): [b.faces.new([V[j][i], V[j+1][i], V[j+1][(i+1) % N], V[j][(i+1) % N]][::-1]) for i in range(N)]
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); bmesh.ops.split_edges(b, edges=[e for e in b.edges if abs(e.verts[0].co.x-e.verts[1].co.x) > .01]); bs = ["#ff5a7a", "#ffd45a", "#5ab8f0", "#fff6ee"]
    m.p(b, G, shade=lambda co, no: bs[int((math.atan2(no.z, no.y)+TAU+.001)/TAU*12) % 4], sh=0, ao=.3, ang=50)
    for x in (-2.0, 0, 2.0): r = R*(1-abs(x/L)**2.4)**.5*(1+.10*x/L)+.03; m.p(move(lathe([(r, -.05), (r+.05, 0), (r, .05)], 32, cap=False), (x, 0, Z), (0, pi/2, 0)), K, ZL, ZL2, sh=0)
    for a in (0, pi/2, pi, -pi/2): m.p(move(flat_shape([(-3.9, .20), (-2.7, .75), (-2.7, 1.0), (-3.6, 1.75), (-4.2, 1.65)], .10, .03), (0, 0, Z), (a, 0, 0)), H, "#c81e4a", "#ff6a8c", sh=0)
    # koš
    m.p(polstar((2.9, 1.5, .16), (0, 0, -.08), .06, 3), H, "#8a5230", "#cc8a4c", sh=0)
    for s in (-1, 1): m.p(polstar((2.9, .12, .62), (0, s*.72, .30), .05, (8, 1, 3)), "drevo", "#a8602e", "#e8b070", sh=.1); m.p(tube([(-1.45, s*.72, .64), (1.45, s*.72, .64)], .075, 7), H, "#c81e4a", "#ff6a8c", sh=0); m.p(polstar((.12, 1.5, .62), (s*1.42, 0, .30), .05, (1, 5, 3)), "drevo", "#a8602e", "#e8b070", sh=.1)
    for x in (-1.25, 1.25):
        for s in (-1, 1): m.p(tube([(x, s*.70, .6), (x*1.05, s*.95, 2.25)], .035, 5), H, "#fff2e0", sh=0)
    m.p(tube([(-1.45, 0, .55), (-2.30, 0, .85)], .09, 7), K, ZL, ZL2, sh=0); [m.p(move(fn(ball((.10, .16, .62), (0, 0, .55), 2), lambda v: v), (-2.40, 0, .85), (a, 0, 0)), G, *BAR[1], u="vrtule", sh=0) for a in (0, TAU/3, 2*TAU/3)]; m.p(ball(.15, (-2.42, 0, .85), 2), K, ZL, ZL2, u="vrtule", sh=0)
    m.hotovo(ao=.35, zem=False)
# ================= 7. dárky =================
def hora_darku():
    """Hora dárků, pět metrů. Víka vyskakují, až se začne rozbalovat."""
    m = Model(); q = rnd(8); L = [(-1.5, .6, 0, 2.0, 1.5, 0, .2), (.9, .8, 0, 2.3, 1.8, 2, -.15), (-.3, -1.1, 0, 1.5, 1.0, 1, .5), (2.4, -.5, 0, 1.3, 1.1, 4, .3), (-2.7, -.6, 0, 1.1, .9, 3, -.4), (-1.0, .6, 1.5, 1.5, 1.2, 3, -.25), (.75, .7, 1.8, 1.55, 1.2, 5, .35), (-.15, .6, 3.0, 1.35, 1.1, 0, .1), (.0, .6, 4.1, .8, .7, 1, .6)]
    for i, (x, y, z, s, h, c, rz) in enumerate(L): v = i in (2, 3, 4, 8); n = "viko_%d" % (2, 3, 4, 8).index(i) if v else ""; v and m.uzel(n, (x, y, z+h*.8)); darek(m, x, y, z, s, h, BAR[c], BAR[(c+1+i % 2*2) % 6] if i % 3 else ("#fff0e4", "#ffffff"), "|"+n if v else "", rz, i % 2)
    m.hotovo(ao=.5, dosah=.8)
def darek_brana():
    """Obří dárek přes celou cestu. Vybarvený se rozbalí: stěny se rozklopí a víko odletí."""
    m = Model(); m.uzel("viko", (0, 0, 2.0)); S = 2.6; [m.uzel(n, l) for n, l in (("s0", (0, -S/2, 0)), ("s1", (S/2, 0, 0)), ("s2", (0, S/2, 0)), ("s3", (-S/2, 0, 0)))]; W = ("#e8dcd4", "#ffffff")
    for i in range(4):
        A = lambda b: move(b, rot=(0, 0, i*pi/2)); u = "s%d" % i; m.p(A(polstar((S, .12, 2.0), (0, -S/2, 1.0), .04, 3)), H, *W, u=u, sh=.12); m.p(A(polstar((.52, .16, 2.0), (0, -S/2, 1.0), .03, 2)), H, "#c81e4a", "#ff6a8c", u=u, sh=0)
        for a in (-1, 1):
            for z in (.45, 1.05, 1.65): m.p(A(move(hvezda(.17, .08, 5, .04, .01, 0), (a*(.72+.16*(z == 1.05)), -S/2-.08, z))), H, "#ffd45a", u=u, sh=0, ao=0)
    m.p(polstar((S*1.09, S*1.09, .34), (0, 0, 2.05), .07, 3), H, *W, u="viko", sh=0); [m.p(polstar((.52 if a else S*1.11, S*1.11 if a else .52, .36), (0, 0, 2.055), .04, 3), H, "#c81e4a", "#ff6a8c", u="viko", sh=0) for a in (0, 1)]; masle(m, (0, 0, 2.30), .85, ("#c81e4a", "#ff6a8c"), "viko", pi/4); m.hotovo(ao=.35)
def darecek(): m = Model(); darek(m, 0, 0, 0, .8, .62, BAR[2], BAR[1], "", .3, 1, n=1); darek(m, .62, -.35, 0, .5, .45, BAR[0], ("#fff0e4", "#ffffff"), "", -.2, n=1); m.hotovo(ao=.35)
# ================= nástroje oslavní kapely (drží se před tělem, střed v nule) =================
def buben():
    m = Model(); m.p(lathe([(.30, -.20), (.31, 0), (.30, .20)], 28, cap=False), G, "#c81e4a", "#ff6a8c", sh=.1); m.p(lathe([(0, .215), (.27, .215), (.29, .19)], 28), H, "#f0e4d0", "#fffaf0", sh=0); m.p(lathe([(.29, -.19), (.27, -.21), (0, -.21)], 28), H, "#d8c8b0", "#efe4d0", sh=0)
    for z in (-.19, .19): pasek_kruh(m, .31, z, .028, ("#e8a020", "#ffd860"), n=28)
    for i in range(9): a = TAU*i/9; b = TAU*(i+.5)/9; m.p(tube([P(.325, a, .17), P(.325, b, -.17)], .011, 5), H, "#fff4e0", "#ffffff", sh=0); m.p(tube([P(.325, b, -.17), P(.325, a+TAU/9, .17)], .011, 5), H, "#fff4e0", "#ffffff", sh=0)
    m.hotovo(ao=.3)
def trubka():
    m = Model(); Z = ("#d88a10", "#ffd860"); m.p(tube(curve([(0, .30, .02), (0, .05, .02), (0, -.25, .02)], 5), .030, 8), K, *Z); m.p(tube(curve([(0, .12, .02), (0, .20, -.06), (0, .10, -.13), (0, -.10, -.13), (0, -.18, -.06), (0, -.10, .02)], 6), .024, 7), K, *Z)
    m.p(move(lathe([(.030, 0), (.045, .10), (.085, .18), (.165, .24), (.150, .235), (.05, .12)], 24, cap=False), (0, -.24, .02), (pi/2, 0, 0)), K, *Z, sh=.1); m.p(ball((.045, .03, .045), (0, .31, .02), 2), K, *Z)
    for y in (-.02, .05, .12): m.p(tube([(0, y, -.10), (0, y, .10)], .020, 7), K, "#c06a08", "#f0b030"); m.p(ball(.027, (0, y, .115), 1), G, "#c81e4a", "#ff6a8c")
    m.hotovo(ao=.3)
def housle():
    m = Model(); D = ("#8a3a14", "#d87a3a")
    for z, r in ((-.13, .155), (.09, .125)): m.p(ball((r, .055, r*1.02), (0, 0, z), 3), G, *D, sh=.1)
    m.p(ball((.095, .052, .13), (0, 0, -.02), 2), G, *D, sh=.1); m.p(polstar((.045, .04, .34), (0, -.03, .33), .012, 3), H, "#3a1c18", "#5a3024", sh=0); m.p(ball((.035, .035, .045), (0, -.02, .52), 2), G, *D); m.p(polstar((.09, .03, .02), (0, -.065, -.10), .006, 2), H, "#f0dcb0", "#fff0d0", sh=0)
    for i in range(3): x = (i-1)*.014; m.p(tube([(x, -.075, -.20), (x, -.062, .48)], .0035, 4), H, "#fff4e0", "#ffffff", sh=0)
    m.p(tube([(-.30, -.10, -.16), (.30, -.10, .02)], .011, 6), H, "#6a3018", "#a8582c", sh=0); m.p(tube([(-.29, -.095, -.185), (.29, -.095, -.005)], .006, 4), H, "#fff4e0", "#ffffff", sh=0); m.hotovo(ao=.3)
def darecky(): m = Model(); darek(m, 0, 0, 0, 1.25, 1.1, BAR[3], ("#fff0e4", "#ffffff"), "", .2, 1, n=1); darek(m, .1, .05, 1.1, .9, .8, BAR[4], BAR[1], "", -.3, n=1); darek(m, .02, .0, 1.9, .55, .5, BAR[5], BAR[2], "", .4, 1, n=1); m.hotovo(ao=.4)
# ================= 8. pec =================
def pec():
    """Pekařská pec s vysokým komínem, uvnitř oheň. Dvířka se otevřou, až se zase peče."""
    m = Model(); m.uzel("ohen", (0, -1.0, .75)); m.uzel("dvirka", (-.72, -1.52, .95)); q = rnd(5); C1, C2 = ("#b04a30", "#e8825a"), ("#c8603c", "#f0a070")
    m.p(polstar((4.2, 3.2, .35), (0, 0, .17), .08, 3), H, "#8f89a4", "#cfc8d5", sh=0); m.p(polstar((3.5, 2.7, 1.0), (0, 0, .75), .12, 4), H, *C1, sh=.1); m.p(fn(ball((1.75, 1.45, 1.55), (0, .0, 1.2), 4), lambda v: v if v.z > 1.0 else Vector((v.x, v.y, 1.0))), H, *C2, sh=.05)
    for j in range(7):
        a1 = .16+j*.19; r = math.cos(a1); n = max(5, int(16*r))
        for i in range(n):
            if q.random() < .62: a = TAU*(i+.5*(j % 2))/n; d = Vector((1.75*r*math.cos(a), 1.45*r*math.sin(a), 1.55*math.sin(a1))); m.p(smer(polstar((.46, .24, .10), (0, 0, 0), .04, 2), Vector((d.x/3, d.y/2.1, d.z/2.4)), Vector((0, 0, 1.2))+d*1.0), H, *(C1 if q.random() < .5 else ("#e89a6a", "#ffc49a")), var=.06, sh=0, ao=.5)
    ob = [(-.75, .35), (.75, .35), (.75, 1.05), (.52, 1.50), (0, 1.70), (-.52, 1.50), (-.75, 1.05)]; m.p(move(flat_shape(ob, .5, .02), (0, -1.28, .15)), H, "#2a1420", "#4a2030", sh=0); m.p(move(flat_shape([(x*.82, .35+(z-.35)*.82) for x, z in ob], .1, 0), (0, -1.50, .20)), "hladka.svit", "#ff5a10", "#ffb030", u="ohen", sh=0, ao=0)
    for i in range(11): t = pi*i/10; m.p(move(polstar((.30, .34, .32), (0, 0, 0), .05, 2), (.92*math.cos(t), -1.42, 1.15+.88*math.sin(t)), (0, -t+pi/2, 0)), H, "#cfc8d5", "#f4eef8", var=.05, sh=0)
    for x in (-.92, .92): [m.p(polstar((.32, .34, .30), (x, -1.42, .48+.31*k), .05, 2), H, "#cfc8d5", "#f4eef8", var=.05, sh=0) for k in range(2)]
    m.p(polstar((2.2, .62, .14), (0, -1.68, .42), .05, 3), H, "#cfc8d5", "#f4eef8", sh=0)
    # komín
    K_ = [(.62, 2.1), (.56, 2.9), (.50, 3.6), (.46, 4.3), (.44, 5.0), (.43, 5.6)]; 
    for j in range(11): z = 2.1+j*.32; r = float(np.interp(z, [k[1] for k in K_], [k[0] for k in K_])); m.p(lathe([(r*.96, z), (r*1.03, z+.05), (r*1.03, z+.26), (r*.96, z+.31)], 14, (.75+.16*math.sin(j*.55), .55, 0), cap=False), H, *(C1 if j % 2 else C2), var=.05, sh=0)
    m.p(lathe([(.50, 5.6), (.66, 5.72), (.68, 5.92), (.50, 5.98), (.34, 5.94), (.30, 5.6)], 18, (.75+.16*math.sin(6.0), .55, 0)), H, "#cfc8d5", "#f4eef8", sh=0)
    m.p(ball((.36, .28, .16), (-1.45, -1.55, .55), 2), G, "#a85a1c", "#ffb45a", sh=.1); m.p(ball((.30, .24, .15), (-1.75, -1.25, .55), 2), G, "#a85a1c", "#ffc070", sh=.1); m.hotovo(ao=.5, dosah=.8)
def varecka():
    m = Model(); m.p(tube([(0, 0, -.2), (.04, 0, 1.2), (0, 0, 2.2)], [.11, .085, .08], 8), "drevo", "#a8602e", "#e8b070", sh=0); m.p(ball((.42, .12, .58), (0, 0, 2.65), 2), "drevo", "#c07a3c", "#f2c078", sh=0); m.p(fn(ball((.44, .15, .36), (0, 0, 2.94), 2), lambda v: v), G, "#5a2c1c", "#8a4a2c", sh=0); m.hotovo(ao=.3)
def mouka():
    """Pytel mouky a vejce."""
    m = Model(); m.p(fn(lathe([(.42, 0), (.56, .16), (.58, .52), (.46, .86), (.26, 1.02), (.36, 1.18), (.30, 1.20), (0, 1.12)], 18), lambda v: Vector((v.x*(1+.05*math.sin(v.z*7+v.y*4)), v.y*.86, v.z))), H, "#d8c8b0", "#fff6e6", sh=.15); m.p(lathe([(.28, .98), (.33, 1.02), (.28, 1.06)], 16, cap=False), H, *BAR[2], sh=0); m.p(move(flat_shape(srdce(.20, 7), .05, 0), (0, -.51, .50)), H, *BAR[0], sh=0); m.p(ball((.20, .20, .26), (.62, -.30, .22), 2), G, "#f0d0b0", "#fff0e0", sh=.05); m.p(ball((.18, .18, .23), (.36, -.62, .20), 2), G, "#e8c8a8", "#fff6ea", sh=.05); m.hotovo(ao=.35)
def valecek():
    """Váleček na těsto, leží podél X. Osa v počátku."""
    m = Model(); m.p(move(lathe([(.0, -1.0), (.40, -1.0), (.44, -.94), (.44, .94), (.40, 1.0), (0, 1.0)], 26), rot=(0, pi/2, 0)), H, shade=lambda co, no: "#ffd9a0" if int(math.floor(math.atan2(co.z, co.y)*6/TAU)) % 2 else "#e8a860", sh=0); [m.p(move(lathe([(.10, 0), (.13, .08), (.15, .34), (.12, .52), (0, .56)], 12), (s*1.0, 0, 0), (0, s*pi/2, 0)), H, *BAR[0], sh=0) for s in (-1, 1)]; m.hotovo(ao=.2, zem=False)
# ================= 9. pozvánka =================
def pozvanka():
    """Roztržená pozvánka: dvě poloviny s obrázkem dortu. Až se začne, srostou."""
    m = Model(); m.uzel("leva", (-1.7, 0, .1)); m.uzel("prava", (1.7, 0, .1)); H_ = 4.0; tr = [(.12, 0), (-.14, .5), (.16, 1.0), (-.10, 1.5), (.18, 2.05), (-.12, 2.6), (.14, 3.1), (-.10, 3.6), (.05, H_)]
    for u, s in (("leva", -1), ("prava", 1)):
        ob = [(s*2.5, 0)]+[(x, z) for x, z in tr]+[(s*2.5, H_)] if s < 0 else [(2.5, 0), (2.5, H_)]+[(x, z) for x, z in tr[::-1]]; T = lambda b: move(b, (0, 0, .1)); m.p(T(flat_shape(ob, .10, .02)), "papir", "#f0dcb8", "#fff8ea", u=u, sh=.08)
        kr = [(s*2.32, .20), (s*.30, .20)]; [m.p(T(tube([(a[0], -.07, a[1]), (b[0], -.07, b[1])], .035, 5)), K, ZL, ZL2, u=u, sh=0) for a, b in (((s*2.3, .2), (s*.32, .2)), ((s*2.3, .2), (s*2.3, H_-.2)), ((s*2.3, H_-.2), (s*.32, H_-.2)))]
    def pul(b, s):      # nechá jen polovinu
        g = b.verts[:]+b.edges[:]+b.faces[:]; bmesh.ops.bisect_plane(b, geom=g, plane_co=(0, 0, 0), plane_no=(-s, 0, 0), clear_outer=True); return b
    for u, s in (("leva", -1), ("prava", 1)):
        for x, z, w, h, c in ((0, .95, 2.7, .75, BAR[0]), (0, 1.62, 2.0, .65, BAR[1]), (0, 2.20, 1.3, .55, BAR[2])): m.p(pul(polstar((w, .10, h), (0, -.05, z), .05, (8, 1, 3)), s), H, *c, u=u, sh=0); m.p(pul(merge(*[ball((w/12, .07, .11), (-w/2+w*(i+.5)/6, -.08, z+h/2-.05), 1) for i in range(6)]), s), H, "#fff6f2", u=u, sh=0)
        for i in range(4): x = -.45+i*.30; [m.p(polstar((.10, .08, .40), (x, -.06, 2.68), .02, 2), H, *BAR[(i+2) % 6], u=u, sh=0), m.p(move(ball((.075, .05, .12), (x, -.07, 2.98), 1)), "hladka.svit", "#ffb030", "#fff0a0", u=u, sh=0)] if x*s > 0 else None
    for s in (-1, 1): m.p(polstar((.16, .9, .5), (s*2.0, .45, .25), .05, 3), H, *BAR[2], sh=.1)
    m.hotovo(ao=.3, dosah=.5)
def obalka(): pass
def psanicko():
    """Obálka zapíchnutá v zemi, porost palouku."""
    m = Model(); A = lambda b: move(b, (0, 0, .55), (.22, .10, 0)); m.p(A(polstar((1.3, .08, .9), (0, 0, 0), .03, 2)), "papir", "#f0dcb8", "#fffaf0", sh=.05); m.p(A(move(flat_shape([(-.63, .43), (0, -.10), (.63, .43)], .05, .01), (0, -.05, 0))), "papir", "#e8d0a4", "#fff2d8", sh=0); m.p(A(tube([(-.63, -.09, .42), (0, -.10, -.10), (.63, -.09, .42)], .022, 4)), H, "#c89a5a", sh=0); m.p(A(move(flat_shape(srdce(.15, 7), .06, 0), (0, -.10, -.06))), G, *BAR[0], sh=0); m.hotovo(ao=.3)
def konfety():
    m = Model(); q = rnd(2)
    for i in range(9): m.p(move(flat_shape([(-.10, -.05), (.10, -.05), (.10, .05), (-.10, .05)], .012, 0), (q.uniform(-.5, .5), q.uniform(-.5, .5), .02+q.uniform(0, .04)), (pi/2+q.uniform(-.3, .3), 0, q.uniform(0, pi))), H, BAR[i % 6][1], sh=0, ao=0)
    m.hotovo(ao=0)
# ================= 10. dort =================
def svicka():
    """Svíčka na dort, barví se ve hře. Plamen je vlastní uzel."""
    m = Model(); m.uzel("vosk"); m.uzel("plamen", (0, 0, 1.38)); pr(m, tube([(0, 0, z) for z in np.linspace(0, 1.2, 22)], .17, 14), ("#ffffff", "#c8c8c8"), 2.4, "vosk"); m.p(kapky_dolu(.16, 1.20, 6, 2, (.04, .055), (.05, .22)), G, "#ffffff", u="vosk", sh=0); m.p(lathe([(.17, 1.17), (.15, 1.23), (0, 1.20)], 14), G, "#f0f0f0", "#ffffff", u="vosk", sh=0); m.p(tube([(0, 0, 1.18), (.015, 0, 1.36)], .018, 5), H, "#2a1a2c", sh=0); plamen_(m, (0, 0, 1.40), .34, "plamen"); m.hotovo(ao=.15, zem=False)
def dort_obzor():
    """Celý dort, jak ho je vidět z celého světa: tři patra, krajka z polevy, osm svíček (vosk_0.., plamen_0..). Poloměr 6, výška 9."""
    m = Model(); z = 0; q = rnd(9); [m.uzel("vosk_%d" % i) for i in range(8)]
    for k, (R, h, c) in enumerate(((6.0, 2.6, ("#d8547c", "#ff9ab8")), (4.4, 2.3, ("#e87a4a", "#ffc49a")), (2.9, 2.0, ("#5a9ae0", "#b0dcff")))):
        m.p(lathe([(R, z), (R*1.01, z+h*.5), (R*.99, z+h*.94), (R*.93, z+h), (0, z+h)], 56), G, *c, sh=.12); n = int(R*4.4); m.p(kapky_dolu(R*.985, z+h, n, k+3, (.16, .24), (.25, .95), 1.0), G, "#ffeef2", "#ffffff", sh=0); m.p(lathe([(R*.80, z+h-.02), (R*1.0, z+h-.02), (R*1.02, z+h+.05), (R*.98, z+h+.12), (0, z+h+.12)], 56), G, "#fff0f4", "#ffffff", sh=0)
        for i in range(int(R*3.4)): a = TAU*i/int(R*3.4); p = P(R*1.03, a, z+.16); m.p(ball((.30, .30, .26), p, 2), G, "#fff0f4", "#ffffff", sh=.1)
        for i in range(int(R*1.7)): a = TAU*(i+.5)/int(R*1.7); p = P(R*.86, a, z+h+.12); m.p(lathe([(.34, 0), (.30, .16), (.16, .34), (0, .50)], 9, p), G, "#ffe4ec", "#ffffff", sh=.1); (m.p(ball(.20, p+Vector((0, 0, .56)), 1), G, "#a50f24", "#ff3a4a", sh=.1) if i % 2 == 0 and k < 2 else None)
        z += h
    for i in range(8): a = TAU*i/8+.2; p = P(1.75, a, z+.1); m.uzel("plamen_%d" % i, p+Vector((0, 0, 1.85))); m.nodes["vosk_%d" % i] = (p, None, None); m.p(tube([p, p+Vector((0, 0, 1.6))], .20, 10), G, "#ffffff", u="vosk_%d" % i, sh=.05); m.p(tube([p+Vector((0, 0, 1.6)), p+Vector((0, 0, 1.8))], .03, 4), H, "#2a1a2c", sh=0); plamen_(m, p+Vector((0, 0, 1.85)), .55, "plamen_%d" % i)
    m.hotovo(ao=.45, dosah=.9)
def dort_oslava():
    """Dort uprostřed oslavy, na který se dá vyskočit: dvě patra po jednom metru (poloměr 4,5 a 2,2). Obepíná terén, svíčky přidává hra."""
    m = Model(); q = rnd(21)
    for k, (R, z, c) in enumerate(((4.5, 0, ("#d8547c", "#ff9ab8")), (2.2, 1.0, ("#e8944a", "#ffd0a0")))):
        h = 1.0; m.p(lathe([(R, z), (R*1.005, z+h*.5), (R*.995, z+h*.92), (R*.97, z+h+.02), (0, z+h+.02)], 60), G, *c, sh=.12); n = int(R*4.6); m.p(kapky_dolu(R*.99, z+h, n, k+5, (.12, .18), (.14, .46), 1.0), G, "#ffeef2", "#ffffff", sh=0)
        m.p(lathe([(R*.90, z+h), (R*1.0, z+h-.01), (R*1.015, z+h+.03), (R*.985, z+h+.055), (0, z+h+.05)], 60), G, "#ffe6ee", "#ffffff", sh=0)
        for i in range(int(R*4.4)): a = TAU*i/int(R*4.4); m.p(ball((.17, .17, .15), P(R*1.02, a, z+.10), 2), G, "#fff0f4", "#ffffff", sh=.1)
        for i in range(int(R*2.2)): a = TAU*(i+.5)/int(R*2.2); p = P(R*.925, a, z+h+.05); m.p(lathe([(.19, 0), (.17, .08), (.09, .18), (0, .27)], 9, p), G, "#ffc4d4", "#ffeef4", sh=.1); (m.p(ball(.10, p+Vector((0, 0, .29)), 1), G, "#a50f24", "#ff3a4a", sh=.1) if i % 2 == 0 else None)
        for i in range(int(R*R*3.4)): a = q.uniform(0, TAU); r = R*.82*math.sqrt(q.random()); (m.p(move(tube([(-.07, 0, 0), (.07, 0, 0)], .022, 5), P(r, a, z+h+.06), (0, 0, q.uniform(0, pi))), H, BAR[i % 6][1], sh=0, ao=0) if k or r > 2.4 else None)
    m.hotovo(ao=.4, dosah=.7)
def tresen_velka(): m = Model(); m.p(ball(.62, (0, 0, .62), 3), G, "#a50f24", "#ff3a4a", sh=.1); m.p(tube(curve([(0, 0, 1.2), (.06, 0, 1.7), (.34, 0, 2.2)], 5), .05, 6), H, "#5d7a2c"); m.p(ball((.10, .05, .16), (-.28, -.42, .92), 1), H, "#ffd0d8", sh=0, ao=0); m.hotovo(ao=.35)
def krem(): m = Model(); slehacka(m, (0, 0, .05), .72, .95, 3.4); m.hotovo(ao=.35)
def jahoda():
    m = Model(); m.p(fn(ball((.52, .52, .70), (0, 0, 0), 3), lambda v: Vector((v.x*(1+.30*v.z/.7), v.y*(1+.30*v.z/.7), v.z+.66))), G, "#b8142c", "#ff4a58", sh=.12); q = rnd(3); [m.p(ball(.035, P(.53*(1+.30*z)*math.sqrt(max(.05, 1-z*z)), a, z*.7+.66), 0), H, "#ffe07a", sh=0, ao=0) for i in range(26) for z, a in [(-.75+1.4*i/26, i*2.4)]]; m.p(merge(*[move(list_tvar(.5, .24, .03, 4, ohyb=.3), (0, 0, 1.30), (.25, 0, TAU*i/6)) for i in range(6)]), H, "#2f8a4c", "#8ae08e", sh=0); m.hotovo(ao=.3)
def cedule_konec():
    """Prkno pro razítko KONEC, visí na nitkách. Nápis dělá hra."""
    m = Model(); m.p(polstar((2.9, .16, 1.05), (0, 0, 0), .06, 4), "papir", "#e8dcc4", "#fffaf0", sh=.05); [m.p(tube([(-1.45, -.10, z), (1.45, -.10, z)], .045, 5), H, "#b0122c", "#d8203c", sh=0) for z in (-.50, .50)]; [m.p(tube([(x, -.10, -.50), (x, -.10, .50)], .045, 5), H, "#b0122c", "#d8203c", sh=0) for x in (-1.42, 1.42)]; m.hotovo(ao=.1, zem=False)
if __name__ == "__main__":
    import sys
    main({k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and not k.startswith("_") and k not in ("pr", "masle", "darek", "A_", "plamen_", "pasek_kruh", "obalka")})
