class_name StavbaSnehulaka
extends Vec
## Závěr 4-2: palác hlídají sněhuláci a pustí jen sněhuláka. Děti kutálením vyrobí tři koule, složí je na sebe a sněhulák ožije.
const R := [.95, .72, .52]
var stred := Vector3.ZERO
var okraj := 7.0
var ks: Array[KouleKutali] = []
var _st := "nic"
var _n := 0
var _kr: MeshInstance3D
var _rekla := false
func setup() -> void:
	enabled = false; stred = L.floor_pos(Vector3(p.stred[0], 0, p.stred[1])); _kr = MeshInstance3D.new(); var k := TorusMesh.new(); k.inner_radius = 1.12; k.outer_radius = 1.26; k.rings = 32; k.ring_segments = 6; _kr.mesh = k; _kr.scale.y = .35; _kr.material_override = Fx.glow_mat(Color("ffd45a"), .9, false); _kr.position.y = .05; add_child(_kr)
func zacalo() -> bool: return _st != "nic"
func vodit() -> Dictionary: return ks[-1].vodit() if ks and not ks[-1].hotova else {"v": self}
func tick(_dt: float) -> void:
	_kr.visible = _st == "hra"; _kr.scale = Vector3(1, .35, 1) * (1.0 + .04 * sin(t * 3.0)); if _st == "nic" and pl().is_on_floor() and (pl().global_position - stred).length() < okraj - .8 and L.ticho(): _uvod()
func _uvod() -> void: _st = "uvod"; L.scena(stred + Vector3.UP * .5); L.zoom = 27.0; L.malba.splash(stred, 14.0, 20.0); await L.cekej(.5); await L.rekni("t42_1"); L.konec_sceny(); L.rada("t42_1", id); _st = "hra"; _dalsi()
func _dalsi() -> void:
	var a := [2.4, 3.9, 1.1][_n] as float; var g := stred + Vector3(cos(a), 0, sin(a)) * 4.4; var q := L.pridej(KouleKutali, g.x, g.z, {}) as KouleKutali; q.s = self; q.cil = R[_n]; q.position.y = stred.y; ks.append(q); L.burst(q.global_position + Vector3.UP * .5, Color(.95, .98, 1), 16); Zvuk.play("dopad", 1.4, -6)
func velka() -> void: if not _rekla: _rekla = true; L.jiskra_pak("t42_2")
## Koule vyskočí na své místo.
func prijmi(q: KouleKutali) -> void:
	var y := 0.0; for i in _n: y += R[i] * 1.6
	var a := q.global_position; var g := global_position + Vector3.UP * y; _n += 1; Zvuk.play("skok_houba", 1.1); var w := q.create_tween(); w.tween_method(func(k: float): q.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * .9, 0.0, 1.0, L.dl(.5)); await w.finished; q.pop(1.2); Zvuk.play("dopad", 1.1); L.dust(global_position, 10); L.burst(g + Vector3.UP * .5, Color(1, .95, .7), 18, "hvezda")
	if _n == 1: solid(Vector3(1.5, 2.6, 1.5), Vector3(0, 1.3, 0))
	if _n < 3: await get_tree().create_timer(L.dl(.5), false).timeout; _dalsi()
	else: _ozije()
func _ozije() -> void:
	_st = "konec"; await get_tree().create_timer(.7, false).timeout; L.scena(global_position + Vector3.UP * 1.2); L.zoom = 20.0; await L.cekej(.4); L.burst(global_position + Vector3.UP * 1.4, Color(1, .95, .8), 44, "hvezda"); Zvuk.play("promena"); L.cam.shake = .3
	for q in ks: q.visible = false
	var r := L.objev("snehulak", global_position.x, global_position.z, Level.VOID, "snehulak"); await L.cekej(.4); r.create_tween().tween_property(r, "scale", Vector3.ONE * 1.45, L.dl(.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); r.pose = "jasa"; L.fountain(global_position + Vector3.UP * 2.0); await L.cekej(.6); await L.rekni("t42_3"); L.malba.splash(stred, 34.0, 14.0)
	for q in L.things: if is_instance_valid(q) and q is Host and q.p.get("hlida", false): q.rig.squash(.4); q.rig.pose = "jasa"
	await L.rekni("t42_4"); L.herci.erase("snehulak"); L.konec_sceny(); flag(); L.dojdi(r, global_position.x + 3.3, global_position.z - 1.8, 1.6)
## Automat koule dokutálí tělem: postaví se za kouli proti cíli a tlačí.
func resit(b: Bot) -> void:
	await b.until(func(): return _st == "hra" and not L.talking and ks.size() > 0, 40.0, "sněhulák"); var n := 0
	while b.fail == "" and _st == "hra" and n < 9000:
		n += 1; if ks.is_empty() or ks[-1].hotova: b.stop(); await b.tick(); continue
		var q := ks[-1]; var g := global_position if q.dost() else stred + (Vector3(4.0, 0, 2.5) if (n / 200) % 2 == 0 else Vector3(-4.0, 0, 2.5)); var d := (g - q.global_position) * Vector3(1, 0, 1); d = d.normalized(); var za := q.global_position - d * (q.r + .3); var o := (za - b.pos()) * Vector3(1, 0, 1); var k := (q.global_position - b.pos()) * Vector3(1, 0, 1)
		if o.length() > .35 and k.normalized().dot(d) < .75: var bok := d.cross(Vector3.UP) * signf(d.cross(Vector3.UP).dot(b.pos() - q.global_position) + .001); var c := q.global_position + bok * (q.r + .9) - d * .4; b._move((((c if k.dot(d) < 0.0 else za) - b.pos()) * Vector3(1, 0, 1)).normalized())
		else: b._move((d * .8 + o.limit_length(1.0) * .6).normalized())
		await b.tick()
	b.stop(); if n >= 9000: b.bad("sněhulák")
	await b.flag(id, 40.0); await b.until(func(): return not L.talking, 40.0)
