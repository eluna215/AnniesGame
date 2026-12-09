extends RefCounted
## Town buildings, windows, trees, and signs.

const Art = preload("res://scripts/draw/art.gd")


static func place_windows(b: Dictionary) -> Array:
	var d = G.place_dims(b)
	var out = []
	var cols = max(2, int((d.w - 40) / 85.0))
	var rows = 2 if d.h >= 230 else 1
	var cw = d.w / float(cols)
	for r in rows:
		for c in cols:
			var wx = b.x - d.w * 0.5 + cw * c + cw * 0.5
			var wy = G.GY - d.h + 38 + r * 88
			if rows == 2 and r == 1 and cols == 2:
				wx = b.x + (c * 2 - 1) * (d.w * 0.5 - 40)
			if rows == 2 and r == 1 and abs(wx - b.x) < 62:
				continue   # leave room for the door
			out.append({"x": wx - 24, "y": wy, "w": 48, "h": 52, "lit": (c * 7 + r * 13 + int(b.x)) % 3 != 0})
	return out


static func tree(ci: CanvasItem, x: float, y: float, s := 1.0) -> void:
	Art.rr(ci, x - 9 * s, y - 80 * s, 18 * s, 84 * s, 6 * s, Color("#9a6a42"))
	Art.circ(ci, x - 30 * s, y - 100 * s, 38 * s, Color("#5fbf74"))
	Art.circ(ci, x + 30 * s, y - 100 * s, 38 * s, Color("#5fbf74"))
	Art.circ(ci, x, y - 138 * s, 46 * s, Color("#74d089"))


static func sign_board(ci: CanvasItem, x: float, y: float, label: String, size := 17) -> void:
	var tw = Art.txt_w(label, size) + 28
	Art.rr(ci, x - tw * 0.5, y - 18 + 3, tw, 36, 12, Color(0, 0, 0, 0.15))
	Art.rr(ci, x - tw * 0.5, y - 18, tw, 36, 12, Color.WHITE)
	Art.txt(ci, label, x, y, size, Color("#444455"))


