class_name Mekky
extends RefCounted
## Měkké postavy: tělo a hlava na pružinách, gumové ruce a nohy, vše se dohání se zpožděním.
## Model má uzly telo, hlava, dlan_l/p, bota_l/p, oko_l/p, usta, rad_l/p (smějící se oči) a pružné přívěsky v_* (vlasy, uši, šála).
## B: [rukáv, ruka, kde končí rukáv, poloměr ramene, poloměr zápěstí, nohavice, noha, kde končí, poloměr nahoře, dole]
const B := {
	"brcal": ["2f6fa8", "8fc65e", .45, .105, .058, "24538a", "24538a", 1.0, .105, .085],
	"skvarek": ["a5305a", "b3345a", .3, .125, .085, "942a55", "942a55", 1.0, .20, .14],
	"rampouch": ["5a55c8", "b9e2f8", .55, .085, .048, "ffffff", "ffffff", .5, .05, .05],
	"kubik": ["2f6fd8", "fbd3b0", .46, .043, .032, "f4f6fa", "fbd3b0", .54, .062, .036],
	"anicka": ["a9cdf6", "fbd0ae", .34, .043, .031, "d62f6c", "fbd0ae", .34, .048, .033],
	"lucinka": ["f58fc0", "fcd2b2", .10, .038, .030, "3b3444", "fcd2b2", .46, .046, .032],
	"jiskra": ["fff0a6", "ffe489", .5, .013, .010, "ffffff", "ffffff", .5, .01, .01],
	"kankal": ["1d1346", "1d1346", .5, .030, .024, "1d1346", "1d1346", .5, .032, .024],
	"kankal_barevny": ["1d1346", "1d1346", .5, .030, .024, "1d1346", "1d1346", .5, .032, .024],
	"sova": ["b9713f", "8a4c2e", .55, .060, .048, "ff9430", "ff9430", .5, .026, .022],
	"jezibaba": ["7d52b0", "eccf9c", .42, .062, .036, "eccf9c", "40304f", .5, .036, .034],
	"zajic": ["d2a377", "d2a377", .5, .042, .036, "d2a377", "d2a377", .5, .060, .044],
	"jezek": ["ffe2b8", "e0a070", .5, .030, .024, "e0a878", "e0a878", .5, .036, .030],
	"zaba": ["93dc3e", "93dc3e", .5, .030, .024, "93dc3e", "93dc3e", .5, .040, .028],
	"permonik": ["3f68b8", "3f68b8", .5, .056, .046, "6b4a86", "6b4a86", .5, .064, .050],
	"snehulak": ["8a5a3c", "8a5a3c", .5, .024, .019, "ffffff", "ffffff", .5, .01, .01],
	"princezna": ["27b5a6", "27b5a6", .5, .044, .046, "fcd0ae", "7d4a30", .45, .036, .042],
	"kral": ["8a4fc0", "fff4e2", .80, .068, .046, "ffcf3a", "fff4e2", .30, .046, .034],
	"mysak": ["f2454a", "9fb0cf", .42, .036, .024, "9fb0cf", "9fb0cf", .5, .032, .026],
	"pernicek": ["c47a3c", "c47a3c", .5, .042, .036, "c47a3c", "c47a3c", .5, .050, .042],
	"vlk": ["8791b0", "8791b0", .5, .130, .098, "ffffff", "ffffff", .5, .01, .01],
	"medved": ["b0713f", "b0713f", .5, .105, .075, "b0713f", "b0713f", .5, .120, .085],
	"rak": ["a8324f", "a8324f", .5, .032, .034, "a8324f", "a8324f", .5, .030, .024]}
