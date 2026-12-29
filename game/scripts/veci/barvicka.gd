class_name Barvicka
extends Vec
## Ztracená svíčka z dortu, hlavní cíl prvního světa. k = klíč do BARVY, oblast = [x, z, poloměr] kus krajiny, který natrvalo vybarví. kdyz = objeví se až po splnění.
## Sebrané svíčky zůstávají uložené, příště už na mapě nejsou a jejich kus lesa je barevný.
const BARVY := {"cervena": "e8262e", "oranzova": "ff8a1c", "zluta": "ffd21f", "zelena": "3fae3a", "modra": "2f78e8", "fialova": "8a4fd8", "ruzova": "ff7ab8", "hneda": "96592c"}
var _z := 0.0
static func mam(k: String) -> bool: return k in Game.save.pastelky
static func kolik() -> int: return Game.save.pastelky.size()
func setup() -> void:
	m = Node3D.new(); add_child(m); var q := svicka(p.k, true); m.add_child(q); q.rotation.z = .22; q.position.y = .25; q.scale = Vector3.ONE * 1.05; Mats.glow(q, .3); enabled = false
	if mam(p.k): set_meta("vzato", true); visible = false; L.set_flag("pa_" + p.k, true)
## Svíčka barvy k, s plamenem nebo bez něj.
static func svicka(k: String, hori := false) -> Node3D:
	var q := Mats.model("svicka", true); Mats.tint(q.find_child("vosk", true, false), barva(k)); (q.find_child("plamen", true, false) as Node3D).visible = hori; return q
static func barva(k: String) -> Color: return Color(BARVY[k])
func tick(dt: float) -> void:
	var o: bool = not has_meta("vzato") and on(); if o and not visible and L.time > 1.0: Zvuk.play("kresleni"); pop(1.5); L.burst(global_position + Vector3.UP * .8, barva(p.k), 26, "hvezda")
	visible = o; if not o: return
	m.rotation.y = t * 1.5; m.position.y = .12 + sin(t * 2.2) * .1; _z -= dt
	if _z <= 0.0 and near(18.0, 9.0): _z = 1.1; L.burst(global_position + Vector3.UP * .9, barva(p.k).lightened(.25), 2, "hvezda")
	if near(1.0, 1.5): vezmi()
func vezmi() -> void:
	set_meta("vzato", true); visible = false; Game.save.pastelky.append(p.k); Game.store(); L.set_flag("pa_" + p.k, true); L.pastelka(self)
