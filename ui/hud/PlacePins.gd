class_name PlacePins extends Control
## The menus of the base, each pinned to the place it belongs to: a small card, and a line to the building. They follow the
## camera. Where a card stands is worked out again only once the camera has come to rest, so nothing jumps about on the way.

signal asked(id: String)

const FIRE: String = "fire"
const NAMES: Dictionary = {"workshop": "Workshop", "quarters": "Quarters", "infirmary": "Cots", "dig": "Ruins", FIRE: "At the fire"}
const FAR: float = 62.0                    # from further off than this the wards are the thing to touch
const GAP: float = 6.0

var fire: Vector3 = Vector3.INF            # where people gather, if there is such a place
var room: Rect2                            # what the rest of the base screen leaves free
var taken: Array[Rect2] = []               # and what lies inside that
var _pins: Dictionary = {}                 # id -> {"button", "tint", "off", "at", "to", "seen"}
var _made: String = ""
var _seen: Transform3D
var _seen_shift: float = 0.0
var _still: int = 0
var _solved: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func shows(id: String) -> bool:
	return visible and _pins.has(id) and bool(_pins[id]["seen"])


## What is free changed: a caption came or went, the window has another size.
func unsettle() -> void:
	_solved = false


func refresh(s: GameSession) -> void:
	var rows: Array[Array] = []
	for id: String in ThreeTerraceCitadel.PADS:
		if Onboarding.revealed(s, id) and ThreeTerraceCitadel.PADS[id]["at"].y > -10.0:
			var row: Array = about(s, id)
			if not row.is_empty():
				rows.append([id] + row)
	if fire != Vector3.INF and s.heroes.size() > 1 and (Onboarding.been_up(s) or s.heroes.size() >= 5):
		rows.append([FIRE, "hand", "Order everyone", UiKit.MARK])
	if str(rows) == _made:
		return
	_made = str(rows)
	var old: Dictionary = _pins
	_pins = {}
	for id: String in old:
		(old[id]["button"] as Button).queue_free()
	for r: Array in rows:
		_pins[r[0]] = {"button": _card(r[0], r[1], r[2], r[3]), "tint": r[3], "off": Vector2.ZERO, "at": Vector2.ZERO, "to": Vector2.ZERO, "seen": false, "placed": false}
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
	match id:
		"plaza":
			return [sign, "Summon someone" if s.beds_left() > 0 else "No bed left", UiKit.BLUE]
		"barracks":
			var hurt: int = s.heroes.filter(WoundTag.hurt).size()
			return [sign, "%d hurt" % hurt if hurt > 0 else "%d of %d beds" % [s.heroes.size(), s.citadel.housing_cap()], UiKit.RED if hurt > 0 or s.overcrowded() else UiKit.LINE]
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
	for state: Array in [["normal", 0.93, UiKit.SLATE], ["hover", 0.97, UiKit.RAISED], ["pressed", 1.0, UiKit.LINE]]:
		var f: StyleBoxFlat = UiKit.box(Color(state[2], state[1]), tint, 0, 0.0, 1)
		f.border_width_left = 3
		b.add_theme_stylebox_override(state[0], f)
	var title: String = NAMES.get(id, CitadelState.rows().get(id, {}).get("name", id))
	var words: VBoxContainer = UiKit.col([UiKit.label(title, 15, UiKit.TEXT, "strong"), UiKit.label(under, 13, UiKit.RED if tint == UiKit.RED else UiKit.SOFT)], -3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var line: HBoxContainer = UiKit.row([UiKit.glyph(sign, 20, UiKit.TEXT), words], 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 11
	b.add_child(line)
	b.visible = false
	add_child(b)
	b.size = Vector2(line.get_combined_minimum_size().x + 22.0, UiKit.TOUCH)
	return b


func _process(_delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	var moved: bool = cam.global_transform != _seen or cam.h_offset != _seen_shift
	# The camera glides to a stop and is never quite there, so a hair's breadth a frame counts as standing
	var slow: bool = cam.global_position.distance_to(_seen.origin) + absf(cam.h_offset - _seen_shift) < 0.02
	_seen = cam.global_transform
	_seen_shift = cam.h_offset
	_still = mini(_still + 1, 10) if slow else 0
	if not slow:
		_solved = false
	if not moved and _solved:
		return
	var near: bool = not cam is Node3D or float(cam.get("distance") if cam.get("distance") != null else 0.0) < FAR
	for id: String in _pins:
		var p: Dictionary = _pins[id]
		var at: Vector3 = fire if id == FIRE else ThreeTerraceCitadel.PADS[id]["at"] + Vector3(0, 0.6, 0)
		p["to"] = cam.unproject_position(at)
		p["seen"] = near and not cam.is_position_behind(at) and room.grow_side(SIDE_RIGHT, 70.0).has_point(p["to"])
	if not _solved and _still >= 2:
		_solve()
	for id: String in _pins:
		var p: Dictionary = _pins[id]
		var b: Button = p["button"]
		p["placed"] = p["placed"] and p["seen"]          # one that has just come into view waits until it has a spot
		b.visible = p["placed"]
		b.position = _inside(p["to"] + p["off"], b.size).round()
	queue_redraw()


## One after the other, each where it is in nobody's way: above its place if there is room, else beside or below it.
func _solve() -> void:
	_solved = true
	var blocked: Array[Rect2] = taken.duplicate()
	for id: String in _pins:
		if _pins[id]["seen"]:
			blocked.append(Rect2(_pins[id]["to"] - Vector2(12, 10), Vector2(24, 20)) if id != FIRE else Rect2(_pins[id]["to"] - Vector2(44, 46), Vector2(88, 60)))
	for id: String in _pins:
		var p: Dictionary = _pins[id]
		if not p["seen"]:
			continue
		var s: Vector2 = (p["button"] as Button).size
		var best: float = INF
		for ring: int in 5:
			var far: float = 16.0 + 27.0 * ring
			for d: Vector2 in [Vector2(0, -1), Vector2(-0.6, -1), Vector2(0.6, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(-0.6, 1), Vector2(0.6, 1)]:
				var mid: Vector2 = d * (s / 2.0 + Vector2(far, far))
				var r: Rect2 = Rect2(_inside(p["to"] + mid - s / 2.0, s), s)
				var cost: float = far * 0.6 + (r.get_center() - p["to"] - mid).length() + (12.0 if d.y > 0.0 else 6.0 if d.y == 0.0 else 0.0)
				for other: Rect2 in blocked:
					var both: Rect2 = r.grow(GAP).intersection(other)
					cost += 40.0 + both.size.x * both.size.y * 2.0 if both.has_area() else 0.0
				if _hidden(p["to"].clamp(r.position, r.end), p["to"]):
					cost += 400.0
				if cost < best:
					best = cost
					p["off"] = r.position - p["to"]
		p["placed"] = true
		blocked.append(Rect2(p["to"] + p["off"], s))


## Whether a line between the two would run under the frame.
func _hidden(from: Vector2, to: Vector2) -> bool:
	for k: int in range(1, 8):
		var at: Vector2 = from.lerp(to, k / 8.0)
		if taken.any(func(r: Rect2) -> bool: return r.has_point(at) and not r.has_point(to)):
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
		draw_line(to.clamp(r.position, r.end), to, Color(UiKit.TEXT, 0.6), 1.0, true)
		draw_circle(to, 3.0, UiKit.TEXT, true, -1.0, true)
