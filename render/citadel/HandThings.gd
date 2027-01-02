class_name HandThings extends Node3D
## What people at home have in their hands while they do something with them: a bowl and a spoon, a cup, a shirt and a needle, a whetstone,
## a cloth over a bucket. Each goes where the palm is in this picture, so it is never beside the hand.

const OF: Dictionary = {"do_eat": ["bowl", "spoon"], "do_drink": ["", "cup"], "do_mend": ["shirt", "needle"], "do_whet": ["stone", ""], "do_wash": ["rag", "bucket"], "lamp": ["", "lamp"]}

var _has: Dictionary = {}              # who -> {state, left: Node3D, right: Node3D}


func hold(who: String, state: String, figures: LiveFigures, at: Vector3, face: Vector2) -> void:
	var h: Dictionary = _has.get(who, {})
	if h.get("state", "") != state:
		drop(who)
		if not OF.has(state):
			return
		h = {"state": state, "left": _made(OF[state][0]), "right": _made(OF[state][1])}
		_has[who] = h
	if h.is_empty():
		return
	var turn: float = atan2(face.x, face.y)
	for left: bool in [true, false]:
		var n: Node3D = h["left" if left else "right"]
		if n == null:
			continue
		var palm: Vector3 = figures.palm(who, left)
		if n.get_meta("what") == "bucket":
			palm = at + Vector3(face.x, 0, face.y).normalized() * 0.62
		n.visible = palm.is_finite()
		if n.visible:
			n.global_position = palm
			n.rotation.y = turn


func drop(who: String) -> void:
	if _has.has(who):
		for side: String in ["left", "right"]:
			if _has[who][side] != null:
				(_has[who][side] as Node3D).queue_free()
		_has.erase(who)


func _made(what: String) -> Node3D:
	if what == "":
		return null
	var k: CitadelKit = CitadelKit.new()
	match what:
		"bowl":
			k.drum(Vector3(0, -0.01, 0.03), 0.05, 0.1, 0.07, "planks_dark", "canvas", 9)
		"spoon":
			k.box_between(Vector3(0, 0, 0), Vector3(0.05, 0.03, -0.14), 0.014, 0.014, "planks_dark")
			k.box(Vector3(0.05, 0.02, -0.15), Vector3(0.035, 0.014, 0.045), "planks_dark")
		"cup":
			k.drum(Vector3(0, -0.06, 0.01), 0.042, 0.048, 0.12, "iron", "coal", 9)
		"shirt":
			k.box(Vector3(-0.05, -0.035, 0.03), Vector3(0.27, 0.03, 0.22), "canvas", "canvas")
			k.box(Vector3(-0.05, -0.2, 0.15), Vector3(0.25, 0.17, 0.025), "canvas", "canvas")
		"needle":
			k.box_between(Vector3.ZERO, Vector3(0.05, 0.0, 0.03), 0.008, 0.008, "iron")
		"stone":
			k.box(Vector3(-0.02, -0.05, 0.0), Vector3(0.13, 0.03, 0.045), "wall_top", "wall_top")
		"rag":
			k.box(Vector3(-0.04, -0.07, 0.02), Vector3(0.16, 0.045, 0.11), "canvas", "canvas")
		"lamp":                          # a ring to hold it by, a roof, four bars and the flame
			k.box(Vector3(0, -0.09, 0), Vector3(0.03, 0.08, 0.03), "iron")
			k.drum(Vector3(0, -0.17, 0), 0.085, 0.03, 0.05, "iron", "iron", 6)
			k.drum(Vector3(0, -0.36, 0), 0.062, 0.062, 0.19, "flame", "flame", 6)
			k.drum(Vector3(0, -0.40, 0), 0.085, 0.085, 0.035, "iron", "iron", 6)
		"bucket":
			k.drum(Vector3.ZERO, 0.15, 0.19, 0.28, "planks_dark", "water", 10)
	var n: Node3D = k.node()
	n.set_meta("what", what)
	add_child(n)
	return n
