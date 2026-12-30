class_name Useky
extends RefCounted
## Úseky, ve kterých hmota světa určuje, jak se dítě hýbe: dort odráží, porcelán praská, tma se škrábe, peřiny kloužou, listy se otáčejí.
## Úsek "z" se přistaví před začátek úrovně, "k" za její konec (posune cíl). Kreslí se v místních souřadnicích: x od začátku úseku, z od osy cesty, h od výšky podlahy.
const Z := {"u12": ["schody", 22], "u13": ["studna", 20], "u21": ["prebeh", 33], "u22": ["pole", 24], "u23": ["talire_nahoru", 24], "u31": ["skrab", 28], "u32": ["skrab_nahoru", 24], "u33": ["skrab_spech", 26], "u41": ["skluz", 36], "u42": ["skluz_tunel", 32], "u43": ["skluz_kuzelky", 26], "u51": ["listy", 31], "u52": ["listy_schody", 26], "u53": ["listy_trun", 25]}
const K := {"u11": ["zlodejka", 29], "u12": ["kapela", 29], "u21": ["klikata", 37], "u22": ["dve_cesty", 28], "u31": ["rozcesti", 27], "u32": ["skrab_skoky", 31], "u41": ["skluz_retez", 43], "u42": ["skluz_let", 37], "u51": ["dvojice", 27], "u52": ["listy_vir", 28]}
var L: Level
var x0 := 0
var y0 := 0.0
var z0 := 0
var _zz := {}              # stav úseku na začátku a na konci: [x0, y0, z0]
var _kk := {}
var v := []                # věci právě stavěného úseku v pořadí průchodu
func _init(l: Level) -> void:
	L = l; var kde: Array = K.get(L.id, []); var s := L.start_p; var ma: bool = Z.has(L.id)
	if not kde.is_empty():
		var c: Vec = null; for q in L.things: if q is Cil: c = q
		var x := floori(c.position.x); var z := floori(c.position.z); var y := L.floor_at(c.position.x, c.position.z); while L.is_floor(x + .5, z + .5): x += 1
		x0 = x; y0 = y; z0 = z; v = []; call(kde[0]); _kk = {"x": x0, "y": y0, "z": z0, "v": v, "n": kde[0]}; c.position = Vector3(x0 + int(kde[1]) - 3.0, 0, z0 + .5); c.position.y = L.floor_at(c.position.x, c.position.z); dej(Kasna, 1.6, -2.2, 0, {"dosah": 3.4})
	if ma:
		var x := floori(s.x); var z := floori(s.z); while L.is_floor(x - .5, z + .5): x -= 1
		var n: int = Z[L.id][1]; x0 = x - n; y0 = s.y; z0 = z; v = []; call(Z[L.id][0]); _zz = {"x": x0, "y": y0, "z": z0, "v": v, "n": Z[L.id][0]}; L.start(x0 + 1.8, z0 + .5); dej(Kasna, n - 1.6, -2.2, L.floor_at(x0 + n - 1.6, z0 - 2.2) - y0 if L.is_floor(x0 + n - 1.6, z0 - 2.2) else 0.0, {"dosah": 3.4})
# --- stavění
func zem(x: int, z: int, w: int, d: int, h := 0.0, t := 0) -> void: L.pole(x0 + x, z0 + z, w, d, y0 + h, t)
func mez(x: int, w: int, dno := -4.5) -> void:
	var hl := y0 - 1.3 if L.world == 1 else NAN; L.dira(x0 + x, z0 - 6, w, 13, hl)
	for i in w: for j in 13: L.propast[Vector2i(x0 + x + i, z0 - 6 + j)] = y0 + dno