## Rozměry odlišné od dětí: vel = měřítko pohybů, ram = [x, dolů od krku], kyc = x, ruka, noha = délky, krok = délka kroku, tuh = tuhost (menší = línější), pusa = otevření v klidu, nat = největší natažení těla. Uzly dar_* se ukážou, až postava dostane, co chtěla.
## pud = pudink: spodek drží na zemi a vršek se kýve, vys = výška pružiny bez hlavy, kyv = síla setrvačnosti a dopadu, tlum = tlumení, vitr = vlání přívěsků v klidu, vlani = zaostávání přívěsků při pohybu, tres = třes strachem, min = nejmenší výška při dopadu, set = jen setrvačnost (jinak kyv), nakl a vyk = největší náklon hlavy a vychýlení krku.
const POVAHA := ["kubik", "anicka", "lucinka"]
const R := {
	"kanka": {"pud": true, "vys": .42, "vel": .8, "tlum": .62, "pusa": .80, "vyk": .45},
	"letavka": {"vys": .22, "vel": .7, "tlum": .7, "pusa": .8, "vitr": 6.0, "vlani": 1.0, "min": .7, "kyv": .6, "vyk": .4},
	"pichlous": {"pud": true, "vys": .36, "vel": .8, "tlum": .62, "pusa": .8, "kyv": .8, "vyk": .4},
	"plivnik": {"pud": true, "vys": .55, "vel": 1.0, "tlum": .55, "vitr": 4.0, "vyk": .4},
	"tlustokanka": {"pud": true, "vys": .80, "vel": 1.2, "kyv": 1.3, "tuh": .8, "tlum": .5, "pusa": .8, "min": .35, "vyk": .4, "set": .9},
	"kalamarnik": {"vel": .75, "pusa": .8, "vitr": 9.0, "vlani": 1.2, "min": .75, "kyv": .7, "vyk": .25, "nakl": .6},
	"velka_kanka": {"pud": true, "vel": 2.0, "kyv": 2.0, "tuh": .62, "tlum": .45, "min": .58, "pusa": .80, "vitr": 4.0, "vyk": .38, "set": 1.0, "nakl": .65},
	"brcal": {"vel": 1.5, "ram": [.30, .10], "ruka": .60, "kyc": .17, "noha": .32, "tuh": .75, "vitr": 9.0, "vlani": 1.0, "kyv": 1.1, "min": .5, "vyk": .35},
	"skvarek": {"vel": 2.0, "ram": [.44, .24], "ruka": .56, "kyc": .38, "noha": .52, "tuh": .6, "tlum": .8, "vitr": 9.0, "vlani": .8, "kyv": 1.1, "min": .70, "tres": .010, "pusa": .75, "vyk": .28, "nakl": .6},
	"rampouch": {"vel": 1.8, "ram": [.30, .14], "ruka": .60, "tuh": .55, "vitr": 14.0, "vlani": .35, "kyv": 1.2, "min": .7, "vyk": .24, "nakl": .6},
	"kubik": {"ram": [.080, .050], "kyc": .050, "kycv": .030}, "anicka": {"ram": [.080, .050], "kyc": .052, "kycv": .020}, "lucinka": {"ram": [.078, .050], "kyc": .050, "kycv": .020},
	"jiskra": {"vel": .36, "ram": [.034, -.004], "ruka": .085, "pusa": .7, "kyv": .3, "nat": 1.35},
	"kankal": {"vel": 1.45, "ram": [.055, .055], "ruka": .56, "kyc": .045, "noha": .47, "tuh": .8, "pusa": .85},
	"kankal_barevny": {"vel": 1.45, "ram": [.055, .055], "ruka": .56, "kyc": .045, "noha": .47, "tuh": .8, "pusa": .8},
	"sova": {"vel": .85, "ram": [.185, .055], "ruka": .20, "kyc": .085, "noha": .17, "min": .72, "nat": 1.35},
	"jezibaba": {"vel": 1.2, "ram": [.150, .065], "ruka": .52, "kyc": .085, "noha": .27, "min": .72, "pusa": .5, "nat": 1.35},
	"zajic": {"vel": .9, "ram": [.095, .045], "ruka": .23, "kyc": .080, "noha": .15, "min": .72, "vitr": 4.0, "vlani": .7, "nat": 1.40},
	"jezek": {"vel": .55, "ram": [.140, .060], "ruka": .280, "kyc": .065, "noha": .11, "min": .70, "nat": 1.30},
	"zaba": {"vel": .85, "ram": [.110, .050], "ruka": .30, "kyc": .085, "noha": .42, "min": .75, "pusa": .5, "nat": 1.50},
	"permonik": {"vel": .9, "ram": [.140, .045], "ruka": .24, "kyc": .090, "noha": .18, "min": .75, "nat": 1.35},
	"snehulak": {"vel": 1.1, "ram": [.170, .130], "ruka": .30, "tuh": .7, "tlum": .7, "kyv": 1.4, "min": .85, "nat": 1.25, "pusa": .45, "vitr": 3.0},
	"princezna": {"vel": 1.25, "ram": [.080, .060], "ruka": .34, "kyc": .050, "noha": .39, "min": .72, "pusa": .4, "nat": 1.35},
	"kral": {"vel": 1.25, "ram": [.150, .060], "ruka": .38, "kyc": .095, "noha": .37, "min": .75, "nat": 1.30},
	"mysak": {"vel": .65, "ram": [.075, .030], "ruka": .17, "kyc": .055, "noha": .135, "min": .72, "vitr": 5.0, "vlani": .5, "nat": 1.30},
	"pernicek": {"vel": .8, "ram": [.095, .040], "ruka": .19, "kyc": .065, "noha": .18, "min": .72, "nat": 1.35},
	"vlk": {"vel": 1.0, "ram": [.270, .170], "ruka": .78, "tuh": .55, "min": .85, "nat": 1.15, "vitr": 3.0},
	"medved": {"vel": 1.2, "ram": [.240, .080], "ruka": .46, "kyc": .170, "noha": .31, "tuh": .6, "min": .82, "nat": 1.25, "kyv": 1.2, "pusa": .5},
	"rak": {"vel": .7, "vys": .24, "ram": [.215, .060], "ruka": .26, "kyc": .100, "noha": .15, "min": .6, "nat": 1.6, "pusa": .5}}
