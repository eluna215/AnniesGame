extends RefCounted
## Shared board, scoring, and timing for the arithmetic and missing-letter quizzes.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


class Quiz extends Games.Game:
	var backdrop := Color.WHITE
	var q := {}
	var lock := 0.0
	var picked := -1

	func _init() -> void:
		pay = 4.0
		time = 45.0
		job = false

	func init() -> void:
		gen()

	func gen() -> void:
		picked = -1
		var before: String = q.get("prompt", "")
		_make()
		# Avoid showing the same prompt twice in a row.
		for k in 8:
			if q.prompt != before:
				break
			_make()

	func _make() -> void:
		pass

	func layout() -> Array:
		var n = q.choices.size()
		var w = 190.0
		var gap = 24.0
		var total = n * w + (n - 1) * gap
		var out = []
		for i in n:
			out.append({"x": cx() - total * 0.5 + i * (w + gap), "y": 372.0, "w": w, "h": 110.0})
		return out

	func update(dt: float) -> void:
		if lock > 0.0:
			lock -= dt
			if lock <= 0.0:
				gen()

	func draw(ci: CanvasItem) -> void:
		bg(ci, backdrop)
		Art.rr(ci, cx() - 330, 84, 660, 256, 26, Color("#a8713f"))
		Art.rr(ci, cx() - 314, 100, 628, 224, 14, Color("#2f6b4f"))
		var tc = Color.WHITE
		if q.emoji != "":
			Art.txt(ci, q.emoji, cx(), 170, 84, Color.WHITE)
			Art.txt(ci, q.prompt, cx(), 272, 40, tc)
		else:
			Art.txt(ci, q.prompt, cx(), 212, 76, tc)
		var L = layout()
		for i in L.size():
			var col = Color.WHITE
			if picked >= 0:
				if i == q.answer:
					col = Color("#8fe39a")
				elif i == picked:
					col = Color("#ff9a9a")
			var s: String = q.choices[i]
			Art.button(ci, L[i], col, s, 52 if s.length() <= 2 else 32)

	func down(x: float, y: float) -> void:
		if lock > 0.0:
			return
		var L = layout()
		for i in L.size():
			if Art.hit(L[i], x, y):
				picked = i
				if i == q.answer:
					good(x, y - 40)
					lock = 0.45
				else:
					time -= 4.0
					bad(x, y - 40, "-4 seconds!")
					lock = 1.0
