extends TestCase
## What is heard, section J of docs/BUILD_LIST.md. None of it may touch a fight: these only listen.


func title() -> String:
	return "Hearing: thinning music, few sounds at once, blows and surfaces, walls, home, lands, silence, a lullaby"


func run() -> void:
	_thinning()
	_few_at_once()
	_blows_and_surfaces()
	_walls()
	_held_breath()
	_home_and_lands()
	_lullaby()
	finished = true


func _thinning() -> void:
	var s: GameSession = raid(93)
	var sim: CombatSimulator = s.raid
	var ours: Array = sim.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.team == 0)
	var music: String = "boss" if sim.the_boss() != null else "fight"
	check(Soundscape.fallen(sim) == 0.0 and Soundscape.tower_mix(sim, false)[music] == -5.0, "with everybody standing the music is whole")
	var before: float = -5.0
	for i: int in ours.size() - 1:
		(ours[i] as CombatUnit).dead = true
		var now: float = Soundscape.tower_mix(sim, false)[music]
		check(now < before, "each one who falls takes some of it (%d: %.1f dB)" % [i + 1, now])
		before = now
	Sound._buses()
	Sound.thin(Soundscape.fallen(sim))
	var bus: int = AudioServer.get_bus_index("Music")
	var high: AudioEffectHighPassFilter = AudioServer.get_bus_effect(bus, 0)
	check(AudioServer.is_bus_effect_enabled(bus, 0) and high.cutoff_hz > 300.0, "and its low end goes (%.0f Hz)" % high.cutoff_hz)
	Sound.thin(0.0)
	check(not AudioServer.is_bus_effect_enabled(bus, 0), "home again, it is whole")


func _few_at_once() -> void:
	var full: Array[Dictionary] = []
	for i: int in Sound.AT_ONCE:
		full.append({"rank": 0 if i == 3 else 1, "left": 1.0 + i})
	check(Sound.gives_way(full.slice(0, 5), 0) == -1, "while there is room, anything is heard")
	check(Sound.gives_way(full, 3) == 3, "what must be heard takes the place of the least important")
	for row: Dictionary in full:
		row["rank"] = 2
	check(Sound.gives_way(full, 0) == -2, "a footstep does not take the place of news")
	check(Sound.gives_way(full, 2) == 0, "among equals, the one nearest its end goes")
	check(Sound.rank("death") > Sound.rank("hit") and Sound.rank("hit") > Sound.rank("step_stone") and Sound.rank("star_3") == 3, "a death before a blow before a step")
	var gone: Array = Sound.RANK.keys().filter(func(n: String) -> bool: return Sound.versions(n).is_empty())
	check(gone.is_empty(), "every rank is about a sound that exists", str(gone))


func _blows_and_surfaces() -> void:
	var s: GameSession = raid(93)
	var foes: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 1)
	var ours: CombatUnit = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null)[0]
	var foe: CombatUnit = foes[0]
	var heard: Dictionary = {}
	for kind: String in ["goblin", "drowned_guard", "drowned", "drake", "hallstatue"]:
		foe.kind = kind
		heard[kind] = Soundscape.surface(foe)
	same(heard.values(), ["punch", "block", "mail", "snap", "smash"], "a blade on skin, plate, mail, scale and stone is not one sound")
	ours.hero.visual["body"] = "body_plate"
	same(Soundscape.surface(ours), "block", "and iron of ours rings when it is struck")
	check(Sound.versions("punch").size() >= 2 and ["block", "mail", "snap", "smash", "thud"].all(func(n: String) -> bool: return not Sound.versions(n).is_empty()), "every one of them is a recording")
	var view: String = FileAccess.get_file_as_string("res://render/arena/ArenaView.gd")
	check(view.count("Soundscape.under(u)") == 2, "a blow given and a blow taken are both layered")


func _walls() -> void:
	var s: GameSession = raid(93)
	var sim: CombatSimulator = s.raid
	var before: Array = sim.bp.walls
	sim.bp.walls = [{"x": 10.0, "gap_from": -1.0, "gap_to": 1.0}]
	for u: CombatUnit in sim.units:
		if u.hero != null:
			u.pos = Vector2(4.0, 0.0)
	check(Soundscape.walled(sim, Vector2(14.0, 0.0)) and not Soundscape.walled(sim, Vector2(7.0, 0.0)), "beyond the wall is dull, this side of it is not")
	for u: CombatUnit in sim.units:
		if u.hero != null:
			u.pos = Vector2(12.0, 0.0)
			break
	check(not Soundscape.walled(sim, Vector2(14.0, 0.0)), "with one of ours through, it is heard as it is")
	sim.bp.walls = before
	Sound._buses()
	var dull: int = AudioServer.get_bus_index("Behind")
	check(dull > AudioServer.get_bus_index("Effects") and AudioServer.get_bus_send(dull) == &"Effects" and AudioServer.get_bus_effect(dull, 0) is AudioEffectLowPassFilter, "what is behind goes through a filter and then with the rest")


