class_name Vodic
extends Node
## Vodítko: hra ví, který krok je právě na řadě, a když hráč chvíli tápe, Jiskra k němu doletí a ukáže čím na to (barva, tlačítko).
## Pořadí kroků je v KROKY (příznaky věcí tak, jak se úroveň prochází), co s věcí udělat, pozná _krok() podle jejího druhu.
const KROKY := {
	"u11": ["d1", "zajic", "most", "boss"], "u12": ["n1", "n2", "mel", "@bedna", "?had", "had", "n3", "kosa", "mu1", "mu2", "mu3"], "u13": ["bab", "dl", "jezi", "boss", "volna", "svicky"],
	"u21": ["zaba", "gz", "st", "k1", "k2", "k3", "sbor21"], "u22": ["d1", "mys", "kal", "@vor", "vlak", "jizda", "skat", "gz", "skor"], "u23": ["mel", "zab", "zb", "had", "boss", "zahrano", "kam1"],
	"u31": ["pm", "so", "op", "nora", "lampy"], "u32": ["k1", "k2", "k3", "ob", "boss"], "u33": ["o1", "o2", "o3", "pm", "had", "rak", "boss", "duha"],
	"u41": ["?sn", "ledsn", "sn", "o1", "med", "ohrivarna"], "u42": ["d1", "brus", "jez", "st", "g1", "g3", "g2", "vel", "plavba", "stavba"], "u43": ["o1", "o2", "?pr", "kou", "pr", "boss", "taje", "kam2"],
	"u51": ["hon", "v1", "?had", "cap", "had", "z1", "z2", "z3", "hrad", "vzpo"], "u52": ["gz", "p", "kuk", "st", "ob", "noc1", "@hodiny", "volba"], "u53": ["kal1", "kal2", "mel", "dl", "ko", "p1", "boss", "ruce", "ne0", "ne1"],
	"u61": ["te0", "te1"], "u62": []}
## "?id" = promluvit s postavou id, "@" = krok bez příznaku. NEPOVINNE: kdo je minul a je blíž k dalšímu kroku, tomu se už nepřipomínají.
const NEPOVINNE := {"u21": ["zaba"], "u22": ["mys"]}
const DAL := 7.0              # blíž než tolik metrů letí Jiskra rovnou k věci, jinak letí kus před hráčem
var L: Level
var cil := {}                 # co se právě ukazuje: v = věc, b = barva, u = tlačítko, tx = slovo, kam = kam věc patří, o = posun
var kde: Variant = null       # místo, nad kterým má být Jiskra
var _id := ""                 # krok, který je na řadě
var _kl := ""                 # klíč posledního cíle, podle něj se pozná postup
var _cek := 0.0
var _sviti := 0.0             # jak dlouho se ještě ukazuje
var _nit := false             # ukazoval se už v tomhle kroku? Pak další kousek ukáže brzy.
var _rek := {}                # krok → kolikrát už k němu Jiskra něco řekla
var _rek_t := -99.0
var _om := Vector3.ZERO
var _bl := 1e9                # nejkratší vzdálenost k cíli, blížení je také postup
var _pole := {}               # buňka → vzdálenost k cíli
var _pc: Variant = null
var _tk := 0.0
var _jis := 0.0
var _byl := {}                # příznaky, které už jednou platily: krok je hotový, i když se deska zase zvedne
func _init(l: Level) -> void: L = l; L.priznak.connect(func(k: String): _byl[k] = true)
## Za jak dlouho se Jiskra ozve sama.
func _mez() -> float:
	if _nit: return Hra.diff(4.0, 12.0, 40.0)
	return 9.0 if Game.diff == 0 and L.hraci.any(func(h): return h.um < 0) else Hra.diff(15.0, 30.0, 75.0)
func _klid() -> bool:
	return L.talking or L.finished or L._sc > 0 or L.player == null or L.player.dead or L.enemies.any(func(e): return is_instance_valid(e) and e is Boss and e.active and not e.dead) or _veci().any(func(q): return (q is Vlak or q is Hon) and q.bezi)
