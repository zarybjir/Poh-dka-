class_name RybarBot
extends Bot
## Zkušební rybář: za hráče drží ovladač při rybaření. Řízení letadla nechává na základním autopilotu.

var plan := "prut"   # prut, jizda, vlaceni
var _w := 0.0
var _krok := 0
var chyceno := 0
var ztraceno := 0
var _byl := ""

func control(_dt: float) -> void: pass

func vstup(r: Rybar, i: Dictionary, dt: float) -> void:
	for k: String in ["a", "b", "xb", "yb", "lb", "rb", "up", "dn", "rt_"]: i[k] = false
	i.rt = 0.0
	i.lt = 0.0
	i.x = 0.0
	i.y = 0.0
	_w += dt
	if r.stav != _byl:
		if _byl == "boj" and r.stav == "prut": ztraceno += 1
		if r.stav == "ulovek": chyceno += 1
		_byl = r.stav
		_w = 0.0
	match r.stav:
		"prut":
			if plan == "prut" and _w > 0.8: i.rt_ = true
			elif plan != "prut" and _w > 0.5: i.b = true
		"jizda":
			if plan == "vlaceni":
				if not r.vlaci and _w > 1.0:
					i.rb = true
					_w = 0.0
				i.rt = 0.16 if r.clun.rychlost() < 2.0 else 0.0
			elif plan == "jizda":
				i.rt = 1.0
				i.x = 0.25 * sin(_w * 0.4)
			elif _w > 0.6 and r.clun.vel.length() < 1.5: i.a = true
		"naprah": i.rt = 1.0 if r.naprah < 0.9 else 0.0
		"voda":
			match str(Vybava.st().technika):
				"privlac": i.rt = 0.65
				"vertikal":
					i.lt = 1.0 if r.h < r.hd - 1.0 and _krok == 0 else 0.0
					i.y = 0.6 * maxf(sin(_w * 2.2), 0.0)
				"muska": i.rt = 0.25 if sin(_w * 1.5) > 0.6 else 0.0
		"zaber": if r._zab.get("plny", false) and r._zab.cas > 0.3: i.a = true
		"boj":
			var b := r.boj
			if b == null: return
			var mx := Vybava.nosnost()
			var pravo := Vector3(cos(r.yaw), 0, sin(r.yaw))
			i.x = -signf(pravo.dot(b.v)) * 0.8
			i.y = -1.0 if b.skok > 0.0 else (0.6 if b.T < 0.6 * mx else 0.1)
			i.rt = 1.0 if b.T < minf(0.75 * mx, b.konec_brzdy() * 0.95) else 0.0
			i.lt = 1.0 if b.uvizla else 0.0
			if b.konec_brzdy() < 0.55 * mx and r.sim.time - _bz > 0.2: # brzda na polovinu nosnosti
				i.up = true
				_bz = r.sim.time
			elif b.konec_brzdy() > 0.75 * mx and r.sim.time - _bz > 0.2:
				i.dn = true
				_bz = r.sim.time
			if b.u_clunu(r.clun.global_position) and _w > 1.0:
				i.a = true
				_w = 0.0
		"ulovek": if _w > 3.0: i.a = true
var _bz := 0.0
