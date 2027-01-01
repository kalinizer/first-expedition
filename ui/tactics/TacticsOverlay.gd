class_name TacticsOverlay extends Sheet
## The war table: draw before the fight what cannot be said during it. Nothing here is needed. "Use
## this plan" with nothing drawn is the same as no plan.

signal planned(plan: Dictionary)
signal mock_requested(plan: Dictionary, side: String)

const FORMATIONS: Array[String] = ["loose", "line", "wedge", "column"]
const FORMATION_TEXT: Dictionary = {"loose": "Loose: archers behind, room to move.", "line": "Line: everybody abreast.", "wedge": "Wedge: the strongest at the tip.", "column": "Column: narrow, for gaps in walls."}
const AGGRO: Array[Array] = [["nearest", "Nearest"], ["ranged", "Archers"], ["weakest", "Weakest"], ["boss", "Boss"], ["guard", "Guard"]]
const AGGRO_TEXT: Dictionary = {"nearest": "go for whoever is closest", "ranged": "go for archers and shamans", "weakest": "finish the wounded first", "boss": "go for the boss", "guard": "stay by whoever is attacked"}

var floor_num: int
var squad: Array[String] = []
var leader: String = ""
var plan: Dictionary = {}
var map: TacticsMap
var _formation: String = "loose"
var _aggro: Dictionary = {}
var _side: VBoxContainer
var _chooser: Control
var mission: String = ""
var two_stairs: bool = false            # a second squad goes up the other stair, and both keep to the old ground


static func make(floor_number: int, people: Array[String], leader_id: String, start: Dictionary, what: String = "", with_others: bool = false) -> TacticsOverlay:
	var o: TacticsOverlay = TacticsOverlay.new()
	o.floor_num = floor_number
	o.mission = what
	o.two_stairs = with_others
	o.squad.assign(people)
	o.leader = leader_id
	o.plan = start.duplicate(true)
	return o


func _ready() -> void:
	setup("How should they fight?", 1.0, 1.0, false, "plan")
	title_row.custom_minimum_size.y = UiKit.TOUCH
	var s: GameSession = GameState.session
	map = TacticsMap.new()
	map.bp = s.floor_preview(floor_num, leader, mission, two_stairs)
	map.leader = leader
	title_row.add_child(UiKit.fit("%s, Floor %d" % [map.bp.floor_name, floor_num] if not SideDoors.is_door(floor_num) else map.bp.floor_name, 15, UiKit.FAINT))
	title_row.get_child(2).queue_free()          # the spacer; the fitted label takes its place
	title_row.add_child(UiKit.button("Start over", "", _reset, "again"))
	if mission == "" and not SideDoors.is_door(floor_num):                    # the table only knows the floor as it was
		title_row.add_child(UiKit.button("Mock battle", "", _choose_side, "duel"))
	title_row.add_child(UiKit.button("Use this plan", "main", func() -> void:
		planned.emit(current_plan())
		close(), "check"))
	_formation = str(plan.get("formation", "loose"))
	_aggro = (plan.get("aggro", {}) as Dictionary).duplicate()
	for id: String in squad:
		map.names[id] = s.hero(id).given_name()
	_seat()
	map.load_groups(plan.get("groups", []))
	map.changed.connect(_refresh)
	_side = UiKit.col([], 5)
	var scroll: ScrollContainer = UiKit.scroll(_side)
	scroll.size_flags_horizontal = Control.SIZE_FILL
	scroll.custom_minimum_size.x = 218
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cols: HBoxContainer = UiKit.row([map, scroll], 10)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	_refresh()


## Where they will really stand: asks the simulator itself, so the table never lies about it.
func _seat() -> void:
	var s: GameSession = GameState.session
	var people: Array[HeroData] = []
	for id: String in squad:
		people.append(s.hero(id))
	var probe: CombatSimulator = CombatSimulator.new()
	probe.setup(map.bp, people, leader, s.bonds, s.difficulty, DeterministicStream.derive(0, "MOCK", 0), 1.0, {"formation": _formation, "groups": [], "aggro": {}})
	for u: CombatUnit in probe.units:
		if u.hero != null:
			map.seats[u.hero.hero_id] = u.pos


func current_plan() -> Dictionary:
	var groups: Array[Dictionary] = map.plan_groups()
	if groups.is_empty() and _aggro.is_empty() and _formation == "loose":
		return {}
	return {"formation": _formation, "groups": groups, "aggro": _aggro.duplicate()}


