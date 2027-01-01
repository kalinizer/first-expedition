extends TestCase
## Looks of the finely made: the text they are written in, what may be put on, and that none of it is ever read by a rule.


func title() -> String:
	return "Wardrobe: looks there and back, every choice has its piece, the closet, and a fight that does not care"


func run() -> void:
	var d: PackedByteArray = StarLook.plain()
	same(d.size(), StarLook.FIELDS.size(), "one number for every field")
	same(StarLook.read(StarLook.text(d)), d, "a look survives being written down")
	same(StarLook.read("  " + StarLook.text(d) + "\n"), d, "and being copied with spaces round it")
	var t: String = StarLook.text(d)
	var wrong: String = t.substr(0, 9) + ("A" if t[9] != "A" else "B") + t.substr(10)
	for bad: String in ["", "hello", "FW1-", "FW1-!!!!", t.substr(0, t.length() - 3), wrong, "FW1-" + "A".repeat(900)]:
		check(StarLook.read(bad).is_empty(), "not a look: '%s'" % bad.left(20))
	var odd: PackedByteArray = d.duplicate()
	StarLook.put(odd, "hair", 250)
	check(StarLook.read(StarLook.text(odd)).is_empty(), "nor is one with a haircut nobody has")
	var short: PackedByteArray = d.slice(0, 30)
	var filled: PackedByteArray = StarLook.read(StarLook.text(short))
	check(filled.size() == d.size() and filled.slice(0, 30) == short, "a text from before there were more fields still works")
	check(not t.contains("!") and not t.contains(";") and not t.contains("~"), "and has none of the signs that LiveFigures cuts at")

	# every choice has something to show
	var fine: Dictionary = _names(StarLook.AT + "man.glb")
	var light: Dictionary = _names(StarLook.AT + "star.glb")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var missing: Dictionary = {}
	for i: int in 400:
		var one: PackedByteArray = StarLook.shaken(d, 1.0, rng)
		if StarLook.read(StarLook.text(one)) != one:
			missing["unreadable"] = true
		for p: String in StarLook.pieces(one) + ["wear_sword_" + StarLook.pick(one, "sword")]:
			if not fine.has(p): missing["fine " + p] = true
			if not light.has(p): missing["light " + p] = true
	same(missing.keys(), [], "everything that can be chosen is there, detailed and light")
	for called: String in StarLook.SETS:
		var set_on: PackedByteArray = StarLook.dressed(d, StarLook.SETS[called])
		check(StarLook.read(StarLook.text(set_on)) == set_on and StarLook.SETS[called].keys().all(func(f: String) -> bool: return StarLook.place(f) >= 0), "%s can be worn" % called)
		check(StarLook.slide(set_on, "jaw_wide") == StarLook.slide(d, "jaw_wide") and not (StarLook.SETS[called] as Dictionary).has("hair"), "%s brings no face along" % called)

	# whole faces: each is there for men and women with a way to shut its eyes, and people are born with all of them
	for who: String in ["", "her/"]:
		for file: String in ["man.glb", "star.glb"]:
			var shapes: Array[String] = _face_shapes(StarLook.AT + who + file)
			check((StarLook.list_of("kind") as Array).slice(1).all(func(k: String) -> bool: return shapes.has("kind_" + k) and shapes.has("shut_" + k)), "every kind of face is in %s%s" % [who, file])
	var born: Dictionary = {}
	for i: int in 60:
		var v: Dictionary = {"face": 1000 + i * 7, "head": "head_crop", "skin": i % 6, "hair": i % 6}
		var kind: String = StarLook.pick(StarLook.born(v), "kind")
		born[kind] = true
		v["cut"] = "long"
		if StarLook.pick(StarLook.born(v), "kind") != kind: born["another after a haircut"] = true
	same(born.size(), 5, "people are born with all five, and a haircut changes nobody's")

	# a body made like a body: detailed and light stand on the same bones, and the lengths are those of a grown man
	var at: Dictionary = _joints(StarLook.AT + "man.glb")
	same(at, _joints(StarLook.AT + "star.glb"), "both copies have the same bones")
	var long: Callable = func(a: String, b: String) -> float: return (at[a] as Vector3).distance_to(at[b])
	for l: String in ["l", "r"]:
		var fore: float = long.call("lowerarm_" + l, "hand_" + l) / long.call("upperarm_" + l, "lowerarm_" + l)
		var shin: float = long.call("calf_" + l, "foot_" + l) / long.call("thigh_" + l, "calf_" + l)
		check(fore > 0.85 and fore < 1.05 and shin > 0.88 and shin < 1.05, "forearm and shin suit upper arm and thigh (%.2f, %.2f)" % [fore, shin])
	var ways: Dictionary = StarFigure.stances()
	for sword: String in StarRoom.STANCES:
		check(ways.has(StarRoom.STANCES[sword]) and (ways[StarRoom.STANCES[sword]]["turns"] as Dictionary).keys().all(func(b: String) -> bool: return at.has(b)), "there is a way to stand with %s" % sword)

	# the same for the women, who have models of their own
	StarLook.put(d, "body", 1)
	check(StarLook.hers(d) and StarLook.home(d) != StarLook.AT, "a woman is not a man in a wig")
	missing = {}
	for of_hers: Array in [["fine ", _names(StarLook.home(d) + "man.glb")], ["light ", _names(StarLook.home(d) + "star.glb")]]:
		for i: int in 200:
			for p: String in StarLook.pieces(StarLook.shaken(d, 1.0, rng)):
				if not (of_hers[1] as Dictionary).has(p): missing[of_hers[0] + p] = true
	same(missing.keys(), [], "everything that can be chosen is there for her, detailed and light")
	same(_joints(StarLook.home(d) + "man.glb"), _joints(StarLook.home(d) + "star.glb"), "both copies of her have the same bones")
	for sword: String in StarRoom.STANCES:
		check(StarFigure.stances(true).has(StarRoom.STANCES[sword]), "there is a way for her to stand with %s" % sword)
	StarLook.put(d, "body", 0)

	# on people
	var s: GameSession = account(4812, 8)
	var who: HeroData = null
	for h: HeroData in s.heroes:
		if StarLook.fits(h.visual) and who == null:
			who = h
	check(who != null, "there is somebody it fits")
	same(StarLook.of(who.visual), StarLook.of(who.visual.duplicate()), "without a choice they look like themselves, each time the same")
	var genes: PackedByteArray = Dna.of(who.visual)
	var before: String = JSON.stringify(who.to_dict())
	var fight: String = _fight(s, who)
	check(not s.dress_up(who.hero_id, "nonsense")["ok"] and JSON.stringify(who.to_dict()) == before, "nonsense changes nothing")
	check(not s.dress_up("nobody", t)["ok"], "nor does a stranger")
	check(s.dress_up(who.hero_id, StarLook.text(StarLook.dressed(d, StarLook.SETS["Ashen"])))["ok"], "somebody can be dressed")
	same(Dna.of(who.visual), genes, "their genes stay")
	check(ModularSpriteAssembler.hero_layers(who.visual, 1, false).has("star") and LiveFigures.kind_of(ModularSpriteAssembler.hero_layers(who.visual, 1, false)) == "star", "and the field knows")
	same(_fight(s, who), fight, "the same fight ends the same, blow for blow, whatever they wear")
	var again: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	same(again.hero(who.hero_id).visual["wardrobe"], who.visual["wardrobe"], "a save keeps it")
	check(s.dress_up(who.hero_id, "")["ok"] and JSON.stringify(who.to_dict()) == before, "and they can have their old self back, to the last letter")

	# the closet
	check(s.keep_outfit(t)["ok"] and not s.keep_outfit(t)["ok"] and not s.keep_outfit("x")["ok"], "an outfit hangs in the closet once")
	for i: int in 20:
		s.keep_outfit(StarLook.text(StarLook.shaken(d, 1.0, rng)))
	same(s.closet.size(), GameSession.CLOSET, "until it is full")
	same(GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).closet, s.closet, "a save keeps that too")
	check(s.drop_outfit(0)["ok"] and not s.drop_outfit(99)["ok"] and s.closet.size() == GameSession.CLOSET - 1, "and one can be thrown out")

	# over the line to a server
	same(CommandGate.open("dress_up", [who.hero_id, t])["why"], "", "a server hears it")
	same(CommandGate.open("dress_up", [who.hero_id, ""])["why"], "", "also the way back")
	check(CommandGate.open("dress_up", [who.hero_id, "x".repeat(5000)])["why"] != "" and CommandGate.open("keep_outfit", [7])["why"] != "", "and turns nonsense away")
	finished = true


