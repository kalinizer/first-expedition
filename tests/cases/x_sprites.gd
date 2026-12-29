extends TestCase
## The figures on the field: how many drawings each movement has, when somebody limps or panics, and that a weapon never leaves its hand
## whichever of the four ways they look.

const FOUR: Dictionary = {"SE": Vector2(1, 1), "SW": Vector2(-1, 1), "NE": Vector2(1, -1), "NW": Vector2(-1, -1)}
const BUILDS: Dictionary = {"man": "", "slim": "_slim", "gob": "_gob"}
const NEAR: int = 7

var _img: Image


func title() -> String:
	return "Sprites: movements, gaits, four facings, hands"


func run() -> void:
	_drawings()
	_gaits()
	_technique()
	_facings()
	_hands()
	_crowd()
	_places()
	finished = true


func _drawings() -> void:
	var meta: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")
	var table: Dictionary = Tables.table("sprite_frames")["states"]
	var want: Dictionary = {"idle": [5, 8], "walk": [11, 12], "limp_walk": [8, 8], "panicked": [10, 8], "weapon_swing": [12, 8], "block": [12, 6], "death": [10, 16]}
	for s: String in want:
		same(int(table[s]["fps"]), want[s][0], "%s: drawings a second" % s)
		same(int(meta["states"][s][1]), want[s][1], "%s: drawings in the sheet" % s)
	var total: int = 0
	var fits: bool = true
	for s: String in table:
		total += int(meta["states"][s][1])
		fits = fits and int(meta["states"][s][1]) == (table[s]["drawings"] as Array).size()
	check(fits and total == int(meta["frames_per_view"]), "the sheet was baked from the table the game plays from", str(total))
	var longest: int = maxi(int(meta["atlas"][0]), int(meta["atlas"][1]))
	check(longest <= 8192, "and still fits one texture a phone accepts", str(longest))
	var chief: Dictionary = ModularSpriteAssembler.sheet_meta("boss")
	for s: String in table:
		var f: int = ModularSpriteAssembler.frame_of(chief, s, 3.3) if chief["states"].has(s) or table[s].has("as") else 0
		check(f >= 0 and f < int(chief["frames_per_view"]), "the Chieftain has something to show for %s" % s)
	var last: int = ModularSpriteAssembler.frame_of(meta, "death", 60.0)
	same(last, int(meta["states"]["death"][0]) + 15, "the fallen stay where they fell")


func _gaits() -> void:
	same(ModularSpriteAssembler.gait(1.0), "walk", "somebody well walks")
	same(ModularSpriteAssembler.gait(0.40), "walk", "at 40% health they still do")
	same(ModularSpriteAssembler.gait(0.39), "limp_walk", "below it they drag a leg")
	same(ModularSpriteAssembler.gait(1.0, true), "limp_walk", "a leg wound does it at any health")
	same(ModularSpriteAssembler.gait(1.0, false, 69.0, 84.0), "walk", "fear 69 and stress 84 can be hidden")
	same(ModularSpriteAssembler.gait(0.2, true, 70.0), "panicked", "fear 70 cannot, hurt or not")
	same(ModularSpriteAssembler.gait(1.0, false, 0.0, 85.0), "panicked", "nor stress 85")
	var h: HeroData = HeroData.new()
	check(not ModularSpriteAssembler.bad_leg(h), "nobody starts with a bad leg")
	h.persistent_injuries.append("torn_leg")
	check(ModularSpriteAssembler.bad_leg(h), "a torn leg is one")


func _technique() -> void:
	var row: Dictionary = Tables.table("sprite_frames")["technique"]
	same((row["play"] as Array).size(), 14, "a technique is fourteen drawings long")
	var meta: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")
	for swing: String in ["weapon_swing", "attack", "chop", "shoot", "cast"]:
		var ok: bool = true
		for i: int in 14:
			var t: float = ModularSpriteAssembler.technique_time((i + 0.5) / 12.0, swing)
			ok = ok and ModularSpriteAssembler.frame_of(meta, swing, t) == int(meta["states"][swing][0]) + int(row["play"][i])
		check(ok, "%s: each of them is the one the table names" % swing)
	near(ModularSpriteAssembler.technique_time(14.0 / 12.0, "attack"), -1.0, "then it is over", 0.001)
	near(ArenaView.SWUNG, ModularSpriteAssembler.length_of("weapon_swing"), "the arena lets a swing run to its last drawing", 0.001)


