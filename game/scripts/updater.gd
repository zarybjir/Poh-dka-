class_name Updater
extends Node
## Automatické aktualizace. Na pozadí porovná nainstalovanou verzi s vydáním, stáhne jen změněné
## části, zbytek složí z nainstalovaných souborů, ověří SHA-256 a připraví novou verzi pro spouštěč
## (balicek/spoustec.sh), který na ni přepne při příštím startu. Kromě stažení souborů se nic neposílá.

const URL := "https://github.com/zarybjir/Nad-hrebeny/releases/download/nad-hrebeny/"
const PART := 16 << 20 # nejvíc bajtů v jednom požadavku

enum S {NONE, CHECK, LOAD, READY, SPACE, ERROR}

var state := S.NONE
var total := 0
var done := 0
var version := 0 # číslo nainstalované verze, 0 = spuštěno mimo instalaci
var new_version := 0
var flying := false
var _dir := "" # složka data/
var _here := "" # složka běžící verze
var _local := {}
var _url := URL
var _thread: Thread
var _stop := false
var _last := -100000000
var _conn := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Game.args.has("aktualizace"): _url = Game.args.aktualizace
	_here = OS.get_executable_path().get_base_dir()
	if FileAccess.file_exists(_here + "/verze.json") and FileAccess.file_exists(_here + "/../verze"):
		_local = _manifest(FileAccess.get_file_as_bytes(_here + "/verze.json"))
	if _local.is_empty(): return
	_dir = _here.get_base_dir()
	version = _local.cislo

## Nabídka se zobrazila: verze funguje, spouštěč ji už nevrátí zpět.
func confirm() -> void:
	if version > 0: DirAccess.remove_absolute(_dir + "/zkouska")

func check() -> void:
	if version <= 0 or not Game.opt.update or state in [S.READY, S.CHECK, S.LOAD, S.SPACE]: return
	if Time.get_ticks_msec() - _last < 120000: return
	_last = Time.get_ticks_msec()
	if _thread: _thread.wait_to_finish()
	_stop = false
	state = S.CHECK
	_thread = Thread.new()
	_thread.start(_run, Thread.PRIORITY_LOW)

func cancel() -> void:
	_stop = true
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	if state != S.READY: state = S.NONE
	_last = -100000000

func _exit_tree() -> void: cancel()

func text() -> String:
	if version <= 0: return ""
	var v := "Verze %d" % version
	match state:
		S.LOAD: return "%s     Stahování verze %d: %d %%" % [v, new_version, int(100.0 * done / maxi(total, 1))]
		S.READY: return "%s     Verze %d je připravená, použije se při příštím spuštění" % [v, new_version]
		S.SPACE: return "%s     Pro verzi %d není dost místa na disku" % [v, new_version]
		S.ERROR: return "%s     Aktualizace se nedokončila, zkusí se znovu později" % v if Game.opt.update else v
	return v

# ---------- pracovní vlákno ----------
func _run() -> void:
	var r := _work()
	for h: HTTPClient in _conn.values(): h.close()
	_conn.clear()
	state = r

static func _name_ok(s: String) -> bool:
	var re := RegEx.create_from_string("^[0-9A-Za-z][0-9A-Za-z._-]{0,60}$")
	return re.search(s) != null

## Načte a zkontroluje popis verze, při chybě vrátí prázdný slovník.
static func _manifest(b: PackedByteArray) -> Dictionary:
	var j: Variant = JSON.parse_string(b.get_string_from_utf8()) if b.size() > 2 else null
	if not (j is Dictionary and j.has_all(["cislo", "id", "soubory"]) and j.soubory is Array and j.id is String): return {}
	j.cislo = int(j.cislo)
	if j.cislo <= 0 or not _name_ok(j.id) or not j.id.begins_with(str(j.cislo) + "-") or "." in j.id or "_" in j.id: return {}
	var names := []
	for f: Variant in j.soubory:
		if not (f is Dictionary and f.has_all(["jmeno", "zdroj", "velikost", "sha256", "kusy"])): return {}
		if not (_name_ok(str(f.jmeno)) and _name_ok(str(f.zdroj)) and f.kusy is Array): return {}
		var n := 0
		for k: Array in f.kusy: n += int(k[1])
		if n != int(f.velikost): return {}
		names.append(f.jmeno)
	return j if "hra.pck" in names and "hra.x86_64" in names else {}