class P3:                                   # tlumená pružina v prostoru
	var x := Vector3.ZERO
	var v := Vector3.ZERO
	var k := 160.0
	var c := 14.0
	func _init(p := Vector3.ZERO, kk := 160.0, cc := 14.0) -> void: x = p; k = kk; c = cc
	func krok(g: Vector3, dt: float) -> Vector3: v += ((g - x) * k - v * c) * dt; x += v * dt; return x
var r: Rig
var u := {}
var tr := {}
var pan := P3.new(Vector3(0, .27, 0), 260, 20)
var krkp := P3.new(Vector3(0, .50, 0), 210, 15)
var nak := P3.new(Vector3.ZERO, 120, 11)    # náklon hlavy
var rl := P3.new(Vector3(.16, .26, .02), 150, 13)
var rp := P3.new(Vector3(-.16, .26, .02), 150, 13)
var nl := P3.new(Vector3(.07, .05, 0), 520, 38)
var np := P3.new(Vector3(-.07, .05, 0), 520, 38)
var vis := {}
var dar := []
var _pp := Vector3.ZERO
var _vv := Vector3.ZERO
var _t := randf() * 10.0
var _ph := 0.0
var _tw := 0.0
var _klid := 0.0
var _nal := 0
var ve := 1.0
var jmeno := ""
var cfg := {}
var p0 := Vector3(0, .27, 0)
var k0 := Vector3(0, .50, 0)
var a0 := Vector3(.165, .275, 0)
var f0 := Vector3(.072, .045, 0)
var maruce := true
var manohy := true
var pud := false
var kyv := 1.0
const INKOUST := ["kankal", "kanka", "letavka", "pichlous", "plivnik", "tlustokanka", "kalamarnik", "velka_kanka"]
const SATY := ["jezibaba", "princezna", "kral", "mysak", "permonik", "brcal", "rampouch"]
const SALA := {"kubik": Color("ff9a2e"), "anicka": Color("e23b6d"), "lucinka": Color("1fbfae")}     # podle šály se děti poznají zdálky
static var _gm := {}
static func guma(d: float) -> ShaderMaterial:
	if _gm.has(d): return _gm[d]
	var o: ShaderMaterial = null
	for i in (Mats.VRSTEV + 1 if d != 1.0 else 1):
		var q := ShaderMaterial.new(); q.shader = preload("res://shaders/guma.gdshader"); q.set_shader_parameter("druh", d); q.set_shader_parameter("vrstva", float(i) / maxi(1, Mats.VRSTEV))
		if o: o.next_pass = q
		else: _gm[d] = q
		o = q
	return _gm[d]
static var _val: ArrayMesh
static func valec() -> ArrayMesh:
	if _val: return _val
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 22; var m := 14
	for j in n + 1: for i in m + 1: var a := TAU * i / m; st.set_normal(Vector3(cos(a), 0, sin(a))); st.set_uv(Vector2(cos(a), sin(a))); st.add_vertex(Vector3(cos(a), float(j) / n, sin(a)))
	for j in n: for i in m: var q := j * (m + 1) + i; for w in [q, q + 1, q + m + 1, q + 1, q + m + 2, q + m + 1]: st.add_index(w)
	_val = st.commit(); _val.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4)); return _val
