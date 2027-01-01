class_name Boss
extends Node3D
## Společný základ bossů. Aréna: střed c, poloměr ar. Po poražení nastaví příznak "boss".
var L: Level
var p := {}
var druh := "boss"
var rig: Rig
var hp := 3
var hpm := 3
var radius := 1.0
var height := 2.0
var stompable := false
var dead := false
var gone := false
var c := Vector3.ZERO
var ar := 7.0
var active := false
var ublizi := true         # dotyk hráče zraní
var barvou := false       # zásah stojí porci barvy
var weak := 0.0           # zbývající čas zranitelnosti
var t := 0.0
var st := ""
var _inv := 0.0
var _klid := 0.0           # chvíli po zásahu nebo po konci slabé chvíle dotyk nezraní, ať je čas odejít
var face := Vector3(-1, 0, 0)
var _stars: Node3D
var nit: Nitky             # nitky, za které boss visí: každý zásah jednu přetrhne
func model() -> String: return "velka_kanka"
func setup() -> void:
	c = global_position; if p.has("stred"): c = L.floor_pos(Vector3(p.stred[0], 0, p.stred[1]))
	ar = p.get("r", 7.0); rig = Rig.new(model()); add_child(rig); Mats.pruhledna(rig); hpm = p.get("hp", Hra.diff(3, 4, 5)); hp = hpm; rig.rotation.y = atan2(face.x, face.z); _stars = Node3D.new(); add_child(_stars); _stars.position.y = height + .5; for i in 3: var s := Mats.model("tvar_hvezda", true); s.scale = Vector3.ONE * .45; s.position = Vector3(cos(i * TAU / 3) * .8, 0, sin(i * TAU / 3) * .8); _stars.add_child(s)
	_stars.visible = false; init(); if p.get("nitky", true): nit = Nitky.new(); nit.top_level = true; nit.vys = 17.0; add_child(nit); for i in hpm: nit.pridej(_uzel(["nit_hlava", "nit_l", "nit_p"][i % 3]), Vector3(.14 * (i / 3), 0, 0), i)
func _uzel(k: String) -> Node3D: var q: Node = rig.m.find_child(k, true, false); return q if q else rig
func init() -> void: pass
func _chran(v: float) -> void: for h in L.hraci: h.inv = v
func pl() -> Hrac: return L.cil(global_position)
## Souboj má tři dějství podle toho, kolik zásahů zbývá. V Pohádce je každý zásah nové dějství.
func faze() -> int: return clampi((hpm - hp) * 3 / hpm, 0, 2)
func nazev() -> String: return ""
func veta() -> String: return ""            # začátek vět "<veta>_1" a "<veta>_2", které nové dějství ohlásí
func nova_faze(_f: int) -> void: pass
func _zlom(f: int) -> void:
	L.cam.shake = 1.1; Zvuk.play("boss_dopad", .7); L.burst(global_position + Vector3.UP * height * .5, Color("4a3b86"), 34); nova_faze(f)
	if veta() != "": L.rada("%s_%d" % [veta(), f], "boss"); L.jiskra_say(L.hint)
func begin() -> void: L.hud.titul(nazev()); active = true; Zvuk.music(p.get("hudba", "boss")); L.hud.boss(1.0); started(); if Game.args.has("faze"): hp = hpm - ceili(int(Game.args.faze) * hpm / 3.0); L.hud.boss(float(hp) / hpm); nova_faze(faze())      # zkouška dějství
func started() -> void: go("cekej")
func go(s: String) -> void: st = s; t = 0.0
func to_pl() -> Vector3: var v := pl().global_position - global_position; v.y = 0; return v
func turn(v: Vector3, k := .08) -> void: if v.length() > .05: face = v.normalized(); rig.rotation.y = lerp_angle(rig.rotation.y, atan2(face.x, face.z), k)
func _physics_process(dt: float) -> void:
	_inv = maxf(0, _inv - dt); _klid = maxf(0, _klid - dt); _stars.rotation.y += dt * 4.0; _stars.visible = weak > 0 and not dead
	if dead or not active: return
	if L.talking: return
	t += dt
	if weak > 0: weak -= dt; if weak <= 0: _klid = .8; weak_end()
	act(dt)
	if ublizi and weak <= 0 and _klid <= 0.0 and to_pl().length() < radius + .3 and absf(pl().global_position.y - global_position.y) < height * .7: pl().hurt(global_position)
func act(_dt: float) -> void: pass
func weak_end() -> void: go("cekej")
func brushed(h: Hrac) -> void:
	if dead or _inv > 0: return
	if weak > 0 and accept(h):
		if barvou: h.utrat(h.color)
		hit()
	elif weak <= 0: Zvuk.play("stit", .8); h.velocity = -h.dir * 5.0
func accept(_h: Hrac) -> bool: return true
func stomped(_h: Hrac) -> void: pass
func hit() -> void:
	if dead: return
	var f := faze(); hp -= 1; _inv = .8; _klid = 1.2; if nit: nit.strihni(1)
	L.hud.boss(float(hp) / hpm); L.cam.shake = .7; Game.rumble(.5, .7, .3); Zvuk.play("boss_au"); rig.squash(.35); L.burst(global_position + Vector3.UP * height * .6, Color.from_hsv(randf(), .6, 1), 30); L.malba.splash(global_position, 6.0)
	create_tween().tween_method(func(k: float): Mats.flash(rig, Color(1, 1, 1, k)), 1.0, 0.0, .4)
	if hp <= 0: defeat()
	else:
		weak = 0.0; hurt_react()
		if faze() != f: _zlom(faze())
func hurt_react() -> void: go("cekej")
func defeat() -> void:
	dead = true; active = false; L.hud.boss(0.0); Zvuk.play("boss_konec"); _chran(99.0); for e in L.enemies: if is_instance_valid(e) and e != self and e.has_method("die") and not e.dead: e.die()
	for s in L.get_children(): if s is Strela or s is Vlna or s is Vytrysk or s is Pruh: s.queue_free()
	L.fountain(global_position + Vector3.UP * 2); L.malba.splash(global_position, 40.0, 14.0); await outro(); L.set_flag("boss", true); _chran(1.0); Zvuk.music(Game.WORLDS[L.world])
func outro() -> void: rig.pose = "smutny"; await get_tree().create_timer(1.0, false).timeout
func clampa(q: Vector3, m := .8) -> Vector3: var v := q - c; v.y = 0; return c + v.limit_length(ar - m)
func spawn(d: String, q: Vector3) -> void: var e := Nepritel.new(); e.L = L; e.druh = d; e.p = {"dosah": 20.0}; q = clampa(q); e.position = Vector3(q.x, c.y, q.z); L.enemies.append(e); L.add_child(e); e.setup(); e.stun = 1.0; L.burst(e.global_position + Vector3.UP * .4, Color("4a3b86"), 12)
func shot(q: Vector3, d := 1.2) -> void: var s := Strela.new(); s.L = L; L.add_child(s); q = clampa(q, .2); s.arc(global_position + Vector3.UP * height * .8, Vector3(q.x, c.y, q.z), d)
