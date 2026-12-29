extends SceneTree
## Prints a sheet of generated people, to judge faces by eye. Needs a display.
##   godot --path . --script res://tests/Crowd.gd -- <crowd|moods|sliders|cast|hair|outfits|looks|close> <out.png> [seed]

var _work: RefCounted                 # held on to, or it is gone before it starts


func _initialize() -> void:
	_work = (load("res://tests/CrowdSheet.gd") as GDScript).new()
	_work.call_deferred("run", self)          # a main script cannot name classes that use autoloads
