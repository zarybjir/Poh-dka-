class_name Kamarad
extends Vec
## Obarvená kaňka je nářadí: dítě ji vezme do náruče, odnese a postaví, kam chce. Podle barvy pak
## r pruží jako trampolína, b chrlí vodu a zvedá, y svítí (ukáže skryté kresby, i když ji dítě nese), g je schod, o hřeje, taví led a spálí trní, p dělá obláček, který popojede tam, kam bylo dítě otočené.
## p: barva, druh (model kaňky), smer (kam obláček letí).
const NEJVIC := 6
var c := ""
var key := "kamarad"
var used := false
var rig: Rig
var nese := false             # někdo ji má v náručí
var _n: Nacrt
var _b: Node3D                # schod
var _l: Node3D
var _hr: Hrac
var _zah := {}
var _vek := 0.0
var _ceka := false           # sloupec vody a obláček se rozjedou, až od kaňky dítě odstoupí, jinak by ho hned odvezly
static func novy(L_: Level, druh: String, barva: String, kde: Vector3, h: Hrac) -> Kamarad:
	var stari := L_.things.filter(func(q): return q is Kamarad and not q.nese); if stari.size() >= NEJVIC: for q in stari: if not q.obsazeny(): q.odlet(); break
	var k := Kamarad.new(); k.L = L_; k.p = {"barva": barva, "druh": druh, "smer": h.dir}; k._hr = h; L_.things.append(k); L_.add_child(k); k.global_position = kde; k.setup(); return k
func setup() -> void:
	c = p.barva; rig = Rig.new(p.druh); add_child(rig); m = rig; rig.rotation.y = -.785; Mats.flash(rig, Color(Hra.c(c), .74)); rig.scale = Vector3.ONE * .3
	if p.druh == "letavka": rig.wings(12, .5)
	if c == "y": var li := OmniLight3D.new(); li.light_color = Color(1, .84, .42); li.light_energy = .9; li.omni_range = 5.0; li.position.y = .5; add_child(li); L.lamps.append(self); Mats.glow(rig, .2)
	_postav()
## Kaňka stojí na zemi a začne dělat to, co umí její barva.
func _postav() -> void:
	nese = false; enabled = true; reach = .3 if c == "r" else 0.0; rig.position = Vector3.ZERO; create_tween().tween_property(rig, "scale", {"g": Vector3(1.75, .95, 1.75), "r": Vector3.ONE * 1.5}.get(c, Vector3.ONE * 1.15), .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ceka = false; if c in ["b", "p"] and L.hraci.any(func(h): return u_mne(h, 1.5 if c == "p" else 1.25, 1.5)): _ceka = true; return
	_ucinek()
func _ucinek() -> void:
	match c:
		"r", "y": pass
		"g":      # schod: metr vysoký
			_b = solid(Vector3(1.1, 1.0, 1.1), Vector3(0, .5, 0), 1); for h in L.hraci: if u_mne(h, 1.0, 1.0): h.global_position.y = global_position.y + 1.05      # kdo stojí na místě, toho zvedne
			_l = Mats.model("list_plosina", true); _l.scale = Vector3(.85, 1, .85); _l.position.y = 1.0; add_child(_l)
		_:
			_n = Nacrt.new(); _n.L = L; _n.p = {"barva": c, "h": 2.0, "cekani": 1.6, "rychlost": 1.7}; if c == "p": _n.p.body = [_kam()]
			add_child(_n); if c == "p": _n.top_level = true; _n.global_position = global_position
			_n.setup(); _n.live(false, c); if c == "o": _n.position = Kamera.right() * .85
			if c == "b": rig.position = Kamera.right() * -1.0 - Kamera.up_dir() * .3
func _sbal() -> void:
	for q in [_n, _b, _l]: if is_instance_valid(q): q.queue_free()
	_n = null; _b = null; _l = null
# --- přenášení
func can_use(q: Hrac) -> bool: return q.held == null and enabled and not nese and _vek > .7 and (c != "p" or L.is_floor(q.global_position.x, q.global_position.z)) and not obsazeny_jinym(q)
func obsazeny_jinym(q: Hrac) -> bool: return c in ["g", "b", "p"] and L.hraci.any(func(h): return (h != q or h.global_position.y > global_position.y + .4) and _na_mne(h))
func _na_mne(h: Hrac) -> bool: var o: Vector3 = _n._pl.global_position if _n and _n._pl else global_position; var d := h.global_position - o; return Vector2(d.x, d.z).length() < 1.2 and d.y > .2 and d.y < 3.5
func use(q: Hrac) -> void: q.pick(self)
func picked() -> void:
	nese = true; enabled = false; _ceka = false; _hr = kdo; _sbal(); rig.position = Vector3.ZERO; rig.scale = Vector3.ONE * 1.05; rig.squash(.4); Zvuk.play("kanka_skok", 1.5); flag(); L.set_flag("nesla_kanku", true)
	L.jiskra_say("kan_poloz", true)
## Postaví se kousek před dítě, hod ji pošle dál. Do vody ani do propasti nespadne.
func dropped(d: Vector3, thr: bool) -> void:
	var h := pl_nes(); var a := h.global_position; var g := L.clamp_floor(a, a + d * ((1.7 if c == "p" else 1.35) if thr else .95)); if not L.is_floor(a.x, a.z) or not h.is_on_floor() and a.y - L.floor_at(a.x, a.z) > 1.6: g = h.safe
	if absf(L.floor_at(g.x, g.z) - g.y) > .1: g.y = L.floor_at(g.x, g.z)
	p.smer = d; var s := global_position; var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_method(func(k: float): global_position = s.lerp(g, k) + Vector3.UP * sin(k * PI) * .5, 0.0, 1.0, .28); tw.tween_callback(func(): _postav(); _vek = .3; Zvuk.play("bedna_dopad", 1.5, -10, global_position); L.burst(global_position + Vector3.UP * .4, Hra.c(c), 14); L.set_flag("postavena_kanka", true))
func pl_nes() -> Hrac: return kdo if is_instance_valid(kdo) else pl()
## Obláček letí tam, kam dítě mávlo, nejdál pět metrů a nikdy do stěny.
func _kam() -> Array:
	var a := global_position; var d: Vector3 = p.smer; d.y = 0; d = d.normalized() if d.length() > .1 else Vector3.RIGHT
	for o in [0.0, PI / 2, -PI / 2, PI]:
		var e := d.rotated(Vector3.UP, o); var l := 0.0
		while l < 5.0:
			var q := a + e * (l + 1.4); if L.floor_at(q.x, q.z) > a.y + .3: break
			var v := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + e * l + Vector3.UP * .6, q + Vector3.UP * .6, 1 | 8)); if not v.is_empty(): break
			l += .5
		if l >= 2.0: var g := a + e * l; return [g.x, a.y + .3, g.z]
	return [a.x, a.y + 2.0, a.z]
