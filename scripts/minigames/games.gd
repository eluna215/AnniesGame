extends RefCounted

## All the mini games. Each one is a small class with init / update / draw / down / move / up.
## To add a new one: write a class that extends Game and add it to make().

const Art = preload("res://scripts/draw/art.gd")

## Each real second uses two seconds of a timed game's clock.
const CLOCK_SPEED := 2.0


static func make(id: String):
	if id in ["keys","guitar","drums"]:
		return load("res://scripts/minigames/jam.gd").new(id)
	if id in ["cashier","stylist","nursery","paint_mix"]:
		return load("res://scripts/minigames/"+id+".gd").new()
	if id in ["mechanic","carwash"]:
		return load("res://scripts/minigames/garage.gd").new(id=="carwash")
	if G.is_piano_game(id):
		return load("res://scripts/minigames/piano.gd").new(id)
	# the newer games live in games_jobs.gd (loaded here, when first needed)
	var extra = load("res://scripts/minigames/games_jobs.gd").make(id)
	if extra != null:
		return extra
	extra = load("res://scripts/minigames/games_arcade.gd").make(id)
	if extra != null:
		return extra
	extra = load("res://scripts/minigames/games_clinic.gd").make(id)   # dentist and doctor
	if extra != null:
		return extra
	extra = load("res://scripts/minigames/games_art.gd").make(id)   # art class and the architect
	if extra != null:
		return extra
	match id:
		"math":
			return Count.new()
		"spell", "teacher":
			return Quiz.new(id)
		"sums":
			return Quiz.new("math")
		"trace_num", "trace_abc", "trace_shape":
			return Trace.new(id.substr(6))
		"shapes", "pattern":
			return Shapes.new(id)
		"words":
			return Words.new()
		"bank":
			return Bank.new()
		"race":
			return Race.new()
		"mail":
			return Match.new()
		"chef","pastry":
			return Diner.new(id=="pastry")
		"dance":
			return Dance.new()
		"balloons":
			return Balloons.new()
		"pairs":
			return Pairs.new()
		"icecream":
			return Scoops.new()
		"farm":
			return Farm.new()
		"fish":
			return Fish.new()
		"cop":
			return Cop.new()
		"fire":
			return Fire.new()
		"treats":
			return Treats.new()
		"pethide":
			return Hide.new()
	return Count.new()


class Game:
	const Motion = preload("res://scripts/minigames/round_motion.gd")
	var motion := Motion.new()
	var fun := 0            # how much fun the player gets from playing
	var title := ""
	var how := ""
	var hat := ""           # uniform hat shown on the player
	var pay := 3.0          # coins per point
	var max_pay := 60
	var time := 40.0
	var job := true
	var pet := false
	var art := false        # art class: ends with a picture that can go into the scrapbook
	var no_timer := false
	var score := 0
	var t := 0.0
	var over := false
	var vw := 960.0
	var schoolroom := false
	var fx := []

	func init() -> void:
		pass
	func update(_dt: float) -> void:
		pass
	func draw(_ci: CanvasItem) -> void:
		pass
	func down(_x: float, _y: float) -> void:
		pass
	func move(_x: float, _y: float) -> void:
		pass
	func up() -> void:
		pass
	func key_down(_key: Key) -> void:
		pass

	func cx() -> float:
		return vw * 0.5
	func pop(x: float, y: float, s: String, col := Color.WHITE) -> void:
		fx.append({"x": x, "y": y, "s": s, "c": col, "t": 0.0})
	func good(x: float, y: float, cue := "good") -> void:
		score += 1
		Snd.sfx(cue)
		pop(x, y, "+1 ⭐", Color("#ffd93d"))
	func bad(x: float, y: float, msg := "Oops!") -> void:
		Snd.sfx("bad")
		pop(x, y, msg, Color("#ff6b6b"))
	# Keep the painting hand beside the page so even a short stroke stays visible.
	func painter(ci: CanvasItem, at: Vector2, scale: float, color: Color, painting: bool) -> void:
		var me := G.me()
		if me.is_empty():
			return
		var tilt := 0.0 if G.reduced_motion() or not painting else sin(t * 12) * 0.18
		Art.draw_char(ci, me, Art.xf(at.x, at.y, scale),
			{"reach": (0.86 if painting else 0.47) + tilt, "push": true})
		var angle := 0.12 + ((0.86 if painting else 0.47) + tilt) * 1.6
		var hand := at + (Vector2(28, -76) + Vector2(sin(angle), cos(angle)) * 36) * scale
		var tip := hand + Vector2(22 + tilt * 36, -40) * scale
		ci.draw_line(hand, tip, Color("#a35f46"), 7 * scale, true)
		ci.draw_circle(tip, 10 * scale, Color("#70483e"))
		ci.draw_circle(tip, 8 * scale, color)

	func bg(ci: CanvasItem, col: Color) -> void:
		ci.draw_rect(Rect2(-200, -1500, vw + 400, 3500), col)
		if schoolroom:
			for x in range(8, int(vw), 71):
				Art.line(ci, x, -600, x, 392, col.darkened(0.05), 4)
			ci.draw_rect(Rect2(-200, 390, vw+400, 1200), Color("#deb087"))
			Art.rr(ci, 0, 381, vw, 15, 2, Color("#b67d57"))
			for y in range(428, 1030, 48):
				Art.line(ci, 0, y, vw, y, Color("#c99b73"), 2)
			for x in [cx()-411, cx()+411]:
				Art.rr(ci, x-47, 94, 94, 158, 19, Color("#fffbef"))
				Art.rr(ci, x-39, 102, 78, 142, 15, Color("#a1ddf7"))
				Art.circ(ci, x+16, 128, 14, Color("#ffe077"))
				Art.rr(ci, x-44, 164, 88, 8, 3, Color("#fffbef"))
				Art.rr(ci, x-55, 249, 110, 9, 3, Color("#b67d57"))


## Hands out the numbers 0 .. n-1 in a mixed-up order, and only starts again once every one
## has been used. That way a word, picture or puzzle never comes round twice in a row, and
## nothing repeats until the whole list has been seen. The bags last as long as the game is
## open, so playing the same mini game again carries on with fresh ones.
class Bag:
	static var bags := {}
	static var last := {}

	static func next(key: String, n: int) -> int:
		var b: Array = bags.get(key, []).filter(func(i): return i < n)
		if b.is_empty():
			b = range(n)
			b.shuffle()
			# a new round never opens with the one just shown
			if n > 1 and b[b.size() - 1] == last.get(key, -1):
				b.push_front(b.pop_back())
		var i: int = b.pop_back()
		bags[key] = b
		last[key] = i
		return i


# ---------------------------------------------------------------- quizzes
# Used for class and homework.

class Quiz extends Game:
	const WORDS := [["CAT", "🐱"], ["DOG", "🐶"], ["SUN", "☀️"], ["FISH", "🐟"], ["BIRD", "🐦"], ["TREE", "🌳"],
		["CAKE", "🍰"], ["STAR", "⭐"], ["BOOK", "📖"], ["FROG", "🐸"], ["MOON", "🌙"], ["BEAR", "🐻"],
		["DUCK", "🦆"], ["SHIP", "🚢"], ["MILK", "🥛"], ["APPLE", "🍎"], ["HOUSE", "🏠"], ["TRAIN", "🚂"],
		["PIG", "🐷"], ["COW", "🐮"], ["BEE", "🐝"], ["HAT", "🎩"], ["BUS", "🚌"], ["CAR", "🚗"], ["KEY", "🔑"], ["EGG", "🥚"],
		["BALL", "⚽"], ["DRUM", "🥁"], ["LION", "🦁"], ["BOAT", "⛵"], ["CORN", "🌽"], ["SOCK", "🧦"], ["RING", "💍"],
		["BELL", "🔔"], ["GOAT", "🐐"], ["CRAB", "🦀"], ["PEAR", "🍐"], ["ROSE", "🌹"], ["SHOE", "👟"], ["KITE", "🪁"],
		["HORSE", "🐴"], ["MOUSE", "🐭"], ["SNAKE", "🐍"], ["PIZZA", "🍕"], ["TIGER", "🐯"], ["WHALE", "🐳"], ["ROBOT", "🤖"],
		["CLOCK", "⏰"], ["LEMON", "🍋"], ["BREAD", "🍞"], ["SHEEP", "🐑"], ["ZEBRA", "🦓"], ["CHAIR", "🪑"]]
	var kind := "math"
	var q := {}
	var lock := 0.0
	var picked := -1

	func _init(k: String) -> void:
		kind = k
		pay = 4.0
		time = 45.0
		match k:
			"math":
				title = "Sums Class"
				how = "Add or take away, then tap the right answer!\nA wrong answer makes the clock run down faster."
				job = false
			"spell":
				title = "Homework"
				how = "Which letter is missing from the word?"
				job = false
			"teacher":
				title = "Teacher"
				how = "Check the sums. Is each one right ✔ or wrong ✖?"
				hat = "teacher"

	func init() -> void:
		gen()

	func gen() -> void:
		picked = -1
		var before: String = q.get("prompt", "")
		_make()
		# the same sum is never asked twice in a row
		for k in 8:
			if q.prompt != before:
				break
			_make()

	func _make() -> void:
		match kind:
			"math":
				var a = randi_range(1, 9)
				var b = randi_range(1, 9)
				var ans = a + b
				var op = "+"
				if randf() < 0.4:
					if a < b:
						var tmp = a
						a = b
						b = tmp
					ans = a - b
					op = "-"
				var ch = [ans]
				while ch.size() < 3:
					var w = ans + [-3, -2, -1, 1, 2, 3].pick_random()
					if w >= 0 and not ch.has(w):
						ch.append(w)
				ch.shuffle()
				var labels = []
				for v in ch:
					labels.append(str(v))
				q = {"prompt": "%d %s %d = ?" % [a, op, b], "emoji": "", "choices": labels, "answer": ch.find(ans)}
			"spell":
				var w = WORDS[Bag.next("spell", WORDS.size())]
				var word: String = w[0]
				var i = randi() % word.length()
				var letter = word[i]
				var shown = ""
				for k in word.length():
					shown += ("_" if k == i else word[k]) + " "
				var ch = [letter]
				while ch.size() < 3:
					var l = char(65 + randi() % 26)
					if not ch.has(l):
						ch.append(l)
				ch.shuffle()
				q = {"prompt": shown.strip_edges(), "emoji": w[1], "choices": ch, "answer": ch.find(letter)}
			"teacher":
				var a = randi_range(1, 9)
				var b = randi_range(1, 9)
				var right = randf() < 0.5
				var shown = a + b if right else a + b + [-2, -1, 1, 2].pick_random()
				q = {"prompt": "%d + %d = %d" % [a, b, shown], "emoji": "", "choices": ["✔ Right", "✖ Wrong"], "answer": 0 if right else 1}

	func layout() -> Array:
		var n = q.choices.size()
		var w = 190.0
		var gap = 24.0
		var total = n * w + (n - 1) * gap
		var out = []
		for i in n:
			out.append({"x": cx() - total * 0.5 + i * (w + gap), "y": 372.0, "w": w, "h": 110.0})
		return out

	func update(dt: float) -> void:
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				gen()

	func draw(ci: CanvasItem) -> void:
		var bgc = {"math": "#bfe3c8", "spell": "#ffe9b0", "teacher": "#cfe0ff"}
		bg(ci, Color(bgc[kind]))
		Art.rr(ci, cx() - 330, 84, 660, 256, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 314, 100, 628, 224, 14, Color("#2f6b4f"))
		var tc = Color.WHITE
		if q.emoji != "":
			Art.txt(ci, q.emoji, cx(), 170, 84, Color.WHITE)
			Art.txt(ci, q.prompt, cx(), 272, 40, tc)
		else:
			Art.txt(ci, q.prompt, cx(), 212, 76, tc)
		var L = layout()
		for i in L.size():
			var col = Color.WHITE
			if picked >= 0:
				if i == q.answer:
					col = Color("#8fe39a")
				elif i == picked:
					col = Color("#ff9a9a")
			var s: String = q.choices[i]
			Art.button(ci, L[i], col, s, 52 if s.length() <= 2 else 32)

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		var L = layout()
		for i in L.size():
			if Art.hit(L[i], x, y):
				picked = i
				if i == q.answer:
					good(x, y - 40)
					lock = 0.45
				else:
					time -= 4.0
					bad(x, y - 40, "-4 seconds!")
					lock = 1.0


