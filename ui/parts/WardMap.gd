class_name WardMap extends Control
## The three wards as they lie on the island, with how many people live in each. Touch one to go there; touch the
## one you are in to step back and see the whole island.

signal picked(ward: int)               # 0 to 2, or -1 for the whole island

const SCALE: float = 1.36              # interface units to a metre: the smallest ring is still a full touch target
const PAD: float = 4.0
const DRAWN: float = 0.58                # of each ring. The rest of it only takes the touch

var ward: int = 0                      # where the camera is, -1 over the whole island
var people: Array[int] = [0, 0, 0]


static func _corner() -> Vector2:
	var at: Vector2 = Vector2(INF, INF)
	for g: Vector3 in ThreeTerraceCitadel.RING:
		at = at.min(Vector2(g.x - g.z, g.y - g.z))
	return at


## Middle of a ward's ring on the map, and its radius.
static func ring(i: int) -> Vector3:
	var g: Vector3 = ThreeTerraceCitadel.RING[i]
	var p: Vector2 = (Vector2(g.x, g.y) - _corner()) * SCALE + Vector2(PAD, PAD)
	return Vector3(p.x, p.y, g.z * SCALE)


func _init() -> void:
	var far: Vector2 = Vector2.ZERO
	for i: int in ThreeTerraceCitadel.RING.size():
		var r: Vector3 = ring(i)
		far = far.max(Vector2(r.x + r.z, r.y + r.z))
	custom_minimum_size = far + Vector2(PAD, PAD)
	size = custom_minimum_size


func show_state(at: int, counts: Array[int]) -> void:
	if at != ward or counts != people:
		ward = at
		people = counts
		queue_redraw()


## Which ring a point on the map is in, or -2 for none, so that touches beside it reach the world.
static func ward_at(p: Vector2) -> int:
	for i: int in ThreeTerraceCitadel.RING.size():
		var r: Vector3 = ring(i)
		if p.distance_to(Vector2(r.x, r.y)) <= r.z:
			return i
	return -2


func _has_point(p: Vector2) -> bool:
	return ward_at(p) >= 0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var i: int = ward_at(event.position)
		if i >= 0:
			accept_event()
			Sound.play("tap")
			picked.emit(-1 if i == ward else i)


func _draw() -> void:
	for i: int in ThreeTerraceCitadel.RING.size():
		var r: Vector3 = ring(i)
		var c: Vector2 = Vector2(r.x, r.y)
		var here: bool = i == ward
		draw_circle(c, r.z * DRAWN, Color(UiKit.SLATE, 0.85 if here else 0.60))
		draw_arc(c, r.z * DRAWN, 0, TAU, 40, UiKit.MARK if here else Color(UiKit.SOFT, 0.7), 1.5 if here else 1.0, true)
		var words: String = str(people[i])
		var f: Font = UiKit.font("mono")
		var wide: float = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(f, c + Vector2(-wide / 2.0, 4.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiKit.TEXT if people[i] > 0 else UiKit.FAINT)
