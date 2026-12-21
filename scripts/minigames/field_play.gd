extends "res://scripts/minigames/task_player.gd"
## Free movement through the patch and park. A picked crop is reserved until
## it reaches the basket or the gesture is canceled. The round clock still runs.
var basket := Vector2(79, 486)
var harvest := EMPTY
var produce := ""
var catch_time := 0.0
var spray := 0.0
var last_hit := Vector2.ZERO
var trail := 0.0
var last_sweep := Vector2.ZERO


func reset_position() -> void:
	stand(Vector2(g.cx() - 390, 335 if id == "farm" else 502))
	size = 0.58 if id == "hunt" else 0.69
	if id == "hunt": stand(Vector2(g.cx()-431,430))
	speed = 825
	tip = {
		"farm": "Pull a ripe crop into the basket or tap to collect it",
		"fish": "Sweep your net across the fish",
		"fire": "Hold and sweep the hose across the flames",
		"balloons": "Swipe through balloons to pop a whole row",
		"hunt": "Match shape and color. Tap a find or drag it to the card.",
		"mole": "Tap a mole to swing the mallet",
		"cop": "Catch the raccoons and let neighbors pass",
		"hide": "Walk up to a hiding place to find a friend",
		"pethide": "Follow the hiding pet",
	}[id]


func pick(at: Vector2) -> int:
	last_sweep = at
	if id == "farm" and harvest == EMPTY:
		for i in g.plots.size():
			var p: Vector2 = g.pos(i) - Vector2(0, 20)
			if absf(p.x-at.x) < 80 and absf(p.y-at.y) < 75 and g.plots[i].s == 2:
				g.plots[i].reserved = true
				return i
	if id == "hunt" and g.lock <= 0: return g.pick(at)
	return EMPTY


func cancel() -> void:
	if id == "farm" and held >= 0:
		g.plots[held].erase("carried")
		if held != harvest:
			g.plots[held].erase("reserved")
	super.cancel()


func approach(at: Vector2) -> void:
	var dx := 69 if at.x > 100 else -69
	match id:
		"farm":
			if harvest >= 0:
				return
			if held >= 0:
				g.plots[held].carried = dragging
				if not dragging:
					at = g.pos(held)
			go(Vector2(at.x-dx, clampf(at.y+65, 233, 502)), at.x)
		"fire":
			var side := -1 if at.x < g.cx() else 1
			go(Vector2(g.cx()+side*clampf(absf(at.x-g.cx())+164, 267, 393), 514), at.x)
		"hunt":
			go(Vector2(g.cx()+(-431 if at.x<g.cx() else 431),clampf(at.y+71,251,505)),at.x)
		"fish", "balloons":
			go(Vector2(at.x-dx, 515), at.x)
		_:
			go(Vector2(at.x-dx, clampf(at.y+98, 256, 510)), at.x)


func _pick_crop(index: int) -> void:
	var p: Vector2 = g.pos(index)
	g.plots[index].erase("reserved")
	if g.plots[index].s == 2:
		produce = g.plots[index].v
		catch_time = 0.48
		tap(p)


func use(at: Vector2) -> void:
	match id:
		"farm":
			if harvest >= 0:
				return
			if held >= 0:
				if dragging:
					if at.distance_to(basket) < 94:
						_pick_crop(held)
						catch_time = 0
						action(basket, true)
				else:
					harvest = held
			elif not dragging:
				tap(at)
		"fire":
			if spray <= 0:
				_water(at)
		"fish", "balloons":
			_sweep(at)
		"hunt":
			if held >= 0 and (not dragging or (at.y < 183 and absf(at.x-g.cx()) < 216)):
				tap(origin)
		_:
			last_hit = at
			trail = 0.28
			tap(at)


func _water(at: Vector2) -> void:
	spray = 0.19
	trail = 0.24
	last_hit = at
	tap(at)


func _sweep(at: Vector2) -> void:
	var steps := clampi(ceili(last_sweep.distance_to(at) / 26), 1, 40)
	for i in range(1, steps+1):
		var p := last_sweep.lerp(at, float(i)/steps)
		tap(p)
	last_sweep = at
	trail = 0.25
	last_hit = at


func tick(dt: float) -> void:
	super.tick(dt)
	catch_time = maxf(0, catch_time-dt)
	spray = maxf(0, spray-dt)
	trail = maxf(0, trail-dt)
	if harvest >= 0:
		var pos: Vector2 = g.pos(harvest)
		go(pos + Vector2(-69, 65), pos.x)
		if feet.distance_to(goal) < 7:
			_pick_crop(harvest)
			harvest = EMPTY
	if hand != NO_HAND:
		if id == "fire" and spray <= 0:
			_water(point)
		elif id in ["fish", "balloons"]:
			_sweep(point)