static func draw_place(ci: CanvasItem, b: Dictionary, locked: bool) -> void:
	var gy = G.GY
	if b.id == "park":
		Art.ell(ci, b.x, gy + 6, b.w * 0.5, 30, Color("#7fd18b"))
		tree(ci, b.x - 160, gy, 1.1)
		tree(ci, b.x + 165, gy, 0.95)
		# bench
		Art.rr(ci, b.x - 110, gy - 40, 90, 10, 4, Color("#c98f5a"))
		Art.rr(ci, b.x - 110, gy - 66, 90, 10, 4, Color("#c98f5a"))
		Art.rr(ci, b.x - 102, gy - 40, 8, 40, 2, Color("#8d6748"))
		Art.rr(ci, b.x - 36, gy - 40, 8, 40, 2, Color("#8d6748"))
		# fountain
		Art.rr(ci, b.x + 40, gy - 26, 90, 26, 10, Color("#c9d3e0"))
		Art.rr(ci, b.x + 48, gy - 34, 74, 12, 6, Color("#8ed8ff"))
		Art.rr(ci, b.x + 80, gy - 70, 10, 40, 4, Color("#c9d3e0"))
		Art.circ(ci, b.x + 85, gy - 76, 9, Color("#8ed8ff"))
		Art.rr(ci, b.x - 4, gy - 120, 8, 120, 3, Color("#8d6748"))
		sign_board(ci, b.x, gy - 130, "🌳 Park")
		return
	if b.id == "beach":
		# the sea, then sand in front of it
		Art.rr(ci, b.x - 230, gy - 74, 460, 90, 22, Color("#5cc8ff"))
		for k in 5:
			Art.ell(ci, b.x - 180 + k * 90, gy - 68, 38, 7, Color("#bfeaff"))
		Art.ell(ci, b.x, gy + 8, b.w * 0.5, 36, Color("#ffe8a8"))
		# palm tree
		Art.line(ci, b.x - 160, gy, b.x - 148, gy - 132, Color("#b07a4a"), 13)
		for a in [-2.75, -2.1, -1.2, -0.45]:
			Art.line(ci, b.x - 148, gy - 132, b.x - 148 + cos(a) * 66, gy - 132 + sin(a) * 40, Color("#5fbf74"), 13)
		Art.circ(ci, b.x - 144, gy - 126, 7, Color("#8d6748"))
		# beach umbrella
		Art.line(ci, b.x + 130, gy, b.x + 130, gy - 112, Color("#8d6748"), 5)
		Art.poly(ci, Art.arc_pts(b.x + 130, gy - 104, 64, PI, TAU, 16), Color("#ff6b6b"))
		Art.poly(ci, Art.arc_pts(b.x + 130, gy - 104, 64, PI * 1.33, PI * 1.67, 8), Color.WHITE)
		Art.polyf(ci, [b.x + 98, gy - 104, b.x + 162, gy - 104, b.x + 130, gy - 106], Color.WHITE)
		# sandcastle
		Art.rr(ci, b.x + 20, gy - 34, 54, 36, 4, Color("#f2d08a"))
		Art.rr(ci, b.x + 12, gy - 52, 18, 54, 3, Color("#f2d08a"))
		Art.rr(ci, b.x + 64, gy - 52, 18, 54, 3, Color("#f2d08a"))
		Art.line(ci, b.x + 47, gy - 34, b.x + 47, gy - 62, Color("#8d6748"), 2)
		Art.polyf(ci, [b.x + 47, gy - 62, b.x + 62, gy - 56, b.x + 47, gy - 50], Color("#4d96ff"))
		Art.rr(ci, b.x - 4, gy - 128, 8, 128, 3, Color("#8d6748"))
		sign_board(ci, b.x, gy - 138, "🔒 Beach" if locked else "🏖️ Beach")
		return
	if b.id == "dance":
		var steel = Color("#55607a")
		# speakers
		for i in [-1, 1]:
			Art.rr(ci, b.x + i * 178 - 24, gy - 112, 48, 116, 8, Color("#3d3d5c"))
			Art.circ(ci, b.x + i * 178, gy - 82, 15, Color("#6a6a8a"))
			Art.circ(ci, b.x + i * 178, gy - 36, 19, Color("#6a6a8a"))
			Art.rr(ci, b.x + i * 146 - 4, gy - 206, 8, 210, 3, steel)
		Art.rr(ci, b.x - 152, gy - 210, 304, 10, 4, steel)
		# disco ball
		Art.line(ci, b.x, gy - 204, b.x, gy - 186, steel, 3)
		Art.circ(ci, b.x, gy - 166, 22, Color("#c9d3e0"))
		Art.circ(ci, b.x - 7, gy - 173, 5, Color.WHITE)
		Art.circ(ci, b.x + 8, gy - 160, 4, Color("#e9eef5"))
		# the floor
		Art.rr(ci, b.x - 168, gy - 22, 336, 30, 8, Color("#4a4a6a"))
		for k in 8:
			Art.rr(ci, b.x - 160 + k * 40, gy - 18, 36, 20, 4, Color("#7a7a9a") if k % 2 == 0 else Color("#63637f"))
		sign_board(ci, b.x, gy - 232, "💃 Dance Floor")
		return
	if b.id == "track":
		# grandstand
		Art.rr(ci, b.x - 215, gy - 118, 170, 122, 10, Color("#c9d3e0"))
		for r in 3:
			Art.rr(ci, b.x - 207, gy - 104 + r * 36, 154, 26, 6, Color("#8fb8de"))
			for k in 6:
				Art.circ(ci, b.x - 192 + k * 25, gy - 96 + r * 36, 8, Color(["#ff6b6b", "#ffd93d", "#6bcb77", "#9b5de5", "#ff9f43", "#4d96ff"][(k + r * 2) % 6]))
		Art.polyf(ci, [b.x - 225, gy - 118, b.x - 35, gy - 118, b.x - 50, gy - 140, b.x - 210, gy - 140], Color("#ff6b6b"))
		# start arch with a checkered banner
		Art.rr(ci, b.x + 6, gy - 190, 12, 194, 4, Color("#55607a"))
		Art.rr(ci, b.x + 198, gy - 190, 12, 194, 4, Color("#55607a"))
		for k in 9:
			for r in 2:
				ci.draw_rect(Rect2(b.x + 18 + k * 20, gy - 186 + r * 18, 20.5, 18), Art.DARK if (k + r) % 2 == 0 else Color.WHITE)
		# the track surface and a stack of tires
		Art.rr(ci, b.x - 20, gy - 12, 250, 22, 8, Color("#6f7480"))
		for k in 5:
			Art.rr(ci, b.x - 4 + k * 46, gy - 4, 24, 6, 3, Color(1, 1, 1, 0.7))
		for k in 3:
			Art.rr(ci, b.x + 150, gy - 34 - k * 16, 44, 16, 8, Art.DARK)
			Art.rr(ci, b.x + 162, gy - 30 - k * 16, 20, 7, 3, Color("#6a6a8a"))
		sign_board(ci, b.x + 108, gy - 212, "🏁 Race Track")
		return
	var d = G.place_dims(b)
	var x = b.x - d.w * 0.5
	var y = gy - d.h
	var col = Color("#b9bfcc") if locked else Color(d.color)
	var trim = col.lerp(Color("#514050"), 0.56)
	var ivory = Color("#fff2d8")
	Art.rr(ci, x, y, d.w, d.h + 9, 5, col)
	var residential = b.id == "home" or b.has("house")
	if residential:
		for board_y in range(22, int(d.h) - 14, 19):
			ci.draw_rect(Rect2(x + 8, y + board_y, d.w - 16, 2), col.darkened(0.08))
	for side_x in [x + 4, x + d.w - 15]:
		ci.draw_rect(Rect2(side_x, y + 8, 11, d.h - 8), col.lightened(0.22))
	ci.draw_rect(Rect2(x, gy - 14, d.w, 18), col.darkened(0.21))
	if d.roof == "tri":
		Art.rr(ci, x + 41, y - 54, 24, 62, 2, trim)
		Art.rr(ci, x + 37, y - 58, 32, 8, 2, trim.lightened(0.22))
		Art.polyf(ci, [x - 13, y + 14, b.x, y - 67, x + d.w + 13, y + 14], ivory)
		Art.polyf(ci, [x - 18, y + 7, b.x, y - 76, x + d.w + 18, y + 7], trim)
		Art.polyf(ci, [b.x - 76, y + 7, b.x, y - 41, b.x + 76, y + 7], col.lightened(0.24))
	elif d.h >= 230:
		ci.draw_rect(Rect2(x, y + 108, d.w, 6), col.lightened(0.32))
	if d.roof == "flat":
		Art.rr(ci, x - 10, y - 16, d.w + 20, 30, 10, col.darkened(0.2))
		Art.rr(ci, x - 13, y - 19, d.w + 26, 8, 3, trim)
		ci.draw_rect(Rect2(x - 5, y + 7, d.w + 10, 5), ivory)
	elif d.roof == "awning":
		var n = int((d.w + 20) / 28.0)
		var sw = (d.w + 20) / float(n)
		for k in n:
			var stripe = ivory if k % 2 == 0 else trim
			var sx = x - 10 + k * sw
			Art.polyf(ci, [sx + 6, y - 23, sx + sw + 6, y - 23, sx + sw, y + 5, sx, y + 5], stripe)
			Art.rr(ci, sx, y + 2, sw, 14, 6, stripe.darkened(0.08))
	for w in place_windows(b):
		Art.rr(ci, w.x - 5, w.y - 5, w.w + 10, w.h + 10, 10, Color.WHITE)
		_window_glass(ci, w, Color("#83c9dc"))
		Art.rr(ci, w.x - 8, w.y + w.h + 4, w.w + 16, 7, 3, col.darkened(0.2))
		if residential and d.roof == "tri":
			for sprig in 5:
				var stem_x = w.x + 4 + sprig * 10
				var stem_y = w.y + w.h + 3 - (sprig % 2) * 3
				Art.ell(ci, stem_x, stem_y, 5, 4, Color("#638e70"))
				if sprig % 2 == 1:
					Art.circ(ci, stem_x, stem_y - 3, 3.4, Color("#ffdf92"))
			Art.rr(ci, w.x - 4, w.y + w.h + 3, w.w + 8, 9, 2, Color("#a96d57"))
	Art.rr(ci, b.x - 38, gy - 104, 76, 106, 5, ivory)
	Art.rr(ci, b.x - 32, gy - 99, 64, 99, 3, trim)
	Art.rr(ci, b.x - 24, gy - 91, 48, 37, 3, Color("#aedee5"))
	ci.draw_rect(Rect2(b.x - 2, gy - 91, 4, 37), trim)
	Art.rr(ci, b.x - 24, gy - 44, 48, 34, 3, trim.darkened(0.21))
	Art.rr(ci, b.x - 21, gy - 41, 42, 28, 2, trim.lightened(0.11))
	Art.circ(ci, b.x + 21, gy - 49, 4.5, Color("#ffda83"))
	Art.rr(ci, b.x - 45, gy, 90, 7, 3, ivory)
	sign_board(ci, b.x, y - (16 if d.roof == "tri" else 1), ("🔒 " if locked else b.icon + " ") + b.name)


static func _window_glass(ci: CanvasItem, w: Dictionary, glass: Color) -> void:
	Art.rr(ci, w.x, w.y, w.w, w.h, 4, glass)
	Art.polyf(ci, [w.x + 6, w.y + 5, w.x + 20, w.y + 5, w.x + 5, w.y + 24, w.x + 5, w.y + 8], glass.lightened(0.36))
	ci.draw_rect(Rect2(w.x + w.w * 0.5 - 2, w.y, 4, w.h), Color("#fff2d8"))
	ci.draw_rect(Rect2(w.x, w.y + 19, w.w, 4), Color("#fff2d8"))


static func draw_place_lights(ci: CanvasItem, b: Dictionary) -> void:
	if b.roof == "none":
		return
	for w in place_windows(b):
		if w.lit:
			Art.rr(ci, w.x - 8, w.y - 8, w.w + 16, w.h + 16, 12, Color(1, 0.9, 0.45, 0.25))
			_window_glass(ci, w, Color("#ffce73"))
