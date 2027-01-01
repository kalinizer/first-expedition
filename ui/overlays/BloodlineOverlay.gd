class_name BloodlineOverlay extends Sheet
## The Bloodline Altar. Somebody can wait on the steps, which only hurts, or go down to have something cut into them, which can
## kill. Every number on this page is the one that is rolled against, see AltarDescent.

var picked: String = ""
var _depth: String = ""                # the page of one way down is open
var _cols: HBoxContainer


func _ready() -> void:
	setup("Whose blood changes?", 1.0, 1.0, true, "eye")
	_cols = UiKit.row([], 24)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_show()


func _show() -> void:
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	if s.heroes.is_empty():
		_cols.add_child(UiKit.para("There is nobody to send.", 15, UiKit.FAINT))
		return
	if s.hero(picked) == null:
		var free: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool: return not h.engraving_awake)
		picked = (free[0] if not free.is_empty() else s.heroes[0]).hero_id
	var h: HeroData = s.hero(picked)
	if _depth != "":
		_ask(s, h)
		return
	var list: VBoxContainer = UiKit.col([], 0)
	for o: HeroData in s.heroes:
		list.add_child(PersonRow.make(o, o == h, func() -> void:
			picked = o.hero_id
			_show(), "Awake already" if o.engraving_awake else Psyche.mood(o), UiKit.GOLD if o.engraving_awake else UiKit.FAINT))
	_cols.add_child(UiKit.grow(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)), 0.75))
	_cols.add_child(UiKit.grow(UiKit.scroll(UiKit.pad(_ways(s, h), 0, 0, 8, 8))))


## The three ways, or what they have already.
func _ways(s: GameSession, h: HeroData) -> Control:
	var c: VBoxContainer = UiKit.col([UiKit.fit(h.hero_name, 24, UiKit.TEXT, "title")], 10)
	if h.engraving_awake:
		c.add_child(HeroDossierPanel.engraving(h))
		c.add_child(UiKit.para("There is only room for one.", 15, UiKit.FAINT))
		return c
	var steps: String = s._ruin_problem("bloodline_altar", h)
	c.add_child(_way("Wait on the steps", "If something sleeps in them, it may wake, and more easily every time.", "Nobody dies of it. More stress, a little less sanity.", UiKit.SOFT,
		steps, "Send them to the steps", "", func() -> void: _done(GameState.use_ruin("bloodline_altar", h.hero_id))))
	for d: Dictionary in AltarDescent.rules()["depths"]:
		var o: Dictionary = AltarDescent.odds(h, d["id"])
		c.add_child(_way(d["name"], "%s Something is cut into them, asleep or not. %s." % [d["text"], _grades(d)],
			"%d in 100 die. %d in 100 come back with one." % [o["dead"], o["gets"]], UiKit.RED,
			s.seek_problem(h.hero_id, d["id"]), "Ask %s" % h.given_name(), "danger", func() -> void:
				_depth = d["id"]
				_show()))
	return c


func _way(title: String, what: String, risk: String, tint: Color, why_not: String, press: String, kind: String, on_press: Callable) -> Control:
	var go: Button = UiKit.button(press, kind, on_press)
	go.disabled = why_not != ""
	var c: VBoxContainer = UiKit.col([UiKit.section(title), UiKit.para(what, 15), UiKit.para(risk, 15, tint.lerp(UiKit.TEXT, 0.35))], 4)
	if why_not != "":
		c.add_child(UiKit.para(why_not if why_not.ends_with(".") else why_not + ".", 15, UiKit.FAINT))
	c.add_child(go)
	return c


static func _grades(d: Dictionary) -> String:
	var out: Array[String] = []
	for g: String in d["grades"]:
		out.append("grade %s, %d in 100" % [g, int(d["grades"][g])])
	return "Of those cut there: " + "; ".join(out)


