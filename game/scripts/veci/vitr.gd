class_name Vitr
extends Vec
## Pruh větru w×d. sila = [x,z]. kdyz, strida = [sekundy vane, sekundy klid].
var _p: GPUParticles3D
var act := {}
func setup() -> void: _p = Fx.wind(Vector3(p.w, 2, p.d), Vector3(p.sila[0], 0, p.sila[1])); add_child(_p)
func tick(_dt: float) -> void:
	var o := on()
	if o and p.has("strida"): o = fmod(t, p.strida[0] + p.strida[1]) < p.strida[0]
	_p.emitting = o
	for h in L.hraci:
		var d := h.global_position - global_position; var ins: bool = o and absf(d.x) < p.w * .5 and absf(d.z) < p.d * .5
		if ins: h.wind = Vector3(p.sila[0], 0, p.sila[1]) * Hra.diff(.45, 1.0, 1.15); act[h] = true; Zvuk.loop("okoli_led", .8)
		elif act.has(h): act.erase(h); h.wind = Vector3.ZERO