func cesta(b: Array, t := 1) -> void: L.cesta(b.map(func(q): return [x0 + q[0], z0 + q[1]]), 2.0, t)
func dej(c: GDScript, x: float, z: float, h := 0.0, p := {}) -> Vec: p.y = y0 + h; return L.dej(c, x0 + x, z0 + z, p)
func krok(c: GDScript, x: float, z: float, h := 0.0, p := {}) -> Vec: var q := dej(c, x, z, h, p); v.append(q); return q
func rada(c: GDScript, x: float, z: float, n: int, dx: float, p := {}) -> void: for i in n: krok(c, x + i * dx, z, 0.0, p.duplicate())
func kap(b: Array) -> void: L.kap(b.map(func(q): return [x0 + q[0], z0 + q[1], y0 + (q[2] if q.size() > 2 else 0.0)]))
func oblouk(xa: float, xb: float, z: float, ha: float, hb: float, vys: float, n := 5) -> void: for i in n: var k := (i + .5) / n; kap([[lerpf(xa, xb, k), z, lerpf(ha, hb, k) + sin(k * PI) * vys]])
func rada_k(xa: float, xb: float, z: float, n: int, h := 0.0) -> void: for i in n: kap([[lerpf(xa, xb, float(i) / maxi(1, n - 1)), z, h]])
func rekni(x: float, veta: String, r := 2.6, h := 0.0) -> void: dej(Napoveda, x, .5, h, {"veta": veta, "vzdy": true, "r": r})
func zly(druh: String, x: float, z: float, h := 0.0, p := {}) -> void: p.y = y0 + h; L.nepritel(druh, x0 + x, z0 + z, p)
func ozdoba(m: String, x: float, z: float, h := 0.0, p := {}) -> void: p.y = y0 + h; p.vzdy = true; L.kulisa(m, x0 + x, z0 + z, p)
func G_() -> int: return 4 if Game.diff == 0 else 5      # šířka mezery, kterou přeletí jen skok ze skluzu

# ================= 1 dort: želé odráží, tři odrazy po sobě vynesou nejvýš =================
func schody() -> void:
	zem(0, -3, 5, 7); mez(5, 12); cesta([[0, .5], [5, .5]]); rekni(2.6, "zele_1")
	for i in 3: zem(6 + i * 4, [0, -2, 0][i], 2, 2, i * .8); krok(Zele, 7 + i * 4, [1.0, -1.0, 1.0][i], i * .8); oblouk(4.6 + i * 4, 7 + i * 4, [.8, 0.0, 0.0][i], .4 + i * .8, .8 + i * .8, 1.6, 3)
	zem(17, -3, 5, 7, 2.6); zly("kanka", 19.5, 2, 2.6); zly("kanka", 20.5, -1, 2.6, {"od": 1}); L.pole(x0 + 21, z0 - 3, 1, 7, y0)
func studna() -> void:
	zem(0, -3, 6, 7); krok(Zele, 4.9, .5); zem(6, -3, 3, 7, 3.5); for i in 4: kap([[4.9, .5, 1.3 + i * .8]])
	mez(9, 7); zem(10, -2, 2, 2, 2.4); krok(Zele, 11, -1, 2.4, {"taje": true}); zem(13, 1, 2, 2, 1.2); krok(Zele, 14, 2, 1.2, {"taje": true}); oblouk(9, 11, -.6, 3.4, 3.0, .8, 3); oblouk(11, 14, .5, 3.4, 2.0, 1.4, 3); zem(16, -3, 4, 7)
# --- závěry prvních dvou stránek: každá má na konci svou událost, ne jen cestu ke knize
## 1-1: kaňka sebrala hostům dárky, malý souboj.
func zlodejka() -> void:
	zem(0, -4, 6, 9); L.kruh(x0 + 13.0, z0 + .5, 7.6, y0); zem(20, -1, 3, 4); zem(23, -4, 6, 9); cesta([[0, .5], [27, .5]])
	var b := KankaZlodejka.new(); b.L = L; b.p = {"r": 7.0, "hp": 3, "nitky": false}; b.position = Vector3(x0 + 13.0, y0, z0 + .5); L.enemies.append(b); L.set("boss_", b); dej(Brana, 21.5, .5, 0.0, {"kdyz": "boss", "id": "zl_b"})
