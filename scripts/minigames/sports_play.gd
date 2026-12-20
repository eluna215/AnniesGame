extends "res://scripts/minigames/task_player.gd"
## Drag a ball to aim. The shot still uses the game's power window, pin
## physics or moving goalkeeper, and a tap retains the original timing game.
var launch := Vector2.ZERO
var shot := 0.0


func reset_position() -> void:
	speed = 780
	size = 0.79
	match id:
		"goal":
			launch = Vector2(g.cx(), 460)
			stand(launch + Vector2(-122, 22))
			tip = "Swipe the ball toward the net or tap to kick"
		"hoops":
			launch = g.start()
			stand(launch + Vector2(-54, 59))
			tip = "Lift the ball until the arrow reaches green, then release"
		"bowl":
			stand(Vector2(g.ox()-48, 354))
			tip = "Swipe the ball down the lane or tap twice"
		"hockey", "pool":
			stand(Vector2(g.cx()-408, 375))


func pick(at: Vector2) -> int:
	match id:
		"bowl":
			launch = Vector2(g.ox()+40, 310+g.by)
			if g.phase not in ["pos","aim"]: return EMPTY
		"goal", "hoops":
			if g.k >= 0: return EMPTY
		"pool", "hockey":
			g.down(at.x,at.y)
			return EMPTY
	return 0 if at.distance_to(launch) <= 66 else EMPTY


func approach(at: Vector2) -> void:
	match id:
		"goal":
			go(Vector2(g.cx()-66, 482), g.cx())
		"hoops":
			if dragging and held == 0: g.m = _power()
		"pool", "hockey":
			g.move(at.x, at.y)
			go(Vector2(g.cx()-408, clampf(at.y+58, 212, 511)), at.x)


func _power() -> float:
	return clampf((origin.y-point.y)/284, 0, 1)


func cancel() -> void:
	if id == "pool": g.aiming = false
	super.cancel()


func use(at: Vector2) -> void:
	if id in ["pool","hockey"]:
		g.up()
	elif not dragging:
		tap(at)
	elif held == 0:
		match id:
			"hoops":
				if at.y >= origin.y - 20 or g.k >= 0: return
				g.m = _power()
				g.shoot()
			"goal":
				if at.y > 340: return
				tap(at)
			"bowl":
				if at.x < launch.x + 35: return
				if g.phase == "pos": g.down(launch.x, launch.y)
				g.by = launch.y - 310
				g.ang = clampf((at-launch).angle(), -0.26, 0.26)
				tap(at)
	else:
		return
	shot = 0.38
	reach = 0.42


func tick(dt: float) -> void:
	shot = maxf(0,shot-dt)
	if id == "bowl":
		go(Vector2(g.ox()-44, 357+g.by), g.ox()+40)
	elif id == "goal" and hand == NO_HAND:
		go(Vector2(launch.x-(43 if shot>0 else 122), 482), launch.x)
	elif id == "hoops":
		if held == 0 and dragging:
			g.m = _power()
		var jump := 0.0 if G.reduced_motion() else sin(shot*PI/0.38)
		go(Vector2(launch.x-54, 473-42*jump), launch.x)
	super.tick(dt)


func draw(ci: CanvasItem) -> void:
	g.draw(ci)
	actor(ci, id in ["hoops","bowl"] or hand != NO_HAND)
	if held == 0 and dragging and id in ["bowl","goal"]:
		var end := point
		if id == "bowl":
			end = launch + Vector2.from_angle(clampf((point-launch).angle(), -0.26, 0.26))*340
		for i in range(1, 11):
			var p := launch.lerp(end,i/10.0)
			Art.circ(ci,p.x,p.y,4, GOLD)
		ring(ci, end, 21, true)
	effects(ci)
