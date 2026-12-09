extends RefCounted
## Shape recognition and shape patterns.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"shapes", "pattern":
			return Shapes.new(id)
	return null


# --- Shapes class: find it / what comes next ---

class Shapes extends Games.Game:
	const IDS := ["circle", "square", "triangle", "star", "heart", "diamond"]
	const COLS := Games.ACTIVITY_COLORS
	var kind := "shapes"
	var seq := []          # pattern mode: the row of shapes shown
	var choices := []      # each is [shape id, color]
	var answer := 0
	var picked := -1
	var lock := 0.0

	func _init(k: String) -> void:
		kind = k
		job = false
		pay = 4.0
		time = 45.0
		if k == "shapes":
			title = "Shape Class"
			how = "Read the name, then tap the right shape!\nA wrong answer makes the clock run down faster."
		else:
			title = "Pattern Class"
			how = "Look at the row of shapes. Which one comes next?\nA wrong answer makes the clock run down faster."

	func init() -> void:
		gen()

	func gen() -> void:
		picked = -1
		var ids = IDS.duplicate()
		ids.shuffle()
		var cols = COLS.duplicate()
		cols.shuffle()
		if kind == "shapes":
			choices = [[ids[0], cols[0]], [ids[1], cols[1]], [ids[2], cols[2]]]
			answer = randi() % 3
			return
		var el = [[ids[0], cols[0]], [ids[1], cols[1]], [ids[2], cols[2]]]
		var unit = [[0, 1], [0, 1], [0, 0, 1], [0, 1, 1], [0, 1, 2]].pick_random()
		seq = []
		var n = 6 if unit.size() == 3 else 5
		for i in n:
			seq.append(el[unit[i % unit.size()]])
		var right = el[unit[n % unit.size()]]
		choices = [el[0], el[1], el[2]]
		choices.shuffle()
		answer = choices.find(right)

	func cards() -> Array:
		var out = []
		for i in 3:
			out.append({"x": cx() - 315 + i * 220.0, "y": 330.0, "w": 190.0, "h": 170.0})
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
					lock = 0.5
				else:
					time -= 4.0
					bad(x, y - 60, "-4 seconds!")
					lock = 0.6

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#d9ecff"))
		Art.rr(ci, cx() - 350, 84, 700, 216, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 336, 98, 672, 188, 14, Color("#2f6b4f"))
		if kind == "shapes":
			Art.txt(ci, "Tap the", cx(), 150, 34, Color(1, 1, 1, 0.85))
			Art.txt(ci, Art.SHAPE_NAMES[choices[answer][0]], cx(), 218, 70, Color("#ffe066"))
		else:
			var n = seq.size() + 1
			for i in n:
				var sx = cx() + (i - (n - 1) * 0.5) * 92.0
				if i < seq.size():
					Art.shape(ci, seq[i][0], sx, 176, 34, Color(seq[i][1]))
				else:
					Art.rr(ci, sx - 40, 136, 80, 80, 14, Color(1, 1, 1, 0.2))
					Art.txt(ci, "?", sx, 176, 54, Color.WHITE)
			Art.txt(ci, "What comes next?", cx(), 252, 26, Color(1, 1, 1, 0.85))
		var C = cards()
		for i in 3:
			var col = Color.WHITE
			if picked >= 0 and i == picked:
				col = Color("#8fe39a") if i == answer else Color("#ff9a9a")
			Art.button(ci, C[i], col)
			Art.shape(ci, choices[i][0], C[i].x + 95, C[i].y + 84, 54, Color(choices[i][1]))
