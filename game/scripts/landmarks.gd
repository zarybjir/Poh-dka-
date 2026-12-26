class_name Landmarks
## Pojmenovaná místa oblasti: popisky v krajině a jejich objevování ve volném letu.

const KIND := {stavba = "stavba", ctvrt = "městská část", peak = "vrchol", fall = "vodopád", place = "obec", water = "vodní plocha"}

static func collect(reg: Region) -> Array[Dictionary]:
	var o: Array[Dictionary] = []
	var used := {}
	var add := func(d: Dictionary, k: String, r: float, y: float) -> void:
		var n: String = d.name if d.get("name") is String else ""
		var x: float = d.get("x", d.center[0] if d.has("center") else 0.0)
		var z: float = d.get("z", d.center[1] if d.has("center") else 0.0)
		if n == "" or used.has(n) or maxf(absf(x), absf(z)) > 11400.0: return
		used[n] = true
		o.append({name = n, kind = k, p = Vector3(x, y if y > 0.0 else reg.surface(x, z), z), r = r, elev = int(d.get("elevation", 0)), vyska = int(d.get("vyska", 0))})
	for d: Dictionary in reg.meta.get("peaks", []): add.call(d, "stavba" if d.has("vyska") else "peak", 650.0, reg.up(float(d.y)) if float(d.get("y", 0.0)) > 0.0 else 0.0)
	for d: Dictionary in reg.meta.get("waterfalls", []): add.call(d, "fall", 500.0, 0.0)
	var pl: Array = reg.meta.get("places", []).filter(func(d: Dictionary) -> bool: return d.get("kind", "") in ["town", "village"])
	for d: Dictionary in pl.slice(0, 12): add.call(d, "ctvrt" if reg.city else "place", 700.0, 0.0)
	var wt: Array = reg.meta.get("water", []).filter(func(d: Dictionary) -> bool: return float(d.get("area", 0)) > 150000.0)
	for d: Dictionary in wt.slice(0, 8): add.call(d, "water", 900.0, 0.0)
	for d: Dictionary in reg.meta.get("bays", []).slice(0, 6): add.call(d, "water", 900.0, 0.0)
	return o

static func text(d: Dictionary) -> String:
	if d.vyska > 0: return "%s, výška %s m" % [d.name, Style.num(d.vyska)]
	return "%s, %s m n. m." % [d.name, Style.num(d.elev)] if d.kind == "peak" and d.elev > 0 else "%s, %s" % [d.name, KIND[d.kind]]
