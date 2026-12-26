class_name Pace
extends RefCounted
## Plynulost letu. Místo postupného snižování rozlišení (každá změna je znát jako zásek) změří zátěž grafiky
## a jednou nastaví hodnotu, která vyjde. Přednost má kvalita obrazu: když 60 snímků nestačí, drží se pravidelných 40.
## Nastavení si pamatuje pro každou oblast. Vede i krátký záznam o výkonu v souboru vykon.txt.

const LOG := "user://vykon.txt"
const WIN := 2.0 # délka jednoho měření v sekundách

var s := 0.67
var steps := 40
var fps := 60
var region := ""
var version := 0
var world: World
var _wait := 0.0
var _t := 0.0
var _n := 0
var _gpu := 0.0
var _bad := 0
var _good := 0
var _flights := {}
# záznam
var _avg := 0.0
var _all := PackedFloat32Array()
var _long: Array[String] = []
var _time := 0.0
var _gsum := 0.0
var _csum := 0.0
var _changes: Array[String] = []
var _pipe := 0
var text := ""

static func top() -> float: return [0.50, 0.59, 0.67, 0.77][Game.quality()]
static func full() -> int: return [20, 28, 40, 56][Game.quality()]
static func want() -> int: return Game.opt.fps if Game.opt.fps > 0 else 60
const REV := 3 # po zrychlení hry se zvýší, aby se zapamatované nižší rozlišení nezdědilo a změřilo se znovu
static func sig() -> String: return "%d_%d_%d_%d" % [Game.quality(), Game.opt.fps, Game.detail(), REV]

static func _views() -> Array: return Game.views if not Game.views.is_empty() else [Game.get_viewport()]

## 40 snímků je pravidelných jen na displeji, kde se dělí beze zbytku (120 Hz)
static func can40() -> bool:
	var hz := float(Game.args.get("hz", DisplayServer.screen_get_refresh_rate()))
	return want() > 40 and (hz > 95.0 or absf(hz - 80.0) < 2.0 or absf(hz - 40.0) < 2.0)

func begin(w: World, r: String) -> void:
	world = w
	region = r + ("_2" if Game.duo else "")
	r = region
	_best()
	var m: Dictionary = Game.opt.pace.get(r, {})
	_flights[r] = _flights.get(r, 0) + 1
	# občas se vyzkouší, jestli už nestačí výkon na víc
	if m.get("sig", "") == sig() and not (m.get("spare", false) and _flights[r] % 3 == 0):
		s = clampf(m.s, 0.50, top())
		steps = int(m.steps)
		fps = int(m.fps)
	apply()
	_all.clear(); _long.clear(); _changes.clear()
	_time = 0.0; _gsum = 0.0; _csum = 0.0; _avg = 0.0
	_pipe = _pipes()

func _best() -> void:
	s = top()
	steps = full()
	fps = Game.opt.fps

## Použije nastavení; volá se i po návratu z pauzy, kde se mohla změnit kvalita
func apply() -> void:
	_wait = 1.0
	_t = 0.0; _n = 0; _gpu = 0.0; _bad = 0; _good = 0
	if world == null or not is_instance_valid(world): return
	if Game.args.has("nofsr"): return
	for v: Viewport in _views(): v.scaling_3d_scale = s
	Engine.max_fps = fps
	for e in world.eyes: if e.clouds: e.clouds.steps = steps

func resumed(old_sig: String) -> void:
	if old_sig != sig(): _best()
	elif not Game.opt.auto_quality: _best()
	apply()

## Odhad doby grafiky při jiném rozlišení: část práce na počtu bodů nezávisí
func _guess(g: float, to: float) -> float:
	return g * (0.3 + 0.7 * (to / s) * (to / s))

func _fit(g: float, budget: float, lo: float) -> float:
	var x := top()
	while x > lo and _guess(g, x) > budget: x -= 0.01
	return maxf(x, lo)

func frame(dt: float) -> void:
	var gpu := 0.0
	for v: Viewport in _views(): gpu += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()) * 0.001
	_record(dt, gpu)
	if not Game.opt.auto_quality or not OS.has_feature("template") and not Game.args.has("pace"): return
	if _wait > 0.0:
		_wait -= dt
		return
	_t += dt
	_n += 1
	_gpu += gpu
	if _t < WIN or _n < 20: return
	decide(_t / _n, _gpu / _n)
	_t = 0.0; _n = 0; _gpu = 0.0

