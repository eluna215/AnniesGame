extends RefCounted
## More mini games (games.gd was getting long). Same rules as there: each game is a small
## class with init / update / draw / down. games.gd's make() hands these out by id.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"teacher":
			return Teach.new()
		"rhythm":
			return Rhythm.new()
		"shelf":
			return Shelf.new()
		"coinsort": return CoinCatch.new()
		"mailsort", "healthy":
			return Sort.new(id)
		"clue", "cavity", "chick":
			return OddOne.new(id)
		"ladder":
			return Order.new()
	return null


# ------------------------------------------------- teacher: check the sums
# Each sum is shown as dots and numbers. Is the answer on the board right or wrong?

class Teach extends Games.Game:
	var lv := 0
	var a := 1
	var b := 1
	var minus := false
	var shown := 2
	var right := true
	var lock := 0.0
	var picked := -1

	func _init() -> void:
		title = "Teacher"
		how = "A pupil wrote a sum on the board. Count the dots to check it, then tap Right or Wrong!\nEasy: adding small numbers.  Medium: adding and taking away.  Hard: only dots, so count carefully."
		hat = "teacher"
		pay = 4.0
		time = 45.0

	func init() -> void:
		lv = G.level("teacher")
		gen()

	func answer() -> int:
		return a - b if minus else a + b

	func gen() -> void:
		picked = -1
		var top = [5, 9, 10][lv]
		# never the same two numbers as the sum before
		var was = [a, b]
		for k in 8:
			a = randi_range(1, top)
			b = randi_range(1, top)
			if not (was.has(a) and was.has(b)):
				break
		minus = lv > 0 and randf() < 0.45
		if minus and a < b:
			var tmp = a
			a = b
			b = tmp
		right = randf() < 0.5
		shown = answer()
		if not right:
			var off = [-2, -1, 1, 2]
			off.shuffle()
			for o in off:
				if answer() + o >= 0:
					shown = answer() + o
					break

	func btn(i: int) -> Dictionary:
		return {"x": cx() - 214.0 + i * 228.0, "y": 388.0, "w": 200.0, "h": 104.0}

	func update(dt: float) -> void:
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				gen()

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		for i in 2:
			if Art.hit(btn(i), x, y):
				picked = i
				if (i == 0) == right:
					good(x, y - 40)
					lock = 0.5
				else:
					time -= 4.0
					bad(x, y - 40, "-4 seconds!")
					lock = 1.6

	## A group of dots, five to a row, centred on (x, y).
	func dots(ci: CanvasItem, n: int, x: float, y: float, col: Color) -> void:
		var rows = int(ceil(n / 5.0))
		for i in n:
			var r = i / 5
			var in_row = min(5, n - r * 5)
			var px = x + ((i % 5) - (in_row - 1) * 0.5) * 25.0
			var py = y + (r - (rows - 1) * 0.5) * 25.0
			Art.circ(ci, px, py, 10, col)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#cfe0ff"))
		Art.rr(ci, cx() - 330, 84, 660, 276, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 314, 100, 628, 244, 14, Color("#2f6b4f"))
		var show_nums = lv < 2
		var lx = cx() - 226.0
		var rx = cx() - 46.0
		dots(ci, a, lx, 176, Color("#ffd93d"))
		dots(ci, b, rx, 176, Color("#8fd3ff"))
		if show_nums:
			Art.txt(ci, str(a), lx, 262, 50, Color.WHITE)
			Art.txt(ci, str(b), rx, 262, 50, Color.WHITE)
		else:
			Art.txt(ci, "?", lx, 262, 40, Color(1, 1, 1, 0.5))
			Art.txt(ci, "?", rx, 262, 40, Color(1, 1, 1, 0.5))
		var oy = 262.0 if show_nums else 176.0
		Art.txt(ci, "-" if minus else "+", (lx + rx) * 0.5, oy, 50, Color.WHITE)
		Art.txt(ci, "=", cx() + 86, 218, 60, Color.WHITE)
		Art.txt(ci, str(shown), cx() + 204, 216, 96, Color("#fff3b0"))
		if lock > 0.0 and picked >= 0 and (picked == 0) != right:
			# after a wrong answer, show what the sum really makes
			Art.txt(ci, "It makes %d" % answer(), cx() + 204, 310, 22, Color("#ffb3b3"))
		for i in 2:
			var col = Color.WHITE
			if picked >= 0:
				if (i == 0) == right:
					col = Color("#8fe39a")
				elif i == picked:
					col = Color("#ff9a9a")
			var r = btn(i)
			Art.button(ci, r, col)
			var m = Vector2(r.x + 46, r.y + r.h * 0.5)
			if i == 0:
				ci.draw_line(m + Vector2(-14, 0), m + Vector2(-4, 12), Color("#3fae55"), 8.0, true)
				ci.draw_line(m + Vector2(-4, 12), m + Vector2(16, -14), Color("#3fae55"), 8.0, true)
			else:
				ci.draw_line(m + Vector2(-13, -13), m + Vector2(13, 13), Color("#ff6b6b"), 8.0, true)
				ci.draw_line(m + Vector2(-13, 13), m + Vector2(13, -13), Color("#ff6b6b"), 8.0, true)
			Art.txt(ci, "Right" if i == 0 else "Wrong", r.x + 126, r.y + r.h * 0.5, 30, Color("#444455"))


