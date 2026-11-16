extends RefCounted
## The clinic jobs: the dentist's tooth cleaning and the doctor's patients. Both give the
## player a tray of tools and show what each tool does. Same rules as games.gd.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"dentist":
			return Dentist.new()
		"doctor":
			return Doctor.new()
	return null


class Kit:
	static func reset(ci: CanvasItem) -> void:
		ci.draw_set_transform_matrix(Transform2D())

	## A star that is simply not drawn once it has shrunk to nothing.
	static func spark(ci: CanvasItem, x: float, y: float, r: float, col: Color, n := 4) -> void:
		if r > 1.5:
			Art.star(ci, x, y, r, col, n)

	## Little things that fly about: foam, water drops and sparkles.
	## kind 0 = foam bubble, 1 = water drop, 2 = sparkle
	static func puff(list: Array, kind: int, p: Vector2, spread := 14.0) -> void:
		var v = Vector2(randf_range(-60, 60), randf_range(-70, -10))
		if kind == 1:
			v = Vector2(randf_range(-90, 90), randf_range(-40, 120))
		elif kind == 2:
			v = Vector2(randf_range(-80, 80), randf_range(-110, 30))
		list.append({"k": kind, "p": p + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)), "v": v,
			"t": 0.0, "life": randf_range(0.35, 0.7), "r": randf_range(4.0, 9.0)})

	static func step(list: Array, dt: float) -> Array:
		for f in list:
			f.t += dt
			if f.k == 1:
				f.v.y += 620.0 * dt
			f.p += f.v * dt
		return list.filter(func(f): return f.t < f.life)

	static func draw(ci: CanvasItem, list: Array) -> void:
		for f in list:
			var a = 1.0 - f.t / f.life
			match f.k:
				0:
					Art.circ(ci, f.p.x, f.p.y, f.r * (0.6 + f.t) + 1.5, Color(0.62, 0.82, 1.0, 0.55 * a))
					Art.circ(ci, f.p.x, f.p.y, f.r * (0.6 + f.t), Color(1, 1, 1, 0.9 * a))
				1:
					Art.circ(ci, f.p.x, f.p.y, f.r * 0.7, Color(0.45, 0.8, 1.0, 0.9 * a))
				_:
					spark(ci, f.p.x, f.p.y, f.r * 1.6 * a, Color(1.0, 0.88, 0.4, a))


# ------------------------------------------------- dentist: clean the teeth
# Each dirty tooth has one of three problems, and each problem needs its own tool:
# yellow stains -> toothbrush, bits of food -> water sprayer, germs -> polisher.

