class_name BuildOverlay extends SidePanel
## Every building by terrace, the ruins underneath, and the weapon rack. The list is one column, and choosing a building opens
## a second one beside it: what it does, who works there and what the next level costs. Whoever comes from the building
## itself gets only that second one. The camera goes there, so most of the screen is the place.

signal forge_requested
signal inside_requested(id: String)        # move its furniture
signal room_requested(id: String)          # the building's own screen
signal layout_requested(id: String)        # carry the buildings about; id is one that is to go up, or ""
signal land_requested()                     # take in more land outside the wall
signal garden_requested()                   # lay paths, fences and flowers
signal picture_wanted(told: Callable)     # the whole house from above; told(path) when it is on the disk
signal looked_at(id: String)               # the pad the camera should show

const NARROW: float = 0.40
const BROAD: float = 0.66                  # three ruins side by side, or a rack with its buttons
const TERRACES: Array[String] = ["", "Lower Courtyard", "Middle Terrace", "High Keep"]
const ORDER: Array[String] = ["plaza", "barracks", "yard", "memorial", "mess", "smithy", "workshop", "altar", "synthesis", "quarters", "arena", "tactics", "gifts", "promotion"]
const SIGNS: Dictionary = {"plaza": "summon", "barracks": "bed", "yard": "yard", "memorial": "archive", "mess": "pot", "smithy": "anvil", "workshop": "flask",
	"altar": "stone", "synthesis": "chain", "quarters": "crown", "arena": "duel", "tactics": "plan", "gifts": "gift", "promotion": "door"}
const ROOMS: Dictionary = {"plaza": "Summon someone", "barracks": "Who sleeps where", "memorial": "Look at the shelf", "smithy": "Forge a weapon", "workshop": "Make something",
	"altar": "Compose a stone", "synthesis": "Choose who stays", "quarters": "Who sleeps where", "arena": "Hold a bout", "gifts": "Choose a gift", "promotion": "Choose someone"}

var tab: String = "buildings"
var listed: bool = true                    # false for somebody who came from a building and has already chosen
var picked: String = ""                    # "" while the list is open
var _tabs: HBoxContainer
var _content: HBoxContainer
var _hiring: bool = false
var _dressing: bool = false                # choosing what the building is made of
var _said: Label
var _left_scroll: int = 0
var _left: ScrollContainer


func _ready() -> void:
	setup("What to build?", "build", NARROW)
	(title_row.get_child(1) as Control).visible = false       # the tabs say it, and the drawer has no room to say it twice
	_tabs = UiKit.row([], 0)
	title_row.add_child(_tabs)
	title_row.move_child(_tabs, 2)
	(title_row.get_child(1) as Control).size_flags_horizontal = Control.SIZE_FILL
	(title_row.get_child(1) as Label).text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	title_row.add_child(UiKit.spacer())
	title_row.move_child(title_row.get_child(-1), 3)
	_said = UiKit.fit("", 15, UiKit.RED, "strong")
	_said.visible = false
	_content = UiKit.row([], 14)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack: Node = panel.get_child(0)
	stack.add_child(_content)
	stack.add_child(_said)
	_scroll.visible = false          # this room has two lists of its own
	foot.get_parent().visible = false
	_refresh()


func _refresh() -> void:
	UiKit.clear(_tabs)
	var alone: bool = tab == "buildings" and picked != "" and not listed
	(title_row.get_child(0) as Control).visible = not alone
	if alone:
		_tabs.add_child(UiKit.sign_button("back", "All buildings", func() -> void:
			listed = true
			_said.visible = false
			_refresh()))
		var called: Label = UiKit.named(str(CitadelState.rows()[picked]["name"]), 24)
		called.custom_minimum_size.x = panel.anchor_right * get_viewport_rect().size.x - 26.0 - UiKit.TOUCH * 2.0 - 40.0
		_tabs.add_child(called)
	for t: Array in [["buildings", "Buildings"], ["ruins", "Ruins"], ["rack", "Rack"]]:
		if alone or t[0] == "ruins" and not Onboarding.revealed(GameState.session, "dig"):
			continue
		_tabs.add_child(UiKit.tab(t[1], tab == t[0], func() -> void:
			tab = t[0]
			_said.visible = false
			_refresh()))
	if _left != null and is_instance_valid(_left):
		_left_scroll = _left.scroll_vertical
	UiKit.clear(_content)
	panel.anchor_right = NARROW if tab == "buildings" and (picked == "" or not listed) else BROAD
	match tab:
		"buildings":
			_buildings()
			if picked != "":
				looked_at.emit(picked)
		"ruins":
			_ruins()
			looked_at.emit("dig")
		"rack":
			_rack()
			looked_at.emit("smithy")


