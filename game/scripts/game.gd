extends Node
## Nastavení, uložený postup, ovládání, přechody mezi obrazovkami.
signal settings_changed
const SAVE := "user://postup.json"
const COLORS := {"r": Color("e8443a"), "b": Color("3a8fe0"), "y": Color("ffd23c"), "g": Color("5cbf4a"), "o": Color("ff8f2e"), "p": Color("a266d8"), "": Color("fff6e4")}
const MIX := {"by": "g", "yb": "g", "ry": "o", "yr": "o", "rb": "p", "br": "p"}
## Z čeho se míchá.
const Z_CEHO := {"g": ["b", "y"], "o": ["r", "y"], "p": ["r", "b"]}
const NAZEV := {"r": "červená", "b": "modrá", "y": "žlutá", "g": "zelená", "o": "oranžová", "p": "fialová"}
const SHAPE := {"r": "tvar_jablko", "b": "tvar_kapka", "y": "tvar_hvezda", "g": "tvar_list", "o": "tvar_plamen", "p": "tvar_oblacek"}
const WORLDS := ["les", "mlyn", "jeskyne", "led", "zamek"]
const WORLD_NAMES := ["Perníkový les", "Vodníkův mlýn", "Dračí jeskyně", "Ledové království", "Inkoustový zámek"]
const HATS := ["", "cep_papirova", "cep_kvetiny", "cep_muchomurka", "cep_kuchar", "cep_zajic", "cep_namornik", "cep_carodej", "cep_rytir", "cep_ledova", "cep_drak", "cep_koruna", "cep_duha"]
const HAT_COST := [0, 2, 5, 8, 11, 15, 19, 23, 27, 31, 35, 40, 45]
var set_ := {"obtiznost": 0, "hudba": .7, "zvuky": .9, "hlas": 1.0, "kvalita": 1, "pomoc_smer": true, "titulky": true, "vibrace": true, "cela_obrazovka": true, "aktualizace": true, "rozlozeni": {}, "ovladac": "", "sc": []}
var save := {"hrdina": "kubik", "cepice": "", "cepice2": {}, "stranky": [], "bonusy": [], "zapnuto": [], "honicka": 0, "hotovo": {}, "pismena": {}, "kapky": 0, "uvod": false, "zaver": false, "stripky": [], "preklepy": [], "volni": [], "vek": {}, "studny": [], "lito": {}, "kramek": false, "unos": [], "tajna": {}, "mapa": {}}
## Stupeň si volí každé dítě zvlášť: -1 = nejmenší … 2 = hrdina. Hádanky a nepřátelé se řídí nejvyšším z nich.
const STUPNE := ["Nejmenší", "Pohádka", "Dobrodružství", "Hrdina"]
const STUPNE_OD := ["od 3 let", "od 6 let", "od 8 let", "od 10 let"]
const STUPNE_CO := ["Srdíčka neubývají,\npostava skáče sama.", "Pět srdíček,\npád nic nestojí.", "Čtyři srdíčka,\npád jedno stojí.", "Tři srdíčka,\nnejtěžší hádanky."]
func stupen(h: String) -> int: return clampi(int(save.vek.get(h, set_.obtiznost)), -1, 2)
## Hraje s někým starším i někdo na stupni Nejmenší? Pak vede obraz starší hráč, malé dítě k němu nosí bublina a na nikoho se nečeká.
func s_malym() -> bool: return hraci.size() > 1 and hraci.any(func(q): return stupen(q.h) < 0) and hraci.any(func(q): return stupen(q.h) >= 0)
## Úkoly, na které jsou potřeba dva (dveře s deskami, těžká bedna, míchání barev plácnutím). S někým na stupni Nejmenší ve hře nejsou.
func spoluprace() -> bool: return hraci.size() > 1 and not hraci.any(func(q): return stupen(q.h) < 0)
var diff: int:
	get:
		var m := 0
		for q in hraci: m = maxi(m, stupen(q.h))
		return m