# ---------------------------------------------------------- counting class

class Count extends Game:
	const PAT := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8],
		7: [0, 2, 3, 4, 5, 6, 8], 8: [0, 1, 2, 3, 5, 6, 7, 8], 9: [0, 1, 2, 3, 4, 5, 6, 7, 8]}
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77"]
	var target := 1
	var counts := []
	var answer := 0
	var picked := -1
	var lock := 0.0

	func _init() -> void:
		title = "Counting Class"
		how = "Look at the big number, then tap the card with that many dots!\nA wrong card makes the clock run down faster."
		job = false
		pay = 4.0
		time = 45.0

	func init() -> void:
		gen()

	func gen() -> void:
		picked = -1
		var last = target
		while target == last:
			target = randi_range(1, 9)
		counts = [target]
		while counts.size() < 3:
			var w = target + [-2, -1, 1, 2].pick_random()
			if w >= 1 and w <= 9 and not counts.has(w):
				counts.append(w)
		counts.shuffle()
		answer = counts.find(target)

	func cards() -> Array:
		var out = []
		for i in 3:
			out.append({"x": cx() - 315 + i * 220.0, "y": 262.0, "w": 190.0, "h": 190.0})
		return out

	func update(dt: float) -> void:
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				if picked == answer:
					gen()
				picked = -1

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		var C = cards()
		for i in 3:
			if Art.hit(C[i], x, y):
				picked = i
				if i == answer:
					good(x, y - 60)
					lock = 0.45
				else:
					time -= 4.0
					bad(x, y - 60, "-4 seconds!")
					lock = 0.6

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe3c8"))
		Art.rr(ci, cx() - 330, 80, 660, 160, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 316, 94, 632, 132, 14, Color("#2f6b4f"))
		Art.txt(ci, "Find", cx() - 150, 160, 40, Color(1, 1, 1, 0.85))
		Art.circ(ci, cx(), 160, 54, Color("#ffd93d"))
		Art.txt(ci, str(target), cx(), 160, 84, Color("#444455"))
		Art.txt(ci, "dots", cx() + 150, 160, 40, Color(1, 1, 1, 0.85))
		var C = cards()
		for i in 3:
			var col = Color.WHITE
			if picked >= 0 and i == picked:
				col = Color("#8fe39a") if i == answer else Color("#ff9a9a")
			Art.button(ci, C[i], col)
			for slot in PAT[counts[i]]:
				Art.circ(ci, C[i].x + 45 + (slot % 3) * 50.0, C[i].y + 45 + (slot / 3) * 50.0, 18, Color(COLS[i]))


# ------------------------------------- easy class: learn and trace
# Numbers, letters and shapes are made of strokes. The player follows each stroke with a finger.

class Trace extends Game:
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
			"1": return [ln([30, 32, 54, 8, 54, 132])]
			"2": return [arc(50, 40, 32, 32, -160, 45) + ln([18, 132, 84, 132])]
			"3": return [arc(48, 38, 30, 30, -150, 90) + arc(48, 100, 34, 32, -90, 150)]
			"4": return [ln([64, 8, 14, 92, 88, 92]), ln([64, 8, 64, 132])]
			"5": return [ln([28, 8, 28, 59]) + arc(46, 92, 36, 38, -120, 150), ln([28, 8, 80, 8])]
			"6": return [ln([72, 10, 48, 30, 28, 60]) + arc(50, 96, 30, 34, 180, -180)]
			"7": return [ln([16, 8, 86, 8, 40, 132])]
			"8": return [arc(50, 38, 26, 28, 90, 450) + arc(50, 100, 32, 34, -90, -450)]
			"9": return [arc(48, 42, 30, 32, 0, -360) + ln([78, 42, 74, 132])]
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
			motion.play(&"ink", sp(s.back()), Color("#37b5ac"))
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
		painter(ci, Vector2(x0 - 74, 471), 0.61, ink, finger)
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


# ------------------------------------ shapes class: find it / what comes next

class Shapes extends Game:
	const IDS := ["circle", "square", "triangle", "star", "heart", "diamond"]
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77", "#ffd23f", "#9b5de5", "#ff9f43"]
	var kind := "shapes"
	var seq := []          # pattern mode: the row of shapes shown
	var choices := []      # each is [shape id, color]
	var answer := 0
	var picked := -1
	var lock := 0.0

	func _init(k: String) -> void:
		kind = k
		job = false
		pay = 4.0
		time = 45.0
		if k == "shapes":
			title = "Shape Class"
			how = "Read the name, then tap the right shape!\nA wrong answer makes the clock run down faster."
		else:
			title = "Pattern Class"
			how = "Look at the row of shapes. Which one comes next?\nA wrong answer makes the clock run down faster."

	func init() -> void:
		gen()

	func gen() -> void:
		picked = -1
		var ids = IDS.duplicate()
		ids.shuffle()
		var cols = COLS.duplicate()
		cols.shuffle()
		if kind == "shapes":
			choices = [[ids[0], cols[0]], [ids[1], cols[1]], [ids[2], cols[2]]]
			answer = randi() % 3
			return
		var el = [[ids[0], cols[0]], [ids[1], cols[1]], [ids[2], cols[2]]]
		var unit = [[0, 1], [0, 1], [0, 0, 1], [0, 1, 1], [0, 1, 2]].pick_random()
		seq = []
		var n = 6 if unit.size() == 3 else 5
		for i in n:
			seq.append(el[unit[i % unit.size()]])
		var right = el[unit[n % unit.size()]]
		choices = [el[0], el[1], el[2]]
		choices.shuffle()
		answer = choices.find(right)

	func cards() -> Array:
		var out = []
		for i in 3:
			out.append({"x": cx() - 315 + i * 220.0, "y": 330.0, "w": 190.0, "h": 170.0})
		return out

	func update(dt: float) -> void:
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				if picked == answer:
					gen()
				picked = -1

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		var C = cards()
		for i in 3:
			if Art.hit(C[i], x, y):
				picked = i
				if i == answer:
					good(x, y - 60)
					lock = 0.5
				else:
					time -= 4.0
					bad(x, y - 60, "-4 seconds!")
					lock = 0.6

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#d9ecff"))
		Art.rr(ci, cx() - 350, 84, 700, 216, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 336, 98, 672, 188, 14, Color("#2f6b4f"))
		if kind == "shapes":
			Art.txt(ci, "Tap the", cx(), 150, 34, Color(1, 1, 1, 0.85))
			Art.txt(ci, Art.SHAPE_NAMES[choices[answer][0]], cx(), 218, 70, Color("#ffe066"))
		else:
			var n = seq.size() + 1
			for i in n:
				var sx = cx() + (i - (n - 1) * 0.5) * 92.0
				if i < seq.size():
					Art.shape(ci, seq[i][0], sx, 176, 34, Color(seq[i][1]))
				else:
					Art.rr(ci, sx - 40, 136, 80, 80, 14, Color(1, 1, 1, 0.2))
					Art.txt(ci, "?", sx, 176, 54, Color.WHITE)
			Art.txt(ci, "What comes next?", cx(), 252, 26, Color(1, 1, 1, 0.85))
		var C = cards()
		for i in 3:
			var col = Color.WHITE
			if picked >= 0 and i == picked:
				col = Color("#8fe39a") if i == answer else Color("#ff9a9a")
			Art.button(ci, C[i], col)
			Art.shape(ci, choices[i][0], C[i].x + 95, C[i].y + 84, 54, Color(choices[i][1]))


# -------------------------------------------- hard letters: spell the word

