class_name Hrac
extends CharacterBody3D
## Hrdina: pohyb, skok, dřep, tlačení a tahání beden, nošení věcí, štětec.
const SPEED := 4.6
const CROUCH := 1.9
const G_UP := 22.0
const G_DN := 30.0
const JUMP := 8.1
var L: Level
var rig: Rig
var hearts := 5
var max_hearts := 5
var color := ""            # barva na štětci
var zas := {}              # zásoba barev: barva → porce
const PORCI := 3
var held: Vec = null       # nesená věc
var nakres: Vec = null     # kalamář, ze kterého hráč právě kreslí cestu
var keys: int:            # klíče mají hráči společné
	get: return L.klice
	set(v): L.klice = v
var por := 0               # pořadí hráče
var kdo := "kubik"
var vst := Vstup.new()
var visi := false          # visí na nitkách uprostřed scény, nepadá
var aktiv := 0.0           # jak moc se hráč v poslední době hýbal
var _za: Hrac = null       # bublina letí za tímto hráčem
var _za_t := 0.0
var _za_a := Vector3.ZERO
var _za_plne := false
var dir := Vector3(1, 0, 0)
var inv := 0.0             # nezranitelnost
var frozen := false
var crouch := false
var dead := false
var safe := Vector3.ZERO
var brush: Node3D
var _coy := 0.0
var _buf := 0.0
var _swing := 0.0
var boj := false           # mávl po nepříteli: takový mách hotové věci nepřebarví
var _mimo := false         # předchozí mách po nepříteli nikoho nezasáhl (je za překážkou nebo má štít): další už zase barví
var _swing_hit := []
var _safe_t := 0.0
var _push_t := 0.0
var _grab: Vec = null
var _grab_t := 0.0         # jak dlouho bednu drží
var _grab_kl := false      # úchop po krátkém stisku: drží i bez tlačítka, dokud se nestiskne znovu
var _step := 0.0
var _air := 0.0
var _vy := 0.0
var _col: CollisionShape3D
var _shp: CapsuleShape3D
var _busy := 0.0
var odraz := 0            # kolikátý odraz od želé po sobě (na zemi se nuluje)
var odrazu := 0
var _brzdi := false
var skl := 0.0             # rychlost skluzu po břiše, 0 = neklouže
var dlouhy := false        # letí skokem ze skluzu
var _skl_hit := []
var kava := 0.0           # kolik sekund ještě běhá rychleji
var bosa := 0.0           # kolik sekund ještě skáče naboso (výš)
var _op := 0.0             # stojí na proudu vody
var _bub: MeshInstance3D
var ice := false
var wind := Vector3.ZERO
var falls := 0
## Stupeň tohoto dítěte: -1 = nejmenší, 0 = Pohádka, 1 = Dobrodružství, 2 = Hrdina.
var um: int:
	get: return Game.stupen(kdo)
func po(a: Variant, b: Variant, c: Variant) -> Variant: return [a, a, b, c][um + 1]
var nosic: Hrac = null     # kdo tohoto hráče nese na zádech
var _kam: Hrac = null      # kamarád, u kterého hráč drží tlačítko
var _kam_t := 0.0
var _vez_t := 0.0
var hits := 0
var _platv := Vector3.ZERO

func _init() -> void:
	platform_floor_layers = 0; platform_wall_layers = 0; collision_layer = 2; collision_mask = 1 | 8 | 16; floor_snap_length = .25; floor_max_angle = deg_to_rad(50); safe_margin = .02; wall_min_slide_angle = deg_to_rad(5)
	_shp = CapsuleShape3D.new(); _shp.radius = .28; _shp.height = 1.0; _col = CollisionShape3D.new(); _col.shape = _shp; _col.position.y = .5; add_child(_col)
func _ready() -> void:
	var jako_k := por == 0 and Game.bonus("kankal"); rig = Rig.new("kankal_barevny" if jako_k else kdo); add_child(rig); if not jako_k: rig.hat(Game.cepice(kdo))
	if Game.bonus("boty"): bosa = 1e9
	if L.hraci.size() > 1: _krouzek()
	brush = Mats.model("stetec", true); (rig.n.dlan_p if rig.n.has("dlan_p") else rig).add_child(brush); set_color("")
	max_hearts = po(5, 4, 3); hearts = max_hearts
	_bub = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .85; s.height = 1.7; _bub.mesh = s; var bm := ShaderMaterial.new(); bm.shader = preload("res://shaders/bublina.gdshader"); _bub.material_override = bm; _bub.position.y = .5; _bub.visible = false; _bub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_bub)
func set_color(c: String) -> void:
	color = c; if c != "": saje = ""
	var b := brush.find_child("barva", true, false) if brush else null
	if b: Mats.tint(b, Hra.c(c) if saje == "" else Hra.c(saje).lerp(Color.WHITE, .55))
	if L and L.hud: L.hud.refresh()

# --- paleta: barvy se nosí s sebou, vybírají a míchají přímo u postavy
## Ve více hráčích unese každý jen jednu základní barvu, míchá se plácnutím.
func spolu() -> bool: return L.hraci.size() > 1
func ma(c: String) -> bool: return c != "" and (int(zas.get(c, 0)) > 0 or not spolu() and Game.Z_CEHO.has(c) and Game.Z_CEHO[c].all(func(q): return int(zas.get(q, 0)) > 0))
func porci(c: String) -> int:
	if int(zas.get(c, 0)) > 0 or not Game.Z_CEHO.has(c) or spolu(): return zas.get(c, 0)
	return mini(zas.get(Game.Z_CEHO[c][0], 0), zas.get(Game.Z_CEHO[c][1], 0))
