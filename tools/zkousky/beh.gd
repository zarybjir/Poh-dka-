extends "base.gd"
# cely pruchod automatem ve skutecne rychlosti scen
func make(_r := true) -> void:
	Game.args.sceny = "1"; await super(false)
func run() -> void:
	l.useky.projdi(b)
	while not l.finished and b.fail == "" and l.time < 700.0: await get_tree().physics_frame
	log_("HOTOVO %s fail=%s" % [l.finished, b.fail]); b.release()
