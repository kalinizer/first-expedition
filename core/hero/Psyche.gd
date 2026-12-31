class_name Psyche extends RefCounted
## Derived states. The five attributes go in; fear, obedience and a reason come out.

const PANICKED: String = "[Panicked]"
const DISTRUSTS: String = "[Distrusts Master]"
const PROTECTING: String = "[Protecting Ally]"
const WINDED: String = "[Winded]"
const FALLS_BACK: String = "[Falls back]"
const SWORN_ENEMY: String = "[Sworn Enemy]"
const BROKEN: String = "[Broken]"
const SWORN: String = "[Swore to stand]"


## 0 to 100. hp_ratio, deaths seen and menace (boss aura, telegraphs, darkness) come from the battlefield.
static func fear(h: HeroData, hp_ratio: float, deaths_seen: int, menace: float) -> float:
	var f: float = h.stress * 0.55 + (1.0 - hp_ratio) * 34.0 + deaths_seen * 9.0 + menace
	f -= (h.composure + h.effect("composure") + h.skill_level("focus") * 1.5) * 0.45
	f += (100.0 - h.sanity) * 0.15
	if h.has_trait("Reckless"):
		f -= 10.0
	return clampf(f, 0.0, 100.0)


## How much danger this hero will accept on the Master's word, 0 to 100.
static func obedience(h: HeroData) -> float:
	var o: float = h.loyalty
	# People who remember who they were ask more questions.
	o -= h.origin_memory * 18.0
	if h.has_trait("Loyal"):
		o += 12.0
	if h.has_trait("Cautious"):
		o -= 8.0
	if h.has_trait("Proud"):
		o += 10.0 if h.loyalty >= 75.0 else -8.0
	return clampf(o, 0.0, 100.0)


## Empty string when the order is accepted, otherwise the tag that says why not.
## danger is 0 to 100. High loyalty with low composure still obeys here; the price is stress afterwards.
## sway is what Bearing adds or takes: it moves both how far they trust the order and how much fear it outlasts.
static func judge_order(h: HeroData, fear_now: float, danger: float, ally_in_need: bool, bonded_in_need: bool, sway: float = 0.0) -> String:
	var trust: float = clampf(obedience(h) + sway, 0.0, 100.0)
	if fear_now >= 70.0 and trust < 80.0:
		return PANICKED
	if fear_now > h.loyalty + sway:
		return PANICKED if h.composure < 50.0 else DISTRUSTS
	if bonded_in_need or (ally_in_need and h.has_trait("Protective")):
		return PROTECTING
	if danger > trust + 22.0:
		return DISTRUSTS
	return ""


static func refuses_deployment(h: HeroData) -> String:
	if Enough.stopped(h) and not Enough.last_time(h):
		return str(Enough.table()["text"]["refuses"])
	if h.stress >= 95.0:
		return BROKEN
	if h.loyalty < 12.0:
		return DISTRUSTS
	return ""


static func mood(h: HeroData) -> String:
	if h.stress >= 90.0:
		return "Close to breaking"
	if h.stress >= 65.0:
		return "On edge"
	if h.loyalty < 25.0:
		return "Resents you"
	if h.sanity < 45.0:
		return "Not quite here"
	if h.loyalty >= 75.0:
		return "Trusts you"
	return "Steady" if h.stress < 35.0 else "Uneasy"
