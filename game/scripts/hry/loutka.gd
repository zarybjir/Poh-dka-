class_name Loutka
extends Hricka
## Loutkové divadlo: loutka na nitkách dělá všechno po hráči, který stojí před jevištěm. Chodí jako on, skáče jako on. Doveď ji na hvězdu.
## jeviste [x0,z0,x1,z1], start [x,z], hvezda [x,z], ploty / kaluze = [[x0,z0,x1,z1],...], zrcadlo = chodí obráceně (nejvyšší obtížnost).
const PLOT := .5       # musí jít uložit přesně, porovnává se s výškou loutky
var rig: Rig
var nit: Nitky
var _kdo: Hrac
var _q := Vector3.ZERO      # místo loutky na jevišti
var _vy := 0.0
var _hv: Node3D
var _pad := 0.0
var _rekl := false
func _mi(a: Array, y: float, v: float, c: Color, mt := "drevo") -> MeshInstance3D:
	var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(a[2] - a[0], v, a[3] - a[1]); q.mesh = b; q.material_override = Mats.get_mat(mt, true); Mats.tint(q, c); add_child(q); q.position = Vector3((a[0] + a[2]) * .5 - global_position.x, y + v * .5, (a[1] + a[3]) * .5 - global_position.z); return q
func setup() -> void:
	enabled = false; var j: Array = p.jeviste; _mi(j, 0.0, .16, Color("b9794a")); solid(Vector3(j[2] - j[0], 3.0, j[3] - j[1]), Vector3((j[0] + j[2]) * .5 - global_position.x, 1.5, (j[1] + j[3]) * .5 - global_position.z))
	# opona vzadu a po straně, skládaná
	for i in 14: var k := float(i) / 13.0; var o := _mi([0, 0, .62, .3], .1, 2.5, Color("b3263a") if i % 2 else Color("8f1a30"), "latka"); o.position = Vector3(lerpf(j[0], j[2], k) - global_position.x, 1.35, j[1] - .12 + .08 * (i % 2) - global_position.z)
	for i in 7: var o := _mi([0, 0, .3, .62], .1, 2.5, Color("b3263a") if i % 2 else Color("8f1a30"), "latka"); o.position = Vector3(j[2] + .12 - .08 * (i % 2) - global_position.x, 1.35, lerpf(j[1], j[3], i / 6.0) - global_position.z)
	_mi([j[0] - .3, j[1] - .3, j[2] + .3, j[1] - .1], 2.5, .3, Color("ffc94a")); _mi([j[2] + .1, j[1] - .3, j[2] + .3, j[3]], 2.5, .3, Color("ffc94a"))
	for a in p.ploty: _mi(a, .16, PLOT, Color("4aa3c8"))
	for a in p.kaluze: _mi(a, .13, .06, Color(.10, .06, .20), "lesk.inkoust")
	_hv = model("tvar_hvezda", true); _hv.position = Vector3(p.hvezda[0], .75, p.hvezda[1]) - Vector3(global_position.x, 0, global_position.z); Mats.tint(_hv, Color(1, .82, .25)); Mats.glow(_hv, .5)
	rig = Rig.new(L.player.kdo); add_child(rig); rig.scale = Vector3.ONE * .95; Mats.flash(rig, Color(.80, .60, .42, .55)); nit = Nitky.na(self, rig, 3, 9.0, 1.0); rig.set_meta("nitky", true); _zpet(); L.herci["loutka"] = rig
