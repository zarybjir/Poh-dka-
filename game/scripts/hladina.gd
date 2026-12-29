class_name Hladina
extends Field
## Vodní plocha jako místo k přistání: všude, kde je dost vody pro plováky.

static func new_for(r: Region) -> Hladina:
	var h := Hladina.new()
	h.reg = r
	h.name = "Voda"
	h.length = 1e5
	return h

## Vzdálenost od břehu v metrech, nejvýš 48; záporná na souši
func shore(x: float, z: float) -> float:
	if maxf(absf(x), absf(z)) > Region.NEAR * 0.5 - 8.0: return -48.0
	return (reg.mask(x, z).b - 0.5) * 96.0

func height(p: Vector3) -> float: return reg.water_level(p.x, p.z)
## Hladina i s vlnami
func vyska(x: float, z: float) -> float: return reg.water_level(x, z) + reg.vlna(x, z)
func over(p: Vector3, _margin := 0.0) -> bool: return shore(p.x, p.z) > 1.0
func blocks(_p: Vector3) -> bool: return false
func local(p: Vector3) -> Vector3: return Vector3(length * 0.5, p.y - height(p), 0.0)
