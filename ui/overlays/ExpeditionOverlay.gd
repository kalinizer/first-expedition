class_name ExpeditionOverlay extends Sheet
## Floor, five people, one leader. Anyone who will not go says so here, before the doors.

signal departed

var _floor: int = 1
var _squad: Array[String] = []
var _leader: String = ""
var _cols: HBoxContainer
var _plan: Dictionary = {}
## Kept while the client runs, so a second look at the same floor starts where the last one ended.
static var _last: Dictionary = {}     # {root, floor, squad, leader, plan}


func _ready() -> void:
	setup("Tower Expedition")
	var s: GameSession = GameState.session
	_floor = s.highest_open_floor()
	_cols = UiKit.row([], 12)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	if not _recall():
		_suggest()
	_refresh()


## The squad, leader and plan of the last visit, if everybody in it is still here and fit.
func _recall() -> bool:
	var s: GameSession = GameState.session
	if _last.get("root", null) != s.root:
		return false
	var who: Array[String] = []
	who.assign(_last["squad"])
	if who.is_empty() or who.any(func(id: String) -> bool: return s.hero(id) == null or not s.hero(id).persistent_injuries.is_empty()) or not s.squad_objections(who, _last["leader"]).is_empty():
		return false
	if who.size() < 5 and s.heroes.size() > who.size():
		return false                     # there may be somebody better now
	_squad = who
	_leader = _last["leader"]
	if int(_last["floor"]) == _floor:
		_plan = (_last["plan"] as Dictionary).duplicate(true)
	return true


func _remember() -> void:
	_last = {"root": GameState.session.root, "floor": _floor, "squad": _squad.duplicate(), "leader": _leader, "plan": _plan.duplicate(true)}


## Starts with the five healthiest who are willing to stand next to each other.
func _suggest() -> void:
	var s: GameSession = GameState.session
	var people: Array[HeroData] = s.heroes.duplicate()
	people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return _fitness(a) > _fitness(b))
	for h: HeroData in people:
		if _squad.size() < 5 and h.persistent_injuries.is_empty():
			var trial: Array[String] = _squad.duplicate()
			trial.append(h.hero_id)
			if s.squad_objections(trial, "").is_empty():
				_squad = trial
	_pick_leader()


static func _fitness(h: HeroData) -> float:
	return h.level * 3.0 + h.star_rank * 12.0 + h.skill_level(h.main_skill()) * 3.0 - h.stress * 0.3 - h.persistent_injuries.size() * 20.0


func _pick_leader() -> void:
	if _squad.has(_leader):
		return
	_leader = ""
	for id: String in _squad:
		if _leader == "" or int(_h(id).artisan_aptitudes["tactics"]) > int(_h(_leader).artisan_aptitudes["tactics"]):
			_leader = id


func _h(id: String) -> HeroData:
	return GameState.session.hero(id)


