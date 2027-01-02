class_name ExpeditionOverlay extends Sheet
## Floor, five people, one leader. Anyone who will not go says so here, before the doors.

signal departed

const NOTES: int = 3                 # said about a floor before "more" is pressed

var _floor: int = 1
var _mission: String = ""            # what they go back for, "" for a plain patrol
var _squad: Array[String] = []
var _leader: String = ""
var _support: Array[String] = []     # Party 2, who hold the portal
var _hard: bool = false               # the same floor, and everybody on it stronger, see StarRoad
var _stair: bool = false              # or go up the other stair and fight
var _cols: HBoxContainer
var _tabs: Control
var _plan: Dictionary = {}
var _all_notes: bool = false         # everything there is to say about the floor, or the weightiest of it
## Kept while the client runs, so a second look at the same floor starts where the last one ended.
static var _last: Dictionary = {}     # {root, floor, squad, leader, plan}


func _ready() -> void:
	setup("Who goes up?", 1.0, 1.0, true, "tower")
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
	if _last.get("root", null) != s.root:        # opened for the first time since the game was started: whoever went up last
		var went: Array = Deeds.all(s).filter(func(d: Dictionary) -> bool: return d["kind"] in ["won", "lost"])
		if went.is_empty():
			return false
		_last = {"root": s.root, "floor": 0, "squad": went[-1]["who"], "leader": "", "plan": {}}
	var who: Array[String] = []
	who.assign(_last["squad"])
	if who.is_empty() or who.any(func(id: String) -> bool: return s.hero(id) == null or not s.hero(id).persistent_injuries.is_empty()) or not s.squad_objections(who, _last["leader"]).is_empty():
		return false
	if who.size() < 5 and s.heroes.size() > who.size():
		return false                     # there may be somebody better now
	_squad = who
	_leader = _last["leader"]
	_pick_leader()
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
	if Salin.on(GameState.session, "word"):
		_tabs = UiKit.row([_tabs, UiKit.button("Words", "", func() -> void: add_child(CopiesPage.make(_squad)), "person")], 8)
	head(_tabs)
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	_plan = TacticsOverlay.fit(_plan, _squad)
	_support = _support.filter(func(id: String) -> bool: return not _squad.has(id) and s.support_objection(id) == "")
	var objections: Dictionary = s.squad_objections(_squad, _leader)
	_cols.add_child(UiKit.grow(ExpeditionPage.on(self).about(_about_floor(s), _floor), 0.9 if size.x > 850.0 else 0.78))
	_cols.add_child(UiKit.grow(ExpeditionPage.on(self).people(_people(s, objections)), 1.6))


