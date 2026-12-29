class_name Teren
extends Node3D
## Staví terén z buněk 1×1 m. Obrys každé výšky je vyhlazený (rohy zaoblené), hrana má travnatý převis.
## Buňky: cells[Vector2i] = [výška, typ]; typ 0 základ, 1 cesta, 2 dlažba. Díry: holes[Vector2i] = výška hladiny (NAN = propast).
static var SUB: int:       # dílků na metr hrany, na mobilu méně
	get: return 3 if Game.mobil else 4
const R := .46
var cells := {}
var holes := {}
var out := {}            # okolí: Vector2i -> výška
var styl := {}
var vyhledy: Array = []   # [střed Vector2, poloměr, délka klínu]: okolí tu ustoupí, ať je vidět do dálky
var flats: Array = []     # [x, z, poloměr] srovnaná místa v okolí pro stavby
var bounds := Rect2i()
var mapa_img: Image
var mat: ShaderMaterial
var _n := FastNoiseLite.new()
var _H := PackedFloat32Array()
var _w := 0
var _h := 0
var _ox := 0
var _oz := 0
const VOID := -1000.0
const VRST := .28        # tloušťka vrstvy papíru
static var VR: float:      # jak vysoké vrstvy se opravdu staví, na mobilu méně
	get: return .42 if Game.mobil else VRST

func height(x: float, z: float) -> float:
	var c = cells.get(Vector2i(floori(x), floori(z)))
	return c[0] if c != null else VOID
func any_height(x: float, z: float) -> float: var k := Vector2i(floori(x), floori(z)); return cells[k][0] if cells.has(k) else out.get(k, 0.0)
func is_floor(x: float, z: float) -> bool: return cells.has(Vector2i(floori(x), floori(z)))

## Okolí koridoru: od kamery dál stoupá, ke kameře klesá.
func surroundings(far := 9, near := 6) -> void:
	var s: Dictionary = styl; var q: Array = []; var dist := {}; var src := {}
	for c in cells: dist[c] = 0; src[c] = c; q.append(c)
	for c in holes: dist[c] = 0; src[c] = c; q.append(c)
	var i := 0; var m := maxi(far, near)
	while i < q.size():
		var c: Vector2i = q[i]; i += 1
		if dist[c] >= m: continue
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var e: Vector2i = c + d
			if not dist.has(e): dist[e] = dist[c] + 1; src[e] = src[c]; q.append(e)
	var up: float = s.get("okoli_nahoru", 1.0); var fw: float = s.get("okoli_skok", 1.0)
	for c in dist:
		if dist[c] == 0: continue
		var a: Vector2i = src[c]; var v := Vector2(c - a); var h0: float = cells[a][0] if cells.has(a) else _hole_ref(a)
		var side := (v.x * -.707 + v.y * .707) / maxf(v.length(), .01)   # + = ke kameře
		var d := v.length(); var n := _n.get_noise_2d(c.x * 6.0, c.y * 6.0)
		var vy := ve_vyhledu(c)
		if vy:
			if d > (1.5 if side > .25 else 3.5) + n * 1.5: continue
			out[c] = snappedf(h0 - .6 - d * .7 + n * .5, .5)
		elif side > .25:
			if d > near + n * 3.0: continue
			out[c] = snappedf(h0 - s.get("okoli_dolu", 1.0) * (.7 + d * .55) + n * 1.2, .5)
		else:
			if d > far + n * 5.0: continue
			out[c] = snappedf(h0 + up * (fw + d * .36 + n * 2.2), 1.0) + .25 if up > 0.0 else snappedf(h0 - .7 - d * .3 + n, .5)
## Leží buňka v kruhu vyhlídky nebo v klínu, kterým je vidět dominanta za ní?
func ve_vyhledu(c: Vector2i, jen_klin := false) -> bool:
	for v in vyhledy:
		var q: Vector2 = Vector2(c) - v[0]; var dal := (q.x - q.y) * .707
		if not jen_klin and q.length() < v[1] or dal > 0.0 and dal < v[2] and absf(q.x + q.y) * .707 < 8.0 + dal * .3: return true
	return false
