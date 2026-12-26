class_name Talir
extends Vec
## Porcelán: talíř na tyčce. Pod stojícím hrdinou praská, po špičkách (v dřepu) vydrží. tenky = unese jen chůzi v dřepu.
var _b: AnimatableBody3D
var _k := 0.0              # jak moc je popraskaný (1 = rozbije se)
var _pryc := 0.0
var _pr: MeshInstance3D
var _zv := 0
func setup() -> void:
	m = model("talir_tycka_tenky" if p.get("tenky", false) else "talir_tycka", true); _b = solid(Vector3(1.98, .3, 1.98), Vector3(0, -.15, 0), 1); reach = .9
	_pr = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(1.9, 1.9); _pr.mesh = q; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/praskliny.gdshader"); s.set_shader_parameter("sem", randf() * 9.0); _pr.material_override = s; _pr.position.y = .055; _pr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(_pr)
func stoji(h: Hrac) -> bool: var d := h.global_position - global_position; return not h.dead and h.nosic == null and h.is_on_floor() and absf(d.x) < 1.02 and absf(d.z) < 1.02 and absf(d.y) < .25
func tick(dt: float) -> void:
	if _pryc > 0.0:
		_pryc -= dt
		if _pryc <= 0.0: _k = 0.0; _zv = 0; _b.collision_layer = 1; m.visible = true; m.position = Vector3.ZERO; L.kresli(m, .5, 0.0, 1.0, false)
		return
	var tez := 0.0; var kdo_ := false
	for h in L.hraci:
		if not stoji(h): continue
		kdo_ = true; if h.crouch: continue
		tez = maxf(tez, 1.0 / float(h.po(1.5, 1.05, .8)) if not p.get("tenky", false) or h.um < 0 else 7.0)
	_k += tez * dt; if tez == 0.0 and not kdo_: _k = maxf(0.0, _k - dt * .25)
	var st := 0 if _k < .12 else 1 if _k < .55 else 2
	if st > _zv: Zvuk.play("led_taje", 1.5 + st * .25, -5); L.burst(global_position + Vector3.UP * .1, Color(.95, .97, 1), 3 * st, "prach")
	_zv = st; (_pr.material_override as ShaderMaterial).set_shader_parameter("k", _k)
	var tr := .035 * _k if tez > 0.0 else 0.0; m.rotation = Vector3(sin(t * 41.0) * tr, 0, cos(t * 37.0) * tr + sin(t * 1.3 + position.x) * .012); m.position.y = lerpf(m.position.y, -.05 if kdo_ else 0.0, .2)
	if _k >= 1.0: rozbij()
func rozbij() -> void:
	_pryc = 2.2; _b.collision_layer = 0; m.visible = false; Zvuk.play("prasknuti", .8); Zvuk.play("led_taje", 1.1); Game.rumble(.3, .3, .1)
	for i in 3: L.burst(global_position + Vector3(randf_range(-.6, .6), 0, randf_range(-.6, .6)), [Color(1, 1, 1), Color(.25, .42, .9), Color(.8, .88, 1)][i], 8, "kapka")
func respawn() -> void: if _pryc <= 0.0: _k = 0.0
