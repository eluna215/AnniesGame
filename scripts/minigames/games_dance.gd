extends RefCounted
## Dance Party and Dance Beat at the dance floor.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Pets = preload("res://scripts/draw/pets.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"dance":
			return Dance.new()
		"rhythm":
			return Rhythm.new()
	return null


# --- Night life: dance party ---

class Dance extends Games.Game:
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77", "#ffd93d"]
	const NOTES := [60, 64, 67, 72]
	var seq := []
	var phase := "show"   # show | input | wait
	var pt := 0.0
	var idx := 0
	var lit := -1
	var lit_t := 0.0

	func _init() -> void:
		title = "Dance Party"
		how = "Watch the dance floor light up, then tap the tiles in the same order!"
		job = false
		fun = 40
		pay = 5.0
		time = 60.0

	func init() -> void:
		seq = [randi() % 4, randi() % 4]
		_show()

	func _show() -> void:
		phase = "show"
		pt = -0.3
		idx = 0

	func flash(i: int) -> void:
		lit = i
		lit_t = 0.32
		Snd.tone(Snd.midi(NOTES[i]), 0.3, "tri", 0.3)

	func pad(i: int) -> Dictionary:
		return {"x": cx() - 170 + (i % 2) * 175.0, "y": 200.0 + (i / 2) * 150.0, "w": 165.0, "h": 140.0}

	func update(dt: float) -> void:
		lit_t -= dt
		pt += dt
		if phase == "show" and pt >= 0.5:
			pt = 0.0
			if idx < seq.size():
				flash(seq[idx])
				idx += 1
			else:
				phase = "input"
				idx = 0
		elif phase == "wait" and pt > 0.8:
			_show()

	func down(x: float, y: float) -> void:
		if phase != "input":
			return
		for i in 4:
			if Art.hit(pad(i), x, y):
				flash(i)
				if i == seq[idx]:
					idx += 1
					if idx == seq.size():
						good(cx(), 170)
						seq.append(randi() % 4)
						phase = "wait"
						pt = 0.0
				else:
					time -= 4.0
					bad(x, y - 40, "Oops! Watch again")
					phase = "wait"
					pt = 0.0
				return

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#1d1b3a"))
		for k in 4:
			var bx = cx() + (k - 1.5) * 260.0 + sin(t * 1.3 + k) * 60.0
			Art.polyf(ci, [cx(), 96, bx - 70, 560, bx + 70, 560], Color(Color(COLS[k]), 0.1))
		Art.line(ci, cx(), 62, cx(), 80, Color("#8890b0"), 3)
		Art.circ(ci, cx(), 100, 24, Color("#c9d3e0"))
		Art.circ(ci, cx() - 8 + sin(t * 3.0) * 4.0, 93, 5, Color.WHITE)
		var msg = {"show": "Watch the moves...", "input": "Your turn!", "wait": ""}
		Art.txt(ci, msg[phase], cx(), 160, 30, Color.WHITE)
		for i in 4:
			var p = pad(i)
			var on = lit == i and lit_t > 0.0
			var col = Color(COLS[i])
			if on:
				Art.rr(ci, p.x - 10, p.y - 10, p.w + 20, p.h + 20, 30, Color(col, 0.35))
			Art.button(ci, p, col.lightened(0.25) if on else col.darkened(0.45))
		var me = G.me()
		if not me.is_empty():
			Characters.draw_char(ci, me, Art.xf(cx() - 330, 500, 1.35, 1.0 if sin(t * 4.0) > 0.0 else -1.0), {"walk": t * 9.0})
		var p2 = G.my_pet()
		if not p2.is_empty():
			Pets.draw_pet(ci, p2, Art.xf(cx() + 330, 500, 1.5, -1.0), {"walk": t * 10.0})


# --- Dance floor: the beat ---
# Notes slide down four lanes. Tap the lane's pad just as a note reaches the line.

