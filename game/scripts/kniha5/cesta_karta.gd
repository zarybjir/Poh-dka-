class_name CestaKarta
extends Vec
## Podstavec s malou podobou toho, kdo může děti odvézt. i = pořadí ve VolbaCesty.CO.
var vo: VolbaCesty
var _n: Node3D
var _k := 0.0
func setup() -> void: reach = .8; m = model("podstavec"); solid(Vector3(.9, .8, .9), Vector3(0, .4, 0)); var c: Array = VolbaCesty.CO[p.i]; _n = Mats.model(c[0], true); add_child(_n); _n.scale = Vector3.ONE * .01; _n.position.y = 1.55; Mats.glow(_n, .22); visible = false; enabled = false
func ukaz() -> void: visible = true; enabled = true; Zvuk.play("zvonek_%d" % (int(p.i) * 2 + 1), 1.0, -5); L.burst(global_position + Vector3.UP * 1.5, Color(1, .9, .6), 18, "hvezda"); create_tween().tween_property(self, "_k", 1.0, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func schovej(_ja: bool) -> void: enabled = false; create_tween().tween_property(self, "_k", 0.0, .4)
func can_use(q: Hrac) -> bool: return vo._st == "hra" and q.held == null
func paintable() -> bool: return vo != null and vo._st == "hra"
func painted(_q: Hrac) -> void: vo.vyber(self)
func use(_q: Hrac) -> void: vo.vyber(self)
func vodit() -> Dictionary: return {"v": self, "u": "pouzit", "tx": "vybrat"}
func tick(_dt: float) -> void: _n.scale = Vector3.ONE * maxf(.01, _k * float(VolbaCesty.CO[p.i][1])); _n.rotation.y = t * .9; _n.position.y = 1.55 + sin(t * 1.8) * .08