## Before anybody goes: what may happen, what it does to them, who minds.
func _ask(s: GameSession, h: HeroData) -> void:
	var d: Dictionary = AltarDescent.depth(_depth)
	var o: Dictionary = AltarDescent.odds(h, _depth)
	var name_of: String = h.given_name()
	var left: VBoxContainer = UiKit.col([UiKit.fit("%s: %s" % [name_of, str(d["name"]).to_lower()], 24, UiKit.TEXT, "title"), UiKit.para(AltarDescent.consent(h), 15, UiKit.TEXT),
		UiKit.row([UiKit.grow(UiKit.figure("Dies", "%d%%" % o["dead"], 30, UiKit.RED)), UiKit.grow(UiKit.figure("Gets one", "%d%%" % o["gets"], 30, UiKit.GOLD)), UiKit.grow(UiKit.figure("Nothing", "%d%%" % o["nothing"], 30, UiKit.SOFT))], 10)], 9)
	left.add_child(UiKit.para("Dead is dead: %s does not come back. Their weapon goes on the rack with their name." % name_of, 15, UiKit.RED.lerp(UiKit.TEXT, 0.4)))
	var friend: HeroData = AltarDescent.objector(s, h)
	if friend != null:
		left.add_child(UiKit.row([UiKit.glyph("chain", 18, UiKit.GOLD), UiKit.para(AltarDescent.plea(h, friend), 15, UiKit.GOLD)], 8))
		left.add_child(UiKit.para("If you go on, %s trusts you less. If %s dies, much less." % [friend.given_name(), name_of], 15))
	left.add_child(UiKit.para("If they come back, with or without: about +%d stress, -%d sanity, +%d fatigue. What is cut into them stays for life." % [int(d["stress"]), int(d["sanity"]), int(d["fatigue"])], 15))
	var worse: Array[String] = AltarDescent.weighs(h)
	if not worse.is_empty():
		left.add_child(UiKit.para("Makes it worse today: %s." % ", ".join(worse), 15, UiKit.GOLD))
	var go: Button = UiKit.button("Send %s down" % name_of, "danger", func() -> void: _done(GameState.seek_engraving(h.hero_id, _depth)))
	var no: Button = UiKit.button("Not today", "main", func() -> void:
		_depth = ""
		_show())
	var right: VBoxContainer = UiKit.col([UiKit.section("Most likely for %s" % name_of)], 10)
	var chances: Dictionary = EngravingData.chances(h, d["grades"])
	var order: Array = chances.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return chances[a] > chances[b] if chances[a] != chances[b] else a < b)
	for e: String in order.slice(0, 4):
		right.add_child(HeroDossierPanel.engraving_lines(EngravingData.find(e), "%d%%" % roundi(float(chances[e]) * 100.0)))
	right.add_child(UiKit.para("%d others are possible. Shares are of those who get one. If something as strong or stronger already sleeps in them, that one wakes instead." % (order.size() - 4), 15, UiKit.FAINT))
	_cols.add_child(UiKit.grow(UiKit.col([UiKit.scroll(UiKit.pad(left, 0, 0, 8, 0)), UiKit.row([UiKit.grow(no), UiKit.grow(go)], 10)], 8)))
	_cols.add_child(UiKit.grow(UiKit.scroll(UiKit.pad(right, 0, 0, 8, 0))))


func _done(r: Dictionary) -> void:
	UiKit.clear(_cols)
	if not r["ok"]:
		_cols.add_child(UiKit.para(str(r["reason"]) + ".", 17, UiKit.RED))
		return
	var h: HeroData = GameState.session.hero(picked)          # null when they died down there
	var c: VBoxContainer = UiKit.col([], 9)
	match r["result"]:
		"awake":
			Sound.play("chime")
			var e: EngravingData = EngravingData.find(h.dormant_engraving)
			c.add_child(UiKit.fit("%s is awake" % e.display_name, 40, UiKit.GOLD, "title"))
			c.add_child(UiKit.para("%s came back up the steps with it burning on their arm." % h.given_name(), 15))
			c.add_child(HeroDossierPanel.engraving_lines(e))
		"stirred":
			Sound.play("synth", -6.0)
			c.add_child(UiKit.label("It moved", 40, UiKit.VIOLET, "title"))
			c.add_child(UiKit.para("There is something in %s. It opened one eye and went back to sleep. Next time it will sleep lighter." % h.given_name(), 15))
		"dead":
			Sound.hush()
			c.add_child(UiKit.label("Nobody came back up", 40, UiKit.TEXT, "title"))
			c.add_child(UiKit.para(r["line"], 17))
			c.add_child(UiKit.para("The name is in the Archive." if r["friend"] == "" else "The name is in the Archive. %s has not said a word to you." % r["friend"], 15))
		_:
			c.add_child(UiKit.label("Nothing", 40, UiKit.SOFT, "title"))
			c.add_child(UiKit.para("The altar stayed dark. %s is exactly who they seem to be, and has decided to be proud of it." % h.given_name() if _depth == "" else
				"%s came back up alone and empty-handed. It cost them all the same." % h.given_name(), 15))
	c.add_child(UiKit.row([UiKit.button("Go back", "main", close, "back")]))
	if h != null:
		_cols.add_child(UiKit.grow(HeroPlate.make(h, Vector2(200, 200), UiKit.label(h.hero_name, 24, UiKit.TEXT, "title")), 0.8))
	_cols.add_child(UiKit.grow(UiKit.scroll(c)))