## 1-2: Vypravěč pověsil kapelu na nitky, děti ji odstřihnou a kapela zahraje.
func kapela() -> void:
	zem(0, -4, 4, 9); L.kruh(x0 + 12.0, z0 + .5, 8.2, y0); zem(19, -1, 4, 4); zem(23, -4, 6, 9); cesta([[0, .5], [27, .5]]); L._keep_r.append([Vector2(x0 + 12.0, z0 + .5), 6.5])
	for i in 3: krok(Muzikant, 12.0 + [-3.0, .4, 3.0][i], .5 + [-1.6, 2.2, -2.0][i], 0.0, {"id": "mu%d" % (i + 1), "nastroj": ["buben", "trubka", "housle"][i], "hlas": i})
	dej(Kapela, 12, .5, 0.0, {"id": "kapela"}); dej(Brana, 21.5, .5, 0.0, {"kdyz": "kapela"}); var j := 0
	for q in [["kachnatko", 6.6, -3.4, 1.0], ["pernicek", 7.6, 5.2, 1.2], ["kotatko", 16.6, 4.6, 1.1], ["kachnatko", 17.2, -3.6, .9], ["pernicek", 11.6, -5.4, 1.3]]: dej(Host, q[1], q[2], 0.0, {"druh": q[0], "mer": q[3], "dela": "tanci", "kdy": "hudba", "rot": j * 61.0}); j += 1
# ================= 2 porcelán: přeběhnout, nebo po špičkách =================
func prebeh() -> void:
	zem(0, -3, 5, 7); mez(5, 12); cesta([[0, .5], [5, .5]]); rekni(2.8, "talir_1"); rada(Talir, 6, .5, 6, 2.0); rada_k(6, 16, .5, 6); zem(17, -3, 4, 7); rekni(19, "talir_2"); mez(21, 8); rada(Talir, 22, .5, 4, 2.0, {"tenky": true}); rada_k(22, 28, .5, 4); zem(29, -3, 4, 7)
func klikata() -> void:
	zem(0, -4, 5, 9); mez(5, 24); for i in 4: krok(Talir, 6.4 + i * 2.9, [.5, -1.2, .8, -.6][i]); kap([[6.4 + i * 2.9, [.5, -1.2, .8, -.6][i], .2]])
	zem(17, -1, 2, 3); for i in 5: krok(Talir, 20 + i * 2, .5, 0.0, {"tenky": i in [2, 4]}); kap([[20 + i * 2, .5, 0]])
	zem(29, -4, 8, 9); zly("letavka", 12, 1.5, .8, {"od": 2})
func pole() -> void:
	zem(0, -3, 5, 7); mez(5, 12); zem(17, -3, 7, 7); rekni(2.8, "talir_2"); var M := ["oo.oot", ".ott.o", "oo.oo."]
	for j in 3: for i in 6: if M[j][i] != ".": var q := dej(Talir, 6 + i * 2, -1.5 + j * 2, 0, {"tenky": M[j][i] == "t"}); q.set_meta("ij", [i, j]); if M[j][i] == "t" or j == 2: kap([[6 + i * 2, -1.5 + j * 2]])
	for c in [[0, 0], [1, 0], [1, 1], [2, 1], [3, 1], [3, 0], [4, 0], [5, 0]]: v.append(L.things.filter(func(q): return q is Talir and q.has_meta("ij") and q.get_meta("ij") == c)[-1])
func dve_cesty() -> void:
	zem(0, -4, 4, 9); mez(4, 16); rekni(2.2, "talir_3", 2.4); for i in 8: dej(Talir, 5 + i * 2, -2.0, 0, {"tenky": true}); kap([[4.7 + i * 2, -2.0], [5.5 + i * 2, -2.0]])
	dej(Srdicko, 13, -2.0); for i in 5: krok(Talir, [5.2, 8.4, 11.6, 14.8, 18.0][i], [2.5, 3.0, 2.2, 3.0, 2.5][i]); kap([[[5.2, 8.4, 11.6, 14.8, 18.0][i], [2.5, 3.0, 2.2, 3.0, 2.5][i], .3]])
	zly("letavka", 10, 4.4, .8, {"od": 1}); zem(20, -4, 8, 9)
