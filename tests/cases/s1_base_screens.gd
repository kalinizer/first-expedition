extends "res://tests/cases/node8_9_client.gd"
## The rooms added in stage 1: they fit, their buttons work, and they only act through GameState.


func title() -> String:
	return "Stage 1 base screens: gifts, altar, workshop, ruins, arena, quarters, ranking, the fairy's tour"


func run() -> void:
	Sound.muted = true
	UiKit.motion = false            # layouts are measured at rest
	_new_sources()
	_tour()
	for at: Vector2i in SIZES:
		await _rooms(at)
	await _working_the_rooms()
	Sound.muted = false
	finished = true


func _new_sources() -> void:
	var around: RegEx = RegEx.create_from_string("(session|\\bs)\\.(give_gift|compose_stone|craft_item|use_item|start_dig|use_ruin|assign_terrace|spar|start_mock|buy_in_raid)\\(")
	var guilty: Array[String] = []
	for path: String in _scripts("res://ui") + _scripts("res://render") + ["res://Main.gd"]:
		if around.search(FileAccess.get_file_as_string(path)) != null:
			guilty.append(path)
	check(guilty.is_empty(), "the new commands are only called through GameState, which saves", ", ".join(guilty))
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/icons.json"))
	var missing: Array[String] = []
	for row: Dictionary in Tables.table("gifts")["gifts"] + Tables.table("workshop")["items"] + (Tables.table("shop")["items"] as Dictionary).values():
		if not known.has(row["icon"]):
			missing.append(row["icon"])
	check(missing.is_empty(), "every gift, workshop and shop item has a drawn icon", ", ".join(missing))


## The systems arrive one at a time, in the document's order.
func _tour() -> void:
	var s: GameSession = GameSession.create(4401, "Standard")
	Onboarding._said(s)                  # as the base does when it opens: a house begun again on this device starts without old tips
	check(not Onboarding.revealed(s, "yard") and Onboarding.goal(s).begins_with("Summon five"), "a new account is only asked to summon")
	for i: int in 5:
		s.summon("normal")
	same(Onboarding.goal(s), "Open the door to Floor 1", "then to open the first door")
	same(Onboarding.next_news(s), "", "and nothing else is introduced yet")
	s.heroes[0].expeditions = 1
	var first: String = Onboarding.next_news(s)
	var second: String = Onboarding.next_news(s)
	check(first.contains("Training Yard") and second.contains("Mess Hall"), "after the first trip the yard and the kitchen are shown, one after the other", first + second)
	check(not Onboarding.revealed(s, "synthesis") and not Onboarding.revealed(s, "tactics"), "Synthesis and the late buildings wait")
	s.floors_cleared = 1
	check(Onboarding.revealed(s, "smithy") and Onboarding.revealed(s, "synthesis") and not Onboarding.revealed(s, "altar"), "Floor 1 brings the Smithy and the Pad")
	s.floors_cleared = 3
	check(BuildOverlay.ORDER.all(func(id: String) -> bool: return Onboarding.revealed(s, id)), "after Floor 3 nothing is held back")
	same(Onboarding.goal(s), WhyUs.question(s), "and nobody is told what to do any more: what is left is a question")
	var old: GameSession = GameSession.create(4402, "Standard")
	old.floors_cleared = 3
	same(Onboarding.next_news(old), "", "a Master who comes back is not given the tour again")


## An account with every building, a dig, an open ruin, potions and stones.
func _rich() -> GameSession:
	var s: GameSession = _busy()
	calm(s)
	s.floors_cleared = 3
	s.renown = 640
	for id: String in CitadelState.rows():
		s.citadel.levels[id] = maxi(1, s.citadel.level(id))
	s.citadel.gold = 123456
	s.citadel.gems = 1500
	s.citadel.stones = 6
	s.citadel.elements = {"fire": 3, "water": 2, "wind": 1}
	s.citadel.stock = {"calming_potion": 2, "healing_potion": 1, "barricade": 1}
	s.assign_hero_to_station(s.heroes[4].hero_id, "workshop")
	s.assign_hero_to_station(s.heroes[5].hero_id, "altar")
	s.ruins["bloodline_altar"] = {"state": "open", "labour": 48.0, "uses": 0, "rested_until": 0}
	s.ruins["stasis_crypt"] = {"state": "open", "labour": 110.0, "uses": 0, "rested_until": 0}
	s.start_dig("lost_forge")
	s.assign_hero_to_station(s.heroes[6].hero_id, "dig")
	return s


