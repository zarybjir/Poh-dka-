class_name Dlazdice
extends Vec
## Plošinka ve vzduchu, na které se dá stát, jen když platí kdyz (např. "noc" nebo "!noc"). model, sir.
var _b: AnimatableBody3D
var _k := 0.0
var _v := false
func setup() -> void:
	enabled = false; var s: float = p.get("sir", 1.7); m = _kvet() if p.get("model", "") == "slunecnice" else model(p.get("model", "dlazdice_hvezda"), true); m.rotation.y = -.785; m.scale = Vector3.ONE * float(p.get("mer", 1.0)); _b = solid(Vector3(s, .3, s), Vector3(0, -.15, 0), 1); _v = on(); _k = 1.0 if _v else 0.0; _b.collision_layer = 1 if _v else 0
func tick(dt: float) -> void:
	var o := on(); if o != _v: _v = o; _b.collision_layer = 1 if o else 0; if o: L.burst(global_position, Color(1, .9, .5), 6, "hvezda")
	_k = lerpf(_k, 1.0 if _v else 0.0, 1.0 - exp(-dt * 9.0)); m.scale = Vector3.ONE * float(p.get("mer", 1.0)) * maxf(.12 if p.get("tuseni", true) else .01, _k * (1.0 + .04 * sin(t * 2.0))); m.position.y = -.12 * float(near(.9, .4)) + sin(t * 1.5) * .03
## Slunečnice z jednoduchých tvarů: terč, okvětní lístky a stonek.
func _kvet() -> Node3D:
	var n := Node3D.new(); add_child(n); var t_ := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .62; c.bottom_radius = .56; c.height = .2; t_.mesh = c; t_.material_override = Mats.get_mat("hladka", true); Mats.tint(t_, Color("8a5230")); t_.position.y = -.09; n.add_child(t_)
	for i in 13: var l := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .5; s.height = 1.0; s.radial_segments = 12; s.rings = 6; l.mesh = s; l.scale = Vector3(.3, .16, .62); l.material_override = t_.material_override; Mats.tint(l, Color("ffc62e") if i % 2 else Color("ffd95a")); var a := i * TAU / 13; l.position = Vector3(sin(a) * .74, -.12, cos(a) * .74); l.rotation.y = a; n.add_child(l)
	var k := MeshInstance3D.new(); var d := CylinderMesh.new(); d.top_radius = .1; d.bottom_radius = .13; d.height = 7.0; k.mesh = d; k.material_override = t_.material_override; Mats.tint(k, Color("5a9e4a")); k.position.y = -3.7; n.add_child(k); return n
