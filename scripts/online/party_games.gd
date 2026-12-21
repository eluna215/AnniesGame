extends RefCounted
## The play-together mini games: Tic Tac Toe, Four in a Row, Rock Paper Scissors and
## Hide and Seek. They only work with friends in the same game (see party.gd).
##
## Each game keeps its whole situation in one dictionary, `s`. The host's copy changes it
## and sends it to everyone; the other players send only what they tapped (act()).
## Anything that arrives from another player is checked by valid() before it is used.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	if Party.GAMES.get(id, {}).get("work", false):
		return load("res://scripts/online/party_work.gd").new(id)
	if Party.GAMES.get(id, {}).get("shared", false):
		return load("res://scripts/online/party_shared.gd").new(id)
	# the sports games live in party_sports.gd (loaded here, when first needed)
	var extra = load("res://scripts/online/party_sports.gd").make(id)
	if extra != null:
		return extra
	match id:
		"p_c4":
			return Four.new()
		"p_rps":
			return RPS.new()
		"p_hide":
			return Seek.new()
	return TTT.new()


class PGame extends Games.Game:
	const P_COLS := [Color("#ff6b6b"), Color("#4d96ff")]
	var me := 0
	var host := false
	var host_id := 0
	var players := []
	var s := {}
	var end_text := ""
	var end_t := -1.0

	func _init() -> void:
		job = false
		no_timer = true
		fun = 25
		pay = 4.0
		max_pay = 40

	func init() -> void:
		me = Net.my_id()
		players = Party.sess.get("players", [me]).duplicate()
		host_id = Party.sess.get("host", me)
		host = host_id == me
		Party.game = self
		if host:
			setup()
			push()

	## True if `a` is a list of exactly n whole numbers between lo and hi.
	static func ints(a, n: int, lo: int, hi: int) -> bool:
		if typeof(a) != TYPE_ARRAY or a.size() != n:
			return false
		for v in a:
			if typeof(v) != TYPE_INT or v < lo or v > hi:
				return false
		return true

	func setup() -> void:
		pass
	func valid(_st: Dictionary) -> bool:
		return true
	func changed() -> void:
		pass
	func drop(_start: Vector2, at: Vector2) -> void:
		down(at.x, at.y)
	func guide(_ci: CanvasItem, _start: Vector2, _at: Vector2) -> void:
		pass
	func on_input(_from: int, _a: Dictionary) -> void:
		pass
	func on_event(_e: Dictionary) -> void:
		pass

	func push() -> void:
		if host:
			Party.send_state(s)

	## What this player tapped. The host handles its own taps straight away.
	func act(a: Dictionary) -> void:
		if host:
			on_input(me, a)
		else:
			Party.send_input(a)

	func on_state(st: Dictionary) -> void:
		if not host and valid(st):
			s = st
			changed()

	func on_left(id: int) -> void:
		players.erase(id)
		done_in(0.6, "Your friend left the game.", 1)

	## Ends the game after a short pause, so everyone sees the last move.
	func done_in(delay: float, text: String, points: int) -> void:
		if end_t < 0.0 and not over:
			end_text = text
			score = points
			end_t = delay

	func tick(dt: float) -> void:
		if end_t >= 0.0:
			end_t -= dt
			if end_t < 0.0:
				over = true

	func update(dt: float) -> void:
		tick(dt)

	func idx(id: int) -> int:
		return players.find(id)

	func my_turn() -> bool:
		return s.get("win", 0) == -1 and s.get("turn", -1) == idx(me)

	func banner(ci: CanvasItem, text: String, col := Color("#444455")) -> void:
		Art.txt(ci, text, cx(), 90, 22, col)

	func end_banner(ci: CanvasItem) -> void:
		if end_t >= 0.0 and end_text != "":
			var w = Art.txt_w(end_text, 30) + 60.0
			Art.rr(ci, cx() - w * 0.5, 236, w, 64, 24, Color(0.24, 0.24, 0.36, 0.92))
			Art.txt(ci, end_text, cx(), 268, 30, Color.WHITE)

	func result_for(win: int) -> void:
		if win == 2:
			done_in(1.8, "It's a draw!", 2)
		elif win == idx(me):
			done_in(1.8, "You win! 🎉", 3)
		elif win >= 0 and win < players.size():
			done_in(1.8, "%s wins!" % Party.name_of(players[win]), 1)


# ------------------------------------------------------------ tic tac toe

