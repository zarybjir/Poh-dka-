class_name Vlacek
extends Vec
## Mašinka s vagonky objíždí městečko dokola po kolejích. body = rohy trati [[x, z], ...]. Na vagonku se dá jet. Když někdo stojí na kolejích, mašinka zahouká a počká.
const VOZU := 3
const PALUBA := .5
var _k := Curve3D.new()
var _s := 0.0
var _v := 0.0
var _vozy: Array[Node3D] = []
var _telo: Array[AnimatableBody3D] = []
var _dym: Dym
var _houk := 0.0
func setup() -> void:
	var b: Array = p.body; var n := b.size(); top_level = true; global_transform = Transform3D.IDENTITY
	for i in n:      # zaoblené rohy
		var a := _bod(b[(i - 1 + n) % n]); var c := _bod(b[i]); var d := _bod(b[(i + 1) % n]); var r := 1.7; var u := (a - c).normalized() * r; var w := (d - c).normalized() * r; _k.add_point(c + u, Vector3.ZERO, -u * .56); _k.add_point(c + w, -w * .56, Vector3.ZERO)
	_k.add_point(_k.get_point_position(0)); _k.bake_interval = .15; var l := _k.get_baked_length(); var kus := int(l / .72)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Mats.mesh("prazec"); mm.instance_count = kus; for i in kus: mm.set_instance_transform(i, _misto(i * l / kus))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	for i in VOZU:
		var q := Node3D.new(); add_child(q); var x := Mats.model("masinka" if i == 0 else "vagonek"); q.add_child(x); _vozy.append(q)
		var t_ := AnimatableBody3D.new(); t_.sync_to_physics = false; t_.collision_layer = 1; t_.collision_mask = 0; var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.9, 1.5, .9) if i == 0 else Vector3(1.5, PALUBA, .96); cs.shape = bs; cs.position.y = bs.size.y * .5; t_.add_child(cs); q.add_child(t_); _telo.append(t_)
	_dym = Dym.na(_vozy[0], Vector3(.62, 1.85, 0), .26, 1.8); _s = p.get("stoji", 3.0); _posad()
func _bod(q: Array) -> Vector3: return Vector3(q[0], L.floor_at(q[0], q[1]) + .02, q[1])
func _misto(s: float) -> Transform3D:
	var l := _k.get_baked_length(); var a := _k.sample_baked(fposmod(s, l)); var b := _k.sample_baked(fposmod(s + .2, l)); var d := (b - a).normalized(); return Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), a)
func _posad() -> void: for i in VOZU: _vozy[i].global_transform = _misto(_s - (0.0 if i == 0 else .15 + i * 1.95))
func _naceste() -> bool:
	for u in [1.6, 2.4, 3.2]: var c := _misto(_s + u).origin; for h in L.hraci: if not h.dead and Vector2(h.global_position.x - c.x, h.global_position.z - c.z).length() < .95 and h.global_position.y < c.y + 1.2: return true
	return false
func jezdec(h: Hrac) -> int:
	for i in range(1, VOZU): var q := _vozy[i].global_transform.affine_inverse() * h.global_position; if absf(q.x) < .9 and absf(q.z) < .62 and q.y > PALUBA - .2 and q.y < PALUBA + .4 and h.is_on_floor() and not h.dead: return i
	return -1
func tick(dt: float) -> void:
	var o := on(); _dym.sila = move_toward(_dym.sila, 1.0 if o else 0.0, dt)
	if not o: _v = 0.0; return
	var stop := _naceste(); _v = move_toward(_v, 0.0 if stop else 1.9, dt * (6.0 if stop else 1.0)); _houk -= dt
	if stop and _houk <= 0.0: _houk = 4.0; Zvuk.play("pist", .7, -8, _vozy[0].global_position)
	var kdo := {}; for h in L.hraci: var i := jezdec(h); if i > 0: kdo[h] = [i, _vozy[i].global_transform.affine_inverse() * h.global_position]
	_s += _v * dt; _posad()
	for h: Hrac in kdo: h.global_position = _vozy[kdo[h][0]].global_transform * (kdo[h][1] as Vector3)
	for q in _vozy[0].get_child(0).find_children("k*", "Node3D", true, false): (q as Node3D).rotation.z -= _v * dt * 3.6
	if L.u(_vozy[0].global_position, 8.0) and _v > .5: Zvuk.loop("vlak", .22)