class Words extends Game:
	var word := ""
	var pic := ""
	var tiles := []
	var pos := 0
	var wait := 0.0
	var wrong := -1
	var shake := 0.0

	func _init() -> void:
		title = "Spelling Class"
		how = "Look at the picture and spell the word.\nTap the letters in the right order! A wrong letter costs time."
		job = false
		pay = 6.0
		time = 60.0

	func init() -> void:
		gen()

	func gen() -> void:
		var w = Quiz.WORDS[Bag.next("words", Quiz.WORDS.size())]
		word = w[0]
		pic = w[1]
		pos = 0
		tiles = []
		for i in word.length():
			tiles.append({"ch": word[i], "used": false})
		while tiles.size() < word.length() + 2:
			var l = char(65 + randi() % 26)
			if not word.contains(l):
				tiles.append({"ch": l, "used": false})
		tiles.shuffle()

	func rect(i: int) -> Dictionary:
		var n = tiles.size()
		return {"x": cx() - n * 56.0 + i * 112.0 + 6.0, "y": 404.0, "w": 100.0, "h": 100.0}

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		if wait > 0.0:
			wait -= dt
			if wait <= 0.0:
				gen()

	func down(x: float, y: float) -> void:
		if wait > 0.0:
			return
		for i in tiles.size():
			if not tiles[i].used and Art.hit(rect(i), x, y):
				if tiles[i].ch == word[pos]:
					tiles[i].used = true
					pos += 1
					Snd.sfx("pop")
					if pos == word.length():
						good(cx(), 150)
						wait = 0.9
				else:
					time -= 3.0
					wrong = i
					shake = 0.35
					bad(x, y - 50, "-3 seconds!")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#ffe9b0"))
		Art.rr(ci, cx() - 330, 84, 660, 290, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 316, 98, 632, 262, 14, Color("#2f6b4f"))
		Art.txt(ci, pic, cx(), 176, 96, Color.WHITE)
		var n = word.length()
		for i in n:
			var sx = cx() + (i - (n - 1) * 0.5) * 78.0
			Art.rr(ci, sx - 30, 318, 60, 6, 3, Color(1, 1, 1, 0.8))
			if i < pos:
				Art.txt(ci, word[i], sx, 286, 52, Color("#ffe066") if wait > 0.0 else Color.WHITE)
		for i in tiles.size():
			var r = rect(i)
			if tiles[i].used:
				Art.rr(ci, r.x, r.y, r.w, r.h, 20, Color(1, 1, 1, 0.3))
				continue
			var sx = sin(shake * 70.0) * 7.0 if (i == wrong and shake > 0.0) else 0.0
			Art.button(ci, {"x": r.x + sx, "y": r.y, "w": r.w, "h": r.h}, Color("#ffb3b3") if (i == wrong and shake > 0.0) else Color.WHITE, tiles[i].ch, 52)


# ------------------------------------------------------- bank teller

class Bank extends Game:
	const COINS := [1, 2, 5, 10]
	const COIN_COL := {1: "#d99a5b", 2: "#c9d3e0", 5: "#ffd23f", 10: "#ffb400"}
	var cust := {}
	var want := 0
	var given := []
	var wait := 0.0
	var shake := 0.0
	var state := "in"
	var st := 0.0

	func _init() -> void:
		title = "Bank Teller"
		how = "Drag coins onto the tray to match the amount the customer wants. You can also tap a coin."
		pay = 6.0
		time = 55.0

	func init() -> void:
		new_customer()

	func new_customer() -> void:
		cust = G.random_char()
		var top = 6 + min(14, score * 3)
		var last = want
		while want == last:
			want = randi_range(3, top)
		given = []
		state = "in"
		st = 0.0

	func total() -> int:
		var s = 0
		for c in given:
			s += c
		return s

	func buttons() -> Array:
		var out = []
		for i in 4:
			out.append({"x": cx() - 254 + i * 130.0, "y": 408.0, "w": 118.0, "h": 112.0})
		return out

	func update(dt: float) -> void:
		st += dt
		shake = max(0.0, shake - dt)
		if state == "in" and st > 0.45:
			state = "wait"
		elif state == "happy" and st > 1.0:
			new_customer()

	func down(x: float, y: float) -> void:
		if state != "wait":
			return
		var B = buttons()
		for i in 4:
			if Art.hit(B[i], x, y):
				given.append(COINS[i])
				Snd.sfx("coin")
				var s = total()
				if s == want:
					good(cx() + 60, 200)
					state = "happy"
					st = 0.0
				elif s > want:
					time -= 3.0
					bad(cx() + 60, 250, "Too many! -3 seconds")
					given = []
					shake = 0.35
				return

	func coin(ci: CanvasItem, v: int, x: float, y: float, r: float) -> void:
		var c = Color(COIN_COL[v])
		Art.circ(ci, x, y + r * 0.1, r, c.darkened(0.3))
		Art.circ(ci, x, y, r, c)
		Art.circ(ci, x, y, r * 0.78, c.lightened(0.25))
		Art.txt(ci, str(v), x, y, int(r * 0.95), Color("#5a4420"))


# ------------------------------------------------------------ race track

class Race extends Game:
	const LEN := 12000.0
	const LANE_Y := [262.0, 352.0, 442.0]
	const PX := 190.0
	var dist := 0.0
	var speed := 0.0
	var boost := 0.0
	var lane := 1
	var y := 352.0
	var objs := []
	var rivals := []
	var count := 2.4
	var fin := -1.0
	var place := 0
	var me := {}

	func _init() -> void:
		title = "Bloom Raceway"
		how = "Tap a lane to steer your kart. Dodge the cones, grab the stars ⭐ and zoom over the ⚡ pads!\nFinish before the other racers to win bonus stars."
		job = false
		no_timer = true
		fun = 30
		pay = 2.0
		max_pay = 50

	func init() -> void:
		me = G.in_uniform("race")
		var d = 900.0
		while d < LEN - 500.0:
			var l = randi() % 3
			var r = randf()
			objs.append({"d": d, "lane": l, "kind": "cone" if r < 0.5 else ("star" if r < 0.85 else "boost"), "hit": false})
			if r < 0.2:
				objs.append({"d": d, "lane": (l + 1 + randi() % 2) % 3, "kind": "cone", "hit": false})
			d += randf_range(300.0, 480.0)
		# the other racers are different every race: their colours, lanes and how fast each is
		var cols = ["#4d96ff", "#6bcb77", "#9b5de5", "#ff9f43", "#ff8ac4", "#22b8a0"]
		cols.shuffle()
		var lanes = [[0, 2, 0], [2, 0, 2], [0, 2, 1], [2, 0, 1]].pick_random()
		var fast = [318.0, 352.0, 386.0]
		fast.shuffle()
		for i in 3:
			var rl = lanes[i]
			rivals.append({"i": i, "d": [150.0, 150.0, -40.0][i], "v": fast[i] + randf_range(-10.0, 10.0), "lane": rl, "y": LANE_Y[rl], "c": G.random_char(), "col": Color(cols[i]), "done": false})

	func update(dt: float) -> void:
		if count > 0.0:
			count -= dt
			return
		if fin >= 0.0:
			fin += dt
			dist += speed * dt
			speed = max(0.0, speed - 260.0 * dt)
			if fin > 1.8:
				over = true
			return
		boost = max(0.0, boost - dt)
		var top = 640.0 if boost > 0.0 else 440.0
		speed = move_toward(speed, top, (520.0 if boost > 0.0 else 170.0) * dt)
		dist += speed * dt
		y = move_toward(y, LANE_Y[lane], 620.0 * dt)
		var cur = 0
		for i in 3:
			if abs(y - LANE_Y[i]) < abs(y - LANE_Y[cur]):
				cur = i
		for o in objs:
			if not o.hit and o.lane == cur and abs(o.d - dist) < 58.0:
				o.hit = true
				match o.kind:
					"cone":
						speed = 130.0
						boost = 0.0
						bad(PX + 40, y - 70, "Bump!")
					"star":
						good(PX + 40, y - 70)
					"boost":
						boost = 1.6
						Snd.sfx("race_boost")
						pop(PX + 40, y - 70, "Zoom! ⚡", Color("#8fe3ff"))
		var ahead = 0
		for r in rivals:
			r.d += (r.v + sin(t * 0.6 + r.i * 2.0) * 30.0) * dt
			# rivals steer out of the way instead of driving through the player
			if r.lane == lane and abs(r.d - dist) < 210.0:
				var free = [0, 1, 2]
				free.erase(lane)
				for o in rivals:
					if o != r and abs(o.d - r.d) < 210.0:
						free.erase(o.lane)
				if not free.is_empty():
					r.lane = free[0] if abs(free[0] - r.lane) <= abs(free[free.size() - 1] - r.lane) else free[free.size() - 1]
			r.y = move_toward(r.y, LANE_Y[r.lane], 300.0 * dt)
			if r.d >= LEN:
				r.done = true
			if r.done:
				ahead += 1
		if dist >= LEN or t > 90.0:
			place = ahead + 1
			var bonus = [10, 6, 4, 2][place - 1]
			score += bonus
			fin = 0.0
			Snd.sfx("race_finish")
			pop(cx(), 250, "+%d ⭐" % bonus, Color("#ffd93d"))

	func down(_x: float, y_: float) -> void:
		lane = clampi(int((y_ - 217.0) / 90.0), 0, 2)
	func move(_x: float, y_: float) -> void:
		lane = clampi(int((y_ - 217.0) / 90.0), 0, 2)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#7fd18b"))
		# the crowd
		ci.draw_rect(Rect2(-200, 70, vw + 400, 132), Color("#c9d3e0"))
		var off = fposmod(dist * 0.5, 40.0)
		for r in 3:
			for k in range(-1, int(vw / 40.0) + 2):
				var sx = k * 40.0 - off + r * 13.0
				var n = int(floor((dist * 0.5 + k * 40.0 - off) / 40.0 + 0.5)) + r * 3
				Art.circ(ci, sx, 124 + r * 26.0, 11, Color(Shapes.COLS[posmod(n, 6)]))
		ci.draw_rect(Rect2(-200, 194, vw + 400, 10), Color("#8a8f9c"))
		# road
		ci.draw_rect(Rect2(-200, 204, vw + 400, 296), Color("#6f7480"))
		var o2 = fposmod(dist, 120.0)
		for k in range(-1, int(vw / 60.0) + 3):
			var sx = k * 60.0 - fposmod(dist, 120.0)
			ci.draw_rect(Rect2(sx, 204, 60.5, 10), Color("#ff5a5a") if posmod(k, 2) == 0 else Color.WHITE)
			ci.draw_rect(Rect2(sx, 490, 60.5, 10), Color("#ff5a5a") if posmod(k, 2) == 0 else Color.WHITE)
		for k in range(-1, int(vw / 120.0) + 2):
			for ly in [307.0, 397.0]:
				Art.rr(ci, k * 120.0 - o2, ly - 3, 60, 6, 3, Color(1, 1, 1, 0.6))
		# finish line
		var fx_ = PX + (LEN - dist)
		if fx_ < vw + 100.0:
			for r in 12:
				for k in 2:
					ci.draw_rect(Rect2(fx_ + k * 24.0, 214 + r * 23.0, 24.5, 23.5), Art.DARK if (r + k) % 2 == 0 else Color.WHITE)
		for o in objs:
			var sx = PX + (o.d - dist)
			if sx < -80.0 or sx > vw + 80.0:
				continue
			var ly = LANE_Y[o.lane] + 24.0
			match o.kind:
				"cone":
					if o.hit:
						Art.polyf(ci, [sx - 8, ly - 4, sx + 42, ly - 18, sx + 40, ly + 4], Color("#ff9f43"))
					else:
						Art.rr(ci, sx - 22, ly - 6, 44, 10, 4, Color("#e07a20"))
						Art.polyf(ci, [sx - 15, ly - 4, sx + 15, ly - 4, sx + 4, ly - 50, sx - 4, ly - 50], Color("#ff9f43"))
						Art.polyf(ci, [sx - 10.5, ly - 22, sx + 10.5, ly - 22, sx + 8, ly - 33, sx - 8, ly - 33], Color.WHITE)
				"star":
					if not o.hit:
						Art.star(ci, sx, ly - 30 + sin(t * 5.0 + o.d) * 5.0, 24, Color("#ffd23f"))
				"boost":
					Art.rr(ci, sx - 44, ly - 28, 88, 40, 10, Color("#3fb8ff"))
					for k in 3:
						Art.polyf(ci, [sx - 30 + k * 22, ly - 22, sx - 16 + k * 22, ly - 8, sx - 30 + k * 22, ly + 6, sx - 22 + k * 22, ly - 8], Color.WHITE)
		# karts, the far lane first
		var list = []
		for r in rivals:
			list.append([r.y - 1.0, r])
		list.append([y, null])
		list.sort_custom(func(a, b): return a[0] < b[0])
		for it in list:
			if it[1] == null:
				if boost > 0.0:
					for k in 3:
						Art.rr(ci, PX - 120 - k * 34, y + 2 + k * 5 - 8, 40, 6, 3, Color(1, 1, 1, 0.6 - k * 0.15))
				Art.kart(ci, me, PX, y + 24.0, Color(me.topColor), dist * 0.02)
			else:
				var r = it[1]
				var sx = PX + (r.d - dist)
				if sx > -120.0 and sx < vw + 120.0:
					Art.kart(ci, r.c, sx, r.y + 24.0, r.col, r.d * 0.02)
		# how far everyone is
		Art.rr(ci, cx() - 250, 78, 500, 20, 10, Color(1, 1, 1, 0.9))
		Art.txt(ci, "🏁", cx() + 262, 88, 20, Color.WHITE)
		for r in rivals:
			Art.circ(ci, cx() - 240 + 480.0 * clamp(r.d / LEN, 0.0, 1.0), 88, 6, r.col)
		Art.circ(ci, cx() - 240 + 480.0 * clamp(dist / LEN, 0.0, 1.0), 88, 9, Color("#ff5a5a"))
		if count > 0.0:
			var n = int(ceil(count / 0.8))
			Art.circ(ci, cx(), 300, 70, Color(0.2, 0.2, 0.3, 0.75))
			Art.txt(ci, str(n), cx(), 300, 84, Color.WHITE)
		elif t < 3.3:
			Art.txt(ci, "GO!", cx(), 300, 84, Color.WHITE)
		if fin >= 0.0:
			Art.rr(ci, cx() - 200, 300, 400, 80, 24, Color(0.2, 0.2, 0.3, 0.8))
			Art.txt(ci, "🏁 %s place!" % ["1st", "2nd", "3rd", "4th"][place - 1], cx(), 340, 40, Color.WHITE)


