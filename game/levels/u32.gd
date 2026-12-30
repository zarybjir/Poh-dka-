extends Level
## 3-2: světlo se posílá od zrcadla ke krystalu, výš a výš. Závěr stránky (Useky.zhasinac) = Zhasínač na krystalech.
## Paprsek a zrcadla, házení prasátek, plovoucí kameny nad lávou, páky podle obrázku, obláček (fialová).
var z := []; var pras: Prasatka; var zb := []; var kj: Vec; var kc: Vec; var kr: Vec; var kb: Vec; var ob: Vec; var tr: Vec; const SCH := [-3, 0, -3, -1, 1, -2, -4, -1, 1, -1, -3]
var st1: KrystalStrom; var la: Stoupa; var _sv := false; var boss_: Boss; var _zh := false
func build() -> void:
	title = "Krystalový sál"
	pole(-4, -4, 16, 8, 0); pole(12, -1, 1, 3, 0); pole(13, -6, 16, 12, 0); pole(29, -1, 1, 3, 0)
	pole(30, -3, 4, 6, 0); voda(17, -6, 11, 5, -.7); pole(20, -6, 3, 2, 0); voda(17, 2, 11, 4, -.7); voda(34, -6, 14, 12, -.7); pole(40, -4, 2, 2, 0); pole(48, -5, 12, 10, 0); pole(60, -1, 1, 3, 0); pole(61, -4, 6, 8, 0)
	dira(67, -5, 13, 10); pole(80, -4, 12, 8, 1); pole(72, 3, 3, 2, 0)
	for i in 11: pole(92 + i * 3, SCH[i], 3, 4, 2.0 + i)
	pole(125, -4, 12, 8, 13.0)
	cesta([[-3, .5], [33.5, .5]], 2); cesta([[48, .5], [66.5, .5]], 2); cesta([[80, .5], [91.5, .5]], 2); cesta([[126, 0], [136, 0]], 2); start(-1, .5)
	# dominanta: křišťálový strom; v pákovém sále se rozsvítí s Kaňkalem, na konci stojí celý v šachtě světla
	vyhled(134.5, -.6, 9.0, {"sklon": 7, "odstup": 34, "zdvih": 4.4, "volno": 17, "klin": 30, "amp": .8, "nebe": {"nahore": Color(.03, .04, .16), "dole": Color(.07, .13, .40), "mrak": Color(.20, .45, .85), "druh": 2}})
	KrystalStrom.new(self, obr("krystal_strom", 134.5, -.6, .4, 14.0, 8.3, 1.25), [[129.5, 1.5, 6, 0], [132.5, -2.0, 6.5, 60], [135.0, 2.2, 6, 120], [130, -2.6, 5, 200]], Rect2(125.2, -3.8, 11.6, 7.6))
	Svetla.zare(self, Svetla.bod(134.5, 18.5, -.6, .6, 22.0), 13.0, Color(.35, .75, 1.0), .75); Svetla.sachta(self, Svetla.bod(134.5, 4.0, -.6, 3.0, 24.0), 26.0, 1.2, 6.5, -14, Color(.70, .92, 1.0), .26)
	st1 = KrystalStrom.new(self, kulisa("krystal_strom", 55.5, -9.6, {"plocha": 3, "h": .75, "vzdy": true, "meritko": .8}), [[52, 1.0, 5.5, 0], [55.4, -1.4, 6, 70], [57.6, 2.4, 5.5, 140]], Rect2(48.2, -2.7, 11.6, 7.4), 0.0)
	kulisa("krystal_snek", 4.4, 2.6, {"rot": -70}); kulisa("krystal_snek", 83.4, -2.9, {"rot": 30, "meritko": .8})
	kulisa("draci_hnizdo", 20, -9.5, {"plocha": 3.4, "h": 1.25}); kulisa("lampa", 31, -2.4); kulisa("lampa", 49, -4.4); kulisa("lampa", 81, -3.4); kulisa("krystal_velky", 5.5, -6.5, {"plocha": 1.5})
	dej(Napoveda, 3, .5, {"veta": "u32_zrcadlo", "nez": "k1", "r": 3.5}); dej(Napoveda, 32, .5, {"veta": "u32_lava"}); dej(Napoveda, 51, .5, {"veta": "u32_barva", "nez": "k3", "vzdy": true}); dej(Napoveda, 63, .5, {"veta": "u32_oblacek", "nez": "ob"})
	dej(Paprsek, 2.5, -2.8, {"smer": [1, 0]}); z.append(dej(Zrcadlo, 8.5, -2.8, {"uhel": 1})); dej(Krystal, 8.5, 3.0, {"id": "k1"}); dej(Brana, 12.5, .5, {"kdyz": "k1"})
	# druhý sál: házení prasátek, motýli letí za světlem přes lávu ke krystalu na ostrůvku
	var zr := [dej(Nosit, 15.6, 2.6, {"model": "zrcadlo"})]; for i in Game.hraci.size() - 1: zr.append(dej(Nosit, 15.6 + (i + 1) * .1, 2.6 + (i + 1) * 1.1, {"model": "zrcadlo"}))
	pras = dej(Prasatka, 21, .5, {"id": "k2", "zona": [13, -6, 29, 6], "zr": zr, "krystal": [21.5, -4.3], "draha": .5, "motyli": [[18.6, 4.6], [25.6, 4.6], [26.4, -4.4]] if Game.diff > 0 else [[18.6, 4.4], [25.4, 4.4]]}); dej(Brana, 29.5, .5, {"kdyz": "k2"})
	for x in [35.5, 38.2, 40.9, 43.6, 46.3]: dej(Plosina, x, .5, {"model": "plosina_kamen", "meritko": 1.1})      # velké a klidné kameny blízko u sebe
	# barevné světlo: paprsek si z obarveného zrcadla odnese barvu a krystal chce oranžovou (těžší zelenou z modré a žluté, nebo dvě najednou)
	dej(Paprsek, 49.4, -3.6, {"smer": [1, 0]}); zb.append(dej(Zrcadlo, 54.5, -3.6, {"uhel": 3 if Game.diff == 0 else 1, "barvi": true, "pevne": Game.diff == 0})); zb.append(dej(Zrcadlo, 54.5, 4.2, {"uhel": 7 if Game.diff == 0 else 5, "barvi": true, "pevne": Game.diff == 0}))
	dej(Krystal, 57.8, 4.2, {"id": "k3", "barva": ["o", "o", "g"][Game.diff]}); kj = dej(Kalisek, 51.4, 3.4, {"barva": "y"}); kc = dej(Kalisek, 57.2, -3.6, {"barva": "b" if Game.diff == 2 else "r"})
	dej(Brana, 60.5, .5, {"kdyz": "k3"})
	dej(Kasna, 15, -4.4, {}); dej(Kasna, 49.2, 1.8 + 2.0, {})
	kr = dej(Kalisek, 62.4, -2.8, {"barva": "r"}); kb = dej(Kalisek, 64.4, -2.8, {"barva": "b"}); ob = dej(Nacrt, 68.2, .5, {"barva": "p", "id": "ob", "body": [[73.4, 0, 1.4], [78.8, 1.0, .5]], "rychlost": 1.7})
	dej(Vzkaz, 62.6, 2.0, {"stripek": "u32"}); dvere_spolu(83.5, .5)
	nepritel("kanka", 24, .5, {"od": 1}); nepritel("kanka", 53, 2); nepritel("kalamarnik", 56, 1, {"od": 1}); nepritel("letavka", 44, 2, {"od": 2}); nepritel("plivnik", 58.6, 3.8, {"od": 1}); nepritel("letavka", 74, 0, {"od": 2}); nepritel("kanka", 84, 2); nepritel("pichlous", 85, -1, {"od": 1, "trasa": [[82, -2], [88, -2]]})
	rada_kapek(0, .5, 6, .5, 4); rada_kapek(15, .5, 27, .5, 5); rada_kapek(31, .5, 33, .5, 2); kap([[38.2, .5], [40.9, .5], [43.6, .5]]); rada_kapek(50, .5, 58, .5, 4); rada_kapek(70, 1, 77, 1, 4); rada_kapek(82, .5, 87, .5, 3); kap([[41, -2.4], [40.6, -3.4]])
	dej(Pismeno, 41, -3.4, {"cislo": 0}); dej(Pismeno, 73.4, 4.2, {"cislo": 1}); tr = dej(Truhla, 90.8, -2.6, {"obsah": "pismeno", "cislo": 2}); dej(Srdicko, 14.2, 5.0, {}); dej(Cil, 134.6, .4); dej(Kasna, 82.4, 2.6); dej(Kasna, 129, 2.2, {"dosah": 3.4}); dej(Stranka, 111.5, 4.0, {"y": 8.0}); dej(Plosina, 111.5, 4.0, {"model": "plosina_kamen", "y": 8.0, "meritko": .8})
	la = dej(Stoupa, 92, 0, {"start": [93.5, -1, 1.9], "cil": [127, 0, 2.4], "zpet": [90, .5], "y0": -.8, "y1": 12.4, "plocha": [80, -26, 146, 26], "id": "lava"}); for i in 11: if i % 2: kap([[93.5 + i * 3, SCH[i] + 2, 2.0 + i]])
	# hravé slovo: nic neřeší, ale každé písmeno s ním udělá něco jiného
	dej(Slovo, 32.8, -1.9, {"slovo": "LÁVA", "cil": "LÁVA", "id": "hrave", "pis": [.7, 2.7, .3], "tajne": {"K": ["KÁVA", Taj.kava.bind(self)], "H": ["HLAVA", Taj.hlava.bind(self)], "S": ["SLÁVA", Taj.slava.bind(self)]}}); dej(Nosit, 30.6, 2.3, {"model": "pismeno_K", "odstin": "ff7a4d"}); dej(Nosit, 32.0, 2.4, {"model": "pismeno_H", "odstin": "ff7a4d"}); dej(Nosit, 33.4, 2.3, {"model": "pismeno_S", "odstin": "ff7a4d"}); dej(Napoveda, 32.6, -1.0, {"veta": "hrave_1", "nez": "_hrave", "r": 2.6})
