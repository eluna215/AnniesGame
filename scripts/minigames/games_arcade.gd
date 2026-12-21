extends RefCounted
## The arcade's sports games and the park games. Same rules as games.gd: each game is a
## small class with init / update / draw / down / move / up, handed out by make().
## Lane, Rink and Track are the "tables" (bowling lane, air hockey table, race track).
## The play-together versions in party_sports.gd use the same ones.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"mole", "lights":
			return Mole.new()
		"bowl":
			return Bowl.new()
		"pool":
			return Pool.new()
		"hoops":
			return Hoops.new()
		"goal":
			return Goal.new()
		"hockey":
			return Hockey.new()
		"kart":
			return Kart.new()
		"hunt":
			return Hunt.new()
		"redlight":
			return RedLight.new()
		"hide":
			return ParkHide.new()
	return null


class Tools:
	static func gloves(ci: CanvasItem, pos: Vector2, k: float) -> void:
		for side in [-1,1]:
			var x: float = pos.x + side*(16+6*(1-smoothstep(0,.28,k)))
			Art.ell(ci,x,pos.y,10,15,Color("#26738c"))
			Art.ell(ci,x,pos.y-3,8,11,Color("#ffe280"))
			if k < .55 and not G.reduced_motion():
				for j in [-1,0,1]:
					var ray := Vector2(side,j*.66).normalized()
					var start := pos + ray*(33+25*k)
					var end := start + ray*(18-30*k)
					Art.line(ci,start.x,start.y,end.x,end.y,Color.WHITE,3)

	## Drawing a character leaves the canvas moved. This puts it back.
	static func reset(ci: CanvasItem) -> void:
		ci.draw_set_transform_matrix(Transform2D())

	## A filled oval with enough corners to look round when it is big.
	static func oval(ci: CanvasItem, x: float, y: float, rx: float, ry: float, col: Color) -> void:
		var pts = PackedVector2Array()
		for i in 72:
			var a = TAU * i / 72.0
			pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
		ci.draw_colored_polygon(pts, col)


# ------------------------------------------------- arcade: whack the mole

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


# ---------------------------------------------------------------- bowling
# The lane runs left to right. Everything is in lane coordinates: x from 0 (the bowler)
# to 640 (behind the pins), y from -HW to +HW across it.

class Lane:
	const HW := 104.0
	const BR := 15.0
	const PR := 10.0
	const STEP := 1.0 / 120.0
	var pins := []         # [{x, y, vx, vy, up, gone}]
	var ball := Vector2(40, 0)
	var bv := Vector2.ZERO
	var rolling := false
	var gutter := false
	var acc := 0.0
	var after := 0.0

	func _init() -> void:
		rack([])

	## Sets the pins up. `standing` is ten 0/1 numbers; an empty list means all ten.
	func rack(standing: Array) -> void:
		pins = []
		var i = 0
		for r in 4:
			for k in r + 1:
				var up = standing.is_empty() or standing[i] == 1
				pins.append({"x": 500.0 + r * 30.0, "y": (k - r * 0.5) * 36.0, "vx": 0.0, "vy": 0.0, "up": up, "gone": not up})
				i += 1
		ball = Vector2(40, 0)
		bv = Vector2.ZERO
		rolling = false

	func standing() -> Array:
		var out = []
		for p in pins:
			out.append(1 if p.up else 0)
		return out

	func count_up() -> int:
		return standing().count(1)

	func start(y: float, ang: float) -> void:
		ball = Vector2(40, y)
		bv = Vector2(cos(ang), sin(ang)) * 640.0
		rolling = true
		gutter = false
		after = 0.0
		acc = 0.0

	## Moves everything along. True on the call in which the roll comes to an end.
	func step(dt: float) -> bool:
		if not rolling:
			return false
		acc += min(dt, 0.1)
		while acc >= STEP:
			acc -= STEP
			_sub(STEP)
			if not rolling:
				return true
		return false

	func _sub(h: float) -> void:
		ball += bv * h
		if not gutter and abs(ball.y) > HW - BR + 4.0:
			gutter = true
			ball.y = sign(ball.y) * (HW + 11.0)
			bv = Vector2(max(300.0, bv.x), 0.0)
		var moving = false
		for p in pins:
			if p.gone:
				continue
			var pp = Vector2(p.x, p.y)
			if p.up and not gutter and pp.distance_to(ball) < BR + PR:
				var n = (pp - ball).normalized()
				p.up = false
				var v = n * 420.0 + bv * 0.25
				p.vx = v.x
				p.vy = v.y
				bv -= n * bv.dot(n) * 0.3
			if not p.up:
				p.x += p.vx * h
				p.y += p.vy * h
				var k = exp(-2.5 * h)
				p.vx *= k
				p.vy *= k
				if abs(p.vx) + abs(p.vy) > 14.0:
					moving = true
		# a sliding pin knocks over the pins it runs into
		for a in pins:
			if a.gone or a.up:
				continue
			var sp = Vector2(a.vx, a.vy).length()
			if sp < 40.0:
				continue
			for b in pins:
				if b.up and Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) < PR * 2.0:
					var n = (Vector2(b.x, b.y) - Vector2(a.x, a.y)).normalized()
					b.up = false
					b.vx = n.x * sp * 0.8
					b.vy = n.y * sp * 0.8
					a.vx *= 0.55
					a.vy *= 0.55
		if ball.x > 660.0 or bv.length() < 20.0:
			after += h
			if not moving or after > 2.0:
				rolling = false

	func draw(ci: CanvasItem, ox: float, oy: float) -> void:
		Art.rr(ci, ox - 14, oy - HW - 34, 668, HW * 2 + 68, 16, Color("#5b4636"))
		Art.rr(ci, ox, oy - HW - 22, 640, HW * 2 + 44, 6, Color("#3a2d24"))
		Art.rr(ci, ox, oy - HW, 640, HW * 2, 4, Color("#f0c98a"))
		for k in 7:
			ci.draw_rect(Rect2(ox, oy - HW + (k + 1) * (HW * 2 / 8.0), 640, 1.5), Color(0.6, 0.42, 0.2, 0.25))
		for k in 5:
			Art.polyf(ci, [ox + 150.0, oy + (k - 2) * 36.0 - 6, ox + 172.0, oy + (k - 2) * 36.0, ox + 150.0, oy + (k - 2) * 36.0 + 6], Color(0.6, 0.42, 0.2, 0.45))
		ci.draw_rect(Rect2(ox + 78, oy - HW, 3, HW * 2), Color("#e2573f"))
		for p in pins:
			if p.gone:
				continue
			var x = ox + clamp(p.x, 0.0, 640.0)
			var y = oy + clamp(p.y, -HW - 12.0, HW + 12.0)
			if p.up:
				Art.circ(ci, x + 2, y + 3, PR, Color(0, 0, 0, 0.18))
				Art.circ(ci, x, y, PR, Color.WHITE)
				Art.circ(ci, x, y, PR * 0.55, Color("#ff6b6b"))
				Art.circ(ci, x, y, PR * 0.3, Color.WHITE)
			else:
				var d = Vector2(p.vx, p.vy)
				d = d.normalized() if d.length() > 1.0 else Vector2(1, 0.3).normalized()
				Art.line(ci, x - d.x * 9.0, y - d.y * 9.0, x + d.x * 9.0, y + d.y * 9.0, Color(1, 1, 1, 0.75), PR * 1.3)
		if ball.x < 690.0:
			var b = Vector2(ox + ball.x, oy + ball.y)
			Art.circ(ci, b.x + 3, b.y + 4, BR, Color(0, 0, 0, 0.2))
			Art.circ(ci, b.x, b.y, BR, Color("#4d96ff"))
			Art.circ(ci, b.x - 5, b.y - 5, 5, Color(1, 1, 1, 0.35))
			var spin = ball.x * 0.05
			for k in 3:
				Art.circ(ci, b.x + cos(spin + k * 0.9) * 6.0, b.y + sin(spin + k * 0.9) * 6.0, 2.2, Color("#24477a"))

	## The arrow that shows where the ball will go.
	func draw_aim(ci: CanvasItem, ox: float, oy: float, y: float, ang: float, show_arrow: bool) -> void:
		var b = Vector2(ox + 40.0, oy + y)
		if show_arrow:
			var d = Vector2(cos(ang), sin(ang))
			for k in 6:
				Art.circ(ci, b.x + d.x * (34.0 + k * 22.0), b.y + d.y * (34.0 + k * 22.0), 4.5 - k * 0.4, Color("#e2573f"))
			var tip = b + d * 176.0
			var s = Vector2(-d.y, d.x)
			Art.polyf(ci, [tip.x + d.x * 16.0, tip.y + d.y * 16.0, tip.x + s.x * 10.0, tip.y + s.y * 10.0, tip.x - s.x * 10.0, tip.y - s.y * 10.0], Color("#e2573f"))


