class_name Tune extends RefCounted
## Six notes that belong to one person, worked out from who they are and never saved. Heard when they arrive, and once more
## when they do not come back: slower, and without the last one.
## A note is {n: 1 to 7 (D E F# A B D' E', recorded hand chimes, assets/audio/tune_n.wav), at: seconds}.

const HIGH: int = 7
const BEATS: Array = [[2, 1, 1, 2, 2], [1, 1, 2, 1, 3], [3, 1, 2, 1, 1], [2, 2, 1, 1, 2], [1, 2, 1, 2, 2], [1, 1, 1, 3, 2]]
const BEAT: float = 0.19                   # seconds
const SLOW: float = 1.75                   # so much longer everything takes at the end

const LIGHT: Color = Color("4cc3f5")       # of the plaza, and of everything that is the same light


## The light itself has three notes, and everybody hears them who is called: before their own. They come again at a grave, the other
## way round, when the ten finds are laid out, and at the last door.
static func light() -> Array[Dictionary]:
	return [{"n": 1, "at": 0.0}, {"n": 4, "at": 0.42}, {"n": 6, "at": 0.84}]


static func after_the_light(own: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = light()
	for n: Dictionary in own:
		out.append({"n": n["n"], "at": float(n["at"]) + 1.7})
	return out


static func back_into_the_light(own: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = own.duplicate(true)
	var from: float = float(own[-1]["at"]) + 1.9 if not own.is_empty() else 0.0
	for i: int in 3:
		out.append({"n": light()[2 - i]["n"], "at": from + i * 0.75})
	return out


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
