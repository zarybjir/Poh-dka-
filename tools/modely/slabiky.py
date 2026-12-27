"""Věci ze zlatých slabik (game/scripts/zlata.gd) a velryba z 4-2: python slabiky.py [název...]"""
from svety import *
SOFT = "vlna.plocha.hladke"
def perina():
    """Načechraná peřina, na které se skáče. Střed na zemi, 2,6 × 2,0 m."""
    m = Model(); f = lambda c: Vector((c.x, c.y, c.z+.05*math.sin(c.x*5)*math.sin(c.y*5)))
    m.p(fn(blend([polstar((1.25, .95, .30), (x*.62, y*.48, .26), .12, (6, 6, 3), (0, 0, .16)) for x in (-1, 1) for y in (-1, 1)], .06, 3, .7), f), SOFT, "#7fa6ea", "#dfeaff", sh=.25, ang=180)
    m.p(move(polstar((1.0, .62, .34), (0, 0, 0), .13, (6, 5, 3), (0, 0, .15)), (-.82, 0, .58), (.0, -.12, .1)), SOFT, "#f0b8c8", "#fff0f4", sh=.2, ang=180)
    for x, y in ((0, 0), (-.62, .48), (.62, .48), (.62, -.48)): m.p(ball((.07, .07, .04), (x+.02, y, .47 if (x, y) != (0, 0) else .36), 2), "hladka", ZL, ZL2, sh=0)
    m.hotovo(ao=.4)
def baterka():
    """Dětská baterka, svítí do +X. Střed v počátku, délka asi 0,8 m."""
    m = Model(); R = lambda b: move(b, rot=(0, pi/2, 0))
    m.p(R(lathe([(0, -.42), (.10, -.42), (.125, -.38), (.125, .10), (.135, .12)], 20, cap=False)), "hladka", "#c22a36", "#ff6a5a", sh=.15)
    m.p(R(lathe([(.135, .10), (.15, .13), (.21, .28), (.22, .38), (.20, .40)], 22, cap=False)), "hladka", ZL, ZL2, sh=.1); m.p(R(lathe([(0, .385), (.19, .39), (.20, .36)], 22)), "hladka.svit", "#fff2b0", "#ffffff", sh=0, ao=0)
    m.p(ball((.07, .05, .04), (-.10, 0, .125), 2), "hladka", "#2a6ac0", "#7ab8ff", sh=0)
    for x in (-.30, -.24, -.18): m.p(R(lathe([(.128, x-.012), (.138, x), (.128, x+.012)], 18, cap=False)), "hladka", "#8a1626", "#c83a44", sh=0)
    m.hotovo(ao=.25, zem=False)
def pastelka_velka():
    """Okousaná pastelka: špička v počátku, tělo do +Z, délka 1,6 m."""
    m = Model(); pastelka(m, (0, 0, 1.6), 1.6, .13, ("#c8262e", "#ff6a5a"), (pi, 0, 0)); m.hotovo(ao=.25, zem=False)
def tost():
    """Topinka s marmeládou, stojí na hraně, asi 1 m."""
    m = Model(); O = [(-.42, 0), (.42, 0), (.46, .10), (.45, .62), (.52, .74), (.47, .92), (.28, 1.0), (0, .97), (-.28, 1.0), (-.47, .92), (-.52, .74), (-.45, .62), (-.46, .10)]
    m.p(flat_shape(O, .26, .06), "hladka", "#a8622a", "#d8924a", sh=.2); m.p(move(flat_shape([(x*.84, z*.84+.08) for x, z in O], .06, .02), (0, -.13, 0)), "hladka", "#f0c884", "#ffe6b4", sh=.1)
    m.p(move(flat_shape([(-.25, .28), (.10, .22), (.30, .38), (.26, .62), (.05, .74), (-.24, .66), (-.32, .46)], .05, .02), (0, -.17, 0)), "lesk.glazura", "#c81e3c", "#ff5a6a", sh=.1); m.hotovo(ao=.3)