var test := false            # automatický běh: neukládá, bez zdržování
var args := {}
var mobil := false           # telefon nebo tablet: dotykové ovládání a úsporný obraz
var last_level := ""
var pad := true
## Kdo hraje: h = postava, d = ovládání (Vstup). Jeden hráč smí použít cokoli.
var hraci: Array = [{"h": "kubik", "d": "vse"}]
const DETI := ["kubik", "anicka", "lucinka"]
const JMENA := {"kubik": "Kubík", "anicka": "Anička", "lucinka": "Lucinka"}
const HRAC_C := [Color("ff8f2e"), Color("3a8fe0"), Color("e05fa8")]

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	test = args.has("bot") or args.has("snimek"); mobil = OS.has_feature("mobile") or args.has("mobil")
	if mobil: set_.kvalita = 0; pad = false; posledni = "dotyk"; get_tree().quit_on_go_back = false
	get_tree().auto_accept_quit = false
	load_all(); _inputs()
	hraci = [{"h": save.hrdina, "d": "vse" if test else jeden()}]
	for i in int(args.get("hraci", "1")) - 1: hraci.append({"h": DETI.filter(func(q): return not hraci.any(func(w): return w.h == q))[0], "d": "sim"})
	Input.joy_connection_changed.connect(_ovladac)
	if args.has("obtiznost"): set_.obtiznost = int(args.obtiznost)
	if args.has("veky"): var vk: PackedStringArray = args.veky.split(","); for i in mini(vk.size(), hraci.size()): save.vek[hraci[i].h] = int(vk[i])
	if args.has("unos"): save.unos = Array(args.unos.split(","))
	process_mode = Node.PROCESS_MODE_ALWAYS
## Měření spouštění: --casy vypisuje, co kolik trvalo.
var _cas0 := 0
func cas(co: String) -> void:
	if args.has("casy"): var n := Time.get_ticks_msec(); print("res://cas %6d ms  +%5d  %s" % [n, n - _cas0, co]); _cas0 = n
func _ready() -> void: cas("jádro"); apply_settings()
## Přizpůsobení rozlišení 3D obrazu: měří čas grafiky a drží ho pod 60 snímky za sekundu. Rozhraní zůstává ostré.
## Každá změna sama způsobí cuknutí (nové vyrovnávací paměti). Uprostřed úrovně se proto obraz jen zmenšuje, a to jen když hra opravdu nestíhá; zvětšuje se až mezi úrovněmi.
## Samotný čas grafiky nestačí: kapesní čip při malé zátěži zpomalí takt a čas vypadá delší, i když hra stíhá.
var _sc := 1.0
var _gt := 0.0
var _gn := 0
var _gs := 0.0
var _gd := 0.0
var _gmax := 0.0             # nejdelší průměr v úrovni; podle něj se obraz po ní zase zvětší
var zrcadlo := RID()
func _process(dt: float) -> void:
	if test: return
	if mobil: _mobil_tempo(dt); return
	if Hra.L == null or not is_instance_valid(Hra.L) or not Hra.L.ready_ or get_tree().paused: _gt = -3.0; _gn = 0; _gs = 0.0; _gd = 0.0; return      # po načtení se obraz ještě ustaluje
	_gt += dt; if _gt < 0.0 or dt > .2: return
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if g <= 0.0: return
	if zrcadlo.is_valid(): g += RenderingServer.viewport_get_measured_render_time_gpu(zrcadlo)      # odraz se kreslí zvlášť
	_gs += minf(g, 60.0); _gd += dt; _gn += 1
	if _gt < 3.0: return
	var a := _gs / _gn; var d := _gd / _gn * 1000.0; _gt = 0.0; _gs = 0.0; _gd = 0.0; _gn = 0; _gmax = maxf(_gmax, a)
	if a > 14.5 and d > 17.6 and _sc > .51: _gmax = 0.0; _scale(maxf(.5, _sc - (.2 if a > 22.0 else .1)))
## Volá se za papírem, než se ukáže další úroveň: když byla minulá v pohodě, obraz se zvětší.
func pred_urovni() -> void:
	if test or mobil: return
	var top: float = [.67, 1.0, 1.0][int(set_.kvalita)]; if _gmax > 0.0 and _gmax < 10.0 and _sc < top: _scale(minf(top, _sc + .1))
	_gmax = 0.0; _gt = -3.0
