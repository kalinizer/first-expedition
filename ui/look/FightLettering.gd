class_name FightLettering extends RefCounted
## The words over a fight, set the way a manhwa sets them. What somebody does is lettering beside them: short, slanted, inked
## round the edge, gone in a second, and never more than two at once. What somebody says goes to one line above the strips,
## with their name in front, so that no sentence ever lies over the people it is about.

const MOST: int = 2                    # a third one takes the place of the oldest
const DEED_FOR: float = 1.2
const DEED_SIZE: int = 22
const TILT: float = -0.12
const LINE_TALL: float = 24.0
const WAITING: int = 2                 # lines that may still be waiting; older ones are no news any more

var _deeds: Array[Dictionary] = []     # {uid, text, color, t, off, wide}
var _lines: Array[Dictionary] = []     # {who, text, t}, the first one is being read
var _drawn: Array[Array] = []          # this frame's [deed, middle]


## The largest size at which the words fit, not above what was asked for and not so small that nobody can read them.
static func fitting(f: Font, words: String, size: int, room: float) -> int:
	while size > 11 and f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	return size


static var _roomy: Dictionary = {}
## Grenze sets its words so close that an outline closes the gap between them. The same letters with wider spaces.
static func roomy(which: String) -> Font:
	if not _roomy.has(which):
		var f: FontVariation = FontVariation.new()
		f.base_font = UiKit.font(which)
		f.spacing_space = 3
		if which == "title":
			f.opentype_features = {"lnum": 1}
		_roomy[which] = f
	return _roomy[which]


## A sentence, and not the name of something they do.
static func spoken(text: String) -> bool:
	return text.contains(": ") or text.right(1) in [".", "?", "!", "\""] or text.count(" ") > 4


func busy() -> bool:
	return not _deeds.is_empty()


## weight: what will be told at home (2) is never pushed out by what weighs less.
func say(u: CombatUnit, uid: int, text: String, color: Color, weight: int = 1) -> void:
	if not spoken(text):
		for d: Dictionary in _deeds:
			if d["text"] == text and float(d["t"]) < 0.6:
				return                         # three people taking hold at once is one word
		if _deeds.size() >= MOST:
			var least: int = 0
			for i: int in range(1, _deeds.size()):
				if int(_deeds[i]["weight"]) < int(_deeds[least]["weight"]):
					least = i
			if int(_deeds[least]["weight"]) > weight:
				return
			_deeds.remove_at(least)
		_deeds.append({"uid": uid, "text": text, "color": color, "t": 0.0, "weight": weight})
		return
	var who: String = u.label if u != null else ""
	_lines.append({"who": who, "text": text.trim_prefix(who + ": "), "t": 0.0})
	if _lines.size() > WAITING + 1:
		_lines.remove_at(1)


## How long a line stands: long enough to read it, shorter when the next one waits.
func _stays(line: Dictionary) -> float:
	return clampf(1.2 + str(line["text"]).length() * 0.045, 2.4, 6.0) * (0.7 if _lines.size() > 1 else 1.0)


func step(delta: float) -> void:
	for i: int in range(_deeds.size() - 1, -1, -1):
		_deeds[i]["t"] = float(_deeds[i]["t"]) + delta
		if float(_deeds[i]["t"]) > DEED_FOR:
			_deeds.remove_at(i)
	if not _lines.is_empty():
		_lines[0]["t"] = float(_lines[0]["t"]) + delta
		if float(_lines[0]["t"]) > _stays(_lines[0]):
			_lines.pop_front()


