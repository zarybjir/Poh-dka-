"""Spojí místa jeskyní a tajemství z oblastí (game/tests/mista_pobytu.gd) do game/pobyt/mista.json a rozdělí jim obsah.
usage: python mista.py <složka s výsledky> <game/pobyt>"""
import sys, json, random, os
SRC, OUT = sys.argv[1:3]; o = {}
DRUH = {"hallstatt": ["stola", "krapnik"], "glockner": ["led", "krapnik", "stola"], "geiranger": ["stola", "krapnik", "led"], "eiger": ["krapnik", "led"], "yosemite": ["stola", "krapnik"], "fitzroy": ["led", "krapnik"]}
NAZEV = {"krapnik": "Krápníková jeskyně", "stola": "Stará štola", "led": "Ledová jeskyně"}
poc = {k: 0 for k in NAZEV}
for r in DRUH:
    d = json.load(open(f"{SRC}/{r}.json")); rn = random.Random(r); J = []
    for i, j in enumerate(d["jeskyne"]):
        t = DRUH[r][i % len(DRUH[r])]; poc[t] += 1
        J.append(dict(id=f"{r}:{i}", x=j["x"], z=j["z"], kam=j["kam"], druh=t, n=(poc[t]-1) % 4+1, jm=f"{NAZEV[t]}, {j['voda']}"))
    T = []; vody = sorted(set(m["voda"] for m in d["mista"]))
    for v in vody:
        M = [m for m in d["mista"] if m["voda"] == v]; br = [m for m in M if m.get("breh")]; su = [m for m in M if not m.get("breh")]; rn.shuffle(su); u = lambda t, m, **k: T.append(dict(t=t, x=m["x"], z=m["z"], **k))
        if br and len(su) > 3:
            c = max(su[:6], key=lambda m: -abs(m["cesta"]-160)); su.remove(c); u("lahev", br[0], cil=len(T)+1); u("poklad", c)     # vzkaz ukazuje na zakopanou truhlu
        for t in ("runa", "muzik", "tabor", "muzik", "runa"):
            if su: u(t, su.pop())
    vr = [m for m in d["mista"] if not m.get("breh") and m["cesta"] > 120 and all(abs(m["x"]-t["x"])+abs(m["z"]-t["z"]) > 25 for t in T)]; rn.shuffle(vr)
    for m in vr[:2]: T.append(dict(t="vrak", x=m["x"], z=m["z"]))
    for i, t in enumerate(T): t["id"] = f"{r}:{t['t']}:{i}"
    o[r] = dict(jeskyne=J, tajemstvi=T); print(r, len(J), "jeskyní,", len(T), "tajemství")
os.makedirs(OUT, exist_ok=True); json.dump(o, open(f"{OUT}/mista.json", "w"), ensure_ascii=False, separators=(",", ":")); print(os.path.getsize(f"{OUT}/mista.json")//1024, "KB")
