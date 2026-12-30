class_name Ukolebavka
extends Vec
## Vrchol 2-3: v noci na dvoře děti zahrají vodníkovi ukolébavku na čtyři obří hrnečky. Každý správný tón rozsvítí jeden hlas, nakonec hraje celý dvůr a vodník usne uprostřed věty.
var vod: Rig                  # vodník po souboji
var mel: Melodie
var _z: Array[Vec] = []
var _bylo := false
const PISEN := [0, 1, 2, 2, 1, 0, 1, -1, 2, 3, 2, 1, 0, -1, 0, -1]
func setup() -> void: enabled = false
func vodit() -> Dictionary: return {"v": mel} if mel else {"v": self}
func postav() -> void:
	for j in 4: var a := deg_to_rad(200.0 - j * 73.0); var q := L.pridej(Zvonek, global_position.x + cos(a) * 3.3, global_position.z - sin(a) * 2.3 + .7, {"ton": j, "skupina": "uk", "model": "hrnicek", "mer": .34}); _z.append(q); L.burst(q.global_position + Vector3.UP, Color(1, .85, .5), 14, "hvezda")
	mel = L.pridej(Melodie, global_position.x + 1.2, global_position.z - 2.6, {"model": "zaba", "skupina": "uk", "id": "zahrano", "tony": [[0, 1, 2], [0, 2, 1, 3], [3, 1, 0, 2, 1]]}) as Melodie; mel.link()
func tick(_dt: float) -> void: if not _bylo and L.get_flag("zahrano") and not L.talking: _bylo = true; _hraje()
## Host vyskočí z vody na své místo.
func _prijd(v: Host, c: float) -> void:
	var g := v.global_position; var o := (g - global_position) * Vector3(1, 0, 1); var a := g + o.normalized() * 2.6 + Vector3.DOWN * 1.6; v.global_position = a; var w := v.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); w.tween_interval(L.dl(.1 + c)); w.tween_callback(func(): L.burst(a + Vector3.UP * 1.1, Color(.6, .9, 1), 12); Zvuk.play("namoceni", 1.4, -12))
	w.tween_method(func(k: float): v.global_position = a.lerp(g, k) + Vector3.UP * sin(k * PI) * 1.9, 0.0, 1.0, L.dl(.6)); w.tween_callback(func(): v.rig.squash(-.35))
func _hraje() -> void:
	L.scena(global_position + Vector3.UP * .8); L.zoom = 34.0; L.cam.naklon = -8.0; L.set_flag("sbor", true); var j := 0
	for v in L.things: if is_instance_valid(v) and v is Host and v.p.get("kdy", "") == "sbor": _prijd(v, j * .16); j += 1
	for i in PISEN.size():
		var n: int = PISEN[i]; if n >= 0: _z[n].ring(false)
		if i % 2 == 0: for v in L.things: if is_instance_valid(v) and v is Host and v.p.get("kdy", "") == "sbor" and randf() < .5: v.rig.squash(.2); Zvuk.play("kvak" if v.p.druh == "zaba" else "pip", randf_range(.8, 1.1), -14)
		await L.cekej(.42)
	if is_instance_valid(vod): L.herci["vodnik"] = vod
	await L.rekni("brcal_2"); await L.rekni("brcal_3"); if is_instance_valid(vod): vod.pose = "spi"
	Zvuk.play("dopad"); await L.cekej(.6); await L.rekni("brcal_4"); L.konec_sceny(); flag()
