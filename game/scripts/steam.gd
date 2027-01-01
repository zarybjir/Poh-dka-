class_name Steam
## Obrázky do knihovny Steamu, kde je hra mezi hrami mimo Steam. Seznam zkratek (shortcuts.vdf) se jen čte, je v něm číslo dlaždice.
## Obrázky z balíčku (složka steam vedle hry) se uloží do userdata/<účet>/config/grid. Co si tam člověk dal sám, zůstane. Projeví se po dalším spuštění Steamu.
const SOUBORY := {"svisle": "p", "vodorovne": "", "pozadi": "_hero", "logo": "_logo", "ikona": "_icon"}
const ZAZNAM := "user://steam.json"      # co uložila hra: cesta → otisk, aby poznala vlastní starší obrázek
static func koreny() -> Array:
	var h := OS.get_environment("HOME")
	if OS.get_name() == "Windows": return ["C:/Program Files (x86)/Steam", "C:/Program Files/Steam"]
	return [h + "/.local/share/Steam", h + "/.steam/steam", h + "/.var/app/com.valvesoftware.Steam/.local/share/Steam"]
static func dopln(zdroj := "", kde := []) -> int:
	if zdroj == "":
		if OS.has_feature("editor") or not OS.get_name() in ["Linux", "Windows"]: return 0
		zdroj = OS.get_executable_path().get_base_dir() + "/steam"
	if not DirAccess.dir_exists_absolute(zdroj): return 0
	var z: Variant = JSON.parse_string(FileAccess.get_file_as_string(ZAZNAM)) if FileAccess.file_exists(ZAZNAM) else {}; var za: Dictionary = z if z is Dictionary else {}
	var n := 0; var byl := {}
	for k: String in (kde if kde else koreny()):
		for u in DirAccess.get_directories_at(k + "/userdata"):
			var c := "%s/userdata/%s/config" % [k, u]; var v := c + "/shortcuts.vdf"; if not FileAccess.file_exists(v): continue
			for id in cisla(FileAccess.get_file_as_bytes(v)):
				if byl.has(u + str(id)): continue      # ~/.steam/steam bývá odkaz na tutéž složku
				byl[u + str(id)] = true; DirAccess.make_dir_recursive_absolute(c + "/grid")
				var lp := "%s/grid/%d.json" % [c, id]; if not FileAccess.file_exists(lp): var w := FileAccess.open(lp, FileAccess.WRITE); if w: w.store_string('{"nVersion":1,"logoPosition":{"pinnedPosition":"BottomLeft","nWidthPct":42,"nHeightPct":60}}')      # kde na stránce hry leží logo
				for s: String in SOUBORY: if _uloz("%s/%s.png" % [zdroj, s], "%s/grid/%d%s" % [c, id, SOUBORY[s]], za): n += 1
	if n > 0: var f := FileAccess.open(ZAZNAM, FileAccess.WRITE); if f: f.store_string(JSON.stringify(za))
	return n
static func _uloz(z: String, kam: String, za: Dictionary) -> bool:
	if not FileAccess.file_exists(z): return false
	for p: String in ["png", "jpg", "jpeg", "webp"]:
		var c := kam + "." + p; if not FileAccess.file_exists(c): continue
		var o := FileAccess.get_md5(c); if p != "png" or za.get(c, "") != o or o == FileAccess.get_md5(z): return false
	if DirAccess.copy_absolute(z, kam + ".png") != OK: return false
	za[kam + ".png"] = FileAccess.get_md5(kam + ".png"); return true
## Čísla dlaždic této hry z binárního seznamu: 0 = složka, 1 = text, 2 = číslo, 8 = konec složky. Nečitelný seznam nic nevrátí.
static func cisla(b: PackedByteArray) -> Array:
	var o := []; var i := 0; var hl := 0; var id := 0; var nase := false
	while i < b.size():
		var t := b[i]; i += 1
		if t == 8:
			if hl == 2 and nase and id != 0: o.append(id)
			hl -= 1; if hl < 0: break
			continue
		var e := b.find(0, i); if e < 0: return o
		var k := b.slice(i, e).get_string_from_utf8().to_lower(); i = e + 1
		match t:
			0: hl += 1; if hl == 2: id = 0; nase = false
			1:
				e = b.find(0, i); if e < 0: return o
				var x := b.slice(i, e).get_string_from_utf8(); i = e + 1; if hl == 2 and (k == "exe" and x.contains("ztracene-barvy") or k == "appname" and x == "Ztracené barvy"): nase = true
			2:
				if i + 4 > b.size(): return o
				if hl == 2 and k == "appid": id = b.decode_u32(i)
				i += 4
			_: return o
	return o
