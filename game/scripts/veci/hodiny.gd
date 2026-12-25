class_name Hodiny
extends Vec
## Páka s ciferníkem: přepíná den a noc (příznak "noc"). Na obtížnosti Hrdina se po cas sekundách vrátí sama.
var _tl := 0.0
func setup() -> void: m = model("paka" if not Mats.has("hodiny_paka") else "hodiny_paka"); reach = .3; solid(Vector3(.7, 1.0, .7), Vector3(0, .5, 0))
func can_use(_q: Hrac) -> bool: return on()
func use(_q: Hrac) -> void: prepni()
func paintable() -> bool: return on()
func painted(_q: Hrac) -> void: prepni()
func prepni() -> void:
	var n := not L.get_flag("noc"); L.noc(n); pop(1.2); _tl = float(p.get("cas", 0.0)) if n and Game.diff == 2 else 0.0; var r := part("rameno"); if r: create_tween().tween_property(r, "rotation:z", -.7 if n else .7, .3).set_trans(Tween.TRANS_BACK)
func tick(dt: float) -> void:
	if _tl > 0.0:
		_tl -= dt; if _tl < 3.0 and fmod(_tl, 1.0) < dt: Zvuk.play("zvonek_1", 1.6, -8)
		if _tl <= 0.0 and L.get_flag("noc"): prepni()
