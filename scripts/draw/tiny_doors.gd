extends RefCounted
## The three door scenes and their matching scrapbook illustrations.

const Art = preload("res://scripts/draw/art.gd")
const DURATION := 2.7
const HIT_BOX := Rect2(-34, -64, 68, 72)
const BONUS_NAME := "Tiny Door Explorer"


static func draw_door(ci: CanvasItem, id: String, age: float, reduced: bool) -> void:
	var detail: Dictionary = G.TINY_DOORS[id]
	var color: Color = detail.color
	var opening := 0.0
	if age >= 0.0:
		opening = 1.0 if reduced else smoothstep(0.0, 0.4, age) * (1.0 - smoothstep(DURATION - 0.25, DURATION, age))
	Art.ell(ci, 0, 1, 29, 5, Color(0.19, 0.13, 0.12, 0.23))
	Art.rr(ci, -25, -57, 50, 57, 18, color.darkened(0.46))
	Art.rr(ci, -20, -52, 40, 51, 14, Color("#393047"))
	if opening > 0.55:
		var bob := 0.0 if reduced else sin(age * 6.0) * 1.9
		_draw_neighbor(ci, id, Vector2(2, -16 + bob), age if not reduced else 0.0)
	var leaf := lerpf(38.0, 7.0, opening)
	Art.rr(ci, -19, -50, leaf, 48, mini(12, int(leaf / 2)), color)
	if opening < 0.4:
		Art.rr(ci, -13, -44, leaf - 13, 22, 5, color.lightened(0.24))
		Art.circ(ci, -25 + leaf, -17, 3, Color("#ffe7a2"))
	Art.rr(ci, -27, -3, 54, 5, 2, Color("#ae8371"))


static func draw_sticker(ci: CanvasItem, id: String, size: Vector2) -> void:
	var color: Color = G.TINY_DOORS[id].color
	var center := size * 0.5
	Art.circ(ci, center.x, center.y, 48, Color.WHITE)
	Art.circ(ci, center.x, center.y, 43, color.lightened(0.52))
	Art.star(ci, center.x - 28, center.y - 19, 5, Color.WHITE)
	Art.star(ci, center.x + 28, center.y + 18, 4, Color.WHITE)
	ci.draw_set_transform(center + Vector2(0, 6), 0.0, Vector2.ONE * 1.65)
	_draw_neighbor(ci, id, Vector2.ZERO, 0.5)
	ci.draw_set_transform(Vector2.ZERO)


static func draw_bonus_sticker(ci: CanvasItem, center: Vector2) -> void:
	Art.circ(ci, center.x, center.y, 43, Color.WHITE)
	Art.circ(ci, center.x, center.y, 39, Color("#bf8545"))
	Art.circ(ci, center.x, center.y - 1, 36, Color("#ffdb87"))
	Art.circ(ci, center.x, center.y - 1, 31, Color("#fff0bc"))
	Art.star(ci, center.x - 17, center.y - 17, 4, Color("#f0a842"))
	Art.star(ci, center.x, center.y - 20, 6, Color("#f0a842"))
	Art.star(ci, center.x + 17, center.y - 17, 4, Color("#f0a842"))
	var x := center.x - 18.0
	for id in G.TINY_DOORS:
		var palette: Color = G.TINY_DOORS[id].color
		var top := center.y - 7.0 if x == center.x else center.y - 2.0
		Art.rr(ci, x - 7, top, 14, center.y + 16 - top, 5, palette)
		Art.circ(ci, x + 3, center.y + 8, 1.65, Color("#fff5cf"))
		x += 18.0
	Art.rr(ci, center.x - 27, center.y + 15, 54, 3, 1.5, Color("#c18a51"))


static func draw_celebration(ci: CanvasItem, age: float, reduced: bool) -> void:
	if not reduced and age < 0.36:
		return
	var progress := 0.0 if reduced else clampf((age - 0.36) / 1.7, 0.0, 1.0)
	if progress >= 1.0:
		return
	var colors := [Color("#ffca55"), Color("#fff2ac"), Color("#ffa1ab")]
	for i in 7:
		var direction := Vector2.from_angle(PI * (1.05 + i * 0.15))
		var spread := 1.0 if reduced else 0.35 + 0.9 * ease(progress, 0.33)
		var point := Vector2(0, -39) + direction * (35.0 + (i % 2) * 20.0) * spread
		var color: Color = colors[i % colors.size()]
		color.a = 1.0 - smoothstep(0.55, 1.0, progress)
		var radius := 7.0 + (i % 2) * 2.0
		Art.star(ci, point.x, point.y, radius, Color(0.31, 0.20, 0.38, color.a * 0.85), 4)
		Art.star(ci, point.x, point.y, radius * 0.73, color, 4)


static func _draw_neighbor(ci: CanvasItem, id: String, point: Vector2, age: float) -> void:
	var x := point.x
	var y := point.y
	match id:
		"downtown":
			Art.ell(ci, x, y + 7, 13, 7, Color("#d29a69"))
			Art.circ(ci, x + 5, y - 1, 9, Color("#f3bd89"))
			Art.circ(ci, x + 9, y - 9, 4, Color("#f3bd89"))
			Art.line(ci, x + 3, y - 1, x + 7, y - 1, Color("#5b3b42"), 1.5)
			Art.rr(ci, x - 11, y + 1, 16, 11, 4, Color("#82a2cb"))
			Art.txt(ci, "z", x - 4, y - 16, 13, Color.WHITE)
		"uptown":
			Art.circ(ci, x - 7, y - 8, 6, Color("#ccb9d3"))
			Art.circ(ci, x + 4, y - 9, 6, Color("#ccb9d3"))
			Art.ell(ci, x - 2, y + 2, 12, 10, Color("#eedcea"))
			Art.circ(ci, x - 3, y - 1, 1.6, Color("#47384c"))
			Art.circ(ci, x + 7, y + 1, 2, Color("#af6786"))
			Art.rr(ci, x + 7, y + 5, 10, 8, 2, Color("#d98663"))
			Art.ell(ci, x + 12, y + 3, 6, 4, Color("#6cba83"))
			Art.circ(ci, x + 12, y - 2, 3, Color("#ffd178"))
			for i in 2:
				Art.circ(ci, x + 13 + i * 2, y - 7 + fposmod(age * 14.0 + i * 3.0, 6.0), 1.5, Color("#a9def6"))
		"seaside":
			var red := Color("#ef775d")
			for side in [-1, 1]:
				var claw: float = x + 12.0 * side
				Art.line(ci, x + 7.0 * side, y + 6, claw, y + 9, red, 2.5)
				Art.line(ci, x + 7.0 * side, y + 1, claw, y - 4, red, 2.5)
				Art.circ(ci, claw, y - 5, 4.5, red)
				Art.circ(ci, x + 4.5 * side, y - 5, 3, Color("#fff0ce"))
				Art.circ(ci, x + 4.5 * side, y - 5, 1.5, Color("#4c353e"))
			Art.ell(ci, x, y + 3, 11, 7, red)
			Art.line(ci, x - 2, y + 4, x + 2, y + 4, Color("#9c453f"), 1.5)
