extends TestCase


func title() -> String:
	return "Stage 1: the large portraits"


func run() -> void:
	var info: Dictionary = ModularSpriteAssembler.sheet_meta("portraits")
	var parts: Dictionary = info["parts"]
	var sheet: Texture2D = load("res://assets/portraits.png")
	var inside: bool = sheet != null
	for k: String in parts:
		var r: Array = parts[k]
		inside = inside and int(r[2]) > 0 and int(r[3]) > 0 and int(r[0]) + int(r[2]) <= sheet.get_width() and int(r[1]) + int(r[3]) <= sheet.get_height()
		inside = inside and int(r[4]) >= 0 and int(r[5]) >= 0 and int(r[4]) + int(r[2]) <= int(info["cell"][0]) and int(r[5]) + int(r[3]) <= int(info["cell"][1])
	check(inside, "every layer lies inside the sheet and inside its canvas")
	var img: Image = sheet.get_image() if sheet != null else null
	var highest: int = 0
	if img != null:
		if img.is_compressed():
			img.decompress()
		for y: int in range(0, img.get_height(), 3):
			for x: int in img.get_width():
				highest = maxi(highest, roundi(img.get_pixel(x, y).r * 255.0))
	check(highest > 0 and highest <= 48, "one byte a pixel, and only the 48 materials", str(highest))
	var missing: Array[String] = []
	var heads: Array = (Tables.table("heroes")["heads"] as Array) + ["helm"]
	for head: String in heads:
		for mood: String in Portrait.MOODS:
			if not parts.has("head_%s_%s" % [head, mood]):
				missing.append(head + " " + mood)
	check(missing.is_empty(), "every head the summons can roll has a calm, a worried and a hurt face", str(missing))
	var look: Dictionary = {"body": "body_plate", "head": "head_crop", "main": "main_sword", "off": "", "skin": 4, "hair": 1, "cloth": 0, "trim": 0, "mark": ""}
	same(Portrait.large_layers(look, 1, false), ["back_crop", "bust_plate", "head_crop_calm"] as Array[String], "a man in plate, from the back of his hair to his face")
	look["head"] = "head_pony"
	same(Portrait.large_layers(look, 1, false, "hurt", ["arm", "head"]), ["back_pony", "bust_plate_slim", "wound_arm_slim", "head_pony_hurt", "wound_head_slim"] as Array[String], "bandages go over the sleeve and over the hair")
	look["head"] = "head_hood"
	check(Portrait.large_layers(look, 1, false, "odd", ["head"]).slice(-2) == ["head_hood_calm", "wound_face"], "nobody winds a bandage round a hood, and an unknown mood is calm")
	var small: Portrait = Portrait.make(look, 1, false, 2, true)
	var big: Portrait = Portrait.make(look, 1, false, 4, true)
	small._build()
	big._build()
	check(not small._large and big._large, "a small box keeps the figure's own head, a large one gets the portrait")
	big.mood = "worried"
	var whole: bool = true
	for r: TextureRect in big._parts:
		whole = whole and r.position == r.position.round() and fposmod(r.size.x, 1.0) == 0.0
	check(whole and big._parts.size() >= 3, "and stays on whole pixels")
	small.free()
	big.free()
	finished = true
