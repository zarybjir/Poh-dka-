class_name Psaci
extends Node3D
## 5-3: pracovní stůl vypravěče. Obří ruka píše u lampy velké jako slunce, kolem je moře inkoustu a všechno se v něm odráží.
## Po závěru ruka odloží práci a mává, moře se rozpije do barev.
const MORE := -3.6
const W := 24.0; const H := 14.2; const M := 3.6
var L: Level
var sady := []            # dvakrát: skutečnost a její odraz
var more := ShaderMaterial.new()
var _list := ShaderMaterial.new()
var _pismo := ShaderMaterial.new()
var cesta := PackedVector2Array()
var mezery := PackedByteArray()
var _t := 0.0
var _usvit := 0.0
var _p := Vector2.ZERO
var _zved := 0.0
func _init(l: Level) -> void: L = l; L.add_child(self)
## Moře pod celou úrovní.
func hladina(r: Rect2) -> void: more = inkoust(L, r, MORE)
static func inkoust(l: Level, r: Rect2, y: float) -> ShaderMaterial:
	var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = r.size; q.mesh = pm; q.position = Vector3(r.get_center().x, y, r.get_center().y); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/more_inkoust.gdshader"); q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.layers = Odraz.BEZ; l.ter.add_child(q); return m
## Po závěru se stůl přestěhuje za trůn: slovo stojí před lampou a ruka mává.
func zaver(x: float, z: float) -> void:
	for n in _vse: if n is Node3D: n.position += Vector3(x, 0, z) - _st
	_st = Vector3(x, 0, z); more.set_shader_parameter("lampa", sady[0][0].transform * Vector3(-11.4, 13.6, 6.0))
var _vse := []
var _st := Vector3.ZERO
## Celý výjev na obzoru vyhlídky x, z.
func vyjev(x: float, z: float, vp: float, dal: float) -> void:
	_st = Vector3(x, 0, z); var od := L.obri.size(); _pis(); _list.shader = preload("res://shaders/list_obri.gdshader"); _list.set_shader_parameter("roz", Vector2(W, H)); _list.set_shader_parameter("lampa", Vector2(-9.5, 9.5)); _pismo.shader = preload("res://shaders/rukopis.gdshader"); var mp := _list_sit(); var mt := _text_sit()
	for i in 2:
		var g := Node3D.new(); g.transform = Transform3D(Basis(Vector3.UP, -PI / 4) * Basis.from_scale(Vector3(1, -1 if i else 1, 1)), Zar.bod(x, z, vp, dal, MORE)); Zar.obr(L, g)
		for q in [[mp, _list], [mt, _pismo]]: var s := MeshInstance3D.new(); s.mesh = q[0]; s.material_override = q[1]; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(s)
		var d := Node3D.new(); g.add_child(d); var r := Ruka.new(1.0); r.scale = Vector3.ONE * M; d.add_child(r); r.transform = Transform3D(Basis(Vector3(-.85, -.5, 0), Vector3(0, 0, 1), Vector3(-.5, .85, 0)).orthonormalized().scaled(Vector3.ONE * M), Vector3.ZERO); r.sevreni = .55
		var pe := Mats.model("pero_obri", true); r.add_child(pe); var o := Vector3(.50, -.62, 1.62); var sm := (Vector3(.52, .42, .10) - o).normalized(); var bx := sm.cross(Vector3(1, 0, 0)).normalized(); pe.transform = Transform3D(Basis(bx.cross(sm) * -1.0, sm, bx).orthonormalized().scaled(Vector3.ONE * .46), o)
		var la := Mats.model("lampa_stolni", true); g.add_child(la); la.transform = Transform3D(Basis.from_euler(Vector3(-.50, 0, .52)) * Basis.from_scale(Vector3(-2.7, 2.7, 2.7)), Vector3(-12.0, 15.6, 5.0)); sady.append([g, d, r, pe, la])
	var lp: Vector3 = sady[0][0].transform * Vector3(-11.4, 13.6, 6.0); more.set_shader_parameter("lampa", lp); Zar.obr(L, Zar.halo(17.0, Color(1.0, .70, .38), .5), lp + Kamera.DIR * 3.0); Zar.obr(L, Zar.halo(9.0, Color(1.0, .66, .34), .30), Vector3(lp.x, 2.0 * MORE - lp.y, lp.z) + Kamera.DIR * 3.0)
	Zar.obr(L, Zar.paprsek(lp, sady[0][0].transform * Vector3(5.0, -1.0, 3.0), 19.0, Color(1.0, .74, .42), .30, .16)); _vse = L.obri.slice(od)
