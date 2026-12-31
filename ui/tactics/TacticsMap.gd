class_name TacticsMap extends Control
## The floor from above, on the war table, worked with one finger:
##   drag from someone        draws the way their group will go
##   drag from the end of it  carries the line on
##   circle people            makes them a group of their own
##   tap someone              picks their group
##   tap the end of a line    turns it into an ambush point and back
## x runs to the right and z towards you, exactly as the camera shows the fight afterwards.

signal changed()

const COLORS: Array[Color] = [Color("86b4cc"), Color("dfb050"), Color("a3bd8a"), Color("a893ea"), Color("ede2cb")]
const GRAB: float = 27.0             # how far from a token or a line's end a finger may land
const MAX_POINTS: int = 7
const FACE: Vector2 = Vector2(27, 27)

enum Doing { NOTHING, PATH, LASSO }

var bp: FloorBlueprint
var seats: Dictionary = {}           # hero id -> where they stand when the door opens
var names: Dictionary = {}           # hero id -> given name
var leader: String = ""
var groups: Array[Dictionary] = []   # {heroes: Array[String], path: Array[Vector2], ambush: bool}; together they are the whole squad
var picked: int = 0
var note: String = ""
var _doing: Doing = Doing.NOTHING
var _trace: PackedVector2Array = []  # screen points of the drag
var _line: Array[Vector2] = []       # field points of the path being drawn
var _pulse: float = 0.0
var _ground: Array[Array] = []         # [where, colour] of open country, as far as they can see
var _faces: Dictionary = {}           # hero id -> the small picture that stands for them


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	custom_minimum_size = Vector2(260, 180)


func _process(delta: float) -> void:
	_pulse += delta
	_place_faces()
	queue_redraw()


## Everybody on the table is their own face. The lines are drawn underneath.
func _place_faces() -> void:
	for id: String in seats:
		if not _faces.has(id):
			var h: HeroData = GameState.session.hero(id) if GameState.session != null else null
			if h == null:
				continue
			_faces[id] = HeroPlate.face(h, FACE)
			add_child(_faces[id])
		var f: HeroPlate = _faces[id]
		f.position = (to_screen(seats[id]) - FACE / 2.0).round()
		f.size = FACE
		f.modulate = Color.WHITE if group_of(id) == picked else Color(0.62, 0.66, 0.74)


# ------------------------------------------------------------------ groups and plan

func set_squad(ids: Array[String]) -> void:
	groups = [{"heroes": ids.duplicate(), "path": [] as Array[Vector2], "ambush": false}]
	picked = 0


func load_groups(list: Array) -> void:
	var all: Array[String] = []
	all.assign(seats.keys())
	set_squad(all)
	for g: Dictionary in list:
		var who: Array[String] = []
		who.assign((g["heroes"] as Array).filter(func(id: String) -> bool: return all.has(id)))
		if who.is_empty():
			continue
		split_off(who)
		(groups[picked]["path"] as Array).assign(g["path"])
		groups[picked]["ambush"] = bool(g["ambush"])
	picked = 0


## Only groups with somewhere to go are part of a plan. The rest fight as they see fit.
func plan_groups() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g: Dictionary in groups:
		if not (g["path"] as Array).is_empty():
			out.append(g.duplicate(true))
	return out


func split_off(who: Array[String]) -> void:
	for i: int in groups.size():           # circling a group that already exists just picks it
		var h: Array = groups[i]["heroes"]
		if h.size() == who.size() and who.all(func(id: String) -> bool: return h.has(id)):
			picked = i
			return
	var ambush: bool = false
	for g: Dictionary in groups:
		for id: String in who:
			(g["heroes"] as Array).erase(id)
	groups.assign(groups.filter(func(g: Dictionary) -> bool: return not (g["heroes"] as Array).is_empty()))
	groups.append({"heroes": who.duplicate(), "path": [] as Array[Vector2], "ambush": ambush})
	picked = groups.size() - 1


func group_of(id: String) -> int:
	for i: int in groups.size():
		if (groups[i]["heroes"] as Array).has(id):
			return i
	return -1


func erase_path() -> void:
	(groups[picked]["path"] as Array).clear()
	groups[picked]["ambush"] = false
	changed.emit()


func toggle_ambush(i: int = -1) -> void:
	var g: Dictionary = groups[picked if i < 0 else i]
	if (g["path"] as Array).is_empty():
		note = "Draw where they should wait first."
		return
	g["ambush"] = not bool(g["ambush"])
	note = "They stay hidden there until something comes close." if g["ambush"] else "They walk there and carry on."
	changed.emit()


# ------------------------------------------------------------------ field <-> screen

