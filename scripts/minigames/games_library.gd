extends RefCounted
## Library mini-games for matching books and completing patterns.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"pairs":
			return Pairs.new()
		"shelf":
			return Shelf.new()
	return null


# --- Library: book pairs ---

class Pairs extends Games.Game:
	const PICS := ["🦄", "🚀", "🐉", "🧸", "🌈", "🍎", "🎨", "🦖", "👑", "🐳", "🏰", "🧙", "🐻", "🦊", "🐸", "🌙",
		"⭐", "🚂", "⛵", "🎈", "🦉", "🐢", "🍄", "🎁", "🔑", "🦋", "🐘", "🤖"]
	var cards := []
	var first := -1
	var second := -1
	var wait := 0.0
	var peek := 1.8

	func _init() -> void:
		title = "Story Pairs"
		how = "Every book has a twin! Flip two cards to find the matching pictures.\nFind all the pairs to finish."
		pay = 5.0
		time = 70.0

	func init() -> void:
		var p = PICS.duplicate()
		p.shuffle()
		var list = []
		for i in 6:
			list.append(p[i])
			list.append(p[i])
		list.shuffle()
		for s in list:
			cards.append({"pic": s, "up": true, "gone": false})

	func rect(i: int) -> Dictionary:
		return {"x": cx() - 284 + (i % 4) * 144.0, "y": 84.0 + (i / 4) * 146.0, "w": 132.0, "h": 134.0}

	func update(dt: float) -> void:
		if peek > 0.0:
			peek -= dt
			if peek <= 0.0:
				for c in cards:
					c.up = false
			return
		if wait > 0.0:
			wait -= dt
			if wait <= 0.0:
				if cards[first].pic == cards[second].pic:
					cards[first].gone = true
					cards[second].gone = true
				else:
					cards[first].up = false
					cards[second].up = false
				first = -1
				second = -1
				var left = 0
				for c in cards:
					if not c.gone:
						left += 1
				if left == 0:
					score += 3
					pop(cx(), 200, "All pairs found! +3 ⭐", Color("#ffd93d"))
					over = true

	func down(x: float, y: float) -> void:
		if peek > 0.0 or wait > 0.0:
			return
		for i in cards.size():
			var c = cards[i]
			if not c.gone and not c.up and Art.hit(rect(i), x, y):
				c.up = true
				Snd.sfx("pop")
				if first < 0:
					first = i
				else:
					second = i
					if cards[first].pic == c.pic:
						good(x, y - 50)
						wait = 0.45
					else:
						time -= 1.0
						Snd.sfx("bad")
						wait = 0.8
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#f3e3c8"))
		for i in cards.size():
			var c = cards[i]
			var r = rect(i)
			if c.gone:
				Art.rr(ci, r.x, r.y, r.w, r.h, 20, Color(1, 1, 1, 0.3))
			elif c.up:
				Art.button(ci, r, Color.WHITE)
				Art.txt(ci, c.pic, r.x + r.w * 0.5, r.y + r.h * 0.5, 64, Color.WHITE)
			else:
				Art.button(ci, r, Color("#c7623f"))
				Art.rr(ci, r.x + 14, r.y + 12, 10, r.h - 24, 3, Color("#e0895f"))
				Art.rr(ci, r.x + 40, r.y + 40, r.w - 62, 12, 5, Color("#ffe3bd"))
				Art.rr(ci, r.x + 40, r.y + 62, r.w - 80, 8, 4, Color("#ffe3bd"))
		if peek > 0.0:
			Art.rr(ci, cx() - 170, 250, 340, 50, 20, Color(0.2, 0.2, 0.3, 0.8))
			Art.txt(ci, "Remember the pictures!", cx(), 275, 24, Color.WHITE)


# --- Librarian: what comes next? ---
# A row on the shelf follows a pattern: coloured books, shapes or numbers. Tap what comes
# next. After a few right answers two things are missing instead of one.

