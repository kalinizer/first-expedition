class_name FaceHair extends RefCounted
## Fourteen ways of wearing hair, each loose enough that two people with the same cut do not match.


## The top of the skull at x.
static func top(x: float) -> float:
	return -58.0 - 148.0 * sqrt(maxf(0.0, 1.0 - pow(x / 121.0, 2)))


static func back(s: FaceSketch) -> void:
	var g: Dictionary = s.g
	var rng: DeterministicStream = DeterministicStream.derive(int(g["seed"]), "FACE", 2)
	var long: float = g["length"]
	var side: float = 1.0 if float(g["part"]) < 0.0 else -1.0
	match str(g["head"]):
		"long":
			_mane(s, rng, 180.0 + 120.0 * long, 0.45, 12)
		"bob":
			_mane(s, rng, 62.0 + 60.0 * long, 0.42, 12)
		"spiky":
			_mane(s, rng, 30.0 + 70.0 * long, 0.95, 10)
		"beard":
			_mane(s, rng, 40.0 + 60.0 * long, 0.25, 8)
		"pony":
			for i: int in 6:
				s.lock([[side * 40.0, -170], [side * (116.0 + i * 6.0), -194 + i * 9.0], [side * (164.0 + i * 5.0 - 20.0 * g["wave"]), -110 + i * 14.0], [side * (150.0 + i * 7.0 + 24.0 * g["wave"]), 10.0 + 90.0 * long + i * 14.0]], 44.0, side, 0.42 if i > 3 else 0.0,
					s.hair_dark.lerp(s.hair, 0.5), s.hair_deep, 0.12, 0.9)
		"topknot":
			for i: int in 5:
				var t: float = i / 4.0 * 2.0 - 1.0
				s.lock([[t * 14.0, -196], [t * 34.0, -236], [t * 62.0 + side * 14.0, -258 + absf(t) * 18.0], [t * 84.0 + side * 34.0, -228 + absf(t) * 30.0]], 30.0, 1.0, 0.5, s.hair, s.hair_dark, 0.4)
		"bun":
			var x: float = side * (58.0 + 20.0 * long)
			var y: float = -196.0 + 26.0 * long
			s.shape([[x - 44, y], [x - 30, y - 38], [x + 4, y - 48], [x + 38, y - 30], [x + 46, y + 4], [x + 24, y + 36], [x - 22, y + 36]], s.fall(s.hair, s.hair_dark, x - 40, y - 40, x + 40, y + 30))
			for i: int in 4:
				s.lock([[x - 38 + i * 6.0, y + 14 - i * 4.0], [x - 20 + i * 8.0, y - 32 + i * 7.0], [x + 14 + i * 6.0, y - 34 + i * 12.0], [x + 36, y + 6 + i * 7.0]], 17.0, 1.0, 0.45)
		"braid":
			_mane(s, rng, 40.0, 0.1, 6)
		"curly":
			s.shape([[0, -216], [-70, -200], [-128, -150], [-158, -70], [-156, 10], [-120, 60 + 40 * long], [-60, 70], [60, 70], [122, 58 + 40 * long], [156, 6], [156, -74], [126, -150], [70, -200]], FaceSketch.flat(s.hair_deep), [], 0.0)
			_curls(s, rng, 44, true)
		"hood":
			s.shape([[-10, -236], [-92, -214], [-150, -140], [-166, -20], [-158, 90], [-176, 190], [-120, 250], [120, 250], [172, 186], [152, 90], [160, -20], [140, -142], [76, -216]], FaceSketch.flat(s.coat[0].darkened(0.35)), [], 2.6)


