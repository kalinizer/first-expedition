class_name Landmark extends RefCounted
## The one tall thing of a floor to explore, see Places.landmark. Built of boxes and drums like the rest of the ruins, five to
## seven metres high and narrow, so that it is seen over every roof and hides nobody for long.


static func raise(s: ArenaSet) -> void:
	var m: Dictionary = Places.landmark(s._bp)
	if m.is_empty():
		return
	var k: ArenaKit = s._k
	var old: float = 0.0 if s._bp.place["age"] == "new" else 4.0      # what has stood for long leans
	k.at(s._on(m["at"], -0.2), 8.0)
	k._turn.basis = k._turn.basis * Basis(Vector3(0, 0, 1), deg_to_rad(old))
	match str(m["form"]):
		"cross":
			for i: int in 3:
				k.box(Vector3(0, i * 0.3, 0), Vector3(2.4 - i * 0.6, 0.3, 2.4 - i * 0.6), "wall", "wall_top")
			k.drum(Vector3(0, 0.9, 0), 0.26, 0.18, 3.6, "wall", "wall_top", 8)
			k.box(Vector3(0, 3.7, 0), Vector3(1.5, 0.28, 0.28), "wall", "wall_top")
			k.box(Vector3(0, 4.5, 0), Vector3(0.28, 0.7, 0.28), "wall", "wall_top")
		"windmill":
			k.drum(Vector3.ZERO, 1.25, 0.85, 4.2, "wall", "wall_top", 10)
			k.drum(Vector3(0, 4.2, 0), 1.05, 0.05, 1.3, "roof", "roof", 10)
			k.box(Vector3(0, 0.1, 1.15), Vector3(0.7, 1.4, 0.2), "planks_dark")
			var hub: Transform3D = k._turn * Transform3D(Basis.IDENTITY, Vector3(0, 4.1, 1.25))
			for i: int in 4:                                  # four sails, one of them only its bones
				k._turn = hub * Transform3D(Basis(Vector3(0, 0, 1), TAU * i / 4.0 + 0.5), Vector3.ZERO)
				k.box(Vector3(0, 0, 0), Vector3(0.12, 2.9, 0.1), "planks_dark")
				if i != 2:
					k.box(Vector3(0.34, 0.6, 0), Vector3(0.6, 2.2, 0.04), "planks_old")
		"watch":
			for x: float in [-0.9, 0.9]:
				for z: float in [-0.9, 0.9]:
					k.box(Vector3(x, 0, z), Vector3(0.22, 4.4, 0.22), "planks_dark")
			for y: float in [1.3, 2.8]:
				for z: float in [-0.9, 0.9]:
					k.box(Vector3(0, y, z), Vector3(1.9, 0.14, 0.1), "planks_dark")
			k.box(Vector3(0, 4.2, 0), Vector3(2.5, 0.16, 2.5), "planks_old")
			for side: float in [-1.0, 1.0]:
				k.box(Vector3(0, 4.36, side * 1.2), Vector3(2.5, 0.6, 0.1), "planks_dark")
				k.box(Vector3(side * 1.2, 4.36, 0), Vector3(0.1, 0.6, 2.5), "planks_dark")
				k.box(Vector3(side * 1.1, 4.36, -1.1), Vector3(0.14, 1.7, 0.14), "planks_dark")
				k.box(Vector3(side * 1.1, 4.36, 1.1), Vector3(0.14, 1.7, 0.14), "planks_dark")
			k.drum(Vector3(0, 6.0, 0), 1.9, 0.1, 1.0, "roof", "roof", 4)
		"bell":
			k.box(Vector3.ZERO, Vector3(1.9, 4.0, 1.9), "wall", "wall_top")
			k.box(Vector3(0, 0.1, 0.96), Vector3(0.7, 1.5, 0.06), "coal")
			for x: float in [-0.78, 0.78]:
				for z: float in [-0.78, 0.78]:
					k.box(Vector3(x, 4.0, z), Vector3(0.34, 1.4, 0.34), "wall", "wall_top")
			k.drum(Vector3(0, 4.35, 0), 0.5, 0.28, 0.75, "gold", "gold", 10)
			k.box(Vector3(0, 5.15, 0), Vector3(1.7, 0.14, 0.14), "planks_dark")
			k.drum(Vector3(0, 5.4, 0), 1.5, 0.05, 1.5, "roof", "roof", 4)
		"headframe":
			for side: float in [-1.0, 1.0]:
				k.box_between(Vector3(side * 1.3, 0, -0.9), Vector3(side * 0.45, 5.0, 0), 0.2, 0.2, "planks_dark")
				k.box_between(Vector3(side * 1.3, 0, 1.6), Vector3(side * 0.45, 5.0, 0), 0.2, 0.2, "planks_dark")
				k.box(Vector3(side * 0.9, 2.4, 0.15), Vector3(0.14, 0.14, 1.5), "planks_dark")
			k.box(Vector3(0, 2.4, 0.7), Vector3(1.8, 0.14, 0.14), "planks_dark")
			k.box(Vector3(0, 4.95, 0), Vector3(1.3, 0.2, 0.3), "planks_dark")
			var wheel: Transform3D = k._turn * Transform3D(Basis.IDENTITY, Vector3(0, 5.4, 0))
			for i: int in 10:
				k._turn = wheel * Transform3D(Basis(Vector3(0, 0, 1), TAU * i / 10.0), Vector3.ZERO)
				k.box(Vector3(0, 0.72, 0), Vector3(0.5, 0.12, 0.14), "iron")
				if i % 2 == 0:
					k.box(Vector3.ZERO, Vector3(0.08, 0.74, 0.08), "iron")
		"crane":
			k.box(Vector3.ZERO, Vector3(1.7, 1.0, 1.7), "wall", "wall_top")
			k.box(Vector3(0, 1.0, 0), Vector3(0.4, 4.0, 0.4), "planks_dark")
			k.box_between(Vector3(-1.5, 3.4, 0), Vector3(3.2, 6.1, 0), 0.26, 0.26, "planks_dark")
			k.box_between(Vector3(0, 2.3, 0), Vector3(1.5, 5.1, 0), 0.16, 0.16, "planks_dark")
			k.box(Vector3(3.1, 3.3, 0), Vector3(0.05, 2.7, 0.05), "rope")
			k.box(Vector3(3.1, 2.7, 0), Vector3(0.7, 0.6, 0.7), "planks_old")
		"needle":
			k.box(Vector3.ZERO, Vector3(2.0, 0.6, 2.0), "stone_dark", "wall_top")
			k._turn = k._turn * Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3.ZERO)
			k.drum(Vector3(0, 0.6, 0), 0.75, 0.42, 5.0, "stone_dark", "stone_dark", 4)
			k.drum(Vector3(0, 5.6, 0), 0.42, 0.02, 0.6, "gold", "gold", 4)
		"figure":                                     # somebody with a book, and no head any more
			k.box(Vector3.ZERO, Vector3(1.9, 1.4, 1.9), "wall", "wall_top")
			k.drum(Vector3(0, 1.4, 0), 0.85, 0.5, 2.3, "wall", "wall_top", 10)
			k.drum(Vector3(0, 3.7, 0), 0.5, 0.66, 0.9, "wall", "wall_top", 10)
			k.drum(Vector3(0, 4.6, 0), 0.24, 0.18, 0.2, "wall", "wall_top", 7)
			for side: float in [-1.0, 1.0]:
				k.box_between(Vector3(side * 0.66, 4.35, 0), Vector3(side * 0.3, 3.5, 0.75), 0.28, 0.28, "wall")
			k.box(Vector3(0, 3.4, 0.85), Vector3(0.95, 0.12, 0.6), "wall", "wall_top")
			k.drum(Vector3(1.9, 0.1, 0.9), 0.34, 0.3, 0.55, "wall", "wall_top", 9)
		"chimney":
			k.box(Vector3.ZERO, Vector3(1.9, 1.2, 1.9), "castle", "wall_top")
			k.drum(Vector3(0, 1.2, 0), 0.72, 0.46, 5.4, "castle", "coal", 10)
			k.drum(Vector3(0, 6.4, 0), 0.6, 0.6, 0.3, "iron", "coal", 10)
			s.smoke_from.append(k._turn * Vector3(0, 6.8, 0))
		"sign":
			k.box(Vector3.ZERO, Vector3(0.3, 5.4, 0.3), "planks_dark")
			k.box(Vector3(0.9, 4.9, 0), Vector3(2.1, 0.18, 0.18), "planks_dark")
			for x: float in [0.45, 1.55]:
				k.box(Vector3(x, 4.5, 0), Vector3(0.05, 0.4, 0.05), "iron")
			k.box(Vector3(1.0, 3.4, 0), Vector3(1.6, 1.15, 0.12), "planks_old")
			k.drum(Vector3(1.0, 3.75, 0.1), 0.26, 0.3, 0.5, "gold", "coal", 8)
		"arch":
			k.box(Vector3(-1.5, 0, 0), Vector3(0.9, 4.6, 0.9), "wall", "wall_top")
			k.box(Vector3(1.5, 0, 0), Vector3(0.9, 3.9, 0.9), "wall", "wall_top")
			for i: int in 5:                                  # it stops before it gets there
				var a: float = PI - 0.42 * i
				var b: float = a - 0.42
				k.box_between(Vector3(cos(a) * 1.5, 4.5 + sin(a) * 1.3, 0), Vector3(cos(b) * 1.5, 4.5 + sin(b) * 1.3, 0), 0.55, 0.8, "wall")
		"columns":
			k.box(Vector3.ZERO, Vector3(4.4, 0.4, 1.5), "wall", "wall_top")
			for i: int in 3:
				k.drum(Vector3((i - 1) * 1.6, 0.4, 0), 0.38, 0.3, [4.8, 4.8, 2.1][i], "wall", "wall_top", 10)
			k.box(Vector3(-0.8, 5.2, 0), Vector3(2.5, 0.45, 0.9), "wall", "wall_top")
		"totem":
			k.drum(Vector3.ZERO, 0.34, 0.26, 5.6, "bark", "planks_dark", 8)
			k.box(Vector3(0, 4.3, 0), Vector3(2.2, 0.2, 0.2), "planks_dark")
			for p: Vector3 in [Vector3(0, 5.6, 0), Vector3(-1.0, 4.5, 0), Vector3(1.0, 4.5, 0)]:
				s._skull(k._turn * p, 1.25)
			k.box(Vector3(0, 2.3, 0.3), Vector3(0.9, 1.4, 0.05), "banner_red")
	k.at(Vector3.ZERO)