# ------------------------------------------------- mail carrier: find the match

class Match extends Game:
	const PICS := ["🐶", "🐱", "🐸", "🦊", "🐼", "🐵", "🦁", "🐷", "🐰", "🐻", "🐔", "🐙", "🦋", "🐢", "🐝", "🐳",
		"🌵", "🍄", "🌈", "⚽", "🚗", "🚀", "🎈", "🎁"]
	var tiles := []
	var target := -1
	var wrong := -1
	var shake := 0.0
	var slide := 0.0
	var peek := 0.0       # seconds left of the first look at every stamp

	func _init() -> void:
		title = "Mail Match"
		how = "The stamps are hidden under the tiles. Take a good look at the start, then remember where each one is!\nTap the tile that hides the letter's stamp. A wrong tile shows itself for a moment and costs a little time."
		hat = "mail"
		pay = 4.0
		time = 60.0

	func init() -> void:
		var p = PICS.duplicate()
		p.shuffle()
		for i in 8:
			tiles.append({"pic": p[i], "gone": false, "up": 0.0})
		peek = 3.0
		next()

	## A tile shows its stamp during the first look, and for a moment after a wrong tap.
	func face_up(i: int) -> bool:
		return peek > 0.0 or tiles[i].up > 0.0

	func next() -> void:
		var left = []
		for i in tiles.size():
			if not tiles[i].gone:
				left.append(i)
		if left.is_empty():
			target = -1
			score += 3
			pop(cx(), 200, "All delivered! +3 ⭐", Color("#ffd93d"))
			over = true
			return
		target = left.pick_random()
		slide = 0.0

	func rect(i: int) -> Dictionary:
		return {"x": cx() - 229 + (i % 4) * 116.0, "y": 286.0 + (i / 4) * 116.0, "w": 104.0, "h": 104.0}

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		slide = min(1.0, slide + dt * 4.0)
		if peek > 0.0:
			peek -= dt
		for tl in tiles:
			tl.up = max(0.0, tl.up - dt)
			var face := 1.0 if peek > 0 or tl.up > 0 else 0.0
			tl.flip = move_toward(tl.get("flip", 1.0), face, dt*6)

	func down(x: float, y: float) -> void:
		if target < 0:
			return
		for i in tiles.size():
			if not tiles[i].gone and Art.hit(rect(i), x, y):
				peek = 0.0
				if i == target:
					tiles[i].gone = true
					good(x, y - 50)
					next()
				else:
					time -= 3.0
					wrong = i
					shake = 0.35
					tiles[i].up = 1.2     # show what was really under it
					bad(x, y - 50, "-3 seconds!")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#cfe6ff"))
		ci.draw_rect(Rect2(-200, 262, vw + 400, 2000), Color("#b5d4f5"))
		# A pigeonhole cabinet and a counter edged with brass studs.
		for side in [-1,1]:
			var mx: float = cx()+side*321
			Art.rr(ci,mx-113,93,226,174,14,Color("#86573f"))
			for row in 3:
				for col in 3:
					var x: float = mx-104+col*70
					var y := 101+row*52
					Art.rr(ci,x,y,66,48,6,Color("#c28153"))
					Art.rr(ci,x+6,y+7,54,12,4,Color("#5c3c39"))
					Art.rr(ci,x+18,y+26,30,14,2,Color("#ffde8a"))
					Art.rr(ci,x+22,y+30,22,6,2,Color("#fffbe8"))
		Art.rr(ci,-200,251,vw+400,21,5,Color("#cf956b"))
		for k in 16: Art.circ(ci,30+k*66,261,4,Color("#ffdf8e"))
		# the letter
		var ex = cx() if G.reduced_motion() else cx() + (1.0 - slide) * 260.0
		Art.rr(ci, ex - 150, 86, 300, 160, 14, Color(0, 0, 0, 0.12))
		Art.rr(ci, ex - 150, 80, 300, 160, 14, Color.WHITE)
		Art.polyf(ci, [ex - 150, 92, ex, 170, ex + 150, 92, ex + 150, 84, ex - 150, 84], Color("#e9eef5"))
		for k in 3:
			Art.rr(ci, ex - 122, 186 + k * 14, 110 - k * 20, 6, 3, Color("#c9d3e0"))
		Art.rr(ci, ex + 34, 100, 96, 96, 10, Color("#ffe9a8"))
		Art.rr(ci, ex + 40, 106, 84, 84, 6, Color.WHITE)
		if target >= 0:
			Art.txt(ci, tiles[target].pic, ex + 82, 148, 58, Color.WHITE)
		Art.txt(ci, "Look carefully!" if peek > 0.0 else "Where is it?", ex - 62, 130, 18, Color("#667"))
		for i in tiles.size():
			var r = rect(i)
			if tiles[i].gone:
				Art.rr(ci, r.x, r.y, r.w, r.h, 20, Color(1, 1, 1, 0.25))
				continue
			var sx = sin(shake * 70.0) * 7.0 if i == wrong and shake > 0 and not G.reduced_motion() else 0.0
			var b = {"x": r.x + sx, "y": r.y, "w": r.w, "h": r.h}
			var face := 1.0 if face_up(i) else 0.0
			if not G.reduced_motion():
				face = tiles[i].get("flip", face)
				Motion.flip(ci, b, face)
			if face >= 0.5:
				Art.button(ci, b, Color("#ffb3b3") if (i == wrong and tiles[i].up > 0.0) else Color.WHITE)
				Art.txt(ci, tiles[i].pic, b.x + b.w * 0.5, b.y + b.h * 0.5, 54, Color.WHITE)
			else:
				# face down: the back of an envelope
				Art.button(ci, b, Color("#6fa8ff"))
				Art.polyf(ci, [b.x + 14, b.y + 26, b.x + b.w * 0.5, b.y + 60, b.x + b.w - 14, b.y + 26, b.x + b.w - 14, b.y + 22, b.x + 14, b.y + 22], Color("#9cc4ff"))
				Art.circ(ci,b.x+b.w*0.5,b.y+60,14,Color("#d84d65"))
				Art.heart(ci,b.x+b.w*0.5,b.y+61,0.8,Color("#ffe4ab"))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)


# ------------------------------------------------------- chef: the diner

