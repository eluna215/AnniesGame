extends RefCounted
## Finding missing letters and spelling whole words.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")
const School = preload("res://scripts/minigames/games_school.gd")

const WORD_LIST := [["CAT", "🐱"], ["DOG", "🐶"], ["SUN", "☀️"], ["FISH", "🐟"], ["BIRD", "🐦"], ["TREE", "🌳"],
	["CAKE", "🍰"], ["STAR", "⭐"], ["BOOK", "📖"], ["FROG", "🐸"], ["MOON", "🌙"], ["BEAR", "🐻"],
	["DUCK", "🦆"], ["SHIP", "🚢"], ["MILK", "🥛"], ["APPLE", "🍎"], ["HOUSE", "🏠"], ["TRAIN", "🚂"],
	["PIG", "🐷"], ["COW", "🐮"], ["BEE", "🐝"], ["HAT", "🎩"], ["BUS", "🚌"], ["CAR", "🚗"], ["KEY", "🔑"], ["EGG", "🥚"],
	["BALL", "⚽"], ["DRUM", "🥁"], ["LION", "🦁"], ["BOAT", "⛵"], ["CORN", "🌽"], ["SOCK", "🧦"], ["RING", "💍"],
	["BELL", "🔔"], ["GOAT", "🐐"], ["CRAB", "🦀"], ["PEAR", "🍐"], ["ROSE", "🌹"], ["SHOE", "👟"], ["KITE", "🪁"],
	["HORSE", "🐴"], ["MOUSE", "🐭"], ["SNAKE", "🐍"], ["PIZZA", "🍕"], ["TIGER", "🐯"], ["WHALE", "🐳"], ["ROBOT", "🤖"],
	["CLOCK", "⏰"], ["LEMON", "🍋"], ["BREAD", "🍞"], ["SHEEP", "🐑"], ["ZEBRA", "🦓"], ["CHAIR", "🪑"]]


static func make(id: String):
	match id:
		"spell":
			return MissingLetter.new()
		"words":
			return Words.new()
	return null


# --- Missing letter ---

class MissingLetter extends School.Quiz:
	func _init() -> void:
		super()
		title = "Homework"
		how = "Which letter is missing from the word?"
		backdrop = Color("#ffe9b0")

	func _make() -> void:
		var w = WORD_LIST[Games.Bag.next("spell", WORD_LIST.size())]
		var word: String = w[0]
		var i = randi() % word.length()
		var letter = word[i]
		var shown = ""
		for k in word.length():
			shown += ("_" if k == i else word[k]) + " "
		var ch = [letter]
		while ch.size() < 3:
			var l = char(65 + randi() % 26)
			if not ch.has(l):
				ch.append(l)
		ch.shuffle()
		q = {"prompt": shown.strip_edges(), "emoji": w[1], "choices": ch, "answer": ch.find(letter)}


# --- Hard letters: spell the word ---

class Words extends Games.Game:
	var word := ""
	var pic := ""
	var tiles := []
	var pos := 0
	var wait := 0.0
	var wrong := -1
	var shake := 0.0

	func _init() -> void:
		title = "Spelling Class"
		how = "Look at the picture and spell the word.\nTap the letters in the right order! A wrong letter costs time."
		job = false
		pay = 6.0
		time = 60.0

	func init() -> void:
		gen()

	func gen() -> void:
		var w = WORD_LIST[Games.Bag.next("words", WORD_LIST.size())]
		word = w[0]
		pic = w[1]
		pos = 0
		tiles = []
		for i in word.length():
			tiles.append({"ch": word[i], "used": false})
		while tiles.size() < word.length() + 2:
			var l = char(65 + randi() % 26)
			if not word.contains(l):
				tiles.append({"ch": l, "used": false})
		tiles.shuffle()

	func rect(i: int) -> Dictionary:
		var n = tiles.size()
		return {"x": cx() - n * 56.0 + i * 112.0 + 6.0, "y": 404.0, "w": 100.0, "h": 100.0}

	func update(dt: float) -> void:
		shake = max(0.0, shake - dt)
		if wait > 0.0:
			wait -= dt
			if wait <= 0.0:
				gen()

	func down(x: float, y: float) -> void:
		if wait > 0.0:
			return
		for i in tiles.size():
			if not tiles[i].used and Art.hit(rect(i), x, y):
				if tiles[i].ch == word[pos]:
					tiles[i].used = true
					pos += 1
					Snd.sfx("pop")
					if pos == word.length():
						good(cx(), 150)
						wait = 0.9
				else:
					time -= 3.0
					wrong = i
					shake = 0.35
					bad(x, y - 50, "-3 seconds!")
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#ffe9b0"))
		Art.rr(ci, cx() - 330, 84, 660, 290, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 316, 98, 632, 262, 14, Color("#2f6b4f"))
		Art.txt(ci, pic, cx(), 176, 96, Color.WHITE)
		var n = word.length()
		for i in n:
			var sx = cx() + (i - (n - 1) * 0.5) * 78.0
			Art.rr(ci, sx - 30, 318, 60, 6, 3, Color(1, 1, 1, 0.8))
			if i < pos:
				Art.txt(ci, word[i], sx, 286, 52, Color("#ffe066") if wait > 0.0 else Color.WHITE)
		for i in tiles.size():
			var r = rect(i)
			if tiles[i].used:
				Art.rr(ci, r.x, r.y, r.w, r.h, 20, Color(1, 1, 1, 0.3))
				continue
			var sx = sin(shake * 70.0) * 7.0 if (i == wrong and shake > 0.0) else 0.0
			Art.button(ci, {"x": r.x + sx, "y": r.y, "w": r.w, "h": r.h}, Color("#ffb3b3") if (i == wrong and shake > 0.0) else Color.WHITE, tiles[i].ch, 52)
