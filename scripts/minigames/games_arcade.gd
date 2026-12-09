extends RefCounted
## Balloon Pop, Whack the Mole, and Billiards.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"mole", "lights":
			return Mole.new()
		"pool":
			return Pool.new()
		"balloons":
			return Balloons.new()
	return null


# --- Balloon Pop ---

class Balloons extends Games.Game:
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77", "#9b5de5", "#ff8ac4", "#00c2c7"]
	var items := []
	var spawn := 0.2

	func _init() -> void:
		title = "Balloon Pop"
		how = "Pop the balloons! Gold ones are worth 3. Don't poke the grumpy clouds!"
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
			if abs(x - it.x) < 48.0 and abs(y - it.y) < 54.0:
				it.gone = true
				if it.kind == "cloud":
					score = max(0, score - 2)
					bad(it.x, it.y, "Grumpy! -2")
				elif it.kind == "gold":
					score += 3
					Snd.sfx("coin")
					pop(it.x, it.y, "+3 ⭐", Color("#ffd93d"))
				else:
					good(it.x, it.y)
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


# --- Whack the Mole ---

class Mole extends Games.Game:
	var holes := []        # [{k, t, up, bonk}]  k: "" | "mole" | "gold" | "bunny"
	var spawn := 0.4

	func _init() -> void:
		title = "Whack the Mole"
		how = "Moles pop out of their holes. Tap them before they duck back down!\nGold moles are worth 3. Be kind to the bunny: don't bonk it!"
		job = false
		fun = 25
		pay = 1.0
		max_pay = 25
		time = 30.0

	func init() -> void:
		for i in 9:
			holes.append({"k": "", "t": 0.0, "up": 0.0, "bonk": 0.0})

	func hole(i: int) -> Vector2:
		return Vector2(cx() + (i % 3 - 1) * 190.0, 200.0 + (i / 3) * 118.0)

	func pop_up(i: int, kind: String) -> void:
		var h = holes[i]
		h.k = kind
		h.t = max(0.8, 1.5 - t * 0.015)
		h.up = 0.0
		h.bonk = 0.0

	func update(dt: float) -> void:
		spawn -= dt
		if spawn <= 0.0:
			spawn = max(0.35, 0.9 - t * 0.015) * randf_range(0.7, 1.2)
			var free = []
			for i in 9:
				if holes[i].k == "":
					free.append(i)
			if not free.is_empty():
				var r = randf()
				pop_up(free.pick_random(), "gold" if r < 0.1 else ("bunny" if r < 0.26 else "mole"))
		for h in holes:
			if h.k == "":
				continue
			if h.bonk > 0.0:
				h.bonk -= dt
				h.up = max(0.0, h.up - dt * 4.0)
				if h.bonk <= 0.0:
					h.k = ""
			else:
				h.t -= dt
				if h.t > 0.0:
					h.up = min(1.0, h.up + dt * 6.0)
				else:
					h.up -= dt * 6.0
					if h.up <= 0.0:
						h.k = ""

	func down(x: float, y: float) -> void:
		for i in 9:
			var p = hole(i)
			var h = holes[i]
			if abs(x - p.x) < 82.0 and y > p.y - 92.0 and y < p.y + 34.0:
				if h.k == "" or h.bonk > 0.0 or h.up < 0.3:
					Snd.sfx("tap")
					return
				h.bonk = 0.4
				match h.k:
					"bunny":
						time -= 2.0
						bad(p.x, p.y - 90, "Not the bunny! -2 seconds")
					"gold":
						score += 3
						Snd.sfx("coin")
						pop(p.x, p.y - 90, "+3 ⭐", Color("#ffd93d"))
					_:
						good(p.x, p.y - 90)
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#8fd67f"))
		for k in 7:
			Art.ell(ci, cx() + (k - 3) * 150.0, 96.0 + (k % 2) * 16.0, 50, 12, Color("#7fca70"))
		for i in 9:
			var p = hole(i)
			var h = holes[i]
			Art.ell(ci, p.x, p.y, 74, 27, Color("#6a4a2f"))
			Art.ell(ci, p.x, p.y + 3, 66, 22, Color("#3d2a1a"))
			if h.k != "":
				var y = p.y + 22.0 - h.up * 72.0
				var hurt = h.bonk > 0.0
				if h.k == "bunny":
					for sx in [-1.0, 1.0]:
						Art.ell(ci, p.x + sx * 17.0, y - 52, 11, 30, Color.WHITE)
						Art.ell(ci, p.x + sx * 17.0, y - 50, 5, 20, Color("#ffb3d1"))
					Art.circ(ci, p.x, y, 38, Color.WHITE)
					Art.circ(ci, p.x, y + 8, 5, Color("#ff8ac4"))
				else:
					var col = Color("#ffcf40") if h.k == "gold" else Color("#a9764c")
					Art.circ(ci, p.x - 28, y - 26, 11, col.darkened(0.15))
					Art.circ(ci, p.x + 28, y - 26, 11, col.darkened(0.15))
					Art.circ(ci, p.x, y, 40, col)
					Art.ell(ci, p.x, y + 12, 21, 15, col.lightened(0.35))
					Art.circ(ci, p.x, y + 5, 6, Color("#ff8a9a"))
					Art.rr(ci, p.x - 7, y + 15, 6, 9, 2, Color.WHITE)
					Art.rr(ci, p.x + 1, y + 15, 6, 9, 2, Color.WHITE)
					if h.k == "gold":
						Art.star(ci, p.x, y - 30, 10, Color.WHITE)
				for sx in [-1.0, 1.0]:
					var e = Vector2(p.x + sx * 15.0, y - 9)
					if hurt:
						ci.draw_line(e + Vector2(-5, -5), e + Vector2(5, 5), Color("#444455"), 3.0, true)
						ci.draw_line(e + Vector2(-5, 5), e + Vector2(5, -5), Color("#444455"), 3.0, true)
					else:
						Art.circ(ci, e.x, e.y, 5, Color("#333344"))
						Art.circ(ci, e.x + 1.5, e.y - 1.5, 1.8, Color.WHITE)
			# the grass in front of the hole hides whoever is still inside it
			var pts = PackedVector2Array()
			for k in 13:
				var a = PI - PI * k / 12.0
				pts.append(Vector2(p.x + cos(a) * 74.0, p.y + sin(a) * 27.0))
			pts.append(Vector2(p.x + 86, p.y))
			pts.append(Vector2(p.x + 86, p.y + 66))
			pts.append(Vector2(p.x - 86, p.y + 66))
			pts.append(Vector2(p.x - 86, p.y))
			ci.draw_colored_polygon(pts, Color("#8fd67f"))