static func _mane(s: FaceSketch, rng: DeterministicStream, end: float, spread: float, count: int) -> void:
	var w: float = 110.0 + 34.0 * spread
	var low: float = maxf(56.0, end)
	s.shape([[-10, -198], [-102, -160], [-w, -50], [-w - 4, low * 0.5], [-w + 18, low - 24], [-50, low - 10], [50, low - 14], [w - 24, low - 28], [w - 8, low * 0.5], [w - 10, -50], [92, -156]], FaceSketch.flat(s.hair_deep), [], 0.0)
	for i: int in count:
		var side: float = -1.0 if i % 2 == 1 else 1.0
		var k: float = float(i / 2) / (count / 2.0 - 0.99)
		var x: float = side * (110.0 - k * 68.0)
		var x2: float = side * (w + 18.0 * spread - k * 74.0) + rng.range_f(-9, 9)
		var y: float = -60.0 + k * 90.0
		var wave: float = (6.0 + 30.0 * float(s.g["wave"])) * (1.0 if i % 4 < 2 else -1.0)
		s.lock([[x, y], [x * 0.6 + x2 * 0.4 + wave, y + (end - y) * 0.36], [x * 0.3 + x2 * 0.7 - wave * 0.8, y + (end - y) * 0.72], [x2 + wave * 0.5, end + rng.range_f(-26, 34)]], 46.0 - 10.0 * k, side, 0.0,
			s.hair_dark.lerp(s.hair_deep, 0.25), s.hair_deep, 0.12, 0.9)


static func front(s: FaceSketch) -> void:
	var g: Dictionary = s.g
	var rng: DeterministicStream = DeterministicStream.derive(int(g["seed"]), "FACE", 3)
	var side: float = 1.0 if float(g["part"]) < 0.0 else -1.0
	match str(g["head"]):
		"bald":
			_scalp(s)
		"curly":
			_curls(s, rng, 40, false)
		"pony", "bun", "topknot":
			_pulled(s, rng, side)
		"undercut":
			_shaved(s)
			var tuft: float = 14.0 + 22.0 * float(g["thick"])
			s.shape([[-side * 78.0, -140, 1], [-side * 66.0, -176 - tuft * 0.5], [-side * 20.0, -204 - tuft], [side * 40.0, -200 - tuft * 0.8], [side * 96.0, -164 - tuft * 0.2], [side * 114.0, -110, 1], [side * 70.0, -122], [side * 10.0, -134], [-side * 40.0, -130]], s.fall(s.hair, s.hair_dark, 0, -210, 0, -110), [], 2.4)
			for i: int in 13:
				var t: float = i / 12.0
				var x: float = lerpf(-74.0, 66.0, t)
				var over: float = lerpf(34.0, 52.0, rng.randf01())
				s.lock([[side * x, -134.0 + rng.range_f(-6, 4)], [side * (x + 4.0), top(x) - tuft * 0.55], [side * (x + over * 0.6), top(x + over * 0.5) - tuft * 0.75], [side * minf(x + over * 1.2, 116.0), lerpf(-150.0, -96.0, t) + rng.range_f(-6, 6)], [side * minf(x + over * 1.35, 118.0), lerpf(-118.0, -30.0 + 60.0 * float(g["length"]), t * t)]], 27.0 + rng.range_f(-5, 7), side, 0.36, s.hair, s.hair_dark, 0.4)
		"hood":
			_cut(s, rng, 20.0, 0.75, 7)
			var c: Color = s.coat[1]
			var rim: Array = [[-6, -238, 1], [-96, -212], [-152, -132], [-164, -10], [-146, 100], [-118, 190, 1], [-104, 150], [-118, 60], [-126, -30], [-116, -112], [-72, -172], [2, -194], [74, -172], [114, -112], [122, -30], [112, 60], [98, 150], [112, 190, 1], [140, 96], [158, -12], [146, -134], [86, -214]]
			s.shape(rim, s.fall(c, s.coat[0], -120, -160, 150, 100), [[[[60, -230], [170, -140], [170, 200], [100, 200], [118, 0], [104, -130]], Color(s.coat[0], 0.8)], [[[-140, -130], [-100, -196], [-60, -214], [-96, -166], [-130, -90]], Color(s.coat[2], 0.55)]], 2.8)
			s.pencil([[-142, -100], [-150, 0], [-134, 110]], 2.0)
			s.pencil([[132, -100], [142, 0], [126, 110]], 2.0)
		"spiky":
			_spikes(s, rng)
			_cut(s, rng, 50.0 + 40.0 * float(g["length"]), 1.0, 11)
		"bandana":
			_cut(s, rng, 0.0, 0.8, 11)
			var red: Color = s.scarf[1]
			s.shape([[-113, -58, 1], [-108, -112], [-60, -136], [8, -146], [70, -134], [110, -108], [114, -56, 1], [68, -84], [8, -94], [-58, -84]], s.fall(red, s.scarf[0], -90, -100, 110, -70), [[[[-100, -80], [-60, -122], [0, -132], [-10, -118], [-66, -104]], Color(s.scarf[2], 0.5)]], 2.4)
			s.pencil([[-104, -80], [-40, -108], [40, -112], [108, -78]], 1.8)
			for i: int in 2:
				s.lock([[side * 108.0, -82], [side * (134.0 + i * 8.0), -74 + i * 12.0], [side * (150.0 + i * 4.0), -30 + i * 26.0], [side * (140.0 + i * 16.0), 14 + i * 22.0]], 22.0, side, 0.0, red, s.scarf[0], 0.4)
		"bob":
			_cut(s, rng, 96.0 + 36.0 * float(g["length"]), 0.95, 11)
		"long":
			_cut(s, rng, 120.0 + 30.0 * float(g["length"]), 0.9, 11)
		"braid":
			_cut(s, rng, 40.0, 0.85, 10)
			for i: int in 8:
				var y: float = 60.0 + i * 27.0
				var x: float = side * (104.0 - i * 3.0 - 10.0 * sin(i * 0.5))
				var w: float = 22.0 - i * 0.8
				for k: float in [-1.0, 1.0]:
					s.shape([[x + k * 3.0, y + 22, 1], [x + k * w, y + 6], [x + k * w * 0.8, y - 14], [x - k * 4.0, y - 18, 1], [x - k * 6.0, y + 2]], s.fall(s.hair if k < 0.0 else s.hair.lerp(s.hair_dark, 0.45), s.hair_dark, x - 16, y - 20, x + 16, y + 20), [], 1.8)
			s.shape([[side * 78.0 - 9, 268], [side * 78.0 + 9, 268], [side * 78.0 + 8, 282], [side * 78.0 - 8, 282]], FaceSketch.flat(s.scarf[1]), [], 1.6)
		_:
			_cut(s, rng, -28.0 + 40.0 * float(g["length"]), 0.8, 11)


