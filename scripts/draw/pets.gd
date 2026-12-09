extends RefCounted
## Pet species, markings, and accessories.

const Art = preload("res://scripts/draw/art.gd")


## Draws a pet with its feet at the origin of `base`. About 75 px tall.
static func draw_pet(ci: CanvasItem, p: Dictionary, base: Transform2D, o: Dictionary = {}) -> void:
	var ph = o.get("walk", 0.0)
	var hop = -abs(sin(ph)) * 6.0
	var col = Color(p.color)
	var dark = col.darkened(0.22)
	var light = col.lightened(0.55)
	var pink = Color("#ffb0c4")
	var t = p.type
	ci.draw_set_transform_matrix(base)
	Art.ell(ci, 0, 0, 30, 6, Color(0, 0, 0, 0.16))
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0, hop)))

	match t:
		"dog":
			Art.line(ci, -26, -28, -42, -50, col, 8)
		"cat":
			Art.line(ci, -26, -24, -44, -34, col, 7)
			Art.line(ci, -44, -34, -40, -56, col, 7)
		"bunny":
			Art.circ(ci, -30, -24, 9, light)
		"fox":
			Art.line(ci, -26, -26, -46, -44, col, 13)
			Art.circ(ci, -48, -46, 7.5, Color.WHITE)
		"panda":
			Art.circ(ci, -30, -24, 7, Color("#33333d"))
		"unicorn":
			var tc = ["#ff8ac4", "#4d96ff", "#ffd93d"]
			for k in 3:
				Art.line(ci, -26, -28, -48 + k * 5, -14 - k * 9, Color(tc[k]), 5)
	if p.get("acc", "none") == "cape":
		Art.polyf(ci, [-2, -46, -30, -42, -44, -8, -10, -18], Color("#e0453a"))
	var legc = Color("#33333d") if t == "panda" else dark
	Art.rr(ci, -22, -13, 11, 13, 4, legc)
	Art.rr(ci, 10, -13, 11, 13, 4, legc)
	Art.ell(ci, 0, -26, 30, 20, col)
	if p.get("spots", false):
		Art.circ(ci, -14, -32, 6, dark)
		Art.circ(ci, -3, -40, 4, dark)
		Art.circ(ci, -20, -20, 4, dark)
	Art.ell(ci, 4, -19, 16, 10, light)

	var hx = 20.0
	var hy = -50.0
	match t:
		"cat":
			for i in [-1, 1]:
				Art.polyf(ci, [hx + i * 21, hy - 6, hx + i * 17, hy - 33, hx + i * 2, hy - 17], col)
				Art.polyf(ci, [hx + i * 17, hy - 12, hx + i * 15, hy - 26, hx + i * 8, hy - 17], pink)
		"bunny":
			for i in [-1, 1]:
				Art.ell(ci, hx + i * 9, hy - 30, 7, 22, col)
				Art.ell(ci, hx + i * 9, hy - 30, 3.5, 15, pink)
		"hamster":
			for i in [-1, 1]:
				Art.circ(ci, hx + i * 16, hy - 16, 8, dark)
				Art.circ(ci, hx + i * 16, hy - 16, 4, pink)
		"fox":
			for i in [-1, 1]:
				Art.polyf(ci, [hx + i * 22, hy - 4, hx + i * 19, hy - 40, hx + i * 1, hy - 16], col)
				Art.polyf(ci, [hx + i * 20, hy - 26, hx + i * 19, hy - 40, hx + i * 11, hy - 29], Color("#3a2a2a"))
		"panda":
			for i in [-1, 1]:
				Art.circ(ci, hx + i * 17, hy - 17, 9.5, Color("#33333d"))
		"unicorn":
			var mc = ["#ff8ac4", "#b583f0", "#4d96ff", "#6bcb77"]
			for k in 4:
				Art.circ(ci, hx - 19 + k * 1.5, hy - 14 + k * 10, 8.5, Color(mc[k]))
			for i in [-1, 1]:
				Art.polyf(ci, [hx + i * 19, hy - 8, hx + i * 17, hy - 30, hx + i * 6, hy - 17], col)
	Art.circ(ci, hx, hy, 21, col)
	if t == "unicorn":
		Art.polyf(ci, [hx - 5.5, hy - 17, hx + 5.5, hy - 17, hx, hy - 48], Color("#ffd23f"))
		Art.line(ci, hx - 3.5, hy - 26, hx + 3, hy - 29, Color("#e2a92a"), 1.5)
		Art.line(ci, hx - 2, hy - 35, hx + 2, hy - 37, Color("#e2a92a"), 1.5)
	if t == "panda":
		Art.ell(ci, hx - 8.5, hy - 3, 6.5, 8, Color("#33333d"))
		Art.ell(ci, hx + 8.5, hy - 3, 6.5, 8, Color("#33333d"))
	if t == "dog":
		Art.ell(ci, hx - 20, hy + 2, 8, 16, dark)
		Art.ell(ci, hx + 20, hy + 2, 8, 16, dark)
	if t == "hamster":
		Art.circ(ci, hx - 13, hy + 8, 7, light)
		Art.circ(ci, hx + 13, hy + 8, 7, light)
	Art.ell(ci, hx, hy + 8, 11, 8, light)
	for side in [-1, 1]:
		var ex = hx + side * 8
		if o.get("asleep", false):
			ci.draw_arc(Vector2(ex, hy - 4), 4.0, 0.0, PI, 8, Color("#241f30"), 2.0, true)
		else:
			Art.ell(ci, ex, hy - 3, 3.9, 4.5, Color("#241f30"))
			Art.circ(ci, ex - 1, hy - 4.5, 1.4, Color.WHITE)
		Art.ell(ci, hx + side * 13, hy + 5, 3.8, 2.2, Color(1, 0.54, 0.57, 0.55))
		ci.draw_arc(Vector2(hx + side * 2.8, hy + 6), 2.8, 0, PI, 7, Color("#59404a"), 1.4, true)
	Art.ell(ci, hx, hy + 4, 4, 3, Color("#3a2a2a"))
	if t == "cat":
		for i in [-1, 1]:
			Art.line(ci, hx + i * 12, hy + 7, hx + i * 26, hy + 4, Color(0, 0, 0, 0.35), 1.2)
			Art.line(ci, hx + i * 12, hy + 10, hx + i * 26, hy + 12, Color(0, 0, 0, 0.35), 1.2)

	match p.get("acc", "none"):
		"collar":
			Art.rr(ci, hx - 14, hy + 17, 28, 6, 3, Color("#ff5a5a"))
			Art.circ(ci, hx, hy + 24, 3.5, Color("#ffd23f"))
		"bow":
			Art.polyf(ci, [hx, hy + 20, hx - 14, hy + 12, hx - 14, hy + 28], Color("#ff5fa2"))
			Art.polyf(ci, [hx, hy + 20, hx + 14, hy + 12, hx + 14, hy + 28], Color("#ff5fa2"))
			Art.circ(ci, hx, hy + 20, 4, Color("#ff8ac4"))
		"scarf":
			Art.rr(ci, hx - 16, hy + 15, 32, 9, 4, Color("#4d96ff"))
			Art.rr(ci, hx + 5, hy + 19, 9, 18, 3, Color("#4d96ff"))
		"party":
			Art.polyf(ci, [hx - 11, hy - 18, hx + 11, hy - 18, hx, hy - 48], Color("#9b5de5"))
			Art.circ(ci, hx, hy - 48, 5, Color("#ffd93d"))
		"bandana":
			Art.rr(ci, hx - 16, hy + 14, 32, 7, 3, Color("#e0453a"))
			Art.polyf(ci, [hx - 13, hy + 18, hx + 13, hy + 18, hx, hy + 33], Color("#e0453a"))
			Art.circ(ci, hx, hy + 24, 1.8, Color.WHITE)
		"flower":
			for k in 5:
				var a = TAU * k / 5.0
				Art.circ(ci, hx + 15 + cos(a) * 6, hy - 17 + sin(a) * 6, 5, Color("#ff8ac4"))
			Art.circ(ci, hx + 15, hy - 17, 4, Color("#ffd93d"))
		"glasses":
			for i in [-1, 1]:
				ci.draw_arc(Vector2(hx + i * 8, hy - 3), 6.8, 0, TAU, 16, Art.DARK, 2.0, true)
			Art.line(ci, hx - 1.5, hy - 3, hx + 1.5, hy - 3, Art.DARK, 2.0)
		"cape":
			Art.rr(ci, hx - 15, hy + 14, 30, 7, 3, Color("#e0453a"))
			Art.circ(ci, hx, hy + 18, 3.5, Color("#ffd23f"))
		"crown":
			Art.polyf(ci, [hx - 13, hy - 17, hx - 15, hy - 34, hx - 6, hy - 26, hx, hy - 37, hx + 6, hy - 26, hx + 15, hy - 34, hx + 13, hy - 17], Color("#ffd23f"))
			Art.circ(ci, hx, hy - 23, 2.5, Color("#ff5a5a"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