func _process(dt: float) -> void:
	if not L.ready_ or L.player == null: return
	_tk -= dt; if _sviti > 0.0 and not (cil.has("v") and is_instance_valid(cil.v) and cil.v is Boss): _let(dt)
	if _boj(dt): return
	if _klid(): zhasni(); _cek = minf(_cek, _mez() * .5); return
	_cek += dt; if _tk > 0.0: return
	_tk = .25; var c := krok(); var k := "%s/%s/%s/%s" % [_id, c.v.get_instance_id() if c.has("v") else 0, c.get("b", ""), c.get("u", "")]
	if k != _kl:
		if Game.args.has("vod"): print("VOD ", _id, " ", c.v.get_script().get_global_name() if c.has("v") else "-", " ", c.v.global_position.snappedf(.1) if c.has("v") else "", " b=", c.get("b", ""), " u=", c.get("u", ""), " ", c.get("tx", ""))
		var st := _kl.get_slice("/", 0) == _id; _kl = k; _cek = 0.0; _bl = 1e9; _nit = _nit and st and Game.diff < 2; zhasni()
	cil = c; if not c.has("v"): return
	if c.v is Hricka and misto().distance_to(_om) > 1.2: _om = misto(); _cek = 0.0      # hra běží a hráči se v ní daří
	var d := L.player.global_position.distance_to(misto()); if d < _bl - 3.0: _bl = d; if _sviti <= 0.0: _cek = 0.0
	if (_cek > _mez() or Game.args.has("vodic")) and _sviti <= 0.0: ukaz()
# ---------------------------------------------------------------- souboj
var _hp := -1
var _bez := 0.0
## Při souboji Jiskra ukáže slabou chvíli bosse (čím a jakou barvou), věc, kterou po něm hodit, nebo bublinu k odpálení. Když se dlouho nedaří, zopakuje radu.
func _boj(dt: float) -> bool:
	var b: Boss = null; for e in L.enemies: if is_instance_valid(e) and e is Boss and e.active and not e.dead: b = e
	var kon: bool = _veci().any(func(q): return q is Konec and q.bezi)
	if b == null and not kon: return false
	if L.talking or L._sc > 0: zhasni(); _bez = 0.0; return true
	var hp := b.hp if b else L.enemies.filter(func(e): return is_instance_valid(e) and not e.dead).size(); if hp != _hp: _hp = hp; _bez = 0.0
	_bez += dt; if _bez > Hra.diff(20.0, 32.0, 70.0) and L.ticho() and L.hint != "": _bez = 0.0; L.jiskra_say(L.hint)
	if _tk > 0.0: return true
	_tk = .1; cil = {} if Game.diff == 2 else _slabina(b) if b else _nitky(); if cil.is_empty(): zhasni(); return true
	_sviti = 1.0; kde = misto() + Vector3.UP * (float(b.height) + .5 if cil.v == b else 1.5); return true
func _nitky() -> Dictionary:
	for e in L.enemies: if is_instance_valid(e) and e is RukaBoj and not e.dead and e.st == "zasek": return {"v": e, "u": "stetec", "tx": "přetrhnout nitky"}
	return {}
func _slabina(b: Boss) -> Dictionary:
	var h := L.player; var c: String = b.want if b is BossKankal and b.faze() < 2 else ("b" if b.faze() == 2 and Game.diff > 0 else "o") if b is BossKral else ""
	if c != "":
		if b is BossKral and c == "b": return {"v": b, "b": "b", "u": "stetec", "tx": "vzít modrou"} if b.weak > 0.0 else {}
		var r := _obarvi_b(b, c); return r if b.weak > 0.0 or r.v != b and Game.diff == 0 else {}
	if b.weak > 0.0: return {"v": b, "u": "stetec", "tx": "teď!"}
	if b is BossDrak:
		if h.held and h.held.key == "krystal": return {"v": b, "u": "pouzit", "tx": "hodit"}
		var r: Nosit = null; for q in b._cr: if is_instance_valid(q) and q.enabled and not q.used and (r == null or q.global_position.distance_to(h.global_position) < r.global_position.distance_to(h.global_position)): r = q
		return {"v": r, "u": "pouzit", "tx": "vzít krystal"} if r else {}
	if b is BossVodnik and is_instance_valid(b._bub) and not b._bub.back and b._bub.global_position.distance_to(h.global_position) < 4.5: return {"v": b._bub, "u": "stetec", "tx": "odpálit"}
	return {}
