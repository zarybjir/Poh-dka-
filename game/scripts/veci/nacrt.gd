class_name Nacrt
extends Vec
## Náčrt, který ožije jakoukoli barvou: barva určí, čím se stane. p.barva = co je na něm předkreslené (doporučená barva, jen ta nastaví příznak).
## Suchý štětec barvu bere zpátky na paletu, mokrý ji přidá, správná barva z něj udělá rovnou správnou věc (Hrac.smichej). Správně obarvenou věc už mokrý štětec nezmění.
## start = barva, na kterou ho Vypravěč přemaloval. Bublina nad ním pak ukazuje správnou.
## barva r pružicí houba (v), b gejzír (h), y most ze světla (delka, osa), g schodiště z listů (h, smer [x,z]; stojí na jeho začátku, vodorovně měří h * SCHODY), o oheň, p obláček (body, rychlost).
var done := false
var bar := ""              # barva, kterou náčrt právě má
var gh: Node3D
var _ic: Node3D
var _b: AnimatableBody3D
var _tl := 0.0
var _w: Node3D
var _hb: Houba
var _pl: Plosina
func setup() -> void:
	gh = Node3D.new(); add_child(gh); var c: String = p.barva
	match c:
		"r": gh.add_child(Mats.model("houba_pruzna")); reach = .5
		"b": gh.add_child(Fx.column(.75, 1.15)); reach = .5
		"y": gh.add_child(_obrys_mostu()); reach = .3
		"g": gh.add_child(_schody()); reach = .5
		"o": var s := Mats.model("ohniste"); gh.add_child(s); reach = .4
		"p": var s := Mats.model(p.get("vuz", "oblacek")); gh.add_child(s); reach = 1.0; s.position.y = .12
	# Náčrt ukáže barvu, kterou chce; jen Hrdina ji hádá podle tvaru věci
	var vi: bool = Game.diff < 2 or p.get("ukaz", p.has("start")); L.sketchify(gh, Hra.c(c) if vi else Color(1, .97, .88))
	if vi:
		_ic = L.icon(self, c, p.get("ikona_y", 1.7)); if not p.has("start"): L.recept(_ic, c)
	else: _ic = Node3D.new(); add_child(_ic); _ic.position.y = p.get("ikona_y", 1.7); L.bubble_icon(self, "?", 0.0); var q := get_child(get_child_count() - 1); remove_child(q); _ic.add_child(q)
	if c == "y": _ic.position += _ax() * .5
	if p.get("start", "") != "":      # Vypravěč ji přemaloval: má špatnou barvu a bublina ukazuje správnou
		live(false, p.start)
func _ax() -> Vector3: return Vector3.RIGHT * signf(p.get("delka", 4.0)) if p.get("osa", "x") == "x" else Vector3.BACK * signf(p.get("delka", 4.0))
## Dokud most není vybarvený, jsou z něj jen obrysy prken a je mezi nimi vidět do propasti: nesmí vypadat, že se po něm dá přejít.
func _obrys_mostu() -> Node3D:
	var n := Node3D.new()
	for q: MeshInstance3D in _bridge().get_children():
		var b: Vector3 = (q.mesh as BoxMesh).size; var s := .1
		for e in [[Vector3(b.x, .08, s), Vector3(0, 0, (b.z - s) * .5)], [Vector3(b.x, .08, s), Vector3(0, 0, (s - b.z) * .5)], [Vector3(s, .08, b.z), Vector3((b.x - s) * .5, 0, 0)], [Vector3(s, .08, b.z), Vector3((s - b.x) * .5, 0, 0)]]:
			var r := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = e[0]; r.mesh = x; r.position = q.position + e[1]; r.material_override = q.material_override; n.add_child(r)
		q.queue_free()
	return n