class Bowl extends Games.Game:
	const FRAMES := 5
	var lane := Lane.new()
	var phase := "pos"     # pos | aim | roll | wait
	var pt := 0.0
	var by := 0.0
	var ang := 0.0
	var frame := 1
	var ball_n := 0
	var before := 10
	var note := ""

	func _init() -> void:
		title = "Bowling"
		how = "Swipe the ball toward the pins. Or tap to stop it, then tap again to roll!\nYou get 5 turns with 2 balls each. Knock all ten pins down for a bonus."
		job = false
		fun = 30
		pay = 0.5
		max_pay = 30
		no_timer = true

	func ox() -> float:
		return cx() - 320.0

	func update(dt: float) -> void:
		pt += dt
		match phase:
			"pos":
				by = sin(pt * 2.2) * 82.0
				lane.ball = Vector2(40, by)
			"aim":
				ang = sin(pt * 3.0) * 0.26
			"roll":
				if lane.step(dt):
					var left = lane.count_up()
					var got = before - left
					score += got
					note = "%d down!" % got if got > 0 else "Missed!"
					if left == 0:
						var bonus = 5 if ball_n == 0 else 2
						score += bonus
						note = "STRIKE! +%d" % bonus if ball_n == 0 else "Spare! +%d" % bonus
						Snd.sfx("bowling_strike" if ball_n == 0 else "bowling_spare")
					elif got > 0:
						Snd.sfx("good")
					else:
						Snd.sfx("bad")
					pop(cx() + 180, 150, note, Color("#ffd93d") if got > 0 else Color("#ff6b6b"))
					phase = "wait"
					pt = 0.0
			"wait":
				if pt > 1.1:
					if lane.count_up() == 0 or ball_n == 1:
						frame += 1
						ball_n = 0
						lane.rack([])
					else:
						ball_n = 1
						lane.rack(lane.standing())
					if frame > FRAMES:
						over = true
					phase = "pos"
					pt = 0.0

	func down(_x: float, y: float) -> void:
		if y < 80.0:
			return
		if phase == "pos":
			phase = "aim"
			pt = 0.0
			Snd.sfx("tap")
		elif phase == "aim":
			before = lane.count_up()
			lane.start(by, ang)
			phase = "roll"
			Snd.sfx("pop")

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#2b2440"))
		lane.draw(ci, ox(), 310.0)
		if phase == "pos" or phase == "aim":
			lane.draw_aim(ci, ox(), 310.0, by, ang, phase == "aim")
		Art.txt(ci, "Turn %d of %d   ·   Ball %d" % [min(frame, FRAMES), FRAMES, ball_n + 1], cx(), 96, 22, Color.WHITE)
		var tip = {"pos": "Tap to stop the ball", "aim": "Tap to roll!", "roll": "", "wait": ""}[phase]
		Art.txt(ci, tip, cx(), 136, 24, Color("#ffd93d"))
		Art.txt(ci, "Pins knocked down: %d" % score, cx(), 482, 20, Color(1, 1, 1, 0.7))


# --------------------------------------------------------------- billiards

class Pool extends Games.Game:
	const TW := 640.0
	const TH := 330.0
	const R := 13.0
	const COLS := ["#ffc327", "#316fdf", "#dc3457", "#8e49af", "#f07627", "#248761", "#892433", "#252536"]
	const POCKETS := [Vector2(0, 0), Vector2(320, 0), Vector2(640, 0), Vector2(0, 330), Vector2(320, 330), Vector2(640, 330)]
	var balls := []        # [{p, v, c, inp}]   c = -1 is the white ball
	var aiming := false
	var aim := Vector2.ZERO
	var shots := 0
	var next_ball := 1
	var duo := false
	var turn := 0
	var winner := -1
	var in_shot := false
	var keep_turn := false
	var foul := false
	var pending := []
	var result_time := 0.0

	func _init() -> void:
		title = "Billiards"
		how = "Drag to aim, release to shoot. Pocket 1 through 9 in order. Wrong numbers come back.\nTwo players take turns with solids and stripes. Sink your group, then the black 8. An early 8 loses!"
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
		var layout := [1,10,2,3,8,11,12,4,13,5,6,14,7,15,9] if duo else [1,2,3,4,9,5,6,7,8]
		var rows := [1,2,3,4,5] if duo else [1,2,3,2,1]
		var index := 0
		for row in rows.size():
			for j in rows[row]:
				var pos := Vector2(388+24*row,165+(j-(rows[row]-1)*.5)*27)
				balls.append({"p":pos, "v":Vector2.ZERO, "c":layout[index]-1, "inp":false})
				index += 1
		next_ball = 1

	func two_players() -> void:
		duo = true
		no_timer = true
		rack()

	func remaining(player: int) -> int:
		var count := 0
		for b in balls:
			if not b.inp and b.c >= 0 and b.c != 7 and int(b.c > 7) == player: count += 1
		return count

	func _pocket(ball: Dictionary, at: Vector2) -> void:
		if ball.c == -1:
			foul = true
			if not duo: time -= 3.0
			bad(at.x, at.y, "Scratch!" if duo else "Scratch! -3s")
		elif not duo:
			if ball.c+1 == next_ball:
				next_ball += 1
				good(at.x,at.y)
			else:
				pending.append(ball)
				bad(at.x,at.y,"Find %d first!" % next_ball)
		elif ball.c == 7:
			winner = turn if remaining(turn) == 0 else 1-turn
		elif int(ball.c > 7) == turn:
			keep_turn = true
			Snd.sfx("good")
		else:
			foul = true
			bad(at.x,at.y,"Other team!")

	func _spot(b: Dictionary) -> void:
		for i in 32:
			var p := Vector2(160+(i/7)*33,165+((i+3)%7-3)*34)
			if balls.all(func(other): return other.inp or other.p.distance_to(p) > R*2.1):
				b.p = p
				b.inp = false
				return

	func _settle() -> void:
		if cue().inp: _spot(cue())
		for b in pending: _spot(b)
		pending.clear()
		if duo and in_shot:
			if winner >= 0:
				if foul: winner = 1-turn
				result_time = 1.7
				Snd.sfx("table_clear")
			elif foul or not keep_turn: turn = 1-turn
		in_shot = false
		if not duo and next_ball == 10:
			score += 2
			pop(cx(), 240, "Table cleared! +2 ⭐", Color("#ffd93d"))
			Snd.sfx("table_clear")
			cue().p = Vector2(160,165)
			rack()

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
		if d.length() < 8.0 or moving() or in_shot or winner >= 0:
			return
		in_shot = true
		foul = false
		keep_turn = false
		cue().v = d.normalized() * clamp(d.length() * 3.2, 280.0, 1050.0)
		shots += 1
		Snd.sfx("pop")

	func update(dt: float) -> void:
		if result_time > 0:
			result_time -= dt
			if result_time <= 0: over = true
			return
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
						_pocket(b, org()+q-Vector2(0,30))
						break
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
			for b in balls: b.v = Vector2.ZERO
			if in_shot or not pending.is_empty() or cue().inp: _settle()

	func down(x: float, y: float) -> void:
		if y < 80.0 or moving() or winner >= 0:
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
			var p = o + b.p + b.get("display_offset", Vector2.ZERO)
			Art.circ(ci, p.x + 3, p.y + 4, R, Color(0, 0, 0, 0.22))
			if not duo and b.c+1 == next_ball:
				ci.draw_arc(p,R+4,0,TAU,32,Color("#fff099"),2.5,true)
			if b.c < 0:
				Art.circ(ci,p.x,p.y,R,Color.WHITE)
				continue
			Art.circ(ci,p.x,p.y,R,Color(COLS[b.c%8]))
			if b.c > 7:
				for d in [-1,1]:
					Art.ell(ci,p.x,p.y+d*9.7,7.2,3.3,Color.WHITE)
			Art.circ(ci,p.x,p.y,8.5,Color.WHITE)
			Art.txt(ci,str(b.c+1),p.x,p.y,11 if b.c>=9 else 13,Color("#242437"))
		var label := "Next ball   %d   /   9" % mini(9,next_ball)
		if duo:
			label = "P1 Solids  %d left     ·     P2 Stripes  %d left" % [remaining(0),remaining(1)]
			label += "     ·     Player %d's turn" % (turn+1)
			if remaining(turn)==0: label += "  (8 ball)"
			if winner >= 0 and result_time>0: label = "Player %d wins!" % (winner+1)
		Art.txt(ci,label,cx(),91,22,Color.WHITE)


