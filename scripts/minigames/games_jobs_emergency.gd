extends RefCounted
## Police patrol, putting out fires, and rescuing the kitten.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"cop":
			return Cop.new()
		"fire":
			return Fire.new()
		"ladder":
			return Order.new()
	return null


# --- Police ---

class Cop extends Games.Game:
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
			var p = spot(u.i)
			if abs(x - p.x) < 70.0 and abs(y - (p.y - 20.0)) < 70.0:
				if u.thief:
					good(p.x, p.y - 70)
				else:
					score = max(0, score - 1)
					bad(p.x, p.y - 70, "That's a friend!")
				u.t = 99.0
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


# --- Firefighter ---

class Fire extends Games.Game:
	var cells := []
	var spawn := 0.4
	var splash := []

	func _init() -> void:
		title = "Fire Rescue"
		how = "Tap the flames to spray them with water before they grow!"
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
					good(x, y - 40)
				else:
					Snd.sfx("pop")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#ffd9b8"))
		ci.draw_rect(Rect2(-200, 500, vw + 400, 2000), Color("#8a8f9c"))
		Art.rr(ci, cx() - 235, 84, 470, 440, 20, Color("#e08a6a"))
		Art.rr(ci, cx() - 250, 70, 500, 30, 10, Color("#b96a4f"))
		for i in 9:
			var r = rect(i)
			Art.rr(ci, r.x - 6, r.y - 6, r.w + 12, r.h + 12, 12, Color.WHITE)
			Art.rr(ci, r.x, r.y, r.w, r.h, 8, Color("#5a6a8a") if cells[i].lvl == 0 else Color("#ffb347"))
			if cells[i].lvl > 0:
				var wob = sin(t * 12.0 + i) * 3.0
				Art.txt(ci, "🔥", r.x + r.w * 0.5, r.y + r.h * 0.5 + wob, 34 + cells[i].lvl * 20, Color.WHITE)
		for s in splash:
			var k = s.t / 0.3
			Art.circ(ci, s.x, s.y, 20 + k * 40, Color(0.45, 0.8, 1.0, 0.7 * (1.0 - k)))
			Art.txt(ci, "💦", s.x, s.y, 40, Color.WHITE)


# --- Firefighter: climb the ladder ---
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
		bg(ci, Color("#ffe3d6"))
		ci.draw_rect(Rect2(-200, 500, vw + 400, 2000), Color("#c9d3c0"))
		# the building, the ladder and the kitten
		var lx = cx() - 230.0
		Art.rr(ci, lx + 50, 150, 120, 350, 8, Color("#e0a58a"))
		for k in 3:
			Art.rr(ci, lx + 70, 200 + k * 96.0, 34, 44, 6, Color("#bfe9ff"))
			Art.rr(ci, lx + 116, 200 + k * 96.0, 34, 44, 6, Color("#bfe9ff"))
		Art.rr(ci, lx + 40, 138, 140, 18, 6, Color("#b5745a"))
		Art.txt(ci, "😺" if lock > 0.0 else "🙀", lx + 108, 112, 44, Color.WHITE)
		var n = nums.size()
		var top = 150.0
		var step = (500.0 - top) / n
		var done = next_n - 1
		Art.rr(ci, lx - 24, top, 8, 500.0 - top, 3, Color("#9aa3ad"))
		Art.rr(ci, lx + 22, top, 8, 500.0 - top, 3, Color("#9aa3ad"))
		for i in n:
			var ry = 500.0 - (i + 0.5) * step
			Art.rr(ci, lx - 22, ry - 4, 50, 8, 3, Color("#ff6b6b") if i < done else Color("#c9d3e0"))
		# the firefighter stands on the highest rung climbed so far
		var fy = 500.0 - max(0.0, done - 0.5) * step
		Characters.draw_char(ci, G.in_uniform("fire"), Art.xf(lx + 2, fy, 0.5))
		ci.draw_set_transform_matrix(Transform2D())
		Art.txt(ci, "Tap %d" % next_n if next_n <= n else "Rescued!", cx() + 132, 100, 24, Color("#667"))
		for i in nums.size():
			var q = nums[i]
			var r = spot(q.slot)
			if q.done:
				Art.rr(ci, r.x, r.y, r.w, r.h, 50, Color(1, 1, 1, 0.3))
				continue
			var sx = sin(shake * 70.0) * 6.0 if (i == wrong and shake > 0.0) else 0.0
			Art.circ(ci, r.x + 50 + sx, r.y + 54, 48, Color("#e2573f"))
			Art.circ(ci, r.x + 50 + sx, r.y + 50, 48, Color("#ffb3b3") if (i == wrong and shake > 0.0) else Color("#ff8a6b"))
			Art.txt(ci, str(q.n), r.x + 50 + sx, r.y + 50, 44, Color.WHITE)
