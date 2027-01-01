class_name KankaKlam
extends Node3D
## Nepravá velká kaňka: opakuje pohyb té pravé pootočený kolem středu arény. Nevisí na nitkách a po mávnutí praskne.
var boss: BossKanka
var kolikata := 1
var rig: Rig
var radius := 1.1
var height := 2.2
var stompable := false
var dead := false
var gone := false
var _vek := 0.0            # právě zjevená ještě nezraní
var _mk: MeshInstance3D    # kam dopadne
func _ready() -> void: _mk = Strela.mark(boss.L, Vector3.ZERO, 1.5, Color(.35, .15, .5)); add_child(_mk); _mk.visible = false; rig = Rig.new("velka_kanka"); add_child(rig); _srovnej(); boss.L.burst(global_position + Vector3.UP, Color("4a3b86"), 20)
func _srovnej() -> void:
	var y := boss.global_position.y - boss.c.y; global_position = _kde(boss.global_position) + Vector3.UP * y; rig.rotation.y = boss.rig.rotation.y + TAU / 3.0 * kolikata; rig.pose = boss.rig.pose
	_mk.visible = boss.st == "skok"; if _mk.visible: _mk.global_position = _kde(boss._b) + Vector3.UP * .05; (_mk.material_override as ShaderMaterial).set_shader_parameter("k", (boss._mk.material_override as ShaderMaterial).get_shader_parameter("k"))
func _kde(q: Vector3) -> Vector3:
	var v := q - boss.c; v.y = 0; if v.length() < 3.0: v = v.normalized() * 3.0 if v.length() > .1 else Vector3(3, 0, 0)
	return boss.clampa(boss.c + v.rotated(Vector3.UP, TAU / 3.0 * kolikata), 1.6)
func _physics_process(dt: float) -> void:
	_vek += dt
	if dead or not is_instance_valid(boss) or boss.dead: return
	_srovnej(); var h := boss.L.hrac(global_position); var d := h.global_position - global_position
	if _vek > .8 and boss._klid <= 0.0 and boss.active and boss.weak <= 0 and not boss.L.talking and Vector2(d.x, d.z).length() < radius + .2 and absf(d.y) < height * .7: h.hurt(global_position)
func brushed(h: Hrac) -> void:
	if boss.weak <= 0: Zvuk.play("stit", .8); h.velocity = -h.dir * 5.0; return
	Zvuk.play("spatna_barva"); boss.L.rada("bk_1", "boss"); boss.L.jiskra_say("bk_1", true); die()
func stomped(_h: Hrac) -> void: pass
func die() -> void: dead = true; gone = true; boss.L.enemies.erase(self); boss.L.burst(global_position + Vector3.UP, Color("4a3b86"), 30); Zvuk.play("prasknuti", .7); queue_free()