## Terasy užší než dvě buňky se slijí se sousedy; břehy vody musí být nad hladinou.
func _smooth() -> void:
	for pass_ in 3:
		var nw := {}
		for c: Vector2i in out:
			var v: float = out[c]; var cnt := {}
			for i in [-1, 0, 1]: for j in [-1, 0, 1]: var q = out.get(c + Vector2i(i, j)); if q != null: cnt[q] = cnt.get(q, 0) + 1
			if cnt.get(v, 0) >= 5: continue
			var b := v; for k in cnt: if cnt[k] > cnt.get(b, 0) or (cnt[k] == cnt.get(b, 0) and k < b): b = k
			nw[c] = b
		for c in nw: out[c] = nw[c]
	for c in holes:
		if is_nan(holes[c]): continue
		for i in [-1, 0, 1]: for j in [-1, 0, 1]: var e: Vector2i = c + Vector2i(i, j); if out.has(e): out[e] = maxf(out[e], holes[c] + .4)
func _hole_ref(a: Vector2i) -> float:
	var h: float = holes[a]; return h + .6 if not is_nan(h) else 0.0

func _idx(x: int, z: int) -> float:
	x -= _ox; z -= _oz
	return _H[z * _w + x] if x >= 0 and z >= 0 and x < _w and z < _h else VOID
## Zaoblená příslušnost bodu k oblasti s výškou >= h.
func _f(x: float, z: float, h: float) -> float:
	var x0 := floori(x - R); var x1 := floori(x + R); var z0 := floori(z - R); var z1 := floori(z + R)
	var fx := (x + R - x1) / (2.0 * R) if x1 != x0 else 1.0; var fz := (z + R - z1) / (2.0 * R) if z1 != z0 else 1.0
	var s := 0.0
	if _idx(x1, z1) >= h: s += fx * fz
	if x1 != x0 and _idx(x0, z1) >= h: s += (1.0 - fx) * fz
	if z1 != z0 and _idx(x1, z0) >= h: s += fx * (1.0 - fz)
	if x1 != x0 and z1 != z0 and _idx(x0, z0) >= h: s += (1.0 - fx) * (1.0 - fz)
	return s
func _fn(x: float, z: float, h: float) -> float:
	var s := _f(x, z, h)
	return s + _n.get_noise_2d(x * 40.0, z * 40.0) * .10 if s > .02 and s < .98 else s

class Buf:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var i := PackedInt32Array()
	func bod(p: Vector3, q: Vector3, b: Color) -> void: v.append(p); n.append(q); c.append(b)
## Síť se počítá po čtvercích (dílech) na všech jádrech zároveň. Pro každou buňku stačí nejnižší a nejvyšší soused: podle nich se pozná, kterých výšek se týká.
var _dily := []             # [Rect2i buněk, hotová síť]
var _vysky := []
var _mn := PackedFloat32Array()
var _mx := PackedFloat32Array()
var _dno := -5.0
func _priprav() -> void:
	_mn.resize(_w * _h); _mx.resize(_w * _h); _mx.fill(VOID)
	for z in range(1, _h - 1):
		for x in range(1, _w - 1):
			var i := z * _w + x; var a := _H[i]; var b := a
			for q: int in [i - _w - 1, i - _w, i - _w + 1, i - 1, i + 1, i + _w - 1, i + _w, i + _w + 1]:
				var h := _H[q]
				if h < a: a = h
				elif h > b: b = h
			_mn[i] = a; _mx[i] = b
	var d := Vector2i(12, 12) if Game.mobil else Vector2i(16, 24); _dily.clear()
	for z in range(floori(float(_oz) / d.y), floori(float(_oz + _h) / d.y) + 1): for x in range(floori(float(_ox) / d.x), floori(float(_ox + _w) / d.x) + 1): _dily.append([Rect2i(x * d.x, z * d.y, d.x, d.y).intersection(Rect2i(_ox + 1, _oz + 1, _w - 2, _h - 2)), null])
