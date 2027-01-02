extends TestCase
## Looks of the finely made: the text they are written in, what may be put on, and that none of it is ever read by a rule.


const PINNED: String = "FW1-AQQFBAiZg4SPhHRwfoGAgXeegYl-AQAAAQMBAQABAQkHAQYJAQAAAgAAAAQABAAAcw"


func title() -> String:
	return "Wardrobe: looks there and back, every choice has its piece, the closet, and a fight that does not care"
## Clothes from home that bring something else than boots and trousers. Long linen and a tunic hang over bare legs.
const FEET: Dictionary = {"linen": "folk_linen_feet", "toga": "folk_toga_feet", "poncho": "folk_poncho_feet"}
const LEGS: Dictionary = {"kimono": "folk_kimono_legs", "poncho": "folk_poncho_legs", "kaftan": "folk_kaftan_legs", "linen": "skin_legs", "toga": "skin_legs"}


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
	same([StarLook.pick(filled, "beard"), StarLook.pick(filled, "years"), StarLook.pick(filled, "skin_mark")], ["none", "young", "nothing"], "and gives nobody a beard they did not have")
	check(not t.contains("!") and not t.contains(";") and not t.contains("~"), "and has none of the signs that LiveFigures cuts at")

	# every choice has something to show
	var fine: Dictionary = _names(StarLook.AT + "man.glb").merged(_names(StarLook.folk_file(false, false)))          # what comes from home has a file of its own
	var light: Dictionary = _names(StarLook.AT + "star.glb").merged(_names(StarLook.folk_file(false, true)))
	var carved: Dictionary = _names(Worn.FILE)          # one file for both bodies and both copies
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var missing: Dictionary = {}
	for i: int in 400:
		var one: PackedByteArray = StarLook.shaken(d, 1.0, rng)
		if StarLook.read(StarLook.text(one)) != one:
			missing["unreadable"] = true
		for p: String in StarLook.pieces(one) + ["wear_sword_" + StarLook.pick(one, "sword")]:
			if p.begins_with("worn:"):
				if not carved.has(p.get_slice(":", 1)): missing[p] = true
				continue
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
	for of_hers: Array in [["fine ", _names(StarLook.home(d) + "man.glb").merged(_names(StarLook.folk_file(true, false)))], ["light ", _names(StarLook.home(d) + "star.glb").merged(_names(StarLook.folk_file(true, true)))]]:
		for i: int in 200:
			for p: String in StarLook.pieces(StarLook.shaken(d, 1.0, rng)):
				if not (carved.has(p.get_slice(":", 1)) if p.begins_with("worn:") else (of_hers[1] as Dictionary).has(p)): missing[of_hers[0] + p] = true
	same(missing.keys(), [], "everything that can be chosen is there for her, detailed and light")
	same(_joints(StarLook.home(d) + "man.glb"), _joints(StarLook.home(d) + "star.glb"), "both copies of her have the same bones")
	for sword: String in StarRoom.STANCES:
		check(StarFigure.stances(true).has(StarRoom.STANCES[sword]), "there is a way for her to stand with %s" % sword)
	# her pictures are squeezed for the card as his are: uncompressed, one fight with a woman in it costs a phone 150 MB more
	for picture: String in ["wear", "wear_n", "skin", "face", "small_wear", "small_face", "folk_wear", "folk_wear_n", "folk_small"]:
		check((load(StarLook.home(d) + picture + ".png") as Texture2D).get_image().is_compressed(), "her %s is compressed" % picture)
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
	check(fight.contains("|"), "there is a fight to compare", fight.left(60))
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

	_born()
	_marked()
	_in_bed()
	_rim()
	same(FigureStage.in_hand(["body_tunic", "main_spear", "off_round", "star"] as Array[String]), ["main_spear", "off_round", "star"] as Array[String], "in a portrait a spear and a shield are still in their hands")
	check(FigureStage.in_hand(["body_tunic", "main_sword", "star_her"] as Array[String]).is_empty(), "a sword they hold themselves")

	# over the line to a server
	same(CommandGate.open("dress_up", [who.hero_id, t])["why"], "", "a server hears it")
	same(CommandGate.open("dress_up", [who.hero_id, ""])["why"], "", "also the way back")
	check(CommandGate.open("dress_up", [who.hero_id, "x".repeat(5000)])["why"] != "" and CommandGate.open("keep_outfit", [7])["why"] != "", "and turns nonsense away")
	finished = true


