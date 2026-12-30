class_name Vygumovany
extends Vec
## Postava, kterou Vypravěč vygumoval: zbyla po ní jen tužková linka. Kdo k ní přijde a vzpomene si, kdo to je, tomu se vrátí i s barvami.
const KDO := {
	"jezibaba": {"ob": ["jezibaba", "princezna", "sova"], "nazvy": ["ježibaba", "princezna", "sova"], "ok": 0, "mer": 1.25},
	"brcal": {"ob": ["brcal", "zaba", "snehulak"], "nazvy": ["vodník", "žába", "sněhulák"], "ok": 0, "mer": 1.0},
	"skvarek": {"ob": ["skvarek", "medved", "zajic"], "nazvy": ["drak", "medvěd", "zajíc"], "ok": 0, "mer": .85},
	"rampouch": {"ob": ["rampouch", "permonik", "jezek"], "nazvy": ["král", "permoník", "ježek"], "ok": 0, "mer": .8}}
var rig: Rig
var doma := false
var _busy := false
var _o: Node3D
func setup() -> void: reach = .9; rig = Rig.new(p.druh); add_child(rig); rig.scale = Vector3.ONE * float(KDO[p.druh].mer); rig.rotation.y = -.785; m = rig; solid(Vector3(.9, 1.4, .9), Vector3(0, .7, 0)); _vznik(.29); L.bubble_icon(self, "?", 2.4 * float(KDO[p.druh].mer) + .4)
func _vznik(k: float) -> void: for q in rig.find_children("*", "GeometryInstance3D", true, false): q.set_instance_shader_parameter("vznik", k)
func can_use(q: Hrac) -> bool: return not doma and not _busy and q.held == null and L.get_flag("vzpo_hra")
func paintable() -> bool: return not doma and not _busy and L.get_flag("vzpo_hra")
func painted(q: Hrac) -> void: use(q)
func vodit() -> Dictionary: return {"v": self, "u": "pouzit", "tx": "vzpomenout si"}
func use(_q: Hrac) -> void:
	_busy = true; L.scena(global_position + Vector3.UP * .8); L.zoom = 20.0; await L.cekej(.25); var ok: bool = await L.hud.ask("t51_kdo", KDO[p.druh], Zvuk.say("t51_kdo")); Zvuk.hush()
	if ok:
		doma = true; Zvuk.play("spravne"); Zvuk.play("kresleni"); create_tween().tween_method(_vznik, .29, 1.0, L.dl(.9)); for c in get_children(): if c.has_meta("bublina"): c.visible = false
		await L.cekej(.8); rig.pose = "jasa"; rig.squash(.35); L.fountain(global_position + Vector3.UP * 1.2); L.malba.splash(global_position, 7.0); await L.cekej(.7)
	else: Zvuk.play("spatna_barva"); rig.squash(.2); L.wrong(self); await L.cekej(.4)
	L.konec_sceny(); if ok: flag()
	_busy = false
func tick(_dt: float) -> void: if not doma: rig.rotation.z = sin(t * 1.4 + position.x) * .05; rig.position.y = .05 + .05 * sin(t * 1.9 + position.z)