static func _scalp(s: FaceSketch) -> void:
	s.shape([[-100, -44, 1], [-105, -104], [-84, -152], [-40, -184], [8, -191], [58, -180], [92, -146], [103, -98], [96, -44, 1], [60, -86], [-50, -86]], s.fall(s.skin, s.skin_dark, -90, -100, 104, -70), [], 0.0)
	s.pencil([[-100, -30], [-105, -104], [-84, -152], [-40, -184], [8, -191], [58, -180], [92, -146], [103, -98], [95, -24]], 3.0, 0.3, 0.3)
	s.glow(-34, -138, 42, 22, s.skin_lit, 0.7)
	s.glow(-98, -40, 16, 44, s.hair_deep, 0.35)


## Close-cropped sides, for an undercut.
static func _shaved(s: FaceSketch) -> void:
	s.shape([[-100, -10, 1], [-116, -50], [-114, -110], [-88, -162], [-40, -196], [10, -204], [60, -194], [98, -158], [113, -106], [112, -50], [98, -14, 1], [94, -56], [62, -112], [8, -130], [-50, -112], [-93, -56]], FaceSketch.flat(s.skin_dark.lerp(s.hair_deep, 0.72)), [], 2.4)


## Hair drawn back tight: no fringe, or a strand or two that got away.
static func _pulled(s: FaceSketch, rng: DeterministicStream, side: float) -> void:
	var g: Dictionary = s.g
	var peak: float = -132.0 + 16.0 * float(g["fringe_long"])
	s.shape([[-101, 4, 1], [-118, -44], [-114, -108], [-88, -162], [-40, -196], [10, -204], [60, -194], [98, -158], [113, -106], [112, -44], [99, 0, 1], [95, -50], [80, peak + 28], [30, peak - 6], [4, peak + 8], [-24, peak - 6], [-74, peak + 28], [-95, -50]], s.fall(s.hair, s.hair_dark, -80, -190, 110, -40), [], 2.6)
	var knot: Vector2 = Vector2(side * 48.0, -184.0) if g["head"] != "topknot" else Vector2(0, -198)
	for i: int in rng.shuffled(range(19)):
		var t: float = i / 18.0 * 2.0 - 1.0
		var x: float = t * 97.0
		var y: float = lerpf(peak, -8.0, pow(absf(t), 3.0)) + rng.range_f(-7, 5)
		var bend: float = clampf(lerpf(x, knot.x, 0.5) * 1.12, -106.0, 106.0)
		s.lock([[x, y], [lerpf(x, bend, 0.45) * 1.08, lerpf(y, top(bend), 0.45)], [bend, maxf(top(bend) + 10.0, lerpf(y, knot.y, 0.72))], [knot.x, knot.y]], rng.range_f(15.0, 27.0), 1.0 if t > 0.0 else -1.0, 0.36 + 0.12 * rng.randf01(), s.hair, s.hair_dark, 0.15, 0.85)
	var loose: int = 0 if g["fringe"] in ["open", "blunt"] else 1 if g["fringe"] in ["strand", "side"] else 2
	for i: int in loose:
		var way: float = side if i == 0 else -side
		s.lock([[way * 20.0, peak + 4.0], [way * 70.0, peak + 22.0], [way * (92.0 + 10.0 * float(g["wave"])), -30], [way * 88.0, 30.0 + 60.0 * rng.randf01()]], 15.0, way, 0.4, s.hair, s.hair_dark, 0.2, 0.8)


