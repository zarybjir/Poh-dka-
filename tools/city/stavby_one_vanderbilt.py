"""One Vanderbilt (427 m): čtyři do sebe zaklesnuté zužující se hmoty, sklo s pásy bílé terakoty, osvětlené koruny a jehla."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
WX, WZ = 545.41, -885.51; ROT = .4950815; TER = (srgb('#e4e2dc'), .5, .05); KOV = (srgb('#b7c0c6'), .3, .8); TM = (srgb('#3c4750'), .4, .6); SV = A(.93, .97, 1.)
# (x0,x1,z0,z1) dole v y=0, nahoře, výška, výška paty
H = [((-30.3, 28.8, -19.6, 30.6), (-17.5, 12.4, -15.8, 18.0), 315., 0.), ((-12, 32.8, -24.5, 21.3), (1.8, 22.5, -17.4, 15.3), 330., 0.), ((-17.2, 23.6, -27.0, 14), (-11.9, 6.2, -21, 8.1), 350., 0.), ((-14, 22, -23, 13), (-2.2, 12.5, -12.4, 2.1), 397., 285.)]
def ob(h, y): f = y / h[2]; return [a + (b - a) * f for a, b in zip(h[0], h[1])]
def rohy(h, y): a, b, c, d = ob(h, y); return np.array([[a, y, c], [a, y, d], [b, y, d], [b, y, c]])   # Z-S-V-J pořadí: obvod zvenku zleva doprava
def stavba(dal=False):
    m = Model('one_vanderbilt', 0, .29); G = [shapely.geometry.box(*np.array(ob(h, 0))[[0, 2, 1, 3]]) for h in H]
    for i, h in enumerate(H):
        y0, yt = h[3], h[2]; ko = yt - (13 if i < 3 else 26); R0, R1, R2 = rohy(h, y0), rohy(h, ko), rohy(h, yt)
        for k in range(4):
            a, b = k, (k + 1) % 4; L = np.linalg.norm(R0[b] - R0[a]); uv = lambda P: np.array([[(q - R0[a]) @ nz(R0[b] - R0[a]), q[1]] for q in P]); Q = [R0[a], R0[b], R1[b], R1[a]]
            m.quad('fasada', *Q, uv(Q)[None], (1.05, 1.08, 1.1), (0, m.rnd)); n = nz(np.cross(R0[b] - R0[a], R1[a] - R0[a])); T = [R1[a], R1[b], R2[b], R2[a]]
            m.quad('pevne', *T, None, *( (srgb('#8fa1ad'), (.2, .5)) ))
            e = nz(R1[b] - R1[a])
            if dal: q = (R1[a] + R2[a]) / 2 + n * .3, (R1[b] + R2[b]) / 2 + n * .3; m.pasek(*q, n, 5, SV, .5); continue
            # terakotové pásy podlaží: jen části stěn mimo ostatní hmoty
            for y in np.arange(max(y0, 22) + 4 - max(y0, 22) % 4, ko, 4.):
                r = rohy(h, y); p, q = r[a], r[b]; l = LineString([p[[0, 2]] + n[[0, 2]] * .3, q[[0, 2]] + n[[0, 2]] * .3])
                jine = [shapely.geometry.box(*np.array(ob(g, y))[[0, 2, 1, 3]]) for j, g in enumerate(H) if j != i and g[3] <= y < g[2]]; l = l.difference(unary_union(jine)) if jine else l
                for s in getattr(l, 'geoms', [l]):
                    if s.is_empty or s.length < .8: continue
                    c = np.asarray(s.coords); P_, Q_ = A(c[0][0], y, c[0][1]), A(c[-1][0], y, c[-1][1]); u = UP * .55; o = n * .18; m.quad('pevne', P_ - u + o * 0, Q_ - u + o * 0, Q_ + u + o, P_ + u + o, None, TER[0], TER[1:]); m.quad('pevne', P_ + u + o, Q_ + u + o, Q_ + u - n * .4, P_ + u - n * .4, None, TER[0], TER[1:])
            # koruna: svislé lamely a světlo za nimi
            s = np.linspace(0, 1, max(3, int(np.linalg.norm(R1[b] - R1[a]) / 1.5)) + 1)[:, None]; m.pruty(R1[a] + (R1[b] - R1[a]) * s + n * .25, R2[a] + (R2[b] - R2[a]) * s + n * .25, .3, .7, KOV, up=n)
            for f in ((.12, .5, .88) if i < 3 else (.06, .24, .42, .6, .78, .95)): m.pasek(R1[a] + (R2[a] - R1[a]) * f + n * .12, R1[b] + (R2[b] - R1[b]) * f + n * .12, n, 1.0, SV, .55 if f < .9 else .9)
            m.quad('pevne', R2[b] - n * .3, R2[a] - n * .3, R2[a] - n * .3 - UP * 1.6, R2[b] - n * .3 - UP * 1.6, None, TM[0], TM[1:], -n); m.pruty(R2[a], R2[b], .8, 1.1, KOV); m.pruty(R0[a] * [1, 0, 1] + UP * max(y0, 20), R2[a], .8, .8, KOV)
        x0, x1, z0, z1 = ob(h, yt - 1.5); m.deska(sbox(x0, z0, x1, z1), yt - 1.5, TM); 
        if not dal and i < 3: m.pruty(R2[[0, 1, 2, 3]] + UP * .8, R2[[1, 2, 3, 0]] + UP * .8, .25, .25, (SV, 1., 0.), 'svetlo')
    # podnož: západní a severní křídlo 75 m, šikmý prosklený vstup
    m.hranol(sbox(-32.4, -29.9, -26, 24.3), 0, 75, TER); m.plast(sbox(-32.5, -30, -25.9, 24.4), 20, 73, None, 'fasada', 0); m.hranol(sbox(-32.2, -29.9, 16.8, -22), 0, 75, TER); m.plast(sbox(-32.3, -30, 16.9, -21.9), 20, 73, None, 'fasada', 0); m.hranol(sbox(16.8, -29.8, 32.8, -24), 0, 12, KOV)
    if not dal:
        for y in np.arange(24, 75, 4.): [m.kvadr(c, r, TER, vynech='tb' if False else '') for c, r in (((-29.2, y, -2.8), (7.2, 1.0, 54.7)), ((-7.7, y, -26), (49.8, 1.0, 8.4)))]
        for q, t in ((sbox(-32.6, -30.1, 32.9, 30.7), 0),): m.plast(q, 0, 17, None, 'fasada', 25); m.plast(q.buffer(.5, join_style='mitre'), 17, 21, TER); m.deska(q.buffer(.5, join_style='mitre'), 21, TER); m.deska(q.buffer(.5, join_style='mitre').difference(q.buffer(-.3)), 17, TER, True); m.plast(q.buffer(.56, join_style='mitre'), 17.4, 17.8, (TEPLA, .9, 0.), 'svetlo')
        for x in np.linspace(-30, 30, 9):   # šikmá terakotová žebra vstupu
            m.pruty(A(x, 21, 31.4), A(x - 3.4, 34, 28.6), .5, 1.4, TER); m.pruty(A(33.6, 21, x * .8 - 2), A(31.8, 34, x * .8 + 1.4), .5, 1.4, TER)
    # jehla
    c = (7.6, -8.4); m.rotacni(c, [(1.6, 392), (1.4, 404), (.9, 405), (.7, 416), (.3, 417), (.12, 427), (0, 427)] if not dal else [(1.6, 392), (0, 427)], KOV, 4 if dal else 12)
    m.svetlo(A(c[0], 399, c[1] + 1.5), A(c[0], 425, c[1] + .4), .3 if not dal else 1.2, SV, .8); m.bod(A(c[0], 427.5, c[1]), .5 if not dal else 1.6, CERVENA, 1., .25)
    m.otoc(ROT); m.uloz('one_vanderbilt' + ('_dal' if dal else ''))
if __name__ == '__main__':
    stavba(); stavba(True); k = [krabice(otocp(sbox(-32.5, -30, 33, 30.7), ROT), 0, 75)]
    for h in H:
        ys = np.linspace(75 if h[3] == 0 else 315, h[2], 4 if h[3] == 0 else 3)
        for a, b in zip(ys[:-1], ys[1:]): q = np.array(ob(h, a)); k.append(krabice(otocp(sbox(*q[[0, 2, 1, 3]]), ROT), a, b))
    c = otocp(Point(7.6, -8.4), ROT); k.append(krab(c.x, c.y, 3, 3, 0, 397, 427)); zapis('one_vanderbilt', 'newyork', 'One Vanderbilt', WX, WZ, 427, ['9db46552-ccf9-4f62-89eb-3e60fcdac5ca'], k)