func _dil(k: int) -> void:
	var r: Rect2i = _dily[k][0]; var u := Buf.new(); var vs := PackedFloat32Array()
	for cz in range(r.position.y, r.end.y):
		for cx in range(r.position.x, r.end.x):
			var i := (cz - _oz) * _w + cx - _ox; var mx := _mx[i]
			if mx == VOID: continue
			var mn := _mn[i]
			if mn == mx: _quad(u, cx, cz, mx); continue
			vs.clear()      # výšky v sousedství odshora: jen u nich se tu obrys mění, stěna mezi nimi je vcelku
			for q: int in [i - _w - 1, i - _w, i - _w + 1, i - 1, i, i + 1, i + _w - 1, i + _w, i + _w + 1]: if _H[q] != VOID and not vs.has(_H[q]): vs.append(_H[q])
			vs.sort(); vs.reverse()
			for li in vs.size():
				var h := vs[li]
				if h == mn: _quad(u, cx, cz, h)
				else: _march(u, cx, cz, h, vs[li + 1] if li + 1 < vs.size() else minf(_dno, h - .1), vs[li - 1] if li > 0 else 9999.0)
	if u.v.is_empty(): return
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = u.v; ar[Mesh.ARRAY_NORMAL] = u.n; ar[Mesh.ARRAY_COLOR] = u.c; ar[Mesh.ARRAY_INDEX] = u.i
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); _dily[k][1] = me
## Spustí f(0 … n-1) na všech jádrech a počká.
static func vsechna(f: Callable, n: int) -> void: WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(f, n, -1, true))

func build() -> void:
	_n.seed = styl.get("seed", 7); _n.frequency = .02; _n.fractal_octaves = 2
	if out.is_empty() and styl.get("okoli", true): surroundings(styl.get("okoli_daleko", 9), styl.get("okoli_blizko", 6))
	_smooth()
	for f in flats:
		var k := Vector2i(floori(f[0]), floori(f[1])); var h: float = out.get(k, cells[k][0] if cells.has(k) else 0.0) if f[3] == null else f[3]
		for i in range(-ceili(f[2]), ceili(f[2]) + 1):
			for j in range(-ceili(f[2]), ceili(f[2]) + 1):
				var c := k + Vector2i(i, j)
				if Vector2(i, j).length() <= f[2] and not cells.has(c) and not holes.has(c): out[c] = h
	var a := Vector2i(99999, 99999); var b := -a
	for d in [cells, holes, out]:
		for c in d: a = a.min(c); b = b.max(c)
	_ox = a.x - 2; _oz = a.y - 2; _w = b.x - a.x + 5; _h = b.y - a.y + 5; bounds = Rect2i(_ox, _oz, _w, _h)
	_H.resize(_w * _h); _H.fill(VOID)
	for c in cells: _H[(c.y - _oz) * _w + c.x - _ox] = cells[c][0]
	for c in out: _H[(c.y - _oz) * _w + c.x - _ox] = out[c]
	var hs := {}
	for h in _H: hs[h] = true
	hs.erase(VOID); var levels := hs.keys(); levels.sort()
	_vysky = levels; _dno = styl.get("dno", -5.0); Game.cas("    obrys"); _priprav(); Game.cas("    sousedé"); vsechna(_dil, _dily.size()); Game.cas("    síť, %d dílů" % _dily.size())
	_mapa(); Game.cas("    mapa")
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/teren%s%s.gdshader" % ["_mobil" if Game.mobil else "", "_oslava" if styl.has("zony") else ""]); mat = mt
	if styl.has("zony"): mt.set_shader_parameter("zon", styl.zony.size()); mt.set_shader_parameter("zony", PackedVector4Array(styl.zony))
	for k in ["zaklad", "cesta", "dlazba", "bok"]: mt.set_shader_parameter("t_" + k, Mats.tex(styl.get(k, {"zaklad": "trava", "cesta": "cesta", "dlazba": "kamen", "bok": "skala"}[k])))
	for k in ["odstin_zaklad", "odstin_bok", "odstin_venku", "odstin_cesta", "lem_cesty", "roztrepeni", "lesk", "led"]:
		if styl.has(k): mt.set_shader_parameter(k, styl[k])
	var vv: Array = styl.get("vrstvy", []); for i in vv.size(): mt.set_shader_parameter("v%d" % i, vv[i])
	mt.set_shader_parameter("hmota", int(styl.get("hmota", 0)))
	mt.set_shader_parameter("mapa", ImageTexture.create_from_image(mapa_img)); mt.set_shader_parameter("mapa_rect", Vector4(_ox, _oz, 1.0 / _w, 1.0 / _h))
	for q in _dily: if q[1]: q[1].surface_set_material(0, mt); var mi := MeshInstance3D.new(); mi.mesh = q[1]; add_child(mi)
	_dily.clear()
	if Game.args.has("otisk"): _otisk()
	Game.cas("    vložení"); _collision()
