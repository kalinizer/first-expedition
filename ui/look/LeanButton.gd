class_name LeanButton extends Button
## A leaning panel to press. Its corners lie over its neighbours, and a finger there means the neighbour.


func _has_point(p: Vector2) -> bool:
	var s: float = PageGround.lean_of(size)
	var left: float = s * (1.0 - p.y / maxf(size.y, 1.0))
	return p.y >= 0.0 and p.y <= size.y and p.x >= left and p.x <= left + size.x - s