# --------------------------------------------------- dance floor: the beat
# Notes slide down four lanes. Tap the lane's pad just as a note reaches the line.

class Rhythm extends Games.Game:
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77", "#ffd93d"]
	# a different tune is picked for every dance
	const TUNES := [[60, 62, 64, 67, 64, 62, 60, 67, 69, 67, 64, 62, 64, 67, 72, 67],
		[60, 64, 67, 72, 67, 64, 60, 62, 65, 69, 65, 62, 64, 67, 71, 72],
		[67, 64, 60, 64, 67, 72, 71, 69, 67, 65, 64, 62, 60, 62, 64, 60],
		[60, 60, 67, 67, 69, 69, 67, 65, 65, 64, 64, 62, 62, 60, 67, 72],
		[72, 69, 67, 64, 62, 64, 67, 69, 72, 74, 72, 69, 67, 64, 62, 60]]
	var tune: Array = TUNES[0]
	const TOP_Y := 96.0
	const HIT_Y := 404.0
	var lv := 0
	var lanes := 4
	var speed := 200.0
	var gap := 0.8
	var window := 56.0
	var notes := []        # [{lane, y, hit, miss, tone}]
	var spawn_t := 1.0
	var combo := 0
	var best := 0
	var flash := {}        # lane -> seconds of glow left
	var tune_i := 0
	var last_lane := -1
	var beat_lane := -1

	func _init() -> void:
		title = "Dance Beat"
		how = "Notes slide down to the line. Tap the pad with the same colour just as the note gets there!\nEasy: slow, three pads.  Medium: faster, four pads.  Hard: fast, with two notes at once."
		job = false
		fun = 40
		pay = 1.0
		max_pay = 45
		time = 45.0

	func init() -> void:
		lv = G.level("rhythm")
		tune = TUNES[Games.Bag.next("tune", TUNES.size())]
		lanes = 3 if lv == 0 else 4
		speed = [165.0, 235.0, 320.0][lv]
		gap = [1.1, 0.74, 0.5][lv]
		window = [62.0, 54.0, 48.0][lv]

	func lane_x(i: int) -> float:
		return cx() + (i - (lanes - 1) * 0.5) * 118.0

	func pad(i: int) -> Dictionary:
		return {"x": lane_x(i) - 52.0, "y": HIT_Y + 34.0, "w": 104.0, "h": 78.0}

	func _spawn(lane: int) -> void:
		notes.append({"lane": lane, "y": TOP_Y, "hit": 0.0, "miss": false, "tone": tune[tune_i % tune.size()]})
		tune_i += 1

	func update(dt: float) -> void:
		for k in flash.keys():
			flash[k] -= dt
			if flash[k] <= 0.0:
				flash.erase(k)
		spawn_t -= dt
		# stop sending notes near the end, so the last ones can still be played
		if spawn_t <= 0.0 and time > ((HIT_Y - TOP_Y) / speed + 0.4) * Games.CLOCK_SPEED:
			var lane = randi() % lanes
			if lane == last_lane and randf() < 0.6:
				lane = (lane + 1 + randi() % (lanes - 1)) % lanes
			last_lane = lane
			_spawn(lane)
			if lv == 2 and randf() < 0.22:
				_spawn((lane + 1 + randi() % (lanes - 1)) % lanes)
			spawn_t = gap * (0.5 if lv > 0 and randf() < 0.25 else 1.0)
		for n in notes:
			if n.hit > 0.0:
				n.hit += dt
			else:
				n.y += speed * dt
				if not n.miss and n.y > HIT_Y + window:
					n.miss = true
					combo = 0
		notes = notes.filter(func(n): return n.hit < 0.3 and n.y < 600.0)

	func down(x: float, y: float) -> void:
		if y < 110.0:
			return
		var lane = -1
		for i in lanes:
			if abs(x - lane_x(i)) < 59.0:
				lane = i
		if lane < 0:
			return
		# the note in this lane that is closest to the line
		var pick = null
		for n in notes:
			if n.lane == lane and n.hit == 0.0 and not n.miss and abs(n.y - HIT_Y) <= window:
				if pick == null or abs(n.y - HIT_Y) < abs(pick.y - HIT_Y):
					pick = n
		if pick == null:
			combo = 0
			Snd.sfx("tap")
			return
		pick.hit = 0.001
		score += 1
		combo += 1
		best = max(best, combo)
		beat_lane = lane
		flash[lane] = 0.2
		Snd.tone(Snd.midi(pick.tone), 0.28, "tri", 0.3)
		if combo > 0 and combo % 5 == 0:
			pop(cx(), 190, "%d in a row! 🎉" % combo, Color("#ffd93d"))

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#1d1b3a"))
		for k in 4:
			var bx = cx() + (k - 1.5) * 260.0 + sin(t * 1.3 + k) * 60.0
			Art.polyf(ci, [cx(), 70, bx - 70, 560, bx + 70, 560], Color(Color(COLS[k]), 0.08))
		for i in lanes:
			var x = lane_x(i)
			var col = Color(COLS[i])
			Art.rr(ci, x - 52, TOP_Y - 18, 104, HIT_Y - TOP_Y + 40, 18, Color(col, 0.13))
			# the ring to hit
			ci.draw_arc(Vector2(x, HIT_Y), 34.0, 0.0, TAU, 40, Color(col, 0.9), 5.0, true)
			if flash.has(i):
				Art.circ(ci, x, HIT_Y, 44, Color(col, 0.45))
			var p = pad(i)
			Art.button(ci, p, col.lightened(0.2) if flash.has(i) else col)
		Art.rr(ci, lane_x(0) - 60, HIT_Y - 2, lane_x(lanes - 1) - lane_x(0) + 120, 4, 2, Color(1, 1, 1, 0.35))
		for n in notes:
			var col = Color(COLS[n.lane])
			var x = lane_x(n.lane)
			if n.hit > 0.0:
				var k = n.hit / 0.3
				ci.draw_arc(Vector2(x, HIT_Y), 30.0 + k * 34.0, 0.0, TAU, 40, Color(1, 1, 1, 1.0 - k), 6.0, true)
			else:
				var a = 0.35 if n.miss else 1.0
				Art.circ(ci, x, n.y, 30, Color(col.darkened(0.25), a))
				Art.circ(ci, x, n.y, 25, Color(col, a))
				Art.circ(ci, x - 8, n.y - 8, 7, Color(1, 1, 1, 0.5 * a))
		if combo >= 3:
			Art.txt(ci, "🔥 %d in a row" % combo, cx(), 84, 22, Color("#ffd93d"))
		elif score == 0 and t < 6.0:
			Art.txt(ci, "Tap a pad when its note reaches the ring!", cx(), 84, 20, Color.WHITE)
		# the dancers, when there is room beside the lanes
		if vw > 860.0:
			var me = G.me()
			if not me.is_empty():
				var step := 0.0 if G.reduced_motion() else sin(PI * float(flash.get(beat_lane, 0.0)) / 0.2)
				var side := 1 if beat_lane < 0 or beat_lane % 2 == 0 else -1
				Art.draw_char(ci, me, Art.xf(cx() - 360 + side * step * 18, 500 - step * 30, 1.2, side),
					{"walk": step * 1.5, "jump": step, "reach": step * 0.65})
				ci.draw_set_transform_matrix(Transform2D())
			var p2 = G.my_pet()
			if not p2.is_empty():
				Art.draw_pet(ci, p2, Art.xf(cx() + 360, 500, 1.4, -1.0), {"walk": t * 10.0})
				ci.draw_set_transform_matrix(Transform2D())


