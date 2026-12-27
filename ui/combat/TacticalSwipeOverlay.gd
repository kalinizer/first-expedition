class_name TacticalSwipeOverlay extends Control
## Everything drawn over the fight in one canvas pass: health bars, refusal tags, damage numbers,
## the banner, and the arrow under your finger while time runs at a quarter speed.

var view: ArenaView
var aiming: bool = false
var from_point: Vector2            # on the ground, in metres
var to_point: Vector2
var _numbers: Array[Dictionary] = []
var _banners: Array[Dictionary] = []
var _name_alpha: Dictionary = {}   # uid -> 0..1, so names fade instead of flickering


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func number(at: Vector3, text: String, color: Color, scale_by: float) -> void:
	_numbers.append({"at": at + Vector3(randf_range(-0.25, 0.25), 0.6, 0), "text": text, "color": color, "size": scale_by, "t": 0.0})
	if _numbers.size() > 40:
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


func _draw() -> void:
	if view == null or view.sim == null:
		return
	var cam: Camera3D = view.camera
	var strong: Font = UiKit.font("strong")
	_draw_names(cam, strong)
	var tags: Array[Rect2] = []
	for u: CombatUnit in view.sim.units:
		if not u.active() or u.boss:
			continue
		var head: Vector2 = cam.unproject_position(view.shown_position(u.uid) + Vector3(0, 2.45 if u.team == 0 else 1.95, 0))
		var w: float = 34.0 if u.team == 0 else 24.0
		if u.team == 0 or u.hp < u.max_hp:
			draw_rect(Rect2(head.x - w / 2 - 1, head.y - 1, w + 2, 5), Color(0.04, 0.05, 0.08, 0.85))
			var c: Color = UiKit.RED if u.team == 1 or u.ratio() < 0.25 else UiKit.GOLD if u.ratio() < 0.5 else UiKit.GREEN
			draw_rect(Rect2(head.x - w / 2, head.y, w * maxf(u.ratio(), 0.0), 3), c)
			if u.team == 0:
				draw_rect(Rect2(head.x - w / 2, head.y + 4, w * u.fear / 100.0, 1.5), UiKit.VIOLET)
		if u.tag != "":
			# Two people refusing side by side: the second tag moves up a line
			var tw: float = strong.get_string_size(u.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var r: Rect2 = Rect2(head.x - tw / 2.0, head.y - 22, tw, 16)
			for i: int in tags.size():
				for o: Rect2 in tags:
					if r.intersects(o):
						r.position.y = o.position.y - 17
			tags.append(r)
			_outlined(strong, r.position + Vector2(0, 14), u.tag, 16, UiKit.VIOLET if u.tag == Psyche.PANICKED else UiKit.RED if u.tag == Psyche.DISTRUSTS else UiKit.GOLD)
	for n: Dictionary in _numbers:
		var t: float = float(n["t"])
		var p: Vector2 = cam.unproject_position((n["at"] as Vector3) + Vector3(0, t * 1.3, 0))
		_outlined(UiKit.font("title"), p + Vector2(-40, 0), n["text"], int(17 * float(n["size"])), Color(n["color"], clampf(1.6 - t * 2.0, 0.0, 1.0)), 80, HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in _banners.size():
		var b: Dictionary = _banners[i]
		var a: float = clampf(float(b["t"]) * 6.0, 0.0, 1.0) * clampf((2.2 - float(b["t"])) * 2.5, 0.0, 1.0)
		_outlined(UiKit.font("title"), Vector2(0, size.y * 0.24 + i * 32), b["text"], 26, Color(b["color"], a), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if aiming:
		_draw_arrow(cam)
	if view.sim.ctl.slowmo:
		var y: float = 0.0
		while y < size.y:
			draw_rect(Rect2(0, y, size.x, 1), Color(UiKit.CYAN, 0.05))
			y += 4.0
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(UiKit.CYAN, 0.55), false, 2.0)


## Names only where there is room: nearest to the camera first, and none that would cover another.
func _draw_names(cam: Camera3D, f: Font) -> void:
	var squad: Array[CombatUnit] = view.sim.living(0)
	squad.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return a.pos.y > b.pos.y)
	var used: Array[Rect2] = []
	for u: CombatUnit in squad:
		var head: Vector2 = cam.unproject_position(view.shown_position(u.uid) + Vector3(0, 2.45, 0))
		var w: float = f.get_string_size(u.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var r: Rect2 = Rect2(head.x - w / 2.0, head.y - 17, w, 14)
		var clear: bool = u.tag == ""
		for o: Rect2 in used:
			clear = clear and not o.intersects(r.grow(3.0))
		for o: CombatUnit in squad:     # nor over a neighbour's health bar
			if clear and o != u:
				var h: Vector2 = cam.unproject_position(view.shown_position(o.uid) + Vector3(0, 2.45, 0))
				clear = not r.intersects(Rect2(h.x - 18, h.y - 1, 36, 6))
		if clear:
			used.append(r)
		var a: float = move_toward(float(_name_alpha.get(u.uid, 1.0)), 1.0 if clear else 0.0, get_process_delta_time() * 6.0)
		_name_alpha[u.uid] = a
		if a > 0.02:
			_outlined(f, head + Vector2(-60, -5), u.label, 13, Color(UiKit.GOLD if u.leader else UiKit.TEXT, a), 120, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_arrow(cam: Camera3D) -> void:
	var a: Vector2 = cam.unproject_position(ArenaView.to3(from_point, 0.05))
	var b: Vector2 = cam.unproject_position(ArenaView.to3(to_point, 0.05))
	var ring: PackedVector2Array = []
	for i: int in 41:
		ring.append(cam.unproject_position(ArenaView.to3(from_point + Vector2.from_angle(TAU * i / 40.0) * InterferenceController.ARROW_REACH, 0.05)))
	draw_polyline(ring, Color(UiKit.CYAN, 0.45), 1.5, true)
	for u: CombatUnit in view.sim.living(0):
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
	var danger: float = view.sim.danger_at(to_point)
	if danger >= 25.0:
		_outlined(UiKit.font("strong"), b + Vector2(16, -8), "Dangerous" if danger < 60.0 else "Very dangerous", 15, UiKit.GOLD if danger < 60.0 else UiKit.RED)