# ------------------------------------------------------------------ buildings

func _buildings() -> void:
	var s: GameSession = GameState.session
	if picked != "" and not listed:
		_content.add_child(UiKit.grow(_detail(s, picked)))
		return
	var list: VBoxContainer = UiKit.col([], 0)
	var terrace: int = 0
	var later: int = 0
	for id: String in ORDER:
		var row: Dictionary = CitadelState.rows()[id]
		if not Onboarding.revealed(s, id) and not (int(row["build_cost"]) > 0 and Onboarding.been_up(s)):
			later += 1
			continue
		if int(row["terrace"]) != terrace:
			terrace = int(row["terrace"])
			list.add_child(UiKit.pad(UiKit.section(TERRACES[terrace]), 0, 10 if terrace > 1 else 2, 0, 2))
		list.add_child(_building_row(s, id, row))
	if later > 0:
		list.add_child(UiKit.para("There is room for %d more when the Tower has been climbed a little." % later, 13, UiKit.FAINT))
	if HomeDimension.planned(s.citadel.dimension) and Onboarding.been_up(s):
		var move: Button = UiKit.button("Move buildings", "", func() -> void:
			layout_requested.emit("")
			close(), "hand")
		var ground: Button = UiKit.button("Paths and garden", "", func() -> void:
			garden_requested.emit()
			close(), "hand")
		var land: Button = UiKit.button("More land", "", func() -> void:
			land_requested.emit()
			close(), "shovel")
		var snap: Button = UiKit.button("Take a picture", "", Callable(), "eye")
		snap.pressed.connect(func() -> void:
			snap.disabled = true
			picture_wanted.emit(func(path: String) -> void:
				if is_instance_valid(snap):
					snap.disabled = false
					snap.text = "Could not be saved" if path == "" else "Saved in the game's folder" if path.begins_with("user://") else "Saved in Pictures"))
		list.add_child(UiKit.pad(UiKit.col([move, ground, land, snap], 6), 0, 0, 0, 6))
		list.move_child(list.get_child(-1), 0)
	_left = UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0))
	if picked == "":
		_content.add_child(UiKit.grow(_left))
	else:
		_left.custom_minimum_size.x = 188
		_left.size_flags_horizontal = Control.SIZE_FILL
		_content.add_child(_left)
		_content.add_child(UiKit.hairline(true))
		var detail: Control = _detail(s, picked)
		detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_content.add_child(UiKit.grow(UiKit.col([UiKit.named(str(CitadelState.rows()[picked]["name"]), 24), detail], 4)))
	_restore.call_deferred(_left)


func _restore(at: ScrollContainer) -> void:
	await get_tree().process_frame
	if is_instance_valid(at):
		at.scroll_vertical = _left_scroll


func _building_row(s: GameSession, id: String, row: Dictionary) -> Button:
	var cost: int = s.build_cost(id)
	var up: bool = s.citadel.built(id)
	var under: Control = UiKit.label("Always open", 13, UiKit.FAINT)
	if not up and s.build_lock(id) != "":
		under = UiKit.label("Locked", 13, UiKit.FAINT)
	elif not up:
		under = UiKit.cost("gold", UiKit.commas(cost), s.citadel.gold >= cost)
	elif int(row["max_level"]) > 1:
		under = UiKit.label("Level %d" % s.citadel.level(id), 13, UiKit.MARK if picked == id else UiKit.SOFT)
	var called: Label = UiKit.label(row["name"], 17, UiKit.TEXT if up else UiKit.SOFT, "strong")
	called.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART        # the long ones take a second line
	called.add_theme_constant_override("line_spacing", -2)
	var words: VBoxContainer = UiKit.col([called, under], -2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var line: HBoxContainer = UiKit.row([UiKit.glyph(SIGNS[id], 22, UiKit.MARK if picked == id else UiKit.SOFT if up else UiKit.FAINT), UiKit.grow(words)], 10)
	return UiKit.line_button(line, picked == id, func() -> void:
		picked = id
		_hiring = false
		_dressing = false
		_said.visible = false
		_refresh(), 48.0)


func _pips(n: int, most: int) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(most * 8, 10)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for i: int in most:
			c.draw_rect(Rect2(i * 8, 0, 5, 10), UiKit.MARK if i < n else UiKit.LINE))
	return c


