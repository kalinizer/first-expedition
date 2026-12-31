extends SceneTree
## Counts what looks stupid in whole fights, for everybody, at every step. Nobody gives an order.
##   godot --headless --path . --script res://tests/Dumb.gd -- FLOOR LEVEL STARS SEED COUNT [show]
## tools/dev/dumb.sh runs a spread of floors at once and adds up. It must not name a class of the project here.

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/DumbRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
