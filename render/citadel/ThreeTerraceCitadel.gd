@tool
class_name ThreeTerraceCitadel extends Node3D
## The compact settlement: three terraces climbing away from the camera, walls waist-high so nobody is
## ever hidden. Built from code so that the layout is one readable list instead of a hundred nodes;
## @tool makes it show in the editor too.

const LOW: float = 0.0
const MID: float = 1.5
const HIGH: float = 3.0
const HALF_W: float = 14.0
const Z_LOW_MID: float = 4.4        # the retaining wall between lower and middle
const Z_MID_HIGH: float = -4.6
const STAIR_LOW_X: float = -3.0     # stairs start on the lower level and run up toward -z
const STAIR_HIGH_X: float = 3.2
const STAIR_RUN: float = 2.4
const STAIR_WIDTH: float = 2.6

## Where each station is and how close a dropped hero must land.
const PADS: Dictionary = {
	"plaza": {"at": Vector3(-9.6, LOW, 9.2), "radius": 2.6},
	"memorial": {"at": Vector3(-9.4, LOW, 5.7), "radius": 1.7},
	"yard": {"at": Vector3(1.6, LOW, 9.0), "radius": 3.0},
	"barracks": {"at": Vector3(9.6, LOW, 8.8), "radius": 3.4},
	"mess": {"at": Vector3(-9.0, MID, 0.0), "radius": 2.6},
	"infirmary": {"at": Vector3(-5.2, MID, -2.2), "radius": 1.7},
	"synthesis": {"at": Vector3(0.6, MID, -0.4), "radius": 2.0},
	"smithy": {"at": Vector3(9.0, MID, -0.2), "radius": 3.0},
	"promotion": {"at": Vector3(-2.6, HIGH, -7.4), "radius": 2.6},
}

## Standing places by activity. Heroes take the first free one.
const SPOTS: Dictionary = {
	"Train": [Vector3(-0.4, LOW, 8.4), Vector3(1.6, LOW, 8.2), Vector3(3.6, LOW, 8.4), Vector3(1.0, LOW, 10.6)],
	"Duel": [Vector3(0.6, LOW, 10.4), Vector3(2.4, LOW, 10.4)],
	"Craft": [Vector3(8.0, MID, 0.4), Vector3(10.2, MID, 0.6), Vector3(9.0, MID, 1.6)],
	"Cook": [Vector3(-10.2, MID, -1.0), Vector3(-8.4, MID, -1.0)],
	"Eat": [Vector3(-10.4, MID, 1.0), Vector3(-9.4, MID, 1.9), Vector3(-8.2, MID, 1.0), Vector3(-7.4, MID, 1.9), Vector3(-11.2, MID, 1.9), Vector3(-6.8, MID, 0.8)],
	"Heal": [Vector3(-5.8, MID, -2.0), Vector3(-4.6, MID, -2.0), Vector3(-5.2, MID, -1.0)],
	"Rest": [Vector3(7.4, LOW, 7.8), Vector3(8.9, LOW, 7.8), Vector3(10.4, LOW, 7.8), Vector3(11.9, LOW, 7.8), Vector3(7.4, LOW, 10.6), Vector3(8.9, LOW, 10.6), Vector3(10.4, LOW, 10.6), Vector3(11.9, LOW, 10.6), Vector3(6.0, LOW, 9.4)],
	"Talk": [Vector3(-3.8, LOW, 10.2), Vector3(-2.8, LOW, 10.6), Vector3(4.2, MID, 2.0), Vector3(5.2, MID, 2.4), Vector3(-4.6, LOW, 9.2), Vector3(-1.0, MID, 2.8), Vector3(6.0, LOW, 11.6), Vector3(5.0, LOW, 11.8)],
	"Mourn": [Vector3(-10.4, LOW, 6.8), Vector3(-9.4, LOW, 7.0), Vector3(-8.4, LOW, 6.8), Vector3(-11.2, LOW, 7.2)],
	"Brood": [Vector3(-13.0, LOW, 11.6), Vector3(13.0, MID, 3.4), Vector3(-13.0, MID, 3.2), Vector3(5.2, LOW, 5.6), Vector3(13.0, LOW, 5.6)],
	"Petition": [Vector3(-1.2, HIGH, -5.6), Vector3(0.2, HIGH, -5.8), Vector3(1.4, HIGH, -5.6)],
}