static func _spikes(s: FaceSketch, rng: DeterministicStream) -> void:
	var sweep: float = (0.35 + 0.45 * float(s.g["wave"])) * (1.0 if float(s.g["part"]) < 0.0 else -1.0)
	for i: int in rng.shuffled(range(13)):
		var a: float = (-1.0 + i / 6.0) * 1.35 + rng.range_f(-0.06, 0.06)
		var long: float = rng.range_f(26.0, 78.0)
		var x: float = 112.0 * sin(a)
		var y: float = -58.0 - 138.0 * cos(a)
		var way: Vector2 = Vector2.UP.rotated(a * 0.95 + sweep)
		s.lock([[x * 0.45, y * 0.45 - 34.0], [x * 0.80, y * 0.84 - 6.0], [x + way.x * long * 0.35, y + way.y * long * 0.45], [x + way.x * long * 1.15, y + way.y * long * 0.86 + 6.0]], rng.range_f(48.0, 74.0), 1.0 if x > 0.0 else -1.0, 0.0 if i % 3 == 0 else 0.5, s.hair, s.hair_dark, 0.75)


static func _curls(s: FaceSketch, rng: DeterministicStream, count: int, behind: bool) -> void:
	if not behind:
		s.shape([[-100, 0, 1], [-124, -44], [-122, -112], [-92, -170], [-42, -206], [10, -214], [64, -204], [102, -168], [121, -108], [118, -44], [98, -4, 1], [90, -60], [50, -92], [6, -98], [-46, -90], [-90, -58]], s.fall(s.hair.lerp(s.hair_dark, 0.4), s.hair_deep, -60, -200, 110, -40), [], 0.0)
	for i: int in count:
		var a: float
		var far: float
		if behind:
			a = lerpf(-2.35, 2.35, float(i) / count) + rng.range_f(-0.08, 0.08)
			far = 1.0 + rng.range_f(0.0, 0.22)
		else:
			a = rng.range_f(-1.5, 1.5)
			far = rng.range_f(0.52, 1.06)
		var x: float = sin(a) * 132.0 * far
		var y: float = -62.0 - cos(a) * 146.0 * far
		if not behind and y > -84.0 and absf(x) < 88.0:
			y = -84.0 - rng.range_f(0.0, 30.0)
		var r: float = rng.range_f(13.0, 21.0)
		var turn: float = rng.range_f(0.0, TAU)
		var pts: Array = []
		for k: int in 5:
			var b: float = turn + k * 1.25
			pts.append([x + cos(b) * r * (1.0 - k * 0.12), y + sin(b) * r * (1.0 - k * 0.12)])
		s.lock(pts, 17.0, 1.0, 0.45 if not behind else 0.0, s.hair if not behind else s.hair_dark, s.hair_dark if not behind else s.hair_deep, 0.35, 0.8)


