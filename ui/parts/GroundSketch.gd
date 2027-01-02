class_name GroundSketch extends Control
## A floor as your people know it: the ground along the way they went, drawn from what they told, with the way itself, where somebody fell,
## the camp, and your own marks. A tap says where on it the finger was.

signal tapped(at: Vector2)               # in metres

const SEES: float = 8.5                  # metres to both sides of the way
const PAPER: Color = Color("c9b794")
const WOOD: Color = Color("6c7350")
const ROCK: Color = Color("857a6d")
const WATER: Color = Color("6b93a0")
const WALL: Color = Color("4b3529")
const INK: Color = Color("2a1a14")
const BLOOD: Color = Color("8d2618")

var row: Dictionary = {}
var marked: Vector2 = Vector2.INF        # where a new mark would go
var _bp: FloorBlueprint
var _ground: ImageTexture
var _line: PackedVector2Array = []


static func make(bp: FloorBlueprint, kept: Dictionary) -> GroundSketch:
	var g: GroundSketch = GroundSketch.new()
	g._bp = bp
	g.row = kept
	g.clip_contents = true
	g.accessibility_name = "The map of Floor %d" % bp.floor_number
	var way: Array = kept.get("way", [])
	for i: int in range(0, way.size() - 1, 2):
		g._line.append(Vector2(way[i], way[i + 1]) / 10.0)
	g._ground = g._picture()
	return g


func _picture() -> ImageTexture:
	var l: Country = _bp.land
	var seen: PackedByteArray = []
	seen.resize(l.wide * l.deep)
	var r: int = ceili(SEES / Country.CELL)
	for p: Vector2 in _line:
		var cx: int = int(p.x / Country.CELL)
		var cy: int = int(p.y / Country.CELL)
		for y: int in range(maxi(0, cy - r), mini(l.deep, cy + r + 1)):
			for x: int in range(maxi(0, cx - r), mini(l.wide, cx + r + 1)):
				var far: float = Vector2(x - cx, y - cy).length() / r
				if far < 1.0:
					var i: int = y * l.wide + x
					seen[i] = maxi(seen[i], roundi(255.0 * clampf((1.0 - far) * 3.5, 0.0, 1.0)))
	var img: Image = Image.create(l.wide, l.deep, false, Image.FORMAT_RGBA8)
	for y: int in l.deep:
		for x: int in l.wide:
			var i: int = y * l.wide + x
			if seen[i] == 0:
				continue
			var k: int = l.solid[i]
			var c: Color = PAPER if k == Country.OPEN else [PAPER, WOOD, ROCK, WATER, WALL][mini(k, 4)]
			if k != Country.OPEN and y + 1 < l.deep and l.solid[i + l.wide] == Country.OPEN:
				c = c.darkened(0.45)         # the foot of it, as a pen would draw it
			elif k == Country.OPEN and l.trod[i] > 0:
				c = c.lightened(0.14)
			c.a = seen[i] / 255.0
			img.set_pixel(x, y, c)
	img.resize(l.wide * 3, l.deep * 3, Image.INTERPOLATE_CUBIC)      # soft corners: a pen does not draw in squares
	return ImageTexture.create_from_image(img)


func _scale() -> float:
	return minf(size.x / _bp.size.x, size.y / _bp.size.y)


func _corner() -> Vector2:
	return (size - _bp.size * _scale()) * 0.5


func to_map(p: Vector2) -> Vector2:
	return _corner() + p * _scale()


func _gui_input(e: InputEvent) -> void:
	var b: InputEventMouseButton = e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var at: Vector2 = (b.position - _corner()) / _scale()
		if Rect2(Vector2.ZERO, _bp.size).has_point(at):
			tapped.emit(at)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("171213"))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	draw_texture_rect(_ground, Rect2(_corner(), _bp.size * _scale()), false)
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.LINE, false, 2.0)
	if _line.size() >= 2:
		_the_way()
	var c: Dictionary = row.get("camp", {})
	if not c.is_empty():
		_sign("flare", to_map(c["at"]), UiKit.GOLD)
	for f: Array in row.get("fell", []):
		var p: Vector2 = to_map(Vector2(f[0], f[1]) / 10.0)
		for s: float in [-1.0, 1.0]:
			draw_line(p + Vector2(-5, -5 * s), p + Vector2(5, 5 * s), Color(INK, 0.9), 5.0, true)
			draw_line(p + Vector2(-5, -5 * s), p + Vector2(5, 5 * s), UiKit.PAPER, 2.5, true)
		_written(str(f[2]), p + Vector2(0, 18), UiKit.PAPER)
	var pins: Array = row.get("pins", [])
	for i: int in pins.size():
		_flag(to_map(Vector2(pins[i][0], pins[i][1]) / 10.0), str(i + 1), UiKit.MARK)
	if marked != Vector2.INF:
		_flag(to_map(marked), "?", UiKit.GOLD)


## A broken line with a point now and then, from where they came in to where it ended.
func _the_way() -> void:
	var pts: PackedVector2Array = []
	for i: int in _line.size():              # rounded off, so that it reads as walked and not as measured
		var a: Vector2 = _line[maxi(0, i - 1)]
		var b: Vector2 = _line[mini(_line.size() - 1, i + 1)]
		pts.append(to_map((a + _line[i] * 2.0 + b) / 4.0))
	var run: float = 0.0
	var since: float = 0.0
	for i: int in pts.size() - 1:
		var d: float = pts[i].distance_to(pts[i + 1])
		var dir: Vector2 = (pts[i + 1] - pts[i]).normalized()
		var s: float = 0.0
		while s < d:
			var n: float = minf(d, s + 7.0 - fmod(run, 7.0))
			if int(run / 7.0) % 3 != 2:
				draw_line(pts[i] + dir * s, pts[i] + dir * n, BLOOD, 3.0, true)
			run += maxf(0.01, n - s)
			s = maxf(s + 0.01, n)
		since += d
		if since > 90.0 and d > 1.0:
			since = 0.0
			var p: Vector2 = pts[i + 1]
			draw_colored_polygon(PackedVector2Array([p + dir * 9.0, p - dir * 4.0 + dir.orthogonal() * 6.0, p - dir * 4.0 - dir.orthogonal() * 6.0]), BLOOD)
	draw_circle(pts[0], 8.0, INK)
	draw_circle(pts[0], 5.5, UiKit.BLUE)
	draw_circle(pts[-1], 8.0, INK)
	draw_circle(pts[-1], 5.5, UiKit.GREEN if row.get("outcome", "") == "clear" else UiKit.RED)


func _sign(id: String, p: Vector2, color: Color) -> void:
	draw_circle(p, 14.0, Color(INK, 0.92))
	draw_texture_rect(UiKit.glyph_texture(id), Rect2(p - Vector2(10, 10), Vector2(20, 20)), false, color)


func _flag(p: Vector2, text: String, color: Color) -> void:
	draw_line(p, p + Vector2(0, -24), INK, 4.0, true)
	draw_line(p, p + Vector2(0, -24), color, 2.0, true)
	draw_rect(Rect2(p + Vector2(0, -25), Vector2(19, 16)), INK)
	draw_rect(Rect2(p + Vector2(1, -24), Vector2(17, 14)), color)
	draw_string(UiKit.font("mono"), p + Vector2(5, -12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)


func _written(text: String, p: Vector2, color: Color) -> void:
	var font: Font = UiKit.font("strong")
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	p.x = clampf(p.x - wide * 0.5, 4.0, size.x - wide - 4.0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, INK)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