var sun: DirectionalLight3D
var env: Environment
var forge_light: OmniLight3D
var lamps: Array[OmniLight3D] = []
var _relics: MeshInstance3D
var _relic_count: int = 0


func _ready() -> void:
	if get_child_count() == 0:
		_build_terraces()
		_build_facilities()
		_build_lights()
	set_hour(9.0)


static func terrace_of(p: Vector3) -> int:
	return 0 if p.z > Z_LOW_MID else 1 if p.z > Z_MID_HIGH else 2


## Ground height anywhere, stairs included.
static func height_at(x: float, z: float) -> float:
	if absf(x - STAIR_LOW_X) < STAIR_WIDTH / 2.0 and z > Z_LOW_MID and z < Z_LOW_MID + STAIR_RUN:
		return lerpf(MID, LOW, (z - Z_LOW_MID) / STAIR_RUN)
	if absf(x - STAIR_HIGH_X) < STAIR_WIDTH / 2.0 and z > Z_MID_HIGH and z < Z_MID_HIGH + STAIR_RUN:
		return lerpf(HIGH, MID, (z - Z_MID_HIGH) / STAIR_RUN)
	return [LOW, MID, HIGH][terrace_of(Vector3(x, 0, z))]


## Corner points to walk through, stairs included.
static func path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a: int = terrace_of(from)
	var b: int = terrace_of(to)
	var gates: Array = [
		[Vector3(STAIR_LOW_X, LOW, Z_LOW_MID + STAIR_RUN + 0.3), Vector3(STAIR_LOW_X, MID, Z_LOW_MID - 0.3)],
		[Vector3(STAIR_HIGH_X, MID, Z_MID_HIGH + STAIR_RUN + 0.3), Vector3(STAIR_HIGH_X, HIGH, Z_MID_HIGH - 0.3)],
	]
	while a < b:
		out.append_array([gates[a][0], gates[a][1]])
		a += 1
	while a > b:
		a -= 1
		out.append_array([gates[a][1], gates[a][0]])
	out.append(to)
	return out