## Přidá porce. Smíchaná barva se jednomu hráči rozloží zpátky na základní.
func pridej(c: String, n := 1, vymen := false) -> void:
	if Game.Z_CEHO.has(c) and not spolu(): for q in Game.Z_CEHO[c]: pridej(q, n)
	else:
		if spolu() and not Game.Z_CEHO.has(c):
			for q in ["r", "b", "y"]:
				if q == c or int(zas.get(q, 0)) == 0: continue
				if not vymen: return
				zas.erase(q)
		zas[c] = mini(PORCI, int(zas.get(c, 0)) + n)
	if color == "" or not ma(color): set_color(c)
	else: L.hud.refresh()
## Vejde se ještě porce této barvy?
func unese(c: String) -> bool: return int(zas.get(c, 0)) < PORCI and not (spolu() and ["r", "b", "y"].any(func(q): return q != c and int(zas.get(q, 0)) > 0))
func utrat(c: String) -> void:
	if int(zas.get(c, 0)) > 0: zas[c] -= 1
	elif Game.Z_CEHO.has(c): for q in Game.Z_CEHO[c]: zas[q] = maxi(0, int(zas.get(q, 0)) - 1)
	set_color(color if ma(color) else "")
var saje := ""             # prázdná sklenička, kterou má vybranou: tuhle barvu bude brát z věcí
## Co udělá mávnutí s věcí barvy st: [nová barva věci, co se vrátí na paletu, co se z ní vezme].
## Suchý štětec barvu z věci bere. Mokrý ji přidá, a co smíchat nejde, to vymění. Mávnutí správnou barvou (cil) udělá z věci rovnou tu správnou.
## V Pohádce suchý štětec pozná sám, co do ní nepatří.
func smichej(st: String, cil := "") -> Array:
	var z: Array = Game.Z_CEHO.get(st, []); var c := color
	if c == "" and saje in z: c = saje
	elif c == "" and um <= 0 and cil in z: c = z[1 - z.find(cil)]
	elif c == "" and saje != "" and saje != st and st != "": return [st, "", ""]
	if color == "":      # suchý štětec barvu bere
		if c in z: return [z[1 - z.find(c)], c, ""]
		return ["", st, ""]
	# mokrý štětec vždycky vede ke správné barvě, když ji má, nebo když z věci stačí ubrat tu, kterou sám nese
	if c in z:
		var d: String = z[1 - z.find(c)]
		if cil == d or spolu() and cil != c: return [d, c, ""]
		return [c, st, c] if spolu() else [c, d, ""]
	if c == st: return ["", st, ""]
	if c != cil and Game.MIX.has(st + c): return [Game.MIX[st + c], "", c]
	return [c, st, c]
## Vejde se zpátky na paletu to, co mávnutí r vrátí? Počítá s tím, že se zároveň jedna porce spotřebuje.
func vejde(r: Array) -> bool:
	if prijme(r[1]): return true
	if r[2] == "" or int(zas.get(r[2], 0)) == 0: return false
	var z := zas; zas = z.duplicate(); zas[r[2]] -= 1; var o := prijme(r[1]); zas = z; return o
## Vejde se barva zpátky na paletu? Ve více hráčích nese každý jen jednu.
func prijme(c: String) -> bool: return c == "" or not spolu() or Game.Z_CEHO.has(c) or unese(c)
const KOLO := ["r", "o", "y", "g", "b", "p"]      # smíchaná barva leží na kole mezi těmi, ze kterých vznikla
static func uhel(i: int) -> float: return -PI / 2 + i * PI / 3
func vyber(c: String) -> void:
	if not ma(c) and c in ["r", "y", "b"]:      # prázdná sklenička: štětec bude tuhle barvu brát z věcí
		saje = c; set_color(""); Zvuk.play("vysati", 1.7, -10)
		if L.world >= 3: L.jiskra_say("brat_1", true)
		return
	if not ma(c):
		Zvuk.play("spatna_barva", 1.2, -4)
		if Game.Z_CEHO.has(c): L.hint_color(c)
		return
	if c != color:
		Zvuk.play("namoceni", 1.15, -4); L.burst(global_position + Vector3.UP * 1.1, Hra.c(c), 8)
		if Game.Z_CEHO.has(c): L.toast_color(c, Game.Z_CEHO[c][0], Game.Z_CEHO[c][1])
	set_color(c)
var pal := -1.0            # jak dlouho je paleta otevřená (-1 = zavřená)
var pal_c := ""            # barva, na kterou míří páčka
func _paleta(dt: float) -> void:
	if not L.ma_paletu(): return
	if vst.ted("paleta") and frozen: _pal_ceka = true      # stisk během rozhovoru platí, jakmile rozhovor skončí
	if not vst.drzi("paleta"): _pal_ceka = false
	if pal < 0.0:
		if not frozen and (vst.ted("paleta") or _pal_ceka): pal = 0.0; pal_c = ""; _pal_o = false; _pal_n = ""; _pal_nt = 0.0; _pal_v = vst.pohyb(); _pal_ceka = false
		return
	var d := dt / Engine.time_scale; pal += d; var v := vst.pohyb(); if frozen: _zavri(); return
	if v.length() < .3: _pal_v = Vector2.ZERO      # páčka vychýlená už před stiskem je běh, ne výběr
	var mir := v.length() > .45 and (_pal_v == Vector2.ZERO or absf(v.angle_to(_pal_v)) > .7 or not _pal_o and pal > .45)
	if mir:
		_pal_v = Vector2.ZERO; var b := 9.0; var n := ""
		for i in 6:
			var o := absf(angle_difference(v.angle(), uhel(i))) - (.02 if i % 2 == 0 else 0.0)
			if o < b: b = o; n = KOLO[i]
		if n != _pal_n: _pal_n = n; _pal_nt = 0.0
		_pal_nt += d; if pal_c == "" or _pal_nt > .09: pal_c = n      # při puštění dvou šipek najednou výběr neuskočí
	if pal > .16 and not spolu() and not Game.test: Engine.time_scale = .25
	if not _pal_o:
		if vst.drzi("paleta"): return
		if pal_c != "": _potvrd()
		else: _pal_o = true; pal = maxf(pal, .13); _pal_t = 0.0      # krátký stisk: paleta zůstane otevřená
		return
	_pal_t = 0.0 if mir else _pal_t + d
	if pal_c != "" and v.length() < .3 or vst.ted("stetec") or vst.ted("skok") or vst.ted("pouzit"): _buf = 0.0; _potvrd()
	elif vst.ted("paleta") or vst.ted("drep") or _pal_t > (4.0 if spolu() else 8.0): _zavri()