func talire_nahoru() -> void:
	zem(0, -3, 5, 7); mez(5, 12); cesta([[0, .5], [5, .5]]); for i in 4: krok(Talir, 6.4 + i * 2.8, [.5, -.8, .8, .5][i], .9 * (i + 1)); kap([[6.4 + i * 2.8, [.5, -.8, .8, .5][i], .9 * (i + 1) + .2]])
	zem(17, -3, 3, 7, 3.6); zem(20, -3, 4, 7); zly("kanka", 18.4, 2.2, 3.6, {"od": 1})
# ================= 3 škrabací obrázek: cestu tmou je třeba si vyškrábat =================
func skrab() -> void:
	zem(0, -3, 5, 7); cesta([[0, .5], [5, .5]]); mez(5, 4); rekni(2.8, "skrab_1"); krok(Vryp, 6, .5, 0.0, {"ukaz": true}); krok(Vryp, 8, .5); zem(9, -3, 4, 7); rekni(11, "skrab_2"); mez(13, 10)
	for q in [[14, .5], [16, .5], [16, 2.5], [18, 2.5], [20, 2.5], [20, .5], [22, .5]]: krok(Vryp, q[0], q[1]); kap([q])
	zem(23, -3, 5, 7)
func rozcesti() -> void:
	zem(0, -3, 5, 7); mez(5, 14); rekni(2.8, "skrab_3"); for q in [[6, .5], [8, .5], [8, -1.5], [10, -1.5], [12, -1.5], [12, .5], [14, .5], [16, .5], [18, .5]]: krok(Vryp, q[0], q[1], 0, {"tajna": q[0] > 7}); kap([q])
	for q in [[8, 2.5], [10, 2.5], [12, 2.5]]: dej(Vryp, q[0], q[1], 0, {"tajna": true})
	dej(Srdicko, 12, 2.5); zem(19, -3, 8, 8)
func skrab_nahoru() -> void:
	zem(0, -3, 5, 7); cesta([[0, .5], [5, .5]]); mez(5, 10); for i in 4: krok(Vryp, 6.2 + i * 2.4, [.5, .9, .1, .5][i], .8 * (i + 1)); kap([[6.2 + i * 2.4, [.5, .9, .1, .5][i], .8 * (i + 1) + .2]])
	zem(15, -4, 4, 8, 3.7); zem(19, -3, 5, 7); zly("kanka", 17.4, 2, 3.7, {"od": 1})
func skrab_skoky() -> void:
	zem(0, -4, 5, 8); mez(5, 18); for q in [[6.4, .5], [9.4, .5], [12.4, -.6], [15.4, -.2], [18.6, .8], [21.8, .5]]: krok(Vryp, q[0], q[1]); kap([[q[0], q[1], .3]])
	zly("letavka", 14, 3.0, .8, {"od": 1}); zem(23, -4, 8, 9)
func skrab_spech() -> void:
	zem(0, -3, 5, 7); cesta([[0, .5], [5, .5]]); mez(5, 16); rekni(2.8, "skrab_2"); for i in 8: krok(Vryp, 6 + i * 2, .5, 0, {"zivot": .5}); kap([[6 + i * 2, .5]])
	zem(21, -3, 5, 7); zly("letavka", 12, 3.0, .8, {"od": 2})
# ================= 4 peřiny: skluz po břiše a dlouhý skok =================
func skluz() -> void:
	zem(0, -3, 5, 7); zem(5, -2, 10, 5, 0, 1); rekni(2.8, "skluz_1"); for i in 3: zly("kanka", 9 + i * 2, .5); rada_k(6, 14, .5, 5)
	zem(15, -3, 4, 7); rekni(17, "skluz_2"); zem(19, -1, 5, 3, 0, 1); mez(24, 5); if G_() == 4: zem(24, -1, 1, 3, 0, 1)
	oblouk(24, 29, .5, .3, .3, 1.5); zem(29, -3, 7, 7)
func skluz_retez() -> void:
	zem(0, -4, 4, 9); mez(4, 31); zem(4, -1, 6, 3, 0, 1); zem(15, -1, 5, 3, 0, 1); zem(25, -1, 5, 3, 0, 1); rekni(2.2, "skluz_3", 2.4); if G_() == 4: for x in [10, 20, 30]: zem(x, -1, 1, 3, 0, 1)
	for x in [10, 20, 30]: oblouk(x, x + 5, .5, .3, .3, 1.5)
	zem(35, -4, 8, 9)
