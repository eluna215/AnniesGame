extends RefCounted
## The architect job and its bridge-building challenge.

const Art = preload("res://scripts/draw/art.gd")
const Buildings = preload("res://scripts/draw/buildings.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	if id == "architect":
		return Architect.new()
	return null


# --- Architect: build a bridge ---
# Each bridge is made of pieces. A piece carries what its material carries (wood 2, stone 4,
# steel 6), plus 2 for every pillar standing at one of its ends. Stronger parts use up more
# of the parts the architect has. Then three travellers cross, the lightest first, and a
# piece that is too weak for one of them gives way.

class Architect extends Games.Game:
	const MATS := [["Wood", 2, 1, "#b07a4a"], ["Stone", 4, 2, "#a9b2bf"], ["Steel", 6, 3, "#5d7fa8"]]
	const PILLAR := 2
	const WHO := [["🚶", "The walker", 1], ["🚴", "The cyclist", 2], ["👫", "The two friends", 3], ["🐄", "The cow", 4],
		["🚗", "The car", 5], ["🚜", "The tractor", 6], ["🚌", "The bus", 7], ["🐘", "The elephant", 8]]
	const THEMES := [["#bfe6ff", "#79c56c", "#5aa84f", "#4d96ff"], ["#ffe2b8", "#d9966b", "#b8744c", "#6fb7d6"], ["#d8e2f0", "#a7afbd", "#878f9e", "#3f78b5"]]
	const BRIDGES := 5
	const HOLD_STARS := 2   # extra stars for a bridge that carries all three travellers
	const GAP := 500.0
	const DECK := 300.0
	const WATER := 412.0
	var job_n := 0
	var n := 2
	var spans := []         # the material of each piece (0 wood, 1 stone, 2 steel), or -1 for none yet
	var drop := []          # how far each broken piece has fallen (-1 = still in place)
	var pillars := []       # one for each join between two pieces
	var rock := -1          # a join that already has a rock to stand on: a pillar there is free
	var crew := []          # the three travellers, as places in WHO, lightest first
	var budget := 0
	var tool := 0           # 0-2 materials, 3 pillar, 4 take away
	var phase := "build"    # build | test | fall | cheer
	var ti := 0
	var tx := 0.0
	var ty := 0.0
	var tvy := 0.0
	var seen := []
	var pt := 0.0
	var theme := 0
	var msg := ""
	var last_heavy := -1

	func _init() -> void:
		title = "Architect"
		how = "Build a bridge! Pick a part at the bottom, then tap the bridge to put it in. Every piece shows how much it can carry: wood 2, stone 4, steel 6, and a pillar adds 2 to the pieces beside it.\nStrong parts use up more of your parts. Then tap Test and watch who gets across!\nYou earn a star for everyone who crosses, and 2 more when the bridge holds for all three."
		hat = "hardhat"
		no_timer = true
		pay = 2.4
		max_pay = 60

	func init() -> void:
		new_job()

	func x0() -> float:
		return cx() - GAP * 0.5

	func sw() -> float:
		return GAP / n

	## How much a piece of the bridge can carry.
	func strength(i: int) -> int:
		if spans[i] < 0:
			return 0
		var s: int = MATS[spans[i]][1]
		if i > 0 and pillars[i - 1]:
			s += PILLAR
		if i < n - 1 and pillars[i]:
			s += PILLAR
		return s

	func spent() -> int:
		var c = 0
		for m in spans:
			if m >= 0:
				c += MATS[m][2]
		for j in pillars.size():
			if pillars[j] and j != rock:
				c += 1
		return c

	func left() -> int:
		return budget - spent()

	## The fewest parts that can carry weight w across every piece (999 if nothing can).
	func cheapest(w: int) -> int:
		var best = 999
		for mask in 1 << (n - 1):
			var cost = 0
			for j in n - 1:
				if mask & (1 << j) and j != rock:
					cost += 1
			for i in n:
				var need = w
				if i > 0 and mask & (1 << (i - 1)):
					need -= PILLAR
				if i < n - 1 and mask & (1 << i):
					need -= PILLAR
				cost += 1 if need <= 2 else (2 if need <= 4 else (3 if need <= 6 else 999))
			best = min(best, cost)
		return best

	func new_job() -> void:
		n = clampi(2 + job_n + randi_range(-1, 0), 2, 5)
		spans = []
		drop = []
		pillars = []
		for i in n:
			spans.append(-1)
			drop.append(-1.0)
		for j in n - 1:
			pillars.append(false)
		rock = randi() % (n - 1) if (n >= 3 and randf() < 0.4) else -1
		# three different travellers, never led by the same heaviest one as the bridge before
		var heavy = last_heavy
		while heavy == last_heavy:
			heavy = randi_range(3 + min(job_n, 2), min(8, 5 + job_n))
		last_heavy = heavy
		var light = range(1, heavy)
		light.shuffle()
		var ws = [light[0], light[1], heavy]
		ws.sort()
		crew = []
		for w in ws:
			crew.append(w - 1)
		budget = cheapest(heavy) + (2 if job_n < 2 else 1)
		theme = Games.Bag.next("arch_theme", THEMES.size())
		phase = "build"
		msg = "Build a bridge strong enough for all three!"
		ti = 0

	func span_rect(i: int) -> Dictionary:
		return {"x": x0() + i * sw(), "y": DECK - 28.0, "w": sw(), "h": 62.0}

	func pillar_rect(j: int) -> Dictionary:
		return {"x": x0() + (j + 1) * sw() - 32.0, "y": DECK + 34.0, "w": 64.0, "h": WATER - DECK - 30.0}

	func tool_rect(i: int) -> Dictionary:
		return {"x": cx() - 356.0 + i * 108.0, "y": 450.0, "w": 100.0, "h": 62.0}

	func test_rect() -> Dictionary:
		return {"x": cx() + 196.0, "y": 450.0, "w": 160.0, "h": 62.0}

	func down(x: float, y: float) -> void:
		if phase != "build":
			return
		for i in 5:
			if Art.hit(tool_rect(i), x, y):
				tool = i
				Snd.sfx("pop")
				return
		if Art.hit(test_rect(), x, y):
			if spans.all(func(m): return m < 0):
				bad(x, y - 40, "Build something first!")
				return
			phase = "test"
			ti = 0
			_send()
			return
		for j in n - 1:
			if Art.hit(pillar_rect(j), x, y):
				_pillar(j, x, y)
				return
		for i in n:
			if Art.hit(span_rect(i), x, y):
				_span(i, x, y)
				return

	func _pillar(j: int, x: float, y: float) -> void:
		if tool == 4 or (tool == 3 and pillars[j]):
			pillars[j] = false
			Snd.sfx("pop")
		elif tool == 3:
			if j != rock and left() < 1:
				bad(x, y - 30, "No parts left!")
				return
			pillars[j] = true
			Snd.sfx("coin")
		else:
			pop(x, y - 30, "Pillars go here", Color.WHITE)

	func _span(i: int, x: float, y: float) -> void:
		if tool == 4:
			spans[i] = -1
			Snd.sfx("pop")
		elif tool == 3:
			pop(x, y - 40, "Pillars go underneath", Color.WHITE)
		else:
			var back = MATS[spans[i]][2] if spans[i] >= 0 else 0
			if left() + back < MATS[tool][2]:
				bad(x, y - 40, "Not enough parts!")
				return
			spans[i] = tool
			Snd.sfx("coin")

	func _send() -> void:
		tx = x0() + GAP + 70.0
		ty = DECK
		tvy = 0.0
		seen = []
		msg = "%s is crossing... (weighs %d)" % [WHO[crew[ti]][0] + " " + WHO[crew[ti]][1], WHO[crew[ti]][2]]

	## Which piece of the bridge is under x (-1 on the land at either end).
	func under(x: float) -> int:
		if x < x0() or x >= x0() + GAP:
			return -1
		return clampi(int((x - x0()) / sw()), 0, n - 1)

	func update(dt: float) -> void:
		for i in n:
			if drop[i] >= 0.0:
				drop[i] += (260.0 + drop[i] * 3.0) * dt
		match phase:
			"test":
				tx -= 170.0 * dt
				var i = under(tx)
				var w: int = WHO[crew[ti]][2]
				# a piece is tried out once the traveller is a good way onto it
				if i >= 0 and not seen.has(i) and x0() + (i + 1) * sw() - tx > sw() * 0.3:
					seen.append(i)
					if strength(i) < w:
						drop[i] = 0.0
						phase = "fall"
						pt = 0.0
						Snd.sfx("bad")
						msg = "Oh no! %s was too heavy for that piece." % WHO[crew[ti]][1] if spans[i] >= 0 else "Oops! There is a hole in the bridge."
					else:
						Snd.sfx("pop")
				if phase == "test" and tx < x0() - 60.0:
					good(x0() - 40.0, DECK - 90.0)
					ti += 1
					if ti >= crew.size():
						phase = "cheer"
						pt = 0.0
						Snd.sfx("win")
						score += HOLD_STARS
						pop(cx(), DECK - 150.0, "Strong bridge! +%d ⭐" % HOLD_STARS, Color("#ffd93d"))
						msg = "It holds! Everyone got across. 🎉  +%d ⭐" % HOLD_STARS
					else:
						_send()
			"fall":
				pt += dt
				if ty < WATER + 10.0:
					tvy += 900.0 * dt
					ty += tvy * dt
					if ty >= WATER + 10.0:
						pop(tx, WATER - 30.0, "💦 Splash!", Color("#8fe3ff"))
				if pt > 2.4:
					_next()
			"cheer":
				pt += dt
				if pt > 1.6:
					_next()

	func _next() -> void:
		job_n += 1
		if job_n >= BRIDGES:
			over = true
		else:
			new_job()

	# ---- drawing

	func _draw_span(ci: CanvasItem, i: int) -> void:
		var x = x0() + i * sw() + 2.0
		var w = sw() - 4.0
		var y = DECK
		if drop[i] >= 0.0:
			y += drop[i]
		elif phase == "test" and under(tx) == i and spans[i] >= 0:
			# the piece bends under the traveller, more when it is only just strong enough
			y += 9.0 * WHO[crew[ti]][2] / float(max(1, strength(i)))
		if spans[i] < 0:
			if phase == "build":
				Art.rr(ci, x, y - 4, w, 26, 8, Color(1, 1, 1, 0.35))
				Art.txt(ci, "+", x + w * 0.5, y + 8, 26, Color(1, 1, 1, 0.9))
			return
		var c = Color(MATS[spans[i]][3])
		Art.rr(ci, x, y, w, 24, 5, c.darkened(0.25))
		Art.rr(ci, x, y, w, 19, 5, c)
		match spans[i]:
			0:
				for k in range(1, int(w / 30.0) + 1):
					ci.draw_rect(Rect2(x + k * 30.0 - 1.0, y + 1, 2, 17), c.darkened(0.2))
			1:
				for k in range(1, int(w / 44.0) + 1):
					ci.draw_rect(Rect2(x + k * 44.0 - 1.0, y + 1, 2, 17), c.darkened(0.18))
				ci.draw_rect(Rect2(x + 3, y + 9, w - 6, 2), c.darkened(0.18))
			2:
				var m = max(1, int(w / 40.0))
				for k in m:
					var ax = x + 4.0 + k * (w - 8.0) / m
					var bx = x + 4.0 + (k + 1) * (w - 8.0) / m
					ci.draw_line(Vector2(ax, y + 22), Vector2((ax + bx) * 0.5, y + 44), c.darkened(0.1), 4.0, true)
					ci.draw_line(Vector2((ax + bx) * 0.5, y + 44), Vector2(bx, y + 22), c.darkened(0.1), 4.0, true)
				ci.draw_line(Vector2(x + 4, y + 44), Vector2(x + w - 4, y + 44), c.darkened(0.1), 4.0, true)
		if drop[i] < 0.0:
			Art.circ(ci, x + w * 0.5, DECK - 34.0, 19, Color(0, 0, 0, 0.12))
			Art.circ(ci, x + w * 0.5, DECK - 36.0, 19, Color.WHITE)
			Art.txt(ci, str(strength(i)), x + w * 0.5, DECK - 36.0, 22, Color("#444455"))

	func draw(ci: CanvasItem) -> void:
		var th: Array = THEMES[theme]
		bg(ci, Color(th[0]))
		var lx = x0()
		var rx = x0() + GAP
		# the water, then the land on both sides
		ci.draw_rect(Rect2(lx - 4, WATER, GAP + 8, 2000), Color(th[3]))
		for k in 7:
			var wx = lx + 30.0 + k * 74.0 + sin(t * 1.3 + k) * 8.0
			Art.rr(ci, wx, WATER + 12.0 + (k % 2) * 12.0, 34, 4, 2, Color(1, 1, 1, 0.45))
		ci.draw_rect(Rect2(-300, DECK, lx + 300, 2000), Color(th[1]))
		ci.draw_rect(Rect2(rx, DECK, vw + 600, 2000), Color(th[1]))
		ci.draw_rect(Rect2(-300, DECK, lx + 300, 12), Color(th[2]))
		ci.draw_rect(Rect2(rx, DECK, vw + 600, 12), Color(th[2]))
		ci.draw_rect(Rect2(lx - 10, DECK + 12, 10, 2000), Color(th[2]))
		ci.draw_rect(Rect2(rx, DECK + 12, 10, 2000), Color(th[2]))
		Buildings.tree(ci, lx - 150, DECK, 0.8)
		Buildings.tree(ci, rx + 170, DECK, 0.7)
		# pillars
		for j in n - 1:
			var px = x0() + (j + 1) * sw()
			if j == rock:
				Art.ell(ci, px, WATER + 6.0, 44, 20, Color("#8f8f9c"))
				Art.ell(ci, px - 6, WATER + 1.0, 30, 13, Color("#a6a6b3"))
			if pillars[j]:
				Art.rr(ci, px - 15, DECK + 20, 30, WATER - DECK - 12.0, 5, Color("#8e97a6"))
				Art.rr(ci, px - 15, DECK + 20, 12, WATER - DECK - 12.0, 5, Color("#a9b2bf"))
				Art.rr(ci, px - 24, DECK + 16, 48, 12, 4, Color("#77808f"))
			elif phase == "build":
				Art.rr(ci, px - 15, DECK + 30, 30, WATER - DECK - 30.0, 6, Color(1, 1, 1, 0.3))
				Art.txt(ci, "+", px, DECK + 66, 24, Color(1, 1, 1, 0.9))
				if j == rock:
					Art.txt(ci, "free", px, WATER - 12.0, 14, Color.WHITE)
		for i in n:
			_draw_span(ci, i)
		# the traveller
		if phase == "test" or phase == "fall":
			var e: String = WHO[crew[ti]][0]
			var bob = sin(t * 12.0) * 2.0 if phase == "test" else 0.0
			var sag = 0.0
			var u = under(tx)
			if phase == "test" and u >= 0 and spans[u] >= 0:
				sag = 9.0 * WHO[crew[ti]][2] / float(max(1, strength(u)))
			if ty < WATER + 10.0:
				Art.txt(ci, e, tx, ty - 30.0 + bob + sag, 56, Color.WHITE)
			else:
				# bobbing in the water with a swim ring, quite all right
				var by = WATER + 8.0 + sin(t * 4.0) * 3.0
				Art.txt(ci, e, tx, by - 24.0, 40, Color.WHITE)
				Art.ell(ci, tx, by, 34, 13, Color("#ff6b6b"))
				Art.ell(ci, tx, by - 2.0, 34, 11, Color.WHITE)
				for k in 4:
					Art.ell(ci, tx - 24.0 + k * 16.0, by - 2.0, 5, 10, Color("#ff6b6b"))
		# the brief: who must cross, and how many parts there are
		Art.rr(ci, cx() - 356, 72, 712, 58, 18, Color(1, 1, 1, 0.94))
		Art.txt(ci, "Bridge %d of %d" % [job_n + 1, BRIDGES], cx() - 338, 101, 19, Color("#8a8aa0"), -1)
		Art.txt(ci, "Must carry:", cx() - 150, 101, 18, Color("#8a8aa0"))
		for k in crew.size():
			var who = WHO[crew[k]]
			var kx = cx() - 66.0 + k * 92.0
			var crossed = k < ti or phase == "cheer"
			Art.txt(ci, who[0], kx, 101, 32, Color.WHITE)
			Art.circ(ci, kx + 34, 101, 15, Color("#8fe39a") if crossed else Color("#ffe9a8"))
			Art.txt(ci, "✔" if crossed else str(who[2]), kx + 34, 101, 18, Color("#444455"))
		Art.txt(ci, "Parts left: %d" % left(), cx() + 338, 101, 20, Color("#d0603a") if left() == 0 else Color("#444455"), 1)
		var mw = Art.txt_w(msg, 19) + 32.0
		Art.rr(ci, cx() - mw * 0.5, 140, mw, 34, 14, Color(1, 1, 1, 0.85))
		Art.txt(ci, msg, cx(), 157, 19, Color("#444455"))
		# the parts tray
		ci.draw_rect(Rect2(-300, 438, vw + 600, 2000), Color("#f3e9d8"))
		ci.draw_rect(Rect2(-300, 438, vw + 600, 4), Color("#d9c9ac"))
		var names = ["Wood", "Stone", "Steel", "Pillar", "Take away"]
		var notes = ["carries 2 · 1 part", "carries 4 · 2 parts", "carries 6 · 3 parts", "+2 beside · 1 part", "gives parts back"]
		for i in 5:
			var r = tool_rect(i)
			var on = i == tool and phase == "build"
			if on:
				Art.rr(ci, r.x - 4, r.y - 4, r.w + 8, r.h + 12, 22, Color("#444455"))
			Art.button(ci, r, Color("#ffe9a8") if on else Color.WHITE)
			if i < 3:
				Art.rr(ci, r.x + 10, r.y + 9, 16, 16, 4, Color(MATS[i][3]))
			elif i == 3:
				Art.rr(ci, r.x + 13, r.y + 7, 10, 20, 3, Color("#8e97a6"))
			Art.txt(ci, names[i], r.x + r.w * 0.5 + (9.0 if i < 4 else 0.0), r.y + 18, 17, Color("#444455"))
			Art.txt(ci, notes[i], r.x + r.w * 0.5, r.y + 44, 12, Color("#77778c"))
		Art.button(ci, test_rect(), Color("#6bcb77") if phase == "build" else Color("#c9cfdd"), "▶ Test it!", 24, Color.WHITE)
