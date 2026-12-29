class_name Rybar
extends Node3D
## Rybaření z člunu: přestup z letadla, jízda, nához, vedení nástrahy, zásek, zdolávání a úlovek.

const VYSKA := 1.42 # oči stojícího rybáře nad podlahou

var sim: Sim
var seat: Seat
var w: World
var a: Aircraft
var plov: Plovaky
var dno: Dno
var lov: Rybolov
var clun: Clun
var udice: Udice
var hud: RybarHud
var active := false
var stav := ""          # jizda, prut, naprah, let, voda, zaber, boj, ulovek, breh
var vlaci := false      # nástraha za jedoucím člunem
var yaw := 0.0          # kam se rybář dívá
var sklon := -0.10
var boj: Rybolov.Boj
var ryba := {}          # ryba u nástrahy nebo na háčku
var ulovek := {}        # zapsaný úlovek
var naprah := 0.0
var _np := 0.0
var p := Vector3.ZERO   # nástraha: x, z na mapě, y = hladina nebo výška při letu
var v := Vector3.ZERO
var h := 0.0            # hloubka nástrahy
var hd := 1.0           # hloubka dna pod ní
var pov := "pisek"
var L := 5.0            # vlasec venku
var vedeni := 0.0       # rychlost vedení
var ziva := 0.0
var trp := 1.0          # trpělivost: delší čekání zvyšuje šanci
var _zab := {}          # průběh záběru
var prut := Vector2(0, 0.0) # vychýlení prutu do strany a zdvih
var _pr0 := 0.0
var _ruka := Vector3.ZERO
var _cam := Transform3D()
var _fov := 58.0
var _t := 0.0
var _q := 0.0
var _kr: Array = []     # kruhy na hladině
var _kr_t := 0.0
var _ryby := {}         # modely ryb
var _rm: Node3D         # model právě chycené ryby
var _pod: ShaderMaterial
var _in := {}
var _drz := {}
var _prechod := 0.0
var _trh := 0.0
var _ruce_ryba: Node3D
var _ruka_l: Node3D
var _ruka_p: Node3D
var _od := ""            # odložení ulovené ryby: "ven" do vody, "clun" do člunu
var _od_t := 0.0
var _od_z := Transform3D.IDENTITY
var _od_voda := false
var _skub := 0.0         # čas od posledního cuknutí ryby v rukou
var _skub_za := 4.0
var _celovka: SpotLight3D
var chodec: Chodec      # chůze po břehu
var trava: Trava
var tabor: Tabor
var zver: Zver
var jesk: Jeskyne
var taj: Tajemstvi
var uda: Udalosti
var klepnuti := 0.0      # otřes kamery po seknutí nebo pádu stromu
var _breh_t := 0.0
var _skok := false
var u_brehu := false    # člun je na dosah místa, kde se dá vystoupit
var _vystup := Vector3.ZERO
var pristav := Vector3.INF # nejbližší známé místo k přistání
var _rng_p := RandomNumberGenerator.new()
var _okoli_t := 0.0
var okoli: Array = []   # hejna pod člunem pro echolot
var pod := {}           # hloubka, dno a jméno vody pod člunem
var _smer_boje := 0.0
var _pred := ""
var cekani := 0.0

static func ma_smysl(s: Sim) -> bool:
	return s.seats.size() == 1 and s.seats[0].player.gear is Plovaky and not Dno.seznam(s.world.region.id).is_empty()

func setup(s: Sim) -> void:
	sim = s
	seat = s.seats[0]
	w = s.world
	a = seat.player
	plov = a.gear as Plovaky
	dno = Dno.new()
	dno.setup(w.region)
	lov = Rybolov.new()
	lov.setup(w, dno)
	Vybava.srovnej()
	clun = Clun.new()
	add_child(clun)
	clun.setup(s, dno)
	_celovka = SpotLight3D.new() # v noci si rybář svítí na ruce, člun a rybu
	_celovka.light_color = Color(1.0, 0.90, 0.74)
	_celovka.light_energy = 2.6 / maxf(w.base_exposure, 0.3)
	_celovka.spot_range = 16.0
	_celovka.spot_attenuation = 1.1
	_celovka.spot_angle = 48.0
	_celovka.spot_angle_attenuation = 0.8
	_celovka.shadow_enabled = false
	_celovka.visible = false
	add_child(_celovka)
	chodec = Chodec.new()
	chodec.setup(w, dno)
	trava = Trava.new()
	add_child(trava)
	trava.setup(w, chodec)
	tabor = Tabor.new()
	add_child(tabor)
	zver = Zver.new()
	add_child(zver)
	jesk = Jeskyne.new()
	add_child(jesk)
	taj = Tajemstvi.new()
	add_child(taj)
	uda = Udalosti.new()
	add_child(uda)
	udice = Udice.new()
	add_child(udice)
	udice.setup(w)
	udice.obnov()
	udice.visible = false
	tabor.setup(self)
	zver.setup(self)
	jesk.setup(self)
	taj.setup(self)
	uda.setup(self)
	_pod = ShaderMaterial.new()
	_pod.shader = load("res://shaders/pod_vodou.gdshader")
	hud = RybarHud.new()
	seat.hud.add_child(hud)
	hud.setup(self)
	hud.visible = false
	_ruce_ryba = udice._model("ruce_ryba", self)
	if _ruce_ryba:
		_ruce_ryba.visible = false
		# stejný povrch jako ruce na prutu, textury jsou v balíčku jen jednou
		var vz: MeshInstance3D = udice._ruce.find_children("*", "MeshInstance3D", true, false)[0]
		for mi: MeshInstance3D in _ruce_ryba.find_children("*", "MeshInstance3D", true, false): mi.set_surface_override_material(0, vz.get_surface_override_material(0))
		_ruka_l = _ruce_ryba.find_child("Leva", true, false)
		_ruka_p = _ruce_ryba.find_child("Prava", true, false)
	for l: Dictionary in Dno.seznam(w.region.id):
		for id in Ryby.druhy(w.region.id, l): if not _ryby.has(id): _ryby[id] = _model_ryby(id)
	for l: Dictionary in Ryby.LEGENDY: if l.r == w.region.id and not _ryby.has(l.d): _ryby[l.d] = _model_ryby(l.d)

