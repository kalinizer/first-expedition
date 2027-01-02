extends TestCase
## The living lobby, without a screen: one clock for watching, skipping and being away; the same day at every speed and
## frame rate; what people choose and why; and saying no.


func title() -> String:
	return "The living lobby: speeds, one simulation, decisions, refusals"


func run() -> void:
	_same_day()
	_switching()
	_mid_shift()
	_rations()
	_stops()
	_a_shift()
	_choices()
	_nights()
	_refusals()
	_nobody_dies()
	_old_saves()
	finished = true


## An account with something to do in it: posts, a feud, somebody close to the edge.
static func lived(seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value, 6)
	s.citadel.gold = 20000
	for row: Array in [[0, "yard"], [1, "mess"], [2, "smithy"]]:
		s.assign_hero_to_station(s.heroes[row[0]].hero_id, row[1])
	s.heroes[3].stress = 88.0
	s.heroes[2].loyalty = 14.0
	return s


## Everything but the unfinished part of the hour, which is what is allowed to differ.
static func life(s: GameSession) -> PackedByteArray:
	var d: Dictionary = s.to_dict()
	(d["clock"] as Dictionary).erase("carry")
	(d["clock"] as Dictionary).erase("seen")
	for n: Dictionary in d["notes"]:
		n["at"] = str(n["at"]).left(-3)           # said in the same hour; the minute is part of the unfinished hour
	return var_to_bytes(d)


## The Master's orders come at fixed hours, so that every run hears the same ones.
static func orders(s: GameSession, hour: int) -> void:
	if not s.decision.is_empty():
		s.decision = {}
	match hour:
		10:
			s.assign_hero_to_station(s.heroes[4].hero_id, "yard")
		14:
			s.order_everyone("rest")
		16:
			s.order_everyone("work")
		33:
			s.assign_hero_to_station(s.heroes[0].hero_id, "barracks")


## Lives until that hour in frames of 1/fps at that speed. Returns every hour that came by.
static func watch(s: GameSession, until: int, speed: float, fps: float) -> Array[int]:
	var hours: Array[int] = []
	var before: int = s.clock.hours
	while s.clock.hours < until:
		s.feed_live(speed / fps)
		if s.clock.hours != before:
			before = s.clock.hours
			hours.append(before)
			orders(s, before)
	return hours


func _same_day() -> void:
	for seed_value: int in [8101, 8102]:
		var skipped: GameSession = lived(seed_value)
		while skipped.clock.hours < 54:
			skipped.advance_hour()
			orders(skipped, skipped.clock.hours)
		var want: PackedByteArray = life(skipped)
		for speed: float in [1.0, 2.0, 3.0, 4.0, 5.0]:
			for fps: float in [30.0, 60.0]:
				var s: GameSession = lived(seed_value)
				watch(s, 54, speed, fps)
				check(life(s) == want, "two days at %dx and %d frames a second end exactly as if they had been skipped (%d)" % [int(speed), int(fps), seed_value])
	var pressed: GameSession = lived(8103)
	var seen: GameSession = lived(8103)
	pressed.wait_until_dawn()
	watch(seen, 10, 3.0, 60.0)
	var plain: GameSession = lived(8103)
	while plain.clock.hours < 30:
		plain.feed_live(5.0 / 60.0)
	check(pressed.clock.hours == 30 and life(plain) == life(pressed), "Skip shift is the same day, only at once")
	var away: GameSession = lived(8103)
	away.clock.last_seen_unix = 1000.0
	same(away.catch_up(1000.0 + 24.0 * 1200.0), 24, "eight real hours away are one day")
	Regard.comes_back(pressed, 8.0)                    # the only thing that is not the same: somebody had guessed when you would be back
	same(int(away.hearth.get("waited", 0)), 24, "worlds fall later by the hours nobody was there, see GameSession.ends_at")
	away.hearth.erase("waited")
	away.told["call"] = (pressed.told["call"] as Dictionary).duplicate()      # a day nobody was there does not count as one without a call
	check(life(away) == life(pressed), "and that day is the same one too")