class Dentist extends Games.Game:
	const TOOLS := [["brush", "Brush", "stain"], ["water", "Water", "food"], ["polish", "Polisher", "germ"]]
	const HINT := {"stain": "Use the brush!", "food": "Use the water!", "germ": "Use the polisher!"}
	const WHITE := Color("#fcfcf7")
	var teeth := []        # [{k, d, shine, wob}]  k: "" | "stain" | "food" | "germ"
	var tool := 0
	var pos := Vector2(-999, -999)
	var pressing := false
	var wait := 0.0
	var skin := Color("#f6c8a0")
	var bits := []
	var spawn := 0.0
	var hint_cd := 0.0

	func _init() -> void:
		title = "Tooth Scrubber"
		how = "Pick a tool, then rub it over the teeth that need it until they sparkle!\n🪥 Brush for yellow stains.  💦 Water for bits of food.  ✨ Polisher for germs."
		hat = "doctor"
		pay = 1.5
		time = 45.0

	func init() -> void:
		patient()

	func patient() -> void:
		teeth = []
		skin = Color(G.OPT.skin.pick_random())
		var kinds = ["stain", "food", "germ"]
		for i in 12:
			teeth.append({"k": "", "d": 0.0, "shine": 0.0, "wob": 0.0})
		var order = range(12)
		order.shuffle()
		var n = 5 + randi() % 3
		for j in n:
			# the first three are one of each kind, so every tool is needed
			teeth[order[j]].k = kinds[j] if j < 3 else kinds.pick_random()
			teeth[order[j]].d = 1.0

	func rect(i: int) -> Dictionary:
		var c = i % 6
		var w = [60.0, 66.0, 72.0, 72.0, 66.0, 60.0][c]
		var mid = [-183.0, -114.0, -39.0, 39.0, 114.0, 183.0][c]
		if i < 6:
			return {"x": cx() + mid - w * 0.5, "y": 150.0, "w": w, "h": 84.0}
		return {"x": cx() + mid - w * 0.5, "y": 282.0, "w": w, "h": 74.0}

	func tool_rect(i: int) -> Dictionary:
		return {"x": cx() + (i - 1) * 186.0 - 85.0, "y": 436.0, "w": 170.0, "h": 86.0}

	func left() -> int:
		var n = 0
		for tt in teeth:
			if tt.d > 0.0:
				n += 1
		return n

	func update(dt: float) -> void:
		bits = Kit.step(bits, dt)
		hint_cd = max(0.0, hint_cd - dt)
		for tt in teeth:
			tt.shine = max(0.0, tt.shine - dt)
			tt.wob = max(0.0, tt.wob - dt)
		if wait > 0.0:
			wait -= dt
			if randf() < dt * 14.0:
				var r = rect(randi() % 12)
				Kit.puff(bits, 2, Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5), 26.0)
			if wait <= 0.0:
				patient()
			return
		if not pressing:
			return
		var fixes: String = TOOLS[tool][2]
		spawn -= dt
		var on_tooth = false
		for i in 12:
			var tt = teeth[i]
			var r = rect(i)
			if pos.x < r.x - 14 or pos.x > r.x + r.w + 14 or pos.y < r.y - 14 or pos.y > r.y + r.h + 14:
				continue
			on_tooth = true
			if tt.d <= 0.0:
				continue
			if tt.k != fixes:
				if hint_cd <= 0.0:
					hint_cd = 1.3
					tt.wob = 0.35
					Snd.sfx("bad")
					pop(r.x + r.w * 0.5, r.y - 6, HINT[tt.k], Color("#ff6b6b"))
				continue
			tt.d -= dt * 1.7
			if tt.d <= 0.0:
				tt.d = 0.0
				tt.shine = 0.7
				good(r.x + r.w * 0.5, r.y)
				for k in 6:
					Kit.puff(bits, 2, Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5), 22.0)
		if on_tooth and spawn <= 0.0:
			spawn = 0.045
			Kit.puff(bits, tool, pos + (Vector2(0, 14) if tool == 1 else Vector2.ZERO))
		if left() == 0:
			wait = 1.1
			pressing = false
			pop(cx(), 120, "Sparkly clean! ✨", Color.WHITE)

	func down(x: float, y: float) -> void:
		for i in 3:
			if Art.hit(tool_rect(i), x, y):
				tool = i
				Snd.sfx("tap")
				return
		if wait > 0.0:
			return
		pressing = true
		pos = Vector2(x, y)
	func move(x: float, y: float) -> void:
		pos = Vector2(x, y)
	func up() -> void:
		pressing = false

	## The tool, with its working end at the origin and its handle pointing down.
	func draw_tool(ci: CanvasItem, id: int, at: Vector2, s: float, busy: bool) -> void:
		var wig = sin(t * 38.0) * 6.0 if (busy and id == 0) else 0.0
		ci.draw_set_transform_matrix(Transform2D(0.5, Vector2(s, s), 0.0, at + Vector2(wig, 0)))
		match id:
			0:
				Art.rr(ci, -8, 6, 16, 132, 8, Color("#4d96ff"))
				Art.rr(ci, -14, -34, 28, 48, 9, Color("#4d96ff"))
				Art.rr(ci, -32, -30, 20, 38, 5, Color.WHITE)
				for k in 4:
					Art.rr(ci, -32, -27 + k * 9.0, 20, 2, 1, Color("#cfe0ff"))
				Art.rr(ci, -4, 30, 8, 60, 4, Color("#8fb8ff"))
			1:
				Art.rr(ci, -8, 6, 16, 132, 8, Color("#c9d3e0"))
				Art.rr(ci, -13, -24, 26, 38, 9, Color("#9aa6b2"))
				Art.rr(ci, -30, -12, 20, 12, 5, Color("#4d96ff"))
				Art.circ(ci, 0, 40, 6, Color("#4d96ff"))
				if busy:
					for k in 3:
						Art.circ(ci, -38 - k * 9.0, -6 + sin(t * 30.0 + k) * 3.0, 4.5 - k, Color(0.45, 0.8, 1.0, 0.9))
			_:
				Art.rr(ci, -8, 6, 16, 132, 8, Color("#c9d3e0"))
				Art.rr(ci, -10, -18, 20, 30, 8, Color("#9aa6b2"))
				Art.rr(ci, -22, -10, 14, 8, 3, Color("#9aa6b2"))
				Art.circ(ci, -30, -6, 16, Color("#ff8ac4"))
				var a = t * (22.0 if busy else 0.0)
				for k in 3:
					Art.circ(ci, -30 + cos(a + k * TAU / 3.0) * 9.0, -6 + sin(a + k * TAU / 3.0) * 9.0, 3.5, Color.WHITE)
		Kit.reset(ci)

	## What the dirt of each kind looks like, at (x, y), sized by how much is left.
	func dirt(ci: CanvasItem, k: String, x: float, y: float, d: float, seed_i: int) -> void:
		match k:
			"stain":
				for p in [[-14, -10, 9], [12, 8, 11], [8, -16, 6]]:
					Art.circ(ci, x + p[0], y + p[1], p[2] * d, Color(0.62, 0.48, 0.16, 0.75))
			"food":
				var cols = [Color("#4f9d3a"), Color("#7cc04a"), Color("#e08a3c")]
				for j in 3:
					var p = [[-13, -8], [10, 10], [9, -15]][j]
					Art.rr(ci, x + p[0] - 9 * d, y + p[1] - 5 * d, 18 * d, 10 * d, 4 * d, cols[(j + seed_i) % 3])
			"germ":
				for j in 2:
					var gx = x + [-12.0, 13.0][j] + sin(t * 7.0 + j * 2.0 + seed_i) * 2.5
					var gy = y + [-8.0, 12.0][j] + cos(t * 6.0 + j + seed_i) * 2.5
					var r = [13.0, 10.0][j] * d
					Art.circ(ci, gx, gy, r, Color("#9b5de5"))
					for a in 6:
						Art.circ(ci, gx + cos(a * TAU / 6.0 + t * 2.0) * r, gy + sin(a * TAU / 6.0 + t * 2.0) * r, r * 0.28, Color("#9b5de5"))
					Art.circ(ci, gx - r * 0.35, gy - r * 0.15, r * 0.26, Color.WHITE)
					Art.circ(ci, gx + r * 0.35, gy - r * 0.15, r * 0.26, Color.WHITE)
					Art.circ(ci, gx - r * 0.35, gy - r * 0.1, r * 0.12, Art.DARK)
					Art.circ(ci, gx + r * 0.35, gy - r * 0.1, r * 0.12, Art.DARK)

	func tooth(ci: CanvasItem, i: int) -> void:
		var r = rect(i)
		var tt = teeth[i]
		var up = i < 6
		var x = r.x + (sin(tt.wob * 60.0) * 5.0 if tt.wob > 0.0 else 0.0)
		var base = WHITE
		if tt.k == "stain":
			base = WHITE.lerp(Color("#e3c95c"), tt.d * 0.9)
		# the tooth: a darker rim, a bright face, and a streak of gloss
		Art.rr(ci, x, r.y, r.w, r.h, 22, base.darkened(0.14))
		Art.rr(ci, x + 3, r.y + (0.0 if up else 4.0), r.w - 6, r.h - 4, 20, base)
		Art.rr(ci, x + 11, r.y + (26.0 if up else 14.0), 8, r.h * 0.42, 4, Color(1, 1, 1, 0.8))
		if i % 6 == 0 or i % 6 == 5:
			# back teeth have a little groove
			Art.rr(ci, x + r.w * 0.5 - 1.5, r.y + (r.h - 30.0 if up else 8.0), 3, 20, 1.5, base.darkened(0.12))
		if tt.d > 0.0:
			dirt(ci, tt.k, x + r.w * 0.5, r.y + r.h * 0.5 + (8.0 if up else -4.0), tt.d, i)
		elif tt.shine > 0.0:
			Kit.spark(ci, x + r.w * 0.5, r.y + r.h * 0.5, 30 * tt.shine / 0.7, Color("#ffe066"))
		else:
			# clean teeth twinkle now and then
			var tw = sin(t * 2.2 + i * 1.7)
			if tw > 0.93:
				Kit.spark(ci, x + r.w - 16, r.y + (30.0 if up else 20.0), 9 * (tw - 0.93) / 0.07, Color(1, 1, 1, 0.95))

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#c9f0f2"))
		# the patient's face, lips and open mouth
		Art.circ(ci, cx(), 262, 372, skin)
		Art.circ(ci, cx() - 318, 300, 46, Color(1.0, 0.45, 0.5, 0.28))
		Art.circ(ci, cx() + 318, 300, 46, Color(1.0, 0.45, 0.5, 0.28))
		Art.rr(ci, cx() - 268, 104, 536, 306, 118, Color("#d9566b"))
		Art.rr(ci, cx() - 250, 120, 500, 274, 104, Color("#6e1f2c"))
		Art.ell(ci, cx(), 316, 150, 50, Color("#ff7b8a"))
		Art.rr(ci, cx() - 2, 276, 4, 60, 2, Color("#f0667a"))
		for i in 12:
			tooth(ci, i)
		# the gums cover the roots, with a bump over each tooth
		for row in 2:
			var gy = 124.0 if row == 0 else 344.0
			Art.rr(ci, cx() - 232, gy, 464, 40, 20, Color("#ff8fa3"))
			for i in 6:
				var r = rect(row * 6 + i)
				Art.ell(ci, r.x + r.w * 0.5, gy + (34.0 if row == 0 else 6.0), r.w * 0.5 + 2, 12, Color("#ff8fa3"))
		Kit.draw(ci, bits)
		# the tool tray
		for i in 3:
			var r = tool_rect(i)
			Art.button(ci, r, Color("#ffe066") if i == tool else Color.WHITE)
			draw_tool(ci, i, Vector2(r.x + 54, r.y + 34), 0.42, false)
			Art.txt(ci, TOOLS[i][1], r.x + 112, r.y + 26, 17, Color("#444455"))
			# a little picture of what this tool cleans
			if i == 0:
				Art.rr(ci, r.x + 100, r.y + 44, 24, 28, 8, Color("#e3c95c"))
			else:
				dirt(ci, TOOLS[i][2], r.x + 112, r.y + 60, 0.75, 0)
		if pressing and pos.y < 430.0:
			draw_tool(ci, tool, pos, 1.0, true)