var _pal_o := false        # paleta zůstala otevřená po krátkém stisku
var _pal_t := 0.0          # jak dlouho v ní nikdo nic nedělá
var _pal_v := Vector2.ZERO
var _pal_n := ""
var _pal_nt := 0.0
var _pal_ceka := false
## Vybere barvu, na kterou páčka míří, a zavře paletu.
func _potvrd() -> void: var c := pal_c; _zavri(); if c != "": vyber(c)
func _zavri() -> void: pal = -1.0; pal_c = ""; _pal_o = false; Engine.time_scale = 1.0; _pal_konec = Engine.get_physics_frames()
var _pal_konec := -9      # tlačítko, které paletu zavřelo, už nic dalšího neudělá
func _exit_tree() -> void: Engine.time_scale = 1.0

func _process(dt: float) -> void:
	if kava > 0.0: kava -= dt
	if bosa > 0.0:
		bosa -= dt; if not Game.bonus("boty"): for k in ["bota_l", "bota_p"]: if rig.n.has(k): rig.n[k].visible = bosa <= 0.0
	if _kr: _kr.visible = nosic == null
	if brush: brush.rotation.x = lerpf(brush.rotation.x, 2.75 if _swing > 0.0 else 1.6, 1.0 - exp(-dt * 26.0))
func _physics_process(dt: float) -> void:
	vst.tick(); inv = maxf(0, inv - dt); _busy = maxf(0, _busy - dt); aktiv = lerpf(aktiv, Vector2(velocity.x, velocity.z).length() if not dead else 0.0, dt * .8)
	if visi: velocity = Vector3.ZERO; return
	if _za: _let(dt); return
	if nosic: _vez(dt); return
	if dead: if pal >= 0.0: _zavri()
	if dead: return
	_paleta(dt); _drz_kam(dt)
	if vst.ted("skok") and pal < 0.0 and Engine.get_physics_frames() != _pal_konec: _buf = .15
	_buf -= dt
	var ctl := not frozen and _busy <= 0.0 and pal < .12 and Engine.get_physics_frames() != _pal_konec
	var iv := vst.pohyb() if ctl else Vector2.ZERO
	var w := Kamera.right() * iv.x - Kamera.up_dir() * iv.y
	if Game.set_.pomoc_smer and iv.length() > .2:
		# pomoc nesmí držet postavu čelem v překážce, když páčka míří kolem ní
		var rovne := _assist(w); if not is_on_wall() or _push_t > 0.0 or rovne.normalized().dot(get_wall_normal()) > -.9: w = rovne
	_op -= dt; var fl := is_on_floor() or _op > 0.0
	if fl: _dop = []
	if um < 0 and ctl and fl and _grab == null and w.length() > .3 and not crouch: w = _veden(w)
	if fl: _coy = po(.16, .1, .1)
	else: _coy -= dt
	# dřep
	if ctl and held and vst.ted("drep") and is_on_floor(): drop(false)      # věc nejdřív položí
	var want := ctl and vst.drzi("drep") and held == null and _grab == null
	var drepl := want and not crouch
	if want != crouch and (want or not _low()): _set_crouch(want)
	if _grab: _grab_move(w); return
	_skluz(w, dt, fl, drepl, want)
	# rychlost
	var sp := (CROUCH if crouch and fl else SPEED * (1.35 if kava > 0.0 else 1.0) * (.88 if held else 1.18 if odraz > 0 and not fl else 1.0)); var tv := w * sp; var hv := Vector3(velocity.x, 0, velocity.z)
	var acc := (38.0 if fl else 0.0 if frozen else 20.0)      # kdo při scéně zrovna skáče, doletí
	ice = fl and L.slippery(global_position)
	if ice: acc = 5.0 if iv.length() > .1 else 2.2
	if iv.length() > .1 or not ice or velocity.length() < .3: _brzdi = _brzdi and not fl
	elif _brzdi: acc = 13.0      # po dlouhém skoku pustil směr: zastaví, nesjede z další hrany
	if skl > 0.0: hv = dir * skl
	elif dlouhy and not fl: hv = hv.move_toward((w.normalized() if w.length() > .2 else hv.normalized()) * SKL * .96, 9.0 * dt)
	else: hv = hv.move_toward(tv + (wind if not fl or wind.length() > 1.0 else Vector3.ZERO), acc * dt)
	if um < 0 and not fl: hv = _navod(hv)
	velocity.x = hv.x; velocity.z = hv.z
	if w.length() > .15 and skl <= 0.0: dir = w.normalized()
	# svislý pohyb
	if _buf > 0 and _coy > 0 and ctl and not (crouch and _low()): jump()
	if not fl:
		if velocity.y > 0 and not vst.drzi("skok") and _vy > 0: velocity.y -= 26.0 * dt; 
		velocity.y = maxf(-17.0, velocity.y - (G_UP if velocity.y > 0 else G_DN) * dt); _air += dt
	else: _vy = 0; odraz = 0
	var pv := velocity.y; floor_snap_length = 0.0 if _op > 0.0 else .25; move_and_slide()
	if is_on_floor() and _air > .12:
		rig.squash(-clampf(-pv * .02, .05, .25)); Zvuk.play("dopad", randf_range(.95, 1.05), -8 if pv > -9 else -3)
		if pv < -8: L.dust(global_position, 5)
	if is_on_floor() or _op > 0.0:
		if dlouhy and _air > .15: dlouhy = false; _brzdi = iv.length() < .1; if (want or Game.mobil) and iv.length() > .1 and L.slippery(global_position): skl = minf(SKL, Vector2(velocity.x, velocity.z).length() + .6); _skl_hit = []
		_air = 0.0
	_push(w, dt, ctl)
	if ctl:
		if vst.ted("stetec"): swing()
		if vst.ted("pouzit"): use()
	_swing_upd(dt); _stomp(pv); _anim(iv.length(), dt); _safety(dt)
	if por < 3: RenderingServer.global_shader_parameter_set(["g_hrac", "g_hrac2", "g_hrac3"][por], Vector4(global_position.x, global_position.y, global_position.z, 4.2))
	L.malba.walk(global_position, velocity)
	if held: held.global_position = global_position + Vector3(0, 1.12 + rig._y, 0); held.rotation.y = rig.rotation.y