## Otisk sítě a mapy: po úpravě výpočtu musí vyjít stejný.
func _otisk() -> void:
	var n := 0; var a := 0.0; var b := 0.0; var c := 0.0; var bo := 0
	for m in get_children():
		if not m is MeshInstance3D: continue
		var ar: Array = m.mesh.surface_get_arrays(0); var v: PackedVector3Array = ar[0]; var nn: PackedVector3Array = ar[1]; var cc: PackedColorArray = ar[3]; bo += v.size(); var ix = ar[Mesh.ARRAY_INDEX]; if ix == null or ix.is_empty(): ix = range(v.size())
		n += ix.size() / 3
		for i in ix: var q := v[i]; a += q.x * q.y + q.z; b += nn[i].x * q.z + nn[i].y; c += cc[i].r + cc[i].g * q.x + cc[i].b
	var f := FileAccess.open("user://mapa_%s.bin" % Game.args.get("jm", "x"), FileAccess.WRITE); f.store_buffer(mapa_img.get_data())
	print("res://otisk %d trojúhelníků, %d bodů, součty %.1f %.1f %.1f" % [n, bo, a, b, c])
func _quad(u: Buf, x: float, z: float, h: float) -> void:
	var e := .02; var y := h - .004; var U := Vector3.UP; var C := Color(1, 1, 0)      # přesah kryje spáry
	_q(u, Vector3(x - e, y, z - e), Vector3(x + 1 + e, y, z - e), Vector3(x + 1 + e, y, z + 1 + e), Vector3(x - e, y, z + 1 + e), U, U, U, U, C, C, C, C)

func _march(u: Buf, cx: int, cz: int, h: float, hp: float, hn: float) -> void:
	var SUB := Teren.SUB
	var st := 1.0 / SUB; var F := PackedFloat32Array(); F.resize((SUB + 1) * (SUB + 1))
	for j in SUB + 1:
		for i in SUB + 1: F[j * (SUB + 1) + i] = _fn(cx + i * st, cz + j * st, h) - .5
	for j in SUB:
		for i in SUB:
			var x := cx + i * st; var z := cz + j * st
			var o := j * (SUB + 1) + i; var f0 := F[o]; var f1 := F[o + 1]; var f2 := F[o + SUB + 2]; var f3 := F[o + SUB + 1]
			if f0 < 0.0 and f1 < 0.0 and f2 < 0.0 and f3 < 0.0: continue
			var f := [f0, f1, f2, f3]
			var p := [Vector3(x, h, z), Vector3(x + st, h, z), Vector3(x + st, h, z + st), Vector3(x, h, z + st)]
			var poly: Array[Vector3] = []; var cut: Array[Vector3] = []
			for k in 4:
				var k2 := (k + 1) % 4; var ins: bool = f[k] >= 0.0; var ins2: bool = f[k2] >= 0.0
				if ins: poly.append(p[k])
				if ins != ins2:
					var c: Vector3 = p[k].lerp(p[k2], f[k] / (f[k] - f[k2])); poly.append(c); cut.append(c)
			if poly.size() < 3: continue
			var kr := PackedFloat32Array(); var videt := hn > 9000.0      # co leží celé pod vyšším patrem, se nestaví
			for q in poly: var w := _f(q.x, q.z, hn) if hn < 9000.0 else 0.0; kr.append(1.0 - smoothstep(.28, .5, w)); videt = videt or w < .62
			if videt:
				var m := u.v.size(); for k in poly.size(): u.bod(poly[k], Vector3.UP, Color(kr[k], 1, 0))
				for k in range(1, poly.size() - 1): u.i.append(m); u.i.append(m + k); u.i.append(m + k + 1)
			if cut.size() == 2: _wall(u, cut[0], cut[1], h, hp, hn)
			elif cut.size() == 4: _wall(u, cut[0], cut[1], h, hp, hn); _wall(u, cut[2], cut[3], h, hp, hn)
