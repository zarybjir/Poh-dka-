class_name SlepaBaba
extends Hricka
## Slepá bába: Perníček má zavázané oči a jde rovně za posledním zvukem (dupnutí po skoku, mávnutí štětcem). Děti ho kolem kaluží polevy dovedou domů.
## start, domu [x,z], kaluze [[x0,z0,x1,z1],...], cesta = body, přes které ho dovede automat a na nejlehčí obtížnosti nápověda.
var rig: Rig
var _kam := Vector3.ZERO
var _jde := false
var _stop := 0.0
var _odkud := Vector3.ZERO  # kam se vrátí z polevy
var _nad := {}              # kdo je ve vzduchu
var _mav := {}
var _vlna: MeshInstance3D
var _vl := 9.0
var _ticho := 0.0
var _q := Vector3.ZERO
var _mm := {}               # koho už chytil, toho chvíli nechá
var _oci: MeshInstance3D
func setup() -> void:
	enabled = false; rig = Rig.new("pernicek"); add_child(rig); Mats.pruhledna(rig); rig.scale = Vector3.ONE * 1.45; _q = Vector3(p.start[0], global_position.y, p.start[1]); _odkud = _q; rig.global_position = _q; rig.rotation.y = -.785; L.herci["pernicek"] = rig
	var r := RandomNumberGenerator.new(); r.seed = 5
	for a in p.kaluze:
		var x: float = a[2] - a[0]; var z: float = a[3] - a[1]; var n := int(maxf(x, z) * 1.6)
		for i in n:      # kaluž z překrývajících se kapek polevy
			var s := CylinderMesh.new(); s.top_radius = r.randf_range(.75, .95) * minf(x, z) * .5; s.bottom_radius = s.top_radius * 1.06; s.height = .09; s.radial_segments = 20; var o := MeshInstance3D.new(); o.mesh = s; o.material_override = Mats.get_mat("lesk.glazura", true); Mats.tint(o, Color("ff8fc0")); add_child(o)
			var k := (i + .5) / n; o.position = Vector3(a[0] + (x * k if x > z else x * r.randf_range(.42, .58)) - global_position.x, .035 + .004 * (i % 3), a[1] + (z * k if z >= x else z * r.randf_range(.42, .58)) - global_position.z)
	_oci = MeshInstance3D.new(); _oci.mesh = _paska(.206, .104, .135); _oci.material_override = Mats.get_mat("latka", true); Mats.tint(_oci, Color("3f6fd0")); (rig.n.get("hlava", rig) as Node3D).add_child(_oci); _oci.position = Vector3(0, .202, 0)
	var uz := MeshInstance3D.new(); var ku := SphereMesh.new(); ku.radius = .034; ku.height = .06; ku.radial_segments = 12; ku.rings = 6; uz.mesh = ku; uz.material_override = _oci.material_override; Mats.tint(uz, Color("3f6fd0")); uz.position = Vector3(0, 0, -.125); _oci.add_child(uz)
	for i in [-1, 1]: var u := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.055, .17, .014); u.mesh = b; u.material_override = _oci.material_override; Mats.tint(u, Color("3f6fd0")); u.position = Vector3(.045 * i, -.08, -.135); u.rotation = Vector3(.25, 0, .42 * i); _oci.add_child(u)
	_vlna = kruh_na_zemi(1.0, .09); add_child(_vlna); _vlna.top_level = true; _vlna.visible = false; _vlna.material_override = Fx.glow_mat(Color(1, .92, .5), 1.0, false)
	var c := kruh_na_zemi(.95, .14); add_child(c); c.position = Vector3(p.domu[0] - global_position.x, .06, p.domu[1] - global_position.z); c.material_override = Fx.glow_mat(Color(1, .8, .3), 1.0, false)
