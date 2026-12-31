extends TestCase
## The camera shows a whole ward at rest. On a big one it used to stand too close, and a building outside the picture had no pin
## until somebody dragged the ground: 18 bases in 240.

const FROM: int = 1
const COUNT: int = 240


func title() -> String:
	return "Every building of every ward is in the picture"


func run() -> void:
	var lost: Array[String] = []
	var further: int = 0
	for root: int in range(FROM, FROM + COUNT):
		ThreeTerraceCitadel.apply_layout(HomeDimension.roll(root), root)
		for ward: int in 3:
			var far: float = ThreeTerraceCitadel.WARD_FAR[ward]
			further += int(far > 60.0)
			check_quiet(far < PlacePins.FAR, lost, "%d ward %d: %.0f off, the pins are gone" % [root, ward, far])
			for id: String in ThreeTerraceCitadel.places():
				var at: Vector3 = ThreeTerraceCitadel.places()[id]["at"]
				if absf(at.y - ThreeTerraceCitadel.FLOOR[ward]) < 0.6 and id != "infirmary":
					check_quiet(Rect2(0, 0, 728, 420).has_point(_seen(at + Vector3(0, 0.6, 0), ward, far)), lost, "%d ward %d: %s" % [root, ward, id])
	ThreeTerraceCitadel.apply_layout("", 0)
	check(lost.is_empty(), "in %d bases every place can be seen from where the camera rests" % COUNT, "%d: %s" % [lost.size(), ", ".join(lost.slice(0, 6))])
	check(further <= COUNT * 3 / 50, "and it only stands back past sixty where it has to", "%d wards" % further)
	_crowded()
	finished = true


func check_quiet(ok: bool, into: Array[String], what: String) -> void:
	if not ok:
		into.append(what)


## Where a point lands on a picture 747 by 420, the size the interface is drawn for, with the list of people open.
func _seen(at: Vector3, ward: int, far: float) -> Vector2:
	var tilt: float = deg_to_rad(MasterCamera.PITCH)
	var v: Vector3 = at - ThreeTerraceCitadel.WARD_VIEW[ward] - Vector3(3, 0, 0) - Vector3(0, sin(tilt), cos(tilt)) * far
	var half: float = -(v.y * sin(tilt) + v.z * cos(tilt)) * tan(deg_to_rad(15.0))
	return Vector2(373.3 + v.x / half * 210.0, 210.0 - (v.y * cos(tilt) - v.z * sin(tilt)) / half * 210.0)


## Two cards touched where the corner was full: a base whose Synthesis Pad lies under the map, behind five others.
func _crowded() -> void:
	var pins: PlacePins = PlacePins.new()
	suite.root.add_child(pins)
	pins.room = Rect2(8, 50, 660, 360)
	pins.taken = [Rect2(0, 50, 62, 62), Rect2(8, 262, 190, 150)]
	var at: Vector2 = Vector2(59, 342)
	var full: Array[Rect2] = pins.taken.duplicate()
	var touching: int = 0
	for i: int in 24:
		var r: Rect2 = Rect2(at + pins._anywhere(at, Vector2(71, 48), full, Vector2.INF), Vector2(71, 48))
		touching += int(not pins.room.encloses(r) or full.any(func(o: Rect2) -> bool: return o.intersects(r)))
		full.append(r)
	check(touching == 0, "24 cards for one full corner, and none touches another", str(touching))
	pins.free()
