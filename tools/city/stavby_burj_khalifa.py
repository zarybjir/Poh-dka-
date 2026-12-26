"""Burj Khalifa (828 m): Y-půdorys, 26 šroubovitě řazených odskoků, nerezová žebra, technická patra, jehla."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stavby_lib import *
SX, SZ = 3464.1 - 21.5, -3563.0 - 6.8   # osa jádra
KRIDLA = dict(NW=math.radians(-145), E=math.radians(-24.5), S=math.radians(96))
# křídlo, výška terasy, vzdálenost špičky od osy
STUPNE = [('NW', 35, 62), ('S', 35.0, 62.5), ('E', 35.0, 62), ('NW', 70, 53), ('E', 105, 53), ('S', 130, 52.5), ('NW', 160, 44), ('E', 200, 44), ('S', 235, 43.5), ('NW', 270, 35.5), ('E', 315, 35.5), ('S', 360, 35), ('NW', 405, 27), ('E', 460, 27), ('S', 520, 26.5)]
MEZI = dict(N=math.radians(-84.5), SE=math.radians(36), W=math.radians(155.5))
HORNI = [('N', 545, 19, 13.5), ('SE', 560, 19, 13.5), ('W', 580, 19, 13.5), ('E', 605, 15, 11), ('S', 625, 15, 11), ('NW', 645, 15, 11), ('N', 660, 11.6, 8.8), ('SE', 680, 11.6, 8.8), ('W', 700, 11.6, 8.8), ('E', 717, 6.6, 5.0), ('S', 733, 6.0, 4.4), ('NW', 750, 5.4, 4.0)]
SMER = {**KRIDLA, **MEZI}

def otocf(p, a): p = np.asarray(p, float); return np.c_[p[:, 0] * math.cos(a) - p[:, 1] * math.sin(a), p[:, 0] * math.sin(a) + p[:, 1] * math.cos(a)]
def lalok(R, W, zad, a, n):
    """Lomený (gotický) oblouk: špička ve vzdálenosti R, půlšířka W, zadní hrana ve vzdálenosti zad."""
    t = np.linspace(0, 1, n); L = R - zad; f = t * math.radians(118)          # od špičky k zadní hraně
    x = R - L * .55 * (1 - np.cos(f)) / (1 - math.cos(math.radians(90))) ; y = W * np.sin(f) ** .92
    y[0] = 0; p = np.c_[x, y]
    if n > 5: p = np.r_[[[R - .35, 0], [R - .55, .9]], p[1:]]                      # špička má malé zaoblení
    q = np.r_[p, p[:0:-1] * [1, -1]]; return Polygon(otocf(q, a)).buffer(0)

def stavba(dal=False):
    m = Model('burj_khalifa', 20, .37); n = 4 if dal else 11; C = []
    for k, h, R in STUPNE:
        w = 10.2 + (62 - R) * .05; C.append((lalok(R, w, R - 21, SMER[k], n), h, {}))
    for k, h, R, w in HORNI: C.append((lalok(R, w, -R * .35, SMER[k], 3 if dal else 9), h, dict(zebra=dict(krok=1.5 if R > 7 else 1.2, vystup=.28)) if R > 7 else dict(mat=NEREZ, zebra=dict(krok=1.0, vystup=.2))))
    # nízká křídla podnože a vstupní pavilony
    for k, R in (('NW', 71), ('S', 72), ('E', 70)):
        C.append((lalok(R, 13.6, R - 30, SMER[k], n), 14, dict(styl=20))); C.append((otocp(sbox(8, -11.5, R - 20, 11.5), SMER[k]), 14, dict(styl=20)))
    for k in MEZI: C.append((affinity.translate(kruh(0, 0, 13.5, 6 if dal else 28), 27 * math.cos(MEZI[k]), 27 * math.sin(MEZI[k])), 12, dict(styl=25, barva=(1.1, 1.1, 1.1))))
    kov = (srgb('#8f979c'), .38, .9); pasy = [(a, b, kov) for a, b in ((66, 72), (156, 163), (272, 280), (396, 404), (492, 500), (566, 573), (612, 616), (668, 671))]
    LED = []; stri = (srgb('#8b8f90'), .8, .1)
    def st(c, y0, y1, u0, i):
        P = np.c_[c[:-1, 0], np.zeros(len(c) - 1), c[:-1, 1]]; Q = np.c_[c[1:, 0], np.zeros(len(c) - 1), c[1:, 1]]; d = nz(np.diff(c, axis=0)); nn = np.c_[-d[:, 1], np.zeros(len(d)), d[:, 0]]; e = lambda y, o: nn * o + A(0, y, 0)
        s = .35 if not dal else 1.1
        if dal:
            j = int(np.argmax(np.linalg.norm(P - Q, axis=1))); P, Q, nn = P[j:j+1], Q[j:j+1], nn[j:j+1]
        if y0 > 1: m.pasek(P + e(y0 + 1.7, .4), Q + e(y0 + 1.7, .4), nn, s, A(1, .93, .82), .9)       # nasvícení paty stěny z terasy
        if y1 > 30 and not dal: m.pasek(P + e(y1 - .3, .12), Q + e(y1 - .3, .12), nn, s * .8, A(.95, .97, 1), .55)
        LED.append((c, y0, y1, u0, i))
    zeb = None if dal else dict(krok=1.5, vystup=.32, sirka=.13, mat=(srgb('#c9ced2'), .3, 1.), nad=1.1)
    m.hmota(C, pasy if not dal else (), strecha=(srgb('#8b8f90'), .8, .1), hladke=70 if dal else 25, atika=0 if dal else 1.3, zebra=zeb, na_stenu=st)
    # svislé LED linky na žebrech
    kr = 27. if dal else 6.
    for c, y0, y1, u0, i in LED:
        if y1 < 30 or y1 - y0 < 8: continue
        L = LineString(c); s = np.arange(math.ceil((u0 + .75) / kr) * kr - .75, u0 + L.length, kr) - u0; s = s[(s > .2) & (s < L.length - .2)]
        if dal: s = np.array([L.length / 2]) if y1 - y0 > 40 else s[:0]
        if not len(s): continue
        p = shapely.get_coordinates(shapely.line_interpolate_point(L, s)); q = shapely.get_coordinates(shapely.line_interpolate_point(L, np.minimum(s + .1, L.length))) - p; t = nz(q); nn = np.c_[-t[:, 1], t[:, 0]]; p = p + nn * .2
        m.pasek(np.c_[p[:, 0], np.full(len(p), y0 + 2), p[:, 1]], np.c_[p[:, 0], np.full(len(p), y1 - .5), p[:, 1]], np.c_[nn[:, 0], 0 * s, nn[:, 1]], .14 if not dal else .6, A(.92, .96, 1.), .3, hloubka=0 if dal else .2)
    # jehla: stupňovitá ocelová trubka
    prof = [(2.6, 700), (2.6, 765), (2.1, 766), (2.1, 781), (1.6, 782), (1.55, 797), (1.1, 798), (1.0, 811), (.62, 812), (.45, 826), (0, 828)]
    m.rotacni((0, 0), prof if not dal else [prof[i] for i in (1, 4, 8, 10)], (srgb('#c4cacd'), .3, 1.), 5 if dal else 14)
    if not dal:
        for y in np.arange(752, 765, 3.2): m.rotacni((0, 0), [(2.6, y), (2.85, y + .1), (2.85, y + .45), (2.6, y + .55)], HLINIK, 14)
        for r, y in ((2.65, 765.5), (2.15, 781.5), (1.65, 797.4), (1.15, 811.4)): m.rotacni((0, 0), [(r, y), (r + .25, y), (r + .25, y + .5), (r, y + .5)], (BILE, .9, 0.), 12, 's' and 'svetlo')
        a = np.arange(6) * math.pi / 3
        for r, y0, y1 in ((2.62, 718, 765), (2.12, 767, 781), (1.6, 783, 797)): m.svetlo(np.c_[r * np.cos(a), a * 0 + y0, r * np.sin(a)], np.c_[r * np.cos(a), a * 0 + y1, r * np.sin(a)], .12, A(.95, .97, 1), .6)
    else: m.svetlo(A(0, 755, 2.4), A(0, 812, .9), .8, BILE, .8)
    m.bod(A(0, 828.3, 0), .7 if not dal else 1.6, CERVENA, 1., .25); T = [p for k, h, R in STUPNE[6:] for p in [(R - 1) * A(math.cos(SMER[k]), 0, math.sin(SMER[k])) + A(0, h + 2, 0)]]
    m.bod(T, .4 if not dal else 1.2, CERVENA, 1., .25)
    # nejjasnější bílá blesková světla na jehle
    m.bod([A(2.3, 781.8, 0), A(-2.3, 781.8, 0)], .45, A(1, 1, 1), 1., .75)
    if not dal:  # vstupní pavilony: světelné prstence a stříšky
        for k in MEZI:
            x, z = 27 * math.cos(MEZI[k]), 27 * math.sin(MEZI[k]); m.rotacni((x, z), [(13.5, 11.2), (14.6, 11.4), (14.6, 12.1), (13.5, 12.3)], HLINIK, 36); m.rotacni((x, z), [(13.6, 10.9), (14.2, 10.9), (14.2, 11.1)], (TEPLA, .8, 0.), 36, 'svetlo')
    m.uloz('burj_khalifa' + ('_dal' if dal else '')); return C

if __name__ == '__main__':
    C = stavba(); stavba(True); kol = []
    for k, R in (('NW', 71), ('S', 72), ('E', 70)): kol.append(krabice(otocp(sbox(0, -12, R - 2, 12), SMER[k]), 0, 15))
    pr = 0
    for k in KRIDLA:
        s = sorted([(h, R) for q, h, R in STUPNE if q == k]); y = 0
        for h, R in s: kol.append(krabice(otocp(sbox(0, -10.5, R - 1, 10.5), SMER[k]), y, h)); y = h
    kol += [krab(0, 0, 30, 30, SMER['N'], 0, 580), krab(0, 0, 22, 22, SMER['N'], 580, 645), krab(0, 0, 16, 16, SMER['N'], 645, 700), krab(0, 0, 8, 8, 0, 700, 765), krab(0, 0, 3.5, 3.5, 0, 765, 828)]
    zapis('burj_khalifa', 'dubaj', 'Burdž Chalífa', SX, SZ, 828, ['289645fe-e8fe-4e06-bdab-b7c2e8ccb5f6'], kol)
