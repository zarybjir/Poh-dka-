class_name Tabule
extends Vec
## Začerněná skála ve 3-3. Mávnutí z ní seškrábne tmu a kousek světla vyletí k nebi.
var hotova := false
var d: DuhovyDrak
var _s: ShaderMaterial
func setup() -> void:
	reach = .7; m = Node3D.new(); add_child(m); var q := Mats.model("skala_1", true); _s = ShaderMaterial.new(); _s.shader = preload("res://shaders/tabule.gdshader"); _s.set_shader_parameter("faze", float(p.get("i", 0)) * .17); m.add_child(q); q.scale = Vector3(1.0, 1.35, 1.0) * float(p.get("mer", 1.0)); q.rotation.y = float(p.get("i", 0)) * 1.3; for o: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false): o.material_override = _s
	solid(Vector3(1.2, 1.6, 1.2), Vector3(0, .8, 0))
	if not L.rychle(): m.position.y = -2.4; create_tween().tween_property(m, "position:y", 0.0, .7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); L.dust(global_position, 8)
func paintable() -> bool: return not hotova
func vodit() -> Dictionary: return {"v": self, "u": "stetec", "tx": "seškrábnout"}
func painted(_q: Hrac) -> void:
	hotova = true; Zvuk.play("skrt", 1.2); create_tween().tween_method(func(k: float): _s.set_shader_parameter("k", k), 0.0, 1.0, .7); L.burst(global_position + Vector3.UP * 1.4, Color.from_hsv(float(p.get("i", 0)) / 6.0, .7, 1), 24, "hvezda"); L.malba.splash(global_position, 7.0)
	var o := OmniLight3D.new(); o.light_color = Color.from_hsv(float(p.get("i", 0)) / 6.0, .45, 1); o.omni_range = 7.0; o.light_energy = 1.8; o.position = Vector3(-.6, 1.5, .6); add_child(o); d.kousek(self)