func _build_terraces() -> void:
	var k: BlockKit = BlockKit.new()
	var w: float = HALF_W * 2.0
	# Ground of each level
	k.floor_rect(Rect2(-HALF_W, Z_LOW_MID, w, 13.0 - Z_LOW_MID), LOW, "dirt")
	k.floor_rect(Rect2(-HALF_W, Z_MID_HIGH, w, Z_LOW_MID - Z_MID_HIGH), MID, "cobble")
	k.floor_rect(Rect2(-HALF_W, -11.5, w, 11.5 + Z_MID_HIGH), HIGH, "flag")
	# Retaining walls with a lip, cut for the stairs
	for row: Array in [[Z_LOW_MID, LOW, MID, STAIR_LOW_X], [Z_MID_HIGH, MID, HIGH, STAIR_HIGH_X]]:
		var gap0: float = float(row[3]) - STAIR_WIDTH / 2.0
		var gap1: float = float(row[3]) + STAIR_WIDTH / 2.0
		for seg: Array in [[-HALF_W, gap0], [gap1, HALF_W]]:
			var mid_x: float = (float(seg[0]) + float(seg[1])) / 2.0
			var len_x: float = float(seg[1]) - float(seg[0])
			k.box(Vector3(mid_x, row[1], float(row[0]) + 0.1), Vector3(len_x, float(row[2]) - float(row[1]), 0.3), "wall", "wall_top", 0.0, 0.55)
			k.box(Vector3(mid_x, row[2], float(row[0]) + 0.08), Vector3(len_x, 0.22, 0.42), "wall_top")
		for x: float in [gap0 - 0.2, gap1 + 0.2]:
			k.box(Vector3(x, row[1], float(row[0]) + 0.1), Vector3(0.55, float(row[2]) - float(row[1]) + 0.75, 0.55), "wall", "wall_top", 0.0, 0.55)
	k.stairs(Vector3(STAIR_LOW_X, LOW, Z_LOW_MID + STAIR_RUN), STAIR_WIDTH, MID - LOW, STAIR_RUN, 6, "wall")
	k.stairs(Vector3(STAIR_HIGH_X, MID, Z_MID_HIGH + STAIR_RUN), STAIR_WIDTH, HIGH - MID, STAIR_RUN, 6, "wall")
	# Trodden paths and weeds
	k.floor_rect(Rect2(-4.2, 6.8, 2.4, 5.2), 0.015, "path")
	k.floor_rect(Rect2(-7.4, 8.4, 12.0, 1.6), 0.012, "path", 0.97)
	k.floor_rect(Rect2(4.4, 9.0, 2.4, 1.6), 0.012, "path", 0.97)
	k.floor_rect(Rect2(-4.2, -0.6, 2.4, 5.0), MID + 0.015, "path")
	k.floor_rect(Rect2(-4.2, -0.9, 13.0, 1.7), MID + 0.012, "path", 0.96)
	k.floor_rect(Rect2(2.1, -2.2, 2.2, 1.6), MID + 0.014, "path")
	var spots: Array = [[-13.0, 12.0, 1.5], [-6.2, 12.4, 1.2], [5.4, 6.2, 1.3], [13.2, 12.3, 1.3], [-13.2, 7.6, 1.0], [-1.0, 12.6, 1.0], [6.4, 12.5, 0.9]]
	for i: int in spots.size():
		k.patch(Vector2(spots[i][0], spots[i][1]), spots[i][2], 0.02 + i * 0.001, "grass", 100 + i)
	k.patch(Vector2(13.0, 3.2), 1.1, MID + 0.02, "grass", 120)
	k.patch(Vector2(-13.0, 3.4), 1.0, MID + 0.02, "grass", 121)
	k.patch(Vector2(10.4, -10.2), 1.6, HIGH + 0.02, "grass", 122)
	k.patch(Vector2(-12.4, -6.2), 1.2, HIGH + 0.02, "grass", 123)
	# The rock it all stands on, and the country around it
	k.box(Vector3(0, -3.0, 13.2), Vector3(w + 1.0, 3.0, 0.5), "cliff", "grass", 0.0, 0.25)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (HALF_W + 0.45), -3.0, 8.9), Vector3(0.9, 3.5, 9.2), "cliff", "wall_top", 0.0, 0.3)
		k.box(Vector3(s * (HALF_W + 0.45), -3.0, -0.1), Vector3(0.9, 5.0, 9.4), "cliff", "wall_top", 0.0, 0.3)
		k.box(Vector3(s * (HALF_W + 0.45), -3.0, -8.2), Vector3(0.9, 6.6, 7.2), "cliff", "wall_top", 0.0, 0.3)
	k.box(Vector3(0, -3.0, -11.8), Vector3(w + 1.8, 7.4, 0.9), "cliff", "wall_top", 0.0, 0.3)
	k.floor_rect(Rect2(-70, -60, 140, 120), -3.0, "grass", 0.62)
	add_child(k.node())
	var trees: BlockKit = BlockKit.new()
	var rng: DeterministicStream = DeterministicStream.new(4812)
	for i: int in 110:
		var p: Vector2 = Vector2(rng.range_f(-44, 44), rng.range_f(-34, 26))
		if absf(p.x) < 17.5 and p.y > -14.5 and p.y < 16.5:
			continue
		trees.pine(Vector3(p.x, -3.0, p.y), rng.range_f(2.6, 4.8))
	for i: int in 26:
		var p: Vector2 = Vector2(rng.range_f(-34, 34), rng.range_f(-24, 24))
		if absf(p.x) > 17.0 or p.y > 15.5:
			trees.rock(Vector3(p.x, -3.0, p.y), rng.range_f(0.6, 1.8), 300 + i)
	add_child(trees.node())