# ------------------------------------------------- doctor: help the patients
# A patient walks in and says what is wrong. Pick the right tool from the tray and
# watch it work. Later patients can have two things wrong.

class Doctor extends Games.Game:
	const S := 1.7          # how big the patient is drawn
	const FLOOR := 432.0
	const TOOLS := [["🌡️", "Thermometer"], ["🩹", "Bandage"], ["🧊", "Ice pack"], ["🩺", "Stethoscope"], ["🥄", "Medicine"], ["🔦", "Ear light"]]
	# what is wrong, which tool fixes it, and where on the patient it goes (from the feet)
	const AILS := [
		{"say": "I feel so hot!", "tool": 0, "spot": Vector2(26, -168), "mark": "hot"},
		{"say": "I scraped my knee!", "tool": 1, "spot": Vector2(-22, -44), "mark": "knee"},
		{"say": "I bumped my head!", "tool": 2, "spot": Vector2(26, -218), "mark": "bump"},
		{"say": "Is my heart okay?", "tool": 3, "spot": Vector2(0, -104), "mark": "heart"},
		{"say": "I have a bad cough!", "tool": 4, "spot": Vector2(10, -160), "mark": "cough"},
		{"say": "My ear hurts!", "tool": 5, "spot": Vector2(76, -188), "mark": "ear"},
	]
	var c := {}
	var px := -90.0
	var phase := "in"      # in, wait, fly, treat, wrong, happy, out
	var ft := 0.0
	var ails := []         # what is still wrong (numbers into AILS)
	var bandaged := false
	var picked := -1
	var idle := 0.0
	var bits := []

	func _init() -> void:
		title = "Doctor"
		how = "Each patient tells you what is wrong. Tap the tool that will help and watch it work!\nSome patients need two things. A wrong tool costs a little time."
		hat = "doctor"
		pay = 4.0
		time = 45.0

	func init() -> void:
		new_patient()

	func home_x() -> float:
		return cx() - 170.0

	func new_patient() -> void:
		c = G.random_char()
		var all = range(AILS.size())
		all.shuffle()
		ails = all.slice(0, 2 if (score >= 3 and randf() < 0.5) else 1)
		bandaged = false
		px = -90.0
		phase = "in"
		picked = -1
		idle = 0.0

	func tool_rect(i: int) -> Dictionary:
		var w = min(118.0, (vw - 80.0) / 6.0)
		return {"x": cx() + (i - 2.5) * (w + 8.0) - w * 0.5, "y": 444.0, "w": w, "h": 84.0}

	func ail() -> Dictionary:
		return AILS[ails[0]]

	func spot() -> Vector2:
		return Vector2(px, FLOOR) + ail().spot

	func update(dt: float) -> void:
		bits = Kit.step(bits, dt)
		ft += dt
		match phase:
			"in":
				px = move_toward(px, home_x(), 560.0 * dt)
				if px >= home_x():
					phase = "wait"
			"wait":
				idle += dt
			"fly":
				if ft >= 0.3:
					ft = 0.0
					if picked == ail().tool:
						phase = "treat"
						Snd.sfx("pop")
					else:
						phase = "wrong"
			"treat":
				if randf() < dt * 10.0:
					Kit.puff(bits, 2, spot(), 26.0)
				if ft >= 1.1:
					if ail().mark == "knee":
						bandaged = true
					good(px, FLOOR - 300.0)
					ails.pop_front()
					ft = 0.0
					idle = 0.0
					picked = -1
					phase = "happy" if ails.is_empty() else "wait"
			"wrong":
				if ft >= 0.7:
					phase = "wait"
					picked = -1
			"happy":
				if ft >= 0.8:
					phase = "out"
			"out":
				px += 600.0 * dt
				if px > vw + 120.0:
					new_patient()

	func down(x: float, y: float) -> void:
		if phase != "wait":
			return
		for i in TOOLS.size():
			if Art.hit(tool_rect(i), x, y):
				picked = i
				ft = 0.0
				idle = 0.0
				phase = "fly"
				if i != ail().tool:
					time -= 4.0
					bad(x, y - 50, "-4 seconds!")
				else:
					Snd.sfx("tap")
				return

	## What is wrong, drawn on the patient. `a` fades it out while it is being treated.
	func mark(ci: CanvasItem, m: String, a: float) -> void:
		var o = Vector2(px, FLOOR)
		match m:
			"hot":
				Art.circ(ci, o.x - 40, o.y - 170, 17, Color(1.0, 0.25, 0.25, 0.5 * a))
				Art.circ(ci, o.x + 40, o.y - 170, 17, Color(1.0, 0.25, 0.25, 0.5 * a))
				for k in 2:
					var dy = fmod(t * 40.0 + k * 22.0, 44.0)
					Art.circ(ci, o.x + 62 + k * 14, o.y - 236 + dy, 5, Color(0.45, 0.8, 1.0, a * (1.0 - dy / 44.0)))
			"knee":
				Art.rr(ci, o.x - 33, o.y - 50, 22, 12, 5, Color(0.9, 0.2, 0.2, 0.85 * a))
				Art.rr(ci, o.x - 29, o.y - 46, 14, 2, 1, Color(0.6, 0.1, 0.1, a))
			"bump":
				Art.circ(ci, o.x + 26, o.y - 222, 17 * a, Color("#ff6b6b"))
				Art.circ(ci, o.x + 21, o.y - 227, 5 * a, Color(1, 1, 1, 0.6))
				for k in 3:
					var an = t * 3.0 + k * TAU / 3.0
					Kit.spark(ci, o.x + 26 + cos(an) * 34, o.y - 246 + sin(an) * 9, 7 * a, Color("#ffd93d"), 5)
			"heart":
				var beat = 1.0 + max(0.0, sin(t * 9.0)) * 0.25
				Art.shape(ci, "heart", o.x, o.y - 104, 13 * beat, Color(1.0, 0.35, 0.5, a))
			"cough":
				var k = fmod(t * 1.4, 1.0)
				Art.circ(ci, o.x + 56 + k * 40, o.y - 158, 6 + k * 12, Color(1, 1, 1, 0.8 * a * (1.0 - k)))
				Art.circ(ci, o.x + 70 + k * 56, o.y - 168, 4 + k * 9, Color(1, 1, 1, 0.7 * a * (1.0 - k)))
			"ear":
				for k in 3:
					var an = -0.6 + k * 0.6
					var p0 = Vector2(o.x + 82, o.y - 190) + Vector2(cos(an), sin(an)) * (12.0 + sin(t * 10.0) * 3.0)
					Art.line(ci, p0.x, p0.y, p0.x + cos(an) * 14, p0.y + sin(an) * 14, Color(1.0, 0.3, 0.3, a), 4)

	## The tool doing its work. k runs from 0 to 1.
	func treat(ci: CanvasItem, k: float) -> void:
		var p = spot()
		var e: String = TOOLS[picked][0]
		match ail().mark:
			"hot":
				Art.txt(ci, e, p.x + 22, p.y - 6, 54, Color.WHITE)
				var cool = k > 0.55
				Art.rr(ci, p.x + 60, p.y - 62, 92, 44, 14, Color("#8fe39a") if cool else Color("#ff9a9a"))
				Art.txt(ci, "37°" if cool else "39°", p.x + 106, p.y - 40, 26, Color("#444455"))
			"knee":
				bandage(ci, min(1.0, k * 2.5))
			"bump":
				Art.txt(ci, e, p.x + sin(t * 18.0) * 3.0, p.y - 4, 56, Color.WHITE)
			"heart":
				for j in 2:
					var rk = fmod(k * 3.0 + j * 0.5, 1.0)
					Art.circ(ci, p.x, p.y, 20 + rk * 46, Color(1.0, 0.4, 0.55, 0.3 * (1.0 - rk)))
				Art.shape(ci, "heart", p.x, p.y, 20 * (1.0 + max(0.0, sin(k * 22.0)) * 0.3), Color("#ff5c7a") if k < 0.75 else Color("#6bcb77"))
				Art.txt(ci, e, p.x + 52, p.y + 8, 52, Color.WHITE)
			"cough":
				var away = clamp((k - 0.6) / 0.4, 0.0, 1.0)
				Art.txt(ci, e, p.x + 34 + away * 40, p.y + 4, 52, Color.WHITE)
			"ear":
				Art.circ(ci, p.x, p.y, 30 + sin(t * 14.0) * 4, Color(1.0, 0.92, 0.4, 0.45))
				Art.txt(ci, e, p.x + 46, p.y + 2, 52, Color.WHITE)

	func bandage(ci: CanvasItem, k: float) -> void:
		var o = Vector2(px - 22, FLOOR - 44)
		ci.draw_set_transform_matrix(Transform2D(-0.35, Vector2(k, k), 0.0, o))
		Art.rr(ci, -22, -8, 44, 16, 7, Color("#f2c9a0"))
		Art.rr(ci, -8, -8, 16, 16, 3, Color("#fff3e0"))
		for d in [-15.0, 15.0]:
			Art.circ(ci, d, -3, 1.5, Color("#c99a6b"))
			Art.circ(ci, d, 3, 1.5, Color("#c99a6b"))
		Kit.reset(ci)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#d9f4f1"))
		# the doctor's room: floor, a bed, a green cross and a height chart
		ci.draw_rect(Rect2(-200, FLOOR - 26, vw + 400, 2000), Color("#b5ddd5"))
		Art.rr(ci, cx() - 330, 318, 330, 20, 8, Color("#8fd3ff"))
		Art.rr(ci, cx() - 336, 336, 342, 22, 8, Color.WHITE)
		Art.rr(ci, cx() - 320, 356, 12, 56, 4, Color("#9aa6b2"))
		Art.rr(ci, cx() - 22, 356, 12, 56, 4, Color("#9aa6b2"))
		Art.rr(ci, cx() - 336, 296, 76, 30, 12, Color.WHITE)
		Art.rr(ci, cx() + 300, 120, 70, 70, 14, Color.WHITE)
		Art.rr(ci, cx() + 327, 132, 16, 46, 4, Color("#6bcb77"))
		Art.rr(ci, cx() + 312, 147, 46, 16, 4, Color("#6bcb77"))
		# the patient
		var cc = c.duplicate()
		var treating = phase == "treat"
		if phase == "happy" or phase == "out":
			cc.eyes = "happy"
			cc.mouth = "open"
		elif treating and ail().mark == "cough":
			cc.mouth = "open"
		else:
			cc.eyes = "sleepy"
			cc.mouth = "tiny"
		var shake = sin(ft * 44.0) * 7.0 if phase == "wrong" else 0.0
		Art.draw_char(ci, cc, Art.xf(px + shake, FLOOR, S), {"walk": t * 9.0 if (phase == "in" or phase == "out") else 0.0})
		Kit.reset(ci)
		if bandaged:
			bandage(ci, 1.0)
		for j in ails.size():
			var fade = clamp(1.0 - ft / 1.1, 0.0, 1.0) if (treating and j == 0) else 1.0
			mark(ci, AILS[ails[j]].mark, fade)
		if treating:
			treat(ci, clamp(ft / 1.1, 0.0, 1.0))
		Kit.draw(ci, bits)
		# what the patient says
		var s := ""
		match phase:
			"wait", "fly":
				s = ail().say
			"wrong":
				s = "No, not that one!"
			"happy", "out":
				s = "Thank you, doctor! 💚"
		if s != "" and phase != "out":
			var tw = Art.txt_w(s, 26) + 44.0
			var bx = min(px + 96.0, vw - tw - 14.0)
			Art.polyf(ci, [bx + 6, 176, bx + 44, 176, bx - 14, 208], Color.WHITE)
			Art.rr(ci, bx, 118, tw, 68, 24, Color.WHITE)
			Art.txt(ci, s, bx + tw * 0.5, 152, 26, Color("#444455"))
			if ails.size() > 1 and phase == "wait":
				Art.txt(ci, "and one more thing after that…", bx + tw * 0.5, 204, 15, Color("#6f8f8a"))
		# the tool flying from the tray to the patient, or back again
		if (phase == "fly" or phase == "wrong") and picked >= 0:
			var r = tool_rect(picked)
			var from = Vector2(r.x + r.w * 0.5, r.y + 34)
			var k = clamp(ft / 0.3, 0.0, 1.0) if phase == "fly" else clamp(1.0 - (ft - 0.25) / 0.45, 0.0, 1.0)
			var at = from.lerp(spot() + Vector2(30, 0), k * k * (3.0 - 2.0 * k))
			Art.txt(ci, TOOLS[picked][0], at.x, at.y - sin(k * PI) * 40.0, 52, Color.WHITE)
		# the tool tray
		for i in TOOLS.size():
			var r = tool_rect(i)
			var col = Color.WHITE
			if i == picked:
				col = Color("#8fe39a") if i == ail().tool else Color("#ff9a9a")
			elif phase == "wait" and idle > 6.0 and i == ail().tool and sin(t * 6.0) > 0.0:
				col = Color("#fff3a3")   # a gentle hint after a long wait
			Art.button(ci, r, col)
			if not (i == picked and phase != "wait"):
				Art.txt(ci, TOOLS[i][0], r.x + r.w * 0.5, r.y + 34, 40, Color.WHITE)
			Art.txt(ci, TOOLS[i][1], r.x + r.w * 0.5, r.y + 68, 13, Color("#444455"))