# -------------------------------------------------------------- basketball

class Hoops extends Games.Game:
	var off := 200.0       # how far the hoop is to the right of the middle
	var g := 0.6           # where the green zone is on the meter
	var gw := 0.28
	var mt := 0.0
	var speed := 2.6
	var m := 0.0
	var k := -1.0          # how far along its flight the ball is (-1 = waiting)
	var err := 0.0
	var made := false
	var judged := false

	func _init() -> void:
		title = "Basketball"
		how = "Drag the ball up and let go when the arrow reaches green. You can also time a tap!\nThe farther the hoop, the more power you need."
		job = false
		fun = 30
		pay = 2.0
		max_pay = 30
		time = 40.0

	func init() -> void:
		new_round()

	func new_round() -> void:
		off = randf_range(110.0, 270.0)
		g = 0.28 + (off - 110.0) / 160.0 * 0.5
		gw = max(0.13, 0.28 - score * 0.012)
		speed = 2.6 + score * 0.14
		mt = randf() * 6.0
		k = -1.0
		judged = false

	func hoop() -> Vector2:
		return Vector2(cx() + off, 236.0)

	func start() -> Vector2:
		return Vector2(cx() - 206.0, 414.0)

	func shoot() -> void:
		err = m - g
		made = abs(err) <= gw * 0.5
		k = 0.0
		Snd.sfx("tap")

	func ball_pos() -> Vector2:
		var s = start()
		var h = hoop()
		var tx = h.x + (0.0 if made else err * 420.0 + sign(err) * 26.0)
		if k <= 1.0:
			return Vector2(lerp(s.x, tx, k), lerp(s.y, h.y, k) - sin(k * PI) * 190.0)
		var f = k - 1.0
		return Vector2(tx + (0.0 if made else sign(err) * f * 110.0), h.y + f * 330.0)

	func update(dt: float) -> void:
		if k < 0.0:
			mt += dt * speed
			m = 0.5 + 0.5 * sin(mt)
			return
		k += dt / 0.85
		if k >= 1.0 and not judged:
			judged = true
			if made:
				good(hoop().x, hoop().y - 50)
			else:
				bad(hoop().x, hoop().y - 50, "Too soft!" if err < 0.0 else "Too hard!")
		if k > 1.55:
			new_round()

	func down(_x: float, y: float) -> void:
		if y > 80.0 and k < 0.0:
			shoot()

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#ffe9c9"))
		ci.draw_rect(Rect2(-200, 470, vw + 400, 2000), Color("#d99a5b"))
		ci.draw_rect(Rect2(-200, 470, vw + 400, 6), Color("#c0844a"))
		var h := hoop()
		# pole, board and rim
		Art.rr(ci, h.x + 44, h.y - 60, 10, 300, 4, Color("#8a8aa0"))
		Art.rr(ci, h.x + 30, h.y - 84, 14, 96, 4, Color.WHITE)
		Art.rr(ci, h.x + 30, h.y - 50, 14, 34, 2, Color("#ff6b6b"))
		var swish := 0.0
		if made and k >= 1 and not G.reduced_motion():
			var progress := clampf((k-1)/0.55, 0, 1)
			swish = sin(progress*TAU)*(1-progress)
		var hem := h + Vector2(swish*7, 40+swish*25)
		var spread := 16+swish*8
		var cord := Color(1, 1, 1, 0.9)
		for i in range(-2,3):
			ci.draw_line(h+Vector2(i*13,0), hem+Vector2(i*spread*0.5,0), cord, 2.5, true)
		var mid := h.lerp(hem, 0.5)
		Art.line(ci, mid.x-21, mid.y, mid.x+21, mid.y, cord, 2.5)
		Art.line(ci, hem.x-spread, hem.y, hem.x+spread, hem.y, cord, 2.5)
		var b = start() if k < 0.0 else ball_pos()
		Art.circ(ci, b.x, b.y, 19, Color("#e8762c"))
		ci.draw_arc(b, 19.0, 0.0, TAU, 24, Color("#8a4416"), 2.0, true)
		ci.draw_line(b + Vector2(-19, 0), b + Vector2(19, 0), Color("#8a4416"), 2.0, true)
		ci.draw_arc(b + Vector2(0, -24), 26.0, 0.9, PI - 0.9, 10, Color("#8a4416"), 2.0, true)
		# The front lip passes in front of the ball on a basket.
		Art.rr(ci, h.x - 30, h.y - 4, 62, 8, 4, Color("#ff8a3d"))
		# the power bar
		var bx = max(24.0, cx() - 372.0)
		Art.rr(ci, bx - 6, 134, 46, 322, 14, Color.WHITE)
		Art.rr(ci, bx, 140, 34, 310, 10, Color("#e3e6ee"))
		var gy = 450.0 - (g + gw * 0.5) * 310.0
		Art.rr(ci, bx, gy, 34, gw * 310.0, 6, Color("#6bcb77"))
		var my = 450.0 - m * 310.0
		Art.polyf(ci, [bx + 62.0, my - 13.0, bx + 62.0, my + 13.0, bx + 36.0, my], Color("#ff6b6b"))
		Art.txt(ci, "Lift the ball or tap on green!", cx() + 40, 100, 21, Color("#667"))


