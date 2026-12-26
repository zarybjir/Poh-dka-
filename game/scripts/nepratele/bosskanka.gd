class_name BossKanka
extends Boss
## Svět 1: skáče za hrdinou, po třech skocích se unaví.
## 2. dějství: rozdělí se na tři a jen ta pravá visí na nitkách. 3. dějství: vyskočí do nebe a padá na stín, který hrdinu honí.
var _n := 0
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _mk: MeshInstance3D
func init() -> void: radius = 1.2; height = 2.3; _mk = Strela.mark(L, c, 1.5, Color(.35, .15, .5)); add_child(_mk); _mk.visible = false
func nazev() -> String: return "Velká kaňka"
func veta() -> String: return "bk"
var _kl := []
func nova_faze(f: int) -> void:
	_n = 0
	if f == 1: _klamy()
	else:
		for q in _kl: if is_instance_valid(q): q.die()
func _klamy() -> void:
	_kl = _kl.filter(func(q): return is_instance_valid(q) and not q.dead)
	for i in [1, 2]: if faze() == 1 and not _kl.any(func(q): return q.kolikata == i): var q := KankaKlam.new(); q.boss = self; q.kolikata = i; L.add_child(q); L.enemies.append(q); _kl.append(q)
func _dopadla() -> void:
	_n += 1; _mk.visible = false; rig.squash(-.45); L.cam.shake = .6; Zvuk.play("boss_dopad"); L.dust(global_position, 14); Vlna.new().go(L, c * Vector3(0, 1, 0) + global_position * Vector3(1, 0, 1), Hra.diff(4.0, 6.0, 8.0), Hra.diff(3.4, 4.6, 5.8))
	for q in _kl: if is_instance_valid(q) and not q.dead: q.rig.squash(-.45); L.dust(q.global_position, 8)
	if _n >= 3: _n = 0; weak = Hra.diff(5.0, 3.6, 2.6); rig.pose = "spi"; go("unava")
	else: go("cekej")
func act(dt: float) -> void:
	match st:
		"cekej" when faze() == 2: turn(to_pl()); if t > Hra.diff(.7, .5, .3): go("nahoru"); rig.squash(.4); Zvuk.play("skok_houba", .6)
		"nahoru": global_position.y = c.y + 26.0 * t * t; if t > .85: _b = global_position; _mk.visible = true; go("stin")
		"stin":
			var d: float = Hra.diff(2.4, 1.9, 1.5); var q := clampa(pl().global_position, 1.0); q.y = c.y; _b.y = c.y; _b = _b.move_toward(q, dt * Hra.diff(3.0, 4.0, 4.8)); _mk.global_position = _b + Vector3.UP * .05; (_mk.material_override as ShaderMaterial).set_shader_parameter("k", t / d); if t > d: go("pada")
		"pada":
			var k := clampf((t - .4) / .28, 0, 1); global_position = _b + Vector3.UP * 18.0 * (1.0 - k * k)
			if k >= 1.0: _dopadla()
		"cekej": turn(to_pl()); if t > Hra.diff(1.1, .75, .5): _a = global_position; _b = clampa(pl().global_position, 1.0); _b.y = c.y; go("skok"); rig.squash(.3); _mk.visible = true; _mk.global_position = _b + Vector3.UP * .05
		"skok":
			var d: float = Hra.diff(1.35, 1.1, .9); var k := minf(t / d, 1.0); global_position = _a.lerp(_b, smoothstep(.1, 1, k)) + Vector3.UP * sin(k * PI) * 3.4; (_mk.material_override as ShaderMaterial).set_shader_parameter("k", k)
			if k >= 1.0: _dopadla()
		"unava": pass
func weak_end() -> void: rig.pose = "stoj"; _klamy(); go("cekej")
func hurt_react() -> void:
	rig.pose = "stoj"; var o := (global_position - pl().global_position).normalized() * 2.0; global_position = clampa(global_position + o * Vector3(1, 0, 1), 1.2); spawn("kanka", global_position + Vector3(2, 0, 0)); if Game.diff > 0: spawn("kanka", global_position + Vector3(-2, 0, 1))
	_klamy(); go("cekej"); t = -.8
func outro() -> void:
	rig.squash(.5); var tw := create_tween(); tw.tween_property(rig, "scale", Vector3.ONE * .05, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); await tw.finished; rig.visible = false
	for i in 9: var m := Motyl.new(); L.add_child(m); m.global_position = global_position + Vector3(randf_range(-1, 1), randf_range(.3, 1.6), randf_range(-1, 1)); m.go(Color.from_hsv(i / 9.0, .6, 1))
	await get_tree().create_timer(.8, false).timeout
