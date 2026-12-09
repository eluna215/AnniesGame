extends RefCounted
## Free painting, picture tracing, and dot-to-dot lessons.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")
const Drawing = preload("res://scripts/draw/art_class_drawing.gd")


static func make(id: String):
	match id:
		"art_paint", "art_trace", "art_dots":
			return Studio.new(id.substr(4))
	return null


# --- Art class ---
# Three ways to make a picture: paint whatever you like, trace over a faint drawing, or join
# the numbered dots and colour in what appears. There is no clock. When the picture is
# finished the player chooses whether it goes into the scrapbook at home.

class Studio extends Games.Game:
	const P := 432.0
	const COLS := Drawing.Easel.COLS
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
		var all = Drawing.Pics.all()
		match mode:
			"paint":
				idea = IDEAS[Games.Bag.next("art_idea", IDEAS.size())]
			"trace":
				pic = all[Games.Bag.next("art_trace", all.size())]
				for line in [Drawing.Pics.closed(pic.out)] + pic.ex:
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

	func o() -> Vector2:
		return Vector2(cx() - 330.0, 76.0)

	func panel_x() -> float:
		return cx() + 122.0

	func swatch(i: int) -> Dictionary:
		return {"x": panel_x() + (i % 4) * 52.0, "y": 132.0 + (i / 4) * 52.0, "w": 46.0, "h": 46.0}

	func size_rect(i: int) -> Dictionary:
		return {"x": panel_x() + i * 70.0, "y": 292.0, "w": 62.0, "h": 46.0}

	func tool_rect(i: int) -> Dictionary:
		return {"x": panel_x() + i * 70.0, "y": 348.0, "w": 62.0, "h": 46.0}

	func done_rect() -> Dictionary:
		return {"x": panel_x(), "y": 450.0, "w": 202.0, "h": 54.0}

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
		return {"k": mode, "pic": pic.get("n", ""), "f": fill, "s": Drawing.Easel.pack(strokes), "n": name}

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
			at += 1
			Snd.sfx("pop")
			if at >= dots.size():
				joined = true
				finger = null
				glow = 1.6
				Snd.sfx("win")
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
		Drawing.Easel.paint(ci, O, 1.0, {"k": mode, "pic": pic.get("n", ""), "f": fill, "s": strokes, "joined": joined, "guide": mode == "trace"}, back)
		if mode == "dots" and not joined:
			_draw_dots(ci, O)
		if glow > 0.0:
			for i in 8:
				var a = TAU * i / 8.0 + t
				var p = O + Vector2(P * 0.5, P * 0.5) + Vector2.from_angle(a) * (60.0 + (1.6 - glow) * 120.0)
				if glow * 12.0 > 2.0:
					Art.star(ci, p.x, p.y, glow * 12.0, Color(1.0, 0.85, 0.3, min(1.0, glow)))
		_draw_panel(ci)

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
		var mx = x0 + 101.0
		var grey = Color("#8a8aa0")
		var ink = Color("#444455")
		match mode:
			"paint":
				Art.txt(ci, "Need an idea? Paint", mx, 88, 17, grey)
				Art.txt(ci, idea, mx, 110, 20, ink)
			"trace":
				Art.txt(ci, "Go over the lines", mx, 88, 17, grey)
				Art.txt(ci, pic.n, mx, 110, 20, ink)
			"dots":
				if joined:
					Art.txt(ci, "It's a %s!" % pic.n.to_lower(), mx, 88, 19, ink)
					Art.txt(ci, "Now colour it in", mx, 110, 17, grey)
				else:
					Art.txt(ci, "Join the dots", mx, 88, 17, grey)
					Art.txt(ci, "Next: %d of %d" % [at + 1, dots.size()], mx, 110, 20, ink)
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
			Art.button(ci, r, Color.WHITE, ["Undo", "Fill", "Clear"][i], 17, Color("#b9bccb") if (dim and i == 1) else ink)
		# what is going on, under the tools
		if mode == "trace":
			Art.rr(ci, x0, 414, 202, 16, 8, Color("#e3e6ee"))
			Art.rr(ci, x0, 414, max(16.0, 202.0 * min(1.0, cover / 0.9)), 16, 8, Color("#6bcb77"))
			Art.txt(ci, "Traced %d%%" % int(round(min(1.0, cover / 0.9) * 100.0)), mx, 436 + 2, 15, grey)
		elif ink() > MAX_INK * 0.75:
			Art.txt(ci, "The page is nearly full" if ink() < MAX_INK else "The page is full of paint", mx, 424, 15, Color("#d0603a"))
		Art.button(ci, done_rect(), Color("#6bcb77"), "✔ Finished", 24, Color.WHITE)
