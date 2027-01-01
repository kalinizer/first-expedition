extends TestCase
## People put together from parts: genes, the text they are written in, designed faces in a save, and the library itself.


func title() -> String:
	return "People: genes there and back, designed faces, every part builds, old saves, no library"


func run() -> void:
	var s: GameSession = account(4812, 6)
	var h: HeroData = s.heroes[0]
	var d: PackedByteArray = Dna.of(h.visual)
	same(d.size(), Dna.GENES.size(), "one number for every gene")
	same(Dna.of(h.visual.duplicate()), d, "the same person has the same genes twice")
	same(Dna.read(Dna.text(d)), d, "genes survive being written down")
	same(Dna.read("  " + Dna.text(d) + "\n"), d, "and being copied with spaces round them")
	var t: String = Dna.text(d)
	var wrong: String = t.substr(0, 12) + ("A" if t[12] != "A" else "B") + t.substr(13)
	for bad: String in ["", "hello", "FE1-", "FE1-!!!!", t.substr(0, t.length() - 3), wrong, "FE1-" + "A".repeat(900)]:
		check(Dna.read(bad).is_empty(), "not DNA: '%s'" % bad.left(20))
	var short: PackedByteArray = d.slice(0, 20)
	var filled: PackedByteArray = Dna.read(Dna.text(short))
	check(filled.size() == Dna.GENES.size() and filled.slice(0, 20) == short, "a text from before there were more genes still works")
	var names: Dictionary = {}
	for g: Array in Dna.GENES:
		names[g[0]] = true
		check(g[3] != "pick" or Dna.PICKS.has(g[0]), "%s has a list to pick from" % g[0])
	same(names.size(), Dna.GENES.size(), "no gene is there twice")
	for style: String in Dna.PICKS["hair"]:
		check((Tables.table("heroes")["heads"] as Array).has(Dna.SPRITE[style]), "the figure in the field has a head for %s" % style)

	# people without end
	var seen: Dictionary = {}
	var stuck: Array[String] = []
	var low: PackedByteArray = d.duplicate()
	var high: PackedByteArray = d.duplicate()
	for n: int in 2000:
		var who: PackedByteArray = Dna.born({"head": "head_" + str(Tables.table("heroes")["heads"][n % 14]), "skin": n % 6, "hair": n % 5, "face": n * 104729 + 13})
		seen[Dna.text(who)] = true
		for k: int in who.size():
			low[k] = mini(low[k], who[k])
			high[k] = maxi(high[k], who[k])
	same(seen.size(), 2000, "two thousand people, no two with the same genes")
	for k: int in Dna.GENES.size():
		if low[k] == high[k] and not Dna.GENES[k][0] in ["bags", "ears_pointed", "chin_point"]:          # bags come with age, the other two are for special people
			stuck.append(Dna.GENES[k][0])
	same(stuck, [] as Array[String], "and every gene is used")

	# designing somebody
	var years: int = h.age()
	var skin_mark: String = str(h.visual.get("mark", ""))
	var number: int = FaceGenes.seed_of(h.visual)
	var new: PackedByteArray = Dna.near(d, 0.4, DeterministicStream.derive(1, "FACE", 3))
	Dna.put_pick(new, "hair", "receding")
	check(s.restyle(h.hero_id, Dna.text(new))["ok"], "a face can be designed")
	same(Dna.of(h.visual), new, "and it is the one asked for")
	same([h.age(), str(h.visual.get("mark", "")), FaceGenes.seed_of(h.visual)], [years, skin_mark, number], "without making them older or moving their marks")
	check(not s.restyle(h.hero_id, "nonsense")["ok"] and Dna.of(h.visual) == new, "nonsense changes nothing")
	check(not s.restyle("nobody", Dna.text(new))["ok"], "nor does a stranger")
	var again: HeroData = HeroData.from_dict(JSON.parse_string(JSON.stringify(h.to_dict())))
	same(Dna.of(again.visual), new, "a designed face is still there after a save")
	var old: Dictionary = s.heroes[1].visual.duplicate()
	old.erase("face")
	old.erase("mark")
	same(Dna.of(old).size(), Dna.GENES.size(), "somebody from an old save has genes as well")

	# the library
	var lib: PersonParts = PersonParts.get_one()
	check(lib != null, "the library of parts is there")
	if lib != null:
		var broken: Array[String] = []
		var i: int = 0
		var v: Dictionary = s.heroes[2].visual.duplicate()
		var bodies: Array = ["tunic", "vest", "apron", "rags", "dress", "coat", "leather", "robe", "mail", "plate"]
		for hair: String in Dna.PICKS["hair"]:
			i += 1
			var g: PackedByteArray = Dna.near(Dna.of(v), 1.0, DeterministicStream.derive(i, "FACE", 4))
			Dna.put_pick(g, "hair", hair)
			Dna.put_pick(g, "beard", Dna.PICKS["beard"][i % 6])
			v["body"] = "body_" + str(bodies[i % bodies.size()])
			v["mark"] = "mark_patch" if i % 5 == 0 else ""
			var look: PersonLook = PersonLook.grown(g, v, 1, Portrait.EXPRESSIONS[i % 8], {"bandage": i % 4 == 0, "scars": i % 3})
			for p: Array in look.parts:
				if not lib.has(p[0], p[1]):
					broken.append("no %s %s" % p)
			if not _whole(look.made()):
				broken.append(hair)
		same(broken, [] as Array[String], "every hairstyle, beard, outfit and mood builds whole, whatever the genes")
		var off: Array[String] = []
		for people: String in ["african", "asian", "caucasian"]:
			for sex: String in ["female", "male"]:
				for years_: String in ["young", "old"]:
					var at: PackedVector3Array = lib.shaped({"%s/%s/%s" % [people, sex, years_]: 1.0, "%s/%s/average/average" % [sex, years_]: 1.0})
					if absf(lib.eyeball(at, 0)[0].y - PersonParts.EYES) > 0.001:
						off.append("%s %s %s" % [people, sex, years_])
		same(off, [] as Array[String], "tall or short, everybody's eyes are at one height")
		var a: Dictionary = PersonLook.of(old, 1, "sad").made()
		var b: Dictionary = PersonLook.of(old, 1, "sad").made()
		same(a["pieces"][0]["arrays"][Mesh.ARRAY_VERTEX], b["pieces"][0]["arrays"][Mesh.ARRAY_VERTEX], "the same person is built the same way twice")
		check(a["pieces"][0]["arrays"][Mesh.ARRAY_VERTEX] != PersonLook.of(old, 1, "happy").made()["pieces"][0]["arrays"][Mesh.ARRAY_VERTEX], "and moods differ")
	for id: String in DirAccess.get_directories_at("res://characters"):
		var who: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s/identity.json" % id))
		check(who is Dictionary and not Dna.read(str((who as Dictionary).get("dna", ""))).is_empty(), "%s has a face written down" % id)

	# and without it
	var kept: PersonParts = PersonParts._one
	PersonParts._one = null
	var studio: PortraitStudio = PortraitStudio.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(studio)
	check(studio._figure != null and studio._stage == null, "portraits show the same models as the fights, and need no library")
	studio.free()
	FigureStage.off = true
	studio = PortraitStudio.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(studio)
	FigureStage.off = false
	check(studio._stage == null and studio._finish != null, "with no library, portraits are painted the old way")
	studio.free()
	PersonParts._one = kept
	_looks()
	finished = true