func _init(rig: Rig, nm: String) -> void:
	r = rig; jmeno = nm; r.m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var mat := guma(1.0 if nm in INKOUST else 0.0 if nm in SALA or nm in SATY else 2.0); var b: Array = B.get(nm, B.kubik)
	for k in ["telo", "hlava", "dlan_l", "dlan_p", "bota_l", "bota_p", "oko_l", "oko_p", "usta", "rad_l", "rad_p", "kridlo_l", "kridlo_p", "usmev"]: u[k] = r.m.find_child(k, true, false)
	for q in r.m.find_children("v_*", "", true, false): vis[q] = [P3.new(Vector3.ZERO, 90, 7), q.transform]
	dar = r.m.find_children("dar_*", "", true, false); cfg = R.get(nm, {}); ve = cfg.get("vel", 1.0); maruce = u.dlan_l != null; manohy = u.bota_l != null; p0 = u.telo.position; k0 = u.hlava.position - Vector3(0, .02, 0) if u.hlava else p0 + Vector3(0, cfg.get("vys", .23 * ve), 0); pud = cfg.get("pud", false); kyv = cfg.get("kyv", 1.0)
	if maruce: a0 = u.dlan_l.position
	if manohy: f0 = u.bota_l.position
	for q in ["kridlo_l", "kridlo_p"]: if u[q]: tr["_" + q] = u[q].transform
	pan.x = p0; krkp.x = k0; rl.x = a0; rp.x = a0 * Vector3(-1, 1, 1); nl.x = f0; np.x = f0 * Vector3(-1, 1, 1)
	var tu: float = cfg.get("tuh", 1.0); for q in [pan, krkp, nak, rl, rp]: q.k *= tu; q.c *= sqrt(tu)
	for q in [krkp, nak]: q.c *= cfg.get("tlum", 1.0)
	if cfg.has("vitr"): for q in vis: var o := float(hash(q.name) % 100) / 100.0; vis[q][0].k = 45.0 + 50.0 * o; vis[q][0].c = 4.5 + 2.5 * o
	if nm in SALA: var kd: Node3D = r.m.find_child("sala", true, false); if kd: sala = Sala.new(); sala.kde = kd; sala.barva = SALA[nm]; r.add_child(sala)
	for k in (["rl", "rp"] if maruce else []) + (["nl", "np"] if manohy else []):
		var q := MeshInstance3D.new(); q.mesh = valec(); q.material_override = mat; r.m.add_child(q); tr[k] = q; var o := 0 if k[0] == "r" else 5
		q.set_instance_shader_parameter("b0", Color(b[o])); q.set_instance_shader_parameter("b1", Color(b[o + 1])); q.set_instance_shader_parameter("pol", Vector3(b[o + 3], b[o + 4], b[o + 2]))
var sala: Sala
func _tube(k: String, a: Vector3, b: Vector3, c: Vector3) -> void: var q: MeshInstance3D = tr[k]; q.set_instance_shader_parameter("ka", a); q.set_instance_shader_parameter("kb", b); q.set_instance_shader_parameter("kc", c)
## Ohyb gumy: délka zůstává, přebytek se vyboulí směrem w.
func _ohyb(a: Vector3, c: Vector3, l: float, w: Vector3) -> Vector3: var d := a.distance_to(c); return (a + c) * .5 + w.normalized() * sqrt(maxf(0.0, l * l - d * d)) * .62
func tick(dt: float) -> void:
	var dt0 := dt; dt = minf(dt, .05); var kr := maxi(1, ceili(dt / (.018 if Game.mobil else .009))); for i in kr: _krok(dt / kr)
	_kresli()
	if sala: sala.krok(dt0)
