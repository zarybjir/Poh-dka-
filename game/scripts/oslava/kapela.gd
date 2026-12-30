class_name Kapela
extends Vec
## Závěr 1-2: na plácku zkouší kapela na oslavu. Vypravěč ji vytáhne na nitky, děti muzikanty jednoho po druhém odstřihnou a s každým přibude ve skladbě jeho hlas.
## Mezitím se seběhnou kaňky; když hraje celá kapela, hudba je rozežene a host po hostu začne tančit. Nastaví příznak id.
var mu: Array[Muzikant] = []
var hraje := true
var _k := 0
var _tk := 0.0
var _byla := false
const MELODIE := [0, 2, 4, 2, 0, 2, 4, -1, 4, 3, 2, 3, 1, 2, 0, -1]      # vychází z písničky, kterou děti hrály na houby
func setup() -> void:
	for q in L.things: if q is Muzikant and q.global_position.distance_to(global_position) < 9.0: q.ka = self; mu.append(q)
func _slysi() -> bool: return near(20.0, 6.0) and not L.finished
func tick(dt: float) -> void:
	if p.get("jen", false): hraje = on()      # na oslavě v 1-3 už jen hraje
	elif not _byla and near(6.2, 3.0) and not L.talking and L.ticho() and pl().is_on_floor(): _byla = true; _uvod()
	_tk -= dt; if not hraje or _tk > 0.0 or not _slysi(): return
	_tk = .27; var i := _k % 16; _k += 1; var tise := -5.0 if L.talking or Zvuk.mluvi() else 0.0
	for q in mu:
		if q.visi or _byla and not q.volny: continue
		if p.get("jen", false):      # písničku hraje hudba oslavy, kapela se jen hýbe do taktu
			if i % 4 == int(q.p.hlas): q.hraj()
			continue
		match int(q.p.hlas):
			0: if i % 4 == 0 or i % 8 == 6: Zvuk.play("deska_dolu", .8 if i % 4 == 0 else 1.25, -10 + tise, q.global_position); q.hraj()
			1: if i % 4 == 2: Zvuk.play("zvonek_%d" % (1 + [0, 0, 4, 2][i / 4]), .5, -9 + tise, q.global_position); q.hraj()
			2: if MELODIE[i] >= 0: Zvuk.play("zvonek_%d" % (1 + MELODIE[i]), 1.0, -8 + tise, q.global_position); q.hraj()
func _uvod() -> void:
	L.scena(global_position + Vector3.UP * .8); L.zoom = 27.0; Zvuk.music(""); await L.cekej(1.2); hraje = false; L.cam.shake = .35; for q in mu: q.poves()
	await L.cekej(.7); await L.rekni("z12_1"); await L.rekni("visi_jiskra"); L.konec_sceny(); hraje = true
## Každý volný muzikant přiláká kaňky, poslední je hudbou rozežene.
func uvolnen() -> void:
	var n := mu.filter(func(q): return q.volny).size(); _k = 0
	if n >= 3: _hotovo(); return
	_kanka("kanka" if n == 1 else "letavka", n)
	if Game.diff > 0: _kanka("kanka", -n)
func _kanka(d: String, s: int) -> void:
	var e := Nepritel.new(); e.L = L; e.druh = d; e.p = {"dosah": 14.0}; e.position = global_position + Vector3(4.6 * signf(s), 0, 3.4 - absf(s)); L.enemies.append(e); L.add_child(e); e.setup(); e.stun = 1.2; L.burst(e.global_position + Vector3.UP * .4, Color("4a3b86"), 14); Zvuk.play("prasknuti", .8)
func _hotovo() -> void:
	await get_tree().create_timer(.5, false).timeout; L.scena(global_position + Vector3.UP * .8); L.zoom = 30.0; L.malba.splash(global_position, 34.0, 14.0); for e in L.enemies: if is_instance_valid(e) and not e.dead and e.global_position.distance_to(global_position) < 14.0: e.die()
	L.set_flag("hudba", true); for q in mu: q.rig.pose = "jasa"; L.fountain(q.global_position + Vector3.UP)
	L.herci["pernicek"] = mu[1].rig; await L.rekni("z12_2"); await L.cekej(2.6); await L.rekni("z12_3"); L.herci.erase("pernicek"); for q in mu: q.rig.pose = "stoj"
	L.konec_sceny(); flag(); Zvuk.music(Game.WORLDS[L.world])
