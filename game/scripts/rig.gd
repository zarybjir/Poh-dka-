class_name Rig
extends Node3D
## Procedurální animace postav složených z uzlů (viz tools/modely/README.md).
var m: Node3D
var n := {}
var rest := {}
var pose := "stoj"
var speed := 0.0          # 0..1 pro chůzi
var act := ""             # jednorázová akce
var act_t := 0.0
var act_len := .35
var _ph := 0.0
var _t := randf() * 10.0
var _blink := 2.0
var _sq := Vector3.ONE
var _sv := 0.0
var look := Vector3.ZERO  # natočení hlavy
var talk := 0.0
var limp := 1.0
const N := ["telo", "hlava", "ruka_l", "ruka_p", "predlokti_l", "predlokti_p", "noha_l", "noha_p", "oko_l", "oko_p", "usta", "klobouk", "dlan_p", "kridlo_l", "kridlo_p", "ocas", "ocas2", "celist", "usi_l", "usi_p", "stit", "barva"]
var mek: Mekky
var mrk := 1.0                 # mrkání 0..1
var hlava_x := 1.0              # zvětšení hlavy (překlep LÁVA → HLAVA)
var krok := 1.0                 # délka kroku, kratší pod dlouhou sukní
const VYSKA := {"kubik": .90, "lucinka": 1.10}
func _init(model := "kubik") -> void:
	if model in ["jezibaba", "princezna", "kral", "rampouch"]: krok = .4
	m = Mats.model(model, true); add_child(m); mek = null; m.scale = Vector3.ONE * float(VYSKA.get(model, 1.0))
	for k in N:
		var q := m.find_child(k, true, false)
		if q: n[k] = q; rest[k] = q.transform
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT; if m.find_child("rad_l", true, false) or m.find_child("mekke", true, false): mek = Mekky.new(self, model)
## Boty zmizí a místo nich jsou bosé nohy z kůže stejné jako ruce. Zůstávají na uzlu boty, takže chodí s ní.
var _bos := []
func boty(o: bool) -> void:
	if _bos.is_empty() == o: return
	if o:
		for q in _bos:
			if q[1] < 0: q[0].queue_free()
			else: q[0].layers = q[1]
		_bos = []; return
	var d := m.find_child("dlan_l", true, false) as MeshInstance3D; if d == null: return
	var kuze: Color = d.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0]
	for k in ["bota_l", "bota_p"]:
		var b := m.find_child(k, true, false) as MeshInstance3D; if b == null: continue
		for q: MeshInstance3D in [b] + b.find_children("*", "MeshInstance3D", true, false): _bos.append([q, q.layers]); q.layers = 0
		var c := MeshInstance3D.new(); c.mesh = _chodidlo(kuze, 1.0 if k == "bota_l" else -1.0); c.set_surface_override_material(0, d.get_active_material(0)); b.add_child(c); _bos.append([c, -1])
static func _chodidlo(kuze: Color, s: float) -> ArrayMesh:
	var k := SphereMesh.new(); k.radius = 1.0; k.height = 2.0; k.radial_segments = 14; k.rings = 7; var a := k.get_mesh_arrays(); var v := PackedVector3Array(); var n := PackedVector3Array(); var i := PackedInt32Array()
	var c := [[Vector3(0, -.012, .022), Vector3(.047, .032, .078)], [Vector3(0, .012, -.012), Vector3(.040, .048, .042)]]      # chodidlo a kotník
	for j in 5: c.append([Vector3(s * (-.034 + j * .0165), -.020, .100 - absf(j - .8) * .0062), Vector3.ONE * (.0165 if j == 0 else .0125)])      # prsty, palec dovnitř
	for q in c:
		var z := v.size(); for p: Vector3 in a[Mesh.ARRAY_VERTEX]: v.append(q[0] + p * q[1]); n.append((p / q[1]).normalized())
		for p: int in a[Mesh.ARRAY_INDEX]: i.append(z + p)
	var b := PackedColorArray(); b.resize(v.size()); b.fill(kuze); var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX] = v; o[Mesh.ARRAY_NORMAL] = n; o[Mesh.ARRAY_COLOR] = b; o[Mesh.ARRAY_INDEX] = i
	var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); return r
