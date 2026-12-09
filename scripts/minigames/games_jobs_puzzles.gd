extends RefCounted
## Shared sorting and odd-one-out games for jobs around town.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"mailsort", "healthy", "coinsort":
			return Sort.new(id)
		"clue", "cavity", "chick":
			return OddOne.new(id)
	return null


# --- Sorting: tap the right bin ---
# Used by the mail carrier (letters), the doctor (food) and the bank teller (coins).

class Sort extends Games.Game:
	const MAIL_COLS := ["#ff6b6b", "#4d96ff", "#ffd93d", "#6bcb77"]
	const GOOD_FOOD := ["🍎", "🥕", "🥦", "🍌", "🍇", "🥛", "🍓", "🥬", "🍊", "🥚", "🐟", "🍅"]
	const TREATS := ["🍩", "🍭", "🍬", "🍫", "🍰", "🧁", "🍪", "🍦"]
	const COINS := [1, 2, 5, 10]
	const COIN_COL := {1: "#d99a5b", 2: "#c9d3e0", 5: "#ffd23f", 10: "#ffb400"}
	var kind := "mailsort"
	var item := {}         # {bin, pic}
	var slide := 0.0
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
				how = "Every letter has a coloured stamp. Tap the mailbox with the same colour!\nA wrong mailbox costs a little time."
				hat = "mail"
			"healthy":
				title = "Healthy or Treat?"
				how = "Help the patients eat well! Is the food good for you every day, or just a treat?\nTap the right basket."
				hat = "doctor"
			"coinsort":
				title = "Coin Sorting"
				how = "The coins are all mixed up. Tap the jar with the same number as the coin!\nA wrong jar costs a little time."

	func init() -> void:
		next()

	func bins() -> int:
		match kind:
			"healthy":
				return 2
			"coinsort":
				return 4
		return 3 if score < 6 else 4

	func next() -> void:
		var last = item.get("bin", -1)
		var b = randi() % bins()
		if b == last and randf() < 0.6:
			b = (b + 1) % bins()
		item = {"bin": b, "pic": ""}
		if kind == "healthy":
			item.pic = (GOOD_FOOD if b == 0 else TREATS).pick_random()
		slide = 0.0
		wrong = -1

	func bin_rect(i: int) -> Dictionary:
		var n = bins()
		var w = 150.0 if n <= 3 else 132.0
		return {"x": cx() + (i - (n - 1) * 0.5) * (w + 14.0) - w * 0.5, "y": 352.0, "w": w, "h": 150.0}

	func update(dt: float) -> void:
		slide = min(1.0, slide + dt * 4.0)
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

	func coin(ci: CanvasItem, v: int, x: float, y: float, r: float) -> void:
		var c = Color(COIN_COL[v])
		Art.circ(ci, x, y + r * 0.1, r, c.darkened(0.3))
		Art.circ(ci, x, y, r, c)
		Art.circ(ci, x, y, r * 0.78, c.lightened(0.25))
		Art.txt(ci, str(v), x, y, int(r * 0.95), Color("#5a4420"))

	func draw(ci: CanvasItem) -> void:
		bg(ci, {"mailsort": Color("#cfe6ff"), "healthy": Color("#d9f4f1"), "coinsort": Color("#e6efe2")}[kind])
		ci.draw_rect(Rect2(-200, 330, vw + 400, 2000), Color(0, 0, 0, 0.06))
		# the thing to sort, sliding in from the top
		var iy = lerp(40.0, 200.0, slide)
		var a = 1.0 - clamp(lock / 0.3, 0.0, 1.0) if lock > 0.0 else 1.0
		match kind:
			"mailsort":
				Art.rr(ci, cx() - 110, iy - 66, 220, 132, 12, Color(1, 1, 1, a))
				Art.polyf(ci, [cx() - 110, iy - 56, cx(), iy + 6, cx() + 110, iy - 56, cx() + 110, iy - 62, cx() - 110, iy - 62], Color(0.91, 0.93, 0.96, a))
				Art.rr(ci, cx() + 40, iy - 52, 56, 56, 8, Color(Color(MAIL_COLS[item.bin]), a))
				Art.rr(ci, cx() + 48, iy - 44, 40, 40, 5, Color(1, 1, 1, 0.45 * a))
				for k in 3:
					Art.rr(ci, cx() - 88, iy + 20 + k * 13, 100 - k * 20, 6, 3, Color(0.79, 0.83, 0.88, a))
			"healthy":
				Art.circ(ci, cx(), iy, 74, Color(1, 1, 1, a))
				Art.txt(ci, item.pic, cx(), iy, 84, Color(1, 1, 1, a))
			"coinsort":
				if a > 0.5:
					coin(ci, COINS[item.bin], cx(), iy, 62)
		Art.txt(ci, {"mailsort": "Which mailbox?", "healthy": "Good every day, or a treat?", "coinsort": "Which jar?"}[kind], cx(), 312, 20, Color("#667"))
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
				"healthy":
					var col = Color("#8fe39a") if i == 0 else Color("#ffb3d1")
					Art.rr(ci, mx - r.w * 0.5, r.y + 5, r.w, r.h - 10, 26, col.darkened(0.2))
					Art.rr(ci, mx - r.w * 0.5, r.y, r.w, r.h - 10, 26, col)
					Art.txt(ci, "🥦" if i == 0 else "🍭", mx, r.y + 52, 50, Color.WHITE)
					Art.txt(ci, "Good for you" if i == 0 else "Just a treat", mx, r.y + 112, 17, Color("#444455"))
				"coinsort":
					Art.rr(ci, mx - r.w * 0.5 + 10, r.y + 26, r.w - 20, r.h - 30, 22, Color(1, 1, 1, 0.75))
					Art.rr(ci, mx - r.w * 0.5 + 22, r.y + 10, r.w - 44, 22, 8, Color("#b07a4a"))
					coin(ci, COINS[i], mx, r.y + 92, 30)


# --- Spot the one that is different ---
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
