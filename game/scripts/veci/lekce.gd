class_name Lekce
extends Vec
## Jedna lekce Prvních kroků. Začne, když je na řadě a někdo dojde mezi zac a kon (osa x). Trvá, dokud si dítě věc samo nezkusí.
## veta = co Jiskra řekne (spolu = věta pro víc hráčů), akce = tlačítka ve štítku dole, tx = slovo ve štítku, kroky = co předvádí nakreslená postavička, je = podmínka splnění, po = předchozí lekce.
var hotovo := false
var bezi := false
var _pv: Predvadec
var _rek := 0                 # kolikrát už zaznělo, co se má zkusit
var _rt := 0.0
func na_rade() -> bool: return not hotovo and on("kdyz") and L.hraci.any(func(h): return not h.dead and h.global_position.x > p.zac and h.global_position.x < p.kon)
func tick(dt: float) -> void:
	if hotovo or not L.ready_ or L.talking or L.finished: return
	if (bezi or on("kdyz")) and p.je.call(): _splneno(); return
	var o := na_rade(); if o != bezi: bezi = o; L.hud.lekce(self if o else null)
	if not o: return
	_rt -= dt
	if _rt <= 0.0 and _rek < 4 and L.ticho(): rekni()
	if p.has("kroky") and not Game.args.has("bot"):
		if _pv == null: _pv = Predvadec.new(L, p.kroky); L.add_child(_pv)
		_pv.hraj()
func veta() -> String: return p.spolu if p.has("spolu") and L.hraci.size() > 1 else p.veta
func rekni() -> void: _rek += 1; _rt = 15.0; L.jiskra_say(veta())
func akce() -> Array: return p.get("akce_spolu", p.akce) if L.hraci.size() > 1 else p.akce
func _splneno() -> void:
	var byla := bezi or _rek > 0; hotovo = true; bezi = false; L.hud.lekce(null, byla); flag(); if is_instance_valid(_pv): _pv.skonci()
	if byla: Zvuk.play("spravne", 1.1, -4); for h in L.hraci: if not h.dead: L.burst(h.global_position + Vector3.UP * 1.4, Color(1, .85, .3), 14, "hvezda")