## Směr blízko osy koridoru se přichytí, aby šlo jít rovně i s křížovým ovladačem.
func _assist(w: Vector3) -> Vector3:
	var l := w.length(); var a := atan2(w.z, w.x); var q := roundf(a / (PI / 2)) * PI / 2; var d := angle_difference(a, q); var lim := deg_to_rad(24)
	if absf(d) < lim: a = q
	return Vector3(cos(a), 0, sin(a)) * l
func jump(v := JUMP) -> void:
	_dop = []; dlouhy = skl > 3.6; L.skocil(self)
	if um < 0 and (L.hole_at(global_position.x + dir.x, global_position.z + dir.z) or _pod(global_position + dir * .9) < -1.5): _doskok(dir, 5.0 if dlouhy else 1.4, 1.0, 30 if dlouhy else 14)
	if bosa > 0.0: v *= 1.27
	velocity.y = v; _vy = v; _buf = 0; _coy = 0; _air = .13; rig.squash(.22); Zvuk.play("skok", randf_range(.95, 1.08), -4); L.dust(global_position, 3)
func bounce(v: float) -> void: _dop = []; dlouhy = false; skl = 0.0; velocity.y = v; _vy = 0; _coy = 0; _air = .13; rig.squash(.35)
func _low() -> bool:
	if not crouch: return false
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = .24; q.shape = s; q.transform.origin = global_position + Vector3(0, .74, 0); q.collision_mask = 1 | 8; q.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _set_crouch(c: bool) -> void:
	crouch = c; _shp.height = .57 if c else 1.0; _col.position.y = .285 if c else .5
	if c: Zvuk.play("drep", 1, -8)
## Peřiny: rozběh a dřep = skluz po břiše, jen po ledu. Je dvakrát rychlejší než běh, zahání kaňky a skok z něj doletí přes 5 metrů.
const SKL := 8.6
func _skluz(w: Vector3, dt: float, fl: bool, drepl: bool, want: bool) -> void:
	if L.world != 3: return
	var r := Vector2(velocity.x, velocity.z).length()
	if drepl and fl and r > 2.6 and w.length() > .3 and L.slippery(global_position): skl = SKL; _skl_hit = []; dir = Vector3(velocity.x, 0, velocity.z).normalized(); Zvuk.play("led_klouzani", 1.15); rig.squash(-.2)
	if skl <= 0.0: return
	if not fl and _coy <= 0.0: skl = 0.0; dlouhy = true; return      # sjel z hrany: letí dál
	skl -= dt * (1.4 if L.slippery(global_position) else 18.0)      # mimo led se hned zastaví
	if w.length() > .3: dir = dir.slerp(w.normalized(), minf(1.0, dt * 3.2)).normalized() if dir.dot(w.normalized()) > -.95 else dir
	if not want and not _low() and not Game.mobil or skl < 2.4 or is_on_wall() and get_wall_normal().dot(dir) < -.6: skl = 0.0; return
	if _low(): skl = maxf(skl, 3.5)
	if Engine.get_physics_frames() % 4 == 0: L.dust(global_position - dir * .4, 2)
	if skl > 4.0:
		inv = maxf(inv, .12)
		for e in L.enemies.duplicate():
			if is_instance_valid(e) and not e.dead and not e in _skl_hit and (e is Nepritel or e is Boss and e.weak > 0.0) and e.global_position.distance_to(global_position) < .95 + e.radius: _skl_hit.append(e); e.brushed(self); L.cam.shake = maxf(L.cam.shake, .3)
	if um < 0 and fl and _pod(global_position + dir * .75) < -1.5: jump(); _vy = 0
# --- bedny
func _push(w: Vector3, dt: float, ctl: bool) -> void:
	if not ctl or held or not is_on_floor() or w.length() < .4 or crouch: _push_t = 0; return
	var b := _crate_ahead(w.normalized())
	if b and b.has_method("push"):
		_push_t += dt; rig.pose = "tlaci"
		if _push_t > .16:
			var ax := _axis(w)
			if b.push(ax, self): _busy = .02
			_push_t = .1
	else: _push_t = 0