# ------------------------------------------ librarian: what comes next?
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


class CoinCatch extends Games.Game:
	const VALUES := [1,2,5,10]
	const COIN_COL := {1: "#d99a5b", 2: "#99b1cd", 5: "#ffd23f", 10: "#87d99e"}
	var target := 0
	var height := 0.0
	var drops := []
	var delay := 0.0

	func _init() -> void:
		title = "Coin Sorting"
		how = "Slide the jar or tap a lane. Catch only the number shown on your jar! Watch for a new target each round. A wrong coin costs two seconds."
		time = 45.0
		pay = 3.0

	func init() -> void:
		var choices := VALUES.duplicate()
		choices.erase(target)
		target = choices.pick_random()
		var lanes := [-308,-154,0,154,308]
		lanes.shuffle()
		drops = [{"x": lanes.pop_back(), "value": target, "gone": false}]
		choices = VALUES.duplicate()
		choices.erase(target)
		for i in mini(4, 2+int(score/4.0)):
			drops.append({"x":lanes.pop_back(),"value":choices.pick_random(),"gone":false})
		delay = .42
		height = 130

	func update(dt: float) -> void:
		if delay > 0: delay -= dt
		else: height += dt * minf(229, 128+score*8)

	func catch_at(x: float, rim: float, width: float) -> Dictionary:
		if height < rim: return {}
		var caught := {}
		for drop in drops:
			if drop.gone: continue
			drop.gone = true
			if absf(x-drop.x) <= width:
				caught = {"value": drop.value, "accepted": drop.value == target, "offset": drop.x-x}
				if drop.value == target: good(cx()+x,rim-24,"coin")
				else:
					time = maxf(0,time-2)
					bad(cx()+x,rim-92,"Wrong coin! -2s")
		init()
		return caught

	func coin(ci: CanvasItem, v: int, x: float, y: float, r: float) -> void:
		var c = Color(COIN_COL[v])
		Art.circ(ci, x, y + r * 0.1, r, c.darkened(0.3))
		Art.circ(ci, x, y, r, c)
		Art.circ(ci, x, y, r * 0.78, c.lightened(0.25))
		Art.txt(ci, str(v), x, y, int(r * 0.95), Color("#5a4420"))