func _detail(s: GameSession, id: String) -> Control:
	var row: Dictionary = CitadelState.rows()[id]
	var up: bool = s.citadel.built(id)
	var cost: int = s.build_cost(id)
	var c: VBoxContainer = UiKit.col([], 10)
	c.add_child(UiKit.col([UiKit.row([_pips(s.citadel.level(id), int(row["max_level"])), UiKit.label("Level %d of %d" % [s.citadel.level(id), int(row["max_level"])] if up else "Not built", 15, UiKit.MARK if up else UiKit.FAINT, "strong")], 8)], 1))
	if up and not _dressing and not Dress.parts(id).is_empty():
		var head: HBoxContainer = c.get_child(0).get_child(0)
		head.add_child(UiKit.spacer())
		if Inside.has(id) and HomeDimension.planned(s.citadel.dimension):
			head.add_child(UiKit.button("Furniture", "", func() -> void:
				inside_requested.emit(id)
				close()))
		head.add_child(UiKit.button("Change its look", "", func() -> void:
			_dressing = true
			_hiring = false
			_refresh()))
	if _dressing and up:
		var choose_it: DressPicker = DressPicker.make(id)
		choose_it.refused.connect(func(why: String) -> void: _note(why))
		c.add_child(choose_it)
		return UiKit.pad(UiKit.col([UiKit.scroll(c), UiKit.button("Done", "main", func() -> void:
			_dressing = false
			_refresh())], 8), 0, 4, 4, 0)
	if up and int(row["slots"]) > 0 and id != "barracks":        # what people come here to change stands first
		c.add_child(_posts(s, id, int(row["slots"])))
	c.add_child(UiKit.para(row["text"], 15))
	if id == "barracks":
		c.add_child(UiKit.section("Beds taken", "%d of %d" % [s.sleepers(), s.citadel.housing_cap()], UiKit.RED if s.overcrowded() else UiKit.SOFT))
	if id == "mess" and up:
		c.add_child(UiKit.section("On the table", CitadelState.fare_name(s.citadel.fare)))
		var k: int = roundi(35.0 * (s.citadel.fare - 0.3))
		c.add_child(UiKit.para("%d meals. %s" % [int(s.citadel.rations * 2.0), "Sleep is %d%% %s for it." % [absi(k), "better" if k > 0 else "worse"] if k != 0 else "A better cook would let people sleep better."], 15))
	var act: VBoxContainer = UiKit.col([], 7)
	if up and cost >= 0 and int(row["slots"]) > 0 and id != "barracks":
		var now: int = roundi(s.citadel.power(id) * 100.0)
		act.add_child(UiKit.row([UiKit.label("Work speed", 15, UiKit.FAINT), UiKit.label("%d%%" % now, 17, UiKit.TEXT, "mono"), UiKit.glyph("next", 14, UiKit.MARK), UiKit.label("%d%%" % (now + 25), 17, UiKit.MARK, "mono")], 7))
	var line: HBoxContainer = UiKit.row([], 8)
	var choose: Array[String] = s.citadel.spots_for(id)
	var side: String = s.citadel.side_of(id) if up else ("" if HomeDimension.planned(s.citadel.dimension) else CitadelState.side_of_spot(s.ground_for(id)))
	if side != "":
		c.add_child(UiKit.para(_ground_words(id, side), 15, UiKit.GOLD))
	for words: String in Neighbours.words(s.citadel, id):
		c.add_child(UiKit.para(words, 15, UiKit.GOLD))
	var lock: String = s.build_lock(id)
	if lock != "":
		c.add_child(UiKit.para(lock, 15, UiKit.GOLD))
	elif not choose.is_empty() and HomeDimension.planned(s.citadel.dimension):
		c.add_child(UiKit.button("Put it where you want", "main", func() -> void:
			layout_requested.emit(id)
			close(), "hand"))
		c.add_child(UiKit.para("Or take ground that is open already.", 15, UiKit.SOFT))
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 10)
		for spot: String in choose:
			var there: String = s.citadel.side_at(spot)
			var price: int = s.build_cost(id, spot)
			var ward: String = "High Keep" if int(s.citadel.plan()["plots"][spot]["ward"]) == 2 else "Middle Terrace"
			var at: Button = UiKit.button("Plot %d" % (choose.find(spot) + 1), "", func() -> void:
				_say(GameState.upgrade_facility(id, spot))
				_refresh())
			at.disabled = s.citadel.gold < price
			at.custom_minimum_size.y = 48
			at.accessibility_name = "Plot %d, %s" % [choose.find(spot) + 1, ward]
			grid.add_child(UiKit.grow(UiKit.col([at, UiKit.cost("gold", UiKit.commas(price), s.citadel.gold >= price), UiKit.label(ward, 13, UiKit.SOFT),
				UiKit.para("Near the stairs: " + _ground_short(id, there).to_lower() if there == "stairs" else "Quiet edge: " + _ground_short(id, there).to_lower() if there == "far" else "Open ground", 13, UiKit.GOLD if there != "" else UiKit.FAINT)]
				+ Neighbours.would(s.citadel, id, spot).map(func(p: Dictionary) -> Control: return UiKit.para("Close to the %s: %s" % [CitadelState.rows()[p["b"] if p["a"] == id else p["a"]]["name"], (p["text"] as String).to_lower()], 13, UiKit.GOLD)), 3)))
		c.add_child(grid)
		if s.old_plans().has(id):
			c.add_child(UiKit.para("The old plans for this were in the rubble. It costs 30% less.", 15, UiKit.GOLD))
	elif choose.size() == 2 and s.ground_for(id) == "":
		act.add_child(UiKit.para("Choose its ground. It stays there, and the %s gets the other." % CitadelState.rows()[CitadelState.partner(id)]["name"], 13, UiKit.SOFT))
		for spot: String in choose:
			var there: String = CitadelState.side_of_spot(spot)
			var price: int = s.build_cost(id, spot)
			var at: Button = UiKit.button("Stairs" if there == "stairs" else "Far side", "main", func() -> void:
				_say(GameState.upgrade_facility(id, spot))
				_refresh())
			at.disabled = s.citadel.gold < price
			at.custom_minimum_size.y = 44
			var about: VBoxContainer = UiKit.col([at, UiKit.cost("gold", UiKit.commas(price), s.citadel.gold >= price),
				UiKit.para(_ground_short(id, there), 13, UiKit.GOLD)], 3)
			line.add_child(UiKit.grow(about))
		if s.old_plans().has(id):
			c.add_child(UiKit.para("The old plans for this were in the rubble. It costs 30% less.", 15, UiKit.GOLD))
	elif cost >= 0:
		var buy: Button = UiKit.button("Raise to level %d" % (s.citadel.level(id) + 1) if up else "Build it", "" if up else "main", func() -> void:
			_say(GameState.upgrade_facility(id))
			_refresh(), "up" if up else "build")
		buy.disabled = s.citadel.gold < cost
		buy.custom_minimum_size.y = 52
		var price: HBoxContainer = UiKit.cost("gold", UiKit.commas(cost), s.citadel.gold >= cost)
		if s.old_plans().has(id):
			c.add_child(UiKit.para("The old plans for this were in the rubble. It costs 30% less.", 15, UiKit.GOLD))
		var saved: int = roundi(s.citadel.upgrade_cost(id) * (0.7 if s.old_plans().has(id) else 1.0)
			* (1.0 - float(CitadelState.ground()["stairs_discount"]) if side == "stairs" else 1.0)) - cost
		if saved >= 10 and s.carpenter() != null:
			c.add_child(UiKit.para("%s knows wood. That saves %s Gold." % [s.carpenter().given_name(), UiKit.commas(saved)], 15, UiKit.GOLD))
		act.add_child(UiKit.row([UiKit.label("Costs", 15, UiKit.FAINT), price] + ([UiKit.label("%s short" % UiKit.commas(cost - s.citadel.gold), 15, UiKit.RED)] if s.citadel.gold < cost else []), 7))
		line.add_child(UiKit.grow(buy))
	if up and ROOMS.has(id):
		var enter: Button = UiKit.button(ROOMS[id], "main", func() -> void: _enter(id), "door")
		enter.custom_minimum_size.y = 52
		line.add_child(UiKit.grow(enter))
	act.add_child(line)
	act.visible = not _hiring              # while someone is being chosen, the list needs the room
	return UiKit.pad(UiKit.col([UiKit.scroll(c), act], 8), 0, 4, 4, 0)


