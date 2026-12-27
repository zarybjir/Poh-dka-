class_name Opicky
extends Hricka
## „Na opičky“ se stínem: hráčův stín se na osvětlené skále osamostatní, předvede pohyby a dítě je po něm tělem zopakuje (skok, dřep, mávnutí).
## Počítají se pohyby toho, kdo stojí v kruhu světla. kruh [x,z] = kde stát.
const POH := ["skok", "drep", "stetec"]
var _s: Rig
var _w: Node3D
var _y := 0.0
var _vy := 0.0
var _dr := 0.0
var _rada_ := []
var _i := 0
var _kolo := 0
var _st := "nic"
var _t := 0.0
var _byl := {}
var _kr: MeshInstance3D
var _hv := []
var _pl: MeshInstance3D
var _bl := 0.0
func setup() -> void:
	enabled = false; _w = Node3D.new(); add_child(_w); _w.rotation.y = -.785; _w.scale = Vector3.ONE * .84; var c := CylinderMesh.new(); c.top_radius = 2.15; c.bottom_radius = 2.15; c.height = .04; c.radial_segments = 40; _pl = MeshInstance3D.new(); _pl.mesh = c; _pl.rotation.x = PI / 2; _pl.position.y = 1.9; _pl.material_override = Fx.glow_mat(Color(1, .84, .5), .9, false); _pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _w.add_child(_pl)
	var o := Node3D.new(); o.position = Vector3(0, .35, .1); o.scale = Vector3(2.3, 2.3, .06); _w.add_child(o); _s = Rig.new(L.player.kdo); o.add_child(_s); var br := Mats.model("stetec", true); br.rotation.x = 1.6; (_s.n.dlan_p if _s.n.has("dlan_p") else _s).add_child(br); var tm := Fx.plna(Color(.09, .05, .16))
	for q in _s.find_children("*", "MeshInstance3D", true, false):
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var mt := q.get_active_material(0) as ShaderMaterial if q.mesh and q.mesh.get_surface_count() > 0 else null
		if mt and mt.shader.resource_path.get_file() in ["vlna.gdshader", "model.gdshader", "lesk.gdshader"]: q.material_override = tm
		elif mt and mt.shader.resource_path.get_file() == "guma.gdshader": q.set_instance_shader_parameter("b0", Color(.004, .002, .01)); q.set_instance_shader_parameter("b1", Color(.004, .002, .01))
		else: q.visible = false
	if _s.mek and _s.mek.sala: _s.mek.sala.queue_free(); _s.mek.sala = null      # vlaje ve světě, na plochém stínu by trčela
	_kr = kruh_na_zemi(1.15, .16); add_child(_kr); _kr.position = Vector3(p.kruh[0] - global_position.x, .07, p.kruh[1] - global_position.z); _kr.material_override = Fx.glow_mat(Color(1, .84, .5), 1.0, false)
	for i in _kol(): var h := model("tvar_hvezda", true, _w); h.scale = Vector3.ONE * .6; h.position = Vector3((i - (_kol() - 1) * .5) * .85, .3, .55); Mats.tint(h, Color(.40, .36, .52)); _hv.append(h)
func _kol() -> int: return 3
func _hrac() -> Hrac:
	for h in L.pesi(): if not h.dead and Vector2(h.global_position.x - p.kruh[0], h.global_position.z - p.kruh[1]).length() < 1.25: return h
	return null
func _stin(k: String) -> void:
	_bl = 1.0
	match k:
		"skok": _vy = 5.2; _s.squash(-.25); Zvuk.play("skok", .85)
		"drep": _dr = .5; _s.squash(.3); Zvuk.play("drep", .8, 3)
		"stetec": _s.play("mavnuti", .4); Zvuk.play("stetec", .8)
func _nova() -> void:
	var n: int = int(Hra.diff(1, 2, 3)) + _kolo; _rada_.clear()
	for i in n:
		var a := POH.duplicate(); if i > 1 and _rada_[i - 1] == _rada_[i - 2]: a.erase(_rada_[i - 1])
		_rada_.append(a[randi() % a.size()])
	_ukaz()
