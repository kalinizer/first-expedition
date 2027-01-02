class_name RosterOverlay extends SidePanel
## Everybody who lives here, in one column on the left. Pressing somebody opens their page on the right, and the list
## stays, so going from one to the next is one press.

signal chosen(hero_id: String)
signal summon_requested
signal market_requested

const ORDERS: Dictionary = {"rank": "By rank", "name": "By name", "new": "Newest first", "worn": "Worst off first"}
static var order: String = "rank"

const FEW: int = 5                     # so many can be seen without looking for them
var tab: String = "all"
var picked: String = ""
var _tabs: HBoxContainer
var comparing: bool = false            # two are being chosen, to be put side by side
var pair: Array[String] = []
var _compare: Button                   # under the list, always in reach
var _order: Button                     # by what they are sorted. The device remembers it
var _ask: LineEdit                     # the question put to what has happened, see Search


func _ready() -> void:
	setup("Who lives here?", "person", 0.34)
	_tabs = UiKit.row([], 0)
	panel.get_child(0).add_child(_tabs)
	panel.get_child(0).move_child(_tabs, 1)
	_compare = UiKit.tab("Compare", false, func() -> void:
		comparing = not comparing
		pair.clear()
		tab = "all"
		_refresh())
	_order = UiKit.tab("", false, func() -> void:
		order = ORDERS.keys()[(ORDERS.keys().find(order) + 1) % ORDERS.size()]
		SettingsOverlay.keep("people_by", order)
		_refresh())
	foot.add_child(UiKit.row([UiKit.grow(_order), UiKit.grow(_compare)], 0))
	_ask = LineEdit.new()
	_ask.placeholder_text = "A name, or a deed"
	_ask.clear_button_enabled = true
	_ask.custom_minimum_size.y = UiKit.TOUCH
	_ask.text_changed.connect(func(_text: String) -> void: _refresh())
	panel.get_child(0).add_child(_ask)
	panel.get_child(0).move_child(_ask, 2)
	EventBus.state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(body)
	var down: int = _scroll.scroll_vertical
	var s: GameSession = GameState.session
	if s == null:
		return
	var sets: Dictionary = {"all": s.heroes.duplicate(), "rest": s.heroes.filter(func(h: HeroData) -> bool: return h.station == "barracks" and not WoundTag.hurt(h)), "hurt": s.heroes.filter(WoundTag.hurt)}
	_ask.visible = tab == "deeds" or tab == "all" and s.heroes.size() > FEW
	_ask.placeholder_text = "A name, or a deed" if tab == "deeds" else "The cook, the one with the scar"
	heading.text = "Who did what?" if tab == "deeds" else "Who lives here?"
	for t: Array in [["all", "All"], ["soon", "Soon"], ["rest", "Resting"], ["hurt", "Hurt"], ["deeds", "Deeds"]]:
		_tabs.add_child(UiKit.grow(UiKit.tab("%s %d" % [t[1], (sets[t[0]] as Array).size()] if sets.has(t[0]) else str(t[1]), tab == t[0], func() -> void:
			if tab != t[0]:
				_ask.text = ""
			tab = t[0]
			_scroll.scroll_vertical = 0
			_refresh())))
	if tab == "deeds":
		_order.visible = false
		_deeds(s)
		return
	if tab == "soon":
		_compare.visible = false
		_order.visible = false
		_soon(s)
		return
	_order.visible = s.heroes.size() > FEW
	_order.text = ORDERS[order]
	_compare.visible = s.heroes.size() >= 2 and tab != "deeds"
	_compare.text = "Stop comparing" if comparing else "Compare two"
	if comparing:
		body.add_child(UiKit.para("Tap two people.", 15, UiKit.MARK))
	var people: Array = Needs.meant(s, _ask.text) if tab == "all" and _ask.text != "" else sets[tab]
	if _ask.text == "":
		people = sorted(s, people, order)
	for h: HeroData in people:
		body.add_child(_row(h))
	if tab == "all" and _ask.text != "":       # only the answer, and nothing else
		if people.is_empty():
			body.add_child(UiKit.para("Nobody here is like that.", 15, UiKit.SOFT))
		return
	if people.is_empty():
		body.add_child(UiKit.para({"rest": "Nobody is resting. Everyone has something to do.", "hurt": "Nobody is hurt. Keep it that way."}.get(tab, "Nobody lives here yet. The plaza is lit."), 15))
	if tab == "all" and not Burial.listed(s).is_empty():
		var t: Dictionary = Burial.table()["list"]
		body.add_child(UiKit.section(str(t["title"])))
		for f: Dictionary in Burial.listed(s):
			var id: String = f["id"]
			body.add_child(UiKit.para(str(t["row"]).format({"dead": f["name"], "job": str(f.get("profession", "")).to_lower(), "day": int(f["day"])}), 15, UiKit.SOFT))
			body.add_child(UiKit.button(str(t["strike"]), "", func() -> void: GameState.strike_name(id)))
	if tab == "all":
		body.add_child(UiKit.section("Beds", "%d of %d%s" % [s.sleepers(), s.citadel.housing_cap(), ", %d in houses" % (s.heroes.size() - s.sleepers()) if s.heroes.size() > s.sleepers() else ""], UiKit.RED if s.overcrowded() else UiKit.SOFT))
		if not Village.lived_in(s).is_empty():
			body.add_child(UiKit.section(Village.words("page"), "%d in %d %s" % [Village.folk(s), Village.lived_in(s).size(), "house" if Village.lived_in(s).size() == 1 else "houses"], UiKit.SOFT))
			for id: String in Village.lived_in(s):
				var row: Dictionary = Village.line(s, id)
				body.add_child(UiKit.para("%s. %s" % [row["title"], row["text"]], 15, UiKit.SOFT))
		body.add_child(UiKit.section(str(Mastery.data()["text"]["section"])))
		for l: Dictionary in Mastery.lines(s):
			body.add_child(UiKit.para("%s: %s. %s %s" % [l["name"], l["stage"], l["does"], l["out"]], 15, UiKit.SOFT if int(l["level"]) > 0 else UiKit.FAINT))
		for line: String in Mastery.history(s).slice(0, 4):
			body.add_child(UiKit.para(line, 14, UiKit.FAINT))
		if Mastery.lines(s).is_empty():
			body.add_child(UiKit.para(str(Mastery.data()["text"]["none"]), 15, UiKit.FAINT))
		if Onboarding.revealed(s, "market"):
			body.add_child(UiKit.button("To the market", "", func() -> void:
				market_requested.emit()
				close(), "gift"))
		if s.beds_left() > 0:
			body.add_child(UiKit.button("Summon someone", "main" if s.heroes.is_empty() else "", func() -> void:
				summon_requested.emit()
				close(), "summon"))
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = down