## Left: what is behind the door, and what it pays.
func _about_floor(s: GameSession) -> Control:
	var bp: FloorBlueprint = TowerGenerator.blueprint(s.root, _floor, s.difficulty, false, _mission, s.tower_air, Lore.mood(s, _floor, _mission), s.maps and not _on_the_stair())
	var c: VBoxContainer = UiKit.col([], 8)
	var name_of: Label = UiKit.para(bp.floor_name, 30, UiKit.TEXT)
	name_of.add_theme_font_override("font", UiKit.font("title"))
	name_of.add_theme_constant_override("line_spacing", -6)
	if not s.crest.is_empty():
		c.add_child(CrestView.make(s.crest, 44.0))
		c.get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.add_child(UiKit.col([UiKit.fit(bp.biome_type if not SideDoors.is_door(_floor) else "Side door", 15, UiKit.MARK, "strong"), name_of,
		UiKit.fit("Level %d, open until dawn" % bp.level if SideDoors.is_door(_floor) else "%s, %s minutes%s" % [bp.mission_mode, str(snappedf(bp.time_limit_sec / 60.0, 0.5)).trim_suffix(".0"), ", level %d" % bp.level if _floor > 3 and _mission == "" else ""], 15, UiKit.SOFT)], -1))
	if Revolt.gave_word(s, "revolt_dead"):
		c.add_child(_note("person", Revolt.line(s), UiKit.RED))
	if FairyWish.gave_word(s, "door"):
		c.add_child(_note("person", FairyWish.line(s), UiKit.RED))
	if Seasons.squad_line(s, _floor, _squad) != "":
		c.add_child(_note(str(Seasons.row(Seasons.now(s)["id"])["sign"]), Seasons.squad_line(s, _floor, _squad), UiKit.GOLD))
	if _mission == "" and Theft.known(s, _floor) != "":
		c.add_child(_note("eye", Theft.known(s, _floor), UiKit.EMBER))
	for v: Dictionary in Vows.open(s):
		c.add_child(_sworn(s, v))
	if SideDoors.is_door(_floor):
		c.add_child(_note("eye", SideDoors.row(_floor)["rule"], UiKit.MARK))
	var asked: Dictionary = Errands.on(s, _floor) if s.lived else {}
	if not asked.is_empty() and str(asked["mission"]) == _mission:
		c.add_child(_note("hand", Errands.task(s, asked), UiKit.GOLD))
	var was: Array[String] = Lore.lines(s, _floor, _mission)
	if not was.is_empty():
		var mood: Dictionary = Lore.mood(s, _floor, _mission)
		c.add_child(_note("world", was[0], UiKit.PAPER))
		c.add_child(_note("skull" if mood["hostile"] or mood["known"] else "person", was[1], UiKit.RED if mood["hostile"] else UiKit.GREEN if mood["friendly"] else UiKit.SOFT))
	var thinks: Dictionary = Reading.at_the_door(s, _squad)
	if not thinks.is_empty():
		c.add_child(_note("person", thinks["text"], UiKit.EMBER if thinks["how"] == "bad" else UiKit.GREEN))
	if Moves.line(s, _floor, _mission) != "":
		c.add_child(_note("eye", Moves.line(s, _floor, _mission), UiKit.GOLD))
	if TestRooms.line(s, _floor) != "":
		c.add_child(_note("door", TestRooms.line(s, _floor), UiKit.VIOLET))
		c.add_child(UiKit.button("Look into the side room", "", _look_into_the_room, "eye"))
	for sign: Array in Echo.signs(s, _floor, _mission) + ToldBoss.signs(s, _floor, _squad, _mission):
		c.add_child(_note(sign[0], sign[1], UiKit.EMBER if sign[2] == "bad" else UiKit.GREEN if sign[2] == "good" else UiKit.VIOLET))
	if _mission == "":
		for word: String in LastWish.at_door(s, _floor):
			c.add_child(_note("person", word, UiKit.GOLD))
		if Taken.line(s, _floor) != "":
			c.add_child(_note("person", Taken.line(s, _floor), UiKit.RED))
		if Cache.line(s, _floor) != "":
			c.add_child(_note("drop", Cache.line(s, _floor), UiKit.PAPER))
		if str(Trodden.of(s, _floor).get("note", "")) != "":
			c.add_child(_note("person", "\"%s\"" % Trodden.of(s, _floor)["note"], UiKit.MARK))
		for line: Array in Trodden.lines(s, _floor):
			c.add_child(_note("eye", line[0], UiKit.EMBER if line[1] == "bad" else UiKit.GREEN if line[1] == "good" else UiKit.SOFT))
		if Trodden.takes_short(s, _floor):
			c.add_child(_note("door", "They take the short way down from Floor %d." % (_floor + 1), UiKit.GREEN))
		if LeftBehind.line(s, _floor) != "":
			c.add_child(_note("person", LeftBehind.line(s, _floor), UiKit.VIOLET))
		if Nemesis.line(s, _floor) != "":
			c.add_child(_note("skull", Nemesis.line(s, _floor), UiKit.RED))
		if Keepers.line(s, _floor, _mission) != "" and str(asked.get("goal", "")) not in ["kill", "spare"]:      # one of them at a time, see Errands.wait_for
			c.add_child(_note("skull", Keepers.line(s, _floor, _mission), UiKit.EMBER))
		if Grudge.line(s, _floor, _mission) != "":
			c.add_child(_note("skull", Grudge.line(s, _floor, _mission), UiKit.EMBER))
		if BossMemory.line(s, _floor, _mission) != "":
			c.add_child(_note("skull", BossMemory.line(s, _floor, _mission), UiKit.EMBER))
	var going: Array[HeroData] = []
	for id: String in _squad:
		going.append(_h(id))
	for line: Array in HighStars.lines(going, _leader):
		c.add_child(_note("star", line[0], UiKit.RED if line[1] else UiKit.GOLD))
	if SideDoors.is_door(_floor) or not SideDoors.open(s).is_empty():
		c.add_child(_beside_the_stairs(s))
	if not s.missions_open(_floor).is_empty():
		c.add_child(_errands(s.missions_open(_floor)))
	if StarRoad.hard_problem(s, _floor, _mission, _on_the_stair()) == "":
		_harder(s, c)
	if not bp.guards.is_empty():
		c.add_child(_light_feet())
	if _mission != "" and not bp.ward.is_empty():
		c.add_child(_who_mends())
	c.add_child(UiKit.para(bp.intro, 15))
	if not SideDoors.is_door(_floor) and Lands.of(_floor).has("note"):
		c.add_child(_note("eye", Lands.of(_floor)["note"], UiKit.SOFT))
	var food: Array = Winter.food_line(s, _floor, _squad.size())
	if not food.is_empty():
		c.add_child(_note("eye", food[0], UiKit.RED if food[1] else UiKit.GOLD))
	if not bp.place.is_empty():
		c.add_child(_note("plan", str(bp.place["text"]), UiKit.SOFT))
	if not bp.air.is_empty():
		c.add_child(_note("eye", "%s. %s" % [bp.air["name"], bp.air["text"]], UiKit.SOFT))
	for word: Array in Wild.lines(s, _floor, _mission):
		c.add_child(_note("eye", word[0], UiKit.EMBER if word[1] == "bad" else UiKit.GREEN if word[1] == "good" else UiKit.SOFT))
	if Stolen.word(s, _floor) != "":
		c.add_child(_note("star", Stolen.word(s, _floor) + ".", UiKit.EMBER))
	for known: Dictionary in Folk.words(s, _floor).slice(0, 2):          # what they have learned about you, and what can be done about it
		c.add_child(_note("eye", "%s. %s%s" % [known["text"], known["why"] + "." if known["why"] != "" else "", " " + known["answer"] + "." if known["answer"] != "" else ""], UiKit.EMBER if known["value"] > 0.0 else UiKit.GREEN))
	if SideDoors.is_door(_floor):
		_few_notes(c)
		return UiKit.col([UiKit.scroll(c), UiKit.section("This pays"), door_pays(_floor)], 8)
	if bp.mission_mode == "Boss" and Echo.at(s, _floor, _mission).is_empty():      # an echo has another gap, and says so itself
		var lead: HeroData = _h(_leader)
		var affix: String = ", %s" % str(bp.boss_affix["name"]).to_lower() if not bp.boss_affix.is_empty() else ""
		if BossWays.read(s, _floor) != "":
			c.add_child(_note("eye", BossWays.read(s, _floor) + ".", UiKit.GREEN))
		var talk: Array[Dictionary] = BossWays.said(s, _floor)
		for l: Dictionary in talk:
			c.add_child(_note("eye" if l["who"] == "" else "person", l["text"] if l["who"] == "" else "%s: \"%s\"" % [l["who"], l["text"]], UiKit.GREEN if l["who"] == "" else UiKit.SOFT))
		if talk.any(func(l: Dictionary) -> bool: return l["wrong"]):
			c.add_child(_note("alert", "One of them is wrong.", UiKit.EMBER))
		c.add_child(_note("crown", "%s%s. %s" % [bp.boss_title if BossWays.named(s, _floor) or talk.is_empty() else str(BossWays.table()["text"]["no_name"]).trim_suffix("."), affix, "Your leader sees %s: use a %s." % [bp.boss_weak_text, bp.boss_weak_point]
			if lead != null and (lead.is_anomaly or int(lead.artisan_aptitudes["tactics"]) >= 45) else "A leader with an eye for tactics might spot a weakness."], UiKit.GOLD))
	elif _h(_leader) != null and _h(_leader).is_anomaly:
		for w: Dictionary in bp.enemy_squad_definitions:
			if w["ambush"]:
				c.add_child(_note("eye", "%s has seen this one. %s" % [_h(_leader).given_name(), "They come from behind once you pass the gap." if bp.rooms.is_empty() else "They lie in hiding, and come when you are in the middle of it."], UiKit.VIOLET))
				break
	var cleared: bool = _floor <= s.floors_cleared
	var share: Dictionary = Tables.table("floors_1_20")["patrol"]
	var part: float = s.patrol_percent() / 100.0 * Seasons.pay(s, _floor, _squad) if cleared else 1.0
	var extra: float = float(TowerGenerator.mission_row(_mission).get("pay", 1.0))
	var rank: float = WorldRank.pay(s.difficulty) if not cleared else 1.0     # as _reward pays a first clear
	var hard: Dictionary = StarRoad.table()["hard"] if _climbs_hard(s) else {}
	var pays: HFlowContainer = HFlowContainer.new()
	pays.add_theme_constant_override("h_separation", 14)
	pays.add_child(UiKit.cost("gold", UiKit.commas(ceili(float(hard.get("gold", 1.0)) * float(bp.reward["gold"]) * (float(share["gold"]) if cleared else 1.0) * part * extra * rank))))
	pays.add_child(UiKit.cost("scrap", str(roundi(float(bp.reward["scrap"]) * (float(share["scrap"]) if cleared else 1.0)))))
	if int(bp.reward["gems"]) > 0 and not cleared:
		pays.add_child(UiKit.cost("gem", str(roundi(float(bp.reward["gems"]) * rank))))
	if int(bp.reward["stones"]) > 0:
		pays.add_child(UiKit.cost("stone", str(ceili(int(bp.reward["stones"]) * float(hard.get("stones", 1.0)))) if not cleared else "maybe"))
	_few_notes(c)
	return UiKit.col([UiKit.scroll(c), UiKit.section("This pays" if _mission != "" else "Patrol pays" if cleared else "First clear pays", "%d%% today" % roundi(part * 100.0) if roundi(part * 100.0) != 100 else ""), pays] + _only_once(s), 8)