class Board extends PGame:
	var moves := []
	var pawns := [Vector2(-368,404),Vector2(368,404)]
	var walking := [0.0,0.0]
	var last_board := []
	var wide := false


	func cell_at(c: int) -> Vector2:
		if wide: return Vector2(cx()+(c%7-3)*56,152+floori(c/7.0)*56)
		return Vector2(cx()+(c%3-1)*100,178+floori(c/3.0)*100)


	func changed() -> void:
		if not G.reduced_motion():
			for c in s.b.size():
				if s.b[c] != 0 and (last_board.is_empty() or last_board[c] == 0):
					moves.append({"c":c, "player":s.b[c]-1, "age":0.0})
		last_board = s.b.duplicate()
		Snd.sfx("pop")
		if s.win != -1: result_for(s.win)


	func update(dt: float) -> void:
		super(dt)
		if s.is_empty(): return
		for move in moves: move.age += dt
		while not moves.is_empty() and moves[0].age >= 0.53: moves.pop_front()
		for i in 2:
			var side := 2*i-1
			var goal := Vector2(side*(308 if i == s.turn else 368),385)
			for m in moves:
				if m.player == i:
					goal = Vector2(side*(256 if wide else 212),310 if wide else clampf(cell_at(m.c).y+61,256,432))
			var old: Vector2 = pawns[i]
			pawns[i] = old.move_toward(goal,715*dt)
			walking[i] = 0 if pawns[i] == old else walking[i]+old.distance_to(pawns[i])*0.05


	func in_flight(c: int) -> bool:
		for m in moves:
			if m.c == c: return true
		return false


	func piece(ci: CanvasItem,i: int,p: Vector2,r: float) -> void:
		if wide:
			var shade := P_COLS[0] if i == 0 else Color("#ffd93d")
			Art.circ(ci,p.x,p.y+3,r,shade.darkened(0.3))
			Art.circ(ci,p.x,p.y,r,shade)
			Art.circ(ci,p.x-r*0.3,p.y-r*0.3,r*0.25,shade.lightened(0.4))
		elif i == 0:
			for d in [-1,1]:
				ci.draw_line(p+Vector2(-r,d*r),p+Vector2(r,-d*r),P_COLS[i],r*0.41,true)
		else:
			ci.draw_arc(p,r,0,TAU,36,P_COLS[i],r*0.39,true)


	func guide(ci: CanvasItem, _start: Vector2, at: Vector2) -> void:
		if my_turn(): piece(ci,idx(me),at,25)


	func players_at_board(ci: CanvasItem) -> void:
		for i in mini(2,players.size()):
			var side := 2*i-1
			var p: Vector2 = pawns[i]+Vector2(cx(),0)
			var throwing := false
			for m in moves:
				if m.player == i: throwing = true
			if i == s.turn and s.win == -1: Art.ell(ci,p.x,p.y,58,13,Color("#ffcb46"))
			Art.draw_char(ci, Party.char_of(players[i]), Art.xf(p.x,p.y,0.87,-side),
				{"walk":0 if G.reduced_motion() else walking[i],"reach":0.9 if throwing or i == s.turn else 0.0,"push":true})
			var x := cx()+side*322
			Art.rr(ci,x-84,456,168,58,24,Color("#fffbef"))
			Art.txt(ci,"You" if players[i] == me else Party.name_of(players[i]).left(10),x+16,485,19,Art.DARK)
			piece(ci,i,Vector2(x-59,483),13)
			if i == s.turn and s.win == -1 and not throwing: piece(ci,i,p+Vector2(-side*60,-65),21)
		for m in moves:
			var k := clampf((m.age-0.15)/0.38,0,1)
			var hand: Vector2 = pawns[m.player]+Vector2(cx()+(1-2*m.player)*56,-62)
			var dest := cell_at(m.c)
			var top := Vector2(dest.x,135)
			var p := hand.lerp(dest,k)-Vector2(0,78*sin(PI*k))
			if wide:
				p = hand.lerp(top,k*2) if k<0.5 else top.lerp(dest,pow(2*k-1,2))
			piece(ci,m.player,p,22 if wide else 26)


	func table(ci: CanvasItem) -> void:
		Art.rr(ci,0,343,vw,1100,4,Color("#e8b383"))
		for row in 7: Art.line(ci,0,348+row*53,vw,348+row*53,Color("#cf966b"),3)
		for side in [-1,1]:
			var x: float = cx()+side*372
			Art.rr(ci,x-66,125,132,110,21,Color.WHITE)
			Art.rr(ci,x-56,135,112,90,16,Color("#ace5fc"))
			Art.rr(ci,x-5,129,10,102,5,Color.WHITE)


