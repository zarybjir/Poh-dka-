class_name Chodec
extends RefCounted
## Chůze po břehu: krok po skutečném terénu, svahy, brodění, skok a překážky. Kreslení řeší Rybar a Trava.

const OCI := 1.68      # výška očí
const DREP := 1.02
const TELO := 0.32     # poloměr těla
const CHUZE := 1.75
const BEH := 5.2
const BROD := 1.05     # nejhlubší voda, kterou se dá projít
const TIHA := 13.0
const KMEN := [0.30, 0.30, 0.28, 0.34, 0.17, 0.30] # poloměr kmene plně vzrostlého stromu podle druhu

var w: World
var reg: Region
var dno: Dno
var p := Vector3.ZERO  # chodidla
var vel := Vector3.ZERO
var yaw := 0.0
var sklon := 0.0
var na_zemi := true
var drep := false
var bezi := false
var unava := 0.0       # 0 svěží, 1 bez dechu
var voda := 0.0        # hloubka vody u nohou
var povrch := "trava"  # podle něj zní krok
var strmo := 0.0       # sklon pod nohama
var oci := OCI
var ujito := 0.0
var _faze := 0.0
var _houp := 0.0       # síla houpání hlavy podle rychlosti
var _dopad := 0.0
var _pad := 0.0
var krok_ted := false  # v tomto kroku výpočtu došlápla noha
var dopad_ted := 0.0
var _stromy := {}      # buňka lesa -> strom nebo {}
var stavby: Array = [] # {at, cs, y, zdi, zem, rad} od Tábora
var jesk: Jeskyne      # jeskyně, ve které hráč právě je
var pokaceno: Array = [] # [x, z, …] stromů, které hráč porazil

func setup(sv: World, d: Dno) -> void:
	w = sv
	reg = sv.region
	dno = d

## Výška pod nohama včetně podlahy srubu
func zem(x: float, z: float) -> float:
	if jesk: return jesk.zem(x, z)
	for s: Dictionary in stavby:
		if s.zem.is_empty(): continue
		var q := _do_stavby(s, x, z)
		var f: Array = s.zem
		if q.x > f[0] and q.y > f[1] and q.x < f[2] and q.y < f[3]: return float(s.y) + float(f[4])
	return teren(x, z)

static func _do_stavby(s: Dictionary, x: float, z: float) -> Vector2:
	var d := Vector2(x, z) - (s.at as Vector2)
	return Vector2(d.x * s.cs.x - d.y * s.cs.y, d.x * s.cs.y + d.y * s.cs.x)

## Zeď nebo ohniště v místě těla: o kolik se z ní vysunout, nulový vektor = volno
func _zed(x: float, z: float) -> Vector2:
	if jesk: return Vector2.ZERO
	for s: Dictionary in stavby:
		if Vector2(x, z).distance_to(s.at) > float(s.rad) + 1.0: continue
		var q := _do_stavby(s, x, z)
		for r: Array in s.zdi:
			var b := Vector2(clampf(q.x, r[0], r[2]), clampf(q.y, r[1], r[3]))
			var o := q - b
			if o.length() >= TELO: continue
			if o.length_squared() < 1e-8: # střed těla je uvnitř: ven nejkratší cestou
				var l := [q.x - r[0], r[2] - q.x, q.y - r[1], r[3] - q.y]
				var k: int = l.find(l.min())
				o = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)][k] * (float(l[k]) + TELO)
			else: o = o.normalized() * (TELO - o.length())
			return Vector2(o.x * s.cs.x + o.y * s.cs.y, -o.x * s.cs.y + o.y * s.cs.x)
	return Vector2.ZERO

func ve_zdi(x: float, z: float) -> bool: return jesk.volno(x, z) < 0.2 if jesk else _zed(x, z) != Vector2.ZERO

## Výška terénu, stejná jako kreslený terén; ve vodě dno
func teren(x: float, z: float) -> float:
	if jesk: return jesk.zem(x, z)
	var h := reg.zem_hladka(x, z)
	if reg.is_water(x, z):
		var hl := reg.water_level(x, z)
		return hl - dno.hloubka(x, z) if dno.ok() else minf(h, hl)
	# těsně u vody neleží souš pod hladinou, i když to mapa výšek kvůli zaoblení tvrdí
	var b := reg.mask(x, z).b
	return maxf(h, reg.water_level(x, z) - 0.05) if b > 0.44 else h