func _obarvi_b(b: Boss, c: String) -> Dictionary:
	var h := _ma(c); if h: return {"v": b, "b": c, "u": "stetec" if h.color == c else "paleta", "tx": "teď!" if h.color == c else "vybrat barvu"}
	for q in _comps(c): if _ma(q) == null: var z := _zdroj(q, b); if z: return {"v": z, "b": q, "u": "stetec", "tx": "nabrat barvu"}
	return {"v": b, "b": c, "u": "stetec", "tx": "teď!"}
func misto() -> Vector3: return cil.v.global_position + cil.get("o", Vector3.ZERO)
func zhasni() -> void: _sviti = 0.0; kde = null
## Jiskra poletí k cíli, řekne radu a nad věcí se objeví, čím na to.
func ukaz(hned := false) -> void:
	if cil.is_empty() or _klid(): return
	_cek = 0.0; _nit = true; _sviti = 14.0 if Game.diff < 2 or hned else 7.0; _zmer(); _let(0.0)
	if hned or L.time - _rek_t > 22.0 and L.ticho(): _rekni()
func _rekni() -> void:
	_rek_t = L.time; var s := _vety(); var n: int = _rek.get(_id, 0); _rek[_id] = n + 1; L.jiskra_say(s[n % s.size()])
func _vety() -> Array:
	var s := []; if _id != "":
		for q in _veci(): if q is Napoveda and _id in q.p.get("nez", "").replace("|", "&").split("&") and (not q.p.has("kdyz") or q.on()) and not q.on("nez") and not q.p.veta in s: s.append(q.p.veta)
		if cil.v is Npc and cil.v.ceka: s = ["dok_rada"]
		if cil.v is Hricka and cil.v.rec != "": s = [cil.v.rec]
	if s.is_empty() and L.hint != "" and (L.hint_nez == "" or not L.cond(L.hint_nez)) and misto().distance_to(L.player.global_position) < 9.0: s.append(L.hint)
	if cil.has("cb"): s.append("barva_" + cil.cb)
	return s if s else ["jiskra_dal"]
# ---------------------------------------------------------------- který krok je na řadě
func _veci() -> Array: return L.things.filter(func(q): return is_instance_valid(q))
func _vec(id: String) -> Vec:
	for q in _veci(): if is_instance_valid(q) and q.id == id: return q
	return null
func krok() -> Dictionary:
	_id = ""; var h := L.player; var x := L.postup(h.global_position)
	for k: String in L.kroky():
		if L.get_flag(k) and not jen_stoji(k) and not nedosel(k): continue
		if _byl.has(k) and not jen_stoji(k) and not nedosel(k): var w := _vec(k); if not w is Deska or x > L.postup(w.global_position) + 4.0: continue
		if k.begins_with("?"):
			var n := _vec(k.substr(1)) as Npc; if n == null or not n.visible or n._said or n.done: continue
			_id = k; return {"v": n, "u": "pouzit", "tx": "mluvit"}
		if k == "@hodiny":
			var c := _hodiny(h); if c == null: continue
			_id = k; return {"v": c, "u": "stetec", "tx": "přepnout"}
		if k == "g3" and Game.diff == 0 or k in NEPOVINNE.get(L.id, []) and _minul(k, h): continue
		if k == "@vor":
			var vo := _vec("vor"); if vo == null or h.global_position.x > 53.4: continue      # už je za vodou
			_id = k; return {"v": vo, "tx": "nastoupit"}
		if k == "@bedna":
			if h.global_position.x > 54.5: continue      # už je za vodou
			var b := _bedna(Vector3(52.5, 5, 5.5)); if b == null: continue
			_id = k; return {"v": b, "u": "tlac", "tx": "tlačit do vody", "kam": Vector3(51.5, 5, 5.5)}
		if k == "svicky":
			if not L.get_flag("volna"): continue
			var r: SvickaNaDort = null; for q in _veci(): if q is SvickaNaDort and not q.hori and (r == null or q.global_position.distance_to(h.global_position) < r.global_position.distance_to(h.global_position)): r = q
			if r: _id = k; return {"v": r, "u": "stetec", "tx": "zapálit"}
			continue
		if k == "boss": _id = k; for e in L.enemies: if is_instance_valid(e) and e is Boss: return {"v": e}
		var v := _vec(k); if v == null or not v.visible and not v is Npc: continue
		if not L.volno and k != "volna" and L.postup(v.global_position) < x - 18.0: continue      # tudy už prošel jinak
		_id = k; var r := _krok(v, h); if r.is_empty(): _id = ""; continue
		return r
	for q in _veci(): if q is Cil: return {"v": q}
	return {}
