class_name Pavouk
extends RefCounted
## Jeskynní pavouk: tělo a osm nohou. Každá noha stojí na místě, dokud ji pohyb těla nepřetáhne, pak udělá krok; kolena se dopočítají.

const KYC := [Vector2(0.125, 0.14), Vector2(0.13, 0.085), Vector2(0.13, 0.03), Vector2(0.125, -0.025)] # do strany a dopředu
const DOSAH := [Vector2(0.42, 0.62), Vector2(0.66, 0.26), Vector2(0.66, -0.16), Vector2(0.46, -0.60)]
const L1 := 0.34
const L2 := 0.33
const L3 := 0.30

static func uzel(w: World, kralovna := false) -> Node3D:
	var n := Node3D.new()
	var o := {barva = Vector3(0.95, 0.42, 0.34), drsnost = 1.35} if kralovna else {barva = Vector3(1.35, 1.25, 1.15)}
	var t := Node3D.new()
	t.name = "Telo"
	n.add_child(t)
	for k: String in ["pavouk_telo", "pavouk_chlupy"]: t.add_child(Stavby.nalez(w, k, o))
	t.add_child(Stavby.nalez(w, "pavouk_oci", {barva = Vector3(1.0, 1.0, 1.0), zar = Vector3(0.10, 0.012, 0.004) / maxf(w.base_exposure, 0.3)}))
	for i in 8:
		for k: String in ["pavouk_stehno", "pavouk_holen", "pavouk_chodidlo"]:
			var c := Stavby.nalez(w, k, o)
			c.name = "%s%d" % [k.substr(7), i]
			n.add_child(c)
			if k != "pavouk_chodidlo":
				var ch := Stavby.nalez(w, "pavouk_chlup_nohy", o)
				ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				c.add_child(ch)
	return n

static func _clanek(m: Node3D, a: Vector3, b: Vector3, s: float) -> void:
	var d := b - a
	var l := d.length()
	if l < 1e-4: return
	m.global_transform = Transform3D(Basis.looking_at(d / l, Vector3.UP if absf(d.y / l) < 0.97 else Vector3.RIGHT) * Basis.from_scale(Vector3(s, s, l)), a)

## z je záznam zvířete, c chůze (výška země)
static func poza(z: Dictionary, c: Chodec, dt: float, t: float) -> void:
	var n: Node3D = z.n
	var s: float = z.s
	var f := Vector3(sin(z.yaw), 0, cos(z.yaw))
	var pr := Vector3(f.z, 0, -f.x)
	var mr: bool = z.stav == "mrtvy"
	var u: float = z.pad * z.pad * (3.0 - 2.0 * z.pad)
	var vy: float = (0.30 + 0.012 * sin(t * 2.2 + float(z.rozt) * 9.0)) * s * (1.0 - 0.45 * u)
	var uz: float = z.get("vypad", 0.0) # před výpadem se zadek přikrčí a přední nohy zvednou
	var y0 := (c.teren(z.p.x + f.x * 0.3 * s, z.p.z + f.z * 0.3 * s) + c.teren(z.p.x - f.x * 0.3 * s, z.p.z - f.z * 0.3 * s)) * 0.5
	z.ty = lerpf(float(z.get("ty", y0)), y0, 1.0 - exp(-dt * 10.0))
	var b := Basis(Vector3.UP, z.yaw) * Basis(Vector3.RIGHT, -0.42 * uz) * Basis(Vector3.BACK, PI * 0.96 * u)
	var o := Vector3(z.p.x, float(z.ty) + vy, z.p.z)
	(n.get_node("Telo") as Node3D).global_transform = Transform3D(b.scaled(Vector3.ONE * s), o)
	if not z.has("nohy"):
		z.nohy = []
		for i in 8: z.nohy.append({p = Vector3.INF, a = Vector3.ZERO, b = Vector3.ZERO, t = 1.0})
	for i in 8:
		var st := 1.0 if i < 4 else -1.0
		var k := i % 4
		var N: Dictionary = z.nohy[i]
		var h: Vector3 = o + b * (Vector3(st * KYC[k].x, 0.0, KYC[k].y) * s)
		var cil: Vector3 = Vector3(z.p.x, 0, z.p.z) + (pr * st * DOSAH[k].x + f * DOSAH[k].y) * s + f * float(z.v) * 0.10
		cil.y = c.teren(cil.x, cil.z)
		if c.jesk and c.jesk.volno(cil.x, cil.z) < 0.03: # noha se opře o stěnu
			cil = cil.lerp(Vector3(h.x, cil.y, h.z), 0.45) + Vector3(0, 0.22 * s, 0)
		var pata: Vector3
		if mr:
			# mrtvý pavouk leží na zádech a nohy se skrčí k sobě
			pata = o + (pr * -st * 0.10 + f * DOSAH[k].y * 0.25) * s * u + Vector3(0, 0.30 * s * u, 0)
			if N.p.is_finite(): pata = (N.p as Vector3).lerp(pata, u)
		else:
			if not N.p.is_finite(): N.p = cil
			if N.t >= 1.0 and N.p.distance_to(cil) > (0.16 if (i + k) % 2 == 0 else 0.21) * s:
				var so: Dictionary = z.nohy[(i + 4) % 8]
				if so.t >= 0.6 or N.p.distance_to(cil) > 0.4 * s:
					N.a = N.p
					N.t = 0.0
			if N.t < 1.0:
				N.t = minf(N.t + dt * (7.0 + 2.2 * float(z.v)), 1.0)
				N.p = (N.a as Vector3).lerp(cil, N.t) + Vector3(0, 0.12 * s * sin(PI * N.t), 0)
			pata = N.p
			if k == 0 and uz > 0.0: pata = pata.lerp(h + (f * 0.45 + pr * st * 0.18 + Vector3(0, 0.42 + 0.05 * sin(t * 30.0 + i), 0)) * s, uz)
		# koleno a kotník: články v rovině nohy, koleno nahoru
		var d := pata - h
		var vod := Vector3(d.x, 0, d.z)
		var sm := vod.normalized() if vod.length() > 0.01 else pr * st
		var nah := Vector3.UP * (1.0 - 1.6 * u)
		var kot := pata + (nah * 0.78 - sm * 0.30).normalized() * L3 * s * (0.8 if u < 0.5 else 0.6)
		var e := kot - h
		var l := clampf(e.length(), 0.05 * s, (L1 + L2) * s * 0.995)
		kot = h + e.normalized() * l
		var al := acos(clampf((L1 * L1 * s * s + l * l - L2 * L2 * s * s) / (2.0 * L1 * s * l), -1.0, 1.0))
		var osa := e.normalized().cross(nah)
		var kol := h + e.normalized().rotated(osa.normalized() if osa.length() > 0.01 else pr, al) * L1 * s
		_clanek(n.get_node("stehno%d" % i), h, kol, s)
		_clanek(n.get_node("holen%d" % i), kol, kot, s)
		_clanek(n.get_node("chodidlo%d" % i), kot, pata, s)
