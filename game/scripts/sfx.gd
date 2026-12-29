extends Node
## Zvuky, hudba a rádiová hlášení podle audio/index.json.

var idx := {}
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []
var _pi := 0
var _p3 := 0
var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var cur_music := ""
var voice: AudioStreamPlayer
var voice_q: Array[Dictionary] = []
var _say_cd := {}
var subtitle := ""
var speaker := ""
var sub_t := 0.0
var loops := {}
var _gun_on := {}
var _guns3d := {}
var _last3 := {}
var time := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Hudba", "Efekty", "Hlas", "Motor"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b)
		AudioServer.set_bus_send(i, "Master" if b != "Motor" else "Efekty")
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)
	if FileAccess.file_exists("res://audio/index.json"):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://audio/index.json"))
		if j is Dictionary: idx = j.get("sounds", j)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Efekty"
		add_child(p)
		pool.append(p)
	for i in 20:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Efekty"
		p.unit_size = 55.0
		p.max_distance = 6000.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.attenuation_filter_cutoff_hz = 9000.0
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p)
		pool3.append(p)
	voice = AudioStreamPlayer.new()
	voice.bus = "Hlas"
	add_child(voice)
	voice.finished.connect(_voice_done)
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	for m: AudioStreamPlayer in [music_a, music_b]:
		m.bus = "Hudba"
		add_child(m)
	Game.apply_options()
	_queue_all()

## Zvuky se načítají na pozadí hned po spuštění. Za letu se už nic nečte z disku, první výstřel ani výbuch hru nezastaví.
var _todo: PackedStringArray = []
var _wait: PackedStringArray = []

func _queue_all() -> void:
	var late: PackedStringArray = []
	for k: String in idx:
		for f: Variant in files(k):
			var p := _path(f)
			if p in _todo or p in late or not ResourceLoader.exists(p): continue
			if p.contains("/music/"): late.append(p)
			else: _todo.append(p)
	_todo.append_array(late)

