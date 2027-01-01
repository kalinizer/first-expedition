class_name Masters extends RefCounted
## Learning from a person. Pairs form at dawn from who people are, or because the Master asks. Lessons take two hours of a
## morning. A teacher can hand on one technique of their road, and what they had not handed on goes with them. data/masters.json.
##   HeroData.lessons   on the pupil: {id, name, what, hours, day, art, learned, given, past}. {} when nobody teaches them
##   HeroData.kept      what a dead teacher left: {from, from_id, saying, art, learned, state "alone"|"lost"|"done"|"dropped", drilled, idle}
##   HeroData.handed    technique -> {from, from_id}: what they did not have to find out for themselves
##   HeroData.teaching  on the teacher: {saying, dead, until}: their words, and the pupil they buried
##   HeroData.unshown   techniques the dead knew and nobody living does. They take longer to find
## Lines about a loss wait in kept["news"] or teaching["news"] until the next dawn: a trial must not be given away.


static func table() -> Dictionary:
	return Tables.table("masters")


static func pupil_of(s: GameSession, id: String) -> HeroData:
	for h: HeroData in s.heroes:
		if str(h.lessons.get("id", "")) == id:
			return h
	return null


static func _words(kind: String, w: Dictionary) -> String:
	var ways: Array = table()["log"][kind]
	return str(ways[posmod(DeterministicStream.hash_text(kind + str(w.get("m", "")) + str(w.get("p", ""))), ways.size())]).format(w)


static func _art(id: String) -> String:
	return SkillFusionGraph.skill_name(id)


static func is_trade(what: String) -> bool:
	return (table()["trades"] as Dictionary).values().has(what)


static func worth(h: HeroData, what: String) -> int:
	return int(h.artisan_aptitudes.get(what, 0)) if is_trade(what) else int(h.skill_proficiencies.get(what, 0))


# ------------------------------------------------------------------ who with whom

## What m could show p: {what, gap}, {} for nothing. The gap is in levels of a weapon skill, a trade being scaled to it.
static func subject(m: HeroData, p: HeroData) -> Dictionary:
	var t: Dictionary = table()
	var out: Dictionary = {}
	if m == p:
		return out
	var skill: String = m.main_skill()
	var ahead: float = m.skill_level(skill) - p.skill_level(skill)
	if skill == p.main_skill() and m.skill_level(skill) >= int(t["least_level"]) and ahead >= float(t["least_gap"]):
		out = {"what": skill, "gap": ahead}
	var trade: String = str((t["trades"] as Dictionary).get(m.station, "")) if m.station == p.station else ""
	if trade != "" and worth(m, trade) >= int(t["least_trade"]) and int(m.feats.get("tried_" + trade, 0)) >= Appraisal.TRADE_HOURS:
		ahead = worth(m, trade) - worth(p, trade)
		if ahead >= float(t["least_trade_gap"]) and ahead / float(t["trade_step"]) > float(out.get("gap", 0.0)):
			out = {"what": trade, "gap": ahead / float(t["trade_step"])}
	return out


## Why m will not have p, in words, or "".
static func refusal(s: GameSession, m: HeroData, p: HeroData, asked: bool = false) -> String:
	var no: Dictionary = table()["no"]
	var w: Dictionary = {"m": m.given_name(), "p": p.given_name(), "dead": str(m.teaching.get("dead", ""))}
	if int(m.teaching.get("until", 0)) > s.clock.day():
		return str(no["buried"]).format(w)
	if s.bonds.feuding(m.hero_id, p.hero_id):
		return str(no["feud"]).format(w)
	var with: Dictionary = Traits.pair(m, p)
	if with.get("kind", "") == "clash":
		w["why"] = with["line"]
		return str(no["clash"]).format(w)
	if (table()["loners"] as Array).any(func(t: String) -> bool: return m.has_trait(t)) and not s.bonds.bonded_partners(m.hero_id).has(p.hero_id):
		return str(no["alone"]).format(w)
	if asked and m.loyalty < float(table()["asked_loyalty"]):
		return str(no["asked"]).format(w)
	return ""