## What somebody is born to: the same for ever, their own, beaten only by what was chosen, and read without writing anything.
func _born() -> void:
	var s: GameSession = account(4812, 12)
	var people: Array = s.heroes.filter(func(h: HeroData) -> bool: return StarLook.has(h.visual))
	same(people.size(), s.heroes.size(), "every recruit is one of the finely made")
	var bearded: int = 0
	for i: int in 120:
		var v: Dictionary = HeroCaller.summon(4000 + i, "Standard", "normal", 10 + i, s.atlas).visual
		var born: PackedByteArray = StarLook.born(v, 1)
		bearded += int(StarLook.pick(born, "beard") != "none")
		if StarLook.hers(born) and StarLook.pick(born, "beard") != "none" or not StarLook.hers(born) and StarLook.pick(born, "beard") != Dna.pick(Dna.of(v), "beard"):
			check(false, "a beard is the one in their genes, and hers is none", str(v))
	check(bearded > 15, "men with beards are called as well (%d of 120)" % bearded)
	var before: String = JSON.stringify(s.to_dict())
	var seen: Array[String] = []
	for h: HeroData in people:
		seen.append(StarLook.text(StarLook.of(h.visual, h.star_rank)))
		var layers: Array[String] = ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false)
		var sewn: Array[String] = LiveFigures.pieces_of(LiveFigures.kind_of(layers), layers, Carriage.cut(h))
		var home: String = str(h.visual.get("folk", "none"))
		var whole: Array = ["wear_under", "wear_trousers", "wear_boots"] if home == "none" else [FEET.get(home, "wear_boots"), LEGS.get(home, "wear_trousers")] + StarLook.FOLK_PARTS[home]
		check(whole.all(func(p: String) -> bool: return sewn.has(p)) and (home != "none" or sewn.has("wear_coat") or sewn.has("wear_vest")), "%s is dressed" % h.given_name())
	same(JSON.stringify(s.to_dict()), before, "looking at people changes nothing in a save")
	var again: GameSession = GameSession.from_dict(JSON.parse_string(before))
	LiveFigures._cuts.clear()          # as after a restart
	var after: Array[String] = []
	for h: HeroData in again.heroes:
		after.append(StarLook.text(StarLook.of(h.visual, h.star_rank)))
	same(after, seen, "the same people after saving, loading and starting over")
	# written down once: a change to how looks are born shows itself here, and would change everybody in every save
	# PINNED is from before there was grey: read, it has to be the same person still
	same(StarLook.text(StarLook.born({"face": 4812, "body": "body_leather", "head": "head_crop", "main": "main_sword", "skin": 2, "hair": 1, "cloth": 3, "trim": 0}, 3)), StarLook.text(StarLook.read(PINNED)), "somebody pinned looks as they did")

	var h: HeroData = people[0]
	var born: PackedByteArray = StarLook.of(h.visual, h.star_rank)
	var chosen: String = StarLook.text(StarLook.dressed(born, StarLook.SETS["Dawn"]))
	check(s.dress_up(h.hero_id, chosen)["ok"] and StarLook.text(StarLook.of(h.visual, 5)) == chosen and LiveFigures.cut_of(h.visual, 5).ends_with("!" + chosen), "a kept look wins over the born one, at any rank")
	check(s.dress_up(h.hero_id, "")["ok"] and StarLook.of(h.visual, h.star_rank) == born, "and \"As they came to us\" brings the born one back")

	# a save from before there was any of this: no face seed, no kind of face, no cut
	var old: Dictionary = JSON.parse_string(before)
	for one: Dictionary in old["heroes"]:
		for key: String in ["face", "look", "cut", "mark", "elder", "dna", "wardrobe"]:
			(one["visual"] as Dictionary).erase(key)
	var opened: GameSession = GameSession.from_dict(old)
	var kept: String = JSON.stringify(opened.to_dict())
	for one: HeroData in opened.heroes:
		var layers: Array[String] = ModularSpriteAssembler.hero_layers(one.visual, one.star_rank, false)
		check(not LiveFigures.pieces_of(LiveFigures.kind_of(layers), layers, Carriage.cut(one)).is_empty(), "somebody from an old save can be shown")
	same(JSON.stringify(opened.to_dict()), kept, "and their save is left as it was")

	# a promotion adds and repaints nothing; three hundred people are three hundred looks
	var all: Dictionary = {}
	var repainted: int = 0
	var clash: int = 0
	var atlas: Array[DimensionData] = account(9100, 0).atlas
	for i: int in 300:
		var one: HeroData = HeroCaller.summon(9100, "Standard", "normal", i, atlas)
		one.visual["face"] = DeterministicStream.derive(9100, "FACE", i).next_u64()          # a face of their own, as GameSession gives everybody
		var low: PackedByteArray = StarLook.born(one.visual, 1)
		var high: PackedByteArray = StarLook.born(one.visual, 7)
		all[StarLook.born(one.visual, one.star_rank).hex_encode()] = true
		for f: String in ["hair", "hair_color", "skin", "eyes", "kind", "main", "second", "lining", "leather"]:
			repainted += int(low[StarLook.place(f)] != high[StarLook.place(f)])
		for d: PackedByteArray in [low, high]:
			if StarLook.read(StarLook.text(d)) != d or ([0, 13].has(int(d[StarLook.place("main")])) or [0, 13].has(int(d[StarLook.place("second")]))) and [0, 5].has(int(d[StarLook.place("metal")])):
				clash += 1
	same(all.size(), 300, "no two of 300 are born alike")
	same(repainted, 0, "a promotion changes nobody's face, hair or colours")
	same(clash, 0, "every one of them can be written down, and nobody is born to blue and gold")

	# called since there were twelve cuts: born to all of them. Somebody who was there before keeps the one they had
	var born_to: Dictionary = {}
	var older: Dictionary = {}
	for i: int in 600:
		var one: HeroData = HeroCaller.summon(9100, "Standard", "normal", i, atlas)
		born_to[StarLook.pick(StarLook.born(one.visual), "hair")] = true
		one.visual.erase("cuts")
		older[StarLook.pick(StarLook.born(one.visual), "hair")] = true
	same(born_to.size(), StarLook.list_of("hair").size(), "every cut is seen on somebody who is called now")
	check(older.keys().all(func(c: String) -> bool: return StarLook.list_of("hair").find(c) < 7), "nobody from before wakes with a new cut")

	# no hats yet: whoever wears a helmet or a hood by the old figures shows their own hair here
	var man: LiveFigures.Kind = LiveFigures._kind("man")
	for head: String in ["head_helm", "head_hood", "head_bandana", "head_bald"]:
		var sewn: Array[String] = StarLook.to_sew(["body_plate", head] as Array[String], StarLook.text(StarLook.born({"face": 7, "body": "body_plate", "head": head, "main": "main_sword"}, 4)), "", man)
		check(sewn.has("cap") and sewn.any(func(p: String) -> bool: return p.begins_with("hair_")) and not sewn.any(func(p: String) -> bool: return p.contains("hat_")), "%s has hair and no hat" % head)