## What else is behind a door nobody has been through, see Prize.
func _only_once(s: GameSession) -> Array:
	var more: Array[String] = Prize.once(s, _floor) if _mission == "" else [] as Array[String]
	return [] if more.is_empty() else [UiKit.para(" ".join(more), 13, UiKit.GOLD)]


## What somebody has sworn, and the one thing to be done about it. Whether it counts here stands beside it.
func _sworn(s: GameSession, v: Dictionary) -> Control:
	var out: VBoxContainer = UiKit.col([_note("star", "%s. %s" % [_h(v["who"]).given_name(), Vows.line(s, v["who"])], UiKit.GOLD)], 4)
	if _squad.has(v["who"]) and v["other"] != "" and not _squad.has(v["other"]):
		out.add_child(_note("eye", "It means nothing up there without %s." % v["other_name"], UiKit.SOFT))
	var why: String = Vows.problem(s, v["who"])
	if why != "":
		out.add_child(_note("person", why, UiKit.SOFT))
	else:
		out.add_child(UiKit.button("Ask them not to", "", func() -> void:
			var r: Dictionary = GameState.ask_not_to_swear(v["who"])
			if not r["ok"]:
				EventBus.lobby_note.emit(r["reason"], "bad")
			_refresh(), "person"))
	return out