func _axis(w: Vector3) -> Vector3i: return Vector3i(signi(roundi(w.x * 100)), 0, 0) if absf(w.x) > absf(w.z) else Vector3i(0, 0, signi(roundi(w.z * 100)))
func _crate_ahead(d: Vector3, dal := .92) -> Vec:
	var ax := Vector3(_axis(d)); 
	for t in L.things:
		if t is Bedna and not t.moving and absf(t.global_position.y - global_position.y) < .6:
			var q: Vector3 = t.global_position - global_position; q.y = 0; var al := q.dot(ax); var side := (q - ax * al).length()
			if al > .4 and al < dal and side < .55: return t
	return null
func _grab_move(w: Vector3) -> void:
	velocity = Vector3.ZERO
	if not is_instance_valid(_grab): _grab = null; return
	_grab_t += get_physics_process_delta_time()
	if not vst.drzi("pouzit") and not _grab_kl:
		if _grab_t < .35: _grab_kl = true
		else: pust(); return
	if _grab_kl and _grab_t > .1 and (vst.ted("pouzit") or vst.ted("skok") or vst.ted("stetec")) or _grab.floating or absf(_grab.global_position.y - global_position.y) > .6: pust(); return
	rig.pose = "tlaci"; rig.speed = 0
	if _grab.moving: return
	var gd := _axis(_grab.global_position - global_position); rig.rotation.y = lerp_angle(rig.rotation.y, atan2(gd.x, gd.z), .3)
	if w.length() > .5:
		var ax := _axis(w)
		if ax == gd: _grab.push(ax, self)
		elif ax == -gd: _grab.pull(ax, self)
func pust() -> void: _grab = null; _grab_kl = false; Zvuk.play("bedna_tlaceni", 1.5, -12)
# --- použití věcí
func use() -> void:
	if held:
		var s := _nearest(func(t): return t.accepts(held), 1.7)
		if s: var h := held; drop(false); s.place(h); rig.play("zvedni", .25)
		else: throw()
		return
	var t := _nearest(func(q): return q.can_use(self), 1.6)
	if t:
		var d := t.global_position - global_position; d.y = 0
		if d.length() > .1: dir = d.normalized()
		if t is Bedna: _grab = t; _grab_t = 0.0; _grab_kl = false; Zvuk.play("bedna_tlaceni", 1.2, -8); return
		rig.play("pouzij", .35); t.use(self)
	else:
		_kam = _jezdec(); _kam_t = 0.0
		if _kam == null: _kam = _kamarad(1.6)
# --- nošení na zádech: krátký stisk u kamaráda = plácnutí, podržení = menší se vyhoupne většímu na záda
func _kamarad(r: float) -> Hrac:
	for q in L.hraci: if q != self and not q.dead and q.nosic == null and not q.crouch and q.global_position.distance_to(global_position) < r: return q
	return null
func _jezdec() -> Hrac:
	for q in L.hraci: if q.nosic == self: return q
	return null
func _drz_kam(dt: float) -> void:
	if _kam == null: return
	if not is_instance_valid(_kam) or _kam.dead or frozen: _kam = null; return
	_kam_t += dt
	if not vst.drzi("pouzit"): _kam = null; _placni()
	elif _kam_t > .35:
		var q := _kam; _kam = null
		if q.nosic == self: q.slez(false)
		elif q.global_position.distance_to(global_position) < 1.9:
			if um < q.um: q.vezmi(self)
			else: vezmi(q)
func vezmi(q: Hrac) -> void:
	if q == self or dead or q.dead or nosic or q.nosic or _jezdec() or q._jezdec() or crouch or q.crouch: return
	if q.held: q.drop(false)
	q._grab = null; q.nakres = null; q.nosic = self; q._vez_t = 0.0; q._col.disabled = true; q.process_physics_priority = 1; q.velocity = Vector3.ZERO
	rig.play("zvedni", .3); rig.squash(.2); q.rig.squash(-.3); Zvuk.play("zvednuti"); Zvuk.play("spravne", 1.4, -10); L.burst(global_position + Vector3.UP, Color(1, .85, .3), 10, "hvezda")
func _vez(dt: float) -> void:
	if not is_instance_valid(nosic): nosic = null; _col.disabled = false; return
	var n := nosic; _vez_t += dt; dir = n.dir; velocity = n.velocity
	global_position = n.global_position - dir * (.30 if not n.crouch else .72) + Vector3.UP * ((.46 + n.rig._y) if not n.crouch else 0.0)
	rig.rotation.y = n.rig.rotation.y; rig.pose = "bublina" if n.dead else ("sedi" if not n.crouch else "drep"); rig.speed = n.rig.speed if n.crouch else 0.0; rig.visible = n.rig.visible
	if frozen or n.dead: return
	_paleta(dt); _swing_upd(dt)
	if (vst.ted("skok") or vst.ted("drep")) and not n.crouch: slez(true)
	elif vst.ted("stetec"): swing()
	elif vst.ted("pouzit"): n._placni()
func slez(skok: bool) -> void:
	if nosic == null: return
	var n := nosic; nosic = null; process_physics_priority = 0; _col.disabled = false; global_position = n.global_position + Vector3.UP * .3; velocity = n.velocity; inv = maxf(inv, .6); reset_physics_interpolation()
	if skok: velocity.y = 6.5; _vy = 0; _air = .13; rig.squash(.3); Zvuk.play("skok", 1.15, -4)
## Výzva nad hlavou: [tlačítko, text]. Ukazuje se, jen když u sebe dva různě staří stojí, nebo krátce po naskočení.
func vezeni() -> Array:
	if dead or frozen or held or _grab: return []
	if nosic: return ["skok", "seskočit"] if _vez_t < 3.0 else []
	if _jezdec() or Vector2(velocity.x, velocity.z).length() > .4: return []
	var q := _kamarad(1.4); if q == null or q.um == um or q._jezdec() or q.held or Vector2(q.velocity.x, q.velocity.z).length() > .4: return []
	return ["pouzit", "podržet: vzít na záda" if um > q.um else "podržet: vyskočit na záda"]