## Kalamář je hotový, až když je hráč po nakreslené cestě na druhé straně (příznak <id>_pres), ne hned po namočení.
func nedosel(k: String) -> bool: var v := _vec(k) as Kalamar; return v != null and v.p.has("naznak") and not L.get_flag(k + "_pres")
## Deska je dole jen proto, že na ní dítě stojí. Sám hráč na ní musí nechat obrys.
func jen_stoji(k: String) -> bool:
	var v := _vec(k) as Deska; return v != null and not Game.spoluprace() and not v.p.get("jen_bedna", false) and v.u_mne(L.player, .72, .5) and _veci().any(func(o): return o is Obrys and o.global_position.distance_to(v.global_position) < 9.0) and not _veci().any(func(o): return o is Obrys and o.stopa().distance_to(v.global_position) < .85)
## Nepovinný krok už je za hráčem a další je blíž.
func _minul(k: String, h: Hrac) -> bool:
	var v := _vec(k); if v == null or h.global_position.x < v.global_position.x + 1.5: return false
	var a: Array = L.kroky(); for i in range(a.find(k) + 1, a.size()): var w := _vec(a[i]); if w and not L.get_flag(a[i]): return w.global_position.distance_to(h.global_position) < v.global_position.distance_to(h.global_position) + 2.0
	return true
## Hodiny, které je potřeba přepnout, aby se objevila nejbližší chybějící dlaždice před hráčem.
func _hodiny(h: Hrac) -> Hodiny:
	var x := h.global_position.x; var d: Dlazdice = null
	for q in _veci(): if q is Dlazdice and str(q.p.get("kdyz", "")).trim_prefix("!") == "noc" and q.global_position.x > x - .5 and q.global_position.x < x + 9.0 and (d == null or q.global_position.x < d.global_position.x): d = q
	if d == null or L.cond(d.p.kdyz): return null
	var r: Hodiny = null; for q in _veci(): if q is Hodiny and q.on() and q.global_position.distance_to(h.global_position) < (9.0 if r == null else r.global_position.distance_to(h.global_position)): r = q
	return r
func _comps(c: String) -> Array: return Game.Z_CEHO.get(c, [c]) if c != "" else []
func _ma(c: String) -> Hrac:
	if L.player.ma(c): return L.player
	for h in L.pesi(): if h.ma(c): return h
	return null
func _drzi(f: Callable) -> bool: return L.hraci.any(func(h): return h.held != null and f.call(h.held))
func _bedna(q: Vector3) -> Bedna:
	var r: Bedna = null; for b in _veci(): if b is Bedna and b.global_position.distance_to(q) < (14.0 if r == null else r.global_position.distance_to(q)): r = b
	return r
## Jak věc v obarvit na c. bar = barva, kterou už má.
func _obarvi(v: Vec, c: String, bar := "") -> Dictionary:
	var cc := _comps(c); var bc := _comps(bar); for q in bc: if not q in cc: return {"v": v, "b": q, "u": "stetec", "tx": "vzít barvu"}
	var mi := cc.filter(func(q): return not q in bc); if mi.is_empty(): return {"v": v}
	var m: String = c if mi.size() > 1 and not L.player.spolu() else mi[0]; var h := _ma(m)
	if h: return {"v": v, "b": m, "u": "stetec", "tx": "vybarvit", "cb": c} if h.color == m else {"v": v, "b": m, "u": "paleta", "tx": "vybrat barvu", "cb": c}
	for q in _comps(m): if _ma(q) == null: var z := _zdroj(q, v); if z: return {"v": z, "b": q, "u": "stetec", "tx": "nabrat barvu", "cb": c}
	return {"v": v, "b": m, "u": "stetec", "tx": "vybarvit", "cb": c}
