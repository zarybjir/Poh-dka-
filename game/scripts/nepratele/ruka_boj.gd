class_name RukaBoj
extends Node3D
## Ruka loutkáře ve finále: vznáší se nad hráčem, bouchne do země a zůstane zaseknutá. Mávnutí na nitky ji osvobodí od slova KONEC.
var L: Level
var k: Konec
var ru: Ruka
var nit: Nitky
var hp := 3
var st := "nad"
var t := 0.0
var dead := false
var gone := false
var radius := 1.0
var height := 2.2
var stompable := false
var _g := Vector3.ZERO
var _mk: MeshInstance3D
var _d := 0.0
func setup(s: float) -> void:
	ru = Ruka.new(s); add_child(ru); Mats.pruhledna(ru); ru.scale = Vector3.ONE * 1.15; ru.rotation = Vector3(-.2, -.785, 0); nit = Nitky.new(); nit.top_level = true; nit.vys = 14.0; add_child(nit); for i in hp: var u: Node = ru.m.find_child("nit_%d" % (i + 1), true, false); nit.pridej(u if u else ru, Vector3((i - 1) * .4, .5, 0) if u == null else Vector3.ZERO, i)
	_mk = Strela.mark(L, Vector3.ZERO, 1.5, Color(.35, .15, .5)); add_child(_mk); _d = 1.6 if s < 0 else 0.0; t = -_d
func brushed(h: Hrac) -> void:
	if dead: return
	if st != "zasek": Zvuk.play("stit", .8); h.velocity = -h.dir * 4.0; return
	hp -= 1; nit.strihni(1); Zvuk.play("boss_au", 1.2); L.cam.shake = .5; L.burst(global_position + Vector3.UP * 1.2, Color(1, 1, 1), 18, "hvezda"); k.zasah()
	if hp <= 0: _uvolni()
	else: st = "nahoru"; t = 0.0
func stomped(_h: Hrac) -> void: pass
func _uvolni() -> void:
	dead = true; if k.ruce.all(func(r): return r.dead): for h in L.hraci: h.inv = 5.5      # vyhráno: písmena, která ještě letí, už nezraní
	_mk.visible = false; ru.sevreni = 0.0; Zvuk.play("vyreseno"); var tw := create_tween(); tw.tween_property(ru, "rotation:z", .5, .25); tw.tween_property(ru, "rotation:z", -.5, .3); tw.tween_property(ru, "rotation:z", .3, .25); tw.tween_property(self, "global_position:y", global_position.y + 16.0, 1.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); tw.tween_callback(func(): visible = false; gone = true; k.ruka_pryc())
func _physics_process(dt: float) -> void:
	if dead or L.talking or not k.bezi: return
	t += dt; var y0 := k.c.y
	match st:
		"nad":
			var cil := L.hrac(global_position).global_position; var v := cil - k.c; v.y = 0; cil = k.c + v.limit_length(k.ar - 1.2); if t > 0.0 and t < Hra.diff(1.9, 1.4, 1.0): _g = _g.lerp(cil, 1.0 - exp(-dt * Hra.diff(2.2, 3.4, 5.0)))
			global_position = global_position.lerp(Vector3(_g.x, y0 + 5.0 + sin(t * 4.0) * .15, _g.z), 1.0 - exp(-dt * 6.0)); ru.sevreni = .2; _mk.visible = true; _mk.global_position = Vector3(_g.x, y0 + .05, _g.z); (_mk.material_override as ShaderMaterial).set_shader_parameter("k", clampf(t / Hra.diff(2.9, 2.1, 1.5), 0, 1))
			if t > Hra.diff(2.9, 2.1, 1.5): st = "dolu"; t = 0.0; ru.sevreni = 1.0
		"dolu":
			global_position.y = lerpf(y0 + 5.0, y0 + .9, minf(1.0, t / .22))
			if t >= .22:
				st = "zasek"; t = 0.0; _mk.visible = false; L.cam.shake = .8; Zvuk.play("boss_dopad"); L.dust(global_position, 14); Vlna.new().go(L, Vector3(_g.x, y0, _g.z), Hra.diff(3.2, 5.5, 8.0), Hra.diff(3.0, 4.4, 5.6))
				for h in L.hraci: var d := h.global_position - global_position; d.y = 0; if d.length() < 1.35: h.hurt(global_position)
		"zasek": ru.rotation.z = sin(t * 26.0) * .03; if t > Hra.diff(6.5, 4.0, 2.8): st = "nahoru"; t = 0.0
		"nahoru": global_position.y = lerpf(global_position.y, y0 + 5.0, .08); if t > Hra.diff(1.6, 1.0, .5): st = "nad"; t = 0.0
