extends RefCounted
## Furniture and decorations drawn in rooms and previews.

const Art = preload("res://scripts/draw/art.gd")


## Draws furniture with its bottom-centre at the origin of `base` (the floor line).
static func draw_furn(ci: CanvasItem, id: String, base: Transform2D) -> void:
	var wood = Color("#b07a4a")
	ci.draw_set_transform_matrix(base)
	match id:
		"bed":
			Art.rr(ci, -84, -92, 14, 92, 6, wood)
			Art.rr(ci, -78, -40, 158, 40, 8, wood)
			Art.rr(ci, -74, -58, 150, 26, 10, Color.WHITE)
			Art.rr(ci, -70, -72, 42, 20, 8, Color("#fff4d6"))
			Art.rr(ci, -26, -62, 104, 32, 10, Color("#6fa8ff"))
			Art.rr(ci, -26, -62, 16, 32, 5, Color("#bad9fa"))
			for x in [2, 27, 52]:
				Art.polyf(ci, [x, -54, x + 7, -48, x, -42, x - 7, -48], Color("#d4e7ff"))
			Art.rr(ci, -78, -22, 156, 6, 2, wood.lightened(0.24))
		"lamp":
			Art.ell(ci, 0, -3, 20, 5, Color("#6a7288"))
			Art.rr(ci, -3, -124, 6, 122, 2, Color("#6a7288"))
			Art.polyf(ci, [-14, -150, 14, -150, 24, -112, -24, -112], Color("#ffd93d"))
			Art.ell(ci, 0, -112, 24, 4, Color("#fff1b0"))
			Art.line(ci, 13, -110, 13, -92, wood, 1.7)
			Art.circ(ci, 13, -90, 3, wood)
		"plant":
			for a in [-0.9, -0.3, 0.3, 0.9]:
				ci.draw_set_transform_matrix(base * Transform2D(a, Vector2(0, -34)))
				Art.ell(ci, 0, -30, 11, 32, Color("#4fb86a"))
				Art.line(ci, 0, -6, 0, -48, Color("#38915e"), 2)
			ci.draw_set_transform_matrix(base)
			Art.polyf(ci, [-24, -40, 24, -40, 18, 0, -18, 0], Color("#d9774a"))
			Art.rr(ci, -27, -46, 54, 10, 4, Color("#e88a5c"))
		"clock":
			Art.circ(ci, 0, -250, 28, Color("#3d3d5c"))
			Art.circ(ci, 0, -250, 23, Color.WHITE)
			var m = G.save.clock
			var ha = TAU * (m / 720.0) - PI / 2
			var ma = TAU * (fmod(m, 60.0) / 60.0) - PI / 2
			Art.line(ci, 0, -250, cos(ha) * 12, -250 + sin(ha) * 12, Color("#3d3d5c"), 3.5)
			Art.line(ci, 0, -250, cos(ma) * 18, -250 + sin(ma) * 18, Color("#ff6b6b"), 2.5)
		"picture":
			Art.rr(ci, -44, -280, 88, 66, 5, Color("#e2b04a"))
			Art.rr(ci, -37, -273, 74, 52, 3, Color("#bfe9ff"))
			Art.polyf(ci, [-37, -221, -10, -252, 12, -232, 24, -244, 37, -221], Color("#6bcb77"))
			Art.circ(ci, 20, -260, 7, Color("#ffd93d"))
		"rug":
			Art.rr(ci, -105, -3, 210, 14, 7, Color("#ff8ac4"))
			Art.rr(ci, -90, 0, 180, 7, 3, Color("#ffd0e6"))
			for side in [-1, 1]:
				for y in [0, 5, 10]:
					Art.line(ci, side * 101, y, side * 110, y + 1, Color("#e79bb5"), 2)
		"toybox":
			Art.circ(ci, -20, -62, 16, Color("#ff6b6b"))
			Art.circ(ci, 18, -58, 12, Color("#4d96ff"))
			Art.rr(ci, -52, -52, 104, 52, 8, Color("#ffd166"))
			Art.rr(ci, -56, -58, 112, 14, 6, Color("#f2b84b"))
			Art.star(ci, 0, -22, 12, Color.WHITE)
		"table":
			Art.rr(ci, -50, -58, 9, 58, 3, wood.darkened(0.15))
			Art.rr(ci, 41, -58, 9, 58, 3, wood.darkened(0.15))
			Art.rr(ci, -64, -66, 128, 13, 5, wood)
			Art.rr(ci, -8, -84, 16, 18, 4, Color("#4d96ff"))
			Art.circ(ci, 0, -92, 8, Color("#ff8ac4"))
		"beanbag":
			Art.ell(ci, 0, -28, 54, 30, Color("#9b5de5"))
			Art.ell(ci, -6, -44, 30, 16, Color("#b583f0"))
			ci.draw_polyline(Art.quad_pts(Vector2(-37, -39), Vector2(-18, -19), Vector2(34, -32)), Color("#8356b4"), 2, true)
		"sofa":
			Art.rr(ci, -84, -98, 168, 66, 18, Color("#e06767"))
			for x in [-73, 2]:
				Art.rr(ci, x, -92, 71, 44, 13, Color("#f18b86"))
				Art.circ(ci, x + 35, -76, 2.8, Color("#cc6d6c"))
			Art.rr(ci, -65, -81, 31, 30, 8, Color("#ffdfaa"))
			Art.polyf(ci, [-50, -74, -42, -66, -50, -58, -58, -66], Color("#e8a56e"))
			Art.rr(ci, -90, -52, 180, 52, 14, Color("#ff8a8a"))
			Art.rr(ci, -70, -62, 66, 24, 10, Color("#ffa3a3"))
			Art.rr(ci, 4, -62, 66, 24, 10, Color("#ffa3a3"))
			Art.rr(ci, -92, -70, 22, 64, 10, Color("#e06767"))
			Art.rr(ci, 70, -70, 22, 64, 10, Color("#e06767"))
		"bookshelf":
			Art.rr(ci, -58, -176, 116, 176, 6, wood)
			var cols = ["#ff6b6b", "#4d96ff", "#ffd93d", "#6bcb77", "#9b5de5", "#ff9f43"]
			for r in 3:
				Art.rr(ci, -50, -168 + r * 56, 100, 46, 3, wood.darkened(0.3))
				for k in 6:
					var bh = 30 + ((k * 7 + r * 5) % 4) * 4
					Art.rr(ci, -46 + k * 15.5, -122 + r * 56 - bh, 12, bh, 2, Color(cols[(k + r * 2) % 6]))
					ci.draw_rect(Rect2(-44 + k * 15.5, -119 + r * 56 - bh, 8, 3), Color("#fff0cb"))
		"fridge":
			Art.rr(ci, -42, -166, 84, 166, 10, Color("#e8f1f5"))
			Art.rr(ci, -42, -106, 84, 4, 0, Color("#c5d3da"))
			Art.rr(ci, 26, -150, 6, 30, 3, Color("#9fb0b9"))
			Art.rr(ci, 26, -92, 6, 40, 3, Color("#9fb0b9"))
			Art.rr(ci, -30, -146, 18, 14, 3, Color("#ffd93d"))
		"tv":
			Art.rr(ci, -54, -42, 108, 42, 6, wood.darkened(0.2))
			Art.rr(ci, -45, -33, 90, 21, 3, wood.darkened(0.44))
			Art.rr(ci, -37, -23, 37, 7, 2, Color("#c9a57c"))
			Art.rr(ci, 8, -23, 28, 7, 2, Color("#87a49d"))
			Art.rr(ci, -66, -126, 132, 82, 8, Color("#2b2b3a"))
			Art.rr(ci, -59, -119, 118, 68, 5, Color("#5cc8ff"))
			Art.circ(ci, 30, -98, 11, Color("#ffd93d"))
			Art.polyf(ci, [-59, -51, -30, -82, -4, -60, 14, -72, 40, -51], Color("#6bcb77"))
		"fishtank":
			Art.rr(ci, -50, -52, 100, 52, 6, wood)
			Art.rr(ci, -58, -122, 116, 72, 8, Color("#8ed8ff"))
			Art.rr(ci, -58, -122, 116, 10, 4, Color("#d6f3ff"))
			Art.ell(ci, -18, -86, 13, 8, Color("#ff9f43"))
			Art.polyf(ci, [-31, -86, -42, -94, -42, -78], Color("#ff9f43"))
			Art.ell(ci, 24, -70, 10, 6, Color("#ff6b6b"))
			Art.polyf(ci, [34, -70, 43, -76, 43, -64], Color("#ff6b6b"))
			Art.rr(ci, -6, -72, 5, 22, 2, Color("#4fb86a"))
			Art.circ(ci, -12, -87, 1.8, Art.DARK)
			Art.circ(ci, 19, -71, 1.5, Art.DARK)
			for bubble in [Vector2(-7,-98), Vector2(-3,-106), Vector2(9,-81)]:
				ci.draw_arc(bubble, 2.5, 0, TAU, 10, Color("#e2f8ff"), 1.3, true)
		"piano":
			Art.rr(ci, -74, -86, 148, 86, 8, Color("#3d3d5c"))
			Art.rr(ci, -66, -64, 132, 20, 3, Color.WHITE)
			for k in 10:
				Art.rr(ci, -57 + k * 13, -64, 5, 12, 1, Color("#2b2b3a"))
			Art.rr(ci, -40, -116, 80, 30, 4, Color("#fff7e0"))
		"toyball":
			Art.circ(ci, 0, -17, 17, Color("#ff6b6b"))
			Art.circ(ci, 0, -17, 8, Color.WHITE)
			Art.star(ci, 0, -17, 5.5, Color("#4d96ff"))
		"petbowl":
			Art.polyf(ci, [-30, -20, 30, -20, 23, 0, -23, 0], Color("#4d96ff"))
			Art.ell(ci, 0, -20, 28, 6.5, Color("#8d6748"))
			Art.circ(ci, -9, -22, 4.5, Color("#b07a4a"))
			Art.circ(ci, 7, -23, 4.5, Color("#b07a4a"))
			Art.txt(ci, "🦴", 0, -8, 13, Color.WHITE)
		"petbed":
			Art.ell(ci, 0, -13, 54, 17, Color("#9b5de5"))
			Art.ell(ci, 0, -18, 40, 11, Color("#d6c2ff"))
			Art.rr(ci, -54, -14, 108, 14, 7, Color("#9b5de5"))
		"cattree":
			Art.rr(ci, -8, -152, 16, 152, 4, Color("#d9b38c"))
			for y in range(-143, -12, 8):
				Art.line(ci, -7, y + 4, 7, y, Color("#bd916c"), 2)
			Art.rr(ci, -48, -10, 96, 10, 4, wood)
			Art.rr(ci, -46, -84, 64, 11, 5, Color("#9be3b0"))
			Art.rr(ci, -12, -160, 62, 12, 6, Color("#9be3b0"))
			Art.line(ci, 40, -148, 40, -124, Color("#8d6748"), 1.5)
			Art.circ(ci, 40, -118, 7, Color("#ff6b6b"))
		"desk":
			Art.rr(ci, -58, -58, 8, 58, 2, wood.darkened(0.15))
			Art.rr(ci, 20, -58, 40, 58, 4, wood.darkened(0.15))
			Art.circ(ci, 40, -38, 3, Color("#ffd93d"))
			Art.circ(ci, 40, -16, 3, Color("#ffd93d"))
			Art.rr(ci, -64, -66, 128, 11, 4, wood)
			Art.rr(ci, -34, -94, 46, 28, 3, Color("#3d3d5c"))
			Art.rr(ci, -31, -91, 40, 21, 2, Color("#8fd3ff"))
			Art.rr(ci, -40, -69, 58, 4, 2, Color("#9aa0a8"))
		"wardrobe":
			Art.rr(ci, -54, -186, 108, 186, 8, wood)
			Art.rr(ci, -47, -178, 44, 164, 4, wood.lightened(0.18))
			Art.rr(ci, 3, -178, 44, 164, 4, wood.lightened(0.18))
			Art.circ(ci, -8, -98, 4, Color("#ffd93d"))
			Art.circ(ci, 8, -98, 4, Color("#ffd93d"))
		"stars":
			var sc = ["#ffd93d", "#ff8ac4", "#8fd3ff"]
			for k in 6:
				var sx = -65.0 + k * 26.0
				var sy = -292.0 + sin(k * PI / 5.0) * 16.0
				if k < 5:
					Art.line(ci, sx, sy, sx + 26.0, -292.0 + sin((k + 1) * PI / 5.0) * 16.0, Color("#8a8aa0"), 1.5)
				Art.star(ci, sx, sy + 9, 9, Color(sc[k % 3]))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