func play(a: String, l := .35) -> void: act = a; act_t = 0.0; act_len = l
func squash(v: float) -> void:
	_sv = v; if mek: mek.dopad(-v * 7.0)
func r(k: String, e: Vector3, w := 1.0) -> void:
	if n.has(k): _tg[k] = (_tg.get(k, Vector3.ZERO) as Vector3).lerp(e, w)
var _tg := {}
var _cur := {}
var _y := 0.0
func _process(dt: float) -> void:
	if Game.mobil and Hra.L and is_instance_valid(Hra.L) and Hra.L.cam and Hra.L.cam.pitch >= 34.0 and global_position.distance_to(Hra.L.cam._p) > Hra.L.cam.dist * .85: return      # mimo obraz spí
	if mek:
		_blink -= dt; mrk = 1.0
		if pose == "spi": mrk = .10
		elif _blink < .14: mrk = absf(_blink - .07) / .07 * .9 + .1
		if _blink < 0: _blink = randf_range(1.6, 4.2)
		if act != "": act_t += dt; if act_t >= act_len: act = ""
		mek.tick(dt); if talk > 0.0: talk -= dt
		return
	_t += dt; _tg.clear(); var y := 0.0; var s := sin(_t * 2.0); var sp := speed
	_ph += dt * (6.0 + 7.5 * sp) if sp > .02 else 0.0
	var a := sin(_ph); var fast := 14.0
	match pose:
		"stoj", "beh":
			r("telo", Vector3(.10 * sp, a * .10 * sp, 0)); r("hlava", Vector3(-.04 * sp + s * .025, 0, s * .02) + look)
			r("noha_l", Vector3(a * krok * sp, 0, 0)); r("noha_p", Vector3(-a * krok * sp, 0, 0))
			r("ruka_l", Vector3(-a * .95 * sp, 0, .16 + s * .03)); r("ruka_p", Vector3(a * .95 * sp, 0, -.16 - s * .03))
			r("predlokti_l", Vector3(-.25 - .75 * sp, 0, 0)); r("predlokti_p", Vector3(-.25 - .75 * sp, 0, 0)); y = absf(a) * .06 * sp
		"skok":
			r("telo", Vector3(-.05, 0, 0)); r("noha_l", Vector3(-.75, 0, 0)); r("noha_p", Vector3(.35, 0, 0)); r("ruka_l", Vector3(-.4, 0, 2.2)); r("ruka_p", Vector3(-.4, 0, -2.2)); r("predlokti_l", Vector3(-.4, 0, 0)); r("predlokti_p", Vector3(-.4, 0, 0)); r("hlava", Vector3(-.18, 0, 0))
		"pad":
			var f := sin(_t * 18.0) * .3; r("noha_l", Vector3(-.35 + f * .3, 0, .1)); r("noha_p", Vector3(.2 - f * .3, 0, -.1)); r("ruka_l", Vector3(0, 0, 1.75 + f)); r("ruka_p", Vector3(0, 0, -1.75 - f)); r("hlava", Vector3(.15, 0, 0))
		"drep", "skluz":
			y = -.17; r("telo", Vector3(.55, 0, 0)); r("hlava", Vector3(-.45, 0, 0)); r("noha_l", Vector3(-1.1 + a * .5 * sp, 0, .2)); r("noha_p", Vector3(-1.1 - a * .5 * sp, 0, -.2)); r("ruka_l", Vector3(-1.0 - a * .5 * sp, 0, .15)); r("ruka_p", Vector3(-1.0 + a * .5 * sp, 0, -.15)); r("predlokti_l", Vector3(-.5, 0, 0)); r("predlokti_p", Vector3(-.5, 0, 0))
		"tlaci":
			r("telo", Vector3(.42, 0, 0)); r("hlava", Vector3(-.2, 0, 0)); r("ruka_l", Vector3(-1.75, 0, .05)); r("ruka_p", Vector3(-1.75, 0, -.05)); r("noha_l", Vector3(a * .8 * sp, 0, 0)); r("noha_p", Vector3(-a * .8 * sp, 0, 0))
		"nese":
			r("telo", Vector3(-.05, a * .08 * sp, 0)); r("hlava", Vector3(s * .02, 0, 0) + look); r("ruka_l", Vector3(-2.7, 0, .25)); r("ruka_p", Vector3(-2.7, 0, -.25)); r("predlokti_l", Vector3(-.2, 0, 0)); r("predlokti_p", Vector3(-.2, 0, 0)); r("noha_l", Vector3(a * .9 * sp, 0, 0)); r("noha_p", Vector3(-a * .9 * sp, 0, 0)); y = absf(a) * .05 * sp
		"sedi":
			y = -.22; r("noha_l", Vector3(-1.5, 0, .12)); r("noha_p", Vector3(-1.5, 0, -.12)); r("ruka_l", Vector3(-.4, 0, .2)); r("ruka_p", Vector3(-.4, 0, -.2)); r("hlava", Vector3(s * .04, 0, 0) + look)
		"spi":
			r("hlava", Vector3(.45 + s * .05, 0, .1)); r("ruka_l", Vector3(-.2, 0, .1)); r("ruka_p", Vector3(-.2, 0, -.1)); r("telo", Vector3(.1 + s * .02, 0, 0))
		"jasa":
			var j := absf(sin(_t * 7.0)); y = j * .22; r("ruka_l", Vector3(-.2, 0, 2.7 + sin(_t * 14.0) * .25)); r("ruka_p", Vector3(-.2, 0, -2.7 + sin(_t * 14.0) * .25)); r("noha_l", Vector3(-j * .5, 0, .1)); r("noha_p", Vector3(-j * .3, 0, -.1)); r("hlava", Vector3(-.15, sin(_t * 7.0) * .1, 0))
		"bublina":
			r("ruka_l", Vector3(-.4, 0, 1.3 + s * .2)); r("ruka_p", Vector3(-.4, 0, -1.3 - s * .2)); r("noha_l", Vector3(-.9, 0, .2)); r("noha_p", Vector3(-.6, 0, -.2)); r("hlava", Vector3(-.2, 0, s * .1))
		"smutny":
			r("hlava", Vector3(.4 + s * .03, 0, s * .06)); r("telo", Vector3(.12, 0, 0)); r("ruka_l", Vector3(.05, 0, .08)); r("ruka_p", Vector3(.05, 0, -.08))
	if talk > 0.0:
		talk -= dt; r("hlava", Vector3(sin(_t * 9.0) * .07, sin(_t * 3.1) * .12, sin(_t * 5.0) * .05) + look); r("ruka_p", Vector3(-.9 + sin(_t * 4.0) * .3, 0, -.3)); r("predlokti_p", Vector3(-.9, 0, 0)); var o := Zvuk.usta(); if o < 0.0: o = absf(sin(_t * 9.0)) if talk > .35 else 0.0      # pusa se hýbe podle hlasu; bez zvuku jen naznačí řeč
		r("celist", Vector3(.02 + .36 * o, 0, 0))
		if n.has("usta"): n.usta.scale.y = .35 + 1.05 * o
	elif n.has("usta"): n.usta.scale.y = lerpf(n.usta.scale.y, 1.0, dt * 10.0)
	if act != "":
		act_t += dt; var k := clampf(act_t / act_len, 0, 1); fast = 30.0
		match act:
			"mavnuti":
				var q := smoothstep(0, .25, k); var w := smoothstep(.2, .65, k); r("ruka_p", Vector3(lerpf(-2.9, -.7, w), lerpf(-.7, .9, w), -.3 * (1 - w)), q); r("predlokti_p", Vector3(-.35, 0, 0)); r("telo", Vector3(.12, lerpf(-.5, .6, w), 0), q); r("ruka_l", Vector3(.5, 0, .7), q)
			"zvedni": var q := sin(k * PI); r("telo", Vector3(.8, 0, 0), q); r("ruka_l", Vector3(-1.6, 0, 0), q); r("ruka_p", Vector3(-1.6, 0, 0), q)
			"hod": var w := smoothstep(.1, .5, k); r("ruka_l", Vector3(lerpf(-3.1, -1.0, w), 0, .1)); r("ruka_p", Vector3(lerpf(-3.1, -1.0, w), 0, -.1)); r("telo", Vector3(lerpf(-.3, .4, w), 0, 0))
			"pouzij": var q := sin(k * PI); r("ruka_p", Vector3(-1.6, 0, 0), q); r("predlokti_p", Vector3(-.2, 0, 0), q); r("telo", Vector3(.2, .2, 0), q)
			"au": var q := 1.0 - k; r("telo", Vector3(-.5, 0, 0), q); r("hlava", Vector3(.3, 0, .2 * sin(k * 20.0)), q); r("ruka_l", Vector3(-.5, 0, 1.6), q); r("ruka_p", Vector3(-.5, 0, -1.6), q)
		if k >= 1.0: act = ""
	if n.has("kridlo_l"): var f: float = sin(_t * _flap) * _amp; r("kridlo_l", Vector3(0, 0, f)); r("kridlo_p", Vector3(0, 0, -f))
	r("ocas", Vector3(s * .06, sin(_t * 1.7) * .25, 0)); r("ocas2", Vector3(0, sin(_t * 1.7 - .8) * .35, 0)); r("usi_l", Vector3(sin(_t * 3.0) * .06 + a * .2 * sp, 0, 0)); r("usi_p", Vector3(sin(_t * 3.0 + .5) * .06 + a * .2 * sp, 0, 0))
	var e := 1.0 - exp(-dt * fast)
	for k in n:
		if k in ["oko_l", "oko_p", "usta", "klobouk", "dlan_p", "stit", "barva"]: continue
		_cur[k] = (_cur.get(k, Vector3.ZERO) as Vector3).lerp(_tg.get(k, Vector3.ZERO), e); var b: Transform3D = rest[k]; n[k].transform = Transform3D(b.basis * Basis.from_euler(_cur[k]), b.origin)
	_y = lerpf(_y, y, e); _sv = lerpf(_sv, 0.0, dt * 6.0); var sy := 1.0 + _sv * cos(_t * 26.0) if absf(_sv) > .01 else 1.0
	m.scale = Vector3(1.0 / sqrt(maxf(sy, .2)), sy, 1.0 / sqrt(maxf(sy, .2))); m.position.y = _y
	_blink -= dt; var o := 1.0
	if pose == "spi": o = .08
	elif _blink < .14: o = absf(_blink - .07) / .07 * .9 + .1
	if _blink < 0: _blink = randf_range(1.8, 4.5)
	for k in ["oko_l", "oko_p"]: if n.has(k): n[k].scale.y = o
