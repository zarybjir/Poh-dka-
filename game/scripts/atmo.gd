class_name Atmo
## Zrcadlo shaders/atmo.gdshaderinc pro výpočty na CPU.

const BR := Vector3(5.8e-6, 13.6e-6, 33.1e-6)
const BO := Vector3(0.65e-6, 1.88e-6, 0.085e-6)
const HR := 8000.0
const HM := 1400.0
const RE := 6371000.0

static func _ch(x: float, mu: float) -> float:
	var c := sqrt(1.5707963 * x)
	if mu >= 0.0: return c / ((c - 1.0) * mu + 1.0)
	var s := sqrt(maxf(0.0, 1.0 - mu * mu))
	return minf(2.0 * c * exp(minf(x - x * s, 30.0)) * sqrt(maxf(s, 0.001)) - c / ((c - 1.0) * (-mu) + 1.0), 1e4)

static func _e(v: Vector3) -> Vector3:
	return Vector3(exp(v.x), exp(v.y), exp(v.z))

static func sun_trans(h: float, mu: float, bm: float) -> Vector3:
	h = maxf(h, 0.0)
	var r := HR * exp(-h / HR) * _ch((RE + h) / HR, mu)
	var m := HM * exp(-h / HM) * _ch((RE + h) / HM, mu)
	return _e(-(BR + BO) * r - Vector3.ONE * bm * 1.1 * m)

static func radiance(h0: float, d: Vector3, s: Vector3, bm: float) -> Vector3:
	var mu := d.y
	var r0 := RE + h0
	var rt := RE + 70000.0
	var b := r0 * mu
	var t1 := -b + sqrt(maxf(b * b - r0 * r0 + rt * rt, 0.0))
	var c := d.dot(s)
	var pr := 0.0596831 * (1.0 + c * c)
	var g := 0.76
	var pm := 0.0795775 * (1.0 - g * g) / pow(maxf(1.0 + g * g - 2.0 * g * c, 1e-4), 1.5)
	var od := Vector3.ZERO
	var L := Vector3.ZERO
	var tp := 0.0
	for i in 20:
		var f := (i + 1.0) / 20.0
		var t := t1 * f * f
		var dt := t - tp
		var tm := (t + tp) * 0.5
		tp = t
		var h := maxf(sqrt(r0 * r0 + tm * tm + 2.0 * r0 * tm * mu) - RE, 0.0)
		var up := (Vector3(0, r0, 0) + d * tm).normalized()
		var dr := exp(-h / HR)
		var dm := exp(-h / HM)
		var ex := (BR * dr + BO * dr + Vector3.ONE * bm * 1.1 * dm) * dt
		var T := _e(-(od + ex * 0.5))
		od += ex
		var us := up.dot(s)
		var st := sun_trans(h, us, bm)
		var ms := (BR * dr + Vector3.ONE * bm * dm) * 0.0795775 * 0.55 * sun_trans(h, maxf(us, 0.0) * 0.8 + 0.2, bm) * smoothstep(-0.12, 0.25, us)
		L += T * ((BR * dr * pr + Vector3.ONE * bm * dm * pm) * st + ms) * dt
	return L
