class_name PlacePins extends Control
## The menus of the base, each pinned to the place it belongs to: a sign on a blot of ink. Its name is there when one arrives and
## fades once there was time to read it; only what needs somebody keeps its words. They follow the
## camera. Where a card stands is worked out again only once the camera has come to rest, so nothing jumps about on the way.

signal asked(id: String)

const NAMES: Dictionary = {"workshop": "Workshop", "quarters": "Quarters", "infirmary": "Cots", "dig": "Ruins", "ward2": "Middle Terrace", "ward3": "High Keep"}
const FAR: float = 69.0                    # from further off than this the wards are the thing to touch
const GAP: float = 3.0
const ON_TOP: float = 1000.0
const ROUND: Array[Vector2] = [Vector2(0, -1), Vector2(-0.6, -1), Vector2(0.6, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(-0.6, 1), Vector2(0.6, 1)]
const BETWEEN: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -0.5), Vector2(1, -0.5), Vector2(-1, 0.5), Vector2(1, 0.5)]
const READ: float = 4.0                    # seconds the names stay

var room: Rect2                            # what the rest of the base screen leaves free
var taken: Array[Rect2] = []               # and what lies inside that
var _pins: Dictionary = {}                 # id -> {"button", "tint", "off", "at", "to", "seen"}
var _made: String = ""
var _seen: Transform3D
var _seen_shift: float = 0.0
var _still: int = 0
var _came_from: Vector3 = Vector3.INF
var _solved: bool = false
var _solved_from: Vector3 = Vector3.INF
var _names: float = READ
var _wanted: String = ""                   # the place the fairy is talking about keeps its name


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## What is free changed: a caption came or went, the window has another size.
func unsettle() -> void:
	_solved = false


func refresh(s: GameSession) -> void:
	_wanted = "plaza" if not Onboarding.been_up(s) and s.heroes.size() < 5 else ""
	var rows: Array[Array] = []
	for id: String in ThreeTerraceCitadel.places():
		if Onboarding.revealed(s, id) and ThreeTerraceCitadel.places()[id]["at"].y > -10.0:
			var row: Array = about(s, id)
			if not row.is_empty():
				rows.append([id] + row)
	if str(rows) == _made:
		return
	_made = str(rows)
	var old: Dictionary = _pins
	_pins = {}
	for id: String in old:
		(old[id]["button"] as Button).queue_free()
	for r: Array in rows:
		var card: Button = _card(r[0], r[1], r[2], r[3])
		_pins[r[0]] = {"button": card, "words": card.get_child(-1), "urgent": r[3] == UiKit.RED, "tint": r[3], "off": Vector2.ZERO, "at": Vector2.ZERO, "to": Vector2.ZERO, "seen": false, "placed": false}
		if old.has(r[0]):                      # only its words changed: it stays where it was until the spots are given out again
			for key: String in ["off", "at", "to", "seen", "placed"]:
				_pins[r[0]][key] = old[r[0]][key]
	_solved = false


## Sign, a line about how it stands there, and its colour. Red is only for what needs somebody now.
static func about(s: GameSession, id: String) -> Array:
	var sign: String = BuildOverlay.SIGNS.get(id, {"infirmary": "cross", "dig": "shovel"}.get(id, "build"))
	var here: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool: return h.station == id)
	if CitadelState.rows().has(id) and not s.citadel.built(id):
		return ["build", "Build here", UiKit.LINE]
	if id.begins_with("plot:"):
		return ["build", "Open ground", UiKit.LINE]
	if id.begins_with("ward"):
		var ward: int = int(id.right(1))
		var ready: bool = Wards.problem(s, ward) == ""
		return ["shovel", "%d%% cleared" % int(Wards.progress(s.citadel, ward) * 100.0) if Wards.site(s.citadel) == ward else "Can be cleared now" if ready else "Broken stairs", UiKit.GOLD if ready else UiKit.LINE]
	match id:
		"plaza":
			return [sign, "Summon someone" if s.beds_left() > 0 else "No bed left", UiKit.BLUE]
		"barracks":
			var hurt: int = s.heroes.filter(WoundTag.hurt).size()
			return [sign, "%d hurt" % hurt if hurt > 0 else "%d of %d beds" % [s.sleepers(), s.citadel.housing_cap()], UiKit.RED if hurt > 0 or s.overcrowded() else UiKit.LINE]
		"memorial":
			var dead: int = s.memorial.fallen.size()
			return [sign, "Nobody yet" if dead == 0 else "One name" if dead == 1 else "%d names" % dead, UiKit.PAPER if dead > 0 else UiKit.LINE]
		"infirmary":
			return [] if here.is_empty() else [sign, "%d on them" % here.size(), UiKit.RED]
		"mess":
			if here.is_empty():
				return [sign, "No cook", UiKit.RED if s.citadel.rations < s.heroes.size() * 1.5 else UiKit.LINE]
			return [sign, "%s cooks" % here[0].given_name() if here.size() == 1 else "%d cooks" % here.size(), UiKit.GREEN]
		"synthesis":
			return [sign, "Two go in", UiKit.VIOLET]
		"promotion":
			var ready: int = s.heroes.filter(func(h: HeroData) -> bool: return PromotionEngine.problem(h, s.citadel.stones) == "").size()
			return [sign, "Nobody is ready" if ready == 0 else "One is ready" if ready == 1 else "%d are ready" % ready, UiKit.GOLD if ready > 0 else UiKit.LINE]
		"dig":
			return [sign, "%d digging" % here.size() if not here.is_empty() else "Under the rubble", UiKit.LINE]
		"quarters", "gifts":
			return [sign, "Private rooms" if id == "quarters" else "Give something", UiKit.LINE]
	var slots: int = int(CitadelState.rows()[id]["slots"])
	return [sign, "%d of %d places" % [here.size(), slots] if not here.is_empty() else "Nobody here", UiKit.GOLD if not here.is_empty() else UiKit.LINE]