## Prkna vyčnívají 5 cm nad podlahu: začátek a konec mostu leží na břehu a ve stejné výšce by se s ním překreslovaly (blikání).
func _bridge() -> Node3D:
	var n := Node3D.new(); var l: float = absf(p.get("delka", 4.0)); var k := maxi(2, roundi(l / .8)); var a := _ax()
	for i in k:
		var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(l / k * .86, .14, 1.9) if p.get("osa", "x") == "x" else Vector3(1.9, .14, l / k * .86); q.mesh = b; q.position = a * ((i + .5) * l / k) + Vector3.DOWN * .02; q.material_override = Mats.get_mat("hladka", true); n.add_child(q)
	return n
## Schodiště z listů: vodorovná délka je násobek výšky. RAMPA = stoupání, zbytek do SCHODY je květ nahoře.
const RAMPA := 4.4 / 3.0
const SCHODY := 5.4 / 3.0
func _gh() -> float: return p.get("h", 3.0) if p.barva == "g" else minf(p.get("h", 1.8), 1.8)
## Kam schodiště míří: podle p.smer, jinak k nejbližšímu vyššímu okraji.
func _smer() -> Vector3:
	if p.has("smer"): return Vector3(p.smer[0], 0, p.smer[1])
	var h := _gh(); for d in [Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.LEFT]: var q: Vector3 = global_position + d * (h * SCHODY + .5); if absf(L.floor_at(q.x, q.z) - global_position.y - h) < .4: return d
	return Vector3.RIGHT
func _schody() -> Node3D: var n := Node3D.new(); var d := _smer(); n.add_child(Mats.model("stonek")); n.scale = Vector3.ONE * _gh() / 3.0; n.scale.z = 1.0; n.position.y = .02; n.rotation.y = atan2(-d.z, d.x); return n
## Vodorovná vzdálenost od věci. U schodiště se měří ke celé jeho délce.
func _odstup(q: Vector3) -> float:
	var d := q - global_position; d.y = 0; if bar != "g": return d.length()
	var s := _smer(); return (d - s * clampf(d.dot(s), 0.0, _gh() * SCHODY)).length()
func paintable() -> bool: return visible
## kdyz = náčrt se na zemi objeví, až když podmínka platí.
func _objev() -> void:
	var o := on(); if visible == o: return
	visible = o; if o and L.time > 1.0: Zvuk.play("kresleni"); pop(1.25); L.burst(global_position + Vector3.UP * .6, Hra.c(p.barva), 20, "hvezda")
func painted(q: Hrac) -> void:
	if q.boj and done or done and L.time - _od < .5: return
	if done and _stoji(): Zvuk.play("spatna_barva", 1.3, -6); return
	if q.color == "" and not done: nope(); L.jiskra_say("bez_barvy"); return
	if done and bar == p.barva and q.color != "": pop(1.12); Zvuk.play("spravne", 1.2, -8); return      # hotovou věc další mávnutí nepokazí, barvu z ní vezme jen suchý štětec
	var st := bar; var r := q.smichej(st, p.barva)
	if r[0] == st: nope(); Zvuk.play("spatna_barva", 1.3, -6); return
	if not q.vejde(r): nope(); L.jiskra_say("brat_plno"); return
	if q.spolu() and _kdo == q and Game.Z_CEHO.has(r[0]) and r[1] == "" and st != "": nope(); L.jiskra_say("paleta_spolu"); return      # druhou barvu přidá někdo jiný
	if done: _undo(); _od = L.time
	if r[2] != "": q.utrat(r[2])
	if r[1] != "": L.burst(global_position + Vector3.UP * .7, Hra.c(r[1]), 16); Zvuk.play("vysati", 1.3, -4); q.pridej(r[1])
	_kdo = q if st == "" else null
	if r[0] == "": return
	live(true, r[0])
	if r[1] == "" and st != "": L.hud.mix(r[0], Game.Z_CEHO[r[0]][0], Game.Z_CEHO[r[0]][1])
	if r[0] != p.barva and st == "" and p.barva != "":
		if Game.diff == 0: L.wrong(self)
		_porad()
