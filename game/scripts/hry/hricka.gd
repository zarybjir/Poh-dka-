class_name Hricka
extends Vec
## Dětská hra z dvorku, kterou Vypravěč z pohádky škrtl. Společný základ: zóna, konec, slovo a dohrání automatem.
## zona [x0,z0,x1,z1] = kde se hraje. id = příznak, který se po dohrání zapne.
var hotovo := false
var _rek := false
var rec := ""              # pravidlo hry, Jiskra ho zopakuje, když se hráč nehýbe z místa
func v_zone(h: Hrac) -> bool: var z: Array = p.zona; var g := h.global_position; return not h.dead and g.x > z[0] and g.x < z[2] and g.z > z[1] and g.z < z[3] and absf(g.y - global_position.y) < 2.5
func hraji() -> Array: return L.pesi().filter(v_zone)
## Uvítání: poprvé, když někdo přijde a nikdo zrovna nemluví.
func uvod(k: String) -> bool:
	if not _rek and L.ticho(): _rek = true; rec = k; L.jiskra_say(k); L.rada(k, id)
	return _rek
## Krátké zvolání postavy, hra kvůli němu nestojí.
func zvolej(k: String) -> void:
	if Zvuk.who(k) == "vypravec": L.hud.pas(k, Zvuk.say(k))
	else: L.hud.whisper(k, Zvuk.say(k))
func vyhra(g: Vector3) -> void:
	if hotovo: return
	hotovo = true; Zvuk.play("vyreseno"); L.fountain(g + Vector3.UP); L.solved(self, 9.0, false); flag()
func kruh_na_zemi(r: float, sir := .12) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var t_ := TorusMesh.new(); t_.inner_radius = r - sir; t_.outer_radius = r; t_.rings = 28; t_.ring_segments = 6; q.mesh = t_; q.scale.y = .35; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return q
## Automat hru dohraje.
func resit(_b: Bot) -> void: pass