func _z(p: Vector2) -> float: return .006 * p.x * p.x
func _list_sit() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 20
	for i in n: for q in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]: var x: float = (q[0] / float(n) - .5) * W; st.set_uv(Vector2(q[0] / float(n), 1 - q[1])); st.add_vertex(Vector3(x, q[1] * H, _z(Vector2(x, 0))))
	return st.commit()
## Rukopis z kliček: dráha hrotu a kde je pero ve vzduchu.
func _pis() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 53
	for li in 4:
		var y := H - 2.75 - li * 1.75; var x := -W * .5 + 4.9
		while x < W * .5 - 2.6:
			var pi_ := r.randi_range(3, 7); if li == 3 and x > 1.0: break
			for j in pi_:
				var h: float = [.62, .62, .70, 1.35, .62, 1.2, -.75][r.randi() % 7]; var s := r.randf_range(.46, .62)
				for t in 12: var a := t / 12.0 * TAU; cesta.append(Vector2(x + s * t / 12.0 + sin(a) * .22 + (h * .22 * (1.0 - cos(a)) * .5), y + h * (.5 - .5 * cos(a)))); mezery.append(0)
				x += s
			cesta.append(Vector2(x + .25, y + .10)); mezery.append(0); x += .85; mezery[-1] = 1
func _text_sit() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := cesta.size()
	for i in n - 1:
		if mezery[i]: continue
		var a := cesta[i]; var b := cesta[i + 1]; var P := []
		for q in [[a, i], [b, i + 1]]: var c0 := cesta[maxi(0, q[1] - 1)]; var c1 := cesta[mini(n - 1, q[1] + 1)]; var d := (c1 - c0).normalized(); var w := .040 + .070 * absf(d.dot(Vector2(-.45, -.89))); var o := Vector2(-d.y, d.x) * w; P += [q[0] + o, q[0] - o]
		for q in [0, 1, 3, 0, 3, 2]: st.set_uv(Vector2((i + (1 if q > 1 else 0)) / float(n), q % 2)); st.add_vertex(Vector3(P[q].x, P[q].y, _z(P[q]) + .06))
	return st.commit()
func _process(dt: float) -> void:
	var k := 1.0 if L.get_flag("konec") else 0.0; _usvit = move_toward(_usvit, k, dt * .35); more.set_shader_parameter("usvit", smoothstep(0.0, 1.0, _usvit)); _list.set_shader_parameter("usvit", _usvit * .7)
	if sady.is_empty() or not sady[0][0].visible: return
	_t += dt; var n := cesta.size(); var f := fposmod(_t * 17.0 + n * .42, n + 90.0); var i := mini(int(f), n - 1); var c := cesta[i].lerp(cesta[mini(i + 1, n - 1)], minf(f - i, 1.0)); _pismo.set_shader_parameter("hotovo", (minf(f, n - 1.0)) / n if f < n + 60.0 else maxf(0.0, 1.0 - (f - n - 60.0) / 30.0) * 1.0)
	if f >= n: c = cesta[n - 1].lerp(cesta[0], smoothstep(n + 10.0, n + 80.0, f))
	_zved = lerpf(_zved, 1.0 if mezery[i] or f >= n else 0.0, 1.0 - exp(-dt * 14.0)); _p = _p.lerp(c, 1.0 - exp(-dt * 22.0)) if _p != Vector2.ZERO else c; var ma := smoothstep(.1, .8, _usvit); var s := sin(_t * 5.2)
	for q in sady:
		var r: Ruka = q[2]; var hrot := r.transform * Vector3(.50, -.62, 1.62); q[1].position = (Vector3(_p.x, _p.y, _z(_p) + .10 + _zved * .55) - hrot).lerp(Vector3(7.5, 6.8, 2.5), ma); q[1].rotation = Vector3(0, 0, (_p.x * .008 + sin(_t * 2.1) * .015) * (1.0 - ma) + (-.35 + s * .30) * ma); r.sevreni = lerpf(.55 + .06 * sin(_t * 9.0), .02, ma); q[3].visible = ma < .3; q[4].rotation.z += sin(_t * .7) * .0004
