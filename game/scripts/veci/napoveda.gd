class_name Napoveda
extends Vec
## Místo, kde Jiskra něco poradí. veta = id, r = poloměr, od/do obtížnost, kdyz.
var said := false
func tick(_dt: float) -> void:
	if (not p.has("kdyz") or on()) and not (p.has("nez") and on("nez")) and near(p.get("r", 3.0), 3.0) and not L.things.any(func(q): return q is Lekce and q.bezi):      # do lekce se neplete
		L.rada(p.get("napoveda", p.veta), p.get("nez", ""))
		if not said and not p.get("tise", false) and pl().is_on_floor() and (p.get("hned", false) and not L.talking or L.volno_na_radu()): said = true; if Game.diff < 2 or p.get("vzdy", false): L.jiskra_say(p.veta)
