class_name LandMap extends Control
## The country as the squad knows it, in the corner of a fight on a floor to explore: only what they have laid eyes on, with
## themselves in the middle, so it never says how much more there is. Small it is only looked at: a tap opens it. Open, a tap
## anywhere, dark or not, points them that way, and the corner folds it up again.

const SMALL: Vector2 = Vector2(104, 78)
const BIG: Vector2 = Vector2(232, 174)
const METRES: float = 34.0               # how much of the land fits across it
const FAR: float = 48.0                  # and across the open one
const CORNER: float = 48.0               # the part of the open one that folds it up
const OPEN_FOR: float = 9.0              # an open map nobody touches folds itself up

var sim: CombatSimulator
var view: ArenaView
var _age: float = 0.0
var _mid: Vector2 = Vector2.INF
var _big: bool = false
var _idle: float = 0.0


func _init() -> void:
	custom_minimum_size = SMALL
	size = SMALL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tooltip_text = "Tap to open the map"


func unfold(open: bool) -> void:
	_big = open
	_idle = 0.0
	custom_minimum_size = BIG if open else SMALL
	size = custom_minimum_size
	tooltip_text = "Tap to point them there" if open else "Tap to open the map"


func _process(delta: float) -> void:
	_age += delta
	_idle += delta
	if _big and _idle > OPEN_FOR:
		unfold(false)
	var to: Vector2 = Explore.middle(sim)
	_mid = to if _mid == Vector2.INF else _mid.lerp(to, 1.0 - exp(-delta * 3.0))
	queue_redraw()


func _by() -> float:
	return size.x / (FAR if _big else METRES)


func to_map(p: Vector2) -> Vector2:
	return size * 0.5 + (p - _mid) * _by()


func _gui_input(e: InputEvent) -> void:
	var tap: InputEventMouseButton = e as InputEventMouseButton
	if tap == null or not tap.pressed or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if not _big or (tap.position.x > size.x - CORNER and tap.position.y > size.y - CORNER):
		unfold(not _big)
		Sound.play("tap")
		return
	_idle = 0.0
	var at: Vector2 = _mid + (tap.position - size * 0.5) / _by()
	var r: Dictionary = GameState.point_way(at.clamp(Vector2(0.5, 0.5), sim.bp.size - Vector2(0.5, 0.5)))
	Sound.play("tap" if r["ok"] else "refuse")
	var hud: CombatHUD = get_parent() as CombatHUD
	if r["ok"]:
		unfold(false)                        # they are on their way, and the field is worth more than the map
	elif hud != null:
		hud.flash_reason(r["reason"])


## Something at the rim points to what is further away than the map reaches.
func _held(p: Vector2, margin: float) -> Vector2:
	return p.clamp(Vector2(margin, margin), size - Vector2(margin, margin))


func _draw() -> void:
	if sim == null or not Explore.on(sim) or view == null or view.place.unseen == null or _mid == Vector2.INF:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("14110f", 0.93))
	draw_texture_rect(view.place.unseen.chart, Rect2(to_map(Vector2.ZERO), sim.bp.size * _by()), false)
	var aim: int = int(sim.tour["aim"])
	if aim >= 0:
		var at: Vector2 = _held(to_map(sim.bp.land.sites[aim]), 9.0)
		draw_arc(at, 6.0 + 1.5 * sin(_age * 4.0), 0.0, TAU, 20, UiKit.GOLD if int(sim.tour["told"]) == aim else UiKit.MARK, 2.0, true)
	for f: Dictionary in sim.tour["finds"]:
		if f["by"] == "" and view.place.unseen.at(f["at"]) > 0.4:
			var at: Vector2 = to_map(f["at"])
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)]), UiKit.GOLD)
	if sim.bp.trodden.has("camp"):           # the fire from last time
		draw_circle(to_map(sim.bp.trodden["camp"]["at"]), 4.0, UiKit.GOLD)
		draw_arc(to_map(sim.bp.trodden["camp"]["at"]), 6.5, 0.0, TAU, 14, UiKit.GOLD, 1.5, true)
	if sim.bp.mission == "" and not SideDoors.is_door(sim.bp.floor_number):
		for pin: Array in Trodden.of(GameState.session, sim.bp.floor_number).get("pins", []):      # what the Master marked at home
			var at: Vector2 = to_map(Vector2(pin[0], pin[1]) / 10.0)
			draw_line(at, at + Vector2(0, -10), UiKit.MARK, 2.0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -11), at + Vector2(7, -8), at + Vector2(0, -5)]), UiKit.MARK)
			if _big:
				draw_string(UiKit.font("label"), at + Vector2(9, -4), pin[2], HORIZONTAL_ALIGNMENT_LEFT, size.x - at.x - 10.0, 12, UiKit.MARK)
	var high: Dictionary = _landmark()       # seen over every roof, so it is known from the start
	if not high.is_empty():
		var at: Vector2 = to_map(high["at"])
		draw_colored_polygon(PackedVector2Array([at + Vector2(-3, 4), at + Vector2(-1.5, -7), at + Vector2(1.5, -7), at + Vector2(3, 4)]), UiKit.TEXT)
		if _big:
			draw_string(UiKit.font("label"), at + Vector2(7, 1), high["name"], HORIZONTAL_ALIGNMENT_LEFT, size.x - at.x - 8.0, 12, UiKit.TEXT)
	var goal: Vector2 = _held(to_map(sim.bp.objective_point() if not WayBack.on(sim) else sim.bp.spawn_point()), 10.0)
	draw_line(goal + Vector2(-3, 7), goal + Vector2(-3, -7), UiKit.TEXT, 2.0)
	draw_colored_polygon(PackedVector2Array([goal + Vector2(-2, -7), goal + Vector2(8, -3.5), goal + Vector2(-2, 0)]), UiKit.RED)
	for u: CombatUnit in sim.units:
		if u.active() and (u.team == 0 or not u.hidden and not u.lurker and view.place.unseen.at(u.pos) > 0.3):
			draw_circle(to_map(u.pos), 3.4, Color("14110f"))
			draw_circle(to_map(u.pos), 2.5, UiKit.RED if u.team == 1 else UiKit.GOLD if u.leader else UiKit.TEXT)
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.LINE, false, 2.0)
	if _big:                             # the way back, in the corner
		var c: Vector2 = size - Vector2(17, 17)
		draw_rect(Rect2(size - Vector2(34, 34), Vector2(33, 33)), Color(UiKit.SLATE, 0.8))
		draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), UiKit.TEXT, 2.0, true)
		draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), UiKit.TEXT, 2.0, true)


var _tall: Dictionary = {}
var _tall_of: CombatSimulator


func _landmark() -> Dictionary:
	if _tall_of != sim:
		_tall_of = sim
		_tall = Places.landmark(sim.bp)
	return _tall