## The one thing position does, said where it stands.
static func _ground_words(id: String, side: String) -> String:
	if side == "stairs":
		return "By the stairs: stone has less far to go, so it is %s to build and raise." % _ground_short(id, side).to_lower()
	if _ground_short(id, side) == "No effect here":
		return "Far side: nobody walks past. Nobody works here, so it changes nothing."
	return "Far side: nobody walks past. Whoever %s here slowly loses stress." % ("sleeps" if id == "quarters" else "works")


## The same, under a button.
static func _ground_short(id: String, side: String) -> String:
	if side == "stairs":
		return "%d%% cheaper" % roundi(float(CitadelState.ground()["stairs_discount"]) * 100.0)
	if int(CitadelState.rows()[id]["slots"]) == 0 and id != "quarters":
		return "No effect here"
	return "Calmer to %s in" % ("sleep" if id == "quarters" else "work")


func _enter(id: String) -> void:
	if id == "smithy":
		var why: String = GameState.session.can_forge()
		if why != "":
			_note(why)
			return
		forge_requested.emit()
	else:
		room_requested.emit(id)
	close()


## Who works here. Pressing a face sends them to rest, pressing an empty place opens the list.
func _posts(s: GameSession, id: String, count: int, narrow: bool = false) -> Control:
	var here: Array[HeroData] = []
	for h: HeroData in s.heroes:
		if h.station == id:
			here.append(h)
	var line: HBoxContainer = UiKit.row([], 6)
	for i: int in count:
		if i < here.size():
			var h: HeroData = here[i]
			var tag: Label = UiKit.fit(h.given_name(), 13, UiKit.TEXT, "strong")
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var plate: HeroPlate = HeroPlate.make(h, Vector2(58, 76), tag)
			tag.offset_left = 2
			tag.offset_right = -2
			tag.offset_bottom = -3
			var b: Button = HeroPlate.pressable(plate, false, func() -> void:
				_say(GameState.assign_hero_to_station(h.hero_id, "barracks"))
				_refresh())
			b.tooltip_text = "Send %s to rest" % h.given_name()
			line.add_child(b)
		elif i == here.size():
			var add: Button = UiKit.tile("plus", "Put someone here" if here.is_empty() else "Add", "on" if _hiring else "", func() -> void:
				_hiring = not _hiring
				_refresh(), 58 if not here.is_empty() else 124)
			add.custom_minimum_size.y = 76 if not here.is_empty() else 54
			line.add_child(add)
	var main: Node = get_tree().get_first_node_in_group("main") if is_inside_tree() else null
	var walking: Array = here.filter(func(h: HeroData) -> bool: return main != null and is_instance_valid(main.crowd) and main.crowd.on_the_way(h.hero_id)).map(func(h: HeroData) -> String: return h.given_name())
	var out: VBoxContainer = UiKit.col([UiKit.section("Digging" if narrow else "At work", "%d of %d" % [here.size(), count]), line], 7)
	if not walking.is_empty():
		out.add_child(UiKit.para("On the way: %s." % ", ".join(walking), 14, UiKit.SOFT))
	if _hiring:
		var grid: GridContainer = GridContainer.new()
		grid.columns = 1
		for h: HeroData in s.heroes:
			if h.station != id:
				grid.add_child(UiKit.grow(PersonRow.make(h, false, func() -> void:
					var r: Dictionary = GameState.assign_hero_to_station(h.hero_id, id)
					if r["ok"]:
						Sound.play("chalk", -6.0)            # a name goes up on the board
					_say(r)
					_hiring = false
					_refresh(), "%s, %s" % [h.profession, post_name(h.station).to_lower()] if not narrow else post_name(h.station), UiKit.FAINT, narrow)))
		out.add_child(grid)
	return out


