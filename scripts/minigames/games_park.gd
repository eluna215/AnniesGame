extends RefCounted
## Park activities, including games for players with pets.

const Art = preload("res://scripts/draw/art.gd")
const Buildings = preload("res://scripts/draw/buildings.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Pets = preload("res://scripts/draw/pets.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"hunt":
			return Hunt.new()
		"redlight":
			return RedLight.new()
		"hide":
			return ParkHide.new()
		"treats":
			return Treats.new()
		"pethide":
			return Hide.new()
	return null


# --- Scavenger Hunt ---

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
			Buildings.tree(ci, cx() + (k - 2) * 170.0 + 40.0, 200, 0.8)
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
				ci.draw_line(Vector2(x - 10, 117), Vector2(x - 3, 126), Color("#3fae55"), 6.0, true)
				ci.draw_line(Vector2(x - 3, 126), Vector2(x + 12, 107), Color("#3fae55"), 6.0, true)


# --- Red Light, Green Light ---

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
		Buildings.tree(ci, cx() - 200, 446, 1.1)
		Buildings.tree(ci, cx() + 120, 446, 0.9)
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
		Characters.draw_char(ci, caller, Art.xf(cx() + 316, 486, 0.8, -1.0 if light == "red" else 1.0), {})
		Art.reset_transform(ci)
		if light == "red":
			Art.txt(ci, "👀", cx() + 300, 318, 30, Color.WHITE)
		if caught <= 0.0 or int(caught * 10.0) % 2 == 0:   # blinks after being caught
			Characters.draw_char(ci, G.me(), Art.xf(px(), 492, 0.85), {"walk": walk})
			Art.reset_transform(ci)
		if pos == 0.0 and score == 0 and t < 8.0:
			Art.txt(ci, "Hold down to run. Let go on red!", cx(), 240, 22, Color("#667"))


# --- Hide and Seek ---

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
					Characters.draw_char(ci, who[k].c, Art.xf(p.x + 10.0 + up * (24.0 if SPOTS[i][0] == "tree" else 34.0), p.y, 0.6), {})
				else:
					Characters.draw_char(ci, who[k].c, Art.xf(p.x, p.y - (tall - 62.0) * up, 0.6), {})
				Art.reset_transform(ci)
				Art.txt(ci, "hee hee!", p.x + 10, p.y - tall - 60.0, 18, Color("#667"))
			_thing(ci, SPOTS[i][0], Vector2(p.x + sx, p.y))
			if k >= 0 and who[k].found:
				var hop = abs(sin(who[k].hop * 7.0)) * 14.0 * max(0.0, 1.0 - who[k].hop)
				Characters.draw_char(ci, who[k].c, Art.xf(p.x + 8, p.y + 6 - hop, 0.62), {})
				Art.reset_transform(ci)
		var left = who.filter(func(w): return not w.found).size()
		Art.txt(ci, "Friends still hiding: %d" % left, cx(), 100, 24, Color("#444455"))
		if rnd == 0 and score == 0 and t < 6.0:
			Art.txt(ci, "Watch for someone peeking, then tap that spot!", cx(), 134, 19, Color("#667"))


# --- Treat Catch ---

class Treats extends Games.Game:
	var px := 480.0
	var tx := 480.0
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

	func update(dt: float) -> void:
		if abs(tx - px) > 4.0:
			face = sign(tx - px)
			px = move_toward(px, tx, 560.0 * dt)
			walk += dt * 14.0
		else:
			walk = 0.0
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
					bad(it.x, 380, "Pee-yew!")
				else:
					good(it.x, 380)
		items = items.filter(func(it): return not it.gone and it.y < 600.0)

	func down(x: float, _y: float) -> void:
		tx = clamp(x, 50.0, vw - 50.0)

	func move(x: float, _y: float) -> void:
		tx = clamp(x, 50.0, vw - 50.0)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe9ff"))
		ci.draw_rect(Rect2(-200, 450, vw + 400, 2000), Color("#7fd18b"))
		Buildings.tree(ci, 90, 460, 1.3)
		Buildings.tree(ci, vw - 90, 460, 1.1)
		for it in items:
			Art.txt(ci, "🧦" if it.bad else "🦴", it.x, it.y, 44, Color.WHITE)
		var p = G.my_pet()
		if not p.is_empty():
			Pets.draw_pet(ci, p, Art.xf(px, 486, 1.6, face), {"walk": walk})


# --- Pet Hide and Seek ---

class Hide extends Games.Game:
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
					Pets.draw_pet(ci, p, Art.xf(pos.x - 26, pos.y + 40 - 100 * up, 1.5), {})
			Art.ell(ci, pos.x, pos.y + 30, 104, 60, Color("#4fb86a"))
			Art.ell(ci, pos.x - 56, pos.y + 46, 54, 40, Color("#5fc97a"))
			Art.ell(ci, pos.x + 58, pos.y + 48, 58, 38, Color("#5fc97a"))
			if phase == "reveal" and i == choice and i != pet_bush:
				var xc = Vector2(pos.x, pos.y - 40)
				ci.draw_line(xc + Vector2(-20, -20), xc + Vector2(20, 20), Color("#ff6b6b"), 10.0, true)
				ci.draw_line(xc + Vector2(-20, 20), xc + Vector2(20, -20), Color("#ff6b6b"), 10.0, true)
