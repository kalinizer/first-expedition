class_name DebriefOverlay extends Sheet
## Five seconds of what mattered: a timeline, who changed, and what came home.

signal done

const SHOW: Array[String] = ["death", "boss_kill", "last_kill", "fusion", "awaken", "refusal", "guard", "part", "scavenge", "shatter", "panic", "phase", "ambush_sprung", "ambush", "shop", "evac"]
const MAX_MARKS: int = 7

var report: Dictionary


static func make(r: Dictionary) -> DebriefOverlay:
	var d: DebriefOverlay = DebriefOverlay.new()
	d.report = r
	return d


func _ready() -> void:
	var head: Dictionary = {"clear": "Floor %d cleared" % int(report["floor"]), "evacuated": "Pulled out of Floor %d" % int(report["floor"]), "wipe": "Floor %d took them all" % int(report["floor"])}
	setup(head[report["outcome"]], 0.94, 0.94, false)
	title_row.add_child(UiKit.label("%s in %d s" % [report["floor_name"], roundi(float(report["seconds"]))], 15, UiKit.FAINT))
	body.add_child(timeline_strip(report["timeline"]))
	var cols: HBoxContainer = UiKit.row([], 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var people: VBoxContainer = UiKit.col([], 5)
	for d: Dictionary in report["dead"]:
		people.add_child(UiKit.row([Portrait.make(d["visual"], 1, false, 1, true, true), UiKit.para("%s is dead. Killed by %s." % [d["name"], d["killer"]], 15, UiKit.RED)], 8))
	for r: Dictionary in report.get("rows", []):
		people.add_child(_row(r))
	cols.add_child(UiKit.grow(UiKit.scroll(people), 1.7))
	cols.add_child(UiKit.grow(_haul()))
	body.add_child(cols)
	body.add_child(UiKit.button("Go home", "main", func() -> void:
		GameState.clear_report()
		done.emit()
		close()))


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
	match e["kind"]:
		"death":
			return ["skull", "%s falls" % e["name"], UiKit.RED]
		"boss_kill":
			return ["crown", "%s ends it" % e["name"], UiKit.GOLD]
		"last_kill":
			return ["star", "%s lands the last blow" % e["name"], UiKit.GOLD]
		"guard":
			return ["hammer", "%s breaks the shield" % e["name"], UiKit.TEXT]
		"fusion", "awaken":
			return ["star", "%s: %s" % [e["name"], e["what"]], UiKit.GOLD]
		"refusal":
			return ["lock", "%s refuses" % e["name"], UiKit.VIOLET]
		"shatter":
			return ["scrap", "%s's weapon breaks" % e["name"], UiKit.RED]
		"panic":
			return ["eye", "%s panics" % e["name"], UiKit.VIOLET]
		"phase":
			return ["crown", "%s rages" % str(e.get("name", "The boss")).get_slice(" ", 0), UiKit.RED]
		"ambush":
			return ["eye", "Ambush" if not e.get("foreseen", false) else "Ambush, seen coming", UiKit.RED if not e.get("foreseen", false) else UiKit.CYAN]
		"ambush_sprung":
			return ["eye", "Your ambush is sprung", UiKit.CYAN]
		"part":
			return ["hammer", "%s breaks the %s" % [e["name"], str(e["what"]).to_lower()], UiKit.TEXT]
		"scavenge":
			return ["scrap", "%s fights on with a %s" % [e["name"], str(e.get("what", "picked-up weapon")).to_lower()], UiKit.GOLD]
		"shop":
			return ["gem", "%s dropped in" % str(e["what"]).trim_prefix("Skill book: "), UiKit.CYAN]
	return ["portal", "Evacuation called", UiKit.GREEN]


static func timeline_strip(events: Array) -> Control:
	var marks: Array[Dictionary] = pick_marks(events)
	var line: HBoxContainer = UiKit.row([], 6)
	for i: int in marks.size():
		var d: Array = describe(marks[i])
		var c: Control = UiKit.grow(UiKit.card(UiKit.col([UiKit.row([UiKit.icon(d[0], 18), UiKit.label("%d s" % roundi(float(marks[i]["at"])), 13, UiKit.FAINT, "mono")], 6), UiKit.para(d[1], 14, d[2])], 3), UiKit.SLATE, UiKit.LINE, 8.0))
		line.add_child(c)
		c.modulate.a = 0.0
		c.ready.connect(func() -> void: c.create_tween().tween_property(c, "modulate:a", 1.0, 0.25).set_delay(0.3 + i * 0.45))
	if marks.is_empty():
		line.add_child(UiKit.para("Quiet, start to finish.", 15, UiKit.FAINT))
	return line


func _row(r: Dictionary) -> Control:
	var h: HeroData = GameState.session.hero(r["id"])
	var bits: Array[String] = ["%d damage" % int(r["damage"]), "%d kills" % int(r["kills"]) if int(r["kills"]) != 1 else "1 kill"]
	if int(r["levels"]) > 0:
		bits.append("level %d" % h.level if h != null else "level up")
	var reached: Dictionary = {}          # skill -> highest level this time
	for e: Dictionary in report["timeline"]:
		if e["kind"] == "skill" and e["hero"] == r["id"]:
			reached[e["what"]] = int(e["level"])
	var skills: Array[String] = []
	for name_of: String in reached:
		skills.append("%s %d" % [name_of, reached[name_of]])
	var c: VBoxContainer = UiKit.col([UiKit.row([UiKit.label(r["name"], 16, UiKit.TEXT, "strong"), UiKit.label(", ".join(bits), 14, UiKit.SOFT), UiKit.spacer(),
		UiKit.label("stress %d to %d" % [roundi(float(r["stress_from"])), roundi(float(r["stress_to"]))], 13, UiKit.RED if float(r["stress_to"]) > 60.0 else UiKit.FAINT, "mono")], 8)], 1)
	if not skills.is_empty():
		c.add_child(UiKit.para("Learned: " + ", ".join(skills.slice(-3)), 13, UiKit.CYAN))
	if r["injury"] != "":
		c.add_child(UiKit.para("Injured: %s" % Tables.table("injuries")[r["injury"]]["name"], 13, UiKit.RED))
	return UiKit.card(c, UiKit.SLATE, UiKit.LINE, 8.0)


func _haul() -> Control:
	var c: VBoxContainer = UiKit.col([UiKit.label("Brought back", 16, UiKit.SOFT, "strong")], 6)
	var g: Dictionary = report["gains"]
	for p: Array in [["gold", "Gold"], ["gems", "Gems"], ["stones", "Attribute Stones"], ["scrap", "Scrap"], ["rations", "Rations"]]:
		if int(g.get(p[0], 0)) > 0:
			c.add_child(UiKit.row([UiKit.icon({"gold": "gold", "gems": "gem", "stones": "stone", "scrap": "scrap", "rations": "ration"}[p[0]], 18), UiKit.label(p[1], 15, UiKit.SOFT), UiKit.spacer(), UiKit.label("+%s" % UiKit.commas(int(g[p[0]])), 15, UiKit.TEXT, "mono")]))
	for w: Dictionary in report["relics"]:
		c.add_child(UiKit.para("%s's %s" % [str(w["owner"]).get_slice(" ", 0), w["name"]], 15, UiKit.GOLD))
	if int(report.get("renown", 0)) > 0:
		var place: Dictionary = {}
		for r: Dictionary in GameState.session.rankings():
			if r["you"]:
				place = r
		c.add_child(UiKit.row([UiKit.icon("crown", 18), UiKit.label("Renown", 15, UiKit.SOFT), UiKit.spacer(), UiKit.label("+%d" % int(report["renown"]), 15, UiKit.TEXT, "mono")]))
		if not place.is_empty():
			c.add_child(UiKit.para("Rank %d of all Masters" % int(place["rank"]), 13, UiKit.FAINT))
	if g.is_empty() and report["relics"].is_empty():
		c.add_child(UiKit.para("Nothing.", 15, UiKit.FAINT))
	return UiKit.card(c, UiKit.SLATE)
