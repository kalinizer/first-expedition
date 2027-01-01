extends SceneTree
## Every mood on the faces as a fight and the base show them (the lighter copy), from close by, and eyes and heads that turn. Needs a window.
##   $GODOT --path . --script res://tools/dev/Faces.gd -- /tmp/faces.jpg [distance]
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tools/dev/FacesRun.gd").go(self)          # apart, because the autoloads are not there yet when this file is read