func _work() -> S:
	if FileAccess.file_exists(_dir + "/nova"):
		var id := FileAccess.get_file_as_string(_dir + "/nova").strip_edges()
		var m := _manifest(FileAccess.get_file_as_bytes(_dir + "/" + id + "/verze.json")) if _name_ok(id) else {}
		if not m.is_empty() and m.cislo > version:
			new_version = m.cislo
			return S.READY
	var raw := _fetch(_url + "verze.json", 0, 0)
	if _stop: return S.NONE
	if raw.is_empty(): return S.NONE # bez připojení nebo vydání, zkusí se příště
	var rem := _manifest(raw)
	if rem.is_empty(): return S.ERROR
	if rem.cislo <= version: return S.NONE
	if FileAccess.file_exists(_dir + "/odmitnuta") and FileAccess.get_file_as_string(_dir + "/odmitnuta").strip_edges() == rem.id: return S.NONE
	new_version = rem.cislo
	var part := _dir + "/cast-" + String(rem.id)
	for d in DirAccess.get_directories_at(_dir):
		if d.begins_with("cast-") and _dir + "/" + d != part: _remove(_dir + "/" + d)
	DirAccess.make_dir_absolute(part)
	var da := DirAccess.open(part)
	if da == null: return S.ERROR
	var size := 0
	for f: Dictionary in rem.soubory:
		size += int(f.velikost) - (FileAccess.get_size(part + "/" + f.jmeno) if FileAccess.file_exists(part + "/" + f.jmeno) else 0)
	if da.get_space_left() < size + (300 << 20):
		_remove(part)
		return S.SPACE
	# kusy, které už jsou v nainstalované verzi
	var have := {}
	for f: Dictionary in _local.soubory:
		var o := 0
		for k: Array in f.kusy:
			have[k[0]] = [_here + "/" + f.jmeno, o]
			o += int(k[1])
	total = 0
	for f: Dictionary in rem.soubory:
		for k: Array in f.kusy: if not have.has(k[0]): total += int(k[1])
	done = 0
	state = S.LOAD
	for f: Dictionary in rem.soubory:
		var p := part + "/" + String(f.jmeno)
		var ok := false
		for pass_ in 2:
			ok = _build(f, p, have, pass_)
			if _stop: return S.NONE
			if not ok: return S.ERROR # výpadek sítě, stažená část zůstává pro příští pokus
			ok = _sha(p) == String(f.sha256)
			if _stop: return S.NONE
			if ok: break
		if not ok:
			DirAccess.remove_absolute(p)
			return S.ERROR
		if String(f.jmeno).ends_with(".x86_64") or f.jmeno == "spoustec": FileAccess.set_unix_permissions(p, 0x1ED) # 0755
	if not _store(part + "/verze.json", raw): return S.ERROR
	var to := _dir + "/" + String(rem.id)
	if DirAccess.dir_exists_absolute(to): _remove(to)
	if DirAccess.rename_absolute(part, to) != OK: return S.ERROR
	if not _store(_dir + "/nova", (String(rem.id) + "\n").to_utf8_buffer()): return S.ERROR
	return S.READY

## Složí soubor z nainstalovaných a stažených kusů. Druhý průchod věří jen ověřeným kusům.
func _build(f: Dictionary, p: String, have: Dictionary, pass_: int) -> bool:
	var old := FileAccess.get_size(p) if FileAccess.file_exists(p) else 0
	if old == 0: FileAccess.open(p, FileAccess.WRITE)
	var w := FileAccess.open(p, FileAccess.READ_WRITE)
	if w == null: return false
	var need := [] # [od, do] souvislé úseky ke stažení
	var src := {}
	var o := 0
	var moved := 0
	for k: Array in f.kusy:
		var n := int(k[1])
		var ok := false
		if o + n <= old:
			w.seek(o)
			ok = _md5(w.get_buffer(n)) == k[0]
			if ok and pass_ == 0 and not have.has(k[0]): done += n
			moved += n
		if not ok and pass_ == 0 and have.has(k[0]):
			var h: Array = have[k[0]]
			if not src.has(h[0]): src[h[0]] = FileAccess.open(h[0], FileAccess.READ)
			var r: FileAccess = src[h[0]]
			if r:
				r.seek(h[1])
				var b := r.get_buffer(n)
				if b.size() == n:
					w.seek(o)
					ok = w.store_buffer(b)
				moved += n
		if not ok:
			if not need.is_empty() and need[-1][1] == o and o + n - need[-1][0] <= PART: need[-1][1] = o + n
			else: need.append([o, o + n])
		o += n
		if moved > 4 << 20:
			moved = 0
			if flying: OS.delay_msec(25)
		if _stop: return true
	for q: Array in need:
		var b := _fetch(_url + String(f.zdroj), q[0], q[1])
		if _stop: return true
		if b.size() != q[1] - q[0]: return false
		w.seek(q[0])
		if not w.store_buffer(b): return false
		done = mini(done + b.size(), total)
	if w.get_length() > int(f.velikost): w.resize(int(f.velikost))
	w.flush()
	return true

