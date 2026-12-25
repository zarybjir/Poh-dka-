class_name Melodie
extends Vec
## Zopakuj melodii. tony = [[lehká],[střední],[těžká]], zvonky se hledají podle skupina. Vystavený dirigent přehraje ukázku.
var bells := {}
var i := 0
var done := false
var playing := false
var _wait := 0.0
func setup() -> void: m = model(p.get("model", "sova"), true); reach = .4; solid(Vector3(.6, .9, .6), Vector3(0, .45, 0))
## Délka se během úrovně nemění, i když hráč v pauze změní obtížnost (zvonků je pevný počet).
var _d := Game.diff
func seq() -> Array: return p.tony[_d]
func can_use(_q: Hrac) -> bool: return not done and not playing
func use(_q: Hrac) -> void: show_seq()
func link() -> void:
	for q in L.things: if q is Zvonek and q.p.get("skupina", "") == p.get("skupina", ""): bells[q.p.ton] = q; q.mel = self
func show_seq() -> void:
	if playing or done: return
	playing = true; i = 0; await get_tree().create_timer(.4, false).timeout
	for n in seq():
		if not is_inside_tree(): return
		if bells.has(n): bells[n].ring(false)
		pop(1.1); await get_tree().create_timer(Hra.diff(.75, .55, .42), false).timeout
	playing = false; _wait = 0
func rung(n: int) -> void:
	if done or playing: return
	if i == 0 and n != seq()[0]: return            # dokud melodie nezačala, může si na zvonky zahrát kdokoli
	if n == seq()[i]:
		i += 1
		if i == seq().size(): done = true; await get_tree().create_timer(.4, false).timeout; Zvuk.play("vyreseno"); flag(); L.fountain(global_position + Vector3.UP)
	else: i = 0; Zvuk.play("spatna_barva"); L.wrong(self); await get_tree().create_timer(.7, false).timeout; if not playing: show_seq()
func tick(dt: float) -> void:
	if done: return
	if near(5.5, 3.0): _wait += dt; if _wait > 14.0 or (_wait > .5 and p.get("_prvni", true)): p._prvni = false; _wait = 0; if i == 0: show_seq()
