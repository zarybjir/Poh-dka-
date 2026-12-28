class_name Truhla
extends Vec
## obsah: "kapky", "pismeno", "klic", "srdicko"
var v := false
func setup() -> void: m = model("truhla"); solid(Vector3(1.0, .7, .7), Vector3(0, .35, 0)); reach = .4
func can_use(_q: Hrac) -> bool: return not v and on()
func use(_q: Hrac) -> void:
	v = true; Zvuk.play("truhla"); var k := part("viko"); if k: create_tween().tween_property(k, "rotation:x", -1.9, .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	L.burst(global_position + Vector3.UP * .7, Color(1, .9, .4), 20); flag(); await get_tree().create_timer(.35, false).timeout
	match p.get("obsah", "kapky"):
		"pismeno": L.got_letter(p.get("cislo", 0), global_position + Vector3.UP, p.get("k", ""))
		"klic": pl().keys += 1; Zvuk.play("klic"); L.fly_to_hud(global_position + Vector3.UP, "klic"); L.hud.refresh()
		_: L.got_drops(10, global_position + Vector3.UP)