func _card(id: String, sign: String, under: String, tint: Color) -> Button:
	var b: Button = UiKit.button("", "", func() -> void: asked.emit(id))
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var empty: bool = sign == "build"
	var wide: float = 32.0 if empty else 40.0
	var blot: TextureRect = TextureRect.new()
	blot.texture = preload("res://assets/ink/blot.png")
	blot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blot.self_modulate = Color(UiKit.SLATE, 0.70 if empty else 0.92)
	blot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g: TextureRect = UiKit.glyph(sign, 14.0 if empty else 19.0, UiKit.FAINT if empty else UiKit.TEXT if tint == UiKit.LINE else tint)
	var title: String = NAMES.get(id, "Open ground" if id.begins_with("plot:") else CitadelState.rows().get(id, {}).get("name", id))
	b.accessibility_name = "%s, %s" % [title, under]
	var words: Label = UiKit.label(under if tint == UiKit.RED else title, 13, UiKit.RED if tint == UiKit.RED else UiKit.TEXT, "strong")
	words.add_theme_color_override("font_outline_color", Color(UiKit.SLATE, 0.9))
	words.add_theme_constant_override("outline_size", 6)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for c: Control in [blot, g, words]:
		b.add_child(c)
	b.visible = false
	add_child(b)
	b.size = Vector2(maxf(UiKit.TOUCH, words.get_combined_minimum_size().x + 6.0), UiKit.TOUCH)
	blot.size = Vector2(wide, wide)
	blot.position = Vector2((b.size.x - wide) / 2.0, 16.0 - wide / 2.0)
	g.size = g.custom_minimum_size
	g.position = Vector2((b.size.x - g.size.x) / 2.0, 15.0 - g.size.y / 2.0)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_top = -17
	words.offset_bottom = 0
	return b