## One button: to the side doors while one stands open, or from a side door back to the Tower.
func _beside_the_stairs(s: GameSession) -> Control:
	if SideDoors.is_door(_floor):
		return UiKit.button("Back to the Tower", "", _choose_floor.bind(s.highest_open_floor()), "tower")
	return UiKit.button("Side doors", "", func() -> void: _open_map(SideDoors.number(s, SideDoors.open(s)[0])), "door")


## What a side door gives, as pictures and numbers.
static func door_pays(floor_num: int) -> Control:
	var pays: HFlowContainer = HFlowContainer.new()
	pays.add_theme_constant_override("h_separation", 14)
	var r: Dictionary = SideDoors.reward(floor_num)
	var most: String = "to " if bool(SideDoors.row(floor_num).get("per_kill", false)) else ""
	for p: Array in [["gold", "gold"], ["stones", "stone"], ["scrap", "scrap"], ["rations", "ration"], ["fire", "fire"], ["water", "water"], ["wind", "wind"],
			["healing_potion", "potion_red"], ["calming_potion", "potion_blue"]]:
		if int(r.get(p[0], 0)) > 0:
			pays.add_child(UiKit.cost(p[1], (most if p[0] == "gold" else "") + UiKit.commas(int(r[p[0]]))))
	pays.add_child(UiKit.cost("book", "%s%s XP" % [most, UiKit.commas(int(r["xp"]))]))
	return pays


