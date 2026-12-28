class_name Studanka
extends Vec
## Vyschlá studánka. Děti do ní nalijí kapky ze společné zásoby; plná rozkvete, zapne příznak a zůstane plná i příště. cena = [lehká, střední, těžká].
var plna := false
var _n := 0
var _lije := false
var _l: Label3D
var _ik: Node3D
func setup() -> void:
	m = model("studanka"); m.rotation.y = -.785; solid(Vector3(1.5, .55, 1.5), Vector3(0, .27, 0)); reach = .9; _hladina(0.0)
	_ik = Mats.model("kapka", true); _ik.scale = Vector3.ONE * 1.5; _ik.position = Vector3(0, 1.75, 0) - Kamera.right() * .42; Mats.tint(_ik, Color("4ab4ff")); add_child(_ik); _l = Label3D.new(); _l.font = Hud.font(); _l.font_size = 130; _l.outline_size = 40; _l.pixel_size = .004; _l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _l.outline_modulate = Color(.25, .15, .25); _l.position = Vector3(0, 2.0, 0) + Kamera.right() * .22; add_child(_l); _napis()
func link() -> void: if L.id in Game.save.studny: _hotovo(false)
func _cena() -> int: return p.get("cena", [15, 20, 25])[Game.diff]
func _napis() -> void: _l.text = str(_cena() - _n)
func _hladina(k: float) -> void: var v := part("voda") as Node3D; if v: v.visible = k > .0; v.scale = Vector3(1, lerpf(.1, 1.0, k), 1)
func can_use(q: Hrac) -> bool: return not plna and not _lije and q.held == null
func use(q: Hrac) -> void:
	_lije = true
	while _n < _cena() and Game.save.kapky > 0 and is_instance_valid(q) and u_mne(q, 3.4):
		Game.save.kapky -= 1; _n += 1; L.hud.refresh(); _kapka(q); _napis(); _hladina(float(_n) / _cena()); Zvuk.play("kapka", .8 + .8 * _n / _cena(), -4); await get_tree().create_timer(.09, false).timeout
		if not is_inside_tree(): return
	_lije = false
	if _n >= _cena(): _hotovo(true)
	elif Game.save.kapky <= 0: nope(); L.jiskra_say("studna_2")
func _kapka(q: Hrac) -> void:
	if Game.args.has("bot"): return
	var k := Mats.model("kapka", true); L.add_child(k); var a := q.global_position + Vector3.UP * .9; var b := global_position + Vector3.UP * .5; k.global_position = a; var w := k.create_tween(); w.tween_method(func(f: float): k.global_position = a.lerp(b, f) + Vector3.UP * sin(f * PI) * .9, 0.0, 1.0, .32); w.tween_callback(func(): L.burst(b, Color(.5, .8, 1), 3); k.queue_free())
func _hotovo(fx: bool) -> void:
	plna = true; _n = _cena(); _hladina(1.0); _l.visible = false; _ik.visible = false; var o := Fx.column(.16, .5); add_child(o); o.position = Vector3.UP * .3; flag()
	for i in 11:
		var a := TAU * i / 11.0 + .3; var r := 1.35 + .55 * fmod(i * .618, 1.0); var q := global_position + Vector3(cos(a) * r, 0, sin(a) * r); if not L.is_floor(q.x, q.z) or absf(L.floor_at(q.x, q.z) - global_position.y) > .2: continue
		var t := Mats.model(["trs_kytky", "trs_kytky_2", "trs_jetel"][i % 3], true); L.add_child(t); t.global_position = q; t.rotation.y = a * 2.0; if fx: t.scale = Vector3.ONE * .01; var w := t.create_tween(); w.tween_interval(i * .07); w.tween_property(t, "scale", Vector3.ONE * 1.3, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not fx: return
	if not L.id in Game.save.studny: Game.save.studny.append(L.id)
	Game.store(); L.solved(self, 16.0, false); L.fountain(global_position + Vector3.UP * .8); Zvuk.play("vyreseno"); L.jiskra_say("studna_3")
