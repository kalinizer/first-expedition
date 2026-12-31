class_name Watching extends Node
## Notes during a fight who of the squad was really to be seen: inside the picture, large enough, not under a panel or behind something huge,
## and no menu in front. When the fight is over it tells the game once, and Oath believes it. It decides nothing.
## Ticks are those of the fight's own clock (sim.time / DT), as in Oath.

var sim: CombatSimulator
var view: ArenaView
var hud: CombatHUD

var _wait: float = 0.0
var _now: Dictionary = {}                 # hero id -> [from, to, sim.ticks at the last look]
var _done: Array[Array] = []              # [hero id, from, to]
var _sent: bool = false


static func beside(over: CombatHUD) -> Watching:
	var w: Watching = Watching.new()
	w.hud = over
	w.sim = over.sim
	w.view = over.view
	return w


static func rules() -> Dictionary:
	return Tables.table("salin_oath")["look"]


func _process(delta: float) -> void:
	if _sent or sim == null or not Salin.in_fight(sim, "oath"):
		return
	_wait -= delta
	if _wait > 0.0 and sim.outcome == "":
		return
	_wait = float(rules()["every"])
	if is_instance_valid(view) and not menu():
		_look()
	if sim.outcome != "":
		_sent = true
		if GameState.link == null:       # a server takes nothing else before the fight is put away, see Main
			GameState.watched_fight(spans())


func _look() -> void:
	var screen: Rect2 = hud.get_viewport_rect()
	var panels: Array[Rect2] = under()
	for u: CombatUnit in sim.units:
		if u.hero == null or u.gone or view.shown_position(u.uid) == Vector3.ZERO or view.camera.is_position_behind(view.shown_position(u.uid)):
			continue
		if view._hidden_part(u) < 1.0 - float(rules()["free"]) and sees(body(u), screen, panels):
			note(u.hero.hero_id, Oath.tick_of(sim.time), sim.ticks)


## Something lies over the whole fight: the game stands still, or a page is open on top of it.
func menu() -> bool:
	return GameState.paused or not hud.is_visible_in_tree() or _over().any(func(c: Control) -> bool: return _whole(c))


func _whole(c: Control) -> bool:
	var all: Vector2 = hud.get_viewport_rect().size
	return c.size.x >= all.x * 0.9 and c.size.y >= all.y * 0.9


## Whatever the screen puts in front of the interface of the fight and that can be touched.
func _over() -> Array[Control]:
	var out: Array[Control] = []
	for i: int in range(hud.get_index() + 1, hud.get_parent().get_child_count()):
		var c: Control = hud.get_parent().get_child(i) as Control
		if c != null and c.is_visible_in_tree() and c.modulate.a > 0.1 and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			out.append(c)
	return out


## The HUD's own list, and besides it every panel that was opened since.
func under() -> Array[Rect2]:
	var out: Array[Rect2] = hud.covered()
	for c: Control in _over():
		out.append(c.get_global_rect())
	for n: Node in hud.get_children():
		var c: Control = n as Control
		if c != null and c.is_visible_in_tree() and c.modulate.a > 0.1 and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and not _whole(c):
			out.append(c.get_global_rect())
	return out


## Where somebody stands on the screen, from the feet to the hair, in interface units.
func body(u: CombatUnit) -> Rect2:
	var feet: Vector2 = view.camera.unproject_position(view.shown_position(u.uid))
	var top: Vector2 = view.head(u)
	var tall: float = maxf(0.0, feet.y - top.y)
	return Rect2(feet.x - tall * 0.2, top.y, tall * 0.4, tall)


## Large enough, and enough of it inside the picture and under nothing.
static func sees(body_of: Rect2, screen: Rect2, panels: Array[Rect2]) -> bool:
	if body_of.size.y < screen.size.y * float(rules()["tall"]):
		return false
	var free: int = 0
	for x: int in 3:
		for y: int in 5:
			var p: Vector2 = body_of.position + body_of.size * Vector2((x + 0.5) / 3.0, (y + 0.5) / 5.0)
			if screen.has_point(p) and not panels.any(func(r: Rect2) -> bool: return r.has_point(p)):
				free += 1
	return free >= ceili(15.0 * float(rules()["free"]))


## Seen now. Under a second out of sight is still the same look, by the clock of the fight and by that of the player.
func note(id: String, tick: int, real: int) -> void:
	var was: Array = _now.get(id, [])
	if not was.is_empty() and tick - int(was[1]) < int(rules()["gap"]) and real - int(was[2]) < int(rules()["gap"]):
		was[1] = tick
		was[2] = real
		return
	if not was.is_empty():
		_done.append([id, was[0], was[1]])
	_now[id] = [tick, tick, real]


## The longest of them, in the order in which they began.
func spans() -> Array[String]:
	var all: Array[Array] = _done.duplicate()
	for id: String in _now:
		all.append([id, _now[id][0], _now[id][1]])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[2] - a[1] > b[2] - b[1] if a[2] - a[1] != b[2] - b[1] else a[1] < b[1] if a[1] != b[1] else a[0] < b[0])
	all = all.slice(0, int(rules()["most"]))
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] if a[1] != b[1] else a[0] < b[0])
	var out: Array[String] = []
	for a: Array in all:
		out.append("%s:%d:%d" % [a[0], a[1], a[2]])
	return out
