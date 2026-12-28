class_name BuildOverlay extends Sheet
## Every building by terrace, the ruins underneath, and the weapon rack. A building is chosen on the
## left; on the right is what it does, who works there, what the next level costs and what to do in it.

signal forge_requested
signal room_requested(id: String)          # the building's own screen

const TERRACES: Array[String] = ["", "Lower Courtyard", "Middle Terrace", "High Keep"]
const ORDER: Array[String] = ["plaza", "barracks", "yard", "memorial", "mess", "smithy", "workshop", "altar", "synthesis", "quarters", "arena", "tactics", "gifts", "promotion"]
const ICONS: Dictionary = {"plaza": "portal", "barracks": "bed", "yard": "duel", "memorial": "skull", "mess": "ration", "smithy": "anvil", "workshop": "potion_blue",
	"altar": "stone", "synthesis": "heart", "quarters": "home", "arena": "shield", "tactics": "arrow", "gifts": "gift", "promotion": "star"}
const ROOMS: Dictionary = {"plaza": "Summon someone", "barracks": "Who sleeps where", "memorial": "Look at the shelf", "smithy": "Forge a weapon", "workshop": "Make something",
	"altar": "Compose a stone", "synthesis": "Choose two people", "quarters": "Who sleeps where", "arena": "Hold a bout", "gifts": "Choose a gift", "promotion": "Choose someone"}

var tab: String = "buildings"
var picked: String = "yard"
var _tabs: HBoxContainer
var _content: HBoxContainer
var _hiring: bool = false
var _said: Label
var _left_scroll: int = 0
var _left: ScrollContainer


func _ready() -> void:
	setup("Build", 0.96, 0.95)
	_tabs = UiKit.row([], 6)
	title_row.add_child(_tabs)
	title_row.move_child(_tabs, 1)
	_said = UiKit.fit("", 14, UiKit.RED)
	_said.visible = false
	_content = UiKit.row([], 12)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_content)
	body.add_child(_said)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_tabs)
	for t: Array in [["buildings", "Buildings"], ["ruins", "Ruins"], ["rack", "Weapon rack"]]:
		if t[0] == "ruins" and not Onboarding.revealed(GameState.session, "dig"):
			continue
		_tabs.add_child(UiKit.button(t[1], "gold" if tab == t[0] else "", func() -> void:
			tab = t[0]
			_said.visible = false
			_refresh()))
	if _left != null and is_instance_valid(_left):
		_left_scroll = _left.scroll_vertical
	UiKit.clear(_content)
	match tab:
		"buildings":
			_buildings()
		"ruins":
			_ruins()
		"rack":
			_rack()


# ------------------------------------------------------------------ buildings

func _buildings() -> void:
	var s: GameSession = GameState.session
	var list: VBoxContainer = UiKit.col([], 5)
	var terrace: int = 0
	var later: int = 0
	for id: String in ORDER:
		var row: Dictionary = CitadelState.rows()[id]
		if not Onboarding.revealed(s, id):
			later += 1
			continue
		if int(row["terrace"]) != terrace:
			terrace = int(row["terrace"])
			list.add_child(UiKit.label(TERRACES[terrace], 14, UiKit.FAINT))
		list.add_child(_building_row(s, id, row))
	if later > 0:
		list.add_child(UiKit.para("There is room for %d more when the Tower has been climbed a little." % later, 13, UiKit.FAINT))
	_left = UiKit.scroll(list)
	_content.add_child(UiKit.grow(_left, 0.72))
	_content.add_child(UiKit.grow(_detail(s, picked), 1.0))
	_restore.call_deferred(_left)


func _restore(at: ScrollContainer) -> void:
	await get_tree().process_frame
	if is_instance_valid(at):
		at.scroll_vertical = _left_scroll


func _building_row(s: GameSession, id: String, row: Dictionary) -> Button:
	var cost: int = s.citadel.upgrade_cost(id)
	var up: bool = s.citadel.built(id)
	var b: Button = UiKit.button("", "gold" if picked == id else "", func() -> void:
		picked = id
		_hiring = false
		_said.visible = false
		_refresh())
	var name_color: Color = UiKit.TEXT if up else UiKit.SOFT
	var line: HBoxContainer = UiKit.row([UiKit.icon(ICONS[id], 20), UiKit.fit(row["name"], 16, name_color, "strong")], 9)
	if up and int(row["max_level"]) > 1:
		line.add_child(_pips(s.citadel.level(id), int(row["max_level"])))
	elif not up:
		line.add_child(UiKit.cost("gold", UiKit.commas(cost), s.citadel.gold >= cost))
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 10
	line.offset_right = -10
	b.add_child(line)
	return b


