extends RefCounted
## The work behind Crowd.gd.

const TILE: Vector2i = Vector2i(256, 288)


func run(tree: SceneTree) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() < 2 or PersonParts.get_one() == null:
		printerr("Crowd.gd -- <crowd|moods|sliders|cast> <out.png> [seed]")
		tree.quit(1)
		return
	var rng: DeterministicStream = DeterministicStream.derive(int(a[2]) if a.size() > 2 else 1, "FACE", 9)
	var jobs: Array[Array] = []                  # visual, mood
	var across: int = 7
	match a[0]:
		"moods":
			across = 8
			for i: int in 4:
				var v: Dictionary = _anybody(rng)
				for m: String in Portrait.EXPRESSIONS:
					jobs.append([v, m])
		"sliders":
			across = 10
			var base: Dictionary = _anybody(rng)
			for g: Array in Dna.GENES:
				if g[3] == "slide" and g[1] != "Pose":
					for way: float in [-1.0, 1.0]:
						var d: PackedByteArray = Dna.of(base)
						Dna.put_slide(d, g[0], way)
						var v: Dictionary = base.duplicate()
						Dna.give(v, d)
						jobs.append([v, "neutral"])
		"cast":
			across = 5
			for m: String in ["neutral", "happy", "angry", "sad"]:
				for id: String in DirAccess.get_directories_at("res://characters"):
					var who: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s/identity.json" % id))
					var v: Dictionary = (who["sprite"] as Dictionary).duplicate()
					Dna.give(v, Dna.read(who["dna"]))
					jobs.append([v, m])
		_:
			for i: int in 28:
				jobs.append([_anybody(rng), "neutral"])
	var stage: PersonStage = PersonStage.new()
	tree.root.add_child(stage)
	var sheet: Image = Image.create(across * TILE.x, ceili(jobs.size() / float(across)) * TILE.y, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("3b3640"))
	for i: int in jobs.size():
		var look: PersonLook = PersonLook.of(jobs[i][0], 2, jobs[i][1])
		stage.seat(look, look.made())
		await RenderingServer.frame_post_draw
		var one: Image = stage.get_texture().get_image()
		one.convert(Image.FORMAT_RGBA8)
		one.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
		sheet.blend_rect(one, Rect2i(Vector2i.ZERO, TILE), Vector2i(i % across, i / across) * TILE)
	sheet.save_png(a[1])
	print("%d pictures in %s" % [jobs.size(), a[1]])
	tree.quit()


## Rolled the way MoebiusSummoner rolls a recruit: one people, then its skins, hair and dyes.
func _anybody(rng: DeterministicStream) -> Dictionary:
	var c: Dictionary = rng.pick(Tables.table("worlds")["cultures"])
	var number: int = rng.range_i(1, 0x3fffffff)
	return {"head": "head_" + str(rng.pick(Tables.table("heroes")["heads"])), "body": "body_" + str(rng.pick(["tunic", "vest", "apron", "rags", "dress", "coat", "leather", "robe", "mail", "plate"])),
		"skin": rng.pick(c["skins"]), "hair": rng.pick(c["hairs"]), "cloth": rng.pick(c["cloths"]), "trim": rng.range_i(0, 3), "main": "main_sword", "off": "",
		"face": number, "mark": FaceGenes.mark_for(number)}