func skluz_tunel() -> void:
	zem(0, -3, 6, 7); mez(6, 19); zem(6, -1, 14, 3, 0, 1); dej(Tunel, 10.5, .5, 0, {"delka": 3.0, "model": "kmen_tunel"}); zly("kanka", 14.5, .5); zly("kanka", 16.5, .5, 0, {"od": 1}); if G_() == 4: zem(20, -1, 1, 3, 0, 1)
	oblouk(20, 25, .5, .3, .3, 1.5); zem(25, -3, 7, 7)
func skluz_let() -> void:
	zem(0, -4, 4, 9); mez(4, 25, -8.0); zem(4, -1, 7, 3, 0, 1); zem(17, -1, 6, 3, -2.4, 1); if G_() == 4: zem(23, -1, 1, 3, -2.4, 1)
	zem(29, -4, 8, 9, -4.8); oblouk(11, 17, .5, .4, -2.0, 1.9, 6); oblouk(23, 29, .5, -2.0, -4.4, 1.9, 6); rekni(2.2, "skluz_3", 2.4)
func skluz_kuzelky() -> void:
	zem(0, -3, 5, 7); zem(5, -3, 11, 7, 0, 1); for q in [[9, .5], [11, -.5], [11, 1.5], [13, -1.5], [13, .5], [13, 2.5]]: zly("kanka", q[0], q[1])
	zem(16, -3, 10, 7); rekni(2.8, "skluz_1"); rada_k(6, 15, .5, 5)
# ================= 5 knihy: skok otočí listy =================
func listy_(b: Array) -> void: for i in b.size(): var q: Array = b[i]; krok(ListKnihy, q[0], q[1], q[3] if q.size() > 3 else 0.0, {"s": q[2], "prvni": i == 0}); kap([[q[0], q[1], (q[3] if q.size() > 3 else 0.0) + .1]])
func listy() -> void:
	zem(0, -3, 5, 7); cesta([[0, .5], [5, .5]]); mez(5, 8); rekni(2.8, "list_1" if Game.hraci.size() == 1 else "list_3"); listy_([[6.4, .5, 1], [9.0, .5, 0], [11.6, .5, 1]]); zem(13, -3, 4, 7); mez(17, 10); listy_([[18.3, .5, 1], [20.8, -.2, 0], [23.3, .8, 1], [25.7, .5, 0]]); zem(27, -3, 4, 7)
func dvojice() -> void:
	zem(0, -4, 5, 9); mez(5, 13); rekni(2.8, "list_2" if Game.hraci.size() == 1 else "list_3"); listy_([[6.2, .5, 1], [8.4, .5, 1], [11.0, .5, 0], [11.0, -1.7, 0], [13.6, -1.7, 1], [15.8, -1.7, 1]]); zem(18, -4, 9, 9)
func listy_schody() -> void:
	zem(0, -4, 5, 8); mez(5, 10); listy_([[6.4, .5, 1, .7], [8.9, .5, 0, 1.4], [11.4, .5, 1, 2.1], [13.8, .5, 0, 2.8]]); zem(15, -4, 4, 8, 3.4); zem(19, -4, 7, 8); zly("kanka", 17, 2, 3.4, {"od": 1})
func listy_vir() -> void:
	zem(0, -4, 5, 8); mez(5, 15); listy_([[6.4, .5, 1], [8.9, .5, 0], [8.9, -2.1, 1], [11.5, -2.1, 0], [13.7, -2.1, 0], [13.7, .5, 1], [16.3, .5, 0], [18.7, .5, 1]]); zly("letavka", 11, 1.4, 1.0, {"od": 2}); zem(20, -4, 8, 8)
func listy_trun() -> void:
	zem(0, -3, 5, 7); cesta([[0, .5], [5, .5]]); mez(5, 15); listy_([[6.2, .5, 1], [8.4, .5, 1], [11.0, 1.2, 0], [13.6, .5, 1], [15.8, .5, 1], [18.4, .5, 0]]); zem(20, -3, 5, 7)