func _zpet() -> void: _q = Vector3(p.start[0], 1.6, p.start[1]); _vy = 0.0
func _zem() -> bool: return _vy <= 0.0 and (_q.y < .01 or absf(_q.y - PLOT) < .005)
func _plot() -> bool: return p.ploty.any(func(a): return _v(a, .22))
func _v(a: Array, r := 0.0) -> bool: return _q.x > a[0] - r and _q.x < a[2] + r and _q.z > a[1] - r and _q.z < a[3] + r
func tick(dt: float) -> void:
	_hv.rotation.y = -.785 + sin(t * 1.5) * .5; _hv.position.y = .75 + sin(t * 2.2) * .07
	if hotovo: return
	var hr := hraji()
	if hr.is_empty() or L.talking or not on(): _kdo = null
	else:      # loutka poslouchá toho, kdo je u jeviště nejblíž, starší mají přednost před nejmenšími
		var s := hr.filter(func(h): return not h.maly()); if s.is_empty(): s = hr
		s.sort_custom(func(a, b): return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
		if not _kdo in s or _kdo.global_position.distance_to(global_position) > s[0].global_position.distance_to(global_position) + 1.5: _kdo = s[0]
	if _kdo and not _rekl and L.ticho(): _rekl = true; L.hud.pas("lout_1", Zvuk.say("lout_1"))
	elif _kdo and _rekl: uvod("lout_2")
	var vx := Vector3.ZERO
	if _pad > 0.0:
		_pad -= dt; if _pad <= 0.0: _zpet(); Zvuk.play("nitka", 1.2)
	elif _kdo:
		vx = Vector3(_kdo.velocity.x, 0, _kdo.velocity.z).limit_length(5.0); if p.get("zrcadlo", false): vx = -vx
		if _kdo.velocity.y > 4.0 and _zem() and not _kdo.is_on_floor(): _vy = 7.2; rig.squash(-.2); Zvuk.play("skok", 1.3, -4)
	var o := _q; var j: Array = p.jeviste; _vy -= 19.0 * dt; _q.y += _vy * dt; var dno := PLOT if _plot() and o.y >= PLOT - .001 else 0.0; if _q.y < dno: _q.y = dno; _vy = maxf(_vy, 0.0)
	# plot se dá přeskočit, z boku o něj loutka jen drkne
	_q.x = clampf(_q.x + vx.x * dt, j[0] + .35, j[2] - .35); if _plot() and _q.y < PLOT: _q.x = o.x
	_q.z = clampf(_q.z + vx.z * dt, j[1] + .35, j[3] - .35); if _plot() and _q.y < PLOT: _q.z = o.z
	if _pad <= 0.0 and _q.y < .02 and p.kaluze.any(func(a): return _v(a, -.05)):
		_pad = .9; Zvuk.play("rozliti", .8); L.burst(Vector3(_q.x, global_position.y + .3, _q.z), Color(.2, .1, .4), 16); rig.play("au", .5)
	rig.position = Vector3(_q.x - global_position.x, .16 + _q.y + (-.25 if _pad > 0.0 else 0.0), _q.z - global_position.z)
	rig.speed = clampf(vx.length() / 5.0, 0.0, 1.0); rig.pose = "skok" if _q.y > .05 and _vy > 0.0 else "pad" if _q.y > .05 else "stoj" if _kdo else "nitky"; if vx.length() > .4: rig.rotation.y = lerp_angle(rig.rotation.y, atan2(vx.x, vx.z), .25)
	if _pad <= 0.0 and _q.y < .3 and Vector2(_q.x - p.hvezda[0], _q.z - p.hvezda[1]).length() < .6: _konec()
func _konec() -> void:
	hotovo = true; var g := rig.global_position; _hv.visible = false; Zvuk.play("spravne"); L.burst(g + Vector3.UP, Color(1, .85, .3), 24, "hvezda"); rig.speed = 0.0; nit.strihni(9); rig.set_meta("nitky", false); rig.squash(.4); rig.pose = "jasa"
	create_tween().tween_method(func(k: float): Mats.flash(rig, Color(.80, .60, .42, k)), .55, 0.0, 1.0); await get_tree().create_timer(.5, false).timeout; hotovo = false; vyhra(g); zvolej("lout_3")
func vodit() -> Dictionary: return {"v": self, "o": Vector3(p.hvezda[0] - global_position.x, 0, p.hvezda[1] - global_position.z), "tx": "dovést loutku ke hvězdě"} if _kdo else {"v": self, "tx": "stoupnout si před jeviště"}
func resit(b: Bot) -> void:
	await b.until(func(): return _kdo != null and (_rek or Game.test), 15.0, "loutka"); var s := -1.0 if p.get("zrcadlo", false) else 1.0; var od := t; var k := 0
	var dom := b.pos()
	while not hotovo and b.fail == "" and t - od < 60.0:
		if _pad > 0.0 or b.pos().x > float(p.zona[2]) - .9 or b.pos().x < float(p.zona[0]) + .5: Input.action_release("skok"); k = 0; await b.go(dom.x, dom.z, .4); await b.until(func(): return _pad <= 0.0 and _zem(), 5.0, "loutka %s pad %.2f" % [_q, _pad]); await b.wait(.3)
		if hotovo: break
		var g := Vector3(p.hvezda[0] - _q.x, 0, p.hvezda[1] - _q.z); var pr: bool = (p.ploty + p.kaluze).any(func(a): return a[0] - _q.x > 0.0 and a[0] - _q.x < .75)
		b._move(g.normalized() * s); if pr and _zem(): Input.action_press("skok"); k = 12
		elif k > 0: k -= 1; if k == 0: Input.action_release("skok")
		await b.tick()
	Input.action_release("skok"); b.stop(); await b.flag(id)