## A different speed on every frame, pauses included.
func _switching() -> void:
	var s: GameSession = lived(8101)
	var plain: GameSession = lived(8101)
	var rng: DeterministicStream = DeterministicStream.new(5)
	var before: int = s.clock.hours
	var fed: float = 0.0
	var one_by_one: bool = true
	while s.clock.hours < 54:
		var seconds: float = rng.range_i(0, 5) / [30.0, 60.0, 144.0][rng.range_i(0, 2)]
		fed += seconds
		s.feed_live(seconds)
		one_by_one = one_by_one and s.clock.hours - before <= 1
		if s.clock.hours != before:
			before = s.clock.hours
			orders(s, before)
	while plain.clock.hours < 54:
		plain.advance_hour()
		orders(plain, plain.clock.hours)
	check(one_by_one and life(s) == life(plain), "changing speed on every frame skips no hour and repeats none")
	near(fed, 48.0 * DilationClock.LIVE_SECONDS_PER_HOUR, "48 hours took 480 lobby seconds", 0.2)
	var c: DilationClock = DilationClock.new()
	same(c.feed_live(9.9), 0, "not quite ten seconds is not an hour")
	same(c.label(), "Day 1  06:59", "though the clock on the wall has moved")
	same(c.feed_live(0.2), 1, "ten seconds are")
	c = DilationClock.new()
	c.feed_live(5.0)
	same(c.feed_offline(100.0), 0, "leaving half way through an hour")
	same(c.feed_offline(100.0 + 600.0), 1, "ten minutes away are the other half of it, counted once")


func _mid_shift() -> void:
	var s: GameSession = lived(8104)
	watch(s, 9, 1.0, 60.0)
	for i: int in 300:
		s.feed_live(1.0 / 60.0)
	check(s.clock.carry_real_seconds > 0.0 and s.clock.hours == 9, "stopped in the middle of an hour, in the middle of a shift")
	var t: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	check(bytes(t) == bytes(s), "saved there, it comes back byte for byte")
	for x: GameSession in [s, t]:
		watch(x, 60, 3.0, 60.0)
	check(bytes(t) == bytes(s), "and two days later nobody could tell which one was closed")


## One meal, one charge, however fast.
func _rations() -> void:
	for speed: float in [1.0, 5.0]:
		var s: GameSession = account(8105, 6)
		s.citadel.rations = 50.0
		var meals: int = 0
		var paid: bool = true
		while s.clock.hours < 78:
			var had: float = s.citadel.rations
			var hour: int = s.clock.hours
			s.feed_live(speed / 60.0)
			s.decision = {}
			var now: int = s.heroes.filter(func(h: HeroData) -> bool: return h.activity == "Eat").size() if s.clock.hours != hour else 0
			meals += now
			paid = paid and absf(had - s.citadel.rations - now * 0.5 * House.times(s.citadel, "ration")) < 0.0001
		check(paid and meals > 15, "at %dx every meal is paid for once, and nothing between meals" % int(speed), "%d meals" % meals)


func _stops() -> void:
	var r: GameSession = raid(8106)
	same(r.feed_live(100.0), 0, "life at home stands still during a fight")
	same(r.clock.hours, 6, "and its clock with it")
	for what: Array in [["trial", {"id": "x"}, "a Promotion trial"], ["decision", {"id": "x"}, "a choice nobody has made"], ["report", {"dead": []}, "a debrief nobody has read"]]:
		var s: GameSession = account(8107)
		s.set(what[0], what[1])
		check(s.feed_live(100.0) == 0 and s.clock.hours == 6 and s.clock.carry_real_seconds == 0.0, "nothing is lived and nothing is saved up during %s" % what[2])
	var c: DilationClock = DilationClock.new()
	var due: int = c.feed_live(35.0)
	c.give_back(due - 1)
	check(due == 3 and c.feed_live(0.0) == 2, "hours a choice got in the way of wait until it is made")


## The numbers are from the build before this one, for the same people on the same day.
func _a_shift() -> void:
	var want: Dictionary = GOLDEN
	for station: String in want:
		var s: GameSession = account(8110, 5)
		s.citadel.gold = 20000
		s.citadel.rations = 20.0
		var h: HeroData = s.heroes[0]
		for o: HeroData in s.heroes:
			o.equipped_weapon_durability = 10.0
			o.hunger = 0.0
			o.fatigue = 0.0
		s.assign_hero_to_station(h.hero_id, station)
		for i: int in 8:
			s.advance_hour()
			for o: HeroData in s.heroes.slice(1):
				o.hunger = 0.0
		near(shift_total(s, h, station), float(want[station]), "eight hours at the %s come to what they always did" % station, 0.01)


static func shift_total(s: GameSession, h: HeroData, station: String) -> float:
	match station:
		"yard":
			return float(h.skill_proficiencies[h.main_skill()])
		"mess":
			return s.citadel.rations
	return s.heroes.reduce(func(sum: float, o: HeroData) -> float: return sum + o.equipped_weapon_durability, 0.0)


const GOLDEN: Dictionary = {"yard": 92.0, "mess": 32.16, "smithy": 90.0}


