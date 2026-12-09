extends RefCounted
## Arcade sports, including the lane, rink, and track shared with multiplayer.

const Art = preload("res://scripts/draw/art.gd")
const Buildings = preload("res://scripts/draw/buildings.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"bowl":
			return Bowl.new()
		"hoops":
			return Hoops.new()
		"goal":
			return Goal.new()
		"hockey":
			return Hockey.new()
		"kart":
			return Kart.new()
	return null


# --- Bowling ---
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
		how = "The ball slides from side to side. Tap once to stop it, then tap again when the arrow points where you want to roll!\nYou get 5 turns with 2 balls each. Knock all ten pins down for a bonus."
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
						Snd.sfx("win")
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


# --- Basketball ---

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
		how = "The arrow slides up and down the power bar. Tap when it is in the green part to score!\nThe farther the hoop, the more power you need."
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
		var h = hoop()
		# pole, board and rim
		Art.rr(ci, h.x + 44, h.y - 60, 10, 300, 4, Color("#8a8aa0"))
		Art.rr(ci, h.x + 30, h.y - 84, 14, 96, 4, Color.WHITE)
		Art.rr(ci, h.x + 30, h.y - 50, 14, 34, 2, Color("#ff6b6b"))
		for i in 5:
			var nx = h.x - 26.0 + i * 13.0
			Art.line(ci, nx, h.y, h.x + (nx - h.x) * 0.6, h.y + 40, Color(1, 1, 1, 0.9), 2)
		Art.line(ci, h.x - 18, h.y + 20, h.x + 18, h.y + 20, Color(1, 1, 1, 0.9), 2)
		Art.rr(ci, h.x - 30, h.y - 4, 62, 8, 4, Color("#ff8a3d"))
		# the player
		Characters.draw_char(ci, G.me(), Art.xf(cx() - 270, 474, 0.9), {})
		Art.reset_transform(ci)
		var b = start() if k < 0.0 else ball_pos()
		Art.circ(ci, b.x, b.y, 19, Color("#e8762c"))
		ci.draw_arc(b, 19.0, 0.0, TAU, 24, Color("#8a4416"), 2.0, true)
		ci.draw_line(b + Vector2(-19, 0), b + Vector2(19, 0), Color("#8a4416"), 2.0, true)
		ci.draw_arc(b + Vector2(0, -24), 26.0, 0.9, PI - 0.9, 10, Color("#8a4416"), 2.0, true)
		# the power bar
		var bx = max(24.0, cx() - 372.0)
		Art.rr(ci, bx - 6, 134, 46, 322, 14, Color.WHITE)
		Art.rr(ci, bx, 140, 34, 310, 10, Color("#e3e6ee"))
		var gy = 450.0 - (g + gw * 0.5) * 310.0
		Art.rr(ci, bx, gy, 34, gw * 310.0, 6, Color("#6bcb77"))
		var my = 450.0 - m * 310.0
		Art.polyf(ci, [bx + 62.0, my - 13.0, bx + 62.0, my + 13.0, bx + 36.0, my], Color("#ff6b6b"))
		Art.txt(ci, "Tap when the arrow is in the green!", cx() + 40, 100, 21, Color("#667"))


# --- Soccer Kicks ---

class Goal extends Games.Game:
	const GW := 230.0      # half the goal's width
	const TOP := 124.0
	const GROUND := 292.0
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
				bad(target.x, target.y - 30, "Saved!")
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
		if landed and not wide:
			_ball(ci, target, 13)
		Characters.draw_char(ci, keeper, Art.xf(cx() + kx, GROUND + 2.0, 0.72), {"walk": t * 9.0})
		Art.reset_transform(ci)
		Art.ell(ci, cx(), 474, 34, 9, Color(1, 1, 1, 0.5))
		if flying:
			var s = Vector2(cx(), 460)
			var p = s.lerp(target, k) - Vector2(0, sin(k * PI) * 46.0)
			_ball(ci, p, lerp(24.0, 13.0, k))
		elif landed and wide:
			_ball(ci, target, 13)
		elif k < 0.0:
			_ball(ci, Vector2(cx(), 460), 24)
			Art.txt(ci, "Tap where to kick!", cx(), 512, 20, Color.WHITE)

	func _ball(ci: CanvasItem, p: Vector2, r: float) -> void:
		Art.circ(ci, p.x, p.y, r, Color.WHITE)
		Art.circ(ci, p.x, p.y, r * 0.36, Color("#333344"))
		for i in 5:
			var a = TAU * i / 5.0 + p.x * 0.02
			Art.circ(ci, p.x + cos(a) * r * 0.78, p.y + sin(a) * r * 0.78, r * 0.2, Color("#333344"))
		ci.draw_arc(p, r, 0.0, TAU, 24, Color("#333344"), 1.5, true)


# --- Air Hockey ---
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


# --- Mini Racers ---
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
		_draw_oval(ci, o.x, o.y, RX + HWID + 8, RY + HWID + 8, Color("#e8f0e0"))
		_draw_oval(ci, o.x, o.y, RX + HWID, RY + HWID, Color("#5a6072"))
		_draw_oval(ci, o.x, o.y, RX - HWID, RY - HWID, Color("#e8f0e0"))
		_draw_oval(ci, o.x, o.y, RX - HWID - 8, RY - HWID - 8, Color("#79c56c"))
		for i in 40:
			var a = TAU * i / 40.0
			var p = o + Vector2(cos(a) * RX, sin(a) * RY)
			Art.circ(ci, p.x, p.y, 2.5, Color(1, 1, 1, 0.55))
		# the start line
		for i in 8:
			for j in 2:
				ci.draw_rect(Rect2(o.x - 6.0 + j * 6.0, o.y + RY - HWID + i * (HWID * 2 / 8.0), 6, HWID * 2 / 8.0), Color.WHITE if (i + j) % 2 == 0 else Color("#333344"))
		Buildings.tree(ci, o.x - 80, o.y + 40, 0.7)
		Buildings.tree(ci, o.x + 70, o.y + 30, 0.6)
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
		Art.reset_transform(ci)

	## A filled oval with enough corners to look round when it is big.
	static func _draw_oval(ci: CanvasItem, x: float, y: float, rx: float, ry: float, col: Color) -> void:
		var pts = PackedVector2Array()
		for i in 72:
			var a = TAU * i / 72.0
			pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
		ci.draw_colored_polygon(pts, col)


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
				Snd.sfx("win")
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
		if finger != null and place == 0:
			ci.draw_arc(o + finger, 16.0, 0.0, TAU, 24, Color(1, 1, 1, 0.7), 3.0, true)
		if t < 1.4:
			Art.txt(ci, "Ready..." if t < 0.9 else "GO!", cx(), o.y - 20, 54, Color.WHITE)
		Art.txt(ci, "Lap %d of %d" % [Track.lap_of(car), Track.LAPS], cx(), 92, 24, Color.WHITE)
		if not Track.on_road(car.p) and place == 0 and t > 2.0:
			Art.txt(ci, "Back to the road!", cx(), o.y + 60, 22, Color.WHITE)
		elif finger == null and place == 0 and t > 1.4 and car.prog < 0.5:
			Art.txt(ci, "Touch the road ahead of your car", cx(), o.y + 60, 18, Color.WHITE)
