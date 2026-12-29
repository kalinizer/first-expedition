extends TestCase
## What living in the settlement does to it: seen, never a rule.


func title() -> String:
	return "The settlement looks lived in"


func run() -> void:
	await _ground()
	finished = true


func _ground() -> void:
	var s: GameSession = account(61)
	var g: Node = suite.root.get_node("GameState")
	var kept: Variant = g.session
	g.session = s
	var before: PackedByteArray = bytes(s)
	var c: ThreeTerraceCitadel = (load("res://render/citadel/ThreeTerraceCitadel.tscn") as PackedScene).instantiate()
	suite.root.add_child(c)
	c.fit_layout()
	c.show_built(s.citadel.levels)
	var m: ShaderMaterial = CitadelKit.citadel_material()
	check(m.get_shader_parameter("ground") != null, "the floors read what has been painted on the ground")
	var area: Vector4 = m.get_shader_parameter("ground_area")
	var inside: bool = true
	for id: String in ThreeTerraceCitadel.PADS:
		var at: Vector3 = ThreeTerraceCitadel.PADS[id]["at"]
		inside = inside and (at.y < 0.0 or Rect2(area.x, area.y, area.z, area.w).has_point(Vector2(at.x, at.z)))
	check(inside, "and every station lies inside the picture")
	var painted: Array = c._worn.duplicate(true)
	c.show_built(s.citadel.levels)
	check(c._worn == painted, "nothing is painted again while nothing changes")
	var more: Dictionary = s.citadel.levels.duplicate()
	more["quarters"] = 1
	c.show_built(more)
	check(c._worn != painted, "a new building is a new way to walk")
	check(bytes(s) == before, "and the account is the same to the byte")
	c.free()
	check(m.get_shader_parameter("ground") == null, "a settlement that is gone leaves no picture behind")
	g.session = kept
