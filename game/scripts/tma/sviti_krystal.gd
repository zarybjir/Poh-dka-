class_name SvitiKrystal
extends Vec
## Krystal v aréně Zhasínače: mávnutí ho rozsvítí a naláká Zhasínače. Po zásahu už svítí napořád.
var na := false
var hotov := false
var _o: OmniLight3D
var _k := 0.0
var b: KankaZhasinac
func setup() -> void: reach = .5; m = model("krystal_maly", true); m.scale = Vector3.ONE * 2.3; _o = OmniLight3D.new(); _o.light_color = Color(p.get("barva", "6fc8ff")); _o.omni_range = 8.0; _o.light_energy = 0.0; _o.position.y = 1.7; add_child(_o); solid(Vector3(.7, 1.2, .7), Vector3(0, .6, 0)); Mats.tint(m, Color(.4, .4, .5))
func paintable() -> bool: return not na and b != null and b.active and not b.dead
func painted(_q: Hrac) -> void: rozsvit()
func vodit() -> Dictionary: return {"v": self, "u": "stetec", "tx": "rozsvítit"}
func rozsvit() -> void: na = true; Mats.tint(m, Color(p.get("barva", "6fc8ff"))); Zvuk.play("lucerna"); L.burst(global_position + Vector3.UP * 1.2, Color(p.get("barva", "6fc8ff")), 16, "hvezda"); L.malba.splash(global_position, 5.0)
func zhasni() -> void: if not hotov: na = false; Mats.tint(m, Color(.4, .4, .5)); Zvuk.play("vysati", .8, -4)
func tick(dt: float) -> void: _k = move_toward(_k, 1.0 if na else 0.0, dt * 3.0); var s := b != null and b.sedi == self; _o.light_energy = 2.6 * _k * (.25 if s else 1.0) * (.9 + .1 * sin(t * 4.0)); Mats.glow(m, (.7 if hotov else .45) * _k * (.3 if s else 1.0))
