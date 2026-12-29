class_name ExpeditionOverlay extends Sheet
## Floor, five people, one leader. Anyone who will not go says so here, before the doors.

signal departed

var _floor: int = 1
var _squad: Array[String] = []
var _leader: String = ""
var _cols: HBoxContainer
var _tabs: Control
var _cots_button: Button
var _plan: Dictionary = {}
## Kept while the client runs, so a second look at the same floor starts where the last one ended.
static var _last: Dictionary = {}     # {root, floor, squad, leader, plan}


func _ready() -> void:
	setup("Tower Expedition", 1.0, 1.0, true, "tower")
	var s: GameSession = GameState.session
	_floor = s.highest_open_floor()
	_cols = UiKit.row([], 16)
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
	if _tabs != null:
		_tabs.queue_free()
	_tabs = _floor_picker()
	var hurt: int = InfirmaryOverlay.hurt().size()
	if _cots_button != null:
		_cots_button.queue_free()
		_cots_button = null
	if hurt > 0:
		var cots: Button = UiKit.button("%d hurt" % hurt, "", func() -> void:
			var room: InfirmaryOverlay = InfirmaryOverlay.new()
			add_child(room)
			room.closed.connect(_refresh), "cross")
		cots.add_theme_color_override("icon_normal_color", UiKit.RED)
		_cots_button = cots
		head(cots, true)
	head(_tabs)
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	_plan = TacticsOverlay.fit(_plan, _squad)
	var objections: Dictionary = s.squad_objections(_squad, _leader)
	_cols.add_child(UiKit.grow(_about_floor(s), 0.52))
	_cols.add_child(UiKit.hairline(true))
	_cols.add_child(UiKit.grow(_people(s, objections), 1.6))


## Left: what is behind the door, and what it pays.
func _about_floor(s: GameSession) -> Control:
	var bp: FloorBlueprint = TowerGenerator.blueprint(s.root, _floor, s.difficulty)
	var c: VBoxContainer = UiKit.col([], 8)
	var name_of: Label = UiKit.para(bp.floor_name, 28, UiKit.TEXT)
	name_of.add_theme_font_override("font", UiKit.font("title"))
	name_of.add_theme_constant_override("line_spacing", -6)
	c.add_child(UiKit.col([UiKit.fit(bp.biome_type, 15, UiKit.CYAN, "strong"), name_of,
		UiKit.fit("%s, %d minutes" % ["Boss" if bp.mission_mode == "Boss" else bp.mission_mode, int(bp.time_limit_sec / 60.0)], 15, UiKit.SOFT)], -1))
	c.add_child(UiKit.para(bp.intro, 15))
	if bp.mission_mode == "Boss":
		var lead: HeroData = _h(_leader)
		var affix: String = ", %s" % str(bp.boss_affix["name"]).to_lower() if not bp.boss_affix.is_empty() else ""
		c.add_child(_note("crown", "%s%s. %s" % [bp.boss_title, affix, "Your leader sees %s: use a %s." % [Tables.table("floors_1_20")["boss_weak_points"][bp.boss_weak_point], bp.boss_weak_point]
			if lead != null and (lead.is_anomaly or int(lead.artisan_aptitudes["tactics"]) >= 45) else "A leader with an eye for tactics might spot a weakness."], UiKit.GOLD))
	elif _h(_leader) != null and _h(_leader).is_anomaly:
		for w: Dictionary in bp.enemy_squad_definitions:
			if w["ambush"]:
				c.add_child(_note("eye", "%s has seen this one. They come from behind once you pass the gap." % _h(_leader).given_name(), UiKit.VIOLET))
	var cleared: bool = _floor <= s.floors_cleared
	var share: Dictionary = Tables.table("floors_1_20")["patrol"]
	var pays: HFlowContainer = HFlowContainer.new()
	pays.add_theme_constant_override("h_separation", 14)
	pays.add_child(UiKit.cost("gold", UiKit.commas(roundi(float(bp.reward["gold"]) * (float(share["gold"]) if cleared else 1.0)))))
	pays.add_child(UiKit.cost("scrap", str(roundi(float(bp.reward["scrap"]) * (float(share["scrap"]) if cleared else 1.0)))))
	if int(bp.reward["gems"]) > 0 and not cleared:
		pays.add_child(UiKit.cost("gem", str(int(bp.reward["gems"]))))
	if int(bp.reward["stones"]) > 0:
		pays.add_child(UiKit.cost("stone", str(int(bp.reward["stones"])) if not cleared else "maybe"))
	return UiKit.col([UiKit.scroll(c), UiKit.section("Patrol pays" if cleared else "First clear pays"), pays], 8)


static func _note(sign: String, text: String, color: Color) -> Control:
	var g: TextureRect = UiKit.glyph(sign, 18, color)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return UiKit.row([g, UiKit.para(text, 14, color)], 8)


