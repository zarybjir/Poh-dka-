class_name Houpacka
extends Plosina
## Sedátko na dvou provazech, houpe se napříč. rozkyv, rytmus (násobek), zavesy = výška závěsu. Když platí příznak "stoji", čas stojí a houpačka zůstane viset, kde je.
const DEL := 9.0
var _f := 0.0
var _st: Vector3
var _pr: Node3D
func setup() -> void:
	p.model = "prkno"; super(); _st = global_position; _pr = Node3D.new(); add_child(_pr); _pr.top_level = true; _pr.global_transform = Transform3D(Basis.IDENTITY, _st + Vector3.UP * DEL)
	for i in [-1, 1]: var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.09, DEL, .09); q.mesh = b; q.position = Vector3(.9 * i, -DEL * .5, 0); q.material_override = Mats.get_mat("latka", true); Mats.tint(q, Color("e9c98a")); _pr.add_child(q)
func kde(dopredu := 0.0) -> float: return float(p.rozkyv) * sin(_f + float(p.rytmus) * dopredu * _w0())
func _z_() -> float: return kde()
func _w0() -> float: return float(Hra.diff(.85, 1.1, 1.4))
func tick(dt: float) -> void:
	var js := L.hraci.filter(jede); _dip = lerpf(_dip, .07 if js.size() > 0 else 0.0, .15); m.position.y = -_dip
	if not L.get_flag("stoji"): _f += dt * float(p.rytmus) * _w0()
	var z := kde(); var g := _st + Vector3(0, DEL - sqrt(DEL * DEL - z * z), z); var d := g - global_position; global_position = g; _b.constant_linear_velocity = Vector3.ZERO
	for h in js: h.global_position += d
	_pr.rotation.x = -asin(z / DEL)
