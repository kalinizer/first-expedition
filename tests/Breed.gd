extends SceneTree
## Judges ways of fighting for tools/dev/breed.py, which breeds them. Reads candidates from a file, one JSON object a line:
## {"id": n, "ways": {sort: {way: value}}, "folk": {way: value}, "fights": [[floor, level, stars, seed], ...]}, and prints one BRED line each.
##   godot --headless --path . --script res://tests/Breed.gd -- <file>


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tests/BreedRun.gd").new().run(OS.get_cmdline_user_args()[0])
	quit()
