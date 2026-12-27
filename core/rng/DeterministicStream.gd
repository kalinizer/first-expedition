class_name DeterministicStream extends RefCounted
## One SplitMix64 stream. Its whole state is a single integer, so it saves and restores exactly.
##
## GDScript integers are signed 64-bit and wrap on overflow, which is what SplitMix64 needs.
## The constants are the published ones written as signed values. The only thing GDScript lacks is
## an unsigned right shift, so _shr() masks off the copied sign bits.

const GAMMA: int = -7046029254386353131   # 0x9E3779B97F4A7C15
const MIX_A: int = -4658895280553007687   # 0xBF58476D1CE4E5B9
const MIX_B: int = -7723592293110705685   # 0x94D049BB133111EB
const FNV_OFFSET: int = -3750763034362895579
const FNV_PRIME: int = 1099511628211

var state: int = 0


func _init(start: int = 0) -> void:
	state = start


static func _shr(v: int, n: int) -> int:
	return (v >> n) & ((1 << (64 - n)) - 1)


static func mix(v: int) -> int:
	var z: int = v
	z = (z ^ _shr(z, 30)) * MIX_A
	z = (z ^ _shr(z, 27)) * MIX_B
	return z ^ _shr(z, 31)


## 64-bit FNV-1a. Godot's own hash() is 32-bit and may change between versions, which would break saves.
static func hash_text(text: String) -> int:
	var h: int = FNV_OFFSET
	for b: int in text.to_utf8_buffer():
		h = (h ^ b) * FNV_PRIME
	return h


## A stream that depends only on (root seed, tag, index), never on what other streams have done.
static func derive(root: int, tag: String, index: int = 0) -> DeterministicStream:
	var s: int = mix(root + GAMMA)
	s = mix(s ^ hash_text(tag))
	s = mix(s + index * GAMMA)
	return DeterministicStream.new(s)


func next_u64() -> int:
	state += GAMMA
	return mix(state)


## 0.0 up to, not including, 1.0
func randf01() -> float:
	return float(_shr(next_u64(), 11)) / 9007199254740992.0


func range_f(lo: float, hi: float) -> float:
	return lo + (hi - lo) * randf01()


## Both ends included.
func range_i(lo: int, hi: int) -> int:
	return lo + _shr(next_u64(), 1) % (hi - lo + 1)


func chance(p: float) -> bool:
	return randf01() < p


func pick(options: Array) -> Variant:
	return options[range_i(0, options.size() - 1)]


func shuffled(options: Array) -> Array:
	var out: Array = options.duplicate()
	for i: int in range(out.size() - 1, 0, -1):
		var j: int = range_i(0, i)
		var held: Variant = out[i]
		out[i] = out[j]
		out[j] = held
	return out
