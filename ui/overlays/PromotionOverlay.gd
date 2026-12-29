class_name PromotionOverlay extends Sheet
## Choose, then wait. While the doors are shut there is no picture, only what the instruments pick up.
## The trace is the real trial: the outcome was fixed when the doors closed.

signal finished

var _cols: HBoxContainer
var _trial: Dictionary = {}
var _t: float = 0.0
var _beat: int = -1
var _to_beat: float = 0.0
var _ecg: EcgTrace
var _mana: EcgTrace
var _bpm: Label
var _elapsed: Label
var _log: VBoxContainer
var _watching: bool = false
var preselected: String = ""
var _armed: String = ""
var _said: Array[String] = []


func _ready() -> void:
	if not GameState.session.trial.is_empty():
		watch(GameState.session.trial)
		return
	setup("Promotion Chamber", 1.0, 1.0, true, "door")
	_cols = UiKit.row([], 18)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_list()


## Everybody on the left, whoever is ready first. The one who is chosen on the right, large.
func _list() -> void:
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	var people: Array[HeroData] = s.heroes.duplicate()
	people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return int(PromotionEngine.problem(a, s.citadel.stones) == "") * 100 + a.level > int(PromotionEngine.problem(b, s.citadel.stones) == "") * 100 + b.level)
	if people.is_empty():
		_cols.add_child(UiKit.para("There is nobody to send in.", 15, UiKit.FAINT))
		return
	if s.hero(preselected) == null:
		preselected = people[0].hero_id
	var list: VBoxContainer = UiKit.col([], 0)
	for h: HeroData in people:
		var why: String = PromotionEngine.problem(h, s.citadel.stones)
		list.add_child(PersonRow.make(h, h.hero_id == preselected, func() -> void:
			preselected = h.hero_id
			_armed = ""
			_list(), why if why != "" else "Ready", UiKit.FAINT if why != "" else UiKit.GREEN))
	_cols.add_child(UiKit.grow(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)), 0.8))
	_cols.add_child(UiKit.grow(_chosen(s, s.hero(preselected))))


func _chosen(s: GameSession, h: HeroData) -> Control:
	var why: String = PromotionEngine.problem(h, s.citadel.stones)
	var need: int = int(Tables.economy("promotion_stones"))
	var rise: HBoxContainer = UiKit.row([UiKit.stars(h.star_rank, 20), UiKit.glyph("next", 18, UiKit.SOFT), UiKit.stars(h.star_rank + 1, 20)], 8)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(0, 108), UiKit.col([rise, UiKit.fit(h.hero_name, 24, UiKit.TEXT, "title")], -2))
	plate.lean = 0.74
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var go: Button = UiKit.button("Send in" if _armed != h.hero_id else "Press again. They may not come back", "danger", func() -> void:
		if _armed != h.hero_id:        # they may not come back, so it takes two presses
			_armed = h.hero_id
			_list()
			return
		var r: Dictionary = GameState.start_promotion(h.hero_id)
		if r["ok"]:
			watch(r["trial"]), "door")
	go.disabled = why != "" or s.busy() != ""
	go.custom_minimum_size.y = 58
	go.add_theme_font_size_override("font_size", 20)
	return UiKit.col([plate, UiKit.para(why if why != "" else "%s: \"%s\"" % [Tables.word("fairy"), PromotionEngine.counsel(h)], 15, UiKit.SOFT if why != "" else UiKit.MARK),
		UiKit.para("They go in alone. They come back with one more star, or the room is empty.", 15),
		UiKit.row([UiKit.label("Costs, either way", 15, UiKit.FAINT), UiKit.cost("stone", "%d of your %d" % [need, s.citadel.stones], s.citadel.stones >= need)], 8), go], 8)


func watch(t: Dictionary) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_trial = t
	_watching = true
	_t = 0.0
	_beat = -1
	setup("Chamber sealed", 1.0, 1.0, false)
	backdrop.color = Color("060507")
	panel.add_theme_stylebox_override("panel", UiKit.box(Color("080609"), Color("080609"), 0, 26.0))
	_elapsed = UiKit.label("00:00", 20, UiKit.FAINT, "term")
	title_row.add_child(_elapsed)
	body.add_child(UiKit.label("[ CAMERA SIGNAL BLOCKED ]", 24, UiKit.RED, "term"))
	_bpm = UiKit.label("88", 54, UiKit.GREEN, "mono")
	_ecg = EcgTrace.make(UiKit.GREEN)
	_ecg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mana = EcgTrace.make(UiKit.VIOLET)
	_mana.wave = func(p: float) -> float: return 0.5 + 0.3 * sin(p * TAU) + 0.2 * sin(p * TAU * 3.0)
	_mana.bpm = 70.0
	_mana.custom_minimum_size.y = 44
	_log = UiKit.col([], 6)
	_log.alignment = BoxContainer.ALIGNMENT_END
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left: VBoxContainer = UiKit.col([UiKit.row([_bpm, UiKit.label("beats a minute", 15, UiKit.FAINT)], 8), _ecg, UiKit.label("Mana density", 15, UiKit.FAINT), _mana], 6)
	var cols: HBoxContainer = UiKit.row([UiKit.grow(left, 1.3), UiKit.grow(_log)], 28)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	Sound.play("doors")