static func post_name(station: String) -> String:
	return {"barracks": "Resting", "infirmary": "On the cots", "dig": "Digging"}.get(station, "At the " + str(CitadelState.rows().get(station, {}).get("name", station)))


# ------------------------------------------------------------------ ruins

func _ruins() -> void:
	var s: GameSession = GameState.session
	var cols: HBoxContainer = UiKit.row([], 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var digging: bool = false
	for site: Dictionary in s.ruin_sites():
		digging = digging or site["state"] == "digging"
	for site: Dictionary in s.ruin_sites():
		cols.add_child(UiKit.grow(_site(s, site, digging)))
	_content.add_child(UiKit.grow(cols))


func _site(s: GameSession, site: Dictionary, digging: bool) -> Control:
	var state: String = site["state"]
	var c: VBoxContainer = UiKit.col([], 7)
	var view: Control = RuinView.make(site["id"], float(site["progress"]), state == "open")
	c.add_child(view)
	c.add_child(UiKit.col([UiKit.fit(site["name"], 20, UiKit.GOLD if state == "open" else UiKit.TEXT, "title"), UiKit.label(TERRACES[int(site["terrace"])], 15, UiKit.FAINT)], -3))
	c.add_child(UiKit.para(site["text"], 15))
	var act: VBoxContainer = UiKit.col([], 6)
	match state:
		"buried":
			var go: Button = UiKit.button("Break ground", "main", func() -> void:
				_say(GameState.start_dig(site["id"]))
				_refresh(), "shovel")
			go.disabled = s.citadel.gold < int(site["cost"]) or digging
			act.add_child(UiKit.label("One dig at a time", 15, UiKit.FAINT) if digging else UiKit.cost("gold", UiKit.commas(int(site["cost"])), s.citadel.gold >= int(site["cost"])))
			act.add_child(go)
		"digging":
			c.add_child(Meter.make("Cleared", float(site["progress"]) * 100.0, 100, UiKit.GOLD, "%d%%" % int(float(site["progress"]) * 100.0)))
			c.add_child(_posts(s, "dig", GameSession.DIG_SLOTS, true))
		"open":
			c.add_child(UiKit.para(site["use"], 15, UiKit.GOLD))
			if site["id"] == "lost_forge":
				c.add_child(UiKit.label("%d of %d plates read" % [s.citadel.blueprints.size(), (RuinEngine.table()["blueprints"] as Dictionary).size()], 15, UiKit.FAINT))
			if site["locked"] != "":
				act.add_child(UiKit.para(site["locked"], 13, UiKit.FAINT))
			var use: Button = UiKit.button({"bloodline_altar": "Send someone in", "lost_forge": "Clean a plate", "stasis_crypt": "Open a door"}[site["id"]], "main", func() -> void: _use(site["id"]))
			use.disabled = site["locked"] != ""
			act.add_child(use)
	return UiKit.col([UiKit.scroll(c), act], 8)


func _use(id: String) -> void:
	if id == "bloodline_altar":
		room_requested.emit("bloodline")
		close()
		return
	var r: Dictionary = GameState.use_ruin(id)
	if r["ok"] and r["result"] == "survivor":
		room_requested.emit("arrival:" + str(r["hero"].hero_id))
		close()
		return
	_refresh()
	if r["ok"]:
		var plate: Dictionary = RuinEngine.table()["blueprints"][r["kind"]]
		Sound.play("chime", -6.0)
		_note("%s. %s The Smithy can make it now." % [plate["name"], plate["text"]], true)
	else:
		_note(r["reason"])


# ------------------------------------------------------------------ weapons

func _rack() -> void:
	var s: GameSession = GameState.session
	var list: VBoxContainer = UiKit.col([], 2)
	if s.citadel.armory.is_empty() and s.citadel.armours.is_empty():
		list.add_child(UiKit.para("The rack is empty. Forged weapons, and the ones people leave behind, hang here.", 15, UiKit.FAINT))
	for i: int in range(s.citadel.armours.size() - 1, -1, -1):
		list.add_child(_armour_row(s, i))
	for i: int in range(s.citadel.armory.size() - 1, -1, -1):
		list.add_child(_rack_row(s, i))
	_content.add_child(UiKit.scroll(UiKit.pad(list, 0, 4, 8, 0)))


func _armour_row(s: GameSession, i: int) -> Control:
	var a: Dictionary = s.citadel.armours[i]
	var about: String = ("Was %s's. " % a["owner"] if a.has("owner") else "") + str(a["mark"]) + ". " + str(Tables.table("heroes")["armours"][a["kind"]]["text"])
	var words: VBoxContainer = UiKit.col([UiKit.fit(a["name"], 17, UiKit.GOLD if a["masterwork"] or a.has("owner") else UiKit.TEXT, "strong"), UiKit.fit(about, 15, UiKit.FAINT)], -2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var line: HBoxContainer = UiKit.row([UiKit.icon("armour", 36), UiKit.grow(words), UiKit.label("%d%%" % roundi(float(a["quality"]) * 100.0), 20, UiKit.GOLD, "mono")], 10)
	var to: HeroData = wearer_for(s, a)
	if to != null:
		line.add_child(_try(to, a, true, func() -> Dictionary: return GameState.wear(to.hero_id, i)))
		line.add_child(UiKit.button("Give to %s" % to.given_name(), "", func() -> void:
			_say(GameState.wear(to.hero_id, i))
			_refresh()))
	return UiKit.col([line, UiKit.hairline()], 6)


## Whoever would gain the most from it. The ones who stand in front come first.
static func wearer_for(s: GameSession, a: Dictionary) -> HeroData:
	var worth: float = float(Tables.table("heroes")["armours"][a["kind"]]["armor"]) * float(a["quality"])
	var best: HeroData = null
	var top: float = 0.0
	for h: HeroData in s.heroes:
		var gain: float = (worth - h.armour_worth()) * (1.0 if h.weapon_row()["style"] == "melee" else 0.5)
		if gain > top:
			top = gain
			best = h
	return best


func _rack_row(s: GameSession, i: int) -> Control:
	var w: Dictionary = s.citadel.armory[i]
	var about: String = "Belonged to %s" % w["owner"] if w.has("owner") else str(w["mark"]) if w.has("mark") else "Made by %s" % w["maker"] if w["maker"] != "" else "Left behind"
	if str(w.get("history", "")) != "":
		about += ". " + str(w["history"])
	var fine: bool = bool(w.get("masterwork", false)) or w.has("owner")
	var words: VBoxContainer = UiKit.col([UiKit.fit(w["name"], 17, UiKit.GOLD if fine else UiKit.TEXT, "strong"), UiKit.fit(about, 15, UiKit.FAINT)], -2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var line: HBoxContainer = UiKit.row([GearPlate.make(w, str(w["kind"]), 36, float(w.get("durability", 100.0)) <= 0.0), UiKit.grow(words),
		UiKit.label("%d%%" % roundi(float(w["quality"]) * 100.0), 20, UiKit.GOLD, "mono")], 10)
	if w.has("owner"):
		line.add_child(UiKit.button("Enshrine", "gold", func() -> void:
			_say(GameState.enshrine_from_armory(i))
			_refresh()))
	var best: Array[HeroData] = []           # who would gain the most from it
	for h: HeroData in s.heroes:
		if h.weapon["kind"] == w["kind"] and float(h.weapon["quality"]) < float(w["quality"]):
			best.append(h)
	best.sort_custom(func(a: HeroData, b: HeroData) -> bool: return float(a.weapon["quality"]) < float(b.weapon["quality"]))
	for h: HeroData in best.slice(0, 1):
		line.add_child(_try(h, w, false, func() -> Dictionary: return GameState.equip(h.hero_id, i)))
		line.add_child(UiKit.button("Give to %s" % h.given_name(), "", func() -> void:
			_say(GameState.equip(h.hero_id, i))
			_refresh()))
	return UiKit.col([line, UiKit.hairline()], 6)


## The eye beside "Give": how it would look on them, before anybody gives anything.
func _try(h: HeroData, item: Dictionary, worn: bool, give: Callable) -> Button:
	return UiKit.sign_button("eye", "See it on %s" % h.given_name(), func() -> void:
		var g: GearTry = GearTry.of(h, item, worn, give)
		g.given.connect(_refresh)
		get_parent().add_child(g))


func _say(r: Dictionary) -> void:
	_said.visible = not r["ok"]
	if not r["ok"]:
		_note(r["reason"])


func _note(text: String, good: bool = false) -> void:
	_said.text = text
	_said.add_theme_color_override("font_color", UiKit.GOLD if good else UiKit.RED)
	_said.visible = true
