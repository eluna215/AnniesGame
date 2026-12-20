extends "res://scripts/minigames/task_player.gd"
## Tools use the original treatment and construction rules. The doctor and
## builder can carry a tool straight from the tray to its destination.
var rest := Vector2.ZERO
var return_in := 0.0


func reset_position() -> void:
	speed = 850
	match id:
		"doctor":
			rest = Vector2(g.cx()+193, 425)
			size = 0.96
			tip = "Bring a tool to the patient or tap the tool"
		"dentist":
			rest = Vector2(g.cx()-363, 483)
			tip = "Drag a tool from the tray and scrub the teeth"
		"architect":
			rest = Vector2(g.cx()-312, g.DECK)
			size = 0.62
			tip = "Slide a part into place, then test the bridge"
	stand(rest)


func pick(at: Vector2) -> int:
	if id == "doctor" and g.phase != "wait": return EMPTY
	if id == "architect" and g.phase != "build": return EMPTY
	var count := 6 if id == "doctor" else (5 if id == "architect" else 3)
	for i in count:
		if hit(g.tool_rect(i), at):
			if id == "dentist": g.down(at.x, at.y)
			return i
	if id == "dentist": g.down(at.x, at.y)
	return EMPTY


func approach(at: Vector2) -> void:
	match id:
		"dentist":
			if at.y < 426 and not g.pressing:
				g.down(at.x, at.y)
			if g.pressing: g.move(at.x, at.y)
			go(Vector2(g.cx()+(-348 if at.x<g.cx() else 348), clampf(at.y+136, 270, 482)), at.x)
		"doctor":
			go(Vector2(clampf(at.x+55, g.home_x()+138, g.cx()+345), 425), g.home_x())
		"architect":
			go(Vector2(clampf(at.x-28, g.cx()-317, g.cx()+317), g.DECK), at.x)


func cancel() -> void:
	if id == "dentist": g.up()
	super.cancel()


func use(at: Vector2) -> void:
	if id == "doctor" and held >= 0 and g.phase == "wait":
		if not dragging or (absf(at.x - g.px) <= 120 and at.y >= 155 and at.y <= 441):
			tap(origin)
			go(Vector2(g.home_x()+142, 425), g.px)
			return_in = 1.45
	elif id == "architect" and g.phase == "build":
		if not dragging:
			tap(at)
		elif held >= 0 and _valid_slot(at):
			g.down(origin.x,origin.y)
			tap(at)
		if g.phase != "build":
			go(rest, g.cx())
		else:
			action(at, false)
			return_in = .65


func _valid_slot(at: Vector2) -> bool:
	if held == 3 or held == 4:
		for i in g.n-1:
			if hit(g.pillar_rect(i), at): return i != g.channel
	if held != 3:
		for i in g.n:
			if hit(g.span_rect(i), at): return held == 4 or g.blueprint.get(i, held) == held
	return false


func tick(dt: float) -> void:
	super.tick(dt)
	if return_in > 0:
		return_in -= dt
		if return_in <= 0: go(rest, g.cx())


func draw(ci: CanvasItem) -> void:
	g.draw(ci)
	if id == "architect" and absf(feet.x-g.cx()) < 274:
		# The builder always has a work platform, even over a missing span.
		Art.rr(ci, feet.x-36, feet.y, 72, 9, 4, Color("#635570"))
		Art.rr(ci, feet.x-36, feet.y, 72, 4, 2, GOLD)
	actor(ci, id == "doctor" and g.phase in ["fly","treat"])
	if held >= 0 and dragging:
		if id == "doctor":
			ring(ci, g.spot(), 42, point.distance_to(g.spot()) < 60)
			Art.txt(ci, g.TOOLS[held][0], point.x, point.y, 53, PAPER)
		elif id == "architect":
			var paint := Color(g.MATS[held][3]) if held < 3 else Color("#79869b")
			if _valid_slot(point): ring(ci, point, 48, true)
			if held == 4:
				Art.txt(ci, "✖", point.x, point.y, 36, INK)
			elif held == 3:
				Art.rr(ci, point.x-11, point.y-34, 22, 68, 5, paint)
			else:
				Art.rr(ci, point.x-44, point.y-13, 88, 26, 4, paint)
				for x in [-30,30]:
					Art.circ(ci, point.x+x, point.y, 4, PAPER)
	effects(ci)
