class_name DebriefOverlay extends Sheet
## Five seconds of what mattered: a timeline, who changed, and what came home.

signal done
signal again                             # they want to see it once more
signal onward                            # the squad has gone up to the next floor

const SHOW: Array[String] = ["death", "taken", "vow", "leaves", "pair", "ground", "surprise", "led", "wayback", "pot", "parley", "turn", "twist", "reserve", "spared", "nemesis", "grudge", "boss_knows", "keeper", "left_one", "yield", "left_killed", "structure_down", "boss_kill", "trace", "find", "camp", "last_kill", "chain", "fusion", "awaken", "refusal", "guard", "stair_held", "stair_fell", "sign", "weapon_own", "part", "mended", "scavenge", "throws", "flask", "shatter", "panic", "phase", "ambush_sprung", "ambush", "shop", "evac"]
const MAX_MARKS: int = 7

var report: Dictionary
var picture_folders: Array = HousePicture.places()
var _tall: float = 54.0


static func make(r: Dictionary) -> DebriefOverlay:
	var d: DebriefOverlay = DebriefOverlay.new()
	d.report = r
	return d


func _ready() -> void:
	var word: Dictionary = {"clear": "%s cleared", "evacuated": "Pulled out of %s", "wipe": "%s took them all"}
	var place: String = SideDoors.name_of(int(report["floor"]))
	setup(str(word[report["outcome"]]) % (place if report["outcome"] != "evacuated" else place.replace("The ", "the ")), 1.0, 1.0, false, {"clear": "check", "evacuated": "exit", "wipe": "skull"}[report["outcome"]])
	(title_row.get_child(0) as Control).self_modulate = {"clear": UiKit.GREEN, "evacuated": UiKit.GOLD, "wipe": UiKit.RED}[report["outcome"]]
	head(UiKit.label("%s, %s" % [report["floor_name"] if not SideDoors.is_door(int(report["floor"])) else "Side door", clock(float(report["seconds"]))], 15, UiKit.FAINT), true)
	head(UiKit.button("Feedback", "", func() -> void: add_child(FeedbackBox.sheet())), true)
	if report.has("decided"):
		body.add_child(UiKit.para(str(report["decided"]), 15, UiKit.PAPER))
	_tall = clampf((get_viewport_rect().size.y - 84.0) / 5.0 - 4.0, 50.0, 70.0)
	var people: VBoxContainer = UiKit.col([], 4)
	for r: Dictionary in report.get("rows", []):
		people.add_child(_survivor(r))
	for d: Dictionary in report["dead"]:
		people.add_child(_lost(d))
	for i: int in people.get_child_count():
		UiKit.slide_in(people.get_child(i), Vector2(-18, 0), 0.24, 0.1 + 0.07 * i)
	var on: bool = Trip.offered(GameState.session)
	var go: Button = UiKit.button("Go home", "" if on else "main", _leave, "next")
	go.custom_minimum_size.y = 54
	go.add_theme_font_size_override("font_size", 20)
	var foot: Array = [UiKit.grow(go)]
	if Rewatch.ready(GameState.session):
		var see: Button = UiKit.button("Watch again", "", func() -> void: again.emit(), "again")
		see.custom_minimum_size.y = 54
		if not on:
			foot.push_front(see)
	var right: VBoxContainer = _haul()
	if on and Rewatch.ready(GameState.session):      # the foot has the two ways out
		right.add_child(UiKit.button("Watch again", "", func() -> void: again.emit(), "again"))
	var won: bool = report["outcome"] == "clear" and KeepCard.boss_of(report) != ""
	if won or not (report["dead"] as Array).is_empty():
		var keep: Button = UiKit.button("Keep a picture", "", Callable(), "eye")
		keep.pressed.connect(_keep.bind(keep, won))
		right.add_child(keep)
	if report.get("trace") is Dictionary:       # builds 18 and before could keep a sentence here
		right.add_child(UiKit.section(str(report["trace"]["name"])))
		right.add_child(UiKit.para(str(report["trace"]["text"]), 15, UiKit.PAPER))
		for i: int in 2:                   # what was found stands before what was earned
			right.move_child(right.get_child(-1), 0)
	if report.has("lid"):
		right.add_child(UiKit.section(str(report["lid"]["title"])))
		right.add_child(UiKit.para(("%s\n%s" % [report["lid"]["text"], report["lid"]["after"]]).strip_edges(), 15, UiKit.PAPER))
	if report.has("pot"):
		right.add_child(UiKit.section("In the pot"))
		right.add_child(UiKit.para(str(report["pot"]), 15, UiKit.PAPER))
	for w: Dictionary in report.get("wishes", []):
		right.add_child(UiKit.section(str(w["title"])))
		right.add_child(UiKit.para(str(w["text"]), 15, UiKit.PAPER))
	if report.has("vow"):
		right.add_child(UiKit.section(str(report["vow"]["title"])))
		right.add_child(UiKit.para(str(report["vow"]["text"]), 15, UiKit.PAPER if report["vow"]["kept"] else UiKit.RED))
	if report.has("told"):
		right.add_child(UiKit.section(str(report["told"]["title"])))
		right.add_child(UiKit.para(str(report["told"]["text"]), 15, UiKit.GOLD))
	if report.has("echo"):
		right.add_child(UiKit.section(str(report["echo"]["title"])))
		right.add_child(UiKit.para(str(report["echo"]["text"]), 15, UiKit.GOLD))
	if report.has("wayback"):
		right.add_child(UiKit.section(str(report["wayback"]["title"])))
		right.add_child(UiKit.para(str(report["wayback"]["text"]), 15, UiKit.PAPER))
	if report.has("twist") and str(report["twist"]["text"]) != "":
		right.add_child(UiKit.para(str(report["twist"]["text"]), 15, UiKit.PAPER))
	if report.has("surprise"):
		right.add_child(UiKit.section(str(report["surprise"]["title"])))
		right.add_child(UiKit.para(str(report["surprise"]["text"]), 15, UiKit.PAPER))
	if report.has("worn"):
		right.add_child(UiKit.section(str(report["worn"]["title"])))
		right.add_child(UiKit.para(str(report["worn"]["text"]), 15, UiKit.GOLD))
	if report.has("odd"):
		right.add_child(UiKit.section("Somebody noticed"))
		right.add_child(UiKit.para(str(report["odd"]), 15, UiKit.SOFT))
	if report.has("brought"):
		right.add_child(UiKit.section(str(report["brought"]["title"])))
		right.add_child(UiKit.para(str(report["brought"]["text"]), 15, UiKit.PAPER))
	if report.has("pair"):
		right.add_child(UiKit.section("A move for two"))
		right.add_child(UiKit.para(str(report["pair"]["text"]), 15, UiKit.GOLD))
	for k: String in ["taken", "fetched"]:      # before anything that was earned
		if report.has(k):
			right.add_child(UiKit.section("Not dead" if k == "taken" else "Fetched"))
			right.add_child(UiKit.para(str(report[k]["text"]), 15, UiKit.RED if k == "taken" else UiKit.GREEN))
			for i: int in 2:
				right.move_child(right.get_child(-1), 0)
	if report.has("finds"):
		var off: VBoxContainer = UiKit.col([UiKit.section("Off the way")], 6)
		for f: Dictionary in report["finds"]:
			off.add_child(UiKit.para("%s, found by %s.%s" % [f["name"], f["by"], " %s gold%s." % [UiKit.commas(int(f["gold"])), ", %d scrap" % int(f["scrap"]) if int(f["scrap"]) > 0 else ""] if int(f["gold"]) > 0 else ""], 15, UiKit.PAPER))
		right.add_child(off)
		right.move_child(off, 0)
	if report.has("lore"):                 # what this world gave away comes before what was earned
		var known: VBoxContainer = UiKit.col([UiKit.section("What you found out")], 6)
		for f: Dictionary in report["lore"]:
			known.add_child(UiKit.para(str(f["text"]), 15, {"told": UiKit.SOFT, "lost": UiKit.RED, "errand": UiKit.GOLD, "relic": UiKit.GOLD}.get(f["how"], UiKit.PAPER)))
		right.add_child(known)
		right.move_child(known, 0)
	if report.has("read"):
		right.add_child(UiKit.section(Reading.words("report")))
		for f: Dictionary in (report["read"] as Array).slice(0, 3):
			right.add_child(UiKit.para(str(f["text"]), 15, UiKit.GREEN if f["good"] else UiKit.EMBER))
	_learned(right)
	_mattered(right)
	_missed(right)
	var below: Array = [UiKit.scroll(right)]
	if on:
		go.add_theme_font_size_override("font_size", 17)
		below.append(_onward(foot))       # adds the second button, so before the row is made
	if on and get_viewport_rect().size.x < 900.0:      # side by side the two would take the room of the cards
		for b: Control in foot:
			b.custom_minimum_size.y = 48
		below.append(UiKit.col(foot, 4))
	else:
		below.append(UiKit.row(foot, 8))
	var cols: HBoxContainer = UiKit.row([UiKit.grow(UiKit.scroll(people), 1.9), UiKit.hairline(true), UiKit.grow(UiKit.col(below, 8))], 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)


