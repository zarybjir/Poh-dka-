class_name Target
extends Node3D
## Pevný nebo pomalý cíl: balón, protiletadlové dělo, odpalovač, radar.

signal destroyed(t: Target)
var sim: Sim
var team := 1
var kind := "balloon"
var label := ""
var hp := 20.0
var max_hp := 20.0
var radius := 4.0
var dead := false
var gone := false
var vel := Vector3.ZERO
var worth := 50
var model: Node3D
var turret: Node3D
var barrel: Node3D
var skill := 0.5
var active := true
var _t := 0.0
var _cd := 2.0
var _burst := 0
var _home := Vector3.ZERO

const KINDS := {
	"balloon": {file = "res://models/env/target_balloon.glb", hp = 10.0, r = 5.0, name = "Cvičný balón", worth = 50},
	"flak": {file = "res://models/enemies/flak.glb", hp = 45.0, r = 5.5, name = "Protiletadlové dělo", worth = 150},
	"sam": {file = "res://models/enemies/sam.glb", hp = 55.0, r = 6.5, name = "Odpalovač raket", worth = 250},
	"radar": {file = "res://models/env/radar_station.glb", hp = 90.0, r = 9.0, name = "Radarová stanice", worth = 300},
}

func setup(s: Sim, k: String, p: Vector3) -> void:
	sim = s
	kind = k
	var d: Dictionary = KINDS[k]
	label = d.name
	hp = d.hp
	max_hp = hp
	radius = d.r
	worth = d.worth
	_t = randf() * 20.0
	global_position = p
	_home = p
	rotation.y = randf() * TAU
	if ResourceLoader.exists(d.file):
		model = (load(d.file) as PackedScene).instantiate()
	else:
		var m := MeshInstance3D.new()
		m.mesh = SphereMesh.new() if k == "balloon" else BoxMesh.new()
		m.scale = Vector3.ONE * radius
		m.set_surface_override_material(0, StandardMaterial3D.new())
		model = Node3D.new()
		model.add_child(m)
	add_child(model)
	Mats.convert(model, sim.world)
	turret = model.find_child("Turret*", true, false)
	barrel = model.find_child("Barrel*", true, false)

func hit(dmg: float, _at: Vector3, by: Node) -> void:
	if dead: return
	hp -= dmg
	if kind != "balloon": sim.fx.spark(_at)
	if hp <= 0.0:
		dead = true
		sim.fx.explosion(global_position, 0.7 if kind == "balloon" else 2.0, kind != "balloon")
		if kind == "balloon": visible = false
		else:
			sim.fx.burner(self, Vector3(0, 1.5, 0), 1.6)
			sim.fx.scorch(global_position, radius * 2.4)
			for m in Mats.convert(model, sim.world): pass
			for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var sm := mi.get_surface_override_material(i) as ShaderMaterial
					if sm: sm.set_shader_parameter("soot", 1.0)
			if turret: turret.rotation.z = 0.25
		destroyed.emit(self)
		sim.on_kill(self, by)

func step(dt: float) -> void:
	_t += dt
	if dead: return
	if kind == "balloon":
		global_position = _home + Vector3(sin(_t * 0.4) * 2.5, sin(_t * 0.6) * 2.0, cos(_t * 0.33) * 2.5)
		return
	if kind == "radar":
		if turret: turret.rotate_y(dt * 0.9)
		return
	if not active: return
	_cd -= dt
	var tg := sim.nearest_target(1 - team, global_position, 3600.0 if kind == "sam" else 3000.0)
	if tg == null: return
	var o := global_position + Vector3(0, 3, 0)
	var tp := tg.global_position
	var d := tp - o
	var dist := d.length()
	if turret:
		var l := global_transform.basis.inverse() * d.normalized()
		var yaw := atan2(-l.x, -l.z)
		turret.rotation.y = lerp_angle(turret.rotation.y, yaw, 1.0 - exp(-dt * 3.0))
		if barrel: barrel.rotation.x = lerp_angle(barrel.rotation.x, asin(clampf(l.y, -0.1, 1.0)), 1.0 - exp(-dt * 3.0))
	if _cd > 0.0: return
	# přímá viditelnost
	var rc := sim.world.region.raycast(o + d.normalized() * 15.0, d.normalized(), dist - 20.0)
	if rc >= 0.0:
		_cd = 0.6
		return
	if kind == "flak":
		var v := 620.0
		var eta := dist / v
		var aim: Vector3 = tp + tg.vel * eta
		var e := lerpf(75.0, 28.0, skill) * (0.5 + dist / 2500.0)
		aim += Vector3(randfn(0.0, e), randfn(0.0, e * 0.7), randfn(0.0, e))
		sim.combat.fire_flak(aim, eta, 11.0, 42.0, team)
		Sfx.play3d("gun_tail_cannon", o, 4.0)
		sim.fx.flash(o + d.normalized() * 4.0, 3.0)
		_burst += 1
		_cd = 0.35 if _burst % 5 != 0 else randf_range(1.6, 3.0) * lerpf(1.3, 0.8, skill)
	elif kind == "sam" and sim.can_missile():
		sim.combat.fire_missile(o + Vector3(0, 2, 0), (d.normalized() + Vector3(0, 0.8, 0)).normalized() * 60.0, tg, self, team, 38.0, lerpf(0.8, 1.05, skill), 240.0)
		_cd = randf_range(9.0, 15.0) * lerpf(1.3, 0.8, skill)