func _refresh() -> void:
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	var bp: FloorBlueprint = TowerGenerator.blueprint(s.root, _floor, s.difficulty)
	var left: VBoxContainer = UiKit.col([], 7)
	_plan = TacticsOverlay.fit(_plan, _squad)
	left.add_child(_floor_picker())
	left.add_child(UiKit.label(bp.floor_name, 22, UiKit.TEXT, "title"))
	left.add_child(UiKit.label("%s. %s, %d minutes" % [bp.biome_type, "Boss" if bp.mission_mode == "Boss" else bp.mission_mode, int(bp.time_limit_sec / 60.0)], 14, UiKit.CYAN))
	left.add_child(UiKit.para(bp.intro, 15))
	if bp.mission_mode == "Boss":
		var lead: HeroData = _h(_leader)
		var affix: String = ", %s" % str(bp.boss_affix["name"]).to_lower() if not bp.boss_affix.is_empty() else ""
		left.add_child(UiKit.para("%s%s. %s" % [bp.boss_title, affix, "Your leader sees %s: use a %s." % [Tables.table("floors_1_20")["boss_weak_points"][bp.boss_weak_point], bp.boss_weak_point]
			if lead != null and (lead.is_anomaly or int(lead.artisan_aptitudes["tactics"]) >= 45) else "A leader with an eye for tactics might spot a weakness."], 14, UiKit.GOLD))
	elif _h(_leader) != null and _h(_leader).is_anomaly:
		for w: Dictionary in bp.enemy_squad_definitions:
			if w["ambush"]:
				left.add_child(UiKit.para("%s has seen this one. They come from behind once you pass the gap." % _h(_leader).given_name(), 14, UiKit.VIOLET))
	var cleared: bool = _floor <= s.floors_cleared
	var share: Dictionary = Tables.table("floors_1_20")["patrol"]
	left.add_child(UiKit.row([UiKit.label("Patrol" if cleared else "First clear", 14, UiKit.FAINT), UiKit.cost("gold", UiKit.commas(roundi(float(bp.reward["gold"]) * (float(share["gold"]) if cleared else 1.0)))),
		UiKit.cost("scrap", str(roundi(float(bp.reward["scrap"]) * (float(share["scrap"]) if cleared else 1.0)))),
		UiKit.cost("gem", str(int(bp.reward["gems"]))) if int(bp.reward["gems"]) > 0 and not cleared else Control.new(),
		UiKit.cost("stone", str(int(bp.reward["stones"])) if not cleared else "maybe") if int(bp.reward["stones"]) > 0 else Control.new()], 12))
	var push: Control = Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(push)
	var objections: Dictionary = s.squad_objections(_squad, _leader)
	for id: String in objections:
		left.add_child(UiKit.para("%s will not go. %s" % [_h(id).given_name(), objections[id]], 14, UiKit.RED))
	var go: Button = UiKit.button("Open the door (%d of 5)" % _squad.size(), "main", _depart)
	go.disabled = _squad.is_empty() or not objections.is_empty()
	var line: HBoxContainer = UiKit.row([UiKit.grow(go, 2.2)], 6)
	if s.citadel.built("tactics"):
		if not _plan.is_empty():
			left.add_child(UiKit.fit("Plan: %s" % TacticsOverlay.summary(_plan).to_lower(), 14, UiKit.CYAN))
		var table: Button = UiKit.button("Tactics", "gold" if not _plan.is_empty() else "", _open_tactics)
		table.disabled = go.disabled
		line.add_child(UiKit.grow(table))
		line.move_child(line.get_child(1), 0)
	left.add_child(line)
	var list: VBoxContainer = UiKit.col([], 5)
	for h: HeroData in s.heroes:
		list.add_child(_person(h, objections))
	if s.heroes.is_empty():
		list.add_child(UiKit.para("There is nobody to send. Summon someone first.", 15, UiKit.FAINT))
	_cols.add_child(UiKit.grow(UiKit.scroll(left)))
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(UiKit.grow(UiKit.scroll(list), 1.35))


