extends RefCounted
## Count coins at the bank, match stamps at the post office, and cook at the diner.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"bank":
			return Bank.new()
		"mail":
			return Match.new()
		"chef":
			return Diner.new()
	return null


# --- Bank teller ---

class Bank extends Games.Game:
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
		how = "Each customer says how much money they need. Tap coins until they add up to that number!\nIf you give too much, you start again and lose a little time."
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

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#e6efe2"))
		for k in range(-1, int(vw / 150.0) + 2):
			Art.rr(ci, k * 150.0 + 30, 70, 26, 280, 8, Color("#d3dfcf"))
		var x = cx() - 300.0
		if state == "in":
			x = lerp(-120.0, x, clamp(st / 0.45, 0.0, 1.0))
		elif state == "happy" and st > 0.5:
			x = lerp(x, -120.0, clamp((st - 0.5) / 0.5, 0.0, 1.0))
		var c = cust.duplicate()
		if state == "happy":
			c.mouth = "open"
			c.eyes = "happy"
		Characters.draw_char(ci, c, Art.xf(x, 420, 1.5), {"walk": t * 9.0 if x < cx() - 302.0 else 0.0})
		# counter
		ci.draw_rect(Rect2(-200, 340, vw + 400, 2000), Color("#7c9a8a"))
		ci.draw_rect(Rect2(-200, 340, vw + 400, 16), Color("#a5c2b2"))
		if state != "in":
			var bx = cx() - 196.0
			Art.rr(ci, bx, 96, 250, 126, 24, Color.WHITE)
			Art.polyf(ci, [bx + 4, 150, bx - 24, 172, bx + 4, 186], Color.WHITE)
			# the customer says how much money they need, as a plain number
			Art.txt(ci, "I need this much:", bx + 125, 122, 19, Color("#8a8aa0"))
			Art.txt(ci, str(want), bx + 125, 166, 56, Color("#444455"))
			Art.txt(ci, "coins" if want != 1 else "coin", bx + 125, 200, 17, Color("#8a8aa0"))
			if state == "happy":
				Art.txt(ci, "Thank you! 😊", bx + 125, 240, 22, Color("#4a9a5a"))
		# the tray
		var sx = sin(shake * 70.0) * 7.0 if shake > 0.0 else 0.0
		var tx = cx() + 80.0 + sx
		Art.rr(ci, tx, 104, 330, 214, 22, Color("#f6fbf4"))
		Art.rr(ci, tx + 14, 118, 302, 128, 14, Color("#dbe9d6"))
		for i in given.size():
			coin(ci, given[i], tx + 44 + (i % 7) * 40.0, 152 + (i / 7) * 48.0, 19)
		var s = total()
		Art.txt(ci, "%d of %d" % [s, want], tx + 165, 282, 38, Color("#4a9a5a") if s == want else Color("#444455"))
		var B = buttons()
		for i in 4:
			Art.button(ci, B[i], Color.WHITE)
			coin(ci, COINS[i], B[i].x + 59, B[i].y + 52, 38)


# --- Mail carrier: find the match ---

class Match extends Games.Game:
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
		# the letter
		var ex = cx() + (1.0 - slide) * 260.0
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
			var sx = sin(shake * 70.0) * 7.0 if (i == wrong and shake > 0.0) else 0.0
			var b = {"x": r.x + sx, "y": r.y, "w": r.w, "h": r.h}
			if face_up(i):
				Art.button(ci, b, Color("#ffb3b3") if (i == wrong and tiles[i].up > 0.0) else Color.WHITE)
				Art.txt(ci, tiles[i].pic, b.x + b.w * 0.5, b.y + b.h * 0.5, 54, Color.WHITE)
			else:
				# face down: the back of an envelope
				Art.button(ci, b, Color("#6fa8ff"))
				Art.polyf(ci, [b.x + 14, b.y + 26, b.x + b.w * 0.5, b.y + 60, b.x + b.w - 14, b.y + 26, b.x + b.w - 14, b.y + 22, b.x + 14, b.y + 22], Color("#9cc4ff"))
				Art.circ(ci, b.x + b.w * 0.5, b.y + 60, 9, Color("#ff6b6b"))


# --- Chef: the diner ---