## Vznikla jiná věc, než kterou místo potřebuje: Jiskra zopakuje radu, která k náčrtu patří.
func _porad() -> void:
	var id: String = p.get("id", ""); if id == "" or L.rychle(): return
	for q in L.things: if q is Napoveda and q.p.get("nez", "") == id and not q.p.get("tise", false): await get_tree().create_timer(1.2, false).timeout; if bar != p.barva and not L.talking: L.jiskra_say(q.p.veta)
var _kdo: Hrac             # kdo na prázdný náčrt dal první barvu
## Vrátí věc do stavu, v jakém ji hráč našel (piják).
func znovu() -> void:
	if bar == p.get("start", "") or done and _stoji(): return
	if done: _undo()
	_kdo = null; if p.get("start", "") != "": live(false, p.start)
var _od := -9.0
## Stojí na ní někdo? Pak se pod ním věc nesmí ztratit.
func _stoji() -> bool:
	var l: float = absf(p.get("delka", 4.0)) if bar == "y" else 1.6
	return L.hraci.any(func(h): var d: Vector3 = h.global_position - global_position; return not h.dead and (d.y > (.1 if bar == "g" else .5) and _odstup(h.global_position) < (1.1 if bar == "g" else 1.6) or bar == "p" and _pl.jede(h) or bar == "y" and absf(d.y) < .5 and not L.is_floor(h.global_position.x, h.global_position.z) and Vector2(d.x, d.z).length() < l + 1.0))
