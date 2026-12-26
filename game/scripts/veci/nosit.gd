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
	if p.get("svetlo", false): light = OmniLight3D.new(); light.light_color = Color(1, .82, .45); light.light_energy = 2.2; light.omni_range = 5.5; light.position.y = .5; light.shadow_enabled = false; add_child(light); if L.styl.get("tma", false) and not p.has("zhasla"): L.lamps.append(self)
	if p.has("zhasla"): enabled = false; light.light_energy = 0.0; part("svetlo").visible = false
## Lucerna dostala plamínek.
func rozsvit() -> void: L.kresli(part("svetlo"), .6); create_tween().tween_property(light, "light_energy", 2.2, .6); L.lamps.append(self); enabled = true; pop(1.4)
func pl() -> Hrac: return kdo if is_instance_valid(kdo) else super()
func can_use(q: Hrac) -> bool: return q.held == null and enabled and not used and visible
func use(q: Hrac) -> void: q.pick(self)
func picked() -> void: enabled = false; flag()
func dropped(d: Vector3, thr: bool) -> void:
	if thr and key == "krystal":
		for e in L.enemies:
			if is_instance_valid(e) and e is BossDrak and not e.dead:
				var v: Vector3 = e.global_position - pl().global_position; v.y = 0
				if v.length() < 6.5 and v.normalized().dot(d) > .35:
					used = true; enabled = false; var s0 := global_position; var g0: Vector3 = e.global_position + Vector3.UP * 1.6; var tw0 := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
					tw0.tween_method(func(k: float): global_position = s0.lerp(g0, k) + Vector3.UP * sin(k * PI) * .8, 0.0, 1.0, .35); tw0.tween_callback(func(): e.crystal(self)); return
	enabled = true; var a := pl().global_position; var g := a + d * (2.6 if thr else .9); g = L.clamp_floor(a, g)
	if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * .4, g + Vector3.DOWN * 1.3, 1)).is_empty(): g = pl().safe      # puštěná při pádu do propasti: vrátí se tam, kam bublina vrátí dítě
	var s := global_position; var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float): global_position = s.lerp(g, k) + Vector3.UP * sin(k * PI) * (.9 if thr else .2), 0.0, 1.0, .4 if thr else .2); tw.tween_callback(func(): Zvuk.play("bedna_dopad", 1.5, -10, global_position))
func go_home() -> void: enabled = true; global_position = home; pop()
func lock(at: Vector3) -> void:
	used = true; enabled = false; m.position.y = 0; var tw := create_tween(); tw.tween_property(self, "global_position", at, .25)
func tick(_dt: float) -> void: if enabled and not used: m.position.y = float(p.get("dy", 0.0)) + absf(sin(t * 1.8)) * .06