## How much the two of them would like to, without anybody asking.
static func score(s: GameSession, m: HeroData, p: HeroData, sub: Dictionary) -> float:
	var t: Dictionary = table()
	var out: float = minf(float(t["gap_most"]), float(sub["gap"]))
	if s.bonds.bonded_partners(m.hero_id).has(p.hero_id):
		out += float(t["friend"])
	out += minf(1.0, float(s.bonds.closeness.get(SocialBondManager._key(m.hero_id, p.hero_id), 0.0)) / float(t["close_full"])) * float(t["close_most"])
	if Traits.pair(m, p).get("kind", "") == "suit":
		out += float(t["suit"])
	for x: String in m.personality_traits:
		out += float((t["teacher"] as Dictionary).get(x, 0.0))
	for x: String in p.personality_traits:
		out += float((t["pupil"] as Dictionary).get(x, 0.0))
	if not is_trade(sub["what"]):
		var kind: String = m.weapon["kind"]
		if m.roads.has(kind) and p.roads.has(kind):
			out += float(t["same_road"] if m.roads[kind] == p.roads[kind] else t["other_road"])
	return out + (float(t["apart"]) if Nature.apart(m) else 0.0)


static func _open(s: GameSession, m: HeroData, p: HeroData) -> bool:
	return m.lessons.is_empty() and p.lessons.is_empty() and pupil_of(s, m.hero_id) == null and pupil_of(s, p.hero_id) == null \
		and not away(s, m) and not away(s, p)


static func away(s: GameSession, h: HeroData) -> bool:
	return s.raid != null and (s.raid_squad.has(h.hero_id) or s.support.has(h.hero_id))


static func _asked_key(m: HeroData, p: HeroData) -> String:
	return "no lesson %s %s" % [m.hero_id, p.hero_id]


## The best person the Master could ask to teach p: {id, name, what}, {} for nobody. Whoever said no lately is not asked again.
static func offer(s: GameSession, p: HeroData) -> Dictionary:
	var best: Dictionary = {}
	var top: float = 0.0
	for m: HeroData in s.heroes:
		var sub: Dictionary = subject(m, p)
		if sub.is_empty() or float(sub["gap"]) <= top or not _open(s, m, p) or s.days_since(_asked_key(m, p)) < int(table()["ask_again"]):
			continue
		top = float(sub["gap"])
		best = {"id": m.hero_id, "name": m.given_name(), "what": sub["what"], "words": table()["skills"][sub["what"]]}
	return best


## The Master asks. Being told no is an answer too.
static func ask(s: GameSession, p: HeroData) -> Dictionary:
	var o: Dictionary = offer(s, p)
	if o.is_empty():
		return GameSession.no("Nobody here can show %s anything they do not know" % p.given_name())
	var m: HeroData = s.hero(o["id"])
	var why: String = refusal(s, m, p, true)
	if why != "":
		s.told[_asked_key(m, p)] = {"day": s.clock.day(), "times": 1, "line": why}
		s.say(why, "bad")
		return {"ok": true, "reason": "", "taken": false, "line": why}
	begin(s, m, p, o["what"], "asked")
	return {"ok": true, "reason": "", "taken": true}


## Who said no to them lately, as they said it.
static func refused(s: GameSession, p: HeroData) -> String:
	for m: HeroData in s.heroes:
		if s.days_since(_asked_key(m, p)) < int(table()["ask_again"]):
			return str(s.told[_asked_key(m, p)].get("line", ""))
	return ""


static func begin(s: GameSession, m: HeroData, p: HeroData, what: String, how: String = "begin") -> void:
	p.lessons = {"id": m.hero_id, "name": m.given_name(), "what": what, "hours": 0, "day": s.clock.day(), "art": "", "learned": 0, "given": "", "past": false}
	saying(s, m)
	s.say(_words(how, _pair_words(m, p, what)), "bond")


static func _pair_words(m: HeroData, p: HeroData, what: String) -> Dictionary:
	return {"m": m.given_name(), "p": p.given_name(), "what": table()["skills"][what]}


# ------------------------------------------------------------------ a lesson

static func _fit(s: GameSession, h: HeroData) -> bool:
	return not away(s, h) and not LobbyLife.refusing(s, h) and h.hunger < float(table()["hungry"]) and h.fatigue < float(table()["tired"]) and h.worst_wound() < Wounds.SERIOUS \
		and not (s.everyone == "rest" and LobbyUtilityAI.obeys(h, "rest"))