## One line for the expedition screen.
static func summary(p: Dictionary) -> String:
	if p.is_empty():
		return ""
	var bits: Array[String] = [str(p["formation"]).capitalize()]
	var n: int = (p["groups"] as Array).size()
	if n > 0:
		bits.append("%d %s" % [n, "path" if n == 1 else "paths"])
	var waits: int = (p["groups"] as Array).filter(func(g: Dictionary) -> bool: return g["ambush"]).size()
	if waits > 0:
		bits.append("%d in ambush" % waits)
	if not (p["aggro"] as Dictionary).is_empty():
		bits.append("%d with orders" % (p["aggro"] as Dictionary).size())
	return ", ".join(bits)


## Drops whoever is no longer going, so a plan survives a change of squad.
static func fit(p: Dictionary, people: Array[String]) -> Dictionary:
	if p.is_empty():
		return {}
	var out: Dictionary = {"formation": p["formation"], "groups": [] as Array[Dictionary], "aggro": {}}
	for g: Dictionary in p["groups"]:
		var h: Dictionary = g.duplicate(true)
		(h["heroes"] as Array).assign((g["heroes"] as Array).filter(func(id: String) -> bool: return people.has(id)))
		if not (h["heroes"] as Array).is_empty():
			(out["groups"] as Array).append(h)
	for id: String in p["aggro"]:
		if people.has(id):
			out["aggro"][id] = p["aggro"][id]
	if (out["groups"] as Array).is_empty() and (out["aggro"] as Dictionary).is_empty() and out["formation"] == "loose":
		return {}
	return out


func _reset() -> void:
	_formation = "loose"
	_aggro.clear()
	map.note = ""
	_seat()
	map.set_squad(squad)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_side)
	var shapes: HBoxContainer = UiKit.row([], 5)
	for f: String in FORMATIONS:
		var b: FormationButton = FormationButton.make(f, f == _formation, func() -> void:
			_formation = f
			map.note = FORMATION_TEXT[f]
			_seat()
			_refresh())
		shapes.add_child(UiKit.grow(b))
	_side.add_child(UiKit.section("Formation", _formation))
	_side.add_child(shapes)
	var g: Dictionary = map.groups[map.picked]
	var c: Color = TacticsMap.COLORS[map.picked % TacticsMap.COLORS.size()]
	var who: Array = (g["heroes"] as Array).map(func(id: String) -> String: return map.names[id])
	_side.add_child(UiKit.fit("Everyone" if who.size() == squad.size() else ", ".join(who), 17, c, "title"))
	var no_path: bool = (g["path"] as Array).is_empty()
	var wait: Button = UiKit.button("Walk on" if g["ambush"] else "Ambush", "on" if g["ambush"] else "", func() -> void: map.toggle_ambush(), "eye")
	var wipe: Button = UiKit.button("Erase", "", map.erase_path, "close")
	wait.disabled = no_path
	wipe.disabled = no_path
	_side.add_child(UiKit.row([UiKit.grow(wait), UiKit.grow(wipe)], 5))
	var now: String = _shared_aggro(g["heroes"])
	_side.add_child(UiKit.fit("They %s" % AGGRO_TEXT[now] if now != "" else "They choose their own targets", 15, UiKit.SOFT))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	for row: Array in AGGRO:
		var b: Button = UiKit.button(row[1], "on" if now == row[0] else "", func() -> void:
			for id: String in g["heroes"]:
				if now == row[0]:
					_aggro.erase(id)
				else:
					_aggro[id] = row[0]
			_refresh())
		b.disabled = row[0] == "boss" and map.bp.mission_mode != "Boss"
		grid.add_child(UiKit.grow(b))
	_side.add_child(grid)


func _shared_aggro(ids: Array) -> String:
	var first: String = str(_aggro.get(ids[0], ""))
	for id: String in ids:
		if str(_aggro.get(id, "")) != first:
			return ""
	return first


func _choose_side() -> void:
	if _chooser != null:
		return
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var note: Label = UiKit.para("The same people against the same floor, on the table. Nobody is hurt and nothing is won, but a careful leader likes to be asked. It takes an hour.", 15)
	note.custom_minimum_size.x = 400
	var card: PanelContainer = UiKit.card(UiKit.col([UiKit.label("Mock battle", 24, UiKit.TEXT, "title"), note,
		UiKit.row([UiKit.grow(UiKit.button("Lead your people", "main", _go_mock.bind("heroes"), "person")), UiKit.grow(UiKit.button("Lead the monsters", "danger", _go_mock.bind("monsters"), "skull"))], 8),
		UiKit.button("Back to the plan", "", func() -> void:
			_chooser.queue_free()
			_chooser = null)], 10), UiKit.CARD, UiKit.LINE, 14.0)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	dim.add_child(card)
	_chooser = dim
	add_child(dim)


func _go_mock(side: String) -> void:
	mock_requested.emit(current_plan(), side)
