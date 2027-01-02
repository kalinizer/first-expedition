class_name Landmark extends RefCounted
## The one tall thing of a floor to explore, see Places.landmark. Each form is a carved piece (tools/world/carved/landmarks.sculta),
## five to seven metres high and narrow, so that it is seen over every roof and hides nobody for long. Or it is a pillar that its people put up:
## a foot, a shaft and a head (pillars.sculta), chosen by Peoples. Either is made of what those people built with.


static func raise(s: ArenaSet) -> void:
	var m: Dictionary = Places.landmark(s._bp)
	if m.is_empty():
		return
	var k: ArenaKit = s._k
	var old: float = 0.0 if s._bp.place["age"] == "new" else 4.0      # what has stood for long leans
	k.at(s._on(m["at"], -0.2), 8.0)
	k._turn.basis = k._turn.basis * Basis(Vector3(0, 0, 1), deg_to_rad(old))
	var was: Dictionary = k.swap
	k.swap = was.merged(s._bp.place["made_of"], true)
	if m["form"] == "pillar":
		pillar(k, s._bp.place["pillar"])
	else:
		k.piece("mark_" + str(m["form"]))
	k.swap = was
	if m["form"] == "chimney":
		s.smoke_from.append(k._turn * Vector3(0, 6.9, 0))
	k.at(Vector3.ZERO)


static func pillar(k: CitadelKit, p: Dictionary) -> void:
	var big: float = p["big"]
	var high: float = float(Peoples.table()["high"][p["foot"]]) * big
	var tall: float = 2.6 * float(p["tall"]) * big
	k.piece("pl_foot_" + str(p["foot"]), Vector3.ZERO, 0.0, Vector3.ONE * big)
	k.piece("pl_shaft_" + str(p["shaft"]), Vector3(0, high - 0.03, 0), p["turn"], Vector3(big, big * float(p["tall"]), big))
	k.piece("pl_head_" + str(p["head"]), Vector3(0, high + tall - 0.05, 0), p["turn"], Vector3.ONE * big)
	if p["twins"]:                       # two that were younger, or children
		for side: float in [-1.0, 1.0]:
			k.piece("pl_shaft_" + str(p["shaft"]), Vector3(side * 1.75 * big, -0.1, -0.35), -float(p["turn"]), Vector3(big * 0.62, big * 0.52, big * 0.62))