# ------------------------------------------------------------------ soccer

class Goal extends Games.Game:
	const GW := 230.0      # half the goal's width
	const TOP := 124.0
	const GROUND := 292.0
	var saved := false
	var save_x := 0.0
	var kt := 0.0
	var kx := 0.0          # where the keeper is (from the middle)
	var k := -1.0          # the ball's flight, 0..1
	var target := Vector2.ZERO
	var wide := false
	var judged := false
	var star := Vector2(120, 170)
	var keeper := {}

	func _init() -> void:
		title = "Soccer Kicks"
		how = "The keeper runs from side to side. Tap the spot in the goal where you want to kick!\nKick it past the keeper to score. Hit the star for an extra point."
		job = false
		fun = 30
		pay = 1.5
		max_pay = 30
		time = 40.0

	func init() -> void:
		keeper = G.NEIGHBORS.values()[1].char
		move_star()

	func move_star() -> void:
		star = Vector2(randf_range(-GW + 40.0, GW - 40.0), randf_range(TOP + 30.0, GROUND - 40.0))

	func update(dt: float) -> void:
		kt += dt * (1.5 + min(score, 14) * 0.11)
		kx = sin(kt) * (GW - 52.0)
		if k < 0.0:
			return
		k += dt / 0.42
		if k >= 1.0 and not judged:
			judged = true
			if wide:
				bad(target.x, target.y - 30, "Wide!")
			elif abs(target.x - (cx() + kx)) < 54.0 and target.y > TOP + 26.0:
				saved = true
				save_x = cx()+kx
				Snd.sfx("step")
				pop(target.x, target.y - 45, "Saved!", Color("#ffe98d"))
			elif target.distance_to(Vector2(cx() + star.x, star.y)) < 40.0:
				score += 2
				Snd.sfx("coin")
				pop(target.x, target.y - 30, "Star shot! +2 ⭐", Color("#ffd93d"))
				move_star()
			else:
				good(target.x, target.y - 30)
		if k > 2.2:
			k = -1.0

	func down(x: float, y: float) -> void:
		if k >= 0.0 or y < 84.0 or y > 340.0:
			return
		target = Vector2(x, y)
		wide = abs(x - cx()) > GW - 6.0 or y < TOP + 6.0 or y > GROUND
		judged = false
		saved = false
		k = 0.0
		Snd.sfx("tap")

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#9fd8ff"))
		ci.draw_rect(Rect2(-200, GROUND - 6.0, vw + 400, 2000), Color("#6fc26a"))
		for i in 6:
			ci.draw_rect(Rect2(-200, GROUND + 20.0 + i * 44.0, vw + 400, 22), Color(1, 1, 1, 0.06))
		# the net
		Art.rr(ci, cx() - GW, TOP, GW * 2, GROUND - TOP, 4, Color(1, 1, 1, 0.28))
		for i in range(1, 16):
			ci.draw_rect(Rect2(cx() - GW + i * (GW * 2 / 16.0), TOP, 1.5, GROUND - TOP), Color(1, 1, 1, 0.5))
		for i in range(1, 6):
			ci.draw_rect(Rect2(cx() - GW, TOP + i * ((GROUND - TOP) / 6.0), GW * 2, 1.5), Color(1, 1, 1, 0.5))
		Art.rr(ci, cx() - GW - 8, TOP - 8, GW * 2 + 16, 10, 5, Color.WHITE)
		Art.rr(ci, cx() - GW - 8, TOP - 8, 10, GROUND - TOP + 8, 5, Color.WHITE)
		Art.rr(ci, cx() + GW - 2, TOP - 8, 10, GROUND - TOP + 8, 5, Color.WHITE)
		Art.star(ci, cx() + star.x, star.y, 24.0 + sin(t * 5.0) * 2.0, Color("#ffd93d"))
		Art.star(ci, cx() + star.x, star.y, 12, Color.WHITE)
		var flying = k >= 0.0 and k < 1.0
		var landed = k >= 1.0
		if saved and landed:
			var elapsed := clampf((k-1.0)/1.2,0,1)
			var dive := 0.0 if G.reduced_motion() else sin(PI*elapsed)
			var side := 1 if target.x > save_x else -1
			var x := lerpf(save_x, cx()+kx, smoothstep(.5,1,elapsed))
			var body := Vector2(x+side*27*dive,GROUND+2-dive*24)
			var pose := Transform2D(side*dive*.36,body).scaled_local(Vector2(.72*side,.72))
			Art.draw_char(ci,keeper,pose,{"reach":1.0})
			Tools.reset(ci)
			var catch_pos := target.lerp(body+Vector2(22*side,-56),smoothstep(0,.45,elapsed))
			Tools.gloves(ci,catch_pos,elapsed)
			_ball(ci,catch_pos,14)
		else:
			if landed and not wide: _ball(ci, target, 13)
			Art.draw_char(ci, keeper, Art.xf(cx() + kx, GROUND + 2.0, 0.72), {"walk": t * 9.0})
			Tools.reset(ci)
		Art.ell(ci, cx(), 474, 34, 9, Color(1, 1, 1, 0.5))
		if flying:
			var s = Vector2(cx(), 460)
			var p = s.lerp(target, k) - Vector2(0, sin(k * PI) * 46.0)
			_ball(ci, p, lerp(24.0, 13.0, k))
		elif landed and wide:
			_ball(ci, target, 13)
		elif k < 0.0:
			_ball(ci, Vector2(cx(), 460), 24)
			Art.txt(ci, "Swipe the ball or tap the net!", cx(), 512, 20, Color.WHITE)

	func _ball(ci: CanvasItem, p: Vector2, r: float) -> void:
		Art.circ(ci, p.x, p.y, r, Color.WHITE)
		Art.circ(ci, p.x, p.y, r * 0.36, Color("#333344"))
		for i in 5:
			var a = TAU * i / 5.0 + p.x * 0.02
			Art.circ(ci, p.x + cos(a) * r * 0.78, p.y + sin(a) * r * 0.78, r * 0.2, Color("#333344"))
		ci.draw_arc(p, r, 0.0, TAU, 24, Color("#333344"), 1.5, true)


# -------------------------------------------------------------- air hockey
# The table is 640 x 340. Pad 0 defends the left goal, pad 1 the right one.

