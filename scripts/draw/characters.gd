extends RefCounted
## Character bodies, faces, clothes, and accessories.

const Art = preload("res://scripts/draw/art.gd")


## Draws a person with their feet at the origin of `base`. About 150 px tall.
static func draw_char(ci: CanvasItem, c: Dictionary, base: Transform2D, o: Dictionary = {}) -> void:
	var ph = o.get("walk", 0.0)
	var sw = sin(ph) * 9.0
	var bob = -abs(sin(ph)) * 3.0
	var skin = Color(c.skin)
	var topc = Color(c.topColor)
	var botc = Color(c.bottomColor)
	var hairc = Color(c.hairColor)
	var shoes = Color(c.shoes)
	var hat = o.get("hat", "")
	if hat == "":
		hat = c.hat
	var dress = c.top == "dress"

	ci.draw_set_transform_matrix(base)
	Art.ell(ci, 0, 0, 36, 7, Color(0, 0, 0, 0.16))
	var long_legs = (c.bottom == "pants" or c.bottom == "jeans" or c.bottom == "leggings") and not dress
	var legc = botc if long_legs else skin
	for i in [-1, 1]:
		var lx = i * 12 + i * sw * 0.9
		Art.rr(ci, lx - 8, -34, 16, 30, 6, legc)
		if long_legs and c.bottom == "jeans":
			Art.rr(ci, lx - 8, -17, 16, 6, 2, botc.lightened(0.45))
		elif long_legs and c.bottom == "leggings":
			ci.draw_rect(Rect2(lx - 8, -30, 16, 4), Color(1, 1, 1, 0.6))
			ci.draw_rect(Rect2(lx - 8, -21, 16, 4), Color(1, 1, 1, 0.6))
		Art.rr(ci, lx - 10, -10, 24, 11, 5, shoes)
		Art.rr(ci, lx - 9, -3, 22, 4, 2, shoes.lightened(0.35))
	var acc = c.get("acc", "none")

	var b2 = base * Transform2D(0.0, Vector2(0, bob))
	ci.draw_set_transform_matrix(b2)
	var hy = -112.0

	# hair behind the head
	match c.hair:
		"long":
			Art.rr(ci, -46, hy - 38, 92, 106, 34, hairc)
		"bob":
			Art.rr(ci, -47, hy - 38, 94, 82, 34, hairc)
		"pony":
			Art.ell(ci, -46, hy + 10, 13, 28, hairc)
		"puffs":
			Art.circ(ci, -40, hy - 30, 21, hairc)
			Art.circ(ci, 40, hy - 30, 21, hairc)
		"curly":
			for a in 9:
				var an = PI + a * PI / 8.0
				Art.circ(ci, cos(an) * 40, hy + sin(an) * 40, 16, hairc)
		"buns":
			Art.circ(ci, -27, hy - 42, 16, hairc)
			Art.circ(ci, 27, hy - 42, 16, hairc)
		"pigtails":
			Art.ell(ci, -47, hy + 24, 12, 27, hairc)
			Art.ell(ci, 47, hy + 24, 12, 27, hairc)
		"afro":
			Art.circ(ci, 0, hy - 8, 60, hairc)
		"side":
			Art.rr(ci, -46, hy - 38, 92, 76, 32, hairc)
		"braid":
			for k in 5:
				Art.circ(ci, 44 + (k % 2) * 4, hy + 6 + k * 15, 11 - k, hairc)

	# things worn on the back
	match acc:
		"cape":
			Art.polyf(ci, [-24, -80, 24, -80, 42, -12, -42, -12], Color("#e0453a"))
		"wings":
			for i in [-1, 1]:
				Art.ell(ci, i * 44, -80, 22, 30, Color(0.75, 0.93, 1.0, 0.9))
				Art.ell(ci, i * 38, -46, 15, 18, Color(0.87, 0.8, 1.0, 0.9))
		"backpack":
			Art.rr(ci, -33, -86, 66, 54, 14, Color("#4d96ff"))
		"balloon":
			Art.line(ci, 42, -44, 56, -150, Color(0.4, 0.4, 0.5, 0.7), 1.5)
			Art.ell(ci, 58, -172, 20, 25, Color("#ff5a5a"))
			Art.polyf(ci, [53, -146, 63, -146, 58, -153], Color("#ff5a5a"))
			Art.ell(ci, 51, -182, 5, 8, Color(1, 1, 1, 0.4))

	# arms
	for i in [-1, 1]:
		ci.draw_set_transform_matrix(b2 * Transform2D(-i * 0.12 + sin(ph) * 0.35, Vector2(i * 28, -76)))
		Art.rr(ci, -7, 0, 14, 38, 7, skin)
		Art.rr(ci, -8, -2, 16, 32 if c.top == "hoodie" else 18, 7, topc)
	ci.draw_set_transform_matrix(b2)

	# bottoms
	if not dress:
		if c.bottom == "skirt":
			Art.polyf(ci, [-23, -50, 23, -50, 33, -24, -33, -24], botc)
		elif c.bottom == "tutu":
			Art.ell(ci, -19, -36, 17, 12, botc)
			Art.ell(ci, 19, -36, 17, 12, botc)
			Art.ell(ci, 0, -33, 19, 13, botc.lightened(0.2))
		else:
			Art.rr(ci, -24, -50, 48, 26 if c.bottom == "shorts" else 22, 7, botc)

	# top
	Art.rr(ci, -26, -82, 52, 44, 14, topc)
	match c.top:
		"dress":
			Art.polyf(ci, [-24, -52, 24, -52, 37, -20, -37, -20], topc)
		"stripes":
			ci.draw_rect(Rect2(-26, -70, 52, 6), Color(1, 1, 1, 0.75))
			ci.draw_rect(Rect2(-26, -56, 52, 6), Color(1, 1, 1, 0.75))
		"hoodie":
			Art.rr(ci, -14, -56, 28, 14, 6, topc.darkened(0.15))
			Art.line(ci, -6, -80, -6, -68, Color(1, 1, 1, 0.8), 2.5)
			Art.line(ci, 6, -80, 6, -68, Color(1, 1, 1, 0.8), 2.5)
		"overalls":
			Art.rr(ci, -17, -70, 34, 30, 6, botc)
			Art.line(ci, -13, -70, -17, -82, botc, 5)
			Art.line(ci, 13, -70, 17, -82, botc, 5)
			Art.circ(ci, -13, -66, 2.5, Color("#ffd93d"))
			Art.circ(ci, 13, -66, 2.5, Color("#ffd93d"))
		"star":
			Art.star(ci, 0, -61, 12, Color("#ffd93d") if topc.get_luminance() < 0.7 else Color("#ff9f43"))
		"polka":
			for p in [[-15, -71], [1, -64], [15, -72], [-7, -53], [12, -51]]:
				Art.circ(ci, p[0], p[1], 3.4, Color(1, 1, 1, 0.8))
		"heart":
			Art.heart(ci, 0, -62, 1.0, Color.WHITE if topc.get_luminance() < 0.75 else Color("#ff5a7a"))
		"jersey":
			Art.rr(ci, -26, -78, 7, 36, 3, Color(1, 1, 1, 0.8))
			Art.rr(ci, 19, -78, 7, 36, 3, Color(1, 1, 1, 0.8))
			Art.txt(ci, "7", 0, -60, 24, Color.WHITE if topc.get_luminance() < 0.75 else Color("#444455"))
		"sailor":
			Art.polyf(ci, [-22, -82, 22, -82, 0, -56], Color.WHITE)
			Art.polyf(ci, [0, -58, -9, -64, -9, -52], Color("#e0453a"))
			Art.polyf(ci, [0, -58, 9, -64, 9, -52], Color("#e0453a"))
		"jacket":
			Art.rr(ci, -9, -82, 18, 44, 4, Color.WHITE)
			Art.line(ci, -9, -79, -9, -41, topc.darkened(0.3), 2.5)
			Art.line(ci, 9, -79, 9, -41, topc.darkened(0.3), 2.5)
			Art.rr(ci, -23, -56, 10, 9, 2, topc.darkened(0.2))
			Art.rr(ci, 13, -56, 10, 9, 2, topc.darkened(0.2))

	# head
	for side in [-1, 1]:
		Art.circ(ci, side * 40, hy + 6, 8, skin)
		Art.ell(ci, side * 42, hy + 7, 3.5, 4, skin.lerp(Color("#ce7677"), 0.45))
	Art.ell(ci, 0, hy, 42, 40, skin)

	# things worn around the neck
	match acc:
		"scarf":
			Art.rr(ci, -27, -79, 54, 13, 6, Color("#ff6b6b"))
			Art.rr(ci, 8, -72, 12, 26, 4, Color("#ff6b6b"))
			Art.rr(ci, 8, -56, 12, 4, 0, Color.WHITE)
		"necklace":
			ci.draw_arc(Vector2(0, -78), 14, PI * 0.1, PI * 0.9, 12, Color("#ffd23f"), 2.5, true)
			Art.circ(ci, 0, -63, 5, Color("#4fd1c5"))
		"bowtie":
			Art.polyf(ci, [0, -70, -13, -78, -13, -62], Color("#e0453a"))
			Art.polyf(ci, [0, -70, 13, -78, 13, -62], Color("#e0453a"))
			Art.circ(ci, 0, -70, 4, Color("#ff8a8a"))
		"medal":
			Art.line(ci, -9, -74, 0, -58, Color("#4d96ff"), 3.5)
			Art.line(ci, 9, -74, 0, -58, Color("#e0453a"), 3.5)
			Art.circ(ci, 0, -53, 8, Color("#ffd23f"))
			Art.star(ci, 0, -53, 4.5, Color.WHITE)
		"backpack":
			Art.rr(ci, -21, -80, 6, 36, 3, Color("#2c5fb5"))
			Art.rr(ci, 15, -80, 6, 36, 3, Color("#2c5fb5"))
		"cape":
			Art.rr(ci, -24, -79, 48, 9, 4, Color("#e0453a"))
			Art.circ(ci, 0, -74, 4.5, Color("#ffd23f"))

	# hair in front
	match c.hair:
		"bald":
			pass
		"spiky":
			Art.poly(ci, Art.arc_pts(0, hy, 42, PI * 1.08, PI * 1.92, 14), hairc)
			for k in 5:
				var a = PI * 1.16 + k * (PI * 0.68 / 4.0)
				var bx = cos(a) * 36
				var by = hy + sin(a) * 36
				var px = -sin(a) * 11
				var py = cos(a) * 11
				Art.polyf(ci, [bx - px, by - py, cos(a) * 64, hy + sin(a) * 64, bx + px, by + py], hairc)
		"curly":
			for a in 7:
				var an = PI * 1.14 + a * (PI * 0.72 / 6.0)
				Art.circ(ci, cos(an) * 35, hy + sin(an) * 35, 13, hairc)
		"afro":
			Art.poly(ci, Art.arc_pts(0, hy, 42, PI * 1.06, PI * 1.94, 14), hairc)
		"side":
			var sp = Art.arc_pts(0, hy, 42, PI, TAU, 16)
			sp.append_array(Art.quad_pts(Vector2(42, hy), Vector2(41, hy - 14), Vector2(24, hy - 27)))
			sp.append_array(Art.quad_pts(Vector2(24, hy - 27), Vector2(-16, hy - 30), Vector2(-42, hy + 10)))
			Art.poly(ci, sp, hairc)
		"mohawk":
			Art.poly(ci, Art.arc_pts(0, hy, 41, PI * 1.28, PI * 1.72, 8), hairc.darkened(0.15))
			for k in 5:
				var a = PI * 1.3 + k * (PI * 0.4 / 4.0)
				var bx = cos(a) * 36
				var by = hy + sin(a) * 36
				var px = -sin(a) * 9
				var py = cos(a) * 9
				Art.polyf(ci, [bx - px, by - py, cos(a) * 72, hy + sin(a) * 72, bx + px, by + py], hairc)
		_:
			var pts = Art.arc_pts(0, hy, 42, PI, TAU, 16)
			pts.append_array(Art.quad_pts(Vector2(42, hy), Vector2(32, hy - 28), Vector2(4, hy - 20)))
			pts.append_array(Art.quad_pts(Vector2(4, hy - 20), Vector2(-28, hy - 26), Vector2(-42, hy)))
			Art.poly(ci, pts, hairc)

	# face (shifted a little toward where the character is looking)
	var fx = 6.0
	var ey = hy + 4
	for i in [-1, 1]:
		var ex = fx + i * 15
		match c.eyes:
			"big":
				Art.circ(ci, ex, ey, 8.5, Color.WHITE)
				Art.ell(ci, ex + 1, ey, 6.5, 7.5, Art.DARK)
				Art.circ(ci, ex + 3, ey - 2, 1.8, Color.WHITE)
			"happy":
				ci.draw_arc(Vector2(ex, ey + 3), 7, PI * 1.1, PI * 1.9, 10, Art.DARK, 3.2, true)
			"lash":
				_draw_bright_eye(ci, ex, ey)
				Art.line(ci, ex + i * 4, ey - 4, ex + i * 8, ey - 8, Art.DARK, 1.6)
				Art.line(ci, ex + i * 1, ey - 5, ex + i * 2, ey - 10, Art.DARK, 1.6)
			"wink":
				if i < 0:
					_draw_bright_eye(ci, ex, ey)
				else:
					ci.draw_arc(Vector2(ex, ey + 3), 7, PI * 1.1, PI * 1.9, 10, Art.DARK, 3.2, true)
			"sleepy":
				ci.draw_arc(Vector2(ex, ey - 3), 7, PI * 0.1, PI * 0.9, 10, Art.DARK, 3.2, true)
			"sparkle":
				Art.circ(ci, ex, ey, 9.5, Art.DARK)
				Art.circ(ci, ex + 3, ey - 3, 3.4, Color.WHITE)
				Art.circ(ci, ex - 3, ey + 3.5, 1.7, Color.WHITE)
			_:
				_draw_bright_eye(ci, ex, ey)
		Art.ell(ci, fx + i * 25, hy + 15, 8, 4.8, skin.lerp(Color("#ec818a"), 0.52))
	if c.get("face", "none") != "whiskers":
		Art.ell(ci, fx + 1, hy + 12, 3.2, 2.2, skin.lerp(Color("#a96153"), 0.52))
	match c.get("face", "none"):
		"freckles":
			for i in [-1, 1]:
				for p in [[-4, -2], [3, -1], [0, 3]]:
					Art.circ(ci, fx + i * 25 + p[0], hy + 14 + p[1], 1.7, Color(0.5, 0.28, 0.18, 0.75))
		"hearts":
			for i in [-1, 1]:
				Art.heart(ci, fx + i * 26, hy + 15, 0.55, Color("#ff5a7a"))
		"whiskers":
			for i in [-1, 1]:
				Art.line(ci, fx + i * 20, hy + 12, fx + i * 35, hy + 9, Art.DARK, 1.5)
				Art.line(ci, fx + i * 20, hy + 17, fx + i * 35, hy + 19, Art.DARK, 1.5)
			Art.circ(ci, fx, hy + 8, 3.2, Color("#ff7b8a"))
		"star":
			Art.star(ci, fx + 26, hy + 14, 8, Color("#ffd23f"))
		"bandage":
			Art.rr(ci, fx - 36, hy + 9, 20, 9, 3, Color("#ffe3bd"))
			Art.circ(ci, fx - 26, hy + 13.5, 2, Color("#e8b98a"))
	match c.mouth:
		"open":
			Art.poly(ci, Art.arc_pts(fx, hy + 15, 11, 0, PI, 12), Color("#8c2f39"))
			Art.ell(ci, fx, hy + 22, 6, 3.5, Color("#ff7b8a"))
		"tiny":
			Art.circ(ci, fx, hy + 20, 4, Color("#8c2f39"))
		"grin":
			Art.rr(ci, fx - 13.5, hy + 11.5, 27, 14, 6.5, Art.DARK)
			Art.rr(ci, fx - 11.5, hy + 13.5, 23, 10, 5, Color.WHITE)
		"tongue":
			ci.draw_arc(Vector2(fx, hy + 13), 11, PI * 0.15, PI * 0.85, 12, Art.DARK, 3.2, true)
			Art.ell(ci, fx + 3, hy + 26, 5, 5, Color("#ff7b8a"))
		"cat":
			ci.draw_arc(Vector2(fx - 5.5, hy + 17), 5.5, PI * 0.1, PI * 0.95, 8, Art.DARK, 2.8, true)
			ci.draw_arc(Vector2(fx + 5.5, hy + 17), 5.5, PI * 0.05, PI * 0.9, 8, Art.DARK, 2.8, true)
		"teeth":
			Art.poly(ci, Art.arc_pts(fx, hy + 14, 12, 0, PI, 12), Color("#8c2f39"))
			Art.rr(ci, fx - 9, hy + 14, 18, 5, 2, Color.WHITE)
		_:
			ci.draw_arc(Vector2(fx, hy + 13), 11, PI * 0.15, PI * 0.85, 12, Art.DARK, 3.2, true)

	# glasses
	match c.glasses:
		"round":
			for i in [-1, 1]:
				ci.draw_arc(Vector2(fx + i * 15, ey), 11.5, 0, TAU, 24, Art.DARK, 3.0, true)
			Art.line(ci, fx - 4, ey, fx + 4, ey, Art.DARK, 3.0)
		"shades":
			for i in [-1, 1]:
				Art.rr(ci, fx + i * 15 - 12, ey - 8, 24, 16, 6, Art.DARK)
			Art.line(ci, fx - 4, ey - 3, fx + 4, ey - 3, Art.DARK, 3.0)
		"star":
			for i in [-1, 1]:
				Art.star(ci, fx + i * 15, ey, 14, Color("#ffd93d"))
				Art.circ(ci, fx + i * 15, ey, 4, Art.DARK)
			Art.line(ci, fx - 4, ey, fx + 4, ey, Color("#ffd93d"), 3.0)
		"heart":
			for i in [-1, 1]:
				Art.heart(ci, fx + i * 15, ey, 1.25, Color("#ff5a7a"))
				Art.circ(ci, fx + i * 15, ey - 1, 3.5, Art.DARK)
			Art.line(ci, fx - 3, ey - 2, fx + 3, ey - 2, Color("#ff5a7a"), 3.0)
		"monocle":
			ci.draw_arc(Vector2(fx + 15, ey), 12, 0, TAU, 24, Color("#e2b04a"), 3.0, true)
			Art.line(ci, fx + 25, ey + 7, fx + 30, ey + 34, Color("#e2b04a"), 1.5)
		"eyepatch":
			Art.line(ci, fx - 44, ey - 16, fx + 34, ey - 10, Art.DARK, 2.5)
			Art.rr(ci, fx - 28, ey - 10, 26, 20, 8, Art.DARK)
		"goggles":
			Art.rr(ci, fx - 46, ey - 5, 84, 9, 4, Color("#3d3d5c"))
			for i in [-1, 1]:
				Art.circ(ci, fx + i * 15, ey, 14, Color("#ff9f43"))
				Art.circ(ci, fx + i * 15, ey, 10, Color("#bfeaff"))
				Art.circ(ci, fx + i * 15 + 1, ey, 4, Art.DARK)

	_draw_hat(ci, hat, hy)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _draw_bright_eye(ci: CanvasItem, x: float, y: float) -> void:
	Art.ell(ci, x, y, 5.4, 6.7, Art.DARK)
	Art.ell(ci, x + 0.7, y + 3, 2.8, 1.7, Color("#866354"))
	Art.circ(ci, x - 1.6, y - 2.5, 2.0, Color.WHITE)


