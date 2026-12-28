extends SceneTree
## One worker for tests/kill_test.sh. Plays a fixed script on a save slot and can be killed at any time.
##   ... --script res://tests/KillRun.gd -- <raid|pulls> <seed> <slot> <result file> [slow]
## With no save in the slot it starts from the beginning, otherwise it goes on from what is there.
## Everything it does next depends only on the state, never on how often it has been killed.

const PULLS: int = 260


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var g: Node = root.get_node("GameState")
	g.slot = a[2]
	g.paused = true                  # this script drives the fight itself, frame time must not
	var nap: int = 400 if a.size() > 4 and a[4] == "slow" else 0
	var resumed: bool = g.has_save()
	if resumed:
		g.load_account()
	else:
		g.new_account(int(a[1]), "Standard")
	if a[0] == "raid":
		_raid(g, resumed, nap)
	else:
		_pulls(g, nap)
	var d: Dictionary = g.session.to_dict()
	d["clock"] = g.session.clock.hours    # wall-clock fields differ between any two runs
	# The log mentions it when an old file was put back. Everything else has to be the same
	d["notes"] = (d["notes"] as Array).filter(func(n: Dictionary) -> bool: return not str(n["text"]).contains("It did not take"))
	var f: FileAccess = FileAccess.open(a[3], FileAccess.WRITE)
	f.store_buffer(var_to_bytes(d))
	f.close()
	quit()


## Floor 3 with five new people, who mostly die: deaths are what a cheat would want to undo.
func _raid(g: Node, resumed: bool, nap: int) -> void:
	var s: Object = g.session
	if not resumed:
		printerr("started")
	if not resumed or s.heroes.size() < 5 and s.raid == null and s.report.is_empty():
		s.floors_cleared = 2
		while s.heroes.size() < 5:
			g.summon("normal")
		for t: Dictionary in s.bonds.ties:
			t["settled"] = true
	if s.raid == null and s.report.is_empty():
		var squad: Array[String] = []
		for h: Object in s.heroes:
			h.loyalty = 60.0
			squad.append(h.hero_id)
		g.start_expedition(3, squad, squad[0])
	if resumed and s.raid != null:
		printerr("resumed at tick %d with %d dead" % [s.raid.ticks, s.raid.drops.size()])
	while s.raid != null and s.raid.outcome == "":
		var living: Array = s.raid.living(0)
		if s.raid.ticks % 90 == 50 and not living.is_empty():
			g.issue_tactical_arrow(living[0].pos, living[0].pos + Vector2(-2, 2))
		if s.raid.ticks % 350 == 200 and not living.is_empty():
			g.rally_flare(living[0].pos)
		g.advance_raid(0.05)
		if nap > 0:
			OS.delay_usec(nap * 10)
	if s.raid != null:
		g.finish_expedition()


## Pull, and make room by sending the first one away, a few hundred times.
func _pulls(g: Node, nap: int) -> void:
	var s: Object = g.session
	if int(s.cursors.get("HERO", 0)) == 0:
		s.citadel.gold = 100000000
		printerr("started")
	else:
		printerr("resumed at pull %d" % int(s.cursors["HERO"]))
	while int(s.cursors.get("HERO", 0)) < PULLS:
		if s.beds_left() <= 0:
			g.dismiss(s.heroes[0].hero_id)
		else:
			g.summon("normal")
		if nap > 0:
			OS.delay_usec(nap * 5)