class Sort extends Games.Game:
	const MAIL_COLS := ["#ff6b6b", "#4d96ff", "#ffd93d", "#6bcb77"]
	const GOOD_FOOD := ["🍎", "🥕", "🥦", "🍌", "🍇", "🥛", "🍓", "🥬", "🍊", "🥚", "🐟", "🍅"]
	const TREATS := ["🍩", "🍭", "🍬", "🍫", "🍰", "🧁", "🍪", "🍦"]
	const FRUIT := ["🍎","🍌","🍇","🍓","🍊"]
	const VEG := ["🥕","🥦","🥬","🥒"]
	var kind := "mailsort"
	var item := {}         # {bin, pic}
	var lock := 0.0
	var wrong := -1
	var shake := 0.0

	func _init(k: String) -> void:
		kind = k
		pay = 3.0
		time = 45.0
		match k:
			"mailsort":
				title = "Sort the Mail"
				how = "Match the stamp shape. Later the colors get mixed up! Drag the letter to a mailbox or tap the box.\nA wrong mailbox costs a little time."
				hat = "mail"
			"healthy":
				title = "Healthy or Treat?"
				how = "Help the patients eat well! Is the food good for you every day, or just a treat?\nDrag or tap. After four, sort fruit, vegetables and treats separately."
				hat = "doctor"

	func init() -> void:
		next()

	func bins() -> int:
		return item.get("count", 3)

	func next() -> void:
		var count := (2 if score < 4 else 3) if kind == "healthy" else (3 if score < 4 else 4)
		var last = item.get("bin", -1)
		var b := randi_range(0, count-1)
		if b == last and randf() < .6: b = (b+1)%count
		item = {"bin":b, "count":count, "pic":"", "stamp":b}
		if kind == "healthy":
			var groups := [GOOD_FOOD,TREATS] if count == 2 else [FRUIT,VEG,TREATS]
			item.pic = groups[b].pick_random()
		elif score >= 4:
			# The ink colour is a distraction. The stamp's shape is always definitive.
			item.stamp = (b + randi_range(1,3))%4
		wrong = -1

	func bin_rect(i: int) -> Dictionary:
		var n = bins()
		var w = 150.0 if n <= 3 else 132.0
		return {"x": cx() + (i - (n - 1) * 0.5) * (w + 14.0) - w * 0.5, "y": 352.0, "w": w, "h": 150.0}

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				next()

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		for i in bins():
			if Art.hit(bin_rect(i), x, y):
				if i == item.bin:
					good(x, y - 60)
					lock = 0.3
				else:
					time -= 3.0
					wrong = i
					shake = 0.35
					bad(x, y - 60, "-3 seconds!")
				return

	func postmark(ci: CanvasItem, i: int, x: float, y: float, r: float) -> void:
		var ink := Color("#364065")
		match i:
			0: Art.star(ci, x, y, r, ink)
			1: Art.circ(ci, x, y, r*0.77, ink)
			2: Art.polyf(ci, [x,y-r, x+r,y+r*0.8, x-r,y+r*0.8], ink)
			3: Art.rr(ci, x-r*0.75, y-r*0.75, r*1.5, r*1.5, 3, ink)

	func draw_bins(ci: CanvasItem) -> void:
		for i in bins():
			var r = bin_rect(i)
			var sx = sin(shake * 70.0) * 7.0 if (i == wrong and shake > 0.0) else 0.0
			var mx = r.x + r.w * 0.5 + sx
			match kind:
				"mailsort":
					var col = Color(MAIL_COLS[i])
					Art.rr(ci, mx - 8, r.y + 100, 16, 50, 4, Color("#8d6748"))
					Art.rr(ci, mx - r.w * 0.5 + 8, r.y + 8, r.w - 16, 100, 30, col.darkened(0.2))
					Art.rr(ci, mx - r.w * 0.5 + 8, r.y + 4, r.w - 16, 98, 30, col)
					Art.rr(ci, mx - 34, r.y + 40, 68, 12, 6, col.darkened(0.45))
					Art.rr(ci, mx - 25, r.y + 58, 50, 34, 10, Color("#fff7dd"))
					postmark(ci, i, mx, r.y + 75, 13)
				"healthy":
					var tags := ["Good for you","Just a treat"] if bins()==2 else ["Fruit","Vegetables","Treats"]
					var pictures := ["🥦","🍭"] if bins()==2 else ["🍌","🥕","🍭"]
					var col := Color("#ffb3d1") if i == bins()-1 else Color("#8fe39a" if i == 0 else "#ffda86")
					Art.rr(ci, mx-r.w*.5, r.y+5, r.w, r.h-10, 26, col.darkened(.2))
					Art.rr(ci, mx-r.w*.5, r.y, r.w, r.h-10, 26, col)
					Art.txt(ci,pictures[i],mx,r.y+52,50,Color.WHITE)
					Art.txt(ci,tags[i],mx,r.y+112,17,Color("#444455"))


