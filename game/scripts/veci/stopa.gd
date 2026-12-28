class_name Stopa
extends Vec
## Obrázek na papíře: napoví, co a čím obarvit v jiné úrovni. ikony = řada obrázků z ui/ikony, "barva:p" = skvrna barvy se svým tvarem.
## svetlo = kresba na skále, je vidět jen u ohýnku nebo žluté kaňky. natoc = otočení ve stupních (0 = čelem k +z).
var _q: Array[SpriteBase3D] = []
var _k := 0.0
var _z := false
func setup() -> void:
	enabled = false; rotation.y = deg_to_rad(p.get("natoc", 0.0)); var n: int = p.ikony.size(); var w := n * .95 + .4
	if not p.get("svetlo", false):
		var l := MeshInstance3D.new(); var b := QuadMesh.new(); b.size = Vector2(w, 1.4); l.mesh = b; var s := StandardMaterial3D.new(); s.albedo_texture = Mats.tex("papir"); s.albedo_color = Color(1, .97, .88); s.cull_mode = BaseMaterial3D.CULL_DISABLED; l.material_override = s; add_child(l); l.rotation.z = .03
	for i in n:
		var k: String = p.ikony[i]; var x := (i - (n - 1) * .5) * .95
		if k.begins_with("barva:"):
			var o := Mats.model(Game.SHAPE[k.right(1)], true); o.scale = Vector3.ONE * .95; o.position = Vector3(x, -.24, .1); o.set_meta("tvar", true); add_child(o)
		else:
			var t := Sprite3D.new(); t.texture = load("res://ui/ikony/%s.png" % k); t.pixel_size = .9 / t.texture.get_width(); t.position = Vector3(x, 0, .03); t.shaded = false; add_child(t); _q.append(t)
	_ob(0.0 if p.get("svetlo", false) else 1.0)
func _ob(k: float) -> void:
	_k = k; for q in _q: q.modulate = Color(1, 1, 1, k)
	for q in get_children(): if q.has_meta("tvar"): q.visible = k > .5
func tick(dt: float) -> void:
	if p.get("svetlo", false): var s: bool = L.lamps.any(func(l): return is_instance_valid(l) and l.global_position.distance_to(global_position) < 5.5); var k := move_toward(_k, 1.0 if s else 0.0, dt * 1.4); if k != _k: _ob(k)
	if not _z and _k > .9 and near(3.0, 3.0) and not L.talking: _z = true; flag(); L.jiskra_say("stopa_1", true)