class Diner extends Games.Game:
	# what goes into each dish, so the chef really makes the food
	const ING := {"bread": "🍞", "meat": "🥩", "lettuce": "🥬", "tomato": "🍅", "cheese": "🧀", "potato": "🥔",
		"orange": "🍊", "egg": "🥚", "milk": "🥛", "berry": "🍓", "banana": "🍌", "carrot": "🥕"}
	const ING_NAMES := {"bread": "Bread", "meat": "Meat", "lettuce": "Lettuce", "tomato": "Tomato", "cheese": "Cheese",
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
		{"name": "Wrap", "pic": "🥙", "needs": ["bread", "lettuce", "tomato"]},
	]
	const TRAY := 6          # ingredients on the counter for each order
	var cust := {}
	var dish := {}
	var want := []           # the ingredients this dish needs
	var tray := []           # what is on the counter: everything needed, plus a few extras
	var served := []
	var patience := 1.0
	var pat_time := 13.0
	var state := "in"     # in | wait | happy | angry
	var st := 0.0

	func _init() -> void:
		title = "Bloom Diner"
		how = "Customers ask for a dish. Their bubble shows what goes into it. Tap those things on the counter to make it!\nIf a customer waits too long and leaves, your shift is over."
		hat = "chef"
		pay = 6.0
		time = 60.0

	func init() -> void:
		new_customer()

	func new_customer() -> void:
		cust = G.random_char()
		# easy dishes first, bigger ones as the shift goes on
		var most = 1 + min(2, score / 2)
		var pick = DISHES.filter(func(d): return d.needs.size() <= most and d.name != dish.get("name", ""))
		dish = pick.pick_random()
		want = dish.needs.duplicate()
		# the counter always has everything this dish needs, plus other things to fill it up
		tray = want.duplicate()
		var rest = ING.keys().filter(func(k): return not want.has(k))
		rest.shuffle()
		while tray.size() < TRAY:
			tray.append(rest.pop_back())
		tray.shuffle()
		served = []
		patience = 1.0
		pat_time = max(8.0, 14.0 - score * 0.5)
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
					over = true

	func down(x: float, y: float) -> void:
		if state != "wait":
			return
		var B = buttons()
		for i in TRAY:
			if Art.hit(B[i], x, y):
				var f = tray[i]
				if served.has(f):
					return
				if want.has(f):
					served.append(f)
					Snd.sfx("pop")
					if served.size() == want.size():
						good(cx() - 230, 150)
						state = "happy"
						st = 0.0
				else:
					patience -= 0.2
					bad(x, y - 40, "Not that one!")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#ffe9cf"))
		for k in range(-2, int(vw / 80.0) + 3):
			ci.draw_rect(Rect2(k * 80.0, 70, 40, 250), Color("#ffdfba"))
		# the customer walks in from the left and leaves the same way
		var x = cx() - 230.0
		if state == "in":
			x = lerp(-120.0, x, clamp(st / 0.45, 0.0, 1.0))
		elif state == "happy" and st > 0.35:
			x = lerp(x, -120.0, clamp((st - 0.35) / 0.45, 0.0, 1.0))
		elif state == "angry" and st > 0.5:
			x = lerp(x, -120.0, clamp((st - 0.5) / 0.6, 0.0, 1.0))
		var c = cust.duplicate()
		if state == "angry":
			c.mouth = "tiny"
			c.eyes = "dot"
		elif state == "happy":
			c.mouth = "open"
			c.eyes = "happy"
		elif patience < 0.35:
			c.mouth = "tiny"
		Characters.draw_char(ci, c, Art.xf(x, 420, 1.5), {"walk": t * 9.0 if x < cx() - 232.0 else 0.0})
		# counter
		ci.draw_rect(Rect2(-200, 330, vw + 400, 2000), Color("#c98f5a"))
		ci.draw_rect(Rect2(-200, 330, vw + 400, 16), Color("#e0aa74"))
		# speech bubble with the order
		if state == "wait" or state == "happy" or (state == "angry" and st < 0.5):
			var n = want.size()
			var bw = 300.0
			var bx = cx() - 110.0
			Art.rr(ci, bx, 84, bw, 196, 24, Color.WHITE)
			Art.polyf(ci, [bx + 4, 160, bx - 24, 180, bx + 4, 196], Color.WHITE)
			# the dish, then what goes into it
			Art.txt(ci, dish.pic, bx + 56, 130, 56, Color.WHITE)
			Art.txt(ci, dish.name, bx + 96, 118, 22, Color("#444455"), -1)
			Art.txt(ci, "You need:", bx + 96, 146, 15, Color("#8a8aa0"), -1)
			for i in n:
				var fx = bx + bw * 0.5 + (i - (n - 1) * 0.5) * 78.0
				var got = served.has(want[i])
				Art.rr(ci, fx - 33, 168, 66, 52, 14, Color("#d8f5dc") if got else Color("#f1f3f8"))
				Art.txt(ci, ING[want[i]], fx, 194, 32, Color.WHITE)
				if got:
					Art.circ(ci, fx + 26, 212, 12, Color("#6bcb77"))
					ci.draw_line(Vector2(fx + 20, 212), Vector2(fx + 25, 217), Color.WHITE, 3.0, true)
					ci.draw_line(Vector2(fx + 25, 217), Vector2(fx + 32, 207), Color.WHITE, 3.0, true)
			var pc = Color("#6bcb77") if patience > 0.5 else (Color("#ffd93d") if patience > 0.25 else Color("#ff6b6b"))
			Art.rr(ci, bx + 18, 246, bw - 36, 14, 7, Color("#e3e6ee"))
			Art.rr(ci, bx + 18, 246, max(14.0, (bw - 36) * patience), 14, 7, pc)
			var mood = "😠" if state == "angry" else ("😊" if patience > 0.5 else ("😐" if patience > 0.25 else "😟"))
			Art.txt(ci, mood, bx + bw + 30, 178, 40, Color.WHITE)
		var B = buttons()
		for i in tray.size():
			var used = served.has(tray[i])
			Art.button(ci, B[i], Color("#d8f5dc") if used else Color.WHITE)
			Art.txt(ci, ING[tray[i]], B[i].x + 52, B[i].y + 42, 46, Color(1, 1, 1, 0.35) if used else Color.WHITE)
			Art.txt(ci, ING_NAMES[tray[i]], B[i].x + 52, B[i].y + 84, 15, Color("#444455"))