class TTT extends Board:
	const LINES := [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]
	const CELL := 100.0
	const Y0 := 128.0

	func _init() -> void:
		super()
		title = "Tic Tac Toe"

	func setup() -> void:
		s = {"b": [0, 0, 0, 0, 0, 0, 0, 0, 0], "turn": 0, "win": -1, "line": []}

	func valid(st: Dictionary) -> bool:
		return ints(st.get("b"), 9, 0, 2) and ints([st.get("turn")], 1, 0, 1) \
			and ints([st.get("win")], 1, -1, 2) and typeof(st.get("line")) == TYPE_ARRAY \
			and (st.line.is_empty() or ints(st.line, 3, 0, 8))

	func on_input(from: int, a: Dictionary) -> void:
		var c = a.get("c")
		var i = idx(from)
		if s.win != -1 or i != s.turn or typeof(c) != TYPE_INT or c < 0 or c > 8 or s.b[c] != 0:
			return
		s.b[c] = i + 1
		for l in LINES:
			if s.b[l[0]] == i + 1 and s.b[l[1]] == i + 1 and s.b[l[2]] == i + 1:
				s.win = i
				s.line = l
		if s.win == -1 and not s.b.has(0):
			s.win = 2
		s.turn = 1 - s.turn
		push()
		changed()

	func down(x: float, y: float) -> void:
		var c = int(floor((x - (cx() - CELL * 1.5)) / CELL))
		var r = int(floor((y - Y0) / CELL))
		if c >= 0 and c < 3 and r >= 0 and r < 3 and not s.is_empty() and my_turn():
			act({"c": r * 3 + c})

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#e8f6ff"))
		if s.is_empty():
			banner(ci, "Getting ready...")
			return
		table(ci)
		var x0 = cx() - CELL * 1.5
		Art.rr(ci, x0 - 12, Y0 - 12, CELL * 3 + 24, CELL * 3 + 24, 24, Color.WHITE)
		for k in [1, 2]:
			Art.rr(ci, x0 + k * CELL - 3, Y0 + 6, 6, CELL * 3 - 12, 3, Color("#c9d6e6"))
			Art.rr(ci, x0 + 6, Y0 + k * CELL - 3, CELL * 3 - 12, 6, 3, Color("#c9d6e6"))
		for i in 9:
			var p = Vector2(x0 + (i % 3 + 0.5) * CELL, Y0 + (i / 3 + 0.5) * CELL)
			if s.line.has(i):
				Art.rr(ci, p.x - 44, p.y - 44, 88, 88, 16, Color("#fff3b0"))
			if s.b[i] and not in_flight(i): piece(ci,s.b[i]-1,p,26)
		players_at_board(ci)
		if s.win == -1:
			banner(ci, "Tap a square or drag your piece there" if my_turn() else "%s is thinking..." % Party.name_of(players[s.turn]) if s.turn < players.size() else "")
		end_banner(ci)


# ----------------------------------------------------------- four in a row

class Four extends Board:
	const W := 7
	const H := 6
	const CELL := 56.0
	const Y0 := 124.0
	const DISC := [Color("#dbe8f5"), Color("#ff6b6b"), Color("#ffd93d")]

	func _init() -> void:
		super()
		title = "Four in a Row"
		wide = true

	func setup() -> void:
		var b = []
		b.resize(W * H)
		b.fill(0)
		s = {"b": b, "turn": 0, "win": -1, "line": []}

	func valid(st: Dictionary) -> bool:
		return ints(st.get("b"), W * H, 0, 2) and ints([st.get("turn")], 1, 0, 1) \
			and ints([st.get("win")], 1, -1, 2) and typeof(st.get("line")) == TYPE_ARRAY \
			and (st.line.is_empty() or ints(st.line, 4, 0, W * H - 1))

	func on_input(from: int, a: Dictionary) -> void:
		var c = a.get("c")
		var i = idx(from)
		if s.win != -1 or i != s.turn or typeof(c) != TYPE_INT or c < 0 or c >= W:
			return
		var r = H - 1
		while r >= 0 and s.b[r * W + c] != 0:
			r -= 1
		if r < 0:
			return
		s.b[r * W + c] = i + 1
		# four in a line through any square, in any of the four directions
		for y in H:
			for x in W:
				for d in [[1, 0], [0, 1], [1, 1], [1, -1]]:
					var line = []
					for k in 4:
						var xx = x + d[0] * k
						var yy = y + d[1] * k
						if xx >= 0 and xx < W and yy >= 0 and yy < H and s.b[yy * W + xx] == i + 1:
							line.append(yy * W + xx)
					if line.size() == 4:
						s.win = i
						s.line = line
		if s.win == -1 and not s.b.has(0):
			s.win = 2
		s.turn = 1 - s.turn
		push()
		changed()

	func down(x: float, y: float) -> void:
		var c = int(floor((x - (cx() - CELL * W * 0.5)) / CELL))
		if c >= 0 and c < W and y > Y0 - 20.0 and y < Y0 + CELL * H + 20.0 and not s.is_empty() and my_turn():
			act({"c": c})

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#fff4dc"))
		if s.is_empty():
			banner(ci, "Getting ready...")
			return
		table(ci)
		var x0 = cx() - CELL * W * 0.5
		Art.rr(ci, x0 - 10, Y0 - 10, CELL * W + 20, CELL * H + 20, 22, Color("#4d96ff"))
		for i in W * H:
			var p = Vector2(x0 + (i % W + 0.5) * CELL, Y0 + (i / W + 0.5) * CELL)
			if s.line.has(i):
				Art.circ(ci, p.x, p.y, 27, Color.WHITE)
			Art.circ(ci, p.x, p.y, 22, DISC[0] if in_flight(i) else DISC[s.b[i]])
		players_at_board(ci)
		if s.win == -1:
			banner(ci, "Tap a column or slide a disc into it" if my_turn() else "%s is thinking..." % Party.name_of(players[s.turn]) if s.turn < players.size() else "")
		end_banner(ci)


