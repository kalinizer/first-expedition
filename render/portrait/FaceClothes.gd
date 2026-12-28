class_name FaceClothes extends RefCounted
## What shows of somebody's clothes in a portrait: the same outfit their figure wears in the world.


static func draw(s: FaceSketch, body: String) -> void:
	var g: Dictionary = s.g
	var kind: String = body.trim_prefix("body_").trim_suffix("_slim")
	if s.star >= 4:
		_cape(s)
	_coat(s, kind)
	if kind == "mail":
		_rings(s)
	if g["strap"] or kind == "leather":
		var belt: Color = Color("5a3828")
		s.shape([[-146, 262, 1], [-122, 250, 1], [150, 424, 1], [122, 436, 1]], FaceSketch.flat(belt), [[[[-146, 268], [-136, 262], [146, 440], [100, 444]], belt.darkened(0.45)]], 2.0)
		s.disc(s.at(-52, 312), 7.0, 7.0, s.steel[1])
	if kind == "plate":
		_breast(s)
		_shoulder(s, -1.0, 1.0)
		_shoulder(s, 1.0, 0.85)
	elif kind == "mail" or (s.star >= 3 and kind != "robe"):
		_shoulder(s, -1.0, 0.95)
	match "wrap" if kind == "robe" and g["wear"] == "open" else str(g["wear"]):
		"collar":
			_collar(s)
		"scarf":
			_scarf(s)
		"wrap":
			_wrap(s)
		_:
			_open(s)


static func _coat(s: FaceSketch, kind: String) -> void:
	var c: Array[Color] = s.coat
	s.shape([[-108, 232, 1], [-190, 256], [-238, 322], [-258, 470, 1], [258, 470, 1], [240, 318], [192, 252], [110, 230, 1]], s.fall(c[1], c[1].lerp(c[0], 0.6), -120, 240, 200, 400),
		[[[[40, 240], [210, 236], [270, 470], [80, 470], [34, 340]], Color(c[0], 0.85)], [[[-250, 340], [-190, 300], [-176, 470], [-260, 470]], Color(c[0], 0.75)], [[[-150, 262], [-186, 280], [-204, 330], [-168, 302]], Color(c[2], 0.75)]])
	if kind == "robe":
		for x: float in [-120.0, -70.0, 90.0, 150.0]:
			s.stroke([[x * 0.7, 290], [x * 0.95, 360], [x * 1.05, 460]], 5.0, Color(c[0], 0.8), 0.1, 0.8, 0.8, true)
	var under: Color = Color("c8bca4").lerp(c[2], 0.35)
	s.shape([[-46, 232, 1], [-26, 300], [6, 380, 1], [34, 300], [52, 230, 1]], FaceSketch.flat(under), [[[[4, 250], [60, 230], [40, 320], [6, 380], [-20, 310]], Color(under.darkened(0.45), 0.8)]], 2.0)
	s.shape([[-54, 230, 1], [-98, 250], [-84, 340], [-14, 470, 1], [12, 470, 1], [4, 372]], FaceSketch.flat(c[1].lerp(c[2], 0.22)), [[[[-34, 270], [8, 370], [12, 470], [-14, 470], [-46, 330]], Color(c[0], 0.8)]], 2.4)
	s.shape([[60, 228, 1], [104, 248], [92, 336], [34, 470, 1], [12, 470, 1], [6, 372]], FaceSketch.flat(c[1].lerp(c[0], 0.45)), [], 2.4)


static func _rings(s: FaceSketch) -> void:
	for row: int in 5:
		for i: int in 11:
			var x: float = -78.0 + i * 16.0 + (8.0 if row % 2 == 1 else 0.0)
			var y: float = 262.0 + row * 13.0
			if absf(x - 4.0) < 90.0 - row * 8.0:
				s.stroke([[x - 7, y], [x, y + 8], [x + 7, y]], 3.2, s.steel[1].lerp(s.steel[0], clampf((x + 40.0) / 140.0, 0.1, 0.9)), 0.5, 0.5, 0.5, i % 2 == 0)


static func _breast(s: FaceSketch) -> void:
	var m: Array[Color] = s.steel
	s.shape([[-130, 262, 1], [-70, 288], [2, 298], [74, 286], [132, 258, 1], [150, 340], [140, 470, 1], [-140, 470, 1], [-150, 344]], s.fall(m[1].lightened(0.08), m[0], -110, 280, 150, 420),
		[[[[24, 290], [150, 250], [170, 470], [60, 470], [30, 400]], Color(m[0], 0.75)], [[[-104, 300], [-70, 306], [-82, 400], [-108, 380]], Color(m[2], 0.8)]], 2.8)
	s.pencil([[4, 300], [10, 380], [6, 468]], 2.4)


static func _shoulder(s: FaceSketch, side: float, size: float) -> void:
	var m: Array[Color] = s.steel
	var gold: Color = Color("b48c50")
	for i: int in 3:
		var down: float = [84.0, 46.0, 0.0][i]
		var k: float = [0.80, 0.92, 1.06][i] * size
		var o: Callable = func(x: float, y: float) -> Array: return [side * (190.0 - x * k), 306.0 + down * size + y * k]
		s.shape([o.call(-84, 34) + [1], o.call(-78, -22), o.call(-40, -62), o.call(10, -66), o.call(56, -40), o.call(76, 14) + [1], o.call(40, 34), o.call(-20, 46)],
			FaceSketch.flat(m[1].lerp(m[0], 0.5 if side > 0.0 else 0.0)), [[[o.call(20, -70), o.call(90, -50), o.call(90, 50), o.call(20, 60), o.call(44, 10)] if side < 0.0 else [o.call(-90, -70), o.call(4, -70), o.call(-14, 0), o.call(6, 60), o.call(-90, 60)], Color(m[0], 0.85)],
			[[o.call(-60, -22), o.call(-36, -48), o.call(-8, -52), o.call(-20, -34), o.call(-44, -8)], Color(m[2], 0.85 if side < 0.0 else 0.35)]], 2.8)
		if i == 2 and s.star >= 2:
			s.stroke([o.call(-80, 27), o.call(-20, 39), o.call(38, 27), o.call(72, 8)], 5.0, gold, 0.6, 0.6)