## Whoever needs you and whatever runs out, by how long there is. Pressing a person opens their page.
func _soon(s: GameSession) -> void:
	var all: Array[Dictionary] = Needs.list(s)
	for n: Dictionary in all:
		var h: HeroData = s.hero(n["id"])
		var color: Color = UiKit.RED if n["tone"] == "bad" and float(n["hours"]) < Needs.NIGHT else UiKit.SOFT
		if h == null:
			body.add_child(UiKit.pad(UiKit.row([UiKit.grow(UiKit.para(n["text"], 15, color)), UiKit.label(Needs.when(n["hours"]), 13, UiKit.FAINT, "mono")], 8), 6, 6, 6, 6))
			continue
		body.add_child(PersonRow.make(h, h.hero_id == picked, func() -> void:
			picked = h.hero_id
			chosen.emit(h.hero_id)
			_refresh(), "%s: %s" % [Needs.when(n["hours"]), n["text"]], color, true))
	if all.is_empty():
		body.add_child(UiKit.para("Nobody needs you before tomorrow. That happens.", 15, UiKit.SOFT))


## What happened, and who did it. Pressing a line opens the page of the one who did, while they are here.
func _deeds(s: GameSession) -> void:
	if _ask.text == "":
		var ask: HFlowContainer = HFlowContainer.new()
		for q: Array in Tables.table("search")["ask"]:
			ask.add_child(UiKit.tab(str(q[0]), false, func() -> void:
				_ask.text = str(q[1])
				_refresh()))
		body.add_child(ask)
	var found: Array[Dictionary] = Search.find(s, _ask.text)
	for d: Dictionary in found:
		var said: Label = UiKit.para(Deeds.line(d), 15)
		var when: Label = UiKit.label("Day %d" % int(d["day"]), 13, UiKit.FAINT, "mono")
		var doer: HeroData = s.hero(str(d["who"][0])) if not (d["who"] as Array).is_empty() else null
		if doer == null:
			body.add_child(UiKit.pad(UiKit.col([said, when], 0), 6, 4, 6, 4))
			continue
		var line: VBoxContainer = UiKit.col([said, when], 0)
		var b: Button = UiKit.line_button(PersonRow.line(doer, line, Vector2(34, 40)), doer.hero_id == picked, func() -> void:
			picked = doer.hero_id
			chosen.emit(doer.hero_id)
			_refresh(), 66.0)
		body.add_child(b)
	if found.is_empty():
		body.add_child(UiKit.para("Nothing like that has happened." if not Deeds.all(s).is_empty() else "Nothing has happened yet. This fills with what people do for each other, and to each other, in the Tower and at home.", 15, UiKit.SOFT))