func _grad(p: Vector3, h: float) -> Vector3:
	var e := .2; var g := Vector3(_f(p.x - e, p.z, h) - _f(p.x + e, p.z, h), 0, _f(p.x, p.z - e, h) - _f(p.x, p.z + e, h))
	return g.normalized() if g.length_squared() > 1e-8 else Vector3.RIGHT
func _off(p: Vector3, y: float) -> float:
	return (_n.get_noise_3d(p.x * 28.0, y * 34.0, p.z * 28.0)) * .22 + .02
func _wall(u: Buf, a: Vector3, b: Vector3, h: float, hp: float, hn: float) -> void:
	var ga := _grad(a, h); var gb := _grad(b, h)
	if (b - a).cross(Vector3.UP).dot(ga + gb) < 0.0: var t := a; a = b; b = t; t = ga; ga = gb; gb = t
	if int(styl.get("hmota", 0)) > 0: _stena(u, a, b, ga, gb, h, hp, hn); return
	var bot: float = styl.get("dno", -5.0); var vr := VR
	if ga.dot(Kamera.DIR) < -.2 and gb.dot(Kamera.DIR) < -.2: vr = 1000.0      # odvrácená stěna: kamera se neotáčí, stačí jedna plocha pro stín
	var n := maxi(1, roundi((h - hp) / vr)); var ph := float(styl.get("vrch", 0.0)) - h; var oa_ := 0.0; var ob_ := 0.0; var ta := 0.0; var tb := 0.0; var U := Vector3.UP; var k := .5 if hp <= bot + .01 else 1.0
	for i in n:                                      # vrstvy papíru: každá trčí jinak daleko a má mezi sebou římsu
		var ya := h - (h - hp) * (float(i) / n); var yb := h - (h - hp) * (float(i + 1) / n); var wa := 0.0; var wb := 0.0; var l := absi(roundi((ph + i * vr) / VRST)) % 40
		var ea := _off(a, i * 1.7 + h) + i * .012; var eb := _off(b, i * 1.7 + h) + i * .012
		if i < n - 1: wa = _n.get_noise_2d(a.x * 60.0, a.z * 60.0 + i * 37.0) * .07; wb = _n.get_noise_2d(b.x * 60.0, b.z * 60.0 + i * 37.0) * .07
		var g0 := clampf(.45 + .55 * (ya - hp) / maxf(h - hp, .01) * k + (1.0 - k) * .3, 0, 1); var g1 := clampf(.45 + .55 * (yb - hp) / maxf(h - hp, .01) * k + (1.0 - k) * .3, 0, 1); var c0 := Color(0, g0, l * 6 / 255.0, 0)
		var p0 := Vector3(a.x, ya + ta, a.z) + ga * ea; var p1 := Vector3(b.x, yb + wb, b.z) + gb * eb; var p2 := Vector3(b.x, ya + tb, b.z) + gb * eb; var p3 := Vector3(a.x, yb + wa, a.z) + ga * ea
		if i > 0: _q(u, Vector3(a.x, ya + ta, a.z) + ga * oa_, Vector3(b.x, ya + tb, b.z) + gb * ob_, p2, p0, U, U, U, U, c0, c0, c0, c0)
		_q(u, p0, p2, p1, p3, ga, gb, gb, ga, c0, c0, Color(0, g1, l * 6 / 255.0, 1), Color(0, g1, l * 6 / 255.0, 1)); oa_ = ea; ob_ = eb; ta = wa; tb = wb
	_previs(u, a, b, ga, gb, h, hp, hn, _off(a, h), _off(b, h))