func _basket(ci: CanvasItem) -> void:
	var p := basket
	Art.ell(ci, p.x, p.y+24, 65, 11, Color(0,0,0,0.14))
	ci.draw_arc(p, 39, PI, TAU, 24, Color("#985739"), 8, true)
	Art.rr(ci, p.x-51, p.y-14, 102, 50, 12, Color("#aa6340"))
	for i in 3:
		Art.rr(ci, p.x-50, p.y-11+i*14, 100, 10, 4, Color("#edb460"))
	if produce != "" and (catch_time <= 0 or G.reduced_motion()):
		Art.txt(ci, produce, p.x, p.y-15, 40, PAPER)
	Art.rr(ci, p.x-56, p.y-6, 112, 11, 5, Color("#874633"))
	if held >= 0 and dragging:
		ring(ci, p, 65, point.distance_to(p) <= 94)


func _tool(ci: CanvasItem) -> void:
	var grip := carry_at()
	var end := point if hand != NO_HAND else last_hit
	if id == "fire":
		var hose := Color("#bc4551")
		Art.line(ci, 0, 527, feet.x, 527, hose, 8)
		Art.line(ci, feet.x, 527, grip.x, grip.y, hose, 8)
		var nozzle := grip + (end-grip).normalized()*33
		ci.draw_line(grip, nozzle, Color("#394665"), 14, true)
		ci.draw_line(grip.lerp(nozzle, 0.72), nozzle, GOLD, 17, true)
		if trail > 0:
			var flow := 0.0 if G.reduced_motion() else fposmod(g.t*10.0, 1.0)
			for i in 15:
				var k := (i+flow)/15.0
				var p := nozzle.lerp(last_hit, k) - Vector2(0, sin(PI*k)*47)
				Art.circ(ci, p.x, p.y, 5+(i%3), Color("#82dbff"))
				Art.circ(ci, p.x-2, p.y-2, 2, PAPER)
	elif id == "fish":
		if hand == NO_HAND and trail <= 0:
			end = grip + Vector2(56*face, -64)
		ci.draw_line(grip, end, Color("#754934"), 5, true)
		Art.circ(ci, end.x, end.y, 37, Color(1,1,1,0.19))
		ci.draw_arc(end, 37, 0, TAU, 32, PAPER, 5, true)
		for d in [-15,0,15]:
			Art.line(ci, end.x+d, end.y-30, end.x+d, end.y+30, Color(1,1,1,0.35), 2)
			Art.line(ci, end.x-30, end.y+d, end.x+30, end.y+d, Color(1,1,1,0.35), 2)
	elif id == "balloons" and trail > 0:
		ci.draw_line(grip, end, Color(1,0.92,0.5,0.6), 3, true)
		Art.star(ci, end.x, end.y, 18, GOLD)
	elif id == "mole":
		var head := grip + Vector2(face*29, -45)
		if trail > 0:
			head = head.lerp(last_hit, sin(PI*trail/0.28))
		ci.draw_line(grip, head, Color("#835441"), 8, true)
		Art.rr(ci, head.x-25, head.y-15, 50, 30, 8, Color("#dd6549"))
		Art.rr(ci, head.x-6, head.y-15, 12, 30, 3, GOLD)


func draw(ci: CanvasItem) -> void:
	g.draw(ci)
	if id == "fish":
		for x in range(-6, int(g.vw), 83):
			Art.rr(ci, x, 492, 81, 41, 5, Color("#bd8053"))
			Art.rr(ci, x, 492, 81, 25, 4, Color("#edb679"))
	if id == "farm":
		_basket(ci)
	actor(ci, hand != NO_HAND or trail > 0 or catch_time > 0)
	_tool(ci)
	if held >= 0 and dragging:
		if id == "farm":
			Art.txt(ci, g.plots[held].v, point.x, point.y, 65, PAPER)
		elif id == "hunt":
			g.HuntArt.draw(ci, g.items[held].pic, point, 1.4)
	if catch_time > 0 and not G.reduced_motion():
		var k := 1.0 - catch_time/0.48
		var p := carry_at().lerp(basket, k) - Vector2(0, sin(k*PI)*85)
		Art.txt(ci, produce, p.x, p.y, 46, PAPER)
	if id not in ["balloons", "fish", "fire"]:
		effects(ci)
