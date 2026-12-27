class_name Kulisa
extends Vec
## Ozdoba, může mít kolizi (kol = [šířka, výška, hloubka]) a točivou část (toci = uzel, osa_toc, kdyz).
func setup() -> void:
	m = model(p.model, p.get("vzdy", false)); m.scale = Vector3.ONE * float(p.get("meritko", 1.0)); Mats.pruhledna(m); m.rotation.y = deg_to_rad(p.get("rot", 0.0)); if p.has("odstin"): Mats.tint(m, Color(p.odstin))
	if p.has("kol"): var k: Array = p.kol; solid(Vector3(k[0], k[1], k[2]), Vector3(0, k[1] * .5, 0), 1)
	if not p.has("toci"): set_physics_process(false)
func tick(dt: float) -> void: if on(): var q := part(p.toci); if q: q.rotate_object_local(p.get("osa_toc", Vector3.BACK), dt * float(p.get("rychlost", .8)))