func _opened(o: Control, sets: Dictionary) -> Control:
	for k: String in sets:
		o.set(k, sets[k])
	return o


func _rooms(at: Vector2i) -> void:
	var g: Node = _game()
	g.autosave = false
	g.paused = true
	var where: String = "%dx%d" % [at.x, at.y]
	var s: GameSession = _rich()
	var dawn: GameSession = _rich()
	dawn.decision = {"id": "bullying", "subject": dawn.heroes[0].hero_id, "friend": dawn.heroes[1].hero_id, "title": "Trouble in the yard",
		"text": "Someone made someone else carry the water, twice, and then kicked it over. The others watched, and then watched you.",
		"values": {"subject": dawn.heroes[0].given_name(), "friend": dawn.heroes[1].given_name(), "fairy": "Iselle"}}
	var a: String = s.heroes[0].hero_id
	var list: Array[Array] = [
		["full HUD", s, func() -> Control: return (load("res://ui/hud/MasterCommandHUD.tscn") as PackedScene).instantiate()],
		["full dossier", s, func() -> Control: return (load("res://ui/dossier/HeroDossierPanel.tscn") as PackedScene).instantiate()],
		["people", s, func() -> Control: return RosterOverlay.new()],
		["nobody hurt", dawn, func() -> Control: return _opened(RosterOverlay.new(), {"tab": "hurt"})],
		["settings", s, func() -> Control: return SettingsOverlay.new()],
		["altar", s, func() -> Control: return AltarOverlay.new()],
		["workshop", s, func() -> Control: return WorkshopOverlay.new()],
		["gifts", s, func() -> Control: return _opened(GiftOverlay.new(), {"hero_id": a})],
		["quarters", s, func() -> Control: return _opened(QuartersOverlay.new(), {"picked": a})],
		["arena", s, func() -> Control: return _opened(SparOverlay.new(), {"left_id": a, "right_id": s.heroes[3].hero_id})],
		["bloodline altar", s, func() -> Control: return BloodlineOverlay.new()],
		["build, hiring", s, func() -> Control: return _opened(BuildOverlay.new(), {"picked": "mess", "_hiring": true})],
		["ruins", s, func() -> Control: return _opened(BuildOverlay.new(), {"tab": "ruins", "_hiring": true})],
		["weapon rack", s, func() -> Control: return _opened(BuildOverlay.new(), {"tab": "rack"})],
		["ranking", s, func() -> Control: return _opened(ArchiveOverlay.new(), {"tab": "ranking"})],
		["home world", s, func() -> Control: return _opened(ArchiveOverlay.new(), {"tab": "atlas"})],
		["dawn decision", dawn, func() -> Control: return DecisionOverlay.new()],
	]
	for row: Array in list:
		g.session = row[1]
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var host: Control = Control.new()
		port.add_child(host)
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var screen: Control = (row[2] as Callable).call()
		host.add_child(screen)
		if screen is HeroDossierPanel:
			(screen as HeroDossierPanel).show_hero(a)
			(screen as HeroDossierPanel)._slide = 0.0
		for i: int in 6:
			await suite.process_frame
		_measure("%s at %s" % [row[0], where], host, at)
		if row[0] == "full HUD":
			var clash: Array[String] = []
			var bar: Array[Control] = (screen as MasterCommandHUD)._top_row
			for i: int in range(1, bar.size()):
				if bar[i].global_position.x < bar[i - 1].get_global_rect().end.x:
					clash.append(str(i))
			check(bar.size() == 6 and clash.is_empty() and bar[-1].get_global_rect().end.x <= at.x, "full HUD at %s: the top holds six-digit gold and every badge without touching" % where, ", ".join(clash))
		port.queue_free()
		await suite.process_frame
	g.session = null
	g.paused = false
	g.autosave = true