## Wounds and keepsakes on the finely made: the chosen look stays, and they are seen.
func _marked() -> void:
	var s: GameSession = account(4812, 2)
	var h: HeroData = s.heroes[0]
	var chosen: String = StarLook.text(StarLook.dressed(StarLook.of(h.visual), StarLook.SETS["Ashen"]))
	s.dress_up(h.hero_id, chosen)
	var layers: Array[String] = ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false)
	var kind: String = LiveFigures.kind_of(layers)
	var bare: String = LiveFigures.cut_of(h.visual, h.star_rank, Toll.step(h))        # without the odd thing everybody has
	var plain: int = (LiveFigures._dress(LiveFigures._kind(kind), LiveFigures.pieces_of(kind, layers, bare))[0] as ArrayMesh).surface_get_array_len(0)
	var marks: Array[String] = []
	for lasting: String in Carriage.MARKS:
		h.lasting_marks.assign([lasting])
		marks.append(Carriage.MARKS[lasting])
		var cut: String = Carriage.cut(h)
		same(StarLook.code_of(cut), chosen, "the chosen look stays with %s" % lasting)
		var sewn: Array[String] = LiveFigures.pieces_of(kind, layers, cut)
		check(sewn[0].contains(chosen) and sewn.has("mark_" + str(Carriage.MARKS[lasting])), "and the mark is to be sewn")
	h.lasting_marks.clear()
	for mark: String in marks + ["keep", "band"] + Carriage.ODD:
		var with: Array = LiveFigures._dress(LiveFigures._kind(kind), LiveFigures.pieces_of(kind, layers, bare + LiveFace.FIRST + mark))
		var mesh: ArrayMesh = with[0]
		check(mesh.surface_get_array_len(0) > plain and (mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray).count(Color()) < plain and Array(mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]).any(func(c: Color) -> bool: return floori(c.b * 16.0) == 2), "%s can be seen on them" % mark)


## Asleep or on a cot only the head shows, and it is still theirs.
func _in_bed() -> void:
	var s: GameSession = account(4812, 2)
	var h: HeroData = s.heroes[0]
	var worn: Dictionary = {"by_job": {}, "base": ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false)}
	for doing: String in ["sleep", "cot"]:
		var layers: Array[String] = CitadelCrowd._dressed_for(worn, doing)
		var kind: String = LiveFigures.kind_of(layers)
		var sewn: Array[String] = LiveFigures.pieces_of(kind, layers, Carriage.cut(h))
		check(kind.begins_with("star") and sewn.has("cap") and sewn.any(func(p: String) -> bool: return p.begins_with("hair_")) and not sewn.has("wear_coat") and not sewn.has("wear_trousers"), "%s: their own head and nothing under the blanket" % doing)


## The pale line round the squad in a fight.
func _rim() -> void:
	var s: GameSession = account(4812, 2)
	var h: HeroData = s.heroes[0]
	var live: LiveFigures = LiveFigures.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(live)
	var layers: Array[String] = ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false)
	for lined: bool in [false, true]:
		var opts: Dictionary = Carriage.opts(h)
		if lined:
			opts["edge"] = Color.WHITE
		live.begin()
		live.add("a", layers, 0, Vector3.ZERO, "idle", 0.0, Vector2.DOWN, 0.05, 0.0, 0.0, 0.0, 1.0, opts)
		live.finish(0.05)
		var m: Material = (live._bodies["a"] as LiveFigures.Body).mesh.material_override
		var found: bool = false
		while m != null:
			found = found or (m as ShaderMaterial).shader.resource_path.ends_with("star_edge.gdshader")
			m = m.next_pass
		same(found, lined, "a pale line round the finely made when asked for")
	live.free()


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
	calm(copy)          # or somebody refuses, and two times no fight is the same as well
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
