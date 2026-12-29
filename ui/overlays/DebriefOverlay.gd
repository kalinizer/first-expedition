class_name DebriefOverlay extends Sheet
## Five seconds of what mattered: a timeline, who changed, and what came home.

signal done

const SHOW: Array[String] = ["death", "structure_down", "boss_kill", "last_kill", "fusion", "awaken", "refusal", "guard", "part", "mended", "scavenge", "shatter", "panic", "phase", "ambush_sprung", "ambush", "shop", "evac"]
const MAX_MARKS: int = 7

var report: Dictionary


static func make(r: Dictionary) -> DebriefOverlay:
	var d: DebriefOverlay = DebriefOverlay.new()
	d.report = r
	return d


func _ready() -> void:
	var word: Dictionary = {"clear": "Floor %d cleared" % int(report["floor"]), "evacuated": "Pulled out of Floor %d" % int(report["floor"]), "wipe": "Floor %d took them all" % int(report["floor"])}
	setup(word[report["outcome"]], 1.0, 1.0, false, {"clear": "check", "evacuated": "exit", "wipe": "skull"}[report["outcome"]])
	(title_row.get_child(0) as Control).self_modulate = {"clear": UiKit.GREEN, "evacuated": UiKit.GOLD, "wipe": UiKit.RED}[report["outcome"]]
	head(UiKit.label("%s, %d s" % [report["floor_name"], roundi(float(report["seconds"]))], 15, UiKit.FAINT), true)
	body.add_child(timeline_strip(report["timeline"], float(report["seconds"])))
	var cols: HBoxContainer = UiKit.row([], 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var people: HBoxContainer = UiKit.row([], 6)
	people.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for r: Dictionary in report.get("rows", []):
		people.add_child(UiKit.grow(_survivor(r)))
	for d: Dictionary in report["dead"]:
		people.add_child(UiKit.grow(_lost(d)))
	keep_width(people)
	for i: int in people.get_child_count():
		UiKit.slide_in(people.get_child(i), Vector2(0, 26), 0.26, 0.12 + 0.09 * i)
	cols.add_child(UiKit.grow(people, 3.2))
	cols.add_child(UiKit.hairline(true))
	var go: Button = UiKit.button("Go home", "main", func() -> void:
		GameState.clear_report()
		done.emit()
		close(), "next")
	go.custom_minimum_size.y = 58
	go.add_theme_font_size_override("font_size", 20)
	cols.add_child(UiKit.grow(UiKit.col([UiKit.scroll(_haul()), go], 8)))
	body.add_child(cols)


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
		"ambush":
			return ["eye", "Ambush" if not e.get("foreseen", false) else "Ambush, seen coming", UiKit.RED if not e.get("foreseen", false) else UiKit.MARK]
		"ambush_sprung":
			return ["eye", "Your ambush", UiKit.MARK]
		"part":
			return ["build", "%s breaks the %s" % [who, str(e["what"]).to_lower()], UiKit.TEXT]
		"mended":
			return ["build", "%s mends the %s" % [who, e["what"]], UiKit.GREEN]
		"structure_down":
			return ["alert", {"crystal": "The way-stone breaks", "wagon": "The wagon is lost"}.get(e["what"], "A barricade falls"), UiKit.RED if e["what"] != "barricade" else UiKit.SOFT]
		"scavenge":
			return ["again", "%s picks up a %s" % [who, str(e.get("what", "weapon")).to_lower()], UiKit.GOLD]
		"shop":
			return ["drop", "%s dropped in" % str(e["what"]).trim_prefix("Skill book: "), UiKit.MARK]
	return ["exit", "Evacuation called", UiKit.GREEN]


static func timeline_strip(events: Array, seconds: float) -> Control:
	var marks: Array[Dictionary] = []
	for e: Dictionary in pick_marks(events):
		var d: Array = describe(e)
		marks.append({"at": float(e["at"]), "sign": d[0], "text": d[1], "color": d[2]})
	return Timeline.make(marks, seconds)


## Somebody who came home: what they did, large, and what it did to them, below.
func _survivor(r: Dictionary) -> Control:
	var h: HeroData = GameState.session.hero(r["id"])
	var reached: Dictionary = {}          # skill -> highest level this time
	for e: Dictionary in report["timeline"]:
		if e["kind"] == "skill" and e["hero"] == r["id"]:
			reached[e["what"]] = int(e["level"])
	var learned: Array[String] = []
	for name_of: String in reached:
		learned.append("%s %d" % [name_of, reached[name_of]])
	var c: VBoxContainer = UiKit.col([], -2)
	if r["injury"] != "":
		c.add_child(_line("cross", str(Tables.table("injuries")[r["injury"]]["name"]), UiKit.RED))
	if int(r["levels"]) > 0:
		c.add_child(_line("up", "Level %d" % h.level if h != null else "Level up", UiKit.GREEN))
	for l: String in learned.slice(-1):
		c.add_child(_line("star", l, UiKit.MARK))
	var before: int = roundi(float(r["stress_from"]))
	var now: int = roundi(float(r["stress_to"]))
	c.add_child(_line("alert", "Stress %d to %d" % [before, now] if before != now else "Stress still %d" % now, UiKit.RED if float(r["stress_to"]) > 60.0 else UiKit.FAINT))
	return tally(h, r, c)


## One or two people do not stretch across the page: a short row keeps the width of its cards.
static func keep_width(people: HBoxContainer) -> void:
	while people.get_child_count() < 3:
		people.add_child(UiKit.grow(Control.new()))


## The card both kinds of fight end with: picture, name, and the damage counted up.
static func tally(h: HeroData, r: Dictionary, below: Control, dark: bool = false) -> Control:
	var hit: Label = UiKit.label("0", 24, UiKit.TEXT if not dark else UiKit.FAINT, "mono")
	hit.ready.connect(func() -> void: UiKit.count(hit, 0.0, float(r["damage"]), func(v: float) -> String: return str(roundi(v)), 0.7, 0.5))
	var kills: String = "1 kill" if int(r["kills"]) == 1 else "%d kills" % int(r["kills"])
	var words: VBoxContainer = UiKit.col([UiKit.named(r["name"], 17), UiKit.row([hit, UiKit.fit("dmg", 13, UiKit.FAINT)], 4), UiKit.fit(kills, 13, UiKit.SOFT)], -6)
	var plate: Control = HeroPlate.of(h.visual, h.star_rank, h, Vector2(64, 96), words, dark) if h != null else words
	if h != null:
		(plate as HeroPlate).upright = true
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return UiKit.col([plate, below], 5)


func _lost(d: Dictionary) -> Control:
	var full: PackedStringArray = str(d["name"]).split(" ", false, 1)     # the whole name, on two lines: never cut on this card
	var words: VBoxContainer = UiKit.col([UiKit.named(full[0], 17, UiKit.FAINT)], -5)
	if full.size() > 1:
		words.add_child(UiKit.named(full[1], 15, UiKit.FAINT, 11))
	words.add_child(UiKit.fit("Dead", 24, UiKit.RED, "title"))
	var plate: HeroPlate = HeroPlate.of(d["visual"], int(d.get("star", 1)), null, Vector2(64, 96), words, true)
	plate.upright = true
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var c: VBoxContainer = UiKit.col([plate, _line("skull", str(d["killer"]), UiKit.RED)], 5)
	var said: String = str(GameState.session.memorial.of(str(d["id"])).get("last_words", ""))
	if said != "":                  # the last thing anybody heard, before the numbers take over
		var words_said: Label = UiKit.para("\u201c%s\u201d" % said, 13, UiKit.TEXT)
		words_said.max_lines_visible = 3
		words_said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.add_child(words_said)
	return c


static func _line(sign: String, text: String, color: Color) -> Control:
	var g: TextureRect = UiKit.glyph(sign, 14, color)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var l: Label = UiKit.label(text, 13, color)         # wraps: who killed them does not fit beside the other four
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UiKit.row([g, l], 5)


func _haul() -> Control:
	var c: VBoxContainer = UiKit.col([UiKit.section("Brought back", "%d%% pay" % int(report["pay"]) if int(report.get("pay", 100)) < 100 else "")], 5)
	if report.has("mission_line"):
		c.add_child(UiKit.para(report["mission_line"], 15, UiKit.TEXT if report["held"] else UiKit.RED))
	# what belonged to somebody comes before what was paid
	for w: Dictionary in report["relics"]:
		c.add_child(UiKit.para("%s's %s" % [str(w["owner"]).get_slice(" ", 0), w["name"]], 15, UiKit.GOLD))
	var g: Dictionary = report["gains"]
	for p: Array in [["gold", "Gold", "gold"], ["gems", "Gems", "gem"], ["stones", "Stones", "stone"], ["scrap", "Scrap", "scrap"], ["rations", "Rations", "ration"]]:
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
