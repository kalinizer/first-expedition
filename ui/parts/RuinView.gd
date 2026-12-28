class_name RuinView extends Control
## A cut through the ground above a ruin. The earth comes away from the top as the dig goes on.

var site: String = ""
var part: float = 0.0
var opened: bool = false


static func make(id: String, progress: float, is_open: bool) -> RuinView:
	var v: RuinView = RuinView.new()
	v.site = id
	v.part = 1.0 if is_open else progress
	v.opened = is_open
	v.custom_minimum_size.y = 74
	v.clip_contents = true
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _draw() -> void:
	var w: float = size.x
	var c: float = floorf(w / 2.0)
	draw_rect(Rect2(0, 0, w, 74), Color("0a0d12"))
	var stone: Color = Color("4d5866") if opened else Color("333c48")
	var glow: Color = {"bloodline_altar": UiKit.RED, "lost_forge": UiKit.GOLD, "stasis_crypt": UiKit.CYAN}[site]
	var lit: float = 1.0 if opened else 0.25 + part * 0.4
	draw_rect(Rect2(c - 62, 68, 124, 6), stone.darkened(0.3))
	match site:
		"bloodline_altar":
			for i: int in 3:
				draw_rect(Rect2(c - 40 + i * 8, 62 - i * 6, 80 - i * 16, 6), stone.lightened(i * 0.05))
			for side: float in [-1.0, 1.0]:
				draw_rect(Rect2(c + side * 48 - 5, 22, 10, 46), stone)
				draw_rect(Rect2(c + side * 48 - 7, 18, 14, 5), stone.lightened(0.12))
			draw_circle(Vector2(c, 36), 7, Color(glow, lit))
			draw_circle(Vector2(c, 36), 13, Color(glow, lit * 0.22))
		"lost_forge":
			draw_rect(Rect2(c - 34, 30, 68, 38), stone)
			draw_rect(Rect2(c + 8, 4, 16, 28), stone.lightened(0.06))
			draw_rect(Rect2(c - 18, 44, 36, 24), Color("0a0d12"))
			draw_rect(Rect2(c - 15, 56, 30, 12), Color(glow, lit))
			draw_rect(Rect2(c - 22, 40, 44, 4), stone.lightened(0.15))
			for i: int in 3:
				draw_rect(Rect2(c - 60 + i * 7, 48, 5, 16), stone.lightened(0.08 * i))
		"stasis_crypt":
			for i: int in 2:
				var x: float = c - 40 + i * 48
				draw_rect(Rect2(x, 18, 32, 50), stone)
				draw_rect(Rect2(x + 4, 24, 24, 38), Color(glow, lit * 0.45))
				draw_rect(Rect2(x + 12, 30, 8, 8), Color(glow.lightened(0.5), lit * 0.7))
				draw_rect(Rect2(x + 9, 40, 14, 20), Color(glow.lightened(0.5), lit * 0.5))
	if part < 1.0:
		var top: float = 74.0 * part
		for x: int in range(0, int(w), 6):
			var rough: float = 4.0 * sin(x * 0.31) + 3.0 * sin(x * 0.13 + 1.0)
			var y: float = clampf(top + rough * minf(1.0, part * 8.0), 0.0, 74.0)
			draw_rect(Rect2(x, y, 6, 74 - y), Color("4a3626"))
			for band: int in 3:                 # layers of soil, darker with depth
				var by: float = 24.0 + band * 17.0 + 4.0 * sin(x * 0.045 + band)
				if by > y:
					draw_rect(Rect2(x, by, 6, 74 - by), Color(0, 0, 0, 0.16))
			var seam: float = 63.0 + 3.0 * sin(x * 0.06)
			if seam > y and absf(x - c) < 46.0:
				draw_rect(Rect2(x, seam, 6, 2), Color(glow, 0.5 * (1.0 - absf(x - c) / 46.0)))
			draw_rect(Rect2(x, y, 6, 3), Color("6f5236") if part > 0.0 else Color("3f5a30"))
			if (x / 6) % 5 == 2 and y < 60:
				draw_rect(Rect2(x, y + 9 + (x * 7) % 26, 5, 4), Color("5f6670"))