class Shelf extends Games.Game:
	const BOOKS := ["#ff6b6b", "#4d96ff", "#ffd93d", "#6bcb77", "#9b5de5", "#ff9f43"]
	const SHAPES := ["circle", "square", "triangle", "star", "heart", "diamond"]
	const NAMES := {"color": "Colors", "shape": "Shapes", "num": "Numbers"}
	var kind := "color"
	var order := []        # the kinds still to come in this set of three
	var row := []          # what is shown: a colour number, a shape number, or a number
	var want := []         # the missing ones, in order
	var choices := []
	var tint := []         # shapes: which colour each shape has this round
	var filled := 0
	var lock := 0.0
	var shake := 0.0
	var wrong := -1

	func _init() -> void:
		title = "What Comes Next?"
		how = "The shelf shows a pattern of colors, shapes or numbers. Tap what comes next!\nAfter a few right answers, two are missing. A wrong tap costs a little time."
		pay = 5.0
		time = 55.0

	func init() -> void:
		new_round()

	func new_round() -> void:
		if order.is_empty():
			order = ["color", "shape", "num"]
			order.shuffle()
		kind = order.pop_back()
		var blanks = 2 if score >= 4 else 1
		filled = 0
		wrong = -1
		if kind == "num":
			_numbers(blanks)
		else:
			_things(blanks)

	## Counting patterns: by ones, then twos, then fives, tens and backwards.
	func _numbers(blanks: int) -> void:
		var steps = [1]
		if score >= 3:
			steps = [1, 2]
		if score >= 6:
			steps = [1, 2, 5, 10, -1, -2]
		var st: int = steps.pick_random()
		var n = 4 + blanks
		var start = randi_range(1, 5)
		if st >= 5:
			start = st * randi_range(1, 3)
		elif st < 0:
			start = n * -st + randi_range(1, 4)
		var full = []
		for i in n:
			full.append(start + i * st)
		row = full.slice(0, 4)
		want = full.slice(4)
		choices = want.duplicate()
		var last: int = want[want.size() - 1]
		for c in [last + st, row[3], want[0] + 1, want[0] - 1, last + 2, last + 3, last + 4]:
			if choices.size() < 4 and c > 0 and not choices.has(c):
				choices.append(c)
		choices.shuffle()

	## Repeating patterns of colours or shapes, like red blue red blue.
	func _things(blanks: int) -> void:
		var units = [[0, 1]]
		if score >= 3:
			units = [[0, 1], [0, 0, 1], [0, 1, 1], [0, 1, 2]]
		if score >= 6:
			units = [[0, 0, 1], [0, 1, 1], [0, 1, 2], [0, 0, 1, 1], [0, 1, 1, 2]]
		var unit: Array = units.pick_random()
		var ids = [0, 1, 2, 3, 4, 5]
		ids.shuffle()
		tint = [0, 1, 2, 3, 4, 5]
		tint.shuffle()
		# two whole turns of the pattern are always shown, so it can be worked out
		var shown = unit.size() * 2 + randi() % 2
		if unit.size() == 2:
			shown += 1
		row = []
		want = []
		for i in shown + blanks:
			var v = ids[unit[i % unit.size()]]
			if i < shown:
				row.append(v)
			else:
				want.append(v)
		choices = ids.slice(0, 4 if score >= 6 else 3)
		choices.shuffle()

	func choice_rect(i: int) -> Dictionary:
		var n = choices.size()
		return {"x": cx() + (i - (n - 1) * 0.5) * 168.0 - 72.0, "y": 372.0, "w": 144.0, "h": 132.0}

	## One thing of the pattern, centred on (x, y) and about s wide.
	func thing(ci: CanvasItem, v: int, x: float, y: float, s: float) -> void:
		match kind:
			"color":
				book(ci, v, x, y + s * 0.7, s * 0.82, s * 1.4)
			"shape":
				Art.shape(ci, SHAPES[v], x, y, s * 0.5, Color(BOOKS[tint[v]]))
			_:
				Art.rr(ci, x - s * 0.5, y - s * 0.6, s, s * 1.2, 10, Color.WHITE)
				Art.txt(ci, str(v), x, y, int(s * (0.62 if v < 10 else 0.46)), Color("#444455"))

	func book(ci: CanvasItem, c: int, x: float, y: float, w: float, h: float, a := 1.0) -> void:
		var col = Color(BOOKS[c])
		Art.rr(ci, x - w * 0.5, y - h, w, h, 6, Color(col.darkened(0.2), a))
		Art.rr(ci, x - w * 0.5 + 3, y - h + 3, w - 6, h - 6, 4, Color(col, a))
		Art.rr(ci, x - w * 0.5 + 8, y - h + 14, w - 16, 6, 3, Color(1, 1, 1, 0.7 * a))
		Art.rr(ci, x - w * 0.5 + 8, y - h + 26, w - 16, 6, 3, Color(1, 1, 1, 0.45 * a))

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				new_round()

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		for i in choices.size():
			if Art.hit(choice_rect(i), x, y):
				if choices[i] == want[filled]:
					filled += 1
					Snd.sfx("pop")
					if filled == want.size():
						good(cx(), 250)
						lock = 0.9
				else:
					time -= 3.0
					wrong = i
					shake = 0.35
					bad(x, y - 40, "-3 seconds!")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#f3e4cf"))
		Art.txt(ci, NAMES[kind], cx(), 100, 22, Color("#8a8aa0"))
		var n = row.size() + want.size()
		var gap = min(92.0, 800.0 / n)
		var s = gap * 0.72
		# the shelf
		var sw = n * gap + 50.0
		Art.rr(ci, cx() - sw * 0.5, 126, sw, 190, 12, Color("#c98f5a"))
		Art.rr(ci, cx() - sw * 0.5 + 10, 136, sw - 20, 156, 8, Color("#8d6748"))
		Art.rr(ci, cx() - sw * 0.5, 292, sw, 24, 8, Color("#b07a4a"))
		for i in n:
			var x = cx() + (i - (n - 1) * 0.5) * gap
			var j = i - row.size()
			if j < filled:
				thing(ci, row[i] if j < 0 else want[j], x, 214, s)
			else:
				var now = j == filled
				Art.rr(ci, x - s * 0.5, 214 - s * 0.7, s, s * 1.4, 10, Color(1, 1, 1, 0.55 if now else 0.2))
				Art.txt(ci, "?", x, 214, int(s * 0.6), Color("#8d6748") if now else Color(1, 1, 1, 0.6))
		Art.txt(ci, "What comes next?" if want.size() - filled < 2 else "What are the next two?", cx(), 344, 20, Color("#8a8aa0"))
		for i in choices.size():
			var r = choice_rect(i)
			var sx = sin(shake * 70.0) * 7.0 if (i == wrong and shake > 0.0) else 0.0
			r.x += sx
			Art.button(ci, r, Color("#ff9a9a") if (i == wrong and shake > 0.0) else Color.WHITE)
			thing(ci, choices[i], r.x + r.w * 0.5, r.y + r.h * 0.5, 70.0)
