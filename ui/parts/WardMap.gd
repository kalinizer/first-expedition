class_name WardMap extends Control
## The three wards, lowest first, with how many people live in each. Touch one to go there; touch the
## one you are in to step back and see the whole island.

signal picked(ward: int)               # 0 to 2, or -1 for the whole island

const SIDE: float = 48.0               # a full touch target each
const CLIMB: float = 5.0               # every ward stands a little higher than the one before, as they do outside
const DRAWN: float = 0.62                # of each ring. The rest of it only takes the touch

var ward: int = 0                      # where the camera is, -1 over the whole island
var people: Array[int] = [0, 0, 0]


## Middle of a ward's ring, and its radius. They stand in a row: laid out as on the island they filled the middle of the screen.
static func ring(i: int) -> Vector3:
	return Vector3(SIDE * (i + 0.5), SIDE * 0.5 + CLIMB * (2 - i), SIDE * 0.5)


func _init() -> void:
	custom_minimum_size = Vector2(SIDE * 3.0, SIDE + CLIMB * 2.0)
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
	for i: int in 2:
		var a: Vector3 = ring(i)
		var b: Vector3 = ring(i + 1)
		draw_line(Vector2(a.x, a.y), Vector2(b.x, b.y), Color(UiKit.SOFT, 0.5), 1.0, true)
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
