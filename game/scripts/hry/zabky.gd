class_name Zabky
extends Hricka
## Házení žabek: plochý kamínek letí nad vodou a pokaždé, když se dotkne hladiny, ho dítě stiskem ve správnou chvíli odrazí dál. Na druhém břehu cinkne o zvon.
## Kamínky leží tady; hází se ve směru +x až k cil = x zvonu. Místo dopadu předem ukazuje kruh, který se stahuje.
var _st := "nic"
var _u := 0.0          # čas od posledního odrazu
var _n := 0
var _kam: Node3D
var _kr: MeshInstance3D
var _ci: MeshInstance3D
var _zv: Node3D
var _od := 0.0
var _hrac: Hrac
var _chce := false
var _proh := 0
var _stopy := []
func _kol() -> int: return Hra.diff(3, 4, 5)
func _doba() -> float: return float(Hra.diff(.95, .82, .70))
func _okno() -> float: return float(Hra.diff(.26, .19, .14)) + minf(_proh, 5) * .03
func setup() -> void:
	reach = .5; m = Node3D.new(); add_child(m)
	for i in 6: var q := _kamen(m); q.position = Vector3([-.22, .2, 0, -.05, .1, 0][i], [.06, .06, .06, .17, .17, .27][i], [.1, .06, -.2, 0, -.06, 0][i]); q.rotation.y = i * 1.1
	_kam = _kamen(self); _kam.visible = false; _kr = kruh_na_zemi(1.0, .09); add_child(_kr); _kr.visible = false; _kr.material_override = Fx.glow_mat(Color(1, .95, .7), 1.0, false)
	_ci = kruh_na_zemi(.42, .07); add_child(_ci); _ci.visible = false; _ci.material_override = _kr.material_override
	_zv = model("zvonek", true); _zv.global_position = Vector3(p.cil, global_position.y, global_position.z); _zv.scale = Vector3.ONE * 1.5
func _kamen(par: Node3D) -> Node3D: var q := MeshInstance3D.new(); var c := SphereMesh.new(); c.radius = .24; c.height = .16; c.radial_segments = 16; c.rings = 8; q.mesh = c; q.material_override = Mats.get_mat("latka", true); Mats.tint(q, Color("8fa3c4")); par.add_child(q); return q
func can_use(q: Hrac) -> bool: return not hotovo and _st == "nic" and q.held == null and on()
func use(q: Hrac) -> void:
	_hrac = q; _st = "leti"; _n = 0; _u = 0.0; _chce = false; _od = global_position.x + .6; q.rig.play("hod", .3); Zvuk.play("hod"); _kam.visible = true; _kr.visible = true; _ci.visible = true
func _krok() -> float: return (float(p.cil) - global_position.x - .6) / (_kol() + 1)
func tick(dt: float) -> void:
	if hotovo or not on(): return
	if not hraji().is_empty() and not L.talking and _st == "nic": uvod("zab_0")
	for s in _stopy.duplicate(): s[1] += dt; s[0].scale = Vector3(1, .3, 1) * (.4 + s[1] * 1.8); if s[1] > .7: s[0].queue_free(); _stopy.erase(s)
	if _st != "leti": return
	_u += dt; var d := _doba() * (.62 if _n == 0 else 1.0); var k := _u / d; var x := _od + _krok() * k; var hl := float(p.get("hladina", -.55)); var y0 := 1.1 if _n == 0 else 0.0; var posl := _n == _kol()
	var y := hl + sin(minf(k, 1.0) * PI) * (.35 if _n == 0 else 1.15 - _n * .09) + y0 * (1.0 - minf(k, 1.0)) + (maxf(k, 0.0) * -(hl - .7) if posl else 0.0)
	_kam.position = Vector3(x - global_position.x, y, 0); _kam.rotation.y += dt * 14.0
	var c := Vector3(_od + _krok() - global_position.x, hl + .05, 0); _kr.position = c; _ci.position = c; _kr.visible = not posl; _ci.visible = not posl; _kr.scale = Vector3(1, .35, 1) * (.42 + maxf(0.0, 1.0 - k) * 1.5)
	if posl:
		if k >= 1.0: _cink()
		return
	if absf(_u - d) < _okno() and _ci.scale.x < 1.2: _ci.scale = Vector3(1.35, .35, 1.35)
	elif absf(_u - d) >= _okno(): _ci.scale = Vector3(1, .35, 1)
	for h in hraji(): if h.vst.ted("stetec") or h.vst.ted("pouzit") and _u > .12 or h.vst.ted("skok"):
		if absf(_u - d) <= _okno(): _chce = true
		else: Zvuk.play("menu_pohyb", .8, -8)
	if _u >= d and (_chce or is_instance_valid(_hrac) and _hrac.um < 0): _odraz()
	elif _u > d + _okno(): _zblunk()
func _vlna() -> void: var q := kruh_na_zemi(.5, .06); add_child(q); q.position = Vector3(_od - global_position.x, float(p.get("hladina", -.55)) + .05, 0); q.material_override = Fx.glow_mat(Color(.8, .95, 1), .9, false); _stopy.append([q, 0.0])
func _odraz() -> void:
	_od += _krok(); _n += 1; _u = 0.0; _chce = false; _vlna(); Zvuk.play("kapka", .9 + _n * .12); Zvuk.play("zvonek_%d" % mini(6, _n + 1), 1.0, -4); L.burst(Vector3(_od, global_position.y - .4, global_position.z), Color(.7, .9, 1), 10)
func _zblunk() -> void:
	_od += _krok(); _vlna(); _st = "cekej"; _proh += 1; _kr.visible = false; _ci.visible = false; Zvuk.play("kapka", .55, 3); L.burst(Vector3(_od, global_position.y - .4, global_position.z), Color(.6, .8, 1), 16); var w := create_tween(); w.tween_property(_kam, "position:y", -1.6, .5); w.tween_callback(func(): _kam.visible = false; _st = "nic"); if _proh % 3 == 1: zvolej("zab_ne")
func _cink() -> void:
	_kam.visible = false; Zvuk.play("zvonek_6", 1.1, 3); var w := create_tween(); for i in 6: w.tween_property(_zv, "rotation:z", .4 * (1 if i % 2 else -1) * (1.0 - i * .14), .1)
	w.tween_property(_zv, "rotation:z", 0.0, .1); vyhra(_zv.global_position)
func vodit() -> Dictionary: return {"v": self, "u": "pouzit", "tx": "hodit kamínek"} if _st == "nic" else {"v": self, "u": "stetec", "tx": "mávnout, když se kruhy potkají"}
func resit(b: Bot) -> void:
	await b.until(func(): return _rek, 20.0, "žabky"); var od := t
	while not hotovo and b.fail == "" and t - od < 60.0:
		if _st == "nic": await b.go(global_position.x - 1.1, global_position.z, .3); await b.use(global_position.x, global_position.z)
		elif _st == "leti" and _n < _kol() and absf(_u - _doba() * (.62 if _n == 0 else 1.0)) < .06: Input.action_press("stetec"); await b.tick(); await b.tick(); Input.action_release("stetec"); await b.tick()
		else: await b.tick()
	await b.flag(id)
