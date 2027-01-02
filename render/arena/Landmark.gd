class_name Landmark extends RefCounted
## The one tall thing of a floor to explore, see Places.landmark. Each form is a carved piece (tools/world/carved/landmarks.sculta),
## five to seven metres high and narrow, so that it is seen over every roof and hides nobody for long.


static func raise(s: ArenaSet) -> void:
	var m: Dictionary = Places.landmark(s._bp)
	if m.is_empty():
		return
	var k: ArenaKit = s._k
	var old: float = 0.0 if s._bp.place["age"] == "new" else 4.0      # what has stood for long leans
	k.at(s._on(m["at"], -0.2), 8.0)
	k._turn.basis = k._turn.basis * Basis(Vector3(0, 0, 1), deg_to_rad(old))
	k.piece("mark_" + str(m["form"]))
	if m["form"] == "chimney":
		s.smoke_from.append(k._turn * Vector3(0, 6.9, 0))
	k.at(Vector3.ZERO)
