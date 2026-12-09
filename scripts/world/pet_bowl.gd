extends RefCounted

const Art = preload("res://scripts/draw/art.gd")


static func fill_button(center: Vector2) -> Rect2:
	return Rect2(center + Vector2(-54.0, -88.0), Vector2(108.0, 44.0))


static func hit(point: Vector2, center: Vector2, empty: bool) -> bool:
	var bowl := Rect2(center - Vector2(33.0, 18.0), Vector2(66.0, 36.0))
	return bowl.has_point(point) or (empty and fill_button(center).has_point(point))


static func draw(ci: CanvasItem, center: Vector2, filled: bool, show_button: bool, water := false) -> void:
	var x := center.x
	var y := center.y
	Art.ell(ci, x, y + 11.0, 29.0, 7.0, Color(0.28, 0.20, 0.24, 0.2))
	Art.rr(ci, x - 25.0, y - 5.0, 50.0, 19.0, 9.0, Color("#398ba3") if water else Color("#8464bb"))
	Art.ell(ci, x, y - 6.0, 30.0, 12.0, Color("#b5eff5") if water else Color("#d8c6ff"))
	Art.ell(ci, x, y - 6.0, 23.0, 7.0, Color("#2d657d") if water else Color("#694c9a"))
	if filled and water:
		Art.ell(ci, x, y - 7.0, 21.0, 6.0, Color("#6ddcf2"))
		Art.ell(ci, x - 7.0, y - 9.0, 8.0, 1.5, Color("#e4fbff"))
	elif filled:
		Art.ell(ci, x, y - 7.0, 20.0, 6.0, Color("#ab613b"))
		for offset in [Vector2(-14, -7), Vector2(-7, -10), Vector2(0, -7), Vector2(7, -10), Vector2(14, -7)]:
			Art.circ(ci, x + offset.x, y + offset.y, 3.0, Color("#e1a66b"))
	if show_button:
		var rect := fill_button(center)
		Art.button(ci, {"x": rect.position.x, "y": rect.position.y, "w": rect.size.x, "h": rect.size.y},
			Color("#d9f5fb") if water else Color("#eee4ff"), "Fill water" if water else "Fill bowl", 16)
