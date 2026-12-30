class_name DuhovyDrak
extends Vec
## Vrchol 3-3: rak se ve tmě pořád trochu bojí. Děti seškrábnou tmu ze skal kolem dokola, z každé vyletí kus světla a složí se z nich obrovský drak ze samého světla, který obletí celé hnízdo.
var rak: Rig
var ts: Array[Tabule] = []
var _tma: Tma
var _st := "nic"
var _t := 0.0
var _seg: Array[Node3D] = []
var _cil := 0
const N := 30
func setup() -> void: enabled = false
func vodit() -> Dictionary: var v := ts.filter(func(q): return not q.hotova); return v[0].vodit() if v else {"v": self}
func zacni(r: Rig) -> void:
	rak = r; _st = "uvod"; L.scena(global_position + Vector3.UP * .5); L.zoom = 28.0; L.herci["rak"] = rak; await L.rekni("s33_1"); _tma = Tma.zapni(L); var n: int = Hra.diff(4, 6, 6)
	for i in n: var a := deg_to_rad([48, 96, 140, 220, 268, 312][i] if n == 6 else [60, 128, 232, 300][i]); var q := L.pridej(Tabule, global_position.x + cos(a) * 7.0, global_position.z - sin(a) * 7.0, {"i": i}) as Tabule; q.d = self; ts.append(q)
	await L.cekej(.8); await L.rekni("s33_2"); L.herci.erase("rak"); L.konec_sceny(); L.rada("s33_2", id); _st = "hra"
## Seškrábnutá skála pošle nahoru svůj kus světla.
func kousek(q: Tabule) -> void:
	var n := ts.filter(func(v): return v.hotova).size(); Zvuk.play("zvonek_%d" % mini(n, 6), 1.0, -2); _tma.svetlo(.08 * n)
	for i in ceili(float(N) / ts.size()): if _seg.size() < N: _segment(q.global_position + Vector3.UP * 1.5)
	if n == ts.size(): _hotovo()
func _segment(od: Vector3) -> void:
	var i := _seg.size(); var s := Node3D.new(); L.add_child(s); s.global_position = od; var r := lerpf(.62, .16, pow(float(i) / N, 1.3)); var c := Color.from_hsv(fmod(i * .045, 1.0), .72, 1.0)
	if i == 0: var h := Mats.model("dracek", true); s.add_child(h); h.scale = Vector3.ONE * 3.4; h.rotation.y = 0.0; Mats.tint(h, Color(1, .9, .65)); Mats.glow(h, .9)
	else:
		var q := MeshInstance3D.new(); var k := SphereMesh.new(); k.radius = r; k.height = r * 2; k.radial_segments = 14; k.rings = 8; q.mesh = k; q.material_override = _mat(c); s.add_child(q)
		if i % 3 == 0: var o := MeshInstance3D.new(); var z := PrismMesh.new(); z.size = Vector3(r * .5, r * 1.3, r * .5); o.mesh = z; o.material_override = _mat(Color(1, .9, .5)); o.position.y = r * 1.2; s.add_child(o)
	_seg.append(s)
func _mat(c: Color) -> ShaderMaterial: var q := ShaderMaterial.new(); q.shader = preload("res://shaders/svetelny.gdshader"); q.set_shader_parameter("barva", c); return q
func _kde(u: float) -> Vector3: var a := u; return global_position + Vector3(cos(a) * (6.4 + 1.3 * sin(a * 2.0)), 3.7 + 1.2 * sin(a * 3.0), sin(a) * (5.6 + 1.0 * cos(a * 2.0)))
func tick(dt: float) -> void:
	_t += dt * (1.0 if _st == "konec" else .45)
	for i in _seg.size():
		var s := _seg[i]; var g := _kde(_t * .8 - i * .115); var o := s.global_position; s.global_position = o.lerp(g, 1.0 - exp(-dt * (3.2 if _st != "konec" else 9.0)))
		if i == 0: var v := _kde(_t * .8 + .08) - g; s.rotation.y = atan2(v.x, v.z)
func _hotovo() -> void:
	_st = "konec"; await get_tree().create_timer(1.4, false).timeout; L.scena(global_position + Vector3.UP * 2.2); L.zoom = 40.0; L.cam.naklon = -10.0; L.set_flag("lampicky", true); Zvuk.music("vitezstvi"); await L.rekni("s33_4"); await L.cekej(.6); Zvuk.play("drak_rev", 1.4, -6); L.malba.splash(global_position, 44.0, 16.0); _tma.vypni()
	for i in 4: Fx.burst(L, global_position + Vector3(cos(i * 1.6) * 5, 5.5, sin(i * 1.6) * 5), Color.from_hsv(i * .25, .6, 1), 30, "hvezda", 7.0, .3); await L.cekej(.35)
	if is_instance_valid(rak): rak.pose = "jasa"; L.herci["rak"] = rak
	await L.rekni("s33_3"); await L.cekej(1.6); L.herci.erase("rak"); L.konec_sceny(); flag(); Zvuk.music(Game.WORLDS[L.world])
func resit(b: Bot) -> void:
	await b.until(func(): return _st == "hra" and not L.talking, 60.0, "tabule")
	for q in ts: var n := 0; while not q.hotova and b.fail == "" and n < 12: n += 1; await b.brush(q.global_position.x, q.global_position.z); await b.wait(.3)
	await b.flag(id, 60.0); await b.until(func(): return not L.talking, 40.0)
