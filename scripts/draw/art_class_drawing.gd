extends RefCounted
## Picture outlines, painting tools, and the scrapbook page format.

const Art = preload("res://scripts/draw/art.gd")


# --- Line drawings ---
# The pictures for tracing and dot-to-dot. Each has one outline that goes all the way round
# (its corners are the numbered dots) and a few extra lines for the details.
# They are designed in a 100 x 100 box and stored already scaled up to the paper.

class Pics:
	const S := 3.6
	const M := 36.0
	static var cache := []

	static func pv(a: Array) -> PackedVector2Array:
		var out = PackedVector2Array()
		for i in range(0, a.size(), 2):
			out.append(Vector2(a[i] * S + M, a[i + 1] * S + M))
		return out

	static func ring(x: float, y: float, r: float, n := 14) -> PackedVector2Array:
		var out = PackedVector2Array()
		for i in n + 1:
			var a = TAU * i / float(n)
			out.append(Vector2((x + cos(a) * r) * S + M, (y + sin(a) * r) * S + M))
		return out

	## out: the outline as a flat list. ex: the detail lines, each a flat list, or ["o", x, y, r] for a circle.
	static func add(n: String, col: String, out: Array, ex: Array) -> void:
		var e = []
		for s in ex:
			if typeof(s[0]) == TYPE_STRING:
				e.append(ring(s[1], s[2], s[3]))
			else:
				e.append(pv(s))
		cache.append({"n": n, "col": col, "out": pv(out), "ex": e})

	static func all() -> Array:
		if not cache.is_empty():
			return cache
		var star = []
		for i in 10:
			var a = -PI * 0.5 + i * PI / 5.0
			var r = 46.0 if i % 2 == 0 else 20.0
			star.append_array([50 + cos(a) * r, 54 + sin(a) * r])
		add("Star", "#ffd93d", star, [])
		add("House", "#ffb86b", [50, 8, 92, 42, 80, 42, 80, 92, 20, 92, 20, 42, 8, 42],
			[[42, 92, 42, 64, 58, 64, 58, 92], [62, 50, 76, 50, 76, 64, 62, 64, 62, 50], [24, 50, 38, 50, 38, 64, 24, 64, 24, 50]])
		add("Fish", "#ff9f43", [10, 50, 22, 34, 42, 26, 62, 32, 76, 46, 92, 30, 92, 70, 76, 54, 62, 68, 42, 74, 22, 66],
			[["o", 26, 46, 3], [40, 36, 35, 50, 40, 64]])
		var heart = []
		for i in 16:
			var a = TAU * i / 16.0
			heart.append_array([50 + 2.7 * 16.0 * pow(sin(a), 3.0), 46 - 2.7 * (13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))])
		add("Heart", "#ff8ac4", heart, [])
		add("Sailing boat", "#4d96ff", [8, 60, 46, 60, 46, 12, 82, 52, 50, 52, 50, 60, 92, 60, 78, 84, 22, 84],
			[[4, 94, 16, 90, 28, 94, 40, 90, 52, 94, 64, 90, 76, 94, 88, 90, 96, 94]])
		add("Rocket", "#ff6b6b", [50, 4, 66, 28, 66, 64, 84, 86, 62, 78, 38, 78, 16, 86, 34, 64, 34, 28],
			[["o", 50, 40, 8], [42, 78, 50, 96, 58, 78]])
		add("Pine tree", "#6bcb77", [50, 6, 72, 34, 60, 34, 80, 60, 64, 60, 86, 84, 56, 84, 56, 96, 44, 96, 44, 84, 14, 84, 36, 60, 20, 60, 40, 34, 28, 34], [])
		add("Cat", "#f2a65a", [14, 10, 36, 28, 64, 28, 86, 10, 88, 52, 76, 78, 50, 90, 24, 78, 12, 52],
			[["o", 36, 50, 5], ["o", 64, 50, 5], [46, 62, 54, 62, 50, 68, 46, 62], [30, 66, 10, 62], [30, 70, 10, 76], [70, 66, 90, 62], [70, 70, 90, 76]])
		add("Butterfly", "#b583f0", [50, 30, 62, 10, 86, 8, 94, 30, 78, 48, 92, 66, 82, 88, 62, 84, 50, 62, 38, 84, 18, 88, 8, 66, 22, 48, 6, 30, 14, 8, 38, 10],
			[[50, 26, 50, 68], [50, 26, 42, 12], [50, 26, 58, 12]])
		var flower = []
		for i in 12:
			var a = -PI * 0.5 + i * PI / 6.0
			var r = 36.0 if i % 2 == 0 else 20.0
			flower.append_array([50 + cos(a) * r, 40 + sin(a) * r])
		add("Flower", "#ff8ac4", flower, [["o", 50, 40, 10], [50, 76, 50, 98], [50, 90, 66, 82, 64, 92, 50, 90]])
		add("Car", "#ff6b6b", [6, 70, 6, 52, 24, 48, 34, 28, 68, 28, 80, 48, 94, 52, 94, 70],
			[["o", 28, 72, 10], ["o", 72, 72, 10], [38, 34, 50, 34, 50, 48, 30, 48, 38, 34], [54, 34, 66, 34, 74, 48, 54, 48, 54, 34]])
		add("Crown", "#ffd93d", [10, 84, 6, 30, 28, 54, 50, 16, 72, 54, 94, 30, 90, 84],
			[["o", 50, 68, 5], ["o", 28, 70, 4], ["o", 72, 70, 4]])
		add("Mushroom", "#ff6b6b", [8, 54, 14, 32, 30, 16, 50, 10, 70, 16, 86, 32, 92, 54, 62, 54, 66, 90, 34, 90, 38, 54],
			[["o", 34, 34, 6], ["o", 60, 28, 7], ["o", 72, 44, 4]])
		add("Ice cream", "#ffb0cf", [30, 50, 24, 36, 30, 20, 42, 10, 58, 10, 70, 20, 76, 36, 70, 50, 50, 96],
			[[30, 50, 70, 50], [37, 64, 62, 66], [43, 78, 57, 80]])
		add("Apple", "#ff6b6b", [50, 24, 62, 16, 78, 18, 90, 34, 90, 56, 80, 78, 64, 90, 50, 86, 36, 90, 20, 78, 10, 56, 10, 34, 22, 18, 38, 16],
			[[50, 24, 54, 8], [54, 12, 68, 4, 62, 16, 54, 12]])
		var moon = []
		for i in 10:
			var a = deg_to_rad(lerp(49.5, 310.5, i / 9.0))
			moon.append_array([46 + cos(a) * 40.0, 50 + sin(a) * 40.0])
		for i in range(1, 6):
			var a = deg_to_rad(lerp(288.2, 71.8, i / 6.0))
			moon.append_array([62 + cos(a) * 32.0, 50 + sin(a) * 32.0])
		add("Moon", "#fff3a6", moon, [])
		add("Umbrella", "#4d96ff", [6, 52, 14, 30, 30, 14, 50, 8, 70, 14, 86, 30, 94, 52, 80, 46, 66, 52, 50, 46, 34, 52, 20, 46],
			[[50, 46, 50, 88, 46, 94, 40, 94, 38, 88]])
		add("Gem", "#8fd3ff", [30, 14, 70, 14, 92, 40, 50, 92, 8, 40],
			[[8, 40, 92, 40], [30, 14, 38, 40, 50, 92], [70, 14, 62, 40, 50, 92]])
		var balloon = []
		for i in 12:
			var a = -PI * 0.5 + TAU * i / 12.0
			balloon.append_array([50 + cos(a) * 30.0, 40 + sin(a) * 36.0])
		add("Balloon", "#9b5de5", balloon, [[46, 76, 54, 76, 50, 82, 46, 76], [50, 82, 46, 90, 54, 96]])
		add("Kite", "#6bcb77", [50, 4, 84, 40, 50, 78, 16, 40],
			[[50, 4, 50, 78], [16, 40, 84, 40], [50, 78, 44, 86, 54, 92, 46, 98]])
		return cache

	static func find(n: String) -> Dictionary:
		for p in all():
			if p.n == n:
				return p
		return {}

	static func closed(p: PackedVector2Array) -> PackedVector2Array:
		var out = p.duplicate()
		out.append(p[0])
		return out


