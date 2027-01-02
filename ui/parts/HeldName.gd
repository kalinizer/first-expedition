class_name HeldName extends Control
## A finger held on somebody shows who they are close to, for as long as it stays there. Letting go is no press: nothing opens.
## Held and then drawn onto somebody else in the same list, it hands the work of the first to the second: see give().

const AFTER: float = 0.4                # seconds until it counts as held
const STRAY: float = 12.0               # further than this and it is a drag

static var open: HeldName                   # the one on the screen, there is never a second

var _over: Button
var _what: Callable
var _from: Vector2 = Vector2.INF          # where the finger was when it first moved, and where it is. Out of the events themselves:
var _at: Vector2 = Vector2.INF            # the system's own pointer need not be where a finger is
var _held: float = 0.0
var _card: Control
var _to: Button                         # whom the finger is on now, if that is somebody else
var _hint: Label
var _lists: Array = []                  # [the list it lies in, how far a finger goes before that scrolls]


## what: makes the words, a Control, or null when there is nothing to say.
## id: whom the button stands for. Without one nothing can be handed from it or to it.
static func on(b: Button, what: Callable, id: String = "") -> Button:
	if id != "":
		b.set_meta("held_id", id)
		b.add_to_group("held_person")
	b.button_down.connect(func() -> void:
		if is_instance_valid(open) or not b.is_inside_tree():
			return
		open = HeldName.new()
		open._over = b
		open._what = what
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


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		_at = e.position
		if _from == Vector2.INF:
			_from = _at


func _process(delta: float) -> void:
	if not is_instance_valid(_over) or not _over.is_inside_tree() or _card != null and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if _to != null and is_instance_valid(_to) and is_instance_valid(_over):
			give(self, str(_over.get_meta("held_id")), str(_to.get_meta("held_id")))
		leave()
		return
	if _card != null:
		if _at != Vector2.INF:
			_reach(_at)
		return
	if _at != Vector2.INF and _at.distance_to(_from) > STRAY:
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
	_card = UiKit.card(words, Color(UiKit.SLATE, 0.96), UiKit.LINE, 12.0)
	_over.disabled = true                    # takes the press away from it. Says "button_up" at once, so the card has to be there before
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	if _over.has_meta("held_id"):
		_hint = UiKit.label("", 13, UiKit.MARK)
		_hint.text = _work(str(_over.get_meta("held_id")))
		words.add_child(_hint)
		var up: Node = _over.get_parent()
		while up != null:                     # the list keeps still while a finger goes along it
			if up is ScrollContainer:
				_lists.append([up, up.scroll_deadzone])
				up.scroll_deadzone = 100000
			up = up.get_parent()
	_card.size = _card.get_combined_minimum_size()
	var at: Rect2 = _over.get_global_rect()
	var left: float = at.position.x - _card.size.x - 8.0           # beside it, on the side where there is room
	_card.position = Vector2(at.end.x + 8.0 if left < 4.0 else left, clampf(at.get_center().y - _card.size.y / 2.0, 6.0, maxf(6.0, size.y - _card.size.y - 6.0)))
	UiKit.fade_in(_card, 0.1)


## Who lies under the finger.
func _reach(at: Vector2) -> void:
	var now: Button = null
	if _over.has_meta("held_id") and can_hand(GameState.session, str(_over.get_meta("held_id"))):
		for b: Button in get_tree().get_nodes_in_group("held_person"):
			if b != _over and b.is_visible_in_tree() and b.get_global_rect().has_point(at) and b.get_meta("held_id") != _over.get_meta("held_id"):
				now = b
	if now == _to:
		return
	_to = now
	queue_redraw()
	if _hint != null:
		var h: HeroData = GameState.session.hero(str(_to.get_meta("held_id"))) if _to != null else null
		_hint.text = "Let go: the same for %s" % h.given_name() if h != null else _work(str(_over.get_meta("held_id")))


func _draw() -> void:
	if _to != null and is_instance_valid(_to):
		draw_rect(_to.get_global_rect().grow(2.0), UiKit.GOLD, false, 2.0)


## Only real work can be handed on: nobody is sent to bed or onto a cot because somebody else lies there.
static func can_hand(s: GameSession, id: String) -> bool:
	var h: HeroData = s.hero(id) if s != null else null
	return h != null and not h.station in ["", "barracks", "infirmary"]


static func _work(id: String) -> String:
	return "Draw onto somebody: same work" if can_hand(GameState.session, id) else ""


## The second gets the post of the first as well. Nobody loses theirs.
static func give(from: Node, id: String, to: String) -> Dictionary:
	var s: GameSession = GameState.session
	if not can_hand(s, id) or s.hero(to) == null:
		return {"ok": false, "reason": "There is nothing to hand on"}
	var r: Dictionary = GameState.assign_hero_to_station(to, s.hero(id).station)
	if r["ok"]:
		Sound.play("chalk", -6.0)
	from.get_tree().call_group("fairy_voice", "say", "%s: %s, like %s." % [s.hero(to).given_name(), BuildOverlay.post_name(s.hero(id).station).to_lower(), s.hero(id).given_name()] if r["ok"] else str(r["reason"]) + ".", "plain" if r["ok"] else "bad")
	return r


func leave() -> void:
	for l: Array in _lists:
		if is_instance_valid(l[0]):
			l[0].scroll_deadzone = l[1]
	_lists.clear()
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
