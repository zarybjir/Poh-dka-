class_name Aktualizace
## Automatické aktualizace nainstalované hry. Stahuje skript hra/aktualizace.sh na pozadí, hru vymění spouštěč při příštím startu.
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
	zjisti()
static func zjisti() -> void:
	var d := slozka()
	if d == "" or not Game.set_.aktualizace or (_pid > 0 and OS.is_process_running(_pid)): return
	_pid = OS.create_process("/usr/bin/env", ["-u", "LD_PRELOAD", "-u", "LD_LIBRARY_PATH", "bash", d + "/aktualizace.sh"])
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
	if s.begins_with("pripravena"): return t + "\nNová verze je připravená. Použije se při příštím spuštění."
	if not Game.set_.aktualizace: return t
	if s.begins_with("stahovani") and _pid > 0 and OS.is_process_running(_pid): return t + "\nStahuje se nová verze."
	if s == "malo-mista": return t + "\nNa novou verzi není dost volného místa."
	return t
## Engine se po konci hry občas zasekne při čekání na pracovní vlákno a na Androidu při úklidu padá. Postup se ukládá předem, proces proto skončí rovnou.
static func pojistka() -> void:
	match OS.get_name():
		"Linux": OS.create_process("/bin/sh", ["-c", "sleep 5; kill -9 %d 2>/dev/null" % OS.get_process_id()])
		"Windows": OS.create_process("cmd.exe", ["/c", "ping -n 6 127.0.0.1 >nul & taskkill /F /FI \"PID eq %d\" /FI \"IMAGENAME eq %s\"" % [OS.get_process_id(), OS.get_executable_path().get_file()]])
		"Android": OS.kill(OS.get_process_id())
