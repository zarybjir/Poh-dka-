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
func _ready() -> void: rig = Rig.new("velka_kanka"); add_child(rig); _srovnej(); boss.L.burst(global_position + Vector3.UP, Color("4a3b86"), 20)
func _srovnej() -> void:
	var v := boss.global_position - boss.c; var y := v.y; v.y = 0; if v.length() < 3.0: v = v.normalized() * 3.0 if v.length() > .1 else Vector3(3, 0, 0)
	global_position = boss.clampa(boss.c + v.rotated(Vector3.UP, TAU / 3.0 * kolikata), 1.6) + Vector3.UP * y; rig.rotation.y = boss.rig.rotation.y + TAU / 3.0 * kolikata; rig.pose = boss.rig.pose
func _physics_process(_dt: float) -> void:
	if dead or not is_instance_valid(boss) or boss.dead: return
	_srovnej(); var h := boss.L.hrac(global_position); var d := h.global_position - global_position
	if boss.active and boss.weak <= 0 and not boss.L.talking and Vector2(d.x, d.z).length() < radius + .2 and absf(d.y) < height * .7: h.hurt(global_position)
func brushed(h: Hrac) -> void:
	if boss.weak <= 0: Zvuk.play("stit", .8); h.velocity = -h.dir * 5.0; return
	Zvuk.play("spatna_barva"); boss.L.rada("bk_1", "boss"); boss.L.jiskra_say("bk_1", true); die()
func stomped(_h: Hrac) -> void: pass
func die() -> void: dead = true; gone = true; boss.L.enemies.erase(self); boss.L.burst(global_position + Vector3.UP, Color("4a3b86"), 30); Zvuk.play("prasknuti", .7); queue_free()
