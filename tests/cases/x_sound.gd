extends TestCase
## Versions of the same sound, what each weapon sounds like, and whether a phone can play it.

const OFTEN: Array[String] = ["cut", "stab", "chop", "pierce", "scorch", "hit", "hurt", "block", "thud", "crit", "whiff", "shoot", "cast", "fall", "squeal"]


func title() -> String:
	return "Sounds: versions, weapons, a phone's speaker"


func run() -> void:
	_versions()
	_weapons()
	_phone()
	_stepping_back()
	_roofs()
	finished = true


func _versions() -> void:
	var few: Array[String] = OFTEN.filter(func(n: String) -> bool: return Sound.versions(n).size() < 4)
	check(few.is_empty(), "everything heard often in a fight has four versions or more", ", ".join(few))
	var twice: int = 0
	var uneven: int = 0
	for n: String in OFTEN:
		var last: String = ""
		var heard: Dictionary = {}
		var rounds: int = 40
		for i: int in Sound.versions(n).size() * rounds:
			var one: String = Sound.pick(n)
			twice += int(one == last)
			last = one
			heard[one] = int(heard.get(one, 0)) + 1
		uneven += int(heard.values().any(func(k: int) -> bool: return k != rounds) or heard.size() != Sound.versions(n).size())
	same([twice, uneven], [0, 0], "no version is played twice running, and all of them come round equally often")
	same(Sound.pick("death"), "death", "a sound with one version is that version")
	same(Sound.versions("star_1"), ["star_1"] as Array[String], "a number in a name is not taken for a version")

	_tunes()


## Everybody has a tune, it is theirs, and at the end the last note does not come.
func _tunes() -> void:
	var all: Dictionary = {}
	var fine: bool = true
	for i: int in 400:
		var t: Array[Dictionary] = Tune.of("hero_%d" % i, "Somebody %d" % i)
		all[str(t)] = true
		fine = fine and t.size() == 6 and t.all(func(n: Dictionary) -> bool: return int(n["n"]) >= 1 and int(n["n"]) <= Tune.HIGH) and [1, 6].has(t[-1]["n"])
		for k: int in range(1, 5):
			fine = fine and t[k]["n"] != t[k - 1]["n"] and t[k]["at"] > t[k - 1]["at"]
	check(fine, "a tune is six notes that are there, moves with each one, and comes home")
	check(all.size() > 340, "of 400 people hardly two share one", str(all.size()))
	same(Tune.of("a", "b"), Tune.of("a", "b"), "the same person always has the same")
	var cut: Array[Dictionary] = Tune.cut_short("a", "b")
	var whole: Array[Dictionary] = Tune.of("a", "b")
	check(cut.size() == 5 and cut[4]["at"] > whole[4]["at"] and cut.map(func(n: Dictionary) -> int: return n["n"]) == whole.slice(0, 5).map(func(n: Dictionary) -> int: return n["n"]), "at the end it is slower and the last note is missing")
	check(range(1, Tune.HIGH + 1).all(func(k: int) -> bool: return ResourceLoader.exists("res://assets/audio/tune_%d.wav" % k)), "and every note is recorded")


func _weapons() -> void:
	var s: GameSession = raid(93)
	var u: CombatUnit = s.raid.units[0]
	var made: Dictionary = {}
	for kind: String in Tables.table("heroes")["weapons"]:
		u.hero.weapon["kind"] = kind
		u.hero.equipped_weapon_durability = 50.0
		if ArenaView.BLOWS.has(kind):
			made[kind] = ArenaView.blow_sound(u)
	same(made.size(), Tables.table("heroes")["weapons"].size(), "every weapon has a sound of its own to land with")
	same([made["axe"], made["bow"], made["staff"]], ["chop", "pierce", "scorch"], "and it is the one it makes")
	var strange: Array[String] = []
	for look: String in Tables.table("floors_1_20")["scavenged"]:
		if not look.begins_with("_") and not ArenaView.BLOWS.has(Tables.table("floors_1_20")["scavenged"][look]["kind"]):
			strange.append(look)
	check(strange.is_empty(), "so has everything that can be picked up from the ground", ", ".join(strange))
	u.scavenged = "main_cleaver"
	same(ArenaView.blow_sound(u), "chop", "and a goblin's cleaver is heard as one")
	u.scavenged = ""
	u.hero.equipped_weapon_durability = 0.0
	same(ArenaView.blow_sound(u), "hit", "a broken one is only a fist")
	var unknown: Array = ArenaView.VOICE.keys().filter(func(k: String) -> bool: return not Tables.table("floors_1_20")["monsters"].has(k))
	check(unknown.is_empty(), "the voices belong to monsters that exist", str(unknown))


## A phone's speaker plays next to nothing under 300 Hz. This takes the bottom away the way it does and asks what is left.
func _phone() -> void:
	var faint: Array[String] = []
	for n: String in OFTEN + ["death", "slam", "burst", "roar", "part_break", "ambush", "doors", "heart"]:
		for f: String in Sound.versions(n):
			var raw: PackedByteArray = FileAccess.get_file_as_bytes("res://assets/audio/%s.wav" % f)
			var rate: float = raw.decode_u32(24)
			var keep: float = exp(-TAU * 300.0 / rate)
			var before: float = 0.0
			var out: float = 0.0
			var twice: float = 0.0
			var was: float = 0.0
			var power: float = 0.0
			var most: float = 0.0
			var share: float = exp(-1.0 / (0.05 * rate))
			for i: int in range(44, raw.size() - 1, 2):
				var v: float = raw.decode_s16(i) / 32768.0
				out = keep * (out + v - before)
				before = v
				twice = keep * (twice + out - was)
				was = out
				power = share * power + (1.0 - share) * twice * twice
				most = maxf(most, power)
			if linear_to_db(sqrt(most)) < -33.0:
				faint.append("%s %.0f" % [f, linear_to_db(sqrt(most))])
	check(faint.is_empty(), "nothing in a fight disappears on a phone", ", ".join(faint))


func _stepping_back() -> void:
	check(Sound.ROOM_FOR.has("death") and Sound.STEP_BACK < -5.0, "blows step back when one of ours dies")
	var gone: Array = (Sound.ROOM_FOR.keys() + Sound.GAPS.keys() + Sound.STEADY).filter(func(n: String) -> bool: return Sound.versions(n).is_empty())
	check(gone.is_empty(), "every rule is about a sound that exists", str(gone))


func _roofs() -> void:
	var c: CitadelState = account(41, 2).citadel
	check(Sound.LOOPS.has(Hearing.rain_on(c, "mess")), "rain has a sound on the roofs of this land")
	c.dress["mess"] = {"roof": "copper"}
	same(Hearing.rain_on(c, "mess"), "rain_tin", "and another on copper")
	c.dress["mess"] = {"roof": "thatch"}
	same(Hearing.rain_on(c, "mess"), "rain_straw", "and another on straw")
	same([Hearing.pulls(0.0, 1.0), Hearing.pulls(1.0, 1.0), Hearing.pulls(1.0, 0.0)], [3, 3, 8], "the water is a long way down in a dry summer")
	check(["well_chain", "chalk", "boil", "lid", "thunder_far"].all(func(n: String) -> bool: return not Sound.versions(n).is_empty()), "and the small things have a recording")
