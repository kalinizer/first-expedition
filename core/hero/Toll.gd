class_name Toll extends RefCounted
## What a life up here has taken out of somebody, as their hair and the lines round their eyes show it. It is read off what
## they remember and what never healed, so nothing is kept for it, and neither stars nor years have a say. A look and no more.
## Numbers and words under "toll" in data/loss.json.

const STEPS: int = 4


static func points(h: HeroData) -> float:
	var t: Dictionary = Tables.table("loss")["toll"]
	var sum: float = float(t["mark"]) * h.lasting_marks.size() + (0.0 if h.changed.is_empty() else float(t["nearly"]))
	for m: Dictionary in h.memories:
		sum += float(t["points"].get(m["kind"], 0.0))
	return sum


## 0 nothing yet, to 4: as grey as it gets.
static func step(h: HeroData) -> int:
	var out: int = 0
	var sum: float = points(h)
	for least: float in Tables.table("loss")["toll"]["steps"]:
		out += 1 if sum >= least else 0
	return out


static func share(h: HeroData) -> float:
	return float(step(h)) / STEPS


static func page(h: HeroData) -> String:
	var n: int = step(h)
	return "" if n == 0 else str(Tables.table("loss")["toll"]["page"][n - 1])