func _process(delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	var moved: bool = cam.global_transform != _seen or cam.h_offset != _seen_shift
	# The camera glides to a stop and is never quite there, so a slow drift counts as standing: by the second, or a fast machine
	# would take the middle of a glide for the end of it
	var slow: bool = cam.global_position.distance_to(_seen.origin) + absf(cam.h_offset - _seen_shift) < 1.2 * minf(delta, 1.0 / 60.0)
	_seen = cam.global_transform
	_seen_shift = cam.h_offset
	_still = mini(_still + 1, 10) if slow else 0
	if not slow:
		_solved = false
		if cam.global_position.distance_to(_came_from) > 6.0:          # another ward, not a small pan
			_came_from = cam.global_position
			_names = READ
	elif _names > -0.6:
		_names -= delta
		for id: String in _pins:
			if not _pins[id]["urgent"] and id != _wanted:
				(_pins[id]["words"] as Control).modulate.a = clampf(1.0 + _names / 0.6, 0.0, 1.0)
	if not moved and _solved:
		return
	var near: bool = not cam is Node3D or float(cam.get("distance") if cam.get("distance") != null else 0.0) < FAR
	for id: String in _pins:
		var p: Dictionary = _pins[id]
		var at: Vector3 = ThreeTerraceCitadel.places()[id]["at"] + Vector3(0, 0.6, 0)
		var free: Rect2 = room.grow(60.0).intersection(get_viewport_rect())      # just under a panel still counts: the card stands beside it
		p["to"] = cam.unproject_position(at)
		p["seen"] = near and not cam.is_position_behind(at) and free.has_point(p["to"])
		if not p["seen"] and ThreeTerraceCitadel.places()[id].has("else"):     # the stairs are out of the picture: the ruin itself says so
			at = ThreeTerraceCitadel.places()[id]["else"]
			p["to"] = cam.unproject_position(at)
			p["seen"] = near and not cam.is_position_behind(at) and free.has_point(p["to"])
	if _pins.values().any(func(p: Dictionary) -> bool: return p["seen"] and not p["placed"]):
		_solved = false              # it came into view in the last hair's breadth of the glide: without this it never got a pin
	if _solved and slow and cam.global_position.distance_to(_solved_from) > 0.3:
		_solved = false              # it drifted on since, far enough for two cards to have met
	if not _solved and _still >= 2:
		_solved_from = cam.global_position
		_solve()
	for id: String in _pins:
		var p: Dictionary = _pins[id]
		var b: Button = p["button"]
		p["placed"] = p["placed"] and p["seen"]          # one that has just come into view waits until it has a spot
		b.visible = p["placed"]
		b.position = _inside(p["to"] + p["off"], b.size).round()
	queue_redraw()


## One after the other: on its place if nobody is in the way there, else as near to it as there is room.
func _solve() -> void:
	_solved = true
	var blocked: Array[Rect2] = taken.duplicate()
	var stand: Array[Rect2] = []
	for id: String in _pins:
		if _pins[id]["seen"]:
			blocked.append(Rect2(_pins[id]["to"] - Vector2(3, 3), Vector2(6, 6)))
	for id: String in _pins:
		var p: Dictionary = _pins[id]
		if not p["seen"]:
			continue
		var s: Vector2 = (p["button"] as Button).size
		var best: float = INF
		for ring: int in 30:                  # nine rings of eight, and the eight between them, and then farther out, only if that left it on top of something
			if (ring == 9 or ring >= 18) and best < ON_TOP:
				break
			var far: float = -10.0 + 14.0 * (ring % 9 if ring < 18 else ring - 9)
			for d: Vector2 in ([Vector2.ZERO] if ring == 0 else []) + (ROUND if ring < 9 else BETWEEN if ring < 18 else ROUND + BETWEEN):
				var mid: Vector2 = d * (s / 2.0 + Vector2(far, far))
				var r: Rect2 = Rect2(_inside(p["to"] + mid - s / 2.0, s).round(), s)      # where it is really drawn: half a pixel is enough to touch
				var cost: float = (absf(far) * 0.6 + 10.0 if d != Vector2.ZERO else 0.0) + (r.get_center() - p["to"] - mid).length() + (12.0 if d.y > 0.0 else 6.0 if d.y == 0.0 else 0.0)
				for other: Rect2 in blocked:
					if other.get_center().is_equal_approx(p["to"]):          # its own place
						continue
					var both: Rect2 = r.grow(GAP).intersection(other)
					cost += 40.0 + both.size.x * both.size.y * 2.0 if both.has_area() else 0.0
				if (taken + stand).any(func(o: Rect2) -> bool: return o.grow(1.0).intersects(r)):
					cost += ON_TOP                       # a long line, or one under another card, is better than two cards on one spot
				if _hidden(p["to"].clamp(r.position, r.end), p["to"], taken):
					cost += 400.0
				if _hidden(p["to"].clamp(r.position, r.end), p["to"], stand):
					cost += 150.0
				if cost < best:
					best = cost
					p["off"] = r.position - p["to"]
		if best >= ON_TOP:
			p["off"] = _anywhere(p["to"], s, taken + stand, p["off"])
		p["placed"] = true
		stand.append(Rect2(p["to"] + p["off"], s))
		blocked.append(stand[-1])


## A crowded corner: every spot round the place touches something. The nearest one in the whole room that does not.
func _anywhere(to: Vector2, s: Vector2, full: Array[Rect2], else_off: Vector2) -> Vector2:
	var best: float = INF
	var off: Vector2 = else_off
	var last: Vector2 = (room.end - s).floor()
	for y: int in range(ceili(room.position.y), int(last.y) + 1, 6):
		for x: int in range(ceili(room.position.x), int(last.x) + 1, 6):
			var r: Rect2 = Rect2(Vector2(x, y), s)
			var far: float = r.get_center().distance_squared_to(to)
			if far < best and not full.any(func(o: Rect2) -> bool: return o.grow(1.0).intersects(r)):
				best = far
				off = r.position - to
	return off


## Whether a line between the two would run under any of these.
func _hidden(from: Vector2, to: Vector2, under: Array[Rect2]) -> bool:
	for k: int in range(1, 8):
		var at: Vector2 = from.lerp(to, k / 8.0)
		if under.any(func(r: Rect2) -> bool: return r.has_point(at) and not r.has_point(to)):
			return true
	return false


func _inside(at: Vector2, s: Vector2) -> Vector2:
	return at.clamp(room.position, (room.end - s).max(room.position))


func _draw() -> void:
	for id: String in _pins:
		var p: Dictionary = _pins[id]
		if not p["placed"]:
			continue
		var r: Rect2 = Rect2((p["button"] as Button).position, (p["button"] as Button).size)
		var to: Vector2 = p["to"]
		var from: Vector2 = r.position + Vector2(r.size.x / 2.0, 16.0)
		if from.distance_to(to) > 34.0:                 # one that had to stand aside says where it belongs
			draw_line(from + from.direction_to(to) * 17.0, to, Color(UiKit.TEXT, 0.45), 1.0, true)
			draw_circle(to, 2.0, Color(UiKit.TEXT, 0.8), true, -1.0, true)
