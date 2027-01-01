class_name TacticalSwipeOverlay extends Control
## Everything drawn over the fight in one canvas pass: health bars, refusal tags, damage numbers,
## the banner, and the arrow under your finger while time runs at a quarter speed.

var view: ArenaView
var aiming: bool = false
var from_point: Vector2            # on the ground, in metres
var to_point: Vector2
var part: String = ""              # the piece of a boss the finger is on
var placing: Dictionary = {}       # a shop item looking for its spot, at to_point
var keep_clear: Callable           # -> Array[Rect2], the parts of the screen that belong to the HUD
var _numbers: Array[Dictionary] = []
var _banners: Array[Dictionary] = []
var _late: Array[Array] = []
var _since_name: float = 99.0
var _words: FightLettering = FightLettering.new()      # what they do and what they say
var _name_wide: Dictionary = {}    # uid -> how wide the name is
var _named: Dictionary = {}        # the same, for those whose name is shown now
var _plates: Dictionary = {}       # this frame's ArenaView.plates()
var _faces: Array[Rect2] = []      # the squad's faces, which nothing may cover

const NAME_SIZE: int = 13
const BANNER_SIZE: int = 20
const NUMBER_SIZE: int = 19
const NAME_EVERY: float = 6.0          # seconds between two names of techniques
const MOST_NUMBERS: int = 7            # more than this at once is noise, and the oldest gives way


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Hits on the same body inside half a second add up in one number, and what cannot be added takes
## the next lane up. So there is never one number on top of another. away: the direction on screen the blow went;
## the number leaves on that side, clear of the two who are fighting.
func number(uid: int, at: Vector3, text: String, color: Color, scale_by: float, away: Vector2 = Vector2.ZERO) -> void:
	var lanes: Array[int] = []
	for n: Dictionary in _numbers:
		if int(n["uid"]) != uid and Vector2(n["at"].x - at.x, n["at"].z - at.z).length() > 1.7:
			continue
		if int(n["uid"]) == uid and float(n["t"]) < 0.45 and n["color"] == color and text.is_valid_int() and str(n["text"]).is_valid_int():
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
	_numbers.append({"uid": uid, "at": at, "text": text, "color": color, "size": scale_by, "t": 0.0, "lane": lane, "side": 1.0 if away.x >= 0.0 else -1.0})
	if _numbers.size() > MOST_NUMBERS:
		_numbers.pop_front()


## A deed is lettered beside the one who does it, a sentence goes to the line above the strips.
## weight: 0 the name of a technique, which is said now and then, 1 what somebody does for somebody, 2 what will be told at home.
func say(uid: int, text: String, color: Color, weight: int = 1) -> void:
	if weight == 0:
		if _words.busy() or _since_name < NAME_EVERY:
			return
		_since_name = 0.0
	_words.say(view.sim.unit(uid) if view != null and view.sim != null else null, uid, text, color, weight)


func banner(text: String, tone: String) -> void:
	_banners.append({"text": text, "color": {"bad": UiKit.RED, "good": UiKit.GREEN, "star": UiKit.GOLD, "portal": UiKit.GREEN}.get(tone, UiKit.TEXT), "grave": tone == "grave", "t": 0.0})
	if _banners.size() > 2:
		_banners.pop_front()


func _process(delta: float) -> void:
	for list: Array in [_numbers, _banners]:
		for n: Dictionary in list.duplicate():
			n["t"] = float(n["t"]) + delta
			if float(n["t"]) > (0.8 if list == _numbers else 2.2):
				list.erase(n)
	_since_name += delta
	_words.step(delta)
	# Everything here is placed where the camera says, so this covers the whole screen even when the rest of the
	# interface keeps clear of a camera notch
	var shift: Vector2 = -(get_parent() as Control).global_position if get_parent() is Control else Vector2.ZERO
	var whole: Vector2 = get_viewport_rect().size
	if position != shift or size != whole:
		position = shift
		size = whole
	queue_redraw()