# -------------------------------------------- spot the one that is different
# Used by the police officer, the dentist and the farmer.

class OddOne extends Games.Game:
	const SETS := {
		"clue": [["🚗", "🚙"], ["👟", "👞"], ["🧢", "🎩"], ["🐕", "🐈"], ["🌲", "🌳"], ["⚽", "🏀"], ["🍎", "🍏"], ["🔑", "🔒"],
			["🌙", "⭐"], ["🚲", "🛵"], ["🧤", "🧦"], ["🔨", "🔧"], ["📕", "📗"], ["🐾", "👣"], ["🕶️", "👓"], ["🚌", "🚎"],
			["✏️", "🖍️"], ["🍩", "🍪"]],
		"cavity": [["🦷", "🍬"], ["🦷", "🍭"], ["🦷", "🍫"], ["🦷", "🍩"], ["🦷", "🍪"], ["🦷", "🧁"], ["🦷", "🍰"], ["🦷", "🍦"],
			["🦷", "🍡"], ["🦷", "🍮"]],
		"chick": [["🐔", "🐤"], ["🐑", "🐐"], ["🐄", "🐖"], ["🌽", "🥕"], ["🐴", "🦓"], ["🐇", "🐿️"], ["🦆", "🦢"], ["🐝", "🦋"],
			["🍎", "🍐"], ["🐓", "🦃"], ["🐷", "🐗"], ["🥚", "🥔"]],
	}
	var kind := "clue"
	var cols := 2
	var rows := 2
	var pics := []
	var odd := 0
	var lock := 0.0
	var wrong := -1
	var shake := 0.0

	func _init(k: String) -> void:
		kind = k
		pay = 4.0
		time = 45.0
		match k:
			"clue":
				title = "Spot the Clue"
				how = "One picture is different from all the others. That's the clue! Tap it.\nThe more you find, the more pictures there are."
			"cavity":
				title = "Find the Candy"
				how = "A sweet is hiding among the teeth. Tap it before it makes a cavity!\nThe more you find, the more teeth there are."
				hat = "doctor"
			"chick":
				title = "Lost on the Farm"
				how = "One animal has wandered into the wrong group. Tap the one that is different!"

	func init() -> void:
		gen()

	func gen() -> void:
		var size = [[2, 2], [3, 2], [3, 3], [4, 3], [4, 4], [5, 4]][min(5, score / 2)]
		cols = size[0]
		rows = size[1]
		# every pair gets its turn before one comes back, and either picture can be the odd one
		var s: Array = SETS[kind][Games.Bag.next("odd_" + kind, SETS[kind].size())]
		if kind != "cavity" and randf() < 0.5:
			s = [s[1], s[0]]
		pics = []
		for i in cols * rows:
			pics.append(s[0])
		odd = randi() % pics.size()
		pics[odd] = s[1]
		wrong = -1

	func cell(i: int) -> Dictionary:
		var sz = min(104.0, min(400.0 / rows, (min(vw, 760.0) - 60.0) / cols)) - 8.0
		var step = sz + 8.0
		return {"x": cx() + ((i % cols) - cols * 0.5) * step + 4.0, "y": 300.0 + ((i / cols) - rows * 0.5) * step + 4.0, "w": sz, "h": sz}

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				gen()

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		for i in pics.size():
			if Art.hit(cell(i), x, y):
				if i == odd:
					good(x, y - 40)
					lock = 0.5
				else:
					time -= 3.0
					wrong = i
					shake = 0.35
					bad(x, y - 40, "-3 seconds!")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, {"clue": Color("#dfe6ff"), "cavity": Color("#d9f7f4"), "chick": Color("#e3f5cf")}[kind])
		Art.txt(ci, "Which one is different?", cx(), 84, 20, Color("#667"))
		for i in pics.size():
			var r = cell(i)
			var sx = sin(shake * 70.0) * 6.0 if (i == wrong and shake > 0.0) else 0.0
			var b = {"x": r.x + sx, "y": r.y, "w": r.w, "h": r.h}
			var col = Color.WHITE
			if lock > 0.0 and i == odd:
				col = Color("#8fe39a")
			elif i == wrong and shake > 0.0:
				col = Color("#ffb3b3")
			Art.button(ci, b, col)
			Art.txt(ci, pics[i], b.x + b.w * 0.5, b.y + b.h * 0.5, int(b.w * 0.56), Color.WHITE)