func _load_step(n: int) -> void:
	var i := _wait.size() - 1
	while i >= 0:
		if ResourceLoader.load_threaded_get_status(_wait[i]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			streams[_wait[i]] = ResourceLoader.load_threaded_get(_wait[i])
			_wait.remove_at(i)
		i -= 1
	while _wait.size() < n and not _todo.is_empty():
		var p := _todo[0]
		_todo.remove_at(0)
		if not streams.has(p) and ResourceLoader.load_threaded_request(p) == OK: _wait.append(p)

## Volá se při načítání mise: počká na zbylé zvuky a připraví smyčky, které zazní až za letu
func finish_loading(jet: bool, sample: String, seat := 0, ring := false, vector := false) -> void:
	_suf = "" if seat == 0 else "#2"
	while not (_todo.is_empty() and _wait.is_empty()):
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 30 and not (_todo.is_empty() and _wait.is_empty()):
			_load_step(8)
			OS.delay_msec(1)
		await get_tree().process_frame
	var l: Array[String] = ["wind_cabin", "wind_whistle", "stall_buffet", "stall_warning", "fire_loop", "damage_rattle", "gun_loop_mg", "gun_loop_cannon"]
	l.append_array(["lock_beep", "lock_tone"])
	l.append_array(["engine_ring", "ring_boost", "weld_loop"] if ring else ["engine_vazka", "ring_boost"] if vector else ["engine_jet", "ring_boost", "lift_fan"] if sample == "p8" else ["engine_jet"] if jet else (["engine_small"] if sample == "p1" else ["engine_radial_low", "engine_radial_mid", "engine_radial_high"]))
	for k in l:
		if loops.has(k + _suf): continue
		var p := loop(k, "Motor" if k.begins_with("engine") or k == "ring_boost" else "Efekty")
		p.stop()
		await get_tree().process_frame

static func _path(f: Variant) -> String:
	var p := String(f.file if f is Dictionary else f)
	return p if p.begins_with("res://") else "res://audio/" + p

func files(k: String) -> Array:
	if not idx.has(k): return []
	var e: Variant = idx[k]
	var f: Variant = e.get("files", e.get("file", [])) if e is Dictionary else e
	return f if f is Array else [f]

func stream(k: String, i := -1) -> AudioStream:
	var fs := files(k)
	if fs.is_empty(): return null
	var f: Variant = fs[randi() % fs.size() if i < 0 else i % fs.size()]
	var p := _path(f)
	if not streams.has(p): streams[p] = load(p) if ResourceLoader.exists(p) else null
	return streams[p]

func vol(k: String) -> float:
	var e: Variant = idx.get(k, {})
	return float(e.get("volume_db", 0.0)) if e is Dictionary else 0.0

func play(k: String, db := 0.0, pitch := 1.0, i := -1) -> void:
	var s := stream(k, i)
	if s == null: return
	var p := pool[_pi]
	_pi = (_pi + 1) % pool.size()
	p.stream = s
	p.volume_db = vol(k) + db
	p.pitch_scale = pitch
	p.play()

func play3d(k: String, at: Vector3, db := 0.0) -> void:
	var s := stream(k)
	if s == null: return
	if time - float(_last3.get(k, -9.0)) < 0.045: return
	_last3[k] = time
	var p := pool3[_p3]
	_p3 = (_p3 + 1) % pool3.size()
	p.stream = s
	p.volume_db = vol(k) + db + (6.0 if k.begins_with("explosion") else 0.0)
	p.unit_size = 160.0 if k.begins_with("explosion") else 55.0
	p.pitch_scale = randf_range(0.92, 1.08)
	p.global_position = at
	p.play()

## Smyčky druhého hráče mají vlastní přehrávače, klíč nese příponu
var _suf := ""
func loop(k: String, bus := "Efekty") -> AudioStreamPlayer:
	if loops.has(k + _suf): return loops[k + _suf]
	var p := AudioStreamPlayer.new()
	p.bus = bus
	var s := stream(k)
	if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	p.stream = s
	p.volume_db = -80.0
	add_child(p)
	loops[k + _suf] = p
	if s: p.play()
	return p

func _loop_vol(k: String, lin: float, pitch := 1.0, bus := "Efekty") -> void:
	var p := loop(k, bus)
	if p.stream == null: return
	if not p.playing and lin > 0.001: p.play()
	p.volume_db = lerpf(p.volume_db, vol(k) + linear_to_db(maxf(lin, 0.0001)), 0.25)
	p.pitch_scale = clampf(pitch, 0.3, 3.0)

func engine(a: Aircraft, _dt: float, sim: Seat) -> void:
	_suf = "" if sim.idx == 0 else "#2"
	var on := 0.0 if a.gone or a.dead or not a.running else 1.0
	var sp: float = a.speed / float(a.stats.vmax)
	var load_ := a.throttle * 0.75 + sp * 0.25 + (0.28 if a.boosting else 0.0)
	var cab := 0.75 if sim.cam_mode == 1 else 1.0
	if a.stats.get("ring", false):
		var bk := 1.0 if a.boosting else 0.0
		_loop_vol("engine_ring", on * (0.30 + 0.55 * a.throttle) * cab, 0.62 + 0.42 * a.throttle + 0.22 * minf(sp, 1.4), "Motor")
		_loop_vol("ring_boost", on * (0.16 * a.throttle + 0.85 * bk) * cab, 0.80 + 0.25 * sp, "Motor")
	elif a.stats.get("vector", false):
		var v := a.vaz
		var work := clampf(v.s.length() * 0.35 + v.brk * 0.5 + v.hover * 0.3, 0.0, 1.0) if v else 0.0
		_loop_vol("engine_vazka", on * (0.34 + 0.45 * a.throttle + 0.35 * work) * cab, 0.70 + 0.34 * a.throttle + 0.16 * minf(sp, 1.3) + 0.22 * work, "Motor")
		_loop_vol("ring_boost", on * (0.08 * a.throttle + 0.62 * (1.0 if a.boosting else 0.0) + 0.35 * (v.brk if v else 0.0)) * cab, 1.12 + 0.25 * sp, "Motor")
	elif a.sto:
		var o := a.sto.spin
		_loop_vol("engine_jet", on * (0.40 + 0.6 * load_ + 0.25 * o) * cab, 0.62 + 0.40 * load_ + 0.10 * o, "Motor")
		_loop_vol("ring_boost", on * (0.10 * a.throttle + 0.75 * (1.0 if a.boosting else 0.0) + 0.22 * o) * cab, 0.86 + 0.2 * sp, "Motor")
		_loop_vol("lift_fan", on * 0.8 * smoothstep(0.05, 0.9, o) * cab, 0.45 + 0.55 * o, "Motor")
	elif a.stats.get("jet", false):
		_loop_vol("engine_jet", on * (0.35 + 0.6 * load_) * cab, 0.75 + 0.45 * load_, "Motor")
	elif a.stats.id == "p1":
		_loop_vol("engine_small", on * (0.4 + 0.5 * load_) * cab, 0.7 + 0.5 * load_, "Motor")
	else:
		var x := clampf(load_, 0.0, 1.25) / 1.1
		_loop_vol("engine_radial_low", on * clampf(1.0 - x * 2.2, 0.0, 1.0) * 0.8 * cab, 0.85 + x * 0.6, "Motor")
		_loop_vol("engine_radial_mid", on * clampf(1.0 - absf(x - 0.5) * 2.2, 0.0, 1.0) * 0.85 * cab, 0.8 + x * 0.4, "Motor")
		_loop_vol("engine_radial_high", on * clampf(x * 2.0 - 0.9, 0.0, 1.0) * 0.9 * cab, 0.65 + x * 0.4, "Motor")
	_loop_vol("wind_cabin", clampf(sp * 0.5 + sim.rush * 0.45, 0.0, 1.1), 0.7 + sp * 0.5 + sim.rush * 0.18)
	_loop_vol("wind_whistle", clampf((sp - 0.85) * 1.6 + sim.rush * 0.22, 0.0, 0.8), 0.6 + sp * 0.4)
	_loop_vol("stall_buffet", on * (0.7 if a.stalled else 0.0))
	_loop_vol("stall_warning", on * (0.35 if a.stalled else 0.0))
	_loop_vol("fire_loop", 0.6 if a.on_fire and not a.gone else 0.0)
	_loop_vol("damage_rattle", on * clampf(0.6 - a.hp / a.max_hp, 0.0, 0.6))
	# déšť; v mraku šustí o drak drobné kapky
	var wet := 0.5 if sim.world.weather.rain > 0.0 and sim.world.winter < 0.5 else 0.0
	wet = maxf(wet, on * a.mist * (0.10 + 0.22 * sp))
	if wet > 0.02 or loops.has("rain_loop"): _loop_vol("rain_loop", wet, 1.0 + 0.25 * a.mist)
	if sim.idx == 0: _enemy_loops(sim.sim)
	var bo := a.boosting and on > 0.0
	if bo != _boost_was.get(_suf, false):
		_boost_was[_suf] = bo
		play("boost_on" if bo else "boost_off", -5.0)
	var th := sim.combat.threat_to(a)
	if th < 2500.0 and on > 0.0:
		_beep_t[_suf] = _beep_t.get(_suf, 0.0) - _dt
		if _beep_t[_suf] <= 0.0:
			_beep_t[_suf] = clampf(th / 2600.0, 0.12, 0.8)
			play("warning_missile", -4.0)
	if a.updraft > 1.5 and on > 0.0:
		_vario_t[_suf] = _vario_t.get(_suf, 0.0) - _dt
		if _vario_t[_suf] <= 0.0:
			_vario_t[_suf] = clampf(0.9 - a.updraft * 0.09, 0.15, 0.9)
			play("thermal_vario", -12.0, 0.8 + a.updraft * 0.08)
	# nejbližší protivník a průlety
	for e in _guns3d.keys():
		if not is_instance_valid(e) or time - _guns3d[e][1] > 0.18:
			if is_instance_valid(_guns3d[e][0]): (_guns3d[e][0] as Node).queue_free()
			_guns3d.erase(e)
	for e in sim.enemies:
		if e is Aircraft and not e.dead:
			var d := e.global_position.distance_to(a.global_position)
			var was: float = e.get_meta("pd" + str(sim.idx), 1e9)
			e.set_meta("pd" + str(sim.idx), d)
			if was < 110.0 and d > was and not e.get_meta("fly", false):
				e.set_meta("fly", true)
				play3d("flyby", e.global_position, 2.0)
			elif d > 400.0: e.set_meta("fly", false)
var _boost_was := {}
var _eng3 := {}
## Motory protivníků: nejvýš pět nejbližších
func _enemy_loops(sim: Sim) -> void:
	var l: Array = []
	var p := sim.player
	var near := func(e: Node3D) -> float:
		var d := 1e12
		for s in sim.seats: d = minf(d, e.global_position.distance_squared_to(s.player.global_position))
		return d
	for arr: Array in [sim.enemies, sim.allies, sim.rivals, sim.provoz.stroje if sim.provoz else []]:
		for e: Node3D in arr:
			if sim.is_seat(e) or e.gone or not (e is Aircraft or e is Capital or e is Provoz.Stroj) or e in l: continue
			if near.call(e) < 2.2e6: l.append(e)
	l.sort_custom(func(x: Node3D, y: Node3D) -> bool: return near.call(x) < near.call(y))
	l.resize(mini(l.size(), 5))
	for e in _eng3.keys():
		if not is_instance_valid(e) or not e in l:
			if is_instance_valid(_eng3[e]): (_eng3[e] as Node).queue_free()
			_eng3.erase(e)
	for e: Node3D in l:
		if not _eng3.has(e):
			var k := "enemy_prop_loop"
			if e is Capital and (e as Capital).kind == "airship": k = "airship_drone"
			elif e is Aircraft and str((e as Aircraft).stats.get("id", "")) == "drone": k = "drone_loop"
			var s := stream(k)
			if s == null: return
			if s is AudioStreamWAV:
				var w := s as AudioStreamWAV
				w.loop_mode = AudioStreamWAV.LOOP_FORWARD
				w.loop_end = int(w.get_length() * w.mix_rate)
			var q := AudioStreamPlayer3D.new()
			q.stream = s
			q.bus = "Motor"
			q.unit_size = 260.0 if k == "airship_drone" else (90.0 if e is Capital else 42.0)
			q.max_distance = 1700.0
			q.volume_db = vol(k)
			e.add_child(q)
			q.play(randf() * s.get_length())
			_eng3[e] = q
		# Dopplerův posun počítaný ze vzájemné rychlosti
		var d: Vector3 = e.global_position - p.global_position
		var vr: float = (e.vel - p.vel).dot(d.normalized())
		(_eng3[e] as AudioStreamPlayer3D).pitch_scale = clampf(340.0 / (340.0 + vr), 0.6, 1.7) * (0.8 if e is Capital else 1.0)
var _beep_t := {}
var _vario_t := {}

func gun3d(a: Node3D) -> void:
	if _guns3d.has(a):
		_guns3d[a][1] = time
		return
	if _guns3d.size() > 5: return
	var s := stream("gun_loop_mg")
	if s == null: return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = "Efekty"
	p.unit_size = 50.0
	p.max_distance = 2500.0
	p.volume_db = vol("gun_loop_mg") - 2.0
	p.pitch_scale = randf_range(0.85, 0.95)
	a.add_child(p)
	p.play()
	_guns3d[a] = [p, time]

## Laser: každý výstřel zní samostatně, řada se překrývá
var _lasers := {}
func laser(seat := 0) -> void:
	if not _lasers.has(seat):
		var rs := AudioStreamRandomizer.new()
		rs.random_pitch = 1.04
		for i in files("laser_shot").size(): rs.add_stream(-1, stream("laser_shot", i))
		var q := AudioStreamPlayer.new()
		q.stream = rs
		q.bus = "Efekty"
		q.max_polyphony = 7
		q.volume_db = vol("laser_shot")
		add_child(q)
		_lasers[seat] = q
	(_lasers[seat] as AudioStreamPlayer).play()

## Sváření robota, slyšitelné jen z letounu
func weld(on: bool, s: Seat) -> void:
	if s == null: return
	_suf = "" if s.idx == 0 else "#2"
	if on or loops.has("weld_loop" + _suf): _loop_vol("weld_loop", (0.5 if s.cam_mode == 1 else 0.8) if on else 0.0)

func player_gun(on: bool, cannon: bool, seat := 0, laser_ := false) -> void:
	_suf = "" if seat == 0 else "#2"
	if laser_:
		if on != _gun_on.get(_suf, false):
			_gun_on[_suf] = on
			if not on: play("laser_tail")
		return
	var k := "gun_loop_cannon" if cannon else "gun_loop_mg"
	var p := loop(k)
	if on != _gun_on.get(_suf, false):
		_gun_on[_suf] = on
		if on:
			p.volume_db = vol(k) - 2.0
			p.play()
		else:
			p.volume_db = -80.0
			play("gun_tail_cannon" if cannon else "gun_tail_mg", -3.0)

func lock_stop() -> void:
	for k in ["lock_beep", "lock_tone", "lock_beep#2", "lock_tone#2"]: if loops.has(k): (loops[k] as AudioStreamPlayer).stop()

func lock_tone(st: int, seat := 0) -> void:
	_suf = "" if seat == 0 else "#2"
	_loop_vol("lock_beep", 0.30 if st == 1 else 0.0)
	_loop_vol("lock_tone", 0.30 if st == 2 else 0.0)

## Člun a naviják: motor, voda kolem boků, brzda a navíjení
func clun(c: Clun, r: Rybar, _dt: float) -> void:
	_suf = ""
	var v := clampf(c.vel.length() / 10.0, 0.0, 1.2)
	var jede := 1.0 if r.stav == "jizda" else 0.0
	_loop_vol("motor_clun", jede * (0.0 if c.kotva else 0.32 + 0.6 * c.otacky), 0.62 + 0.75 * c.otacky)
	var bo := c.w.region.vlny.bourka # rozbouřená voda je hlubší a hlasitější
	_loop_vol("voda_clun", 0.42 + 0.5 * v + 0.45 * bo, 0.9 + 0.35 * v - 0.18 * bo)
	var nav := 0.0
	var ven := 0.0
	if r.stav in ["voda", "zaber", "boj"]:
		nav = float(r._in.get("rt", 0.0))
		if r.boj: ven = r.boj.protaceni
	_loop_vol("navijeni", nav * 0.55, 0.75 + 0.45 * nav)
	_loop_vol("brzda", clampf(ven * 0.8, 0.0, 1.0), clampf(0.7 + ven * 0.22, 0.7, 1.9))

## Krok po břehu podle povrchu
func krok(povrch: String, beh: bool, tise: bool) -> void:
	play("krok_" + povrch, 0.0 if beh else (-13.0 if tise else -6.0), randf_range(0.92, 1.08) * (1.05 if beh else 1.0))

## Pobyt na břehu: jen šplouchání, když je voda blízko
func breh(c: Chodec, _dt: float) -> void:
	_suf = ""
	if c.jesk: return
	var sh := c.reg.mask(c.p.x, c.p.z).b
	var bo := c.reg.vlny.bourka
	_loop_vol("voda_clun", (0.30 + 0.45 * bo) * smoothstep(0.18, 0.5, sh), 0.85 - 0.15 * bo)

## Jeskyně: vítr v chodbách a voda; zvuky krajiny ztichnou
var _jesk := false
func jeskyne(k: float) -> void:
	if k <= 0.0 and not _jesk: return
	_suf = ""
	if k > 0.0:
		_jesk = true
		_loop_vol("jeskyne", 0.8 * k)
		for a in ["alpine_valley", "winter_wind", "fjord", "voda_clun", "ohen"]:
			if loops.has(a) and (a != "ohen"): (loops[a] as AudioStreamPlayer).volume_db = -80.0
	else:
		_jesk = false
		if loops.has("jeskyne"): (loops.jeskyne as AudioStreamPlayer).volume_db = -80.0
		for a in ["alpine_valley", "winter_wind", "fjord"]:
			if loops.has(a) and (loops[a] as AudioStreamPlayer).playing: (loops[a] as AudioStreamPlayer).volume_db = vol(a) - 6.0 if a == _okoli else -80.0

## Praskání ohně podle vzdálenosti
func ohen(k: float) -> void:
	if k <= 0.0 and not loops.has("ohen"): return
	_suf = ""
	_loop_vol("ohen", k * k * 0.9, 1.0)

func clun_ticho() -> void:
	for k in ["motor_clun", "voda_clun", "navijeni", "brzda", "ohen"]: if loops.has(k): (loops[k] as AudioStreamPlayer).volume_db = -80.0

var _okoli := ""
func ambience(k: String) -> void:
	_suf = ""
	_okoli = k
	for a in ["alpine_valley", "winter_wind", "fjord", "mesto", "hangar_room"]:
		if a != k and loops.has(a): (loops[a] as AudioStreamPlayer).volume_db = -80.0
	if k != "":
		var p := loop(k)
		p.volume_db = vol(k) - 6.0
		if p.stream and not p.playing: p.play()

func stop_flight() -> void:
	for k: String in loops:
		var p: AudioStreamPlayer = loops[k]
		p.volume_db = -80.0
		p.stop()
	_gun_on.clear()
	for e in _guns3d.values(): if is_instance_valid(e[0]): (e[0] as Node).queue_free()
	_guns3d.clear()
	for e in _eng3.values(): if is_instance_valid(e): (e as Node).queue_free()
	_eng3.clear()
	_boost_was.clear()
	voice_q.clear()
	voice.stop()
	subtitle = ""

var _mt := {} # přehrávač -> běžící změna hlasitosti
func music(k: String, fade := 1.6) -> void:
	if k == cur_music: return
	cur_music = k
	var old := music_a if music_a.playing else music_b
	var nw := music_b if old == music_a else music_a
	for q in [old, nw]: if _mt.has(q) and (_mt[q] as Tween).is_valid(): (_mt[q] as Tween).kill()
	if old.playing:
		var t := create_tween()
		_mt[old] = t
		t.tween_property(old, "volume_db", -60.0, fade)
		t.tween_callback(old.stop)
	var s := stream(k)
	if s == null: return
	if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = not k in ["victory", "defeat"]
	nw.stream = s
	nw.volume_db = -40.0
	nw.play()
	var up := create_tween()
	_mt[nw] = up
	up.tween_property(nw, "volume_db", vol(k), fade * 0.6)

## Rádio: klíč skupiny hlášek, volitelně konkrétní index
func say(k: String, force := false, i := -1) -> void:
	var key := "vo_" + k
	if not idx.has(key): return
	if not force:
		if time - float(_say_cd.get(key, -99.0)) < 14.0: return
		if voice.playing or voice_q.size() > 0: return
	_say_cd[key] = time
	voice_q.append({k = key, i = i})
	if not voice.playing: _voice_done()

func _voice_done() -> void:
	if voice_q.is_empty():
		sub_t = 0.4
		return
	var q: Dictionary = voice_q.pop_front()
	var fs := files(q.k)
	var i: int = q.i if q.i >= 0 else randi() % fs.size()
	var e: Variant = fs[i % fs.size()]
	var d: Dictionary = idx[q.k] if idx[q.k] is Dictionary else {}
	subtitle = str(e.get("text", "")) if e is Dictionary else str(d.get("text", ""))
	speaker = str(e.get("speaker", d.get("speaker", ""))) if e is Dictionary else str(d.get("speaker", ""))
	voice.stream = stream(q.k, i)
	voice.volume_db = vol(q.k)
	sub_t = 99.0
	voice.play()
	if voice.stream == null: sub_t = 3.5

func _process(dt: float) -> void:
	time += dt
	if not (_todo.is_empty() and _wait.is_empty()): _load_step(2)
	if sub_t > 0.0:
		sub_t -= dt
		if sub_t <= 0.0: subtitle = ""
	# hudba ustoupí hlasu
	var b := AudioServer.get_bus_index("Hudba")
	if b >= 0:
		var tgt := linear_to_db(maxf(Game.opt.vol_music, 0.0001)) - (5.0 if voice.playing else 0.0)
		AudioServer.set_bus_volume_db(b, lerpf(AudioServer.get_bus_volume_db(b), tgt, 0.1))