## Finds the places before the bars over the heads are drawn, so that those keep out of the way.
func place(c: TacticalSwipeOverlay, taken: Array[Rect2], faces: Array[Rect2]) -> void:
	_drawn.clear()
	var f: Font = roomy("quote")
	var clear_of: Array[Rect2] = taken + faces
	var boss: CombatUnit = c.view.sim.the_boss()
	if boss != null and boss.active() and not _deeds.is_empty():      # the whole of him: he is what everybody watches
		var m: float = c.view.metre(c.view.shown_position(boss.uid)) * 1.5
		var top: Vector2 = brow(c.view, boss)
		clear_of.append(Rect2(top.x - m, top.y, m * 2.0, c.view.camera.unproject_position(c.view.shown_position(boss.uid)).y - top.y))
	for d: Dictionary in _deeds:
		var u: CombatUnit = c.view.sim.unit(int(d["uid"]))
		if u == null or u.dead:
			continue
		var head: Vector2 = brow(c.view, u)
		if not d.has("wide"):
			d["wide"] = f.get_string_size(d["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(DEED_SIZE)).x + 6.0
		var half: Vector2 = Vector2(float(d["wide"]) * 0.5, 14.0)
		if not d.has("off"):                   # chosen once; after that it stays with them
			d["off"] = Vector2(0, -34)
			for off: Vector2 in [Vector2(half.x + 12.0, -6.0), Vector2(-half.x - 12.0, -6.0), Vector2(half.x * 0.6, -30.0), Vector2(-half.x * 0.6, -30.0), Vector2(half.x + 14.0, 22.0), Vector2(-half.x - 14.0, 22.0), Vector2(0, -52.0), Vector2(0, -78.0)]:
				var r: Rect2 = Rect2(head + off - half, half * 2.0)
				var free: bool = r.position.x > 4.0 and r.end.x < c.size.x - 4.0 and r.position.y > 4.0
				for o: Rect2 in clear_of:
					free = free and not o.intersects(r)
				if free:
					d["off"] = off
					break
		var at: Vector2 = head + d["off"]
		_drawn.append([d, at])
		taken.append(Rect2(at - half, half * 2.0))
		clear_of.append(taken[-1])
	if _lines.is_empty():
		return
	_lines[0].erase("until")
	var box: Rect2 = _line_box(c)
	for o: Rect2 in taken:                     # buttons that reach across make the line shorter, never the other way round
		if o.position.x > box.position.x + 160.0 and o.intersects(box):
			_lines[0]["until"] = minf(float(_lines[0].get("until", INF)), o.position.x - 10.0)
	taken.append(_line_box(c))


func draw(c: TacticalSwipeOverlay) -> void:
	var f: Font = roomy("quote")
	for pair: Array in _drawn:
		var d: Dictionary = pair[0]
		var t: float = float(d["t"])
		var a: float = clampf((DEED_FOR - t) * 4.0, 0.0, 1.0)
		var pop: float = 1.0 + (0.35 * pow(1.0 - clampf(t / 0.11, 0.0, 1.0), 2.0) if UiKit.motion else 0.0)
		var px: int = UiKit.pt(DEED_SIZE)
		var from: Vector2 = Vector2(-float(d["wide"]) * 0.5 + 3.0, 7.0)
		c.draw_set_transform(pair[1], TILT, Vector2.ONE * pop)
		c.draw_string_outline(f, from, d["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(0.03, 0.03, 0.04, a))
		c.draw_string(f, from, d["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color((d["color"] as Color).lerp(UiKit.TEXT, 0.35), a))
	c.draw_set_transform(Vector2.ZERO)
	_draw_line(c)


# ------------------------------------------------------------------ what they say

## Just above the strips, from the left. The overlay covers the whole glass, the interface may keep clear of a camera notch.
func _line_box(c: TacticalSwipeOverlay) -> Rect2:
	var line: Dictionary = _lines[0]
	if not line.has("wide"):
		line["name"] = roomy("title").get_string_size(line["who"], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(17)).x + 9.0
		line["wide"] = float(line["name"]) + UiKit.font("body").get_string_size(line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(15)).x
	var home: Rect2 = (c.get_parent() as Control).get_global_rect() if c.get_parent() is Control else Rect2(Vector2.ZERO, c.size)
	var x: float = home.position.x + 12.0
	return Rect2(x, home.end.y - 12.0 - SquadCard.TALL - 12.0 - LINE_TALL - (CombatHUD.KEYS + 12.0 if home.size.y > home.size.x else 0.0), minf(float(line["wide"]) + 18.0, minf(home.end.x - 12.0, float(line.get("until", INF))) - x), LINE_TALL)


func _draw_line(c: TacticalSwipeOverlay) -> void:
	if _lines.is_empty():
		return
	var line: Dictionary = _lines[0]
	var r: Rect2 = _line_box(c)
	var a: float = clampf(float(line["t"]) * 7.0, 0.0, 1.0) * clampf((_stays(line) - float(line["t"])) * 4.0, 0.0, 1.0)
	var ink: Color = Color(0.04, 0.035, 0.045, 0.80 * a)
	c.draw_colored_polygon(PackedVector2Array([r.position + Vector2(3.4, 0), Vector2(r.end.x + 3.4, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), ink)
	c.draw_string(roomy("title"), Vector2(r.position.x + 9.0, r.end.y - 7.0), line["who"], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(17), Color(UiKit.MARK, a))
	var from: float = 9.0 + float(line["name"])
	var room: float = r.size.x - from - 8.0
	c.draw_string(UiKit.font("body"), Vector2(r.position.x + from, r.end.y - 7.5), line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fitting(UiKit.font("body"), line["text"], UiKit.pt(15), room), Color(UiKit.TEXT, a))


# ------------------------------------------------------------------ over their heads

## Just over the hair. ArenaView.head() leaves room for the tallest hat, which hung the bars half a person above the rest.
static func brow(view: ArenaView, u: CombatUnit) -> Vector2:
	return view.camera.unproject_position(view.shown_position(u.uid)).lerp(view.head(u), 0.82)


## The part of the picture their face takes, which nothing may cover.
static func face(view: ArenaView, u: CombatUnit) -> Rect2:
	var m: float = view.metre(view.shown_position(u.uid))
	return Rect2(brow(view, u) + Vector2(-0.22, 0.08) * m, Vector2(0.44, 0.46) * m)


## Who is worth a name over the head: whoever leads, whoever is in danger, and whoever was just tapped.
static func named(u: CombatUnit) -> bool:
	return u.team == 0 and u.active() and (u.leader or in_danger(u) or SquadCard.looked_at(u.uid))


static func in_danger(u: CombatUnit) -> bool:
	return u.ratio() < SquadCard.LOW or u.panic > 0.0


## A thin bar, and only for somebody who has lost something. The name stands on top of it; no width means no name, and a bar on
## its own stays right over the head: hung anywhere else it would say nothing about whom it belongs to.
const PIECES: int = 5                 # of one of ours, and of theirs
const PIECES_FOE: int = 4
const PIECE: Vector2 = Vector2(6, 4)
const GAP: float = 2.0


## How many of so many pieces are left. Whoever lives has one.
static func pieces(share: float, of: int) -> int:
	return clampi(ceili(share * of - 0.001), 1 if share > 0.0 else 0, of)


static func plate(c: CanvasItem, view: ArenaView, u: CombatUnit, spot: Dictionary, name_wide: float, name_size: int) -> void:
	var lower: Vector2 = brow(view, u) - (spot["anchor"] as Vector2)
	var at: Vector2 = (spot["at"] as Vector2) + lower if name_wide > 0.0 else brow(view, u) - Vector2(0, 5.5)
	var own: bool = u.team == 0
	var share: float = clampf(u.ratio(), 0.0, 1.0)
	if share < 0.995 and ArenaView.numbers:
		var n: int = PIECES if own else PIECES_FOE
		var w: float = n * (PIECE.x + GAP) - GAP
		c.draw_rect(Rect2(at.x - w / 2.0 - 1.0, at.y - PIECE.y / 2.0 - 1.0, w + 2.0, PIECE.y + 2.0), Color(0.04, 0.04, 0.05, 0.85))
		var left: int = pieces(share, n)
		for i: int in n:
			c.draw_rect(Rect2(at.x - w / 2.0 + i * (PIECE.x + GAP), at.y - PIECE.y / 2.0, PIECE.x, PIECE.y),
				(UiKit.RED if not own or share < SquadCard.LOW else UiKit.TEXT) if i < left else Color(1, 1, 1, 0.14))
	if name_wide > 0.0:
		var color: Color = UiKit.RED if in_danger(u) else UiKit.GOLD if u.leader else UiKit.TEXT
		var from: Vector2 = Vector2(at.x - name_wide / 2.0 + 2.0, at.y - (5.0 if share < 0.995 else 0.0))
		c.draw_string_outline(UiKit.font("strong"), from, u.label, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, 4, Color(0.03, 0.04, 0.06))
		c.draw_string(UiKit.font("strong"), from, u.label, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, color)


## What somebody will not do, or what is wrong with them: a few letters over the plate. The squad's own stand on their strips as
## well, so a word that finds no place right there is left out instead of being hung somewhere else on a string.
static func tags(c: CanvasItem, view: ArenaView, plates: Dictionary, taken: Array[Rect2], faces: Array[Rect2], inside: Vector2) -> void:
	var f: Font = UiKit.font("strong")
	var full: Array[Rect2] = taken + faces
	for u: CombatUnit in view.sim.units:
		if not u.active() or u.tag == "" or u.boss or u.hidden:
			continue
		var words: String = SquadCard.tag_word(u.tag)
		var head: Vector2 = brow(view, u) - Vector2(0, 2)
		if plates.has(u.uid) and (named(u) or u.ratio() < 0.995):
			head.y -= 21.0 if named(u) else 7.0
		var w: float = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 4.0
		var found: Array = TacticalSwipeOverlay.settle(Rect2(head.x - w / 2.0, head.y - 16.0, w, 15.0), [Vector2.ZERO, Vector2(0, -15), Vector2(w * 0.45, -3), Vector2(-w * 0.45, -3), Vector2(0, -30)], full, inside)
		if not found[0]:
			continue
		var at: Rect2 = found[1]
		full.append(at)
		c.draw_string_outline(f, at.position + Vector2(2, 12), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.03, 0.04, 0.06))
		c.draw_string(f, at.position + Vector2(2, 12), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, SquadCard.tag_color(u.tag))