## Stěna z hmoty světa: řez se opakuje po metru výšky, takže patra navazují i přes různě vysoké terasy.
## Body řezu [hloubka pod celým metrem, vyložení], hladke = zaoblené normály.
const REZ := {
	1: [[0, .02], [.33, .02], [.36, .11], [.44, .11], [.47, .02], [.83, .02], [.86, .09], [.94, .09], [.97, .02], [1, .02]],
	2: [[0, .17], [.03, .18], [.09, .08], [.28, .0], [.5, -.02], [.5, .17], [.53, .18], [.59, .08], [.78, .0], [1, -.02]],
	3: [[0, .07], [.5, .07], [.5, .0], [1, .0]],
	4: [[0, .0], [.05, .10], [.13, .17], [.25, .20], [.37, .17], [.45, .10], [.5, .0], [.55, .10], [.63, .17], [.75, .20], [.87, .17], [.95, .10], [1, .0]],
	5: [[0, .10], [.047, .10], [.047, .02], [.313, .02], [.313, .10], [.396, .10], [.396, .02], [.604, .02], [.604, .10], [.687, .10], [.687, .02], [.953, .02], [.953, .10], [1, .10]],
}
func _vylozeni(r: Array, t: float) -> float:
	for i in range(1, r.size()): if t <= r[i][0] and r[i][0] > r[i - 1][0]: return lerpf(r[i - 1][1], r[i][1], (t - r[i - 1][0]) / (r[i][0] - r[i - 1][0]))
	return r[-1][1]
func _stena(u: Buf, a: Vector3, b: Vector3, ga: Vector3, gb: Vector3, h: float, hp: float, hn: float) -> void:
	var hm: int = styl.hmota; var r: Array = REZ[hm]; var hladke := hm in [1, 4]; var cov := maxf(_f(a.x, a.z, hn), _f(b.x, b.z, hn)) if hn < 9000.0 else 0.0; var volna := cov <= .12
	var body: Array = [[h, _vylozeni(r, ceilf(h) - h)]]; var m := ceilf(h)      # [výška, vyložení] shora dolů
	var zady := ga.dot(Kamera.DIR) < -.2 and gb.dot(Kamera.DIR) < -.2      # odvrácená stěna: kamera se neotáčí, stačí rovná
	var plit := h - 2.0 if Game.mobil else -1e9      # na telefonu má reliéf jen horní část stěny, níž zůstává vzor
	while m > maxf(hp, plit) and not zady:
		for q in r:
			var y: float = m - q[0]
			if y < h - .001 and y > hp + .001 and not (q[0] == 1 and hm != 2 and hm != 3): body.append([y, q[1]])
		m -= 1.0
	body.append([hp, _vylozeni(r, ceilf(hp + .0001) - hp)]); var no: Array = []
	for i in body.size() - 1: var dy: float = body[i][0] - body[i + 1][0]; var d: float = body[i + 1][1] - body[i][1]; no.append(Vector2(dy, d).normalized() if dy > .0005 or absf(d) > .0005 else Vector2(1, 0))
	var mx := clampf((h - hp) * .5, 0, 1) if volna else 0.0; var sa := .20 * _f(a.x + ga.x * .5, a.z + ga.z * .5, hp); var sb := .20 * _f(b.x + gb.x * .5, b.z + gb.z * .5, hp)      # stín u paty jen tam, kde pod stěnou opravdu je zem
	for i in body.size() - 1:
		var y0: float = body[i][0]; var y1: float = body[i + 1][0]; var o0: float = body[i][1]; var o1: float = body[i + 1][1]; var n0: Vector2 = no[i]; var n1: Vector2 = no[i]
		if hladke and i > 0 and n0.dot(no[i - 1]) > .1: n0 = (n0 + no[i - 1]).normalized()
		if hladke and i < no.size() - 1 and n1.dot(no[i + 1]) > .1: n1 = (n1 + no[i + 1]).normalized()
		var t0 := 1.0 - smoothstep(0.0, .9, y0 - hp); var t1 := 1.0 - smoothstep(0.0, .9, y1 - hp); var h0 := clampf((h - y0) * .5, 0, 1) if volna else 1.0; var h1 := clampf((h - y1) * .5, 0, 1) if volna else 1.0
		_q(u, Vector3(a.x, y0, a.z) + ga * o0, Vector3(b.x, y0, b.z) + gb * o0, Vector3(b.x, y1, b.z) + gb * o1, Vector3(a.x, y1, a.z) + ga * o1, ga * n0.x + Vector3.UP * n0.y, gb * n0.x + Vector3.UP * n0.y, gb * n1.x + Vector3.UP * n1.y, ga * n1.x + Vector3.UP * n1.y, Color(0, .92 - sa * t0, h0, mx), Color(0, .92 - sb * t0, h0, mx), Color(0, .92 - sb * t1, h1, mx), Color(0, .92 - sa * t1, h1, mx))
	if not volna: return
	var o: float = body[0][1]; var C := Color(1, 1, 0); var U := Vector3.UP
	if o > .0: _q(u, a + U * .004, b + U * .004, b + gb * o + U * .004, a + ga * o + U * .004, U, U, U, U, C, C, C, C)
	if hm == 1 or hm == 3: _previs(u, a, b, ga, gb, h, hp, hn, o - .05, o - .05)
