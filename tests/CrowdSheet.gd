extends RefCounted
## The work behind Crowd.gd.

const BODIES: Array[String] = ["tunic", "vest", "apron", "rags", "dress", "coat", "leather", "robe", "mail", "plate"]


func run(tree: SceneTree) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() < 2 or PersonParts.get_one() == null:
		printerr("Crowd.gd -- <crowd|moods|sliders|cast|hair|outfits|looks|close> <out.png> [seed]")
		tree.quit(1)
		return
	var rng: DeterministicStream = DeterministicStream.derive(int(a[2]) if a.size() > 2 else 1, "FACE", 9)
	var jobs: Array[Array] = []                  # visual, mood
	var across: int = 7
	var tile: Vector2i = Vector2i(256, 288)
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
		"hair", "outfits":               # one of each, large enough to see the work
			across = 5
			tile = Vector2i(384, 432)
			var all: Array = Dna.PICKS["hair"] if a[0] == "hair" else BODIES
			for i: int in all.size():
				var v: Dictionary = _anybody(rng)
				var d: PackedByteArray = Dna.of(v)
				if a[0] == "hair":
					Dna.put_pick(d, "hair", all[i])
					d[Dna.place("hair_color")] = i % 6
					Dna.put_much(d, "man", 0.05 if all[i] in ["long", "half", "pony", "bun", "bob", "braid"] else 0.85)
					Dna.put_pick(d, "beard", ["none", "short", "none", "goatee", "full"][i % 5] if Dna.much(d, "man") > 0.5 else "none")
				else:
					v["body"] = "body_" + str(all[i])
				Dna.give(v, d)
				jobs.append([v, "neutral"])
		"close":                          # eight people at the size they are painted
			across = 4
			tile = PortraitStudio.SIZE
			for sex: String in ["woman", "man"]:
				for i: int in 4:
					var v: Dictionary = _anybody(rng)
					v["head"] = "head_" + str(["long", "bob", "pony", "long"][i] if sex == "woman" else "crop")
					v["look"] = "striking/" + str((Tables.table("looks")[sex] as Dictionary).keys()[i])
					v["mark"] = ""
					var d: PackedByteArray = Dna.of(v)
					Dna.put_pick(d, "hair", (["waves", "lob", "pony", "hime"] if sex == "woman" else ["curtains", "wolf", "swept", "crop"])[i])
					Dna.give(v, d)
					jobs.append([v, "neutral"])
		"looks":                          # every kind of face at its best, on two peoples
			across = 5
			tile = Vector2i(384, 432)
			for sex: String in ["woman", "man"]:
				for i: int in 2:
					for kind: String in Tables.table("looks")[sex]:
						var v: Dictionary = _anybody(rng)
						v["head"] = "head_" + str(rng.pick(["long", "pony", "bun", "braid", "bob"] if sex == "woman" else ["crop", "spiky", "crop", "undercut", "curly"]))
						v["look"] = "striking/" + kind
						v["mark"] = ""
						v["cut"] = Looks.cut(v["head"], rng)
						jobs.append([v, "neutral"])
		_:
			for i: int in 28:
				jobs.append([_anybody(rng), "neutral"])
	var stage: PersonStage = PersonStage.new()
	tree.root.add_child(stage)
	var sheet: Image = Image.create(across * tile.x, ceili(jobs.size() / float(across)) * tile.y, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("3b3640"))
	var took: Array[float] = []
	for i: int in jobs.size():
		var look: PersonLook = PersonLook.of(jobs[i][0], 2, jobs[i][1])
		var from: int = Time.get_ticks_usec()
		var made: Dictionary = look.made()
		took.append((Time.get_ticks_usec() - from) / 1000.0)
		stage.seat(look, made)
		await RenderingServer.frame_post_draw
		var one: Image = stage.get_texture().get_image()
		one.convert(Image.FORMAT_RGBA8)
		one.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		sheet.blend_rect(one, Rect2i(Vector2i.ZERO, tile), Vector2i(i % across, i / across) * tile)
	sheet.save_png(a[1])
	took.sort()
	print("%d pictures in %s, mixing took %.0f ms in the middle, %.0f at most" % [jobs.size(), a[1], took[took.size() / 2], took[-1]])
	tree.quit()


## Rolled the way MoebiusSummoner rolls a recruit: one people, then its skins, hair and dyes.
func _anybody(rng: DeterministicStream) -> Dictionary:
	var c: Dictionary = rng.pick(Tables.table("worlds")["cultures"])
	var number: int = rng.range_i(1, 0x3fffffff)
	var v: Dictionary = {"head": "head_" + str(rng.pick(Tables.table("heroes")["heads"])), "body": "body_" + str(rng.pick(BODIES)),
		"skin": rng.pick(c["skins"]), "hair": rng.pick(c["hairs"]), "cloth": rng.pick(c["cloths"]), "trim": rng.range_i(0, 3), "main": "main_sword", "off": "",
		"face": number, "mark": FaceGenes.mark_for(number)}
	v["look"] = Looks.choose(FaceGenes.of(v)["slight"], DeterministicStream.derive(number, "LOOK", 1))
	v["cut"] = Looks.cut(v["head"], DeterministicStream.derive(number, "CUT", 1))
	return v
