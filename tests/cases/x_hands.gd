extends TestCase
## What somebody holds is in their fist, in every movement: shafts, bows and shields, and no shield in a body or in front of its own arm.

const WEAPONS: Array = [["main_sword", "off_kite"], ["main_club", "off_tower"], ["main_axe", "off_round"], ["main_spear"], ["main_bow"], ["main_wraps", "off_wraps"]]
const MOVES: Dictionary = {"ready": 0.8, "attack": 0.6, "block": 0.6, "chop": 0.6, "idle": 0.8, "walk": 0.8}
const F: float = 1.0 / 60.0


func title() -> String:
	return "Hands hold what is in them"


func run() -> void:
	var people: LiveFigures = LiveFigures.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(people)
	people.patient = false
	for kind: String in ["star", "star_her"]:
		var k: LiveFigures.Kind = LiveFigures._kind(kind)
		var looks: PackedByteArray = StarLook.plain()
		StarLook.put(looks, "body", int(kind == "star_her"))
		_closed(k, kind)
		for w: Array in WEAPONS:
			var layers: Array[String] = [kind, "body_coat"]
			for l: String in w:
				layers.append(l)
			var worst: Dictionary = {"elbow": 0.0, "body": 0.0, "seat": 0.0, "frames": 0, "late": 0}
			for move: String in MOVES:
				for i: int in int(float(MOVES[move]) / F):
					people.begin()
					people.add("a", layers, 0, Vector3.ZERO, move, i * F, Vector2(0, 1), F, 0.0, 0.0, 0.0, 1.0, {"cut": ";;0!" + StarLook.text(looks)})
					people.finish(F)
					var b: LiveFigures.Body = people._bodies["a"]
					if b.carries >= 0:
						_look(b, k, worst)
			var b: LiveFigures.Body = people._bodies["a"]
			if w.size() > 1 and b.carries >= 0:
				check(worst["seat"] < 0.03, "%s, %s: the grip is in the fist (%.1f cm off at worst)" % [kind, w[1], worst["seat"] * 100.0])
				check(worst["elbow"] < 0.12 and float(worst["late"]) / worst["frames"] < 0.02, "and no arm is in front of its shield, but for an instant as it is flung back (%.1f cm, %d pictures of %d over 5)" % [worst["elbow"] * 100.0, worst["late"], worst["frames"]])
				check(worst["body"] < 0.10, "and the plate stays out of the body (%.1f cm in at worst)" % (worst["body"] * 100.0))
			elif w[0] == "main_wraps":
				check(b.grips == ["fist", "fist"], "%s: linen on closed fists" % kind)
			else:
				check(b.grips[1 if w[0] == "main_bow" else 0] == "hold", "%s: a hand closed on the %s" % [kind, w[0].trim_prefix("main_")])
			check(_held(k, people, layers, looks) < 0.008, "%s, %s: the shaft goes through the middle of the fist (%.1f mm off)" % [kind, w[0], _held(k, people, layers, looks) * 1000.0])
	_at_home(people)
	people.free()
	finished = true


## Every finger goes round the shaft and none through it.
func _closed(k: LiveFigures.Kind, kind: String) -> void:
	for side: String in ["r", "l"]:
		var h: Hands.Palm = k.palms[side]
		check(h.hold.size() == 15 and h.fist.size() == 15, "%s: all five fingers of the %s hand close" % [kind, side])
		var whole: Node = k.scene.instantiate()
		var bones: Skeleton3D = whole.find_children("*", "Skeleton3D", true, false)[0]
		var turns: Dictionary = {}
		for f: Array in h.hold:
			turns[f[0]] = f[1]
		var least: float = INF
		var behind: int = 0
		for f: String in ["index", "middle", "ring", "pinky"]:
			var at: Transform3D = Transform3D.IDENTITY
			for j: int in 3:
				var bone: int = bones.find_bone("%s_0%d_%s" % [f, j + 1, side])
				at = at * Transform3D(Basis(turns[bone] as Quaternion), bones.get_bone_rest(bone).origin)
				var off: Vector3 = at.origin - h.at
				off -= h.along * h.along.dot(off)
				least = minf(least, off.length())
			behind += int((at.origin - h.at).dot(h.face) > 0.0)
		check(least > Hands.SHAFT and behind >= 3, "round the shaft and not through it (%.1f cm from its middle, %d of 4 reach round)" % [least * 100.0, behind])
		whole.free()


