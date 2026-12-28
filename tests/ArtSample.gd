extends "res://tests/Drive.gd"
## Test only. Drive.gd plus one plan line, which swaps the art sample into the running fight:
##   swap <k>        k = screen pixels per art pixel. The first run installs the crowd, later ones only change k.
## The sheets are read from res://docs/art/sample/. Nothing in the game or in assets/ is changed.


func _step(t: String, gs: Node) -> void:
	var w: PackedStringArray = t.split(" ", false)
	if w[0] != "swap":
		await super._step(t, gs)
		return
	var view: Node = _find_view(root)
	if view == null:
		printerr("TIMEOUT no fight on screen for swap")
		return
	var script: GDScript = load("res://tests/ArtSampleCrowd.gd")
	if view.people.get_script() != script:
		var old: Node3D = view.people
		var source: MultiMesh = (old.get_child(0) as MultiMeshInstance3D).multimesh
		var mine: Node3D = script.new()
		view.add_child(mine)
		mine.fit_to_pitch(50.0)
		view._cast_shadows(mine)
		# the old crowd and the shadows it cast would stand frozen on the field
		old.visible = false
		for n: Node in view.get_children():
			if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh == source:
				(n as MultiMeshInstance3D).visible = false
		view.people = mine
		old.queue_free()
	view.people.screen_px = float(w[1])
	await _frames(3)
	print("  sample on screen: ", view.people.seen)


func _find_view(n: Node) -> Node:
	if n is Node3D and n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("ArenaView.gd"):
		return n
	for c: Node in n.get_children():
		var found: Node = _find_view(c)
		if found != null:
			return found
	return null