## Mobily neumějí spolehlivě změřit čas grafiky, proto se řídí počtem snímků. Rozlišení klesne po dvou slabých měřeních za sebou.
## Když to nepomůže, brzdí něco jiného: rozlišení se vrátí a zůstane.
var tempo := ""              # poslední měření, ukazuje se v přestávce
var _slabe := 0
var _pred_f := 0.0
var _pred_sc := 1.0
var _dost := false
func _mobil_tempo(dt: float) -> void:
	if Hra.L == null or not is_instance_valid(Hra.L) or not Hra.L.ready_: _gt = -4.0; _gn = 0; return      # po načtení se ještě připravují shadery
	if get_tree().paused or dt > .5: _gt = minf(_gt, -1.0); _gn = 0; return
	_gt += dt; if _gt < 0.0: return
	_gn += 1
	if _gt < 3.0: return
	var f := _gn / _gt; _gt = 0; _gn = 0; tempo = "%.0f snímků/s, obraz %.0f %%" % [f, _sc * 100.0]
	if _pred_f > 0.0:
		if f < _pred_f * 1.06: _dost = true; _scale(_pred_sc)
		_pred_f = 0.0; set_["sc"] = [int(set_.kvalita), _sc]      # příště se začne rovnou tady
	_slabe = _slabe + 1 if f < 50.0 else 0
	if _slabe >= 2 and not _dost and _sc > .45: _slabe = 0; _pred_f = f; _pred_sc = _sc; _scale(maxf(.45, _sc - (.14 if f < 32.0 else .08)))
## Klepnutí na obrazovku mimo tlačítka: krátce stiskne akci.
func tuk(a: String) -> void:
	Input.action_press(a); await get_tree().process_frame; await get_tree().process_frame; Input.action_release(a)
func _udalost(a: String) -> void:
	for je in [true, false]: var e := InputEventAction.new(); e.action = a; e.pressed = je; Input.parse_input_event(e); await get_tree().process_frame
## Uloží postup a skončí. Godot 4.7.1 na Windows při úklidu po 1-1 a titulku spadne (zkouška 28. 12. 2026), proto se tam proces po uložení ukončí rovnou.
func konec(kod := 0) -> void:
	store()
	if OS.get_name() == "Windows": OS.kill(OS.get_process_id())
	get_tree().quit(kod)
## Systémové gesto Zpět a odchod z aplikace.
func _notification(co: int) -> void:
	if co == NOTIFICATION_WM_CLOSE_REQUEST: konec(); return
	if co == NOTIFICATION_WM_GO_BACK_REQUEST: _udalost("pauza" if is_instance_valid(Hra.L) and Hra.L else "ui_cancel")
	elif co == NOTIFICATION_APPLICATION_PAUSED: store(); if is_instance_valid(Hra.L) and Hra.L and Hra.L.hud and Hra.L.ready_ and not Hra.L.finished and not Hra.L.talking and not get_tree().paused: Hra.L.hud.pause()
func _scale(s: float) -> void:
	_sc = s; var v := get_viewport(); v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < .99 and not mobil else Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = s