func _model_ryby(id: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.visible = false
	var f := "res://models/ryby/%s.glb" % id
	if not ResourceLoader.exists(f): f = "res://models/ryby/okoun.glb"
	if not ResourceLoader.exists(f): return n
	var x := Mats.scena(f).instantiate() as Node3D
	n.add_child(x)
	var m := material_ryby(id, w)
	for mi: MeshInstance3D in x.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
		mi.extra_cull_margin = 1.0
	n.set_meta("mat", m)
	n.set_meta("bricho", _bricho(x))
	return n

## Spodní obrys těla bez ploutví po dvacetinách délky od hlavy, aby ruce seděly na rybě a neprocházely jí
static func _bricho(x: Node3D) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(21)
	for mi: MeshInstance3D in x.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var q := mi.mesh.surface_get_arrays(k)
			var P: PackedVector3Array = q[Mesh.ARRAY_VERTEX]
			var C: PackedColorArray = q[Mesh.ARRAY_COLOR] if q[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			for i in P.size():
				if i < C.size() and C[i].g > 0.3: continue
				var j := clampi(roundi((P[i].z + 0.5) * 20.0), 0, 20)
				o[j] = minf(o[j], P[i].y)
	return o

static func material_ryby(id: String, world: World) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ryba.gdshader")
	var t := "res://models/ryby/%s.webp" % id
	if ResourceLoader.exists(t): m.set_shader_parameter("t_a", load(t))
	if ResourceLoader.exists(t.replace(".webp", "_n.webp")): m.set_shader_parameter("t_n", load(t.replace(".webp", "_n.webp")))
	m.set_shader_parameter("roughness", 0.30)
	if world: world.register(m)
	return m

## Vykreslení všeho při načítání, aby se první nához ani úlovek nezadrhl
func warm(at: Vector3) -> void:
	clun.visible = true
	clun.global_position = at + a.fwd() * 6.0
	udice.visible = true
	udice.global_position = at
	udice.ruce(true)
	udice.vlasec(at + Vector3(2, 0, 0), 0.1, -9999.0, true)
	udice.splavek.visible = true
	udice.splavek.global_position = at
	var i := 0
	for n: Node3D in _ryby.values() + udice._navl.values():
		n.visible = true
		n.global_position = at + Vector3(sin(i) * 3.0, cos(i) * 2.0, i * 0.1)
		i += 1
	if _ruce_ryba:
		_ruce_ryba.visible = true
		_ruce_ryba.global_position = at
	trava.zapni(true)
	trava.krok(at, true)
	tabor.warm(at)
	zver.warm(at)
	jesk.warm(at)
	taj.warm(at)
	uda.warm(at)
	hud.visible = true
	hud.warm = true

func ready_() -> void:
	clun.skryt()
	udice.visible = false
	udice.splavek.visible = false
	for n: Node3D in _ryby.values() + udice._navl.values(): n.visible = false
	if _ruce_ryba: _ruce_ryba.visible = false
	hud.warm = false
	hud.visible = false
	trava.zapni(false)
	tabor.ready_()
	zver.ready_()
	jesk.ready_()
	taj.ready_()
	uda.ready_()

# ---------- přestup ----------
## Důvod, proč teď do člunu nejde; prázdný text znamená, že jde
func proc_ne() -> String:
	if a.dead or not plov.na_vode(): return "Přestup do člunu jde jen na vodě"
	if a.speed > 1.5: return "Letoun musí stát"
	if dno.hloubka(a.global_position.x, a.global_position.z) < 0.9: return "Příliš mělko"
	return ""

func nastup() -> void:
	if active or _prechod > 0.0 or proc_ne() != "": return
	_prechod = 1.0
	hud.visible = true
	hud.tma(true)
	await get_tree().create_timer(0.45, false).timeout
	if not is_inside_tree() or a.dead: return
	var t := a.global_transform
	var k := atan2(a.fwd().x, -a.fwd().z)
	var q := t * Vector3(-3.0, 0, -0.4)
	if dno.hloubka(q.x, q.z) < 0.7: q = t * Vector3(3.0, 0, -0.4)
	_do_clunu(q, k)
	hud.tma(false)
	_prechod = 0.0

func _do_clunu(q: Vector3, k: float) -> void:
	active = true
	plov.drzi = true
	a.god = true # zakotvený letoun nikdo nezničí
	plov.kotva = true
	a.throttle = 0.0
	a.running = false
	a.smoke_on = false
	_pilot(false)
	clun.poloz(q, k)
	clun.visible = true
	clun.kotvit(true)
	seat.hud.clun = true
	hud.visible = true
	seat.cam_mode = 0
	seat.gauges.cockpit(false)
	yaw = k - 0.5
	sklon = -0.12
	udice.obnov()
	_stav("prut")
	_okoli_t = 0.0
	hud.zprava("%s" % dno.jmeno(q.x, q.z), Style.INK, 4.0)
	if int(Vybava.st().n) == 0:
		hud.zprava("Nához: podržet %s a pustit" % Game.glyph("fire"), Style.ACC, 9.0)

func _pilot(on: bool) -> void:
	var n := a.model.find_child("Pilot", true, false) as Node3D
	if n: n.visible = on

func u_letadla() -> bool:
	var d := clun.global_position - a.global_position
	return Vector2(d.x, d.z).length() < 9.5

func vystup() -> void:
	if not active or _prechod > 0.0: return
	if not u_letadla():
		hud.zprava("Letoun kotví %s odsud" % _m(clun.global_position.distance_to(a.global_position)), Style.INK, 3.0)
		Sfx.play("ui_error")
		return
	_prechod = 1.0
	hud.tma(true)
	await get_tree().create_timer(0.45, false).timeout
	if not is_inside_tree(): return
	_uklid()
	active = false
	_celovka.visible = false
	stav = ""
	udice.visible = false
	clun.skryt()
	Sfx.clun_ticho()
	plov.drzi = false
	a.god = false
	plov.stani = 1.0
	a.running = true
	_pilot(true)
	seat.hud.clun = false
	seat.snap_cam()
	Sfx.play("motor_start", -4.0, 0.8)
	Game.store()
	hud.konec()
	hud.tma(false)
	_prechod = 0.0

## Místo na souši před přídí nebo vedle člunu, kam se dá vystoupit; Vector3.INF, když žádné není
func _kam_vystoupit() -> Vector3:
	var c := clun.global_position
	if clun.voda.shore(c.x, c.z) > 9.0 or clun.vel.length() > 1.6: return Vector3.INF
	return _vystup_od(c)

## Nejbližší místo, kde se dá přistát: v každém kroku jeden náhodný směr k břehu, známé místo platí, dokud se nenajde bližší
func _hledej_pristav() -> void:
	var c := clun.global_position
	var u := _rng_p.randf() * TAU
	var p := Vector2(c.x, c.z)
	var kam := Vector2(sin(u), -cos(u))
	var d := 0.0
	var mez := minf(1500.0, p.distance_to(Vector2(pristav.x, pristav.z)) if pristav.is_finite() else 1500.0)
	for i in 40:
		var s := clun.voda.shore(p.x, p.y)
		if s < 3.5: break
		d += maxf(s - 2.5, 1.5)
		if d >= mez: return
		p = Vector2(c.x, c.z) + kam * d
	if d < mez and clun.voda.shore(p.x, p.y) < 6.0 and _vystup_od(Vector3(p.x, c.y, p.y)).is_finite(): pristav = Vector3(p.x, c.y, p.y)

func _vystup_od(c: Vector3) -> Vector3:
	var best := Vector3.INF
	var bs := 1e9
	for i in 16:
		var u := clun.kurz + TAU * i / 16.0
		for d: float in [2.6, 3.4, 4.4, 5.6, 7.0, 8.6]:
			var x := c.x + sin(u) * d
			var z := c.z - cos(u) * d
			if chodec.hloubka(x, z) > 0.25: continue
			var y := chodec.zem(x, z)
			var g := Vector2(chodec.zem(x + 0.8, z) - y, chodec.zem(x, z + 0.8) - y).length() / 0.8
			if y - clun.hlad > 2.2 or g > 1.25 or not chodec.kmen(x, z, 0.5).is_empty(): break
			var s := d + 1.5 * absf(wrapf(u - clun.kurz, -PI, PI)) + g * 2.0
			if s < bs:
				bs = s
				best = Vector3(x, y, z)
			break
	return best

func na_breh() -> void:
	if _prechod > 0.0 or not u_brehu: return
	_prechod = 1.0
	hud.tma(true)
	await get_tree().create_timer(0.4, false).timeout
	if not is_inside_tree(): return
	var c := clun.global_position
	clun.kotvit(true)
	chodec.postav(_vystup, atan2(_vystup.x - c.x, -(_vystup.z - c.z)))
	yaw = chodec.yaw
	sklon = chodec.sklon
	_stav("breh")
	trava.zapni(true)
	trava.krok(chodec.p, true)
	tabor.zapni(true)
	Sfx.clun_ticho()
	hud.zprava("Břeh, %s" % dno.jmeno(c.x, c.z), Style.INK, 3.0)
	hud.tma(false)
	_prechod = 0.0

## Vzdálenost chodce od člunu
func od_clunu() -> float: return Vector2(clun.global_position.x - chodec.p.x, clun.global_position.z - chodec.p.z).length()

func do_clunu(hned := false) -> void:
	if _prechod > 0.0: return
	if od_clunu() > 10.0 and not hned:
		hud.zprava("Člun kotví %s odsud" % _m(od_clunu()), Style.INK, 3.0)
		Sfx.play("ui_error")
		return
	_prechod = 1.0
	hud.tma(true)
	await get_tree().create_timer(0.4, false).timeout
	if not is_inside_tree(): return
	yaw = clun.kurz
	sklon = -0.07
	trava.zapni(false)
	tabor.zapni(false)
	taj.konec()
	uda.konec()
	Pobyt.st().voda = maxf(float(Pobyt.st().voda), 90.0) # v člunu je kanystr s pitnou vodou
	_stav("jizda")
	hud.tma(false)
	Game.store()
	_prechod = 0.0

func _chuze(i: Dictionary) -> void:
	if i.l3: chodec.bezi = not chodec.bezi
	var stavi := tabor.stavim != ""
	tabor.ovladej(get_process_delta_time(), i)
	if stavi: return
	if i.b: chodec.drep = not chodec.drep
	if i.a: _skok = true
	if i.yb: sim.get_parent().open_page("pobyt")

func _m(d: float) -> String: return "%d m" % int(d) if d < 1000.0 else ("%.1f km" % (d / 1000.0)).replace(".", ",")

func _stav(s: String) -> void:
	_pred = stav
	stav = s
	_t = 0.0
	hud.zmena()

func _uklid() -> void:
	jesk.konec()
	taj.konec()
	uda.konec()
	if trava.on: trava.zapni(false)
	if tabor.visible: tabor.zapni(false)
	zver.konec()
	_od = ""
	vlaci = false
	boj = null
	ryba = {}
	_zab = {}
	if _rm: _rm.visible = false
	_rm = null
	if _ruce_ryba: _ruce_ryba.visible = false
	udice.vlasec(Vector3.ZERO, 0, 0, false)
	udice.splavek.visible = false
	if udice.nastraha: udice.nastraha.visible = false

# ---------- ovládání ----------
func _cti(dt: float) -> void:
	var fresh := Engine.get_process_frames() - Game.resumed < 4
	var i := {rt = Input.get_action_strength("fire"), lt = Input.get_action_strength("boost"),
		x = Game._curve(Input.get_axis("roll_left", "roll_right"), 0.3), y = Game._curve(Input.get_axis("pitch_down", "pitch_up"), 0.3),
		look = Vector2(Game._sens(Input.get_axis("look_left", "look_right"), "look"), Game._sens(Input.get_axis("look_up", "look_down"), "look"))}
	for q: Array in [["a", "missile"], ["b", "flare"], ["xb", "target"], ["yb", "smoke"], ["lb", "yaw_left"], ["rb", "yaw_right"], ["up", "throttle_up"], ["dn", "throttle_down"], ["rt_", "fire"], ["cam", "camera"], ["l3", "brake"]]:
		var on := Input.is_action_pressed(q[1])
		i[q[0]] = on and not _drz.get(q[0], false) and not fresh
		i[q[0] + "d"] = on
		_drz[q[0]] = on
	if fresh:
		i.rt = 0.0
		i.lt = 0.0
	_in = i
	if seat.bot is RybarBot: (seat.bot as RybarBot).vstup(self, _in, dt)

## Volá se místo řízení letadla
func control(dt: float) -> void:
	_cti(dt)
	a.in_pitch = 0.0
	a.in_roll = 0.0
	a.in_yaw = 0.0
	a.in_boost = false
	a.throttle = 0.0
	if _prechod > 0.0: return
	var i := _in
	if i.xb and stav in ["jizda", "prut"]:
		sim.get_parent().open_page("ryb_vybava")
		return
	if i.yb and stav in ["jizda", "prut"]: vystup()
	if not active: return
	yaw = wrapf(yaw + i.look.x * dt * 2.3, -PI, PI)
	sklon = clampf(sklon - i.look.y * dt * 1.5, -1.1, 0.7)
	match stav:
		"jizda": _jizda(dt, i)
		"breh": _chuze(i)
		"prut": _prut(i)
		"naprah": _naprah(dt, i)

func _jizda(_dt: float, i: Dictionary) -> void:
	clun.plyn = i.rt - i.lt
	clun.rid = i.x
	if clun.plyn != 0.0 and clun.kotva: clun.kotvit(false)
	if i.a and u_brehu and not vlaci: na_breh()
	elif i.a or i.b:
		if vlaci: _stahni()
		elif clun.vel.length() > 2.2: hud.zprava("Nejdřív zastavit", Style.INK, 1.6)
		else: _vezmi_prut()
	if i.rb and not vlaci: _vlacet()
	elif i.rb: _nastraha(1)
	if vlaci:
		if i.lb: _nastraha(-1)
		if i.upd: L = maxf(L - 6.0 * _dt, 8.0)
		if i.dnd: L = minf(L + 6.0 * _dt, 90.0)

func _vezmi_prut() -> void:
	clun.plyn = 0.0
	clun.rid = 0.0
	clun.kotvit(true)
	_stav("prut")

func _vlacet() -> void:
	if not "vlaceni" in Vybava.techniky():
		hud.zprava("Vybraná nástraha nebo prut nejdou vláčet", Style.INK, 3.0)
		Sfx.play("ui_error")
		return
	Vybava.st().technika = "vlaceni"
	vlaci = true
	L = 30.0
	h = 0.3
	trp = 1.0
	cekani = 0.0
	p = clun.global_position - clun.vpred() * L
	Sfx.play("odvijeni", -6.0)
	hud.zprava("Nástraha se veze za člunem", Style.INK, 3.0)

func _stahni() -> void:
	vlaci = false
	Sfx.play("navijeni", -8.0)
	hud.zprava("Nástraha je zpět v člunu", Style.INK, 1.8)

func _nastraha(d: int) -> void:
	Vybava.dalsi_nastraha(d)
	if vlaci:
		if "vlaceni" in Vybava.techniky(): Vybava.st().technika = "vlaceni"
		else:
			for k in 12:
				Vybava.dalsi_nastraha(d)
				if "vlaceni" in Vybava.techniky(): break
			Vybava.st().technika = "vlaceni"
	udice.obnov()
	Sfx.play("ui_move", -4.0)
	hud.zmena()

func _prut(i: Dictionary) -> void:
	if i.b:
		_stav("jizda")
		return
	if i.rb: _nastraha(1)
	if i.lb:
		var t := Vybava.techniky()
		if t.size() > 1:
			Vybava.st().technika = t[(t.find(Vybava.st().technika) + 1) % t.size()]
			Sfx.play("ui_move", -4.0)
			hud.zmena()
	if Vybava.st().technika == "vlaceni":
		var t := Vybava.techniky()
		if t.size() > 1: Vybava.st().technika = t[0] if t[0] != "vlaceni" else t[1]
	if Vybava.st().technika == "plavana":
		var hl: float = Vybava.st().hloubka
		if i.up: hl = maxf(hl - (0.25 if hl <= 3.0 else 0.5), 0.5)
		if i.dn: hl = minf(hl + (0.25 if hl < 3.0 else 0.5), 9.0)
		if i.up or i.dn: Sfx.play("ui_move", -8.0)
		Vybava.st().hloubka = hl
	else: _brzda(i)
	if i.rt_ :
		if Vybava.st().technika == "vertikal": _spust()
		elif Vybava.st().technika == "vlaceni": hud.zprava("Vláčení se spouští za jízdy tlačítkem %s" % ("RB" if Game.using_pad else "E"), Style.INK, 3.0)
		else:
			naprah = 0.0
			_np = 1.0
			_stav("naprah")

func _brzda(i: Dictionary) -> void:
	var s := Vybava.st()
	if i.up or i.dn:
		s.brzda = clampf(snappedf(float(s.brzda) + (0.05 if i.up else -0.05), 0.05), 0.1, 1.0)
		Sfx.play("ui_move", -10.0, 1.3)
		if boj: boj.brzda = s.brzda

func _naprah(dt: float, i: Dictionary) -> void:
	naprah += _np * dt * 0.85
	if naprah >= 1.0:
		naprah = 1.0
		_np = -1.0
	elif naprah <= 0.12 and _np < 0.0: _np = 1.0
	if i.b:
		_stav("prut")
		return
	if i.rt < 0.3: _hod()

func _hod() -> void:
	var pr := Vybava.prut()
	var na := Vybava.nastraha()
	var g: float = maxf(float(na.g) + (6.0 if Vybava.st().technika == "plavana" else (30.0 if Vybava.st().technika == "polozena" else 0.0)), 0.5)
	# příliš lehká nebo těžká nástraha neletí
	var kg := 1.0
	if g < float(pr.gr[0]): kg = 0.55
	elif g > float(pr.gr[1]): kg = 0.65
	if Vybava.st().technika == "muska": kg = 1.0
	var R := maxf(float(pr.hod) * kg * (0.12 + 0.88 * naprah), 3.0)
	var smer := Vector3(sin(yaw), 0, -cos(yaw))
	var uh := deg_to_rad(36.0)
	var tip := udice.spicka()
	var v0 := sqrt(R * 9.81 / sin(2.0 * uh))
	p = tip
	v = smer * v0 * cos(uh) + Vector3.UP * v0 * sin(uh) + clun.vel
	_trh = 1.0
	L = 1.0
	h = 0.0
	Sfx.play("nahoz", -2.0, randf_range(0.95, 1.05))
	Game.rumble(0.2, 0.1, 0.12)
	_stav("let")

func _spust() -> void:
	var smer := Vector3(sin(yaw), 0, -cos(yaw))
	p = clun.global_position + smer * 1.9
	p.y = clun.hlad
	h = 0.2
	L = 1.5
	v = Vector3.ZERO
	_zacatek()
	Sfx.play("dopad", -6.0)
	_stav("voda")

func _zacatek() -> void:
	trp = 1.0
	cekani = 0.0
	vedeni = 0.0
	ziva = 0.0
	ryba = {}
	_zab = {}
	lov.t = w.wtime

# ---------- krok hry ----------
func step(dt: float) -> void:
	if not active: return
	_t += dt
	lov.t = w.wtime
	clun.step(dt)
	if clun.dopad > 1.6 and _t - _dopad_t > 0.5:
		# příď dopadla do vlny
		_dopad_t = _t
		var pr := clun.global_position + clun.vpred() * 1.7
		_cakl(pr, clampf(clun.dopad * 0.35, 0.5, 1.6))
		Sfx.play("dopad", -10.0 + minf(clun.dopad * 2.0, 8.0), randf_range(0.6, 0.75))
		Game.rumble(0.3, 0.35, 0.12)
	if clun.narazil and _okoli_t < 0.2: Sfx.play("ui_error", -10.0, 0.6)
	_trh = maxf(_trh - dt * 2.6, 0.0)
	if stav != "breh": _okoli(dt)
	_krouzky(dt)
	# prut sleduje páčku
	var cil := Vector2.ZERO
	if stav in ["voda", "zaber", "boj"]: cil = Vector2(_in.get("x", 0.0), _in.get("y", 0.0))
	_pr0 = prut.y
	prut = prut.lerp(cil, 1.0 - exp(-dt * 8.0))
	match stav:
		"let": _leti(dt)
		"voda": _vede(dt)
		"zaber": _bere(dt)
		"boj": _boj(dt)
		"jizda":
			if vlaci: _vlaci(dt)
			if not zver.L.is_empty(): zver.krok(dt)
			_breh_t -= dt
			if _breh_t <= 0.0:
				_breh_t = 0.3
				_vystup = _kam_vystoupit() if not vlaci else Vector3.INF
				u_brehu = _vystup.is_finite()
			if not u_brehu and not vlaci: _hledej_pristav()
		"breh":
			if _prechod <= 0.0:
				chodec.krok(dt, Vector2(_in.get("x", 0.0), -float(_in.get("y", 0.0))), _skok)
				if chodec.krok_ted: Sfx.krok(chodec.povrch, chodec.bezi, chodec.drep)
				if chodec.dopad_ted > 2.0: Sfx.krok(chodec.povrch, true, false)
				tabor.krok(dt)
				zver.krok(dt)
				jesk.krok(dt)
				if not jesk.uvnitr: taj.krok(dt)
				uda.krok(dt)
			_skok = false
		"ulovek":
			if _od != "":
				_od_t += dt
				if _od_t > (1.25 if _od == "ven" else 0.55): _odlozeno()
			elif _t > 1.0:
				if _in.get("a", false): _pustit(true)
				elif _in.get("xb", false) and int(Ryby.DB[ulovek.druh].c) > 0: _pustit(false)
				elif _in.get("yb", false) and int(Ryby.DB[ulovek.druh].c) > 0: _do_zasob()

func _leti(dt: float) -> void:
	v.y -= 9.81 * dt
	v *= 1.0 - 0.12 * dt
	if _in.get("rt", 0.0) > 0.5 and _t > 0.25: v -= Vector3(v.x, 0, v.z) * dt * 2.6 # přibrzdění letu
	p += v * dt
	var hl := w.region.water_level(p.x, p.z)
	if p.y > hl:
		if w.region.ground(p.x, p.z) < p.y: return
	if dno.hloubka(p.x, p.z) < 0.35:
		hud.zprava("Nástraha dopadla na břeh", Style.INK, 2.4)
		_zpet()
		return
	p.y = hl
	v = Vector3.ZERO
	h = 0.05
	L = udice.spicka().distance_to(p) + 0.4
	_zacatek()
	var g: float = Vybava.nastraha().g
	Sfx.play3d("dopad", p, -8.0 + minf(g * 0.05, 8.0))
	kruh(p, 0.5 + minf(g * 0.02, 0.9))
	if g > 20.0: _cakl(p, 0.25)
	if Vybava.st().technika == "muska": Sfx.play("dopad", -22.0, 1.6)
	_stav("voda")

func _zpet() -> void:
	udice.splavek.visible = false
	udice.nastraha.visible = false
	udice.vlasec(Vector3.ZERO, 0, 0, false)
	ryba = {}
	_zab = {}
	boj = null
	Sfx.play("navijeni", -10.0)
	_stav("prut")

func _l() -> Dictionary: # nástraha pro výpočet záběru
	return {x = p.x, z = p.z, h = h, dno = hd, v = vedeni, tech = Vybava.st().technika, na = Vybava.st().nastraha, ziva = ziva, pov = pov, trp = trp * (1.25 if int(Vybava.st().n) < 3 else 1.0)}

func _tik(dt: float) -> void:
	cekani += dt
	trp = 1.0 + minf(maxf(cekani - 15.0, 0.0) / 45.0, 2.5)
	_q -= dt
	if _q <= 0.0:
		_q = 0.4
		hd = dno.hloubka(p.x, p.z)
		pov = dno.povaha(p.x, p.z)

func _vede(dt: float) -> void:
	var i := _in
	var na := Vybava.nastraha()
	var nv := Vybava.navijak()
	var t: String = Vybava.st().technika
	_tik(dt)
	if i.b or i.yb:
		_zpet()
		return
	if t != "plavana": _brzda(i)
	var tip := udice.spicka()
	var k := Vector3(tip.x - p.x, 0, tip.z - p.z)
	var kd := k.length()
	var nav: float = i.rt * float(nv.v)
	var zdvih := (prut.y - _pr0) / maxf(dt, 0.001)
	ziva = lerpf(ziva, clampf(absf(zdvih) * 0.6, 0.0, 1.0), 1.0 - exp(-dt * (3.0 if absf(zdvih) > 0.4 else 0.35)))
	var tahne := nav + maxf(zdvih, 0.0) * 0.8
	if t == "vertikal":
		if i.lt > 0.2: h += float(na.kl) * (1.0 + h / 45.0) * dt * i.lt
		h -= nav * (1.0 + h / 60.0) * dt
		h = clampf(h - zdvih * dt * 0.6, 0.0, hd - 0.15)
		vedeni = lerpf(vedeni, absf(zdvih) * 0.7 + nav, 1.0 - exp(-dt * 3.0))
		p.x = lerpf(p.x, tip.x, dt * 0.8)
		p.z = lerpf(p.z, tip.z, dt * 0.8)
		L = h + 1.8
		if h < 0.25 and i.rt > 0.3 and _t > 1.0:
			_zpet()
			return
	else:
		vedeni = lerpf(vedeni, tahne, 1.0 - exp(-dt * 5.0))
		p += k.normalized() * minf(tahne * dt, kd)
		if i.lt > 0.3: L += 1.5 * dt
		L = maxf(L - nav * dt, kd)
		match t:
			"plavana":
				var c := minf(float(Vybava.st().hloubka), hd - 0.05)
				h = move_toward(h, c, float(na.kl) * dt)
				p += Vector3(w.wind.x, 0, w.wind.z) * 0.010 * dt
			"polozena": h = move_toward(h, hd - 0.05, 1.6 * (1.0 + h / 40.0) * dt) if tahne < 0.3 else maxf(h - tahne * 0.55 * dt, 0.3)
			"privlac":
				if na.has("hl"): h = lerpf(h, float(na.hl) * clampf(vedeni / 0.8, 0.0, 1.15) * smoothstep(1.0, 9.0, kd), 1.0 - exp(-dt * 0.9))
				else: h += (float(na.kl) * (1.0 + h / 30.0) * (1.0 - clampf(vedeni / 0.7, 0.0, 1.0)) - vedeni * 0.42 * h / maxf(kd + h, 1.0) * 2.0) * dt
			"muska":
				h = move_toward(h, 0.0 if float(na.kl) <= 0.0 else minf(2.6, hd - 0.2), float(na.kl) * dt)
				if vedeni > 0.2: h = maxf(h - vedeni * 0.3 * dt, 0.0)
				p += Vector3(w.wind.x, 0, w.wind.z) * 0.014 * dt
		h = clampf(h, 0.0, maxf(hd - 0.05, 0.1))
		if kd < 1.6 and tahne > 0.1:
			_zpet()
			return
	p.y = w.region.water_level(p.x, p.z)
	if h > 0.15 or t == "muska" or t == "plavana":
		var r := lov.zaber(_l(), dt)
		if not r.is_empty(): _zacni_zaber(r)

func _vlaci(dt: float) -> void:
	_tik(dt)
	var na := Vybava.nastraha()
	var vb := maxf(clun.rychlost(), 0.0)
	var cil := clun.global_position - clun.vpred() * 1.8
	var k := cil - p
	k.y = 0.0
	if k.length() > L: p += k.normalized() * (k.length() - L)
	vedeni = lerpf(vedeni, vb, 1.0 - exp(-dt * 2.0))
	if na.has("hl"): cil.y = float(na.hl) * clampf(vb / 1.3, 0.0, 1.1) * clampf(L / 30.0, 0.4, 1.3)
	else: cil.y = clampf(L * 0.30 * clampf(1.25 - vb / 2.4, 0.06, 1.0) * float(na.kl), 0.3, 40.0)
	h = lerpf(h, minf(cil.y, hd - 0.3), 1.0 - exp(-dt * 0.5))
	h = maxf(h, 0.2)
	p.y = w.region.water_level(p.x, p.z)
	if hd < 0.6 or not w.region.is_water(p.x, p.z):
		_stahni()
		return
	if vb < 0.4: return
	var r := lov.zaber(_l(), dt)
	if r.is_empty(): return
	ryba = r
	vlaci = false
	clun.plyn = 0.0
	Sfx.play("zaber")
	Game.rumble(0.7, 0.9, 0.5)
	hud.zprava("Záběr na vláčení", Style.ACC, 2.5)
	_zacni_boj(0.75)

# ---------- záběr ----------
func _zacni_zaber(r: Dictionary) -> void:
	ryba = r
	var t: String = Vybava.st().technika
	var klidna := t in ["plavana", "polozena"]
	var n := 0
	if klidna: n = lov.rng.randi_range(0, 2) + (2 if r.druh in ["lin", "kapr", "plotice", "mnik"] else 0)
	var okno: float = (1.35 if klidna else (1.0 if t == "muska" else 0.85)) * float(Vybava.prut().cit) * [1.35, 1.0, 0.78][Game.opt.difficulty]
	_zab = {oklep = n, t = lov.rng.randf_range(0.2, 0.7), okno = okno, plny = false, cas = 0.0, sila = 0.0}
	_stav("zaber")

func _bere(dt: float) -> void:
	var z := _zab
	var t: String = Vybava.st().technika
	z.t -= dt
	z.sila = maxf(z.sila - dt * 2.5, 0.0)
	var zasek: bool = _in.a or (prut.y - _pr0) / maxf(dt, 0.001) > 4.5
	if not z.plny:
		if zasek:
			# zásek při oťukávání rybu většinou vyplaší
			if lov.rng.randf() < 0.22: _zacni_boj(0.45)
			else:
				hud.zprava("Zásek přišel příliš brzy", Style.INK, 2.4)
				_utekla()
			return
		if z.t > 0.0: return
		if z.oklep > 0:
			z.oklep -= 1
			z.t = lov.rng.randf_range(0.45, 1.1)
			z.sila = lov.rng.randf_range(0.3, 0.6)
			Game.rumble(0.25, 0.0, 0.10)
			Sfx.play("zaber", -14.0, 1.3)
			if t == "plavana": kruh(p, 0.35)
		else:
			z.plny = true
			z.cas = 0.0
			z.sila = 1.0
			Game.rumble(0.6, 0.7, 0.35)
			Sfx.play("zaber", -2.0)
			if t in ["plavana", "muska"]:
				kruh(p, 1.0)
				Sfx.play3d("splouch_ryba", p, -6.0)
				if t == "muska": _cakl(p, 0.2)
			hud.zab()
		return
	z.cas += dt
	z.sila = 1.0
	if zasek:
		var x: float = z.cas / z.okno
		_zacni_boj(clampf(1.05 - 0.4 * maxf(x - 0.35, 0.0), 0.6, 1.0))
		return
	if z.cas > z.okno:
		# při navíjení se ryba může zaseknout sama
		if (t in ["privlac", "vertikal"] and _in.rt > 0.25 and lov.rng.randf() < 0.5) or (t == "polozena" and lov.rng.randf() < 0.25): _zacni_boj(0.55)
		else:
			hud.zprava("Ryba nástrahu pustila", Style.INK, 2.4)
			_utekla()

func _utekla() -> void:
	ryba = {}
	_zab = {}
	cekani = 0.0
	_stav("voda")

func _zacni_boj(kvalita: float) -> void:
	boj = Rybolov.Boj.new()
	var hl := w.region.water_level(p.x, p.z)
	var od := Vector3(p.x, hl - maxf(h, 0.25), p.z)
	boj.brzda = Vybava.st().brzda
	boj.setup(lov, ryba, od, hl, od.distance_to(udice.spicka()) + 0.2, kvalita)
	_trh = 0.7
	Sfx.play("ui_move", 0.0, 0.7)
	Game.rumble(0.5, 0.8, 0.25)
	if ryba.legenda != "": hud.zprava("Na háčku je něco neobyčejného", Style.ACC, 4.0)
	_rm = _ryby.get(ryba.druh)
	_stav("boj")

# ---------- souboj ----------
func _boj(dt: float) -> void:
	var i := _in
	_brzda(i)
	var tip := udice.spicka()
	var pravo := Vector3(cos(yaw), 0, sin(yaw))
	boj.step(dt, {nav = i.rt, volno = i.lt > 0.4, prut = prut}, tip, pravo)
	p = Vector3(boj.p.x, boj.hlad, boj.p.z)
	h = boj.hlad - boj.p.y
	hd = boj.hloub
	L = boj.L
	# velká ryba táhne člun
	var od := Vector3(boj.p.x - tip.x, 0, boj.p.z - tip.z).normalized()
	clun.tah = od * boj.T * 9.81 / 430.0
	if boj.T > 0.75 * Vybava.nosnost(): Game.rumble(0.3, 0.2 * boj.T / Vybava.nosnost(), 0.06)
	for u in boj.udalosti:
		match u:
			"skok":
				Sfx.play3d("splouch_velky" if ryba.kg > 4.0 else "splouch_ryba", p, 0.0)
				_cakl(p, clampf(0.35 + pow(ryba.kg, 0.4) * 0.22, 0.3, 2.0))
				kruh(p, 1.4)
				hud.napoveda("Skok: sklonit prut (%s nahoru)" % Game.glyph("stick"), 1.6)
			"dopad":
				Sfx.play3d("splouch_velky" if ryba.kg > 2.0 else "splouch_ryba", p, 2.0)
				_cakl(p, clampf(0.4 + pow(ryba.kg, 0.4) * 0.28, 0.4, 2.4))
				kruh(p, 1.8)
			"vypad": Game.rumble(0.2, 0.5, 0.2)
			"uvizla": hud.napoveda("Ryba zajela do úkrytu: povolit vlasec (%s)" % Game.glyph("boost"), 5.0)
			"uvolnen": hud.napoveda("Ryba je z úkrytu venku", 2.0)
			"praskl", "prekousla":
				Sfx.play("vlasec_praskl")
				Game.rumble(0.8, 0.3, 0.3)
				hud.zprava("Vlasec praskl" if u == "praskl" else "Ryba vlasec překousla", Style.RED, 3.5)
				_ztrata()
				return
			"vypadla":
				hud.zprava("Háček vypadl", Style.RED, 3.0)
				_ztrata()
				return
			"dosel":
				Sfx.play("vlasec_praskl")
				hud.zprava("Na cívce došel vlasec", Style.RED, 3.5)
				_ztrata()
				return
	if boj.u_clunu(clun.global_position):
		hud.napoveda("%s: podebrat" % Game.glyph("missile"), 0.3)
		if i.a:
			Sfx.play("podberak")
			_cakl(p, 0.5)
			if boj.podebrat(): _chycena()
			else: hud.zprava("Ryba podběrák minula", Style.INK, 1.8)

func _ztrata() -> void:
	if _rm: _rm.visible = false
	_rm = null
	Vybava.st().rad = 0
	_zpet()

func _chycena() -> void:
	var id: String = ryba.druh
	var kg: float = ryba.kg
	var sl := dno.voda(p.x, p.z)
	ulovek = {druh = id, kg = kg, cm = Ryby.delka(id, kg), oblast = w.region.id, voda = sl.get("name", "Bezejmenná voda"), nastraha = Vybava.st().nastraha, technika = Vybava.st().technika,
		hloubka = maxf(ryba.get("h", h), 0.0), doba = lov.doba, legenda = ryba.legenda, cas = boj.cas}
	ulovek.zapis = Vybava.zapis(ulovek)
	Vybava.st().rad = int(Vybava.st().rad) + 1
	Game.store()
	udice.vlasec(Vector3.ZERO, 0, 0, false)
	udice.splavek.visible = false
	udice.nastraha.visible = false
	boj = null
	Sfx.play("ryba_na_palube")
	var tr := Ryby.trida(id, kg)
	if ulovek.legenda != "" or tr >= 3: Sfx.play("medal_gold", -2.0)
	elif ulovek.zapis.novy or ulovek.zapis.rekord: Sfx.play("unlock")
	else: Sfx.play("ring_pass" if Sfx.idx.has("ring_pass") else "ui_accept", -4.0)
	for u: Dictionary in ulovek.zapis.ukoly: sim.get_tree().create_timer(1.0, false).timeout.connect(func() -> void: Sfx.play("medal_silver", -4.0))
	_od = ""
	_skub = 9.0
	_skub_za = 3.0
	_stav("ulovek")

func _pustit(ven: bool) -> void:
	var o := Vybava.nalozit(ulovek.druh, ulovek.kg, ven)
	if ven:
		hud.zprava("Ryba plave zpět   +%d zkušeností" % o.xp, Style.GRN, 2.6)
	else: hud.zprava("+%s kreditů" % Style.num(o.kr), Style.ACC, 2.6)
	for u: Dictionary in o.ukoly: hud.zprava("Úkol splněn: %s   +%s kreditů" % [u.n, Style.num(u.kr)], Style.GRN, 4.0)
	_od = "ven" if ven else "clun"
	_od_t = 0.0
	_od_voda = false
	if _rm: _od_z = _rm.global_transform
	hud.zmena()

## Místo prodeje si rybář rybu nechá k jídlu na břehu
func _do_zasob() -> void:
	var n := Pobyt.pridej("ryba", Pobyt.porce(ulovek.kg))
	if n == 0:
		hud.zprava("Syrová ryba: batoh je plný", Style.INK, 2.0)
		Sfx.play("ui_error")
		return
	var kr := int(Game.save.credits)
	_pustit(false)
	Game.save.credits = kr
	hud.jen("Do batohu: syrová ryba  +%d" % n, Style.ACC, 3.0)

## Ryba je pryč z rukou, rybář bere prut
func _odlozeno() -> void:
	_od = ""
	if _rm: _rm.visible = false
	_rm = null
	if _ruce_ryba: _ruce_ryba.visible = false
	ryba = {}
	_stav("prut")

# ---------- hladina a okolí ----------
func kruh(at: Vector3, s: float) -> void:
	_kr.push_front(Vector4(at.x, at.z, fmod(w.wtime, 3600.0), clampf(s, 0.1, 2.0)))
	if _kr.size() > 10: _kr.resize(10)
	_kruhy()

func _kruhy() -> void:
	var m := w.terrain.mat as ShaderMaterial
	var x := PackedVector4Array()
	x.resize(10)
	for i in _kr.size(): x[i] = _kr[i]
	m.set_shader_parameter("kruhy", x)
	m.set_shader_parameter("kruhu", _kr.size())

func _cakl(at: Vector3, k: float) -> void:
	if DisplayServer.get_name() == "headless": return
	var q := sim.fx.puffs(sim.fx.m_water, int(8 + 14 * k), 0.55 + 0.25 * k, 0.06 + 0.05 * k, 0.35 + 0.5 * k, 1.6 + 1.9 * k, {dir = Vector3.UP, spread = 32.0, grav = Vector3(0, -9.0, 0), alpha = 0.55, damp = 0.6, er = 0.08 + 0.12 * k, box = 12.0})
	q.global_position = Vector3(at.x, clun.voda.vyska(at.x, at.z) + 0.04, at.z)
	q.emitting = true

## Ryby sbírající u hladiny: kroužky, občas výskok
var _dopad_t := -9.0
func _krouzky(dt: float) -> void:
	_kr_t -= dt
	if _kr_t > 0.0: return
	_kr_t = randf_range(0.7, 2.6)
	if lov.doba == 2 and randf() < 0.5: return
	var c := clun.global_position
	var l := lov.hejna(c.x, c.z, 60.0).filter(func(s: Dictionary) -> bool: return s.h < 4.5 and Ryby.DB[s.d].vr != "dno")
	if l.is_empty(): return
	var s: Dictionary = l.pick_random()
	if randf() > 0.35 + 0.65 * float(Ryby.DB[s.d].cas[lov.doba]): return
	var q := lov.poloha(s) + Vector2(randfn(0, 2.5), randfn(0, 2.5))
	if dno.hloubka(q.x, q.y) < 0.5: return
	var at := Vector3(q.x, w.region.water_level(q.x, q.y), q.y)
	kruh(at, clampf(0.35 + pow(float(s.kg), 0.4) * 0.35, 0.3, 1.5))
	if randf() < 0.18:
		_cakl(at, clampf(pow(float(s.kg), 0.4) * 0.3, 0.15, 0.9))
		Sfx.play3d("splouch_ryba", at, -10.0)

func _okoli(dt: float) -> void:
	_okoli_t -= dt
	if _okoli_t > 0.0: return
	_okoli_t = 0.25
	var c := clun.global_position
	var hl := dno.hloubka(c.x, c.z)
	pod = {h = hl, pov = dno.povaha(c.x, c.z), voda = dno.jmeno(c.x, c.z)}
	okoli = []
	for s: Dictionary in lov.hejna(c.x, c.z, 15.0):
		var r: float = 1.0 - lov.poloha(s).distance_to(Vector2(c.x, c.z)) / 15.0
		okoli.append({h = float(s.h), n = int(s.n), d = s.d, s = r, kg = float(s.kg)})
	hud.sonar(hl, pod.pov, okoli, h if stav in ["voda", "zaber"] and Vybava.st().technika == "vertikal" else (h if stav == "boj" and Vector2(p.x - c.x, p.z - c.z).length() < 14.0 else -1.0))

# ---------- obraz ----------
func render(dt: float) -> void:
	if not active: return
	a.visual(dt)
	clun.visual(dt)
	var cb := clun.global_transform
	var oci: Vector3
	var smer_y := yaw
	var sk := sklon
	var jede := stav == "jizda"
	if stav == "breh":
		_obraz_brehu(dt)
		return
	if not zver.L.is_empty(): zver.obraz(dt)
	if jede:
		oci = cb * Vector3(0.0, 1.12, 0.95)
	else: oci = cb * Vector3(0.0, VYSKA, 0.35)
	oci.y = lerpf(oci.y, clun.global_position.y + (1.12 if jede else VYSKA), 0.55)
	# pohled za nástrahou
	var fov := 62.0
	if stav in ["let", "voda", "zaber", "boj"]:
		var c := p if stav != "let" else p
		if stav == "boj" and boj.skok > 0.0: c.y += boj.vys
		var d := c - oci
		var ds := Vector2(d.x, d.z).length()
		var ty := atan2(d.x, -d.z)
		var ts := clampf(atan2(d.y, ds) + (0.05 if stav == "boj" else 0.03), -1.0, 0.5)
		var vol: bool = (_in.get("look", Vector2.ZERO) as Vector2).length() > 0.1
		if Vybava.st().technika == "vertikal" and stav != "boj": ts = -0.52
		if not vol:
			var k := 1.0 - exp(-dt * (4.0 if stav == "let" else 2.4))
			yaw = lerp_angle(yaw, ty, k)
			sklon = lerpf(sklon, ts, k)
		smer_y = yaw
		sk = sklon
		fov = lerpf(62.0, 30.0, smoothstep(6.0, 38.0, ds)) if stav != "let" else 56.0
		if stav == "boj": fov = lerpf(62.0, 40.0, smoothstep(6.0, 45.0, ds))
	elif stav == "ulovek": fov = 55.0
	elif jede:
		fov = 64.0 + 8.0 * clun.skluz
		smer_y = yaw
		# bez páčky pohledu se kamera vrací po směru jízdy
		if (_in.get("look", Vector2.ZERO) as Vector2).length() < 0.05 and clun.vel.length() > 1.0:
			yaw = lerp_angle(yaw, clun.kurz, 1.0 - exp(-dt * 1.6))
			sklon = lerpf(sklon, -0.07, 1.0 - exp(-dt * 1.2))
	_fov = lerpf(_fov, fov, 1.0 - exp(-dt * 3.0))
	var hb := cb.basis.orthonormalized()
	var naklon := atan2(-hb.x.y, hb.y.y) * 0.35
	var b := Basis(Vector3.UP, -smer_y) * Basis(Vector3.RIGHT, sk) * Basis(Vector3.FORWARD, naklon)
	var cam := seat.cam
	cam.near = 0.05
	cam.fov = _fov
	cam.global_transform = Transform3D(b, oci)
	_celovka.visible = w.moon or w.sun_dir.y < 0.05
	_celovka.shadow_enabled = false
	_celovka.global_transform = Transform3D(b * Basis(Vector3.RIGHT, -0.12), oci + Vector3(0, 0.14, 0))
	_prut_v_ruce(dt, oci, smer_y, cb)
	_ryba_obraz(dt, oci, smer_y)
	hud.obnov(dt)
	Sfx.clun(clun, self, dt)

func _obraz_brehu(dt: float) -> void:
	chodec.yaw = yaw
	chodec.sklon = sklon
	var t := chodec.pohled()
	_fov = lerpf(_fov, 70.0 if chodec.bezi else 64.0, 1.0 - exp(-dt * 4.0))
	var cam := seat.cam
	cam.near = 0.05
	cam.fov = _fov
	klepnuti = maxf(klepnuti - dt * 5.0, 0.0)
	t.basis = t.basis * Basis(Vector3.RIGHT, -0.012 * klepnuti * absf(sin(klepnuti * 9.0)))
	cam.global_transform = t
	trava.krok(chodec.p)
	tabor.obraz(t, dt)
	zver.obraz(dt)
	jesk.obraz()
	_celovka.visible = w.moon or w.sun_dir.y < 0.05 or jesk.uvnitr
	_celovka.shadow_enabled = jesk.uvnitr
	_celovka.spot_range = 34.0 if jesk.uvnitr else 16.0
	_celovka.spot_attenuation = 0.62 if jesk.uvnitr else 1.1
	_celovka.light_energy = (4.6 if jesk.uvnitr else 2.6) / maxf(w.base_exposure, 0.3)
	_celovka.light_color = Color(1.0, 0.95, 0.86) if jesk.uvnitr else Color(1.0, 0.90, 0.74)
	_celovka.global_transform = Transform3D(t.basis * Basis(Vector3.RIGHT, -0.12), t.origin + Vector3(0, 0.14, 0))
	udice.visible = false
	hud.obnov(dt)
	Sfx.breh(chodec, dt)

func _prut_v_ruce(dt: float, oci: Vector3, sy: float, cb: Transform3D) -> void:
	var yb := Basis(Vector3.UP, -sy)
	var na := udice.nastraha
	var s := Vybava.st()
	udice.visible = stav != "ulovek"
	udice.ruce(stav != "jizda")
	var f := yb * Vector3.FORWARD
	var r := yb * Vector3.RIGHT
	if stav == "jizda":
		# prut leží v držáku
		var dr := clun.model.find_child("Drzak", true, false) as Node3D if clun.model else null
		var t := dr.global_transform if dr else cb * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(-0.6, 0.5, -0.4))
		var cil := p if vlaci else t.origin - t.basis.z
		udice.drz(t.origin, -t.basis.z.normalized(), Vector3.UP, cil, (0.28 + 0.12 * sin(_t * 5.0)) if vlaci else 0.0, dt)
		na.visible = vlaci and h < 1.5
		if vlaci:
			na.global_position = Vector3(p.x, p.y - h, p.z)
			udice.vlasec(Vector3(p.x, p.y - 0.02, p.z), L * 0.006, p.y, true)
		else: udice.vlasec(Vector3.ZERO, 0, 0, false)
		return
	# ruce se drží v dolní části obrazu i při pohledu nahoru a dolů
	var ruka := oci + f * 0.50 + r * 0.17 - Vector3.UP * 0.37 + (Vector3.UP * sin(sklon) * 0.5 if stav != "naprah" else Vector3.ZERO)
	var zd := 0.24
	var strana := 0.05
	var sila := 0.0
	var kam := udice.global_position + f * 20.0
	match stav:
		"prut": zd = 0.62
		"naprah": zd = lerpf(0.7, 2.35, smoothstep(0.0, 0.5, _t) * (0.55 + 0.45 * naprah))
		"let": zd = lerpf(0.35, 1.3, _trh)
		"voda", "zaber":
			zd = 0.30 + prut.y * 0.75 + (0.25 if s.technika == "polozena" else 0.0)
			strana = 0.10 + prut.x * 0.9
			kam = p
			sila = 0.03 + vedeni * 0.10 + 0.0004 * float(Vybava.nastraha().g)
			if stav == "zaber": sila += float(_zab.sila) * (0.35 if s.technika != "plavana" else 0.05)
		"boj":
			zd = 0.72 + prut.y * 0.62 + _trh * 0.4
			strana = 0.10 + prut.x * 0.95
			kam = boj.p + Vector3(0, boj.vys, 0)
			sila = clampf(boj.T / (float(Vybava.prut().zat) * 0.62), 0.0, 1.5)
	if _trh > 0.0 and stav in ["voda", "zaber"]: zd += _trh * 0.5
	var smer := (f * cos(zd) + Vector3.UP * sin(zd)).rotated(Vector3.UP, -strana)
	var nah := r.cross(smer)
	udice.drz(ruka, smer.normalized(), nah if nah.y > -0.2 else -nah, kam, sila, dt)
	udice.toc((float(_in.get("rt", 0.0)) * float(Vybava.navijak().v) * 6.5) if stav in ["voda", "boj", "zaber"] else 0.0, dt)
	var tip := udice.spicka()
	var sp := udice.splavek
	var plav: bool = s.technika == "plavana"
	match stav:
		"prut", "naprah":
			# nástraha visí pod špičkou
			var v_ := tip + Vector3(sin(_t * 2.1) * 0.03, -0.55, cos(_t * 1.7) * 0.03)
			na.visible = true
			na.global_position = v_
			na.global_transform.basis = Basis(Vector3.UP, -sy).scaled(na.global_transform.basis.get_scale())
			sp.visible = plav
			if plav: sp.global_position = v_ + Vector3(0, 0.22, 0)
			udice.vlasec(v_, 0.0, -9999.0, true)
		"let":
			na.visible = true
			na.global_position = p
			sp.visible = plav
			if plav: sp.global_position = p + Vector3(0, 0.12, 0)
			udice.vlasec(p, 0.02 * tip.distance_to(p), -9999.0, true)
		"voda", "zaber":
			var hl := p.y + w.region.vlna(p.x, p.z)
			var pon := 0.0
			var nakl := 0.10
			if stav == "zaber": pon = float(_zab.sila) * (0.30 if _zab.plny else 0.07) + (float(_zab.cas) * 0.35 if _zab.plny else 0.0)
			sp.visible = plav and pon < 0.45
			if plav:
				if h < float(s.hloubka) - 0.3 and h < hd - 0.2: nakl = 0.9 # než se nástraha potopí, splávek leží
				elif float(s.hloubka) > hd + 0.1: nakl = 0.7
				nakl += vedeni * 0.8
				var bob := sin(_t * 1.9) * 0.010 + sin(_t * 3.1) * 0.006
				sp.global_transform = Transform3D(Basis(r, minf(nakl, 1.35)).scaled(Vector3.ONE * clampf(tip.distance_to(p) * 0.16, 1.35, 5.0)), Vector3(p.x, hl + bob - pon, p.z))
			na.visible = h < 3.0 and (not plav)
			na.global_transform = Transform3D(_za_ockem(tip - p, clampf(vedeni * 3.0, 0.0, 1.0)), Vector3(p.x, hl - h + (0.004 if s.technika == "muska" and h < 0.05 else 0.0), p.z))
			_pod_vodou(na, h > 0.03, hl)
			var d := tip.distance_to(p)
			udice.vlasec(Vector3(p.x, hl - 0.03, p.z) + (Vector3(0, 0.06, 0) if plav else Vector3.ZERO), d * lerpf(0.045, 0.004, clampf(vedeni * 2.0 + sila * 0.6, 0.0, 1.0)), hl, true)
		"boj":
			na.visible = false
			sp.visible = false
			var q := Vector3(boj.p.x, boj.hlad + w.region.vlna(boj.p.x, boj.p.z) + boj.vys - (0.03 if boj.skok <= 0.0 else -0.05), boj.p.z)
			if boj.skok <= 0.0 and h > 0.4:
				# vlasec mizí pod hladinu tam, kde ji protne
				var u := (tip.y - boj.hlad) / maxf(tip.y - boj.p.y, 0.05)
				q = tip.lerp(boj.p, clampf(u, 0.05, 1.0))
				q.y = boj.hlad + w.region.vlna(q.x, q.z) - 0.02
			udice.vlasec(q, 0.0 if boj.T > 0.15 else tip.distance_to(q) * 0.05, q.y - 0.02, true)

## Nástraha visí za očkem ve své ose -Y: bez pohybu dolů, při vedení za vlascem
func _za_ockem(k: Vector3, vede: float) -> Basis:
	var y := Vector3.UP.lerp(Vector3(k.x, 0.0, k.z).normalized(), vede if Vybava.st().technika != "muska" else 1.0).normalized()
	var x := y.cross(Vector3(k.z, 0.3, -k.x)).normalized()
	return Basis(x, y, x.cross(y)) * Basis(Vector3.UP, sin(_t * 9.0) * 0.35 * vede)

func _pod_vodou(n: Node3D, on: bool, hl: float) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not on:
			mi.material_override = null
			continue
		if mi.material_override == null or not mi.has_meta("pod"):
			var m: ShaderMaterial = mi.get_meta("pod") if mi.has_meta("pod") else null
			if m == null:
				m = _pod.duplicate()
				var src := mi.get_active_material(0) as ShaderMaterial
				if src:
					var tx: Variant = src.get_shader_parameter("t_a")
					if tx: m.set_shader_parameter("t_a", tx)
					var cl: Variant = src.get_shader_parameter("col")
					if cl: m.set_shader_parameter("col", cl)
				m.set_shader_parameter("svetlo", w.sun_col * 0.25 * maxf(w.sun_dir.y, 0.1) + w.amb * 0.9)
				mi.set_meta("pod", m)
			mi.material_override = m
		(mi.get_meta("pod") as ShaderMaterial).set_shader_parameter("hlad", hl)

func _ryba_obraz(dt: float, oci: Vector3, sy: float) -> void:
	if _rm == null: return
	var m: ShaderMaterial = _rm.get_meta("mat") if _rm.has_meta("mat") else null
	var cm := Ryby.delka(ryba.druh, ryba.kg) * 0.01
	if boj: _q0 += dt * (4.0 + 9.0 * boj.v.length() / maxf(boj.vm, 0.1))
	elif cm > 1.25: _q0 += dt * 3.0
	if m:
		m.set_shader_parameter("plav", _q0)
		m.set_shader_parameter("rozkmit", 0.12 if boj == null else 0.16)
		m.set_shader_parameter("wetness", 0.8)
	if stav == "boj":
		var dir := boj.v.normalized() if boj.v.length() > 0.1 else -Vector3(sin(sy), 0, -cos(sy))
		var pos := boj.p
		if boj.skok > 0.0:
			var up := clampf(boj._vy / 4.0, -0.9, 0.9)
			dir = (Vector3(dir.x, 0, dir.z).normalized() + Vector3.UP * up * 1.6).normalized()
			pos = Vector3(boj.p.x, boj.hlad + boj.vys, boj.p.z)
		pos.y += w.region.vlna(pos.x, pos.z)
		var nad := boj.skok > 0.0
		_rm.visible = nad or h < 3.2
		var up_v := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
		var bb := Basis.looking_at(dir, up_v)
		var ok := _oko(ryba.druh)
		if ok != 0.0 and not nad: bb = bb * Basis(Vector3.BACK, ok * PI * 0.5) # platýs plave naležato okem vzhůru
		if nad: bb = bb * Basis(Vector3.FORWARD, sin(boj.skok * 9.0) * 0.9)
		elif boj.stam < 0.2 and h < 0.7: bb = bb * Basis(Vector3.FORWARD, 1.1) # unavená ryba se u hladiny převrací na bok
		_rm.global_transform = Transform3D(bb.scaled(Vector3.ONE * cm), pos)
		if not nad:
			_pod_ryba(true)
		else: _pod_ryba(false)
		if not nad and h < 0.35 and randf() < dt * 5.0: kruh(Vector3(boj.p.x, 0, boj.p.z), 0.5)
		return
	if stav == "ulovek":
		if cm > 1.25: _u_boku(dt, m, cm)
		else: _v_rukou(dt, oci, sy, m, cm)
		return
	_rm.visible = false

## Velká ryba zůstává ve vodě u boku člunu, na opačné straně než zakotvený letoun
func _u_boku(dt: float, m: ShaderMaterial, cm: float) -> void:
	if _ruce_ryba: _ruce_ryba.visible = false
	if _od != "":
		# puštěná ryba se odrazí ocasem a zmizí v hloubce
		if not _od_voda:
			_od_voda = true
			Sfx.play("splouch_velky", -3.0)
			_cakl(_od_z.origin, 0.8)
			kruh(_od_z.origin, 1.6)
		_rm.visible = _od == "ven" and _od_t < 1.15
		_q0 += dt * 9.0
		if m: m.set_shader_parameter("rozkmit", 0.14)
		var vpr := -_od_z.basis.z.normalized()
		_rm.global_transform = Transform3D(_od_z.basis, _od_z.origin + vpr * (0.4 * _od_t + 1.5 * _od_t * _od_t) - Vector3.UP * (0.15 + 0.9 * _od_t * _od_t))
		_pod_ryba(true)
		return
	_pod_ryba(false)
	var st := -1.0
	var kl := clun.global_transform.affine_inverse() * a.global_position
	if kl.length() < 15.0 and kl.x < 0.0: st = 1.0
	var cy := Basis(Vector3.UP, -clun.kurz)
	var q := clun.global_position + cy * Vector3(st * (1.18 + 0.08 * cm), 0, -0.35)
	var ok := _oko(ryba.druh)
	var bb := cy * Basis(Vector3.UP, 0.05 * sin(_t * 0.4)) * (Basis(Vector3.BACK, ok * PI * 0.5) if ok != 0.0 else Basis(Vector3.FORWARD, st * 0.95))
	var kk := 1.0 - exp(-dt * 3.0)
	yaw = lerp_angle(yaw, clun.kurz + st * 1.12 + 0.26, kk) # kartička úlovku je vpravo, ryba vlevo
	sklon = lerpf(sklon, -0.60, kk)
	_rm.visible = true
	_rm.global_transform = Transform3D(bb.scaled(Vector3.ONE * cm), Vector3(q.x, clun.hlad + clun.vln + 0.03 * cm + sin(_t * 1.3) * 0.02, q.z))
	if m: m.set_shader_parameter("rozkmit", 0.012 + 0.05 * _cuknuti(dt))

## Síla cuknutí 0..1: rychle naskočí, pomalu odezní, další přijde za pár sekund
func _cuknuti(dt: float) -> float:
	_skub += dt
	if _skub > _skub_za:
		_skub = 0.0
		_skub_za = randf_range(3.5, 7.5)
		Game.rumble(0.12, 0.0, 0.12)
	return (1.0 - exp(-_skub * 22.0)) * exp(-_skub * 3.4)

## Ryba v rukou. Ruce i ryba mají společný pohyb a dlaně drží na obrysu těla, i když se ryba prohne.
func _v_rukou(dt: float, oci: Vector3, sy: float, m: ShaderMaterial, cm: float) -> void:
	_pod_ryba(false)
	var yb := Basis(Vector3.UP, -sy)
	var jedna := cm < 0.34 # malá ryba leží na jedné dlani
	var cuk := _cuknuti(dt) if _od == "" else 0.7
	_q0 += dt * (2.0 + 17.0 * cuk)
	var rozkmit := 0.006 + 0.07 * cuk + 0.05 * exp(-_t * 1.6)
	if m: m.set_shader_parameter("rozkmit", rozkmit)
	# zvednutí z podběráku: zdola do výšky očí, na konci zpomalí
	var k := 1.0 - pow(1.0 - clampf((_t - 0.12) / 0.95, 0.0, 1.0), 3.0)
	var at := Vector3(0.05 if jedna else 0.0, -0.155 - 0.03 * cm, -(0.50 + 0.42 * cm))
	at += Vector3(0.0, -0.62, 0.10) * (1.0 - k)
	at.y += 0.005 * sin(_t * 1.5) + 0.010 * cuk * sin(_q0 * 1.3)
	var hybat := smoothstep(0.8, 2.0, _t)
	var nat := 0.11 * sin((_t - 0.8) * 0.6) * hybat
	var nakl := 0.35 * (1.0 - k) + 0.03 * sin(_t * 0.9) * hybat + 0.05 * cuk * sin(_q0)
	var pryc := 0.0
	if _od != "":
		pryc = smoothstep(0.0, 0.42 if _od == "ven" else 0.5, _od_t)
		at += Vector3(0.0, -0.16, -0.10) * pryc if _od == "ven" else Vector3(0.12, -0.70, 0.10) * pryc
	var g := Transform3D(yb * Basis(Vector3.UP, nat) * Basis(Vector3.BACK, nakl), oci + yb * at)
	var hlava := -1.0 if _oko(ryba.druh) > 0.0 else 1.0 # 1 = hlavou doleva
	var rb := g.basis * Basis(Vector3.UP, hlava * PI * 0.5) * Basis(Vector3.RIGHT, 0.05)
	var F := Transform3D(rb.scaled(Vector3.ONE * cm), g.origin)
	if _od == "": sklon = lerpf(sklon, 0.03, 1.0 - exp(-dt * 3.0))
	else: sklon = lerpf(sklon, -0.30 if _od == "ven" else -0.05, 1.0 - exp(-dt * 4.0))
	# ruce: pod tělem za hlavou a u ocasu
	if _ruce_ryba and _ruka_l and _ruka_p:
		_ruce_ryba.visible = _t > 0.1
		_ruka_l.visible = not jedna
		var dolu := Vector3.ZERO
		if _od == "ven": dolu = Vector3.DOWN * 0.8 * smoothstep(0.45, 0.95, _od_t) # prázdné ruce zmizí z obrazu
		if jedna: _dlan(_ruka_p, F, g.basis * Basis(Vector3.UP, 0.25), -0.04, rozkmit, cm, dolu)
		else:
			_dlan(_ruka_l, F, g.basis, -0.21 if hlava > 0.0 else 0.23, rozkmit, cm, dolu)
			_dlan(_ruka_p, F, g.basis, 0.23 if hlava > 0.0 else -0.21, rozkmit, cm, dolu)
	_rm.visible = _t > 0.1
	if _od == "ven" and _od_t > 0.38:
		# ryba sklouzne z rukou a obloukem do vody
		var x := _od_t - 0.38
		if not _od_voda and _od_z.origin.y + 0.5 * x - 4.9 * x * x < clun.hlad + clun.vln:
			_od_voda = true
			var c := _od_z.origin + yb * Vector3(0, 0, -1.9 * x)
			c.y = clun.hlad + clun.vln
			Sfx.play("splouch_ryba", -2.0)
			_cakl(c, clampf(0.25 + 0.5 * cm, 0.25, 0.8))
			kruh(c, 1.2)
		if _od_voda: _rm.visible = false
		var dop := smoothstep(0.0, 0.35, x)
		var cil := yb * Basis(Vector3.RIGHT, -0.3)
		F = Transform3D(Basis(_od_z.basis.get_rotation_quaternion().slerp(cil.get_rotation_quaternion(), dop)).scaled(Vector3.ONE * cm), _od_z.origin + yb * Vector3(0, 0, -1.9 * x) + Vector3.UP * (0.5 * x - 4.9 * x * x))
	else: _od_z = F
	_rm.global_transform = F

## Dlaň pod břichem ryby v místě z (-0,5 hlava, 0,5 ocas); sleduje i prohnutí těla
func _dlan(n: Node3D, F: Transform3D, b: Basis, z: float, rozkmit: float, cm: float, dolu: Vector3) -> void:
	var o: PackedFloat32Array = _rm.get_meta("bricho", PackedFloat32Array())
	var t := z + 0.5
	var y := 0.0
	if o.size() == 21: y = (o[clampi(floori(t * 20.0), 0, 20)] + o[clampi(ceili(t * 20.0), 0, 20)]) * 0.5
	var bok := rozkmit * (0.08 + t * t) * sin(_q0 - t * 5.2)
	n.global_transform = Transform3D(b, F * Vector3(bok, y, z) + b * Vector3(0, 0.014, 0) + dolu)

## Která strana platýse nese oči: 1 pravá, -1 levá, 0 běžná ryba
static func _oko(d: String) -> float: return {"platys": 1.0, "halibut": 1.0, "platys_letni": -1.0}.get(d, 0.0)

var _q0 := 0.0
func _pod_ryba(on: bool) -> void:
	for mi: MeshInstance3D in _rm.find_children("*", "MeshInstance3D", true, false):
		var m: ShaderMaterial = _rm.get_meta("mat")
		if not on:
			mi.material_override = m
			continue
		if not _rm.has_meta("pod"):
			var q := _pod.duplicate() as ShaderMaterial
			q.set_shader_parameter("t_a", m.get_shader_parameter("t_a"))
			q.set_shader_parameter("svetlo", w.sun_col * 0.25 * maxf(w.sun_dir.y, 0.1) + w.amb * 0.9)
			_rm.set_meta("pod", q)
		var u: ShaderMaterial = _rm.get_meta("pod")
		u.set_shader_parameter("hlad", boj.hlad + w.region.vlna(boj.p.x, boj.p.z) if boj else clun.hlad + clun.vln)
		u.set_shader_parameter("plav", _q0)
		u.set_shader_parameter("rozkmit", 0.16)
		mi.material_override = u