## Low walls around three sides, open toward the camera.
func _room(k: BlockKit, c: Vector3, w: float, d: float, floor_tile: String, wall: String, h: float = 0.95) -> void:
	k.box(c + Vector3(0, 0, 0), Vector3(w, 0.06, d), floor_tile)
	k.box(c + Vector3(0, 0, -d / 2.0), Vector3(w + 0.3, h, 0.3), wall, "wall_top")
	for s: float in [-1.0, 1.0]:
		k.box(c + Vector3(s * w / 2.0, 0, -d * 0.12), Vector3(0.3, h, d * 0.76), wall, "wall_top")
		k.box(c + Vector3(s * w / 2.0, 0, -d / 2.0), Vector3(0.5, h + 0.9, 0.5), "logs", "planks")
		k.box(c + Vector3(s * w / 2.0, 0, d * 0.28), Vector3(0.42, h + 0.25, 0.42), "logs", "planks")


func _build_facilities() -> void:
	var k: BlockKit = BlockKit.new()
	# Summoning Plaza
	var p: Vector3 = PADS["plaza"]["at"]
	k.drum(p, 2.9, 2.75, 0.14, "wall", "flag", 16)
	k.drum(p + Vector3(0, 0.14, 0), 2.35, 2.25, 0.12, "wall", "flag", 16)
	k.seal(p + Vector3(0, 0.275, 0), 1.7, "rune", 0.9)
	for a: int in 4:
		var q: Vector3 = p + Vector3(cos(TAU * (a + 0.5) / 4.0), 0, sin(TAU * (a + 0.5) / 4.0)) * 2.75
		k.box(q, Vector3(0.5, 1.5, 0.5), "wall", "wall_top")
		k.box(q + Vector3(0, 1.5, 0), Vector3(0.26, 0.26, 0.26), "rune", "rune", 1.0)
	# Memorial Archive: a stone rack against the terrace wall
	p = PADS["memorial"]["at"]
	k.box(p + Vector3(0, 0, 0.2), Vector3(5.0, 0.12, 1.6), "flag")
	k.box(p + Vector3(0, 0, -0.75), Vector3(5.0, 1.9, 0.4), "iron", "wall_top")
	for i: int in 5:
		k.box(p + Vector3(-2.0 + i, 0.55, -0.5), Vector3(0.62, 1.05, 0.12), "logs", "iron", 0.0, 0.4)
	for s: float in [-1.0, 1.0]:
		k.drum(p + Vector3(s * 2.7, 0, -0.1), 0.2, 0.14, 0.8, "iron", "gold", 6)
		k.box(p + Vector3(s * 2.7, 0.8, -0.1), Vector3(0.14, 0.2, 0.14), "gold", "gold", 1.0)
	# Training Yard
	p = PADS["yard"]["at"]
	k.floor_rect(Rect2(p.x - 3.4, p.z - 2.4, 6.8, 4.9), 0.03, "mud", 1.25)
	for x: float in [-3.4, 3.4]:
		for z: float in [-2.4, 0.0, 2.4]:
			k.drum(p + Vector3(x, 0, z), 0.14, 0.12, 0.85, "logs", "planks", 6)
		k.box(p + Vector3(x, 0.5, 0), Vector3(0.1, 0.12, 4.8), "planks")
	k.box(p + Vector3(0, 0.5, -2.4), Vector3(6.8, 0.12, 0.1), "planks")
	for i: int in 3:
		var d: Vector3 = p + Vector3(-2.0 + i * 2.0, 0, -1.7)
		k.drum(d, 0.1, 0.1, 1.5, "logs", "", 6)
		k.drum(d + Vector3(0, 0.6, 0), 0.3, 0.26, 0.65, "canvas", "hay", 8)
		k.drum(d + Vector3(0, 1.32, 0), 0.2, 0.17, 0.3, "canvas", "canvas", 8)
		k.box(d + Vector3(0, 1.05, 0), Vector3(1.1, 0.1, 0.1), "planks")
	k.box(p + Vector3(2.7, 0, 1.6), Vector3(0.8, 0.6, 0.6), "hay", "hay")
	k.box(p + Vector3(2.2, 0, 2.0), Vector3(0.6, 0.5, 0.6), "hay", "hay")
	# Barracks: eight beds
	p = PADS["barracks"]["at"]
	_room(k, p, 7.4, 6.4, "planks", "logs")
	for i: int in 8:
		var bed: Vector3 = p + Vector3(-2.7 + (i % 4) * 1.8, 0.06, -2.1 if i < 4 else 0.7)
		k.box(bed, Vector3(1.0, 0.32, 1.9), "logs", "linen")
		k.box(bed + Vector3(0, 0.32, 0.3), Vector3(1.04, 0.08, 1.2), "canvas_red" if i % 3 == 0 else "canvas", "")
		k.box(bed + Vector3(0, 0.32, -0.7), Vector3(0.7, 0.14, 0.36), "linen")
		k.box(bed + Vector3(0, 0, -0.98), Vector3(1.06, 0.72, 0.1), "planks")
	# Mess Hall
	p = PADS["mess"]["at"]
	_room(k, p + Vector3(0.1, 0, 0.1), 7.0, 5.6, "planks", "wall")
	for i: int in 2:
		var t: Vector3 = p + Vector3(-1.6 + i * 3.0, 0.06, 1.45)
		k.box(t + Vector3(0, 0.5, 0), Vector3(2.3, 0.1, 0.75), "planks")
		for x: float in [-0.9, 0.9]:
			k.box(t + Vector3(x, 0, 0), Vector3(0.12, 0.5, 0.5), "logs")
		k.drum(t + Vector3(-0.4, 0.6, 0.1), 0.14, 0.18, 0.1, "linen", "hay", 6)
		k.drum(t + Vector3(0.5, 0.6, -0.1), 0.14, 0.18, 0.1, "linen", "mud", 6)
	k.box(p + Vector3(-0.4, 0.06, -2.1), Vector3(1.9, 0.85, 0.9), "wall", "iron")
	k.box(p + Vector3(-0.4, 0.1, -1.66), Vector3(0.8, 0.45, 0.06), "coal", "", 1.0)
	k.drum(p + Vector3(-0.4, 0.91, -2.1), 0.36, 0.44, 0.42, "iron", "mud", 8)
	k.drum(p + Vector3(-2.6, 0.06, -2.0), 0.42, 0.42, 0.85, "logs", "planks", 8)
	k.drum(p + Vector3(-1.9, 0.06, -2.3), 0.34, 0.34, 0.7, "logs", "water", 8)
	for x: float in [-0.55, 0.65]:       # cots
		var cot: Vector3 = PADS["infirmary"]["at"] + Vector3(x, 0, -0.9)
		k.box(cot, Vector3(0.85, 0.3, 1.7), "logs", "linen")
		k.box(cot + Vector3(0, 0.3, -0.6), Vector3(0.6, 0.12, 0.3), "linen")
	# Synthesis Pad: in the middle of everything, on purpose
	p = PADS["synthesis"]["at"]
	k.drum(p, 2.1, 2.0, 0.16, "iron", "iron", 12)
	k.seal(p + Vector3(0, 0.17, 0), 1.5, "rune_violet", 0.9)
	for s: float in [-1.0, 1.0]:
		k.box(p + Vector3(s * 1.95, 0, -0.5), Vector3(0.45, 2.1, 0.45), "iron", "iron")
		k.box(p + Vector3(s * 1.65, 2.1, -0.5), Vector3(1.05, 0.3, 0.5), "iron", "iron")
		k.box(p + Vector3(s * 1.95, 1.1, -0.26), Vector3(0.2, 0.5, 0.05), "rune_violet", "", 1.0)
	# Smithy
	p = PADS["smithy"]["at"]
	_room(k, p, 7.2, 5.4, "flag", "wall")
	k.box(p + Vector3(1.7, 0.06, -1.7), Vector3(2.2, 1.0, 1.4), "wall", "iron")
	k.box(p + Vector3(1.7, 0.36, -0.98), Vector3(1.1, 0.5, 0.08), "coal", "", 1.0)
	k.box(p + Vector3(1.7, 1.06, -1.7), Vector3(1.4, 0.06, 0.8), "coal", "coal", 1.0)
	k.box(p + Vector3(1.7, 1.06, -2.2), Vector3(1.0, 1.9, 0.6), "wall", "coal")
	k.drum(p + Vector3(-0.2, 0.06, 0.1), 0.34, 0.3, 0.45, "logs", "planks", 8)
	k.box(p + Vector3(-0.2, 0.5, 0.1), Vector3(0.85, 0.24, 0.34), "iron", "wall_top")
	k.box(p + Vector3(-0.2, 0.42, 0.1), Vector3(0.4, 0.12, 0.26), "iron")
	k.box(p + Vector3(-2.6, 0.06, -2.2), Vector3(1.6, 1.3, 0.2), "planks")
	for i: int in 4:
		k.box(p + Vector3(-3.1 + i * 0.36, 0.5, -2.05), Vector3(0.09, 0.85, 0.05), "wall_top")
	k.drum(p + Vector3(-1.2, 0.06, -2.0), 0.38, 0.38, 0.75, "logs", "water", 8)
	k.box(p + Vector3(2.9, 0.06, 0.6), Vector3(0.8, 0.5, 0.8), "logs", "coal")
	# Promotion Chamber: no window, one door
	p = PADS["promotion"]["at"] + Vector3(0, 0, -1.6)
	k.box(p, Vector3(5.6, 2.5, 3.0), "iron", "wall_top", 0.0, 0.5)
	k.box(p + Vector3(0, 2.5, 0), Vector3(4.6, 0.5, 2.2), "iron", "wall_top")
	k.box(p + Vector3(0, 0, 1.45), Vector3(2.6, 2.1, 0.3), "wall", "wall_top", 0.0, 0.6)
	k.box(p + Vector3(-0.52, 0, 1.6), Vector3(0.98, 1.85, 0.12), "iron", "gold")
	k.box(p + Vector3(0.52, 0, 1.6), Vector3(0.98, 1.85, 0.12), "iron", "gold")
	k.box(p + Vector3(0, 0, 1.67), Vector3(0.06, 1.85, 0.04), "gold", "gold", 0.8)
	for s: float in [-1.0, 1.0]:
		k.drum(p + Vector3(s * 2.9, 0, 1.2), 0.5, 0.42, 3.0, "wall", "wall_top", 8)
		k.box(p + Vector3(s * 2.9, 3.0, 1.2), Vector3(0.3, 0.3, 0.3), "gold", "gold", 1.0)
		k.box(p + Vector3(s * 1.95, 0.6, 1.53), Vector3(0.5, 1.5, 0.06), "canvas_red")
	k.floor_rect(Rect2(p.x - 1.1, p.z + 1.7, 2.2, 2.0), HIGH + 0.02, "canvas_red", 0.9)
	# The rest of the High Keep is empty, and looks it
	k.box(Vector3(8.6, HIGH, -8.6), Vector3(5.6, 0.5, 0.35), "wall", "wall_top")
	k.box(Vector3(11.3, HIGH, -7.4), Vector3(0.35, 0.9, 2.6), "wall", "wall_top")
	k.box(Vector3(5.9, HIGH, -7.7), Vector3(0.35, 0.35, 1.6), "wall", "wall_top")
	for i: int in 7:
		k.rock(Vector3(6.6 + (i * 37 % 40) / 9.0, HIGH, -6.0 - (i * 23 % 30) / 12.0), 0.22 + 0.05 * (i % 4), 40 + i)
	k.box(Vector3(-9.8, HIGH, -8.4), Vector3(2.4, 0.6, 1.4), "planks", "canvas")
	for i: int in 3:
		k.box(Vector3(-10.5 + i * 0.7, HIGH + 0.6, -8.5), Vector3(0.16, 0.16 + 0.05 * i, 0.16), "gold" if i == 1 else "bone")
	# Odds and ends that make it lived in
	k.at(Vector3(4.6, LOW, 11.6), 20).box(Vector3.ZERO, Vector3(0.7, 0.7, 0.7), "planks").box(Vector3(0.8, 0, 0.1), Vector3(0.6, 0.5, 0.6), "planks").at(Vector3.ZERO)
	k.drum(Vector3(-5.8, LOW, 5.6), 0.36, 0.36, 0.8, "logs", "water", 8)
	k.tent(Vector3(-12.2, LOW, 11.4), 2.2, 2.6, 1.6, "canvas")
	k.box(Vector3(4.6, MID, 1.6), Vector3(1.8, 0.4, 0.5), "logs", "planks")
	k.drum(Vector3(6.0, MID, -3.4), 0.5, 0.5, 0.5, "logs", "bone", 8)
	k.box(Vector3(12.6, MID, -3.4), Vector3(1.0, 0.8, 1.0), "planks")
	k.box(Vector3(12.8, MID, -2.2), Vector3(0.7, 0.6, 0.7), "planks")
	add_child(k.node())