func _inputs() -> void:
	_rozl_c = {}
	var k := {"vlevo": [KEY_A, KEY_LEFT], "vpravo": [KEY_D, KEY_RIGHT], "nahoru": [KEY_W, KEY_UP], "dolu": [KEY_S, KEY_DOWN], "skok": [KEY_SPACE], "drep": [KEY_CTRL, KEY_C], "stetec": [KEY_F, KEY_J], "pouzit": [KEY_E, KEY_K], "paleta": [KEY_Q, KEY_L], "napoveda": [KEY_H, KEY_TAB], "pauza": [KEY_ESCAPE, KEY_P], "pohled_l": [], "pohled_p": [], "pohled_n": [], "pohled_d": []}
	var b := {"vlevo": [JOY_BUTTON_DPAD_LEFT], "vpravo": [JOY_BUTTON_DPAD_RIGHT], "nahoru": [JOY_BUTTON_DPAD_UP], "dolu": [JOY_BUTTON_DPAD_DOWN], "skok": [JOY_BUTTON_A], "drep": [JOY_BUTTON_B], "stetec": [JOY_BUTTON_X], "pouzit": [JOY_BUTTON_Y], "paleta": [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER], "napoveda": [JOY_BUTTON_BACK], "pauza": [JOY_BUTTON_START]}
	var ax := {"vlevo": [JOY_AXIS_LEFT_X, -1], "vpravo": [JOY_AXIS_LEFT_X, 1], "nahoru": [JOY_AXIS_LEFT_Y, -1], "dolu": [JOY_AXIS_LEFT_Y, 1], "pohled_l": [JOY_AXIS_RIGHT_X, -1], "pohled_p": [JOY_AXIS_RIGHT_X, 1], "pohled_n": [JOY_AXIS_RIGHT_Y, -1], "pohled_d": [JOY_AXIS_RIGHT_Y, 1]}
	for a in k:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
		else: InputMap.add_action(a, .25)
		for c in k[a]: var e := InputEventKey.new(); e.physical_keycode = c; InputMap.action_add_event(a, e)
		for c in b.get(a, []): _tlac(a, c)
		if ax.has(a): var e := InputEventJoypadMotion.new(); e.axis = ax[a][0]; e.axis_value = ax[a][1]; InputMap.action_add_event(a, e)
	var t := InputEventJoypadMotion.new(); t.axis = JOY_AXIS_TRIGGER_RIGHT; t.axis_value = 1; InputMap.action_add_event("stetec", t)
	t = InputEventJoypadMotion.new(); t.axis = JOY_AXIS_TRIGGER_LEFT; t.axis_value = 1; InputMap.action_add_event("drep", t)
	for a in InputMap.get_actions():      # páčky a křížek smí být na ovladači připojeném jako kterýkoli v pořadí
		for e in InputMap.action_get_events(a): if e is InputEventJoypadButton and (a.begins_with("ui_") or not e.button_index in PREHOZ) or e is InputEventJoypadMotion: e.device = -1
	for q in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		for e in InputMap.action_get_events(q[0]): if e is InputEventJoypadButton and e.button_index in PREHOZ: InputMap.action_erase_event(q[0], e)
		_tlac(q[0], q[1])
## Tlačítka A, B, X a Y se mapují pro každý ovladač zvlášť: v rozložení Nintendo je A vpravo a B dole, X nahoře a Y vlevo.
const PREHOZ := {JOY_BUTTON_A: JOY_BUTTON_B, JOY_BUTTON_B: JOY_BUTTON_A, JOY_BUTTON_X: JOY_BUTTON_Y, JOY_BUTTON_Y: JOY_BUTTON_X}
const ROZL := {"x": "Xbox", "n": "Nintendo"}
func _tlac(a: String, c: int) -> void:
	for j in (range(8) if c in PREHOZ else [-1]): var e := InputEventJoypadButton.new(); e.device = j; e.button_index = fyz(j, c); InputMap.action_add_event(a, e)
## Skutečné tlačítko ovladače j pro písmeno c.
func fyz(j: int, c: int) -> int: return PREHOZ[c] if rozlozeni(j) == "n" and PREHOZ.has(c) else c
func jmeno_ovl(j: int) -> String: var n := Input.get_joy_name(j) if j in Input.get_connected_joypads() else ""; return n if n != "" else "bez názvu"
## Rozložení si hra pamatuje podle ovladače; dva stejné ovladače se rozliší pořadím.
func _klic_ovl(j: int) -> String:
	if not j in Input.get_connected_joypads(): return "?#%d" % j
	var g := Input.get_joy_guid(j); var n := 0
	for q in Input.get_connected_joypads(): if q < j and Input.get_joy_guid(q) == g: n += 1
	return "%s#%d" % [g, n]
var _rozl_c := {}
func rozlozeni(j: int) -> String:
	if not _rozl_c.has(j): _rozl_c[j] = _zjisti_rozl(j)
	return _rozl_c[j]
func _zjisti_rozl(j: int) -> String:
	var r: Variant = set_.rozlozeni.get(_klic_ovl(j), "")
	if r in ["x", "n"]: return r
	if not j in Input.get_connected_joypads(): return "x"
	var n := Input.get_joy_name(j).to_lower(); return "n" if n.contains("nintendo") or n.contains("switch") or n.contains("joy-con") else "x"
