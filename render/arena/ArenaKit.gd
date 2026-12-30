class_name ArenaKit extends CitadelKit
## The kit for the places people fight in. The looks in data/arena_looks.json name the ground and the wood of a place by the words
## of the old tile sheet; here those words become surfaces of the world, some of them in a colour of their own.

const MADE_OF: Dictionary = {
	"rock": "cliff", "rock_warm": "cliff", "rock_night": "cliff", "turf": "grass", "turf_dry": "field_gold", "turf_night": "forest", "ash": "dirt",
	"hide": "hessian", "planks_old": "planks_dark", "logs_old": "bark", "logs": "log", "carpet": "canvas_red", "stone_dark": "cobble", "clay_light": "sand",
	"earth": "dirt", "track": "path", "sludge": "mud", "red_earth": "dirt", "pale_track": "path", "straw_grass": "field_gold", "wall": "castle",
	"roof": "shingle", "flag": "cobble", "ruin_floor": "cobble", "ruin_way": "ancient", "ruin_moss": "forest", "stone_pale": "ancient", "deep_water": "water",
}
## Words that are not only another surface but another colour of it.
const TINT: Dictionary = {"rock_warm": "a5765a", "rock_night": "6f7a8e", "red_earth": "93583f", "pale_track": "c49a70", "ash": "5d5862", "stone_dark": "77727f", "ruin_floor": "62766f", "ruin_way": "8b9488", "ruin_moss": "4c6a4a", "stone_pale": "c4c0b4", "deep_water": "1d5a60"}


func _init() -> void:
	super()
	swap = MADE_OF.duplicate()


static func surface(word: String) -> String:
	return MADE_OF.get(word, word)


## The arena's older way to say that what comes next hangs loose.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile: String, uv: Array[Vector2], low: float = 1.0, high: float = 1.0, glow: float = 0.0) -> void:
	if sway > 0.0:
		_sway.assign([sway * 2.0, 0.0, 0.0, sway * 2.0])
	super(a, b, c, d, tile, uv, low, high, glow)
	if sway > 0.0:
		_sway.assign([0.0, 0.0, 0.0, 0.0])