## Puts one weapon in a niche for each enshrined relic.
func show_relics(count: int) -> void:
	if count == _relic_count:
		return
	_relic_count = count
	if _relics != null:
		_relics.queue_free()
		_relics = null
	if count <= 0:
		return
	var k: BlockKit = BlockKit.new()
	var p: Vector3 = PADS["memorial"]["at"]
	for i: int in mini(count, 5):
		var at: Vector3 = p + Vector3(-2.0 + i, 0.62, -0.40)
		k.box(at, Vector3(0.12, 0.62, 0.06), "wall_top", "", 0.35)
		k.box(at + Vector3(0, 0.62, 0), Vector3(0.36, 0.08, 0.08), "gold", "", 0.5)
		k.box(at + Vector3(0, 0.70, 0), Vector3(0.08, 0.18, 0.06), "logs")
	_relics = k.node()
	add_child(_relics)


func _build_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_max_distance = 85.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 54.0
	env.fog_depth_end = 92.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# The phone renderer allows eight point lights per mesh, so there are five.
	forge_light = _lamp(Vector3(10.7, MID + 1.6, -0.6), Color("ff8a3d"), 6.5, 2.2)
	lamps = [forge_light,
		_lamp(Vector3(-9.4, MID + 1.4, -0.8), Color("ffb060"), 6.0, 1.4),
		_lamp(Vector3(-9.6, LOW + 1.8, 9.2), Color("4cc3f5"), 5.5, 1.2),
		_lamp(Vector3(0.6, MID + 1.6, -0.2), Color("a78bfa"), 5.0, 1.2),
		_lamp(Vector3(9.6, LOW + 2.2, 8.8), Color("ffc27a"), 7.0, 1.0)]


