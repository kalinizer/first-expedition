extends SceneTree
## Every blow and stance of data/stances.json as pictures: godot --path . --script res://tests/StanceSheet.gd -- <out.png> <man|woman|star|goblin> [raw] name[:layer+layer]...
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	await load("res://tests/StanceSheetRun.gd").new().run(self, OS.get_cmdline_user_args())
	quit()
