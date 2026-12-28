class_name Appraisal extends RefCounted
## What the Master has found out about somebody by watching them, and what is still a guess. Nothing here is
## rolled: the talent was there all along, and each kind of watching uncovers a part of it.
##   20 hours in the yard, a bout, or surviving the edge   -> what they are like, and roughly how far they can go
##   8 hours at a trade                                    -> how good their hands are at it
##   coming home from below 30% health                     -> what they do when it goes wrong
##   the Self-Aware Anomaly, watching                      -> exactly how far they can go

const TRADES: Dictionary = {"blacksmithing": "the forge", "carpentry": "wood", "alchemy": "the flasks", "cooking": "the kitchen", "tactics": "the map table"}
const TRADE_HOURS: int = 8
const EDGE: float = 0.30


## {trait, danger: String ("" when unknown), ceiling: [low, high] or [], ceiling_text, engraving: "unknown"|"none"|"asleep"|"awake",
##  trades: {trade: 0..100, or -1 when never tried}, best_trade: String, found: 0..5, hint: what would tell more}
static func read(h: HeroData, eye: bool) -> Dictionary:
	var out: Dictionary = {"trait": h.trait_known, "danger": "", "ceiling": [], "ceiling_text": "Nobody has watched them long enough to say",
		"engraving": "awake" if h.engraving_awake else "unknown", "trades": {}, "best_trade": "", "found": 0, "hint": ""}
	if h.feats.has("edge_held") or h.feats.has("edge_broke"):
		out["danger"] = "Steady with nothing left" if int(h.feats.get("edge_held", 0)) >= int(h.feats.get("edge_broke", 0)) else "Comes apart when it gets close"
	if eye or h.star_rank >= h.growth_ceiling and h.trait_known:
		out["ceiling"] = [h.growth_ceiling, h.growth_ceiling]
		out["ceiling_text"] = "%d stars, and not one more" % h.growth_ceiling
	elif h.trait_known:
		# Two neighbours of the truth, always the same two for the same person
		var low: int = clampi(h.growth_ceiling - absi(h.summon_index) % 2, h.star_rank, 5)
		out["ceiling"] = [low, low + 1]
		out["ceiling_text"] = "%d stars, perhaps %d" % [low, low + 1]
	if not h.engraving_awake and (eye or h.trait_known or h.feats.has("altar_dark") or h.feats.has("altar_visits")):
		out["engraving"] = "none" if h.dormant_engraving == "" else "asleep"
	var best: int = -1
	for t: String in TRADES:
		var seen: bool = eye or int(h.feats.get("tried_" + t, 0)) >= TRADE_HOURS
		out["trades"][t] = int(h.artisan_aptitudes.get(t, 0)) if seen else -1
		if int(out["trades"][t]) > best:
			best = out["trades"][t]
			out["best_trade"] = t
	out["found"] = int(h.trait_known) + int(out["danger"] != "") + int(not (out["ceiling"] as Array).is_empty()) + int(out["engraving"] != "unknown") + int(best >= 0)
	out["hint"] = "Twenty hours in the yard, or a bout in the arena, would say more" if not h.trait_known else \
		"Give them a trade for a day and see what their hands know" if best < 0 else \
		"The Tower will show what they do when it goes wrong" if out["danger"] == "" else ""
	return out


## A sentence for the log when a trade turns out to suit somebody, "" when it does not.
static func trade_news(h: HeroData, trade: String) -> String:
	var v: int = int(h.artisan_aptitudes.get(trade, 0))
	if v >= 70:
		return "%s was made for %s. Nobody had asked." % [h.given_name(), TRADES[trade]]
	if v >= 45:
		return "%s has good hands for %s." % [h.given_name(), TRADES[trade]]
	return ""
