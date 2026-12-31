extends SceneTree
## Films one real fight close to the squad: godot --path . --resolution 960x720 --fixed-fps 60 --write-movie out.avi --script res://tests/FightFilm.gd -- floor from seconds before|apex
var _run: RefCounted
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	_run = load("res://tests/FightFilmRun.gd").new()
	await _run.run(self)
	quit()
