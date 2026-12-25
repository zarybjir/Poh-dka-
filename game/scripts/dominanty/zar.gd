class_name Zar
## Světla bez světel: halo kolem lampy nebo měsíce a šikmé paprsky s prachem. Přičítají se k obrazu, nic nestíní.
static func _q(c: Color, sila: float, druh: float, vel: Vector2, uzke := .25) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = vel; q.mesh = m; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/zare_svetla.gdshader"); s.set_shader_parameter("barva", c); s.set_shader_parameter("druh", druh); s.set_shader_parameter("uzke", uzke); q.material_override = s; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; q.set_instance_shader_parameter("sila", sila); return q
## Halo čelem ke kameře.
static func halo(r: float, c: Color, sila := 1.0) -> MeshInstance3D: var q := _q(c, sila, 0.0, Vector2.ONE * r * 2.0); q.rotation.y = -PI / 4; return q
## Paprsek od a k b, na začátku šířka uzke * sir, na konci sir. Plocha je kolmá k pohledu kamery.
static func paprsek(a: Vector3, b: Vector3, sir: float, c: Color, sila := 1.0, uzke := .25) -> MeshInstance3D:
	var y := (a - b); var q := _q(c, sila, 1.0, Vector2(sir, y.length()), uzke); y = y.normalized(); var x := y.cross(Kamera.DIR).normalized(); q.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * .5); return q
## Místo na obzoru vyhlídky stejně jako Level.obr: vpravo, dozadu, výška.
static func bod(x: float, z: float, vp: float, dal: float, y: float) -> Vector3: return Vector3(x, y, z) + Kamera.right() * vp + Kamera.up_dir() * dal
## Přidá uzel mezi obří věci (vidět jen při snížené kameře).
static func obr(L: Level, n: Node3D, p := Vector3.INF) -> Node3D:
	if p != Vector3.INF: n.position = p
	L.ter.add_child(n); L.obri.append(n); return n
## Přebarví pozadí i-té vyhlídky (hory odpředu, mlhu, oblohu). dur > 0 přechází plynule.
static func nalad(L: Level, i: int, q: Dictionary, dur := 0.0) -> void:
	var o: Array = L.get_children().filter(func(n): return n is Obzor); if i >= o.size(): return
	var set_ := func(m: ShaderMaterial, k: String, v: Variant) -> void:
		if dur <= 0.0: m.set_shader_parameter(k, v)
		else: L.create_tween().tween_property(m, "shader_parameter/" + k, v, dur)
	for k in ["nahore", "dole", "mrak", "mlhy", "luna", "druh"]: if q.has(k): set_.call(o[i]._mn, k, q[k])
	var j := 0
	for h in o[i].get_children():
		if h == o[i]._nebe: continue
		for k in [["barva", q.hory[mini(j, q.hory.size() - 1)] if q.has("hory") else null], ["mlhy", q.get("mlhy")], ["svit", q.get("mrak")]]: if k[1] != null: set_.call(h.material_override, k[0], k[1])
		j += 1
## Pás papírových mraků na obzoru: hladké oblouky s natrženým okrajem, dole mizí v mlze. mezera = [vp0, vp1] zůstane nízko.
static func mraky(L: Level, x: float, z: float, dal: float, y: float, amp: float, barva: Color, ml: Color, svit: Color, seed_ := 1, mezera := []) -> MeshInstance3D:
	var r := RandomNumberGenerator.new(); r.seed = seed_ * 31 + int(dal); var P := PackedVector2Array(); var x0 := -48.0
	while x0 < 48.0:
		var w := r.randf_range(3.2, 7.5) * (.7 + amp * .12); var h := w * r.randf_range(.30, .46); var b := amp * (.5 + .5 * sin(x0 * .17 + seed_ * 2.1)) * r.randf_range(.5, 1.0); if mezera.size() > 0 and x0 + w * .5 > mezera[0] and x0 + w * .5 < mezera[1]: b *= .15
		for i in 12: var a := PI - PI * (i + .5) / 12.0; P.append(Vector2(x0 + w * (.5 + cos(a) * .56), b + sin(a) * h))
		x0 += w * .86
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 900; var H := PackedFloat32Array(); H.resize(n + 1); H.fill(-1.0)
	for j in P.size() - 1:       # horní obálka oblouků
		var a := P[j]; var b := P[j + 1]; if b.x <= a.x: continue
		for i in range(maxi(0, ceili((a.x + 48.0) / 96.0 * n)), mini(n, floori((b.x + 48.0) / 96.0 * n)) + 1): var q := i / float(n) * 96.0 - 48.0; H[i] = maxf(H[i], lerpf(a.y, b.y, (q - a.x) / (b.x - a.x)))
	for i in n:
		var qa := i / float(n) * 96.0 - 48.0; var qb := (i + 1) / float(n) * 96.0 - 48.0
		for k in [[0.0, 1.0], [1.0, 5.0], [5.0, 22.0]]: for q in [[qa, H[i], k[0]], [qb, H[i + 1], k[0]], [qb, H[i + 1], k[1]], [qa, H[i], k[0]], [qb, H[i + 1], k[1]], [qa, H[i], k[1]]]: st.set_uv(Vector2(q[0], q[2])); st.add_vertex(Vector3(q[0], q[1] - q[2], 0))
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/obzor.gdshader"); m.set_shader_parameter("barva", barva); m.set_shader_parameter("mlhy", ml); m.set_shader_parameter("svit", svit); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.layers = Odraz.BEZ; mi.rotation.y = -PI / 4; obr(L, mi, bod(x, z, 0, dal, y)); return mi
## Papírová lodička, která se pohupuje na inkoustu a pomalu opisuje kolečko.
static func lodka(L: Level, x: float, z: float, y: float, mer := 1.0, rot := 0.0) -> void:
	var k := Node3D.new(); k.position = Vector3(x, y, z); k.rotation.y = rot; var n := Mats.model("lod_papirova", true); n.scale = Vector3.ONE * mer; n.position = Vector3(.5, -.06, 0); k.add_child(n); L.ter.add_child(k)
	var t := k.create_tween().set_loops(); t.tween_property(k, "rotation:y", TAU, 46.0).as_relative(); var h := n.create_tween().set_loops().set_trans(Tween.TRANS_SINE); h.tween_property(n, "rotation", Vector3(.07, 0, .10), 1.7); h.tween_property(n, "rotation", Vector3(-.05, 0, -.09), 1.9)
