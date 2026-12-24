class_name Nosit
extends Vec
## Přenosná věc. klic = označení pro sokl nebo postavu.
var home := Vector3.ZERO
var key := ""
var used := false
var light: OmniLight3D
func setup() -> void:
	m = model(p.get("model", "jablko")); key = p.get("klic", p.get("model", "jablko")); home = global_position; reach = .15
	if p.has("odstin"): Mats.tint(m, Color(p.odstin))
	if p.get("svetlo", false): light = OmniLight3D.new(); light.light_color = Color(1, .82, .45); light.light_energy = 2.2; light.omni_range = 5.5; light.position.y = .5; light.shadow_enabled = false; add_child(light); if L.styl.get("tma", false): L.lamps.append(self)
func can_use(q: Hrac) -> bool: return q.held == null and not used and visible
func use(q: Hrac) -> void: q.pick(self)
func picked() -> void: enabled = false; flag()
func dropped(d: Vector3, thr: bool) -> void:
	enabled = true; var a := pl().global_position; var g := a + d * (2.6 if thr else .9); g = L.clamp_floor(a, g); var s := global_position; var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float): global_position = s.lerp(g, k) + Vector3.UP * sin(k * PI) * (.9 if thr else .2), 0.0, 1.0, .4 if thr else .2); tw.tween_callback(func(): Zvuk.play("bedna_dopad", 1.5, -10, global_position))
func go_home() -> void: enabled = true; global_position = home; pop()
func lock(at: Vector3) -> void:
	used = true; enabled = false; var tw := create_tween(); tw.tween_property(self, "global_position", at, .25)
func tick(_dt: float) -> void: if enabled and not used: m.position.y = absf(sin(t * 1.8)) * .06
