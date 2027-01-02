class_name DaysRun extends RefCounted
## The body of tests/Days.gd, apart because it names project classes.

const WISHES: Array[String] = ["workshop", "altar", "arena", "barracks", "tactics", "gifts", "quarters", "yard", "mess", "smithy", "plaza", "memorial"]

var flow: Dictionary = {}          # what gold went on and came from
var seen: Dictionary = {}          # event id -> times
var gaps: Dictionary = {}          # event id -> days between two of the same
var last: Dictionary = {}
var done: Dictionary = {}          # things that happened, by name
var built_on: Dictionary = {}      # building -> [day]
var refused: Dictionary = {}       # reasons a command gave
var arcs: Dictionary = {}            # which story was found how often, and how it ended
var picks: Dictionary = {}


func _tally(d: Dictionary, k: String, n: float = 1.0) -> void:
	d[k] = float(d.get(k, 0.0)) + n


## Runs a command and books what it did to the purse.
func _do(s: GameSession, what: String, c: Callable) -> Dictionary:
	var before: int = s.citadel.gold
	var r: Dictionary = c.call()
	if s.citadel.gold != before:
		_tally(flow, what, s.citadel.gold - before)
	if r.get("ok", false):
		_tally(done, what)
	else:
		_tally(refused, "%s: %s" % [what, r.get("reason", "?")])
	return r


func _decide(s: GameSession, days: int) -> void:
	if not s.trial.is_empty():
		s.conclude_promotion()
	if s.decision.is_empty():
		return
	var id: String = s.decision["id"]
	_tally(seen, id)
	var k: String = "%d %s" % [s.root, id]
	if last.has(k):
		(gaps.get_or_add(id, []) as Array).append(s.clock.day() - int(last[k]))
	last[k] = s.clock.day()
	var fits: Array = s.decision_choices().filter(func(c: Dictionary) -> bool: return s.choice_problem(c) == "")
	if fits.is_empty():
		_tally(refused, "NO WAY OUT of " + id)
		s.decision = {}
		return
	var c: Dictionary = fits[(days + int(seen[id])) % fits.size()]
	_tally(picks, "%s/%s" % [id, c["id"]])
	_do(s, "decision " + id, func() -> Dictionary: return s.resolve_decision(c["id"]))


