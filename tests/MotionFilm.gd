extends SceneTree
## Films the same walk with Apex Motion (below) and without (above), from the side: godot --path . --resolution 960x540 --fixed-fps 60 --write-movie out.avi --script res://tests/MotionFilm.gd
var _film: RefCounted               # held on to, or it is gone at its first await
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	_film = load("res://tests/MotionFilmRun.gd").new()
	_film.run(self)
