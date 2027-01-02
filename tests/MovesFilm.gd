extends SceneTree
## Sixty seconds with every movement there is, for people to judge: godot --path . --resolution 1280x720 --fixed-fps 30 --write-movie out.avi --script res://tests/MovesFilm.gd
var _film: RefCounted
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	_film = load("res://tests/MovesFilmRun.gd").new()
	_film.run(self)