# ================= automatický hráč =================
func projdi(b: Bot) -> void:
	if not _zz.is_empty(): await b.until(func(): return not L.talking and L.time > .5, 90.0, "úvod"); await _projdi(b, _zz)
	await L.solve(b)
	if not _kk.is_empty(): await b.until(func(): return not L.talking, 60.0, "konec"); await _projdi(b, _kk); await b.go(L.things.filter(func(q): return q is Cil)[0].global_position.x - .6, z0 + .5 if _zz.is_empty() else float(_kk.z) + .5, .8)
var B: Bot
func _projdi(b: Bot, u: Dictionary) -> void: B = b; x0 = u.x; y0 = u.y; z0 = u.z; v = u.v; if b.fail == "": await call("_r_" + u.n)
func jdi(x: float, z := .5, tol := .25) -> void: await B.go(x0 + x, z0 + z, tol)
## Opakuje pokus, dokud hrdina nestojí za x. Po pádu ho bublina vrátí a zkouší se znovu.
func zkus(od: float, za: float, f: Callable, nm: String, z := .5) -> void:
	for i in 9:
		if B.fail != "": return
		await jdi(od, z); await f.call(); B.stop(); await B.crouch(false); Input.action_release("skok"); while B.p().dead: await B.tick()
		for k in 5: await B.tick()
		if B.pos().x > x0 + za - .3: return
	B.bad("úsek " + nm)
## Pohyb k bodu, dokud nespadne. Vrací false po pádu.
func mir(x: float, z: float, tol: float, skok := false, t := 4.0) -> bool:
	var pad := B.p().falls; var c := 0.0; if skok: Input.action_press("skok")
	while c < t:
		var d := Vector3(x, 0, z) - B.pos(); d.y = 0; B._move(d.normalized() * clampf(d.length() * 2.6, .25, 1.0)); await B.tick(); c += .0167; if c > .3: Input.action_release("skok")
		if B.p().falls != pad or B.p().dead: B.stop(); return false
		if d.length() < tol and (not skok or B.p().is_on_floor() and c > .3): B.stop(); return true
	B.stop(); return false
## Odrazy po želé: i, ... = kolikrát se na které věci odrazit; potom dopad na (x, z).
func odrazy(q: Array, kr: Array, x: float, z: float, vyska: float) -> void:
	var pad := B.p().falls; var c := 0.0; var i := 0; var n: int = B.p().odrazu; Input.action_press("skok")
	while c < 14.0:
		var hotovo: bool = i >= q.size(); var g := Vector3(x0 + x, 0, z0 + z) if hotovo else (q[i] as Vec).global_position
		var d := g - B.pos(); d.y = 0; B._move(d.normalized() * clampf(d.length() * 2.6, 0, 1)); await B.tick(); c += .0167; if c > .3: Input.action_release("skok")
		if B.p().falls != pad or B.p().dead: return
		if B.p().odrazu > n: n = B.p().odrazu; if not hotovo: kr[i] -= 1; if kr[i] <= 0: i += 1
		if B.p().is_on_floor() and c > .5: if hotovo and B.pos().y > y0 + vyska - .3 or not hotovo: return
func _r_schody() -> void: await zkus(4.4, 17, func(): await odrazy([v[0], v[1], v[2]], [1, 1, 1], 18.4, .5, 2.6), "želé"); await jdi(20.4); await jdi(21.6)
func _r_studna() -> void: await zkus(2.8, 6, func(): await odrazy([v[0]], [3], 7.4, .5, 3.5), "želé 1"); await zkus(8.4, 16, func(): await odrazy([v[1], v[2]], [1, 1], 17.4, .5, 0), "želé 2")
func _r_zlodejka() -> void:
	await jdi(7.5); var o: Boss = L.get("boss_"); await B.until(func(): return o.active or o.dead, 60.0, "zlodějka přišla"); await B.boss(o); await B.flag("boss"); await B.until(func(): return not L.talking, 30.0); await jdi(19); await jdi(24)