## The way up: who wants to go home, what it pays, and the button beside "Go home".
func _onward(foot: Array) -> Control:
	var s: GameSession = GameState.session
	var why: String = Trip.problem(s)
	var pct: int = roundi(float(Trip.table()["pay"]) * int(s.trip["count"]) * 100.0)
	var up: Button = UiKit.button(Trip.words("go").format({"floor": int(s.trip["floor"]) + 1}), "main", Callable(), "next")
	up.custom_minimum_size.y = 54
	up.add_theme_font_size_override("font_size", 17)
	up.disabled = why != ""
	up.pressed.connect(func() -> void:
		var r: Dictionary = GameState.go_on()
		if r["ok"]:
			onward.emit()
			close())
	foot.append(UiKit.grow(up))
	var out: VBoxContainer = UiKit.col([], 4)
	var asks: Dictionary = s.trip["asks"]
	if not asks.is_empty():
		out.add_child(UiKit.para(str(asks["line"]), 15, UiKit.EMBER))
	out.add_child(UiKit.para(why if why != "" else Trip.words("terms").format({"pct": pct}), 13, UiKit.RED if why != "" else UiKit.SOFT))
	return out


## One calm step on the way out, when they did something that could have a word.
func _leave() -> void:
	if SalinMoments.offers(GameState.session).is_empty():
		_go_home()
		return
	var ask: NamePage = NamePage.new()
	ask.closed.connect(_go_home)
	add_child(ask)


