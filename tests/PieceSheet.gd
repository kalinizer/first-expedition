extends SceneTree
## Modelled pieces one beside the other, with the world's own material, to look at. Needs a window.
##   godot --path . --script res://tests/PieceSheet.gd -- <out.png> <names, separated by commas, or a beginning with a *> [turn in degrees] [metres between] [wet 0..1] [snow 0..1]
var _run: RefCounted


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_run = load("res://tests/PieceSheetRun.gd").new()
	await _run.run(self)
	quit()
