extends RefCounted
## Art class (free painting, tracing a picture, dot-to-dot) and the architect's bridge job.
## Same rules as games.gd: each game is a small class with init / update / draw / down / move / up.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"art_paint", "art_trace", "art_dots":
			return Studio.new(id.substr(4))
		"architect":
			return Architect.new()
	return null


# ------------------------------------------------------------ line drawings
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


# ---------------------------------------------------------- paper and paint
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


# ------------------------------------------------------------- art class
# Three ways to make a picture: paint whatever you like, trace over a faint drawing, or join
# the numbered dots and colour in what appears. There is no clock. When the picture is
# finished the player chooses whether it goes into the scrapbook at home.

class Studio extends Games.Game:
	const P := 432.0
	const COLS := Easel.COLS
	const SIZES := [6, 14, 28]
	const MAX_INK := 3000       # how much paint fits on one page, in bytes of the save
	const IDEAS := ["a rainbow", "your pet", "a big sun", "your house", "a flower garden", "a rocket in space", "the sea",
		"your family", "a silly monster", "a birthday cake", "an apple tree", "a rainy day", "a castle", "a robot",
		"your favourite food", "a snowman", "a fish tank", "a hot air balloon", "a dinosaur", "a train", "a pirate ship",
		"the night sky", "a big truck", "a friendly dragon"]
	var mode := "paint"
	var pic := {}
	var idea := ""
	var strokes := []       # [{c, w, p}]
	var bin := []           # what Clear took away, so Undo can bring it back
	var cur = null
	var col := 6
	var size := 1
	var fill := ""
	var pts := 0
	var dots := PackedVector2Array()
	var at := 0             # how many dots are joined so far
	var joined := false
	var finger = null
	var guide := PackedVector2Array()
	var covered := PackedByteArray()
	var cover := 0.0
	var glow := 0.0

	func _init(m: String) -> void:
		mode = m
		art = true
		job = false
		no_timer = true
		fun = 25
		pay = 2.0
		max_pay = 20
		match m:
			"paint":
				title = "Painting"
				how = "Paint anything you like! Pick a colour and a brush, then draw on the paper with your finger.\nTap Finished when your picture is ready. There is no clock."
			"trace":
				title = "Trace a Picture"
				how = "A faint picture is on the paper. Pick a colour and go over its lines with your finger.\nThe more of the lines you trace, the more stars you earn. Tap Finished when you are done."
			"dots":
				title = "Dot to Dot"
				how = "Start at dot number 1 and join the dots in order: 1, 2, 3... A picture appears!\nThen colour it in and tap Finished."

	func init() -> void:
		var all = Pics.all()
		match mode:
			"paint":
				idea = IDEAS[Games.Bag.next("art_idea", IDEAS.size())]
			"trace":
				pic = all[Games.Bag.next("art_trace", all.size())]
				for line in [Pics.closed(pic.out)] + pic.ex:
					for i in range(1, line.size()):
						var n = int(ceil(line[i - 1].distance_to(line[i]) / 10.0))
						for k in n:
							guide.append(line[i - 1].lerp(line[i], k / float(n)))
				covered.resize(guide.size())
			"dots":
				pic = all[Games.Bag.next("art_dots", all.size())]
				# the same picture still starts at a different corner, and can go round either way
				var n = pic.out.size()
				var s = randi() % n
				var dir = 1 if randf() < 0.5 else -1
				for i in n:
					dots.append(pic.out[posmod(s + dir * i, n)])
		col = 1 + randi() % 8

	# ---- where things are

	var stacked := false

	func o() -> Vector2:
		return Vector2(cx() - (P * 0.5 if stacked else 330.0), 76.0)
	func panel_x() -> float:
		return cx() - 215.0 if stacked else cx() + 122.0
	func swatch(i: int) -> Dictionary:
		return {"x": panel_x() + (i % 4) * 52.0, "y": (596.0 if stacked else 132.0) + (i / 4) * 52.0, "w": 46.0, "h": 46.0}
	func size_rect(i: int) -> Dictionary:
		return {"x": panel_x() + (228 if stacked else 0) + i * 70.0, "y": 596.0 if stacked else 292.0, "w": 62.0, "h": 46.0}
	func tool_rect(i: int) -> Dictionary:
		return {"x": panel_x() + (228 if stacked else 0) + i * 70.0, "y": 652.0 if stacked else 348.0, "w": 62.0, "h": 46.0}
	func done_rect() -> Dictionary:
		return {"x": panel_x() + (228 if stacked else 0), "y": 714.0 if stacked else 450.0, "w": 202.0, "h": 54.0}

	## How much room the paint on the paper takes up when it is kept.
	func ink() -> int:
		return pts * 2 + strokes.size() * 4

	## Nothing at all has been made yet.
	func blank() -> bool:
		return strokes.is_empty() and fill == "" and not joined

	## The picture as it is kept in the scrapbook.
	func page() -> Dictionary:
		var name = "My painting"
		if mode == "trace":
			name = "I traced: " + pic.n
		elif mode == "dots":
			name = "Dot to dot: " + pic.n
		return {"k": mode, "pic": pic.get("n", ""), "f": fill, "s": Easel.pack(strokes), "n": name}

	func update(dt: float) -> void:
		glow = max(0.0, glow - dt)

	# ---- input

	func down(x: float, y: float) -> void:
		for i in COLS.size():
			if Art.hit(swatch(i), x, y):
				col = i
				Snd.sfx("pop")
				return
		for i in 3:
			if Art.hit(size_rect(i), x, y):
				size = i
				Snd.sfx("pop")
				return
			if Art.hit(tool_rect(i), x, y):
				_tool(i)
				return
		if Art.hit(done_rect(), x, y):
			_finish()
			return
		var p = Vector2(x, y) - o()
		if p.x < 0.0 or p.y < 0.0 or p.x > P or p.y > P:
			return
		if mode == "dots" and not joined:
			finger = p
			_dot(p)
			return
		if ink() >= MAX_INK:
			bad(x, y - 30, "The page is full of paint!")
			return
		bin = []
		cur = {"c": COLS[col], "w": SIZES[size], "p": PackedVector2Array([p])}
		motion.play(&"ink", Vector2(x,y), Color(COLS[col]), 0.28)
		strokes.append(cur)
		pts += 1

	func move(x: float, y: float) -> void:
		var p = (Vector2(x, y) - o()).clamp(Vector2.ZERO, Vector2(P, P))
		if mode == "dots" and not joined:
			if finger != null:
				finger = p
				_dot(p)
			return
		if cur == null or ink() >= MAX_INK:
			return
		var line: PackedVector2Array = cur.p
		if p.distance_to(line[line.size() - 1]) >= max(5.0, cur.w * 0.35):
			line.append(p)
			cur.p = line
			pts += 1

	func up() -> void:
		finger = null
		if cur != null:
			cur = null
			if mode == "trace":
				recount()

	func _dot(p: Vector2) -> void:
		if at < dots.size() and p.distance_to(dots[at]) < 26.0:
			# Overlapping touch radii should always belong to the closest numbered point.
			var distance := p.distance_squared_to(dots[at])
			for i in dots.size():
				if i != at and p.distance_squared_to(dots[i]) <= distance:
					return
			motion.play(&"ink", o()+dots[at], Color("#31a795"), 0.32)
			at += 1
			Snd.sfx("pop")
			if at >= dots.size():
				joined = true
				finger = null
				glow = 1.6
				Snd.sfx("picture_complete")
				pop(o().x + P * 0.5, o().y + 60.0, "It's a %s! ⭐" % pic.n.to_lower(), Color("#ffd93d"))

	func _tool(i: int) -> void:
		match i:
			0:  # undo: the last brush stroke, or the Clear that was just tapped
				if strokes.is_empty() and not bin.is_empty():
					strokes = bin
					bin = []
				elif not strokes.is_empty():
					strokes.pop_back()
				else:
					fill = ""
			1:  # fill: the whole paper, or the whole dot-to-dot picture
				if mode == "dots" and not joined:
					return
				fill = COLS[col]
			2:  # clear
				if not strokes.is_empty():
					bin = strokes
					strokes = []
				fill = ""
		Snd.sfx("pop")
		pts = 0
		for s in strokes:
			pts += s.p.size()
		if mode == "trace":
			recount()

	## How much of the faint picture has paint on it.
	func recount() -> void:
		var hits = 0
		for g in guide.size():
			covered[g] = 0
			for s in strokes:
				var reach = pow(15.0 + s.w * 0.5, 2.0)
				for p in s.p:
					if guide[g].distance_squared_to(p) < reach:
						covered[g] = 1
						break
				if covered[g] == 1:
					break
			hits += covered[g]
		cover = hits / float(max(1, guide.size()))

	func _finish() -> void:
		match mode:
			"paint":
				score = min(8, strokes.size()) + (2 if fill != "" else 0)
			"trace":
				score = int(round(min(1.0, cover / 0.9) * 10.0))
			"dots":
				score = (6 if joined else int(6.0 * at / max(1, dots.size()))) + min(4, strokes.size() + (1 if fill != "" else 0))
		over = true

	# ---- drawing

	func draw(ci: CanvasItem) -> void:
		var back = Color("#f3e9d8")
		bg(ci, back)
		var O = o()
		Art.rr(ci, O.x - 14, O.y - 8, P + 28, P + 28, 10, Color(0, 0, 0, 0.08))
		Easel.paint(ci, O, 1.0, {"k": mode, "pic": pic.get("n", ""), "f": fill, "s": strokes, "joined": joined, "guide": mode == "trace"}, back)
		if mode == "dots" and not joined:
			_draw_dots(ci, O)
		if glow > 0.0:
			for i in 8:
				var a = TAU * i / 8.0 + t
				var p = O + Vector2(P * 0.5, P * 0.5) + Vector2.from_angle(a) * (60.0 + (1.6 - glow) * 120.0)
				if glow * 12.0 > 2.0:
					Art.star(ci, p.x, p.y, glow * 12.0, Color(1.0, 0.85, 0.3, min(1.0, glow)))
		_draw_panel(ci)
		var feet := Vector2(panel_x() + 30, 870) if stacked else Vector2(O.x - 77, 500)
		painter(ci, feet, 0.54 if stacked else 0.78, Color(COLS[col]), cur != null or finger != null)

	func _draw_dots(ci: CanvasItem, O: Vector2) -> void:
		var mid = Vector2(P * 0.5, P * 0.5)
		for i in range(1, at):
			Art.line(ci, O.x + dots[i - 1].x, O.y + dots[i - 1].y, O.x + dots[i].x, O.y + dots[i].y, Art.DARK, 5)
		if finger != null and at > 0 and at < dots.size():
			Art.line(ci, O.x + dots[at - 1].x, O.y + dots[at - 1].y, O.x + finger.x, O.y + finger.y, Color("#8a8aa0"), 4)
		for i in dots.size():
			var p = O + dots[i]
			var nxt = i == at
			if nxt:
				Art.circ(ci, p.x, p.y, 17.0 + sin(t * 6.0) * 3.0, Color(0.42, 0.8, 0.47, 0.4))
			Art.circ(ci, p.x, p.y, 8.0 if nxt else 6.0, Color("#3fae55") if nxt else (Art.DARK if i < at else Color("#4d96ff")))
			var lp = p + (dots[i] - mid).normalized() * 21.0
			Art.txt(ci, str(i + 1), lp.x, lp.y, 17, Color("#3fae55") if nxt else Color("#444455"))

	func _draw_panel(ci: CanvasItem) -> void:
		var x0 = panel_x()
		var mx = cx() if stacked else x0 + 101.0
		var offset := 454.0 if stacked else 0.0
		var grey = Color("#8a8aa0")
		var ink = Color("#444455")
		match mode:
			"paint":
				Art.txt(ci, "Need an idea? Paint", mx, 88 + offset, 17, grey)
				Art.txt(ci, idea, mx, 110 + offset, 20, ink)
			"trace":
				Art.txt(ci, "Go over the lines", mx, 88 + offset, 17, grey)
				Art.txt(ci, pic.n, mx, 110 + offset, 20, ink)
			"dots":
				if joined:
					Art.txt(ci, "It's a %s!" % pic.n.to_lower(), mx, 88 + offset, 19, ink)
					Art.txt(ci, "Now colour it in", mx, 110 + offset, 17, grey)
				else:
					Art.txt(ci, "Join the dots", mx, 88 + offset, 17, grey)
					Art.txt(ci, "Next: %d of %d" % [at + 1, dots.size()], mx, 110 + offset, 20, ink)
		var dim = mode == "dots" and not joined
		for i in COLS.size():
			var r = swatch(i)
			if i == col:
				Art.rr(ci, r.x - 4, r.y - 4, r.w + 8, r.h + 8, 14, ink)
			Art.rr(ci, r.x, r.y, r.w, r.h, 11, Color("#c9cfdd"))
			Art.rr(ci, r.x + 2, r.y + 2, r.w - 4, r.h - 4, 9, Color(COLS[i]))
		for i in 3:
			var r = size_rect(i)
			Art.button(ci, r, Color("#ffe9a8") if i == size else Color.WHITE)
			Art.circ(ci, r.x + r.w * 0.5, r.y + r.h * 0.5, SIZES[i] * 0.5 + 2.0, Color(COLS[col]) if COLS[col] != "#ffffff" else Color("#c9cfdd"))
			r = tool_rect(i)
			Art.button(ci,r,Color("#e5e7ef") if dim and i==1 else Color.WHITE)
			preload("res://scripts/draw/play_tools.gd").draw(ci,["Undo","Fill","Clear page"][i],Vector2(r.x+31,r.y+15),0.66)
			Art.txt(ci,["Undo","Fill","Clear"][i],r.x+31,r.y+36,13,ink)
		# what is going on, under the tools
		if mode == "trace":
			Art.rr(ci, mx - 101, 794 if stacked else 414, 202, 16, 8, Color("#e3e6ee"))
			Art.rr(ci, mx - 101, 794 if stacked else 414, max(16.0, 202.0 * min(1.0, cover / 0.9)), 16, 8, Color("#6bcb77"))
			Art.txt(ci, "Traced %d%%" % int(round(min(1.0, cover / 0.9) * 100.0)), mx, 820 if stacked else 438, 15, grey)
		elif ink() > MAX_INK * 0.75:
			Art.txt(ci, "The page is nearly full" if ink() < MAX_INK else "The page is full of paint", mx, 806 if stacked else 424, 15, Color("#d0603a"))
		Art.button(ci, done_rect(), Color("#6bcb77"), "✔ Finished", 24, Color.WHITE)