class Rink:
	const W := 640.0
	const H := 340.0
	const GOAL := 72.0     # half the goal's opening
	const PR := 30.0
	const KR := 17.0
	var puck := Vector2(320, 170)
	var pv := Vector2.ZERO
	var pads := [Vector2(90, 170), Vector2(550, 170)]
	var pad_v := [Vector2.ZERO, Vector2.ZERO]
	var solid := true      # false on a friend's copy: there the puck only follows the host

	func clamp_pad(i: int, p: Vector2) -> Vector2:
		var lo = PR if i == 0 else W * 0.5 + PR
		var hi = W * 0.5 - PR if i == 0 else W - PR
		return Vector2(clamp(p.x, lo, hi), clamp(p.y, PR, H - PR))

	func move_pad(i: int, to: Vector2, dt: float) -> void:
		var np = clamp_pad(i, to)
		pad_v[i] = ((np - pads[i]) / max(dt, 0.001)).limit_length(1400.0)
		pads[i] = np

	func serve(to: int) -> void:
		puck = Vector2(W * 0.5, H * 0.5)
		pv = Vector2(-170.0 if to == 0 else 170.0, randf_range(-90.0, 90.0))

	## Moves the puck. Returns the side whose goal it went into (0 or 1), or -1.
	func step(dt: float) -> int:
		var h = min(dt, 0.05) / 3.0
		for _k in 3:
			puck += pv * h
			pv *= exp(-0.22 * h)
			if puck.y < KR:
				puck.y = KR
				pv.y = abs(pv.y) * 0.95
			elif puck.y > H - KR:
				puck.y = H - KR
				pv.y = -abs(pv.y) * 0.95
			var in_mouth = abs(puck.y - H * 0.5) < GOAL - 4.0
			if puck.x < KR:
				if in_mouth:
					if puck.x < -KR:
						return 0
				else:
					puck.x = KR
					pv.x = abs(pv.x) * 0.95
			elif puck.x > W - KR:
				if in_mouth:
					if puck.x > W + KR:
						return 1
				else:
					puck.x = W - KR
					pv.x = -abs(pv.x) * 0.95
			if solid:
				for i in 2:
					var d = puck - pads[i]
					var dist = d.length()
					if dist < PR + KR:
						var n = d / dist if dist > 0.01 else Vector2(1.0 if i == 0 else -1.0, 0.0)
						puck = pads[i] + n * (PR + KR)
						var rel = pv - pad_v[i]
						var dn = rel.dot(n)
						if dn < 0.0:
							rel -= n * dn * 1.9
							pv = (rel + pad_v[i]).limit_length(980.0)
							if pv.length() < 160.0:
								pv = n * 160.0
							Snd.sfx("tap")
		return -1

	func draw(ci: CanvasItem, o: Vector2, cols: Array) -> void:
		Art.rr(ci, o.x - 22, o.y - 22, W + 44, H + 44, 26, Color("#3d4f7a"))
		Art.rr(ci, o.x, o.y, W, H, 10, Color("#f2f8ff"))
		ci.draw_rect(Rect2(o.x + W * 0.5 - 2, o.y, 4, H), Color("#ff9a9a"))
		ci.draw_arc(o + Vector2(W * 0.5, H * 0.5), 56.0, 0.0, TAU, 48, Color("#ff9a9a"), 4.0, true)
		for i in 2:
			var gx = o.x if i == 0 else o.x + W
			ci.draw_arc(Vector2(gx, o.y + H * 0.5), GOAL, -PI * 0.5 if i == 0 else PI * 0.5, PI * 0.5 if i == 0 else PI * 1.5, 24, Color(Color(cols[i]), 0.5), 4.0, true)
			Art.rr(ci, gx - (22.0 if i == 0 else 0.0), o.y + H * 0.5 - GOAL, 22, GOAL * 2, 6, Color("#1c2540"))
		for i in 2:
			var p = o + pads[i]
			Art.circ(ci, p.x + 3, p.y + 5, PR, Color(0, 0, 0, 0.18))
			Art.circ(ci, p.x, p.y, PR, Color(cols[i]).darkened(0.2))
			Art.circ(ci, p.x, p.y, PR - 5, Color(cols[i]))
			Art.circ(ci, p.x, p.y, 12, Color(cols[i]).lightened(0.35))
		var k = o + Vector2(clamp(puck.x, -KR, W + KR), puck.y)
		Art.circ(ci, k.x + 2, k.y + 4, KR, Color(0, 0, 0, 0.2))
		Art.circ(ci, k.x, k.y, KR, Color("#333344"))
		Art.circ(ci, k.x, k.y, KR - 5, Color("#55556a"))


class Hockey extends Games.Game:
	var rink := Rink.new()
	var finger := Vector2(90, 170)
	var robot := 0
	var pause := 0.6
	var serve_to := 1

	func _init() -> void:
		title = "Air Hockey"
		how = "Slide your finger to move the red pad on the left. Knock the puck into the robot's goal on the right!\nDon't let it slip into yours."
		job = false
		fun = 30
		pay = 4.0
		max_pay = 30
		time = 60.0

	func init() -> void:
		rink.serve(0)

	func org() -> Vector2:
		return Vector2(cx() - Rink.W * 0.5, 148.0)

	func update(dt: float) -> void:
		rink.move_pad(0, finger, dt)
		# the robot: hit the puck when it is on its side, otherwise guard the goal
		var bot = rink.pads[1]
		var want = Vector2(548.0, clamp(rink.puck.y, 110.0, 230.0))
		if rink.puck.x > Rink.W * 0.5 - 10.0:
			want = rink.puck + Vector2(18.0 if rink.puck.x < bot.x else 46.0, 0.0)
		rink.move_pad(1, bot.move_toward(want, (210.0 + min(score, 6) * 16.0) * dt), dt)
		if pause > 0.0:
			pause -= dt
			if pause <= 0.0:
				rink.serve(serve_to)
			return
		var r = rink.step(dt)
		if r == 1:
			good(cx() + 200, 250)
			pop(cx(), 300, "GOAL!", Color("#ffd93d"))
			_reset(1)
		elif r == 0:
			robot += 1
			bad(cx() - 200, 250, "Robot scores!")
			_reset(0)

	func _reset(to: int) -> void:
		var mouth := org() + Vector2(to*Rink.W, Rink.H*0.5)
		motion.play(&"pop", mouth, Color("#ffd93d") if to else Color("#8daaff"))
		serve_to = to
		pause = 0.9
		rink.puck = Vector2(Rink.W * 0.5, Rink.H * 0.5)
		rink.pv = Vector2.ZERO

	func down(x: float, y: float) -> void:
		if y > 80.0:
			finger = Vector2(x, y) - org()

	func move(x: float, y: float) -> void:
		finger = Vector2(x, y) - org()

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#20263f"))
		rink.draw(ci, org(), ["#ff6b6b", "#4d96ff"])
		Art.txt(ci, "You  %d   :   %d  Robot" % [score, robot], cx(), 100, 26, Color.WHITE)


# ------------------------------------------------------ racing, from above
# An oval track. Positions are measured from the middle of the oval.