func _go_home() -> void:
	if Trip.offered(GameState.session):
		GameState.turn_back()
	GameState.clear_report()
	done.emit()
	close()


## The pages for the dead lie over the numbers until the last one is turned.
func say_goodbye() -> void:
	if not (report["dead"] as Array).is_empty():
		add_child(FarewellPage.make(report["dead"]))


static func clock(seconds: float) -> String:
	return "%d:%02d" % [roundi(seconds) / 60, roundi(seconds) % 60]


## What somebody will do differently next time: theirs first, for that is the one to prepare for.
func _learned(into: VBoxContainer) -> void:
	var told: Array = report.get("learned", [])
	if report.has("lost_trace"):         # of a school nobody knows any more, see Origins
		into.add_child(UiKit.section("What they found"))
		into.add_child(UiKit.row([UiKit.glyph("star", 16, UiKit.MARK), UiKit.grow(UiKit.para(str(report["lost_trace"]), 15, UiKit.TEXT))], 7))
	if told.is_empty():
		return
	into.add_child(UiKit.section("What was learned"))
	var left: int = 3
	for kind: String in ["form", "folk", "squad", "dropped", "kept", "trying", "halved"]:
		for l: Dictionary in told:
			if l["kind"] == kind and left > 0:
				left -= 1
				into.add_child(UiKit.row([UiKit.glyph({"folk": "eye", "squad": "chain", "dropped": "again"}.get(kind, "check" if kind == "kept" else "star" if kind == Schools.KIND else "eye"), 16, UiKit.EMBER if kind == "folk" else UiKit.MARK), UiKit.grow(UiKit.para(l["line"], 15, UiKit.TEXT))], 7))


## Warnings that got no answer. Closed until somebody wants to know.
func _missed(into: VBoxContainer) -> void:
	var rows: Array = report.get("missed", [])
	if rows.is_empty():
		return
	var list: VBoxContainer = UiKit.col([], 4)
	list.visible = false
	for row: Dictionary in rows:
		var when: Label = UiKit.label(clock(float(row["at"])), 13, UiKit.FAINT, "mono")
		when.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		list.add_child(UiKit.row([when, UiKit.grow(UiKit.para(str(row["line"]), 13, UiKit.TEXT))], 7))
	var open: Button = UiKit.button("What was missed (%d)" % rows.size(), "", Callable(), "alert")
	open.pressed.connect(func() -> void: list.visible = not list.visible)
	var out: VBoxContainer = UiKit.col([open, list], 6)
	into.add_child(out)
	into.move_child(out, 0)