class Diner extends Game:
	# what goes into each dish, so the chef really makes the food
	const ING := {"bread": "🍞", "meat": "🥩", "lettuce": "🥬", "tomato": "🍅", "cheese": "🧀", "potato": "🥔",
		"orange": "🍊", "egg": "🥚", "milk": "🥛", "berry": "🍓", "banana": "🍌", "carrot": "🥕"}
	const ING_NAMES := {"flour":"Flour", "cocoa":"Chocolate", "lemon":"Lemon", "bread": "Bread", "meat": "Meat", "lettuce": "Lettuce", "tomato": "Tomato", "cheese": "Cheese",
		"potato": "Potato", "orange": "Orange", "egg": "Egg", "milk": "Milk", "berry": "Berry", "banana": "Banana", "carrot": "Carrot"}
	const DISHES := [
		{"name": "Fries", "pic": "🍟", "needs": ["potato"]},
		{"name": "Orange juice", "pic": "🧃", "needs": ["orange"]},
		{"name": "Cheese toast", "pic": "🥪", "needs": ["bread", "cheese"]},
		{"name": "Omelet", "pic": "🍳", "needs": ["egg", "cheese"]},
		{"name": "Milkshake", "pic": "🥤", "needs": ["milk", "berry"]},
		{"name": "Salad", "pic": "🥗", "needs": ["lettuce", "tomato", "carrot"]},
		{"name": "Burger", "pic": "🍔", "needs": ["bread", "meat", "lettuce"]},
		{"name": "Pizza", "pic": "🍕", "needs": ["bread", "tomato", "cheese"]},
		{"name": "Pancakes", "pic": "🥞", "needs": ["egg", "milk", "banana"]},
		{"name": "Milk", "pic": "🥛", "needs": ["milk"]},
		{"name": "Hot dog", "pic": "🌭", "needs": ["bread", "meat"]},
		{"name": "Soup", "pic": "🍲", "needs": ["carrot", "potato"]},
		{"name": "Banana split", "pic": "🍨", "needs": ["banana", "berry"]},
		{"name": "Fruit cup", "pic": "🍧", "needs": ["orange", "berry"]},
		{"name": "Potato mash", "pic": "🥣", "needs": ["potato", "milk"]},
		{"name": "Taco", "pic": "🌮", "needs": ["meat", "lettuce", "cheese"]},
		{"name": "Stew", "pic": "🥘", "needs": ["meat", "potato", "carrot"]},
		{"name": "Smoothie", "pic": "🍹", "needs": ["banana", "berry", "orange"]},
		{"name":"Banana shake", "pic":"🥤", "art":"shake", "needs":["banana","milk"]},
		{"name":"Tomato toast", "pic":"🍞", "art":"toast", "needs":["bread","tomato"]},
		{"name":"Cheesy potato", "pic":"🥔", "art":"spud", "needs":["potato","cheese"]},
		{"name":"Tomato salad", "pic":"🥗", "art":"salad", "needs":["tomato","cheese"]},
		{"name":"Sunrise juice", "pic":"🍹", "art":"sunrise", "needs":["orange","carrot"]},
		{"name": "Wrap", "pic": "🥙", "needs": ["bread", "lettuce", "tomato"]},
	]
	const BAKES := [
		{"name":"Berry tart","art":"tart","needs":["flour","egg","berry"]},
		{"name":"Cocoa roll","art":"roll","needs":["flour","milk","cocoa"]},
		{"name":"Lemon cake","art":"lemon_cake","needs":["flour","egg","milk","lemon"]},
		{"name":"Jam bun","art":"bun","needs":["flour","milk","berry"]},
		{"name":"Choc cookie","art":"cookie","needs":["flour","egg","cocoa"]},
		{"name":"Citrus twist","art":"twist","needs":["flour","milk","lemon"]},
	]
	const PANTRY := ["flour","egg","milk","berry","cocoa","lemon"]
	const TRAY := 6
	var baking := false
	var cust := {}
	var dish := {}
	var want := []
	var tray := []
	var served := [] # Ingredients committed to the current order, in any order within a batch.
	var batch := []
	var topping := []
	var machine := 0
	var phase := "load"
	var line := []
	var patience := 1.0
	var pat_time := 30.0
	var ticket := 0
	var carry := -1
	var state := "in"
	var st := 0.0

	func _init(bake := false) -> void:
		baking = bake
		title = "Pastry chef" if baking else "Bloom Diner"
		how = "Mix the dough, bake it, then decorate each pastry to match the order." if baking else "Fill the station with all the pictured ingredients, then tap it to cook. Plate the batch, add any toppings and serve!"
		hat = "chef"
		pay = 6.0
		time = 300.0

	func init() -> void:
		var menu := BAKES.duplicate() if baking else DISHES.filter(func(d): return d.needs.size()>1)
		menu.shuffle()
		# A pastry per guest, or a meal and a second course for each diner.
		for i in 6:
			var guest := G.random_char()
			for course in (1 if baking else 2):
				line.append({"guest":guest,"dish":menu.pop_back(),"table":i+1,"course":course})
		new_customer()

	func new_customer() -> void:
		if ticket>0 and line.size()==1:
			over = true
			return
		if ticket>0: line.pop_front()
		ticket += 1
		carry = -1
		cust = line[0].guest
		dish = line[0].dish
		want = dish.needs.duplicate()
		machine = 1
		topping = []
		if baking:
			machine = 0
			topping = [want.back()]
		elif dish.name in ["Milkshake","Smoothie","Banana shake","Sunrise juice"]:
			machine = 2
		elif dish.name in ["Salad","Tomato salad","Fruit cup","Banana split"]:
			machine = 0
		elif dish.name in ["Burger","Taco","Wrap"]:
			topping = ["lettuce"]
		elif dish.name in ["Cheesy potato","Pizza"]:
			topping = ["cheese"]
		batch = want.filter(func(k): return k not in topping)
		tray = want.duplicate()
		var rest := (PANTRY if baking else ING.keys()).filter(func(k): return k not in want)
		rest.shuffle()
		while tray.size()<TRAY: tray.append(rest.pop_back())
		tray.shuffle()
		served = []
		patience = 1.0
		pat_time = 18.0+want.size()*7.0
		phase = "load"
		state = "in"
		st = 0.0

	func buttons() -> Array:
		var out = []
		for i in TRAY:
			out.append({"x": cx() - TRAY * 56.0 + 4.0 + i * 112.0, "y": 420.0, "w": 104.0, "h": 100.0})
		return out

	func update(dt: float) -> void:
		st += dt
		match state:
			"in":
				if st > 0.45:
					state = "wait"
			"wait":
				patience -= dt / pat_time
				if patience <= 0.0:
					patience = 0.0
					state = "angry"
					st = 0.0
					bad(cx() - 230, 150, "They left hungry!")
			"happy":
				if st > 0.8:
					new_customer()
			"angry":
				if st > 1.3:
					# A guest who leaves takes their remaining course with them.
					if line.size()>1 and line[1].table==line[0].table:
						line.pop_front()
						ticket += 1
					new_customer()

	func requested() -> Array:
		if phase=="load": return batch
		if phase=="garnish": return topping
		return []

	func collect(i: int) -> bool:
		if state!="wait" or carry>=0 or i<0 or i>=TRAY or tray[i] in served: return false
		if tray[i] not in requested():
			if tray[i] not in want: patience = maxf(0,patience-.2)
			bad(cx(),330,"Save that for later!" if tray[i] in want else "Check the order!")
			return false
		carry = i
		return true

	func ready() -> bool:
		return phase=="serve"

	func next_station() -> int:
		match phase:
			"load": return machine if carry>=0 else -1
			"process": return machine
			"bake": return 1
			"plate": return 3
			"garnish": return (2 if baking else 3) if carry>=0 else -1
			"serve": return 4
		return -1

	func work(index: int) -> void:
		if state!="wait" or index<0 or index!=next_station(): return
		match phase:
			"load","garnish":
				served.append(tray[carry])
				carry = -1
				if phase=="garnish": phase = "plate" if baking else "serve"
				elif served.size()==batch.size(): phase = "process"
			"process": phase = "bake" if baking else "plate"
			"bake": phase = "garnish"
			"plate": phase = "garnish" if served.size()<want.size() else "serve"
			"serve":
				good(cx()+290,176)
				state = "happy"
				st = 0.0
				return
		if ready(): Snd.sfx("recipe_ready")


# ------------------------------------------------- night life: dance party

class Dance extends Game:
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77", "#ffd93d"]
	const NOTES := [60, 64, 67, 72]
	var seq := []
	var phase := "show"   # show | input | wait
	var pt := 0.0
	var idx := 0
	var lit := -1
	var lit_t := 0.0
	var dancer := Vector2(-90, 327)
	var step_to := Vector2(-90, 327)

	func _init() -> void:
		title = "Dance Party"
		how = "Watch the dance floor light up, then tap the tiles in the same order!"
		job = false
		fun = 40
		pay = 5.0
		time = 60.0

	func init() -> void:
		seq = [randi() % 4, randi() % 4]
		_show()

	func _show() -> void:
		phase = "show"
		pt = -0.3
		idx = 0

	func flash(i: int) -> void:
		lit = i
		lit_t = 0.32
		var tile := pad(i)
		step_to = Vector2(tile.x + tile.w * 0.5 - cx(), tile.y + tile.h - 12)
		Snd.tone(Snd.midi(NOTES[i]), 0.3, "tri", 0.3)

	func pad(i: int) -> Dictionary:
		return {"x": cx() - 170 + (i % 2) * 175.0, "y": 200.0 + (i / 2) * 150.0, "w": 165.0, "h": 140.0}

	func update(dt: float) -> void:
		dancer = step_to if G.reduced_motion() else dancer.move_toward(step_to, 1130 * dt)
		lit_t -= dt
		pt += dt
		if phase == "show" and pt >= 0.5:
			pt = 0.0
			if idx < seq.size():
				flash(seq[idx])
				idx += 1
			else:
				phase = "input"
				idx = 0
		elif phase == "wait" and pt > 0.8:
			_show()

	func down(x: float, y: float) -> void:
		if phase != "input":
			return
		for i in 4:
			if Art.hit(pad(i), x, y):
				flash(i)
				if i == seq[idx]:
					idx += 1
					if idx == seq.size():
						good(cx(), 170)
						seq.append(randi() % 4)
						phase = "wait"
						pt = 0.0
				else:
					time -= 4.0
					bad(x, y - 40, "Oops! Watch again")
					phase = "wait"
					pt = 0.0
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#1d1b3a"))
		for k in 4:
			var bx = cx() + (k - 1.5) * 260.0 + sin(t * 1.3 + k) * 60.0
			Art.polyf(ci, [cx(), 96, bx - 70, 560, bx + 70, 560], Color(Color(COLS[k]), 0.1))
		Art.line(ci, cx(), 62, cx(), 80, Color("#8890b0"), 3)
		Art.circ(ci, cx(), 100, 24, Color("#c9d3e0"))
		Art.circ(ci, cx() - 8 + sin(t * 3.0) * 4.0, 93, 5, Color.WHITE)
		var msg = {"show": "Watch the moves...", "input": "Your turn!", "wait": ""}
		Art.txt(ci, msg[phase], cx(), 160, 30, Color.WHITE)
		for i in 4:
			var p = pad(i)
			var on = lit == i and lit_t > 0.0
			var col = Color(COLS[i])
			if on:
				Art.rr(ci, p.x - 10, p.y - 10, p.w + 20, p.h + 20, 30, Color(col, 0.35))
			Art.button(ci, p, col.lightened(0.25) if on else col.darkened(0.45))
		var me = G.me()
		if not me.is_empty():
			var hop := 0.0 if G.reduced_motion() else sin(PI * maxf(0.0, lit_t) / 0.32)
			var face := 1.0 if step_to.x > 0 else -1.0
			Art.draw_char(ci, me, Art.xf(cx() + dancer.x, dancer.y - hop * 20, 0.69, face),
				{"walk": t * 16 if dancer != step_to else 0.0, "jump": hop, "reach": hop * 0.67})
		var p2 = G.my_pet()
		if not p2.is_empty():
			Art.draw_pet(ci, p2, Art.xf(cx() + 330, 500, 1.5, -1.0), {"walk": t * 10.0})