func _outlined(f: Font, at: Vector2, text: String, size_px: int, color: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(f, at, text, align, width, size_px, 4, Color(0.03, 0.04, 0.06, color.a))
	draw_string(f, at, text, align, width, size_px, color)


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
	var top: float = (62.0 if view.sim.the_boss() != null else 42.0) + view.hint_room
	for i: int in _banners.size():
		var b: Dictionary = _banners[i]
		var a: float = clampf(float(b["t"]) * 6.0, 0.0, 1.0) * clampf((2.2 - float(b["t"])) * 2.5, 0.0, 1.0)
		var w: float = FightLettering.roomy("title").get_string_size(b["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, BANNER_SIZE).x
		var y: float = top + i * 28.0
		if b["grave"]:                           # somebody died. This one is not a passing remark
			var r: Rect2 = Rect2(size.x / 2.0 - w / 2.0 - 26.0, y - 3.0, w + 52.0, 34.0)
			Frame.plate(self, r, Frame.METAL[1], a)
			taken.append(r)
			top += 14.0
			_late.append([Vector2(0, y + 21), b["text"], Color(b["color"], a)])
			continue
		taken.append(Rect2(size.x / 2.0 - w / 2.0 - 6, y, w + 12, 28))
		_late.append([Vector2(0, y + 22), b["text"], Color(b["color"], a)])
	_draw_structures(cam)
	_faces.clear()
	for u: CombatUnit in sim.living(0):
		_faces.append(FightLettering.face(view, u))
		if not _name_wide.has(u.uid):
			_name_wide[u.uid] = UiKit.font("strong").get_string_size(u.label, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + 4.0
	_words.place(self, taken, _faces)
	_named.clear()                     # only those whose name is worth the room
	for u: CombatUnit in sim.living(0):
		if FightLettering.named(u):
			_named[u.uid] = _name_wide[u.uid]
	_plates = view.plates(_named, taken)
	for uid: int in _plates:
		var u: CombatUnit = sim.unit(uid)
		if not ArenaView.numbers and u.ratio() < 0.995 and not _named.has(uid):
			continue                       # no bars either: the body says how it is
		FightLettering.plate(self, view, u, _plates[uid], float(_named.get(uid, 0.0)) if _plates[uid]["named"] else 0.0, NAME_SIZE)
		if FightLettering.named(u) or u.ratio() < 0.995:
			taken.append(_plates[uid]["rect"] if _named.has(uid) else Rect2(FightLettering.brow(view, u) - Vector2(16, 9), Vector2(32, 7)))
	FightLettering.tags(self, view, _plates, taken, _faces, size)
	var flying: Array[Rect2] = []
	for n: Dictionary in _numbers:
		_draw_number(cam, n, flying, taken)
	draw_set_transform(Vector2.ZERO)
	_words.draw(self)                  # over the numbers: a name matters more than how hard the hit was
	for l: Array in _late:             # but the words themselves go over the flying numbers
		draw_string_outline(FightLettering.roomy("title"), l[0], l[1], HORIZONTAL_ALIGNMENT_CENTER, size.x, BANNER_SIZE, 8, Color(0.03, 0.04, 0.06, (l[2] as Color).a))
		draw_string(FightLettering.roomy("title"), l[0], l[1], HORIZONTAL_ALIGNMENT_CENTER, size.x, BANNER_SIZE, l[2])
	_draw_plan(cam)
	_draw_snaps(cam)
	_draw_off_screen(cam)
	if not placing.is_empty():
		_draw_spot(cam)
	elif aiming:
		_draw_arrow(cam)


## Scanlines, a cold edge and a drifting sweep: the client is straining to hold the moment.
func _draw_slow_time() -> void:
	var y: float = 0.0
	while y < size.y:
		draw_rect(Rect2(0, y, size.x, 1), Color(UiKit.MARK, 0.075))
		y += 3.0
	var sweep: float = fposmod(Time.get_ticks_msec() * 0.05, size.y + 60.0) - 60.0
	draw_polygon(PackedVector2Array([Vector2(0, sweep), Vector2(size.x, sweep), Vector2(size.x, sweep + 60), Vector2(0, sweep + 60)]),
		PackedColorArray([Color(UiKit.MARK, 0.0), Color(UiKit.MARK, 0.0), Color(UiKit.MARK, 0.07), Color(UiKit.MARK, 0.07)]))
	CombatHUD.frame(self, Color(0.02, 0.10, 0.16, 0.55), 70.0)
	draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(UiKit.MARK, 0.55), false, 2.0)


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


## Out to the side the blow went and up in a short arc, wherever it covers no face, no name and no other number.
func _draw_number(cam: Camera3D, n: Dictionary, flying: Array[Rect2], taken: Array[Rect2]) -> void:
	var t: float = float(n["t"])
	var m: float = view.metre(n["at"])
	var size_by: float = float(n["size"])
	var wide: float = UiKit.font("mono").get_string_size(n["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE).x * size_by
	var tall: float = NUMBER_SIZE * size_by * 0.8
	var p: Vector2 = cam.unproject_position(n["at"])
	if not n.has("shift"):               # chosen once, when it appears; after that it only flies
		var side: float = n["side"]
		n["shift"] = Vector2(side * 0.75 * m, 0.0)
		for try: Vector2 in [Vector2(side * 0.75, 0.0), Vector2(side * 0.95, -0.55), Vector2(side * 0.95, 0.5), Vector2(-side * 0.95, 0.1), Vector2(side * 1.3, 0.0),
				Vector2(0.0, -1.7), Vector2(-side * 1.1, -0.6), Vector2(side * 0.5, 0.9), Vector2(side * 1.4, -1.0)]:
			var r: Rect2 = Rect2(p + try * m - Vector2(wide / 2.0, tall), Vector2(wide, tall + 0.35 * m))
			r.position.y -= 0.35 * m
			var free: bool = true
			for o: Rect2 in _faces + flying + taken:
				free = free and not o.intersects(r)
			if free:
				n["shift"] = try * m
				break
	var out: float = 1.0 - pow(1.0 - clampf(t / 0.5, 0.0, 1.0), 2.0)
	p += (n["shift"] as Vector2) * (0.55 + 0.45 * out) - Vector2(0, (0.35 * out) * m)
	flying.append(Rect2(p - Vector2(wide / 2.0, tall), Vector2(wide, tall)))
	var pop: float = 1.0 + 0.6 * pow(1.0 - clampf(t / 0.12, 0.0, 1.0), 2.0)
	draw_set_transform(p, 0.0, Vector2.ONE * pop * size_by)
	_outlined(UiKit.font("mono"), Vector2(-40, 0), n["text"], NUMBER_SIZE, Color(n["color"], clampf((0.8 - t) * 4.0, 0.0, 1.0)), 80, HORIZONTAL_ALIGNMENT_CENTER)
	draw_set_transform(Vector2.ZERO)


const EDGE: Vector4 = Vector4(26, 54, 26, 104)      # left, top, right, bottom: where an arrow at the edge may stand


## Where an arrow for somebody out of sight stands and which way it points: [place, direction], or [] when they are in sight.
static func edge_arrow(at: Vector2, screen: Vector2) -> Array:
	var inside: Rect2 = Rect2(EDGE.x, EDGE.y, screen.x - EDGE.x - EDGE.z, screen.y - EDGE.y - EDGE.w)
	if Rect2(Vector2.ZERO, screen).grow(-8.0).has_point(at):
		return []
	var on: Vector2 = at.clamp(inside.position, inside.end)
	return [on, (at - on).normalized()]


## A friend who is being struck at and cannot be seen: a red arrow at the edge, toward them, with their name.
func _draw_off_screen(cam: Camera3D) -> void:
	var f: Font = UiKit.font("strong")
	for u: CombatUnit in view.sim.living(0):
		if not view.under_attack(u):
			continue
		var found: Array = edge_arrow(cam.unproject_position(view.shown_position(u.uid) + Vector3(0, 1.0, 0)), size)
		if found.is_empty():
			continue
		var tip: Vector2 = (found[0] as Vector2) + (found[1] as Vector2) * 10.0
		var d: Vector2 = found[1]
		var n: Vector2 = d.orthogonal()
		var shape: PackedVector2Array = [tip, tip - d * 18.0 + n * 10.0, tip - d * 13.0, tip - d * 18.0 - n * 10.0]
		draw_colored_polygon(shape, UiKit.RED)
		shape.append(tip)
		draw_polyline(shape, Color(0.03, 0.04, 0.06), 2.0, true)
		var wide: float = f.get_string_size(u.label, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
		var at: Vector2 = tip - d * 34.0 + Vector2(-wide / 2.0, 5.0)
		_outlined(f, at.clamp(Vector2(4, 16), size - Vector2(wide + 4, 8)), u.label, NAME_SIZE, UiKit.TEXT)


## The squad's plan in a word over the leader, until they move.
func _draw_plan(cam: Camera3D) -> void:
	if view.plan_word == "" or view.sim.ticks > 0 or GameState.standing <= 0.0 or view.looking > 0.0:
		return
	for u: CombatUnit in view.sim.living(0):
		if u.leader:
			var f: Font = FightLettering.roomy("title")
			var at: Vector2 = cam.unproject_position(view.shown_position(u.uid) + Vector3(0, ArenaView.HEAD_TOP + 0.5, 0))
			var wide: float = f.get_string_size(view.plan_word, HORIZONTAL_ALIGNMENT_LEFT, -1, BANNER_SIZE).x
			_outlined(f, Vector2(clampf(at.x - wide / 2.0, 6.0, size.x - wide - 6.0), maxf(28.0, at.y - 14.0)), view.plan_word, BANNER_SIZE, UiKit.GOLD)


## The tie between healer and healed, coming apart in the middle.
func _draw_snaps(cam: Camera3D) -> void:
	for s: Dictionary in view.snaps:
		var a: Vector2 = cam.unproject_position(view.shown_position(int(s["a"])) + Vector3(0, 1.1, 0))
		var b: Vector2 = cam.unproject_position(view.shown_position(int(s["b"])) + Vector3(0, 1.1, 0))
		var t: float = float(s["t"]) / ArenaView.SNAP
		var apart: float = smoothstep(0.0, 0.5, t) * 0.42
		var drop: Vector2 = Vector2(0, 26.0 * t * t)
		var color: Color = Color(UiKit.RED if s["ours"] else UiKit.TEXT, 1.0 - smoothstep(0.65, 1.0, t))
		for half: Array in [[a, b], [b, a]]:
			var end: Vector2 = (half[0] as Vector2).lerp(half[1], 0.5 - apart) + drop
			draw_line(half[0], end, Color(0.03, 0.04, 0.06, color.a), 5.0, true)
			draw_line(half[0], end, color, 2.0, true)
			for ray: float in [-0.9, 0.9]:      # the frayed end
				draw_line(end, end + ((half[1] as Vector2) - (half[0] as Vector2)).normalized().rotated(ray) * 7.0, color, 1.5, true)


## Barricades and whatever else the squad has to keep standing.
func _draw_structures(cam: Camera3D) -> void:
	for b: Dictionary in view.sim.structures:
		if float(b["hp"]) <= 0.0 or float(b["hp"]) >= float(b["max_hp"]):
			continue
		var p: Vector2 = cam.unproject_position(ArenaView.to3(b["pos"], 1.9))
		draw_rect(Rect2(p.x - 21, p.y - 1, 42, 6), Color(0.04, 0.05, 0.08, 0.85))
		draw_rect(Rect2(p.x - 20, p.y, 40.0 * float(b["hp"]) / float(b["max_hp"]), 4), Color("d9ab78"))


func _ground_ring(cam: Camera3D, at: Vector2, radius: float) -> PackedVector2Array:
	var ring: PackedVector2Array = []
	for i: int in 41:
		ring.append(cam.unproject_position(ArenaView.to3(at + Vector2.from_angle(TAU * i / 40.0) * radius, 0.05)))
	return ring


func _feet(u: CombatUnit) -> Vector2:
	var p: Vector3 = view.shown_position(u.uid)
	return Vector2(p.x, p.z)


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
				draw_polyline(_ground_ring(cam, _feet(u), 0.72), UiKit.GOLD, 2.0, true)


func _draw_arrow(cam: Camera3D) -> void:
	var a: Vector2 = cam.unproject_position(ArenaView.to3(from_point, 0.05))
	var b: Vector2 = cam.unproject_position(ArenaView.to3(to_point, 0.05))
	draw_polyline(_ground_ring(cam, from_point, InterferenceController.ARROW_REACH), Color(UiKit.MARK, 0.45), 1.5, true)
	var goblins: bool = view.sim.mock_side == "monsters"
	for u: CombatUnit in view.sim.living(1 if goblins else 0):
		if u.pos.distance_to(from_point) <= InterferenceController.ARROW_REACH:
			draw_polyline(_ground_ring(cam, _feet(u), 0.72), UiKit.MARK, 2.0, true)
	if a.distance_to(b) < 14.0:
		return
	var d: Vector2 = (b - a).normalized()
	var n: Vector2 = d.orthogonal()
	var neck: Vector2 = b - d * 20.0
	draw_line(a, neck, Color(UiKit.MARK, 0.28), 12.0, true)
	draw_line(a, neck, UiKit.MARK, 4.0, true)
	draw_colored_polygon(PackedVector2Array([b, neck + n * 13.0, neck - n * 13.0]), UiKit.MARK)
	var piece: Dictionary = CombatRules.part(view.sim, part)
	if not piece.is_empty():
		draw_polyline(_ground_ring(cam, view.sim.the_boss().pos, view.sim.the_boss().radius + 0.5), UiKit.GOLD, 2.5, true)
		var words: String = "Break the %s" % str(piece["name"]).to_lower()
		draw_rect(Rect2(b + Vector2(10, -26), Vector2(UiKit.font("strong").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 14.0, 25)), Color(UiKit.SLATE, 0.9))
		_outlined(UiKit.font("strong"), b + Vector2(16, -8), words, 16, UiKit.GOLD)
		return
	var danger: float = 0.0 if goblins else view.sim.danger_at(to_point)
	if danger >= 25.0:
		_outlined(UiKit.font("strong"), b + Vector2(16, -8), "Dangerous" if danger < 60.0 else "Very dangerous", 15, UiKit.GOLD if danger < 60.0 else UiKit.RED)
