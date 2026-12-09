extends RefCounted
## Easy lessons and stroke definitions for numbers, letters, and shapes.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"trace_num", "trace_abc", "trace_shape":
			return Trace.new(id.substr(6))
	return null


# --- Easy class: learn and trace ---
# Numbers, letters and shapes are made of strokes. The player follows each stroke with a finger.

class Trace extends Games.Game:
	const SC := 2.5        # glyphs are designed in a 100 x 140 box and drawn this much bigger
	const TOL := 17.0      # how close (in glyph units) the finger must be to the line
	const NUM_WORDS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
	const ABC := {"A": ["Apple", "🍎"], "B": ["Ball", "⚽"], "C": ["Cat", "🐱"], "D": ["Dog", "🐶"], "E": ["Egg", "🥚"],
		"F": ["Fish", "🐟"], "G": ["Grapes", "🍇"], "H": ["Hat", "🎩"], "I": ["Ice cream", "🍦"], "J": ["Juice", "🧃"],
		"K": ["Key", "🔑"], "L": ["Lion", "🦁"], "M": ["Moon", "🌙"], "N": ["Nose", "👃"], "O": ["Orange", "🍊"],
		"P": ["Pig", "🐷"], "Q": ["Queen", "👑"], "R": ["Rainbow", "🌈"], "S": ["Sun", "☀️"], "T": ["Tree", "🌳"],
		"U": ["Umbrella", "☂️"], "V": ["Van", "🚐"], "W": ["Whale", "🐳"], "X": ["Fox ends with X", "🦊"], "Y": ["Yarn", "🧶"], "Z": ["Zebra", "🦓"]}
	const SHAPES := [["circle", "Round, with no corners", "#ff6b6b"], ["square", "4 sides, all the same", "#4d96ff"],
		["triangle", "3 sides and 3 corners", "#6bcb77"], ["diamond", "4 sides, standing on a point", "#9b5de5"],
		["star", "5 pointy tips", "#ffd23f"], ["heart", "The shape of love", "#ff8ac4"]]
	const PER_LESSON := 5
	var kind := "num"
	var items := []
	var idx := 0
	var strokes := []      # each stroke is a list of points, close together
	var si := 0
	var cp := 0
	var wait := 0.0
	var finger := false

	func _init(k: String) -> void:
		kind = k
		title = {"num": "Trace Numbers", "abc": "Trace Letters", "shape": "Trace Shapes"}[k]
		how = "Put your finger on the green dot and follow the line.\nThere is no clock, so take your time!"
		job = false
		no_timer = true
		pay = 3.0

	func init() -> void:
		var all = []
		match kind:
			"num":
				for n in range(1, 10):
					all.append(str(n))
			"abc":
				for n in 26:
					all.append(char(65 + n))
			"shape":
				for s in SHAPES:
					all.append(s[0])
		# every lesson is a fresh mix. The save remembers which ones are still to come, so
		# all of them get their turn before any is traced a second time.
		if not G.save.has("trace"):
			G.save["trace"] = {}
		var left = G.save.trace.get(kind, [])
		if typeof(left) != TYPE_ARRAY:
			left = []
		left = left.filter(func(x): return all.has(x))
		for i in PER_LESSON:
			if left.is_empty():
				left = all.filter(func(x): return not items.has(x))
				left.shuffle()
			items.append(left.pop_back())
		G.save.trace[kind] = left
		load_item()

	func load_item() -> void:
		strokes = []
		for s in glyph(items[idx]):
			strokes.append(resample(s, 7.0))
		si = 0
		cp = 0
		finger = false

	static func arc(cx_: float, cy: float, rx: float, ry: float, a0: float, a1: float) -> Array:
		var out = []
		var n = int(max(4.0, abs(a1 - a0) / 12.0))
		for i in n + 1:
			var a = deg_to_rad(lerp(a0, a1, i / float(n)))
			out.append(Vector2(cx_ + cos(a) * rx, cy + sin(a) * ry))
		return out

	static func ln(a: Array) -> Array:
		var out = []
		for i in range(0, a.size(), 2):
			out.append(Vector2(a[i], a[i + 1]))
		return out

	static func resample(pts: Array, step: float) -> Array:
		var out = [pts[0]]
		for i in range(1, pts.size()):
			var a: Vector2 = pts[i - 1]
			var b: Vector2 = pts[i]
			var n = int(ceil(a.distance_to(b) / step))
			for k in range(1, n + 1):
				out.append(a.lerp(b, k / float(n)))
		return out

	## The strokes of a number, letter or shape, in the order a child would write them.
	static func glyph(id: String) -> Array:
		match id:
			# Numbers
			"1": return [ln([30, 32, 54, 8, 54, 132])]
			"2": return [arc(50, 40, 32, 32, -160, 45) + ln([18, 132, 84, 132])]
			"3": return [arc(48, 38, 30, 30, -150, 90) + arc(48, 100, 34, 32, -90, 150)]
			"4": return [ln([64, 8, 14, 92, 88, 92]), ln([64, 8, 64, 132])]
			"5": return [ln([28, 8, 28, 59]) + arc(46, 92, 36, 38, -120, 150), ln([28, 8, 80, 8])]
			"6": return [ln([72, 10, 48, 30, 28, 60]) + arc(50, 96, 30, 34, 180, -180)]
			"7": return [ln([16, 8, 86, 8, 40, 132])]
			"8": return [arc(50, 38, 26, 28, 90, 450) + arc(50, 100, 32, 34, -90, -450)]
			"9": return [arc(48, 42, 30, 32, 0, -360) + ln([78, 42, 74, 132])]
			# Letters
			"A": return [ln([50, 8, 12, 132]), ln([50, 8, 88, 132]), ln([28, 88, 72, 88])]
			"B": return [ln([20, 8, 20, 132]), ln([20, 8, 52, 8]) + arc(52, 38, 28, 30, -90, 90) + ln([20, 68, 56, 68]) + arc(56, 100, 30, 32, -90, 90) + ln([20, 132])]
			"C": return [arc(54, 70, 38, 62, -50, -310)]
			"D": return [ln([20, 8, 20, 132]), ln([20, 8, 40, 8]) + arc(40, 70, 46, 62, -90, 90) + ln([20, 132])]
			"E": return [ln([20, 8, 20, 132]), ln([20, 8, 80, 8]), ln([20, 70, 68, 70]), ln([20, 132, 80, 132])]
			"F": return [ln([20, 8, 20, 132]), ln([20, 8, 80, 8]), ln([20, 70, 68, 70])]
			"G": return [arc(54, 70, 38, 62, -50, -330) + ln([87, 74, 58, 74])]
			"H": return [ln([18, 8, 18, 132]), ln([82, 8, 82, 132]), ln([18, 70, 82, 70])]
			"I": return [ln([50, 8, 50, 132]), ln([26, 8, 74, 8]), ln([26, 132, 74, 132])]
			"J": return [ln([66, 8, 66, 96]) + arc(42, 96, 24, 36, 0, 180)]
			"K": return [ln([20, 8, 20, 132]), ln([82, 8, 20, 78]), ln([40, 60, 84, 132])]
			"L": return [ln([22, 8, 22, 132, 82, 132])]
			"M": return [ln([14, 132, 14, 8, 50, 84, 86, 8, 86, 132])]
			"N": return [ln([18, 132, 18, 8, 82, 132, 82, 8])]
			"O": return [arc(50, 70, 40, 62, -90, -450)]
			"P": return [ln([20, 8, 20, 132]), ln([20, 8, 52, 8]) + arc(52, 40, 30, 32, -90, 90) + ln([20, 72])]
			"Q": return [arc(50, 70, 40, 62, -90, -450), ln([58, 100, 90, 136])]
			"R": return [ln([20, 8, 20, 132]), ln([20, 8, 52, 8]) + arc(52, 40, 30, 32, -90, 90) + ln([20, 72]), ln([44, 72, 84, 132])]
			"S": return [arc(50, 38, 30, 30, -30, -270) + arc(50, 100, 32, 32, -90, 150)]
			"T": return [ln([12, 8, 88, 8]), ln([50, 8, 50, 132])]
			"U": return [ln([18, 8, 18, 90]) + arc(50, 90, 32, 42, 180, 0) + ln([82, 8])]
			"V": return [ln([12, 8, 50, 132, 88, 8])]
			"W": return [ln([8, 8, 30, 132, 50, 48, 70, 132, 92, 8])]
			"X": return [ln([16, 8, 84, 132]), ln([84, 8, 16, 132])]
			"Y": return [ln([14, 8, 50, 70]), ln([86, 8, 50, 70, 50, 132])]
			"Z": return [ln([16, 8, 84, 8, 16, 132, 84, 132])]
			# Shapes
			"circle": return [arc(50, 70, 46, 46, -90, -450)]
			"square": return [ln([10, 30, 10, 110, 90, 110, 90, 30, 10, 30])]
			"triangle": return [ln([50, 22, 8, 112, 92, 112, 50, 22])]
			"diamond": return [ln([50, 12, 88, 70, 50, 128, 12, 70, 50, 12])]
			"star":
				var s = []
				for i in 11:
					var a = -PI * 0.5 + i * PI / 5.0
					var r = 50.0 if i % 2 == 0 else 21.0
					s.append(Vector2(50 + cos(a) * r, 74 + sin(a) * r))
				return [s]
			"heart":
				var h = []
				for i in 41:
					var a = TAU * i / 40.0
					h.append(Vector2(50 + 2.9 * 16.0 * pow(sin(a), 3.0), 64 - 2.9 * (13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))))
				return [h]
		return [ln([50, 8, 50, 132])]

	func ox() -> float:
		return cx() - 330.0

	func oy() -> float:
		return 112.0

	func sp(p: Vector2) -> Vector2:
		return Vector2(ox() + p.x * SC, oy() + p.y * SC)

	func update(dt: float) -> void:
		if wait > 0.0:
			wait -= dt
			if wait <= 0.0:
				idx += 1
				if idx >= items.size():
					idx = items.size() - 1
					score += 2
					pop(cx(), 260, "Lesson finished! +2 ⭐", Color("#ffd93d"))
					over = true
				else:
					load_item()

	func touch(x: float, y: float) -> void:
		if wait > 0.0 or si >= strokes.size():
			return
		var g = Vector2((x - ox()) / SC, (y - oy()) / SC)
		var s: Array = strokes[si]
		var moved = false
		while cp < s.size() and g.distance_to(s[cp]) < TOL:
			cp += 1
			moved = true
		if moved and cp >= s.size():
			si += 1
			cp = 0
			Snd.sfx("pop")
			if si >= strokes.size():
				good(ox() + 125, oy() + 60)
				wait = 1.3

	func down(x: float, y: float) -> void:
		finger = true
		touch(x, y)

	func move(x: float, y: float) -> void:
		touch(x, y)

	func up() -> void:
		finger = false

	func _path(ci: CanvasItem, pts: Array, n: int, col: Color, w: float) -> void:
		if n < 1:
			return
		var pv = PackedVector2Array()
		for i in n:
			pv.append(sp(pts[i]))
		# short pieces with round ends, so sharp corners stay neat
		for i in n:
			if i > 0:
				ci.draw_line(pv[i - 1], pv[i], col, w, true)
			ci.draw_circle(pv[i], w * 0.5, col)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#fff3c4"))
		var x0 = ox()
		var y0 = oy()
		Art.rr(ci, x0 - 36, y0 - 26, 322, 410, 26, Color(0, 0, 0, 0.08))
		Art.rr(ci, x0 - 36, y0 - 32, 322, 410, 26, Color.WHITE)
		for gy_ in [8.0, 70.0, 132.0]:
			Art.line(ci, x0 - 20, y0 + gy_ * SC, x0 + 270, y0 + gy_ * SC, Color("#dbe9f7"), 2)
		var done = wait > 0.0
		var ink = Color("#4d96ff")
		for i in strokes.size():
			var s: Array = strokes[i]
			_path(ci, s, s.size(), Color("#e3e6ee"), 30.0)
		for i in strokes.size():
			var s: Array = strokes[i]
			if done or i < si:
				_path(ci, s, s.size(), Color("#6bcb77") if done else ink, 22.0)
			elif i == si:
				for k in range(cp, s.size(), 3):
					ci.draw_circle(sp(s[k]), 3.0, Color("#aab2c8"))
				_path(ci, s, cp, ink, 22.0)
		if not done and si < strokes.size():
			var s: Array = strokes[si]
			var a = sp(s[min(cp, s.size() - 1)])
			if cp == 0:
				# a little dot shows which way to go
				var k = int(fposmod(t * 0.7, 1.0) * (s.size() - 1))
				ci.draw_circle(sp(s[k]), 8.0, Color(0.3, 0.6, 1.0, 0.55))
			ci.draw_circle(a, 19.0 + sin(t * 6.0) * 2.0, Color(0.42, 0.8, 0.47, 0.35))
			ci.draw_circle(a, 13.0, Color("#3fae55"))
			if strokes.size() > 1 and cp == 0:
				Art.txt(ci, str(si + 1), a.x, a.y, 16, Color.WHITE)
		# the teaching card
		var rx = cx() + 20.0
		Art.rr(ci, rx, y0 - 32, 330, 300, 26, Color.WHITE)
		var id: String = items[idx]
		var mx = rx + 165.0
		match kind:
			"num":
				var n = int(id)
				Art.txt(ci, "%s  ·  %s" % [id, NUM_WORDS[n]], mx, y0 + 12, 38, Color("#444455"))
				for k in n:
					var per = 5 if n > 5 else n
					var row = k / 5
					var in_row = per if row == 0 else n - 5
					Art.txt(ci, "🍎", mx + (k % 5 - (in_row - 1) * 0.5) * 56.0, y0 + 96 + row * 66.0, 44, Color.WHITE)
				Art.txt(ci, "Count the apples!", mx, y0 + 232, 20, Color("#8a8aa0"))
			"abc":
				Art.txt(ci, "%s %s" % [id, id.to_lower()], mx, y0 + 12, 44, Color("#444455"))
				Art.txt(ci, ABC[id][1], mx, y0 + 112, 96, Color.WHITE)
				var w: String = ABC[id][0]
				Art.txt(ci, w if id == "X" else "%s is for %s" % [id, w], mx, y0 + 220, 26, Color("#444455"))
			"shape":
				for s in SHAPES:
					if s[0] == id:
						Art.txt(ci, Art.SHAPE_NAMES[id], mx, y0 + 12, 40, Color("#444455"))
						Art.shape(ci, id, mx, y0 + 116, 62, Color(s[2]))
						Art.txt(ci, s[1], mx, y0 + 226, 21, Color("#8a8aa0"))
		# lesson progress
		for i in items.size():
			var col = Color("#6bcb77") if (i < idx or (i == idx and done)) else (Color("#ffd93d") if i == idx else Color("#e3e6ee"))
			Art.circ(ci, mx + (i - (items.size() - 1) * 0.5) * 44.0, y0 + 312, 15, col)
			if i < idx or (i == idx and done):
				Art.txt(ci, "✔", mx + (i - (items.size() - 1) * 0.5) * 44.0, y0 + 312, 16, Color.WHITE)
		Art.txt(ci, "Great tracing! ⭐" if done else ("Follow the line with your finger" if not finger else "Keep going!"), mx, y0 + 356, 22, Color("#4a9a5a") if done else Color("#8a8aa0"))