func _ukaz() -> void: _st = "ukaz"; _i = 0; _t = .9
func tick(dt: float) -> void:
	_vy -= 15.0 * dt; _y = maxf(0.0, _y + _vy * dt); if _y <= 0.0: _vy = 0.0
	_dr -= dt; _s.position.y = _y; _s.pose = "skok" if _y > .02 and _vy > 0 else "pad" if _y > .02 else "drep" if _dr > 0.0 else "stoj"; _bl = maxf(0.0, _bl - dt * 2.5); _pl.scale = Vector3.ONE * (1.0 + .04 * _bl)
	if hotovo or not on(): return
	if hraji().is_empty() or L.talking: return
	var h := _hrac(); var u := {}
	if h:      # co hráč právě udělal
		u = {"skok": not h.is_on_floor() and h.velocity.y > 2.0, "drep": h.crouch and h.is_on_floor(), "stetec": h._swing > 0}
	if not _rek:
		if L.ticho(): uvod("opic_0")
		return
	match _st:
		"nic":
			if h: _nova()
			elif _s.speed == 0.0 and fmod(t, 2.6) < dt: _s.play("mavnuti", .6)
		"ukaz":
			_t -= dt
			if _t <= 0.0:
				if _i < _rada_.size(): _stin(_rada_[_i]); _i += 1; _t = float(Hra.diff(1.0, .85, .7))
				else: _st = "ty"; _i = 0; _t = 9.0; _byl = u.duplicate(); Zvuk.play("zvonek_5"); L.burst(_kr.global_position + Vector3.UP * .4, Color(1, .85, .5), 10, "hvezda"); if _kolo == 0: zvolej("opic_ty")
		"ty":
			_t -= dt; _kr.scale = Vector3(1, .35, 1) * (1.0 + .08 * sin(t * 7.0))
			for k in u:
				if u[k] and not _byl.get(k, false):
					_stin(k); _t = 9.0
					if k == _rada_[_i] or h.um < 0: _i += 1; Zvuk.play("spravne", .9 + _i * .1, -3); L.burst(h.global_position + Vector3.UP, Color(1, .85, .4), 8, "hvezda")
					else: _byl = u; _st = "cekej"; _spatne(); return
					if _i >= _rada_.size(): _st = "cekej"; _dobre(); return
			_byl = u; if _t <= 0.0: _ukaz()
func _dobre() -> void:
	var q: Node3D = _hv[_kolo]; Mats.tint(q, Color(1, .82, .25)); Mats.glow(q, .5); _kolo += 1; Zvuk.play("vyreseno", .9 + .1 * _kolo); await get_tree().create_timer(.2 if Game.test else 1.1, false).timeout
	if _kolo >= _kol(): vyhra(global_position + Vector3.UP); zvolej("opic_2"); create_tween().tween_property(_s.get_parent(), "scale", Vector3(.3, .3, .06), 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); return
	_nova()
func _spatne() -> void:
	Zvuk.play("spatna_barva"); L.wrong(self); _s.squash(.4); zvolej("opic_ne"); await get_tree().create_timer(.2 if Game.test else 1.8, false).timeout; _ukaz()
func vodit() -> Dictionary:
	var o := Vector3(p.kruh[0] - global_position.x, 0, p.kruh[1] - global_position.z)
	if _hrac() == null: return {"v": self, "o": o, "tx": "stoupnout si do kruhu"}
	return {"v": self, "o": o, "u": _rada_[_i], "tx": "zopakovat"} if _st == "ty" and _i < _rada_.size() else {"v": self, "o": o, "tx": "dívat se na stín"}
func resit(b: Bot) -> void:
	await b.go(p.kruh[0], p.kruh[1], .3); await b.until(func(): return _rek, 15.0, "stín"); var od := t
	while not hotovo and b.fail == "" and t - od < 90.0:
		if _st != "ty" or _i >= _rada_.size(): await b.tick(); continue
		var k: String = _rada_[_i]; await b.until(func(): return b.p().is_on_floor() and b.p()._swing <= 0 and not b.p().crouch, 3.0); if _st != "ty": continue
		match k:
			"skok": await b.tap("skok")
			"drep": await b.crouch(true); await b.crouch(false)
			"stetec": await b.tap("stetec")
		await b.wait(.35)
	await b.flag(id)