func _keep_house(s: GameSession, bot: TestBot, day: int) -> void:
	var before: int = s.citadel.gold
	bot.purse = 1700 if s.heroes.size() < 7 else 9000
	bot.forges = day % 4 == 0
	bot.manage()
	_tally(flow, "summons and forge", s.citadel.gold - before)
	# Someone at each post worth having
	var spare: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.persistent_injuries.is_empty() and h.station in ["yard", "barracks"])
	spare.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.level < b.level)
	var posts: Array[String] = ["workshop", "altar", "tactics", "dig", "dig", "arena"]
	for p: String in posts:
		if spare.size() > 4 and (p == "dig" or s.citadel.built(p)):
			if p == "dig" and s._dig_site() == "":
				continue
			s.assign_hero_to_station((spare.pop_front() as HeroData).hero_id, p)
	# What the dead left goes to somebody who can use it, as most players would do
	for i: int in range(s.citadel.armory.size() - 1, -1, -1):
		var w: Dictionary = s.citadel.armory[i]
		if w.has("owner_id"):
			for h: HeroData in s.heroes:
				if h.weapon["kind"] == w["kind"] and not h.inherited():
					_do(s, "their weapon", s.equip.bind(h.hero_id, i))
					break
	for r: Dictionary in s.ruin_sites():
		if r["state"] == "buried" and s.citadel.gold > int(r["cost"]) + 1500 and s._dig_site() == "":
			_do(s, "dig", s.start_dig.bind(r["id"]))
		elif r["state"] == "open" and r["locked"] == "":
			var who: String = ""
			for h: HeroData in s.heroes:
				if h.stress < 40.0 and s._ruin_problem(r["id"], h) == "":
					who = h.hero_id
			var u: Dictionary = _do(s, "ruin " + str(r["id"]), s.use_ruin.bind(r["id"], who))
			if u["ok"]:
				_tally(done, "ruin %s: %s" % [r["id"], u["result"]])
	while s.can_compose() == "":
		_do(s, "compose", s.compose_stone)
	if s.citadel.stones > 5:
		_do(s, "sell stones", s.sell_stones.bind(1))
	for b: String in WISHES:
		var cost: int = s.citadel.upgrade_cost(b)
		if cost > 0 and s.build_lock(b) == "" and s.citadel.gold > cost + 1200 and (not s.citadel.built(b) or b in ["barracks", "yard"] or day > 25):
			if _do(s, "build", s.upgrade_facility.bind(b))["ok"] and s.citadel.level(b) == 1:
				(built_on.get_or_add(b, []) as Array).append(day)
			break
	if s.citadel.built("workshop") and s.citadel.gold > 2500:
		for i: Dictionary in s.workshop_catalog():
			if i["locked"] == "" and int(i["count"]) < 2 and i["makes"] == "stock":
				_do(s, "craft", s.craft_item.bind(i["id"]))
	var sad: Array = s.heroes.duplicate()
	sad.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.loyalty < b.loyalty)
	for h: HeroData in sad.slice(0, 2):
		if s.citadel.gold > 2000:
			var open: Array = s.gift_catalog().filter(func(g: Dictionary) -> bool: return g["locked"] == "" and g["currency"] == "gold" and int(g["cost"]) < 800 and (not h.taste_known or g["tag"] == h.taste))
			var g: Dictionary = open[(day + h.summon_index) % open.size()]
			var r: Dictionary = _do(s, "gift", s.give_gift.bind(h.hero_id, g["id"]))
			if r["ok"]:
				_tally(done, "gift " + str(r["reaction"]))
				if r["unlocked"] != "":
					_tally(done, "gift told us: " + str(r["unlocked"]).get_slice(":", 0))
		if h.stress > 60.0 and int(s.citadel.stock["calming_potion"]) > 0:
			_do(s, "calming potion", s.use_item.bind(h.hero_id, "calming_potion"))
	if s.citadel.built("arena"):
		var fit: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.persistent_injuries.is_empty() and h.fatigue < 60.0)
		if fit.size() >= 2:
			var r: Dictionary = _do(s, "spar", s.spar.bind(fit[day % fit.size()].hero_id, fit[(day + 1) % fit.size()].hero_id))
			if r["ok"] and not (r["revealed"] as Array).is_empty():
				_tally(done, "spar showed a trait")
	if s.citadel.built("quarters"):
		for h: HeroData in s.heroes:
			if h.star_rank >= 2 and h.terrace < 3 and s.terrace_free(3) > 0:
				_do(s, "move up", s.assign_terrace.bind(h.hero_id, 3))


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 4
	var days: int = int(a[1]) if a.size() > 1 else 40
	var from: int = int(a[2]) if a.size() > 2 else 1
	var raids: int = int(a[4]) if a.size() > 4 else 2
	var top: int = int(a[5]) if a.size() > 5 else 3      # the highest floor they try; above 3 they also lose people
	var diary: bool = a.size() > 3 and a[3] == "diary"
	var rows: Dictionary = {}
	var lines: Dictionary = {}
	for i: int in n:
		var s: GameSession = GameSession.create(from + i, "Standard")
		var bot: TestBot = TestBot.new(s)
		var told: int = 0
		var last_note: Dictionary = {}
		while s.clock.day() <= days:
			var day: int = s.clock.day()
			_decide(s, day)
			_keep_house(s, bot, day)
			for go: int in raids:
				var f: int = s.highest_open_floor()
				if s.floors_cleared >= top or (f == 3 and bot.average_level() < 7.0) or bot.squad().size() < 5:
					f = 1 if bot.average_level() < 3.0 else mini(2, s.floors_cleared)
				if f > 0:
					var before: int = s.citadel.gold
					var r: Dictionary = bot.go(f)
					_tally(flow, "tower", s.citadel.gold - before)
					if not r.is_empty():
						_tally(done, "floor %d %s" % [f, r["outcome"]])
						_tally(done, "deaths", r["dead"].size())
			_decide(s, day)
			for h: HeroData in s.heroes.duplicate():
				if PromotionEngine.grit(h) >= 0.6 and s.start_promotion(h.hero_id)["ok"]:
					_tally(done, "promotion " + ("made it" if s.trial["success"] else "lost"))
					s.conclude_promotion()
			var gold: int = s.citadel.gold
			var r2: Dictionary = s.wait_until_dawn()
			if not r2["ok"]:
				_tally(refused, "dawn: " + str(r2["reason"]))
				_decide(s, day)
				s.wait_until_dawn()
			_tally(flow, "night", s.citadel.gold - gold)
			for h: HeroData in s.heroes:
				_tally(done, "days on which somebody was worn out", float(h.fatigue > 80.0))
			if day % 5 == 0:
				var w: Array = rows.get_or_add(day, [])
				w.append([s.citadel.gold, s.citadel.gems, s.citadel.rations, s.citadel.stones, s.heroes.size(), bot.average_level(), s.floors_cleared, s.my_rank(), s.stone_price()])
			for x: Dictionary in Deeds.all(s):
				var of_it: String = "deed %d" % int(x["id"])
				if last_note.has(of_it):
					continue
				last_note[of_it] = true
				_tally(done, "deed " + str(x["kind"]))
				if x["kind"] == "won" and int(x["facts"].get("dead", 0)) == 0 and float(x["facts"].get("unhurt", 1.0)) <= 0.5:
					_tally(done, "a close call with nobody dead")
			_tally(done, "days with sworn enemies in the house", float(s.bonds.ties.any(func(t: Dictionary) -> bool: return t["type"] == "sworn_enemies" and not t["settled"])))
			for x: Dictionary in Arcs.open(s) + Arcs.done(s):
				var name_of: String = "%s %s %d" % [x["id"], x["a"], int(x["day"])]
				if not last_note.has(name_of):
					last_note[name_of] = true
					_tally(arcs, str(x["id"]))
				if str(x.get("end", "")) != "" and not last_note.has(name_of + "!"):
					last_note[name_of + "!"] = true
					_tally(arcs, "%s, which ended: %s" % [x["id"], x["end"]])
			for m: Dictionary in s.notes:
				var key: String = str(m["at"]) + str(m["text"])
				if last_note.has(key):
					continue
				last_note[key] = true
				var plain: String = str(m["text"])
				for h: HeroData in s.heroes:
					plain = plain.replace(h.given_name(), "X")
				_tally(lines, plain)
				if diary and i == 0:
					print("%s  %s" % [m["at"], m["text"]])
	print("\nDay  gold  gems  rations  stones  people  level  floors  rank  price (averages of %d accounts)" % n)
	for d: int in rows:
		var t: Array = [0, 0, 0, 0, 0, 0, 0, 0, 0]
		for w: Array in rows[d]:
			for k: int in t.size():
				t[k] += float(w[k]) / (rows[d] as Array).size()
		print("%3d  %5d  %4d  %5d  %5.1f  %5.1f  %5.1f  %4.1f  %4.1f  %d" % ([d] + t))
	for pair: Array in [["Gold by source, per account", flow], ["Done, per account", done], ["Arcs, per account", arcs], ["Events, per account", seen], ["Choices", picks], ["Refused", refused], ["Lines most often read, per account", lines]]:
		print("\n%s" % pair[0])
		var keys: Array = pair[1].keys()
		keys.sort_custom(func(x: String, y: String) -> bool: return absf(pair[1][x]) > absf(pair[1][y]))
		for k: String in keys.slice(0, 32 if pair[1] != done else 400):
			print("   %8.2f  %s" % [float(pair[1][k]) / n, k])
	print("\nDays between two of the same event")
	for k: String in gaps:
		var g: Array = gaps[k]
		g.sort()
		print("   %s: %d times, shortest %d, middle %d" % [k, g.size(), g[0], g[g.size() / 2]])
	print("\nBuilt on day")
	for k: String in built_on:
		print("   %s: %s" % [k, built_on[k]])