# ---------------------------------------------------- rock paper scissors

class RPS extends PGame:
	const HANDS := ["✊", "✋", "✌️"]
	const NAMES := ["Rock", "Paper", "Scissors"]
	var picks := [-1, -1]     # host only: what each player chose, kept secret until both have
	var show_t := 0.0
	var revealed_at := -1.0
	var mine := -1
	var steps := [0.0,0.0]

	func _init() -> void:
		super()
		title = "Rock Paper Scissors"

	func setup() -> void:
		s = {"round": 1, "score": [0, 0], "picked": [0, 0], "show": [-1, -1], "ph": "pick", "last": -1, "win": -1}

	func valid(st: Dictionary) -> bool:
		return ints([st.get("round")], 1, 1, 99) and ints(st.get("score"), 2, 0, 9) \
			and ints(st.get("picked"), 2, 0, 1) and ints(st.get("show"), 2, -1, 2) \
			and st.get("ph") in ["pick", "show"] and ints([st.get("last")], 1, -1, 2) \
			and ints([st.get("win")], 1, -1, 2)

	func on_input(from: int, a: Dictionary) -> void:
		var p = a.get("p")
		var i = idx(from)
		if i < 0 or i > 1 or s.ph != "pick" or s.picked[i] == 1 or typeof(p) != TYPE_INT or p < 0 or p > 2:
			return
		picks[i] = p
		s.picked[i] = 1
		if s.picked[0] == 1 and s.picked[1] == 1:
			s.show = picks.duplicate()
			var r = (picks[0] - picks[1] + 3) % 3     # 0 = same, 1 = first player wins, 2 = second
			s.last = 2 if r == 0 else r - 1
			if r != 0:
				s.score[r - 1] += 1
			s.ph = "show"
			show_t = 2.4
		push()
		changed()

	func update(dt: float) -> void:
		tick(dt)
		if not s.is_empty():
			for i in 2:
				steps[i] = move_toward(steps[i],1.0 if s.picked[i] else 0.0,dt*2.65)
		if host and not s.is_empty() and s.ph == "show" and s.win == -1:
			show_t -= dt
			if show_t <= 0.0:
				if s.score[0] >= 2 or s.score[1] >= 2:
					s.win = 0 if s.score[0] > s.score[1] else 1
				elif s.round >= 7:
					s.win = 2 if s.score[0] == s.score[1] else (0 if s.score[0] > s.score[1] else 1)
				else:
					s.round += 1
					s.picked = [0, 0]
					s.show = [-1, -1]
					s.ph = "pick"
					picks = [-1, -1]
				push()
				changed()

	func changed() -> void:
		if s.ph == "pick":
			if s.picked[idx(me)] == 0:
				mine = -1
		elif s.win == -1:
			revealed_at = t
			Snd.sfx("pop")
		if s.win != -1:
			result_for(s.win)

	func drop(start: Vector2, at: Vector2) -> void:
		if at.y < 350 and absf(at.x-cx()) < 380: down(start.x,start.y)

	func guide(ci: CanvasItem, start: Vector2, at: Vector2) -> void:
		if s.ph != "pick" or s.picked[idx(me)]: return
		for i in 3:
			if Art.hit(_btn(i),start.x,start.y): Art.txt(ci,HANDS[i],at.x,at.y,50,Art.DARK)

	func _btn(i: int) -> Dictionary:
		return {"x": cx() - 185.0 + i * 130.0, "y": 372.0, "w": 110.0, "h": 104.0}

	func down(x: float, y: float) -> void:
		if s.is_empty() or s.ph != "pick" or s.win != -1 or s.picked[idx(me)] == 1:
			return
		for i in 3:
			if Art.hit(_btn(i), x, y):
				mine = i
				Snd.sfx("tap")
				act({"p": i})

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#efe6ff"))
		if s.is_empty() or players.size() < 2:
			banner(ci, "Getting ready...")
			return
		var my_i = idx(me)
		Art.rr(ci,0,239,vw,1300,8,Color("#dec1ee"))
		Art.ell(ci,cx(),263,365,82,Color("#f8dca8"))
		Art.ell(ci,cx(),258,340,68,Color("#fff0d4"))
		for i in 2:
			var side := 2*i-1
			var k: float = steps[i]
			var x := cx()+side*(298-143*k)
			var moving := k>0 and k<1 and not G.reduced_motion()
			Art.draw_char(ci,Party.char_of(players[i]),Art.xf(x,250,0.80,-side),
				{"walk":k*9.0 if moving else 0.0,"reach":k,"push":true})
			Art.txt(ci, "You" if players[i] == me else Party.name_of(players[i]), x, 278, 18, Color("#444455"))
			Art.txt(ci, "⭐".repeat(s.score[i]) if s.score[i] > 0 else "·", x, 304, 20, Color("#e0a020"))
			# the hand: hidden until both have picked
			var hx = cx() + (-1.0 if i == 0 else 1.0) * 62.0
			Art.circ(ci, hx, 200, 46, Color.WHITE if s.last != i or s.ph != "show" else Color("#fff3b0"))
			if s.ph == "show" and s.show[i] >= 0:
				var reveal := clampf((t-revealed_at)/0.38, 0, 1)
				var lift := 0.0 if G.reduced_motion() else sin(reveal*PI)
				Art.txt(ci, HANDS[s.show[i]], hx, 200-16*lift, int(46+13*lift), Color.WHITE)
			elif i == my_i and mine >= 0:
				Art.txt(ci, HANDS[mine], hx, 200, 46, Color.WHITE)
			else:
				Art.txt(ci, "✔" if s.picked[i] == 1 else "?", hx, 200, 34, Color("#9a9ab0"))
		if s.ph == "show":
			var msg = "Same! Go again." if s.last == 2 else ("You win this round!" if s.last == my_i else "%s wins this round!" % Party.name_of(players[s.last]))
			banner(ci, msg, Color("#e0a020") if s.last == my_i else Color("#444455"))
		elif s.picked[my_i] == 1:
			banner(ci, "Waiting for %s..." % Party.name_of(players[1 - my_i]))
		else:
			banner(ci, "Round %d. Tap a hand or drag it to the mat" % s.round)
			for i in 3:
				var b = _btn(i)
				var mx: float = b.x+55
				Art.ell(ci,mx,454,50,15,Color("#b396d1"))
				Art.circ(ci,mx,414,48,Color("#fff6de"))
				Art.txt(ci,HANDS[i],mx,414,52,Art.DARK)
				Art.txt(ci,NAMES[i],mx,484,19,Art.DARK)
		end_banner(ci)


