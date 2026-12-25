class_name Kasna
extends Vec
## Kontrolní bod. Rozlije barvu do okolí.
var v := false
func setup() -> void: m = model("kasna"); solid(Vector3(1.3, .7, 1.3), Vector3(0, .35, 0)); reach = .6; Mats.tint(part("barva"), Color(.75, .75, .78))
func tick(_dt: float) -> void:
	if not v and near(p.get("dosah", 2.9), 2.0) and pl().is_on_floor(): activate()
	if v and pl().global_position.distance_to(global_position) < 25: Mats.tint(part("barva"), Color.from_hsv(fmod(t * .12, 1.0), .55, 1.0))
	if v and p.get("leci", true) and near(1.7) and pl().hearts < pl().max_hearts and fmod(t, .5) < .02: pl().heal(); Zvuk.play("srdicko")
func activate() -> void:
	v = true; L.checkpoint = L.floor_pos(global_position + Vector3(0, 0, 1.4) if L.is_floor(global_position.x, global_position.z + 1.4) else global_position + Vector3(1.4, 0, 0)); L.malba.splash(global_position, p.get("malba", 18.0)); pop(1.3); Zvuk.play("kontrolni_bod"); Zvuk.play("rozliti"); L.fountain(global_position + Vector3.UP); flag(); for h in L.hraci: h.hearts = h.max_hearts
	L.hud.refresh(); Game.rumble(.3, .3, .3)
