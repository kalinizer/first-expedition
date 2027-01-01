extends TestCase
## The figures with real bodies: whatever a hero or a monster can wear or hold has a model, and every movement of the game has its clip.

const KINDS: Array[String] = ["man", "woman", "goblin", "hob", "chief", "warg", "toad", "drake", "dragon", "egg", "wolf", "stag", "hart", "tusker", "moth", "worm", "statue", "castellan"]


func title() -> String:
	return "Live cast: a body for everybody, a clip for every movement"


func run() -> void:
	for k: String in Warm.BODIES:
		check(ResourceLoader.exists(LiveFigures.file_of(k)), "what is made ready beside the title is there: %s" % k)
	for her: String in ["", "her/"]:
		check(Warm.PICTURES.all(func(p: String) -> bool: return ResourceLoader.exists(StarLook.AT + her + p + ".png")), "and so are the pictures of the fine people %s" % her)
	_heroes()
	_monsters()
	_movements()
	_lying_about()
	_shown()
	finished = true


## The layers that no piece stands for. The back of long hair is one with the front.
## The finely made are left out here: their clothes come from their look and not from the layers, see _finely and x_wardrobe.
func _missing(all: Array[String], cut: String = "") -> Array[String]:
	var layers: Array[String] = []
	layers.assign(all.filter(func(l: String) -> bool: return l != "star" and l != "star_her"))
	var kind: String = LiveFigures.kind_of(layers)
	var out: Array[String] = []
	var bare: Array[String] = LiveFigures.pieces_of(kind, ["body_none"] as Array[String])
	for l: String in layers:
		if l.begins_with("hair_") or l.begins_with("head_bald"):
			continue
		if LiveFigures.pieces_of(kind, ["body_none", l] as Array[String], cut).size() <= bare.size():
			out.append(kind + ":" + l)
	return out


func _heroes() -> void:
	var known: Dictionary = ModularSpriteAssembler.sheet_meta("sprites")["variants"]
	var lost: Dictionary = {}
	var atlas: Array[DimensionData] = account(9100, 0).atlas
	for star: int in range(1, 7):
		for seed_value: int in 60:
			var s: Dictionary = MoebiusSummoner.summon(9100 + star, "Standard", "normal", seed_value, atlas).visual
			for awake: bool in [false, true]:
				for l: String in _missing(ModularSpriteAssembler.hero_layers(s, star, awake, seed_value % 5 == 0), LiveFigures.cut_of(s)):
					lost[l] = true
	check(lost.is_empty(), "360 recruits of every rank: nothing they wear is missing", str(lost.keys()))
	lost.clear()
	for seed_value: int in 60:
		var h: HeroData = MoebiusSummoner.summon(9101, "Standard", "normal", seed_value, atlas)
		h.star_rank = 1 + seed_value % 6
		for l: String in _finely(h):
			lost[l] = true
	check(lost.is_empty(), "and as they are shown now: a face, clothes, and what they carry", str(lost.keys()))
	lost.clear()
	var tried: int = 0
	for l: String in known:
		# grime_: HeroData.wound_layers names them, but no screen has ever drawn them, with sprites or without
		if l.contains("goblin") or l.contains("hob") or l.contains("warg") or l.contains("toad") or l.ends_with("_gob") or l.begins_with("grime_") or l in ["main_banner", "main_pot", "off_planks"]:
			continue
		tried += 1
		for m: String in _missing(["body_tunic" + ("_slim" if l.ends_with("_slim") else ""), l] as Array[String]):
			lost[m] = true
	check(lost.is_empty(), "and nothing else that was ever drawn for people is", "%d of %d: %s" % [lost.size(), tried, lost.keys()])
	lost.clear()
	for cut: String in Dna.PICKS["hair"]:
		var head: String = "head_" + str(Dna.SPRITE[cut])
		if LiveFigures.pieces_of("man", ["body_tunic", head] as Array[String], cut).size() <= LiveFigures.pieces_of("man", ["body_tunic"] as Array[String]).size() and cut != "bald":
			lost[cut] = true
	check(lost.is_empty(), "every haircut a portrait can have can be seen on the field", str(lost.keys()))