## Their page was closed.
func let_go() -> void:
	picked = ""
	if not is_queued_for_deletion():
		_refresh()


## The same people in the order somebody asked for, and by rank where that leaves a tie.
static func sorted(s: GameSession, people: Array, by: String) -> Array:
	var out: Array = people.duplicate()
	var rank: Callable = func(a: HeroData, b: HeroData) -> bool: return a.star_rank * 1000 + a.level > b.star_rank * 1000 + b.level
	out.sort_custom(rank)
	match by:
		"name":
			out.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.given_name().naturalnocasecmp_to(b.given_name()) < 0)
		"new":                                       # they stand in the book in the order they came
			out.sort_custom(func(a: HeroData, b: HeroData) -> bool: return s.heroes.find(a) > s.heroes.find(b))
		"worn":
			var worst: Array[HeroData] = Roster.order(s.heroes)
			out.sort_custom(func(a: HeroData, b: HeroData) -> bool: return worst.find(a) < worst.find(b))
	return out


func _row(h: HeroData) -> Button:
	var hurt: bool = WoundTag.hurt(h)
	var troubled: bool = h.stress >= 65.0 or h.loyalty < 25.0
	var b: Button = PersonRow.make(h, pair.has(h.hero_id) if comparing else h.hero_id == picked, func() -> void:
		if comparing:
			_choose(h.hero_id)
			return
		picked = h.hero_id
		chosen.emit(h.hero_id)
		_refresh(), "Hurt, " + WoundTag.left(h) if hurt else "Lv %d, %s" % [h.level, Psyche.mood(h).to_lower()], UiKit.RED if hurt or troubled else UiKit.SOFT, true)
	if Since.waits(GameState.session, h):
		PersonRow.blot(b)
	return HeldName.on(b, func() -> Control: return HeldName.close_to(GameState.session, h), h.hero_id)


func _choose(id: String) -> void:
	if pair.has(id):
		pair.erase(id)
	else:
		pair.append(id)
	if pair.size() == 2:
		get_parent().add_child(Compare.of(GameState.session.hero(pair[0]), GameState.session.hero(pair[1])))
		comparing = false
		pair.clear()
	_refresh()
