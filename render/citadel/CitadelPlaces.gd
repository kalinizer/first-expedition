class_name CitadelPlaces extends RefCounted
## Every spot where somebody can be: where, which way they face, what they do there, and from when to when.
## Spots inside a building are written in the building's own metres and follow it when it moves.
## Pairs who belong together stand next to each other in the list.

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH

static var _all: Dictionary = {}
static var _keep: Dictionary = {}


static func _in(id: String, x: float, z: float, look: Vector2, what: String, from: int = 0, to: int = 24) -> Array:
	var p: Vector3 = FacilityBuilder.grown(id, Vector3(x, 0, z))
	p.y = ThreeTerraceCitadel.height_at(p.x, p.z)
	return [p, look, what, from, to]


static func _on(x: float, y: float, z: float, look: Vector2, what: String, from: int = 0, to: int = 24) -> Array:
	return [Vector3(x, y, z), look, what, from, to]


## Rebuilt when something is built, because a floor under a spot may have risen.
static func forget() -> void:
	_all = {}


static func all() -> Dictionary:
	if _all.is_empty():
		_make()
	return _all


static func on_keep() -> Dictionary:
	if _all.is_empty():
		_make()
	return _keep


static func _make() -> void:
	var r: Vector2 = Vector2(1, 0.15)
	var l: Vector2 = Vector2(-1, 0.15)
	var up: Vector2 = Vector2(0.2, -1)
	var ul: Vector2 = Vector2(-0.2, -1)
	var down: Vector2 = Vector2(0.4, 1)
	var dl: Vector2 = Vector2(-0.4, 1)
	_all = {
		"Train": [_in("yard", -2.95, -1.4, r, "dummy"), _in("yard", -0.95, -1.4, r, "dummy"), _in("yard", 1.05, -1.4, r, "dummy"),
			_in("yard", -2.2, 1.3, r, "pair"), _in("yard", -0.75, 1.3, l, "pair"), _in("yard", 0.5, 1.75, r, "pair"), _in("yard", 1.95, 1.75, l, "pair"),
			_on(10.4, LOW, 30.7, r, "range"), _on(10.4, LOW, 32.2, r, "range")],
		"Duel": [_on(-2.0, LOW, 26.0, r, "pair"), _on(0.1, LOW, 26.0, l, "pair")],
		"Spar": [_in("arena", -0.8, 0.3, r, "pair"), _in("arena", 0.75, 0.3, l, "pair"), _in("arena", -1.6, 2.75, up, "stand"), _in("arena", 1.6, 2.75, ul, "stand")],
		"Craft": [_in("smithy", -1.15, 0.35, r, "hammer"), _in("smithy", 1.6, -0.35, up, "stoke"), _in("smithy", -2.5, 1.95, ul, "hammer"), _in("smithy", 1.2, 1.35, r, "hammer")],
		"Cook": [_in("mess", -0.75, -0.95, up, "stir"), _in("mess", 1.6, -1.15, up, "chop"), _in("mess", -2.2, -1.2, ul, "chop")],
		"Build": [_in("workshop", -1.2, 1.15, up, "saw"), _in("workshop", 1.0, 0.15, up, "stir"), _in("workshop", 0.3, 1.7, l, "chop")],
		"Compose": [_in("altar", -1.25, 0.75, Vector2(1, -0.6), "chant"), _in("altar", 1.25, 0.75, Vector2(-1, -0.6), "chant")],
		"Dig": [[Vector3(-1.9, 0, 1.4), Vector2(1, -0.4), "dig"], [Vector3(1.9, 0, 1.4), Vector2(-1, -0.4), "dig"], [Vector3(0.0, 0, 2.4), up, "dig"], [Vector3(-3.0, 0, 0.2), r, "dig"]],
		"Study": [_in("tactics", 0.0, 1.15, up, "read"), _in("tactics", -1.45, 0.1, r, "read"), _in("tactics", 1.45, 0.1, l, "read")],
		"Eat": [],
		"Heal": [_in("infirmary", -1.15, -0.9, down, "cot"), _in("infirmary", 0.0, -0.9, down, "cot"), _in("infirmary", 1.15, -0.9, down, "cot"),
			_in("infirmary", -0.7, 1.15, down, "stand"), _in("infirmary", 0.7, 1.3, dl, "stand")],
		"Lounge": [
			# Round the fire, mostly after work
			_on(-25.8, LOW, 21.9, r, "stand", 16, 24), _on(-22.6, LOW, 21.9, l, "talk", 16, 24), _on(-24.2, LOW, 20.0, down, "stand", 16, 24), _on(-26.3, LOW, 24.3, r, "talk", 17, 24), _on(-22.1, LOW, 24.4, l, "stand", 17, 24),
			# Water: in the pond up to the belt, on the jetty, round the fountain
			_on(24.6, LOW, 39.4, dl, "wade", 9, 18), _on(22.0, LOW, 40.4, r, "wade", 9, 18), _on(26.6, LOW, 40.2, l, "wade", 10, 17), _on(20.4, LOW + 0.44, 38.4, r, "stand", 6, 20),
			_on(-3.9, LOW, 21.0, r, "stand", 7, 22), _on(4.0, LOW, 20.6, l, "stand", 7, 22), _on(-3.0, LOW, 24.4, r, "talk", 8, 21), _on(3.3, LOW, 24.0, Vector2(-1, -0.5), "stand", 8, 21),
			# A walk on the fields, a look at the sheep, something useful between the rows
			_on(-27.0, LOW, 34.1, r, "reap", 6, 18), _on(-23.0, LOW, 33.1, l, "reap", 6, 18), _on(-23.4, LOW, 40.3, r, "hoe", 6, 19), _on(-10.0, LOW, 41.5, l, "hoe", 6, 19), _on(9.6, LOW, 35.4, down, "stand", 7, 20), _on(16.2, LOW, 41.6, Vector2(-1, 0.1), "stand", 7, 20),
			# Under the trees, in front of the stalls
			_on(-22.6, MID, 4.2, l, "stand"), _on(23.1, MID, 2.6, r, "stand"), _on(12.0, MID, 7.6, up, "stand", 7, 20), _on(17.6, MID, 7.6, ul, "stand", 7, 20), _on(22.2, MID, 7.6, up, "stand", 7, 20),
			_on(28.4, LOW, 19.4, dl, "stand"), _on(-16.6, LOW, 27.0 - 0.6, r, "stand")],
		"Talk": [
			_on(-1.7, LOW, 17.0, r, "talk"), _on(0.0, LOW, 17.2, l, "talk"), _on(6.6, LOW, 16.6, r, "talk"), _on(8.2, LOW, 16.8, l, "talk"),
			_on(11.6, MID, 4.2, down, "sell", 7, 20), _on(11.0, MID, 7.6, up, "talk", 7, 20), _on(17.0, MID, 4.2, down, "sell", 7, 20), _on(16.6, MID, 7.7, up, "talk", 7, 20),
			_on(-2.2, LOW, 32.4, r, "talk", 6, 21), _on(-0.4, LOW, 32.6, l, "talk", 6, 21), _on(-12.0, MID, 7.0, l, "talk"), _on(-15.3, MID, 7.2, r, "talk"),
			_on(-19.4, LOW, 21.6, l, "talk", 15, 24), _on(-21.0, LOW, 21.4, r, "talk", 15, 24), _on(4.2, MID, 7.4, r, "talk"), _on(6.0, MID, 7.6, l, "talk"),
			_on(22.0, LOW, 34.4 - 0.4, r, "talk", 8, 20), _on(23.8, LOW, 34.2, l, "talk", 8, 20), _on(17.6, LOW, 24.6, down, "talk"), _on(17.7, LOW, 22.6, dl, "talk")],
		"Mourn": [_in("memorial", -1.4, 1.35, up, "mourn"), _in("memorial", 0.0, 1.5, ul, "mourn"), _in("memorial", 1.4, 1.35, ul, "mourn"),
			_on(-20.0, LOW, 13.2, up, "mourn"), _on(-18.2, LOW, 13.6, ul, "mourn")],
		"Brood": [_on(31.6, LOW, 41.0, Vector2(0.6, 1), "stand", 5, 22), _on(-31.8, LOW, 29.8, Vector2(-0.6, 1), "stand", 5, 22), _on(25.6, MID, -1.6, r, "stand"), _on(-25.6, MID, 0.4, l, "stand"),
			_on(3.2, LOW, 43.8, down, "stand", 5, 22), _on(-28.6, LOW, 16.3, down, "stand")],
		"Petition": [_in("promotion", -0.75, 0.6, up, "mourn"), _in("promotion", 0.75, 0.6, ul, "mourn"), _in("promotion", 0.0, 2.2, up, "stand")],
		"Rough": [],
	}
	for i: int in 8:
		(_all["Eat"] as Array).append(_in("mess", -1.75 + (i % 2) * 3.5 + (-0.62 if i % 4 < 2 else 0.62), -0.16 + floorf(i / 4.0) * 1.65, down if i % 2 == 0 else dl, "eat"))
	for i: int in 15:                    # no bed: on the ground near the fire, then anywhere out of the way
		(_all["Rough"] as Array).append([_on(-26.6, LOW, 21.4, r, "sleep_rough"), _on(-22.0, LOW, 24.9, r, "sleep_rough"), _on(-25.8, LOW, 25.2, r, "sleep_rough"), _on(-22.0, LOW, 21.0, r, "sleep_rough"),
			_on(-9.0, LOW, 17.6, r, "sleep_rough"), _on(-8.6, LOW, 25.4, r, "sleep_rough"), _on(9.6, LOW, 21.4, r, "sleep_rough"), _on(13.2, LOW, 23.6, r, "sleep_rough"), _on(8.0, LOW, 14.9, r, "sleep_rough"),
			_on(14.4, LOW, 13.6, r, "sleep_rough"), _on(9.4, LOW, 25.0, r, "sleep_rough"), _on(-13.0, LOW, 16.6, r, "sleep_rough"), _on(-28.0, LOW, 22.6, r, "sleep_rough"), _on(-19.0, LOW, 22.8, r, "sleep_rough"), _on(13.4, LOW, 20.6, r, "sleep_rough")][i])
	_keep = {
		"Lounge": [_in("quarters", -1.85, 0.75, down, "eat"), _in("quarters", -0.95, 0.75, dl, "eat"), _in("quarters", 1.2, 2.3, l, "stand"), _on(-13.0, HIGH, -9.95, dl, "stand", 6, 21), _on(16.6, HIGH, -9.95, down, "stand", 6, 21)],
		"Talk": [_on(-6.6, HIGH, -9.9, r, "talk"), _on(-4.9, HIGH, -9.9, l, "talk"), _on(5.0, HIGH, -9.9, r, "talk"), _on(6.8, HIGH, -9.95, l, "talk")],
	}