class Track:
	const RX := 262.0
	const RY := 150.0
	const HWID := 46.0
	const LAPS := 3
	const CAR_COLS := ["#ff6b6b", "#4d96ff", "#ffd93d", "#9b5de5"]

	## How far the middle of the road is from the centre, in direction `a`.
	static func r_at(a: float) -> float:
		return 1.0 / sqrt(pow(cos(a) / RX, 2.0) + pow(sin(a) / RY, 2.0))

	static func on_road(p: Vector2) -> bool:
		return abs(p.length() - r_at(p.angle())) < HWID + 2.0

	static func th_of(p: Vector2) -> float:
		return atan2(p.y / RY, p.x / RX)

	## Where car number i waits on the start line, at the bottom of the oval.
	static func new_car(i: int) -> Dictionary:
		var p = Vector2(18.0 + (i / 2) * 44.0, RY + (-18.0 if i % 2 == 0 else 18.0))
		return {"p": p, "a": PI, "sp": 0.0, "prog": 0.0, "th": th_of(p)}

	## Drives a car towards `to` (or lets it roll to a stop when there is no finger down).
	static func drive(c: Dictionary, to, dt: float) -> void:
		var top = 255.0 if on_road(c.p) else 100.0
		if to != null and c.p.distance_to(to) > 18.0:
			var want = (to - c.p).angle()
			c.a += clamp(wrapf(want - c.a, -PI, PI), -3.8 * dt, 3.8 * dt)
			c.sp = move_toward(c.sp, top, (330.0 if c.sp < top else 700.0) * dt)
		else:
			c.sp = move_toward(c.sp, 0.0, 300.0 * dt)
		c.p += Vector2.from_angle(c.a) * c.sp * dt
		c.p = Vector2(clamp(c.p.x, -338.0, 338.0), clamp(c.p.y, -214.0, 214.0))
		var th = th_of(c.p)
		c.prog += wrapf(th - c.th, -PI, PI)
		c.th = th

	static func lap_of(c: Dictionary) -> int:
		return clamp(int(floor(c.prog / TAU)) + 1, 1, LAPS)

	static func done(c: Dictionary) -> bool:
		return c.prog >= LAPS * TAU

	static func draw_track(ci: CanvasItem, o: Vector2) -> void:
		Tools.oval(ci, o.x, o.y, RX + HWID + 8, RY + HWID + 8, Color("#e8f0e0"))
		Tools.oval(ci, o.x, o.y, RX + HWID, RY + HWID, Color("#5a6072"))
		Tools.oval(ci, o.x, o.y, RX - HWID, RY - HWID, Color("#e8f0e0"))
		Tools.oval(ci, o.x, o.y, RX - HWID - 8, RY - HWID - 8, Color("#79c56c"))
		for i in 40:
			var a = TAU * i / 40.0
			var p = o + Vector2(cos(a) * RX, sin(a) * RY)
			Art.circ(ci, p.x, p.y, 2.5, Color(1, 1, 1, 0.55))
		# the start line
		for i in 8:
			for j in 2:
				ci.draw_rect(Rect2(o.x - 6.0 + j * 6.0, o.y + RY - HWID + i * (HWID * 2 / 8.0), 6, HWID * 2 / 8.0), Color.WHITE if (i + j) % 2 == 0 else Color("#333344"))
		Art.tree(ci, o.x - 80, o.y + 40, 0.7)
		Art.tree(ci, o.x + 70, o.y + 30, 0.6)
		Art.ell(ci, o.x - 10, o.y - 30, 46, 20, Color("#8fd3ff"))

	static func draw_car(ci: CanvasItem, o: Vector2, p: Vector2, a: float, col: Color, me := false) -> void:
		if me:
			Art.circ(ci, o.x + p.x, o.y + p.y, 27, Color(1, 1, 1, 0.3))
		ci.draw_set_transform(o + p, a, Vector2.ONE)
		Art.rr(ci, -17, -13, 9, 26, 3, Color("#22222e"))
		Art.rr(ci, 8, -13, 9, 26, 3, Color("#22222e"))
		Art.rr(ci, -20, -10, 40, 20, 8, col.darkened(0.2))
		Art.rr(ci, -19, -9, 38, 18, 7, col)
		Art.rr(ci, -2, -7, 11, 14, 4, Color("#bfe9ff"))
		Tools.reset(ci)


class Kart extends Games.Game:
	var car := {}
	var bots := []         # [{th, v, off, prog}]
	var finger = null
	var place := 0
	var end_t := -1.0

	func _init() -> void:
		title = "Mini Racers"
		how = "Hold your finger on the road just ahead of your red car and it drives there. Stay on the grey road: the grass is slow!\nFinish 3 laps before the other cars."
		job = false
		fun = 30
		pay = 4.0
		max_pay = 30
		time = 75.0

	func init() -> void:
		car = Track.new_car(0)
		# which car is the quick one, and where each lines up, changes every race
		var fast = [176.0, 192.0, 206.0]
		fast.shuffle()
		var offs = [22.0, -22.0, 0.0]
		offs.shuffle()
		for i in 3:
			bots.append({"th": PI * 0.5 - 0.1 - i * 0.07, "v": fast[i] + randf_range(-5.0, 5.0), "off": offs[i], "prog": 0.0})

	func org() -> Vector2:
		return Vector2(cx(), 326.0)

	func bot_pos(b: Dictionary) -> Vector2:
		return Vector2(cos(b.th) * (Track.RX + b.off), sin(b.th) * (Track.RY + b.off))

	func update(dt: float) -> void:
		if end_t >= 0.0:
			end_t -= dt
			if end_t < 0.0:
				over = true
		if t < 1.4:
			return
		for b in bots:
			var d = dt * (b.v + sin(t * 0.7 + b.off) * 14.0) / sqrt(pow(Track.RX * sin(b.th), 2.0) + pow(Track.RY * cos(b.th), 2.0))
			b.th += d
			b.prog += d
		if place == 0:
			Track.drive(car, finger, dt)
			if Track.done(car):
				place = 1
				for b in bots:
					if b.prog >= Track.LAPS * TAU:
						place += 1
				score = [6, 4, 3, 2][place - 1]
				Snd.sfx("race_finish")
				pop(cx(), 250, ["You win! 🏆", "Second place!", "Third place!", "You finished!"][place - 1], Color("#ffd93d"))
				end_t = 1.8
			elif score == 0 and car.prog >= TAU:
				score = 1
		else:
			Track.drive(car, null, dt)

	func down(x: float, y: float) -> void:
		if y > 80.0:
			finger = Vector2(x, y) - org()

	func move(x: float, y: float) -> void:
		finger = Vector2(x, y) - org()

	func up() -> void:
		finger = null

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#79c56c"))
		var o = org()
		Track.draw_track(ci, o)
		for i in bots.size():
			var b = bots[i]
			Track.draw_car(ci, o, bot_pos(b), b.th + PI * 0.5, Color(Track.CAR_COLS[i + 1]))
		Track.draw_car(ci, o, car.p, car.a, Color(Track.CAR_COLS[0]), true)
		var seat: Vector2 = o + car.p - Vector2.from_angle(car.a) * 6
		if not G.me().is_empty():
			Art.draw_char(ci, G.me(), Art.xf(seat.x, seat.y + 3, 0.17, 1 if cos(car.a) >= 0 else -1),
				{"seated": true, "shadow": false})
		if finger != null and place == 0:
			ci.draw_arc(o + finger, 16.0, 0.0, TAU, 24, Color(1, 1, 1, 0.7), 3.0, true)
		if t < 1.4:
			Art.txt(ci, "Ready..." if t < 0.9 else "GO!", cx(), o.y - 20, 54, Color.WHITE)
		Art.txt(ci, "Lap %d of %d" % [Track.lap_of(car), Track.LAPS], cx(), 92, 24, Color.WHITE)
		if not Track.on_road(car.p) and place == 0 and t > 2.0:
			Art.txt(ci, "Back to the road!", cx(), o.y + 60, 22, Color.WHITE)
		elif finger == null and place == 0 and t > 1.4 and car.prog < 0.5:
			Art.txt(ci, "Touch the road ahead of your car", cx(), o.y + 60, 18, Color.WHITE)


# ---------------------------------------------------- park: scavenger hunt