## Right: five places, everybody else below them, and the door.
func _people(s: GameSession, objections: Dictionary) -> Control:
	var places: HBoxContainer = UiKit.row([], 6)
	places.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i: int in 5:
		places.add_child(UiKit.grow(_place(_h(_squad[i]), objections) if i < _squad.size() else _empty_place()))
	var bench: GridContainer = GridContainer.new()
	bench.columns = 4 if size.x > 860.0 else 3
	for gap: String in ["h_separation", "v_separation"]:
		bench.add_theme_constant_override(gap, 6)
	for h: HeroData in s.heroes:
		if not _squad.has(h.hero_id):
			bench.add_child(UiKit.grow(_waiting(h)))
	var strip: ScrollContainer = UiKit.scroll(bench)
	strip.size_flags_vertical = Control.SIZE_FILL
	strip.custom_minimum_size.y = 54.0 if bench.get_child_count() <= bench.columns else 72.0      # the next row peeks out
	strip.visible = bench.get_child_count() > 0
	var act: HBoxContainer = UiKit.row([], 8)
	var words: String = ""
	var tone: Color = UiKit.FAINT
	for id: String in objections:
		words = "%s will not go. %s" % [_h(id).given_name(), objections[id]]
		tone = UiKit.RED
	var hurt: Array[HeroData] = _hurt_going()
	if words == "" and not hurt.is_empty():
		words = "%s hurt. Going up can tear it open." % ("%s is" % hurt[0].given_name() if hurt.size() == 1 else "%d of them are" % hurt.size())
		tone = UiKit.RED
	if words == "" and s.heroes.is_empty():
		words = "There is nobody to send. Summon someone first."
	elif words == "" and not _plan.is_empty():
		words = "Plan: %s" % TacticsOverlay.summary(_plan).to_lower()
		tone = UiKit.CYAN
	elif words == "":
		words = "The crown leads. Tap a face to leave them at home."
	var said: Label = UiKit.para(words, 14, tone)
	said.max_lines_visible = 2
	said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	act.add_child(said)
	var go: Button = UiKit.button("Open the door", "main", _depart if hurt.is_empty() else _ask_first, "door")
	go.custom_minimum_size = Vector2(186, 58)
	go.add_theme_font_size_override("font_size", 20)
	go.disabled = _squad.is_empty() or not objections.is_empty()
	if s.citadel.built("tactics"):
		var table: Button = UiKit.button("Tactics", "on" if not _plan.is_empty() else "", _open_tactics, "plan")
		table.disabled = go.disabled
		table.custom_minimum_size = Vector2(104, 58)
		act.add_child(table)
	act.add_child(go)
	return UiKit.col([places, strip, act], 8)


func _hurt_going() -> Array[HeroData]:
	var out: Array[HeroData] = []
	for id: String in _squad:
		if not _h(id).persistent_injuries.is_empty():
			out.append(_h(id))
	return out


## Says exactly what it means to send someone who is hurt, before the door opens.
func _ask_first() -> void:
	var s: GameSession = GameState.session
	var ask: Sheet = Sheet.new()
	add_child(ask)
	var hurt: Array[HeroData] = _hurt_going()
	ask.setup("Send %s up hurt?" % ("them" if hurt.size() > 1 else hurt[0].given_name()), 0.66, 0.78 if hurt.size() > 1 else 0.66, false, "cross")
	var list: VBoxContainer = UiKit.col([], 9)
	for h: HeroData in hurt:
		var w: Dictionary = s.wounds_of(h)[0]
		var all: Array[String] = []
		for each: Dictionary in s.wounds_of(h):
			all.append(each["effect"])
		var cost: String = ", ".join(PackedStringArray(all))
		var risk: String = "%d in 100 that it tears open%s" % [roundi(WoundRules.risk(h) * 100.0), " and never heals straight" if int(w["grade"]) == WoundRules.GRAVE else ""]
		var face: HeroPlate = HeroPlate.face(h, Vector2(78, 82))
		list.add_child(UiKit.row([face, UiKit.grow(UiKit.col([
			UiKit.row([UiKit.label(h.given_name(), 20, UiKit.TEXT, "title"), UiKit.fit("%s %s" % [w["severity"], str(w["name"]).to_lower()], 16, InfirmaryOverlay.tint(int(w["grade"])), "strong")], 9),
			UiKit.fit(cost.left(1).to_upper() + cost.substr(1), 15, UiKit.TEXT),
			UiKit.fit(risk, 15, UiKit.RED),
			UiKit.fit("%s if they stay" % s.recovery_line(h), 15, UiKit.SOFT)], -1))], 12))
	ask.body.add_child(UiKit.scroll(list))
	var stay: Button = UiKit.button("Leave them home" if hurt.size() > 1 else "Leave %s home" % hurt[0].given_name(), "main", func() -> void:
		for h: HeroData in hurt:
			_squad.erase(h.hero_id)
		_pick_leader()
		ask.close()
		_refresh(), "bed")
	var send: Button = UiKit.button("Send them anyway", "danger", func() -> void:
		ask.close()
		_depart(), "door")
	ask.body.add_child(UiKit.row([UiKit.grow(stay), UiKit.grow(send)], 8))