## A cleared floor can be walked again, or gone back to for a reason.
func _errands(offered: Array[String]) -> Control:
	var row: HBoxContainer = UiKit.row([], 6)
	for id: String in ([""] as Array[String]) + offered:
		row.add_child(UiKit.grow(UiKit.button("Patrol" if id == "" else str(TowerGenerator.mission_row(id)["mode"]), "on" if id == _mission else "", func() -> void:
			if id != _mission:
				_plan = {}               # the ground is not the same
			_mission = id
			_hard = false
			_refresh())))
	return row


func _climbs_hard(s: GameSession) -> bool:
	return _hard and StarRoad.hard_problem(s, _floor, _mission, _on_the_stair()) == ""


## The same floor the hard way: a button, and a line that says what it is worth.
func _harder(s: GameSession, c: Control) -> void:
	var t: Dictionary = StarRoad.table()["hard"]
	var first: Dictionary = StarRoad.first_hard(s, _floor)
	var more: Array[String] = ["more gold and stones"]
	if int(first.get("blank", 0)) > 0:
		more.append("an Unlit Star")
	if int(first.get("oil", 0)) > 0:
		more.append("lamp oil, the first time")
	c.add_child(UiKit.button("Hard climb, +%d%% XP" % roundi((float(t["xp"]) - 1.0) * 100.0), "on" if _hard else "", func() -> void:
		_hard = not _hard
		_refresh(), "skull"))
	c.add_child(_note("skull", "Hard climb: everybody up there is %d%% stronger. It also pays %s." % [roundi((float(t["might"]) - 1.0) * 100.0), ", ".join(more)], UiKit.EMBER if _hard else UiKit.GOLD if not first.is_empty() else UiKit.SOFT))


## Whom the guards will hear, and what an arrow means in the dark.
func _light_feet() -> Control:
	var loud: Array[String] = []
	for id: String in _squad:
		if NightWatch.armour_noise(_h(id)) > 1.2 or _h(id).has_trait("Reckless") and _h(id).trait_known:
			loud.append(_h(id).given_name())
	return UiKit.col([_note("alert", "Loud in the dark: %s." % ", ".join(loud), UiKit.RED) if not loud.is_empty() else _note("person", "Nobody going is loud.", UiKit.SOFT),
		_note("eye", "The light on the ground is what a guard sees. An arrow that ends at a guard means him, and one to the door sends somebody home.", UiKit.SOFT)], 4)


## Whether anybody going can mend what will be hit.
func _who_mends() -> Control:
	var best: HeroData = null
	for id: String in _squad:
		var skill: int = int(_h(id).artisan_aptitudes["carpentry"])
		if skill >= CombatSimulator.MEND_WOOD and (best == null or skill > int(best.artisan_aptitudes["carpentry"])):
			best = _h(id)
	var what: String = "barricades" if _mission == "siege" else "wagon"
	return _note("build", "%s can mend the %s." % [best.given_name(), what] if best != null else "Nobody going can mend the %s. It takes Carpentry %d." % [what, CombatSimulator.MEND_WOOD],
		UiKit.SOFT if best != null else UiKit.RED)


static func _note(sign: String, text: String, color: Color) -> Control:
	var g: TextureRect = UiKit.glyph(sign, 18, color)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var out: Control = UiKit.row([g, UiKit.para(text, 13, color)], 8)
	out.set_meta("note", 4 if color == UiKit.RED else 3 if color in [UiKit.EMBER, UiKit.VIOLET] else 2 if color == UiKit.GOLD else 1)
	return out


