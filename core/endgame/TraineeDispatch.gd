class_name TraineeDispatch extends RefCounted
## Selling a trained hero to another lobby for 500 Gems. The rules are complete; the feature is gated off.

const MIN_LEVEL: int = 15
const MIN_STAR: int = 2
const GEMS: int = 500
const COOLDOWN_HOURS: int = 72       # three in-world days, which the document also calls a week


static func problem(h: HeroData, now_hours: int, last_dispatch_hours: int) -> String:
	if h.level < MIN_LEVEL:
		return "Needs level %d" % MIN_LEVEL
	if h.star_rank < MIN_STAR:
		return "Needs %d stars" % MIN_STAR
	if last_dispatch_hours >= 0 and now_hours - last_dispatch_hours < COOLDOWN_HOURS:
		return "Next contract in %d hours" % (COOLDOWN_HOURS - now_hours + last_dispatch_hours)
	return ""


static func dispatch(session: GameSession, id: String, last_dispatch_hours: int) -> Dictionary:
	if not FeatureGates.open("trainee_dispatch"):
		return FeatureGates.locked("trainee_dispatch")
	var h: HeroData = session.hero(id)
	var why: String = problem(h, session.clock.hours, last_dispatch_hours) if h != null else "They are gone"
	if why != "":
		return GameSession.no(why)
	session.heroes.erase(h)
	session.bonds.forget(id)
	session.citadel.gems += GEMS
	return GameSession.OK