func _held_breath() -> void:
	var s: GameSession = raid(93)
	var sim: CombatSimulator = s.raid
	var foe: CombatUnit = sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 1)[0]
	foe.boss = true
	check(Soundscape.heaviest(foe), "a boss strikes heavily")
	var coming: Dictionary = {foe.uid: sim.time + 1.4}
	check(not Soundscape.hushed(sim, coming, 1.0), "not while there is more than half a second to go")
	sim.time += 1.0
	check(Soundscape.hushed(sim, coming, 1.0), "then nothing")
	coming = {foe.uid: sim.time + 0.9}
	check(Soundscape.hushed(sim, coming, 2.0), "half a second of the clock on the wall, at twice the speed too")
	foe.stagger = 1.0
	check(not Soundscape.hushed(sim, coming, 1.0) and coming.is_empty(), "a blow that was stopped holds nothing back")
	Sound._buses()
	Sound.silence(true)
	var bus: int = AudioServer.get_bus_index("Effects")
	check(AudioServer.is_bus_mute(bus) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music and blows are both still")
	Sound.silence(false)
	check(not AudioServer.is_bus_mute(bus), "and come back")


func _home_and_lands() -> void:
	check(Soundscape.household(12, false) < Soundscape.household(5, false) and Soundscape.household(5, false) < Soundscape.household(2, false), "the fewer there are, the longer the house is quiet")
	check(is_inf(Soundscape.household(0, false)) and Soundscape.household(5, true) > Soundscape.household(5, false), "empty, not a step; at night, hardly one")
	var lands: Array = Tables.table("arena_looks")["biomes"].keys()
	same(Soundscape.LAND.keys(), lands, "every land has its own")
	var own: Array = Soundscape.LAND.values()
	check(own.all(func(n: String) -> bool: return Sound.versions(n).size() == 1) and own.size() == lands.size(), "and it is there to be played")
	var elsewhere: Array[String] = []
	var folders: Array[String] = ["res://ui", "res://render", "res://core", "res://data"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			folders.append(folder + "/" + sub)
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".gd") or file.ends_with(".json"):
				var text: String = FileAccess.get_file_as_string(folder + "/" + file)
				for n: String in own:
					if text.count("\"" + n + "\"") > (1 if file == "Soundscape.gd" else 0):
						elsewhere.append("%s in %s" % [n, file])
	check(elsewhere.is_empty(), "and nothing else in the game plays it: %s" % str(elsewhere))
	check(Sound.versions("cloth").size() == 3 and Sound.versions("breath_m").size() > 1, "cloth and breath are there for who is near")


## One sings and stops halfway. Long after they are gone, the one who heard it sings it to the end.
func _lullaby() -> void:
	var s: GameSession = account(99, 5)
	var t: Dictionary = Lullaby.table()
	var cursors: Dictionary = s.cursors.duplicate()
	for day: int in range(1, 200):
		s.clock.hours = (day - 1) * 24
		Lullaby.dawn(s)
		if not s.lullaby.is_empty():
			break
	check(not s.lullaby.is_empty() and s.clock.day() >= int(t["from_day"]) and s.lullaby["singer"] != s.lullaby["heard"], "one of them sings, and another hears")
	same(s.cursors, cursors, "and no other chance is moved by it")
	var half: Array[Dictionary] = Lullaby.notes(s.lullaby)
	var singer: HeroData = s.hero(str(s.lullaby["singer"]))
	same(half.map(func(n: Dictionary) -> int: return n["n"]), Tune.of(singer.hero_id, singer.hero_name).slice(0, 3).map(func(n: Dictionary) -> int: return n["n"]), "it is their own tune, the one heard when they came")
	s.heroes.erase(singer)
	var gone: int = s.clock.day() + 1
	for day: int in [gone, gone + int(t["years"]) - 1]:
		s.clock.hours = (day - 1) * 24
		Lullaby.dawn(s)
	check(not bool(s.lullaby["whole"]), "not while the loss is new")
	s.clock.hours = (gone + int(t["years"]) - 1) * 24
	Lullaby.dawn(s)
	check(bool(s.lullaby["whole"]), "long after, it goes on to the end")
	var whole: Array[Dictionary] = Lullaby.notes(s.lullaby)
	check(half.size() == 3 and whole.size() > half.size() and whole.slice(0, 3) == half, "the same song, and now all of it")
	check(str(s.notes[-1]["text"]).contains(str(s.lullaby["singer_name"])) and str(s.notes[-1]["text"]).contains(str(s.lullaby["heard_name"])), "the words say whose it was and who sang it")
	check(GameSession.from_dict(s.to_dict()).lullaby == s.lullaby, "and the save remembers it")