# --- pomoc nejmenším: přes schod a mezeru skočí postava sama, před propastí zastaví
func _pod(q: Vector3, dolu := 14.0) -> float:
	var r := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.5, q + Vector3.DOWN * dolu, 1 | 8 | 16, [get_rid()]); var v := get_world_3d().direct_space_state.intersect_ray(r); return v.position.y - global_position.y if v else -99.0
func _veden(w: Vector3) -> Vector3:
	var d := w.normalized(); var a := _pod(global_position + d * .55)
	if a > .3 and a < 1.3:
		if is_on_wall() and not L.things.any(func(t): return t is Bedna and t.global_position.distance_to(global_position) < 1.5): _skoc_sam()      # do bedny se tlačí
	elif a < -1.5:
		var dira: bool = a < -13.0 or L.hole_at(global_position.x + d.x * .55, global_position.z + d.z * .55)
		if not _doskok(d) and not (dira and _doskok(d, 4.5)): return Vector3.ZERO if dira else w      # na zem dole se dá seběhnout
		if L.hraci.size() > 1 and not _dop.is_empty() and _dop[0] is AnimatableBody3D and _dop[0].collision_layer == 64: _dop = []; return Vector3.ZERO      # zavřený list: počká, až se otevře
		if _pod(global_position + d * .2) < -1.5: _skoc_sam()      # odráží se až na hraně
	return w
func _skoc_sam() -> void: if _buf <= 0.0: jump(); _vy = 0
## Najde místo dopadu ve směru d: [těleso, bod v jeho souřadnicích]. Skok nejmenších se na něj sám navede.
var _dop := []
func _doskok(d: Vector3, dolu := 1.4, nahoru := 1.0, kroku := 14, od_l := .9) -> bool:
	_dop = []; var ne: Array[RID] = [get_rid()]; var na := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * .3, global_position + Vector3.DOWN * .4, 1, ne)); if na and na.collider.get_parent() is ListKnihy: ne.append(na.rid)      # list, ze kterého skáče, se právě zavírá
	var od := -1.0; var po_ := 0.0; var tel: Node3D = null; var y := 0.0
	for i in kroku:
		var l := od_l + i * .25; var q := global_position + d * l; var r := PhysicsRayQueryParameters3D.create(q + Vector3.UP * (nahoru + .5), q + Vector3.DOWN * dolu, 1 | 8 | 16 | 64, ne); var v := get_world_3d().direct_space_state.intersect_ray(r); var ok: bool = not v.is_empty() and v.normal.y > .7 and v.position.y - global_position.y < nahoru
		if ok and od < 0.0: od = l; tel = v.collider; y = v.position.y
		if ok and v.collider == tel: po_ = l
		elif od > 0.0: break
	if od < 0.0: return false
	var c := global_position + d * minf(od + .7, (od + po_) * .5 + .1); c.y = y; _dop = [tel, tel.to_local(c)]; return true
## Vodorovná rychlost, se kterou nejmenší doletí na místo dopadu.
func _navod(hv: Vector3) -> Vector3:
	if is_on_floor() or _dop.is_empty() or not is_instance_valid(_dop[0]): return hv
	var c: Vector3 = (_dop[0] as Node3D).to_global(_dop[1]); var h := global_position.y - c.y; var vy := velocity.y; var tl: float
	if vy > 0.0: tl = vy / G_UP + sqrt(maxf(0.0, 2.0 * (h + vy * vy / (2.0 * G_UP)) / G_DN))
	else: tl = (vy + sqrt(maxf(0.0, vy * vy + 2.0 * G_DN * h))) / G_DN
	var v := (c - global_position) / maxf(tl, .06); v.y = 0; return v.limit_length(9.6 if dlouhy else 6.6)
func _nearest(f: Callable, r: float) -> Vec:
	var best: Vec = null; var bd := r
	for t in L.things:
		if not is_instance_valid(t) or not t.enabled: continue
		var d: Vector3 = t.global_position - global_position
		if absf(d.y) > 1.6: continue
		d.y = 0; var l := d.length() - t.reach - maxf(0, d.normalized().dot(dir)) * .3 + (.7 if t is Kamarad else 0.0)      # co se dá udělat jinak, má před zvednutím kaňky přednost
		if l < bd and f.call(t): bd = l; best = t
	return best
## Základní barva, kterou hráč nese: vybraná, nebo jiná, co má v paletě.
func _zakladni() -> String:
	if color in ["r", "b", "y"]: return color
	for c in ["r", "b", "y"]: if ma(c): return c
	return ""
## Dva hráči u sebe si plácnou.
func _placni() -> void:
	for q in L.hraci:
		if q == self or q.dead or q.held or q.crouch or q.global_position.distance_to(global_position) > 1.6: continue
		var v: Vector3 = q.global_position - global_position; v.y = 0; if v.length() > .05: dir = v.normalized(); q.dir = -dir
		for h in [self, q]: h.rig.play("mavnuti", .4); h.rig.squash(.3); h._busy = .35
		var a := _zakladni(); var b: String = q._zakladni(); var smes: String = Game.MIX.get(a + b, "") if a != b else ""
		if smes != "":
			zas[a] = maxi(0, int(zas[a]) - 1); q.zas[b] = maxi(0, int(q.zas[b]) - 1)
			for h in [self, q]: h.zas[smes] = mini(PORCI, int(h.zas.get(smes, 0)) + 1); h.set_color(smes)
			L.burst((global_position + q.global_position) * .5 + Vector3.UP * .9, Hra.c(smes), 26); L.toast_color(smes, Game.Z_CEHO[smes][0], Game.Z_CEHO[smes][1])
		L.burst((global_position + q.global_position) * .5 + Vector3.UP * .9, Color(1, .85, .3), 14, "hvezda"); Zvuk.play("potlesk"); Zvuk.play("spravne", 1.3, -8); Game.rumble(.2, .4, .12); return
