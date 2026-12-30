extends SceneTree
## Which habits change a fight, and by how much: the same people, floor and luck, with and without them. A report, not a test.
##   godot --headless --path . --script res://tests/WayTrial.gd -- <floor> <level> <fights> <first seed> <stars> <what>...
## what: plain, or way=number, or way@sort=number, several joined by commas; folk ways the same way.


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/WayTrialRun.gd").new().run(OS.get_cmdline_user_args())
	quit()