## Loose hair falling from a parting. ends: how low the sides hang. wide: how much each lock covers.
static func _cut(s: FaceSketch, rng: DeterministicStream, ends: float, wide: float, count: int) -> void:
	var g: Dictionary = s.g
	var part: float = float(g["part"]) * 58.0
	var root: Vector2 = Vector2(part, top(part) + 4.0)
	var way: float = 1.0 if part <= 0.0 else -1.0       # where the heavier half falls
	var short: bool = ends < 24.0
	var cap_low: float = 14.0 if not short else -16.0
	s.shape([[-101, cap_low, 1], [-122, -44], [-118, -108], [-90, -164], [-40, -200], [10, -208], [62, -197], [100, -161], [118, -104], [115, -44], [99, cap_low - 4, 1], [95, -52], [part * 0.3 + 56, -104], [part, -134], [part * 0.3 - 48, -104], [-95, -52]],
		s.fall(s.hair.lerp(s.hair_lit, 0.08), s.hair_dark, -60, -200, 110, -20), [], 2.6)
	var kind: String = g["fringe"]
	var base: float = -70.0 + 62.0 * float(g["fringe_long"])
	var order: Array = range(count)
	order.sort_custom(func(a: int, b: int) -> bool: return absf(a - (count - 1) * 0.5) > absf(b - (count - 1) * 0.5))
	for i: int in order:
		var t: float = -1.0 + 2.0 * i / (count - 1)
		var outer: bool = absf(t) > 0.78
		var x: float = t * 106.0 + rng.range_f(-7, 7)
		var y: float = ends + rng.range_f(-16, 16) if outer else base + pow(absf(t), 3.0) * 46.0 + rng.range_f(-10, 10)
		var fat: float = (38.0 if outer else 46.0) * wide * rng.range_f(0.78, 1.22)
		if not outer:
			match kind:
				"open":                                   # swept back off the forehead
					y = -104.0 + absf(t) * 26.0
					x = lerpf(part, t * 112.0, 0.9)
				"curtain":                               # falls to both sides and leaves the middle bare
					x = signf(x - part) * lerpf(58.0, 100.0, absf(t))
					y = lerpf(-46.0, 24.0, absf(t)) + rng.range_f(-8, 8)
				"side":                                  # one long sweep across
					x += way * 34.0 * (1.0 - absf(t))
					y = -84.0 + (t * way * 0.5 + 0.5) * (56.0 + 40.0 * float(g["fringe_long"])) + rng.range_f(-6, 6)
				"blunt":
					y = -34.0 + rng.range_f(-3, 3) + absf(t) * 8.0
				"choppy":
					y = base + rng.range_f(-30, 34)
				"strand":
					y = 40.0 + 20.0 * float(g["fringe_long"]) if i == count / 2 else -92.0 + absf(t) * 40.0
					fat = 24.0 if i == count / 2 else fat
		var wave: float = (4.0 + 20.0 * float(g["wave"])) * (1.0 if (i % 2 == 1) != (t > 0.0) else -1.0)
		var tall: float = y - root.y
		var x1: float = root.x + (x - root.x) * 0.62
		var x2: float = clampf(x * 1.10 + (8.0 if t > 0.0 else -8.0), -112.0, 112.0)
		s.lock([[root.x, root.y], [x1, maxf(top(x1) + 14.0, root.y + tall * 0.18)], [x2, maxf(top(x2) + 26.0, root.y + tall * 0.52)], [x2 * 0.98 + wave, root.y + tall * 0.80], [x + wave * 0.6, y]], fat, 1.0 if t > part / 100.0 else -1.0)
	for i: int in 4:                                      # stray hairs
		var t: float = rng.range_f(-1, 1)
		t = signf(t) * maxf(absf(t), 0.74)                 # never down the forehead, where one reads as a crack
		var x: float = t * 108.0
		s.lock([[root.x, root.y], [(root.x + x) * 0.5, maxf(top((root.x + x) * 0.5) + 8.0, -176.0)], [x, maxf(top(x) + 18.0, -92.0)], [x * 1.03, (base if absf(t) < 0.7 else ends) + rng.range_f(0, 26)]], 6.0, 1.0, 0.0, s.hair, s.hair_dark, 0.12, 0.6)