func _process(dt: float) -> void:
	super(dt)
	if not _sv and player and u(Vector3(50, 0, .5), 1.8) and not talking: _sv = true; _rozsvit()
	if boss_ and not _zh and is_instance_valid(boss_) and ticho() and hraci.any(func(h): return not h.dead and h.is_on_floor() and h.global_position.x > boss_.c.x - 6.8 and h.global_position.y > boss_.c.y - 1.0): _zh = true; (boss_ as KankaZhasinac).prichod()
## Vypravěč tvrdí, že tu nic není. Kaňkal beze slova rozsvítí sál motýly.
func _rozsvit() -> void:
	scena(Vector3(54, .5, -.5)); zoom = 27.0; await rekni("sk32_1"); var k := objev("kankal", 54.5, -1.0, VOID, "kankal"); await cekej(.6); k.play("mavnuti", .6); await hud.skrtni(); Zvuk.play("promena")
	for i in 16: var q := Motyl.new(); add_child(q); q.global_position = Vector3(54.5 + randf_range(-3, 3), .4 + randf() * 1.2, -1.0 + randf_range(-3, 3)); q.go(Color.from_hsv(i / 16.0, .5, 1)); q.rig.add_child(_lampicka(Color.from_hsv(i / 16.0, .5, 1)) if i % 4 == 0 else Node3D.new())
	st1.sila = 1.0; malba.splash(Vector3(54.5, 0, 0), 26.0); create_tween().tween_property(_slunce, "light_energy", _slunce.light_energy * 1.5, 1.5); k.pose = "jasa"; await cekej(1.2); cam.focus = Vector3(53.6, 4.4, -7.0); zoom = 36.0; await cekej(3.4); cam.focus = Vector3(54, .5, -.5); zoom = 27.0; await cekej(.8); k.pose = "stoj"; k.rotation.y = -.785; await cekej(.6); zmiz(k); herci.erase("kankal"); konec_sceny()
