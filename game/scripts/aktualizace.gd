class_name Aktualizace
## Automatické aktualizace nainstalované hry. Nová verze se hledá při startu: hra ukáže ukazatel stahování (NovaVerze) a pustí se rovnou nová.
## Kdo nechce čekat, hraje hned, stahuje se dál a nová verze se převezme na titulu, nikdy uprostřed hry. Stahuje hra/aktualizace.sh, mění spouštěč.
## V editoru, při zkouškách a u hry bez spouštěče se nic neděje.
static var _pid := 0
static func slozka() -> String:
	var d := OS.get_executable_path().get_base_dir()
	return d if not OS.has_feature("editor") and FileAccess.file_exists(d + "/aktualizace.sh") and FileAccess.file_exists(d + "/verze.txt") else ""
## Titul se ukázal, hra tedy funguje a spouštěč nemusí vracet předchozí verzi.
static func start() -> void:
	var d := slozka()
	if d == "" or Game.test: return
	if FileAccess.file_exists(d + "/ZKOUSKA"): DirAccess.remove_absolute(d + "/ZKOUSKA")
	zjisti(_prvni and umi_znovu())
	_prvni = false
static var _prvni := true
## Umí spouštěč pustit hru znovu? Starší (do verze 202701011536) ne, tam se nová verze použije až při příštím spuštění.
static func umi_znovu() -> bool: return OS.get_environment("BARVY_RESTART") == "1" and slozka() != ""
## Co právě dělá stahovací skript: [stav, verze, velikost].
static func stav() -> PackedStringArray:
	var f := slozka() + "/../stav.txt"; return FileAccess.get_file_as_string(f).strip_edges().split(" ", false) if slozka() != "" and FileAccess.file_exists(f) else PackedStringArray()
static func bezi() -> bool: return _pid > 0 and OS.is_process_running(_pid)
## Kolik už je staženo, 0 až 1.
static func podil() -> float:
	var s := stav(); if s.is_empty() or s[0] == "rozbaleni" or s[0] == "pripravena": return 1.0 if s else 0.0
	if s.size() < 3: return 0.0
	var f := FileAccess.open(slozka() + "/../stazeno-%s.tar.gz" % s[1], FileAccess.READ); return clampf(float(f.get_length()) / maxf(1.0, float(s[2])), 0.0, 1.0) if f else 0.0
static func pripravena() -> bool: return umi_znovu() and FileAccess.file_exists(slozka() + "/../hra.nova/HOTOVO")
## Skončí a spouštěč pustí novou verzi.
static func znovu() -> void:
	var f := FileAccess.open(slozka() + "/../.znovu", FileAccess.WRITE); if f: f.store_string("1"); f.close()
	Game.konec()
static func zjisti(rychle := false) -> void:
	var d := slozka()
	if d == "" or not Game.set_.aktualizace or (_pid > 0 and OS.is_process_running(_pid)): return
	if FileAccess.file_exists(d + "/../stav.txt"): DirAccess.remove_absolute(d + "/../stav.txt")
	_pid = OS.create_process("/usr/bin/env", ["-u", "LD_PRELOAD", "-u", "LD_LIBRARY_PATH"] + (["RYCHLE=1"] if rychle else []) + ["bash", d + "/aktualizace.sh"])
## Nedokončené stahování se zastaví a příště naváže.
static func konec() -> void:
	if _pid > 0 and OS.is_process_running(_pid): OS.execute("pkill", ["-P", str(_pid)]); OS.kill(_pid)
static func verze() -> String:
	var d := slozka()
	return "" if d == "" else datum(FileAccess.get_file_as_string(d + "/verze.txt").strip_edges())
static func datum(v: String) -> String: return "%d. %d. %s, %s:%s" % [int(v.substr(6, 2)), int(v.substr(4, 2)), v.substr(0, 4), v.substr(8, 2), v.substr(10, 2)] if v.length() == 12 else v
## Řádek pro titul: číslo verze a co se děje.
static func radek() -> String:
	if Game.mobil: return "Zkušební verze pro Android"
	if OS.get_name() == "Windows": var w := OS.get_executable_path().get_base_dir() + "/verze.txt"; return "Verze " + datum(FileAccess.get_file_as_string(w).strip_edges()) if not OS.has_feature("editor") and FileAccess.file_exists(w) else ""
	var d := slozka()
	if d == "": return ""
	var s := "" if not FileAccess.file_exists(d + "/../stav.txt") else FileAccess.get_file_as_string(d + "/../stav.txt").strip_edges(); var t := "Verze " + verze()
	if s.begins_with("pripravena"): return t + ("" if umi_znovu() else "\nNová verze je připravená. Použije se při příštím spuštění.")
	if not Game.set_.aktualizace: return t
	if (s.begins_with("stahovani") or s.begins_with("rozbaleni")) and _pid > 0 and OS.is_process_running(_pid): return t + "\nStahuje se nová verze."
	if s == "malo-mista": return t + "\nNa novou verzi není dost volného místa."
	return t
## Engine se po konci hry občas zasekne při čekání na pracovní vlákno a na Androidu při úklidu padá. Postup se ukládá předem, proces proto skončí rovnou.
static func pojistka() -> void:
	match OS.get_name():
		"Linux": OS.create_process("/bin/sh", ["-c", "exec 9>&-; sleep 5; kill -9 %d 2>/dev/null" % OS.get_process_id()])
		"Windows": OS.create_process("cmd.exe", ["/c", "ping -n 6 127.0.0.1 >nul & taskkill /F /FI \"PID eq %d\" /FI \"IMAGENAME eq %s\"" % [OS.get_process_id(), OS.get_executable_path().get_file()]])
		"Android": OS.kill(OS.get_process_id())