func pick(t: Vec) -> void:
	held = t; t.kdo = self; t.picked(); rig.play("zvedni", .3); Zvuk.play("zvednuti")
func drop(thr: bool) -> void:
	var h := held; held = null
	if h: h.dropped(dir, thr)
func throw() -> void: rig.play("hod", .3); Zvuk.play("hod"); drop(true)
# --- štětec
func swing() -> void:
	if crouch or _swing > 0: return
	if held: drop(false)      # věc nejdřív položí
	_swing = .36; _swing_hit = []; boj = L.enemies.any(func(e): return is_instance_valid(e) and not e.dead and _in_arc(e.global_position, 2.4)) and not _mimo; _mimo = boj; rig.play("mavnuti", .36); Zvuk.play("stetec", randf_range(.95, 1.1)); L.stroke(self)
	var e := L.nearest_enemy(global_position, 2.2)
	if e: var d := e.global_position - global_position; d.y = 0; if d.length() > .1 and d.normalized().dot(dir) > -.2: dir = d.normalized()
func _swing_upd(dt: float) -> void:
	if _swing <= 0: return
	_swing -= dt
	if _swing > .26 or _swing < .08: return
	for e in L.enemies.duplicate():
		if is_instance_valid(e) and not e in _swing_hit and _in_arc(e.global_position + Vector3(0, .3, 0), 1.45 + e.radius): _swing_hit.append(e); var zi: Variant = e.get("hp"); e.brushed(self); if not is_instance_valid(e) or e.get("dead") or zi == null or e.hp < zi: _mimo = false
	var best: Vec = null; var bd := 9.0
	for t in L.things:
		if not is_instance_valid(t) or t in _swing_hit or not t.enabled or not t.paintable() or not _in_arc(t.global_position, 1.35 + t.reach + (.35 if um < 0 else 0.0)): continue
		if _single(t): 
			var q: float = t.global_position.distance_to(global_position) + (1.6 if t is Kamarad else 0.0)      # kamarád nepřekáží houbám a náčrtům
			if q < bd: bd = q; best = t
		else: _swing_hit.append(t); t.painted(self)
	if best and not _swing_hit.any(func(q): return is_instance_valid(q) and _single(q)): _swing_hit.append(best); best.painted(self)
## Z těchto věcí zasáhne jeden mách jen tu nejbližší.
func _single(q: Object) -> bool: return q is Zvonek or q is Policko or q is Kalisek or q is Nacrt or q is Bedna or q is Npc and not q.done or q is Kamarad or q is KresbaDvere or q is Brana or q is KVybarveni
func _in_arc(p: Vector3, r: float) -> bool:
	var d := p - global_position
	if absf(d.y) > 1.7: return false
	d.y = 0; return d.length() < r and (d.length() < .75 or d.normalized().dot(dir) > .15)
func _stomp(pv: float) -> void:
	if pv > -1.0 or inv > 1.2: return
	for q in L.hraci:        # kozičky: od záda dřepícího kamaráda se skáče výš
		if q != self and q.crouch and not q.dead and Vector2(q.global_position.x - global_position.x, q.global_position.z - global_position.z).length() < .7 and global_position.y - q.global_position.y > .3 and global_position.y - q.global_position.y < .85:
			bounce(11.0); q.rig.squash(-.45); Zvuk.play("skok_houba", 1.2); return
	for e in L.enemies:
		if not is_instance_valid(e) or not e.stompable: continue
		var d: Vector3 = global_position - e.global_position
		if d.y > e.height * .45 and d.y < e.height + .35 and Vector2(d.x, d.z).length() < e.radius + .32: bounce(9.0 if vst.drzi("skok") else 6.5); inv = maxf(inv, .25); e.stomped(self); return
# --- zranění a návrat
## Trest za chybu podle stupně dítěte. Vrátí true, když došla srdíčka.
func ztrata(od := 1) -> bool:
	if um < od: return false
	hearts -= 1; hits += 1; L.hud.refresh(); if hearts <= 0: konec(); return true
	return false
func hurt(from: Vector3, dmg := 1) -> void:
	if inv > 0 or dead or L.finished or frozen or nosic: return
	skl = 0.0; dlouhy = false
	hits += 1; hearts -= dmg if um >= 0 else 0; inv = po(2.4, 1.8, 1.4); rig.play("au", .45); Zvuk.play("au"); Game.rumble(.4, .6, .2); L.cam.shake = .5; L.hud.refresh()
	var d := global_position - from; d.y = 0; if d.length() < .2: d = Vector3(cos(por * 2.0 + .8), 0, sin(por * 2.0 + .8))      # zásah přesně shora: odskočí zpod ruky
	velocity = d.normalized() * 5.0 + Vector3.UP * 5.0; _busy = .22; _vy = 0; _grab = null
	if held: drop(false)
	if hearts <= 0: konec()
func fell() -> void:
	falls += 1; if Game.args.has("bot"): print("res://pad %.0f s  %s" % [L.time, str(global_position.snapped(Vector3.ONE * .1))])
	Zvuk.play("pad")
	if um > 0 and inv <= 0.0: hearts -= 1; L.hud.refresh()     # hned po zásahu nebo po návratu pád srdíčko nestojí
	if hearts <= 0: konec()
	elif L.parak(self) and not L.vidno(safe) and L.postup(safe) < L.postup(L.parak(self).global_position): za(L.parak(self), false)
	else: bubble(_pomoc(), false)
