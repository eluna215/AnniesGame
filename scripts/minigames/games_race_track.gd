extends RefCounted
## The three-lane kart race at the Race Track.

const Art = preload("res://scripts/draw/art.gd")
const Vehicles = preload("res://scripts/draw/vehicles.gd")
const Games = preload("res://scripts/minigames/games.gd")


static func make(id: String):
	match id:
		"race":
			return Race.new()
	return null


# --- Race track ---

class Race extends Games.Game:
	const LEN := 12000.0
	const LANE_Y := [262.0, 352.0, 442.0]
	const PX := 190.0
	var dist := 0.0
	var speed := 0.0
	var boost := 0.0
	var lane := 1
	var y := 352.0
	var objs := []
	var rivals := []
	var count := 2.4
	var fin := -1.0
	var place := 0
	var me := {}

	func _init() -> void:
		title = "Bloom Raceway"
		how = "Tap a lane to steer your kart. Dodge the cones, grab the stars ⭐ and zoom over the ⚡ pads!\nFinish before the other racers to win bonus stars."
		job = false
		no_timer = true
		fun = 30
		pay = 2.0
		max_pay = 50

	func init() -> void:
		me = G.in_uniform("race")
		var d = 900.0
		while d < LEN - 500.0:
			var l = randi() % 3
			var r = randf()
			objs.append({"d": d, "lane": l, "kind": "cone" if r < 0.5 else ("star" if r < 0.85 else "boost"), "hit": false})
			if r < 0.2:
				objs.append({"d": d, "lane": (l + 1 + randi() % 2) % 3, "kind": "cone", "hit": false})
			d += randf_range(300.0, 480.0)
		# the other racers are different every race: their colours, lanes and how fast each is
		var cols = ["#4d96ff", "#6bcb77", "#9b5de5", "#ff9f43", "#ff8ac4", "#22b8a0"]
		cols.shuffle()
		var lanes = [[0, 2, 0], [2, 0, 2], [0, 2, 1], [2, 0, 1]].pick_random()
		var fast = [318.0, 352.0, 386.0]
		fast.shuffle()
		for i in 3:
			var rl = lanes[i]
			rivals.append({"i": i, "d": [150.0, 150.0, -40.0][i], "v": fast[i] + randf_range(-10.0, 10.0), "lane": rl, "y": LANE_Y[rl], "c": G.random_char(), "col": Color(cols[i]), "done": false})

	func update(dt: float) -> void:
		if count > 0.0:
			count -= dt
			return
		if fin >= 0.0:
			fin += dt
			dist += speed * dt
			speed = max(0.0, speed - 260.0 * dt)
			if fin > 1.8:
				over = true
			return
		boost = max(0.0, boost - dt)
		var top = 640.0 if boost > 0.0 else 440.0
		speed = move_toward(speed, top, (520.0 if boost > 0.0 else 170.0) * dt)
		dist += speed * dt
		y = move_toward(y, LANE_Y[lane], 620.0 * dt)
		var cur = 0
		for i in 3:
			if abs(y - LANE_Y[i]) < abs(y - LANE_Y[cur]):
				cur = i
		for o in objs:
			if not o.hit and o.lane == cur and abs(o.d - dist) < 58.0:
				o.hit = true
				match o.kind:
					"cone":
						speed = 130.0
						boost = 0.0
						bad(PX + 40, y - 70, "Bump!")
					"star":
						good(PX + 40, y - 70)
					"boost":
						boost = 1.6
						Snd.sfx("win")
						pop(PX + 40, y - 70, "Zoom! ⚡", Color("#8fe3ff"))
		var ahead = 0
		for r in rivals:
			r.d += (r.v + sin(t * 0.6 + r.i * 2.0) * 30.0) * dt
			# rivals steer out of the way instead of driving through the player
			if r.lane == lane and abs(r.d - dist) < 210.0:
				var free = [0, 1, 2]
				free.erase(lane)
				for o in rivals:
					if o != r and abs(o.d - r.d) < 210.0:
						free.erase(o.lane)
				if not free.is_empty():
					r.lane = free[0] if abs(free[0] - r.lane) <= abs(free[free.size() - 1] - r.lane) else free[free.size() - 1]
			r.y = move_toward(r.y, LANE_Y[r.lane], 300.0 * dt)
			if r.d >= LEN:
				r.done = true
			if r.done:
				ahead += 1
		if dist >= LEN or t > 90.0:
			place = ahead + 1
			var bonus = [10, 6, 4, 2][place - 1]
			score += bonus
			fin = 0.0
			Snd.sfx("win")
			pop(cx(), 250, "+%d ⭐" % bonus, Color("#ffd93d"))

	func down(_x: float, y_: float) -> void:
		lane = clampi(int((y_ - 217.0) / 90.0), 0, 2)

	func move(_x: float, y_: float) -> void:
		lane = clampi(int((y_ - 217.0) / 90.0), 0, 2)

	func draw(ci: CanvasItem) -> void:
		bg(ci, Color("#7fd18b"))
		# the crowd
		ci.draw_rect(Rect2(-200, 70, vw + 400, 132), Color("#c9d3e0"))
		var off = fposmod(dist * 0.5, 40.0)
		for r in 3:
			for k in range(-1, int(vw / 40.0) + 2):
				var sx = k * 40.0 - off + r * 13.0
				var n = int(floor((dist * 0.5 + k * 40.0 - off) / 40.0 + 0.5)) + r * 3
				Art.circ(ci, sx, 124 + r * 26.0, 11, Color(Games.ACTIVITY_COLORS[posmod(n, 6)]))
		ci.draw_rect(Rect2(-200, 194, vw + 400, 10), Color("#8a8f9c"))
		# road
		ci.draw_rect(Rect2(-200, 204, vw + 400, 296), Color("#6f7480"))
		var o2 = fposmod(dist, 120.0)
		for k in range(-1, int(vw / 60.0) + 3):
			var sx = k * 60.0 - fposmod(dist, 120.0)
			ci.draw_rect(Rect2(sx, 204, 60.5, 10), Color("#ff5a5a") if posmod(k, 2) == 0 else Color.WHITE)
			ci.draw_rect(Rect2(sx, 490, 60.5, 10), Color("#ff5a5a") if posmod(k, 2) == 0 else Color.WHITE)
		for k in range(-1, int(vw / 120.0) + 2):
			for ly in [307.0, 397.0]:
				Art.rr(ci, k * 120.0 - o2, ly - 3, 60, 6, 3, Color(1, 1, 1, 0.6))
		# finish line
		var fx_ = PX + (LEN - dist)
		if fx_ < vw + 100.0:
			for r in 12:
				for k in 2:
					ci.draw_rect(Rect2(fx_ + k * 24.0, 214 + r * 23.0, 24.5, 23.5), Art.DARK if (r + k) % 2 == 0 else Color.WHITE)
		for o in objs:
			var sx = PX + (o.d - dist)
			if sx < -80.0 or sx > vw + 80.0:
				continue
			var ly = LANE_Y[o.lane] + 24.0
			match o.kind:
				"cone":
					if o.hit:
						Art.polyf(ci, [sx - 8, ly - 4, sx + 42, ly - 18, sx + 40, ly + 4], Color("#ff9f43"))
					else:
						Art.rr(ci, sx - 22, ly - 6, 44, 10, 4, Color("#e07a20"))
						Art.polyf(ci, [sx - 15, ly - 4, sx + 15, ly - 4, sx + 4, ly - 50, sx - 4, ly - 50], Color("#ff9f43"))
						Art.polyf(ci, [sx - 10.5, ly - 22, sx + 10.5, ly - 22, sx + 8, ly - 33, sx - 8, ly - 33], Color.WHITE)
				"star":
					if not o.hit:
						Art.star(ci, sx, ly - 30 + sin(t * 5.0 + o.d) * 5.0, 24, Color("#ffd23f"))
				"boost":
					Art.rr(ci, sx - 44, ly - 28, 88, 40, 10, Color("#3fb8ff"))
					for k in 3:
						Art.polyf(ci, [sx - 30 + k * 22, ly - 22, sx - 16 + k * 22, ly - 8, sx - 30 + k * 22, ly + 6, sx - 22 + k * 22, ly - 8], Color.WHITE)
		# karts, the far lane first
		var list = []
		for r in rivals:
			list.append([r.y - 1.0, r])
		list.append([y, null])
		list.sort_custom(func(a, b): return a[0] < b[0])
		for it in list:
			if it[1] == null:
				if boost > 0.0:
					for k in 3:
						Art.rr(ci, PX - 120 - k * 34, y + 2 + k * 5 - 8, 40, 6, 3, Color(1, 1, 1, 0.6 - k * 0.15))
				Vehicles.kart(ci, me, PX, y + 24.0, Color(me.topColor), dist * 0.02)
			else:
				var r = it[1]
				var sx = PX + (r.d - dist)
				if sx > -120.0 and sx < vw + 120.0:
					Vehicles.kart(ci, r.c, sx, r.y + 24.0, r.col, r.d * 0.02)
		# how far everyone is
		Art.rr(ci, cx() - 250, 78, 500, 20, 10, Color(1, 1, 1, 0.9))
		Art.txt(ci, "🏁", cx() + 262, 88, 20, Color.WHITE)
		for r in rivals:
			Art.circ(ci, cx() - 240 + 480.0 * clamp(r.d / LEN, 0.0, 1.0), 88, 6, r.col)
		Art.circ(ci, cx() - 240 + 480.0 * clamp(dist / LEN, 0.0, 1.0), 88, 9, Color("#ff5a5a"))
		if count > 0.0:
			var n = int(ceil(count / 0.8))
			Art.circ(ci, cx(), 300, 70, Color(0.2, 0.2, 0.3, 0.75))
			Art.txt(ci, str(n), cx(), 300, 84, Color.WHITE)
		elif t < 3.3:
			Art.txt(ci, "GO!", cx(), 300, 84, Color.WHITE)
		if fin >= 0.0:
			Art.rr(ci, cx() - 200, 300, 400, 80, 24, Color(0.2, 0.2, 0.3, 0.8))
			Art.txt(ci, "🏁 %s place!" % ["1st", "2nd", "3rd", "4th"][place - 1], cx(), 340, 40, Color.WHITE)
