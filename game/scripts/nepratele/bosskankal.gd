class_name BossKankal
extends Boss
## Svět 5: Kaňkal má bublinu v určité barvě. Stejnou barvu je třeba namíchat a šlehnout ho, když po kouzle odpočívá.
## Visí na nitkách a bojovat nechce, tahá ho Vypravěč. Každý zásah přestřihne nitku. Poslední dějství: drží ho už jen jedna, sedne si a inkoust shora hází Vypravěč sám.
var want := "r"
var _ic: Node3D
var _sh: MeshInstance3D
var _n := 0
func privaz() -> void: if nit == null: nit = Nitky.na(self, rig, hpm, 15.0, 1.2); rig.set_meta("nitky", true)
var _seq := []
func model() -> String: return "kankal"
func nazev() -> String: return "Kaňkal"
func init() -> void:
	radius = .7; height = 1.7; barvou = true; hpm = Hra.diff(4, 5, 6); hp = hpm; _seq = {0: ["r", "b", "y", "g", "o", "p"], 1: ["b", "g", "r", "o", "p", "y"], 2: ["g", "o", "p", "b", "o", "g"]}[Game.diff]; _sh = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.25; s.height = 2.5; _sh.mesh = s; var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/bublina.gdshader"); _sh.material_override = sm; _sh.position.y = 1.0; add_child(_sh); _sh.visible = false
func started() -> void: privaz(); _next(); go("cekej")
func _next() -> void:
	want = _seq[(hpm - hp) % _seq.size()]
	if _ic: _ic.queue_free()
	_ic = Ikona.new(); add_child(_ic); _ic.position.y = 2.75; _ic.setup(Game.SHAPE[want], 1.0); _sh.visible = true; _sh.set_instance_shader_parameter("odstin", Hra.c(want)); _sh.set_instance_shader_parameter("plna", 1.0)
func act(dt: float) -> void:
	match st:
		"cekej" when faze() == 2: turn(to_pl()); if t > .6: rig.pose = "sedi"; weak = 999.0; go("nebojuje"); if not _rek: _rek = true; L.rada("bn_1", "boss"); L.jiskra_say("bn_1")
		"nebojuje":
			if fmod(t, Hra.diff(1.3, .95, .7)) < dt and t > 1.0: var s := Strela.new(); s.L = L; L.add_child(s); var q := pl().global_position + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)); q = clampa(q, .2); q.y = c.y; s.arc(q + Vector3.UP * 11.0, q, Hra.diff(1.7, 1.4, 1.15))
			if t > 4.5 and not _rek2: _rek2 = true; L.hud.pas("bn_2", Zvuk.say("bn_2"))
		"cekej": turn(to_pl()); if t > Hra.diff(1.2, .8, .5): _n += 1; go(["strel", "kanky", "strel", "kruh"][_n % 4])
		"strel":
			turn(to_pl()); if fmod(t, Hra.diff(.9, .6, .42)) < dt: rig.play("hod", .3); shot(pl().global_position + (Vector3.ZERO if randf() < .5 else pl().dir * 1.5), Hra.diff(1.6, 1.25, 1.0)); Zvuk.play("plivnuti", 1.1)
			if t > 2.8: _rest()
		"kanky":
			if t > .4 and t - dt <= .4:
				rig.play("mavnuti", .5)
				if L.enemies.size() < Hra.diff(3, 4, 6): spawn("kanka", global_position + face * 2.0); if Game.diff > 0: spawn("letavka", global_position - face * 2.0)
			if t > 1.2: _rest()
		"kruh":
			if t > .5 and t - dt <= .5: rig.squash(-.4); Vlna.new().go(L, global_position, Hra.diff(5.0, 8.0, 10.0), Hra.diff(3.4, 4.8, 6.0)); Zvuk.play("boss_dopad", 1.3)
			if t > 1.4: _rest()
		"zmiz":
			var k := clampf(t / .5, 0, 1); rig.scale = Vector3.ONE * maxf(.02, absf(1.0 - k * 2.0)); if k >= .5 and _n >= 0 and not _moved: _moved = true; L.burst(global_position + Vector3.UP, Color("4a3b86"), 16); global_position = _spot(); L.burst(global_position + Vector3.UP, Color("4a3b86"), 16)
			if k >= 1.0: rig.scale = Vector3.ONE; _moved = false; go("cekej")
		"unava": pass
var _rek := false
var _rek2 := false
var _moved := false
func _spot() -> Vector3:
	for i in 12:
		var a := randf() * TAU; var q := c + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, ar - 1.6)
		if q.distance_to(pl().global_position) > 3.5: return q
	return c
func _rest() -> void: weak = Hra.diff(9.0, 6.5, 4.6); rig.pose = "sedi"; go("unava")
func weak_end() -> void: rig.pose = "stoj"; go("zmiz")
func accept(h: Hrac) -> bool:
	if h.color == want: return true
	Zvuk.play("spatna_barva"); L.hint_color(want); return false
func faze() -> int: return 2 if hp <= 1 else mini(1, super())      # poslední dějství = poslední nitka
func hurt_react() -> void: rig.pose = "stoj"; rig.play("au", .6); _next(); go("zmiz"); t = -.7
func outro() -> void:
	if nit: nit.strihni(9); rig.set_meta("nitky", false)
	rig.scale = Vector3.ONE; _sh.visible = false
	if _ic: _ic.queue_free()
	rig.pose = "smutny"; await get_tree().create_timer(1.0, false).timeout
func colorize() -> void: rig.queue_free(); rig = Rig.new("kankal_barevny"); add_child(rig); rig.pose = "jasa"; rig.rotation.y = -.785; L.fountain(global_position + Vector3.UP); L.fountain(global_position + Vector3.UP * 2)
