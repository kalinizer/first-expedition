class_name Unseen extends RefCounted
## What the squad has laid eyes on, as a picture over the whole place that the ground, the trees, the walls and the water all
## read: black where nobody has looked. It is worked out from where they have walked (Explore.trail), so a fight that is taken
## up again knows what was known.

const TEXEL: float = 1.0
const RAYS: int = 56

var picture: ImageTexture
var chart: ImageTexture                  # the same, coloured, for the map in the corner
var area: Rect2                          # what the picture covers, in metres
var _land: Country
var _img: Image
var _map: Image
var _goal: PackedByteArray               # what a texel is on its way to
var _now: PackedFloat32Array
var _rising: Dictionary = {}
var _wide: int
var _deep: int
var _walked: int = 0


func _init(land: Country, over: Rect2) -> void:
	_land = land
	area = over
	_wide = ceili(over.size.x / TEXEL)
	_deep = ceili(over.size.y / TEXEL)
	area.size = Vector2(_wide, _deep) * TEXEL
	_goal.resize(_wide * _deep)
	_now.resize(_wide * _deep)
	_img = Image.create(_wide, _deep, false, Image.FORMAT_L8)
	_map = Image.create(land.wide, land.deep, false, Image.FORMAT_RGBA8)
	picture = ImageTexture.create_from_image(_img)
	chart = ImageTexture.create_from_image(_map)


func at(p: Vector2) -> float:
	var x: int = floori((p.x - area.position.x) / TEXEL)
	var y: int = floori((p.y - area.position.y) / TEXEL)
	return _now[y * _wide + x] if x >= 0 and y >= 0 and x < _wide and y < _deep else 0.0


## Every new square somebody has stood on since the last look, and the dark going away where it has to.
func follow(sim: CombatSimulator, delta: float) -> void:
	var trail: Array = sim.tour["trail"]
	var fresh: bool = _walked < trail.size()
	while _walked < trail.size():
		var square: int = trail[_walked]
		_walked += 1
		_look(_land.beside((Vector2(square % 1000, square / 1000) + Vector2(0.5, 0.5)) * Explore.TRAIL, _nearby(sim, square)))
	if fresh:
		chart.update(_map)
	if _rising.is_empty():
		return
	var step: float = delta * 2.6 if delta > 0.0 else 1.0
	for i: int in _rising.keys():
		_now[i] = move_toward(_now[i], _goal[i] / 255.0, step)
		_img.set_pixel(i % _wide, i / _wide, Color(_now[i], _now[i], _now[i]))
		if is_equal_approx(_now[i], _goal[i] / 255.0):
			_rising.erase(i)
	picture.update(_img)


## A square of two metres may have a wall through it. They stood on the open side.
func _nearby(_sim: CombatSimulator, square: int) -> Vector2:
	return Vector2(_land.nearest((Vector2(square % 1000, square / 1000) + Vector2(0.5, 0.5)) * Explore.TRAIL)) + Vector2(0.5, 0.5)


func _look(from: Vector2) -> void:
	_mark(from, 1.0)
	for r: int in RAYS:
		var dir: Vector2 = Vector2.from_angle(TAU * r / RAYS)
		var behind: float = 0.0
		var d: float = 0.5
		while d < Explore.EYES + 1.0:
			var p: Vector2 = from + dir * d
			var k: int = _land.at(p)
			if k != Country.OPEN and k != Country.WATER:
				behind += 0.5
				if behind > (0.6 if k == Country.WALL else 2.2):
					break
			_mark(p, clampf((Explore.EYES + 1.0 - d) / 2.5, 0.0, 1.0))
			d += 0.5


func _mark(p: Vector2, much: float) -> void:
	var x: int = floori((p.x - area.position.x) / TEXEL)
	var y: int = floori((p.y - area.position.y) / TEXEL)
	if x < 0 or y < 0 or x >= _wide or y >= _deep:
		return
	var i: int = y * _wide + x
	if _goal[i] < int(much * 255.0):
		_goal[i] = int(much * 255.0)
		_rising[i] = true
	if much > 0.3:
		var cx: int = floori(p.x / Country.CELL)
		var cy: int = floori(p.y / Country.CELL)
		for oy: int in range(cy - 1, cy + 2):
			for ox: int in range(cx - 1, cx + 2):
				if ox >= 0 and oy >= 0 and ox < _land.wide and oy < _land.deep:
					var c: int = oy * _land.wide + ox
					_map.set_pixel(ox, oy, [Color("b9a27c") if _land.trod[c] == 0 else Color("cdb891"), Color("5d6b45"), Color("7d766f"), Color("4f7f93"), Color("4a3226")][_land.solid[c]].lightened(0.16 * _land.rise(Vector2(ox, oy) * Country.CELL)))