func dej_rozlozeni(j: int, r: String) -> void:
	if rozlozeni(j) == r: return
	set_.rozlozeni[_klic_ovl(j)] = r; _inputs(); settings_changed.emit()
## Ovládání jediného hráče: vybraný ovladač, nebo cokoli připojeného.
func jeden() -> String:
	if set_.ovladac != "": for j in Input.get_connected_joypads(): if _klic_ovl(j) == set_.ovladac: return "joy%d" % j
	return "vse"
## Odpojený ovladač hru pozastaví; nově připojený převezme místo po odpojeném.
func _ovladac(j: int, je: bool) -> void:
	_inputs()
	if hraci.size() < 2:
		var byl: String = hraci[0].d; if byl != "sim": hraci[0].d = jeden()
		if hraci[0].d != byl: settings_changed.emit()
		if not je and (byl == "joy%d" % j or byl == "vse" and posledni == "joy%d" % j) and is_instance_valid(Hra.L) and Hra.L.hud and not get_tree().paused and not Hra.L.finished: Hra.L.hud.pause()
		return
	if je:
		var mam := Input.get_connected_joypads().map(func(q): return "joy%d" % q)
		if hraci.any(func(q): return q.d == "joy%d" % j): return
		for h in hraci: if h.d.begins_with("joy") and not h.d in mam: h.d = "joy%d" % j; settings_changed.emit(); return
	elif hraci.any(func(q): return q.d == "joy%d" % j) and Hra.L and is_instance_valid(Hra.L) and Hra.L.hud and not get_tree().paused and not Hra.L.finished: Hra.L.hud.pause()
var posledni := "kb1"        # naposledy použité ovládání
func nastav_hrace(h: Array) -> void:
	for q in h: if q.has("u"): save.vek[q.h] = q.u; q.erase("u")
	hraci = h; if h[0].h != save.hrdina: save.cepice2[save.hrdina] = save.cepice; save.hrdina = h[0].h; save.cepice = save.cepice2.get(save.hrdina, "")
	if h.size() == 1:
		if set_.ovladac != "" and h[0].d.begins_with("joy"): set_.ovladac = _klic_ovl(int(h[0].d.trim_prefix("joy")))
		hraci = [{"h": h[0].h, "d": jeden() if h[0].d.begins_with("joy") else "vse"}]
	store()
func dej_cepici(h: String, c: String) -> void:
	if h == save.hrdina: save.cepice = c
	else: save.cepice2[h] = c
	store()
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and mobil:
		posledni = "dotyk"; pad = false; if e.pressed and (Hra.L == null or not is_instance_valid(Hra.L)): tuk("skok")
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > .5: posledni = "joy%d" % e.device
	elif e is InputEventKey: posledni = "kb2" if Vstup.K2.values().any(func(q): return e.physical_keycode in q) else "kb1"
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .5): pad = true
	elif e is InputEventKey: pad = false
## Písmeno na ovladači j. Písmena jsou v obou rozloženích stejná, liší se, kde na ovladači leží.
func pismeno(a: String, j: int) -> String:
	var n := rozlozeni(j) == "n"; return {"skok": "A", "drep": "B", "stetec": "X", "pouzit": "Y", "paleta": "R" if n else "RB", "napoveda": "–" if n else "View", "pauza": "+" if n else "☰"}.get(a, a)
## Popisek tlačítka podle zařízení.
func key(a: String) -> String:
	if pad: return pismeno(a, int(posledni.trim_prefix("joy")) if posledni.begins_with("joy") else 0)
	if mobil: return Dotyk.SLOVA.get(a, a)
	return {"skok": "Mezerník", "drep": "Ctrl", "stetec": "F", "pouzit": "E", "paleta": "Q", "napoveda": "H", "pauza": "Esc"}.get(a, a)
## Čepice patří postavě, každý hráč může mít jinou.
func cepice(h: String) -> String: return save.cepice if h == save.hrdina else save.cepice2.get(h, "")
func rumble(w: float, s: float, t: float) -> void:
	if set_.vibrace and mobil and not pad: Input.vibrate_handheld(int(clampf(t, .02, .3) * 1000.0), clampf(maxf(w, s), .1, 1.0))
	if set_.vibrace and pad and not test:
		for j in Input.get_connected_joypads(): Input.start_joy_vibration(j, w, s, t)

