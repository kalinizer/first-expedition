extends SceneTree
## Close pictures of the hands and what is in them, for looking at a grip from every side. Needs a window.
##   $GODOT --path . --script res://tools/dev/Hands.gd -- /tmp/hands.jpg "m+main_sword+off_kite;w+main_bow" "ready@1,attack@0.3" "r0,r90,l0,l180,b0"
## Rows: m or w for a man or a woman, or the layer of another body, then the layers. States: name and seconds into it. Views: r or l hand or b for the body, and from which side in degrees.
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	load("res://tools/dev/HandsRun.gd").go(self)          # apart, because the autoloads are not there yet when this file is read