func _person(h: HeroData, objections: Dictionary) -> Control:
	var going: bool = _squad.has(h.hero_id)
	var b: Button = UiKit.button("", "gold" if going else "", func() -> void:
		if going:
			_squad.erase(h.hero_id)
		elif _squad.size() < 5:
			_squad.append(h.hero_id)
		_pick_leader()
		_refresh())
	b.custom_minimum_size.y = 56
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var state: String = "%s, %s %d" % [Psyche.mood(h), SkillFusionGraph.skill_name(h.main_skill()), h.skill_level(h.main_skill())]
	if not h.persistent_injuries.is_empty():
		state = "%s, %s" % [str(Tables.table("injuries")[h.persistent_injuries[0]]["name"]), Psyche.mood(h).to_lower()]
	if h.equipped_weapon_durability < 25.0:
		state = "Weapon nearly broken. " + state
	var enemy: HeroData = _enemy_in_squad(h) if not going else null
	if enemy != null:
		state = "Will not stand beside %s" % enemy.given_name()
	UiKit.face_line(b, Portrait.of(h, 2, true), UiKit.col([
		UiKit.row([UiKit.label(h.given_name(), 17, UiKit.TEXT, "strong"), UiKit.stars(h.star_rank, 10), UiKit.label("Lv %d %s" % [h.level, h.hero_class], 14, UiKit.SOFT)], 7),
		UiKit.fit(state, 14, UiKit.RED if objections.has(h.hero_id) or enemy != null or not h.persistent_injuries.is_empty() or h.stress > 65.0 else UiKit.FAINT)], 0))
	if enemy != null:
		var fight: Button = UiKit.button("Duel", "danger", func() -> void:
			if GameState.duel(h.hero_id, enemy.hero_id)["ok"]:
				_squad.clear()
				_suggest()
			_refresh())
		fight.custom_minimum_size = Vector2(70, 56)
		return UiKit.row([b, fight], 5)
	if not going:
		return b
	var lead: Button = UiKit.button("Leader" if _leader == h.hero_id else "Lead", "gold" if _leader == h.hero_id else "", func() -> void:
		_leader = h.hero_id
		_refresh())
	lead.custom_minimum_size = Vector2(70, 56)
	return UiKit.row([b, lead], 5)


## Somebody already chosen whom this person refuses to fight beside. A duel in the yard settles it.
func _enemy_in_squad(h: HeroData) -> HeroData:
	var leader: HeroData = _h(_leader)
	if leader != null and leader.loyalty >= 75.0:
		return null
	for id: String in GameState.session.bonds.feuds_of(h.hero_id):
		if _squad.has(id):
			return _h(id)
	return null


func _choose_floor(f: int) -> void:
	if f != _floor:
		_plan = {}                       # a path through one floor means nothing on another
	_floor = f
	_refresh()


## A few floors get a button each. A tall Tower gets a stepper.
func _floor_picker() -> Control:
	var s: GameSession = GameState.session
	var pick: HBoxContainer = UiKit.row([], 6)
	var top: int = TowerGenerator.top_floor()
	if top <= 4:
		for f: int in range(1, top + 1):
			var b: Button = UiKit.button("Floor %d" % f, "gold" if f == _floor else "", _choose_floor.bind(f))
			b.disabled = f > s.highest_open_floor()
			pick.add_child(UiKit.grow(b))
		return pick
	for step: Array in [["1", 1 - _floor], ["Down", -1], ["", 0], ["Up", 1], [str(s.highest_open_floor()), s.highest_open_floor() - _floor]]:
		if step[1] == 0 and step[0] == "":
			var l: Label = UiKit.label("Floor %d" % _floor, 18, UiKit.GOLD, "title")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pick.add_child(UiKit.grow(l, 1.4))
			continue
		var goal: int = _floor + int(step[1])
		var b: Button = UiKit.button(step[0], "", _choose_floor.bind(goal))
		b.disabled = goal < 1 or goal > s.highest_open_floor() or goal == _floor
		pick.add_child(UiKit.grow(b))
	return pick


func _open_tactics() -> void:
	var t: TacticsOverlay = TacticsOverlay.make(_floor, _squad, _leader, _plan)
	add_child(t)
	t.planned.connect(func(p: Dictionary) -> void:
		_plan = p
		_refresh())
	t.mock_requested.connect(func(p: Dictionary, side: String) -> void:
		_plan = p
		_remember()
		var r: Dictionary = GameState.start_mock(_floor, _squad, _leader, _plan, side)
		if r["ok"]:
			departed.emit()
			queue_free()
		else:
			t.map.note = r["reason"] + ".")


func _depart() -> void:
	_remember()
	var r: Dictionary = GameState.start_expedition(_floor, _squad, _leader, _plan)
	if r["ok"]:
		departed.emit()
		queue_free()
	else:
		EventBus.lobby_note.emit(r["reason"], "bad")