func _pips(n: int, most: int) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(most * 8, 10)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for i: int in most:
			c.draw_rect(Rect2(i * 8, 0, 5, 10), UiKit.CYAN if i < n else UiKit.LINE))
	return c


func _detail(s: GameSession, id: String) -> Control:
	var row: Dictionary = CitadelState.rows()[id]
	var up: bool = s.citadel.built(id)
	var cost: int = s.citadel.upgrade_cost(id)
	var c: VBoxContainer = UiKit.col([], 9)
	c.add_child(UiKit.row([UiKit.icon(ICONS[id], 36), UiKit.grow(UiKit.col([UiKit.label(row["name"], 21, UiKit.TEXT, "title"),
		UiKit.label("Level %d of %d" % [s.citadel.level(id), int(row["max_level"])] if up else "Not built", 14, UiKit.CYAN if up else UiKit.FAINT)], 0))], 11))
	c.add_child(UiKit.para(row["text"], 15))
	if id == "barracks":
		c.add_child(UiKit.label("%d of %d beds taken" % [s.heroes.size(), s.citadel.housing_cap()], 15, UiKit.RED if s.overcrowded() else UiKit.SOFT))
	if up and cost >= 0 and int(row["slots"]) > 0 and id != "barracks":
		c.add_child(UiKit.para("Work here goes at %d%%. Another level makes that %d%%." % [roundi(s.citadel.power(id) * 100.0), roundi(s.citadel.power(id) * 100.0) + 25], 14, UiKit.FAINT))
	if up and int(row["slots"]) > 0 and id != "barracks":
		c.add_child(_posts(s, id, int(row["slots"])))
	var act: HBoxContainer = UiKit.row([], 8)
	if cost >= 0:
		var buy: Button = UiKit.button(("Raise to level %d,  %s" % [s.citadel.level(id) + 1, UiKit.commas(cost)]) if up else "Build,  %s" % UiKit.commas(cost), "" if up else "main", func() -> void:
			_say(GameState.upgrade_facility(id))
			_refresh())
		buy.disabled = s.citadel.gold < cost
		act.add_child(UiKit.grow(buy))
	if up and ROOMS.has(id):
		act.add_child(UiKit.grow(UiKit.button(ROOMS[id], "main", func() -> void: _enter(id))))
	if cost >= 0 and s.citadel.gold < cost:
		c.add_child(UiKit.label("%s more Gold needed" % UiKit.commas(cost - s.citadel.gold), 14, UiKit.FAINT))
	return UiKit.card(UiKit.col([UiKit.scroll(c), act], 8), UiKit.SLATE, UiKit.LINE, 14.0)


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
			var b: Button = UiKit.button("", "", func() -> void:
				_say(GameState.assign_hero_to_station(h.hero_id, "barracks"))
				_refresh())
			b.custom_minimum_size = Vector2(56 if narrow else 112, 52)
			UiKit.face_line(b, Portrait.of(h, 2, true), UiKit.fit("" if narrow else h.given_name(), 14, UiKit.TEXT, "strong"))
			line.add_child(b)
		elif i == here.size():
			line.add_child(UiKit.button("Put someone here" if here.is_empty() else "Add" if narrow else "One more", "gold" if _hiring else "", func() -> void:
				_hiring = not _hiring
				_refresh()))
	var out: VBoxContainer = UiKit.col([UiKit.label(("%d of %d digging" if narrow else "%d of %d places filled. Press a face to send them to rest.") % [here.size(), count] if not here.is_empty() else "%d places, all empty" % count, 14, UiKit.FAINT), line], 5)
	if _hiring:
		var grid: GridContainer = GridContainer.new()
		grid.columns = 1 if narrow else 2
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		for h: HeroData in s.heroes:
			if h.station != id:
				grid.add_child(UiKit.grow(PersonRow.make(h, false, func() -> void:
					_say(GameState.assign_hero_to_station(h.hero_id, id))
					_hiring = false
					_refresh(), "%s, %s" % [h.profession, post_name(h.station).to_lower()] if not narrow else post_name(h.station), UiKit.FAINT, narrow)))
		out.add_child(grid)
	return out


static func post_name(station: String) -> String:
	return {"barracks": "Resting", "infirmary": "On the cots", "dig": "Digging"}.get(station, "At the " + str(CitadelState.rows().get(station, {}).get("name", station)))