var _flap := 5.0
var _amp := .35
func wings(f: float, a: float) -> void: _flap = f; _amp = a
## Posun a měřítko čepice podle hrdiny; pod čepicí se skrývá jen Kubíkův ježek.
const CEP := {"kubik": [Vector3(0, -.004, 0), 1.0], "anicka": [Vector3(0, .004, 0), 1.0], "lucinka": [Vector3(0, .004, 0), .985]}
const TESNE := {"cep_rytir": [1.15, .02], "cep_drak": [1.16, .02], "cep_duha": [1.24, .02], "cep_kvetiny": [1.1, .02]}
func hat(nm: String) -> void:
	if not n.has("klobouk"): return
	for c in n.klobouk.get_children():
		if mek: for q in c.find_children("v_*", "", true, false): mek.vis.erase(q)
		c.queue_free()
	var kdo: String = mek.jmeno if mek else ""
	if nm != "":
		var h := Mats.model(nm, true); n.klobouk.add_child(h); var o: Array = CEP.get(kdo, [Vector3.ZERO, 1.0]); var t: Array = TESNE.get(nm, [1.0, 0.0]); h.position = o[0] + Vector3.UP * float(t[1]); h.scale = Vector3.ONE * float(o[1]) * float(t[0])   # těsné čepice trochu větší, ať jimi neprostupují vlasy
		if mek: for q in h.find_children("v_*", "", true, false): mek.vis[q] = [Mekky.P3.new(Vector3.ZERO, 75, 5.0), q.transform]
		var vr := h.find_child("vrtule", true, false); if vr: vr.create_tween().set_loops().tween_property(vr, "rotation:y", TAU, .8).from(0.0)
	var cu := find_child("cupryna", true, false); if cu: cu.visible = nm == ""
	if kdo == "kubik": var vl := m.find_child("v_vlasy", true, false); if vl: vl.visible = nm == ""
