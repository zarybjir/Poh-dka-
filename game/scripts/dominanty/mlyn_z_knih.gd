class_name MlynZKnih
extends Vec
## Mlýnské kolo z obřích knih na obzoru: inkoust z kalamáře ho točí, z lopatek padají stránky a z komína stoupají písmena.
const VP := -1.5
const DAL := 27.0
var _kolo: Node3D
var _li := []
var _ab := []
var _s := Vector3.ZERO
func setup() -> void:
	_kolo = L.obr("kolo_knih", global_position.x, global_position.z, VP, DAL, 4.4, 1.12); L.obr("mlyn_knih", global_position.x, global_position.z, VP + 8.6, DAL + 1.6, -1.0, 1.10); L.obr("kalamar_proud", global_position.x, global_position.z, VP - 3.7, DAL + .4, -.9, 1.12, 180.0); _s = _kolo.global_position
	var bm := PlaneMesh.new(); bm.size = Vector2(.8, 1.08); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(1, .97, .88); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.emission_enabled = true; mt.emission = Color(.5, .45, .36); mt.roughness = 1.0
	for i in 16: var n := MeshInstance3D.new(); n.mesh = bm; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _li.append(n)
	for i in 7: var a := Label3D.new(); a.text = "AŽ!Š?ČB"[i]; a.font_size = 160; a.outline_size = 0; a.pixel_size = .008; a.modulate = [Color("3a4ab0"), Color("c03a6a"), Color("2a8a7a")][i % 3]; a.billboard = BaseMaterial3D.BILLBOARD_ENABLED; add_child(a); _ab.append(a)
func tick(dt: float) -> void:
	var v: bool = L.cam.pitch < 34.0; for n in _li + _ab: n.visible = v
	if not v: return
	_kolo.rotate_object_local(Vector3.BACK, dt * .22); var ri := Kamera.right(); var za := -Kamera.up_dir()
	for i in _li.size():
		var k := fposmod(t * .075 + i * .618, 1.0); var a := -.5 + 2.2 * fposmod(i * .37, 1.0); var z := _s + ri * sin(a) * 5.4 + Vector3.UP * cos(a) * 5.4 + za * (1.6 + 1.5 * sin(i * 2.0)); var h := (z.y + .6) * k
		_li[i].global_position = z + ri * (sin(k * 9.0 + i) * 1.5 + k * 3.0) + za * k * 5.0 - Vector3.UP * h; _li[i].rotation = Vector3(.9 + sin(k * 9.0 + i) * .9, i + k * 4.0, cos(k * 9.0 + i) * .7); _li[i].scale = Vector3.ONE * smoothstep(0.0, .06, k) * smoothstep(1.0, .95, k)
	for i in _ab.size(): var k := fposmod(t * .055 + float(i) / _ab.size(), 1.0); _ab[i].global_position = _s + ri * (6.9 + sin(k * 7.0 + i) * .7 + k * 4.0) + Vector3.UP * (6.0 + k * 6.0) + za * .5; _ab[i].modulate.a = smoothstep(0.0, .15, k) * smoothstep(1.0, .6, k); _ab[i].scale = Vector3.ONE * (.6 + k * 1.1)
