extends RefCounted
## The teacher job and its three difficulty levels.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"teacher":
			return Teach.new()
	return null


# --- Teacher: check the sums ---
# Each sum is shown as dots and numbers. Is the answer on the board right or wrong?

class Teach extends Games.Game:
	var lv := 0
	var a := 1
	var b := 1
	var minus := false
	var shown := 2
	var right := true
	var lock := 0.0
	var picked := -1

	func _init() -> void:
		title = "Teacher"
		how = "A pupil wrote a sum on the board. Count the dots to check it, then tap Right or Wrong!\nEasy: adding small numbers.  Medium: adding and taking away.  Hard: only dots, so count carefully."
		hat = "teacher"
		pay = 4.0
		time = 45.0

	func init() -> void:
		lv = G.level("teacher")
		gen()

	func answer() -> int:
		return a - b if minus else a + b

	func gen() -> void:
		picked = -1
		var top = [5, 9, 10][lv]
		# never the same two numbers as the sum before
		var was = [a, b]
		for k in 8:
			a = randi_range(1, top)
			b = randi_range(1, top)
			if not (was.has(a) and was.has(b)):
				break
		minus = lv > 0 and randf() < 0.45
		if minus and a < b:
			var tmp = a
			a = b
			b = tmp
		right = randf() < 0.5
		shown = answer()
		if not right:
			var off = [-2, -1, 1, 2]
			off.shuffle()
			for o in off:
				if answer() + o >= 0:
					shown = answer() + o
					break

	func btn(i: int) -> Dictionary:
		return {"x": cx() - 214.0 + i * 228.0, "y": 388.0, "w": 200.0, "h": 104.0}

	func update(dt: float) -> void:
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				gen()

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		for i in 2:
			if Art.hit(btn(i), x, y):
				picked = i
				if (i == 0) == right:
					good(x, y - 40)
					lock = 0.5
				else:
					time -= 4.0
					bad(x, y - 40, "-4 seconds!")
					lock = 1.6

	## A group of dots, five to a row, centred on (x, y).
	func dots(ci: CanvasItem, n: int, x: float, y: float, col: Color) -> void:
		var rows = int(ceil(n / 5.0))
		for i in n:
			var r = i / 5
			var in_row = min(5, n - r * 5)
			var px = x + ((i % 5) - (in_row - 1) * 0.5) * 25.0
			var py = y + (r - (rows - 1) * 0.5) * 25.0
			Art.circ(ci, px, py, 10, col)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#cfe0ff"))
		Art.rr(ci, cx() - 330, 84, 660, 276, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 314, 100, 628, 244, 14, Color("#2f6b4f"))
		var show_nums = lv < 2
		var lx = cx() - 226.0
		var rx = cx() - 46.0
		dots(ci, a, lx, 176, Color("#ffd93d"))
		dots(ci, b, rx, 176, Color("#8fd3ff"))
		if show_nums:
			Art.txt(ci, str(a), lx, 262, 50, Color.WHITE)
			Art.txt(ci, str(b), rx, 262, 50, Color.WHITE)
		else:
			Art.txt(ci, "?", lx, 262, 40, Color(1, 1, 1, 0.5))
			Art.txt(ci, "?", rx, 262, 40, Color(1, 1, 1, 0.5))
		var oy = 262.0 if show_nums else 176.0
		Art.txt(ci, "-" if minus else "+", (lx + rx) * 0.5, oy, 50, Color.WHITE)
		Art.txt(ci, "=", cx() + 86, 218, 60, Color.WHITE)
		Art.txt(ci, str(shown), cx() + 204, 216, 96, Color("#fff3b0"))
		if lock > 0.0 and picked >= 0 and (picked == 0) != right:
			# after a wrong answer, show what the sum really makes
			Art.txt(ci, "It makes %d" % answer(), cx() + 204, 310, 22, Color("#ffb3b3"))
		for i in 2:
			var col = Color.WHITE
			if picked >= 0:
				if (i == 0) == right:
					col = Color("#8fe39a")
				elif i == picked:
					col = Color("#ff9a9a")
			var r = btn(i)
			Art.button(ci, r, col)
			var m = Vector2(r.x + 46, r.y + r.h * 0.5)
			if i == 0:
				ci.draw_line(m + Vector2(-14, 0), m + Vector2(-4, 12), Color("#3fae55"), 8.0, true)
				ci.draw_line(m + Vector2(-4, 12), m + Vector2(16, -14), Color("#3fae55"), 8.0, true)
			else:
				ci.draw_line(m + Vector2(-13, -13), m + Vector2(13, 13), Color("#ff6b6b"), 8.0, true)
				ci.draw_line(m + Vector2(-13, 13), m + Vector2(13, -13), Color("#ff6b6b"), 8.0, true)
			Art.txt(ci, "Right" if i == 0 else "Wrong", r.x + 126, r.y + r.h * 0.5, 30, Color("#444455"))
