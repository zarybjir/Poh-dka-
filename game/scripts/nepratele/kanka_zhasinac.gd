class_name KankaZhasinac
extends Boss
## Závěr 3-2: Zhasínač s čepičkou na svíčky zhasne všechny krystaly. Jakmile dítě některý rozsvítí, skočí na něj a sedí, a právě tehdy se dá zasáhnout. Zasažený krystal už svítí napořád.
var kr: Array[SvitiKrystal] = []
var sedi: SvitiKrystal
var _tma: Tma
var _a := Vector3.ZERO
var _b := Vector3.ZERO
func init() -> void:
	radius = .95; height = 1.9; ublizi = false; rig.scale = Vector3.ONE * .78; visible = false; var h := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .06; c.bottom_radius = .82; c.height = 1.35; c.radial_segments = 24; h.mesh = c; h.material_override = Mats.get_mat("lesk.kov", true); Mats.tint(h, Color("e8b84a")); rig.add_child(h); h.position = Vector3(0, 2.65, 0); h.rotation.z = .12
	for q in L.things: if q is SvitiKrystal: q.b = self; kr.append(q)
func nazev() -> String: return "Zhasínač"
func started() -> void: go("ceka")
func act(_dt: float) -> void:
	match st:
		"ceka":
			turn(to_pl()); var v := kr.filter(func(q): return q.na and not q.hotov)
			if v and t > Hra.diff(.9, .6, .4): sedi = null; _skok(v[0].global_position + Vector3.UP * 1.0); set_meta("cil", v[0]); go("skok")
			elif t > 2.2: _skok(clampa(c + Vector3(randf_range(-2.4, 2.4), 0, randf_range(-2.4, 2.4)))); remove_meta("cil"); go("skok")
		"skok":
			var k := minf(t / Hra.diff(.95, .8, .65), 1.0); turn(_b - _a, .2); global_position = _a.lerp(_b, k) + Vector3.UP * sin(k * PI) * 2.4
			if k >= 1.0:
				rig.squash(-.4); Zvuk.play("boss_dopad", 1.3, -6); L.cam.shake = .25; L.dust(global_position, 8)
				if has_meta("cil"): sedi = get_meta("cil"); weak = Hra.diff(5.0, 3.4, 2.4); rig.pose = "spi"; go("sedi")
				else:
					if Game.diff == 2: Vlna.new().go(L, global_position, 4.0, 4.5)
					go("ceka")
		"sedi": pass
func _skok(q: Vector3) -> void: _a = global_position; _b = q; rig.squash(.3); Zvuk.play("skok_houba", .8)
func weak_end() -> void:
	rig.pose = "stoj"; if sedi: sedi.zhasni()
	sedi = null; _dolu()
func _dolu() -> void: remove_meta("cil"); _skok(clampa(c + (c - global_position) * Vector3(.3, 0, .3))); _b.y = c.y; go("skok")
func hurt_react() -> void:
	rig.pose = "stoj"; if sedi: sedi.hotov = true; _tma.svetlo(.3 * (hpm - hp))
	sedi = null; _dolu(); if Game.diff > 0 and L.enemies.filter(func(e): return is_instance_valid(e) and not e.dead).size() < 3: spawn("letavka" if hp == 1 else "kanka", c + Vector3(0, 0, 3.0))
func outro() -> void:
	sedi = null; for q in kr: q.hotov = true; if not q.na: q.rozsvit()
	global_position.y = c.y; rig.squash(.5); var w := create_tween(); w.tween_interval(.4); w.tween_property(rig, "scale", Vector3.ONE * .05, .9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); await w.finished; rig.visible = false
	for i in 9: var q := Motyl.new(); L.add_child(q); q.global_position = global_position + Vector3(randf_range(-1, 1), randf_range(.3, 1.4), randf_range(-1, 1)); q.go(Color.from_hsv(i / 9.0, .6, 1))
	_tma.vypni(); L.scena(p.strom.m.global_position + Vector3(-1.5, 3.4, 2.5)); L.zoom = 34.0; await L.cekej(.6); p.strom.sila = 1.0; Zvuk.play("rozliti", .8); L.malba.splash(c, 34.0, 14.0); L.fountain(c + Vector3.UP); await L.cekej(1.6); await L.rekni("s32_2"); L.konec_sceny()
func prichod() -> void:
	L.scena(c + Vector3.UP * .8); L.zoom = 28.0; L.malba.splash(c, 15.0, 24.0); for q in kr: q.na = true; Mats.tint(q.m, Color(q.p.barva)); L.malba.splash(q.global_position, 5.0)
	await L.cekej(.9); visible = true; var w := create_tween(); w.tween_method(func(k: float): global_position = c + Vector3.UP * 15.0 * (1.0 - k * k), 0.0, 1.0, L.dl(.7)); await w.finished; rig.squash(-.45); Zvuk.play("boss_dopad", 1.1); L.cam.shake = .5; _tma = Tma.zapni(L)
	for q in kr: q.zhasni(); await L.cekej(.22)
	await L.rekni("s32_1"); L.konec_sceny(); L.rada("s32_1", "boss"); begin()
func resit(b: Bot) -> void:
	var n := 0
	while b.fail == "" and not dead and n < 600:
		n += 1; if await b._fight(): continue
		if weak > .3 and sedi: await b.brush(global_position.x, global_position.z); await b.wait(.2); continue
		var v := kr.filter(func(q): return not q.na); if v and not kr.any(func(q): return q.na and not q.hotov) and st == "ceka": await b.brush(v[0].global_position.x, v[0].global_position.z)
		await b.wait(.15)
	if n >= 600: b.bad("zhasínač")