func _whole(made: Dictionary) -> bool:
	for p: Dictionary in made["pieces"]:
		var at: PackedVector3Array = p["arrays"][Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = p["arrays"][Mesh.ARRAY_INDEX]
		if at.is_empty() or ids.size() % 3 != 0:
			return false
		for q: Vector3 in at:
			if not q.is_finite() or q.length() > 20.0:
				return false
		for k: int in ids:
			if k < 0 or k >= at.size():
				return false
	return made["eyes"].size() == 2


## Kinds of faces: given to people when they are summoned, never to somebody already known.
func _looks() -> void:
	var s: GameSession = account(5150, 8)
	check(s.heroes.all(func(h: HeroData) -> bool: return str(h.visual.get("look", "")).get_slice_count("/") == 2), "everybody summoned has a kind of face")
	var again: GameSession = GameSession.from_dict(s.to_dict())
	same(again.heroes[3].visual["look"], s.heroes[3].visual["look"], "and keeps it in a save")
	var cuts: Dictionary = Tables.table("looks")["cuts"]
	for head: String in cuts:
		check((cuts[head] as Array).all(func(c: String) -> bool: return Dna.PICKS["hair"].has(c) and PersonParts.get_one().has("hair", c) and Dna.SPRITE.has(c)), "every cut for a %s head can be drawn" % head)
	var plain: Dictionary = {"head": "head_crop", "skin": 2, "hair": 1, "face": 4242}
	var styled: Dictionary = plain.duplicate()
	styled["cut"] = "curtains"
	var before: PackedByteArray = Dna.of(plain)
	var after: PackedByteArray = Dna.of(styled)
	same(Dna.pick(after, "hair"), "curtains", "a cut is worn")
	after[Dna.place("hair")] = before[Dna.place("hair")]
	same(after, before, "and changes nothing else about them")
	var known: Dictionary = s.heroes[0].visual.duplicate()
	known.erase("look")
	near(Dna.much(Dna.of(known), "grace"), 0.0, "somebody from before has none of it")
	var old: PackedByteArray = Marshalls.base64_to_raw(Dna.text(Dna.plain()).trim_prefix(Dna.MARK).replace("-", "+").replace("_", "/") + "=".repeat((4 - (Dna.text(Dna.plain()).length() - 4) % 4) % 4))
	check(old.size() == Dna.GENES.size() + 1 and Dna.GENES[-1][0] == "grace", "the new gene is the last one")
	var count: Dictionary = {}
	var rng: DeterministicStream = DeterministicStream.derive(9, "LOOK", 0)
	for i: int in 2000:
		var grade: String = Looks.choose(i % 2 == 0, rng).get_slice("/", 0)
		count[grade] = int(count.get(grade, 0)) + 1
	for grade: String in Tables.table("looks")["grades"]:
		near(count[grade] / 2000.0, Tables.table("looks")["grades"][grade]["share"], "%s: as many as the table says" % grade, 0.04)
	for sex: String in ["man", "woman"]:
		for kind: String in Tables.table("looks")[sex]:
			var ok: bool = (Tables.table("looks")[sex][kind]["genes"] as Dictionary).keys().all(func(g: String) -> bool: return Dna.place(g) >= 0)
			check(ok, "every gene of a %s %s exists" % [kind, sex])
	var faces: Dictionary = {}
	for n: int in 300:
		faces[Dna.text(Dna.of({"head": "head_long", "skin": 2, "hair": 1, "face": n * 7919 + 1, "look": "striking/classic"}))] = true
	same(faces.size(), 300, "three hundred people of one kind are three hundred people")
