extends RefCounted
## More play-together games: Bowling, Air Hockey, Penalty Kicks and Mini Racers.
## Same rules as party_games.gd: the host's copy is the referee and sends the whole
## situation (`s`) to everyone; friends only send what they did, and everything that
## arrives from another player is checked before it is used.
## The lane, the hockey table and the race track are the arcade's own (games_arcade.gd).

const Art = preload("res://scripts/draw/art.gd")
const PartyGames = preload("res://scripts/online/party_games.gd")
const Sports = preload("res://scripts/minigames/games_arcade.gd")


static func make(id: String):
	match id:
		"p_bowl":
			return PBowl.new()
		"p_hockey":
			return PHockey.new()
		"p_goal":
			return PGoal.new()
		"p_kart":
			return PKart.new()
	return null


class Check:
	static func num(v) -> bool:
		return (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and is_finite(v)

	## True if `a` is a list of exactly n ordinary numbers.
	static func nums(a, n: int) -> bool:
		if typeof(a) != TYPE_ARRAY or a.size() != n:
			return false
		for v in a:
			if not num(v):
				return false
		return true


## A game for up to four players where one of them wins (win = their number, or 9 for a draw).
class NGame extends PartyGames.PGame:
	const N_COLS := ["#ff6b6b", "#4d96ff", "#ffd93d", "#9b5de5"]

	func result_n(win: int) -> void:
		if win == 9:
			done_in(1.8, "It's a draw!", 2)
		elif win == idx(me):
			done_in(1.8, "You win! 🎉", 3)
		elif win >= 0 and win < players.size():
			done_in(1.8, "%s wins!" % Party.name_of(players[win]), 1)

	func label(i: int) -> String:
		return "You" if players[i] == me else Party.name_of(players[i])

	## Everyone's name and points in a row across the top.
	func score_row(ci: CanvasItem, pts: Array, turn: int, fmt := "%s  %d") -> void:
		var n = players.size()
		var w = min(170.0, (vw - 40.0) / n)
		for i in n:
			var x = cx() + (i - (n - 1) * 0.5) * w
			Art.rr(ci, x - w * 0.5 + 4, 78, w - 8, 44, 14, Color("#fff3b0") if i == turn else Color(1, 1, 1, 0.85))
			Art.circ(ci, x - w * 0.5 + 22, 100, 8, Color(N_COLS[i]))
			Art.txt(ci, fmt % [label(i).left(9), pts[i]], x + 8, 100, 18, Color("#444455"))


# ---------------------------------------------------------------- bowling
# Players take turns: 3 turns of 2 balls each. The bowler's copy picks where and which way
# to roll and tells the host; every copy then rolls the same ball, and the host's result counts.

class PBowl extends NGame:
	const FRAMES := 3
	var lane := Sports.Lane.new()
	var phase := "pos"     # this player's own aiming: pos | aim | sent
	var pt := 0.0
	var by := 0.0
	var ang := 0.0
	var seen_roll := 0
	var settle := -1.0     # host: a short pause after the pins stop, before the next turn
	var last_sc := []

	func _init() -> void:
		super()
		title = "Bowling"
		fun = 30

	func setup() -> void:
		var sc = []
		for p in players:
			sc.append(0)
		s = {"turn": 0, "frame": 1, "ball": 0, "pins": [1, 1, 1, 1, 1, 1, 1, 1, 1, 1], "sc": sc, "roll": [0, 0.0, 0.0], "busy": 0, "win": -1}

	func valid(st: Dictionary) -> bool:
		return ints([st.get("turn")], 1, 0, 3) and ints([st.get("frame")], 1, 1, FRAMES + 1) and ints([st.get("ball")], 1, 0, 1) \
			and ints(st.get("pins"), 10, 0, 1) and ints(st.get("sc"), players.size(), 0, 999) \
			and Check.nums(st.get("roll"), 3) and typeof(st.roll[0]) == TYPE_INT and abs(st.roll[1]) <= 90.0 and abs(st.roll[2]) <= 0.4 \
			and ints([st.get("busy")], 1, 0, 1) and ints([st.get("win")], 1, -1, 9) and st.turn < players.size()

	func my_go() -> bool:
		return not s.is_empty() and s.win == -1 and s.busy == 0 and s.turn == idx(me) and not lane.rolling

	func on_input(from: int, a: Dictionary) -> void:
		if s.win != -1 or s.busy == 1 or idx(from) != s.turn or settle >= 0.0:
			return
		var y = a.get("y")
		var an = a.get("a")
		if not Check.num(y) or not Check.num(an) or abs(y) > 90.0 or abs(an) > 0.4:
			return
		s.roll = [s.roll[0] + 1, float(y), float(an)]
		s.busy = 1
		push()
		changed()

	func changed() -> void:
		if s.busy == 1 and s.roll[0] != seen_roll:
			seen_roll = s.roll[0]
			lane.rack(s.pins)
			lane.start(s.roll[1], s.roll[2])
			Snd.sfx("pop")
		elif s.busy == 0 and not lane.rolling:
			_sync()
		if s.win != -1:
			result_n(s.win)

	## Puts the pins the way the host says they are, and shows what the last ball scored.
	func _sync() -> void:
		lane.rack(s.pins)
		if last_sc.size() == s.sc.size():
			for i in s.sc.size():
				if s.sc[i] > last_sc[i]:
					pop(cx() + 180, 170, "+%d for %s" % [s.sc[i] - last_sc[i], label(i)], Color("#ffd93d"))
					Snd.sfx("good")
		last_sc = s.sc.duplicate()
		phase = "pos"
		pt = 0.0

	func update(dt: float) -> void:
		tick(dt)
		if s.is_empty():
			return
		pt += dt
		if my_go():
			if phase == "pos":
				by = sin(pt * 2.2) * 82.0
				lane.ball = Vector2(40, by)
			elif phase == "aim":
				ang = sin(pt * 3.0) * 0.26
		if lane.step(dt):
			if host:
				settle = 0.9
			elif s.busy == 0:
				_sync()
		if host and settle >= 0.0:
			settle -= dt
			if settle < 0.0:
				_resolve()

	## Host: the ball has stopped. Count the pins and move on to the next ball or player.
	func _resolve() -> void:
		var st = lane.standing()
		var got = s.pins.count(1) - st.count(1)
		var left = st.count(1)
		s.sc[s.turn] += got + ((5 if s.ball == 0 else 2) if left == 0 else 0)
		if left == 0 or s.ball == 1:
			s.ball = 0
			s.pins = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
			s.turn += 1
			if s.turn >= players.size():
				s.turn = 0
				s.frame += 1
				if s.frame > FRAMES:
					var best = s.sc.max()
					s.win = 9 if s.sc.count(best) > 1 else s.sc.find(best)
		else:
			s.ball = 1
			s.pins = st
		s.busy = 0
		push()
		changed()

	func down(_x: float, y: float) -> void:
		if y < 130.0 or not my_go():
			return
		if phase == "pos":
			phase = "aim"
			pt = 0.0
			Snd.sfx("tap")
		elif phase == "aim":
			phase = "sent"
			act({"y": by, "a": ang})

	## Test helper: plays this player's turn.
	func bot() -> void:
		if my_go() and phase != "sent":
			phase = "sent"
			act({"y": randf_range(-20.0, 20.0), "a": randf_range(-0.04, 0.04)})

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#2b2440"))
		if s.is_empty():
			banner(ci, "Getting ready...", Color.WHITE)
			return
		var ox = cx() - 320.0
		lane.draw(ci, ox, 320.0)
		if my_go() and phase != "sent":
			lane.draw_aim(ci, ox, 320.0, by, ang, phase == "aim")
		score_row(ci, s.sc, s.turn if s.win == -1 else -1)
		var msg = ""
		if s.win == -1 and s.turn < players.size():
			if my_go():
				msg = {"pos": "Your turn! Tap to stop the ball", "aim": "Tap to roll!", "sent": ""}[phase]
			elif s.turn != idx(me):
				msg = "%s is bowling..." % Party.name_of(players[s.turn])
		Art.txt(ci, msg, cx(), 152, 22, Color("#ffd93d"))
		Art.txt(ci, "Turn %d of %d   ·   Ball %d" % [min(s.frame, FRAMES), FRAMES, s.ball + 1], cx(), 486, 19, Color(1, 1, 1, 0.7))
		end_banner(ci)


# -------------------------------------------------------------- air hockey
# Two players. The host's copy moves the puck and tells the friend where it is ten times
# a second; in between, the friend's copy keeps the puck sliding the way it was going.

class PHockey extends PartyGames.PGame:
	const WIN_AT := 5
	const SEND := 0.1
	var rink := Sports.Rink.new()
	var finger := Vector2(-1, -1)
	var their := Vector2(550, 170)   # host: where the friend's finger is
	var send_t := 0.0
	var sent := Vector2(-1, -1)
	var pause := 1.0
	var serve_to := 0
	var goal_t := 0.0
	var bot_on := false

	func _init() -> void:
		super()
		title = "Air Hockey"
		fun = 30

	func setup() -> void:
		s = {"pk": [320.0, 170.0, 0.0, 0.0], "pads": [[90.0, 170.0], [550.0, 170.0]], "sc": [0, 0], "t": 90.0, "win": -1}

	func valid(st: Dictionary) -> bool:
		if not Check.nums(st.get("pk"), 4) or typeof(st.get("pads")) != TYPE_ARRAY or st.pads.size() != 2:
			return false
		return Check.nums(st.pads[0], 2) and Check.nums(st.pads[1], 2) and ints(st.get("sc"), 2, 0, 99) \
			and Check.num(st.get("t")) and ints([st.get("win")], 1, -1, 2)

	func org() -> Vector2:
		return Vector2(cx() - Sports.Rink.W * 0.5, 150.0)

	func side() -> int:
		return clamp(idx(me), 0, 1)

	func on_input(from: int, a: Dictionary) -> void:
		var i = idx(from)
		if i < 0 or i > 1 or not Check.num(a.get("x")) or not Check.num(a.get("y")):
			return
		if from == me:
			return
		their = rink.clamp_pad(i, Vector2(a.x, a.y))

	func changed() -> void:
		# a friend's copy: follow the host's puck and the other pad
		var k = Vector2(s.pk[0], s.pk[1])
		rink.puck = k if rink.puck.distance_to(k) > 90.0 else rink.puck.lerp(k, 0.6)
		rink.pv = Vector2(s.pk[2], s.pk[3])
		their = Vector2(s.pads[1 - side()][0], s.pads[1 - side()][1])
		if s.win != -1:
			result_for(s.win)

	func update(dt: float) -> void:
		tick(dt)
		if s.is_empty() or players.size() < 2:
			return
		goal_t = max(0.0, goal_t - dt)
		var my = side()
		if finger.x < 0.0:
			finger = rink.pads[my]
		if bot_on:
			_bot_move(dt)
		rink.move_pad(my, finger, dt)
		if not host:
			rink.solid = false
			rink.pads[1 - my] = rink.pads[1 - my].lerp(their, min(1.0, dt * 14.0))
			if s.win == -1:
				rink.step(dt)
			send_t -= dt
			if send_t <= 0.0 and rink.pads[my].distance_to(sent) > 1.0:
				send_t = SEND
				sent = rink.pads[my]
				Party.send_input({"x": sent.x, "y": sent.y})
			return
		rink.move_pad(1 - my, their, dt)
		if s.win == -1:
			s.t -= dt
			if pause > 0.0:
				pause -= dt
				if pause <= 0.0:
					rink.serve(serve_to)
			else:
				var r = rink.step(dt)
				if r >= 0:
					s.sc[1 - r] += 1
					serve_to = r
					pause = 1.0
					goal_t = 1.0
					rink.puck = Vector2(Sports.Rink.W * 0.5, Sports.Rink.H * 0.5)
					rink.pv = Vector2.ZERO
					Snd.sfx("good")
					send_t = 0.0
			if s.sc.max() >= WIN_AT or s.t <= 0.0:
				s.win = 2 if s.sc[0] == s.sc[1] else (0 if s.sc[0] > s.sc[1] else 1)
				send_t = 0.0
		send_t -= dt
		if send_t <= 0.0:
			send_t = SEND
			s.pk = [rink.puck.x, rink.puck.y, rink.pv.x, rink.pv.y]
			s.pads = [[rink.pads[0].x, rink.pads[0].y], [rink.pads[1].x, rink.pads[1].y]]
			push()
			if s.win != -1:
				result_for(s.win)

	func down(x: float, y: float) -> void:
		if y > 80.0:
			finger = Vector2(x, y) - org()

	func move(x: float, y: float) -> void:
		finger = Vector2(x, y) - org()

	## Test helper: chase the puck when it is on my side, otherwise guard the goal.
	## The host's test player attacks; the friend's only guards its goal, slowly.
	func bot() -> void:
		bot_on = true

	func _bot_move(dt: float) -> void:
		var my = side()
		var home_x = 90.0 if my == 0 else 550.0
		var mine = (rink.puck.x < 320.0) == (my == 0)
		var want = Vector2(home_x, rink.puck.y)
		if mine and host:
			want = rink.puck + Vector2(-26.0 if my == 0 else 26.0, 0.0)
		finger = rink.pads[my].move_toward(want, (520.0 if host else 70.0) * dt)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#20263f"))
		if s.is_empty() or players.size() < 2:
			banner(ci, "Getting ready...", Color.WHITE)
			return
		rink.draw(ci, org(), ["#ff6b6b", "#4d96ff"])
		var my = side()
		for i in 2:
			var x = cx() + (-1.0 if i == 0 else 1.0) * 190.0
			Art.txt(ci, "%s  %d" % ["You" if i == my else Party.name_of(players[i]), s.sc[i]], x, 104, 24, P_COLS[i].lightened(0.3))
		Art.txt(ci, "%d" % int(ceil(max(0.0, s.t))), cx(), 104, 22, Color(1, 1, 1, 0.7))
		Art.txt(ci, "Your pad is the %s one. First to %d wins!" % ["red" if my == 0 else "blue", WIN_AT], cx(), 526, 16, Color(1, 1, 1, 0.6))
		if goal_t > 0.0:
			Art.txt(ci, "GOAL!", cx(), 320, 60, Color("#ffd93d"))
		end_banner(ci)


# ----------------------------------------------------------- penalty kicks
# Two players take turns to kick and to keep goal. Both pick a side in secret:
# if the keeper picked the same side as the kicker, it is a save.

class PGoal extends PartyGames.PGame:
	const ROUNDS := 6
	const SIDES := ["Left", "Middle", "Right"]
	var picks := [-1, -1]  # host only: what each player chose, kept secret until both have
	var show_t := 0.0
	var mine := -1
	var anim := 0.0

	func _init() -> void:
		super()
		title = "Penalty Kicks"
		fun = 30

	func setup() -> void:
		s = {"round": 1, "goals": [0, 0], "picked": [0, 0], "k": -1, "g": -1, "ph": "pick", "win": -1}

	func valid(st: Dictionary) -> bool:
		return ints([st.get("round")], 1, 1, ROUNDS) and ints(st.get("goals"), 2, 0, 9) and ints(st.get("picked"), 2, 0, 1) \
			and ints([st.get("k"), st.get("g")], 2, -1, 2) and st.get("ph") in ["pick", "show"] and ints([st.get("win")], 1, -1, 2)

	func kicker() -> int:
		return (s.round - 1) % 2

	func on_input(from: int, a: Dictionary) -> void:
		var z = a.get("z")
		var i = idx(from)
		if i < 0 or i > 1 or s.ph != "pick" or s.picked[i] == 1 or typeof(z) != TYPE_INT or z < 0 or z > 2:
			return
		picks[i] = z
		s.picked[i] = 1
		if s.picked[0] == 1 and s.picked[1] == 1:
			s.k = picks[kicker()]
			s.g = picks[1 - kicker()]
			if s.k != s.g:
				s.goals[kicker()] += 1
			s.ph = "show"
			show_t = 2.6
		push()
		changed()

	func update(dt: float) -> void:
		tick(dt)
		anim += dt
		if host and not s.is_empty() and s.ph == "show" and s.win == -1:
			show_t -= dt
			if show_t <= 0.0:
				if s.round >= ROUNDS:
					s.win = 2 if s.goals[0] == s.goals[1] else (0 if s.goals[0] > s.goals[1] else 1)
				else:
					s.round += 1
					s.picked = [0, 0]
					s.k = -1
					s.g = -1
					s.ph = "pick"
					picks = [-1, -1]
				push()
				changed()

	func changed() -> void:
		if s.ph == "pick":
			if s.picked[idx(me)] == 0:
				mine = -1
		else:
			anim = 0.0
			Snd.sfx("good" if (s.k != s.g) == (kicker() == idx(me)) else "bad")
		if s.win != -1:
			result_for(s.win)

	func _btn(i: int) -> Dictionary:
		return {"x": cx() - 185.0 + i * 130.0, "y": 404.0, "w": 110.0, "h": 96.0}

	func zone_x(z: int) -> float:
		return cx() + (z - 1) * 110.0

	func down(x: float, y: float) -> void:
		if s.is_empty() or s.ph != "pick" or s.win != -1 or s.picked[idx(me)] == 1:
			return
		for i in 3:
			if Art.hit(_btn(i), x, y):
				mine = i
				Snd.sfx("tap")
				act({"z": i})

	func bot() -> void:
		if s.ph == "pick" and s.picked[idx(me)] == 0:
			act({"z": (s.round / 2 + idx(me) * s.round) % 3})

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#9fd8ff"))
		ci.draw_rect(Rect2(-200, 300, vw + 400, 2000), Color("#6fc26a"))
		if s.is_empty() or players.size() < 2:
			banner(ci, "Getting ready...")
			return
		var my_i = idx(me)
		var kick = kicker()
		# the goal, in three parts
		Art.rr(ci, cx() - 174, 122, 348, 184, 6, Color(1, 1, 1, 0.3))
		for i in range(1, 12):
			ci.draw_rect(Rect2(cx() - 165.0 + i * 27.5, 130, 1.5, 176), Color(1, 1, 1, 0.5))
		Art.rr(ci, cx() - 174, 122, 348, 9, 4, Color.WHITE)
		Art.rr(ci, cx() - 174, 122, 9, 184, 4, Color.WHITE)
		Art.rr(ci, cx() + 165, 122, 9, 184, 4, Color.WHITE)
		var keeper = Party.char_of(players[1 - kick])
		if s.ph == "show":
			var k = clamp(anim / 0.35, 0.0, 1.0)
			Art.draw_char(ci, keeper, Art.xf(lerp(cx(), zone_x(s.g), k), 306, 0.66), {})
			ci.draw_set_transform_matrix(Transform2D())
			var bp = Vector2(cx(), 372).lerp(Vector2(zone_x(s.k), 214), k)
			Art.circ(ci, bp.x, bp.y, lerp(20.0, 13.0, k), Color.WHITE)
			Art.circ(ci, bp.x, bp.y, lerp(7.0, 4.5, k), Color("#333344"))
			var is_goal = s.k != s.g
			var msg = ""
			if is_goal:
				msg = "GOAL! You scored!" if kick == my_i else "GOAL for %s!" % Party.name_of(players[kick])
			else:
				msg = "You saved it!" if kick != my_i else "%s saved it!" % Party.name_of(players[1 - kick])
			banner(ci, msg, Color("#2f7a3a") if is_goal == (kick == my_i) else Color("#444455"))
		else:
			Art.draw_char(ci, keeper, Art.xf(cx(), 306, 0.66), {})
			ci.draw_set_transform_matrix(Transform2D())
			Art.circ(ci, cx(), 372, 20, Color.WHITE)
			Art.circ(ci, cx(), 372, 7, Color("#333344"))
			if s.picked[my_i] == 1:
				banner(ci, "Waiting for %s..." % Party.name_of(players[1 - my_i]))
			else:
				banner(ci, "Kick %d of %d. You kick! Pick a side." % [s.round, ROUNDS] if kick == my_i else "Kick %d of %d. You are the keeper! Where will you jump?" % [s.round, ROUNDS])
				for i in 3:
					var b = _btn(i)
					Art.button(ci, b, Color.WHITE)
					# an arrow pointing left, up or right
					var m = Vector2(b.x + b.w * 0.5, b.y + 36)
					var d = [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][i]
					var sd = Vector2(-d.y, d.x)
					Art.line(ci, m.x - d.x * 18.0, m.y - d.y * 18.0, m.x + d.x * 8.0, m.y + d.y * 8.0, Color("#4d96ff"), 8)
					Art.polyf(ci, [m.x + d.x * 22.0, m.y + d.y * 22.0, m.x + d.x * 4.0 + sd.x * 14.0, m.y + d.y * 4.0 + sd.y * 14.0, m.x + d.x * 4.0 - sd.x * 14.0, m.y + d.y * 4.0 - sd.y * 14.0], Color("#4d96ff"))
					Art.txt(ci, SIDES[i], b.x + b.w * 0.5, b.y + 76, 16, Color("#444455"))
		for i in 2:
			var x = cx() + (-1.0 if i == 0 else 1.0) * min(300.0, vw * 0.5 - 62.0)
			Art.rr(ci, x - 56, 330, 112, 62, 16, Color(1, 1, 1, 0.85))
			Art.txt(ci, "You" if i == my_i else Party.name_of(players[i]).left(9), x, 348, 17, Color("#444455"))
			Art.txt(ci, "⚽ %d" % s.goals[i], x, 374, 20, P_COLS[i])
		end_banner(ci)


# ------------------------------------------------------------- mini racers
# Up to four cars. Every player drives their own car on their own copy and says where
# it is eight times a second; the host passes that on and decides who crossed the line first.

class PKart extends NGame:
	const SEND := 0.125
	var car := {}
	var finger = null
	var shown := []        # where the other cars are drawn (they glide towards the latest news)
	var send_t := 0.0
	var end_at := -1.0
	var bot_on := false

	func _init() -> void:
		super()
		title = "Mini Racers"
		fun = 30

	func init() -> void:
		super()
		car = Sports.Track.new_car(max(0, idx(Net.my_id())))

	func setup() -> void:
		var cars = []
		for i in players.size():
			var c = Sports.Track.new_car(i)
			cars.append([c.p.x, c.p.y, c.a, 0.0])
		s = {"cars": cars, "fin": [], "t": -3.0, "win": -1}

	func valid(st: Dictionary) -> bool:
		if typeof(st.get("cars")) != TYPE_ARRAY or st.cars.size() != players.size() or typeof(st.get("fin")) != TYPE_ARRAY or st.fin.size() > 4:
			return false
		for c in st.cars:
			if not Check.nums(c, 4):
				return false
		return ints(st.fin, st.fin.size(), 0, 3) and Check.num(st.get("t")) and ints([st.get("win")], 1, -1, 9)

	func org() -> Vector2:
		return Vector2(cx(), 332.0)

	func on_input(from: int, a: Dictionary) -> void:
		var i = idx(from)
		var c = a.get("c")
		if i < 0 or s.win != -1 or not Check.nums(c, 4) or abs(c[0]) > 400.0 or abs(c[1]) > 300.0 or s.fin.has(i):
			return
		s.cars[i] = [float(c[0]), float(c[1]), float(c[2]), float(c[3])]
		if s.t > 3.0 and c[3] >= Sports.Track.LAPS * TAU:
			s.fin.append(i)
			if s.fin.size() == 1:
				end_at = s.t + 12.0

	func changed() -> void:
		if s.win != -1:
			result_n(s.win)

	func update(dt: float) -> void:
		tick(dt)
		if s.is_empty():
			return
		var my = idx(me)
		var going = s.t >= 0.0 and s.win == -1 and not s.fin.has(my)
		if bot_on and going:
			# test helper: aim at a point a little way ahead along the middle of the road
			var th = Sports.Track.th_of(car.p) + 0.5
			finger = Vector2(cos(th) * Sports.Track.RX, sin(th) * Sports.Track.RY)
		Sports.Track.drive(car, finger if going else null, dt)
		var mine = [car.p.x, car.p.y, car.a, car.prog]
		# the other cars glide towards where they were last heard of
		while shown.size() < s.cars.size():
			shown.append(Vector2(s.cars[shown.size()][0], s.cars[shown.size()][1]))
		for i in s.cars.size():
			shown[i] = shown[i].lerp(Vector2(s.cars[i][0], s.cars[i][1]), min(1.0, dt * 12.0))
		send_t -= dt
		if host:
			s.t += dt
			if my >= 0:
				on_input(me, {"c": mine})
			if s.win == -1 and (s.fin.size() >= players.size() or (end_at > 0.0 and s.t > end_at) or s.t > 100.0):
				s.win = s.fin[0] if not s.fin.is_empty() else 9
				send_t = 0.0
			if send_t <= 0.0:
				send_t = SEND
				push()
				if s.win != -1:
					changed()
		else:
			s.t += dt   # keeps the countdown smooth between the host's messages
			if send_t <= 0.0 and going:
				send_t = SEND
				Party.send_input({"c": mine})

	func down(x: float, y: float) -> void:
		if y > 80.0:
			finger = Vector2(x, y) - org()

	func move(x: float, y: float) -> void:
		finger = Vector2(x, y) - org()

	func up() -> void:
		finger = null

	func bot() -> void:
		bot_on = true

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#79c56c"))
		if s.is_empty():
			banner(ci, "Getting ready...")
			return
		var o = org()
		var my = idx(me)
		Sports.Track.draw_track(ci, o)
		for i in min(shown.size(), s.cars.size()):
			if i != my:
				Sports.Track.draw_car(ci, o, shown[i], s.cars[i][2], Color(N_COLS[i]))
		if my >= 0:
			Sports.Track.draw_car(ci, o, car.p, car.a, Color(N_COLS[my]), true)
		if finger != null and s.t >= 0.0:
			ci.draw_arc(o + finger, 16.0, 0.0, TAU, 24, Color(1, 1, 1, 0.7), 3.0, true)
		var laps = []
		for i in s.cars.size():
			laps.append(Sports.Track.LAPS if s.fin.has(i) else clamp(int(floor(s.cars[i][3] / TAU)) + 1, 1, Sports.Track.LAPS))
		score_row(ci, laps, my, "%s  lap %d")
		if s.t < 0.0:
			Art.txt(ci, str(int(ceil(-s.t))), cx(), o.y - 24, 80, Color.WHITE)
			Art.txt(ci, "Touch the road ahead of your car", cx(), o.y + 52, 18, Color.WHITE)
			Art.txt(ci, "First to finish %d laps wins!" % Sports.Track.LAPS, cx(), o.y + 76, 16, Color.WHITE)
		elif s.t < 1.0:
			Art.txt(ci, "GO!", cx(), o.y - 24, 80, Color.WHITE)
		elif s.fin.has(my) and s.win == -1:
			Art.txt(ci, "You finished!", cx(), o.y + 52, 22, Color.WHITE)
		end_banner(ci)
