class_name Muchomurka
extends Vec
## Obří muchomůrka: lupeny zespodu svítí jako lampa, pod kloboukem je teplé světlo a padá zlatý prach. Hráč pod ní ji rozsvítí naplno.
var _sv: OmniLight3D
var _ku: MeshInstance3D
var _pr: GPUParticles3D
var _k := 0.0
var _bylo := false
func setup() -> void:
	var s: float = p.get("meritko", 1.0); m = model(p.get("model", "muchomurka_obri"), true); m.scale = Vector3.ONE * s; m.rotation.y = deg_to_rad(p.get("rot", -45.0)); Mats.pruhledna(m); var v: float = p.get("vys", 7.0) * s; var r: float = p.get("okruh", 5.0) * s
	if p.get("svetlo", true): _sv = OmniLight3D.new(); _sv.light_color = Color(1, .72, .34); _sv.omni_range = v * 1.9; _sv.omni_attenuation = .8; _sv.position = Vector3(p.get("k", 0.0), v * .55, p.get("kz", 2.6)); add_child(_sv)
	_ku = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r * .72; c.bottom_radius = r * 1.05; c.height = v; c.radial_segments = 28; c.rings = 1; c.cap_top = false; c.cap_bottom = false; _ku.mesh = c; var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/kuzel_svetla.gdshader"); _ku.material_override = sm; _ku.position.y = v * .5; _ku.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _ku.layers = Odraz.BEZ; add_child(_ku)
	_pr = Snuska.prach(Vector3(r * .9, .2, r * .9), v, p.get("prach", 40)); _pr.position.y = v * .95; add_child(_pr)
func tick(_dt: float) -> void:
	var d := Vector2(L.cam.target.x - global_position.x, L.cam.target.z - global_position.z).length(); var bl := d < 26.0; _pr.visible = bl; _ku.visible = bl
	if _sv: _sv.visible = d < 17.0
	if not bl: return
	var pod := near(p.get("dosah", 6.5), 12.0); _k = lerpf(_k, 1.0 if pod else 0.0, .03); var b := .5 + .5 * sin(t * 1.1)
	if pod and not _bylo: Zvuk.play("zvonek_%d" % (1 + randi() % 5), .5, -9)
	_bylo = pod; Mats.glow(part("lupeny"), .12 * b + .75 * _k); _ku.set_instance_shader_parameter("sila", .09 + .04 * b + .10 * _k)
	if _sv: _sv.light_energy = 3.0 + .4 * b + 2.4 * _k; if part("dvere"): _dvere()
## Kdo zaklepe, na toho se obyvatel podívá; když je hráč moc blízko, zase zavře.
var _dv := 0.0
var _hlas := false
func _dvere() -> void:
	var z := global_position + m.basis.z.normalized() * 2.0; var q := pl().global_position; var r := Vector2(q.x - z.x, q.z - z.z).length(); var o := r < 5.5 and r > 1.7; if o and not _hlas: Zvuk.play("hop_dvere", .7, -10)
	_hlas = o; _dv = lerpf(_dv, 1.0 if o else 0.0, .10 if not o else .05); part("dvere").rotation.y = _dv * -1.15; var e := part("oci"); e.visible = _dv > .3; e.scale.y = .08 if fmod(t, 3.1) < .13 else 1.0; e.position.x = lerpf(e.position.x, clampf((q - z).dot(m.basis.x.normalized()) * .02, -.07, .07), .08)