func _working_the_rooms() -> void:
	var g: Node = _game()
	var old: String = g.slot
	g.slot = "user://suite_rooms_%d.sav" % OS.get_process_id()
	g.paused = true
	g.session = _rich()
	var s: GameSession = g.session
	var host: Control = Control.new()
	suite.root.add_child(host)
	host.size = Vector2(1000, 450)

	var altar: AltarOverlay = AltarOverlay.new()
	host.add_child(altar)
	check(_press(altar, "Compose") and int(s.citadel.elements["wind"]) == 0, "Compose uses one stone of each kind")
	altar._t = -1.0
	altar._refresh()
	check(not _press(altar, "Compose"), "and stops when one kind has run out")
	altar.queue_free()

	var bench: WorkshopOverlay = WorkshopOverlay.new()
	host.add_child(bench)
	var rack: int = s.citadel.armory.size()
	_press(bench, "Make")
	same(s.citadel.armory.size(), rack + 1, "Make puts a bow on the rack")
	bench.queue_free()

	var gift: GiftOverlay = GiftOverlay.new()
	gift.hero_id = s.heroes[2].hero_id
	host.add_child(gift)
	var fond: float = s.heroes[2].favorability
	_press(gift, "Honey Cakes")
	check(s.heroes[2].favorability > fond and not _press(gift, "Whetstone"), "a gift is taken, and a second one the same day is not offered")
	gift.queue_free()

	var people: RosterOverlay = RosterOverlay.new()
	host.add_child(people)
	var met: Array[String] = []
	people.chosen.connect(func(id: String) -> void: met.append(id))
	_press(people, s.heroes[3].given_name())
	same(met, [s.heroes[3].hero_id] as Array[String], "pressing a card in the list of people goes to that person")

	var beds: QuartersOverlay = QuartersOverlay.new()
	beds.picked = s.heroes[1].hero_id
	host.add_child(beds)
	for b: BaseButton in buttons(beds):
		if (b as Button).text.begins_with("Move") and not b.disabled:
			b.pressed.emit()
			break
	same(s.heroes[1].terrace, 2, "Move here moves them up a terrace")
	beds.queue_free()

	var ring: SparOverlay = SparOverlay.new()
	ring.left_id = s.heroes[2].hero_id
	ring.right_id = s.heroes[3].hero_id
	host.add_child(ring)
	_press(ring, "Begin")
	same(int(s.heroes[2].feats.get("spar_day", 0)), s.clock.day(), "Begin holds the bout")
	ring.queue_free()

	var hall: BuildOverlay = BuildOverlay.new()
	hall.picked = "yard"
	host.add_child(hall)
	var level: int = s.citadel.level("yard")
	_press(hall, "Raise to level")
	same(s.citadel.level("yard"), level + 1, "a building is raised from its page")
	_press(hall, "Put someone here")
	_press(hall, s.heroes[3].given_name())
	same(s.heroes[3].station, "yard", "and staffed from there")
	hall.queue_free()

	var card: HeroDossierPanel = (load("res://ui/dossier/HeroDossierPanel.tscn") as PackedScene).instantiate()
	host.add_child(card)
	var asked: Array[String] = []
	card.action_requested.connect(func(action: String, _id: String) -> void: asked.append(action))
	s.heroes[0].stress = 40.0
	card.show_hero(s.heroes[0].hero_id)
	for t: String in ["Gift", "Calming", "Keep"]:
		_press(card, t)
	same(asked, ["gift", "item:calming_potion", "terrace:3"] as Array[String], "the dossier offers gifts, potions and a room upstairs")
	host.queue_free()
	await suite.process_frame
	g.session = null
	g.paused = false
	IronmanSerializer.erase(g.slot)
	g.slot = old