func _lampicka(c: Color) -> OmniLight3D: var o := OmniLight3D.new(); o.light_color = c; o.omni_range = 5.0; o.light_energy = 2.0; return o
func solve(b: Bot) -> void:
	await b.go(6, .5); await b.turn(z[0], 3); await b.flag("k1"); await b.wait(1); await b.go(11, .5); await b.go(14.4, .5)
	await pras.resit(b); await b.go(28.4, .5); await b.wait(1); await b.go(33.4, .5)
	await b.jump(35.5, .5, .5); await b.jump(38.2, .5, .5); await b.jump(40.9, .5, .5); await b.jump(41, -2.9, .5); await b.jump(40.9, .5, .4); await b.jump(43.6, .5, .5); await b.jump(46.3, .5, .5); await b.jump(49.2, .5)
	await b.go(52.6, .5)
	if Game.diff > 0: await b.turn(zb[0], 3, 0.0, 1.2); await b.turn(zb[1], 7, 0.0, -1.2)
	await b.namichej("b" if Game.diff == 2 else "r"); await b.go(54.5, -2.3); await _barvi(b, zb[0]); await b.namichej("y"); await b.go(54.5, 2.9); await _barvi(b, zb[1]); await b.flag("k3")
	await b.go(58, .5); await b.wait(1.4); await b.go(62.4, .6); await b.wait(.3); await b.until(func(): return not talking, 30.0); await b.at(kr, 0, 1.1, true); await b.at(kb, 0, 1.1, true); await b.go(66, .5); await b.brush(68.2, .5); await b.wait(.8)
	await b.hop_on(ob._pl, 68.2, .5, 73.4, 1.4, 73.4, 4.0); await b.go(73.4, 3.6); await b.hop_on(ob._pl, 73.4, 1.4, 78.8, .5, 81.6, .5); await b.dvere(83.5, .5); await b.go(89.4, -1.6); await b.at(tr, -.5, 1.2); await b.wait(1); await b.go(91.0, -.4)
	await b.jump(93.2, -.4, .6)
	for i in range(1, 11): var z := (maxf(SCH[i], SCH[i - 1]) + minf(SCH[i], SCH[i - 1]) + 4.0) * .5; await b.go(91.2 + i * 3, z, .25); await b.jump(93.3 + i * 3, z, .6)
	await b.go(124.2, -.6)
	await b.jump(127, 0, .6); await b.go(133.4, .4, .8)
func _barvi(b: Bot, v: Vec) -> void: for i in 6: if v.bar == "": await b.brush(v.global_position.x, v.global_position.z); await b.wait(.3)      # mávnutí může přerušit kaňka
## Zkouška vzhledu: barevný paprsek.
func zk_paprsek() -> void: zb[0].bar = "r"; zb[1].bar = "y"; for q in zb: q._vzhled()

## Zkouška vzhledu: prasátko nad lávou.
func zk_pr() -> void: player.pick(pras.p.zr[0]); player.dir = Vector3(0, 0, 1); pras._mo[0].hot = true
