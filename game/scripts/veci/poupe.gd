class_name Poupe
extends Nacrt
## Bílé poupě: volný náčrt bez předepsané barvy. Každá barva z něj udělá něco jiného a jde ho kdykoli přebarvit.
## h = výška vodotrysku nebo schodiště, delka a osa = most, body = let obláčku, v = odraz, smer = kam vedou schody. Po obarvení platí příznak "<id>_<barva>".
func setup() -> void:
	p.barva = ""; gh = Node3D.new(); add_child(gh); m = Mats.model("poupe"); gh.add_child(m); reach = .5; _ic = Node3D.new(); add_child(_ic)
	if not p.has("h"): p.h = 2.4
func _gh() -> float: return p.h
func live(fx: bool, k := "") -> void: super(fx, k); _priznak(); if fx: L.jiskra_say("poupe_2", true)
func _undo() -> void: super(); _priznak()
func _priznak() -> void:
	if id != "": for k in Game.SHAPE: L.set_flag("%s_%s" % [id, k], k == bar)
	if bar == "o": L.lamps.append(self)      # u ohýnku se ukážou skryté kresby
	else: L.lamps.erase(self)
func _porad() -> void: pass
func tick(dt: float) -> void:
	super(dt); if not done and gh: gh.rotation.z = sin(t * 1.3) * .05; gh.rotation.x = cos(t * 1.1) * .04