## Nejbližší místo, kde se dá barva c nabrat: kalíšek, kapka, od čtvrté kapitoly i přemalovaná věc.
func _zdroj(c: String, v: Node3D) -> Vec:
	var r: Vec = null; var d := 45.0
	for q in _veci():
		if not is_instance_valid(q) or q == v or not q.enabled or not q.visible: continue
		var ok: bool = (q is Kalisek or q is BarvaKapka) and q.p.barva == c or L.world >= 3 and q is Nacrt and c in _comps(q.bar) and q.bar != q.p.barva
		if ok and q.global_position.distance_to(v.global_position) < d: d = q.global_position.distance_to(v.global_position); r = q
	return r
func _nes(kl: String, do_: Vec) -> Dictionary:
	if _drzi(func(q): return q.key == kl): return {"v": do_, "u": "pouzit", "tx": "dát sem"}
	for q in _veci(): if q is Nosit and q.key == kl and not q.used and q.visible and q.enabled:
		if q is Obruc: return {"v": q, "u": "tlac", "tx": "kutálet", "kam": do_.global_position}
		return {"v": q, "u": "pouzit", "tx": "vzít"}
	return {"v": do_}
func _krok(v: Vec, h: Hrac) -> Dictionary:
	if v is Nacrt: return _obarvi(v, v.p.barva, v.bar)
	if v is Brana:
		if v.p.has("barva"): return _obarvi(v, v.p.barva)
		if v.p.get("druh", "") == "led":      # led taví oranžová bedna
			var b := _bedna(v.global_position); if b == null: return {"v": v}
			return _obarvi(b, "o", b.bar) if b.bar != "o" else {"v": b, "u": "tlac", "tx": "tlačit", "kam": v.global_position}
	if v is Sokl: return _nes(v.p.chce, v)
	if v is Slovo: return {"v": v, "u": "stetec", "tx": "srazit"} if v.p.get("srazit", false) else _nes(v.klic(), v)
	if v is Deska:
		if not v.p.get("jen_bedna", false):
			for o in _veci(): if o is Obrys and o.global_position.distance_to(v.global_position) < 9.0: return {"v": v, "tx": "stoupnout si"} if o._h else {"v": o, "u": "pouzit", "tx": "obkreslit"}
		var b := _bedna(v.global_position); return {"v": b, "u": "tlac", "tx": "tlačit", "kam": v.global_position} if b else {"v": v}
	if v is Krystal: return _paprsek(v)
	if v is Npc: return _npc(v)
	if v is Melodie and (v.done or v.playing): return {"v": v}
	if v is Melodie: return {"v": v.bells[v.seq()[v.i]], "u": "stetec", "tx": "zahrát"} if Game.diff < 2 and v.bells.has(v.seq()[v.i]) and not v.p.get("_prvni", true) else {"v": v, "u": "pouzit", "tx": "přehrát melodii"}
	if v is Policko:
		if v.one(): return {"v": v, "o": v._sip.position * Vector3(1, 0, 1) if v._sip and v.cnt == 0 else Vector3(1.5, 0, 1.5)}
		var r := Vector3(1, 0, 1); var d := 1e9; for k in v.tiles: if not v.tiles[k][1]: var q := Vector3(k.x, 0, k.y); var e := (v.global_position + q).distance_to(h.global_position); if e < d: d = e; r = q
		return {"v": v, "o": r}
	if v is DvereLez: return {"v": v, "o": Vector3(0, 0, float(v.p.sir) * (1.0 if v.p.ok else -1.0)), "tx": "tudy"}
	if v is Kalamar:
		if not v._zb.is_empty(): var n: Array = v.p.naznak[-1] if v.p.has("naznak") else [v.global_position.x, 0.0, v.global_position.z]; return {"v": v, "tx": "po čárkách", "o": Vector3(n[0] - v.global_position.x, 0, n[-1] - v.global_position.z)}
		return {"v": v, "u": "pouzit", "tx": "namočit štětec"}
	if v is Visici: return {"v": v, "u": "stetec", "tx": "přestřihnout"}
	if v is Stopky: return {"v": v, "u": "stetec", "tx": "zazvonit"}
	if v is Konec: return {}
	return v.vodit() if v.has_method("vodit") else {"v": v}
