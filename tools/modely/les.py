"""Věci otevřeného lesa (1. svět): místa pro dovednosti postav, kaňkoviště, stojan na pastelky. Rozměry v metrech."""
from prostredi_lib import *
ZEM, ZEM2 = "#7a5236", "#b98556"; KA, KA2 = "#9a93ac", "#cfc8d8"; ZEL, ZEL2 = "#4f8f3a", "#9ccf52"; IN, IN2 = "#2a1c66", "#5b49b8"; D1, D2 = "#a5632f", "#dca05e"
def travka(m, R, n, f=0): m.p(kolem(lambda i: list_tvar(.24+.05*(i % 3), .11, .02, 4, ohyb=.3), n, R, f), "listi", ZEL, ZEL2, sh=.2)
def hlina():
    """Kyprá hromádka: tady jde hrabat."""
    m = Model(); m.p(wobble(ball((.62, .56, .34), (0, 0, .02), 3), .06, 3, 1), "hladka", ZEM, ZEM2, sh=.25)
    for a, r, s in ((.3, .62, .13), (1.7, .66, .10), (2.9, .60, .15), (4.1, .64, .11), (5.2, .62, .13)): m.p(ball((s, s*.9, s*.7), P(r, a, .05), 2), "hladka", ZEM, ZEM2, sh=.2)
    m.p(tube([(-.16, -.1, .3), (-.2, -.16, .52), (-.32, -.2, .62)], [.035, .03, .02], 6), "hladka", "#6fae45", "#a9d95c"); travka(m, .62, 5, .5); m.hotovo()
def nora():
    """Králičí nora: val z hlíny a tmavý vchod nakloněný ke kameře."""
    m = Model(); m.p(wobble(ball((.80, .74, .52), (0, .10, .0), 3), .05, 3, 2), "hladka", ZEM, "#8fbf55", sh=.2)
    v = smer(lathe([(.40, 0), (.47, .04), (.50, .11), (.44, .17), (.36, .15)], 20, cap=False), (0, -.80, .60), (0, -.42, .27)); m.p(v, "hladka", ZEM2, "#dcb184", sh=.1)
    m.p(smer(ball((.41, .41, .05), sub=3), (0, -.80, .60), (0, -.49, .33)), "hladka", "#2c1a22", "#3a2430", sh=0, ao=0); travka(m, .84, 6, .2); m.hotovo()
def kankoviste():
    """Převržený kalamář, ze kterého vytéká inkoust a rodí se kaňky."""
    m = Model(); K = lambda: lathe([(0, 0), (.36, 0), (.42, .06), (.42, .40), (.36, .50), (.18, .56), (.17, .66), (.23, .68), (.23, .75), (.15, .76), (.14, .60), (0, .58)], 20)
    m.p(move(K(), (.30, .22, .40), (0, -1.45, .5)), "sklo" if 0 else "hladka", "#4fa3b8", "#a9e4ea", sh=.12)
    m.p(wobble(ball((.62, .48, .05), (-.40, -.30, .02), 3), .06, 3, 4), "hladka", IN, IN2, sh=0); m.p(tube([(-.24, -.10, .46), (-.42, -.20, .36), (-.48, -.26, .10)], [.10, .09, .13], 8), "hladka", IN, IN2, sh=0)
    for x, y, s in ((-1.05, -.15, .10), (-.80, -.75, .13), (.15, -.72, .09), (-1.0, -.55, .07)): m.p(ball((s, s, .04), (x, y, .015), 2), "hladka", IN, IN2, sh=0)
    m.hotovo()
def mysi_dira():
    """Kámen se škvírou a malými dvířky: vejde se jen myšák."""
    m = Model(); m.p(kamen((.95, .62, .86), (0, .18, .42), 5), "kamen", KA, KA2); m.p(smer(ball((.25, .30, .05), sub=2), (0, -1, .08), (0, -.40, .26)), "hladka", "#2c1a22", "#3a2430", sh=0, ao=0)
    m.p(move(lat((.20, .05, .42), (0, 0, .21), .03), (-.30, -.52, .03), (0, 0, .9)), "drevo", D1, D2); m.p(ball((.03, .03, .03), (-.24, -.60, .24), 1), "kov", "#e0a024", "#ffd95e"); travka(m, .98, 6, .3); m.hotovo()
def skala_prasklina():
    """Skála s prasklinou: rozbije ji permoník."""
    m = Model(); m.uzel("skala", (0, 0, 0)); m.p(kamen((1.05, .75, 1.05), (0, 0, .55), 8), "kamen", KA, KA2, u="skala"); L = [(-.10, 1.42), (.12, 1.15), (-.10, .92), (.16, .66), (-.02, .42), (.10, .12)]
    m.p(tube([(x, -.70-.16*math.sin(z*1.9), z) for x, z in L], [.02, .05, .06, .06, .05, .03], 6), "hladka", "#3a2c4c", "#4a3a5c", sh=0, u="skala"); m.p(tube([(.16, -.80, .66), (.42, -.70, .80), (.58, -.60, .74)], [.05, .035, .015], 6), "hladka", "#3a2c4c", "#4a3a5c", sh=0, u="skala"); travka(m, 1.0, 5, .6); m.hotovo()
def stojan_pastelek():
    """Dřevěný stojan s osmi otvory. Pastelky do něj dosazuje hra."""
    m = Model(); m.p(polstar((3.5, .60, .34), (0, 0, .30), .10), "drevo", D1, D2, sh=.2)
    for x in (-1.45, 1.45): m.p(polstar((.34, .74, .30), (x, 0, .13), .08), "drevo", "#7d4a26", D1, sh=.2)
    for i in range(8): m.p(lathe([(.155, .455), (.18, .475), (.155, .495), (.12, .47)], 14, (-1.47+i*.42, 0, 0)), "kov", "#e0a024", "#ffd95e"); m.p(lathe([(.13, .472), (0, .472)], 12, (-1.47+i*.42, 0, 0)), "hladka", "#2c1a22", "#3a2430", sh=0, ao=0)
    m.hotovo()
if __name__ == "__main__":
    import sys; R = dict(hlina=hlina, nora=nora, kankoviste=kankoviste, mysi_dira=mysi_dira, skala_prasklina=skala_prasklina, stojan_pastelek=stojan_pastelek); main(R)