## The few moments that decided it. The deaths have had their own pages.
func _mattered(into: VBoxContainer) -> void:
	var marks: Array[Dictionary] = pick_marks((report["timeline"] as Array).filter(func(e: Dictionary) -> bool: return e["kind"] != "death")).slice(0, 5)
	if marks.is_empty():
		return
	into.add_child(UiKit.section("What mattered"))
	for e: Dictionary in marks:
		var d: Array = describe(e)
		var said: Label = UiKit.para(d[1], 15, UiKit.TEXT)
		var when: Label = UiKit.label(clock(float(e["at"])), 13, UiKit.FAINT, "mono")
		var sign: TextureRect = UiKit.glyph(d[0], 16, d[2])
		for c: Control in [when, sign]:
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		into.add_child(UiKit.row([sign, UiKit.grow(said), when], 7))


static func pick_marks(timeline: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: String in SHOW:
		for e: Dictionary in timeline:
			if e["kind"] == kind and out.size() < MAX_MARKS:
				var same: bool = false
				for o: Dictionary in out:
					same = same or (o["kind"] == kind and o.get("name", "") == e.get("name", "") and kind in ["panic", "refusal", "guard", "scavenge"])
				if not same:
					out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	return out


static func describe(e: Dictionary) -> Array:
	var who: String = str(e.get("name", ""))
	match e["kind"]:
		"death":
			return ["skull", "%s falls" % who, UiKit.RED]
		"boss_kill":
			return ["crown", "%s ends it" % who, UiKit.GOLD]
		"stair_held":
			return ["door", "The other stair holds", UiKit.GOLD]
		"stair_fell":
			return ["alert", "The other stair falls", UiKit.RED]
		"sign":
			return ["star", "%s: %s" % [who, e["act"]], UiKit.GOLD]
		"weapon_own":
			return ["star", "%s's weapon is theirs now" % who, UiKit.GOLD]
		"last_kill":
			return ["star", "%s, last blow" % who, UiKit.GOLD]
		"guard":
			return ["build", "%s breaks the shield" % who, UiKit.TEXT]
		"fusion", "awaken":
			return ["star", "%s: %s" % [who, e["what"]], UiKit.GOLD]
		"refusal":
			return ["mute", "%s refuses" % who, UiKit.VIOLET]
		"shatter":
			return ["alert", "%s's weapon breaks" % who, UiKit.RED]
		"panic":
			return ["alert", "%s panics" % who, UiKit.VIOLET]
		"phase":
			return ["crown", "%s rages" % str(e.get("name", "The boss")).get_slice(" ", 0), UiKit.RED]
		"boss_asks":
			return ["crown", "Hurt: %s" % str(BossWays.table()["asks"][e["what"]]["met"]), UiKit.GOLD]
		"boss_shut":
			return ["crown", "It closed. Now it is known where", UiKit.GOLD]
		"boss_left":
			return ["exit", "%s went, and let you by" % str(e["name"]), UiKit.GREEN]
		"boss_sign":
			return ["eye", "%s read what lay there" % who, UiKit.MARK]
		"boss_duel":
			return ["crown", "%s stepped forward" % who if e["taken"] else "Nobody took the duel", UiKit.GOLD]
		"boss_duel_over":
			return ["crown", "%s was still standing" % who if e["stood"] else "The duel was lost", UiKit.GREEN if e["stood"] else UiKit.RED]
		"twist":
			return ["next", "What was wrong here: %s" % str(Twists.table()["kinds"][e["what"]]["knows"]), UiKit.GOLD]
		"turn":
			return ["next", str(Turn.table()["kinds"][e["what"]]["mark"]), UiKit.GOLD]
		"reserve":
			return ["person", "%s steps in" % who, UiKit.MARK]
		"spared":
			return ["exit", "One let go" if int(e["n"]) == 1 else "%d let go" % int(e["n"]), UiKit.GREEN]
		"ambush":
			return ["eye", "Ambush" if not e.get("foreseen", false) else "Ambush, seen coming", UiKit.RED if not e.get("foreseen", false) else UiKit.MARK]
		"ambush_sprung":
			return ["eye", "Your ambush", UiKit.MARK]
		"part":
			return ["build", "%s breaks the %s" % [who, str(e["what"]).to_lower()], UiKit.TEXT]
		"nemesis":
			return ["skull", "%s was there, with %s's %s" % [e["name"], e["of"], e["what"]], UiKit.RED]
		"grudge":
			return ["skull", "%s came for %s" % [e["name"], e["with"]], UiKit.EMBER]
		"boss_knows":
			return ["skull", "%s knew %s again" % [e["name"], e["with"]], UiKit.EMBER]
		"rises":
			return ["skull", "%s gets up again" % who, UiKit.EMBER]
		"keeper":
			return ["skull", "%s stood in the way" % e["name"], UiKit.EMBER]
		"left_one":
			return ["person", "%s of %s stood with them" % [e["name"], e["of"]], UiKit.VIOLET]
		"yield":
			return ["person", "%s puts the weapon down in front of %s" % [e["name"], e["with"]], UiKit.GREEN]
		"left_killed":
			return ["skull", "%s kills %s" % [e["with"], e["name"]], UiKit.RED]
		"chain":
			return ["star", "%s and %s: %s" % [e["with"], who, str(e["what"]).to_lower()], UiKit.GOLD]
		"formation":
			return ["plan", "Into a %s" % e["what"] if e["what"] != "loose" else "Spread out", UiKit.MARK]
		"mended":
			return ["build", "%s mends the %s" % [who, e["what"]], UiKit.GREEN]
		"structure_down":
			return ["alert", {"crystal": "The way-stone breaks", "wagon": "The wagon is lost"}.get(e["what"], "A barricade falls"), UiKit.RED if e["what"] != "barricade" else UiKit.SOFT]
		"scavenge":
			return ["again", "%s picks up a %s" % [who, str(e.get("what", "weapon")).to_lower()], UiKit.GOLD]
		"throws":
			return ["again", "%s throws what lies there, for %s" % [who, e["what"]], UiKit.GOLD]
		"flask":
			return ["again", "%s finds a flask in time" % who, UiKit.GREEN]
		"trace":
			return ["eye", "%s finds %s" % [who, e["what"]], UiKit.PAPER]
		"find":
			return ["eye", "%s finds %s" % [who, str(e["what"]).to_lower()], UiKit.GOLD]
		"taken":
			return ["alert", "%s is dragged off by %s" % [who, Tables.a_or_an(str(e["what"]).to_lower())], UiKit.RED]
		"leaves":
			return ["drop", "%s leaves %s" % [who, str(e["what"]).to_lower()], UiKit.PAPER]
		"pair":
			return ["star", "%s and %s: %s" % [e["with"], who, e["what"]], UiKit.GOLD]
		"pot":
			return ["pot", "%s cooks. %s." % [who, e["what"]] if e["what"] != "" else "%s cooks. Nobody has seconds." % who, UiKit.PAPER]
		"surprise", "wayback", "led":
			return ["eye", "%s %s" % [who, e["what"]], UiKit.PAPER]
		"ground":
			return ["flare", "%s %s%s" % [who, e["what"], " on %d of them" % int(e["with"]) if int(e["with"]) > 0 else ""], UiKit.GOLD]
		"parley":
			var did: String = {"pay": "%s pays them off" % who, "scare": "%s scares them off" % who, "talk": "%s talks them round" % who}[e["way"]]
			var tried: String = {"pay": "They will not take %s's money" % who, "scare": "They laugh at %s" % who, "talk": "They will not listen to %s" % who}[e["way"]]
			return ["person", did if e["taken"] else tried, UiKit.GREEN if e["taken"] else UiKit.EMBER]
		"vow":
			return ["person", "%s breaks a vow" % who, UiKit.RED]
		"camp":
			return ["flare", "A fire. %s sits up" % who, UiKit.GOLD]
		"shop":
			return ["drop", "%s dropped in" % str(e["what"]).trim_prefix("Skill book: "), UiKit.MARK]
	return ["exit", "Evacuation called", UiKit.GREEN]


static func timeline_strip(events: Array, seconds: float) -> Control:
	var marks: Array[Dictionary] = []
	for e: Dictionary in pick_marks(events):
		var d: Array = describe(e)
		marks.append({"at": float(e["at"]), "sign": d[0], "text": d[1], "color": d[2]})
	return Timeline.make(marks, seconds)


## Somebody who came home: what it did to them, and what they did, in figures.
func _survivor(r: Dictionary) -> Control:
	var h: HeroData = GameState.session.hero(r["id"])
	var reached: Dictionary = {}          # skill -> highest level this time
	for e: Dictionary in report["timeline"]:
		if e["kind"] == "skill" and e["hero"] == r["id"]:
			reached[e["what"]] = int(e["level"])
	var below: HBoxContainer = UiKit.row([], 10)
	if r["injury"] != "":
		below.add_child(UiKit.label(str(Tables.table("injuries")[r["injury"]]["name"]) + (", and says it is nothing" if h != null and Reading.hides(h) else ""), 15, UiKit.RED))
	if int(r["levels"]) > 0:
		below.add_child(UiKit.label("Level %d" % h.level if h != null else "Level up", 15, UiKit.GREEN))
	var before: int = roundi(float(r["stress_from"]))
	var now: int = roundi(float(r["stress_to"]))
	var rest: String = "Stress %d to %d" % [before, now] if before != now else "Stress still %d" % now
	if not reached.is_empty():                                  # the last one: more do not fit beside a wound
		rest += ", %s %d" % [reached.keys()[-1], reached.values()[-1]]
	below.add_child(UiKit.fit(rest, 15, UiKit.RED if float(r["stress_to"]) > 60.0 else UiKit.SOFT))
	var words: VBoxContainer = UiKit.col([UiKit.named(r["name"], 20), below], -3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var hit: Label = UiKit.label("0", 24, UiKit.TEXT, "mono")
	hit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hit.ready.connect(func() -> void: UiKit.count(hit, 0.0, float(r["damage"]), func(v: float) -> String: return UiKit.commas(roundi(v)), 0.7, 0.4))
	var kills: Label = UiKit.label(did_what(r), 13, UiKit.FAINT)
	kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var did: VBoxContainer = UiKit.col([hit, kills], -6)
	did.alignment = BoxContainer.ALIGNMENT_CENTER
	did.custom_minimum_size.x = 64
	var line: HBoxContainer = UiKit.row([UiKit.grow(words), did], 12)
	if h != null:
		line.add_child(HeroPlate.face(h, Vector2(_tall, _tall)))
		line.move_child(line.get_child(-1), 0)
	line.custom_minimum_size.y = _tall
	return line


## One or two people do not stretch across the page: a short row keeps the width of its cards.
static func keep_width(people: HBoxContainer) -> void:
	while people.get_child_count() < 3:
		people.add_child(UiKit.grow(Control.new()))


## Kills, or for somebody who did more for the others than that: how much of it they carried.
static func did_what(r: Dictionary) -> String:
	if int(r.get("helped", 0)) > float(r["damage"]) * 0.4:
		return "helped %s" % UiKit.commas(int(r["helped"]))
	return "1 kill" if int(r["kills"]) == 1 else "%d kills" % int(r["kills"])


## The card both kinds of fight end with: picture, name, and the damage counted up.
static func tally(h: HeroData, r: Dictionary, below: Control, dark: bool = false) -> Control:
	var hit: Label = UiKit.label("0", 24, UiKit.TEXT if not dark else UiKit.FAINT, "mono")
	hit.ready.connect(func() -> void: UiKit.count(hit, 0.0, float(r["damage"]), func(v: float) -> String: return str(roundi(v)), 0.7, 0.5))
	var kills: String = did_what(r)
	var words: VBoxContainer = UiKit.col([UiKit.named(r["name"], 17), UiKit.row([hit, UiKit.fit("dmg", 13, UiKit.FAINT)], 4), UiKit.fit(kills, 13, UiKit.SOFT)], -6)
	var plate: Control = HeroPlate.of(h.visual, h.star_rank, h, Vector2(64, 96), words, dark) if h != null else words
	if h != null:
		(plate as HeroPlate).upright = true
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return UiKit.col([plate, below], 5)


## The dead are the paper on the page.
## Of the boss when one fell, otherwise one of everybody who did not come home.
func _keep(b: Button, won: bool) -> void:
	b.disabled = true
	var s: GameSession = GameState.session
	var path: String = ""
	if won:
		path = await KeepCard.take(self, KeepCard.of_the_won(s, report), HousePicture.file_name(s) + "-won", picture_folders)
	else:
		for d: Dictionary in report["dead"]:
			path = await KeepCard.take(self, KeepCard.of_the_dead(s, d), HousePicture.file_name(s) + "-in-memory", picture_folders)
	if is_inside_tree():
		b.text = "No room on the disk" if path == "" else "Kept in Pictures" if not path.begins_with("user://") else "Kept"


func _lost(d: Dictionary) -> Control:
	var face: Portrait = Portrait.make(d["visual"], int(d.get("star", 1)), false, 1, true)
	face.on_paper = true
	face.custom_minimum_size = Vector2(_tall, _tall)
	var how: String = str(GameState.session.memorial.of(str(d["id"])).get("how", ""))
	var words: VBoxContainer = UiKit.col([UiKit.named(str(d["name"]), 20, UiKit.SEPIA), UiKit.fit(how if how != "" else str(d["killer"]), 15, Color("6b5548"))], -3)
	var why: String = ("%s %s" % [d.get("hit", ""), d.get("save", "")]).strip_edges()     # a report from before has neither
	if why != "":
		words.remove_child(words.get_child(1))             # the same thing, said better
		words.add_child(UiKit.para(why, 13, UiKit.SEPIA))
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var card: PanelContainer = UiKit.card(UiKit.row([face, UiKit.grow(words)], 12), UiKit.PAPER, UiKit.PAPER, 0.0)
	card.custom_minimum_size.y = _tall
	return card


static func _line(sign: String, text: String, color: Color) -> Control:
	var g: TextureRect = UiKit.glyph(sign, 14, color)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var l: Label = UiKit.label(text, 13, color)         # wraps: who killed them does not fit beside the other four
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UiKit.row([g, l], 5)


func _haul() -> VBoxContainer:
	var c: VBoxContainer = UiKit.col([UiKit.section("Brought back", "%d%% pay" % int(report["pay"]) if int(report.get("pay", 100)) < 100 else "")], 5)
	if report.has("mission_line"):
		c.add_child(UiKit.para(report["mission_line"], 15, UiKit.TEXT if report["held"] else UiKit.RED))
		if report.has("freed"):
			c.add_child(UiKit.para(report["freed"], 15, UiKit.GOLD))
	for l: String in report.get("brought", []):
		c.add_child(UiKit.para(l, 15, UiKit.GOLD))
	if report.has("trip"):
		c.add_child(UiKit.para(Trip.words("paid").format(report["trip"]), 15, UiKit.GOLD))
	# what belonged to somebody comes before what was paid
	if report.has("found"):
		c.add_child(UiKit.para(report["found"]["line"], 15, UiKit.PAPER))
	for w: Dictionary in report["relics"]:
		c.add_child(UiKit.para("%s's %s" % [str(w["owner"]).get_slice(" ", 0), w["name"]], 15, UiKit.GOLD))
	var g: Dictionary = report["gains"]
	for p: Array in [["gold", "Gold", "gold"], ["gems", "Gems", "gem"], ["stones", "Stones", "stone"], ["scrap", "Scrap", "scrap"], ["rations", "Rations", "ration"],
			["fire", "Fire", "fire"], ["water", "Water", "water"], ["wind", "Wind", "wind"], ["healing_potion", "Healing potion", "potion_red"], ["calming_potion", "Calming potion", "potion_blue"]]:
		if int(g.get(p[0], 0)) > 0:
			c.add_child(_gain(UiKit.icon(p[2], 18), p[1], int(g[p[0]])))
	if int(report.get("renown", 0)) > 0:
		c.add_child(_gain(UiKit.glyph("rank", 18, UiKit.GOLD), "Renown", int(report["renown"])))
		for r: Dictionary in GameState.session.rankings():
			if r["you"]:
				c.add_child(UiKit.label("Rank %d of all Masters" % int(r["rank"]), 13, UiKit.FAINT))
	if g.is_empty() and report["relics"].is_empty() and int(report.get("renown", 0)) <= 0:
		c.add_child(UiKit.para("Nothing.", 15, UiKit.FAINT))
	return c


static func _gain(picture: Control, name_of: String, n: int) -> Control:
	var l: Label = UiKit.label("", 20, UiKit.TEXT, "mono")
	l.ready.connect(func() -> void: UiKit.count(l, 0.0, float(n), func(v: float) -> String: return "+" + UiKit.commas(roundi(v)), 0.7, 0.6))
	return UiKit.row([picture, UiKit.label(name_of, 15, UiKit.SOFT), UiKit.spacer(), l], 8)