func _npc(v: Npc) -> Dictionary:
	if v.ceka: return {"v": v, "u": "pouzit", "tx": "mluvit"}
	if v.hraje: var w := _vec(v.p.hra); if w: return _krok(w, L.player)
	if v.p.has("az") and not v.on("az"):
		for a in str(v.p.az).split("&"): if not L.get_flag(a): var w := _vec(a); if w and w != v: return _krok(w, L.player)
		if v.p.az == "venku": var b := _bedna(v.global_position); if b: return {"v": b, "u": "pouzit", "tx": "chytit a táhnout"}
		for q in _veci(): if q is KVybarveni and q.bar == "": for c in q.p.barvy: if not L.get_flag("%s_%s" % [q.p.sada, c]): return _obarvi(q, c)
	if v.p.has("chce") and not v.done and (v._said or not v.p.has("reci") or v.p.get("samo", false)): return _nes(v.p.chce, v)
	if v.p.has("barva") and v._said: return _obarvi(v, v.p.barva)
	if v.paintable() and (v.p.get("strih", false) or v.nit != null and not v.ceka and not v.p.has("chce")): return {"v": v, "u": "stetec", "tx": "přestřihnout nitky"}
	return {"v": v, "u": "pouzit", "tx": "mluvit"}
## Paprsek: která zrcadla ještě nemají barvu, jinak které se má otočit.
func _paprsek(v: Krystal) -> Dictionary:
	var z := []; for q in _veci(): if q is Zrcadlo and q.global_position.distance_to(v.global_position) < 10.0: z.append(q)
	if z.is_empty(): return {"v": v}
	if v.p.has("barva"):
		var ch := _comps(v.p.barva).duplicate(); for q in z: ch.erase(q.bar)
		for q in z: if q.bar != "" and not q.bar in _comps(v.p.barva): return {"v": q, "b": q.bar, "u": "stetec", "tx": "vzít barvu"}
		if ch: for q in z: if q.bar == "": return _obarvi(q, ch[0])
	return {"v": z[0], "u": "pouzit", "tx": "otočit"}
# ---------------------------------------------------------------- cesta a let
const S4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
static func _bu(q: Vector3) -> Vector2i: return Vector2i(floori(q.x), floori(q.z))
## Vzdálenosti buněk k cíli. Přes díru a výš než na krok je to dál, cesta tak vede po zemi, kde to jde.
func _zmer() -> void:
	var g := _bu(misto()); if _pc is Vector2i and _pc == g: return
	_pc = g; _pole = {g: 0}; var f := [[g]]; var i := 0; var p := _bu(L.player.global_position)
	while i < f.size():
		for c: Vector2i in f[i]:
			if _pole[c] != i: continue
			if c == p: return
			for o: Vector2i in S4:
				var n := c + o; var zem: bool = L.ter.cells.has(n); if not zem and not L.ter.holes.has(n): continue
				var w := i + (1 if zem else 4); if zem and L.ter.cells.has(c) and absf(L.ter.cells[n][0] - L.ter.cells[c][0]) > 1.4: w += 4
				if _pole.get(n, 1 << 30) <= w: continue
				_pole[n] = w; while f.size() <= w: f.append([])
				f[w].append(n)
		i += 1
## Místo na cestě k cíli, asi pět kroků před hráčem.
func _pred() -> Vector3:
	var c := _bu(L.player.global_position); if not _pole.has(c): return misto()
	for i in 5:
		var b := c; for o: Vector2i in S4: if _pole.get(c + o, 1 << 30) < _pole.get(b, 1 << 30): b = c + o
		if b == c: break
		c = b
	return Vector3(c.x + .5, L.base_y(c.x + .5, c.y + .5), c.y + .5)
func blizko() -> bool: return is_instance_valid(cil.v) and (cil.v is Boss or cil.v is Strela or cil.v is RukaBoj or L.player.global_position.distance_to(misto()) < DAL)
func _let(dt: float) -> void:
	_sviti -= dt; if _sviti <= 0.0 or not cil.has("v") or not is_instance_valid(cil.v): zhasni(); return
	var q := misto() if blizko() else _pred()
	if blizko() and cil.has("kam") and fmod(L.time, 4.0) > 2.0: q = cil.kam; q.y = misto().y      # u bedny ukazuje střídavě bednu a místo, kam patří
	kde = q + Vector3.UP * (.7 if cil.has("o") and blizko() else 1.7); _jis -= dt      # místo na zemi se ukazuje těsně nad ním
	if _jis <= 0.0: _jis = .22; Fx.burst(L, L.jiskra.global_position, Color(1, .9, .45), 2, "hvezda", 1.2, .12)