func _r_kapela() -> void:
	await jdi(7.0); await B.until(func(): return not L.talking and v.any(func(q): return q.visi), 60.0, "kapela visí")
	for q in v:
		var n := 0
		while q.visi and B.fail == "" and n < 30: n += 1; if not await B._fight(): await B.brush(q.global_position.x, q.global_position.z); await B.wait(.3)
		if q.visi: B.bad("muzikant")
	await B.flag("kapela", 30.0); await B.until(func(): return not L.talking, 30.0); await jdi(17.5); await jdi(24)
func talire(od: int, do_: int, x: float, z := .5) -> void:
	for i in range(od, do_ + 1):
		var q: Vec = v[i]; var d := (q.global_position - B.pos()) * Vector3(1, 0, 1); var sk: bool = d.length() > 2.35 or q.global_position.y > B.pos().y + .3; var te: bool = q.p.get("tenky", false); if te and not B.p().crouch: await B.crouch(true)
		if not await mir(q.global_position.x, q.global_position.z, .5 if sk else .55, sk, 5.0): return
		if not te and B.p().crouch: await B.crouch(false)
	var f: Vec = v[do_]; var sk2: bool = x0 + x - f.global_position.x > 2.4; if B.p().crouch and sk2: await B.crouch(false)
	await mir(x0 + x, z0 + z, .4, sk2, 5.0)
func _r_prebeh() -> void: await zkus(4.0, 17, func(): await talire(0, 5, 17.8), "talíře"); await zkus(20.0, 29, func(): await talire(6, 9, 29.9), "tenké")
func _r_klikata() -> void: await zkus(4.2, 17, func(): await talire(0, 3, 18.0), "klikatá"); await zkus(17.8, 29, func(): await talire(4, 8, 30.2), "běh")
func _r_pole() -> void: await zkus(4.4, 17, func(): await talire(0, 7, 18.2, -1.0), "pole", -1.2)
func _r_dve_cesty() -> void: await zkus(3.0, 20, func(): await talire(0, 4, 21.0, 1.5), "dvě cesty")
func _r_talire_nahoru() -> void: await zkus(4.2, 17, func(): await talire(0, 3, 18.0), "talíře nahoru"); await jdi(21.4)
func vrypy(od: int, do_: int, x: float, z := .5) -> void:
	for i in range(od, do_ + 1):
		var q: Vryp = v[i]; var n := 0
		while not q.jede() or q._z < 1.5:
			n += 1; if n > 8 or B.p().dead: return
			for k in 24: if B.p()._swing > 0: await B.tick()
			var d := (q.global_position - B.pos()) * Vector3(1, 0, 1); var kr := 0
			while d.length() > 2.35 and kr < 40: kr += 1; B._move(d.normalized() * .5); await B.tick(); d = (q.global_position - B.pos()) * Vector3(1, 0, 1)
			await B.face(q.global_position.x, q.global_position.z)
			await B.tick(); B.stop(); await B.tap("stetec"); await B.wait(.12)
		var sk: bool = ((q.global_position - B.pos()) * Vector3(1, 0, 1)).length() > 2.45 or i > od and ((q.global_position - v[i - 1].global_position) * Vector3(1, 0, 1)).length() > 2.3 or q.global_position.y > B.pos().y + .3
		if not await mir(q.global_position.x + (.45 if i < do_ and v[i + 1].global_position.x > q.global_position.x + 2.6 else 0.0), q.global_position.z, .3, sk): return
	await mir(x0 + x, z0 + z, .4, B.p().global_position.y < y0 + 3.4 and v[do_].p.y > y0 + 2.0)