func _choices() -> void:
	var changes: int = 0
	var broken: int = 0
	var blank: Array[String] = []
	var kinds: Dictionary = {}
	var at_night: int = 0
	var asleep: int = 0
	var worked: int = 0
	var day_hours: int = 0
	var rows: int = 0
	var starved: bool = false
	for seed_value: int in [8120, 8121, 8122]:
		var s: GameSession = account(seed_value, 6)
		s.citadel.rations = 60.0
		s.assign_hero_to_station(s.heroes[0].hero_id, "smithy")
		var last: Dictionary = {}
		for i: int in 24 * 5:
			s.advance_hour()
			s.decision = {}
			var hour: int = s.clock.hour_of_day()
			for h: HeroData in s.heroes:
				starved = starved or h.hunger >= 95.0
				kinds[h.activity] = true
				rows += 1
				if LobbyLife.now(s, h)["why"] == "" or LobbyLife.now(s, h)["do"] == "":
					blank.append("%s %s" % [h.activity, h.doing])
				if last.get(h.hero_id, "") != h.activity:
					changes += 1
				last[h.hero_id] = h.activity
				broken += int(h.lately.size() > LobbyLife.LATELY)
				if LobbyLife.night(hour) and hour != 22:
					at_night += 1
					asleep += int(h.activity == "Rest")
			if hour >= 8 and hour <= 17:
				day_hours += 1
				worked += int(s.heroes[0].activity == "Craft")
	check(blank.is_empty(), "everybody can say what they are doing and why, every hour", str(blank.slice(0, 2)))
	check(kinds.size() >= 6, "they do many different things without being told", str(kinds.keys()))
	check(changes / 90.0 < 9.0, "nobody flits about: fewer than nine changes a day each", "%.1f" % (changes / 90.0))
	check(broken == 0, "the panel remembers the last five things and no more")
	check(asleep > at_night * 0.9, "nearly everybody sleeps at night", "%d of %d" % [asleep, at_night])
	check(worked > day_hours * 0.8 and not starved, "a smith is at the anvil by day, and still eats", "%d of %d hours" % [worked, day_hours])
	# Room, friends and character
	var s: GameSession = account(8123, 9)
	var h: HeroData = s.heroes[0]
	h.hunger = 70.0
	for o: HeroData in s.heroes.slice(1):
		o.activity = "Eat"
	var ctx: Dictionary = {"hour": 12, "panic": 0.0, "rations": 20.0, "overcrowded": false, "has_friend": false, "has_feud": false, "grieving": false, "order": ""}
	same(float(LobbyLife.weigh(s, h, ctx)["scores"]["Eat"]), 0.0, "a full table turns away whoever can wait")
	h.hunger = 90.0
	check(float(LobbyLife.weigh(s, h, ctx)["scores"]["Eat"]) > 0.0, "and never whoever cannot")
	for o: HeroData in s.heroes.slice(1):
		o.activity = "Rest"
	h.hunger = 0.0
	s.bonds.ties.clear()
	h.personality_traits.clear()
	var alone: float = float(LobbyLife.weigh(s, h, ctx)["scores"]["Talk"])
	s.heroes[1].activity = "Talk"
	s.bonds.bind(h, s.heroes[1], "bonded", "x", "x")
	var with: Dictionary = LobbyLife.weigh(s, h, ctx)
	check(float(with["scores"]["Talk"]) > alone and with["who"]["Talk"] == s.heroes[1].given_name(), "a friend sitting there is a reason to sit down, and is the reason given")
	h.personality_traits.assign(["Lone Wolf"])
	check(float(LobbyLife.weigh(s, h, ctx)["scores"]["Talk"]) < float(with["scores"]["Talk"]), "less so for somebody who would rather be alone")
	# Everybody's own stream: a newcomer changes nothing for those who are here
	var few: GameSession = account(8124, 4)
	var more: GameSession = GameSession.from_dict(few.to_dict())
	few.heroes.pop_back()
	same(DeterministicStream.derive(few.root, "LIFE", 7 * LobbyLife.HEROES_AN_HOUR + 1).next_u64(), DeterministicStream.derive(more.root, "LIFE", 7 * LobbyLife.HEROES_AN_HOUR + 1).next_u64(), "each person draws from a stream of their own")


