class_name TraineeDispatch extends RefCounted
## Sending a trained hero to another lobby for 500 Gems. They are not dead, they are only not here any more.
## One contract stands open for each in-world week, from one of the three Masters you know, and who that rival is matters to everybody.

const MIN_LEVEL: int = 15
const MIN_STAR: int = 2
const GEMS: int = 500
const RENOWN: int = 40
const COOLDOWN_HOURS: int = 72       # three in-world days, which the document also calls a week
const OPEN_AFTER_FLOOR: int = 3


static func problem(h: HeroData, now_hours: int, last_dispatch_hours: int) -> String:
	if h.feats.has("came_back"):
		return "Came back once, and will not be sent again"
	if h.level < MIN_LEVEL:
		return "Needs level %d" % MIN_LEVEL
	if h.star_rank < MIN_STAR:
		return "Needs %d stars" % MIN_STAR
	if last_dispatch_hours >= 0 and now_hours - last_dispatch_hours < COOLDOWN_HOURS:
		return "Next contract in %d hours" % (COOLDOWN_HOURS - now_hours + last_dispatch_hours)
	return ""


## The contract on the table: {open, reason, gems, rival, doctrine, line, wait_hours, ready: [hero ids]}.
static func offer(s: GameSession) -> Dictionary:
	var out: Dictionary = {"open": false, "reason": "", "gems": GEMS, "rival": "", "doctrine": "", "line": "", "wait_hours": 0, "ready": []}
	if not FeatureGates.open("trainee_dispatch"):
		out["reason"] = FeatureGates.locked("trainee_dispatch")["reason"]
		return out
	if s.floors_cleared < OPEN_AFTER_FLOOR:
		out["reason"] = "Nobody sends contracts to a lobby that has not cleared Floor %d" % OPEN_AFTER_FLOOR
		return out
	var who: Dictionary = DeterministicStream.derive(s.root, "RIVALS", 2000 + maxi(0, s.last_dispatch)).pick(KnownMasters.three(s.root))
	out["gems"] = KnownMasters.gems(s, who["name"])
	out["rival"] = who["name"]
	out["doctrine"] = who["doctrine"]
	out["line"] = Tables.table("rivals")["doctrines"][who["doctrine"]]["contract"]["line"]
	if s.last_dispatch >= 0:
		out["wait_hours"] = maxi(0, COOLDOWN_HOURS - s.clock.hours + s.last_dispatch)
	if int(out["wait_hours"]) > 0:
		out["reason"] = "Next contract in %d hours" % int(out["wait_hours"])
	out["open"] = out["reason"] == ""
	for h: HeroData in s.heroes:
		if problem(h, 0, -1) == "":
			out["ready"].append(h.hero_id)
	return out


static func dispatch(s: GameSession, id: String) -> Dictionary:
	var deal: Dictionary = offer(s)
	if not deal["open"]:
		return GameSession.no(deal["reason"])
	var h: HeroData = s.hero(id)
	if h == null:
		return GameSession.no("They are gone")
	if h.feats.has("levied"):
		return GameSession.no("The contract does not take levies")
	if problem(h, s.clock.hours, s.last_dispatch) != "":
		return GameSession.no(problem(h, s.clock.hours, s.last_dispatch))
	s.last_dispatch = s.clock.hours
	s.citadel.gems += int(deal["gems"])
	s.renown += RENOWN
	s.send_away(h, deal["rival"], deal["doctrine"])
	KnownMasters.change(s, deal["rival"], 1)
	var terms: Dictionary = Tables.table("rivals")["doctrines"][deal["doctrine"]]["contract"]
	for o: HeroData in s.heroes:
		o.add_loyalty(float(terms["loyalty"]))
	s.citadel.lobby_panic = clampf(s.citadel.lobby_panic + float(terms["panic"]), 0.0, 100.0)
	s.say("%s left for the lobby of %s with everything they own. %s" % [h.given_name(), deal["rival"], deal["line"]], "bad" if float(terms["panic"]) > 0.0 else "plain")
	return {"ok": true, "reason": "", "gems": deal["gems"], "rival": deal["rival"], "doctrine": deal["doctrine"], "name": h.hero_name}
