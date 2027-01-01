class_name BossBar extends Control
## The boss across the top, on nothing but its own outline: the name, health cut into tenths with a heavier cut where he changes,
## and one marker for every part of him that can still be broken.

const TALL: float = 45.0
const BAR: Rect2 = Rect2(0, 19, 0, 8)

var sim: CombatSimulator
var _trail: float = 1.0            # health a moment ago, so a big hit can be seen leaving
var _broke: Dictionary = {}        # part id -> seconds since it broke
var _seen: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(200, TALL)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	if sim != null and sim.the_boss() != null:
		_trail = maxf(sim.the_boss().ratio(), move_toward(_trail, sim.the_boss().ratio(), delta * 0.22))
	for id: String in _broke:
		_broke[id] = float(_broke[id]) + delta
	queue_redraw()


## Everything that can be broken, the shield included, as {id, name, share, broken}.
static func parts(s: CombatSimulator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in s.boss_parts:
		var hp: float = float(p["hp"])
		if str(p.get("hit", "")) == "guard":
			hp = s.the_boss().guard        # the shield soaks its own damage and is the one source of truth
		out.append({"id": str(p["id"]), "name": str(p["name"]), "share": clampf(hp / float(p["max_hp"]), 0.0, 1.0), "broken": bool(p["broken"])})
	if out.is_empty() and s.the_boss() != null and s.the_boss().guard_max > 0.0:
		var b: CombatUnit = s.the_boss()
		out.append({"id": "guard", "name": "Gate shield", "share": b.guard / b.guard_max, "broken": b.guard <= 0.0})
	return out


func _draw() -> void:
	if sim == null or sim.the_boss() == null:
		return
	var b: CombatUnit = sim.the_boss()
	var w: float = size.x
	draw_texture_rect(UiKit.glyph_texture("crown"), Rect2(0, -1, 17, 17), false, UiKit.RED if b.enraged else UiKit.GOLD)
	_words("title", Vector2(22, 14), b.label, 17, UiKit.TEXT, w * 0.75)
	if b.enraged:
		_words("strong", Vector2(w * 0.75, 14), "Raging", 15, UiKit.RED, w * 0.25, HORIZONTAL_ALIGNMENT_RIGHT)
	var y: float = BAR.position.y
	var h: float = BAR.size.y
	draw_rect(Rect2(-1.5, y - 1.5, w + 3.0, h + 3.0), Color(0.02, 0.02, 0.03, 0.92))
	var left: int = FightLettering.pieces(b.ratio(), 10)
	var lost: int = FightLettering.pieces(_trail, 10)
	for i: int in 10 if ArenaView.numbers else 0:      # ten thick pieces, the ones just lost pale for a moment
		draw_rect(Rect2(w * i / 10.0 + 1.0, y, w / 10.0 - 2.0, h), UiKit.RED if i < left else Color("ff9a80") if i < lost else Color(1, 1, 1, 0.1))
	draw_rect(Rect2(w * 0.5 - 1.5, y - 2.5, 3, h + 5.0), UiKit.TEXT if not b.enraged else UiKit.FAINT)
	var list: Array[Dictionary] = parts(sim)
	if list.is_empty():
		return
	var cell: float = (w - 12.0 * (list.size() - 1)) / list.size()
	for i: int in list.size():
		var p: Dictionary = list[i]
		var x: float = i * (cell + 12.0)
		if p["broken"] and not _seen.get(p["id"], false):
			_broke[p["id"]] = 0.0
		_seen[p["id"]] = p["broken"]
		var hot: float = clampf(1.0 - float(_broke.get(p["id"], 9.0)) / 1.2, 0.0, 1.0)
		var c: Color = UiKit.GREEN.lerp(Color.WHITE, hot) if p["broken"] else Color("d9ab78")
		_marker(Vector2(x + 5, 37), p["broken"], c)
		_words("strong", Vector2(x + 14, 41), str(p["name"]) + (" broken" if p["broken"] else ""), 14, c if p["broken"] else UiKit.TEXT, cell - 14.0)
		if not p["broken"]:
			draw_rect(Rect2(x + 13, 43, cell - 14, 4), Color(0.02, 0.02, 0.03, 0.85))
			draw_rect(Rect2(x + 14, 44, (cell - 16) * float(p["share"]), 2), c)


## Outlined, and small enough to be whole: half a name says nothing about where to strike.
func _words(font: String, at: Vector2, text: String, size_px: int, color: Color, room: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f: Font = FightLettering.roomy(font) if font == "title" else UiKit.font(font)
	var px: int = FightLettering.fitting(f, text, UiKit.pt(size_px), room)
	draw_string_outline(f, at, text, align, room, px, 5, Color(UiKit.SLATE, 0.9))
	draw_string(f, at, text, align, room, px, color)


## A diamond, split in two once the part is broken.
func _marker(at: Vector2, broken: bool, c: Color) -> void:
	var r: float = 5.0
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r - 2.5), at + Vector2(r + 2.5, 0), at + Vector2(0, r + 2.5), at + Vector2(-r - 2.5, 0)]), Color(UiKit.SLATE, 0.85))
	if not broken:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), c)
		return
	draw_colored_polygon(PackedVector2Array([at + Vector2(-1.5, -r), at + Vector2(-0.5, -1), at + Vector2(-2, 1), at + Vector2(-1.5, r), at + Vector2(-r - 1, 0)]), c)
	draw_colored_polygon(PackedVector2Array([at + Vector2(1.5, -r + 1), at + Vector2(r + 1, 1), at + Vector2(1.5, r), at + Vector2(0.5, 1.5), at + Vector2(2, -0.5)]), c)
