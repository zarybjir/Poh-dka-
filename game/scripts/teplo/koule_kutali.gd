class_name KouleKutali
extends Vec
## Sněhová koule, která kutálením roste. Tlačí se tělem i štětcem. Když je dost velká a dojede do kruhu, vyskočí na sněhuláka.
var r := .34
var v := Vector3.ZERO
var cil := 1.0             # poloměr, který je potřeba
var hotova := false
var _pr := Vector3.ZERO
var _b: AnimatableBody3D
var s: StavbaSnehulaka
func setup() -> void: reach = .5; m = Node3D.new(); add_child(m); var q := Mats.model("koule_snih", true); m.add_child(q); q.scale = Vector3.ONE / .6; q.position.y = -1.0; _vel()
func _vel() -> void: m.scale = Vector3.ONE * r; m.position.y = r * .95
func dost() -> bool: return r >= cil - .02
func paintable() -> bool: return not hotova
func painted(h: Hrac) -> void: v += h.dir * Vector3(1, 0, 1) * 5.2; Zvuk.play("krok_snih", .7)
func vodit() -> Dictionary: return {"v": self, "u": "tlac", "tx": "kutálet", "kam": s.global_position} if dost() else {"v": self, "u": "tlac", "tx": "kutálet"}
func tick(dt: float) -> void:
	if hotova: return
	for h in L.pesi():
		var d := (global_position - h.global_position) * Vector3(1, 0, 1); var l := d.length(); if absf(h.global_position.y - global_position.y) > 1.2 or l > r + .42: continue
		var n := d / maxf(l, .01); var sm := Vector3(h.velocity.x, 0, h.velocity.z); var tl := maxf(0.0, sm.dot(n)); v = v.lerp(n * maxf(tl * 1.08, .4) + sm * .25, .35)
		if l < r + .20: h.global_position -= n * (r + .20 - l) * .5      # koule dítě nepustí skrz sebe
	if dost() and s: var k := (s.global_position - global_position) * Vector3(1, 0, 1); if k.length() < 2.6: v += k.normalized() * dt * 9.0      # kruh si ji přitáhne
	v = v.limit_length(6.0); if v.length() < .05: return
	var q := global_position + v * dt; var st := (q - s.stred) * Vector3(1, 0, 1); if st.length() > s.okraj - r: q = s.stred + st.limit_length(s.okraj - r) + Vector3(0, q.y - s.stred.y, 0); v = v.bounce(-st.normalized()) * .35
	var o := (q - global_position).length(); global_position = q; m.rotate(Vector3.UP.cross(v).normalized(), o / maxf(r, .1)); if not dost(): r = minf(cil, r + o * .062 * Hra.diff(1.5, 1.15, 1.0)); _vel(); if dost(): L.burst(q + Vector3.UP, Color(1, .95, .7), 18, "hvezda"); Zvuk.play("spravne"); s.velka()
	v = v.move_toward(Vector3.ZERO, dt * 2.6)
	if dost() and ((s.global_position - global_position) * Vector3(1, 0, 1)).length() < .8: hotova = true; s.prijmi(self)