func _facings() -> void:
	for way: String in FOUR:
		same(ModularSpriteAssembler.quadrant(FOUR[way]), way, "looking %s" % way)


## In every drawing and every facing the weapon is painted where the hand is, and the shield where the other one is.
func _hands() -> void:
	var meta: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")
	_img = (load("res://assets/sprites.png") as Texture2D).get_image()
	var table: Dictionary = Tables.table("sprite_frames")["states"]
	for way: String in FOUR:
		var missed: Array[String] = []
		var looked: int = 0
		for build: String in BUILDS:
			for part: String in ["main_sword", "main_spear", "main_axe", "main_staff", "main_knife", "off_round", "off_kite"]:
				var full: String = part + BUILDS[build]
				if not meta["variants"].has(full):
					continue
				for state: String in table:
					for i: int in (table[state]["drawings"] as Array).size():
						var t: float = (i + 0.5) / float(table[state]["fps"])
						var hand: Vector2 = ModularSpriteAssembler.hand_at(meta, build, state, t, FOUR[way], part.begins_with("off_"))
						looked += 1
						if not _painted_near(meta, full, ModularSpriteAssembler.frame_of(meta, state, t), way, hand):
							missed.append("%s %s %d" % [full, state, i])
		check(missed.is_empty() and looked > 1000, "%s: weapons and shields stay in their hands" % way, "%d of %d: %s" % [missed.size(), looked, str(missed.slice(0, 6))])


func _painted_near(meta: Dictionary, part: String, frame: int, way: String, hand: Vector2) -> bool:
	var where: Dictionary = ModularSpriteAssembler.frame_rect(meta, part, frame + (int(meta["frames_per_view"]) if way[0] == "N" else 0))
	var r: Rect2i = where["region"]
	var at: Vector2i = where["at"]
	for y: int in range(-NEAR, NEAR + 1):
		for x: int in range(-NEAR, NEAR + 1):
			var p: Vector2i = Vector2i(hand) + Vector2i(x, y)
			if way[1] == "W":
				p.x = int(meta["cell"]) - 1 - p.x          # the shader draws the picture right to left
			p -= at
			if p.x >= 0 and p.y >= 0 and p.x < r.size.x and p.y < r.size.y and _img.get_pixelv(r.position + p).r8 > 0:
				return true
	return false


## What reaches the graphics card: one mesh for everybody, the same drawing for a facing and its mirror.
func _crowd() -> void:
	var a: ModularSpriteAssembler = ModularSpriteAssembler.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	var layers: Array[String] = ["body_mail", "head_crop", "off_round", "main_sword"]
	var seen: Dictionary = {}
	for way: String in FOUR:
		a.begin()
		a.add(layers, 3, Vector3.ZERO, "walk", 0.2, FOUR[way])
		a.finish()
		same(a._used, 4, "%s: four layers in the one mesh" % way)
		seen[way] = ModularSpriteAssembler.seen_as(a.meta, layers, 3, "walk", 0.2, FOUR[way], way == "SE")
	check(seen["SE"].x == seen["SW"].x and seen["NE"].x == seen["NW"].x and seen["SE"].x != seen["NE"].x, "left is right in a mirror, back is drawn for itself", str(seen))
	check(seen["SE"].y == 0 and seen["SW"].y == 1 and seen["NE"].y == 0 and seen["NW"].y == 1, "and only the left ones are mirrored", str(seen))
	check(seen["SE"].z == 3 + ModularSpriteAssembler.WORN_ROW and seen["SW"].z == 3, "steel kept badly says so to the shader", str(seen))
	a.queue_free()


func _places() -> void:
	var code: String = FileAccess.get_file_as_string("res://render/shaders/billboard_palette.gdshader")
	check(code.contains("worn * 256.0") and ModularSpriteAssembler.WORN_ROW == 256 and ModularSpriteAssembler.PALETTE_ROWS < 256, "the shader takes off what the mark for worn steel added")
