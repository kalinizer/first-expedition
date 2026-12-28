class_name TacticalSwipeOverlay extends Control
## Everything drawn over the fight in one canvas pass: health bars, refusal tags, damage numbers,
## the banner, and the arrow under your finger while time runs at a quarter speed.

var view: ArenaView
var aiming: bool = false
var from_point: Vector2            # on the ground, in metres
var to_point: Vector2
var placing: Dictionary = {}       # a shop item looking for its spot, at to_point
var keep_clear: Callable           # -> Array[Rect2], the parts of the screen that belong to the HUD
var _numbers: Array[Dictionary] = []
var _banners: Array[Dictionary] = []
var _late: Array[Array] = []
var _name_alpha: Dictionary = {}   # uid -> 0..1, so names fade instead of flickering


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Hits on the same body inside a third of a second add up in one number, and what cannot be added takes
## the next lane up. So there is never one number on top of another.
func number(at: Vector3, text: String, color: Color, scale_by: float) -> void:
	var lanes: Array[int] = []
	for n: Dictionary in _numbers:
		if Vector2(n["at"].x - at.x, n["at"].z - at.z).length() > 1.7:
			continue
		if float(n["t"]) < 0.34 and n["color"] == color and text.is_valid_int() and str(n["text"]).is_valid_int():
			n["text"] = str(int(n["text"]) + int(text))
			n["size"] = minf(1.6, maxf(float(n["size"]), scale_by) + 0.04)
			n["t"] = minf(float(n["t"]), 0.05)
			return
		if n["text"] == text and not text.is_valid_int():
			return                       # one "miss" says it
		lanes.append(int(n["lane"]))
	var lane: int = 0
	while lanes.has(lane):
		lane += 1
	if lane > 3:
		return
	_numbers.append({"at": at + Vector3(0, 0.6, 0), "text": text, "color": color, "size": scale_by, "t": 0.0, "lane": lane})
	if _numbers.size() > 16:
		_numbers.pop_front()


func banner(text: String, tone: String) -> void:
	_banners.append({"text": text, "color": {"bad": UiKit.RED, "good": UiKit.GREEN, "star": UiKit.GOLD, "portal": UiKit.GREEN}.get(tone, UiKit.TEXT), "t": 0.0})
	if _banners.size() > 3:
		_banners.pop_front()


func _process(delta: float) -> void:
	for list: Array in [_numbers, _banners]:
		for n: Dictionary in list.duplicate():
			n["t"] = float(n["t"]) + delta
			if float(n["t"]) > (0.8 if list == _numbers else 2.2):
				list.erase(n)
	queue_redraw()


