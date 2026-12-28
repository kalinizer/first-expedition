class_name BloodlineOverlay extends Sheet
## The Bloodline Altar. One person goes down, and it hurts whether or not anything answers.

var _cols: HBoxContainer


func _ready() -> void:
	setup("Bloodline Altar", 0.8, 0.92)
	_cols = UiKit.row([], 14)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	var s: GameSession = GameState.session
	var list: VBoxContainer = UiKit.col([], 5)
	for h: HeroData in s.heroes:
		var b: Button = PersonRow.make(h, false, _go.bind(h.hero_id), "Awake already" if h.engraving_awake else Psyche.mood(h), UiKit.GOLD if h.engraving_awake else UiKit.FAINT)
		b.disabled = h.engraving_awake
		list.add_child(b)
	var why: VBoxContainer = UiKit.col([RuinView.make("bloodline_altar", 1.0, true), UiKit.para("The stones hum louder for some people than for others.", 16, UiKit.TEXT),
		UiKit.para("If something is asleep in them, it may wake. The more often they go, the likelier. Stress goes up a good deal and sanity down a little, every time.", 15)], 10)
	_cols.add_child(UiKit.grow(why))
	_cols.add_child(UiKit.grow(UiKit.scroll(list)))


func _go(id: String) -> void:
	var r: Dictionary = GameState.use_ruin("bloodline_altar", id)
	UiKit.clear(_cols)
	if not r["ok"]:
		_cols.add_child(UiKit.para(str(r["reason"]) + ".", 18, UiKit.RED))
		return
	var h: HeroData = GameState.session.hero(id)
	var c: VBoxContainer = UiKit.col([], 9)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	match r["result"]:
		"awake":
			Sound.play("chime")
			var e: EngravingData = EngravingData.find(h.dormant_engraving)
			c.add_child(UiKit.label("%s is awake" % e.display_name, 28, UiKit.GOLD, "title"))
			c.add_child(UiKit.para("%s Grade %s. %s came back up the steps with it burning on their arm." % [e.text, e.grade, h.given_name()], 16))
		"stirred":
			Sound.play("synth", -6.0)
			c.add_child(UiKit.label("It moved", 28, UiKit.VIOLET, "title"))
			c.add_child(UiKit.para("There is something in %s. It opened one eye and went back to sleep. Next time it will sleep lighter." % h.given_name(), 16))
		_:
			c.add_child(UiKit.label("Nothing", 28, UiKit.SOFT, "title"))
			c.add_child(UiKit.para("The altar stayed dark. %s is exactly who they seem to be, and has decided to be proud of it." % h.given_name(), 16))
	c.add_child(UiKit.row([UiKit.button("Go back", "main", close)]))
	var face: Portrait = Portrait.of(h, 5)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cols.add_child(face)
	_cols.add_child(UiKit.grow(c))
