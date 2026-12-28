class_name Kamarad
extends Vec
## Obarvená kaňka. Má zase svou barvu, už se nezlobí a pomáhá podle ní:
## r pruží, b chrlí vodu a zvedá, y svítí a letí s dětmi (u ní se ukážou skryté kresby), g vyroste jako schod, o hřeje, p dělá obláček, který popojede tam, kam dítě mávlo.
## p: barva, druh (model kaňky), smer (kam obláček letí). Kaňka zůstává, kde ji děti obarvily, stačí ji na správné místo nalákat.
const NEJVIC := 6
var c := ""
var rig: Rig
var _n: Nacrt
var _hr: Hrac
var _zah := {}
var _vek := 0.0
static func novy(L_: Level, druh: String, barva: String, kde: Vector3, h: Hrac) -> Kamarad:
	var stari := L_.things.filter(func(q): return q is Kamarad); if stari.size() >= NEJVIC: for q in stari: if not q.obsazeny(): q.odlet(); break
	var k := Kamarad.new(); k.L = L_; k.p = {"barva": barva, "druh": druh, "smer": h.dir}; k._hr = h; L_.things.append(k); L_.add_child(k); k.global_position = kde; k.setup(); return k
func setup() -> void:
	c = p.barva; rig = Rig.new(p.druh); add_child(rig); m = rig; rig.rotation.y = -.785; Mats.flash(rig, Color(Hra.c(c), .74)); rig.scale = Vector3.ONE * .3; create_tween().tween_property(rig, "scale", {"g": Vector3(1.75, .95, 1.75), "r": Vector3.ONE * 1.5}.get(c, Vector3.ONE * 1.25), .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if p.druh == "letavka": rig.wings(12, .5)
	match c:
		"r": reach = .3
		"g":      # schod: metr vysoký
			var b := solid(Vector3(1.1, 1.0, 1.1), Vector3(0, .5, 0), 1); for h in L.hraci: if u_mne(h, 1.0, 1.0): h.global_position.y = global_position.y + 1.05      # kdo stojí na místě, toho zvedne
			var l := Mats.model("list_plosina", true); l.scale = Vector3(.85, 1, .85); l.position.y = 1.0; add_child(l); b.name = "schod"
		"y": var li := OmniLight3D.new(); li.light_color = Color(1, .84, .42); li.light_energy = .9; li.omni_range = 5.0; li.position.y = .5; add_child(li); L.lamps.append(self); Mats.glow(rig, .2)
		_:
			_n = Nacrt.new(); _n.L = L; _n.p = {"barva": c, "h": 2.0, "cekani": 1.6, "rychlost": 1.7}; if c == "p": _n.p.body = [_kam()]
			add_child(_n); _n.setup(); _n.live(false, c); if c == "o": _n.position = Kamera.right() * .85
			if c == "b": rig.position = Kamera.right() * -1.0 - Kamera.up_dir() * .3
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
	L.things.erase(self); L.lamps.erase(self); enabled = false; var q := Motyl.new(); L.add_child(q); q.global_position = global_position + Vector3.UP * .5; q.go(Hra.c(c)); queue_free()
## Žlutá létá těsně u dítěte, štětec by ji přebarvoval omylem.
func paintable() -> bool: return c != "y"
## Další barva kaňku přebarví, suchý štětec ji pustí na svobodu.
func painted(q: Hrac) -> void:
	if _vek < .7 or obsazeny() and c in ["g", "p", "b"] and q.global_position.y > global_position.y + .5: return
	if q.color == c: rig.squash(.4); Zvuk.play("kanka_skok", 1.5); return
	if q.color == "": Zvuk.play("kanka_zahnana", 1.3); odlet(); return
	Zvuk.play("rozliti", 1.3, -4); L.burst(global_position + Vector3.UP * .5, Hra.c(q.color), 18); L.things.erase(self); L.lamps.erase(self); enabled = false; Kamarad.novy(L, p.druh, q.color, global_position, q); queue_free()
func tick(dt: float) -> void:
	_vek += dt; if fmod(_vek, .5) < dt and L._spech(): odlet(); return      # při souboji a honičce by překážela
	match c:
		"r":
			for h in L.hraci:
				var d := h.global_position - global_position
				if Vector2(d.x, d.z).length() < .8 and d.y > .25 and d.y < 1.15 and h.velocity.y <= .5 and not h.dead: h.bounce(10.4); Zvuk.play("skok_houba", 1.3); rig.squash(-.6); Game.rumble(.2, .3, .12)
		"b": if int(t * 2.0) != int((t - dt) * 2.0) and near(6.0): rig.squash(.12)
		"p": if _n._pl: rig.global_position = _n._pl.global_position + Kamera.right() * .8 - Vector3.UP * .02
		"o":
			for h in L.hraci:
				_zah[h] = _zah.get(h, 0.0) + dt if u_mne(h, 2.0) else 0.0
				if _zah[h] > 1.4: _zah[h] = -14.0; if h.heal(): Zvuk.play("srdicko"); L.burst(h.global_position + Vector3.UP * 1.2, Color(1, .4, .5), 10)
		"y":
			var h: Hrac = _hr if is_instance_valid(_hr) else L.player; var g := h.global_position - Kamera.right() * 1.0 + Vector3.UP * (1.35 + sin(t * 2.2) * .12); var d := g - global_position
			if d.length() > 14.0: global_position = g
			else: global_position += d * minf(1.0, dt * 3.4)
			return
	if c != "g" and c != "p" and fmod(t, 2.4) < dt and near(8.0): rig.squash(.18)