func _previs(u: Buf, a: Vector3, b: Vector3, ga: Vector3, gb: Vector3, h: float, hp: float, hn: float, za: float, zb: float) -> void:
	# převis: jen kde nad hranou nestojí další patro
	var cov := maxf(_f(a.x, a.z, hn), _f(b.x, b.z, hn)) if hn < 9000.0 else 0.0
	if cov > .12 or h - hp < .2: return
	var pv: float = styl.get("previs", 1.0)
	if pv <= 0.0: return
	var da := (.10 + .16 * absf(_n.get_noise_2d(a.x * 190.0, a.z * 190.0) * 2.2)) * pv; var db := (.10 + .16 * absf(_n.get_noise_2d(b.x * 190.0, b.z * 190.0) * 2.2)) * pv
	var oa := za + .09; var ob := zb + .09; var U := Vector3.UP
	var a0 := a + U * .012; var b0 := b + U * .012; var a1 := a + ga * oa * .75 - U * .015; var b1 := b + gb * ob * .75 - U * .015
	var a2 := a + ga * (oa + .03) - U * .09; var b2 := b + gb * (ob + .03) - U * .09; var a3 := a + ga * (oa - .01) - U * (.09 + da); var b3 := b + gb * (ob - .01) - U * (.09 + db)
	var n1a := (ga * .5 + U).normalized(); var n1b := (gb * .5 + U).normalized(); var n2a := (ga + U * .35).normalized(); var n2b := (gb + U * .35).normalized()
	var C1 := Color(1, 1, 0); var C2 := Color(1, .85, 0); var C3 := Color(1, .35, 0)
	_q(u, a0, b0, b1, a1, U, U, n1b, n1a, C1, C1, C1, C1); _q(u, a1, b1, b2, a2, n1a, n1b, n2b, n2a, C1, C1, C2, C2); _q(u, a2, b2, b3, a3, n2a, n2b, gb, ga, C2, C2, C3, C3)
