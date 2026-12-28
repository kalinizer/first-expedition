class_name PromotionOverlay extends Sheet
## Choose, then wait. While the doors are shut there is no picture, only what the instruments pick up.
## The trace is the real trial: the outcome was fixed when the doors closed.

signal finished

var _content: VBoxContainer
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
	setup("Promotion Chamber")
	_content = UiKit.col([], 8)
	body.add_child(UiKit.scroll(_content))
	_list()


func _list() -> void:
	UiKit.clear(_content)
	var s: GameSession = GameState.session
	_content.add_child(UiKit.para("One person goes in alone. If they come back they have one more star, and they remember more of who they were. If they do not, the room is empty. It costs %d Attribute Stones either way." % int(Tables.economy("promotion_stones")), 15))
	var people: Array[HeroData] = s.heroes.duplicate()
	people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return int(PromotionEngine.problem(a, s.citadel.stones) == "") * 100 + int(a.hero_id == preselected) * 1000 + a.level > int(PromotionEngine.problem(b, s.citadel.stones) == "") * 100 + int(b.hero_id == preselected) * 1000 + b.level)
	for h: HeroData in people:
		var why: String = PromotionEngine.problem(h, s.citadel.stones)
		var go: Button = UiKit.button("Send in" if _armed != h.hero_id else "Press again", "danger", func() -> void:
			if _armed != h.hero_id:        # they may not come back, so it takes two presses
				_armed = h.hero_id
				_list()
				return
			var r: Dictionary = GameState.start_promotion(h.hero_id)
			if r["ok"]:
				watch(r["trial"]))
		go.disabled = why != "" or s.busy() != ""
		_content.add_child(UiKit.card(UiKit.row([Portrait.of(h, 2, true), UiKit.grow(UiKit.col([
			UiKit.row([UiKit.label(h.hero_name, 17, UiKit.TEXT, "strong"), UiKit.stars(h.star_rank, 11)], 8),
			UiKit.para(why if why != "" else "%s: \"%s\"" % [Tables.word("fairy"), PromotionEngine.counsel(h)], 14, UiKit.FAINT if why != "" else UiKit.SOFT)], 1)), go], 10), UiKit.SLATE))


func watch(t: Dictionary) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_trial = t
	_watching = true
	_t = 0.0
	_beat = -1
	setup("Chamber sealed", 1.0, 1.0, false)
	backdrop.color = Color("05070a")
	panel.add_theme_stylebox_override("panel", UiKit.box(Color("07090d"), Color("07090d"), 0, 26.0))
	_elapsed = UiKit.label("00:00", 18, UiKit.FAINT, "mono")
	title_row.add_child(_elapsed)
	body.add_child(UiKit.label("[ CAMERA SIGNAL BLOCKED ]", 26, UiKit.RED, "mono"))
	_bpm = UiKit.label("88", 34, UiKit.GREEN, "mono")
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
			_log.add_child(UiKit.para(b["text"], 16, UiKit.SOFT))
		if _log.get_child_count() > 6:
			_log.get_child(0).queue_free()
	elif i >= beats.size() and i > _beat:
		_beat = i
		Sound.hush()                   # nothing at all, until the latch
		_ecg.strength = 0.0
		_mana.strength = 0.0
		_bpm.text = "--"
		_log.add_child(UiKit.para("Signal lost.", 16, UiKit.FAINT))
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
	setup("The doors open", 0.64, 0.8 if won else 0.56, false)
	if won:
		Sound.play("star_%d" % clampi(int(t["star"]), 1, 4), 2.0)
		var h: HeroData = GameState.session.hero(t["hero_id"])
		body.add_child(UiKit.row([UiKit.card(Portrait.of(h, 3), UiKit.SLATE, UiKit.GOLD, 4.0), UiKit.grow(UiKit.col([UiKit.stars(int(t["star"]), 22),
			UiKit.label(t["name"], 26, UiKit.TEXT, "title"),
			UiKit.para("They walk out by themselves. They look at the camera, which they have never done before.", 16),
			UiKit.para("Engraving awake: %s." % t["engraving"], 16, UiKit.GOLD) if t["engraving"] != "" else UiKit.para("Three more in every attribute. A new level cap. A longer memory.", 16, UiKit.GOLD)], 8))], 18))
	else:
		body.add_child(UiKit.para("The room is empty.", 24, UiKit.TEXT))
		body.add_child(UiKit.para("%s lasted %d seconds. There is nothing to bring to the Archive. The name has been added." % [t["name"], roundi(float(t["seconds"]))], 16))
	var push: Control = Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(push)
	body.add_child(UiKit.button("Go back", "main" if won else "", func() -> void:
		finished.emit()
		close()))

