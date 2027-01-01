class_name Stoupa
extends Vec
## Stoupající láva: kdo se jí dotkne, letí v bublině zpátky a láva klesne. start [x,z,r], cil [x,z,r], zpet [x,z], y0, y1, plocha [x0,z0,x1,z1].
var y := 0.0
var bezi := false
var hotovo := false
var _pl: MeshInstance3D
func setup() -> void:
	enabled = false; y = float(p.y0); var r: Array = p.plocha; _pl = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(r[2] - r[0], r[3] - r[1]); q.subdivide_width = 40; q.subdivide_depth = 30; _pl.mesh = q; var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/voda.gdshader"); var cs: Array = L.styl.voda; mt.set_shader_parameter("melka", cs[0]); mt.set_shader_parameter("hluboka", cs[1]); mt.set_shader_parameter("zhne", 1.0); mt.set_shader_parameter("pena", Color(1, .9, .4))
	_pl.material_override = mt; _pl.top_level = true; _pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_pl); _pl.global_position = Vector3((r[0] + r[2]) * .5, y, (r[1] + r[3]) * .5)
func _u(k: String) -> bool: var o: Array = p[k]; return L.hraci.any(func(h): return not h.dead and Vector2(h.global_position.x - o[0], h.global_position.z - o[1]).length() < o[2] and h.is_on_floor())
func tick(dt: float) -> void:
	_pl.global_position.y = y + sin(t * 1.3) * .06
	if hotovo: y = move_toward(y, float(p.y0) - 1.0, dt * 3.0); return
	if not bezi:
		y = move_toward(y, float(p.y0), dt * 4.0)
		if on() and _u("start"): bezi = true; Zvuk.play("balvan", .7); L.cam.shake = .8; Zvuk.music("honicka"); L.jiskra_say("lava_1")
		return
	if L.talking: return
	var niz := 1e9; for h in L.hraci: if not h.dead: niz = minf(niz, h.global_position.y)
	if niz > 1e8: bezi = false; Zvuk.music(Game.WORLDS[L.world]); return
	var od := niz - y; var k: float = 1.7 if od > 4.0 else (Hra.diff(.25, .7, 1.0) if od < 1.3 else 1.0); y = minf(float(p.y1), y + float(p.get("rychlost", .7)) * Hra.diff(.55, .85, 1.1) * k * dt); L.cam.shake = maxf(L.cam.shake, .07); Zvuk.loop("lavina", .5)
	for h in L.pesi():
		if h.dead or h.global_position.y > y - .02: continue
		Zvuk.play("au"); L.burst(h.global_position + Vector3.UP * .4, Color(1, .6, .2), 20); if h.um > 0: h.hearts -= 1; h.hits += 1; L.hud.refresh()
		if h.hearts <= 0: h.konec()
		elif L.parak(h): h.za(L.parak(h), false)
		else: h.bubble(L.floor_pos(Vector3(p.zpet[0], 0, p.zpet[1])), false); y = float(p.y0); bezi = false; Zvuk.music(Game.WORLDS[L.world])
	if _u("cil"): hotovo = true; flag(); Zvuk.music(Game.WORLDS[L.world]); Zvuk.play("vyreseno"); L.cam.shake = .5
func respawn() -> void: if bezi: bezi = false; y = float(p.y0); Zvuk.music(Game.WORLDS[L.world])