func _outlined(f: Font, at: Vector2, text: String, size_px: int, color: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(f, at, text, align, width, size_px, 4, Color(0.03, 0.04, 0.06, color.a))
	draw_string(f, at, text, align, width, size_px, color)


func _head(u: CombatUnit) -> Vector2:
	return view.camera.unproject_position(view.shown_position(u.uid) + Vector3(0, 2.45 if u.team == 0 else 1.95, 0))


func _draw() -> void:
	if view == null or view.sim == null:
		return
	var cam: Camera3D = view.camera
	var sim: CombatSimulator = view.sim
	if sim.ctl.slowmo:
		_draw_slow_time()
	var taken: Array[Rect2] = keep_clear.call() if keep_clear.is_valid() else [] as Array[Rect2]
	_late.clear()
	# News first: everything else makes room for it
	var top: float = 84.0
	for i: int in _banners.size():
		var b: Dictionary = _banners[i]
		var a: float = clampf(float(b["t"]) * 6.0, 0.0, 1.0) * clampf((2.2 - float(b["t"])) * 2.5, 0.0, 1.0)
		var w: float = UiKit.font("title").get_string_size(b["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var y: float = top + i * 32.0
		var dark: Color = Color(0.03, 0.04, 0.06, 0.72 * a)
		var none: Color = Color(dark, 0.0)
		for side: float in [-1.0, 1.0]:          # a band that fades out at both ends
			var x: float = size.x / 2.0
			draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + side * w * 0.5, y), Vector2(x + side * (w * 0.5 + 70), y), Vector2(x + side * (w * 0.5 + 70), y + 31), Vector2(x + side * w * 0.5, y + 31), Vector2(x, y + 31)]),
				PackedColorArray([dark, dark, none, none, dark, dark]))
		taken.append(Rect2(size.x / 2.0 - w / 2.0 - 6, y, w + 12, 31))
		_late.append([Vector2(0, y + 24), b["text"], Color(b["color"], a)])
	_draw_structures(cam)
	for u: CombatUnit in sim.units:
		if not u.active() or u.boss or u.hidden:
			continue
		var head: Vector2 = _head(u)
		var w: float = 34.0 if u.team == 0 else 24.0
		if u.team == 0 or u.hp < u.max_hp:
			var plate: Rect2 = Rect2(head.x - w / 2 - 1, head.y - 1, w + 2, 7 if u.team == 0 else 5)
			draw_rect(plate, Color(0.04, 0.05, 0.08, 0.85))
			var c: Color = UiKit.RED if u.team == 1 or u.ratio() < 0.25 else UiKit.GOLD if u.ratio() < 0.5 else UiKit.GREEN
			draw_rect(Rect2(head.x - w / 2, head.y, w * maxf(u.ratio(), 0.0), 3), c)
			if u.team == 0:
				draw_rect(Rect2(head.x - w / 2, head.y + 4, w * u.fear / 100.0, 1.5), UiKit.VIOLET)
				taken.append(plate)
	# Refusals first, because they matter more than names
	_draw_tags(taken)
	_draw_names(taken)
	for n: Dictionary in _numbers:
		var t: float = float(n["t"])
		var p: Vector2 = cam.unproject_position((n["at"] as Vector3) + Vector3(0, t * 0.3, 0)) - Vector2(0, int(n["lane"]) * 25.0)
		var pop: float = 1.0 + 0.7 * pow(1.0 - clampf(t / 0.12, 0.0, 1.0), 2.0)
		draw_set_transform(p, 0.0, Vector2.ONE * pop * float(n["size"]))
		_outlined(UiKit.font("mono"), Vector2(-40, 0), n["text"], 19, Color(n["color"], clampf((0.8 - t) * 4.0, 0.0, 1.0)), 80, HORIZONTAL_ALIGNMENT_CENTER)
	draw_set_transform(Vector2.ZERO)
	for l: Array in _late:             # but the words themselves go over the flying numbers
		_outlined(UiKit.font("title"), l[0], l[1], 26, l[2], size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if not placing.is_empty():
		_draw_spot(cam)
	elif aiming:
		_draw_arrow(cam)


## Scanlines, a cold edge and a drifting sweep: the client is straining to hold the moment.
func _draw_slow_time() -> void:
	var y: float = 0.0
	while y < size.y:
		draw_rect(Rect2(0, y, size.x, 1), Color(UiKit.CYAN, 0.075))
		y += 3.0
	var sweep: float = fposmod(Time.get_ticks_msec() * 0.05, size.y + 60.0) - 60.0
	draw_polygon(PackedVector2Array([Vector2(0, sweep), Vector2(size.x, sweep), Vector2(size.x, sweep + 60), Vector2(0, sweep + 60)]),
		PackedColorArray([Color(UiKit.CYAN, 0.0), Color(UiKit.CYAN, 0.0), Color(UiKit.CYAN, 0.07), Color(UiKit.CYAN, 0.07)]))
	CombatHUD.frame(self, Color(0.02, 0.10, 0.16, 0.55), 70.0)
	draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(UiKit.CYAN, 0.55), false, 2.0)


## Moves a rectangle to the first of a few places where it covers nothing. Returns false if there is none.
static func settle(r: Rect2, tries: Array[Vector2], taken: Array[Rect2], inside: Vector2) -> Array:
	for t: Vector2 in tries:
		var q: Rect2 = Rect2(r.position + t, r.size)
		var free: bool = q.position.x >= 2.0 and q.position.y >= 2.0 and q.end.x <= inside.x - 2.0 and q.end.y <= inside.y - 2.0
		for o: Rect2 in taken:
			free = free and not o.intersects(q)
		if free:
			return [true, q]
	return [false, r]


