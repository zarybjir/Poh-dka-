class_name Sipky
extends Control
## Šipka na kraji obrazovky k dítěti, které se zatoulalo mimo obraz. Kroužek kolem tváře ubývá, a když zmizí, přinese dítě zpátky bublina.
var L: Level
var _i := {}      # hráč → obrázek tváře
func _ready() -> void: Ui.full(self); mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(_dt: float) -> void:
	for h in _i.keys(): if not L.zat.has(h): _i[h].queue_free(); _i.erase(h)
	for h in L.zat: if not _i.has(h): var t := Ui.icon(h.kdo, 104); add_child(t); _i[h] = t
	visible = not L.talking; if not _i.is_empty() or _bylo: queue_redraw()
	_bylo = not _i.is_empty()
var _bylo := false
func _draw() -> void:
	for h in _i:
		var c := L.cam; var s := size; var q: Vector3 = h.global_position + Vector3.UP * .6 - c.target; var d := Vector2(q.dot(Kamera.right()), -q.dot(Kamera.up_dir()) - q.y * .8).normalized(); var m := s * .5 - Vector2(130, 130)
		var k := minf(m.x / maxf(absf(d.x), .001), m.y / maxf(absf(d.y), .001)); var o := s * .5 + d * k; var n := d.orthogonal(); var pu := 1.0 + .06 * sin(Time.get_ticks_msec() * .008)
		draw_circle(o, 66.0 * pu, Color(1, .97, .88)); var b: Color = Game.HRAC_C[h.por % 3]; draw_arc(o, 66.0 * pu, -PI / 2, -PI / 2 + TAU * clampf(1.0 - L.zat[h] / Level.NAVRAT, 0.0, 1.0), 40, b, 11.0, true)
		draw_colored_polygon(PackedVector2Array([o + d * 122.0 * pu, o + d * 80.0 + n * 34.0, o + d * 80.0 - n * 34.0]), Color(.27, .16, .27)); draw_colored_polygon(PackedVector2Array([o + d * 112.0 * pu, o + d * 84.0 + n * 23.0, o + d * 84.0 - n * 23.0]), b); _i[h].position = o - Vector2(52, 52)