## What of the floor lies on the table: all of a strip, and of open country only what is round the way in.
func _area() -> Rect2:
	return Rect2(Vector2.ZERO, bp.size) if bp.land == null else Rect2(bp.spawn_point() - Vector2(15.0, 10.5), Vector2(30.0, 21.0))


func _scale_of() -> float:
	return minf((size.x - 16.0) / _area().size.x, (size.y - 44.0) / _area().size.y)


func to_screen(p: Vector2) -> Vector2:
	return (size - Vector2(0, 20) - _area().size * _scale_of()) / 2.0 + (p - _area().position) * _scale_of()


func to_field(s: Vector2) -> Vector2:
	var p: Vector2 = (s - (size - Vector2(0, 20) - _area().size * _scale_of()) / 2.0) / _scale_of() + _area().position
	return p.clamp(_area().position.max(Vector2.ZERO) + Vector2(0.8, 0.8), _area().end.min(bp.size) - Vector2(0.8, 0.8))


func _middle(i: int) -> Vector2:
	var m: Vector2 = Vector2.ZERO
	var h: Array = groups[i]["heroes"]
	for id: String in h:
		m += (seats[id] as Vector2) / h.size()
	return m


func _token_at(s: Vector2) -> String:
	var best: String = ""
	var top: float = GRAB
	for id: String in seats:
		var d: float = to_screen(seats[id]).distance_to(s)
		if d < top:
			top = d
			best = id
	return best


func _end_at(s: Vector2) -> int:
	for i: int in groups.size():
		var p: Array = groups[i]["path"]
		if not p.is_empty() and to_screen(p[-1]).distance_to(s) < GRAB:
			return i
	return -1


# ------------------------------------------------------------------ the finger

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			begin(e.position)
		else:
			finish(e.position)
		accept_event()
	elif e is InputEventMouseMotion and _doing != Doing.NOTHING:
		follow(e.position)
		accept_event()


func begin(s: Vector2) -> void:
	_trace = [s]
	_line.clear()
	var id: String = _token_at(s)
	var tail: int = _end_at(s)
	if id != "":
		picked = group_of(id)
		_doing = Doing.PATH
	elif tail >= 0:
		picked = tail
		_line.assign(groups[tail]["path"])
		_doing = Doing.PATH
	else:
		_doing = Doing.LASSO
	changed.emit()


func follow(s: Vector2) -> void:
	if _trace.is_empty() or _trace[-1].distance_to(s) < 3.0:
		return
	_trace.append(s)
	if _doing == Doing.PATH:
		var p: Vector2 = to_field(s)
		var last: Vector2 = _line[-1] if not _line.is_empty() else _middle(picked)
		if p.distance_to(last) > 0.6:
			_line.append(p)


func finish(s: Vector2) -> void:
	follow(s)
	var length: float = 0.0
	for i: int in range(1, _trace.size()):
		length += _trace[i].distance_to(_trace[i - 1])
	match _doing:
		Doing.PATH:
			var tail: int = _end_at(_trace[0])
			if length < 14.0:
				if tail >= 0 and _token_at(_trace[0]) == "":
					toggle_ambush(tail)
				else:
					note = _group_words(picked)
			elif not _line.is_empty():
				(groups[picked]["path"] as Array).assign(simplify(_line))
				Sound.play("draw")
				note = "Tap the end of the line to make it an ambush point."
		Doing.LASSO:
			var who: Array[String] = []
			if length > 40.0 and _trace.size() > 4:
				for id: String in seats:
					if Geometry2D.is_point_in_polygon(to_screen(seats[id]), _trace):
						who.append(id)
			if not who.is_empty():
				split_off(who)
				Sound.play("draw")
				note = _group_words(picked)
			elif length > 40.0:
				note = "Nobody stands inside that circle."
	_doing = Doing.NOTHING
	_trace.clear()
	_line.clear()
	changed.emit()


func _group_words(i: int) -> String:
	var who: Array = (groups[i]["heroes"] as Array).map(func(id: String) -> String: return names[id])
	return "%s: drag from them to draw their way." % ", ".join(who)


## Ramer-Douglas-Peucker: keeps the corners a finger meant and drops its tremble. The tolerance grows
## until a handful of points is left, because that is all a frightened squad will remember.
static func simplify(points: Array[Vector2]) -> Array[Vector2]:
	var slack: float = 0.5
	var out: Array[Vector2] = _keep_corners(points, slack)
	while out.size() > MAX_POINTS:
		slack *= 1.4
		out = _keep_corners(points, slack)
	return out


