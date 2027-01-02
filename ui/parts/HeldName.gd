class_name HeldName extends Control
## A finger held on somebody shows who they are close to, for as long as it stays there. Letting go is no press: nothing opens.

const AFTER: float = 0.4                # seconds until it counts as held
const STRAY: float = 12.0               # further than this and it is a drag

static var open: HeldName                   # the one on the screen, there is never a second

var _over: Button
var _what: Callable
var _from: Vector2
var _held: float = 0.0
var _card: Control


## what: makes the words, a Control, or null when there is nothing to say.
static func on(b: Button, what: Callable) -> Button:
	b.button_down.connect(func() -> void:
		if is_instance_valid(open) or not b.is_inside_tree():
			return
		open = HeldName.new()
		open._over = b
		open._what = what
		open._from = b.get_global_mouse_position()
		b.get_tree().root.add_child(open))
	b.button_up.connect(func() -> void:
		if is_instance_valid(open) and open._over == b and open._card == null:
			open.queue_free()
			open = null)
	return b


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	theme = UiKit.theme()


func _process(delta: float) -> void:
	if not is_instance_valid(_over) or not _over.is_inside_tree() or _card != null and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		leave()
		return
	if _card != null:
		return
	if get_global_mouse_position().distance_to(_from) > STRAY:
		leave()
		return
	_held += delta
	if _held >= AFTER:
		show_it()


func show_it() -> void:
	var words: Control = _what.call()
	if words == null:
		leave()
		return
	_over.disabled = true                    # takes the press away from it
	_card = UiKit.card(words, Color(UiKit.SLATE, 0.96), UiKit.LINE, 12.0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_card.size = _card.get_combined_minimum_size()
	var at: Rect2 = _over.get_global_rect()
	var left: float = at.position.x - _card.size.x - 8.0           # beside it, on the side where there is room
	_card.position = Vector2(at.end.x + 8.0 if left < 4.0 else left, clampf(at.get_center().y - _card.size.y / 2.0, 6.0, maxf(6.0, size.y - _card.size.y - 6.0)))
	UiKit.fade_in(_card, 0.1)


func leave() -> void:
	if is_instance_valid(_over) and _card != null:
		_over.set_deferred("disabled", false)
	if open == self:
		open = null
	queue_free()


## Who somebody is close to, and whom they cannot stand. null for somebody who has nobody.
static func close_to(s: GameSession, h: HeroData) -> Control:
	var rows: Array = [UiKit.label(h.given_name(), 17, UiKit.TEXT, "title")]
	for t: Dictionary in ties(s, h):
		var feud: bool = t["type"] != "bonded"
		var words: VBoxContainer = UiKit.col([UiKit.label((t["who"] as HeroData).given_name(), 15, UiKit.TEXT, "strong"), UiKit.label(t["title"], 13, UiKit.RED if feud else UiKit.GOLD)], -3)
		rows.append(PersonRow.line(t["who"], words, Vector2(34, 38)))
	if rows.size() == 1:
		rows.append(UiKit.label("Close to nobody yet", 14, UiKit.SOFT))
	return UiKit.col(rows, 6)


## [{who, type, title}], friends first, and only those who are here.
static func ties(s: GameSession, h: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t: Dictionary in s.bonds.ties:
		if t["a"] == h.hero_id or t["b"] == h.hero_id:
			var other: HeroData = s.hero(t["b"] if t["a"] == h.hero_id else t["a"])
			if other != null:
				out.append({"who": other, "type": str(t["type"]), "title": str(t["title"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["type"] == "bonded" and b["type"] != "bonded" if (a["type"] == "bonded") != (b["type"] == "bonded") else (a["who"] as HeroData).hero_id < (b["who"] as HeroData).hero_id)
	return out.slice(0, 6)