func load_all() -> void:
	if test: return
	for f: String in [SAVE, SAVE + ".bak"]:      # poškozený soubor nahradí poslední záloha
		var d = JSON.parse_string(FileAccess.get_file_as_string(f)) if FileAccess.file_exists(f) else null
		if d is Dictionary and d.get("nastaveni", {}) is Dictionary and d.get("postup", {}) is Dictionary:
			for k in d.get("nastaveni", {}): if set_.has(k) and _typ(set_[k]) == _typ(d.nastaveni[k]): set_[k] = d.nastaveni[k]
			for k in d.get("postup", {}): if save.has(k) and _typ(save[k]) == _typ(d.postup[k]): save[k] = d.postup[k]
			if not save.vek is Dictionary: save.vek = {}
			if not set_.rozlozeni is Dictionary: set_.rozlozeni = {}
			set_.ovladac = str(set_.ovladac)
			if not save.hrdina in DETI: save.hrdina = "kubik"
			set_.obtiznost = clampi(int(set_.obtiznost), 0, 2); set_.kvalita = clampi(int(set_.kvalita), 0, 2); save.kapky = int(save.kapky); _na_kramek(); return
	save.kramek = true      # nová hra: bonusy za stránky dostal jen starý postup
## Bonusy se dřív otevíraly i za stránky. Co děti měly, zůstane jejich.
func _na_kramek() -> void:
	if save.kramek: return
	save.kramek = true; var kdy := {"duha": 2, "hlavy": 4, "boty": 6, "honicka": 8, "kankal": 11}
	for k in kdy: if save.stranky.size() >= kdy[k] and not k in save.bonusy: save.bonusy.append(k)
static func _typ(v: Variant) -> int: return TYPE_FLOAT if v is int else typeof(v)
func store() -> void:
	if test: return
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify({"nastaveni": set_, "postup": save}, " ")); f.close()
	if not _cely(SAVE + ".tmp"): return      # plný disk: zůstane poslední dobrý postup
	if _cely(SAVE): DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE), ProjectSettings.globalize_path(SAVE + ".bak"))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE + ".tmp"), ProjectSettings.globalize_path(SAVE))
func _cely(f: String) -> bool: return FileAccess.file_exists(f) and JSON.parse_string(FileAccess.get_file_as_string(f)) is Dictionary
## Nastavení se použije hned, obraz jen když se opravdu změnil: nové vyhlazování znamená nové vyrovnávací paměti a překlad shaderů, na telefonu i vteřiny.
var _obraz_ma := ""
func apply_settings(hned := false) -> void:
	if not mobil or hned or _obraz_ma == "": _obraz()      # na mobilu až po zavření nastavení (Ui.settings)
	settings_changed.emit()
func _obraz() -> void:
	var k := "%d %s" % [int(set_.kvalita), set_.cela_obrazovka]; if k == _obraz_ma: return
	_obraz_ma = k; var v := get_viewport(); var q: int = set_.kvalita
	Engine.max_fps = 0 if test else 60; RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), not test)
	if mobil:
		v.fsr_sharpness = .4; _dost = false; _pred_f = 0.0; _slabe = 0; v.msaa_3d = Viewport.MSAA_DISABLED if q == 0 else Viewport.MSAA_2X; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; v.mesh_lod_threshold = [5.0, 3.0, 1.5][q]; var zn: Array = set_.get("sc", []); var s0: float = minf([.5, .7, 1.0][q], maxf(.45, 700.0 / maxf(1.0, get_window().size.y)) if q < 2 else 1.0)      # displej s 1440 řádky nepotřebuje kreslit víc než ten s 1080
		if zn.size() >= 2 and int(zn[0]) == q: s0 = clampf(zn[1], .45, s0)
		_scale(s0); RenderingServer.directional_shadow_atlas_set_size([1536, 2048, 2048][q], true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		return
	_scale(minf(_sc, [.67, 1.0, 1.0][q]) if _sc < .99 and q > 0 else [.67, 1.0, 1.0][q]); v.fsr_sharpness = .4
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; v.screen_space_aa = [Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_SMAA][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][q], true)
	if not test and not mobil and DisplayServer.get_name() != "headless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if set_.cela_obrazovka else DisplayServer.WINDOW_MODE_WINDOWED)
