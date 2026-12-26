class_name Pijak
extends Vec
## Pruh pijáku přes chodbu: kdo ho přejde, tomu vysaje paletu. Místnost za ním se tak řeší jen barvami, které v ní jsou.
## Kdo by barvy z místnosti vynesl zpátky (doleva), tomu je piják vrátí: přemalované věci mají zase svou původní barvu.
## d = délka napříč, az = x, kam až místnost sahá, hotovo = příznak vyřešené místnosti.
var _kde := {}             # hráč → strana, na které stojí
var _sk := []
func setup() -> void:
	var d: float = p.get("d", 3.0); m = Node3D.new(); add_child(m)
	var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.0, .05, d); q.mesh = b; q.material_override = Mats.get_mat("hladka", true); q.position.y = .025; m.add_child(q); Mats.tint(q, Color(.97, .82, .80))
	var g := RandomNumberGenerator.new(); g.seed = int(position.x * 10.0)
	for i in int(d * 2.0):
		var s := MeshInstance3D.new(); var c := CylinderMesh.new(); var r := g.randf_range(.1, .28); c.top_radius = r; c.bottom_radius = r; c.height = .02; s.mesh = c; s.material_override = Mats.get_mat("hladka", true); s.position = Vector3(g.randf_range(-.24, .24), .055, (i + .5) * .5 - d * .5 + g.randf_range(-.12, .12)); m.add_child(s)
		Mats.tint(s, Color(Hra.c(["r", "y", "b", "g", "o", "p"][g.randi() % 6])).lerp(Color(.97, .82, .80), .45)); _sk.append(s)
func tick(_dt: float) -> void:
	for h in L.hraci:
		var d: Vector3 = h.global_position - global_position
		if absf(d.y) > 3.0 or absf(d.z) > float(p.get("d", 3.0)) * .5 + 1.0 or absf(d.x) > 6.0: continue
		var s := 1 if d.x > 0.0 else -1; var o: int = _kde.get(h, s); _kde[h] = s
		if s != o: _vysaj(h, s < 0)
func _vysaj(h: Hrac, ven: bool) -> void:
	var z: Array = h.zas.keys().filter(func(c): return int(h.zas[c]) > 0)
	if z.is_empty(): return
	for c in z: L.burst(global_position + Vector3(0, .4, h.global_position.z - global_position.z), Hra.c(c), 14)
	h.zas.clear(); h.set_color(""); Zvuk.play("vysati", .8); pop(1.04); var s: Node3D = _sk[randi() % _sk.size()]; Mats.tint(s, Hra.c(z[0])); L.jiskra_say("pijak_1", true)
	if ven and not L.get_flag(p.get("hotovo", "")):
		for v in L.things: if v is Nacrt and v.p.has("start") and v.global_position.x > global_position.x and v.global_position.x < float(p.az): v.znovu()