static func _keep_corners(p: Array[Vector2], slack: float) -> Array[Vector2]:
	if p.size() < 3:
		return p.duplicate()
	var far: float = 0.0
	var at: int = 0
	for i: int in range(1, p.size() - 1):
		var d: float = p[i].distance_to(Geometry2D.get_closest_point_to_segment(p[i], p[0], p[-1]))
		if d > far:
			far = d
			at = i
	if far <= slack:
		return [p[0], p[-1]] as Array[Vector2]
	var a: Array[Vector2] = _keep_corners(p.slice(0, at + 1), slack)
	a.pop_back()
	a.append_array(_keep_corners(p.slice(at), slack))
	return a


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if bp == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a080b"))
	var k: float = _scale_of()
	var o: Vector2 = to_screen(_area().position)
	var field: Rect2 = Rect2(o, _area().size * k)
	draw_rect(field, Color("171215"))
	for x: int in range(0, int(_area().size.x) + 1, 2):
		draw_line(o + Vector2(x * k, 0), o + Vector2(x * k, field.size.y), Color(UiKit.MARK, 0.10 if x % 10 else 0.2), 1.0)
	for z: int in range(0, int(_area().size.y) + 1, 2):
		draw_line(o + Vector2(0, z * k), o + Vector2(field.size.x, z * k), Color(UiKit.MARK, 0.10 if z % 10 else 0.2), 1.0)
	for m: Vector3 in bp.mud:
		_patch(Vector2(m.x, m.y), m.z, Color("8a6440"), "mud", field)
	if "hazards" in bp:
		for h: Dictionary in bp.get("hazards"):
			_patch(h["pos"], float(h["radius"]), {"acid": UiKit.GREEN, "poison": UiKit.VIOLET, "magma": UiKit.RED, "frost": UiKit.BLUE}.get(h["kind"], UiKit.GOLD), "fire" if h["kind"] == "magma" else str(h["kind"]), field)
	if bp.land != null:                      # nobody has been there: as much as can be seen from where they come in
		if _ground.is_empty():
			_survey()
		draw_rect(field, Color("0c0a0b"))
		for g: Array in _ground:
			draw_rect(Rect2(to_screen(g[0]) - Vector2(0.27, 0.27) * k, Vector2(0.54, 0.54) * k), g[1])
	for w: Dictionary in bp.walls:
		var x: float = to_screen(Vector2(float(w["x"]), 0)).x
		for part: Array in [[0.0, float(w["gap_from"])], [float(w["gap_to"]), bp.size.y]]:
			var top: float = o.y + float(part[0]) * k
			var tall: float = (float(part[1]) - float(part[0])) * k
			draw_rect(Rect2(x - 4, top, 8, tall), Color("8a6440"))
			var y: float = top + 5.0
			while y < top + tall:
				draw_line(Vector2(x - 4, y), Vector2(x + 4, y), Color("4a3524"), 1.0)
				y += 7.0
	draw_rect(field, UiKit.LINE, false, 1.5)
	var small: Font = UiKit.font("label")
	draw_string(small, o + Vector2(6, 15), "Way in", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiKit.FAINT)
	_draw_foes(small)
	for i: int in groups.size():
		if i != picked:
			_draw_route(i)
	_draw_route(picked)
	for id: String in seats:
		_draw_token(id)
	if _doing == Doing.LASSO and _trace.size() > 1:
		draw_polyline(_trace, UiKit.TEXT, 2.0, true)
		draw_dashed_line(_trace[-1], _trace[0], Color(UiKit.TEXT, 0.5), 1.5, 6.0)
	var words: String = note if note != "" else "Drag from your people to draw their way in. Circle a few to split them off."
	draw_string(UiKit.font("body"), Vector2(8, size.y - 8), words, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, UiKit.SOFT)


func _patch(at: Vector2, radius: float, c: Color, word: String, field: Rect2) -> void:
	var p: Vector2 = to_screen(at)
	var r: float = radius * _scale_of()
	draw_circle(p, minf(r, minf(p.y - field.position.y, field.end.y - p.y) + 6.0), Color(c, 0.24))
	draw_string(UiKit.font("label"), p + Vector2(-30, 4), word, HORIZONTAL_ALIGNMENT_CENTER, 60, 12, c.lightened(0.25))


## The enemy as far as anyone knows: the first ones where they stand, the later ones fainter, in their turn.
func _survey() -> void:
	var from: Vector2 = bp.spawn_point()
	for y: int in bp.land.deep:
		for x: int in bp.land.wide:
			var at: Vector2 = Vector2(x + 0.5, y + 0.5) * Country.CELL
			var d: float = at.distance_to(from)
			if d < Explore.EYES and bp.sees(at.move_toward(from, 0.8), from):
				var c: Color = [Color("6b5a44"), Color("4a5638"), Color("625c56"), Color("3f6675"), Color("8a6440")][bp.land.solid[y * bp.land.wide + x]].lightened(0.12 * bp.land.rise(at))
				_ground.append([at, Color("0c0a0b").lerp(c, clampf((Explore.EYES - d) / 3.0, 0.0, 1.0))])


