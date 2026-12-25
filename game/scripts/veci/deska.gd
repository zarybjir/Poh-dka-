class_name Deska
extends Vec
## Nášlapná deska: hrdina, bedna nebo položená věc. drzi = zůstane stisknutá.
var v := false
func setup() -> void: m = model("deska")
func pressed() -> bool:
	if not p.get("jen_bedna", false): for h in L.hraci: if u_mne(h, .72, .5) and h.is_on_floor(): return true
	for q in L.things:
		if q is Bedna and not q.moving and Vector2(q.global_position.x - global_position.x, q.global_position.z - global_position.z).length() < .6 and absf(q.global_position.y - global_position.y) < .5: return true
		if q is Obrys and q.stopa().distance_to(global_position) < .85: return true
		if q is Nosit and q.enabled and q.global_position.distance_to(global_position) < .7: return true
	return false
func tick(_dt: float) -> void:
	var n = pressed() or (v and p.get("drzi", false))
	if n != v: v = n; flag(v); Zvuk.play("deska_dolu" if v else "deska_nahoru")
	var d := part("deska")
	if d: d.position.y = lerpf(d.position.y, -.07 if v else 0.0, .3); Mats.tint(d, Color(1.0, .95, .6) if v else Color(p.get("odstin", "ffffff")))
