class_name Lekce
extends Vec
## Jedna lekce výuky v lese. Začne, když platí kdyz a někdo je v kruhu kde = [x, z, poloměr]. Trvá, dokud si dítě věc samo nezkusí. Najednou běží jen jedna.
## veta = co Jiskra řekne (spolu = věta pro víc hráčů), akce = tlačítka ve štítku dole, tx = slovo ve štítku, kroky = co předvádí nakreslená postavička, je = podmínka splnění, po = předchozí lekce.
var hotovo := false
var bezi := false
var _pv: Predvadec
var _rek := 0                 # kolikrát už zaznělo, co se má zkusit
var _rt := 0.0
func na_rade() -> bool: return not hotovo and on("kdyz") and L.hraci.any(func(h): return not h.dead and Vector2(h.global_position.x - p.kde[0], h.global_position.z - p.kde[1]).length() < p.kde[2]) and not L.things.any(func(q): return q is Lekce and q != self and q.bezi)
func setup() -> void: hotovo = L.get_flag(id)
func tick(dt: float) -> void:
	if hotovo or not L.ready_ or L.talking or L.finished: return
	if (bezi or on("kdyz")) and p.je.call(): _splneno(); return
	var o := na_rade(); if o != bezi: bezi = o; L.hud.lekce(self if o else null)
	if not o: return
	_rt -= dt
	if _rt <= 0.0 and _rek < 4 and L.volno_na_radu(): rekni()
	if p.has("kroky") and not Game.args.has("bot"):
		if _pv == null: _pv = Predvadec.new(L, p.kroky); L.add_child(_pv)
		_pv.hraj()
func veta() -> String: return p.spolu if p.has("spolu") and Game.spoluprace() else p.veta
func rekni() -> void: _rek += 1; _rt = 15.0; L.jiskra_say(veta())
func akce() -> Array: return p.get("akce_spolu", p.akce) if Game.spoluprace() else p.akce
func _splneno() -> void:
	var byla := bezi or _rek > 0; hotovo = true; bezi = false; L.hud.lekce(null, byla); flag(); if is_instance_valid(_pv): _pv.skonci()
	if byla: Zvuk.play("spravne", 1.1, -4); for h in L.hraci: if not h.dead: L.burst(h.global_position + Vector3.UP * 1.4, Color(1, .85, .3), 14, "hvezda")