func je_voda(x: float, z: float) -> bool: return jesk.hloubka(x, z) > 0.02 if jesk else reg.is_water(x, z)
func hladina(x: float, z: float) -> float: return jesk.hladina(x, z) if jesk else reg.water_level(x, z)
func hloubka(x: float, z: float) -> float:
	if jesk: return jesk.hloubka(x, z)
	return dno.hloubka(x, z) if reg.is_water(x, z) else 0.0

func postav(at: Vector3, kam: float) -> void:
	p = Vector3(at.x, zem(at.x, at.z), at.z)
	vel = Vector3.ZERO
	yaw = kam
	sklon = -0.04
	na_zemi = true
	bezi = false
	drep = false
	_dopad = 0.0
	oci = OCI

## Kmen v místě: [střed, poloměr], nebo prázdné pole
func kmen(x: float, z: float, r: float) -> Array:
	if jesk: return []
	var f := w.forest
	if f == null or f.spec.is_empty(): return []
	var h := Region.NEAR * 0.5
	var ci := int(floorf((x + h) / f.CELL))
	var cj := int(floorf((z + h) / f.CELL))
	for j in range(cj - 1, cj + 2):
		for i in range(ci - 1, ci + 2):
			var t := strom(i, j)
			if t.is_empty() or not stoji(t): continue
			var k: float = KMEN[mini(t.sp, KMEN.size() - 1)] * t.s
			if Vector2(t.p.x - x, t.p.z - z).length() < k + r: return [t.p, k, Vector2i(i, j), t]
	return []

## Strom nesmetla bomba
func stoji(t: Dictionary) -> bool:
	for q: Array in pokaceno: if absf(q[0] - t.p.x) + absf(q[1] - t.p.z) < 0.6: return false
	return reg.rany == null or not reg.rany.any or reg.rany.odstup(t.p.x, t.p.z) > 1.45

func strom(i: int, j: int) -> Dictionary:
	var k := Vector2i(i, j)
	if not _stromy.has(k):
		if _stromy.size() > 4000: _stromy.clear()
		_stromy[k] = w.forest.tree_at(i, j)
	return _stromy[k]

## Posun po zemi z místa a do b; překážky odkloní krok podél sebe
func _posun(a: Vector2, b: Vector2) -> Vector2:
	if jesk: return jesk.posun(a, b, TELO)
	var lim := Region.NEAR * 0.5 - 300.0
	b = b.clamp(Vector2(-lim, -lim), Vector2(lim, lim))
	for n in 2:
		var k := kmen(b.x, b.y, TELO)
		if k.is_empty(): break
		var c := Vector2(k[0].x, k[0].z)
		var o := b - c
		if o.length_squared() < 1e-6: o = a - c
		b = c + o.normalized() * (float(k[1]) + TELO + 0.001)
	for n in 3:
		var o := _zed(b.x, b.y)
		if o == Vector2.ZERO: break
		b += o * 1.001
	if w.buildings and w.buildings.hit_test(Vector3(b.x, zem(b.x, b.y) + 1.0, b.y)):
		# podél zdi: zkusí každý směr zvlášť
		for q: Vector2 in [Vector2(b.x, a.y), Vector2(a.x, b.y), a]:
			if q == a or not w.buildings.hit_test(Vector3(q.x, zem(q.x, q.y) + 1.0, q.y)):
				b = q
				break
	if hloubka(b.x, b.y) > BROD and hloubka(b.x, b.y) >= hloubka(a.x, a.y):
		for q: Vector2 in [Vector2(b.x, a.y), Vector2(a.x, b.y), a]:
			if q == a or hloubka(q.x, q.y) <= BROD:
				b = q
				break
	return b