func _warning(h: HeroData) -> String:
	if not h.persistent_injuries.is_empty():
		var w: Dictionary = GameState.session.wounds_of(h)[0]
		return "%s wound, %s" % [w["severity"], GameState.session.recovery_text(h)]
	if h.equipped_weapon_durability < 25.0:
		return "Weapon nearly broken"
	return Psyche.mood(h) if h.stress > 65.0 else ""


## Somebody who is going: a tall picture to press, and the crown under it.
func _place(h: HeroData, objections: Dictionary) -> Control:
	var leads: bool = _leader == h.hero_id
	var trouble: String = "Will not go" if objections.has(h.hero_id) else _warning(h)
	var words: VBoxContainer = UiKit.col([UiKit.stars(h.star_rank, 13), UiKit.fit(h.given_name(), 19, UiKit.TEXT, "title"),
		UiKit.fit(trouble if trouble != "" else "Lv %d, %s" % [h.level, SkillFusionGraph.skill_name(h.main_skill()).trim_prefix("Basic ")], 13, UiKit.RED if trouble != "" else UiKit.SOFT)], -4)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(70, 110), words)
	if trouble != "":
		var mark: TextureRect = UiKit.glyph("alert", 20, UiKit.RED)
		mark.position = Vector2(6, 8)
		plate.add_child(mark)
	var b: Button = HeroPlate.pressable(plate, false, func() -> void:
		_squad.erase(h.hero_id)
		_pick_leader()
		_refresh())
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var crown: Button = UiKit.sign_button("crown", "Leader" if leads else "Lead", func() -> void:
		_leader = h.hero_id
		_refresh(), 26.0)
	(crown.get_child(0) as Control).self_modulate = UiKit.GOLD if leads else Color("4a5668")
	if leads:
		var under: StyleBoxFlat = UiKit.box(Color(UiKit.GOLD, 0.10), UiKit.GOLD, 0, 0.0, 0)
		under.border_width_bottom = 2
		crown.add_theme_stylebox_override("normal", under)
		crown.add_theme_stylebox_override("hover", under)
	return UiKit.col([b, crown], 2)


static func _empty_place() -> Control:
	var p: Control = Control.new()
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.draw.connect(func() -> void:
		var r: Rect2 = Rect2(Vector2.ONE, p.size - Vector2.ONE * 2.0)
		for side: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
			p.draw_dashed_line(side[0], side[1], UiKit.LINE, 1.0, 5.0)
		p.draw_texture_rect(UiKit.glyph_texture("person"), Rect2(p.size / 2.0 - Vector2(14, 14), Vector2(28, 28)), false, UiKit.LINE))
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return p


## Somebody who is staying, as a chip in the row below.
func _waiting(h: HeroData) -> Control:
	var enemy: HeroData = _enemy_in_squad(h)
	var state: String = "Will not stand beside %s" % enemy.given_name() if enemy != null else _warning(h)
	var words: VBoxContainer = UiKit.col([UiKit.row([UiKit.fit(h.given_name(), 16, UiKit.TEXT, "strong"), UiKit.stars(h.star_rank, 11)], 5),
		UiKit.fit(state if state != "" else "Lv %d, %s" % [h.level, Psyche.mood(h).to_lower()], 13, UiKit.RED if state != "" else UiKit.FAINT)], -3)
	var line: HBoxContainer = PersonRow.line(h, words)
	var b: Button = UiKit.button("", "", func() -> void:
		if _squad.size() < 5:
			_squad.append(h.hero_id)
			_pick_leader()
			_refresh())
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 3
	line.offset_right = -8
	line.offset_bottom = -1
	b.add_child(line)
	b.custom_minimum_size = Vector2(110, 54)
	b.disabled = _squad.size() >= 5
	line.modulate.a = 1.0 if _squad.size() < 5 else 0.55
	if enemy == null:
		return b
	return UiKit.row([UiKit.grow(b), UiKit.sign_button("duel", "Duel", func() -> void:
		if GameState.duel(h.hero_id, enemy.hero_id)["ok"]:
			_squad.clear()
			_suggest()
		_refresh())], 0)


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
	var pick: HBoxContainer = UiKit.row([], 0)
	var top: int = TowerGenerator.top_floor()
	if top <= 4:
		for f: int in range(1, top + 1):
			var b: Button = UiKit.tab("Floor %d" % f, f == _floor, _choose_floor.bind(f))
			b.disabled = f > s.highest_open_floor()
			pick.add_child(b)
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
