class_name Mats
## Sdílené materiály. Název materiálu v glb = "<textura>[.<příznak>...]".
static var _m := {}
static var _sh: Shader = preload("res://shaders/model.gdshader")
const MER := {"drevo": .45, "kura": .55, "listi": .5, "latka": .9, "srst": .9, "hladka": .5, "kov": .6, "tasky": .7, "kamen": .5, "cihla": .5, "skala": .35, "pernik": .55, "snih": .4, "led": .4, "trava": .4, "papir": 1.0}

static func tex(n: String) -> Texture2D: return load("res://textures/%s.png" % n)

static func get_mat(nm: String, vzdy := false) -> ShaderMaterial:
	var key := nm + ("!" if vzdy else "")
	if _m.has(key): return _m[key]
	var p := nm.split("."); var m := ShaderMaterial.new(); m.shader = _sh
	var t: String = p[0]
	if t in ["vlna", "lesk"]: m = _hmota(p, vzdy); _m[key] = m; return m
	if not MER.has(t): t = "hladka"
	m.set_shader_parameter("tex", tex(t)); m.set_shader_parameter("meritko", MER[t])
	for f in p.slice(1):
		match f:
			"svit": m.set_shader_parameter("svit", 1.1)
			"vitr": m.set_shader_parameter("vitr", 1.0)
			"trs": m.set_shader_parameter("vitr", 1.8)
			"ciste": m.set_shader_parameter("ciste", 1.0)
			"sklo":
				m = ShaderMaterial.new(); m.shader = preload("res://shaders/sklo.gdshader")
	if not vzdy and m.shader == _sh: m.set_shader_parameter("sklada", 1.0)
	if vzdy and m.shader == _sh: m.set_shader_parameter("vzdy", 1.0)
	_m[key] = m
	return m

## Vlna (plst, plet, plocha, prize) s chlupem ve vrstvách a lesklé hmoty (inkoust, oko, kov, krystal, glazura, louze). Příznak "hladke" = bez chlupu.
static func _hmota(p: PackedStringArray, vzdy: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); var d: String = p[1] if p.size() > 1 else "plst"; m.set_shader_parameter("vzdy", 1.0 if vzdy else 0.0)
	if p[0] == "lesk": m.shader = preload("res://shaders/lesk.gdshader"); m.set_shader_parameter("druh", float(maxi(0, ["inkoust", "oko", "kov", "krystal", "glazura", "louze"].find(d)))); return m
	m.shader = preload("res://shaders/vlna.gdshader"); m.set_shader_parameter("druh", float(maxi(0, ["plst", "plet", "prize", "plocha"].find(d))))
	if "hladke" in p: return m
	var o: ShaderMaterial = m
	for i in VRSTEV: var q: ShaderMaterial = m.duplicate(); q.set_shader_parameter("vrstva", (i + 1.0) / VRSTEV); q.set_shader_parameter("delka", {"plst": .013, "plet": .009, "prize": .010}.get(d, .010)); q.next_pass = null; o.next_pass = q; o = q
	return m
static var VRSTEV: int:      # na mobilu bez chlupů
	get: return 0 if Game.mobil else 4

## Nahradí materiály z glb. vzdy = postava, nepodléhá vybarvování světa.
## Věci, které mají místo malovaného povrchu odlesky. Klíč = začátek jména modelu, "*" platí pro všechny.
const LESK := {"*": {"kov": "lesk.kov", "led": "lesk.krystal"}, "krystal_velky": {"hladka.svit": "lesk.krystal"}, "krystal_maly": {"hladka.svit": "lesk.krystal"}, "kapka": {"hladka": "lesk.glazura"}, "srdicko": {"hladka": "lesk.glazura"}}
static func apply(n: Node, vzdy := false, jm := "") -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var o: Material = n.mesh.surface_get_material(i)
			var nm: String = o.resource_name if o else "hladka"
			if o is ShaderMaterial: continue
			nm = LESK.get(jm, {}).get(nm, LESK["*"].get(nm, nm)); n.set_surface_override_material(i, get_mat(nm, vzdy))
	for c in n.get_children(): apply(c, vzdy, jm)

static var _scn := {}
## Svět, ve kterém se staví: věc může mít vlastní podobu, model <věc>__<svět> (tools/modely/svety.py).
static var svet := ""
static func model(nm: String, vzdy := false) -> Node3D:
	if svet != "" and has(nm + "__" + svet): nm += "__" + svet
	if not _scn.has(nm):
		var p := "res://models/%s.glb" % nm
		_scn[nm] = load(p) if ResourceLoader.exists(p) else null
		if _scn[nm] == null: push_warning("chybí model " + nm)
	var n: Node3D
	if _scn[nm]: n = _scn[nm].instantiate()
	else:
		n = Node3D.new(); var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.6, .6, .6); mi.mesh = b; mi.position.y = .3; n.add_child(mi)
	apply(n, vzdy, nm)
	return n
static func has(nm: String) -> bool: return ResourceLoader.exists("res://models/%s.glb" % nm)