# --- Billiards ---

class Pool extends Games.Game:
	const TW := 640.0
	const TH := 330.0
	const R := 13.0
	const COLS := ["#ff6b6b", "#ffd93d", "#4d96ff", "#9b5de5", "#ff9f43", "#22b8a0"]
	const POCKETS := [Vector2(0, 0), Vector2(320, 0), Vector2(640, 0), Vector2(0, 330), Vector2(320, 330), Vector2(640, 330)]
	var balls := []        # [{p, v, c, inp}]   c = -1 is the white ball
	var aiming := false
	var aim := Vector2.ZERO
	var shots := 0

	func _init() -> void:
		title = "Billiards"
		how = "Touch the table where you want the white ball to go, drag to aim, and let go to shoot!\nThe farther away your finger, the harder the shot. Knock the coloured balls into the holes."
		job = false
		fun = 30
		pay = 2.0
		max_pay = 30
		time = 60.0

	func init() -> void:
		balls = [{"p": Vector2(160, 165), "v": Vector2.ZERO, "c": -1, "inp": false}]
		rack()

	func rack() -> void:
		balls = balls.filter(func(b): return b.c == -1)
		# the colours sit in different places in every rack, and the rack is not always in the same spot
		var mix = range(6)
		mix.shuffle()
		var at = Vector2(randf_range(400.0, 460.0), randf_range(130.0, 180.0))
		var c = 0
		for r in 3:
			for k in r + 1:
				balls.append({"p": at + Vector2(r * 25.0, (k - r * 0.5) * 29.0), "v": Vector2.ZERO, "c": mix[c], "inp": false})
				c += 1

	func org() -> Vector2:
		return Vector2(cx() - TW * 0.5, 150.0)

	func moving() -> bool:
		for b in balls:
			if not b.inp and b.v.length() > 4.0:
				return true
		return false

	func cue() -> Dictionary:
		return balls[0]

	func shoot(target: Vector2) -> void:
		var d = target - cue().p
		if d.length() < 8.0 or moving():
			return
		cue().v = d.normalized() * clamp(d.length() * 3.2, 280.0, 1050.0)
		shots += 1
		Snd.sfx("pop")

	func update(dt: float) -> void:
		var h = min(dt, 0.05) / 4.0
		for _k in 4:
			for b in balls:
				if b.inp:
					continue
				b.p += b.v * h
				var sp = b.v.length()
				if sp > 0.0:
					b.v = b.v * (max(0.0, sp - 150.0 * h) / sp) * exp(-0.35 * h)
				for q in POCKETS:
					if b.p.distance_to(q) < 25.0:
						b.inp = true
						b.v = Vector2.ZERO
						if b.c == -1:
							time -= 3.0
							bad(org().x + q.x, org().y + q.y - 30, "Oops! -3 seconds")
						else:
							good(org().x + q.x, org().y + q.y - 30)
				if b.inp:
					continue
				if b.p.x < R:
					b.p.x = R
					b.v.x = abs(b.v.x) * 0.82
				elif b.p.x > TW - R:
					b.p.x = TW - R
					b.v.x = -abs(b.v.x) * 0.82
				if b.p.y < R:
					b.p.y = R
					b.v.y = abs(b.v.y) * 0.82
				elif b.p.y > TH - R:
					b.p.y = TH - R
					b.v.y = -abs(b.v.y) * 0.82
			for i in balls.size():
				for j in range(i + 1, balls.size()):
					var a = balls[i]
					var b = balls[j]
					if a.inp or b.inp:
						continue
					var d = b.p - a.p
					var dist = d.length()
					if dist < R * 2.0 and dist > 0.01:
						var n = d / dist
						a.p -= n * (R * 2.0 - dist) * 0.5
						b.p += n * (R * 2.0 - dist) * 0.5
						var rel = (a.v - b.v).dot(n)
						if rel > 0.0:
							a.v -= n * rel
							b.v += n * rel
							if rel > 60.0:
								Snd.sfx("tap")
		if not moving():
			if cue().inp:
				# the white ball comes back where it started (or next to it, if a ball is in the way)
				var spot = Vector2(160, 165)
				for b in balls:
					if b.c != -1 and not b.inp and b.p.distance_to(spot) < R * 2.2:
						spot.y += R * 3.0
				cue().p = spot
				cue().inp = false
			if balls.all(func(b): return b.c == -1 or b.inp):
				score += 2
				pop(cx(), 240, "Table cleared! +2 ⭐", Color("#ffd93d"))
				Snd.sfx("win")
				rack()

	func down(x: float, y: float) -> void:
		if y < 80.0 or moving():
			return
		aiming = true
		aim = Vector2(x, y) - org()

	func move(x: float, y: float) -> void:
		if aiming:
			aim = Vector2(x, y) - org()

	func up() -> void:
		if aiming:
			aiming = false
			shoot(aim)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#3b2f4a"))
		var o = org()
		Art.rr(ci, o.x - 30, o.y - 30, TW + 60, TH + 60, 26, Color("#7a4a2a"))
		Art.rr(ci, o.x - 22, o.y - 22, TW + 44, TH + 44, 20, Color("#93603a"))
		Art.rr(ci, o.x - 6, o.y - 6, TW + 12, TH + 12, 8, Color("#1f7a4d"))
		Art.rr(ci, o.x, o.y, TW, TH, 4, Color("#2f9a63"))
		for q in POCKETS:
			Art.circ(ci, o.x + q.x, o.y + q.y, 23, Color("#1a1420"))
		var still = not moving()
		if aiming and still:
			var c = o + cue().p
			var d = aim - cue().p
			if d.length() > 8.0:
				var n = d.normalized()
				var steps = int(min(d.length(), 420.0) / 20.0)
				for k in range(1, steps + 1):
					Art.circ(ci, c.x + n.x * k * 20.0, c.y + n.y * k * 20.0, 3.5, Color(1, 1, 1, 0.75))
				# the cue stick, behind the ball
				var pull = 22.0 + clamp(d.length() * 0.1, 0.0, 40.0)
				Art.line(ci, c.x - n.x * pull, c.y - n.y * pull, c.x - n.x * (pull + 150.0), c.y - n.y * (pull + 150.0), Color("#e8c48a"), 7)
				Art.line(ci, c.x - n.x * pull, c.y - n.y * pull, c.x - n.x * (pull + 10.0), c.y - n.y * (pull + 10.0), Color("#7ad0ff"), 7)
		for b in balls:
			if b.inp:
				continue
			var p = o + b.p
			Art.circ(ci, p.x + 3, p.y + 4, R, Color(0, 0, 0, 0.22))
			Art.circ(ci, p.x, p.y, R, Color.WHITE if b.c == -1 else Color(COLS[b.c]))
			if b.c != -1:
				Art.circ(ci, p.x, p.y, R * 0.42, Color.WHITE)
			Art.circ(ci, p.x - 4, p.y - 4, 3.5, Color(1, 1, 1, 0.6))
		if still and not aiming and shots == 0:
			Art.txt(ci, "Drag to aim, let go to shoot!", cx(), 106, 22, Color.WHITE)