func _process(delta: float) -> void:
	if not _watching:
		return
	_t += delta
	_pulse(delta)
	_elapsed.text = "%02d:%02d" % [int(_t) / 60, int(_t) % 60]
	var beats: Array = _trial["beats"]
	var i: int = int(_t / PromotionEngine.SECONDS_PER_BEAT)
	if i > _beat and i < beats.size():
		_beat = i
		var b: Dictionary = beats[i]
		if b["impact"]:
			# Blows through a blast door, louder as it goes worse in there
			Sound.play("muffled_%d" % (1 + i % 3), lerpf(0.0, -9.0, float(b["will"]) / 100.0))
		var tint: Color = UiKit.RED if float(b["will"]) < 30.0 else UiKit.GOLD if float(b["will"]) < 60.0 else UiKit.GREEN
		_bpm.text = str(b["bpm"]) if float(b["will"]) > 0.0 else "0"
		_bpm.add_theme_color_override("font_color", tint)
		_ecg.color = tint
		_ecg.bpm = float(b["bpm"])
		_ecg.strength = 1.0 if float(b["will"]) > 0.0 else 0.0
		_mana.strength = 0.3 + float(b["mana"])
		if not _said.has(b["text"]):
			_said.append(b["text"])
			_log.add_child(UiKit.para(b["text"], 15, UiKit.SOFT))
		if _log.get_child_count() > 6:
			_log.get_child(0).queue_free()
	elif i >= beats.size() and i > _beat:
		_beat = i
		Sound.hush()                   # nothing at all, until the latch
		_ecg.strength = 0.0
		_mana.strength = 0.0
		_bpm.text = "--"
		_log.add_child(UiKit.para("Signal lost.", 15, UiKit.FAINT))
	elif i > beats.size() and _watching:
		_watching = false
		_open_doors()


## The heart you hear beats at the rate on the screen, and louder as the will goes. After the last beat
## there is nothing at all until the latch.
func _pulse(delta: float) -> void:
	var beats: Array = _trial["beats"]
	if _beat < 0 or _beat >= beats.size() or float(beats[_beat]["will"]) <= 0.0:
		return
	_to_beat -= delta
	if _to_beat <= 0.0:
		_to_beat = 60.0 / maxf(40.0, float(beats[_beat]["bpm"]))
		Sound.play("heart", lerpf(2.0, -12.0, float(beats[_beat]["will"]) / 100.0))


func _open_doors() -> void:
	Sound.play("unseal")
	var t: Dictionary = GameState.conclude_promotion()["trial"]
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	var won: bool = t["success"]
	setup("", 1.0, 1.0, false)
	body.get_child(0).visible = false
	backdrop.color = Color("060507")
	var c: VBoxContainer = UiKit.col([], 10)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	var cols: HBoxContainer = UiKit.row([], 26)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	if won:
		Sound.play("star_%d" % clampi(int(t["star"]), 1, 4), 2.0)
		var h: HeroData = GameState.session.hero(t["hero_id"])
		var plate: HeroPlate = HeroPlate.make(h, Vector2(220, 300))
		plate.shade = 0.2
		cols.add_child(UiKit.grow(plate, 0.8))
		UiKit.slide_in(plate, Vector2(-40, 0), 0.7)
		c.add_child(UiKit.stars(int(t["star"]), 34))
		c.add_child(UiKit.fit(t["name"], 40, UiKit.TEXT, "title"))
		c.add_child(UiKit.para("They walk out by themselves. They look at the camera, which they have never done before.", 17))
		c.add_child(UiKit.para("Engraving awake: %s." % t["engraving"] if t["engraving"] != "" else "Three more in every attribute. A new level cap.", 17, UiKit.GOLD))
		if h.engraving_awake and EngravingData.find(h.dormant_engraving).price != "":
			c.add_child(UiKit.para("It takes something too. " + EngravingData.find(h.dormant_engraving).price, 15, UiKit.RED.lerp(UiKit.TEXT, 0.4)))
		if t.get("recall", "") != "":
			c.add_child(UiKit.section("They remember"))
			c.add_child(UiKit.para(t["recall"], 17, UiKit.VIOLET.lerp(UiKit.TEXT, 0.35)))
	else:
		c.add_child(UiKit.label("The room is empty", 40, UiKit.TEXT, "title"))
		c.add_child(UiKit.para("%s lasted %d seconds. There is nothing to bring to the Archive. The name has been added." % [t["name"], roundi(float(t["seconds"]))], 17))
	UiKit.fade_in(c, 0.8, 0.5)
	cols.add_child(UiKit.grow(c))
	var back: Button = UiKit.button("Go back", "main" if won else "", func() -> void:
		finished.emit()
		close(), "back")
	back.custom_minimum_size = Vector2(150, 56)
	c.add_child(UiKit.row([back]))
