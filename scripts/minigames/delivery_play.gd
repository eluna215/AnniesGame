extends "res://scripts/minigames/task_player.gd"
## The item moves with the player until it lands. Tapping a destination and
## dragging the parcel there use the same path and the same score check.
var route := EMPTY
var flight := 0.0
var delivery := Vector2.ZERO


func reset_position() -> void:
	stand(Vector2(g.cx() - 361, 329))
	size = 1.01
	speed = 880
	route = EMPTY
	flight = 0
	tip = {"mailsort": "Deliver each letter to the matching mailbox",
		"healthy": "Sort snacks into the baskets"}[id]


func pick(at: Vector2) -> int:
	if route != EMPTY or g.lock > 0:
		return EMPTY
	if at.distance_to(carry_at()) < 89 or at.distance_to(feet - Vector2(0, 98)) < 111:
		return 0
	return EMPTY


func approach(at: Vector2) -> void:
	if route == EMPTY and (dragging or held == EMPTY):
		go(Vector2(at.x - 54, 329), at.x)


func _bin(at: Vector2) -> int:
	for i in g.bins():
		if hit(g.bin_rect(i), at):
			return i
	return EMPTY


func use(at: Vector2) -> void:
	if route != EMPTY or g.lock > 0:
		return
	var slot := _bin(at)
	if slot == EMPTY or (dragging and held == EMPTY):
		return
	route = slot
	delivery = center(g.bin_rect(slot)) - Vector2(0, 22)
	go(Vector2(delivery.x - 61, 329), delivery.x)


func tick(dt: float) -> void:
	super.tick(dt)
	if route == EMPTY:
		return
	go(Vector2(delivery.x - 61, 329), delivery.x)
	if feet.distance_to(goal) < 3:
		flight += dt
		if flight > 0.19 or G.reduced_motion():
			tap(delivery)
			route = EMPTY
			flight = 0.0


func _mail(ci: CanvasItem, p: Vector2) -> void:
	var tint := Color(g.MAIL_COLS[g.item.stamp])
	Art.rr(ci, p.x - 59, p.y - 33, 118, 79, 8, Color("#d0b99a"))
	Art.rr(ci, p.x - 59, p.y - 37, 118, 79, 8, PAPER)
	Art.polyf(ci, [p.x-56,p.y-34,p.x,p.y+8,p.x+56,p.y-34], Color("#dedee8"))
	Art.rr(ci, p.x+10, p.y-29, 39, 39, 5, Color.WHITE)
	Art.rr(ci, p.x+13, p.y-26, 33, 33, 4, tint)
	g.postmark(ci, g.item.bin, p.x + 29, p.y - 10, 14)
	for i in 2:
		Art.rr(ci, p.x-48, p.y+15+10*i, 46-13*i, 5, 2, Color("#ccd5d8"))


func draw(ci: CanvasItem) -> void:
	if id == "mailsort":
		g.bg(ci, Color("#b9e6fa"))
		Art.circ(ci, g.vw-115, 95, 39, GOLD)
		for i in 5:
			var x := 92 + i * 203
			var y := 100 + (i*73)%78
			Art.ell(ci, x, y, 61 + (i%3)*9, 14, PAPER)
			Art.circ(ci, x-14, y-9, 22+i*2, PAPER)
			Art.circ(ci, x+12, y-8, 19, PAPER)
			Art.ell(ci, x, 315, 166, 79, Color("#86c880"))
		for x in [g.cx()-340, g.cx()+318]:
			Art.tree(ci, x, 308, 1.12)
		ci.draw_rect(Rect2(-200, 315, g.vw+400, 1500), Color("#9ed888"))
		Art.rr(ci, -100, 316, g.vw+200, 57, 6, Color("#eaca98"))
	else:
		var paint := Color("#cdf0e7") if id == "healthy" else Color("#e7dfcc")
		g.bg(ci, paint)
		for i in range(0, int(g.vw), 130):
			Art.line(ci, i, -300, i, 307, paint.darkened(0.05), 6)
		for x in [119, g.vw - 119]:
			Art.rr(ci, x-68, 102, 136, 146, 18, PAPER)
			Art.rr(ci, x-57, 113, 114, 124, 12, Color("#9cddee"))
			Art.circ(ci, x+26, 144, 19, GOLD)
			Art.rr(ci, x-66, 169, 132, 8, 3, PAPER)
		wood(ci, 303, g.vw, Color("#dcab82"))
	Art.rr(ci,g.cx()-194,78,388,43,16,PAPER)
	var task := "Match the shape" if g.bins() == 3 else "Match the shape, ignore the color!"
	if id == "healthy": task = "Fruit, vegetable or treat?" if g.bins()==3 else "Everyday food or treat?"
	Art.txt(ci,task,g.cx(),99,20,INK)
	actor(ci, true)
	g.draw_bins(ci)
	var hover := _bin(point) if dragging and held >= 0 else route
	if hover >= 0:
		var bin_pos := center(g.bin_rect(hover))
		Art.polyf(ci, [bin_pos.x-14,332,bin_pos.x+14,332,bin_pos.x,349], GOLD)
	if g.lock <= 0.0:
		var p := carry_at() + Vector2(18 * face, 7)
		if held >= 0 and dragging:
			p = point
		elif flight > 0:
			var k := minf(1, flight / 0.19)
			p = p.lerp(delivery, k) - Vector2(0, sin(PI*k)*24)
		match id:
			"mailsort": _mail(ci, p)
			"healthy":
				Art.ell(ci, p.x, p.y+23, 46, 11, PAPER)
				Art.txt(ci, g.item.pic, p.x, p.y-5, 66, PAPER)
	effects(ci)