class Rhythm extends Games.Game:
	const COLS := ["#ff6b6b", "#4d96ff", "#6bcb77", "#ffd93d"]
	# a different tune is picked for every dance
	const TUNES := [[60, 62, 64, 67, 64, 62, 60, 67, 69, 67, 64, 62, 64, 67, 72, 67],
		[60, 64, 67, 72, 67, 64, 60, 62, 65, 69, 65, 62, 64, 67, 71, 72],
		[67, 64, 60, 64, 67, 72, 71, 69, 67, 65, 64, 62, 60, 62, 64, 60],
		[60, 60, 67, 67, 69, 69, 67, 65, 65, 64, 64, 62, 62, 60, 67, 72],
		[72, 69, 67, 64, 62, 64, 67, 69, 72, 74, 72, 69, 67, 64, 62, 60]]
	var tune: Array = TUNES[0]
	const TOP_Y := 96.0
	const HIT_Y := 404.0
	var lv := 0
	var lanes := 4
	var speed := 200.0
	var gap := 0.8
	var window := 56.0
	var notes := []        # [{lane, y, hit, miss, tone}]
	var spawn_t := 1.0
	var combo := 0
	var best := 0
	var flash := {}        # lane -> seconds of glow left
	var tune_i := 0
	var last_lane := -1

	func _init() -> void:
		title = "Dance Beat"
		how = "Notes slide down to the line. Tap the pad with the same colour just as the note gets there!\nEasy: slow, three pads.  Medium: faster, four pads.  Hard: fast, with two notes at once."
		job = false
		fun = 40
		pay = 1.0
		max_pay = 45
		time = 45.0

	func init() -> void:
		lv = G.level("rhythm")
		tune = TUNES[Games.Bag.next("tune", TUNES.size())]
		lanes = 3 if lv == 0 else 4
		speed = [165.0, 235.0, 320.0][lv]
		gap = [1.1, 0.74, 0.5][lv]
		window = [62.0, 54.0, 48.0][lv]

	func lane_x(i: int) -> float:
		return cx() + (i - (lanes - 1) * 0.5) * 118.0

	func pad(i: int) -> Dictionary:
		return {"x": lane_x(i) - 52.0, "y": HIT_Y + 34.0, "w": 104.0, "h": 78.0}

	func _spawn(lane: int) -> void:
		notes.append({"lane": lane, "y": TOP_Y, "hit": 0.0, "miss": false, "tone": tune[tune_i % tune.size()]})
		tune_i += 1

	func update(dt: float) -> void:
		for k in flash.keys():
			flash[k] -= dt
			if flash[k] <= 0.0:
				flash.erase(k)
		spawn_t -= dt
		# stop sending notes near the end, so the last ones can still be played
		if spawn_t <= 0.0 and time > (HIT_Y - TOP_Y) / speed + 0.4:
			var lane = randi() % lanes
			if lane == last_lane and randf() < 0.6:
				lane = (lane + 1 + randi() % (lanes - 1)) % lanes
			last_lane = lane
			_spawn(lane)
			if lv == 2 and randf() < 0.22:
				_spawn((lane + 1 + randi() % (lanes - 1)) % lanes)
			spawn_t = gap * (0.5 if lv > 0 and randf() < 0.25 else 1.0)
		for n in notes:
			if n.hit > 0.0:
				n.hit += dt
			else:
				n.y += speed * dt
				if not n.miss and n.y > HIT_Y + window:
					n.miss = true
					combo = 0
		notes = notes.filter(func(n): return n.hit < 0.3 and n.y < 600.0)

	func down(x: float, y: float) -> void:
		if y < 110.0:
			return
		var lane = -1
		for i in lanes:
			if abs(x - lane_x(i)) < 59.0:
				lane = i
		if lane < 0:
			return
		# the note in this lane that is closest to the line
		var pick = null
		for n in notes:
			if n.lane == lane and n.hit == 0.0 and not n.miss and abs(n.y - HIT_Y) <= window:
				if pick == null or abs(n.y - HIT_Y) < abs(pick.y - HIT_Y):
					pick = n
		if pick == null:
			combo = 0
			Snd.sfx("tap")
			return
		pick.hit = 0.001
		score += 1
		combo += 1
		best = max(best, combo)
		flash[lane] = 0.2
		Snd.tone(Snd.midi(pick.tone), 0.28, "tri", 0.3)
		if combo > 0 and combo % 5 == 0:
			pop(cx(), 190, "%d in a row! 🎉" % combo, Color("#ffd93d"))

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#1d1b3a"))
		for k in 4:
			var bx = cx() + (k - 1.5) * 260.0 + sin(t * 1.3 + k) * 60.0
			Art.polyf(ci, [cx(), 70, bx - 70, 560, bx + 70, 560], Color(Color(COLS[k]), 0.08))
		for i in lanes:
			var x = lane_x(i)
			var col = Color(COLS[i])
			Art.rr(ci, x - 52, TOP_Y - 18, 104, HIT_Y - TOP_Y + 40, 18, Color(col, 0.13))
			# the ring to hit
			ci.draw_arc(Vector2(x, HIT_Y), 34.0, 0.0, TAU, 40, Color(col, 0.9), 5.0, true)
			if flash.has(i):
				Art.circ(ci, x, HIT_Y, 44, Color(col, 0.45))
			var p = pad(i)
			Art.button(ci, p, col.lightened(0.2) if flash.has(i) else col)
		Art.rr(ci, lane_x(0) - 60, HIT_Y - 2, lane_x(lanes - 1) - lane_x(0) + 120, 4, 2, Color(1, 1, 1, 0.35))
		for n in notes:
			var col = Color(COLS[n.lane])
			var x = lane_x(n.lane)
			if n.hit > 0.0:
				var k = n.hit / 0.3
				ci.draw_arc(Vector2(x, HIT_Y), 30.0 + k * 34.0, 0.0, TAU, 40, Color(1, 1, 1, 1.0 - k), 6.0, true)
			else:
				var a = 0.35 if n.miss else 1.0
				Art.circ(ci, x, n.y, 30, Color(col.darkened(0.25), a))
				Art.circ(ci, x, n.y, 25, Color(col, a))
				Art.circ(ci, x - 8, n.y - 8, 7, Color(1, 1, 1, 0.5 * a))
		if combo >= 3:
			Art.txt(ci, "🔥 %d in a row" % combo, cx(), 84, 22, Color("#ffd93d"))
		elif score == 0 and t < 6.0:
			Art.txt(ci, "Tap a pad when its note reaches the ring!", cx(), 84, 20, Color.WHITE)
		# the dancers, when there is room beside the lanes
		if vw > 860.0:
			var me = G.me()
			if not me.is_empty():
				Characters.draw_char(ci, me, Art.xf(cx() - 360, 500, 1.3, 1.0 if sin(t * 4.0) > 0.0 else -1.0), {"walk": t * 9.0})
				ci.draw_set_transform_matrix(Transform2D())
			var p2 = G.my_pet()
			if not p2.is_empty():
				Pets.draw_pet(ci, p2, Art.xf(cx() + 360, 500, 1.4, -1.0), {"walk": t * 10.0})
				ci.draw_set_transform_matrix(Transform2D())