func _krok(dt: float) -> void:
	_t += dt; var sp := clampf(r.speed, 0.0, 1.0); var ps := r.pose; var gp := r.global_position; var inv := r.global_basis.orthonormalized().inverse()
	var vel := (gp - _pp) / maxf(dt, .0001) if _pp != Vector3.ZERO else Vector3.ZERO; if vel.length() > 30.0: vel = Vector3.ZERO
	_pp = gp; var acc := (vel - _vv); _vv = _vv.lerp(vel, .35); acc = inv * acc
	_ph += dt * (7.0 + 9.5 * sp) if sp > .03 else 0.0
	_klid = _klid + dt if sp < .03 and ps == "stoj" and r.act == "" else 0.0
	var s := sin(_ph); var c := cos(_ph); var d := sin(_t * 2.3); var w := sin(_t * 1.15)
	# výchozí postoj: přenáší váhu, dýchá, rozhlíží se
	var P := Vector3(w * .018, .270 + d * .006, 0); var K := Vector3(w * .006, .500 + d * .012, .008); var H := Vector3(.0, sin(_t * .55) * .22, -w * .06) + r.look
	var A := Vector3(.165 + d * .008, .275 + d * .010, .035); var C := Vector3(-.165 - d * .008, .275 + d * .010, .035)
	var F := Vector3(.072, .045, 0); var G := Vector3(-.072, .045, 0); var kol := Vector3(0, 0, 1)
	match ps:
		"stoj", "beh":
			if sp > .03:
				var kk := r.krok; var od := absf(c)
				P = Vector3(s * .020, .262 + od * .060 * sp, .015 * sp); K = Vector3(-s * .024 * sp, .490 + od * .072 * sp, .095 * sp); H = Vector3(.10 * sp - od * .10, s * .10 * sp, s * .13 * sp) + r.look * .5
				F = Vector3(.060, .045 + maxf(0.0, c) * .135 * sp, s * .185 * kk * sp + .02); G = Vector3(-.060, .045 + maxf(0.0, -c) * .135 * sp, -s * .185 * kk * sp + .02)
				A = Vector3(.170, .335 + maxf(0, -s) * .10 * sp, -s * .20 * sp + .03); C = Vector3(-.170, .335 + maxf(0, s) * .10 * sp, s * .20 * sp + .03)
			elif jmeno in POVAHA and _klid > .9 and (_klid < 6.0 or fmod(_klid, 12.0) > 5.0):
				var e := smoothstep(.9, 1.5, _klid)
				match jmeno:
					"kubik": # ruce v bok, netrpělivě poklepává nohou
						var tk := maxf(0.0, sin(_t * 9.0)) * (1.0 if fmod(_t, 4.0) < 2.2 else 0.0); A = A.lerp(Vector3(.135, .315, .085), e); C = C.lerp(Vector3(-.135, .315, .085), e); K.y += .012; H = Vector3(.10, sin(_t * .55) * .25, 0) + r.look; G += Vector3(-.01, tk * .035, tk * .02)
					"anicka": # pohupuje se a kouká do nebe
						var q := sin(_t * 1.5); P.x += q * .030; K.x += q * .052; H = Vector3(-.20 + q * .03, .38 + sin(_t * .4) * .3, -q * .16) + r.look; A = A.lerp(Vector3(.045 + q * .02, .285, .125), e); C = C.lerp(Vector3(-.045 + q * .02, .285, .125), e); F.y += maxf(0, -q) * .018; G.y += maxf(0, q) * .018
					"lucinka": # ruce za zády, váha na jedné noze
						P.x += .030 * e; K.x += .010 * e; H = Vector3(.02 + d * .015, -.18 + sin(_t * .5) * .3, .13) + r.look; A = A.lerp(Vector3(.075, .300, -.130), e); C = C.lerp(Vector3(-.075, .300, -.130), e); G += Vector3(-.02, 0, .035) * e
			elif _klid > 4.0:
				var q := fmod(_klid - 4.0, 9.0)          # občas se protáhne, poposkočí, podrbe se
				if q < 1.5: var e := sin(q / 1.5 * PI); K.y += e * .035; A = A.lerp(Vector3(.16, .80, .02), e); C = C.lerp(Vector3(-.16, .80, .02), e); H.x -= e * .25
				elif q > 4.0 and q < 5.0: var e := absf(sin((q - 4.0) * TAU)); P.y += e * .07; K.y += e * .08; F.y += e * .06; G.y += e * .06; A.y += e * .12; C.y += e * .12; H.z += sin((q - 4.0) * TAU) * .2
				elif q > 7.0 and q < 8.2: var e := sin((q - 7.0) / 1.2 * PI); C = C.lerp(Vector3(-.17, .82 + sin(_t * 26.0) * .02, .05), e); H.z += e * .28
		"skok": P.y = .275; K = Vector3(0, .540, .01); H.x = -.28; A = Vector3(.24, .74, .02); C = Vector3(-.24, .74, .02); F = Vector3(.075, .10, .12); G = Vector3(-.075, .02, -.13)
		"pad": var f := sin(_t * 20.0) * .05; P.y = .285; K = Vector3(0, .505, .0); H.x = .18; A = Vector3(.32, .66 + f, .0); C = Vector3(-.32, .66 - f, .0); F = Vector3(.10, .07 + f, .07); G = Vector3(-.10, .07 - f, -.04)
		"drep": P = Vector3(s * .02 * sp, .125, -.05); K = Vector3(0, .235 + absf(c) * .02 * sp, .10); H.x = -.30; A = Vector3(.15, .055 + maxf(0, s) * .05, .20 + c * .07 * sp); C = Vector3(-.15, .055 + maxf(0, -s) * .05, .20 - c * .07 * sp); F = Vector3(.10, .045, -.02 - c * .08 * sp); G = Vector3(-.10, .045, -.02 + c * .08 * sp)
		"skluz": P = Vector3(sin(_t * 9.0) * .012, .115, -.17); K = Vector3(0, .175, .17); H = Vector3(-.62, 0, sin(_t * 7.0) * .06); A = Vector3(.12, .13, .44); C = Vector3(-.12, .13, .44); F = Vector3(.08, .11 + absf(s) * .06, -.44); G = Vector3(-.08, .11 + absf(c) * .06, -.44)
		"tlaci": P = Vector3(0, .245, -.08); K = Vector3(s * .01, .44, .10); H.x = .30; A = Vector3(.12, .46, .30); C = Vector3(-.12, .46, .30); F = Vector3(.07, .045 + maxf(0, c) * .06 * sp, -.12 + s * .13 * sp); G = Vector3(-.07, .045 + maxf(0, -c) * .06 * sp, -.12 - s * .13 * sp)
		"nese":
			K.y = .485 + absf(c) * .05 * sp; P.y = .255 + absf(c) * .045 * sp; A = Vector3(.15, 1.03, .03); C = Vector3(-.15, 1.03, .03); H = Vector3(0, 0, s * .08 * sp); F = Vector3(.066, .045 + maxf(0, c) * .11 * sp, s * .15 * r.krok * sp); G = Vector3(-.066, .045 + maxf(0, -c) * .11 * sp, -s * .15 * r.krok * sp)
		"sedi": P.y = .10; K.y = .33 + d * .01; F = Vector3(.09, .05, .24); G = Vector3(-.09, .05, .24); A = Vector3(.17, .09, .06); C = Vector3(-.17, .09, .06)
		"spi": var z := sin(_t * 1.4); P.y = .10; K = Vector3(0, .31 + z * .018, .04); H = Vector3(.55 + z * .06, 0, .25); F = Vector3(.09, .05, .24); G = Vector3(-.09, .05, .24); A = Vector3(.12, .10, .14); C = Vector3(-.12, .10, .14)
		"jasa": var j := absf(sin(_t * 6.5)); P.y = .235 + j * .19; K = Vector3(sin(_t * 6.5) * .03, .46 + j * .23, 0); H = Vector3(-.22, 0, sin(_t * 6.5) * .22); A = Vector3(.24 + j * .03, .82 + j * .14, .0); C = Vector3(-.24 - j * .03, .82 + j * .14, .0); F = Vector3(.08, .045 + j * .15, .03); G = Vector3(-.08, .045 + j * .12, -.05)
		"bublina": P.y = .30; K = Vector3(.0, .50, .06); H.x = -.2; A = Vector3(.28, .44 + d * .05, .08); C = Vector3(-.28, .44 - d * .05, .08); F = Vector3(.09, .15 + w * .03, .09); G = Vector3(-.09, .10 - w * .03, .02)
		"smutny": K = Vector3(0, .462, .05); H = Vector3(.42 + d * .02, 0, w * .08); A = Vector3(.14, .22, .06); C = Vector3(-.14, .22, .06); P.y = .255
		"nitky":                                         # vlečená loutka: trhavě zavěšená za ruce a hlavu
			var z := floorf(_t * 3.0); var e := sin(z * 2.3); K = Vector3(e * .02, .52, 0); P.y = .28; H = Vector3(.35, 0, e * .3); A = Vector3(.26, .78 + e * .05, 0); C = Vector3(-.26, .78 - e * .05, 0); F = Vector3(.06, .02, .02); G = Vector3(-.06, .06, .0)
	if r.talk > 0.0: H += Vector3(sin(_t * 9.0) * .08, sin(_t * 3.1) * .16, sin(_t * 5.0) * .08); C = C.lerp(Vector3(-.24, .47 + sin(_t * 5.0) * .07, .16), .8); K.y += sin(_t * 9.0) * .008
	_tw = lerpf(_tw, 0.0, dt * 8.0)
	if r.act != "":
		var k := clampf(r.act_t / r.act_len, 0, 1)
		match r.act:
			"mavnuti": var q := smoothstep(0, .28, k); var e := smoothstep(.22, .62, k); var a := lerpf(-2.0, 1.25, e); C = C.lerp(Vector3(sin(a) * .34 - .04, lerpf(.80, .26, e), cos(a) * .34), q); A = A.lerp(Vector3(.28, .50, -.12), q); _tw = lerpf(-.55, .75, e) * q; K.z += .05 * e; P.y -= .03 * sin(k * PI); rp.v *= .97
			"zvedni": var q := sin(k * PI); K = K.lerp(Vector3(0, .33, .14), q); P.y -= .06 * q; A = A.lerp(Vector3(.12, .10, .26), q); C = C.lerp(Vector3(-.12, .10, .26), q)
			"hod": var e := smoothstep(.1, .5, k); var g := Vector3(0, lerpf(1.02, .45, e), lerpf(-.12, .34, e)); A = g + Vector3(.13, 0, 0); C = g - Vector3(.13, 0, 0); K.z += lerpf(-.06, .12, e)
			"pouzij": var q := sin(k * PI); C = C.lerp(Vector3(-.08, .46, .34), q); K.z += .05 * q
			"au": var q := 1.0 - k; K += Vector3(0, .02, -.12) * q; H.x += .4 * q; H.z += sin(k * 26.0) * .3 * q; A = A.lerp(Vector3(.32, .62, .02), q); C = C.lerp(Vector3(-.32, .62, .02), q)
	# setrvačnost: části zaostávají za změnou rychlosti
	acc = acc.limit_length(1.4); krkp.v -= Vector3(acc.x * .75, acc.y * .30, acc.z * .75) * float(cfg.get("set", kyv)); rl.v -= acc * .9; rp.v -= acc * .9; nak.v += Vector3(-acc.z, 0, acc.x) * 1.9
	var M := Vector3(-1, 1, 1); P = p0 + (P - Vector3(0, .27, 0)) * ve; K = k0 + (K - Vector3(0, .50, 0)) * ve; A = a0 + (A - Vector3(.165, .275, 0)) * ve; C = a0 * M + (C - Vector3(-.165, .275, 0)) * ve; F = f0 + (F - Vector3(.072, .045, 0)) * ve; G = f0 * M + (G - Vector3(-.072, .045, 0)) * ve
	if ps in ["sedi", "spi"]: var o := Vector3(0, maxf(0.0, p0.y - .27 * ve), 0); P -= o; K -= o; A -= o; C -= o      # dlouhé nohy: dosedne až na zem
	if cfg.has("tres"): K.x += sin(_t * 41.0) * cfg.tres; H.z += sin(_t * 37.0) * cfg.tres * .5
	if pud: P = Vector3(p0.x, p0.y, p0.z); pan.x = p0; pan.v = Vector3.ZERO
	pan.krok(P, dt); krkp.krok(K, dt); nak.krok(H, dt); rl.krok(A, dt); rp.krok(C, dt); nl.krok(F, dt); np.krok(G, dt)
	var vi: float = cfg.get("vitr", 1.0); var vl: float = cfg.get("vlani", 0.0); var lv := inv * _vv * vl
	for q in vis: var z: P3 = vis[q][0]; z.v += Vector3(-lv.z, 0, lv.x) * dt * 6.0; z.v += Vector3(-acc.z * 3.4 + krkp.v.y * dt * -9.0, 0, acc.x * 3.4) + Vector3(0, 0, sin(_t * 2.6 + hash(q.name) % 7) * dt * .8 * vi); z.x = z.x.limit_length(1.1); z.krok(Vector3.ZERO, dt)
