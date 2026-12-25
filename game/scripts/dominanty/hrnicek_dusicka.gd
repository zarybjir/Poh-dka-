class_name HrnicekDusicka
extends Vec
## Vodníkův hrneček s pokličkou: uvnitř bliká dušička. Poklička občas poskočí a dušička vykoukne; po souboji (p.kdy) vyletí ven.
var _sv: OmniLight3D
var _du: Node3D
var _z := 0.0
var _hop := 0.0
var _dalsi := 0.0
var _ven := false
var _s := 1.0
var _py := 0.0
func setup() -> void:
	_s = p.get("meritko", 1.0); m = model("hrnicek", true); m.scale = Vector3.ONE * _s; m.rotation = Vector3(p.get("naklon", 0.0), deg_to_rad(p.get("rot", -45.0)), 0); _z = position.x * 1.7; _dalsi = 1.5 + fposmod(_z, 3.0); _py = part("poklicka").position.y
	_du = Mats.model("dusicka", true); add_child(_du); _du.scale = Vector3.ONE * 1.5 * _s; _du.rotation.y = deg_to_rad(-45.0); _du.visible = false; Mats.glow(_du, .15)
	if p.get("svetlo", true): _sv = OmniLight3D.new(); _sv.light_color = Color(1, .78, .38); _sv.omni_range = 5.5 * _s; _sv.position = Vector3(0, 2.75 * _s, 0) - Kamera.up_dir() * 2.3 * _s; add_child(_sv)
func tick(dt: float) -> void:
	var d: float = (L.cam.target - global_position).length(); if _sv: _sv.visible = d < 24.0
	if d > 45.0: return
	var b := .62 + .22 * sin(t * 3.1 + _z) + .16 * sin(t * 11.0 + _z * 2.0) * sin(t * 2.3); var po := part("poklicka"); Mats.glow(part("svetlo"), -.35 + .35 * b); if _sv: _sv.light_energy = .4 if _ven else .6 + 1.1 * b + 1.4 * _hop
	if _ven: return
	if p.has("kdy") and L.get_flag(p.kdy) and L.time > 1.0: _ven = true; _pust(); return
	_dalsi -= dt; if _dalsi < 0: _dalsi = randf_range(3.5, 7.0); _poskoc()
	po.position.y = _py + .07 + .02 * sin(t * 13.0 + _z) * b + _hop * .75; po.rotation = Vector3(.03 * sin(t * 9.0 + _z) - _hop * .34, 0, .025 * sin(t * 7.0) + _hop * .10)
	_du.visible = _hop > .12; _du.position = Vector3(0, (2.15 + _hop * .42) * _s, 0) - Kamera.up_dir() * 1.0 * _s
func _poskoc() -> void:
	if d_() < 13.0: Zvuk.play("zvonek_%d" % (1 + randi() % 5), 1.7, -14)
	var w := create_tween(); w.tween_property(self, "_hop", 1.0, .16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK); w.tween_interval(randf_range(.5, 1.1)); w.tween_property(self, "_hop", 0.0, .45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
func d_() -> float: return (L.cam.target - global_position).length()
## Poklička se odklopí a dušičky odletí domů.
func _pust() -> void:
	var po := part("poklicka"); _du.visible = false; var w := create_tween().set_parallel(); w.tween_property(po, "position:y", _py + 1.5, .35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK); w.tween_property(po, "rotation:x", -1.15, .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); w.chain().tween_property(po, "position", Vector3(0, _py - .1, -1.75), .5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	L.burst(global_position + Vector3(0, 3.0 * _s, 0), Color(.7, .95, 1), 18, "hvezda"); if d_() < 24.0: Zvuk.play("zvonek_3", 1.3, -4)
	for i in 3:
		var q := Mats.model("dusicka", true); L.add_child(q); q.rotation.y = deg_to_rad(-45.0); Mats.glow(q, .5); var c := global_position + Vector3(0, 2.4 * _s, 0); var k := randf() * TAU; q.visible = false; var ci := pl().global_position
		var x := q.create_tween(); x.tween_interval(.3 + i * .45); x.tween_callback(func(): q.visible = true)
		x.tween_method(func(v: float) -> void: var o := c.lerp(ci, smoothstep(.1, .55, v) * .8); var a := k + v * 9.0; q.global_position = o + Vector3(cos(a) * (.5 + v * 1.6), 1.2 + v * 1.4 + 9.0 * maxf(0.0, v - .72) ** 1.5 * 4.0, sin(a) * (.5 + v * 1.6)); q.scale = Vector3.ONE * lerpf(.4, 1.25, minf(1.0, v * 5.0)) * (1.0 + .06 * sin(v * 60.0)), 0.0, 1.0, 7.5)
		x.tween_callback(q.queue_free)
