class_name BloodlineOverlay extends Sheet
## The Bloodline Altar. One person goes down, and it hurts whether or not anything answers.

var _cols: HBoxContainer


func _ready() -> void:
	setup("Bloodline Altar", 1.0, 1.0, true, "eye")
	_cols = UiKit.row([], 24)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	var s: GameSession = GameState.session
	var list: VBoxContainer = UiKit.col([], 0)
	for h: HeroData in s.heroes:
		var b: Button = PersonRow.make(h, false, _go.bind(h.hero_id), "Awake already" if h.engraving_awake else Psyche.mood(h), UiKit.GOLD if h.engraving_awake else UiKit.FAINT)
		b.disabled = h.engraving_awake
		list.add_child(b)
	var why: VBoxContainer = UiKit.col([RuinView.make("bloodline_altar", 1.0, true), UiKit.label("Send one person down", 24, UiKit.TEXT, "title"), UiKit.para("The stones hum louder for some than for others. If something is asleep in them, it may wake, and it wakes more easily every time.", 15),
		UiKit.row([UiKit.glyph("alert", 18, UiKit.RED), UiKit.para("Stress goes up a good deal and sanity down a little", 15, UiKit.RED)], 8)], 10)
	_cols.add_child(UiKit.grow(why))
	_cols.add_child(UiKit.grow(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0))))


func _go(id: String) -> void:
	var r: Dictionary = GameState.use_ruin("bloodline_altar", id)
	UiKit.clear(_cols)
	if not r["ok"]:
		_cols.add_child(UiKit.para(str(r["reason"]) + ".", 17, UiKit.RED))
		return
	var h: HeroData = GameState.session.hero(id)
	var c: VBoxContainer = UiKit.col([], 9)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	match r["result"]:
		"awake":
			Sound.play("chime")
			var e: EngravingData = EngravingData.find(h.dormant_engraving)
			c.add_child(UiKit.label("%s is awake" % e.display_name, 40, UiKit.GOLD, "title"))
			c.add_child(UiKit.para("%s Grade %s. %s came back up the steps with it burning on their arm." % [e.text, e.grade, h.given_name()], 15))
		"stirred":
			Sound.play("synth", -6.0)
			c.add_child(UiKit.label("It moved", 40, UiKit.VIOLET, "title"))
			c.add_child(UiKit.para("There is something in %s. It opened one eye and went back to sleep. Next time it will sleep lighter." % h.given_name(), 15))
		_:
			c.add_child(UiKit.label("Nothing", 40, UiKit.SOFT, "title"))
			c.add_child(UiKit.para("The altar stayed dark. %s is exactly who they seem to be, and has decided to be proud of it." % h.given_name(), 15))
	c.add_child(UiKit.row([UiKit.button("Go back", "main", close, "back")]))
	_cols.add_child(UiKit.grow(HeroPlate.make(h, Vector2(200, 200), UiKit.label(h.hero_name, 24, UiKit.TEXT, "title")), 0.8))
	_cols.add_child(UiKit.grow(c))