## What is not sewn for one of the finely made who should be.
func _finely(h: HeroData) -> Array[String]:
	var layers: Array[String] = ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false)
	var kind: String = LiveFigures.kind_of(layers)
	var sewn: Array[String] = LiveFigures.pieces_of(kind, layers, Carriage.cut(h))
	var known: Dictionary = LiveFigures._kind(kind).pieces
	var out: Array[String] = []
	if not kind.begins_with("star"):
		return [h.visual["body"] + " is shown the old way"]
	for p: String in sewn:
		var name: String = p.get_slice(":", 0)
		if name == "main" or name == "other":
			continue
		if name.begins_with("main_star_"):
			name = "wear_sword_" + name.get_slice("_", 2)
		if not name.begins_with("main_") and not name.begins_with("mark_") and not known.has(name):
			out.append(kind + ":" + p)
	if str(h.visual["main"]) != "" and not sewn.any(func(p: String) -> bool: return p.begins_with("main_") or p.begins_with("other:")):
		out.append("empty hands: " + str(h.visual["main"]))
	return out


func _monsters() -> void:
	var lost: Dictionary = {}
	var seen: int = 0
	for kind: String in Tables.table("floors_1_20")["monsters"]:
		var row: Dictionary = MonsterFactory.row(kind)
		if not row.has("layers"):
			continue
		for who: int in 12:
			seen += 1
			for l: String in _missing(ModularSpriteAssembler.monster_layers(ModularSpriteAssembler.looks_of(kind, who))):
				lost[l] = true
	for guard: bool in [true, false]:
		for l: String in _missing(ModularSpriteAssembler.chief_layers(guard)):
			lost[l] = true
	check(seen > 0 and lost.is_empty(), "every monster and boss is whole", "%d looked at, missing %s" % [seen, lost.keys()])


func _movements() -> void:
	var lost: Array[String] = []
	for kind: String in KINDS:
		var spans: Dictionary = LiveFigures._kind(kind).spans
		for state: String in Tables.table("sprite_frames")["states"]:
			var act: String = LiveFigures.act_of(kind, state, ["main_sword"] as Array[String])
			if not spans.has(act):
				lost.append("%s %s -> %s" % [kind, state, act])
	check(lost.is_empty(), "every body knows every movement the game plays", str(lost))
	var same_length: bool = true
	for state: String in ["walk", "weapon_swing", "hit", "death"]:
		var r: Dictionary = Tables.table("sprite_frames")["states"][state]
		var n: int = (r["drawings"] as Array).size() - (0 if r.get("loop", false) else 1)
		same_length = same_length and absf(float(LiveFigures._kind("man").spans[state][1]) - n / float(r["fps"])) < 0.01
	check(same_length, "and takes as long over it as the drawings did, so blows land when they are seen to")


func _lying_about() -> void:
	var lost: Array[String] = []
	for l: String in Tables.table("floors_1_20")["scavenged"]:
		var layers: Array[String] = ["main_" + l.trim_prefix("main_")]
		if LiveFigures.pieces_of(LiveFigures.kind_of(layers), layers).is_empty():
			lost.append(l)
	check(lost.is_empty(), "weapons that can be picked up can be seen", str(lost))


## Adds, moves and takes away real ones.
func _shown() -> void:
	var live: LiveFigures = LiveFigures.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(live)
	live.cast_shadows(Vector2(0.5, -0.3))
	var sword: Array[String] = ["body_coat", "head_pony", "main_sword", "off_round"]
	for i: int in 12:
		live.begin()
		live.add("a", sword, 0, Vector3.ZERO, "walk" if i < 6 else "weapon_swing", i * 0.05, Vector2(1, 0), 0.05, 0.0, 0.0, 0.0)
		live.add("b", ["body_warg_rider"] as Array[String], 0, Vector3(2, 0, 0), "walk", i * 0.05, Vector2(-1, 0), 0.05, 0.0, 0.0, 0.0)
		live.finish(0.05)
	same(live._bodies.size(), 3, "a hero, a warg and the one who rides it")
	live.begin()
	live.add("a", sword, 0, Vector3.ZERO, "idle", 0.0, Vector2(1, 0), 0.05, 0.0, 0.0, 0.0)
	live.finish(0.05)
	same(live._bodies.size(), 1, "and who is no longer drawn is gone")
	live.free()
