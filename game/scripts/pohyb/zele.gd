class_name Zele
extends Vec
## Dort: želé, které samo odráží. Každý další odraz bez doteku země je vyšší (2,2 / 3 / 4 m). taje = po odrazu se na chvíli rozpustí.
const V := [9.8, 11.6, 13.4]
const BARVY := ["ff5a7e", "ffb52e", "5fd07a", "b06cf0", "ff8a4a"]
var _pryc := 0.0
var _b: AnimatableBody3D
func setup() -> void:
	m = model("zele_blok", true); Mats.tint(part("zele"), Color(p.get("odstin", BARVY[absi(roundi(global_position.x * 1.3 + global_position.z)) % 5]))); _b = solid(Vector3(1.9, .36, 1.9), Vector3(0, .18, 0), 1); reach = .9
func taje() -> bool: return p.get("taje", false) and pl().um > 0
func tick(dt: float) -> void:
	if _pryc > 0.0:
		_pryc -= dt; if _pryc <= 0.0: _b.collision_layer = 1; m.visible = true; m.scale = Vector3.ONE * .1; Zvuk.play("kresleni", 1.3, -8); create_tween().tween_property(m, "scale", Vector3.ONE, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	for h in L.hraci: if _pryc <= 0.0: _odraz(h)
## Nejmenším míří odraz samo: na další želé ve směru, kam drží páčku.
func _dalsi(h: Hrac) -> bool:
	for q in L.things:
		if not (q is Zele) or q == self or q._pryc > 0.0: continue
		var d: Vector3 = q.global_position - global_position; var v := d * Vector3(1, 0, 1)
		if v.length() < 5.4 and v.normalized().dot(h.dir) > .8 and d.y < V[h.odraz - 1] * V[h.odraz - 1] / 44.0 - .5 and d.y > -4.0: h._dop = [q._b, Vector3(0, .4, 0)]; return true
	return false
func _odraz(h: Hrac) -> void:
	var d := h.global_position - global_position
	if h.dead or h.nosic or absf(d.x) > 1.26 or absf(d.z) > 1.26 or d.y < .1 or d.y > .66 or h.velocity.y > .5: return
	h.odraz = mini(h.odraz + 1, 3); h.odrazu += 1; h.bounce(V[h.odraz - 1]); Zvuk.play("skok_houba", .85 + h.odraz * .2); Game.rumble(.15 * h.odraz, .3, .1)
	L.burst(global_position + Vector3.UP * .6, Color(1, .85, .3) if h.odraz == 3 else Color(1, .75, .85), 6 * h.odraz, "hvezda" if h.odraz == 3 else "kapka")
	if h.um < 0 and h.vst.pohyb().length() > .25 and not _dalsi(h): for a in [0.0, .2, -.2, .4, -.4]: if h._doskok(h.dir.rotated(Vector3.UP, a), 6.0, V[h.odraz - 1] * V[h.odraz - 1] / 44.0 - .25, 14, 1.9): break
	if taje(): _pryc = 2.6; _b.collision_layer = 0; var t2 := create_tween(); t2.tween_property(m, "scale", Vector3(1.35, .08, 1.35), .3); t2.tween_callback(func(): m.visible = false); return
	pruzi()
func pruzi() -> void:
	var tw := create_tween(); m.scale = Vector3(1.25, .45, 1.25); tw.tween_property(m, "scale", Vector3.ONE, .6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