# ------------------------------------------------------ arcade: balloon pop

class Balloons extends Game:
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77", "#9b5de5", "#ff8ac4", "#00c2c7"]
	var items := []
	var spawn := 0.2

	func _init() -> void:
		title = "Balloon Pop"
		how = "Swipe through balloons or tap to pop them! Gold ones are worth 3. Don't poke the grumpy clouds!"
		job = false
		fun = 25
		pay = 1.0
		max_pay = 25
		time = 30.0

	func update(dt: float) -> void:
		spawn -= dt
		if spawn <= 0.0:
			spawn = randf_range(0.3, 0.6)
			var r = randf()
			items.append({"x": randf_range(70.0, vw - 70.0), "y": 600.0, "vy": randf_range(130.0, 230.0),
				"kind": "gold" if r < 0.12 else ("cloud" if r < 0.3 else "norm"), "col": COLS.pick_random(), "ph": randf() * 6.0, "gone": false})
		for it in items:
			it.y -= it.vy * dt
		items = items.filter(func(it): return not it.gone and it.y > -80.0)

	func down(x: float, y: float) -> void:
		for i in range(items.size() - 1, -1, -1):
			var it = items[i]
			if not it.gone and abs(x - it.x) < 48.0 and abs(y - it.y) < 54.0:
				it.gone = true
				var at := Vector2(it.x + sin(t*2 + it.get("ph", 0.0))*8, it.y)
				var label_y: float = it.y-65 if it.y > 157 else it.y+84
				if it.kind == "cloud":
					motion.play(&"rain", at, Color("#89d7ff"))
					score = max(0, score - 2)
					bad(it.x, label_y, "Grumpy! -2")
				elif it.kind == "gold":
					motion.play(&"pop", at, Color("#ffd23f"))
					score += 3
					Snd.sfx("coin")
					pop(it.x, label_y, "+3 ⭐", Color("#ffd93d"))
				else:
					motion.play(&"pop", at, Color(it.get("col", COLS[0])))
					good(it.x, label_y)
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#2a2550"))
		for k in range(0, int(vw / 60.0) + 2):
			ci.draw_rect(Rect2(k * 60.0, 60, 2, 2000), Color(1, 1, 1, 0.05))
		for k in 10:
			ci.draw_rect(Rect2(-200, 60 + k * 60.0, vw + 400, 2), Color(1, 1, 1, 0.05))
		for it in items:
			var x = it.x + sin(t * 2.0 + it.ph) * 8.0
			if it.kind == "cloud":
				Art.ell(ci, x, it.y, 44, 26, Color("#aab2c8"))
				Art.circ(ci, x - 24, it.y - 12, 20, Color("#aab2c8"))
				Art.circ(ci, x + 14, it.y - 18, 24, Color("#aab2c8"))
				Art.line(ci, x - 18, it.y - 10, x - 6, it.y - 5, Color("#444455"), 3)
				Art.line(ci, x + 18, it.y - 10, x + 6, it.y - 5, Color("#444455"), 3)
				ci.draw_arc(Vector2(x, it.y + 14), 8, PI * 1.15, PI * 1.85, 8, Color("#444455"), 3, true)
			else:
				var col = Color("#ffd23f") if it.kind == "gold" else Color(it.col)
				Art.line(ci, x, it.y + 44, x + 4, it.y + 86, Color(1, 1, 1, 0.5), 1.5)
				Art.ell(ci, x, it.y, 36, 44, col)
				Art.polyf(ci, [x - 7, it.y + 50, x + 7, it.y + 50, x, it.y + 40], col)
				Art.ell(ci, x - 12, it.y - 16, 8, 12, Color(1, 1, 1, 0.35))
				if it.kind == "gold":
					Art.star(ci, x, it.y, 16, Color.WHITE)


# ----------------------------------------------------- library: book pairs

class Pairs extends Game:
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
			cards.append({"pic": s, "up": true, "gone": false, "flip": 1.0})

	func rect(i: int) -> Dictionary:
		return {"x": cx() - 284 + (i % 4) * 144.0, "y": 84.0 + (i / 4) * 146.0, "w": 132.0, "h": 134.0}

	func update(dt: float) -> void:
		if peek > 0.0:
			peek -= dt
			if peek <= 0.0:
				for c in cards:
					c.up = false
			else:
				return
		for c in cards:
			c.flip = move_toward(c.get("flip", 1.0), 1.0 if c.up else 0.0, dt*6)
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
				continue
			var face := 1.0 if c.up else 0.0
			if not G.reduced_motion():
				face = c.get("flip", face)
				var scale := 1.0
				if wait > 0 and (i == first or i == second) and cards[first].pic == cards[second].pic:
					var close := clampf(1.0-wait/0.23, 0, 1)
					scale = 1.0+0.16*sin(PI*close)-0.96*close*close
				Motion.flip(ci, r, face, scale)
			if face >= 0.5:
				Art.button(ci, r, Color.WHITE)
				Art.txt(ci, c.pic, r.x + r.w * 0.5, r.y + r.h * 0.5, 64, Color.WHITE)
			else:
				# Equal covers keep picture matching fair.
				Art.rr(ci,r.x,r.y+5,r.w,r.h,12,Color("#543d66"))
				Art.rr(ci,r.x+4,r.y+6,r.w-8,r.h-5,10,Color("#ffebba"))
				Art.rr(ci,r.x,r.y,r.w,r.h-6,12,Color("#6a5193"))
				Art.rr(ci,r.x+10,r.y+3,11,r.h-12,4,Color("#9e75c5"))
				for dy in [16,r.h-29]:
					Art.rr(ci,r.x+7,r.y+dy,17,5,2,Color("#ffcc72"))
				var p := Vector2(r.x+r.w*0.55,r.y+r.h*0.46)
				ci.draw_circle(p,39,Color("#f9bf70"))
				ci.draw_circle(p,35,Color("#393669"))
				ci.draw_circle(p+Vector2(-4,-3),21,Color("#ffdd8e"))
				ci.draw_circle(p+Vector2(4,-10),18,Color("#393669"))
				Art.star(ci,p.x+13,p.y-10,10,Color("#fff3bf"))
				for side in [-1,1]: Art.star(ci,p.x+side*32,p.y+32,7,Color("#fff3bf"))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		if peek > 0.0:
			Art.rr(ci, cx() - 170, 250, 340, 50, 20, Color(0.2, 0.2, 0.3, 0.8))
			Art.txt(ci, "Remember the pictures!", cx(), 275, 24, Color.WHITE)


# ---------------------------------------------------- ice cream stand

class Scoops extends Game:
	const FLAV := [["Strawberry", "#ffb0cf"], ["Vanilla", "#fff4d6"], ["Mint", "#a6e3c3"], ["Choc", "#8a5a3c"], ["Blueberry", "#8fb0ff"], ["Lemon", "#ffe066"]]
	var order := []
	var built := []
	var wait := 0.0
	var shake := 0.0
	var cust := {}

	func _init() -> void:
		title = "Ice Cream Stand"
		how = "Drag a scoop to the cone or tap the tub. Stack the flavors from bottom to top to match the order."
		hat = "scoop"
		pay = 6.0
		time = 50.0

	func init() -> void:
		new_order()

	func new_order() -> void:
		cust = G.random_char()
		order = []
		for i in 2 + min(2, score / 2):
			order.append(randi() % 6)
		built = []

	func buttons() -> Array:
		var out = []
		for i in 6:
			out.append({"x": cx() - 345 + i * 117.0, "y": 426.0, "w": 105.0, "h": 96.0})
		return out

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		if wait > 0.0:
			wait -= dt
			if wait <= 0.0:
				new_order()

	func down(x: float, y: float) -> void:
		if wait > 0.0:
			return
		var B = buttons()
		for i in 6:
			if Art.hit(B[i], x, y):
				if i == order[built.size()]:
					built.append(i)
					Snd.sfx("pop")
					if built.size() == order.size():
						good(cx() + 150, 150)
						wait = 0.8
				else:
					time -= 3.0
					bad(x, y - 30, "-3 seconds! Start again")
					built = []
					shake = 0.3
				return

	func cone(ci: CanvasItem, list: Array, x: float, y: float, s: float) -> void:
		Art.polyf(ci, [x - 26 * s, y, x + 26 * s, y, x, y + 70 * s], Color("#e0a964"))
		Art.line(ci, x - 13 * s, y + 12 * s, x + 6 * s, y + 40 * s, Color("#c98f4a"), 2)
		Art.line(ci, x + 13 * s, y + 12 * s, x - 6 * s, y + 40 * s, Color("#c98f4a"), 2)
		for i in list.size():
			var c = Color(FLAV[list[i]][1])
			var yy = y - 16 * s - i * 34 * s
			Art.circ(ci, x, yy, 30 * s, c.darkened(0.2))
			Art.circ(ci, x, yy, 28 * s, c)
			Art.circ(ci, x - 9 * s, yy - 9 * s, 7 * s, c.lightened(0.35))


# ------------------------------------------------------------ the farm