# --------------------------------------------- firefighter: climb the ladder
# Tap the numbers in order, 1 2 3..., and the ladder rises to the kitten.

class Order extends Games.Game:
	var nums := []         # [{n, slot, done}]
	var next_n := 1
	var lock := 0.0
	var wrong := -1
	var shake := 0.0

	func _init() -> void:
		title = "Climb the Ladder"
		how = "A kitten is stuck up high! Tap the numbers in order, starting from 1, to climb the ladder.\nA wrong number costs a little time."
		hat = "fire"
		pay = 5.0
		time = 50.0

	func init() -> void:
		gen()

	func gen() -> void:
		var n = min(9, 4 + score)
		var slots = range(9)
		slots.shuffle()
		nums = []
		for i in n:
			nums.append({"n": i + 1, "slot": slots[i], "done": false})
		next_n = 1
		wrong = -1

	func spot(slot: int) -> Dictionary:
		var x0 = cx() - 36.0
		return {"x": x0 + (slot % 3) * 112.0, "y": 130.0 + (slot / 3) * 122.0, "w": 100.0, "h": 100.0}

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				gen()

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		for i in nums.size():
			var q = nums[i]
			if not q.done and Art.hit(spot(q.slot), x, y):
				if q.n == next_n:
					q.done = true
					next_n += 1
					Snd.sfx("pop")
					if next_n > nums.size():
						good(cx() - 230, 150)
						lock = 1.0
				else:
					time -= 3.0
					wrong = i
					shake = 0.35
					bad(x, y - 40, "-3 seconds!")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#aee1ef"))
		var clock := 0.0 if G.reduced_motion() else t
		Art.circ(ci,cx()+351,88,46,Color("#ffde8a"))
		for i in 5:
			var px := cx()-452+i*228+sin(clock*0.25+i)*26
			var py := 133+(i%3)*34
			Art.ell(ci,px,py,76,13,Color("#ecfcff"))
			Art.ell(ci,px-15,py-10,35,22,Color("#ecfcff"))
		for i in 10:
			var x := cx()-550+112*i
			var y := 305+(i*43)%128
			Art.rr(ci,x,y,106,210,11,Color("#87c1cf"))
			for j in 3:
				Art.rr(ci,x+12+j*30,y+15,20,26,4,Color("#bbdfee"))
		ci.draw_rect(Rect2(-200,500,vw+400,2000),Color("#c0c7cc"))
		ci.draw_rect(Rect2(-200,500,vw+400,14),Color("#f9e6c1"))
		var lx := cx()-230.0
		Art.rr(ci,lx+50,150,120,350,8,Color("#e99371"))
		for k in 16:
			var x := lx+56+(k%3)*36
			Art.rr(ci,x,160+k*21,25,10,2,Color("#d57c63"))
		for k in 3:
			var y := 200+k*96.0
			for dx in [70,116]:
				var x: float = lx+dx
				Art.rr(ci,x-4,y-4,42,52,6,Color("#98514b"))
				Art.rr(ci,x,y,34,44,6,Color("#bfe9ff"))
				Art.line(ci,x+17,y,x+17,y+44,Color("#fff7cc"),3)
				Art.line(ci,x,y+18,x+34,y+18,Color("#fff7cc"),3)
			Art.rr(ci,lx+62,y+45,96,9,3,Color("#fff2b9"))
		Art.rr(ci,lx+40,138,140,18,6,Color("#8f4945"))
		Art.rr(ci,lx+36,134,148,12,6,Color("#f3bd77"))
		# The kitten's tail swishes until the firefighter reaches the roof.
		var cat := Vector2(lx+108,114-sin(clampf(lock,0,1)*PI)*18 if not G.reduced_motion() else 114)
		var coat := Color("#eb8739")
		ci.draw_set_transform(cat,0,Vector2.ONE)
		ci.draw_arc(Vector2(23,-3),16,-0.85+sin(clock*4)*0.55,1.8,20,coat,10,true)
		Art.ell(ci,0,10,23,11,coat)
		for side in [-1,1]:
			var x: float = side*14
			Art.polyf(ci,[x-side*13,-13,x+side*6,-32,x+side*8,-3],coat)
			Art.ell(ci,x,16,8,5,Color("#fff1c6"))
		Art.ell(ci,0,-5,23,19,coat)
		for side in [-1,1]:
			var x: float = side*9
			Art.ell(ci,x,-5,4,1 if lock>0 or fmod(clock,3.6)>3.46 else 5,Art.DARK)
			Art.ell(ci,x*0.55,4,7,5,Color("#fff1c6"))
		Art.circ(ci,0,1,3,Color("#bf4667"))
		if lock>0: Art.heart(ci,29,-28,1,Color("#ee4978"))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		var n = nums.size()
		var top = 150.0
		var step = (500.0 - top) / n
		var done = next_n - 1
		Art.rr(ci, lx - 24, top, 8, 500.0 - top, 3, Color("#9aa3ad"))
		Art.rr(ci, lx + 22, top, 8, 500.0 - top, 3, Color("#9aa3ad"))
		for i in n:
			var ry = 500.0 - (i + 0.5) * step
			Art.rr(ci, lx - 22, ry - 4, 50, 8, 3, Color("#ff6b6b") if i < done else Color("#c9d3e0"))
		Art.rr(ci,cx()+44,78,176,44,22,Color("#fff6d8"))
		Art.txt(ci,"Next  %d" % next_n if next_n <= n else "Rescued!",cx()+132,100,24,Art.DARK)
		for i in nums.size():
			var q = nums[i]
			var r = spot(q.slot)
			if q.done:
				Art.rr(ci, r.x, r.y, r.w, r.h, 50, Color(1, 1, 1, 0.3))
				continue
			var sx = sin(shake * 70.0) * 6.0 if (i == wrong and shake > 0.0) else 0.0
			Art.circ(ci, r.x + 50 + sx, r.y + 54, 48, Color("#e2573f"))
			Art.circ(ci, r.x + 50 + sx, r.y + 50, 48, Color("#ffb3b3") if (i == wrong and shake > 0.0) else Color("#ff8a6b"))
			for j in 4:
				var p := Vector2(r.x+50+sx,r.y+50)+Vector2.from_angle(PI*0.5*j+PI*0.25)*38
				ci.draw_circle(p,5,Color("#fff7d8"))
			Art.circ(ci,r.x+50+sx,r.y+50,29,Color("#99473b"))
			Art.txt(ci,str(q.n),r.x+50+sx,r.y+50,39,Color.WHITE)