## Rozhodnutí z průměrné doby snímku a grafiky v jednom měření
func decide(mean: float, g: float) -> void:
	var f := want() if fps == 0 else mini(fps, want())
	var tgt := 1.0 / f
	var over := mean > tgt * 1.05
	var by_gpu := g <= 0.0001 or g > mean * 0.8
	if over:
		_good = 0
		_bad += 1
		if _bad < 2 and mean < tgt * 1.25: return
		_bad = 0
		if not by_gpu:
			# brzdí procesor: rozlišení nepomůže, pravidelnější tempo ano
			if can40() and fps != 40: _change(s, steps, 40, mean, g)
			return
		var t := g if g > 0.0001 else mean
		var soft := minf(top(), 0.59)
		if fps != 40 and _guess(t, soft) <= tgt * 0.93: _change(_fit(t, tgt * 0.93, soft), steps, fps, mean, g)
		elif fps != 40 and can40(): _change(_fit(t, 0.025 * 0.93, 0.50), steps, 40, mean, g)
		elif s > 0.51: _change(minf(_fit(t, tgt * 0.93, 0.50), s - 0.02), steps, fps, mean, g)
		elif steps > 22: _change(s, 22, fps, mean, g)
		return
	_bad = 0
	if g <= 0.0001: return
	_good += 1
	if _good < 12: return
	_good = 0
	# trvalá rezerva: krok k lepšímu obrazu, nakonec i zpět na plný počet snímků
	if s < top() - 0.01:
		var x := _fit(g, tgt * 0.72, s)
		if x > s + 0.03: _change(x, steps, fps, mean, g)
	elif steps < full() and g < tgt * 0.65: _change(s, full(), fps, mean, g)
	elif fps == 40 and want() > 40 and g < 0.72 / want(): _change(s, steps, Game.opt.fps, mean, g)

func _change(ns: float, nst: int, nf: int, mean: float, g: float) -> void:
	if absf(ns - s) < 0.005 and nst == steps and nf == fps: return
	_changes.append("%d s: snímek %.1f ms, grafika %.1f ms -> rozlišení %.2f, mraky %d, limit %d" % [int(_time), mean * 1000.0, g * 1000.0, ns, nst, nf])
	s = ns
	steps = nst
	fps = nf
	apply()
	_wait = 2.0

static func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))

# ---------- záznam ----------
func _record(dt: float, gpu: float) -> void:
	_time += dt
	var cpu := Performance.get_monitor(Performance.TIME_PROCESS)
	_gsum += gpu
	_csum += cpu
	_avg = dt if _avg <= 0.0 else lerpf(_avg, minf(dt, _avg * 2.0), 0.05)
	if _all.size() < 200000: _all.append(dt)
	var p := _pipes()
	if dt > 0.030 and dt > _avg * 1.9 and _long.size() < 60:
		_long.append("%.1f s: %d ms (grafika %.0f ms, logika %.0f ms, nové shadery %d)" % [_time, int(dt * 1000.0), gpu * 1000.0, cpu * 1000.0, p - _pipe])
	_pipe = p
	text = "%d sn./s   snímek %.1f ms   grafika %.1f ms   rozlišení %d %%   záseky %d" % [roundi(1.0 / maxf(_avg, 0.001)), _avg * 1000.0, gpu * 1000.0, roundi(s * 100.0), _long.size()]

## Uloží přehled posledního letu a zapamatuje nastavení oblasti
func finish() -> void:
	if _all.size() < 120: return
	var n := _all.size()
	var g := _gsum / n
	if _time > 15.0 and Game.opt.auto_quality:
		Game.opt.pace[region] = {sig = sig(), s = snappedf(s, 0.001), steps = steps, fps = fps, spare = g < 0.85 / (fps if fps > 0 else 60)}
	var a := _all.duplicate()
	a.sort()
	var sz := DisplayServer.window_get_size()
	var out := PackedStringArray([
		"Nad hřebeny – výkon posledního letu",
		"%s, verze %s, %s" % [region, str(version), Time.get_datetime_string_from_system()],
		"Grafika: %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		"Ovladač: %s" % " ".join(OS.get_video_adapter_driver_info()),
		"Procesor: %s, %d vláken" % [OS.get_processor_name(), OS.get_processor_count()],
		"Obraz: %d x %d, %.0f Hz, kvalita %d, podrobnosti %d, rozlišení %.2f, mraky %d, limit %d" % [sz.x, sz.y, DisplayServer.screen_get_refresh_rate(), Game.quality(), Game.detail(), s, steps, fps],
		"Snímků: %d za %d s, průměr %.1f sn./s, nejhorší setina %.1f ms, nejdelší %.0f ms" % [n, int(_time), n / maxf(_time, 0.01), a[int(n * 0.99)] * 1000.0, a[n - 1] * 1000.0],
		"Průměr: grafika %.1f ms, logika %.1f ms" % [g * 1000.0, _csum / n * 1000.0],
		"Změny nastavení: %d" % _changes.size()])
	out.append_array(PackedStringArray(_changes))
	out.append("Dlouhé snímky: %d" % _long.size())
	out.append_array(PackedStringArray(_long))
	var f := FileAccess.open(LOG, FileAccess.WRITE)
	if f: f.store_string("\n".join(out) + "\n")
	_all.clear()