class Farm extends Game:
	const VEG := ["🥕", "🍅", "🌽", "🍓", "🥦", "🎃"]
	var plots := []
	var spawn := 0.3

	func _init() -> void:
		title = "Veggie Patch"
		how = "Pull a ripe veggie into the basket or tap it to walk over and pick it.\nTapping a tiny sprout too early costs time."
		hat = "straw"
		pay = 3.0
		time = 40.0

	func init() -> void:
		for i in 8:
			plots.append({"s": 0, "t": 0.0, "v": ""})   # s: 0 empty, 1 sprout, 2 ripe, 3 gone bad

	func pos(i: int) -> Vector2:
		return Vector2(cx() - 300 + (i % 4) * 200.0, 230.0 + (i / 4) * 180.0)

	func update(dt: float) -> void:
		spawn -= dt
		if spawn <= 0.0:
			spawn = randf_range(0.35, 0.8)
			var free = []
			for i in 8:
				if plots[i].s == 0:
					free.append(i)
			if not free.is_empty():
				var p = plots[free.pick_random()]
				p.s = 1
				p.t = 0.0
				p.v = VEG.pick_random()
		for p in plots:
			if p.s == 0 or p.get("reserved", false):
				continue
			p.t += dt
			if p.s == 1 and p.t > 1.3:
				p.s = 2
				p.t = 0.0
			elif p.s == 2 and p.t > max(1.2, 2.2 - t * 0.02):
				p.s = 3
				p.t = 0.0
			elif p.s == 3 and p.t > 0.7:
				p.s = 0

	func down(x: float, y: float) -> void:
		for i in 8:
			var q = pos(i)
			if abs(x - q.x) < 80.0 and abs(y - (q.y - 20.0)) < 75.0:
				var p = plots[i]
				if p.s == 2:
					p.s = 0
					good(q.x, q.y - 70)
				elif p.s == 1:
					time -= 2.0
					bad(q.x, q.y - 70, "Not ready! -2s")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe9ff"))
		Art.circ(ci, cx()+306, 65, 40, Color("#ffde7f"))
		for i in 5:
			var x := 77 + i*223
			Art.ell(ci, x, 127, 156, 45 + (i%3)*11, Color("#93ce8c"))
			Art.ell(ci, x+118, 55-(i%2)*16, 50, 10, Color("#f6fdff"))
		ci.draw_rect(Rect2(-200, 130, vw + 400, 2000), Color("#94d683"))
		for x in range(12, int(vw), 56):
			Art.rr(ci, x, 97, 15, 56, 5, Color("#f9e8bd"))
		for y in [107,128]:
			Art.rr(ci, 0, y, vw, 9, 2, Color("#f1d19f"))
		for i in 21:
			var x := 40 + i*46
			var y := 300 + (i*17)%31
			Art.line(ci, x, y, x-5, y-8, Color("#61b566"), 3)
			Art.line(ci, x, y, x+6, y-6, Color("#61b566"), 3)
			if i%4 == 0:
				Art.circ(ci, x, y-9, 6, Color("#fff4dd"))
				Art.circ(ci, x, y-9, 3, Color("#ffbf45"))
		for i in 8:
			var q = pos(i)
			var p = plots[i]
			Art.ell(ci, q.x, q.y + 18, 82, 30, Color("#7a4f30"))
			Art.ell(ci, q.x, q.y + 12, 70, 22, Color("#96643f"))
			for d in [-51, -29, 34, 47]:
				Art.ell(ci, q.x+d, q.y+16+(d%11), 6, 3, Color("#bd8956"))
			match p.s:
				1:
					var k = clamp(p.t / 1.3, 0.2, 1.0)
					Art.line(ci, q.x, q.y + 8, q.x, q.y + 8 - 26 * k, Color("#4fb86a"), 5)
					Art.ell(ci, q.x - 11 * k, q.y + 8 - 28 * k, 12 * k, 7 * k, Color("#6bcb77"))
					Art.ell(ci, q.x + 11 * k, q.y + 8 - 28 * k, 12 * k, 7 * k, Color("#6bcb77"))
				2:
					if p.get("carried", false):
						continue
					var bounce = 0.0 if G.reduced_motion() else abs(sin(t * 6.0 + i)) * 6.0
					Art.txt(ci, p.v, q.x, q.y - 26 - bounce, 66, Color.WHITE)
				3:
					Art.txt(ci, "🍂", q.x, q.y - 6, 44, Color.WHITE)


# ----------------------------------------------------------- beach: fishing

class Fish extends Game:
	const COLS := ["#ff9f43", "#ff6b6b", "#ffd93d", "#9b5de5", "#6bcb77"]
	var items := []
	var spawn := 0.2

	func _init() -> void:
		title = "Fishing Fun"
		how = "Sweep your net over fish or tap them! Gold fish are worth 3.\nDon't touch the jellyfish, they sting!"
		job = false
		fun = 30
		pay = 2.0
		max_pay = 40
		time = 35.0

	func update(dt: float) -> void:
		spawn -= dt
		if spawn <= 0.0:
			spawn = randf_range(0.35, 0.7)
			var r = randf()
			var d = 1.0 if randf() < 0.5 else -1.0
			items.append({"x": -60.0 if d > 0 else vw + 60.0, "y": randf_range(150.0, 470.0), "v": randf_range(110.0, 220.0) * d,
				"kind": "gold" if r < 0.12 else ("jelly" if r < 0.3 else "norm"), "col": COLS.pick_random(), "ph": randf() * 6.0, "gone": false})
		for it in items:
			it.x += it.v * dt
		items = items.filter(func(it): return not it.gone and it.x > -90.0 and it.x < vw + 90.0)

	func down(x: float, y: float) -> void:
		for i in range(items.size() - 1, -1, -1):
			var it = items[i]
			if not it.gone and abs(x - it.x) < 52.0 and abs(y - it.y) < 42.0:
				it.gone = true
				motion.play(&"splash", Vector2(it.x, it.y), Color("#aaeeff"))
				if it.kind == "jelly":
					score = max(0, score - 2)
					bad(it.x, it.y-60, "Zap! -2")
				elif it.kind == "gold":
					score += 3
					Snd.sfx("coin")
					pop(it.x, it.y-60, "+3 ⭐", Color("#ffd93d"))
				else:
					good(it.x, it.y-60)
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#3fa7e0"))
		ci.draw_rect(Rect2(-200, 70, vw + 400, 60), Color("#7fd0ff"))
		ci.draw_rect(Rect2(-200, 500, vw + 400, 2000), Color("#f2d08a"))
		for k in range(0, int(vw / 150.0) + 2):
			var wx = k * 150.0 + 40.0
			Art.line(ci, wx, 504, wx + sin(t * 1.5 + k) * 10.0, 440, Color("#3f9f5f"), 7)
			Art.line(ci, wx + 22, 504, wx + 22 + sin(t * 1.2 + k * 2.0) * 8.0, 462, Color("#4fb86a"), 6)
			Art.circ(ci, wx + 70, 420 - fposmod(t * 30.0 + k * 90.0, 330.0), 5, Color(1, 1, 1, 0.3))
		for it in items:
			var y = it.y + sin(t * 3.0 + it.ph) * 6.0
			var f = 1.0 if it.v > 0 else -1.0
			if it.kind == "jelly":
				Art.dome(ci, it.x, y, 26, Color("#ff8ac4"))
				for k in 4:
					Art.line(ci, it.x - 18 + k * 12, y, it.x - 18 + k * 12 + sin(t * 5.0 + k) * 4.0, y + 28, Color("#ffb7d5"), 4)
				Art.circ(ci, it.x - 8, y - 10, 3, Color("#444455"))
				Art.circ(ci, it.x + 8, y - 10, 3, Color("#444455"))
			else:
				var col = Color("#ffd23f") if it.kind == "gold" else Color(it.col)
				Art.polyf(ci, [it.x - 26 * f, y, it.x - 50 * f, y - 18, it.x - 50 * f, y + 18], col.darkened(0.15))
				Art.ell(ci, it.x, y, 34, 22, col)
				Art.ell(ci, it.x - 4 * f, y + 6, 18, 9, col.lightened(0.4))
				Art.circ(ci, it.x + 16 * f, y - 5, 5.5, Color.WHITE)
				Art.circ(ci, it.x + 17.5 * f, y - 5, 2.8, Color("#2b2b3a"))
				if it.kind == "gold":
					Art.star(ci, it.x - 6 * f, y - 4, 8, Color.WHITE)


# ------------------------------------------------------------------ police

class Cop extends Game:
	const FRIENDS := ["👵", "🧒", "👨‍🦳", "👩", "🐶"]
	var ups := []
	var spawn := 0.6

	func _init() -> void:
		title = "Cookie Thief!"
		how = "Tap the sneaky raccoons 🦝 but not the friendly neighbors!"
		hat = "police"

	func spot(i: int) -> Vector2:
		return Vector2(cx() + (i % 3 - 1) * 250.0, 220.0 + (i / 3) * 170.0)

	func update(dt: float) -> void:
		spawn -= dt
		if spawn <= 0.0:
			spawn = randf_range(0.45, 0.9)
			var free = []
			for i in 6:
				var used = false
				for u in ups:
					if u.i == i:
						used = true
				if not used:
					free.append(i)
			if not free.is_empty():
				var thief = randf() < 0.68
				ups.append({"i": free.pick_random(), "thief": thief, "e": "🦝" if thief else FRIENDS.pick_random(), "t": 0.0, "life": max(0.8, 1.5 - t * 0.012)})
		for u in ups:
			u.t += dt
		ups = ups.filter(func(u): return u.t < u.life)

	func down(x: float, y: float) -> void:
		for u in ups:
			if u.get("caught", false): continue
			var p = spot(u.i)
			if abs(x - p.x) < 70.0 and abs(y - (p.y - 20.0)) < 70.0:
				if u.thief:
					good(p.x, p.y - 70)
				else:
					score = max(0, score - 1)
					bad(p.x, p.y - 70, "That's a friend!")
				u.caught = true
				# Retreat from the current height, even if tapped on the way up.
				u.life = minf(u.life, u.t + minf(u.t, 0.15))
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe8c8"))
		for i in 6:
			var p = spot(i)
			for u in ups:
				if u.i == i:
					var k = clamp(min(u.t, u.life - u.t) / 0.15, 0.0, 1.0)
					Art.txt(ci, u.e, p.x, p.y + 30 - 62 * k, 68, Color.WHITE)
			Art.ell(ci, p.x, p.y + 42, 96, 46, Color("#4fb86a"))
			Art.ell(ci, p.x - 50, p.y + 52, 50, 34, Color("#5fc97a"))
			Art.ell(ci, p.x + 52, p.y + 54, 54, 32, Color("#5fc97a"))


# ------------------------------------------------------------- firefighter

