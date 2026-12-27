class_name Velryba
extends Plosina
## Velryba ze slova RYBA → VELRYBA. Prorazí led, počká, až na ni děti nastoupí, převeze je a gejzírem je vyfoukne na břeh.
## kdyz = kdy se vynoří, kam = [x, z] konec plavby (střed hřbetu), breh = [x, z] kam gejzír hráče dopraví, vety = [[podíl cesty, věta], ...].
var tu := false
var _pl := false
var _hot := false
var _ces := 0.0
var _z: Vector3
var _k: Vector3
var _nas := 0.0
var _rec := 0
var _kry: Node3D
var _oc: Node3D
var _pv := []
var _stopa := 0.0
func setup() -> void:
	m = Node3D.new(); add_child(m); var q := Mats.model("velryba", true); m.add_child(q); _oc = q.find_child("ocas", true, false); _pv = [q.find_child("ploutev_l", true, false), q.find_child("ploutev_p", true, false)]
	_s = Vector3(4.8, .3, 2.6); _b = AnimatableBody3D.new(); _b.collision_layer = 0; _b.collision_mask = 0; _b.sync_to_physics = false; var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = _s; c.shape = bs; c.position.y = -_s.y * .5; _b.add_child(c); add_child(_b)
	_z = global_position; _k = Vector3(p.kam[0], _z.y, p.kam[1]); m.position.y = -6.0; m.visible = false; reach = 2.4; enabled = false
	_kry = Mats.model("ledove_kry", true); L.ter.add_child(_kry); _kry.position = _z + Vector3.DOWN * 1.0; _kry.scale = Vector3(1.1, .5, 1.1); _kry.visible = false
## Kde si má Jiskra sednout, když na velrybu ještě nikdo nenastoupil.
func vodit() -> Dictionary: return {"v": self, "tx": "nastoupit"}
func _vyskoc() -> void:
	tu = true; m.visible = true; L.scena(_z + Vector3.UP); L.zoom = 27.0; Zvuk.play("led_taje", .6); await L.cekej(.5); L.cam.shake = .6; Zvuk.play("rozliti", .6); _strik(_z, 2.0); _kry.visible = true
	var t := create_tween(); t.tween_property(m, "position:y", .55, L.dl(.8)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_property(m, "position:y", 0.0, L.dl(.9)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); await t.finished
	_b.collision_layer = 1; enabled = true; await L.rekni("ve_3"); L.konec_sceny()
func _strik(w: Vector3, k: float) -> void: L.burst(w + Vector3.DOWN * .6, Color(.8, .95, 1), int(26 * k), "kapka"); L.burst(w + Vector3.DOWN * .4, Color.WHITE, int(14 * k), "para")
func tick(dt: float) -> void:
	if not tu:
		if on() and not L.talking: _vyskoc()
		return
	if _oc: _oc.rotation.z = sin(t * (3.4 if _pl and not _hot else 1.6)) * .28
	for i in 2: if _pv[i]: _pv[i].rotation.x = sin(t * 2.2 + i * PI) * .22
	if _hot or not enabled: return
	var js := L.hraci.filter(jede); _dip = lerpf(_dip, .06 if js else 0.0, .15); m.position.y = -_dip + sin(t * 1.5) * .04
	if not _pl:
		_nas = _nas + dt if js else 0.0
		if js.size() == L.hraci.size() and _nas > .5 or _nas > 3.5: _vypluj(js)
		return
	var d := _z.distance_to(_k); var o := global_position; var u := smoothstep(0.0, .08, _ces) * .8 + .2; if _ces > .9: u = clampf((1.0 - _ces) * 10.0, .25, 1.0)
	_ces = minf(1.0, _ces + dt * float(p.get("rychlost", 3.0)) * u / d); global_position = _z.lerp(_k, _ces); for h in L.hraci: if h in js or jede(h): h.global_position += global_position - o
	_stopa -= dt; if _stopa <= 0.0: _stopa = .16; L.burst(global_position + Vector3(4.0, -.7, randf_range(-1.6, 1.6)), Color(.85, .96, 1), 3); L.burst(global_position + Vector3(-3.6, -.7, randf_range(-1.2, 1.2)), Color.WHITE, 2, "para")
	var ve: Array = p.get("vety", [])
	if _rec < ve.size() and _ces >= ve[_rec][0] and L.ticho():
		var k: String = ve[_rec][1]; _rec += 1
		if Zvuk.who(k) == "vypravec": L.hud.pas(k, Zvuk.say(k))
		else: L.jiskra_say(k)
	if _ces >= 1.0: _gejzir()
## Kdo nestihl nastoupit, toho velryba hodí na hřbet ocasem.
func _vypluj(js: Array) -> void:
	_pl = true; var ky := _kry.create_tween().set_parallel(); ky.tween_property(_kry, "position:y", _kry.position.y - 2.6, 1.6).set_trans(Tween.TRANS_SINE); ky.tween_property(_kry, "scale", Vector3(1.6, .4, 1.6), 1.6); ky.chain().tween_callback(func(): _kry.visible = false); Zvuk.play("netopyr", .35, -2); var i := 0
	for h in L.hraci: if not h in js: h.global_position = global_position + Vector3(-1.0 + i * .8, .05, .4); h.velocity = Vector3.ZERO; i += 1; L.burst(h.global_position + Vector3.UP * .5, Color(.8, .95, 1), 12)
func _gejzir() -> void:
	_hot = true; L.scena(global_position + Vector3(2.0, 2.0, 0)); L.zoom = 27.0; await L.cekej(.3); m.create_tween().tween_property(m, "position:y", -.35, L.dl(.3)); await L.cekej(.35); m.create_tween().tween_property(m, "position:y", .1, L.dl(.2)); Zvuk.play("rozliti", .8); Zvuk.play("skok_houba", .8); L.cam.shake = .4
	var sl := Fx.column(.55, .1); L.add_child(sl); sl.global_position = global_position + Vector3(1.7, 0, 0); var a := []; for h in L.hraci: a.append(h.global_position)
	var g := Vector3(p.breh[0], L.floor_at(p.breh[0], p.breh[1]), p.breh[1]); var tw := create_tween(); tw.tween_method(func(k: float): _let(k, a, g, sl), 0.0, 1.0, L.dl(1.5)); await tw.finished
	for h in L.hraci: h.velocity = Vector3.ZERO; h.safe = h.global_position; h.rig.squash(-.35)
	Zvuk.play("dopad"); L.dust(g, 12); sl.queue_free(); _b.collision_layer = 0; flag(); L.solved(self, 14.0, false); await L.rekni("ve_6"); L.konec_sceny(); _potop()
func _let(k: float, a: Array, g: Vector3, sl: Node3D) -> void:
	for i in L.hraci.size(): var h: Hrac = L.hraci[i]; var c := g + Vector3(0, 0, (i - (L.hraci.size() - 1) * .5) * .9); h.global_position = a[i].lerp(c, k) + Vector3.UP * sin(k * PI) * 3.4; h.velocity = Vector3.ZERO; h.rig.rotation.y = PI * .5
	Fx.set_column(sl, .55, maxf(.1, sin(minf(k * 1.6, 1.0) * PI) * 5.0))
## Naposledy zamává ocasem a ponoří se.
func _potop() -> void:
	var t2 := create_tween().set_parallel(); t2.tween_property(m, "rotation:z", -.35, 1.1).set_delay(.6); t2.tween_property(m, "position:y", -7.0, 2.0).set_delay(.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await t2.finished; _strik(global_position, 1.4); Zvuk.play("rozliti", .6, -4); m.visible = false; enabled = false
