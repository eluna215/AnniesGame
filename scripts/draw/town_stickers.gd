extends RefCounted
## Illustrated keepsakes for the Library, Park and Beach discoveries.

const Art = preload("res://scripts/draw/art.gd")


static func draw_sticker(ci: CanvasItem, id: String, center: Vector2) -> void:
	Art.circ(ci, center.x, center.y, 48, Color.WHITE)
	Art.circ(ci, center.x, center.y, 43, G.TOWN_STICKERS[id].background)
	ci.draw_set_transform(center)
	match id:
		"shadow_show":
			Art.rr(ci, -28, -26, 56, 53, 10, Color("#594068"))
			Art.rr(ci, -24, -22, 48, 45, 7, Color("#ffd481"))
			Art.star(ci, 13, -14, 4, Color("#fff1be"))
			draw_puppets(ci, Vector2(-10, 1), Vector2(12, 7), 21.0)
		"duck_parade":
			Art.ell(ci, 0, 12, 30, 12, Color("#79bcc8"))
			Art.line(ci, -21, 21, -7, 21, Color("#d2f0ee"), 2)
			ci.draw_set_transform(center + Vector2(-14, 13), 0.0, Vector2.ONE * 0.7)
			draw_duck(ci, 0.0, 1.0)
			ci.draw_set_transform(center + Vector2(8, 9), 0.0, Vector2.ONE * 1.12)
			draw_duck(ci, 0.0, 1.0)
		"shell_song":
			Art.ell(ci, 0, 13, 32, 13, Color("#ffe3a5"))
			draw_hermit_crab(ci, Vector2(-7, 2))
			Art.circ(ci, 12, -16, 3.5, Color("#4c829a"))
			Art.line(ci, 15, -16, 15, -29, Color("#4c829a"), 2)
			Art.line(ci, 15, -29, 23, -25, Color("#4c829a"), 2)
	ci.draw_set_transform(Vector2.ZERO)


static func draw_puppets(ci: CanvasItem, bunny: Vector2, bird: Vector2, stage_bottom: float) -> void:
	var shadow := Color("#4b3956")
	Art.line(ci, bunny.x, bunny.y + 3, bunny.x + 5, stage_bottom, shadow, 2)
	Art.circ(ci, bunny.x, bunny.y, 7, shadow)
	Art.ell(ci, bunny.x - 3, bunny.y - 9, 2.5, 7, shadow)
	Art.ell(ci, bunny.x + 3, bunny.y - 10, 2.5, 8, shadow)
	Art.line(ci, bird.x, bird.y + 4, bird.x - 3, stage_bottom, shadow, 2)
	Art.ell(ci, bird.x, bird.y, 9, 5, shadow)
	Art.circ(ci, bird.x - 5, bird.y - 4, 4, shadow)
	Art.polyf(ci, [bird.x - 8, bird.y - 4, bird.x - 13, bird.y - 1, bird.x - 7, bird.y], shadow)


static func draw_duck(ci: CanvasItem, step: float, alpha: float) -> void:
	Art.ell(ci, 0, 2, 15, 3, Color(0.25, 0.19, 0.18, alpha * 0.22))
	var foot := Color(Color("#b86538"), alpha)
	Art.line(ci, -5, -3, -3 + step * 5.0, 1, foot, 2)
	Art.line(ci, 3, -3, 5 - step * 4.0, 1, foot, 2)
	Art.ell(ci, -2, -9, 12, 7, Color(Color("#e4a44e"), alpha))
	Art.ell(ci, -3, -9, 10, 5, Color(Color("#ffda77"), alpha))
	Art.circ(ci, 7, -16, 7, Color(Color("#ffdf85"), alpha))
	Art.rr(ci, 11, -16, 7, 4, 2, Color(Color("#e7864b"), alpha))
	Art.circ(ci, 9, -18, 1.5, Color(Color("#493d44"), alpha))


static func draw_hermit_crab(ci: CanvasItem, at: Vector2) -> void:
	var x := at.x
	var y := at.y
	var coral := Color("#f08068")
	Art.ell(ci, x, y, 17, 12, Color("#a663a5"))
	Art.circ(ci, x - 4, y - 3, 6, Color("#d090c4"))
	Art.ell(ci, x + 9, y + 6, 14, 6, coral)
	for side in [-1, 1]:
		var eye: float = x + 8.0 + side * 4.0
		Art.line(ci, eye, y + 4, eye, y - 3, coral, 3)
		Art.circ(ci, eye, y - 4, 3, Color("#fff4ce"))
		Art.circ(ci, eye + 0.5, y - 4, 1.3, Color("#4b374a"))
	Art.line(ci, x + 19, y + 5, x + 25, y, coral, 3)
	Art.circ(ci, x + 25, y - 2, 5, coral)
