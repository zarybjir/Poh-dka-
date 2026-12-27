extends Node
## Zvuky, hudba, okolí a namluvené věty.
var idx := {}
var texty := {}
var _pl: Array[AudioStreamPlayer] = []
var _pi := 0
var _mus: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _vo: AudioStreamPlayer
var _mk := ""
var _loops := {}
var _last := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Hudba", "Zvuky", "Hlas"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	idx = _json("res://audio/index.json"); texty = _json("res://audio/hlasy.json")
	for i in 20: _pl.append(_mk_player("Zvuky"))
	_mus = _mk_player("Hudba"); _amb = _mk_player("Zvuky"); _vo = _mk_player("Hlas")
	Game.settings_changed.connect(volumes); volumes()
func _mk_player(b: String) -> AudioStreamPlayer: var p := AudioStreamPlayer.new(); p.bus = b; add_child(p); return p
func _json(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p)); return d if d is Dictionary else {}
func volumes() -> void:
	for b in [["Hudba", Game.set_.hudba * .7], ["Zvuky", Game.set_.zvuky], ["Hlas", Game.set_.hlas]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(.0001, b[1]))); AudioServer.set_bus_mute(i, b[1] < .01)
func _stream(kind: String, k: String) -> AudioStream:
	for e in [".ogg", ".wav"]:
		var p := "res://audio/%s/%s%s" % [kind, k, e]
		if ResourceLoader.exists(p): return load(p)
	return null
func _loop(s: AudioStream) -> AudioStream:
	if s is AudioStreamOggVorbis: s.loop = true
	elif s is AudioStreamWAV: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	return s
## pos: zeslabí zvuk podle vzdálenosti od hráče.
func play(k: String, pitch := 1.0, db := 0.0, pos: Variant = null) -> void:
	if Game.test: return
	var now := Time.get_ticks_msec()
	if now - _last.get(k, -999) < 35: return
	_last[k] = now
	var e: Dictionary = idx.get("efekty", {}).get(k, {}); var v: Array = e.get("varianty", [k]); var s := _stream("efekty", str(v[randi() % v.size()]).get_basename().get_file())
	if s == null: return
	if pos != null and Hra.L and is_instance_valid(Hra.L) and Hra.L.player:
		var d: float = Hra.L.hrac(pos).global_position.distance_to(pos); db -= maxf(0, d - 5.0) * 1.8
		if db < -36: return
	var p := _pl[_pi]; _pi = (_pi + 1) % _pl.size(); p.stream = s; p.pitch_scale = pitch; p.volume_db = db + float(e.get("db", 0)); p.play()
## Smyčka řízená hlasitostí 0..1.
func loop(k: String, vol: float) -> void:
	if Game.test: return
	if not _loops.has(k):
		if vol <= 0.0: return
		var s := _stream("efekty", k)
		if s == null: return
		var p := _mk_player("Zvuky"); p.stream = _loop(s); _loops[k] = [p, 0.0, 0.0]; p.volume_db = -60; p.play()
	_loops[k][2] = maxf(_loops[k][2], vol)
func _process(dt: float) -> void:
	for k in _loops:
		var l: Array = _loops[k]; l[1] = move_toward(l[1], l[2], dt * 4.0); l[2] = 0.0; l[0].volume_db = linear_to_db(maxf(.0008, l[1])) + float(idx.get("efekty", {}).get(k, {}).get("db", 0))
	if _vo and _mus: _mus.volume_db = move_toward(_mus.volume_db, -7.0 if _vo.playing else 0.0, dt * 14.0)
func music(k: String) -> void:
	if k == _mk or Game.test: return
	_mk = k; var s := _stream("hudba", k)
	var t := create_tween(); t.tween_property(_mus, "volume_linear", 0.0, .5 if _mus.playing else .01)
	t.tween_callback(func():
		_mus.stop()
		if s: _mus.stream = _loop(s) if k != "vitezstvi" else s; _mus.volume_db = 0; _mus.play())
func ambient(k: String) -> void:
	if Game.test: return
	var s := _stream("efekty", "okoli_" + k); _amb.stop()
	if s: _amb.stream = _loop(s); _amb.volume_db = -6; _amb.play()
## Namluvená věta. Vrací délku v sekundách.
func say(id: String) -> float:
	var t: Dictionary = texty.get(id, {}); var tx: String = t.get("text", id); var est := 1.2 + tx.length() * .062
	if Game.test: return .05
	var s := _stream("hlasy", id)
	if s and Game.set_.hlas > .01: _vo.stream = s; _vo.play(); return s.get_length() + .3
	return est
func hush() -> void: _vo.stop()
## Jak moc má mluvčí právě otevřenou pusu (0 až 1), podle hlasitosti hlasu, který opravdu zní. -1 = nehraje žádná nahrávka.
var _ust := 0.0
var _ust_max := .1
var _ust_f := -1
func usta() -> float:
	if not mluvi(): _ust = 0.0; return -1.0
	var f := Engine.get_process_frames(); if f == _ust_f: return _ust
	_ust_f = f; var i := AudioServer.get_bus_index("Hlas"); var v := db_to_linear(maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0)))
	_ust_max = maxf(v, _ust_max * .997); var c := clampf((v / maxf(_ust_max, .002) - .08) / .6, 0.0, 1.0); _ust = lerpf(_ust, c, .65 if c > _ust else .4); return _ust
func mluvi() -> bool: return _vo != null and _vo.playing
func text(id: String) -> String: return texty.get(id, {}).get("text", id)
func who(id: String) -> String: return texty.get(id, {}).get("kdo", "vypravec")
