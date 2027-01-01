class_name Tune extends RefCounted
## Six notes that belong to one person, worked out from who they are and never saved. Heard when they arrive, and once more
## when they do not come back: slower, and without the last one.
## A note is {n: 1 to 7 (D E F# A B D' E', recorded hand chimes, assets/audio/tune_n.wav), at: seconds}.

const HIGH: int = 7
const BEATS: Array = [[2, 1, 1, 2, 2], [1, 1, 2, 1, 3], [3, 1, 2, 1, 1], [2, 2, 1, 1, 2], [1, 2, 1, 2, 2], [1, 1, 1, 3, 2]]
const BEAT: float = 0.19                   # seconds
const SLOW: float = 1.75                   # so much longer everything takes at the end


static func of(id: String, called: String) -> Array[Dictionary]:
	var h: int = (called + "|" + id).sha256_text().substr(0, 14).hex_to_int()
	var at: int = [1, 3, 4, 6][h % 4]
	h /= 4
	var beats: Array = BEATS[h % BEATS.size()]
	h /= BEATS.size()
	var out: Array[Dictionary] = [{"n": at, "at": 0.0}]
	var when: float = 0.0
	for i: int in beats.size():
		var step: int = [-2, -1, 1, 2, 3][h % 5]
		h /= 5
		if at + step < 1 or at + step > HIGH:       # turns round instead of standing still
			step = -step
		at = clampi(at + step, 1, HIGH)
		if i == beats.size() - 1:
			at = 1 if at < 4 else 6                 # comes home to the key it is in
		when += float(beats[i]) * BEAT
		out.append({"n": at, "at": when})
	return out


## The same, by somebody who remembers it.
static func cut_short(id: String, called: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = of(id, called)
	out.pop_back()
	for n: Dictionary in out:
		n["at"] = float(n["at"]) * SLOW
	return out