class Fire extends Game:
	var cells := []
	var spawn := 0.4
	var splash := []

	func _init() -> void:
		title = "Fire Rescue"
		how = "Hold your finger down and sweep the hose across the flames before they grow!"
		hat = "fire"

	func init() -> void:
		for i in 9:
			cells.append({"lvl": 0, "grow": 0.0})

	func rect(i: int) -> Dictionary:
		return {"x": cx() - 195 + (i % 3) * 135.0, "y": 112.0 + (i / 3) * 128.0, "w": 120.0, "h": 104.0}

	func update(dt: float) -> void:
		spawn -= dt
		if spawn <= 0.0:
			spawn = max(0.45, 1.1 - t * 0.015)
			var free = []
			for i in 9:
				if cells[i].lvl == 0:
					free.append(i)
			if not free.is_empty():
				var c = cells[free.pick_random()]
				c.lvl = 1
				c.grow = 0.0
		for c in cells:
			if c.lvl > 0 and c.lvl < 3:
				c.grow += dt
				if c.grow > 2.4:
					c.grow = 0.0
					c.lvl += 1
		for s in splash:
			s.t += dt
		splash = splash.filter(func(s): return s.t < 0.3)

	func down(x: float, y: float) -> void:
		for i in 9:
			if Art.hit(rect(i), x, y) and cells[i].lvl > 0:
				cells[i].lvl -= 1
				cells[i].grow = 0.0
				splash.append({"x": x, "y": y, "t": 0.0})
				if cells[i].lvl == 0:
					var window := rect(i)
					motion.play(&"steam", Vector2(window.x + window.w*0.5, window.y+55), Color.WHITE, 0.52)
					good(x, y - 40)
				else:
					Snd.sfx("pop")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#ffd9b8"))
		ci.draw_rect(Rect2(-200, 500, vw + 400, 2000), Color("#8a8f9c"))
		for i in 9:
			var h := 120 + (i*73)%179
			var x := i*118 - 32
			Art.rr(ci,x,500-h,115,h,8,Color("#ecb590"))
			for j in 3:
				Art.rr(ci,x+10+j*34,516-h,24,42,4,Color("#ffe4ba"))
		Art.rr(ci, cx() - 235, 84, 470, 440, 20, Color("#e08a6a"))
		Art.rr(ci, cx() - 250, 70, 500, 30, 10, Color("#b96a4f"))
		for i in 9:
			var r = rect(i)
			Art.rr(ci, r.x - 6, r.y - 6, r.w + 12, r.h + 12, 12, Color.WHITE)
			Art.rr(ci, r.x, r.y, r.w, r.h, 8, Color("#5a6a8a") if cells[i].lvl == 0 else Color("#ffb347"))
			if cells[i].lvl > 0:
				var wob = sin(t * 12.0 + i) * 3.0
				var x: float = r.x + r.w * 0.5
				var y: float = r.y + 68
				var h: float = 43 + cells[i].lvl*12
				if G.reduced_motion(): wob = 0
				for side in [-1, 0, 1]:
					var dx := float(side)*20
					var top: float = y - h*(1.0 if side == 0 else 0.61)
					Art.polyf(ci,[x+dx-19,y,x+dx+wob,top,x+dx+21,y],Color("#ef6138"))
					Art.circ(ci,x+dx,y,18,Color("#ef6138"))
				Art.ell(ci,x,y,24,17,Color("#ffd441"))
				Art.polyf(ci,[x-23,y,x-wob,y-h*0.59,x+23,y],Color("#ffd441"))
				Art.circ(ci,x,y,10,Color("#fff6ad"))
		for s in splash:
			var k = s.t / 0.3
			Art.circ(ci, s.x, s.y, 30 if G.reduced_motion() else 20 + k * 40, Color(0.45, 0.8, 1.0, 0.7 * (1.0 - k)))
			Art.txt(ci, "💦", s.x, s.y, 40, Color.WHITE)


# ------------------------------------------------------- pet: treat catch

class Treats extends Game:
	var px := 480.0
	var tx := 480.0
	var owner_x := 0.0
	var cheer := 0.0
	var recoil := 0.0
	var items := []
	var spawn := 0.5
	var walk := 0.0
	var face := 1.0

	func _init() -> void:
		title = "Treat Catch"
		how = "Slide your finger to move your pet. Catch the treats 🦴 but dodge the stinky socks 🧦!"
		job = false
		pet = true
		fun = 25
		time = 35.0

	func init() -> void:
		px = cx()
		tx = px
		owner_x = px - 110

	func update(dt: float) -> void:
		if abs(tx - px) > 4.0:
			face = sign(tx - px)
			px = move_toward(px, tx, 560.0 * dt)
			walk += dt * 14.0
		else:
			walk = 0.0
		var side := 1 if px < 160 or (owner_x > px and px < vw - 160) else -1
		owner_x = move_toward(owner_x, px + side * 110, 690 * dt)
		cheer = maxf(0.0, cheer - dt)
		recoil = maxf(0.0, recoil - dt)
		spawn -= dt
		if spawn <= 0.0:
			spawn = randf_range(0.45, 0.85)
			items.append({"x": randf_range(70.0, vw - 70.0), "y": -30.0, "vy": randf_range(160.0, 240.0) + t * 3.0, "bad": randf() < 0.22, "gone": false})
		for it in items:
			it.y += it.vy * dt
			if not it.gone and it.y > 395.0 and it.y < 480.0 and abs(it.x - px) < 58.0:
				it.gone = true
				if it.bad:
					score = max(0, score - 1)
					recoil = 0.32
					bad(it.x, 380, "Pee-yew!")
				else:
					cheer = 0.36
					good(it.x, 380)
		items = items.filter(func(it): return not it.gone and it.y < 600.0)

	func down(x: float, _y: float) -> void:
		tx = clamp(x, 50.0, vw - 50.0)
	func move(x: float, _y: float) -> void:
		tx = clamp(x, 50.0, vw - 50.0)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe9ff"))
		ci.draw_rect(Rect2(-200, 450, vw + 400, 2000), Color("#7fd18b"))
		Art.tree(ci, 90, 460, 1.3)
		Art.tree(ci, vw - 90, 460, 1.1)
		var me := G.me()
		if not me.is_empty():
			var hop := 0.0 if G.reduced_motion() else sin(PI * cheer / 0.36)
			Art.draw_char(ci, me, Art.xf(owner_x, 458 - hop * 12, 0.74, 1 if owner_x < px else -1),
				{"walk": walk, "jump": hop, "reach": hop})
		for it in items:
			Art.txt(ci, "🧦" if it.bad else "🦴", it.x, it.y, 44, Color.WHITE)
		var p = G.my_pet()
		if not p.is_empty():
			var hop := 0.0 if G.reduced_motion() else sin(PI * cheer / 0.36)
			var shake := 0.0 if G.reduced_motion() else 28*recoil*sin(recoil*39)
			Art.draw_pet(ci, p, Art.xf(px+shake, 486-24*hop, 1.6, face), {"walk": walk})


# ----------------------------------------------------- pet: hide and seek

class Hide extends Game:
	var slot := [0, 1, 2]       # which position each bush is in
	var from_slot := [0, 1, 2]
	var pet_bush := 0
	var phase := "show"
	var pt := 0.0
	var swaps := 0
	var swap_dur := 0.5
	var choice := -1
	var rnd := 0

	func _init() -> void:
		title = "Pet Hide and Seek"
		how = "Watch where your pet hides, then tap the right bush after they shuffle!"
		job = false
		pet = true
		fun = 25
		pay = 8.0
		no_timer = true

	func init() -> void:
		start_round()

	func start_round() -> void:
		pet_bush = randi() % 3
		phase = "show"
		pt = 0.0
		choice = -1
		swaps = 3 + rnd
		swap_dur = max(0.24, 0.55 - rnd * 0.07)
		from_slot = slot.duplicate()

	func slot_x(s: float) -> float:
		return cx() + (s - 1.0) * 240.0

	func bush_pos(i: int) -> Vector2:
		if phase == "shuffle":
			var k = clamp(pt / swap_dur, 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			var x = lerp(slot_x(from_slot[i]), slot_x(slot[i]), k)
			var arc = sin(k * PI) * 46.0 * (1.0 if from_slot[i] < slot[i] else -1.0) if from_slot[i] != slot[i] else 0.0
			return Vector2(x, 400.0 + arc)
		return Vector2(slot_x(slot[i]), 400.0)

	func update(dt: float) -> void:
		pt += dt
		match phase:
			"show":
				if pt > 1.6:
					_next_swap()
			"shuffle":
				if pt >= swap_dur:
					swaps -= 1
					if swaps <= 0:
						from_slot = slot.duplicate()
						phase = "guess"
						pt = 0.0
					else:
						_next_swap()
			"reveal":
				if pt > 1.4:
					rnd += 1
					if rnd >= 5:
						over = true
					else:
						start_round()

	func _next_swap() -> void:
		from_slot = slot.duplicate()
		var a = randi() % 3
		var b = (a + 1 + randi() % 2) % 3
		var tmp = slot[a]
		slot[a] = slot[b]
		slot[b] = tmp
		phase = "shuffle"
		pt = 0.0
		Snd.sfx("tap")

	func down(x: float, y: float) -> void:
		if phase != "guess":
			return
		for i in 3:
			var p = bush_pos(i)
			if abs(x - p.x) < 100.0 and abs(y - p.y) < 90.0:
				choice = i
				phase = "reveal"
				pt = 0.0
				if i == pet_bush:
					good(p.x, p.y - 120)
				else:
					bad(p.x, p.y - 120, "Not there!")

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe9ff"))
		ci.draw_rect(Rect2(-200, 440, vw + 400, 2000), Color("#7fd18b"))
		var msg = {"show": "Watch closely...", "shuffle": "Shuffling!", "guess": "Where is your pet?", "reveal": ""}
		Art.txt(ci, msg[phase], cx(), 120, 34, Color("#444455"))
		Art.txt(ci, "Round %d of 5" % min(rnd + 1, 5), cx(), 160, 20, Color("#667"))
		var p = G.my_pet()
		for i in 3:
			var pos = bush_pos(i)
			if i == pet_bush and not p.is_empty():
				var up = 0.0
				if phase == "show":
					up = clamp(1.0 - (pt - 0.9) / 0.5, 0.0, 1.0)
				elif phase == "reveal":
					up = clamp(pt / 0.25, 0.0, 1.0)
				if up > 0.0:
					Art.draw_pet(ci, p, Art.xf(pos.x - 26, pos.y + 40 - 100 * up, 1.5), {})
			Art.ell(ci, pos.x, pos.y + 30, 104, 60, Color("#4fb86a"))
			Art.ell(ci, pos.x - 56, pos.y + 46, 54, 40, Color("#5fc97a"))
			Art.ell(ci, pos.x + 58, pos.y + 48, 58, 38, Color("#5fc97a"))
			if phase == "reveal" and i == choice and i != pet_bush:
				var xc = Vector2(pos.x, pos.y - 40)
				ci.draw_line(xc + Vector2(-20, -20), xc + Vector2(20, 20), Color("#ff6b6b"), 10.0, true)
				ci.draw_line(xc + Vector2(-20, 20), xc + Vector2(20, -20), Color("#ff6b6b"), 10.0, true)
