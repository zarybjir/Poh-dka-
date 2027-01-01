class_name Konec
extends Vec
## Finále: obří slovo KONEC s očima. Nejdřív bojují jeho ruce, potom se před něj postaví N a E a z KONEC je NEKONEC.
var c := Vector3.ZERO
var ar := 9.0
var bezi := false
var ruce := []
var oci: Node3D
var _l := []
var _hp := 6
var _pis := 0.0
var _w := {}
var hotovo := false
var _o := 1.0
const KX := 2.5
const ODSTUP := 38.0       # ať je vidět celé slovo, obě ruce i padající písmena
func setup() -> void:
	enabled = false; c = L.floor_pos(Vector3(p.stred[0], 0, p.stred[1])); ar = p.r; visible = false; m = Node3D.new(); add_child(m); m.rotation = Vector3(-.38, -.785, 0); var s := "KONEC"
	for i in 5: var q := Mats.model("pismeno_" + s[i], true); q.scale = Vector3(4.4, 4.4, 2.2); q.position = Vector3((i - 2) * KX, 0, 0); _latka(q); Mats.tint(q, _ink(Color("6d4fc4"))); m.add_child(q); _l.append(q)
	oci = Mats.model("oci_konec", true); m.add_child(oci); oci.scale = Vector3.ONE * 2.7; oci.position = Vector3(-KX, 2.0, 1.0); for i in 2: var li := OmniLight3D.new(); li.light_color = Color(.8, .7, 1.0); li.light_energy = 3.0; li.omni_range = 9.0; m.add_child(li); li.position = Vector3([-4, 4][i], 3.0, 5.0)
	for k in ["vicko_l", "vicko_p", "zornice_l", "zornice_p"]: _w[k] = oci.find_child(k, true, false)
## Písmena mají zlaté vrcholy, odstín se proto přepočítá na výslednou barvu.
static func _ink(c: Color) -> Color: return Color(c.r, c.g / .68, minf(c.b / .2, 5.0))
static func _latka(q: Node) -> void: for g in q.find_children("*", "MeshInstance3D", true, false): g.material_override = Mats.get_mat("hladka", true)
## Slovo se vynoří z podlahy.
func vstan() -> void:
	visible = true; L.herci.erase("vypravec"); m.position.y = -4.0; L.cam.shake = 1.0; Zvuk.play("balvan", .6); var tw := create_tween(); tw.tween_property(m, "position:y", 0.0, L.dl(2.0)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); await tw.finished; Zvuk.play("razitko"); L.cam.shake = .7
func zacni() -> void:
	_hp = 6; bezi = true; Zvuk.music("konec"); L.hud.boss(1.0); L.zoom = ODSTUP
	for i in 2: var r := RukaBoj.new(); r.L = L; r.k = self; L.add_child(r); r.global_position = c + Vector3([-5, 5][i], 9, 0); r._g = c + Vector3([-4, 4][i], 0, 2); r.setup([1.0, -1.0][i]); L.enemies.append(r); ruce.append(r)
func zasah() -> void: _hp -= 1; L.hud.boss(_hp / 6.0); _o = .1; for q in _l: var tw := create_tween(); tw.tween_property(q, "position:z", -.5, .08); tw.tween_property(q, "position:z", 0.0, .5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
func ruka_pryc() -> void: if ruce.all(func(r): return r.dead): bezi = false; L.hud.boss(0.0); L.cam.focus = null; L.zoom = 0.0; L.set_flag("ruce", true)
func tick(dt: float) -> void:
	if not visible: return
	_o = lerpf(_o, 0.02 if fmod(t, 4.3) < .13 else 1.0, 1.0 - exp(-dt * 9.0)); for k in ["vicko_l", "vicko_p"]: if _w[k]: _w[k].rotation.x = 1.2 * (1.0 - _o)
	var d := oci.to_local(pl().global_position).normalized(); for k in ["zornice_l", "zornice_p"]: if _w[k]: _w[k].position = Vector3(d.x * .12, d.y * .10, _w[k].position.z)
	for i in _l.size(): _l[i].position.y = absf(sin(t * 1.6 + i * .5)) * .07; _l[i].rotation.z = sin(t * 1.1 + i) * .02
	if bezi and not L.talking:
		L.zoom = ODSTUP
		var s := Vector3.ZERO; for h in L.hraci: s += h.global_position / L.hraci.size()
		L.cam.focus = s.lerp(global_position + Vector3.UP * 1.5, .42)
		_pis -= dt
		if _pis <= 0.0 and ruce.any(func(r): return not r.dead): _pis = Hra.diff(4.5, 2.6, 1.7); _pada()
## Z nebe spadne písmeno a po dopadu se rozbije.
func _pada() -> void:
	var h: Hrac = L.hraci[randi() % L.hraci.size()]; var v: Vector3 = h.global_position + Vector3(randf_range(-2.4, 2.4), 0, randf_range(-2.4, 2.4)) * Hra.diff(1.3, .9, .5) - c; v.y = 0; var g: Vector3 = c + v.limit_length(ar - 1.0); var mk := Strela.mark(L, g, .8, Color(.35, .15, .5)); L.add_child(mk); mk.global_position = g + Vector3.UP * .05; var q := Mats.model("pismeno_" + "KONEC"[randi() % 5], true); q.scale = Vector3.ONE * 1.7; Mats.tint(q, Color("4a3b86")); L.add_child(q); q.global_position = g + Vector3.UP * 11.0; q.rotation.y = -.785
	var tw := q.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_method(func(k: float): q.global_position.y = g.y + 11.0 * (1.0 - k * k); q.rotation.z = (1.0 - k) * 1.5; (mk.material_override as ShaderMaterial).set_shader_parameter("k", k), 0.0, 1.0, Hra.diff(1.7, 1.3, 1.0))
	tw.tween_callback(func():
		mk.queue_free(); L.cam.shake = maxf(L.cam.shake, .3); Zvuk.play("razitko", .8, -4); L.burst(g + Vector3.UP * .5, Color("4a3b86"), 16)
		for o in L.hraci: if o.global_position.distance_to(g) < 1.0: o.hurt(g)
		q.queue_free())
## Před slovo naskočí N a E: NEKONEC.
func nekonec() -> void:
	hotovo = true
	for i in 2:
		var q := Mats.model("pismeno_" + ["N", "E"][i], true); q.scale = Vector3(4.4, 4.4, 2.2); _latka(q); Mats.tint(q, _ink(Color("ff7a4d"))); m.add_child(q); q.position = Vector3((i - 4) * KX, 9.0, 0); _l.append(q); var tw := create_tween(); tw.tween_property(q, "position:y", 0.0, L.dl(.5)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); await tw.finished; Zvuk.play("razitko"); L.cam.shake = .8
	create_tween().tween_property(m, "position", Basis(Vector3.UP, -.785) * Vector3(KX * .9, 0, 2.6), L.dl(.8)).set_trans(Tween.TRANS_SINE); create_tween().tween_property(m, "scale", Vector3.ONE * .88, L.dl(.8)); await L.cekej(.7)
	for i in _l.size(): Mats.tint(_l[i], _ink(Color.from_hsv(((i + 2) % 7) / 7.0, .65, 1.0))); L.burst(_l[i].global_position + Vector3.UP * 1.5, Color.from_hsv(((i + 2) % 7) / 7.0, .6, 1), 16, "hvezda")
	Zvuk.play("promena")