## A floor can have fifteen things said about it. The weightiest stand there, the rest behind one button. What can be pressed always stays.
func _few_notes(c: Control) -> void:
	var notes: Array = c.get_children().filter(func(n: Node) -> bool: return n.has_meta("note"))
	if notes.size() <= NOTES + 1:
		return
	var by_weight: Array = range(notes.size())
	by_weight.sort_custom(func(a: int, b: int) -> bool:
		var x: int = notes[a].get_meta("note")
		var y: int = notes[b].get_meta("note")
		return x > y if x != y else a < b)
	for i: int in by_weight.slice(NOTES):
		(notes[i] as Control).visible = _all_notes
	var folds: Button = UiKit.button("Less" if _all_notes else "%d more about this floor" % (notes.size() - NOTES), "", func() -> void:
		_all_notes = not _all_notes
		_refresh(), "eye")
	folds.set_meta("folds", true)
	c.add_child(folds)


## One line over the row of those who stay: what a tap does now, and who holds the portal.
func _portal_line() -> Control:
	var names: Array[String] = []
	for id: String in _support:
		names.append(_h(id).given_name())
	var line: Control = UiKit.section(("Other stair: " if _on_the_stair() else "At the portal: ") + ", ".join(names) if not names.is_empty() else "Tap for the portal" if _squad.size() >= 5 else "Staying home",
		"%d of 5" % _support.size() if _squad.size() >= 5 or not names.is_empty() else "")
	if names.is_empty() or not _has_stair():
		return line
	return UiKit.row([UiKit.grow(line), UiKit.button("Hold the portal" if _stair else "Send them to fight", "on" if _stair else "", func() -> void:
		_stair = not _stair
		_refresh())], 8)


func _has_stair() -> bool:
	var s: GameSession = GameState.session
	return _mission == "" and not SideDoors.is_door(_floor) and OtherStair.open(TowerGenerator.blueprint(s.root, _floor, s.difficulty, false, "", s.tower_air))


func _on_the_stair() -> bool:
	return _stair and not _support.is_empty() and _has_stair()


