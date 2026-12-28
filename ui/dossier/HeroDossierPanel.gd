class_name HeroDossierPanel extends Control
## Slides in from the right and takes 38% of the screen, so the base stays visible beside it.

signal closed
signal action_requested(action: String, hero_id: String)

const WIDTH: float = 0.38

var hero_id: String = ""
var _panel: PanelContainer
var _body: VBoxContainer
var _slide: float = 1.0
var _leaving: bool = false
var _sure: bool = false
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.CARD, UiKit.LINE, 0, 12.0))
	_panel.anchor_left = 1.0 - WIDTH
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top = 36.0       # the resource bar stays readable above it
	add_child(_panel)
	_body = VBoxContainer.new()
	_panel.add_child(_body)
	EventBus.state_changed.connect(refresh)
	_process(0.0)


func show_hero(id: String) -> void:
	hero_id = id
	_sure = false
	Onboarding.read_someone(GameState.session)
	_scroll = null
	_leaving = false
	visible = true
	refresh()


func dismiss() -> void:
	_leaving = true
	closed.emit()


func _process(delta: float) -> void:
	_slide = move_toward(_slide, 1.0 if _leaving or hero_id == "" else 0.0, delta * 5.0)
	var off: float = _slide * _slide * size.x * WIDTH
	_panel.offset_left = off
	_panel.offset_right = off
	if _slide >= 1.0 and _leaving:
		visible = false
		hero_id = ""