func _draw_foes(small: Font) -> void:
	if bp.land != null:
		return                               # who lives there is found out up there
	var taken: Array[Rect2] = []             # where a wave's word already stands
	for i: int in bp.enemy_squad_definitions.size():
		var w: Dictionary = bp.enemy_squad_definitions[i]
		var c: Color = Color(UiKit.VIOLET if w["ambush"] else UiKit.RED, 1.0 if i == 0 else 0.62 if w["ambush"] else 0.42)
		var mid: Vector2 = Vector2(0, INF)       # over the middle of the group, above its highest member
		for u: Dictionary in w["units"]:
			var p: Vector2 = to_screen(u["at"])
			mid = Vector2(mid.x + p.x / (w["units"] as Array).size(), minf(mid.y, p.y))
			var row: Dictionary = MonsterFactory.row(u["kind"])
			var r: float = 11.0 if bool(row.get("boss", false)) else 6.0
			match str(row["style"]):
				"ranged":
					draw_arc(p, r, 0, TAU, 16, c, 2.0, true)
					draw_line(p - Vector2(r, 0), p + Vector2(r, 0), c, 1.5)
				"magic":
					draw_arc(p, r, 0, TAU, 16, c, 2.0, true)
					draw_circle(p, 2.0, c)
				_:
					draw_colored_polygon(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(r * 0.8, -r), p + Vector2(r * 0.8, r)]), c)
			if bool(row.get("boss", false)):
				draw_texture_rect(UiKit.icon_texture("crown"), Rect2(p + Vector2(-9, -30), Vector2(18, 18)), false)
				draw_string(UiKit.font("strong"), p + Vector2(-80, 28), bp.boss_title, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, UiKit.TEXT)
		if i > 0:
			var word: String = "Ambush" if w["ambush"] else ["", "second wave", "third wave", "fourth wave", "fifth wave"][mini(i, 4)]
			var wide: float = small.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var box: Rect2 = Rect2(mid + Vector2(-wide / 2.0, -26), Vector2(wide, 14))
			while taken.any(func(r: Rect2) -> bool: return r.intersects(box)):
				box.position.y -= 14.0           # two waves that come from nearly the same place are written one over the other
			taken.append(box)
			draw_string(small, Vector2(mid.x - 50, box.position.y + 12), word, HORIZONTAL_ALIGNMENT_CENTER, 100, 13, Color(c, 0.95))


func _draw_route(i: int) -> void:
	if i >= groups.size():
		return
	var pts: Array[Vector2] = []
	pts.assign(_line if _doing == Doing.PATH and i == picked and not _line.is_empty() else groups[i]["path"])
	if pts.is_empty():
		return
	var c: Color = COLORS[i % COLORS.size()]
	var on: bool = i == picked
	var line: PackedVector2Array = [to_screen(_middle(i))]
	for p: Vector2 in pts:
		line.append(to_screen(p))
	if on:
		draw_polyline(line, Color(c, 0.22), 11.0, true)
	draw_polyline(line, Color(c, 1.0 if on else 0.6), 3.0, true)
	for j: int in range(1, line.size() - 1):
		draw_circle(line[j], 3.5, c)
	var tip: Vector2 = line[-1]
	if bool(groups[i]["ambush"]):
		draw_circle(tip, 13.0, Color("0a080b"))
		draw_arc(tip, 13.0, 0, TAU, 28, c, 2.0, true)
		draw_texture_rect(UiKit.icon_texture("eye"), Rect2(tip - Vector2(9, 9), Vector2(18, 18)), false)
	else:
		var d: Vector2 = (tip - line[-2]).normalized()
		draw_colored_polygon(PackedVector2Array([tip + d * 10.0, tip - d * 6.0 + d.orthogonal() * 9.0, tip - d * 6.0 - d.orthogonal() * 9.0]), c)


func _draw_token(id: String) -> void:
	var i: int = group_of(id)
	var c: Color = COLORS[i % COLORS.size()]
	var p: Vector2 = to_screen(seats[id])
	var on: bool = i == picked
	var r: Rect2 = Rect2((p - FACE / 2.0).round(), FACE)
	if on:
		draw_rect(r.grow(4.0 + sin(_pulse * 4.0) * 0.8), Color(c, 0.35), false, 1.5)
	draw_rect(r.grow(2.0), c if on else Color(c, 0.55))
	if not _faces.has(id):
		draw_string(UiKit.font("title"), p + Vector2(-12, 5.5), str(names[id]).left(2), HORIZONTAL_ALIGNMENT_CENTER, 24, 15, UiKit.SLATE)
	if id == leader:                     # beside them, clear of whoever stands behind
		draw_texture_rect(UiKit.icon_texture("crown"), Rect2(r.position + Vector2(-20, 6), Vector2(14, 14)), false)