## Látková páska kolem ploché hlavy: zaoblený obdélník a × b, výška v.
func _paska(a: float, b: float, v: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 40; var r := []
	for i in n + 1: var u := TAU * i / n; var c := cos(u); var s := sin(u); r.append(Vector3(signf(c) * pow(absf(c), .62) * a, 0, signf(s) * pow(absf(s), .62) * b))
	for i in n:
		for q in [[0, -1], [1, -1], [1, 1], [0, -1], [1, 1], [0, 1], [1, 1], [1, -1], [0, -1], [0, 1], [1, 1], [0, -1]]: var k: Vector3 = r[i + q[0]]; st.set_normal(Vector3(k.x / (a * a), 0, k.z / (b * b)).normalized()); st.set_color(Color.WHITE); st.set_uv(Vector2(float(i + q[0]) / n * 4.0, q[1] * .5 + .5)); st.add_vertex(k + Vector3.UP * q[1] * v * .5)
	return st.commit()
func zvuk(q: Vector3) -> void:
	_kam = Vector3(q.x, _q.y, q.z); _jde = true; _ticho = 0.0; _vl = 0.0; _vlna.global_position = Vector3(q.x, L.base_y(q.x, q.z) + .08, q.z); _vlna.visible = true; rig.squash(.2)
func tick(dt: float) -> void:
	_vl += dt; if _vlna.visible: _vlna.scale = Vector3(1, .35, 1) * (.4 + _vl * 5.0); if _vl > .5: _vlna.visible = false
	if hotovo or not on(): return
	var hr := hraji(); if hr.is_empty() or L.talking: rig.speed = 0.0; return
	if not _rek:
		if not hr.any(func(h): return h.global_position.distance_to(_q) < 6.0): return
		_rek = true; L.talk(["bab_1", "bab_0"], rig); rec = "bab_0"; L.rada("bab_0", id); return
	for h in hr:
		var n: bool = h.is_on_floor(); if n and _nad.get(h, false): zvuk(h.global_position); Zvuk.play("dopad", .9)
		_nad[h] = not n; var s: bool = h._swing > 0; if s and not _mav.get(h, false): zvuk(h.global_position)
		_mav[h] = s
		if h.um < 0 and n and Vector2(h.velocity.x, h.velocity.z).length() > .5 and _q.distance_to(h.global_position) > 1.3 and fmod(t, 1.3) < dt: zvuk(h.global_position)      # nejmenším stačí chodit, slyší jejich kroky
	_stop -= dt; if _stop > 0.0: rig.speed = 0.0; return
	_ticho += dt; var d := _kam - _q; d.y = 0
	if _jde and d.length() > .12:
		var v := d.normalized(); _q += v * minf(d.length(), dt * float(Hra.diff(2.3, 2.6, 3.0))); rig.speed = .75; rig.rotation.y = lerp_angle(rig.rotation.y, atan2(v.x, v.z), .12); rig.look = Vector3(0, sin(t * 3.0) * .3, 0)
	elif _jde: _jde = false; rig.speed = 0.0; _odkud = _q; if Vector2(_q.x - p.domu[0], _q.z - p.domu[1]).length() < 1.5: _doma(); return
	else:
		rig.speed = 0.0; rig.rotation.y += sin(t * 1.7) * dt * .8; if _ticho > 9.0: _ticho = 0.0; zvolej("bab_kde")
	rig.global_position = _q
	if Vector2(_q.x - p.domu[0], _q.z - p.domu[1]).length() < .8: _doma(); return
	if p.kaluze.any(func(a): return _q.x > a[0] and _q.x < a[2] and _q.z > a[1] and _q.z < a[3]):
		_jde = false; _stop = 1.3; Zvuk.play("namoceni", .8); L.burst(_q + Vector3.UP * .3, Color("ff8fc0"), 18); rig.play("au", .5); rig.squash(-.4); zvolej("bab_fuj"); var a := _q; _q = Vector3(p.start[0], _q.y, p.start[1]) if Game.diff == 2 else _odkud
		var b := _q; var tw := create_tween(); tw.tween_interval(.45); tw.tween_method(func(k: float): rig.global_position = a.lerp(b, k) + Vector3.UP * sin(k * PI) * 1.2, 0.0, 1.0, .6); return
	if _jde: for h in hr: if t > float(_mm.get(h, -9.0)) and Vector2(h.global_position.x - _q.x, h.global_position.z - _q.z).length() < .95 and h.is_on_floor(): _mam(h); return
## Chytil je: obejme je, zasměje se a hraje se dál.
func _mam(h: Hrac) -> void:
	_mm[h] = t + 5.0; _stop = 1.4; rig.play("jasa", .8); rig.squash(.35); h.rig.squash(.35); h.rig.play("jasa", .6); L.burst(_q + Vector3.UP * 1.2, Color(1, .6, .7), 14, "hvezda"); Zvuk.play("srdicko"); zvolej("bab_mam"); var d := h.global_position - _q; d.y = 0; h.velocity += (d.normalized() if d.length() > .1 else Kamera.right()) * 6.0; h._busy = maxf(h._busy, .25)
func _doma() -> void:
	hotovo = true; rig.speed = 0.0; rig.global_position = _q; rig.pose = "jasa"; create_tween().tween_property(_oci, "position:y", _oci.position.y + 1.6, .5); create_tween().tween_property(_oci, "scale", Vector3.ONE * .02, .5); hotovo = false; vyhra(_q); await get_tree().create_timer(.6, false).timeout; await L.talk(["bab_2"], rig); if is_instance_valid(rig): rig.pose = "stoj"
func vodit() -> Dictionary:
	if not _rek: return {"v": self}
	var i := 0; var d := 1e9; for j in p.cesta.size(): var e := Vector2(p.cesta[j][0] - _q.x, p.cesta[j][1] - _q.z).length(); if e < d: d = e; i = j
	var g: Array = p.cesta[mini(i + 1, p.cesta.size() - 1)]; return {"v": self, "o": Vector3(g[0] - global_position.x, 0, g[1] - global_position.z), "u": "skok", "tx": "dupnout tady"}
func resit(b: Bot) -> void:
	await b.until(func(): return _rek and not L.talking, 20.0, "bába")
	for q in p.cesta:
		if hotovo or b.fail != "": break
		var o := Vector3(q[0], 0, q[1])
		if b.p().um < 0: await b.go(q[0], q[1], .4); await b.until(func(): return hotovo or _stop <= 0.0 and Vector2(_q.x - q[0], _q.z - q[1]).length() < 1.5, 16.0, "Perníček dojde za nejmenším"); continue
		for i in 3:
			await b.go(q[0], q[1], .3); await b.jump(q[0], q[1], .5); await b.go(q[2][0], q[2][1], .4); await b.until(func(): return hotovo or not _jde and _stop <= 0.0, 14.0, "Perníček dojde"); await b.wait(.2)
			if hotovo or o.distance_to(Vector3(_q.x, 0, _q.z)) < 1.2: break
		if o.distance_to(Vector3(_q.x, 0, _q.z)) > 1.6 and not hotovo: b.bad("Perníček nedošel na %s, je na %s" % [o, _q])
	await b.flag(id)