func _q(u: Buf, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var m := u.v.size(); u.bod(a, na, ca); u.bod(b, nb, cb); u.bod(c, nc, cc); u.bod(d, nd, cd); u.i.append(m); u.i.append(m + 1); u.i.append(m + 2); u.i.append(m); u.i.append(m + 2); u.i.append(m + 3)

func _typ(x: int, z: int, t: int) -> float:
	var c = cells.get(Vector2i(x, z)); return 1.0 if c != null and c[1] == t else 0.0
func _mapa() -> void:
	var rad := []; rad.resize(_h); vsechna(func(j: int): rad[j] = _mapa_radek(_oz + j), _h)
	var b := PackedByteArray(); for q in rad: b.append_array(q)
	mapa_img = Image.create_from_data(_w * 4, _h * 4, false, Image.FORMAT_RGBA8, b)
func _mapa_radek(z: int) -> PackedByteArray:
	var s := 4; var o := PackedByteArray(); o.resize(_w * s * s * 4); var ra := _w * s * 4; var r := .75
	for i in _w * s * s: o[i * 4 + 1] = 255
	for x in range(_ox, _ox + _w):
		var h := _idx(x, z)
		if h == VOID: continue
		var ok := []; var neco := false      # sousedé: [typ buňky nebo -1, je výš]
		for zz in range(z - 1, z + 2): for xx in range(x - 1, x + 2):
			var k = cells.get(Vector2i(xx, zz)); var vys := _idx(xx, zz) > h + .3; ok.append([k[1] if k != null else -1, vys]); neco = neco or k != null or vys
		if not neco: continue
		for j in s:
			var pz := (j + .5) / s
			for i in s:
				var px := (i + .5) / s; var c := Color(0, 1, 0, 0)
				for v in range(floori(pz - r), floori(pz + r) + 1):
					var wz := minf(pz + r, v + 1.0) - maxf(pz - r, v)
					for w_ in range(floori(px - r), floori(px + r) + 1):
						var w := (minf(px + r, w_ + 1.0) - maxf(px - r, w_)) * wz / (4.0 * r * r); var k: Array = ok[(v + 1) * 3 + w_ + 1]
						if k[0] >= 0:
							c.a += w
							if k[0] == 1: c.r += w
							elif k[0] == 2: c.b += w
						if k[1]: c.g -= w * 1.5
				var m := j * ra + ((x - _ox) * s + i) * 4; o[m] = clampi(int(c.r * 255.0), 0, 255); o[m + 1] = clampi(int(c.g * 255.0), 0, 255); o[m + 2] = clampi(int(c.b * 255.0), 0, 255); o[m + 3] = clampi(int(c.a * 255.0), 0, 255)
	return o

func _collision() -> void:
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; add_child(body)
	var bot: float = styl.get("dno", -5.0)
	var by := {}
	for c in cells: by.get_or_add(cells[c][0], {})[c] = true
	var near := {}   # okolí jen v těsném sousedství
	for c in out:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if cells.has(c + d) or holes.has(c + d): by.get_or_add(out[c], {})[c] = true; near[c] = true; break
	for h in by:
		for r in _rects(by[h]): _box(body, r, bot - 1.0, h)
	# neviditelné zábrany kolem koridoru
	var wb := StaticBody3D.new(); wb.collision_layer = 16; wb.collision_mask = 0; add_child(wb)
	for r in _rects(near): _box(wb, r, bot - 1.0, 60.0)
func _rects(s: Dictionary) -> Array:
	var ks := s.keys(); ks.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x)); var used := {}; var o := []
	for c: Vector2i in ks:
		if used.has(c): continue
		var w := 1
		while s.has(c + Vector2i(w, 0)) and not used.has(c + Vector2i(w, 0)): w += 1
		var d := 1; var ok := true
		while ok:
			for i in w:
				var e := c + Vector2i(i, d)
				if not s.has(e) or used.has(e): ok = false; break
			if ok: d += 1
		for j in d:
			for i in w: used[c + Vector2i(i, j)] = true
		o.append(Rect2i(c.x, c.y, w, d))
	return o
func _box(b: Node, r: Rect2i, y0: float, y1: float) -> void:
	y0 = minf(y0, y1 - 1.0)
	var s := CollisionShape3D.new(); var q := BoxShape3D.new(); q.size = Vector3(r.size.x, y1 - y0, r.size.y); s.shape = q
	s.position = Vector3(r.position.x + r.size.x * .5, (y0 + y1) * .5, r.position.y + r.size.y * .5); b.add_child(s)
