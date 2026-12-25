class_name Dlazdice
extends Vec
## Plošinka ve vzduchu, na které se dá stát, jen když platí kdyz (např. "noc" nebo "!noc"). model, sir.
var _b: AnimatableBody3D
var _k := 0.0
var _v := false
func setup() -> void:
	enabled = false; var s: float = p.get("sir", 1.7); m = model(p.get("model", "dlazdice_hvezda"), true); m.rotation.y = -.785; m.scale = Vector3.ONE * float(p.get("mer", 1.0)); _b = solid(Vector3(s, .3, s), Vector3(0, -.15, 0), 1); _v = on(); _k = 1.0 if _v else 0.0; _b.collision_layer = 1 if _v else 0
func tick(dt: float) -> void:
	var o := on(); if o != _v: _v = o; _b.collision_layer = 1 if o else 0; if o: L.burst(global_position, Color(1, .9, .5), 6, "hvezda")
	_k = lerpf(_k, 1.0 if _v else 0.0, 1.0 - exp(-dt * 9.0)); m.scale = Vector3.ONE * float(p.get("mer", 1.0)) * maxf(.12 if p.get("tuseni", true) else .01, _k * (1.0 + .04 * sin(t * 2.0))); m.position.y = -.12 * float(near(.9, .4)) + sin(t * 1.5) * .03
