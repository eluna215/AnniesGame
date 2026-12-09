extends RefCounted
## Counting dots and answering addition and subtraction questions.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")
const School = preload("res://scripts/minigames/games_school.gd")


static func make(id: String):
	match id:
		"math":
			return Count.new()
		"sums":
			return Sums.new()
	return null


# --- Counting class ---

class Count extends Games.Game:
	const PAT := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8],
		7: [0, 2, 3, 4, 5, 6, 8], 8: [0, 1, 2, 3, 5, 6, 7, 8], 9: [0, 1, 2, 3, 4, 5, 6, 7, 8]}
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77"]
	var target := 1
	var counts := []
	var answer := 0
	var picked := -1
	var lock := 0.0

	func _init() -> void:
		title = "Counting Class"
		how = "Look at the big number, then tap the card with that many dots!\nA wrong card makes the clock run down faster."
		job = false
		pay = 4.0
		time = 45.0

	func init() -> void:
		gen()

	func gen() -> void:
		picked = -1
		var last = target
		while target == last:
			target = randi_range(1, 9)
		counts = [target]
		while counts.size() < 3:
			var w = target + [-2, -1, 1, 2].pick_random()
			if w >= 1 and w <= 9 and not counts.has(w):
				counts.append(w)
		counts.shuffle()
		answer = counts.find(target)

	func cards() -> Array:
		var out = []
		for i in 3:
			out.append({"x": cx() - 315 + i * 220.0, "y": 262.0, "w": 190.0, "h": 190.0})
		return out

	func update(dt: float) -> void:
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				if picked == answer:
					gen()
				picked = -1

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		var C = cards()
		for i in 3:
			if Art.hit(C[i], x, y):
				picked = i
				if i == answer:
					good(x, y - 60)
					lock = 0.45
				else:
					time -= 4.0
					bad(x, y - 60, "-4 seconds!")
					lock = 0.6

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#bfe3c8"))
		Art.rr(ci, cx() - 330, 80, 660, 160, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 316, 94, 632, 132, 14, Color("#2f6b4f"))
		Art.txt(ci, "Find", cx() - 150, 160, 40, Color(1, 1, 1, 0.85))
		Art.circ(ci, cx(), 160, 54, Color("#ffd93d"))
		Art.txt(ci, str(target), cx(), 160, 84, Color("#444455"))
		Art.txt(ci, "dots", cx() + 150, 160, 40, Color(1, 1, 1, 0.85))
		var C = cards()
		for i in 3:
			var col = Color.WHITE
			if picked >= 0 and i == picked:
				col = Color("#8fe39a") if i == answer else Color("#ff9a9a")
			Art.button(ci, C[i], col)
			for slot in PAT[counts[i]]:
				Art.circ(ci, C[i].x + 45 + (slot % 3) * 50.0, C[i].y + 45 + (slot / 3) * 50.0, 18, Color(COLS[i]))


# --- Addition and subtraction ---

class Sums extends School.Quiz:
	func _init() -> void:
		super()
		title = "Sums Class"
		how = "Add or take away, then tap the right answer!\nA wrong answer makes the clock run down faster."
		backdrop = Color("#bfe3c8")

	func _make() -> void:
		var a = randi_range(1, 9)
		var b = randi_range(1, 9)
		var ans = a + b
		var op = "+"
		if randf() < 0.4:
			if a < b:
				var tmp = a
				a = b
				b = tmp
			ans = a - b
			op = "−"
		var ch = [ans]
		while ch.size() < 3:
			var w = ans + [-3, -2, -1, 1, 2, 3].pick_random()
			if w >= 0 and not ch.has(w):
				ch.append(w)
		ch.shuffle()
		var labels = []
		for v in ch:
			labels.append(str(v))
		q = {"prompt": "%d %s %d = ?" % [a, op, b], "emoji": "", "choices": labels, "answer": ch.find(ans)}
