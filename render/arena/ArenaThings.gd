class_name ArenaThings extends RefCounted
## Models of what can be defended, broken or dropped during a fight. Built around the origin, facing the camera.


static func build(k: CitadelKit, kind: String, r: float) -> void:
	match kind:
		"barricade":
			for i: int in 5:
				var x: float = (i - 2) * r * 0.42
				k._turn = Transform3D(Basis(Vector3(0, 0, 1), 0.30 * (1.0 if i % 2 == 0 else -1.0)), Vector3(x, 0, 0))
				k.drum(Vector3.ZERO, 0.11, 0.10, 0.95, "logs", "", 5).drum(Vector3(0, 0.95, 0), 0.10, 0.0, 0.32, "planks", "", 5)
			k.at(Vector3.ZERO)
			k.box(Vector3(0, 0.32, 0.12), Vector3(r * 2.1, 0.17, 0.09), "planks").box(Vector3(0, 0.66, 0.12), Vector3(r * 2.0, 0.17, 0.09), "planks_old")
		"gate":
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(s * (r + 0.25), 0, 0), Vector3(0.55, 2.5, 0.7), "wall", "wall_top").box(Vector3(s * (r + 0.25), 2.5, 0), Vector3(0.75, 0.22, 0.9), "wall_top")
			var n: int = maxi(3, roundi(r * 2.0 / 0.42))
			for i: int in n:
				k.box(Vector3(-r + (i + 0.5) * r * 2.0 / n, 0, 0), Vector3(r * 2.0 / n - 0.03, 2.1, 0.16), "planks")
			for y: float in [0.4, 1.5]:
				k.box(Vector3(0, y, 0.12), Vector3(r * 2.0, 0.18, 0.07), "iron")
		"crystal":
			k.drum(Vector3.ZERO, r * 1.1, r * 0.95, 0.28, "stone_dark", "wall_top", 10)
			k.drum(Vector3(0, 0.28, 0), r * 0.30, r * 0.52, 0.8, "rune", "", 6, 0.7).drum(Vector3(0, 1.08, 0), r * 0.52, 0.0, 1.5, "rune", "", 6, 0.9)
			for a: float in [0.6, 2.6, 4.6]:
				k.drum(Vector3(cos(a) * r * 0.62, 0.2, sin(a) * r * 0.62), r * 0.16, 0.0, 0.8, "rune", "", 5, 0.6)
		"wagon":
			k.box(Vector3(0, 0.55, 0), Vector3(r * 2.2, 0.16, 1.25), "planks_old").box(Vector3(0, 0.7, -0.6), Vector3(r * 2.2, 0.5, 0.09), "planks").box(Vector3(0, 0.7, 0.6), Vector3(r * 2.2, 0.35, 0.09), "planks")
			k.at(Vector3.ZERO, 90).tent(Vector3(0, 1.05, 0), 1.3, r * 2.0, 0.85, "linen").at(Vector3.ZERO)
			for x: float in [-r * 0.7, r * 0.7]:
				for z: float in [-0.72, 0.72]:
					for i: int in 9:
						var a: float = TAU * i / 9.0
						k.box(Vector3(x + cos(a) * 0.42, 0.38 + sin(a) * 0.42, z), Vector3(0.22, 0.16, 0.10), "logs_old", "planks_old")
			k.box(Vector3(0, 1.0, 0.66), Vector3(0.4, 0.4, 0.03), "gold", "", 0.2)
		"cart":                          # a handcart with its load still tied on, tipped onto its shafts
			k.box(Vector3(0, 0.50, 0), Vector3(2.05, 0.14, 1.15), "planks_old").box(Vector3(0, 0.64, -0.54), Vector3(2.05, 0.38, 0.08), "planks").box(Vector3(0, 0.64, 0.54), Vector3(2.05, 0.28, 0.08), "planks")
			k.box(Vector3(-0.32, 0.64, 0), Vector3(0.9, 0.55, 0.78), "linen").box(Vector3(0.55, 0.64, 0.06), Vector3(0.5, 0.42, 0.55), "planks_old", "iron").drum(Vector3(0.58, 1.06, 0.06), 0.18, 0.14, 0.24, "iron", "", 7)
			k.hang(Vector3(0.05, 1.28, 0.58), 0.95, 0.72, "linen", 1.0, true)      # a light cloth, free to move
			for z: float in [-0.66, 0.66]:
				for i: int in 8:
					var a: float = TAU * i / 8.0
					k.box(Vector3(-0.25 + cos(a) * 0.44, 0.42 + sin(a) * 0.44, z), Vector3(0.24, 0.16, 0.10), "logs_old", "planks_old")
				k.box(Vector3(1.38, 0.42, z * 0.7), Vector3(1.05, 0.09, 0.09), "logs_old")
		"campfire":                      # stones in a ring and logs leaning on each other. It stays when they go
			for i: int in 9:
				var a: float = TAU * i / 9.0
				k.box(Vector3(cos(a) * r, 0, sin(a) * r), Vector3(0.24, 0.16 + 0.05 * (i % 2), 0.2), "stone_dark")
			for a: float in [0.3, 1.4, 2.5]:
				k.at(Vector3(0, 0.1, 0), rad_to_deg(a)).box(Vector3.ZERO, Vector3(r * 1.5, 0.13, 0.14), "logs_old").at(Vector3.ZERO)
		"trapdoor":                      # a low frame in the ground, its two leaves shut, and a bar across
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(s * 0.95, 0, 0), Vector3(0.22, 0.30, 1.5), "stone_dark", "wall_top").box(Vector3(0, 0, s * 0.72), Vector3(2.1, 0.26, 0.2), "stone_dark", "wall_top")
				k.box(Vector3(s * 0.42, 0.16, 0), Vector3(0.80, 0.10, 1.24), "planks_old").box(Vector3(s * 0.42, 0.25, 0.34), Vector3(0.74, 0.03, 0.10), "iron")
			k.box(Vector3(0, 0.27, -0.08), Vector3(1.9, 0.14, 0.17), "logs")
			k.box(Vector3(-0.62, 0.26, -0.08), Vector3(0.10, 0.22, 0.26), "iron").box(Vector3(0.62, 0.26, -0.08), Vector3(0.10, 0.22, 0.26), "iron")
		"fence":                         # stakes on the side the trees are, a gap left and right
			for i: int in 13:
				var a: float = PI + PI * (i - 0.5) / 12.0
				k._turn = Transform3D(Basis(Vector3(0, 1, 0), -a) * Basis(Vector3(0, 0, 1), -0.22), Vector3(cos(a) * r, 0, sin(a) * r * 0.9))
				k.drum(Vector3.ZERO, 0.09, 0.08, 0.95 + 0.12 * (i % 3), "logs", "", 5).drum(Vector3(0, 0.95 + 0.12 * (i % 3), 0), 0.08, 0.0, 0.26, "planks", "", 5)
			k.at(Vector3.ZERO)
		"cairn":                         # stones somebody piled up, and a stick with a rag on it so that it is found again
			for i: int in 7:
				var a: float = TAU * i / 7.0
				k.at(Vector3.ZERO, rad_to_deg(a)).box(Vector3(0, 0, r), Vector3(0.42, 0.20 + 0.06 * (i % 3), 0.34), "stone_dark", "wall_top")
			for i: int in 4:
				k.at(Vector3.ZERO, 25.0 + 90.0 * i).box(Vector3(0, 0.20, r * 0.48), Vector3(0.38, 0.24, 0.32), "stone_dark", "wall_top")
			k.at(Vector3.ZERO, 20.0).box(Vector3(0, 0.40, 0), Vector3(0.44, 0.22, 0.36), "stone_dark", "wall_top").at(Vector3.ZERO)
			k.drum(Vector3(0.08, 0.3, -0.12), 0.04, 0.03, 1.15, "logs_old", "", 5)
			k.box(Vector3(0.25, 1.10, -0.12), Vector3(0.34, 0.24, 0.03), "linen")
		"kettle":                        # three poles and what hangs from them
			for a: float in [0.5, 2.6, 4.7]:
				k._turn = Transform3D(Basis(Vector3(0, 1, 0), -a) * Basis(Vector3(0, 0, 1), 0.38), Vector3(cos(a) * 0.72, 0, sin(a) * 0.72))
				k.drum(Vector3.ZERO, 0.05, 0.04, 1.9, "logs_old", "", 5)
			k.at(Vector3.ZERO)
			k.box(Vector3(0, 1.02, 0), Vector3(0.03, 0.72, 0.03), "iron").drum(Vector3(0, 0.66, 0), 0.20, 0.27, 0.34, "iron", "", 9)
		"tins":                          # a line between two sticks with things on it that make a noise
			for s: float in [-1.0, 1.0]:
				k.drum(Vector3(s * r, 0, 0), 0.06, 0.05, 1.1, "logs_old", "", 5)
			k.box(Vector3(0, 0.92, 0), Vector3(r * 2.0, 0.025, 0.025), "linen")
			for i: int in 5:
				k.drum(Vector3((i - 2) * r * 0.36, 0.70, 0), 0.07, 0.07, 0.17, "iron", "", 7)
		"house":                         # one room, the door open, half of the roof gone
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(s * 1.5, 0, 0), Vector3(0.22, 1.7, 2.2), "planks_old", "logs_old").box(Vector3(s * 1.0, 0, 1.1), Vector3(1.0, 1.7, 0.2), "planks_old", "logs_old")
				k.drum(Vector3(s * 1.5, 0, 1.1), 0.16, 0.14, 2.0, "logs", "", 6).drum(Vector3(s * 1.5, 0, -1.1), 0.16, 0.14, 2.0, "logs", "", 6)
			k.box(Vector3(0, 0, -1.1), Vector3(3.0, 1.7, 0.2), "planks_old", "logs_old").box(Vector3(0, 1.45, 1.1), Vector3(1.0, 0.25, 0.24), "logs")
			k.at(Vector3.ZERO, 90).tent(Vector3(0, 1.7, -0.75), 2.7, 1.7, 1.2, "logs_old").at(Vector3.ZERO)
			for x: float in [0.35, 0.95, 1.5]:
				k.box(Vector3(x, 1.75, 0), Vector3(0.12, 0.12, 2.3), "logs_old")
		"post":                          # boards on two posts, cut all over
			for s: float in [-0.55, 0.55]:
				k.drum(Vector3(s, 0, 0), 0.10, 0.08, 1.5, "logs_old", "", 6)
			for i: int in 3:
				k.box(Vector3(0.03 * (i - 1), 0.5 + i * 0.32, 0.08), Vector3(1.4, 0.28, 0.07), "planks" if i % 2 == 0 else "planks_old")
				for n: int in 5:
					k.box(Vector3(-0.5 + n * 0.24, 0.57 + i * 0.32, 0.125), Vector3(0.12, 0.04, 0.02), "logs_old")
		"box":                           # a chest with its lid thrown back and a paper on top
			k.box(Vector3.ZERO, Vector3(0.95, 0.48, 0.6), "planks", "planks_old").box(Vector3(0, 0.44, -0.36), Vector3(0.95, 0.55, 0.1), "planks_old")
			for x: float in [-0.36, 0.36]:
				k.box(Vector3(x, 0, 0.02), Vector3(0.09, 0.5, 0.62), "iron")
			k.box(Vector3(0.05, 0.48, 0.05), Vector3(0.42, 0.04, 0.34), "linen")
		"bed":                           # a bedroll somebody got out of
			k.box(Vector3.ZERO, Vector3(1.7, 0.10, 0.75), "linen").box(Vector3(-0.68, 0.1, 0), Vector3(0.32, 0.14, 0.6), "carpet").box(Vector3(0.4, 0.1, 0.18), Vector3(0.75, 0.09, 0.5), "carpet")
			k.box(Vector3(0.1, 0.02, 0.62), Vector3(1.2, 0.05, 0.06), "logs_old")
		"cairn":
			k.drum(Vector3.ZERO, 0.85, 0.62, 0.35, "stone_dark", "", 8).drum(Vector3(0.05, 0.35, 0), 0.60, 0.40, 0.34, "stone_dark", "wall_top", 7).drum(Vector3(0, 0.69, 0), 0.36, 0.18, 0.34, "stone_dark", "wall_top", 6)
			k.drum(Vector3(0, 1.0, 0), 0.05, 0.04, 0.75, "logs_old", "", 5).box(Vector3(0, 1.55, 0), Vector3(0.75, 0.06, 0.06), "logs_old")
			for x: float in [-0.3, 0.0, 0.3]:
				k.drum(Vector3(x, 1.34, 0.02), 0.09, 0.05, 0.16, "gold", "", 7)
		"altar":
			k.box(Vector3.ZERO, Vector3(r * 2.4, 0.22, r * 1.8), "stone_dark", "wall_top").box(Vector3(0, 0.22, 0), Vector3(r * 1.7, 0.75, r * 1.0), "stone_dark", "carpet")
			for x: float in [-r * 0.6, r * 0.6]:
				k.drum(Vector3(x, 0.97, 0), 0.07, 0.07, 0.28, "bone", "gold", 6, 0.6)
			k.box(Vector3(0, 0.97, 0), Vector3(0.36, 0.3, 0.34), "bone")
		"bell":
			for s: float in [-0.7, 0.7]:
				k.drum(Vector3(s, 0, 0), 0.13, 0.10, 2.3, "logs", "", 6)
			k.box(Vector3(0, 2.2, 0), Vector3(1.8, 0.16, 0.18), "logs")
			k.drum(Vector3(0, 1.25, 0), 0.46, 0.30, 0.6, "gold", "", 9).drum(Vector3(0, 1.85, 0), 0.30, 0.10, 0.28, "gold", "", 9)
		"crate":
			k.box(Vector3.ZERO, Vector3(0.9, 0.8, 0.8), "planks", "planks_old")
			for x: float in [-0.4, 0.4]:
				k.box(Vector3(x, 0, 0.02), Vector3(0.12, 0.83, 0.84), "iron")
			k.box(Vector3(0, 0.3, 0.41), Vector3(0.26, 0.26, 0.03), "gold", "", 0.6)
		_:
			k.box(Vector3.ZERO, Vector3(r * 2.0, 1.0, r * 1.4), "planks", "planks_old")
