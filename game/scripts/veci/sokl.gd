class_name Sokl
extends Vec
## Místo pro přenosnou věc. chce = klíč věci. model, ukaz = tvar vystavený jako vzor (průsvitně).
var v := false
var _gh: Node3D
var _h: Vec
func setup() -> void:
	m = model(p.get("model", "sokl_tvar")); reach = .4; var h: float = p.get("vyska", .7)
	if p.get("model", "sokl_tvar") != "hridel": solid(Vector3(.9, h, .9), Vector3(0, h * .5, 0))
	if p.get("ukaz", true):
		var sh: String = p.get("vzor", p.chce)
		if Mats.has(sh): _gh = Node3D.new(); add_child(_gh); var q := Mats.model(sh); L.sketchify(q, Color(1, 1, 1)); _gh.add_child(q); _gh.position.y = h
func accepts(h: Vec) -> bool: return not v and h is Nosit
func place(h: Vec) -> void:
	if h.key == p.chce or p.chce == "*":
		v = true; _h = h; h.lock(global_position + Vector3.UP * float(p.get("vyska", .7))); if _gh: _gh.visible = false
		Zvuk.play("spravne"); L.burst(global_position + Vector3.UP, Color(1, .95, .6), 14); pop(1.12); flag()
	else: Zvuk.play("spatna_barva"); var d := pl().global_position - global_position; d.y = 0; h.global_position = global_position + Vector3.UP; h.dropped(d.normalized() * .1, false); L.wrong(self)
func tick(dt: float) -> void:
	if v and p.has("toci") and L.cond(p.toci) and is_instance_valid(_h): _h.m.rotate_z(dt * float(p.get("rychlost", 1.0))); if near(9.0, 9.0): Zvuk.loop("kolo", .4)
	if _gh: _gh.rotation.y = -.785 + sin(t) * .3; _gh.position.y = float(p.get("vyska", .7)) + .05 + sin(t * 2.0) * .04