static func _md5(b: PackedByteArray) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_MD5)
	if b.size() > 0: c.update(b)
	return c.finish().hex_encode()

func _sha(p: String) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null: return ""
	while f.get_position() < f.get_length():
		c.update(f.get_buffer(4 << 20))
		if flying: OS.delay_msec(25)
		if _stop: return ""
	return c.finish().hex_encode()

static func _store(p: String, b: PackedByteArray) -> bool:
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null or not f.store_buffer(b): return false
	f.close()
	return DirAccess.rename_absolute(p + ".tmp", p) == OK

## Smaže složku verze, která obsahuje jen soubory.
static func _remove(d: String) -> void:
	for f in DirAccess.get_files_at(d): DirAccess.remove_absolute(d + "/" + f)
	DirAccess.remove_absolute(d)

## Stáhne bajty [a, b) nebo celý malý soubor při b = 0. Při neúspěchu vrátí prázdné pole.
func _fetch(url: String, a: int, b: int) -> PackedByteArray:
	for n in 4:
		if n > 0:
			for i in 20 * n:
				if _stop: return PackedByteArray()
				OS.delay_msec(100)
		var r := _once(url, a, b)
		if r[0] == 200 or r[0] == 206 or (r[0] >= 400 and r[0] < 500) or (b == 0 and r[0] == 0): return r[1]
	return PackedByteArray()

func _once(url: String, a: int, b: int) -> Array:
	var bad := [0, PackedByteArray()]
	for hop in 6:
		var re := RegEx.create_from_string("^(https?)://([^/:]+)(?::(\\d+))?(/.*)$").search(url)
		if re == null or (re.get_string(1) == "http" and not _url.begins_with("http:")): return bad
		var tls := re.get_string(1) == "https"
		var port := int(re.get_string(3)) if re.get_string(3) != "" else (443 if tls else 80)
		var key := "%s:%d" % [re.get_string(2), port]
		var h: HTTPClient = _conn.get(key)
		if h == null or h.get_status() != HTTPClient.STATUS_CONNECTED:
			h = HTTPClient.new()
			h.read_chunk_size = 1 << 18
			_conn[key] = h
			if h.connect_to_host(re.get_string(2), port, TLSOptions.client() if tls else null) != OK: return bad
			if not _poll(h, [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]) or h.get_status() != HTTPClient.STATUS_CONNECTED: return bad
		var hd := PackedStringArray(["User-Agent: NadHrebeny", "Accept: */*"])
		if b > 0: hd.append("Range: bytes=%d-%d" % [a, b - 1])
		if h.request(HTTPClient.METHOD_GET, re.get_string(4), hd) != OK or not _poll(h, [HTTPClient.STATUS_REQUESTING]):
			_conn.erase(key)
			return bad
		var code := h.get_response_code()
		var next := ""
		if code in [301, 302, 303, 307, 308]:
			var rh := h.get_response_headers_as_dictionary()
			for k: String in rh: if k.to_lower() == "location": next = rh[k]
		var lim := (b - a) if b > 0 else (8 << 20)
		var out := PackedByteArray()
		if next == "" and h.get_response_body_length() > lim:
			h.close()
			_conn.erase(key)
			return bad
		var t := Time.get_ticks_msec()
		while h.get_status() == HTTPClient.STATUS_BODY:
			h.poll()
			var c := h.read_response_body_chunk()
			if c.size() > 0:
				t = Time.get_ticks_msec()
				if next == "": out.append_array(c)
			else: OS.delay_msec(4)
			if _stop or out.size() > lim or Time.get_ticks_msec() - t > 20000:
				h.close()
				_conn.erase(key)
				return bad
		if next == "":
			if b > 0 and out.size() != b - a: return bad # spojení se přerušilo
			if code == 200 and a == 0 or code == 206: return [code, out]
			return [code if code != 200 else 0, PackedByteArray()]
		url = next if next.begins_with("http") else "%s://%s%s" % [re.get_string(1), key, next]
	return bad

func _poll(h: HTTPClient, wait: Array) -> bool:
	var t := Time.get_ticks_msec()
	while h.get_status() in wait:
		h.poll()
		if _stop or Time.get_ticks_msec() - t > 20000: return false
		OS.delay_msec(4)
	return h.get_status() in [HTTPClient.STATUS_CONNECTED, HTTPClient.STATUS_BODY]