class Hunt extends Games.Game:
	const THINGS := ["🍂", "🌰", "🐞", "🦋", "🍄", "🌼", "🐌", "🐿️", "🐦", "🍎", "⚽", "🧢", "🔑", "🌷", "🐸", "🍁", "🐝", "🎈"]
	var items := []        # [{e, x, y, found}]   x is measured from the middle
	var bushes := []
	var want := []         # indexes into items
	var lock := 0.0
	var wrong := -1
	var shake := 0.0

	func _init() -> void:
		title = "Scavenger Hunt"
		how = "The card at the top shows three things hiding in the park. Look around and tap each one!\nTapping something that is not on the card costs a little time."
		job = false
		fun = 25
		pay = 1.5
		max_pay = 30
		time = 50.0

	func init() -> void:
		gen()

	func gen() -> void:
		var cells = range(18)
		cells.shuffle()
		var pics = THINGS.duplicate()
		pics.shuffle()
		items = []
		bushes = []
		for i in 18:
			var c = cells[i]
			var p = Vector2((c % 6 - 2.5) * 112.0 + randf_range(-24.0, 24.0), 236.0 + (c / 6) * 100.0 + randf_range(-18.0, 18.0))
			if i < 12:
				items.append({"e": pics[i], "x": p.x, "y": p.y, "found": false})
			elif i < 16:
				bushes.append(p)
		want = [0, 1, 2]
		wrong = -1

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				gen()

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		for i in items.size():
			var it = items[i]
			if not it.found and abs(x - cx() - it.x) < 36.0 and abs(y - it.y) < 36.0:
				if want.has(i):
					it.found = true
					it.found_at = t
					good(x, y - 40)
					if want.all(func(w): return items[w].found):
						lock = 0.9
						pop(cx(), 250, "All found! 🎉", Color("#ffd93d"))
				else:
					time -= 2.0
					wrong = i
					shake = 0.35
					bad(x, y - 40, "Not on the card! -2 seconds")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe9ff"))
		ci.draw_rect(Rect2(-200, 176, vw + 400, 2000), Color("#8fd67f"))
		for k in 5:
			Art.tree(ci, cx() + (k - 2) * 170.0 + 40.0, 200, 0.8)
		Art.ell(ci, cx(), 372, 380, 34, Color("#e8d7ae"))
		for b in bushes:
			Art.ell(ci, cx() + b.x, b.y + 8, 46, 28, Color("#4fb86a"))
			Art.ell(ci, cx() + b.x - 24, b.y + 16, 26, 20, Color("#5fc97a"))
			Art.ell(ci, cx() + b.x + 26, b.y + 16, 28, 18, Color("#5fc97a"))
		for i in items.size():
			var it = items[i]
			var sx = sin(shake * 70.0) * 6.0 if (i == wrong and shake > 0.0) else 0.0
			if it.found:
				Art.circ(ci, cx() + it.x, it.y, 26, Color(1, 1, 1, 0.35))
				var m = Vector2(cx() + it.x, it.y)
				ci.draw_line(m + Vector2(-10, 0), m + Vector2(-3, 9), Color("#3fae55"), 6.0, true)
				ci.draw_line(m + Vector2(-3, 9), m + Vector2(12, -10), Color("#3fae55"), 6.0, true)
			else:
				Art.ell(ci, cx() + it.x + sx, it.y + 20, 18, 5, Color(0, 0, 0, 0.12))
				Art.txt(ci, it.e, cx() + it.x + sx, it.y, 38, Color.WHITE)
		# the card
		Art.rr(ci, cx() - 190, 78, 380, 78, 20, Color.WHITE)
		Art.txt(ci, "Find:", cx() - 136, 117, 22, Color("#667"))
		for k in want.size():
			var it = items[want[k]]
			var x = cx() - 50.0 + k * 84.0
			Art.circ(ci, x, 117, 31, Color("#d6f5da") if it.found else Color("#eef2f6"))
			Art.txt(ci, it.e, x, 117, 36, Color(1, 1, 1, 0.35 if it.found else 1.0))
			if it.found:
				var progress := clampf((t-it.get("found_at", -1.0))/0.36, 0, 1)
				if progress < 1 and not G.reduced_motion():
					var p := Vector2(cx()+it.x,it.y).lerp(Vector2(x,117), progress)
					Art.txt(ci, it.e, p.x, p.y-43*sin(PI*progress), int(38+11*sin(PI*progress)), Color.WHITE)
					continue
				ci.draw_line(Vector2(x - 10, 117), Vector2(x - 3, 126), Color("#3fae55"), 6.0, true)
				ci.draw_line(Vector2(x - 3, 126), Vector2(x + 12, 107), Color("#3fae55"), 6.0, true)


# ------------------------------------------- park: red light, green light

class RedLight extends Games.Game:
	var pos := 0.0         # 0 = the start, 1 = the finish line
	var light := "green"
	var lt := 2.4
	var red_age := 0.0
	var run := false
	var walk := 0.0
	var caught := 0.0
	var caller := {}

	func _init() -> void:
		title = "Red Light, Green Light"
		how = "Hold your finger down to run to the finish line. Let go when the light turns red!\nIf you are still moving on red, you go back to the start."
		job = false
		fun = 30
		pay = 5.0
		max_pay = 30
		time = 60.0

	func init() -> void:
		caller = G.NEIGHBORS.values()[2].char

	func set_light(l: String) -> void:
		light = l
		match l:
			"green":
				lt = randf_range(1.5, 3.2)
				Snd.sfx("good")
			"yellow":
				lt = 0.5
				Snd.sfx("tap")
			"red":
				lt = randf_range(1.3, 2.3)
				red_age = 0.0
				Snd.sfx("bad")

	func update(dt: float) -> void:
		lt -= dt
		if lt <= 0.0:
			set_light({"green": "yellow", "yellow": "red", "red": "green"}[light])
		if light == "red":
			red_age += dt
		caught = max(0.0, caught - dt)
		if run and caught <= 0.0:
			if light == "red" and red_age > 0.3:
				caught = 1.0
				pos = 0.0
				run = false
				bad(px(), 330, "Caught! Back to the start")
				return
			pos += dt / 3.4
			walk += dt * 13.0
			if pos >= 1.0:
				pos = 0.0
				good(cx() + 280, 330)
				pop(cx(), 250, "You made it! 🎉", Color("#ffd93d"))
		else:
			walk = 0.0

	func px() -> float:
		return cx() - 300.0 + pos * 560.0

	func down(_x: float, y: float) -> void:
		if y > 80.0:
			run = true

	func up() -> void:
		run = false

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe9ff"))
		ci.draw_rect(Rect2(-200, 440, vw + 400, 2000), Color("#8fd67f"))
		Art.tree(ci, cx() - 200, 446, 1.1)
		Art.tree(ci, cx() + 120, 446, 0.9)
		# the start and finish lines
		ci.draw_rect(Rect2(cx() - 304, 440, 6, 70), Color.WHITE)
		for i in 7:
			for j in 2:
				ci.draw_rect(Rect2(cx() + 258.0 + j * 10.0, 440.0 + i * 10.0, 10, 10), Color.WHITE if (i + j) % 2 == 0 else Color("#333344"))
		# the big light
		Art.rr(ci, cx() - 96, 84, 192, 76, 22, Color("#333344"))
		var order = ["red", "yellow", "green"]
		var lit = [Color("#ff5b5b"), Color("#ffd93d"), Color("#5bd66e")]
		for i in 3:
			var on = light == order[i]
			if on:
				Art.circ(ci, cx() + (i - 1) * 60.0, 122, 32, Color(lit[i], 0.35))
			Art.circ(ci, cx() + (i - 1) * 60.0, 122, 25, lit[i] if on else Color("#55556a"))
		Art.txt(ci, {"green": "GO!", "yellow": "Get ready to stop...", "red": "STOP!"}[light], cx(), 196, 34, {"green": Color("#2f9a48"), "yellow": Color("#c79a10"), "red": Color("#e04040")}[light])
		# the friend at the finish line looks round on red
		Art.draw_char(ci, caller, Art.xf(cx() + 316, 486, 0.8, -1.0 if light == "red" else 1.0), {})
		Tools.reset(ci)
		if light == "red":
			Art.txt(ci, "👀", cx() + 300, 318, 30, Color.WHITE)
		if caught <= 0.0 or int(caught * 10.0) % 2 == 0:   # blinks after being caught
			Art.draw_char(ci, G.me(), Art.xf(px(), 492, 0.85), {"walk": walk})
			Tools.reset(ci)
		if pos == 0.0 and score == 0 and t < 8.0:
			Art.txt(ci, "Hold down to run. Let go on red!", cx(), 240, 22, Color("#667"))


