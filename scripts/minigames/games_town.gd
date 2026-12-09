extends RefCounted
## Activities at the ice cream stand, farm, and beach.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"icecream":
			return Scoops.new()
		"farm":
			return Farm.new()
		"fish":
			return Fish.new()
	return null


# --- Ice cream stand ---

class Scoops extends Games.Game:
	const FLAV := [["Strawberry", "#ffb0cf"], ["Vanilla", "#fff4d6"], ["Mint", "#a6e3c3"], ["Choc", "#8a5a3c"], ["Blueberry", "#8fb0ff"], ["Lemon", "#ffe066"]]
	var order := []
	var built := []
	var wait := 0.0
	var shake := 0.0
	var cust := {}

	func _init() -> void:
		title = "Ice Cream Stand"
		how = "Stack the scoops from the bottom up, just like the picture!\nA wrong scoop makes the clock run down faster."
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

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#d6f3ff"))
		ci.draw_rect(Rect2(-200, 350, vw + 400, 2000), Color("#ffe8a8"))
		# the stand counter and the order card
		Art.rr(ci, cx() - 330, 84, 210, 290, 16, Color.WHITE)
		Art.txt(ci, "Order", cx() - 225, 108, 24, Color("#444455"))
		cone(ci, order, cx() - 225, 290, 0.8)
		# customer waiting
		var c = cust.duplicate()
		if wait > 0.0:
			c.mouth = "open"
			c.eyes = "happy"
		Characters.draw_char(ci, c, Art.xf(cx() + 320, 400, 1.3, -1.0))
		# the cone being made
		var sx = sin(shake * 60.0) * 8.0 if shake > 0.0 else 0.0
		cone(ci, built, cx() + 110 + sx, 300, 1.0)
		var B = buttons()
		for i in 6:
			Art.button(ci, B[i], Color.WHITE)
			Art.circ(ci, B[i].x + 52, B[i].y + 38, 26.5, Color(FLAV[i][1]).darkened(0.22))
			Art.circ(ci, B[i].x + 52, B[i].y + 38, 24, Color(FLAV[i][1]))
			Art.circ(ci, B[i].x + 44, B[i].y + 30, 6, Color(FLAV[i][1]).lightened(0.35))
			Art.txt(ci, FLAV[i][0], B[i].x + 52, B[i].y + 78, 14, Color("#444455"))


# --- The farm ---

class Farm extends Games.Game:
	const VEG := ["🥕", "🍅", "🌽", "🍓", "🥦", "🎃"]
	var plots := []
	var spawn := 0.3

	func _init() -> void:
		title = "Veggie Patch"
		how = "Pick the veggies when they are big and ripe!\nTapping a tiny sprout too early costs time."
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
			if p.s == 0:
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
		ci.draw_rect(Rect2(-200, 130, vw + 400, 2000), Color("#8fd67f"))
		for i in 8:
			var q = pos(i)
			var p = plots[i]
			Art.ell(ci, q.x, q.y + 18, 82, 30, Color("#7a4f30"))
			Art.ell(ci, q.x, q.y + 12, 70, 22, Color("#96643f"))
			match p.s:
				1:
					var k = clamp(p.t / 1.3, 0.2, 1.0)
					Art.line(ci, q.x, q.y + 8, q.x, q.y + 8 - 26 * k, Color("#4fb86a"), 5)
					Art.ell(ci, q.x - 11 * k, q.y + 8 - 28 * k, 12 * k, 7 * k, Color("#6bcb77"))
					Art.ell(ci, q.x + 11 * k, q.y + 8 - 28 * k, 12 * k, 7 * k, Color("#6bcb77"))
				2:
					var bounce = abs(sin(t * 6.0 + i)) * 6.0
					Art.txt(ci, p.v, q.x, q.y - 26 - bounce, 66, Color.WHITE)
				3:
					Art.txt(ci, "🍂", q.x, q.y - 6, 44, Color.WHITE)


# --- Beach: fishing ---

class Fish extends Games.Game:
	const COLS := ["#ff9f43", "#ff6b6b", "#ffd93d", "#9b5de5", "#6bcb77"]
	var items := []
	var spawn := 0.2
	var splash := []

	func _init() -> void:
		title = "Fishing Fun"
		how = "Tap the fish to catch them! Gold fish are worth 3.\nDon't touch the jellyfish, they sting!"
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
		for s in splash:
			s.t += dt
		splash = splash.filter(func(s): return s.t < 0.3)

	func down(x: float, y: float) -> void:
		for i in range(items.size() - 1, -1, -1):
			var it = items[i]
			if abs(x - it.x) < 52.0 and abs(y - it.y) < 42.0:
				it.gone = true
				splash.append({"x": it.x, "y": it.y, "t": 0.0})
				if it.kind == "jelly":
					score = max(0, score - 2)
					bad(it.x, it.y, "Zap! -2")
				elif it.kind == "gold":
					score += 3
					Snd.sfx("coin")
					pop(it.x, it.y, "+3 ⭐", Color("#ffd93d"))
				else:
					good(it.x, it.y)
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
		for s in splash:
			var k = s.t / 0.3
			Art.circ(ci, s.x, s.y, 20 + k * 36, Color(1, 1, 1, 0.5 * (1.0 - k)))