func _lamp(at: Vector3, color: Color, reach: float, energy: float) -> OmniLight3D:
	var l: OmniLight3D = OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.omni_range = reach
	l.light_energy = energy
	l.set_meta("base", energy)
	add_child(l)
	return l


## Moves the sun and the sky. hour is 0 to 24.
func set_hour(hour: float) -> void:
	if sun == null:
		return
	var day: float = clampf(sin((hour - 4.6) / 15.4 * PI), 0.0, 1.0) if hour > 4.6 and hour < 20.0 else 0.0
	var warm: float = 1.0 - smoothstep(0.0, 0.55, day)
	var swing: float = lerpf(-62.0, 62.0, clampf((hour - 4.6) / 15.4, 0.0, 1.0)) if day > 0.0 else 30.0
	sun.rotation_degrees = Vector3(-lerpf(34.0, 58.0, day), swing, 0.0)
	sun.light_color = Color("8fb0ff").lerp(Color("ffd9a8"), clampf(day * 6.0, 0.0, 1.0)).lerp(Color("fff4e2"), 1.0 - warm)
	sun.light_energy = lerpf(0.42, 1.35, smoothstep(0.0, 0.5, day))
	env.ambient_light_color = Color("5a6ea8").lerp(Color("b9c3d6"), smoothstep(0.0, 0.5, day))
	env.ambient_light_energy = lerpf(0.55, 0.50, day)
	var sky: Color = Color("0e1422").lerp(Color("8a7a78"), clampf(day * 3.0, 0.0, 1.0)).lerp(Color("93a6b5"), smoothstep(0.3, 0.8, day))
	env.background_color = sky
	env.fog_light_color = sky
	for l: OmniLight3D in lamps:
		l.light_energy = float(l.get_meta("base")) * lerpf(1.5, 0.45, smoothstep(0.0, 0.4, day))
