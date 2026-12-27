class_name Jiskra
extends Node3D
## Světluška, létá za hrdinou a radí.
var L: Level
var rig: Rig
var _t := 0.0
var _h := 0.0
func _ready() -> void:
	rig = Rig.new("jiskra"); rig.wings(38.0, .6); add_child(rig); top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var l := OmniLight3D.new(); l.light_color = Color(1, .92, .55); l.light_energy = .9; l.omni_range = 3.0; add_child(l)
func hop() -> void: _h = 1.0
func _process(dt: float) -> void:
	_t += dt; _h = maxf(0, _h - dt * .8); var p := L.player.global_position; var g := p + Kamera.right() * -.75 + Vector3.UP * (1.55 + sin(_t * 2.1) * .13 + sin(_h * PI) * .4) + Kamera.up_dir() * .3
	if L.vod and L.vod.kde != null: g = L.vod.kde + Vector3(cos(_t * 2.6) * .45, sin(_t * 5.2) * .16, sin(_t * 2.6) * .45)      # vede hráče k tomu, co je na řadě
	if L.vod and L.vod.kde != null and L.vod.kde.distance_to(p) < 2.4: g += Vector3.UP * .55 + Kamera.up_dir() * .8      # vedle hrdiny krouží za ním, aby ho nezakryla
	global_position = global_position.lerp(g, 1.0 - exp(-dt * (4.0 if L.vod.kde == null else 2.6))); var d := p - global_position; rig.rotation.y = lerp_angle(rig.rotation.y, -.785 if L.talking or _h > 0 else atan2(L.player.dir.x, L.player.dir.z), dt * 5.0); rig.rotation.z = sin(_t * 1.7) * .1
