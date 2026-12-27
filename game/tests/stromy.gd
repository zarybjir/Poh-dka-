extends Node3D
## Sklon pod stromy podle viditelného terénu (včetně převýšení): --region=eiger. Chyba, pokud na srázu nad 50° stojí víc než jeden strom z tisíce.
func _ready() -> void:
	var a: Dictionary = Game.args
	var w := World.new()
	add_child(w)
	await w.build({region = a.get("region", "eiger"), weather = "jasno", sun_elev = 40.0, sun_az = 200.0, winter = float(a.get("winter", "0"))})
	seed(5)
	var n := 0
	var h := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
	var worst := 0.0
	var at := Vector2.ZERO
	var f := w.forest
	var reg := w.region
	var m := int(Region.NEAR / f.CELL) - 4
	for i in 300000:
		var t := f.tree_at(randi_range(3, m), randi_range(3, m))
		if t.is_empty(): continue
		n += 1
		var p: Vector3 = t.p
		var dx := reg.ground(p.x + 6.0, p.z) - reg.ground(p.x - 6.0, p.z)
		var dz := reg.ground(p.x, p.z + 6.0) - reg.ground(p.x, p.z - 6.0)
		var s := rad_to_deg(atan(Vector2(dx, dz).length() / 12.0))
		h[clampi(int(s / 10.0), 0, 6)] += 1
		if s > worst:
			worst = s
			at = Vector2(p.x, p.z)
	var pc := []
	for q in h: pc.append("%.1f" % (100.0 * q / maxf(n, 1)))
	print("VÝSLEDEK %s: stromů ve vzorku %d, podíl po 10° %s %%, nejstrmější %.0f° u %s%s" % [a.get("region", "eiger"), n, ", ".join(pc), worst, at.round(), "" if h[5] + h[6] < n * 0.001 else " CHYBA"])
	get_tree().quit(0 if h[5] + h[6] < n * 0.001 else 1)
