class_name Vitr
extends Vec
## Pruh větru w×d. sila = [x,z]. kdyz, strida = [sekundy vane, sekundy klid].
var _p: GPUParticles3D
var act := false
func setup() -> void: _p = Fx.wind(Vector3(p.w, 2, p.d), Vector3(p.sila[0], 0, p.sila[1])); add_child(_p)
func tick(_dt: float) -> void:
	var o := on()
	if o and p.has("strida"): o = fmod(t, p.strida[0] + p.strida[1]) < p.strida[0]
	_p.emitting = o; var d := pl().global_position - global_position; var ins: bool = o and absf(d.x) < p.w * .5 and absf(d.z) < p.d * .5
	if ins: pl().wind = Vector3(p.sila[0], 0, p.sila[1]) * Hra.diff(.7, 1.0, 1.15); act = true; Zvuk.loop("okoli_led", .8)
	elif act: act = false; pl().wind = Vector3.ZERO