## Sloučená síť modelu pro MultiMesh (s materiály).
static var _mm := {}
static func mesh(nm: String) -> Mesh:
	if svet != "" and has(nm + "__" + svet): nm += "__" + svet
	if _mm.has(nm): return _mm[nm]
	var r := model(nm); var out := ArrayMesh.new(); var st := {}
	_collect(r, Transform3D.IDENTITY, st)
	for k in st:
		(st[k] as SurfaceTool).commit(out); out.surface_set_material(out.get_surface_count() - 1, k)
	r.free(); _mm[nm] = out
	return out
## Malá postavička z co nejmíň sítí: vše v jedné, zvlášť zůstanou jen části, které se mají hýbat. Dílek po dílku by každá stála desítky volání.
static func slita(nm: String, hybe: Array) -> Node3D:
	var kl := "%s/%s" % [nm, svet]
	if not _sl.has(kl):
		var r := model(nm, true); var casti := {}; var kde := {}
		for q: String in hybe:
			var w := r.find_child(q, true, false) as Node3D; if w == null: continue
			var t := Transform3D.IDENTITY; var x: Node = w.get_parent()
			while x is Node3D: t = x.transform * t; x = x.get_parent()
			kde[q] = t * w.transform; w.get_parent().remove_child(w); w.transform = Transform3D.IDENTITY; casti[q] = _slij(w); w.free()
		casti[""] = _slij(r); kde[""] = Transform3D.IDENTITY; r.free(); _sl[kl] = [casti, kde]
	var o := Node3D.new()
	for q: String in _sl[kl][0]: var i := MeshInstance3D.new(); i.mesh = _sl[kl][0][q]; i.name = q if q != "" else "telo"; o.add_child(i); i.transform = _sl[kl][1][q]
	return o
static var _sl := {}
static func _slij(n: Node3D) -> ArrayMesh:
	var out := ArrayMesh.new(); var st := {}; _collect(n, Transform3D.IDENTITY, st)
	for k in st: (st[k] as SurfaceTool).commit(out); out.surface_set_material(out.get_surface_count() - 1, k)
	return out
static func _collect(n: Node, t: Transform3D, st: Dictionary) -> void:
	if n is Node3D: t = t * n.transform
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.get_active_material(i)
			if not st.has(m): st[m] = SurfaceTool.new(); st[m].begin(Mesh.PRIMITIVE_TRIANGLES)
			var z: bool = Game.mobil or n.mesh.surface_get_array_index_len(i) > 600      # na počítači jen těžší sítě, a mírněji
			st[m].append_from(_zjednodus(n.mesh, i, .22 if Game.mobil else .28) if z else n.mesh, 0 if z else i, t)
	for c in n.get_children(): _collect(c, t, st)

## Síť plochy i ve zjednodušené podobě, kterou připravil import (LOD). Na mobilu ji mají všechny rozseté rostliny, na počítači jen ty těžké.
static func _zjednodus(me: Mesh, i: int, mez := .22) -> ArrayMesh:
	var a := me.surface_get_arrays(i); var d := RenderingServer.mesh_get_surface(me.get_rid(), i); var n: int = a[Mesh.ARRAY_INDEX].size(); var kr := PackedInt32Array(); var sirka := 4 if a[Mesh.ARRAY_VERTEX].size() > 65536 else 2
	for l in d.get("lods", []):
		var b: PackedByteArray = l.index_data; var p := b.size() / sirka; if p < (450 if Game.mobil else 240) or p < n * mez: break
		kr.resize(p); for k in p: kr[k] = b.decode_u16(k * 2) if sirka == 2 else b.decode_u32(k * 4)
	if not kr.is_empty(): a[Mesh.ARRAY_INDEX] = kr
	var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return o
static func tint(n: Node, c: Color) -> void: _inst(n, "odstin", c)
static func flash(n: Node, c: Color) -> void: _inst(n, "zablesk", c)
static func glow(n: Node, s: float) -> void: _inst(n, "zar", s)
## Velká věc, která může stát mezi kamerou a hráčem, má kolem hráče průhled.
static func pruhledna(n: Node) -> void: _inst(n, "pruhledne", 1.0)
static func sat(n: Node, s: float) -> void: _inst(n, "sytost", s)
static func _inst(n: Node, k: String, v: Variant) -> void:
	if n is MeshInstance3D: n.set_instance_shader_parameter(k, v)
	for c in n.get_children(): _inst(c, k, v)
## Střed sítě uzlu v souřadnicích modelu (pro kolize listů).
static func center(n: Node3D) -> Vector3:
	var a := AABB(); var f := true
	for c in ([n] + n.find_children("*", "MeshInstance3D", true, false)):
		if c is MeshInstance3D:
			var t := Transform3D.IDENTITY; var q: Node = c
			while q != n: t = q.transform * t; q = q.get_parent()
			var b: AABB = (n.transform * t) * c.mesh.get_aabb(); a = b if f else a.merge(b); f = false
	return a.get_center()
