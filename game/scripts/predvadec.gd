class_name Predvadec
extends Node3D
## Nakreslená postavička, která pořád dokola ukazuje, jak se něco dělá. Nad hlavou má tlačítko, které se zrovna mačká.
## kroky: ["jdi", x, z] | ["skok", x, z, výška oblouku] | ["drep", x, z] | ["mavni"] | ["vezmi", model] | ["poloz"] | ["ukaz", akce, sekundy] | ["cekej", sekundy]
var L: Level
var kroky := []
var od := Vector3.ZERO
var rig: Rig
var _kl: Label3D
var _ka: Node3D                  # kaňka, kterou předvádí nesenou
var _bezi := false
var _konec := false
func _init(l: Level, k: Array) -> void: L = l; kroky = k
func _ready() -> void:
	rig = Rig.new(L.player.kdo); add_child(rig); Mats.flash(rig, Color(.98, .96, .92, .88)); visible = false
	_kl = Label3D.new(); _kl.font = Hud.font(); _kl.font_size = 120; _kl.outline_size = 44; _kl.pixel_size = .0058; _kl.modulate = Color(1, .85, .3); _kl.outline_modulate = Color(.25, .15, .25); _kl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _kl.no_depth_test = true; _kl.position.y = 2.0; add_child(_kl)
func _zeme(x: float, z: float) -> Vector3: return Vector3(x, L.base_y(x, z), z)
func hraj() -> void:
	if _bezi or _konec: return
	_bezi = true; await _kolo(); _bezi = false
func skonci() -> void:
	if _konec: return
	_konec = true; if visible: L.burst(global_position + Vector3.UP * .7, Color(1, .97, .88), 18, "hvezda")
	visible = false; if is_instance_valid(_ka): _ka.queue_free()
	queue_free()
func _tl(a: String) -> void: _kl.text = L.player.vst.popisek(a) if a != "" else ""
func _t(s: float) -> void: await get_tree().create_timer(s, false).timeout
func _ven() -> bool: return _konec or not is_inside_tree()
func _pohyb(g: Vector3, v: float, oblouk := 0.0) -> void:
	var a := global_position; var d := g - a; if Vector2(d.x, d.z).length() > .05: rig.rotation.y = atan2(d.x, d.z)
	var s := maxf(.12, Vector2(d.x, d.z).length() / v); if oblouk > 0.0: s = maxf(s, .55)
	var tw := create_tween(); tw.tween_method(func(k: float): global_position = a.lerp(g, k) + Vector3.UP * (4.0 * oblouk * k * (1.0 - k)), 0.0, 1.0, s); await tw.finished
func _kolo() -> void:
	global_position = _zeme(kroky[0][1], kroky[0][2]); _tl(""); rig.pose = "stoj"; rig.speed = 0.0; visible = true; scale = Vector3.ONE * .02; create_tween().tween_property(self, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); Zvuk.play("kresleni", 1.4, -14); await _t(.45)
	for q: Array in kroky.slice(1):
		if _ven(): return
		match q[0]:
			"jdi": rig.pose = "nese" if _ka else "stoj"; rig.speed = .8; await _pohyb(_zeme(q[1], q[2]), 3.0); if not _ven(): rig.speed = 0.0
			"skok":
				_tl("skok"); rig.squash(.25); rig.pose = "skok"; await _pohyb(_zeme(q[1], q[2]), 3.4, q[3] if q.size() > 3 else 1.1); if _ven(): return
				rig.pose = "stoj"; rig.squash(-.3); _tl(""); await _t(.25)
			"drep": _tl("drep"); rig.pose = "drep"; rig.speed = .6; await _t(.35); if _ven(): return
			"drepjdi": await _pohyb(_zeme(q[1], q[2]), 1.7); if _ven(): return
			"vstan": _tl(""); rig.pose = "stoj"; rig.speed = 0.0
			"mavni": _tl("stetec"); rig.play("mavnuti", .45); Zvuk.play("stetec", 1.2, -16); await _t(.7); _tl("")
			"vezmi":
				_tl("pouzit"); rig.play("zvedni", .4); await _t(.3); if _ven(): return
				if q.size() > 1: _ka = Mats.model(q[1], true); add_child(_ka); Mats.tint(_ka, Color("ff7a4d"))
				else: _ka = Rig.new("kanka"); add_child(_ka); Mats.flash(_ka, Color(Hra.c("r"), .74)); _ka.scale = Vector3.ONE * .95
				_ka.position.y = 1.12; rig.pose = "nese"; await _t(.5); _tl("")
			"poloz":
				_tl("pouzit"); await _t(.25); if _ven() or _ka == null: return
				var f := Vector3(sin(rig.rotation.y), 0, cos(rig.rotation.y)); var k := _ka; k.create_tween().tween_property(k, "position", f * 1.0, .28); rig.pose = "stoj"; await _t(.6); _tl("")
			"ukaz": _tl(q[1]); await _t(q[2]); _tl("")
			"cekej": await _t(q[1])
	if _ven(): return
	await _t(.5); if _ven(): return
	var tw := create_tween(); tw.tween_property(self, "scale", Vector3.ONE * .02, .25); await tw.finished; if _ven(): return
	visible = false; if is_instance_valid(_ka): _ka.queue_free(); _ka = null
	await _t(1.1)