## Right: five places, everybody else below them, and the door.
func _people(s: GameSession, objections: Dictionary) -> Control:
	var places: LeanRow = LeanRow.new()
	for i: int in 5:
		places.add_child(UiKit.grow(_place(_h(_squad[i]), objections) if i < _squad.size() else ExpeditionPage.empty_place()))
	var bench: GridContainer = GridContainer.new()
	bench.columns = 4 if size.x > 860.0 else 3
	for gap: String in ["h_separation", "v_separation"]:
		bench.add_theme_constant_override(gap, 6)
	for h: HeroData in s.heroes:
		if not _squad.has(h.hero_id):
			var chip: Control = UiKit.grow(_waiting(h))
			chip.custom_minimum_size.x = 158.0 if _enemy_in_squad(h) == null else 218.0             # one person alone on the bench keeps their name
			bench.add_child(chip)
	var strip: ScrollContainer = UiKit.scroll(bench)
	strip.size_flags_vertical = Control.SIZE_FILL
	strip.custom_minimum_size.y = 54.0                  # one row: the faces above need the height, and the bar shows there is more
	strip.visible = bench.get_child_count() > 0
	var act: HBoxContainer = UiKit.row([], 8)
	var words: String = ""
	var tone: Color = UiKit.FAINT
	for id: String in objections:
		words = "%s will not go. %s" % [_h(id).given_name(), objections[id]]
		tone = UiKit.RED
	if words == "" and s.heroes.is_empty():
		words = "There is nobody to send. Summon someone first."
	elif words == "" and not _plan.is_empty():
		words = "Plan: %s" % TacticsOverlay.summary(_plan).to_lower()
		tone = UiKit.MARK
	var more: Array[String] = []        # everything, for when it is too much to stand beside the door
	if words == "":
		var worries: Array[String] = s.squad_advice(_floor, _squad)
		var carried: Array[String] = _carried(s)
		var lines: Array[String] = []
		if not carried.is_empty():
			var sour: String = Traits.quarrel(s, _squad)      # who, before how many: nearly everybody carries something
			lines.append(sour + "." if sour != "" else "%d %s something." % [carried.size(), "carries" if carried.size() == 1 else "carry"])
			tone = UiKit.VIOLET.lerp(UiKit.TEXT, 0.25)
			more.append_array(carried)
		if not worries.is_empty():
			lines.append("%s keeps her worries to herself." % Tables.word("fairy") if FairyWish.silence(s) != "" else "%s: %d warning%s." % [Tables.word("fairy"), worries.size(), "" if worries.size() == 1 else "s"])
			tone = UiKit.RED.lerp(UiKit.TEXT, 0.45)
			for i: int in worries.size():
				more.insert(i, "%s: %s" % [Tables.word("fairy"), worries[i]])
		if _on_the_stair() and OtherStair.thin(_support.size()) != "":
			lines.push_front(OtherStair.thin(_support.size()))
			tone = UiKit.RED.lerp(UiKit.TEXT, 0.45)
		var drilled: Dictionary = Drill.words(_squad.map(func(id: String) -> HeroData: return _h(id)))
		if not drilled.is_empty():
			more.append(drilled["text"])
			if lines.is_empty():
				lines.append(drilled["text"])
		if not _support.is_empty():
			more.append(str(OtherStair.table()["text"]["why" if _on_the_stair() else "portal"]) + ("" if _on_the_stair() else " When somebody falls you can send them in."))
			if lines.is_empty():
				lines.append("Party 2 fights on its own." if _on_the_stair() else "They wait at the portal.")
		words = "\n".join(lines) if not lines.is_empty() else "The crown leads. Tap a face to leave them at home."
	var said: Label = UiKit.para(words, 13, tone)
	said.max_lines_visible = 3 if get_viewport_rect().size.y > 380.0 else 2
	said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if more.is_empty():
		act.add_child(said)
	else:
		act.add_child(_read_all(said, more))
	var go: Button = UiKit.button("Open the door", "main", _depart, "door")
	go.custom_minimum_size = Vector2(186, UiKit.TOUCH)
	go.add_theme_font_size_override("font_size", 20)
	go.disabled = _squad.is_empty() or not objections.is_empty()
	if s.citadel.built("tactics"):
		var table: Button = UiKit.button("Tactics", "on" if not _plan.is_empty() else "", _open_tactics, "plan")
		table.disabled = go.disabled
		table.custom_minimum_size = Vector2(104, UiKit.TOUCH)
		act.add_child(table)
	act.add_child(go)
	var over: Control = _portal_line()
	over.visible = strip.visible
	return UiKit.col([places, over, strip, act], 6)


## What each of this squad brings along from what happened to them, or from who stands beside them. One entry per person.
func _carried(s: GameSession) -> Array[String]:
	var all: Array[String] = []
	for id: String in _squad:
		var why: Array[String] = s.reasons(id, _squad, _floor, _leader)
		if not why.is_empty():
			all.append("%s. %s." % [_h(id).given_name(), ". ".join(why)])
	return all


## The short count beside the door, as something to press. It opens every line in full.
func _read_all(said: Label, more: Array[String]) -> Button:
	var b: Button = UiKit.button("", "", func() -> void:
		var page: Sheet = Sheet.new()
		add_child(page)
		page.setup("What waits past the door?", 0.7, 0.9, true, "eye")
		var list: VBoxContainer = UiKit.col([], 12)
		for text: String in more:
			list.add_child(UiKit.para(text, 15, UiKit.TEXT))
		page.body.add_child(UiKit.scroll(list)))
	b.name = "ReadAll"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sign: TextureRect = UiKit.glyph("eye", 18, UiKit.MARK)
	sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line: HBoxContainer = UiKit.row([sign, said], 8)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	line.offset_right = -6
	b.add_child(line)
	UiKit.grow_to(b, line, UiKit.TOUCH)
	return b


func _warning(h: HeroData) -> String:
	if not h.persistent_injuries.is_empty():
		return str(Tables.table("injuries")[h.persistent_injuries[0]]["name"])
	if h.equipped_weapon_durability < 25.0:
		return "Weapon nearly broken"
	return Psyche.mood(h) if h.stress > 65.0 else ""