func obsazeny() -> bool: return L.hraci.any(func(h): return h.global_position.distance_to(_n._pl.global_position if _n and _n._pl else global_position) < 2.2)
func odlet() -> void:
	if nese: return
	L.things.erase(self); L.lamps.erase(self); enabled = false; var q := Motyl.new(); L.add_child(q); q.global_position = global_position + Vector3.UP * .5; q.go(Hra.c(c)); queue_free()
func paintable() -> bool: return not nese
## Další barva kaňku přebarví. Suchý štětec ji jen polechtá, aby dítě o svoje nářadí nepřišlo omylem při odhánění jiné kaňky.
func painted(q: Hrac) -> void:
	if _vek < .7 or obsazeny() and c in ["g", "p", "b"] and q.global_position.y > global_position.y + .5: return
	if q.color == c or q.color == "": rig.squash(.4); Zvuk.play("kanka_skok", 1.5); return
	Zvuk.play("rozliti", 1.3, -4); L.burst(global_position + Vector3.UP * .5, Hra.c(q.color), 18); L.things.erase(self); L.lamps.erase(self); enabled = false; Kamarad.novy(L, p.druh, q.color, global_position, q); queue_free()
func tick(dt: float) -> void:
	if nese: rig.rotation.z = sin(t * 7.0) * .07; return
	rig.rotation.z = 0.0
	_vek += dt; if fmod(_vek, .5) < dt and L._spech(): odlet(); return      # při souboji a honičce by překážela
	if _ceka:
		if not L.hraci.any(func(h): return u_mne(h, 1.5 if c == "p" else 1.25, 1.5)): _ceka = false; _ucinek()
		return
	match c:
		"r":
			for h in L.hraci:
				var d := h.global_position - global_position
				if Vector2(d.x, d.z).length() < .8 and d.y > .25 and d.y < 1.15 and h.velocity.y <= .5 and not h.dead: h.bounce(10.4); Zvuk.play("skok_houba", 1.3); rig.squash(-.6); Game.rumble(.2, .3, .12)
		"b": if int(t * 2.0) != int((t - dt) * 2.0) and near(6.0): rig.squash(.12)
		"p": if _n and _n._pl: var o: Vector3 = _n._pl.global_position; global_position = o; rig.position = Kamera.right() * .8 - Vector3.UP * .02      # letí s obláčkem, takže ji jde vzít i na druhém břehu
		"o":
			for h in L.hraci:
				_zah[h] = _zah.get(h, 0.0) + dt if u_mne(h, 2.0) else 0.0
				if _zah[h] > 1.4: _zah[h] = -14.0; if h.heal(): Zvuk.play("srdicko"); L.burst(h.global_position + Vector3.UP * 1.2, Color(1, .4, .5), 10)
	if c != "g" and c != "p" and fmod(t, 2.4) < dt and near(8.0): rig.squash(.18)
