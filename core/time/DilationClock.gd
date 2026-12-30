class_name DilationClock extends RefCounted
## Two rates and one clock. Away from the game 1 real hour = 3 in-world hours, so one in-world day is 8 real hours.
## Watching the base, an in-world hour is LIVE_SECONDS_PER_HOUR at 1x, so a day is four minutes.
## The simulation only ever moves in whole in-world hours; the remainder is carried, and both rates fill the same one.

const RATE: float = 3.0
const LIVE_SECONDS_PER_HOUR: float = 10.0        # the one number for how fast the base lives while it is watched
const OFFLINE_CAP_REAL_SECONDS: float = 86400.0
const DAWN_HOUR: int = 6

var hours: int = DAWN_HOUR           # in-world hours since day 1, 00:00
var carry_real_seconds: float = 0.0  # time not yet turned into a whole in-world hour, in seconds at the slow rate
var last_seen_unix: float = 0.0


func day() -> int:
	return hours / 24 + 1


func hour_of_day() -> int:
	return hours % 24


## 0.0 to 24.0 with the unfinished hour included, for the sky.
func smooth_hour() -> float:
	return hour_of_day() + carry_real_seconds * RATE / 3600.0


func hours_until_dawn() -> int:
	return posmod(DAWN_HOUR - hour_of_day() - 1, 24) + 1


## Feeds in real seconds and returns the whole in-world hours that are now due.
func feed(real_seconds: float) -> int:
	carry_real_seconds += maxf(real_seconds, 0.0)
	var due: int = int(carry_real_seconds * RATE / 3600.0)
	carry_real_seconds -= due * 3600.0 / RATE
	return due


## The same with somebody watching. seconds are lobby seconds: real ones times the speed.
func feed_live(seconds: float) -> int:
	return feed(maxf(seconds, 0.0) * 3600.0 / RATE / LIVE_SECONDS_PER_HOUR)


## Hours that were due and could not be lived, because something stopped the clock in the middle of them. They wait.
func give_back(due: int) -> void:
	carry_real_seconds += due * 3600.0 / RATE


## Time away. A device clock set backwards counts as zero, and a long absence is capped at one real day.
func feed_offline(now_unix: float) -> int:
	var away: float = clampf(now_unix - last_seen_unix, 0.0, OFFLINE_CAP_REAL_SECONDS) if last_seen_unix > 0.0 else 0.0
	last_seen_unix = now_unix
	return feed(away)


func label() -> String:
	return "Day %d  %02d:%02d" % [day(), hour_of_day(), int(carry_real_seconds * RATE / 60.0) % 60]


func to_dict() -> Dictionary:
	return {"hours": hours, "carry": carry_real_seconds, "seen": last_seen_unix}


func from_dict(d: Dictionary) -> void:
	hours = d["hours"]
	carry_real_seconds = d["carry"]
	last_seen_unix = d["seen"]
