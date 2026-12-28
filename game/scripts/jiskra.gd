class_name Jiskra
extends Node3D
## Světluška, létá za hrdinou a radí.
var L: Level
var rig: Rig
var _t := 0.0
var _h := 0.0
var predvadi: Variant = null      # místo, kde právě něco ukazuje (kalamář, škrabání)
func _ready() -> void:
	rig = Rig.new("jiskra"); rig.wings(38.0, .6); add_child(rig); top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var l := OmniLight3D.new(); l.light_color = Color(1, .92, .55); l.light_energy = .9; l.omni_range = 3.0; add_child(l)
func hop() -> void: _h = 1.0
func _process(dt: float) -> void:
	_t += dt; _h = maxf(0, _h - dt * .8); var p := L.player.global_position; var g := p + Kamera.right() * -.75 + Vector3.UP * (1.55 + sin(_t * 2.1) * .13 + sin(_h * PI) * .4) + Kamera.up_dir() * .3
	if L.vod and L.vod.kde != null: g = L.vod.kde + Vector3(cos(_t * 2.6) * .45, sin(_t * 5.2) * .16, sin(_t * 2.6) * .45)      # vede hráče k tomu, co je na řadě
	if L.vod and L.vod.kde != null and L.vod.kde.distance_to(p) < 2.4: g += Vector3.UP * .55 + Kamera.up_dir() * .8      # vedle hrdiny krouží za ním, aby ho nezakryla
	if predvadi != null: global_position = global_position.lerp(predvadi, 1.0 - exp(-dt * 9.0)); rig.rotation = Vector3(0, -.785, sin(_t * 9.0) * .12); return
	global_position = global_position.lerp(g, 1.0 - exp(-dt * (4.0 if L.vod.kde == null else 2.6))); _uhni(p); var d := p - global_position; rig.rotation.y = lerp_angle(rig.rotation.y, -.785 if L.talking or _h > 0 else atan2(L.player.dir.x, L.player.dir.z), dt * 5.0); rig.rotation.z = sin(_t * 1.7) * .1
## Při běhu zaostává a letěla by hrdinovi před obličejem: na obrazovce se mu vyhne do strany.
func _uhni(p: Vector3) -> void:
	var u := deg_to_rad(38.0); var v := global_position - p - Vector3.UP * .7; var x := v.dot(Kamera.right()); var y := v.dot(Vector3.UP * cos(u) - Kamera.DIR * sin(u))
	if absf(y) < .75 and absf(x) < .62: var o := .62 * sqrt(1.0 - y * y / .5625); if absf(x) < o: global_position += Kamera.right() * ((o if x > 0.0 else -o) - x)