# ------------------------------------------------------------------ ruins

func _ruins() -> void:
	var s: GameSession = GameState.session
	var cols: HBoxContainer = UiKit.row([], 10)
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
	c.add_child(UiKit.fit(site["name"], 18, UiKit.GOLD if state == "open" else UiKit.TEXT, "title"))
	c.add_child(UiKit.label(TERRACES[int(site["terrace"])], 13, UiKit.FAINT))
	c.add_child(UiKit.para(site["text"], 14))
	var act: VBoxContainer = UiKit.col([], 6)
	match state:
		"buried":
			var go: Button = UiKit.button("Break ground,  %s" % UiKit.commas(int(site["cost"])), "main", func() -> void:
				_say(GameState.start_dig(site["id"]))
				_refresh())
			go.disabled = s.citadel.gold < int(site["cost"]) or digging
			act.add_child(go)
			if digging:
				act.add_child(UiKit.para("One dig at a time.", 13, UiKit.FAINT))
		"digging":
			c.add_child(Meter.make("Cleared", float(site["progress"]) * 100.0, 100, UiKit.GOLD, "%d%%" % int(float(site["progress"]) * 100.0)))
			c.add_child(_posts(s, "dig", GameSession.DIG_SLOTS, true))
		"open":
			c.add_child(UiKit.para(site["use"], 14, UiKit.GOLD))
			if site["id"] == "lost_forge":
				c.add_child(UiKit.label("%d of %d plates read" % [s.citadel.blueprints.size(), ForgeEngine.NAMES.size()], 14, UiKit.FAINT))
			if site["locked"] != "":
				act.add_child(UiKit.para(site["locked"], 13, UiKit.FAINT))
			var use: Button = UiKit.button({"bloodline_altar": "Send someone in", "lost_forge": "Clean a plate", "stasis_crypt": "Open a door"}[site["id"]], "main", func() -> void: _use(site["id"]))
			use.disabled = site["locked"] != ""
			act.add_child(use)
	return UiKit.card(UiKit.col([UiKit.scroll(c), act], 6), UiKit.SLATE, UiKit.GOLD if state == "open" else UiKit.LINE, 11.0)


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
	var list: VBoxContainer = UiKit.col([], 6)
	if s.citadel.armory.is_empty():
		list.add_child(UiKit.para("The rack is empty. Forged weapons, and the ones people leave behind, hang here.", 15, UiKit.FAINT))
	for i: int in range(s.citadel.armory.size() - 1, -1, -1):
		list.add_child(_rack_row(s, i))
	_content.add_child(UiKit.scroll(list))


func _rack_row(s: GameSession, i: int) -> Control:
	var w: Dictionary = s.citadel.armory[i]
	var about: String = "Belonged to %s" % w["owner"] if w.has("owner") else str(w["mark"]) if w.has("mark") else "Made by %s" % w["maker"] if w["maker"] != "" else "Left behind"
	if str(w.get("history", "")) != "":
		about += ". " + str(w["history"])
	var fine: bool = bool(w.get("masterwork", false)) or w.has("owner")
	var words: VBoxContainer = UiKit.col([UiKit.fit(w["name"], 16, UiKit.GOLD if fine else UiKit.TEXT, "strong"), UiKit.fit(about, 13, UiKit.FAINT)], 1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var line: HBoxContainer = UiKit.row([UiKit.icon(w["kind"], 30), UiKit.grow(words),
		UiKit.label("%d%%" % roundi(float(w["quality"]) * 100.0), 15, UiKit.GOLD, "mono")], 10)
	if w.has("owner"):
		line.add_child(UiKit.button("Enshrine", "gold", func() -> void:
			_say(GameState.enshrine_from_armory(i))
			_refresh()))
	var offered: int = 0
	for h: HeroData in s.heroes:
		if offered < 2 and h.weapon["kind"] == w["kind"] and float(h.weapon["quality"]) < float(w["quality"]):
			offered += 1
			line.add_child(UiKit.button("Give to %s" % h.given_name(), "", func() -> void:
				_say(GameState.equip(h.hero_id, i))
				_refresh()))
	return UiKit.card(line, UiKit.SLATE)


func _say(r: Dictionary) -> void:
	_said.visible = not r["ok"]
	if not r["ok"]:
		_note(r["reason"])


func _note(text: String, good: bool = false) -> void:
	_said.text = text
	_said.add_theme_color_override("font_color", UiKit.GOLD if good else UiKit.RED)
	_said.visible = true
