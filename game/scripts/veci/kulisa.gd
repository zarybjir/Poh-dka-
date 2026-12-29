class_name Kulisa
extends Vec
## Ozdoba, může mít kolizi (kol = [šířka, výška, hloubka]) a točivou část (toci = uzel, osa_toc, kdyz).
func setup() -> void:
	m = model(p.model, p.get("vzdy", false)); m.scale = Vector3.ONE * float(p.get("meritko", 1.0)); Mats.pruhledna(m); m.rotation.y = deg_to_rad(p.get("rot", 0.0)); if p.has("odstin"): Mats.tint(m, Color(p.odstin))
	if p.has("znak"): var z := Spoj.Znak.new(); z.texture = Ukoly.obr(p.znak); add_child(z); z.pixel_size = .8 / 256.0; z.y = float(p.get("znak_y", 2.0)); z.position = Vector3(0, z.y, 0)      # cedule s obrázkem, kam vede cesta
	if p.get("koure", false) and L.world == 0: Dym.na(self, Vector3(p.get("kour", [0, 3, 0])[0], p.get("kour", [0, 3, 0])[1], p.get("kour", [0, 3, 0])[2]), .24, 2.4)
	if p.has("kol"): var k: Array = p.kol; solid(Vector3(k[0], k[1], k[2]), Vector3(0, k[1] * .5, 0), 1)
	if not p.has("toci"): set_physics_process(false)
	if reach <= 0.0: reach = maxf(.3, (maxf(p.kol[0], p.kol[2]) if p.has("kol") else minf(2.6, float(p.get("plocha", .8)))) * .5)
## Houby, domky a stromy barvu jen vezmou na sebe. Nic neotvírají, první mávnutí z nich vyklepe kapku.
var _barv := false
func paintable() -> bool: return m != null and visible and L.ma_paletu()
func painted(q: Hrac) -> void:
	if q.color == "" or q.boj or q._swing_hit.any(func(v): return is_instance_valid(v) and v != self and v is Vec and q._single(v)): return
	Mats.flash(m, Color(Hra.c(q.color), .42)); L.burst(q.global_position + q.dir * .8 + Vector3.UP * .8, Hra.c(q.color), 12); Zvuk.play("rozliti", 1.5, -10); var s := m.scale; var w := create_tween(); w.tween_property(m, "scale", s * Vector3(1.05, .94, 1.05), .09); w.tween_property(m, "scale", s, .4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not _barv: _barv = true; L.got_drops(1, q.global_position + q.dir * .8 + Vector3.UP * 1.1)
func tick(dt: float) -> void: if on(): var q := part(p.toci); if q: q.rotate_object_local(p.get("osa_toc", Vector3.BACK), dt * float(p.get("rychlost", .8)))