func refresh() -> void:
	if hero_id == "" or GameState.session == null or _body == null:
		return
	var s: GameSession = GameState.session
	var h: HeroData = s.hero(hero_id)
	if h == null:
		dismiss()
		return
	var keep: int = _scroll.scroll_vertical if _scroll != null else 0
	UiKit.clear(_body)
	var world: DimensionData = s.world_of(h)
	_body.add_child(UiKit.row([UiKit.fit(h.hero_name, 21, UiKit.TEXT, "title"), _close_button()], 10))
	var c: VBoxContainer = UiKit.col([], 9)
	var head: VBoxContainer = UiKit.col([
		UiKit.row([UiKit.stars(h.star_rank, 14), UiKit.label(Psyche.mood(h), 15, _mood_color(h), "strong")], 8),
		UiKit.label("%s, level %d of %d" % [h.hero_class, h.level, h.level_cap()], 15, UiKit.SOFT),
		UiKit.para(h.bio, 13)], 3)
	var face: PanelContainer = _framed(Portrait.of(h, 2))
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	c.add_child(UiKit.row([face, UiKit.grow(head)], 10))
	if s.appraisal_eye().has(h.hero_id):
		c.add_child(_fact("eye", "The Self-Aware one keeps looking at them. There is more here than it seems.", UiKit.VIOLET))
	if h.is_anomaly:
		c.add_child(_fact("eye", "Self-aware. " + h.secret, UiKit.VIOLET))
	c.add_child(_stats(h))
	c.add_child(_two([Meter.make("Loyalty", h.loyalty, 100, UiKit.GREEN), Meter.make("Stress", h.stress, 100, UiKit.RED)]))
	c.add_child(_two([Meter.make("Composure", h.composure, 100, UiKit.CYAN), Meter.make("Sanity", h.sanity, 100, UiKit.VIOLET)]))
	c.add_child(_two([Meter.make("Memory sealed", 100.0 - h.origin_memory * 100.0, 100, UiKit.FAINT, "%d%%" % roundi(100.0 - h.origin_memory * 100.0)),
		Meter.make("Fatigue", h.fatigue, 100, UiKit.FAINT)]))
	c.add_child(_stations(h))
	if h.taste_known or h.favorability > 0.0:
		c.add_child(_two([UiKit.grow(UiKit.row([UiKit.icon("gift", 14), UiKit.fit("Likes: %s" % h.taste if h.taste_known else "Has not said what they like", 14, UiKit.GOLD if h.taste_known else UiKit.FAINT)], 7)),
			Meter.make("Fond of you", h.favorability, 100, UiKit.GOLD)]))
	c.add_child(_care(s, h))
	c.add_child(_beds(s, h))
	c.add_child(_weapon(h))
	c.add_child(_skills(h))
	for i: String in h.persistent_injuries:
		var row: Dictionary = Tables.table("injuries")[i]
		c.add_child(_fact("heart", "%s: %s%s. %d hours left" % [row["name"], row["text"], ", braced" if h.braced.has(i) else "", ceili(float(h.injury_hours[i]))], UiKit.RED))
	if not h.persistent_injuries.is_empty():
		c.add_child(UiKit.row([UiKit.grow(_act("Tonic 180g", "tonic")), UiKit.grow(_act("Brace 200g", "brace"))]))
	c.add_child(_fact("star" if h.engraving_awake else "star_off", _engraving_text(h), UiKit.GOLD if h.engraving_awake else UiKit.FAINT))
	for t: String in h.personality_traits:
		c.add_child(_fact("eye", "%s. %s" % [t, Tables.table("heroes")["traits"][t]], UiKit.SOFT))
	if h.trait_known:
		c.add_child(_fact("eye", potential(h), UiKit.CYAN))
	for tie: Dictionary in s.bonds.ties:
		if tie["a"] != h.hero_id and tie["b"] != h.hero_id:
			continue
		var other: HeroData = s.hero(tie["b"] if tie["a"] == h.hero_id else tie["a"])
		if other == null:
			continue
		var feud: bool = tie["type"] == "sworn_enemies" and not tie["settled"]
		c.add_child(_fact("heart" if tie["type"] == "bonded" else "skull", "%s: %s" % [tie["title"], other.given_name()], UiKit.RED if feud else UiKit.GOLD))
		if feud:
			c.add_child(UiKit.button("Let them fight it out", "", func() -> void:
				var r: Dictionary = GameState.duel(h.hero_id, other.hero_id)
				if not r["ok"]:
					EventBus.lobby_note.emit(r["reason"], "bad")))
	c.add_child(UiKit.label("%s. From %s, Dimension %d (%s). %s." % [h.profession, world.world_name, world.dimension_id, world.catastrophe_type, h.faction_polarity], 13, UiKit.FAINT))
	(c.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rooms: HBoxContainer = UiKit.row([])
	for room: Array in [["promotion", "Promotion", "promote"], ["synthesis", "Synthesis", "synthesis"]]:
		if Onboarding.revealed(s, room[0]):
			rooms.add_child(UiKit.grow(_act(room[1], room[2])))
	rooms.visible = rooms.get_child_count() > 0
	c.add_child(rooms)
	c.add_child(UiKit.button("Send away for good" if not _sure else "Press again. They cannot come back", "danger", func() -> void:
		if _sure:
			action_requested.emit("dismiss", hero_id)
			return
		_sure = true
		refresh()))
	_scroll = UiKit.scroll(c)
	_body.add_child(_scroll)
	if keep > 0:             # a press on a button far down must not jump back to the top
		await get_tree().process_frame
		if is_instance_valid(_scroll):
			_scroll.scroll_vertical = keep


func _close_button() -> Button:
	var b: Button = UiKit.button("Close", "", dismiss)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return b


func _framed(p: Control) -> PanelContainer:
	return UiKit.card(p, UiKit.SLATE, UiKit.LINE, 2.0)


static func _mood_color(h: HeroData) -> Color:
	return UiKit.RED if h.stress >= 65.0 or h.loyalty < 25.0 else UiKit.VIOLET if h.sanity < 45.0 else UiKit.GREEN if h.loyalty >= 75.0 else UiKit.SOFT


func _two(pair: Array) -> HBoxContainer:
	return UiKit.row(pair, 16)


func _stats(h: HeroData) -> HBoxContainer:
	var out: HBoxContainer = UiKit.row([], 6)
	for p: Array in [["STR", h.strength], ["DEX", h.dexterity], ["INT", h.intelligence], ["STA", h.stamina]]:
		out.add_child(UiKit.grow(UiKit.card(UiKit.row([UiKit.label(p[0], 13, UiKit.FAINT), UiKit.spacer(), UiKit.label(str(roundi(p[1])), 14, UiKit.TEXT, "mono")], 4), UiKit.SLATE, UiKit.LINE, 6.0)))
	return out


func _weapon(h: HeroData) -> Control:
	var maker: String = str(h.weapon["mark"]) if h.weapon.has("mark") else "Made by %s" % h.weapon["maker"] if h.weapon["maker"] != "" else str(h.weapon["history"]) if h.weapon["history"] != "" else "Brought from home"
	var d: float = h.equipped_weapon_durability
	var info: VBoxContainer = UiKit.col([UiKit.row([UiKit.icon(h.weapon["kind"], 20), UiKit.fit(h.weapon["name"], 16, UiKit.TEXT, "strong"), UiKit.label("%d%%" % roundi(float(h.weapon["quality"]) * 100.0), 13, UiKit.GOLD, "mono")]),
		UiKit.fit(maker, 13, UiKit.FAINT), Meter.make("Durability", d, 100, UiKit.RED if d < 25.0 else UiKit.CYAN)], 3)
	var out: HBoxContainer = UiKit.row([UiKit.grow(info), _act("Repair", "repair")], 10)
	return UiKit.card(out, UiKit.SLATE, UiKit.LINE, 8.0)


func _skills(h: HeroData) -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	for id: String in h.skill_proficiencies:
		var pts: int = h.skill_proficiencies[id]
		grid.add_child(UiKit.grow(UiKit.row([SkillRing.make(SkillFusionGraph.level_for(pts), SkillFusionGraph.progress(pts)), _wrapped(SkillFusionGraph.skill_name(id), UiKit.SOFT)], 8)))
	for id: String in h.fused_skills:
		grid.add_child(UiKit.grow(UiKit.row([UiKit.icon("star", 20), _wrapped(SkillFusionGraph.skill_name(id), UiKit.GOLD)], 8)))
	return grid


func _wrapped(text: String, color: Color) -> Label:
	var l: Label = UiKit.label(text, 14, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _fact(icon_id: String, text: String, color: Color) -> HBoxContainer:
	var l: Label = UiKit.para(text, 14, color)
	var i: TextureRect = UiKit.icon(icon_id, 14)
	i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return UiKit.row([i, l], 7)


func _engraving_text(h: HeroData) -> String:
	if h.engraving_awake:
		var e: EngravingData = EngravingData.find(h.dormant_engraving)
		return "%s (%s). %s" % [e.display_name, e.grade, e.text]
	return "Engraving: none seen"


static func potential(h: HeroData) -> String:
	var room: int = h.growth_ceiling - h.star_rank
	if room <= 0:
		return "Has already become everything they are going to be."
	if room <= 1:
		return "There is one more step in them, maybe."
	return "There is a great deal left in them." + (" Something is asleep under the skin." if h.dormant_engraving != "" and not h.engraving_awake else "")


func _stations(h: HeroData) -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var list: Array[Array] = [["yard", "Train"], ["smithy", "Smithy"], ["mess", "Cook"], ["infirmary", "Cots"], ["barracks", "Rest"]]
	for more: Array in [["workshop", "Workshop"], ["altar", "Altar"], ["arena", "Arena"], ["tactics", "Tactics"]]:
		if GameState.session.citadel.built(more[0]):
			list.append(more)
	if GameState.session.ruin_sites().any(func(r: Dictionary) -> bool: return r["state"] == "digging"):
		list.append(["dig", "Dig"])
	for p: Array in list:
		var here: bool = h.station == p[0]
		var b: Button = UiKit.button(p[1], "gold" if here else "", func() -> void: action_requested.emit("station:" + str(p[0]), h.hero_id))
		grid.add_child(UiKit.grow(b))
	return UiKit.col([UiKit.label("Post (or hold them on the map and drop)", 13, UiKit.FAINT), grid], 5)


## Gifts and whatever is on the shelf that would help this person now.
func _care(s: GameSession, h: HeroData) -> Control:
	var line: HBoxContainer = UiKit.row([], 6)
	if Onboarding.revealed(s, "gift"):
		line.add_child(UiKit.grow(_act("Gift", "gift", "gold")))
	for p: Array in [["calming_potion", "potion_blue", h.stress >= 5.0], ["healing_potion", "potion_red", not h.persistent_injuries.is_empty()]]:
		var n: int = int(s.citadel.stock.get(p[0], 0))
		if n < 1:
			continue
		var b: Button = _act("     %s, %d" % ["Calming" if p[0] == "calming_potion" else "Healing", n], "item:" + str(p[0]))
		var i: TextureRect = UiKit.icon(p[1], 20)
		i.position = Vector2(8, 14)
		b.add_child(i)
		b.disabled = not p[2]
		line.add_child(UiKit.grow(b))
	line.visible = line.get_child_count() > 0
	return line


func _beds(s: GameSession, h: HeroData) -> Control:
	var line: HBoxContainer = UiKit.row([], 6)
	for t: int in [1, 2, 3]:
		if t == 3 and not s.citadel.built("quarters"):
			continue
		var b: Button = _act(str(CitadelState.terrace_row(t)["name"]).get_slice(" ", 0 if t < 3 else 1), "terrace:%d" % t, "gold" if h.terrace == t else "")
		b.disabled = h.terrace != t and t > 1 and s.terrace_free(t) < 1
		line.add_child(UiKit.grow(b))
	return UiKit.col([UiKit.label("Sleeps on", 13, UiKit.FAINT), line], 5)


func _act(text: String, action: String, kind: String = "") -> Button:
	return UiKit.button(text, kind, func() -> void: action_requested.emit(action, hero_id))