func _draw_tags(taken: Array[Rect2]) -> void:
	var f: Font = UiKit.font("strong")
	for u: CombatUnit in view.sim.units:
		if not u.active() or u.tag == "" or u.boss:
			continue
		var head: Vector2 = _head(u)
		var w: float = f.get_string_size(u.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12.0
		var r: Rect2 = Rect2(head.x - w / 2.0, head.y - 25, w, 20)
		var spots: Array[Vector2] = []
		for i: int in 7:
			spots.append_array([Vector2(0, -22.0 * i), Vector2(w * 0.55, -22.0 * i), Vector2(-w * 0.55, -22.0 * i)])
		r = settle(r, spots, taken, size)[1]
		taken.append(r)
		var c: Color = SquadCard.tag_color(u.tag)
		draw_rect(r, Color(0.04, 0.05, 0.08, 0.88))
		draw_rect(r, c, false, 1.5)
		if absf(r.get_center().x - head.x) > 4.0 or r.end.y < head.y - 8.0:
			draw_line(Vector2(clampf(head.x, r.position.x, r.end.x), r.end.y), head - Vector2(0, 2), Color(c, 0.8), 1.5)
		draw_string(f, r.position + Vector2(6, 15), u.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)


## Over the head, or slid a little to one side but still above their own bar. With no room there is no
## name: under the feet it would read as the name of whoever stands in front.
func _draw_names(taken: Array[Rect2]) -> void:
	var f: Font = UiKit.font("strong")
	var squad: Array[CombatUnit] = view.sim.living(0)
	squad.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return a.pos.y > b.pos.y)
	for u: CombatUnit in squad:
		var head: Vector2 = _head(u)
		var w: float = f.get_string_size(u.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 4.0
		var r: Rect2 = Rect2(head.x - w / 2.0, head.y - 18, w, 15)
		var found: Array = settle(r, [Vector2.ZERO, Vector2(w * 0.35, 0), Vector2(-w * 0.35, 0), Vector2(0, -5)], taken, size)
		var clear: bool = found[0] and u.tag == ""
		if clear:
			r = found[1]
			taken.append(r.grow(1.0))
		var a: float = move_toward(float(_name_alpha.get(u.uid, 1.0)), 1.0 if clear else 0.0, get_process_delta_time() * 6.0) if clear else 0.0
		_name_alpha[u.uid] = a
		if a > 0.02:
			_outlined(f, r.position + Vector2(2, 12), u.label, 13, Color(UiKit.GOLD if u.leader else UiKit.TEXT, a))


## Barricades and whatever else the squad has to keep standing.
func _draw_structures(cam: Camera3D) -> void:
	for b: Dictionary in view.sim.structures:
		if float(b["hp"]) <= 0.0 or float(b["hp"]) >= float(b["max_hp"]):
			continue
		var p: Vector2 = cam.unproject_position(ArenaView.to3(b["pos"], 1.5))
		draw_rect(Rect2(p.x - 21, p.y - 1, 42, 6), Color(0.04, 0.05, 0.08, 0.85))
		draw_rect(Rect2(p.x - 20, p.y, 40.0 * float(b["hp"]) / float(b["max_hp"]), 4), Color("d9ab78"))


func _ground_ring(cam: Camera3D, at: Vector2, radius: float) -> PackedVector2Array:
	var ring: PackedVector2Array = []
	for i: int in 41:
		ring.append(cam.unproject_position(ArenaView.to3(at + Vector2.from_angle(TAU * i / 40.0) * radius, 0.05)))
	return ring


## Where a shop item will land, and whom it will reach.
func _draw_spot(cam: Camera3D) -> void:
	var radius: float = float(placing.get("radius", 0.0))
	var ring: PackedVector2Array = _ground_ring(cam, to_point, maxf(radius, 1.1))
	draw_colored_polygon(ring.slice(0, 40), Color(UiKit.GOLD, 0.14))
	draw_polyline(ring, UiKit.GOLD, 2.0, true)
	var c: Vector2 = cam.unproject_position(ArenaView.to3(to_point, 0.05))
	draw_line(c - Vector2(8, 0), c + Vector2(8, 0), UiKit.GOLD, 2.0)
	draw_line(c - Vector2(0, 6), c + Vector2(0, 6), UiKit.GOLD, 2.0)
	if radius > 0.0:
		for u: CombatUnit in view.sim.living(0):
			if u.pos.distance_to(to_point) <= radius:
				draw_arc(cam.unproject_position(view.shown_position(u.uid)), 13, 0, TAU, 24, UiKit.GOLD, 2.0, true)


func _draw_arrow(cam: Camera3D) -> void:
	var a: Vector2 = cam.unproject_position(ArenaView.to3(from_point, 0.05))
	var b: Vector2 = cam.unproject_position(ArenaView.to3(to_point, 0.05))
	draw_polyline(_ground_ring(cam, from_point, InterferenceController.ARROW_REACH), Color(UiKit.CYAN, 0.45), 1.5, true)
	var goblins: bool = view.sim.mock_side == "monsters"
	for u: CombatUnit in view.sim.living(1 if goblins else 0):
		if u.pos.distance_to(from_point) <= InterferenceController.ARROW_REACH:
			draw_arc(cam.unproject_position(view.shown_position(u.uid)), 13, 0, TAU, 24, UiKit.CYAN, 2.0, true)
	if a.distance_to(b) < 14.0:
		return
	var d: Vector2 = (b - a).normalized()
	var n: Vector2 = d.orthogonal()
	var neck: Vector2 = b - d * 20.0
	draw_line(a, neck, Color(UiKit.CYAN, 0.28), 12.0, true)
	draw_line(a, neck, UiKit.CYAN, 4.0, true)
	draw_colored_polygon(PackedVector2Array([b, neck + n * 13.0, neck - n * 13.0]), UiKit.CYAN)
	var danger: float = 0.0 if goblins else view.sim.danger_at(to_point)
	if danger >= 25.0:
		_outlined(UiKit.font("strong"), b + Vector2(16, -8), "Dangerous" if danger < 60.0 else "Very dangerous", 15, UiKit.GOLD if danger < 60.0 else UiKit.RED)
