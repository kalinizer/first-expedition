class_name BossBar extends Control
## The boss across the top: health cut into tenths, a heavier cut where he changes, and one marker for
## every part of him that can still be broken.

var sim: CombatSimulator
var _trail: float = 1.0            # health a moment ago, so a big hit can be seen leaving
var _broke: Dictionary = {}        # part id -> seconds since it broke
var _seen: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(200, 62)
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
	var dark: Color = Color(UiKit.SLATE, 0.80)
	var none: Color = Color(UiKit.SLATE, 0.0)
	draw_rect(Rect2(0, -8, w, 74), dark)
	for side: float in [0.0, w]:                 # the shade runs out to both sides instead of ending in a box
		var out: float = side + (46.0 if side > 0.0 else -46.0)
		draw_polygon(PackedVector2Array([Vector2(side, -8), Vector2(out, -8), Vector2(out, 66), Vector2(side, 66)]), PackedColorArray([dark, none, none, dark]))
	draw_texture_rect(UiKit.glyph_texture("crown"), Rect2(0, -1, 20, 20), false, UiKit.RED if b.enraged else UiKit.GOLD)
	draw_string(UiKit.font("title"), Vector2(27, 16), b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, UiKit.TEXT)
	if b.enraged:
		draw_string(UiKit.font("strong"), Vector2(0, 16), "Raging", HORIZONTAL_ALIGNMENT_RIGHT, w, 17, UiKit.RED)
	var bar: Rect2 = Rect2(0, 22, w, 13)
	draw_rect(bar, Color(0.02, 0.03, 0.05, 0.95))
	draw_rect(Rect2(bar.position, Vector2(w * clampf(_trail, 0.0, 1.0), 13)), Color("ffd0d8"))
	draw_rect(Rect2(bar.position, Vector2(w * clampf(b.ratio(), 0.0, 1.0), 13)), UiKit.RED)
	draw_rect(Rect2(0, 22, w * clampf(b.ratio(), 0.0, 1.0), 3), UiKit.RED.lightened(0.3))
	for i: int in range(1, 10):
		draw_rect(Rect2(w * i / 10.0 - 0.5, 22, 1, 13), Color(UiKit.SLATE, 0.75))
	draw_rect(Rect2(w * 0.5 - 1.5, 19, 3, 19), UiKit.TEXT if not b.enraged else UiKit.FAINT)
	var list: Array[Dictionary] = parts(sim)
	if list.is_empty():
		return
	var f: Font = UiKit.font("label")
	var cell: float = (w - 8.0 * (list.size() - 1)) / list.size()
	for i: int in list.size():
		var p: Dictionary = list[i]
		var x: float = i * (cell + 8.0)
		if p["broken"] and not _seen.get(p["id"], false):
			_broke[p["id"]] = 0.0
		_seen[p["id"]] = p["broken"]
		var hot: float = clampf(1.0 - float(_broke.get(p["id"], 9.0)) / 1.2, 0.0, 1.0)
		var c: Color = UiKit.GREEN.lerp(Color.WHITE, hot) if p["broken"] else Color("d9ab78")
		_marker(Vector2(x + 6, 51), p["broken"], c)
		draw_string(f, Vector2(x + 16, 50), p["name"], HORIZONTAL_ALIGNMENT_LEFT, cell - 16, 14, c if p["broken"] else UiKit.SOFT)
		if p["broken"]:
			draw_string(f, Vector2(x + 16, 62), "broken", HORIZONTAL_ALIGNMENT_LEFT, cell - 16, 13, UiKit.GREEN)
		else:
			draw_rect(Rect2(x + 16, 55, cell - 18, 4), Color(0.02, 0.03, 0.05, 0.95))
			draw_rect(Rect2(x + 16, 55, (cell - 18) * float(p["share"]), 4), c)


## A diamond, split in two once the part is broken.
func _marker(at: Vector2, broken: bool, c: Color) -> void:
	var r: float = 5.5
	if not broken:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), c)
		return
	draw_colored_polygon(PackedVector2Array([at + Vector2(-1.5, -r), at + Vector2(-0.5, -1), at + Vector2(-2, 1), at + Vector2(-1.5, r), at + Vector2(-r - 1, 0)]), c)
	draw_colored_polygon(PackedVector2Array([at + Vector2(1.5, -r + 1), at + Vector2(r + 1, 1), at + Vector2(1.5, r), at + Vector2(0.5, 1.5), at + Vector2(2, -0.5)]), c)