func dopad(v: float) -> void: v *= kyv; pan.v.y -= v; krkp.v.y -= v * 1.5; nak.v.x += v * 2.2; rl.v.y -= v * 1.6; rp.v.y -= v * 1.6
func _kresli() -> void:
	var p := pan.x; var k := krkp.x; p.y = maxf(p.y, minf(p0.y, .06 * ve)); var l0 := k0.distance_to(p0); if cfg.has("min"): k.y = maxf(k.y, p.y + l0 * float(cfg.min))
	if cfg.has("vyk"): var h := (Vector3(k.x - p.x, 0, k.z - p.z)).limit_length(l0 * float(cfg.vyk)); k = Vector3(p.x + h.x, k.y, p.z + h.z); krkp.x.x = k.x; krkp.x.z = k.z; nak.x = nak.x.limit_length(cfg.get("nakl", .7))
	var d := k - p
	if cfg.has("nat"): d = d.limit_length(l0 * cfg.nat); k = p + d; krkp.x = k
	var l := maxf(d.length(), l0 * .26); var y := d / l
	# tělo: natahuje se mezi pánví a krkem, objem zůstává
	var tb := Basis(Vector3.UP, _tw * .6); var x := tb * Vector3.RIGHT; x = (x - y * x.dot(y)).normalized(); var z := x.cross(y); var st := l / l0; var sx := clampf(1.0 / sqrt(st), .78, 1.45)
	if pud: st = clampf(d.y / l0, .30, 1.7); sx = clampf(1.0 / sqrt(st), .80, 1.5); u.telo.transform = Transform3D(Basis(tb.x * sx, Vector3(d.x / l0, st, d.z / l0), tb.z * sx), p)
	else: u.telo.transform = Transform3D(Basis(x * sx, y * st, z * sx), p)
	# hlava: míň se naklání než tělo a mačká se při prudkém pohybu
	var hv := clampf(1.0 + (krkp.v.y - pan.v.y) * .045 / ve, .80, 1.22); var hb := Basis.from_euler(Vector3(nak.x.x + y.z * .45, nak.x.y + _tw * .35, nak.x.z - y.x * .5))
	if u.hlava: u.hlava.transform = Transform3D(hb * Basis.from_scale(Vector3(1.0 / sqrt(hv), hv, 1.0 / sqrt(hv)) * (1.55 if Game.bonus("hlavy") else 1.0) * r.hlava_x), k + y * .02)
	if maruce:
		var ram: Array = cfg.get("ram", [.098 * ve, .035 * ve]); var lr: float = cfg.get("ruka", .285 * ve); var mx := lr * 1.26
		var ra: Vector3 = k + x * ram[0] * sx - y * ram[1]; var rb: Vector3 = k - x * ram[0] * sx - y * ram[1]; rl.x = ra + (rl.x - ra).limit_length(mx); rp.x = rb + (rp.x - rb).limit_length(mx)
		var ka := _ohyb(ra, rl.x, lr, Vector3(.7, -.35, -.75)); var kb := _ohyb(rb, rp.x, lr, Vector3(-.7, -.35, -.75)); _tube("rl", ra, ka, rl.x); _tube("rp", rb, kb, rp.x); _ruka(u.dlan_l, rl.x, rl.x - ka, 1.0); _ruka(u.dlan_p, rp.x, rp.x - kb, -1.0)
	if manohy:
		var ky: float = cfg.get("kyc", .055 * ve); var ln: float = cfg.get("noha", .245 * ve); var kv: float = cfg.get("kycv", -.01 * ve); var ha := p + x * ky + y * kv; var hc := p - x * ky + y * kv; _tube("nl", ha, _ohyb(ha, nl.x, ln, Vector3(.25, .1, 1)), nl.x); _tube("np", hc, _ohyb(hc, np.x, ln, Vector3(-.25, .1, 1)), np.x)
		for q in [[u.bota_l, nl, .12], [u.bota_p, np, -.12]]: var f: P3 = q[1]; q[0].transform = Transform3D(Basis.from_euler(Vector3(clampf(((f.x.y - f0.y) * 3.2 - f.v.z * .06) / ve, -.7, .9), q[2], 0)), f.x)
	if u.kridlo_l: var w := sin(_t * r._flap) * r._amp; for q in [["kridlo_l", w], ["kridlo_p", -w]]: var o: Transform3D = tr["_" + q[0]]; u[q[0]].transform = Transform3D(o.basis * Basis.from_euler(Vector3(0, 0, q[1])), o.origin)
	for q in vis: var o: Transform3D = vis[q][1]; var e: Vector3 = vis[q][0].x; q.transform = Transform3D(o.basis * Basis.from_euler(e), o.origin)
	if dar and not r.has_meta("dil"): var o := r.get_parent(); var je: bool = not (o and "done" in o and "p" in o and o.p.has("chce") and not o.done); for q in dar: q.visible = je
	var rad: bool = r.pose == "jasa"
	for q in ["l", "p"]:
		var o: Node3D = u["oko_" + q]; var h: Node3D = u["rad_" + q]; if h: h.visible = rad
		if o: o.visible = not (rad and h); o.scale = Vector3(1.0, r.mrk * (1.18 if r.pose in ["skok", "pad"] else 1.0), 1.0)
	if u.usta: var m: float = .28 + .85 * absf(sin(_t * 13.0)) if r.talk > 0.0 else (1.15 if rad or r.pose in ["skok", "pad"] else cfg.get("pusa", .30)); var q: Vector3 = u.usta.scale; u.usta.scale = q.lerp(Vector3(lerpf(1.08, .86, m), m, 1), .3); if u.usmev: u.usmev.visible = m < .4; u.usta.visible = m >= .4
	r._y = k.y - k0.y
func _ruka(q: Node3D, p: Vector3, d: Vector3, s: float) -> void: var y := -d.normalized(); var z := Vector3(-s * .25, 0, 1); z = (z - y * z.dot(y)).normalized(); q.transform = Transform3D(Basis(y.cross(z), y, z), p)