## Kolikrát po sobě hráč spadl na stejném místě. Menším dětem bublina po několika pokusech pomůže na druhou stranu.
var _padu := 0
var _pad_u := Vector3.INF
func _pomoc() -> Vector3:
	if safe.distance_to(_pad_u) > 4.0: _padu = 0; _pad_u = safe
	_padu += 1; var mez: int = 99 if um > 1 or Game.test and not Game.args.has("pady") else 2 if um < 0 else 3 if um == 0 else 5
	if _padu < mez: return safe
	var q := L.za_dirou(safe, global_position); _padu = 0; if q == Vector3.INF: return safe
	var kr := L.vod.krok(); var v: Node3D = kr.get("v")
	if v and not v is Cil and L.postup(v.global_position) < L.postup(q): L.vod.ukaz(true); return safe      # nesplněný úkol se nepřeskočí, Jiskra ho ukáže
	safe = q; return q
## Došla srdíčka: ve více hráčích odnese bublina hráče k ostatním, zpátky ke kašně jdou až všichni.
func konec() -> void:
	_padu = 0
	var q := L.parak(self)
	if q: za(q, true)
	else: L.ke_kasne()
func za(q: Hrac, plne: bool) -> void:
	if dead: return
	_do_bubliny(q.safe); _za = q; _za_t = 0.0; _za_a = global_position; _za_plne = plne
func _let(dt: float) -> void:
	if not is_instance_valid(_za) or _za.dead or _za == self:
		var n := L.parak(self)
		if n: _za = n; _za_a = global_position; _za_t = minf(_za_t, .4)
		else: return            # ostatní se právě vracejí, bublina na ně počká
	_za_t += dt; var doba := 3.0 if _za_plne else 1.1; var k := smoothstep(0, 1, minf(1.0, _za_t / (doba * .8))); global_position = _za_a.lerp(_za.global_position + Vector3(-.5 + por * .35, 1.5 + sin(_za_t * 3.0) * .1, .35), k) + Vector3.UP * sin(k * PI) * 1.2
	if _za_t > doba and (_za.is_on_floor() or _za_t > doba + 4.0): var s := _za.global_position; var s2 := _za.safe; _za = null; _z_bubliny(_za_plne); global_position = s + Vector3.UP * .35; safe = s if L.safe_at(s) else s2; reset_physics_interpolation()
func _do_bubliny(kam := safe) -> void:
	if nosic: nosic = null; process_physics_priority = 0
	dead = true; skl = 0.0; dlouhy = false; odraz = 0; _kam = null; _grab = null; velocity = Vector3.ZERO; if held: var h := held; held = null; h.enabled = true; h.global_position = kam; if h is Kamarad: h._postav()
	_bub.visible = true; rig.pose = "bublina"; rig.visible = true; _col.disabled = true; Zvuk.play("navrat")
func _z_bubliny(plne: bool) -> void:
	_bub.visible = false; dead = false; _col.disabled = false; inv = 1.5; velocity = Vector3.ZERO; _vy = 0; Zvuk.play("prasknuti"); if plne: hearts = max_hearts
	reset_physics_interpolation(); L.hud.refresh()
func _krouzek() -> void:
	var q := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = .34; t.outer_radius = .42; t.rings = 32; t.ring_segments = 6; q.mesh = t; q.scale.y = .25; q.position.y = .04; q.material_override = Fx.glow_mat(Game.HRAC_C[por], .8, false); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); _kr = q
var _kr: MeshInstance3D
func bubble(to: Vector3, full: bool) -> void:
	if dead: return
	_do_bubliny()
	var a := global_position; a.y = maxf(a.y, L.min_y - .5); var t := create_tween(); var dist := a.distance_to(to); var dur := clampf(dist * .09, .7, 2.2)
	t.tween_method(func(k: float): global_position = a.lerp(to + Vector3(0, .4, 0), smoothstep(0, 1, k)) + Vector3.UP * sin(k * PI) * (1.5 + dist * .06); if L.hraci.size() == 1: L.cam.target = global_position, 0.0, 1.0, dur)
	t.tween_callback(func():
		_z_bubliny(full); if full and por == 0: L.respawned())
func heal() -> bool:
	if hearts >= max_hearts: return false
	hearts += 1; L.hud.refresh(); return true
func _safety(dt: float) -> void:
	_safe_t -= dt
	if is_on_floor() and _safe_t <= 0 and not ice:
		_safe_t = .25
		if L.safe_at(global_position): safe = global_position
	if global_position.y < L.kill_y(global_position): fell()
	if is_on_floor():
		_step += Vector2(velocity.x, velocity.z).length() * dt
		if _step > 1.15: _step = 0; Zvuk.play("krok_" + L.surface(global_position), randf_range(.9, 1.1), -15 if not crouch else -22)
func _anim(i: float, _dt: float) -> void:
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(dir.x, dir.z), .28)
	rig.speed = clampf(Vector2(velocity.x, velocity.z).length() / SPEED, 0, 1) * (1.6 if crouch else 1.0)
	if ice and i < .1: rig.speed = 0
	if rig.get_meta("nitky", false): rig.pose = "nitky"; rig.speed = 0; return
	if rig.has_meta("poza"): rig.pose = rig.get_meta("poza"); return
	rig.visible = inv <= 0 or fmod(inv, .2) > .08 or inv > 5
	if _push_t > .05 and _crate_ahead(dir): return
	if L.finished: rig.pose = "jasa"
	elif not is_on_floor() and _air > .06: rig.pose = "nese" if held else ("skluz" if dlouhy else "skok" if velocity.y > 0 else "pad")
	elif skl > 0.0: rig.pose = "skluz"
	elif crouch: rig.pose = "drep"
	elif held: rig.pose = "nese"
	else: rig.pose = "beh"
	if frozen and not L.finished: rig.speed = 0
