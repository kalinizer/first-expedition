extends SceneTree
## The blows and falls of the live figures, as pictures and as numbers.
## godot --path . --script res://tests/BlowSheet.gd -- [man woman goblin hob chief] [check] [tempers]     (tempers: who somebody is in a blow; check: numbers only, also headless)
var _run: RefCounted
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	_run = load("res://tests/BlowSheetRun.gd").new()
	await _run.run(self, OS.get_cmdline_user_args())
	quit()