def vosa():
    """Kulatá vosa, letí do +X, střed v počátku, délka asi 0,8 m."""
    m = Model(); m.uzel("kridla", (0, 0, .2)); PR = lambda co, no: lin("#2a2238" if int(math.floor((co.x+.5)/.11)) % 2 else "#ffcc2e")[:3]
    m.p(ball((.34, .24, .24), (-.12, 0, 0), 4), "hladka", shade=PR, ang=180); m.p(ball((.20, .20, .20), (.28, 0, .06), 3), "hladka", "#f0b01c", "#ffdc5a"); m.p(tube([(-.44, 0, 0), (-.56, 0, -.02)], [.05, .005], 8), "hladka", "#2a2238", sh=0)
    for s in (-1, 1):
        m.p(ball((.05, .03, .07), (.43, s*.09, .10), 2), "hladka.ciste", "#1c1830", sh=0, ao=0); m.p(tube(curve([(.34, s*.07, .22), (.42, s*.10, .36), (.50, s*.12, .38)], 4), .015, 5), "hladka", "#2a2238", sh=0); m.p(ball(.03, (.50, s*.12, .38), 1), "hladka", "#2a2238", sh=0)
        m.p(move(ball((.15, .30, .02), (0, 0, 0), 2), (-.04, s*.28, .30), (s*.45, 0, s*-.2)), "hladka", "#c8e8ff", "#ffffff", u="kridla", sh=0)
    m.hotovo(ao=.2, zem=False)
def velryba():
    """Velryba, na které se jede: hlava míří do +X, hřbet je v z = 0 a uprostřed skoro rovný. Uzly: ocas, ploutev_l, ploutev_p."""
    m = Model(); m.uzel("ocas", (-3.4, 0, -.7)); m.uzel("ploutev_l", (1.3, -1.75, -1.15)); m.uzel("ploutev_p", (1.3, 1.75, -1.15)); TM = lambda co, no: lin("#dff4ff" if no.z < -.35 and co.z < -1.15 else "#%02x%02x%02x" % tuple(int(a+(b-a)*max(0, min(1, (co.z+1.9)/1.7))) for a, b in ((0x1c, 0x5a), (0x3f, 0xa8), (0x92, 0xf0))))[:3]
    b = blend([ball((2.5, 1.95, 1.32), (1.0, 0, -1.36), 4), ball((2.6, 1.7, 1.18), (-.9, 0, -1.24), 4), ball((1.6, .95, .72), (-2.9, 0, -.95), 3)], .13, 8, .5)
    for v in b.verts: v.co.z = min(v.co.z, 0) if v.co.z < -.10 else -.10+(v.co.z+.10)*.35      # hřbet k jízdě
    m.p(b, "hladka", shade=TM, ang=180)
    m.p(blend([ball((.85, .62, .28), (-3.95, s*.75, -.45), 3) for s in (-1, 1)]+[ball((.75, .42, .34), (-3.4, 0, -.68), 3)], .09, 5, .6), "hladka", "#2a56b0", "#6ab4f4", u="ocas", ang=180)
    for s, u in ((-1, "ploutev_l"), (1, "ploutev_p")): m.p(move(ball((.55, 1.0, .16), (0, 0, 0), 3), (1.0, s*2.3, -1.35), (s*-.35, 0, s*.35)), "hladka", "#2a56b0", "#5aa8f0", u=u, ang=180)
    for s in (-1, 1):
        x, y, z = 2.35, s*1.60, -1.02; m.p(ball((.46, .40, .30), (1.60, s*.98, -.24), 4), "hladka.ciste", "#ffffff", sh=0, ao=0, ang=180); m.p(ball((.27, .24, .20), (1.74, s*1.02, -.09), 4), "hladka.ciste", "#1c1830", sh=0, ao=0, ang=180); m.p(ball((.08, .08, .05), (1.80, s*.97, .10), 2), "hladka.ciste", "#ffffff", sh=0, ao=0)
        m.p(ball((.24, .06, .13), (x-.42, y+s*.20, z-.42), 2), "hladka", "#ff9ab0", "#ffc0cc", sh=0, ao=0)
        m.p(tube(curve([(3.42, s*.35, -1.42), (3.18, s*1.0, -1.50), (2.66, s*1.52, -1.52), (2.35, s*1.72, -1.34)], 5), .045, 6), "hladka", "#16306e", sh=0, ao=0)
    m.p(lathe([(.10, -.02), (.20, .0), (.24, .05), (.17, .08), (.11, .02)], 16, (1.0, 0, -.03), cap=False), "hladka", "#16306e", "#2a56b0", sh=0)
    for x, y in ((-.9, .55), (-.2, -.7), (.6, .75), (-1.7, -.3)): m.p(tube([(x-.16, y-.14, .015), (x, y, .03), (x+.15, y+.17, .015)], .035, 5), "hladka", "#a8e0ff", sh=0, ao=0)
    m.hotovo(ao=.3, dosah=.6, zem=False)
if __name__ == "__main__": main({f.__name__: f for f in (tost, vosa, perina, baterka, pastelka_velka, velryba)})