func _r_skrab() -> void: await zkus(4.4, 9, func(): await vrypy(0, 1, 10.0), "škrábání 1"); await zkus(12.4, 23, func(): await vrypy(2, 8, 24.0), "škrábání 2")
func _r_rozcesti() -> void: await zkus(4.4, 19, func(): await vrypy(0, 8, 20.0), "rozcestí")
func _r_skrab_nahoru() -> void: await zkus(4.4, 15, func(): await vrypy(0, 3, 16.0), "škrábání nahoru"); await jdi(20.4)
func _r_skrab_skoky() -> void: await zkus(4.4, 23, func(): await vrypy(0, 5, 24.0), "škrábání skoky")
func _r_skrab_spech() -> void: await zkus(4.4, 21, func(): await vrypy(0, 7, 22.0), "škrábání spěch")
## Rozběh, skluz a skok na každé hraně.
func sklouzni(drep: float, hrany: Array, x: float) -> void:
	var pad := B.p().falls; var c := 0.0; var i := 0; var dr := false; var td := 0.0
	while c < 12.0:
		B._move(Vector3(1, 0, clampf((z0 + .5 - B.pos().z) * 1.5, -.5, .5))); await B.tick(); c += .0167; var lx := B.pos().x - x0
		if not dr and lx > drep: dr = true; td = c; Input.action_press("drep")
		if i < hrany.size() and lx > hrany[i] - .45: i += 1; Input.action_press("skok"); for k in 8: await B.tick()
		else: Input.action_release("skok")
		if dr and c > td + .3 and B.p().skl <= 0.0 and B.p().is_on_floor() and not B.p()._low() and i < hrany.size() and lx < hrany[i] - 2.0: Input.action_release("drep"); dr = false; drep = lx + .8
		if B.p().falls != pad or B.p().dead or lx > x: break
	Input.action_release("drep"); Input.action_release("skok"); B.stop(); await B.wait(.4)
func _hr(a: Array) -> Array: return a if G_() == 5 else a.map(func(q): return q + 1)
func _r_skluz() -> void: await zkus(3.4, 15, func(): await sklouzni(5.4, [], 15.6), "skluz 1"); await zkus(17.0, 29, func(): await sklouzni(19.0, _hr([24]), 29.6), "skluz 2")
func _r_skluz_retez() -> void: await zkus(2.0, 35, func(): await sklouzni(4.4, _hr([10, 20, 30]), 35.6), "řetěz skluzů")
func _r_skluz_tunel() -> void: await zkus(4.6, 25, func(): await sklouzni(7.4, _hr([20]), 25.6), "skluz tunelem")
func _r_skluz_let() -> void: await zkus(2.0, 17, func(): await sklouzni(5.0, [11], 17.6), "let 1"); await zkus(17.4, 29, func(): await sklouzni(20.0, _hr([23]), 29.6), "let 2")
func _r_skluz_kuzelky() -> void: await zkus(3.4, 16, func(): await sklouzni(5.6, [], 16.6), "kuželky")
func po_listech(od: int, do_: int, x: float) -> void:
	for i in range(od, do_ + 1):
		var q: ListKnihy = v[i]
		if L.hraci.size() > 1: await B.until(func(): return L.strana == q.p.s and L.list_t > .15 and L.list_t < (1.9 if i > od and v[i - 1].p.s == q.p.s else .5) or B.p().dead, 12.0, "list")
		elif i == od and L.strana == q.p.s: await B.wait(.8); if L.strana == q.p.s: await B.tap("skok"); await B.wait(.8)
		if B.p().dead: return
		var st: bool = L.strana == q.p.s and L.hraci.size() == 1
		if not await mir(q.global_position.x, q.global_position.z, .4, not st or q.global_position.y > B.pos().y + .3): return
	await mir(x0 + x, z0 + .5, .4, true)
func _r_listy() -> void: await zkus(4.5, 13, func(): await po_listech(0, 2, 14.2), "listy 1"); await zkus(16.5, 27, func(): await po_listech(3, 6, 28.2), "listy 2")
func _r_dvojice() -> void: await zkus(4.5, 19, func(): await po_listech(0, 5, 20.2), "dvojice")
func _r_listy_schody() -> void: await zkus(4.5, 15, func(): await po_listech(0, 3, 16.2), "listy schody"); await jdi(20.4)
func _r_listy_vir() -> void: await zkus(4.5, 20, func(): await po_listech(0, 7, 21.2), "vír listů")
func _r_listy_trun() -> void: await zkus(4.5, 20, func(): await po_listech(0, 5, 21.2), "listy")