func live(fx: bool, c := "") -> void:
	if c == "": c = p.barva
	bar = c; done = true; _od = L.time; _ic.visible = c != p.barva and p.barva != ""; if p.has("start"): reach = {"p": 1.0, "g": .6}.get(c, .5)
	gh.visible = false
	if fx: Zvuk.play("rozliti", 1.2, -4); L.burst(global_position + Vector3.UP * .6, Hra.c(c), 22); L.malba.splash(global_position, p.get("malba", 9.0)); Game.rumble(.2, .4, .2)
	match c:
		"r":
			_hb = Houba.new(); _hb.L = L; _hb.p = {"v": p.get("v", 12.2)}; add_child(_hb); _hb.setup(); _hb.pop(1.4)
			if fx: Zvuk.play("skok_houba", 1.2)
		"b":
			_w = Fx.column(.8, 1.0); add_child(_w); _b = AnimatableBody3D.new(); _b.sync_to_physics = false; _b.collision_layer = 0; var cs := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = .95; s.height = .3; cs.shape = s; cs.position.y = -.15; _b.add_child(cs); add_child(_b); t = 0
		"y":
			m = _bridge(); add_child(m); var i := 0
			for q in m.get_children(): q.material_override = Fx.glow_mat(Color(1, .84, .3), 1.0, false); q.scale = Vector3.ONE * .01; var tw := create_tween(); tw.tween_interval(i * .07); tw.tween_property(q, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); i += 1
			var l: float = absf(p.get("delka", 4.0)); _b = solid(Vector3(l, .3, 1.9) if p.get("osa", "x") == "x" else Vector3(1.9, .3, l), _ax() * l * .5 - Vector3.UP * .15, 1)
			if fx: Zvuk.play("most", 1.3)
		"g":
			var uz := _schody(); add_child(uz); m = uz; var g := uz.get_child(0); if fx: Zvuk.play("stonek_roste")
			for i in 10:      # listy vyrostou jeden po druhém, nahoře se rozevře květ
				var q := g.find_child("list_%d" % (i + 1) if i < 9 else "kvet", true, false) as Node3D; if q == null: continue
				var o := q.scale; q.scale = o * .01; var tw := create_tween(); tw.tween_interval(.08 + i * .07); tw.tween_property(q, "scale", o, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var h := _gh(); var x := h * RAMPA; var k := h * SCHODY; var b := 0.86      # klín pod listy: po schodech se jde pouhou chůzí
			var cv := ConvexPolygonShape3D.new(); cv.points = PackedVector3Array([Vector3(0, 0, -b), Vector3(0, 0, b), Vector3(x, 0, -b), Vector3(x, 0, b), Vector3(x, h, -b), Vector3(x, h, b)])
			_b = AnimatableBody3D.new(); _b.sync_to_physics = false; _b.collision_layer = 1; _b.collision_mask = 0; var cs := CollisionShape3D.new(); cs.shape = cv; _b.add_child(cs)
			var c2 := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(k - x, .2, 1.72); c2.shape = bx; c2.position = Vector3((k + x) * .5, h - .1, 0); _b.add_child(c2); _b.rotation.y = uz.rotation.y; add_child(_b)
		"o":
			m = model("ohniste"); var f := part("plamen"); if f: f.scale = Vector3.ONE * .01; create_tween().tween_property(f, "scale", Vector3.ONE, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var li := OmniLight3D.new(); li.light_color = Color(1, .6, .25); li.light_energy = 2.5; li.omni_range = 6; li.position.y = 1.0; add_child(li)
			if fx: Zvuk.play("ohen", 1.0, -4)
		"p":
			_pl = Plosina.new(); _pl.L = L; _pl.p = p.duplicate(); _pl.p.erase("kdyz"); if not _pl.p.has("body"): _pl.p.body = [[global_position.x, global_position.y + (.9 if c != p.barva else 2.6), global_position.z]]
			_pl.p.model = p.get("vuz", "oblacek"); _pl.p.cekani = p.get("cekani", 1.4); add_child(_pl); _pl.top_level = true; _pl.global_position = global_position + Vector3.UP * .12; _pl.setup(); Mats.tint(_pl.m, Color.WHITE.lerp(Hra.c("p"), .55))
			if fx: Zvuk.play("oblacek"); if c == p.barva and p.has("body"): L.jiskra_pak("oblacek_2")
	flag(c == p.barva or p.barva == ""); if p.has("cas") and Game.diff == 2: _tl = p.cas
func tick(dt: float) -> void:
	if p.has("kdyz") and not done: _objev()
	if done:
		if bar == "b":
			var h: float = p.get("h", 3.0); var per: float = 5.5; var k := fmod(t, per) / per; var y := h * (smoothstep(0.0, .28, k) - smoothstep(.72, .96, k)); var o := _b.position.y; _b.position.y = y; Fx.set_column(_w, .85, y); if near(9.0, 9.0): Zvuk.loop("gejzir", .5)
			for q in L.hraci:
				var d := q.global_position - _b.global_position
				if Vector2(d.x, d.z).length() < 1.1 and d.y > -h - .3 and d.y < .3 and q.velocity.y <= .1 and not q.dead: q.global_position -= Vector3(d.x, 0, d.z) * minf(1.0, dt * (3.0 if absf(q.velocity.x) + absf(q.velocity.z) < .5 else 0.0)); q.global_position.y = move_toward(q.global_position.y, _b.global_position.y + .01, dt * 7.0); q.velocity.y = 0; q._op = .06
		elif bar == "o":
			var f := part("plamen"); if f: f.scale = Vector3.ONE * (1.0 + .08 * sin(t * 11.0)) + Vector3.UP * .1 * sin(t * 7.0)
			if near(7.0, 5.0): Zvuk.loop("ohen", .4)
		if _tl > 0: _tl -= dt; if _tl <= 0 and not near(1.6, 5.0) and not (bar == "y" and near(absf(p.get("delka", 4.0)) + 1.0)): _undo()
	elif gh: gh.scale = Vector3.ONE * (1.0 + sin(t * 3.0) * .015)
func _undo() -> void:
	done = false; bar = ""; gh.visible = true; _ic.visible = true; flag(false)
	for q in [m, _b, _w, _hb, _pl]: if q and is_instance_valid(q): q.queue_free()
	m = null; _b = null; _w = null; _hb = null; _pl = null; for q in get_children(): if q is OmniLight3D or q is AnimatableBody3D: q.queue_free()