static func _joints(path: String) -> Dictionary:
	var out: Dictionary = {}
	var one: Node = (load(path) as PackedScene).instantiate()
	var bones: Skeleton3D = one.find_children("*", "Skeleton3D", true, false)[0]
	for i: int in bones.get_bone_count():
		out[bones.get_bone_name(i)] = bones.get_bone_global_rest(i).origin.snappedf(0.001)
	one.free()
	return out


static func _face_shapes(path: String) -> Array[String]:
	var out: Array[String] = []
	var one: Node = (load(path) as PackedScene).instantiate()
	for m: Node in one.find_children("face", "MeshInstance3D", true, false):
		for i: int in ((m as MeshInstance3D).mesh as ArrayMesh).get_blend_shape_count():
			out.append(String(((m as MeshInstance3D).mesh as ArrayMesh).get_blend_shape_name(i)))
	one.free()
	return out


static func _names(path: String) -> Dictionary:
	var out: Dictionary = {}
	var one: Node = (load(path) as PackedScene).instantiate()
	for m: Node in one.find_children("*", "MeshInstance3D", true, false):
		out[String(m.name)] = true
	one.free()
	return out


## What happened in twenty seconds of a fight, as one line of numbers.
static func _fight(s: GameSession, who: HeroData) -> String:
	var copy: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	var squad: Array[String] = [who.hero_id]
	for h: HeroData in copy.heroes:
		if not squad.has(h.hero_id) and squad.size() < 5:
			squad.append(h.hero_id)
	if not copy.start_expedition(1, squad, squad[0])["ok"]:
		return "no fight"
	var out: String = ""
	for i: int in 400:
		if copy.raid == null or copy.raid.outcome != "":
			break
		copy.raid.tick()
	for side: int in 2:
		for u: Object in copy.raid.living(side):
			out += "%d %.6f %.6f %.6f|" % [u.uid, u.pos.x, u.pos.y, u.hp]
	return out