static func _collar(s: FaceSketch) -> void:
	var c: Array[Color] = s.coat
	s.shape([[-58, 160, 1], [-90, 200], [-100, 266, 1], [-20, 306, 1], [-30, 244], [-46, 200]], FaceSketch.flat(c[1]), [[[[-46, 200], [-20, 250], [-16, 306], [-46, 296], [-58, 230]], Color(c[0], 0.85)], [[[-66, 178], [-86, 206], [-92, 246], [-80, 212]], Color(c[2], 0.7)]])
	s.shape([[58, 156, 1], [96, 196], [108, 262, 1], [26, 306, 1], [36, 242], [50, 196]], FaceSketch.flat(c[1].lerp(c[0], 0.4)), [[[[80, 170], [110, 206], [112, 266], [60, 294]], Color(c[0], 0.8)]])
	s.disc(s.at(-64, 262), 5.0, 5.0, Color("c8a058"))


static func _open(s: FaceSketch) -> void:
	s.stroke([[-56, 236], [-24, 250], [-6, 246]], 3.6, Color(s.skin_deep, 0.7), 0.0, 0.3, 0.6, true)      # collarbones
	s.stroke([[58, 234], [32, 250], [18, 246]], 3.6, Color(s.skin_deep, 0.7), 0.0, 0.3, 0.6, true)
	s.stroke([[-50, 226], [-28, 280], [4, 318], [30, 282], [52, 224]], 2.6, Color("4a3628"), 0.7, 0.7, 0.5, true)
	s.disc(s.at(4, 322), 6.5, 8.0, s.scarf[1])


static func _scarf(s: FaceSketch) -> void:
	var c: Array[Color] = s.scarf
	s.shape([[70, 206, 1], [120, 232], [168, 300], [180, 420], [164, 470, 1], [114, 470, 1], [112, 350], [76, 272]], FaceSketch.flat(c[1].lerp(c[0], 0.3)), [[[[120, 232], [176, 300], [190, 470], [150, 470], [140, 320]], Color(c[0], 0.85)]])
	s.shape([[-92, 176], [-116, 214], [-98, 256], [-30, 286], [44, 280], [104, 244], [108, 204], [82, 172], [40, 206], [-40, 208]], FaceSketch.flat(c[1]),
		[[[[-100, 250], [-60, 240], [10, 262], [70, 240], [112, 200], [112, 290], [-100, 300]], Color(c[0], 0.85)], [[[-46, 206], [0, 220], [50, 206], [90, 176], [110, 196], [60, 232], [0, 240], [-50, 226]], Color(c[0], 0.75)], [[[-98, 204], [-84, 190], [-60, 212], [-40, 226], [-70, 226]], Color(c[2], 0.8)]], 3.0)
	for q: Array in [[[-100, 226], [-50, 246], [20, 252], [84, 222]], [[-90, 196], [-50, 222], [0, 234], [46, 226]], [[20, 262], [66, 246], [98, 222]]]:
		s.stroke(q, 2.6, c[0].darkened(0.4), 0.0, 0.1, 0.4, true)


static func _wrap(s: FaceSketch) -> void:
	var c: Color = s.coat[0].lerp(s.coat[1], 0.45)
	s.shape([[-54, 170, 1], [-114, 178], [-152, 234], [-108, 276], [0, 300], [108, 274], [154, 228], [112, 172], [56, 166, 1], [40, 214], [0, 236], [-38, 214]], FaceSketch.flat(c),
		[[[[-60, 240], [0, 262], [80, 240], [160, 200], [160, 270], [0, 310], [-120, 280]], Color(s.coat[0].darkened(0.4), 0.85)], [[[-54, 170], [-38, 214], [0, 236], [40, 214], [56, 166], [74, 200], [20, 252], [-60, 232]], Color(s.coat[0].darkened(0.45), 0.9)], [[[-114, 190], [-140, 228], [-114, 234], [-96, 202]], Color(s.coat[2], 0.45)]], 2.8)


static func _cape(s: FaceSketch) -> void:
	var c: Array[Color] = s.scarf
	s.shape([[-130, 222, 1], [-226, 262], [-290, 340], [-300, 470, 1], [300, 470, 1], [288, 330], [222, 256], [130, 218, 1]], FaceSketch.flat(c[0].lerp(c[1], 0.35)), [[[[80, 220], [300, 250], [310, 470], [190, 470], [180, 320]], Color(c[0].darkened(0.4), 0.8)]])
	var fur: DeterministicStream = DeterministicStream.derive(int(s.g["seed"]), "FACE", 4)
	if s.star >= 5:
		for i: int in 26:
			var t: float = i / 25.0 * 2.0 - 1.0
			var x: float = t * 212.0
			var y: float = 226.0 + t * t * 58.0
			s.lock([[x, y - 18], [x + 5.0 * signf(t), y + 6], [x + fur.range_f(-8, 8) + 12.0 * t, y + 34]], 32.0, 1.0, 0.0, Color("cfc4b4"), Color("7a6e66"), 0.5, 0.8)
