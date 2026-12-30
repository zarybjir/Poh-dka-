class_name KankaZlodejka
extends Boss
## Závěr 1-1: kaňka sebrala hostům tři dárky a skáče s nimi před dětmi dokola. Neubližuje dotykem, jen dopadem. Po pár skocích se zadýchá a každý zásah jeden dárek vrátí.
var _n := 0
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _da: Array[Node3D] = []
func init() -> void: radius = .95; height = 1.9; ublizi = false; rig.scale = Vector3.ONE * .8; visible = false
func nazev() -> String: return "Kaňka zlodějka"
## Další dárek přistane kaňce na hlavě.
func naloz(d: Node3D) -> void:
	var i := _da.size(); _da.append(d); if d.get_parent(): d.reparent(rig)
	else: rig.add_child(d)
	var g := Vector3([-.42, .42, 0.0][i], [2.25, 2.3, 2.85][i], 0) ; d.scale = Vector3.ONE * .62; d.rotation = Vector3(0, i * .9, 0); var a := d.position; var tw := d.create_tween(); tw.tween_method(func(k: float): d.position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.2, 0.0, 1.0, L.dl(.5))
## Utíká na druhou stranu arény, než kde je dítě.
func _kam() -> Vector3:
	var v := (pl().global_position - c) * Vector3(1, 0, 1); var o := v.normalized() if v.length() > .4 else Vector3.LEFT; return c + (-o).rotated(Vector3.UP, randf_range(-.95, .95)) * (ar - 2.2)
func act(_dt: float) -> void:
	match st:
		"cekej": turn(to_pl()); if t > Hra.diff(.55, .4, .28): _a = global_position; _b = _kam(); _b.y = c.y; go("skok"); rig.squash(.3); Zvuk.play("skok_houba", .8)
		"skok":
			var d: float = Hra.diff(1.0, .85, .7); var k := minf(t / d, 1.0); turn(_b - _a, .2); global_position = _a.lerp(_b, k) + Vector3.UP * sin(k * PI) * 2.6
			if k >= 1.0: _dopad()
		"unava": pass
func _dopad() -> void:
	_n += 1; rig.squash(-.4); L.cam.shake = .3; Zvuk.play("boss_dopad", 1.3, -6); L.dust(global_position, 10); if Game.diff > 0: Vlna.new().go(L, global_position, Hra.diff(2.0, 3.0, 4.5), Hra.diff(3.0, 4.0, 5.2))
	if _n >= Hra.diff(2, 3, 3): _n = 0; weak = Hra.diff(6.0, 4.4, 3.2); rig.pose = "spi"; go("unava")
	else: go("cekej")
func weak_end() -> void: rig.pose = "stoj"; go("cekej")
func hurt_react() -> void:
	rig.pose = "stoj"; _vrat(); if Game.diff > 0 and L.enemies.filter(func(e): return is_instance_valid(e) and not e.dead).size() < 3: spawn("kanka", global_position + Vector3(1.8, 0, 0))
	go("cekej")
## Dárek odletí k hostům, kteří čekají u kraje.
func _vrat() -> void:
	if _da.is_empty(): return
	var d: Node3D = _da.pop_back(); d.reparent(L); var h: Host = null
	for q in L.things: if is_instance_valid(q) and q is Host and q.p.get("dela", "") == "skace" and q._dar == null and not q.pryc and (h == null or float(q.p.get("mer", 1.0)) > float(h.p.get("mer", 1.0))): h = q
	var a := d.global_position; var g := h.global_position + Vector3.UP * 1.3 if h else a + Vector3.UP * 3.0; var tw := d.create_tween(); tw.tween_method(func(k: float): d.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 2.4; d.rotation.y = k * TAU, 0.0, 1.0, .8)
	tw.tween_callback(func(): Zvuk.play("spravne"); L.burst(g, Color(1, .85, .4), 16, "hvezda"); if is_instance_valid(h) and h._dar == null: h.vezmi(d) else: d.queue_free())
func outro() -> void:
	_vrat(); rig.squash(.5); var tw := create_tween(); tw.tween_interval(.7); tw.tween_property(rig, "scale", Vector3.ONE * .05, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); await tw.finished; rig.visible = false
	for i in 7: var m := Motyl.new(); L.add_child(m); m.global_position = global_position + Vector3(randf_range(-1, 1), randf_range(.3, 1.4), randf_range(-1, 1)); m.go(Color.from_hsv(i / 7.0, .6, 1))
	await get_tree().create_timer(.6, false).timeout
## Příchod: spadne z nebe se dvěma dárky a třetí vezme hostovi z rukou.
func prichod() -> void:
	L.scena(c + Vector3(-1.5, .8, 0)); L.zoom = 30.0; for q in L.things: if is_instance_valid(q) and q is Host: q.dobehni()
	await L.cekej(1.1); var s := c + Vector3(1.0, 0, 0); visible = true; for i in 2: naloz(Mats.model("darecek", true))
	var tw := create_tween(); tw.tween_method(func(k: float): global_position = s + Vector3.UP * 15.0 * (1.0 - k * k), 0.0, 1.0, L.dl(.7)); await tw.finished; rig.squash(-.45); Zvuk.play("boss_dopad", 1.2); L.cam.shake = .5; L.dust(s, 14); await L.cekej(.5)
	var h: Host = null; for q in L.things: if is_instance_valid(q) and q is Host and q._dar and q.p.get("dela", "") == "skace": h = q
	if h: var d := h._dar; h._dar = null; h.rig.pose = "jasa"; Zvuk.play("nitka", .7); naloz(d)
	else: naloz(Mats.model("darecek", true))
	await L.cekej(.7); L.herci["pernicek"] = h.rig if h else null; await L.rekni("z11_1"); await L.rekni("z11_2"); L.herci.erase("pernicek"); L.konec_sceny(); begin()