## smer: páčka (x doprava, y dopředu), skok: stisk
func krok(dt: float, smer: Vector2, skok: bool) -> void:
	krok_ted = false
	dopad_ted = 0.0
	smer = smer.limit_length(1.0)
	var f := Vector2(sin(yaw), -cos(yaw))
	var r := Vector2(cos(yaw), sin(yaw))
	voda = hloubka(p.x, p.z)
	if smer.length() < 0.3 or smer.y < -0.2 or drep: bezi = false
	if unava > 0.98: bezi = false
	var v := (BEH if bezi else CHUZE) * (0.5 if drep else 1.0)
	unava = clampf(unava + (dt / 26.0 if bezi else -dt / 14.0), 0.0, 1.0)
	if voda > 0.15: v *= lerpf(1.0, 0.32, clampf(voda / BROD, 0.0, 1.0))
	# svah: nahoru pomaleji, po příliš prudkém se klouže dolů
	var e := 0.6
	var g := Vector2(teren(p.x + e, p.z) - teren(p.x - e, p.z), teren(p.x, p.z + e) - teren(p.x, p.z - e)) / (2.0 * e)
	strmo = g.length()
	var chce := (f * smer.y + r * smer.x * 0.85) * v
	if smer.y < 0.0: chce *= 0.75
	if na_zemi and voda < 0.1:
		var st := g.dot(chce.normalized()) if chce.length_squared() > 0.001 else 0.0
		if st > 0.0: chce *= clampf(1.0 - 0.62 * st, 0.12, 1.0)
		else: chce *= clampf(1.0 + 0.25 * st, 0.55, 1.0)
		if strmo > 1.15 and jesk == null: # přes 49 stupňů noha neudrží
			var dolu := -g / strmo
			var k := smoothstep(1.15, 1.7, strmo)
			chce -= g / strmo * maxf(chce.dot(g / strmo), 0.0) * k
			chce += dolu * 4.5 * k
	var h := Vector2(vel.x, vel.z)
	h = h.lerp(chce, 1.0 - exp(-dt * (10.0 if na_zemi else 1.2)))
	var a := Vector2(p.x, p.z)
	var b := _posun(a, a + h * dt)
	var sk := (b - a) / maxf(dt, 1e-5)
	if sk.length() < h.length() * 0.98: h = sk
	vel.x = h.x
	vel.z = h.y
	var y := zem(b.x, b.y)
	if na_zemi and skok and voda < 0.6 and not drep and strmo < 1.5:
		vel.y = 4.6
		na_zemi = false
		unava = minf(unava + 0.05, 1.0)
	if na_zemi:
		if p.y - y > 0.55: # hrana: krok do prázdna
			na_zemi = false
			vel.y = 0.0
		else:
			p.y = lerpf(p.y, y, 1.0 - exp(-dt * 22.0))
			vel.y = 0.0
	if not na_zemi:
		vel.y -= TIHA * dt
		p.y += vel.y * dt
		if jesk and vel.y > 0.0 and p.y + oci + 0.15 > jesk.strop(b.x, b.y): vel.y = 0.0
		if p.y <= y:
			dopad_ted = -vel.y
			_dopad = clampf(-vel.y * 0.035, 0.0, 0.5)
			p.y = y
			vel.y = 0.0
			na_zemi = true
	p.x = b.x
	p.z = b.y
	if p.y < y: p.y = y
	var s := h.length()
	if na_zemi and s > 0.2:
		ujito += s * dt
		var q := _faze
		_faze += s * dt / (1.32 if bezi else 0.78) # délka kroku
		krok_ted = int(q) != int(_faze)
	_houp = lerpf(_houp, clampf(s / CHUZE, 0.0, 1.9) if na_zemi else 0.0, 1.0 - exp(-dt * 7.0))
	_dopad = lerpf(_dopad, 0.0, 1.0 - exp(-dt * 7.0))
	var vys := DREP if drep else OCI
	if jesk: vys = clampf(jesk.strop(p.x, p.z) - 0.22, DREP, vys) # pod nízkým stropem se hlava skloní sama
	oci = lerpf(oci, vys, 1.0 - exp(-dt * 9.0))
	if krok_ted or dopad_ted > 0.0: povrch = _povrch()

func _povrch() -> String:
	if voda > 0.04: return "voda"
	if jesk: return "kameni"
	var m := reg.mask(p.x, p.z)
	if w.winter > 0.5 or p.y > w.snezna: return "snih"
	if m.r > 0.45: return "les"
	if m.b > 0.40: return "kameni"
	return "trava"

## Oči: poloha s houpáním kroku a po dopadu; b je natočení pohledu
func pohled() -> Transform3D:
	var a := _faze * PI
	var k := _houp * (1.35 if bezi else 1.0)
	var o := p + Vector3(0, oci - _dopad - absf(sin(a)) * 0.030 * k + 0.012 * k, 0)
	var b := Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, sklon) * Basis(Vector3.FORWARD, sin(a) * 0.0035 * k)
	o += b.x * cos(a) * 0.016 * k
	return Transform3D(b, o)
