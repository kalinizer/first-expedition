class_name ExpeditionOverlay extends Sheet
## Floor, five people, one leader. Anyone who will not go says so here, before the doors.

signal departed

var _floor: int = 1
var _squad: Array[String] = []
var _leader: String = ""
var _cols: HBoxContainer


func _ready() -> void:
	setup("Tower Expedition")
	var s: GameSession = GameState.session
	_floor = s.highest_open_floor()
	_cols = UiKit.row([], 12)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_suggest()
	_refresh()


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
	var pick: HBoxContainer = UiKit.row([], 6)
	for f: int in range(1, TowerGenerator.top_floor() + 1):
		var b: Button = UiKit.button("Floor %d" % f, "gold" if f == _floor else "", func() -> void:
			_floor = f
			_refresh())
		b.disabled = f > s.highest_open_floor()
		pick.add_child(UiKit.grow(b))
	left.add_child(pick)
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
	left.add_child(go)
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


func _depart() -> void:
	var r: Dictionary = GameState.start_expedition(_floor, _squad, _leader)
	if r["ok"]:
		departed.emit()
		queue_free()
	else:
		EventBus.lobby_note.emit(r["reason"], "bad")