## Krámek: klíč, název, obrázek, cena v kapkách, druh (zvire = chodí s dětmi, stopa = za štětcem, prep = přepínač, hra = spustí se), popis.
const KRAMEK := [
	["motyl", "Motýlek", "motyl", 60, "zvire", "Poletuje nad hlavou a nosí kapky, které leží kolem."],
	["kotatko", "Kotě", "kotatko", 90, "zvire", "Chodí s dětmi a nosí kapky, které leží kolem."],
	["stenatko", "Štěně", "stenatko", 120, "zvire", "Chodí s dětmi a nosí kapky, které leží kolem."],
	["kachnatko", "Kachně", "kachnatko", 150, "zvire", "Chodí s dětmi a nosí kapky, které leží kolem."],
	["dracek", "Dráček", "dracek", 260, "zvire", "Chodí s dětmi a nosí kapky, které leží kolem."],
	["s_hvezda", "Hvězdičky", "tvar_hvezda", 50, "stopa", "Za štětcem padají hvězdičky."],
	["s_list", "Lístečky", "tvar_list", 70, "stopa", "Za štětcem poletují lístečky."],
	["s_snih", "Vločky", "cep_ledova", 90, "stopa", "Za štětcem sněží."],
	["duha", "Duha", "cep_duha", 120, "stopa", "Za štětcem zůstává duha."],
	["hlavy", "Velké hlavy", "cep_muchomurka", 200, "prep", "Všem v pohádce narostou hlavy."],
	["boty", "Skákací boty", "cep_zajic", 300, "prep", "Všichni hráči skáčou výš."],
	["honicka", "Velká honička", "stetec", 350, "hra", "Před obří gumou se utíká co nejdál."],
	["kankal", "Hrát za Kaňkala", "kankal", 500, "prep", "Prvního hráče vystřídá Kaňkal."]]
const ZVIRAT := 3      # tolik zvířátek jde s dětmi najednou
func bonus_mam(q: Array) -> bool: return args.has("vse") or save.bonusy.has(q[0])
## Zapne nebo vypne koupenou věc. Stopa za štětcem je jen jedna, zvířátka nejvýš tři (nejstarší zůstane doma).
func prepni(q: Array) -> bool:
	if bonus(q[0]): save.zapnuto.erase(q[0]); store(); return false
	var druh := func(k: String, d: String) -> bool: return KRAMEK.any(func(w): return w[0] == k and w[4] == d)
	if q[4] == "stopa": save.zapnuto = save.zapnuto.filter(func(k): return not druh.call(k, "stopa"))
	if q[4] == "zvire": var z: Array = save.zapnuto.filter(func(k): return druh.call(k, "zvire")); if z.size() >= ZVIRAT: save.zapnuto.erase(z[0])
	save.zapnuto.append(q[0]); store(); return true
func zviratka() -> Array: return save.zapnuto.filter(func(k): return KRAMEK.any(func(w): return w[0] == k and w[4] == "zvire"))
## Druh kapiček, které padají za štětcem ("" = žádné).
func stopa() -> String:
	for k in ["hvezda", "list", "snih"]: if bonus("s_" + k): return k
	return ""
static func kapek(n: int) -> String: return "%d %s" % [n, "kapka" if n == 1 else ("kapky" if n in [2, 3, 4] else "kapek")]
func bonus(k: String) -> bool: return k in save.zapnuto
func stars() -> int:
	var n := 0
	for k in save.pismena: n += save.pismena[k].size()
	return n
func unlocked(id: String) -> bool:   # u11..u53
	if args.has("vse"): return true
	var i := ORDER.find(id); return i <= 0 or save.hotovo.has(ORDER[i - 1])
const ORDER := ["u11", "u12", "u13", "u21", "u22", "u23", "u31", "u32", "u33", "u41", "u42", "u43", "u51", "u52", "u53"]
func _exit_tree() -> void: store(); Aktualizace.konec(); Aktualizace.pojistka()
