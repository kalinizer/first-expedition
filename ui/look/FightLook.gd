class_name FightLook extends Node
## Lays the fight's interface out as one thumb row. It moves the HUD's own buttons into place and dresses them; what they do, what
## they cost and when they are shut stays with CombatHUD.
##
## From the bottom up, on the right: Flare, Formation, Shop, More; the Command line; a lane for word buttons (hud.words_lane, no
## room taken while it is empty); and one wider key for what the moment offers, only while there is something.

const GAP: int = 5
const MENU_FOR: float = 6.0            # an open menu nobody uses shuts itself

var hud: CombatHUD
var _more: Button
var _offer: HBoxContainer              # the one thing the moment offers
var _menu: GridContainer               # the orders that are rarely given
var _offers: Array[Button] = []        # what may stand there, the most pressing first
var _open_for: float = 0.0
var _set: bool = false


static func dress(h: CombatHUD) -> FightLook:
	var l: FightLook = FightLook.new()
	l.hud = h
	h.add_child(l)                         # a child runs after its parent, so everything it reads is of this frame
	return l


func _ready() -> void:
	ThumbKey.dress(hud._flare, "flare")
	hud._flare.add_theme_stylebox_override("normal", UiKit.cut(Color("171214", 0.86), Color(UiKit.MARK, 0.75)))      # the one that is needed first
	ThumbKey.dress(hud._stance, "plan", Vector2(56, 56), "Formation")
	hud._shop.text = "Shop"
	ThumbKey.dress(hud._shop, "drop")
	_more = UiKit.button("More", "", _toggle)
	ThumbKey.dress(_more, "plus")
	_offers = [hud._ground, hud._camp, hud._reserve]      # the command itself stays in the menu: nobody gives it away by accident
	_offer = UiKit.row([], GAP)
	_offer.alignment = BoxContainer.ALIGNMENT_END
	_menu = GridContainer.new()
	_menu.columns = 2
	_menu.add_theme_constant_override("h_separation", GAP)
	_menu.add_theme_constant_override("v_separation", GAP)
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_END
	_menu.visible = false
	hud.words_lane = UiKit.row([], GAP)
	hud.words_lane.alignment = BoxContainer.ALIGNMENT_END
	hud.words_lane.visible = false
	var keys: Array[Button] = [hud._flare, hud._stance, hud._shop, _more]
	for b: Button in keys + _offers + [hud._leave, hud._hold, hud._lead, hud._evac]:
		if b.get_parent() != null:
			b.get_parent().remove_child(b)
	hud._arc.get_parent().remove_child(hud._arc)
	for old: Node in hud._right.get_children():
		hud._right.remove_child(old)
		old.queue_free()
	var row: HBoxContainer = UiKit.row(keys, GAP)
	row.size_flags_horizontal = Control.SIZE_SHRINK_END
	hud._small_orders = row              # what makes room when a question stands there
	hud._right.add_theme_constant_override("separation", GAP)
	var foot: VBoxContainer = UiKit.col([hud._arc, row], 2)
	foot.size_flags_horizontal = Control.SIZE_SHRINK_END      # the line stays as wide as the row when the words above need more
	for c: Control in [_menu, _offer, hud.words_lane, foot]:
		hud._right.add_child(c)
	for b: Button in _offers + [hud._leave, hud._hold, hud._lead]:
		b.size_flags_horizontal = Control.SIZE_FILL
		_menu.add_child(b)
		if b != hud._leave:                 # that one asks what to leave, over itself
			b.pressed.connect(_shut)
	# Leaving for good is no neighbour of anything pressed in a hurry
	ThumbKey.dress(hud._evac, "exit", Vector2(60, 48))
	hud._evac.anchor_left = 1.0
	hud._evac.anchor_right = 1.0
	hud._evac.offset_left = -126
	hud._evac.offset_right = -66
	hud._evac.offset_top = 8
	hud._evac.offset_bottom = 56
	hud.add_child(hud._evac)
	hud._cards.add_theme_constant_override("separation", 3)
	hud._clock.add_theme_font_size_override("font_size", 20)
	hud._clock.offset_top = 14
	hud._title.add_theme_font_size_override("font_size", 17)
	hud._title.add_theme_font_override("font", FightLettering.roomy("title"))


func _toggle() -> void:
	_menu.visible = not _menu.visible
	_open_for = 0.0


func _shut() -> void:
	_menu.visible = false


## Once the fight is known: what stands beside what.
func _settle() -> void:
	_set = true
	if hud._boss.visible:
		hud._clock.offset_right = -138 if hud._evac.visible else -72
	if hud._rooms != null:
		hud._rooms.position = Vector2(14, 42)


func _process(delta: float) -> void:
	if hud.sim == null:
		return
	if not _set:
		_settle()
	if _menu.visible:
		_open_for = 0.0 if hud._leaving != null else _open_for + delta
		if _open_for > MENU_FOR:
			_shut()
	# While they choose a formation the list has the room over the row to itself
	var choosing: bool = hud._stances != null
	if choosing:
		_shut()
		var list: Control = hud._stances
		list.global_position = Vector2(hud._stance.global_position.x, hud._arc.global_position.y - list.size.y - GAP)
	# The first thing the moment offers has a key of its own, unless the menu is open and shows them all
	var now: Button = null
	var offers: Array = _offers + [hud._lead]
	if HandOver.who(hud.sim) != null:
		now = hud._lead                     # while somebody else commands it is the only thing there is to press
	for b: Button in _offers:
		if now == null and not _menu.visible and b.visible and not b.disabled:
			now = b
	for b: Button in offers:
		var home: Container = _offer if b == now else _menu
		if b.get_parent() != home:
			b.reparent(home, false)
	_offer.visible = now != null and not choosing
	hud.words_lane.visible = not _menu.visible and not choosing and hud.words_lane.get_children().any(func(c: Node) -> bool: return (c as Control).visible)
	_more.visible = _menu.get_children().any(func(c: Node) -> bool: return (c as Control).visible)
	if not _more.visible:
		_shut()
	hud._clock.modulate.a = 0.9 if hud._clock.get_theme_color("font_color") == UiKit.TEXT else 1.0