# --- Paper and paint ---
# A finished picture ("page") is kept small: every brush stroke is a colour, a width and its
# points, two bytes a point. That is what goes into the scrapbook in the save file.

class Easel:
	const P := 432.0        # the paper is this big, in game units

	# The paint colours. A kept picture remembers a colour by its place in this list, so
	# new colours may be added at the end but these must stay where they are.
	const COLS := ["#2b2b3a", "#ff6b6b", "#ff9f43", "#ffd93d", "#6bcb77", "#22b8a0", "#4d96ff", "#9b5de5", "#ff8ac4", "#8d6748", "#9aa7b8", "#ffffff"]

	## All the brush strokes as one row of bytes. Each stroke is: colour, width, how many
	## points (two bytes), then the points at half size, x and y.
	static func pack(strokes: Array) -> PackedByteArray:
		var b = PackedByteArray()
		for s in strokes:
			var n = min(s.p.size(), 65535)
			b.append(max(0, COLS.find(s.c)))
			b.append(clampi(int(s.w), 1, 255))
			b.append(n & 255)
			b.append(n >> 8)
			for i in n:
				b.append(clampi(int(round(s.p[i].x * 0.5)), 0, 255))
				b.append(clampi(int(round(s.p[i].y * 0.5)), 0, 255))
		return b

	static func unpack(b) -> Array:
		var out = []
		if typeof(b) != TYPE_PACKED_BYTE_ARRAY:
			return out
		var i = 0
		while i + 4 <= b.size():
			var n = b[i + 2] + (b[i + 3] << 8)
			var p = PackedVector2Array()
			for k in n:
				var at = i + 4 + k * 2
				if at + 1 >= b.size():
					break
				p.append(Vector2(b[at] * 2.0, b[at + 1] * 2.0))
			out.append({"c": COLS[min(b[i], COLS.size() - 1)], "w": int(b[i + 1]), "p": p})
			i += 4 + n * 2
		return out

	static func tf(pts: PackedVector2Array, o: Vector2, k: float) -> PackedVector2Array:
		var out = PackedVector2Array()
		for p in pts:
			out.append(o + p * k)
		return out

	static func stroke(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
		if pts.is_empty():
			return
		if pts.size() > 1:
			ci.draw_polyline(pts, col, w, true)
		if w >= 7.0:
			# round joints, so a fat brush has no notches at the corners
			for p in pts:
				ci.draw_circle(p, w * 0.5, col)
		else:
			ci.draw_circle(pts[0], w * 0.5, col)
			ci.draw_circle(pts[pts.size() - 1], w * 0.5, col)

	## Draws a picture with its top left corner at o, k times its real size.
	## d: {k: paint|trace|dots, pic: name, f: fill colour, s: strokes, joined, guide}
	static func paint(ci: CanvasItem, o: Vector2, k: float, d: Dictionary, frame: Color) -> void:
		var pic: Dictionary = Pics.find(d.get("pic", ""))
		var fill: String = d.get("f", "")
		var dots = d.k == "dots" and d.get("joined", false) and not pic.is_empty()
		ci.draw_rect(Rect2(o, Vector2(P, P) * k), Color(fill) if (fill != "" and d.k != "dots") else Color.WHITE)
		if dots:
			Art.poly(ci, tf(pic.out, o, k), Color(fill) if fill != "" else Color(pic.col).lightened(0.6))
		if d.get("guide", false) and not pic.is_empty():
			ci.draw_polyline(tf(Pics.closed(pic.out), o, k), Color("#cdd3e2"), 7.0 * k, true)
			for e in pic.ex:
				ci.draw_polyline(tf(e, o, k), Color("#cdd3e2"), 7.0 * k, true)
		for s in d.s:
			stroke(ci, tf(s.p, o, k), Color(s.c), s.w * k)
		if dots:
			stroke(ci, tf(Pics.closed(pic.out), o, k), Art.DARK, max(2.0, 5.0 * k))
			for e in pic.ex:
				stroke(ci, tf(e, o, k), Art.DARK, max(1.5, 4.0 * k))
		# the mount hides any paint that went over the edge
		var e_ = 15.0 * k
		var sz = P * k
		ci.draw_rect(Rect2(o.x - e_, o.y - e_, sz + e_ * 2, e_), frame)
		ci.draw_rect(Rect2(o.x - e_, o.y + sz, sz + e_ * 2, e_), frame)
		ci.draw_rect(Rect2(o.x - e_, o.y, e_, sz), frame)
		ci.draw_rect(Rect2(o.x + sz, o.y, e_, sz), frame)
		ci.draw_rect(Rect2(o, Vector2(sz, sz)), Color("#8a8aa0"), false, max(1.5, 3.0 * k))

	## Draws a page out of the scrapbook.
	static func draw_page(ci: CanvasItem, page: Dictionary, x: float, y: float, size: float, frame: Color) -> void:
		paint(ci, Vector2(x, y), size / P, {"k": page.get("k", "paint"), "pic": page.get("pic", ""), "f": page.get("f", ""),
			"s": unpack(page.get("s")), "joined": true, "guide": false}, frame)
