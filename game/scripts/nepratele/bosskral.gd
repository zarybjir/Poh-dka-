class_name BossKral
extends Boss
## Svět 4: ledový král se rozjede po ledu, narazí do sloupu a omráčí se. Zranit ho jde oranžovou (ohnivou) barvou.
## 2. dějství: od zdi se jednou odrazí. 3. dějství: celý zamrzne a zima (modrá) se z něj musí vzít.
var _d := Vector3.ZERO
var _n := 0
var _mk: MeshInstance3D
func model() -> String: return "rampouch"
func nazev() -> String: return "Král Rampouch"
func veta() -> String: return "br"
var _od := 0
var _led: MeshInstance3D
var _ic: Node3D
func nova_faze(f: int) -> void:
	if f < 2: return
	barvou = false; _led = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.55; s.height = 3.4; _led.mesh = s; var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/bublina.gdshader"); _led.material_override = sm; _led.set_instance_shader_parameter("odstin", Hra.c("b")); _led.set_instance_shader_parameter("plna", 1.0); _led.position.y = 1.4; add_child(_led)
	_ic = Ikona.new(); add_child(_ic); _ic.position.y = 3.7; _ic.setup(Game.SHAPE.b, 1.0)
func init() -> void: rig.set_meta("dil", true); rig.m.find_child("dar_srdce", true, false).visible = false; radius = 1.0; height = 2.5; barvou = true
func act(dt: float) -> void:
	match st:
		"cekej":
			turn(to_pl(), .06); if t > Hra.diff(1.5, 1.1, .8): go("rampouchy" if _n % 3 == 1 else "miri"); _n += 1
		"rampouchy":
			if t > .5 and t - dt <= .5:
				rig.play("pouzij", .6)
				for i in Hra.diff(2, 4, 6): shot(pl().global_position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)) * (1.0 if i > 0 else 0.0), Hra.diff(1.7, 1.4, 1.1))
			if t > 1.8: go("cekej")
		"miri": turn(to_pl(), .12); rig.rotation.z = sin(t * 40.0) * .04; if t > Hra.diff(1.2, .85, .6): _d = face; go("jede"); Zvuk.play("led_klouzani")
		"jede":
			global_position += _d * Hra.diff(6.0, 8.0, 10.0) * dt; rig.rotation.y += dt * 9.0; Zvuk.loop("led_klouzani", .8); var v := global_position - c; v.y = 0
			if v.length() > ar - 1.1 and v.dot(_d) > 0: global_position = c + v.normalized() * (ar - 1.1); L.cam.shake = .9; Zvuk.play("boss_dopad"); L.dust(global_position, 14); _naraz()
		"odraz": turn(to_pl(), .2); rig.rotation.z = sin(t * 40.0) * .05; if t > Hra.diff(.9, .6, .4): _d = face; go("jede"); Zvuk.play("led_klouzani")
		"unava": pass
func _naraz() -> void:
	if faze() > 0 and _od < 1: _od += 1; go("odraz"); return
	_od = 0; weak = Hra.diff(9.0, 6.0, 4.2); rig.pose = "spi"; go("unava")
func accept(h: Hrac) -> bool:
	if faze() == 2:
		if h.color == "b" or h.color == "" and h.saje in ["", "b"] or Game.diff == 0 and h.color == "o":
			if h.color == "o": h.utrat("o")
			elif h.prijme("b"): h.pridej("b")
			Zvuk.play("vysati", .8); L.burst(global_position + Vector3.UP * 1.4, Hra.c("b"), 40); _led.visible = false; _ic.visible = false; Mats.flash(rig, Color(1, .75, .5, .5)); return true
		Zvuk.play("spatna_barva"); L.jiskra_say("br_2"); return false
	if h.color == "o": return true
	Zvuk.play("spatna_barva"); L.jiskra_say("boss4_barva"); return false
func weak_end() -> void: rig.pose = "stoj"; rig.rotation.z = 0; go("cekej")
func hurt_react() -> void:
	weak_end()
	if Game.diff > 0: spawn("kanka", c)
	_od = 0; t = -.8
## Spadl na něj lustr.
func lustr() -> void:
	if dead or _inv > 0.0: return
	if faze() == 2: _od = 1; _naraz(); return      # zimu z něj lustr nedostane, jen ho omráčí
	weak = 0.0; hit()
func outro() -> void:
	rig.pose = "smutny"; if Game.test and not Game.args.has("sceny"): return
	L.scena(global_position + Vector3.UP); L.zoom = 24.0; L.herci["kral_led"] = rig; await L.rekni("ramp_1"); await _srdce(); await L.rekni("ramp_5")
	if p.get("tani", false): L.konec_sceny(); return      # další scéna je až po tání
	await L.rekni("ramp_2"); await L.rekni("ramp_3"); rig.pose = "spi"; Zvuk.play("dopad"); L.cam.shake = .4; await L.cekej(.5); await L.rekni("ramp_4"); L.konec_sceny()
## Vypravěč mu vygumoval srdce. Děti ho dokreslí podle vzpomínky princezny.
func _srdce() -> void:
	await L.hud.dokresli("u43", true); L.zoom = 15.0; await L.cekej(.3); var s: Node3D = rig.m.find_child("dar_srdce", true, false); L.kresli(s, 1.0); L.burst(global_position + Vector3.UP * 1.3, Color(1, .45, .4), 26, "hvezda"); await L.cekej(1.2); L.zoom = 24.0; rig.pose = "jasa"; await L.cekej(.6); rig.pose = "smutny"