## Somebody who is going: a tall picture to press, and the crown under it.
func _place(h: HeroData, objections: Dictionary) -> Control:
	var leads: bool = _leader == h.hero_id
	var trouble: String = "Will not go" if objections.has(h.hero_id) else _warning(h)
	var rank: HBoxContainer = UiKit.row([UiKit.stars(h.star_rank, 13 if h.star_rank < 5 else 10), UiKit.label("Lv %d" % h.level, 13, UiKit.SOFT)], 5)
	var words: VBoxContainer = UiKit.col([rank, UiKit.named(h.given_name(), 20)], -4)
	if trouble != "":
		var said: Label = UiKit.label(trouble, 13, UiKit.RED)
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(said)
	else:
		words.add_child(UiKit.named(SkillFusionGraph.skill_name(h.main_skill()).trim_prefix("Basic "), 13, UiKit.SOFT, 13, "label"))
	var plate: HeroPlate = HeroPlate.make(h, Vector2(70, 86), words)
	words.offset_left = 8              # five abreast, every unit of width counts
	words.offset_right = -6
	words.offset_bottom = -6
	plate.low_shade = true
	var b: Button = HeroPlate.pressable(plate, false, func() -> void:
		_squad.erase(h.hero_id)
		_pick_leader()
		_refresh())
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var crown: Button = UiKit.sign_button("crown", "Leader" if leads else "Lead", func() -> void:
		_leader = h.hero_id
		_refresh(), 22.0)
	return ExpeditionPage.stand(b, crown, leads)


## Somebody who is staying, as a chip in the row below.
func _waiting(h: HeroData) -> Control:
	var enemy: HeroData = _enemy_in_squad(h)
	var state: String = "Not beside %s" % enemy.given_name() if enemy != null else _warning(h)
	var words: VBoxContainer = UiKit.col([UiKit.row([UiKit.fit(h.given_name(), 15, UiKit.TEXT, "strong"), UiKit.stars(h.star_rank, 11)], 5),
		UiKit.fit(state if state != "" else "Lv %d, %s" % [h.level, Psyche.mood(h).to_lower()], 13, UiKit.RED if state != "" else UiKit.FAINT)], -3)
	var line: HBoxContainer = PersonRow.line(h, words)
	var holds: bool = _support.has(h.hero_id)
	var able: bool = _squad.size() < 5 or holds or (_support.size() < 5 and GameState.session.support_objection(h.hero_id) == "")
	var b: Button = UiKit.button("", "on" if holds else "", func() -> void:
		if holds:
			_support.erase(h.hero_id)
			_refresh()
		elif _squad.size() >= 5:
			_support.append(h.hero_id)
			_refresh()
		else:
			_squad.append(h.hero_id)
			_pick_leader()
			_refresh())
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 3
	line.offset_right = -8
	line.offset_bottom = -1
	b.add_child(line)
	b.custom_minimum_size = Vector2(110, 54)
	b.disabled = not able
	line.modulate.a = 1.0 if able else 0.55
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
	_mission = ""
	_hard = false
	_refresh()


## The floor's name. It opens the Tower, cut open.
func _floor_picker() -> Control:
	var b: Button = UiKit.button("Floor %d" % _floor if not SideDoors.is_door(_floor) else str(SideDoors.row(_floor)["short"]), "", func() -> void: _open_map(_floor), "tower")
	b.custom_minimum_size = Vector2(100, UiKit.TOUCH)
	b.accessibility_description = "All floors"
	return b


func _open_map(at: int) -> void:
	var m: FloorMap = FloorMap.make(at)
	add_child(m)
	m.picked.connect(func(f: int) -> void:
		if f != _floor:
			_choose_floor(f))


func _look_into_the_room() -> void:
	var o: TestRoomOverlay = TestRoomOverlay.new()
	add_child(o)
	o.tree_exited.connect(func() -> void:
		if is_inside_tree():
			_refresh())


func _open_tactics() -> void:
	var t: TacticsOverlay = TacticsOverlay.make(_floor, _squad, _leader, _plan, _mission, _on_the_stair())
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
	var r: Dictionary = GameState.start_expedition(_floor, _squad, _leader, _plan, _support, _mission, _on_the_stair(), _climbs_hard(GameState.session))
	if r["ok"]:
		departed.emit()
		queue_free()
	else:
		EventBus.lobby_note.emit(r["reason"], "bad")
