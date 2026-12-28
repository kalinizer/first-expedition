class_name SummonOverlay extends Control
## Two banners on the left; the camera shows the plaza on the right, where people actually arrive.

signal closed
signal summoned(hero: HeroData)

var _col: VBoxContainer
var _id_card: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(UiKit.CARD, UiKit.LINE, 0, 14.0))
	p.anchor_right = 0.36
	p.anchor_bottom = 1.0
	add_child(p)
	_col = UiKit.col([], 9)
	p.add_child(UiKit.scroll(_col))
	_id_card = PanelContainer.new()
	_id_card.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.95), UiKit.GOLD, 3, 14.0))
	_id_card.anchor_left = 0.62
	_id_card.anchor_right = 0.985
	_id_card.anchor_top = 0.5
	_id_card.anchor_bottom = 0.5
	_id_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_id_card.visible = false
	add_child(_id_card)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_col)
	var s: GameSession = GameState.session
	_col.add_child(UiKit.row([UiKit.label("Summoning Plaza", 22, UiKit.TEXT, "title"), UiKit.spacer(), UiKit.button("Close", "", func() -> void:
		closed.emit()
		queue_free())]))
	for b: String in MoebiusSummoner.BANNERS:
		var row: Dictionary = Tables.table("banners")[b]
		var odds: Array = Tables.table("banners")["rates"][s.difficulty][b]
		var gems: bool = row["currency"] == "gems"
		var why: String = s.can_summon(b)
		var info: VBoxContainer = UiKit.col([UiKit.row([UiKit.label(row["title"], 18, UiKit.GOLD if gems else UiKit.TEXT, "strong"), UiKit.spacer(),
			UiKit.cost("gem" if gems else "gold", UiKit.commas(s.summon_cost(b)), int(s.citadel.get(row["currency"])) >= s.summon_cost(b))])], 5)
		var chances: HBoxContainer = UiKit.row([], 10)
		for i: int in 4:
			chances.add_child(UiKit.col([UiKit.stars(i + 1, 10), UiKit.label("%s%%" % String.num(float(odds[i]) / 100.0, 2), 13, UiKit.SOFT, "mono")], 2))
		info.add_child(chances)
		var go: Button = UiKit.button("Summon", "gold" if gems else "main", _pull.bind(b))
		go.disabled = why != ""
		info.add_child(go)
		if why != "":
			info.add_child(UiKit.para(why, 14, UiKit.FAINT))
		_col.add_child(UiKit.card(info, UiKit.SLATE))
	_col.add_child(UiKit.para("%d summoned so far. No two alike, and none returned." % int(s.cursors.get("HERO", 0)), 14, UiKit.FAINT))


func _pull(banner: String) -> void:
	var r: Dictionary = GameState.summon(banner)
	if not r["ok"]:
		return
	Sound.play("summon")
	show_arrival(r["hero"])
	# The bell comes with the figure in the light, and tells the stars before they are read
	get_tree().create_timer(0.8).timeout.connect(Sound.play.bind("star_%d" % clampi(r["hero"].star_rank, 1, 4)))
	_refresh()


func show_arrival(h: HeroData) -> void:
	summoned.emit(h)
	UiKit.clear(_id_card)
	var w: DimensionData = GameState.session.world_of(h)
	var face: PanelContainer = UiKit.card(Portrait.of(h, 2), UiKit.CARD, UiKit.LINE, 2.0)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_id_card.add_child(UiKit.row([face, UiKit.grow(UiKit.col([
		UiKit.stars(h.star_rank, 16), UiKit.label(h.hero_name, 22, UiKit.TEXT, "title"),
		UiKit.label("%s, %s" % [h.profession, str(h.weapon["name"]).to_lower()], 15, UiKit.SOFT),
		UiKit.label("%s, Dimension %d" % [w.world_name, w.dimension_id], 14, UiKit.CYAN),
		UiKit.para(h.bio, 14), UiKit.para("%s. %s" % [h.taste, GiftEngine.table()["taste_lines"][h.taste]] if h.taste_known else "", 14, UiKit.GOLD)], 4))], 12))
	_id_card.visible = true
	_id_card.modulate.a = 0.0
	create_tween().tween_property(_id_card, "modulate:a", 1.0, 0.35).set_delay(0.8)