static func _draw_hat(ci: CanvasItem, hat: String, hy: float) -> void:
	match hat:
		"cap":
			Art.dome(ci, 0, hy - 12, 42, Color("#4d96ff"))
			Art.rr(ci, 6, hy - 22, 54, 11, 5, Color("#3a7be0"))
		"beanie":
			Art.dome(ci, 0, hy - 14, 43, Color("#ff6b6b"))
			Art.rr(ci, -45, hy - 26, 90, 14, 7, Color("#ffd0d0"))
			Art.circ(ci, 0, hy - 60, 10, Color("#ffd0d0"))
		"bow":
			Art.polyf(ci, [22, hy - 36, 2, hy - 52, 2, hy - 20], Color("#ff5fa2"))
			Art.polyf(ci, [22, hy - 36, 42, hy - 52, 42, hy - 20], Color("#ff5fa2"))
			Art.circ(ci, 22, hy - 36, 6, Color("#ff8ac4"))
		"flower":
			for k in 5:
				var a = TAU * k / 5.0
				Art.circ(ci, 26 + cos(a) * 9, hy - 32 + sin(a) * 9, 7.5, Color.WHITE)
			Art.circ(ci, 26, hy - 32, 6, Color("#ffd93d"))
		"party":
			Art.polyf(ci, [-19, hy - 34, 19, hy - 34, 0, hy - 88], Color("#9b5de5"))
			Art.circ(ci, -5, hy - 46, 3.5, Color("#ffd93d"))
			Art.circ(ci, 5, hy - 58, 3, Color("#6bcb77"))
			Art.circ(ci, 0, hy - 88, 7, Color("#ffd93d"))
		"tophat":
			Art.rr(ci, -26, hy - 88, 52, 52, 6, Color("#3d3d5c"))
			Art.rr(ci, -26, hy - 52, 52, 10, 0, Color("#ff6b6b"))
			Art.rr(ci, -42, hy - 42, 84, 11, 5, Color("#3d3d5c"))
		"crown":
			Art.polyf(ci, [-30, hy - 34, -35, hy - 68, -16, hy - 50, 0, hy - 74, 16, hy - 50, 35, hy - 68, 30, hy - 34], Color("#ffd23f"))
			Art.circ(ci, 0, hy - 46, 4.5, Color("#ff5a5a"))
			Art.circ(ci, -17, hy - 42, 3, Color("#4d96ff"))
			Art.circ(ci, 17, hy - 42, 3, Color("#4d96ff"))
		"straw":
			Art.ell(ci, 0, hy - 28, 60, 9, Color("#e8c877"))
			Art.dome(ci, 0, hy - 28, 35, Color("#f2d68a"))
			Art.rr(ci, -35, hy - 38, 70, 8, 3, Color("#e0453a"))
		"catears":
			ci.draw_arc(Vector2(0, hy), 43, PI * 1.15, PI * 1.85, 14, Color("#3d3d5c"), 5, true)
			for i in [-1, 1]:
				Art.polyf(ci, [i * 36, hy - 24, i * 31, hy - 62, i * 10, hy - 39], Color("#3d3d5c"))
				Art.polyf(ci, [i * 31, hy - 32, i * 29, hy - 52, i * 17, hy - 39], Color("#ffb0c4"))
		"bunnyears":
			ci.draw_arc(Vector2(0, hy), 43, PI * 1.15, PI * 1.85, 14, Color.WHITE, 5, true)
			for i in [-1, 1]:
				Art.ell(ci, i * 17, hy - 68, 9.5, 29, Color.WHITE)
				Art.ell(ci, i * 17, hy - 68, 4.5, 20, Color("#ffb0c4"))
		"headphones":
			ci.draw_arc(Vector2(0, hy), 46, PI * 1.04, PI * 1.96, 18, Color("#3d3d5c"), 7, true)
			for i in [-1, 1]:
				Art.rr(ci, i * 45 - 10, hy - 14, 20, 32, 9, Color("#ff6b6b"))
		"cowboy":
			Art.ell(ci, 0, hy - 30, 64, 10, Color("#a5642a"))
			Art.rr(ci, -29, hy - 72, 58, 46, 15, Color("#b87333"))
			Art.rr(ci, -29, hy - 42, 58, 7, 2, Color("#5a3a1e"))
			Art.star(ci, 0, hy - 39, 5, Color("#ffd23f"))
		"pirate":
			Art.dome(ci, 0, hy - 26, 42, Color("#2b2b3a"))
			Art.polyf(ci, [-56, hy - 22, 56, hy - 22, 40, hy - 42, -40, hy - 42], Color("#2b2b3a"))
			Art.circ(ci, 0, hy - 46, 9, Color.WHITE)
			Art.circ(ci, -3.5, hy - 47, 2, Color("#2b2b3a"))
			Art.circ(ci, 3.5, hy - 47, 2, Color("#2b2b3a"))
			Art.rr(ci, -5, hy - 40, 10, 5, 1, Color.WHITE)
		"wizard":
			Art.polyf(ci, [-31, hy - 30, 31, hy - 30, 10, hy - 104], Color("#5b3fa8"))
			Art.ell(ci, 0, hy - 30, 50, 9, Color("#5b3fa8"))
			Art.star(ci, 4, hy - 60, 8, Color("#ffd23f"))
			Art.circ(ci, -9, hy - 44, 2.6, Color("#ffd23f"))
			Art.circ(ci, 12, hy - 80, 2.2, Color("#ffd23f"))
		"halo":
			var hp = PackedVector2Array()
			for k in 25:
				var a = TAU * k / 24.0
				hp.append(Vector2(cos(a) * 26, hy - 58 + sin(a) * 7))
			ci.draw_polyline(hp, Color("#ffd23f"), 5.0, true)
		"scoop":
			Art.rr(ci, -36, hy - 46, 72, 22, 6, Color.WHITE)
			Art.rr(ci, -36, hy - 36, 72, 6, 0, Color("#ff8ac4"))
			Art.dome(ci, 0, hy - 44, 28, Color.WHITE)
		"police":
			Art.dome(ci, 0, hy - 14, 43, Color("#2f3e8f"))
			Art.rr(ci, -45, hy - 26, 90, 13, 5, Color("#1f2a66"))
			Art.rr(ci, 4, hy - 18, 50, 9, 4, Color("#1f2a66"))
			Art.star(ci, 0, hy - 40, 10, Color("#ffd23f"))
		"mail":
			Art.dome(ci, 0, hy - 12, 42, Color("#3a7be0"))
			Art.rr(ci, -43, hy - 24, 86, 9, 4, Color.WHITE)
			Art.rr(ci, 6, hy - 16, 54, 10, 5, Color("#2c5fb5"))
		"fire":
			Art.dome(ci, 0, hy - 10, 45, Color("#e8402f"))
			Art.rr(ci, -54, hy - 18, 108, 11, 5, Color("#c22f20"))
			Art.polyf(ci, [-10, hy - 24, 10, hy - 24, 8, hy - 44, 0, hy - 50, -8, hy - 44], Color("#ffd23f"))
		"chef":
			Art.circ(ci, -18, hy - 62, 18, Color.WHITE)
			Art.circ(ci, 18, hy - 62, 18, Color.WHITE)
			Art.circ(ci, 0, hy - 70, 20, Color.WHITE)
			Art.rr(ci, -30, hy - 62, 60, 30, 4, Color.WHITE)
			Art.rr(ci, -31, hy - 40, 62, 8, 3, Color("#dfe6ee"))
		"doctor":
			Art.rr(ci, -43, hy - 32, 86, 14, 6, Color.WHITE)
			Art.circ(ci, 0, hy - 30, 15, Color.WHITE)
			Art.rr(ci, -3, hy - 39, 6, 18, 1, Color("#ff5a5a"))
			Art.rr(ci, -9, hy - 33, 18, 6, 1, Color("#ff5a5a"))
		"teacher":
			Art.polyf(ci, [-46, hy - 44, 0, hy - 60, 46, hy - 44, 0, hy - 28], Color("#3d3d5c"))
			Art.rr(ci, -26, hy - 40, 52, 12, 4, Color("#3d3d5c"))
			Art.line(ci, 36, hy - 44, 38, hy - 24, Color("#ffd23f"), 3)
		"hardhat":
			Art.dome(ci, 0, hy - 12, 44, Color("#ffd23f"))
			Art.rr(ci, -52, hy - 20, 104, 11, 5, Color("#f0b400"))
			Art.rr(ci, -6, hy - 56, 12, 40, 5, Color("#f0b400"))
		"helmet":
			Art.dome(ci, 0, hy - 4, 46, Color("#e8402f"))
			Art.rr(ci, -46, hy - 8, 92, 12, 5, Color("#e8402f"))
			Art.rr(ci, -7, hy - 50, 14, 44, 4, Color.WHITE)
			Art.rr(ci, 6, hy - 22, 40, 16, 7, Color("#bfeaff"))
