extends TestCase
## What is heard, section J of docs/BUILD_LIST.md. None of it may touch a fight: these only listen.


func title() -> String:
	return "Hearing: thinning music, few sounds at once, blows and surfaces, walls, home, lands, silence, a lullaby"


func run() -> void:
	_thinning()
	_few_at_once()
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
