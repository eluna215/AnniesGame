extends RefCounted
## Side-view traffic and race karts.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")


## A racing kart with its driver, wheels on (x, y), driving right.
static func kart(ci: CanvasItem, driver: Dictionary, x: float, y: float, col: Color, t: float) -> void:
	Art.ell(ci, x, y + 2, 62, 7, Color(0, 0, 0, 0.2))
	Characters.draw_char(ci, driver, Art.xf(x - 12, y - 14, 0.5), {"hat": "helmet"})
	Art.rr(ci, x - 60, y - 52, 10, 34, 3, col.darkened(0.25))
	Art.rr(ci, x - 70, y - 58, 30, 9, 4, col.darkened(0.1))
	Art.rr(ci, x - 54, y - 34, 104, 26, 11, col)
	Art.polyf(ci, [x + 40, y - 34, x + 72, y - 20, x + 72, y - 10, x + 40, y - 8], col)
	Art.rr(ci, x - 30, y - 26, 44, 7, 3, Color(1, 1, 1, 0.8))
	Art.circ(ci, x + 68, y - 16, 4, Color("#fff3a6"))
	for wx in [-34.0, 40.0]:
		Art.circ(ci, x + wx, y - 8, 13, Color("#33364a"))
		Art.circ(ci, x + wx, y - 8, 5.5, Color("#c8ccd8"))
		Art.line(ci, x + wx, y - 8, x + wx + cos(t * 14.0) * 5.0, y - 8 + sin(t * 14.0) * 5.0, Color("#33364a"), 2)


static func draw_car(ci: CanvasItem, d: Dictionary, base: Transform2D) -> void:
	var col = Color(d.color)
	ci.draw_set_transform_matrix(base)
	Art.ell(ci, 0, 0, 58, 6, Color(0, 0, 0, 0.18))
	Art.rr(ci, -30, -58, 62, 30, 12, col.lightened(0.15))
	Art.rr(ci, -22, -52, 20, 16, 5, Color("#cfeeff"))
	Art.rr(ci, 4, -52, 20, 16, 5, Color("#cfeeff"))
	Art.rr(ci, -56, -38, 112, 30, 12, col)
	Art.circ(ci, 52, -26, 4, Color("#fff3a6"))
	Art.circ(ci, -32, -8, 11, Color("#33364a"))
	Art.circ(ci, 32, -8, 11, Color("#33364a"))
	Art.circ(ci, -32, -8, 4.5, Color("#c8ccd8"))
	Art.circ(ci, 32, -8, 4.5, Color("#c8ccd8"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
