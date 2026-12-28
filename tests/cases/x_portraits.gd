extends TestCase
## The portrait atlas: everyone the sheet can draw has a face for every expression, and the face follows real state.


func title() -> String:
	return "Portraits: layers for everyone, fallbacks, expressions from state, atlas size"


func run() -> void:
	var meta: Dictionary = Portrait.portrait_meta()
	var known: Dictionary = meta["parts"]
	var sheet: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")["variants"]
	var missing: Array[String] = []
	for part: String in sheet:
		if not part.begins_with("head_") or part.begins_with("head_goblin") or part.begins_with("head_chief"):
			continue
		var head: String = part.trim_prefix("head_")
		for e: String in Portrait.EXPRESSIONS:
			if not known.has("face_%s_%s" % [head, e]):
				missing.append(head + " " + e)
		if not known.has("head_" + head) or not known.has("hair_" + head):
			missing.append(head)
	same(missing, [] as Array[String], "every head on the sheet has a portrait with every expression")
	var worn: Array[String] = []
	for part: String in sheet:
		if (part.begins_with("body_") and not part.contains("goblin") and part != "body_chief") or part.begins_with("gear_") or part.begins_with("cape_"):
			if not known.has(part):
				worn.append(part)
	same(worn, [] as Array[String], "every outfit, armour and cape on the sheet is in the portrait atlas")
	var strange: Dictionary = {"head": "head_nobody_drew", "body": "body_nothing", "skin": 0, "hair": 0, "cloth": 0, "trim": 0, "main": "main_sword", "off": ""}
	var layers: Array[String] = Portrait.portrait_layers(strange, 1, false, "neutral")
	check(layers.has("head_crop") and layers.has("body_tunic"), "unknown ids fall back to a whole person", str(layers))
	var size: Vector2 = (load("res://assets/portraits.png") as Texture2D).get_size()
	check(size.x <= 4096 and size.y <= 4096, "the portrait atlas fits 4096", str(size))
	var sheet_size: Vector2 = (load("res://assets/sprites.png") as Texture2D).get_size()
	check(sheet_size.x <= 8192 and sheet_size.y <= 8192 and sheet_size.x * sheet_size.y <= 6144.0 * 5496.0 * 1.1, "the sheet grew by less than a tenth", str(sheet_size))
	var h: HeroData = account(4812, 1).heroes[0]
	h.loyalty = 60.0
	h.stress = 10.0
	h.composure = 50.0
	h.sanity = 100.0
	h.fatigue = 10.0
	same(Portrait.expression_of(h), "neutral", "somebody rested and unhurt looks neutral")
	h.fatigue = 90.0
	same(Portrait.expression_of(h), "exhausted", "tired shows")
	h.fatigue = 10.0
	h.loyalty = 10.0
	same(Portrait.expression_of(h), "angry", "resentment shows")
	h.loyalty = 90.0
	same(Portrait.expression_of(h), "happy", "trust and calm show")
	h.stress = 95.0
	same(Portrait.expression_of(h), "afraid", "near breaking shows")
	h.add_injury("fractured_rib", Wounds.GRAVE)
	same(Portrait.expression_of(h), "hurt", "a bad wound shows first")
	finished = true