## Whether the two still do the same work.
static func _shared(m: HeroData, p: HeroData, what: String) -> bool:
	return m.station == p.station and str((table()["trades"] as Dictionary).get(m.station, "")) == what if is_trade(what) else m.main_skill() == what and p.main_skill() == what


## Who has a lesson this hour, and what it looks like: hero id -> activity.
static func now(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	if s.clock.hour_of_day() < int(table()["from"]) or s.clock.hour_of_day() > int(table()["to"]):
		return out
	for p: HeroData in s.heroes:
		var m: HeroData = s.hero(str(p.lessons.get("id", ""))) if not p.lessons.is_empty() else null
		if m != null and _shared(m, p, p.lessons["what"]) and _fit(s, m) and _fit(s, p):
			var act: String = GameSession.POST_ACTIVITY[m.station] if is_trade(p.lessons["what"]) else "Train"
			out[m.hero_id] = act
			out[p.hero_id] = act
	return out


## After everybody has done their hour. taught is what now() said at the start of it.
static func hour(s: GameSession, taught: Dictionary) -> void:
	for p: HeroData in s.heroes:
		if taught.has(p.hero_id) and not p.lessons.is_empty():
			_teach(s, s.hero(p.lessons["id"]), p)
		elif not p.lessons.is_empty():
			_spar(s, s.hero(p.lessons["id"]), p)
		if p.kept.get("state", "") == "alone" and p.activity == "Train" and _road_kind(p.kept["art"]) == p.weapon["kind"] and not away(s, p):
			p.kept["learned"] = float(p.kept["learned"]) + float(table()["alone_rate"])
			p.kept["drilled"] = true


## Both in the yard outside lesson hours: half as good as being shown.
static func _spar(s: GameSession, m: HeroData, p: HeroData) -> void:
	if m == null or p.lessons["art"] == "" or m.activity != "Train" or p.activity != "Train" or away(s, m) or away(s, p) or not _shared(m, p, p.lessons["what"]):
		return
	p.lessons["learned"] = float(p.lessons["learned"]) + float(table()["spar_share"])
	_finish_art(s, m, p)


static func _finish_art(s: GameSession, m: HeroData, p: HeroData) -> void:
	var l: Dictionary = p.lessons
	if float(l["learned"]) < float(table()["art_hours"]) or _level_left(p, l["art"]) != 0 or p.fused_skills.has(l["art"]):
		return
	var id: String = l["art"]
	l["art"] = ""
	l["given"] = id
	_give(p, id, m.given_name(), m.hero_id)
	s.say(_words("given", _pair_words(m, p, l["what"]).merged({"art": _art(id)})), "bond")


## A weapon of the dead in new hands: a quarter of the first technique its owner had and they could learn.
static func from_weapon(s: GameSession, h: HeroData, w: Dictionary) -> void:
	if (w.get("arts", []) as Array).is_empty() or w["kind"] != h.weapon["kind"] or w.get("owner_id", "") == h.hero_id or h.kept.get("state", "") == "alone":
		return
	for id: String in w["arts"]:
		if _road_kind(id) != w["kind"] or h.fused_skills.has(id) or not Roads.open_to(h, SkillFusionGraph.fusion_row(id)["road"]):
			continue
		var dead: String = str(w["owner"]).get_slice(" ", 0)
		h.kept = {"from": dead, "from_id": w["owner_id"], "saying": str(h.kept.get("saying", "")), "art": id,
			"learned": float(table()["from_weapon"]) * float(table()["art_hours"]), "state": "alone", "drilled": true, "idle": 0}
		s.say(_words("weapon", {"p": h.given_name(), "dead": dead, "art": _art(id)}), "bond")
		return


static func _teach(s: GameSession, m: HeroData, p: HeroData) -> void:
	var l: Dictionary = p.lessons
	var what: String = l["what"]
	l["hours"] = int(l["hours"]) + 1
	var fresh: bool = l["art"] == ""
	if fresh:                            # before the drill, or they would settle on a road of their own in the middle of it
		_start_art(s, m, p)
	if is_trade(what):
		s._learn_trade(p, what, int(table()["trade_hours"]))
	else:
		SkillFusionGraph.practise(p, what, roundi(float(table()["points"]) * (1.0 + Neighbours.gives(s.citadel, "drill")) * (1.25 if p.has_trait("Quick Study") else 1.0) * Traits.times(p, "learns")))
	s.bonds.spend_time(m, p, float(table()["together"]))
	if not is_trade(what):
		Custom.lesson(s, m, p)
		Schools.lesson(s, m, p)
	if fresh or l["art"] == "":
		pass
	elif p.fused_skills.has(l["art"]) or not Roads.open_to(p, SkillFusionGraph.fusion_row(l["art"])["road"]):
		l["art"] = ""                    # found it themselves, or you sent them down the other road
		l["learned"] = 0
	else:
		l["learned"] = float(l["learned"]) + 1.0
		_finish_art(s, m, p)
	if not l["past"] and worth(p, what) > worth(m, what):
		_past(s, m, p)


static func _road_kind(art: String) -> String:
	return str(SkillFusionGraph.fusion_row(art).get("road", "/")).get_slice("/", 0)


## The level of the weapon skill a technique asks for, 0 when they have it.
static func _level_left(p: HeroData, art: String) -> int:
	var need: int = int((SkillFusionGraph.fusion_row(art)["needs"] as Dictionary).get(p.main_skill(), 0))
	return need if p.skill_level(p.main_skill()) < need else 0


## What m knows that p could be shown next. Only techniques of a road: the others come from surviving something, and that cannot be shown.
static func passable(m: HeroData, p: HeroData) -> String:
	if m.main_skill() != p.main_skill() or p.skill_level(p.main_skill()) < int(Roads.table()["choose_at"]):
		return ""
	for id: String in road_arts(m):
		var f: Dictionary = SkillFusionGraph.fusion_row(id)
		if _road_kind(id) == m.weapon["kind"] and not p.fused_skills.has(id) and Roads.open_to(p, f["road"]) \
				and (f.get("fused", []) as Array).all(func(x: String) -> bool: return p.fused_skills.has(x)):
			return id
	return ""


static func road_arts(h: HeroData) -> Array[String]:
	var out: Array[String] = []
	for id: String in h.fused_skills:
		if SkillFusionGraph.fusion_row(id).has("road"):
			out.append(id)
	return out


## One for each pupil. They follow their teacher down the road from the first day of it.
static func _start_art(s: GameSession, m: HeroData, p: HeroData) -> void:
	if p.lessons["given"] != "" or is_trade(p.lessons["what"]):
		return
	var id: String = passable(m, p)
	if id == "":
		return
	p.lessons["art"] = id
	p.lessons["learned"] = 0
	Roads.claim(p, SkillFusionGraph.fusion_row(id)["road"])
	p.feats.erase("road_news")
	s.say(_words("art", _pair_words(m, p, p.lessons["what"]).merged({"art": _art(id)})), "bond")


static func _give(p: HeroData, id: String, from: String, from_id: String) -> void:
	p.fused_skills.append(id)
	Roads.claim(p, SkillFusionGraph.fusion_row(id)["road"])
	p.handed[id] = {"from": from, "from_id": from_id}
	EventBus.skill_fused.emit(p, _art(id))


## The day they are better than whoever taught them. Not everybody takes it well.
static func _past(s: GameSession, m: HeroData, p: HeroData) -> void:
	var t: Dictionary = table()
	p.lessons["past"] = true
	var sour: bool = (t["sour"] as Array).any(func(x: String) -> bool: return m.has_trait(x))
	if sour:
		m.add_stress(float(t["past_stress"]))
		m.add_loyalty(float(t["past_loyalty"]))
	else:
		m.add_sanity(float(t["past_sanity"]))
		m.add_composure(float(t["past_composure"]))
	p.add_composure(float(t["past_composure"]))
	var words: Dictionary = _pair_words(m, p, p.lessons["what"])
	p.remember({"kind": "surpassed", "day": s.clock.day(), "who": m.given_name(), "who_id": m.hero_id, "what": words["what"]})
	m.remember({"kind": "outdone", "day": s.clock.day(), "who": p.given_name(), "who_id": p.hero_id, "what": words["what"]})
	s.say(_words("past_sour" if sour else "past", words), "good")


# ------------------------------------------------------------------ dawn

static func dawn(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		for d: Dictionary in [h.kept, h.teaching]:
			if d.has("news"):
				s.say(d["news"], "bond")
				d.erase("news")
		_alone(s, h)
		_end(s, h)
	refresh(s)
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "MASTER", s.clock.day())
	if not rng.chance(float(table()["chance"])):
		return
	var best: Array = []
	var top: float = float(table()["willing"])
	for m: HeroData in s.heroes:
		for p: HeroData in s.heroes:
			var sub: Dictionary = subject(m, p)
			if sub.is_empty() or not _open(s, m, p) or refusal(s, m, p) != "":
				continue
			var v: float = score(s, m, p, sub)
			if v >= top and (best.is_empty() or v > top):
				top = v
				best = [m, p, sub["what"]]
	if not best.is_empty():
		begin(s, best[0], best[1], best[2])


## Lessons stop when there is nothing left in them.
static func _end(s: GameSession, p: HeroData) -> void:
	if p.lessons.is_empty():
		return
	var m: HeroData = s.hero(p.lessons["id"])
	var what: String = p.lessons["what"]
	var why: String = ""
	if m == null:
		p.lessons = {}
		return
	if s.bonds.feuding(m.hero_id, p.hero_id):
		why = "feud"
	elif not _shared(m, p, what):
		why = "changed"
	elif p.lessons["art"] == "" and (p.lessons["past"] or worth(p, what) >= 100 and is_trade(what) \
			or not is_trade(what) and p.skill_level(what) >= int(Tables.table("skills")["curve"]["max_level"])):
		why = "finished"
	if why == "":
		return
	if not (why == "finished" and p.lessons["past"]):          # that was said on the day it happened
		s.say(_words(why, _pair_words(m, p, what)), "plain")
	p.lessons = {}


## Whoever is finishing something the dead began. Drill does it, and it is dropped after some days without any.
static func _alone(s: GameSession, p: HeroData) -> void:
	if p.kept.get("state", "") != "alone":
		return
	var id: String = p.kept["art"]
	var w: Dictionary = {"p": p.given_name(), "dead": p.kept["from"], "art": _art(id)}
	if p.fused_skills.has(id):
		p.kept["state"] = "done"
	elif not Roads.open_to(p, SkillFusionGraph.fusion_row(id)["road"]) or int(p.kept["idle"]) >= int(table()["give_up"]):
		p.kept["state"] = "dropped"
		s.say(_words("dropped", w), "bad")
	elif float(p.kept["learned"]) >= float(table()["art_hours"]) and p.weapon["kind"] == _road_kind(id) and _level_left(p, id) == 0:
		p.kept["state"] = "done"
		_give(p, id, p.kept["from"], p.kept["from_id"])
		s.say(_words("alone_done", w), "bond")
	else:
		p.kept["idle"] = 0 if p.kept["drilled"] else int(p.kept["idle"]) + 1
		p.kept["drilled"] = false


# ------------------------------------------------------------------ when one of them is gone

## Called for everybody who leaves the roster, dead or not, once they are off it.
static func left(s: GameSession, h: HeroData) -> void:
	var dead: bool = not s.memorial.of(h.hero_id).is_empty()
	var p: HeroData = pupil_of(s, h.hero_id)
	if p != null:
		_teacher_gone(s, h, p, dead)
	var m: HeroData = s.hero(str(h.lessons.get("id", "")))
	if m != null and dead:
		_pupil_died(s, m, h)
	refresh(s)


## Somebody is missing, not dead: whoever learned from them stops for now. Returns what returned() needs.
static func missing(s: GameSession, h: HeroData) -> Dictionary:
	var p: HeroData = pupil_of(s, h.hero_id)
	if p == null:
		return {}
	var out: Dictionary = {"id": p.hero_id, "lessons": p.lessons.duplicate(true)}
	p.lessons = {}
	return out


## The lessons of somebody who was missing, where they stopped, unless there is another teacher or pupil by now.
static func returned(s: GameSession, h: HeroData, pupil: Dictionary) -> void:
	var p: HeroData = s.hero(str(pupil.get("id", "")))
	if p != null and p.lessons.is_empty() and pupil_of(s, h.hero_id) == null:
		p.lessons = (pupil["lessons"] as Dictionary).duplicate(true)
	if not h.lessons.is_empty():
		var other: HeroData = pupil_of(s, str(h.lessons["id"]))
		if s.hero(str(h.lessons["id"])) == null or other != null and other != h:
			h.lessons = {}


static func _teacher_gone(s: GameSession, m: HeroData, p: HeroData, dead: bool) -> void:
	var l: Dictionary = p.lessons
	p.lessons = {}
	if dead:
		_mourn(s, p, m, "teacher")
		p.remember({"kind": "taught_by", "day": s.clock.day(), "who": m.given_name(), "who_id": m.hero_id, "what": table()["skills"][l["what"]]})
	if int(l["hours"]) < int(table()["known_after"]) and l["art"] == "":
		return
	var words: Dictionary = {"p": p.given_name(), "dead": m.given_name(), "saying": saying(s, m), "art": _art(l["art"])}
	p.kept = {"from": m.given_name(), "from_id": m.hero_id, "saying": words["saying"], "art": l["art"], "learned": float(l["learned"]), "state": "", "drilled": true, "idle": 0}
	p.teaching["saying"] = words["saying"]
	var kind: String = "words"
	if l["art"] != "":
		kind = "alone" if float(l["learned"]) >= float(table()["alone_from"]) * float(table()["art_hours"]) else "lost"
		p.kept["state"] = kind
	p.kept["news"] = _words(kind, words)


static func _pupil_died(s: GameSession, m: HeroData, p: HeroData) -> void:
	_mourn(s, m, p, "pupil")
	var what: String = table()["skills"][p.lessons["what"]]
	m.remember({"kind": "lost_pupil", "day": s.clock.day(), "who": p.given_name(), "who_id": p.hero_id, "what": what})
	var odds: float = float(table()["refuse"])
	for t: String in m.personality_traits:
		odds += float((table()["refuses"] as Dictionary).get(t, 0.0))
	var stops: bool = DeterministicStream.derive(s.root, "MASTER", DeterministicStream.hash_text(m.hero_id + p.hero_id)).chance(odds)
	if stops:
		m.teaching["dead"] = p.given_name()
		m.teaching["until"] = s.clock.day() + int(table()["refuse_days"])
	m.teaching["news"] = _words("buried" if stops else "buried_on", {"m": m.given_name(), "p": p.given_name(), "dead": p.given_name(), "what": what})


## The Tower and the Chamber have told everybody by now, and a friend is always told. Nobody else hears of a Synthesis like this.
static func _mourn(s: GameSession, o: HeroData, dead: HeroData, kind: String) -> void:
	if str((s.grief_for.get(o.hero_id, {}) as Dictionary).get("id", "")) != dead.hero_id and not s.bonds.bonded_partners(o.hero_id).has(dead.hero_id):
		o.add_stress(float(Grief.rules()["grief"][kind]["stress"]) * s.memorial.grief_factor())
		Grief.mourn(s, o, dead, kind)


## What the dead knew and nobody left does. Somebody still trying to finish one keeps it from being lost.
static func lost_arts(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for f: Dictionary in s.memorial.fallen:
		for id: String in f.get("arts", []):
			if not out.has(id) and not s.heroes.any(func(h: HeroData) -> bool: return h.fused_skills.has(id) or h.kept.get("state", "") == "alone" and h.kept["art"] == id):
				out.append(id)
	return out


## Tells everybody what can no longer be shown, and says it when somebody has found one of those again.
static func refresh(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		for id: String in h.unshown:
			if h.fused_skills.has(id):
				for f: Dictionary in s.memorial.fallen:
					if (f.get("arts", []) as Array).has(id):
						s.say(_words("found", {"p": h.given_name(), "art": _art(id), "dead": str(f["name"]).get_slice(" ", 0)}), "good")
						break
	var lost: Array[String] = lost_arts(s)
	for h: HeroData in s.heroes:
		h.unshown = lost.duplicate()


# ------------------------------------------------------------------ words

## What they say while they show somebody something: one nobody else here says, or the one a dead teacher left them.
static func saying(s: GameSession, h: HeroData) -> String:
	if not h.teaching.has("saying"):
		var used: Array = s.heroes.map(func(o: HeroData) -> String: return str(o.teaching.get("saying", "")))
		var free: Array = (table()["sayings"] as Array).filter(func(t: String) -> bool: return not used.has(t))
		h.teaching["saying"] = DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id), "MASTER").pick(free if not free.is_empty() else table()["sayings"])
	return h.teaching["saying"]


## For the base, over the head of somebody in a lesson. Reads only. beat counts up while they stand there.
static func speech(s: GameSession, h: HeroData, beat: int) -> String:
	if h.lessons.is_empty():
		return str(h.teaching.get("saying", ""))
	var ways: Array = table()["answers"]
	return ways[posmod(DeterministicStream.hash_text(h.hero_id) + s.clock.day() + beat, ways.size())]


static func _hours(n: int) -> String:
	return "They start in the morning" if n == 0 else "One hour so far" if n == 1 else "%d hours so far" % n


## For the dossier: whom they learn from, whom they teach, and what a dead teacher left.
static func lines(s: GameSession, h: HeroData) -> Array[String]:
	var page: Dictionary = table()["page"]
	var out: Array[String] = []
	var m: HeroData = s.hero(str(h.lessons.get("id", "")))
	var p: HeroData = pupil_of(s, h.hero_id)
	if m != null:
		var what: String = h.lessons["what"]
		out.append(str(page["learns"]).format(_pair_words(m, h, what).merged({"hours": _hours(h.lessons["hours"])})))
		if h.lessons["art"] != "":
			out.append(_art_line("art", h, h.lessons["art"], int(h.lessons["learned"]), ""))
		elif not is_trade(what) and m.roads.has(m.weapon["kind"]) and not Roads.open_to(h, "%s/%s" % [m.weapon["kind"], m.roads[m.weapon["kind"]]]):
			out.append(str(page["other_road"]).format({"m": m.given_name()}))
	if p != null:
		out.append(str(page["teaches"]).format(_pair_words(h, p, p.lessons["what"]).merged({"hours": _hours(p.lessons["hours"])})))
	if int(h.teaching.get("until", 0)) > s.clock.day():
		out.append(str(table()["no"]["buried"]).format({"m": h.given_name(), "dead": h.teaching["dead"]}))
	if not h.kept.is_empty():
		out.append(str(page["words"]).format({"saying": h.kept["saying"], "dead": h.kept["from"]}))
		if h.kept["state"] == "alone":
			out.append(_art_line("alone", h, h.kept["art"], ceili((float(table()["art_hours"]) - float(h.kept["learned"])) / float(table()["alone_rate"])), h.kept["from"]))
		elif h.kept["state"] == "lost" and not h.fused_skills.has(h.kept["art"]):
			out.append(str(page["lost"]).format({"dead": h.kept["from"], "art": _art(h.kept["art"])}))
	return out


## n is hours done for a lesson, hours left for somebody alone.
static func _art_line(kind: String, h: HeroData, art: String, n: int, dead: String) -> String:
	var need: int = int(table()["art_hours"])
	var waits: bool = (n >= need if kind == "art" else n <= 0) and _level_left(h, art) > 0
	return str(table()["page"][kind + ("_level" if waits else "")]).format({"art": _art(art), "done": mini(n, need), "need": need, "left": maxi(1, n), "dead": dead,
		"skill": SkillFusionGraph.skill_name(h.main_skill()), "level": _level_left(h, art)})


## What became of what one of the dead knew, for the page they have in the Archive.
static func legacy(s: GameSession, f: Dictionary) -> Array[String]:
	var words: Dictionary = table()["grave"]
	var lost: Array[String] = lost_arts(s)
	var out: Array[String] = []
	for h: HeroData in s.heroes:
		for id: String in h.handed:
			if h.handed[id]["from_id"] == f["id"]:
				out.append(str(words["handed"]).format({"p": h.given_name(), "art": _art(id)}))
		if h.kept.get("state", "") == "alone" and h.kept["from_id"] == f["id"]:
			out.append(str(words["alone"]).format({"p": h.given_name(), "art": _art(h.kept["art"])}))
	for id: String in f.get("arts", []):
		if lost.has(id):
			out.append(str(words["lost"]).format({"art": _art(id)}))
	return out