func _look(b: LiveFigures.Body, k: LiveFigures.Kind, worst: Dictionary) -> void:
	var s: Skeleton3D = b.bones
	var plate: Transform3D = s.get_bone_global_pose(b.carries)
	var has: Basis = (plate.basis.orthonormalized() * k.shield).orthonormalized()
	var fist: Vector3 = s.get_bone_global_pose(b.other) * (k.palms["l"] as Hands.Palm).at
	worst["seat"] = maxf(worst["seat"], plate.origin.distance_to(fist))
	var before: float = (s.get_bone_global_pose(s.get_bone_parent(b.other)).origin - plate.origin).dot(has.y)
	worst["elbow"] = maxf(worst["elbow"], before)
	worst["frames"] += 1
	worst["late"] += int(before > 0.05)
	for t: Array in b.trunk:
		var mid: Vector3 = has.inverse() * (s.get_bone_global_pose(t[0]) * (t[1] as Vector3) - plate.origin)
		if mid.x > b.plate.position.x and mid.x < b.plate.end.x and mid.z > b.plate.position.z and mid.z < b.plate.end.z and mid.y > -0.45 and mid.y < b.plate.end.y + t[2]:
			worst["body"] = maxf(worst["body"], minf(mid.y + t[2] - b.plate.position.y, b.plate.end.y + t[2] - mid.y))


## How far the middle of what is held is from the middle of the fist, across the shaft.
func _held(k: LiveFigures.Kind, _people: LiveFigures, layers: Array[String], looks: PackedByteArray) -> float:
	var main: String = layers[2]
	if main == "main_wraps":
		return 0.0
	var side: String = "l" if main == "main_bow" else "r"
	var h: Hands.Palm = k.palms[side]
	var piece: Array = StarLook._borrowed(LiveFigures._kind("man"), k, main) if main != "main_sword" else k.pieces["wear_sword_" + StarLook.pick(looks, "sword")]
	var bind: int = LiveMarks._bone(k, "hand_" + side)
	var middle: Vector3 = Vector3.ZERO
	var n: int = 0
	var at: PackedVector3Array = piece[Mesh.ARRAY_VERTEX]
	var on: PackedInt32Array = piece[Mesh.ARRAY_BONES]
	for i: int in at.size():
		var off: Vector3 = k.skin.get_bind_pose(bind) * at[i] - h.at
		if on[i * (on.size() / at.size())] == bind and absf(off.dot(h.along)) < 0.05:
			middle += off - h.along * h.along.dot(off)
			n += 1
	return (middle / maxi(n, 1)).length() if n > 0 else INF


## At home: whoever eats or drinks brings it to their mouth, whoever mends or whets keeps both hands together, and nothing of them jumps.
func _at_home(people: LiveFigures) -> void:
	for kind: String in ["star", "star_her"]:
		var looks: PackedByteArray = StarLook.plain()
		StarLook.put(looks, "body", int(kind == "star_her"))
		for what: String in ["do_eat", "do_drink", "do_mend", "do_whet", "do_wash"]:
			var mouth: float = INF
			var apart: float = 0.0
			var low: float = INF
			for i: int in 420:
				people.begin()
				people.add(kind + what, [kind, "body_coat"] as Array[String], 0, Vector3.ZERO, what, i * F, Vector2(0, 1), F, 0.0, 0.0, 0.0, 1.0, {"cut": ";;0!" + StarLook.text(looks)})
				people.finish(F)
				if i < 60:
					continue
				var l: Vector3 = people.palm(kind + what, true)
				var r: Vector3 = people.palm(kind + what, false)
				var b: LiveFigures.Body = people._bodies[kind + what]
				var head: Vector3 = b.bones.global_transform * b.bones.get_bone_global_pose(b.bones.find_bone("head")).origin
				mouth = minf(mouth, minf(l.distance_to(head), r.distance_to(head)))
				apart = maxf(apart, l.distance_to(r))
				low = minf(low, minf(l.y, r.y))
			match what:
				"do_eat", "do_drink":
					check(mouth < 0.32, "%s, %s: it gets to the mouth (%.0f cm from the head)" % [kind, what, mouth * 100.0])
				"do_wash":
					check(low < 0.6, "%s, %s: the hands are down at the boots (%.0f cm)" % [kind, what, low * 100.0])
				_:
					check(apart < (0.65 if what == "do_whet" else 0.55) and mouth > 0.2, "%s, %s: both hands are at it (%.0f cm apart at most)" % [kind, what, apart * 100.0])