# ----------------------------------------------------------- hide and seek
# In a house. One player seeks; the others turn into furniture. The seeker taps furniture
# to check it. Now and then a hider's furniture gives a small shake that gives it away.

class Seek extends PGame:
	const KINDS := ["plant", "lamp", "toybox", "beanbag", "fridge", "bookshelf", "tv", "fishtank"]
	const SLOTS := 9
	const REAL := 4
	const HIDE_T := 15.0
	const SEEK_T := 60.0
	const MISS_COST := 5.0
	var shake := {}        # slot -> seconds of shaking left
	var next_shake := {}   # host only: slot -> seconds until its next shake
	var sync_t := 0.0
	var searcher := Vector2(-363,473)
	var search_at := -1
	var hiding := Vector2(-366,463)
	var disguise := ""
	var disguise_at := -1.0
	var shakes_seen := 0   # for the tests

	func _init() -> void:
		super()
		title = "Hide and Seek"
		fun = 30

	func setup() -> void:
		var slots = []
		for i in SLOTS:
			slots.append({"k": "", "p": 0, "f": false, "c": false})
		var order = range(SLOTS)
		order.shuffle()
		for i in REAL:
			slots[order[i]].k = KINDS[randi() % KINDS.size()]
		s = {"ph": "hide", "t": HIDE_T, "seeker": players[randi() % players.size()], "slots": slots, "win": ""}

	func valid(st: Dictionary) -> bool:
		if not st.get("ph") in ["hide", "seek", "end"] or not typeof(st.get("t")) in [TYPE_FLOAT, TYPE_INT] or not is_finite(st.t):
			return false
		if typeof(st.get("seeker")) != TYPE_INT or not st.get("win") in ["", "seeker", "hiders"]:
			return false
		var sl = st.get("slots")
		if typeof(sl) != TYPE_ARRAY or sl.size() != SLOTS:
			return false
		for x in sl:
			if typeof(x) != TYPE_DICTIONARY or typeof(x.get("p")) != TYPE_INT or typeof(x.get("f")) != TYPE_BOOL or typeof(x.get("c")) != TYPE_BOOL:
				return false
			if typeof(x.get("k")) != TYPE_STRING or (x.k != "" and not KINDS.has(x.k)):
				return false
		return true

	func seeking() -> bool:
		return s.get("seeker", 0) == me

	func hiders_left() -> int:
		var n = 0
		for x in s.slots:
			if x.p != 0 and not x.f:
				n += 1
		return n

	func my_slot() -> int:
		for i in SLOTS:
			if s.slots[i].p == me:
				return i
		return -1

	func _event(e: Dictionary) -> void:
		Party.send_event(e)
		on_event(e)

	func on_input(from: int, a: Dictionary) -> void:
		if s.ph == "hide" and from != s.seeker and players.has(from):
			var i = a.get("slot")
			if typeof(i) != TYPE_INT or i < 0 or i >= SLOTS:
				return
			var sl = s.slots[i]
			if sl.p == from:
				# tapping your own spot again changes what you are
				sl.k = KINDS[(KINDS.find(sl.k) + 1) % KINDS.size()]
			elif sl.k == "":
				for x in s.slots:
					if x.p == from:
						x.p = 0
						x.k = ""
				sl.p = from
				sl.k = KINDS[randi() % KINDS.size()]
			else:
				return
			push()
			changed()
		elif s.ph == "seek" and from == s.seeker:
			var i = a.get("tap")
			if typeof(i) != TYPE_INT or i < 0 or i >= SLOTS:
				return
			var sl = s.slots[i]
			if sl.k == "" or sl.f or sl.c:
				return
			if sl.p != 0:
				sl.f = true
				_event({"k": "found", "i": i})
				if hiders_left() == 0:
					_end("seeker")
					return
			else:
				sl.c = true
				s.t = max(0.0, s.t - MISS_COST)
				_event({"k": "miss", "i": i})
			push()
			changed()

	func _end(w: String) -> void:
		s.win = w
		s.ph = "end"
		push()
		changed()

	func _start_seek() -> void:
		# anyone who did not pick a spot in time is hidden somewhere
		for id in players:
			if id != s.seeker and not s.slots.any(func(x): return x.p == id):
				var free = []
				for i in SLOTS:
					if s.slots[i].k == "":
						free.append(i)
				if not free.is_empty():
					var sl = s.slots[free[randi() % free.size()]]
					sl.p = id
					sl.k = KINDS[randi() % KINDS.size()]
		s.ph = "seek"
		s.t = SEEK_T
		for i in SLOTS:
			if s.slots[i].p != 0:
				next_shake[i] = randf_range(4.0, 9.0)
		push()
		changed()

	func update(dt: float) -> void:
		tick(dt)
		if not s.is_empty():
			var offset := Vector2(cx(),0)
			if s.ph == "hide" and not seeking() and my_slot() >= 0:
				var slot := my_slot()
				var destination := pos(slot)-offset
				hiding = hiding.move_toward(destination,650*dt)
				var outfit := str(slot, s.slots[slot].k)
				if hiding == destination and disguise != outfit:
					disguise = outfit
					disguise_at = t
			if search_at >= 0:
				var dest := pos(search_at)-offset
				searcher = searcher.move_toward(dest+Vector2(-65 if dest.x>0 else 65,6),713*dt)
		for i in shake.keys():
			shake[i] -= dt
			if shake[i] <= 0.0:
				shake.erase(i)
		if s.is_empty() or s.ph == "end":
			return
		s.t = max(0.0, s.t - dt)
		if not host:
			return
		sync_t += dt
		if sync_t > 1.0:
			sync_t = 0.0
			push()
		if s.ph == "hide":
			if s.t <= 0.0:
				_start_seek()
		elif s.ph == "seek":
			for i in next_shake.keys():
				if s.slots[i].p == 0 or s.slots[i].f:
					next_shake.erase(i)
					continue
				next_shake[i] -= dt
				if next_shake[i] <= 0.0:
					next_shake[i] = randf_range(5.0, 11.0)
					_event({"k": "shake", "i": i})
			if s.t <= 0.0:
				_end("hiders")

	func on_event(e: Dictionary) -> void:
		var i = e.get("i")
		if typeof(i) != TYPE_INT or i < 0 or i >= SLOTS:
			return
		var p = pos(i)
		if e.get("k") in ["found","miss"]: search_at = i
		match e.get("k"):
			"shake":
				shake[i] = 0.7
				shakes_seen += 1
			"found":
				Snd.sfx("good")
				pop(p.x, p.y - 150.0, "Found!", Color("#ffd93d"))
			"miss":
				Snd.sfx("bad")
				pop(p.x, p.y - 150.0, "Just furniture! -5 seconds", Color("#ff6b6b"))

	func changed() -> void:
		if s.ph != "end":
			return
		var mine = my_slot()
		if seeking():
			if s.win == "seeker":
				done_in(2.6, "You found everyone! 🎉", 4)
			else:
				done_in(2.6, "Time's up! The hiders win.", 1)
		elif mine >= 0 and not s.slots[mine].f:
			done_in(2.6, "You stayed hidden! 🎉", 4)
		else:
			done_in(2.6, "%s found you!" % Party.name_of(s.seeker), 1)

	func on_left(id: int) -> void:
		players.erase(id)
		if s.is_empty() or id == host_id or id == s.seeker or players.size() < 2:
			done_in(0.6, "The game ended because a player left.", 1)
		elif host:
			for x in s.slots:
				if x.p == id:
					x.p = 0
					x.k = ""
					x.f = false
			if s.ph == "seek" and hiders_left() == 0:
				_end("seeker")
			else:
				push()

	# ---- where things are

	func pos(i: int) -> Vector2:
		if i < 5:
			return Vector2(cx() + (i - 2) * min(135.0, (vw - 110.0) / 5.0), 404.0)
		return Vector2(cx() + (i - 6.5) * min(150.0, (vw - 110.0) / 4.4), 492.0)

	func scale_of(i: int) -> float:
		return 0.75 if i < 5 else 0.9

	func slot_at(x: float, y: float) -> int:
		# The lower row's tall hit areas overlap the back row's question marks.
		var nearest := -1
		var distance := INF
		for i in SLOTS:
			var p = pos(i)
			var sc = scale_of(i)
			if abs(x - p.x) < 62.0 * sc + 6.0 and y > p.y - 180.0 * sc and y < p.y + 14.0:
				var d := Vector2(x,y).distance_squared_to(p - Vector2(0,40*sc))
				if d < distance:
					distance = d
					nearest = i
		return nearest

	func down(x: float, y: float) -> void:
		if s.is_empty():
			return
		var i = slot_at(x, y)
		if i < 0:
			return
		if s.ph == "hide" and not seeking():
			if s.slots[i].k == "" or s.slots[i].p == me:
				Snd.sfx("tap")
				act({"slot": i})
		elif s.ph == "seek" and seeking():
			act({"tap": i})

	func draw(ci: CanvasItem) -> void:
		# the room
		bg(ci, Color("#ffe9c9"))
		ci.draw_rect(Rect2(-200, 372, vw + 400, 2000), Color("#d9a066"))
		ci.draw_rect(Rect2(-200, 366, vw + 400, 10), Color("#b88350"))
		Art.rr(ci, cx() - 60, 140, 120, 96, 8, Color.WHITE)
		Art.rr(ci, cx() - 52, 148, 104, 80, 4, Color("#bfe9ff"))
		Art.rr(ci, cx() - 3, 148, 6, 80, 0, Color.WHITE)
		Art.rr(ci, cx() - 52, 185, 104, 6, 0, Color.WHITE)
		if s.is_empty():
			banner(ci, "Getting ready...")
			return
		var hide_ph = s.ph == "hide"
		if hide_ph and seeking():
			# the seeker must not see where everyone goes
			ci.draw_rect(Rect2(-200, 70, vw + 400, 2000), Color("#3d3d5c"))
			Art.txt(ci, "🙈", cx(), 190, 80, Color.WHITE)
			Art.txt(ci, "No peeking! Your friends are hiding.", cx(), 280, 26, Color.WHITE)
			Art.txt(ci, str(int(ceil(s.t))), cx(), 360, 70, Color("#ffd93d"))
			return
		var mine = my_slot()
		for i in SLOTS:
			var sl = s.slots[i]
			var p = pos(i)
			var sc = scale_of(i)
			if sl.k == "":
				if hide_ph:
					ci.draw_arc(Vector2(p.x, p.y - 40.0 * sc), 30.0 * sc, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 4.0, true)
					Art.txt(ci, "?", p.x, p.y - 40.0 * sc, int(30 * sc), Color.WHITE)
				continue
			var off = sin(t * 46.0) * 4.0 if shake.has(i) else 0.0
			var bounce := 0.0
			if hide_ph and i == mine and not G.reduced_motion():
				bounce = sin(PI*clampf((t-disguise_at)/0.3, 0, 1))
			var base = Art.xf(p.x + off, p.y-9*bounce, sc*(1+0.07*bounce))
			if shake.has(i):
				base = base * Transform2D(sin(t * 38.0) * 0.035, Vector2.ZERO)
			Art.ell(ci, p.x, p.y, 58 * sc, 8 * sc, Color(0, 0, 0, 0.12))
			Art.draw_furn(ci, sl.k, base)
			ci.draw_set_transform_matrix(Transform2D())
			if sl.f:
				# found: the player pops out beside the furniture
				Art.draw_char(ci, Party.char_of(sl.p), Art.xf(p.x + 38.0 * sc, p.y + 4.0, 0.5 * sc))
				ci.draw_set_transform_matrix(Transform2D())
				Art.txt(ci, "You" if sl.p == me else Party.name_of(sl.p), p.x + 38.0 * sc, p.y - 96.0 * sc, 15, Color("#444455"))
			elif sl.c:
				var q = Vector2(p.x, p.y - 20.0 * sc)
				Art.circ(ci, q.x, q.y, 13, Color(1, 1, 1, 0.9))
				ci.draw_line(q + Vector2(-5, -5), q + Vector2(5, 5), Color("#9a9ab0"), 3.0, true)
				ci.draw_line(q + Vector2(-5, 5), q + Vector2(5, -5), Color("#9a9ab0"), 3.0, true)
			elif i == mine:
				Art.rr(ci, p.x - 28, p.y + 10, 56, 24, 12, Color("#6bcb77"))
				Art.txt(ci, "You", p.x, p.y + 22, 15, Color.WHITE)
		if hide_ph:
			var here := hiding+Vector2(cx(),0)
			if mine < 0 or here.distance_to(pos(mine)) > 2:
				Art.draw_char(ci,Party.char_of(me),Art.xf(here.x,here.y,0.78),
					{"walk": t*15 if mine >= 0 and not G.reduced_motion() else 0})
		else:
			var p := Vector2(cx(),0)+searcher
			var walking := search_at >= 0 and absf(p.x-pos(search_at).x)>68
			Art.draw_char(ci,Party.char_of(s.seeker),Art.xf(p.x,p.y,0.73,1 if searcher.x<0 else -1),
				{"walk":t*16 if walking and not G.reduced_motion() else 0,"reach":0.83,"push":true})
			var lens := p+Vector2(54 if searcher.x<0 else -54,-65)
			Art.line(ci,lens.x,lens.y,lens.x,lens.y+26,Art.DARK,5)
			Art.circ(ci,lens.x,lens.y,16,Color(0.6,0.87,1,0.65))
			ci.draw_arc(lens,17,0,TAU,30,Art.DARK,4,true)
		# what to do, and the clock
		var secs = int(ceil(s.t))
		if hide_ph:
			banner(ci, "Tap a spot to hide! Tap it again to change what you are.  ⏰ %d" % secs)
		elif s.ph == "seek":
			if seeking():
				banner(ci, "Tap the furniture that is really a friend!  ⏰ %d" % secs, Color("#444455") if s.t > 10.0 else Color("#ff6b6b"))
			elif mine >= 0 and s.slots[mine].f:
				banner(ci, "%s found you!  ⏰ %d" % [Party.name_of(s.seeker), secs])
			else:
				banner(ci, "Shh... stay hidden from %s!  ⏰ %d" % [Party.name_of(s.seeker), secs])
		end_banner(ci)
