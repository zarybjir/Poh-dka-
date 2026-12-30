class_name Hrnek
extends Vec
## Hrneček s pokličkou. V Skorapky se schovává hlas pod jednou z pokliček, v Ukolebavka hraje jako zvonek.
var sk: Skorapky
var i := 0
var sviti := false
var _o := 0.0
var _py := 0.0
func setup() -> void: i = p.get("i", 0); reach = .55; m = model("hrnicek", true); m.scale = Vector3.ONE * .30; m.rotation.y = -.785; m.position.y = .18; _py = part("poklicka").position.y; Mats.glow(part("svetlo"), -.35)
func paintable() -> bool: return sk != null and sk._st == "vyber"
func painted(_q: Hrac) -> void: sk.vyber(self)
func vodit() -> Dictionary: return {"v": self, "u": "stetec", "tx": "mávnout"}
func otevri(o: bool) -> void: var w := create_tween(); w.tween_property(self, "_o", 1.0 if o else 0.0, .25).set_trans(Tween.TRANS_BACK if o else Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
func tick(_dt: float) -> void:
	var k := part("poklicka"); var b := .10 * (.5 + .5 * sin(t * 9.0)) if sviti else 0.0; k.position.y = _py + _o * 2.6 + b * 2.0; k.rotation = Vector3(-_o * .8 + b * .8, 0, 0); Mats.glow(part("svetlo"), .5 if sviti or _o > .4 else -.35)