# ------------------------------------------------- park: hide and seek

class ParkHide extends Games.Game:
	const SPOTS := [["tree", -300, 380], ["bush", -170, 480], ["tent", -60, 372], ["rock", 80, 486], ["bin", 150, 372], ["bush", 270, 470], ["tree", 320, 366]]
	var who := []          # [{c, spot, found, hop}]
	var peek := -1         # which hider is peeking
	var peek_t := 0.0
	var next_peek := 1.6
	var lock := 0.0
	var rnd := 0
	var empty := -1
	var empty_t := 0.0

	func _init() -> void:
		title = "Hide and Seek"
		how = "Your friends are hiding in the park! Watch for someone peeking out or giggling, then tap their hiding place.\nA wrong place costs a little time."
		job = false
		fun = 25
		pay = 2.5
		max_pay = 30
		time = 60.0

	func init() -> void:
		new_round()

	func new_round() -> void:
		var spots = range(SPOTS.size())
		spots.shuffle()
		var chars = G.NEIGHBORS.values()
		who = []
		for i in min(3, chars.size()):
			who.append({"c": chars[i].char, "spot": spots[i], "found": false, "hop": 0.0})
		peek = -1
		next_peek = 1.4
		empty = -1

	func spot_pos(i: int) -> Vector2:
		return Vector2(cx() + SPOTS[i][1] * min(1.0, (vw - 60.0) / 760.0), SPOTS[i][2])

	func hider_at(i: int) -> int:
		for k in who.size():
			if who[k].spot == i:
				return k
		return -1

	func update(dt: float) -> void:
		empty_t = max(0.0, empty_t - dt)
		for w in who:
			if w.found:
				w.hop += dt
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				rnd += 1
				new_round()
			return
		if peek >= 0:
			peek_t -= dt
			if peek_t <= 0.0:
				peek = -1
				next_peek = randf_range(1.0, 2.0)
		else:
			next_peek -= dt
			if next_peek <= 0.0:
				var left = []
				for k in who.size():
					if not who[k].found:
						left.append(k)
				if not left.is_empty():
					peek = left.pick_random()
					peek_t = max(0.45, 0.9 - rnd * 0.08)
					Snd.sfx("tap")

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		for i in SPOTS.size():
			var p = spot_pos(i)
			if abs(x - p.x) < 62.0 and y > p.y - 150.0 and y < p.y + 14.0:
				var k = hider_at(i)
				if k >= 0 and who[k].found:
					return
				if k >= 0:
					who[k].found = true
					if peek == k:
						peek = -1
						next_peek = 1.0
					good(p.x, p.y - 160)
					if who.all(func(w): return w.found):
						lock = 1.4
						pop(cx(), 230, "Everyone found! 🎉", Color("#ffd93d"))
				else:
					time -= 3.0
					empty = i
					empty_t = 0.5
					bad(p.x, p.y - 160, "Nobody there! -3 seconds")
				return

	func _thing(ci: CanvasItem, kind: String, p: Vector2) -> void:
		match kind:
			"tree":
				Art.rr(ci, p.x - 36, p.y - 150, 72, 154, 14, Color("#9a6a42"))
				Art.rr(ci, p.x - 36, p.y - 150, 22, 154, 10, Color("#a97a50"))
				Art.circ(ci, p.x - 44, p.y - 176, 50, Color("#5fbf74"))
				Art.circ(ci, p.x + 44, p.y - 176, 50, Color("#5fbf74"))
				Art.circ(ci, p.x, p.y - 214, 58, Color("#6fcf84"))
			"bush":
				Art.ell(ci, p.x, p.y - 48, 76, 56, Color("#4fb86a"))
				Art.ell(ci, p.x - 44, p.y - 30, 42, 36, Color("#5fc97a"))
				Art.ell(ci, p.x + 46, p.y - 28, 44, 34, Color("#5fc97a"))
				for k in 4:
					Art.circ(ci, p.x - 36.0 + k * 24.0, p.y - 60.0 + (k % 2) * 16.0, 5, Color("#ff8ac4"))
			"rock":
				Art.ell(ci, p.x, p.y - 44, 76, 52, Color("#9aa3ad"))
				Art.ell(ci, p.x - 20, p.y - 60, 40, 24, Color("#b3bcc6"))
			"tent":
				Art.polyf(ci, [p.x, p.y - 138, p.x + 84, p.y, p.x - 84, p.y], Color("#ff9f43"))
				Art.polyf(ci, [p.x, p.y - 138, p.x + 24, p.y, p.x - 24, p.y], Color("#ffd08a"))
				Art.rr(ci, p.x - 3, p.y - 150, 6, 20, 2, Color("#8d6748"))
			"bin":
				Art.rr(ci, p.x - 42, p.y - 104, 84, 106, 12, Color("#4d96ff"))
				Art.rr(ci, p.x - 48, p.y - 116, 96, 20, 8, Color("#3a78d6"))
				Art.txt(ci, "♻️", p.x, p.y - 50, 34, Color.WHITE)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe9ff"))
		ci.draw_rect(Rect2(-200, 300, vw + 400, 2000), Color("#8fd67f"))
		Art.ell(ci, cx(), 420, 300, 30, Color("#9fde8f"))
		var order = range(SPOTS.size())
		order.sort_custom(func(a, b): return SPOTS[a][2] < SPOTS[b][2])
		for i in order:
			var p = spot_pos(i)
			var k = hider_at(i)
			var sx = sin(empty_t * 60.0) * 6.0 if (i == empty and empty_t > 0.0) else 0.0
			var tall = {"tree": 150.0, "bush": 96.0, "rock": 90.0, "tent": 132.0, "bin": 112.0}[SPOTS[i][0]]
			if k >= 0 and not who[k].found and peek == k:
				# peeking over the top (or round the side of the tree)
				var up = clamp(min(peek_t, max(0.45, 0.9 - rnd * 0.08) - peek_t) / 0.15, 0.0, 1.0)
				if SPOTS[i][0] == "tree" or SPOTS[i][0] == "tent":
					Art.draw_char(ci, who[k].c, Art.xf(p.x + 10.0 + up * (24.0 if SPOTS[i][0] == "tree" else 34.0), p.y, 0.6), {})
				else:
					Art.draw_char(ci, who[k].c, Art.xf(p.x, p.y - (tall - 62.0) * up, 0.6), {})
				Tools.reset(ci)
				Art.txt(ci, "hee hee!", p.x + 10, p.y - tall - 60.0, 18, Color("#667"))
			_thing(ci, SPOTS[i][0], Vector2(p.x + sx, p.y))
			if k >= 0 and who[k].found:
				var hop = abs(sin(who[k].hop * 7.0)) * 14.0 * max(0.0, 1.0 - who[k].hop)
				Art.draw_char(ci, who[k].c, Art.xf(p.x + 8, p.y + 6 - hop, 0.62), {})
				Tools.reset(ci)
		var left = who.filter(func(w): return not w.found).size()
		Art.txt(ci, "Friends still hiding: %d" % left, cx(), 100, 24, Color("#444455"))
		if rnd == 0 and score == 0 and t < 6.0:
			Art.txt(ci, "Watch for someone peeking, then tap that spot!", cx(), 134, 19, Color("#667"))
