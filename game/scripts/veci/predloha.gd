class_name Predloha
extends Vec
## Předloha: kousek původní dětské kresby. Kdo ji najde, uvidí ji pak při dokreslování (Dokreslovani). k = klíč z Kresby.
var _z := false
func setup() -> void:
	enabled = false; m = Node3D.new(); add_child(m); m.rotation.y = deg_to_rad(-45.0); var q := MeshInstance3D.new(); var b := PlaneMesh.new(); b.size = Vector2(1.2, .9); b.orientation = PlaneMesh.FACE_Z; q.mesh = b; var s := Fx.plna(Color.WHITE); s.albedo_texture = load("res://ui/stripky/%s.png" % Kresby.K[p.k].predloha); s.emission_texture = s.albedo_texture; s.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; s.cull_mode = BaseMaterial3D.CULL_DISABLED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; q.material_override = s; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(q)
	var j := CPUParticles3D.new(); var qm := QuadMesh.new(); qm.size = Vector2.ONE * .22; qm.material = Fx.pmat("hvezda"); j.mesh = qm; j.amount = 5; j.lifetime = 1.4; j.direction = Vector3.UP; j.spread = 60; j.initial_velocity_min = .3; j.initial_velocity_max = .8; j.gravity = Vector3.ZERO; j.color = Color(1, .85, .4); j.position.y = 1.0; add_child(j)
func tick(_dt: float) -> void:
	m.position.y = 1.0 + sin(t * 1.8) * .07; m.rotation.z = sin(t * 1.3) * .08
	if not _z and near(12.0, 4.0) and L.things.any(func(q): return is_instance_valid(q) and q is Npc and q.p.get("dokresli", "") == p.k and (q.hotova or q.done)): _z = true; visible = false      # už je dokresleno, kresba není k ničemu
	if not _z and near(p.get("r", 2.4), 2.0) and pl().is_on_floor() and not L.talking: _z = true; _seber()
func _seber() -> void:
	L.set_flag("pr_" + str(p.k), true); L.scena(global_position + Vector3.UP * .5); L.hud.karta(Kresby.K[p.k].predloha); Zvuk.play("vytrzena_stranka", 1.1); await L.rekni("predloha"); L.hud.karta(""); L.hud.vykres(Kresby.K[p.k].predloha); L.konec_sceny(); L.burst(global_position + Vector3.UP, Color(1, .9, .5), 16, "hvezda"); visible = false