# ------------------------------------------------ architect: build a bridge
# Each bridge is made of pieces. A piece carries what its material carries (wood 2, stone 4,
# steel 6), plus 2 for every pillar standing at one of its ends. Stronger parts use up more
# of the parts the architect has. Then three travellers cross, the lightest first, and a
# piece that is too weak for one of them gives way.

class Architect extends Games.Game:
	const MATS := [["Wood", 2, 1, "#b07a4a"], ["Stone", 4, 2, "#a9b2bf"], ["Steel", 6, 3, "#5d7fa8"]]
	const PILLAR := 2
	const WHO := [["🚶", "The walker", 1], ["🚴", "The cyclist", 2], ["👫", "The two friends", 3], ["🐄", "The cow", 4],
		["🚗", "The car", 5], ["🚜", "The tractor", 6], ["🚌", "The bus", 7], ["🐘", "The elephant", 8]]
	const THEMES := [["#bfe6ff", "#79c56c", "#5aa84f", "#4d96ff"], ["#ffe2b8", "#d9966b", "#b8744c", "#6fb7d6"], ["#d8e2f0", "#a7afbd", "#878f9e", "#3f78b5"]]
	const BRIDGES := 5
	const HOLD_STARS := 2   # extra stars for a bridge that carries all three travellers
	const GAP := 500.0
	const DECK := 300.0
	const WATER := 412.0
	var span_at := {}
	var pillar_at := {}
	var job_n := 0
	var n := 2
	var spans := []         # the material of each piece (0 wood, 1 stone, 2 steel), or -1 for none yet
	var drop := []          # how far each broken piece has fallen (-1 = still in place)
	var pillars := []       # one for each join between two pieces
	var rock := -1          # a join that already has a rock to stand on: a pillar there is free
	var crew := []          # the three travellers, as places in WHO, lightest first
	var budget := 0
	var tool := 0           # 0-2 materials, 3 pillar, 4 take away
	var phase := "build"    # build | test | fall | cheer
	var ti := 0
	var tx := 0.0
	var ty := 0.0
	var tvy := 0.0
	var seen := []
	var pt := 0.0
	var theme := 0
	var msg := ""
	var last_heavy := -1
	var channel := -1
	var blueprint := {}
	var retry := false
	var credited := 0
	var repair := -1
	const PUZZLES := ["First crossing", "Boat lane", "Timber arch", "Canal puzzle", "Elephant trail"]

	func _init() -> void:
		title = "Architect"
		how = "Make each piece strong enough for the heaviest traveller. A pillar adds 2 to both sides. Rocks make pillars free.\nMatch the marked materials and leave room for boats. Take away parts to reuse them. Test your bridge for stars!"
		hat = "hardhat"
		no_timer = true
		pay = 2.4
		max_pay = 60

	func init() -> void:
		new_job()

	func x0() -> float:
		return cx() - GAP * 0.5
	func sw() -> float:
		return GAP / n

	## How much a piece of the bridge can carry.
	func strength(i: int) -> int:
		if spans[i] < 0:
			return 0
		var s: int = MATS[spans[i]][1]
		if i > 0 and pillars[i - 1]:
			s += PILLAR
		if i < n - 1 and pillars[i]:
			s += PILLAR
		return s

	func spent() -> int:
		var c = 0
		for m in spans:
			if m >= 0:
				c += MATS[m][2]
		for j in pillars.size():
			if pillars[j] and j != rock:
				c += 1
		return c

	func left() -> int:
		return budget - spent()

	# Try the legal support patterns. Use the lightest material that meets
	# each load, including fixed materials specified by the blueprint.
	func cheapest(w: int) -> int:
		var best := 999
		for mask in 1 << (n - 1):
			if channel >= 0 and mask & (1 << channel): continue
			var cost := 0
			for j in n - 1:
				if mask & (1 << j) and j != rock: cost += 1
			for i in n:
				var need := w
				if i > 0 and mask & (1 << (i - 1)): need -= PILLAR
				if i < n - 1 and mask & (1 << i): need -= PILLAR
				var mat: int = blueprint.get(i, maxi(0, ceili(need/2.0) - 1))
				if mat >= MATS.size() or MATS[mat][1] < need:
					cost = 999
					break
				cost += MATS[mat][2]
			best = mini(best, cost)
		return best

	func new_job() -> void:
		span_at.clear()
		pillar_at.clear()
		n = mini(job_n+2, 5)
		channel = -1
		blueprint.clear()
		retry = false
		repair = -1
		credited = 0
		tool = 0
		var mirror := randf() < .5
		match job_n:
			1: channel = 0 if mirror else 1
			2: blueprint[1 if mirror else 2] = 0
			3:
				channel = 0 if mirror else 3
				blueprint[3 if mirror else 1] = 0
			4:
				channel = 1 if mirror else 2
				blueprint[3 if mirror else 1] = 1
		spans = []
		drop = []
		pillars = []
		for i in n:
			spans.append(-1)
			drop.append(-1.0)
		for j in n - 1:
			pillars.append(false)
		rock = randi() % (n - 1) if n >= 3 and randf() < .5 else -1
		if rock == channel: rock = -1
		var loads := [[4,5], [5,6], [5,6], [5,6], [7,8]]
		var heavy: int = loads[job_n].pick_random()
		if heavy == last_heavy: heavy = loads[job_n][1] if heavy == loads[job_n][0] else loads[job_n][0]
		last_heavy = heavy
		var light = range(1, heavy)
		light.shuffle()
		var ws = [light[0], light[1], heavy]
		ws.sort()
		crew = []
		for w in ws:
			crew.append(w - 1)
		budget = cheapest(heavy) + (1 if job_n < 2 else 0)
		theme = Games.Bag.next("arch_theme", THEMES.size())
		phase = "build"
		msg = "%s   ·   Carry %d" % [PUZZLES[job_n], heavy]
		if channel >= 0: msg += "   ·   Leave the boat lane open"
		if not blueprint.is_empty(): msg += "   ·   Match the label"
		ti = 0

	func span_rect(i: int) -> Dictionary:
		return {"x": x0() + i * sw(), "y": DECK - 28.0, "w": sw(), "h": 62.0}
	func pillar_rect(j: int) -> Dictionary:
		return {"x": x0() + (j + 1) * sw() - 32.0, "y": DECK + 34.0, "w": 64.0, "h": WATER - DECK - 30.0}
	func tool_rect(i: int) -> Dictionary:
		return {"x": cx() - 356.0 + i * 108.0, "y": 450.0, "w": 100.0, "h": 62.0}
	func test_rect() -> Dictionary:
		return {"x": cx() + 196.0, "y": 450.0, "w": 160.0, "h": 62.0}

	func down(x: float, y: float) -> void:
		if phase != "build":
			return
		for i in 5:
			if Art.hit(tool_rect(i), x, y):
				tool = i
				Snd.sfx("pop")
				return
		if Art.hit(test_rect(), x, y):
			if spans.has(-1):
				bad(x, y - 40, "Fill every gap first!")
				return
			phase = "test"
			ti = 0
			_send()
			return
		for j in n - 1:
			if Art.hit(pillar_rect(j), x, y):
				_pillar(j, x, y)
				return
		for i in n:
			if Art.hit(span_rect(i), x, y):
				_span(i, x, y)
				return

	func _pillar(j: int, x: float, y: float) -> void:
		if j == channel:
			pop(x, y - 30, "Leave room for boats!", Color.WHITE)
			return
		if tool == 4 or (tool == 3 and pillars[j]):
			pillars[j] = false
			Snd.sfx("pop")
		elif tool == 3:
			if j != rock and left() < 1:
				bad(x, y - 30, "No parts left!")
				return
			pillars[j] = true
			pillar_at[j] = t
			Snd.sfx("coin")
		else:
			pop(x, y - 30, "Pillars go here", Color.WHITE)

	func _span(i: int, x: float, y: float) -> void:
		if tool == 4:
			spans[i] = -1
			Snd.sfx("pop")
		elif tool == 3:
			pop(x, y - 40, "Pillars go underneath", Color.WHITE)
		else:
			if blueprint.has(i) and blueprint[i] != tool:
				pop(x, y - 64, "Use " + MATS[blueprint[i]][0], Color.WHITE)
				return
			var back = MATS[spans[i]][2] if spans[i] >= 0 else 0
			if left() + back < MATS[tool][2]:
				bad(x, y - 40, "Not enough parts!")
				return
			spans[i] = tool
			span_at[i] = t
			Snd.sfx("chop" if tool == 0 else "plate")

	func _send() -> void:
		tx = x0() + GAP + 70.0
		ty = DECK
		tvy = 0.0
		seen = []
		msg = "%s is crossing... (weighs %d)" % [WHO[crew[ti]][0] + " " + WHO[crew[ti]][1], WHO[crew[ti]][2]]

	## Which piece of the bridge is under x (-1 on the land at either end).
	func under(x: float) -> int:
		if x < x0() or x >= x0() + GAP:
			return -1
		return clampi(int((x - x0()) / sw()), 0, n - 1)

	func update(dt: float) -> void:
		for i in n:
			if drop[i] >= 0.0:
				drop[i] += (260.0 + drop[i] * 3.0) * dt
		match phase:
			"test":
				tx -= 170.0 * dt
				var i = under(tx)
				var w: int = WHO[crew[ti]][2]
				# a piece is tried out once the traveller is a good way onto it
				if i >= 0 and not seen.has(i) and x0() + (i + 1) * sw() - tx > sw() * 0.3:
					seen.append(i)
					if strength(i) < w:
						drop[i] = 0.0
						repair = i
						phase = "fall"
						pt = 0.0
						Snd.sfx("bad")
						msg = "Oh no! %s was too heavy for that piece." % WHO[crew[ti]][1] if spans[i] >= 0 else "Oops! There is a hole in the bridge."
					else:
						Snd.sfx("pop")
				if phase == "test" and tx < x0() - 60.0:
					if ti >= credited:
						good(x0() - 40.0, DECK - 90.0)
						credited += 1
					ti += 1
					if ti >= crew.size():
						phase = "cheer"
						pt = 0.0
						Snd.sfx("bridge_complete")
						score += HOLD_STARS
						pop(cx(), DECK - 150.0, "Strong bridge! +%d ⭐" % HOLD_STARS, Color("#ffd93d"))
						msg = "It holds! Everyone got across. 🎉  +%d ⭐" % HOLD_STARS
					else:
						_send()
			"fall":
				pt += dt
				if ty < WATER + 10.0:
					tvy += 900.0 * dt
					ty += tvy * dt
					if ty >= WATER + 10.0:
						Snd.sfx("splash")
						pop(tx, WATER - 30.0, "💦 Splash!", Color("#8fe3ff"))
				if pt > 2.4:
					if job_n > 0 and not retry:
						retry = true
						phase = "build"
						drop.fill(-1.0)
						msg = "One more try! Strengthen piece %d to carry %d." % [repair+1, WHO[crew[2]][2]]
						ti = 0
					else:
						_next()
			"cheer":
				pt += dt
				if pt > 1.6:
					_next()

	func _next() -> void:
		job_n += 1
		if job_n >= BRIDGES:
			over = true
		else:
			new_job()

	# ---- drawing

	func _draw_span(ci: CanvasItem, i: int) -> void:
		var x = x0() + i * sw() + 2.0
		var w = sw() - 4.0
		var y := DECK
		if phase == "build" and not G.reduced_motion() and spans[i] >= 0:
			var k := clampf((t-span_at.get(i, -1.0))/0.28, 0, 1)
			y += -34*(1-k)*(1-k) + 9*sin(PI*k)
		if drop[i] >= 0.0:
			y += drop[i]
		elif phase == "test" and under(tx) == i and spans[i] >= 0:
			# the piece bends under the traveller, more when it is only just strong enough
			y += 9.0 * WHO[crew[ti]][2] / float(max(1, strength(i)))
		if spans[i] < 0:
			if phase == "build":
				Art.rr(ci, x, y - 4, w, 26, 8, Color(1, 1, 1, 0.35))
				if blueprint.has(i):
					Art.rr(ci,x+3,y-5,w-6,30,7,Color("#3f4e68"))
					Art.txt(ci,MATS[blueprint[i]][0],x+w*.5,y+10,18,Color.WHITE)
				else:
					Art.txt(ci, "+", x + w * 0.5, y + 8, 26, Color("#425372"))
			return
		var c = Color(MATS[spans[i]][3])
		Art.rr(ci, x, y, w, 24, 5, c.darkened(0.25))
		Art.rr(ci, x, y, w, 19, 5, c)
		match spans[i]:
			0:
				for k in range(1, int(w / 30.0) + 1):
					ci.draw_rect(Rect2(x + k * 30.0 - 1.0, y + 1, 2, 17), c.darkened(0.2))
			1:
				for k in range(1, int(w / 44.0) + 1):
					ci.draw_rect(Rect2(x + k * 44.0 - 1.0, y + 1, 2, 17), c.darkened(0.18))
				ci.draw_rect(Rect2(x + 3, y + 9, w - 6, 2), c.darkened(0.18))
			2:
				var m = max(1, int(w / 40.0))
				for k in m:
					var ax = x + 4.0 + k * (w - 8.0) / m
					var bx = x + 4.0 + (k + 1) * (w - 8.0) / m
					ci.draw_line(Vector2(ax, y + 22), Vector2((ax + bx) * 0.5, y + 44), c.darkened(0.1), 4.0, true)
					ci.draw_line(Vector2((ax + bx) * 0.5, y + 44), Vector2(bx, y + 22), c.darkened(0.1), 4.0, true)
				ci.draw_line(Vector2(x + 4, y + 44), Vector2(x + w - 4, y + 44), c.darkened(0.1), 4.0, true)
		if drop[i] < 0.0:
			Art.circ(ci, x + w * 0.5, DECK - 34.0, 19, Color(0, 0, 0, 0.12))
			var tint := Color.WHITE
			if phase == "build":
				tint = Color("#c6f8cd") if strength(i) >= WHO[crew[2]][2] else Color("#ffdda8")
				if i == repair: Art.txt(ci,"Fix",x+w*.5,DECK-73,17,Color("#704525"))
			Art.circ(ci, x + w * 0.5, DECK - 36.0, 19, tint)
			Art.txt(ci, str(strength(i)), x + w * 0.5, DECK - 36.0, 22, Color("#444455"))

	func draw(ci: CanvasItem) -> void:
		var th: Array = THEMES[theme]
		bg(ci, Color(th[0]))
		var lx = x0()
		var rx = x0() + GAP
		var clock := 0.0 if G.reduced_motion() else t
		Art.circ(ci,cx()+389,132,47,Color("#ffe497"))
		for i in 5:
			var x := cx()-480+221*i+sin(clock*0.29+i)*22
			var y := 167+43*(i%2)
			Art.ell(ci,x,y,59,12,Color("#ffffffab"))
			Art.ell(ci,x-10,y-8,29,17,Color("#ffffffab"))
			Art.ell(ci,cx()-460+i*230,DECK+112,213,123+(i%2)*57,Color(th[1]).lerp(Color(th[0]),0.69))
		# the water, then the land on both sides
		ci.draw_rect(Rect2(lx - 4, WATER, GAP + 8, 2000), Color(th[3]))
		for k in 7:
			var wx = lx + 30.0 + k * 74.0 + sin(t * 1.3 + k) * 8.0
			Art.rr(ci, wx, WATER + 12.0 + (k % 2) * 12.0, 34, 4, 2, Color(1, 1, 1, 0.45))
		ci.draw_rect(Rect2(-300, DECK, lx + 300, 2000), Color(th[1]))
		ci.draw_rect(Rect2(rx, DECK, vw + 600, 2000), Color(th[1]))
		ci.draw_rect(Rect2(-300, DECK, lx + 300, 12), Color(th[2]))
		ci.draw_rect(Rect2(rx, DECK, vw + 600, 12), Color(th[2]))
		ci.draw_rect(Rect2(lx - 10, DECK + 12, 10, 2000), Color(th[2]))
		ci.draw_rect(Rect2(rx, DECK + 12, 10, 2000), Color(th[2]))
		for side in [-1,1]:
			for k in 7:
				var x: float = cx()+side*(GAP*0.5+35+k*34)
				Art.ell(ci,x,DECK+38+(k*39)%76,13,5,Color(th[2]).lightened(0.13))
				preload("res://scripts/draw/park_art.gd").flower(ci,Vector2(x,DECK-6),6,Color("#ffe898"))
		Art.tree(ci, lx - 150, DECK, 0.8)
		Art.tree(ci, rx + 170, DECK, 0.7)
		# pillars
		for j in n - 1:
			var px = x0() + (j + 1) * sw()
			if j == channel:
				var y := WATER - (0.0 if G.reduced_motion() else 3.0*sin(t*3))
				Art.polyf(ci,[px-33,y-13,px+33,y-13,px+20,y+2,px-21,y+2],Color("#ce5152"))
				Art.line(ci,px,y-14,px,y-57,Color("#5b3e44"),3)
				Art.polyf(ci,[px+3,y-54,px+27,y-19,px+3,y-19],Color.WHITE)
				Art.polyf(ci,[px-3,y-48,px-24,y-19,px-3,y-19],Color("#ffe17b"))
				continue
			if j == rock:
				Art.ell(ci, px, WATER + 6.0, 44, 20, Color("#8f8f9c"))
				Art.ell(ci, px - 6, WATER + 1.0, 30, 13, Color("#a6a6b3"))
			if pillars[j]:
				var top := DECK + 20
				if phase == "build" and not G.reduced_motion():
					var k := clampf((t-pillar_at.get(j, -1.0))/0.32, 0, 1)
					top += (WATER-top)*(1-k)*(1-k)
				Art.rr(ci, px - 15, top, 30, WATER - top + 8, 5, Color("#8e97a6"))
				Art.rr(ci, px - 15, top, 12, WATER - top + 8, 5, Color("#a9b2bf"))
				Art.rr(ci, px - 24, top - 4, 48, 12, 4, Color("#77808f"))
			elif phase == "build":
				Art.rr(ci, px - 15, DECK + 30, 30, WATER - DECK - 30.0, 6, Color(1, 1, 1, 0.3))
				Art.txt(ci, "+", px, DECK + 66, 24, Color("#425372"))
				if j == rock:
					Art.txt(ci, "free", px, WATER - 12.0, 14, Color.WHITE)
		for i in n:
			_draw_span(ci, i)
		# the traveller
		if phase == "test" or phase == "fall":
			var e: String = WHO[crew[ti]][0]
			var bob = sin(t * 12.0) * 2.0 if phase == "test" else 0.0
			var sag = 0.0
			var u = under(tx)
			if phase == "test" and u >= 0 and spans[u] >= 0:
				sag = 9.0 * WHO[crew[ti]][2] / float(max(1, strength(u)))
			if ty < WATER + 10.0:
				Art.txt(ci, e, tx, ty - 30.0 + bob + sag, 56, Color.WHITE)
			else:
				# bobbing in the water with a swim ring, quite all right
				var by = WATER + 8.0 + sin(t * 4.0) * 3.0
				Art.txt(ci, e, tx, by - 24.0, 40, Color.WHITE)
				Art.ell(ci, tx, by, 34, 13, Color("#ff6b6b"))
				Art.ell(ci, tx, by - 2.0, 34, 11, Color.WHITE)
				for k in 4:
					Art.ell(ci, tx - 24.0 + k * 16.0, by - 2.0, 5, 10, Color("#ff6b6b"))
		# the brief: who must cross, and how many parts there are
		Art.rr(ci, cx() - 356, 72, 712, 58, 18, Color(1, 1, 1, 0.94))
		Art.txt(ci, "Bridge %d of %d" % [job_n + 1, BRIDGES], cx() - 338, 101, 19, Color("#8a8aa0"), -1)
		Art.txt(ci, "Must carry:", cx() - 150, 101, 18, Color("#8a8aa0"))
		for k in crew.size():
			var who = WHO[crew[k]]
			var kx = cx() - 66.0 + k * 92.0
			var crossed = k < ti or phase == "cheer"
			Art.txt(ci, who[0], kx, 101, 32, Color.WHITE)
			Art.circ(ci, kx + 34, 101, 15, Color("#8fe39a") if crossed else Color("#ffe9a8"))
			Art.txt(ci, "✔" if crossed else str(who[2]), kx + 34, 101, 18, Color("#444455"))
		Art.txt(ci, "Parts left: %d" % left(), cx() + 338, 101, 20, Color("#d0603a") if left() == 0 else Color("#444455"), 1)
		var mw = Art.txt_w(msg, 19) + 32.0
		Art.rr(ci, cx() - mw * 0.5, 140, mw, 34, 14, Color(1, 1, 1, 0.85))
		Art.txt(ci, msg, cx(), 157, 19, Color("#444455"))
		# the parts tray
		ci.draw_rect(Rect2(-300, 438, vw + 600, 2000), Color("#f3e9d8"))
		ci.draw_rect(Rect2(-300, 438, vw + 600, 4), Color("#d9c9ac"))
		var names = ["Wood", "Stone", "Steel", "Pillar", "Remove"]
		var notes = ["holds 2 · 1 part", "holds 4 · 2 parts", "holds 6 · 3 parts", "+2 each · 1 part", "returns parts"]
		for i in 5:
			var r = tool_rect(i)
			var on = i == tool and phase == "build"
			if on:
				Art.rr(ci, r.x - 4, r.y - 4, r.w + 8, r.h + 12, 22, Color("#444455"))
			Art.button(ci, r, Color("#ffe9a8") if on else Color.WHITE)
			var x: float = r.x+50
			var y: float = r.y+15
			match i:
				0:
					Art.rr(ci,x-28,y-9,56,18,4,Color("#a46841"))
					for k in 3: Art.rr(ci,x-26+18*k,y-8,16,14,3,Color("#e39a61"))
					for dx in [-22,22]: Art.circ(ci,x+dx,y,2,Color("#7d4c3d"))
				1:
					for k in 5:
						Art.rr(ci,x-26+(k%3)*18+9*(k/3),y-9+9*(k/3),17,8,2,Color("#8595ab"))
				2:
					for j in 3:
						var dx := x-29+j*19
						Art.line(ci,dx,y+7,dx+10,y-7,Color("#5381a2"),4)
						Art.line(ci,dx+10,y-7,dx+19,y+7,Color("#5381a2"),4)
					for dy in [-8,8]: Art.line(ci,x-31,y+dy,x+31,y+dy,Color("#345572"),4)
				3:
					Art.rr(ci,x-9,y-10,18,20,3,Color("#93a4ba"))
					for dy in [-10,6]: Art.rr(ci,x-16,y+dy,32,5,2,Color("#55667d"))
				4: preload("res://scripts/draw/play_tools.gd").draw(ci,"Eraser",Vector2(x,y),0.64)
			Art.txt(ci,names[i],x,r.y+34,14,Color("#344463"))
			Art.txt(ci,notes[i],x,r.y+51,12,Color("#535775"))
		var test := test_rect()
		var mid: float = test.x+80
		var wave := 0.0 if G.reduced_motion() else sin(t*5)*3.0
		Art.button(ci,test,Color("#81dab7") if phase=="build" else Color("#c9cfdd"))
		Art.rr(ci,mid-59,482,99,6,2,Color("#714f47"))
		for dx in [-46,27]: Art.rr(ci,mid+dx,488,8,15,2,Color("#526680"))
		Art.line(ci,mid+34,457,mid+34,483,Art.DARK,3)
		Art.polyf(ci,[mid+34,457,mid+55,462+wave,mid+34,471],Color("#e2474f"))
		var car_x := mid-16+wave
		Art.rr(ci,car_x-20,467,40,12,5,Color("#366589"))
		Art.rr(ci,car_x-12,460,22,10,5,Color("#366589"))
		Art.rr(ci,car_x-8,462,15,5,2,Color("#b9eef7"))
		for dx in [-12,12]: Art.circ(ci,car_x+dx,478,5,Art.DARK)
		Art.txt(ci,"Test",mid-5,500,15,Art.DARK)