## People eat in the evening and sleep through, whoever was asked to stay stays, and a habit is only given as a reason by whoever has it.
func _nights() -> void:
	var meals: int = 0
	var dark: int = 0
	var slept: int = 0
	var up: int = 0
	var worked: int = 0
	var borrowed: Array[String] = []
	for seed_value: int in range(8160, 8166):
		var s: GameSession = account(seed_value, 6)
		s.citadel.gold = 50000
		s.assign_hero_to_station(s.heroes[0].hero_id, "smithy")
		s.assign_hero_to_station(s.heroes[1].hero_id, "mess")
		for i: int in 24 * 6:
			s.advance_hour()
			s.decision = {}
			for h: HeroData in s.heroes:
				var late: bool = LobbyLife.night(s.clock.hour_of_day())
				meals += int(h.activity == "Eat")
				dark += int(h.activity == "Eat" and late)
				slept += int(h.activity == "Rest" and late)
				up += int(h.activity != "Rest" and late)
				if h.lately[-1]["why"] == "nature" and not Nature.apart(h) and not h.personality_traits.any(func(t: String) -> bool: return (LobbyLife.rules()["traits"].get(t, {}) as Dictionary).has(h.activity)):
					borrowed.append("%s %s" % [h.activity, h.personality_traits])
		var long: HeroData = s.heroes[0]
		long.persistent_injuries.clear()
		long.fatigue = 0.0
		long.hunger = 0.0
		s.set_overtime(long.hero_id, true)
		for i: int in 8:
			s.advance_hour()
			s.decision = {}
			worked += int(long.activity == "Craft" or not long.overtime)
	check(dark * 5 < meals, "fewer than one meal in five is eaten in the dark", "%d of %d" % [dark, meals])
	check(slept > up * 9, "nine hours of the night in ten are slept", "%d and %d awake" % [slept, up])
	same(worked, 48, "a long shift is not left on a whim")
	check(borrowed.is_empty(), "'that is how they are' is only said of people who are", str(borrowed.slice(0, 3)))


func _refusals() -> void:
	var fair: HeroData = account(8130).heroes[0]
	fair.loyalty = 50.0
	fair.stress = 40.0
	same(LobbyLife.refusal_chance(fair), 0.0, "nobody who is well treated says no")
	var no: int = 0
	var reasons: int = 0
	var idle: bool = true
	var come_back: int = 0
	for i: int in 40:
		var s: GameSession = account(8200 + i, 3)
		var h: HeroData = s.heroes[0]
		s.assign_hero_to_station(h.hero_id, "smithy")
		for day: int in 2:
			while s.clock.hour_of_day() != 22:
				h.loyalty = 4.0
				s.advance_hour()
				s.decision = {}
				if LobbyLife.refusing(s, h):
					idle = idle and h.activity != "Craft"
				if s.clock.hours == h.no_until + 3 and h.activity == "Craft":
					come_back += 1
			if h.no_why != "" and h.asked_day == s.clock.day() and s.notes.any(func(n: Dictionary) -> bool: return n["text"] == h.no_why and n["about"] == h.hero_id):
				reasons += 1
			no += int(h.no_until > (s.clock.day() - 1) * 24)
			s.advance_hour()
	check(no >= 10 and no <= 45, "somebody who resents you says no on some days, not on all", "%d of 80 days" % no)
	check(reasons >= no * 0.9, "each time with a reason in the log, and the log knows whose", "%d of %d" % [reasons, no])
	check(idle, "and while it lasts they stay away from the work")
	check(come_back > 0, "then they go back to it", str(come_back))


## The worst month the base can give: no food, no beds, no trust.
func _nobody_dies() -> void:
	var s: GameSession = account(8140, 9)
	var names: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	for h: HeroData in s.heroes:
		h.add_injury("deep_gash")
		h.overtime = true
	for i: int in 24 * 30:
		s.citadel.rations = 0.0
		s.citadel.gold = 0
		for h: HeroData in s.heroes:
			h.stress = maxf(h.stress, 90.0)
			h.loyalty = minf(h.loyalty, 5.0)
		s.advance_hour()
		s.decision = {}
	check(s.heroes.map(func(h: HeroData) -> String: return h.hero_id) == names and s.memorial.fallen.is_empty(), "a month of hunger and grief at home kills nobody")


func _old_saves() -> void:
	for file: String in ["save_0_1_base.sav", "save_0_1_raid.sav"]:
		var r: Dictionary = IronmanSerializer.read("res://tests/fixtures/" + file)
		var s: GameSession = GameSession.from_dict(r["data"])
		check(s.heroes.all(func(h: HeroData) -> bool: return h.doing.is_empty() and h.lately.is_empty() and LobbyLife.now(s, h)["do"] != ""), "%s: nobody had a yesterday written down, and the panel can still be read" % file)
		if s.raid == null:
			for i: int in 24:
				s.advance_hour()
			check(s.heroes.all(func(h: HeroData) -> bool: return h.lately.size() >= 2 and LobbyLife.now(s, h)["why"] != ""), "and a day later they do")
